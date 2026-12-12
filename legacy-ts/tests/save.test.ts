// Basic save (3d): versioned format, validation / fallbacks, round trip into a new golem, village entry.
import { DEFAULT_LOADOUT, LIMBS, MAX_LEVEL, SLOTS, WORLD } from '../src/sim/data';
import { World } from '../src/sim/World';
import { makeSave, parseSave, SAVE_VERSION, villageEdge, type SaveStorage } from '../src/save/save';
import { AUTO, latestSlot, readSlot, slotKey, writeSlot } from '../src/save/slots';

let bad = 0;
const ok = (c: boolean, m: string) => {
  console.log(`${c ? 'ok  ' : 'FAIL'} save: ${m}`);
  if (!c) bad++;
};

const mem = (): SaveStorage & { data: Map<string, string> } => {
  const data = new Map<string, string>();
  return { data, read: (k) => data.get(k) ?? null, write: (k, v) => void data.set(k, v), remove: (k) => void data.delete(k) };
};

// a non-default loadout: the first non-common limb of each slot when there is one
const loadout = { ...DEFAULT_LOADOUT };
for (const s of SLOTS) loadout[s] = (LIMBS.find((l) => l.slot === s && l.id !== DEFAULT_LOADOUT[s]) ?? LIMBS.find((l) => l.slot === s))!.id;

// 1. round trip through storage
{
  const st = mem();
  const s = makeSave({ level: 4, xp: 57, loadout, x: 12.3456, z: -8.9 }, { start: 'clean' }, new Date('2026-12-08T12:00:00Z'));
  writeSlot(AUTO, s, st);
  const raw = st.data.get(slotKey(AUTO))!;
  const back = readSlot(AUTO, st)!;
  ok(JSON.parse(raw).version === SAVE_VERSION && back.version === SAVE_VERSION, `versioned (v${SAVE_VERSION})`);
  ok(back.golem.level === 4 && back.golem.xp === 57 && back.golem.pos.x === 12.35 && back.golem.pos.z === -8.9, 'position, level, XP kept');
  ok(SLOTS.every((sl) => back.golem.loadout[sl] === loadout[sl]), 'equipped limbs kept');
  ok(back.savedAt === '2026-12-08T12:00:00.000Z', 'save time kept');
  ok(JSON.stringify(parseSave(raw)) === JSON.stringify(back) && JSON.stringify(makeSave({ ...back.golem, ...back.golem.pos }, back.world.villages, new Date(back.savedAt))) === raw, 'plain JSON, stable');
}

// 2. damaged / foreign data
{
  ok(parseSave(null) === null && parseSave('') === null && parseSave('{oops') === null && parseSave('42') === null, 'garbage -> no save');
  ok(parseSave(JSON.stringify({ version: SAVE_VERSION + 1, golem: {} })) === null, 'save from a newer version is not guessed at');
  ok(parseSave(JSON.stringify({ version: 1 })) === null, 'no golem -> no save');
  const s = parseSave(JSON.stringify({ version: 1, golem: { level: 999, xp: -5, loadout: { head: 'nope', chest: DEFAULT_LOADOUT.head }, pos: { x: 'a' } } }))!;
  ok(s.golem.level === MAX_LEVEL && s.golem.xp === 0, 'level clamped, negative XP -> 0');
  ok(SLOTS.every((sl) => s.golem.loadout[sl] === DEFAULT_LOADOUT[sl]), 'unknown or wrong-slot limbs -> default limb');
  ok(Number.isNaN(s.golem.pos.x) && Number.isNaN(s.golem.pos.z), 'bad position marked (game falls back to the spawn)');
}

// 3. loading gives the same golem (stats from level + limbs)
{
  const w = new World(1);
  const a = w.spawnPlayer(loadout, 0, 0, 0, { level: 6, xp: 100 });
  const s = parseSave(JSON.stringify(makeSave({ level: a.level, xp: a.xp!, loadout, x: a.pos.x, z: a.pos.z })))!;
  const b = new World(1).spawnPlayer(s.golem.loadout, s.golem.pos.x, s.golem.pos.z, 0, s.golem);
  ok(a.maxHp === b.maxHp && a.attack.damage === b.attack.damage && a.armor === b.armor && a.moveSpeed === b.moveSpeed && b.level === 6 && b.xp === 100, 'loaded golem = saved golem');
}

// 4. village entry (hysteresis)
{
  const v = WORLD.village;
  let inside = villageEdge(false, v.x + v.r + 5, v.z, v);
  ok(!inside, 'outside the village');
  inside = villageEdge(inside, v.x + v.r - 0.5, v.z, v);
  ok(inside, 'entering triggers');
  inside = villageEdge(inside, v.x + v.r + v.exitMargin * 0.5, v.z, v);
  ok(inside, 'walking along the edge does not re-trigger (exit margin)');
  inside = villageEdge(inside, v.x + v.r + v.exitMargin + 1, v.z, v);
  ok(!inside, 'outside again beyond the margin');
  ok(villageEdge(false, WORLD.respawn.x, WORLD.respawn.z, v), 'respawn point is in the village (death -> autosave there)');
  ok(!villageEdge(false, WORLD.spawn.x, WORLD.spawn.z, v), 'world spawn is outside the village');
}

if (bad) process.exit(1);
console.log('save: ok');
