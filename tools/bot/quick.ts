// Policy bot check (2 seeds × ideal profile, CLAUDE.md): one line per seed, writes nothing.
//   npx tsx tools/bot/quick.ts [seeds=1,2] [maxMinutes=30] [profile=ideal]
import { PlayBot, type ProfileName } from './bot';

const seeds = (process.argv[2] ?? '1,2').split(',').map(Number);
const maxMin = Number(process.argv[3] ?? 30);
const prof = (process.argv[4] ?? 'ideal') as ProfileName;
for (const s of seeds) {
  const r = new PlayBot(s, prof).run(maxMin);
  const q1 = r.q1ReadyMin !== null && r.q1StartMin !== null ? (r.q1ReadyMin - r.q1StartMin).toFixed(2) : '-';
  const min = (r.totalMin ?? r.finalTick / 30 / 60) || 1;
  console.log(`${prof} seed ${s}: ${r.result} ${r.totalMin ?? '-'} sim dk, ölüm ${r.deaths}, takılma ${r.stuckEpisodes} · köy temiz ${r.clearMin ?? '-'} dk (başlangıç Sv 1, temizlikte Sv ${r.levelAtClear ?? '-'}) · Q1 al→hazır ${q1} dk · altın ${r.gold} (${(r.gold / min).toFixed(1)}/dk)`);
}
