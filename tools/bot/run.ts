/**
 * Balance baseline (5f, profiles 5g): run the play bot on several seeds with the
 * ideal and the human profile and write docs/balance/baseline-q1.md +
 * docs/balance/data/baseline-q1-<profile>-seed<N>.json.
 *   npx tsx tools/bot/run.ts [seeds=1,2,3,4,5] [maxMinutes=60]
 */
import { mkdirSync, writeFileSync } from 'node:fs';
import { CAMPS, MATERIALS_BY_ID } from '../../src/sim/data';
import { analytic, PlayBot, PROFILES, type BotResult, type ProfileName } from './bot';
import { parseSave } from '../../src/save/save';

const seeds = (process.argv[2] ?? '1,2,3,4,5').split(',').map(Number);
const maxMin = Number(process.argv[3] ?? 60);
const root = new URL('../../docs/balance/', import.meta.url);
mkdirSync(new URL('data/', root), { recursive: true });

const NAMES: ProfileName[] = ['ideal', 'human'];
const all: Record<ProfileName, BotResult[]> = { ideal: [], human: [] };
for (const prof of NAMES)
  for (const s of seeds) {
    const t0 = Date.now();
    const r = new PlayBot(s, prof).run(maxMin);
    all[prof].push(r);
    writeFileSync(new URL(`data/baseline-q1-${prof}-seed${s}.json`, root), JSON.stringify(r, null, 2) + '\n');
    console.log(`${prof} seed ${s}: ${r.result} ${r.totalMin ?? '-'} min, deaths ${r.deaths}, stuck ${r.stuckEpisodes} (${Date.now() - t0} ms)`);
  }

const f = (v: number | null, d = 2) => (v === null ? '—' : v.toFixed(d).replace('.', ','));
const name = (m: string) => MATERIALS_BY_ID.get(m)?.name ?? m;
const types = ['minion', 'rogue', 'mage', 'warrior'];
const med = (xs: (number | null)[]) => {
  const v = xs.filter((x): x is number => x !== null).sort((a, b) => a - b);
  return v.length ? v[Math.floor(v.length / 2)] : null;
};
const L: string[] = [];
L.push('# Denge taban ölçümü: başlangıç görev zinciri (5f, profiller 5g)', '');
L.push(`Headless bot (\`tools/bot/bot.ts\`, \`npx tsx tools/bot/run.ts\`), 30 Hz sabit adım, seed başına ${maxMin} sim dk sınırı. Yeni oyuncu: Sv 1, varsayılan uzuvlar, materyalsiz, dünya başlangıcı (0, 0), köy harap, kamplar pişmiş haliyle. Yalnız oyuncu komutları (MoveDir, Attack, UseSkill, Respawn) + diyalog ekranının gönderdiği eylemler; ışınlama / \`?mats\` / \`?loot\` yok. Düz hat yürüyüş (yol bulma yok), 3 sn ilerleme yoksa geri + yana kaçış (2/4/6 sn, sonra öbür yan). Değerler ölçüldü, hiçbiri değiştirilmedi.`, '');
L.push('Profiller (`tools/bot/profiles.json`):', '');
L.push('| Profil | Tepki gecikmesi | Hedef değiştirme gecikmesi | Skill kullanma olasılığı (fırsat başına; tutmazsa yeniden bakma) | Diyalog süresi | Teslim sonrası bekleme |', '|---|---|---|---|---|---|');
for (const p of NAMES) {
  const v = PROFILES[p];
  L.push(`| ${p} | ${v.reactionMs} ms | ${v.targetDelayMs} ms | %${Math.round(v.skillChance * 100)}${v.skillChance < 1 ? ` (${v.skillRetryMs / 1000} sn)` : ''} | ${v.dialogSec} sn | ${v.turnInWaitSec} sn |`);
}
L.push('', 'Tepki gecikmesi: her komut (hareket, saldırı, skill, yeniden doğma) kararın verildiği tick\'ten bu kadar sonra simülasyona gider. Diyalog sırasında dünya akmaya devam eder (oyundaki gibi).', '');

L.push('## İdeal vs human (yan yana, sim dakikası)', '');
L.push('| Seed | 1. görev teslim (ideal / human) | 2. görev materyal (ideal / human) | Toplam (ideal / human) | Ölüm | Sv sonda | Alınan hasar | Öldürme m/r/mg/w (ideal ‖ human) | Takılma olayı |');
L.push('|---|---|---|---|---|---|---|---|---|');
const pair = (s: number) => [all.ideal.find((r) => r.seed === s)!, all.human.find((r) => r.seed === s)!];
for (const s of seeds) {
  const [a, b] = pair(s);
  const done = (r: BotResult, v: number | null) => (r.result === 'done' ? f(v) : `bitmedi (${r.endPhase})`);
  L.push(`| ${s} | ${f(a.q1DoneMin)} / ${f(b.q1DoneMin)} | ${f(a.q2CollectMin)} / ${f(b.q2CollectMin)} | ${done(a, a.totalMin)} / ${done(b, b.totalMin)} | ${a.deaths} / ${b.deaths} | ${a.levelAtEnd} / ${b.levelAtEnd} | ${a.damageTaken} / ${b.damageTaken} | ${types.map((t) => a.kills[t] ?? 0).join('/')} ‖ ${types.map((t) => b.kills[t] ?? 0).join('/')} | ${a.stuckEpisodes} / ${b.stuckEpisodes} |`);
}
const m2 = (k: (r: BotResult) => number | null, d = 2) => `${f(med(all.ideal.map(k)), d)} / ${f(med(all.human.map(k)), d)}`;
L.push(`| **medyan** | ${m2((r) => r.q1DoneMin)} | ${m2((r) => r.q2CollectMin)} | ${m2((r) => r.totalMin)} | ${m2((r) => r.deaths, 0)} | ${m2((r) => r.levelAtEnd, 0)} | ${m2((r) => r.damageTaken, 0)} | | ${m2((r) => r.stuckEpisodes, 0)} |`);
const done = (p: ProfileName) => all[p].filter((r) => r.result === 'done').length;
const ratio = (med(all.human.map((r) => r.totalMin)) ?? 0) / (med(all.ideal.map((r) => r.totalMin)) ?? 1);
L.push('', `Bitiren: ideal ${done('ideal')}/${seeds.length}, human ${done('human')}/${seeds.length}. Human / ideal toplam süre medyan oranı ≈ ${f(ratio)}.`, '');

for (const p of NAMES) {
  L.push(`## ${p}: ayrıntı`, '');
  L.push('| Seed | Sonuç | 1. görev hazır (dk) | 1. görev teslim (dk) | 2. görev materyal toplama (dk) | Toplam (dk) | Ölüm | Sv (1. görev / son) | Alınan hasar | Öldürme (minion/rogue/mage/warrior) | Takılma (olay / kontrol) |');
  L.push('|---|---|---|---|---|---|---|---|---|---|---|');
  for (const r of all[p])
    L.push(`| ${r.seed} | ${r.result === 'done' ? 'bitti' : `bitmedi (${r.endPhase})`} | ${f(r.q1ReadyMin)} | ${f(r.q1DoneMin)} | ${f(r.q2CollectMin)} | ${f(r.totalMin)} | ${r.deaths} | ${r.levelAtQ1 ?? '—'} / ${r.levelAtEnd} | ${r.damageTaken} | ${types.map((t) => r.kills[t] ?? 0).join(' / ')} | ${r.stuckEpisodes} / ${r.stuckCount} |`);
  L.push('');
}

const results = [...all.ideal, ...all.human];
L.push('## Düşman türü başına düşen materyal / öldürme (iki profil, 10 koşu toplamı)', '');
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
  L.push(`- ${r.profile} seed ${r.seed}: ${r.stuckEpisodes} olay, ${r.stuckCount} kontrol. ${[...where].slice(0, 6).map(([k, n]) => `${k} ×${n}`).join('; ') || 'yok'}`);
}
L.push('', '5f ölçümünde (tezgâhlar ayrılmadan, oyuncu kayması yokken) her koşuda köy kuzeyinde (19,5, −10,4) 2 takılma olayı vardı.', '');
L.push('Ham veri: `docs/balance/data/baseline-q1-<profil>-seed<N>.json`.', '');
// 5h: what the human bot may know. nearest = no hint (before 5h nothing said where Taş / Demir drop),
// hint = the game's hint (dialog list + minimap target), v4 = hint profile from a migrated v4 save.
const V4 = parseSave(JSON.stringify({ version: 4, savedAt: '2026-12-08T20:00:00Z', golem: { level: 3, xp: 40, loadout: {}, inventory: [], materials: { wood: 3, bone: 5 }, pos: { x: 14.3, z: -17.96 } }, world: { villages: { start: 'ruined' } } }));
const knows: [string, BotResult[]][] = [
  ['human, ipucu yok (campChoice nearest = 5h öncesi oyuncu)', seeds.map((s) => new PlayBot(s, { ...PROFILES.human, campChoice: 'nearest' }).run(maxMin))],
  ['human, oyun ipucu (campChoice hint, 5h)', all.human],
  ['human, ipucu + v4 kayıttan (Sv 3, 3 Tahta, köy harap)', seeds.map((s) => new PlayBot(s, 'human', null, V4).run(maxMin))],
  ['ideal, loot tablosunu bilir (5f/5g botu)', all.ideal],
];
L.push('', '## 5h: oyuncunun bildiği — kamp seçimi (2. görev)', '');
L.push(`Kök neden ölçümü: 5h öncesi oyunda Taş / Demir Hurdası'nın nereden düştüğü yazmıyordu; 5f/5g botu kampı loot.json'dan seçiyordu (oyuncunun bilmediği bilgi). Seed başına ${maxMin} sim dk sınırı; "—" = süre içinde bitmedi.`, '');
L.push(`| Bot | ${seeds.map((s) => `seed ${s}`).join(' | ')} | Medyan toplam (dk) | Biten |`, `|---|${seeds.map(() => '---').join('|')}|---|---|`);
for (const [label, rs] of knows) L.push(`| ${label} | ${rs.map((r) => f(r.totalMin, 1)).join(' | ')} | ${f(med(rs.map((r) => r.totalMin)), 1)} | ${rs.filter((r) => r.result === 'done').length}/${rs.length} |`);
L.push('');
writeFileSync(new URL('baseline-q1.md', root), L.join('\n'));
console.log('wrote docs/balance/baseline-q1.md');
