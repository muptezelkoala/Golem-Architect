# Tab S10 FE · 6b craft (materyal drop) öncesi / sonrası (2026-12-08)

Orta kalite, DR kapalı, 32 düşman, 3 × 60 sn (medyan), tam ekran, fps30 kapalı, varsayılan uzuvlar.
`npm run bench:tab -- --only q=medium,dr=off,enemies=32,reps=3[,pickups=20] --tag before2|after2|mats20`.
Ham veri: `data/2026-12-08-{before2,after2,mats20}-*.json`.

| Koşu | Ort FPS | %1 low | Hitch | En uzun kare (ms) | Üçgen (k) | Draw call | Spike |
|---|---|---|---|---|---|---|---|
| Önce (uzuv drop) | 60,1 | 47,2 | 1 | 119,4 | 294 | 206 | 5 |
| Sonra (materyal drop) | 60,1 | 46,1 | 2 | 122,9 | 295 | 207 | 7 |
| Sonra + 20 materyal yığını sürekli | 60,1 | 47,2 | 1 | 128,3 | 293 | 205 | 6 |

- Materyal yığınları aynı tek `InstancedMesh` (en çok 24 örnek): yerde yığın varken 1 draw call. "Sonra"da +1 draw / +1k üçgen: materyal drop'u uzuv drop'undan sık (düşman başına birkaç zar), yer daha sık dolu.
- %1 low farkları koşular arası oynama içinde (tek koşular 44,4–47,2).
