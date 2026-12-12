import * as THREE from 'three';
import { GLTFLoader, type GLTF } from 'three/examples/jsm/loaders/GLTFLoader.js';
import { MeshoptDecoder } from 'three/examples/jsm/libs/meshopt_decoder.module.js';
import { mergeGeometries } from 'three/examples/jsm/utils/BufferGeometryUtils.js';
import { clone as cloneSkinned } from 'three/examples/jsm/utils/SkeletonUtils.js';
import { withCanopyCut } from '../render/canopyCut';
import { withCloudShadows } from '../render/atmosphere';
import { applyWindWeights, withWind } from '../render/wind';

/**
 * Loads the optimized GLB files from public/models (built by tools/assets) and
 * hands out clones / instancing-ready geometry. Swapping art later means
 * changing the files + manifest, not game code.
 */
const FILES = {
  enemies: ['enemy_minion', 'enemy_warrior', 'enemy_rogue', 'enemy_mage', 'enemy_minion_lo', 'enemy_warrior_lo', 'enemy_rogue_lo', 'enemy_mage_lo'], // *_lo: ~40% triangles, used on Low quality
  anims: 'skeleton_anims',
  decor: ['decor_nature', 'decor_town'],
};

export interface DecorModel {
  geometry: THREE.BufferGeometry;
  material: THREE.Material;
  /** Height of the model's bounding box (for placing glows on top). */
  height: number;
}

/**
 * meshopt/quantized attributes are normalized integers. Transforming those into
 * world space would clamp them to [-1, 1], so unpack to plain floats first
 * (also drops the index: static batches are built from triangle soup).
 */
function toFloatGeometry(src: THREE.BufferGeometry, keep: string[]): THREE.BufferGeometry {
  const g = new THREE.BufferGeometry();
  const index = src.index;
  const count = index ? index.count : src.getAttribute('position').count;
  for (const k of keep) {
    const a = src.getAttribute(k) as THREE.BufferAttribute | THREE.InterleavedBufferAttribute | undefined;
    if (!a) continue;
    const out = new Float32Array(count * a.itemSize);
    const get = [a.getX, a.getY, a.getZ, a.getW];
    for (let i = 0; i < count; i++) {
      const v = index ? index.getX(i) : i;
      for (let c = 0; c < a.itemSize; c++) out[i * a.itemSize + c] = get[c].call(a, v);
    }
    g.setAttribute(k, new THREE.BufferAttribute(out, a.itemSize));
  }
  return g;
}

class Library {
  /** Shared vertex-colored material for all static decor (with cloud shadows). */
  readonly decorMaterial = withCanopyCut(withCloudShadows(withWind(new THREE.MeshLambertMaterial({ vertexColors: true })), 'decor'));
  private characters = new Map<string, THREE.Object3D>();
  private decor = new Map<string, DecorModel>();
  clips = new Map<string, THREE.AnimationClip>();
  ready = false;

  async load(onProgress?: (k: number) => void, base = './models/'): Promise<void> {
    const loader = new GLTFLoader();
    loader.setMeshoptDecoder(MeshoptDecoder);
    const all = [...FILES.enemies, FILES.anims, ...FILES.decor];
    let done = 0;
    const get = async (name: string): Promise<[string, GLTF | null]> => {
      try {
        const g = await loader.loadAsync(`${base}${name}.glb`);
        return [name, g];
      } catch (e) {
        console.warn(`[models] failed to load ${name}`, e);
        return [name, null];
      } finally {
        onProgress?.(++done / all.length);
      }
    };
    const results = await Promise.all(all.map(get));
    for (const [name, gltf] of results) {
      if (!gltf) continue;
      if (name === FILES.anims) {
        for (const c of gltf.animations) this.clips.set(c.name, c);
      } else if (name.startsWith('enemy_')) {
        this.prepareCharacter(gltf.scene);
        this.characters.set(name, gltf.scene);
      } else {
        this.prepareDecor(gltf.scene);
      }
    }
    this.ready = true;
  }

  /** Lambert is much cheaper than Standard on mobile GPUs and fits the style. */
  private toLambert(m: THREE.Material): THREE.MeshLambertMaterial {
    const src = m as THREE.MeshStandardMaterial;
    const l = new THREE.MeshLambertMaterial({ map: src.map ?? null, color: src.color ?? 0xffffff });
    if (l.map) l.map.colorSpace = THREE.SRGBColorSpace;
    return l;
  }

  /**
   * Enemy materials are shared by every enemy (no per-enemy clones). For the
   * hit flash each shared material has one shared white-hot twin; a hit
   * enemy swaps to it for a few frames (2 materials per atlas in total).
   */
  private flashable(m: THREE.MeshLambertMaterial): THREE.MeshLambertMaterial {
    const hot = m.clone();
    hot.emissive.setScalar(1);
    m.userData.flashMat = hot;
    return m;
  }

  private prepareCharacter(scene: THREE.Object3D): void {
    const cache = new Map<THREE.Material, THREE.Material>();
    scene.traverse((o) => {
      const mesh = o as THREE.Mesh;
      if (!mesh.isMesh) return;
      const m = mesh.material as THREE.Material;
      if (!cache.has(m)) cache.set(m, this.flashable(this.toLambert(m)));
      mesh.material = cache.get(m)!;
      mesh.castShadow = true;
      // Skinned bounds are set per clone (EnemyView) with a safety margin.
      mesh.frustumCulled = true;
    });
  }

  private prepareDecor(scene: THREE.Object3D): void {
    scene.updateMatrixWorld(true);
    // Imported decor is vertex-colored (baked by tools/assets/kenney.mjs) and
    // shares one material with the procedural decor -> one draw call per cell.
    const shared = this.decorMaterial;
    for (const holder of scene.children) {
      const geos: THREE.BufferGeometry[] = [];
      const inv = new THREE.Matrix4().copy(holder.matrixWorld).invert();
      holder.traverse((o) => {
        const mesh = o as THREE.Mesh;
        if (!mesh.isMesh) return;
        const g = toFloatGeometry(mesh.geometry, ['position', 'normal', 'color']);
        g.applyMatrix4(new THREE.Matrix4().multiplyMatrices(inv, mesh.matrixWorld));
        geos.push(g);
      });
      if (!geos.length) continue;
      const geometry = mergeGeometries(geos)!;
      applyWindWeights(geometry, holder.name);
      geometry.computeBoundingBox();
      const height = geometry.boundingBox!.max.y;
      this.decor.set(holder.name, { geometry, material: shared, height });
    }
  }

  hasCharacter(id: string): boolean {
    return this.characters.has(id);
  }

  /** Independent clone with its own skeleton (for animation). */
  cloneCharacter(id: string): THREE.Object3D | null {
    const src = this.characters.get(id);
    return src ? cloneSkinned(src) : null;
  }

  /** Code-generated decor (see render/decor/procedural.ts) uses the same path as GLB decor. */
  registerDecor(id: string, model: DecorModel): void {
    this.decor.set(id, model);
  }

  /** Plain arrays of every decor model, for the chunk workers. */
  decorArrays(): Record<string, { position: Float32Array; normal: Float32Array; color: Float32Array; wind: Float32Array }> {
    const out: Record<string, { position: Float32Array; normal: Float32Array; color: Float32Array; wind: Float32Array }> = {};
    for (const [id, d] of this.decor) {
      const g = d.geometry.index ? d.geometry.toNonIndexed() : d.geometry;
      const arr = (n: string) => g.getAttribute(n)?.array as Float32Array | undefined;
      const pos = arr('position')!;
      out[id] = {
        position: pos,
        normal: arr('normal') ?? new Float32Array(pos.length),
        color: arr('color') ?? new Float32Array(pos.length).fill(1),
        wind: arr('aWind') ?? new Float32Array(pos.length / 3),
      };
    }
    return out;
  }

  getDecor(id: string): DecorModel | undefined {
    return this.decor.get(id);
  }
}

export const models = new Library();
