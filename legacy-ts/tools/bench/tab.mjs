#!/usr/bin/env node
// Automatic benchmark matrix on the Galaxy Tab S10 FE (no taps needed from the user).
//
//   npm run bench:tab              full matrix (~35 min)
//   npm run bench:quick            policy check: Orta, DR off, 32 enemies, 1 run × 30 s (--sec / --pause override run and cool-down)
//   npm run bench:tab -- --quick   smoke test: 10 s runs, 5 s pauses, 2 configs
//   npm run bench:tab -- --only q=medium,dr=off,enemies=32,reps=3[,pickups=20] [--only ...] --tag before
//                                  just these configs; --tag names the files (<date>-<tag>-...)
//
// How it works: the Vite dev server runs here (proot on the tablet); Chrome on the
// same tablet opens http://localhost:5173/?auto=1&... through adb. The game starts the
// benchmark by itself (dev-only `?auto`, see Game.maybeAutoBench) after one adb tap has
// switched the page to fullscreen, and posts the JSON back to the dev server, which writes
// docs/perf/data/<id>.json. Between runs: 60 s pause (cool-down). Battery level / temperature
// and SoC / skin temperatures (dumpsys, read only) are recorded at the start and end of each run.
// Results: docs/perf/data/*.json + docs/perf/tab-s10-fe-<date>.md.
import { execFileSync, spawn } from 'node:child_process';
import { existsSync, mkdirSync, readFileSync, writeFileSync } from 'node:fs';
import { dirname, join } from 'node:path';
import { fileURLToPath } from 'node:url';

const ROOT = join(dirname(fileURLToPath(import.meta.url)), '..', '..');
const DATA = join(ROOT, 'docs', 'perf', 'data');
const QUICK = process.argv.includes('--quick');
const argv = process.argv.slice(2);
const TAG = argv.includes('--tag') ? argv[argv.lastIndexOf('--tag') + 1].replace(/[^\w-]/g, '_') : ''; // last --tag wins (bench:quick -- --tag X)
/** --only q=..,dr=..,enemies=..,reps=..,pickups=..,skills=1 (URL ?autoskill=1),village=1,camps=N,ruined=1|repair (Aşama 15: ?village=ruined / repair) (repeatable; camps: N synthetic camps, free pack off). */
const ONLY = argv
  .map((a, i) => (a === '--only' ? argv[i + 1] : null))
  .filter(Boolean)
  .map((spec) => {
    const o = Object.fromEntries(spec.split(',').map((kv) => kv.split('=')));
    return { q: o.q ?? 'medium', dr: o.dr ?? 'off', enemies: Number(o.enemies ?? 32), reps: Number(o.reps ?? 1), pickups: Number(o.pickups ?? 0), skills: Number(o.skills ?? 0), village: o.village === 'dense' ? 'dense' : Number(o.village ?? 0), camps: Number(o.camps ?? 0), ruined: o.ruined === 'repair' ? 'repair' : Number(o.ruined ?? 0) };
  });
const PORT = 5173;
const argNum = (k) => (argv.includes(k) ? Number(argv[argv.indexOf(k) + 1]) : NaN);
// --sec N / --pause N (verification policy, CLAUDE.md): run length and cool-down override.
const RUN_SEC = Number.isFinite(argNum('--sec')) ? argNum('--sec') : QUICK ? 10 : 60;
const PAUSE_SEC = Number.isFinite(argNum('--pause')) ? argNum('--pause') : QUICK ? 5 : 60;
const TAP = [1800, 1300]; // empty part of the main menu (golem preview): only triggers fullscreen
const today = new Date().toISOString().slice(0, 10) + (TAG ? `-${TAG}` : '');

/** The matrix, in order. */
const MATRIX = ONLY.length
  ? ONLY
  : QUICK
  ? [
      { q: 'low', dr: 'off', enemies: 32, reps: 1 },
      { q: 'high', dr: 'on', enemies: 32, reps: 1 },
    ]
  : [
      { q: 'low', dr: 'off', enemies: 32, reps: 3 },
      { q: 'medium', dr: 'off', enemies: 32, reps: 3 },
      { q: 'high', dr: 'off', enemies: 32, reps: 3 },
      { q: 'high', dr: 'on', enemies: 32, reps: 3 },
      { q: 'high', dr: 'off', enemies: 64, reps: 1 },
      { q: 'high', dr: 'off', enemies: 128, reps: 1 },
    ];

const sleep = (s) => new Promise((r) => setTimeout(r, s * 1000));
const log = (...a) => console.log(new Date().toISOString().slice(11, 19), ...a);
const adb = (...args) => execFileSync('adb', args, { encoding: 'utf8', timeout: 30000 });

function deviceReady() {
  const lines = adb('devices').split('\n').slice(1).filter((l) => /\tdevice$/.test(l));
  if (!lines.length) throw new Error('adb: no device. Run `adb connect <ip:port>` (new pairing port from the tablet) and retry.');
}

/** Battery + temperatures (read only). */
function readSensors() {
  const out = { at: new Date().toISOString() };
  try {
    const b = adb('shell', 'dumpsys', 'battery');
    const num = (k) => Number((b.match(new RegExp(`^\\s*${k}: (-?\\d+)`, 'm')) ?? [])[1]);
    out.batteryLevel = num('level');
    out.batteryTempC = num('temperature') / 10;
    out.charging = /AC powered: true|USB powered: true|Wireless powered: true/.test(b);
  } catch (e) {
    out.batteryError = String(e.message ?? e).slice(0, 120);
  }
  try {
    const t = adb('shell', 'dumpsys', 'thermalservice');
    out.thermalStatus = Number((t.match(/Thermal Status: (\d+)/) ?? [])[1]);
    const hal = t.split(/Current temperatures from HAL:/)[1] ?? t;
    const temp = (name) => {
      const m = hal.match(new RegExp(`mValue=([\\d.]+), mType=\\d+, mName=${name}\\b`));
      return m ? Number(m[1]) : null;
    };
    out.socTempC = temp('AP');
    out.skinTempC = temp('SKIN');
  } catch (e) {
    out.thermalError = String(e.message ?? e).slice(0, 120);
  }
  return out;
}

function stopServer(p) {
  if (!p) return;
  try {
    process.kill(-p.pid, 'SIGTERM');
  } catch {
    p.kill();
  }
}

async function serverUp() {
  try {
    const r = await fetch(`http://127.0.0.1:${PORT}/`);
    return r.ok;
  } catch {
    return false;
  }
}

async function ensureServer() {
  if (await serverUp()) return null;
  log('starting the Vite dev server');
  // Own process group: stopServer() kills npx and the vite child together.
  const p = spawn('npx', ['vite', '--port', String(PORT), '--host', '127.0.0.1', '--strictPort'], { cwd: ROOT, stdio: 'ignore', detached: true });
  for (let i = 0; i < 90; i++) {
    await sleep(1);
    if (await serverUp()) return p;
  }
  throw new Error('dev server did not start');
}

/** One benchmark run; resolves with the JSON or throws. */
async function runOne(cfg, rep) {
  const id = `${today}-${cfg.q}-dr${cfg.dr}-e${cfg.enemies}${cfg.pickups ? `-p${cfg.pickups}` : ''}${cfg.skills ? '-sk' : ''}${cfg.village === 'dense' ? '-dense' : cfg.village ? '-vil' : ''}${cfg.camps ? `-c${cfg.camps}` : ''}${cfg.ruined === 'repair' ? '-repair' : cfg.ruined ? '-ruin' : ''}-r${rep}`;
  const file = join(DATA, `${id}.json`);
  if (existsSync(file)) execFileSync('rm', ['-f', file]);
  const url = `http://localhost:${PORT}/?auto=1&id=${id}&q=${cfg.q}&dr=${cfg.dr}&reps=1&bench=${RUN_SEC}&enemies=${cfg.enemies}&fps30=0${cfg.pickups ? `&pickups=${cfg.pickups}` : ''}${cfg.skills ? '&autoskill=1' : ''}${cfg.village === 'dense' ? '&invillage=dense' : cfg.village ? '&invillage=1' : ''}${cfg.camps ? `&camps=${cfg.camps}` : ''}${cfg.ruined === 'repair' ? '&village=repair' : cfg.ruined ? '&village=ruined' : ''}`;
  const before = readSensors();
  adb('shell', 'input', 'keyevent', 'KEYCODE_WAKEUP');
  // The same app id makes Chrome reuse one tab instead of opening a new one per run.
  adb('shell', `am start -a android.intent.action.VIEW -d '${url}' -e com.android.browser.application_id golem-bench com.android.chrome`);
  await sleep(10);
  adb('shell', 'input', 'tap', String(TAP[0]), String(TAP[1])); // user gesture -> fullscreen
  const deadline = Date.now() + (RUN_SEC + 150) * 1000;
  while (Date.now() < deadline) {
    await sleep(3);
    if (existsSync(file)) break;
  }
  if (!existsSync(file)) throw new Error(`no result within ${RUN_SEC + 150} s`);
  const after = readSensors();
  const json = JSON.parse(readFileSync(file, 'utf8'));
  json.sensors = { start: before, end: after };
  writeFileSync(file, JSON.stringify(json, null, 2));
  return { id, json };
}

const median = (xs) => {
  const s = xs.filter((x) => Number.isFinite(x)).sort((a, b) => a - b);
  if (!s.length) return NaN;
  const m = s.length >> 1;
  return s.length % 2 ? s[m] : (s[m - 1] + s[m]) / 2;
};
const fmt = (n, d = 1) => (Number.isFinite(n) ? n.toFixed(d).replace('.', ',') : '–');
const QN = { low: 'Düşük', medium: 'Orta', high: 'Yüksek' };

function summarize(results, failures, startedAt) {
  const rows = [];
  for (const cfg of MATRIX) {
    const runs = results.filter((r) => r.cfg === cfg).map((r) => r.json.runs[0]);
    const series = results.filter((r) => r.cfg === cfg).map((r) => r.json);
    if (!runs.length) continue;
    const m = (f) => median(runs.map(f));
    const t0 = series.map((s) => s.sensors?.start?.socTempC).filter(Number.isFinite);
    const t1 = series.map((s) => s.sensors?.end?.socTempC).filter(Number.isFinite);
    const b0 = series.map((s) => s.sensors?.start?.batteryTempC).filter(Number.isFinite);
    const b1 = series.map((s) => s.sensors?.end?.batteryTempC).filter(Number.isFinite);
    rows.push({
      cfg,
      n: runs.length,
      fps: m((r) => r.fps.avg),
      low1: m((r) => r.fps.low1),
      hitches: m((r) => r.hitches),
      maxMs: m((r) => r.frameMs.max),
      tris: m((r) => r.avgTriangles),
      draws: m((r) => r.avgDrawCalls),
      view: runs.every((r) => r.enemiesInView) ? m((r) => r.enemiesInView.avg) : NaN,
      viewMax: runs.every((r) => r.enemiesInView) ? Math.max(...runs.map((r) => r.enemiesInView.max)) : NaN,
      act: runs.every((r) => r.activeEnemies) ? m((r) => r.activeEnemies.avg) : NaN,
      actMax: runs.every((r) => r.activeEnemies) ? Math.max(...runs.map((r) => r.activeEnemies.max)) : NaN,
      scale: m((r) => r.avgResolutionScale),
      resizes: m((r) => r.resizeSummary.count),
      resizeMs: m((r) => r.resizeSummary.totalMs),
      spikes: m((r) => r.spikeSummary.count),
      spikeMs: runs[0].thresholds.spikeMs,
      fullscreen: runs.every((r) => r.viewport.fullscreen),
      gc: runs[0].thresholds.gcDetection,
      soc: t0.length ? `${fmt(Math.min(...t0))}→${fmt(Math.max(...t1))}` : '–',
      batt: b0.length ? `${fmt(Math.min(...b0))}→${fmt(Math.max(...b1))}` : '–',
      perRun: runs.map((r) => `${fmt(r.fps.avg)} / ${fmt(r.fps.low1)} / ${r.hitches}`).join(' · '),
    });
  }
  const s0 = results[0]?.json;
  const lines = [
    `# Tab S10 FE benchmark matrisi (${today})`,
    '',
    `Otomatik: \`npm run bench:tab\` (adb + Chrome, Vite dev sunucusu, kullanıcı müdahalesi yok). Başlangıç ${startedAt}, bitiş ${new Date().toISOString()}.`,
    `Build: ${s0?.config.build ?? '?'} · ortam: ${s0?.config.environment ?? '?'} · 30 FPS sınırı kapalı · koşu ${RUN_SEC} sn · koşular arası ${PAUSE_SEC} sn bekleme.`,
    `Cihaz: ${s0?.device.gpu ?? '?'} · ekran ${s0?.device.screen.width}×${s0?.device.screen.height} css · dpr ${s0?.device.devicePixelRatio}.`,
    `Değerler: tekrarlı konfigürasyonlarda koşuların medyanı. Hitch: kare > ${s0?.runs[0]?.thresholds.hitchMs} ms. Spike: kare > ${s0?.runs[0]?.thresholds.spikeMs} ms (1,5 × kare aralığı). GC tespiti: ${s0?.runs[0]?.thresholds.gcDetection}.`,
    '',
    '| Kalite | DR | Düşman | Pickup | Koşu | Ort FPS | %1 low | Hitch | En uzun kare (ms) | Üçgen (k) | Draw call | Kadrajda düşman (ort / en çok) | Aktif yaratık (ort / en çok) | Çöz. ölçeği | Resize | Resize ms | Spike | Tam ekran | SoC °C (baş→son) | Pil °C |',
    '|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|',
    ...rows.map(
      (r) =>
        `| ${QN[r.cfg.q]} | ${r.cfg.dr === 'on' ? 'açık' : 'kapalı'} | ${r.cfg.enemies} | ${r.cfg.pickups ?? 0} | ${r.n} | ${fmt(r.fps)} | ${fmt(r.low1)} | ${fmt(r.hitches, 0)} | ${fmt(r.maxMs)} | ${fmt(r.tris / 1000, 0)} | ${fmt(r.draws, 0)} | ${Number.isFinite(r.view) ? `${fmt(r.view)} / ${r.viewMax}` : '–'} | ${Number.isFinite(r.act) ? `${fmt(r.act)} / ${r.actMax}` : '–'} | ${fmt(r.scale, 2)} | ${fmt(r.resizes, 0)} | ${fmt(r.resizeMs)} | ${fmt(r.spikes, 0)} | ${r.fullscreen ? 'evet' : 'HAYIR'} | ${r.soc} | ${r.batt} |`,
    ),
    '',
    'Koşu başına (ort FPS / %1 low / hitch):',
    '',
    ...rows.map((r) => `- ${QN[r.cfg.q]}, DR ${r.cfg.dr === 'on' ? 'açık' : 'kapalı'}, ${r.cfg.enemies} düşman${r.cfg.pickups ? `, ${r.cfg.pickups} pickup` : ''}${r.cfg.skills ? ', tüm skill\'ler' : ''}${r.cfg.village === 'dense' ? ', köy içi yoğun' : r.cfg.village ? ', köy içi' : ''}${r.cfg.camps ? `, ${r.cfg.camps} sentetik kamp (serbest sürü yok)` : ''}${r.cfg.ruined === 'repair' ? ', köy onarımı (3 aşama)' : r.cfg.ruined ? ', köy harap (yangın + yağmacı + köylü)' : ''}: ${r.perRun}`),
    '',
    failures.length ? '## Koşmayan / hata veren' : '## Koşmayan / hata veren: yok',
    ...failures.map((f) => `- ${QN[f.cfg.q]}, DR ${f.cfg.dr}, ${f.cfg.enemies} düşman, tekrar ${f.rep}: ${f.error}`),
    '',
    `Ham veri: \`docs/perf/data/${today}-*.json\` (her koşu bir dosya; \`sensors\` = başta/sonda pil ve sıcaklık).`,
  ];
  const md = join(ROOT, 'docs', 'perf', `tab-s10-fe-${today}${QUICK ? '-quick' : ''}.md`);
  writeFileSync(md, lines.join('\n') + '\n');
  return { md, rows };
}

async function main() {
  deviceReady();
  mkdirSync(DATA, { recursive: true });
  const server = await ensureServer();
  const startedAt = new Date().toISOString();
  const results = [];
  const failures = [];
  const total = MATRIX.reduce((n, c) => n + c.reps, 0);
  let k = 0;
  for (const cfg of MATRIX) {
    for (let rep = 1; rep <= cfg.reps; rep++) {
      k++;
      if (k > 1) {
        log(`pause ${PAUSE_SEC} s`);
        await sleep(PAUSE_SEC);
      }
      log(`run ${k}/${total}: ${cfg.q} dr=${cfg.dr} enemies=${cfg.enemies} rep ${rep}`);
      try {
        deviceReady();
        const r = await runOne(cfg, rep);
        const run = r.json.runs[0];
        log(`  -> ${run.fps.avg} fps, 1% ${run.fps.low1}, hitches ${run.hitches}, max ${run.frameMs.max} ms, fullscreen ${run.viewport.fullscreen}`);
        results.push({ cfg, rep, ...r });
      } catch (e) {
        log(`  FAILED: ${e.message}`);
        failures.push({ cfg, rep, error: String(e.message ?? e) });
      }
    }
  }
  const { md } = summarize(results, failures, startedAt);
  log(`summary: ${md}`);
  log(`done: ${results.length}/${total} runs, ${failures.length} failed`);
  stopServer(server);
  process.exit(failures.length ? 1 : 0);
}

main().catch((e) => {
  console.error(e.message ?? e);
  process.exit(2);
});
