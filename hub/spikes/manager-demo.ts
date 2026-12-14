import { Manager } from "../src/manager.js";
const m = new Manager();
const q = process.argv[2] ?? "إيه آخر حاجة اتعملت في مشروع storefront؟ باختصار";
const t0 = Date.now();
let first = 0;
const r = await m.ask(q, (e) => {
  if (e.type === "tool") console.log(`  [tool ${((Date.now() - t0) / 1000).toFixed(1)}s] ${e.name}`);
  if (e.type === "delta" && !first) first = Date.now() - t0;
});
console.log(`\nfirst token ${(first / 1000).toFixed(1)}s, total ${((Date.now() - t0) / 1000).toFixed(1)}s, error=${r.error}\n---\n${r.text}`);
process.exit(0);
