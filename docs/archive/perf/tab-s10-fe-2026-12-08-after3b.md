# Tab S10 FE benchmark matrisi (2026-12-08-after3b)

Otomatik: `npm run bench:tab` (adb + Chrome, Vite dev sunucusu, kullanıcı müdahalesi yok). Başlangıç 2026-12-08T19:40:27.823Z, bitiş 2026-12-08T19:46:10.638Z.
Build: v0.1.0 · 9d2b607+dev · ortam: browser · 30 FPS sınırı kapalı · koşu 60 sn · koşular arası 60 sn bekleme.
Cihaz: ANGLE (Samsung Electronics Co. Ltd., ANGLE ((Samsung Xclipse 540) on Vulkan 1.3.279), OpenGL ES 3.2) · ekran 1152×720 css · dpr 2.
Değerler: tekrarlı konfigürasyonlarda koşuların medyanı. Hitch: kare > 34.83 ms. Spike: kare > 25 ms (1,5 × kare aralığı). GC tespiti: unavailable.

| Kalite | DR | Düşman | Pickup | Koşu | Ort FPS | %1 low | Hitch | En uzun kare (ms) | Üçgen (k) | Draw call | Çöz. ölçeği | Resize | Resize ms | Spike | Tam ekran | SoC °C (baş→son) | Pil °C |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| Orta | kapalı | 32 | 0 | 3 | 60,0 | 45,0 | 1 | 114,4 | 293 | 206 | 1,25 | 0 | 0,0 | 8 | evet | 25,4→32,9 | 23,6→23,8 |

Koşu başına (ort FPS / %1 low / hitch):

- Orta, DR kapalı, 32 düşman: 60,0 / 44,4 / 2 · 60,0 / 45,0 / 1 · 60,1 / 46,5 / 1

## Koşmayan / hata veren: yok

Ham veri: `docs/perf/data/2026-12-08-after3b-*.json` (her koşu bir dosya; `sensors` = başta/sonda pil ve sıcaklık).
