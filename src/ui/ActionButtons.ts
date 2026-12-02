import { ICONS, type IconId } from './icons';

export type ActionId = 'attack' | 'skill1' | 'skill2' | 'skill3' | 'skill4' | 'dodge';

export interface ButtonState {
  /** 0 = ready, 1 = just used. */
  cooldown: number;
  /** Seconds left (shown as text when > 0). */
  seconds: number;
  locked: boolean;
}

interface Btn {
  el: HTMLElement;
  sweep: HTMLElement;
  label: HTMLElement;
  last: string;
  held: boolean;
}

/**
 * Right-hand thumb cluster: big attack button in the corner, four skills on an
 * arc around it, dodge on the inner side. Uses pointerdown (not click) so it
 * reacts instantly and works while the other thumb is on the joystick.
 */
export class ActionButtons {
  private buttons = new Map<ActionId, Btn>();
  enabled = true;

  constructor(parent: HTMLElement, onPress: (id: ActionId) => void, icons: Record<ActionId, IconId>) {
    // [id, centerX from right, centerY from bottom, size] in CSS px.
    const layout: [ActionId, number, number, number][] = [
      ['attack', 80, 80, 116],
      ['skill1', 204, 62, 72],
      ['skill2', 188, 160, 72],
      ['skill3', 124, 226, 72],
      ['skill4', 36, 236, 72],
      ['dodge', 306, 70, 80],
    ];
    const box = document.createElement('div');
    box.id = 'actions';
    for (const [id, right, bottom, size] of layout) {
      const el = document.createElement('div');
      el.className = `act act-${id}`;
      el.style.width = el.style.height = `${size}px`;
      el.style.right = `${right - size / 2}px`;
      el.style.bottom = `${bottom - size / 2}px`;
      el.innerHTML = `<span class="icon">${ICONS[icons[id]]}</span><div class="sweep"></div><span class="cd"></span><span class="lock">${ICONS.lock}</span>`;
      const b: Btn = { el, sweep: el.querySelector('.sweep')!, label: el.querySelector('.cd')!, last: '', held: false };
      el.addEventListener('pointerdown', (e) => {
        e.preventDefault();
        if (!this.enabled || el.classList.contains('locked')) return;
        el.setPointerCapture(e.pointerId);
        el.classList.add('pressed');
        b.held = true;
        onPress(id);
      });
      const up = () => {
        el.classList.remove('pressed');
        b.held = false;
      };
      el.addEventListener('pointerup', up);
      el.addEventListener('pointercancel', up);
      el.addEventListener('lostpointercapture', up);
      box.appendChild(el);
      this.buttons.set(id, b);
    }
    parent.appendChild(box);
  }

  /** True while the thumb stays on the button (attack auto-repeats). */
  isHeld(id: ActionId): boolean {
    return this.enabled && !!this.buttons.get(id)?.held;
  }

  releaseAll(): void {
    for (const b of this.buttons.values()) {
      b.held = false;
      b.el.classList.remove('pressed');
    }
  }

  /** Cheap per-frame update; only touches the DOM when something changed. */
  set(id: ActionId, s: ButtonState): void {
    const b = this.buttons.get(id)!;
    const key = `${s.locked}|${s.cooldown.toFixed(2)}|${s.seconds.toFixed(1)}`;
    if (key === b.last) return;
    const wasCooling = b.el.classList.contains('cooling');
    b.last = key;
    b.el.classList.toggle('locked', s.locked);
    b.el.classList.toggle('cooling', s.cooldown > 0);
    b.sweep.style.setProperty('--cd', String(s.cooldown));
    b.label.textContent =
      s.seconds > 0.05 && s.cooldown > 0 ? (s.seconds < 1 ? s.seconds.toFixed(1) : String(Math.ceil(s.seconds))) : '';
    // Little "ready" pop when a cooldown finishes.
    if (wasCooling && s.cooldown === 0) {
      b.el.classList.remove('ready');
      void b.el.offsetWidth;
      b.el.classList.add('ready');
    }
  }
}
