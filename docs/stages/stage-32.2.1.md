AŞAMA 32.2 SEÇİMLERİM VE AŞAMA 32.2.1

Önce bu mesajın tamamını docs/stages/stage-32.2.1.md dosyasına AYNEN yaz ve commit et. STATE'e "Çalışan aşama: 32.2.1" yaz. Bağlam sıkışırsa bu dosyadan devam et.

== A. 32.2 SEÇİMLERİ (kalıcı kayıt) ==
Z1: A, Z2: C, Z3: E, Z4: A, Z5: A.
- Seçimleri ve kaynak/lisans bilgilerini sources.json'a ve docs/art/stage-32/candidates/README.md'deki seçim tablosuna işle.
- Z4-E'yi ELEME: "dere yatağı ve su kenarı için ikincil özel malzeme" olarak sakla ve kaydet.
- Diğer adayları repo dışındaki önbellekte tut, repoya girmesin.

== B. KALICI ZEMİN KURALLARI ==
docs/stages/stage-32-rules.md'ye "Zemin kuralları (32.2 kararları)" bölümü olarak ekle:
1. Fiziksel ölçek: Her doku gerçek dünya ölçüsünde kullanılır. Z2-C fiziksel ölçekte; 7 m karo KESİNLİKLE kullanılmaz. Kaynak sitenin belirttiği fiziksel boyutu (yoksa taş, yaprak, çakıl boyutundan tahmini) esas al.
2. Tekrarı gizlemek için yaprak, çakıl, taş gibi detaylar gerçek dışı BÜYÜTÜLMEZ. Tekrar; geçiş maskeleri, macro variation ve katman karışımıyla gizlenir.
3. Zemin türleri arasında sert sınır kabul edilmez. Yapıştırılmış yama görünümü (K-1'deki çakıl yaması gibi) hata sayılır.
4. Düşük kademede iki doku örneklemeli ucuz yol ve 32.1'deki performans kazanımı (Realme 8 Düşük ~30 FPS) korunur.
5. Sanat yönü: Gerçekçi, karanlık, nemli, sisli, kasvetli; soğuk nötr çevre renkleri ile sıcak lokal aydınlatmanın birleştiği dark fantasy atmosferi.
6. Bir bölgedeki tüm zemin katmanları aynı mevsim/iklim paletinden gelir.

== C. 32.5 İÇİN NOTLAR (şimdi uygulama, sadece kaydet) ==
docs/stages/stage-32.5-notes.md dosyasına yaz:
- Doğal geçiş maskeleri: yükseklik/erozyon/nem verisinden, gürültülü ve düzensiz kenarlar; dar ve geniş geçiş bantları karışık.
- Geniş ölçekli renk çeşitliliği (macro variation): 20-60 m ölçekte hafif ton ve nem farkı; karo tekrarını kırar, leke olarak okunmaz.
- Fiziksel ölçekte mikro detay: yakın planda ikinci detay katmanı, gerçek boyutta.
- Z5-A fazla açık: nemli, koyu, yer yer hafif yansımalı (roughness haritası ve ıslaklık maskesiyle) olacak.
- Z4-E dere yatağı ve su kenarı malzemesi olarak değerlendirilecek.

== D. FİZİKSEL ÖLÇEK KONTROLÜ (seçilen 5 doku) ==
Her seçilen doku için tablo: kaynak fiziksel boyut, kullandığın karo boyutu, gerekçe, en belirgin detayın (taş, yaprak, çakıl) gerçek boyutu. Uyuşmayanı düzelt. Deneme alanında golemin yanında yakın plan karesiyle ölçeği göster (golem ve kaya ölçek referansı).

== E. Z6 YOSUNLU ORMAN ZEMİNİ ADAYLARI ==
- Poly Haven ve ambientCG'den 5-6 CC0 aday (Z6-A ... Z6-F).
- Hedef nitelik: koyu zeytin yeşili, nemli, toprakla karışık, doğal yosun; yer yer toprak ve çürümüş yaprak görünür. Parlak, doygun veya "çim gibi" yeşil İSTEMİYORUM.
- 32.2'deki render setinin aynısı (a: oyun mesafesi gündüz, b: alacakaranlık, c: yakın gündüz, e: Düşük ucuz yol), fiziksel ölçekte. Aynı ortak renk düzeltmesi.
- Her aday için 1-2 cümle yorum ve önerin (1. ve 2. tercih).
- Z6'nın Z1 ile ilişkisini kısaca değerlendir (orman tabanında birlikte nasıl kullanılır).

== F. K-3 KOMBİNASYONU ==
- Seçtiğim beş doku (Z1-A, Z2-C, Z3-E, Z4-A, Z5-A) fiziksel ölçekte, doğal bir yerleşimde: patika ortada, iki yanda toprak ve çimen, kenarda çakıl ve çamur.
- Geçişler sert olmasın; bu adımda basit gürültülü maskeyle yumuşat (kalıcı geçiş sistemi 32.5'te). Yapıştırılmış yama görünümü olmamalı.
- Üç ışık durumu: gündüz 12:00, alacakaranlık, gece (deneme alanına bir fener koy, fener ışığında).
- Oyun mesafesi + yakın plan.
- K-4: Aynı yerleşim, en iyi Z6 adayı eklenerek (orman kenarı tarafında), aynı üç ışık durumunda.

== G. BAĞIMSIZ DOĞAL TEST ALANI ==
Mümkünse mevcut asset'lerle (kayalar, ağaçlar, kütükler, fener) hafif eğimli, kayalık ve ağaçlı ayrı bir test sahnesi kur (ana haritadan bağımsız, debug). K-3 dokularını burada da uygula; aynı üç ışık durumu. Mevcut ağaç/kaya asset'lerinin eskiliği değerlendirmeyi etkilemesin diye notunu düş (ağaçlar Aşama 34'te yenilenecek).

== H. KURALLAR ==
- Ana haritaya HİÇBİR şey uygulanmaz.
- Kareler offscreen/sabit çözünürlükte (pc-shot düzeltmesi), JPG 1600 px.
- Öz denetim: Her kareye kendin bak; sert sınır, yama görünümü, tekrar, plastik parlaklık, parlak yeşil varsa yorumda açıkça yaz.
- Ölçüm: K-3 deneme alanında Realme 8 Düşük FPS (tek satır), PC Orta GPU ms.
- godot-check + golden'lar, commit + push, CI kontrolü.

== I. SAYFA, RAPOR VE DUR ==
docs/art/stage-32/candidates-2/README.md: D (ölçek tablosu ve kareler), E (Z6 adayları), F (K-3 ve K-4), G (doğal test alanı), en altta seçim şablonu: "Z6: __, notlar: __".
Rapor (en çok 20 satır): Z6 önerin, ölçek düzeltmeleri, K-3'te gördüğün sorunlar, ölçüm, sayfa linki, SHA, CI. Sonra DUR. Z6 seçimimi göndermeden 32.3'e GEÇME.

== J. EK GÖRSEL HEDEFLER VE DOĞRULAMA ==

Bu bölüm önceki maddelerle çelişirse önceliklidir.

J1. ANA REFERANSLAR

Atmosfer, ışık ve sanat yönetimi:
C:\Users\Caglarium\Documents\Codex\2026-12-14\b-y\outputs\kamp.png

Zemin yerleşimi, malzeme geçişleri ve doğal çevre:
C:\Users\Caglarium\Documents\Codex\2026-12-14\b-y\outputs\K3.png

İki görseli de çalışmaya başlamadan önce görsel
olarak incele. Yalnız histogram analizi yapma.

Bunlar yapay zekâyla üretilmiş konsept hedefleridir.
Birebir piksel eşleşmesi beklenmiyor.

Referanslar repoya girmeyecek.

J2. DOĞAL TEST ALANI ZORUNLU

G maddesindeki "mümkünse" kaldırılmıştır.

Mevcut asset'lerle bağımsız bir doğal test alanı kur.

- Hafif yükselip alçalan arazi.
- Düz çizgi halinde olmayan kıvrımlı taş patika.
- Yol kenarında yer yer çamur.
- Patika taşlarının aralarına karışmış toprak.
- Bir tarafta orman tabanı.
- Diğer tarafta seyrek çimen.
- Alçak bölgelerde çakıl.
- Kısmen toprağa gömülmüş, farklı boylarda kayalar.
- Birkaç ağaç, kütük ve fener.
- Ölçek için golem.

K3.png'deki zemin kompozisyonunu örnek al.

Yeni köprü, su, ağaç veya bina üretme.
Mevcut asset'leri kullan.
Ana haritaya dokunma.

J3. KAMERA KARŞILAŞTIRMASI

Doğal test alanında iki kamera kullan:

A: Mevcut oyun kamerası.
B: K3.png referansına yakın, daha alçak ve
perspektif derinliği daha belirgin kamera.

Aynı sahneyi iki kamerayla alacakaranlıkta göster.
Kamera yüksekliği, eğim açısı, FOV ve hedef
mesafesini raporla.

Üretim kamerasını değiştirme.
Bu aşamada yalnız görsel karşılaştırma yap.

J4. DÜŞÜK / ORTA GÖRSEL KARŞILAŞTIRMASI

K-3 ve K-4 doğal test alanını aynı kamera ve
aynı ışık altında Düşük ve Orta olarak çek.

Özellikle:
- Zemin bulanıklığı.
- Malzeme ayrışması.
- Geçiş kalitesi.
- Tekrar görünürlüğü.
- Fener ışığı altındaki yüzey tepkisi.

Düşük kaliteyi mümkünse gerçek Realme 8
ekran görüntüsüyle de göster.
PC simülasyonuysa açıkça belirt.

J5. YOSUN YERLEŞİMİ

K-4'te yosunu rastgele geniş yeşil yamalar olarak
uygulama.

- Kaya dipleri.
- Ağaç kökleri çevresi.
- Gölgeli orman tabanı.
- Nemli ve alçak bölgeler.

Bu alanlarda yoğunlaşsın.
Patikanın sık kullanılan merkezinde seyrek olsun.

Şimdilik test sahnesinde basit maskeler yeterli.
Kalıcı dağılım sistemi 32.5'e not edilsin.

J6. GÖRSEL FARK ANALİZİ

Rapor sonunda K3.png referansı ile gerçek Godot
test sahnesini yan yana göster.

Şu başlıklarda kalan farkları açıkça yaz:

- Zemin malzemeleri
- Geçişler
- Arazi geometrisi
- Bitki örtüsü
- Aydınlatma
- Atmosferik derinlik
- Kamera
- Model kalitesi

Her farkın hangi aşamada giderileceğini belirt.
Henüz yapılmamış sistemleri bu aşamada geliştirme.

J7. KAPSAM KORUMASI

Bu ek maddeler yalnız test ve karşılaştırma içindir.
Üretim haritası, üretim kamerası ve ana oyun
shader'ları değiştirilmeyecek.

Düşük kademede iki örneklemeli arazi yolu korunacak.
Debug test sahnesi release APK'ya dahil edilmeyecek.

Z6 seçimimi beklemeden 32.3'e geçme.
