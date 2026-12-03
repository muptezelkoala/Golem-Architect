import type { Command } from '../sim/commands';
import type { EntityId } from '../sim/entity';
import { ActionButtons, type ActionId } from '../ui/ActionButtons';
import type { Settings } from '../settings/Settings';
import { Joystick } from '../ui/Joystick';
import { UiLayout, type UiId } from '../ui/UiLayout';

const INV_SQRT2 = Math.SQRT1_2;
/** sin of the isometric camera pitch (atan(1/√2) ≈ 35.26°), see IsoCamera. */
const ISO_PITCH_SIN = Math.sin(Math.atan(Math.SQRT1_2));

/**
 * Touch controls -> Commands. Left: fixed joystick. Right: action cluster.
 * The input layer never touches the World; it only emits commands.
 */
export class TouchInput {
  readonly joystick: Joystick;
  readonly buttons: ActionButtons;
  readonly layout: UiLayout;
  /** Every movable control, by layout id. */
  readonly elements = new Map<UiId, HTMLElement>();
  private lastX = 0;
  private lastZ = 0;

  constructor(
    parent: HTMLElement,
    private readonly emit: (cmd: Command) => void,
    private readonly controlled: () => EntityId | null,
    settings: Settings,
  ) {
    this.joystick = new Joystick(parent);
    this.layout = new UiLayout(settings);
    this.buttons = new ActionButtons(parent, (id) => this.onAction(id), {
      attack: 'attack',
      skill1: 'slam',
      skill2: 'rune',
      skill3: 'shield',
      skill4: 'core',
      dodge: 'dodge',
    });
    this.layout.register('joystick', this.joystick.el, (d) => this.joystick.setSize(d));
    this.elements.set('joystick', this.joystick.el);
    for (const [id, el] of this.buttons.elements) {
      this.layout.register(id, el);
      this.elements.set(id, el);
    }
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
   * Screen right = world (+1, -1)/√2, screen up = world (-1, -1)/√2 (foreshortened).
   */
  update(): void {
    const id = this.controlled();
    if (id === null) return;
    const jx = this.joystick.x;
    const jy = this.joystick.y;
    // Quantize so tiny finger jitter doesn't spam commands (matters for netcode).
    // Screen-space stick -> world direction (a pure rotation, so the length,
    // i.e. the speed, is the same for every direction).
    // The iso camera foreshortens the ground vertically by sin(pitch), so a
    // stick pointing 45° on screen needs a steeper world direction for the
    // golem to visibly move where the thumb points. Direction comes from the
    // un-foreshortened vector; speed (length) comes from the stick alone.
    const stick = Math.min(1, Math.hypot(jx, jy));
    const sy = jy / ISO_PITCH_SIN;
    let x = (jx - sy) * INV_SQRT2;
    let z = (-jx - sy) * INV_SQRT2;
    const len = Math.hypot(x, z);
    if (len > 0) {
      x = (x / len) * stick;
      z = (z / len) * stick;
    }
    const mag = Math.hypot(x, z);
    // Quantize the direction (to limit command spam) but keep the exact
    // magnitude, so quantization never changes speed per direction.
    if (mag > 0) {
      const ang = Math.round(Math.atan2(z, x) / (Math.PI / 64)) * (Math.PI / 64);
      const q = Math.round(mag * 100) / 100;
      x = Math.round(Math.cos(ang) * q * 1000) / 1000;
      z = Math.round(Math.sin(ang) * q * 1000) / 1000;
    }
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
