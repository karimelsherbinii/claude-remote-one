import assert from "node:assert/strict";
import { mkdtempSync } from "node:fs";
import { tmpdir } from "node:os";
import { join } from "node:path";
import { test } from "node:test";
import { cleanAssistantName, DEFAULT_ASSISTANT_NAME, readAssistantName, writeAssistantName } from "../src/assistant-identity.js";

test("a new name is cleaned and kept", () => {
  const file = join(mkdtempSync(join(tmpdir(), "assistant-")), "state", "assistant.json");
  assert.equal(readAssistantName(file), DEFAULT_ASSISTANT_NAME);
  assert.equal(writeAssistantName('  «سند»  ', file), "سند");
  assert.equal(readAssistantName(file), "سند");
});

test("empty or too long names are refused", () => {
  assert.equal(cleanAssistantName("  "), null);
  assert.equal(cleanAssistantName("ا".repeat(31)), null);
  assert.equal(cleanAssistantName("Jarvis"), "Jarvis");
});
