// Policy bot check (2 seeds × ideal profile, CLAUDE.md): one line per seed, writes nothing.
//   npx tsx tools/bot/quick.ts [seeds=1,2] [maxMinutes=30] [profile=ideal] [gather=on|off]
import { PlayBot, PROFILES, type ProfileName } from './bot';

const seeds = (process.argv[2] ?? '1,2').split(',').map(Number);
const maxMin = Number(process.argv[3] ?? 30);
const prof = (process.argv[4] ?? 'ideal') as ProfileName;
const gather = (process.argv[5] ?? 'on') !== 'off';
const fmt = (m: Record<string, number>) => Object.entries(m).map(([k, v]) => `${k} ${v}`).join(', ') || '-';
for (const s of seeds) {
  const r = new PlayBot(s, { ...PROFILES[prof], gather }).run(maxMin);
  const q1 = r.q1ReadyMin !== null && r.q1StartMin !== null ? (r.q1ReadyMin - r.q1StartMin).toFixed(2) : '-';
  const min = (r.totalMin ?? r.finalTick / 30 / 60) || 1;
  console.log(`${prof} gather ${gather ? 'on' : 'off'} seed ${s}: ${r.result} ${r.totalMin ?? '-'} sim dk (son ${r.endPhase}), ölüm ${r.deaths}, takılma ${r.stuckEpisodes} · köy temiz ${r.clearMin ?? '-'} dk (Sv ${r.levelAtClear ?? '-'}) · Q1 al→hazır ${q1} dk · Q2 malzeme ${r.q2CollectMin ?? '-'} dk · toplama ${fmt(r.gathered)} · yerden ${fmt(r.collected)} · öldürme ${fmt(r.kills)} · altın ${r.gold} (${(r.gold / min).toFixed(1)}/dk)`);
}
