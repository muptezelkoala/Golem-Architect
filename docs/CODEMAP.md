# CODEMAP (otomatik)

`node tools/codemap.mjs` ile üretilir, elle düzenleme. Oryantasyon için önce bunu oku, sonra `grep -n` ve aralıkla oku.
Godot 4.7 (GDScript, statik tip). Autoload: Data, Loc, Save, Sim, Settings (project.godot). sim/ saf mantık (RefCounted, Node yok), render/ görünüm, ui/ dokunmatik, tests/ GUT, debug/ prob ve botlar.
TypeScript sürümü `legacy-ts/` altında donduruldu (etiket `ts-final`); burada listelenmez.

## godot\autoload\data.g/

| dosya | satır | sınıf / fonksiyonlar | açıklama |
|---|---|---|---|
|  | 10 | json | Data autoload: read-only game content from res://data/*.json (owned here since Aşama 26; the TS copy is froze… |

## godot\autoload\loc.g/

| dosya | satır | sınıf / fonksiyonlar | açıklama |
|---|---|---|---|
|  | 18 | set_lang, lang | Loc autoload: language (R23). |

## godot\autoload\save.g/

| dosya | satır | sınıf / fonksiyonlar | açıklama |
|---|---|---|---|
|  | 212 | manual_slots, slots, slot_path, has_any, play_sec, reset_progress +10 | Save autoload (Aşama 24): 1 automatic slot ("auto": entering the village border, at most once per saves.json… |

## godot\autoload\settings.g/

| dosya | satır | sınıf / fonksiyonlar | açıklama |
|---|---|---|---|
|  | 161 | load_file, from_dict, to_dict, graphics, set_tier, set_gfx +7 | Settings autoload (Aşama 24): UI size, quality, camera shake, language, FPS display. |

## godot\autoload\sim.g/

| dosya | satır | sınıf / fonksiyonlar | açıklama |
|---|---|---|---|
|  | 271 | has_world, busy, readable, settle, start_new, command_now +11 | Sim autoload: owns the world (WorldGen + SimWorld) and the fixed 30 Hz clock. |

## godot\bake\terrain_kit.g/

| dosya | satır | sınıf / fonksiyonlar | açıklama |
|---|---|---|---|
|  | 319 | TerrainKit, weight_1d, weight, splat_sample, mean_lin, low_meta +3 | Görev 17 terrain bake kit (offline tools only; excluded from the APK): the per-sample ground splat and Low co… |

## godot\bench\bench.g/

| dosya | satır | sınıf / fonksiyonlar | açıklama |
|---|---|---|---|
|  | 322 | – | In-game bench (Aşama 22; fight mode Aşama 23): real world + golem + N AI enemies (default 32, --enemies N). |

## godot\bench\death_bench.g/

| dosya | satır | sınıf / fonksiyonlar | açıklama |
|---|---|---|---|
|  | 400 | – | Görev 12 death bench (repeatable fight scene; bench only, the sim rules are untouched): the real world, the g… |

## godot\bench\walkthrough.g/

| dosya | satır | sınıf / fonksiyonlar | açıklama |
|---|---|---|---|
|  | 638 | route, decor_family | Walkthrough bench (Aşama 23.8; real gameplay, not the synthetic fight ring): from the NEW-GAME start (normal… |

## godot\debug\bank_a1\revision.g/

| dosya | satır | sınıf / fonksiyonlar | açıklama |
|---|---|---|---|
|  | 200 | angles, surface, pose, strip, nature, save +1 | Revision. |

## godot\debug\bank_a1\study.g/

| dosya | satır | sınıf / fonksiyonlar | açıklama |
|---|---|---|---|
|  | 162 | save, settle, benchmark | Isolated A1 inspection. |

## godot\debug\bridge_a2\kit.g/

| dosya | satır | sınıf / fonksiyonlar | açıklama |
|---|---|---|---|
|  | 158 | read_parts, timber, assemble, materials | Isolated A2 kit. |

## godot\debug\bridge_a2\study.g/

| dosya | satır | sınıf / fonksiyonlar | açıklama |
|---|---|---|---|
|  | 262 | pose, set_hour, check_road, validate, add_rocks, settle +2 | – |

## godot\debug\ground_trial.g/

| dosya | satır | sınıf / fonksiyonlar | açıklama |
|---|---|---|---|
|  | 1224 | – | Aşama 32.2 / 32.2.1 ground texture trial area (debug builds only): `--ground-trial CONFIG.json` (tools/art/gr… |

## godot\debug\map_audit.g/

| dosya | satır | sınıf / fonksiyonlar | açıklama |
|---|---|---|---|
|  | 153 | MapAudit, region, layer_at, run, screen_layers, markdown | World look consistency audit (Aşama 23.8, debug output + tests/test_map_audit.gd): which ground layers and wh… |

## godot\debug\map_audit_run.g/

| dosya | satır | sınıf / fonksiyonlar | açıklama |
|---|---|---|---|
|  | 24 | – | tools/map-audit: builds the starting map, applies the world theme, prints the MapAudit table (MAP_AUDIT lines… |

## godot\debug\material_sheet.g/

| dosya | satır | sınıf / fonksiyonlar | açıklama |
|---|---|---|---|
|  | 189 | – | Material library page + biome test area (Aşama 30.5+31, debug only; `--material-sheet library/biomes [--time… |

## godot\debug\model_sheet.g/

| dosya | satır | sınıf / fonksiyonlar | açıklama |
|---|---|---|---|
|  | 340 | ModelSheet | Model sheet (Aşama 23.6, debug; Aşama 23.8: one model per family, no variant rows): columns = angles (ön, yan… |

## godot\debug\pc_capture.g/

| dosya | satır | sınıf / fonksiyonlar | açıklama |
|---|---|---|---|
|  | 65 | – | PC screenshot + FPS (Windows dev, debug builds only): `--capture OUT.png [SEC]` on the command line (tools/ar… |

## godot\debug\play_bot.g/

| dosya | satır | sınıf / fonksiyonlar | açıklama |
|---|---|---|---|
|  | 467 | PlayBot, make, minute, run, tick | Headless gameplay bot, port of the TS ideal bot (tools/bot/bot.ts, Aşama 26 parity check). |

## godot\debug\shot_probe.g/

| dosya | satır | sınıf / fonksiyonlar | açıklama |
|---|---|---|---|
|  | 150 | road_point | Screenshot setup (Aşama 23.5 art test; debug builds, `--shot bridge/village/camp` in user://bench_request): p… |

## godot\debug\shrub_a4\study.g/

| dosya | satır | sınıf / fonksiyonlar | açıklama |
|---|---|---|---|
|  | 936 | note, tex_bytes, leaf_mat, load_materials, load_mesh, load_shrubs +37 | A4 shrub pilot (Session 03H). |

## godot\debug\smoke_probe.g/

| dosya | satır | sınıf / fonksiyonlar | açıklama |
|---|---|---|---|
|  | 272 | buttons, sig | Device smoke probe (debug builds, `--smoke` in user://bench_request): every 0.5 s prints one `GOLEM_SMOKE {js… |

## godot\debug\thread_stress.g/

| dosya | satır | sınıf / fonksiyonlar | açıklama |
|---|---|---|---|
|  | 177 | – | Sim thread stress test (Aşama 23.7, tools/sim-thread-stress): the same seed and the same bot inputs, run once… |

## godot\debug\tree_a3\rev\study.g/

| dosya | satır | sınıf / fonksiyonlar | açıklama |
|---|---|---|---|
|  | 859 | note, needle_mat, load_materials, load_mesh, load_trees, old_reference +36 | A3 pine revision (Session 03G). |

## godot\debug\tree_a3\study.g/

| dosya | satır | sınıf / fonksiyonlar | açıklama |
|---|---|---|---|
|  | 631 | load_materials, load_trees, old_reference, tree, old_tree, lod_group +20 | A3 pine pilot (Session 03F). |

## godot\main.g/

| dosya | satır | sınıf / fonksiyonlar | açıklama |
|---|---|---|---|
|  | 762 | launch_args, start_quality, start_graphics | Main scene: builds the world (Sim), the views, HUD and touch controls. |

## godot\render\art_assets.g/

| dosya | satır | sınıf / fonksiyonlar | açıklama |
|---|---|---|---|
|  | 267 | ArtAssets, family_of, path, is_pbr, model_mesh, merged +11 | Decor kind -> generated model (Aşama 23.6; render only, colliders and layout unchanged). |

## godot\render\art_director.g/

| dosya | satır | sınıf / fonksiyonlar | açıklama |
|---|---|---|---|
|  | 488 | ArtDirector, ensure_materials, pbr_mat, register, setup, apply_render +9 | Art theme (Aşama 23.5, render only): owns the shared materials (terrain, models, water, golem, enemies), the… |

## godot\render\auto_scale.g/

| dosya | satır | sınıf / fonksiyonlar | açıklama |
|---|---|---|---|
|  | 91 | AutoScale, severe_load, next_scale, warming | Görev 07 dynamic 3D resolution (render only): the measured GPU time of the viewport, averaged over WINDOW s,… |

## godot\render\bridge_kit.g/

| dosya | satır | sınıf / fonksiyonlar | açıklama |
|---|---|---|---|
|  | 158 | read_parts, timber, assemble, materials | A2 oak kit for the generated road network. |

## godot\render\bubbles.g/

| dosya | satır | sınıf / fonksiyonlar | açıklama |
|---|---|---|---|
|  | 121 | Bubbles, line_index, sync | Speech bubbles (Aşama 25, data/bubbles.json; English lines bubble.<kind>.<i>). |

## godot\render\combat_feel.g/

| dosya | satır | sınıf / fonksiyonlar | açıklama |
|---|---|---|---|
|  | 141 | CombatFeel, setup, on_events, kick, step, hitstop_active +3 | Combat feel (Aşama 23.9; render / animation only — reads sim events, never writes the sim, tick timing unchan… |

## godot\render\combat_fx.g/

| dosya | satır | sınıf / fonksiyonlar | açıklama |
|---|---|---|---|
|  | 195 | CombatFxView, setup, on_events, sync | Simple combat effects + ground loot (lootMode ground only) (render only; reads sim events and SimWorld state,… |

## godot\render\cover_scatter.g/

| dosya | satır | sınıf / fonksiyonlar | açıklama |
|---|---|---|---|
|  | 453 | CoverScatter, load_config, validate, atlas_cells, check_cells, make_macro +2 | Aşama 32.3a data-driven ground cover placement (godot/data/art/cover.json), render only, pure and thread-safe… |

## godot\render\cover_world.g/

| dosya | satır | sınıf / fonksiyonlar | açıklama |
|---|---|---|---|
|  | 211 | CoverWorld, chunk_in_area, field, build | Aşama 32.3b-2: the production map's ground cover (render only). |

## godot\render\day_night.g/

| dosya | satır | sınıf / fonksiyonlar | açıklama |
|---|---|---|---|
|  | 290 | DayNight, start_hour, setup, sample, light_angles, apply_now +1 | Day-night cycle (Aşama 23.8; render only, no gameplay effect): time of day drives the one DirectionalLight (s… |

## godot\render\decor_meshes.g/

| dosya | satır | sınıf / fonksiyonlar | açıklama |
|---|---|---|---|
|  | 158 | DecorMeshes, kind_of, tint_of, mesh | Model id (Kenney names kept as asset ids in the data) -> render "kind" -> procedural flat-color mesh. |

## godot\render\enemy_view.g/

| dosya | satır | sınıf / fonksiyonlar | açıklama |
|---|---|---|---|
|  | 341 | EnemyView, create, default_kind, set_camera, prewarm_looks, on_events +2 | Enemy render interface (Aşama 23; swap point for Aşama 23.5 skeletal / VAT animation). |

## godot\render\frame_prof.g/

| dosya | satır | sınıf / fonksiyonlar | açıklama |
|---|---|---|---|
|  | 27 | FrameProf, now, lap, take | Görev 12 (bench only): main-thread cost per item within the current frame, in microseconds. |

## godot\render\fx_timer.g/

| dosya | satır | sınıf / fonksiyonlar | açıklama |
|---|---|---|---|
|  | 30 | FxTimer, trigger, update, active | Render-side effect countdown (hit flash, pulses). |

## godot\render\golem_view.g/

| dosya | satır | sınıf / fonksiyonlar | açıklama |
|---|---|---|---|
|  | 160 | GolemView, on_events, sync, pose | Golem: part model (stone body, head, arms, legs), one MeshInstance per part (swing animation). |

## godot\render\graphics.g/

| dosya | satır | sınıf / fonksiyonlar | açıklama |
|---|---|---|---|
|  | 149 | Graphics, cfg, keys, key_def, preset, effective +6 | Görev 09 graphics settings (render only): five presets (data/art/graphics.json tiers: minimum, low, medium, h… |

## godot\render\ground_clutter.g/

| dosya | satır | sınıf / fonksiyonlar | açıklama |
|---|---|---|---|
|  | 539 | GroundClutter, build, prepare, build_rocks | Ground cover near the camera (Aşama 29, docs/VISUAL_STANDARD.md: ground clutter ≤ 60 triangles a piece), rend… |

## godot\render\ground_layers.g/

| dosya | satır | sınıf / fonksiyonlar | açıklama |
|---|---|---|---|
|  | 354 | GroundLayers, biomes_json, contact_at, settle_at, camp_at, forest_at +8 | Ground layer weights (Aşama 30.5+31: data-driven biomes, godot/data/biomes.json), render only. |

## godot\render\iso_camera.g/

| dosya | satır | sınıf / fonksiyonlar | açıklama |
|---|---|---|---|
|  | 71 | IsoCamera, follow | Game camera locked onto a target. |

## godot\render\mesh_kit.g/

| dosya | satır | sınıf / fonksiyonlar | açıklama |
|---|---|---|---|
|  | 100 | MeshKit, box, cyl, ball, roof, is_empty +6 | Builds one ArrayMesh (single surface, vertex colors) from transformed primitives: one draw call per mesh. |

## godot\render\prewarm.g/

| dosya | satır | sınıf / fonksiyonlar | açıklama |
|---|---|---|---|
|  | 85 | Prewarm, active, focus, step | Loading screen + shader / pipeline pre-warm (Aşama 23.8; walkthrough root cause: the first frames and the fir… |

## godot\render\render_fx.g/

| dosya | satır | sınıf / fonksiyonlar | açıklama |
|---|---|---|---|
|  | 111 | RenderFx, forward_plus, render_cfg, lut_for, add_probes, set_probe_light | Aşama 30.5+31 light / render upgrade helpers (render only; data/art/daynight.json "render", data/art/view.jso… |

## godot\render\scene_lights.g/

| dosya | satır | sınıf / fonksiyonlar | açıklama |
|---|---|---|---|
|  | 315 | SceneLights, setup, refresh, on_events, sync | Fire light (Aşama 23.7; Aşama 27: camp fires, burning village fires, braziers, torches (camps, village gates,… |

## godot\render\skeleton_kit.g/

| dosya | satır | sınıf / fonksiyonlar | açıklama |
|---|---|---|---|
|  | 392 | SkeletonKit, release, config, template, look_path, template_look +18 | Animated skeleton template per enemy type (Aşama 23.5/23.6; render only). |

## godot\render\skinned_enemy_view.g/

| dosya | satır | sınıf / fonksiyonlar | açıklama |
|---|---|---|---|
|  | 85 | SkinnedEnemyView | Enemies as skinned meshes (Aşama 23.5): per enemy a pooled copy of the SkeletonKit template (Skeleton3D + one… |

## godot\render\splat_window.g/

| dosya | satır | sınıf / fonksiyonlar | açıklama |
|---|---|---|---|
|  | 167 | SplatWindow, create, cell_of, slot_of, keys, update +2 | Görev 14: sliding GPU window of the baked ground (splat planes 0-4 + Low colour) for big worlds. |

## godot\render\terrain_bake.g/

| dosya | satır | sınıf / fonksiyonlar | açıklama |
|---|---|---|---|
|  | 293 | TerrainBake, load_for, whole_images, windowed, make_window, plane_count +6 | Aşama 32 baked ground data (tools/terrain/bake_splat.gd → data/terrain/splat.bin, zstd), render only. |

## godot\render\travel_marker.g/

| dosya | satır | sınıf / fonksiyonlar | açıklama |
|---|---|---|---|
|  | 46 | TravelMarker, sync | Destination marker of the map "Go" walk (Aşama 25): a small glowing ring + post at the route's end while the… |

## godot\render\vat_enemy_view.g/

| dosya | satır | sınıf / fonksiyonlar | açıklama |
|---|---|---|---|
|  | 102 | VatEnemyView, prewarm_looks | Enemies as baked-animation MultiMeshes (Aşama 23.5): one MultiMeshInstance3D per look ("enemies_<type>_v<N>",… |

## godot\render\vfx.g/

| dosya | satır | sınıf / fonksiyonlar | açıklama |
|---|---|---|---|
|  | 422 | VfxView, setup, set_ambient, set_sources, emit, alive +5 | Effect particles (Aşama 23.7; render only, reads sim events / world state, never writes them). |

## godot\render\village_view.g/

| dosya | satır | sınıf / fonksiyonlar | açıklama |
|---|---|---|---|
|  | 222 | VillageView, setup, along, sync | Villagers and the named NPCs (Aşama 25; render only, reads the sim). |

## godot\render\villager_view.g/

| dosya | satır | sınıf / fonksiyonlar | açıklama |
|---|---|---|---|
|  | 83 | VillagerView, meshes, pose | Villager rig (Aşama 23.6; render only): parts from assets/gen/models/villager_<variant>.scn (tools/art/make_m… |

## godot\render\world_props.g/

| dosya | satır | sınıf / fonksiyonlar | açıklama |
|---|---|---|---|
|  | 247 | WorldProps, setup, stream, set_village_state, cliff_rocks | Aşama 27 props view (render only, reads WorldGen.props): one MultiMesh per (model, village-state) group, the… |

## godot\render\world_view.g/

| dosya | satır | sınıf / fonksiyonlar | açıklama |
|---|---|---|---|
|  | 1194 | WorldView, setup, set_village_stages, rebuild_art, update_focus, inst_transform +5 | Renders the static world from WorldGen (read only): streamed terrain chunks (built on a worker thread, upload… |

## godot\sim\colliders.g/

| dosya | satır | sınıf / fonksiyonlar | açıklama |
|---|---|---|---|
|  | 53 | Colliders, r3, bake, bridge_rail_boxes, append | Static collision baking, port of src/world/colliders.ts: decor instances + per-model shapes (colliders.json)… |

## godot\sim\combat.g/

| dosya | satır | sınıf / fonksiyonlar | açıklama |
|---|---|---|---|
|  | 254 | Combat, nearest_enemy, refuse_in_zone, apply_attack_command, skill_unlocked, rank_of +6 | Attacks, skills, damage, projectiles (port of src/sim/systems/combat.ts). |

## godot\sim\data_store.g/

| dosya | satır | sınıf / fonksiyonlar | açıklama |
|---|---|---|---|
|  | 18 | DataStore, load_json | Loads res://data/<name>.json into Dictionaries (shared by the Data autoload, tests and tools). |

## godot\sim\dialog_ops.g/

| dosya | satır | sınıf / fonksiyonlar | açıklama |
|---|---|---|---|
|  | 58 | DialogOps, cond_ok, all_ok, resolve, visible_choices | Dialog trees (port of src/sim/dialog.ts, dialogs.json): conditions and routing only. |

## godot\sim\econ_ops.g/

| dosya | satır | sınıf / fonksiyonlar | açıklama |
|---|---|---|---|
|  | 186 | EconOps, sell_price, buy_price, trade_materials, shop_of, restock_in +8 | Economy (port of src/sim/economy.ts + craft.ts; economy.json, skills.json ranks[].cost, recipes.json). |

## godot\sim\enemy_ai.g/

| dosya | satır | sınıf / fonksiyonlar | açıklama |
|---|---|---|---|
|  | 224 | EnemyAI, state_of, ai_system | Data-driven monster brains (port of src/sim/systems/ai.ts). |

## godot\sim\fixed_step.g/

| dosya | satır | sınıf / fonksiyonlar | açıklama |
|---|---|---|---|
|  | 36 | FixedStep, advance, reset | Fixed 30 Hz simulation clock (port of src/game/GameLoop.ts): accumulator, max steps per frame (no spiral of d… |

## godot\sim\golem_stats.g/

| dosya | satır | sınıf / fonksiyonlar | açıklama |
|---|---|---|---|
|  | 26 | GolemStats, compute | computeStats (src/sim/data.ts): limbs.json base + equipped limbs + levels.json perLevel, then caps. |

## godot\sim\i32.g/

| dosya | satır | sınıf / fonksiyonlar | açıklama |
|---|---|---|---|
|  | 37 | I32, imul, to_i32, f_to_u32, js_round | 32-bit integer helpers matching JavaScript semantics (Math.imul, /0, >>>0). |

## godot\sim\inventory_ops.g/

| dosya | satır | sınıf / fonksiyonlar | açıklama |
|---|---|---|---|
|  | 43 | InventoryOps, equip, unequip | Golem screen operations (Aşama 24; port of src/sim/inventory.ts equipFromInventory + unequip + take all pendi… |

## godot\sim\layout.g/

| dosya | satır | sınıf / fonksiyonlar | açıklama |
|---|---|---|---|
|  | 426 | Layout, zones_for, ring_area, keep_index, is_tree_id, generate +1 | World layout generation, port of src/world/layout.ts (generateLayout + villageInstances), same rng draw order. |

## godot\sim\loot.g/

| dosya | satır | sınıf / fonksiyonlar | açıklama |
|---|---|---|---|
|  | 318 | Loot, slots_used, has_free_slot, can_take_material, add_material, add_limb +13 | Drops, ground stacks, gold and the inventory place rule (ports of src/sim/systems/loot.ts, src/sim/inventory.… |

## godot\sim\nav_graph.g/

| dosya | satır | sınıf / fonksiyonlar | açıklama |
|---|---|---|---|
|  | 468 | NavGraph, create, summary_count, get_summary, portal_cells, node_at +2 | Görev 16 hierarchical navigation for big worlds (HPA*-style). |

## godot\sim\nodes_place.g/

| dosya | satır | sınıf / fonksiyonlar | açıklama |
|---|---|---|---|
|  | 104 | NodePlacement, r2, site_problem, place | Gathering node placement, port of placeNodes() in src/sim/nodes.ts (seeded, groups + extra, ids n0..). |

## godot\sim\pathfind.g/

| dosya | satır | sınıf / fonksiyonlar | açıklama |
|---|---|---|---|
|  | 376 | Pathfind, find, job, step | Deterministic A* over the walkable world (Aşama 25, map "Go"). |

## godot\sim\progress_sys.g/

| dosya | satır | sınıf / fonksiyonlar | açıklama |
|---|---|---|---|
|  | 179 | ProgressSys, grant_kill_xp, add_xp, node_type, gather_ticks, regrow_ticks +7 | XP / levels (src/sim/systems/xp.ts), gathering nodes (src/sim/nodes.ts: gather + regrow, yields from w.node_r… |

## godot\sim\props_place.g/

| dosya | satır | sınıf / fonksiyonlar | açıklama |
|---|---|---|---|
|  | 201 | PropsPlace, place | World props (Aşama 27; data/props.json): camp gear (tents, palisades, braziers, Legion banners, crates, barre… |

## godot\sim\quest_sys.g/

| dosya | satır | sınıf / fonksiyonlar | açıklama |
|---|---|---|---|
|  | 306 | QuestSys, log_of, has_flag, add_flag, progress, objective_done +10 | Quests (port of src/sim/quests.ts, quests.json). |

## godot\sim\region_gen.g/

| dosya | satır | sınıf / fonksiyonlar | açıklama |
|---|---|---|---|
|  | 280 | RegionGen, create, set_statics, acquire, release, cached_count +1 | Görev 14: regional world content for big worlds: decor (trees, bushes, rocks, ground plants), gathering nodes… |

## godot\sim\region_residency.g/

| dosya | satır | sınıf / fonksiyonlar | açıklama |
|---|---|---|---|
|  | 53 | RegionResidency, update, is_resident, keys | Görev 12: which region cells (WorldSpace streaming grid) are resident around a point, and what changed. |

## godot\sim\region_save.g/

| dosya | satır | sınıf / fonksiyonlar | açıklama |
|---|---|---|---|
|  | 93 | RegionSave, save, apply | Görev 15 save schema 5: world.regions = the changes of every region cell, loaded or not, keyed "cx,cz" (World… |

## godot\sim\rng.g/

| dosya | satır | sınıf / fonksiyonlar | açıklama |
|---|---|---|---|
|  | 29 | Rng, next_u32, next, range_f | Seeded PRNG (mulberry32), bit-exact with src/sim/rng.ts. |

## godot\sim\save_model.g/

| dosya | satır | sınıf / fonksiyonlar | açıklama |
|---|---|---|---|
|  | 64 | SaveModel, golem_to_dict, apply_golem | Golem progress as plain JSON data (Aşama 23.7: the part of the Aşama 25 save that exists today): level, XP, H… |

## godot\sim\sim_data.g/

| dosya | satır | sınıf / fonksiyonlar | açıklama |
|---|---|---|---|
|  | 167 | SimData, from_loader, balanced_enemies, sec_ticks, xp_to_next, xp_for_kill +5 | Read-only game tables for the sim (src/sim/data.ts): enemies with levels.json enemyBalance, skills, status, l… |

## godot\sim\sim_entity.g/

| dosya | satır | sınıf / fonksiyonlar | açıklama |
|---|---|---|---|
|  | 181 | SimEntity, is_airborne, is_down, is_blind, is_disabled | One simulated body (src/sim/entity.ts): golem, enemy or projectile. |

## godot\sim\sim_math.g/

| dosya | satır | sınıf / fonksiyonlar | açıklama |
|---|---|---|---|
|  | 41 | SimMath, quantize, angle_delta, hyp, hypot | src/sim/math.ts helpers (float64; never Vector2/Vector3 in the sim: those are float32). |

## godot\sim\sim_world.g/

| dosya | satır | sınıf / fonksiyonlar | açıklama |
|---|---|---|---|
|  | 1336 | SimWorld, set_data, seconds_to_ticks, setup, alloc_id, apply_golem_stats +33 | Authoritative game state (port of src/sim/World.ts). |

## godot\sim\static_grid.g/

| dosya | satır | sınıf / fonksiyonlar | açıklama |
|---|---|---|---|
|  | 275 | StaticGrid, count, add_set, remove_set, hits, contact +1 | Static collision for the simulation, port of src/sim/collision.ts StaticGrid (uniform grid over circles/boxes… |

## godot\sim\status_sys.g/

| dosya | satır | sınıf / fonksiyonlar | açıklama |
|---|---|---|---|
|  | 181 | StatusSys, set_airborne, launch, knock_down, blind, blind_heading +2 | Statuses + skill zones (port of src/sim/systems/status.ts; parameters data/status.json). |

## godot\sim\terrain.g/

| dosya | satır | sınıf / fonksiyonlar | açıklama |
|---|---|---|---|
|  | 828 | Terrain, ground_known, has_heightmap, cliff_f, write_cliff_pack, is_cliff +15 | Pure terrain model, port of src/world/terrain.ts (same numbers: polylines in float32 like the TS Float32Array… |

## godot\sim\tile_pack.g/

| dosya | satır | sınıf / fonksiyonlar | açıklama |
|---|---|---|---|
|  | 242 | TilePack, open, forget_all, sample_bytes, side, cell_of +4 | Görev 13: a baked terrain grid (height.bin / splat.bin layout: n x n samples, cell m, origin org) cut into re… |

## godot\sim\tile_store.g/

| dosya | satır | sınıf / fonksiyonlar | açıklama |
|---|---|---|---|
|  | 150 | TileStore, named, all, set_resident_all, reset_all, get_tile +4 | Görev 13: shared, thread-safe cache of per-region-cell terrain tiles (height, splat planes, cliff bits). |

## godot\sim\travel_sys.g/

| dosya | satır | sınıf / fonksiyonlar | açıklama |
|---|---|---|---|
|  | 292 | TravelSys, active, big_world, nav_of, start, cancel +2 | Walk to a map point (Aşama 25): the Travel command asks Pathfind for a route (deterministic, in the sim) and… |

## godot\sim\value_noise.g/

| dosya | satır | sınıf / fonksiyonlar | açıklama |
|---|---|---|---|
|  | 37 | ValueNoise, hash2, hash2f, noise2, smoothstep_js | Deterministic integer-hash value noise, bit-exact with src/world/noise.ts. |

## godot\sim\village_sys.g/

| dosya | satır | sınıf / fonksiyonlar | açıklama |
|---|---|---|---|
|  | 568 | VillageSys, idx, at_least, def_of, raid_id, raid_camp_def +31 | Village state machine (port of src/sim/village.ts, R2/R3; values in villages.json / npcs.json):   invaded --(… |

## godot\sim\world_gen.g/

| dosya | satır | sınıf / fonksiyonlar | açıklama |
|---|---|---|---|
|  | 165 | WorldGen, build, nearest_dry64 | The starting map built from data (port of tools/world/bake.ts for "meadow" + the sim's static setup): terrain… |

## godot\sim\world_space.g/

| dosya | satır | sınıf / fonksiyonlar | açıklama |
|---|---|---|---|
|  | 163 | WorldSpace, from_data, validate, has_id, entry, in_world +12 | Görev 12: the world's coordinate space and persistent ids, read from world.json (size, streaming grid) and re… |

## godot\tests\golden_io.g/

| dosya | satır | sınıf / fonksiyonlar | açıklama |
|---|---|---|---|
|  | 14 | GoldenIO, repo_path, json | Reads repo files outside res:// (docs/golden fixtures) for headless tests (editor/CLI only, not in exports). |

## godot\tests\sim_fixture.g/

| dosya | satır | sınıf / fonksiyonlar | açıklama |
|---|---|---|---|
|  | 45 | SimFixture, data, gen, world, bare_world, golem +1 | Shared test setup: SimData from res://data (cached), the starting-map WorldGen (cached), worlds and golems. |

## godot\tests\test_activation.g/

| dosya | satır | sınıf / fonksiyonlar | açıklama |
|---|---|---|---|
|  | 130 | before_all, test_radii_from_data, test_enter_and_exit_with_hysteresis, test_max_active_cap, test_dormant_timer_runs, test_water_is_not_walkable | Camp activation (R1, activation.json): enter at viewDistance + margin (36 u), exit beyond + hysteresis (44 u)… |

## godot\tests\test_bag_model.g/

| dosya | satır | sınıf / fonksiyonlar | açıklama |
|---|---|---|---|
|  | 98 | before_each, test_rows_limbs_first_by_rarity_then_materials, test_equip_swaps_and_unequip_needs_a_place, test_commands_go_through_the_sim, test_detail_rules, test_sources | Aşama 24 Bag rules: text list (limbs first by rarity in rarity colour, then materials), info strip (limb stat… |

## godot\tests\test_bot_parity.g/

| dosya | satır | sınıf / fonksiyonlar | açıklama |
|---|---|---|---|
|  | 85 | test_a_retake_bot, test_ideal_bot_matches_ts_golden, test_port_rules_report | Aşama 26 parity: the TS ideal bot (tools/bot/bot.ts) ported to Godot (debug/play_bot.gd) plays the starting c… |

## godot\tests\test_cliff_pack.g/

| dosya | satır | sınıf / fonksiyonlar | açıklama |
|---|---|---|---|
|  | 28 | test_baked_cliff_bits_match_computed | Görev 17: the committed cliff bit tiles (data/terrain/cliff_tiles.bin, tools/terrain/tile.gd) are exactly the… |

## godot\tests\test_combat_feel.g/

| dosya | satır | sınıf / fonksiyonlar | açıklama |
|---|---|---|---|
|  | 40 | before_each, test_hitstop_and_shake, test_enemy_reactions | Combat feel (Aşama 23.9; render only): the golem's hit pauses animation clocks (hit-stop), shake decays and c… |

## godot\tests\test_combat_golden.g/

| dosya | satır | sınıf / fonksiyonlar | açıklama |
|---|---|---|---|
|  | 326 | before_all, after_all, test_golden_present, test_duels, test_skills, test_chances +3 | Combat golden (docs/golden/combat.json from tools/dev/combat-golden.ts): the same fixed-seed scenarios run in… |

## godot\tests\test_combat_rules.g/

| dosya | satır | sınıf / fonksiyonlar | açıklama |
|---|---|---|---|
|  | 422 | test_damage_formula_matches_ts, test_kill_gives_xp_and_level_curve, test_ai_notice_chase_attack_leash_return, test_ai_think_rate_flag, test_skill_unlocks_cooldowns_and_ranks, test_slam_airborne_then_down_then_up +9 | Aşama 23 rules: damage formula, AI states + leash, skills / statuses / cooldowns / unlocks, XP curve, loot an… |

## godot\tests\test_cover_scatter.g/

| dosya | satır | sınıf / fonksiyonlar | açıklama |
|---|---|---|---|
|  | 213 | test_config_valid, test_config_errors_reported, test_field_check, test_deterministic_and_seamless, test_profiles_order, test_cell_uv_production_unchanged +4 | Aşama 32.3a: data-driven ground cover (render/cover_scatter.gd + data/art/cover.json) and the metadata atlas… |

## godot\tests\test_day_night.g/

| dosya | satır | sınıf / fonksiyonlar | açıklama |
|---|---|---|---|
|  | 33 | test_cycle_length_and_start, test_curves_interpolate_and_wrap, test_readability_floor | Day-night cycle (Aşama 23.8, render only): 24 min day (10 day / 2 dusk / 10 night / 2 dawn), starts at dusk,… |

## godot\tests\test_econ_quests.g/

| dosya | satır | sınıf / fonksiyonlar | açıklama |
|---|---|---|---|
|  | 243 | test_economy_matches_ts_golden, test_trade_rules_and_restock, test_sell_respects_gold_cap, test_rank_up_costs_gold_and_level, test_q1_chain_and_repair_start, test_reward_that_does_not_fit_waits_in_pending_queue +5 | Aşama 25 items 3-4: economy against the TS golden (docs/golden/economy.json), trade / rank / craft rules, que… |

## godot\tests\test_enemy_view.g/

| dosya | satır | sınıf / fonksiyonlar | açıklama |
|---|---|---|---|
|  | 132 | test_corpse_cap_and_counts, test_animated_views_same_contract, test_vat_bake_rest_frames, test_looks_mixed_per_type, test_visible_crowd_exceeds_even_ultra, test_particle_pool_expiry_and_reuse | EnemyView (render interface): reads the sim only; at most render.json corpse.maxDrawn corpses drawn, newest f… |

## godot\tests\test_fixed_step.g/

| dosya | satır | sınıf / fonksiyonlar | açıklama |
|---|---|---|---|
|  | 46 | test_accumulates_to_ticks, test_alpha_range, test_hitch_is_capped, test_fx_timer_resets_when_paused, test_sim_world_tick_counts | Fixed 30 Hz clock: accumulator, max steps (no spiral of death), interpolation alpha; FxTimer pause reset. |

## godot\tests\test_graphics_settings.g/

| dosya | satır | sınıf / fonksiyonlar | açıklama |
|---|---|---|---|
|  | 120 | before_each, after_each, test_presets_complete_and_ordered, test_legacy_quality_maps_to_tiers, test_store_and_load_custom, test_live_and_reload_split +3 | Görev 09: graphics tiers + Custom (render/graphics.gd, data/art/graphics.json, Settings): stored / loaded val… |

## godot\tests\test_hold_repeat.g/

| dosya | satır | sınıf / fonksiyonlar | açıklama |
|---|---|---|---|
|  | 38 | test_held_actions_after_delay, test_ready_reads_cooldowns | Hold to use (Aşama 23.8): a tap fires once, a held button repeats after HOLD_DELAY whenever its cooldown ends… |

## godot\tests\test_loc.g/

| dosya | satır | sınıf / fonksiyonlar | açıklama |
|---|---|---|---|
|  | 123 | test_every_key_translated, test_missing_turkish_falls_back_to_english, test_default_english_and_switch, test_approved_names, test_no_hardcoded_text_in_ui, test_window_keys_complete | Language (R23): English default, every key has en + tr; approved English names (PORT_SPEC §7). |

## godot\tests\test_loot_direct.g/

| dosya | satır | sınıf / fonksiyonlar | açıklama |
|---|---|---|---|
|  | 154 | test_default_mode_is_direct, test_kill_adds_to_inventory_nothing_on_ground, test_same_drop_events_as_ground_mode, test_full_inventory_queues_then_transfers, test_pending_cap_and_limbs, test_gather_overflow_goes_to_pending_in_direct_mode +1 | Aşama 23.7 loot change (data/port/sim.json lootMode "direct"): kill drops go straight into the killer's inven… |

## godot\tests\test_map_audit.g/

| dosya | satır | sınıf / fonksiyonlar | açıklama |
|---|---|---|---|
|  | 81 | before_all, test_single_theme_and_ground_set, test_every_decor_kind_mapped, test_no_variant_files, test_world_vegetation_surfaces | One world look (Aşama 23.8): every decor kind and gathering node maps to a generated model of an allowed fami… |

## godot\tests\test_map_tiles.g/

| dosya | satır | sınıf / fonksiyonlar | açıklama |
|---|---|---|---|
|  | 87 | test_levels_visible_tiles_and_memory, test_same_picture_from_any_instance_and_budget, test_markers_from_data | Görev 16 tiled map (ui/map_tiles.gd) and marker data (ui/map_markers.gd): level by zoom, only the visible til… |

## godot\tests\test_nav_long.g/

| dosya | satır | sınıf / fonksiyonlar | açıklama |
|---|---|---|---|
|  | 260 | test_cliff_route_with_baked_bits, test_routes_1km_2km_corner_and_detour, test_deterministic_whatever_the_cache, test_walk_1km_over_the_bridge_across_region_borders, test_unreachable_goal_cancel_and_replan, test_sliced_segments_cut_tick_spikes | Görev 16 long-distance navigation (sim/nav_graph.gd + TravelSys segments) on a synthetic 4 x 4 km world with… |

## godot\tests\test_npc_windows.g/

| dosya | satır | sınıf / fonksiyonlar | açıklama |
|---|---|---|---|
|  | 139 | before_each, after_each, test_direct_npcs_open_their_window, test_elder_dialogue_offers_and_accepts_q1, test_trade_window_sells_through_the_sim, test_forge_crafts_when_affordable +3 | Aşama 25 windows: dialogue / forge / trade / training build and act through sim commands; the dialogue walks… |

## godot\tests\test_pathfind.g/

| dosya | satır | sınıf / fonksiyonlar | açıklama |
|---|---|---|---|
|  | 151 | test_route_crosses_the_brook_only_on_the_bridge, test_route_goes_around_houses_and_trees, test_route_is_deterministic, test_unreachable_goal_goes_to_nearest_reachable_point, test_travel_walks_the_golem_to_the_goal, test_input_cancels_travel +1 | Aşama 25 item 5: A* route over the real map (rivers only at the bridge, around trees / houses, deterministic,… |

## godot\tests\test_pbr_assets.g/

| dosya | satır | sınıf / fonksiyonlar | açıklama |
|---|---|---|---|
|  | 133 | before_all, test_family_texture_sets, test_models_load_with_uvs_and_family_materials, test_golem_parts_and_material, test_bridge_kit_matches_world_spans, test_environment_placement_coverage +1 | Aşama 28 PBR pipeline (tools/art/make-pbr): every family has its albedo / normal / ORM set, normal maps are i… |

## godot\tests\test_quality_start.g/

| dosya | satır | sınıf / fonksiyonlar | açıklama |
|---|---|---|---|
|  | 36 | test_plain_start_uses_stored_tier, test_flow_and_bench_args, test_settings_window_reports_failure | Görev 08 / 09: the graphics tier a world starts at (main.gd start_quality). |

## godot\tests\test_region_sleep.g/

| dosya | satır | sınıf / fonksiyonlar | açıklama |
|---|---|---|---|
|  | 239 | test_far_regions_sleep_and_wake_with_the_ticked_states, test_save_close_reopen_keeps_nodes_camps_and_regrow, test_load_order_does_not_change_states, test_cost_does_not_grow_with_far_camps | Görev 15 regional simulation on a synthetic 4 x 4 km world: camps and villages of non-resident regions sleep… |

## godot\tests\test_region_stream.g/

| dosya | satır | sınıf / fonksiyonlar | açıklama |
|---|---|---|---|
|  | 258 | test_cells_are_deterministic_and_order_independent, test_no_doubles_or_gaps_at_cell_borders, test_grid_results_do_not_depend_on_load_order, test_streaming_walk_return_memory_and_collision_continuity, test_same_cell_same_result_whatever_the_path | Görev 14 regional worldgen (sim/region_gen.gd) and streaming (SimWorld region diff -> StaticGrid add/remove,… |

## godot\tests\test_rng.g/

| dosya | satır | sınıf / fonksiyonlar | açıklama |
|---|---|---|---|
|  | 47 | test_golden_present, test_sequences_bit_exact, test_next_is_unit_interval, test_hash_and_noise, test_imul_matches_js | mulberry32 + integer hash noise must be bit-exact with TS (docs/golden/rng.json, tools/dev/world-golden.ts). |

## godot\tests\test_save_slots.g/

| dosya | satır | sınıf / fonksiyonlar | açıklama |
|---|---|---|---|
|  | 126 | before_each, after_each, test_slots, test_save_load_delete_roundtrip, test_continue_is_newest, test_schema1_file_loads +2 | Aşama 24 save slots: 1 automatic + 5 manual; save / load / delete, slot summary, Continue = newest slot, auto… |

## godot\tests\test_splat_window.g/

| dosya | satır | sınıf / fonksiyonlar | açıklama |
|---|---|---|---|
|  | 130 | test_window_reads_the_whole_grid_numbers_across_cell_borders, test_big_world_window_moves_uploads_only_entering_cells | Görev 14 GPU ground streaming (render/splat_window.gd): the sliding window reads exactly the baked splat / Lo… |

## godot\tests\test_terrain_heightmap.g/

| dosya | satır | sınıf / fonksiyonlar | açıklama |
|---|---|---|---|
|  | 107 | before_all, test_loaded_and_bilinear, test_walkable_slope, test_walkable_mask_is_layout, test_splat_bake, test_low_road_and_moss_distribution | Aşama 32 baked terrain (tools/terrain): the sim height comes from data/terrain/height.bin. |

## godot\tests\test_terrain_kit.g/

| dosya | satır | sınıf / fonksiyonlar | açıklama |
|---|---|---|---|
|  | 55 | test_weights_sum_to_one_everywhere, test_blend_of_offset_windows_is_continuous | Görev 17 regional bake blending (godot/bake/terrain_kit.gd): the window weights are a partition of unity (sum… |

## godot\tests\test_terrain_tiles.g/

| dosya | satır | sınıf / fonksiyonlar | açıklama |
|---|---|---|---|
|  | 247 | test_height_tiles_match_whole_file_bit_exact, test_cliff_tiles_match_one_whole_bitmap, test_splat_tiles_match_whole_file, test_cross_return_evict_reload, test_big_world_memory_follows_resident_cells_not_world_size, test_synthetic_tile_edges_are_continuous +2 | Görev 13 regional terrain: region tiles (sim/tile_pack.gd, sim/tile_store.gd) read exactly the numbers of the… |

## godot\tests\test_touch_controls.g/

| dosya | satır | sınıf / fonksiyonlar | açıklama |
|---|---|---|---|
|  | 108 | before_each, after_each, test_fills_viewport_and_rects_on_screen, test_multitouch_stick_and_dodge, test_joystick_attack_and_skill_together, test_hud_caption_inset_only_in_window_mode | Touch controls (Stage 22.1 bug: under a CanvasLayer the anchors never resolved, size stayed 0, so the joystic… |

## godot\tests\test_ui_layout.g/

| dosya | satır | sınıf / fonksiyonlar | açıklama |
|---|---|---|---|
|  | 256 | test_scale_applies_to_every_element, test_editor_moves_resizes_stores, test_settings_shows_one_number, test_bag_columns_do_not_overlap, test_text_contrast, test_windows_fit_every_screen_and_size | UI layout: element sizes / scale (Aşama 30), editor, Bag columns, contrast, windows on 5 screens x 3 sizes. |

## godot\tests\test_ui_windows.g/

| dosya | satır | sınıf / fonksiyonlar | açıklama |
|---|---|---|---|
|  | 91 | before_each, after_each, test_open_pauses_and_hides, test_every_window_builds, test_back_button, test_tab_hit_test +1 | Aşama 24 windows: opening one pauses the sim, hides the HUD and the controls and stops the 3D world; closing… |

## godot\tests\test_village.g/

| dosya | satır | sınıf / fonksiyonlar | açıklama |
|---|---|---|---|
|  | 194 | test_raiders_spawn_and_zone_off, test_cleared_when_every_raider_dies_then_repair_stages, test_npcs_unlock_by_state_and_stage, test_workshop_closed_while_invaded, test_zone_blocks_enemy_damage_and_combat_after_cleared, test_respawn_rule_follows_state +3 | Aşama 25 item 1: village state machine, raiders, zones, NPC unlocks, spawn rule, save round trip. |

## godot\tests\test_world_golden.g/

| dosya | satır | sınıf / fonksiyonlar | açıklama |
|---|---|---|---|
|  | 298 | test_world_golden, test_retake_world | World generation equals docs/golden/world.json (tolerance 1e-4). |

## godot\tests\test_world_space.g/

| dosya | satır | sınıf / fonksiyonlar | açıklama |
|---|---|---|---|
|  | 119 | test_default_world_is_valid_and_matches_world_json, test_cell_keys_round_trip_and_are_stable, test_regions_ids_and_validation, test_big_world_never_loads_whole, test_residency_hysteresis_and_determinism, test_sim_tracks_resident_regions_around_the_player +1 | Görev 12: big-world foundation. |

## godot\ui\bag_model.g/

| dosya | satır | sınıf / fonksiyonlar | açıklama |
|---|---|---|---|
|  | 93 | BagModel, rows, limb_stats, equip_diff, sources, fmt | Bag list / detail rules (Aşama 24, TS-approved): a text list without pictures, "Name ... |

## godot\ui\damage_numbers.g/

| dosya | satır | sınıf / fonksiyonlar | açıklama |
|---|---|---|---|
|  | 145 | DamageNumbers, setup, font_for, on_events, sync | Floating damage / heal / XP numbers: a fixed pool of Labels (no allocation in play), projected from the world… |

## godot\ui\game_ui.g/

| dosya | satır | sınıf / fonksiyonlar | açıklama |
|---|---|---|---|
|  | 519 | GameUi, bar, pause_button, is_open, hit_test, open +10 | Windows (Aşama 24, TS-approved UI): bottom tab bar between the joystick and the skill buttons (Map, Bag, Ques… |

## godot\ui\golem_preview.g/

| dosya | satır | sınıf / fonksiyonlar | açıklama |
|---|---|---|---|
|  | 86 | GolemPreview | Golem on its own small 3D stage (Aşama 24: Bag preview, main menu background): own World3D, one key light + a… |

## godot\ui\hints.g/

| dosya | satır | sınıf / fonksiyonlar | açıklama |
|---|---|---|---|
|  | 55 | Hints, material_sources, node_sources, source_line | Quest hints (TS src/sim/hints.ts, Aşama 26 parity): where a material comes from, for the dialogue "missing" b… |

## godot\ui\hold_repeat.g/

| dosya | satır | sınıf / fonksiyonlar | açıklama |
|---|---|---|---|
|  | 19 | HoldRepeat, attack_ready, dodge_ready, skill_ready | Hold to use (Aşama 23.8): when a held button may fire again (pure reads of the player entity; the sim still v… |

## godot\ui\hud.g/

| dosya | satır | sınıf / fonksiyonlar | açıklama |
|---|---|---|---|
|  | 148 | Hud, set_state, top_inset, is_windowed, hp_rect, xp_rect +1 | Top-left HUD: level badge, HP bar with the XP bar directly under it (same size, orange fill, white text), pen… |

## godot\ui\loot_toast.g/

| dosya | satır | sınıf / fonksiyonlar | açıklama |
|---|---|---|---|
|  | 123 | LootToast, place, on_events, tick | Loot notification (Aşama 23.7, lootMode direct): small, short-lived text lines, no icon: "+2 Bone"; a limb sh… |

## godot\ui\main_menu.g/

| dosya | satır | sınıf / fonksiyonlar | açıklama |
|---|---|---|---|
|  | 77 | MainMenu | Main menu (Aşama 24): the golem on a dark stage in the background (drag to turn), Continue (newest slot), New… |

## godot\ui\map_markers.g/

| dosya | satır | sınıf / fonksiyonlar | açıklama |
|---|---|---|---|
|  | 51 | MapMarkers, collect | Görev 16 map marker layer (data only, drawn by WinMap with data/port/ui.json mapMarkers styles):   settlement… |

## godot\ui\map_tiles.g/

| dosya | satır | sınıf / fonksiyonlar | açıklama |
|---|---|---|---|
|  | 183 | MapTiles, create, tile_m, level_for, key, visible +5 | Görev 16 tiled world map: a quadtree of PX x PX terrain pictures (hill-shaded ground, water, roads: the colou… |

## godot\ui\notice.g/

| dosya | satır | sınıf / fonksiyonlar | açıklama |
|---|---|---|---|
|  | 124 | Notice, place, tracker_font, notice_font, push, tick +1 | Village / quest announcements (Aşama 25): one centered line at a time (queued, 3 s each), plus the small ques… |

## godot\ui\stick_math.g/

| dosya | satır | sınıf / fonksiyonlar | açıklama |
|---|---|---|---|
|  | 31 | StickMath, to_world | Stick (screen space, y up) -> world MoveDir for the isometric camera (port of TouchInput.update): same on-scr… |

## godot\ui\touch_controls.g/

| dosya | satır | sınıf / fonksiyonlar | açıklama |
|---|---|---|---|
|  | 319 | TouchControls, release_all, held_actions, hold_button, set_state, joystick_rect +4 | Touch-only controls (rule 5): fixed virtual joystick (bottom left); bottom right: attack (big), dodge beside… |

## godot\ui\ui_editor.g/

| dosya | satır | sınıf / fonksiyonlar | açıklama |
|---|---|---|---|
|  | 253 | UiEditor, pick, valid, move_to, set_el_scale, select +2 | Aşama 30 UI editor (Settings -> Edit layout): the game stays paused with the HUD and controls visible; every… |

## godot\ui\ui_kit.g/

| dosya | satır | sınıf / fonksiyonlar | açıklama |
|---|---|---|---|
|  | 97 | UiKit, button, row, scroll, panel, confirm | Small builders for the windows (Aşama 24): buttons at touch size, rows, a modal confirm box, a scroll list. |

## godot\ui\ui_layout.g/

| dosya | satır | sınıf / fonksiyonlar | açıklama |
|---|---|---|---|
|  | 305 | UiLayout, cfg, base_u, margin, top_inset, default_centers +6 | Aşama 30: one layout for every in-game UI element, from the measurement table data/port/ui.json "layout". |

## godot\ui\ui_theme.g/

| dosya | satır | sınıf / fonksiyonlar | açıklama |
|---|---|---|---|
|  | 243 | UiTheme, tex, frame, k_for, dp_px, touch_for +14 | Window visual language (Aşama 24, TS-approved UI): dark minimal opaque panels, small readable type (body 13,… |

## godot\ui\win_bag.g/

| dosya | satır | sınıf / fonksiyonlar | açıklama |
|---|---|---|---|
|  | 240 | BagWindow, build, detail | Bag (Aşama 24, TS-approved): left a large golem preview (drag to turn) with the 6 limb slots and a narrow sta… |

## godot\ui\win_codex.g/

| dosya | satır | sınıf / fonksiyonlar | açıklama |
|---|---|---|---|
|  | 61 | CodexWindow, build | Codex (Aşama 24): enemies met (kills, what they drop) and loot found (count, where it comes from). |

## godot\ui\win_craft.g/

| dosya | satır | sınıf / fonksiyonlar | açıklama |
|---|---|---|---|
|  | 73 | CraftWindow, build | Forge (Aşama 25): every recipe (recipes.json) as a list row, name left and cost right, rarity colour; the rec… |

## godot\ui\win_dialog.g/

| dosya | satır | sınıf / fonksiyonlar | açıklama |
|---|---|---|---|
|  | 139 | DialogWindow, build, finish, typing | Dialogue (Aşama 25; Aşama 27: in-world talk panel at the bottom of the screen, GameUi._build_dialog): speaker… |

## godot\ui\win_intro.g/

| dosya | satır | sınıf / fonksiyonlar | açıklama |
|---|---|---|---|
|  | 69 | IntroWindow, build | Opening story (TS R11 intro, Aşama 26 parity): data/intro.json pages shown in order on the first new game (Se… |

## godot\ui\win_lists.g/

| dosya | satır | sınıf / fonksiyonlar | açıklama |
|---|---|---|---|
|  | 21 | WinLists, card, column | Shared layout for the text windows (Quests, Codex, Skills): a scrolling column of cards. |

## godot\ui\win_map.g/

| dosya | satır | sınıf / fonksiyonlar | açıklama |
|---|---|---|---|
|  | 380 | MapWindow, build, map_tiles, view_rect, to_map, to_world +3 | Map (Aşama 24, TS-approved): drawn from world data (terrain heights, river / pond, roads; render-side image m… |

## godot\ui\win_master.g/

| dosya | satır | sınıf / fonksiyonlar | açıklama |
|---|---|---|---|
|  | 78 | MasterWindow, build | Training (Aşama 25): the four skills as rows (name left; next rank, cost right). |

## godot\ui\win_pause.g/

| dosya | satır | sınıf / fonksiyonlar | açıklama |
|---|---|---|---|
|  | 26 | PauseWindow, build | Pause (Aşama 24): Resume, Save, Load, Settings, Main Menu (confirm: progress since the last save is lost). |

## godot\ui\win_quests.g/

| dosya | satır | sınıf / fonksiyonlar | açıklama |
|---|---|---|---|
|  | 88 | QuestsWindow, build, rewards | Quests (Aşama 25): active (objectives with progress, ready ones say who takes the hand-in), available (the gi… |

## godot\ui\win_saves.g/

| dosya | satır | sınıf / fonksiyonlar | açıklama |
|---|---|---|---|
|  | 81 | SavesWindow, build, describe | Save / Load (Aşama 24): the automatic slot + 5 manual slots with a summary (level, play time, date, village s… |

## godot\ui\win_settings.g/

| dosya | satır | sınıf / fonksiyonlar | açıklama |
|---|---|---|---|
|  | 234 | SettingsWindow, build, reload_world, switch_quality | Settings (Aşama 24): UI size 80–120 %, quality Low / Medium / High (a change in game reloads the world throug… |

## godot\ui\win_skills.g/

| dosya | satır | sınıf / fonksiyonlar | açıklama |
|---|---|---|---|
|  | 33 | SkillsWindow, build | Skills (Aşama 24): the four skills with rank, unlock level, cooldown at the current rank and a short text. |

## godot\ui\win_trade.g/

| dosya | satır | sınıf / fonksiyonlar | açıklama |
|---|---|---|---|
|  | 102 | TradeWindow, build | Trade (Aşama 25): Buy / Sell toggle, one row per trade material (name left; price, stock or carried right), a… |

## tools\art\artkit.g/

| dosya | satır | açıklama |
|---|---|---|
|  | 340 | Shared generator library for tools/art/*.gd (Aşama 23.6). No randomness: every shape and texture comes from t… |

## tools\art\blender\__pycache__\bank.cpython-313.py/

| dosya | satır | açıklama |
|---|---|---|
|  | 153 | – |

## tools\art\blender\__pycache__\environment.cpython-313.py/

| dosya | satır | açıklama |
|---|---|---|
|  | 234 | – |

## tools\art\blender\__pycache__\pbrkit.cpython-313.py/

| dosya | satır | açıklama |
|---|---|---|
|  | 277 | �C�%�'�"� |

## tools\art\blender\__pycache__\pbrkit.cpython-314.py/

| dosya | satır | açıklama |
|---|---|---|
|  | 275 | �C�%�'�"� |

## tools\art\blender\bank.p/

| dosya | satır | açıklama |
|---|---|---|
|  | 274 | – |

## tools\art\blender\bank_revision.p/

| dosya | satır | açıklama |
|---|---|---|
|  | 279 | – |

## tools\art\blender\bank_source.jso/

| dosya | satır | açıklama |
|---|---|---|
|  | 28 | – |

## tools\art\blender\bridge.p/

| dosya | satır | açıklama |
|---|---|---|
|  | 167 | – |

## tools\art\blender\cart.p/

| dosya | satır | açıklama |
|---|---|---|
|  | 148 | – |

## tools\art\blender\environment.p/

| dosya | satır | açıklama |
|---|---|---|
|  | 404 | – |

## tools\art\blender\golem.p/

| dosya | satır | açıklama |
|---|---|---|
|  | 275 | Blocks per part: (centre, size, top=(sx,sz), front=(sx,sy), rot=(x,y,z) degrees, tone index). |

## tools\art\blender\ground.p/

| dosya | satır | açıklama |
|---|---|---|
|  | 554 | ---------------------------------------------------------------- layers |

## tools\art\blender\pbrkit.p/

| dosya | satır | açıklama |
|---|---|---|
|  | 590 | ---------------------------------------------------------------- textures (numpy, tileable) |

## tools\art\blender\pine.p/

| dosya | satır | açıklama |
|---|---|---|
|  | 1139 | ------------------------------------------------------------------ needle atlas (2 x 2 cells, drawn in numpy) |

## tools\art\blender\pine_rev.p/

| dosya | satır | açıklama |
|---|---|---|
|  | 1262 | ------------------------------------------------------------------ needle atlas (2 x 2 cells, drawn in numpy) |

## tools\art\blender\rocks.p/

| dosya | satır | açıklama |
|---|---|---|
|  | 147 | – |

## tools\art\blender\ruins.p/

| dosya | satır | açıklama |
|---|---|---|
|  | 283 | – |

## tools\art\blender\shrub.p/

| dosya | satır | açıklama |
|---|---|---|
|  | 1239 | ------------------------------------------------------------------ leaf atlas (2 x 2 cells, drawn in numpy) |

## tools\art\blender\textures.p/

| dosya | satır | açıklama |
|---|---|---|
|  | 266 | props_trim strips in Blender UV space (v from the bottom); tools/art/blender/*.py map parts into them. |

## tools\art\blender\village.p/

| dosya | satır | açıklama |
|---|---|---|
|  | 292 | Eave, roof rise, limewash, weathered split shingles, chimney side. |

## tools\art\cover\cover_r0.jso/

| dosya | satır | açıklama |
|---|---|---|
|  | 580 | – |

## tools\art\cover\cover_r1.jso/

| dosya | satır | açıklama |
|---|---|---|
|  | 634 | – |

## tools\art\cover\cover_r1_mix2.jso/

| dosya | satır | açıklama |
|---|---|---|
|  | 634 | – |

## tools\art\cover\cover_r2.jso/

| dosya | satır | açıklama |
|---|---|---|
|  | 634 | – |

## tools\art\cover\make-atla/

| dosya | satır | açıklama |
|---|---|---|
|  | 11 | Aşama 32.3b-1: build a cover atlas from tools/art/cover/spec_NAME.json into the cover cache (Blender, CPU Cyc… |

## tools\art\cover\make_configs.p/

| dosya | satır | açıklama |
|---|---|---|
|  | 186 | 32.3a production schema (R0), kept here since 32.3b-2 replaced godot/data/art/cover.json with the production… |

## tools\art\cover\od-diff.g/

| dosya | satır | açıklama |
|---|---|---|
|  | 24 | Aşama 32.3b-1: overdraw frames vs the no-cover V0 frame (same camera): share of the screen where cover quads… |

## tools\art\cover\perf-ma/

| dosya | satır | açıklama |
|---|---|---|
|  | 16 | Aşama 32.3b-2: PC performance of the production map cover (real map spots, game camera, vsync off), REPS roun… |

## tools\art\cover\perf-media/

| dosya | satır | açıklama |
|---|---|---|
|  | 21 | – |

## tools\art\cover\perf-p/

| dosya | satır | açıklama |
|---|---|---|
|  | 26 | Aşama 32.3b-1: PC GPU/CPU comparison of the cover revisions on N-4 (tools/art/cover-n4 runs, vsync off), REPS… |

## tools\art\cover\spec_prod.jso/

| dosya | satır | açıklama |
|---|---|---|
|  | 247 | – |

## tools\art\cover\spec_r1.jso/

| dosya | satır | açıklama |
|---|---|---|
|  | 244 | – |

## tools\art\cover\walk-devic/

| dosya | satır | açıklama |
|---|---|---|
|  | 20 | Aşama 32.3b-2: Realme 8 route FPS (tools/walkthrough, day) for the installed APK. REPS rounds; each round run… |

## tools\art\cover-devic/

| dosya | satır | açıklama |
|---|---|---|
|  | 107 | Aşama 32.3a: N-4 natural area + data-driven ground cover on a phone (debug APK; debug/ground_trial.gd, same s… |

## tools\art\cover-impor/

| dosya | satır | açıklama |
|---|---|---|
|  | 17 | Aşama 32.3b-1: put a candidate cover atlas (cover cache) into godot/debug/cover_import/ with the production a… |

## tools\art\cover-lineu/

| dosya | satır | açıklama |
|---|---|---|
|  | 33 | Aşama 32.3a candidate rows (debug/ground_trial.gd lineup): one frame per group at game distance (camera B) an… |

## tools\art\cover-n/

| dosya | satır | açıklama |
|---|---|---|
|  | 16 | Aşama 32.3a: N-4 natural area with data-driven ground cover (godot/data/art/cover.json via render/cover_scatt… |

## tools\art\cover-vis.g/

| dosya | satır | açıklama |
|---|---|---|
|  | 105 | Aşama 32.3a cover visibility analysis (headless, CPU only; atlas from tools/terrain/cover_cards.py, cache out… |

## tools\art\device-sho/

| dosya | satır | açıklama |
|---|---|---|
|  | 38 | Tablet screenshot of the Godot debug APK, full screen (Aşama 23.5 art test). |

## tools\art\ground-tria/

| dosya | satır | açıklama |
|---|---|---|
|  | 99 | Aşama 32.2 / 32.2.1: ground texture frames in the debug trial area (debug/ground_trial.gd), real GPU (PC, deb… |

## tools\art\img.g/

| dosya | satır | açıklama |
|---|---|---|
|  | 106 | Image helper (Aşama 30.5+31): PNG -> JPG (scaled), side-by-side strips. |

## tools\art\make-al/

| dosya | satır | açıklama |
|---|---|---|
|  | 14 | Regenerate every generated asset (Aşama 23.6/23.7): textures, vfx atlas, world models, golem, enemy looks |

## tools\art\make-pb/

| dosya | satır | açıklama |
|---|---|---|
|  | 72 | Single steps or all legacy steps. The isolated bank pilot is opt-in only. |

## tools\art\make_icons.g/

| dosya | satır | açıklama |
|---|---|---|
|  | 304 | Tab icons (Aşama 25), drawn procedurally, seeded and reproducible (no ready-made art; replaces the Phosphor s… |

## tools\art\make_models.g/

| dosya | satır | açıklama |
|---|---|---|
|  | 888 | World model families (Aşama 23.6), seeded and reproducible. Aşama 23.8: ONE model per name (one dark language; |

## tools\art\make_props.g/

| dosya | satır | açıklama |
|---|---|---|
|  | 596 | Aşama 27 props and landmark models (seeded, reproducible; same Kit / vertex-colour language as make_models.gd… |

## tools\art\make_skeleton.g/

| dosya | satır | açıklama |
|---|---|---|
|  | 976 | Modular procedural skeleton warriors (Aşama 23.5 base, 23.6 variants, Aşama 23.7 modular), reproducible (no |

## tools\art\make_textures.g/

| dosya | satır | açıklama |
|---|---|---|
|  | 135 | Procedural textures (Aşama 23.6; one ground set since Aşama 23.8), seeded and tileable, 512 px: |

## tools\art\make_ui.g/

| dosya | satır | açıklama |
|---|---|---|
|  | 338 | UI skin (Aşama 27), drawn procedurally, seeded and reproducible (no ready-made art): |

## tools\art\make_vfx.g/

| dosya | satır | açıklama |
|---|---|---|
|  | 148 | Effect sprite atlas (Aşama 23.7), seeded: godot --headless --path godot -s "$PWD/tools/art/make_vfx.gd" |

## tools\art\n4-compar/

| dosya | satır | açıklama |
|---|---|---|
|  | 18 | Aşama 32.2.1 (user decision 2026-12-14): N-4 natural trial area = the shared before/after comparison scene of… |

## tools\art\pbr-import.mj/

| dosya | satır | açıklama |
|---|---|---|
|  | 66 | Import settings for the PBR pipeline textures (Aşama 28; run by tools/art/make-pbr): |

## tools\art\pc-sho/

| dosya | satır | açıklama |
|---|---|---|
|  | 41 | PC screenshots with the real GPU (Windows dev; Godot editor binary runs the project windowed, debug build). |

## tools\art\ref-stat/

| dosya | satır | açıklama |
|---|---|---|
|  | 20 | Aşama 31.1: reference measurement (img.gd stats) of game frames vs ~/golem-ref/ref1.png (not in the repo). |

## tools\art\stage-shot/

| dosya | satır | açıklama |
|---|---|---|
|  | 32 | Fixed before/after camera set (Aşama 30.5+31): bridge, camp, village, wild, waterside; game distance + close-… |

## tools\art\test-bank-pipelin/

| dosya | satır | açıklama |
|---|---|---|
|  | 67 | Hermetic path, failure and stamp checks. No real Blender tasks. |

## tools\assets\__pycache__\process.cpython-313.py/

| dosya | satır | açıklama |
|---|---|---|
|  | 112 | – |

## tools\assets\candidates-32.2.jso/

| dosya | satır | açıklama |
|---|---|---|
|  | 509 | – |

## tools\assets\candidates-32.3a.jso/

| dosya | satır | açıklama |
|---|---|---|
|  | 367 | – |

## tools\assets\candidates.p/

| dosya | satır | açıklama |
|---|---|---|
|  | 63 | – |

## tools\assets\credits.p/

| dosya | satır | açıklama |
|---|---|---|
|  | 19 | – |

## tools\assets\fetch.s/

| dosya | satır | açıklama |
|---|---|---|
|  | 39 | Aşama 30.5+31: download the material library sources (tools/assets/sources.json) into the cache outside git a… |

## tools\assets\grade.jso/

| dosya | satır | açıklama |
|---|---|---|
|  | 246 | – |

## tools\assets\process.p/

| dosya | satır | açıklama |
|---|---|---|
|  | 205 | – |

## tools\assets\resolve.p/

| dosya | satır | açıklama |
|---|---|---|
|  | 163 | name, group, source, asset id, note (why / how it is used) |

## tools\assets\sources-cand-32.3a.jso/

| dosya | satır | açıklama |
|---|---|---|
|  | 1058 | – |

## tools\assets\sources.jso/

| dosya | satır | açıklama |
|---|---|---|
|  | 1462 | – |

## tools\blender\export_glb_example.p/

| dosya | satır | açıklama |
|---|---|---|
|  | 64 | – |

## tools\codemap.mj/

| dosya | satır | açıklama |
|---|---|---|
|  | 48 | node tools/codemap.mjs: writes docs/CODEMAP.md for the Godot game (Aşama 26: the TS sources moved to legacy-t… |

## tools\death-benc/

| dosya | satır | açıklama |
|---|---|---|
|  | 38 | Görev 12 death bench on the device (bench/death_bench.gd): repeatable fight scene, scenarios a (one by one), |

## tools\device-smok/

| dosya | satır | açıklama |
|---|---|---|
|  | 176 | Device input smoke test (Godot debug APK; Aşama 22.1, extended in Aşama 23): install, launch with --smoke |

## tools\godot-chec/

| dosya | satır | açıklama |
|---|---|---|
|  | 85 | Godot checks (Aşama 22). Short summary on screen, full output in logs/godot-*.log. |

## tools\map-audi/

| dosya | satır | açıklama |
|---|---|---|
|  | 13 | World look consistency audit (Aşama 23.8): ground layer and model per region of the starting map |

## tools\pc-godo/

| dosya | satır | açıklama |
|---|---|---|
|  | 19 | Common launcher of every windowed Godot run of the PC test tools (pc-shot, ground-trial -> cover-n4 / n4-comp… |

## tools\quality-flo/

| dosya | satır | açıklama |
|---|---|---|
|  | 41 | In-game quality change test (Görev 08 H1): plain start (smoke saves), Settings window -> quality button tap -… |

## tools\setup-env-windows.s/

| dosya | satır | açıklama |
|---|---|---|
|  | 118 | Golem Architect geliştirme ortamı: Windows (Git Bash). tools/setup-env.sh Windows'ta buraya yönlendirir; tabl… |

## tools\setup-env.s/

| dosya | satır | açıklama |
|---|---|---|
|  | 146 | Golem Architect geliştirme ortamı (tablet: Termux → proot Ubuntu, aarch64). Tek komut: bash tools/setup-env.sh |

## tools\sim-thread-stres/

| dosya | satır | açıklama |
|---|---|---|
|  | 25 | Sim thread stress test (Aşama 23.7; Aşama 26 summary): same seed + bot inputs, synchronous vs worker-thread t… |

## tools\terrain\.cache\base.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 6842 | ľ�nȾ��̾��ѾV~־P�۾t�����\�o����L���� ����Ӡ�Ci	��&�-��r�����i��������o�a� �(�"��$�\h%��&���'�… |

## tools\terrain\.cache\erode.ex/

| dosya | satır | açıklama |
|---|---|---|
|  | 161 | – |

## tools\terrain\.cache\fields.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 9266 | <yO>6%�>:��>l��>��>���>ܸ>s=�>*��>%?�L?�?�c?VP�>d8�>��>X˶>�ۣ>���>Ug>a�?>wC4>��:>�O>��G>�7>�y%>�%!… |

## tools\terrain\.cache\height.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 4496 | ľ�nȾ��̾��ѾV~־P�۾t�����\�o����L���� ����Ӡ�Ci	��&�-��r�����i��������o�a� �(�"��$�\h%��&���'�… |

## tools\terrain\.cache\measure.g/

| dosya | satır | açıklama |
|---|---|---|
|  | 10 | – |

## tools\terrain\.cache\regional\chk\a\cliff_tiles.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 3 | – |

## tools\terrain\.cache\regional\chk\a\height_tiles.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 8305 | ���jKŬpY�@�����5a�Օ�µ=Z����j�`�v>����/�7�o�P�P����ӻ�F�Uܤ�" |

## tools\terrain\.cache\regional\chk\a\low_lb_tiles.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 2479 | ���S��d�k�}� |

## tools\terrain\.cache\regional\chk\a\low_meta.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 691 | Ͽ�su�J YþG���<=ߴӌ}d�C�_ڗ�����Z��kzP��#�]�#��� |

## tools\terrain\.cache\regional\chk\a\low_tiles.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 2479 | ���S��d�k�}� |

## tools\terrain\.cache\regional\chk\a\splat_tiles.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 18265 | ]�F]D��������c��q���c�h�h�JȮRȭ�ȥ�j͸���4;�RmB�,�&������n�J�'��F��R`����t�g:�5��/N���s�?	�g؇�3�����… |

## tools\terrain\.cache\regional\chk\a\win\f_12_12.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 8738 | >��="�=-��=��=(�=                                                                                        … |

## tools\terrain\.cache\regional\chk\a\win\f_12_13.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 8742 | ?@� ?��?F�?G��>��C>    Ι�>��?�E?4�?;,?4�?T?�?q�!?ʱ#?$�"?��?��?��>�4�>S	�>P/�>ի�>dH�>�g>��@>G&… |

## tools\terrain\.cache\regional\chk\a\win\f_12_14.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 8788 | ?��?!_?6? |

## tools\terrain\.cache\regional\chk\a\win\f_13_12.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 8700 | ?x?.�?[�?+I�>L�>��>* |

## tools\terrain\.cache\regional\chk\a\win\f_13_13.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 8651 | E?�:?@	-?M�?d�?��?��?��?T-�>B�>��>�U�>v��>V8�>�J�>俈>P�>                                             … |

## tools\terrain\.cache\regional\chk\a\win\f_13_14.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 8569 | �>J�>���>&s�>            �&�=C��>�t?��'?P�/?�:+?ɛ ?$?H�? ��>f��>��>x��>�5�>J̔>~��>��>���>�ʔ>V��>_�>�Л… |

## tools\terrain\.cache\regional\chk\a\win\f_14_12.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 8669 | >>r>                                        <r�=wT�>�j?�:J?L�`?�q? |

## tools\terrain\.cache\regional\chk\a\win\f_14_13.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 8626 | ?��7?��N?`�n?  �?  �?  �?  �?ԝb?'�?:��>=                                                                 … |

## tools\terrain\.cache\regional\chk\a\win\f_14_14.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 8595 | t=��=�ʬ=1m�=� >��=��;                                                            �y�=Y�>�,�>@�y>�#b=     … |

## tools\terrain\.cache\regional\chk\a\win\h_12_12.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 2670 | ���2�B�B�$S�}�c�e�s�ׁ����]u��ܚ�-��}��b������"�žξ��׾Ғྙ����Ο��<b�����*��t�Z��z���!��0&���*��… |

## tools\terrain\.cache\regional\chk\a\win\h_12_13.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 2700 | Z����(\��4c |

## tools\terrain\.cache\regional\chk\a\win\h_12_14.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 2938 | �=�����������sܽZ�Ľx���X���d����K� ��(�˼P�`��WF�(z<tH=��C=�Gz=�=���=���=��=x |

## tools\terrain\.cache\regional\chk\a\win\h_13_12.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 2857 | b��ze��i�z}l�{�o���r��}u�J�x���{����.��2ӂ�������T���zP��J䊿\s�����A���bl���#��&政�����d��\���Ǜ�Ɲ�� ���… |

## tools\terrain\.cache\regional\chk\a\win\h_13_13.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 2759 | ���'�d�,�A2���7��l<��@�EE�EK���Q��&V�&�Y��;]�H�`�@�c�Ҙf� `j�t�m�/q��5t�L_w��{z�v�}��W���������d��F؅��,�… |

## tools\terrain\.cache\regional\chk\a\win\h_13_14.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 2554 | ᾐ֖�}�X	�`~X=���=n�>�$>q >�>�t>1o>�)>:��=@u�=T�=�f�= |

## tools\terrain\.cache\regional\chk\a\win\h_14_12.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 2604 | ���ھ*�Ӿ�yྜ���;�m��� ��+��@_��(����R�����c���tʾ���(��/��� }ƾ�Ǿ�Ⱦ��Ǿ�@ɾ<�Ⱦ�ƾ	ľ�S�����˷��PR��0馾 G��8Ĭ��… |

## tools\terrain\.cache\regional\chk\a\win\h_14_13.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 2752 | ��#,����u��]�6R�@�A�bFC�kb?�m_J���U�ߴ~����BW��$����pľ�Hо�׾��ھ^ |

## tools\terrain\.cache\regional\chk\a\win\h_14_14.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 2594 | �Tj ��K�$��yS	����,��x� ��v�>��� �4�3��E�xwN��P���O��mO��aN�F�I�t9�`�&������b� |

## tools\terrain\.cache\regional\chk\a\world.jso/

| dosya | satır | açıklama |
|---|---|---|
|  | 118 | – |

## tools\terrain\.cache\regional\chk\b\cliff_tiles.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 3 | – |

## tools\terrain\.cache\regional\chk\b\height_tiles.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 8305 | ���jKŬpY�@�����5a�Օ�µ=Z����j�`�v>����/�7�o�P�P����ӻ�F�Uܤ�" |

## tools\terrain\.cache\regional\chk\b\low_lb_tiles.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 2479 | ���S��d�k�}� |

## tools\terrain\.cache\regional\chk\b\low_meta.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 691 | Ͽ�su�J YþG���<=ߴӌ}d�C�_ڗ�����Z��kzP��#�]�#��� |

## tools\terrain\.cache\regional\chk\b\low_tiles.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 2479 | ���S��d�k�}� |

## tools\terrain\.cache\regional\chk\b\splat_tiles.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 18265 | ]�F]D��������c��q���c�h�h�JȮRȭ�ȥ�j͸���4;�RmB�,�&������n�J�'��F��R`����t�g:�5��/N���s�?	�g؇�3�����… |

## tools\terrain\.cache\regional\chk\b\win\f_12_12.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 8738 | >��="�=-��=��=(�=                                                                                        … |

## tools\terrain\.cache\regional\chk\b\win\f_12_13.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 8742 | ?@� ?��?F�?G��>��C>    Ι�>��?�E?4�?;,?4�?T?�?q�!?ʱ#?$�"?��?��?��>�4�>S	�>P/�>ի�>dH�>�g>��@>G&… |

## tools\terrain\.cache\regional\chk\b\win\f_12_14.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 8788 | ?��?!_?6? |

## tools\terrain\.cache\regional\chk\b\win\f_13_12.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 8700 | ?x?.�?[�?+I�>L�>��>* |

## tools\terrain\.cache\regional\chk\b\win\f_13_13.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 8651 | E?�:?@	-?M�?d�?��?��?��?T-�>B�>��>�U�>v��>V8�>�J�>俈>P�>                                             … |

## tools\terrain\.cache\regional\chk\b\win\f_13_14.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 8569 | �>J�>���>&s�>            �&�=C��>�t?��'?P�/?�:+?ɛ ?$?H�? ��>f��>��>x��>�5�>J̔>~��>��>���>�ʔ>V��>_�>�Л… |

## tools\terrain\.cache\regional\chk\b\win\f_14_12.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 8669 | >>r>                                        <r�=wT�>�j?�:J?L�`?�q? |

## tools\terrain\.cache\regional\chk\b\win\f_14_13.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 8626 | ?��7?��N?`�n?  �?  �?  �?  �?ԝb?'�?:��>=                                                                 … |

## tools\terrain\.cache\regional\chk\b\win\f_14_14.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 8595 | t=��=�ʬ=1m�=� >��=��;                                                            �y�=Y�>�,�>@�y>�#b=     … |

## tools\terrain\.cache\regional\chk\b\win\h_12_12.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 2670 | ���2�B�B�$S�}�c�e�s�ׁ����]u��ܚ�-��}��b������"�žξ��׾Ғྙ����Ο��<b�����*��t�Z��z���!��0&���*��… |

## tools\terrain\.cache\regional\chk\b\win\h_12_13.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 2700 | Z����(\��4c |

## tools\terrain\.cache\regional\chk\b\win\h_12_14.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 2938 | �=�����������sܽZ�Ľx���X���d����K� ��(�˼P�`��WF�(z<tH=��C=�Gz=�=���=���=��=x |

## tools\terrain\.cache\regional\chk\b\win\h_13_12.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 2857 | b��ze��i�z}l�{�o���r��}u�J�x���{����.��2ӂ�������T���zP��J䊿\s�����A���bl���#��&政�����d��\���Ǜ�Ɲ�� ���… |

## tools\terrain\.cache\regional\chk\b\win\h_13_13.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 2759 | ���'�d�,�A2���7��l<��@�EE�EK���Q��&V�&�Y��;]�H�`�@�c�Ҙf� `j�t�m�/q��5t�L_w��{z�v�}��W���������d��F؅��,�… |

## tools\terrain\.cache\regional\chk\b\win\h_13_14.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 2554 | ᾐ֖�}�X	�`~X=���=n�>�$>q >�>�t>1o>�)>:��=@u�=T�=�f�= |

## tools\terrain\.cache\regional\chk\b\win\h_14_12.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 2604 | ���ھ*�Ӿ�yྜ���;�m��� ��+��@_��(����R�����c���tʾ���(��/��� }ƾ�Ǿ�Ⱦ��Ǿ�@ɾ<�Ⱦ�ƾ	ľ�S�����˷��PR��0馾 G��8Ĭ��… |

## tools\terrain\.cache\regional\chk\b\win\h_14_13.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 2752 | ��#,����u��]�6R�@�A�bFC�kb?�m_J���U�ߴ~����BW��$����pľ�Hо�׾��ھ^ |

## tools\terrain\.cache\regional\chk\b\win\h_14_14.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 2594 | �Tj ��K�$��yS	����,��x� ��v�>��� �4�3��E�xwN��P���O��mO��aN�F�I�t9�`�&������b� |

## tools\terrain\.cache\regional\chk\b\world.jso/

| dosya | satır | açıklama |
|---|---|---|
|  | 118 | – |

## tools\terrain\.cache\rendercheck.g/

| dosya | satır | açıklama |
|---|---|---|
|  | 10 | – |

## tools\terrain\.cache\walk1/

| dosya | satır | açıklama |
|---|---|---|
|  | 50 | Walkthrough bench (Aşama 23.8; every visual stage, docs/STAGE_TEMPLATE.md): real gameplay route from the new-… |

## tools\terrain\bak/

| dosya | satır | açıklama |
|---|---|---|
|  | 23 | Aşama 32 terrain bake: analytic layout -> relief + erosion (C) -> godot/data/terrain/height.bin (+ splat bake… |

## tools\terrain\bake_lb.g/

| dosya | satır | açıklama |
|---|---|---|
|  | 158 | Aşama 32.3b-2 LB (baked cover) for the Low quality: the Medium cover placement (CoverWorld + data/art/cover.j… |

## tools\terrain\bake_splat.g/

| dosya | satır | açıklama |
|---|---|---|
|  | 105 | Aşama 32 terrain bake, step 3 (headless): ground layer splat + erosion fields + height normals on the 0.5 m g… |

## tools\terrain\cover_cards.p/

| dosya | satır | açıklama |
|---|---|---|
|  | 203 | name, object name hint, view ("front" / "side" / "top"), kind |

## tools\terrain\cover_cards_list.p/

| dosya | satır | açıklama |
|---|---|---|
|  | 357 | – |

## tools\terrain\dump_base.g/

| dosya | satır | açıklama |
|---|---|---|
|  | 63 | Aşama 32 terrain bake, step 1 (headless): samples the analytic terrain (godot/sim/terrain.gd, the pre-32 heig… |

## tools\terrain\erode./

| dosya | satır | açıklama |
|---|---|---|
|  | 347 | include <math.h> |

## tools\terrain\region-bak/

| dosya | satır | açıklama |
|---|---|---|
|  | 31 | Görev 17 regional terrain bake (tools/terrain/region_bake.gd): tools/terrain/region-bake CONFIG.json OUTDIR C… |

## tools\terrain\region_bake.g/

| dosya | satır | açıklama |
|---|---|---|
|  | 375 | Görev 17 regional terrain bake (headless): a big world's ground produced cell by cell, never on one world gri… |

## tools\terrain\region_verify.g/

| dosya | satır | açıklama |
|---|---|---|
|  | 99 | Görev 17: read a regional bake (OUTDIR/world.json from region_bake.gd) through the game's own readers — Terra… |

## tools\terrain\regional_test.jso/

| dosya | satır | açıklama |
|---|---|---|
|  | 124 | – |

## tools\terrain\splat_view.g/

| dosya | satır | açıklama |
|---|---|---|
|  | 37 | Debug: top-down PNG of the baked splat (dominant layer colour, shaded by the relief normal) over a rect. |

## tools\terrain\tile.g/

| dosya | satır | açıklama |
|---|---|---|
|  | 56 | Görev 13 terrain bake, last step (headless): cut data/terrain/height.bin and splat.bin into region tiles |

## tools\walkthroug/

| dosya | satır | açıklama |
|---|---|---|
|  | 58 | Walkthrough bench (Aşama 23.8; every visual stage, docs/STAGE_TEMPLATE.md): real gameplay route from the new-… |
