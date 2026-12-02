/** Fixed simulation rate. Rendering interpolates between ticks. */
export const TICK_RATE = 30;
export const DT = 1 / TICK_RATE;

/** Half-size of the playable arena (world units, square centered on origin). */
export const ARENA_HALF_SIZE = 40;

/** Dodge / dash tuning (will come from leg limbs later). */
export const DODGE = {
  speed: 16,
  durationTicks: 6, // 0.2 s
  cooldownTicks: 36, // 1.2 s
};
