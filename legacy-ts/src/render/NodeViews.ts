import * as THREE from 'three';
import { models } from '../assets/ModelLibrary';
import { TERRAIN } from '../sim/data';
import { NODES, NODES_DATA, type NodeDef } from '../sim/nodes';
import type { World } from '../sim/World';

/**
 * Gathering nodes (R5, Aşama 14): ONE InstancedMesh per node type (log, rock,
 * iron since Aşama 17: +3 draw calls at most, none when no node is near). A type
 * with `speckle` (iron mine = rock model) gets a material variant with metallic
 * speckles in object space (same Lambert shader + a few lines, no texture). Geometry is the decor
 * model already in the library (k_log_large / k_stone_largeB), tinted per
 * instance (nodes.json `tint`) so a node reads apart from the scenery decor.
 * Only nodes within `renderRadius` of the golem are written. A depleted node
 * shrinks away; a regrown one grows back. Reads sim state only.
 */
export class NodeViews {
  readonly group = new THREE.Group();
  private readonly meshes = new Map<string, THREE.InstancedMesh>();
  private nodes: readonly NodeDef[] = [];
  private ground = new Float32Array(0);
  /** Shown scale per node, 0..1 (eased toward ready ? 1 : 0). */
  private shown = new Float32Array(0);
  private ready = new Uint8Array(0);
  private readonly material = new THREE.MeshLambertMaterial({ vertexColors: true });
  private readonly m = new THREE.Matrix4();
  private readonly q = new THREE.Quaternion();
  private readonly p = new THREE.Vector3();
  private readonly s = new THREE.Vector3();
  private readonly up = new THREE.Vector3(0, 1, 0);
  private readonly c = new THREE.Color();
  /** Nodes drawn in the last frame. */
  drawn = 0;

  private ensure(): void {
    if (this.meshes.size) return;
    for (const [type, def] of Object.entries(NODES_DATA.types)) {
      const geo = models.getDecor(def.model)?.geometry ?? new THREE.DodecahedronGeometry(0.35, 0);
      const cap = Math.max(1, NODES.filter((n) => n.type === type).length);
      const mesh = new THREE.InstancedMesh(geo, def.speckle ? speckleMaterial(def.speckle) : this.material, cap);
      mesh.name = `nodes:${type}`;
      mesh.frustumCulled = false; // few instances near the golem
      mesh.castShadow = false;
      mesh.receiveShadow = false;
      mesh.count = 0;
      mesh.visible = false;
      for (let i = 0; i < cap; i++) mesh.setColorAt(i, this.c.set(def.tint));
      this.meshes.set(type, mesh);
      this.group.add(mesh);
    }
  }

  /** New run: the world's nodes (static placement). */
  setNodes(nodes: readonly NodeDef[]): void {
    this.ensure();
    this.nodes = nodes;
    this.ground = new Float32Array(nodes.map((n) => TERRAIN.heightAt(n.x, n.z)));
    this.shown = new Float32Array(nodes.length).fill(1);
    this.ready = new Uint8Array(nodes.length).fill(1);
  }

  /** After each simulation tick. */
  sync(world: World): void {
    if (world.nodes !== this.nodes) this.setNodes(world.nodes);
    for (let i = 0; i < this.ready.length; i++) this.ready[i] = world.nodeState[i]?.regrowAt === 0 ? 1 : 0;
  }

  /** Every frame: ease the scales, write the instances near (fx, fz). */
  update(dt: number, fx: number, fz: number): void {
    if (!this.meshes.size) return;
    const r2 = NODES_DATA.renderRadius ** 2;
    const k = Math.min(1, dt * 3);
    for (const mesh of this.meshes.values()) mesh.count = 0;
    let drawn = 0;
    for (let i = 0; i < this.nodes.length; i++) {
      const n = this.nodes[i];
      this.shown[i] += ((this.ready[i] ? 1 : 0) - this.shown[i]) * k;
      const sh = this.shown[i];
      if (sh < 0.03 || (n.x - fx) ** 2 + (n.z - fz) ** 2 > r2) continue;
      const mesh = this.meshes.get(n.type);
      const def = NODES_DATA.types[n.type];
      if (!mesh || !def) continue;
      const sc = def.scale * sh;
      this.q.setFromAxisAngle(this.up, n.rot);
      this.p.set(n.x, this.ground[i] - 0.05, n.z);
      this.s.set(sc, sc, sc);
      mesh.setMatrixAt(mesh.count++, this.m.compose(this.p, this.q, this.s));
      drawn++;
    }
    for (const mesh of this.meshes.values()) {
      mesh.visible = mesh.count > 0;
      if (mesh.visible) mesh.instanceMatrix.needsUpdate = true;
    }
    this.drawn = drawn;
  }

  /** Warm-up: one instance of each type far below (x, y, z), shader compiled before the first node shows. */
  prewarm(x: number, y: number, z: number): () => void {
    this.ensure();
    for (const mesh of this.meshes.values()) {
      mesh.setMatrixAt(0, this.m.makeTranslation(x, y - 50, z));
      mesh.instanceMatrix.needsUpdate = true;
      mesh.count = 1;
      mesh.visible = true;
    }
    return () => {
      for (const mesh of this.meshes.values()) {
        mesh.count = 0;
        mesh.visible = false;
      }
    };
  }
}

/** Lambert + metallic speckles: hashed object-space cells above `amount` take `color` with a bright rim (iron mine). */
function speckleMaterial(sp: { color: string; amount: number; scale: number }): THREE.MeshLambertMaterial {
  const m = new THREE.MeshLambertMaterial({ vertexColors: true });
  const color = new THREE.Color(sp.color);
  m.onBeforeCompile = (sh) => {
    sh.uniforms.uSpkColor = { value: color };
    sh.uniforms.uSpk = { value: new THREE.Vector2(1 - sp.amount, sp.scale) };
    sh.vertexShader = sh.vertexShader
      .replace('#include <common>', '#include <common>\nvarying vec3 vSpkPos;')
      .replace('#include <begin_vertex>', '#include <begin_vertex>\nvSpkPos = position;');
    sh.fragmentShader = sh.fragmentShader
      .replace('#include <common>', '#include <common>\nvarying vec3 vSpkPos;\nuniform vec3 uSpkColor;\nuniform vec2 uSpk;')
      .replace(
        '#include <color_fragment>',
        `#include <color_fragment>
        vec3 spkCell = floor(vSpkPos * uSpk.y);
        float spkH = fract(sin(dot(spkCell, vec3(12.9898, 78.233, 37.719))) * 43758.5453);
        float spk = step(uSpk.x, spkH);
        diffuseColor.rgb = mix(diffuseColor.rgb, uSpkColor * (0.9 + 0.5 * fract(spkH * 7.0)), spk);`,
      );
  };
  m.customProgramCacheKey = () => 'node-speckle';
  return m;
}
