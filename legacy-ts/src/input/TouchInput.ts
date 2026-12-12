import { SKILLS } from '../sim/data';
import type { IconId } from '../ui/icons';
import type { Command } from '../sim/commands';
import type { EntityId } from '../sim/entity';
import { ActionButtons, type ActionId } from '../ui/ActionButtons';
import type { Settings } from '../settings/Settings';
import { Joystick } from '../ui/Joystick';
import { UiLayout, type UiId } from '../ui/UiLayout';

const INV_SQRT2 = Math.SQRT1_2;
/** sin of the isometric camera pitch (atan(1/√2) ≈ 35.26°), see IsoCamera. */
const ISO_PITCH_SIN = Math.sin(Math.atan(Math.SQRT1_2));
/** Screen speed as a fraction of the old horizontal speed; same in every direction. */
const ISO_SCREEN_SPEED = 0.8;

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
      // Button icons from skills.json (Aşama 13: R7 skills).
      skill1: (SKILLS[0]?.icon ?? 'slam') as IconId,
      skill2: (SKILLS[1]?.icon ?? 'rune') as IconId,
      skill3: (SKILLS[2]?.icon ?? 'shield') as IconId,
      skill4: (SKILLS[3]?.icon ?? 'core') as IconId,
      dodge: 'dodge',
    });
    this.layout.register('joystick', this.joystick.el, (d) => this.joystick.setSize(d));
    this.elements.set('joystick', this.joystick.el);
    for (const [id, el] of this.buttons.elements) {
      this.layout.register(id, el);
      this.elements.set(id, el);
    }
  }

  get enabled(): boolean {
    return this.buttons.enabled;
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
    // Stick (screen space) -> world velocity so the golem moves at the SAME
    // speed on screen in every direction. The iso camera foreshortens the
    // ground vertically by sin(pitch), so world speed must grow toward the
    // screen-vertical axes (up to 1/sin(pitch) = 1.73x). Overall scale
    // ISO_SCREEN_SPEED keeps the world speed range sane (0.8x .. 1.39x).
    const stick = Math.min(1, Math.hypot(jx, jy));
    let x = 0;
    let z = 0;
    if (stick > 0) {
      const sy = jy / ISO_PITCH_SIN;
      const wx = (jx - sy) * INV_SQRT2;
      const wz = (-jx - sy) * INV_SQRT2;
      const k = (stick * ISO_SCREEN_SPEED) / Math.hypot(jx, jy);
      x = wx * k;
      z = wz * k;
      // Quantize the direction (to limit command spam), keep exact magnitude.
      const mag = Math.hypot(x, z);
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
