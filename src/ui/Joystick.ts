/**
 * Floating virtual joystick. Touch anywhere inside its zone (left side of the
 * screen) and the stick appears under the thumb. Output: x = right, y = up,
 * each in -1..1, already dead-zoned.
 */
export class Joystick {
  readonly zone: HTMLElement;
  private base: HTMLElement;
  private knob: HTMLElement;
  private pointer: number | null = null;
  private cx = 0;
  private cy = 0;
  x = 0;
  y = 0;
  enabled = true;

  /** Knob travel radius in CSS px. */
  private readonly radius = 64;
  /** Fraction of the radius ignored around the center. */
  private readonly deadZone = 0.12;
  /** Fraction of the radius that already counts as full speed. */
  private readonly fullAt = 0.92;

  constructor(parent: HTMLElement) {
    parent.insertAdjacentHTML(
      'beforeend',
      `<div id="joy-zone"><div class="joy-base idle"><div class="joy-knob"></div></div></div>`,
    );
    this.zone = parent.querySelector('#joy-zone')!;
    this.base = this.zone.querySelector('.joy-base')!;
    this.knob = this.zone.querySelector('.joy-knob')!;
    this.zone.addEventListener('pointerdown', this.onDown);
    this.zone.addEventListener('pointermove', this.onMove);
    this.zone.addEventListener('pointerup', this.onUp);
    this.zone.addEventListener('pointercancel', this.onUp);
    this.zone.addEventListener('lostpointercapture', this.onUp);
  }

  private onDown = (e: PointerEvent): void => {
    if (!this.enabled || this.pointer !== null) return;
    e.preventDefault();
    this.pointer = e.pointerId;
    this.zone.setPointerCapture(e.pointerId);
    const r = this.zone.getBoundingClientRect();
    // Keep the whole base on screen.
    const m = this.radius + 8;
    this.cx = Math.min(Math.max(e.clientX, r.left + m), r.right - m);
    this.cy = Math.min(Math.max(e.clientY, r.top + m), r.bottom - m);
    this.base.style.left = `${this.cx - r.left}px`;
    this.base.style.top = `${this.cy - r.top}px`;
    this.base.classList.remove('idle');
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
        this.zone.releasePointerCapture(this.pointer);
      } catch {
        /* already released */
      }
    }
    this.pointer = null;
    this.x = this.y = 0;
    this.knob.style.transform = '';
    this.base.style.left = '';
    this.base.style.top = '';
    this.base.classList.add('idle');
  }

  private update(px: number, py: number): void {
    let dx = px - this.cx;
    let dy = py - this.cy;
    let d = Math.hypot(dx, dy);
    // Dynamic base: if the thumb wanders far past the rim, drag the base along
    // so direction changes stay responsive and control is never lost.
    const follow = this.radius * 1.35;
    if (d > follow) {
      const k = (d - follow) / d;
      this.cx += dx * k;
      this.cy += dy * k;
      const r = this.zone.getBoundingClientRect();
      this.base.style.left = `${this.cx - r.left}px`;
      this.base.style.top = `${this.cy - r.top}px`;
      dx = px - this.cx;
      dy = py - this.cy;
      d = Math.hypot(dx, dy);
    }
    const ux = d > 0 ? dx / d : 0;
    const uy = d > 0 ? dy / d : 0;
    // Distance is clamped to the rim BEFORE computing strength, so pushing
    // further never reduces speed (this was the "only left is fast" bug).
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
