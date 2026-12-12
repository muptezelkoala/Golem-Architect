// Decor-free circles for the world bake (shared with tools/world/treediag.ts):
// enemy camps (spread + clearing, camps.json) and gathering nodes (nodes.json clearing, Aşama 14).
export interface Clearing {
  x: number;
  z: number;
  r: number;
}
export function bakeClearings(camps: { defaults: { clearing: number }; camps: { x: number; z: number; spread: number; clearing?: number }[] }, extra: readonly Clearing[]): Clearing[] {
  return [...camps.camps.map((c) => ({ x: c.x, z: c.z, r: c.spread + (c.clearing ?? camps.defaults.clearing) })), ...extra];
}
