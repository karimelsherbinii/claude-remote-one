import { Manager } from "../src/manager.js";
const m = new Manager();
m.reset();
for (const q of ["هل PR 39 في storefront اتعمله merge ولا لسه؟ جملة واحدة", "وإيه المشاريع اللي فيها sessions شغالة دلوقتي؟ باختصار"]) {
  const t0 = Date.now();
  let first = 0;
  const r = await m.ask(q, (e) => {
    if (e.type === "tool") console.log(`  [tool ${((Date.now() - t0) / 1000).toFixed(1)}s] ${e.name}`);
    if (e.type === "delta" && !first) first = Date.now() - t0;
  });
  console.log(`Q: ${q}\nfirst token ${(first / 1000).toFixed(1)}s, total ${((Date.now() - t0) / 1000).toFixed(1)}s, error=${r.error}\nA: ${r.text}\n`);
}
process.exit(0);
