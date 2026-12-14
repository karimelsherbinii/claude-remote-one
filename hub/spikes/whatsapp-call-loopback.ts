// Spike: a whole WhatsApp call on this Mac, with no Meta and no Kapso.
// A second WebRTC peer plays Meta: it makes the SDP offer, the hub's call code
// answers it (the fake Kapso applies the answer, as Meta would), the "caller"
// speaks a question synthesized by the hub's own voice, and records what comes
// back. The hub side is the real thing: WebRtcCallMedia, CallVoice, Azure's
// streaming recognizer and synthesize(); only the manager is a stub here.
// What the caller heard is transcribed at the end, to show greeting and answer arrived.
//
//   node --import tsx spikes/whatsapp-call-loopback.ts [path/to/hub/.env]
import { createRequire } from "node:module";
import { join } from "node:path";
import { decodeToCallPcm, toRecognizerPcm, WebRtcCallMedia } from "../src/call-media.js";
import { CallVoice } from "../src/call-voice.js";
import { startStreamingRecognizer } from "../src/live-transcription.js";
import { HUB_DIR } from "../src/paths.js";
import { synthesize, transcribe } from "../src/speech.js";
import { WhatsAppCalls, type CallAction } from "../src/whatsapp-calls.js";

process.loadEnvFile(process.argv[2] ?? join(HUB_DIR, ".env"));
const wrtc = createRequire(import.meta.url)("@roamhq/wrtc");
const t0 = Date.now();
const at = () => `${((Date.now() - t0) / 1000).toFixed(2)}s`;
const sleep = (ms: number) => new Promise((r) => setTimeout(r, ms));

// --- "Meta": the caller's side -------------------------------------------------
const caller = new wrtc.RTCPeerConnection();
const callerSource = new wrtc.nonstandard.RTCAudioSource();
caller.addTrack(callerSource.createTrack());
const heard: Int16Array[] = [];
caller.ontrack = (e: any) => {
  const sink = new wrtc.nonstandard.RTCAudioSink(e.track);
  sink.ondata = (d: any) => heard.push(toRecognizerPcm(d.samples, d.sampleRate, d.channelCount));
};
await caller.setLocalDescription(await caller.createOffer());
await sleep(300);
const offer = caller.localDescription.sdp as string;

/** Sends 48 kHz PCM as the caller's microphone, in real time, then silence. */
let mic: Int16Array = new Int16Array(0);
let micAt = 0;
const micTimer = setInterval(() => {
  const frame = new Int16Array(480);
  const part = mic.subarray(micAt, micAt + 480);
  frame.set(part);
  micAt += part.length;
  callerSource.onData({ samples: frame, sampleRate: 48000, bitsPerSample: 16, channelCount: 1, numberOfFrames: 480 });
}, 10);

// --- The hub's side -------------------------------------------------------------
const actions = {
  log: [] as string[],
  async act(callId: string, action: CallAction, sdp?: string) {
    actions.log.push(action);
    console.log(at(), "kapso", action);
    if (action === "pre_accept" && sdp) await caller.setRemoteDescription({ type: "answer", sdp });
    return { ok: true } as const;
  },
};
const asked: string[] = [];
const calls = new WhatsAppCalls(
  { phoneNumberId: "P", owner: "201000000000", ownerUserId: null, apiKey: "-", webhookSecret: "-" },
  actions,
  {
    createMedia: () => new WebRtcCallMedia(),
    createConversation: (media) =>
      new CallVoice({
        audio: media as WebRtcCallMedia,
        startRecognizer: startStreamingRecognizer,
        ask: async (text, onText) => {
          asked.push(text);
          console.log(at(), "manager asked:", text);
          const reply = "كله تمام. عندك تلات مشاريع شغالة دلوقتي.";
          onText(reply);
          return { text: reply, error: null };
        },
        speak: async (text) => {
          const s = Date.now();
          const pcm = await decodeToCallPcm(await synthesize(text));
          console.log(at(), `spoke "${text}" (${Date.now() - s}ms to synthesize)`);
          return pcm;
        },
        greeting: "أهلاً، معاك المدير. قول.",
      }),
    unavailable: () => null,
    log: (l) => console.log(at(), l),
  },
);

calls.receive(
  {
    entry: [{ changes: [{ field: "calls", value: { metadata: { phone_number_id: "P" }, calls: [{ id: "wacid.LOOP", event: "connect", direction: "USER_INITIATED", from: "201000000000", session: { sdp_type: "offer", sdp: offer } }] } }] }],
  },
  "loop-1",
);

// Wait for the greeting, then ask a question.
const question = await decodeToCallPcm(await synthesize("إزيك، أخبار المشاريع إيه النهارده؟"));
await sleep(4000);
console.log(at(), "caller speaks");
mic = question;
micAt = 0;
await sleep(question.length / 48 + 9000);

calls.receive({ entry: [{ changes: [{ field: "calls", value: { metadata: { phone_number_id: "P" }, calls: [{ id: "wacid.LOOP", event: "terminate" }] } }] }] }, "loop-2");
clearInterval(micTimer);
caller.close();

// --- What did the caller hear? ---------------------------------------------------
const all = new Int16Array(heard.reduce((n, h) => n + h.length, 0));
let o = 0;
for (const h of heard) (all.set(h, o), (o += h.length));
const loud = all.reduce((n, v) => n + (Math.abs(v) > 500 ? 1 : 0), 0);
console.log(at(), `caller received ${(all.length / 16000).toFixed(1)}s of audio, ${((loud / 16000) || 0).toFixed(1)}s of it loud`);
const wavHeader = (n: number) => {
  const b = Buffer.alloc(44);
  b.write("RIFF", 0); b.writeUInt32LE(36 + n * 2, 4); b.write("WAVEfmt ", 8); b.writeUInt32LE(16, 16); b.writeUInt16LE(1, 20); b.writeUInt16LE(1, 22);
  b.writeUInt32LE(16000, 24); b.writeUInt32LE(32000, 28); b.writeUInt16LE(2, 32); b.writeUInt16LE(16, 34); b.write("data", 36); b.writeUInt32LE(n * 2, 40);
  return b;
};
const trimmed = all.subarray(0, Math.min(all.length, 16000 * 55));
const text = await transcribe(Buffer.concat([wavHeader(trimmed.length), Buffer.from(trimmed.buffer, trimmed.byteOffset, trimmed.byteLength)]));
console.log(at(), "kapso actions:", actions.log.join(" → "));
console.log(at(), "manager was asked:", JSON.stringify(asked));
console.log(at(), "caller heard:", text);
process.exit(0);
