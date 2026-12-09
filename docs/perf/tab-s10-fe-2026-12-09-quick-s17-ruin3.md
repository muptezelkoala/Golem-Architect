# Tab S10 FE benchmark matrisi (2026-12-09-quick-s17-ruin3)

Otomatik: `npm run bench:tab` (adb + Chrome, Vite dev sunucusu, kullanıcı müdahalesi yok). Başlangıç 2026-12-09T14:02:35.627Z, bitiş 2026-12-09T14:05:28.347Z.
Build: v0.1.0 · 2a34bdb+dev · ortam: browser · 30 FPS sınırı kapalı · koşu 30 sn · koşular arası 20 sn bekleme.
Cihaz: ANGLE (Samsung Electronics Co. Ltd., ANGLE ((Samsung Xclipse 540) on Vulkan 1.3.279), OpenGL ES 3.2) · ekran 1152×720 css · dpr 2.
Değerler: tekrarlı konfigürasyonlarda koşuların medyanı. Hitch: kare > 34.83 ms. Spike: kare > 25 ms (1,5 × kare aralığı). GC tespiti: unavailable.

| Kalite | DR | Düşman | Pickup | Koşu | Ort FPS | %1 low | Hitch | En uzun kare (ms) | Üçgen (k) | Draw call | Kadrajda düşman (ort / en çok) | Aktif yaratık (ort / en çok) | Çöz. ölçeği | Resize | Resize ms | Spike | Tam ekran | SoC °C (baş→son) | Pil °C |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| Orta | kapalı | 32 | 0 | 3 | 59,9 | 44,8 | 3 | 79,2 | 195 | 146 | 17,8 / 32 | 32,9 / 38 | 1,25 | 0 | 0,0 | 8 | evet | 26,4→30,7 | 23,4→23,5 |

Koşu başına (ort FPS / %1 low / hitch):

- Orta, DR kapalı, 32 düşman, köy içi, köy harap (yangın + yağmacı + köylü): 59,9 / 45,0 / 3 · 59,9 / 44,8 / 2 · 59,9 / 43,9 / 3

## Koşmayan / hata veren: yok

Ham veri: `docs/perf/data/2026-12-09-quick-s17-ruin3-*.json` (her koşu bir dosya; `sensors` = başta/sonda pil ve sıcaklık).
