AŞAMA 32.3a SEÇİMLERİ VE 32.3b-1
BİTKİ ÖRTÜSÜ GÖRÜNÜRLÜĞÜ VE VERİMLİLİK

32.3a teknik altyapısını ve aday araştırmasını
onaylıyorum. Mevcut görsel sonuç henüz nihai
olarak kabul edilmedi.

Önce CLAUDE.md, STATE, stage-32-rules.md,
stage-32.3a.md ve cover/README.md dosyalarını oku.

Bu mesajı docs/stages/stage-32.3b-1.md dosyasına
aynen kaydet ve commit et.

STATE'e çalışan aşamayı yaz.

== A. SEÇİMLER ==

G1: A + E (E renk düzeltmesiyle)
G2: A + E
G3: E + B
G4: A + B
G5: A + C
G6: B + D
G7: A + C

Dağılım: V2 revize.
Düşük: Geçici L0, düzeltilmiş L1 yeniden ölçülecek.

Seçilenleri kaynak ve aday kayıtlarına işle.

İkincil varyantlar çeşitlilik içindir.
Atlas bütçesi ve gerçek görünürlük açısından
uygun olmayan varyantı gerekçesiyle belirt.

Bu bölümde üretim haritasına henüz uygulama.

== B. BİTKİ KARIŞIMI ==

Mevcut dağılımdaki %73 kısa ot görünürlüğü
sınırlıyor.

Başlangıç hedefi:

G1 kısa ot: %35
G2 orta boy orman otu: %30
G3 kuru ot: %20
G4 yabani bitki: %10
G5 küçük eğrelti: %5

Bu oranlar genel hedeflerdir.
Her zeminde aynı dağılım kullanılmayacak.

Z1: Orman otu, küçük bitki, yaprak, dal.
Z2: Patika merkezi temiz, kenarlarda kuru ot.
Z3: Kısa ve orta boy ot karışımı.
Z4: Seyrek kuru ot.
Z5: Çamur merkezinde az veya sıfır örtü.
Z6: Eğrelti ve nem seven bitkiler.

G6 ve G7 bu oranlardan bağımsız değerlendirilsin.

Toplam kart sayısını artırmadan önce mevcut
kartların görünürlüğünü iyileştir.

== C. RENK VE GÖRÜNÜRLÜK ==

Mevcut soluk ve benekli görünümü gider.

- Kökler zemine uyumlu ve hafif koyu.
- Uçlarda kontrollü renk farklılığı.
- Tek renk kart görünümü olmasın.
- Kuru otlarda doğal kahverengi/saman tonu.
- Yeşiller mat zeytin ve orman yeşili.
- Gece aşırı kararma olmasın.
- Parlak yeşil ve beyaz benekler olmasın.
- Otlar zeminden ayırt edilebilsin.
- Fiziksel boyutları yapay biçimde büyütme.

Mevcut G1-A'nın zemin içinde kaybolmasını
özellikle değerlendir.

Gece ve fener altında normal yönleri, ortam ışığı
ve geçirgenlik etkisini karşılaştır.

K3.png ve kamp.png ana referanslardır.

== D. MESAFE VE MIPMAP ==

Orta kalite:

A: 9-15 m mevcut.
B: 12-20 m önerilen.

Yüksek:

C: 15-24 m deneysel.

Mesafeleri aynı sahnede görsel ve performans
açısından karşılaştır.

İnce yaprak ve saplarda mipmap alfa kapsamını
koru. Uzaktan tamamen kaybolan kartların
nedenini belirle.

Kamerada titreşim, beyaz kenar, keskin pop-in
ve yapay kaybolma halkası kabul edilmez.

== E. DAHA AZ GEOMETRİYLE DAHA İYİ SONUÇ ==

Mevcut V2 referans olarak saklansın.

Üç kombinasyon oluştur:

R0: Mevcut V2.
R1: Revize bitki karışımı, renk ve solma,
    mevcut kart bütçesi içinde.
R2: R1'e benzer görünüm, mümkünse %25-35
    daha az kart.

Görsel kaliteyi düşürerek optimizasyon yapma.

Kart, üçgen, draw call, GPU ms, CPU ms,
overdraw, bellek ve chunk üretimini karşılaştır.

Görsel olarak fark edilmeyen kartların maliyetini
azaltmaya öncelik ver.

== F. DÜŞÜK KADEME ==

L0: Örtüsüz referans.
L1-R: Revize edilmiş çok seyrek yakın örtü.

L1-R'de görünmeyen kısa otlar yerine uzaktan
okunabilen orta boy doğal kümeleri değerlendir.

Özellikle patika kenarı, kaya çevresi ve
orman sınırında kullan.

Gerçek Realme 8 cihazında karşılaştır.

L0 ve L1-R için:
- Aynı sahne.
- Aynı kamera.
- Aynı saat.
- Aynı çevre nesneleri.
- Aynı zemin.
- Aynı rota.
- Aynı çözünürlük.
- Aynı ısınma prosedürü.

Örtü dışında değişken olmasın.

L1-R için hedef ek GPU maliyeti en fazla 1 ms.

Görsel kazanım yoksa L0 kalsın.
Sadece FPS yüksek diye görünmeyen örtüyü açma.

== G. ETC2 VE BELLEK ==

Dışa aktarılmış oyunda runtime ETC2 sıkıştırması
yapmaya çalışma.

Godot import aşamasında sıkıştırılmış aday atlasını
yalnız debug testinde doğrulanabilir şekilde kullan.

Üretim atlası henüz değiştirilmesin.

Cihazda gerçekten yüklenen texture formatını,
mipmap durumunu ve bellek tüketimini ölç.

Gerçek ölçüm, hesaplanan teorik değer ve
toplam video belleğini ayrı raporla.

Cihazda doğrulanamayan bilgiyi açıkça belirt.

== H. ANLIK TAKILMALAR ==

32.3a Realme 8 yürüyüş testlerinde görülen
115-145 ms takılmalar araştırılacak.

Şunları ayrı ölç:

- İlk shader veya pipeline derlemesi.
- Chunk üretimi ve ana iş parçacığına aktarımı.
- Yeni texture yükleme.
- Bellek tahsisi.
- İlk kullanım ısınması.
- Test aracının ekran görüntüsü alma maliyeti.
- Simülasyon veya başka sistemlerden kaynaklanan
  gecikmeler.

L0'da da oluştuğu için otomatik olarak ot
sistemine bağlama.

Soğuk başlangıç ve ısınmış rota ayrı ölçülsün.

Test sırasında oluşan takılmanın hangi karede
ve hangi işlemle aynı anda gerçekleştiğini bul.

Kök neden kanıtlanamıyorsa kesin hüküm verme.

Sorun başka sisteme aitse ilgili aşamaya
kanıtlarıyla birlikte kaydet.

== I. GÖRSEL KARŞILAŞTIRMA ==

N-4 sahnesinde R0, R1, R2:

- Kamera A gündüz.
- Kamera A alacakaranlık.
- Kamera B alacakaranlık.
- Gece fener ışığı.
- Yakın plan.
- Hareketli test.

Aynı ışık, kamera, seed ve arazi koşulları.

Görünürlüğü yapay olarak iyileştirmek amacıyla
kamera, ışık ve atmosfer ayarlarını değiştirme.

Ayrıca K3.png referansına göre kalan çevre
farklarını belirt.

Özellikle:

- Bitkilerin doğal küme görünümü.
- Zemine oturma.
- Görsel çeşitlilik.
- Uzaktan okunabilirlik.
- Yoğunluk dengesi.
- Hareket sırasında kararlılık.

== J. DOĞRULAMA ==

Her önemli performans karşılaştırması için
en az üç tekrar ve ortanca sonuç.

Ölçümleri mümkünse dönüşümlü sırada yap.
Cihazın ısınma etkisini kontrol et.

godot-check, golden testleri, debug APK,
Realme 8 ölçümleri ve mevcut doğrulama politikası.

Üretim haritası değişmeyecek.
Mevcut mekanikler değişmeyecek.

docs/art/stage-32/cover-revision/README.md
sayfasını oluştur.

R0/R1/R2 karşılaştırmaları, L0/L1-R sonuçları,
takılma analizi, bellek ve performans tabloları,
görseller ve öneriler burada bulunsun.

STATE ve PROGRESS güncellensin.
Commit + push.

Rapor en fazla 25 satır.

Kullanıcının görsel onayını bekle.
32.3b-2 gerçek harita uygulamasına GEÇME.
