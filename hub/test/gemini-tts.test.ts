import assert from "node:assert/strict";
import { test } from "node:test";
import {
  buildGeminiRequest,
  DEFAULT_GEMINI_MODEL,
  DEFAULT_GEMINI_VOICE,
  geminiAudio,
  geminiChosenForCalls,
  looksLikeGeminiKey,
  retryAfterMs,
  synthesizeWithGemini,
} from "../src/gemini-tts.js";
import { SpeechServiceError } from "../src/speech-errors.js";

const KEY = "AIza" + "x".repeat(35);

function withEnv(env: Record<string, string | undefined>, run: () => void | Promise<void>) {
  const saved = Object.fromEntries(Object.keys(env).map((k) => [k, process.env[k]]));
  for (const [k, v] of Object.entries(env)) v === undefined ? delete process.env[k] : (process.env[k] = v);
  const restore = () => {
    for (const [k, v] of Object.entries(saved)) v === undefined ? delete process.env[k] : (process.env[k] = v);
  };
  const result = run();
  return result instanceof Promise ? result.finally(restore) : restore();
}

test("a Gemini key looks like a Google API key; calls use it only when chosen", () => {
  assert.equal(looksLikeGeminiKey(KEY), true);
  assert.equal(looksLikeGeminiKey("AQ." + "Ab8RN6".repeat(8)), true);
  assert.equal(looksLikeGeminiKey(`"${KEY}"`), false);
  assert.equal(looksLikeGeminiKey(`${KEY} `), false);
  assert.equal(looksLikeGeminiKey("sk_abc"), false);
  withEnv({ GEMINI_API_KEY: KEY, HUB_CALL_VOICE: undefined }, () => assert.equal(geminiChosenForCalls(), false));
  withEnv({ GEMINI_API_KEY: KEY, HUB_CALL_VOICE: "Gemini" }, () => assert.equal(geminiChosenForCalls(), true));
  withEnv({ GEMINI_API_KEY: undefined, HUB_CALL_VOICE: "gemini" }, () => assert.equal(geminiChosenForCalls(), false));
});

test("the request: verbatim text, the accent in speech_metadata.style, the voice by name", () => {
  withEnv({ GEMINI_TTS_MODEL: undefined, GEMINI_TTS_VOICE: undefined, GEMINI_TTS_STYLE: undefined }, () => {
    const body = buildGeminiRequest("أهلاً يا صاحبي") as any;
    assert.equal(body.model, DEFAULT_GEMINI_MODEL);
    assert.equal(body.input[0].type, "user_input");
    assert.equal(body.input[0].content[0].text, "أهلاً يا صاحبي");
    assert.match(body.input[0].content[0].annotations[0].style, /Egyptian/);
    assert.deepEqual(body.response_format, { type: "audio" });
    assert.deepEqual(body.generation_config.speech_config, [{ voice: DEFAULT_GEMINI_VOICE }]);
    assert.equal((buildGeminiRequest("x", { voice: "Sulafat" }) as any).generation_config.speech_config[0].voice, "Sulafat");
  });
});

test("the audio comes out of steps[model_output].content[audio].data", () => {
  const data = Buffer.from("RIFF....WAVE").toString("base64");
  const response = { steps: [{ type: "thought", content: [] }, { type: "model_output", content: [{ type: "text", text: "" }, { type: "audio", data }] }] };
  assert.equal(geminiAudio(response)?.toString(), "RIFF....WAVE");
  assert.equal(geminiAudio({ output_audio: { data } })?.toString(), "RIFF....WAVE");
  assert.equal(geminiAudio({ steps: [] }), null);
  assert.equal(geminiAudio(null), null);
});

test("synthesizeWithGemini: key in the header, errors as SpeechServiceError", async () => {
  await withEnv({ GEMINI_API_KEY: KEY }, async () => {
    let headers: Record<string, string> = {};
    const ok = (async (_url: string, init: RequestInit) => {
      headers = init.headers as Record<string, string>;
      return new Response(JSON.stringify({ steps: [{ type: "model_output", content: [{ type: "audio", data: Buffer.from("WAV").toString("base64") }] }] }));
    }) as unknown as typeof fetch;
    assert.equal((await synthesizeWithGemini("تمام", {}, ok)).toString(), "WAV");
    assert.equal(headers["x-goog-api-key"], KEY);

    const refused = (async () => new Response('{"error":{"message":"quota"}}', { status: 429 })) as unknown as typeof fetch;
    await assert.rejects(synthesizeWithGemini("تمام", {}, refused), (e) => e instanceof SpeechServiceError && e.status === 429);
    const empty = (async () => new Response("{}")) as unknown as typeof fetch;
    await assert.rejects(synthesizeWithGemini("تمام", {}, empty), /no audio/);
  });
});

test("the wait Google asks for after a rate-limit refusal", () => {
  assert.equal(retryAfterMs("Rate limit exceeded ... Please retry in 56s or upgrade"), 56_000);
  assert.equal(retryAfterMs("Please retry in 7h54m43s or upgrade"), (7 * 3600 + 54 * 60 + 43) * 1000);
  assert.equal(retryAfterMs("Please retry in 12.5s."), 12_500);
  assert.equal(retryAfterMs("Gemini speech failed (500)"), null);
});
