import * as THREE from 'three';
import { LIMBS_BY_ID } from '../sim/data';
import { buildLimb } from './golem/limbShapes';
import { RARITY_COLORS } from './golem/materials';

/**
 * Limb icons for the inventory (Aşama 18): each limb's real model (limbShapes) drawn ONCE into a small
 * offscreen canvas and kept as a data URL (cache). One temporary WebGL renderer for a batch, disposed after;
 * nothing is drawn per frame. `bytes` = cache size (data URL characters), `lastMs` = time of the last batch.
 */
const SIZE = 96;
const cache = new Map<string, string>();
let bytes = 0;
let lastMs = 0;

export const limbIconStats = (): { icons: number; bytes: number; lastMs: number } => ({ icons: cache.size, bytes, lastMs });
export const limbIcon = (id: string): string | undefined => cache.get(id);

/** Render every missing icon of `ids` in one batch (a few ms each, first time only). */
export function warmLimbIcons(ids: readonly string[]): void {
  const todo = [...new Set(ids)].filter((id) => !cache.has(id) && LIMBS_BY_ID.has(id));
  if (todo.length === 0) return;
  const t0 = performance.now();
  const canvas = document.createElement('canvas');
  canvas.width = canvas.height = SIZE;
  let renderer: THREE.WebGLRenderer | null = null;
  try {
    renderer = new THREE.WebGLRenderer({ canvas, alpha: true, antialias: true, preserveDrawingBuffer: true });
  } catch {
    return; // no WebGL: the grid shows the slot glyph instead
  }
  renderer.setSize(SIZE, SIZE, false);
  renderer.setClearColor(0x000000, 0);
  const scene = new THREE.Scene();
  scene.add(new THREE.HemisphereLight(0xffffff, 0x8a8478, 1.5));
  const sun = new THREE.DirectionalLight(0xffffff, 1.6);
  sun.position.set(2, 4, 3);
  scene.add(sun);
  const stone = new THREE.MeshLambertMaterial({ vertexColors: true, flatShading: true });
  const gold = new THREE.MeshLambertMaterial({ color: 0xe9b84a, flatShading: true });
  const glow = new THREE.MeshBasicMaterial({ color: 0xffffff });
  for (const id of todo) {
    const def = LIMBS_BY_ID.get(id)!;
    const g = buildLimb(def.slot, def.visual.shape, def.visual.seed, def.rarity);
    const root = new THREE.Group();
    root.add(new THREE.Mesh(g.stone, stone));
    if (g.gold) root.add(new THREE.Mesh(g.gold, gold));
    if (g.glow) {
      glow.color.set(RARITY_COLORS[def.rarity]);
      root.add(new THREE.Mesh(g.glow, glow));
    }
    scene.add(root);
    const box = new THREE.Box3().setFromObject(root);
    const c = box.getCenter(new THREE.Vector3());
    const r = Math.max(box.getSize(new THREE.Vector3()).length() / 2, 0.1);
    const cam = new THREE.OrthographicCamera(-r, r, r, -r, 0.1, r * 10);
    cam.position.set(c.x + r * 2, c.y + r * 1.6, c.z + r * 2);
    cam.lookAt(c);
    renderer.render(scene, cam);
    const url = canvas.toDataURL('image/png');
    cache.set(id, url);
    bytes += url.length;
    scene.remove(root);
  }
  stone.dispose();
  gold.dispose();
  glow.dispose();
  renderer.dispose();
  renderer.forceContextLoss();
  lastMs = performance.now() - t0;
}
