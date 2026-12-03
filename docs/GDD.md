# Golem Architect – Oyun Tasarım Dokümanı

## Özet
Golem Architect, izometrik bakış açılı, açık dünyada geçen, RPG öğeleri içeren bir hack and slash oyunu. Singleplayer başlayacak, ileride multiplayer eklenecek. Hedef platform: Android (Google Play).

## Platform ve teknik
- Tüm geliştirme ve test Samsung Galaxy Tab S10 FE üzerinden yapılıyor. PC yok.
- Teknoloji: TypeScript + Vite + Three.js, Capacitor ile Android paketi.
- Android derlemesi GitHub Actions'ta: test için APK, yayın için imzalı AAB.
- Hızlı test için web sürümü GitHub Pages'te.
- Yatay ekran, tam ekran. Grafik kalite ayarı: Düşük / Orta / Yüksek. Hedef 60 FPS.
- Uygulama arka plana alınınca oyun durur.

## Görsel tarz ve atmosfer
- Açık, canlı, renkli ve iç açıcı bir dünya. Karanlık ve kasvetli tonlar yok.
- Stilize low-poly görünüm: yemyeşil çimenler, çiçekler, ağaçlar, dereler, güneşli gökyüzü.
- Canlı ortam: uçuşan kuşlar ve kelebekler, rüzgarda sallanan otlar ve ağaçlar, su parıltıları.
- Gün ışığı ağırlıklı, sıcak ve yumuşak ışıklandırma. Gece-gündüz döngüsü ileride eklenebilir.
- Ses: kuş cıvıltıları, rüzgar, su sesi gibi bölgeye göre değişen ortam sesleri. Sakin bir müzik. Savaş seslerinin ayrı ses ayarı olsun.
- Asset'ler: CC0 lisanslı, parlak renkli, stilize paketler (örneğin KayKit, Quaternius, Kenney doğa ve köy paketleri). Ses dosyaları da CC0 olsun. Kaynaklar CREDITS.md'de listelensin.
- Golem görünümü ve nadirlik efektleri (rünler, parlayan çatlaklar, altın damarlar) korunsun, yeni renk paletine uyarlansın.

## Kamera ve kontroller
- Kamera izometrik açıda ve karaktere kilitli.
- Dokunmatik: yere dokununca yürü, düşmana dokununca saldır, NPC'ye dokununca konuş. Ekranda skill butonları ve dodge butonu.
- Mouse: sağ tıkla yürü/saldır/konuş. Klavye: Q/W/E/R skiller, Space dodge.

## Açık dünya
- Dünya bölgelerden oluşur. Örnek: başlangıç çayırı, orman, göl kıyısı, tepeler, eski harabeler.
- Her bölgenin seviye aralığı, kendine özgü düşmanları ve atmosferi var.
- Dünya parça parça (chunk) yüklenir. Uzaktaki objeler basitleştirilir (LOD), görünmeyenler çizilmez.
- Dünya verisi (bölgeler, köyler, NPC konumları, düşman alanları) data dosyalarında tanımlanır.
- Ağaç, kaya, bina gibi objelerin çarpışması olur.
- Düşmanlar belirli alanlarda kamplar ve gruplar halinde bulunur. Öldürülünce belirli süre sonra yeniden doğarlar.
- Haritada keşfedilmeyen alanlar kapalı görünür. Mini harita ve büyük harita ekranı olur.

## Köyler ve NPC'ler
- Köyler güvenli bölgelerdir, düşman girmez.
- NPC türleri:
  - Görev veren NPC'ler (başlarında ünlem işareti).
  - Tüccar: uzuv alım-satımı.
  - Golem ustası: uzuv geliştirme ve parçalama.
- NPC'lerle diyalog sistemi: konuşma balonu, seçenekler. Diyaloglar data dosyasında tutulur.
- Köylerde ambiyans: dolaşan köylüler, tavuklar, duman tüten bacalar.

## Görev sistemi
- Görev türleri: X düşman öldür, eşya topla, bir yere git, bir NPC ile konuş, boss yen.
- Ana hikaye görevleri ve yan görevler.
- Görev ödülleri: tecrübe puanı, para, uzuv item'ları.
- Görev günlüğü ekranı ve ekranda aktif görev takibi. Haritada görev hedefi işaretlenir.
- Görevler data dosyasında tanımlanır.

## Seviye ve tecrübe sistemi
- Golem düşman öldürerek ve görev tamamlayarak tecrübe (XP) kazanır.
- XP barı dolunca golem seviye atlar, temel statları artar ve skill puanı kazanır.

## Skill sistemi
- Skill'ler skill puanı harcanarak açılır.
- Her skill kullanıldıkça kendi tecrübesini kazanır.
- Skill'in tecrübe barı dolunca skill seviye atlamaya hazır olur. Seviye atlatmak için skill puanı harcanır.
- Skill seviyesi arttıkça hasar, alan, bekleme süresi gibi değerleri gelişir.
- Skill ağacı ekranı olur. Skill'lerin bir kısmı uzuvlardan gelir (örneğin bir kol uzvu kendine özgü bir skill açar).
- Ekranda en fazla 4 aktif skill butonu olur, hangi skill'in takılacağı seçilebilir.

## Golem ve uzuv sistemi
- Golemin 6 slotu var: Kafa, Göğüs, Sol Kol, Sağ Kol, Sol Bacak, Sağ Bacak.
- Uzuvlar takılıp çıkarılabilir ve golemin görünümünü değiştirir.
- Her uzuv bir item'dır: isim, slot, nadirlik (Common / Rare / Epic / Legendary), seviye, statlar, rastgele ek özellikler (affix).
- Slot rolleri:
  - Kollar: saldırı ve hasar, skill.
  - Bacaklar: hız, dash.
  - Kafa: kritik, menzil, aura.
  - Göğüs: can, zırh.
- Uzuv kaynakları: düşman ve boss drop'ları, görev ödülleri, tüccarlar.
- Envanter ekranı: uzva dokununca detay kartı ve takılı uzuvla karşılaştırma. "Tak", "Sat", "Parçala" seçenekleri.

## Bosslar
- Dünyada belirli noktalarda bölge bossları bulunur. Ayrıca zindanların sonunda bosslar olur.
- Her boss'un uyarı göstergeli (telegraph) skilleri, dodge çözümleri ve faz sistemi vardır.
- Boss davranışları state machine ile, data-driven yazılır.

## Kayıt sistemi
- Kaydedilenler: golem seviyesi, XP, skill'ler, envanter, görev durumu, keşfedilen harita, konum.
- Otomatik kayıt: köye girerken ve görev tamamlanınca.
- Kayıt formatı ileride buluta taşınabilecek şekilde tasarlanır.

## Mimari (multiplayer'a hazırlık)
- Oyun mantığı (simulation) görselleştirmeden (rendering) ayrı.
- Sabit tick rate ile simülasyon.
- Inputlar komut nesnelerine çevrilir (MoveTo, Attack, UseSkill, Interact).
- Entity'ler ID ile yönetilir, state serialize edilebilir.
- Şimdilik multiplayer yazılmaz.

## Geliştirme aşamaları
1. Yeni görsel tarz: parlak palet, ışıklandırma, gökyüzü, mevcut golem ve efektlerin uyarlanması.
2. Açık dünya temeli: chunk yükleme, tek bir başlangıç bölgesi (çayır + bir köy), çarpışma, ortam canlıları ve sesler.
3. Düşman kampları ve yeniden doğma, XP ve seviye sistemi.
4. Köy, NPC'ler, diyalog ve görev sistemi.
5. Skill sistemi: skill ağacı, skill puanı, kullanımla tecrübe kazanma.
6. Envanter, drop, tüccar ve golem ustası.
7. Harita, mini harita ve kayıt sistemi.
8. İlk bölge bossu.
9. Yeni bölgeler ve içerik.
10. Play Store hazırlığı.

## Çalışma kuralları
- Her oturumda tek bir aşama veya alt adım üzerinde çalış.
- Küçük adımlarla ilerle, her adımdan sonra commit et.
- Her aşama sonunda: web test linki, APK linki ve kısa bir test listesi ver.
- Bu doküman değişirse güncellemeyi GDD.md'ye işle.
