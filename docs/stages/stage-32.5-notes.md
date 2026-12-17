# Aşama 32.5 · Görev 02 · 17 Aralık 2026

Gerçek haritada mat alanı ekolojik rolü, source alanı seçilmiş CC0 kaynağı gösterir. Yedi ground32 dokusu mevcut 11 katmana, aşağıdaki fiziksel ölçeklerle girdi. Kuru fundalık kül ve yanık tabanı, nemli kökler ve kaya dipleri yosun, kıyılar Z4-E kullanır. 26–60 m dağılım ve patika kenarları bake_splat.gd içinde hesaplanır. Yükseklik ve geçilebilirlik aynı kalır.

Yenileme için tools/assets/process.py ile temperate kaynaklarını işle, ardından mevcut erozyon alanlarıyla bake_splat.gd çalıştır. Sadece yüzey güncellemesinde height.bin değişmez. Düşük iki örnek kullanır. Orta ve Yüksek yüzey gürültüsünü taşlarda tekrar kullanır. Aşağıdaki seçim aşaması notları tarihseldir.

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

## 32.2.1 kararları (kullanıcı, 2026-12-14; `docs/stages/stage-32.2.1-decisions.md`)
**A. KRİTİK: Düşük kalitede yol kayboluyor** (Realme 8 gerçek cihaz karesi `docs/art/stage-32/candidates-2/N-3_Lb_realme8.jpg`).
Pişmiş renk haritasında:
- malzemelerin doğal renk farklarını koru; tüm malzemeleri aynı ortalama parlaklığa zorlama (ortak 0,13 ortalaması yalnız aday karşılaştırması içindi);
- yol çevresinden ayrışsın; yol sınırları doğal ve düzensiz;
- makro varyasyon uygula;
- ek gerçek zamanlı doku örneklemesi getirmeden (Düşük iki örnekleme kalır): renk haritası + mevcut ayrıntı haritasında çöz.

**B. Orta kalitede sorunlar** (her biri 32.5'te ya da ilgili sonraki aşamada N-4 karelerinde görsel doğrulanır):
- uzun ve düz toprak/çimen sınırları;
- birbirini tekrar eden toprak lekeleri;
- çakıl tekrarı;
- yosunun yeterince okunmaması;
- ıslak yüzeylerin fener ışığına zayıf tepkisi;
- kayaların zeminden kopuk görünmesi.

**Z6-E:** biraz gri ve soluk; doğal zeytin yeşili dengesi diğer malzemelerle birlikte değerlendirilir. Dağılım kural 7 (`stage-32-rules.md`).
