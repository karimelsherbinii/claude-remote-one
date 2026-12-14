// Speech for voice calls through Azure AI Speech, in Egyptian Arabic both ways:
// text-to-speech for the manager's replies and speech-to-text for the owner's words.
// When ElevenLabs is set up (see elevenlabs.ts) it speaks the replies instead,
// and Azure stays as the recognizer and as the backup voice.
// The key stays on the Mac in hub/.env; the phone only ever talks to the hub.
//
//   AZURE_SPEECH_KEY=...          (Keys and Endpoint → KEY 1)
//   AZURE_SPEECH_REGION=eastus
//   AZURE_SPEECH_VOICE=ar-EG-ShakirNeural   (optional; ar-EG-SalmaNeural for a female voice)

import { elevenLabsModel, isElevenLabsConfigured, synthesizeWithElevenLabs } from "./elevenlabs.js";
import { geminiChosenForCalls, retryAfterMs, synthesizeWithGemini } from "./gemini-tts.js";
import { SpeechNotConfiguredError, SpeechServiceError } from "./speech-errors.js";

const DEFAULT_VOICE = "ar-EG-ShakirNeural";
const OUTPUT_FORMAT = "audio-48khz-96kbitrate-mono-mp3";
const MAX_CHARACTERS = 1500;

export { SpeechNotConfiguredError, SpeechServiceError };

/** Azure keys are letters and digits only (32 or 84 long). Anything else is a paste mistake. */
export function looksLikeAzureKey(key: string | undefined): boolean {
  return /^[A-Za-z0-9]{32,128}$/.test(key ?? "");
}

export function isSpeechConfigured(): boolean {
  return looksLikeAzureKey(process.env.AZURE_SPEECH_KEY) && Boolean(process.env.AZURE_SPEECH_REGION);
}

function azureVoice(): string {
  return process.env.AZURE_SPEECH_VOICE || DEFAULT_VOICE;
}

/** True when the hub can speak a reply, with either provider. */
export function canSpeak(): boolean {
  return isElevenLabsConfigured() || isSpeechConfigured();
}

/** Which voice speaks the replies, for the health check. */
export function speechVoice(): string | null {
  if (isElevenLabsConfigured()) return `elevenlabs:${elevenLabsModel()}`;
  return isSpeechConfigured() ? `azure:${azureVoice()}` : null;
}

/** The SSML document Azure reads. Text is escaped, so nothing in it becomes markup. */
export function buildSsml(text: string, voice: string): string {
  const escaped = text
    .slice(0, MAX_CHARACTERS)
    .replace(/&/g, "&amp;")
    .replace(/</g, "&lt;")
    .replace(/>/g, "&gt;")
    .replace(/"/g, "&quot;")
    .replace(/'/g, "&apos;");
  const language = voice.split("-").slice(0, 2).join("-");
  return `<speak version="1.0" xml:lang="${language}"><voice name="${voice}">${escaped}</voice></speak>`;
}

/**
 * Returns the spoken reply (MP3) as a stream: ElevenLabs when set up, Azure otherwise.
 * If ElevenLabs fails (monthly characters used up, service down), Azure speaks instead,
 * so a call never goes silent.
 */
/** After ElevenLabs refuses (no paid plan yet, quota used up), skip it for a while. */
const ELEVENLABS_PAUSE_MS = 10 * 60_000;
let elevenLabsPausedUntil = 0;

export async function synthesize(text: string): Promise<ReadableStream<Uint8Array>> {
  if (isElevenLabsConfigured() && Date.now() >= elevenLabsPausedUntil) {
    try {
      return await synthesizeWithElevenLabs(text);
    } catch (error) {
      if (!isSpeechConfigured()) throw error;
      // Asking again for every sentence would add a refused round trip each time.
      elevenLabsPausedUntil = Date.now() + ELEVENLABS_PAUSE_MS;
      console.warn(`${(error as Error).message}; speaking with Azure for the next 10 minutes`);
    }
  }
  return synthesizeWithAzure(text);
}

/** After Gemini fails (outage, bad key), calls speak with the usual voice for a while. */
const GEMINI_PAUSE_MS = 10 * 60_000;
let geminiPausedUntil = 0;

/**
 * A sentence for a WhatsApp call: Gemini (WAV) when HUB_CALL_VOICE=gemini, else
 * the usual voice (MP3 stream). Either way ffmpeg decodes it for the call.
 */
export async function synthesizeForCall(text: string): Promise<ReadableStream<Uint8Array> | Buffer> {
  if (geminiChosenForCalls() && Date.now() >= geminiPausedUntil) {
    try {
      return await synthesizeWithGemini(text);
    } catch (error) {
      // Over the free tier's few requests a minute: back as soon as Google allows, not 10 minutes later.
      const wait = retryAfterMs((error as Error).message) ?? GEMINI_PAUSE_MS;
      geminiPausedUntil = Date.now() + wait;
      console.warn(`${(error as Error).message.slice(0, 160)}; calls speak with the usual voice for ${Math.round(wait / 1000)} s`);
    }
  }
  return synthesize(text);
}

async function synthesizeWithAzure(text: string): Promise<ReadableStream<Uint8Array>> {
  if (!isSpeechConfigured()) throw new SpeechNotConfiguredError("Azure speech key or region is missing in hub/.env");
  const region = process.env.AZURE_SPEECH_REGION!;
  const response = await fetch(`https://${region}.tts.speech.microsoft.com/cognitiveservices/v1`, {
    method: "POST",
    headers: {
      "Ocp-Apim-Subscription-Key": process.env.AZURE_SPEECH_KEY!,
      "Content-Type": "application/ssml+xml",
      "X-Microsoft-OutputFormat": OUTPUT_FORMAT,
      "User-Agent": "command-center-hub",
    },
    body: buildSsml(text, azureVoice()),
  });
  if (!response.ok || !response.body) {
    // Azure's error text never contains the key; keep it short anyway.
    const detail = (await response.text().catch(() => "")).slice(0, 200);
    throw new SpeechServiceError(response.status, `Azure speech failed (${response.status}) ${detail}`.trim());
  }
  return response.body;
}

/** The language the owner speaks in calls. */
export const TRANSCRIPTION_LANGUAGE = "ar-EG";

/** Recognition statuses that mean "nothing was said", not a failure. */
const SILENT_STATUSES = new Set(["NoMatch", "InitialSilenceTimeout", "BabbleTimeout"]);

/**
 * Turns one spoken sentence (16 kHz mono 16-bit PCM WAV, up to 60 s) into text.
 * Returns "" when nothing was said.
 */
export async function transcribe(wav: Uint8Array): Promise<string> {
  if (!isSpeechConfigured()) throw new SpeechNotConfiguredError("Azure speech key or region is missing in hub/.env");
  const region = process.env.AZURE_SPEECH_REGION!;
  const url =
    `https://${region}.stt.speech.microsoft.com/speech/recognition/conversation/cognitiveservices/v1` +
    `?language=${TRANSCRIPTION_LANGUAGE}&format=simple&profanity=raw`;
  const response = await fetch(url, {
    method: "POST",
    headers: {
      "Ocp-Apim-Subscription-Key": process.env.AZURE_SPEECH_KEY!,
      "Content-Type": "audio/wav; codecs=audio/pcm; samplerate=16000",
      Accept: "application/json",
    },
    body: new Blob([new Uint8Array(wav)]),
  });
  if (!response.ok) {
    const detail = (await response.text().catch(() => "")).slice(0, 200);
    throw new SpeechServiceError(response.status, `Azure transcription failed (${response.status}) ${detail}`.trim());
  }
  const result = (await response.json()) as { RecognitionStatus?: string; DisplayText?: string };
  if (result.RecognitionStatus === "Success") return (result.DisplayText ?? "").trim();
  if (SILENT_STATUSES.has(result.RecognitionStatus ?? "")) return "";
  throw new SpeechServiceError(502, `Azure transcription status ${result.RecognitionStatus}`);
}
