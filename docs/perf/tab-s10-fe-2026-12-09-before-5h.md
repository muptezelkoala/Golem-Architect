# Tab S10 FE benchmark matrisi (2026-12-09-before-5h)

Otomatik: `npm run bench:tab` (adb + Chrome, Vite dev sunucusu, kullanıcı müdahalesi yok). Başlangıç 2026-12-09T06:35:56.115Z, bitiş 2026-12-09T06:41:38.552Z.
Build: v0.1.0 · 3028c88-dev · ortam: browser · 30 FPS sınırı kapalı · koşu 60 sn · koşular arası 60 sn bekleme.
Cihaz: ANGLE (Samsung Electronics Co. Ltd., ANGLE ((Samsung Xclipse 540) on Vulkan 1.3.279), OpenGL ES 3.2) · ekran 1152×720 css · dpr 2.
Değerler: tekrarlı konfigürasyonlarda koşuların medyanı. Hitch: kare > 34.83 ms. Spike: kare > 25 ms (1,5 × kare aralığı). GC tespiti: unavailable.

| Kalite | DR | Düşman | Pickup | Koşu | Ort FPS | %1 low | Hitch | En uzun kare (ms) | Üçgen (k) | Draw call | Kadrajda düşman (ort / en çok) | Çöz. ölçeği | Resize | Resize ms | Spike | Tam ekran | SoC °C (baş→son) | Pil °C |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| Orta | kapalı | 32 | 0 | 3 | 60,0 | 44,2 | 1 | 86,2 | 294 | 206 | 27,9 / 32 | 1,25 | 0 | 0,0 | 11 | evet | 26,4→35,1 | 23,8→23,9 |

Koşu başına (ort FPS / %1 low / hitch):

- Orta, DR kapalı, 32 düşman: 60,0 / 44,2 / 1 · 60,1 / 45,9 / 1 · 60,0 / 44,2 / 3

## Koşmayan / hata veren: yok

Ham veri: `docs/perf/data/2026-12-09-before-5h-*.json` (her koşu bir dosya; `sensors` = başta/sonda pil ve sıcaklık).
