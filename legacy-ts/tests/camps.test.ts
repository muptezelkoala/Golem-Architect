// Camp system: notice distance, shared alert, leash + return + heal, respawn timing, snapshot.
import { CAMPS, DEFAULT_LOADOUT, ENEMIES, TERRAIN } from '../src/sim/data';
import { CAMP_CHASE, CAMP_IDLE, CAMP_RETURN } from '../src/sim/entity';
import { Simulation } from '../src/sim/Simulation';
import { World } from '../src/sim/World';

let bad = 0;
const ok = (c: boolean, m: string) => {
  console.log(`${c ? 'ok  ' : 'FAIL'} camps: ${m}`);
  if (!c) bad++;
};

const def = CAMPS.camps[0];
const mk = () => {
  const world = new World(3);
  world.halfSize = 150;
  world.campSleep = false; // these cases are about notice / leash / refill; sleep has its own test (camp-sleep.test.ts)
  world.spawnCamps([{ ...def, members: [{ enemy: 'minion', count: 3 }] }]);
  const sim = new Simulation(world);
  const members = () => [...world.entities.values()].filter((e) => e.kind === 'enemy');
  return { world, sim, members };
};
const run = (sim: Simulation, secs: number, each?: () => void) => {
  for (let i = 0; i < secs * 30; i++) {
    each?.();
    sim.step();
  }
};

// every camp: slots on dry land, valid enemies
for (const c of CAMPS.camps) {
  const w = new World(1);
  w.halfSize = 150;
  w.spawnCamps([c]);
  const n = c.members.reduce((s, m) => s + m.count, 0);
  ok(w.camps[0].slots.length === n && w.camps[0].slots.every((s) => !TERRAIN.isWater(s.x, s.z) && ENEMIES[s.enemy]), `camp ${c.id}: ${n} slots, dry, known enemies`);
}

// 1. Calm until a golem comes within the notice distance
{
  const { world, sim, members } = mk();
  const notice = members()[0].camp!.notice;
  const p = world.spawnPlayer(DEFAULT_LOADOUT, def.x + notice + 6, def.z);
  const before = members().map((e) => ({ ...e.pos }));
  run(sim, 3);
  ok(members().every((e, i) => e.camp!.mode === CAMP_IDLE && e.pos.x === before[i].x && e.pos.z === before[i].z), 'stands still while the golem is farther than notice');
  p.pos.x = def.x + notice - 2;
  p.pos.z = def.z;
  run(sim, 0.5);
  ok(members().every((e) => e.camp!.mode === CAMP_CHASE), 'one notices -> the whole camp chases');
}

// 2. Leash: golem runs far away -> they walk home, heal to full, calm again
{
  const { world, sim, members } = mk();
  const p = world.spawnPlayer(DEFAULT_LOADOUT, def.x + 5, def.z);
  p.maxHp = p.hp = 100000;
  p.attack.damage = 0;
  run(sim, 1);
  const m0 = members()[0];
  m0.hp = 5; // wounded
  let returned = false, healed = true;
  run(sim, 40, () => {
    // flee along +x so the chasers stretch past their leash
    sim.enqueue({ type: 'MoveDir', entityId: p.id, x: 1, z: 0 });
  });
  returned = members().some((e) => e.camp!.mode === CAMP_RETURN);
  ok(returned || members().every((e) => e.camp!.mode === CAMP_IDLE), 'chasers give up at the leash distance');
  // Golem vanishes from the map: everyone must come home.
  p.pos.x = def.x + 120;
  run(sim, 40);
  const m = members();
  ok(m.every((e) => e.camp!.mode === CAMP_IDLE && Math.hypot(e.pos.x - e.camp!.hx, e.pos.z - e.camp!.hz) < 1), 'all are back home and calm');
  ok(m.every((e) => e.hp === e.maxHp), `healed to full on the way home (${m0.hp}/${m0.maxHp})`);
}

// 3. Respawn: timer, wherever the golem is
{
  const { world, sim, members } = mk();
  const p = world.spawnPlayer(DEFAULT_LOADOUT, def.x + 60, def.z);
  void p;
  const victim = members()[0];
  victim.hp = 0;
  victim.deadTicks = 1;
  const respawnSec = def.respawn ?? CAMPS.defaults.respawn;
  run(sim, 2.5);
  ok(members().length === 2, 'corpse removed, slot empty');
  run(sim, respawnSec - 5);
  ok(members().length === 2, 'still empty before the respawn time');
  run(sim, 8);
  ok(members().length === 3 && members().every((e) => e.hp === e.maxHp), 'refilled after the respawn time');

  // golem standing at the spot does not block the refill (rises with the animation)
  const v2 = members()[1];
  v2.deadTicks = 1;
  p.pos.x = v2.camp!.hx + 3;
  p.pos.z = v2.camp!.hz;
  let rose = false;
  run(sim, respawnSec + 5, () => {
    p.hp = p.maxHp = 1e6;
    for (const e of members()) e.camp!.mode = CAMP_IDLE; // keep the test about spawning only
    if (world.events.some((ev) => ev.type === 'spawn')) rose = true;
  });
  ok(members().length === 3 && rose, 'refills next to the golem too, with the rise animation');
}

// 3b. Cleared camp: every slot empty -> the whole camp is back within clearedRespawn
{
  const { world, sim, members } = mk();
  world.spawnPlayer(DEFAULT_LOADOUT, def.x + 60, def.z);
  const cleared = CAMPS.defaults.clearedRespawn;
  const respawnSec = def.respawn ?? CAMPS.defaults.respawn;
  ok(cleared < respawnSec, `clearedRespawn (${cleared}) < respawn (${respawnSec})`);
  for (const e of members()) e.deadTicks = 1;
  run(sim, 2.5);
  ok(members().length === 0 && world.camps[0].slots.every((s) => s.timer <= world.camps[0].clearedTicks), 'all dead: every timer capped');
  run(sim, cleared - 4);
  ok(members().length === 0, 'still empty before clearedRespawn');
  run(sim, 6);
  ok(members().length === 3, `whole camp back ~${cleared} s after it was cleared`);
  // only some dead: normal timer
  members()[0].deadTicks = 1;
  run(sim, 2.5 + cleared + 5);
  ok(members().length === 2, 'one dead (camp not cleared): waits the normal respawn time');
}

// 4. Snapshot round trip keeps camps (timers, slots) and is deterministic
{
  const { world, sim } = mk();
  world.spawnPlayer(DEFAULT_LOADOUT, def.x + 60, def.z);
  [...world.entities.values()].find((e) => e.kind === 'enemy')!.deadTicks = 1;
  run(sim, 5);
  const snap = JSON.stringify(world.serialize());
  const back = World.deserialize(JSON.parse(snap));
  ok(JSON.stringify(back.serialize()) === snap && back.camps.length === 1, 'snapshot round trip');
}

if (bad) process.exit(1);
console.log('camps: ok');
