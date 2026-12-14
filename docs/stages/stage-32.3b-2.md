AŞAMA 32.3b-1 KARARLARI VE 32.3b-2
BİTKİ ÖRTÜSÜNÜN GERÇEK HARİTAYA UYGULANMASI

32.3b-1 sonuçlarını onaylıyorum.

Önce CLAUDE.md, STATE, stage-32-rules.md,
stage-32.3a.md, stage-32.3b-1.md ve
cover-revision/README.md dosyalarını incele.

Bu mesajı docs/stages/stage-32.3b-2.md
dosyasına aynen kaydet ve commit et.

STATE'e çalışan aşamayı yaz.

==================================================
A. KESİN KARARLAR
==================================================

ORTA:
R1, tutam başına solma, 12-20 m.

YÜKSEK:
R1, tutam başına solma, 15-24 m.

R2:
Silme. Daha düşük performanslı Orta cihazlar
ve gelecekteki otomatik kalite sistemi için
optimize edilmiş alternatif olarak sakla.

DÜŞÜK:
L0 mevcut temel olarak korunacak.
Geometri kullanmayan pişirilmiş bitki örtüsü
alternatifi hazırlanacak ve ölçülecek.

G2-E:
Çıkar. Kalın düz şerit görünümünü kabul etmiyorum.
G2-A ve G2-AW kullan.

G4-B:
Çıkar. Görsel katkısı hücre maliyetini karşılamıyor.

G1-E:
Yalnız renk düzeltmesiyle kullan.

Seçimleri kalıcı kayıtlara işle.

==================================================
B. ÜRETİM ATLASI
==================================================

Seçilen kaynaklardan nihai üretim atlasını oluştur.

- Fiziksel ölçüler korunacak.
- R1 renk ve mip alfa düzeltmeleri korunacak.
- Tutam başına solma kullanılacak.
- normal_bend 0.35 başlangıç değeri.
- Mipmap alfa kapsamı doğrulanacak.
- Atlas hücreleri arasında renk sızıntısı olmayacak.
- Boş şeffaf alanlar sınırlandırılacak.
- Normal haritaları uygun biçimde sıkıştırılacak.
- Android'de ETC2 içe aktarma doğrulanacak.

Eski üretim atlasının ve artık kullanılmayan
kaynakların referanslarını kontrol et.

Kullanılmayan dosyaları raporla.
Başka sistemlerin kullandığı dosyaları silme.

==================================================
C. GERÇEK HARİTAYA UYGULAMA
==================================================

32.3b-1'de doğrulanan sistemi üretim haritasına
entegre et.

Önce bir pilot bölgede doğrula.
Ardından başarılıysa diğer uygun bölgelere uygula.

Mevcut zemin katmanlarına veri üzerinden eşle.

32.5'te Z1-Z6 katmanlarına geçildiğinde yalnız
eşleme ve ayar değişikliği yeterli olmalı.

Yeni zemin dokularını bu aşamada haritaya uygulama.

Bölgesel dağılım:

- Ormanlarda yaprak, dal ve orman otu.
- Çimenlikte doğal ot kümeleri.
- Patika merkezinde büyük ölçüde boşluk.
- Patika kenarlarında kuru otlar.
- Kaya diplerinde yoğunlaşma.
- Ağaç çevrelerinde küçük bitkiler.
- Nemli ve uygun bölgelerde eğreltiler.
- Çakıllı alanlarda seyrek dayanıklı bitkiler.
- Köy içinde insan faaliyetlerine uygun seyreklik.
- Harabelerde daha yoğun yabani bitkiler.
- Kamp ateşinin ve çadırların altında ot olmamalı.

Yapıların, köprülerin, geçitlerin, suyun ve
etkileşim alanlarının içine taşma olmasın.

Golemi, düşmanları ve ganimet etkileşimlerini
gizleyen bitki örtüsü olmasın.

==================================================
D. DÜŞÜK KADEME İÇİN UCUZ ALTERNATİF
==================================================

Düşük kalitede L0'a alternatif olarak LB
(baked cover) hazırla.

Amaç:
3D kart ve ek gerçek zamanlı shader maliyeti
olmadan doğal bitki dağılımı hissi sağlamak.

Mevcut pişirilmiş renk haritasına:

- Düzensiz çimen kümeleri.
- Kuru ot renk varyasyonları.
- Orman döküntüsü renkleri.
- Yosun dağılımı.
- Kaya ve ağaç diplerinde doğal koyulaşma.
- Patika kenarlarında yumuşak bitki geçişleri.

eklenmesini dene.

Karartılmış büyük lekeler, kamuflaj deseni,
tekrarlanan bitki damgaları ve yapay renk
benekleri istemiyorum.

Mevcut iki doku örneklemeli Düşük arazi yolunu
koru.

Ek gerçek zamanlı doku örneklemesi ve ek geometri
getirme.

L0 ve LB karşılaştırması:
- Aynı kamera.
- Aynı saat.
- Aynı çevre nesneleri.
- Aynı çözünürlük.
- Gerçek Realme 8.
- Üç dönüşümlü tekrar.
- GPU, FPS, bellek ve görsel karşılaştırma.

Performans ölçülmeden maliyet sıfır deme.

LB'yi 32.5'te yeni zeminlerle tekrar pişirilebilir
bir yöntem olarak tasarla.

Görsel kazanım yeterli değilse L0'ı koru.
LB sonucunu kullanıcı değerlendirmesine sun.

==================================================
E. BÜYÜK DÜNYA UYUMLULUĞU
==================================================

Gelecekte harita, şehirler, başkentler ve krallıklar
ölçeğine büyüyecek.

Bitki örtüsü sistemi:

- Tüm dünya için baştan geometri üretmemeli.
- Chunk bazlı çalışmalı.
- Uzak bölgelerin belleğini boşaltabilmeli.
- Sabit dünya tohumu ile tekrar üretilebilmeli.
- Chunk sınırında yoğunluk hatası oluşturmamalı.
- Oyuncu geri döndüğünde aynı yerleşimi üretmeli.
- Yeni biyomların veri üzerinden eklenebilmesini
  sağlamalı.
- Harita büyüdükçe bütün bitkileri taramamalı.

Mevcut yapıda bunlara engel olan durumları
raporla. Şimdilik büyük dünya sistemini yeniden
yazma.

==================================================
F. HAREKET VE KARARLILIK
==================================================

Üretim haritasında:

- Yürüme.
- Koşma.
- Dash.
- Hızlı yön değişimi.
- Chunk geçişleri.
- Köyden ormana geçiş.
- Ormandan açık alana geçiş.
- Başlangıç noktasına dönüş.

test edilecek.

Ekran görüntüsü alma ve performans ölçümlerini
birbirinden ayır.

Önceki aşamada viewport geri okumasından
kaynaklanan takılmalar ölçüm sonuçlarını
etkilememeli.

Kalan 50-60 ms kareler tekrar görülürse
işaretle ve nedenini incele.

Uzun rota sonrasında bellek artışı ve serbest
bırakılmayan chunk kontrolü yap.

==================================================
G. GÖRSEL KARŞILAŞTIRMA
==================================================

Üretim haritasında uygulama ÖNCESİ ve SONRASI
aynı kamera konumlarından kareler al.

Bölgeler:

1. Köprü
2. Kamp
3. Köy
4. Orman
5. Açık arazi
6. Dere kenarı
7. Harabe veya düşman bölgesi

Gündüz ve alacakaranlık zorunlu.
Kamp, köy ve köprü için gece ayrıca.

Oyun kamerası ana değerlendirme açısı olacak.

Seçilmiş bölgelerde yakın plan da göster.

N-4 karşılaştırma sahnesini koru.

K3.png ve kamp.png referanslarına göre kalan
farkları yaz.

Bitki örtüsünü daha iyi göstermek amacıyla
mevcut kamera, ton eşleme, sis ve ortam
aydınlatmasını değiştirme.

==================================================
H. PERFORMANS VE DOĞRULAMA
==================================================

Üretim haritasında önce/sonra:

- Realme 8 Düşük.
- Realme 8 Orta (teşhis amacıyla).
- PC Orta.
- PC Yüksek.

FPS, GPU ms, CPU ms, %1 düşük, draw call,
üçgen, atlas belleği ve chunk üretim süresini
uygun yöntemlerle ölç.

Aynı koşullarda en az 3 tekrar ve ortanca sonuç.

Realme 8 Düşük mevcut performansını koru.
PC Orta örtü maliyeti +0,3 ms bütçesini izle.

Nihai üretim atlasının cihazda gerçekten
sıkıştırılmış formatta kullanıldığını doğrula.

godot-check + golden testleri.
Debug APK.
Realme 8 kurulumu.
Device-smoke.
Gündüz ve gece walkthrough.
Mevcut doğrulama politikasına uygun CI ve push.

PC'de ortak tools/pc-godot başlatıcısı ve
640x400 sol üst pencere kuralı korunsun.

==================================================
I. 32.4 İÇİN KALICI NOTLAR
==================================================

Realme 8 Orta üretim haritasında yaklaşık
8,7 FPS.

32.4'te:

- Oyun içi kalite değişmeme hatası.
- Otomatik kalite seçimi.
- Arazi shader maliyeti.
- Gölge maliyeti.
- Çözünürlük ölçeklendirmesi.
- Görüş mesafesi.
- R2 alternatifinin uygunluğu.
- Orta kademenin daha geniş cihaz yelpazesinde
  çalışabilir hale getirilmesi.

ayrı ayrı değerlendirilecek.

Bunları bu aşamada çözmeye çalışma.
İlgili belgeye kaydet.

==================================================
J. RAPOR VE DUR
==================================================

docs/art/stage-32/cover-production/README.md

- Seçilen kaynaklar.
- Önce/sonra kareleri.
- L0 ve LB karşılaştırması.
- Performans tabloları.
- Hareket testleri.
- Bellek ve ETC2 doğrulaması.
- Bilinen sorunlar.
- Kalan görsel farklar.

STATE, PROGRESS ve ilgili belgeleri güncelle.

Commit + push.

Nihai rapor en fazla 25 satır.

32.4'e kendiliğinden geçme.
Kullanıcı değerlendirmesini bekle.
