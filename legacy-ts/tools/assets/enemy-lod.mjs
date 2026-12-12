// Low-poly enemy variants for Low quality (stress test: 32 enemies x ~6k tris was the GPU load).
//   node tools/assets/enemy-lod.mjs      -> public/models/enemy_*_lo.glb (reads the committed enemy_*.glb, no network)
import { statSync } from 'node:fs';
import { join, resolve } from 'node:path';
import { NodeIO } from '@gltf-transform/core';
import { ALL_EXTENSIONS } from '@gltf-transform/extensions';
import { meshopt, prune, simplify } from '@gltf-transform/functions';
import { MeshoptDecoder, MeshoptEncoder, MeshoptSimplifier } from 'meshoptimizer';

const OUT = join(resolve(import.meta.dirname, '../..'), 'public/models');
const RATIO = Number(process.env.RATIO ?? 0.35);
const ERROR = Number(process.env.ERROR ?? 0.02);
await Promise.all([MeshoptDecoder.ready, MeshoptEncoder.ready, MeshoptSimplifier.ready]);
const io = new NodeIO().registerExtensions(ALL_EXTENSIONS).registerDependencies({ 'meshopt.decoder': MeshoptDecoder, 'meshopt.encoder': MeshoptEncoder });

const tris = (doc) => doc.getRoot().listMeshes().flatMap((m) => m.listPrimitives()).reduce((s, p) => s + (p.getIndices()?.getCount() ?? 0) / 3, 0);
for (const name of ['enemy_minion', 'enemy_warrior', 'enemy_rogue', 'enemy_mage']) {
  const doc = await io.read(join(OUT, `${name}.glb`));
  const before = tris(doc);
  await doc.transform(simplify({ simplifier: MeshoptSimplifier, ratio: RATIO, error: ERROR, lockBorder: false }), prune({ keepLeaves: true }), meshopt({ encoder: MeshoptEncoder, level: 'medium' }));
  const path = join(OUT, `${name}_lo.glb`);
  await io.write(path, doc);
  console.log(`${name}_lo.glb  ${before} -> ${tris(doc)} tris  ${(statSync(path).size / 1024).toFixed(0)} KB`);
}
