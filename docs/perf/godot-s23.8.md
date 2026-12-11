# Godot Aşama 23.8: gerçek oynanış performansı (yürüyüş bench'i)

Cihaz Galaxy Tab S10 FE, tam ekran, Orta kalite, VAT düşman, Godot 4.7.2 Mobile. `tools/walkthrough both`:
yeni oyun başlangıcından sabit rota (köprü → kuzey yolu → harabe köy → güney yolu → GB kampı → batı orman yolu git-gel →
batı kampı → orman → doğu kampı → köy üzerinden dönüş), ~110 sn, kamplarda dövüş. Ham veri `docs/perf/data/godot-walk-*.json`.

## Önce / sonra (gündüz 12:00)
| | ort. FPS | %1 low | > 100 ms | ilk 30 sn en kötü | not |
|---|---|---|---|---|---|
| önce (ilk koşu) | 59,6 | 36,3 | 3 | 150 ms | 0,15 / 0,27 sn başlangıç, 9,9 sn köy |
| sonra, gündüz | 60,0 | 59,2 | 0 | 21,6 ms | yükleme ekranı ~2,0 sn |
| sonra, gece 00:00 | 60,0 | 58,9 | 0 | 36,7 ms | |

## Kök neden (cihazda görülen 6 / 42 FPS)
1. **Başlangıç:** ilk karelerde pipeline/gölgelendirici derlemesi + 25 arazi parçasının aynı anda kurulması (150 + 117 ms).
   Sayaç ilk saniyelerin ortalamasını gösterdiği için oyun "6 FPS" gibi açılıyordu.
2. **Oyun içi takılma:** köyde ilk kez görülen düşman görünümünün VAT'ı (kemik matrisi dokusu) ana iş parçacığında
   pişiriliyordu: `enemy_view.sync` 118–142 ms (headless'ta da aynı yerde, yani CPU; takılma bölmesi `prev` alanı).
3. GPU sorun değil: bacak başına 8,3–9,5 ms; A/B (köy): gölge kapalı −0,5 ms, dekor kapalı −0,4 ms, glow/sis/VFX ±0,3 ms.
   Canopy aşırı çizimi ve gölge maliyeti hedefin altında; LOD/impostor gerekmedi.

Düzeltme: `render/prewarm.gd` (opak yükleme paneli arkasında kamera başlangıç/köy/3 kamp/orman yolunu 3'er kare gezer,
parçalar anında kurulur, efektler bir kez oynar, sim duraklı) + `EnemyView.prewarm_looks` (tüm görünümlerin VAT'ı yüklemede).
42 FPS tam ekranda yeniden üretilemedi (tüm bacaklar 60); takılmalar sayacı düşürüyordu. Pop-up/DeX penceresi ayrıca ölçülmedi.

## Bacaklar (sonra; FPS / GPU ms / gölge draw)
| bacak | gündüz | gece |
|---|---|---|
| köprü + kuzey yolu | 60,0 / 8,9 / 44 | 60,0 / 8,4 / 44 |
| harabe köy | 60,0 / 9,5 / 44 | 60,0 / 9,1 / 45 |
| güney yolu | 60,0 / 9,5 / 37 | 60,0 / 8,9 / 38 |
| GB / batı / doğu kampı | 60,0 / 9,0–9,1 / 27–34 | 60,0 / 8,5–9,0 / 27–35 |
| batı orman yolu, orman | 60,0 / 8,9–9,1 / 28–29 | 60,0 / 8,3–8,4 / 29–30 |

Ortalama: draw ~145, üçgen ~105k, CPU ana 2,4 ms, sim tick 1,9 ms.
