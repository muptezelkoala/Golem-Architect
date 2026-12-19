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
|  | 218 | manual_slots, slots, slot_path, has_any, play_sec, reset_progress +10 | Save autoload (Aşama 24): 1 automatic slot ("auto": entering the village border, at most once per saves.json… |

## godot\autoload\settings.g/

| dosya | satır | sınıf / fonksiyonlar | açıklama |
|---|---|---|---|
|  | 138 | load_file, from_dict, to_dict, set_tier, override_ui_scale, save_file +5 | Settings autoload (Aşama 24): UI size, quality, camera shake, language, FPS display. |

## godot\autoload\sim.g/

| dosya | satır | sınıf / fonksiyonlar | açıklama |
|---|---|---|---|
|  | 329 | has_world, busy, readable, settle, start_new, command_now +11 | Sim autoload: owns the world (WorldGen + SimWorld) and the fixed 30 Hz clock. |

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
|  | 388 | – | Görev 12 death bench (repeatable fight scene; bench only, the sim rules are untouched): the real world, the g… |

## godot\bench\walkthrough.g/

| dosya | satır | sınıf / fonksiyonlar | açıklama |
|---|---|---|---|
|  | 754 | route, decor_family | Walkthrough bench (Aşama 23.8; real gameplay, not the synthetic fight ring): from the NEW-GAME start (normal… |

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
|  | 157 | road_point | Screenshot setup (Aşama 23.5 art test; debug builds, `--shot bridge/village/camp` in user://bench_request): p… |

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

## godot\debug\visual_probe.g/

| dosya | satır | sınıf / fonksiyonlar | açıklama |
|---|---|---|---|
|  | 185 | enemy_counts | Görev 20h visual check (debug builds; tools/visual-check on PC through tools/pc-godot, on the tablet through… |

## godot\debug\visual_stats.g/

| dosya | satır | sınıf / fonksiyonlar | açıklama |
|---|---|---|---|
|  | 57 | image_stats, frame_diff | Görev 20h visual check pixel measures (no autoload / scene dependencies: also usable from a -s SceneTree scri… |

## godot\main.g/

| dosya | satır | sınıf / fonksiyonlar | açıklama |
|---|---|---|---|
|  | 870 | launch_args, start_quality | Main scene: builds the world (Sim), the views, HUD and touch controls. |

## godot\render\art_assets.g/

| dosya | satır | sınıf / fonksiyonlar | açıklama |
|---|---|---|---|
|  | 377 | ArtAssets, family_of, path, is_pbr, model_mesh, merged +14 | Decor kind -> generated model (Aşama 23.6; render only, colliders and layout unchanged). |

## godot\render\art_director.g/

| dosya | satır | sınıf / fonksiyonlar | açıklama |
|---|---|---|---|
|  | 457 | ArtDirector, ensure_materials, pbr_mat, register, setup, apply_render +8 | Art theme (Aşama 23.5, render only): owns the shared materials (terrain, models, water, golem, enemies), the… |

## godot\render\auto_tier.g/

| dosya | satır | sınıf / fonksiyonlar | açıklama |
|---|---|---|---|
|  | 85 | AutoTier, cfg, choose, median | Görev 20i automatic graphics tier (the tier VALUES are untouched, user decision; only which tier is picked). |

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
|  | 350 | EnemyView, create, default_kind, set_camera, prewarm_keys, prewarm_one +4 | Enemy render interface (Aşama 23; swap point for Aşama 23.5 skeletal / VAT animation). |

## godot\render\frame_prof.g/

| dosya | satır | sınıf / fonksiyonlar | açıklama |
|---|---|---|---|
|  | 59 | FrameProf, now, lap, take, sched, add_sched +1 | Görev 12 (bench only): main-thread cost per item within the current frame, in microseconds. |

## godot\render\fx_timer.g/

| dosya | satır | sınıf / fonksiyonlar | açıklama |
|---|---|---|---|
|  | 30 | FxTimer, trigger, update, active | Render-side effect countdown (hit flash, pulses). |

## godot\render\golem_view.g/

| dosya | satır | sınıf / fonksiyonlar | açıklama |
|---|---|---|---|
|  | 160 | GolemView, on_events, sync, pose | Golem: part model (stone body, head, arms, legs), one MeshInstance per part (swing animation). |

## godot\render\gpu_caps.g/

| dosya | satır | sınıf / fonksiyonlar | açıklama |
|---|---|---|---|
|  | 63 | GpuCaps, describe, check | Görev 20h (D): device-independent rendering. |

## godot\render\graphics.g/

| dosya | satır | sınıf / fonksiyonlar | açıklama |
|---|---|---|---|
|  | 45 | Graphics, cfg, clamp_tier, default_tier, from_old_tier, from_old_quality +1 | Görev 20h graphics tiers (render only; user decision 2026-12-19): exactly three, Low = 0, Medium = 1, High =… |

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
|  | 101 | IsoCamera, set_scene, scene_weight, scene_target, follow | Game camera locked onto a target. |

## godot\render\mesh_kit.g/

| dosya | satır | sınıf / fonksiyonlar | açıklama |
|---|---|---|---|
|  | 105 | MeshKit, box, cyl, ball, roof, is_empty +6 | Builds one ArrayMesh (single surface, vertex colors) from transformed primitives: one draw call per mesh. |

## godot\render\prewarm.g/

| dosya | satır | sınıf / fonksiyonlar | açıklama |
|---|---|---|---|
|  | 104 | Prewarm, active, focus, pick_spots, step, at_last | Shader / pipeline pre-warm (Aşama 23.8; walkthrough root cause: the first frames and the first view of the vi… |

## godot\render\render_fx.g/

| dosya | satır | sınıf / fonksiyonlar | açıklama |
|---|---|---|---|
|  | 111 | RenderFx, forward_plus, render_cfg, lut_for, add_probes, set_probe_light | Aşama 30.5+31 light / render upgrade helpers (render only; data/art/daynight.json "render", data/art/view.jso… |

## godot\render\scene_lights.g/

| dosya | satır | sınıf / fonksiyonlar | açıklama |
|---|---|---|---|
|  | 332 | SceneLights, setup, refresh, on_events, sync | Fire light (Aşama 23.7; Aşama 27: camp fires, burning village fires, braziers, torches (camps, village gates,… |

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
|  | 284 | SplatWindow, create, cell_of, slot_of, keys, update +6 | Görev 14: sliding GPU window of the baked ground (splat planes 0-4 + Low colour) for big worlds. |

## godot\render\stream_queue.g/

| dosya | satır | sınıf / fonksiyonlar | açıklama |
|---|---|---|---|
|  | 140 | StreamQueue, budget_from_data, push, run_async, size, is_empty +4 | Görev 17 (devam): frame-budgeted render streaming queue (render only, main thread). |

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
|  | 115 | VatEnemyView, prewarm_keys, prewarm_one, prewarm_looks | Enemies as baked-animation MultiMeshes (Aşama 23.5): one MultiMeshInstance3D per look ("enemies_<type>_v<N>",… |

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
|  | 336 | WorldProps, setup, stream, set_village_state, cliff_rocks | Aşama 27 props view (render only, reads WorldGen.props): one MultiMesh per (model, village-state) group, the… |

## godot\render\world_view.g/

| dosya | satır | sınıf / fonksiyonlar | açıklama |
|---|---|---|---|
|  | 1571 | WorldView, setup, set_village_stages, rebuild_art, ground_state, update_focus +9 | Renders the static world from WorldGen (read only): streamed terrain chunks (built on a worker thread, upload… |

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
|  | 477 | NavGraph, create, summary_count, get_summary, portal_cells, node_at +2 | Görev 16 hierarchical navigation for big worlds (HPA*-style). |

## godot\sim\nodes_place.g/

| dosya | satır | sınıf / fonksiyonlar | açıklama |
|---|---|---|---|
|  | 104 | NodePlacement, r2, site_problem, place | Gathering node placement, port of placeNodes() in src/sim/nodes.ts (seeded, groups + extra, ids n0..). |

## godot\sim\pathfind.g/

| dosya | satır | sınıf / fonksiyonlar | açıklama |
|---|---|---|---|
|  | 414 | Pathfind, find, start_async, job, step | Deterministic A* over the walkable world (Aşama 25, map "Go"). |

## godot\sim\polity.g/

| dosya | satır | sınıf / fonksiyonlar | açıklama |
|---|---|---|---|
|  | 146 | Polity, ladder_ids, next_tier, stats_of, is_capital, relation +3 | Görev 19 settlement tiers and societies / kingdoms (data model only; regions.json settlementTiers + factions,… |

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
|  | 496 | RegionGen, create, set_statics, prefetch, prefetch_tiles, take_terrain +6 | Görev 14: regional world content for big worlds: decor (trees, bushes, rocks, ground plants), gathering nodes… |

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

## godot\sim\settlement_reg.g/

| dosya | satır | sınıf / fonksiyonlar | açıklama |
|---|---|---|---|
|  | 158 | SettlementReg, village_states, records, of_village, validate, save +4 | Görev 18a settlement records (regions.json settlements, per world through WorldSpace). |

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
|  | 1395 | SimWorld, set_data, seconds_to_ticks, setup, alloc_id, apply_golem_stats +33 | Authoritative game state (port of src/sim/World.ts). |

## godot\sim\static_grid.g/

| dosya | satır | sınıf / fonksiyonlar | açıklama |
|---|---|---|---|
|  | 511 | StaticGrid, count, add_set, remove_set, hits, contact +7 | Static collision for the simulation, port of src/sim/collision.ts StaticGrid (uniform grid over circles/boxes… |

## godot\sim\status_sys.g/

| dosya | satır | sınıf / fonksiyonlar | açıklama |
|---|---|---|---|
|  | 181 | StatusSys, set_airborne, launch, knock_down, blind, blind_heading +2 | Statuses + skill zones (port of src/sim/systems/status.ts; parameters data/status.json). |

## godot\sim\terrain.g/

| dosya | satır | sınıf / fonksiyonlar | açıklama |
|---|---|---|---|
|  | 896 | Terrain, ground_known, has_heightmap, cliff_f, write_cliff_pack, is_cliff +16 | Pure terrain model, port of src/world/terrain.ts (same numbers: polylines in float32 like the TS Float32Array… |

## godot\sim\tile_pack.g/

| dosya | satır | sınıf / fonksiyonlar | açıklama |
|---|---|---|---|
|  | 265 | TilePack, open, forget_all, sample_bytes, side, cell_of +4 | Görev 13: a baked terrain grid (height.bin / splat.bin layout: n x n samples, cell m, origin org) cut into re… |

## godot\sim\tile_store.g/

| dosya | satır | sınıf / fonksiyonlar | açıklama |
|---|---|---|---|
|  | 158 | TileStore, named, all, set_resident_all, reset_all, get_tile +4 | Görev 13: shared, thread-safe cache of per-region-cell terrain tiles (height, splat planes, cliff bits). |

## godot\sim\travel_sys.g/

| dosya | satır | sınıf / fonksiyonlar | açıklama |
|---|---|---|---|
|  | 349 | TravelSys, active, big_world, nav_of, start, cancel +2 | Walk to a map point (Aşama 25): the Travel command asks Pathfind for a route (deterministic, in the sim) and… |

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
|  | 188 | WorldGen, build, nearest_dry64 | The starting map built from data (port of tools/world/bake.ts for "meadow" + the sim's static setup): terrain… |

## godot\sim\world_space.g/

| dosya | satır | sınıf / fonksiyonlar | açıklama |
|---|---|---|---|
|  | 186 | WorldSpace, from_data, validate, has_id, entry, in_world +12 | Görev 12: the world's coordinate space and persistent ids, read from world.json (size, streaming grid) and re… |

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

## godot\tests\test_auto_tier.g/

| dosya | satır | sınıf / fonksiyonlar | açıklama |
|---|---|---|---|
|  | 65 | before_each, after_each, test_choice_from_gpu_time, test_failed_measurement_is_low, test_tier_values_untouched, test_flag_stored_and_old_files_measured_once +1 | Görev 20i: automatic graphics tier (render/auto_tier.gd), its stored flag (Settings.gfx_auto) and the shorten… |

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

## godot\tests\test_frontier.g/

| dosya | satır | sınıf / fonksiyonlar | açıklama |
|---|---|---|---|
|  | 110 | test_builds_with_its_geography, test_camp_types_rise_with_distance, test_meadow_is_stamped_exactly, test_long_route_home_orin_meeting | Görev 17 frontier world (data/worlds/frontier.json + data/worlds/frontier/ packs): builds from data, keeps Or… |

## godot\tests\test_graphics_settings.g/

| dosya | satır | sınıf / fonksiyonlar | açıklama |
|---|---|---|---|
|  | 92 | before_each, after_each, test_three_tiers_same_keys, test_fixed_scale_and_cap, test_low_medium_high_order, test_gameplay_keys_common +3 | Görev 20h: three fixed graphics tiers (render/graphics.gd, data/art/graphics.json, Settings; user decision 20… |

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
|  | 99 | before_all, test_single_theme_and_ground_set, test_every_decor_kind_mapped, test_no_variant_files, test_world_vegetation_surfaces, test_corruption_step_regrades_without_art_rebuild | One world look (Aşama 23.8): every decor kind and gathering node maps to a generated model of an allowed fami… |

## godot\tests\test_map_tiles.g/

| dosya | satır | sınıf / fonksiyonlar | açıklama |
|---|---|---|---|
|  | 87 | test_levels_visible_tiles_and_memory, test_same_picture_from_any_instance_and_budget, test_markers_from_data | Görev 16 tiled map (ui/map_tiles.gd) and marker data (ui/map_markers.gd): level by zoom, only the visible til… |

## godot\tests\test_nav_long.g/

| dosya | satır | sınıf / fonksiyonlar | açıklama |
|---|---|---|---|
|  | 257 | test_cliff_route_with_baked_bits, test_routes_1km_2km_corner_and_detour, test_deterministic_whatever_the_cache, test_walk_1km_over_the_bridge_across_region_borders, test_unreachable_goal_cancel_and_replan, test_async_segments_keep_search_off_the_sim_tick | Görev 16 long-distance navigation (sim/nav_graph.gd + TravelSys segments) on a synthetic 4 x 4 km world with… |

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

## godot\tests\test_polity.g/

| dosya | satır | sınıf / fonksiyonlar | açıklama |
|---|---|---|---|
|  | 158 | before_each, after_each, test_data_valid_and_current_records, test_tier_rule, test_factions_validate_and_relation, test_schema7_roundtrip +3 | Görev 19 settlement tiers and societies (sim/polity.gd, regions.json settlementTiers + factions): Orin's vill… |

## godot\tests\test_quality_start.g/

| dosya | satır | sınıf / fonksiyonlar | açıklama |
|---|---|---|---|
|  | 37 | test_plain_start_uses_stored_tier, test_flow_and_bench_args, test_settings_window_reports_failure | Görev 08 / 20h: the graphics tier a world starts at (main.gd start_quality). |

## godot\tests\test_region_sleep.g/

| dosya | satır | sınıf / fonksiyonlar | açıklama |
|---|---|---|---|
|  | 239 | test_far_regions_sleep_and_wake_with_the_ticked_states, test_save_close_reopen_keeps_nodes_camps_and_regrow, test_load_order_does_not_change_states, test_cost_does_not_grow_with_far_camps | Görev 15 regional simulation on a synthetic 4 x 4 km world: camps and villages of non-resident regions sleep… |

## godot\tests\test_region_stream.g/

| dosya | satır | sınıf / fonksiyonlar | açıklama |
|---|---|---|---|
|  | 323 | test_cells_are_deterministic_and_order_independent, test_no_doubles_or_gaps_at_cell_borders, test_grid_results_do_not_depend_on_load_order, test_streaming_walk_return_memory_and_collision_continuity, test_same_cell_same_result_whatever_the_path, test_region_load_ticks_stay_under_budget +1 | Görev 14 regional worldgen (sim/region_gen.gd) and streaming (SimWorld region diff -> StaticGrid add/remove,… |

## godot\tests\test_render_stream_budget.g/

| dosya | satır | sınıf / fonksiyonlar | açıklama |
|---|---|---|---|
|  | 364 | before_all, test_pump_budget_order_and_async, test_region_art_budgeted_equals_unbudgeted, test_item_after_warm_at_most_4ms, test_region_exit_enter_race_no_double_no_gap, test_splat_window_streamed_equals_unbudgeted_with_reversal +1 | Görev 17 (devam) frame-budgeted render streaming (render/stream_queue.gd): a pump lasts at most the budget pl… |

## godot\tests\test_rng.g/

| dosya | satır | sınıf / fonksiyonlar | açıklama |
|---|---|---|---|
|  | 47 | test_golden_present, test_sequences_bit_exact, test_next_is_unit_interval, test_hash_and_noise, test_imul_matches_js | mulberry32 + integer hash noise must be bit-exact with TS (docs/golden/rng.json, tools/dev/world-golden.ts). |

## godot\tests\test_save_slots.g/

| dosya | satır | sınıf / fonksiyonlar | açıklama |
|---|---|---|---|
|  | 126 | before_each, after_each, test_slots, test_save_load_delete_roundtrip, test_continue_is_newest, test_schema1_file_loads +2 | Aşama 24 save slots: 1 automatic + 5 manual; save / load / delete, slot summary, Continue = newest slot, auto… |

## godot\tests\test_settlements.g/

| dosya | satır | sınıf / fonksiyonlar | açıklama |
|---|---|---|---|
|  | 171 | before_each, after_each, test_records_are_valid_in_both_worlds, test_frontier_records, test_rule_violations_are_found, test_home_makes_no_village_and_no_events +5 | Görev 18a settlement records (sim/settlement_reg.gd, regions.json settlements + markers): every settlement it… |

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
|  | 268 | test_height_tiles_match_whole_file_bit_exact, test_cliff_tiles_match_one_whole_bitmap, test_splat_tiles_match_whole_file, test_cross_return_evict_reload, test_big_world_memory_follows_resident_cells_not_world_size, test_synthetic_tile_edges_are_continuous +3 | Görev 13 regional terrain: region tiles (sim/tile_pack.gd, sim/tile_store.gd) read exactly the numbers of the… |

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

## godot\tests\test_visibility_invariants.g/

| dosya | satır | sınıf / fonksiyonlar | açıklama |
|---|---|---|---|
|  | 161 | test_far_camp_enemies_drawn_any_tier, test_woken_camp_drawn_at_once, test_ground_window_covers_view_when_starved, test_chunk_jobs_nearest_ground_first, test_map_tiles_cover_view, test_lod_pair_dropped_when_either_node_freed | Görev 20h visibility invariants (any tier, any device): every live enemy in the camera view has a drawn insta… |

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
|  | 612 | GameUi, bar, pause_button, is_open, hit_test, open +15 | Windows (Aşama 24, TS-approved UI): bottom tab bar between the joystick and the skill buttons (Map, Bag, Ques… |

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

## godot\ui\load_screen.g/

| dosya | satır | sınıf / fonksiyonlar | açıklama |
|---|---|---|---|
|  | 159 | LoadScreen, open, active, stage, progress, close +5 | Görev 20i loading screen: one opaque panel (title, stage text, progress bar) that lives under the root window… |

## godot\ui\loot_toast.g/

| dosya | satır | sınıf / fonksiyonlar | açıklama |
|---|---|---|---|
|  | 123 | LootToast, place, on_events, tick | Loot notification (Aşama 23.7, lootMode direct): small, short-lived text lines, no icon: "+2 Bone"; a limb sh… |

## godot\ui\main_menu.g/

| dosya | satır | sınıf / fonksiyonlar | açıklama |
|---|---|---|---|
|  | 95 | MainMenu | Main menu (Aşama 24): the golem on a dark stage in the background (drag to turn), Continue (newest slot), New… |

## godot\ui\map_markers.g/

| dosya | satır | sınıf / fonksiyonlar | açıklama |
|---|---|---|---|
|  | 71 | MapMarkers, collect | Görev 16 map marker layer (data only, drawn by WinMap with data/port/ui.json mapMarkers styles):   settlement… |

## godot\ui\map_tiles.g/

| dosya | satır | sınıf / fonksiyonlar | açıklama |
|---|---|---|---|
|  | 183 | MapTiles, create, tile_m, level_for, key, visible +5 | Görev 16 tiled world map: a quadtree of PX x PX terrain pictures (hill-shaded ground, water, roads: the colou… |

## godot\ui\notice.g/

| dosya | satır | sınıf / fonksiyonlar | açıklama |
|---|---|---|---|
|  | 124 | Notice, place, tracker_font, notice_font, push, tick +1 | Village / quest announcements (Aşama 25): one centered line at a time (queued, 3 s each), plus the small ques… |

## godot\ui\scene_player.g/

| dosya | satır | sınıf / fonksiyonlar | açıklama |
|---|---|---|---|
|  | 343 | ScenePlayer, load_steps, validate, resolve_target, text_keys, start, advance, skip +8 | Görev 32a scripted scene (data/scenes/<id>.json): line / thought / camera / wait steps, typewriter, camera path (render only, no sim write); View = bottom talk panel + Skip. |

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
|  | 390 | MapWindow, build, map_tiles, view_rect, to_map, to_world +3 | Map (Aşama 24, TS-approved): drawn from world data (terrain heights, river / pond, roads; render-side image m… |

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
|  | 171 | SettingsWindow, build, reload_world, switch_quality | Settings (Aşama 24): UI size 80–120 %, quality Low / Medium / High (a change in game reloads the world throug… |

## godot\ui\win_skills.g/

| dosya | satır | sınıf / fonksiyonlar | açıklama |
|---|---|---|---|
|  | 33 | SkillsWindow, build | Skills (Aşama 24): the four skills with rank, unlock level, cooldown at the current rank and a short text. |

## godot\ui\win_trade.g/

| dosya | satır | sınıf / fonksiyonlar | açıklama |
|---|---|---|---|
|  | 102 | TradeWindow, build | Trade (Aşama 25): Buy / Sell toggle, one row per trade material (name left; price, stock or carried right), a… |

## tools\__pycache__\agent_loop.cpython-313.py/

| dosya | satır | açıklama |
|---|---|---|
|  | 161 | – |

## tools\agent_config.jso/

| dosya | satır | açıklama |
|---|---|---|
|  | 66 | – |

## tools\agent_loop.p/

| dosya | satır | açıklama |
|---|---|---|
|  | 445 | ---------------------------------------------------------------- yardımcılar |

## tools\android-aa/

| dosya | satır | açıklama |
|---|---|---|
|  | 64 | Görev 20c: Google Play AAB (Godot gradle build, preset "Android Play"). |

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
|  | 41 | Tablet screenshot of the Godot debug APK, full screen (Aşama 23.5 art test). |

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

## tools\art\make_splash.g/

| dosya | satır | açıklama |
|---|---|---|
|  | 40 | Görev 20i boot splash (replaces the Godot logo): the game's own key art (godot/guardian.png, the app icon) ce… |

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
|  | 96 | Godot checks (Aşama 22). Short summary on screen, full output in logs/godot-*.log. |

## tools\load-tim/

| dosya | satır | açıklama |
|---|---|---|
|  | 75 | Görev 20i device load timing (tablet): first install state (app data cleared) -> main menu -> New Game (autom… |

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

## tools\terrain\.cache\par_tiles_0.lo/

| dosya | satır | açıklama |
|---|---|---|
|  | 3 | – |

## tools\terrain\.cache\par_tiles_1.lo/

| dosya | satır | açıklama |
|---|---|---|
|  | 3 | – |

## tools\terrain\.cache\par_tiles_10.lo/

| dosya | satır | açıklama |
|---|---|---|
|  | 3 | – |

## tools\terrain\.cache\par_tiles_11.lo/

| dosya | satır | açıklama |
|---|---|---|
|  | 3 | – |

## tools\terrain\.cache\par_tiles_12.lo/

| dosya | satır | açıklama |
|---|---|---|
|  | 3 | – |

## tools\terrain\.cache\par_tiles_13.lo/

| dosya | satır | açıklama |
|---|---|---|
|  | 3 | – |

## tools\terrain\.cache\par_tiles_14.lo/

| dosya | satır | açıklama |
|---|---|---|
|  | 3 | – |

## tools\terrain\.cache\par_tiles_15.lo/

| dosya | satır | açıklama |
|---|---|---|
|  | 3 | – |

## tools\terrain\.cache\par_tiles_2.lo/

| dosya | satır | açıklama |
|---|---|---|
|  | 3 | – |

## tools\terrain\.cache\par_tiles_3.lo/

| dosya | satır | açıklama |
|---|---|---|
|  | 3 | – |

## tools\terrain\.cache\par_tiles_4.lo/

| dosya | satır | açıklama |
|---|---|---|
|  | 3 | – |

## tools\terrain\.cache\par_tiles_5.lo/

| dosya | satır | açıklama |
|---|---|---|
|  | 3 | – |

## tools\terrain\.cache\par_tiles_6.lo/

| dosya | satır | açıklama |
|---|---|---|
|  | 3 | – |

## tools\terrain\.cache\par_tiles_7.lo/

| dosya | satır | açıklama |
|---|---|---|
|  | 3 | – |

## tools\terrain\.cache\par_tiles_8.lo/

| dosya | satır | açıklama |
|---|---|---|
|  | 3 | – |

## tools\terrain\.cache\par_tiles_9.lo/

| dosya | satır | açıklama |
|---|---|---|
|  | 3 | – |

## tools\terrain\.cache\par_windows_0.lo/

| dosya | satır | açıklama |
|---|---|---|
|  | 2 | – |

## tools\terrain\.cache\par_windows_1.lo/

| dosya | satır | açıklama |
|---|---|---|
|  | 2 | – |

## tools\terrain\.cache\par_windows_10.lo/

| dosya | satır | açıklama |
|---|---|---|
|  | 2 | – |

## tools\terrain\.cache\par_windows_11.lo/

| dosya | satır | açıklama |
|---|---|---|
|  | 2 | – |

## tools\terrain\.cache\par_windows_12.lo/

| dosya | satır | açıklama |
|---|---|---|
|  | 2 | – |

## tools\terrain\.cache\par_windows_13.lo/

| dosya | satır | açıklama |
|---|---|---|
|  | 2 | – |

## tools\terrain\.cache\par_windows_14.lo/

| dosya | satır | açıklama |
|---|---|---|
|  | 2 | – |

## tools\terrain\.cache\par_windows_15.lo/

| dosya | satır | açıklama |
|---|---|---|
|  | 2 | – |

## tools\terrain\.cache\par_windows_2.lo/

| dosya | satır | açıklama |
|---|---|---|
|  | 2 | – |

## tools\terrain\.cache\par_windows_3.lo/

| dosya | satır | açıklama |
|---|---|---|
|  | 2 | – |

## tools\terrain\.cache\par_windows_4.lo/

| dosya | satır | açıklama |
|---|---|---|
|  | 2 | – |

## tools\terrain\.cache\par_windows_5.lo/

| dosya | satır | açıklama |
|---|---|---|
|  | 2 | – |

## tools\terrain\.cache\par_windows_6.lo/

| dosya | satır | açıklama |
|---|---|---|
|  | 2 | – |

## tools\terrain\.cache\par_windows_7.lo/

| dosya | satır | açıklama |
|---|---|---|
|  | 2 | – |

## tools\terrain\.cache\par_windows_8.lo/

| dosya | satır | açıklama |
|---|---|---|
|  | 2 | – |

## tools\terrain\.cache\par_windows_9.lo/

| dosya | satır | açıklama |
|---|---|---|
|  | 2 | – |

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

## tools\terrain\.cache\regional\ftrial\packs\cliff_tiles.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 10 | – |

## tools\terrain\.cache\regional\ftrial\packs\height_tiles.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 15268 | �M�l�e��*V%�5~S�@����k��YI�>%ߣu |

## tools\terrain\.cache\regional\ftrial\packs\low_lb_tiles.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 5095 | �=�v N��O������N �� �� ����6�m�Ѷ�h�h�h�h�E���	���F�yf�����d�!�� �r����Xiˤ(�m�4���k��u����%��7O��{�… |

## tools\terrain\.cache\regional\ftrial\packs\low_meta.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 691 | Ͽ�su�J YþG���<=ߴӌ}d�C�_ڗ�����Z��kzP��#�]�#��� |

## tools\terrain\.cache\regional\ftrial\packs\low_tiles.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 4273 | �=�v N��O������N �� �� ����6�m�Ѷ�h�h�h�h�E���	���F�yf�����d�!�� �r����Xiˤ(�m�4���k��u����%��7O��{�… |

## tools\terrain\.cache\regional\ftrial\packs\splat_tiles.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 31749 | ���_]Ĩ�5�	�7�¢�6"��������6]L�*��\\�k�˪<-�������`��L��J� ����L����!c7D%�!&1����%n��3��1��/�… |

## tools\terrain\.cache\regional\ftrial\tile\-1_-1.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 7922 | i=-�=3�=�>��>�"8>/;P>�g>/(>���>��>���>�n�>w�>H��>���>�]�>��>�8�>"��>_]�>Jb�>��>YM�>6�>^o�>���>y��… |

## tools\terrain\.cache\regional\ftrial\tile\-1_-2.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 10561 | $���&���*��.��2���4�b |

## tools\terrain\.cache\regional\ftrial\tile\-1_-3.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 8448 | �	��!�/��L�νO�������0Ht��=���������x�ϻ���;UZ�<�E�<��;=��}=�3�=�E�=���=b��=�>w>��>>v*>�8>��B>�L>�\>… |

## tools\terrain\.cache\regional\ftrial\tile\-1_-4.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 7812 | 2��J3�\5��6��8�J%:�<�;��=��o>�O�?��K@�L%A�VA��FA���A��yB��HC��QD��UD��HD�v;D��[D�8vD��D�X�D��iD��DD���C�… |

## tools\terrain\.cache\regional\ftrial\tile\-1_-5.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 11120 | V?\�R?>�N?��K?�eJ?��G?�1E?&�B?�VA?��>?�(=?u�;?��8?�6?�4?��2?ԛ0?�5.?R�+?�)?�&?ؑ$?�"?��?�G?��?B�?��?�… |

## tools\terrain\.cache\regional\ftrial\tile\-1_-6.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 7878 | ��:���!���D���m��m |

## tools\terrain\.cache\regional\ftrial\tile\-1_-7.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 9091 |  b	! g	  h  f! d$ ` |

## tools\terrain\.cache\regional\ftrial\tile\-1_-8.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 10733 |  n	' e" n |

## tools\terrain\.cache\regional\ftrial\tile\-1_0.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 7891 | �0[ |

## tools\terrain\.cache\regional\ftrial\tile\-1_1.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 9446 |  l p s w {% }( ~( /" x v v! w$ u) r2 mF _ h B �   a              	    |

## tools\terrain\.cache\regional\ftrial\tile\-1_2.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 10670 | >`B/>�<:>�aE>��O>��X>��a>x�m>��v> |

## tools\terrain\.cache\regional\ftrial\tile\-1_3.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 9878 | �!L#�0�#���#���$�Ў%��%��%�Vg&��'��'��&)�bf)�>n)���)���)���)���)��.*�V�*�t"+�z�*���+��,���,���,�-��/-�]/… |

## tools\terrain\.cache\regional\ftrial\tile\-1_4.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 8119 |  l |

## tools\terrain\.cache\regional\ftrial\tile\-1_5.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 9865 | ��6��0�������!���f��d���i玿8А�������tq������ӄ�쏆��H���替%���_���`H��ig����}���GH����^���&���Ӯ�=��z���… |

## tools\terrain\.cache\regional\ftrial\tile\-1_6.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 11390 | ��W#�.$��l%���$�v�#���!�� ����/�Z�� ���0���:�;�?���?�>?�,�>��nA��%C���E�EH���I�jkL��{G�p�?�R'4�c-�W… |

## tools\terrain\.cache\regional\ftrial\tile\-1_7.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 11398 | ?"#?�5#?Y#?�#?=�"?�/"?S_"?X�#?�>%?��%?�u&?{N'?_ |

## tools\terrain\.cache\regional\ftrial\tile\-2_-1.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 8441 | k=�û=���=C]1>�[>�h~>W�>���>��>�$�>��>b�	?S?!!?��/?"A?E�F?C�m? |

## tools\terrain\.cache\regional\ftrial\tile\-2_-2.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 11003 | k?��l?��n?z�p?�&s?�u?��w?� z? |

## tools\terrain\.cache\regional\ftrial\tile\-2_-3.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 10150 | ���F`��L ��^!��#���$���$�m�"����hG�����#���'���)��+�h�-�ŀ.�a�*��[&����qش>�'�>i�>0��>p��>��> ��>… |

## tools\terrain\.cache\regional\ftrial\tile\-2_-4.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 8901 | ?�W?V�?"6?� ?��?��?��?�v?Z�?�?Z�?��?�_?�?X�?�?�	?B�?�?�.?Ƽ?�?TG?"8?��?O�?zJ?W�… |

## tools\terrain\.cache\regional\ftrial\tile\-2_-5.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 11110 | ?�^?�?ʩ?�?��?��?�?�Y�>e-�>���>��>���>��>P9�>p��>���>P��>���>D0�>9��>�>��>�-�>RY�>g/�>Zu>@c>�… |

## tools\terrain\.cache\regional\ftrial\tile\-2_-6.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 9500 | ?xW!?5?$?_�?o?��?/�?~�?ש ?x��>�	�>�E�>Q��>lD�>�6�>�*�>`&�>N��><i�>�n�>�͈>~�>D�x>0�b>�]M>�?>L�4>�}4… |

## tools\terrain\.cache\regional\ftrial\tile\-2_-7.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 8574 | =�v�< {�<�WH< �; ���@�� ���s � jS��E���s���ː��0�� ��� ����阽��خ�� ���A��������4���«�����Xq�����������… |

## tools\terrain\.cache\regional\ftrial\tile\-2_-8.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 8869 | ��T8ӵ�lq��j���<KþX�Ǿ�3;[dӾ`�Ծ�hؾ1�ھʋ޾�)�=��V��V����ڐ��O�����������\��/��6a�����3�@U�m,����侤⾚�޾ |

## tools\terrain\.cache\regional\ftrial\tile\-2_0.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 10694 | >�3>�Y>T>~>SƆ><ބ>7]o>�yG>/H(>&>�;>��Y>�V>��0>#�=j1_=Z'+=�=�J=O�^=���=�ۥ=�fd=tC =ƽ3;�����L�i���y�… |

## tools\terrain\.cache\regional\ftrial\tile\-2_1.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 10795 | 1?��5?��8?O�;?.�=?>�??��A?bC?{�E?؁H?4K?g�M?t�O?��R?=�T?�W?XZ?؃\?m�]?��_?��a?��e?/]e?��g?{�j?Qzl?"o?�r?B… |

## tools\terrain\.cache\regional\ftrial\tile\-2_2.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 10394 | ��H���R��@甾ɗ�����N`�����L̢�S}��9���6���竾0����-��F�����D5��>��8C���ɲ�$���vK������Lݸ�ֺ����߾�	��B�þ… |

## tools\terrain\.cache\regional\ftrial\tile\-2_3.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 9110 | �����5G��qЂ������*��Y삾򹂾�����:�����낾�ӂ��Q���H���t��GO�����x�~��2�а���с�Z͂�姃��=��X�����<��f~�����pÌ… |

## tools\terrain\.cache\regional\ftrial\tile\-2_4.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 9908 |  p" p! r  s u x { } �! �" �$ �% �& �& �# ~ y t  m$ g) ^. V3 M7 F: A |

## tools\terrain\.cache\regional\ftrial\tile\-2_5.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 10356 | ?g�'?*?��*?��,?B2?v�4?�`.?��?"?YU?Z	?n6�>v8�>��>���># ?H�?H?)�?<[?^�?B� |

## tools\terrain\.cache\regional\ftrial\tile\-2_6.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 10815 | ?{$?�<&?ܶ'?Ѣ(?�**?.�+?(-?2.?�,/?ʌ0?�1?N�2?J�3?05?��6?�H8?}�9?.];?=?�1??0QA?�9C?��D?ϘF?�H?� |

## tools\terrain\.cache\regional\ftrial\tile\-2_7.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 10176 | ?�!?� ?`�?�` ?��?W8?��?Z?L?<�?*�?��?��?�/?-@?qQ?ܼ?�W?�!?��?�N?�[?@H?�S?�S?�?��?׌… |

## tools\terrain\.cache\regional\ftrial\tile\-3_-1.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 11203 | �y%#��c*��/0�&w6�u�<�_�B��pH�� N��ST��Z�%`��/f��l�+/q�0jv��	/�_k��2邾J����N������l���G@�������፾�S���\���ّ�… |

## tools\terrain\.cache\regional\ftrial\tile\-3_-2.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 7571 | .���+���(�&�&�P$��!��a�������C�z���T������	����!=���A� �ٻ��0m��j���9��뾜5�C?�Tྜྷaܾ}�ؾQ+վj�Ѿ… |

## tools\terrain\.cache\regional\ftrial\tile\-3_-3.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 7312 | ��ϩ������z��ʁ��Hw���i��]�F�P�b�C�2a7�`+�����D���b@��ٽ��������	���Lx�!L�zF���'��E暻��;�s<�}�<#… |

## tools\terrain\.cache\regional\ftrial\tile\-3_-4.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 8495 | �`@�-(�b��v��?�����4g������n��L`���L��n���� ��-��T���42���Q���������n�D�@r徸�⾴���<��P޾`%ݾ�Tܾh�ھN�ؾ�… |

## tools\terrain\.cache\regional\ftrial\tile\-3_-5.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 7774 | �b�!�j �/�9���[����ҧ��M�7�����Z8�U�����������H��������	�_	�����o����+.����7^�]Z… |

## tools\terrain\.cache\regional\ftrial\tile\-3_-6.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 8158 | l���l�(gm��Lo���p���q�_r��ur�h�q��p�7�p��$q�/5n�"�i��i��Sl�L�l�� |

## tools\terrain\.cache\regional\ftrial\tile\-3_-7.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 10720 | �( |

## tools\terrain\.cache\regional\ftrial\tile\-3_-8.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 9022 | � `�9 B: ��: �H; -}; �; ^�; ʠ; ͗; ;u; �C; �4; �: 4F� �0��y���[� G����� �����@�	�0�"�@�@�0�_�@/��x�����… |

## tools\terrain\.cache\regional\ftrial\tile\-3_0.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 10562 | ��"��:"��!��G!��� ��� ��B �������}��I�7�B�����fz�b�S;���F������^������[X������n�… |

## tools\terrain\.cache\regional\ftrial\tile\-3_1.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 8538 | ־]�Ӿ:о��˾�ɾ��ľ]����h���Ḿ.��X���f���Ц�zW���!���D����pk��򙋾�κ��f}���u��l��jd��MZ���S�X�J�D�B�x[>�x�2� … |

## tools\terrain\.cache\regional\ftrial\tile\-3_2.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 11042 | ��K肿Ɂ�z����5��*}�O�z���x���v��t�ss���p��n�[�l��j��h���f���d�alb���_��P]�N�Z��jX���U�0�ÿ��ÿ�ÿ�}ÿilÿ�Pÿ�… |

## tools\terrain\.cache\regional\ftrial\tile\-3_3.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 9590 | ��x,���3�T,<�/AD��L�AT�~\��^e���m��Ev���>��������ҋ���Vӓ�[��m������������u���Q��J4��������k������V�… |

## tools\terrain\.cache\regional\ftrial\tile\-3_4.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 7254 | ��*�������??��0z��cˣ�M���Q��[W��/��L2���v���q���v��j���D��B�������氾���$��Z�þ��þ�����$M��$��p@��&���O… |

## tools\terrain\.cache\regional\ftrial\tile\-3_5.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 8976 | ��d8��i���>���0���p��Z뵾@貾 |

## tools\terrain\.cache\regional\ftrial\tile\-3_6.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 9577 |  w& x( w* t* q) n& o# q  r t v x z z y y z { } ! �$ �& �) �+ �, �- �, … |

## tools\terrain\.cache\regional\ftrial\tile\-3_7.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 9921 | ?�&?Y�$?̥"?!p"?Tu$?5&?�b!?�?Ȧ?z�?D�? �?n?P�?��?/?�t?b@�>�%�>B�>�(�>��>CT�>N�>���>j��>po�>�… |

## tools\terrain\.cache\regional\ftrial\tile\-4_-1.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 9567 | ���a��R���f����ҽ�%�R7	�n_��'���4�AbB��P�8`�7o�I}�O��x`���8��kN��T���ܩ�8�������J��P"ž�̾�SҾ��ؾ`,�)� �… |

## tools\terrain\.cache\regional\ftrial\tile\-4_-2.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 8166 | ��r,��`��� �����/·������������_��MU������$��rٶ��ƶ��ն��궿z���`��~_���^�������=��p���6ŷ��$��HA��0T��Tź�v�… |

## tools\terrain\.cache\regional\ftrial\tile\-4_-3.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 8225 | �@���M��E��6�6%����wv |

## tools\terrain\.cache\regional\ftrial\tile\-4_-4.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 8489 |  iA 7 N  )                                        |

## tools\terrain\.cache\regional\ftrial\tile\-4_-5.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 9075 | �@���@G�@�J�@j?�@��@�W�@�@�@���@�9�@J�@���@��@���@�s�@��@4��@+�@E{�@Ɗ�@�Q�@T�@�3�@`��@H�@�@Z`�@��@… |

## tools\terrain\.cache\regional\ftrial\tile\-4_-6.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 8402 | ?�w!?��?��?��?�a?��?�"?�??�?7w?��?�?$�?��?5<?~�?u?�??c�?ئ?���>���>��>��>r%>ʲ�=cԯ=N�… |

## tools\terrain\.cache\regional\ftrial\tile\-4_-7.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 11996 | ��:&�L�'��(�	$�r!����H���T�����x�@�� h�/*ѽ_����d����$*����h��oH�=-���μ)�h��?»;��:��<2�<��<… |

## tools\terrain\.cache\regional\ftrial\tile\-4_-8.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 9619 | �`���p���	��a�������x��(͐��ᒿ�)��^M�����7���Eh��n��3����:��n碿sɤ�~w��C䧿�%��˯��G��R����㮿\>��7<���������… |

## tools\terrain\.cache\regional\ftrial\tile\-4_0.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 9786 | i�7�o�2����Ň�欈�)5���㌽�E���ї� 4��:���������`ʽ�,��;ƽ.н��ѽN"ڽ,5޽(�׽N�ҽnEӽ� |

## tools\terrain\.cache\regional\ftrial\tile\-4_1.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 9267 | A�TC��YE���G�ZJ���L�pN�ȰP��R� ;U��/V��.X��Z�I�\�ܒ]��`_��a�D�d��`g��i��k���m�p�8}r���t��u���w��z�-/… |

## tools\terrain\.cache\regional\ftrial\tile\-4_2.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 11669 | ��1�(�@�jFL��[O�u�R���U���X�Y�Z��^��`�<Ic�/�e�~=h��k��n���p��{s��v���x�w�{���}��G��Jv��ߥ���˃�H󄿞��	��… |

## tools\terrain\.cache\regional\ftrial\tile\-4_3.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 11629 |         !   "   "   #   #   #   "   "   "   "   !   !                                … |

## tools\terrain\.cache\regional\ftrial\tile\-4_4.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 8955 |  h s x z z y x	! x# y$ y" /" ~" ~$ { $ { " ~  �  �  �  �  �  �  � � �    z  … |

## tools\terrain\.cache\regional\ftrial\tile\-4_5.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 9322 |  T h m# h' _' Z& Y#! V* C5 ); 	< 6 02 ?3 @: 5F 'T  f  w  �  �  z  N             … |

## tools\terrain\.cache\regional\ftrial\tile\-4_6.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 9148 | =��=��=S~=."=��'=��*=��0=��D=��d=K��=���=<n�=�+�=���=���=q>y>_�>)>�4>��@>scL>�W>o�c>�n>�y>Q9�>k… |

## tools\terrain\.cache\regional\ftrial\tile\-4_7.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 8953 | �f�&�;$*��0-���.��/��/��/�_O.���-�r�,�c�,��",���+�3�*���)��))�(��K&�r�$��#��!�b��X�p��p���k�f��… |

## tools\terrain\.cache\regional\ftrial\tile\-5_-1.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 7348 | {��c~�$G�����ֲ���(���d�����x���b��F����܅�N���k ��#U��{����݆��	��5��M9���b�������܇����&T��m���������… |

## tools\terrain\.cache\regional\ftrial\tile\-5_-2.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 9760 | �>���>�[>'�r>YAc>�NS>��C>�4>d&>>K>0F>[��=G�=CB�=���=<u~=*RI=�?=8W�<`��;@z"�l綼rW��rR����������½��ٽ���… |

## tools\terrain\.cache\regional\ftrial\tile\-5_-3.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 7992 | Aʔ!A�A��A��A�=A��AʫA��A�A"/A�A��A~BAݑAh�A�ASA�AxaA��A�-A��A�uA��A�A��AnA�n… |

## tools\terrain\.cache\regional\ftrial\tile\-5_-4.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 8422 | ?�A%?,�-?-�1?�5?f7:?�~>?3�@?�kA?��<?��9?�7?�4?�9-?wm#?-??z�?�P?�?� ?�+?�O?/��>T�>���>,��>���>�<�>�… |

## tools\terrain\.cache\regional\ftrial\tile\-5_-5.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 8640 | ���O�������b\���&��D2���������_���A��5꾦��8�徨B���FB޾y�۾�fپ��־�ZԾ��Ѿ&Ͼv̾�ʾ7GǾ׉ľ{¾.�������t���C��… |

## tools\terrain\.cache\regional\ftrial\tile\-5_-6.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 8442 | �>���>aƞ>�1�>�\�>ft�>��>�U/>�"o>��b>Z�U>L�H>�(<>W�/>G$>c7>�>��>���=�d�=Ե�=rL�=�-�=��z=�P=�&=�_=���<Po… |

## tools\terrain\.cache\regional\ftrial\tile\-5_-7.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 11027 |  & ) * * (  |

## tools\terrain\.cache\regional\ftrial\tile\-5_-8.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 10498 | �?�p�?T}?��z?3Lz?^�x?��w?:�w?Gw??&x?Jx? w?��z?�~?�~?jt�?V��?x�?E��?Ym�?��?8-�?W$y?��h?��>?�<?o�:?B�3?�… |

## tools\terrain\.cache\regional\ftrial\tile\-5_0.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 9359 | �>L��>��>���>���>F�>�t�>	��>�;�>�N�>�6�>���>�i�>�X�>\`�>S׾>�>�k�>���>�G�>�T�>�4�>�-�>�y�>�a�>��>K�n>�`>�… |

## tools\terrain\.cache\regional\ftrial\tile\-5_1.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 10969 | �?�\/?��x?��t?�p?w\l?�}h?&d?��_?��[?&3W?�R?ۈM?&EI?�!D?/??�:?�Z5?Q/0?/N+?�&?��!?��?�?{;?�?k?�c ?�n�… |

## tools\terrain\.cache\regional\ftrial\tile\-5_2.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 9466 |  h4 SR 0 q  y  l  3                           |

## tools\terrain\.cache\regional\ftrial\tile\-5_3.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 9953 | ��6#��f#���#�$�z�$�(8%���%�i�&�u'�F(��()�&*��+��,��+-�(:.��R/�#�0�62�2m3�E�4�c6���7�r�9�8!;�w�<�c�>�… |

## tools\terrain\.cache\regional\ftrial\tile\-5_4.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 8836 | ��*�S*�c.�c0��`1�4�2�l�5���7��y9��Q9�Mi8���8��7�p�6�P6��Y4�d2���0�'.�֗)�jh(�v�&��"�*�����F�����… |

## tools\terrain\.cache\regional\ftrial\tile\-5_5.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 8458 | � ,�bX�)�������@�m��:���ۑ����߾�־�v;�/ž:K������ͭ�E��tើ�:��(������v����Nu�^�e�lW���I��X;��,��… |

## tools\terrain\.cache\regional\ftrial\tile\-5_6.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 9015 | y�a�u��q�"fn��6k��=g�h�c��_�y�[��W���R���N��J�h�F�:�?��/9��3�H+.��L*�p\'�n�#�~Q ���������_���PL… |

## tools\terrain\.cache\regional\ftrial\tile\-5_7.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 9041 | >�U>���=�;�=د�=@#Q= %�<@@a<�r�`���P�\�p옽�俽�6�<�	�`` ��07�x*L��]���m�r߀�0����)��vԛ�4N������ķ��e����ɾ/�Ѿ^�ھ~… |

## tools\terrain\.cache\regional\ftrial\tile\-6_-1.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 9111 |  ]! ^  _! ^  `  a h m u y! {! / z y x w v u s o j d \ S |

## tools\terrain\.cache\regional\ftrial\tile\-6_-2.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 9898 | �WZ��o�0�����<�d���?�,���/�ݒ�Q���N����4�/�����A�����~d�8 |

## tools\terrain\.cache\regional\ftrial\tile\-6_-3.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 9388 | ?�X#?��#?�/$?�f%?r8&?p>'?�_(? 6)?��*?�+?R�-?d�/?d�0?��2?��5?�]7?E�9?��;?$>?��@?�B?��F?@YI?��K?��N?�SR?�U?… |

## tools\terrain\.cache\regional\ftrial\tile\-6_-4.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 9231 | �w"�.�!��F �z4��'�q����/�������:��0��(��j	�Ǚ��H��E�`.����p? �h�����h�>��d��t��k���… |

## tools\terrain\.cache\regional\ftrial\tile\-6_-5.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 11602 | ?/ !?��?�?o�?)?�.?`�?��?�N?��?ۂ?�T!?��$?�)?�.?�2?96?��@?�.?��+?�(?$%?�"?��?^�?y?�f?G… |

## tools\terrain\.cache\regional\ftrial\tile\-6_-6.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 10122 | .?�)4?�<8?)9?��>?��D?��M?��K?yH?/�E?�C?�dD?/C??HD?m�A?b�@?2]=?��<?�;?��8?3�5?{�1?0�/?�S+?d�)?.f)?��'?~�&… |

## tools\terrain\.cache\regional\ftrial\tile\-6_-7.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 10532 |  w |

## tools\terrain\.cache\regional\ftrial\tile\-6_-8.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 9828 | ?D ?�?  ?v}?n�?'�	??P�?���>Ed�>���>E��>�\�>���>!�>���>��>>j�>���>�ؖ>���>���>�}>��l>��\>��L>�<>�l… |

## tools\terrain\.cache\regional\ftrial\tile\-6_0.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 8192 | ?��?��?/��>6C�>u��>k^?7?yl?o~?_?�?1c?��?��?�6�>Z��>��>�·>vݱ>�ӫ>���>�ĩ>Q��>�=�>�;�>��>ݎ�>+�>c… |

## tools\terrain\.cache\regional\ftrial\tile\-6_1.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 8166 | ?./?B�?�?Bd?"c?�q?]u?s@?��?g@?���>���>���>p�>�h�>4��>���>>��>�s�>�ƿ>���>���>�4�>��>�0�>r��>-�>>… |

## tools\terrain\.cache\regional\ftrial\tile\-6_2.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 8716 | �/Q��������ݽMƽpڱ��}���A�� _f��r8��(�@��@���@r^���� �; <<��<���< ~=�T=�/<=�`=�5�=�(�=���=�T�=�u�=� �=… |

## tools\terrain\.cache\regional\ftrial\tile\-6_3.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 10483 | ��X"��"���!�ީ �������NQ�NI�a�����P�Ѐ�	����hx�����nM�������� |

## tools\terrain\.cache\regional\ftrial\tile\-6_4.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 9545 | �?��?���?��?c�?V�?�?`��?��? |

## tools\terrain\.cache\regional\ftrial\tile\-6_5.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 7500 | ��.R����W���Uu��̲ >#�=I�=�%�=W�=���=�h�=�S�=�J�=C�e=/yN=M�7=ŭ=��=���<��<(-�<S2<���;"�;{u�;Ȑ�;�!�;�?<… |

## tools\terrain\.cache\regional\ftrial\tile\-6_6.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 9581 | ?�H'?�e+?�/?�3?/U8?;?��??�FE?3/I?��J?j�P?�'V?h>X?/�_?�f?	�g?��i?�f? kg?ofg?M�c?��`?��^?r]\?^�Y?��>�>�… |

## tools\terrain\.cache\regional\ftrial\tile\-6_7.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 9853 | ?f?� |

## tools\terrain\.cache\regional\ftrial\tile\-7_-1.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 8705 | ?4m?S�?�c�>u1�>���>3r�>OI�>c��>-?��?��'?fh?C�?)��>���>�8�>1��>{=�>l�>���>�h�>�i?��	?�?r�{�r/~�䝀�bǁ… |

## tools\terrain\.cache\regional\ftrial\tile\-7_-2.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 9343 | ��4�	�x�����$��������E�~����������S�</���$�����Nl��!�r� |

## tools\terrain\.cache\regional\ftrial\tile\-7_-3.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 9974 | >�%>.�)>~�,>y/>�3>�6>�9>U�:>�=>?>,TA>+WB>`tB>�B>SD>j3E>�zC>y�J>΀S>��V>?,`>Ƞh>�sv>G��>b��>nf�>M�>�ϝ… |

## tools\terrain\.cache\regional\ftrial\tile\-7_-4.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 9213 | �EJ�/H�w���a��L�����0�G�"�aZ*�h�-���/��1��$2�N�2���3�;�4��r6���6�f�;���A�BpE�l9I�3�O�@T�h�V���Y���\… |

## tools\terrain\.cache\regional\ftrial\tile\-7_-5.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 10844 |  i	# j% k' l* i, d. [. U- R. Q/ O3 H9 AA 7I . S % P ! A  1  %   	               … |

## tools\terrain\.cache\regional\ftrial\tile\-7_-6.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 9300 | ���#��$�O�0�lw7�L;9��<��v@��dD�t�H�w6L��N���O���Q���S��U�xW��MY�X[�d]�x_��a���b�4�d�/�f�}�h�&�j��l��… |

## tools\terrain\.cache\regional\ftrial\tile\-7_-7.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 11236 |  m |

## tools\terrain\.cache\regional\ftrial\tile\-7_-8.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 11160 | �����ϱ��v�����L图L����m��h%��X�}��o�\�`� 4Q�@�A�X�2� P"�x��4��8��ȉнpU������&o�@�9� ����y� �J;�ɯ<@�u=[�… |

## tools\terrain\.cache\regional\ftrial\tile\-7_0.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 8377 | Y>R�]>Ed>��v>� |

## tools\terrain\.cache\regional\ftrial\tile\-7_1.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 9289 |  i$ i% j$ n% n' l- c4 Z: S ? O E K O D Y @ e : m 1 q & p  b  U  O  I  E  B  @  ?  ?  ?  < … |

## tools\terrain\.cache\regional\ftrial\tile\-7_2.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 12761 | n����С:�=�=t�=�P>��">�/=>�j>�9�>.�>�h�>��>(j�>(��>��>���>�q�>N?K�?��?��,?�)A?��T?��p?~{?�k�??�… |

## tools\terrain\.cache\regional\ftrial\tile\-7_3.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 9615 | ]�l�X�"�R��L�/SH��B�o�8�Vw$�E��l ��~��o#��*������ y�d����;l�h����r#վ1矾Lh��P���A%�_�8�K H��… |

## tools\terrain\.cache\regional\ftrial\tile\-7_4.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 7472 | ��N$���$�N%��%��G&�Ό&�H�&�_�&���&�A^'��o'�F>'��&��h&��a'���'�Ⱦ'���'���'�K^'�>�&�;&��%�hK%��v$�c�"��� ���… |

## tools\terrain\.cache\regional\ftrial\tile\-7_5.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 10386 | ?�{?��?�?di?��?g�?�	?�$?�?s�>l��>��>�@�>b��>��>-<�>;��>A��>���>���>ǯ�>�W�>�>ڂ�>��>�d�>��~>�)q… |

## tools\terrain\.cache\regional\ftrial\tile\-7_6.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 10490 | �?\��?�j�?�b�?���?�D�?�So?�r=?qB0?��*?��&?��$?�N ?r�?��?[,?(b?x |

## tools\terrain\.cache\regional\ftrial\tile\-7_7.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 11460 | 9?��9?0�9?%98?S�6?pK6?A6:?�4?�-?��?Y�?���>���>���>���>ؼ�>�q�>���>���>�2�>� �>7��>q �>���>9.�>���>"+�>���>… |

## tools\terrain\.cache\regional\ftrial\tile\-8_-1.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 8587 | ?�&?*�?�?&� |

## tools\terrain\.cache\regional\ftrial\tile\-8_-2.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 9494 | �x#��8#��S#��q#�\g#�KQ#�J0#�.#��#��"�kj"���w�к�A)��/�����l�����Ƃ��"����y��г��U���`�ݾl�׾ �ξ�{Ⱦ�… |

## tools\terrain\.cache\regional\ftrial\tile\-8_-3.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 9134 | �?���?"��?�<�?W�?(��?�'�?�{�?�z�?J2�?SY�?P�?Ώ�?׹?$F�?�:�?=�?�m�?bǴ?5��?�u�?X�?u��?�S�?�ݩ?C�?��?��?��?��… |

## tools\terrain\.cache\regional\ftrial\tile\-8_-4.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 10997 | $��S$�Jy$�w�#��8"��! ��K�Zg� ��/���[�^�#:�%	�؀�p	��(�g�*2�L�����������}辢;��)۾2�Ҿ��;� Ǿ0��� |

## tools\terrain\.cache\regional\ftrial\tile\-8_-5.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 9681 | �:�g1&�K�*��,��0�c7���@���F�x/H��*I�#�J�"}L�x�M�JN���N�JQ�>T���W��x\�Y�_�Wuc�҃d��l�jFo� |

## tools\terrain\.cache\regional\ftrial\tile\-8_-6.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 8954 | ?�2!?�q?&�#?�S%?tW"?�i$?*,-?�Z4?$5?�t0?��(?��$?�{%?��$?�-?�:?6�F? |

## tools\terrain\.cache\regional\ftrial\tile\-8_-7.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 8459 | T�6�U��oW���X���Z��*\���]�gA_�/�`�yib�d��e�~dg��h�_�j�zl��)n���o��hq���r��t��)v���w�yy��vz��{�.}���~… |

## tools\terrain\.cache\regional\ftrial\tile\-8_-8.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 9235 | �[0!��� �O-�u��#�����L��8�):�E`�C�����t |

## tools\terrain\.cache\regional\ftrial\tile\-8_0.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 11305 | �� |

## tools\terrain\.cache\regional\ftrial\tile\-8_1.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 11924 | ��>����³��첾t���������� |

## tools\terrain\.cache\regional\ftrial\tile\-8_2.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 9886 | �(�,�p�2�u1��!/�k�1�r�9�@?���A���E���N��U���U���V�\�X��Y�$ Y�r�X��CY�qY�x�Y���Y�b\Z��9Z��CZ�FZ�ݤZ��[�N… |

## tools\terrain\.cache\regional\ftrial\tile\-8_3.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 8844 | ���e��ħ���A���✾�w���<t��� ���S��4����y��6 ��4��X�� |

## tools\terrain\.cache\regional\ftrial\tile\-8_4.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 6972 | �����������C���M���ؑ��[���N��X����������������Lㆿ����􄿰6��FɁ�:���vx�<m��_�7�R��I���9�:�#�̝��׾m����Q�… |

## tools\terrain\.cache\regional\ftrial\tile\-8_5.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 9465 | '>$�>0L�=���=�V�=�x=X,=�ֱ< ��:n��Xo$�P�z�Ȑ���]ӽ����Q�"*���?��2U�Xj��K�{���dU���ş�l7��b������Feɾ��Ӿ-… |

## tools\terrain\.cache\regional\ftrial\tile\-8_6.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 9972 | �?���?��?^��?m2�?���?��?\f�?��?�m�?��?�_�?�֝?�h�?���?n�?ߛ?�5�?&��?��?���?h��?]�?�֓?��?Ծ�?��?�i�?���?\e�… |

## tools\terrain\.cache\regional\ftrial\tile\-8_7.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 8090 | ��A �gT�C��G�����U���������c��9^� ����v*���A��d龺����ݾ��׾[Ѿ�̾��ƾD2¾�׼�߅���1���ߩ��H��~֝�:��/5�… |

## tools\terrain\.cache\regional\ftrial\tile\0_-1.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 10068 | D  |

## tools\terrain\.cache\regional\ftrial\tile\0_-2.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 9913 | �( �,�x5��?�\� @��G�N |

## tools\terrain\.cache\regional\ftrial\tile\0_-3.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 8832 | ?DY!?K?f?S? |

## tools\terrain\.cache\regional\ftrial\tile\0_-4.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 9167 | �i�!��s�L�ߒؾ�������F���_�,Y�')��������nﾄ&辏�߾��׾i�Ͼ�dž����X[��<�������Xᘾ�@��\��K�y���g�7�V�]0B��/�N |

## tools\terrain\.cache\regional\ftrial\tile\0_-5.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 8097 |  [ |

## tools\terrain\.cache\regional\ftrial\tile\0_-6.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 8753 | ?�.(?j�*?��4?`�:?J%>? �>?�>?�9?l�2?��)?�0$?�J*?�z%?� ?��?�?��?j�?�6?�?p	?��?,� ?<�>0:�>���>7�>… |

## tools\terrain\.cache\regional\ftrial\tile\0_-7.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 12385 | >BF+>�;3>�};>:sC>6�K>#:T>�\>@;f>E�n>��w>x��>3]�>�f�>�\�>O��>��>�Ӡ>p�>轭>�h�>�4�>�M�>\^�>���>��>+�>K�>��… |

## tools\terrain\.cache\regional\ftrial\tile\0_-8.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 9036 |  t) o0 g 7 ] ? R F G H > E 3 2 )          &  I 4 Z C Z H V E O A H A C F = I 9 L 5 K 4 K / M ( R … |

## tools\terrain\.cache\regional\ftrial\tile\0_0.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 7122 | ��r#�A�#��$�yZ$�$�$�j�$��$��$�j�$��3$�ǣ#���"�T�!�c� �&S��������������/�h�����$��O�	����k�� ��^… |

## tools\terrain\.cache\regional\ftrial\tile\0_1.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 10999 | ������I��ֱ��d�������y��L�3m����~W����������[��T������l:��T����먿�-���c������?������bU��􅣿:⢿�����J��N֞�d�… |

## tools\terrain\.cache\regional\ftrial\tile\0_2.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 10359 | ���]��}��0����ˆ�L놿\���A���n��䜇��Ї���C��>��x�������d3���w��l����牿!���X��V����Ǌ����z-��F8�� ��)؊�Z����… |

## tools\terrain\.cache\regional\ftrial\tile\0_3.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 8944 | ?�??��?��?�?`�>�K�>hv�>`�>��>���>L��>���>�u�>�)�> ��>;�>讌>�&�>�v>��e>PT>�*C>xC1>�>x&>���= (�… |

## tools\terrain\.cache\regional\ftrial\tile\0_4.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 9232 | ��$���%�j'��)���,�7�.���-�3.�p�/�>�1��>3��04���5��7�%f8�LL9���9���:���;�f�<���<��>��`=�.�<�E�<�X�<��]<�… |

## tools\terrain\.cache\regional\ftrial\tile\0_5.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 8852 | �>?��>�S�>oD�>�~�>�J�>��>A�>�q�>l�>o�>`��>p�>%�>{��>�>W��>�Ŗ>c��>��>���>�g�>�$�>�9�>)Q�>�߯>�B�>'j�>���>… |

## tools\terrain\.cache\regional\ftrial\tile\0_6.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 12333 | w?��y?pN�?��?*��?�*�?&��?[�?_��?�ߢ?���?@��? g�?�&�?���?U��?� �?rm�?��?�v�?�c�?�/�?���?���?ʧ�?r��?@J�?d܊?�z�… |

## tools\terrain\.cache\regional\ftrial\tile\0_7.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 9946 | �?h͟?a+�?�ޢ?�٤?�ԧ?q̩?��?��?,��?��?��?O:�?Aޞ?���?>7�?���?`d�?�2�?�E�?���?>��?/`�?���?�7�?�4�?l_�?�?nF�?�… |

## tools\terrain\.cache\regional\ftrial\tile\1_-1.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 9956 | _?Dn`?`?U�b?% |

## tools\terrain\.cache\regional\ftrial\tile\1_-2.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 9882 | 0��o/���.�P8.�p�-���,��+,�nm+�k�*��6)���'���%�X�#���!�v ��q���� |

## tools\terrain\.cache\regional\ftrial\tile\1_-3.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 7221 | ���������S,���Ь��n��1!��ר�/���X7��E���'T���⡿�Ӡ�7z���������ʙ��o���`��OF���Z���2��mM������ቿi"���J�����V1��… |

## tools\terrain\.cache\regional\ftrial\tile\1_-4.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 9595 |  c ~+ �0 y/+ P%: 68 90 A,! T< u@ ~A B B B �B �B �B �B �A �@ �> �; �8 �2 �)  s … |

## tools\terrain\.cache\regional\ftrial\tile\1_-5.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 9700 | K?q�O?��R?�P?(�M?�*K?W�I?�G?��E?��C?��B?�A?�v=?�:?�q7?:g6?^4?d<3?��/?(.?��*?]�&?�-$?��"?Jc?��??�?L�?… |

## tools\terrain\.cache\regional\ftrial\tile\1_-6.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 8936 | =��< |

## tools\terrain\.cache\regional\ftrial\tile\1_-7.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 10591 | R?�	T?��U?D(X?�Z?�[?�1^?z]`?L�b?��d?Bqg?��i?�l?n�n?�,q?6t?�hv??�x?�z?� }?�Y?곀?�ā?t��?���?���? |

## tools\terrain\.cache\regional\ftrial\tile\1_-8.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 9993 | ��I"���!�,� ��/ ����(��C��+ �/���+��b�zR������J���5����2� |

## tools\terrain\.cache\regional\ftrial\tile\1_0.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 10595 |    "   "   "   !   !          )  .  2  	5  3  0  *  $                       |

## tools\terrain\.cache\regional\ftrial\tile\1_1.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 9544 | ?�?�t?�h?+�?Ҟ?Ô?`u?x?��?r�?��	?"�?�?��?2B?��?�eb=�0j<�/R9�z`7��4�YW2��0�W.��J)�*�&��!#�4�… |

## tools\terrain\.cache\regional\ftrial\tile\1_2.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 8713 |  '( %, �  �  |

## tools\terrain\.cache\regional\ftrial\tile\1_3.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 10802 | ؾD�׾��־2־��վ,2Ծ��оL�;�;+�ɾ��¾8��t ��=	��� ����㨭��慨E���/��L윾�ǚ��n���I���1��hY{�^	q�+`��3Q� |

## tools\terrain\.cache\regional\ftrial\tile\1_4.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 9039 | ���ѽ,�������m��Q,�Z�м�!D��{�;���<��4<bl�<���<*=߬>=5"U=��t=��=�p�=��=��=�n�=�t�=U.�=C��=�_�=NI>U�>�N… |

## tools\terrain\.cache\regional\ftrial\tile\1_5.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 10404 | ?�F?��?\�?4�?�?��?5?2C?��	?_?F��>E��>>��>���>���>��>���>���>~�>H��>^�>�>6�>Uֻ>���>���>�Y�>��… |

## tools\terrain\.cache\regional\ftrial\tile\1_6.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 10348 | �=F˰=�S�=���=�q�=��=��>��	>��><�>�$>�/>k�5>2@>v�G>`�N>�Z>�oo>2u>)a>-�>��>�d�>��>Iɘ>��><�>�í>)ֺ>y�… |

## tools\terrain\.cache\regional\ftrial\tile\1_7.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 8824 | ��\���R��(��t��������� �桀��q�%b���P��zB��,3����4< |

## tools\terrain\.cache\regional\ftrial\tile\2_-1.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 8802 | ?ET#?�#?�2$?�$?�1%?W�%?I�%??<&?�\&?"u'?�N(?e(?�(?�)?b*?#+?��+?�,?�!.?vG0?�2?�:5?"�7?��:?�:<?�b>?JXA?�… |

## tools\terrain\.cache\regional\ftrial\tile\2_-2.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 9049 | m�q���y��W�����.���㮽K����Ӷ�E[��*���s�ý�ֹ�ѻ�y���ɹ��/��ㆹ��I��@����ס����@��🽺�������쓽�@��Ny����������… |

## tools\terrain\.cache\regional\ftrial\tile\2_-3.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 9686 | �ѓ�M��A��z���[�x�� �Y���k��Q�-&Ծ8Ⱦ����Ŷ�4��w7�����8)��2����h�V�\�֌I��.�������轰�ýl���V��p=W�… |

## tools\terrain\.cache\regional\ftrial\tile\2_-4.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 7964 |  o |

## tools\terrain\.cache\regional\ftrial\tile\2_-5.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 6950 | �yO���������)������u�/?����O3��B�j8!�gf(�k)���)�;�)���)�̗)�05)�Q�(�X�'��'�D�%�6�#�}w"�M"��!�u… |

## tools\terrain\.cache\regional\ftrial\tile\2_-6.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 7986 | �}' �N��Q��]��!�n�Ľ"+��㢼��&;�k�B��;���<�<d=��=Sl�=��=qE�=È>:t>͸">9�'>�S7>�/U>i�s>n��>W�>�>f#… |

## tools\terrain\.cache\regional\ftrial\tile\2_-7.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 11196 | ���/������rO��訿Fܤ��j�� :���ܝ�9���u��^��򕎿\g�����T��D\���ʀ�5�/�w�u�nr���h��-`�UcY�:0U�M�5)E�M4�J�"��… |

## tools\terrain\.cache\regional\ftrial\tile\2_-8.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 10058 | �$��������q |

## tools\terrain\.cache\regional\ftrial\tile\2_0.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 10418 | �.E%��S'���(�M�*�)�+���-�8�/���1�Q3��F5���7��$:�{�<�Y�>��BA���C���E�m�G�O�I�ƉK��HN��TP��R�9T�bV���X�[�D… |

## tools\terrain\.cache\regional\ftrial\tile\2_1.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 7858 | 2?L�7?��:?, |

## tools\terrain\.cache\regional\ftrial\tile\2_2.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 8548 | ?�� ?)3?c:?��?��?�P?l�$?G�(?H(?�"?��!?��?�?/�?�I?�&?B��>���>;�>�9�>�B�>�R�>Ľ�>�ۮ>�ޡ>�K�>�S�>`]�… |

## tools\terrain\.cache\regional\ftrial\tile\2_3.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 10627 | �RQ%�t(�F�+�CA.��]0�B�0���1���2�5]3���3���4��5��5�g�6�/+8���8���8�$:��<;��<�/�=��x?��3A�{C�b9E��^F��H�m… |

## tools\terrain\.cache\regional\ftrial\tile\2_4.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 9874 | ��$��9���罿����*q���3���ж��<d��/��^Ȼ�?����J��/��������d��!��t깿~���ң��@���P���:��������~������f��޸� … |

## tools\terrain\.cache\regional\ftrial\tile\2_5.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 9271 | >XP�=�]L= ���,�0�d�8	��4꺽�����6��4�!�²6�~�J���[���j��z�B�������*��� |

## tools\terrain\.cache\regional\ftrial\tile\2_6.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 11476 |    * ; @ E L9 U9 U9 U9 U9 U9 U9 T9 U9 U9 U9 U9 U9 T: N; L      s  �  �  � … |

## tools\terrain\.cache\regional\ftrial\tile\2_7.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 10826 | �?���?K�?<{�?js�?��?=��?F��?���?`�?t�?��?Z��?�Ӊ?�k?7_?7�[?!{W?ܝU?�/U?��R?�LV?�\?C�x?�ݐ?Q��?�ۑ?Dj/?	s\?… |

## tools\terrain\.cache\regional\ftrial\tile\3_-1.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 8128 | U�j�X�`;]��=a�R0e�Ei���l�)�p��qt�YEx��/������������c��p2��N���*Ê������C�����Δ��n)������RI���ؗ��e��,ݚ��O�… |

## tools\terrain\.cache\regional\ftrial\tile\3_-2.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 8708 | �>��>l~�>Y��>X�> |

## tools\terrain\.cache\regional\ftrial\tile\3_-3.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 10798 | ���$��C��vW������������3��#��u���~�� 1��ZX��"Y��V���+��f��)S�����������=��a��"U}�U]y��s��=a�H�>�QA�… |

## tools\terrain\.cache\regional\ftrial\tile\3_-4.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 8539 | >��>Ȇ�>j��>&F�>���>De�>���>��>/w�>\?�>!?��?"t4?��>?�;?��>�>(�E>x�*>D�">�>\#>`>�P�=X��=(��=��=X�… |

## tools\terrain\.cache\regional\ftrial\tile\3_-5.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 9489 | ?�!?&� ?� ?��?��?�`?.;?��?��?�?'�?�?�G?��?Wx?��?vJ?%K |

## tools\terrain\.cache\regional\ftrial\tile\3_-6.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 7144 | q�Z�o�� |

## tools\terrain\.cache\regional\ftrial\tile\3_-7.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 9525 | s��Cp�l:n�j��_�ĊJ�7� �fݾ�+�%�>f��>���>Q� ?�A? �?&�?��?�,?���>7�^>��=�Ro�Z���雾����������)��;… |

## tools\terrain\.cache\regional\ftrial\tile\3_-8.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 8157 | ?��"?7�(? �-?ż1?��;?�JB?JF?�K?v�P?�U?�(]?��b?�\k?}q?�ux?�/?���?M��?��?�?i��?^��?bƞ?;�?gz�?���?�y���]�… |

## tools\terrain\.cache\regional\ftrial\tile\3_0.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 10895 | ?.�?�k!?p'$?��'?^B+?��-?l�0?a3?4�5?�:?�N>?LAA?'D?`�F?��I?`pL?D�O?�R?j�U?8cX?�qZ?]?�/_?��a?_d?��f?��h… |

## tools\terrain\.cache\regional\ftrial\tile\3_1.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 8511 | _�W�_�4Tb�Ud�#$e��f��Kg��kh�j�i���j��Vl�y�m�r�n�{o�~_p���p�ͭq���r���s�v�t�4Ku���u��gv��~v��bv�o:v�Fv��v�… |

## tools\terrain\.cache\regional\ftrial\tile\3_2.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 9106 | >�$->�5>8E>>��I>�KS><�[>�d>T+q>t{>$/�>k�>���>v��>X?�>T�>4��>"�> ��>��>B��>��>lX�>�2�>2�>���>�?��?�k?… |

## tools\terrain\.cache\regional\ftrial\tile\3_3.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 8399 | s��j��Q���"���̾0�o�=$��Uڽ���� ���*�<m}�<����X�}M��5\��=O�c�a��~d��d�u�d�ۈd�A�d���d��d�t�d�ڙd��Yd��… |

## tools\terrain\.cache\regional\ftrial\tile\3_4.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 12118 |  	                                                    	    |

## tools\terrain\.cache\regional\ftrial\tile\3_5.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 7989 | ?�i?��?�.?��?�?h?eJ?�q?2�?�{?��?,n�>���>��>6��>�{�>߶�>�g�>��>�u�>�}�>�d�>` �>H��>8w�>��>�ė>T��… |

## tools\terrain\.cache\regional\ftrial\tile\3_6.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 9793 | =�Dg=`��=h��=�F�=��=�- |

## tools\terrain\.cache\regional\ftrial\tile\3_7.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 8783 | ?��#?��$? P%?�"&?'?_�'? �(?G)?91*?�@+?��,?��-?�R/?'Q1?&�3?�:?��E?�XP?29N?ذE?��C?:_C?��C?ڟD?ܵE?TG?RyH?�SJ… |

## tools\terrain\.cache\regional\ftrial\tile\4_-1.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 8974 | z>r�y>LJx>�Jw>ȓu>R�s>��p>F1n>S�k>��h>��d> �`>>l\>��W>��Q>��L>5G>�F@>�Q9>�B3>@B.>Z�*>`���9X���7���B���Z���}�… |

## tools\terrain\.cache\regional\ftrial\tile\4_-2.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 8531 |  T U P F	 6 %                                              … |

## tools\terrain\.cache\regional\ftrial\tile\4_-3.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 8660 | �?<A�?���?��?ϵ?��?z*�?�g�?0��?�^�?d��?��?���? �?�[�?�4�?u̼?�*�?tú?�;�?�i�?A�?�ï?2t�?x��?�?&/�?x�?J��?��… |

## tools\terrain\.cache\regional\ftrial\tile\4_-4.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 7635 | ?A%?��+?!�-?*�/?w�3?u9?�R;?�_??/�C?�sE?U,I?ctL?9^N?�QS?�dW?W�Y?�-_?��a?:f_?�]?=Z?��S?O�M?��J?��H?��E?�D?�… |

## tools\terrain\.cache\regional\ftrial\tile\4_-5.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 9100 | ?��%?U�'?��(?��*?��+?�r-?�.?�/?9 |

## tools\terrain\.cache\regional\ftrial\tile\4_-6.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 6754 | ��8]��j��� ���"Ǳ���������^���0������߽�t�ľ��˾��Ծ�ܾ^����뾂������t���QO�F0ﾎ� |

## tools\terrain\.cache\regional\ftrial\tile\4_-7.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 11044 | ?W"?	N#?׾&?��(?�"$?3�?g�?���>�F�>5�>� ?h�?�m?=�?m�?'	?��? ?�I?Y?��?R#?>h?��!?i�'?�(+? �/?�… |

## tools\terrain\.cache\regional\ftrial\tile\4_-8.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 11116 | ?�?N�?�'?z�>���>�9�>�3�>>�0�>�v�>-E�>^�z>x�h>�0N>.�;>�>��>0��=X��=��y=P]$= ?�< �������� ���p� ����>… |

## tools\terrain\.cache\regional\ftrial\tile\4_0.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 8460 | ?^�!?j"?"&?��(?qg,?�8?�;E?^�R?��g?6�y?T��?)�?\��?v��?z��?��?�?�?x?^g?�]^?�O[?��Z?�Z\?^T[?�dX?�)V?�:U?… |

## tools\terrain\.cache\regional\ftrial\tile\4_1.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 7608 | ��3}��tn�"d5��!��f�	º�P��hZ�-t���?�ç�aj�Q�=��=��j(�g��� ���"���$��&�0J)��j,�	/��1�ߑ4�/f8��0;�… |

## tools\terrain\.cache\regional\ftrial\tile\4_2.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 9942 | 6���9���=��EA�t�D��jH�<�K�LO��8R�n�U�LX���[�d^�q�a�^xd��2g��j�l��m���m��fn��zn�wn�^nn��Kn�MEn�JGn�Xpn… |

## tools\terrain\.cache\regional\ftrial\tile\4_3.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 9044 | �� |

## tools\terrain\.cache\regional\ftrial\tile\4_4.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 9430 | �� |

## tools\terrain\.cache\regional\ftrial\tile\4_5.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 11595 | ^?x�a?a�e?:�h?�:l?�p?^ys?�v?�z?��~?�ځ?#Q�? ��?���?`3�?.�?��?l�?���?�C�?`p�?���?��?� |

## tools\terrain\.cache\regional\ftrial\tile\4_6.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 9443 | ��;%��)'�H�(��?+��-��)0���2���4�KQ7��:�	�<�	�?�NB�y!E���G��J���M���P�\$T��&W�vZ�`�]�=a���d�~Oh���k���o�… |

## tools\terrain\.cache\regional\ftrial\tile\4_7.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 8146 | – |

## tools\terrain\.cache\regional\ftrial\tile\5_-1.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 9366 | ?K "?� ?�� ?��!?�� ?�?0�?G?��!?�?�R?�?�?+�?�	?Z�?Gc?�?P��>4��>��>X��>���>�q�>�\�>���>P�>�… |

## tools\terrain\.cache\regional\ftrial\tile\5_-2.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 8718 |                                                                                … |

## tools\terrain\.cache\regional\ftrial\tile\5_-3.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 9133 | �� ���P�/��S��\�	���y��2�������0�&���l׾Z^ξ��ž0���V1��4���񝾭甾&N��S���T�o�X X�PI��0�	)�7#��9… |

## tools\terrain\.cache\regional\ftrial\tile\5_-4.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 10500 | ?&H?��?�U?,%?`�?�?�B	?�q?k�?4x ?�5�>�h�>�7�>]��>�H�>.�>�L�><�>���>�R�>*�>���>���>v�>�R�>y�>��>… |

## tools\terrain\.cache\regional\ftrial\tile\5_-5.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 10496 | ?��$?��%?�y'?`])?��*?�,?8%-?4L.?�/?Ti1?X�3?�4?��5?�f7?��;?�"@?�4E?+�G?(�K?��O?H�Z?@f?n(r?s,y?�w? vh?T�Y?�… |

## tools\terrain\.cache\regional\ftrial\tile\5_-6.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 8304 |  u' s, n3 e 9 Y @ =  !        < * A 2 < ; 9 = 9 = : < < : ? : C 9 G 6 I 2 D / @ . A 2 B 6 B 7 A 3 A … |

## tools\terrain\.cache\regional\ftrial\tile\5_-7.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 10123 | ��0'�d�(��5,��.��+2� �4���7�)�:��}=�\S@��C�ӴE�/�H�/OK���M��aP���R� UU�<�W�`�Y���[�~w]��;_��4a��c�ne���f�,… |

## tools\terrain\.cache\regional\ftrial\tile\5_-8.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 8954 | �ĥ ��F�T�Ȩ�����=�����������9	�N���b�����_�����f���e�.Z辮H⾨�ܾ��־ʳо�ʾ�'ľ&���Զ�^���h���J���瞾�S��8… |

## tools\terrain\.cache\regional\ftrial\tile\5_0.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 9338 | ?��%?��2�PC0���/�V]+��=)�~�(���'��%��� ��r�PY��_�ݾ�n������"�����w�/z�B�#��"'��'�h�1���:�� :�&�:�@�=���@… |

## tools\terrain\.cache\regional\ftrial\tile\5_1.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 9599 | ?v?H?C?b?��?��?uX? �?�>E��>R��>��>�>�>6� ?d�?Ep?H�?]�?�&?6W?H�?��$?�*?�F0?3�4?�:?h7E?… |

## tools\terrain\.cache\regional\ftrial\tile\5_2.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 9190 | �?;�?A&�?ݽ�?�ڋ?���?!�?��s?��a?��X?RUW?-�V?g�W?��X?�П>�v�>��>D�>���>bض>:N�>4Ի>vt�>��>C��>p$�>n�>��>7��>�)�… |

## tools\terrain\.cache\regional\ftrial\tile\5_3.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 7994 |  u! w! y |

## tools\terrain\.cache\regional\ftrial\tile\5_4.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 9931 | >LU6>x�K>Xga>��u>�^�>�Ή>ƅ�>�t�>`F�>�>*��><t�>J��>���>���>���>\��>��?�?�t?r�?�?�?b�?ơ"?,�%?�U*?�G4… |

## tools\terrain\.cache\regional\ftrial\tile\5_5.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 10170 | ?"� ?V�>��>���>���>��>{	�>���>P��>Y��>rS�>���>��>�Z�>g��>[��>3��>8��>1~�>N��>UH�>ǿ>��>���>��>�>���>… |

## tools\terrain\.cache\regional\ftrial\tile\5_6.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 12367 | >�3>��G>��,���.�`�0�} |

## tools\terrain\.cache\regional\ftrial\tile\5_7.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 9572 | :?2�6?��9?\�.?��?�?&�?��?,E?��>�i�> |

## tools\terrain\.cache\regional\ftrial\tile\6_-1.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 10070 | �����F	������M����򠿧���������������"��h0��?��4O���[���b���a���U��hS��q9������yÿܢſ�kǿ1xȿ(ɿ,�ȿ�+ǿLUſbĿ:… |

## tools\terrain\.cache\regional\ftrial\tile\6_-2.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 8557 | }>�x�>α�>˳�>D=�>R�>�w�>�Y >?����(ݼLi$�p/A�'SO���Y�%�k��}�2􂽬��������MB_����d ���Ѽ������9��Wy�N�� �… |

## tools\terrain\.cache\regional\ftrial\tile\6_-3.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 7892 | ��+#�Ĕ#�y#�3U#�Fb#�5�#���#��)$�a$�jm$�s?$��$���#�y$�-$���#���#��-#��#�_�"�Z�"��:"���!��/!��!�<� �'~ �… |

## tools\terrain\.cache\regional\ftrial\tile\6_-4.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 8441 | �?t�?�ϐ?���?�S�?zĊ?�a�?���?���?i@}?\�w?��q?pk?�]d?}`?l�Z?�7U?N�N?TJ?�lE?��@?�g<?�w7?�q3?�/?��+?��'?�'#?7… |

## tools\terrain\.cache\regional\ftrial\tile\6_-5.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 10239 | �r6�v�:�s�4��l/�M4'�LU#���(��S�������R�#$���,��7��>B���M��X��d���o� �z��"������@W���`��h����s�… |

## tools\terrain\.cache\regional\ftrial\tile\6_-6.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 10081 | b�>`��3[�L�W��U���Q�6�N�F�J�c�G�)�D�H�A��^?� |

## tools\terrain\.cache\regional\ftrial\tile\6_-7.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 9404 | <��9�Bp8��;4�h1��m/���,��-�f )���(�G�&��&�u�'�f�'��$&��C%���$�3&�=&��_&��5'���&��]�b��--ѽ��}���ץ��v… |

## tools\terrain\.cache\regional\ftrial\tile\6_-8.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 9700 | X��S�!�O�\�N�-L���I�UG��:D�ƥ@��g<��O8�!4��X-��'���F1 |

## tools\terrain\.cache\regional\ftrial\tile\6_0.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 9961 | �������&������]J¿�7ÿ�=Ŀ +ſ,(ƿ%�ƿ�ǿ�Mȿ߯ȿ�ɿhɿG%��.2�%<��C�f�J���O�]aT�	�W�sR[�m�^�Ja� Oc�^Of���h�ro��v�… |

## tools\terrain\.cache\regional\ftrial\tile\6_1.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 12340 | ��S7���:���;���C���M���Z���l��1���С��^����ㄿ<��M��_��Ѕ�C��rI��6���*����e��Շ�%Y��X䈿�a��$��������u���.����… |

## tools\terrain\.cache\regional\ftrial\tile\6_2.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 8801 | <`��<�o==`�-=���<`���i'�P���� |

## tools\terrain\.cache\regional\ftrial\tile\6_3.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 8869 | L?�'K?u�J?p=J?�I?�I?8CH?G?d�F?��F?��E?V�C?b�@?� |

## tools\terrain\.cache\regional\ftrial\tile\6_4.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 9938 | 7?�@0?�d(?b!?�i?;�?*?O? ?<��>$��>���>-��>�~�>7�>���>���>��>ʜ�>�r�>A��>Q��>�)�>hO�>�>"��>��>vu�>… |

## tools\terrain\.cache\regional\ftrial\tile\6_5.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 7449 | ؽ�5������(M ��������!��:��f�a<����ri��"������#���!�� |

## tools\terrain\.cache\regional\ftrial\tile\6_6.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 10133 | b���`���_���^�/]�͝\�o\���[� |

## tools\terrain\.cache\regional\ftrial\tile\6_7.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 7783 | m�D0l�*�g�j a�f�^���[��(W�v�N��WK��B��?���9�ԁ5�Zk2���0���.��+���+���(��&��$�/m#�j#�HF#�z�#��E#��P"��!�L… |

## tools\terrain\.cache\regional\ftrial\tile\7_-1.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 9654 | ?��%?�:(?��*?��,?$�.?��0?$@3?Hk5?�7?�'9?ǳ:?��;?�=?��@?mD?�F?%EG?�I?A�J?^{M?pN?;�P?QS?L�T?.1V?Z�V?�~U?�… |

## tools\terrain\.cache\regional\ftrial\tile\7_-2.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 9606 | E�TUF�L	G�V�G�x�G�x�H�n�I�"�J���J�<wJ�̲I�R�H���G���G�2�F�(�E��[E���D��	D�L�C��7C��B�8gB���A��B�iB�8�A�ؘA��… |

## tools\terrain\.cache\regional\ftrial\tile\7_-3.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 9976 |  Z! \! ]  ]! \# Z% V% V% Y# ]! a  d f h j i  f" b# _% ] |

## tools\terrain\.cache\regional\ftrial\tile\7_-4.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 7543 | ﾊ 꾤��Rb޾��־x*Ͼ�/Ǿ¾���2��6Ĳ�����r ��"Z��fj������]�����6��^��!����Ė�{f���>��А��H퓾���������������u����… |

## tools\terrain\.cache\regional\ftrial\tile\7_-5.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 11346 | ?(� ?,]?��?�W?Z�?��?)?W�?.�?O%?(f?;�?[u?~� ?��> f�>/��>��>��>�g�>���>V1�>���><�>���>�Ӿ>��>L… |

## tools\terrain\.cache\regional\ftrial\tile\7_-6.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 9032 | ��꾼4ve<�q,=S	(=��<�9�<�B�<R�!<,���v�U�.���q�0�߽E?�nֽI�ͽ�,ݽ-�U����ȼV3J;(�:���@1��4��	K���Y���g��⩄�t�r��… |

## tools\terrain\.cache\regional\ftrial\tile\7_-7.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 9669 | ?�#(?i*+?��.?Q6?v7?��7?c�7?��7?�6?��3? O2?N�2? �/?@l+?x&?��!?�M?>(?PJ?��?�?F�?� |

## tools\terrain\.cache\regional\ftrial\tile\7_-8.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 8571 | ���<����qc��}�����������,����Α��8����� ���V��[���ק���x���O���y���^��茇�����˅��ل�݃�� ���r��{䁿_�����m���… |

## tools\terrain\.cache\regional\ftrial\tile\7_0.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 8502 | >p�+><D4>�><>�C>T.K>�S>П[>��j>�x>>)�>,�>��>Zۑ>�0�>�2�>$!�>f��>24�>^3�>z/�>b�>0^�>P��>vA�>Z��>x^�>�S�>���… |

## tools\terrain\.cache\regional\ftrial\tile\7_1.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 9856 |  o	& j) f* d* b* `	+ ] |

## tools\terrain\.cache\regional\ftrial\tile\7_2.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 10958 | ?]3?�wA?ĤO?�U?jhT?�%O?��D?Q�<?��7? 73?�x/?F,?0�(?�b?��?j(?X&?ί?�m?m?�7?�+�>���>���>��>��>���>_�… |

## tools\terrain\.cache\regional\ftrial\tile\7_3.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 9888 |  c	( \/ V= P U ; [ #               	   	                     	                         … |

## tools\terrain\.cache\regional\ftrial\tile\7_4.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 10479 | ?��%?�*?��-?V�1?��5?@P9?��<?��C?�gD?fO?O�d?$�r?�g?�ST?�JM?��H?�F?��D?�~E?h`A?�K?Q�Y?��T?T�C?��=?��>?8w=?… |

## tools\terrain\.cache\regional\ftrial\tile\7_5.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 10087 | ?�&?�*?�-?^b1?�	5?��8?�><?��??��C?�5G?�K?B+O?�;S?rW?�-[?�U_?r^c?pHg?�;k?j4o?�]s?Hw?zV{?�?T��?<�?��?�X… |

## tools\terrain\.cache\regional\ftrial\tile\7_6.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 7962 | ?�c&?#)?-?j.1?�%6?";?\�A?��F?L	N?�/P?��P?�:X?��Y?S�[?/G]?n�[?&_?��_?�{^?�[?�=X?N4V?	Q?��O?��M?�L?��H?… |

## tools\terrain\.cache\regional\ftrial\tile\7_7.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 8515 | o�}bk��e�aFa�`�]�u�Y�bU�2bP�A�K�eF�_�B��;���4��/�#)���*��p.�̊1�{�5�Ki8�`�<�Ŋ@��BC�c\F�/�G��lJ�[�N��KQ���… |

## tools\terrain\.cache\regional\ftrial\win\f_-1_-1.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 9030 | .?SQ?�?��>�c�>���>�0�>~9>�Xf>%�R>b�F>K�@>&�<>�>7>�5>�/>�%>��*>�/>��$>z>�+�=���<                   … |

## tools\terrain\.cache\regional\ftrial\win\f_-1_-2.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 8662 | ?��?��"?8*?��1?@C7?�P;?KA?��F?Y]M?�Q?�T?�'W?�3Z?��\?�S`?rb?�d?"/d?<e?��e?�f?��g?��i?ųj?��j?��i?)[i?Z… |

## tools\terrain\.cache\regional\ftrial\win\f_-1_-3.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 8933 | p>�	�>.w�>��>4o�>���>�̻>��>!X�>]��>���>g�>i��>� |

## tools\terrain\.cache\regional\ftrial\win\f_-1_-4.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 8900 | >$Y[>�5�>���>��>�(�>к�>H!�>ѡ�>#��> V�>C��>^Dn>��b>�f>>�> jt>�Å>�N�>���>�U�>�΢>SL�>~�>�̭>w�>(ت>�{�>Y߱>�]�… |

## tools\terrain\.cache\regional\ftrial\win\f_-1_-5.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 8998 | >c�>�(�=f=�=��x=��=*(>�vR>�ED>`��=                                                        ˷c=/�=�&>36Q>I�… |

## tools\terrain\.cache\regional\ftrial\win\f_-1_-6.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 8596 | >�>��=��=P��=X7B=�}J=��&=H�V=��=        � 2=컹=/��=���=5�>��>�y&>eZ\>�˚>ؖ�>Ue�>+ �>�>�Q�>)�>o��>�/�>U… |

## tools\terrain\.cache\regional\ftrial\win\f_-1_-7.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 8950 | ?�G?�n?�#?x�'?*�)?��(?S'?�Q%?F/"?��?�D?0�?k?�?��>��>I��>ݪ�>��>��>�+l>[�I>Q�+>E�>��>u�>J�>'f�=… |

## tools\terrain\.cache\regional\ftrial\win\f_-1_-8.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 8916 | ?$�?��?��!?�-$?��#?rx!?�T?b�?��?s?��?z�?��?}Y?�? �?��?ǌ?��?}?S�?��?(@?��?�<?�k?��?… |

## tools\terrain\.cache\regional\ftrial\win\f_-1_0.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 8927 | ?}c#?>�"?2� ?�L?�>?��?�P?�5?~�?�� |

## tools\terrain\.cache\regional\ftrial\win\f_-1_1.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 8805 | ?�?��?��*?��4?1�B?úL?�~L?�B?U3?8�,?�H-?Se6?:�K?5�d?l�t?)dy?��t?��n?�im?��n?r�u?� z?�!z?]*q?!�b?�^U?tUK?… |

## tools\terrain\.cache\regional\ftrial\win\f_-1_2.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 8788 | ?C�'?ǭ-?�0?r�3?�\6?��8?-�:?�)<?�l>?S@?{�??��=?'<?�>?�>?k9=?��9?)8?\6?�y4?ұ1?��-?_�)?�$%?��#?j�%?�*?Q�… |

## tools\terrain\.cache\regional\ftrial\win\f_-1_3.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 8918 | t?  �??�u?�W?w�7?H�-?��#?�%?T�?V*?%��>��L>��=�G�=�̺=mݴ=s`�=�/�=5y�=3�E=                                 … |

## tools\terrain\.cache\regional\ftrial\win\f_-1_4.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 8627 | >)>��>/�>�>���=wAZ=            �<O�<�_=�t=F�W=2��=��=�^�=a>�=JO�=5)�=q��=�&�=� �=�>#�>� >�p�=… |

## tools\terrain\.cache\regional\ftrial\win\f_-1_5.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 8540 | ?�."??R?�?�7?�$?�,?o[?S�?ʑ?�e?��?�A?�?Un?�$?�N'?�-&?��!?�Z?�C?�?TY�>^$�>���>G�>Rѱ>]�… |

## tools\terrain\.cache\regional\ftrial\win\f_-1_6.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 8645 | >m{ |

## tools\terrain\.cache\regional\ftrial\win\f_-1_7.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 8979 | p>��g>���>��s>��8>.�=�=� �=�>�l�=E�=<��=���=�o>b,$>�l@>*�G>�XA>ŋ2>{x5>�t>K��=�3=�#~<                … |

## tools\terrain\.cache\regional\ftrial\win\f_-2_-1.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 9002 | ?��?��>���>j0�>�;�>�ik>�i\>�M>8 G>4TD> |

## tools\terrain\.cache\regional\ftrial\win\f_-2_-2.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 8918 | ?��?��?.��>%ܿ>PO�>�s>�3K>=�#>�V>���=*�=R��=[��=/>�4>��^>p>j�l>�^>��N>��M>��[>=�d>�Sy><^�>��>�r�>T!�… |

## tools\terrain\.cache\regional\ftrial\win\f_-2_-3.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 9054 | >�2>��=>�C>ϙL>2E>T57>�r.>"V1>�f8>��L>�g>eU�>��>���>�"�>w�}>�Ft>��p>��e> &W>��?>��3>~�)>P�)>��!>u�>=+�=�… |

## tools\terrain\.cache\regional\ftrial\win\f_-2_-4.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 8973 | +?{-?-�2?�}3?��-?��"?�D?�?���>a�>p�V>qt�=                                                               … |

## tools\terrain\.cache\regional\ftrial\win\f_-2_-5.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 8938 | >�>y=                            C�:��L<                                                                    … |

## tools\terrain\.cache\regional\ftrial\win\f_-2_-6.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 9013 | �>H��>�>^r�>8��>�X ?��>Q�>��>��>')�>�q�>��>�?�>��>	��>�y~>��p>_'o>�>���><��>�*�>���>y�>��>ۿ>Ќ�>�… |

## tools\terrain\.cache\regional\ftrial\win\f_-2_-7.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 8983 | >c�`>j�>�-�>�Q�>�8�>�м>VM�>���>�H�>�)�>��>��>�n�>n��>�n�>ő>`ڀ>�K~>�R�>A�>Z�>�"�>��	?�l?JQ�>+��>���>���>… |

## tools\terrain\.cache\regional\ftrial\win\f_-2_-8.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 9136 | t>�=                                                                                        dK,>S��>��><;�>… |

## tools\terrain\.cache\regional\ftrial\win\f_-2_0.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 8786 | ?!?6�?��?��?�?�D?_�?�R?�x?��?��?���>!��>��>JQ�>���>j��>��>��>ծ�>:ڶ>�0�>���>j>�>@�>y�>�ݘ>x��… |

## tools\terrain\.cache\regional\ftrial\win\f_-2_1.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 8784 | �>7��=                        ;H==KU>�R�>x�>��>��>c�W>                                        	�=��t>�X�>… |

## tools\terrain\.cache\regional\ftrial\win\f_-2_2.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 8718 | ?��?��?h ?�� |

## tools\terrain\.cache\regional\ftrial\win\f_-2_3.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 8893 | ?�!?6� ?��? |

## tools\terrain\.cache\regional\ftrial\win\f_-2_4.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 8849 | ?Ai0?�:?�x9?�0(?oH?�#�>���>Mۡ>��>G��>lEw>�X�=                                                            … |

## tools\terrain\.cache\regional\ftrial\win\f_-2_5.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 8698 | B>��B>�7> 6>q%	>IQ>��>g�8>&J�>(�>�R�>�L�>��>��?{w?{?�Ş>                g�>�?ZP?�_n?ԕr?s�X?�%?�q�… |

## tools\terrain\.cache\regional\ftrial\win\f_-2_6.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 8816 | >X�>a#>�o*>��c>��>mj�>��	?9�1?�G?<�A?�/#?&H�>�;�>���>�+�>�6?#�e?  �?  �?  �?  �?  �?�Rm?�88?�.�>        … |

## tools\terrain\.cache\regional\ftrial\win\f_-2_7.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 8680 | [>�O>�,O>?GJ>�F>$�E>e�;>��6>��.>Ã">�$>b��=MQ�=���=:7�=�_*=T��;                        j�<��#=.��=#8�=Ŏ�=�… |

## tools\terrain\.cache\regional\ftrial\win\f_-3_-1.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 8993 | >LK�=�2�=���<                                                                    �1>;�>G �>1 >���<        … |

## tools\terrain\.cache\regional\ftrial\win\f_-3_-2.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 8905 | ?��?�>#?��(?��.?[�1?d<5?-�8?�;?�>?>>?��??�@?�B?i�A?� ??��9?Ն2?q�,?.�'?�"?M�?W!?Z!?T#$?��$?]O%?��$?�… |

## tools\terrain\.cache\regional\ftrial\win\f_-3_-3.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 8862 | ?&�'?�_-?(d4?L0@?"�J?�>U? �_?�<g?��r?��x?T�}?ZR�?1e�?r�?���?�ȃ?v��?�7�?�%�?˿�?�Ą?7v�?�h�?�Є?���?�}�?���?��?Z… |

## tools\terrain\.cache\regional\ftrial\win\f_-3_-4.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 8721 | >)�+>s�8>zJ>XSH>�;I>I�H>C�I>�WH>lEI>�(G>�=>V� >e>)f�=��=;͕= |

## tools\terrain\.cache\regional\ftrial\win\f_-3_-5.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 9011 | �= ��=�ٵ="�=�>f�_>�<�>T��>p�>�4�>�-�>X��> Y�>���>%��>&��>0D�>�P�>2��>Gk�>6j�>Z/�>�:�>���>ɘ�>:�>�T�>�~�>v… |

## tools\terrain\.cache\regional\ftrial\win\f_-3_-6.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 8703 | �>��>��>�=�>vv>Pa> �=>h�>(�=�{s= V=���<��= s=P��=P"�=��= >�= x�=���=�3a=@:3= LB=��r=���=���=8�'>��C… |

## tools\terrain\.cache\regional\ftrial\win\f_-3_-7.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 8869 | >�u>�=�>�I�> 2�>�F�>"�>��?2s |

## tools\terrain\.cache\regional\ftrial\win\f_-3_-8.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 9064 | ?�i�>                � �;�P>�>�p ?rP?�Uu?  �?  �?  �?  �?jd?n�?��W>��,=                E!=�>�=r�=ɏ�=닑=… |

## tools\terrain\.cache\regional\ftrial\win\f_-3_0.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 8621 | t>:�m>vAb>��R>A�K>ˮC>r�7>��+>�s'>�U$>&� >2�>�M>��>�L�=���=�C�=;�=/�S=?='a�<T��<� �<���<�J<R<���<P��<~… |

## tools\terrain\.cache\regional\ftrial\win\f_-3_1.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 8616 | ->�>/?>�M>�Q>�%>�T->�)>�>[?�=���=@�i="ޖ<                                                    �:��=… |

## tools\terrain\.cache\regional\ftrial\win\f_-3_2.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 8429 | ?��?��?xT?�?�g?lq?�+?R<4?_X7?2�2?'�&?�?��?��>M��>42�>�W�>ӟ�>��>r�>�{�>r��> s�>�I�>��>N�>A�>�t… |

## tools\terrain\.cache\regional\ftrial\win\f_-3_3.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 8762 | >�1{>��>���>� �>q�	?��?(R |

## tools\terrain\.cache\regional\ftrial\win\f_-3_4.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 8792 | ?e\?:?;�?��?%?�p?���>�7�>F��>�9�>�w�>=��>ܓw>��p>>�s>�n>�e>�*Y>�W>�_>`�Z>�W>�iF>t?>�K*>��>N��=�U… |

## tools\terrain\.cache\regional\ftrial\win\f_-3_5.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 8670 | ?�:N?"ao?  �?9�}?:n_?��?lr>                                                        ��=                    … |

## tools\terrain\.cache\regional\ftrial\win\f_-3_6.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 8831 | �=a��=�o�=�)�=;��=v�=��=v�=��=*��=���=���=ǻ�=�h�=l�=u�=S>�/>�e\> �>���>��>�A�>�j�>w�>bX�>��_>�>*ƶ=�… |

## tools\terrain\.cache\regional\ftrial\win\f_-3_7.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 8744 | <n��<)H:=�q=R;F=�6�<td�<�L<�59;    ~;���;^Y�<Lx�<��<�P�<                                                … |

## tools\terrain\.cache\regional\ftrial\win\f_-4_-1.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 9137 | �=���=2!>b()>(�I>�s>:y�>�,�>'V�>�i�>��>^��>��?��	?>�?���>^Z�>/�?p8?�R?� "?~?��?��>�^>r�?>�<�>˟?�… |

## tools\terrain\.cache\regional\ftrial\win\f_-4_-2.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 8650 | t>�)>�o�=D�a=!ڸ;                                                                                             … |

## tools\terrain\.cache\regional\ftrial\win\f_-4_-3.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 8400 | ?��?�o?�^?��.?��8?��2?PU?ޝ�>���>���>f^ ?�$?�U?r�>���>�a}>)�>��>9b>��>�Bk=                          … |

## tools\terrain\.cache\regional\ftrial\win\f_-4_-4.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 8527 | ?@��>��=    s�;��>-�>R^�>�j�>��m>=%�=                                                                �<… |

## tools\terrain\.cache\regional\ftrial\win\f_-4_-5.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 8984 | �>��>�β>M��>���>�'�>�/�>h��>dw�>/��>��>��>�>���>*M?�4?S?�1b?�RQ?F�$?��>p^>�7&>�Q�=                 … |

## tools\terrain\.cache\regional\ftrial\win\f_-4_-6.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 8784 | >�'>��->?>>P�L>�V>�>_>ݰ{>��>�]�>�>%�>6/>��>A�>R�y>��x>��p>�p{>v��>�(�>$X�>���>��?��C? �W?(�N?�)?W… |

## tools\terrain\.cache\regional\ftrial\win\f_-4_-7.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 8743 | �>�,�>S'�>G�>T��>��>4�>f-�>�x�>�ÿ>�{�>L�>���>77�>�;`>eIF>��>���=/�&=��Q;    �<��e=�v�=��>���=���<     … |

## tools\terrain\.cache\regional\ftrial\win\f_-4_-8.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 8696 | �>u=�>=M�>SΊ>���>Lv>�Y>y�1>TP�=                                                                            … |

## tools\terrain\.cache\regional\ftrial\win\f_-4_0.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 8735 | ?�5??�?��?[��> |

## tools\terrain\.cache\regional\ftrial\win\f_-4_1.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 8904 | ??�x?�~ |

## tools\terrain\.cache\regional\ftrial\win\f_-4_2.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 8932 | �=CF=��I=?�=.%>i />���>0��>*�>�L�>�>?�?�+ |

## tools\terrain\.cache\regional\ftrial\win\f_-4_3.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 9121 | >>CC>!:�<                                                                ���=�Ce>g�>�>&q�>���>ۺ�>&k�>W.�>… |

## tools\terrain\.cache\regional\ftrial\win\f_-4_4.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 9007 | >8x7>��t>��>��>�Yk>��=                                "Ρ<�\^=~��= |

## tools\terrain\.cache\regional\ftrial\win\f_-4_5.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 8841 | �>9'�>�;>TS�=*'=    S�;�=�=&<                                                                       … |

## tools\terrain\.cache\regional\ftrial\win\f_-4_6.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 8727 | >3>��=f>�q>]>6 �=E�C=��S<3{�<_6;                                                            ���=�]… |

## tools\terrain\.cache\regional\ftrial\win\f_-4_7.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 8678 | B>8�B>�?>==6>�-'>�>��	>0�>3� >��>%>Y� |

## tools\terrain\.cache\regional\ftrial\win\f_-5_-1.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 8782 | �=�'�=G3�=`7�=̏=.?�=�g�=���=��=I�=��=w{�=�=���=:��=*P�=�O= |

## tools\terrain\.cache\regional\ftrial\win\f_-5_-2.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 8897 | =                                                                                                s;n� |

## tools\terrain\.cache\regional\ftrial\win\f_-5_-3.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 8708 | B>�@.>�K>>�,�=P�=�+�=b۹=�[�=&��=Z5�=�/=/l6=r	�<ĉ�;    &܇<�'�=�+�=��$>�`)>­#>��>	$�=��='*�=蛅=y�l=d�T=?\… |

## tools\terrain\.cache\regional\ftrial\win\f_-5_-4.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 8791 | ?$�?�A�>�ʪ>�C�>�)�>RI�>� �>�Х>䲊>�:>(�=                                                                     … |

## tools\terrain\.cache\regional\ftrial\win\f_-5_-5.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 8877 | >�'�=                                    �y�=}�3>SN\>�,>� �= |

## tools\terrain\.cache\regional\ftrial\win\f_-5_-6.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 8790 | ?:�)?K)%?1�?/�.?��X?  �?  �?  �?  �?  �?�YY?.l?��0>                                                        … |

## tools\terrain\.cache\regional\ftrial\win\f_-5_-7.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 8642 | .?of#?��?�q?�F??��?uv�>�W�>�q�>��>o:�>��> |

## tools\terrain\.cache\regional\ftrial\win\f_-5_-8.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 8665 | ?��%?E1'?�P(?9)?k�)?[q+?f�*?�B*?q�)?�L*?)�+?ؼ*?aW*?�(?(?��&?�f#?2f?E-?�?a�? �?zg?/2?#L?KS?4�?m… |

## tools\terrain\.cache\regional\ftrial\win\f_-5_0.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 8841 | ?�I-? |

## tools\terrain\.cache\regional\ftrial\win\f_-5_1.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 9058 | ?��"? |

## tools\terrain\.cache\regional\ftrial\win\f_-5_2.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 8816 | >��$>�2>&�g>��>H=�>��?p�?I?���>w9�>=��=                                            ��>���>��?�&?�]�>… |

## tools\terrain\.cache\regional\ftrial\win\f_-5_3.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 8815 | ?�Z?+<v?�qj?$6?jW�>                                                                                        … |

## tools\terrain\.cache\regional\ftrial\win\f_-5_4.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 8745 | �>hܿ>6<�>� |

## tools\terrain\.cache\regional\ftrial\win\f_-5_5.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 8940 | ?� :? C??M2?T�?m��>H��> �t>&>=                                                                N�E:�4�=… |

## tools\terrain\.cache\regional\ftrial\win\f_-5_6.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 8913 | >J |

## tools\terrain\.cache\regional\ftrial\win\f_-5_7.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 8680 | ?�� |

## tools\terrain\.cache\regional\ftrial\win\f_-6_-1.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 9051 | ?jo	?���>ǎ�>v��>Q�=>�2�=                            ��=��\>��>�*�>/�>���>/�e>`�>\s@=                      … |

## tools\terrain\.cache\regional\ftrial\win\f_-6_-2.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 8858 | �>{�>D�>=�>݄�>�-�>O��>���>?z�>���>���>�O�>�/ ?R��>�Y�>��Z>A�2=                !%R=&�>��?��0?`*C?{�B?�<?�-… |

## tools\terrain\.cache\regional\ftrial\win\f_-6_-3.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 8780 | ?��?$�?[7�>���>�K�>Э�>��>�;�>���>��>���>���>1g�>�ɻ>}��>�-�>�]�>��>G2�>�̚>��>@��>��>�M�>�z�>�ߡ>��>ԝ�>�… |

## tools\terrain\.cache\regional\ftrial\win\f_-6_-4.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 8797 | ?v�>�>                                    D��=LX�>w�?^�?� ?1R�>�>%]�>� ?v� ?�� ?�=�>ޙ�>�s�>���>��>/F�… |

## tools\terrain\.cache\regional\ftrial\win\f_-6_-5.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 8686 | ?��%?�(?ѭ)?�*?]c)?��(??�&?�%?B%?�X&?{'?�(?E�)?�+?l+?TQ+?�C+?� -?��-?�/?u}0?�2? |

## tools\terrain\.cache\regional\ftrial\win\f_-6_-6.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 8724 | >�>G�>�>Q�>h�>��>Gx>\Q>�u>?� >���=��=�C�=�s�=)wy=��=U=�=�s<��/;                            … |

## tools\terrain\.cache\regional\ftrial\win\f_-6_-7.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 9076 | ?�g:?�;;?�j#?=?y��>�S�>(�>Ե>��>c�>t��>��>P}�>�I>.	>��=�QY=��<                                      … |

## tools\terrain\.cache\regional\ftrial\win\f_-6_-8.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 8717 | >��&>�d>��>��>O�9>c#X>��m>��>W�>�w�>F |

## tools\terrain\.cache\regional\ftrial\win\f_-6_0.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 9054 | [=                                                                                                           … |

## tools\terrain\.cache\regional\ftrial\win\f_-6_1.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 8706 | >P�0>{dI>�Y>��^>��Z>#H>)�>��=�7�=�>M�?>Rg>[	{>�L�>L=�>E	�>OL�>J�>#w�>�?� |

## tools\terrain\.cache\regional\ftrial\win\f_-6_2.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 8775 | �=��>RI">�1>:�3>LaF>c�G>:8S>��I>�_G>��Q>��u>b |

## tools\terrain\.cache\regional\ftrial\win\f_-6_3.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 8797 | >B�->N0>"H@>$&>>�c=�3^<                                        �<fX=Ù]=/Wx=%��=�~�=;�=e��=k{�=΂�=��… |

## tools\terrain\.cache\regional\ftrial\win\f_-6_4.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 8851 | ?-@?%]?��>=�>�)�>�eq>`>gW>�J>`�;>�Q(>>g�>��>KF>�f>�%>�W>r^>a��=�=R�[=���<��<<              … |

## tools\terrain\.cache\regional\ftrial\win\f_-6_5.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 8629 | ?�#?,�$?�9$?Ź!?iX?��?�?��?��?�>?��?h�?lP? s?x?�?	�?��>���>%��>-�p>���=                w�>^… |

## tools\terrain\.cache\regional\ftrial\win\f_-6_6.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 8832 | >�D�>���>$�>c��>%�X>K�>��>��=                                                                            … |

## tools\terrain\.cache\regional\ftrial\win\f_-6_7.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 8534 | >>͝S>{�k>n�p>�G>`.�=��f=�==��=��<            ��=p<L>�l�>�A?�t?  �?�q?��4?�[{>                        … |

## tools\terrain\.cache\regional\ftrial\win\f_-7_-1.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 8835 | ?�� ?Bn ?A�?S�?u?��>�� ?���>"��>�k�>���>�G�>*��>]��>��>���>�� |

## tools\terrain\.cache\regional\ftrial\win\f_-7_-2.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 8869 | ?xa%?3�&?5�(?��*?� -?4�0?�{5?��;?��A?:5F?�I?u�L?``Q?�W?�4\?׻^?��\?��X?Z(S?�NN?��I?�E?�)@?�u;?�r8?��6?*z5?�… |

## tools\terrain\.cache\regional\ftrial\win\f_-7_-3.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 8872 | �>_f&>���<                ̹�<�s>s��>�>6��>�>�y�>���>ɱ�>"P�>�% ?��?r� |

## tools\terrain\.cache\regional\ftrial\win\f_-7_-4.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 8961 | t=�@5<            }�B=0��=u%E>W��>(]�>��>�v�>в>�>�^)>�HL=    �<8^�=N{�=\h=                            … |

## tools\terrain\.cache\regional\ftrial\win\f_-7_-5.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 8852 | ?Q?-@�>K(>                                                                    �=��J>�b�> |

## tools\terrain\.cache\regional\ftrial\win\f_-7_-6.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 8914 | *?��%?i!?�?�$#?��*?�MF?l?�?��t?��H?�r?+}�>�g�>�>�5�<                                               … |

## tools\terrain\.cache\regional\ftrial\win\f_-7_-7.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 9059 | <                                                                                                            … |

## tools\terrain\.cache\regional\ftrial\win\f_-7_-8.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 8901 | >(�>��>�3>�>�C>��>\�>��>�)>�x'>�+>��,>X�.>~l8>��C>��K>IoK>�<>�m,>VS">��#>�W>e>���=rK�=#��=(��=… |

## tools\terrain\.cache\regional\ftrial\win\f_-7_0.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 9109 | ?��7?si>?U�6?X� ?,�>/�>��M>�\�=                                                        ��=��>ta2>R��=�G>… |

## tools\terrain\.cache\regional\ftrial\win\f_-7_1.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 8999 | ?��+?��4?�R>?uwM?>�^?�Yp?Y�/?  �?�~?�`m?�:?ч�>        Q |

## tools\terrain\.cache\regional\ftrial\win\f_-7_2.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 8840 | ?�/?��5?f:9?�U:?��:?~>?��F?�	T?^�f?�z?  �?  �?  �?  �?  �?  �?  �?  �?<xF?                                … |

## tools\terrain\.cache\regional\ftrial\win\f_-7_3.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 8796 | ?u&5?��D?j�Q?�/Z?�R[? BS?$�A?�+?�U?0�	? y ?���>���>���>?��>j��>�B�>q�>��>���>W��>v�>���>�^�>�+�>��>Ѯ�>�Y… |

## tools\terrain\.cache\regional\ftrial\win\f_-7_4.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 8862 | ?��?�>?\�? �!?B�?�s�>��=                                X�C;r)>���>�]�>��>ǃ�>M�]>�Ak=                … |

## tools\terrain\.cache\regional\ftrial\win\f_-7_5.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 8879 | > |

## tools\terrain\.cache\regional\ftrial\win\f_-7_6.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 8842 | ?� |

## tools\terrain\.cache\regional\ftrial\win\f_-7_7.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 8841 | >���=��n=�u=.�=���=Z��=��0=˕�;(��<%��<�h=���=���=pW�=�8�=,��=���=�o]=Iz=4�=��;=T�=#��=08�=�,�=�>v�>c… |

## tools\terrain\.cache\regional\ftrial\win\f_-8_-1.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 8731 | >�04>�h>�'�>���>?F�>��>�2o>��P>!>��=�]=                        �<Q<mCg=�)�=�[>u!g>���>(�>�?$�?��?… |

## tools\terrain\.cache\regional\ftrial\win\f_-8_-2.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 8941 | ?Fp"?4!?��?J?��?{H?�%?�J�>���><��>_δ>�>Ag>r>*t=YF�:                                             … |

## tools\terrain\.cache\regional\ftrial\win\f_-8_-3.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 8963 | ?��?hT?�'?ˁ?��?T�?�k?)c?&�?ÿ?0?t�)?@�3?7P8?�@6?�W(?��?*�? ��>S��>���>ʍ�>X��>@/�>�u�>��>���>���… |

## tools\terrain\.cache\regional\ftrial\win\f_-8_-4.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 9028 | �=���=}"�=D��=�~>o*>�>��>2�>&` >��#>��2>}�=>:(A>�G?>Y=>��>>W�?>ϕ8>�'8>��:>J9L>�sc>GDw>��>�K�>o�>���>�… |

## tools\terrain\.cache\regional\ftrial\win\f_-8_-5.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 8772 | ?}C�>Qw�>P�Q>zS�=�[:= |

## tools\terrain\.cache\regional\ftrial\win\f_-8_-6.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 8729 | ?Ή�>2W\>���=gOc=�� =Gp=儌<                                                                                   … |

## tools\terrain\.cache\regional\ftrial\win\f_-8_-7.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 9052 | ?e70?�a9?��??�CC?��D?��D?BpD?�D?U-D?�B?m�A?�>?�:?.15?W30?#I+?z_'?=�"?�d?�O?�?��?�/?�?4'?��?�c?�… |

## tools\terrain\.cache\regional\ftrial\win\f_-8_-8.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 8938 | >�C>>�]>k�s>\Ȋ>���>Dߪ>P³>��>�g�>~�>�n�>g=�>���>vk�>���>x-�>c�>U��>��>�%�>��>�>� |

## tools\terrain\.cache\regional\ftrial\win\f_-8_0.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 8888 | ->3n�=                                                                                                       … |

## tools\terrain\.cache\regional\ftrial\win\f_-8_1.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 9031 | \?<-^?a�`?�-d?�(f?��h?�k?g7m?�n?��n?�ym?��j?Γi?hh?!g?�f?�f?M�f?��g?#:g?!*f?�!e?�/c?��^?тX?	oP?�JG?��<?�… |

## tools\terrain\.cache\regional\ftrial\win\f_-8_2.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 8828 | ?c� ?do ?�(!?�%? )?�.?�0?@�4?�46?��9?�>?d�G?NzR?ѻ_?��m?^y?  �?  �?  �?  �?  �?  �?��}?�ux?$Rs?5gm?eRg?�… |

## tools\terrain\.cache\regional\ftrial\win\f_-8_3.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 8703 | ?�0#?w#?�o%?�x&?.�#?G� ?b*?%1?��?�$?�,?ln?A@?�?��?rQ�>�c�>d��>�/�>�I�>d˙>я>V>�>�h>�A5>2>cu�=}�… |

## tools\terrain\.cache\regional\ftrial\win\f_-8_4.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 8593 | >b*>`!>�B/>4>�H8>e <>aW>>�C>�M>�3g>��>:_�>3��>���>���>�>'?� |

## tools\terrain\.cache\regional\ftrial\win\f_-8_5.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 8617 | X?���>o�~>                                    79�<)�X<R��:                                                �+T… |

## tools\terrain\.cache\regional\ftrial\win\f_-8_6.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 8752 | =���=���=� |

## tools\terrain\.cache\regional\ftrial\win\f_-8_7.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 8809 | =                                             |

## tools\terrain\.cache\regional\ftrial\win\f_0_-1.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 8986 | ?�7?2��>��>+�~>���>� �>Fo�>���>u;>                    -�!=)a�=/�%>}�:>�*>fq=                             … |

## tools\terrain\.cache\regional\ftrial\win\f_0_-2.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 8782 | ?�g"?�!?S�"?-� ?Yv?� |

## tools\terrain\.cache\regional\ftrial\win\f_0_-3.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 8890 | +?��*?�l?�j�>�,>mk>��>"��=�W�=�D�= |

## tools\terrain\.cache\regional\ftrial\win\f_0_-4.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 8821 | �>I��>���>F)�>��?SL	?�	?s#?�D? �?��?>?ݚ?I�?nc?f?�6?�T�>T��>��>�ĥ>�5a>���=                     … |

## tools\terrain\.cache\regional\ftrial\win\f_0_-5.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 8978 | ?<p?��?�?�j?��?�~?�?9�>/�>���>��>l��>	�>I��>��>���>��?<Z	?�?�z?%�?P�?�M ?Hb#?� |

## tools\terrain\.cache\regional\ftrial\win\f_0_-6.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 8635 | ?2g$?�'??&,?'3?E�:?��??qA?ϝ@?�J@?��C?�I?X*R?�[?Ug?ݏr?�}?  �?  �?  �?  �?  �?  �?�^v?��d?��R?�'A?�#0?)�… |

## tools\terrain\.cache\regional\ftrial\win\f_0_-7.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 9140 | ?7�#?�!?ֳ?�j?�"�>q��>ؗ�>d"�>�k�>1�>�ҏ>���>���>9��>AQ�>!>�>b]�>q��>���>��>�y?�??��?�:?��?�g?Ɇ?J�&?… |

## tools\terrain\.cache\regional\ftrial\win\f_0_-8.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 8913 | ?-+?+�/?��3?�!7?U�;?�>?��??AA??�*??��;?�5?�/+?�t#?h?��?^�?M?�H�>/��>���>���>��>�'�>@��>��>���>i��>… |

## tools\terrain\.cache\regional\ftrial\win\f_0_0.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 8941 | ?C�1?�a2?��+?��?��?_� |

## tools\terrain\.cache\regional\ftrial\win\f_0_1.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 8627 | ?xS"?�?{��>���>?W?>���<                                                                                    … |

## tools\terrain\.cache\regional\ftrial\win\f_0_2.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 8800 | ?ͦ.?xJ?/ �>�m�=                                                                                             … |

## tools\terrain\.cache\regional\ftrial\win\f_0_3.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 8660 | >X�1>ǵ |

## tools\terrain\.cache\regional\ftrial\win\f_0_4.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 8910 | >>�>>Sr9>�3>��">��>�>T�>L� >{�=s��=���=p��=Ӱ�=���=_��=���=���=��=�i�=TF>��=� >*�=gy�=�>�� >��&>!… |

## tools\terrain\.cache\regional\ftrial\win\f_0_5.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 8971 | ?x0?�77?T�7?�	2?3�)?e�"?}�?��?'!?W%?	�*?8p-?8�*?:= ?�?y�>��>��>�י>���>u�}>�c>�@>~C>��=���=���=rU�=… |

## tools\terrain\.cache\regional\ftrial\win\f_0_6.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 8677 | ?��'?�%?�� ?�!?a#?�%?��#?��?�X?�A?��>��>��>��>�ޘ>.��>3��>Z�>#>��f>,X>�tB>L�->#>Ll�=���=m�=�IK… |

## tools\terrain\.cache\regional\ftrial\win\f_0_7.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 8554 | W>8�>�l�=F�>w�>b�D>�s>�&�>CT�>���>�^�>���>�r�>re�>e�p=                                                   … |

## tools\terrain\.cache\regional\ftrial\win\f_1_-1.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 8527 | <Z'�<                                    �xZ={��=�}�=��=�W�= A�=�V>B�>:D>�R>+�>��>O��>/�>�̒>��>�E�>t.�>… |

## tools\terrain\.cache\regional\ftrial\win\f_1_-2.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 8849 | )>�>G�>t>�u>8]>�(>G.>R~?>T�*>��>,��=G��=���=��>~"'>8i1>��)>�b>�W/>��(>�*>ț,>7bG>`�d>��p>��q> �s>�… |

## tools\terrain\.cache\regional\ftrial\win\f_1_-3.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 9071 | ?]"?/"?G� ?52?Dj?L�?��?�?���>��>0�>R�>+��>>]�>Z�>X{�>/��>� |

## tools\terrain\.cache\regional\ftrial\win\f_1_-4.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 8937 | �>V+�>� |

## tools\terrain\.cache\regional\ftrial\win\f_1_-5.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 8957 | ?;+?7�9?8T?� |

## tools\terrain\.cache\regional\ftrial\win\f_1_-6.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 8796 | ?�� ?9;?:�?��?�Y?m�? ?Yk?t?��?��?�}	?�??p?��?�-?�z;?��D?X�L?DpL?6F?9�9?BG4?�z7?��<?OD?aL?�… |

## tools\terrain\.cache\regional\ftrial\win\f_1_-7.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 9298 | �=C�=�h�=�%<                    � |

## tools\terrain\.cache\regional\ftrial\win\f_1_-8.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 8934 | ?�m$?��?�?ط?��?�;&?Z�*?�� ?s�?��>                                    Q��=��H>�1>y�=                  … |

## tools\terrain\.cache\regional\ftrial\win\f_1_0.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 8692 | >4�;>=9*> |

## tools\terrain\.cache\regional\ftrial\win\f_1_1.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 8626 | ?o |

## tools\terrain\.cache\regional\ftrial\win\f_1_2.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 8628 | ?j�?�@?T�"?��/?��3?.(*?�<?�q�>C\�=� =                    �W�<$a>d��>��?!?y ?�S?f�>�H>I�;=        … |

## tools\terrain\.cache\regional\ftrial\win\f_1_3.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 8820 | ?o:?@?Q�?��?��?�)?3�?���>��>�%�>L�>���>��>��>R<�>P��>��>��>���>��>X��>���>��>ҙ�>��]>n�)>`��=�… |

## tools\terrain\.cache\regional\ftrial\win\f_1_4.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 9054 | >                                        ��<hT>�_�>��>    ���<8D�>�D?��9?'�1?��	?�˓>;��=                 … |

## tools\terrain\.cache\regional\ftrial\win\f_1_5.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 8713 | >�X>��">G�z>O��>��>�>]>��=�/5>�Ւ>?��>�O�>��?��0?:3@?�!B?�>?\^;?�z:?�9?��8?��6?�.4?�A0?r=-?�x+?��&?p�!… |

## tools\terrain\.cache\regional\ftrial\win\f_1_6.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 9014 | >Ђ3>!�9>n�5>/�9>O�H>��R>�	N>Y>><�:>eE>!�S>R�\>g�^>�B[>�dD>��%>'0>��=��=#��=���=�/�=gCe=�V.=嚀<           … |

## tools\terrain\.cache\regional\ftrial\win\f_1_7.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 8995 | >8ԛ>c�>�L�>�\�>�?��?�?�?���>��>�5j>'�$>�=V��<                                                     … |

## tools\terrain\.cache\regional\ftrial\win\f_2_-1.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 8613 | �>C�>��>���>F��>��>��>�l�>��>���>*�>���>�?�~?�$#?�D?1R?���> |

## tools\terrain\.cache\regional\ftrial\win\f_2_-2.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 8637 | ?t�?�'?F$?6+?��3?��9?Z@?��D?�KE?	�D?�C?[aL?�g?'�i?M |

## tools\terrain\.cache\regional\ftrial\win\f_2_-3.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 8705 | q?udI?�?�W�>�cA>�.�=�uc=��<�/<                                                                           … |

## tools\terrain\.cache\regional\ftrial\win\f_2_-4.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 8615 | n?��}?n�}?�OL?��n?  �?  �?  �? �~?�	j?�P?�8?/�?�Q ?&��>˄>s�">㫉=                ��<���=A�9>痁>���>7d�>(��>�@ |

## tools\terrain\.cache\regional\ftrial\win\f_2_-5.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 8827 | >��>A>��1>L~Z><_�>J�>tߟ>���>��>�7�>��>�`�>��z>į�>�d�>_�>�Ԝ>�`�>g[�>���>�b?#�M?  �?�}?�/W?��>         … |

## tools\terrain\.cache\regional\ftrial\win\f_2_-6.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 8748 | �=P=�=L=//=h��<�q�<                                                                                       … |

## tools\terrain\.cache\regional\ftrial\win\f_2_-7.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 8923 | >�<E=                    �+�>��?��.?�F7?��$?���>!dT>                                            �q,=/x�> �?… |

## tools\terrain\.cache\regional\ftrial\win\f_2_-8.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 8865 | >_>c�=���= ~n=�;^<�i;                                                            �i=L�>VP�=��=        … |

## tools\terrain\.cache\regional\ftrial\win\f_2_0.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 8559 | ?��#?��%?&?��'?�'?�/#?G��>�3G>                            -'^=�y'>�ً>WT�>~9�>��>Ci�>&�8>�NT=             … |

## tools\terrain\.cache\regional\ftrial\win\f_2_1.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 8014 | �=                                                                                                           … |

## tools\terrain\.cache\regional\ftrial\win\f_2_2.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 8310 | ?�Q"?�s?�k?p?z�?Y�?J�?k?��?�?:v	?jZ?�5?� ?��>��>���>^H�>�>�Q�>S�>' �>,��>Vj>��h>M�n>Ex>… |

## tools\terrain\.cache\regional\ftrial\win\f_2_3.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 8554 | ->�t$>bP>y+>�>k�!>�2>�G<>eL>�`>�r>�&x>�/t>(�v>a�>燈>Z#�>'^�>�i�>�a�>�A�>G�>���>�$�>*'�>�O�>�N�>�O�>��… |

## tools\terrain\.cache\regional\ftrial\win\f_2_4.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 8506 | ?"'#?� ?�X?�"?��?�� ?n�>DI�>�F�>���>+xm>�hE>X�>+��=��=�?�=QY=��X=��5=�4=��=�C*=C=�=��_=ӗR=!qo=5… |

## tools\terrain\.cache\regional\ftrial\win\f_2_5.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 8391 | >:d�=�=-	�=�� |

## tools\terrain\.cache\regional\ftrial\win\f_2_6.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 8668 | ?�-?s��>D�#>�Ѥ=��<                                                            ��1=��=a�,>cN>��>�0�>���>(… |

## tools\terrain\.cache\regional\ftrial\win\f_2_7.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 8584 | =��>���>4�2?��i?  �?  �?  �?  �?  �?&-/?�`m?qd?-�[? �U?��M?��G?,�??�Q8?�6,?�*?E6?���>��>��>�{>E\=�[B;… |

## tools\terrain\.cache\regional\ftrial\win\f_3_-1.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 8829 | o?��l?��j?A�g?�e?�Yc?,b?�_?��]?�\?�/\?;=Z?PmV?ɡP?J N?)L?�GK?��I?��F?�C?�o=?��6?�S0?��(?NG!?�7?�Y?��	?�… |

## tools\terrain\.cache\regional\ftrial\win\f_3_-2.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 8820 | ?�� ?z�?�?��?�y�>�>x��> (�>�v�>��>���>}��>׎Y>                                        o��=!R>g�>���>8… |

## tools\terrain\.cache\regional\ftrial\win\f_3_-3.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 8445 | t="�/>̀�>��?38A?Z,a?�3v?  �?��/?�k?	�I?�?fe�>8�>ʍ�>m��>ਕ>�$�>�>/��>[V�>�v�>-��>� |

## tools\terrain\.cache\regional\ftrial\win\f_3_-4.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 8411 | ?Z�?�?T��>^,�>h��>���>�>��N>W��=���<                                                                    … |

## tools\terrain\.cache\regional\ftrial\win\f_3_-5.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 8572 | ?�B(?��? �>�g�>Lށ>�*M>8�=%��<    d�=C�=���=                                                             … |

## tools\terrain\.cache\regional\ftrial\win\f_3_-6.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 8516 | ?[�!?�F?N�?�� |

## tools\terrain\.cache\regional\ftrial\win\f_3_-7.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 8630 | >�X>V�=��=Hô=�.�=]�=�I |

## tools\terrain\.cache\regional\ftrial\win\f_3_-8.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 8786 | ?�M�>�0�>��>B>ף�=a	�<            �X/=��=��4=                                                             … |

## tools\terrain\.cache\regional\ftrial\win\f_3_0.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 8862 | >Ok>��=���=�=:Q=R��<                        H��=��1>\6�>�=�>�T�>I��>s��>:��>Md�>��>e? |

## tools\terrain\.cache\regional\ftrial\win\f_3_1.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 8665 | ,?~�?�?�b�>5�>�'0>                                ��,=<�V>븱>+��>�?r	?�6? |

## tools\terrain\.cache\regional\ftrial\win\f_3_2.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 8600 | ?�H?+�?���>��>���>�8�>U�>E��>���>���> |

## tools\terrain\.cache\regional\ftrial\win\f_3_3.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 8530 | ?G3$?�-$?�@!?bp?iD?0>?Qa?�A |

## tools\terrain\.cache\regional\ftrial\win\f_3_4.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 8309 | >&M>�a>A�X>��;>B�1>D�(>�*>�P>?>Ծ	>��>(�(>ƅD>6�>>��$>�+�=<��=@�=mFs={�8=��=��<&=��=���=�->?�J>M~… |

## tools\terrain\.cache\regional\ftrial\win\f_3_5.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 8488 | �=nj�=��N=�6=��<�Z�<,�=ٍ=:v�=�3='��;    ��=o^�=J |

## tools\terrain\.cache\regional\ftrial\win\f_3_6.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 8543 | )>��>9�=KX�=K��=�Ҩ=�V�=9�=l>���=��=��>n>�>My)>`�:>��>>(�>>��->I&>yI#>��!>��>>�_>��>t��>��>,��>… |

## tools\terrain\.cache\regional\ftrial\win\f_3_7.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 8593 | ?�$?�#?��!?�n?ş?�y?/	 ?�!?�"?U�!?��?��?�U?��?�k?Վ?�\?7�>�>�>�>�ܴ>�:�>`��>���>é�>�	�>��>�Ԙ>�:… |

## tools\terrain\.cache\regional\ftrial\win\f_4_-1.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 8836 | t>���>k�>/��>���>�X�>�<�>1��>Ï�>�J�>�%�>��>kn�>�%�>���>�I ?��? |

## tools\terrain\.cache\regional\ftrial\win\f_4_-2.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 8916 | >ϴ">��'>i�)>k�,>��$>V>�N>: >�9�=jw�=ɱ�=Tʳ=y��=�]G=x�<    ��;Q"$;!�g:                                   … |

## tools\terrain\.cache\regional\ftrial\win\f_4_-3.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 8921 | ?ĕ?"?���>:�>��>B��=�j�<                                                        W��=<1>�{I>��`>��S>!�>7… |

## tools\terrain\.cache\regional\ftrial\win\f_4_-4.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 8641 | >�> |

## tools\terrain\.cache\regional\ftrial\win\f_4_-5.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 8540 | [?�W?C�C?os:?��8?�b3?�[?�?x��>3w�>�I>��H=                                                               … |

## tools\terrain\.cache\regional\ftrial\win\f_4_-6.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 8620 | >���=v�=���=&�'=                            ��=tm0>9��>���>���>ӌ�>��>��q>�g=        5�\=<E�=%�=�?;<    … |

## tools\terrain\.cache\regional\ftrial\win\f_4_-7.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 8854 | ?�*?��?�!?�"? ,%?qf(?0�*?��)?�h?}$ |

## tools\terrain\.cache\regional\ftrial\win\f_4_-8.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 8780 | >j>�(>��N>��Z>� G>��%>˽�= |

## tools\terrain\.cache\regional\ftrial\win\f_4_0.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 8899 | n?n�^?�@?s-?�G�>��N>m�=                        qP{=r�	>9�V>�>5�>2�?J\?I�?��>                       … |

## tools\terrain\.cache\regional\ftrial\win\f_4_1.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 9026 | ?��)?�1?Œ8?��A? �I?ƔQ?�%X?�]^?Gjd?��i?�On?}rq?��s?P�t?T u?>t?�_r?R�o?��l?l)j?�h?F�e?gtc?.$a?�`?J`?z�a?�B… |

## tools\terrain\.cache\regional\ftrial\win\f_4_2.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 8569 | �=��=��3=� |

## tools\terrain\.cache\regional\ftrial\win\f_4_3.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 8499 | �>5 ?�?B�/?b^<?�cE?�9H?�8G?qA?;:?�2?~'?�A!?��?��?��?&�?��?�Y?��>���>�ҿ>g5�>��>t}�>�΢>��>�ՠ>v0�… |

## tools\terrain\.cache\regional\ftrial\win\f_4_4.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 8857 | >��d>si�>_��>��v>SrR>��f>l��>Q� |

## tools\terrain\.cache\regional\ftrial\win\f_4_5.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 9032 | =�SZ=�NO=��i=s�=��="g*>KI>�gM>��P>��]>�\�>��>p��>$ڤ>r��>��>sd�>$M�>z�?�%?E?ŷ`?  �?  �?  �?  �?  �?  … |

## tools\terrain\.cache\regional\ftrial\win\f_4_6.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 9040 | ?�!?{�!?��!?@�?FK |

## tools\terrain\.cache\regional\ftrial\win\f_4_7.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 9050 | ?P�?��?�� |

## tools\terrain\.cache\regional\ftrial\win\f_5_-1.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 8808 | ?�q ?�)?��?�K�>��>�u�>y~H>D��=                                                                            … |

## tools\terrain\.cache\regional\ftrial\win\f_5_-2.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 8531 | >�T'>�2>��9>�<>�K>��[>/sk>��u>#��>���>゚>M��>t��>*��>��>!��> �>x&�>p�>�s�>��>�G?̿?g�?��?�#	?x�?� … |

## tools\terrain\.cache\regional\ftrial\win\f_5_-3.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 8812 | ?%�D?f^`?*r?_[s?_wh?�CW?V�E?�7?�(?��?��>QF�>P�>(X�>�Cz>��_>��1>'>H��=sĝ=KL4=��<                      … |

## tools\terrain\.cache\regional\ftrial\win\f_5_-4.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 8610 | �>	��>0��>.G=                                                                            �h�>� ?JZA?�l=?�#?… |

## tools\terrain\.cache\regional\ftrial\win\f_5_-5.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 8713 | ?,�#?	�#?��$?u�%?~(?�n(?�(?(?a�+?<�/?�4?�!7?vU;?PZ??�E?��J?¬N?��N?��M?/�L?¾L?�L?�kK?_L?�M?^OO?TGN?��L… |

## tools\terrain\.cache\regional\ftrial\win\f_5_-6.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 8829 | ?y�4?֞@?��<?�)?�I |

## tools\terrain\.cache\regional\ftrial\win\f_5_-7.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 8818 | �>� �>���>�j�>}0>^�=                                        ��>=[=>�E�>%��>�4�>-g�>C�S>��%>�M>���=��=A�… |

## tools\terrain\.cache\regional\ftrial\win\f_5_-8.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 8988 | >�8�=���=���=o�=/r=f�<�b<��<���<R!=Q�=�]�<z��<�M;                                                     … |

## tools\terrain\.cache\regional\ftrial\win\f_5_0.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 8985 | >CI=                            ���=�N�>}E<?}�W?]sN?��?��>                                �59>j��>��>�A�>Ջ… |

## tools\terrain\.cache\regional\ftrial\win\f_5_1.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 8921 | B=.<VQ�;2�y<Q�=���=$�"=                                    ��S=u��>@�6?�z?  �?  �?�~?AeK?D�?�@�>;��>zNr>… |

## tools\terrain\.cache\regional\ftrial\win\f_5_2.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 8905 | >                n�=@��=8��=                                                                    :�>8\?<\?… |

## tools\terrain\.cache\regional\ftrial\win\f_5_3.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 8945 | >�>>��	>���=o�=%Y�=�>t;0>��K>	�j>(ڄ>�D�>B�>���>�?��?��?v�>��g>                                c… |

## tools\terrain\.cache\regional\ftrial\win\f_5_4.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 9163 | ?�h'?Gb+? =+?��#? ~?�[?�+?ō?s6?u�?!?Xt�>���>�h�>^�>���>���>��>(2�>UӶ>��>$�>g˷>Ǹ>���>�P�>e��>���>… |

## tools\terrain\.cache\regional\ftrial\win\f_5_5.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 8885 | >��4>��H>�lV>àO>�]J>Q�8>)�%>��>v�>��M>��s>��>�݊>g�>+�>�`�>�ͱ>� |

## tools\terrain\.cache\regional\ftrial\win\f_5_6.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 8939 | ?�&?n�'?l(?d/(?��(?4-?J�2?�n8?F??$�E?\dN?�V?x6^?�e?6�l?�s?8�z?_��?y��?�u�?a�?�4�?4��?��?�M�?&��?r�?i… |

## tools\terrain\.cache\regional\ftrial\win\f_5_7.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 8732 | �=Q�="$�=�;�=ʳ="��=Zv�=�>�=tY=��=`�T<                                                                    … |

## tools\terrain\.cache\regional\ftrial\win\f_6_-1.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 8999 | >a�;>�X>17a>(X>fN$>��>�~>� >DX�=8��=�՛<                                �-=�	>E�m>���>��>���>c�>:Z�>�… |

## tools\terrain\.cache\regional\ftrial\win\f_6_-2.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 8648 | >��=���==��=                                _¸>��=?  �?  �?  �?�l?/�5?��>׶�>���>-i�>���>P,�>��>x�P>ڗ>E�= … |

## tools\terrain\.cache\regional\ftrial\win\f_6_-3.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 8650 | =�h.<`��<�L=���=���=�R�=A߭=�M�=5zp=v?0==`,;                            �;��8;� ;        ;��<��=H�`>XU�>… |

## tools\terrain\.cache\regional\ftrial\win\f_6_-4.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 8742 | >z�4>`7>�f$>�i>��#>�4&>u>_H>�#>��">� |

## tools\terrain\.cache\regional\ftrial\win\f_6_-5.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 8713 | ?�v ?@�?��?r ?�2?�<?�x?�o?�(?8�?�O?�5?�	?�,?�"?~�?X?��?�?�q?;�>`�>0��>7��>3��>M��>���>_… |

## tools\terrain\.cache\regional\ftrial\win\f_6_-6.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 8814 | �>>�?¯D?�[?fZO?�?;��>��3=    b�\;                                                                         … |

## tools\terrain\.cache\regional\ftrial\win\f_6_-7.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 8760 | C?��@?�p>?��;?�j:?h:?@h5?�W2?s�+?�(?0� ?u�?_"?�?�o�>��>�<�>���>��>�n`>�p*>�>�>�x>�>9>���=�N�… |

## tools\terrain\.cache\regional\ftrial\win\f_6_-8.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 9122 | ?�7?�?�>㔪>7;s>Z�5><P�=���=�ق=�k�=���=���=�b�=d$�<                                    �'Y=��\>��>	�>��>7�>… |

## tools\terrain\.cache\regional\ftrial\win\f_6_0.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 8706 | >��!>j�>o>�>�'>;G>,U>7MW>�U>��W>˖\>,rb>�d>K�j>3�k>�o>w{v> |

## tools\terrain\.cache\regional\ftrial\win\f_6_1.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 8628 | �>z�>k��>O{>�l>�b>Mjb>}ud>>�f>��p>�Rz>K!�>�?�>��>.��>���>�G ?� |

## tools\terrain\.cache\regional\ftrial\win\f_6_2.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 8968 | >>Z>            �B<��F>ߥ>{��> H�>���=                                            ��<H�<                … |

## tools\terrain\.cache\regional\ftrial\win\f_6_3.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 9183 | �=                                                                �R�>�r�>]�>~��>d�W>wi!>� �=Hi�=��9=�^�<   … |

## tools\terrain\.cache\regional\ftrial\win\f_6_4.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 8944 | >�T�=X�=��=���="˿=�g�=�v>��>� �>yY ?wJ!?A,?��?�p?���>>��>s�>�>���>Ƚ�>��>��>���>�{�>A�>��>���>�… |

## tools\terrain\.cache\regional\ftrial\win\f_6_5.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 8823 | =F��<[�<� ^=F�=T�=&r�=��<                �J�;`��<��<�-<��;                            �ҧ<P/=��=��n>�y… |

## tools\terrain\.cache\regional\ftrial\win\f_6_6.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 8905 | �>�B�>,��>`B�>&��>)��>���>j��>e+�>�̭>cC�>��>���>���>3��>F�>�w�>9�>���>�͢>�q�>�>�̛>���>�Z�>��>��>��>cK�>… |

## tools\terrain\.cache\regional\ftrial\win\f_6_7.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 8537 | >�'�=P��=�>�D#>%2>��@>�wU>�@p>~��>��>�ߔ>�>%�>���>i��>.��>�'�>�>���>���>*��>��>q�>���>��?�/?e�?�… |

## tools\terrain\.cache\regional\ftrial\win\f_7_-1.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 8973 | ?�?2j?��?:�?J?�%?q�?b�?Y� |

## tools\terrain\.cache\regional\ftrial\win\f_7_-2.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 8936 | >A��=��=0t�=Lk�=��= s�=>��=lB�=v�=o�=Y��=tէ=��z=�qU=�m1=�'=y��<��S<                                    … |

## tools\terrain\.cache\regional\ftrial\win\f_7_-3.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 8969 | >N�Q>k{v>f�>=~>�$�>�Ft>�t>�{k>��R>ZeJ>�U>	^>�D>��<>��l>B7�>�h�>"�)>            `=�%>о�>�`�>έ�>�0�>��… |

## tools\terrain\.cache\regional\ftrial\win\f_7_-4.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 8860 | ?��A?V�Z?p�n?�J}?  �?  �?  �?  �?  �?  �?^?�  |

## tools\terrain\.cache\regional\ftrial\win\f_7_-5.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 8808 | ?h��>��^>�#=        &D�:                                                                                   … |

## tools\terrain\.cache\regional\ftrial\win\f_7_-6.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 8877 | ?W�?u-?��?�w?H� |

## tools\terrain\.cache\regional\ftrial\win\f_7_-7.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 8868 | >Ƃ>J��>�"?�E?/�	?�v�>���=                ��E;,��=:��>܂?�;R?�s?�z?վ`?�=?,?���>���>��>� >             … |

## tools\terrain\.cache\regional\ftrial\win\f_7_-8.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 8889 | ?��?���>ͺx>���=ᖩ=� |

## tools\terrain\.cache\regional\ftrial\win\f_7_0.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 8889 | �=                                                                                                           … |

## tools\terrain\.cache\regional\ftrial\win\f_7_1.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 8807 | >Q>g�>�6>Ő>��>̹>��>�>��>15>�Q�=�e�=�	�=Fj�=���=�!=��<��:                ��W:                   … |

## tools\terrain\.cache\regional\ftrial\win\f_7_2.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 8768 | ?G�?�?�?���>_G?=N2?P�R?L�e?hph?v�[?��E?��0?�U?��?�q�> |

## tools\terrain\.cache\regional\ftrial\win\f_7_3.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 8747 | =        1"�;[[�:�B�<��<��v;    U<�z>Dp{>u��>���>�F�>W��>'�?�?Z?~�>ӣ>��=                         … |

## tools\terrain\.cache\regional\ftrial\win\f_7_4.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 8846 | >*�/>>�Ws=                                                                                                … |

## tools\terrain\.cache\regional\ftrial\win\f_7_5.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 8924 | �>�u�>R�>��>.j�>:�>���>WM�>@�,?�1\?��}?  �?��z?�2]?�<?2?״[>                                            … |

## tools\terrain\.cache\regional\ftrial\win\f_7_6.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 8524 | ?��"?0)"?��"?b#?q$?s&?��(?R�+?� 0?Pd6?�l>?��E?�sH?��G?�C?e�B?�{C?�uG?/�J?�#M?�P?�R?c�S?�GS?qS?l{V?8p\?… |

## tools\terrain\.cache\regional\ftrial\win\f_7_7.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 8928 | �>I��>���>2>�>1a�>֎�>��>��A>ܑ$>�-J>j��>؏�>���>��>@z�>,j?�7.?Ko=?��F?kM?�P?�P?X�N?��I?I |

## tools\terrain\.cache\regional\ftrial\win\h_-1_-1.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 2611 | ���/�5��2��'*��:�Խ�� |

## tools\terrain\.cache\regional\ftrial\win\h_-1_-2.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 2611 | Z�HS�RZ��^�"�h�18n��r�6]v���Z슿�^��X���vS��X���U���%��Z���Ι�����Z^���I��z���m��֖������ϕ���쎿`k���v… |

## tools\terrain\.cache\regional\ftrial\win\h_-1_-3.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 2758 | �1�羱4��վ�Ež�ľ@_��^Ʃ�������� <��P��(�m�4\c��s4�<k#�<�X������+���= ��=p\�=Pc	=�Qa� p�����0����� ���… |

## tools\terrain\.cache\regional\ftrial\win\h_-1_-4.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 2880 | +��$��D����Q�f� |

## tools\terrain\.cache\regional\ftrial\win\h_-1_-5.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 2755 | s���z�0����&���Z�������.����AJo�0�r�U�d���d��!a�@7��rn��r����d��`j������þ:�þ:�������^���X˶�r���G����… |

## tools\terrain\.cache\regional\ftrial\win\h_-1_-6.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 2625 | e��:\�9�S�ԙJ��EB�h:�X�1�H;*��y"�o���#�$>��0�h����쾎Yܾv�̾'��qi���w���4��v�u��2Z��U@���!�,��$9��`lB��S�… |

## tools\terrain\.cache\regional\ftrial\win\h_-1_-7.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 3008 | >Kh(>TM/>5�4>�#>>\�J>\>=�i>��y>$��>���>���>�H�>�	�>�&�>/�>q�>��>��>���>�h�>̪?ޛ*?�<:?��3?�?��?��?rK?… |

## tools\terrain\.cache\regional\ftrial\win\h_-1_-8.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 2651 | ̾���������Ʃ��娾����4£;^�ᾠ�龸���c���.��n\����������������W(�$�U������K��pW������f�п�7ֿ��ڿ1dܿZ �jR���濿���… |

## tools\terrain\.cache\regional\ftrial\win\h_-1_0.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 2769 | �>>^Ӭ>���>���>a�	?�9?�-?@�?���>��_>�e9>�b>x> �= ��=PG�=��=`zI=  |

## tools\terrain\.cache\regional\ftrial\win\h_-1_1.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 2690 | /�[4~��#���0���N��lm��􃄿����d���˵������Xȉ�ڊ�����~⍿���������g��'��ϑ�`j�����^ד�����z���d���ӕ��j��~����G��… |

## tools\terrain\.cache\regional\ftrial\win\h_-1_2.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 2831 | �,���C�w������)�:c �E$���%��#'��'�Z�(�x*�e,��T.���/���%���񿎎3�"�:���=�>��>��o;�/[;�d5��2�*�/�&D… |

## tools\terrain\.cache\regional\ftrial\win\h_-1_3.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 2812 | Ѿ"��H��<�K=dwK=��=�i�=��=z/>XjK>M��>�_�>*��>'�>��g>�'>�S > ?�=C�=���=��n=p�P=��+=���<�^<@Z���8�d�… |

## tools\terrain\.cache\regional\ftrial\win\h_-1_4.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 3024 | �N6ݾ�ؾd$Ծ�lϾ*/ʾ�@ž�,��y��7���;��r*���#��D���a�������Փ�[M��������o��\lx�)�m�v�b���W���L��%B��(7��a,��%!�… |

## tools\terrain\.cache\regional\ftrial\win\h_-1_5.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 2668 | ?�� ?K�?�!?d4?��?܊{>��^�T4����@Q����&����j�ةV��[�=��>�>??��>c?\,?� |

## tools\terrain\.cache\regional\ftrial\win\h_-1_6.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 2878 | ��W#�.$��l%���$�v�#���!�� ����/�Z�� ���0���:�;�?���?�>?�,�>��nA��%C���E�EH���I�jkL��{G�p�?�R'4�c-�W… |

## tools\terrain\.cache\regional\ftrial\win\h_-1_7.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 2955 | >p�*>��5>�u@>(R>x�i>�]�>r�>�\�>�=�>�� |

## tools\terrain\.cache\regional\ftrial\win\h_-2_-1.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 2880 | >i%>�&>�-&>��!>>�+>�->,>��*>��(>pd(>{$>N�">R$>P)>��->">~�>�>� |

## tools\terrain\.cache\regional\ftrial\win\h_-2_-2.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 2724 | ���W��:�� Ń��,�������2�-&w��	i��`�<^f�m_���a���c��Oe�/h��Cg���d���^��S��F�.C7���*�ҷ� (��Y�95���۾��ž… |

## tools\terrain\.cache\regional\ftrial\win\h_-2_-3.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 2643 | l�h�h��d�h�c�Bud��_��^�`]��:[��X��V��}V��gU�LT�\�T���V��3Y�BW\�F�^�2a��d�g���i��wl��eo�!Jr�*]u�^x�… |

## tools\terrain\.cache\regional\ftrial\win\h_-2_-4.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 3007 | b�3�a���a�	�a��Ta��"a� |

## tools\terrain\.cache\regional\ftrial\win\h_-2_-5.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 2709 | ]?��^?c0a?^cc?>�d??d?��a?�]?�pW?�R?h.O?FcM?��L?��N?piR?6�U?T�U?RP?&�F?%�;?�/3?*/?ֺ-?��,?�Z*?ȹ'?)Y%?8>"?ؒ… |

## tools\terrain\.cache\regional\ftrial\win\h_-2_-6.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 2813 | n>�b>��R>,�?>��4>�z$>ʷ>o	>���=�[�=�A�=ؗ�=�(�=H�I=�= a�< "�: =�pC��H����O�z�����﫽T����dϽ�����B��> �… |

## tools\terrain\.cache\regional\ftrial\win\h_-2_-7.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 2874 | ���0���j��l�o���h���T���P�0Z1����`�+����=��e>��>>`��<�0˼�ɽTvཛྷ~��� �؛��>=��C0���`���%ǽ(%D��@һ���<,��=0Y�… |

## tools\terrain\.cache\regional\ftrial\win\h_-2_-8.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 2673 | ��5F��,d��N���e��TL���!���뢿9����a�����x��s�����ڽ���X��L����F%������A[���ɉ��t#��ೋ�lX��,�������H*���e��:ׂ… |

## tools\terrain\.cache\regional\ftrial\win\h_-2_0.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 2630 | ��^� �/���?�/?u��>!�>z> ?°?&J?/�?�	?q?�?z�?��?��?ե?b��>�(k>ء�=�/�; ��p]r��	���Ƚ/�H�)��L2�… |

## tools\terrain\.cache\regional\ftrial\win\h_-2_1.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 2763 | �?Xw�?ʚ? |

## tools\terrain\.cache\regional\ftrial\win\h_-2_2.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 2816 | �?�+�?l��?�:�?�?踖?V��?�<�?Z��?Zm�?�Z�?�E�?���?���?2�?��?@�?:ؗ?�? ��?^��?w~�?�/?�m?�w\?9K?�CC?Q=?�9… |

## tools\terrain\.cache\regional\ftrial\win\h_-2_3.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 2797 | ྴC辇�㾶߾��پ%}Ծ@Ͼ�ը��ZR�.7 �T�@�!2Y�H�Y��mX��aY��^� |

## tools\terrain\.cache\regional\ftrial\win\h_-2_4.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 2738 | ޾E�۾Zؾ��Ծ�?ξ�žx�ƾζ��P |

## tools\terrain\.cache\regional\ftrial\win\h_-2_5.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 2859 | �@X%���%��g#�3�!��s �ft��(����k��iJ�̰��9�*�����z̾�پ��߾���� |

## tools\terrain\.cache\regional\ftrial\win\h_-2_6.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 2845 | ���%��'�j +���,�/�-�� 0�;1�"�0�u0���/�g/�p.���,��z+�\�'��P'�µ$�*�fS������Aۿ{�׿��ݿJ��X��J�俓G濜!�Z��^��X… |

## tools\terrain\.cache\regional\ftrial\win\h_-2_7.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 2716 | J?i�N?Z�S?d\?8d?֜f?�S[?��C?mA?P�;?��<?��=?b�??�G?��U?N�_?*<e?+�i?�n?	�s?�y?��{?��?�Ƀ?P9�?��?ٛ�?6׌?~h�… |

## tools\terrain\.cache\regional\ftrial\win\h_-3_-1.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 2780 | ���'���.��6�[9���;��PE��^S�`Z�p�V��/h��8h��An�m�s�^�w�p�/�6�~�C8��Â��������\׆�����l���눿L��f����+���W��… |

## tools\terrain\.cache\regional\ftrial\win\h_-3_-2.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 2695 | ?;�%?�5)?�,,?`(/?�C2?��7?i�<?i�>?7�A?��H?i�S?`?X/p?64�?6��?�?���?4t�?F^�?L�/?��q?Ė]?�WF??;1?!]$?V?�"?զ… |

## tools\terrain\.cache\regional\ftrial\win\h_-3_-3.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 2805 | ��=!��q��"��8�����>�#��)��� |

## tools\terrain\.cache\regional\ftrial\win\h_-3_-4.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 2903 | �>"��>���>��>�!�>��>,��>�e�>D��>��?��?��	?��?��?�?��?pY?YQ ?��$?J�(?.-?�42?V�7?��<?a>?S=C?�_I?X�N… |

## tools\terrain\.cache\regional\ftrial\win\h_-3_-5.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 2653 | ���`~�jCj��U��)A���,�B�C���߽d,���蒽�*V����`�j��[�;�R�<��,=� z=8��=>�=��=�>A�>6b>*)>�{>b��>Q�>���>… |

## tools\terrain\.cache\regional\ftrial\win\h_-3_-6.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 2803 | l���l�(gm��Lo���p���q�_r��ur�h�q��p�7�p��$q�/5n�"�i��i��Sl�L�l�� |

## tools\terrain\.cache\regional\ftrial\win\h_-3_-7.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 2728 | l?ͥp?Du?��y?Z�~?Y�?"�?U�?,��?�w�?.*�?�ǋ?J��?�7�?x�?Z��?���?-a�?�u�?�_�?$Σ?rѥ?6�?{�?2��?D�?`װ?h�?��?1�?… |

## tools\terrain\.cache\regional\ftrial\win\h_-3_-8.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 2775 | ��"�&>"�xC!���!�.k!��a �P���\����G���:�\��vL�y���J �� �b�!��"��/#��v$��p%��a&��G'�Q�(��Q*���-�… |

## tools\terrain\.cache\regional\ftrial\win\h_-3_0.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 2732 | �j�-�j4��C�[s1��G=��@���H� �F�S�Q�fnX��_�m�f�jdo�<���Dϒ�L����e��`�Ϳ7@ݿn�俴n����Y���!Z�.3俞>߿��ӿPο��п1Ͽ5�… |

## tools\terrain\.cache\regional\ftrial\win\h_-3_1.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 2734 | �>���>�ݕ>���>z�>�L�>K�> ��>y�>/��>P9�>�M�>�D�>O>8�>t��=pw=�O�< 2� � |

## tools\terrain\.cache\regional\ftrial\win\h_-3_2.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 2739 | ��%(�R ,�v�0�/�4��8�L�:���=��G�rIK�*fO�z�S�V�W�$�Y��]���b��*l� |

## tools\terrain\.cache\regional\ftrial\win\h_-3_3.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 2856 | ����=��k>0E�>~U�> ��>~��>(��>���> e�>H�?<l?4?V�!?��)?>�1?/�:?F�B?��U?pN`?;j? �m?/�o?��f?�Rj?��\?�HM?*�L?… |

## tools\terrain\.cache\regional\ftrial\win\h_-3_4.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 2703 | �ff'��(��E)���)��)���'�d����FL����߿zbÿ��&ﯿhg���F���R������ᨬ�� ��#⭿�Ю��:���#������H�������R�����h'��>���… |

## tools\terrain\.cache\regional\ftrial\win\h_-3_5.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 2666 | �C�_����M�����A��U |

## tools\terrain\.cache\regional\ftrial\win\h_-3_6.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 2753 | �>I%�><�>�w�>�:�>v7�>�Ә>��>��>���>�>���>�R�>��>��>�#�>L�>�R�>�z�>�t�>JĿ>�_�>6��>���>4��>�S�>���>FP�>*{�>… |

## tools\terrain\.cache\regional\ftrial\win\h_-3_7.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 2779 | ��^��jp���Ү������8�����L4��S@��Զ�������������!��r�����4Ҭ�����/��������ꞿc>��*:��0�����Jΐ��w��q4t�… |

## tools\terrain\.cache\regional\ftrial\win\h_-4_-1.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 2881 | ���3��^��`����&��<��V���%���.z�F,o�Hsk��zj��Bg��b��[�L@X�^�X�t�\��`�F�e��i�Pvi��h���f�=e��e���i� �o��… |

## tools\terrain\.cache\regional\ftrial\win\h_-4_-2.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 2462 | ��%��7(�:m+���-�<v0�*83�L6�<79�r�=�DB@�4�C��WF���I���L�jP���S��V�F�X���[�.v_�4c�֐f�F<j���m�6�q��u�x�y��,… |

## tools\terrain\.cache\regional\ftrial\win\h_-4_-3.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 2608 | ��H{������h��욿�H������螿E/��zT���G��� ����b���&���!���e��D⩿A/��޵���������r����f�� ��tη�3���\L�������… |

## tools\terrain\.cache\regional\ftrial\win\h_-4_-4.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 2860 | ?�)?�w/?5�6?kG=?��B?�sG?��M?�S?��Z?�m`?L�b?>�a?��`?�a?��a?h�b?$d?@�f?�hj?ag?�:i?4yf?&El?�u?-�?���?�c�?… |

## tools\terrain\.cache\regional\ftrial\win\h_-4_-5.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 3085 | ʿa�ɿx�ȿo�ǿ�ǿ �ƿX�ſZ�ſ�Mſ8)Ŀ��ÿv������(⿿�-���c��⫽��_��+���*��F��)6�� |

## tools\terrain\.cache\regional\ftrial\win\h_-4_-6.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 2745 | i?��l?��o?��s?��w?O{?'?.w�?�E�?�$�?��?�ˈ? ��?P��?��?��?I��?���?�R�?PG�?*�?�w�?n�?���?���?���?�9�?ȓ�?/�… |

## tools\terrain\.cache\regional\ftrial\win\h_-4_-7.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 2761 | � �$�`�&�t�&�f9&�>�%�s�$�d$���"�$S!��� ��� ��!�h� �@� ����d�g�����T���@g�<���&����:w�@�0l�… |

## tools\terrain\.cache\regional\ftrial\win\h_-4_-8.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 2628 | W��s^�{K]���W�=J��'.�p��:�н^H��\EI��M?=��=A�8�����4M�˯�	#�c�(��$1�+@���L�=�O��U��e[���^��c��h��{… |

## tools\terrain\.cache\regional\ftrial\win\h_-4_0.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 2796 | �?�1�?3)�?�P�?�A�?W}�?�B�?���?�D�?;��?��?���?i��?��?�z�?�o�?��?���?�G�?�x�?q��?���?<��?�d�?��?���?v�?H�… |

## tools\terrain\.cache\regional\ftrial\win\h_-4_1.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 2555 | 1���.���+��V)���&�(H$��!����,������d���p�v�̢	���5'��Y����������"񾾠�M�޾@@پF˾���T���n��8գ�Ch�… |

## tools\terrain\.cache\regional\ftrial\win\h_-4_2.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 2486 | ��/#�"��p_�l��˾�첾�K��R����J������.Ⱦ/ݾ�����r���)���ﾄ���a�\���t�ؾ�žv���L7��Ľ9��T��� �����{�p�	�s�… |

## tools\terrain\.cache\regional\ftrial\win\h_-4_3.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 2953 | ���!�x!�,9����2�������l�/>����W��X�sX��(�d�� �������	�$"��������龉A�&Vپ�Ѿ |

## tools\terrain\.cache\regional\ftrial\win\h_-4_4.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 2653 | ?�(?J�-?�m3?��8?�T>?k�C?T1I?˥N?V*T?L�Y?�5_?��d?�i?q�o?Xu?5d{?�?��?���?@.�?R��?�!�?���?���?�?N<�?$ڙ?��… |

## tools\terrain\.cache\regional\ftrial\win\h_-4_5.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 2860 | ?n�&?�+?�+0?��4?��9?�<?67@?X:C?N�D?8-E?��F?.\I?�J?�CL?D%N?,�L?�OO?b�Q?��S?x�U?NX?� [?R�]?�[_?B�a? |

## tools\terrain\.cache\regional\ftrial\win\h_-4_6.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 2876 | '���(��>*���+��-�y�.���0���2��^3�,	3�t�2�5I2���1��=1��O0�K/��,�2\'��{�Z��XN�����Կ �ο^�ѿ�࿭r�v��&#����… |

## tools\terrain\.cache\regional\ftrial\win\h_-4_7.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 2812 | ��T�����4	��� |

## tools\terrain\.cache\regional\ftrial\win\h_-5_-1.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 2936 | ��%�*)�B+���&���b�վ1����)��--�^������S�  .�ԣ/�K2���0�<K,��)�T�$�!U!�?!��t�6�����/	��+�K���HZ�V… |

## tools\terrain\.cache\regional\ftrial\win\h_-5_-2.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 2722 | ����->�1z>��>�	?z(%?y*?j�%?{� ?p�?J�?�I?�O?�?�y?Pt?B�?�?q?�?(�?�w#?��&?��"?�?��?x?u?… |

## tools\terrain\.cache\regional\ftrial\win\h_-5_-3.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 3189 | �������X�7���m�r�� �l����z}�d1����np�����\�z��F+��u�"	�đ�N�	�P)�Dq����/������S��… |

## tools\terrain\.cache\regional\ftrial\win\h_-5_-4.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 3237 | ��(;���a��>����ë������/���}���Ę����p}���芿l`���ၿ�z�/r��mi���`��MX���O��G��X?��77�}+/��='��a�������g���… |

## tools\terrain\.cache\regional\ftrial\win\h_-5_-5.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 3130 | �> ��>\j�>���>ޤ�>Tף>�(�>�{Q>f-?>1>��`;^�x�D�վ�{��e �����Ҿ�����$����e�~�e��)0=F>eEJ>��n>�/>�oZ>M��=�4�… |

## tools\terrain\.cache\regional\ftrial\win\h_-5_-6.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 2752 | �i ��+��P���	�b"�Ga�DT;�ĩ�$��Ss/�UR��^^�=@?>���=\�M=�[<=���=F��=z�>�7>�(5>rx5>@�U>t�p>>�>��>C��>:K… |

## tools\terrain\.cache\regional\ftrial\win\h_-5_-7.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 2688 | *��?��vU�N�j�{� ����}������4B���[����i����>�x��=~B�?Ȑ�?`Zy?�t?n[p?�np?Pep?�s?�w?�/?(Z�?���?���?���?��… |

## tools\terrain\.cache\regional\ftrial\win\h_-5_-8.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 2743 | ��#���$�L&��H'�[�(�4�)�B+��T,�v�-��#/���0�%;2���3��M5� |

## tools\terrain\.cache\regional\ftrial\win\h_-5_0.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 2950 | ����1�����5��R���Y� �^��L`�w�a�J�b��/c��Gd�~�]��W��U�@nT��CT�WS��lP�I�I��D<�q�3��..��j(��o$���"��0�… |

## tools\terrain\.cache\regional\ftrial\win\h_-5_1.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 2677 | >��>@ >�7 |

## tools\terrain\.cache\regional\ftrial\win\h_-5_2.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 2621 | ��Jٚ�N_��D�g�]�I��=�(m6�"~7�.�����ȨӾ����_�p� |

## tools\terrain\.cache\regional\ftrial\win\h_-5_3.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 2890 | ���֙�bZ���͚�.k������l���眿�������G��Y���r@��j0��x���+��:Ĥ�x�Uɣ�2�������"���Υ��c������̧������r���\��<f��ą… |

## tools\terrain\.cache\regional\ftrial\win\h_-5_4.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 2750 | �����@���LR��h������ ����z���J��Hy���ʣ������/���䌾�̈́�8)l���N���2�P��pe�м˽�m�� )\�@�� a)� �(< 3�< K=�X�=�… |

## tools\terrain\.cache\regional\ftrial\win\h_-5_5.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 2715 | X>�bb>�wk> �j>��>�>�<�> |

## tools\terrain\.cache\regional\ftrial\win\h_-5_6.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 2763 | ھ�CԾ�ɾ�����������������[�������*}���G�ܗ8�v1�/ݽ8�s� H'���!��8W; ��;C���<�X���V0��]���Lɾ<�㾢��6�0�<4;��	>… |

## tools\terrain\.cache\regional\ftrial\win\h_-5_7.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 2711 | _�r�M���A��q>�:J=��x?���=�a1?�t�E�t�M��yX���^���c���e�L�f���h�ȧl��zq���u�N:z�F^�6���ń��1��d���T��(���PG��읓… |

## tools\terrain\.cache\regional\ftrial\win\h_-6_-1.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 2763 | �>Nt�>T�;>���=���<���;�n� ������� ��=>���� �K;H~�=�J�>E��>�,�>b8�>.��>tou>�{>x"�= �r=P5G=`�=�+�<�=��u=… |

## tools\terrain\.cache\regional\ftrial\win\h_-6_-2.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 2962 | @�x�?,c�?;��?r>?��>�V�=E�"�6�\�����"o��m宾����~Ҿ���DB�sB$��e/��p9��{D�EGN�` |

## tools\terrain\.cache\regional\ftrial\win\h_-6_-3.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 3270 | ��+�4Y-���*�H>(��%�V~"�F���o�H�RB�PK�{ɾ���d<������8v��̉�� �R�x :�H�8��&�7��"��������� �l����@��… |

## tools\terrain\.cache\regional\ftrial\win\h_-6_-4.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 3011 | �`��*����� @%<8ƿ<�b]=v�=6D�=���= ��=���=�W�=�F>�)>vD>y@U>�^q>*>H9�>ܻ�>�{�>	Y�>{��>c��>T��>��>�n�>��… |

## tools\terrain\.cache\regional\ftrial\win\h_-6_-5.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 3027 | l><�p>m^>·Z>̅^>��Y>�:J>2mA>x�@>n�<>�56>0�/>X�)>H |

## tools\terrain\.cache\regional\ftrial\win\h_-6_-6.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 2894 | �>���>D��>�\�>��>^�?c?k�?Y�?h�?Z?�?��?Y�?QC?��?ɺ? -?��?#	?�	?�e?/��>^�><��>���>\�>���>… |

## tools\terrain\.cache\regional\ftrial\win\h_-6_-7.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 2752 | `>��N>ڣB>Ң=>z�8>g1>�h*>R	+>�Y(>s#>"x$>��'>�S>>ޜ~>+��>n�>i��>�Ĵ>S��>��>���>�/�>?�>ۧ�>s�>�?+	?]U??G?�… |

## tools\terrain\.cache\regional\ftrial\win\h_-6_-8.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 2730 | ���#�j%�B'%�J%�>�#�����~��9H	�� |

## tools\terrain\.cache\regional\ftrial\win\h_-6_0.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 2717 | ?x{??R�?�j?K$?d�?�N?�	"?��$?<'?�*? �,?�/?~3?;96?S9?��<?�@?�C?4	G?��I?��M?mbQ?&�T?�:X?\�[?�_?… |

## tools\terrain\.cache\regional\ftrial\win\h_-6_1.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 2775 | ?./?B�?�?Bd?"c?�q?]u?s@?��?g@?���>���>���>p�>�h�>4��>���>>��>�s�>�ƿ>���>���>�4�>��>�0�>r��>-�>>… |

## tools\terrain\.cache\regional\ftrial\win\h_-6_2.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 2739 | �&8�de���j�������w���W���vq����>V�������n��������ޮ�n��~�����*��������Y羪�޾�B׾�Ѿ?�˾�ž���{ٷ�7�… |

## tools\terrain\.cache\regional\ftrial\win\h_-6_3.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 2860 | ?�?¹?��?=A�>XH�>"��>���>�T�>R�>���>B�>���>ҍ�>�/�>�޳>���><}�>�M�>��> |

## tools\terrain\.cache\regional\ftrial\win\h_-6_4.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 2768 | �?��?���?��?c�?V�?�?`��?��? |

## tools\terrain\.cache\regional\ftrial\win\h_-6_5.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 2802 | ��4���@��H���G���<�>�)� |

## tools\terrain\.cache\regional\ftrial\win\h_-6_6.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 2841 | ��{�������`_�������Ӊ��	��H-���#������ |

## tools\terrain\.cache\regional\ftrial\win\h_-6_7.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 2648 | �>&��>��>i4�>�3�>Ğ�>��>q?��?�w?�?�h	?�3?�?�;?(�?�/?��?9�?��?Lj?H�?�?���>ة�>\&�>x��>/��>�… |

## tools\terrain\.cache\regional\ftrial\win\h_-7_-1.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 2542 | �?�ß?�?ݔ?��?[ߑ?D�?ɐ?�v�?>��?�͐?�#�?�ӎ?J�?F�?���?�΅?�:�?�s�?c�?��~?/}?vq{?ojy?x?4�v?��t?1�s?��q?�p?܇… |

## tools\terrain\.cache\regional\ftrial\win\h_-7_-2.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 2802 | >�b1>�>9>7>�.>��>�_>@�>@�>p[>0��=��=P��=���=�F�=�W�=0i�=��[=`�Q=�H8=��Y=@.z=�p�=�d�=@�>W*>��O>z{>… |

## tools\terrain\.cache\regional\ftrial\win\h_-7_-3.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 2642 | ��#�o	T�z���y���<��lK��3[�jvg��Bt�̟s�h�w���y��N{���w�/�r�Hfg���T�n�e��&v���~� c��� ���f��*n��Y=���چ��l���… |

## tools\terrain\.cache\regional\ftrial\win\h_-7_-4.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 2748 | žƑ¾8���Ÿ�@����ȯ��$���/��/���d����ꖾ������ᆾI���[t�� |

## tools\terrain\.cache\regional\ftrial\win\h_-7_-5.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 2536 | �Hd:��G���C��eH�؊&�(pϽ�.��q���\�pƊ�LG������2*��ү�� ��BO����ľ�{ɾ�VӾ�qվ>rپ>=߾Fr�x |

## tools\terrain\.cache\regional\ftrial\win\h_-7_-6.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 2596 | ���$�p.�>+2�z12��-8��=�H��hP�"R���Z��]���`�V�`��&b�l�c�K�e�8�f�ԕg��vh���i�?�j�­k��Nl�1im�(�n�=�n�p�o��?… |

## tools\terrain\.cache\regional\ftrial\win\h_-7_-7.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 2818 | t��t�V�v�H�z�u�}�/�~�^��ӂ���������֕�������9��DF��J슿�닿 |

## tools\terrain\.cache\regional\ftrial\win\h_-7_-8.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 2852 | ��J!��������������0��:�(G��J�;>�,)�W7 |

## tools\terrain\.cache\regional\ftrial\win\h_-7_0.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 2718 | ��U���v5�������;���ē�.Y���o��\��ޘ���?���ې��;���̏��K��/����,�������>9���u�� |

## tools\terrain\.cache\regional\ftrial\win\h_-7_1.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 2914 | %?��>Ǭ�>`f>ԑ�=��5=�Rb< ��� �R�@���}��T�7������d����������h4Ͼ����_�*�����x#���4��E��1Q��`�4�g�D�p���y��… |

## tools\terrain\.cache\regional\ftrial\win\h_-7_2.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 2740 | � 6+�.�;��ZM��Y�W]�7�\�n�Z�XzV�>G��4��"�@�����g�XO�� �����J��X���Zܿ:Yտݻۿ��j���������%��F�܊… |

## tools\terrain\.cache\regional\ftrial\win\h_-7_3.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 2904 | 3>�5>��T>/�i>X3b>R�?>Z8<>v;@>0`K>=M>4hE>`�O>��y>��>��>�O�>�2�>F�>�¯>Fi�>��>��>Z��>p@�>��>Z?�>��>��>��… |

## tools\terrain\.cache\regional\ftrial\win\h_-7_4.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 2948 | ���$� 3&��(�2�*�h�,���-�`�/��-1��q2�Ԧ2�3���2��^3�"3�X*2�[�1�1���0�_0���/� �/���/�:/�=G/��/��*/�kN/�*… |

## tools\terrain\.cache\regional\ftrial\win\h_-7_5.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 2739 | �d?��sv�X��Z����ܿ�yؿ��Կ./ؿ��$���U����J���B��F���W��� �����}�뿆�޿��ԿMSοj�ƿJ��f������h���F���h)ɿ��˿P̿�g˿�,˿… |

## tools\terrain\.cache\regional\ftrial\win\h_-7_6.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 2753 | ��� �� ��w �) �>���f���"���uX������t��c鿠��>�dP� ��v�޿/�ڿ�=׿/Կ4<п�q̿hcĿ�����}��/&��vǶ��ϯ��%��jL���`��&�… |

## tools\terrain\.cache\regional\ftrial\win\h_-7_7.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 2724 | �:1����u��F��&���֋���im�)������N�mV�����X����Tk�tw��L��`�ھ̄ѾTRž8����������������������… |

## tools\terrain\.cache\regional\ftrial\win\h_-8_-1.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 2624 | ��{O����g���TS¾�cɾ'�̾�ľԾ��wI������˓������$������f����n��������p����S����8���ɝ�*��\���>���z����_��… |

## tools\terrain\.cache\regional\ftrial\win\h_-8_-2.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 2904 | ���ĩ�.����/�������=����Ƌ��y��0����}�Tp�/�c�(�U��FJ��g?���?�D��gN�m�R�$@V�7Z�K\��"a���e��qe��<f�4le��… |

## tools\terrain\.cache\regional\ftrial\win\h_-8_-3.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 2677 | ��J��7�G@����T��z���X��3�Ќ�6�꾂i辔�澞��?��^+ᾢ^�Գ޾��ݾ mҾ����,#���E��j� |

## tools\terrain\.cache\regional\ftrial\win\h_-8_-4.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 2981 | *���$����Hu��E������	��C��W��P���	��Ȓ��K־�ɾ�,���;������Q���R��:t/��:s��_[�<=G�8�6�(�� �`Jƽ@_�����@�… |

## tools\terrain\.cache\regional\ftrial\win\h_-8_-5.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 2687 | ��P�����}�rx� �t���i�Jf�8Ta��6W�nL�Ӡf���������ޗ���������b���[������J ���9��>ա�"���1=���F��>Ң�����ng�����… |

## tools\terrain\.cache\regional\ftrial\win\h_-8_-6.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 2725 | Ⱦ��������:���ܾ�C�N��ѻ!�*�,�o�7��B�8�M� Y���b�l�dLs��y�̹~���������\���㋿nя��,���ӕ��U���ޚ�2�����좡��N… |

## tools\terrain\.cache\regional\ftrial\win\h_-8_-7.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 2843 | ¿�*ÿ,ĿQ9ſ�Rƿ&_ǿIsȿԈɿ�ʿֺ˿L�̿��ͿpϿ�	п�ѿ�ҿ�ӿh�ӿ��ӿ |

## tools\terrain\.cache\regional\ftrial\win\h_-8_-8.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 2960 | ���ꢿ	$��F���ޫ��T���F��5t��F���I��r2��d���΢��߯���nĿ�ǿg�ȿ�c˿��ͿO{пߧҿ��ԿU�ֿ��ؿ��ڿ�ݿ��޿��S�	i��/�ƒ鿨������W�… |

## tools\terrain\.cache\regional\ftrial\win\h_-8_0.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 2631 | ���둿4������*A��Nj��� |

## tools\terrain\.cache\regional\ftrial\win\h_-8_1.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 2697 | ��#��$��&�Ж)��a*��,�X�.��s0�j1��i2��k1��-1�H<0�3.�^�,�.�+���(��$�ް�d��X���X��E�����"�x�$��$��"… |

## tools\terrain\.cache\regional\ftrial\win\h_-8_2.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 2740 | ����9���9�F��f���S�P�����ޛ�$o�B3�������R��Ś�(S���h^�D��n������)�����Ŀ�r�����d… |

## tools\terrain\.cache\regional\ftrial\win\h_-8_3.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 2757 | ��.!�q����:��lR���>��/��*��TN������0����C@����4O���	��>�6���$������p ������������/… |

## tools\terrain\.cache\regional\ftrial\win\h_-8_4.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 2867 | ʾ�uҾx�޾��L������H���D��2������� ��"�����	������X������k��f�W�X��� �0U��k!�b�#��h&�v (���)�$… |

## tools\terrain\.cache\regional\ftrial\win\h_-8_5.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 2663 | ���Y濜=�RL��+激/��:�/*�lU�aC��S��f�� ������J���濢{�¸�r��;v忎W�)x�c9�5W��e�jr�b�⿅$��ῷ6�*�߿�ݿ�<ܿ��ڿ�ٿ��׿n{Կ�… |

## tools\terrain\.cache\regional\ftrial\win\h_-8_6.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 2737 | ?<!?L�?�?�<?��?j�?v�?x�?� |

## tools\terrain\.cache\regional\ftrial\win\h_-8_7.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 2686 | ?�L?3P?�B?��4?u�.?z &?v?0��>	��>z�>>��>T�>�6�>e��>�7�>��>��>Dk�>b ?&o?��?n�?O?\~ |

## tools\terrain\.cache\regional\ftrial\win\h_0_-1.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 2690 | �?�#�k%�&�m@'�`�(���)���*��,�LF-�/�.�1�/���/�X0�^61��=2���2���3���4�Ty5�($6�M�6���7�g%9�J+:��;� @<���<�… |

## tools\terrain\.cache\regional\ftrial\win\h_0_-2.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 2568 | 9��9��9�@;>���B��XC��^H�	G���D�~�5�JS&�:2��!7���7��7�Ώ7��.7���3�n>0�L�,�(�*��V ��@��Q�� |

## tools\terrain\.cache\regional\ftrial\win\h_0_-3.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 2641 | `?��?��?O{?�cY?�{T?�rW?�s[?��^?�ed?$�p?�u�?�ȍ?�=�?��?d�?Ț�?��?t�?Rv�?���?���?8��?2��?���?�r�?�?֪�?F��?… |

## tools\terrain\.cache\regional\ftrial\win\h_0_-4.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 2724 | �$#��N#��n#���"��i"�e�!�)� �����9��d��������� ���&���;��r?�Eh>��=�";�J�9��p8�.i5�6�)�6��r7�����I�… |

## tools\terrain\.cache\regional\ftrial\win\h_0_-5.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 2665 | �>hR�>�ϣ>`٠>h�>l��>�8�>�Φ>�a�>��>��><�>��>4�>>�>t��>���>�%?%�?8"	?� |

## tools\terrain\.cache\regional\ftrial\win\h_0_-6.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 2729 | ���ٻ�t�����¿b�̿���/���<��z���O,�Fm0���2�.3�KV3���3��N4�"y4��4���2���1��0�o/�=.��H,��T*�Wz&�Du�v��M… |

## tools\terrain\.cache\regional\ftrial\win\h_0_-7.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 2712 | �>���>p5�>h?�?x]%?�='?�?H��>�C>`��=06�=�W= ~�;�W�@������p ս�X��\@�n�`A��F����uľª־T�ھ^cݾ8�ݾ�cؾ��Ӿ… |

## tools\terrain\.cache\regional\ftrial\win\h_0_-8.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 2628 | �8!�������Q |

## tools\terrain\.cache\regional\ftrial\win\h_0_0.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 2755 | �>��>���>�>�>Vͭ> |

## tools\terrain\.cache\regional\ftrial\win\h_0_1.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 2761 | �>�k�>5��>J(?Z�!?>�J?�Oz?2!�?;z�?'�z?�l?��`?��]?�@_?F�`?��a?=b?�'e?x�g?�k? rq?�Cr?8�u?��x?��}?�g�?�?:S�?^�… |

## tools\terrain\.cache\regional\ftrial\win\h_0_2.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 2839 | ������a��l���׬�ƿ���夿���򗞿���op��k쏿����̄���,�w�Kp���h��}b��lZ�T(W��d^�d/`�bU`���f�L8p�$@z��N��wZ��ώ��n… |

## tools\terrain\.cache\regional\ftrial\win\h_0_3.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 2708 | ��"��,"��"�*�$�*�����s3��Wl�V8��ł�������&ھ��ݾ4�Jr ���������"���.�P�1��/�f�0�<a1��J1��o0��/��z/�… |

## tools\terrain\.cache\regional\ftrial\win\h_0_4.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 2755 | ������&Y�������	������骿�򩿹����Q���ѧ�~�����������B������Ġ�B���jB������ț�n��F'���̗�o������咿bC��������®… |

## tools\terrain\.cache\regional\ftrial\win\h_0_5.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 2749 | ��S"�����>��YԼ ���@+m��>� Bƺ y; �<�:i<�;�<�V�<�[�<p�= �.=��C=DQ= �s=`��=P*�=!�=�I�=�=�g�=X)�=�=��=… |

## tools\terrain\.cache\regional\ftrial\win\h_0_6.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 2780 | w?��y?pN�?��?*��?�*�?&��?[�?_��?�ߢ?���?@��? g�?�&�?���?U��?� �?rm�?��?�v�?�c�?�/�?���?���?ʧ�?r��?@J�?d܊?�z�… |

## tools\terrain\.cache\regional\ftrial\win\h_0_7.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 2714 | ������'���m��Q��������6ÿ`ſ_�ǿ��ɿ��˿�Aο8fпmoҿ�_Կ(dֿ�lؿX�ڿ�ܿh'߿@��������b����*��%��[n��ݱ �D� ��� ��� �B� �… |

## tools\terrain\.cache\regional\ftrial\win\h_1_-1.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 2643 | �>1�>3c ?� |

## tools\terrain\.cache\regional\ftrial\win\h_1_-2.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 2815 | �������ا��ƨ�T���F/��yH��r����������q���5�� |

## tools\terrain\.cache\regional\ftrial\win\h_1_-3.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 2814 | ���(�DT+�*�+�tF+��,+�6o*��(���&�"v$��� ��[����<��J���.�WR��b���f���\�^����f��.,ÿq���̻�>X�A>خ>�… |

## tools\terrain\.cache\regional\ftrial\win\h_1_-4.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 2965 | �r{ �,��8���;�I.�b�߾�ܱ��Ԝ�bZ��+�t`��LD�����ơ,���d�6^u���a����<�� x	����S%�L'��V��W��G����b-���M�… |

## tools\terrain\.cache\regional\ftrial\win\h_1_-5.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 2833 | ������,������2���5C߾�ѿ��v����Q�� π� n6� |

## tools\terrain\.cache\regional\ftrial\win\h_1_-6.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 2693 | ?rj#?��#?��$?e�%?�T'?&�&?!�'?ӆ(?��'?�#?��?�A�>X	>�x�������ݾb�� |

## tools\terrain\.cache\regional\ftrial\win\h_1_-7.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 2756 | L���(�!+�Ui/��Z�"Ge�2Ej���m���s��k���q�gF�O���q����;܅ |

## tools\terrain\.cache\regional\ftrial\win\h_1_-8.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 2787 | �T ��$�cI�U{�TA�"̾�����������罾j�;�x۾���&'�d��`��A�����)���������� |

## tools\terrain\.cache\regional\ftrial\win\h_1_0.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 2864 | >v�/>0�>>��N>�K_>h�q>B��> �>��>l��>xH�>t�>��>֬�>�b�>P=�>,��> k�>�X?� ?�(?F#?��?h��>�{�>p�>>��>��>�… |

## tools\terrain\.cache\regional\ftrial\win\h_1_1.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 2998 | ^��]��+]���\��[�$�[��E[�9Z���Y�f�X�vW�.�U�)�S�vQ�#iO�[M��K��I�.�F��E� |

## tools\terrain\.cache\regional\ftrial\win\h_1_2.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 2870 | >b�(>�2>��6>�@>k�G>��U>�b>Aj>�o>�/>��>��>:ь>���>`��>S�>/]�>�"�>�,�>�E�>6q�>P�^>N P>7G>Y@>n�>>vH>q�Z… |

## tools\terrain\.cache\regional\ftrial\win\h_1_3.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 2687 | 9�@�2�D�.���)��''�,�#�������������F��T	�V����������������h{߾�(־�>ľ��������������:3���h�L>� ����W… |

## tools\terrain\.cache\regional\ftrial\win\h_1_4.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 2794 | �������lſ�pȿ  |

## tools\terrain\.cache\regional\ftrial\win\h_1_5.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 2833 | ���&�9*�̯-��`1�R5��9��<��_@�� D�0�G�ʛK��=O���R��}V��0Z�S�]��a�[*e���h�4cl��p�/�s�=w���z��v~���xタ ����… |

## tools\terrain\.cache\regional\ftrial\win\h_1_6.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 2724 | ��0�N��k��]��X��@�b"���������4�+ |

## tools\terrain\.cache\regional\ftrial\win\h_1_7.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 2704 | f?H>g?��`?�OJ?�0??�"7?T+?p'&?�!?I�?l?̈?�H	?��?H�?S�?zb?fu?�t?��?҅?0?*�?/?h?�u?��?��?�… |

## tools\terrain\.cache\regional\ftrial\win\h_2_-1.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 2679 | �>z��>"�>�>�>JB�>���>[��>�G�>�>"��>�?�I?�'h?�e?]��>�=>ܹ(>�$>�>@r=ؐ�<p��"����� � �������t��zV��� … |

## tools\terrain\.cache\regional\ftrial\win\h_2_-2.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 2777 | ����^�����rk�Gپ~�ƾ]���!��Lw��8l�������s�a���X�DNL� �/������"���ȁ��m�O����p���Y������ɫ�v���a����… |

## tools\terrain\.cache\regional\ftrial\win\h_2_-3.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 2936 | �x�����܌�p�ǽ ś;��ҿ��ڿ�ٿ��׿Z�տ |

## tools\terrain\.cache\regional\ftrial\win\h_2_-4.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 2791 | ?��&?�g*?1�.?f�1?�36?�u9?Ӡ<?�^??��C?��G?`�K?��P?/�V?��Z?M]?'�`? �d?�ch?��k?{�n?�v?�Hx?F�z?��/?��p?�Qc?Q^?�… |

## tools\terrain\.cache\regional\ftrial\win\h_2_-5.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 2805 | ?��>O��>*W�>�ě>��>�с>l�o>\[_>4�\>�/U>�_Q> mI>�P>HR>�>c>�>�Ғ>�B�>�E\>lEJ>FN>�{K>�{>�?�=�Ky=��Q=`f3= *=… |

## tools\terrain\.cache\regional\ftrial\win\h_2_-6.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 2680 | Z���T�.O��xG�>8C�	C7���1���(��!��,����N�����徤4Ѿ�ž��/���q��e���J�t��X���`� � \m�Ĝ4>ܥ�>ެ?G?� ?�2?�… |

## tools\terrain\.cache\regional\ftrial\win\h_2_-7.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 2629 | }?a�?��?��?*�?�8�?Ѳ�?���?���?^�?8K�?F:�?ͼ?�N�?�ز?�U�?d�?�*�?i	�?ԃ�?j�?V��?4M�?���?��?��?x��?*ۚ?�?n |

## tools\terrain\.cache\regional\ftrial\win\h_2_-8.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 2872 | �$��������q |

## tools\terrain\.cache\regional\ftrial\win\h_2_0.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 2825 | ÿv�ĿBƿ��ǿ�$ɿ��ʿY8̿��ͿcXϿS�п��ҿ�&Կ��տ-n׿oٿ�ڿLoܿ�$޿ |

## tools\terrain\.cache\regional\ftrial\win\h_2_1.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 2761 | ��{���	�˟��K�������������[��_ߺ�8����"ᨿ�-��᛿i��Ӑ�����8\��/����~�C�x�.Mp��<e���Y�ʷM�~�A�*26���+��!�x]… |

## tools\terrain\.cache\regional\ftrial\win\h_2_2.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 2706 | ���a������޽���2�)��AD�>V��Rh���/�g>��xk������咮�h෾�N����;4.ܾ�nྒྷT�l��5���o�_�8��m��b����W��d���A( �pT��y… |

## tools\terrain\.cache\regional\ftrial\win\h_2_3.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 2645 | +���+��i,�<�+�V�*���)�Dv(� |

## tools\terrain\.cache\regional\ftrial\win\h_2_4.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 2854 | ��$��9���罿����*q���3���ж��<d��/��^Ȼ�?����J��/��������d��!��t깿~���ң��@���P���:��������~������f��޸� … |

## tools\terrain\.cache\regional\ftrial\win\h_2_5.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 2906 | ������$�:�*��*2���7��9�+>��A��C�,gF���H�"K�m�N��<Q���R�e_Q��P�AW��>e� �s��R��op��⸌�JԒ�\4�������2��񶧿… |

## tools\terrain\.cache\regional\ftrial\win\h_2_6.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 2586 | >�> � >��$>P{&>�->�05>4@>d>>\/H>l�h>0?�>�>co�>_��>�{>�}>�>�Zu>~^>H,9>�>�b�=��ֻ����X �p��hq*�… |

## tools\terrain\.cache\regional\ftrial\win\h_2_7.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 2640 | ���������G���"�-�.���;��QH��T�X^�Gc�&�e�<_g�\uh�Vpi�!Aj�f�j��)k��5k�\�j�,mj��i��h���g�df�Re�L�d��… |

## tools\terrain\.cache\regional\ftrial\win\h_3_-1.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 2587 | O�v*J�W=�+�2�X�*�v���b�1��ԫ�DPʾ�j��0R��:��ȣ^�p�-��ӽ���Н�<�y=���=)�;>,�g>R\�>���>���>���>�?/W?{3)?… |

## tools\terrain\.cache\regional\ftrial\win\h_3_-2.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 2745 | 1?��1?��4?Ƥ7?�V:?��;?��>?%�B?�:E?�pF?>4H?�L?��P??YR?rIV?��[?�_?�c?��h?��l?p+r?ev?(y/?湁?�E�?�k�?�ߎ?.��?@��?… |

## tools\terrain\.cache\regional\ftrial\win\h_3_-3.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 2819 | �>D��>��>���>ʁ�>up?�'?<+?g?��?�]?S�?'?��?hw?  ?�n"?X[$?��&?��(?`�*?��,?�!/?X�0?آ1?U2?'3?��3?X… |

## tools\terrain\.cache\regional\ftrial\win\h_3_-4.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 2867 | �(8 �{���$N�:_�~Uݿ��ο@fǿ�lÿBDſ����k�����W����6��`+¿(�Ŀn���*������/����X�������O���<�����$���"ڙ��^���… |

## tools\terrain\.cache\regional\ftrial\win\h_3_-5.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 2694 | ���!�h: ����:w������	����0(�,��T��m��G� |

## tools\terrain\.cache\regional\ftrial\win\h_3_-6.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 2732 | ���ө��٧�k������������ ¿DĿ�C�������-��$g��6����������da˿`WԿ�`׿��ٿZ���������������_ɿgN��zØ�����~m_�����… |

## tools\terrain\.cache\regional\ftrial\win\h_3_-7.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 2819 | ����*d�Z����/�G��*g���0��~������� �� ��5���������3���hM������q\�������e����@���@�g����… |

## tools\terrain\.cache\regional\ftrial\win\h_3_-8.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 2830 | �/_H�<�u�(B��`쓿m�������R���s���𦧿7���z���竿pB��<q��i~��괰�����^�������$f��qҙ�\zp���/�UY��� |

## tools\terrain\.cache\regional\ftrial\win\h_3_0.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 2797 | T���`�:le�:�l���w�L�y��u�$Tb�P���o���.)� ��@'=�hǐ�:p���w�R(���n��箌���������Ћ�ֲ�������r�����怣��Ķ���ܨ��⪿… |

## tools\terrain\.cache\regional\ftrial\win\h_3_1.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 2593 | �� Q���Y��怹�����,ƾ�;q�Ӿ*۾��K�� |

## tools\terrain\.cache\regional\ftrial\win\h_3_2.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 2772 | >�$->�5>8E>>��I>�KS><�[>�d>T+q>t{>$/�>k�>���>v��>X?�>T�>4��>"�> ��>��>B��>��>lX�>�2�>2�>���>�?��?�k?… |

## tools\terrain\.cache\regional\ftrial\win\h_3_3.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 2629 | �r%�"2��eC��U�2�e��zp�~Hy��������P���^��d����"���̏��9��IU���Ս��烿��~�V�v�x l��c��b� �j���r�"u�~�n�r�j�… |

## tools\terrain\.cache\regional\ftrial\win\h_3_4.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 2721 | �/'���)�ȇ,�.�XT/� 1���3��W8��%B���P�(�Z���f�`t��{�Јx��\�D2��8#�̾��g�p	����m�0A��(�����۽��ɽH/���W�… |

## tools\terrain\.cache\regional\ftrial\win\h_3_5.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 2735 | ?�v(?��-?=5?~�=?>ER?�~a?I�d?K�g?`�j?�j?��d?��e?�Oi?��f?�}e?�N[?��Q?/�M?��H?��H?�K?v�M?�3^?�Rh?��i? M?J�(?… |

## tools\terrain\.cache\regional\ftrial\win\h_3_6.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 2714 | =�Dg=`��=h��=�F�=��=�- |

## tools\terrain\.cache\regional\ftrial\win\h_3_7.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 2677 | �?��?G�?ܑ�?���?j:�?j8�?B\�?���?���?���?*��?~�?���?P�?qX�?4,�?J0�?_߸?X��?�<�? �?�̳?0̲?�ݱ?���?\��?���?�m�?… |

## tools\terrain\.cache\regional\ftrial\win\h_4_-1.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 2916 | �>J��>���>�	�>�أ>��>ؗ�>ʮ>�β>�h�>��>�&�>��>��> |

## tools\terrain\.cache\regional\ftrial\win\h_4_-2.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 2665 | � -$�]k,�Z�4��;=���E��{N�cGW��)`�i���q�r_z��/��侅�剿.����#���?���F��G2��HC��8]���n���{���{��,i���Q��������… |

## tools\terrain\.cache\regional\ftrial\win\h_4_-3.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 2769 | ?�*?4?��?��?R�?dh?~�?N?��>V��>D�>�j�>XM�>,��>�B�>t��>�d�>hi�>�<�>�7�>D�>P��>�>�X�>���>�A�>��>�/�… |

## tools\terrain\.cache\regional\ftrial\win\h_4_-4.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 2900 | .>:B1>�3>I�1>��2>J4>Eo5>��6>��7>��8>Ǽ9>��:>í;>�Y<>`<=>�a>>7x?>Z5@>��@>b`A>ePB>l�B>�GC>��C>��D>zcE>h�E>�PF>�… |

## tools\terrain\.cache\regional\ftrial\win\h_4_-5.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 2823 | �q';��o_����Q����ߔ�����Ċ���m��܏��U��/��� ��~������&������V���4������d���l簿����b"��x鰿`���D:��&����������� |

## tools\terrain\.cache\regional\ftrial\win\h_4_-6.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 2712 | �j���2��� t�  |

## tools\terrain\.cache\regional\ftrial\win\h_4_-7.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 2858 | �v� |

## tools\terrain\.cache\regional\ftrial\win\h_4_-8.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 2523 | ?�?N�?�'?z�>���>�9�>�3�>>�0�>�v�>-E�>^�z>x�h>�0N>.�;>�>��>0��=X��=��y=P]$= ?�< �������� ���p� ����>… |

## tools\terrain\.cache\regional\ftrial\win\h_4_0.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 2996 | \>� t>�Q�>8D�>A!�>��v>���=���<��b�~�V�H���:���~�}����������R��V�������w¦�x����)���nt��)�X�ľ�[�ȕ�X����ս�… |

## tools\terrain\.cache\regional\ftrial\win\h_4_1.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 2720 | ?��?�?��?�&?��>8s�>x��>�3�>� |

## tools\terrain\.cache\regional\ftrial\win\h_4_2.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 2619 | ?-�>���>���=������j�й���!3>fN%?�$�h���\�����/��A�է��T#��p5�ZG���P���S�~�W��)Y�/kY��Y��Z�$�Z��&Y���X� |

## tools\terrain\.cache\regional\ftrial\win\h_4_3.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 2592 | �� |

## tools\terrain\.cache\regional\ftrial\win\h_4_4.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 2704 | �����钿�����A������vΘ�,o���������2��� ���=��<J������������>������0��蠘�du���2��<����ܘ�f���񅚿V����:��n… |

## tools\terrain\.cache\regional\ftrial\win\h_4_5.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 2783 | t>h�N>t:<>z�><6>� |

## tools\terrain\.cache\regional\ftrial\win\h_4_6.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 2878 | �����N�j~뽎�v��Λ���!�������b�� �(���3�d�;�/J�x0V�X�h�R�{��Ȃ�z�������֚��9���槾�ծ������I����¾^Ⱦ��;… |

## tools\terrain\.cache\regional\ftrial\win\h_4_7.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 2643 | ��*����r"��G�ƺ��cs��gA����.�������#��@��8�0������x!�6)%��I'�\�)�:�+�Z�-� �/�Cy1�4b3�z/5�U�… |

## tools\terrain\.cache\regional\ftrial\win\h_5_-1.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 2870 | >��E?�-U@�\GA�z%B��B��C�SD���D�fE�N$E�6�D���C��<�2q,����B��	����\�����A��r�,���)���� �e�/"�… |

## tools\terrain\.cache\regional\ftrial\win\h_5_-2.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 2822 | �ܨ*�F�0���5���;�dAA��FG��bM�d�S���Y�G�_���e���l��s���y����a#���J�������������W������/��/S�� |

## tools\terrain\.cache\regional\ftrial\win\h_5_-3.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 2765 | ?(�&?V�)?�"'?g["?�Y?@?���>��>�p�>� |

## tools\terrain\.cache\regional\ftrial\win\h_5_-4.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 2724 | >�� |

## tools\terrain\.cache\regional\ftrial\win\h_5_-5.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 2703 | ������h������V��s���x�/���c���G�<�,��j�$0�ͪ�4���Ͼp�����+�����"� ����ޒ�p)��.����g��O�� ��Ťоxǲ������… |

## tools\terrain\.cache\regional\ftrial\win\h_5_-6.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 2688 | ��d�����J��6����퐿l>�������ʑ�Q�����U~��� �����:"������W������.)���Y��#˔��b��������1��������C���w����… |

## tools\terrain\.cache\regional\ftrial\win\h_5_-7.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 2954 | �>���>ʄ�>>�>���>���>lO�>�z�>P�>���>�ǵ>�4�>�5�>�p�>�c�>�%�>L��>��>e�>��>�R�>f��>F�>���>���>���>���>-�>0… |

## tools\terrain\.cache\regional\ftrial\win\h_5_-8.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 2709 | � �#���$��%��&�hP#�i�����<��`A�_� |

## tools\terrain\.cache\regional\ftrial\win\h_5_0.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 2656 | ����6&�����/پ^þ�����9��.]���!���׽�c�`w��(�=���=��H>֏�>��>��>��?�9,?t�K?��_?ȗd?�Y?.6D?J�4? �+?��#?�5… |

## tools\terrain\.cache\regional\ftrial\win\h_5_1.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 2870 | 8?��G?v]O?�vQ?s�M?CK?C?�-??^^9?�5?�12?6�+?(�$?-/?�b?`�?�?��>�9�>���>�&�>J��>lp�>:ͩ>_Қ>��>��>�ab>… |

## tools\terrain\.cache\regional\ftrial\win\h_5_2.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 2959 | �@j4�@<�@�c�@�/�@2��@�3�@���@4�@:��@̱�@@�@���@h��@�~ A��A\�AƝA��A��AhV�@!p�@���@��@���@���@`A�@�@�… |

## tools\terrain\.cache\regional\ftrial\win\h_5_3.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 2863 | ��Jm��r쩾���:R��8͞�2ۚ�J���(ד��֏�����䤅�H3~�H�o��e���\�tO��?� 4���$� ��/� |

## tools\terrain\.cache\regional\ftrial\win\h_5_4.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 2862 | ��Լ�$μ��$��d������� ��,8��ѱ��֔���u�pk��� � �	9 %4;��;@�<h��<��</R�<X�=/�=m�=��W=&:���m���L۾�20�… |

## tools\terrain\.cache\regional\ftrial\win\h_5_5.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 2794 | ?W#?4�!?�� ?��?��?�?��?��?Pj?r�?�?d�?�Y?�?-?C"?�?��?�?��?e�?�?��?��?ֱ?�L?E]!?�… |

## tools\terrain\.cache\regional\ftrial\win\h_5_6.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 2808 | ׾51��#<�p_2���#��0	��v;�Ux�آ��8��=��x>�=�>n��>2x?D9?N/&?�2?`�=?XN8?�u)?��?�?�,?�K?*�?�~?��?C�>�… |

## tools\terrain\.cache\regional\ftrial\win\h_5_7.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 2539 | پ����0ᾀ�ݾ#�þ����lR��a*����p���Q���ܶ�H��le���4���a*��:��L��l\�4Ic��2~�.����,���������rC��4���ȭ��˳�`׺… |

## tools\terrain\.cache\regional\ftrial\win\h_6_-1.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 2634 | ?�"?�M%?�\'?��'?dr%?E)?��+?��.?ʣ4?4]6?F�*?D� ?��? �?��?~N?>y�>��>���>o�>���>�L�>���>7��>J�?8?$�?)… |

## tools\terrain\.cache\regional\ftrial\win\h_6_-2.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 2966 | �L� �~u����4w�k�����xY�~A�X*��:�(�A�D$C��aA���;��3�2�*��r#���m9� ��B$�L�'��u*�K*��2*�@�(��&� |

## tools\terrain\.cache\regional\ftrial\win\h_6_-3.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 2704 | �> c�>.>�>V%�>�a�>��>��>`�>�˞>x��>�֬>/��>^Q�>s�>O��>���>�4�>ҏ�>�K�>J��>���>̎�>xC�>$��>��%>X�?�d� ���C�4 J… |

## tools\terrain\.cache\regional\ftrial\win\h_6_-4.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 2920 | �`#��p#��L#�� |

## tools\terrain\.cache\regional\ftrial\win\h_6_-5.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 2719 | 1��t.���+�DG)�NA&���"����+�����%�2��g�r�����	��(��������-���*���{G��f���ﾈF��8ھv�ӾX̾0�¾/Ƽ�H… |

## tools\terrain\.cache\regional\ftrial\win\h_6_-6.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 2818 | �T���`Hǿ |

## tools\terrain\.cache\regional\ftrial\win\h_6_-7.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 2946 | ��_"��x!��N ������D����>d�E�������hc�4<�����_"�e�&���'�p(��(�()�v�)���*�9�*��)�2/)�R�#��x!�(… |

## tools\terrain\.cache\regional\ftrial\win\h_6_-8.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 2644 | >��>r,>���=�2�=���=�W�=��m=Pe=0A�<��պ`���d�&�4�t�p���h�ȽB�A}�6�#��:�#}Q���h����򠋾h���<���殾�Ӻ���ƾ�Ӿ�!… |

## tools\terrain\.cache\regional\ftrial\win\h_6_0.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 2854 | �.�!����~}��d�B3��f����^c���&��P%��L#��� �~�\������Xt�?�	�,;��Fg̾t	�� �������s��� ��X�x��r��0… |

## tools\terrain\.cache\regional\ftrial\win\h_6_1.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 3030 | ���`��x���/�:��q����¿�<Ŀ�ſ��ƿ�2ȿf�ɿs�ʿ��˿�AͿ��ο��Ͽ�ѿ�]ҿ�ӿ��Կ�;ֿ��׿��ؿ�"ڿ�~ۿ��ܿ�	޿�M߿�࿶��E㿞<俋b�z� �翈�… |

## tools\terrain\.cache\regional\ftrial\win\h_6_2.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 2654 | �9�t�����=���=���>/$?�#?�v3?̵@?��J?�`U?t�Y?V?�[U?�W? jU?R2R?VJC?��?]��>2Yz>�2>P Z=����z�ӽD��n�… |

## tools\terrain\.cache\regional\ftrial\win\h_6_3.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 2779 | > �*>3>X�:>xC> �O>8Dg>@ց>�/�>�G�>8�>\��>��>Ȋ�>��>T8�>��>/��>�Q�>���>x��>���>���>�<�>@y�>���>���>��>�?… |

## tools\terrain\.cache\regional\ftrial\win\h_6_4.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 2806 | >xR5>�G>�Y>�Zk>��/>�>b1�>�Z�> y�>-�>���>���>���>`&�>�$�>0��>�>փ�>��>�,?x�? I?��?�?^�?.z$?�*?C… |

## tools\terrain\.cache\regional\ftrial\win\h_6_5.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 2892 | ˿}�˿�f˿d�ʿ�ʿ�ɿ[�ȿz�ǿ�Oƿ�:ÿ�����1���Y��k@��j�����������ɿ�M̿2�ο׿п�gҿ�5ӿӿDӿ��ӿ�ӿ��ҿ5�п"Tο�yɿ/F��*��"��… |

## tools\terrain\.cache\regional\ftrial\win\h_6_6.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 2773 | �y�4��gT���i�x�t�`z��]y���/���}�"D���:���"���䆿�1��fT��n��'����섿Dm���O��������������!���0��j�~�p�/��!{��y�… |

## tools\terrain\.cache\regional\ftrial\win\h_6_7.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 2695 | ��ɟ�����E������٣����� |

## tools\terrain\.cache\regional\ftrial\win\h_7_-1.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 2914 | >���=���=��=�C�=�/u=@!d�P�.�"����&潉��F @�STT��Vk�DV��BS���ǜ�7���n���V+¾V"ξKtپ6侫Nﾖ���D���������*���`… |

## tools\terrain\.cache\regional\ftrial\win\h_7_-2.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 2733 | E�TUF�L	G�V�G�x�G�x�H�n�I�"�J���J�<wJ�̲I�R�H���G���G�2�F�(�E��[E���D��	D�L�C��7C��B�8gB���A��B�iB�8�A�ؘA��… |

## tools\terrain\.cache\regional\ftrial\win\h_7_-3.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 2871 | ��x%��(�L(*�t;,�:#.���/�Ne1�/3���4�z�6��v8�x�:�z�<�<	?�ܺA��OD���F���I�p�L�J�O��R���U��!Y���\�D'`���c���g�Ѐk… |

## tools\terrain\.cache\regional\ftrial\win\h_7_-4.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 2839 | �����$�S����ks���c:�ޑ�~��J`!�u�"���$�>'��#*�23-�~R.���.�q�.�4�.���.�֨.��b-��+,���+��H+��8*���(�d… |

## tools\terrain\.cache\regional\ftrial\win\h_7_-5.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 2679 | ����M�Zy����=���+ξuo��`M��oݚ����2�v�0����O����A���>/ξ}��٩����l! �������23�����m�;���0���@ݾB0��… |

## tools\terrain\.cache\regional\ftrial\win\h_7_-6.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 2779 | >�>���=���=���=IG�=�Ϳ=� |

## tools\terrain\.cache\regional\ftrial\win\h_7_-7.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 2894 | ȿ�����f����̿�}�L� |

## tools\terrain\.cache\regional\ftrial\win\h_7_-8.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 2786 | ���<����qc��}�����������,����Α��8����� ���V��[���ק���x���O���y���^��茇�����˅��ل�݃�� ���r��{䁿_�����m���… |

## tools\terrain\.cache\regional\ftrial\win\h_7_0.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 3013 | �[��N �:##�X�%�j")��g*��	,�0'+�҃.�z�.�t�/���0�'80���.�b�'�l�����ZK��Q���`�	��_�Zb�\������RH���#�$… |

## tools\terrain\.cache\regional\ftrial\win\h_7_1.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 2946 | *���*�rt+�V�-��K.�N.���/�U/���.�Y.�T�+�^�$�����>��^��	�.F��.վk����K�XO5��OQ��l��r�o��m�~�k�>`j�\… |

## tools\terrain\.cache\regional\ftrial\win\h_7_2.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 2839 | ?�Ʃ>�J*>�L�=�!-=�j�<��W<���;�f�;��L;��:�.�:�^n:��):��:���9�@�9���9���9�C�9�n�9�(:�^J:�x�:�>�:��;�aH;�c�;�… |

## tools\terrain\.cache\regional\ftrial\win\h_7_3.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 2713 | – |

## tools\terrain\.cache\regional\ftrial\win\h_7_4.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 2792 | c?5�e?�:h?��j?<�m?L-q?��t?.Px?[�{?z?���?�=�?Vn�?/��?(d�?�ч?nF�?D_�?��?�z�?�8�?d��?�ǔ?ч�?X}�?b�?�Q�?0˝?]˟?… |

## tools\terrain\.cache\regional\ftrial\win\h_7_5.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 2767 | �r;&��%�&%��$����	� |

## tools\terrain\.cache\regional\ftrial\win\h_7_6.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 2691 | *?�3?�.:?Ƚ=?�OB?��E?��J?��M?��R?�wS?&_Y?�3Z?ړZ?�]?rv]?�]?r�Z?`{Y?�U?��G?�D?�.C?�YC? \E?4YH?�L?a�P?��_?��e?… |

## tools\terrain\.cache\regional\ftrial\win\h_7_7.bi/

| dosya | satır | açıklama |
|---|---|---|
|  | 2547 | �� |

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

## tools\terrain\region-bake-pa/

| dosya | satır | açıklama |
|---|---|---|
|  | 24 | Görev 17: the regional bake in N parallel processes (plain process split, no scheduler): |

## tools\terrain\region_bake.g/

| dosya | satır | açıklama |
|---|---|---|
|  | 511 | Görev 17 regional terrain bake (headless): a big world's ground produced cell by cell, never on one world gri… |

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

## tools\visual-chec/

| dosya | satır | açıklama |
|---|---|---|
|  | 71 | Görev 20h visual check (permanent; AGENTS.md / CLAUDE.md: every task that changes visuals / render / world /… |

## tools\visual_compare.g/

| dosya | satır | açıklama |
|---|---|---|
|  | 33 | Görev 20h visual check, tier comparison (tools/visual-check): for every <world>_low_<spot>.png in DIR with a |

## tools\walkthroug/

| dosya | satır | açıklama |
|---|---|---|
|  | 59 | Walkthrough bench (Aşama 23.8; every visual stage, docs/STAGE_TEMPLATE.md): real gameplay route from the new-… |
