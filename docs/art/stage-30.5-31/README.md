# Aşama 30.5+31: kütüphane + biyom + ışık/render (Tab S10 FE görüntüleri)

Sabit kamera seti (`tools/art/stage-shots`): köprü, kamp, köy, vahşi (-55,40), su kenarı (47,-64); oyun mesafesi (far) + yakın (near, zoom 0,4);
gündüz 11:00, gece 23:00, alacakaranlık 18:30. Dosya adı `<yer>_<far|near>_<day|night|dusk>_<etiket>.jpg`.

| Klasör | İçerik |
|---|---|
| `base/` (etiket 0) | Aşama başı (abcc7c2 APK, eski 9 katman zemin, ACES, renk ortamı) |
| `A/` (etiket A) | Parça A sonrası: CC0 kütüphane + veri odaklı biyom + kütüphane kayası; B'nin ilk kod hali açık (AgX + ilk LUT: gece ateşi solgundu, sonra düzeltildi) |
| `C/` (etiket C) | Son hal: B ayarı (AgX, sıcak vurgu korunan LUT, ay ≥ 28°, gök ortam/yansıma, problar) + C (albedo tavanı, kütüphane düzeltmesi) |

## Üçlü karşılaştırma (aşama başı / A sonrası / C sonrası)
| Yer | Gündüz | Gece | Alacakaranlık |
|---|---|---|---|
| Köprü | ![](base/bridge_far_day_0.jpg) ![](A/bridge_far_day_A.jpg) ![](C/bridge_far_day_C.jpg) | ![](base/bridge_far_night_0.jpg) ![](A/bridge_far_night_A.jpg) ![](C/bridge_far_night_C.jpg) | ![](base/bridge_far_dusk_0.jpg) ![](A/bridge_far_dusk_A.jpg) ![](C/bridge_far_dusk_C.jpg) |
| Kamp | ![](base/camp_far_day_0.jpg) ![](A/camp_far_day_A.jpg) ![](C/camp_far_day_C.jpg) | ![](base/camp_far_night_0.jpg) ![](A/camp_far_night_A.jpg) ![](C/camp_far_night_C.jpg) | ![](base/camp_far_dusk_0.jpg) ![](A/camp_far_dusk_A.jpg) ![](C/camp_far_dusk_C.jpg) |
| Köy | ![](base/village_far_day_0.jpg) ![](A/village_far_day_A.jpg) ![](C/village_far_day_C.jpg) | ![](base/village_far_night_0.jpg) ![](A/village_far_night_A.jpg) ![](C/village_far_night_C.jpg) | ![](base/village_far_dusk_0.jpg) ![](A/village_far_dusk_A.jpg) ![](C/village_far_dusk_C.jpg) |
| Vahşi | ![](base/wild_far_day_0.jpg) ![](A/wild_far_day_A.jpg) ![](C/wild_far_day_C.jpg) | ![](base/wild_far_night_0.jpg) ![](A/wild_far_night_A.jpg) ![](C/wild_far_night_C.jpg) | ![](base/wild_far_dusk_0.jpg) ![](A/wild_far_dusk_A.jpg) ![](C/wild_far_dusk_C.jpg) |
| Su kenarı | ![](base/water_far_day_0.jpg) ![](A/water_far_day_A.jpg) ![](C/water_far_day_C.jpg) | ![](base/water_far_night_0.jpg) ![](A/water_far_night_A.jpg) ![](C/water_far_night_C.jpg) | ![](base/water_far_dusk_0.jpg) ![](A/water_far_dusk_A.jpg) ![](C/water_far_dusk_C.jpg) |

Yakın kareler (`*_near_*`) aynı klasörlerde.

## Kütüphane ve biyom debug sayfaları
`--material-sheet library` (zemin katmanları 2,4 m karo; nesne/kaya malzemeleri fiziksel boyutta) ve `--material-sheet biomes`
(ılıman / kar / bataklık / kül; kar, bataklık ve kül tanımlı ama haritada yok).

| | Gündüz | Gece |
|---|---|---|
| Kütüphane (A ışığı) | ![](A/library_11.jpg) | ![](A/library_23.jpg) |
| Biyomlar (A ışığı) | ![](A/biomes_11.jpg) | ![](A/biomes_23.jpg) |
| Kütüphane (son ışık) | ![](C/library_11.jpg) | ![](C/library_23.jpg) |
| Biyomlar (son ışık) | ![](C/biomes_11.jpg) | ![](C/biomes_23.jpg) |

## Ölçümler (3B alan, HUD hariç orta bölge; sRGB lüma)
LUMA_TABLE

## Forward+ / Mobile
Forward+ yan yana görüntü yok: B1 ölçümünde kural dışı kaldı (Orta kademede bile 41,6 FPS / %1 29,1), ayrıntı
`docs/perf/tab-s10-fe-2026-12-12-renderer.md`. Referans (ref1) yan yana karesi: referans dosyaları tablette bulunamadı, gelince eklenecek.
