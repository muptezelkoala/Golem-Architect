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
  private readonly deadZone = 0.15;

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
    const d = Math.hypot(dx, dy);
    if (d > this.radius) {
      dx = (dx / d) * this.radius;
      dy = (dy / d) * this.radius;
    }
    this.knob.style.transform = `translate(${dx}px, ${dy}px)`;
    const m = Math.min(d / this.radius, 1);
    if (m < this.deadZone) {
      this.x = this.y = 0;
      return;
    }
    // Rescale past the dead zone; near the rim counts as full speed.
    const k = Math.min((m - this.deadZone) / (0.85 - this.deadZone), 1) / (d || 1);
    this.x = dx * k;
    this.y = -dy * k;
  }
}
