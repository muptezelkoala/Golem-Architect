/**
 * Fixed virtual joystick (placed by UiLayout). The base never moves; only a touch that starts inside
 * the base ring activates it. Once active, the knob stays active even when the
 * finger leaves the ring (knob sits on the rim, direction follows the finger).
 * Output: x = right, y = up, each in -1..1, already dead-zoned.
 */
export class Joystick {
  readonly el: HTMLElement;
  private base: HTMLElement;
  private knob: HTMLElement;
  private pointer: number | null = null;
  private cx = 0;
  private cy = 0;
  private radius = 64;
  x = 0;
  y = 0;
  enabled = true;

  /** Fraction of the radius ignored around the center. */
  private readonly deadZone = 0.12;
  /** Fraction of the radius that already counts as full speed. */
  private readonly fullAt = 0.92;

  constructor(parent: HTMLElement) {
    parent.insertAdjacentHTML('beforeend', `<div class="joy-base"><div class="joy-knob"></div></div>`);
    this.base = parent.querySelector('.joy-base:last-of-type')!;
    this.el = this.base;
    this.knob = this.base.querySelector('.joy-knob')!;
    this.base.addEventListener('pointerdown', this.onDown);
    this.base.addEventListener('pointermove', this.onMove);
    this.base.addEventListener('pointerup', this.onUp);
    this.base.addEventListener('pointercancel', this.onUp);
    this.base.addEventListener('lostpointercapture', this.onUp);
  }

  /** Called by UiLayout whenever the base diameter changes. */
  setSize(d: number): void {
    this.radius = d / 2;
    const k = Math.round(d * 0.44);
    this.knob.style.width = this.knob.style.height = `${k}px`;
    this.knob.style.margin = `${-k / 2}px 0 0 ${-k / 2}px`;
  }

  private onDown = (e: PointerEvent): void => {
    if (!this.enabled || this.pointer !== null) return;
    e.preventDefault();
    this.pointer = e.pointerId;
    this.base.setPointerCapture(e.pointerId);
    const r = this.base.getBoundingClientRect();
    this.cx = r.left + r.width / 2;
    this.cy = r.top + r.height / 2;
    this.radius = r.width / 2;
    this.base.classList.add('active');
    this.update(e.clientX, e.clientY);
  };

  private onMove = (e: PointerEvent): void => {
    if (e.pointerId !== this.pointer) return;
    e.preventDefault();
    this.update(e.clientX, e.clientY);
  };

  private onUp = (e: PointerEvent): void => {
    if (e.pointerId !== this.pointer) return;
    this.release();
  };

  release(): void {
    if (this.pointer !== null) {
      try {
        this.base.releasePointerCapture(this.pointer);
      } catch {
        /* already released */
      }
    }
    this.pointer = null;
    this.x = this.y = 0;
    this.knob.style.transform = '';
    this.base.classList.remove('active');
  }

  private update(px: number, py: number): void {
    const dx = px - this.cx;
    const dy = py - this.cy;
    const d = Math.hypot(dx, dy);
    const ux = d > 0 ? dx / d : 0;
    const uy = d > 0 ? dy / d : 0;
    // Distance is clamped to the rim BEFORE computing strength, so pushing
    // further never reduces speed.
    const reach = Math.min(d, this.radius);
    this.knob.style.transform = `translate(${ux * reach}px, ${uy * reach}px)`;
    const m = reach / this.radius;
    if (m < this.deadZone) {
      this.x = this.y = 0;
      return;
    }
    // Linear between dead zone and (almost) the rim; same max in every direction.
    const mag = Math.min((m - this.deadZone) / (this.fullAt - this.deadZone), 1);
    this.x = ux * mag;
    this.y = -uy * mag;
  }
}
