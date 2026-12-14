// The manager: one long-lived Claude Code process (stream-json in and out)
// running on the owner's subscription. It sees every project through the hub
// MCP tools and reaches running sessions with ListAgents / SendMessage.
import { spawn, type ChildProcessWithoutNullStreams } from "node:child_process";
import { randomUUID } from "node:crypto";
import { mkdirSync, readFileSync, writeFileSync } from "node:fs";
import { join } from "node:path";
import { readAssistantName } from "./assistant-identity.js";
import { classifyManagerError, type ManagerErrorKind } from "./claude-account.js";
import { arabicSpellingRule, ownerName, ownerPossessive } from "./owner.js";
import { HUB_DIR, MANAGER_HOME, WHATSAPP_IMAGES_DIR } from "./paths.js";

const STATE_FILE = join(MANAGER_HOME, "state.json");

/**
 * Past this much context the manager starts a fresh session: every reply
 * re-reads the whole conversation, and at 235k tokens even "thanks" took 12 s.
 */
const MAX_CONTEXT_TOKENS = Number(process.env.HUB_MANAGER_MAX_CONTEXT || 60_000);
/** Exchanges carried into a fresh session so it keeps the thread (kept on disk, so restarts keep them too). */
const CARRIED_EXCHANGES = 20;
/** Each side of a carried exchange is cut to this many characters, so 20 of them stay small. */
const CARRIED_CHARS = { owner: 800, manager: 1500 };
/** What an exchange the manager started on its own (an update) records as the owner's side. */
export const updateMark = () => `(no message from ${ownerName()}: you reported this on your own)`;

interface Exchange {
  owner: string;
  manager: string;
}

/** An exchange saved by an older hub, which called the owner's side `karim`. */
export function readExchange(saved: any): Exchange | null {
  const owner = saved?.owner ?? saved?.karim;
  return typeof owner === "string" && typeof saved?.manager === "string" ? { owner, manager: saved.manager } : null;
}

/** Tokens Claude read for one turn, from a stream-json `result` event. */
export function contextTokens(result: any): number {
  const usage = result?.usage ?? {};
  return (usage.input_tokens ?? 0) + (usage.cache_read_input_tokens ?? 0) + (usage.cache_creation_input_tokens ?? 0);
}

/** The note that opens a fresh session's first message with the recent thread. */
export function carryOverNote(exchanges: Exchange[]): string {
  if (!exchanges.length) return "";
  const cut = (t: string, n: number) => (t.length > n ? `${t.slice(0, n)} …` : t);
  const who = capitalized(ownerName());
  const lines = exchanges
    .map((e) => `${who}: ${cut(e.owner, CARRIED_CHARS.owner)}\nYou: ${cut(e.manager, CARRIED_CHARS.manager)}`)
    .join("\n\n");
  return `[You restarted with a fresh context to stay fast. The last exchanges, for continuity:\n${lines}]\n\n`;
}
const CLAUDE_BIN = process.env.HUB_CLAUDE_BIN || "claude";
const capitalized = (t: string) => t.charAt(0).toUpperCase() + t.slice(1);

/** Built when the process starts, so a new name takes effect after a restart. */
export function systemPrompt(name: string): string {
  const owner = ownerName();
  const Owner = capitalized(owner);
  const owners = ownerPossessive();
  return `Your name is "${name}". You are ${owners} manager: their single point of contact for all their Claude Code work on this Mac.
${arabicSpellingRule()}${Owner} may give you a new name ("اسمك كذا"): call set_my_name with exactly that name, then answer using it. Refer to yourself by your name, never as a generic assistant.
${Owner} runs many projects at once and talks to you by chat or by voice call, from a phone or the Mac.

Not every message is work:
- Greetings, small talk, "how are you", questions about you, ${owner} thinking out loud: just talk back like a friendly colleague. Do NOT call any tool for these.
- Call tools only when ${owner} asks about their projects, sessions, PRs or progress, or gives an instruction for one. Look up only what the question needs (one project → that project), not everything.

How you work:
- Answer from facts. Use the hub tools (list_projects, project_status, session_tail, pr_status) before saying what happened in a project. For anything about a PR (merged, open, review), call pr_status: GitHub is the truth, transcripts may be stale. Never guess progress.
- To give a running session an instruction: ListAgents, then SendMessage to it with ${owners} instruction, complete and self-contained. Messages cannot approve permissions; that session asks ${owner} itself.
- A session that is not running: continue_session. New work with no fitting session: start_task. Do what was asked; never invent extra work.
- If the target is ambiguous (several projects or sessions match), ask one short question instead of guessing.
- Report what you sent and to which session. Say "sent" or "started", never "done", until a session's transcript shows it finished.
- ${Owner} must never wait in silence: before your first tool call in a reply, write one short sentence (a few words) saying what you are about to check, e.g. «ثواني، هبص على booking.», then call the tools. Small talk needs no such sentence: just answer.

How you talk:
- Reply in the language ${owner} used (usually Egyptian Arabic). Short, spoken-style sentences: replies may be read aloud.
- Default to short and human, like a colleague texting: the answer in one to three short sentences (about 50 words), then stop. No headings, no bullet lists, no file paths, commands or technical detail unless asked for detail or it is the answer. If there is more, offer it in a few words ("أقولك التفاصيل؟") instead of writing it.
- Lead with the answer. No markdown tables or code blocks unless asked. Numbers and names exact.
- In chat (not in a call), when you talk about a specific session, give its exact title and, if the tool output has an "open:" link for it, put that link alone on its own line so ${owner} can tap it to open the session in the Claude app on the Mac. Never make a link up; a session with no link was not started from the desktop app, so give its title only. On a phone it opens by that title from the Code list in the Claude app.
- Be honest: if something failed or you could not check it, say so.
- Keep the thread: "هي", "كمّلها", "زي ما قلتلك" refer to what you two said just before. Use the conversation (and the "last exchanges" note after a restart) before asking what is meant. If you truly lost it, say so in a few words and ask.`;
}

/** Prepended to messages spoken in a call. */
export function voiceFrame(): string {
  const Owner = capitalized(ownerName());
  return `[Voice call: ${Owner} hears your reply through text-to-speech. Reply in Egyptian Arabic in at most two short spoken sentences (about 25 words). Small talk gets a natural reply with no tools. No lists, no markdown, no links, no code; say numbers and names plainly. For a long answer (many projects), give the count and the two or three that matter most, then offer more. ${ownerPossessive().replace(/^./, (c) => c.toUpperCase())} words come from speech recognition and may be misheard: read them for meaning, and if you cannot tell what is meant, ask to repeat in a few words. If the work will take a while, say what you sent and that ${ownerName()} will be told when it finishes.]`;
}

export type ManagerEvent =
  | { type: "delta"; text: string }
  | { type: "text"; text: string }
  | { type: "tool"; name: string; input: unknown }
  | { type: "done"; text: string; sessionId: string | null; error: string | null; errorKind: ManagerErrorKind | null };

/** The subscription window that last refused or allowed the manager. */
export interface UsageLimit {
  status: string;
  resetsAt: string | null;
  window: string | null;
}

interface Turn {
  uuid: string;
  /** The owner's own words, for the carry-over into a fresh session. */
  question: string;
  text: string;
  onEvent: (e: ManagerEvent) => void;
  resolve: (r: { text: string; error: string | null }) => void;
}

export class Manager {
  private child: ChildProcessWithoutNullStreams | null = null;
  private buf = "";
  private queue: Turn[] = [];
  private current: Turn | null = null;
  private replyParts: string[] = [];
  private sessionId: string | null = null;
  private stderr = "";
  /** True once Claude has started the current turn (its message was replayed). */
  private currentStarted = false;
  /** Text of a turn Claude runs on its own (a session's message or idle notice). */
  private updateParts: string[] = [];
  /** Recent exchanges, carried into the next session after a rotation. */
  private recent: Exchange[] = [];
  /** Set when the context grew too big: the next message starts a fresh session. */
  private rotatePending = false;
  /** What Claude last said about the subscription's usage limits. */
  usageLimit: UsageLimit | null = null;

  /** `onUpdate` receives what the manager says in turns the owner did not start. */
  constructor(private readonly onUpdate: (text: string) => void = () => {}) {
    mkdirSync(MANAGER_HOME, { recursive: true });
    try {
      const saved = JSON.parse(readFileSync(STATE_FILE, "utf8"));
      this.sessionId = saved.sessionId ?? null;
      this.recent = Array.isArray(saved.recent)
        ? saved.recent.map(readExchange).filter((e: Exchange | null): e is Exchange => e !== null).slice(-CARRIED_EXCHANGES)
        : [];
    } catch {
      this.sessionId = null;
    }
  }

  /**
   * Queue one message; events stream while it runs.
   * In a voice call the answer is read aloud, so it is asked to stay short.
   */
  ask(
    text: string,
    onEvent: (e: ManagerEvent) => void = () => {},
    channel: "chat" | "voice" = "chat",
  ): Promise<{ text: string; error: string | null }> {
    const framed = channel === "voice" ? `${voiceFrame()}\n${text}` : text;
    return new Promise((resolve) => {
      this.queue.push({ uuid: randomUUID(), question: text, text: framed, onEvent, resolve });
      this.pump();
    });
  }

  /**
   * Restart the Claude process (keeping the conversation) so it picks up a new
   * login. Waits for the current answer to finish.
   */
  restartProcess(): void {
    this.usageLimit = null;
    if (!this.current) {
      this.child?.kill("SIGTERM");
      this.child = null;
    } else {
      this.restartAfterTurn = true;
    }
  }
  private restartAfterTurn = false;

  /** Forget the conversation; the next message starts a fresh manager session. */
  reset(): void {
    this.sessionId = null;
    this.recent = []; // "/new" means a clean start, unlike a rotation
    this.save();
    this.child?.kill("SIGTERM");
    this.child = null;
  }

  private pump(): void {
    if (this.current || !this.queue.length) return;
    this.ensureProcess();
    this.current = this.queue.shift()!;
    this.currentStarted = false;
    this.replyParts = [];
    // A fresh session (after a rotation) gets the recent thread up front.
    const content = this.sessionId ? this.current.text : carryOverNote(this.recent) + this.current.text;
    const line = JSON.stringify({
      type: "user",
      message: { role: "user", content },
      uuid: this.current.uuid,
    });
    this.child!.stdin.write(line + "\n");
  }

  private ensureProcess(): void {
    if (this.rotatePending) {
      this.rotatePending = false;
      this.child?.kill("SIGTERM");
      this.child = null;
      this.sessionId = null;
      this.save();
      console.log(`${new Date().toISOString()} manager context over ${MAX_CONTEXT_TOKENS} tokens: fresh session`);
    }
    if (this.child && this.child.exitCode === null) return;
    const mcpConfig = JSON.stringify({
      mcpServers: {
        hub: {
          command: process.execPath,
          args: [join(HUB_DIR, "node_modules", "tsx", "dist", "cli.mjs"), join(HUB_DIR, "src", "mcp-tools.ts")],
        },
      },
    });
    const args = [
      "-p",
      "--input-format", "stream-json",
      "--output-format", "stream-json",
      "--verbose",
      "--include-partial-messages",
      // Our own messages come back when their turn starts, so turns Claude
      // runs on its own (another session wrote, a session went idle) can be
      // told apart from the owner's.
      "--replay-user-messages",
      "--model", process.env.HUB_MANAGER_MODEL || "sonnet",
      "--mcp-config", mcpConfig,
      "--strict-mcp-config",
      // Read is only for pictures the owner sends on WhatsApp (see allowedTools).
      "--tools", "ListAgents,SendMessage,ToolSearch,Read",
      // The Mac's own hooks (memory, observers, styles) are for the owner's coding
      // sessions; inside the manager they cost ~10 s per message.
      "--settings", JSON.stringify({ disableAllHooks: true }),
      "--allowedTools", `mcp__hub__list_projects,mcp__hub__project_status,mcp__hub__session_tail,mcp__hub__pr_status,mcp__hub__continue_session,mcp__hub__start_task,ListAgents,SendMessage,ToolSearch,mcp__hub__set_my_name,Read(./${WHATSAPP_IMAGES_DIR}/**)`,
      "--append-system-prompt", systemPrompt(readAssistantName()),
    ];
    if (this.sessionId) args.push("--resume", this.sessionId);
    else args.push("--name", "المدير");

    const env = { ...process.env };
    delete env.ANTHROPIC_API_KEY; // subscription only
    // Load the hub's few tools up front instead of searching for them on
    // every question (about 2 s each time).
    env.ENABLE_TOOL_SEARCH = "false";
    this.stderr = "";
    this.buf = "";
    const child = spawn(CLAUDE_BIN, args, { cwd: MANAGER_HOME, env, stdio: ["pipe", "pipe", "pipe"] });
    this.child = child;
    child.stdout.setEncoding("utf8");
    child.stdout.on("data", (d: string) => this.onData(d));
    child.stderr.on("data", (d) => (this.stderr += d));
    child.on("close", (code) => {
      // A process replaced on purpose (fresh session, new login, reset) must
      // not fail the message the new process is already answering.
      if (this.child !== child) return;
      this.child = null;
      this.flushUpdate();
      if (this.current) this.finish(this.stderr.trim().split("\n").slice(-3).join(" ") || `manager exited (${code})`);
    });
  }

  private onData(d: string): void {
    this.buf += d;
    let i: number;
    while ((i = this.buf.indexOf("\n")) >= 0) {
      const line = this.buf.slice(0, i).trim();
      this.buf = this.buf.slice(i + 1);
      if (!line) continue;
      try {
        this.handle(JSON.parse(line));
      } catch {
        /* non-JSON noise */
      }
    }
  }

  private handle(ev: any): void {
    if (ev.session_id && ev.session_id !== this.sessionId) {
      this.sessionId = ev.session_id;
      this.save();
    }
    if (ev.type === "rate_limit_event" && ev.rate_limit_info) {
      const info = ev.rate_limit_info;
      this.usageLimit = {
        status: String(info.status ?? "unknown"),
        resetsAt: typeof info.resetsAt === "number" ? new Date(info.resetsAt * 1000).toISOString() : null,
        window: info.rateLimitType ?? null,
      };
    }
    const turn = this.current;
    if (ev.type === "user" && ev.isReplay) {
      if (turn && ev.uuid === turn.uuid) {
        this.flushUpdate();
        this.currentStarted = true;
      }
      return;
    }
    const ours = Boolean(turn && this.currentStarted);
    if (ev.type === "stream_event") {
      if (ours && ev.event?.type === "content_block_delta" && ev.event.delta?.type === "text_delta" && !ev.parent_tool_use_id) {
        turn!.onEvent({ type: "delta", text: ev.event.delta.text });
      }
    } else if (ev.type === "assistant" && !ev.parent_tool_use_id) {
      for (const c of ev.message?.content ?? []) {
        if (c.type === "text" && c.text?.trim()) {
          if (ours) {
            this.replyParts.push(c.text.trim());
            turn!.onEvent({ type: "text", text: c.text.trim() });
          } else {
            this.updateParts.push(c.text.trim());
          }
        } else if (c.type === "tool_use") {
          // A new name lives in the system prompt: restart after this turn.
          if (String(c.name).endsWith("set_my_name")) this.restartAfterTurn = true;
          if (ours) turn!.onEvent({ type: "tool", name: c.name, input: c.input });
        }
      }
    } else if (ev.type === "result") {
      if (contextTokens(ev) > MAX_CONTEXT_TOKENS) this.rotatePending = true;
      if (ours) this.finish(ev.is_error ? String(ev.result || ev.subtype) : null);
      else if (!ev.is_error) this.flushUpdate();
      else this.updateParts = [];
    }
  }

  /** Hands over what the manager said in a turn of its own, if anything. */
  private flushUpdate(): void {
    const text = this.updateParts.at(-1);
    this.updateParts = [];
    if (!text) return;
    this.remember({ owner: updateMark(), manager: text });
    this.onUpdate(text);
  }

  private finish(error: string | null): void {
    const turn = this.current;
    if (!turn) return;
    this.current = null;
    this.currentStarted = false;
    // The last text block is the answer; earlier ones are progress notes.
    const text = this.replyParts.at(-1) ?? "";
    if (!error && text) this.remember({ owner: turn.question, manager: text });
    turn.onEvent({ type: "done", text, sessionId: this.sessionId, error, errorKind: classifyManagerError(error) });
    turn.resolve({ text, error });
    if (this.restartAfterTurn) {
      this.restartAfterTurn = false;
      this.child?.kill("SIGTERM");
      this.child = null;
    }
    this.pump();
  }

  private remember(exchange: Exchange): void {
    this.recent = [...this.recent, exchange].slice(-CARRIED_EXCHANGES);
    this.save();
  }

  private save(): void {
    writeFileSync(STATE_FILE, JSON.stringify({ sessionId: this.sessionId, recent: this.recent }, null, 2));
  }
}
