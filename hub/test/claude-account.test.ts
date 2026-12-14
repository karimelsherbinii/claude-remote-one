import assert from "node:assert/strict";
import { test } from "node:test";
import { classifyManagerError, findSignInUrl } from "../src/claude-account.js";

test("a used-up subscription asks for another account", () => {
  assert.equal(classifyManagerError("You've hit your weekly limit · resets Nov 30 at 7pm (Africa/Cairo)"), "usage_limit");
});

test("an expired or missing login asks to sign in", () => {
  assert.equal(classifyManagerError("Failed to authenticate: OAuth session expired and could not be refreshed"), "signed_out");
  assert.equal(classifyManagerError("Invalid API key · Please run /login"), "signed_out");
});

test("other failures stay plain errors", () => {
  assert.equal(classifyManagerError("manager exited (1)"), null);
  assert.equal(classifyManagerError(null), null);
});

test("finds the sign-in link in claude auth login output", () => {
  const output =
    "Opening browser to sign in…\nIf the browser didn't open, visit: https://claude.com/cai/oauth/authorize?code=true&client_id=x&state=y\nPaste code here if prompted > ";
  assert.equal(findSignInUrl(output), "https://claude.com/cai/oauth/authorize?code=true&client_id=x&state=y");
  assert.equal(findSignInUrl("Opening browser to sign in…"), null);
});
