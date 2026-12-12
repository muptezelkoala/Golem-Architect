import { TERRAIN } from '../sim/data';

/** Ground height under a point (the same model the simulation uses). */
export const groundY = (x: number, z: number): number => TERRAIN.heightAt(x, z);

/**
 * Height for a flat decal of radius r centred at (x, z): the highest ground
 * under its rim, so the decal never sinks into a slope.
 */
export function decalY(x: number, z: number, r: number, lift = 0.04): number {
  let y = TERRAIN.heightAt(x, z);
  if (r > 0.3)
    for (let i = 0; i < 8; i++) {
      const a = (i / 8) * Math.PI * 2;
      y = Math.max(y, TERRAIN.heightAt(x + Math.cos(a) * r, z + Math.sin(a) * r));
    }
  return y + lift;
}
