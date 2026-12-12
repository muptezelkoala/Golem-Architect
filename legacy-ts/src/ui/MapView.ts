import { MAP, type MapIcon, NPC_ROLES, NPCS_BY_ID } from '../sim/data';
import type { Codex } from '../sim/codex';
import { enemyCard, fromScreen, mapMarkers, toScreen, type MapEnemy, type MapMarker } from '../game/mapMarkers';
import { buildMapImage, type MapDecor, type MapImage } from '../game/mapTerrain';
import { NODES, NODES_BY_ID, NODES_DATA } from '../sim/nodes';

/** What the map shows (read from the paused sim by the game, never written). */
export interface MapState {
  golem: { x: number; z: number; facing: number };
  /** Active quest target (Aşama 15: village to clear, else the camp of the missing materials), or null. */
  target: { id: string; x: number; z: number } | null;
  /** Where the NPCs stand now (Aşama 15: the elder waits outside an invaded village); missing = villages.json places. */
  npcs?: { id: string; x: number; z: number }[];
  enemies: MapEnemy[];
  codex: Codex | undefined;
}

const MARKERS = mapMarkers();
const ICONS = MAP.icons as Record<string, MapIcon>;

/**
 * Map window (Aşama 10, pause menu): a 2D canvas, zero draw calls in the 3D
 * scene. The terrain image is built once (first open, time kept in
 * `buildMs`) into an offscreen canvas and cached; drag / pinch / reset only
 * re-blit it and redraw the markers (requestAnimationFrame while touched).
 * Tap a red dot: enemy card (unknown until the codex has the type).
 */
export class MapView {
  private readonly canvas: HTMLCanvasElement;
  private readonly card: HTMLElement;
  private cache: HTMLCanvasElement | null = null;
  private image: MapImage | null = null;
  private state: MapState | null = null;
  /** View: world point at the canvas centre + screen px per world unit. */
  private vx = 0;
  private vz = 0;
  private zoom = 2;
  private w = 0;
  private h = 0;
  private dpr = 1;
  private raf = 0;
  private readonly pointers = new Map<number, { x: number; y: number }>();
  private gesture: { x: number; y: number; d: number; vx: number; vz: number; zoom: number; moved: boolean } | null = null;
  /** First build time of the terrain image (ms), -1 before. */
  buildMs = -1;

  constructor(host: HTMLElement, private readonly decor: () => MapDecor | null) {
    host.innerHTML = '<canvas class="map-canvas"></canvas><button class="icon-btn map-reset" aria-label="Haritayı sıfırla">⟲</button><div class="map-card" hidden></div>';
    this.canvas = host.querySelector('canvas')!;
    this.card = host.querySelector('.map-card')!;
    host.querySelector('.map-reset')!.addEventListener('click', () => this.reset());
    this.card.addEventListener('click', () => (this.card.hidden = true));
    const c = this.canvas;
    c.addEventListener('pointerdown', (e) => this.down(e));
    c.addEventListener('pointermove', (e) => this.move(e));
    c.addEventListener('pointerup', (e) => this.up(e));
    c.addEventListener('pointercancel', (e) => this.up(e));
  }

  /** Window opened: data from the paused sim; the terrain image is built on the first open only. */
  open(state: MapState): void {
    this.state = state;
    this.card.hidden = true;
    if (!this.cache) {
      const t0 = performance.now();
      this.image = buildMapImage(this.decor() ?? undefined);
      const cv = document.createElement('canvas');
      cv.width = cv.height = this.image.size;
      cv.getContext('2d')!.putImageData(new ImageData(this.image.rgba, this.image.size, this.image.size), 0, 0);
      this.cache = cv;
      this.buildMs = performance.now() - t0;
      console.info(`[map] terrain image ${this.image.size}px built in ${this.buildMs.toFixed(1)} ms`);
    }
    this.fit();
    this.reset();
  }

  /** Fit everything the player cares about (markers + golem) with a margin. */
  reset(): void {
    const s = this.state;
    if (!s) return;
    let x0 = Infinity, x1 = -Infinity, y0 = Infinity, y1 = -Infinity;
    for (const m of [...MARKERS, { x: s.golem.x, z: s.golem.z }]) {
      const [sx, sy] = toScreen(m.x, m.z);
      (x0 = Math.min(x0, sx)), (x1 = Math.max(x1, sx)), (y0 = Math.min(y0, sy)), (y1 = Math.max(y1, sy));
    }
    const mg = 18;
    this.zoom = clamp(Math.min(this.w / (x1 - x0 + 2 * mg), this.h / (y1 - y0 + 2 * mg)), MAP.zoom.min, MAP.zoom.max);
    [this.vx, this.vz] = fromScreen((x0 + x1) / 2, (y0 + y1) / 2);
    this.card.hidden = true;
    this.draw();
  }

  private fit(): void {
    const r = this.canvas.getBoundingClientRect();
    this.w = Math.max(100, r.width);
    this.h = Math.max(100, r.height);
    this.dpr = Math.min(2, window.devicePixelRatio || 1);
    this.canvas.width = Math.round(this.w * this.dpr);
    this.canvas.height = Math.round(this.h * this.dpr);
  }

  /** World -> canvas CSS px. */
  private P(x: number, z: number): [number, number] {
    const [sx, sy] = toScreen(x - this.vx, z - this.vz);
    return [this.w / 2 + sx * this.zoom, this.h / 2 + sy * this.zoom];
  }

  private schedule(): void {
    if (!this.raf) this.raf = requestAnimationFrame(() => ((this.raf = 0), this.draw()));
  }

  private draw(): void {
    const s = this.state, img = this.image;
    if (!s || !img || !this.cache) return;
    const c = this.canvas.getContext('2d')!;
    const d = this.dpr;
    c.setTransform(d, 0, 0, d, 0, 0);
    c.fillStyle = MAP.colors.outside;
    c.fillRect(0, 0, this.w, this.h);
    // Cached terrain image, turned 45°: image px (u, v) -> world (x0 + u/ppu, z0 + v/ppu) -> screen.
    const k = (this.zoom * Math.SQRT1_2) / img.ppu;
    const [ox, oy] = this.P(img.x0, img.z0);
    c.setTransform(d * k, d * k, -d * k, d * k, d * ox, d * oy);
    c.imageSmoothingEnabled = true;
    c.drawImage(this.cache, 0, 0);
    c.setTransform(d, 0, 0, d, 0, 0);
    if (s.target) shape(c, ICONS.target, ...this.P(s.target.x, s.target.z), ICONS.target.size, 0);
    // R5: only the gathering nodes the golem has discovered (codex v2), small dots in the node type's colour.
    for (const id of s.codex?.nodes ?? []) {
      const nd = NODES[NODES_BY_ID.get(id) ?? -1];
      const t = nd && NODES_DATA.types[nd.type];
      if (t) shape(c, { shape: 'dot', color: t.mapColor, size: 4 } as MapIcon, ...this.P(nd.x, nd.z), 4, 0);
    }
    for (const m of MARKERS) if (m.kind !== 'npc') shape(c, ICONS[m.kind], ...this.P(m.x, m.z), ICONS[m.kind]?.size ?? 8, 0);
    for (const m of MARKERS) {
      if (m.kind !== 'npc') continue;
      const at = s.npcs ? s.npcs.find((n) => n.id === m.id) : m;
      if (!at) continue; // Aşama 16: not unlocked yet
      const role = NPC_ROLES[NPCS_BY_ID.get(m.id)?.role ?? 'elder'];
      const [px, py] = this.P(at.x, at.z);
      if (!role) {
        shape(c, ICONS.npc, px, py, ICONS.npc.size, 0);
        continue;
      }
      // Role icon: a disc in the role colour with its glyph (npcs.json roles).
      const r = Math.max(9, ICONS.npc.size + 2);
      c.beginPath();
      c.arc(px, py, r, 0, Math.PI * 2);
      c.fillStyle = role.color;
      c.fill();
      c.lineWidth = 2;
      c.strokeStyle = 'rgba(60, 40, 15, 0.85)';
      c.stroke();
      c.fillStyle = '#3b2a12';
      c.font = `800 ${Math.round(r * 1.25)}px system-ui`;
      c.textAlign = 'center';
      c.textBaseline = 'middle';
      c.fillText(role.glyph, px, py + 1);
      c.textBaseline = 'alphabetic';
    }
    c.fillStyle = MAP.enemy.color;
    c.strokeStyle = 'rgba(60, 10, 10, 0.85)';
    c.lineWidth = 1.2;
    for (const e of s.enemies) {
      const [px, py] = this.P(e.x, e.z);
      if (px < -10 || py < -10 || px > this.w + 10 || py > this.h + 10) continue;
      c.beginPath();
      c.arc(px, py, MAP.enemy.radius, 0, Math.PI * 2);
      c.fill();
      c.stroke();
    }
    c.textAlign = 'center';
    c.lineWidth = 3;
    c.strokeStyle = 'rgba(255, 252, 240, 0.85)';
    c.fillStyle = MAP.colors.label;
    for (const m of MARKERS) {
      if (m.kind === 'npc' || m.kind === 'station') continue;
      const [px, py] = this.P(m.x, m.z);
      const y = py + (ICONS[m.kind]?.size ?? 8) + 14;
      c.font = '700 15px system-ui';
      c.strokeText(m.label, px, y);
      c.fillText(m.label, px, y);
      if ((m.kind === 'camp' || m.kind === 'village') && m.id === s.target?.id) {
        c.font = '700 12px system-ui';
        c.strokeText('görev hedefi', px, y + 15);
        c.fillStyle = '#9a6a00';
        c.fillText('görev hedefi', px, y + 15);
        c.fillStyle = MAP.colors.label;
      }
    }
    const [gx, gy] = this.P(s.golem.x, s.golem.z);
    const [fx, fy] = toScreen(Math.sin(s.golem.facing), Math.cos(s.golem.facing));
    shape(c, ICONS.golem, gx, gy, ICONS.golem.size, Math.atan2(fy, fx));
  }

  // ---- touch: drag pans, pinch zooms (around the pinch centre), a short tap picks a dot / marker.
  private down(e: PointerEvent): void {
    this.canvas.setPointerCapture(e.pointerId);
    this.pointers.set(e.pointerId, { x: e.offsetX, y: e.offsetY });
    this.startGesture();
  }

  private startGesture(): void {
    const ps = [...this.pointers.values()];
    if (!ps.length) return (this.gesture = null) as unknown as void;
    const mx = ps.reduce((a, p) => a + p.x, 0) / ps.length, my = ps.reduce((a, p) => a + p.y, 0) / ps.length;
    const d = ps.length > 1 ? Math.hypot(ps[0].x - ps[1].x, ps[0].y - ps[1].y) : 0;
    this.gesture = { x: mx, y: my, d, vx: this.vx, vz: this.vz, zoom: this.zoom, moved: this.gesture?.moved ?? false };
  }

  private move(e: PointerEvent): void {
    if (!this.pointers.has(e.pointerId) || !this.gesture) return;
    this.pointers.set(e.pointerId, { x: e.offsetX, y: e.offsetY });
    const g = this.gesture;
    const ps = [...this.pointers.values()];
    const mx = ps.reduce((a, p) => a + p.x, 0) / ps.length, my = ps.reduce((a, p) => a + p.y, 0) / ps.length;
    if (Math.hypot(mx - g.x, my - g.y) > 8) g.moved = true;
    let zoom = g.zoom;
    if (ps.length > 1 && g.d > 0) {
      zoom = clamp(g.zoom * (Math.hypot(ps[0].x - ps[1].x, ps[0].y - ps[1].y) / g.d), MAP.zoom.min, MAP.zoom.max);
      g.moved = true;
    }
    // Keep the world point under the gesture start centre under the current centre.
    const [wx, wz] = fromScreen((g.x - this.w / 2) / g.zoom, (g.y - this.h / 2) / g.zoom);
    const [ax, az] = fromScreen((mx - this.w / 2) / zoom, (my - this.h / 2) / zoom);
    this.vx = g.vx + wx - ax;
    this.vz = g.vz + wz - az;
    this.zoom = zoom;
    this.schedule();
  }

  private up(e: PointerEvent): void {
    if (!this.pointers.delete(e.pointerId)) return;
    const tap = this.gesture && !this.gesture.moved && this.pointers.size === 0;
    if (tap) this.tap(e.offsetX, e.offsetY);
    if (this.pointers.size) this.startGesture();
    else this.gesture = null;
  }

  /** Nearest enemy dot (then marker) within MAP.tapPx: its card. */
  private tap(x: number, y: number): void {
    const s = this.state;
    if (!s) return;
    let best: MapEnemy | null = null, bd = MAP.tapPx;
    for (const e of s.enemies) {
      const [px, py] = this.P(e.x, e.z);
      const d = Math.hypot(px - x, py - y);
      if (d < bd) (bd = d), (best = e);
    }
    if (best) return this.showCard(enemyCard(s.codex, best));
    let bm: MapMarker | null = null;
    bd = MAP.tapPx;
    for (const m of MARKERS) {
      const [px, py] = this.P(m.x, m.z);
      const d = Math.hypot(px - x, py - y);
      if (d < bd) (bd = d), (bm = m);
    }
    if (bm) return this.showCard({ title: bm.label, lines: bm.detail ? [bm.detail] : [] });
    this.card.hidden = true;
  }

  private showCard(c: { title: string; lines: string[] }): void {
    const esc = (t: string) => t.replace(/&/g, '&amp;').replace(/</g, '&lt;');
    this.card.innerHTML = `<b>${esc(c.title)}</b>${c.lines.map((l) => `<span>${esc(l)}</span>`).join('')}`;
    this.card.hidden = false;
  }

  /** Last card text (tests / device check). */
  get cardText(): string {
    return this.card.hidden ? '' : this.card.textContent ?? '';
  }
}

const clamp = (v: number, a: number, b: number) => Math.max(a, Math.min(b, v));

function shape(c: CanvasRenderingContext2D, icon: MapIcon | undefined, x: number, y: number, r: number, angle: number): void {
  if (!icon) return;
  c.fillStyle = icon.color;
  c.strokeStyle = 'rgba(40, 30, 20, 0.85)';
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
    case 'anvil':
      c.rect(x - r, y - r * 0.5, r * 2, r * 0.6);
      c.rect(x - r * 0.35, y + r * 0.1, r * 0.7, r * 0.7);
      break;
    case 'ring':
      c.lineWidth = 3.5;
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
