# İlerleme

Her adım sonunda güncelle. Tasarım: `docs/GDD.md` (adım numaraları oradaki "Geliştirme aşamaları").

## Biten adımlar
- Proje kurulumu: Vite+TS+Three.js, Capacitor Android, CI (Pages, APK, AAB, keystore üretici)
- Dokunmatik kontroller: dinamik joystick (8 yönde eşit hız, iso düzeltmeli), aksiyon butonları, dodge
- Simülasyon çekirdeği: sabit tick, komutlar, serialize, seed'li RNG, headless test
- Prosedürel taş golem: 6 uzuv, nadirlik shader'ları, animasyonlar; uzuv/düşman verisi JSON
- Savaş: düşman AI (melee/telegraph/ranged), hasar/kritik/zırh, yer sarsıntısı skill'i, ölüm/yeniden doğma
- Game feel: vuruş parlaması, sarsıntı, hasar sayıları, parçacıklar, telegraph'lar
- 1a–1d görsel stil: aydınlık pastel çayır, bulut gölgeleri, Kenney doğa+köy modelleri (pastel palet),
  rüzgar + golem çimleri eğer, gölet shader'ı
- Menüler: ana menü, golem ekranı (nadirlik çerçeveleri), ayarlar (kalite, FPS göstergesi, 30 FPS sınırı)
- Stres testi + motor kararı: Three.js'te kalındı (sonuçlar GDD "Teknik kararlar")
- Performans: kare temposu (30 FPS), shader ön derleme, ortak düşman materyali, animasyon LOD
- 2a: stage sistemi kaldırıldı, "Oyna" açık dünyaya girer; chunk sistemi (bake + worker havuzu + bütçeli ekleme)
- 2b: arazi. 300×300 çayır, alçak tepe/çukur, köyden 4 kıvrımlı toprak yol (uçları devrilmiş ağaç / kaya / kütükle kapalı), göletle birleşen dere, ahşap köprü. Sim `entity.y`'yi araziden türetir. Zemin chunk başına worker'da üretilir. Stres testi yeni araziye uyarlandı (bot rotası köprü + tepe + yol).
- Joystick: sabit taban (sol/sağ, küçük/orta/büyük ayarı), yalnız halka içi dokunuşla aktif, parmak dışarı çıksa da aktif; dinamik/takip davranışı kaldırıldı. `tests/joystick-8dir.cjs` güncellendi
- 2b cihaz testi: köprü/dere/kapalı yol uçları OK, tepeler görülemedi, Realme 8 kenar pürüzü var. Stres: Tab S10 FE Orta 60,1 FPS GEÇTİ; Realme 8 Düşük 53,2 ort / 35,7 min GEÇTİ (takılma %3,8)
- Arayüz düzenleme modu (Ayarlar > Arayüzü düzenle): joystick + 6 buton ayrı sürüklenir, boyut %60–200, şeffaflık, "Varsayılana dön"; yerleşim `golem.ui-layout` (sürümlü, v1) içinde kalıcı; safe-area içine kıskaç. Joystick varsayılanı kısa kenarın %31'i (eski %22 +%40), küçük %22 / büyük %38. `tests/ui-layout.cjs` (düzenleme + joystick/skill çoklu dokunma)
- Tepe okunurluğu: zemin köşe rengine güneşe göre eğim gölgesi + yüksekliğe göre hafif ton pişirildi (çalışma anında maliyet yok)
- Düşük kalite çözünürlük çarpanı 0,6 → 0,7 (0,75 yazılımsal GPU'da ~%25 FPS düşürdü; Realme 8'de yeniden ölçülecek)
- Joystick yarım itiş hız hatası düzeltildi: büyüklük 0,05 adımla yuvarlanıyordu (0,475 → 0,45/0,50 yön gürültüsüne göre); adım 0,01 oldu
- Proje düzeni: CLAUDE.md, PROGRESS.md, APK yalnızca `[apk]` ile

## Sıradaki adım
- 2c: simülasyonda statik çarpışma (ağaç, kaya, ev, su, kapalı yol uçları). Önce 2b'yi cihazda gör (Tab S10 FE + Realme 8) ve stres testini yeni arazide tekrar ölç.

## Bilinen hatalar / sınırlar
- Realme 8 kenar pürüzü: Düşük çözünürlük 0,7'ye çıkarıldı, cihazda tekrar bakılacak; tepeler için eğim gölgesi eklendi, cihazda tekrar bakılacak
- Golem ağaç, ev, kaya içinden geçiyor, gölette/derede yürüyebiliyor ve kapalı yol uçlarını (devrilmiş ağaç vb.) geçebiliyor (çarpışma 2c)
- Düşman grupları ve spawn noktaları arazi/yol bilmiyor; stres botu düşmanları rastgele yere (suya da) doğurabilir
- Fener cam başlığı dışında evlerin renk uyumu kullanıcı tarafından tekrar kontrol edilecek
- Düşman grupları `world.json`'da sabit ve geçici (kamplar 3a)
- Stres testi dünyası (`meadow_stress.json`, ~0,9 MB) ve butonu geçici; test bitince kaldırılacak
- Realme 8 Düşük hâlâ KALDI (sürüm 0449f13: ort 46,6 FPS sınırsız, 29,5 FPS sınırlı; takılma %11). Tab S10 FE Orta geçti. Zayıf cihaz iyileştirmesi sonraya; 2b'nin zemin ağı bu ölçümden sonra eklendi

## Bekleyen kararlar / ölçümler
- Yeniden ölçüm (Stres Testi, artık arazili): Realme 8 Düşük, Tab S10 FE Orta, 10 dk sonra Orta
- Daha önce seçilen Quaternius Ultimate Monsters: kullanıcı düşmanlar konusuna gelince yükleyecek
- Android imzalama: kullanıcı henüz gerçek upload key kurmadı (şimdilik test anahtarı)
