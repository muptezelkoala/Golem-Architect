import * as THREE from 'three';
import type { Rarity } from '../../sim/data';

/** Shared clock for every animated shader. Updated once per frame. */
export const shaderTime = { value: 0 };

export const RARITY_COLORS: Record<Rarity, number> = {
  common: 0x48c8ff,
  rare: 0x1f74ff,
  epic: 0xb54dff,
  legendary: 0xffc23d,
};

/** Base stone tint per rarity (baked into vertex colors). */
export const STONE_COLORS: Record<Rarity, number> = {
  common: 0x8c8a86,
  rare: 0x7d838f,
  epic: 0x5f5868,
  legendary: 0x4a4650,
};

export const GOLD = new THREE.Color(0xd9a13a);

const GLSL_COMMON = /* glsl */ `
  uniform float uTime;
  uniform float uFlash;
  uniform vec3 uGlow;
  uniform float uGlowAmt;
  varying vec3 vObj;
  float h31(vec3 p) { p = fract(p * 0.3183099 + 0.1); p *= 17.0; return fract(p.x * p.y * p.z * (p.x + p.y + p.z)); }
  vec3 h33(vec3 p) { return vec3(h31(p), h31(p + 17.13), h31(p + 41.7)); }
  // Voronoi edge distance (F2 - F1): thin values = crack lines.
  float cracks(vec3 p) {
    vec3 c = floor(p); vec3 f = fract(p);
    float f1 = 8.0, f2 = 8.0;
    for (int x = -1; x <= 1; x++) for (int y = -1; y <= 1; y++) for (int z = -1; z <= 1; z++) {
      vec3 o = vec3(float(x), float(y), float(z));
      vec3 r = o + h33(c + o) - f;
      float d = dot(r, r);
      if (d < f1) { f2 = f1; f1 = d; } else if (d < f2) { f2 = d; }
    }
    return sqrt(f2) - sqrt(f1);
  }
  // Dashed rings of glyph-like strokes around the limb.
  float runes(vec3 p) {
    float band = abs(fract(p.y * 3.2) - 0.5);
    float ang = atan(p.z, p.x) / 6.2831853 + 0.5;
    float cell = floor(ang * 10.0) + floor(p.y * 3.2) * 13.0;
    float on = step(0.35, h31(vec3(cell, 1.0, 2.0)));
    float stroke = smoothstep(0.07, 0.03, band) * on * step(0.15, fract(ang * 10.0)) * step(fract(ang * 10.0), 0.85);
    float tick = smoothstep(0.05, 0.0, abs(fract(ang * 20.0) - 0.5)) * smoothstep(0.22, 0.08, band) * on;
    return max(stroke, tick * 0.8);
  }
`;

/** Pattern used per rarity; returns emissive strength 0..1. */
const PATTERNS: Record<Rarity, string> = {
  common: 'float pat = 0.0;',
  rare: 'float pat = runes(vObj) * (0.75 + 0.25 * sin(uTime * 2.0 + vObj.y * 3.0));',
  epic: `float e = cracks(vObj * 3.0);
         float pat = smoothstep(0.07, 0.0, e) * (0.65 + 0.35 * sin(uTime * 3.0 - vObj.y * 6.0));`,
  legendary: `float e = cracks(vObj * 2.6 + 3.1);
         float pat = smoothstep(0.045, 0.0, e) * (0.8 + 0.2 * sin(uTime * 1.5 + vObj.x * 4.0));`,
};

export interface GolemMaterialSet {
  stone: THREE.MeshLambertMaterial;
  gold: THREE.MeshLambertMaterial;
  glow: THREE.MeshBasicMaterial;
  flash: { value: number };
}

/**
 * Stone material with a procedural emissive pattern (runes / cracks / veins)
 * computed in object space, so it sticks to the limb while it animates.
 * One set per golem instance (so hit-flash is per golem); programs are shared.
 */
export function createMaterials(rarity: Rarity): GolemMaterialSet {
  const flash = { value: 0 };
  const glowColor = new THREE.Color(RARITY_COLORS[rarity]);
  const stone = new THREE.MeshLambertMaterial({ vertexColors: true, flatShading: true });
  stone.onBeforeCompile = (sh) => {
    sh.uniforms.uTime = shaderTime;
    sh.uniforms.uFlash = flash;
    sh.uniforms.uGlow = { value: glowColor };
    sh.uniforms.uGlowAmt = { value: rarity === 'legendary' ? 2.0 : rarity === 'rare' ? 1.6 : 2.2 }; // daylight needs punchier glow
    sh.vertexShader = sh.vertexShader
      .replace('#include <common>', '#include <common>\nvarying vec3 vObj;')
      .replace('#include <begin_vertex>', '#include <begin_vertex>\nvObj = position;');
    sh.fragmentShader = sh.fragmentShader
      .replace('#include <common>', `#include <common>\n${GLSL_COMMON}`)
      .replace(
        '#include <emissivemap_fragment>',
        `#include <emissivemap_fragment>
         ${PATTERNS[rarity]}
         // Carved look: darken the groove so the glow reads even in bright sunlight.
         ${rarity === 'legendary' ? 'diffuseColor.rgb = mix(diffuseColor.rgb, vec3(0.85, 0.63, 0.23), pat);' : 'diffuseColor.rgb *= 1.0 - pat * 0.6;'}
         totalEmissiveRadiance += uGlow * pat * uGlowAmt + vec3(uFlash, uFlash * 0.3, uFlash * 0.25);`,
      );
  };
  stone.customProgramCacheKey = () => `golem-stone-${rarity}`;

  const gold = new THREE.MeshLambertMaterial({
    vertexColors: true,
    flatShading: true,
    emissive: 0x5a3a08,
  });
  gold.onBeforeCompile = (sh) => {
    sh.uniforms.uFlash = flash;
    sh.fragmentShader = sh.fragmentShader
      .replace('#include <common>', '#include <common>\nuniform float uFlash;')
      .replace('#include <emissivemap_fragment>', '#include <emissivemap_fragment>\ntotalEmissiveRadiance += vec3(uFlash, uFlash * 0.3, uFlash * 0.25);');
  };
  gold.customProgramCacheKey = () => 'golem-gold';

  const glow = new THREE.MeshBasicMaterial({ color: glowColor, toneMapped: false });
  return { stone, gold, glow, flash };
}

let glowTex: THREE.Texture | undefined;
/** Soft radial dot used by joint glows, torches and other additive sprites. */
export function glowTexture(): THREE.Texture {
  if (glowTex) return glowTex;
  const c = document.createElement('canvas');
  c.width = c.height = 64;
  const g = c.getContext('2d')!;
  const grad = g.createRadialGradient(32, 32, 0, 32, 32, 32);
  grad.addColorStop(0, 'rgba(255,255,255,1)');
  grad.addColorStop(0.25, 'rgba(255,255,255,0.55)');
  grad.addColorStop(1, 'rgba(255,255,255,0)');
  g.fillStyle = grad;
  g.fillRect(0, 0, 64, 64);
  glowTex = new THREE.CanvasTexture(c);
  return glowTex;
}
