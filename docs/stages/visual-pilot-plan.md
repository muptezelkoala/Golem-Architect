# Görsel pilot planı · Session 03B

Güncel uygulamada AGENTS.md ve ART_DIRECTION.md önceliklidir. A3 revizyonu ve A4 C üretim ailesi doğrudan haritada kullanılır. Aşağıdaki eski aday, onay, sunum ve ölçüm adımları tarihsel referanstır.

**ONAY BEKLEYEN ÖNERİ.** Bu belge deney sırasını tanımlar. [Üretim mimarisi](../art/MODEL_PRODUCTION_PIPELINE.md) yöntem ve dosya sözleşmesini, [standart](../VISUAL_STANDARD.md) ortak hedef ve kabul kaydını içerir. Pilot harfleri aşama veya kamera adı değildir. Uygulama başlamadı.

## Ortak kontrol

[32 kuralları](stage-32-rules.md) uyarınca N-4 mevcut sabit zemin ve örtü kontrolüdür. Her önemli değişimde eski N-4 a/b/c/n ve La/Lb kareleriyle aynı koşullarda kıyas yapılır. Üretim bölgesindeki maliyet ve yerleşim ayrıca incelenir. Kamera A değişmez. B/C kamera tasarımları bu plan dışındadır.

İlk modelden önce mevcut sabit noktalarda aynı seed, saat, poz, kalite, çözünürlük, HUD, pozlama, LUT, hava ve ışık kaynaklarıyla iki kontrol çekimi önerilir. Hareketli ışık ve rüzgâr fazı eşleşmiyorsa kayda işlenir. Model testinde ışığı düzeltme. Ortam değişikliği ayrı çiftle ölçülür. Her pilotta oyun mesafesi ve yakın, öğle 12.00, alacakaranlık 18.30 ve gece 23.00 görüntüleri ile kısa hareket kaydı kullanıcıya sunulur. Referanslar yerelde görüntülenir. Pilottan pilota otomatik geçiş yok.

## Pilot A · tek aile etkisi

- Amaç mevcut bridge ve water noktalarında yöntem seçimi. Ön koşul izin, güvenilir cihaz ölçümü, Windows yol doğrulaması ve aday için ad/kanal/LOD kontrolü. Köprüden önce özel yükleyici kararı gerekir.
- Sıra bir kıyı kayası, bir köprü kiti, bir mevcut ağaç tipi, bir çalı karşılığı. Her aday ayrı olarak aynı başlangıç durumuyla karşılaştırılır. Karşılığı olmayan noktaya nesne eklenmez. Ağaç veya çalı gerekirse forest kontrolünde incelenir. Su, arazi, ışık ve karakter kontrol olarak sabit kalır.
- Kaya için d1/K3 kırık profili ve eğik ışıkta bake, köprü için K3 lif yönü, çoklu yüzey ve geçiş, ağaç için d4 dal boşluğu ve gölge, çalı için iki açıdan hacim ve alfa karşılaştırılır. Önce/sonra kontur, yakın dikiş ve A hareketi gösterilir. Her aday için Android'de tek değişkenli üç rota ve temel maliyet farkı kaydedilir.
- Eksik yüzey, kopuk dip, kayan UV, görünür LOD sıçraması veya profil aşımı halinde yalnız ilgili üretim, yükleyici ya da gölge yolu gözden geçirilir. Geçiş koşulu dört ayrı teknik kayıt ve kullanıcı değerlendirmesi. Çevre bütünü bu pilotla kabul edilmez.

## Pilot B · K3 çevresel bütünlüğü

- Aynı köprü ve dere, A'daki dört aile, mevcut örtü ve su. Yeni model ailesi yok. Önce bağımsız büyük dünya incelemesi, sonra [32.5 kararlarının](stage-32.5-notes.md) ayrıca izinli yerel karşılıkları gerekir. Bu plan 32.5'i başlatmaz. Henüz uygulanmamış katmanlar varsa B açık kalır.
- Önce topografya ve yol profili, sonra fiziksel Z1-A/Z2-C/Z3-E/Z4-A/Z5-A, kıyıda ikincil Z4-E ve koşullu Z6-E, ardından küçük örtü ve kaya gömülmesi, dere yatağı, kıyı ve su, en son ışık ve atmosfer. Düşük iki okuma ve patika kontrastı, R1 solma mesafeleri ve A korunur.
- Kullanıcıya köprü giriş ve çıkışı, kıyıya paralel hareket, water ve N-4 kontrolü sunulur. Android'de katman başına ve birleşik fark ölçülür. Beklenen sonuç üç saatte kesintisiz yol, kıyı ve temas. Tek renk yosun, yapıştırılmış yama, L0 yol kaybı veya kesilen akışta son başarılı çiftle sorumlu katman ayrılır. Küresel biyom yayılımı ve yeni su mekaniği kapsam dışı.

## Pilot C · kamp ve karakter

- kamp.png ana hedef. Mevcut camp konumunda bir golem, bir etkin minion görünümü, bir çadır, mevcut fıçı ve sandık ile mevcut ateş. Geniş çevre üretiminden önce bağlantı, VAT ve materyal kararları sınanır. Ön koşul ortak ışık kontrolü, rig, önizleme ve saldırı zaman çizelgesi.
- Önce nötr duruş ve hareket zarfı, sonra golem ve minion ayrı, kumaş ve objeler ayrı, sonunda ateş ve mevcut savaş birlikte. A'da saldırı yönü, yakın planda omuz, ayak, kaburga ve çadır gergisi, menü ve oyun eşleşmesi gösterilir. Klibin sim olayı ile temas karesi yan yana verilir.
- Android'de kontrol ve aday için aynı savaş dizisi, VAT grupları, CPU poz maliyeti, efekt ve gölge geçişleri ölçülür. Kayma, parça çakışması, okunmayan uyarı veya zaman farkında önce tek figüre, sonra sorunlu poza dönülür. Geçiş için standart G ve J ile kullanıcı incelemesi gerekir. Yeni düşman, bütün ekipmanların üretimi ve savaş değişikliği kapsam dışı.

## Pilot D · birleşik Android doğrulaması

A–C adaylarının onaylı deney birleşimi, yeni model yok. Önce ayrı açılış ve kalite doğrulaması, sonra sabit bridge, water, forest, village, ruin ve camp, ardından bağlantılı hareket, savaş ve ısınma. Her kademe gerçek iç çözünürlük ve aynı A ile sınanır. Kullanıcıya üç saatten eş kareler, yakın kusur incelemesi, koşu, yürüyüş, atılma, geri dönüş ve LOD videosuyla birlikte cihaz ve kare süresi tablosu sunulur.

Geçiş için profil bütçeleri, bellek kararlılığı, görünürlük ve zamanlama birlikte incelenir. Geç yüklenen hücre, termal bozulma, tekrarlı uzun kare, N-4 gerilemesi veya geçersiz sayaç açık bulgudur. Birleşimde sorun varsa A/B/C katmanlarını sırayla izole edip aynı rotayı tekrarla. Yeni kamera, genel harita üretimi ve otomatik kullanıcı kabulü kapsam dışı.

## Ölçüm ve kapasite

**Ölçülen geçmiş.** [Session 02 devir tablosunda](../VISUAL_STANDARD.md) RMX3085 ilk gündüz Düşük 161 draw ve 51,82 ms p99, Orta 272 draw ve 145,57 ms p99. Dört geçiş başarısız. [32.1](../perf/realme8-2026-12-14-stage32-1.md) köyde ucuz yol açıldığında 15,1 → 30,7 FPS. [Üretim örtüsü](../art/stage-32/cover-production/README.md) Orta 114,2 → 120,9 ms GPU. [Tablet pilotunda](../perf/tab-s10-fe-2026-12-13-stage32-pilot.md) Orta 57,2 → 53 FPS ısınma farkı var. Bu örnekler farklı yapılara ait. Ortalama GPU ile p95 veya primitif ile üçgen birbirine çevrilmez.

**Teorik hesap.** Düşük çizim önerisinde 170−161=9 çağrı farkı var. Orta örnek 250'yi 22 geçiyor. Bu farklar yeni içerik garantisi vermez. Altı yakın ev × 5000 = 30000 ana geçiş üçgeni. 20 yakın ağaç × (1100+1600) = 54000. Görünüm ve gölge tekrarları, kart dolumu ve sürücü maliyeti ayrıca gelir. VAT RGBAF matris dokusu için 3 × bind × kare × 16 bayt, benzersiz doku başına hesaplanır.

**Deneysel profil payları.** Ortak Android tablosundaki Düşük/Orta/Yüksek toplamları yeniden ölçülene kadar aynı kalır. İlgili kademe sınırını aşağıdaki yüzdeyle çarp. Bu oranlar pilot sırasında olağan yükün beklenmedik tepelere yer bırakmasını sınar. Her hücre kendi sınırına uygulanır, satır toplanmaz. Ana geçiş üçgeni ve toplam draw ayrı. Gölge, arazi, animasyon ve VFX süreleri alt bütçelerdir. Bellek yüzdesi GPU ve PSS için ayrı uygulanır. Chunk sütunu ana aktarım süresine uygulanır, adet sınırı korunur.

| Profil | Üçgen/draw | Arazi/gölge | Alfa/doku | Animasyon/VFX | Chunk | CPU/GPU | Bellek | İlk hazırlama ve termal risk |
|---|---|---|---|---|---|---|---|---|
| Orman | 90/95 | 90/100 | 100/90 | 60/50 | 90 | 90/100 | 90 | Yaprak kesme ve rüzgâr, yüksek dolum |
| Köprü ve dere | 85/95 | 100/85 | 85/90 | 60/60 | 90 | 90/95 | 90 | Su ve ıslak kıyı, sürekli GPU |
| Kamp | 90/100 | 85/90 | 90/90 | 90/90 | 80 | 95/95 | 90 | Yerel ışık ve duman, orta-yüksek |
| Köy | 100/100 | 90/100 | 90/100 | 90/85 | 90 | 100/100 | 100 | İki yapı durumu ve yangın, yüksek |
| Harabe | 90/95 | 90/95 | 65/90 | 60/50 | 80 | 85/90 | 85 | Çift yüzey ve sis, orta |
| Yoğun savaş | 100/100 | 85/95 | 100/95 | 100/100 | 90 | 100/100 | 95 | VAT ve vuruş varyantları, yüksek |
| Çoklu düşman ve efekt | 90/100 | 80/90 | 100/95 | 100/100 | 80 | 100/100 | 95 | Eşzamanlı alfa ve emisyon, yüksek |
| Uzun rota | 90/100 | 95/95 | 90/95 | 90/90 | 100 | 95/95 | 100 | Yeniden giriş ve boşaltma, sürekli ısı |

Örneğin Düşük orman 99 bin üçgen, en çok 161 tam çizim çağrısı. Ortak tavan aşılmadan profil aşılırsa önce işaretle ve aynı noktada tekrar et. Yüzdeler gerçek ölçümle revize edilir. Varsayımlar özellikle uygun Orta/Yüksek donanım, sürücü sayaçları ve sürdürülebilir termal kapasitedir.

### Uygulama zamanı için ölçüm önerisi

- **Önce** kayıtlı, seçili ve etkin kaliteyi, iç çözünürlüğü, geçiş ve yeniden başlatmayı ayır. Cihazı SoC/GPU, sürücü, RAM, ekran, güç ve termal başlangıçla tanımla. Aynı sürümde hedef rota ve sıcak koşuda standardı karşılayan en yüksek kademeyi o cihaz için raporla. Tek cihazı tüm sınıfa genelleme. Arazi, gölge, çözünürlük ve örtü tanılarını tek değişkenle tekrarla.
- **Birlikte** her adayda soğuk süreç açılışı → ilk etkileşim, shader hazırlık başlangıç/bitişi, her materyalin ilk görünüşündeki en uzun kare ve ikinci geçiş farkını kaydet. Sürücü önbellek durumu bilinmiyorsa soğuk shader sonucu iddia etme. İlk açılış ve hazırlık sürelerini sürüm tabanıyla kıyasla. Oyunda eksik hazırlık ve ilk görünüş takılmasını ayrı işaretle.
- **Sonra** kontrol ve aday dönüşümlü üçer koşu, 10 dakika sürekli hareket, baş/son eş rota ve sınırlı yoğun savaş. FPS, %1 düşük, p50/p95/p99, 50 ms üzeri kareler, ısı, saat hızı, bellek eğimi ve geri dönünce kalan kaynaklar. Son rota FPS kaybı için ortak %10 deneme eşiği. İlk ve sıcak ölçümleri birleştirme.
- [Walkthrough](../../godot/bench/walkthrough.gd) delta, ana iş, sim, viewport GPU, primitif, gölge ve çizimleri kaydeder. Delta ile ekrana sunulan süre farklılaşabilir. Aynı rota için monoton zaman farkı, kare sayısı ve mümkünse Android sistem izini karşılaştır. [Godot 4.7 RenderingServer](https://docs.godotengine.org/en/4.7/classes/class_renderingserver.html) GPU zaman ölçümünü etkinleştirme ve geçerli örnek gerektirir. Sıfır, eksik ve gecikmiş ölçümü başarı sayma.
- [Godot 4.7 Performance](https://docs.godotengine.org/en/4.7/classes/class_performance.html) RENDER_VIDEO_MEM_USED, RENDER_TEXTURE_MEM_USED ve RENDER_BUFFER_MEM_USED baytlarını ayrı MiB olarak kaydet. Toplama yapma. Mevcut walkthrough toplamı bölerek raporlar. Doku kırılımı ayrıca gerekli. Android süreç PSS için ileride izinli paket bazlı bellek ölçümü gerekir. [Android performans rehberi](https://developer.android.com/games/optimize/gameperformance) ve [AGI kare incelemesi](https://developer.android.com/agi/frame-trace/frame-profiler) süre ve geçiş teşhisi içindir. Uyumlu iz yoksa alt GPU maliyetleri belirsiz kalır. Yeni araç kurulumu bu tasarımın parçası değildir.
