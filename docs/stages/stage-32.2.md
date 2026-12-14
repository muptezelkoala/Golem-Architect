AŞAMA 32.2: ZEMİN DOKU ADAYLARI
docs/stages/stage-32-rules.md, STATE ve docs/art/REFS_DARK.md'yi oku. STATE'e "Çalışan aşama: 32.2" yaz. Önce bu adımın tanımını docs/stages/stage-32.2.md dosyasına AYNEN yaz, commit et; bağlam sıkışırsa bu dosyadan devam et.

KAPSAM: Bu adım YALNIZ zemin dokusu adaylarını hazırlar ve bana sunar. Otlar (32.3), otomatik kademe ve kamp yayı (32.4) bu adımda YOK. Haritadaki zemine HİÇBİR değişiklik uygulanmaz.

== 0. ÖN KONTROLLER ==
a) gh girişi yapıldı: 32.1'in son commit'inin (5c81afd) CI ve APK yayın durumunu kontrol et, raporda yaz.
b) Telefon kontrolüm (32.1 APK): Düşük 0,55 bulanıklığı [kabul edilebilir / çok bulanık]. Gündüz parlaklığı [iyi / fazla / az]. Köy akşam ızgara [yok / var]. Fener ışık havuzu [iyi / sorun: ..]. Diğer: [..]. "Sorun" yazdığım maddeleri bu adımda düzeltme; STATE'e "32.4'e devreden" olarak not et.
c) Referanslar: ref5-ref9 [C:\Users\Caglarium\golem-ref\ altına kopyalandı / hâlâ yok]. Yoksa REFS_DARK.md'deki "Zemin yerine" notlarını kullan.

== 1. ZEMİN TÜRLERİ VE HEDEF NİTELİKLER ==
Her tür için önce referanstan hedef niteliği yazıyla tanımla (renk aralığı, tane/leke boyutu, ıslaklık, parlaklık, doku yoğunluğu, kenar karakteri). Adaylar bu tanıma göre seçilir ve yorumlanır.
- Z1 Orman toprağı + yaprak: ağaç altı, koyu nemli toprak, dağınık çürümüş yaprak ve dal.
- Z2 Taş patika / döşeme: yol ve köy içi; düzensiz yassı taşlar, aralarında çamur ve ot.
- Z3 Seyrek çimen zemini: açık alan; toprak üzerinde kısa, kuru-yeşil karışık ot dokusu (3D ot kartları 32.3'te).
- Z4 Çakıl ve taş: dere kenarı, yamaç, kamp çevresi; karışık boy, nemli.
- Z5 Çamur: yol kenarı, su kenarı, çukurlar; ıslak, koyu, iz ve su birikintisi hissi.

== 2. ADAY TOPLAMA ==
- Her tür için Poly Haven ve ambientCG'den 5-6 CC0 aday (toplam 25-30). Lisansı CC0 olmayanı alma.
- Çözünürlük: 2K indir; oyun için 1K kullanım varsayılır. Gerekli haritalar: albedo, normal, roughness, AO (varsa height).
- Seçim ölçütleri (adayları bunlara göre ele, elenenleri gerekçesiyle kısa listele):
  1. Hedef niteliğe yakınlık.
  2. Büyük, tek başına okunan leke/desen/taş YOK (bunlar karo tekrarını ele verir).
  3. Kamera ~30-40 m görürken tekrar göze batmıyor.
  4. Karanlık fantezi paletine renk düzeltmesiyle uyuyor; aşırı doygun veya aşırı parlak değil.
  5. Diğer türlerle yan yana konunca aynı ortamdan gelmiş gibi duruyor.
- Dosyalar repo DIŞINDA (C:\Tools\ veya golem-cache) tutulsun; repoya yalnız seçilenler girecek (32.5'te). sources.json taslağına her adayın adı, linki, lisansı yazılsın.

== 3. DENEME ALANI ==
- Ana haritadan bağımsız, debug derlemede açılan bir test sahnesi: 30x30 m düz zemin, ortasında golem (ölçek için), kenarında tek bir kaya ve bir kütük (kontrast için).
- Oyun kamerası, oyunun mevcut ışık ve ton eşleme ayarları (32.1 sonrası), Orta kademe.
- Tek bir ortak renk düzeltmesi uygula (ART_DIRECTION paleti); tüm adaylar aynı düzeltmeden geçsin ki karşılaştırma adil olsun. Düzeltmesiz hali de bir kez göster.

== 4. RENDER SETİ (her aday için) ==
a) Oyun mesafesi, gündüz 12:00 — karo 6-8 m.
b) Oyun mesafesi, alacakaranlık — karo 6-8 m.
c) Yakın plan, gündüz — karo 6-8 m.
d) Oyun mesafesi, gündüz — mevcut karo ölçeği (32.1: ×1,6) (tekrarın farkını görmek için).
e) Düşük kademe ucuz yolu (pişirilmiş renk + tek detay dokusu), oyun mesafesi, gündüz.
Kareler JPG, 1600 px. Her karenin altında: aday kodu, karo ölçeği, saat, kademe.

== 5. KOMŞULUK KARELERİ ==
Her türün senin önerdiğin en iyi 2 adayıyla, beş türü bir arada gösteren 2 kombinasyon karesi hazırla (K-1, K-2): deneme alanında yan yana şeritler veya doğal geçişli bir yerleşim (patika ortada, iki yanda toprak/çimen, kenarda çakıl ve çamur). Geçişte pikselde en çok 2 katman, yükseklik tabanlı geçiş. Amaç: seçeceğim adayların birbiriyle uyumunu görmek.

== 6. ÖLÇÜM ==
- Her aday için tek satır: doku boyutu (MB, sıkıştırılmış), Realme 8 Düşük ucuz yolda deneme alanı FPS'i (tüm adaylar için tek ölçüm yeterliyse açıkla), PC Orta GPU ms.
- Referans karşılaştırması: tools/art/ref-stats ile her türün en iyi adayının oyun mesafesi karesi vs. ilgili referans (parlaklık, kontrast, doygunluk). Sayılar yardımcıdır; asıl değerlendirme görsel.

== 7. ADAY SAYFASI ==
docs/art/stage-32/candidates/README.md:
- Üstte: kısa nasıl okunur notu ve ortak renk düzeltmesinin önce/sonra karesi.
- Her tür için bir bölüm: hedef nitelik (yazıyla) → aday tablosu (kod, kareler a-e, kaynak adı + link, lisans, boyut) → her aday için 1-2 cümle yorumun → önerin (1. ve 2. tercih ve neden).
- Elenen adaylar listesi (kısa gerekçe).
- K-1 ve K-2 kombinasyon kareleri.
- En altta seçim şablonu: "Z1: __, Z2: __, Z3: __, Z4: __, Z5: __, notlar: __".
- Sayfayı bilgisayarımda nasıl açacağımı yaz (GitHub linki ve yerel yol).

== 8. ÖZ DENETİM (raporlamadan önce) ==
- Tüm karelere kendin bak. Bir aday karesinde ızgara, belirgin tekrar, benekli yüzey, plastik parlaklık varsa yorumda açıkça yaz.
- Her türde en az 2 adayın gerçekten kullanılabilir olduğundan emin ol. Değilse yeni aday ara (en çok 1 tur ek arama), yine olmazsa raporda belirt.

== DOĞRULAMA ==
godot-check + golden'lar (test sahnesi oyun akışını etkilememeli). Haritaya bir şey uygulanmadığı için device-smoke gerekmez; deneme alanı FPS ölçümü yeterli. Commit + push, CI kontrolü.

== RAPOR (en çok 20 satır) VE DUR ==
- Her tür için önerdiğin 1. ve 2. aday ve tek cümle gerekçe.
- Aday sayfası linki.
- Ölçüm özeti, ön kontrol sonuçları, son SHA, CI.
Ben seçim şablonunu doldurup göndermeden 32.3'e GEÇME ve haritaya HİÇBİR ŞEY uygulama.
