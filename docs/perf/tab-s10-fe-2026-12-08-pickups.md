# Tab S10 FE benchmark matrisi (2026-12-08-pickups)

Otomatik: `npm run bench:tab` (adb + Chrome, Vite dev sunucusu, kullanıcı müdahalesi yok). Başlangıç 2026-12-08T18:33:03.466Z, bitiş 2026-12-08T18:38:46.091Z.
Build: v0.1.0 · f7ed4c2+dev · ortam: browser · 30 FPS sınırı kapalı · koşu 60 sn · koşular arası 60 sn bekleme.
Cihaz: ANGLE (Samsung Electronics Co. Ltd., ANGLE ((Samsung Xclipse 540) on Vulkan 1.3.279), OpenGL ES 3.2) · ekran 1152×720 css · dpr 2.
Değerler: tekrarlı konfigürasyonlarda koşuların medyanı. Hitch: kare > 34.83 ms. Spike: kare > 25 ms (1,5 × kare aralığı). GC tespiti: unavailable.

| Kalite | DR | Düşman | Pickup | Koşu | Ort FPS | %1 low | Hitch | En uzun kare (ms) | Üçgen (k) | Draw call | Çöz. ölçeği | Resize | Resize ms | Spike | Tam ekran | SoC °C (baş→son) | Pil °C |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| Orta | kapalı | 32 | 20 | 3 | 60,1 | 44,6 | 1 | 120,3 | 293 | 205 | 1,25 | 0 | 0,0 | 8 | evet | 25,5→32,4 | 23,9→23,9 |

Koşu başına (ort FPS / %1 low / hitch):

- Orta, DR kapalı, 32 düşman, 20 pickup: 60,1 / 44,1 / 1 · 60,1 / 44,6 / 1 · 60,1 / 46,1 / 2

## Koşmayan / hata veren: yok

Ham veri: `docs/perf/data/2026-12-08-pickups-*.json` (her koşu bir dosya; `sensors` = başta/sonda pil ve sıcaklık).
