// The Claude account the manager runs on (the `claude` CLI login on this Mac),
// and signing in with another one from the phone: the hub runs
// `claude auth login`, the app opens its link, and the owner pastes the code back.
import { execFile, spawn, type ChildProcessWithoutNullStreams } from "node:child_process";
import { promisify } from "node:util";

const run = promisify(execFile);
const CLAUDE_BIN = process.env.HUB_CLAUDE_BIN || "claude";

export interface ClaudeAccount {
  loggedIn: boolean;
  email: string | null;
  organization: string | null;
  subscription: string | null;
}

/** Why the manager could not answer, when the owner can fix it by signing in. */
export type ManagerErrorKind = "signed_out" | "usage_limit";

export function classifyManagerError(error: string | null): ManagerErrorKind | null {
  if (!error) return null;
  if (/hit your .*limit|usage limit|rate limit|limit · resets/i.test(error)) return "usage_limit";
  if (/oauth|not logged in|please run \/login|invalid api key|failed to authenticate|credentials/i.test(error)) {
    return "signed_out";
  }
  return null;
}

function cliEnv(): NodeJS.ProcessEnv {
  const env: NodeJS.ProcessEnv = { ...process.env, BROWSER: "/usr/bin/true" };
  delete env.ANTHROPIC_API_KEY; // subscription only
  return env;
}

export async function claudeAccount(): Promise<ClaudeAccount> {
  try {
    const { stdout } = await run(CLAUDE_BIN, ["auth", "status"], { env: cliEnv(), timeout: 15_000 });
    const status = JSON.parse(stdout);
    return {
      loggedIn: Boolean(status.loggedIn),
      email: status.email ?? null,
      organization: status.orgName ?? null,
      subscription: status.subscriptionType ?? null,
    };
  } catch {
    return { loggedIn: false, email: null, organization: null, subscription: null };
  }
}

/** The sign-in link in `claude auth login` output, if it has been printed. */
export function findSignInUrl(output: string): string | null {
  return output.match(/https:\/\/\S*oauth\/authorize\S*/)?.[0] ?? null;
}

export class SignInError extends Error {}

/** One `claude auth login` at a time, waiting for the code the owner pastes. */
export class ClaudeSignIn {
  private child: ChildProcessWithoutNullStreams | null = null;
  private output = "";
  private expiry: NodeJS.Timeout | null = null;

  /** Starts a fresh sign-in and returns the link to open. */
  async start(): Promise<string> {
    this.cancel();
    this.output = "";
    const child = spawn(CLAUDE_BIN, ["auth", "login"], { env: cliEnv(), stdio: ["pipe", "pipe", "pipe"] });
    this.child = child;
    child.stdout.setEncoding("utf8");
    child.stderr.setEncoding("utf8");
    child.stdout.on("data", (d: string) => (this.output += d));
    child.stderr.on("data", (d: string) => (this.output += d));
    child.on("close", () => {
      if (this.child === child) this.child = null;
    });
    // A link nobody finishes is dropped after 10 minutes.
    this.expiry = setTimeout(() => this.cancel(), 10 * 60_000);
    const url = await this.waitFor(() => findSignInUrl(this.output), 20_000);
    if (!url) {
      this.cancel();
      throw new SignInError("claude auth login did not print a sign-in link");
    }
    return url;
  }

  /** Sends the pasted code; resolves when `claude` says the login worked. */
  async complete(code: string): Promise<void> {
    const child = this.child;
    if (!child) throw new SignInError("No sign-in in progress; start again");
    const before = this.output.length;
    child.stdin.write(`${code.trim()}\n`);
    const outcome = await this.waitFor(() => {
      const reply = this.output.slice(before);
      if (/login successful/i.test(reply)) return "ok";
      if (/error|invalid|failed/i.test(reply) || this.child !== child) return "failed";
      return null;
    }, 60_000);
    const reply = this.output.slice(before).trim().split("\n").at(-1) ?? "";
    if (outcome !== "ok") {
      this.cancel();
      throw new SignInError(reply || "Sign-in did not finish");
    }
    this.cancel();
  }

  cancel(): void {
    if (this.expiry) clearTimeout(this.expiry);
    this.expiry = null;
    this.child?.kill("SIGTERM");
    this.child = null;
  }

  private async waitFor<T>(check: () => T | null, timeoutMs: number): Promise<T | null> {
    const deadline = Date.now() + timeoutMs;
    while (Date.now() < deadline) {
      const value = check();
      if (value) return value;
      await new Promise((r) => setTimeout(r, 200));
    }
    return check();
  }
}
