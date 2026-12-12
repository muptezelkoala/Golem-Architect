/**
 * Progress after the starting chain (5g): the play bot finishes the chain, then
 * farms camps and crafts upgrades (rule in bot.ts) until level 10 or 30 sim
 * minutes. Writes docs/balance/baseline-q10.md + data/baseline-q10-<profile>-seed<N>.json.
 *   npx tsx tools/bot/run-q10.ts [seeds=1,2,3,4,5] [level=10] [maxMin=30]
 */
import { mkdirSync, writeFileSync } from 'node:fs';
import { LIMBS_BY_ID, MATERIALS_BY_ID } from '../../src/sim/data';
import { PlayBot, type BotResult, type ProfileName } from './bot';

const seeds = (process.argv[2] ?? '1,2,3,4,5').split(',').map(Number);
const level = Number(process.argv[3] ?? 10);
const maxMin = Number(process.argv[4] ?? 30);
const root = new URL('../../docs/balance/', import.meta.url);
mkdirSync(new URL('data/', root), { recursive: true });

const NAMES: ProfileName[] = ['ideal', 'human'];
const all: Record<ProfileName, BotResult[]> = { ideal: [], human: [] };
for (const prof of NAMES)
  for (const s of seeds) {
    const t0 = Date.now();
    const r = new PlayBot(s, prof, { level, maxMin }).run(maxMin);
    all[prof].push(r);
    writeFileSync(new URL(`data/baseline-q10-${prof}-seed${s}.json`, root), JSON.stringify(r, null, 2) + '\n');
    console.log(`${prof} seed ${s}: Sv ${r.levelAtEnd} (${r.post!.endReason}) at ${(r.finalTick / 1800).toFixed(2)} min, crafts ${r.post!.crafts.length}, deaths ${r.deaths} (${Date.now() - t0} ms)`);
  }

const f = (v: number | null | undefined, d = 2) => (v === null || v === undefined ? '—' : v.toFixed(d).replace('.', ','));
const name = (m: string) => MATERIALS_BY_ID.get(m)?.name ?? m;
const med = (xs: (number | null | undefined)[]) => {
  const v = xs.filter((x): x is number => typeof x === 'number').sort((a, b) => a - b);
  return v.length ? v[Math.floor(v.length / 2)] : null;
};
const L: string[] = [];
L.push('# Zincir sonrası ilerleme: Sv 10\'a kadar (5g)', '');
L.push(`Aynı bot (\`tools/bot/bot.ts\`, \`npx tsx tools/bot/run-q10.ts\`): başlangıç zincirini bitirir, sonra kamplarda farm yapar ve atölyede uzuv üretip takar; Sv ${level}'a ya da toplam ${maxMin} sim dakikaya kadar. Profiller ve kurallar \`baseline-q1.md\` ile aynı; değerler değiştirilmedi.`, '');
L.push('**Üretim kuralı:** yükseltme = takılı olandan daha yüksek nadirlikte uzuv (hiçbir slot boş değil: varsayılan uzuvlar sıradan). Eldeki materyal herhangi bir yükseltmeye yetince bot atölyeye yürür, yetenlerin en yüksek nadirliklisini üretir (eşitlikte recipes.json sırası) ve golem ekranındaki gibi takar (eski uzuv envantere döner). Statlar yeni koşudaki gibi yeniden hesaplanır, can oranı korunur. Uzuvların seviye değeri (Sv 3/6/10) oyunda kilit değil, bot da uygulamaz.', '');
L.push('**Farm kuralı:** bir sonraki yükseltmelerden eksiği en az olanı hedef alır; o eksik materyallerin beklenen verimi / mesafe en yüksek kampa gider (boş kamp ×0,35). Yolda 9 u içindeki düşmanla savaşır, 14 u içindeki ganimeti toplar.', '');

for (const p of NAMES) {
  const rs = all[p];
  L.push(`## ${p}: seviye başına süre (Sv'ye ulaşılan sim dakikası)`, '');
  const lv = [2, 3, 4, 5, 6, 7, 8, 9, 10].filter((l) => l <= level);
  L.push(`| Seed | ${lv.map((l) => `Sv ${l}`).join(' | ')} | Bitiş | Ölüm (zincir sonrası) | Alınan hasar (zincir sonrası) | Üretilen uzuv |`, `|---|${lv.map(() => '---').join('|')}|---|---|---|---|`);
  for (const r of rs) {
    const po = r.post!;
    L.push(`| ${r.seed} | ${lv.map((l) => f(po.levelAt[l])).join(' | ')} | ${po.endReason === 'level' ? `Sv ${level}` : `${maxMin} dk (Sv ${r.levelAtEnd})`} | ${r.deaths} (${po.deathsAfterChain}) | ${r.damageTaken} (${po.damageAfterChain}) | ${po.crafts.length} |`);
  }
  L.push(`| **medyan** | ${lv.map((l) => f(med(rs.map((r) => r.post!.levelAt[l])))).join(' | ')} | | ${f(med(rs.map((r) => r.deaths)), 0)} | ${f(med(rs.map((r) => r.damageTaken)), 0)} | ${f(med(rs.map((r) => r.post!.crafts.length)), 0)} |`, '');
  const gaps = lv.map((l) => med(rs.map((r) => (r.post!.levelAt[l] !== undefined && r.post!.levelAt[l - 1] !== undefined ? r.post!.levelAt[l] - r.post!.levelAt[l - 1] : null))));
  L.push(`Seviye arası medyan süre (dk): ${lv.map((l, i) => `${l - 1}→${l} ${f(gaps[i])}`).join(', ')}. Zincir bitişi medyan ${f(med(rs.map((r) => r.totalMin)))} dk.`, '');

  L.push(`### ${p}: üretilen uzuvlar (sim dk, Sv)`, '');
  for (const r of rs) L.push(`- seed ${r.seed}: ${r.post!.crafts.map((c) => `${LIMBS_BY_ID.get(c.limb)?.name ?? c.limb} (${c.rarity}) ${f(c.min)} dk Sv ${c.level}`).join('; ') || 'yok'}`);
  L.push('');

  L.push(`### ${p}: materyal birikimi (taşınan, 5 dakikada bir, seed medyanı)`, '');
  const mats = [...new Set(rs.flatMap((r) => r.post!.matsByMin.flatMap((m) => Object.keys(m.mats))))].sort();
  const mins = [0, 5, 10, 15, 20, 25, 30].filter((m) => m <= maxMin);
  L.push(`| Dk | ${mats.map(name).join(' | ')} |`, `|---|${mats.map(() => '---').join('|')}|`);
  for (const m of mins) {
    const row = mats.map((mat) => f(med(rs.map((r) => r.post!.matsByMin.find((x) => x.min === m)?.mats[mat] ?? (r.post!.matsByMin.some((x) => x.min === m) ? 0 : null))), 0));
    L.push(`| ${m} | ${row.join(' | ')} |`);
  }
  L.push('', 'Taşınan miktar = toplanan − üretimde harcanan − teslim edilen (yığın sınırı: materials.json). Koşu Sv 10\'da biterse sonraki satırlar boş.', '');

  L.push(`### ${p}: nerede ne kadar kaldı (sim dk)`, '');
  const places = [...new Set(rs.flatMap((r) => Object.keys(r.post!.stay)))].sort();
  L.push(`| Seed | ${places.join(' | ')} |`, `|---|${places.map(() => '---').join('|')}|`);
  for (const r of rs) L.push(`| ${r.seed} | ${places.map((pl) => f(r.post!.stay[pl] ?? 0)).join(' | ')} |`);
  L.push('', 'Kamp: kamp merkezine ≤ 12 u; köy: güvenli bölge içi; yol: ikisi de değil. Tüm koşu (zincir dahil).', '');
}
// Extension: the same runs with a 150 min cap, to see when (if) level 10 comes.
const EXT = 150;
L.push(`## Uzatma: aynı koşular ${EXT} sim dk sınırıyla (Sv 8–10 ne zaman)`, '');
L.push('| Profil | Seed | Sv 7 | Sv 8 | Sv 9 | Sv 10 | Üretilen uzuv (son üretim dk) | Ölüm |', '|---|---|---|---|---|---|---|---|');
for (const p of NAMES)
  for (const s of seeds) {
    const r = new PlayBot(s, p, { level, maxMin: EXT }).run(EXT);
    const po = r.post!;
    L.push(`| ${p} | ${s} | ${f(po.levelAt[7])} | ${f(po.levelAt[8])} | ${f(po.levelAt[9])} | ${po.levelAt[10] !== undefined ? f(po.levelAt[10]) : `${EXT} dk'da yok`} | ${po.crafts.length} (${f(po.crafts.at(-1)?.min)}) | ${r.deaths} |`);
  }
L.push('', '18 üretim = 6 slotun nadir + destansı + efsanevi uzvunun hepsi.', '');
L.push('**Bulgu (değer değiştirilmedi):** Sv 7\'den sonra ilerleme duruyor. Başlangıç bölgesindeki düşmanlar Sv 1–3 (minion 1, rogue/mage 2, warrior 3); levels.json levelDiff (grace 2, below 0,25, minShare 0,1) ile Sv 7 golem minion\'dan 1 XP (10 × 0,1), warrior\'dan 15 XP (30 × 0,5) alıyor, Sv 7→8 için 900 XP gerekiyor (≈ 60 warrior). Bu bölgede Sv 10 pratikte ulaşılamaz; daha yüksek seviyeli düşman/bölge yok. Uzuv tarifleri ise ~95 dk\'da tükeniyor (malzeme darboğazı değil, XP darboğazı).', '');
L.push('Ham veri: `docs/balance/data/baseline-q10-<profil>-seed<N>.json` (levelAt, crafts, matsByMin, stay; 30 dk koşuları).', '');
writeFileSync(new URL('baseline-q10.md', root), L.join('\n'));
console.log('wrote docs/balance/baseline-q10.md');
