/**
 * Stress camps (`?camps=N`, Aşama 11): N extra camps of ~10 enemies spread
 * around a point (golden-angle spiral between minRadius and maxRadius,
 * activation.json `synthetic`), kept inside the walkable world. Deterministic,
 * no RNG; real camp defaults (notice, leash, respawn) apply.
 */
import { ACTIVATION, type CampDef } from './data';

const MIX = ['minion', 'minion', 'minion', 'minion', 'minion', 'minion', 'rogue', 'rogue', 'mage', 'warrior'];

export function syntheticCamps(n: number, cx: number, cz: number, walkHalf: number): CampDef[] {
  const { membersPerCamp, minRadius, maxRadius } = ACTIVATION.synthetic;
  const lim = walkHalf - 8;
  const out: CampDef[] = [];
  for (let i = 0; i < n; i++) {
    const a = i * 2.39996; // golden angle
    const r = minRadius + (maxRadius - minRadius) * Math.sqrt((i + 0.5) / Math.max(1, n));
    const x = Math.max(-lim, Math.min(lim, cx + Math.cos(a) * r));
    const z = Math.max(-lim, Math.min(lim, cz + Math.sin(a) * r));
    const counts = new Map<string, number>();
    for (let k = 0; k < membersPerCamp; k++) counts.set(MIX[k % MIX.length], (counts.get(MIX[k % MIX.length]) ?? 0) + 1);
    out.push({ id: `syn${i}`, name: `Stres Kampı ${i + 1}`, x: Math.round(x * 10) / 10, z: Math.round(z * 10) / 10, spread: 3, members: [...counts].map(([enemy, count]) => ({ enemy, count })) });
  }
  return out;
}
