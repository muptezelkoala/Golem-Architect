# Görsel standart (Aşama 29) — her varlık bu kurallarla ölçülür

Güncel uygulamada AGENTS.md ve ART_DIRECTION.md önceliklidir. A3 revizyonu ve A4 C üretim ailesi doğrudan haritada kullanılır. Aşağıdaki eski aday, onay, sunum ve ölçüm adımları tarihsel referanstır.

## Session 03B · teslim ve değerlendirme · ONAY BEKLEYEN ÖNERİ

Ortak A–J ölçütleri korunur. [Üretim mimarisi](art/MODEL_PRODUCTION_PIPELINE.md) aileye özgü reçete, geometri bütçesi ve yükleyici sözleşmelerini içerir. [Pilot planı](stages/visual-pilot-plan.md) aşağıdaki dört ailelik denemeyi Pilot A olarak sınırlar. Çevre bütünü, erken karakter denemesi ve birleşik Android ölçümü B–D'de ayrı ele alınır. Geometri ve Android sayıları deneysel kalır.

### Her aday için doldurulacak kayıt

Kimlik / aile / sürüm / seed / kaynak özeti / lisans / üretici sürümü / pilot / bölge / kademe / cihaz / karşılaştırma sürümü / tarih. Her satır için gözlem, ölçüm, kanıt yolu ve açık kusur yazılır. Uygulanmayan satır gerekçelendirilir.

| Kontrol | Kanıt | Sonuç ve yeniden çalışma |
|---|---|---|
| Siluet, ana kütle, oran ve anatomi | A, yan görünüş, metre ve eklem ölçüleri | Bekliyor |
| Geometri ve LOD | Dış hat, yüzey başına üçgen, geçiş videosu | Bekliyor |
| Malzeme, çeşitlilik, eskime, ışık | Üç saat, yakın yüzey ve tekrar komşuları | Bekliyor |
| UV, normal ve AO | Izgara, dikiş, eğik ışık ve mip | Bekliyor |
| Zemin teması ve hareket | Taban, uç poz, adım ve olay zamanı | Bekliyor |
| Kamera A ve yakın plan | Önce/sonra kareleri ve referansla yerel kıyas | Bekliyor |
| Android performansı | Aynı rota farkı, profil ve termal sonuç | Bekliyor |
| Lisans ve tekrar üretimi | Kaynak, hak, hash, reçete ve ikinci çıktı farkı | Bekliyor |

Bağımsız durumlar tarih, değerlendiren kişi ve kanıtla işaretlenir. Puan otomatik kabul sağlamaz.

- [ ] Üretildi
- [ ] Teknik kontrol geçti
- [ ] Godot import ve gerçek yükleyici doğrulandı
- [ ] Görsel değerlendirme bekliyor
- [ ] Kullanıcı görsel olarak kabul etti
- [ ] Android performansı doğrulandı
- [ ] Harita genelinde kullanıma hazır

<!-- Session 03B sonu -->

## Ortak üretim standardı · Session 03 · 17 Aralık 2026

**Geçerli kararlar.** Android, Godot 4.7.2 Mobile, üretim kamerası A, sabit 30 Hz sim, mevcut oyun ve lisans kuralları korunur. [Sanat yönü](ART_DIRECTION.md) tasarım kimliğini, [dokuz referans](art/REFS_DARK.md) hedef niteliği, [denetim](art/ASSET_AUDIT.md) bugünkü durumu gösterir. Kalite hedefi Orta/Yüksek. Düşük telefon yaklaşık 30 FPS, uygun Orta/Yüksek cihaz 60 FPS hedefler. **Görsel kabul yalnız kullanıcıya aittir.**

**ONAY BEKLEYEN ÖNERİ.** A–J'deki üretim yöntemleri, örnek ölçüler, eşikler, yeni bütçeler ve pilot planı deneme içindir. Önceden verilmiş kararlar ve ölçümler ayrıca belirtilmiştir. Tarihsel 1–6. bölümlerin metni sonda korunur. Bu metin yeni aşama açmaz.

### A · Fiziksel ölçek

1 birim = 1 m. Önce gerçek boyutta kontrol, sonra A kamerasında mevcut sim ayak iziyle karşılaştırma. Aşağıdaki başlangıç aralıkları modelleme mastarıdır. Dünyayı, geçitleri veya hitbox'ları kendiliğinden değiştirmez.

| Aile | Başlangıç ölçüsü | Denetim |
|---|---|---|
| Golem, insan, iskelet | 2,4–2,6 / 1,65–1,75 / temel 1,8–1,85 m boy | Ayak–tepe, aynı düzlem, mevcut görünüm çarpanları ayrıca |
| Ev, kapı | 2,8 m duvar, 5–5,5 m mahya, 2–2,2 m insan kapısı | Eşik, gövde ve çatı oranı. Golem geçişi varsayılmaz |
| Köprü | Mevcut uzunluk 2 × half_len, genişlik 2 × half_wid. Tahta eni 0,15–0,30 m | Sim ekseni, uç kotu, korkuluk kutuları |
| Ağaç, çalı, ot | Çam 5–6, kuru 4–5,5, çalı 0,4–1,4, ot 0,08–0,45 m | Türün kaynak ölçüsü öncelikli, kartı görünürlük için büyütme |
| Kaya, çakıl | Ana parça 0,5–2 m, küçük taş 0,03–0,15 m | Gömülü taban, yol ve ayak oranı |
| Kamp | Sandık 0,8, fıçı 1,0, meşale direği 2,4, fener 2,7 m | Çadır açıklığı insanla, teker ve kasa mevcut collider ile kontrol edilir |

**Kayıtlı Z seçimi.** [Fiziksel karo notları](stages/stage-32.5-notes.md) uyarınca Z1-A 2,35 m, Z2-C 1,80 m, Z3-E 2,10 m, Z4-A 1,30 m, Z5-A 1,30 m, Z6-E 2,00 m, kıyıya özel Z4-E 2,16 m. Z2-C 7 m'ye açılmaz. Ahşap, kaya, sıva ve diğer malzemelerde library.json veya kaynak size_m üzerinden UV kurulur. Bilinmeyen boyut kapı, el, taş veya yaprak kıyasıyla tahmin olarak kaydedilir. Tekrarı kırmak için fiziksel detay büyütülmez.

### B · Geometri

- Önce tek renk siluet ve ağırlık merkezi, sonra taşıyıcı kütleler, eklemler ve açıklıklar. A'da dış hattı değiştiren kök, kırık, kaburga ve payanda geometride kalır. Orta ölçekte birleşim, katman ve aşınma işlenir. Piksel altı lif ve çizikler normal/pürüz kanalına taşınır.
- Sert kenarda ışığı yakalayacak pah denenir. Başlangıçta küçük kenarın %1–5'i, yakın planda bir pikselden az görünüyorsa bake ile karşılaştırılır. Her kenara eş pah verilmez. Aşınma temas ve yük noktalarına, kırıklar malzemenin damarına göre yerleştirilir.
- Doğal asimetri taşıyıcıyı veya anatomiyi bozmaz. Aynı belirgin kırık üç komşuda aynı yönde tekrarlanmaz. Sabit taban zemine uyarlanır, hareketli parçada açıklık ve iç içe geçme uç pozlarda denetlenir. İnsan ve iskelette omuz–dirsek–el, kalça–diz–ayak hattı izlenir.

### C · UV ve ekrandaki ayrıntı

**Gözlem.** [forest_day](art/stage-32/cover-production/after/forest_day.jpg) ve [yakın plan](art/stage-32/cover-production/after/forest_day_close.jpg) 1600×1000 çıktı. Gölge hariç golem dış kutusunun yaklaşık yüksekliği 180 ve 470 px (%18 ve %47, elle okuma). Bunlar nihai görüntü pikselleri. IsoCamera A dikey FOV 28°, eğim 30°, yaw 45°. Hedef düzleminde görüş yüksekliği clamp(13 × en/boy, 21, 25) / (en/boy). Örneğin 2400×1080 için 11,25 m, ölçek 0,55/0,70 ile yaklaşık 53/67 iç piksel/m. Bu hesap perspektif ve yüzey eğiminden önceki mühendislik kestirimidir.

| Aile | Yakın/LOD0 başlangıcı (texel/m) | Uzakta |
|---|---|---|
| Golem, yüz ve el | 384–512 | 128–256, ana derz ve bakış kalır |
| İskelet, NPC, kamp | 256–384 | 96–192, atlas içinde siluet korunur |
| Yapı, köprü, kaya, gövde | 192–256, temas ve trim 384 | 64–128, ince birleşim dokuya işlenir |
| Zemin ve kıyı | 1024 / fiziksel karo metresi, normal ayrı ölçülür | Mip seçimi, iri yol izi korunur |
| Yaprak, çalı ve kart | 128–256, şeffaf boşluk hariç | Mip alfa ve küme okunurluğu |

**Öneri.** Aynı kenar için UV uzunluğunu texel cinsinden ölç. Dünya uzunluğuna bölerek texel/m, iç görüntüdeki uzunluğuna bölerek texel/piksel değerini bul. A mesafesinde kritik yüzlerde en az 1 texel/iç pikseli başlangıç kontrolü yap. Yakın incelemede kaynak sınırını, uzakta titreşimi raporla. Kontrol ızgarasında gerilme ≤1,5×. Benzersiz bake adaları çakışmaz. Atlas adalarında 1K için başlangıç 8 px taşırma, 2K için 16 px, son kullanılan mipte sızıntı denetimi. Tekrarlı kenar ve tahtada trim sheet, özel kahraman yüzeyinde ayrı UV. Normalin yönü, renk uzayı, ETC2 cihaz sonucu ve mip zinciri denetlenir.

### D · Malzeme

Albedo sRGB, sabit gölge ve ışık lekesi içermez. Normal OpenGL yönünde, normal ve ORM doğrusal veridir. ORM kırmızı AO, yeşil roughness, mavi metallic. AO oyuk ve temas içindir. Yönlü gölgeyi iki kere karartmamalı. Eski 1. bölümdeki aralıklar karşılaştırma başlangıcı, [malzeme hattı](art/MATERIALS.md) ve gerçek yüzey tepkisi birlikte incelenir.

- Taş ve harçta kırık yüz ile derz, ahşapta lif yönü ile kesit, kumaş ve deride gerilim ile dikiş, kemikte gözenek ile eklem, metalde aşınmış kenar ile pas ayrılır. Dielektrik ve oksit için metal 0, temiz metal için 1, ara değer yalnız karışan pikselde. Renk farkıyla birlikte roughness farkı aranır.
- Toprak ve taşta ıslaklık çukur ve su yakınında pürüzü düşürür. Parlama tüm yüzeye yayılmaz. Kir dipte, aşınma geçişte, pas bağlantıda, yosun gölgeli nemli kök ve kayada yoğunlaşır. Ana patika merkezini yosun örtmez. Yakın yüzey, birkaç metrelik kümeler ve 20–60 m ton değişimi ayrı kontrol edilir.
- Atlas kartı, su, sis, emisyon ve VFX için gerekli kanallar ayrıca gerekçelendirilir. Geçici vertex rengi taban malzeme yerine geçmez. Düşük'te sıkıştırılmış renk yolu korunurken fiziksel oran ve yol kontrastı kaybolmamalı.

### E · Özgün üretim ve teslim

**Bulgu.** make-pbr Blender/Python adımlarını ve pbr-import.mjs işini zincirler. pbrkit.py ortak yardımcıları, ruins.py modülleri, cart.py trim kullanımını, golem.py özel bake'i, rocks.py varyasyonu örnekler. Eski textures.py ve ground.py üretimi güncel fotogrametri kütüphanesiyle karıştırılmaz.

**Öneri.** Kontrollü seed ve parametrelerle tekrar üretilebilir temel şekil, ardından elle denetlenen özgün siluet. Yüksek ayrıntılı kaynakta kırık ve birleşim, mobil ağda dış hat ve deformasyon korunur. UV açıldıktan sonra sabit üçgenleme ve aynı tangent uzayında normal/AO bake, kafes taşması ve dikiş kontrolü yapılır. Modüller ortak ölçü, pivot ve trim paylaşır. LOD1 için kaynak üçgenlerin %40–60'ı, LOD2 için %15–25'i denenir. Küçük basit ağda LOD gideri kazancı aşarsa menzil kesmesi değerlendirilir.

- GLB öncesi metre, uygulanmış dönüşüm, taban, eksen, yüz normali, UV, materyal aile adı, parça listesi ve sınır kutusu kaydedilir. Genel ArtAssets yolunda tek mesh ve adlandırılmış yüzeyler tercih edilir. Özel rig, köprü ve golem yükleyicilerinin çocuk sözleşmesi [denetimde](art/ASSET_AUDIT.md). Ek yüzey veya düğüm gerekiyorsa önce uyumluluk kararı alınır.
- Daha sonraki izinli üretimde Godot import sonrası ve gerçek yükleyici çıkışında parça, yüzey, materyal adı, tangent, LOD ve AABB tek tek karşılaştırılır. Kaybolan parça, varsayılan taşa düşen aile, değişen pivot veya collider uyumsuzluğu teslimi durdurur. Kaynak, lisans, değişiklik ve hash kaydı korunur.

### F · Bitki

Küçük ot ve yabani bitkide izinli CC0 fotoğraf kartları, küçük döküntüde izinli sadeleştirilmiş fotogrametri. R1 tutam solması ve kök tonu karşılaştırma tabanı. İnce alfa, mip kapsamı, rüzgârda sabit kök ve yığılmış saydam piksel ayrı sınanır. Ağaç, çalı ve büyük bitki özgün geometri gerektirir. Gövde çatallanması, kök çıkışı ve ana dallar hacimli kalır. Yaprak gruplarında açık aralıklar, uzak taçta siluet LOD denenir. Çalıyı büyütülmüş ot kartıyla temsil etme.

### G · Animasyon

Rig'in dinlenme pozu, eklem eksenleri ve bağlantı noktaları sürümlenir. Golem rijit taşlarda omuz/kalça ağırlık aktarımı, insan ve iskelette diz, dirsek ve ayak bileği kontrol edilir. Yürümede sabit basışta yatay kayma başlangıç toleransı 3 cm, düz zeminde dikey hata 2 cm. Eğim, duruş, koşu ve atılma ayrıca izlenir. Saldırı hazırlığı, temas, tepki, toparlanma ve beklemeye geçişte poz sıçraması aranır. Görsel temas sim olayından en çok bir çizim karesi sapmalı. Hit-stop ve duraklatmada zaman akışı korunur. Sim tick'i, hasar, RNG, menzil ve hareket değişmez. VAT için görünüm ve kemik sayısı, kare sayısı, doku belleği, vertex okumaları ve gölge tekrarları ölçülür. Yeni ağırlık veya rig önce tek görünümde mevcut kliplerle denenir.

### H · Işık ve atmosfer

Nötr soğuk ortamda gündüz yüzey yönü, alacakaranlıkta sıcak ışığın düşüşü, gece ay ve ateş arasındaki gölge detayı aranır. Ateş dışına yayılan turuncu örtü, gölgedeki kayıp siluet ve ıslak zemindeki geniş beyaz parlama hata adayıdır. Ayak, duvar dibi ve kökte temas kararması ile yönlü gölge karşılaştırılır. Yer sisi ile uzak sis ayrı değerlendirilir. Sağlık çubuğu olmadan düşmanın pozu ve saldırı yönü seçilebilmeli. Lüma, sıcak oranı ve bölge kontrastı açıklayıcı kayıttır.

### I · Kompozisyon

Her nesne için işlev veya görsel gerekçe, geçiş alanı ve çarpışma karşılığı yazılır. Patika ortası aşınmış, kenarları düzensiz, kaya–kök–duvar dipleri iklime uygun kümeli olmalı. Savaş alanının merkezinde yön ve kaçış hattı açık bırakılır. Aynı açıdan tekrarlanan sancak, eş aralıklı taş ve aynı boyda bitkiler işaretlenir. Kopya denetimi içerik silme yetkisi vermez.

### J · Görsel ve teknik kabul önerisi

[Denetim satırları](art/ASSET_AUDIT.md) ile aynı numaralar kullanılır. Her satıra kare çifti, hareket sonucu, kademe, maliyet farkı, açık kusur ve kullanıcı kararı bağlanır. Ölçülmeyen alan açık kalır.

| Alan | Üretim yöntemi | Android riski | Gözle ve ölçümle kontrol |
|---|---|---|---|
| 01 Arazi | Kot profili, kontrollü erozyon | Ağ ve yükleme | Köprü girişinde basamak, chunk sınırında görünür yarık yok |
| 02 Zemin | Fiziksel karo ve geçiş maskesi | Doku okuma ve bant genişliği | A'da yol üç saatte ve L0'da izlenir, yama veya ızgara yok |
| 03 Ağaç | Özgün dallanma, taç LOD | Gölge ve alfa | Üç komşu taç farklı, geçişte gövde kaybolmaz |
| 04 Büyük bitki | Hacimli dallar ve yaprak kümeleri | Alfa yığılması | İki bakışta hacim korunur, kök havada kalmaz |
| 05 Örtü | Foto kart, tutam solması | Overdraw ve worker | Yürüyüş ve atılmada beyaz kenar, toplu sıçrama veya hücre çizgisi yok |
| 06 Kaya | Kırıklı ana form ve bake | Varyant belleği | Dipte ışık aralığı yok, dik yüzde gerilme ≤1,5× |
| 07 Su | Akış yönü, sığlık ve kıyı maskesi | Saydam piksel | Akış eğimle uyumlu, kıyı ile yatak kesintisiz, köpük temasla sınırlı |
| 08 Yapı | Modüler cephe, trim, köprü kiti | Yüzey ve gölge sayısı | Kapı/tahta ölçeği A ile tutarlı, geçiş ve korkuluk simle örtüşür |
| 09 Harabe | Modüler kırık ve dip geçişi | İkinci yüzey | Kemer taşıyıcıya oturur, tekrar eden kesit veya açık dikiş yok |
| 10 Kamp | Ortak atlas, kumaş ve bağlantı | Çok sayıda küçük çizim çağrısı | Ateş yanında kumaş, ahşap ve metal ayrılır, saldırı hattı okunur |
| 11 Golem | Bağlantı sözleşmesi ve bake | Parça draw'ları | Altı bölgede boşluk/kesişme yok, oyun ve önizleme aynı |
| 12 Düşman | Ortak rig ve atlas | VAT ve görünüm sayısı | Dört etkin tip A'da siluetten ayrılır, göz ve silah doğru yerde |
| 13 NPC | Ortak oran ve giysi atlası | Figür başına batch | El, baş ve giysi ayrılır, yol ve duruşta taban teması korunur |
| 14 Animasyon | Poz ve olay eşlemesi | CPU güncelleme, GPU skin | G'deki basış ve temas eşikleri, duraklatmada poz sabit |
| 15 Işık | Yönlü ışık ve sınırlı havuz | Gölge geçişleri | Üç saatte ayak teması ve düşman seçilir, ışık değişimi sıçramaz |
| 16 Atmosfer | Yer ve uzak sis katları | Ekran dolumu | Ön, orta, uzak plan ayrılır, yakın uyarı kaybolmaz |
| 17 VFX | Havuz, atlas ve süre sınırı | Saydam dolum | En yoğun vuruşta uyarı sınırı ve hedef görünür, flaş ≤0,12 s |

### Android · kanıt ve bütçe

**Tarihsel eşikler.** Aşama 29'un 4. bölümünde golem 4 bin, karakter 2,5 bin, yapı 5 bin, props 3 bin, kaya 1,5 bin, ağaç 2 bin, örtü 60 üçgen. Sahne 280 draw, 500 bin primitif, GPU 10 ms. Bu sınırlar yeni kabul koşulu olarak aktarılmadı.

**Önceki ölçümler.** Session 03'te oyun, import veya cihaz çalıştırılmadı. Rotalar, sürümler ve ısıl durumlar farklıdır.

| Kayıt | Sonuç | Yorum sınırı |
|---|---|---|
| [32 pilot Tab S10 FE](perf/tab-s10-fe-2026-12-13-stage32-pilot.md) | Orta 57,2 FPS / 15,4 ms GPU, 10 dk 53,0 / 17,0. Yüksek 51,2 / 17,4 | Üretim örtüsü öncesi, sürdürülebilir 60 doğrulanmadı |
| [32.1 Realme 8](perf/realme8-2026-12-14-stage32-1.md) | Düşük rota 12,7 → 30,1 FPS. Köyde ucuz yol açık 30,7, kapalı 15,1 | İki okuma yolunun korunması önemli |
| [32.3b-2 üretim](art/stage-32/cover-production/README.md) | Realme Düşük L0 29,6 FPS, GPU 29,2 ms, ana 10,5 ms, 163 draw. Orta 8,6 → 8,2 FPS, GPU 114,2 → 120,9 ms. PC Orta orman +0,18 ms | R1'in ek maliyeti cihazla değişiyor. Orta zaten yavaştı |
| Session 02 devir ölçümü, RMX3085 | Düşük gündüz 30,2 / 27,9 / 29,1, gece 29,6 FPS. Orta 8,3 / 8,1, Yüksek 7,6 / 7,5 gündüz/gece | İlk gündüz GPU 27,55 / 120,93 / 140,23 ms, p99 kare 51,82 / 145,57 / 144,66 ms. Orta/Yüksek tekil koşular |
| Aynı oturum | Gündüz ilk koşular 161 / 272 / 275 draw, 93 533 / 344 418 / 379 175 primitif. Orta köy base 7,5, nocover 7,5, terrainflat 11,6 FPS | Primitif sayacı salt üçgen değildir. Kalite geçişleri 4/4 başarısız, yeniden açılan kademeler ayrı kıyaslanmalı |

**Mühendislik kestirimi.** Aynı çözünürlükte 0,55'ten 0,70'e çıkış iç pikseli yaklaşık 1,62 katına çıkarır. 1K kare doku 8 bit/piksel sıkıştırma ve tam mip ile yaklaşık 1,33 MiB, üç böyle harita yaklaşık 4 MiB tutar. Gerçek format, katman ve kopyalar ayrıca sayılır. Bunlar bellek ölçümü veya FPS tahmini değildir.

**ONAY BEKLEYEN ÖNERİ · ilk deneme tavanları.** Aynı kamera ve yoğun rota için profil çıkarırken kullanılacak sınırlar. Donanım sınıfı ve gerçek sayaçlarla yeniden ayarlanır. CPU ve GPU süreleri örtüşebilir, alt kalemler toplamın içindedir.

| Ölçü | Düşük telefon | Orta uygun cihaz | Yüksek uygun cihaz |
|---|---|---|---|
| FPS / ortalama kare | ≈30 / 33,3 ms | 60 / 16,67 ms | 60 / 16,67 ms |
| p99 kare / ana CPU p95 / GPU p95 ms | 50 / 16 / 30 | 25 / 9 / 14 | 25 / 9 / 14 |
| Görünür üçgen / model örneği | 110 bin / 100 | 300 bin / 180 | 420 bin / 240 |
| Toplam draw / model başına yüzey | 170 / 1, özel 2 | 250 / 2 | 300 / 2, özel 3 |
| Yerleşik doku / olağan aile | 96 MiB / 512 px | 160 MiB / 1K | 224 MiB / 1K |
| Zemin ve atlas | 1K, R1 kapalı | 1K, mevcut R1 2K | 1K, ölçümle zemin 2K, R1 2K |
| Arazi shader GPU / yöntem | 8 ms, 2 okuma | 4 ms, 2 katman | 4 ms, 2 katman |
| Alfa kaplaması / ekran alanı | ≤0,5× | ≤1× | ≤1,5× |
| Gölge GPU / yönlü bölme / gölgeli yerel | 3 ms / 1 / 0 | 2 ms / 2 / 0 | 2,5 ms / 2 / 0 |
| Model LOD1 / LOD2 / dekor kesimi | 15 / 30 / 60 m | 22 / 42 / 80 m | 28 / 55 / 100 m |
| Chunk yükleme / ana iş parçacığı toplamı | 1/kare, 1 ms | 2/kare, 1 ms | 2/kare, 1 ms |
| Animasyon CPU / GPU | 1,5 / 2 ms | 1 / 1,5 ms | 1 / 2 ms |
| Savaş VFX GPU | 1,5 ms | 1 ms | 1,5 ms |
| Toplam GPU belleği / süreç PSS | 220 / 600 MiB | 330 / 850 MiB | 430 / 1100 MiB |
| 10 dk ısınma sonrası FPS kaybı | ≤%10 | ≤%10 | ≤%10 |

**Ölçüm önerisi.** Üçgen ana 3B geçişte örneklerle çarpılır, gölge ayrıca sayılır. Model sayısı görünür figür/obje sayısıdır, birleştirilmiş arazi ve kartlar ayrı yüzey/üçgen dökümüne girer. Yüzey sınırı tek mesh içindir. Draw tüm kareyi kapsar. Alfa yükü saydam ve kesmeli katmanların toplam örtülen piksel alanı / iç ekran pikseli, üst üste binenler tekrar sayılır. GPU alt sürelerini aynı noktada tek özellik açık/kapalı ve mümkünse GPU zamanlamasıyla ölç. Ölçülemeyen alt süreyi toplamdan keyfi paylaştırma. Termal kısma, sürekli büyüyen PSS, geç beliren hücre ve bellek uyarısını ortalama FPS iyi olsa da ayrıca raporla.

- **Yenileme öncesi öneri.** Önce seçilen, kaydedilen ve fiilen uygulanan kademeyi doğrula. Ardından sabit kamera ve rotada arazi, gölge, çözünürlük, örtü, görüş mesafesi ve yüklemeyi tek değişkenle ayır. Düşük yol görünürlüğü, sim sıçramaları ve worker gecikmesi ayrı incelenir. R2 ve otomatik seçim açık karardır.
- **Pilot sırasında ve sonrasında öneri.** Önce tek aile farkı, sonra birlikte görünür maliyet, LOD geçişi, batch, atlas, gölge ve hareket sırasında ısınma testi. Eski koni ağaçlara elle LOD, değişecek düz renk ağlara tek tek UV, eski kamp parçalarına kalıcı atlas veya eski rig'e özel sıkıştırma erken yapılırsa boşa gidebilir. Maliyet aşımında önce ölçülen pahalı katmanı daralt, kalite standardını eski modellere indirme.

### Temsilî bölge · ONAY BEKLEYEN ÖNERİ

**Yer.** Mevcut köprü ve iki dere kıyısı tek küçük pilot için en çok birleşimi sınar. K3'teki kot, su, yol ve bitki ilişkisi aynı kadraja girer. Kamp ateş ve savaş okumasında daha güçlü, orman taç ve alfa yükünde daha güçlü. İkisi de başlangıçta karşılaştırma noktası olarak kalır. Köprü tek başına karakterleri, köyü veya savaş kalitesini onaylatmaz. Yeni sahne, yerleşim veya içerik gerekmez.

**Asgari sıra.** Mevcut giriş ve yol izi ölçülür. Bir kıyı kayası → bir köprü kiti (deck, rail, post) → bir mevcut ağaç tipi → bir mevcut çalı karşılığı. Bunlar dört ailelik kapsam tavanıdır, alanda bulunmayan tür eklenmez. Golem, R1/L0 ve su kontrol katmanları olarak korunur. Ahşap trim, taş/ıslak kıyı, kabuk/yaprak, fiziksel patika ve mevcut Z4-E seçimi karşılaştırılır. Su ve arazi değişiklikleri ancak ayrı kapsam verilirse denenir.

**Karşılaştırma.** [N-4 temel kareleri](art/stage-32/candidates-2/) ve [n4-compare](../tools/art/n4-compare) ortak kontrol kalır. Üretimde bridge, water, camp, forest, village ve ruin noktalarında A oyun mesafesi, aynı yakın plan, saat 12.00 / 18.30 / 23.00, sabit tohum, saat, kamera, HUD ve kademe ile önce/sonra. B ve C ayrı gelecekteki kamera incelemesine bırakılır. Referanslar yalnız yerelde yan yana değerlendirilir.

**Karar deneyi.** İleride izinli Android doğrulamasında her kademe ayrı açılır, gerçek iç çözünürlük kaydedilir. Aynı cihaz ve başlangıç sıcaklığında üç eşleşmiş rota, ardından 10 dakika sürekli hareket. Yürüme, koşma, atılma, iki yönde köprü geçişi ve kamera takibinde temas, kayma, mip titreşimi, LOD sıçraması, geç yükleme ve savaş okunurluğu incelenir. Ortanca koşu, %1 düşük, p99, >50 ms kareler, CPU/GPU, draw, bellek ve ısı raporlanır. Kalite geçişi ayrıca sınanır.

Kullanıcıya giriş silueti, ahşap ve taş ayrımı, su–kıyı teması, patikanın üç saatte izlenmesi ve hareket kararlılığı ayrı gösterilir. Başarısızlıkta yalnız sorumlu model, malzeme, birleşim veya render maliyeti yeniden ele alınır ve aynı çiftler tekrarlanır. Kullanıcı görsel kabulü ve teknik inceleme olmadan haritaya yayılmaz.

## Tarihsel standart · Aşama 29

Aşağıdaki özgün yöntem, sayılar ve araç tarifleri geçmiş kayıttır. Güncel malzeme ve kaynak kararları için üst bölümler geçerlidir.

Taban: Aşama 28 tuğla duvar/kemer pilotu (`tools/art/blender/ruins.py`). Hedef gerçekçi PC oyunu değil: tutarlı, dokulu,
karanlık fantezi; 60 FPS (Tab S10 FE). Hazır varlık yok: model ve doku `tools/art/` betikleriyle seed'li üretilir.

## 1. Malzeme
- Her model UV'li ve PBR: albedo + normal (OpenGL, Godot'ta `normal_map=1`) + ORM (R AO, G roughness, B metal). **Yalnız vertex rengi YASAK**
  (vertex rengi yalnız ton/AO/yosun çarpanı olabilir).
- Aile başına tek malzeme (`data/art/pbr.json`, `ArtDirector.pbr_mat`); glTF yüzey adı = aile. Ateş/parıltı emisyonu yalnız ayrı yüzey.
- Doku yapılı olmalı: kaya katmanı, kırık, çatlak, tuğla/derz, ahşap damarı, toprakta taş/kök/yaprak. **Benekli gürültü dokusu YASAK**
  (ölçü: doku tek başına fbm/Worley ise reddedilir; en az bir yapısal öğe ve yükseklikten türeyen normal zorunlu).

| Malzeme | Albedo sRGB lüma (min–maks) | Roughness | Metal |
|---|---|---|---|
| Kaya, taş tuğla | 0,10–0,38 | 0,70–0,95 | 0 |
| Toprak, çamur, yaprak | 0,06–0,30 (ıslak −%30) | 0,55–1,0 (ıslak 0,25–0,5) | 0 |
| Ahşap | 0,08–0,32 | 0,60–0,90 | 0 |
| Demir (paslı) | 0,10–0,30 | 0,45–0,85 | 0,3–0,9 |
| Kumaş (çadır, sancak) | 0,08–0,40 | 0,80–1,0 | 0 |
| Kemik, beyaz sıva/sütun | **en çok 0,55** | 0,60–0,85 | 0 |
| Su | koyu 0,02–0,08 | 0,05–0,15 | 0 |

Açık albedo üst sınırı 0,55 (kemik, beyaz sıva, kumaş ateş yanında patlamasın); sahnede `art_grade` ayrıca 0,62'de yumuşak keser.

## 2. Model
- Kenarlar pahlı (bevel ≥ 1 segment, en küçük kenarın %3–8'i); düz kutu/silindir silüeti yok, kırık/aşınmış kenar.
- Zemine oturma: taban zemine en az 5 cm gömülü (havada duran top/kaya yok); dibinde pişmiş AO.
- Tek ölçek sistemi (1 u = 1 m):

| Varlık | Yükseklik (m) | Not |
|---|---|---|
| Golem | 2,4–2,6 | Oyuncu; en iri insansı |
| İskelet (minion/rogue/warrior) | 1,8–1,85 | Kaptan 2,2 |
| İnsan (köylü, NPC) | 1,65–1,75 | Baş = boy/7,5 |
| Kapı (ev) | 2,0–2,2 | Golem eğilerek sığar |
| Ev duvarı / çatı tepesi | 2,8 / 5,0–5,5 | |
| Sandık / fıçı | 0,8 / 1,0 | |
| Meşale direği / fener | 2,4 / 2,7 | |
| Çam / kuru ağaç | 5–6 / 4–5,5 | |

## 3. Doku yoğunluğu (texel/m)
- Oyun kamerasında 1 ekran pikseli ≈ 1,5–2 cm: yakın varlıklar ≥ 256 texel/m (512 doku 2 m'lik yüze), zemin ≥ 128 texel/m + detay.
- Büyük yüzeyler (zemin, uçurum, duvar): döşenebilir doku + makro renk değişimi + detay normal; tek doku tekrar periyodu < 4 m ise
  stokastik döndürme/karıştırma zorunlu.
- Dik yüzeyde dünya-XZ UV yasak: triplanar (dünya Y'sine hizalı katman) veya UV'li ayrı model; gerilme oranı ≤ 1,5.

## 4. Bütçe (üçgen / doku, oyun içi)

| Kategori | Üçgen (LOD0) | LOD1 (≥ 35 m) | Doku |
|---|---|---|---|
| Golem | ≤ 4 k | – | 1024 kendi bake |
| Karakter (iskelet, köylü) | ≤ 2,5 k | ≤ 1 k | aile 512 |
| Yapı (ev, harabe, köprü) | ≤ 5 k | ≤ 2 k | aile 512 + trim |
| Props (sandık, araba, mangal) | ≤ 3 k | ≤ 1 k | props trim 512 |
| Kaya / uçurum kayası | ≤ 1,5 k | ≤ 600 | rock 512 |
| Ağaç | ≤ 2 k | ≤ 800 | kabuk/yaprak 512 |
| Zemin örtüsü (çakıl, dal, ot) | ≤ 60 | – | zemin dizisi |

Sahne: ≤ 280 çizim çağrısı, ≤ 500 k primitif (64 düşman bench), GPU ≤ 10 ms.

## 5. Işık ve renk
- Sıcak renk yalnız ateşte; sancak kırmızısı tek doygun vurgu. Vuruş flaşı nötr, kenar ağırlıklı, ≤ 0,12 s, renk kayması yok.
- Gece okunurluk: ışık havuzu/karanlık kontrastı (ART_DIRECTION ölçüsü).

## 6. Kontrol yöntemi (her varlık, her aşama)
1. `--model-sheet <aile>`: sabit kamera yakın plan + oyun mesafesi, gündüz ve gece (`tools/art/device-shot`).
2. Oyunda aynı kamera konumundan önce/sonra (`--shot <yer> --time 11|23 --time-scale 0`, yakın plan `--zoom 0.4`).
3. Ölçülenler: üçgen ve doku boyutu (`docs/art/ASSET_AUDIT.md` betiği), albedo lüma aralığı (doku ortalaması ve %98),
   UV var/yok, normal haritası içe aktarma bayrağı (`test_pbr_assets`).
4. Uymayan varlık ASSET_AUDIT'te "uymuyor" kalır; otomatik "tamam" yok.
