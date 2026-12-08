# Tab S10 FE benchmark matrisi (2026-12-08-before4)

Otomatik: `npm run bench:tab` (adb + Chrome, Vite dev sunucusu, kullanıcı müdahalesi yok). Başlangıç 2026-12-08T19:52:02.231Z, bitiş 2026-12-08T19:57:44.755Z.
Build: v0.1.0 · 7a10451-dev · ortam: browser · 30 FPS sınırı kapalı · koşu 60 sn · koşular arası 60 sn bekleme.
Cihaz: ANGLE (Samsung Electronics Co. Ltd., ANGLE ((Samsung Xclipse 540) on Vulkan 1.3.279), OpenGL ES 3.2) · ekran 1152×720 css · dpr 2.
Değerler: tekrarlı konfigürasyonlarda koşuların medyanı. Hitch: kare > 34.83 ms. Spike: kare > 25 ms (1,5 × kare aralığı). GC tespiti: unavailable.

| Kalite | DR | Düşman | Pickup | Koşu | Ort FPS | %1 low | Hitch | En uzun kare (ms) | Üçgen (k) | Draw call | Çöz. ölçeği | Resize | Resize ms | Spike | Tam ekran | SoC °C (baş→son) | Pil °C |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| Orta | kapalı | 32 | 0 | 3 | 60,0 | 45,5 | 1 | 120,3 | 293 | 206 | 1,25 | 0 | 0,0 | 11 | evet | 23,8→33,0 | 23,5→23,6 |

Koşu başına (ort FPS / %1 low / hitch):

- Orta, DR kapalı, 32 düşman: 60,1 / 46,9 / 1 · 60,0 / 45,5 / 2 · 60,0 / 44,2 / 1

## Koşmayan / hata veren: yok

Ham veri: `docs/perf/data/2026-12-08-before4-*.json` (her koşu bir dosya; `sensors` = başta/sonda pil ve sıcaklık).
