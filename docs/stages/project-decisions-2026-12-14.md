# Proje geneli kalıcı kararlar ve yol haritası notları (kullanıcı, 2026-12-14, 32.3a sırasında; aynen)

Durum: kayıt. 32.3a kapsamı genişlemedi. Ele alınacağı aşamalar: 1 → 32.4 (kabul kriterine oyun içi kalite değişim testi);
2 → ortak görsel üretim rehberi planı 32.3a sonunda önerilir (ART_DIRECTION.md + ASSET_AUDIT.md üzerine, belge çoğaltmadan);
3 → nesne/model denetimi, ilgili yenileme aşamasında (şimdilik silme yok); 4 → 32.5 öncesi bağımsız büyük dünya mimarisi incelemesi
(uygulama yok); 5 → yol haritası tutarlılık önerisi (yeniden numaralandırma/silme yalnız onayla); 6 → kesin kararlar / fikirler ayrımı GDD+ROADMAP.

---

PROJE GENELİ KALICI KARARLAR VE YOL HARİTASI NOTLARI

Mevcut 32.3a çalışmasına devam et.
Bu mesaj mevcut aşamayı iptal etmiyor.

Aşağıdaki konuları kalıcı proje belgelerine kaydet.
32.3a'nın uygulama kapsamını genişletme.

1. KRİTİK HATA — 32.4

Realme 8 üzerinde kullanıcı tarafından doğrulanan hata:

Ana menüden Yüksek kaliteyle oyuna girdim.
Yaklaşık 10 FPS aldım.
Oyun içi ayarlardan Düşük kaliteye geçtim.
Görüntü ve FPS değişmedi.
Uygulamayı kapatıp ana menüden Düşük seçerek
tekrar girdiğimde düzgün çalıştı.

32.4'te bu hatanın kök nedenini cihazda yeniden
üreterek araştır ve düzelt.

win_settings.gd, Settings.apply, Save.write,
RELOAD_SLOT, GameUi.restart ve main.gd kalite
başlatma akışlarını incele.

Kaydedilen kalite ile gerçekten uygulanan kalite
ayrı ayrı doğrulansın.

Başarısız işlemler sessizce geçilmesin.
Kayıt ve oyuncu ilerlemesi korunmalı.

32.4 kabul kriterlerine oyun içi kalite değişim
testlerini ekle.

2. ORTAK GÖRSEL KALİTE STANDARDI

Mevcut eski modeller yeni dokular için kalite
referansı değildir.

Yeni zemin ve bitki malzemeleri eski ağaçlara,
eski ahşap modellere veya eski çevre nesnelerine
uydurulmak amacıyla kalitesizleştirilmeyecek.

Eski varlıklar gelecekte ortak görsel standarda
uygun şekilde yenilenecek.

Ana referanslar kamp.png ve K3.png.

Tüm oyun için ortak bir görsel üretim rehberi
hazırlanması gerekiyor.

Mevcut ART_DIRECTION.md ve ASSET_AUDIT.md
incelenecek ve gereksiz belge çoğaltmadan:

- Fiziksel dünya ölçeği
- Texel density
- Malzeme aileleri
- PBR standartları
- Shader standartları
- Model karmaşıklığı
- LOD
- Eskime, aşınma, kir, nem ve yosun
- Mobil performans bütçeleri
- Animasyon kalitesi
- Asset kabul kriterleri

tanımlanacak.

32.3a sonunda bunun için ayrı bir plan öner.

3. GEREKSİZ NESNE VE MODEL DENETİMİ

Örnek: data/props.json kamp şablonunda iki
banner_legion bulunuyor.

Her kampta iki bayrak istemiyorum.

İleride bütün çevre nesneleri denetlenecek.
Her nesnenin işlevsel veya görsel amacı olacak.

Kamp türüne göre farklı şablonlar:
küçük kamp, devriye, askerî kamp, komutan kampı,
terk edilmiş kamp vb.

Gereksiz nesneler, eski modeller, kopyalar,
kullanılmayan varlıklar ve gereksiz collider'lar
raporlanacak.

Şimdilik nesne silme.
İlgili yenileme aşamasına kayıt aç.

4. BÜYÜK DÜNYA HEDEFİ

Oyunun gelecekteki kapsamı mevcut prototipten
çok daha büyük olacak.

Dünya:
Krallıklar → Bölgeler → Başkentler / Şehirler /
Kasabalar / Köyler / Kaleler / Kamplar / Zindanlar.

Farklı ırklar ve kültürler değerlendirilecek.

Daha fazla düşman, NPC, görev, yerleşim,
ekonomi, ittifak ve dünya olayı olacak.

Teknik sistemlerin yalnız mevcut küçük haritaya
göre tasarlanmasını istemiyorum.

32.5 öncesinde bağımsız bir büyük dünya mimarisi
incelemesi planla.

İncelenecekler:

- Chunk streaming
- Bölgesel veri yükleme
- Kalıcı dünya kimlikleri
- Save versioning ve migration
- Deterministik dünya üretimi
- Uzak simülasyon
- NPC ve düşman aktivasyonu
- Büyük koordinat hassasiyeti
- Pathfinding
- Bellek ve kaynak boşaltma
- Şehir yoğunluğu
- Çoklu biyom desteği
- Bölgesel içerik üretimi

Bu aşamada büyük dünyayı uygulama.
Mevcut mimarinin hangi noktalarının ileride
yeniden yazılması gerekeceğini belirle.

5. YOL HARİTASI TUTARSIZLIKLARI

ROADMAP.md, GDD.md, STATE.md, ART_DIRECTION.md,
ASSET_AUDIT.md ve son aşama belgelerini karşılaştır.

ROADMAP'te Aşama 32 karakterler olarak görünüyor,
gerçekte Aşama 32 zemin ve bitki örtüsü çalışması.

Ağaçlar, kayalar, karakterler ve diğer modellerin
yenileme aşamalarında farklı belgelerde farklı
numaralar bulunuyor.

GDD'de eski TypeScript ve tablet geliştirme
bilgileri de bulunuyor.

Tamamlanan aşamaların tarihsel kayıtlarını koru.
Güncel ve eski bilgileri birbirinden ayır.
Kapsam kaybı olmadan tutarlı yeni bir yol haritası
önerisi hazırla.

Mevcut gelecek aşamalarını kullanıcı onayı olmadan
yeniden numaralandırma veya silme.

6. OYUN TASARIMI VE UZUN VADELİ HEDEF

Ana oyun hedefi:
20-30 saatlik ana oyun ve oyun sonu içeriği.

Bone Lord, işgal altındaki krallıklar, kurtarma
seferi, ittifaklar, yerleşim gelişimi, golem
ilerlemesi ve bölgesel içerik korunacak.

46+ kısmındaki büyük hedefler ileride ayrı
sistemlere ve aşamalara bölünecek.

Kullanıcı tarafından kesinleştirilmiş kararlar
ile gelecekte değerlendirilecek fikirleri ayır.

Grafik çalışmalarına paralel olarak oyun tasarımı
ve büyük dünya gereksinimleri belgelerde yaşatılacak.

7. ÇALIŞMA SIRASI

Mevcut 32.3a çalışmasını tamamla.

32.3a sonuçlarını normal şekilde sun ve DUR.

Ayrıca yukarıdaki maddelerin hangi dosyalara
kaydedildiğini ve hangi aşamalarda ele alınmasını
önerdiğini ayrı kısa bir tabloda bildir.

32.3b'ye kullanıcı onayı olmadan geçme.
