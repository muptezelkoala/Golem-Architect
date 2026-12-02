import { isNative } from './lifecycle';

/**
 * On the web build we try to go fullscreen + lock landscape on the first touch
 * (browsers only allow this after a user gesture). The native app gets this
 * from the Android manifest / MainActivity instead.
 */
export function installWebFullscreen(): void {
  if (isNative) return;
  const go = async () => {
    const el = document.documentElement;
    try {
      if (!document.fullscreenElement && el.requestFullscreen) {
        await el.requestFullscreen({ navigationUI: 'hide' });
      }
      const o = screen.orientation as ScreenOrientation & { lock?: (o: string) => Promise<void> };
      await o.lock?.('landscape');
    } catch {
      /* not supported (e.g. iOS Safari / desktop) – fine */
    }
  };
  const onDown = (e: PointerEvent) => {
    if (e.pointerType === 'mouse') return; // don't force fullscreen on desktop
    window.removeEventListener('pointerdown', onDown);
    void go();
  };
  window.addEventListener('pointerdown', onDown);
}

export function isPortrait(): boolean {
  return window.innerHeight > window.innerWidth;
}
