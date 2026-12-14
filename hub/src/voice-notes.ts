// Voice notes in the owner's own cloned voice, made by a local voice-cloning
// server with Icore Speech's HTTP API (POST /v1/speak, see buildSpeakRequest)
// (slow, ~20-35 s per sentence, so never used for live call replies).
//
//   ICORE_SPEECH_URL=http://localhost:8000
//   ICORE_SPEECH_TOKEN=...
//   ICORE_SPEECH_VOICE=my-voice          (optional; the server's default voice when unset)
//   ICORE_SPEECH_TONE=calm               (optional; empty = the voice's normal tone)
//   ICORE_SPEECH_ADDRESSEE=male          (optional; who is spoken to, for Arabic grammar)
import { execFile } from "node:child_process";
import { existsSync, mkdirSync, rmSync, writeFileSync } from "node:fs";
import { join } from "node:path";
import { promisify } from "node:util";
import { STATE_DIR } from "./updates.js";

const run = promisify(execFile);
export const VOICE_NOTES_DIR = join(STATE_DIR, "voice-notes");
const DEFAULT_TONE = "calm";
/** Icore Speech needs ~4 s of work per spoken second; keep a note to about a minute. */
const MAX_CHARACTERS = 600;

export function isVoiceNotesConfigured(): boolean {
  return /^https?:\/\//.test(process.env.ICORE_SPEECH_URL ?? "") && Boolean(process.env.ICORE_SPEECH_TOKEN);
}

export function voiceNotePath(id: number): string {
  return join(VOICE_NOTES_DIR, `${id}.m4a`);
}

/**
 * Turns a chat message into plain speakable text: no markdown, links, code or
 * table pipes, and cut at a sentence end when it is too long.
 */
export function speakableText(text: string, maxCharacters = MAX_CHARACTERS): string {
  let spoken = text
    .replace(/```[\s\S]*?```/g, " ")
    .replace(/`([^`]*)`/g, "$1")
    .replace(/\[([^\]]+)\]\([^)]+\)/g, "$1")
    .replace(/https?:\/\/\S+/g, " ")
    .replace(/^\s*\|?[\s:|-]+\|[\s:|-]*$/gm, " ")
    .replace(/[|*_#>~]/g, " ")
    .replace(/^\s*[-•]\s+/gm, "")
    .replace(/\s+/g, " ")
    .trim();
  if (spoken.length <= maxCharacters) return spoken;
  const cut = spoken.slice(0, maxCharacters);
  const lastStop = Math.max(cut.lastIndexOf("."), cut.lastIndexOf("،"), cut.lastIndexOf("؟"), cut.lastIndexOf("!"));
  // Cut at the last sentence end unless that would drop most of the text.
  spoken = lastStop >= maxCharacters / 3 ? cut.slice(0, lastStop + 1) : cut;
  return spoken.trim();
}

/** The request body Icore Speech's /v1/speak reads. */
export function buildSpeakRequest(text: string): Record<string, unknown> {
  const tone = process.env.ICORE_SPEECH_TONE ?? DEFAULT_TONE;
  return {
    text: speakableText(text),
    language: "ar",
    ...(process.env.ICORE_SPEECH_VOICE?.trim() ? { voice: process.env.ICORE_SPEECH_VOICE.trim() } : {}),
    ...(tone ? { tone } : {}),
    format: "wav",
    ...(process.env.ICORE_SPEECH_ADDRESSEE?.trim() ? { addressee: process.env.ICORE_SPEECH_ADDRESSEE.trim() } : {}),
  };
}

/** Makes one voice note at a time (Icore Speech is slow and memory hungry). */
export class VoiceNoteMaker {
  private chain: Promise<void> = Promise.resolve();

  make(id: number, text: string, onDone: (ok: boolean) => void): void {
    this.chain = this.chain.then(async () => {
      try {
        await this.render(id, text);
        onDone(true);
      } catch (e) {
        console.error(`voice note ${id} failed: ${(e as Error).message}`);
        onDone(false);
      }
    });
  }

  private async render(id: number, text: string): Promise<void> {
    const response = await fetch(`${process.env.ICORE_SPEECH_URL}/v1/speak`, {
      method: "POST",
      headers: { Authorization: `Bearer ${process.env.ICORE_SPEECH_TOKEN}`, "Content-Type": "application/json" },
      body: JSON.stringify(buildSpeakRequest(text)),
      signal: AbortSignal.timeout(5 * 60_000),
    });
    if (!response.ok) {
      const detail = (await response.text().catch(() => "")).slice(0, 200);
      throw new Error(`Icore Speech ${response.status} ${detail}`.trim());
    }
    mkdirSync(VOICE_NOTES_DIR, { recursive: true });
    const wav = join(VOICE_NOTES_DIR, `${id}.wav`);
    writeFileSync(wav, Buffer.from(await response.arrayBuffer()));
    try {
      // AAC in an .m4a is about a tenth of the WAV and plays everywhere.
      await run("/usr/bin/afconvert", ["-f", "m4af", "-d", "aac", "-b", "64000", wav, voiceNotePath(id)]);
    } finally {
      if (existsSync(wav)) rmSync(wav);
    }
  }
}
