# Aşama 32 kuralları (2026-12-14, kullanıcı; Aşama 32'nin her adımı bu dosyayı okuyarak başlar)

--- AŞAMA 32 KURALLARI ---
Ortam: Windows PC (RTX 4060 Ti). Telefon: Realme 8, USB, seri 9LU84XCMTO7XEA4X (--device ile). Tablet şu an yok; tablet ölçümleri "beklemede".
Görsel yön: Gerçekçi karanlık fantezi (ART_DIRECTION). Stilize, pastel, oyuncak, plastik görünüm yok.
Referanslar (repoya GİRMEZ, öğe değil nitelik kopyalanır): geçerli referansların hepsi C:\Users\Caglarium\golem-ref\ altında (şu an dark\ klasöründeki 7 görsel) ve kalite hedefi. Zemin türleri için bu görsellerin, özellikle malzeme sayfasının (d3: ıslak taş döşeme, çamurlu yol, dere taşları) nitelikleri kullanılır. (2026-12-14 kullanıcı düzeltmesi: eski ref5-ref9 kullanılmıyor.)
Görsel doğrulama: Her görsel değişiklikte tools/art/pc-shot ile sabit kamera noktalarından önce/sonra kareleri alınır. Kareler kendin bakarak, referanslarla yan yana değerlendirilir. Sadece sayısal ölçüme dayanarak "hedefe yaklaştı" denmez. Testlerin geçmesi görsel kabul değildir; kabul kullanıcı onayıdır.
Sabit kamera noktaları: köprü, kamp, köy, vahşi alan, su; gündüz (12:00), alacakaranlık, gece; oyun mesafesi + yakın plan. E listesi için ayrıca "köy akşam" ve "kamp öğle".
Parlaklık hedefi: REFS_DARK.md'ye göre oyun referanslardan belirgin karanlık (gündüz orta 0,12-0,15; ref 0,24-0,32; gölgeler ezik, en koyu %10 ref'te ≥ 0,09). Atmosfer her yeri karartarak kurulmaz.
Performans: Grafik kalitesi öncelikli; görsel hedef kademesi Orta/Yüksek (PC ve tablet sınıfı). Eklenen her görsel özellik kademeye bağlı olur ve Düşük'te kapatılabilir veya sadeleşir. Her raporda bir satır: PC Orta FPS (vsync kapalı) ve Realme 8 Düşük FPS. Düşüş varsa nedeni yazılır; kapsamlı telefon optimizasyonu Aşama 32 sonrasında ayrı aşamadır.
Varlık ve lisans: Zemin dokuları ve ot kartları CC0 (Poly Haven, ambientCG); sources.json + CREDITS. Ağaç, çalı, büyük bitki yalnız projeye özgü model.
Mekanik koruma: Oyun mekaniği, sim, kamera ve arayüz davranışı değişmez. Sim etkilenirse golden'lar bilinçli yeniden alınır ve nedeni yazılır.
Çalışma: Her adım sonunda doğrulama v2 (godot-check + golden'lar; cihazda device-smoke), commit + push, CI kontrolü, rapor ve DUR. Kullanıcı onayı olmadan sonraki adıma geçilmez.
--- KURALLAR SONU ---

--- ZEMİN KURALLARI (32.2 kararları, 2026-12-14, kullanıcı) ---
1. Fiziksel ölçek: Her doku gerçek dünya ölçüsünde kullanılır. Z2-C fiziksel ölçekte; 7 m karo KESİNLİKLE kullanılmaz. Kaynak sitenin belirttiği fiziksel boyutu (yoksa taş, yaprak, çakıl boyutundan tahmini) esas al.
2. Tekrarı gizlemek için yaprak, çakıl, taş gibi detaylar gerçek dışı BÜYÜTÜLMEZ. Tekrar; geçiş maskeleri, macro variation ve katman karışımıyla gizlenir.
3. Zemin türleri arasında sert sınır kabul edilmez. Yapıştırılmış yama görünümü (K-1'deki çakıl yaması gibi) hata sayılır.
4. Düşük kademede iki doku örneklemeli ucuz yol ve 32.1'deki performans kazanımı (Realme 8 Düşük ~30 FPS) korunur.
5. Sanat yönü: Gerçekçi, karanlık, nemli, sisli, kasvetli; soğuk nötr çevre renkleri ile sıcak lokal aydınlatmanın birleştiği dark fantasy atmosferi.
6. Bir bölgedeki tüm zemin katmanları aynı mevsim/iklim paletinden gelir.
Seçim: Z1-A, Z2-C, Z3-E, Z4-A, Z5-A; Z4-E dere yatağı / su kenarı için ikincil özel malzeme (sources.json grup ground32).
Referanslar (32.2.1): C:\Users\Caglarium\Documents\Codex\2026-12-14\b-y\outputs\kamp.png (atmosfer, ışık) ve K3.png (zemin yerleşimi, geçişler); AI konsept, repoya girmez.
--- ZEMİN KURALLARI SONU ---
