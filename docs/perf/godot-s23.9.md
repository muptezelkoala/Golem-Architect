# Godot Aşama 23.9 (+ 24 sonrası yürüyüş): görsel ve savaş hissi maliyeti

Cihaz Galaxy Tab S10 FE, tam ekran, Orta kalite, Godot 4.7.2 Mobile. Ham veri `docs/perf/data/`.

## Düşman çeşitliliği (A7): 64 düşman savaş bench'i
| | FPS | %1 low | draw | GPU ms | üçgen | parçacık ort. / en çok |
|---|---|---|---|---|---|---|
| 23.7 (12 görünüm) | 59,9 | 49,4 | 188 | 9,3 | – | ~230 |
| 23.9 (32 görünüm, 4 tür × 8) | 59,7 | 53,5 | 240 | 9,2 | 392k | 402 / 1408 |
Görünüm başına 1 MultiMesh + gölge geçişi: +52 draw. Model 1988–2532 üçgen, VAT yüklemede pişer (takılma yok).

## VFX bütçesi (A4)
- 2 MultiMesh (additive + alpha), GPU'da hareket; depth fade ek doku örneği 1. Köy A/B: VFX kapalı −8 draw, GPU farkı ölçüm gürültüsü içinde (10,0 / 9,97 ms).
- Aşırı çizim: kıvılcım/toz küçük kartlar (hücre 6–8 px dünyada < 0,4 u), mermi izi 35 ms aralıkla en çok ~10 kart/mermi; en kötü an (Deprem + 64 düşman) 1408 parçacık, FPS 59,7.

## Yürüyüş (tools/walkthrough, ~110 sn rota)
| | gündüz FPS / %1 | gece FPS / %1 | > 50 ms | GPU ms | draw |
|---|---|---|---|---|---|
| 23.8 | 60,0 / 59,2 | 60,0 / 58,9 | 0 | 8,6–9,1 | ~145 |
| 23.9 sonu | 60,0 / 58,4 | 60,0 / 59,1 | 0 | 9,2 / 8,9 | ~204 |
| 24 sonu (sekme çubuğu + pencere sistemi) | 60,0 / 58,9 | 60,0 / 58,8 | 0 | 9,4 / 9,0 | ~221 |
24'te +17 draw yalnız 2B (sekme çubuğu, duraklat düğmesi). Pencere açıkken 3B düğümler gizlenir (sim duraklı).
