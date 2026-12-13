# CODEMAP (otomatik)

`node tools/codemap.mjs` ile üretilir, elle düzenleme. Oryantasyon için önce bunu oku, sonra `grep -n` ve aralıkla oku.
Godot 4.7 (GDScript, statik tip). Autoload: Data, Loc, Save, Sim, Settings (project.godot). sim/ saf mantık (RefCounted, Node yok), render/ görünüm, ui/ dokunmatik, tests/ GUT, debug/ prob ve botlar.
TypeScript sürümü `legacy-ts/` altında donduruldu (etiket `ts-final`); burada listelenmez.

## godot/autoload/

| dosya | satır | sınıf / fonksiyonlar | açıklama |
|---|---|---|---|
| data.gd | 10 | json | Data autoload: read-only game content from res://data/*.json (owned here since Aşama 26; the TS copy is froze… |
| loc.gd | 18 | set_lang, lang | Loc autoload: language (R23). |
| save.gd | 201 | manual_slots, slots, slot_path, has_any, play_sec, reset_progress +10 | Save autoload (Aşama 24): 1 automatic slot ("auto": entering the village border, at most once per saves.json… |
| settings.gd | 109 | load_file, override_ui_scale, save_file, apply, layout_key, layout_for +2 | Settings autoload (Aşama 24): UI size, quality, camera shake, language, FPS display. |
| sim.gd | 266 | has_world, busy, readable, settle, start_new, command_now +11 | Sim autoload: owns the world (WorldGen + SimWorld) and the fixed 30 Hz clock. |

## godot/bench/

| dosya | satır | sınıf / fonksiyonlar | açıklama |
|---|---|---|---|
| bench.gd | 322 | – | In-game bench (Aşama 22; fight mode Aşama 23): real world + golem + N AI enemies (default 32, --enemies N). |
| walkthrough.gd | 473 | route | Walkthrough bench (Aşama 23.8; real gameplay, not the synthetic fight ring): from the NEW-GAME start (normal… |

## godot/debug/

| dosya | satır | sınıf / fonksiyonlar | açıklama |
|---|---|---|---|
| map_audit.gd | 153 | MapAudit, region, layer_at, run, screen_layers, markdown | World look consistency audit (Aşama 23.8, debug output + tests/test_map_audit.gd): which ground layers and wh… |
| map_audit_run.gd | 24 | – | tools/map-audit: builds the starting map, applies the world theme, prints the MapAudit table (MAP_AUDIT lines… |
| material_sheet.gd | 189 | – | Material library page + biome test area (Aşama 30.5+31, debug only; `--material-sheet library/biomes [--time… |
| model_sheet.gd | 340 | ModelSheet | Model sheet (Aşama 23.6, debug; Aşama 23.8: one model per family, no variant rows): columns = angles (ön, yan… |
| play_bot.gd | 465 | PlayBot, make, minute, run, tick | Headless gameplay bot, port of the TS ideal bot (tools/bot/bot.ts, Aşama 26 parity check). |
| shot_probe.gd | 147 | road_point | Screenshot setup (Aşama 23.5 art test; debug builds, `--shot bridge/village/camp` in user://bench_request): p… |
| smoke_probe.gd | 272 | buttons, sig | Device smoke probe (debug builds, `--smoke` in user://bench_request): every 0.5 s prints one `GOLEM_SMOKE {js… |
| thread_stress.gd | 177 | – | Sim thread stress test (Aşama 23.7, tools/sim-thread-stress): the same seed and the same bot inputs, run once… |

## godot/

| dosya | satır | sınıf / fonksiyonlar | açıklama |
|---|---|---|---|
| main.gd | 571 | launch_args | Main scene: builds the world (Sim), the views, HUD and touch controls. |

## godot/render/

| dosya | satır | sınıf / fonksiyonlar | açıklama |
|---|---|---|---|
| art_assets.gd | 177 | ArtAssets, family_of, path, is_pbr, model_mesh, merged +8 | Decor kind -> generated model (Aşama 23.6; render only, colliders and layout unchanged). |
| art_director.gd | 364 | ArtDirector, ensure_materials, pbr_mat, register, setup, lighting +7 | Art theme (Aşama 23.5, render only): owns the shared materials (terrain, models, water, golem, enemies), the… |
| bubbles.gd | 121 | Bubbles, line_index, sync | Speech bubbles (Aşama 25, data/bubbles.json; English lines bubble.<kind>.<i>). |
| combat_feel.gd | 141 | CombatFeel, setup, on_events, kick, step, hitstop_active +3 | Combat feel (Aşama 23.9; render / animation only — reads sim events, never writes the sim, tick timing unchan… |
| combat_fx.gd | 195 | CombatFxView, setup, on_events, sync | Simple combat effects + ground loot (lootMode ground only) (render only; reads sim events and SimWorld state,… |
| day_night.gd | 284 | DayNight, start_hour, setup, sample, light_angles, apply_now +1 | Day-night cycle (Aşama 23.8; render only, no gameplay effect): time of day drives the one DirectionalLight (s… |
| decor_meshes.gd | 158 | DecorMeshes, kind_of, tint_of, mesh | Model id (Kenney names kept as asset ids in the data) -> render "kind" -> procedural flat-color mesh. |
| enemy_view.gd | 311 | EnemyView, create, default_kind, set_camera, prewarm_looks, on_events +1 | Enemy render interface (Aşama 23; swap point for Aşama 23.5 skeletal / VAT animation). |
| fx_timer.gd | 30 | FxTimer, trigger, update, active | Render-side effect countdown (hit flash, pulses). |
| golem_view.gd | 160 | GolemView, on_events, sync, pose | Golem: part model (stone body, head, arms, legs), one MeshInstance per part (swing animation). |
| ground_clutter.gd | 437 | GroundClutter, build, prepare, build_rocks | Ground cover near the camera (Aşama 29, docs/VISUAL_STANDARD.md: ground clutter ≤ 60 triangles a piece), rend… |
| ground_layers.gd | 346 | GroundLayers, biomes_json, contact_at, settle_at, forest_at, built_at +7 | Ground layer weights (Aşama 30.5+31: data-driven biomes, godot/data/biomes.json), render only. |
| iso_camera.gd | 65 | IsoCamera, follow | Game camera locked onto a target. |
| mesh_kit.gd | 100 | MeshKit, box, cyl, ball, roof, is_empty +6 | Builds one ArrayMesh (single surface, vertex colors) from transformed primitives: one draw call per mesh. |
| prewarm.gd | 85 | Prewarm, active, focus, step | Loading screen + shader / pipeline pre-warm (Aşama 23.8; walkthrough root cause: the first frames and the fir… |
| render_fx.gd | 111 | RenderFx, forward_plus, render_cfg, lut_for, add_probes, set_probe_light | Aşama 30.5+31 light / render upgrade helpers (render only; data/art/daynight.json "render", data/art/view.jso… |
| scene_lights.gd | 323 | SceneLights, setup, refresh, on_events, sync | Fire light (Aşama 23.7; Aşama 27: camp fires, burning village fires, braziers, torches (camps, village gates,… |
| skeleton_kit.gd | 382 | SkeletonKit, config, template, look_path, template_look, looks +17 | Animated skeleton template per enemy type (Aşama 23.5/23.6; render only). |
| skinned_enemy_view.gd | 85 | SkinnedEnemyView | Enemies as skinned meshes (Aşama 23.5): per enemy a pooled copy of the SkeletonKit template (Skeleton3D + one… |
| terrain_bake.gd | 122 | TerrainBake, pilot_weight, pilot_at, load_for, apply, rgba +2 | Aşama 32 baked ground data (tools/terrain/bake_splat.gd → data/terrain/splat.bin, zstd), render only. |
| travel_marker.gd | 46 | TravelMarker, sync | Destination marker of the map "Go" walk (Aşama 25): a small glowing ring + post at the route's end while the… |
| vat_enemy_view.gd | 102 | VatEnemyView, prewarm_looks | Enemies as baked-animation MultiMeshes (Aşama 23.5): one MultiMeshInstance3D per look ("enemies_<type>_v<N>",… |
| vfx.gd | 304 | VfxView, setup, set_ambient, set_sources, emit, alive +5 | Effect particles (Aşama 23.7; render only, reads sim events / world state, never writes them). |
| village_view.gd | 222 | VillageView, setup, along, sync | Villagers and the named NPCs (Aşama 25; render only, reads the sim). |
| villager_view.gd | 83 | VillagerView, meshes, pose | Villager rig (Aşama 23.6; render only): parts from assets/gen/models/villager_<variant>.scn (tools/art/make_m… |
| world_props.gd | 190 | WorldProps, setup, set_village_state, cliff_rocks | Aşama 27 props view (render only, reads WorldGen.props): one MultiMesh per (model, village-state) group, the… |
| world_view.gd | 853 | WorldView, setup, set_village_stages, rebuild_art, update_focus, inst_transform +5 | Renders the static world from WorldGen (read only): streamed terrain chunks (built on a worker thread, upload… |

## godot/sim/

| dosya | satır | sınıf / fonksiyonlar | açıklama |
|---|---|---|---|
| colliders.gd | 53 | Colliders, r3, bake, bridge_rail_boxes, append | Static collision baking, port of src/world/colliders.ts: decor instances + per-model shapes (colliders.json)… |
| combat.gd | 254 | Combat, nearest_enemy, refuse_in_zone, apply_attack_command, skill_unlocked, rank_of +6 | Attacks, skills, damage, projectiles (port of src/sim/systems/combat.ts). |
| data_store.gd | 18 | DataStore, load_json | Loads res://data/<name>.json into Dictionaries (shared by the Data autoload, tests and tools). |
| dialog_ops.gd | 58 | DialogOps, cond_ok, all_ok, resolve, visible_choices | Dialog trees (port of src/sim/dialog.ts, dialogs.json): conditions and routing only. |
| econ_ops.gd | 186 | EconOps, sell_price, buy_price, trade_materials, shop_of, restock_in +8 | Economy (port of src/sim/economy.ts + craft.ts; economy.json, skills.json ranks[].cost, recipes.json). |
| enemy_ai.gd | 224 | EnemyAI, state_of, ai_system | Data-driven monster brains (port of src/sim/systems/ai.ts). |
| fixed_step.gd | 36 | FixedStep, advance, reset | Fixed 30 Hz simulation clock (port of src/game/GameLoop.ts): accumulator, max steps per frame (no spiral of d… |
| golem_stats.gd | 26 | GolemStats, compute | computeStats (src/sim/data.ts): limbs.json base + equipped limbs + levels.json perLevel, then caps. |
| i32.gd | 37 | I32, imul, to_i32, f_to_u32, js_round | 32-bit integer helpers matching JavaScript semantics (Math.imul, /0, >>>0). |
| inventory_ops.gd | 43 | InventoryOps, equip, unequip | Golem screen operations (Aşama 24; port of src/sim/inventory.ts equipFromInventory + unequip + take all pendi… |
| layout.gd | 426 | Layout, zones_for, ring_area, keep_index, is_tree_id, generate +1 | World layout generation, port of src/world/layout.ts (generateLayout + villageInstances), same rng draw order. |
| loot.gd | 318 | Loot, slots_used, has_free_slot, can_take_material, add_material, add_limb +13 | Drops, ground stacks, gold and the inventory place rule (ports of src/sim/systems/loot.ts, src/sim/inventory.… |
| nodes_place.gd | 104 | NodePlacement, r2, site_problem, place | Gathering node placement, port of placeNodes() in src/sim/nodes.ts (seeded, groups + extra, ids n0..). |
| pathfind.gd | 259 | Pathfind, find | Deterministic A* over the walkable world (Aşama 25, map "Go"). |
| progress_sys.gd | 173 | ProgressSys, grant_kill_xp, add_xp, node_type, gather_ticks, regrow_ticks +7 | XP / levels (src/sim/systems/xp.ts), gathering nodes (src/sim/nodes.ts: gather + regrow, yields from w.node_r… |
| props_place.gd | 201 | PropsPlace, place | World props (Aşama 27; data/props.json): camp gear (tents, palisades, braziers, Legion banners, crates, barre… |
| quest_sys.gd | 306 | QuestSys, log_of, has_flag, add_flag, progress, objective_done +10 | Quests (port of src/sim/quests.ts, quests.json). |
| rng.gd | 29 | Rng, next_u32, next, range_f | Seeded PRNG (mulberry32), bit-exact with src/sim/rng.ts. |
| save_model.gd | 64 | SaveModel, golem_to_dict, apply_golem | Golem progress as plain JSON data (Aşama 23.7: the part of the Aşama 25 save that exists today): level, XP, H… |
| sim_data.gd | 167 | SimData, from_loader, balanced_enemies, sec_ticks, xp_to_next, xp_for_kill +5 | Read-only game tables for the sim (src/sim/data.ts): enemies with levels.json enemyBalance, skills, status, l… |
| sim_entity.gd | 167 | SimEntity, is_airborne, is_down, is_blind, is_disabled | One simulated body (src/sim/entity.ts): golem, enemy or projectile. |
| sim_math.gd | 41 | SimMath, quantize, angle_delta, hyp, hypot | src/sim/math.ts helpers (float64; never Vector2/Vector3 in the sim: those are float32). |
| sim_world.gd | 1091 | SimWorld, set_data, seconds_to_ticks, setup, alloc_id, apply_golem_stats +28 | Authoritative game state (port of src/sim/World.ts). |
| static_grid.gd | 184 | StaticGrid, count, hits, contact, push | Static collision for the simulation, port of src/sim/collision.ts StaticGrid (uniform grid over circles/boxes… |
| status_sys.gd | 181 | StatusSys, set_airborne, launch, knock_down, blind, blind_heading +2 | Statuses + skill zones (port of src/sim/systems/status.ts; parameters data/status.json). |
| terrain.gd | 671 | Terrain, has_heightmap, cliff_f, is_cliff, is_solid, pond_radius +12 | Pure terrain model, port of src/world/terrain.ts (same numbers: polylines in float32 like the TS Float32Array… |
| travel_sys.gd | 111 | TravelSys, active, start, cancel, enemy_alert, system | Walk to a map point (Aşama 25): the Travel command asks Pathfind for a route (deterministic, in the sim) and… |
| value_noise.gd | 37 | ValueNoise, hash2, hash2f, noise2, smoothstep_js | Deterministic integer-hash value noise, bit-exact with src/world/noise.ts. |
| village_sys.gd | 519 | VillageSys, idx, at_least, def_of, raid_id, raid_camp_def +30 | Village state machine (port of src/sim/village.ts, R2/R3; values in villages.json / npcs.json):   invaded --(… |
| world_gen.gd | 143 | WorldGen, build, nearest_dry64 | The starting map built from data (port of tools/world/bake.ts for "meadow" + the sim's static setup): terrain… |

## godot/tests/

| dosya | satır | sınıf / fonksiyonlar | açıklama |
|---|---|---|---|
| golden_io.gd | 14 | GoldenIO, repo_path, json | Reads repo files outside res:// (docs/golden fixtures) for headless tests (editor/CLI only, not in exports). |
| sim_fixture.gd | 45 | SimFixture, data, gen, world, bare_world, golem +1 | Shared test setup: SimData from res://data (cached), the starting-map WorldGen (cached), worlds and golems. |
| test_activation.gd | 130 | before_all, test_radii_from_data, test_enter_and_exit_with_hysteresis, test_max_active_cap, test_dormant_timer_runs, test_water_is_not_walkable | Camp activation (R1, activation.json): enter at viewDistance + margin (36 u), exit beyond + hysteresis (44 u)… |
| test_bag_model.gd | 98 | before_each, test_rows_limbs_first_by_rarity_then_materials, test_equip_swaps_and_unequip_needs_a_place, test_commands_go_through_the_sim, test_detail_rules, test_sources | Aşama 24 Bag rules: text list (limbs first by rarity in rarity colour, then materials), info strip (limb stat… |
| test_bot_parity.gd | 85 | test_a_retake_bot, test_ideal_bot_matches_ts_golden, test_port_rules_report | Aşama 26 parity: the TS ideal bot (tools/bot/bot.ts) ported to Godot (debug/play_bot.gd) plays the starting c… |
| test_combat_feel.gd | 40 | before_each, test_hitstop_and_shake, test_enemy_reactions | Combat feel (Aşama 23.9; render only): the golem's hit pauses animation clocks (hit-stop), shake decays and c… |
| test_combat_golden.gd | 326 | before_all, after_all, test_golden_present, test_duels, test_skills, test_chances +3 | Combat golden (docs/golden/combat.json from tools/dev/combat-golden.ts): the same fixed-seed scenarios run in… |
| test_combat_rules.gd | 422 | test_damage_formula_matches_ts, test_kill_gives_xp_and_level_curve, test_ai_notice_chase_attack_leash_return, test_ai_think_rate_flag, test_skill_unlocks_cooldowns_and_ranks, test_slam_airborne_then_down_then_up +9 | Aşama 23 rules: damage formula, AI states + leash, skills / statuses / cooldowns / unlocks, XP curve, loot an… |
| test_day_night.gd | 33 | test_cycle_length_and_start, test_curves_interpolate_and_wrap, test_readability_floor | Day-night cycle (Aşama 23.8, render only): 24 min day (10 day / 2 dusk / 10 night / 2 dawn), starts at dusk,… |
| test_econ_quests.gd | 243 | test_economy_matches_ts_golden, test_trade_rules_and_restock, test_sell_respects_gold_cap, test_rank_up_costs_gold_and_level, test_q1_chain_and_repair_start, test_reward_that_does_not_fit_waits_in_pending_queue +5 | Aşama 25 items 3-4: economy against the TS golden (docs/golden/economy.json), trade / rank / craft rules, que… |
| test_enemy_view.gd | 95 | test_corpse_cap_and_counts, test_animated_views_same_contract, test_vat_bake_rest_frames, test_looks_mixed_per_type | EnemyView (render interface): reads the sim only; at most render.json corpse.maxDrawn corpses drawn, newest f… |
| test_fixed_step.gd | 46 | test_accumulates_to_ticks, test_alpha_range, test_hitch_is_capped, test_fx_timer_resets_when_paused, test_sim_world_tick_counts | Fixed 30 Hz clock: accumulator, max steps (no spiral of death), interpolation alpha; FxTimer pause reset. |
| test_hold_repeat.gd | 38 | test_held_actions_after_delay, test_ready_reads_cooldowns | Hold to use (Aşama 23.8): a tap fires once, a held button repeats after HOLD_DELAY whenever its cooldown ends… |
| test_loc.gd | 123 | test_every_key_translated, test_missing_turkish_falls_back_to_english, test_default_english_and_switch, test_approved_names, test_no_hardcoded_text_in_ui, test_window_keys_complete | Language (R23): English default, every key has en + tr; approved English names (PORT_SPEC §7). |
| test_loot_direct.gd | 154 | test_default_mode_is_direct, test_kill_adds_to_inventory_nothing_on_ground, test_same_drop_events_as_ground_mode, test_full_inventory_queues_then_transfers, test_pending_cap_and_limbs, test_gather_overflow_goes_to_pending_in_direct_mode +1 | Aşama 23.7 loot change (data/port/sim.json lootMode "direct"): kill drops go straight into the killer's inven… |
| test_map_audit.gd | 47 | before_all, test_single_theme_and_ground_set, test_every_decor_kind_mapped, test_no_variant_files | One world look (Aşama 23.8): every decor kind and gathering node maps to a generated model of an allowed fami… |
| test_npc_windows.gd | 139 | before_each, after_each, test_direct_npcs_open_their_window, test_elder_dialogue_offers_and_accepts_q1, test_trade_window_sells_through_the_sim, test_forge_crafts_when_affordable +3 | Aşama 25 windows: dialogue / forge / trade / training build and act through sim commands; the dialogue walks… |
| test_pathfind.gd | 151 | test_route_crosses_the_brook_only_on_the_bridge, test_route_goes_around_houses_and_trees, test_route_is_deterministic, test_unreachable_goal_goes_to_nearest_reachable_point, test_travel_walks_the_golem_to_the_goal, test_input_cancels_travel +1 | Aşama 25 item 5: A* route over the real map (rivers only at the bridge, around trees / houses, deterministic,… |
| test_pbr_assets.gd | 62 | before_all, test_family_texture_sets, test_models_load_with_uvs_and_family_materials, test_golem_parts_and_material | Aşama 28 PBR pipeline (tools/art/make-pbr): every family has its albedo / normal / ORM set, normal maps are i… |
| test_rng.gd | 47 | test_golden_present, test_sequences_bit_exact, test_next_is_unit_interval, test_hash_and_noise, test_imul_matches_js | mulberry32 + integer hash noise must be bit-exact with TS (docs/golden/rng.json, tools/dev/world-golden.ts). |
| test_save_slots.gd | 124 | before_each, after_each, test_slots, test_save_load_delete_roundtrip, test_continue_is_newest, test_schema1_file_loads +2 | Aşama 24 save slots: 1 automatic + 5 manual; save / load / delete, slot summary, Continue = newest slot, auto… |
| test_terrain_heightmap.gd | 82 | before_all, test_loaded_and_bilinear, test_walkable_slope, test_walkable_mask_is_layout, test_splat_bake | Aşama 32 baked terrain (tools/terrain): the sim height comes from data/terrain/height.bin. |
| test_touch_controls.gd | 108 | before_each, after_each, test_fills_viewport_and_rects_on_screen, test_multitouch_stick_and_dodge, test_joystick_attack_and_skill_together, test_hud_caption_inset_only_in_window_mode | Touch controls (Stage 22.1 bug: under a CanvasLayer the anchors never resolved, size stayed 0, so the joystic… |
| test_ui_layout.gd | 256 | test_scale_applies_to_every_element, test_editor_moves_resizes_stores, test_settings_shows_one_number, test_bag_columns_do_not_overlap, test_text_contrast, test_windows_fit_every_screen_and_size | UI layout: element sizes / scale (Aşama 30), editor, Bag columns, contrast, windows on 5 screens x 3 sizes. |
| test_ui_windows.gd | 91 | before_each, after_each, test_open_pauses_and_hides, test_every_window_builds, test_back_button, test_tab_hit_test +1 | Aşama 24 windows: opening one pauses the sim, hides the HUD and the controls and stops the 3D world; closing… |
| test_village.gd | 194 | test_raiders_spawn_and_zone_off, test_cleared_when_every_raider_dies_then_repair_stages, test_npcs_unlock_by_state_and_stage, test_workshop_closed_while_invaded, test_zone_blocks_enemy_damage_and_combat_after_cleared, test_respawn_rule_follows_state +3 | Aşama 25 item 1: village state machine, raiders, zones, NPC unlocks, spawn rule, save round trip. |
| test_world_golden.gd | 298 | test_world_golden, test_retake_world | World generation equals docs/golden/world.json (tolerance 1e-4). |

## godot/ui/

| dosya | satır | sınıf / fonksiyonlar | açıklama |
|---|---|---|---|
| bag_model.gd | 93 | BagModel, rows, limb_stats, equip_diff, sources, fmt | Bag list / detail rules (Aşama 24, TS-approved): a text list without pictures, "Name ... |
| damage_numbers.gd | 143 | DamageNumbers, setup, font_for, on_events, sync | Floating damage / heal / XP numbers: a fixed pool of Labels (no allocation in play), projected from the world… |
| game_ui.gd | 505 | GameUi, bar, pause_button, is_open, hit_test, open +10 | Windows (Aşama 24, TS-approved UI): bottom tab bar between the joystick and the skill buttons (Map, Bag, Ques… |
| golem_preview.gd | 86 | GolemPreview | Golem on its own small 3D stage (Aşama 24: Bag preview, main menu background): own World3D, one key light + a… |
| hints.gd | 55 | Hints, material_sources, node_sources, source_line | Quest hints (TS src/sim/hints.ts, Aşama 26 parity): where a material comes from, for the dialogue "missing" b… |
| hold_repeat.gd | 19 | HoldRepeat, attack_ready, dodge_ready, skill_ready | Hold to use (Aşama 23.8): when a held button may fire again (pure reads of the player entity; the sim still v… |
| hud.gd | 148 | Hud, set_state, top_inset, is_windowed, hp_rect, xp_rect +1 | Top-left HUD: level badge, HP bar with the XP bar directly under it (same size, orange fill, white text), pen… |
| loot_toast.gd | 120 | LootToast, place, on_events, tick | Loot notification (Aşama 23.7, lootMode direct): small, short-lived text lines, no icon: "+2 Bone"; a limb sh… |
| main_menu.gd | 77 | MainMenu | Main menu (Aşama 24): the golem on a dark stage in the background (drag to turn), Continue (newest slot), New… |
| notice.gd | 124 | Notice, place, tracker_font, notice_font, push, tick +1 | Village / quest announcements (Aşama 25): one centered line at a time (queued, 3 s each), plus the small ques… |
| stick_math.gd | 31 | StickMath, to_world | Stick (screen space, y up) -> world MoveDir for the isometric camera (port of TouchInput.update): same on-scr… |
| touch_controls.gd | 319 | TouchControls, release_all, held_actions, hold_button, set_state, joystick_rect +4 | Touch-only controls (rule 5): fixed virtual joystick (bottom left); bottom right: attack (big), dodge beside… |
| ui_editor.gd | 253 | UiEditor, pick, valid, move_to, set_el_scale, select +2 | Aşama 30 UI editor (Settings -> Edit layout): the game stays paused with the HUD and controls visible; every… |
| ui_kit.gd | 97 | UiKit, button, row, scroll, panel, confirm | Small builders for the windows (Aşama 24): buttons at touch size, rows, a modal confirm box, a scroll list. |
| ui_layout.gd | 305 | UiLayout, cfg, base_u, margin, top_inset, default_centers +6 | Aşama 30: one layout for every in-game UI element, from the measurement table data/port/ui.json "layout". |
| ui_theme.gd | 243 | UiTheme, tex, frame, k_for, dp_px, touch_for +14 | Window visual language (Aşama 24, TS-approved UI): dark minimal opaque panels, small readable type (body 13,… |
| win_bag.gd | 240 | BagWindow, build, detail | Bag (Aşama 24, TS-approved): left a large golem preview (drag to turn) with the 6 limb slots and a narrow sta… |
| win_codex.gd | 61 | CodexWindow, build | Codex (Aşama 24): enemies met (kills, what they drop) and loot found (count, where it comes from). |
| win_craft.gd | 73 | CraftWindow, build | Forge (Aşama 25): every recipe (recipes.json) as a list row, name left and cost right, rarity colour; the rec… |
| win_dialog.gd | 139 | DialogWindow, build, finish, typing | Dialogue (Aşama 25; Aşama 27: in-world talk panel at the bottom of the screen, GameUi._build_dialog): speaker… |
| win_intro.gd | 69 | IntroWindow, build | Opening story (TS R11 intro, Aşama 26 parity): data/intro.json pages shown in order on the first new game (Se… |
| win_lists.gd | 21 | WinLists, card, column | Shared layout for the text windows (Quests, Codex, Skills): a scrolling column of cards. |
| win_map.gd | 291 | MapWindow, build, to_map, to_world, terrain_texture, camp_loot +2 | Map (Aşama 24, TS-approved): drawn from world data (terrain heights, river / pond, roads; render-side image m… |
| win_master.gd | 78 | MasterWindow, build | Training (Aşama 25): the four skills as rows (name left; next rank, cost right). |
| win_pause.gd | 26 | PauseWindow, build | Pause (Aşama 24): Resume, Save, Load, Settings, Main Menu (confirm: progress since the last save is lost). |
| win_quests.gd | 88 | QuestsWindow, build, rewards | Quests (Aşama 25): active (objectives with progress, ready ones say who takes the hand-in), available (the gi… |
| win_saves.gd | 81 | SavesWindow, build, describe | Save / Load (Aşama 24): the automatic slot + 5 manual slots with a summary (level, play time, date, village s… |
| win_settings.gd | 102 | SettingsWindow, build | Settings (Aşama 24): UI size 80–120 %, quality Low / Medium / High (a change in game reloads the world throug… |
| win_skills.gd | 33 | SkillsWindow, build | Skills (Aşama 24): the four skills with rank, unlock level, cooldown at the current rank and a short text. |
| win_trade.gd | 102 | TradeWindow, build | Trade (Aşama 25): Buy / Sell toggle, one row per trade material (name left; price, stock or carried right), a… |

## tools/art/

| dosya | satır | açıklama |
|---|---|---|
| artkit.gd | 340 | Shared generator library for tools/art/*.gd (Aşama 23.6). No randomness: every shape and texture comes from t… |

## tools/art/blender/__pycache__/

| dosya | satır | açıklama |
|---|---|---|
| pbrkit.cpython-314.pyc | 275 | �C�%�'�"� |

## tools/art/blender/

| dosya | satır | açıklama |
|---|---|---|
| cart.py | 148 | – |
| golem.py | 275 | Blocks per part: (centre, size, top=(sx,sz), front=(sx,sy), rot=(x,y,z) degrees, tone index). |
| ground.py | 554 | ---------------------------------------------------------------- layers |
| pbrkit.py | 590 | ---------------------------------------------------------------- textures (numpy, tileable) |
| rocks.py | 147 | – |
| ruins.py | 283 | – |
| textures.py | 266 | props_trim strips in Blender UV space (v from the bottom); tools/art/blender/*.py map parts into them. |

## tools/art/

| dosya | satır | açıklama |
|---|---|---|
| device-shot | 34 | Tablet screenshot of the Godot debug APK, full screen (Aşama 23.5 art test). |
| img.gd | 106 | Image helper (Aşama 30.5+31): PNG -> JPG (scaled), side-by-side strips. |
| make-all | 14 | Regenerate every generated asset (Aşama 23.6/23.7): textures, vfx atlas, world models, golem, enemy looks |
| make-pbr | 26 | PBR pipeline (Aşama 28): Blender headless + numpy, seeded and reproducible -> godot/assets/gen/pbr/. |
| make_icons.gd | 304 | Tab icons (Aşama 25), drawn procedurally, seeded and reproducible (no ready-made art; replaces the Phosphor s… |
| make_models.gd | 888 | World model families (Aşama 23.6), seeded and reproducible. Aşama 23.8: ONE model per name (one dark language; |
| make_props.gd | 596 | Aşama 27 props and landmark models (seeded, reproducible; same Kit / vertex-colour language as make_models.gd… |
| make_skeleton.gd | 976 | Modular procedural skeleton warriors (Aşama 23.5 base, 23.6 variants, Aşama 23.7 modular), reproducible (no |
| make_textures.gd | 135 | Procedural textures (Aşama 23.6; one ground set since Aşama 23.8), seeded and tileable, 512 px: |
| make_ui.gd | 338 | UI skin (Aşama 27), drawn procedurally, seeded and reproducible (no ready-made art): |
| make_vfx.gd | 147 | Effect sprite atlas (Aşama 23.7), seeded: godot --headless --path godot -s "$PWD/tools/art/make_vfx.gd" |
| pbr-import.mjs | 38 | Import settings for the PBR pipeline textures (Aşama 28; run by tools/art/make-pbr): |
| ref-stats | 17 | Aşama 31.1: reference measurement (img.gd stats) of game frames vs ~/golem-ref/ref1.png (not in the repo). |
| stage-shots | 32 | Fixed before/after camera set (Aşama 30.5+31): bridge, camp, village, wild, waterside; game distance + close-… |

## tools/assets/

| dosya | satır | açıklama |
|---|---|---|
| credits.py | 19 | – |
| fetch.sh | 37 | Aşama 30.5+31: download the material library sources (tools/assets/sources.json) into the cache outside git a… |
| grade.json | 214 | – |
| process.py | 204 | – |
| resolve.py | 98 | name, group, source, asset id, note (why / how it is used) |
| sources.json | 921 | – |

## tools/

| dosya | satır | açıklama |
|---|---|---|
| codemap.mjs | 48 | node tools/codemap.mjs: writes docs/CODEMAP.md for the Godot game (Aşama 26: the TS sources moved to legacy-t… |
| device-smoke | 164 | Device input smoke test (Godot debug APK; Aşama 22.1, extended in Aşama 23): install, launch with --smoke |
| godot-check | 80 | Godot checks (Aşama 22). Short summary on screen, full output in logs/godot-*.log. |
| map-audit | 13 | World look consistency audit (Aşama 23.8): ground layer and model per region of the starting map |
| setup-env.sh | 144 | Golem Architect geliştirme ortamı (tablet: Termux → proot Ubuntu, aarch64). Tek komut: bash tools/setup-env.sh |
| sim-thread-stress | 25 | Sim thread stress test (Aşama 23.7; Aşama 26 summary): same seed + bot inputs, synchronous vs worker-thread t… |

## tools/terrain/.cache/

| dosya | satır | açıklama |
|---|---|---|
| base.bin | 6842 | ľ�nȾ��̾��ѾV~־P�۾t�����\�o����L���� ����Ӡ�Ci	��&�-��r�����i��������o�a� �(�"��$�\h%��&���'�… |

## tools/terrain/.cache/cards/

| dosya | satır | açıklama |
|---|---|---|
| 0.png | 512 | 5%�d�\�=���u��?�c������r�ݮ�>G����N<w/����ﶢY�^�ÿW<2�%ށ�q�$������a�Q��z�r���z$ô��y�^x�?��L_��������ٛ���… |
| 1.png | 295 | – |
| 2.png | 366 | u |
| 3.png | 571 | i+Z�Ś~,?D/�e���%O$�r���F�a�˄g=��HxF�t�����n�S��I���Y��S1A�����ӻ` � Ʈ��gt.�W�K��EP)�T�~�Nhf�w6���5… |
| 4.png | 463 | {��}�����m����(�oj��e�n�O8vxW�Z��gX������5EF�l>.`0b�	x��^ao!�t&dK�G�K�W��84�f�:Oy�I�AI��k��N�a����`… |
| 5.png | 434 | g�3�Qݤ�"�(��cX$嚇	�^��5���[n�2� 4�w64� |
| 6.png | 396 | ��/`E�J�*������2߬ҞvcC�����˓��X �� |
| 7.png | 261 | ���X��� 8E�7���(�]��><���� T��s�`9�m?����A���av66W�omlL~�o�������/�ҳ�Qޙ�6�{9�ϣ��+v/����Ľh9O�y/��… |

## tools/terrain/.cache/

| dosya | satır | açıklama |
|---|---|---|
| erode | 64 | – |
| fields.bin | 9263 | <yO>6%�>:��>l��>��>���>ܸ>s=�>*��>%?�L?�?�c?VP�>d8�>��>X˶>�ۣ>���>Ug>a�?>wC4>��:>�O>��G>�7>�y%>�%!… |

## tools/terrain/

| dosya | satır | açıklama |
|---|---|---|
| bake | 18 | Aşama 32 terrain bake: analytic layout -> relief + erosion (C) -> godot/data/terrain/height.bin (+ splat bake… |
| bake_splat.gd | 104 | Aşama 32 terrain bake, step 3 (headless): ground layer splat + erosion fields + height normals on the 0.5 m g… |
| cover_cards.py | 176 | name, object name hint, view ("front" / "side" / "top"), kind |
| dump_base.gd | 88 | Aşama 32 terrain bake, step 1 (headless): samples the analytic terrain (godot/sim/terrain.gd, the pre-32 heig… |
| erode.c | 327 | include <math.h> |
| splat_view.gd | 37 | Debug: top-down PNG of the baked splat (dominant layer colour, shaded by the relief normal) over a rect. |

## tools/

| dosya | satır | açıklama |
|---|---|---|
| walkthrough | 53 | Walkthrough bench (Aşama 23.8; every visual stage, docs/STAGE_TEMPLATE.md): real gameplay route from the new-… |
