# Zincir sonrası ilerleme: Sv 10'a kadar (5g)

Aynı bot (`tools/bot/bot.ts`, `npx tsx tools/bot/run-q10.ts`): başlangıç zincirini bitirir, sonra kamplarda farm yapar ve atölyede uzuv üretip takar; Sv 10'a ya da toplam 30 sim dakikaya kadar. Profiller ve kurallar `baseline-q1.md` ile aynı; değerler değiştirilmedi.

**Üretim kuralı:** yükseltme = takılı olandan daha yüksek nadirlikte uzuv (hiçbir slot boş değil: varsayılan uzuvlar sıradan). Eldeki materyal herhangi bir yükseltmeye yetince bot atölyeye yürür, yetenlerin en yüksek nadirliklisini üretir (eşitlikte recipes.json sırası) ve golem ekranındaki gibi takar (eski uzuv envantere döner). Statlar yeni koşudaki gibi yeniden hesaplanır, can oranı korunur. Uzuvların seviye değeri (Sv 3/6/10) oyunda kilit değil, bot da uygulamaz.

**Farm kuralı:** bir sonraki yükseltmelerden eksiği en az olanı hedef alır; o eksik materyallerin beklenen verimi / mesafe en yüksek kampa gider (boş kamp ×0,35). Yolda 9 u içindeki düşmanla savaşır, 14 u içindeki ganimeti toplar.

## ideal: seviye başına süre (Sv'ye ulaşılan sim dakikası)

| Seed | Sv 2 | Sv 3 | Sv 4 | Sv 5 | Sv 6 | Sv 7 | Sv 8 | Sv 9 | Sv 10 | Bitiş | Ölüm (zincir sonrası) | Alınan hasar (zincir sonrası) | Üretilen uzuv |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| 1 | 0,24 | 0,54 | 2,49 | 4,66 | 10,66 | 23,55 | — | — | — | 30 dk (Sv 7) | 0 (0) | 146 (91) | 10 |
| 2 | 0,24 | 0,52 | 2,45 | 6,64 | 10,90 | 23,66 | — | — | — | 30 dk (Sv 7) | 0 (0) | 129 (81) | 9 |
| 3 | 0,23 | 0,52 | 2,47 | 4,61 | 11,12 | 22,48 | — | — | — | 30 dk (Sv 7) | 0 (0) | 136 (102) | 11 |
| 4 | 0,24 | 0,54 | 2,49 | 4,65 | 11,12 | 23,94 | — | — | — | 30 dk (Sv 7) | 0 (0) | 105 (42) | 10 |
| 5 | 0,24 | 0,51 | 2,45 | 5,65 | 10,47 | 21,88 | — | — | — | 30 dk (Sv 7) | 0 (0) | 140 (99) | 10 |
| **medyan** | 0,24 | 0,52 | 2,47 | 4,66 | 10,90 | 23,55 | — | — | — | | 0 | 136 | 10 |

Seviye arası medyan süre (dk): 1→2 0,24, 2→3 0,29, 3→4 1,95, 4→5 2,17, 5→6 6,00, 6→7 12,76, 7→8 —, 8→9 —, 9→10 —. Zincir bitişi medyan 4,49 dk.

### ideal: üretilen uzuvlar (sim dk, Sv)

- seed 1: Rünlü Gözcü (rare) 4,50 dk Sv 4; Rünlü Adım (Sol) (rare) 4,87 dk Sv 5; Yarık Kâhin (epic) 7,79 dk Sv 5; Rünlü Kalkan Kol (rare) 8,74 dk Sv 5; Rünlü Kalkan Gövde (rare) 11,42 dk Sv 6; Rünlü Adım (Sağ) (rare) 14,11 dk Sv 6; Rünlü Tokmak (rare) 17,34 dk Sv 6; Yarık Sıçrayış (Sol) (epic) 19,99 dk Sv 6; Yarık Pençe (Sol) (epic) 25,61 dk Sv 7; Yarık Sıçrayış (Sağ) (epic) 28,43 dk Sv 7
- seed 2: Rünlü Gözcü (rare) 6,84 dk Sv 5; Rünlü Kalkan Kol (rare) 8,39 dk Sv 5; Yarık Kâhin (epic) 11,70 dk Sv 6; Rünlü Adım (Sol) (rare) 13,23 dk Sv 6; Rünlü Adım (Sağ) (rare) 16,09 dk Sv 6; Rünlü Kalkan Gövde (rare) 18,11 dk Sv 6; Yarık Pençe (Sol) (epic) 22,06 dk Sv 6; Rünlü Tokmak (rare) 26,08 dk Sv 7; Yarık Sıçrayış (Sol) (epic) 27,57 dk Sv 7
- seed 3: Rünlü Gözcü (rare) 4,44 dk Sv 4; Rünlü Kalkan Kol (rare) 4,79 dk Sv 5; Yarık Kâhin (epic) 6,33 dk Sv 5; Rünlü Adım (Sol) (rare) 8,42 dk Sv 5; Rünlü Adım (Sağ) (rare) 10,15 dk Sv 5; Yarık Sıçrayış (Sol) (epic) 11,86 dk Sv 6; Rünlü Kalkan Gövde (rare) 16,29 dk Sv 6; Rünlü Tokmak (rare) 19,14 dk Sv 6; Yarık Pençe (Sol) (epic) 20,75 dk Sv 6; Yarık Sıçrayış (Sağ) (epic) 22,34 dk Sv 6; Yarık Pençe (Sağ) (epic) 26,03 dk Sv 7
- seed 4: Rünlü Gözcü (rare) 4,48 dk Sv 4; Rünlü Kalkan Kol (rare) 4,84 dk Sv 5; Yarık Kâhin (epic) 11,90 dk Sv 6; Rünlü Kalkan Gövde (rare) 13,63 dk Sv 6; Rünlü Adım (Sol) (rare) 15,73 dk Sv 6; Rünlü Adım (Sağ) (rare) 18,03 dk Sv 6; Rünlü Tokmak (rare) 19,51 dk Sv 6; Yarık Sıçrayış (Sol) (epic) 21,54 dk Sv 6; Yarık Sıçrayış (Sağ) (epic) 23,82 dk Sv 6; Yarık Pençe (Sol) (epic) 27,69 dk Sv 7
- seed 5: Rünlü Kalkan Kol (rare) 5,99 dk Sv 5; Rünlü Gözcü (rare) 6,92 dk Sv 5; Rünlü Adım (Sol) (rare) 10,33 dk Sv 5; Yarık Kâhin (epic) 11,22 dk Sv 6; Rünlü Adım (Sağ) (rare) 12,16 dk Sv 6; Rünlü Tokmak (rare) 14,21 dk Sv 6; Yarık Sıçrayış (Sol) (epic) 16,83 dk Sv 6; Rünlü Kalkan Gövde (rare) 21,72 dk Sv 6; Yarık Sıçrayış (Sağ) (epic) 23,79 dk Sv 7; Yarık Pençe (Sol) (epic) 28,80 dk Sv 7

### ideal: materyal birikimi (taşınan, 5 dakikada bir, seed medyanı)

| Dk | Kemik | Kumaş | Demir Hurdası | Deri | Taş | Tahta |
|---|---|---|---|---|---|---|
| 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| 5 | 16 | 3 | 4 | 1 | 2 | 4 |
| 10 | 34 | 6 | 2 | 2 | 1 | 14 |
| 15 | 56 | 4 | 2 | 4 | 2 | 29 |
| 20 | 60 | 4 | 2 | 4 | 1 | 40 |
| 25 | 60 | 2 | 3 | 1 | 4 | 49 |
| 30 | 60 | 5 | 1 | 2 | 7 | 54 |

Taşınan miktar = toplanan − üretimde harcanan − teslim edilen (yığın sınırı: materials.json). Koşu Sv 10'da biterse sonraki satırlar boş.

### ideal: nerede ne kadar kaldı (sim dk)

| Seed | east | köy | southwest | west | yol |
|---|---|---|---|---|---|
| 1 | 15,02 | 1,35 | 2,62 | 9,47 | 1,54 |
| 2 | 14,22 | 1,22 | 3,18 | 9,99 | 1,39 |
| 3 | 14,84 | 1,43 | 5,36 | 6,79 | 1,59 |
| 4 | 17,80 | 1,33 | 0,93 | 8,38 | 1,56 |
| 5 | 17,00 | 1,43 | 0,93 | 9,05 | 1,59 |

Kamp: kamp merkezine ≤ 12 u; köy: güvenli bölge içi; yol: ikisi de değil. Tüm koşu (zincir dahil).

## human: seviye başına süre (Sv'ye ulaşılan sim dakikası)

| Seed | Sv 2 | Sv 3 | Sv 4 | Sv 5 | Sv 6 | Sv 7 | Sv 8 | Sv 9 | Sv 10 | Bitiş | Ölüm (zincir sonrası) | Alınan hasar (zincir sonrası) | Üretilen uzuv |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| 1 | 0,39 | 0,82 | 2,52 | 5,17 | 11,62 | 23,42 | — | — | — | 30 dk (Sv 7) | 0 (0) | 505 (375) | 9 |
| 2 | 0,39 | 0,83 | 2,05 | 5,34 | 10,36 | 25,05 | — | — | — | 30 dk (Sv 7) | 1 (1) | 599 (470) | 9 |
| 3 | 0,38 | 0,81 | 1,94 | 5,92 | 10,65 | 22,89 | — | — | — | 30 dk (Sv 7) | 1 (0) | 544 (284) | 9 |
| 4 | 0,35 | 0,78 | 1,76 | 5,13 | 10,30 | 22,21 | — | — | — | 30 dk (Sv 7) | 1 (1) | 630 (445) | 9 |
| 5 | 0,34 | 0,77 | 1,93 | 4,40 | 10,37 | 22,88 | — | — | — | 30 dk (Sv 7) | 0 (0) | 478 (316) | 10 |
| **medyan** | 0,38 | 0,81 | 1,94 | 5,17 | 10,37 | 22,89 | — | — | — | | 1 | 544 | 9 |

Seviye arası medyan süre (dk): 1→2 0,38, 2→3 0,43, 3→4 1,16, 4→5 3,29, 5→6 5,17, 6→7 12,24, 7→8 —, 8→9 —, 9→10 —. Zincir bitişi medyan 5,34 dk.

### human: üretilen uzuvlar (sim dk, Sv)

- seed 1: Rünlü Kalkan Kol (rare) 5,63 dk Sv 5; Rünlü Gözcü (rare) 9,12 dk Sv 5; Rünlü Adım (Sol) (rare) 10,71 dk Sv 5; Rünlü Adım (Sağ) (rare) 12,39 dk Sv 6; Yarık Kâhin (epic) 13,03 dk Sv 6; Rünlü Tokmak (rare) 16,55 dk Sv 6; Yarık Pençe (Sol) (epic) 20,13 dk Sv 6; Rünlü Kalkan Gövde (rare) 25,25 dk Sv 7; Yarık Sıçrayış (Sol) (epic) 27,39 dk Sv 7
- seed 2: Rünlü Gözcü (rare) 5,80 dk Sv 5; Rünlü Kalkan Kol (rare) 6,21 dk Sv 5; Rünlü Adım (Sol) (rare) 7,42 dk Sv 5; Yarık Kâhin (epic) 7,83 dk Sv 5; Rünlü Adım (Sağ) (rare) 12,25 dk Sv 6; Yarık Sıçrayış (Sol) (epic) 16,83 dk Sv 6; Yarık Sıçrayış (Sağ) (epic) 22,18 dk Sv 6; Rünlü Tokmak (rare) 24,87 dk Sv 6; Yarık Pençe (Sol) (epic) 28,42 dk Sv 7
- seed 3: Rünlü Gözcü (rare) 6,25 dk Sv 5; Rünlü Kalkan Kol (rare) 6,30 dk Sv 5; Rünlü Adım (Sol) (rare) 7,92 dk Sv 5; Rünlü Adım (Sağ) (rare) 9,07 dk Sv 5; Yarık Kâhin (epic) 9,67 dk Sv 5; Rünlü Kalkan Gövde (rare) 11,39 dk Sv 6; Rünlü Tokmak (rare) 18,48 dk Sv 6; Yarık Pençe (Sol) (epic) 23,04 dk Sv 7; Yarık Pençe (Sağ) (epic) 28,27 dk Sv 7
- seed 4: Yarık Pençe (Sol) (epic) 8,46 dk Sv 5; Rünlü Adım (Sol) (rare) 8,52 dk Sv 5; Rünlü Gözcü (rare) 8,93 dk Sv 5; Rünlü Adım (Sağ) (rare) 11,08 dk Sv 6; Yarık Kâhin (epic) 12,34 dk Sv 6; Rünlü Kalkan Gövde (rare) 16,43 dk Sv 6; Rünlü Tokmak (rare) 21,83 dk Sv 6; Yarık Sıçrayış (Sol) (epic) 26,56 dk Sv 7; Yarık Sıçrayış (Sağ) (epic) 29,93 dk Sv 7
- seed 5: Rünlü Gözcü (rare) 4,13 dk Sv 4; Rünlü Kalkan Kol (rare) 4,18 dk Sv 4; Rünlü Adım (Sol) (rare) 5,77 dk Sv 5; Rünlü Adım (Sağ) (rare) 8,13 dk Sv 5; Yarık Kâhin (epic) 9,93 dk Sv 5; Rünlü Kalkan Gövde (rare) 11,13 dk Sv 6; Yarık Sıçrayış (Sol) (epic) 14,43 dk Sv 6; Rünlü Tokmak (rare) 18,91 dk Sv 6; Yarık Pençe (Sol) (epic) 22,39 dk Sv 6; Yarık Pençe (Sağ) (epic) 27,65 dk Sv 7

### human: materyal birikimi (taşınan, 5 dakikada bir, seed medyanı)

| Dk | Kemik | Kumaş | Demir Hurdası | Deri | Taş | Tahta |
|---|---|---|---|---|---|---|
| 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| 5 | 20 | 2 | 5 | 2 | 7 | 17 |
| 10 | 33 | 1 | 0 | 2 | 1 | 17 |
| 15 | 47 | 0 | 3 | 1 | 3 | 29 |
| 20 | 60 | 1 | 2 | 5 | 1 | 43 |
| 25 | 60 | 1 | 3 | 3 | 8 | 44 |
| 30 | 60 | 5 | 1 | 3 | 3 | 61 |

Taşınan miktar = toplanan − üretimde harcanan − teslim edilen (yığın sınırı: materials.json). Koşu Sv 10'da biterse sonraki satırlar boş.

### human: nerede ne kadar kaldı (sim dk)

| Seed | east | köy | southwest | west | yol |
|---|---|---|---|---|---|
| 1 | 17,09 | 2,29 | 3,70 | 5,15 | 1,77 |
| 2 | 9,75 | 2,29 | 0,57 | 15,62 | 1,77 |
| 3 | 21,59 | 2,06 | 0,40 | 4,44 | 1,51 |
| 4 | 15,31 | 2,03 | 5,60 | 5,61 | 1,45 |
| 5 | 17,05 | 2,20 | 1,93 | 7,33 | 1,50 |

Kamp: kamp merkezine ≤ 12 u; köy: güvenli bölge içi; yol: ikisi de değil. Tüm koşu (zincir dahil).

## Uzatma: aynı koşular 150 sim dk sınırıyla (Sv 8–10 ne zaman)

| Profil | Seed | Sv 7 | Sv 8 | Sv 9 | Sv 10 | Üretilen uzuv (son üretim dk) | Ölüm |
|---|---|---|---|---|---|---|---|
| ideal | 1 | 23,55 | 52,64 | 109,65 | 150 dk'da yok | 18 (91,87) | 0 |
| ideal | 2 | 23,66 | 53,56 | 110,33 | 150 dk'da yok | 18 (96,49) | 0 |
| ideal | 3 | 22,48 | 51,27 | 108,62 | 150 dk'da yok | 18 (95,77) | 0 |
| ideal | 4 | 23,94 | 51,51 | 107,04 | 150 dk'da yok | 18 (91,16) | 0 |
| ideal | 5 | 21,88 | 50,79 | 108,23 | 150 dk'da yok | 18 (94,15) | 0 |
| human | 1 | 23,42 | 52,72 | 112,95 | 150 dk'da yok | 18 (102,69) | 1 |
| human | 2 | 25,05 | 53,65 | 110,90 | 150 dk'da yok | 18 (92,47) | 4 |
| human | 3 | 22,89 | 52,65 | 110,43 | 150 dk'da yok | 18 (95,14) | 2 |
| human | 4 | 22,21 | 52,03 | 111,43 | 150 dk'da yok | 17 (103,38) | 4 |
| human | 5 | 22,88 | 53,11 | 110,41 | 150 dk'da yok | 18 (98,95) | 1 |

18 üretim = 6 slotun nadir + destansı + efsanevi uzvunun hepsi.

**Bulgu (değer değiştirilmedi):** Sv 7'den sonra ilerleme duruyor. Başlangıç bölgesindeki düşmanlar Sv 1–3 (minion 1, rogue/mage 2, warrior 3); levels.json levelDiff (grace 2, below 0,25, minShare 0,1) ile Sv 7 golem minion'dan 1 XP (10 × 0,1), warrior'dan 15 XP (30 × 0,5) alıyor, Sv 7→8 için 900 XP gerekiyor (≈ 60 warrior). Bu bölgede Sv 10 pratikte ulaşılamaz; daha yüksek seviyeli düşman/bölge yok. Uzuv tarifleri ise ~95 dk'da tükeniyor (malzeme darboğazı değil, XP darboğazı).

Ham veri: `docs/balance/data/baseline-q10-<profil>-seed<N>.json` (levelAt, crafts, matsByMin, stay; 30 dk koşuları).
