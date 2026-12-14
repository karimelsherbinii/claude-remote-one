import assert from "node:assert/strict";
import { test } from "node:test";
import { withToken } from "../src/env-file.js";

test("a new token fills an empty HUB_TOKEN line and keeps the other settings", () => {
  assert.equal(withToken("OWNER_NAME=Sam\nHUB_TOKEN=\nHUB_PORT=8787\n", "t1"), "OWNER_NAME=Sam\nHUB_TOKEN=t1\nHUB_PORT=8787\n");
  assert.equal(withToken("OWNER_NAME=Sam\n", "t2"), "HUB_TOKEN=t2\nOWNER_NAME=Sam\n");
  assert.equal(withToken("", "t3"), "HUB_TOKEN=t3\n");
});
