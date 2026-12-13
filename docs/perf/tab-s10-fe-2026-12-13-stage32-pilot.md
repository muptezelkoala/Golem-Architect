# Aşama 32 pilot performans (Tab S10 FE, Mobile, soğuk cihaz = termal ≤ 1, walkthrough gündüz)

| Yapı / kademe | ort. FPS / %1 | GPU ms | not |
|---|---|---|---|
| 31.1 kontrol (c2fa639), Orta | 59,9 / 48,4 | 13,5 | aynı gün, aynı rota |
| 32 ilk hal, Orta | 46,2 | 18,9 | kartlar büyük/yoğun, 0,5 m halka, tam baskın normal |
| 32 Düşük | 60,0 / 59,5 | 11,3 | örtü yok, ağ 1 m |
| 32 Orta (son) | 57,2 / 30,9 | 15,4 | pilot ayakları 59-60, köy (pilot dışı) 48-50 |
| 32 Orta gece | 57,5 / 33,4 | 15,2 | |
| 32 Yüksek (son) | 51,2 / 31,1 | 17,4 | 31.1: 59,7 |
| 32 Orta 10 dk ısınma | 53,0 / 31,5 | 17,0 | >50 ms 0 kare, sonda termal 2 (31.1: 59,4 / 29,7, 39 takılma, termal 3) |

A/B (Orta): 0,5 m yakın halka +1,6 ms ve LOD yeniden kurulum takılmaları → Orta/Yüksek 1 m; tam baskın normal ~0,5 ms → Orta'da kapalı;
kartlar köyde 2,3 ms → yerleşimde çiğnenmiş zemin + Orta solma 9/15 m → ~0; arazi shader'ı (terrainflat) 4,3 ms, tek tek kapatmalar
(alan/yüzey okuması, 3. katman, yol UV'si) ölçülebilir değil: kalan +2 ms splat yolunun temel maliyeti. Geometri: Orta prims 231k → 260k.
APK 75 MB (height.bin 1,5 MB + splat.bin 2,5 MB + kart atlası 1 MB).
