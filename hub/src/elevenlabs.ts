// Spoken replies through ElevenLabs, whose Egyptian voices speak real colloquial
// Egyptian (Azure's Egyptian voices sound close to Modern Standard Arabic).
// Optional: without these settings the hub speaks with Azure.
//
//   ELEVENLABS_API_KEY=...       (elevenlabs.io → Developers → API keys)
//   ELEVENLABS_VOICE_ID=...      (an Egyptian voice from the Voice Library)
//   ELEVENLABS_MODEL=eleven_flash_v2_5   (optional; the fastest model)

import { SpeechServiceError } from "./speech-errors.js";

const DEFAULT_MODEL = "eleven_flash_v2_5";
const OUTPUT_FORMAT = "mp3_44100_64";
const MAX_CHARACTERS = 1500;

/** Only these models accept a language hint; the others reject it. */
const MODELS_WITH_LANGUAGE_HINT = new Set(["eleven_flash_v2_5", "eleven_turbo_v2_5"]);

/** ElevenLabs keys are "sk_" plus letters/digits (older keys have no prefix). Anything else is a paste mistake. */
export function looksLikeElevenLabsKey(key: string | undefined): boolean {
  return /^(sk_)?[A-Za-z0-9]{32,64}$/.test(key ?? "");
}

export function isElevenLabsConfigured(): boolean {
  return looksLikeElevenLabsKey(process.env.ELEVENLABS_API_KEY) && /^[A-Za-z0-9]{10,40}$/.test(process.env.ELEVENLABS_VOICE_ID ?? "");
}

export function elevenLabsModel(): string {
  return process.env.ELEVENLABS_MODEL || DEFAULT_MODEL;
}

/** The request body ElevenLabs reads. */
export function buildElevenLabsRequest(text: string, model: string): Record<string, unknown> {
  return {
    text: text.slice(0, MAX_CHARACTERS),
    model_id: model,
    ...(MODELS_WITH_LANGUAGE_HINT.has(model) ? { language_code: "ar" } : {}),
  };
}

/** Returns the spoken audio (MP3) as a stream. */
export async function synthesizeWithElevenLabs(text: string): Promise<ReadableStream<Uint8Array>> {
  const voice = process.env.ELEVENLABS_VOICE_ID!;
  const response = await fetch(
    `https://api.elevenlabs.io/v1/text-to-speech/${voice}/stream?output_format=${OUTPUT_FORMAT}`,
    {
      method: "POST",
      headers: {
        "xi-api-key": process.env.ELEVENLABS_API_KEY!,
        "Content-Type": "application/json",
        Accept: "audio/mpeg",
      },
      body: JSON.stringify(buildElevenLabsRequest(text, elevenLabsModel())),
      // A stuck connection must not hold a call's sentence; Azure takes over.
      signal: AbortSignal.timeout(6_000),
    },
  );
  if (!response.ok || !response.body) {
    // ElevenLabs' error text never contains the key; keep it short anyway.
    const detail = (await response.text().catch(() => "")).slice(0, 200);
    throw new SpeechServiceError(response.status, `ElevenLabs speech failed (${response.status}) ${detail}`.trim());
  }
  return response.body;
}
