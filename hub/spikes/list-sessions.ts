// Spike: can we enumerate all Claude Code sessions across projects without spending tokens?
import { listSessions, getSessionMessages } from "@anthropic-ai/claude-agent-sdk";

const t0 = Date.now();
const sessions = await listSessions({ limit: 15, includeSdkSessions: false } as any);
console.log(`listSessions: ${sessions.length} sessions in ${Date.now() - t0}ms`);
for (const s of sessions) {
  console.log(
    new Date(s.lastModified).toISOString().slice(0, 16),
    "|", (s as any).cwd?.replace(process.env.HOME!, "~"),
    "|", s.gitBranch ?? "-",
    "|", (s.customTitle ?? s.summary ?? "").slice(0, 60),
  );
}

const first = sessions.find((s) => s.sessionId !== process.env.CLAUDE_CODE_SESSION_ID);
if (first) {
  const msgs = await getSessionMessages(first.sessionId, { limit: 400 });
  const lastAssistant = [...msgs].reverse().find((m) => m.type === "assistant");
  const content = (lastAssistant?.message as any)?.content;
  const text = Array.isArray(content) ? content.filter((c: any) => c.type === "text").map((c: any) => c.text).join(" ") : "";
  console.log(`\nsession ${first.sessionId}: ${msgs.length} msgs; last assistant text:\n${text.slice(0, 300)}`);
}
