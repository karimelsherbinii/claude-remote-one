// Spike: does the Agent SDK authenticate with the stored claude.ai login (no ANTHROPIC_API_KEY)?
import { query } from "@anthropic-ai/claude-agent-sdk";

const t0 = Date.now();
for await (const m of query({
  prompt: "Reply with exactly: pong",
  options: { model: "claude-haiku-5-5", maxTurns: 1, allowedTools: [], settingSources: [] },
})) {
  if (m.type === "system" && m.subtype === "init") {
    console.log("init: apiKeySource =", (m as any).apiKeySource, "| model =", (m as any).model);
  }
  if (m.type === "result") {
    console.log("result:", m.subtype, "|", (m as any).result, "| cost $", (m as any).total_cost_usd, "|", Date.now() - t0, "ms");
  }
}
