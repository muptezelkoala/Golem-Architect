AŞAMA 32.3a — DOĞAL BİTKİ ÖRTÜSÜ VE ZEMİN DOLGUSU

32.3 planının temelini onaylıyorum.
Aşağıdaki kararlar ve ek gereksinimlerle ilerle.

Önce CLAUDE.md, STATE, stage-32-rules.md,
stage-32.3-plan.md, stage-32.5-notes.md ve ilgili
mevcut sistemleri incele.

Bu mesajın tamamını docs/stages/stage-32.3a.md
dosyasına aynen kaydet ve commit et.

STATE'e "Çalışan aşama: 32.3a" yaz.

Bağlam sıkışırsa bu dosya ve STATE üzerinden devam et.

==================================================
A. KARARLAR
==================================================

1. 32.3 iki aşamaya ayrılacak.

32.3a:
Kaynaklar, adaylar, bitki sistemi geliştirmeleri,
bağımsız N-4 test sahnesi, görsel karşılaştırmalar
ve performans ölçümleri.

32.3b:
Kullanıcı seçimi sonrasında haritaya uygulama,
optimizasyon ve tam doğrulama.

32.3a sırasında üretim haritasının görünümü
değişmeyecek.

2. Sarı çiçekler:

Karahindiba ve kırlangıçotu mevcut bölgenin
varsayılan dağılımından çıkarılacak.

Kaynak kayıtları korunacak. Gelecekte farklı biyom
ve mevsimlerde değerlendirilebilir.

Mevcut bölge için mat, koyu, yarı kuru ve doğal
türler seçilecek.

3. Eğrelti:

Küçük eğrelti CC0 fotoğraf tabanlı kart olabilir.

Yaklaşık 35-40 cm üzerindeki, silüeti belirgin ve
yakından görülen büyük eğreltiler projeye özgü
model olarak sonraki aşamada değerlendirilecek.

4. Küçük taşlar:

Çakıl, küçük taş, dal, kök ve yaprak kümelerinde
CC0 fotogrametri kullanılacak.

32.3a'da adayları hazırlanacak ve denenecek.
32.3b'de seçilenler uygulanacak.

Büyük kayaların yenilenmesi Aşama 33'te kalacak.

5. Düşük kalite:

Çok seyrek yakın bitki örtüsü deneysel olarak
test edilecek.

Performans ve görsel kalite yeterli çıkmadan
varsayılan olarak etkinleştirilmeyecek.

==================================================
B. ANA GÖRSEL REFERANSLAR
==================================================

C:\Users\Caglarium\Documents\Codex\2026-12-14\b-y\outputs\K3.png

C:\Users\Caglarium\Documents\Codex\2026-12-14\b-y\outputs\kamp.png

İki referansı da çalışmaya başlamadan önce
görsel olarak incele.

Ana hedef:
- Gerçekçi, atmosferik, kasvetli dark fantasy.
- Nemli, soğuk ve doğal orman ortamı.
- Düşük doygunluk.
- Soluk zeytin yeşili, kuru sarı-kahve,
  koyu yosun ve toprak renkleri.
- Farklı yoğunlukta bitki kümeleri.
- Canlı ancak bakımsız ve vahşi doğa hissi.

Kaçınılacaklar:
- Parlak ve doygun yeşil.
- Golf sahası görünümü.
- Tarla gibi sıralı otlar.
- Her yere eşit dağıtılmış bitkiler.
- Aynı boy ve aynı yön.
- Plastik ve yapay parlaklık.
- Tekrarlanan belirgin bitki şekilleri.
- Aşırı kalabalık, oynanışı örten bitki örtüsü.

Referanslar repoya girmeyecek.

==================================================
C. KAYNAK VE VARLIK YÖNETİMİ
==================================================

Mevcut 7 CC0 kaynağın kayıtlarını tamamla.

Her kaynak için:
- Kaynak adı
- URL
- Lisans
- SHA256
- Kaynak fiziksel ölçüsü veya tahmini
- Kullanım amacı
- İşleme yöntemi

sources.json ve CREDITS.md tutarlı olacak.

Kaynaklar CC0 olmalı.
Lisansı belirsiz kaynakları kullanma.

Orijinal yüksek çözünürlüklü aday dosyaları
repo dışındaki önbellekte tutulacak.

Mevcut araçları mümkün olduğunca yeniden kullan.
Aynı işi yapan ikinci bir varlık işleme sistemi
oluşturma.

==================================================
D. ADAY TÜRLERİ
==================================================

Aşağıdaki grupları değerlendir.

G1 — Kısa yabani ot
8-20 cm.
Açık alan ve patika kenarı.
4-6 aday.

G2 — Orta boy orman otu
15-35 cm.
Orman açıklıkları ve çimen zemini.
4-6 aday.

G3 — Kuru ve yarı kuru ot
15-45 cm.
Patika kenarları ve kuru bölgeler.
4-6 aday.

G4 — Küçük yabani bitkiler
10-35 cm.
Geniş yapraklı küçük doğal bitkiler.
4-6 aday.

G5 — Küçük eğrelti
15-40 cm.
Kaya dipleri, orman gölgeleri ve nemli bölgeler.
3-5 aday.

G6 — Orman döküntüleri
Çürümüş yapraklar, küçük dallar ve kök parçaları.
CC0 fotogrametri.
Her alt tür için uygun adaylar.

G7 — Küçük taş ve çakıl
CC0 fotogrametri.
Toprak içine kısmen gömülebilen doğal taşlar.
3-5 aday.

Aday sayıları hedef niteliğindedir.
Sayıyı tamamlamak amacıyla kalitesiz veya
birbirinin neredeyse aynısı adayları ekleme.

Kaynak yetersizse bunu açıkça belirt.

Her adayın fiziksel boyutunu doğrula.
Golemi ve mümkünse insan ölçeğini referans kullan.

==================================================
E. ATLAS VE TEKNİK ALTYAPI
==================================================

Başlangıç hedefi:
2048x2048, 4x4 kart atlası.

Önce hücre bütçesi çıkar.
16 hücreye hangi tür ve varyantların sığacağını
tablo halinde yaz.

Bütün adayların aynı anda üretim atlasına girmesi
gerekmiyor.

Adayları ayrı deneme atlaslarıyla karşılaştırabilirsin.
Final atlası yalnız seçilenlerden oluşturulacak.

Mevcut ground_clutter.gd içindeki _cell_uv()
fonksiyonunun 4x2 varsayımını düzelt.

Atlas satır ve sütun bilgileri metadata'dan gelsin.

Kontroller:
- Hücreler arası renk sızıntısı.
- Mipmap seviyelerinde alfa kaybı.
- Beyaz veya siyah kart kenarları.
- Uzakta titreşim.
- Yanlış UV.
- Kesilmiş bitkiler.
- Gereksiz boş şeffaf alan.
- Mobil texture compression sonrasındaki kalite.

Hücre kenarlarında yeterli padding ve renk taşırma
uygula. Mipmap seviyelerini görsel olarak doğrula.

Fotogrametri taşları ve diğer gerçek geometrileri
gereksiz yere bitki atlasına sokma.

Mevcut chunk birleştirme yaklaşımını koru.
Aynı koşullarda draw call sayısı artmasın.

Düşük kalite için önceden olmayan çizim çağrılarının
maliyetini ayrıca ölç.

==================================================
F. VERİ ODAKLI BİTKİ DAĞILIMI
==================================================

godot/data/art/cover.json oluştur.

Yerleşim parametrelerini koddan veriye taşı.

En az şu bilgiler ayarlanabilir olsun:

- Bitki türü
- Varyantlar ve ağırlıkları
- Minimum/maksimum boy
- Genişlik
- Yoğunluk
- Küme yarıçapı
- Küme başına tutam sayısı
- Küme aralığı
- Yön ve eğim varyasyonu
- Zemin türü ağırlıkları
- Nem tercihleri
- Arazi eğimi
- Patikaya uzaklık
- Yerleşim alanı etkisi
- Kaya ve ağaç yakınlığı
- Renk değişimi
- Rüzgâr etkisi
- Kalite kademesi çarpanları

Yapılandırma hatalarını başlangıçta doğrula.
Eksik veya geçersiz değerleri sessizce kabul etme.

Kullanılan arazi ve yakınlık verilerinin gerçekten
mevcut olup olmadığını kontrol et.

Kaya ve ağaç yakınlığı için her ot üzerinde bütün
dünya nesnelerini tarama.

Gerekirse mevcut uzamsal indeks veya önceden
hesaplanmış yerel verileri kullan.

Chunk worker thread güvenliğini koru.
Worker içinde SceneTree sorgusu yapma.

==================================================
G. DOĞAL DAĞILIM
==================================================

K3.png'deki dağılım karakterini hedefle.

Üç ölçekte çeşitlilik değerlendir:

1. Geniş ölçek:
Yaklaşık 8-30 m yoğunluk farklılıkları.
Bazı alanlar boş, bazı alanlar yoğun.

2. Orta ölçek:
Yaklaşık 0,5-3 m düzensiz kümeler.

3. Küçük ölçek:
Tutamların boy, yön, eğim ve renk farklılıkları.

Bu değerleri başlangıç kabul et ve görsel
sonuçlara göre ayarla.

Z1 — Orman toprağı:
Yaprak, dal, küçük yabani bitki, yer yer ot.

Z2 — Taş patika:
Merkez büyük ölçüde temiz.
Kenarlarda ve uygun taş aralarında seyrek ot.

Z3 — Seyrek çimen:
Farklı boylarda doğal kümeler.
Aralarda çıplak toprak görünecek.

Z4 — Çakıl:
Seyrek dayanıklı otlar.
Kıyı boyunca doğal boşluklar.

Z5 — Çamur:
Yoğun çamurda ve su birikintilerinde çok az bitki.
Kenarlarda nem seven türler.

Z6 — Yosun:
Küçük eğrelti ve gölge seven yabani bitkiler.

Kayaların dipleri ve ağaç çevrelerinde uygun
türlerin yoğunluğu artırılabilir.

Patika merkezini, binaları, köprüleri, su yüzeyini
ve geçiş noktalarını bitkilerle kapatma.

Yüksek eğimli yüzeylerden çıkan, havada duran
veya tamamen toprağa gömülen bitki olmasın.

Farklı chunk sınırlarında:
- Izgara izi oluşmasın.
- Ani yoğunluk değişimi olmasın.
- Aynı küme iki kez üretilmesin.
- Chunk yeniden yüklenince yerleşim değişmesin.

Sabit dünya tohumu ve deterministik yerleşim kullan.

==================================================
H. RÜZGÂR VE HAREKET
==================================================

Mevcut shader'da zaten rüzgâr ve kök sabitleme
bulunuyor. Sistemi baştan yazmadan geliştir.

- Ot kökleri sabit kalacak.
- Uçlar hafif hareket edecek.
- Kısa otlar daha az hareket edecek.
- Uzun ve kuru otlar daha fazla hareket edebilir.
- Eğreltiler otlardan farklı davranacak.
- Taş, düşmüş dal ve yaprak kümeleri sallanmayacak.
- Bütün bitkiler aynı anda aynı şekilde hareket
  etmeyecek.
- Rüzgâr dünya koordinatına bağlı tutarlı olacak.

Aşırı dalgalanma ve deniz yüzeyi görünümü olmasın.

Düşük kademede rüzgâr kapatılabilir.

Mümkünse 8-12 saniyelik kısa bir hareketli
karşılaştırma kaydı hazırla.

Rüzgâr maliyetini açık/kapalı olarak ölç.

==================================================
I. AYDINLATMA VE MALZEME
==================================================

Mevcut clutter_card.gdshader'ı incele.

Kartların zeminden kopuk veya düz görünmesini
azaltmak için:

- Yumuşak normal yönleri.
- Köklerde hafif koyulaşma.
- Uçlarda doğal renk farklılığı.
- Fener ışığında kontrollü ışık tepkisi.
- Orta/Yüksek için maliyeti ölçülen hafif
  arkadan aydınlatma denemesi.

Karanlıkta bitkiler kendi kendine parlamasın.
Köklerde yapay siyah halka oluşmasın.
Islak plastik görünümü olmasın.

Mevcut alfa scissor yaklaşımını mümkün olduğunca
koru. Gereksiz alpha blending kullanma.

Gölgelerin mobil maliyetini gözet.
Her ot için dinamik gölge açma.

==================================================
J. KALİTE KADEMELERİ
==================================================

DÜŞÜK:

L0: Mevcut örtüsüz sürüm.
L1: Yaklaşık 4 m çevrede çok seyrek ot.
L2: Yaklaşık 6 m çevrede seyrek ot.

Gerçek Realme 8 üzerinde karşılaştır.

- Bitkilerin oyuncuyla birlikte kaydığı izlenimi
  oluşmamalı.
- Dünya konumları sabit olmalı.
- Yumuşak mesafe geçişi kullanılmalı.
- Ani belirme ve kaybolma olmamalı.
- Düşük için ek GPU maliyeti hedefi en fazla 1 ms.
- Başarısız olursa L0 korunacak.

Düşük'te geçici olarak yalnız shader ile gizlenen
uzak kartların vertex ve CPU maliyetini de ölç.
Gerekirse geometri üretimini yakın chunk'larla sınırla.

ORTA:

Mevcut üretim yoğunluğu başlangıç noktası.
K3 hedefi doğrultusunda doğal dağılım.
PC Orta ek GPU maliyeti en fazla 0,3 ms.
Aynı sahne ve kamera koşullarında karşılaştır.

YÜKSEK:

Daha fazla uygun varyant ve yoğunluk.
Görsel kazanımı az olan gereksiz yoğunluktan kaçın.

Performans sınırları karşılanamazsa görüntü
kalitesini ve maliyeti birlikte raporla.

==================================================
K. N-4 DOĞAL TEST SAHNESİ
==================================================

Mevcut N-4 karşılaştırma sahnesini koru.

Aynı yerleşim, kamera, saat, ışık ve arazi
kullanılacak.

Dört dağılım hazırla:

V0 — Bitki örtüsü kapalı.
V1 — Seyrek doğal dağılım.
V2 — Dengeli doğal dağılım.
V3 — Yoğun ve vahşi dağılım.

Aynı tür seçimleri ve mümkün olduğunca aynı
yerleşim tohumu kullanılsın.

Önce adayları değerlendir.
En iyi geçici kombinasyonla V0-V3 karşılaştır.

Kareler:
- 12:00 gündüz.
- Alacakaranlık.
- Gece fener ışığında.
- Kamera A.
- Kamera B.
- Yakın plan.

Bütün kombinasyonları gereksiz yere çoğaltma.

V0-V3 için kamera A ve B alacakaranlık zorunlu.
En iyi iki dağılım için gündüz, gece ve yakın plan.
Düşük için L0-L1-L2 gerçek cihaz karşılaştırması.

Bu aşamada kamera konumlarını, sis yoğunluğunu,
ton eşlemeyi veya ışığı değiştirerek bitki
örtüsünü olduğundan iyi gösterme.

==================================================
L. PERFORMANS VE KARARLILIK
==================================================

Aynı cihaz, çözünürlük ve sahne koşullarında:

- FPS
- GPU ms
- CPU frame time
- En kötü %1 kare performansı
- Draw call
- Üçgen sayısı
- Kart ve tutam sayısı
- Atlas bellek tüketimi
- Chunk oluşturma süresi

Ölçümü mümkün olan metriklerde yap.
Ölçülemeyen metrikleri belirt.

İlk shader derlemesi ve ısınma süresini ölçümden
ayır.

Her önemli karşılaştırmayı en az üç kez çalıştır.
Ortanca sonuçları raporla.

Düşük kalite testinde yalnız boş sahne FPS'ine
bakarak karar verme.

N-4 ölçümü 32.3a'nın ön değerlendirmesidir.
Gerçek harita doğrulaması 32.3b'de zorunludur.

==================================================
M. ÖZ DENETİM
==================================================

Her sonuç karesini görsel olarak incele.

Özellikle kontrol et:

- Tekrarlanan bitki desenleri.
- Tarla gibi düzenli sıralar.
- Keskin küme sınırları.
- Havada duran bitkiler.
- Kartların yandan görünmesi.
- Parlak yeşil veya soluk gri bitkiler.
- Siyah ve beyaz kenarlar.
- Gece parlayan otlar.
- Golemi veya düşmanları örten bitkiler.
- Patikanın kaybolması.
- Uzak mesafede titreşim.
- Ani LOD geçişleri.
- Chunk sınırlarında boşluklar.

Sorun varsa yapılan düzeltmeyi ve kalan kusuru yaz.

Görsel olarak iyileşmeyen bir sonuç için yalnız
sayısal ölçümlere dayanarak başarılı deme.

==================================================
N. ADAY SAYFASI
==================================================

docs/art/stage-32/cover/README.md hazırla.

İçerik:

1. Kaynak ve lisans tablosu.
2. G1-G7 adayları.
3. Adayların oyun mesafesi ve yakın plan görüntüleri.
4. Her grup için ilk iki öneri ve gerekçe.
5. V0-V3 dağılım karşılaştırması.
6. Kamera A/B karşılaştırması.
7. Düşük L0-L1-L2 karşılaştırması.
8. Performans tablosu.
9. Bilinen sorunlar.
10. K3 referansıyla kalan farklar.
11. Kullanıcı seçim şablonu.

Seçim şablonu:

G1:
G2:
G3:
G4:
G5:
G6:
G7:
Dağılım: V1 / V2 / V3
Düşük: L0 / L1 / L2
Notlar:

==================================================
O. DOĞRULAMA VE DURMA KOŞULU
==================================================

- godot-check.
- Golden testleri.
- Debug APK.
- Realme 8 doğal alan ölçümü.
- Mevcut üretim görünümünün değişmediğini doğrula.
- Debug varlıklarının release APK'ya girmediğini kontrol et.
- Commit ve push.
- CI kontrolü.
- STATE ve PROGRESS güncellemesi.

Üretim sisteminde ortak kod değişikliği yapıldıysa
mevcut doğrulama politikasına uygun ek testleri çalıştır.

Rapor en fazla 25 satır:

- Aday önerileri.
- V1/V2/V3 tercihi.
- L0/L1/L2 önerisi.
- Performans farkları.
- Görsel sorunlar.
- Aday sayfası.
- Son SHA ve CI.

32.3b'ye geçmeden DUR.

Kullanıcı seçimlerini bekle.
Üretim haritasına henüz yeni bitki örtüsü uygulama.
