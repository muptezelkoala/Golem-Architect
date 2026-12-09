# Tab S10 FE · 5d köy altyapısı öncesi / sonrası (2026-12-08)

Orta kalite, DR kapalı, 32 düşman, 3 × 60 sn (medyan), tam ekran, fps30 kapalı, varsayılan uzuvlar, golem Sv 1.
Önce/sonra: normal stres rotası (güvenli bölge kapalı). Köy içi: `?invillage=1`, golem başlangıç köyünde 5 u'luk tur atar, güvenli bölge açık, sürü bölge dışında doğar ve bekler.
Ham veri: `data/2026-12-08-{before4,after4,village}-*.json`.

| Koşu | Ort FPS | %1 low (medyan) | Tek koşular %1 low | Hitch | En uzun kare (ms) | Üçgen (k) | Draw call |
|---|---|---|---|---|---|---|---|
| Önce | 60,0 | 45,5 | 46,9 · 45,5 · 44,2 | 1 | 120,3 | 293 | 206 |
| Sonra | 60,1 | 45,9 | 45,9 · 45,2 · 46,5 | 2 | 50,9 | 293 | 206 |
| Köy içi (güvenli bölge açık) | 60,1 | 46,5 | 46,9 · 46,5 · 45,5 | 1 | 129,4 | 112 | 81 |

- Normal rotada fark yok (draw call ve üçgen aynı; %1 low aralıkları örtüşüyor).
- İstasyon `village.json`'a eklenen mevcut bir model (chunk'a gömülü): ek draw call 0. Etkileşim istemi DOM: 0.
- Köy içi koşuda sahne daha hafif (düşmanlar bölge dışında, görüş alanının kenarında): 81 draw, 112k üçgen; bölge kontrolü (düşman başına daire testi) ölçülebilir maliyet getirmedi.
