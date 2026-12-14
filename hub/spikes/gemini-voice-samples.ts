// Spike: three Egyptian sentences in a few Gemini voices (and Azure, for
// comparison), so the owner can pick a call voice by ear. Each sample is timed and
// transcribed back with Azure, to show how long a call would wait and whether
// the words come out right. Nothing in the hub changes.
//
//   node --import tsx spikes/gemini-voice-samples.ts [out-dir] [voice,voice,...] [model] [no-azure]
// The free tier allows 3 requests a minute per model, so requests are spaced (SAMPLE_GAP_MS, default 21 s).
import { mkdirSync, writeFileSync } from "node:fs";
import { join } from "node:path";
import { decodeToCallPcm } from "../src/call-media.js";
import { isGeminiConfigured, synthesizeWithGemini } from "../src/gemini-tts.js";
import { HUB_DIR } from "../src/paths.js";
import { synthesize, transcribe } from "../src/speech.js";
import { toWav16k } from "../src/whatsapp.js";

process.loadEnvFile(join(HUB_DIR, ".env"));
const out = process.argv[2] || join(HUB_DIR, "..", "voice-samples", "gemini");
const voices = (process.argv[3] || "ar-eg-assistant-11,ar-eg-techagent-12,ar-eg-concierge-4").split(",");
const model = process.argv[4] || undefined;
const withAzure = process.argv[5] !== "no-azure";
const gapMs = Number(process.env.SAMPLE_GAP_MS ?? 21_000);
let lastGemini = 0;
mkdirSync(out, { recursive: true });

const sentences = [
  "أهلاً، معاك المدير. قول اللي محتاجه.",
  "بصيت على booking، الـ PR اتعمله merge الصبح والتستات كلها عدّت.",
  "تمام، هبعت للـ session دي دلوقتي، وأول ما تخلص هقولك على طول.",
];

if (!isGeminiConfigured()) {
  console.log("GEMINI_API_KEY is missing or malformed in hub/.env");
  process.exit(1);
}

/** Lists the extended library's Egyptian voices, if the endpoint answers. */
try {
  const res = await fetch("https://generativelanguage.googleapis.com/v1beta/voices?language_code=ar-EG", {
    headers: { "x-goog-api-key": process.env.GEMINI_API_KEY! },
  });
  const text = await res.text();
  console.log(`Egyptian voices in the extended library (${res.status}): ${text.slice(0, 1500)}`);
} catch (e) {
  console.log(`voice list failed: ${(e as Error).message}`);
}

const pcmToWav = (pcm: Int16Array, rate: number) => {
  const b = Buffer.alloc(44);
  b.write("RIFF", 0); b.writeUInt32LE(36 + pcm.byteLength, 4); b.write("WAVEfmt ", 8); b.writeUInt32LE(16, 16);
  b.writeUInt16LE(1, 20); b.writeUInt16LE(1, 22); b.writeUInt32LE(rate, 24); b.writeUInt32LE(rate * 2, 28);
  b.writeUInt16LE(2, 32); b.writeUInt16LE(16, 34); b.write("data", 36); b.writeUInt32LE(pcm.byteLength, 40);
  return Buffer.concat([b, Buffer.from(pcm.buffer, pcm.byteOffset, pcm.byteLength)]);
};

for (const voice of withAzure ? [...voices, "azure"] : voices) {
  for (const [i, sentence] of sentences.entries()) {
    if (voice !== "azure") {
      const wait = lastGemini + gapMs - Date.now();
      if (wait > 0) await new Promise((r) => setTimeout(r, wait));
      lastGemini = Date.now();
    }
    const started = Date.now();
    try {
      const audio = voice === "azure" ? await synthesize(sentence) : await synthesizeWithGemini(sentence, { voice, model });
      const ms = Date.now() - started;
      // Decoded the way a call decodes it, so the file is what the owner would hear.
      const pcm = await decodeToCallPcm(audio as any);
      const file = join(out, `${voice === "azure" ? "azure" : `${model ?? "flash"}-${voice}`}-${i + 1}.wav`.replace("gemini-3.8-", ""));
      writeFileSync(file, pcmToWav(pcm, 48_000));
      const heard = await transcribe(await toWav16k(Buffer.from(pcmToWav(pcm, 48_000))));
      console.log(`${voice} #${i + 1}: ${ms} ms, ${(pcm.length / 48_000).toFixed(1)} s → ${file}\n   heard back: ${heard}`);
    } catch (e) {
      console.log(`${voice} #${i + 1}: FAILED after ${Date.now() - started} ms: ${(e as Error).message.slice(0, 300)}`);
    }
  }
}
