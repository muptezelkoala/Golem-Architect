import { CAMPS, MINIMAP, WORLD, type MapIcon } from '../sim/data';
import { mapMarkers, toScreen, type MapMarker } from '../game/mapMarkers';

/**
 * Minimap (5h): a 2D canvas in the HUD corner (no WebGL, zero draw calls),
 * golem in the centre, MINIMAP.radius world units around it, turned like the
 * isometric camera. Tapping it opens the full map (the game pauses; same data,
 * whole world, labels + camp enemy types). Redrawn at MINIMAP.fps, only when
 * something moved.
 */
export interface MapView {
  x: number;
  z: number;
  facing: number;
  /** Camp id the active quest points at (hints.ts), or null. */
  target: string | null;
}

const MARKERS = mapMarkers();
const T = WORLD.terrain;

export class Minimap {
  readonly canvas: HTMLCanvasElement;
  private readonly ctx: CanvasRenderingContext2D;
  private readonly full: HTMLDivElement;
  private readonly fullCanvas: HTMLCanvasElement;
  private acc = 1;
  private last = '';
  private dpr = 1;

  constructor(hud: HTMLElement, overlayParent: HTMLElement, onOpen: () => void, private readonly onClose: () => void) {
    this.canvas = document.createElement('canvas');
    this.canvas.id = 'minimap';
    this.canvas.setAttribute('aria-label', 'Harita');
    this.canvas.style.setProperty('--map-size', `${MINIMAP.sizePx}px`);
    hud.appendChild(this.canvas);
    this.ctx = this.canvas.getContext('2d')!;
    this.canvas.addEventListener('pointerdown', (e) => {
      e.stopPropagation();
      onOpen();
    });
    this.full = document.createElement('div');
    this.full.id = 'fullmap';
    this.full.hidden = true;
    this.full.innerHTML = '<div class="fm-head"><b>Harita</b><small>oyun duraklatıldı</small><button class="big fm-close">Kapat</button></div><canvas></canvas>';
    overlayParent.appendChild(this.full);
    this.fullCanvas = this.full.querySelector('canvas')!;
    this.full.querySelector('.fm-close')!.addEventListener('click', () => this.onClose());
  }

  get open(): boolean {
    return !this.full.hidden;
  }

  set visible(v: boolean) {
    this.canvas.hidden = !v;
  }

  /** Every frame while playing: redraw at MINIMAP.fps when the view changed. */
  update(dt: number, v: MapView): void {
    this.acc += dt;
    if (this.acc < 1 / MINIMAP.fps || this.canvas.hidden) return;
    this.acc = 0;
    const key = `${v.x.toFixed(1)},${v.z.toFixed(1)},${v.facing.toFixed(2)},${v.target}`;
    if (key === this.last) return;
    this.last = key;
    const size = MINIMAP.sizePx;
    if (this.fit(this.canvas, size, size)) this.last = '';
    const c = this.ctx;
    const d = this.dpr;
    c.setTransform(d, 0, 0, d, 0, 0);
    c.clearRect(0, 0, size, size);
    c.save();
    c.beginPath();
    c.arc(size / 2, size / 2, size / 2 - 1, 0, Math.PI * 2);
    c.clip();
    draw(c, v, size / 2, size / 2, size / 2 / MINIMAP.radius, size, size, 1, false);
    c.restore();
    c.lineWidth = 2;
    c.strokeStyle = MINIMAP.colors.border;
    c.beginPath();
    c.arc(size / 2, size / 2, size / 2 - 1, 0, Math.PI * 2);
    c.stroke();
  }

  /** Full map: the whole walkable world, centred on the world origin. */
  showFull(v: MapView): void {
    this.full.hidden = false;
    const cs = getComputedStyle(this.full);
    const head = this.full.querySelector<HTMLElement>('.fm-head')!.getBoundingClientRect().height;
    const w = Math.max(100, this.full.clientWidth - parseFloat(cs.paddingLeft) - parseFloat(cs.paddingRight));
    const h = Math.max(100, this.full.clientHeight - parseFloat(cs.paddingTop) - parseFloat(cs.paddingBottom) - head);
    this.fit(this.fullCanvas, w, h);
    const c = this.fullCanvas.getContext('2d')!;
    c.setTransform(this.dpr, 0, 0, this.dpr, 0, 0);
    c.clearRect(0, 0, w, h);
    // Fit the markers + golem (turned like the camera) with a margin, not the whole (mostly empty) world.
    let x0 = Infinity, x1 = -Infinity, y0 = Infinity, y1 = -Infinity;
    for (const m of [...MARKERS, { x: v.x, z: v.z }]) {
      const [sx, sy] = toScreen(m.x, m.z);
      (x0 = Math.min(x0, sx)), (x1 = Math.max(x1, sx)), (y0 = Math.min(y0, sy)), (y1 = Math.max(y1, sy));
    }
    const mg = MINIMAP.full.margin;
    const pad = MINIMAP.full.padding;
    const scale = Math.min((w - 2 * pad) / (x1 - x0 + 2 * mg), (h - 2 * pad) / (y1 - y0 + 2 * mg));
    const cx = (x0 + x1) / 2, cy = (y0 + y1) / 2;
    // Screen-turned centre back to world (inverse of toScreen).
    draw(c, { ...v, x: (cx + cy) * Math.SQRT1_2, z: (cy - cx) * Math.SQRT1_2 }, w / 2, h / 2, scale, w, h, MINIMAP.full.iconScale, true, v);
  }

  hideFull(): void {
    this.full.hidden = true;
  }

  /** Canvas backing store for CSS size w x h at the device pixel ratio. True when it changed. */
  private fit(cv: HTMLCanvasElement, w: number, h: number): boolean {
    this.dpr = Math.min(2, window.devicePixelRatio || 1);
    const bw = Math.round(w * this.dpr), bh = Math.round(h * this.dpr);
    if (cv.width === bw && cv.height === bh) return false;
    cv.width = bw;
    cv.height = bh;
    cv.style.width = `${w}px`;
    cv.style.height = `${h}px`;
    return true;
  }
}

/**
 * Draw the map around world point (view.x, view.z) at canvas point (ox, oy), `s` px per unit.
 * `golem`: where the golem really is (full map: the view centre is the world origin).
 */
function draw(c: CanvasRenderingContext2D, view: MapView, ox: number, oy: number, s: number, w: number, h: number, iconScale: number, labels: boolean, golem: MapView = view): void {
  const col = MINIMAP.colors;
  const P = (x: number, z: number): [number, number] => {
    const [sx, sy] = toScreen(x - view.x, z - view.z);
    return [ox + sx * s, oy + sy * s];
  };
  c.fillStyle = col.outside;
  c.fillRect(0, 0, w, h);
  const half = WORLD.walkHalf ?? WORLD.halfSize;
  c.fillStyle = col.ground;
  c.beginPath();
  for (const [x, z] of [[-half, -half], [half, -half], [half, half], [-half, half]]) c.lineTo(...P(x, z));
  c.closePath();
  c.fill();
  c.lineCap = 'round';
  c.lineJoin = 'round';
  const line = (pts: readonly (readonly number[])[], width: number, color: string) => {
    c.strokeStyle = color;
    c.lineWidth = Math.max(1.5, width * s);
    c.beginPath();
    for (const p of pts) c.lineTo(...P(p[0], p[1]));
    c.stroke();
  };
  for (const r of T.rivers) line(r.points, r.width, col.water);
  for (const r of T.roads) line(r.points, r.width, col.road);
  c.fillStyle = col.water;
  for (const p of T.ponds) {
    const [px, py] = P(p.x, p.z);
    c.beginPath();
    c.arc(px, py, Math.max(2, p.radius * s), 0, Math.PI * 2);
    c.fill();
  }
  const ic = MINIMAP.icons as Record<string, MapIcon>;
  const drawMarker = (m: MapMarker) => {
    const icon = ic[m.kind];
    if (!icon) return;
    const [px, py] = P(m.x, m.z);
    if (px < -20 || py < -20 || px > w + 20 || py > h + 20) return;
    shape(c, icon, px, py, icon.size * iconScale, 0);
  };
  // Target ring under the camp icons, then villages/camps, NPCs on top.
  if (view.target) {
    const camp = CAMPS.camps.find((k) => k.id === view.target);
    if (camp) {
      const [px, py] = P(camp.x, camp.z);
      shape(c, ic.target, px, py, ic.target.size * iconScale, 0);
    }
  }
  for (const m of MARKERS) if (m.kind !== 'npc') drawMarker(m);
  for (const m of MARKERS) if (m.kind === 'npc') drawMarker(m);
  if (labels) {
    c.textAlign = 'center';
    c.fillStyle = col.label;
    c.strokeStyle = 'rgba(255, 252, 240, 0.85)';
    c.lineWidth = 3;
    for (const m of MARKERS) {
      if (m.kind === 'npc') continue;
      const [px, py] = P(m.x, m.z);
      const y0 = py + ic[m.kind]?.size * iconScale + 14;
      c.font = '700 15px system-ui';
      c.strokeText(m.label, px, y0);
      c.fillText(m.label, px, y0);
      if (m.detail) {
        c.font = '500 12px system-ui';
        c.strokeText(m.detail, px, y0 + 15);
        c.fillText(m.detail, px, y0 + 15);
      }
      if (m.kind === 'camp' && m.id === view.target) {
        c.font = '700 12px system-ui';
        c.fillStyle = '#9a6a00';
        c.strokeText('görev hedefi', px, y0 + 30);
        c.fillText('görev hedefi', px, y0 + 30);
        c.fillStyle = col.label;
      }
    }
  }
  const [gx, gy] = P(golem.x, golem.z);
  const [fx, fy] = toScreen(Math.sin(golem.facing), Math.cos(golem.facing));
  shape(c, ic.golem, gx, gy, ic.golem.size * iconScale, Math.atan2(fy, fx));
}

function shape(c: CanvasRenderingContext2D, icon: MapIcon, x: number, y: number, r: number, angle: number): void {
  c.fillStyle = icon.color;
  c.strokeStyle = 'rgba(40, 30, 20, 0.8)';
  c.lineWidth = 1.5;
  c.beginPath();
  switch (icon.shape) {
    case 'arrow': {
      const pts: [number, number][] = [[r, 0], [-r * 0.7, r * 0.65], [-r * 0.35, 0], [-r * 0.7, -r * 0.65]];
      for (const [px, py] of pts) c.lineTo(x + px * Math.cos(angle) - py * Math.sin(angle), y + px * Math.sin(angle) + py * Math.cos(angle));
      c.closePath();
      break;
    }
    case 'house':
      c.moveTo(x, y - r);
      c.lineTo(x + r, y - r * 0.1);
      c.lineTo(x + r * 0.7, y - r * 0.1);
      c.lineTo(x + r * 0.7, y + r * 0.8);
      c.lineTo(x - r * 0.7, y + r * 0.8);
      c.lineTo(x - r * 0.7, y - r * 0.1);
      c.lineTo(x - r, y - r * 0.1);
      c.closePath();
      break;
    case 'camp':
      c.moveTo(x, y - r);
      c.lineTo(x + r, y + r * 0.8);
      c.lineTo(x - r, y + r * 0.8);
      c.closePath();
      break;
    case 'ring':
      c.lineWidth = 3;
      c.strokeStyle = icon.color;
      c.arc(x, y, r, 0, Math.PI * 2);
      c.stroke();
      return;
    default:
      c.arc(x, y, r, 0, Math.PI * 2);
  }
  c.fill();
  c.stroke();
}
