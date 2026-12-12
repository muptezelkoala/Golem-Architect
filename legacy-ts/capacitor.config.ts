import type { CapacitorConfig } from '@capacitor/cli';

const config: CapacitorConfig = {
  appId: 'com.golemarchitect.game',
  appName: 'Golem Architect',
  webDir: 'dist',
  android: {
    backgroundColor: '#0e0f14',
  },
  plugins: {
    // Edge-to-edge: the page fills the whole screen (also under the camera cutout) and gets the
    // real insets through env(safe-area-inset-*) plus --safe-area-inset-* (css mode) for the UI.
    SystemBars: {
      insetsHandling: 'css',
      initialViewportFitValueHint: 'cover',
      hidden: true,
    },
  },
};

export default config;
