# Tab S10 FE benchmark matrisi (2026-12-09-base-autoskill3)

Otomatik: `npm run bench:tab` (adb + Chrome, Vite dev sunucusu, kullanıcı müdahalesi yok). Başlangıç 2026-12-09T09:54:58.185Z, bitiş 2026-12-09T09:57:50.425Z.
Build: v0.1.0 · c32dc5b-dev · ortam: browser · 30 FPS sınırı kapalı · koşu 30 sn · koşular arası 20 sn bekleme.
Cihaz: ANGLE (Samsung Electronics Co. Ltd., ANGLE ((Samsung Xclipse 540) on Vulkan 1.3.279), OpenGL ES 3.2) · ekran 1152×720 css · dpr 2.
Değerler: tekrarlı konfigürasyonlarda koşuların medyanı. Hitch: kare > 34.83 ms. Spike: kare > 25 ms (1,5 × kare aralığı). GC tespiti: unavailable.

| Kalite | DR | Düşman | Pickup | Koşu | Ort FPS | %1 low | Hitch | En uzun kare (ms) | Üçgen (k) | Draw call | Kadrajda düşman (ort / en çok) | Aktif yaratık (ort / en çok) | Çöz. ölçeği | Resize | Resize ms | Spike | Tam ekran | SoC °C (baş→son) | Pil °C |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| Orta | kapalı | 32 | 0 | 3 | 60,0 | 47,2 | 1 | 119,8 | 275 | 194 | 26,2 / 32 | 31,9 / 32 | 1,25 | 0 | 0,0 | 4 | evet | 27,2→32,8 | 24,0→24,1 |

Koşu başına (ort FPS / %1 low / hitch):

- Orta, DR kapalı, 32 düşman, tüm skill'ler: 60,1 / 46,9 / 1 · 60,0 / 47,6 / 1 · 60,0 / 47,2 / 1

## Koşmayan / hata veren: yok

Ham veri: `docs/perf/data/2026-12-09-base-autoskill3-*.json` (her koşu bir dosya; `sensors` = başta/sonda pil ve sıcaklık).
