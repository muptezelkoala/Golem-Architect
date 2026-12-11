# Godot Aşama 23.6 — kare dengesi + dünya stilleri (Galaxy Tab S10 FE, tam ekran)

Koşul: debug APK, Orta (MSAA kapalı, 3B ölçek 0,75, arazi detay 0, gölge tek bölme 2048), VAT + üretilmiş iskelet V1,
dövüş bench'i (s23 ile aynı), 64 düşman, 30 sn dikey senk. açık + 30 sn kapalı, 1 koşu. Ham dosyalar:
`docs/perf/data/godot-bench-2026-12-11-*-s{1,2,3}-thr*-n64.json`.

| Stil | sim iş parçacığı | FPS | %1 low | ana iş parçacığında sim ms/kare | sim ms/adım | CPU görünüm ms | CPU render ms | GPU ms | draw | üçgen/kare | bellek statik / video MB |
|---|---|---|---|---|---|---|---|---|---|---|---|
| S1 | kapalı (önce) | 60,0 | 56,9 | 2,27 | 4,02 | 5,1 | 0,66 | 7,8 | 158 | 326k | 77,6 / 69,6 |
| S1 | **açık** | 60,0 | **60,0** | **0,12** | 3,94 | 5,9 | 0,68 | 9,1 | 157 | 325k | 78,1 / 69,6 |
| S2 | açık | 60,0 | 60,0 | 0,12 | 3,86 | 5,6 | 0,68 | 9,2 | 156 | 326k | 77,2 / 69,8 |
| S3 | açık | 60,0 | 60,0 | 0,12 | 3,85 | 5,6 | 0,68 | 9,1 | 154 | 353k | 77,5 / 69,6 |

**Kök neden:** 30 Hz sabit adım 60 FPS'de iki karenin birinde ana iş parçacığında koşuyordu (64 düşmanda ~4 ms; adımlı
kareler ~4,6 ms daha uzun). Kare dağılımı ölçüldü: `pacing.sync_tick_frames` = 900 / 1800 (önce), 0 (sonra).
**Düzeltme:** sıradaki adım çizim sırasında `WorkerThreadPool`'da koşar (`RenderingServer.frame_pre_draw` →
`frame_post_draw`). Olaylar adımın vadesi gelince ana iş parçacığında yayılır. Komut, sıra ve adım sayısı aynı kalır.
Golden'lar aynı: combat 2785/0, world 32303/0. Kapatmak için `--sim-thread off`.

Hedef (64: ortalama ≥ 58, %1 low ≥ 45) üç stilde tutuyor. LOD, impostor ya da yoğunluk parametresi gerekmedi.

Varlık: hazır varlıklar kaldırıldı. `godot/assets` 18,4 → 4,4 MB (üretilmiş doku 3,6 MB + model 0,8 MB). Debug APK 44 → 33 MB.
