# Aşama 32.3a: doğal bitki örtüsü ve zemin dolgusu — adaylar, N-4 karşılaştırması, ölçüm

Tanım: `docs/stages/stage-32.3a.md` (aynen). Plan: `docs/stages/stage-32.3-plan.md`. **Üretim haritasına hiçbir şey
uygulanmadı** (üretim kart shader'ı varsayılanları ve `ground_clutter.gd` çıktısı aynı; `test_cover_scatter` üretim UV testi).
Bütün kareler debug deneme alanından (`--ground-trial`, x = 600, harita dışı; release APK `debug/*` içermez).
Referanslar (K3.png, kamp.png) repoya girmedi. Aday dokular / atlaslar repo dışında (`golem-cache/cand`, `golem-cache/cover`).

Kare adları: `a` oyun kamerası 12:00 · `b` oyun kamerası 18:30 alacakaranlık · `bB` kamera B 18:30 · `n` / `nB` 23:00
fener · `c` yakın plan 12:00 · `L` öneki Düşük (ucuz zemin yolu). Kamera A = oyun kamerası (FOV 28, eğim 30°, 26,3 m);
kamera B = eğim 32°, FOV 50, 11 m. Kamera, sis, ton eşleme ve ışık 32.2.1 N-4 sahnesiyle aynı (değiştirilmedi).
Yeniden üretme: `ATLAS=atlas_mix2 tools/art/cover-n4 OUT V0|V1|V2|V3 medium|low_l1|low_l2 KARELER`,
`tools/art/cover-lineup OUT [G1..G7]`, cihaz `tools/art/cover-device --device SERIAL OUT PROFİL KADEME La|Lb [TEKRAR] [walk]`,
görünürlük `godot --headless -s tools/art/cover-vis.gd -- ATLAS.png ATLAS.json R,G,B PX..`.

## 1. Kaynak ve lisans

Üretimdeki 7 kaynak `tools/assets/sources.json` grup `cover` (URL, CC0, sha256, fiziksel boyut, kullanım, işleme) +
`CREDITS.md` (tutarlı). Adaylar `tools/assets/sources-cand-32.3a.json` (sha kilitli, `GOLEM_SOURCES=... tools/assets/fetch.sh`);
seçilenler 32.3b'de `sources.json`'a taşınır. Hepsi CC0 (Poly Haven, ambientCG); lisansı belirsiz kaynak yok.
İşleme: Blender'da fotoğraf albedosundan kart render (`tools/terrain/cover_cards.py --list`, boyama yok, glTF dönüşümü
korunur), ortak renk düzeltmesi kart shader'ında; taşlar fotogrametri ağı sadeleştirilerek (`stones.json`, ≤ 60 üçgen).

Adaylar (32.3a, `sources-cand-32.3a.json`; ACG tarama öbeklerinde fiziksel boy türün gerçek boyundan tahmin):

| Kaynak | Site | Yazar | Lisans | Fiziksel boyut | Kullanım | sha256 (ilk dosya) |
|---|---|---|---|---|---|---|
| [grass_medium_01](https://polyhaven.com/a/grass_medium_01) | polyhaven | Rob Tuytel, Rico Cilliers | CC0 | 7.27 m | G1 G2 G3 | `eecee74e1e8a…` |
| [grass_medium_02](https://polyhaven.com/a/grass_medium_02) | polyhaven | Rico Cilliers | CC0 | 3.58 m | G1 G2 | `04f7de9ee8e3…` |
| [grass_bermuda_01](https://polyhaven.com/a/grass_bermuda_01) | polyhaven | Rico Cilliers | CC0 | 3.14 m | G1 | `49852f6c41d9…` |
| [nettle_plant](https://polyhaven.com/a/nettle_plant) | polyhaven | Rob Tuytel, Rico Cilliers | CC0 | 1.08 m | G4 | `7b235e323404…` |
| [weed_plant_02](https://polyhaven.com/a/weed_plant_02) | polyhaven | Rob Tuytel, Rico Cilliers | CC0 | 2.12 m | G4 | `695856266b2d…` |
| [shrub_01](https://polyhaven.com/a/shrub_01) | polyhaven | Rico Cilliers | CC0 | 2.59 m | G4 | `82e521fc7210…` |
| [shrub_02](https://polyhaven.com/a/shrub_02) | polyhaven | Rico Cilliers | CC0 | 5.34 m | G4 | `604b8fa35dd3…` |
| [shrub_03](https://polyhaven.com/a/shrub_03) | polyhaven | Rico Cilliers | CC0 | 1.37 m | G4 | `f9ead49dbfb6…` |
| [shrub_04](https://polyhaven.com/a/shrub_04) | polyhaven | Rico Cilliers | CC0 | 0.75 m | G4 | `fc386b9d205b…` |
| [fern_02](https://polyhaven.com/a/fern_02) | polyhaven | Rob Tuytel, Rico Cilliers | CC0 | 1.97 m | G5 | `25168368e55d…` |
| [moss_01](https://polyhaven.com/a/moss_01) | polyhaven | Rob Tuytel | CC0 | 0.84 m | G6 (moss) / Z6 rock feet | `299cb3d3b0db…` |
| [dry_branches_medium_01](https://polyhaven.com/a/dry_branches_medium_01) | polyhaven | Rico Cilliers | CC0 | 1.30 m | G6 twigs | `5a54771ad354…` |
| [bark_debris_01](https://polyhaven.com/a/bark_debris_01) | polyhaven | Greg Zaal, Jenelle van Heerden | CC0 | 1.21 m | G6 twigs / bark | `a44c99178613…` |
| [single_root](https://polyhaven.com/a/single_root) | polyhaven | Jenelle van Heerden | CC0 | 1.84 m | G6 roots | `66580bd5f41e…` |
| [root_cluster_02](https://polyhaven.com/a/root_cluster_02) | polyhaven | Jenelle van Heerden | CC0 | 2.71 m | G6 roots | `7a6c5a9000fb…` |
| [rock_moss_set_01](https://polyhaven.com/a/rock_moss_set_01) | polyhaven | Kless Gyzen | CC0 | 8.01 m | G7 | `747db5f34408…` |
| [rock_moss_set_02](https://polyhaven.com/a/rock_moss_set_02) | polyhaven | Kless Gyzen | CC0 | 8.28 m | G7 | `7596da5a4328…` |
| [stone_01](https://polyhaven.com/a/stone_01) | polyhaven | Dario Barresi, Rico Cilliers | CC0 | 0.15 m | G7 | `c1db61c5793f…` |
| [Foliage001](https://ambientcg.com/view?id=Foliage001) | ambientcg | ambientCG (Lennart Demes) | CC0 | tarama (öbek), boy tahmini (tahmin) | G2 blades | `3a617bfe6abd…` |
| [Foliage002](https://ambientcg.com/view?id=Foliage002) | ambientcg | ambientCG (Lennart Demes) | CC0 | tarama (öbek), boy tahmini (tahmin) | G3 stalks | `e339b04bff17…` |
| [Foliage003](https://ambientcg.com/view?id=Foliage003) | ambientcg | ambientCG (Lennart Demes) | CC0 | tarama (öbek), boy tahmini (tahmin) | G3 | `1b555f5d1fae…` |
| [Foliage004](https://ambientcg.com/view?id=Foliage004) | ambientcg | ambientCG (Lennart Demes) | CC0 | tarama (öbek), boy tahmini (tahmin) | G1 | `c07333f3b188…` |
| [Foliage005](https://ambientcg.com/view?id=Foliage005) | ambientcg | ambientCG (Lennart Demes) | CC0 | tarama (öbek), boy tahmini (tahmin) | G3 | `248a4dc2d457…` |
| [Foliage006](https://ambientcg.com/view?id=Foliage006) | ambientcg | ambientCG (Lennart Demes) | CC0 | tarama (öbek), boy tahmini (tahmin) | G2 | `f96912a8771b…` |
| [Foliage007](https://ambientcg.com/view?id=Foliage007) | ambientcg | ambientCG (Lennart Demes) | CC0 | tarama (öbek), boy tahmini (tahmin) | G1 | `da59e7304648…` |
| [LeafSet030](https://ambientcg.com/view?id=LeafSet030) | ambientcg | ambientCG (Lennart Demes) | CC0 | tarama (öbek), boy tahmini (tahmin) | G6 leaves | `76eac4cc6720…` |
| [LeafSet012](https://ambientcg.com/view?id=LeafSet012) | ambientcg | ambientCG (Lennart Demes) | CC0 | tarama (öbek), boy tahmini (tahmin) | G6 leaves | `83179b63a6fd…` |
| [LeafSet011](https://ambientcg.com/view?id=LeafSet011) | ambientcg | ambientCG (Lennart Demes) | CC0 | tarama (öbek), boy tahmini (tahmin) | G6 leaves | `aeb207d0392d…` |
| [namaqualand_stones_01](https://polyhaven.com/a/namaqualand_stones_01) | polyhaven | Greg Zaal, Jenelle van Heerden | CC0 | 1.02 m | G7 | `640e4506adeb…` |
| [sand_rocks_small_01](https://polyhaven.com/a/sand_rocks_small_01) | polyhaven | Rob Tuytel, Rico Cilliers | CC0 | 4.63 m | G7 | `bc6973bad2d1…` |
| [namaqualand_rocks_01](https://polyhaven.com/a/namaqualand_rocks_01) | polyhaven | Greg Zaal, Jenelle van Heerden | CC0 | 1.45 m | G7 | `82c157caad7d…` |
| [coast_land_rocks_04](https://polyhaven.com/a/coast_land_rocks_04) | polyhaven | Rob Tuytel, Rico Cilliers | CC0 | 11.50 m | G7 | `6b7041af2f0b…` |

## 2. G1-G7 adayları

Dizi kareleri (`lineup/`): her grup bir sırada, arkada golem (2,5 m) ve köylü (1,7 m) ölçek için; `G*_game.jpg` kamera B
oyun uzaklığı, `G*_close.jpg` yakın plan (eğim 22°, 7 m). Hepsi 18:30, Orta, fiziksel boy (kart boyu tarama boyutundan,
0,6-1,6× sınırı; `PHYS=1`). Ölçü sütunları `tools/art/cover-vis.gd`: **kapsam** = hücrede kart shader'ının tuttuğu
texel payı (alfa ≥ 0,4), **mip kaybı** = kamera A'daki tipik 12 px kart boyunda Godot mip zincirinde kalan kapsam,
**parlaklık** = düzeltilmiş kartın doğrusal lüması / Z3-E zemin albedosu (1 = zemin kadar; 2,5-9 arası).

| Aday | Kaynak | Boy (m) | Kapsam | 12 px'te kalan | Parlaklık / zemin | Göz değerlendirmesi |
|---|---|---|---|---|---|---|
| G1-A | grass_medium_01 | 0,14 | %10 | %56 | 2,9 | koyu, zeytin; oyun uzaklığında neredeyse görünmez |
| G1-B | grass_medium_02 | 0,16 | %7 | %52 | 8,0 | ince, soluk krem uç; benek gibi okunur |
| G1-C | grass_bermuda_01 | 0,15 | %11 | %53 | 3,8 | çok ince, sırada seçilmiyor |
| G1-D | Foliage004 (ACG) | 0,17 | %18 | %67 | 7,2 | **soluk** krem-beyaz (önceki tespit doğrulandı) |
| G1-E | Foliage007 (ACG) | 0,19 | %21 | %88 | 8,0 | daha dolu ama **soluk**, kurumuş |
| G2-A | grass_medium_01 | 0,22 | %15 | %84 | 3,5 | koyu zeytin, doğal, en iyi orman otu |
| G2-B | grass_medium_02 | 0,23 | %6 | %62 | 8,9 | çok seyrek, soluk saman uçları |
| G2-C | grass_medium_02 | 0,26 | %7 | %74 | 8,8 | G2-B'ye yakın, biraz dolu |
| G2-D | Foliage006 (ACG) | 0,32 | %20 | %102 | 6,8 | **aşırı parlak yeşil** (doygun), hedefin tersi |
| G2-E | Foliage001 (ACG) | 0,28 | %18 | %80 | 3,8 | mat zeytin-yeşil, dik yapraklar, iyi |
| G3-A | grass_medium_01 kuru | 0,32 | %5 | **%0** | 5,7 | ince kuru sap; oyun uzaklığında **tamamen kayboluyor** |
| G3-B | grass_medium_01 kuru | 0,22 | %15 | %84 | 5,5 | küçük kuru rozet, iyi dolgu |
| G3-C | Foliage003 (ACG) | 0,41 | %20 | %87 | 8,4 | **bozuk**: buruşuk geniş soluk yapraklar, ot değil |
| G3-D | Foliage002 (ACG) | 0,41 | %14 | %59 | 7,0 | dik kuru sap, açık saman |
| G3-E | Foliage005 (ACG) | 0,34 | %29 | %110 | 4,4 | kahve-saman, dolu, kuru ot için en iyi |
| G4-A | nettle_plant | 0,22 | %17 | %83 | 2,7 | koyu ısırgan, doğal |
| G4-B | weed_plant_02 | 0,07 | %43 | %107 | 2,5 | yassı yabani rozet (ölçek düzeltildi: 7 cm), zemine yakın |
| G4-C | shrub_03 | 0,40 | %8 | %47 | 7,5 | ince dallı, soluk; uzakta yarısı kayboluyor |
| G4-D | shrub_03 | 0,30 | %11 | %36 | 8,1 | G4-C'nin küçüğü, en çok kaybolan |
| G4-E | nettle_plant | 0,13 | %27 | %106 | 2,7 | küçük ısırgan, koyu; sırada zor seçiliyor |
| G5-A | fern_02 | 0,27 | %21 | %102 | 2,8 | zeytin eğrelti, doğal |
| G5-B | fern_02 | 0,20 | %37 | %108 | 3,1 | alçak eğrelti, yoğun |
| G5-C | fern_02 | 0,33 | %32 | %104 | 3,1 | geniş eğrelti (0,86 m), kaya dibine iyi |
| G6-A | LeafSet030 (ACG) | 0,47 | %18 | %119 | 7,4 | dağınık kuru yaprak, biraz açık |
| G6-B | LeafSet012 (ACG) | 0,46 | %11 | %104 | 7,8 | yaprak kümesi, iyi |
| G6-C | LeafSet011 (ACG) | 0,48 | %17 | %95 | 5,3 | zeminle aynı tonda, neredeyse görünmez |
| G6-D | dry_branches_medium_01 | 0,78 | %52 | %90 | 2,5 | ince dal, koyu, doğal |
| G6-E | bark_debris_01 | 0,40 | %62 | %101 | 3,2 | kabuk parçası; **soğuk mavi-gri**, düzeltme gerekir |
| G6-F/G | root_cluster_02 | 0,40 | %75 / %69 | ~%105 | 2,0 / 1,7 | kök kümesi (atlasta; dizi karesinde yok) |
| G7-A | namaqualand_stones_01 (ağ) | 0,04-0,15 | — | — | — | koyu, yarı gömük, doğal; en iyi |
| G7-B | namaqualand_rocks_01 (ağ) | 0,08-0,23 | — | — | — | **pembe-somon** çöl taşı, bölge paletine aykırı |
| G7-C | stone_01 (ağ) | 0,07-0,14 | — | — | — | koyu kahve-kızıl, ikinci seçenek |

Kaynak yetersizliği (açıkça): G5 için tek uygun CC0 eğrelti (fern_02; 3 aday aynı kaynağın kırpımları), G7 için 3 uygun
taş seti (diğer adaylar sahil/çöl paletinde), G6 kök için tek kaynak. G1'de mat, koyu ve **dolu** kısa ot yok: koyu olan
(G1-A) zemine karışıyor, dolu olanlar (G1-D/E) soluk.

### Grup başına ilk iki öneri

| Grup | 1. öneri | 2. öneri | Gerekçe |
|---|---|---|---|
| G1 kısa ot | **G1-A** (koyulaştırmadan, küme kartı) | G1-E (yalnız renk düzeltmesiyle: lüma −%50) | G1-A palete uygun ama tek başına görünmez; G1-E kütle verir ama soluk |
| G2 orman otu | **G2-A** | **G2-E** | ikisi de mat zeytin, yüksek kapsam, mip'te kayıpsız; G2-B/C seyrek-soluk, G2-D parlak yeşil |
| G3 kuru ot | **G3-E** | G3-B | dolu, kahve-saman; G3-A uzakta yok oluyor, G3-C bozuk |
| G4 yabani bitki | **G4-A** | G4-B | koyu, doğal; G4-C/D uzakta dağılıyor |
| G5 eğrelti | **G5-A** | G5-C | doğal zeytin, mip kaybı yok; büyük eğrelti (≥ 0,4 m) model işi |
| G6 döküntü | **G6-B + G6-D** | G6-A + G6-F | yaprak + dal; G6-C görünmez, G6-E renk sorunlu |
| G7 taş | **G7-A** | G7-C | koyu, gömük; G7-B renk dışı |

## 3. Atlas hücre bütçesi (2048², 4×4, 512 px hücre, 12 px dolgu + renk taşırma)

Deneme atlasları: `atlas_grass` (G1-G3, 15 hücre), `atlas_plants` (G4-G6, 15 hücre), `atlas_mix2` (V0-V3 için geçici
en iyi karışım, 16 hücre). Taşlar atlasta değil (gerçek ağ, ayrı `stones` dokusu). Önerilen final 16 hücre:

| Hücre | Tür | Varyant | Hücre | Tür | Varyant |
|---|---|---|---|---|---|
| 0-1 | kısa ot | G1-A küme ×2 (farklı kırpım) | 8-9 | yabani bitki | G4-A, G4-B |
| 2-3 | orman otu | G2-A, G2-E | 10-11 | eğrelti | G5-A, G5-C |
| 4-5 | kuru ot | G3-E, G3-B | 12-13 | yaprak | G6-B, G6-A |
| 6 | kısa ot (renk düzeltilmiş) | G1-E | 14 | dal | G6-D |
| 7 | orman otu | G2-A küme (geniş) | 15 | kök | G6-F |

Kontroller (`atlas_mix2`): hücreler arası sızıntı yok (12 px dolgu, renk taşırma), beyaz/siyah kenar yok, yanlış UV yok
(`_cell_uv` metadata ızgarası; test), kesilmiş bitki yok. Mip alfa kapsamı (atlas geneli) mip 0-5: 100 / 99 / 97 / 93 / 87 /
74 %; hücre başına kayıp yukarıdaki tabloda. Uzakta titreşim: keskin alfa (fwidth) + dither solma; kamera A'da göze çarpan
titreşim yok, ince saplı hücreler (G3-A, G4-C/D, G1-B) uzakta kayboluyor (titreşmek yerine). Gereksiz boş alan: ince
ot hücrelerinde kapsam %5-8 (G1-B, G2-B, G3-A) → küme kartına çevrilmeli ya da çıkarılmalı.

## 4. Dağılım (V0-V3) ve kamera A/B

Tutam sayıları (N-4, 70 m alan, 25 chunk): V1 18 050 · V2 31 145 · V3 49 494 (ot sayısı bu turda artırılmadı).
Tür payı (V2): kısa ot %73, orman otu %15, kuru ot %6, yaprak %3, eğrelti/yabani/dal < %1, taş 271.

| Profil | Kamera A 12:00 | Kamera A 18:30 | Kamera B 18:30 | Gece | Yakın |
|---|---|---|---|---|---|
| V0 | `n4/N4-V0-medium_a.jpg` | `n4/N4-V0-medium_b.jpg` | `n4/N4-V0-medium_bB.jpg` | — | — |
| V1 | `n4/N4-V1-medium_a.jpg` | `n4/N4-V1-medium_b.jpg` | `n4/N4-V1-medium_bB.jpg` | — | — |
| V2 | `n4/N4-V2-medium_a.jpg` | `n4/N4-V2-medium_b.jpg` | `n4/N4-V2-medium_bB.jpg` | `n` / `nB` | `c` |
| V3 | `n4/N4-V3-medium_a.jpg` | `n4/N4-V3-medium_b.jpg` | `n4/N4-V3-medium_bB.jpg` | `n` / `nB` | `c` |

Göz değerlendirmesi: kamera A'da V1-V3 örtüsü **soluk açık benekler** olarak okunuyor; K3'teki koyu zeytin tutam kütlesi ve
çıplak toprakla dönüşen yoğun/boş alanlar oluşmuyor. V2 → V3 farkı A'da küçük, B'de belirgin (B'de tutamlar 20-30 px).
Patika merkezi temiz, havada/gömülü bitki, tarla sırası, keskin küme sınırı ve chunk ızgara izi görülmedi.
Gece (`nB`): ay ışığında kartlar zeminden **koyu benekler** veriyor (yukarı normal + zemin parlaması farkı); fener çevresinde
kendinden parlama yok.

## 5. Görünürlük: üretilen ↔ çizilen

| V2, Orta 9-15 m | Kamera A | Kamera B |
|---|---|---|
| üretilen tutam (25 chunk) | 30 874 | 30 874 |
| görüş alanında | 5 502 (%18) | 7 525 (%24) |
| tam görünür (< 9 m) | 1 757 | 1 348 |
| dither ile kısmen | 1 518 | 1 270 |
| solmayla tamamen gizli (> 15 m) | 2 227 (%40) | 4 907 (%65) |
| etkin görünen (keep toplamı) | 2 566 | 1 962 |
| ekranda kart boyu p10 / ortanca / p90 | 9 / 12 / 22 px | 8 / 12 / 22 px |
| aynısı fade 12-20 m: gizli / etkin | 1 126 (%20) / 3 481 | 3 735 (%50) / 2 839 |

V1 / V3 kamera A etkin: 1 559 / 3 809 (V2 2 566). Not: kartlar arası kapanma ve alfa kapsamı bu sayıya girmez
(görünürlük üst sınırı). Görüş alanı dışındaki ve solmuş kartlar çizim çağrısında kalır, köşe aşamasında
kırpılır (köşe maliyeti var, piksel maliyeti yok).

Ölçülenler (V2, kamera A, 1680×1050): kart boyu ortanca **12 px** (p10 9, p90 22), yani fiziksel 12-20 cm tutam bu kamerada
fiziksel olarak doğru ama küçük. Görünürlüğü düşüren nedenler, etki sırasıyla:
1. **Renk kontrastı / tür seçimi:** tutamların %73'ü kısa ot (G1-A %60 / G1-B %40). G1-A zemin kadar koyu (kontrast 2,9) →
   zeminle birleşiyor; G1-B ince ve çok açık (8,0) → yalnız krem uçlar benek olarak kalıyor. Kütle veren koyu-zeytin
   kart (G2-A, G2-E, G3-E, G5) payı küçük.
2. **Mesafe solması:** Orta 9-15 m'de kamera A'da görüş alanındaki tutamların %40'ı tamamen, %28'i dither ile kısmen gizli
   (etkin %47). 12-20 m'de gizli %20, etkin %63 (+%36 görünür tutam, aynı geometri).
3. **Alfa kapsamı / mip:** ince saplı hücreler 12 px'te kapsamın %36-56'sına iniyor, G3-A tamamen kayboluyor (keskin alfa
   eşiği 0,4, kutu filtreli mip). Dolu hücreler (G2-A, G3-E, G5, G6) kayıpsız.
4. Fiziksel boy büyütülmedi (kural): görünürlük boyla değil kütle, kapsam ve renk ile çözülmeli.

## 6. Mesafe solması: 9-15 m (Orta, şimdiki) ↔ 12-20 m

| | 9-15 m | 12-20 m |
|---|---|---|
| Kamera A 12:00 | `n4/N4-V2-medium_a.jpg` | `fade/N4-V2-medium-f12_20_a.jpg` |
| Kamera A 18:30 | `n4/N4-V2-medium_b.jpg` | `fade/N4-V2-medium-f12_20_b.jpg` |
| Kamera B 18:30 | `n4/N4-V2-medium_bB.jpg` | `fade/N4-V2-medium-f12_20_bB.jpg` |

Ölçüm (3 tekrar ortanca, PC Orta): GPU 9-15 m 0,57 / 0,57 ms (A / B) → 12-20 m 0,59 / 0,58 ms (**+0,01-0,02 ms**);
geometri aynı (solma yalnız shader'da). Kamera A etkin görünen tutam +%36, kamera B +%45.
Göz: 12-20 m'de kamera A'nın üst bölgesi ve köşeleri de doluyor; 9-15 m'deki seyrelme halkası kayboluyor.

## 7. Overdraw (şeffaf kart katmanları)

Godot overdraw görünümü (`overdraw/`, `--capture-overdraw`): katman başına toplanır; **alfa kesme ve mesafe solması
yok sayılır**, yani kart dörtgenlerinin en kötü rasterleştirme alanını gösterir (gerçek maliyet değil).

| | Kart dörtgeninin kapladığı ekran (V0'dan fark) | Bu piksellerde ortalama parlaklık V0 → profil |
|---|---|---|
| V2 kamera A | %50 | 0,43 → 0,65 |
| V3 kamera A | %68 | 0,43 → 0,68 |
| V2 kamera B | %49 | 0,45 → 0,69 |
| V3 kamera B | %66 | 0,45 → 0,72 |

Gerçek ek GPU maliyeti (3 tekrar ortanca, PC 1680×1050): V1 +0,05, **V2 +0,09-0,10**, V3 +0,16 ms (A ve B aynı).
Dörtgenler büyük ölçüde boş (ince ot hücrelerinde kapsam %5-8): kapsamı düşük hücreleri sıkı kırpma ya da küme kartına
çevirmek aynı görüntüde piksel işini azaltır. Alfa karıştırma yok (scissor), sıralama maliyeti yok.

## 8. Atlas belleği

V2 kamera A, aynı sahne; `GOLEM_ATLAS` görüntü formatı, veri boyutu ve Godot'un **GPU'da oluşturduğu doku formatı**
(RenderingDevice), Godot sayaçları (doku / video belleği, tüm sahne).

| Atlas (kart 2048² + taş) | Görüntü formatı | Görüntü verisi (mip dahil) | GPU formatı | Doku belleği (sahne) | Video belleği (sahne) |
|---|---|---|---|---|---|
| örtü yok (V0) | — | — | — | 146,0 MB | 202,1 MB |
| sıkıştırmasız RGBA8 | RGBA8 / RGBA8 | 26,7 MB | R8G8B8A8_UNORM | 172,7 MB (+26,7) | 261,7 MB |
| ETC2 (Android içe aktarma biçimi) | ETC2_RGBA8 / ETC2_RGB8 | 6,0 MB | **R8G8B8A8_UNORM** (PC GPU'su ETC2 desteklemiyor: Godot açıp yükledi) | 172,7 MB | 261,7 MB |
| S3TC (masaüstü içe aktarma biçimi) | DXT5 / DXT1 | 6,0 MB | **BC3_UNORM_BLOCK / BC1_RGB_UNORM_BLOCK** | 152,0 MB (+6,0) | 241,0 MB |

Sonuç: sıkıştırma 26,7 → 6,0 MB (−%78); PC'de gerçekten GPU'ya ulaşan biçim S3TC. Video belleği farkı (örtüsüz → örtülü)
ayrıca köşe tamponlarını içerir (atlas dışında V2 +33 MB, V3 +45 MB; tutam sayısıyla doğru orantılı). Üretim atlası (`cover_atlas.png`) içe
aktarmada VRAM sıkıştırmalı (`compress/mode=2`, `s3tc_bptc` + `etc2_astc`, 2048×1024 → 2,8 MB her biçimde, 1 bayt/texel).
Realme 8'de çalışma anı ETC2 denendi (`compress: etc2`, `N4-V2-low_l1-etc2_La`): Godot dışa aktarılmış sürümde ETC2
sıkıştırıcısını içermediği için görüntü RGBA8 kaldı (`img_fmt=5`, `gpu_fmt=R8G8B8A8_UNORM`). Yani deneme sahnesinin cihaz
ölçümleri sıkıştırmasız atlasla (26,7 MB) alındı; **ETC2'nin cihazda GPU'ya ulaştığı doğrulanmadı**. Üretim atlası içe
aktarmada sıkıştırılır (çalışma anı sıkıştırma gerekmez); cihazda GPU formatı kanıtı 32.3b'de üretim yolundan alınacak.

## 9. Düşük L0 / L1 / L2

L0 = örtüsüz (üretim), L1 = golemin ~4 m çevresi çok seyrek (yoğunluk 0,45, solma 2,5-4 m), L2 = ~6 m seyrek (0,6, 4-6 m).
Rüzgâr kapalı, arkadan ışık kapalı. Geometri yalnız yarıçap + 2 m içindeki kümeler için üretilir (uzak kart yok: shader'da
gizlenen köşe / CPU maliyeti oluşmuyor).

Realme 8 (Mali-G52, 2400×1080, vsync açık, debug APK, sıkıştırmasız atlas). Durağan: La 3 tekrar ortanca, Lb 1 koşu.
Ham: `realme8/fps.txt`. Kareler `realme8/`.

| Kare | n | FPS | GPU ms | CPU ms | %1 düşük | DC | tutam | görünen (etkin) | build ms (25 chunk) |
|---|---|---|---|---|---|---|---|---|---|
| L0 (V0) La | 3 | 44,6 | 17,66 | 34,03 | 31,6 | 30 | – | – | – |
| L1 (V2) La | 3 | 46,7 | 16,82 | 34,00 | 31,2 | 31 | 488 | 116 | 59,8 |
| L2 (V2) La | 3 | 43,6 | 18,75 | 34,06 | 32,7 | 33 | 1063 | 373 | 97,1 |
| L0 (V0) Lb | 1 | 57,2 | 14,23 | 33,67 | 35,0 | 30 | – | – | – |
| L1 (V2) Lb | 1 | 44,3 | 18,46 | 33,99 | 31,0 | 31 | 488 | 116 | 58,6 |
| L2 (V2) Lb | 1 | 44,4 | 18,39 | 34,19 | 37,5 | 33 | 1063 | 373 | 93,5 |
| Orta V0 a (bilgi) | 1 | 11,3 | 86,24 | 94,77 | 11,2 | 55 | – | – | – |
| Orta V2 a (bilgi) | 1 | 9,8 | 99,46 | 107,96 | 9,7 | 74 | 31145 | 2584 | 2231,5 |

Sonuç: cihazın kendi gürültüsü (aynı L0 karesinde tekrarlar arası 44-56 FPS, GPU 14-18,6 ms; ısınma/frekans) L1 ve L2
farkından büyük. Ortancalarda L1 ≈ L0, L2 ~+1 ms GPU (gürültü içinde). Ek bellek: atlas +27,9 MB doku, +44 MB video
(sıkıştırmasız; sıkıştırılmış üretim atlasında ~+3-6 MB). Orta, Realme 8'de hedef değil (10-11 FPS, örtü −1,5 FPS).
**Görsel denetim (kareler):** Realme 8 oyun kamerasında L1 ve L2 tutamları **neredeyse seçilmiyor**: kısa ot zeminle
aynı tonda, 13-22 px boyunda; L0 ile L1/L2 kareleri arasında fark yalnız yakından aranınca bulunuyor. Maliyet yok ama
görsel kazanç da yok. **Öneri: şimdilik L0**; L1, 32.3b'deki tür/ton düzeltmesinden (bölüm 14 madde 2-3) sonra cihazda
yeniden değerlendirilsin. Realme 8 ölçümleri tek cihaz, tek oturum.

## 10. Hareketli test (yürüme 3 m/s, koşu 6 m/s, 3 atılma 14 m/s, başlangıca dönüş)

Akışlı chunk (8 m, iş parçacığında üretim, karede en çok 2 chunk ağa dönüşür), yerleşimde golem konumu kullanılmaz
(dünya sabit tohum). Kamera oyun kamerası, golemi izler; rüzgâr kapalı (dönüş karşılaştırması için).

Realme 8, 3 tekrar ortanca (ham `realme8/fps.txt`, GOLEM_WALK). `dönüş farkı` = başlangıç ve dönüş karelerinin ortalama
piksel farkı (0 = aynı; rüzgâr kapalı, kalan fark golem/kamera ara değerlemesi). Başlangıç/dönüş kareleri `realme8/*_walk_{a,b}.jpg`.

| Koşu | FPS | %1 düşük | en uzun kare ms | ortanca kare ms | sıçrama | chunk üretimi | en uzun ağa dönüşüm ms | dönüş farkı |
|---|---|---|---|---|---|---|---|---|
| L0 (örtü gizli) | 42,2 | 16,5 | 117,2 | 24,24 | 1 | 29 | 7,3 | 0,033 |
| L1 | 56,2 | 19,2 | 137,7 | 17,24 | 1 | 29 | 3,4 | 0,033 |
| L2 | 57,9 | 21,3 | 125,0 | 16,67 | 1 | 35 | 2,2 | 0,033 |

Her koşuda tek uzun kare (115-145 ms) örtüden bağımsız (L0'da da var; kaynağı ölçülmedi, düşük cihaz maddesine not).
Ağa dönüşüm karede ≤ 8 ms; dönüş karesi başlangıçla aynı (yerleşim golem konumundan bağımsız). Chunk sınırı boşluğu ve ani
beliriş cihazda görsel olarak değerlendirilemedi: örtü bu kamerada zaten seçilmiyor (bölüm 9). L0'ın daha düşük FPS'i ısınma sırası (önce koştu), örtü etkisi değil.

## 11. Performans (3 tekrar, ortanca)

PC (RTX 4060 Ti, 1680×1050, vsync kapalı, ısınma ve shader derlemesi ölçüm penceresinin dışında: kare 10 sn bekler, son
4 sn ölçülür). Her satır 3 bağımsız koşunun ortancası (ham: `data/perf_rep1-3.txt`; GPU tekrarlar arası ±0,01 ms).
CPU = viewport CPU çizim süresi + süreç süresi. `build ms` = 25 chunk'ın toplam üretimi (tek iş parçacığında, statik sahne),
`görünen (etkin)` = GOLEM_VIS.

| Kare | n | FPS | GPU ms | CPU ms | %1 düşük FPS | DC | primitif | tutam | kart | üçgen | build ms | en kötü chunk ms | görünen (etkin) |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| N4-V0-medium_a | 3 | 1079 | 0.48 | 1.73 | 720 | 55 | 284k | – | – | – | – | – | – |
| N4-V0-medium_bB | 3 | 1080 | 0.47 | 1.77 | 720 | 44 | 281k | – | – | – | – | – | – |
| N4-V1-medium_a | 3 | 1059 | 0.53 | 1.77 | 720 | 73 | 327k | 18050 | 35417 | 81850 | 319 | 23.0 | 1559 |
| N4-V1-medium_bB | 3 | 1079 | 0.53 | 1.71 | 749 | 64 | 323k | 18050 | 35417 | 81850 | 325 | 23.3 | 1241 |
| N4-V2-medium_a | 3 | 1042 | 0.57 | 1.85 | 720 | 75 | 359k | 31145 | 60733 | 147475 | 499 | 31.4 | 2566 |
| N4-V2-medium_bB | 3 | 1042 | 0.57 | 1.79 | 720 | 67 | 357k | 31145 | 60733 | 147475 | 496 | 31.2 | 1962 |
| N4-V3-medium_a | 3 | 1023 | 0.64 | 1.95 | 720 | 77 | 412k | 49494 | 95429 | 255860 | 751 | 43.1 | 3809 |
| N4-V3-medium_bB | 3 | 1038 | 0.63 | 1.90 | 720 | 68 | 411k | 49494 | 95429 | 255860 | 763 | 42.7 | 2850 |
| N4-V2-medium-f12_20_a | 3 | 1058 | 0.59 | 1.78 | 720 | 75 | 359k | 31145 | 60733 | 147475 | 493 | 31.5 | 3481 |
| N4-V2-medium-f12_20_bB | 3 | 1070 | 0.58 | 1.80 | 720 | 67 | 357k | 31145 | 60733 | 147475 | 500 | 31.8 | 2839 |
| N4-V0-medium_La | 3 | 1199 | 0.13 | 1.36 | 834 | 30 | 97k | – | – | – | – | – | – |
| N4-V2-low_l1_La | 3 | 1188 | 0.13 | 1.42 | 855 | 31 | 99k | 488 | 976 | 1952 | 13 | 6.9 | 116 |
| N4-V2-low_l2_La | 3 | 1187 | 0.13 | 1.41 | 849 | 33 | 102k | 1063 | 2126 | 4252 | 21 | 10.1 | 373 |

Özet (PC Orta, kamera A): örtü eki **V1 +0,05 ms, V2 +0,09 ms, V3 +0,16 ms GPU** (bütçe ≤ 0,3 ms: üçü de içinde);
CPU farkı ≤ 0,2 ms; çizim çağrısı örtüsüz V0 55 → V2 75 (görünen chunk başına en çok 1 kart + 1 taş yüzeyi, atlas tek doku;
üretim örtüsünün chunk düzeniyle aynı: chunk başına ek çağrı yok); %1 düşük FPS ekran sınırında (720 = 1,4 ms) değişmiyor.
PC Düşük (L0/L1/L2) GPU 0,13 ms'de ayırt edilemiyor: karar Realme 8 ölçümüyle (bölüm 9).

## 12. Bilinen sorunlar

| Sorun | Nerede | Durum |
|---|---|---|
| Örtü oyun kamerasında **soluk açık benekler**; koyu tutam kütlesi yok | A 12:00 / 18:30 | açık: tür seçimi + renk (bölüm 5, 14) |
| Baskın kısa ot (G1-A) zeminle aynı tonda, G1-B yalnız uçları görünür | V1-V3 | açık: G1 seçimi kullanıcıda |
| Gece ay ışığında kartlar zeminden koyu benekler | `N4-V2-medium_nB` | açık: kart normali/ay ışığı dengesi 32.3b'de ölçülecek |
| 9-15 m solma kamera A'da görüşteki tutamların %40'ını gizliyor, ekran kenarında seyrelme | A | 12-20 m önerisi (+0,02 ms) |
| İnce saplı hücreler mip'te kayboluyor (G3-A tamamen, G4-C/D yarı) | uzak | kapsam korumalı mip ya da hücre çıkarılır |
| G3-C bozuk görünüm, G2-D parlak yeşil, G1-D/E soluk, G6-E soğuk gri, G7-B pembe | dizi kareleri | adaylardan elenir / renk düzeltmesi |
| G4-B fiziksel ölçek (önceki tur) | dizi | **düzeltildi** (7 cm yassı rozet) |
| Yürüyüş testlerinde çıkışta segfault (worker görevleri) | PC | **düzeltildi** (`_exit_tree` görev bekleme) |
| Önceki Düşük yürüyüşünde ~120 FPS tavanı | PC | yeniden üretilmedi (3 tekrar 1140-1190 FPS); pencere örtülmesi olası |
| Kartların yandan görünmesi, havada/gömülü bitki, tarla sırası, chunk boşluğu, beyaz/siyah kenar | — | görülmedi |
| Golemi örten bitki | — | yok (en uzun tutam 0,45 m; golem 2,5 m) |
| Düşük L1/L2 örtüsü Realme 8 oyun kamerasında seçilmiyor | `realme8/` | açık: ton/tür düzeltmesi sonrası yeniden (bölüm 9) |
| Deneme sahnesinde cihazda çalışma anı ETC2 yok (RGBA8 kaldı) | Realme 8 | açık: üretim yolundan doğrulanacak (bölüm 8) |
| Cihaz yürüyüşünde koşu başına tek 115-145 ms kare | Realme 8, L0 dahil | açık: örtü dışı, kaynak ölçülmedi |

## 13. K3 referansıyla kalan farklar

- **Kütle ve ton:** K3'te çim kümeleri koyu zeytin, içten dışa ton değişimi olan halılar; bizde tek tek açık uçlu tutamlar.
  Fark tür ve renkte; sayıda değil (V3'te bile kütle oluşmuyor).
- **Geniş ölçek:** K3'te 5-20 m çıplak toprak / yoğun çim adaları; bizde makro gürültü var ama solma çemberi ve düşük
  kontrast bunu okunur kılmıyor.
- **Kenarlar:** K3'te patika kenarı ve kaya dibinde belirgin uzun ot / eğrelti şeridi; bizde eğrelti ve yabani bitki payı
  < %1 (yakınlık kuralı var, yoğunluk düşük).
- **Döküntü:** K3'te turuncu-kahve yaprak dağılımı orman tarafında belirgin; G6 yaprakları doğru tonda ama az.
- **Taşlar:** K3'teki yosunlu orta boy kayalar Aşama 33 işi; G7 küçük taşları doğru boyda, sahnede seyrek.
- Atmosfer/ışık (sis, sıcak fener havuzu) bu aşamanın dışında; değiştirilmedi.

## 14. Öneriler

1. **Dağılım: V2** (V3'ün görsel kazancı A'da küçük, maliyeti 1,8×; V1 seyrek). Sayı artırılmadan görünürlük için:
2. **Tür karışımı:** kısa ot payı %73 → ~%40; boşalan pay G2-A / G2-E / G3-E küme kartlarına (aynı tutam sayısı, daha
   dolu hücre). Kaya ve ağaç dibinde eğrelti / yabani bitki yoğunluğu ×2 (yalnız `cover.json`).
3. **Renk:** kart ortalama lümasını zemine göre en çok ~3× ile sınırla (`cover_cards.py` hücre başına ton eşitleme;
   açık uçlu G1-B/G2-B/C çıkar). Kart shader'ı değişmez.
4. **Orta solma 12-20 m** (+0,02 ms GPU, aynı geometri; şimdiki Yüksek değeri). Yüksek için 15-24 m ayrıca ölçülmeli.
5. **Atlas:** önerilen 16 hücre (bölüm 3), ince hücreler kapsam korumalı mip ile ya da çıkarılarak; içe aktarma VRAM
   sıkıştırmalı (ETC2 / S3TC, 4 MB / 2048²).
6. **Düşük: şimdilik L0** (bölüm 9: L1/L2'nin Realme 8'de ölçülebilir maliyeti yok ama örtü karede seçilmiyor; L1 ton düzeltmesinden sonra yeniden).
7. Bunların hepsi 32.3b işi; bu aşamada üretim haritasına uygulanmadı.

## 15. Kullanıcı seçim şablonu

```
G1:
G2:
G3:
G4:
G5:
G6:
G7:
Dağılım: V1 / V2 / V3
Düşük: L0 / L1 / L2
Notlar:
```
