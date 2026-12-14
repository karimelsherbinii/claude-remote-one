import assert from "node:assert/strict";
import { test } from "node:test";
import { buildSsml, isSpeechConfigured, looksLikeAzureKey } from "../src/speech.js";

test("escapes text so it cannot inject SSML", () => {
  const ssml = buildSsml('PR <39> & "merge"', "ar-EG-ShakirNeural");
  assert.equal(
    ssml,
    '<speak version="1.0" xml:lang="ar-EG"><voice name="ar-EG-ShakirNeural">PR &lt;39&gt; &amp; &quot;merge&quot;</voice></speak>',
  );
});

test("keeps Arabic text as is", () => {
  assert.match(buildSsml("تمام، بعتها لـ storefront", "ar-EG-SalmaNeural"), /تمام، بعتها لـ storefront/);
});

test("is not configured without key and region", () => {
  const saved = { key: process.env.AZURE_SPEECH_KEY, region: process.env.AZURE_SPEECH_REGION };
  delete process.env.AZURE_SPEECH_KEY;
  delete process.env.AZURE_SPEECH_REGION;
  assert.equal(isSpeechConfigured(), false);
  if (saved.key) process.env.AZURE_SPEECH_KEY = saved.key;
  if (saved.region) process.env.AZURE_SPEECH_REGION = saved.region;
});

test("rejects values that are not Azure keys, so they are never sent", () => {
  assert.equal(looksLikeAzureKey("HUB_TOKEN=abcdefghijklmnopqrstuvwxyz0123456789-_ABCDEFG"), false);
  assert.equal(looksLikeAzureKey("short"), false);
  assert.equal(looksLikeAzureKey("0123456789abcdef0123456789abcdef"), true);
  assert.equal(looksLikeAzureKey("A".repeat(84)), true);
});
