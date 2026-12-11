// npm run codemap: writes docs/CODEMAP.md (src/ + tools/: file, lines, main exports,
// one-line description from the file's leading comment or the first doc comment).
import { readdirSync, readFileSync, statSync, writeFileSync } from 'node:fs';
import { join } from 'node:path';

const ROOTS = ['src', 'tools'];
const EXT = /\.(ts|mjs|js|cjs)$/;
const walk = (d) => readdirSync(d).sort().flatMap((n) => {
  const p = join(d, n);
  return statSync(p).isDirectory() ? walk(p) : EXT.test(n) ? [p] : [];
});
const clip = (s, n) => (s.length > n ? s.slice(0, n - 1).trimEnd() + '…' : s);

function describe(src) {
  const lines = src.split('\n');
  let i = 0;
  while (i < lines.length && (/^\s*$/.test(lines[i]) || /^(import|export \* from|'use strict')/.test(lines[i]))) i++;
  let text = '';
  const grab = (start) => {
    let t = '';
    if (/^\s*\/\*\*?/.test(lines[start])) {
      for (let j = start; j < lines.length; j++) {
        t += ' ' + lines[j].replace(/^\s*\/\*\*?|\*\/\s*$|^\s*\*/g, '').trim();
        if (lines[j].includes('*/')) break;
      }
    } else if (/^\s*\/\//.test(lines[start])) {
      for (let j = start; j < lines.length && /^\s*\/\//.test(lines[j]); j++) t += ' ' + lines[j].replace(/^\s*\/\/\s?/, '').trim();
    }
    return t.trim();
  };
  text = grab(0) || grab(i);
  if (!text) {
    const k = lines.findIndex((l) => /^export /.test(l));
    if (k > 0 && /\*\/\s*$/.test(lines[k - 1])) {
      let s = k - 1;
      while (s > 0 && !/\/\*\*/.test(lines[s])) s--;
      text = grab(s);
    }
  }
  const first = text.replace(/`/g, '').split(/(?<=\.)\s/)[0];
  return clip(first.replace(/\|/g, '/'), 110);
}

const out = [
  '# CODEMAP (otomatik)',
  '',
  '`npm run codemap` ile üretilir, elle düzenleme. Oryantasyon için önce bunu oku, sonra `grep -n` ve aralıkla oku.',
  'Sütunlar: dosya · satır · ana dışa aktarımlar (en çok 6) · dosya başı yorumundan tek satır.',
];
let dir = '';
for (const root of ROOTS) for (const f of walk(root)) {
  const d = f.slice(0, f.lastIndexOf('/'));
  if (d !== dir) {
    dir = d;
    out.push('', `## ${d}/`, '', '| dosya | satır | dışa aktarım | açıklama |', '|---|---|---|---|');
  }
  const src = readFileSync(f, 'utf8');
  const ex = [...src.matchAll(/^export (?:default )?(?:abstract )?(?:async )?(?:function\*?|class|const|let|interface|type|enum) (\w+)/gm)].map((m) => m[1]);
  const exs = ex.length > 6 ? `${ex.slice(0, 6).join(', ')} +${ex.length - 6}` : ex.join(', ');
  out.push(`| ${f.slice(d.length + 1)} | ${src.split('\n').length} | ${exs || '–'} | ${describe(src) || '–'} |`);
}
// Godot port (Aşama 22): godot/**/*.gd (addons excluded): class_name / static funcs + the first "##" doc line.
const gdWalk = (d) => readdirSync(d).sort().flatMap((n) => {
  const p = join(d, n);
  if (n === 'addons' || n === '.godot' || n === 'build') return [];
  return statSync(p).isDirectory() ? gdWalk(p) : n.endsWith('.gd') ? [p] : [];
});
out.push('', '# Godot (godot/, GDScript, statik tip)', '', 'Autoload: Data, Loc, Save, Sim (project.godot). sim/ saf mantık (RefCounted, Node yok), render/ görünüm, ui/ dokunmatik, tests/ GUT.');
dir = '';
for (const f of gdWalk('godot')) {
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
writeFileSync('docs/CODEMAP.md', out.join('\n') + '\n');
console.log(`docs/CODEMAP.md: ${out.length} satır`);
