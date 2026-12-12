# Asset Credits

**Godot oyunu (godot/, Aşama 26'dan beri tek sürüm):** üçüncü taraf model, doku, ikon yok; hepsi `tools/art/` betikleriyle üretilir. Motor: Godot Engine (MIT), test: GUT (MIT, `godot/addons/gut`). Aşağıdaki varlıklar yalnız dondurulmuş TypeScript sürümüne (`legacy-ts/`) aittir.

All third-party 3D assets are **CC0 1.0 (public domain)**. Attribution is not
required, but we credit the authors anyway.

| Pack | Author | License | Used for | Source |
|---|---|---|---|---|
| KayKit Character Pack: Skeletons 1.0 | Kay Lousberg | CC0 | Enemies + animations | https://github.com/KayKit-Game-Assets/KayKit-Character-Pack-Skeletons-1.0 |
| Nature Kit 2.1 | Kenney (kenney.nl) | CC0 | Trees, bushes, flowers, rocks, logs, mushrooms | https://opengameart.org/content/nature-kit |
| Fantasy Town Kit 2.0 | Kenney (kenney.nl) | CC0 | Houses (4 variants), well, fences, lantern, cart, stalls | https://opengameart.org/content/fantasy-town-kit |

Font: **Cinzel** by Natanael Gama, SIL Open Font License 1.1 (bundled via `@fontsource/cinzel`).

The golem itself was generated procedurally in code (`legacy-ts/src/render/golem/`).

Kenney models are recolored to the game's pastel palette and baked to vertex
colors by `tools/assets/kenney.mjs` + `tools/assets/palette.mjs`.

The optimized files in `public/models/` are produced by `npm run assets`
(`tools/assets/build.mjs` + `tools/assets/manifest.json`).

## Simgeler (Aşama 20, yalnız TS sürümü; Aşama 26'dan beri `legacy-ts/`)
- Alt sekme çubuğu ve pencere şeridi simgeleri: [Phosphor Icons](https://phosphoricons.com) 2.1.1, duotone ağırlığı (`map-trifold`, `backpack`, `scroll`, `book-open`, `lightning`), © 2023 Phosphor Icons, MIT Lisansı. SVG dosyaları `legacy-ts/src/assets/icons/phosphor/`, lisans metni `legacy-ts/LICENSE-phosphor-icons.txt`. Ayarlar → "Hakkında / Atıflar" satırında anılır.

Godot (Aşama 23.6+): üçüncü taraf model/doku/ikon yok; tüm varlıklar (Aşama 25'ten beri sekme ikonları dahil: `tools/art/make_icons.gd`) `tools/art/` betikleriyle üretilir (`docs/CREDITS.md`). Phosphor yalnız dondurulmuş TS sürümünde kalır (yukarıdaki bölüm).
