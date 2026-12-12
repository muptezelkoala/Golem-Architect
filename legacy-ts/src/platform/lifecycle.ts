import { App } from '@capacitor/app';
import { Capacitor } from '@capacitor/core';

export interface LifecycleHandlers {
  onPause(): void;
  onResume(): void;
  /** Android hardware back button. */
  onBack?(): void;
}

export const isNative = Capacitor.isNativePlatform();

/** Pauses the game whenever the app/tab goes to the background. */
export function installLifecycle(h: LifecycleHandlers): void {
  document.addEventListener('visibilitychange', () => {
    if (document.hidden) h.onPause();
    else h.onResume();
  });

  if (isNative) {
    void App.addListener('pause', () => h.onPause());
    void App.addListener('resume', () => h.onResume());
    void App.addListener('backButton', () => h.onBack?.());
  }
}

export function minimizeApp(): void {
  if (isNative) void App.minimizeApp();
}
