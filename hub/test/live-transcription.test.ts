import assert from "node:assert/strict";
import { test } from "node:test";
import { joinRecognizedSegments } from "../src/live-transcription.js";

test("recognized segments join into one sentence", () => {
  assert.equal(joinRecognizedSegments(["تمام يا باشا.", " ", "فيه 21 سيشن. "]), "تمام يا باشا. فيه 21 سيشن.");
});
