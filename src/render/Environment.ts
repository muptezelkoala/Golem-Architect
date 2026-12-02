import * as THREE from 'three';
import { ARENA_HALF_SIZE } from '../sim/constants';
import { Rng } from '../sim/rng';

function makeGroundTexture(): THREE.CanvasTexture {
  const size = 256;
  const c = document.createElement('canvas');
  c.width = c.height = size;
  const g = c.getContext('2d')!;
  const rng = new Rng(7);
  const half = size / 2;
  for (let y = 0; y < 2; y++)
    for (let x = 0; x < 2; x++) {
      g.fillStyle = (x + y) % 2 === 0 ? '#3b4a3a' : '#374536';
      g.fillRect(x * half, y * half, half, half);
    }
  // Speckles so movement is readable even without props.
  for (let i = 0; i < 500; i++) {
    const v = Math.floor(rng.range(40, 80));
    g.fillStyle = `rgba(${v},${v + 12},${v},0.35)`;
    g.fillRect(rng.range(0, size), rng.range(0, size), 2, 2);
  }
  g.strokeStyle = 'rgba(0,0,0,0.18)';
  g.lineWidth = 2;
  g.strokeRect(0, 0, size, size);
  const tex = new THREE.CanvasTexture(c);
  tex.wrapS = tex.wrapT = THREE.RepeatWrapping;
  tex.colorSpace = THREE.SRGBColorSpace;
  tex.anisotropy = 4;
  return tex;
}

/**
 * Static scenery. Everything repeated is an InstancedMesh -> 1 draw call per
 * kind regardless of count. Purely decorative for now (no collision).
 */
export class Environment {
  readonly group = new THREE.Group();
  private props: THREE.InstancedMesh[] = [];

  constructor(propDensity: number) {
    const size = ARENA_HALF_SIZE * 2;
    const tex = makeGroundTexture();
    const ground = new THREE.Mesh(
      new THREE.PlaneGeometry(size + 40, size + 40),
      new THREE.MeshLambertMaterial({ map: tex }),
    );
    tex.repeat.set((size + 40) / 4, (size + 40) / 4);
    ground.rotation.x = -Math.PI / 2;
    ground.receiveShadow = true;
    ground.name = 'ground';
    this.group.add(ground);

    this.buildBorder();
    this.buildProps(propDensity);
  }

  private buildBorder(): void {
    const h = ARENA_HALF_SIZE;
    const step = 2;
    const perSide = Math.floor((h * 2) / step);
    const count = perSide * 4;
    const mesh = new THREE.InstancedMesh(
      new THREE.BoxGeometry(step * 0.95, 1.2, 1),
      new THREE.MeshLambertMaterial({ color: 0x4d4a55, flatShading: true }),
      count,
    );
    const m = new THREE.Matrix4();
    const q = new THREE.Quaternion();
    const s = new THREE.Vector3(1, 1, 1);
    const p = new THREE.Vector3();
    const up = new THREE.Vector3(0, 1, 0);
    let i = 0;
    for (let side = 0; side < 4; side++) {
      q.setFromAxisAngle(up, side % 2 === 0 ? 0 : Math.PI / 2);
      for (let k = 0; k < perSide; k++) {
        const t = -h + step / 2 + k * step;
        if (side === 0) p.set(t, 0.6, -h - 0.5);
        else if (side === 1) p.set(h + 0.5, 0.6, t);
        else if (side === 2) p.set(t, 0.6, h + 0.5);
        else p.set(-h - 0.5, 0.6, t);
        s.set(1, 0.7 + ((k * 37 + side * 11) % 7) / 10, 1);
        m.compose(p, q, s);
        mesh.setMatrixAt(i++, m);
      }
    }
    mesh.castShadow = true;
    mesh.receiveShadow = true;
    this.group.add(mesh);
  }

  private buildProps(density: number): void {
    const rng = new Rng(1337);
    const rocks = Math.floor(70 * density);
    const pillars = Math.floor(18 * density);
    const rockMesh = new THREE.InstancedMesh(
      new THREE.DodecahedronGeometry(0.5, 0),
      new THREE.MeshLambertMaterial({ color: 0x777a72, flatShading: true }),
      rocks,
    );
    const pillarMesh = new THREE.InstancedMesh(
      new THREE.CylinderGeometry(0.45, 0.55, 3, 6),
      new THREE.MeshLambertMaterial({ color: 0x9a8f7c, flatShading: true }),
      pillars,
    );
    const m = new THREE.Matrix4();
    const q = new THREE.Quaternion();
    const e = new THREE.Euler();
    const s = new THREE.Vector3();
    const p = new THREE.Vector3();
    const lim = ARENA_HALF_SIZE - 2;
    const place = (mesh: THREE.InstancedMesh, n: number, y: (sc: number) => number, minS: number, maxS: number, tilt: number) => {
      for (let i = 0; i < n; i++) {
        let x = 0,
          z = 0;
        do {
          x = rng.range(-lim, lim);
          z = rng.range(-lim, lim);
        } while (x * x + z * z < 36); // keep spawn area clear
        const sc = rng.range(minS, maxS);
        e.set(rng.range(0, tilt), rng.range(0, Math.PI * 2), rng.range(0, tilt));
        q.setFromEuler(e);
        s.set(sc, sc * rng.range(0.7, 1.2), sc);
        p.set(x, y(sc), z);
        m.compose(p, q, s);
        mesh.setMatrixAt(i, m);
      }
      mesh.castShadow = true;
      mesh.receiveShadow = true;
      this.props.push(mesh);
      this.group.add(mesh);
    };
    place(rockMesh, rocks, (sc) => sc * 0.3, 0.5, 1.6, 0.4);
    place(pillarMesh, pillars, () => 1.4, 0.9, 1.1, 0.06);
  }
}
