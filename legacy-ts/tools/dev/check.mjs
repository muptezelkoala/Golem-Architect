// npm run check: build + full test set; one line on success ("OK build, 465 test"),
// else only the first 20 lines of what failed. Full output in logs/build.log, logs/test.log.
import { spawnSync } from 'node:child_process';
import { mkdirSync, writeFileSync } from 'node:fs';
import { runTests, TESTS } from './test.mjs';

mkdirSync('logs', { recursive: true });
const b = spawnSync('npm', ['run', 'build'], { encoding: 'utf8' });
const bout = (b.stdout ?? '') + (b.stderr ?? '');
writeFileSync('logs/build.log', bout);
if (b.status !== 0) {
  const err = bout.split('\n').filter((l) => /error|Error/.test(l));
  console.log((err.length ? err : bout.split('\n').slice(-20)).slice(0, 20).join('\n'));
  console.log('FAIL build · logs/build.log');
  process.exit(1);
}
const t = runTests(TESTS);
if (t.failOut) {
  console.log(t.failOut.split('\n').slice(0, 20).join('\n'));
  console.log(`OK build, FAIL test (${t.checks} ok) · logs/test.log`);
  process.exit(1);
}
console.log(`OK build, ${t.checks} test`);
