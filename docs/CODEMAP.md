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
| codemap.mjs | 64 | – | npm run codemap: writes docs/CODEMAP.md (src/ + tools/: file, lines, main exports, one-line description from… |
| golden.ts | 78 | botGolden, skillGolden, economyGolden, enemyGolden, GOLDEN_FILES | Golden data for the Godot port equality check (Aşama 18): seeded, deterministic tables written to docs/golden… |
| icons.mjs | 9 | – | Aşama 20: bundles src/assets/icons/phosphor/*.svg into src/ui/phosphorIcons.ts (plain strings: works in vite,… |
| logrun.mjs | 16 | – | node tools/dev/logrun.mjs <name> -- <cmd> [args...] Runs a long command (bench), full output to logs/<name>.l… |
| pathcheck.ts | 13 | – | Path check helper (Aşama 16): does a walk (village-relative points "x,z;x,z;...") cross statics (ruined or re… |
| test.mjs | 59 | TESTS, runTests | Headless test runner: full output to logs/test.log, one summary line on screen ("OK 465 test" or the first 20… |
| uitest.mjs | 306 | – | Real-browser UI check (Aşama 19): headless Chromium (playwright-core) against the dev server. |

## tools/world/

| dosya | satır | dışa aktarım | açıklama |
|---|---|---|---|
| bake.ts | 59 | – | Build-time world bake: theme placement rules -> per-chunk instance lists. |
| bounds.ts | 26 | – | Prints the footprint (unit scale) of every k_* decor model: helps authoring src/data/colliders.json. |
| clearings.ts | 11 | Clearing, bakeClearings | Decor-free circles for the world bake (shared with tools/world/treediag.ts): enemy camps (spread + clearing,… |
| map.ts | 66 | – | Debug top-down map of the terrain (and optionally the baked layout): npx tsx tools/world/map.ts out.png [ppu]… |
| treediag.ts | 98 | – | R6 diagnosis (Aşama 14): do trees hide creatures? Numbers only. |
