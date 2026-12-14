// WhatsApp channel through Kapso. The owner writes to the hub's WhatsApp number
// and the manager answers there; what the manager says on its own (a session
// finished, a session needs them) is sent there too.
//
// Off unless WHATSAPP_PHONE_NUMBER_ID and WHATSAPP_OWNER are set in hub/.env.
// Talks to Kapso through its CLI (`kapso`, logged in with `kapso login`, or
// KAPSO_API_KEY in hub/.env), polling for new messages, so no public webhook
// is needed. Only messages from WHATSAPP_OWNER are read; everyone else is ignored.
import { execFile } from "node:child_process";
import { spawn } from "node:child_process";
import { existsSync, mkdirSync, readFileSync, rmSync, writeFileSync } from "node:fs";
import { tmpdir } from "node:os";
import { join } from "node:path";
import { ownerName } from "./owner.js";
import { STATE_DIR } from "./updates.js";

/** The owner as the manager reads them in a note: "Sam", or "The owner". */
const Owner = () => ownerName().replace(/^./, (c) => c.toUpperCase());

/** Meta allows free-form text only within 24 h of the owner's last message; stay a little inside it. */
export const WINDOW_MS = 23.5 * 60 * 60 * 1000;
/** A WhatsApp text body holds 4096 characters. */
const MAX_TEXT = 3800;
/** Template parameters stay short and on one line (Meta rejects newlines and tabs in them). */
const MAX_TEMPLATE_PARAM = 700;

export interface WhatsAppConfig {
  phoneNumberId: string;
  /** The owner's number in international form without "+", e.g. 2011... */
  owner: string;
  /** Approved template with one body variable, used outside the 24 h window. */
  templateName: string | null;
  templateLanguage: string;
  pollMs: number;
}

export function whatsappConfig(env: NodeJS.ProcessEnv = process.env): WhatsAppConfig | null {
  const phoneNumberId = env.WHATSAPP_PHONE_NUMBER_ID?.trim();
  const owner = env.WHATSAPP_OWNER?.trim().replace(/^\+/, "");
  if (!phoneNumberId || !owner) return null;
  return {
    phoneNumberId,
    owner,
    templateName: env.WHATSAPP_TEMPLATE?.trim() || null,
    templateLanguage: env.WHATSAPP_TEMPLATE_LANG?.trim() || "ar",
    pollMs: Number(env.WHATSAPP_POLL_MS || 10_000),
  };
}

export interface InboundMedia {
  /** Where the file can be downloaded (Kapso's copy, no key needed). */
  url: string;
  mimeType: string;
  caption: string;
  /** Kapso's own transcript of a voice note, when it made one. */
  transcript: string | null;
}

export interface InboundMessage {
  id: string;
  from: string;
  /** Milliseconds since the epoch. */
  at: number;
  type: string;
  text: string;
  media?: InboundMedia;
  /** Id of the message this one replies to (WhatsApp's quote), if any. */
  replyTo?: string;
}

/** A message looked up by id: what it said and who sent it. */
export interface QuotedMessage {
  text: string;
  fromOwner: boolean;
}

/** Quoted text kept short: it only tells the manager what the reply is about. */
const MAX_QUOTE = 1500;

/** Voice notes and pictures: how the channel fetches and reads them (tests pass fakes). */
export interface WhatsAppMedia {
  download(url: string): Promise<Buffer>;
  /** A voice note's words; throws when speech-to-text is not set up. */
  transcribe(audio: Buffer, mimeType: string): Promise<string>;
  /** Folder pictures are saved in; the manager can read files there. */
  imageDir: string;
}

const IMAGE_EXT: Record<string, string> = { "image/jpeg": "jpg", "image/png": "png", "image/webp": "webp" };
/** Meta caps images at 5 MB; anything bigger is not a WhatsApp photo. */
const MAX_MEDIA_BYTES = 16 * 1024 * 1024;

/** Kapso appends "Transcript: …" to a voice note's content; the text, without bidi marks. */
export function kapsoTranscript(content: string | undefined): string | null {
  const t = content?.match(/\bTranscript:\s*([\s\S]*)$/)?.[1]?.replace(/[\u200e\u200f\u202a-\u202e]/g, "").trim();
  return t || null;
}

export interface WhatsAppTransport {
  /** Newest inbound messages on the number, any sender. */
  listInbound(limit: number): Promise<InboundMessage[]>;
  sendText(to: string, text: string): Promise<void>;
  sendTemplate(to: string, name: string, language: string, param: string): Promise<void>;
  /** An earlier message on the number (either direction), or null if it cannot be found. */
  getMessage(id: string): Promise<QuotedMessage | null>;
  /**
   * Marks an inbound message read and shows "typing…" to its sender. WhatsApp
   * hides the indicator after ~25 s or when the next message is sent.
   */
  typing(messageId: string): Promise<void>;
}

/** WhatsApp drops the typing indicator after ~25 s; send it again a little before. */
export const TYPING_EVERY_MS = 20_000;
/** How long a reply waits for a typing call still in flight (so it cannot land after the reply). */
const TYPING_SETTLE_MS = 5_000;

/** The manager as the channel uses it (lets tests pass a fake). */
export interface Asker {
  ask(text: string): Promise<{ text: string; error: string | null }>;
  reset(): void;
}

/** Markdown to WhatsApp formatting: **bold** → *bold*, headings → bold lines. */
export function toWhatsApp(text: string): string {
  return text.replace(/\*\*(.+?)\*\*/g, "*$1*").replace(/^#{1,6}\s+(.*)$/gm, "*$1*");
}

/** Splits text into WhatsApp-sized messages, at a line break when one is near. */
export function chunks(text: string, max = MAX_TEXT): string[] {
  const out: string[] = [];
  let rest = text.trim();
  while (rest.length > max) {
    let cut = rest.lastIndexOf("\n", max);
    if (cut < max / 2) cut = max;
    out.push(rest.slice(0, cut).trim());
    rest = rest.slice(cut).trim();
  }
  if (rest) out.push(rest);
  return out;
}

export function templateParam(text: string): string {
  return text.split(/\s+/).filter(Boolean).join(" ").slice(0, MAX_TEMPLATE_PARAM) || "-";
}

interface ChannelState {
  /** Messages at or before this time were seen (or predate the channel). */
  seenUntil: number;
  seenIds: string[];
  /** When the owner last wrote: decides text vs template. */
  lastInboundAt: number;
}

export class WhatsAppChannel {
  private state: ChannelState;
  private timer: NodeJS.Timeout | null = null;
  private polling = false;

  constructor(
    private readonly config: WhatsAppConfig,
    private readonly transport: WhatsAppTransport,
    private readonly manager: Asker,
    private readonly stateFile = join(STATE_DIR, "whatsapp.json"),
    private readonly now = () => Date.now(),
    private readonly typingEveryMs = TYPING_EVERY_MS,
    private readonly media: WhatsAppMedia | null = null,
  ) {
    try {
      this.state = JSON.parse(readFileSync(stateFile, "utf8"));
    } catch {
      // First start: anything already on the number is old, don't answer it.
      this.state = { seenUntil: now(), seenIds: [], lastInboundAt: 0 };
    }
  }

  start(): void {
    this.save(); // so messages sent while the hub restarts are still answered
    const tick = () => {
      this.poll()
        .catch((e) => console.error(`${new Date().toISOString()} whatsapp poll failed: ${e?.message ?? e}`))
        .finally(() => (this.timer = setTimeout(tick, this.config.pollMs)));
    };
    tick();
    console.log(`${new Date().toISOString()} whatsapp channel on for +${this.config.owner}`);
  }

  stop(): void {
    if (this.timer) clearTimeout(this.timer);
    this.timer = null;
  }

  /** Reads new messages from the owner and answers each, oldest first. */
  async poll(): Promise<void> {
    if (this.polling) return; // an answer can take longer than one poll interval
    this.polling = true;
    try {
      const fresh = (await this.transport.listInbound(20))
        .filter((m) => m.from === this.config.owner)
        .filter((m) => m.at >= this.state.seenUntil && !this.state.seenIds.includes(m.id))
        .sort((a, b) => a.at - b.at);
      for (const m of fresh) {
        this.state.seenIds = [...this.state.seenIds, m.id].slice(-200);
        this.state.seenUntil = Math.max(this.state.seenUntil, m.at);
        this.state.lastInboundAt = Math.max(this.state.lastInboundAt, m.at);
        this.save();
        await this.answer(m);
      }
    } finally {
      this.polling = false;
    }
  }

  /** Shows "typing…" on the owner's message while the reply is prepared, then sends it. */
  private async answer(m: InboundMessage): Promise<void> {
    const typing = this.keepTyping(m.id);
    let reply: string;
    try {
      reply = await this.replyTo(m);
    } finally {
      await typing.stop();
    }
    await this.sendText(reply);
  }

  private async replyTo(m: InboundMessage): Promise<string> {
    if (m.type === "audio" || m.type === "image") {
      if (!this.media || !m.media) return "مش قادر أفتح الفويس أو الصورة دي، ابعتها كتابة.";
      const prompt = m.type === "audio" ? await this.voicePrompt(m.media) : await this.imagePrompt(m, m.media);
      if (!prompt.ok) return prompt.reply;
      console.log(`${new Date().toISOString()} whatsapp ${m.type} message`);
      return this.ask(prompt.text, m);
    }
    if (m.type !== "text" || !m.text.trim()) return "بفهم الكتابة والفويس والصور بس.";
    const text = m.text.trim();
    console.log(`${new Date().toISOString()} whatsapp message (${text.length} chars)`);
    if (/^\/(new|reset)$/i.test(text)) {
      this.manager.reset();
      return "تمام، بدأت محادثة جديدة.";
    }
    return this.ask(text, m);
  }

  private async ask(text: string, m: InboundMessage): Promise<string> {
    const reply = await this.manager.ask((await this.quoteNote(m)) + text);
    if (reply.error) return `⚠️ ${reply.error.slice(0, 500)}`;
    return reply.text || "(مفيش رد)";
  }

  /**
   * When the owner replies to a message (WhatsApp's quote), the manager is told
   * which one: replies to a session's "finished" notice only make sense with it.
   */
  private async quoteNote(m: InboundMessage): Promise<string> {
    if (!m.replyTo) return "";
    const quoted = await this.transport.getMessage(m.replyTo).catch((e) => {
      console.error(`${new Date().toISOString()} whatsapp quoted message lookup failed: ${e?.message ?? e}`);
      return null;
    });
    if (!quoted?.text.trim()) return `[${Owner()} is replying to an earlier message that could not be loaded.]\n`;
    const body = quoted.text.length > MAX_QUOTE ? `${quoted.text.slice(0, MAX_QUOTE)} …` : quoted.text;
    const who = quoted.fromOwner ? "their own earlier message" : "this message sent to them from this WhatsApp number (by you, or a session's notice)";
    return `[${Owner()} is replying to ${who}:\n«${body.trim()}»]\n`;
  }

  /** A voice note as the words in it, using Kapso's transcript or our own speech-to-text. */
  private async voicePrompt(media: InboundMedia): Promise<{ ok: true; text: string } | { ok: false; reply: string }> {
    let words = media.transcript;
    if (!words) {
      try {
        words = (await this.media!.transcribe(await this.media!.download(media.url), media.mimeType)).trim();
      } catch (e: any) {
        console.error(`${new Date().toISOString()} whatsapp voice note failed: ${e?.message ?? e}`);
        return { ok: false, reply: "مقدرتش أسمع الفويس ده، ابعته تاني أو اكتبه." };
      }
    }
    if (!words) return { ok: false, reply: "مسمعتش كلام في الفويس، ابعته تاني." };
    return { ok: true, text: `[${Owner()} sent a voice note; these are its words as speech recognition heard them, so a word may be misheard:]\n${words}` };
  }

  /** A picture saved where the manager can open it, plus its caption. */
  private async imagePrompt(m: InboundMessage, media: InboundMedia): Promise<{ ok: true; text: string } | { ok: false; reply: string }> {
    let file: string;
    try {
      const bytes = await this.media!.download(media.url);
      if (bytes.length > MAX_MEDIA_BYTES) throw new Error(`image too large (${bytes.length} bytes)`);
      const dir = this.media!.imageDir;
      if (!existsSync(dir)) mkdirSync(dir, { recursive: true });
      const ext = IMAGE_EXT[media.mimeType.split(";")[0].trim()] ?? "jpg";
      file = join(dir, `${new Date(m.at || this.now()).toISOString().replace(/[:.]/g, "-")}-${m.id.slice(-10).replace(/[^A-Za-z0-9]/g, "")}.${ext}`);
      writeFileSync(file, bytes);
    } catch (e: any) {
      console.error(`${new Date().toISOString()} whatsapp image failed: ${e?.message ?? e}`);
      return { ok: false, reply: "مقدرتش أفتح الصورة دي، ابعتها تاني." };
    }
    const caption = media.caption.trim();
    return {
      ok: true,
      text: `[${Owner()} sent a picture, saved at ${file}. Open it with the Read tool before answering. To hand it to a session, give that session this path.]` +
        (caption ? `\n${caption}` : "\n(no caption)"),
    };
  }

  /**
   * Sends the typing indicator now and every typingEveryMs until stopped. A
   * failed call is logged and never reaches the reply. stop() waits briefly for
   * a call still in flight, so the indicator cannot reappear after the reply.
   */
  private keepTyping(messageId: string): { stop(): Promise<void> } {
    let stopped = false;
    let pending: Promise<void> = Promise.resolve();
    const send = () => {
      if (stopped) return;
      pending = this.transport.typing(messageId).catch((e) =>
        console.error(`${new Date().toISOString()} whatsapp typing failed: ${e?.message ?? e}`),
      );
    };
    send();
    const timer = setInterval(send, this.typingEveryMs);
    return {
      stop: async () => {
        stopped = true;
        clearInterval(timer);
        let giveUp: NodeJS.Timeout | undefined;
        await Promise.race([pending, new Promise<void>((r) => (giveUp = setTimeout(r, TYPING_SETTLE_MS)))]);
        clearTimeout(giveUp);
      },
    };
  }

  /**
   * Something the manager said on its own. Sent as text while the 24 h window
   * is open, else through the template; dropped (and logged) if there is none.
   */
  async notify(text: string): Promise<void> {
    if (this.now() - this.state.lastInboundAt < WINDOW_MS) return this.sendText(text);
    if (!this.config.templateName) {
      console.log(`${new Date().toISOString()} whatsapp update dropped: 24 h window closed and no WHATSAPP_TEMPLATE`);
      return;
    }
    await this.transport.sendTemplate(
      this.config.owner,
      this.config.templateName,
      this.config.templateLanguage,
      templateParam(toWhatsApp(text)),
    );
  }

  private async sendText(text: string): Promise<void> {
    for (const part of chunks(toWhatsApp(text))) await this.transport.sendText(this.config.owner, part);
  }

  private save(): void {
    const dir = join(this.stateFile, "..");
    if (!existsSync(dir)) mkdirSync(dir, { recursive: true });
    writeFileSync(this.stateFile, JSON.stringify(this.state, null, 2));
  }
}

/** Kapso through its CLI. */
export class KapsoCli implements WhatsAppTransport {
  constructor(private readonly phoneNumberId: string, private readonly bin = process.env.KAPSO_BIN || "kapso") {}

  async listInbound(limit: number): Promise<InboundMessage[]> {
    const out = await this.run([
      "whatsapp", "messages", "list",
      "--phone-number-id", this.phoneNumberId,
      "--direction", "inbound",
      "--limit", String(limit),
    ]);
    return (JSON.parse(out).data ?? []).map((m: any): InboundMessage => {
      const type = String(m.type ?? "");
      const body = m[type] ?? {};
      const url = m.kapso?.media_url ?? body.link;
      return {
        id: String(m.id),
        from: String(m.from ?? ""),
        at: Number(m.timestamp ?? 0) * 1000,
        type,
        text: String(m.text?.body ?? ""),
        ...(m.context?.id && { replyTo: String(m.context.id) }),
        ...(url && {
          media: {
            url: String(url),
            mimeType: String(body.mime_type ?? m.kapso?.media_data?.content_type ?? ""),
            caption: String(body.caption ?? ""),
            transcript: type === "audio" ? kapsoTranscript(m.kapso?.content) : null,
          },
        }),
      };
    });
  }

  async sendText(to: string, text: string): Promise<void> {
    await this.run(["whatsapp", "messages", "send", "--phone-number-id", this.phoneNumberId, "--to", `+${to}`, "--text", text]);
  }

  async sendTemplate(to: string, name: string, language: string, param: string): Promise<void> {
    const payload = {
      messaging_product: "whatsapp",
      to,
      type: "template",
      template: {
        name,
        language: { code: language },
        components: [{ type: "body", parameters: [{ type: "text", text: param }] }],
      },
    };
    const file = join(tmpdir(), `hub-wa-template-${process.pid}-${Date.now()}.json`);
    writeFileSync(file, JSON.stringify(payload), { mode: 0o600 });
    try {
      await this.run(["whatsapp", "messages", "send", "--phone-number-id", this.phoneNumberId, "--input", file]);
    } finally {
      rmSync(file, { force: true });
    }
  }

  async getMessage(id: string): Promise<QuotedMessage | null> {
    const out = JSON.parse(await this.run(["whatsapp", "messages", "get", id, "--phone-number-id", this.phoneNumberId], { timeoutMs: 20_000 }));
    const m = out?.data ?? out;
    if (!m?.id) return null;
    const type = String(m.type ?? "");
    const text = m.text?.body ?? m[type]?.caption ?? (type ? `(${type})` : "");
    return { text: String(text), fromOwner: m.kapso?.direction === "inbound" };
  }

  /**
   * Meta's read receipt with a typing indicator (the same body Kapso's SDK
   * `markRead` sends), posted as a raw payload to {phone-number-id}/messages.
   */
  async typing(messageId: string): Promise<void> {
    const payload = { messaging_product: "whatsapp", status: "read", message_id: messageId, typing_indicator: { type: "text" } };
    await this.run(
      ["whatsapp", "messages", "send", "--phone-number-id", this.phoneNumberId, "--stdin"],
      { stdin: JSON.stringify(payload), timeoutMs: 15_000 },
    );
  }

  private run(args: string[], opts: { stdin?: string; timeoutMs?: number } = {}): Promise<string> {
    return new Promise((resolve, reject) => {
      const child = execFile(this.bin, args, { timeout: opts.timeoutMs ?? 60_000, maxBuffer: 8 * 1024 * 1024 }, (err, stdout, stderr) => {
        if (err) reject(new Error(`kapso ${args.slice(0, 3).join(" ")}: ${(stderr || stdout || err.message).trim().slice(0, 300)}`));
        else resolve(stdout);
      });
      if (opts.stdin !== undefined) child.stdin?.end(opts.stdin);
      else child.stdin?.end();
    });
  }
}

/** Downloads a file Kapso stores for a message (its link needs no key). */
export async function downloadMedia(url: string): Promise<Buffer> {
  const res = await fetch(url, { redirect: "follow", signal: AbortSignal.timeout(60_000) });
  if (!res.ok) throw new Error(`media download failed (${res.status})`);
  const size = Number(res.headers.get("content-length") || 0);
  if (size > MAX_MEDIA_BYTES) throw new Error(`media too large (${size} bytes)`);
  return Buffer.from(await res.arrayBuffer());
}

/** A WhatsApp voice note (OGG/Opus) as 16 kHz mono 16-bit WAV, through ffmpeg. */
export function toWav16k(audio: Buffer, ffmpeg = process.env.HUB_FFMPEG || "ffmpeg"): Promise<Buffer> {
  return new Promise((resolve, reject) => {
    const child = spawn(ffmpeg, ["-hide_banner", "-loglevel", "error", "-i", "pipe:0", "-ac", "1", "-ar", "16000", "-sample_fmt", "s16", "-f", "wav", "pipe:1"]);
    const out: Buffer[] = [];
    let err = "";
    const timer = setTimeout(() => child.kill("SIGKILL"), 30_000);
    child.stdout.on("data", (d: Buffer) => out.push(d));
    child.stderr.on("data", (d) => (err += d));
    child.on("error", (e) => (clearTimeout(timer), reject(e)));
    child.on("close", (code) => {
      clearTimeout(timer);
      if (code === 0) resolve(Buffer.concat(out));
      else reject(new Error(`ffmpeg exited ${code}: ${err.trim().slice(0, 200)}`));
    });
    child.stdin.on("error", () => {}); // ffmpeg may close its input early on a bad file
    child.stdin.end(audio);
  });
}
