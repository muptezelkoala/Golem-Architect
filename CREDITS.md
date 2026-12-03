# Asset Credits

All third-party 3D assets are **CC0 1.0 (public domain)**. Attribution is not
required, but we credit the authors anyway.

| Pack | Author | License | Used for | Source |
|---|---|---|---|---|
| KayKit Character Pack: Skeletons 1.0 | Kay Lousberg | CC0 | Enemies + animations | https://github.com/KayKit-Game-Assets/KayKit-Character-Pack-Skeletons-1.0 |
| Nature Kit 2.1 | Kenney (kenney.nl) | CC0 | Trees, bushes, flowers, rocks, logs, mushrooms | https://opengameart.org/content/nature-kit |
| Fantasy Town Kit 2.0 | Kenney (kenney.nl) | CC0 | Houses (4 variants), well, fences, lantern, cart, stalls | https://opengameart.org/content/fantasy-town-kit |

Font: **Cinzel** by Natanael Gama, SIL Open Font License 1.1 (bundled via `@fontsource/cinzel`).

The golem itself is generated procedurally in code (`src/render/golem/`).

Kenney models are recolored to the game's pastel palette and baked to vertex
colors by `tools/assets/kenney.mjs` + `tools/assets/palette.mjs`.

The optimized files in `public/models/` are produced by `npm run assets`
(`tools/assets/build.mjs` + `tools/assets/manifest.json`).
