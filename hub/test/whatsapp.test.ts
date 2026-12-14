import assert from "node:assert/strict";
import { existsSync, mkdtempSync, readFileSync } from "node:fs";
import { tmpdir } from "node:os";
import { join } from "node:path";
import { test } from "node:test";
import {
  chunks,
  kapsoTranscript,
  templateParam,
  toWhatsApp,
  WhatsAppChannel,
  whatsappConfig,
  WINDOW_MS,
  type InboundMessage,
  type WhatsAppMedia,
  type WhatsAppTransport,
} from "../src/whatsapp.js";

const OWNER = "201000000000";
const config = { phoneNumberId: "1", owner: OWNER, templateName: "claude_update", templateLanguage: "ar", pollMs: 10_000 };

const quotes: Record<string, { text: string; fromOwner: boolean }> = {
  "wamid.notice": { text: "✅ *Alf-Sunnah*\nالبيلد لسه بيخلص، والإنتاج بأمرك.", fromOwner: false },
};

function fakeTransport(inbound: InboundMessage[] = [], typing: (id: string) => Promise<void> = async () => {}) {
  const sent: string[] = [];
  const templates: string[] = [];
  const typed: string[] = [];
  /** Everything the channel did, in order: "typing:<id>", "send:<text>" (asks are added by the test). */
  const events: string[] = [];
  const transport: WhatsAppTransport = {
    listInbound: async () => inbound,
    sendText: async (_to, text) => void (sent.push(text), events.push(`send:${text}`)),
    sendTemplate: async (_to, _name, _lang, param) => void templates.push(param),
    getMessage: async (id) => quotes[id] ?? null,
    typing: (id) => (typed.push(id), events.push(`typing:${id}`), typing(id)),
  };
  return { transport, sent, templates, typed, events, inbound };
}

const sleep = (ms: number) => new Promise((r) => setTimeout(r, ms));

function fakeManager(reply = "تمام") {
  const asked: string[] = [];
  let resets = 0;
  return {
    asked,
    resets: () => resets,
    ask: async (text: string) => (asked.push(text), { text: reply, error: null }),
    reset: () => void resets++,
  };
}

const stateFile = () => join(mkdtempSync(join(tmpdir(), "wa-")), "whatsapp.json");
const msg = (id: string, at: number, text: string, from = OWNER): InboundMessage => ({ id, from, at, type: "text", text });

test("config is off until the number and the owner are set", () => {
  assert.equal(whatsappConfig({}), null);
  assert.equal(whatsappConfig({ WHATSAPP_PHONE_NUMBER_ID: "1" }), null);
  const c = whatsappConfig({ WHATSAPP_PHONE_NUMBER_ID: "1", WHATSAPP_OWNER: "+2010" });
  assert.equal(c?.owner, "2010");
  assert.equal(c?.templateName, null);
});

test("markdown becomes WhatsApp formatting", () => {
  assert.equal(toWhatsApp("## Done\n**two** PRs"), "*Done*\n*two* PRs");
});

test("long replies are split at line breaks", () => {
  const parts = chunks("a".repeat(30) + "\n" + "b".repeat(30), 40);
  assert.deepEqual(parts, ["a".repeat(30), "b".repeat(30)]);
});

test("template parameters are one line", () => {
  assert.equal(templateParam("خلصت\n\n  الـ PR\tاتعمل"), "خلصت الـ PR اتعمل");
});

test("answers new messages from the owner once, ignores others and old ones", async () => {
  let now = 1_000_000;
  const t = fakeTransport();
  const m = fakeManager("رد المدير");
  const channel = new WhatsAppChannel(config, t.transport, m, stateFile(), () => now);
  t.inbound.push(msg("old", now - 5_000, "قديمة"), msg("x", now + 1_000, "spam", "201999999999"));
  t.inbound.push(msg("a", now + 2_000, "إيه الأخبار؟"));
  await channel.poll();
  await channel.poll();
  assert.deepEqual(m.asked, ["إيه الأخبار؟"]);
  assert.deepEqual(t.sent, ["رد المدير"]);
});

test("/new starts a fresh manager conversation", async () => {
  const now = 1_000_000;
  const t = fakeTransport([msg("a", now + 1, "/new")]);
  const m = fakeManager();
  await new WhatsAppChannel(config, t.transport, m, stateFile(), () => now).poll();
  assert.equal(m.resets(), 1);
  assert.equal(m.asked.length, 0);
});

test("updates go as text inside the 24 h window and as the template after it", async () => {
  let now = 1_000_000;
  const t = fakeTransport([msg("a", now + 1, "hi")]);
  const channel = new WhatsAppChannel(config, t.transport, fakeManager(), stateFile(), () => now);
  await channel.poll();
  await channel.notify("الـ session خلصت");
  assert.equal(t.sent.at(-1), "الـ session خلصت");
  now += WINDOW_MS + 1;
  await channel.notify("الـ session\nمحتاجاك");
  assert.deepEqual(t.templates, ["الـ session محتاجاك"]);
});

test("a manager error is reported instead of a silent drop", async () => {
  const now = 1_000_000;
  const t = fakeTransport([msg("a", now + 1, "hi")]);
  const m = { ask: async () => ({ text: "", error: "usage limit reached" }), reset: () => {} };
  await new WhatsAppChannel(config, t.transport, m, stateFile(), () => now).poll();
  assert.deepEqual(t.sent, ["⚠️ usage limit reached"]);
});

test("shows typing on the owner's message before asking the manager", async () => {
  const now = 1_000_000;
  const t = fakeTransport([msg("wamid.A", now + 1, "إيه الأخبار؟")]);
  const m = {
    ask: async (text: string) => (t.events.push(`ask:${text}`), { text: "تمام", error: null }),
    reset: () => {},
  };
  await new WhatsAppChannel(config, t.transport, m, stateFile(), () => now).poll();
  assert.deepEqual(t.events, ["typing:wamid.A", "ask:إيه الأخبار؟", "send:تمام"]);
});

test("typing repeats while a long answer is prepared and stops once it is sent", async () => {
  const now = 1_000_000;
  const t = fakeTransport([msg("wamid.B", now + 1, "راجع الـ PR")]);
  const m = { ask: async () => (await sleep(70), { text: "خلصت", error: null }), reset: () => {} };
  await new WhatsAppChannel(config, t.transport, m, stateFile(), () => now, 20).poll();
  assert.ok(t.typed.length >= 3, `typing sent ${t.typed.length} times`);
  assert.ok(t.typed.every((id) => id === "wamid.B"));
  assert.equal(t.events.at(-1), "send:خلصت");
  const after = t.typed.length;
  await sleep(60);
  assert.equal(t.typed.length, after, "typing went on after the reply");
});

test("typing stops when the manager fails too", async () => {
  const now = 1_000_000;
  const t = fakeTransport([msg("wamid.C", now + 1, "hi")]);
  const m = { ask: async () => (await sleep(30), Promise.reject(new Error("boom"))), reset: () => {} };
  await assert.rejects(new WhatsAppChannel(config, t.transport, m, stateFile(), () => now, 10).poll(), /boom/);
  const after = t.typed.length;
  await sleep(40);
  assert.equal(t.typed.length, after);
});

test("a failed typing call never blocks the reply", async () => {
  const now = 1_000_000;
  const t = fakeTransport([msg("wamid.D", now + 1, "hi")], async () => {
    throw new Error("kapso down");
  });
  const m = fakeManager("الرد وصل");
  const errors: unknown[] = [];
  const original = console.error;
  console.error = (...args: unknown[]) => void errors.push(args.join(" "));
  try {
    await new WhatsAppChannel(config, t.transport, m, stateFile(), () => now, 10).poll();
  } finally {
    console.error = original;
  }
  assert.deepEqual(t.sent, ["الرد وصل"]);
  assert.match(String(errors[0]), /whatsapp typing failed: kapso down/);
});

const media = (type: "audio" | "image", transcript: string | null = null, caption = ""): InboundMessage => ({
  id: `wamid.${type}`,
  from: OWNER,
  at: 1_000_001,
  type,
  text: "",
  media: { url: `https://kapso.test/${type}`, mimeType: type === "audio" ? "audio/ogg; codecs=opus" : "image/png", caption, transcript },
});

function fakeMedia(opts: { heard?: string; fail?: boolean } = {}) {
  const transcribed: number[] = [];
  const tools: WhatsAppMedia = {
    download: async (url) => {
      if (opts.fail) throw new Error("404");
      return Buffer.from(`bytes of ${url}`);
    },
    transcribe: async (audio) => (transcribed.push(audio.length), opts.heard ?? ""),
    imageDir: mkdtempSync(join(tmpdir(), "wa-img-")),
  };
  return { tools, transcribed };
}

const channelWith = (t: ReturnType<typeof fakeTransport>, m: ReturnType<typeof fakeManager>, tools: WhatsAppMedia | null) =>
  new WhatsAppChannel(config, t.transport, m, stateFile(), () => 1_000_000, 20_000, tools);

test("Kapso's transcript is read from the message content, without bidi marks", () => {
  assert.equal(kapsoTranscript("Audio attached (a.ogg) [Size: 23 KB]\n\nTranscript: \u202bفيه project اسمه أهل السنة\u202c"), "فيه project اسمه أهل السنة");
  assert.equal(kapsoTranscript("Audio attached (a.ogg)"), null);
  assert.equal(kapsoTranscript(undefined), null);
});

test("a voice note reaches the manager as its words, using Kapso's transcript", async () => {
  const t = fakeTransport([media("audio", "شوف ألف سنة خلصت ولا لأ")]);
  const m = fakeManager("لسه شغالة");
  const { tools, transcribed } = fakeMedia();
  await channelWith(t, m, tools).poll();
  assert.equal(m.asked.length, 1);
  assert.match(m.asked[0], /voice note/);
  assert.match(m.asked[0], /شوف ألف سنة خلصت ولا لأ$/);
  assert.deepEqual(transcribed, []);
  assert.deepEqual(t.sent, ["لسه شغالة"]);
});

test("without Kapso's transcript the voice note is downloaded and transcribed here", async () => {
  const t = fakeTransport([media("audio")]);
  const m = fakeManager();
  const { tools, transcribed } = fakeMedia({ heard: "ابعتلي حالة الـ PR" });
  await channelWith(t, m, tools).poll();
  assert.equal(transcribed.length, 1);
  assert.match(m.asked[0], /ابعتلي حالة الـ PR$/);
});

test("a silent or unreadable voice note is answered without asking the manager", async () => {
  for (const opts of [{ heard: "" }, { fail: true }]) {
    const t = fakeTransport([media("audio")]);
    const m = fakeManager();
    await channelWith(t, m, fakeMedia(opts).tools).poll();
    assert.equal(m.asked.length, 0);
    assert.equal(t.sent.length, 1);
    assert.match(t.sent[0], /الفويس/);
  }
});

test("a picture is saved where the manager can open it, with its caption", async () => {
  const t = fakeTransport([media("image", null, "إيه الإيرور ده؟")]);
  const m = fakeManager("ده null check");
  const { tools } = fakeMedia();
  await channelWith(t, m, tools).poll();
  const path = m.asked[0].match(/saved at (\S+\.png)\./)?.[1];
  assert.ok(path && path.startsWith(tools.imageDir), m.asked[0]);
  assert.ok(existsSync(path!));
  assert.equal(readFileSync(path!, "utf8"), "bytes of https://kapso.test/image");
  assert.match(m.asked[0], /إيه الإيرور ده؟$/);
  assert.deepEqual(t.sent, ["ده null check"]);
});

test("a picture that cannot be downloaded is reported, and other kinds are declined", async () => {
  const t = fakeTransport([media("image"), { id: "v", from: OWNER, at: 1_000_002, type: "video", text: "" }]);
  const m = fakeManager();
  await channelWith(t, m, fakeMedia({ fail: true }).tools).poll();
  assert.equal(m.asked.length, 0);
  assert.match(t.sent[0], /الصورة/);
  assert.match(t.sent[1], /الكتابة والفويس والصور/);
});

test("a reply carries the message it quotes, so the manager knows what it is about", async () => {
  const t = fakeTransport([{ ...msg("a", 1_000_001, "تمام ارفعها"), replyTo: "wamid.notice" }]);
  const m = fakeManager();
  await new WhatsAppChannel(config, t.transport, m, stateFile(), () => 1_000_000).poll();
  assert.match(m.asked[0], /replying to this message sent to them/);
  assert.match(m.asked[0], /Alf-Sunnah/);
  assert.match(m.asked[0], /تمام ارفعها$/);
});

test("a reply whose quote cannot be loaded still reaches the manager", async () => {
  const t = fakeTransport([{ ...msg("a", 1_000_001, "تمام"), replyTo: "wamid.gone" }]);
  const m = fakeManager();
  await new WhatsAppChannel(config, t.transport, m, stateFile(), () => 1_000_000).poll();
  assert.match(m.asked[0], /could not be loaded\.\]\nتمام$/);
});
