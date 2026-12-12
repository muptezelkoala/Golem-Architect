/**
 * Speech bubble layer (R2/R3, Aşama 15): a fixed pool of DOM nodes (zero draw
 * calls), moved with transforms; text written only when it changes.
 */
export class Bubbles {
  private readonly els: HTMLElement[] = [];
  private readonly shown: string[] = [];

  constructor(parent: HTMLElement, max: number) {
    const root = document.createElement('div');
    root.id = 'bubbles';
    parent.appendChild(root);
    for (let i = 0; i < max; i++) {
      const el = document.createElement('div');
      el.className = 'bubble';
      el.hidden = true;
      root.appendChild(el);
      this.els.push(el);
      this.shown.push('');
    }
  }

  /** Show `items` (text + screen position in CSS px); the rest of the pool is hidden. */
  set(items: readonly { text: string; sx: number; sy: number }[]): void {
    for (let i = 0; i < this.els.length; i++) {
      const el = this.els[i], it = items[i];
      if (!it) {
        if (!el.hidden) el.hidden = true;
        continue;
      }
      if (el.hidden) el.hidden = false;
      if (this.shown[i] !== it.text) el.textContent = this.shown[i] = it.text;
      el.style.transform = `translate(${Math.round(it.sx)}px, ${Math.round(it.sy)}px) translate(-50%, -100%)`;
    }
  }

  hide(): void {
    this.set([]);
  }
}
