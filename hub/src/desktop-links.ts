// Links that open a session in the Claude desktop app on this Mac.
//
// The desktop app keeps one record per session under
//   ~/Library/Application Support/Claude/claude-code-sessions/<account>/<org>/local_<id>.json
// holding its own id ("local_…") and the Claude Code session id ("cliSessionId").
// The app opens a session from claude://claude.ai/epitaxy/<local id>. Chat apps
// only make http(s) clickable, so links point at the hub's /open/<session id>,
// which redirects there (see server.ts).
import { open, readdir, stat } from "node:fs/promises";
import { homedir } from "node:os";
import { join } from "node:path";

export const DESKTOP_SESSIONS_DIR =
  process.env.HUB_DESKTOP_SESSIONS_DIR || join(homedir(), "Library", "Application Support", "Claude", "claude-code-sessions");

/** Both ids sit at the top of each record; the rest (often large) is never read. */
const HEAD_BYTES = 4096;
const REFRESH_MS = 30_000;

export function desktopDeepLink(localId: string): string {
  return `claude://claude.ai/epitaxy/${localId}`;
}

/** The hub URL that opens a session: what the manager hands to the owner. */
export function openUrl(sessionId: string, port = Number(process.env.HUB_PORT || 8787)): string {
  return `http://127.0.0.1:${port}/open/${sessionId}`;
}

/** Ids from the start of a desktop session record, or null if it has none. */
export function parseRecordHead(head: string): { localId: string; cliSessionId: string } | null {
  const local = head.match(/"sessionId"\s*:\s*"(local_[0-9a-f-]{36})"/i)?.[1];
  const cli = head.match(/"cliSessionId"\s*:\s*"([0-9a-f-]{36})"/i)?.[1];
  return local && cli ? { localId: local, cliSessionId: cli } : null;
}

interface Entry {
  mtimeMs: number;
  ids: { localId: string; cliSessionId: string } | null;
}

export class DesktopSessionIndex {
  private files = new Map<string, Entry>();
  private byCli = new Map<string, string>();
  private refreshedAt = 0;
  private refreshing: Promise<void> | null = null;

  constructor(private readonly root = DESKTOP_SESSIONS_DIR) {}

  /** The desktop app's id for a Claude Code session id ("local_…"), or null. */
  async localIdFor(cliSessionId: string): Promise<string | null> {
    if (/^local_[0-9a-f-]{36}$/i.test(cliSessionId)) return cliSessionId;
    if (Date.now() - this.refreshedAt > REFRESH_MS || !this.byCli.has(cliSessionId)) await this.refresh();
    return this.byCli.get(cliSessionId) ?? null;
  }

  private refresh(): Promise<void> {
    // A miss right after a refresh is just a session the desktop app does not know.
    if (Date.now() - this.refreshedAt < 2_000) return Promise.resolve();
    this.refreshing ??= this.scan().finally(() => {
      this.refreshing = null;
      this.refreshedAt = Date.now();
    });
    return this.refreshing;
  }

  private async scan(): Promise<void> {
    const seen = new Set<string>();
    for (const file of await recordFiles(this.root)) {
      seen.add(file);
      let mtimeMs: number;
      try {
        mtimeMs = (await stat(file)).mtimeMs;
      } catch {
        continue;
      }
      if (this.files.get(file)?.mtimeMs === mtimeMs) continue; // unchanged since the last scan
      this.files.set(file, { mtimeMs, ids: parseRecordHead(await readHead(file)) });
    }
    for (const file of this.files.keys()) if (!seen.has(file)) this.files.delete(file);
    this.byCli = new Map();
    for (const { ids } of this.files.values()) if (ids) this.byCli.set(ids.cliSessionId, ids.localId);
  }
}

async function recordFiles(root: string): Promise<string[]> {
  const out: string[] = [];
  for (const account of await dirs(root)) {
    for (const org of await dirs(join(root, account))) {
      const dir = join(root, account, org);
      let names: string[] = [];
      try {
        names = await readdir(dir);
      } catch {
        continue;
      }
      for (const n of names) if (/^local_[0-9a-f-]{36}\.json$/i.test(n)) out.push(join(dir, n));
    }
  }
  return out;
}

async function dirs(path: string): Promise<string[]> {
  try {
    return (await readdir(path, { withFileTypes: true })).filter((d) => d.isDirectory()).map((d) => d.name);
  } catch {
    return [];
  }
}

async function readHead(file: string): Promise<string> {
  const fh = await open(file, "r");
  try {
    const buf = Buffer.alloc(HEAD_BYTES);
    const { bytesRead } = await fh.read(buf, 0, HEAD_BYTES, 0);
    return buf.subarray(0, bytesRead).toString("utf8");
  } finally {
    await fh.close();
  }
}
