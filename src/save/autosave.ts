// Autosave triggers (Aşama 19), pure so tests can check them without the game.
import { SAVE_CFG } from './slots';

/** Sim events that request a save: quest progress/completion, village state / repair stage, trade, craft, rank-up, level-up. */
export const AUTOSAVE_EVENTS: ReadonlySet<string> = new Set(['quest', 'villageState', 'villageStage', 'trade', 'rankUp', 'crafted', 'levelUp']);
/** Periodic autosave: every `autoSaveSec` (saves.json) of play, in sim ticks. */
export const autosaveTicks = (tickRate: number): number => Math.max(1, Math.round(SAVE_CFG.autoSaveSec * tickRate));
/** `true` when `ticksSinceSave` reached the interval. */
export const autosaveDue = (ticksSinceSave: number, tickRate: number): boolean => ticksSinceSave >= autosaveTicks(tickRate);
