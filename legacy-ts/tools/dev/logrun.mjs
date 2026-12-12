// node tools/dev/logrun.mjs <name> -- <cmd> [args...]
// Runs a long command (bench), full output to logs/<name>.log, at most 10 summary lines on screen.
import { spawnSync } from 'node:child_process';
import { mkdirSync, writeFileSync } from 'node:fs';

const i = process.argv.indexOf('--');
const name = process.argv[2];
const [cmd, ...args] = process.argv.slice(i + 1);
mkdirSync('logs', { recursive: true });
const r = spawnSync(cmd, args, { encoding: 'utf8', maxBuffer: 64 << 20 });
const out = (r.stdout ?? '') + (r.stderr ?? '');
writeFileSync(`logs/${name}.log`, out);
const lines = out.split('\n').filter((l) => /->|summary|done:|error|fail/i.test(l));
console.log([...lines.slice(-9), `${r.status === 0 ? 'OK' : 'FAIL'} ${name} · logs/${name}.log`].join('\n'));
process.exit(r.status ?? 1);
