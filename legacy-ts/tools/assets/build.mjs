// Asset pipeline: fetches CC0 packs (KayKit) from GitHub, keeps only what the
// game uses, merges models into a few files and compresses them (meshopt).
//
//   npm run assets          -> writes public/models/*.glb
//
// Raw downloads are cached in .asset-cache/ (git-ignored). The output files are
// committed so CI and the APK build never need network access to asset sites.
import { execFileSync } from 'node:child_process';
import { existsSync, mkdirSync, statSync } from 'node:fs';
import { join, resolve } from 'node:path';
import { Document, NodeIO } from '@gltf-transform/core';
import { ALL_EXTENSIONS } from '@gltf-transform/extensions';
import { dedup, join as joinPrims, joinPrimitives, mergeDocuments, meshopt, prune, resample, unpartition, weld } from '@gltf-transform/functions';
import { MeshoptEncoder } from 'meshoptimizer';
import manifest from './manifest.json' with { type: 'json' };
import { bakeVertexColors, ensureBuffer, fetchZip, loadPng } from './kenney.mjs';

const ROOT = resolve(import.meta.dirname, '../..');
const CACHE = join(ROOT, '.asset-cache');
const OUT = join(ROOT, 'public/models');
mkdirSync(CACHE, { recursive: true });
mkdirSync(OUT, { recursive: true });

await MeshoptEncoder.ready;
const io = new NodeIO().registerExtensions(ALL_EXTENSIONS).registerDependencies({ 'meshopt.encoder': MeshoptEncoder });

/** Sparse, blob-less clone: only the folders we need are downloaded. */
function fetchRepo(repo, paths) {
  const dir = join(CACHE, repo.split('/')[1]);
  if (!existsSync(dir)) {
    execFileSync('git', ['clone', '--depth', '1', '--filter=blob:none', '--sparse', `https://github.com/${repo}`, dir], { stdio: 'inherit' });
  }
  execFileSync('git', ['-C', dir, 'sparse-checkout', 'set', '--no-cone', ...paths], { stdio: 'inherit' });
  return dir;
}

/** Animation.dispose() leaves its samplers (which keep big accessors alive) behind. */
function disposeAnim(a) {
  for (const c of a.listChannels()) c.dispose();
  // Accessors may be shared between clips; prune() removes the orphans later.
  for (const smp of a.listSamplers()) smp.dispose();
  a.dispose();
}

/**
 * KayKit characters come as ~9 skinned parts sharing one skin + material.
 * Merge them into a single primitive (1 draw call instead of ~9 per enemy).
 */
function mergeSkinnedParts(doc) {
  const groups = new Map();
  for (const node of doc.getRoot().listNodes()) {
    const mesh = node.getMesh();
    const skin = node.getSkin();
    if (!mesh || !skin) continue;
    for (const prim of mesh.listPrimitives()) {
      const key = `${skin.getName()}|${prim.getMaterial()?.getName()}|${prim.listSemantics().sort().join(',')}|${node.getParentNode()?.getName()}`;
      if (!groups.has(key)) groups.set(key, []);
      groups.get(key).push({ node, mesh, prim });
    }
  }
  for (const list of groups.values()) {
    if (list.length < 2) continue;
    for (const { prim } of list) for (const t of prim.listTargets()) prim.removeTarget(t);
    const joined = joinPrimitives(list.map((e) => e.prim));
    const keep = list[0];
    for (const p of keep.mesh.listPrimitives()) keep.mesh.removePrimitive(p);
    keep.mesh.addPrimitive(joined);
    keep.node.setName(keep.node.getName().replace(/_[A-Za-z]+$/, '_Merged'));
    for (const e of list.slice(1)) e.node.dispose();
  }
}

/** Move every root node of `src` into the first scene of `doc`. Returns those nodes. */
async function mergeInto(doc, file) {
  const src = typeof file === 'string' ? await io.read(file) : file;
  const before = new Set(doc.getRoot().listScenes());
  mergeDocuments(doc, src);
  const main = doc.getRoot().listScenes()[0];
  const added = [];
  for (const scene of doc.getRoot().listScenes()) {
    if (before.has(scene)) continue;
    for (const n of scene.listChildren()) {
      main.addChild(n);
      added.push(n);
    }
    scene.dispose();
  }
  return added;
}

async function finish(doc, name, { keepAnims = true } = {}) {
  if (!keepAnims) for (const a of doc.getRoot().listAnimations()) disposeAnim(a);
  // KayKit ships thousands of unused morph targets; they are dead weight here.
  for (const mesh of doc.getRoot().listMeshes()) {
    mesh.setWeights([]);
    for (const prim of mesh.listPrimitives()) for (const t of prim.listTargets()) prim.removeTarget(t);
  }
  // Animations must not drive morph weights we just removed.
  for (const anim of doc.getRoot().listAnimations()) {
    for (const ch of anim.listChannels()) if (ch.getTargetPath() === 'weights') ch.dispose();
  }
  await doc.transform(
    unpartition(),
    dedup(),
    weld(),
    joinPrims({ keepNamed: true }),
    resample(),
    prune({ keepLeaves: true }),
    meshopt({ encoder: MeshoptEncoder, level: 'medium' }),
  );
  const path = join(OUT, `${name}.glb`);
  await io.write(path, doc);
  console.log(`  ${name}.glb  ${(statSync(path).size / 1024).toFixed(0)} KB`);
}

for (const pack of manifest.packs) {
  console.log(`\n== ${pack.repo}`);
  const dir = fetchRepo(pack.repo, pack.sparse);

  for (const ch of pack.characters ?? []) {
    const doc = await io.read(join(dir, ch.file));
    for (const a of doc.getRoot().listAnimations()) disposeAnim(a); // anims live in a shared file
    mergeSkinnedParts(doc);
    for (const [slot, weaponFile] of Object.entries(ch.weapons ?? {})) {
      const nodes = await mergeInto(doc, join(dir, weaponFile));
      const bone = doc.getRoot().listNodes().find((n) => n.getName() === slot);
      if (!bone) throw new Error(`bone ${slot} missing in ${ch.file}`);
      for (const n of nodes) bone.addChild(n);
    }
    await finish(doc, ch.out, { keepAnims: false });
  }

  if (pack.animations) {
    const doc = await io.read(join(dir, pack.animations.from));
    const keep = new Set(pack.animations.keep);
    for (const a of doc.getRoot().listAnimations()) if (!keep.has(a.getName())) disposeAnim(a);
    // Drop meshes; clips bind to bones by name, so any skeleton clone can use them.
    for (const n of doc.getRoot().listNodes()) {
      if (n.getMesh()) n.setMesh(null);
      if (n.getSkin()) n.setSkin(null);
    }
    await finish(doc, pack.animations.out);
  }

  for (const group of pack.decor ?? []) {
    const doc = new Document();
    doc.createScene('decor');
    for (const model of group.models) {
      const nodes = await mergeInto(doc, join(dir, group.dir, model.file));
      // Wrap each model in a named root so the game can find it by id.
      const holder = doc.createNode(model.id);
      for (const n of nodes) holder.addChild(n);
      doc.getRoot().listScenes()[0].addChild(holder);
    }
    await finish(doc, group.out, { keepAnims: false });
  }
}
// ---------------------------------------------------------------- zip packs
const DEG = Math.PI / 180;
async function bakedModel(dir, file, colormap, opts) {
  const d = await io.read(join(dir, file));
  ensureBuffer(d);
  bakeVertexColors(d, colormap, opts);
  return d;
}

for (const pack of manifest.zipPacks ?? []) {
  console.log(`\n== ${pack.name} (${pack.url})`);
  const base = fetchZip(CACHE, pack.name, pack.url, pack.sha256);
  const dir = join(base, pack.dir);
  const colormap = loadPng(pack.colormap ? join(dir, pack.colormap) : null);
  const doc = new Document();
  doc.createBuffer();
  doc.createScene('decor');
  const scene = doc.getRoot().listScenes()[0];
  for (const model of pack.models) {
    const nodes = await mergeInto(doc, await bakedModel(dir, model.file, colormap, model));
    const holder = doc.createNode(model.id);
    for (const n of nodes) holder.addChild(n);
    scene.addChild(holder);
  }
  for (const pf of pack.prefabs ?? []) {
    const holder = doc.createNode(pf.id);
    let seed = [...pf.id].reduce((a, ch) => (a * 31 + ch.charCodeAt(0)) >>> 0, 7);
    const rnd = () => ((seed = (Math.imul(seed ^ (seed >>> 15), 0x2c1b3c6d) + 0x6d2b79f5) >>> 0) / 4294967296) * 2 - 1;
    for (const part of pf.parts) {
      const sc0 = Array.isArray(part.scale) ? part.scale : [part.scale ?? 1, part.scale ?? 1, part.scale ?? 1];
      const pos0 = part.pos ?? [0, 0, 0];
      const opts = { ...pf, ...part, yBase: pos0[1], yScale: sc0[1], ySpan: pf.height ?? 2 };
      const nodes = await mergeInto(doc, await bakedModel(dir, part.file, colormap, opts));
      const g = doc.createNode(`${pf.id}:${part.file}`);
      // Hand-built look: tiny deterministic tilt / scale / offset per piece
      // (roofs keep their seams closed, so they get less).
      const j = (part.file.startsWith('roof') || pf.jitter === 0 ? 0.25 : 1) * (pf.jitterMul ?? 1); // ruins lean more
      const rx = rnd() * 0.012 * j, rz = rnd() * 0.012 * j, ry = (part.rotY ?? 0) * DEG + rnd() * 0.02 * j;
      const cx = Math.cos(rx / 2), sx = Math.sin(rx / 2), cy = Math.cos(ry / 2), sy = Math.sin(ry / 2), cz = Math.cos(rz / 2), sz = Math.sin(rz / 2);
      const q = [sx * cy * cz - cx * sy * sz, cx * sy * cz + sx * cy * sz, cx * cy * sz - sx * sy * cz, cx * cy * cz + sx * sy * sz];
      const sc = sc0.map((v) => v * (1 + rnd() * 0.015 * j));
      g.setTranslation([pos0[0] + rnd() * 0.006 * j, pos0[1], pos0[2] + rnd() * 0.006 * j]).setRotation(q).setScale(sc);
      for (const n of nodes) g.addChild(n);
      holder.addChild(g);
    }
    scene.addChild(holder);
  }
  // All buffers into one, single shared material.
  const mats = doc.getRoot().listMaterials();
  const keep = mats[0];
  for (const mesh of doc.getRoot().listMeshes()) for (const prim of mesh.listPrimitives()) prim.setMaterial(keep);
  await finish(doc, pack.out, { keepAnims: false });
}

console.log('\nDone.');
