// The audio of one WhatsApp call: a WebRTC peer connection straight to Meta's
// media servers (Opus 48 kHz over DTLS-SRTP), through @roamhq/wrtc, Google's
// libwebrtc built for Node with prebuilt binaries for macOS arm64. libwebrtc
// does the Opus coding, jitter buffer and packet-loss concealment, and hands
// over plain PCM through its RTCAudioSink / RTCAudioSource, so the hub never
// touches RTP itself.
//
// ICE: the Mac sits behind NAT, so the answer carries a server-reflexive
// candidate from STUN; Meta's side is public, so no TURN relay is needed as
// long as UDP leaves this network. Override with CALL_ICE_SERVERS, a JSON list
// of RTCIceServer objects (e.g. to add a TURN relay).
import { spawn } from "node:child_process";
import { mkdirSync, writeFileSync } from "node:fs";
import { isAbsolute, join } from "node:path";
import { HUB_DIR } from "./paths.js";
import { createRequire } from "node:module";
import type { CallMedia } from "./whatsapp-calls.js";

const require = createRequire(import.meta.url);

/** libwebrtc wants audio in 10 ms frames. */
const FRAME_MS = 10;
const OUT_RATE = 48_000;
const OUT_FRAME = (OUT_RATE * FRAME_MS) / 1000;
/** What speech recognition takes. */
export const RECOGNIZER_RATE = 16_000;
const DEFAULT_ICE_SERVERS = [{ urls: "stun:stun.l.google.com:19302" }, { urls: "stun:stun.cloudflare.com:3478" }];
/** Gathering rarely "completes" on a Mac with VPN interfaces; this is how long candidates get. */
const GATHER_MAX_MS = 1_500;
/** Once the public (STUN) candidate is in, the rest is not worth waiting for. */
const GATHER_AFTER_SRFLX_MS = 200;
/** "disconnected" can recover; past this long it counts as lost. */
const DISCONNECTED_GRACE_MS = 8_000;

function iceServers(): object[] {
  try {
    const custom = JSON.parse(process.env.CALL_ICE_SERVERS ?? "null");
    if (Array.isArray(custom) && custom.length) return custom;
  } catch {
    /* fall back */
  }
  return DEFAULT_ICE_SERVERS;
}

/** Mono 16-bit PCM at `rate` from libwebrtc's frame (any rate, 1 or 2 channels), down to 16 kHz. */
export function toRecognizerPcm(samples: Int16Array, rate: number, channels: number): Int16Array {
  const frames = Math.floor(samples.length / channels);
  const mono = new Float32Array(frames);
  for (let i = 0; i < frames; i++) {
    let sum = 0;
    for (let c = 0; c < channels; c++) sum += samples[i * channels + c];
    mono[i] = sum / channels;
  }
  if (rate === RECOGNIZER_RATE) return Int16Array.from(mono, (v) => Math.round(v));
  const ratio = rate / RECOGNIZER_RATE;
  const out = new Int16Array(Math.floor(frames / ratio));
  for (let i = 0; i < out.length; i++) {
    // Averaging the samples each output sample covers filters out what 16 kHz cannot hold.
    const start = Math.floor(i * ratio);
    const end = Math.max(start + 1, Math.floor((i + 1) * ratio));
    let sum = 0;
    for (let j = start; j < end; j++) sum += mono[j];
    out[i] = Math.round(sum / (end - start));
  }
  return out;
}

/** MP3 (what synthesize() returns) as 48 kHz mono 16-bit PCM, through ffmpeg. */
export async function decodeToCallPcm(mp3: ReadableStream<Uint8Array> | Buffer, ffmpeg = process.env.HUB_FFMPEG || "ffmpeg"): Promise<Int16Array> {
  const child = spawn(ffmpeg, ["-hide_banner", "-loglevel", "error", "-i", "pipe:0", "-f", "s16le", "-ac", "1", "-ar", String(OUT_RATE), "pipe:1"]);
  const out: Buffer[] = [];
  let err = "";
  child.stdout.on("data", (d: Buffer) => out.push(d));
  child.stderr.on("data", (d) => (err += d));
  child.stdin.on("error", () => {});
  const closed = new Promise<number | null>((resolve, reject) => {
    child.on("error", reject);
    child.on("close", resolve);
  });
  if (Buffer.isBuffer(mp3)) child.stdin.end(mp3);
  else {
    for await (const chunk of mp3 as any as AsyncIterable<Uint8Array>) child.stdin.write(chunk);
    child.stdin.end();
  }
  const code = await closed;
  if (code !== 0) throw new Error(`ffmpeg exited ${code}: ${err.trim().slice(0, 200)}`);
  const all = Buffer.concat(out);
  return new Int16Array(all.buffer, all.byteOffset, Math.floor(all.length / 2));
}

/** The call's audio both ways, as the conversation uses it. */
export interface CallAudio {
  /** The owner's voice, 16 kHz mono, as it arrives. */
  onAudio(listener: (pcm: Int16Array) => void): void;
  /** Queues 48 kHz mono PCM to be heard after what is already queued. */
  play(pcm: Int16Array): void;
  /** Drops everything queued (the owner started talking over it). */
  stopPlayback(): void;
  /** True while queued audio is still being sent. */
  readonly playing: boolean;
}

export class WebRtcCallMedia implements CallMedia, CallAudio {
  private readonly wrtc = require("@roamhq/wrtc");
  private readonly pc: any;
  private readonly source: any;
  private sink: any = null;
  private listeners: ((pcm: Int16Array) => void)[] = [];
  private failedListeners: (() => void)[] = [];
  private queue: Int16Array[] = [];
  private queueOffset = 0;
  private pacer: NodeJS.Timeout | null = null;
  private framesSent = 0;
  private pacerStart = 0;
  private closed = false;
  /** What arrived from the caller, for one log line when the call ends. */
  private readonly stats = new IncomingAudioStats();
  /** The owner's audio as the recognizer got it, kept only when CALL_RECORD_DIR is set (debugging). */
  private recording: Int16Array[] | null = process.env.CALL_RECORD_DIR ? [] : null;
  private disconnectTimer: NodeJS.Timeout | null = null;

  constructor() {
    this.pc = new this.wrtc.RTCPeerConnection({ iceServers: iceServers(), bundlePolicy: "max-bundle", rtcpMuxPolicy: "require" });
    this.source = new this.wrtc.nonstandard.RTCAudioSource();
    this.pc.ontrack = (e: any) => {
      if (e.track?.kind !== "audio" || this.sink) return;
      this.sink = new this.wrtc.nonstandard.RTCAudioSink(e.track);
      this.sink.ondata = (d: any) => {
        if (this.closed) return;
        const pcm = toRecognizerPcm(d.samples, d.sampleRate, d.channelCount);
        this.stats.note(d.sampleRate, d.channelCount, pcm);
        if (this.recording) this.recording.push(pcm);
        for (const l of this.listeners) l(pcm);
      };
    };
    this.pc.onconnectionstatechange = () => {
      const state = this.pc.connectionState;
      if (state === "connected" && this.disconnectTimer) {
        clearTimeout(this.disconnectTimer);
        this.disconnectTimer = null;
      } else if (state === "failed") this.fail();
      else if (state === "disconnected" && !this.disconnectTimer) {
        this.disconnectTimer = setTimeout(() => this.fail(), DISCONNECTED_GRACE_MS);
      }
    };
  }

  async answer(offerSdp: string): Promise<string> {
    await this.pc.setRemoteDescription({ type: "offer", sdp: offerSdp });
    const transceiver = this.pc.getTransceivers().find((t: any) => t.receiver?.track?.kind === "audio");
    if (!transceiver) throw new Error("the offer has no audio");
    transceiver.direction = "sendrecv";
    await transceiver.sender.replaceTrack(this.source.createTrack());
    const gathered = this.gathered();
    await this.pc.setLocalDescription(await this.pc.createAnswer());
    await gathered;
    this.startPacer();
    return this.pc.localDescription.sdp;
  }

  /** Waits for ICE candidates, so the answer carries them (Meta takes no trickle). */
  private gathered(): Promise<void> {
    return new Promise((resolve) => {
      const done = () => {
        clearTimeout(cap);
        resolve();
      };
      const cap = setTimeout(done, GATHER_MAX_MS);
      this.pc.onicecandidate = (e: any) => {
        if (!e.candidate) return done();
        if (/ typ srflx /.test(e.candidate.candidate)) setTimeout(done, GATHER_AFTER_SRFLX_MS);
      };
    });
  }

  waitConnected(timeoutMs: number): Promise<boolean> {
    if (this.pc.connectionState === "connected") return Promise.resolve(true);
    return new Promise((resolve) => {
      const timer = setTimeout(() => finish(false), timeoutMs);
      const check = setInterval(() => {
        const s = this.pc.connectionState;
        if (s === "connected") finish(true);
        else if (s === "failed" || s === "closed" || this.closed) finish(false);
      }, 50);
      const finish = (ok: boolean) => {
        clearTimeout(timer);
        clearInterval(check);
        resolve(ok);
      };
    });
  }

  onFailed(listener: () => void): void {
    this.failedListeners.push(listener);
  }

  onAudio(listener: (pcm: Int16Array) => void): void {
    this.listeners.push(listener);
  }

  play(pcm: Int16Array): void {
    if (pcm.length) this.queue.push(pcm);
  }

  stopPlayback(): void {
    this.queue = [];
    this.queueOffset = 0;
  }

  get playing(): boolean {
    return this.queue.length > 0;
  }

  /** Sends one 10 ms frame per 10 ms, silence when nothing is queued; catches up after timer lag. */
  private startPacer(): void {
    this.pacerStart = Date.now();
    this.framesSent = 0;
    this.pacer = setInterval(() => {
      const due = Math.floor((Date.now() - this.pacerStart) / FRAME_MS);
      // After a long stall, skip ahead instead of sending a burst.
      if (due - this.framesSent > 20) this.framesSent = due - 2;
      while (this.framesSent < due) {
        this.source.onData({ samples: this.nextFrame(), sampleRate: OUT_RATE, bitsPerSample: 16, channelCount: 1, numberOfFrames: OUT_FRAME });
        this.framesSent++;
      }
    }, FRAME_MS);
  }

  private nextFrame(): Int16Array {
    const frame = new Int16Array(OUT_FRAME);
    let filled = 0;
    while (filled < OUT_FRAME && this.queue.length) {
      const head = this.queue[0];
      const take = Math.min(OUT_FRAME - filled, head.length - this.queueOffset);
      frame.set(head.subarray(this.queueOffset, this.queueOffset + take), filled);
      filled += take;
      this.queueOffset += take;
      if (this.queueOffset >= head.length) {
        this.queue.shift();
        this.queueOffset = 0;
      }
    }
    return frame;
  }

  private fail(): void {
    if (this.closed) return;
    for (const l of this.failedListeners) l();
  }

  close(): void {
    if (this.closed) return;
    this.closed = true;
    console.log(`${new Date().toISOString()} call audio in: ${this.stats.summary()}`);
    if (this.recording?.length) {
      const file = saveWav(process.env.CALL_RECORD_DIR!, this.recording);
      console.log(`${new Date().toISOString()} call audio saved to ${file}`);
    }
    this.recording = null;
    if (this.pacer) clearInterval(this.pacer);
    if (this.disconnectTimer) clearTimeout(this.disconnectTimer);
    this.sink?.stop();
    this.queue = [];
    try {
      this.pc.close();
    } catch {
      /* already closed */
    }
  }
}

/** Counts what the caller's side sent: formats seen, seconds, and how loud. */
export class IncomingAudioStats {
  private formats = new Map<string, number>();
  private samples = 0;
  private sumSquares = 0;
  private peak = 0;
  /** 100 ms blocks louder than speech-level noise (RMS > 500). */
  private loudBlocks = 0;
  private block: number[] = [];

  note(rate: number, channels: number, pcm: Int16Array): void {
    const key = `${rate}Hz/${channels}ch`;
    this.formats.set(key, (this.formats.get(key) ?? 0) + 1);
    for (const v of pcm) {
      this.samples++;
      this.sumSquares += v * v;
      this.peak = Math.max(this.peak, Math.abs(v));
      this.block.push(v);
      if (this.block.length === RECOGNIZER_RATE / 10) {
        const rms = Math.sqrt(this.block.reduce((n, x) => n + x * x, 0) / this.block.length);
        if (rms > 500) this.loudBlocks++;
        this.block = [];
      }
    }
  }

  summary(): string {
    const seconds = this.samples / RECOGNIZER_RATE;
    const rms = this.samples ? Math.round(Math.sqrt(this.sumSquares / this.samples)) : 0;
    const formats = [...this.formats].map(([k, n]) => `${k}×${n}`).join(" ") || "none";
    return `${seconds.toFixed(1)}s, ${(this.loudBlocks / 10).toFixed(1)}s loud, rms ${rms}, peak ${this.peak}, frames ${formats}`;
  }
}

/** Writes 16 kHz mono PCM as a WAV in `dir` (relative to hub/) and returns its path. */
function saveWav(dir: string, chunks: Int16Array[]): string {
  const folder = isAbsolute(dir) ? dir : join(HUB_DIR, dir);
  mkdirSync(folder, { recursive: true });
  const bytes = chunks.reduce((n, c) => n + c.byteLength, 0);
  const header = Buffer.alloc(44);
  header.write("RIFF", 0);
  header.writeUInt32LE(36 + bytes, 4);
  header.write("WAVEfmt ", 8);
  header.writeUInt32LE(16, 16);
  header.writeUInt16LE(1, 20);
  header.writeUInt16LE(1, 22);
  header.writeUInt32LE(RECOGNIZER_RATE, 24);
  header.writeUInt32LE(RECOGNIZER_RATE * 2, 28);
  header.writeUInt16LE(2, 32);
  header.writeUInt16LE(16, 34);
  header.write("data", 36);
  header.writeUInt32LE(bytes, 40);
  const file = join(folder, `call-${new Date().toISOString().replace(/[:.]/g, "-")}.wav`);
  writeFileSync(file, Buffer.concat([header, ...chunks.map((c) => Buffer.from(c.buffer, c.byteOffset, c.byteLength))]), { mode: 0o600 });
  return file;
}
