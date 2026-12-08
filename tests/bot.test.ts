// 5g: play bot profiles. Determinism (same seed + profile -> same run, post-chain
// mode too) and the human profile's parameters (values, validation, effect).
import { checkProfile, PlayBot, PROFILES, type BotProfile } from '../tools/bot/bot';

let bad = 0, n = 0;
const ok = (c: boolean, m: string) => {
  n++;
  console.log(`${c ? 'ok  ' : 'FAIL'} bot: ${m}`);
  if (!c) bad++;
};

// 1. human profile values (profiles.json) as specified, and both profiles valid
const h = PROFILES.human;
ok(h.reactionMs === 250 && h.dialogSec === 5 && h.turnInWaitSec === 3 && h.skillChance === 0.7, `human: tepki ${h.reactionMs} ms, diyalog ${h.dialogSec} sn, teslim beklemesi ${h.turnInWaitSec} sn, skill %${h.skillChance * 100}`);
ok(h.targetDelayMs > 0 && h.skillRetryMs > 0, `human: hedef gecikmesi ${h.targetDelayMs} ms, skill yeniden bakma ${h.skillRetryMs} ms`);
ok(checkProfile(PROFILES.ideal).length === 0 && checkProfile(h).length === 0, 'ideal ve human profilleri geçerli');
const ideal = PROFILES.ideal;
ok(ideal.reactionMs === 0 && ideal.skillChance === 1 && ideal.dialogSec === 0 && ideal.turnInWaitSec === 0 && ideal.targetDelayMs === 0, 'ideal: gecikmesiz, skill her fırsatta (5f taban davranışı)');

// 2. validation rejects bad values, and the bot refuses such a profile
const broken: BotProfile[] = [
  { ...h, skillChance: 1.5 },
  { ...h, reactionMs: -10 },
  { ...h, dialogSec: Number.NaN },
  { ...h, turnInWaitSec: 1e6 },
];
ok(broken.every((p) => checkProfile(p).length > 0), `geçersiz değerler yakalanır (${broken.map((p) => checkProfile(p)[0]).join('; ')})`);
let threw = false;
try {
  new PlayBot(1, { ...h, skillChance: -1 });
} catch {
  threw = true;
}
ok(threw, 'geçersiz profille bot kurulmaz');

// 3. determinism: same seed + profile -> identical result (chain), and post-chain mode
const strip = (r: object) => JSON.stringify(r);
const a1 = new PlayBot(4, 'human').run(2.5), a2 = new PlayBot(4, 'human').run(2.5);
ok(strip(a1) === strip(a2), `human seed 4, 2,5 dk ×2 aynı (tick ${a1.finalTick}, konum ${a1.finalPos.join(', ')})`);
const p1 = new PlayBot(2, 'human', { level: 10, maxMin: 8 }).run(8), p2 = new PlayBot(2, 'human', { level: 10, maxMin: 8 }).run(8);
ok(strip(p1) === strip(p2) && p1.post !== undefined, `zincir sonrası mod seed 2, 8 dk ×2 aynı (Sv ${p1.levelAtEnd}, üretim ${p1.post?.crafts.length})`);
const i1 = new PlayBot(4, 'ideal').run(2.5);
ok(strip(i1) !== strip(a1), 'aynı seed, farklı profil → farklı koşu');

// 4. effect: the human takes the quest after the dialog time (and its reaction delay) later than the ideal bot
const d = ((a1.q1StartMin ?? 0) - (i1.q1StartMin ?? 0)) * 60;
ok(a1.q1StartMin !== null && i1.q1StartMin !== null && d >= h.dialogSec - 0.05 && d < h.dialogSec + 3, `1. görevi human ${d.toFixed(2)} sn sonra alır (diyalog ${h.dialogSec} sn + tepki)`);

console.log(`bot: ${n - bad}/${n} checks`);
if (bad) process.exit(1);
console.log('bot: ok');
