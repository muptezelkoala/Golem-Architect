# Aşama 32.2.1 kararları (kullanıcı, 2026-12-14, aynen)

32.2.1 sonuçlarını ve gerçek Godot görüntülerini
inceledim.

Z6: E (Ground001)

32.2.1 malzeme seçimlerini onaylıyorum.
Bu onay mevcut genel grafik kalitesinin kabul
edildiği anlamına gelmiyor.

== 1. KALICI MALZEME SEÇİMLERİ ==

Z1-A: Orman toprağı
Z2-C: Taş patika
Z3-E: Seyrek çimen
Z4-A: Toprağa gömülü çakıl
Z5-A: Nemli çamur
Z6-E: Yosunlu orman zemini

Z4-E: Dere yatağı ve su kenarı için ikincil malzeme.

Seçimleri sources.json, seçim tablosu ve ilgili
dokümantasyona işle.

== 2. Z6 KULLANIM KURALLARI ==

Yosun dağılımı doğal çevre koşullarına bağlı olsun.

- Ağaç kökleri ve gövde dipleri.
- Kaya dipleri ve çevresi.
- Nemli ve gölgeli orman zemini.
- Suya yakın bölgeler.
- Yer yer çürümüş yapraklarla karışık alanlar.

Geniş, tek renk yeşil yamalar oluşturma.
Patika merkezlerinde yoğun yosun kullanma.

Z6-E mevcut haliyle biraz gri ve soluk.
32.5'te diğer malzemelerle birlikte doğal zeytin
yeşili renk dengesi değerlendirilsin.

== 3. 32.5 İÇİN KRİTİK NOTLAR ==

Aşağıdakileri stage-32.5-notes.md dosyasına işle.

A. Düşük kalitede yolun kaybolması kritik hata.

Realme 8 gerçek cihaz görüntüsünde taş patika
neredeyse tamamen kayboluyor.

Önceden pişirilen renk haritasında:
- Malzemelerin doğal renk farklarını koru.
- Yolun çevresinden ayrışmasını sağla.
- Tüm malzemeleri aynı ortalama parlaklığa
  zorlamaktan kaçın.
- Yol sınırlarını doğal ve düzensiz tut.
- Macro variation uygula.
- Ek gerçek zamanlı doku örneklemesi getirmeden
  çözüm ara.

B. Orta kalitede görülen sorunlar:

- Uzun ve düz toprak/çimen sınırları.
- Birbirini tekrar eden toprak lekeleri.
- Çakıl tekrarları.
- Yosunun yeterince okunmaması.
- Islak yüzeylerin fener ışığına zayıf tepki vermesi.
- Kayaların zeminden kopuk görünmesi.

Her biri 32.5'te veya ilgili sonraki aşamada
görsel olarak doğrulanacak.

== 4. KAMERA KARARI ==

Kamera B görsel olarak daha umut verici.
Ancak üretim kamerası şimdilik değişmeyecek.

İleride kamera çalışmasında A ve B'ye ek olarak
C alternatifi değerlendirilecek:

Yükseklik: 7-9 m
Eğim: 22-26 derece
FOV: 38-45 derece
Uzaklık: 16-20 m

Bunlar başlangıç değerleridir.
Kamera geometrisine uygun tutarlı kombinasyonlar
seç ve savaş görüş alanıyla birlikte değerlendir.

== 5. DOĞAL TEST ALANINI KORU ==

N-4 doğal test alanı bundan sonraki grafik
aşamalarında ortak karşılaştırma sahnesi olsun.

Mevcut kamera konumları, ışık saatleri ve yerleşimi
tekrar üretilebilir biçimde sakla.

Her önemli grafik aşamasından sonra aynı alanın
önce/sonra görüntülerini karşılaştır.

Test alanı debug kapsamındaki bağımsız sahne
olarak kalacak.

== 6. REFERANSLAR ==

kamp.png ana atmosfer ve ışık referansı.
K3.png ana çevre ve zemin referansı.

Bu referanslarla aramızda hâlâ ciddi fark var.
Sayısal parlaklık benzerliği görsel kalite
hedefine ulaşıldığı anlamına gelmez.

== 7. SONRAKİ ADIM ==

32.2.1'i kapat.

32.3'e henüz kod yazarak başlama.
Önce mevcut 32.3 tanımını, ilgili kuralları,
mevcut ot sisteminin teknik durumunu,
kullanılan asset'leri ve performans bütçesini
özetle.

32.3 için önerdiğin ayrıntılı uygulama planını yaz.

Planı incelemem için DUR.
