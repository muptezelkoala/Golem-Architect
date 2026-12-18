# Görev 07 — dekor ve gölge bütçesi (2026-12-18)

## Teşhis (Orta, `--diag-at` A/B, GPU ms farkı; Realme 8 / Tab S10 FE)
| Kalem | Köy Realme | Köy tablet | Kamp / köprü tablet | Not |
|---|---|---|---|---|
| Tüm dekor (`nodecor`) | −31 (127 → 96) | −3,5 | −0 / −1,4 | 80-90 çizim, ~130k ilkel (gölge dahil) |
| Köy evleri (`f_house`) | −19 | −1,3 | — | 6 ev, 23 çizim, PBR, büyük ekran alanı |
| Güneş gölgesi (`noshadow`) | −15 | −0,1 | −0,7 / −1,2 | ~100 gölge çizimi, ilkellerin yarısı |
| Zemin örtüsü (`nocover`) | −8 | 0 | −1,7 / −3,0 | alfa kart overdraw |
| Props / kaya / çalı / ağaç | −7 / −3 / −3 / −4 | ≤ 1 | ≤ 1 | aile başına |
Düşük'te güneş gölgesi ve örtü zaten yok; Realme Düşük maliyeti ölçekten bağımsız ~28 ms (0,55 → 0,40 ölçekte de aynı).

## Değişiklik (view.json / cover.json kademe verisi)
- Küçük dekor gölge dökmez (`ArtAssets.big_caster`: ağaç, ev, kule, büyük kaya/duvar, çadır, çit kazığı, tezgâh döker).
- Güneş gölgesi mesafesi Orta 40, Yüksek 50 m (tema 60); dekor görüş mesafesi 60 / 75 / 90 m (32 m blok merkezinden).
- Orta/Yüksek: golemden 12 / 18 m'den uzak bloklarda bitki LOD2 (CPU seçimi; `visibility_range_begin` MultiMesh'te uzak kopyayı gizliyordu).
- Örtü: Orta yoğunluk 1,0 → 0,75, solma 12-20 → 10-17 m; Yüksek 1,2 → 1,0, 15-24 → 13-21 m.
- Dinamik 3B çözünürlük (`render/auto_scale.gd`): GPU 14 ms bütçesini aşınca ölçek 0,05 adımla iner (Düşük 0,45, Orta 0,5, Yüksek 0,6'ya dek), rahatlayınca çıkar; 3 s bekleme. `--art-diag noautoscale`.
- Walkthrough: `--diag-list`, aile A/B (`f_<aile>`, `s_small`), `decor_stats`, `scale3d`.

## Ölçüm (aynı rota, gündüz, izole perftest; önce = Görev 06 son ölçümü)
| Cihaz / kalite | FPS | %1 low | GPU ms | çizim | ilkel | ölçek |
|---|---|---|---|---|---|---|
| Realme 8 Düşük | 28,4 → 29,7 (soğuk turda 31,2) | 15,4 → 15,9 (19,3) | 30,4 → 28,4 | 162 | 103k → 102k | 0,55 → 0,40-0,45 |
| Realme 8 Orta | 9,0 → 14,4 | 6,8 → 7,7 | 109,9 → 66,4 | 278 → 238 | 406k → 340k | 0,70 → 0,50 |
| Tab S10 FE Orta | 50,5 → 59,8 | 31,8 → 42,7 | 17,2 → 11,5 | 265 → 234 | 388k → 333k | 0,70 → 0,50-0,70 |
| Tab S10 FE Yüksek | 42,0 → 50,9 | 27,8 → 31,1 | 20,4 → 17,0 | 267 → 240 | 420k → 376k | 0,70 → 0,60 |
Hedefler: Yüksek ≥ 50 tuttu; tablet Orta 59,8 / %1 42,7 (hedef 60 / 45, sınırda); Realme Düşük 30 sınırda, %1 25 ve Orta 20 tutmadı.
Realme Düşük tepeleri köy ve güney yolu dövüşleri (15-28 düşman, ~450 parçacık), ölçekle düşmüyor: sıradaki iş düşman/parçacık maliyeti.
PC Orta (köprü/köy/kamp): çizim 215-248 → 172-206, ilkel 358-422k → 271-354k. Görsel: küçük nesnelerin gölgesi yok, uzak bitkiler LOD2; belirgin bozulma yok.
Cihaz sıcaklıkları: Realme 29,2-34,5 °C, tablet 28,3-28,9 °C (son tur; ilk tur Realme 29,2 °C ile Düşük 31,2 / %1 19,3).
