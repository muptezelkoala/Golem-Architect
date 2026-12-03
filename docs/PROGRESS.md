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
- Proje düzeni: CLAUDE.md, PROGRESS.md, APK yalnızca `[apk]` ile

## Sıradaki adım
- 2b: arazi (hafif tepeler, yollar, dereler). Önce kullanıcının yeni stres testi ölçümleri beklenir.

## Bilinen hatalar / sınırlar
- Golem ağaç, ev, kaya içinden geçiyor ve gölette yürüyebiliyor (çarpışma 2c)
- Dünya tek 80×80 alan, düz zemin (arazi 2b)
- Fener cam başlığı dışında evlerin renk uyumu kullanıcı tarafından tekrar kontrol edilecek
- Düşman grupları `world.json`'da sabit ve geçici (kamplar 3a)
- Stres testi dünyası (`meadow_stress.json`, ~0,8 MB) ve butonu geçici; test bitince kaldırılacak
- Realme 8'de Düşük kalitede takılma var (171/2 dk); düzeltmeler gönderildi, yeniden ölçüm bekleniyor

## Bekleyen kararlar / ölçümler
- Yeniden ölçüm (Stres Testi): Realme 8 Düşük (+30 FPS sınırı), Tab S10 FE Orta, 10 dk sonra Orta
- Daha önce seçilen Quaternius Ultimate Monsters: kullanıcı düşmanlar konusuna gelince yükleyecek
- GDD'den sapma onayı: chunk geometrisi derlemede değil worker'da üretiliyor (APK boyutu için)
- Android imzalama: kullanıcı henüz gerçek upload key kurmadı (şimdilik test anahtarı)
