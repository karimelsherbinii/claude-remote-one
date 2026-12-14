import assert from "node:assert/strict";
import { test } from "node:test";
import { carryOverNote, contextTokens, Manager, readExchange, systemPrompt, updateMark, voiceFrame } from "../src/manager.js";

test("context size counts fresh, cached and newly cached tokens", () => {
  assert.equal(
    contextTokens({ usage: { input_tokens: 2, cache_read_input_tokens: 235432, cache_creation_input_tokens: 539 } }),
    235973,
  );
  assert.equal(contextTokens({}), 0);
});

test("a fresh session opens with the recent exchanges", () => {
  const note = carryOverNote([{ owner: "إيه أخبار booking؟", manager: "العميل رد النهارده." }]);
  assert.match(note, /fresh context/);
  assert.match(note, /The owner: إيه أخبار booking؟\nYou: العميل رد النهارده\./);
  assert.equal(carryOverNote([]), "");
});

test("a turn over the context limit makes the next message start fresh", () => {
  const manager = new Manager() as any;
  manager.save = () => {};
  manager.recent = []; // not the thread saved on this Mac
  manager.current = { uuid: "u", question: "شكرا", text: "شكرا", onEvent: () => {}, resolve: () => {} };
  manager.currentStarted = true;
  manager.handle({ type: "assistant", message: { content: [{ type: "text", text: "العفو." }] } });
  manager.handle({ type: "result", is_error: false, usage: { cache_read_input_tokens: 235432 } });
  assert.equal(manager.rotatePending, true);
  assert.deepEqual(manager.recent, [{ owner: "شكرا", manager: "العفو." }]);
});

test("long exchanges are cut in the carry-over note", () => {
  const note = carryOverNote([{ owner: "س".repeat(900), manager: "ج".repeat(2000) }]);
  assert.match(note, new RegExp(`The owner: س{800} …`));
  assert.match(note, new RegExp(`You: ج{1500} …`));
});

test("the thread keeps 20 exchanges, including updates the manager sent on its own", () => {
  const updates: string[] = [];
  const manager = new Manager((t) => updates.push(t)) as any;
  manager.save = () => {};
  manager.recent = []; // not the thread saved on this Mac
  for (let i = 0; i < 25; i++) manager.remember({ owner: `q${i}`, manager: `a${i}` });
  assert.equal(manager.recent.length, 20);
  assert.equal(manager.recent[0].owner, "q5");
  manager.updateParts = ["سيشن booking خلصت"];
  manager.flushUpdate();
  assert.deepEqual(updates, ["سيشن booking خلصت"]);
  assert.deepEqual(manager.recent.at(-1), { owner: updateMark(), manager: "سيشن booking خلصت" });
});

test("/new forgets the thread", () => {
  const manager = new Manager() as any;
  manager.save = () => {};
  manager.recent = []; // not the thread saved on this Mac
  manager.remember({ owner: "q", manager: "a" });
  manager.reset();
  assert.deepEqual(manager.recent, []);
});

test("prompts use OWNER_NAME, and OWNER_NAME_AR fixes the Arabic spelling", () => {
  const saved = { name: process.env.OWNER_NAME, ar: process.env.OWNER_NAME_AR };
  try {
    delete process.env.OWNER_NAME;
    delete process.env.OWNER_NAME_AR;
    assert.match(systemPrompt("سامح"), /You are the owner's manager/);
    assert.doesNotMatch(systemPrompt("سامح"), /name in Arabic/);
    process.env.OWNER_NAME = "Sam";
    process.env.OWNER_NAME_AR = "سام";
    assert.match(systemPrompt("سامح"), /You are Sam's manager/);
    assert.match(systemPrompt("سامح"), /Sam's name in Arabic is written سام/);
    assert.match(voiceFrame(), /^\[Voice call: Sam hears/);
    assert.match(carryOverNote([{ owner: "q", manager: "a" }]), /Sam: q\nYou: a/);
  } finally {
    for (const [k, v] of [["OWNER_NAME", saved.name], ["OWNER_NAME_AR", saved.ar]] as const) {
      if (v === undefined) delete process.env[k];
      else process.env[k] = v;
    }
  }
});

test("a thread saved by an older hub (karim: …) still loads", () => {
  assert.deepEqual(readExchange({ karim: "q", manager: "a" }), { owner: "q", manager: "a" });
  assert.deepEqual(readExchange({ owner: "q", manager: "a" }), { owner: "q", manager: "a" });
  assert.equal(readExchange({ manager: "a" }), null);
});
