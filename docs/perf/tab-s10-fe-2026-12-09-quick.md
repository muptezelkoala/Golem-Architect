# Tab S10 FE benchmark matrisi (2026-12-09-quick)

Otomatik: `npm run bench:tab` (adb + Chrome, Vite dev sunucusu, kullanıcı müdahalesi yok). Başlangıç 2026-12-09T16:47:05.092Z, bitiş 2026-12-09T16:47:49.105Z.
Build: v0.1.0 · 6dabb5a+dev · ortam: browser · 30 FPS sınırı kapalı · koşu 30 sn · koşular arası 0 sn bekleme.
Cihaz: ANGLE (Samsung Electronics Co. Ltd., ANGLE ((Samsung Xclipse 540) on Vulkan 1.3.279), OpenGL ES 3.2) · ekran 1152×720 css · dpr 2.
Değerler: tekrarlı konfigürasyonlarda koşuların medyanı. Hitch: kare > 34.83 ms. Spike: kare > 25 ms (1,5 × kare aralığı). GC tespiti: unavailable.

| Kalite | DR | Düşman | Pickup | Koşu | Ort FPS | %1 low | Hitch | En uzun kare (ms) | Üçgen (k) | Draw call | Kadrajda düşman (ort / en çok) | Aktif yaratık (ort / en çok) | Çöz. ölçeği | Resize | Resize ms | Spike | Tam ekran | SoC °C (baş→son) | Pil °C |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| Orta | kapalı | 32 | 0 | 1 | 59,8 | 42,2 | 2 | 153,9 | 246 | 173 | 24,9 / 32 | 31,9 / 32 | 1,25 | 0 | 0,0 | 10 | evet | 30,8→33,6 | 23,9→24,0 |

Koşu başına (ort FPS / %1 low / hitch):

- Orta, DR kapalı, 32 düşman: 59,8 / 42,2 / 2

## Koşmayan / hata veren: yok

Ham veri: `docs/perf/data/2026-12-09-quick-*.json` (her koşu bir dosya; `sensors` = başta/sonda pil ve sıcaklık).
