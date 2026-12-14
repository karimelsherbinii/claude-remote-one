// stdio MCP server the manager session loads with --mcp-config.
// Gives the manager a read view of every project plus two ways to hand work
// to sessions that have no running process.
import { McpServer } from "@modelcontextprotocol/sdk/server/mcp.js";
import { StdioServerTransport } from "@modelcontextprotocol/sdk/server/stdio.js";
import { z } from "zod";
import { continueSession, gitSummary, prStatus, startTask } from "./dispatch.js";
import { writeAssistantName } from "./assistant-identity.js";
import { ownerName } from "./owner.js";
import { MANAGER_HOME_NAME } from "./paths.js";
import { allSessions, projects, sessionTail, type ProjectSummary } from "./sessions.js";
import { DesktopSessionIndex, openUrl } from "./desktop-links.js";

const server = new McpServer({ name: "hub", version: "0.1.0" });

const text = (t: string) => ({ content: [{ type: "text" as const, text: t }] });

const desktopSessions = new DesktopSessionIndex();
/** " | open: <url>" when the Claude desktop app has this session, else "" (terminal-only sessions have no link). */
const openPart = async (sessionId: string) =>
  (await desktopSessions.localIdFor(sessionId).catch(() => null)) ? ` | open: ${openUrl(sessionId)}` : "";
const ago = (ms: number) => {
  const m = Math.round((Date.now() - ms) / 60_000);
  if (m < 60) return `${m}m ago`;
  const h = Math.round(m / 60);
  return h < 48 ? `${h}h ago` : `${Math.round(h / 24)}d ago`;
};

async function findProject(name: string): Promise<ProjectSummary | string> {
  const all = await projects();
  const q = name.trim().toLowerCase();
  const exact = all.filter((p) => p.project.toLowerCase() === q);
  const hits = exact.length ? exact : all.filter((p) => p.project.toLowerCase().includes(q) || p.root?.toLowerCase().includes(q));
  if (hits.length === 1) return hits[0];
  if (!hits.length) return `No project matches "${name}". Known: ${all.map((p) => p.project).join(", ")}`;
  return `"${name}" matches several projects: ${hits.map((p) => `${p.project} (${p.root})`).join("; ")}. Ask which one.`;
}

server.registerTool(
  "list_projects",
  {
    description: "All projects with Claude Code sessions on this Mac, most recent first: last activity, running sessions, latest session titles (with an open: link for sessions in the Claude desktop app).",
    inputSchema: { limit: z.number().int().min(1).max(60).optional() },
  },
  async ({ limit }) => {
    const visible = (await projects()).filter((p) => p.project !== "scratch" && p.project !== MANAGER_HOME_NAME && p.project !== "tmp");
    const running = visible.filter((p) => p.liveCount > 0);
    const all = visible.slice(0, limit ?? 25);
    const header = `${running.length} projects have running sessions: ${running.map((p) => `${p.project} (${p.liveCount})`).join(", ") || "none"}.\n"Running" means the process is open; idle = waiting for ${ownerName()}, busy = working now.\n`;
    return text(
      header +
      (await Promise.all(
        all.map(async (p) => {
          const top = (
            await Promise.all(
              p.sessions.slice(0, 3).map(async (s) => `    - ${s.title.slice(0, 70)}${s.live ? ` [${s.live}]` : ""}${await openPart(s.sessionId)}`),
            )
          ).join("\n");
          return `${p.project} — ${ago(p.lastActivity)}, ${p.liveCount} running, ${p.sessions.length} sessions\n${top}`;
        }),
      )).join("\n"),
    );
  },
);

server.registerTool(
  "project_status",
  {
    description: "One project in detail: its sessions (id, title, branch, running state, open: link when the desktop app has it), git status and recent commits, and the latest exchange of its most recent session.",
    inputSchema: { project: z.string().describe("Project folder name or part of it, e.g. storefront") },
  },
  async ({ project }) => {
    const p = await findProject(project);
    if (typeof p === "string") return text(p);
    const sessions = (
      await Promise.all(
        p.sessions
          .slice(0, 10)
          .map(async (s) => `- ${s.sessionId} | ${ago(s.lastModified)} | ${s.live ?? "not running"} | ${s.branch ?? "-"} | ${s.title.slice(0, 80)}${await openPart(s.sessionId)}`),
      )
    ).join("\n");
    // Several sessions often work on one project; the newest state may be in
    // any of them, so show the latest exchange of the three most recent.
    const recent = await Promise.all(
      p.sessions.slice(0, 3).map(async (s) => {
        const tail = await sessionTail(s.sessionId, 2, s.cwd);
        const body = tail.map((t) => `[${t.role} ${t.at ?? ""}] ${t.text.slice(0, 1500)}`).join("\n");
        return `## latest in "${s.title}" (${ago(s.lastModified)}, ${s.branch ?? "no branch"})\n${body || "(no text messages)"}`;
      }),
    );
    const git = p.root ? await gitSummary(p.root) : "no folder";
    return text(
      [
        `# ${p.project}  (${p.root})`,
        `## sessions (newest first)\n${sessions}`,
        `## git (main folder)\n${git}`,
        ...recent,
        "Note: sessions may contradict each other; the newer timestamp wins. Use session_tail for more.",
      ].join("\n\n"),
    );
  },
);

server.registerTool(
  "session_tail",
  {
    description: "The last N user/assistant messages of one session (text only).",
    inputSchema: { sessionId: z.string().uuid(), n: z.number().int().min(1).max(30).optional() },
  },
  async ({ sessionId, n }) => {
    const s = (await allSessions()).find((x) => x.sessionId === sessionId);
    const tail = await sessionTail(sessionId, n ?? 8, s?.cwd);
    if (!tail.length) return text("No messages found for that session id.");
    return text(tail.map((t) => `[${t.role} ${t.at ?? ""}] ${t.text.slice(0, 1500)}`).join("\n\n"));
  },
);

server.registerTool(
  "pr_status",
  {
    description: "Live pull request state from GitHub for a project: one PR by number (merged? draft? review?), or the open PRs when no number is given. Use this instead of guessing from transcripts.",
    inputSchema: { project: z.string(), number: z.number().int().positive().optional() },
  },
  async ({ project, number }) => {
    const p = await findProject(project);
    if (typeof p === "string") return text(p);
    if (!p.root) return text("That project has no known folder.");
    return text(await prStatus(p.root, number));
  },
);

server.registerTool(
  "continue_session",
  {
    description:
      "Send a message to a session that is NOT running: it resumes in the background under the same id and works on it. For a running session use SendMessage instead.",
    inputSchema: { sessionId: z.string().uuid(), message: z.string().min(1) },
  },
  async ({ sessionId, message }) => {
    const s = (await allSessions()).find((x) => x.sessionId === sessionId);
    if (!s?.cwd) return text("Unknown session id, or its folder is unknown.");
    const r = await continueSession(sessionId, s.cwd, message);
    return text(`${r.ok ? "Started" : "Failed"}: ${r.detail}`);
  },
);

server.registerTool(
  "start_task",
  {
    description: "Start a NEW background Claude Code session in a project's folder with a task. Use only when no existing session fits.",
    inputSchema: {
      project: z.string(),
      prompt: z.string().min(1).describe("Full task for the new session, in the owner's words"),
      name: z.string().max(60).optional(),
    },
  },
  async ({ project, prompt, name }) => {
    const p = await findProject(project);
    if (typeof p === "string") return text(p);
    if (!p.root) return text("That project has no known folder.");
    const r = await startTask(p.root, prompt, name);
    return text(`${r.ok ? "Started" : "Failed"}: ${r.detail}`);
  },
);

server.registerTool(
  "set_my_name",
  {
    description:
      `Change your own name when ${ownerName()} gives you one ("اسمك كذا", "هسميك كذا"). The app's header shows it and you use it from your next reply on.`,
    inputSchema: { name: z.string().min(1).max(30).describe(`The name exactly as ${ownerName()} said it`) },
  },
  async ({ name }) => {
    const saved = writeAssistantName(name);
    return text(saved ? `Done: your name is now "${saved}".` : "That name can't be used (1-30 characters, no quotes).");
  },
);

await server.connect(new StdioServerTransport());
