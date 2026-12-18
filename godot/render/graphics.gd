class_name Graphics
extends RefCounted
## Görev 09 graphics settings (render only): five presets (data/art/graphics.json tiers: minimum, low, medium, high,
## ultra) and Custom (preset values + the player's own overrides). effective() = the player-facing values;
## resolve() turns them into the render keys the engine code reads through ArtDirector.quality_settings()
## (scale, scaleMin, gpuBudget, shadowSplits, terrainLow, decorRange, cover, ...). LIVE keys apply in game at once
## (ArtDirector.apply_live); the rest rebuild the world (scene reload through the hidden slot, save kept).

const TIERS: PackedStringArray = ["minimum", "low", "medium", "high", "ultra"]
const PATH: String = "art/graphics"


static func cfg() -> Dictionary:
	return Data.json(PATH)


## Setting keys in window order.
static func keys() -> Array:
	return cfg()["keys"]


static func key_def(key: String) -> Dictionary:
	for d: Dictionary in keys():
		if str(d["key"]) == key:
			return d
	return {}


static func preset(tier: int) -> Dictionary:
	return (cfg()["tiers"][TIERS[clampi(tier, 0, TIERS.size() - 1)]] as Dictionary).duplicate()


## Player-facing values: the preset of `tier` plus the overrides (Custom).
static func effective(tier: int, overrides: Dictionary) -> Dictionary:
	var e: Dictionary = preset(tier)
	for k: String in overrides:
		if e.has(k):
			e[k] = overrides[k]
	return e


## Old saves / settings: quality 0 Low, 1 Medium, 2 High -> tiers low, medium, high.
static func from_legacy(q: int) -> int:
	return clampi(q, 0, 2) + 1


## Legacy quality class for the older branches (Low 0, Medium 1, High 2): minimum / low 0, medium 1, high / ultra 2.
static func tier_class(tier: int) -> int:
	return [0, 0, 1, 2, 2][clampi(tier, 0, 4)]


## First start: device class by GPU / CPU (graphics.json autoTier rules; Realme 8 class Low, Tab S10 FE class High).
static func auto_tier() -> int:
	var at: Dictionary = cfg().get("autoTier", {})
	var gpu: String = RenderingServer.get_video_adapter_name().to_lower()
	var cores: int = OS.get_processor_count()
	for r: Dictionary in at.get("rules", []):
		var hit: bool = false
		for m: String in r.get("gpu", []):
			if gpu.contains(str(m).to_lower()):
				hit = true
		if hit or (r.has("minCores") and cores >= int(r["minCores"]) and (r.get("gpu", []) as Array).is_empty()):
			return TIERS.find(str(r["tier"]))
	return TIERS.find(str(at.get("default", "medium")))


## Keys whose change needs a world rebuild (shadow on <-> off too: casters are set when the decor is built).
static func needs_reload(old_e: Dictionary, new_e: Dictionary, old_tier: int, new_tier: int) -> PackedStringArray:
	var out: PackedStringArray = []
	if tier_class(old_tier) != tier_class(new_tier):
		out.append("tier")
	for d: Dictionary in keys():
		var k: String = str(d["key"])
		if old_e.get(k) == new_e.get(k):
			continue
		if not bool(d.get("live", false)):
			out.append(k)
		elif k == "shadows" and (str(old_e[k]) == "off") != (str(new_e[k]) == "off"):
			out.append(k)
	return out


## Render keys from the player-facing values (+ the legacy class of the tier).
static func resolve(e: Dictionary, tier: int) -> Dictionary:
	var c: Dictionary = cfg()
	var r: Dictionary = {}
	r["tier"] = TIERS[clampi(tier, 0, 4)]
	r["class"] = tier_class(tier)
	r["scale"] = clampf(float(e["scale"]), 0.33, 1.2)
	r["upscale"] = str(e["upscale"])
	r["scaleMin"] = maxf(0.33, float(r["scale"]) * float(c.get("dynResMinFactor", 0.65))) if bool(e["dynRes"]) else 0.0
	r["gpuBudget"] = 1000.0 / maxf(20.0, float(e["targetFps"])) * float(c.get("dynResBudgetFactor", 0.85))
	r["fpsCap"] = int(e["fpsCap"])
	r["mipBias"] = float((c["texQuality"] as Dictionary)[str(e["texQuality"])])
	r["aniso"] = int(e["aniso"])
	var tq: String = str(e["terrain"])
	var nq: String = str(e["terrainNormals"])
	r["terrainLow"] = tq == "baked"
	r["terrainCheap2"] = tq == "two"
	r["terrainMacro"] = (c["terrainMacro"] as Dictionary).get(tq, [])
	r["fullDominant"] = nq != "off"
	r["terrainDetail"] = 1 if nq == "full" else 0
	var sh: Dictionary = (c["shadows"] as Dictionary)[str(e["shadows"])]
	r["shadowsOn"] = bool(sh["on"])
	r["shadowSplits"] = int(sh["splits"])
	r["shadowSize"] = int(sh["size"])
	r["shadowDistance"] = float(sh["distance"])
	r["shadowBlend"] = bool(sh.get("blend", false))
	r["softShadow"] = int(sh.get("soft", 0))
	r["localShadows"] = int(e["shadowLights"])
	r["decorRange"] = float(e["viewDistance"])
	r["decorDensity"] = float(e["decorDensity"])
	r["rocks"] = minf(1.0, float(e["decorDensity"]))
	r["loadRadius"] = 1 if float(e["viewDistance"]) <= 60.0 else 2
	var g: Dictionary = (c["grass"] as Dictionary)[str(e["grass"])]
	r["cover"] = str(g["cover"])
	r["coverDensity"] = float(g["density"])
	r["clutter"] = float(g["clutter"])
	r["clutterFade"] = g["fade"]
	r["clutterExtra"] = bool(g.get("extra", false))
	var lb: Variant = (c["lodBias"] as Dictionary)[str(e["lodBias"])]
	r["plantLod2"] = float(lb) < 0.0
	r["vegLodDist"] = maxf(0.0, float(lb))
	r["plantNormals"] = tier_class(tier) > 0 and str(e["texQuality"]) != "low"
	r["localLights"] = int(e["localLights"])
	r["reflection"] = (1 if str(e["water"]) == "reflective" else 0) + (1 if bool(e["probes"]) else 0)
	r["particles"] = float(e["particles"])
	r["glow"] = bool(e["glow"])
	r["fog"] = bool(e["fog"])
	r["mist"] = float(c.get("mist", 1.0)) if bool(e["fog"]) else 0.0
	r["colorGrade"] = bool(e["colorGrade"])
	r["maxEnemies"] = int(e["maxEnemies"])
	r["maxCorpses"] = int(e["maxCorpses"])
	r["msaa"] = 2 if str(e["aa"]) == "msaa2" else 0
	r["fxaa"] = str(e["aa"]) == "fxaa"
	r["contactAO"] = true
	r["ssao"] = false
	r["lowMap"] = ""
	return r


## Frame cap choices this screen supports (30 / 60 always, 90 / 120 when the refresh rate reaches them).
static func fps_caps() -> Array:
	var hz: float = DisplayServer.screen_get_refresh_rate()
	var out: Array = [30, 60]
	for f: int in [90, 120]:
		if hz >= float(f) - 1.0:
			out.append(f)
	return out
