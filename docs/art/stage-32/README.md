# Aşama 32 pilot: zemin kökten (köprü + kamplar, x -77..73, z -109..41)

`tools/art/stage-shots` (SHOT_PLACES="bridge camp"), Orta kademe, aynı kamera konumları; gündüz 11:00 / alacakaranlık 18:30 / gece 23:00.
Her hücrede sol = aşama başı (31.1 yapısı), sağ = pilot.

| Yer | Gündüz | Alacakaranlık | Gece |
|---|---|---|---|
| Köprü oyun mesafesi | ![](pilot/bridge_far_day_start.jpg) ![](pilot/bridge_far_day_after.jpg) | ![](pilot/bridge_far_dusk_start.jpg) ![](pilot/bridge_far_dusk_after.jpg) | ![](pilot/bridge_far_night_start.jpg) ![](pilot/bridge_far_night_after.jpg) |
| Köprü yakın | ![](pilot/bridge_near_day_start.jpg) ![](pilot/bridge_near_day_after.jpg) | ![](pilot/bridge_near_dusk_start.jpg) ![](pilot/bridge_near_dusk_after.jpg) | ![](pilot/bridge_near_night_start.jpg) ![](pilot/bridge_near_night_after.jpg) |
| Kamp oyun mesafesi | ![](pilot/camp_far_day_start.jpg) ![](pilot/camp_far_day_after.jpg) | ![](pilot/camp_far_dusk_start.jpg) ![](pilot/camp_far_dusk_after.jpg) | ![](pilot/camp_far_night_start.jpg) ![](pilot/camp_far_night_after.jpg) |
| Kamp yakın | ![](pilot/camp_near_day_start.jpg) ![](pilot/camp_near_day_after.jpg) | ![](pilot/camp_near_dusk_start.jpg) ![](pilot/camp_near_dusk_after.jpg) | ![](pilot/camp_near_night_start.jpg) ![](pilot/camp_near_night_after.jpg) |

## Referans karşılaştırması (tools/art/ref-stats; ref5-9 repoda değil, yalnız sayılar; öğe değil nitelik)
| Kare | doygunluk | yakın yerel kontrast (std) |
|---|---|---|
| ref5-ref9 (toprak, taş patika, kümeli çimen, çakıl, çamur) | 0,28-0,55 | 0,10-0,22 |
| köprü yakın gündüz önce → sonra | 0,17 → 0,29 | 0,10 → 0,11 |
| kamp yakın gündüz önce → sonra | 0,31 → 0,39 | 0,13 → 0,16 |
Gece kamp sıcak alan %0,53 → %0,95 (ref1 %0,51); alacakaranlık sepya yerine soğuk arduvaz.

Teknikler: `docs/art/GROUND_DIAGNOSIS.md` (tanı), `tools/terrain/` (C erozyon + splat pişirme), perf `docs/perf/tab-s10-fe-2026-12-13-stage32-pilot.md`.
