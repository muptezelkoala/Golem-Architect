import * as THREE from 'three';
import { mergeGeometries } from 'three/examples/jsm/utils/BufferGeometryUtils.js';
import { TERRAIN, VILLAGER_LOOK } from '../sim/data';
import type { Placed } from '../game/villagers';

/**
 * Villagers (R2, Aşama 15): ONE procedural low-poly humanoid (legs, torso,
 * arms, head, hair; ~250 triangles, vertex colours, not a creature skeleton)
 * drawn as ONE InstancedMesh for every villager and the elder (+1 draw call).
 * Per instance: colour (shirt only, via aTint) and size. Idle = a small bob and
 * sway, walking = a faster bob; both are instance transforms (no skinning, no
 * shadow pass). Replaces the old enemy-model NPC look (NpcViews, 5e).
 */
const SKIN = new THREE.Color('#f1c9a5');
const HAIR = new THREE.Color('#8a6a4f');
const PANTS = new THREE.Color('#7d8a9e');
const SHIRT = new THREE.Color('#ffffff');

function part(g: THREE.BufferGeometry, color: THREE.Color, tint: number, x: number, y: number, z: number): THREE.BufferGeometry {
  const ng = g.index ? g.toNonIndexed() : g;
  ng.translate(x, y, z);
  const n = ng.getAttribute('position').count;
  const col = new Float32Array(n * 3), t = new Float32Array(n);
  for (let i = 0; i < n; i++) {
    col[i * 3] = color.r;
    col[i * 3 + 1] = color.g;
    col[i * 3 + 2] = color.b;
    t[i] = tint;
  }
  ng.setAttribute('color', new THREE.BufferAttribute(col, 3));
  ng.setAttribute('aTint', new THREE.BufferAttribute(t, 1));
  ng.deleteAttribute('uv');
  return ng;
}

/** Height 1 (scaled by VILLAGER_LOOK.height); feet at y = 0, facing +z. */
export function buildVillagerGeometry(): THREE.BufferGeometry {
  const parts = [
    part(new THREE.BoxGeometry(0.11, 0.42, 0.12), PANTS, 0, -0.07, 0.21, 0),
    part(new THREE.BoxGeometry(0.11, 0.42, 0.12), PANTS, 0, 0.07, 0.21, 0),
    part(new THREE.CylinderGeometry(0.15, 0.17, 0.36, 7), SHIRT, 1, 0, 0.6, 0),
    part(new THREE.BoxGeometry(0.07, 0.32, 0.08), SHIRT, 1, -0.2, 0.6, 0),
    part(new THREE.BoxGeometry(0.07, 0.32, 0.08), SHIRT, 1, 0.2, 0.6, 0),
    part(new THREE.IcosahedronGeometry(0.12, 0), SKIN, 0, 0, 0.9, 0.01),
    part(new THREE.CylinderGeometry(0.11, 0.13, 0.08, 7), HAIR, 0, 0, 0.99, -0.01),
  ];
  const g = mergeGeometries(parts, false)!;
  g.scale(VILLAGER_LOOK.height, VILLAGER_LOOK.height, VILLAGER_LOOK.height);
  g.computeVertexNormals();
  g.computeBoundingSphere();
  return g;
}

export class VillagerViews {
  readonly mesh: THREE.InstancedMesh;
  private readonly m = new THREE.Matrix4();
  private readonly q = new THREE.Quaternion();
  private readonly p = new THREE.Vector3();
  private readonly s = new THREE.Vector3();
  private readonly up = new THREE.Vector3(0, 1, 0);
  private readonly col = new THREE.Color();
  private time = 0;
  private readonly colors = new Map<string, THREE.Color>();

  constructor(max = 16) {
    const mat = new THREE.MeshLambertMaterial({ vertexColors: true });
    mat.onBeforeCompile = (sh) => {
      sh.vertexShader = sh.vertexShader
        .replace('#include <common>', '#include <common>\nattribute float aTint;')
        .replace('vColor.xyz *= instanceColor.xyz;', 'vColor.xyz *= mix(vec3(1.0), instanceColor.xyz, aTint);');
    };
    this.mesh = new THREE.InstancedMesh(buildVillagerGeometry(), mat, max);
    this.mesh.name = 'villagers';
    this.mesh.castShadow = false;
    this.mesh.receiveShadow = false;
    this.mesh.frustumCulled = false; // instances spread over the village; one small draw
    this.mesh.count = 0;
    this.mesh.setColorAt(0, this.col.set('#ffffff'));
  }

  /** Draw `people` (visible ones only) this frame; dt in seconds. */
  update(dt: number, people: readonly Placed[]): void {
    this.time += dt;
    const max = this.mesh.instanceMatrix.count;
    let n = 0;
    for (let i = 0; i < people.length && n < max; i++) {
      const v = people[i];
      if (!v.visible) continue;
      const ph = i * 1.7;
      const hz = v.walking ? 2.4 : VILLAGER_LOOK.bobHz;
      const amp = v.walking ? 0.06 : VILLAGER_LOOK.bobAmp;
      const bob = Math.abs(Math.sin((this.time * hz + ph) * Math.PI)) * amp;
      const sway = v.walking ? 0 : Math.sin(this.time * 0.5 + ph) * 0.12;
      this.p.set(v.x, TERRAIN.heightAt(v.x, v.z) + bob, v.z);
      this.q.setFromAxisAngle(this.up, v.rot + sway);
      this.s.set(v.scale, v.scale * (1 + bob * 0.4), v.scale);
      this.m.compose(this.p, this.q, this.s);
      this.mesh.setMatrixAt(n, this.m);
      let c = this.colors.get(v.color);
      if (!c) this.colors.set(v.color, (c = new THREE.Color(v.color)));
      this.mesh.setColorAt(n, c);
      n++;
    }
    this.mesh.count = n;
    this.mesh.visible = n > 0; // no draw call without villagers
    this.mesh.instanceMatrix.needsUpdate = true;
    if (this.mesh.instanceColor) this.mesh.instanceColor.needsUpdate = true;
  }
}
