// Read-only view of every Claude Code session on this Mac.
// Costs zero tokens: it reads the local transcripts (~/.claude/projects) and
// asks the CLI which sessions are alive right now (`claude agents --json`).
import { execFile } from "node:child_process";
import { open, readdir, stat } from "node:fs/promises";
import { homedir } from "node:os";
import { join } from "node:path";
import { promisify } from "node:util";
import { listSessions } from "@anthropic-ai/claude-agent-sdk";

const run = promisify(execFile);
const PROJECTS_DIR = join(homedir(), ".claude", "projects");
const CLAUDE_BIN = process.env.HUB_CLAUDE_BIN || "claude";

export type LiveStatus = "busy" | "idle" | "waiting" | "unknown";

export interface SessionSummary {
  sessionId: string;
  title: string;
  cwd: string | null;
  project: string;
  branch: string | null;
  lastModified: number;
  live: LiveStatus | null; // null = no running process
}

export interface ProjectSummary {
  project: string;
  root: string | null;
  lastActivity: number;
  liveCount: number;
  sessions: SessionSummary[];
}

export interface TailEntry {
  role: "user" | "assistant";
  text: string;
  at: string | null;
}

interface LiveAgent {
  sessionId: string;
  status: string;
  cwd: string;
  name?: string;
  pid?: number;
  kind?: string;
}

/** Sessions with a running process, keyed by session id. */
export async function liveSessions(): Promise<Map<string, LiveAgent>> {
  try {
    const { stdout } = await run(CLAUDE_BIN, ["agents", "--json"], {
      cwd: homedir(),
      timeout: 15_000,
      maxBuffer: 8 * 1024 * 1024,
    });
    const list = JSON.parse(stdout) as LiveAgent[];
    return new Map(list.map((a) => [a.sessionId, a]));
  } catch {
    return new Map();
  }
}

/** Project root of a cwd: worktrees and scratch folders fold into their parent project. */
export function projectRoot(cwd: string | null | undefined): string | null {
  if (!cwd) return null;
  const wt = cwd.indexOf("/.claude/worktrees/");
  return wt >= 0 ? cwd.slice(0, wt) : cwd;
}

export function projectName(root: string | null): string {
  if (!root) return "(unknown)";
  if (root.includes("/scratch-workspaces/")) return "scratch";
  return root.split("/").filter(Boolean).pop() ?? root;
}

function normalizeStatus(s: string | undefined): LiveStatus {
  if (!s) return "unknown";
  if (/idle/i.test(s)) return "idle";
  if (/wait|permission|input|blocked/i.test(s)) return "waiting";
  if (/busy|run|work|active|think/i.test(s)) return "busy";
  return "unknown";
}

export async function allSessions(limit = 300): Promise<SessionSummary[]> {
  const [sessions, live] = await Promise.all([
    listSessions({ limit, includeSdkSessions: false } as Parameters<typeof listSessions>[0]),
    liveSessions(),
  ]);
  return sessions.map((s) => {
    const cwd = (s as { cwd?: string }).cwd ?? live.get(s.sessionId)?.cwd ?? null;
    const root = projectRoot(cwd);
    const l = live.get(s.sessionId);
    return {
      sessionId: s.sessionId,
      title: s.customTitle || l?.name || s.summary || s.firstPrompt || "",
      cwd,
      project: projectName(root),
      branch: s.gitBranch && s.gitBranch !== "HEAD" ? s.gitBranch : null,
      lastModified: s.lastModified,
      live: l ? normalizeStatus(l.status) : null,
    };
  });
}

export async function projects(limit = 300): Promise<ProjectSummary[]> {
  const sessions = await allSessions(limit);
  const byProject = new Map<string, ProjectSummary>();
  for (const s of sessions) {
    const root = projectRoot(s.cwd);
    const key = root ?? s.project;
    let p = byProject.get(key);
    if (!p) {
      p = { project: s.project, root, lastActivity: 0, liveCount: 0, sessions: [] };
      byProject.set(key, p);
    }
    p.sessions.push(s);
    p.lastActivity = Math.max(p.lastActivity, s.lastModified);
    if (s.live) p.liveCount++;
  }
  return [...byProject.values()].sort((a, b) => b.lastActivity - a.lastActivity);
}

/** Find a session's transcript file without scanning every line of every project. */
async function transcriptPath(sessionId: string, cwd?: string | null): Promise<string | null> {
  if (!/^[0-9a-f-]{36}$/i.test(sessionId)) return null;
  if (cwd) {
    const guess = join(PROJECTS_DIR, cwd.replace(/[^A-Za-z0-9]/g, "-"), `${sessionId}.jsonl`);
    if (await exists(guess)) return guess;
  }
  for (const dir of await readdir(PROJECTS_DIR)) {
    const p = join(PROJECTS_DIR, dir, `${sessionId}.jsonl`);
    if (await exists(p)) return p;
  }
  return null;
}

async function exists(p: string): Promise<boolean> {
  try {
    await stat(p);
    return true;
  } catch {
    return false;
  }
}

/** The last `n` human-readable turns of a session (user prompts and Claude's text replies). */
export async function sessionTail(sessionId: string, n = 8, cwd?: string | null): Promise<TailEntry[]> {
  const path = await transcriptPath(sessionId, cwd);
  if (!path) return [];
  const fh = await open(path, "r");
  try {
    const { size } = await fh.stat();
    const chunk = Math.min(size, 1024 * 1024);
    const buf = Buffer.alloc(chunk);
    await fh.read(buf, 0, chunk, size - chunk);
    const lines = buf.toString("utf8").split("\n");
    if (chunk < size) lines.shift(); // first line is probably cut
    const out: TailEntry[] = [];
    for (const line of lines) {
      if (!line.trim()) continue;
      let e: any;
      try {
        e = JSON.parse(line);
      } catch {
        continue;
      }
      if (e.isSidechain || (e.type !== "user" && e.type !== "assistant")) continue;
      const text = textOf(e.message?.content);
      if (!text) continue;
      out.push({ role: e.type, text, at: e.timestamp ?? null });
    }
    return out.slice(-n);
  } finally {
    await fh.close();
  }
}

function textOf(content: unknown): string {
  if (typeof content === "string") return clean(content);
  if (!Array.isArray(content)) return "";
  return clean(
    content
      .filter((c: any) => c?.type === "text" && typeof c.text === "string")
      .map((c: any) => c.text)
      .join("\n"),
  );
}

/** Drop harness wrappers (system reminders, command tags) a person never typed. */
function clean(text: string): string {
  return text
    .replace(/<system-reminder>[\s\S]*?<\/system-reminder>/g, "")
    .replace(/<(command-[a-z-]+|local-command-[a-z-]+|task-notification)>[\s\S]*?<\/\1>/g, "")
    .trim();
}
