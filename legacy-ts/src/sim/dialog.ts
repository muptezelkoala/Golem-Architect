import { VILLAGES_BY_ID, type VillageProgress } from './data';
import type { DialogChoice, DialogCond, DialogDef, DialogNode } from './data';
import type { Materials } from './inventory';
import { canDeliver, hasMaterials, questStatus, type QuestLog } from './quests';

/**
 * Dialog trees (5e, dialogs.json): pure reading of conditions and routing. The
 * actions of a picked choice go to the sim as commands (see World 'Dialog').
 */

export interface DialogCtx {
  log: QuestLog | undefined;
  mats: Readonly<Materials>;
  /** Aşama 15: village states (missing = each village's default). */
  villages?: Readonly<Record<string, VillageProgress>>;
}

export function condOk(c: DialogCond, ctx: DialogCtx): boolean {
  if ('village' in c) return c.is.includes(ctx.villages?.[c.village] ?? VILLAGES_BY_ID.get(c.village)?.defaultState ?? 'repaired');
  if ('quest' in c) return questStatus(ctx.log, c.quest, ctx.mats) === c.is;
  if ('hasMaterials' in c) return hasMaterials(ctx.mats, c.hasMaterials);
  if ('canDeliver' in c) return canDeliver(ctx.log, c.canDeliver, ctx.mats);
  return (ctx.log?.flags.includes(c.flag) ?? false) === c.set;
}

export const allOk = (cs: readonly DialogCond[] | undefined, ctx: DialogCtx): boolean => !cs || cs.every((c) => condOk(c, ctx));

/** Node to show for `id`: follows routing nodes (`next`, first match). null = nothing to show. */
export function resolveNode(d: DialogDef, id: string | null, ctx: DialogCtx): { id: string; node: DialogNode } | null {
  for (let hop = 0; id && hop < 16; hop++) {
    const node = d.nodes[id];
    if (!node) return null;
    if (!node.next) return { id, node };
    id = node.next.find((n) => allOk(n.if, ctx))?.goto ?? null;
  }
  return null;
}

/** Choices whose conditions hold, with their index in the node. */
export function visibleChoices(node: DialogNode, ctx: DialogCtx): { choice: DialogChoice; index: number }[] {
  return (node.choices ?? []).map((choice, index) => ({ choice, index })).filter((c) => allOk(c.choice.if, ctx));
}
