class_name DecorMeshes
extends RefCounted
## Model id (Kenney names kept as asset ids in the data) -> render "kind" -> procedural flat-color mesh.
## Several ids share a kind (one MultiMesh per kind and block); the instance color carries the per-id tint.
## Unit: a Kenney model at scale 1 (decor scales in themes.json are ~2.5–4.5).

const TRUNK: Color = Color("#b08a68")
const PINE: Color = Color("#8fb38a")
const LEAF: Color = Color("#a9c98e")
const BUSH: Color = Color("#9cc08a")
const GRASS: Color = Color("#b4cf96")
const STONE: Color = Color("#c9c5bb")
const WOOD: Color = Color("#c9a27c")
const WALL: Color = Color("#efe4cf")
const ROOF: Color = Color("#d99a86")
const RUIN: Color = Color("#bdb4a6")
const WATER_LEAF: Color = Color("#9ccf9a")

static var _cache: Dictionary = {}


## Kind of a model id (render grouping).
static func kind_of(model: String) -> String:
	if model.begins_with("k_tree_pine"):
		return "pine_small" if model.contains("Small") else ("pine_round" if model.contains("Round") else ("pine_tall" if model.contains("Tall") else "pine"))
	if model.begins_with("k_tree_"):
		return "tree_small" if model.contains("small") else "tree"
	if model.begins_with("k_plant_bush"):
		return "bush"
	if model.begins_with("k_grass"):
		return "grass"
	if model.begins_with("k_flower"):
		return "flower"
	if model.begins_with("k_mushroom"):
		return "mushroom"
	if model.begins_with("k_stone_small"):
		return "stone_flat" if model.contains("Flat") else "stone_small"
	if model.begins_with("k_stone"):
		return "stone_large"
	if model.begins_with("k_stump"):
		return "stump"
	if model.begins_with("k_log"):
		return "log"
	if model.begins_with("k_lily"):
		return "lily"
	if model.begins_with("k_house"):
		return "house_ruin" if model.ends_with("_ruin") else "house"
	if model.begins_with("k_fence"):
		return "fence"
	if model.begins_with("k_well"):
		return "well"
	if model.begins_with("k_path_stone"):
		return "path_stone"
	if model.begins_with("k_stall") or model.begins_with("k_cart") or model.begins_with("k_wheel"):
		return "stall"
	if model.begins_with("k_banner"):
		return "banner"
	if model.begins_with("k_lantern"):
		return "pole"
	return "box"


## Per-id tint (multiplied with the kind's vertex colors).
static func tint_of(model: String) -> Color:
	if model.contains("red"):
		return Color("#ffb3b0")
	if model.contains("purple"):
		return Color("#d8c0f0")
	if model.contains("yellow"):
		return Color("#fff0a8")
	if model.contains("tan"):
		return Color("#f0dcc0")
	if model.contains("stone") and model.begins_with("k_house"):
		return Color("#e4e4e8")
	if model.contains("wood") and model.begins_with("k_house"):
		return Color("#f4dcc0")
	if model.contains("green"):
		return Color("#c8f0c0")
	return Color(1, 1, 1)


static func mesh(kind: String) -> ArrayMesh:
	if _cache.has(kind):
		return _cache[kind]
	var k: MeshKit = MeshKit.new()
	match kind:
		"pine", "pine_tall", "pine_small":
			var hs: float = 1.25 if kind == "pine_tall" else (0.7 if kind == "pine_small" else 1.0)
			k.cyl(0.07, 0.05, 0.35 * hs, 5, MeshKit.at(0, 0, 0), TRUNK)
			k.cyl(0.42, 0.0, 0.7 * hs, 7, MeshKit.at(0, 0.25 * hs, 0), PINE)
			k.cyl(0.32, 0.0, 0.6 * hs, 7, MeshKit.at(0, 0.6 * hs, 0), PINE.lightened(0.06))
			k.cyl(0.2, 0.0, 0.45 * hs, 7, MeshKit.at(0, 0.95 * hs, 0), PINE.lightened(0.12))
		"pine_round":
			k.cyl(0.07, 0.05, 0.4, 5, MeshKit.at(0, 0, 0), TRUNK)
			k.ball(0.36, MeshKit.scaled(1, 1.5, 1, 0, 0.85, 0), PINE.lightened(0.05))
		"tree", "tree_small":
			var s: float = 0.7 if kind == "tree_small" else 1.0
			k.cyl(0.09 * s, 0.06 * s, 0.55 * s, 6, MeshKit.at(0, 0, 0), TRUNK)
			k.ball(0.45 * s, MeshKit.at(0, 0.85 * s, 0), LEAF)
			k.ball(0.3 * s, MeshKit.at(0.22 * s, 0.7 * s, 0.1 * s), LEAF.darkened(0.04))
			k.ball(0.28 * s, MeshKit.at(-0.18 * s, 1.05 * s, -0.1 * s), LEAF.lightened(0.06))
		"bush":
			k.ball(0.32, MeshKit.scaled(1, 0.7, 1, 0, 0.18, 0), BUSH)
			k.ball(0.22, MeshKit.scaled(1, 0.7, 1, 0.2, 0.14, 0.1), BUSH.lightened(0.05))
		"grass":
			for i: int in 3:
				var a: float = float(i) * 2.1
				k.cyl(0.035, 0.0, 0.22 + 0.06 * float(i), 3, MeshKit.at(cos(a) * 0.06, 0, sin(a) * 0.06), GRASS)
		"flower":
			k.cyl(0.012, 0.012, 0.18, 3, MeshKit.at(0, 0, 0), GRASS.darkened(0.1))
			k.ball(0.06, MeshKit.at(0, 0.2, 0), Color(1, 1, 1), 5, 3)
		"mushroom":
			k.cyl(0.03, 0.03, 0.1, 5, MeshKit.at(0, 0, 0), Color("#f4ede0"))
			k.ball(0.08, MeshKit.scaled(1, 0.6, 1, 0, 0.11, 0), Color(1, 1, 1), 6, 3)
		"stone_small":
			k.ball(0.14, MeshKit.scaled(1.2, 0.7, 1, 0, 0.05, 0), STONE, 6, 3)
		"stone_flat":
			k.ball(0.16, MeshKit.scaled(1.3, 0.35, 1, 0, 0.02, 0), STONE, 6, 3)
		"stone_large":
			k.ball(0.42, MeshKit.scaled(1.2, 0.8, 1, 0, 0.2, 0), STONE, 7, 4)
			k.ball(0.25, MeshKit.scaled(1, 0.8, 1.1, 0.3, 0.12, 0.15), STONE.darkened(0.04), 6, 3)
		"stump":
			k.cyl(0.16, 0.14, 0.18, 7, MeshKit.at(0, 0, 0), WOOD)
		"log":
			k.cyl(0.13, 0.13, 0.9, 7, MeshKit.rot_z(PI / 2.0, 0.45, 0.13, 0), WOOD)
		"lily":
			k.cyl(0.12, 0.12, 0.01, 7, MeshKit.at(0, 0, 0), WATER_LEAF)
		"house":
			k.box(Vector3(1.0, 0.6, 0.8), MeshKit.at(0, 0.3, 0), WALL)
			k.roof(1.1, 0.9, 0.45, MeshKit.at(0, 0.6, 0), ROOF)
			k.box(Vector3(0.18, 0.32, 0.02), MeshKit.at(0, 0.16, 0.405), WOOD)
		"house_ruin":
			k.box(Vector3(1.0, 0.35, 0.8), MeshKit.at(0, 0.175, 0), RUIN)
			k.box(Vector3(0.5, 0.25, 0.1), MeshKit.rot_z(0.4, 0.2, 0.42, 0.2), WOOD.darkened(0.15))
		"fence":
			k.box(Vector3(1.0, 0.06, 0.05), MeshKit.at(0, 0.22, 0), WOOD)
			k.box(Vector3(0.07, 0.32, 0.07), MeshKit.at(-0.45, 0.16, 0), WOOD)
			k.box(Vector3(0.07, 0.32, 0.07), MeshKit.at(0.45, 0.16, 0), WOOD)
		"well":
			k.cyl(0.32, 0.32, 0.3, 9, MeshKit.at(0, 0, 0), STONE)
			k.cyl(0.25, 0.25, 0.02, 9, MeshKit.at(0, 0.29, 0), Color("#a8d2e6"))
			k.box(Vector3(0.05, 0.6, 0.05), MeshKit.at(-0.3, 0.3, 0), WOOD)
			k.box(Vector3(0.05, 0.6, 0.05), MeshKit.at(0.3, 0.3, 0), WOOD)
			k.roof(0.8, 0.5, 0.25, MeshKit.at(0, 0.6, 0), ROOF)
		"path_stone":
			k.cyl(0.35, 0.35, 0.02, 8, MeshKit.at(0, 0, 0), STONE.lightened(0.05))
		"stall":
			k.box(Vector3(0.8, 0.3, 0.5), MeshKit.at(0, 0.15, 0), WOOD)
			k.roof(0.9, 0.6, 0.2, MeshKit.at(0, 0.55, 0), Color(1, 1, 1))
		"pole", "banner":
			k.cyl(0.03, 0.03, 0.7, 4, MeshKit.at(0, 0, 0), WOOD.darkened(0.1))
			k.box(Vector3(0.12, 0.12, 0.12), MeshKit.at(0, 0.72, 0), Color(1, 1, 1))
		_:
			k.box(Vector3(0.5, 0.5, 0.5), MeshKit.at(0, 0.25, 0), WALL)
	var m: ArrayMesh = k.commit()
	_cache[kind] = m
	return m
