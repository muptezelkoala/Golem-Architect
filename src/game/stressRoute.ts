// Pure data (no DOM): the stress-test bot's patrol over the terrain.

/** Stress world half size (sim clamp and baked layout `meadow_stress`). */
export const STRESS_HALF = 100;

/**
 * Patrol loop over the 2b terrain (all inside |x|,|z| <= 100, all on dry
 * ground): village -> north road -> wooden bridge over the brook -> back ->
 * east road -> cross-country over the hills -> south road -> west road ->
 * home. Hills, roads, the bank and the bridge are all in view, and the golem
 * keeps crossing into unloaded chunks.
 */
export const STRESS_ROUTE: [number, number][] = [
  [17, -17], [14, -34], [19, -50], [22, -58], [20, -66], [14, -76], [20, -92], [14, -76], [22, -58], [17, -44], [17, -17],
  [28, -17.3], [40, -20], [56, -11], [74, -18], [92, -8], [80, 18], [56, 46], [30, 62], [2, 52], [-8, 32], [-10, 12], [0, 0],
  [-14, -3], [-30, 6], [-52, -4], [-74, 8], [-60, 34], [-34, 40], [-12, 22], [0, 0],
];
