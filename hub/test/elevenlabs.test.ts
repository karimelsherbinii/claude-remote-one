import assert from "node:assert/strict";
import { test } from "node:test";
import { buildElevenLabsRequest, isElevenLabsConfigured, looksLikeElevenLabsKey } from "../src/elevenlabs.js";

test("accepts ElevenLabs keys and rejects paste mistakes", () => {
  assert.equal(looksLikeElevenLabsKey("sk_" + "a1".repeat(24)), true);
  assert.equal(looksLikeElevenLabsKey("0123456789abcdef0123456789abcdef"), true);
  assert.equal(looksLikeElevenLabsKey("https://api.elevenlabs.io/v1"), false);
  assert.equal(looksLikeElevenLabsKey("sk_short"), false);
  assert.equal(looksLikeElevenLabsKey(undefined), false);
});

test("is not configured without a voice", () => {
  const saved = { key: process.env.ELEVENLABS_API_KEY, voice: process.env.ELEVENLABS_VOICE_ID };
  process.env.ELEVENLABS_API_KEY = "sk_" + "a1".repeat(24);
  delete process.env.ELEVENLABS_VOICE_ID;
  assert.equal(isElevenLabsConfigured(), false);
  process.env.ELEVENLABS_VOICE_ID = "JBFqnCBsd6RMkjVDRZzb";
  assert.equal(isElevenLabsConfigured(), true);
  if (saved.key) process.env.ELEVENLABS_API_KEY = saved.key;
  else delete process.env.ELEVENLABS_API_KEY;
  if (saved.voice) process.env.ELEVENLABS_VOICE_ID = saved.voice;
  else delete process.env.ELEVENLABS_VOICE_ID;
});

test("sends the Arabic hint only to models that accept it", () => {
  assert.equal(buildElevenLabsRequest("ازيك", "eleven_flash_v2_5").language_code, "ar");
  assert.equal("language_code" in buildElevenLabsRequest("ازيك", "eleven_multilingual_v2"), false);
});
