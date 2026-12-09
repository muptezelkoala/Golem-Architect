# Tab S10 FE benchmark matrisi (2026-12-09-s14-corpse-new)

Otomatik: `npm run bench:tab` (adb + Chrome, Vite dev sunucusu, kullanıcı müdahalesi yok). Başlangıç 2026-12-09T11:39:54.609Z, bitiş 2026-12-09T11:40:38.956Z.
Build: v0.1.0 · 25b98ae+dev · ortam: browser · 30 FPS sınırı kapalı · koşu 30 sn · koşular arası 0 sn bekleme.
Cihaz: ANGLE (Samsung Electronics Co. Ltd., ANGLE ((Samsung Xclipse 540) on Vulkan 1.3.279), OpenGL ES 3.2) · ekran 1152×720 css · dpr 2.
Değerler: tekrarlı konfigürasyonlarda koşuların medyanı. Hitch: kare > 34.83 ms. Spike: kare > 25 ms (1,5 × kare aralığı). GC tespiti: unavailable.

| Kalite | DR | Düşman | Pickup | Koşu | Ort FPS | %1 low | Hitch | En uzun kare (ms) | Üçgen (k) | Draw call | Kadrajda düşman (ort / en çok) | Aktif yaratık (ort / en çok) | Çöz. ölçeği | Resize | Resize ms | Spike | Tam ekran | SoC °C (baş→son) | Pil °C |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| Orta | kapalı | 32 | 0 | 1 | 59,9 | 44,6 | 4 | 125,4 | 276 | 196 | 25,4 / 32 | 31,8 / 32 | 1,25 | 0 | 0,0 | 7 | evet | 38,0→38,6 | 25,8→25,8 |

Koşu başına (ort FPS / %1 low / hitch):

- Orta, DR kapalı, 32 düşman, tüm skill'ler: 59,9 / 44,6 / 4

## Koşmayan / hata veren: yok

Ham veri: `docs/perf/data/2026-12-09-s14-corpse-new-*.json` (her koşu bir dosya; `sensors` = başta/sonda pil ve sıcaklık).
