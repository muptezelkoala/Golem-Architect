# Aşama 32.4 notları (32.3b-2 kararı, kullanıcı 2026-12-15; şimdi uygulanmaz)

Başlangıç durumu: Realme 8 Orta, üretim haritasında yaklaşık 8,7 FPS (walkthrough gündüz, 2026-12-14; 32.3b-2 öncesi ve
sonrası ölçümler `docs/art/stage-32/cover-production/README.md`). 32.4'te her biri ayrı ayrı değerlendirilecek:

1. **Oyun içi kalite değişmeme hatası** (32.3a'da kaydedildi: Ayarlar'da kalite değişince sahne yeni kademeye geçmiyor).
2. **Otomatik kalite seçimi**: ilk açılışta cihaz sınıfına göre kademe (Realme 8 sınıfı Düşük, tablet Orta/Yüksek).
3. **Arazi shader maliyeti**: Orta yolu (12 katman, baskın normal) Realme 8'de ana maliyet; walkthrough `terrainflat`
   tanısı arazi düz renkle 2 kat FPS veriyor (7,5 → 15,3 FPS köyde).
4. **Gölge maliyeti**: `noshadow` köyde +1 FPS (gpu 131 → 114 ms); kademe sayısı / boyut / mesafe.
5. **Çözünürlük ölçeklendirmesi**: Orta 3B ölçek 0,7; dinamik ölçek ya da cihaz sınıfına göre.
6. **Görüş mesafesi**: chunk yükleme yarıçapı, dekor görünürlük mesafesi, uzak LOD.
7. **R2 alternatifinin uygunluğu**: `godot/data/art/cover_r2.json` (R1'e göre ~%28 az kart, kamera A'da görsel fark küçük);
   daha zayıf Orta cihazlar ve otomatik kalite için aday. Seçmek için view.json `cover.config` yeterli.
8. **Orta kademenin daha geniş cihaz yelpazesinde çalışabilir hale getirilmesi**: yukarıdakilerin birleşimi.

Bunlar 32.3b-2'de çözülmedi. Örtü maliyeti 32.3b-2'de ölçüldü (Realme 8 Orta önce/sonra, PC Orta/Yüksek).
