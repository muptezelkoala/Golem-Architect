import * as THREE from 'three';
import { mergeGeometries } from 'three/examples/jsm/utils/BufferGeometryUtils.js';
import { models } from '../assets/ModelLibrary';
import { TERRAIN, VILLAGES_BY_ID, type NpcDef } from '../sim/data';

/**
 * Village NPCs (5e): world objects, not sim entities. Each look is an existing
 * character model posed once in its idle clip and baked into static geometry,
 * merged per material (KayKit mage: 2 materials -> 2 draw calls for every NPC
 * of that look... per NPC instance; one NPC in the game now). No skeleton, no
 * mixer, no shadow pass: nothing to update per frame. Lightly tinted so a
 * villager doesn't read as an enemy.
 */
const NPC_TINT = new THREE.Color(0xd6e6ff);
const NPC_SCALE = 0.72;

const baked = new Map<string, THREE.Mesh[]>();

function bake(visual: string): THREE.Mesh[] {
  const hit = baked.get(visual);
  if (hit) return hit;
  const model = models.cloneCharacter(visual) ?? models.cloneCharacter(visual.replace(/_lo$/, ''));
  if (!model) return [];
  const clip = models.clips.get('Idle');
  if (clip) {
    const mixer = new THREE.AnimationMixer(model);
    mixer.clipAction(clip).play();
    mixer.update(0.4);
  }
  model.updateMatrixWorld(true);
  const groups = new Map<THREE.Material, THREE.BufferGeometry[]>();
  const v = new THREE.Vector3();
  model.traverse((o) => {
    const m = o as THREE.Mesh;
    if (!m.isMesh) return;
    const src = m.geometry;
    const g = new THREE.BufferGeometry();
    const pos = src.getAttribute('position');
    const out = new Float32Array(pos.count * 3);
    const sk = m as THREE.SkinnedMesh;
    for (let i = 0; i < pos.count; i++) {
      v.fromBufferAttribute(pos, i);
      if (sk.isSkinnedMesh) sk.applyBoneTransform(i, v);
      v.applyMatrix4(m.matrixWorld);
      out[i * 3] = v.x;
      out[i * 3 + 1] = v.y;
      out[i * 3 + 2] = v.z;
    }
    g.setAttribute('position', new THREE.BufferAttribute(out, 3));
    const uv = src.getAttribute('uv');
    if (uv) g.setAttribute('uv', uv.clone());
    if (src.index) g.setIndex(src.index.clone());
    g.computeVertexNormals();
    const mat = Array.isArray(m.material) ? m.material[0] : m.material;
    (groups.get(mat) ?? groups.set(mat, []).get(mat)!).push(uv ? g : (g.setAttribute('uv', new THREE.BufferAttribute(new Float32Array(pos.count * 2), 2)), g));
  });
  const meshes: THREE.Mesh[] = [];
  for (const [mat, gs] of groups) {
    const merged = mergeGeometries(gs, false);
    if (!merged) continue;
    const tinted = (mat as THREE.MeshStandardMaterial).clone();
    if ((tinted as THREE.MeshStandardMaterial).color) (tinted as THREE.MeshStandardMaterial).color.multiply(NPC_TINT);
    const mesh = new THREE.Mesh(merged, tinted);
    mesh.castShadow = false;
    mesh.receiveShadow = false;
    meshes.push(mesh);
  }
  baked.set(visual, meshes);
  return meshes;
}

export class NpcViews {
  readonly group = new THREE.Group();

  set(npcs: readonly NpcDef[]): void {
    this.group.clear();
    for (const n of npcs) {
      const v = VILLAGES_BY_ID.get(n.village);
      if (!v) continue;
      const root = new THREE.Group();
      for (const m of bake(n.visual)) root.add(new THREE.Mesh(m.geometry, m.material));
      const x = v.x + n.x, z = v.z + n.z;
      root.position.set(x, TERRAIN.heightAt(x, z), z);
      root.rotation.y = (n.rot * Math.PI) / 180;
      root.scale.setScalar(NPC_SCALE);
      this.group.add(root);
    }
  }
}
