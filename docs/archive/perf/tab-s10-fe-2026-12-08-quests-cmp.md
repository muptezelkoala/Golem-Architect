# 5e görev/diyalog/NPC — Tab S10 FE karşılaştırma (2026-12-08)

Orta, DR kapalı, 32 düşman, 3 × 60 sn, medyan. Ham veri: `tab-s10-fe-2026-12-08-{before5,after5,village5}.md`, `data/`.

| Koşu | Ort FPS | %1 low | En uzun kare (ms) | Üçgen (k) | Draw call |
|---|---|---|---|---|---|
| Önce (5d kodu, standart rota) | 60,1 | 45,0 | 116,9 | 293 | 206 |
| Sonra (5e, standart rota) | 60,1 | 46,5 | 120,5 | 294 | 206 |
| 5d köy içi (`village=1`, bölge açık) | 60,1 | 46,5 | 129,4 | 112 | 81 |
| 5e köy içi (`village=1`, NPC görünür, düşmanlar sınırda) | 60,1 | 44,2 | 105,8 | 114 | 82 |

- Ek draw call: standart rota 0, köy içi +1 (NPC statik mesh; bütçe +2).
- %1 low farkları (±1,5) önceki ölçümlerdeki koşu-arası oynamayla aynı aralıkta.
- Köy onarım geçişi (cihazda, CDP): dekor değişimi 143 ms tek kare; 0,25 sn karartma sonrası tam siyah ekranda yapılır, 0,35 sn'de açılır (o karenin süresi 150–161 ms, görünmüyor).
