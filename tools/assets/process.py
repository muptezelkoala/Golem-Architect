"""Aşama 30.5+31 material library: CC0 sources (tools/assets/fetch.sh cache) -> godot/assets/materials/.
Blender headless + numpy:  blender -b --factory-startup --python tools/assets/process.py [-- NAME ...]
Per material: common colour grade (tools/assets/grade.json: target luma, saturation, cool shift, large-scale drift
removal), Godot normal direction (OpenGL, +Y), ORM (R AO, G roughness, B metal, A height) ->
  godot/assets/materials/<name>/{albedo,normal,orm}.webp   (1K, lossy WebP; object and rock groups: ground and
  climate materials are stored only inside the biome layer arrays below)
Biome layer arrays (godot/data/biomes.json, every biome): one strip per map, layer size = biome texSize ->
  godot/assets/materials/biomes/<biome>_alb.webp  (RGB albedo, A roughness)
  godot/assets/materials/biomes/<biome>_nrm.webp  (RG normal xy, B AO, A height)   (terrain.gdshader format)
Writes godot/assets/materials/library.json (measured luma mean / p98, roughness mean per material)."""
import bpy, glob, json, math, os, sys
import numpy as np

ROOT = os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", ".."))
CACHE = os.environ.get("GOLEM_ASSET_CACHE", os.path.expanduser("~/.cache/golem-assets"))
OUT = os.path.join(ROOT, "godot", "assets", "materials")
SRC = json.load(open(os.path.join(ROOT, "tools", "assets", "sources.json")))
GRADE = json.load(open(os.path.join(ROOT, "tools", "assets", "grade.json")))
BIOMES = json.load(open(os.path.join(ROOT, "godot", "data", "biomes.json")))
LUMA = np.array([0.2126, 0.7152, 0.0722], np.float32)


def log(*a):
    print("asset_", *a, flush=True)


def load(path, size):
    """float32 HxWx4 in [0,1], row 0 = top, raw values (no colour management)."""
    img = bpy.data.images.load(path)
    img.colorspace_settings.name = "Non-Color"
    if img.size[0] != size or img.size[1] != size:
        img.scale(size, size)
    a = np.empty(size * size * 4, np.float32)
    img.pixels.foreach_get(a)
    bpy.data.images.remove(img)
    return a.reshape(size, size, 4)[::-1].copy()


def save(arr, path, quality=90):
    arr = np.clip(arr.astype(np.float32), 0.0, 1.0)
    h, w = arr.shape[:2]
    if arr.shape[2] == 3:
        arr = np.concatenate([arr, np.ones((h, w, 1), np.float32)], -1)
    os.makedirs(os.path.dirname(path), exist_ok=True)
    img = bpy.data.images.new(os.path.basename(path), w, h, alpha=True)
    img.colorspace_settings.name = "Non-Color"
    img.pixels.foreach_set(arr[::-1].ravel())
    img.filepath_raw = path
    img.file_format = "WEBP"
    img.save(quality=quality)
    bpy.data.images.remove(img)


def blur(a, sigma):
    n = a.shape[0]
    f = np.fft.fftfreq(n).astype(np.float32)
    k = np.exp(-2 * (math.pi ** 2) * (sigma ** 2) * (f[None, :] ** 2 + f[:, None] ** 2))
    return np.real(np.fft.ifft2(np.fft.fft2(a) * k)).astype(np.float32)


def s2l(c):
    return np.where(c <= 0.04045, c / 12.92, ((c + 0.055) / 1.055) ** 2.4).astype(np.float32)


def l2s(c):
    c = np.clip(c, 0.0, 1.0)
    return np.where(c <= 0.0031308, c * 12.92, 1.055 * np.power(c, 1 / 2.4) - 0.055).astype(np.float32)


def hexc(h):
    h = h.lstrip("#")
    return np.array([int(h[i:i + 2], 16) / 255.0 for i in (0, 2, 4)], np.float32)


def sources(m, size):
    d = os.path.join(CACHE, m["name"])
    if m["source"] == "polyhaven":
        alb = load(os.path.join(d, "albedo.jpg"), size)[..., :3]
        nrm = load(os.path.join(d, "normal.jpg"), size)[..., :3]
        arm = load(os.path.join(d, "arm.jpg"), size)
        ao, rough, metal = arm[..., 0], arm[..., 1], arm[..., 2]
        hp = glob.glob(os.path.join(d, "height.*"))
        hgt = load(hp[0], size)[..., 0] if hp else None
    else:
        z = os.path.join(d, "zip")
        def f(tag):
            p = glob.glob(os.path.join(z, f"*_{tag}.jpg"))
            return p[0] if p else None
        alb = load(f("Color"), size)[..., :3]
        nrm = load(f("NormalGL"), size)[..., :3]
        rough = load(f("Roughness"), size)[..., 0]
        ao = load(f("AmbientOcclusion"), size)[..., 0] if f("AmbientOcclusion") else np.ones_like(rough)
        metal = load(f("Metalness"), size)[..., 0] if f("Metalness") else np.zeros_like(rough)
        hgt = load(f("Displacement"), size)[..., 0] if f("Displacement") else None
    if hgt is None:  # fall back to albedo luma as height
        hgt = alb @ LUMA
    lo, hi = np.percentile(hgt, 1), np.percentile(hgt, 99)
    hgt = np.clip((hgt - lo) / max(hi - lo, 1e-4), 0.0, 1.0)
    return alb, nrm, ao, rough, metal, hgt


def grade(name, group, alb, rough, metal):
    g = dict(GRADE["global"])
    g.update(GRADE["groups"][group])
    g.update(GRADE["materials"].get(name, {}))
    lin = s2l(alb)
    size = lin.shape[0]
    # 1. large-scale drift removal (tiling): divide by the blurred luma (1/6 tile), partially
    L = lin @ LUMA
    big = blur(L, size / 6.0)
    lin *= (np.clip(big.mean() / np.maximum(big, 1e-4), 0.5, 2.0) ** g["flatten"])[..., None]
    # 2. saturation (linear), cool shift, optional colourise
    L = lin @ LUMA
    lin = L[..., None] + (lin - L[..., None]) * g["sat"]
    lin *= np.array([1.0 - g["cool"], 1.0, 1.0 + g["cool"] * 0.6], np.float32)
    if "tint" in g:
        t = s2l(hexc(g["tint"][0]))
        L = lin @ LUMA
        lin = lin * (1 - g["tint"][1]) + (L[..., None] * t / max(float(t @ LUMA), 1e-4)) * g["tint"][1]
    # 3. exposure to the target mean sRGB luma (iterate: the sRGB curve is not linear)
    k = 1.0
    for _ in range(8):
        m = float((l2s(lin * k) @ LUMA).mean())
        k *= (g["mean"] / max(m, 1e-4)) ** 1.6
    lin *= k
    # 3b. local contrast around the mean (luma exponent; > 1 = more structure readable at game distance)
    if g.get("contrast", 1.0) != 1.0:
        L = lin @ LUMA
        m = float(L.mean())
        lin *= (np.power(np.maximum(L, 1e-5) / m, g["contrast"] - 1.0))[..., None]
    # 4. soft ceiling: sRGB luma above the group maximum is compressed (p98 stays under it)
    s = l2s(lin)
    Ls = s @ LUMA
    top = g["luma"][1]
    knee = top - 0.08
    over = np.maximum(Ls - knee, 0.0)
    Ln = np.where(Ls > knee, knee + (top - knee) * (1 - np.exp(-over / max(top - knee, 1e-3))), Ls)
    s = s * (Ln / np.maximum(Ls, 1e-4))[..., None]
    r0, r1 = g["rough"]
    rough = np.clip(rough, r0, r1)
    return np.clip(s, 0, 1), rough, metal


def main():
    argv = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    size = GRADE["global"]["size"]
    lib = {}
    libp = os.path.join(OUT, "library.json")
    if os.path.exists(libp):
        lib = json.load(open(libp)).get("materials", {})
    packed = {}
    need = set()
    for b in BIOMES["biomes"].values():
        need.update(l.get("source", l["mat"]) for l in b["layers"])
    for m in SRC["materials"]:
        name = m["name"]
        if argv and name not in argv and not any(a.startswith("biome") for a in argv):
            continue
        alb, nrm, ao, rough, metal, hgt = sources(m, size)
        a, r, mt = grade(name, m["group"], alb, rough, metal)
        if m["group"] in ("object", "rock"):  # ground / climate materials live only in the biome arrays
            d = os.path.join(OUT, name)
            save(a, os.path.join(d, "albedo.webp"), 90)
            save(nrm, os.path.join(d, "normal.webp"), 90)
            save(np.stack([ao, r, mt], -1), os.path.join(d, "orm.webp"), 90)
        Ls = a @ LUMA
        lib[name] = {"group": m["group"], "source": m["source"], "asset": m["asset"], "size_m": m["size_m"],
                     "luma_mean": round(float(Ls.mean()), 3), "luma_p98": round(float(np.percentile(Ls, 98)), 3),
                     "rough_mean": round(float(r.mean()), 3)}
        if name in need:
            packed[name] = (a, r, nrm, ao, hgt)
        log(name, lib[name]["luma_mean"], lib[name]["luma_p98"], lib[name]["rough_mean"])
    json.dump({"comment": "measured by tools/assets/process.py (sRGB luma of the graded albedo)", "materials": lib},
              open(libp, "w"), indent=1)
    # biome arrays
    for bname, b in BIOMES["biomes"].items():
        ts = int(b.get("texSize", 1024))
        if any(l.get("source", l["mat"]) not in packed for l in b["layers"]):
            log("skip biome", bname, "(materials not processed in this run)")
            continue
        # Aşama 31.1 (APK size): the normal/AO/height array may be smaller than the albedo (nrmSize, integer factor):
        # at game distance the normal detail is below a screen pixel, the albedo carries the read.
        ns = int(b.get("nrmSize", ts))

        def ds(x, t):
            st = size // t
            if st <= 1:
                return x
            sh = (t, st, t, st) + x.shape[2:]
            return x.reshape(sh).mean(axis=(1, 3))
        al, nr = [], []
        for l in b["layers"]:
            a, r, nrm, ao, hgt = packed[l.get("source", l["mat"])]
            al.append(np.concatenate([ds(a, ts), ds(r, ts)[..., None]], -1))
            n2 = ds(nrm, ns)
            nr.append(np.stack([n2[..., 0], n2[..., 1], ds(ao, ns), ds(hgt, ns)], -1))
        save(np.concatenate(al, 0), os.path.join(OUT, "biomes", f"{bname}_alb.webp"), 90)
        save(np.concatenate(nr, 0), os.path.join(OUT, "biomes", f"{bname}_nrm.webp"), 88)
        log("biome", bname, len(b["layers"]), ts)
    log("done")


if __name__ == "__main__":  # importable (tools/assets/candidates.py)
    main()
