// Hands work to Claude Code sessions. Running sessions are reached by the
// manager itself through SendMessage; this module covers the two other cases:
// continuing a session that has no process, and starting a new one.
// Both run the unmodified `claude` binary on the owner's subscription.
import { execFile } from "node:child_process";
import { promisify } from "node:util";
import { liveSessions } from "./sessions.js";

const run = promisify(execFile);
const CLAUDE_BIN = process.env.HUB_CLAUDE_BIN || "claude";

function subscriptionEnv(): NodeJS.ProcessEnv {
  const env = { ...process.env };
  delete env.ANTHROPIC_API_KEY; // never bill per token
  return env;
}

export interface DispatchResult {
  ok: boolean;
  detail: string;
}

/** Continue a session that is not running, in the background, under the same id. */
export async function continueSession(sessionId: string, cwd: string, message: string): Promise<DispatchResult> {
  const live = (await liveSessions()).get(sessionId);
  if (live) {
    return {
      ok: false,
      detail: `Session is running (pid ${live.pid ?? "?"}, ${live.status}). Message it with SendMessage instead.`,
    };
  }
  return background(cwd, ["--resume", sessionId, message]);
}

/** Start a new background session in a project folder. */
export async function startTask(cwd: string, prompt: string, name?: string): Promise<DispatchResult> {
  const args = name ? ["--name", name, prompt] : [prompt];
  return background(cwd, args);
}

async function background(cwd: string, args: string[]): Promise<DispatchResult> {
  try {
    const { stdout, stderr } = await run(CLAUDE_BIN, ["--bg", ...args], {
      cwd,
      env: subscriptionEnv(),
      timeout: 60_000,
    });
    return { ok: true, detail: (stdout || stderr).trim().slice(0, 600) };
  } catch (e: any) {
    return { ok: false, detail: String(e?.stderr || e?.message || e).trim().slice(0, 600) };
  }
}

/** Pull requests of a project from GitHub (one by number, or the open ones). */
export async function prStatus(root: string, number?: number): Promise<string> {
  const fields = "number,state,title,mergedAt,isDraft,reviewDecision,headRefName,url";
  const args = number ? ["pr", "view", String(number), "--json", fields] : ["pr", "list", "--state", "open", "--limit", "10", "--json", fields];
  try {
    const { stdout } = await run("gh", args, { cwd: root, timeout: 20_000 });
    return stdout.trim();
  } catch (e: any) {
    return `gh failed: ${String(e?.stderr || e?.message || e).trim().slice(0, 300)}`;
  }
}

/** Short git picture of a project: branch, dirty files, last commits. */
export async function gitSummary(root: string): Promise<string> {
  try {
    const [status, log] = await Promise.all([
      run("git", ["-C", root, "status", "-sb"], { timeout: 10_000 }),
      run("git", ["-C", root, "log", "-5", "--format=%h %ad %s", "--date=relative"], { timeout: 10_000 }),
    ]);
    const lines = status.stdout.trim().split("\n");
    const dirty = lines.length - 1;
    return [`${lines[0]}  (${dirty} changed file${dirty === 1 ? "" : "s"})`, ...lines.slice(1, 11), "recent commits:", log.stdout.trim()].join("\n");
  } catch {
    return "not a git repository";
  }
}
