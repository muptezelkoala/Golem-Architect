import { models } from '../assets/ModelLibrary';
import { LayoutEditor } from '../ui/LayoutEditor';
import { TouchInput } from '../input/TouchInput';
import { installLifecycle, isNative, minimizeApp } from '../platform/lifecycle';
import { onViewportChange, screenReport } from '../platform/viewport';
import { GameRenderer } from '../render/GameRenderer';
import { Showroom } from '../render/Showroom';
import { windUniforms } from '../render/wind';
import { applyUiScale, loadSettings, saveSettings, type Quality } from '../settings/Settings';
import type { Command } from '../sim/commands';
import { TICK_RATE } from '../sim/constants';
import { ACTIVATION, deathRespawnAt, DEFAULT_LOADOUT, LOOT, MATERIALS_BY_ID, MARKER, LIMBS, LIMBS_BY_ID, MATERIALS, SKILLS, SKILLS_BY_ID, SLOTS, TERRAIN, VILLAGES, VILLAGES_BY_ID, WORLD, xpToNext, DIALOGS_BY_ID, NPCS, NPCS_BY_ID, QUESTS_BY_ID, type Loadout, type NpcDef, type VillageDef } from '../sim/data';
import { makeSave, villageStates, type SaveData } from '../save/save';
import { AUTOSAVE_EVENTS, autosaveDue } from '../save/autosave';
import { AUTO, bootSave, deleteSlot, listSlots, writeSlot, type SlotEntry, type SlotId } from '../save/slots';
import { cloneQuestLog, newQuestLog, npcMarker, questList, questStatus as questStatusOf, questSummary, type NpcMarker, type QuestLog } from '../sim/quests';
import { resolveNode, visibleChoices } from '../sim/dialog';
import type { SimEvent } from '../sim/events';
import type { TabId } from '../ui/tabBar';
import { escortBegin, fireLevel, forceVillageState, respawnPoint, repairedItems, saveVillages, spawnVillages, stagesDone, startRepair, villageStateMap, type VillageSave } from '../sim/village';
import { firePoints, villagePeople, type Placed } from './villagers';
import { BubbleDirector, BUBBLES } from './bubbles';
import { Bubbles } from '../ui/Bubbles';
import villageLayoutJson from '../data/village.json';
import { nearestNode, NODES_DATA, nodeReady } from '../sim/nodes';
import { combatBlockedAt, nearestInteractable, npcBlockers, PLACED, runInteraction, safeZonesOf, villageAt, type PlacedInteractable } from '../sim/interact';
import { CAMPS } from '../sim/data';
import type { Entity, EntityId } from '../sim/entity';
import { cloneCodex, newCodex, type Codex } from '../sim/codex';
import { getMapEnemies } from './mapMarkers';
import { syntheticCamps } from '../sim/syntheticCamps';
import { decorFromLayout, type MapDecor } from './mapTerrain';
import { Simulation } from '../sim/Simulation';
import { World } from '../sim/World';
import { Hud } from '../ui/Hud';
import { LootLog } from '../ui/LootLog';
import { spawnPickup } from '../sim/systems/loot';
import { missingLines, questTargetCamp } from '../sim/hints';
import { Menus, type Screen } from '../ui/Menus';
import { RANK_WHY, TRADE_WHY, VillageWindows, type MasterView, type TradeView } from '../ui/VillageWindows';
import { buyPrice, nextRank, rankUpCheck, restockIn, sellPrice, shopOf, TRADE_MATERIALS } from '../sim/economy';
import { INTRO, NPC_ROLES, type NpcOpen } from '../sim/data';
import { GameLoop } from './GameLoop';
import { ChunkManager, loadLayout } from '../render/chunks/ChunkManager';
import { villageChunkKeys, villageMix, type WorldLayout } from '../world/layout';
import { deviceInfo, spikeMsFor, STRESS, StressDriver, StressMetrics } from './StressTest';
import { autoBenchFromUrl, BENCH, benchEnvironment, buildRun, buildSeries, downloadResult, postAutoResult, QUALITY_NAMES, resultTable, storeResult, type BenchmarkRun, type BenchmarkSeries, type BenchOptions } from './Benchmark';
import { PerfMonitor, type PerfWindow } from './PerfMonitor';
import { addMaterial, addToInventory, sanitizeInventory, sanitizeMaterials, type Materials } from '../sim/inventory';

const LOADOUT_KEY = 'golem.loadout.v1';
const SKILL_BUTTONS = ['skill1', 'skill2', 'skill3', 'skill4'] as const;
/** Inventory before the first save exists (afterwards it lives in the save). */
const INVENTORY_KEY = 'golem.inventory.v1';
const MATERIALS_KEY = 'golem.materials.v1';
/** 5h diagnosis: `?debugloot=1` logs every kill, loot roll, drop and pickup (on screen + console). Works in release builds too. */
const DEBUG_LOOT = new URLSearchParams(location.search).get('debugloot') === '1';
/** `?debugactive=1` (Aşama 11): FPS HUD on, with an "aktif kamp / aktif yaratık / uyuyan kamp" line. */
const DEBUG_ACTIVE = new URLSearchParams(location.search).get('debugactive') === '1';

function loadMaterials(): Materials {
  try {
    return sanitizeMaterials(JSON.parse(localStorage.getItem(MATERIALS_KEY) ?? '{}'));
  } catch {
    return {};
  }
}

function loadInventory(): string[] {
  try {
    return sanitizeInventory(JSON.parse(localStorage.getItem(INVENTORY_KEY) ?? '[]'));
  } catch {
    return [];
  }
}

function loadLoadout(): Loadout {
  const l = { ...DEFAULT_LOADOUT };
  try {
    const raw = localStorage.getItem(LOADOUT_KEY);
    if (raw) {
      const saved = JSON.parse(raw) as Partial<Loadout>;
      for (const s of SLOTS) if (saved[s] && LIMBS_BY_ID.get(saved[s]!)?.slot === s) l[s] = saved[s]!;
    }
  } catch {
    /* ignore */
  }
  return l;
}

type Mode = 'loading' | 'menu' | 'playing' | 'paused' | 'ended';

/**
 * Wires the layers together:
 *   TouchInput --(Command)--> Simulation --(World state + events)--> Renderer / HUD
 * Nothing but the Simulation mutates game state.
 */
export class Game {
  private readonly settings = loadSettings();
  /** Last save (3d): where "Oyna" continues from. */
  /** Boot choice (Aşama 19): a slot picked on the load screen / "new" (both reload the page), else the newest slot. */
  private readonly boot = (() => {
    try {
      return sessionStorage.getItem('golem.boot');
    } catch {
      return null;
    }
  })();
  private save: SaveData | null = bootSave(this.boot);
  /** Play time (s), saved in the slot summary; autosave clock; a save was requested by an event (written once per frame at most). */
  private playSec = this.save?.playSec ?? 0;
  private autoTicks = 0;
  private saveDirty = false;
  /** Last save cost (ms) and the worst of this session: measured in writeAuto, logged to the console. */
  lastSaveMs = 0;
  maxSaveMs = 0;
  saveCount = 0;
  private readonly loadout = this.save ? { ...this.save.golem.loadout } : loadLoadout();
  /** Unequipped limbs (step 6). Shared with the golem screen; the run's golem carries a copy. */
  private readonly inventory: string[] = devLoot(this.save ? [...this.save.golem.inventory] : loadInventory());
  /** Carried materials (craft inputs). Shared with the craft screen; the run's golem carries a copy. */
  private readonly materials: Materials = devMats(this.save ? { ...this.save.golem.materials } : loadMaterials());
  /** Skill ranks (R13, save v7; raised at the master NPC, Aşama 16). */
  private skillRanks: Record<string, number> = this.save ? { ...this.save.golem.skillRanks } : {};
  /** Gold (Aşama 16, save v10); the run's golem carries it (sim). */
  private gold = this.save?.golem.gold ?? 0;
  /** Opening story seen (save v10; no save yet = a new game: not seen). */
  private introSeen = this.save ? this.save.introSeen : false;
  /** Trade / master window (Aşama 16): the NPC it belongs to. */
  private windowNpc: string | null = null;
  private windows!: VillageWindows;
  private roleEl: HTMLElement | null = null;
  private roleShown = '';
  private readonly rolePt = { x: 0, y: 0 };
  /** Golem level and XP, carried into the next run; saved on entering the village. */
  private readonly progress = devProgress(this.save);
  /** Village the golem is in (autosave + notice on entry), null outside. */
  private inVillage: VillageDef | null = null;
  /** Village states kept between runs (Aşama 15: state machine, save v9); the run's world carries them (sim). */
  private villageSaves: Record<string, VillageSave> = villageParam(this.save?.world.villages ?? villageStates());
  /** `?village=repaired` / `repair` (dev / bench): clear + start the repair of the starting village a moment into the run. */
  private repairAt = -1;
  /** Repair stages the drawn village shows (the decor is rebuilt when the sim's count differs). */
  private villageShown = -1;
  /** Village people of this frame (render + bubbles), reused. */
  private people: Placed[] = [];
  private bubbles: Bubbles | null = null;
  private readonly bubblePt = { x: 0, y: 0 };
  private readonly bubbleItems: { text: string; sx: number; sy: number }[] = [];
  private bubbleClock = 0;
  /** Aşama 18: first-sight / ambient bubble director (flags in the save: story.bubbles). */
  private bubbleDir = new BubbleDirector(this.save?.story.bubbles ?? []);
  /** Aşama 18: open the elder's short escort dialog once the run is playing. */
  private escortTalkPending = false;
  /** Staged repair measurement (Aşama 15): per stage the colliders ms, chunks rebuilt and the longest frame until they are attached. */
  private repairTrace: { stage: number; at: number; collidersMs: number; layoutMs: number; chunks: number; maxFrameMs: number; frames: number; settle: number } | null = null;
  private repairReports: { stage: number; collidersMs: number; layoutMs: number; chunks: number; maxFrameMs: number; frames: number }[] = [];
  private lastFrameAt = 0;
  /** Quest log + dialog flags kept between runs (5e); the run's golem carries a copy. */
  private questLog: QuestLog = this.save?.progress ? cloneQuestLog(this.save.progress) : newQuestLog();
  /** Codex kept between runs (Aşama 10); the run's golem carries a copy (sim fills it). */
  private codex: Codex = this.save ? cloneCodex(this.save.codex) : newCodex();
  /** Open dialog (5e): NPC, its tree and the node shown. */
  private dialog: { npc: NpcDef; node: string } | null = null;
  /** HUD quest line needs recomputing (quest / material events). */
  private questDirty = true;
  /** Quest marker per NPC (5f), recomputed on quest / material changes. */
  private npcMarks = new Map<string, NpcMarker>();
  private readonly markPt = { x: 0, y: 0 };
  /** `?debugloot=1` overlay (5h). */
  private lootLog: LootLog | null = null;
  private lootNearAcc = 0;
  /** Map target of the active quest (Aşama 15: the village to clear, else the camp of the missing materials, hints.ts). */
  private mapTarget: { id: string; x: number; z: number } | null = null;
  private mapDecorCache: MapDecor | null = null;
  /** Ready gathering node in reach ("Topla"), -1 when none (R5). */
  private nearNode = -1;
  private readonly markIdx = [-1, -1, -1];
  private readonly markD = [0, 0, 0];
  private readonly nodePts = [{ x: 0, y: 0 }, { x: 0, y: 0 }, { x: 0, y: 0 }];
  /** Interactable in reach (prompt shown), null when none. */
  private nearInteract: PlacedInteractable | null = null;
  /** The loaded world layout before the village look is applied. */
  private baseLayout: WorldLayout | null = null;
  private sim: Simulation | null = null;
  private renderer!: GameRenderer;
  private input!: TouchInput;
  private hud!: Hud;
  private readonly menus: Menus;
  private loop!: GameLoop;
  private mode: Mode = 'loading';
  private playerId: EntityId | null = null;
  /** Ticks until the dead golem respawns (-1 = alive). */
  private respawnTimer = -1;
  /** Ticks since the golem died (-1 = alive and the fade is over): drives the black fade + text. */
  private deathTicks = -1;
  private runTicks = 0;
  /** CPU ms spent in this frame's simulation ticks / scene sync (reset every frame). */
  private tickSimMs = 0;
  private tickAnimMs = 0;
  private statAcc = 0;
  /** Performance overlay: rolling frame times (measurement only). */
  private readonly perf = new PerfMonitor();
  private readonly perfWin: PerfWindow = { avgFps: 0, low1Fps: 0, avgMs: 0, maxMs: 0, frames: 0 };
  /**
   * Benchmark series in progress: stress runs at a forced quality / dynamic-resolution
   * setting, repeated `opts.repeats` times; both settings are restored afterwards.
   */
  private bench: { quality: Quality; opts: BenchOptions; prevQuality: Quality; prevDynRes: boolean; prevFps30: boolean; startedAt: number; runs: BenchmarkRun[] } | null = null;
  /** Dev automatic benchmark (`?auto=1`, tools/bench/tab.mjs): the result goes to the dev server. */
  private autoBenchId: string | null = null;
  /** What the result screen's "Tekrar" repeats. */
  private lastRun: { kind: 'stress' } | { kind: 'bench'; quality: Quality; opts: BenchOptions } = { kind: 'stress' };
  private lastBench: BenchmarkSeries | null = null;
  private menuRaf = 0;
  /** Temporary stress test run (2a decision gate). */
  private stress: { driver: StressDriver; metrics: StressMetrics; uiAcc: number } | null = null;
  private menuLast = 0;
  private lastJoySide = this.settings.joystickSide;
  private editor: LayoutEditor | null = null;

  constructor(private readonly root: HTMLElement) {
    // FPS HUD (v6): the save's value wins over the local setting (older saves: off).
    if (this.save) this.settings.showStats = this.save.settings.showFps;
    applyUiScale(this.settings.uiScale);
    this.menus = new Menus(root, this.settings, this.loadout, this.inventory, this.materials, {
      onPlay: () => (this.introSeen ? this.startWorld() : this.showIntro(true)),
      onReplayIntro: () => this.showIntro(false),
      gold: () => this.runGolem()?.gold ?? this.gold,
      onResume: () => this.resume(),
      onMainMenu: () => this.toMainMenu(),
      onStress: () => this.startStress(),
      onBenchmark: (q, opts) => this.startBenchmark(q, opts),
      onRepeat: () => (this.lastRun.kind === 'bench' ? this.startBenchmark(this.lastRun.quality, this.lastRun.opts) : this.startStress()),
      onBenchDownload: () => this.lastBench && downloadResult(this.lastBench),
      onQuality: (q) => {
        this.renderer?.setQuality(q);
        if (this.sim) this.renderer.warmup(); // shadow on/off changes shader variants
        if (this.mode === 'paused') this.renderOnce();
      },
      onEditLayout: () => this.startLayoutEdit(),
      screenInfo: () => this.screenInfo(),
      onSettingsChanged: () => {
        saveSettings(this.settings);
        // The FPS HUD setting also travels with the save (v6).
        if (this.save && this.save.settings.showFps !== this.settings.showStats) {
          this.save = { ...this.save, settings: { ...this.save.settings, showFps: this.settings.showStats } };
          this.writeAuto(this.save);
        }
        if (this.input && this.settings.joystickSide !== this.lastJoySide) this.input.layout.mirrorX('joystick');
        this.lastJoySide = this.settings.joystickSide;
        this.input?.layout.apply();
        if (this.loop) this.loop.cap30 = this.settings.fps30;
        this.renderer?.setDynRes(this.settings.dynRes);
        if (this.hud) this.hud.stats.style.display = this.settings.showStats || DEBUG_ACTIVE ? '' : 'none';
        ChunkManager.logToConsole = this.settings.showStats || !!this.bench;
      },
      onEquip: (slot, id) => {
        this.renderer?.showroom?.setLimb(slot, id);
        this.persistGolem();
      },
      onCraft: () => this.persistGolem(),
      onStationCraft: (id) => {
        // Panel already spent the shared materials; the sim does the same on the next tick (checks the station).
        if (this.playerId !== null) this.dispatch({ type: 'Craft', entityId: this.playerId, limbId: id });
        this.persistGolem();
      },
      onStationClose: () => this.closeWindow(),
      onDialogChoice: (i) => (i < 0 ? this.closeDialog() : this.dialogChoice(i)),
      onDialogClose: () => this.closeDialog(),
      questData: () => {
        const p = this.playerId !== null && this.mode !== 'menu' ? this.sim?.world.get(this.playerId) : undefined;
        return p?.quests ? questList(p.quests, p.materials ?? {}) : questList(this.questLog, this.materials);
      },
      golemLevel: () => this.progress.level,
      skillRanks: () => this.skillRanks,
      // Pause menu windows (Aşama 10): read-only looks at the paused run (no sim writes).
      codexData: () => this.runGolem()?.codex ?? this.codex,
      mapState: () => {
        const p = this.runGolem();
        if (!p || !this.sim) return null;
        const npcs = this.sim.world.interactables.filter((i) => i.npc).map((i) => ({ id: i.npc!, x: i.wx, z: i.wz }));
        return { golem: { x: p.pos.x, z: p.pos.z, facing: p.facing }, target: this.mapTarget, enemies: getMapEnemies(this.sim.world), codex: p.codex, npcs };
      },
      mapDecor: () => (this.mapDecorCache ??= this.baseLayout ? decorFromLayout(this.baseLayout) : null),
      onScreen: (s) => this.onScreen(s),
      slotApi: this.slotApi(),
      hasSave: () => this.save !== null,
      glRenderer: () => this.renderer?.renderer ?? null,
    });
    this.windows = new VillageWindows(root.querySelector<HTMLElement>('#menus')!, {
      tradeData: () => this.tradeData(),
      onTrade: (m, n, buy) => this.windowCommand({ type: 'Trade', entityId: this.playerId ?? 0, npc: this.windowNpc ?? '', material: m, count: n, buy }, TRADE_WHY),
      masterData: () => this.masterData(),
      onRankUp: (skill) => this.windowCommand({ type: 'RankUp', entityId: this.playerId ?? 0, npc: this.windowNpc ?? '', skill }, RANK_WHY),
      onClose: () => this.closeWindow(),
      onIntroDone: () => this.introDone(),
    });
  }

  /** Opening story (R11): before the first run of a new game (`thenPlay`), or from Settings. */
  private introThenPlay = false;
  private introFrom: Screen = 'main';
  private showIntro(thenPlay: boolean): void {
    this.introThenPlay = thenPlay;
    this.introFrom = this.menus.current;
    this.windows.openIntro(INTRO.pages);
    this.menus.show('intro', true);
  }

  private introDone(): void {
    this.introSeen = true;
    if (this.save && !this.save.introSeen) {
      this.save = { ...this.save, introSeen: true };
      this.writeAuto(this.save);
    }
    if (this.introThenPlay) this.startWorld();
    else this.menus.show(this.introFrom, true);
  }

  /** A dialog choice with `open` (Aşama 16): the smith's workshop, the trader's or the master's window (the run stays paused). */
  private openWindow(kind: NpcOpen, npc: NpcDef): void {
    this.dialog = null;
    this.windowNpc = npc.id;
    const v = VILLAGES_BY_ID.get(npc.village)?.name ?? '';
    if (kind === 'craft') return this.menus.openStation(`${NPC_ROLES.smith?.label ?? 'Atölye'} · Üret`, `${npc.name} · ${v} · oyun duraklatıldı`);
    if (kind === 'trade') this.windows.openTrade();
    else this.windows.renderMaster();
    this.menus.show(kind);
  }

  private closeWindow(): void {
    this.windowNpc = null;
    this.saveNow();
    this.resume();
  }

  /** Trade / rank-up command now (the run is paused: no tick passes), mirrors the golem; returns a refusal text or ''. */
  private windowCommand(cmd: Command, why: Record<string, string>): string {
    const w = this.sim?.world;
    if (!w || this.playerId === null || !this.windowNpc) return '';
    const evs = w.applyNow(cmd);
    for (const ev of evs) this.onSimEvent(ev);
    const p = w.get(this.playerId);
    if (p) this.mirrorGolem(p);
    const r = evs.find((e) => e.type === 'trade' || e.type === 'rankUp');
    if (r?.type === 'trade') return '';
    if (r?.type === 'rankUp') return r.result === 'ok' ? `${SKILLS_BY_ID.get(r.skill)?.name ?? r.skill}: Rank ${r.rank}` : why[r.result] ?? r.result;
    // Refused trades leave no event: say why from the same rules.
    if (cmd.type === 'Trade' && p) return why[this.tradeWhy(p, cmd)] ?? '';
    return '';
  }

  private tradeWhy(p: Entity, c: Extract<Command, { type: 'Trade' }>): string {
    const have = p.materials?.[c.material] ?? 0, gold = p.gold ?? 0, w = this.sim!.world;
    if (c.buy) {
      if ((shopOf(w, c.npc).stock[c.material] ?? 0) < c.count) return 'stock';
      if (gold < buyPrice(c.material) * c.count) return 'gold';
      return 'full';
    }
    if (have < c.count) return 'materials';
    return 'goldCap';
  }

  private tradeData(): TradeView | null {
    const w = this.sim?.world, p = this.runGolem();
    if (!w || !p || !this.windowNpc) return null;
    const shop = shopOf(w, this.windowNpc);
    return {
      gold: p.gold ?? 0,
      restockSec: restockIn(w, this.windowNpc),
      rows: TRADE_MATERIALS().map((id) => {
        const m = MATERIALS_BY_ID.get(id)!;
        return { id, name: m.name, color: m.color, have: p.materials?.[id] ?? 0, stack: m.stack, stock: shop.stock[id] ?? 0, buy: buyPrice(id), sell: sellPrice(id) };
      }),
    };
  }

  private masterData(): MasterView | null {
    const p = this.runGolem();
    if (!p) return null;
    return {
      gold: p.gold ?? 0,
      level: p.level,
      skills: SKILLS.map((s) => {
        const nx = nextRank(p, s.id);
        const why = rankUpCheck(p, s.id);
        return {
          id: s.id,
          name: s.name,
          rank: p.skillRanks?.[s.id] ?? 1,
          max: s.ranks.length,
          unlocked: p.level >= s.unlockLevel,
          unlockLevel: s.unlockLevel,
          next: nx && { rank: nx.rank, level: nx.level, gold: nx.gold, mats: Object.entries(nx.materials).map(([id, n]) => ({ name: MATERIALS_BY_ID.get(id)?.name ?? id, color: MATERIALS_BY_ID.get(id)?.color ?? '#fff', have: p.materials?.[id] ?? 0, need: n })) },
          why: why === 'ok' || why === 'max' ? '' : why === 'locked' ? `Kilitli · Seviye ${s.unlockLevel}` : RANK_WHY[why] ?? why,
        };
      }),
    };
  }

  /** Kept copies (materials, gold, ranks) follow the run golem (sim). */
  private mirrorGolem(p: Entity): void {
    const pm = p.materials;
    if (pm) {
      for (const id in pm) if (this.materials[id] !== pm[id]) this.materials[id] = pm[id];
      for (const id in this.materials) if (!(id in pm)) delete this.materials[id];
    }
    this.gold = p.gold ?? 0;
    if (p.skillRanks) this.skillRanks = { ...p.skillRanks };
  }

  /** Role label (Aşama 16): one DOM tag over the nearest present NPC within reach of a few units. */
  private updateRoleLabel(px: number, pz: number): void {
    const el = (this.roleEl ??= (() => {
      const d = document.createElement('div');
      d.className = 'npc-role';
      d.hidden = true;
      this.hud.root.appendChild(d);
      return d;
    })());
    let best: PlacedInteractable | null = null, bd = 7 * 7;
    if (this.mode === 'playing')
      for (const it of this.sim?.world.interactables ?? []) {
        if (!it.npc) continue;
        const d2 = (it.wx - px) ** 2 + (it.wz - pz) ** 2;
        if (d2 < bd) (bd = d2), (best = it);
      }
    const n = best?.npc ? NPCS_BY_ID.get(best.npc) : undefined;
    if (!best || !n || !this.renderer.screenOf(best.wx, TERRAIN.heightAt(best.wx, best.wz) + 2.05, best.wz, this.rolePt)) {
      if (!el.hidden) el.hidden = true;
      return;
    }
    const role = n.role ? NPC_ROLES[n.role] : undefined;
    const text = role ? `${role.glyph} ${role.label}` : n.name;
    if (text !== this.roleShown) {
      this.roleShown = text;
      el.textContent = text;
      el.style.setProperty('--role', role?.color ?? '#fff');
    }
    el.hidden = false;
    el.style.transform = `translate(${this.rolePt.x}px, ${this.rolePt.y}px) translate(-50%, -100%)`;
  }

  async init(): Promise<void> {
    await models.load((k) => this.menus.setLoading(k));

    this.renderer = new GameRenderer(this.root, this.settings.quality);
    this.renderer.dynRes.enabled = this.settings.dynRes;
    this.renderer.showroom = new Showroom(this.loadout);
    this.renderer.onResize = (e) => {
      if (this.mode === 'playing') this.stress?.metrics.resizeEvent(e);
    };
    this.hud = new Hud(this.root, () => this.pause());
    this.bubbles = new Bubbles(this.root, BUBBLES.maxShown);
    if (DEBUG_LOOT) this.lootLog = new LootLog(this.root);
    this.hud.onInteract = () => this.interact();
    if (import.meta.env.DEV) (window as unknown as { golemDev: object }).golemDev = {
      repairReports: () => this.repairReports,
      villages: () => this.sim?.world.villages,
        // Aşama 10: map image first build (ms) and the paused sim tick (windows must not advance it).
        mapMs: () => this.menus.mapView.buildMs,
        tick: () => this.sim?.world.tick ?? -1,
        repairVillage: (id?: string) => this.repairVillageNow(id),
        // Test helpers (dev only): enemies alive, move the golem (between ticks).
        enemies: () => [...(this.sim?.world.entities.values() ?? [])].filter((e) => e.kind === 'enemy' && e.deadTicks === 0).map((e) => ({ id: e.id, def: e.defId, x: Math.round(e.pos.x), z: Math.round(e.pos.z), hp: e.hp })),
        // 5h screenshot helper: one stack of every material in a row in front of the golem.
        dropAll: () => {
          const w = this.sim?.world, p = this.playerId !== null ? w?.get(this.playerId) : undefined;
          if (w && p) MATERIALS.forEach((m, i) => spawnPickup(w, m.id, 1, p.pos.x + 2.5 + i * 0.9, p.pos.z + 2.5 - i * 0.9));
        },
        teleport: (x: number, z: number) => {
          const p = this.playerId !== null ? this.sim?.world.get(this.playerId) : undefined;
          if (p) Object.assign(p.pos, { x, z });
        },
        state: () => {
          const p = this.playerId !== null ? this.sim?.world.get(this.playerId) : undefined;
          const v = VILLAGES[0];
          let enemyEdge = Infinity, enemies = 0;
          for (const e of this.sim?.world.entities.values() ?? [])
            if (e.kind === 'enemy' && e.deadTicks === 0) {
              enemies++;
              enemyEdge = Math.min(enemyEdge, Math.hypot(e.pos.x - v.x, e.pos.z - v.z) - e.radius);
            }
          return { x: p?.pos.x, z: p?.pos.z, hp: p?.hp, mode: this.mode, input: this.input.enabled, near: this.nearInteract?.id ?? null, zones: this.sim?.world.safeZones.length, villages: this.sim?.world.villages, enemies, enemyEdge: Math.round(enemyEdge * 100) / 100, safeRadius: v.safeRadius, quests: p?.quests, mats: p?.materials, repair: this.repairReports, draws: this.renderer.drawCalls, rings: this.renderer.zoneRings.shown, marks: Object.fromEntries(this.npcMarks), menu: this.menus.current };
        },
      };
    this.root.appendChild(document.getElementById('menus')!); // keep menus above canvas + HUD
    this.hud.stats.style.display = this.settings.showStats || DEBUG_ACTIVE ? '' : 'none';
    ChunkManager.logToConsole = this.settings.showStats;
    this.input = new TouchInput(this.hud.root, (cmd) => this.dispatch(cmd), () => this.playerId, this.settings);
    this.input.enabled = false;
    this.input.layout.onTabBar = (r) => this.hud.setTabBar(r);
    this.input.layout.apply();
    this.hud.onTab = (t) => this.openTab(t);
    this.editor = new LayoutEditor(this.hud.root, this.input.layout, this.input.elements);

    this.loop = new GameLoop(
      () => this.tick(),
      (alpha, dt) => this.frame(alpha, dt),
    );
    this.loop.cap30 = this.settings.fps30;

    installLifecycle({
      onPause: () => {
        this.saveNow(); // app to background / closed: keep the spot
        if (this.mode === 'playing') this.pause();
        this.stopMenuLoop();
      },
      onResume: () => {
        if (this.mode === 'menu') this.startMenuLoop();
        else this.renderOnce();
      },
      onBack: () => this.onBack(),
    });

    const onResize = () => {
      this.renderer.resize();
      if (this.mode === 'paused' || this.mode === 'ended') this.renderOnce();
    };
    onViewportChange(onResize);
    onResize();
    this.installShowroomDrag();

    // Debug handle for tests / console.
    const self = this;
    (window as unknown as { golem: unknown }).golem = {
      game: this,
      wind: windUniforms,
      get sim() {
        return self.sim;
      },
    };
    this.toMainMenu();
    if (import.meta.env.DEV) this.maybeAutoBench();
    // Load / new game reloaded the page: go straight into the run.
    try {
      if (sessionStorage.getItem('golem.autostart') === '1') {
        sessionStorage.removeItem('golem.autostart');
        if (this.introSeen) this.startWorld();
        else this.showIntro(true);
      }
    } catch {
      /* ignore */
    }
  }

  /**
   * Dev: `?auto=1&...` starts a benchmark with no taps in the game. Waits (at most 15 s)
   * for fullscreen: tools/bench/tab.mjs taps the screen once through adb, which is the
   * user gesture the browser needs for it.
   */
  private maybeAutoBench(): void {
    const a = autoBenchFromUrl();
    if (!a) return;
    document.title = `bench-waiting ${a.id}`;
    const go = () => {
      document.removeEventListener('fullscreenchange', go);
      clearTimeout(timer);
      // Let the fullscreen resize settle before the run.
      setTimeout(() => {
        this.autoBenchId = a.id;
        document.title = `bench-running ${a.id}`;
        // A later reload of this tab (e.g. the dev server reloading after an edit) must not start it again.
        history.replaceState(null, '', location.pathname);
        this.startBenchmark(a.quality, a.opts);
      }, 1500);
    };
    const timer = setTimeout(go, 15000);
    if (document.fullscreenElement || isNative) go();
    else document.addEventListener('fullscreenchange', go);
  }

  /** Settings > "Ekran bilgisi": copyable device / viewport report. */
  private screenInfo(): string {
    const r = this.renderer;
    return screenReport({
      version: `v${__APP_VERSION__} · ${__BUILD_ID__}`,
      canvas: r.renderer.domElement,
      pixelRatio: r.renderer.getPixelRatio(),
      viewWorld: { w: r.iso.viewWidth, h: r.iso.viewHeight },
    });
  }

  // ------------------------------------------------------------------ flow

  private starting = false;

  /**
   * Load a world: pre-baked layout -> environment, simulation, warm-up and
   * the chunks around the spawn point, all before the first visible frame.
   */
  private async enterWorld(layoutName: string, makeWorld: () => World, stress: boolean): Promise<void> {
    if (this.starting) return;
    this.starting = true;
    try {
      this.baseLayout = await loadLayout(layoutName);
      // Bench `?village=ruined|repair` (Aşama 15): the stress world gets the real village layers (same place, same terrain).
      if (stress && VILLAGE_BENCH && !this.baseLayout.states) this.baseLayout = { ...this.baseLayout, states: (await loadLayout('meadow')).states };
      const world = makeWorld();
      const layout = this.villageLayout(world);
      world.setColliders(layout.colliders ?? null);
      const p = [...world.entities.values()].find((e) => e.kind === 'player')!;
      this.playerId = p.id;
      this.sim = new Simulation(world);
      this.renderer.setTheme(WORLD.theme, layout);
      // Aşama 15: house fires of the starting village (pool sized once per world; drawn while burning).
      this.renderer.villageFire.set(world.villages.length ? firePoints(VILLAGES[0], VILLAGE_ITEMS).map(([x, dy, z]) => [x, TERRAIN.heightAt(x, z) + dy, z] as [number, number, number]) : []);
      this.repairReports = [];
      this.repairTrace = null;
      this.renderer.zoneRings.set(world.safeZones); // 5f: border rings of the zones this world uses
      this.stress = stress
        ? { driver: new StressDriver(p.id), metrics: new StressMetrics(this.settings.fps30 ? STRESS.hitchMsCapped : STRESS.hitchMs, spikeMsFor(this.settings.fps30 ? 30 : 60)), uiAcc: 0 }
        : null;
      if (!stress) this.hud.setStress(null);
      this.renderer.startRun(stress && this.autoBenchId ? DEFAULT_LOADOUT : this.loadout); // same limbs as the sim golem (see enterStressWorld)
      this.renderer.resetDynRes();
      this.renderer.sync(world);
      await this.renderer.primeChunks(p.pos.x, p.pos.z);
      this.renderer.warmup(); // compile shaders + upload meshes before the first frame
      this.runTicks = 0;
      this.respawnTimer = -1;
      this.deathTicks = -1;
      this.hud.setFade(0, 0, '');
      this.input.resetState();
      if (this.bench)
        this.hud.showBanner(
          `Benchmark · ${QUALITY_NAMES[this.bench.quality]}`,
          `${this.bench.opts.repeats > 1 ? `koşu ${this.bench.runs.length + 1}/${this.bench.opts.repeats} · ` : ''}${BENCH.durationSec} sn · dokunmana gerek yok`,
        );
      else if (stress) this.hud.showBanner('Stres Testi', '2 dakika · dokunmana gerek yok');
      else this.hud.showBanner('Başlangıç Çayırı', '');
      this.stopMenuLoop();
      this.menus.show('none');
      this.mode = 'paused';
      this.resume();
      if (stress) this.input.enabled = false; // the bot drives; the pause button still works
    } finally {
      this.starting = false;
    }
  }

  /** "Oyna": enter the open world (no stages). */
  private startWorld(): void {
    void this.enterWorld('meadow', () => {
      const world = new World((Date.now() & 0x7fffffff) | 1);
      world.halfSize = WORLD.halfSize;
      world.walkHalf = WORLD.walkHalf ?? WORLD.halfSize;
      const at = this.startPos(world.walkHalf);
      const p = world.spawnPlayer(this.loadout, at.x, at.z, 0, this.progress, this.inventory, this.materials, this.skillRanks, this.gold);
      this.inVillage = villageAt(null, p.pos.x, p.pos.z, VILLAGES); // starting inside is not an "entry"
      world.safeZones = safeZonesOf(VILLAGES);
      world.npcBlockers = npcBlockers();
      world.interactables = PLACED;
      p.quests = cloneQuestLog(this.questLog);
      p.codex = cloneCodex(this.codex);
      this.questDirty = true;
      world.spawnCamps();
      spawnVillages(world, this.villageSaves); // Aşama 15: states, raiders of an invaded village, zones / NPC places
      // Aşama 18: a new game (no save) with the village invaded: the elder walks the golem in from the bridge.
      this.escortTalkPending = !this.save && world.villages[0]?.state === 'invaded' && escortBegin(world, p);
      this.repairAt = VILLAGE_PARAM === 'repaired' && world.villages[0]?.state !== 'repairing' && world.villages[0]?.state !== 'repaired' ? TICK_RATE * 5 : -1;
      world.spawnNodes();
      // `?camps=N` (Aşama 11 stress): N synthetic camps around the golem, streamed like the real ones.
      if (STRESS.camps) world.spawnCamps(syntheticCamps(STRESS.camps, p.pos.x, p.pos.z, world.walkHalf));
      world.debugLoot = DEBUG_LOOT;
      if (DEBUG_LOOT) this.lootLog?.add(`koşu başladı: mats ${JSON.stringify(p.materials)} · görev ${JSON.stringify(p.quests?.q ?? {})}`);
      return world;
    }, false);
  }

  /** The baked layout as the world's villages look now (staged repair: per item ruined / repaired). */
  private villageLayout(world: World): WorldLayout {
    const base = this.baseLayout!;
    const v = world.villages.find((k) => k.id === VILLAGES[0].id);
    const def = VILLAGES[0];
    this.villageShown = v ? stagesDone(def, v) : -1;
    return villageMix(base, v ? repairedItems(def, v) : () => false);
  }

  /** Test trigger (dev `golemDev.repairVillage()`, `?village=repaired`): raiders gone, repair started (same path as the quest reward from there). */
  repairVillageNow(id: string = VILLAGES[0].id): void {
    const w = this.sim?.world;
    if (!w) return;
    const n = w.events.length;
    forceVillageState(w, id, 'cleared');
    startRepair(w, id);
    for (const ev of w.events.splice(n)) this.onVillageEvent(ev);
  }

  /** Village events of the sim (state machine, repair stages): save, banner, look. */
  private onVillageEvent(ev: SimEvent): void {
    if (ev.type !== 'villageState' && ev.type !== 'villageStage') return;
    const w = this.sim?.world;
    if (!w) return;
    if (ev.type === 'villageState') {
      if (!this.stress) {
        this.villageSaves = saveVillages(w);
        if (this.save) {
          this.save = { ...this.save, world: { ...this.save.world, villages: this.villageSaves } };
          this.writeAuto(this.save);
        }
        const name = VILLAGES_BY_ID.get(ev.village)?.name ?? 'Köy';
        if (ev.state === 'cleared') this.hud.showBanner(`${name} kurtarıldı`, 'Yangınlar sönüyor, köylüler evlerinden çıkıyor');
        else if (ev.state === 'repairing') this.hud.showBanner(`${name} onarılıyor`, 'Evler birer birer yeniden kuruluyor');
        else if (ev.state === 'repaired') this.hud.showBanner(`${name} onarıldı`, 'Köylüler evlerine döndü');
      }
      this.questDirty = true;
    }
    this.updateVillageLook();
  }

  /**
   * Staged repair (Aşama 15): when the sim's finished stage count differs from
   * the drawn one, the village layout is mixed again (per item ruined /
   * repaired), the colliders follow at once and only the village chunks are
   * rebuilt in the workers and attached over the next frames (no fade, no
   * full rebuild). The frames until they are attached are measured.
   */
  private updateVillageLook(): void {
    const w = this.sim?.world;
    const v = w?.villages.find((k) => k.id === VILLAGES[0].id);
    if (!w || !v || !this.baseLayout?.states) return;
    const done = stagesDone(VILLAGES[0], v);
    if (done === this.villageShown) return;
    const t0 = performance.now();
    const layout = this.villageLayout(w);
    const t1 = performance.now();
    w.setColliders(layout.colliders);
    const t2 = performance.now();
    const chunks = this.renderer.updateVillage(layout, villageChunkKeys(this.baseLayout));
    this.repairTrace = { stage: done, at: t0, collidersMs: round1(t2 - t1), layoutMs: round1(t1 - t0), chunks, maxFrameMs: 0, frames: 0, settle: 0 };
  }

  /** Measurement of the frames after a repair stage until its chunks are attached (console + golemDev / bench JSON). */
  private traceRepairFrame(frameMs: number): void {
    const t = this.repairTrace;
    if (!t) return;
    t.frames++;
    t.maxFrameMs = Math.max(t.maxFrameMs, round1(frameMs));
    const pending = this.renderer.chunkStats?.pending ?? 0;
    t.settle = pending === 0 ? t.settle + 1 : 0;
    if (t.settle < 2 && t.frames < 600) return;
    const { stage, collidersMs, layoutMs, chunks, maxFrameMs, frames } = t;
    this.repairReports.push({ stage, collidersMs, layoutMs, chunks, maxFrameMs, frames });
    console.info(`[village] repair stage ${stage}: ${chunks} chunks, layout ${layoutMs} ms, colliders ${collidersMs} ms, longest frame ${maxFrameMs} ms over ${frames} frames`);
    this.repairTrace = null;
  }

  /** Villagers, fires and bubbles of the starting village (every frame; render reads the sim). */
  private updateVillageView(dt: number): void {
    const w = this.sim?.world;
    const v = w?.villages.find((k) => k.id === VILLAGES[0].id);
    const def = VILLAGES[0];
    if (!w || !v) {
      this.renderer.villagers.update(dt, []);
      this.renderer.villageFire.update(dt, 0);
      this.bubbles?.hide();
      return;
    }
    if (this.repairAt >= 0 && this.runTicks >= this.repairAt) {
      this.repairAt = -1;
      this.repairVillageNow();
    }
    const sec = v.t / TICK_RATE;
    this.people = villagePeople(def, v.state, sec, VILLAGE_BENCH);
    const es = w.escort;
    const escorting = !!es && es.phase !== 'done';
    if (es && escorting) {
      const el = this.people.find((q) => q.key === 'npc:elder');
      if (el) Object.assign(el, { x: es.x, z: es.z, rot: es.rot, walking: es.walking, visible: true });
    }
    this.renderer.villagers.update(dt, this.people);
    this.renderer.villageFire.update(dt, fireLevel(def, v));
    const p = this.playerId !== null ? w.get(this.playerId) : undefined;
    if (!this.bubbles || !p || this.mode !== 'playing') return this.bubbles?.hide();
    this.bubbleClock += dt;
    const list = this.bubbleDir.update(escorting ? this.people.filter((q) => q.key !== 'npc:elder') : this.people, v.state, p.pos.x, p.pos.z, this.bubbleClock, this.mode === 'playing');
    if (this.bubbleDir.takeDirty()) this.saveNow(); // first-sight flags are kept right away
    const items = this.bubbleItems;
    items.length = 0;
    for (const b of list) {
      if (!this.renderer.screenOf(b.x, TERRAIN.heightAt(b.x, b.z) + BUBBLES.heightAboveGround, b.z, this.bubblePt)) continue;
      items.push({ text: b.text, sx: this.bubblePt.x, sy: this.bubblePt.y });
    }
    this.bubbles.set(items);
  }

  /** Continue at the saved spot when it is still a valid place to stand, else at the world spawn. */
  private startPos(walkHalf: number): { x: number; z: number } {
    if (import.meta.env.DEV) {
      const q = new URLSearchParams(location.search).get('pos')?.split(',').map(Number);
      if (q && q.length === 2 && q.every(Number.isFinite)) return { x: q[0], z: q[1] };
    }
    const p = this.save?.golem.pos;
    if (p && Number.isFinite(p.x) && Number.isFinite(p.z) && Math.abs(p.x) < walkHalf - 1 && Math.abs(p.z) < walkHalf - 1 && !TERRAIN.isWater(p.x, p.z)) return p;
    // Aşama 17: a new game starts where a respawn would (outside a village that isn't repaired, else by its well).
    return respawnPoint(Object.fromEntries(VILLAGES.map((v) => [v.id, this.villageSaves?.[v.id]?.state ?? v.defaultState])));
  }

  /** Limbs, inventory and materials changed on the golem / craft screen: store them (save + pre-save keys). */
  private persistGolem(): void {
    try {
      localStorage.setItem(LOADOUT_KEY, JSON.stringify(this.loadout));
      localStorage.setItem(INVENTORY_KEY, JSON.stringify(this.inventory));
      localStorage.setItem(MATERIALS_KEY, JSON.stringify(this.materials));
    } catch {
      /* ignore */
    }
    if (this.save) {
      this.save = { ...this.save, golem: { ...this.save.golem, loadout: { ...this.loadout }, inventory: [...this.inventory], materials: { ...this.materials } } };
      this.writeAuto(this.save);
    }
  }

  /** Save the golem as it stands now (leaving to the menu, app to background). Not while dead or in the stress test. */
  /** Write the auto slot and measure it (a combat save must not cost a frame). */
  private writeAuto(d: SaveData): void {
    const t0 = performance.now();
    writeSlot(AUTO, d);
    this.lastSaveMs = performance.now() - t0;
    this.maxSaveMs = Math.max(this.maxSaveMs, this.lastSaveMs);
    this.saveCount++;
    this.autoTicks = 0;
    if (this.saveCount <= 3 || this.lastSaveMs > 8) console.log(`[save] ${this.lastSaveMs.toFixed(2)} ms (en çok ${this.maxSaveMs.toFixed(2)}, ${this.saveCount}. kayıt, ${(JSON.stringify(d).length / 1024).toFixed(1)} KB)`);
  }

  /** Slot list / manual save / load / delete / new game (menus). Load and new reload the page: every field is rebuilt from the chosen save. */
  private slotApi() {
    const reload = (boot: string) => {
      try {
        sessionStorage.setItem('golem.boot', boot);
        sessionStorage.setItem('golem.autostart', '1');
      } catch {
        /* ignore */
      }
      location.reload();
    };
    return {
      slots: (): SlotEntry[] => listSlots(),
      canSaveNow: () => this.runGolem() !== undefined && this.mode === 'paused',
      saveTo: (id: SlotId): boolean => {
        const p = this.runGolem();
        if (!p) return false;
        const d = this.makeSaveOf(p);
        this.save = d;
        writeSlot(id, d);
        if (id !== AUTO) writeSlot(AUTO, d);
        return true;
      },
      load: (id: SlotId): void => reload(id),
      remove: (id: SlotId): void => deleteSlot(id),
      newGame: (): void => reload('new'),
    };
  }

  private saveNow(): void {
    const p = this.playerId !== null ? this.sim?.world.get(this.playerId) : undefined;
    if (!p || this.stress || p.deadTicks > 0 || this.respawnTimer > 0) return;
    this.save = this.makeSaveOf(p);
    this.saveDirty = false;
    this.writeAuto(this.save);
  }

  /** NPC marker (5f): the nearest NPC with a marker, within MARKER.maxDistance (villages.json) and on screen (one DOM element). */
  private updateMarkers(px: number, pz: number): void {
    let best: NpcDef | null = null, bestD = MARKER.maxDistance * MARKER.maxDistance, kind: NpcMarker = null;
    // Aşama 15: where the NPC stands now (outside while its village is invaded): its placed interactable.
    const its = this.sim?.world.interactables ?? PLACED;
    let bx = 0, bz = 0;
    for (const n of NPCS) {
      const k = this.npcMarks.get(n.id);
      const it = its.find((i) => i.npc === n.id);
      if (!k || !it) continue;
      const dx = it.wx - px, dz = it.wz - pz, d2 = dx * dx + dz * dz;
      if (d2 < bestD) (best = n), (bestD = d2), (kind = k), (bx = it.wx), (bz = it.wz);
    }
    if (best) {
      const x = bx, z = bz;
      if (this.renderer.screenOf(x, TERRAIN.heightAt(x, z) + MARKER.heightAboveGround, z, this.markPt)) return this.hud.setMarker(kind, this.markPt.x, this.markPt.y);
    }
    this.hud.setMarker(null);
  }

  /** The save for the golem as it stands (quest log + codex copied from the run golem, settings). */
  private makeSaveOf(p: Entity): SaveData {
    if (this.sim?.world.villages.length && !this.stress) this.villageSaves = saveVillages(this.sim.world);
    if (!this.stress) this.mirrorGolem(p);
    return makeSave({ level: p.level, xp: p.xp ?? 0, loadout: this.loadout, inventory: this.inventory, materials: p.materials ?? this.materials, x: p.pos.x, z: p.pos.z, skillRanks: p.skillRanks ?? this.skillRanks, gold: p.gold ?? this.gold }, this.villageSaves, new Date(), this.syncQuestLog(p), {
      story: { bubbles: this.bubbleDir.flags(), escort: !(this.sim?.world.escort && this.sim.world.escort.phase !== 'done') },
      settings: { showFps: this.settings.showStats },
      codex: this.syncCodex(p),
      introSeen: this.introSeen,
      playSec: this.playSec,
    });
  }

  /** Copy the run golem's codex into the kept one; first kills get their date here (the sim has no clock). */
  private syncCodex(p: { codex?: Codex }): Codex {
    if (p.codex && !this.stress) {
      const now = new Date().toISOString();
      for (const e of Object.values(p.codex.enemies)) if (e.discovered && !e.first) e.first = now;
      this.codex = cloneCodex(p.codex);
    }
    return this.codex;
  }

  /** The golem of the current run (null in the main menu / stress test). */
  private runGolem(): Entity | undefined {
    return this.playerId !== null && this.mode !== 'menu' && !this.stress ? this.sim?.world.get(this.playerId) : undefined;
  }

  /** Copy the run golem's quest log into the kept one (save). */
  private syncQuestLog(p: { quests?: QuestLog }): QuestLog {
    if (p.quests && !this.stress) this.questLog = cloneQuestLog(p.quests);
    return this.questLog;
  }

  /** Entering a village (also after a respawn there): safe-zone notice + autosave. */
  private checkVillage(): void {
    const p = this.playerId !== null ? this.sim?.world.get(this.playerId) : undefined;
    if (!p || this.stress || p.deadTicks > 0) return;
    const v = villageAt(this.inVillage, p.pos.x, p.pos.z, VILLAGES);
    if (v && v !== this.inVillage) {
      this.save = this.makeSaveOf(p);
      this.writeAuto(this.save);
      const invaded = this.sim!.world.villages.find((k) => k.id === v.id)?.state === 'invaded';
      this.hud.showBanner(v.name, invaded ? 'Yağmacıların elinde · güvenli bölge kapalı · oyun kaydedildi' : 'Köy · güvenli bölge · oyun kaydedildi');
    }
    this.inVillage = v;
  }

  /** Interaction prompt: the interactable in reach of the golem, else a ready gathering node ("Topla", R5). HUD reads sim state. */
  private updateInteract(p: Entity): void {
    const on = this.mode === 'playing' && p.deadTicks === 0 && this.input.enabled;
    const w = this.sim!.world;
    const it = on ? nearestInteractable(p.pos.x, p.pos.z, w.interactables) : null;
    this.nearInteract = it;
    this.nearNode = on && !it && !p.gather ? nearestNode(w, p.pos.x, p.pos.z) : -1;
    const g = on ? p.gather : undefined;
    this.hud.setInteract(it ? it.label : g ? 'Toplanıyor' : this.nearNode >= 0 ? 'Topla' : null);
    this.hud.setGather(g ? 1 - g.ticks / g.total : null);
  }

  /** Prompt tapped: run the action of the interactable in reach, or start gathering the node in reach. */
  private interact(): void {
    if (this.mode !== 'playing') return;
    const it = this.nearInteract;
    if (!it) {
      if (this.nearNode >= 0 && this.playerId !== null) this.dispatch({ type: 'Gather', entityId: this.playerId, node: this.nearNode });
      return;
    }
    runInteraction(it, { openCraft: () => {}, talk: (s) => this.openDialog(s) });
  }

  /** Node marks (R5): DOM badges over the nearest ready nodes within nodes.json markRadius, on screen. */
  private updateNodeMarks(px: number, pz: number): void {
    const w = this.sim?.world;
    let n = 0;
    if (w && this.mode === 'playing') {
      const best = this.markIdx, bd = this.markD;
      const max = Math.min(NODES_DATA.markNearest, best.length);
      const r2 = NODES_DATA.markRadius ** 2;
      for (let k = 0; k < max; k++) (best[k] = -1), (bd[k] = r2);
      for (let i = 0; i < w.nodes.length; i++) {
        if (!nodeReady(w, i)) continue;
        const d2 = (w.nodes[i].x - px) ** 2 + (w.nodes[i].z - pz) ** 2;
        for (let k = 0; k < max; k++) {
          if (d2 >= bd[k]) continue;
          for (let j = max - 1; j > k; j--) (best[j] = best[j - 1]), (bd[j] = bd[j - 1]);
          (best[k] = i), (bd[k] = d2);
          break;
        }
      }
      for (let k = 0; k < max; k++) {
        if (best[k] < 0) break;
        const nd = w.nodes[best[k]];
        // Aşama 17: only over a node that is itself in the frame (a node just past the top edge put a lone pin at the top of the screen).
        const gy = TERRAIN.heightAt(nd.x, nd.z);
        if (this.renderer.screenOf(nd.x, gy, nd.z, this.nodePts[n], NODES_DATA.markEdge) && this.renderer.screenOf(nd.x, gy + 1.4, nd.z, this.nodePts[n], NODES_DATA.markEdge)) n++;
      }
    }
    this.hud.setNodeMarks(this.nodePts, n);
  }

  /** NPC: the run pauses (like the craft station) and the dialog opens at its start node. */
  private openDialog(it: PlacedInteractable): void {
    const npc = it.npc ? NPCS_BY_ID.get(it.npc) : undefined;
    const d = npc ? DIALOGS_BY_ID.get(npc.dialog) : undefined;
    if (this.mode !== 'playing' || !npc || !d) return;
    this.mode = 'paused';
    this.loop.stop();
    this.input.enabled = false;
    this.dispatchStop();
    this.hud.setInteract(null);
    this.hud.visible = false;
    // Aşama 17: a "direct" role (smith: "Üret") opens its window on the first tap, no dialog in between.
    if (npc.open && npc.role && NPC_ROLES[npc.role]?.direct) {
      this.openWindow(npc.open, npc);
      this.renderOnce();
      return;
    }
    this.dialog = { npc, node: d.start };
    this.showDialogNode();
    this.renderOnce();
  }

  private dialogCtx() {
    const p = this.playerId !== null ? this.sim?.world.get(this.playerId) : undefined;
    return { log: p?.quests, mats: p?.materials ?? {}, villages: this.sim ? villageStateMap(this.sim.world) : undefined };
  }

  /** Show the current node (routing resolved); nothing to show -> close. */
  private showDialogNode(): void {
    const dl = this.dialog;
    const d = dl ? DIALOGS_BY_ID.get(dl.npc.dialog) : undefined;
    if (!dl || !d) return this.closeDialog();
    const ctx = this.dialogCtx();
    const r = resolveNode(d, dl.node, ctx);
    if (!r) return this.closeDialog();
    dl.node = r.id;
    const choices = visibleChoices(r.node, ctx).map((c) => ({ text: c.choice.text, index: c.index }));
    const mi = r.node.missing;
    const hint = mi ? { title: mi.title, lines: missingLines(mi.quest, ctx.mats) } : null;
    this.menus.showDialog(r.node.speaker ?? dl.npc.name, r.node.text ?? '', choices.length ? choices : [{ text: 'Kapat', index: -1 }], hint);
  }

  /** A choice: its actions go to the sim now (paused: no tick passes), then the next node or close. */
  private dialogChoice(i: number): void {
    const dl = this.dialog;
    const d = dl ? DIALOGS_BY_ID.get(dl.npc.dialog) : undefined;
    const c = d?.nodes[dl!.node]?.choices?.[i];
    if (!dl || !c || !this.sim || this.playerId === null) return this.closeDialog();
    const open = c.actions?.find((a): a is { open: NpcOpen } => 'open' in a);
    for (const action of c.actions ?? []) {
      if ('open' in action) continue; // a window, not a sim action
      const evs = this.sim.world.applyNow({ type: 'Dialog', entityId: this.playerId, npc: dl.npc.id, action });
      this.renderer.handleEvents(evs, this.sim.world, this.playerId);
      for (const ev of evs) this.onSimEvent(ev);
    }
    if (c.actions?.some((a) => !('open' in a))) this.saveNow();
    if (open) return this.openWindow(open.open, dl.npc);
    if (c.goto === null) return this.closeDialog();
    dl.node = c.goto;
    this.showDialogNode();
  }

  private closeDialog(): void {
    this.dialog = null;
    this.resume();
  }

  /** Game-side reactions to sim events (tick loop and dialog actions). */
  private onSimEvent(ev: SimEvent): void {
    if (ev.type === 'quest' && ev.id === this.playerId) {
      this.questDirty = true;
      const q = QUESTS_BY_ID.get(ev.quest);
      if (!q) return;
      if (ev.what === 'start') this.hud.showBanner('Yeni görev', q.name);
      else if (ev.what === 'ready') this.hud.showBanner('Görev hazır', `${q.name} · ${q.turnIn ? `${NPCS_BY_ID.get(q.turnIn)?.name ?? ''} ile konuş` : ''}`);
      else if (ev.what === 'done') this.hud.showBanner('Görev tamamlandı', q.name);
    } else if (ev.type === 'villageState' || ev.type === 'villageStage') {
      this.onVillageEvent(ev);
      // Aşama 16: NPCs unlocked by this state / repair stage.
      const come = NPCS.filter((n) => n.village === ev.village && n.unlock && (ev.type === 'villageState' ? n.unlock.state === ev.state && !n.unlock.stage && ev.state !== 'invaded' : n.unlock.state === 'repairing' && n.unlock.stage === ev.stage));
      if (come.length) this.hud.toast(`Köye döndü: ${come.map((n) => `${n.name} (${NPC_ROLES[n.role ?? 'elder']?.label ?? ''})`).join(', ')}`);
    }
    else if (ev.type === 'combatBlocked' && ev.id === this.playerId) this.hud.toast('Köyde savaşamazsın');
    else if ((ev.type === 'pickup' && ev.id === this.playerId) || (ev.type === 'crafted' && ev.id === this.playerId) || (ev.type === 'gather' && ev.what === 'done' && ev.id === this.playerId)) this.questDirty = true;
    if (this.lootLog) this.logLoot(ev);
  }

  /** `?debugloot=1`: one line per loot step (kill -> rolls -> stack -> picked up / full / lost). */
  private logLoot(ev: SimEvent): void {
    const log = this.lootLog!, w = this.sim?.world;
    const p = this.playerId !== null ? w?.get(this.playerId) : undefined;
    const name = (m: string) => MATERIALS_BY_ID.get(m)?.name ?? m;
    const dist = (x: number, z: number) => (p ? Math.hypot(p.pos.x - x, p.pos.z - z).toFixed(1) : '?');
    if (ev.type === 'death') {
      const e = w?.get(ev.id);
      if (e?.kind === 'enemy') log.add(`ÖLDÜ ${e.defId}#${e.id} (${ev.x.toFixed(1)}, ${ev.z.toFixed(1)}) golem ${dist(ev.x, ev.z)} u${e.camp ? ` kamp ${e.camp.id}` : ""}`);
    } else if (ev.type === 'lootRoll') {
      if (ev.row < 0) log.add(`  ${ev.enemy}: loot tablosu YOK`);
      else log.add(`  zar ${name(ev.material)} %${Math.round(ev.chance * 100)}: ${ev.roll.toFixed(2)} → ${ev.hit ? `DÜŞTÜ ×${ev.count}` : 'tutmadı'}`);
    } else if (ev.type === 'drop') log.add(`  yerde: ${name(ev.material)} ×${ev.count} #${ev.id} (golem ${dist(ev.x, ev.z)} u, toplama ${LOOT.pickup.collectRadius} u)`);
    else if (ev.type === 'pickup' && ev.id === this.playerId) log.add(`TOPLANDI ${name(ev.material)} +${ev.count}${ev.auto ? ' (yer sınırı: otomatik)' : ''} → elde ${p?.materials?.[ev.material] ?? '?'}`);
    else if (ev.type === 'materialFull' && ev.id === this.playerId) log.add(`DOLU: ${name(ev.material)} (stack ${MATERIALS_BY_ID.get(ev.material)?.stack}), yerde kaldı`);
    else if (ev.type === 'pickupLost') log.add(`KAYBOLDU #${ev.pickupId} (yerde ${LOOT.pickup.maxOnGround} yığın sınırı, golemde yer yok)`);
  }

  /** `?debugloot=1`: every second, the stacks still on the ground and why they are not picked up. */
  private logGround(dt: number): void {
    this.lootNearAcc += dt;
    if (this.lootNearAcc < 1) return;
    this.lootNearAcc = 0;
    const w = this.sim?.world, p = this.playerId !== null ? w?.get(this.playerId) : undefined;
    if (!w || !p || !w.pickups.length) return;
    let best = Infinity, bm = '';
    for (const k of w.pickups) {
      const d = Math.hypot(k.x - p.pos.x, k.z - p.pos.z);
      if (d < best) (best = d), (bm = k.material);
    }
    this.lootLog!.add(`  yerde ${w.pickups.length} yığın; en yakını ${MATERIALS_BY_ID.get(bm)?.name ?? bm} ${best.toFixed(1)} u ${best > LOOT.pickup.collectRadius ? '(menzil dışı: üstüne yürü)' : ''}`);
  }

  /** Village craft station: the run pauses (sim stops: the golem is safe) and the craft screen opens. */
  /** Worst-case benchmark: 3x denser streamed decor, 32 enemies, auto-run, 2 minutes. */
  private startStress(): void {
    if (this.bench && !this.starting) this.endBenchmark();
    this.lastRun = { kind: 'stress' };
    this.enterStressWorld();
  }

  /** Settings > Benchmark: `opts.repeats` stress runs of BENCH.durationSec at quality `q` (measurement only). */
  private startBenchmark(q: Quality, opts: BenchOptions): void {
    if (this.starting) return;
    if (this.sim && !this.stress) this.saveNow(); // leaving a normal run: keep the spot, as "Ana menü" does
    const prevQuality = this.bench?.prevQuality ?? this.settings.quality;
    const prevDynRes = this.bench?.prevDynRes ?? this.settings.dynRes;
    const prevFps30 = this.bench?.prevFps30 ?? this.settings.fps30;
    this.bench = { quality: q, opts: { ...opts }, prevQuality, prevDynRes, prevFps30, startedAt: performance.now(), runs: [] };
    if (opts.fps30 !== undefined) {
      this.settings.fps30 = opts.fps30;
      this.loop.cap30 = opts.fps30;
    }
    this.lastRun = { kind: 'bench', quality: q, opts: { ...opts } };
    // In memory only: restored (and saved) by endBenchmark.
    if (this.settings.quality !== q) {
      this.settings.quality = q;
      this.renderer.setQuality(q);
    }
    // Web: measure the whole screen, not the area left by the address bar (runs comparable).
    // The tap on the start button is the user gesture fullscreen needs.
    if (!isNative && !document.fullscreenElement) document.documentElement.requestFullscreen?.({ navigationUI: 'hide' }).catch(() => undefined);
    const dyn = opts.dynRes === 'setting' ? prevDynRes : opts.dynRes === 'on';
    this.settings.dynRes = dyn;
    this.renderer.setDynRes(dyn);
    ChunkManager.logToConsole = true;
    this.enterStressWorld();
  }

  /** Put the quality and dynamic-resolution settings back after a benchmark. */
  private endBenchmark(): void {
    const b = this.bench;
    if (!b) return;
    this.bench = null;
    if (this.settings.quality !== b.prevQuality) {
      this.settings.quality = b.prevQuality;
      this.renderer.setQuality(b.prevQuality);
    }
    this.settings.dynRes = b.prevDynRes;
    this.renderer.setDynRes(b.prevDynRes);
    this.settings.fps30 = b.prevFps30;
    this.loop.cap30 = b.prevFps30;
    saveSettings(this.settings); // in case another setting was saved while the forced values were in memory
    ChunkManager.logToConsole = this.settings.showStats;
  }

  private runSeconds(): number {
    return this.bench ? BENCH.durationSec : STRESS.durationSec;
  }

  private enterStressWorld(): void {
    void this.enterWorld('meadow_stress', () => {
      const world = new World(424242);
      world.halfSize = STRESS.halfSize;
      world.walkHalf = STRESS.halfSize;
      world.profile = { ms: 0, max: 0, ticks: 0 };
      // Automatic benchmark: always the default limbs, so equipped loot (epic/legendary
      // limbs carry extra meshes) does not change what is measured between runs.
      // `?skills=1`: start at the level that unlocks all four skills (the bot then uses them all).
      const lvl = STRESS.skills ? Math.max(...SKILLS.map((d) => d.unlockLevel)) : 1;
      const at = STRESS.inVillage ? { x: VILLAGES[0].x + 5, z: VILLAGES[0].z } : { x: 0, z: 0 };
      world.spawnPlayer(this.autoBenchId ? DEFAULT_LOADOUT : this.loadout, at.x, at.z, 0, { level: lvl, xp: 0 });
      // `?invillage=1`: village safe zones on (the normal stress run keeps them off, comparable with older runs).
      if (STRESS.inVillage) world.safeZones = safeZonesOf(VILLAGES);
      world.spawnCamps(); // the real camps: the bot passes them, so they go dormant and wake during the run
      // Aşama 15 bench `?village=ruined|repair`: the starting village invaded (raiders, fires, villagers drawn).
      if (VILLAGE_BENCH) {
        const keep = { zones: world.safeZones, it: world.interactables, bl: world.npcBlockers };
        spawnVillages(world, this.villageSaves);
        if (!STRESS.inVillage) Object.assign(world, { safeZones: keep.zones, interactables: keep.it, npcBlockers: keep.bl });
        this.repairAt = VILLAGE_PARAM === 'repair' ? TICK_RATE * 4 : -1;
      } else this.repairAt = -1;
      world.spawnNodes(); // R5: gathering nodes drawn along the route (draw-call budget measured here too)
      if (STRESS.camps) world.spawnCamps(syntheticCamps(STRESS.camps, at.x, at.z, world.walkHalf));
      return world;
    }, true);
  }

  private finishStress(): void {
    const st = this.stress!;
    this.mode = 'ended';
    this.loop.stop();
    this.hud.visible = false;
    const r = this.renderer;
    if (this.bench) {
      const b = this.bench;
      const run = buildRun({
          quality: b.quality,
          fps30: this.settings.fps30,
          dynRes: r.dynRes.enabled, // what actually ran
          metrics: st.metrics.summary(),
          resizes: st.metrics.resizes,
          spikes: st.metrics.spikes,
          chunks: r.chunkStats,
          startedAt: b.startedAt,
          canvas: r.renderer.domElement,
          css: [this.root.clientWidth, this.root.clientHeight],
          fullscreen: isNative || !!document.fullscreenElement || matchMedia('(display-mode: fullscreen)').matches,
        });
      // Aşama 15 (`?village=ruined|repair`): village mode and the repair stage frames (longest frame per stage).
      if (VILLAGE_BENCH) Object.assign(run, { village: { mode: VILLAGE_PARAM, state: this.sim?.world.villages[0]?.state, repair: this.repairReports, maxRepairFrameMs: Math.max(0, ...this.repairReports.map((x) => x.maxFrameMs)) } });
      b.runs.push(run);
      if (b.runs.length < b.opts.repeats) {
        b.startedAt = performance.now();
        this.enterStressWorld(); // next run: same seed, same route
        return;
      }
      const res = buildSeries({ quality: b.quality, opts: b.opts, runs: b.runs, gl: r.renderer.getContext(), build: `v${__APP_VERSION__} · ${__BUILD_ID__}`, environment: benchEnvironment(isNative) });
      storeResult(res);
      this.lastBench = res;
      if (this.autoBenchId) {
        const id = this.autoBenchId;
        this.autoBenchId = null;
        void postAutoResult(id, res).then((ok) => (document.title = ok ? `bench-saved ${id}` : `bench-save-failed ${id}`));
      }
      console.info('[benchmark]', res);
      const text = `${resultTable(res)}\n\nJSON (localStorage "${BENCH.storageKey}", "JSON indir" ile dosya):\n${JSON.stringify(res)}`;
      this.menus.showReport(text, true, { title: `Benchmark: ${QUALITY_NAMES[res.quality]}${res.repeats > 1 ? ` · ${res.repeats} koşu` : ''}` });
      this.renderOnce();
      this.endBenchmark();
      return;
    }
    const report = st.metrics.report(
      {
        Kalite: { low: 'Düşük', medium: 'Orta', high: 'Yüksek' }[this.settings.quality],
        '30 FPS sınırı': this.settings.fps30 ? 'açık' : 'kapalı',
        'Dinamik çözünürlük': this.settings.dynRes ? 'açık' : 'kapalı',
        'Düşman sayısı': STRESS.enemies,
        Arazi: 'tepe + yol + dere + köprü, 200×200, 3× ağaç/çim',
        Çarpışma: collisionInfo(this.sim?.world),
        'Kamp uykusu': st.driver.sleepInfo(this.sim?.world),
        Sürüm: `v${__APP_VERSION__} · ${__BUILD_ID__}`,
        ...deviceInfo(r.renderer.domElement, r.renderer.getContext()),
      },
      r.chunkStats,
      this.settings.fps30,
    );
    this.menus.showReport(report.text, report.pass);
    this.renderOnce();
  }

  /** Settings > "Arayüzü düzenle": show the controls, drag / resize them. */
  private startLayoutEdit(): void {
    if (!this.editor || this.editor.isOpen) return;
    const hudWas = !this.hud.root.classList.contains('hidden');
    const back = this.menus.current;
    this.menus.show('none', true);
    this.hud.visible = true;
    this.editor.open(() => {
      this.hud.visible = hudWas;
      this.menus.show(back, true);
    });
  }

  /** HUD tab bar (R21): pause, then open the window. */
  private openTab(t: TabId): void {
    if (this.mode !== 'playing' || this.editor?.isOpen) return;
    this.pause();
    this.menus.openFromHud(t);
  }

  pause(): void {
    if (this.mode !== 'playing') return;
    this.mode = 'paused';
    this.loop.stop();
    this.input.enabled = false;
    this.dispatchStop();
    this.menus.show('pause');
    this.renderOnce();
  }

  resume(): void {
    if (this.mode !== 'paused' || !this.sim) return;
    this.menus.show('none');
    this.hud.visible = true;
    this.input.enabled = !this.stress;
    this.stress?.metrics.resetClock();
    this.perf.resetClock();
    this.renderer.dynRes.reset();
    this.mode = 'playing';
    this.loop.start();
  }

  toMainMenu(): void {
    this.saveNow(); // "Ana menü" -> "Oyna" continues right here
    this.loop?.stop();
    this.input && (this.input.enabled = false);
    this.hud && (this.hud.visible = false);
    this.sim = null;
    this.playerId = null;
    if (this.stress) {
      this.stress = null;
      this.hud?.setStress(null);
    }
    this.endBenchmark();
    this.mode = 'menu';
    this.renderer.showroom?.setLoadout(this.loadout);
    this.menus.show('main');
    this.startMenuLoop();
  }

  private onScreen(s: Screen): void {
    // Pause menu windows cover the top-left HUD: hide it there instead of letting it show through (Aşama 10).
    this.hud?.root.classList.toggle('under-window', s !== 'none' && s !== 'pause' && s !== 'dialog');
    const sr = this.renderer?.showroom;
    if (!sr) return;
    // Character preview stands to the right of the side panels.
    sr.screenX = s === 'golem' ? 0.72 : 0.66;
    this.renderer.resize();
  }

  // ------------------------------------------------------------------ loops

  /** Single entry point for commands. In multiplayer this would also send them to the server. */
  private dispatch(cmd: Command): void {
    this.sim?.enqueue(cmd);
  }

  private dispatchStop(): void {
    if (this.playerId !== null) this.sim?.enqueue({ type: 'MoveDir', entityId: this.playerId, x: 0, z: 0 });
    this.input.resetState();
  }

  private tick(): void {
    const sim = this.sim!;
    const t0 = this.stress ? performance.now() : 0;
    if (this.stress) this.stress.driver.tick(sim.world, (c) => this.dispatch(c));
    else this.input.update();
    sim.step();
    this.runTicks++;
    if (!this.stress) {
      this.playSec += 1 / TICK_RATE;
      if (autosaveDue(++this.autoTicks, TICK_RATE)) this.saveDirty = true; // periodic autosave (saves.json)
    }
    const world = sim.world;
    const t1 = this.stress ? performance.now() : 0;
    this.renderer.sync(world);
    this.renderer.handleEvents(world.events, world, this.playerId);
    if (this.stress) {
      this.tickSimMs += t1 - t0;
      this.tickAnimMs += performance.now() - t1;
    }
    const D = WORLD.death;
    for (const ev of world.events) {
      if (ev.type === 'playerDied') {
        this.input.enabled = false;
        this.respawnTimer = Math.round(TICK_RATE * deathRespawnAt(D));
        this.deathTicks = 0;
      }
      if (ev.type === 'levelUp' && ev.id === this.playerId) this.hud.showBanner(`Seviye ${ev.level}`, 'Can doldu · güç arttı');
      if (!this.stress) this.onSimEvent(ev);
      if (!this.stress && AUTOSAVE_EVENTS.has(ev.type)) this.saveDirty = true; // quest / village / trade / craft / rank / level: one write after the tick
      else if (ev.type === 'villageState' || ev.type === 'villageStage') this.onVillageEvent(ev); // bench `?village=repair`: the staged rebuild is what it measures
      if (ev.type === 'respawn' && ev.id === this.playerId) {
        this.input.enabled = !this.stress;
        this.renderer.snapCamera(); // the screen is black: no glide across the map
      }
    }
    this.checkVillage();
    if (this.respawnTimer > 0 && --this.respawnTimer === 0 && this.playerId !== null) {
      const at = this.sim ? respawnPoint(villageStateMap(this.sim.world)) : WORLD.respawn; // Aşama 15: outside an invaded village
      this.dispatch({ type: 'Respawn', entityId: this.playerId, x: at.x, z: at.z });
      this.respawnTimer = -1;
    }
    if (this.deathTicks >= 0 && ++this.deathTicks > TICK_RATE * (deathRespawnAt(D) + D.fadeIn)) {
      this.deathTicks = -1;
      this.hud.setFade(0, 0);
    }
  }

  /** Black fade of the death sequence from the ticks since death (smoothed with the tick alpha). */
  private updateDeathFade(alpha: number): void {
    if (this.deathTicks < 0) return;
    const D = WORLD.death;
    const t = (this.deathTicks + alpha) / TICK_RATE;
    const back = deathRespawnAt(D);
    let black: number;
    if (t < D.fadeOutAt) black = 0;
    else if (t < D.fadeOutAt + D.fadeOut) black = (t - D.fadeOutAt) / D.fadeOut;
    else if (t < back) black = 1;
    else black = Math.max(0, 1 - (t - back) / D.fadeIn);
    black = black * black * (3 - 2 * black); // smoothstep
    // The line shows once the screen is (nearly) black and leaves with the fade-in.
    this.hud.setFade(black, Math.max(0, Math.min(1, (black - 0.8) / 0.2)), D.text);
  }

  /** Living enemies in the simulation (camp streaming check). */
  private activeEnemies(): number {
    let n = 0;
    for (const e of this.sim?.world.entities.values() ?? []) if (e.kind === 'enemy' && e.deadTicks === 0) n++;
    return n;
  }

  /** Stress/benchmark: living enemies whose body (1 u above the ground) projects into the view. */
  private enemiesInView(): number {
    const w = this.sim?.world;
    if (!w) return 0;
    let n = 0;
    for (const e of w.entities.values()) {
      if (e.kind !== 'enemy' || e.deadTicks > 0) continue;
      if (this.renderer.screenOf(e.pos.x, TERRAIN.heightAt(e.pos.x, e.pos.z) + 1, e.pos.z, this.markPt)) n++;
    }
    return n;
  }

  private frame(alpha: number, dt: number): void {
    const th = this.stress ? performance.now() : 0;
    const now = performance.now();
    if (this.lastFrameAt > 0) this.traceRepairFrame(now - this.lastFrameAt);
    this.lastFrameAt = now;
    this.updateVillageView(dt);
    this.renderer.render(alpha, dt, this.playerId);
    this.updateDeathFade(alpha);
    this.updateHud(dt);
    this.renderer.updateDynRes(dt, this.settings.fps30 ? 30 : 60);
    const st = this.stress;
    if (st) {
      const r = this.renderer;
      const hudMs = performance.now() - th - r.prepMs - r.submitMs;
      st.metrics.frame(r.drawCalls, r.triangles, {
        sim: this.tickSimMs,
        anim: this.tickAnimMs + r.prepMs + Math.max(0, hudMs),
        submit: r.submitMs,
        res: r.dynRes.ratio,
        loads: r.chunkStats?.loads ?? 0,
        pending: r.chunkStats?.pending ?? 0,
      });
      st.metrics.enemiesInView(this.enemiesInView());
      st.metrics.activeEnemies(this.activeEnemies());
      st.metrics.corpses(this.renderer.views.corpsesDrawn);
      this.tickSimMs = this.tickAnimMs = 0;
      st.uiAcc += dt;
      if (st.uiAcc >= 0.25) {
        st.uiAcc = 0;
        const m = st.metrics;
        this.hud.setStress({
          title: this.bench ? 'BENCHMARK' : undefined,
          left: Math.max(0, this.runSeconds() - m.seconds),
          fps: m.instFps,
          avg: m.avgFps,
          min: m.minFps,
          hitches: m.hitches,
          quality: { low: 'Düşük', medium: 'Orta', high: 'Yüksek' }[this.settings.quality] + (this.settings.fps30 ? ' · 30 FPS sınırı' : ''),
          chunkMs: r.chunkStats?.attachMsMax ?? 0,
          chunkPending: r.chunkStats?.pending ?? 0,
        });
      }
      if (st.metrics.seconds >= this.runSeconds()) this.finishStress();
    }
    if (this.settings.showStats || DEBUG_ACTIVE) {
      this.perf.frame();
      this.statAcc += dt;
      if (this.statAcc >= 0.5) {
        const r = this.renderer;
        const w = this.perf.stats(this.perfWin);
        const c = r.chunkStats;
        const last = c?.log[c.log.length - 1];
        this.hud.stats.textContent =
          `FPS ${w.avgFps.toFixed(0)} ort · %1 düşük ${w.low1Fps.toFixed(0)}\n` +
          `kare ${w.avgMs.toFixed(1)} ms · en uzun ${w.maxMs.toFixed(0)}\n` +
          `${r.drawCalls} draw · ${(r.triangles / 1000).toFixed(1)}k üçgen\n` +
          `geo ${r.geometries} · tex ${r.textures}\n` +
          `chunk ${c?.loaded ?? 0} aktif · ${c?.pending ?? 0} bekleyen` +
          (last ? `\nson chunk ${last.totalMs.toFixed(0)} ms (w ${last.workerMs.toFixed(0)} · ekle ${last.attachMs.toFixed(1)})` : '') +
          (DEBUG_ACTIVE ? `\n${activeLine(this.sim?.world)}` : '');
        this.statAcc = 0;
      }
    }
    this.renderer.endFrame();
  }

  /** HUD reads (never writes) simulation state. */
  private updateHud(dt: number): void {
    const p = this.playerId !== null ? this.sim?.world.get(this.playerId) : undefined;
    this.hud.update(dt);
    if (!p) return;
    this.hud.setHp(p.hp, p.maxHp, dt);
    const level = p.level, xp = p.xp ?? 0;
    this.hud.setXp(level, xp, xpToNext(level));
    this.hud.setGold(p.gold ?? 0);
    if (!this.stress) {
      // Kept between runs of this session (saved to storage in step 3d).
      this.progress.level = level;
      this.progress.xp = xp;
      // Picked-up materials (the run's golem only gains them; crafting happens on the craft screen).
      // Full mirror (crafting at a station spends them in the sim too, so ids may disappear).
      this.mirrorGolem(p);
      this.updateInteract(p);
      if (this.saveDirty && this.mode === 'playing') this.saveNow();
      if (this.escortTalkPending && this.mode === 'playing' && this.sim) {
        const el = this.sim.world.interactables.find((i) => i.npc === 'elder');
        this.escortTalkPending = false;
        if (el) this.openDialog(el); // the short escort dialog (dialogs.json elder escort_intro)
      }
      if (this.questDirty) {
        this.questDirty = false;
        this.hud.setQuest(questSummary(p.quests, p.materials ?? {}, (id) => NPCS_BY_ID.get(id)?.name ?? id));
        for (const n of NPCS) this.npcMarks.set(n.id, npcMarker(n.id, p.quests, p.materials ?? {}));
        this.mapTarget = mapTargetOf(p.quests, p.materials ?? {});
      }
      this.updateMarkers(p.pos.x, p.pos.z);
      this.updateRoleLabel(p.pos.x, p.pos.z);
      this.updateNodeMarks(p.pos.x, p.pos.z);
      if (this.lootLog) this.logGround(dt);
    }
    const b = this.input.buttons;
    const d = p.dodge;
    b.set('dodge', { locked: false, cooldown: d.cooldownTicks / d.cooldownTotal, seconds: d.cooldownTicks / TICK_RATE });
    const a = p.attack;
    // Village safe zone without combat (5e): attack + skills faded (a press shows the warning).
    const blocked = combatBlockedAt(this.sim!.world.safeZones, p.pos.x, p.pos.z);
    b.set('attack', { locked: false, blocked, cooldown: a.cooldownTicks / a.cooldownTotal, seconds: 0 });
    // Four skills (skills.json order): cooldown sweep + seconds; locked below their level ("Sv N").
    for (let i = 0; i < 4; i++) {
      const s = p.skills[i];
      const def = s ? SKILLS_BY_ID.get(s.id) : undefined;
      const id = SKILL_BUTTONS[i];
      if (!s || !def) b.set(id, { locked: true, cooldown: 0, seconds: 0 });
      else if (p.level < def.unlockLevel) b.set(id, { locked: true, cooldown: 0, seconds: 0, lockText: `Sv ${def.unlockLevel}` });
      else b.set(id, { locked: false, blocked, cooldown: s.cooldownTicks / s.cooldownTotal, seconds: s.cooldownTicks / TICK_RATE });
    }
  }

  private renderOnce(): void {
    if (this.sim) this.renderer.render(1, 0, this.playerId);
    this.renderer.endFrame();
  }

  private startMenuLoop(): void {
    if (this.menuRaf) return;
    this.menuLast = performance.now();
    const step = (now: number) => {
      const dt = Math.min(0.1, (now - this.menuLast) / 1000);
      this.menuLast = now;
      if (this.mode === 'menu') this.renderer.renderShowroom(dt);
      this.menuRaf = requestAnimationFrame(step);
    };
    this.menuRaf = requestAnimationFrame(step);
  }

  private stopMenuLoop(): void {
    cancelAnimationFrame(this.menuRaf);
    this.menuRaf = 0;
  }

  /**
   * Drag on the main menu to spin the golem. Root cause of the old "does not turn on touch": the layer had touch-action: auto,
   * so Chrome took the touch for panning and fired pointercancel after the first pointermove (measured: down 1, move 1, cancel 1).
   * Fix: touch-action: none on the main screen (style.css) + pointer capture here.
   */
  private installShowroomDrag(): void {
    let id: number | null = null, lastX = 0;
    const el = document.getElementById('menus')!;
    el.addEventListener('pointerdown', (e) => {
      if (this.mode !== 'menu' || this.menus.current !== 'main' || (e.target as HTMLElement).closest('.side-panel, .panel, button')) return;
      id = e.pointerId;
      lastX = e.clientX;
      el.setPointerCapture(e.pointerId);
    });
    el.addEventListener('pointermove', (e) => {
      if (id !== e.pointerId) return;
      this.renderer.showroom?.rotateBy((e.clientX - lastX) * 0.012);
      lastX = e.clientX;
    });
    const up = (e: PointerEvent) => {
      if (id === e.pointerId) id = null;
    };
    el.addEventListener('pointerup', up);
    el.addEventListener('pointercancel', up);
  }

  /** Android back button. */
  private onBack(): void {
    if (this.editor?.isOpen) return this.editor.close();
    if (this.mode === 'playing') return this.pause();
    if (this.menus.goBack()) return;
    switch (this.menus.current) {
      case 'pause':
        this.resume();
        break;
      case 'station':
      case 'trade':
      case 'master':
        this.closeWindow();
        break;
      case 'intro':
        this.introDone();
        break;
      case 'dialog':
        this.closeDialog();
        break;
      case 'report':
        this.toMainMenu();
        break;
      case 'main':
        minimizeApp();
        break;
    }
  }
}

/** `?debugactive=1` line: active camps / living simulated enemies / dormant camps (+ limit). */
function activeLine(w: World | undefined): string {
  if (!w) return 'aktif kamp -';
  let enemies = 0;
  for (const e of w.entities.values()) if (e.kind === 'enemy' && e.deadTicks === 0) enemies++;
  const on = w.camps.filter((c) => c.active).length;
  return `aktif kamp ${on} · aktif yaratık ${enemies}/${ACTIVATION.maxActive} · uyuyan kamp ${w.camps.length - on}`;
}

/** Stress report line: static count and the cost of the collision pass per tick. */
function collisionInfo(w: World | undefined): string {
  const pr = w?.profile;
  if (!w || !pr || pr.ticks === 0) return '-';
  return `${w.statics?.count ?? 0} şekil · tick başına ort ${(pr.ms / pr.ticks).toFixed(3)} ms, en uzun ${pr.max.toFixed(2)} ms`;
}

/** Dev only: `?mats=N` gives N of every material (craft screen checks without farming; capped at the stack). */
function devMats(m: Materials): Materials {
  if (!import.meta.env.DEV) return m;
  const n = Number(new URLSearchParams(location.search).get('mats')) || 0;
  if (n > 0) for (const d of MATERIALS) addMaterial(m, d.id, n);
  return m;
}

/** Dev only: `?loot=N` fills the inventory with N limbs (golem screen checks without farming). */
function devLoot(inv: string[]): string[] {
  if (!import.meta.env.DEV) return inv;
  const n = Number(new URLSearchParams(location.search).get('loot')) || 0;
  for (let i = 0; i < n; i++) addToInventory(inv, LIMBS[(i * 7 + 3) % LIMBS.length].id);
  return inv;
}

/** Level and XP from the save; dev builds: `?lvl=3&xp=110` overrides it (device testing). */
function devProgress(save: SaveData | null): { level: number; xp: number } {
  const p = { level: save?.golem.level ?? 1, xp: save?.golem.xp ?? 0 };
  if (!import.meta.env.DEV) return p;
  const q = new URLSearchParams(location.search);
  if (q.has('lvl')) p.level = Math.max(1, Number(q.get('lvl')) || 1);
  if (q.has('xp')) p.xp = Math.max(0, Number(q.get('xp')) || 0);
  return p;
}

/**
 * `?village=` (dev / bench, Aşama 15): `repaired` = clear + start the repair 5 s into the run; `ruined` = start the
 * starting village invaded (raiders, fires; in the bench also the villagers drawn); `repair` (bench) = invaded, then
 * every stage of the repair during the run (`?repairsec=N` total, default 18) to measure the rebuild frames.
 */
const URLQ = new URLSearchParams(location.search);
const VILLAGE_PARAM = URLQ.get('village');
const VILLAGE_BENCH = VILLAGE_PARAM === 'ruined' || VILLAGE_PARAM === 'repair';
if (import.meta.env.DEV && VILLAGE_PARAM === 'repair' && VILLAGES[0].repair) VILLAGES[0].repair.totalSec = Number(URLQ.get('repairsec')) || 18;
function villageParam(saves: Record<string, VillageSave>): Record<string, VillageSave> {
  return VILLAGE_BENCH ? { ...saves, [VILLAGES[0].id]: { state: 'invaded', sec: 0 } } : saves;
}
const VILLAGE_ITEMS = (villageLayoutJson as unknown as { items: { x: number; z: number }[] }).items;
const round1 = (v: number) => Math.round(v * 10) / 10;

/** Map target (Aşama 15): the village of an active clear objective, else the camp of the missing delivery materials. */
function mapTargetOf(log: QuestLog | undefined, mats: Readonly<Materials>): { id: string; x: number; z: number } | null {
  for (const id in log?.q ?? {}) {
    if (log!.q[id].s !== 'active') continue;
    for (const o of QUESTS_BY_ID.get(id)?.objectives ?? []) {
      if (o.type !== 'clear') continue;
      const v = VILLAGES_BY_ID.get(o.village);
      if (v && questStatusOf(log, id, mats) === 'active') return { id: v.id, x: v.x, z: v.z };
    }
  }
  const camp = questTargetCamp(log, mats);
  const c = camp ? CAMPS.camps.find((k) => k.id === camp) : undefined;
  return c ? { id: c.id, x: c.x, z: c.z } : null;
}
