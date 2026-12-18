# Görev 09 — 5 kademe + Custom grafik ayarları (2026-12-18)

Kod: `render/graphics.gd` (kademe, çözümleme, canlı/yeniden yükleme ayrımı, otomatik kademe), `data/art/graphics.json` (tek kaynak),
`autoload/settings.gd` (tier + Custom geçersiz kılmaları, eski 0/1/2 → Low/Medium/High), `ArtDirector.apply_render/apply_live`,
`ui/win_settings.gd` (kademe satırı + ayrıntılar), `render/auto_scale.gd` (3 rahat pencere + 4 s bekleme).

## Kademeler
| Ayar | Minimum | Low | Medium | High | Ultra |
|---|---|---|---|---|---|
| 3B ölçek / yükseltme | %40 bilinear | %55 bilinear | %70 bilinear | %75 bilinear | %100 FSR 1 |
| Dinamik çöz. (hedef) | açık (50) | açık (40) | açık (60) | açık (60) | kapalı |
| Kare sınırı / AA | 60 / yok | 60 / yok | 60 / yok | 60 / yok | 60 / MSAA 2x |
| Doku (mip sapması) / aniso | düşük (+1) / yok | orta (+0,5) / 2x | yüksek (0) / 4x | yüksek / 4x | ultra (−0,25) / 16x |
| Arazi / normal | pişmiş / yok | pişmiş / yok | 2 katman / yakın | tam / yakın | tam / tam |
| Gölge / gölgeli ateş | yok / 0 | yok / 0 | orta (2×2048, 40 m) / 0 | yüksek (2×2048, 50 m) / 0 | ultra (4×4096, 60 m) / 1 |
| Görüş / dekor / örtü | 60 m / %50 / yok | 60 m / %75 / yok | 75 m / %100 / orta | 90 m / %100 / yüksek | 110 m / %100 / yüksek |
| Bitki LOD / ateş ışığı / prob | uzak / 2 / yok | uzak / 4 / yok | 12 m / 6 / yok | 18 m / 8 / yok | 30 m / 8 / var |
| Parçacık / glow / sis / renk / su | %15 / – / – / – / basit | %30 / – / + / + / basit | %50 / + / + / + / yansımalı | %80 / + / + / + / yansımalı | %100 / + / + / + / yansımalı |
| Düşman / ceset çizimi | 10 / 2 | 16 / 4 | 24 / 8 | 32 / 8 | 48 / 12 |
Yeniden yükleme (↻) gerektirenler: gölgeli ateş ışığı, görüş mesafesi, dekor yoğunluğu, zemin örtüsü, bitki LOD, yansıma probları,
gölge kapalı↔açık ve kademe sınıfı değişimi (Minimum/Low ↔ Medium ↔ High/Ultra). Diğerleri oyun içinde hemen uygulanır.
Otomatik kademe (ilk açılış): Realme 8 "Mali-G76 MC4" → Low, Tab S10 FE "Samsung Xclipse 540" → High (cihaz logu `GOLEM_GFX`). İki ekran 60 Hz bildiriyor: 90/120 sunulmuyor.

## Ölçüm (aynı rota, gündüz, izole perftest; Realme 29,6-37 °C, tablet 28-29,7 °C)
| Cihaz / kademe | FPS | %1 low | GPU ms | çizim | ilkel | ölçek (son/en düşük) | hedef |
|---|---|---|---|---|---|---|---|
| Realme Minimum | 35,9 (2. tur 35,2) | 21,7 (19,9) | 21,7 | 150 | 105k | 0,33 | ≥ 40: tutmadı |
| Realme Low | 33,5 (33,1) | 16,8 (15,8) | 23,7 | 164 | 121k | 0,36 | ≥ 30 tuttu, %1 ≥ 25 tutmadı |
| Realme Medium | 17,7 | 8,9 | 53,4 | 234 | 320k | 0,45 | (Görev 07: 14,4) |
| Tab Medium | 59,5 (59,2) | 33,6 (31,3) | 11,5 | 233 | 341k | 0,45-0,56 | 60 sınırda, %1 ≥ 45 tutmadı |
| Tab High | 51,3 | 29,6 | 16,8 | 239 | 382k | 0,49 | ≥ 50 tuttu (ilk ön ayar 4096 gölge + FSR + hedef 50: 45,1) |
| Tab Ultra | 14,9 | 9,2 | 66,3 | 247 | 845k | 1,0 | ölçüldü |
Realme'de GPU ölçek tabanında da ~21-24 ms: kalan maliyet çözünürlükten bağımsız (dövüş, parçacık, sabit geçişler); %1 low tepeleri dövüş bacaklarında.
PC köy (5 kare `docs/art/task-09/`): çizim 128 / 141 / 204 / 208 / 220, ilkel 105k / 122k / 361k / 396k / 910k.
Doğrulama: GUT 159/159 (yeni `test_graphics_settings`, `test_quality_start`), goldenlar 0 hata; `tools/quality-flow` 5 kademe PC + iki cihazda
(yeniden yükleme ile kademe + canlı Custom ölçek, kayıtlı = uygulanan, konum/ilerleme korunur).
FPS göstergesi: yazı 2 kat, duraklat düğmesinin solunda üst hizada, koyu zemin, Arayüz boyutuyla ölçeklenir (`fps_2400x1080.jpg`, `fps_1600x720.jpg`).
