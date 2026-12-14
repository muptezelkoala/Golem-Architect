"""Aşama 32.3b-1 trial cover configs (not shipped): R1 / R2 derived from the 32.3a production schema
(godot/data/art/cover.json = R0, unchanged). Run: python tools/art/cover/make_configs.py -> tools/art/cover/cover_r1.json,
cover_r2.json. Mix targets (tufts, G1-G5): G1 35 / G2 30 / G3 20 / G4 10 / G5 5 %; G6 / G7 separate.
Zone character: Z1 forest grass + plants + leaves + twigs, Z2 path core clear with dry grass at the edges, Z3 short + mid
grass, Z4 sparse dry grass, Z5 little or none at the mud centre, Z6 ferns + damp plants."""
import copy, json, os, sys

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.abspath(os.path.join(HERE, "..", "..", ".."))
# 32.3a production schema (R0), kept here since 32.3b-2 replaced godot/data/art/cover.json with the production R1
R0 = json.load(open(os.path.join(HERE, "cover_r0.json"), encoding="utf-8"))
T = {t["id"]: t for t in R0["types"]}

# per-type density (cluster chance) of R1 and the R2 changes; tuned with DRY=1 tools/art/cover-n4 counts
DENS = {"short_grass": 1.7, "forest_grass": 3.2, "dry_grass": 5.5, "herbs": 5.0, "fern": 5.0, "leaves": 0.45, "twigs": 0.25, "stones": 0.6}
COUNT = {"short_grass": [14, 28], "forest_grass": [6, 14], "dry_grass": [6, 14], "herbs": [3, 7], "fern": [2, 6]}


def r1() -> dict:
    c = copy.deepcopy(R0)
    c["_doc"] = ("Aşama 32.3b-1 R1 (trial, tools/art/cover/make_configs.py): user selection cells, revised mix and colour, "
                 "Medium fade 12-20 m; schema as godot/data/art/cover.json. " + R0["_doc"])
    c["quality"]["medium"]["fade"] = [12.0, 20.0]
    # sharper macro patches: more bare ground between fuller meadow islands (K3), same placement code
    c["macro"] = {"scale_m": 14.0, "floor": 0.38, "ceil": 0.68}
    c["quality"]["high"]["fade"] = [15.0, 24.0]
    # shader (trial reads these quality keys): mip alpha boost (thin blades keep coverage at distance) and per-tuft
    # fade (no dotted dither band); Low keeps both off (cheapest path, few tufts near the golem)
    for qn in ("medium", "high"):
        c["quality"][qn]["mip_alpha"] = 0.15
        c["quality"][qn]["tuft_fade"] = True
    # Low L1-R: very sparse, readable mid-size clumps near the golem only where the ground calls for them
    c["quality"]["low_l1r"] = {"density": 1.0, "fade": [5.0, 7.0], "radius": 7.0, "wind": False, "backlight": 0.0}
    ts = {}
    t = copy.deepcopy(T["short_grass"])
    t.update(cells=["G1-A", "G1-A2", "G1-E"], weights=[0.4, 0.3, 0.3], color=[0.8, 1.0, 0.62], tip=[1.08, 1.04, 0.86], tone=1.0, macro=1.0)
    t["cluster"].update(spacing=1.6, radius=[0.8, 2.2])
    t["ground"] = {"Z1": 0.2, "Z2": 0.1, "Z3": 1.0, "Z4": 0.25, "Z5": 0.05, "Z6": 0.2}
    ts["short_grass"] = t
    t = copy.deepcopy(T["forest_grass"])
    t.update(cells=["G2-A", "G2-E", "G2-AW"], weights=[0.5, 0.2, 0.3], color=[0.82, 1.0, 0.72], tip=[1.06, 1.04, 0.88], tone=0.85, macro=0.9)
    t["cluster"].update(radius=[0.5, 1.5])
    t["ground"] = {"Z1": 0.8, "Z3": 0.7, "Z6": 0.6, "Z5": 0.08}
    ts["forest_grass"] = t
    t = copy.deepcopy(T["dry_grass"])
    t.update(cells=["G3-E", "G3-B", "G3-EW"], weights=[0.45, 0.35, 0.2], color=[0.95, 0.86, 0.66], tip=[1.0, 0.97, 0.85], tone=0.62, macro=0.8)
    t["ground"] = {"Z2": 0.35, "Z3": 0.4, "Z4": 0.9, "Z1": 0.03}
    t["cluster"].update(radius=[0.4, 1.2])
    t["path"] = {"core": 0.0, "edge": 1.6, "edge_w": 1.0}
    t["moisture"] = {"pref": 0.3, "width": 0.6}
    t["cluster"]["spacing"] = 1.6
    ts["dry_grass"] = t
    t = copy.deepcopy(T["herbs"])
    t.update(cells=["G4-A", "G4-B"], weights=[0.75, 0.25], color=[0.9, 1.0, 0.8])
    t["ground"] = {"Z1": 0.7, "Z3": 0.3, "Z5": 0.2, "Z6": 0.5}
    t["cluster"]["spacing"] = 2.2
    ts["herbs"] = t
    t = copy.deepcopy(T["fern"])
    t.update(cells=["G5-A", "G5-C"], weights=[0.6, 0.4], color=[0.88, 1.0, 0.78])
    t["cluster"]["spacing"] = 2.4
    ts["fern"] = t
    t = copy.deepcopy(T["leaves"])
    t.update(cells=["G6-B"], weights=[1.0], tone=0.7)
    ts["leaves"] = t
    t = copy.deepcopy(T["twigs"])
    t.update(cells=["G6-D"], weights=[1.0])
    ts["twigs"] = t
    t = copy.deepcopy(T["stones"])
    # G7-A namaqualand stones (1st), G7-C stone_01 (2nd); G7-B (pink desert rocks) out of the palette
    t.update(cells=["G7-A0", "G7-A1", "G7-A2", "G7-A3", "G7-A4", "G7-C0"], weights=[1, 1, 1, 1, 1, 1.5])
    ts["stones"] = t
    for k, t in ts.items():
        t["density"] = DENS[k]
        if k in COUNT:
            t["cluster"]["count"] = COUNT[k]
    # Low L1-R: only the readable mid-size groups (forest grass wide clump, dry grass wide clump, ferns) at path
    # edges, rocks and the forest edge; short grass, herbs and debris off
    for k, t in ts.items():
        t["quality"]["low_l1r"] = {"forest_grass": 0.5, "dry_grass": 0.5, "fern": 0.6}.get(k, 0)
    c["types"] = [ts[t["id"]] for t in R0["types"]]
    return c


def r2(c1: dict) -> dict:
    """R2: the R1 look with fewer cards. The camera A visibility report (GOLEM_VIS) and the frames show the small
    short-grass tufts (G1, 0.12-0.2 m, 8-17 px) as the least visible cards; R2 keeps every type but builds fewer,
    fuller G1 tufts (more of the wide clump cell G1-A2) and slightly fewer tufts per grass cluster. Mid-size groups,
    plants, ferns, debris and stones are unchanged (they carry what the eye reads)."""
    c = copy.deepcopy(c1)
    c["_doc"] = c["_doc"].replace("R1 (trial", "R2 (trial")
    ts = {t["id"]: t for t in c["types"]}
    ts["short_grass"]["cluster"]["count"] = [7, 14]
    ts["short_grass"]["weights"] = [0.3, 0.45, 0.25]
    ts["forest_grass"]["cluster"]["count"] = [5, 11]
    ts["dry_grass"]["cluster"]["count"] = [5, 11]
    return c


def on_mix2(c1: dict) -> dict:
    """R1 with the cells of the 32.3a atlas_mix2 (device L1-R pre-check before the R1 atlas exists): the selected
    cells that mix2 holds (G1-A, G2-A, G3-B, G4-A, G4-B, G5-A, G6-B, G6-D) stand in for the missing ones."""
    c = copy.deepcopy(c1)
    c["_doc"] = c["_doc"].replace("R1 (trial", "R1 on atlas_mix2 (trial")
    sub = {"G1-A2": "G1-A", "G1-E": "G1-A", "G2-E": "G2-A", "G2-AW": "G2-A", "G2-EW": "G2-A", "G3-E": "G3-B", "G3-EW": "G3-B",
           "G5-C": "G5-B"}
    for t in c["types"]:
        if t["kind"] != "stone":
            t["cells"] = [sub.get(x, x) for x in t["cells"]]
    return c


# 32.3b-2 production atlas cells (spec_prod.json -> godot/assets/terrain/cover_r1.png): G2-E and G4-B dropped,
# three extra clump variants of the chosen photos (G1-A3, G2-A2, G3-B2)
PROD_CELLS = {
    "short_grass": (["G1-A", "G1-A2", "G1-E", "G1-A3"], [0.3, 0.25, 0.3, 0.15]),
    "forest_grass": (["G2-A", "G2-AW", "G2-A2"], [0.45, 0.3, 0.25]),
    "dry_grass": (["G3-E", "G3-B", "G3-EW", "G3-B2"], [0.4, 0.25, 0.2, 0.15]),
    "herbs": (["G4-A"], [1.0]),
}

# Production map mapping (32.3b-2). zones: biome layer (data/biomes.json) -> cover ground classes Z1-Z6 (32.5 moves the
# map onto the Z1-Z6 materials by editing this only). field: Field grid of a chunk (step, margin for clusters that
# reach out of the chunk, path half width in units of the road half width). exclude: no cover on interaction spots
# and camp gear (radius m; props by model name part x scale), on colliders (+collider_r), water and bridge decks.
# area: optional [x0, z0, x1, z1] pilot rectangle (null = the whole map).
WORLD = {
    "_doc": "Aşama 32.3b-2 production map mapping (render/cover_world.gd).",
    "zones": {
        "forest_soil": {"Z1": 1.0}, "leaf_litter": {"Z1": 1.0}, "packed_earth": {"Z2": 1.0}, "paving": {"Z2": 1.0},
        "grass": {"Z3": 1.0}, "dry_heath": {"Z3": 0.4, "Z4": 0.6}, "gravel": {"Z4": 1.0}, "pebbles": {"Z4": 1.0},
        "scree": {"Z4": 0.6}, "mud": {"Z5": 1.0}, "moss": {"Z6": 1.0},
        "reeds": {"Z6": 1.0}, "bog_mud": {"Z5": 1.0}, "frozen_soil": {"Z4": 0.3}, "burnt_soil": {"Z4": 0.2},
        "snow": {}, "ash": {}
    },
    "field": {"step": 1.0, "margin": 3.0, "path_half": 1.4},
    "exclude": {"collider_r": 0.25, "camp_r": 3.5, "npc_r": 1.5, "well_pad": 1.0, "spawn_r": 2.5, "node_r": 1.2,
                "props": {"tent": 2.8, "brazier": 1.3, "palisade": 1.0, "crate": 0.9, "barrel": 0.7, "cart": 1.8,
                          "cage": 1.4, "banner": 0.6, "torch": 0.5, "tower": 3.0}},
    "near_cap": 6.0,
    "area": None
}


# LB (32.3b-2 D, tools/terrain/bake_lb.gd): the Medium placement rasterised into the Low colour map. kinds = opacity weight
# per cover kind (stones none: the rocks are in the ground layers), footprint = top-down disc radius / half card width,
# blend = min(max, 1 - exp(-coverage x strength)); grade = the card shader's common grade (sat, tint) x brightness.
LOWBAKE = {"quality": "medium", "kinds": {"grass": 1.0, "plant": 0.8, "fern": 0.9, "debris": 0.6}, "footprint": 0.6,
           "strength": 1.2, "max": 0.5, "grade_sat": 0.55, "grade_tint": [0.74, 0.73, 0.66], "brightness": 0.75}


def prod(c1: dict, r2_like: bool = False) -> dict:
    c = copy.deepcopy(c1)
    c["_doc"] = ("Aşama 32.3b-2 production ground cover (" + ("R2, kept as the lighter alternative for weaker Medium devices "
                 "/ the future automatic quality, not used" if r2_like else "R1: Medium fade 12-20 m, High 15-24 m, per-tuft fade, "
                 "mip alpha 0.15, normal_bend 0.35") + "). Generated by tools/art/cover/make_configs.py from the 32.3b-1 R1 "
                 "(tools/art/cover/cover_r1.json) with the production atlas cells; render/cover_world.gd maps the real map "
                 "onto it (world). Low quality: no cover (L0, data/art/view.json quality.low.cover).")
    for t in c["types"]:
        if t["id"] in PROD_CELLS:
            t["cells"], t["weights"] = [list(x) for x in PROD_CELLS[t["id"]]]
    c["world"] = copy.deepcopy(WORLD)
    c["lowbake"] = copy.deepcopy(LOWBAKE)
    return c


def main() -> None:
    c1 = r1()
    c2 = r2(c1)
    p1 = prod(c1)
    p2 = r2(p1)
    # R2 on the production cells: fewer, fuller G1 tufts (more of the wide clump G1-A2), same idea as the trial R2
    {t["id"]: t for t in p2["types"]}["short_grass"]["weights"] = [0.25, 0.4, 0.2, 0.15]
    p2["_doc"] = prod(c1, True)["_doc"]
    for path, c in ((os.path.join(ROOT, "godot", "data", "art", "cover.json"), p1),
                    (os.path.join(ROOT, "godot", "data", "art", "cover_r2.json"), p2)):
        with open(path, "w", encoding="utf-8", newline="\n") as f:
            f.write(json.dumps(c, ensure_ascii=False, indent=1) + "\n")
    for n, c in (("cover_r1.json", c1), ("cover_r2.json", c2), ("cover_r1_mix2.json", on_mix2(c1))):
        with open(os.path.join(HERE, n), "w", encoding="utf-8", newline="\n") as f:
            f.write(json.dumps(c, ensure_ascii=False, indent=1) + "\n")
    print("ok")


if __name__ == "__main__":
    main()
