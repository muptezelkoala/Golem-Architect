// Shared pastel palette transform for imported decor.
// Works in sRGB 0..1. Goal: "stylized but close to natural": muted, soft,
// slightly lifted colors; teal/aqua greens become sage greens.

function rgbToHsl(r, g, b) {
  const max = Math.max(r, g, b);
  const min = Math.min(r, g, b);
  const l = (max + min) / 2;
  if (max === min) return [0, 0, l];
  const d = max - min;
  const s = l > 0.5 ? d / (2 - max - min) : d / (max + min);
  let h;
  if (max === r) h = (g - b) / d + (g < b ? 6 : 0);
  else if (max === g) h = (b - r) / d + 2;
  else h = (r - g) / d + 4;
  return [h * 60, s, l];
}

function hslToRgb(h, s, l) {
  const c = (1 - Math.abs(2 * l - 1)) * s;
  const hp = (((h % 360) + 360) % 360) / 60;
  const x = c * (1 - Math.abs((hp % 2) - 1));
  const [r, g, b] = hp < 1 ? [c, x, 0] : hp < 2 ? [x, c, 0] : hp < 3 ? [0, c, x] : hp < 4 ? [0, x, c] : hp < 5 ? [x, 0, c] : [c, 0, x];
  const m = l - c / 2;
  return [r + m, g + m, b + m];
}

/**
 * sRGB in -> pastel sRGB out.
 * opts.tealTo: re-hue teal/green pixels to this hue instead of sage (e.g. roofs).
 */
export function pastel(r, g, b, opts = {}) {
  let [h, s, l] = rgbToHsl(r, g, b);
  // Light surfaces (plaster, stone) of a part -> a chosen tone; dark wood frames stay.
  if (opts.lightTo && l > 0.5) {
    const t = opts.lightTo;
    return hslToRgb(t.h, t.s, Math.min(1, t.l + (l - 0.7) * 0.35));
  }
  if (opts.tealTo !== undefined && h >= 130 && h <= 192) {
    return hslToRgb(opts.tealTo, Math.min(1, s * 0.42), Math.min(1, 0.13 + l * 0.72));
  }
  // Chroma, not HSL saturation: very light tints get a misleadingly high s.
  if (Math.max(r, g, b) - Math.min(r, g, b) < 0.16) {
    // Near-neutral (stones, metal, plaster): soft warm-grey, never chalk white
    // and never pushed into the foliage hue rule below.
    const ls = l > 0.6 ? 0.08 + l * 0.66 : 0.13 + l * 0.76;
    // Optional: paint neutral parts as another material (e.g. metal -> wood).
    if (opts.greyTo) return hslToRgb(opts.greyTo.h, opts.greyTo.s, Math.min(1, opts.greyTo.l + (l - 0.5) * 0.3));
    return hslToRgb(35, s * 0.35, Math.min(1, ls));
  }
  if (h >= 130 && h <= 192) {
    // Kenney's teal/aqua foliage -> sage green (keeps relative light/dark).
    h = 92 + ((h - 130) / 62) * 40;
    s *= 0.42;
  } else if (h >= 60 && h < 130) {
    s *= 0.48;
  } else if (h >= 192 && h <= 250) {
    // Water / blue accents: soft sky blue.
    s *= 0.45;
  } else if (h >= 12 && h < 45 && s > 0.35) {
    // Orange (Kenney bark / dirt) -> natural muted brown.
    h = 26;
    s *= 0.3;
    l *= 0.78;
  } else {
    // Other warm hues (petals, roof tiles): gentle.
    s *= 0.55;
  }
  l = 0.13 + l * 0.76;
  return hslToRgb(h, Math.min(1, s), Math.min(1, l));
}

export const srgbToLinear = (c) => (c <= 0.04045 ? c / 12.92 : Math.pow((c + 0.055) / 1.055, 2.4));
export const linearToSrgb = (c) => (c <= 0.0031308 ? c * 12.92 : 1.055 * Math.pow(c, 1 / 2.4) - 0.055);
