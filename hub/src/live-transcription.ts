// The owner's sentence recognized while they are still speaking: the app streams raw
// 16 kHz 16-bit mono PCM over a WebSocket, the hub feeds it to Azure's
// streaming recognizer, and partial text flows back. When the app says the
// sentence ended, the final text is ready in a fraction of a second, instead
// of uploading the whole recording and waiting for a batch transcription.
//
// Protocol (WebSocket /api/transcribe/stream):
//   app → hub   binary frames: PCM audio; text {"type":"end"} when the owner stopped
//   hub → app   {"type":"partial","text"} while the owner speaks
//               {"type":"final","text"} once, then the socket closes
//               {"type":"error","message"} on failure
import type { IncomingMessage } from "node:http";
import type { Duplex } from "node:stream";
import * as sdk from "microsoft-cognitiveservices-speech-sdk";
import { WebSocketServer, type WebSocket } from "ws";
import { isSpeechConfigured, TRANSCRIPTION_LANGUAGE } from "./speech.js";

/** No sentence takes longer to finish once the app said it ended. */
const FINISH_TIMEOUT_MS = 8_000;

export function joinRecognizedSegments(segments: string[]): string {
  return segments.map((s) => s.trim()).filter(Boolean).join(" ");
}

/** A recognizer that keeps listening for a whole conversation (WhatsApp calls). */
export interface StreamingRecognizer {
  /** 16 kHz 16-bit mono PCM. */
  write(pcm: Int16Array): void;
  close(): void;
}

export interface RecognizerHandlers {
  /** Words heard so far in the sentence being spoken. */
  onPartial(text: string): void;
  /** One finished sentence (Azure ends it after a short silence). */
  onFinal(text: string): void;
  onError(message: string): void;
}

/** How much silence ends a sentence in a call; Azure's default (~500 ms) cuts the owner off mid-thought; measured on a real call, 650 ms plus the 300 ms settle keeps the sentence whole. */
const CALL_SEGMENT_SILENCE_MS = "650";

/** Azure's continuous recognizer in Egyptian Arabic, fed audio as it arrives. */
export function startStreamingRecognizer(handlers: RecognizerHandlers): StreamingRecognizer {
  const config = sdk.SpeechConfig.fromSubscription(process.env.AZURE_SPEECH_KEY!, process.env.AZURE_SPEECH_REGION!);
  config.speechRecognitionLanguage = TRANSCRIPTION_LANGUAGE;
  config.setProfanity(sdk.ProfanityOption.Raw);
  config.setProperty(sdk.PropertyId.Speech_SegmentationSilenceTimeoutMs, CALL_SEGMENT_SILENCE_MS);
  const audio = sdk.AudioInputStream.createPushStream(sdk.AudioStreamFormat.getWaveFormatPCM(16000, 16, 1));
  const recognizer = new sdk.SpeechRecognizer(config, sdk.AudioConfig.fromStreamInput(audio));
  let closed = false;
  recognizer.recognizing = (_s, e) => {
    if (!closed && e.result.text) handlers.onPartial(e.result.text);
  };
  recognizer.recognized = (_s, e) => {
    if (!closed && e.result.reason === sdk.ResultReason.RecognizedSpeech && e.result.text.trim()) handlers.onFinal(e.result.text.trim());
  };
  recognizer.canceled = (_s, e) => {
    if (!closed && e.reason === sdk.CancellationReason.Error) handlers.onError(`Azure: ${e.errorDetails}`);
  };
  recognizer.startContinuousRecognitionAsync(undefined, (err) => handlers.onError(`Azure start failed: ${err}`));
  return {
    write(pcm) {
      if (closed) return;
      audio.write(pcm.buffer.slice(pcm.byteOffset, pcm.byteOffset + pcm.byteLength) as ArrayBuffer);
    },
    close() {
      if (closed) return;
      closed = true;
      audio.close();
      recognizer.stopContinuousRecognitionAsync(
        () => recognizer.close(),
        () => recognizer.close(),
      );
    },
  };
}

const server = new WebSocketServer({ noServer: true, maxPayload: 512 * 1024 });

/** Hands an authorized upgrade request to the live recognizer. */
export function acceptLiveTranscription(req: IncomingMessage, socket: Duplex, head: Buffer): void {
  server.handleUpgrade(req, socket, head, (ws) => runSession(ws));
}

function runSession(ws: WebSocket): void {
  const send = (message: object) => {
    if (ws.readyState === ws.OPEN) ws.send(JSON.stringify(message));
  };
  if (!isSpeechConfigured()) {
    send({ type: "error", message: "speech is not configured on the hub" });
    ws.close();
    return;
  }

  const config = sdk.SpeechConfig.fromSubscription(process.env.AZURE_SPEECH_KEY!, process.env.AZURE_SPEECH_REGION!);
  config.speechRecognitionLanguage = TRANSCRIPTION_LANGUAGE;
  config.setProfanity(sdk.ProfanityOption.Raw);
  const audio = sdk.AudioInputStream.createPushStream(sdk.AudioStreamFormat.getWaveFormatPCM(16000, 16, 1));
  const recognizer = new sdk.SpeechRecognizer(config, sdk.AudioConfig.fromStreamInput(audio));
  const segments: string[] = [];
  let finished = false;
  const startedAt = Date.now();
  let endedAt = 0;
  /** Words Azure is still working on (heard, not yet a finished segment). */
  let pending = false;

  const finish = (error?: string) => {
    if (finished) return;
    finished = true;
    const text = joinRecognizedSegments(segments);
    if (error && !text) send({ type: "error", message: error });
    else send({ type: "final", text });
    const after = endedAt ? `${Date.now() - endedAt}ms after end` : "no end";
    console.log(`${new Date().toISOString()} live transcription ${Date.now() - startedAt}ms, final ${after}${error ? `, ${error}` : ""}`);
    recognizer.close();
    ws.close();
  };

  recognizer.recognizing = (_s, e) => {
    pending = true;
    const partial = joinRecognizedSegments([...segments, e.result.text]);
    if (partial) send({ type: "partial", text: partial });
  };
  recognizer.recognized = (_s, e) => {
    if (e.result.reason === sdk.ResultReason.RecognizedSpeech && e.result.text) segments.push(e.result.text);
    pending = false;
    // After the end, the last segment is all we wait for: Azure's own
    // session close can take seconds more.
    if (endedAt) finish();
  };
  recognizer.canceled = (_s, e) => {
    if (e.reason === sdk.CancellationReason.Error) finish(`Azure: ${e.errorDetails}`);
    else finish();
  };
  recognizer.sessionStopped = () => finish();
  recognizer.startContinuousRecognitionAsync(undefined, (err) => finish(`Azure start failed: ${err}`));

  ws.on("message", (data, isBinary) => {
    if (finished) return;
    if (isBinary) {
      const chunk = data as Buffer;
      audio.write(chunk.buffer.slice(chunk.byteOffset, chunk.byteOffset + chunk.byteLength) as ArrayBuffer);
      return;
    }
    let message: { type?: string } = {};
    try {
      message = JSON.parse(String(data));
    } catch {
      return;
    }
    if (message.type === "end") {
      endedAt = Date.now();
      // Closing the stream makes Azure finish the last segment and stop.
      audio.close();
      if (!pending) {
        finish();
        return;
      }
      setTimeout(() => finish("Azure did not finish in time"), FINISH_TIMEOUT_MS).unref();
    }
  });
  ws.on("close", () => {
    if (!finished) {
      finished = true;
      recognizer.close();
    }
  });
}
