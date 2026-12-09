# 5g yoğun köy senaryosu — Tab S10 FE (2026-12-08)

Orta, DR kapalı, 32 düşman, 3 × 60 sn, medyan. Ham veri: `tab-s10-fe-2026-12-08-{std7,village7,dense7}.md`, `data/`.

| Koşu | Ort FPS | %1 low | En uzun kare (ms) | Üçgen (k) | Draw call | Kadrajda düşman (ort / en çok) |
|---|---|---|---|---|---|---|
| Standart rota | 60,1 | 44,8 | 119,2 | 294 | 206 | 27,9 / 32 |
| Köy içi normal (`village=1`) | 60,1 | 44,6 | 105,7 | 112 | 82 | 2,8 / 11 |
| Köy içi yoğun (`village=dense`) | 60,1 | 45,2 | 154,4 | 134 | 97 | 7,1 / 12 |

- Yoğun mod (`?invillage=dense`): golem bölge içinde köy merkezine 8 u'luk çemberde yürür (kamera köyde), 32 düşman köy merkezine 15,5–18 u halkada sabit (her tick konuma geri, hız 0).
- "Kadrajda düşman": her karede, yerden 1 u yukarıdaki gövde noktası kamera görüş alanına düşen canlı düşman sayısı (`GameRenderer.screenOf`).
- Bulgu: 5d/5f "köy içi" koşusunda düşmanların çoğu çizilmiyordu (ortalama 2,8). Halka ~100 u çevreli, görüş alanı ~23 × 13 u olduğundan yoğun modda bile aynı anda en çok 12 düşman kadrajda (ortalama 7,1). Yoğun mod normal köy içine göre +15 draw call, +22k üçgen; FPS ve %1 low değişmedi.
- Ek draw call yok: 5g kod değişiklikleri (çarpışma, bot, işaret, fade) çizimi etkilemiyor. Standart rota 5f ile aynı (206 / 294k). Köy içi 5f'te 83 idi, şimdi 82 (koşu farkı).
- En uzun kare koşu-arası oynuyor (chunk yükleme/GC), önceki ölçümlerle aynı aralıkta.
