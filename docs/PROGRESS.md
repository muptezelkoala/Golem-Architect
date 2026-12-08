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

- Joystick yön hızı: ekran hızı artık 16 yönde eşit (±%2). Sebep: dünya hızı eşitti, iso kamera dikeyi 0,577 kısaltıyordu (ekran 3,0–5,2 b/s). Ekran hızı = eski yatay hızın 0,8'i (4,16 b/s); dünya hızı 4,2 (yatay) – 7,2 (dikey). `MOVE_DIR_MAX` sim kıskacı 1,4. `tests/joystick-16dir.cjs` (dünya+ekran tablosu, başarısızsa çıkış 1). Joystick sol/sağ artık özel konumu aynalar (`UiLayout.mirrorX`), sıfırlamaz
- 2c statik çarpışma: `src/data/colliders.json` (model başına daire/kutu) → bake `colliders` (meadow.json içinde) → `sim/collision.ts` ızgara + `systems/collision.ts` (kayma, su, sınır, sıkışınca eski yer). Su: `TERRAIN.isWater` (köprü güvertesi yürünür). Yol uçları: görünmez duvar + `walkHalf` 137. Düşman: 10 tickte ilerlemezse ~70° sapma. Suda doğan düşman karaya taşınır. `tests/collision.test.ts` (`npm test`), `tests/collision-cost.ts` (maliyet: 5236 şekil, ort 0,04 ms/tick masaüstü)
- 2c cihaz geri bildirimi (Realme 8 stres: KALDI, Düşük ort 41,3 / min 20,0, takılma %16,8, 217 draw, 281k üçgen):
  - Ekrana sığma: görünür alan `src/platform/viewport.ts` (visualViewport → `--vw/--vh`, `#app` bu kutuda; adres çubuğu/dönüş/tam ekran değişince canvas + arayüz yeniden boyutlanır), web'de ilk dokunuşta Fullscreen API + yatay kilit, manifest `display_override`. Güvenli alan = max(`env()`, Capacitor `--safe-area-inset-*`). Capacitor `SystemBars` (css, cover, hidden) + tema `windowLayoutInDisplayCutoutMode=shortEdges`. Ana menü kısa ekranda (≤420 px) kaydırmasız sığar (flex `safe center`; eskiden başlık üstten kesiliyordu). Kamera oran duyarlı: genişlik 21–25 birim (`IsoCamera.resize`). Ayarlar > "Ekran bilgisi" (kopyalanabilir rapor). `tests/screen-fit.cjs` (800×360, 915×412, 1152×720, 2304×1440, 1024×768)
  - Ev bacası: gri/uzun/çatı ucunda asılı duruyordu → kısaltıldı, tuğla tonu, çatıya gömüldü (`manifest.json`, `npm run assets`). Köprü: zemin güverte yüksekliğinde olduğundan tahtalarla z-fight + su görünmüyordu → render zemini güverte altına gömülür (`TERRAIN.deckDip`, yalnız ağ; sim yüksekliği aynı)
  - Çarpışma: statik temas yarıçapı gövdenin %70'i (`STATIC_SHRINK`), sıkışınca eksen kayması (eskiden eski konuma dönüp donuyordu). Testler: 1,0 u aralık, çapraz geçiş, duvar kayması, köşe
- Stres testi sonucu 2c'den sonra ilk Realme 8 ölçümü: Düşük 41,3 ort FPS (eski 53,2, çarpışma öncesi); çarpışma tick maliyeti ort 0,33 ms, en uzun 4,7 ms → zayıf cihaz performansı ayrı adım gerek
- 2c sonrası düzeltmeler (cihaz testi: ekran sığıyor, köprü iyi, sıkışma yok): ev bacaları tüm evlerden kaldırıldı (`manifest.json` + `npm run assets`). Köprü korkulukları yan kenarlarda çarpışır (`bridgeRailBoxes`, uçlar açık; `collision.test.ts`). Stres raporu: `.report` seçici hatası düzeltildi (Ekran bilgisi paneli eklenince rapor hiç açılmıyordu); rapor kaydırılır, Kopyala/Tekrar/Kapat altta sabit; canlı panel ≤420 px yükseklikte küçük
- Performans araçları: stres raporuna kare süresi dökümü (simülasyon / animasyon / render gönderimi / bekleme-GPU) + "Darboğaz tahmini: CPU/GPU" (CPU < kare süresinin %65'i → GPU) + çözünürlük çarpanı ort/min. Dinamik çözünürlük (`render/DynamicResolution.ts`, Ayarlar > Dinamik çözünürlük, varsayılan açık): hedef 60 (30 sınırında 30), 0,5 s pencere, 2 kötü pencerede −0,05, uzun iyi seride +0,05, geri alınan artışta bekleme 4→30 sn (histerezis), alt sınır 0,5, üst sınır kalite profili. `tests/dynres.test.ts`
- Realme 8 Düşük ölçümü (dinamik çözünürlük açık 54,0/42,6, kapalı 53,2/44,6 FPS, ikisi GEÇTİ): darboğaz GPU ama piksel değil (çarpan 0,51↔0,70 FPS'i değiştirmedi); yük üçgen (32 düşman × ~6k) + %3 takılma. `docs/PERF_PLAN.md` ölçüme göre yeniden sıralandı. Yapıldı: Düşükte düşük poligon düşman (`enemy_*_lo.glb`, `tools/assets/enemy-lod.mjs`, üçgen −%60), Düşük dekor yoğunluğu 0,45→0,32, görüş dışı düşman çizilmez/animasyonlanmaz, dinamik çözünürlük alt sınırı 0,5→0,6, stres ölçütü ort ≥ 45 / min ≥ 30, raporda "takılma–chunk yükleme çakışması". Yeni sürümle Realme 8 ölçümü bekleniyor
- 3a kamp sistemi: `src/data/camps.json` (varsayılanlar + kamplar: konum, yayılma, üyeler, notice/leash/respawn geçersiz kılma), `enemies.json` `notice` (minion 8, rogue 10, warrior 7, mage 11). `world.json` `encounters` kaldırıldı. Sim: `Entity.camp` (home, mod: bekle/kovala/dön), `World.camps` + `spawnCamps`, `systems/camps.ts` (yeniden doğma), `ai.ts` (fark etme mesafesi, vurulunca uyanma, kamp arkadaşlarını uyarma, tasma mesafesinde eve dönüş, dönerken yenilenme ve tam can, dönerken oyuncuyu yok sayma). Yeniden doğma: ceset kalkınca sayaç (varsayılan 60 sn, doğu 90 sn) (3b sonrası: golem uzaklığına bakılmaz, temizlenen kamp 30 sn). Kampsız düşman (stres botu) eski davranış. Snapshot v5. `tests/camps.test.ts` (`npm test`)
- 3a cihaz geri bildirimi (Tab S10 FE: normal oyun 53–54 FPS, savaş başında bir an 34'e düşüş; fark etme mesafeleri ve Düşük görünüm iyi; stres botu köprü korkuluğuna takılıyor) düzeltmeleri:
  - Yol/köprü: köy çıkışındaki kuzey yolunu pazar tezgâhları (`k_stall_green`, `k_stall_bench`) kapatıyordu → yoldan uzağa taşındı; `k_house_long` doğu yolu başına 1,1 u girmişti → itildi; köprü korkuluk çarpışması her uçtan `RAIL_TRIM` 1,3 u kısaltıldı (yol köprüye eğik girer, tam uzunlukta korkuluk yan girişte yakalıyordu; görsel korkuluk aynı). `tests/collision.test.ts` 4b: her yol uçtan uca (orta çizgi ± şerit) yürünür, 4c: stres botu rotası stres dünyasında
  - Stres botu: rota yol orta çizgisinden (köprü eksenden geçilir); `RouteFollower` (`stressRoute.ts`, saf): 0,33 sn ilerleyemezse sapma, sonra rota doğrusuna ara hedef, 6 sn yaklaşamazsa hedefi atlar
  - Ölüm sekansı (veri: `world.json` `death`; `respawnDelay` kalktı): çökme 0,7 sn → 0,9 sn'de taş parçalara dağılma (40 parça tek InstancedMesh, önceden kurulu) + toz → 1,5 sn'de siyaha kararma 0,8 sn → siyahta 1,7 sn "Köyde yeniden toplanıyorsun" → 4,0 sn'de köyde doğma, kamera atlar → 1,0 sn açılma. Toplam 5,0 sn. Süre tik sayacıyla (duraklatınca durur). `tests/death-seq.cjs`
  - Savaş başı takılma: ilk kullanımda oluşan her şey yükleme ısınmasına alındı: düşman animasyon klipleri bağlanıyor (ilk saldırı/ölümde ~60 kemik izi çözülüyordu), hasar sayısı DOM'u (stil/yazı tipi), 12 telegraph + 6 şok dalgası havuzu, tüm telegraph şekilleri, 4 mermi görünümü, parçacık `emit` geçici dizi üretmiyor (GC). `tests/firstcombat.cjs`
  - Kamp ayarları `camps.json`'da (`defaults` + kamp başına geçersiz kılma; `_doc` açıklıyor)
- 3b simülasyon uykusu: `camps.json` `wake` 34 / `sleep` 42. Golem `wake` içindeyse kamp uyanık; hepsi `sleep`'ten uzaksa VE herkes evinde sakin/tam canlıysa uyur: üyeler `World.entities`'ten çıkıp `camp.asleep`'e saklanır (AI, hareket, çarpışma, görünüm, animasyon yok). Yeniden doğma sayaçları durur, uyanınca `sleptAt` zaman damgasından düşülür; süresi dolan yuva uyanınca ayakta (yükselme animasyonu olayı yok) doğar. Uyku/uyanmada olay yok, düşman konumu aynı. Snapshot v6. `World.campSleep=false` her kampı hep uyanık tutar (eski testler). Stres testi gerçek kampları içerir (kamp üyeleri 32 düşmanın parçası, uzakta silinmez); raporda "Kamp uykusu" satırı (uykuda geçen süre, geçiş sayısı, düşman sıçraması). `tests/camp-sleep.test.ts`
- 3b cihaz geri bildirimi (uyku olumlu; düşmanlar ağaç altında görünmüyordu, yuvalar golem uzaklığına bağlıydı): kamp merkezinden `spread + clearing` (8) içinde bake sırasında ağaç/çalı/kaya konmaz, çimen/çiçek kalır (`camps.json` `clearing`, `LayoutOptions.clearings`; stres dünyası ölçüm karşılaştırması için aynı kaldı). Yuvalar hep aynı ev noktasında doğar; golem uzaklığı kuralı (`respawnClear`) kaldırıldı: yuva `respawn` sn sonra golem yanında olsa da (yükselme animasyonuyla) doğar. Kamp tamamen temizlenince (son ceset kalkınca) her yuvanın sayacı `clearedRespawn` (30 sn) ile sınırlanır. Uyanınca vadesi dolan yuva, golem görüş mesafesindeyse (26 u) yükselerek, değilse ayakta doğar. Snapshot v7 (`CampState.clearedTicks`). Tablette doğrulandı: batı kampı açıklıkta, düşmanlar net görünüyor

## Sıradaki adım
- Realme 8 Düşük + Tab S10 FE stres testini bu sürümle ölç (rapordaki "Kamp uykusu" satırı + takılma). Normal oyunda savaş başı en düşük FPS'i tekrar gözle (önceki: 53 → 34).
- Ölüm sekansını cihazda dene (süre `world.json` `death`), kamp uyku/uyanma mesafelerini (`camps.json` `wake`/`sleep`) köy ve kamp çevresinde dene.
- Kampları görsel olarak işaretlemek (kamp ateşi/çadır dekoru) için `layout.ts`'e kamp ögeleri eklemek 2d (köy) ile birlikte düşünülecek.

## Bilinen hatalar / sınırlar
- Realme 8 kenar pürüzü: Düşük çözünürlük 0,7'ye çıkarıldı, cihazda tekrar bakılacak; tepeler için eğim gölgesi eklendi, cihazda tekrar bakılacak
- Çarpışma yarıçapları elle ayarlı (`colliders.json`); cihazda ağaç gövdesi/ev kutusu hissi kontrol edilecek. Dar aralık: gövdenin %70'i ile geçilir, daha dar yer geçilmez (cihazda hissi kontrol edilecek)
- Ev bacası ve köprü düzeltildi (cihazda doğrulanacak). Kalan: Realme 8'de kenar pürüzü (antialias yok, çözünürlük 0,7)
- Realme 8 stres (sürüm 13666e0, Düşük): KALDI, ort 50,0 / min 19,0 FPS, takılma %6,3, 228 draw call, 284k üçgen (çarpışmadan önce)
- Stres botu düşmanları rastgele yere (suya da) doğurabilir; kamp yuvaları kuru yere (`nearestDry`) oturtulur
- Fener cam başlığı dışında evlerin renk uyumu kullanıcı tarafından tekrar kontrol edilecek
- Kamp konumları elle seçildi (`camps.json`); düşman yol bulmuyor (tasma mesafesinde eve dönerken engele takılırsa sapma mantığı kullanılır). Yeniden doğma sayacı uyku dışında kapalıyken (oyun duraklatılmış) ilerlemez, uykuda zaman damgasıyla ilerler; kampsız (serbest) düşmanlar uyumaz (yalnız stres botunda var); kayıt (3d) kampları saklamaz
- Stres testi dünyası (`meadow_stress.json`, ~0,9 MB) ve butonu geçici; test bitince kaldırılacak
- Realme 8 Düşük hâlâ KALDI (eski, sürüm 0449f13: ort 46,6 FPS sınırsız, 29,5 FPS sınırlı; takılma %11). Tab S10 FE Orta geçti. Zayıf cihaz iyileştirmesi sonraya; 2b'nin zemin ağı bu ölçümden sonra eklendi

## Bekleyen kararlar / ölçümler
- Yeniden ölçüm (Stres Testi, artık arazili): Realme 8 Düşük, Tab S10 FE Orta, 10 dk sonra Orta
- Bekleyen: Görsel cila (pastel atmosfer, 3 ön ayar, zemin, ışık). Ertelendi, 2c sonrası yapılacak
- Daha önce seçilen Quaternius Ultimate Monsters: kullanıcı düşmanlar konusuna gelince yükleyecek
- Android imzalama: kullanıcı henüz gerçek upload key kurmadı (şimdilik test anahtarı)
