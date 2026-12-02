import { ARENA_HALF_SIZE, TICK_RATE } from '../constants';
import { STAGES } from '../data';
import { clamp, quantize } from '../math';
import type { World } from '../World';

export interface StageState {
  id: string;
  /** Index of the current wave, -1 before the first one. */
  wave: number;
  delayTicks: number;
  /** Enemy def ids still to be spawned for the current wave. */
  pending: string[];
  spawnTimer: number;
  cleared: boolean;
}

/** Next wave starts once this few enemies remain (keeps the pace up). */
const NEXT_WAVE_AT = 2;
const SPAWN_INTERVAL = 4; // ticks between individual spawns

export function createStageState(id: string): StageState {
  return { id, wave: -1, delayTicks: 0, pending: [], spawnTimer: 0, cleared: false };
}

export function stageSystem(world: World): void {
  const st = world.stage;
  if (!st || st.cleared) return;
  const def = STAGES.find((s) => s.id === st.id);
  if (!def) return;

  let alive = 0;
  for (const e of world.entities.values()) if (e.kind === 'enemy' && world.isAlive(e)) alive++;

  if (st.pending.length > 0) {
    if (--st.spawnTimer <= 0) {
      spawnOne(world, st.pending.pop()!);
      st.spawnTimer = SPAWN_INTERVAL;
    }
    return;
  }

  const lastWave = st.wave >= def.waves.length - 1;
  if (lastWave) {
    if (alive === 0) {
      st.cleared = true;
      world.events.push({ type: 'stageClear' });
    }
    return;
  }

  if (alive > NEXT_WAVE_AT) return;
  if (st.delayTicks === 0) st.delayTicks = Math.round(def.waves[st.wave + 1].delay * TICK_RATE);
  if (--st.delayTicks > 0) return;

  st.wave++;
  const w = def.waves[st.wave];
  const list: string[] = [];
  for (const s of w.spawns) for (let i = 0; i < s.count; i++) list.push(s.enemy);
  // Deterministic shuffle so packs mix.
  for (let i = list.length - 1; i > 0; i--) {
    const j = Math.floor(world.rng.next() * (i + 1));
    [list[i], list[j]] = [list[j], list[i]];
  }
  st.pending = list;
  st.spawnTimer = 0;
  world.events.push({ type: 'wave', index: st.wave, total: def.waves.length });
}

/** Spawn on a ring around the player, just outside the comfortable view. */
function spawnOne(world: World, defId: string): void {
  let px = 0;
  let pz = 0;
  for (const e of world.entities.values()) {
    if (e.kind === 'player') {
      px = e.pos.x;
      pz = e.pos.z;
      break;
    }
  }
  const ang = world.rng.range(0, Math.PI * 2);
  const r = world.rng.range(8, 12);
  const lim = ARENA_HALF_SIZE - 1.5;
  world.spawnEnemy(defId, quantize(clamp(px + Math.sin(ang) * r, -lim, lim)), quantize(clamp(pz + Math.cos(ang) * r, -lim, lim)));
}
