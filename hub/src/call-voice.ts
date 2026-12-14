// The conversation on a live WhatsApp call: the owner's voice → Azure's streaming
// recognizer (Egyptian Arabic) → the manager, framed as a voice call → its
// answer spoken sentence by sentence (ElevenLabs, else Azure) → the call.
//
// Turn-taking: a sentence counts as finished after Azure's segment silence;
// the hub then waits a moment more in case the owner goes on, and sends what was said
// to the manager. If the owner starts talking while the manager is speaking, the
// rest of that answer is dropped (the owner interrupted it).
import type { CallAudio } from "./call-media.js";
import type { RecognizerHandlers, StreamingRecognizer } from "./live-transcription.js";
import type { CallConversation } from "./whatsapp-calls.js";

/** After a finished sentence, how long the hub waits for more before asking the manager. */
const SETTLE_MS = 300;
/** A partial this short (a breath, "ا") is not the owner talking over the answer. */
const MIN_INTERRUPT_CHARS = 2;
/** Fewer characters than this heard so far, and the hub waits twice as long for more. */
const SHORT_UTTERANCE_CHARS = 12;
export const CALL_TROUBLE = "معلش، حصلت مشكلة عندي ومقدرتش أرد. جرب تاني.";

export interface CallVoiceDeps {
  audio: CallAudio;
  startRecognizer(handlers: RecognizerHandlers): StreamingRecognizer;
  /** The manager, asked as a voice call; `onText` gets its answer as it is written. */
  ask(text: string, onText: (delta: string) => void): Promise<{ text: string; error: string | null }>;
  /** Text to 48 kHz mono PCM. */
  speak(text: string): Promise<Int16Array>;
  greeting: string;
  log?: (line: string) => void;
  settleMs?: number;
  /**
   * Speak whole stretches instead of single sentences: finished sentences wait
   * until the manager pauses this long (or ends), then go to `speak` together.
   * For a voice with few requests a minute (Gemini's free tier): a reply costs
   * one request, or two when the manager says "ثواني، هبص" before its tools.
   */
  groupMs?: number;
}

/** Removes what should not be read aloud (markdown marks, links). */
export function speakable(text: string): string {
  return text
    .replace(/https?:\/\/\S+/g, "")
    .replace(/[*_#`>|]+/g, "")
    .replace(/\s+/g, " ")
    .trim();
}

/**
 * Whole sentences at the front of `buffer`, and what is left. A sentence ends
 * at a line break, or at . ! ? ؟ … followed by a space (so "3.5" stays whole).
 */
export function splitSentences(buffer: string): { sentences: string[]; rest: string } {
  const sentences: string[] = [];
  let start = 0;
  for (let i = 0; i < buffer.length; i++) {
    const ch = buffer[i];
    const end = ch === "\n" || (/[.!?؟…]/.test(ch) && i + 1 < buffer.length && /\s/.test(buffer[i + 1]));
    if (!end) continue;
    const sentence = speakable(buffer.slice(start, i + 1));
    if (sentence) sentences.push(sentence);
    start = i + 1;
  }
  return { sentences, rest: buffer.slice(start) };
}

export class CallVoice implements CallConversation {
  private recognizer: StreamingRecognizer | null = null;
  private heard: string[] = [];
  private settleTimer: NodeJS.Timeout | null = null;
  private thinking = false;
  private stopped = false;
  /** Bumped when the owner interrupts: speech of an older generation is dropped. */
  private generation = 0;
  /** Sentences being synthesized but not yet queued to the call. */
  private pendingSpeech = 0;
  private speech: Promise<void> = Promise.resolve();
  private readonly log: (line: string) => void;

  /** The greeting, synthesized while the call is still being answered. */
  private readonly greeting: Promise<Int16Array | null>;

  constructor(private readonly deps: CallVoiceDeps) {
    this.log = deps.log ?? ((line) => console.log(`${new Date().toISOString()} call voice ${line}`));
    this.greeting = this.synthesize(deps.greeting);
  }

  start(): void {
    this.recognizer = this.deps.startRecognizer({
      onPartial: (text) => this.onPartial(text),
      onFinal: (text) => this.onFinal(text),
      onError: (message) => this.log(`recognizer: ${message}`),
    });
    this.deps.audio.onAudio((pcm) => this.recognizer?.write(pcm));
    this.queue(this.greeting, this.generation);
  }

  stop(): void {
    if (this.stopped) return;
    this.stopped = true;
    if (this.settleTimer) clearTimeout(this.settleTimer);
    this.recognizer?.close();
    this.deps.audio.stopPlayback();
  }

  private onPartial(text: string): void {
    if (this.stopped || text.trim().length < MIN_INTERRUPT_CHARS) return;
    // Still talking: wait for the end of what is being said.
    if (this.settleTimer) {
      clearTimeout(this.settleTimer);
      this.settleTimer = null;
    }
    if (this.deps.audio.playing || this.pendingSpeech > 0) {
      this.generation++;
      this.deps.audio.stopPlayback();
      this.log("interrupted");
    }
  }

  private onFinal(text: string): void {
    if (this.stopped) return;
    this.heard.push(text);
    if (this.settleTimer) clearTimeout(this.settleTimer);
    this.settleTimer = setTimeout(() => {
      this.settleTimer = null;
      this.flush();
    }, this.settleDelay());
  }

  /** A greeting on its own ("إزيك") is usually followed by the question: wait longer after something that short. */
  private settleDelay(): number {
    const base = this.deps.settleMs ?? SETTLE_MS;
    return this.heard.join(" ").length < SHORT_UTTERANCE_CHARS ? base * 2 : base;
  }

  /** Sends what the owner said to the manager, unless it is still answering (then it goes next). */
  private flush(): void {
    if (this.stopped || this.thinking || !this.heard.length) return;
    const text = this.heard.join(" ");
    this.heard = [];
    void this.turn(text);
  }

  private async turn(text: string): Promise<void> {
    this.thinking = true;
    const generation = this.generation;
    const startedAt = Date.now();
    let firstText = 0;
    // The words themselves only when debugging calls (CALL_RECORD_DIR): logs normally hold no speech.
    this.log(`heard ${text.length} chars${process.env.CALL_RECORD_DIR ? `: ${text}` : ""}`);
    let buffer = "";
    let spoken = 0;
    /** Finished sentences held back while the manager is still writing (groupMs). */
    let held: string[] = [];
    let groupTimer: NodeJS.Timeout | null = null;
    const release = () => {
      if (groupTimer) clearTimeout(groupTimer);
      groupTimer = null;
      if (!held.length) return;
      spoken++;
      this.say(held.join(" "), generation);
      held = [];
    };
    const take = (final: boolean) => {
      const { sentences, rest } = splitSentences(buffer);
      buffer = rest;
      if (final && speakable(rest)) {
        sentences.push(speakable(rest));
        buffer = "";
      }
      if (this.deps.groupMs === undefined) {
        for (const s of sentences) {
          spoken++;
          this.say(s, generation);
        }
        return;
      }
      held.push(...sentences);
      if (final) return release();
      if (groupTimer) clearTimeout(groupTimer);
      groupTimer = setTimeout(release, this.deps.groupMs);
    };
    try {
      const result = await this.deps.ask(text, (delta) => {
        if (!firstText) firstText = Date.now() - startedAt;
        buffer += delta;
        take(false);
      });
      take(true);
      this.log(`manager answered: first words ${firstText || "-"}ms, done ${Date.now() - startedAt}ms, ${spoken} spoken parts${process.env.CALL_RECORD_DIR ? `: ${result.text}` : ""}`);
      if (result.error) {
        this.log(`manager error: ${result.error.slice(0, 200)}`);
        if (!spoken) this.say(CALL_TROUBLE, generation);
      } else if (!spoken && speakable(result.text)) {
        this.say(speakable(result.text), generation);
      }
    } catch (e) {
      this.log(`turn failed: ${(e as Error)?.message ?? e}`);
      this.say(CALL_TROUBLE, generation);
    } finally {
      this.thinking = false;
      this.flush();
    }
  }

  /** Synthesizes now (in parallel with what plays), queues in order, drops it if the owner interrupted. */
  private say(text: string, generation: number): void {
    if (this.stopped || !text) return;
    this.queue(this.synthesize(text), generation);
  }

  private synthesize(text: string): Promise<Int16Array | null> {
    return this.deps.speak(text).catch((e) => {
      this.log(`speech failed: ${(e as Error)?.message ?? e}`);
      return null;
    });
  }

  private queue(pcm: Promise<Int16Array | null>, generation: number): void {
    if (this.stopped) return;
    this.pendingSpeech++;
    this.speech = this.speech.then(async () => {
      const audio = await pcm;
      this.pendingSpeech--;
      if (audio && !this.stopped && generation === this.generation) this.deps.audio.play(audio);
    });
  }
}
