# Tab S10 FE benchmark matrisi (2026-12-08-villagebefore6)

Otomatik: `npm run bench:tab` (adb + Chrome, Vite dev sunucusu, kullanıcı müdahalesi yok). Başlangıç 2026-12-08T21:15:53.513Z, bitiş 2026-12-08T21:21:35.963Z.
Build: v0.1.0 · 0daeab0-dev · ortam: browser · 30 FPS sınırı kapalı · koşu 60 sn · koşular arası 60 sn bekleme.
Cihaz: ANGLE (Samsung Electronics Co. Ltd., ANGLE ((Samsung Xclipse 540) on Vulkan 1.3.279), OpenGL ES 3.2) · ekran 1152×720 css · dpr 2.
Değerler: tekrarlı konfigürasyonlarda koşuların medyanı. Hitch: kare > 34.83 ms. Spike: kare > 25 ms (1,5 × kare aralığı). GC tespiti: unavailable.

| Kalite | DR | Düşman | Pickup | Koşu | Ort FPS | %1 low | Hitch | En uzun kare (ms) | Üçgen (k) | Draw call | Çöz. ölçeği | Resize | Resize ms | Spike | Tam ekran | SoC °C (baş→son) | Pil °C |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| Orta | kapalı | 32 | 0 | 3 | 60,1 | 44,4 | 1 | 103,3 | 114 | 82 | 1,25 | 0 | 0,0 | 3 | evet | 26,1→31,8 | 24,7→24,9 |

Koşu başına (ort FPS / %1 low / hitch):

- Orta, DR kapalı, 32 düşman, köy içi: 60,1 / 45,9 / 3 · 60,1 / 43,7 / 1 · 60,1 / 44,4 / 1

## Koşmayan / hata veren: yok

Ham veri: `docs/perf/data/2026-12-08-villagebefore6-*.json` (her koşu bir dosya; `sensors` = başta/sonda pil ve sıcaklık).
