class_name Graphics
extends RefCounted
## Görev 20h graphics tiers (render only; user decision 2026-12-19): exactly three, Low = 0, Medium = 1, High = 2.
## One table, data/art/graphics.json: resolve(tier) = common + the tier's render keys, read by the engine code through
## ArtDirector.quality_settings(). No Minimum / Ultra / Custom, no per-setting overrides, no dynamic resolution: the
## 3D scale is fixed per tier. A tier changes visual detail only, never gameplay (enemy count / visibility, load radius).
## A tier change rebuilds the world (scene reload through the hidden slot, save kept).

const TIERS: PackedStringArray = ["low", "medium", "high"]
const PATH: String = "art/graphics"


static func cfg() -> Dictionary:
	return Data.json(PATH)


static func clamp_tier(t: int) -> int:
	return clampi(t, 0, TIERS.size() - 1)


## First start: Medium (graphics.json default).
static func default_tier() -> int:
	return maxi(0, TIERS.find(str(cfg().get("default", "medium"))))


## Settings files before Görev 20h: "tier" 0 Minimum, 1 Low, 2 Medium, 3 High, 4 Ultra (+ gfxCustom = Custom);
## older "quality" 0 Low, 1 Medium, 2 High. Minimum / Low -> Low, Medium -> Medium, High / Ultra / Custom -> High.
static func from_old_tier(old_tier: int, custom: bool) -> int:
	if custom:
		return 2
	return [0, 0, 1, 2, 2][clampi(old_tier, 0, 4)]


static func from_old_quality(q: int) -> int:
	return clampi(q, 0, 2)


## Render keys of a tier (common + tier values; a fresh copy).
static func resolve(tier: int) -> Dictionary:
	var c: Dictionary = cfg()
	var r: Dictionary = (c.get("common", {}) as Dictionary).duplicate(true)
	r.merge((c["tiers"][TIERS[clamp_tier(tier)]] as Dictionary).duplicate(true), true)
	r["tier"] = TIERS[clamp_tier(tier)]
	return r
