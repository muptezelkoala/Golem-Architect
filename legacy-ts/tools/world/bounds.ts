// Prints the footprint (unit scale) of every k_* decor model: helps authoring src/data/colliders.json.
//   npx tsx tools/world/bounds.ts
import { readFileSync } from 'node:fs';
import { resolve } from 'node:path';
import * as THREE from 'three';
import { GLTFLoader } from 'three/examples/jsm/loaders/GLTFLoader.js';
import { MeshoptDecoder } from 'three/examples/jsm/libs/meshopt_decoder.module.js';

const ROOT = resolve(import.meta.dirname, '../..');
for (const f of ['decor_nature', 'decor_town']) {
  const buf = readFileSync(resolve(ROOT, `public/models/${f}.glb`));
  const ab = buf.buffer.slice(buf.byteOffset, buf.byteOffset + buf.byteLength) as ArrayBuffer;
  await new Promise<void>((ok, bad) =>
    new GLTFLoader().setMeshoptDecoder(MeshoptDecoder).parse(ab, '', (g) => {
      g.scene.updateMatrixWorld(true);
      for (const n of g.scene.children) {
        if (!n.name.startsWith('k_')) continue;
        const b = new THREE.Box3().setFromObject(n);
        const r = (v: number) => v.toFixed(2);
        console.log(n.name.padEnd(28), `x[${r(b.min.x)},${r(b.max.x)}] z[${r(b.min.z)},${r(b.max.z)}] h ${r(b.max.y)}`);
      }
      ok();
    }, bad),
  );
}
