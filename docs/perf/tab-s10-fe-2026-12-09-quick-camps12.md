# Tab S10 FE benchmark matrisi (2026-12-09-quick-camps12)

Otomatik: `npm run bench:tab` (adb + Chrome, Vite dev sunucusu, kullanıcı müdahalesi yok). Başlangıç 2026-12-09T09:26:53.083Z, bitiş 2026-12-09T09:27:37.454Z.
Build: v0.1.0 · 6771a22+dev · ortam: browser · 30 FPS sınırı kapalı · koşu 30 sn · koşular arası 0 sn bekleme.
Cihaz: ANGLE (Samsung Electronics Co. Ltd., ANGLE ((Samsung Xclipse 540) on Vulkan 1.3.279), OpenGL ES 3.2) · ekran 1152×720 css · dpr 2.
Değerler: tekrarlı konfigürasyonlarda koşuların medyanı. Hitch: kare > 34.83 ms. Spike: kare > 25 ms (1,5 × kare aralığı). GC tespiti: unavailable.

| Kalite | DR | Düşman | Pickup | Koşu | Ort FPS | %1 low | Hitch | En uzun kare (ms) | Üçgen (k) | Draw call | Kadrajda düşman (ort / en çok) | Aktif yaratık (ort / en çok) | Çöz. ölçeği | Resize | Resize ms | Spike | Tam ekran | SoC °C (baş→son) | Pil °C |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| Orta | kapalı | 32 | 0 | 1 | 60,0 | 45,5 | 2 | 86,5 | 90 | 68 | 0,4 / 4 | 16,9 / 25 | 1,25 | 0 | 0,0 | 5 | evet | 25,9→29,8 | 24,5→24,5 |

Koşu başına (ort FPS / %1 low / hitch):

- Orta, DR kapalı, 32 düşman, 12 sentetik kamp (serbest sürü yok): 60,0 / 45,5 / 2

## Koşmayan / hata veren: yok

Ham veri: `docs/perf/data/2026-12-09-quick-camps12-*.json` (her koşu bir dosya; `sensors` = başta/sonda pil ve sıcaklık).
