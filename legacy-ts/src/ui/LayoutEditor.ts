import { OPACITY_MIN, SCALE_MAX, SCALE_MIN, UI_IDS, UI_NAMES, type UiId, type UiLayout } from './UiLayout';

/** Edit mode: drag any control, set its size / opacity, reset, done. */
export class LayoutEditor {
  private panel: HTMLElement;
  private name: HTMLElement;
  private size: HTMLInputElement;
  private opacity: HTMLInputElement;
  private sizeVal: HTMLElement;
  private opVal: HTMLElement;
  private selected: UiId = 'joystick';
  private open_ = false;
  private drag: { id: UiId; pointer: number; dx: number; dy: number } | null = null;
  private onClose: () => void = () => {};

  constructor(
    private readonly hud: HTMLElement,
    private readonly layout: UiLayout,
    private readonly els: Map<UiId, HTMLElement>,
  ) {
    hud.insertAdjacentHTML(
      'beforeend',
      `<div id="ui-edit" class="hidden">
         <b class="ue-name"></b>
         <label>Boyut <input class="ue-size" type="range" min="${SCALE_MIN * 100}" max="${SCALE_MAX * 100}" step="5"><span class="ue-size-v"></span></label>
         <label>Şeffaflık <input class="ue-op" type="range" min="${OPACITY_MIN * 100}" max="100" step="5"><span class="ue-op-v"></span></label>
         <button class="ue-reset">Varsayılana dön</button>
         <button class="ue-done">Bitti</button>
       </div>`,
    );
    this.panel = hud.querySelector('#ui-edit')!;
    this.name = this.panel.querySelector('.ue-name')!;
    this.size = this.panel.querySelector('.ue-size')!;
    this.opacity = this.panel.querySelector('.ue-op')!;
    this.sizeVal = this.panel.querySelector('.ue-size-v')!;
    this.opVal = this.panel.querySelector('.ue-op-v')!;
    this.size.addEventListener('input', () => {
      layout.patch(this.selected, { scale: Number(this.size.value) / 100 });
      this.refresh();
    });
    this.opacity.addEventListener('input', () => {
      layout.patch(this.selected, { opacity: Number(this.opacity.value) / 100 });
      this.refresh();
    });
    for (const el of [this.size, this.opacity]) el.addEventListener('change', () => layout.save());
    this.panel.querySelector('.ue-reset')!.addEventListener('click', () => {
      layout.resetAll();
      this.refresh();
    });
    this.panel.querySelector('.ue-done')!.addEventListener('click', () => this.close());

    for (const id of UI_IDS) {
      const el = els.get(id)!;
      el.addEventListener('pointerdown', (e) => {
        if (!this.open_ || this.drag) return;
        e.preventDefault();
        e.stopPropagation();
        this.select(id);
        const c = layout.center(id);
        this.drag = { id, pointer: e.pointerId, dx: e.clientX - c.x, dy: e.clientY - c.y };
        el.setPointerCapture(e.pointerId);
      });
      el.addEventListener('pointermove', (e) => {
        if (!this.drag || this.drag.pointer !== e.pointerId || this.drag.id !== id) return;
        layout.moveTo(id, e.clientX - this.drag.dx, e.clientY - this.drag.dy);
      });
      const end = (e: PointerEvent) => {
        if (!this.drag || this.drag.pointer !== e.pointerId) return;
        this.drag = null;
        layout.save();
      };
      el.addEventListener('pointerup', end);
      el.addEventListener('pointercancel', end);
    }
  }

  get isOpen(): boolean {
    return this.open_;
  }

  open(onClose: () => void): void {
    this.open_ = true;
    this.onClose = onClose;
    this.hud.classList.add('editing');
    this.panel.classList.remove('hidden');
    this.select(this.selected);
  }

  close(): void {
    if (!this.open_) return;
    this.open_ = false;
    this.drag = null;
    this.layout.save();
    this.hud.classList.remove('editing');
    this.panel.classList.add('hidden');
    for (const el of this.els.values()) el.classList.remove('sel');
    this.onClose();
  }

  private select(id: UiId): void {
    this.selected = id;
    for (const [k, el] of this.els) el.classList.toggle('sel', k === id);
    this.refresh();
  }

  private refresh(): void {
    const it = this.layout.item(this.selected);
    this.name.textContent = UI_NAMES[this.selected];
    this.size.value = String(Math.round(it.scale * 100));
    this.opacity.value = String(Math.round(it.opacity * 100));
    this.sizeVal.textContent = `%${Math.round(it.scale * 100)}`;
    this.opVal.textContent = `%${Math.round(it.opacity * 100)}`;
  }
}
