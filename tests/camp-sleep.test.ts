// Simulation sleep (3b): far camps sleep (members leave World.entities, state kept), wake near the golem,
// respawn timers run on the clock while asleep, no jumps / events at the transitions, snapshot + determinism.
import { CAMPS, DEFAULT_LOADOUT } from '../src/sim/data';
import { CAMP_IDLE, CAMP_RETURN } from '../src/sim/entity';
import { Simulation } from '../src/sim/Simulation';
import { World } from '../src/sim/World';

let bad = 0;
const ok = (c: boolean, m: string) => {
  console.log(`${c ? 'ok  ' : 'FAIL'} camp-sleep: ${m}`);
  if (!c) bad++;
};

const def = { ...CAMPS.camps[0], members: [{ enemy: 'minion', count: 4 }, { enemy: 'rogue', count: 1 }] };
const mk = (sleepOn = true, golemAt = 200) => {
  const world = new World(9);
  world.halfSize = 400;
  world.walkHalf = 400;
  world.campSleep = sleepOn;
  world.spawnCamps([def]);
  const p = world.spawnPlayer(DEFAULT_LOADOUT, def.x + golemAt, def.z);
  p.hp = p.maxHp = 1e9;
  const sim = new Simulation(world);
  const enemies = () => [...world.entities.values()].filter((e) => e.kind === 'enemy');
  const run = (secs: number, each?: () => void) => {
    for (let i = 0; i < Math.round(secs * 30); i++) {
      each?.();
      sim.step();
    }
  };
  return { world, p, sim, enemies, run, camp: world.camps[0] };
};
const at = (p: { pos: { x: number; z: number } }, d: number) => {
  p.pos.x = def.x + d;
  p.pos.z = def.z;
};

// 1. A far golem: the calm camp falls asleep at once; members leave the world, state is kept.
{
  const t = mk();
  const before = t.enemies().map((e) => JSON.stringify(e));
  t.run(0.2);
  ok(t.camp.sleptAt >= 0 && t.enemies().length === 0 && t.camp.asleep.length === 5, `sleeps (members in storage: ${t.camp.asleep.length}, in world: ${t.enemies().length})`);
  ok(t.world.entities.size === 1, 'only the golem is simulated');
  t.run(10);
  ok(t.camp.asleep.map((e) => JSON.stringify(e)).join() === before.join(), 'sleeping members untouched (state byte-identical)');
}

// 2. Wake distance, hysteresis, same state back, no events at the transitions
{
  const t = mk();
  t.run(0.2);
  const pose = (e: { id: number; pos: { x: number; z: number }; facing: number; hp: number; camp?: { mode: number } }) => `${e.id}:${e.pos.x},${e.pos.z},${e.facing},${e.hp},${e.camp!.mode}`;
  const stored = t.camp.asleep.map(pose);
  at(t.p, t.camp.wake + 1);
  t.run(1);
  ok(t.camp.sleptAt >= 0, `still asleep at wake+1 (${t.camp.wake + 1} u)`);
  at(t.p, t.camp.wake - 1);
  let evs = 0;
  t.run(0.1, () => (evs += t.world.events.length));
  ok(t.camp.sleptAt < 0 && t.enemies().length === 5, `awake at wake-1 (${t.camp.wake - 1} u)`);
  ok(t.enemies().map(pose).join() === stored.join(), 'members come back where they were, same facing / health / mode (no jump)');
  ok(evs === 0, `no events at wake-up (${evs})`);
  at(t.p, (t.camp.wake + t.camp.sleep) / 2);
  t.run(1);
  ok(t.camp.sleptAt < 0, 'hysteresis: between wake and sleep distance an awake camp stays awake');
  at(t.p, t.camp.sleep + 1);
  let evs2 = 0;
  t.run(0.2, () => (evs2 += t.world.events.length));
  ok(t.camp.sleptAt >= 0 && evs2 === 0, `falls asleep beyond ${t.camp.sleep} u without events`);
}

// 3. Never sleeps mid-action: a member walking home / hurt keeps the camp awake until everyone is calm at home
{
  const t = mk(true, 10);
  t.run(0.3);
  const m = t.enemies()[0];
  m.pos.x += 8; // knocked far from home
  m.camp!.mode = CAMP_RETURN;
  m.hp = 3;
  at(t.p, 200);
  t.run(0.5);
  ok(t.camp.sleptAt < 0, 'awake while a member is still walking home');
  t.run(12);
  ok(t.camp.sleptAt >= 0 && t.camp.asleep.some((e) => e.id === m.id && e.hp === e.maxHp && e.camp!.mode === CAMP_IDLE), 'sleeps once it is home, healed and calm');
}

// 4. Respawn timers run on the clock: sleeping world == always-awake control
{
  const respawn = def.respawn ?? CAMPS.defaults.respawn;
  const prep = (sleepOn: boolean) => {
    const t = mk(sleepOn, 6);
    t.run(0.2);
    const v = t.enemies()[0];
    v.hp = 0;
    v.deadTicks = 1;
    t.run(2.5); // corpse removed, slot timer running
    at(t.p, 200);
    return t;
  };
  const a = prep(true), b = prep(false);
  a.run(respawn * 0.5);
  b.run(respawn * 0.5);
  ok(a.camp.sleptAt >= 0, 'camp with a pending respawn sleeps');
  at(a.p, a.camp.wake - 1);
  a.run(1 / 30);
  b.run(1 / 30);
  const ta = a.camp.slots.find((s) => s.entityId === 0)!.timer, tb = b.camp.slots.find((s) => s.entityId === 0)!.timer;
  ok(ta === tb && ta > 0, `timer after waking = awake control (${ta} vs ${tb} ticks left of ${a.camp.respawnTicks})`);
  // sleep through the whole time
  const c = prep(true);
  c.run(respawn + 10);
  ok(c.camp.sleptAt >= 0 && c.camp.asleep.length === 4, 'still 4 asleep, 1 slot due');
  at(c.p, c.camp.wake - 1);
  let spawnEv = 0;
  c.run(1 / 30, () => (spawnEv += 0));
  spawnEv = c.world.events.filter((e) => e.type === 'spawn').length;
  const back = c.enemies();
  ok(back.length === 5 && spawnEv === 0 && back.every((e) => e.spawnTicks === 0 && e.hp === e.maxHp), 'due slot refilled on wake-up: standing, full health, no rise animation event');
  // golem right at the due spot when the camp wakes: refills anyway, rising (visible)
  const d = prep(true);
  d.run(respawn + 10);
  const slot = d.camp.slots.find((s) => s.entityId === 0)!;
  d.p.pos.x = slot.x + 5;
  d.p.pos.z = slot.z;
  d.run(1 / 30);
  const risen = d.enemies().find((e) => e.camp!.slot === d.camp.slots.indexOf(slot));
  ok(d.enemies().length === 5 && !!risen && d.world.events.some((e) => e.type === 'spawn' && e.id === risen.id), 'due slot next to the golem refills on wake-up with the rise animation');
}

// 5. Snapshot while asleep, deterministic
{
  const run = () => {
    const t = mk();
    t.run(5);
    const snap = JSON.stringify(t.world.serialize());
    const back = World.deserialize(JSON.parse(snap));
    return { snap, again: JSON.stringify(back.serialize()), sleeping: back.camps[0].sleptAt >= 0 && back.camps[0].asleep.length === 5 };
  };
  const a = run(), b = run();
  ok(a.snap === a.again && a.sleeping, 'snapshot round trip while asleep');
  ok(a.snap === b.snap, 'deterministic');
}

// 6. All real camps next to a golem standing in the village: far ones sleep, near ones are awake
{
  const w = new World(4);
  w.halfSize = 150;
  w.spawnCamps();
  const p = w.spawnPlayer(DEFAULT_LOADOUT, 10, -9);
  p.hp = p.maxHp = 1e9;
  const sim = new Simulation(w);
  for (let i = 0; i < 10; i++) sim.step();
  const states = w.camps.map((c) => `${c.id}:${c.sleptAt >= 0 ? 'zzz' : 'on'}(${Math.hypot(c.x - 10, c.z + 9).toFixed(0)}u)`);
  ok(w.camps.every((c) => (c.sleptAt >= 0) === (Math.hypot(c.x - 10, c.z + 9) >= c.sleep) || (Math.hypot(c.x - 10, c.z + 9) >= c.wake && Math.hypot(c.x - 10, c.z + 9) < c.sleep)), `real camps from the village: ${states.join(' ')}`);
}

if (bad) process.exit(1);
console.log('camp-sleep: ok');
