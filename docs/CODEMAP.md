# CODEMAP (otomatik)

`npm run codemap` ile üretilir, elle düzenleme. Oryantasyon için önce bunu oku, sonra `grep -n` ve aralıkla oku.
Sütunlar: dosya · satır · ana dışa aktarımlar (en çok 6) · dosya başı yorumundan tek satır.

## src/assets/

| dosya | satır | dışa aktarım | açıklama |
|---|---|---|---|
| ModelLibrary.ts | 186 | DecorModel, models | Loads the optimized GLB files from public/models (built by tools/assets) and hands out clones / instancing-re… |

## src/

| dosya | satır | dışa aktarım | açıklama |
|---|---|---|---|
| env.d.ts | 3 | – | – |

## src/game/

| dosya | satır | dışa aktarım | açıklama |
|---|---|---|---|
| Benchmark.ts | 431 | BENCH, QUALITY_NAMES, BenchOptions, BenchEnvironment, BenchmarkRun, BenchMedian +12 | Benchmark (measurement only): the stress-test bot route, world and enemy count, at a chosen quality level, re… |
| Game.ts | 1664 | Game | Wires the layers together: TouchInput --(Command)--> Simulation --(World state + events)--> Renderer / HUD No… |
| GameLoop.ts | 74 | GameLoop | Max ticks simulated per frame; avoids a "spiral of death" after a hitch. |
| PerfMonitor.ts | 74 | PerfMonitor, PerfWindow | Rolling frame-time statistics for the performance overlay (Settings > FPS göstergesi). |
| StressTest.ts | 604 | STRESS, StressDriver, SLOW_FRAME_MS, MetricsSummary, SPIKE_MS_LEGACY, spikeMsFor +8 | In-village stress loop (5d): a 5 u circle around the starting village's well square. |
| bubbles.ts | 114 | BubblesData, BUBBLES, Bubble, bubbleLines, BubbleDirector | Speech bubbles (R2/R3, Aşama 15; Aşama 18: no loop), pure + deterministic. |
| mapMarkers.ts | 107 | MarkerKind, MapMarker, mapMarkers, MapEnemy, getMapEnemies, enemyCard +3 | Map data (Aşama 10), pure (no DOM): markers from the existing JSON (villages + their NPCs, craft stations, ca… |
| mapTerrain.ts | 125 | MapImage, MapDecor, decorFromLayout, buildMapImage | Map terrain image (Aşama 10), pure: RGBA pixels of the walkable world seen from above, built ONCE from the te… |
| stressRoute.ts | 115 | STRESS_HALF, STRESS_ROUTE, RouteFollower | Pure data (no DOM): the stress-test bot's patrol over the terrain. |
| villagers.ts | 133 | Placed, EXIT_STAGGER, walkRoute, npcRoute, villagerRoute, villagePeople +3 | Villager placement (R2/R3, Aşama 15), pure: where the elder and the villagers of a village stand / walk for i… |

## src/input/

| dosya | satır | dışa aktarım | açıklama |
|---|---|---|---|
| TouchInput.ts | 127 | TouchInput | Touch controls -> Commands. |

## src/

| dosya | satır | dışa aktarım | açıklama |
|---|---|---|---|
| main.ts | 16 | – | – |

## src/platform/

| dosya | satır | dışa aktarım | açıklama |
|---|---|---|---|
| lifecycle.ts | 30 | LifecycleHandlers, isNative, installLifecycle, minimizeApp | – |
| viewport.ts | 128 | setViewForTest, viewSize, onViewportChange, safeInsets, installViewport, ScreenReportExtra +1 | Viewport handling: the game always fills the *visible* area (address bar shown or hidden, fullscreen or not),… |

## src/render/

| dosya | satır | dışa aktarım | açıklama |
|---|---|---|---|
| Bridge.ts | 69 | createBridgeMesh | Procedural wooden bridge (planks, stringers, posts, rails): one merged mesh, drawn with the shared decor mate… |
| DynamicResolution.ts | 134 | MIN_RATIO, LEVELS, COOLDOWN_SEC, DynamicResolution | Dynamic resolution: the canvas pixel ratio follows the frame rate, in a few discrete steps (each change reall… |
| EntityViews.ts | 266 | EntityViews | Mirrors simulation entities as views. |
| Environment.ts | 301 | ThemeDef, THEMES, Environment | – |
| GameRenderer.ts | 688 | GameRenderer, ResizeRecord | Read-only view of the simulation. |
| GolemPreview.ts | 128 | GolemPreview | Golem preview inside the inventory window (Aşama 19). |
| IsoCamera.ts | 79 | IsoCamera | Orthographic isometric camera locked onto a target. |
| LimbIcons.ts | 63 | limbIconStats, limbIcon, warmLimbIcons | Limb icons for the inventory (Aşama 18): each limb's real model (limbShapes) drawn ONCE into a small offscree… |
| NodeViews.ts | 139 | NodeViews | Gathering nodes (R5, Aşama 14): ONE InstancedMesh per node type (log, rock, iron since Aşama 17: +3 draw call… |
| Pickups.ts | 86 | Pickups | Material stacks on the ground: ONE InstancedMesh (one draw call whatever the count, no shadow pass), a small… |
| Showroom.ts | 108 | Showroom | Character preview used by the menus: the golem on a stone pedestal, slowly turning, on a sunny meadow under a… |
| Terrain.ts | 52 | createTerrainMaterial | Ground material: grass texture x large-scale tint (vertex colors), plus the per-vertex surface mask aSurf = (… |
| VillagerViews.ts | 110 | buildVillagerGeometry, VillagerViews | Villagers (R2, Aşama 15): ONE procedural low-poly humanoid (legs, torso, arms, head, hair; ~250 triangles, ve… |
| Water.ts | 182 | waterUniforms, createPond, createRiver | – |
| ZoneRing.ts | 75 | ZoneRing | Safe-zone border (5f): a thin band on the ground along each village's safeRadius, draped on the terrain once… |
| atmosphere.ts | 105 | cloudUniforms, withCloudShadows, SkyColors, createSkyDome | Daylight atmosphere helpers shared by the world and the menu showroom. |
| canopyCut.ts | 93 | CANOPY_MAX, canopyUniforms, withCanopyCut, setCanopyTargets | Tree crowns between the camera and the golem / the nearest creatures are punched through with an ordered dith… |

## src/render/chunks/

| dosya | satır | dışa aktarım | açıklama |
|---|---|---|---|
| ChunkManager.ts | 404 | loadLayout, ChunkStats, ChunkLoadTiming, CHUNK_LOG_MAX, ChunkManager | Runtime chunk streaming (GDD "Teknik kararlar / Chunk ve performans"): - layouts are pre-baked at build time… |
| chunk.worker.ts | 149 | WorkerIn, BuiltChunk, Sphere | / <reference lib="webworker" /> Chunk geometry worker: no three.js, plain typed-array math. |

## src/render/fx/

| dosya | satır | dışa aktarım | açıklama |
|---|---|---|---|
| Cracks.ts | 83 | Cracks | Ground cracks (Aşama 13: Yer Vuruşu, Deprem): radial dark strips on the ground, one InstancedMesh + one mater… |
| DamageNumbers.ts | 85 | DamageNumbers | Floating combat text using a small pool of DOM nodes (crisp text, no texture atlas). |
| Particles.ts | 194 | ParticleSpec, ParticlePool | – |
| Telegraphs.ts | 200 | Telegraphs, Shockwaves | – |
| VillageFire.ts | 127 | VillageFire | House fires of an invaded village (R2/R3, Aşama 15): flames and smoke as TWO instanced quads (one draw call e… |

## src/render/golem/

| dosya | satır | dışa aktarım | açıklama |
|---|---|---|---|
| GolemModel.ts | 335 | GolemAnimInput, GolemModel | – |
| hitFlash.ts | 32 | FLASH_SEC, FLASH_STRENGTH, HitFlash | Hit flash timer of one golem (pure, testable). |
| limbShapes.ts | 169 | LimbGeometry, GOLEM_RIG, buildLimb | Procedural limb meshes. |
| materials.ts | 136 | shaderTime, RARITY_COLORS, STONE_COLORS, GOLD, GolemMaterialSet, createMaterials +1 | Shared clock for every animated shader. |
| rock.ts | 111 | RockOptions, rock, spike, ring | Deterministic hash -> [0,1). |

## src/render/

| dosya | satır | dışa aktarım | açıklama |
|---|---|---|---|
| ground.ts | 19 | groundY, decalY | Ground height under a point (the same model the simulation uses). |
| offscreen.ts | 42 | renderInto | Render scene through the MAIN renderer into its bottom-left corner (w x h css px) and copy the pixels to dst… |
| renderConfig.ts | 41 | CorpseCfg, CanopyCutCfg, CORPSE, CANOPY, corpseCap | Render-only parameters (src/data/render.json, Aşama 14): corpse draw budget, canopy cut-out. |
| views.ts | 389 | FxContext, View, PlayerView, EnemyView, ProjectileView | Shared services views can use for effects. |
| wind.ts | 130 | windUniforms, withWind, windProfile, applyWindWeights | GPU wind for static, batched decor (no extra draw calls, no CPU work per plant). |

## src/save/

| dosya | satır | dışa aktarım | açıklama |
|---|---|---|---|
| autosave.ts | 8 | villageSaveDue | Autosave trigger (Aşama 20), pure so tests can check it without the game. |
| save.ts | 235 | SAVE_VERSION, SAVE_KEY, SaveV12, StoryFlags, SaveData, SaveSettings +11 | Basic save (step 3d): golem position, level, XP and equipped limbs; v2 (step 6): + limb inventory; v3 (step 6… |
| slots.ts | 78 | LEGACY_KEY, AUTO, SAVE_CFG, SLOT_IDS, SlotId, slotKey +14 | Save slots (Aşama 19): 1 auto + N manual (src/data/saves.json). |

## src/settings/

| dosya | satır | dışa aktarım | açıklama |
|---|---|---|---|
| Settings.ts | 73 | Quality, JoystickSide, JoystickSize, Settings, UI_SCALE, clampUiScale +5 | – |

## src/sim/

| dosya | satır | dışa aktarım | açıklama |
|---|---|---|---|
| Simulation.ts | 32 | Simulation | Owns the World and a queue of tick-stamped commands. |
| World.ts | 610 | WorldSnapshot, CampSlot, CampState, CORPSE_TICKS, World | – |
| codex.ts | 147 | CODEX_VERSION, CodexEnemy, CodexSource, Codex, newCodex, cloneCodex +7 | Codex (Aşama 10, R8): what the player has OBSERVED, never what the data says. |
| collision.ts | 177 | StaticGrid | Static collision for the simulation (no DOM / three.js). |
| commands.ts | 36 | Command, CommandType, TickCommand | Every player intent becomes a Command. |
| constants.ts | 17 | TICK_RATE, DT, ARENA_HALF_SIZE, MOVE_DIR_MAX, DODGE | Fixed simulation rate. |
| contentCheck.ts | 103 | checkQuests, checkDialogs | Checks of the hand-edited quest / dialog / NPC data (5e). |
| craft.ts | 46 | CraftCheck, missingFor, canCraft, craft | Crafting (step 6): limbs are only obtained here. |
| data.ts | 615 | Rarity, SlotId, SLOTS, GolemStats, LimbDef, EnemyDef +89 | Game content lives in src/data/*.json. |
| dialog.ts | 43 | DialogCtx, condOk, allOk, resolveNode, visibleChoices | Dialog trees (5e, dialogs.json): pure reading of conditions and routing. |
| economy.ts | 171 | ShopState, goldCap, sanitizeGold, goldFor, dropGold, sellPrice +12 | – |
| entity.ts | 164 | EntityId, EntityKind, Team, StatusState, MoveState, DodgeState +9 | – |
| events.ts | 66 | SimEvent | Things that happened during a tick. |
| golemStats.ts | 38 | applyGolemStats, skillCooldownTicks | Golem stats -> entity fields (spawn and every level-up use this, so limbs and level bonus are always summed t… |
| hints.ts | 97 | MaterialSource, materialSources, nodeSources, missingFor, sourceLine, missingLines +2 | Quest hints (5h): where each material comes from, generated from the data only (loot.json drop tables x camps… |
| interact.ts | 107 | PlacedInteractable, placeInteractables, npcPrompt, npcInteractables, PLACED, nearestInteractable +9 | Interactions and village safe zones (5d). |
| inventory.ts | 95 | Materials, slotsUsed, hasFreeSlot, canTakeMaterial, addToInventory, equipFromInventory +5 | Golem inventory (step 6, vertical slice): a list of limb definition ids, newest last. |
| math.ts | 30 | Vec2, vec2, dist, clamp, angleDelta, quantize | – |
| nodes.ts | 256 | NodeTypeDef, NodePlacementDef, NodesData, NODES_DATA, NodeDef, NodeState +17 | Gathering nodes (R5, Aşama 14; parameters src/data/nodes.json). |
| quests.ts | 352 | QuestEntry, QuestLog, QuestStatus, newQuestLog, objectiveProgress, objectiveDone +16 | Quests (5e). |
| rng.ts | 16 | Rng | Small seeded PRNG (mulberry32). |
| syntheticCamps.ts | 26 | syntheticCamps | Stress camps (?camps=N, Aşama 11): N extra camps of ~10 enemies spread around a point (golden-angle spiral be… |

## src/sim/systems/

| dosya | satır | dışa aktarım | açıklama |
|---|---|---|---|
| ai.ts | 220 | aiSystem, keepOut | Simple data-driven monster brains: chase the nearest player, keep distance if ranged, start a windup when in… |
| camps.ts | 160 | campSystem, streamCamps, enterRadius, exitRadius, golemDistance, chooseActive | Camps: world streaming (R1, Aşama 11) + slot refills. |
| collision.ts | 199 | STATIC_SHRINK, staticRadius, collisionSystem | Keeps bodies out of static colliders (trees, rocks, houses, fences...), out of water that is deeper than wadi… |
| combat.ts | 237 | applyAttackCommand, skillUnlocked, rankOf, skillDamage, applySkillCommand, dealDamage +2 | Player auto-targets the nearest enemy within this distance. |
| loot.ts | 127 | Pickup, rollDrop, spawnPickup, addGold, pickupSystem | A stack of material lying on the ground until a golem walks over it. |
| movement.ts | 99 | movementSystem, separationSystem, moveSpeedOf | – |
| status.ts | 184 | secTicks, Zone, isAirborne, isDown, isBlind, isDisabled +7 | Statuses + skill zones (Aşama 13, R7; parameters src/data/status.json). |
| xp.ts | 41 | grantKillXp, addXp | XP and levels (step 3c). |

## src/sim/

| dosya | satır | dışa aktarım | açıklama |
|---|---|---|---|
| village.ts | 492 | VillageSim, VillageSave, isProgress, raidCampId, raidCampDef, raiderTotal +33 | Village state machine (R2/R3, Aşama 15; parameters in villages.json):  invaded --(every raider dead)--> clear… |

## src/ui/

| dosya | satır | dışa aktarım | açıklama |
|---|---|---|---|
| ActionButtons.ts | 98 | ActionId, ButtonState, ActionButtons | – |
| Bubbles.ts | 41 | Bubbles | Speech bubble layer (R2/R3, Aşama 15): a fixed pool of DOM nodes (zero draw calls), moved with transforms; te… |
| CraftPanel.ts | 119 | materialChips, whereMade, CraftPanel | Carried materials as chips (color, name, amount / stack). |
| Hud.ts | 254 | Hud | In-run HUD: stylized HP bar, banners, stats. |
| Joystick.ts | 103 | Joystick | Fixed virtual joystick (placed by UiLayout). |
| LayoutEditor.ts | 115 | LayoutEditor | Edit mode: drag any control, set its size / opacity, reset, done. |
| LootLog.ts | 23 | LootLog | 5h diagnosis overlay (?debugloot=1): the last lines of the loot trail — every kill, every loot table roll, ev… |
| MapView.ts | 322 | MapState, MapView | What the map shows (read from the paused sim by the game, never written). |
| Menus.ts | 824 | Screen, SlotApi, MenuCallbacks, DEV_CRAFT, Menus | ?debug shows the stress test button (Aşama 19). |
| UiLayout.ts | 214 | UiId, UI_IDS, UI_NAMES, UiItem, SCALE_MIN, SCALE_MAX +3 | – |
| VillageWindows.ts | 181 | TradeRow, TradeView, MasterSkillView, MasterView, VillageWindowCallbacks, goldText +3 | Village windows (Aşama 16): Ticaret (trader, R4), Yetenek Geliştir (master, R13) and the opening story (R11). |
| icons.ts | 100 | ICONS, IconId, SLOT_ICONS, MATERIAL_GLYPHS | Inline SVG icons (no image files, crisp at any DPI, recolor via CSS). |
| inventoryView.ts | 80 | InvItem, InvDetail, limbItems, gridItems, materialItems, itemDetail | Inventory window data (Aşama 18, R21 layout), pure (no DOM): grid items per category (Uzuvlar / Malzemeler),… |
| limbCard.ts | 35 | SLOT_NAMES, SLOT_SHORT, RARITY_NAMES, STAT_LABELS, limbCard | Shared limb display (golem screen, craft screen): names, stat labels, the limb card. |
| phosphorIcons.ts | 9 | PHOSPHOR | GENERATED by tools/dev/icons.mjs from src/assets/icons/phosphor/*.svg (Phosphor Icons, MIT, docs/LICENSE-phos… |
| tabBar.ts | 56 | TabId, tabIcon, TABS, Rect, TAB_MIN, TAB_WIDTH_SHARE +3 | HUD tab bar (R21, Aşama 18): five icon buttons (Harita, Çanta, Görevler, Codex, Yetenekler) at the bottom, be… |

## src/world/

| dosya | satır | dışa aktarım | açıklama |
|---|---|---|---|
| colliders.ts | 57 | ModelCollider, ColliderDefs, StaticColliders, bakeColliders, RAIL_TRIM, bridgeRailBoxes | Pure static-collision baking (build time): decor instances + per-model shapes (src/data/colliders.json) -> wo… |
| layout.ts | 507 | ZoneName, zonesFor, DecorDef, PlacementDef, DecorKeep, keepIndex +19 | Pure (no three.js / DOM) world layout generation. |
| noise.ts | 31 | hash2, noise2, smoothstep | Deterministic integer-hash value noise. |
| terrain.ts | 379 | PondDef, GateKind, RoadDef, RiverDef, TerrainDef, pondRadius +5 | Pure terrain model (no three.js / DOM). |
| terrainMesh.ts | 114 | TerrainArrays, terrainIndex, buildTerrainChunk | Pure terrain chunk mesh builder (typed arrays only). |

## tools/assets/

| dosya | satır | dışa aktarım | açıklama |
|---|---|---|---|
| build.mjs | 213 | – | Asset pipeline: fetches CC0 packs (KayKit) from GitHub, keeps only what the game uses, merges models into a f… |
| enemy-lod.mjs | 25 | – | Low-poly enemy variants for Low quality (stress test: 32 enemies x ~6k tris was the GPU load). |
| kenney.mjs | 203 | fetchZip, bakeVertexColors, ensureBuffer | Kenney (zip) packs -> one decor GLB per pack. |
| palette.mjs | 75 | pastel, srgbToLinear, linearToSrgb | Shared pastel palette transform for imported decor. |

## tools/bench/

| dosya | satır | dışa aktarım | açıklama |
|---|---|---|---|
| tab.mjs | 267 | – | – |

## tools/bot/

| dosya | satır | dışa aktarım | açıklama |
|---|---|---|---|
| bot.ts | 787 | BotProfile, ProfileName, PROFILES, checkProfile, makeBotWorld, StuckEvent +7 | Headless gameplay bot (5f, balance baseline). |
| quick.ts | 16 | – | Policy bot check (2 seeds × ideal profile, CLAUDE.md): one line per seed, writes nothing. |
| run-q10.ts | 88 | – | Progress after the starting chain (5g): the play bot finishes the chain, then farms camps and crafts upgrades… |
| run.ts | 124 | – | Balance baseline (5f, profiles 5g): run the play bot on several seeds with the ideal and the human profile an… |

## tools/dev/

| dosya | satır | dışa aktarım | açıklama |
|---|---|---|---|
| check.mjs | 24 | – | npm run check: build + full test set; one line on success ("OK build, 465 test"), else only the first 20 line… |
| codemap.mjs | 86 | – | npm run codemap: writes docs/CODEMAP.md (src/ + tools/: file, lines, main exports, one-line description from… |
| combat-golden.ts | 235 | – | Combat golden data for the Godot port (Aşama 23): fixed-seed TS sim scenarios, recorded step by step, so the… |
| golden.ts | 78 | botGolden, skillGolden, economyGolden, enemyGolden, GOLDEN_FILES | Golden data for the Godot port equality check (Aşama 18): seeded, deterministic tables written to docs/golden… |
| icons.mjs | 9 | – | Aşama 20: bundles src/assets/icons/phosphor/*.svg into src/ui/phosphorIcons.ts (plain strings: works in vite,… |
| logrun.mjs | 16 | – | node tools/dev/logrun.mjs <name> -- <cmd> [args...] Runs a long command (bench), full output to logs/<name>.l… |
| pathcheck.ts | 13 | – | Path check helper (Aşama 16): does a walk (village-relative points "x,z;x,z;...") cross statics (ruined or re… |
| test.mjs | 59 | TESTS, runTests | Headless test runner: full output to logs/test.log, one summary line on screen ("OK 465 test" or the first 20… |
| uitest.mjs | 306 | – | Real-browser UI check (Aşama 19): headless Chromium (playwright-core) against the dev server. |
| world-golden.ts | 150 | – | World golden data for the Godot port (Aşama 22): the TS world generation, summarised, so the Godot headless t… |

## tools/world/

| dosya | satır | dışa aktarım | açıklama |
|---|---|---|---|
| bake.ts | 59 | – | Build-time world bake: theme placement rules -> per-chunk instance lists. |
| bounds.ts | 26 | – | Prints the footprint (unit scale) of every k_* decor model: helps authoring src/data/colliders.json. |
| clearings.ts | 11 | Clearing, bakeClearings | Decor-free circles for the world bake (shared with tools/world/treediag.ts): enemy camps (spread + clearing,… |
| map.ts | 66 | – | Debug top-down map of the terrain (and optionally the baked layout): npx tsx tools/world/map.ts out.png [ppu]… |
| treediag.ts | 98 | – | R6 diagnosis (Aşama 14): do trees hide creatures? Numbers only. |

# Godot (godot/, GDScript, statik tip)

Autoload: Data, Loc, Save, Sim (project.godot). sim/ saf mantık (RefCounted, Node yok), render/ görünüm, ui/ dokunmatik, tests/ GUT.

## godot/autoload/

| dosya | satır | sınıf / fonksiyonlar | açıklama |
|---|---|---|---|
| data.gd | 10 | json | Data autoload: read-only game content from res://data/*.json (copied from src/data by tools/sync-data). |
| loc.gd | 18 | set_lang, lang | Loc autoload: language (R23). |
| save.gd | 200 | manual_slots, slots, slot_path, has_any, play_sec, reset_progress +10 | Save autoload (Aşama 24): 1 automatic slot ("auto": entering the village border, at most once per saves.json… |
| settings.gd | 51 | load_file, save_file, apply | Settings autoload (Aşama 24): UI size, quality, camera shake, language, FPS display. |
| sim.gd | 262 | has_world, busy, readable, settle, start_new, command_now +11 | Sim autoload: owns the world (WorldGen + SimWorld) and the fixed 30 Hz clock. |

## godot/bench/

| dosya | satır | sınıf / fonksiyonlar | açıklama |
|---|---|---|---|
| bench.gd | 287 | – | In-game bench (Aşama 22; fight mode Aşama 23): real world + golem + N AI enemies (default 32, --enemies N). |
| walkthrough.gd | 433 | route | Walkthrough bench (Aşama 23.8; real gameplay, not the synthetic fight ring): from the NEW-GAME start (normal… |

## godot/debug/

| dosya | satır | sınıf / fonksiyonlar | açıklama |
|---|---|---|---|
| map_audit.gd | 122 | MapAudit, region, layer_at, run, markdown | World look consistency audit (Aşama 23.8, debug output + tests/test_map_audit.gd): which ground layers and wh… |
| map_audit_run.gd | 24 | – | tools/map-audit: builds the starting map, applies the world theme, prints the MapAudit table (MAP_AUDIT lines… |
| model_sheet.gd | 290 | ModelSheet | Model sheet (Aşama 23.6, debug; Aşama 23.8: one model per family, no variant rows): columns = angles (ön, yan… |
| shot_probe.gd | 135 | road_point | Screenshot setup (Aşama 23.5 art test; debug builds, `--shot bridge/village/camp` in user://bench_request): p… |
| smoke_probe.gd | 264 | buttons, sig | Device smoke probe (debug builds, `--smoke` in user://bench_request): every 0.5 s prints one `GOLEM_SMOKE {js… |
| thread_stress.gd | 175 | – | Sim thread stress test (Aşama 23.7, tools/sim-thread-stress): the same seed and the same bot inputs, run once… |

## godot/

| dosya | satır | sınıf / fonksiyonlar | açıklama |
|---|---|---|---|
| main.gd | 503 | launch_args | Main scene: builds the world (Sim), the views, HUD and touch controls. |

## godot/render/

| dosya | satır | sınıf / fonksiyonlar | açıklama |
|---|---|---|---|
| art_assets.gd | 103 | ArtAssets, family_of, path, kind_for, node_kind, is_asset +3 | Decor kind -> generated model (Aşama 23.6; render only, colliders and layout unchanged). |
| art_director.gd | 240 | ArtDirector, ensure_materials, register, setup, lighting, overlay +5 | Art theme (Aşama 23.5, render only): owns the shared materials (terrain, models, water, golem, enemies), the… |
| bubbles.gd | 121 | Bubbles, line_index, sync | Speech bubbles (Aşama 25, data/bubbles.json; English lines bubble.<kind>.<i>). |
| combat_feel.gd | 141 | CombatFeel, setup, on_events, kick, step, hitstop_active +3 | Combat feel (Aşama 23.9; render / animation only — reads sim events, never writes the sim, tick timing unchan… |
| combat_fx.gd | 171 | CombatFxView, setup, on_events, sync | Simple combat effects + ground loot (lootMode ground only) (render only; reads sim events and SimWorld state,… |
| day_night.gd | 256 | DayNight, start_hour, setup, sample, light_angles, apply_now +1 | Day-night cycle (Aşama 23.8; render only, no gameplay effect): time of day drives the one DirectionalLight (s… |
| decor_meshes.gd | 156 | DecorMeshes, kind_of, tint_of, mesh | Model id (Kenney names kept as asset ids in the data) -> render "kind" -> procedural flat-color mesh. |
| enemy_view.gd | 311 | EnemyView, create, default_kind, set_camera, prewarm_looks, on_events +1 | Enemy render interface (Aşama 23; swap point for Aşama 23.5 skeletal / VAT animation). |
| fx_timer.gd | 30 | FxTimer, trigger, update, active | Render-side effect countdown (hit flash, pulses). |
| golem_view.gd | 159 | GolemView, on_events, sync, pose | Golem: part model (stone body, head, arms, legs), one MeshInstance per part; parts are rock chunks from asset… |
| iso_camera.gd | 39 | IsoCamera, follow | Orthographic isometric camera locked onto a target (port of src/render/IsoCamera.ts): yaw 45°, pitch atan(1/√… |
| mesh_kit.gd | 100 | MeshKit, box, cyl, ball, roof, is_empty +6 | Builds one ArrayMesh (single surface, vertex colors) from transformed primitives: one draw call per mesh. |
| prewarm.gd | 65 | Prewarm, active, focus, step | Loading screen + shader / pipeline pre-warm (Aşama 23.8; walkthrough root cause: the first frames and the fir… |
| scene_lights.gd | 254 | SceneLights, setup, refresh, on_events, sync | Fire light (Aşama 23.7; Aşama 23.8: only camp fires and burning village fires, no decorative torches / window… |
| skeleton_kit.gd | 382 | SkeletonKit, config, template, look_path, template_look, looks +17 | Animated skeleton template per enemy type (Aşama 23.5/23.6; render only). |
| skinned_enemy_view.gd | 85 | SkinnedEnemyView | Enemies as skinned meshes (Aşama 23.5): per enemy a pooled copy of the SkeletonKit template (Skeleton3D + one… |
| travel_marker.gd | 46 | TravelMarker, sync | Destination marker of the map "Go" walk (Aşama 25): a small glowing ring + post at the route's end while the… |
| vat_enemy_view.gd | 102 | VatEnemyView, prewarm_looks | Enemies as baked-animation MultiMeshes (Aşama 23.5): one MultiMeshInstance3D per look ("enemies_<type>_v<N>",… |
| vfx.gd | 304 | VfxView, setup, set_ambient, set_sources, emit, alive +5 | Effect particles (Aşama 23.7; render only, reads sim events / world state, never writes them). |
| village_view.gd | 222 | VillageView, setup, along, sync | Villagers and the named NPCs (Aşama 25; render only, reads the sim). |
| villager_view.gd | 83 | VillagerView, meshes, pose | Villager rig (Aşama 23.6; render only): parts from assets/gen/models/villager_<variant>.scn (tools/art/make_m… |
| world_view.gd | 507 | WorldView, setup, set_village_stages, rebuild_art, update_focus, inst_transform +5 | Renders the static world from WorldGen (read only): streamed terrain chunks (built on a worker thread, upload… |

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
| nodes_place.gd | 101 | NodePlacement, r2, site_problem, place | Gathering node placement, port of placeNodes() in src/sim/nodes.ts (seeded, groups + extra, ids n0..). |
| pathfind.gd | 259 | Pathfind, find | Deterministic A* over the walkable world (Aşama 25, map "Go"). |
| progress_sys.gd | 173 | ProgressSys, grant_kill_xp, add_xp, node_type, gather_ticks, regrow_ticks +7 | XP / levels (src/sim/systems/xp.ts), gathering nodes (src/sim/nodes.ts: gather + regrow, yields from w.node_r… |
| quest_sys.gd | 306 | QuestSys, log_of, has_flag, add_flag, progress, objective_done +10 | Quests (port of src/sim/quests.ts, quests.json). |
| rng.gd | 29 | Rng, next_u32, next, range_f | Seeded PRNG (mulberry32), bit-exact with src/sim/rng.ts. |
| save_model.gd | 64 | SaveModel, golem_to_dict, apply_golem | Golem progress as plain JSON data (Aşama 23.7: the part of the Aşama 25 save that exists today): level, XP, H… |
| sim_data.gd | 167 | SimData, from_loader, balanced_enemies, sec_ticks, xp_to_next, xp_for_kill +5 | Read-only game tables for the sim (src/sim/data.ts): enemies with levels.json enemyBalance, skills, status, l… |
| sim_entity.gd | 167 | SimEntity, is_airborne, is_down, is_blind, is_disabled | One simulated body (src/sim/entity.ts): golem, enemy or projectile. |
| sim_math.gd | 41 | SimMath, quantize, angle_delta, hyp, hypot | src/sim/math.ts helpers (float64; never Vector2/Vector3 in the sim: those are float32). |
| sim_world.gd | 1070 | SimWorld, set_data, seconds_to_ticks, setup, alloc_id, apply_golem_stats +28 | Authoritative game state (port of src/sim/World.ts). |
| static_grid.gd | 184 | StaticGrid, count, hits, contact, push | Static collision for the simulation, port of src/sim/collision.ts StaticGrid (uniform grid over circles/boxes… |
| status_sys.gd | 181 | StatusSys, set_airborne, launch, knock_down, blind, blind_heading +2 | Statuses + skill zones (port of src/sim/systems/status.ts; parameters data/status.json). |
| terrain.gd | 442 | Terrain, pond_radius, pond_level, river_level, sample, height_at +7 | Pure terrain model, port of src/world/terrain.ts (same numbers: polylines in float32 like the TS Float32Array… |
| travel_sys.gd | 111 | TravelSys, active, start, cancel, enemy_alert, system | Walk to a map point (Aşama 25): the Travel command asks Pathfind for a route (deterministic, in the sim) and… |
| value_noise.gd | 37 | ValueNoise, hash2, hash2f, noise2, smoothstep_js | Deterministic integer-hash value noise, bit-exact with src/world/noise.ts. |
| village_sys.gd | 519 | VillageSys, idx, at_least, def_of, raid_id, raid_camp_def +30 | Village state machine (port of src/sim/village.ts, R2/R3; values in villages.json / npcs.json):   invaded --(… |
| world_gen.gd | 138 | WorldGen, build, nearest_dry64 | The starting map built from data (port of tools/world/bake.ts for "meadow" + the sim's static setup): terrain… |

## godot/tests/

| dosya | satır | sınıf / fonksiyonlar | açıklama |
|---|---|---|---|
| golden_io.gd | 14 | GoldenIO, repo_path, json | Reads repo files outside res:// (docs/golden, src/data) for headless tests (editor/CLI only, not in exports). |
| sim_fixture.gd | 45 | SimFixture, data, gen, world, bare_world, golem +1 | Shared test setup: SimData from res://data (cached), the starting-map WorldGen (cached), worlds and golems. |
| test_activation.gd | 130 | before_all, test_radii_from_data, test_enter_and_exit_with_hysteresis, test_max_active_cap, test_dormant_timer_runs, test_water_is_not_walkable | Camp activation (R1, activation.json): enter at viewDistance + margin (36 u), exit beyond + hysteresis (44 u)… |
| test_bag_model.gd | 98 | before_each, test_rows_limbs_first_by_rarity_then_materials, test_equip_swaps_and_unequip_needs_a_place, test_commands_go_through_the_sim, test_detail_rules, test_sources | Aşama 24 Bag rules: text list (limbs first by rarity in rarity colour, then materials), info strip (limb stat… |
| test_combat_feel.gd | 40 | before_each, test_hitstop_and_shake, test_enemy_reactions | Combat feel (Aşama 23.9; render only): the golem's hit pauses animation clocks (hit-stop), shake decays and c… |
| test_combat_golden.gd | 326 | before_all, after_all, test_golden_present, test_duels, test_skills, test_chances +3 | Combat golden (docs/golden/combat.json from tools/dev/combat-golden.ts): the same fixed-seed scenarios run in… |
| test_combat_rules.gd | 422 | test_damage_formula_matches_ts, test_kill_gives_xp_and_level_curve, test_ai_notice_chase_attack_leash_return, test_ai_think_rate_flag, test_skill_unlocks_cooldowns_and_ranks, test_slam_airborne_then_down_then_up +9 | Aşama 23 rules: damage formula, AI states + leash, skills / statuses / cooldowns / unlocks, XP curve, loot an… |
| test_data_sync.gd | 26 | test_data_in_sync, test_every_table_parses | godot/data/*.json must equal src/data/*.json (TS data is the single source until Aşama 26; tools/sync-data). |
| test_day_night.gd | 33 | test_cycle_length_and_start, test_curves_interpolate_and_wrap, test_readability_floor | Day-night cycle (Aşama 23.8, render only): 24 min day (10 day / 2 dusk / 10 night / 2 dawn), starts at dusk,… |
| test_econ_quests.gd | 243 | test_economy_matches_ts_golden, test_trade_rules_and_restock, test_sell_respects_gold_cap, test_rank_up_costs_gold_and_level, test_q1_chain_and_repair_start, test_reward_that_does_not_fit_waits_in_pending_queue +5 | Aşama 25 items 3-4: economy against the TS golden (docs/golden/economy.json), trade / rank / craft rules, que… |
| test_enemy_view.gd | 95 | test_corpse_cap_and_counts, test_animated_views_same_contract, test_vat_bake_rest_frames, test_looks_mixed_per_type | EnemyView (render interface): reads the sim only; at most render.json corpse.maxDrawn corpses drawn, newest f… |
| test_fixed_step.gd | 46 | test_accumulates_to_ticks, test_alpha_range, test_hitch_is_capped, test_fx_timer_resets_when_paused, test_sim_world_tick_counts | Fixed 30 Hz clock: accumulator, max steps (no spiral of death), interpolation alpha; FxTimer pause reset. |
| test_hold_repeat.gd | 38 | test_held_actions_after_delay, test_ready_reads_cooldowns | Hold to use (Aşama 23.8): a tap fires once, a held button repeats after HOLD_DELAY whenever its cooldown ends… |
| test_loc.gd | 123 | test_every_key_translated, test_missing_turkish_falls_back_to_english, test_default_english_and_switch, test_approved_names, test_no_hardcoded_text_in_ui, test_window_keys_complete | Language (R23): English default, every key has en + tr; approved English names (PORT_SPEC §7). |
| test_loot_direct.gd | 154 | test_default_mode_is_direct, test_kill_adds_to_inventory_nothing_on_ground, test_same_drop_events_as_ground_mode, test_full_inventory_queues_then_transfers, test_pending_cap_and_limbs, test_gather_overflow_goes_to_pending_in_direct_mode +1 | Aşama 23.7 loot change (data/port/sim.json lootMode "direct"): kill drops go straight into the killer's inven… |
| test_map_audit.gd | 45 | before_all, test_single_theme_and_ground_set, test_every_decor_kind_mapped, test_no_variant_files | One world look (Aşama 23.8): every decor kind and gathering node maps to a generated model of an allowed fami… |
| test_npc_windows.gd | 112 | before_each, after_each, test_direct_npcs_open_their_window, test_elder_dialogue_offers_and_accepts_q1, test_trade_window_sells_through_the_sim, test_forge_crafts_when_affordable +1 | Aşama 25 windows: dialogue / forge / trade / training build and act through sim commands; the dialogue walks… |
| test_pathfind.gd | 151 | test_route_crosses_the_brook_only_on_the_bridge, test_route_goes_around_houses_and_trees, test_route_is_deterministic, test_unreachable_goal_goes_to_nearest_reachable_point, test_travel_walks_the_golem_to_the_goal, test_input_cancels_travel +1 | Aşama 25 item 5: A* route over the real map (rivers only at the bridge, around trees / houses, deterministic,… |
| test_rng.gd | 47 | test_golden_present, test_sequences_bit_exact, test_next_is_unit_interval, test_hash_and_noise, test_imul_matches_js | mulberry32 + integer hash noise must be bit-exact with TS (docs/golden/rng.json, tools/dev/world-golden.ts). |
| test_save_slots.gd | 124 | before_each, after_each, test_slots, test_save_load_delete_roundtrip, test_continue_is_newest, test_schema1_file_loads +2 | Aşama 24 save slots: 1 automatic + 5 manual; save / load / delete, slot summary, Continue = newest slot, auto… |
| test_touch_controls.gd | 108 | before_each, after_each, test_fills_viewport_and_rects_on_screen, test_multitouch_stick_and_dodge, test_joystick_attack_and_skill_together, test_hud_caption_inset_only_in_window_mode | Touch controls (Stage 22.1 bug: under a CanvasLayer the anchors never resolved, size stayed 0, so the joystic… |
| test_ui_layout.gd | 94 | test_bar_between_joystick_and_buttons, test_bag_columns_do_not_overlap, test_text_contrast | Aşama 24 layout: the bottom tab bar sits between the joystick and the right-hand buttons without overlapping… |
| test_ui_windows.gd | 91 | before_each, after_each, test_open_pauses_and_hides, test_every_window_builds, test_back_button, test_tab_hit_test +1 | Aşama 24 windows: opening one pauses the sim, hides the HUD and the controls and stops the 3D world; closing… |
| test_village.gd | 162 | test_raiders_spawn_and_zone_off, test_cleared_when_every_raider_dies_then_repair_stages, test_npcs_unlock_by_state_and_stage, test_workshop_closed_while_invaded, test_zone_blocks_enemy_damage_and_combat_after_cleared, test_respawn_rule_follows_state +2 | Aşama 25 item 1: village state machine, raiders, zones, NPC unlocks, spawn rule, save round trip. |
| test_world_golden.gd | 190 | test_world_golden | World generation equals the TS one (docs/golden/world.json from tools/dev/world-golden.ts), tolerance 1e-4. |

## godot/ui/

| dosya | satır | sınıf / fonksiyonlar | açıklama |
|---|---|---|---|
| bag_model.gd | 93 | BagModel, rows, limb_stats, equip_diff, sources, fmt | Bag list / detail rules (Aşama 24, TS-approved): a text list without pictures, "Name ... |
| damage_numbers.gd | 96 | DamageNumbers, setup, on_events, sync | Floating damage / heal / XP numbers: a fixed pool of Labels (no allocation in play), projected from the world… |
| game_ui.gd | 408 | GameUi, bar_rects, label_height, pause_rect, bar, pause_button +12 | Windows (Aşama 24, TS-approved UI): bottom tab bar between the joystick and the skill buttons (Map, Bag, Ques… |
| golem_preview.gd | 84 | GolemPreview | Golem on its own small 3D stage (Aşama 24: Bag preview, main menu background): own World3D, one key light + a… |
| hold_repeat.gd | 19 | HoldRepeat, attack_ready, dodge_ready, skill_ready | Hold to use (Aşama 23.8): when a held button may fire again (pure reads of the player entity; the sim still v… |
| hud.gd | 142 | Hud, set_state, top_inset, is_windowed, hp_rect, xp_rect +1 | Top-left HUD: level badge, HP bar with the XP bar directly under it (same size, orange fill, white text), inv… |
| loot_toast.gd | 112 | LootToast, place, on_events, tick | Loot notification (Aşama 23.7, lootMode direct): small, short-lived text lines, no icon: "+2 Bone"; a limb sh… |
| main_menu.gd | 68 | MainMenu | Main menu (Aşama 24): the golem on a dark stage in the background (drag to turn), Continue (newest slot), New… |
| notice.gd | 99 | Notice, place, push, tick, set_quests | Village / quest announcements (Aşama 25): one centered line at a time (queued, 3 s each), plus the small ques… |
| stick_math.gd | 28 | StickMath, to_world | Stick (screen space, y up) -> world MoveDir for the isometric camera (port of TouchInput.update): same on-scr… |
| touch_controls.gd | 279 | TouchControls, release_all, held_actions, hold_button, set_state, joystick_rect +4 | Touch-only controls (rule 5): fixed virtual joystick (bottom left); bottom right: attack (big), dodge beside… |
| ui_kit.gd | 97 | UiKit, button, row, scroll, panel, confirm | Small builders for the windows (Aşama 24): buttons at touch size, rows, a modal confirm box, a scroll list. |
| ui_theme.gd | 130 | UiTheme, k_for, dp_px, k_of, touch_of, font +5 | Window visual language (Aşama 24, TS-approved UI): dark minimal opaque panels, small readable type (body 13,… |
| win_bag.gd | 240 | BagWindow, build, detail | Bag (Aşama 24, TS-approved): left a large golem preview (drag to turn) with the 6 limb slots and a narrow sta… |
| win_codex.gd | 61 | CodexWindow, build | Codex (Aşama 24): enemies met (kills, what they drop) and loot found (count, where it comes from). |
| win_craft.gd | 73 | CraftWindow, build | Forge (Aşama 25): every recipe (recipes.json) as a list row, name left and cost right, rarity colour; the rec… |
| win_dialog.gd | 84 | DialogWindow, build | Dialogue (Aşama 25): full screen opaque, speaker, text, choices as touch-size buttons (dialogs.json, texts fr… |
| win_lists.gd | 21 | WinLists, card, column | Shared layout for the text windows (Quests, Codex, Skills): a scrolling column of cards. |
| win_map.gd | 279 | MapWindow, build, to_map, to_world, terrain_texture, camp_loot +2 | Map (Aşama 24, TS-approved): drawn from world data (terrain heights, river / pond, roads; render-side image m… |
| win_master.gd | 78 | MasterWindow, build | Training (Aşama 25): the four skills as rows (name left; next rank, cost right). |
| win_pause.gd | 26 | PauseWindow, build | Pause (Aşama 24): Resume, Save, Load, Settings, Main Menu (confirm: progress since the last save is lost). |
| win_quests.gd | 86 | QuestsWindow, build, rewards | Quests (Aşama 25): active (objectives with progress, ready ones say who takes the hand-in), available (the gi… |
| win_saves.gd | 81 | SavesWindow, build, describe | Save / Load (Aşama 24): the automatic slot + 5 manual slots with a summary (level, play time, date, village s… |
| win_settings.gd | 84 | SettingsWindow, build | Settings (Aşama 24): UI size 80–120 %, quality Low / Medium / High (a change in game reloads the world throug… |
| win_skills.gd | 33 | SkillsWindow, build | Skills (Aşama 24): the four skills with rank, unlock level, cooldown at the current rank and a short text. |
| win_trade.gd | 102 | TradeWindow, build | Trade (Aşama 25): Buy / Sell toggle, one row per trade material (name left; price, stock or carried right), a… |
