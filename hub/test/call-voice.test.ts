import assert from "node:assert/strict";
import { test } from "node:test";
import { toRecognizerPcm } from "../src/call-media.js";
import { CALL_TROUBLE, CallVoice, speakable, splitSentences } from "../src/call-voice.js";
import type { RecognizerHandlers } from "../src/live-transcription.js";

const sleep = (ms: number) => new Promise((r) => setTimeout(r, ms));

/** Waits for a condition instead of a fixed time, so a busy machine cannot fail the test. */
async function until(cond: () => boolean, what: string, timeoutMs = 3000): Promise<void> {
  const end = Date.now() + timeoutMs;
  while (!cond()) {
    if (Date.now() > end) assert.fail(`timed out waiting for ${what}`);
    await sleep(2);
  }
}

/** A manager answer the test writes part by part, at the moments it chooses. */
function scriptedAnswer() {
  let write: ((part: string) => void) | null = null;
  let done!: () => void;
  const finished = new Promise<void>((r) => (done = r));
  return {
    ask: async (_text: string, onText: (part: string) => void) => {
      write = onText;
      await finished;
      return { text: "", error: null };
    },
    started: () => write !== null,
    write: (part: string) => write!(part),
    finish: () => done(),
  };
}

test("sentences end at a line break or at punctuation followed by a space", () => {
  assert.deepEqual(splitSentences("ثواني، هبص. لقيت 3.5 حاجة"), { sentences: ["ثواني، هبص."], rest: " لقيت 3.5 حاجة" });
  assert.deepEqual(splitSentences("تمام؟ أيوه! خلاص"), { sentences: ["تمام؟", "أيوه!"], rest: " خلاص" });
  assert.deepEqual(splitSentences("سطر\n**تاني** "), { sentences: ["سطر"], rest: "**تاني** " });
  assert.deepEqual(splitSentences("لسه بيكتب."), { sentences: [], rest: "لسه بيكتب." });
  assert.equal(speakable("**بص** على https://x.y/z كده"), "بص على كده");
});

test("call audio becomes 16 kHz mono for the recognizer", () => {
  const stereo48k = new Int16Array(960).map((_, i) => (i % 2 ? 300 : 100)); // 480 frames, L=100 R=300
  const out = toRecognizerPcm(stereo48k, 48_000, 2);
  assert.equal(out.length, 160);
  assert.ok(out.every((v) => v === 200));
  assert.deepEqual(Array.from(toRecognizerPcm(Int16Array.from([1, 2, 3]), 16_000, 1)), [1, 2, 3]);
});

type Ask = (text: string, onText: (part: string) => void) => Promise<{ text: string; error: string | null }>;

function harness(opts: { reply?: string[]; error?: string | null; askDelayMs?: number; groupMs?: number; ask?: Ask } = {}) {
  let handlers!: RecognizerHandlers;
  /** What each synthesized "PCM" said: the PCM holds only its index here. */
  const spoken: string[] = [];
  const played: string[] = [];
  const asked: string[] = [];
  const written: number[] = [];
  let audioListener: (pcm: Int16Array) => void = () => {};
  let queued = 0;
  let closed = false;
  const audio = {
    onAudio: (l: (pcm: Int16Array) => void) => void (audioListener = l),
    play: (pcm: Int16Array) => {
      played.push(spoken[pcm[0]]);
      queued++;
    },
    stopPlayback: () => void (queued = 0),
    get playing() {
      return queued > 0;
    },
  };
  const voice = new CallVoice({
    audio,
    startRecognizer: (h) => ((handlers = h), { write: (pcm) => void written.push(pcm.length), close: () => void (closed = true) }),
    ask: async (text, onText) => {
      asked.push(text);
      if (opts.ask) return opts.ask(text, onText);
      for (const part of opts.reply ?? ["تمام."]) {
        await sleep(opts.askDelayMs ?? 1);
        onText(part);
      }
      return { text: (opts.reply ?? ["تمام."]).join(""), error: opts.error ?? null };
    },
    speak: async (text) => Int16Array.of(spoken.push(text) - 1),
    greeting: "أهلاً",
    log: () => {},
    settleMs: 5,
    groupMs: opts.groupMs,
  });
  return {
    voice,
    played: () => played,
    asked,
    written,
    hear: (pcm: Int16Array) => audioListener(pcm),
    handlers: () => handlers,
    finishPlaying: () => void (queued = 0),
    closed: () => closed,
  };
}

test("greets on start, passes the owner's audio to the recognizer", async () => {
  const h = harness();
  h.voice.start();
  await until(() => h.played().length === 1, "the greeting");
  assert.deepEqual(h.played(), ["أهلاً"]);
  h.hear(new Int16Array(160));
  assert.deepEqual(h.written, [160]);
});

test("a finished sentence goes to the manager; its answer is spoken sentence by sentence", async () => {
  const h = harness({ reply: ["ثواني، هبص. ", "booking شغال", " تمام."] });
  h.voice.start();
  await until(() => h.played().length === 1, "the greeting");
  h.finishPlaying();
  h.handlers().onFinal("أخبار");
  h.handlers().onFinal("booking إيه؟");
  await until(() => h.played().length === 3, "the whole answer");
  assert.deepEqual(h.asked, ["أخبار booking إيه؟"]);
  assert.deepEqual(h.played(), ["أهلاً", "ثواني، هبص.", "booking شغال تمام."]);
});

test("the owner talking over the answer drops the rest of it", async () => {
  const answer = scriptedAnswer();
  const h = harness({ ask: answer.ask });
  h.voice.start();
  await until(() => h.played().length === 1, "the greeting");
  h.finishPlaying();
  h.handlers().onFinal("سؤال عن المشاريع كلها");
  await until(answer.started, "the question to reach the manager");
  answer.write("أول جملة. ");
  await until(() => h.played().length === 2, "the first sentence");
  h.handlers().onPartial("استنى");
  answer.write("تانية. ");
  answer.write("تالتة.");
  answer.finish();
  await sleep(30);
  assert.deepEqual(h.played(), ["أهلاً", "أول جملة."]);
});

test("what the owner says while the manager is answering is asked next, not lost", async () => {
  const h = harness({ reply: ["رد."], askDelayMs: 20 });
  h.voice.start();
  h.handlers().onFinal("أول");
  await until(() => h.asked.length === 1, "the first question");
  h.handlers().onFinal("تاني");
  await until(() => h.asked.length === 2, "the second question");
  assert.deepEqual(h.asked, ["أول", "تاني"]);
});

test("a manager error is said aloud, and stop closes the recognizer", async () => {
  const h = harness({ reply: [], error: "manager exited (1)" });
  h.voice.start();
  h.handlers().onFinal("إيه");
  await until(() => h.played().at(-1) === CALL_TROUBLE, "the trouble message");
  h.voice.stop();
  assert.equal(h.closed(), true);
});

test("grouped (few requests a minute): one spoken part per stretch the manager writes without pausing", async () => {
  // A progress note, a pause while it looks things up, then the answer in two sentences.
  const answer = scriptedAnswer();
  const h = harness({ ask: answer.ask, groupMs: 30 });
  h.voice.start();
  await until(() => h.played().length === 1, "the greeting");
  h.finishPlaying();
  h.handlers().onFinal("أخبار booking إيه؟");
  await until(answer.started, "the question to reach the manager");
  answer.write("ثواني، هبص. ");
  await until(() => h.played().length === 2, "the progress note after the pause");
  answer.write("لقيت booking. "); // written back to back: one spoken part
  answer.write("كله تمام.");
  answer.finish();
  await until(() => h.played().length === 3, "the answer");
  assert.deepEqual(h.played(), ["أهلاً", "ثواني، هبص.", "لقيت booking. كله تمام."]);
});
