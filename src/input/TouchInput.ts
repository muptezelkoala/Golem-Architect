import type { Command } from '../sim/commands';
import type { EntityId } from '../sim/entity';
import { ActionButtons, type ActionId } from '../ui/ActionButtons';
import { Joystick } from '../ui/Joystick';

const INV_SQRT2 = Math.SQRT1_2;

/**
 * Touch controls -> Commands. Left: floating joystick. Right: action cluster.
 * The input layer never touches the World; it only emits commands.
 */
export class TouchInput {
  readonly joystick: Joystick;
  readonly buttons: ActionButtons;
  private lastX = 0;
  private lastZ = 0;

  constructor(
    parent: HTMLElement,
    private readonly emit: (cmd: Command) => void,
    private readonly controlled: () => EntityId | null,
  ) {
    this.joystick = new Joystick(parent);
    this.buttons = new ActionButtons(parent, (id) => this.onAction(id), {
      attack: 'attack',
      skill1: 'slam',
      skill2: 'rune',
      skill3: 'shield',
      skill4: 'core',
      dodge: 'dodge',
    });
  }

  set enabled(on: boolean) {
    this.joystick.enabled = on;
    this.buttons.enabled = on;
    if (!on) {
      this.joystick.release();
      this.buttons.releaseAll();
    }
  }

  /**
   * Once per simulation tick: convert the stick (screen space) into a world
   * direction for the isometric camera, and send it only when it changed.
   * Screen right = world (+1, -1)/√2, screen up = world (-1, -1)/√2.
   */
  update(): void {
    const id = this.controlled();
    if (id === null) return;
    const jx = this.joystick.x;
    const jy = this.joystick.y;
    // Quantize so tiny finger jitter doesn't spam commands (matters for netcode).
    const x = Math.round((jx - jy) * INV_SQRT2 * 20) / 20;
    const z = Math.round((-jx - jy) * INV_SQRT2 * 20) / 20;
    if (x !== this.lastX || z !== this.lastZ) {
      this.lastX = x;
      this.lastZ = z;
      this.emit({ type: 'MoveDir', entityId: id, x, z });
    }
    // Holding the attack button keeps swinging (the sim enforces the cooldown).
    if (this.buttons.isHeld('attack')) this.emit({ type: 'Attack', entityId: id, targetId: 0 });
  }

  /** Forget the last sent direction (new run). */
  resetState(): void {
    this.lastX = this.lastZ = 0;
  }

  private onAction(a: ActionId): void {
    const id = this.controlled();
    if (id === null) return;
    switch (a) {
      case 'dodge':
        this.emit({ type: 'Dodge', entityId: id });
        break;
      case 'attack':
        this.emit({ type: 'Attack', entityId: id, targetId: 0 });
        break;
      default:
        this.emit({ type: 'UseSkill', entityId: id, slot: Number(a.slice(5)) - 1 });
    }
  }
}
