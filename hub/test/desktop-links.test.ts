import assert from "node:assert/strict";
import { mkdirSync, mkdtempSync, writeFileSync } from "node:fs";
import { tmpdir } from "node:os";
import { join } from "node:path";
import { test } from "node:test";
import { DesktopSessionIndex, desktopDeepLink, openUrl, parseRecordHead } from "../src/desktop-links.js";

const LOCAL = "local_11111111-2222-3333-4444-555555555555";
const CLI = "aaaaaaaa-bbbb-cccc-dddd-eeeeeeeeeeee";

test("record head gives both ids, or null when one is missing", () => {
  assert.deepEqual(parseRecordHead(`{"recordKind":"ccd","sessionId":"${LOCAL}","cliSessionId":"${CLI}","cwd":"/x"`), {
    localId: LOCAL,
    cliSessionId: CLI,
  });
  assert.equal(parseRecordHead(`{"sessionId":"${LOCAL}"}`), null);
});

test("links point at the hub and at the desktop app", () => {
  assert.equal(openUrl(CLI, 8787), `http://127.0.0.1:8787/open/${CLI}`);
  assert.equal(desktopDeepLink(LOCAL), `claude://claude.ai/epitaxy/${LOCAL}`);
});

test("index maps a Claude Code session id to the desktop id", async () => {
  const root = mkdtempSync(join(tmpdir(), "desk-"));
  const dir = join(root, "account", "org");
  mkdirSync(dir, { recursive: true });
  writeFileSync(join(dir, `${LOCAL}.json`), JSON.stringify({ sessionId: LOCAL, cliSessionId: CLI, title: "t" }));
  writeFileSync(join(dir, "notes.json"), "{}");
  const index = new DesktopSessionIndex(root);
  assert.equal(await index.localIdFor(CLI), LOCAL);
  assert.equal(await index.localIdFor(LOCAL), LOCAL);
  assert.equal(await index.localIdFor("ffffffff-ffff-ffff-ffff-ffffffffffff"), null);
});
