// Save slots (Aşama 19): 1 auto + N manual (src/data/saves.json). Pure functions over a SaveStorage (tested with a memory store).
// Boot rule: sessionStorage "golem.boot" = a slot id (load that one) | "new" (fresh game) | absent (the newest slot).
import savesJson from '../data/saves.json';
import { localStore, parseSave, type SaveData, type SaveStorage } from './save';

export const LEGACY_KEY = 'golem.save';
export const AUTO = 'auto';
export const SAVE_CFG = savesJson as { manualSlots: number; villageCooldownSec: number };
export const SLOT_IDS: string[] = [AUTO, ...Array.from({ length: SAVE_CFG.manualSlots }, (_, i) => String(i + 1))];
export type SlotId = string;
export const slotKey = (id: SlotId): string => `golem.save.slot.${id}`;
export const isSlot = (id: unknown): id is SlotId => typeof id === 'string' && SLOT_IDS.includes(id);

export interface SlotSummary {
  level: number;
  playSec: number;
  savedAt: string;
  /** invaded | cleared | repairing | repaired (the first village). */
  village: string;
}
export interface SlotEntry {
  id: SlotId;
  data: SaveData | null;
  summary: SlotSummary | null;
}

export function summaryOf(d: SaveData): SlotSummary {
  const first = Object.values(d.world.villages)[0];
  return { level: d.golem.level, playSec: d.playSec, savedAt: d.savedAt, village: first?.state ?? 'invaded' };
}

/** One-time move of the old single save file to the auto slot (the old key is removed once copied). */
export function migrateLegacy(store: SaveStorage = localStore): boolean {
  const raw = store.read(LEGACY_KEY);
  if (raw === null) return false;
  const d = parseSave(raw);
  if (d && store.read(slotKey(AUTO)) === null) store.write(slotKey(AUTO), JSON.stringify(d));
  store.remove?.(LEGACY_KEY);
  return !!d;
}

export const readSlot = (id: SlotId, store: SaveStorage = localStore): SaveData | null => (isSlot(id) ? parseSave(store.read(slotKey(id))) : null);
export function writeSlot(id: SlotId, data: SaveData, store: SaveStorage = localStore): void {
  if (isSlot(id)) store.write(slotKey(id), JSON.stringify(data));
}
/** Manual save (Aşama 20): writes ONLY the chosen manual slot (never the auto slot, which is the game's own). */
export function saveManual(id: SlotId, data: SaveData, store: SaveStorage = localStore): boolean {
  if (!isSlot(id) || id === AUTO) return false;
  store.write(slotKey(id), JSON.stringify(data));
  return true;
}
export function deleteSlot(id: SlotId, store: SaveStorage = localStore): void {
  if (isSlot(id)) store.remove?.(slotKey(id));
}
export function listSlots(store: SaveStorage = localStore): SlotEntry[] {
  migrateLegacy(store);
  return SLOT_IDS.map((id) => {
    const data = readSlot(id, store);
    return { id, data, summary: data ? summaryOf(data) : null };
  });
}
/** The slot with the newest save time (auto wins ties), or null. */
export function latestSlot(store: SaveStorage = localStore): SlotEntry | null {
  let best: SlotEntry | null = null;
  for (const e of listSlots(store)) if (e.data && (!best || e.data.savedAt > best.data!.savedAt)) best = e;
  return best;
}

/** What the game boots with: the chosen slot, nothing (new game) or the newest slot. */
export function bootSave(boot: string | null, store: SaveStorage = localStore): SaveData | null {
  if (boot === 'new') return null;
  if (boot && isSlot(boot)) return readSlot(boot, store) ?? latestSlot(store)?.data ?? null;
  return latestSlot(store)?.data ?? null;
}

export const fmtPlay = (sec: number): string => `${Math.floor(sec / 3600)}s ${String(Math.floor((sec % 3600) / 60)).padStart(2, '0')}d`;
export const VILLAGE_LABEL: Record<string, string> = { invaded: 'Köy yağmacılarda', cleared: 'Köy temizlendi', repairing: 'Köy onarılıyor', repaired: 'Köy onarıldı' };
