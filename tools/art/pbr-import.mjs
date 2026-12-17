// Import settings for the PBR pipeline textures (Aşama 28; run by tools/art/make-pbr):
// VRAM compression (ETC2/ASTC) + mipmaps, *_normal.png imported as normal maps (compress/normal_map=1),
// game size limit 512 px (the golem's own baked set 1024). Existing .import files keep Godot's other keys.
import fs, { constants } from "node:fs";
import path from "node:path";
import { fileURLToPath } from "node:url";

const root = path.resolve(fileURLToPath(new URL("../../godot/", import.meta.url)));
const revision = process.argv.includes("--revision");
const pilot = revision || process.argv.includes("--bank");
const dir = path.join(root, pilot ? "debug/bank_a1" : "assets/gen/pbr");
if (process.argv.slice(2).some(a => !["--check","--bank","--revision"].includes(a))) throw Error("Invalid target");
const inputs = ["project.godot", "../tools/art/make-pbr"];
if (pilot && !revision) inputs.push("assets/materials/rock/albedo.webp", "assets/materials/rock/orm.webp");
for (const file of inputs)
  fs.accessSync(path.join(root,file), constants.R_OK);
function guard(p) {
  if (fs.lstatSync(p).isSymbolicLink()) throw Error("Linked PBR output: " + p);
  if (fs.statSync(p).isDirectory())
    for (const name of fs.readdirSync(p)) guard(path.join(p,name));
}
for (let p=dir; p!==path.dirname(root); p=path.dirname(p)) {
  if (fs.existsSync(p) && fs.lstatSync(p).isSymbolicLink()) throw Error("Linked directory: " + p);
  if (p===path.resolve(root)) break;
}
if (pilot) fs.mkdirSync(dir,{recursive:true});
if (!fs.statSync(dir).isDirectory()) throw Error("Invalid PBR directory");
guard(dir);
fs.accessSync(dir,constants.W_OK);
if (process.argv.includes("--check")) {
  console.log("PBR target",dir);
  process.exit(0);
}
const walk = (d) => fs.readdirSync(d, { withFileTypes: true }).flatMap((e) => e.isDirectory() ? (e.name.startsWith(".") ? [] : walk(path.join(d, e.name))) : [path.join(d, e.name)]);
let n = 0;
// Aşama 29: ground layer strips (ground_albedo / ground_normal, 9 slices of 1024 (Aşama 30)) are Texture2DArrays, VRAM
// compressed, mipmapped, not flagged as normal maps (the normal strip packs AO + height in B / A).
const ARRAYS = ["ground_albedo.png", "ground_normal.png"];
for (const f of walk(dir).filter((f) => !pilot && ARRAYS.includes(path.basename(f)))) {
  const res = "res://" + path.relative(root, f).split(path.sep).join("/");
  if (fs.existsSync(f + ".import") && fs.readFileSync(f + ".import", "utf8").includes("importer=\"2d_array_texture\"")) continue; // keep Godot uid
  fs.writeFileSync(f + ".import", `[remap]\n\nimporter="2d_array_texture"\ntype="CompressedTexture2DArray"\n\n[deps]\n\nsource_file="${res}"\n\n[params]\n\ncompress/mode=2\ncompress/high_quality=false\ncompress/lossy_quality=0.7\ncompress/hdr_compression=1\ncompress/channel_pack=0\nmipmaps/generate=true\nmipmaps/limit=-1\nslices/horizontal=1\nslices/vertical=9\n`);
}
for (const f of walk(dir).filter((f) => f.endsWith(".png") && !ARRAYS.includes(path.basename(f)))) {
  const name = path.basename(f);
  if (revision && !/^(c3|half)_(normal|orm|albedo)\.png$/.test(name)) continue;
  if (pilot && !revision && !/^bank_(normal|orm|albedo)\.png$/.test(name)) continue;
  const want = {
    "compress/mode": "2",
    "compress/normal_map": name.includes("_normal") ? "1" : "2",
    "mipmaps/generate": "true",
    "process/size_limit": revision && name.startsWith("half_") ? "512" : pilot || name.startsWith("golem") ? "1024" : "512",
    "detect_3d/compress_to": "0",
  };
  const imp = f + ".import";
  const res = "res://" + path.relative(root, f).split(path.sep).join("/");
  let s = fs.existsSync(imp) ? fs.readFileSync(imp, "utf8") : `[remap]\n\nimporter="texture"\ntype="CompressedTexture2D"\n\n[deps]\n\nsource_file="${res}"\n\n[params]\n\n`;
  for (const [k, v] of Object.entries(want)) {
    const re = new RegExp("^" + k.replace("/", "\\/") + "=.*$", "m");
    s = re.test(s) ? s.replace(re, `${k}=${v}`) : s.trimEnd() + `\n${k}=${v}\n`;
  }
  fs.writeFileSync(imp, s);
  n++;
}
console.log(`pbr-import: ${n} textures`);
