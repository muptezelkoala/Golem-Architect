# Tab S10 FE benchmark matrisi (2026-12-09-quick-s16b)

Otomatik: `npm run bench:tab` (adb + Chrome, Vite dev sunucusu, kullanıcı müdahalesi yok). Başlangıç 2026-12-09T13:17:16.952Z, bitiş 2026-12-09T13:22:17.627Z.
Build: v0.1.0 · 45850e7+dev · ortam: browser · 30 FPS sınırı kapalı · koşu 30 sn · koşular arası 20 sn bekleme.
Cihaz: ANGLE (Samsung Electronics Co. Ltd., ANGLE ((Samsung Xclipse 540) on Vulkan 1.3.279), OpenGL ES 3.2) · ekran 1152×720 css · dpr 2.
Değerler: tekrarlı konfigürasyonlarda koşuların medyanı. Hitch: kare > 34.83 ms. Spike: kare > 25 ms (1,5 × kare aralığı). GC tespiti: unavailable.

| Kalite | DR | Düşman | Pickup | Koşu | Ort FPS | %1 low | Hitch | En uzun kare (ms) | Üçgen (k) | Draw call | Kadrajda düşman (ort / en çok) | Aktif yaratık (ort / en çok) | Çöz. ölçeği | Resize | Resize ms | Spike | Tam ekran | SoC °C (baş→son) | Pil °C |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| Orta | kapalı | 32 | 0 | 3 | 60,0 | 45,0 | 1 | 111,7 | 266 | 190 | 26,4 / 32 | 31,9 / 32 | 1,25 | 0 | 0,0 | 3 | evet | 28,3→33,2 | 24,2→24,3 |
| Orta | kapalı | 32 | 0 | 1 | 60,0 | 43,3 | 2 | 63,5 | 163 | 121 | 10,8 / 32 | 32,1 / 36 | 1,25 | 0 | 0,0 | 9 | evet | 28,1→30,9 | 24,2→24,2 |
| Orta | kapalı | 32 | 0 | 1 | 59,9 | 45,2 | 3 | 81,6 | 169 | 122 | 12,5 / 32 | 32,1 / 36 | 1,25 | 0 | 0,0 | 9 | evet | 27,7→30,5 | 24,2→24,2 |

Koşu başına (ort FPS / %1 low / hitch):

- Orta, DR kapalı, 32 düşman: 59,9 / 42,7 / 1 · 60,0 / 45,0 / 2 · 60,0 / 45,7 / 1
- Orta, DR kapalı, 32 düşman, köy içi, köy harap (yangın + yağmacı + köylü): 60,0 / 43,3 / 2
- Orta, DR kapalı, 32 düşman, köy içi, köy onarımı (3 aşama): 59,9 / 45,2 / 3

## Koşmayan / hata veren: yok

Ham veri: `docs/perf/data/2026-12-09-quick-s16b-*.json` (her koşu bir dosya; `sensors` = başta/sonda pil ve sıcaklık).
