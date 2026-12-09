# 5f bot/NPC/halka/görevler ekranı — Tab S10 FE karşılaştırma (2026-12-08)

Orta, DR kapalı, 32 düşman, 3 × 60 sn, medyan. Ham veri: `tab-s10-fe-2026-12-08-{before6,after6,villagebefore6,village6}.md`, `data/`.

| Koşu | Ort FPS | %1 low | En uzun kare (ms) | Üçgen (k) | Draw call |
|---|---|---|---|---|---|
| Önce, standart rota | 60,1 | 45,7 | 54,3 | 294 | 206 |
| Sonra, standart rota | 60,1 | 45,2 | 112,3 | 294 | 206 |
| Önce, köy içi (`village=1`, bölge açık, ~32 düşman sınırda) | 60,1 | 44,4 | 103,3 | 114 | 82 |
| Sonra, köy içi (halka görünür) | 60,1 | 43,7 | 65,9 | 114 | 83 |

- Köy içi koşu normal koşuya göre: 83 / 206 draw call, 114k / 294k üçgen (köy içi rota daha az dünya görüyor).
- Ek draw call: standart rota 0 (stres dünyasında bölge kapalı → halka yok), köy içi +1 (bölge halkası, ~300 üçgen). NPC işareti DOM, 0 draw call.
- İlk "sonra" köy ölçümü 84 draw / +600 üçgen çıktı: çift yüzlü şeffaf malzeme three.js'te iki geçişte çiziliyordu; `forceSinglePass` ile tek geçiş, tekrar ölçüldü (83).
- %1 low ve en uzun kare farkları önceki ölçümlerdeki koşu-arası oynamayla aynı aralıkta.
- Köy onarım fade'i (cihaz, 3 ölçüm, CDP `golemDev.state().lastSwap`): dekor değişimi 129 / 132 / 129 ms (tam siyahta), görünür açılma 364 / 366 / 363 ms (hedef 350), kararma 263 / 264 / 251 ms, açılma sırasındaki en uzun kare 51 / 48 / 50 ms.
