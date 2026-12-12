# Malzeme kütüphanesi (Aşama 30.5+31)

CC0 fotogrametri PBR setleri (Poly Haven, ambientCG), tek renk düzeltmesinden geçmiş, oyunda kullanılan küçültülmüş sürümler.
Kural: CLAUDE.md kural 4 (dokular kütüphaneden; model geometrisi projeye özgü). Lisans ve yazarlar: `CREDITS.md`.

## Hat
1. `tools/assets/resolve.py`: seçim listesi (ad, grup, kaynak, varlık) → `tools/assets/sources.json` (indirme adresi, yazar, fiziksel boyut).
2. `tools/assets/fetch.sh [--lock]`: önbelleğe indirir (`~/.cache/golem-assets`, git dışı), sha256 doğrular (`--lock` ilk kaydı yazar).
3. `blender -b --factory-startup --python tools/assets/process.py`: ortak renk düzeltmesi (`tools/assets/grade.json`) +
   paketleme → `godot/assets/materials/`. Ölçümler `godot/assets/materials/library.json`. Ardından `"$GODOT" --headless --path godot --import`.
4. `python3 -I tools/assets/credits.py` → `CREDITS.md`.

## Renk düzeltmesi (ART_DIRECTION paleti, VISUAL_STANDARD §1 albedo aralıkları)
Sırayla: büyük ölçekli parlaklık kayması giderme (bulanık lümaya bölme, `flatten`; döşeme tekrarını gizler) → doygunluk (`sat`,
doğrusal) → soğuk kaydırma (`cool`: R −%3,5, B +%2) → isteğe bağlı renklendirme (`tint`: kül, kemik) → hedef ortalama sRGB lüma
(`mean`, yinelemeli pozlama) → yerel kontrast (`contrast`, lüma üssü) → yumuşak tavan (grup üst sınırının altında p98) → pürüzlülük
aralığı (`rough`). Gruplar: zemin 0,06–0,30, iklim 0,05–0,60 (kar), nesne 0,08–0,55 (sıva/kemik ≤ 0,55), kaya 0,10–0,38.

## Biçim
- **Nesne / kaya** (`assets/materials/<ad>/`): `albedo.webp` (sRGB), `normal.webp` (OpenGL = Godot yönü, içe aktarma `normal_map=1`),
  `orm.webp` (R AO, G pürüzlülük, B metal). 1K kaynak; oyunda nesneler 512 (`process/size_limit`, VISUAL_STANDARD "aile 512"), kaya 1K.
  `data/art/pbr.json` ailesinde `"lib": "<ad>"` ile kullanılır (Aşama 30.5+31: `rock`).
- **Zemin / iklim** yalnız biyom dizilerinde (`assets/materials/biomes/<biyom>_alb.webp` = albedo + pürüzlülük A,
  `<biyom>_nrm.webp` = normal xy + AO + yükseklik A; dikey şerit, Texture2DArray, ETC2 + mipmap). Ilıman biyom 1024/katman
  (11 katman), debug biyomları 512/katman.
- Doku yoğunluğu: zemin katmanı `biomes.json` "tile" metresinde (2,0–4,5 m → 1024 px ile 230–510 texel/m, standart ≥ 128);
  kaya triplanar 3 m (340 texel/m); nesneler fiziksel ölçekte (`size_m`).

## Malzemeler (27)
| Ad | Grup | Kaynak | Boyut (m) | Lüma ort. / p98 | Pürüzlülük | Konum |
|---|---|---|---|---|---|---|
| forest_soil | ground | polyhaven: forest_ground_04 | 3.15 | 0.115 / 0.195 | 0.901 | biyom dizisi: temperate |
| packed_earth | ground | polyhaven: stony_dirt_path | 2.17 | 0.14 / 0.293 | 0.874 | biyom dizisi: temperate, snow, ash |
| mud | ground | polyhaven: brown_mud_02 | 1.3 | 0.09 / 0.148 | 0.749 | biyom dizisi: temperate, swamp |
| moss | ground | ambientcg: Ground037 | 2.1 | 0.13 / 0.195 | 0.75 | biyom dizisi: temperate, swamp |
| leaf_litter | ground | polyhaven: dry_decay_leaves | 2.0 | 0.125 / 0.184 | 0.806 | biyom dizisi: temperate, swamp |
| dry_heath | ground | polyhaven: withered_grass | 2.0 | 0.155 / 0.227 | 0.808 | biyom dizisi: temperate |
| grass | ground | polyhaven: sparse_grass | 2.0 | 0.13 / 0.215 | 0.943 | biyom dizisi: temperate, swamp |
| gravel | ground | polyhaven: rocks_ground_01 | 2.0 | 0.173 / 0.264 | 0.769 | biyom dizisi: temperate, snow, ash |
| paving | ground | polyhaven: grey_stone_path | 1.8 | 0.189 / 0.252 | 0.755 | biyom dizisi: temperate |
| scree | ground | polyhaven: rocks_ground_05 | 3.0 | 0.178 / 0.265 | 0.715 | biyom dizisi: temperate, snow, ash |
| pebbles | ground | polyhaven: river_small_rocks | 2.9 | 0.17 / 0.235 | 0.839 | biyom dizisi: temperate |
| snow | climate | polyhaven: snow_01 | 2.0 | 0.499 / 0.554 | 0.8 | biyom dizisi: snow |
| frozen_soil | climate | ambientcg: Snow015 | 0.02 | 0.3 / 0.451 | 0.602 | biyom dizisi: snow |
| bog_mud | climate | polyhaven: brown_mud_03 | 1.3 | 0.07 / 0.121 | 0.527 | biyom dizisi: swamp |
| reeds | climate | ambientcg: ThatchedRoof001A | 0.02 | 0.19 / 0.247 | 0.696 | biyom dizisi: swamp |
| ash | climate | polyhaven: dirt | 2.0 | 0.17 / 0.215 | 0.944 | biyom dizisi: ash |
| burnt_soil | climate | polyhaven: burned_ground_01 | 1.0 | 0.075 / 0.21 | 0.519 | biyom dizisi: ash |
| stone_brick | object | polyhaven: stone_wall_04 | 1.7 | 0.2 / 0.294 | 0.922 | `assets/materials/stone_brick/` |
| plaster | object | polyhaven: white_plaster_rough_01 | 1.0 | 0.38 / 0.486 | 0.822 | `assets/materials/plaster/` |
| planks | object | polyhaven: weathered_brown_planks | 1.8 | 0.16 / 0.231 | 0.654 | `assets/materials/planks/` |
| old_wood | object | polyhaven: rough_wood | 0.5 | 0.18 / 0.269 | 0.51 | `assets/materials/old_wood/` |
| bark | object | polyhaven: pine_bark | 2.0 | 0.13 / 0.18 | 0.707 | `assets/materials/bark/` |
| fabric | object | ambientcg: Fabric061 | 0.4 | 0.3 / 0.436 | 0.839 | `assets/materials/fabric/` |
| leather | object | ambientcg: Leather030 | 0.45 | 0.12 / 0.166 | 0.571 | `assets/materials/leather/` |
| rusty_metal | object | polyhaven: rust_coarse_01 | 2.2 | 0.17 / 0.25 | 0.775 | `assets/materials/rusty_metal/` |
| bone | object | polyhaven: dry_ground_01 | 4.0 | 0.419 / 0.5 | 0.829 | `assets/materials/bone/` |
| rock | rock | polyhaven: rock_wall_08 | 1.8 | 0.2 / 0.296 | 0.839 | `assets/materials/rock/` |

## Biyom sistemi (`godot/data/biomes.json`, `render/ground_layers.gd`, `render/shaders/terrain.gdshader`)
- Biyom = katmanlar (≤ 12, malzeme + metre/karo + ıslaklık), bölgeler, renk düzeltmesi (`grade`), sis/ışık çarpanları.
- Köşe başına ekolojik alanlar: nem (`damp` = su yakınlığı + alçak arazi + çukur + orman gölgesi), su, eğim, yükseklik, çukur/sırt,
  yol ve yol kenarı, köy/kamp (`settle`), yapı yakınlığı (`built`: harabe, ev, çit, kamp eşyası), ağaç yoğunluğu (`forest`, gerçek ağaç
  yerleşiminden), uçurum, çok düşük frekanslı bükülmüş bölge alanları (`zone`). Gürültü yalnız bölge kenarlarını kırar (shader: iki ölçekli).
- Bölgeler (ılıman): yol, yerleşim, su kenarı, orman, sırt, çayır, fundalık; her bölge kendi katman karışımını yerel terimlerle kurar
  (çukurda çamur/yosun, yol kenarında çakıl, harabe dibinde moloz çakılı, sırtta kayalık).
- Shader: katman başına ayrı ölçek; en güçlü iki katman, ağırlıklar üçüncüye göre (sıra değişiminde dikiş yok); yükseklik tabanlı karışım
  (ot toprak çatlaklarından, toprak çakıl aralarından çıkar; `blend_depth` geniş geçiş); stokastik döşeme; ıslak katmanda birikinti.
- Kar, bataklık, kül tanımlı ama dünyada yok (`placed: false`): `--material-sheet biomes` debug alanında görülür.
- Denetim: `tools/map-audit` (bölge × katman tablosu + oyun ekranı başına baskın katman sayısı).
- Örtü (`render/ground_clutter.gd`) aynı ağırlıkları malzeme adıyla okur.

## Debug sayfaları
- `--material-sheet library` (kütüphane: zemin katmanları + nesne/kaya küre ve blok), `--material-sheet biomes` (4 biyom, 18 m alan);
  oyunun ışığında (`--time H --time-scale 0`), örn. `tools/art/device-shot x.png "--no-menu --material-sheet library --time 11 --time-scale 0"`.
