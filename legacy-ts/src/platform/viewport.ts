// Viewport handling: the game always fills the *visible* area (address bar
// shown or hidden, fullscreen or not), safe-area insets are read from one place
// and a plain-text screen report (Settings > Ekran bilgisi) helps debug devices.
import { isNative } from './lifecycle';

type Listener = () => void;
const listeners = new Set<Listener>();
let size = { w: typeof window === 'undefined' ? 1152 : window.innerWidth, h: typeof window === 'undefined' ? 720 : window.innerHeight };
let fixedInsets: { t: number; r: number; b: number; l: number } | null = null;

/** Tests only (no DOM): fix the view size and the safe-area insets. */
export function setViewForTest(w: number, h: number, insets = { t: 0, r: 0, b: 0, l: 0 }): void {
  size = { w, h };
  fixedInsets = insets;
}

/** Size (CSS px) of the visible game area. Same numbers as the `#app` box. */
export const viewSize = (): { w: number; h: number } => size;

/** Called after the visible area changed (resize, address bar, rotation, fullscreen). */
export function onViewportChange(fn: Listener): void {
  listeners.add(fn);
}

function measure(): { w: number; h: number } {
  const v = window.visualViewport;
  // While pinch-zoomed the visual viewport is smaller than the layout one: ignore it then.
  if (v && Math.abs(v.scale - 1) < 0.01) return { w: Math.round(v.width), h: Math.round(v.height) };
  return { w: window.innerWidth, h: window.innerHeight };
}

let probe: HTMLElement | null = null;

/** Safe-area insets in CSS px: the larger of the browser's env() and Capacitor's injected variables. */
export function safeInsets(): { t: number; r: number; b: number; l: number } {
  if (fixedInsets) return fixedInsets;
  if (!probe) {
    probe = document.createElement('div');
    const side = (s: string) => `max(env(safe-area-inset-${s},0px),var(--safe-area-inset-${s},0px))`;
    probe.style.cssText = `position:fixed;visibility:hidden;pointer-events:none;left:0;top:0;padding:${side('top')} ${side('right')} ${side('bottom')} ${side('left')}`;
    document.body.appendChild(probe);
  }
  const cs = getComputedStyle(probe);
  return { t: parseFloat(cs.paddingTop) || 0, r: parseFloat(cs.paddingRight) || 0, b: parseFloat(cs.paddingBottom) || 0, l: parseFloat(cs.paddingLeft) || 0 };
}

export function installViewport(): void {
  let raf = 0;
  const apply = () => {
    raf = 0;
    const m = measure();
    const changed = m.w !== size.w || m.h !== size.h;
    size = m;
    const st = document.documentElement.style;
    st.setProperty('--vw', `${m.w}px`);
    st.setProperty('--vh', `${m.h}px`);
    st.setProperty('--vscale', String(Math.max(0.9, Math.min(1.3, m.h / 800)).toFixed(3)));
    if (changed) listeners.forEach((f) => f());
  };
  const schedule = () => {
    if (!raf) raf = requestAnimationFrame(apply);
  };
  window.addEventListener('resize', schedule);
  window.addEventListener('orientationchange', () => setTimeout(schedule, 120));
  window.visualViewport?.addEventListener('resize', schedule);
  document.addEventListener('fullscreenchange', schedule);
  size = { w: 0, h: 0 }; // force the first notification
  apply();
  installFullscreenOnTouch();
}

/** Web only: the first tap tries to enter fullscreen (hides the address bar). Ignored where unsupported. */
function installFullscreenOnTouch(): void {
  const el = document.documentElement;
  if (isNative || !el.requestFullscreen) return;
  if (matchMedia('(display-mode: fullscreen)').matches || matchMedia('(display-mode: standalone)').matches) return;
  let tries = 0;
  const go = () => {
    if (document.fullscreenElement || ++tries > 3) {
      window.removeEventListener('pointerup', go, true);
      return;
    }
    el.requestFullscreen({ navigationUI: 'hide' })
      .then(() => {
        window.removeEventListener('pointerup', go, true);
        const o = screen.orientation as ScreenOrientation & { lock?: (o: string) => Promise<void> };
        o.lock?.('landscape').catch(() => undefined);
      })
      .catch(() => undefined);
  };
  window.addEventListener('pointerup', go, true);
}

export interface ScreenReportExtra {
  version: string;
  canvas: HTMLCanvasElement;
  pixelRatio: number;
  /** Visible world size of the camera (units). */
  viewWorld: { w: number; h: number };
}

/** Plain-text report for Settings > "Ekran bilgisi" (copyable). */
export function screenReport(x: ScreenReportExtra): string {
  const v = window.visualViewport;
  const sa = safeInsets();
  const dpr = window.devicePixelRatio || 1;
  const f = (n: number) => (Math.round(n * 100) / 100).toString();
  const aspect = size.w / Math.max(1, size.h);
  const app = document.getElementById('app')!.getBoundingClientRect();
  const mode = ['fullscreen', 'standalone', 'minimal-ui', 'browser'].find((m) => matchMedia(`(display-mode: ${m})`).matches) ?? '?';
  const lines = [
    `GOLEM ARCHITECT – EKRAN BİLGİSİ`,
    `Sürüm: ${x.version}`,
    `Platform: ${isNative ? 'APK (Capacitor)' : 'Web'} · mod: ${mode} · tam ekran: ${document.fullscreenElement ? 'evet' : 'hayır'}`,
    `Ekran (screen): ${screen.width}×${screen.height} css · dpr ${f(dpr)} → ${Math.round(screen.width * dpr)}×${Math.round(screen.height * dpr)} px`,
    `Pencere (inner): ${window.innerWidth}×${window.innerHeight} · outer ${window.outerWidth}×${window.outerHeight}`,
    `Görünür alan (visualViewport): ${v ? `${f(v.width)}×${f(v.height)} · ölçek ${f(v.scale)} · ofset ${f(v.offsetLeft)},${f(v.offsetTop)}` : 'yok'}`,
    `Oyun alanı (#app): ${f(app.width)}×${f(app.height)} @ ${f(app.left)},${f(app.top)} · kullanılan ${size.w}×${size.h}`,
    `Güvenli alan (css px): üst ${f(sa.t)} · sağ ${f(sa.r)} · alt ${f(sa.b)} · sol ${f(sa.l)}`,
    `Canvas: css ${x.canvas.clientWidth}×${x.canvas.clientHeight} · çizim ${x.canvas.width}×${x.canvas.height} · piksel oranı ${f(x.pixelRatio)}`,
    `Oran: ${f(aspect)} (${f(aspect * 9)}:9)`,
    `Kamera görünür alanı: ${f(x.viewWorld.w)}×${f(x.viewWorld.h)} birim`,
    `Yön: ${screen.orientation?.type ?? '?'}`,
    `Cihaz: ${navigator.userAgent}`,
  ];
  return lines.join('\n');
}
