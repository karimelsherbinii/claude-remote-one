import assert from "node:assert/strict";
import { mkdtempSync } from "node:fs";
import { tmpdir } from "node:os";
import { join } from "node:path";
import { test } from "node:test";
import { Manager, type ManagerEvent } from "../src/manager.js";
import { UpdatesStore } from "../src/updates.js";
import { buildSpeakRequest, speakableText } from "../src/voice-notes.js";

function managerWithTurn(uuid: string) {
  const updates: string[] = [];
  const events: ManagerEvent[] = [];
  const manager = new Manager((text) => updates.push(text)) as any;
  manager.save = () => {};
  manager.current = { uuid, text: "q", onEvent: (e: ManagerEvent) => events.push(e), resolve: () => {} };
  manager.currentStarted = false;
  return { manager, updates, events };
}

const say = (text: string) => ({ type: "assistant", message: { content: [{ type: "text", text }] } });
const result = { type: "result", is_error: false };

test("a turn Claude runs on its own becomes an update, not the owner's reply", () => {
  const { manager, updates, events } = managerWithTurn("ours");
  // An idle notice was being handled when the owner's message was queued.
  manager.handle(say("بشوف…"));
  manager.handle(say("الـ session خلصت والـ PR اتعمله merge."));
  manager.handle(result);
  manager.handle({ type: "user", isReplay: true, uuid: "ours" });
  manager.handle(say("تمام، 21 session مفتوحة."));
  manager.handle(result);
  assert.deepEqual(updates, ["الـ session خلصت والـ PR اتعمله merge."]);
  const done = events.find((e) => e.type === "done");
  assert.equal(done && done.type === "done" && done.text, "تمام، 21 session مفتوحة.");
});

test("an update that arrives with no question pending is kept", () => {
  const { manager, updates } = managerWithTurn("x");
  manager.current = null;
  manager.handle({ type: "user", message: { content: "Another Claude session sent a message" } });
  manager.handle(say("booking محتاجاك توافق على الـ deploy."));
  manager.handle(result);
  assert.deepEqual(updates, ["booking محتاجاك توافق على الـ deploy."]);
});

test("a failed turn of its own is dropped", () => {
  const { manager, updates } = managerWithTurn("x");
  manager.current = null;
  manager.handle(say("You've hit your weekly limit"));
  manager.handle({ type: "result", is_error: true });
  assert.deepEqual(updates, []);
});

test("updates are numbered, listed after an id, and survive a restart", () => {
  const file = join(mkdtempSync(join(tmpdir(), "updates-")), "updates.json");
  const store = new UpdatesStore(file);
  const first = store.add("one", "pending");
  store.add("two", "unavailable");
  store.setVoiceNote(first.id, "ready");
  const reloaded = new UpdatesStore(file);
  assert.deepEqual(reloaded.list().map((u) => [u.id, u.text, u.voiceNote]), [
    [1, "one", "ready"],
    [2, "two", "unavailable"],
  ]);
  assert.deepEqual(reloaded.list(1).map((u) => u.id), [2]);
  assert.deepEqual(reloaded.list(0, 1).map((u) => u.id), [2]);
});

test("voice note text drops markdown, links and code", () => {
  assert.equal(
    speakableText("**تمام**: الـ PR [#39](https://github.com/x/y/pull/39) اتعمله `merge`.\n- خلصت"),
    "تمام : الـ PR 39 اتعمله merge. خلصت",
  );
});

test("long voice note text is cut at a sentence end", () => {
  const text = "جملة أولى طويلة شوية. " + "كلام ".repeat(200);
  assert.equal(speakableText(text, 40), "جملة أولى طويلة شوية.");
});

test("voice notes: calm tone by default; voice and addressee only when set", () => {
  delete process.env.ICORE_SPEECH_VOICE;
  delete process.env.ICORE_SPEECH_TONE;
  delete process.env.ICORE_SPEECH_ADDRESSEE;
  assert.deepEqual(buildSpeakRequest("تمام"), { text: "تمام", language: "ar", tone: "calm", format: "wav" });
  process.env.ICORE_SPEECH_VOICE = "my-voice";
  process.env.ICORE_SPEECH_ADDRESSEE = "male";
  try {
    assert.deepEqual(buildSpeakRequest("تمام"), {
      text: "تمام",
      language: "ar",
      voice: "my-voice",
      tone: "calm",
      format: "wav",
      addressee: "male",
    });
  } finally {
    delete process.env.ICORE_SPEECH_VOICE;
    delete process.env.ICORE_SPEECH_ADDRESSEE;
  }
});
