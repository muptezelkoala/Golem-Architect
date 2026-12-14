"""Aşama 32.2 ground texture candidates (outside the repo): 2K CC0 downloads -> 1K trial layers for
debug/ground_trial.gd (tools/art/ground-trial). Blender headless + numpy:
  blender -b --factory-startup --python tools/assets/candidates.py -- CAND_DIR
CAND_DIR/final.txt lists "CODE src asset"; CAND_DIR/dl/<CODE>/ holds the downloads (Poly Haven maps or an ambientCG zip).
Every candidate goes through ONE common grade (process.py grade(): global + "ground" group, one target mean luma
COMMON_MEAN for all, so the comparison is fair); the ungraded albedo is written too (alb_raw) for the before / after frame.
Writes CAND_DIR/out/<CODE>/: alb.webp (RGB graded albedo, A roughness), alb_raw.webp, nrm.webp (RG normal, B AO,
A height) in the terrain.gdshader array format, low_detail.png (R = G = graded luma / mean / 2, Low cheap path), and
CAND_DIR/out/stats.json (mean sRGB colour, luma mean / p98, roughness mean, WebP sizes)."""
import json, os, sys
import numpy as np
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import process as P

COMMON_MEAN = 0.13
SIZE = 1024


def main():
    root = sys.argv[sys.argv.index("--") + 1]
    P.CACHE = os.path.join(root, "dl")
    P.GRADE["materials"]["__cand"] = {"mean": COMMON_MEAN}
    out = os.path.join(root, "out")
    stats = {}
    only = sys.argv[sys.argv.index("--") + 2:]
    for line in open(os.path.join(root, "final.txt")):
        code, src, asset = line.split()
        if only and code not in only:
            continue
        m = {"name": code, "source": "polyhaven" if src == "ph" else "ambientcg"}
        alb, nrm, ao, rough, metal, hgt = P.sources(m, SIZE)
        a, r, _ = P.grade("__cand", "ground", alb, rough, metal)
        d = os.path.join(out, code)
        P.save(np.concatenate([a, r[..., None]], -1), os.path.join(d, "alb.webp"), 90)
        P.save(np.concatenate([np.clip(alb, 0, 1), np.clip(rough, 0, 1)[..., None]], -1), os.path.join(d, "alb_raw.webp"), 90)
        P.save(np.stack([nrm[..., 0], nrm[..., 1], ao, hgt], -1), os.path.join(d, "nrm.webp"), 88)
        L = a @ P.LUMA
        det = np.clip(L / max(float(L.mean()), 1e-4) * 0.5, 0, 1)
        st = SIZE // 512
        det = det.reshape(512, st, 512, st).mean(axis=(1, 3))
        img = np.stack([det, det, np.zeros_like(det), np.ones_like(det)], -1)
        p = os.path.join(d, "low_detail.png")
        im = P.bpy.data.images.new("ld", 512, 512, alpha=True)
        im.colorspace_settings.name = "Non-Color"
        im.pixels.foreach_set(img[::-1].ravel().astype(np.float32))
        im.filepath_raw = p
        im.file_format = "PNG"
        im.save()
        P.bpy.data.images.remove(im)
        mean_lin = P.s2l(a).reshape(-1, 3).mean(0)
        stats[code] = {"asset": asset, "mean_srgb": [round(float(x), 4) for x in P.l2s(mean_lin)],
                       "luma_mean": round(float(L.mean()), 3), "luma_p98": round(float(np.percentile(L, 98)), 3),
                       "raw_luma_mean": round(float((alb @ P.LUMA).mean()), 3), "rough_mean": round(float(r.mean()), 3),
                       "webp_kb": round((os.path.getsize(os.path.join(d, "alb.webp")) + os.path.getsize(os.path.join(d, "nrm.webp"))) / 1024)}
        P.log(code, stats[code])
    sp = os.path.join(out, "stats.json")
    old = json.load(open(sp)) if os.path.exists(sp) else {}
    old.update(stats)
    json.dump(old, open(sp, "w"), indent=1)


main()
