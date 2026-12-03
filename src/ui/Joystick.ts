import type { Settings } from '../settings/Settings';

/** Base diameter as a fraction of the screen's short side, per size setting. */
const SIZE_FACTOR = { small: 0.18, medium: 0.22, large: 0.27 } as const;

/**
 * Fixed virtual joystick. The base never moves; only a touch that starts inside
 * the base ring activates it. Once active, the knob stays active even when the
 * finger leaves the ring (knob sits on the rim, direction follows the finger).
 * Output: x = right, y = up, each in -1..1, already dead-zoned.
 */
export class Joystick {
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

  constructor(
    parent: HTMLElement,
    private readonly settings: Pick<Settings, 'joystickSide' | 'joystickSize'>,
  ) {
    parent.insertAdjacentHTML('beforeend', `<div class="joy-base"><div class="joy-knob"></div></div>`);
    this.base = parent.querySelector('.joy-base:last-of-type')!;
    this.knob = this.base.querySelector('.joy-knob')!;
    this.base.addEventListener('pointerdown', this.onDown);
    this.base.addEventListener('pointermove', this.onMove);
    this.base.addEventListener('pointerup', this.onUp);
    this.base.addEventListener('pointercancel', this.onUp);
    this.base.addEventListener('lostpointercapture', this.onUp);
    window.addEventListener('resize', () => this.layout());
    this.layout();
  }

  /** Apply size + side from settings (call after they change / on resize). */
  layout(): void {
    const short = Math.min(window.innerWidth, window.innerHeight);
    const d = Math.round(short * (SIZE_FACTOR[this.settings.joystickSize] ?? SIZE_FACTOR.medium));
    const s = this.base.style;
    s.width = s.height = `${d}px`;
    this.radius = d / 2;
    const left = this.settings.joystickSide !== 'right';
    // Safe gap from the edges (notch / navigation bar) on top of the inset.
    const gap = `${Math.round(Math.max(16, short * 0.04))}px`;
    s.left = left ? `calc(var(--sa-left) + ${gap})` : 'auto';
    s.right = left ? 'auto' : `calc(var(--sa-right) + ${gap})`;
    s.bottom = `calc(var(--sa-bottom) + ${gap})`;
    this.knob.style.width = this.knob.style.height = `${Math.round(d * 0.44)}px`;
    this.knob.style.margin = `${-Math.round(d * 0.22)}px 0 0 ${-Math.round(d * 0.22)}px`;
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
