import type { Command } from '../sim/commands';
import type { EntityId } from '../sim/entity';
import type { Vec2 } from '../sim/math';

export interface InputDeps {
  element: HTMLElement;
  screenToGround(clientX: number, clientY: number): Vec2 | null;
  /** Where commands go. Locally the Simulation; later a network client. */
  emit(cmd: Command): void;
  /** Visual feedback only (does not affect game state). */
  onMoveFeedback?(p: Vec2): void;
  getControlledId(): EntityId | null;
}

/** Minimum distance before a held pointer issues a new MoveTo. */
const RETARGET_EPSILON = 0.15;

/**
 * Turns raw device input into Commands.
 *  - Touch / pen: tap ground to walk, hold to keep following the finger.
 *  - Mouse: right button does the same (Diablo-style). Context menu suppressed.
 * The controller never touches the World directly.
 */
export class InputController {
  private activePointer: number | null = null;
  private screenX = 0;
  private screenY = 0;
  private lastTarget: Vec2 | null = null;
  enabled = true;

  constructor(private readonly d: InputDeps) {
    const el = d.element;
    el.addEventListener('pointerdown', this.onDown, { passive: false });
    el.addEventListener('pointermove', this.onMove, { passive: false });
    el.addEventListener('pointerup', this.onUp);
    el.addEventListener('pointercancel', this.onUp);
    el.addEventListener('lostpointercapture', this.onUp);
    el.addEventListener('contextmenu', (e) => e.preventDefault());
  }

  private isMoveButton(e: PointerEvent): boolean {
    if (e.pointerType === 'mouse') return e.button === 2;
    return e.isPrimary;
  }

  private onDown = (e: PointerEvent): void => {
    if (!this.enabled || this.activePointer !== null || !this.isMoveButton(e)) return;
    e.preventDefault();
    this.activePointer = e.pointerId;
    this.d.element.setPointerCapture(e.pointerId);
    this.screenX = e.clientX;
    this.screenY = e.clientY;
    this.lastTarget = null;
    this.issueMove(true);
  };

  private onMove = (e: PointerEvent): void => {
    if (e.pointerId !== this.activePointer) return;
    e.preventDefault();
    this.screenX = e.clientX;
    this.screenY = e.clientY;
  };

  private onUp = (e: PointerEvent): void => {
    if (e.pointerId !== this.activePointer) return;
    this.activePointer = null;
    this.lastTarget = null;
  };

  /** Drop any held pointer (e.g. when the game pauses). */
  cancel(): void {
    if (this.activePointer !== null) {
      try {
        this.d.element.releasePointerCapture(this.activePointer);
      } catch {
        /* already released */
      }
    }
    this.activePointer = null;
    this.lastTarget = null;
  }

  /**
   * Called once per simulation tick. While the pointer is held the ground point
   * under it changes even if the finger stays still (camera follows the golem),
   * so we re-sample every tick.
   */
  update(): void {
    if (this.activePointer !== null && this.enabled) this.issueMove(false);
  }

  private issueMove(feedback: boolean): void {
    const id = this.d.getControlledId();
    if (id === null) return;
    const p = this.d.screenToGround(this.screenX, this.screenY);
    if (!p) return;
    if (this.lastTarget) {
      const dx = p.x - this.lastTarget.x;
      const dz = p.z - this.lastTarget.z;
      if (dx * dx + dz * dz < RETARGET_EPSILON * RETARGET_EPSILON) return;
    }
    this.lastTarget = p;
    this.d.emit({ type: 'MoveTo', entityId: id, x: p.x, z: p.z });
    if (feedback) this.d.onMoveFeedback?.(p);
  }
}
