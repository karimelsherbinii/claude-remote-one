// Hub HTTP API. Listens on localhost only; the phone reaches it through
// Cloudflare Tunnel + Access. Every request needs the bearer token in .env.
//
//   GET  /api/health
//   GET  /api/projects                 project list with running sessions
//   GET  /api/sessions/:id/tail?n=8    last messages of one session
//   POST /api/chat   {"text": "...", "channel": "chat"|"voice"}   ask the manager; Server-Sent Events back
//   POST /api/chat/reset               start a fresh manager conversation
//   POST /api/speech {"text": "..."}  Egyptian Arabic speech (MP3) for a call reply (ElevenLabs, else Azure); 503 until one is set up
//   WS   /api/transcribe/stream        live recognition while the owner speaks (live-transcription.ts)
//   POST /api/transcribe  (audio/wav, 16 kHz mono)  → {"text": "..."}  the owner's spoken sentence as text; 503 until Azure is set up
//   GET  /api/assistant                the name the owner gave the manager → {"name": "..."}
//   GET  /api/account                  the Claude login the manager uses + its usage limit
//   POST /api/account/sign-in          starts `claude auth login`; → {"url": "..."} to open on the phone
//   POST /api/account/sign-in/code {"code": "..."}  finishes it with the code Claude shows; → the new account
//   POST /api/account/sign-in/cancel   drops an unfinished sign-in
//   GET  /api/updates?after=0&limit=20 what the manager said on its own (a session finished...), oldest first
//   GET  /api/updates/:id/voice-note   that update in the owner's voice (audio/mp4); 404 until it is made
//   GET  /open/:sessionId              no token: redirects to the session in the Claude desktop app (desktop-links.ts)
//   POST /whatsapp/calls               no token: Kapso's signed call webhook (whatsapp-calls.ts); 404 until set up
//
// WhatsApp (whatsapp.ts, on when WHATSAPP_* is set in .env): the owner's messages to
// the hub's number go to the manager and its replies and updates come back there.
import { randomBytes, timingSafeEqual } from "node:crypto";
import { existsSync, readFileSync, writeFileSync } from "node:fs";
import { createServer, type IncomingMessage, type ServerResponse } from "node:http";
import { join } from "node:path";
import { Readable } from "node:stream";
import { Manager, type ManagerEvent } from "./manager.js";
import { UpdatesStore } from "./updates.js";
import { readAssistantName } from "./assistant-identity.js";
import { acceptLiveTranscription } from "./live-transcription.js";
import { ClaudeSignIn, claudeAccount, SignInError } from "./claude-account.js";
import { isVoiceNotesConfigured, VoiceNoteMaker, voiceNotePath } from "./voice-notes.js";
import { createReadStream, statSync } from "node:fs";
import { HUB_DIR, MANAGER_HOME_NAME, WHATSAPP_IMAGES_DIR } from "./paths.js";
import { allSessions, projects, sessionTail } from "./sessions.js";
import { canSpeak, isSpeechConfigured, SpeechServiceError, speechVoice, synthesize, synthesizeForCall, transcribe } from "./speech.js";
import { downloadMedia, KapsoCli, toWav16k, WhatsAppChannel, whatsappConfig } from "./whatsapp.js";
import { DesktopSessionIndex, desktopDeepLink } from "./desktop-links.js";
import { CALLS_WEBHOOK_PATH, callsConfig, KapsoCallActions, WhatsAppCalls } from "./whatsapp-calls.js";
import { decodeToCallPcm, WebRtcCallMedia } from "./call-media.js";
import { CallVoice } from "./call-voice.js";
import { startStreamingRecognizer } from "./live-transcription.js";
import { geminiChosenForCalls } from "./gemini-tts.js";
import { arabicVocative } from "./owner.js";
import { withToken } from "./env-file.js";

const desktopSessions = new DesktopSessionIndex();

// Settings (hub token, Azure and ElevenLabs keys) live in hub/.env. Variables already set win.
const ENV_FILE = join(HUB_DIR, ".env");
if (existsSync(ENV_FILE)) process.loadEnvFile(ENV_FILE);

const PORT = Number(process.env.HUB_PORT || 8787);
const HOST = process.env.HUB_HOST || "127.0.0.1";
const TOKEN = loadToken();
const updates = new UpdatesStore();
const voiceNotes = new VoiceNoteMaker();
const signIn = new ClaudeSignIn();
let whatsapp: WhatsAppChannel | null = null;
const manager = new Manager((text) => {
  const update = updates.add(text, isVoiceNotesConfigured() ? "pending" : "unavailable");
  console.log(`${new Date().toISOString()} manager update ${update.id} (${text.length} chars)`);
  if (update.voiceNote === "pending") {
    voiceNotes.make(update.id, text, (ok) => updates.setVoiceNote(update.id, ok ? "ready" : "unavailable"));
  }
  whatsapp?.notify(text).catch((e) => console.error(`${new Date().toISOString()} whatsapp update failed: ${e?.message ?? e}`));
});
const whatsappSettings = whatsappConfig();
if (whatsappSettings) {
  whatsapp = new WhatsAppChannel(whatsappSettings, new KapsoCli(whatsappSettings.phoneNumberId), manager, undefined, undefined, undefined, {
    download: downloadMedia,
    // Kapso usually sends its own transcript; this is the fallback.
    transcribe: async (audio) => transcribe(await toWav16k(audio)),
    // Inside the manager's folder, where its Read tool is allowed (manager.ts).
    imageDir: join(HUB_DIR, MANAGER_HOME_NAME, WHATSAPP_IMAGES_DIR),
  });
  whatsapp.start();
}

// A bare «قول.» sounded curt on a real call: greet like a colleague glad to hear from them.
const callGreeting = () => `أهلاً${arabicVocative()}، معاك ${readAssistantName()}. تحت أمرك، محتاج إيه؟`;
const speakForCall = async (text: string) => decodeToCallPcm(await synthesizeForCall(text));
/** How long the manager must pause before what it wrote so far is spoken (Gemini only). */
const GEMINI_GROUP_MS = 700;
/** The greeting is the same every call: made once per voice and text, not once per call. */
const greetings = new Map<string, Promise<Int16Array>>();
function greetingAudio(text: string): Promise<Int16Array> {
  const key = `${geminiChosenForCalls() ? `gemini:${process.env.GEMINI_TTS_VOICE ?? ""}` : "usual"}|${text}`;
  let audio = greetings.get(key);
  if (!audio) {
    audio = speakForCall(text);
    greetings.set(key, audio);
    audio.catch(() => greetings.delete(key));
  }
  return audio;
}

// WhatsApp calls (whatsapp-calls.ts): on when KAPSO_API_KEY and KAPSO_WEBHOOK_SECRET are set too.
const callsSettings = callsConfig();
const calls = callsSettings
  ? new WhatsAppCalls(callsSettings, new KapsoCallActions(callsSettings.phoneNumberId, callsSettings.apiKey), {
      createMedia: () => new WebRtcCallMedia(),
      createConversation: (media) =>
        new CallVoice({
          audio: media as WebRtcCallMedia,
          startRecognizer: startStreamingRecognizer,
          ask: (text, onText) => manager.ask(text, (e) => e.type === "delta" && onText(e.text), "voice"),
          speak: (text) => (text === callGreeting() ? greetingAudio(text) : speakForCall(text)),
          greeting: callGreeting(),
          // Gemini's free tier allows 3 requests a minute: one request per reply, not per sentence.
          groupMs: geminiChosenForCalls() ? GEMINI_GROUP_MS : undefined,
        }),
      unavailable: () => {
        if (!isSpeechConfigured()) return "speech recognition (Azure) is not set up";
        if (!canSpeak()) return "no voice is set up";
        const limit = manager.usageLimit;
        if (limit?.status === "rejected" && (!limit.resetsAt || Date.parse(limit.resetsAt) > Date.now())) {
          return `the manager is out of usage until ${limit.resetsAt ?? "later"}`;
        }
        return null;
      },
    })
  : null;

function loadToken(): string {
  if (process.env.HUB_TOKEN) return process.env.HUB_TOKEN;
  const envFile = join(HUB_DIR, ".env");
  if (existsSync(envFile)) {
    const m = readFileSync(envFile, "utf8").match(/^HUB_TOKEN=(.+)$/m);
    if (m) return m[1].trim();
  }
  const token = randomBytes(32).toString("base64url");
  // Keep the other settings: an existing .env (e.g. copied from .env.example) only gets its token filled in.
  writeFileSync(envFile, withToken(existsSync(envFile) ? readFileSync(envFile, "utf8") : "", token), { mode: 0o600 });
  console.log(`Wrote a new HUB_TOKEN to ${envFile}`);
  return token;
}


function authorized(req: IncomingMessage): boolean {
  const got = Buffer.from((req.headers.authorization ?? "").replace(/^Bearer\s+/i, ""));
  const want = Buffer.from(TOKEN);
  return got.length === want.length && timingSafeEqual(got, want);
}

function json(res: ServerResponse, status: number, body: unknown): void {
  res.writeHead(status, { "content-type": "application/json; charset=utf-8" });
  res.end(JSON.stringify(body));
}

async function readBody(req: IncomingMessage, limit = 64 * 1024): Promise<any> {
  let size = 0;
  const chunks: Buffer[] = [];
  for await (const c of req) {
    size += c.length;
    if (size > limit) throw new Error("body too large");
    chunks.push(c as Buffer);
  }
  return chunks.length ? JSON.parse(Buffer.concat(chunks).toString("utf8")) : {};
}

/** A spoken sentence: 60 s of 16 kHz 16-bit mono is about 1.9 MB. */
const MAX_AUDIO_BYTES = 4 * 1024 * 1024;

async function readRawBody(req: IncomingMessage, limit: number): Promise<Buffer> {
  let size = 0;
  const chunks: Buffer[] = [];
  for await (const c of req) {
    size += c.length;
    if (size > limit) throw new Error("body too large");
    chunks.push(c as Buffer);
  }
  return Buffer.concat(chunks);
}

async function handle(req: IncomingMessage, res: ServerResponse): Promise<void> {
  const url = new URL(req.url ?? "/", "http://hub");
  if (url.pathname === "/api/health") return json(res, 200, { ok: true, speech: speechVoice() });
  // Kapso, not the app: no token, it signs every delivery instead.
  if (url.pathname === CALLS_WEBHOOK_PATH) {
    if (!calls) return json(res, 404, { error: "calls are not set up" });
    return calls.handleHttp(req, res);
  }
  // Clicked from a chat app on this Mac, so no token: it only hands back a
  // claude:// link, and the hub listens on localhost.
  const openSession = url.pathname.match(/^\/open\/((?:local_)?[0-9a-f-]{36})$/i);
  if (req.method === "GET" && openSession) {
    const localId = await desktopSessions.localIdFor(openSession[1]);
    if (!localId) {
      res.writeHead(404, { "content-type": "text/plain; charset=utf-8" });
      res.end("الـ session دي مش موجودة في تطبيق Claude على الماك (اتعملت من الترمينال أو اتمسحت).");
      return;
    }
    res.writeHead(302, { location: desktopDeepLink(localId), "cache-control": "no-store" });
    res.end();
    return;
  }
  if (!authorized(req)) return json(res, 401, { error: "unauthorized" });

  if (req.method === "GET" && url.pathname === "/api/projects") {
    const list = (await projects()).filter((p) => p.project !== "scratch" && p.project !== MANAGER_HOME_NAME);
    return json(res, 200, { projects: list });
  }

  if (req.method === "GET" && url.pathname === "/api/assistant") {
    return json(res, 200, { name: readAssistantName() });
  }

  if (req.method === "GET" && url.pathname === "/api/account") {
    return json(res, 200, { ...(await claudeAccount()), usageLimit: manager.usageLimit });
  }

  if (req.method === "POST" && url.pathname === "/api/account/sign-in") {
    try {
      return json(res, 200, { url: await signIn.start() });
    } catch (e) {
      return json(res, 502, { error: String((e as Error).message) });
    }
  }

  if (req.method === "POST" && url.pathname === "/api/account/sign-in/cancel") {
    signIn.cancel();
    return json(res, 200, { ok: true });
  }

  if (req.method === "POST" && url.pathname === "/api/account/sign-in/code") {
    const body = await readBody(req);
    const code = typeof body.code === "string" ? body.code.trim() : "";
    if (!code) return json(res, 400, { error: "code is required" });
    try {
      await signIn.complete(code);
    } catch (e) {
      const status = e instanceof SignInError ? 400 : 500;
      return json(res, status, { error: String((e as Error).message) });
    }
    manager.restartProcess();
    console.log(`${new Date().toISOString()} claude account changed`);
    return json(res, 200, await claudeAccount());
  }

  if (req.method === "GET" && url.pathname === "/api/updates") {
    const after = Number(url.searchParams.get("after") || 0);
    const limit = Math.min(Math.max(Number(url.searchParams.get("limit") || 20), 1), 100);
    return json(res, 200, { updates: updates.list(after, limit) });
  }

  const voiceNote = url.pathname.match(/^\/api\/updates\/(\d+)\/voice-note$/);
  if (req.method === "GET" && voiceNote) {
    const id = Number(voiceNote[1]);
    if (updates.get(id)?.voiceNote !== "ready") return json(res, 404, { error: "voice note not ready" });
    const file = voiceNotePath(id);
    res.writeHead(200, { "content-type": "audio/mp4", "content-length": statSync(file).size, "cache-control": "private, max-age=86400" });
    createReadStream(file).pipe(res);
    return;
  }

  const tail = url.pathname.match(/^\/api\/sessions\/([0-9a-f-]{36})\/tail$/i);
  if (req.method === "GET" && tail) {
    const n = Math.min(Number(url.searchParams.get("n") || 8), 30);
    const s = (await allSessions()).find((x) => x.sessionId === tail[1]);
    return json(res, 200, { messages: await sessionTail(tail[1], n, s?.cwd) });
  }

  if (req.method === "POST" && url.pathname === "/api/speech") {
    const body = await readBody(req);
    const text = typeof body.text === "string" ? body.text.trim() : "";
    if (!text) return json(res, 400, { error: "text is required" });
    if (!canSpeak()) return json(res, 503, { error: "speech is not configured on the hub" });
    try {
      const audio = await synthesize(text);
      res.writeHead(200, { "content-type": "audio/mpeg", "cache-control": "no-store" });
      Readable.fromWeb(audio as any).pipe(res);
    } catch (e) {
      const status = e instanceof SpeechServiceError ? 502 : 500;
      return json(res, status, { error: String((e as Error).message) });
    }
    return;
  }

  if (req.method === "POST" && url.pathname === "/api/transcribe") {
    if (!isSpeechConfigured()) return json(res, 503, { error: "speech is not configured on the hub" });
    const audio = await readRawBody(req, MAX_AUDIO_BYTES);
    if (!audio.length) return json(res, 400, { error: "audio is required" });
    try {
      return json(res, 200, { text: await transcribe(audio) });
    } catch (e) {
      const status = e instanceof SpeechServiceError ? 502 : 500;
      return json(res, status, { error: String((e as Error).message) });
    }
  }

  if (req.method === "POST" && url.pathname === "/api/chat/reset") {
    manager.reset();
    return json(res, 200, { ok: true });
  }

  if (req.method === "POST" && url.pathname === "/api/chat") {
    const body = await readBody(req);
    const text = typeof body.text === "string" ? body.text.trim() : "";
    if (!text) return json(res, 400, { error: "text is required" });
    const channel = body.channel === "voice" ? "voice" : "chat";
    res.writeHead(200, {
      "content-type": "text/event-stream; charset=utf-8",
      "cache-control": "no-cache",
      connection: "keep-alive",
    });
    const send = (e: ManagerEvent) => res.write(`event: ${e.type}\ndata: ${JSON.stringify(e)}\n\n`);
    await manager.ask(text, send, channel);
    res.end();
    return;
  }

  json(res, 404, { error: "not found" });
}

const httpServer = createServer((req, res) => {
  // One line per request (no headers, no bodies: they may hold the token or speech).
  const startedAt = Date.now();
  res.on("finish", () => {
    const path = (req.url ?? "/").split("?")[0];
    console.log(`${new Date().toISOString()} ${req.method} ${path} ${res.statusCode} ${Date.now() - startedAt}ms`);
  });
  handle(req, res).catch((e) => {
    console.error(e);
    if (!res.headersSent) json(res, 500, { error: String(e?.message ?? e) });
    else res.end();
  });
});

// Live speech recognition while the owner speaks (see live-transcription.ts).
httpServer.on("upgrade", (req, socket, head) => {
  const path = (req.url ?? "/").split("?")[0];
  if (path !== "/api/transcribe/stream" || !authorized(req)) {
    socket.end("HTTP/1.1 401 Unauthorized\r\n\r\n");
    return;
  }
  acceptLiveTranscription(req, socket, head);
});

httpServer.listen(PORT, HOST, () => console.log(`hub listening on http://${HOST}:${PORT}`));
