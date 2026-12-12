// Autosave trigger (Aşama 20), pure so tests can check it without the game.
// ONE fixed auto slot, overwritten. Triggers: entering a village and the app going to the background (Game.saveNow).
// The 60 s timer and the event triggers (quest, trade, craft ...) are gone.
import { SAVE_CFG } from './slots';

/** A village-entry autosave is due when none was written yet or the cooldown (saves.json villageCooldownSec, play seconds) passed. */
export const villageSaveDue = (lastAtSec: number, nowSec: number, cooldownSec = SAVE_CFG.villageCooldownSec): boolean => nowSec - lastAtSec >= cooldownSec;
