#!/usr/bin/env python3
"""Aşama 30.5+31: resolve the material selection (SELECTION below) into tools/assets/sources.json:
download URLs, author, licence, physical size. Run once when the selection changes; then tools/assets/fetch.sh --lock
records the sha256 of every file. Only CC0 sources (Poly Haven, ambientCG)."""
import json, os, sys, urllib.request

# name, group, source, asset id, note (why / how it is used)
SELECTION = [
    # ground layers of the temperate biome (dark forest + heath)
    ("forest_soil", "ground", "polyhaven", "forest_ground_04", "dark forest soil with small stones and twigs"),
    ("packed_earth", "ground", "polyhaven", "stony_dirt_path", "trodden road / yard earth"),
    ("mud", "ground", "polyhaven", "brown_mud_02", "wet mud, banks and hollows"),
    ("moss", "ground", "ambientcg", "Ground037", "damp mossy ground under trees / north banks"),
    ("leaf_litter", "ground", "polyhaven", "dry_decay_leaves", "rotten leaf litter, forest floor"),
    ("dry_heath", "ground", "polyhaven", "withered_grass", "dry grass / heath"),
    ("grass", "ground", "polyhaven", "sparse_grass", "short dark grass, meadows"),
    ("gravel", "ground", "polyhaven", "rocks_ground_01", "angular gravel in soil"),
    ("paving", "ground", "polyhaven", "grey_stone_path", "old flagstone paving (village)"),
    ("scree", "ground", "polyhaven", "rocks_ground_05", "rocky scree with embedded stones, ridges and cliff feet"),
    ("pebbles", "ground", "polyhaven", "river_small_rocks", "rounded pebbles at the water edge"),
    # climates (defined, debug test area only)
    ("snow", "climate", "polyhaven", "snow_01", "wind-drifted snow"),
    ("frozen_soil", "climate", "ambientcg", "Snow015", "frozen ground with patchy snow"),
    ("bog_mud", "climate", "polyhaven", "brown_mud_03", "glossy bog mud"),
    ("reeds", "climate", "ambientcg", "ThatchedRoof001A", "flattened dry reed litter (thatch scan used as reed bed)"),
    ("ash", "climate", "polyhaven", "dirt", "ash (fine dirt scan graded to ash grey)"),
    ("burnt_soil", "climate", "polyhaven", "burned_ground_01", "burnt soil"),
    # structures / objects
    ("stone_brick", "object", "polyhaven", "stone_wall_04", "cut stone blocks"),
    ("plaster", "object", "polyhaven", "white_plaster_rough_01", "rough lime plaster"),
    ("planks", "object", "polyhaven", "weathered_brown_planks", "weathered planks"),
    ("old_wood", "object", "polyhaven", "rough_wood", "old split wood"),
    ("bark", "object", "polyhaven", "pine_bark", "pine bark"),
    ("fabric", "object", "ambientcg", "Fabric061", "rough canvas / linen"),
    ("leather", "object", "ambientcg", "Leather030", "dark worn leather"),
    ("rusty_metal", "object", "polyhaven", "rust_coarse_01", "coarse rusted iron"),
    ("bone", "object", "polyhaven", "dry_ground_01", "bone (fine cracked dry clay scan graded to old bone)"),
    # Aşama 32.2 ground selection (user, 2026-12-14; docs/art/stage-32/candidates/README.md): physical scale (size_m),
    # tone per type in 32.5. Not in a biome yet (process.py grades them only; the map is unchanged until 32.5).
    ("z1_forest_mud", "ground32", "polyhaven", "mud_forest", "Z1-A forest soil + leaves: dark damp soil, scattered rotten leaves"),
    ("z2_flagstone", "ground32", "polyhaven", "monastery_stone_floor", "Z2-C stone path: irregular dark flagstones (physical scale only, never a 7 m tile)"),
    ("z3_sparse_grass", "ground32", "ambientcg", "Ground037", "Z3-E sparse grass: green / dry patchy mix (same scan as moss)"),
    ("z4_mud_gravel", "ground32", "polyhaven", "brown_mud_rocks_01", "Z4-A gravel and stone: mixed gravel in damp soil"),
    ("z5_wet_mud", "ground32", "polyhaven", "brown_mud_03", "Z5-A mud: wet cracked mud (32.5: darker, wet mask, faint reflection)"),
    ("z4e_river_pebbles", "ground32", "polyhaven", "ganges_river_pebbles", "Z4-E kept as a secondary special material: stream bed and water edge"),
    # Aşama 32.2.1 (user, 2026-12-14; docs/art/stage-32/candidates-2/README.md): Z6-E mossy forest floor, placed by
    # moss masks only (roots, rock feet, damp shade, water edge); 32.5 judges its olive balance (a little grey now).
    ("z6_moss_floor", "ground32", "ambientcg", "Ground001", "Z6-E mossy forest floor: dark olive damp soil with thin moss"),
    # rock (cliff faces, boulders)
    ("rock", "rock", "polyhaven", "rock_wall_08", "dark layered rock face"),
]


def get(url):
    req = urllib.request.Request(url, headers={"User-Agent": "asset-resolver/1.0"})
    with urllib.request.urlopen(req, timeout=60) as r:
        return json.loads(r.read())


def polyhaven(asset):
    files = get(f"https://api.polyhaven.com/files/{asset}")
    info = get(f"https://api.polyhaven.com/info/{asset}")
    def pick(key, ext="jpg"):
        if key not in files:
            return None
        e = files[key]["1k"]
        e = e.get(ext) or e.get("png") or e.get("jpg")
        return e["url"]
    out = {"albedo": pick("Diffuse"), "normal": pick("nor_gl"), "arm": pick("arm"), "height": pick("Displacement", "png")}
    dims = info.get("dimensions") or [2000, 2000]
    return ({k: {"url": v, "sha256": ""} for k, v in out.items() if v},
            ", ".join(info.get("authors", {}).keys()), round(max(dims) / 1000.0, 2), f"https://polyhaven.com/a/{asset}")


def ambientcg(asset):
    d = get(f"https://ambientcg.com/api/v2/full_json?id={asset}&include=downloadData,dimensionsData")
    a = d["foundAssets"][0]
    url = None
    for cat in a["downloadFolders"]["default"]["downloadFiletypeCategories"].values():
        for f in cat["downloads"]:
            if f["attribute"] == "1K-JPG":
                url = f["downloadLink"]
    size = a.get("dimensionX") or 2.0
    return ({"zip": {"url": url, "sha256": ""}}, "ambientCG (Lennart Demes)", float(size) / 100.0 if size else 2.0,
            f"https://ambientcg.com/view?id={asset}")


def main():
    path = os.path.join(os.path.dirname(os.path.abspath(__file__)), "sources.json")
    old = {}
    if os.path.exists(path):
        old = {m["name"]: m for m in json.load(open(path))["materials"]}
    mats = []
    for name, group, src, asset, note in SELECTION:
        files, author, size, page = polyhaven(asset) if src == "polyhaven" else ambientcg(asset)
        prev = old.get(name, {})
        if prev.get("asset") == asset:  # keep locked checksums
            for k, f in files.items():
                f["sha256"] = prev.get("files", {}).get(k, {}).get("sha256", "")
        mats.append({"name": name, "group": group, "source": src, "asset": asset, "page": page, "author": author,
                     "license": "CC0", "size_m": size, "note": note, "files": files})
        print(name, asset, author, size, file=sys.stderr)
    json.dump({"comment": "Aşama 30.5+31 material library sources (CC0). tools/assets/fetch.sh downloads to the cache "
               "(outside git) and checks sha256; tools/assets/process.py writes godot/assets/materials/.",
               "materials": mats}, open(path, "w"), indent=1, ensure_ascii=False)


main()
