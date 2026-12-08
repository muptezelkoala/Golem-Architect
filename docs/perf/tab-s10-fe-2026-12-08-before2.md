# Tab S10 FE benchmark matrisi (2026-12-08-before2)

Otomatik: `npm run bench:tab` (adb + Chrome, Vite dev sunucusu, kullanıcı müdahalesi yok). Başlangıç 2026-12-08T18:51:29.407Z, bitiş 2026-12-08T18:57:12.157Z.
Build: v0.1.0 · 443f4ac-dev · ortam: browser · 30 FPS sınırı kapalı · koşu 60 sn · koşular arası 60 sn bekleme.
Cihaz: ANGLE (Samsung Electronics Co. Ltd., ANGLE ((Samsung Xclipse 540) on Vulkan 1.3.279), OpenGL ES 3.2) · ekran 1152×720 css · dpr 2.
Değerler: tekrarlı konfigürasyonlarda koşuların medyanı. Hitch: kare > 34.83 ms. Spike: kare > 25 ms (1,5 × kare aralığı). GC tespiti: unavailable.

| Kalite | DR | Düşman | Pickup | Koşu | Ort FPS | %1 low | Hitch | En uzun kare (ms) | Üçgen (k) | Draw call | Çöz. ölçeği | Resize | Resize ms | Spike | Tam ekran | SoC °C (baş→son) | Pil °C |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| Orta | kapalı | 32 | 0 | 3 | 60,1 | 47,2 | 1 | 119,4 | 294 | 206 | 1,25 | 0 | 0,0 | 5 | evet | 24,5→34,4 | 23,5→23,6 |

Koşu başına (ort FPS / %1 low / hitch):

- Orta, DR kapalı, 32 düşman: 60,1 / 46,7 / 1 · 60,1 / 47,6 / 1 · 60,1 / 47,2 / 2

## Koşmayan / hata veren: yok

Ham veri: `docs/perf/data/2026-12-08-before2-*.json` (her koşu bir dosya; `sensors` = başta/sonda pil ve sıcaklık).
