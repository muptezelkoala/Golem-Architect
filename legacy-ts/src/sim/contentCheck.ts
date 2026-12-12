import { VILLAGE_PROGRESS, DIALOGS, ENEMIES, LIMBS_BY_ID, MATERIALS_BY_ID, NPCS, QUESTS, VILLAGES_BY_ID, type DialogAction, type DialogCond, type DialogDef, type NpcDef, type QuestDef } from './data';

/**
 * Checks of the hand-edited quest / dialog / NPC data (5e). Returns readable
 * errors (empty = fine); used by the tests, so a typo in an id or a broken
 * objective fails `npm test` instead of a dialog in the game.
 */
const OBJ_TYPES = ['kill', 'collect', 'deliver', 'craft', 'reach', 'clear'];
const STATES = ['none', 'active', 'ready', 'done'];

export function checkQuests(quests: readonly QuestDef[] = QUESTS, npcs: readonly NpcDef[] = NPCS): string[] {
  const err: string[] = [];
  const ids = new Set<string>();
  const npcIds = new Set(npcs.map((n) => n.id));
  const mat = (q: string, m: string) => MATERIALS_BY_ID.has(m) || err.push(`${q}: unknown material '${m}'`);
  for (const q of quests) {
    if (!q.id || ids.has(q.id)) err.push(`quest id missing or repeated: '${q.id}'`);
    ids.add(q.id);
    if (!q.name) err.push(`${q.id}: no name`);
    if (q.giver && !npcIds.has(q.giver)) err.push(`${q.id}: unknown giver '${q.giver}'`);
    if (q.turnIn && !npcIds.has(q.turnIn)) err.push(`${q.id}: unknown turnIn '${q.turnIn}'`);
    if (!Array.isArray(q.objectives) || q.objectives.length === 0) err.push(`${q.id}: no objectives`);
    for (const o of q.objectives ?? []) {
      if (!OBJ_TYPES.includes(o.type)) {
        err.push(`${q.id}: unknown objective type '${(o as { type: string }).type}'`);
        continue;
      }
      if ('count' in o && !(Number.isInteger(o.count) && o.count > 0)) err.push(`${q.id}: ${o.type} count must be a positive integer`);
      if (o.type === 'kill' && o.enemy !== null && !ENEMIES[o.enemy]) err.push(`${q.id}: unknown enemy '${o.enemy}'`);
      if (o.type === 'collect') mat(q.id, o.material);
      if (o.type === 'deliver') {
        const e = Object.entries(o.materials ?? {});
        if (e.length === 0) err.push(`${q.id}: deliver without materials`);
        for (const [m, n] of e) {
          mat(q.id, m);
          if (!(Number.isInteger(n) && n > 0)) err.push(`${q.id}: deliver ${m} amount must be a positive integer`);
        }
      }
      if (o.type === 'craft' && o.limb !== null && !LIMBS_BY_ID.has(o.limb)) err.push(`${q.id}: unknown limb '${o.limb}'`);
      if (o.type === 'clear' && !VILLAGES_BY_ID.get(o.village)?.raiders) err.push(`${q.id}: clear needs a village with raiders`);
      if (o.type === 'reach' && !(o.r > 0 && (o.village ? VILLAGES_BY_ID.has(o.village) : Number.isFinite(o.x) && Number.isFinite(o.z)))) err.push(`${q.id}: reach needs r > 0 and a known village or x/z`);
    }
    for (const m of Object.keys(q.rewards?.materials ?? {})) mat(q.id, m);
    const v = q.rewards?.village;
    if (v && (!VILLAGES_BY_ID.has(v.id) || v.action !== 'repair')) err.push(`${q.id}: bad village reward`);
  }
  for (const q of quests) if (q.next && !ids.has(q.next)) err.push(`${q.id}: unknown next quest '${q.next}'`);
  return err;
}

export function checkDialogs(dialogs: readonly DialogDef[] = DIALOGS, quests: readonly QuestDef[] = QUESTS, npcs: readonly NpcDef[] = NPCS): string[] {
  const err: string[] = [];
  const qids = new Set(quests.map((q) => q.id));
  const dids = new Set(dialogs.map((d) => d.id));
  const cond = (where: string, c: DialogCond) => {
    if ('village' in c) {
      if (!VILLAGES_BY_ID.has(c.village)) err.push(`${where}: unknown village '${c.village}'`);
      if (!Array.isArray(c.is) || c.is.length === 0 || !c.is.every((s) => VILLAGE_PROGRESS.includes(s))) err.push(`${where}: bad village states`);
    } else if ('quest' in c) {
      if (!qids.has(c.quest)) err.push(`${where}: unknown quest '${c.quest}'`);
      if (!STATES.includes(c.is)) err.push(`${where}: unknown quest state '${c.is}'`);
    } else if ('hasMaterials' in c) {
      for (const m of Object.keys(c.hasMaterials)) if (!MATERIALS_BY_ID.has(m)) err.push(`${where}: unknown material '${m}'`);
    } else if ('canDeliver' in c) {
      if (!qids.has(c.canDeliver)) err.push(`${where}: unknown quest '${c.canDeliver}'`);
    } else if (!('flag' in c) || typeof c.set !== 'boolean') err.push(`${where}: unknown condition ${JSON.stringify(c)}`);
  };
  const action = (where: string, a: DialogAction) => {
    const id = 'startQuest' in a ? a.startQuest : 'completeQuest' in a ? a.completeQuest : 'deliver' in a ? a.deliver : undefined;
    if (id !== undefined) {
      if (!qids.has(id)) err.push(`${where}: unknown quest '${id}'`);
    } else if ('open' in a) {
      if (!['craft', 'trade', 'master'].includes(a.open)) err.push(`${where}: unknown window '${a.open}'`);
    } else if (!('setFlag' in a) || !a.setFlag) err.push(`${where}: unknown action ${JSON.stringify(a)}`);
  };
  for (const d of dialogs) {
    const has = (id: string | null) => id === null || id in d.nodes;
    if (!(d.start in d.nodes)) err.push(`${d.id}: start node '${d.start}' missing`);
    for (const [nid, n] of Object.entries(d.nodes)) {
      const w = `${d.id}.${nid}`;
      if (!n.next && !n.text) err.push(`${w}: no text`);
      if (!n.next && !(n.choices && n.choices.length)) err.push(`${w}: no choices`);
      for (const r of n.next ?? []) {
        if (!has(r.goto)) err.push(`${w}: goto '${r.goto}' missing`);
        for (const c of r.if ?? []) cond(w, c);
      }
      for (const c of n.choices ?? []) {
        if (!c.text) err.push(`${w}: choice without text`);
        if (c.goto !== null && !has(c.goto)) err.push(`${w}: goto '${c.goto}' missing`);
        for (const x of c.if ?? []) cond(w, x);
        for (const a of c.actions ?? []) action(w, a);
      }
    }
  }
  for (const n of npcs) {
    if (!dids.has(n.dialog)) err.push(`npc ${n.id}: unknown dialog '${n.dialog}'`);
    if (!VILLAGES_BY_ID.has(n.village)) err.push(`npc ${n.id}: unknown village '${n.village}'`);
    if (n.unlock && !VILLAGE_PROGRESS.includes(n.unlock.state)) err.push(`npc ${n.id}: bad unlock state '${n.unlock.state}'`);
    if (n.from && !VILLAGES_BY_ID.get(n.village)?.buildings?.[n.from.house]) err.push(`npc ${n.id}: unknown house ${n.from.house}`);
  }
  return err;
}
