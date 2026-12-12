#!/usr/bin/env python3
"""Aşama 30.5+31: CREDITS.md from tools/assets/sources.json (source, author, licence, changes)."""
import json, os
root = os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", ".."))
src = json.load(open(os.path.join(root, "tools", "assets", "sources.json")))
out = ["# Credits", "",
       "Third-party assets used in Golem Architect. Only CC0 and CC BY are allowed (CLAUDE.md rule 4).", "",
       "## Textures (CC0 photogrammetry PBR sets)", "",
       "Changes for every texture: downscaled to 1024 px (ground layers of debug-only biomes 512 px), common colour grade "
       "(tools/assets/grade.json: target luma, saturation, cool shift, large-scale drift removal), roughness clamped, "
       "maps repacked (albedo + roughness, normal xy + AO + height, ORM), lossy WebP (tools/assets/process.py).", "",
       "| In game | Group | Source asset | Author | Licence | Use |", "|---|---|---|---|---|---|"]
for m in src["materials"]:
    site = "Poly Haven" if m["source"] == "polyhaven" else "ambientCG"
    out.append(f"| {m['name']} | {m['group']} | [{site}: {m['asset']}]({m['page']}) | {m['author']} | {m['license']} | {m['note']} |")
out += ["", "## Code", "", "- GUT (Godot Unit Test) 9.7.1, MIT, `godot/addons/gut/` (tests only, not exported).", ""]
open(os.path.join(root, "CREDITS.md"), "w").write("\n".join(out))
print("CREDITS.md", len(src["materials"]), "materials")
