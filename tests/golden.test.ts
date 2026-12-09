// Aşama 18: docs/golden/*.json exist and equal what tools/dev/golden.ts produces now (seeded, deterministic).
// A balance change makes this fail on purpose: regenerate with `npx tsx tools/dev/golden.ts` and review the diff.
import { readFileSync } from 'node:fs';
import { GOLDEN_FILES } from '../tools/dev/golden';

let bad = 0;
const ok = (c: boolean, m: string) => {
  console.log(`${c ? 'ok  ' : 'FAIL'} golden: ${m}`);
  if (!c) bad++;
};
for (const [name, fn] of Object.entries(GOLDEN_FILES)) {
  let file = '';
  try {
    file = readFileSync(new URL(`../docs/golden/${name}`, import.meta.url), 'utf8');
  } catch {
    /* missing */
  }
  ok(file.length > 0, `${name} var`);
  ok(file === JSON.stringify(fn(), null, 1) + '\n', `${name} üretici çıktısıyla aynı (deterministik)`);
}
if (bad) process.exit(1);
