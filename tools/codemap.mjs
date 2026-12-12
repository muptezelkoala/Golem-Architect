// node tools/codemap.mjs: writes docs/CODEMAP.md for the Godot game (Aşama 26: the TS sources moved to legacy-ts/).
// godot/**/*.gd (addons excluded): class_name + functions + the first "##" doc sentence; tools/: first comment line.
import { readdirSync, readFileSync, statSync, writeFileSync } from 'node:fs';
import { join } from 'node:path';

const clip = (s, n) => (s.length > n ? s.slice(0, n - 1).trimEnd() + '…' : s);
const walk = (d, ok) => readdirSync(d).sort().flatMap((n) => {
  const p = join(d, n);
  if (n === 'addons' || n === '.godot' || n === 'build' || n === 'node_modules') return [];
  return statSync(p).isDirectory() ? walk(p, ok) : ok(n) ? [p] : [];
});
const out = [
  '# CODEMAP (otomatik)',
  '',
  '`node tools/codemap.mjs` ile üretilir, elle düzenleme. Oryantasyon için önce bunu oku, sonra `grep -n` ve aralıkla oku.',
  'Godot 4.7 (GDScript, statik tip). Autoload: Data, Loc, Save, Sim, Settings (project.godot). sim/ saf mantık (RefCounted, Node yok), render/ görünüm, ui/ dokunmatik, tests/ GUT, debug/ prob ve botlar.',
  'TypeScript sürümü `legacy-ts/` altında donduruldu (etiket `ts-final`); burada listelenmez.',
];
let dir = '';
for (const f of walk('godot', (n) => n.endsWith('.gd'))) {
  const d = f.slice(0, f.lastIndexOf('/'));
  if (d !== dir) {
    dir = d;
    out.push('', `## ${d}/`, '', '| dosya | satır | sınıf / fonksiyonlar | açıklama |', '|---|---|---|---|');
  }
  const src = readFileSync(f, 'utf8');
  const cls = (src.match(/^class_name (\w+)/m) ?? [])[1];
  const fns = [...src.matchAll(/^(?:static )?func ([a-z]\w*)/gm)].map((m) => m[1]);
  const ex = [cls, ...fns].filter(Boolean);
  const exs = ex.length > 6 ? `${ex.slice(0, 6).join(', ')} +${ex.length - 6}` : ex.join(', ');
  const doc = src.split('\n').filter((l) => l.startsWith('## ')).map((l) => l.slice(3)).join(' ');
  out.push(`| ${f.slice(d.length + 1)} | ${src.split('\n').length} | ${exs || '–'} | ${clip((doc.split(/(?<=\.)\s/)[0] ?? '').replace(/\|/g, '/'), 110) || '–'} |`);
}
// Tools: shell / node / GDScript scripts with their first comment line.
dir = '';
for (const f of walk('tools', () => true)) {
  const d = f.slice(0, f.lastIndexOf('/'));
  if (d !== dir) {
    dir = d;
    out.push('', `## ${d}/`, '', '| dosya | satır | açıklama |', '|---|---|---|');
  }
  const src = readFileSync(f, 'utf8');
  const line = src.split('\n').find((l) => /^(#(?!!)|\/\/|## )/.test(l)) ?? '';
  out.push(`| ${f.slice(d.length + 1)} | ${src.split('\n').length} | ${clip(line.replace(/^(##?|\/\/)\s?/, '').replace(/\|/g, '/'), 110) || '–'} |`);
}
writeFileSync('docs/CODEMAP.md', out.join('\n') + '\n');
console.log(`docs/CODEMAP.md: ${out.length} satır`);
