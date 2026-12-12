import * as THREE from 'three';

interface Num {
  el: HTMLElement;
  pos: THREE.Vector3;
  t: number;
  life: number;
  dx: number;
}

/**
 * Floating combat text using a small pool of DOM nodes (crisp text, no texture
 * atlas). Positions are projected from world space every frame.
 */
export class DamageNumbers {
  private readonly layer: HTMLElement;
  private readonly pool: Num[] = [];
  private readonly v = new THREE.Vector3();

  constructor(parent: HTMLElement, size = 28) {
    this.layer = document.createElement('div');
    this.layer.id = 'dmg-layer';
    parent.appendChild(this.layer);
    for (let i = 0; i < size; i++) {
      const el = document.createElement('div');
      el.className = 'dmg';
      el.style.display = 'none';
      this.layer.appendChild(el);
      this.pool.push({ el, pos: new THREE.Vector3(), t: 1, life: 1, dx: 0 });
    }
  }

  /**
   * Show every kind once, off screen, and force layout: the first visible number
   * otherwise pays for style resolution, text shaping and glyph rasterisation
   * in the middle of the first fight.
   */
  warm(): void {
    for (const kind of ['normal', 'crit', 'hurt', 'heal', 'xp', 'loot'] as const) {
      this.show(0, 0, 0, kind === 'xp' ? '+0123456789 XP' : kind === 'loot' ? '+ Rünlü Gözcü İçŞÜĞÖ' : '0123456789', kind);
      const n = this.pool.reduce((a, b) => (a.t < b.t ? a : b));
      n.el.style.transform = 'translate(-9999px, -9999px)';
      void n.el.getBoundingClientRect();
    }
    for (const n of this.pool) {
      n.t = n.life;
      n.el.style.display = 'none';
    }
  }

  /** `extra`: additional class; `color`: CSS color overriding the kind's (e.g. a material's). */
  show(x: number, y: number, z: number, text: string, kind: 'normal' | 'crit' | 'hurt' | 'heal' | 'xp' | 'loot', extra = '', color?: string): void {
    // Reuse the oldest number when the pool is full.
    let n = this.pool.find((p) => p.t >= p.life);
    if (!n) n = this.pool.reduce((a, b) => (a.t / a.life > b.t / b.life ? a : b));
    n.pos.set(x, y, z);
    n.t = 0;
    n.life = kind === 'crit' ? 0.95 : kind === 'xp' ? 1.1 : kind === 'loot' ? 1.6 : 0.75;
    n.dx = kind === 'xp' || kind === 'loot' ? 0 : (Math.random() - 0.5) * 30;
    n.el.textContent = text;
    n.el.className = extra ? `dmg ${kind} ${extra}` : `dmg ${kind}`;
    n.el.style.color = color ?? '';
    n.el.style.display = '';
  }

  update(dt: number, camera: THREE.Camera, width: number, height: number): void {
    for (const n of this.pool) {
      if (n.t >= n.life) continue;
      n.t += dt;
      if (n.t >= n.life) {
        n.el.style.display = 'none';
        continue;
      }
      const k = n.t / n.life;
      this.v.copy(n.pos).project(camera);
      const sx = (this.v.x * 0.5 + 0.5) * width + n.dx * k;
      const sy = (-this.v.y * 0.5 + 0.5) * height - 50 * k - 10;
      // Pop in, then float up and fade.
      const scale = k < 0.15 ? 0.6 + (k / 0.15) * 0.7 : 1.3 - Math.min(0.3, (k - 0.15) * 1.2);
      n.el.style.transform = `translate(${sx}px, ${sy}px) translate(-50%, -50%) scale(${scale.toFixed(2)})`;
      n.el.style.opacity = String(k > 0.6 ? 1 - (k - 0.6) / 0.4 : 1);
    }
  }
}
