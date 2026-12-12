import * as THREE from 'three';
import type { Loadout, SlotId } from '../sim/data';
import { GolemModel } from './golem/GolemModel';
import { shaderTime } from './golem/materials';
import { renderInto } from './offscreen';

/**
 * Golem preview inside the inventory window (Aşama 19). Own small 2D canvas fed by the game's renderer (no second WebGL context), alive only while the
 * window is open (`open` creates, `close` disposes): the window is opaque and the game canvas is not drawn while paused,
 * so the old "preview on the game canvas" could never be seen. Drag to turn; `setLimb` updates it when equipment changes.
 * Renders at <= 30 fps, only while open.
 */
export class GolemPreview {
  private gl: THREE.WebGLRenderer | null = null;
  private ready = false;
  private scene = new THREE.Scene();
  private camera = new THREE.PerspectiveCamera(30, 1, 0.1, 50);
  private golem: GolemModel | null = null;
  private canvas: HTMLCanvasElement | null = null;
  private raf = 0;
  private last = 0;
  private turn = 0.6;
  private hold = 0;
  private dragX: number | null = null;
  /** Canvas size in css px (read by tests) and the rotation (turn) in rad. */
  get size(): { w: number; h: number } {
    return { w: this.canvas?.clientWidth ?? 0, h: this.canvas?.clientHeight ?? 0 };
  }
  get angle(): number {
    return this.turn;
  }
  get isOpen(): boolean {
    return this.ready;
  }

  /** `gl`: the game's own renderer (the preview is drawn through it into a 2D canvas: no second WebGL context). */
  open(host: HTMLElement, loadout: Loadout, gl: THREE.WebGLRenderer | null): void {
    this.close();
    if (!gl) return;
    this.gl = gl;
    const canvas = document.createElement('canvas');
    canvas.className = 'inv-preview-canvas';
    host.appendChild(canvas);
    this.canvas = canvas;
    this.ready = true;
    this.scene.add(new THREE.HemisphereLight(0xdfeaff, 0x8a8478, 1.6));
    const key = new THREE.DirectionalLight(0xfff1d6, 2.4);
    key.position.set(4, 6, 5);
    this.scene.add(key);
    const rim = new THREE.DirectionalLight(0xbfe0ff, 0.9);
    rim.position.set(-6, 4, -5);
    this.scene.add(rim);
    this.golem = new GolemModel(loadout);
    this.scene.add(this.golem.root);
    canvas.addEventListener('pointerdown', (e) => {
      this.dragX = e.clientX;
      canvas.setPointerCapture(e.pointerId);
    });
    canvas.addEventListener('pointermove', (e) => {
      if (this.dragX === null) return;
      this.rotateBy((e.clientX - this.dragX) * 0.012);
      this.dragX = e.clientX;
    });
    const up = () => (this.dragX = null);
    canvas.addEventListener('pointerup', up);
    canvas.addEventListener('pointercancel', up);
    this.resize();
    this.last = performance.now();
    this.frame(this.last);
  }

  rotateBy(rad: number): void {
    this.turn += rad;
    this.hold = 2;
  }

  setLimb(slot: SlotId, id: string): void {
    this.golem?.setLimb(slot, id);
    this.golem?.flash();
  }

  setLoadout(l: Loadout): void {
    for (const [slot, id] of Object.entries(l)) this.golem?.setLimb(slot as SlotId, id);
  }

  resize(): void {
    const c = this.canvas;
    if (!c) return;
    const w = Math.max(1, c.clientWidth), h = Math.max(1, c.clientHeight);
    const k = Math.min(2, window.devicePixelRatio || 1);
    c.width = Math.round(w * k);
    c.height = Math.round(h * k);
    this.camera.aspect = w / h;
    this.camera.updateProjectionMatrix();
    this.camera.position.set(0, 3.0, 11.5);
    this.camera.lookAt(0, 1.6, 0);
  }

  private frame = (t: number): void => {
    this.raf = requestAnimationFrame(this.frame);
    const dt = Math.min(0.1, (t - this.last) / 1000);
    if (dt < 1 / 31) return; // 30 fps cap
    this.last = t;
    if (this.canvas && this.canvas.width !== Math.round(this.canvas.clientWidth * Math.min(2, window.devicePixelRatio || 1))) this.resize();
    shaderTime.value += dt;
    if (this.hold > 0) this.hold -= dt;
    else this.turn += dt * 0.35;
    if (this.golem) {
      this.golem.root.rotation.y = this.turn;
      this.golem.update(dt, { moving: false, dashing: false });
    }
    if (this.gl && this.canvas) renderInto(this.gl, this.scene, this.camera, this.canvas, this.canvas.clientWidth, this.canvas.clientHeight);
  };

  close(): void {
    cancelAnimationFrame(this.raf);
    if (this.golem) {
      this.scene.remove(this.golem.root);
      this.golem = null;
    }
    this.scene.clear();
    this.gl = null;
    this.ready = false;
    this.canvas?.remove();
    this.canvas = null;
  }
}
