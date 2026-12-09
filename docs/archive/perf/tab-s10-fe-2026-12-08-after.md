# Tab S10 FE benchmark matrisi (2026-12-08-after)

Otomatik: `npm run bench:tab` (adb + Chrome, Vite dev sunucusu, kullanıcı müdahalesi yok). Başlangıç 2026-12-08T18:26:14.948Z, bitiş 2026-12-08T18:31:57.571Z.
Build: v0.1.0 · f7ed4c2+dev · ortam: browser · 30 FPS sınırı kapalı · koşu 60 sn · koşular arası 60 sn bekleme.
Cihaz: ANGLE (Samsung Electronics Co. Ltd., ANGLE ((Samsung Xclipse 540) on Vulkan 1.3.279), OpenGL ES 3.2) · ekran 1152×720 css · dpr 2.
Değerler: tekrarlı konfigürasyonlarda koşuların medyanı. Hitch: kare > 34.83 ms. Spike: kare > 25 ms (1,5 × kare aralığı). GC tespiti: unavailable.

| Kalite | DR | Düşman | Pickup | Koşu | Ort FPS | %1 low | Hitch | En uzun kare (ms) | Üçgen (k) | Draw call | Çöz. ölçeği | Resize | Resize ms | Spike | Tam ekran | SoC °C (baş→son) | Pil °C |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| Orta | kapalı | 32 | 0 | 3 | 60,1 | 46,1 | 3 | 64,3 | 294 | 206 | 1,25 | 0 | 0,0 | 10 | evet | 26,1→33,7 | 23,9→24,0 |

Koşu başına (ort FPS / %1 low / hitch):

- Orta, DR kapalı, 32 düşman: 60,1 / 46,1 / 1 · 60,1 / 46,9 / 3 · 60,0 / 45,5 / 4

## Koşmayan / hata veren: yok

Ham veri: `docs/perf/data/2026-12-08-after-*.json` (her koşu bir dosya; `sensors` = başta/sonda pil ve sıcaklık).
