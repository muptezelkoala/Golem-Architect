# Tab S10 FE · 5a seviye bonusu + dört skill öncesi / sonrası (2026-12-08)

Orta kalite, DR kapalı, 32 düşman, 3 × 60 sn (medyan), tam ekran, fps30 kapalı, varsayılan uzuvlar.
Önce/sonra: stres botu yalnız 1. skill'i (Yer Sarsıntısı) kullanır, golem Sv 1. "Tüm skill'ler": `?skills=1`, golem Sv 15, bot dört skill'i hazır oldukça kullanır.
Ham veri: `data/2026-12-08-{before3,after3,after3b,skills}-*.json`.

| Koşu | Ort FPS | %1 low (medyan) | Tek koşular %1 low | Hitch | En uzun kare (ms) | Üçgen (k) | Draw call |
|---|---|---|---|---|---|---|---|
| Önce | 60,1 | 46,5 | 44,1 · 47,2 · 46,5 | 1 | 136,2 | 295 | 207 |
| Sonra (1. set) | 60,1 | 43,7 | 45,5 · 43,7 · 43,3 | 2 | 91,3 | 293 | 206 |
| Sonra (tekrar) | 60,0 | 45,0 | 44,4 · 45,0 · 46,5 | 1 | 114,4 | 293 | 206 |
| Tüm skill'ler sürekli (Sv 15) | 60,1 | 47,2 | — | 2 | 94,8 | 299 | 208 |

- Ortalama FPS ve draw call değişmedi. %1 low "sonra"da 1,5–3 düşük göründü; tek koşu aralıkları örtüşüyor (önce en düşük 44,1, sonra en yüksek 46,5) ve en ağır koşu (tüm skill'ler) 47,2 verdi, yani fark ölçüm oynaması içinde görünüyor ama kesin değil.
- Skill efektleri mevcut halka dalgası havuzunu (skill başına ≤ 2 halka, halka başına 1 draw call, kısa süreli) ve parçacık havuzunu kullanır: tüm skill koşusunda +1–2 draw call, +4k üçgen.
