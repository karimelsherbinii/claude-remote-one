import { projects, sessionTail } from "../src/sessions.js";
const t0 = Date.now();
const ps = await projects(300);
console.log(`${ps.length} projects in ${Date.now() - t0}ms`);
for (const p of ps.slice(0, 12)) {
  console.log(`${new Date(p.lastActivity).toISOString().slice(5, 16)}  ${p.project.padEnd(22)} live=${p.liveCount} sessions=${p.sessions.length}  latest: ${p.sessions[0].title.slice(0, 50)}`);
}
const s = ps.find((p) => p.project === "storefront")?.sessions[0];
if (s) {
  console.log(`\n--- tail of storefront / ${s.title}`);
  for (const t of await sessionTail(s.sessionId, 4, s.cwd)) console.log(`[${t.role}] ${t.text.slice(0, 160).replace(/\n/g, " ")}`);
}
