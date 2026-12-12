import * as THREE from 'three';

const clear = new THREE.Color();
const vp = new THREE.Vector4(), sc = new THREE.Vector4(), sz = new THREE.Vector2();

/**
 * Render `scene` through the MAIN renderer into its bottom-left corner (w x h css px) and copy the pixels to `dst` (2D canvas)
 * in the same task (drawImage of a WebGL canvas right after drawing is valid without preserveDrawingBuffer).
 * No second WebGL context (Aşama 19: a second context failed to create in the browser test and is risky on phones), no render target,
 * renderer state restored. Used by the inventory preview and the limb icon cache while the game is paused behind an opaque window.
 */
export function renderInto(gl: THREE.WebGLRenderer, scene: THREE.Scene, camera: THREE.Camera, dst: HTMLCanvasElement, w: number, h: number, bg = 0x1b1a22): boolean {
  gl.getSize(sz);
  w = Math.min(Math.floor(w), Math.floor(sz.x));
  h = Math.min(Math.floor(h), Math.floor(sz.y));
  const ctx = dst.getContext('2d');
  if (w < 1 || h < 1 || !ctx) return false;
  const pr = gl.getPixelRatio();
  const alpha = gl.getClearAlpha();
  gl.getClearColor(clear);
  const keepClear = clear.getHex();
  gl.getViewport(vp);
  gl.getScissor(sc);
  const scTest = gl.getScissorTest();
  gl.setRenderTarget(null);
  gl.setViewport(0, 0, w, h);
  gl.setScissor(0, 0, w, h);
  gl.setScissorTest(true);
  gl.setClearColor(bg, 1);
  gl.clear();
  gl.render(scene, camera);
  const src = gl.domElement;
  const sw = Math.round(w * pr), sh = Math.round(h * pr);
  ctx.clearRect(0, 0, dst.width, dst.height);
  ctx.drawImage(src, 0, src.height - sh, sw, sh, 0, 0, dst.width, dst.height);
  gl.setViewport(vp);
  gl.setScissor(sc);
  gl.setScissorTest(scTest);
  gl.setClearColor(keepClear, alpha);
  return true;
}
