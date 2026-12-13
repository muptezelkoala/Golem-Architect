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
| Yer / saat | aşama başı p50 / p90 | A | C | C ortalama RGB |
|---|---|---|---|---|
| bridge day | 0.202 / 0.321 | 0.168 / 0.336 | 0.169 / 0.333 | 0.202 0.184 0.161 |
| bridge night | 0.126 / 0.247 | 0.062 / 0.185 | 0.061 / 0.184 | 0.064 0.082 0.141 |
| bridge dusk | 0.059 / 0.172 | 0.028 / 0.143 | 0.039 / 0.174 | 0.058 0.068 0.112 |
| village day | 0.380 / 0.646 | 0.212 / 0.508 | 0.214 / 0.507 | 0.302 0.256 0.221 |
| village night | 0.238 / 0.627 | 0.149 / 0.476 | 0.146 / 0.446 | 0.234 0.201 0.234 |
| village dusk | 0.196 / 0.603 | 0.144 / 0.462 | 0.160 / 0.474 | 0.248 0.210 0.230 |
| wild day | 0.258 / 0.326 | 0.166 / 0.223 | 0.166 / 0.223 | 0.151 0.140 0.128 |
| wild night | 0.094 / 0.137 | 0.058 / 0.093 | 0.058 / 0.093 | 0.041 0.060 0.117 |
| wild dusk | 0.032 / 0.071 | 0.027 / 0.053 | 0.033 / 0.065 | 0.033 0.045 0.088 |

Orta bölge (x 0,25-0,75, y 0,2-0,6), 4 px adım. Zemin gündüz p50 0,20-0,38 → 0,17-0,21 (kullanıcı gözlemi 1: bej-beyaz zemin); gece soğuk mavi ay ışığı, sıcak yalnız ateşte.
Görüntü kareleri Orta kademe (bench varsayılanı).


## Forward+ / Mobile
Forward+ yan yana görüntü yok: B1 ölçümünde kural dışı kaldı (Orta kademede bile 41,6 FPS / %1 29,1), ayrıntı
`docs/perf/tab-s10-fe-2026-12-12-renderer.md`. Referans (ref1) yan yana karesi: referans dosyaları tablette bulunamadı, gelince eklenecek.
