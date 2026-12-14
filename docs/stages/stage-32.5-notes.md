# Aşama 32.5 notları (32.2 / 32.2.1 kararları; şimdi uygulanmaz)

- Doğal geçiş maskeleri: yükseklik/erozyon/nem verisinden, gürültülü ve düzensiz kenarlar; dar ve geniş geçiş bantları karışık.
- Geniş ölçekli renk çeşitliliği (macro variation): 20-60 m ölçekte hafif ton ve nem farkı; karo tekrarını kırar, leke olarak okunmaz.
- Fiziksel ölçekte mikro detay: yakın planda ikinci detay katmanı, gerçek boyutta.
- Z5-A fazla açık: nemli, koyu, yer yer hafif yansımalı (roughness haritası ve ıslaklık maskesiyle) olacak.
- Z4-E dere yatağı ve su kenarı malzemesi olarak değerlendirilecek.
- Yosun (Z6) kalıcı dağılım sistemi (32.2.1 J5): kaya dipleri, ağaç kökleri, gölgeli orman tabanı, nemli ve alçak bölgelerde yoğun; patikanın sık kullanılan merkezinde seyrek. 32.2.1 test sahnesindeki basit maskeler yalnız önizleme.
- Seçilen dokular `tools/assets/sources.json` grup `ground32` (1K, sha256 kilitli); biyoma girerken CREDITS.md ve tür tonu (grade.json `mean`) ayarlanır.
- Fiziksel karo (32.2.1 D): Z1-A 2.35 m, Z2-C 1.8 m, Z3-E 2.1 m, Z4-A 1.3 m, Z5-A 1.3 m, Z4-E 2.16 m, Z6 2.0 m. 32.1 oyun karoları ×1.5-2.7 büyütüyor (Z5 ayak izi 70 cm); biyoma girerken bu değerler, tekrar makro varyasyonla kırılır (büyütme yok).
- Düşük kalite (32.2.1 J4): renk haritasında yol kayboluyor (Realme 8 karesi); yol/taş kontrastı ve a kanalı (taşlı pay) ayrıntısı gerekli, iki örneklemeli yol korunur.
- Z5 ıslaklık 1.0 yol kenarında beyaz parlama veriyor; 0.55 mat-ıslak. Fener altında ıslak taş yansıması (K3) yol ıslaklık maskesiyle.
