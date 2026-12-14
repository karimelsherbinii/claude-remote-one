// Spoken call replies through Google's Gemini TTS, which lists Egyptian Arabic
// among its languages and has a free tier (on which Google may use the text to
// improve its products: whoever turns it on accepts that). Off until chosen:
//
//   GEMINI_API_KEY=...          (aistudio.google.com → Get API key)
//   HUB_CALL_VOICE=gemini       (use it for WhatsApp calls; Azure stays the backup)
//   GEMINI_TTS_VOICE=Achird     (optional: a prebuilt voice name)
//   GEMINI_TTS_MODEL=gemini-3.8-flash-tts   (optional; gemini-3.8-flash-lite-tts is faster)
//   GEMINI_TTS_STYLE=...        (optional: how it should sound, in words)
//
// The 3.8 TTS models are served by the Interactions endpoint (v1beta).
import { SpeechServiceError } from "./speech-errors.js";

const ENDPOINT = "https://generativelanguage.googleapis.com/v1beta/interactions";
export const DEFAULT_GEMINI_MODEL = "gemini-3.8-flash-tts";
export const DEFAULT_GEMINI_VOICE = "Achird";
/** The text stays a verbatim transcript; the accent and manner go here. */
export const DEFAULT_GEMINI_STYLE =
  "Natural colloquial Cairene Egyptian Arabic (عامية مصرية), not Modern Standard Arabic. " +
  "Speak with a smile: warm, cheerful, polite and respectful, like a helpful colleague glad to hear from the boss on the phone. " +
  "Never cold, bored, curt, annoyed or sarcastic. Gentle rising, friendly intonation on questions. Normal conversational pace.";
const MAX_CHARACTERS = 1500;
/** A stuck request must not hold a call's sentence; Azure takes over. */
const TIMEOUT_MS = 8_000;

/**
 * Google API keys: the classic 39-character "AIza…" or AI Studio's newer, longer
 * form with dots. Letters, digits, ".", "-" and "_" only; quotes or spaces are a paste mistake.
 */
export function looksLikeGeminiKey(key: string | undefined): boolean {
  return /^[A-Za-z0-9._-]{30,100}$/.test(key ?? "");
}

export function isGeminiConfigured(): boolean {
  return looksLikeGeminiKey(process.env.GEMINI_API_KEY);
}

/** True when calls should speak with Gemini (chosen in .env, and the key is there). */
export function geminiChosenForCalls(): boolean {
  return process.env.HUB_CALL_VOICE?.trim().toLowerCase() === "gemini" && isGeminiConfigured();
}

export interface GeminiVoiceOptions {
  model?: string;
  voice?: string;
  style?: string;
}

/** The request body for one sentence, single speaker, WAV back. */
export function buildGeminiRequest(text: string, options: GeminiVoiceOptions = {}): Record<string, unknown> {
  return {
    model: options.model || process.env.GEMINI_TTS_MODEL || DEFAULT_GEMINI_MODEL,
    input: [
      {
        type: "user_input",
        content: [
          {
            type: "text",
            text: text.slice(0, MAX_CHARACTERS),
            annotations: [{ type: "speech_metadata", style: options.style || process.env.GEMINI_TTS_STYLE || DEFAULT_GEMINI_STYLE }],
          },
        ],
      },
    ],
    response_format: { type: "audio" },
    generation_config: { speech_config: [{ voice: options.voice || process.env.GEMINI_TTS_VOICE || DEFAULT_GEMINI_VOICE }] },
  };
}

/** The audio bytes in an Interactions response: steps[type=model_output].content[type=audio].data (base64). */
export function geminiAudio(response: any): Buffer | null {
  for (const step of Array.isArray(response?.steps) ? response.steps : []) {
    if (step?.type && step.type !== "model_output") continue;
    for (const block of Array.isArray(step?.content) ? step.content : []) {
      if (block?.type === "audio" && typeof block.data === "string" && block.data) return Buffer.from(block.data, "base64");
    }
  }
  // The SDK's shortcut, in case the REST response carries it too.
  const shortcut = response?.output_audio?.data;
  return typeof shortcut === "string" && shortcut ? Buffer.from(shortcut, "base64") : null;
}

/** How long Google asks to wait after a rate-limit refusal ("Please retry in 7h54m43s"), or null. */
export function retryAfterMs(message: string): number | null {
  const m = message.match(/retry in\s+(?:(\d+)h)?(?:(\d+)m(?!s))?(?:([\d.]+)s)?/i);
  if (!m || (!m[1] && !m[2] && !m[3])) return null;
  return Math.ceil(((Number(m[1] ?? 0) * 60 + Number(m[2] ?? 0)) * 60 + Number(m[3] ?? 0)) * 1000);
}

/** One sentence as audio (WAV, 24 kHz mono). */
export async function synthesizeWithGemini(text: string, options: GeminiVoiceOptions = {}, fetchImpl: typeof fetch = fetch): Promise<Buffer> {
  const response = await fetchImpl(ENDPOINT, {
    method: "POST",
    headers: { "x-goog-api-key": process.env.GEMINI_API_KEY!, "Content-Type": "application/json" },
    body: JSON.stringify(buildGeminiRequest(text, options)),
    signal: AbortSignal.timeout(TIMEOUT_MS),
  });
  if (!response.ok) {
    // Google's error text never contains the key; keep it short anyway.
    const detail = (await response.text().catch(() => "")).slice(0, 300);
    throw new SpeechServiceError(response.status, `Gemini speech failed (${response.status}) ${detail}`.trim());
  }
  const audio = geminiAudio(await response.json());
  if (!audio?.length) throw new SpeechServiceError(502, "Gemini speech returned no audio");
  return audio;
}
