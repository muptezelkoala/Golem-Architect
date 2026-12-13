# Aşama 31.1: referansa göre atmosfer + zemin + performans (Tab S10 FE)

`tools/art/stage-shots` sabit koordinatlar (köprü 19,-56; kamp `--shot camp`; köy 26,-8; vahşi -55,40; su 47,-64; ref = köprü zoom 1,8),
oyun mesafesi + yakın (`*_near_*`), gündüz 11:00 / alacakaranlık 18:30 / gece 23:00, Orta kademe. `base/` = aşama başı (ffa07c5 APK), `after/` = son hal.
Not: 30.5-31 base'deki "köprü" adlı nokta doğma noktasıydı; bu aşamada tüm yerler koordinatla sabit.

## Önce | sonra (her hücrede sol aşama başı, sağ son hal)
| Yer | Gündüz | Alacakaranlık | Gece |
|---|---|---|---|
| Ref açısı (köprü geniş, zoom 1,8) | ![](base/ref_far_day_0.jpg) ![](after/ref_far_day_B.jpg) | ![](base/ref_far_dusk_0.jpg) ![](after/ref_far_dusk_B.jpg) | ![](base/ref_far_night_0.jpg) ![](after/ref_far_night_B.jpg) |
| Köprü | ![](base/bridge_far_day_0.jpg) ![](after/bridge_far_day_B.jpg) | ![](base/bridge_far_dusk_0.jpg) ![](after/bridge_far_dusk_B.jpg) | ![](base/bridge_far_night_0.jpg) ![](after/bridge_far_night_B.jpg) |
| Kamp | ![](base/camp_far_day_0.jpg) ![](after/camp_far_day_B.jpg) | ![](base/camp_far_dusk_0.jpg) ![](after/camp_far_dusk_B.jpg) | ![](base/camp_far_night_0.jpg) ![](after/camp_far_night_B.jpg) |
| Köy | ![](base/village_far_day_0.jpg) ![](after/village_far_day_B.jpg) | ![](base/village_far_dusk_0.jpg) ![](after/village_far_dusk_B.jpg) | ![](base/village_far_night_0.jpg) ![](after/village_far_night_B.jpg) |
| Vahşi | ![](base/wild_far_day_0.jpg) ![](after/wild_far_day_B.jpg) | ![](base/wild_far_dusk_0.jpg) ![](after/wild_far_dusk_B.jpg) | ![](base/wild_far_night_0.jpg) ![](after/wild_far_night_B.jpg) |
| Su kenarı | ![](base/water_far_day_0.jpg) ![](after/water_far_day_B.jpg) | ![](base/water_far_dusk_0.jpg) ![](after/water_far_dusk_B.jpg) | ![](base/water_far_night_0.jpg) ![](after/water_far_night_B.jpg) |

## ref1 ölçümü (tools/art/ref-stats; ref1 repoda değil, yalnız sayılar)
| Kare | p10 | p50 | p90 | doygunluk | sıcak % | uzak ort. | uzak std | ön std | ort. RGB |
|---|---|---|---|---|---|---|---|---|---|
| **ref1** (hedef) | 0.047 | 0.160 | 0.286 | 0.200 | 0.51 | 0.194 | 0.085 | 0.095 | 0.185 0.161 0.158 |
| aşama başı gündüz | 0.176 | 0.282 | 0.325 | 0.085 | 0.01 | 0.312 | 0.016 | 0.088 | 0.276 0.269 0.255 |
| aşama başı alacakaranlık | 0.070 | 0.101 | 0.123 | 0.543 | 0.00 | 0.110 | 0.009 | 0.044 | 0.080 0.100 0.171 |
| aşama başı gece | 0.060 | 0.097 | 0.112 | 0.618 | 0.00 | 0.102 | 0.011 | 0.054 | 0.068 0.096 0.170 |
| sonra gündüz | 0.078 | 0.189 | 0.286 | 0.186 | 0.02 | 0.200 | 0.039 | 0.126 | 0.200 0.188 0.171 |
| sonra alacakaranlık | 0.077 | 0.130 | 0.207 | 0.278 | 0.02 | 0.143 | 0.028 | 0.076 | 0.167 0.130 0.123 |
| sonra gece (ARA EK: nötr gri) | 0.059 | 0.106 | 0.155 | 0.274 | 0.01 | 0.110 | 0.018 | 0.076 | 0.106 0.108 0.134 |

Ölçüm: ref açısı (köprü, zoom 1,8), HUD dışı alan (x 0,2-0,75, y 0,06-0,62); doygunluk HSV ortalaması (koyu piksellerde abartılı: gece mavisi düşük kromada da yüksek çıkar).


ref1 ile yan yana kareler yalnız yerelde değerlendirildi (ref görseli repoya girmez).

## ARA EK (kullanıcı, aşama içinde)
1. Gece maviden nötr-soğuk griye: ay ışığı #b0b3ba, ortam #5a5d63, sis #2a2d33; mavi yalnız gölge tabanında (LUT lift #0e1018).
2. Meşale / fener / kamp ateşi zemin havuzu: gerçek ışık enerjisi ~%30-60 ve menzil ~%10-15 arttı, zayıflama 1,2 → 1,0, sahte zemin parıltısı alfası +%30-45
   (boyutu artırmak gece %1 low'u 46 → 29-31'e düşürdü, geri alındı). Pencere ışık kaynağı oyunda yok (yapılar Aşama 33).
3. Gece gölge tabanı: ortam enerjisi 4,4 → 5,0, LUT kazancı açıldı (gece p10 0,039 → 0,059).
4. Döşeme tekrarı: zemin karoları 8 yön (4 dönüş × ayna), döşeme katmanında karoya hizalı olmayan taş tonu + ek yerlerinde kir lekesi.
