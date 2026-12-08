/**
 * Balance baseline (5f): run the play bot on several seeds and write
 * docs/balance/baseline-q1.md + docs/balance/data/<seed>.json.
 *   npx tsx tools/bot/run.ts [seeds=1,2,3,4,5] [maxMinutes=60]
 */
import { mkdirSync, writeFileSync } from 'node:fs';
import { CAMPS, MATERIALS_BY_ID } from '../../src/sim/data';
import { analytic, PlayBot, type BotResult } from './bot';

const seeds = (process.argv[2] ?? '1,2,3,4,5').split(',').map(Number);
const maxMin = Number(process.argv[3] ?? 60);
const root = new URL('../../docs/balance/', import.meta.url);
mkdirSync(new URL('data/', root), { recursive: true });

const results: BotResult[] = [];
for (const s of seeds) {
  const t0 = Date.now();
  const r = new PlayBot(s).run(maxMin);
  results.push(r);
  writeFileSync(new URL(`data/baseline-q1-seed${s}.json`, root), JSON.stringify(r, null, 2) + '\n');
  console.log(`seed ${s}: ${r.result} ${r.totalMin ?? '-'} min, deaths ${r.deaths}, stuck ${r.stuckEpisodes} (${Date.now() - t0} ms)`);
}

const f = (v: number | null, d = 2) => (v === null ? '—' : v.toFixed(d).replace('.', ','));
const name = (m: string) => MATERIALS_BY_ID.get(m)?.name ?? m;
const types = ['minion', 'rogue', 'mage', 'warrior'];
const L: string[] = [];
L.push('# Denge taban ölçümü: başlangıç görev zinciri (5f)', '');
L.push(`Headless bot (\`tools/bot/bot.ts\`, \`npx tsx tools/bot/run.ts\`), 30 Hz sabit adım, seed başına ${maxMin} sim dk sınırı. Yeni oyuncu: Sv 1, varsayılan uzuvlar, materyalsiz, dünya başlangıcı (0, 0), köy harap, kamplar pişmiş haliyle. Yalnız oyuncu komutları (MoveDir, Attack, UseSkill, Respawn) + diyalog ekranının gönderdiği eylemler; ışınlama / \`?mats\` / \`?loot\` yok. Düz hat yürüyüş (yol bulma yok), 3 sn ilerleme yoksa geri + yana kaçış (2/4/6 sn, sonra öbür yan). Bot her tick kusursuz tepki verir (gerçek oyuncudan hızlı); diyalog süresi 0 sayılır. Değerler ölçüldü, hiçbiri değiştirilmedi.`, '');
L.push('## Sonuçlar (5 seed)', '');
L.push('| Seed | Sonuç | 1. görev hazır (dk) | 1. görev teslim (dk) | 2. görev materyal toplama (dk) | Toplam (dk) | Ölüm | Sv (1. görev / son) | Alınan hasar | Öldürme (minion/rogue/mage/warrior) | Takılma (olay / kontrol) |');
L.push('|---|---|---|---|---|---|---|---|---|---|---|');
for (const r of results)
  L.push(`| ${r.seed} | ${r.result === 'done' ? 'bitti' : `bitmedi (${r.endPhase})`} | ${f(r.q1ReadyMin)} | ${f(r.q1DoneMin)} | ${f(r.q2CollectMin)} | ${f(r.totalMin)} | ${r.deaths} | ${r.levelAtQ1 ?? '—'} / ${r.levelAtEnd} | ${r.damageTaken} | ${types.map((t) => r.kills[t] ?? 0).join(' / ')} | ${r.stuckEpisodes} / ${r.stuckCount} |`);
const med = (xs: (number | null)[]) => {
  const v = xs.filter((x): x is number => x !== null).sort((a, b) => a - b);
  return v.length ? v[Math.floor(v.length / 2)] : null;
};
L.push(`| **medyan** | ${results.filter((r) => r.result === 'done').length}/${results.length} bitti | ${f(med(results.map((r) => r.q1ReadyMin)))} | ${f(med(results.map((r) => r.q1DoneMin)))} | ${f(med(results.map((r) => r.q2CollectMin)))} | ${f(med(results.map((r) => r.totalMin)))} | ${f(med(results.map((r) => r.deaths)), 0)} | | ${f(med(results.map((r) => r.damageTaken)), 0)} | | |`, '');

L.push('## Düşman türü başına düşen materyal / öldürme (5 seed toplamı)', '');
const mats = [...new Set(results.flatMap((r) => Object.values(r.dropsByEnemy).flatMap((m) => Object.keys(m))))].sort();
L.push(`| Tür | Öldürme | ${mats.map(name).join(' | ')} |`, `|---|---|${mats.map(() => '---').join('|')}|`);
const exp = analytic().perKill;
for (const t of types) {
  const k = results.reduce((a, r) => a + (r.kills[t] ?? 0), 0);
  const cell = (m: string) => {
    const n = results.reduce((a, r) => a + (r.dropsByEnemy[t]?.[m] ?? 0), 0);
    const e = exp[t]?.[m];
    return k ? `${f(n / k)}${e ? ` (bek. ${f(e)})` : ''}` : '—';
  };
  L.push(`| ${t} | ${k} | ${mats.map(cell).join(' | ')} |`);
}
L.push('', 'Hücre: öldürme başına düşen adet (parantezde loot.json beklentisi = şans × (min+max)/2). Düşen yığının hangi türe ait olduğu aynı tick\'te ölen en yakın gövdeden atanır.', '');

L.push('## Analitik: 10 Tahta + 8 Taş + 5 Demir Hurdası için beklenen öldürme', '');
const { need } = analytic();
L.push(`| Materyal | Gereken | ${types.join(' | ')} |`, `|---|---|${types.map(() => '---').join('|')}|`);
for (const [m, n] of Object.entries(need)) L.push(`| ${name(m)} | ${n} | ${types.map((t) => (exp[t]?.[m] ? f(n / exp[t][m], 1) : '—')).join(' | ')} |`);
const east = CAMPS.camps.find((c) => c.id === 'east')!;
const round: Record<string, number> = {};
for (const m of east.members) for (const [mat, v] of Object.entries(exp[m.enemy] ?? {})) round[mat] = (round[mat] ?? 0) + m.count * v;
const rounds = Math.max(...Object.entries(need).map(([m, n]) => n / (round[m] || 1e-9)));
L.push('', `Tek kaynak tablosu: o materyal için yalnız o türü öldürünce beklenen öldürme (gereken / öldürme başına beklenen). Taş yalnız warrior'dan düşer (0,90/öldürme) → **≈ 8,9 warrior**; demir warrior'dan 6,7 (mage'den 50); tahta minion'dan 22,2 (rogue'dan 33,3).`);
L.push(`Doğu Kampı turu (${east.members.map((m) => `${m.count} ${m.enemy}`).join(' + ')}): tur başına beklenen ${Object.entries(round).map(([m, v]) => `${name(m)} ${f(v)}`).join(', ')} → teslim için ≈ **${f(rounds, 1)} tur** (${f(rounds * east.members.reduce((a, m) => a + m.count, 0), 0)} öldürme; darboğaz taş). 1. görev ödülü (4 Tahta, 2 Taş) ve 1. görevde düşenlerle gereken azalır: kalan 6 taş ≈ 6,7 warrior.`, '');

L.push('## Takılmalar', '');
for (const r of results) {
  const where = new Map<string, number>();
  for (const s of r.stuck) {
    const k = `(${Math.round(s.x)}, ${Math.round(s.z)}) ${s.phase} → ${s.target}`;
    where.set(k, (where.get(k) ?? 0) + 1);
  }
  L.push(`- seed ${r.seed}: ${r.stuckEpisodes} olay, ${r.stuckCount} kontrol. ${[...where].slice(0, 6).map(([k, n]) => `${k} ×${n}`).join('; ') || 'yok'}`);
}
L.push('', 'Ham veri: `docs/balance/data/baseline-q1-seed<N>.json`.', '');
writeFileSync(new URL('baseline-q1.md', root), L.join('\n'));
console.log('wrote docs/balance/baseline-q1.md');
