// Headless test runner: full output to logs/test.log, one summary line on screen
// ("OK 465 test" or the first 20 lines of failing output).
//   npm test                      all tests (stage end)
//   npm run test:related          tests touching files changed since HEAD (git diff + untracked)
//   npm run test:related -- camps activation   tests whose file name contains a filter
import { spawnSync, execSync } from 'node:child_process';
import { mkdirSync, writeFileSync, readFileSync, existsSync } from 'node:fs';
import { basename } from 'node:path';

export const TESTS = [
  'sim', 'collision', 'dynres', 'camps', 'activation', 'xp', 'save', 'village', 'loot', 'craft',
  'skills', 'interact', 'quests', 'explore', 'stuck', 'bot', 'hints', 'codex', 'nodes', 'raid', 'economy', 'well', 'balance', 'tabbar', 'story', 'golden', 'inventory', 'slots', 'decor', 'ui',
].map((n) => `tests/${n}.test.ts`);

function related(filters) {
  if (filters.length) return TESTS.filter((t) => filters.some((f) => basename(t).includes(f)));
  let changed = [];
  try {
    changed = execSync('git diff --name-only HEAD; git ls-files --others --exclude-standard', { encoding: 'utf8' })
      .split('\n').filter((f) => /^(src|tests)\/.*\.(ts|json)$/.test(f));
  } catch { /* no git */ }
  const mods = changed.map((f) => basename(f).replace(/\.(ts|json)$/, ''));
  return TESTS.filter((t) => changed.includes(t) || (existsSync(t) && mods.some((m) => new RegExp(`/${m}(\\.json)?'`).test(readFileSync(t, 'utf8')))));
}

export function runTests(files) {
  mkdirSync('logs', { recursive: true });
  let log = '', checks = 0, failOut = '';
  for (const f of files) {
    const r = spawnSync('node_modules/.bin/tsx', [f], { encoding: 'utf8' });
    const out = (r.stdout ?? '') + (r.stderr ?? '');
    log += `### ${f} (exit ${r.status})\n${out}\n`;
    checks += out.split('\n').filter((l) => /^ok\b/.test(l)).length;
    if (r.status !== 0) {
      const bad = out.split('\n').filter((l) => /^FAIL|Error|^\s+at /.test(l));
      failOut += `--- ${f}\n${(bad.length ? bad : out.split('\n').slice(-20)).join('\n')}\n`;
    }
  }
  writeFileSync('logs/test.log', log);
  return { checks, files: files.length, failOut };
}

if (process.argv[1].endsWith('test.mjs')) {
  const args = process.argv.slice(2);
  const rel = args[0] === '--related';
  const files = rel ? related(args.slice(1)) : TESTS;
  if (!files.length) {
    console.log('test:related: değişen dosyaya dokunan test yok (filtre ver: npm run test:related -- camps)');
    process.exit(0);
  }
  const r = runTests(files);
  if (r.failOut) {
    console.log(r.failOut.split('\n').slice(0, 20).join('\n'));
    console.log(`FAIL (${r.checks} ok kontrol, ${r.files} dosya) · tam çıktı logs/test.log`);
    process.exit(1);
  }
  console.log(`OK ${r.checks} test (${r.files} dosya${rel ? ': ' + files.map((f) => basename(f, '.test.ts')).join(' ') : ''}) · logs/test.log`);
}
