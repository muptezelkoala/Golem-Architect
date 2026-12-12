import type { Command, TickCommand } from './commands';
import { World } from './World';

/**
 * Owns the World and a queue of tick-stamped commands. Local input schedules
 * commands for the next tick; in multiplayer a server/peer would do the same.
 */
export class Simulation {
  private queue: TickCommand[] = [];
  /** Commands executed in the last tick (handy for replays / debugging / netcode). */
  lastExecuted: Command[] = [];

  constructor(public world: World) {}

  enqueue(cmd: Command, tick = this.world.tick): void {
    this.queue.push({ tick, cmd });
  }

  step(): void {
    const t = this.world.tick;
    const cmds: Command[] = [];
    const later: TickCommand[] = [];
    for (const tc of this.queue) {
      if (tc.tick <= t) cmds.push(tc.cmd);
      else later.push(tc);
    }
    this.queue = later;
    this.world.step(cmds);
    this.lastExecuted = cmds;
  }
}
