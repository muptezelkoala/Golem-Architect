# Golem Architect – Oyun Tasarım Dokümanı

## Özet

**18 Aralık 2026 · Güncel hedef.** [Dünya tarihi](design/WORLD_HISTORY.md) · [RPG sistemleri ve yaşayan dünya](design/RPG_SYSTEMS.md). Bu belgeler ve sefer belgesiyle çelişen eski aşama kayıtları tarihseldir. Oyun kodunun güncel durumu için [STATE](STATE.md) kullanılır.

> [Güncel hikâye, Codex ve final kararları](design/CAMPAIGN.md) • Orin’in köyündeki ilk ipucundan Bone Lord’a kadar bilgi aşamalı açılır.
> Kullanıcının orijinal hikâyesi ve mekanik fikirleri (aynen): `docs/design/ORIGINAL_VISION.md`. Orijinal fikir, kesin karar ve öneri ayrı tutulur.

Golem Architect, izometrik bakış açılı, açık dünyada geçen, RPG öğeleri içeren bir hack and slash oyunu. Singleplayer başlayacak, ileride multiplayer eklenecek. Hedef platform: Android (Google Play).

## Platform ve teknik

Güncel hedef Android, Godot 4.7.2 Mobile ve GDScript. Aşağıdaki platform notları eski TypeScript sürümüne aittir.

### Tarihsel platform notları
- Tüm geliştirme ve test Samsung Galaxy Tab S10 FE üzerinden yapılıyor. PC yok.
- Teknoloji: TypeScript + Vite + Three.js, Capacitor ile Android paketi.
- Android derlemesi GitHub Actions'ta: test için APK, yayın için imzalı AAB.
- Asıl hedef Android. Web sürümü sadece hızlı test içindir ve her push'ta GitHub Pages'e otomatik yayınlanır.
- Yatay ekran, tam ekran. Grafik kalite ayarı: Düşük / Orta / Yüksek. Hedef 60 FPS.
- Uygulama arka plana alınınca oyun durur.

## Görsel tarz ve atmosfer
- **Atmosfer ilkesi (Aşama 30):** "iç karartıcı ama içine çeken, sürükleyici, derinliği yüksek atmosfer". Karanlık sabit; ilerledikçe dünya yer yer aydınlanır (kurtarılan köyde sis açılır, ışık ısınır). Sıcak ışık havuzları umut ve hedef hissi verir; çevre anlatımı (harabeler, kalıntılar); merak uyandıran uzak silüetler. Ayrıntı `docs/ART_DIRECTION.md` "Atmosfer ilkesi".
- Karanlık fantezi dünyası (Aşama 23.6'dan itibaren; ayrıntı `docs/ART_DIRECTION.md`). Düşük ortam ışığı, sis, sınırlı doygunluk; sıcak vurgu yalnız ateş/meşale/pencere.
- Işık sahneden gelir (Aşama 23.7: ay/güneş + meşale, kamp ateşi, pencere, yetenek flaşı; S3 ışık kurguları L1–L3). Golem ışık kaynağı değil; mavi enerji çizgileri parametre (varsayılan kapalı). Okunabilirlik: düşman göz parıltısı rütbe rengi, kenar ışığı.
- corruption (0..1): işgal altındaki bölge karanlık/sisli/soğuk, kurtarılan bölge açık/sıcak (oynanış bağı Aşama 28).
- Stil S3 Gotik harabeler ve bozkır (Aşama 23.7'de kilitlendi; S1/S2 yalnız debug); model aileleri üçer varyant; seçim kullanıcıda (`godot/data/art/choices.json`).
- Varlıklar: hazır model/doku yok; hepsi `tools/art/` betikleriyle seed'li üretilir (Phosphor ikonları hariç). Ses ileride.
- Golem görünümü ve nadirlik efektleri (rünler, parlayan çatlaklar) korunur.
- (Eski TS sürümü aydınlık pastel low-poly idi; artık geçerli değil.)

## Aldren Veyr, Bone Lord ve Bone Legion

Yaşlı rün ustası Aldren Veyr, golem deneyiyle ilk felakete yol açar. Daha sonra Bone Lord’a dönüşür. Bone Legion onun ordusudur.
- Bone Lord krallıkları ele geçiriyor, köyleri yağmalıyor; işgal altındaki bölgeler karanlık ve sisli (corruption 1).
- Altında komutanlar (bölge patronları) ve ordu: Bone Legion (iskelet asker türleri; rütbe göz parıltısı rengiyle okunur). Türler modüler üreteçle (Aşama 23.7: Soldier / Rogue / Brute / Acolyte × 3 görünüm, kampta karışık; gelecek: Risen, Bone Archer, Shieldbearer, Legion Captain, Bone Hound).

## Kamera ve kontroller
- Kamera izometrik açıda ve karaktere kilitli (golem her zaman ekranın tam ortasında). Görünür alan: yükseklik 13 birim, ama genişlik 21–25 birim aralığında tutulur: çok uzun ekranlarda (20:9) biraz yakınlaşır, 4:3 gibi kısa/kareye yakın ekranlarda uzaklaşır (üst-alt ve yan kesilmez).
- Tamamen dokunmatik:
  - Solda sanal joystick: hareket.
  - Sağda başparmak bölgesinde butonlar: saldırı, takılı uzuvların yetenekleri ve dodge. Bekleme süreleri butonların üzerinde görünür.
  - Düşmana dokununca: golem o düşmanı hedefler, yanına gider ve saldırır.
  - NPC'ye dokununca: golem NPC'ye gider ve konuşma başlar.
- Mouse ve klavye desteği şimdilik yok.

## Açık dünya
- Dünya bölgelerden oluşur. Örnek: başlangıç çayırı, orman, göl kıyısı, tepeler, eski harabeler.
- Her bölgenin seviye aralığı, kendine özgü düşmanları ve atmosferi var.
- Dünya parça parça (chunk) yüklenir. Uzaktaki objeler basitleştirilir (LOD), görünmeyenler çizilmez.
- Dünya verisi (bölgeler, köyler, NPC konumları, düşman alanları) data dosyalarında tanımlanır.
- Arazi (2b): 300×300 çayır, alçak yumuşak tepeler ve çukurlar (yükseklik ±1,5 u, eğim < %25: izometrik görüşü kapatmaz), köyden çıkan 4 kıvrımlı toprak yol, göletle birleşen bir dere ve yolun dereyi geçtiği ahşap köprü. Köy, başlangıç noktası ve gölet çevresi düzlenir.
- Kapalı bölge geçişleri: her yolun harita kenarındaki ucu bir engelle kapalıdır (devrilmiş ağaç, kaya yığını, kütük yığını); ötesi yoğun orman. Engelleme 2c'de yapıldı: her yol ucunda görünmez bir duvar + `walkHalf` sınırı (`world.json`).
- Ağaç, kaya, bina, çit, kuyu, kütük çarpışır (daire/kutu, model başına `src/data/colliders.json`, bake'te dünya uzayına çevrilir, sim'de 8 u'luk ızgara). Gölet/dere yürünemez, köprü yürünür. Gövdeler engel kenarından kayar; düşman 10 tickte ilerleyemezse ~70° yana sapar (yol bulma yok).
- Joystick hızı: ekranda her yönde aynıdır (iso kamera dikeyi 0,577 kısalttığı için dünya hızı dikey eksende 1,73× artar; ölçek 0,8 → dünya hızı 0,8×..1,39× `moveSpeed`).
- Düşmanlar kamplarda durur (`src/data/camps.json`). Bekleyen düşman golem `notice` mesafesine (düşman türüne göre 7–11 u, kampta geçersiz kılınabilir) girince ya da vurulunca uyanır ve kampın tamamı kovalar. Yuvadan `leash` (20 u) uzaklaşırsa ya da hedefi kaybederse oyuncuyu yok sayıp eve yürür, yolda iyileşir, varınca tam canla bekler. Ölen yuva, ceset kalktıktan `respawn` sn (60; kamp başına değişir) sonra aynı ev noktasında, golem nerede olursa olsun yeniden doğar. Kamp tamamen temizlenirse en geç `clearedRespawn` (30 sn) sonra hepsi döner. Kamp çevresinde ağaç/çalı/kaya yoktur (`clearing`), düşmanlar her zaman görünür.
- Harita duraklat menüsünden açılır (Aşama 10; mini harita kaldırıldı, R8). Keşif sisi ileride.

## Köyler ve NPC'ler
- Köyler güvenli bölgelerdir, düşman girmez.
- NPC türleri:
  - Görev veren NPC'ler (başlarında ünlem işareti).
  - Tüccar: uzuv alım-satımı.
  - Golem ustası: uzuv geliştirme ve parçalama.
- NPC'lerle diyalog sistemi: konuşma balonu, seçenekler. Diyaloglar data dosyasında tutulur.
- Köylerde ambiyans: dolaşan köylüler, tavuklar, duman tüten bacalar.

### Başlangıç köyü senaryosu
- Oyun başında başlangıç köyü harabe halindedir ve etrafı yaratıklarla çevrilidir (kırık çitler, yıkık duvarlar, yosun ve kir, sönmüş fenerler).
- Golem köyü kuşatan yaratıkları öldürdükçe köylüler evlerinden çıkar ve köyü onarmaya başlar (onarım animasyonları, iskeleler, taşınan malzemeler).
- Belirli bir süre sonra köy tertemiz ve canlı hale gelir: onarılmış evler, yanan fenerler, açan çiçekler, dolaşan köylüler.
- Köy kurtarıldıktan sonra o bölgede yaratık doğmaz (güvenli bölge olur).
- Teknik not: her köy yapısının "harabe" ve "temiz" görünümü asset hattında ayrı varyant olarak üretilir; köy durumu kayıt sistemine yazılır.
- Planlanan aşama: 3a (kamplar) ile 4a/4d (NPC'ler, köy ambiyansı) arasında; görsel varyantlar 2d'de (köy yerleşimi) hazırlanır.
- 5d (yapıldı): köy başına örneklenen altyapı, `src/data/villages.json`. Her köy: merkez, güvenli bölge yarıçapı (`safeRadius`), çıkış payı, varsayılan durum (başlangıç köyü harap). Etkileşilebilir nesneler (`interactables`: tür, köy, köye göre konum, menzil, eylem, etiket); golem menzile girince alt ortada istem butonu, dokununca eylem. Craft istasyonu her köyde (`craftStation`, eylem `openCraft`; görünüm `village.json`'da mevcut model). Atölye açıkken simülasyon duraklar (golem güvende). Güvenli bölge: düşmanlar bölgeye girmez (sınırda içeri doğru adım silinir, sınır boyunca kayar; içerideyse dışarı yürür), bölgedeki golemi hedef almaz ve vuramaz; golem bölgeden saldırabilir. Girişte "Köy · güvenli bölge" bildirimi + otomatik kayıt. Köy durumu kayıtta köy başına (v4); gerçek onarım tetikleyicisi görevlerle gelecek, şimdilik `?village=repaired` (oyunun 5. saniyesinde oyun içi geçiş) ve `repairVillage()`. `recipes.json` `village` alanı henüz kullanılmıyor. Dünyada şimdilik tek köy.
- 5e (yapıldı): güvenli bölgede savaş kuralı köy başına `villages.json` `allowCombatInside` (varsayılan false): bölgedeki golem saldıramaz/skill kullanamaz (sim komutu reddeder, `combatBlocked` olayı), butonlar soluk, basınca "Köyde savaşamazsın" uyarısı; düşman kuralları aynı. NPC'ler `villages.json` `npcs` (id, ad, köy, köye göre konum, yön, diyalog id, menzil, görünüm = mevcut karakter modeli). NPC dünya nesnesidir (sim entity'si değil): görünüm Idle pozunda bir kez donmuş statik mesh (malzeme başına 1 draw, gölge yok, hafif açık ton), etkileşim aynı `interact.ts` ile ("Konuş", eylem `talk`). Başlangıç köyünde Köy Muhtarı.
- 5f (yapıldı): NPC gövdesi sim'de statik daire engel (`npcs[].radius`, 0,45): golem içinden geçemez, kenarından kayar; düşmanlar etkilenmez. NPC işareti: "!" verilebilecek görev var (zincirde önceki görev bitmiş), "?" teslim edilebilir (hazır görev ya da taşınan teslim materyali); DOM katmanı, dünya→ekran projeksiyonu, sıfır draw call, yalnız ≤ 18 u ve ekrandayken. Güvenli bölge sınırı yerde ince açık renk halka (`VillageDef.safeRadius`, araziye oturtulmuş tek mesh, köy başına 1 draw call, yalnız sınıra ≤ 25 u iken görünür). Bölgede savaş yasağı vuruş anında da kontrol edilir (bölge dışında başlayıp golem içerideyken biten saldırı vurmaz).
- 5g (yapıldı): köy merkezinden güneydoğuya (ekran güneyi) yol açık: pazar tezgâhları ayrık durur (merkezden 7 u, aralarında golemin geçebileceği boşluk; 45° doğrultusunda kuyu ile tezgâhlar arasında ≥ 1,3 u geçit), el arabası uzun evden uzak. Oyuncu golemi kısa engellere (ağaç, direk, kuyu, tezgâh, NPC, köşe; ucuna ≤ 1,5 u) tam karşıdan yürüyünce durmaz, engelin yakın ucuna doğru kayarak etrafından dolanır; uzun duvara (ev yanı, köprü korkuluğu) dik yürüyünce durur. Düşmanların çarpışması değişmedi. NPC işaretinin boyutu/konumu `villages.json` `marker` (66 px, koyu dış çizgi).
- Diyaloglar `src/data/dialogs.json`: NPC başına ağaç (`start` + `nodes`). Düğüm: konuşan (yoksa NPC adı), metin, seçenekler; yönlendirme düğümü `next` (koşulu tutan ilk dala gider). Seçenek: metin, koşullar (`if`), eylemler, `goto` (null = kapat). Koşullar: görev durumu (`none/active/ready/done`), materyal var (`hasMaterials`), teslim edilebilir (`canDeliver`), bayrak (`flag`/`set`). Eylemler: görev başlat, teslim et (materyaller harcanır), görev tamamla, bayrak koy; sim'e `Dialog` komutu olarak gider (NPC menzili, görevi veren/teslim alan NPC ve durum sim'de doğrulanır). Diyalog ekranı oyunu Atölye gibi duraklatır (alt panel), "‹" / geri tuşu kapatır.
- 2d (yapıldı): `src/data/village.json` elle düzenlenebilir yerleşim (6 ev meydana bakar, pazar 3 tezgâh, kuyu, 4 fener, çitler, araba, sancaklar). Her öğe için `ruinOf` harabe modeli (asset hattında kırık duvar, eksik çatı, yosun, ağır yıpranma) veya `ruin: null` (harabede yok) / `only` (tek görünümde). Bake iki katman üretir (`layout.states.clean/ruined`, ayrı çarpışmalar); `applyVillageState` birini seçer. Köy durumu kayda yazılır (5d'den beri köy başına `world.villages`, varsayılan harap; Ayarlar'daki test anahtarı kaldırıldı).

## Görev sistemi
- Görev türleri: X düşman öldür, eşya topla, bir yere git, bir NPC ile konuş, boss yen.
- Ana hikaye görevleri ve yan görevler.
- Görev ödülleri: tecrübe puanı, para, uzuv item'ları.
- Görev günlüğü ekranı ve ekranda aktif görev takibi. Haritada görev hedefi işaretlenir.
- Görevler data dosyasında tanımlanır.

- 5e (yapıldı): `src/data/quests.json`. Görev: id, ad, açıklama, veren/teslim alan NPC (null = kendiliğinden tamamlanır), hedefler, ödüller, `next` (zincir bilgisi). Hedef türleri: `kill` (düşman türü ya da null = herhangi, adet; ölüm golemin XP paylaşım menzilinde ise sayılır), `collect` (envanterde tutulan materyal adedi, canlı okunur, harcanmaz), `deliver` (materyaller NPC'ye verilir ve harcanır; eksikse reddedilir), `craft` (herhangi ya da belirli uzuv, adet), `reach` (köy ya da x/z + yarıçap). Ödüller: XP, materyal, köy durumu (`village: {id, state}` → köy karartma geçişiyle değişir). Görev durumu golemde (sim), kayıtta. HUD: XP barı altında aktif görevin tek satırlık özeti. Başlangıç zinciri (taslak): Yağmacıları temizle (8 yaratık) → Yağmalanan eşyaları geri getir (10 Tahta, 8 Taş, 5 Demir Hurdası) → başlangıç köyü onarılır. Veri `contentCheck.ts` ile testte doğrulanır (bilinmeyen id/hedef). Henüz yok: görev günlüğü ekranı, harita işareti, NPC üstü ünlem.

- 5f (yapıldı): Görevler ekranı (ana menü ve duraklat menüsünde "Görevler"): aktif görevler hedef ilerlemesiyle (teslimde materyal başına eldeki/gereken), sonra tamamlananlar. HUD tek satır özet olarak kalır. Denge taban ölçümü: headless bot (`tools/bot`), `docs/balance/baseline-q1.md`.
- 5g: bot profilleri (`tools/bot/profiles.json`: ideal / human) ve zincir sonrası ilerleme ölçümü (`docs/balance/baseline-q10.md`): başlangıç bölgesinde Sv 7'den sonra XP neredeyse durur (düşmanlar Sv 1–3, seviye farkı cezası); Sv 10 için daha yüksek seviyeli içerik gerekecek.
- 5h (yapıldı): görev ipucu. Varsayım değişti: oyuncu bir materyalin hangi düşmandan/kamptan düştüğünü kendiliğinden bilmez; oyun söyler. `sim/hints.ts` kaynakları veriden üretir (loot.json zar tablosu × camps.json üyeleri; düşman başına beklenen miktar/öldürme sırasıyla, en çok 2 tür). Diyalog düğümü `missing: {quest, title}` metnin altına eksik teslim materyallerini kaynağıyla listeler ("Taş 0/8: İskelet Savaşçı – Doğu Kampı"). HUD görev satırı iki satır: görev adı + "Tahta 7/10, Taş 0/8, Demir Hurdası 2/5" (kesilmez). Minimap: sağ üstte (duraklat butonunun altı) 2D canvas, golem merkezde, 40 u, izometrik kamerayla aynı yöne döner; köy, NPC, kamplar, yol/dere/gölet; etkin teslim görevinin hedef kampı sarı halka (eksik materyallerin kaynak payına göre en verimli kamp). Dokununca tam harita (oyun duraklar, bütün dünya, kamp adları + düşman türleri, "görev hedefi"). Görünüm `src/data/minimap.json`, konumlar mevcut JSON'lardan. Yerdeki yığınlar renk + şekil oranıyla ayrışır (`materials.json` `pickupScale`; taş sıcak gri tıknaz, demir çelik mavisi uzun). Harita sisi yok.
- Aşama 10 (yapıldı, R8/R9/R14, `docs/ROADMAP.md`): duraklat menüsü bölmeleri. Duraklat paneli: Devam Et, Harita, Envanter, Codex, Yetenekler, Görevler, Üretim, Ayarlar, Ana Menü; her biri pencere, "‹" / Android geri hareketi duraklat paneline döner, pencereler açıkken sim duraklı kalır (yalnız "Devam Et" sürdürür). Pencereler sim'i salt okur. Envanter = golem ekranı (koşuda "Tak" yok; uzuv takmak ana menüde), materyal kaynağı yalnız codex'te gözlenmişse. Yetenekler: `skills.json` (ad, açılış seviyesi, bekleme, `desc`, kilitli/açık; ağaç/puan yok). Üretim: `CraftPanel` 'book' modu, salt okunur tarif defteri (gereken/eldeki, "Nerede: Atölye (Başlangıç Köyü)"); gerçek üretim yalnız köy Atölyesi'nde. Minimap kaldırıldı (R8). Harita: 2D canvas (3D sahneye draw call yok); arazi görüntüsü ilk açılışta bir kez üretilir (`game/mapTerrain.ts`: `TERRAIN.sample` ızgarası 2 px/u, yükseklik gölgelemesi, su/çimen/orman/kaya/yol/ıslak kıyı renkleri, ağaç/kaya noktaları pişmiş `meadow.json`'dan) ve cache'lenir; kaydırma/çimdik/sıfırlama yalnız görüntüyü ve işaretleri yeniden çizer. İşaretler: golem oku, köy, NPC, Atölye, kamplar, etkin teslim görevinin hedef kampı (sarı halka). Yaratıklar kırmızı nokta, tek arayüz `getMapEnemies(world)` (şimdilik yüklü + uyuyan kamp üyeleri; Aşama 11'de kamp durumundan); dokununca kart: keşfedilmemişse "Bilinmeyen yaratık", keşfedilmişse ad, seviye, gözlenen loot. Görünüm `src/data/map.json`. Codex (`sim/codex.ts`, sürümlü, oyuncu entity'sinde, kayıtta): tür başına keşfedildi, öldürme, gözlenen drop'lar (malzeme: miktar, kaç kez), görülen kamplar, ilk karşılaşma (tick + kayıtta tarih); malzeme başına gözlenen kaynaklar (yaratık; ileride toplama düğümü). Kural: golem bir türü öldürünce ad açılır; o türün düşürdüğü yığın toplanınca loot satırı ve malzeme kaynağı eklenir (yığın `src` taşır). NPC ipuçları (5h) aynen; codex yalnız oyuncu gözlemi. Codex penceresi: Yaratıklar / Malzemeler sekmeleri, bilinmeyen "???". HUD sol üst tek sütun: can, XP, görev satırları, FPS HUD (varsayılan kapalı, ayar kayıtta). Kayıt v6: `settings.showFps` + `codex`; v1–v5 FPS kapalı, boş codex ile açılır. Klavye kısayolu yok (R14).
- Aşama 11 (yapıldı, R1 kısmen): dünya akışı. `src/data/activation.json`: viewDistance 26 (düşman çizim kırpması), margin 10, hysteresis 8, maxActive 32. Kamp merkezi golemden 36 u içindeyse kamp aktif (üyeleri `World.entities`'te, ev konumunda tam canla, doğma olayı yok); 44 u dışında ya da üst sınır yüzünden seçilmezse ve hiçbir üyesi golemin 26 u'sunda değilse uyur: yaratık nesnesi yok, yuva başına {ev, canlı/ölü, sayaç}; sayaçlar uykuda da her tick ilerler (clearedRespawn sınırı dahil), süresi dolan yuva canlanır. Üst sınır: kamplar en yakından, kamp payı yuva sayısı (yeniden doğmalar aşamaz), önce kapatma sonra sığan açılır. Kovalayan yaratık görüşteyken kamp kalır, tasmayla eve döner, görüş dışında kaldırılır. Eski 3b uykusu (camps.json wake/sleep, nesneleri saklayan `asleep`) kaldırıldı; sim anlık görüntüsü v10 (v9 dönüştürülür). `getMapEnemies` kamp durumundan: aktif üyeler yerinde, uyuyan canlı yuvalar evinde, ölüler yok. Görev/XP/loot/codex aynı ölüm olayından (akış açık/kapalı aynı sayım, testte). Kayıt kamp durumunu taşımaz (v6): sayaçlar ≤ 90 sn, dünya durumu (yerdeki yığınlar) da kayda girmiyor; yüklemede kamplar dolu başlar. Chunk: loadRadius 2 × 16 u (dekor ≥ 32 u yüklü, ≤ 64 u'da kalkar) > aktivasyon 36 u kamp merkezi / çizim 26 u: görünen her yaratığın dekoru yüklü, tutarsızlık yok. Stres `?camps=N` (sentetik kamplar, kamp başı 10, golem çevresinde altın açı sarmalı 18–110 u; bench `camps=N`, serbest sürü kapalı), `?debugactive=1` FPS HUD satırı.

## Seviye ve tecrübe sistemi
- Golem düşman öldürerek ve görev tamamlayarak tecrübe (XP) kazanır.
- XP barı dolunca golem seviye atlar, temel statları artar ve skill puanı kazanır (skill puanı 5b'de).
- Seviye bonusu formülü `levels.json` `perLevel`: bonus = perLevel × (seviye − 1), herhangi bir stat için tanımlanabilir (şimdi can +12, hasar +1,2, zırh +0,25). Statlar tek yerde toplanır: temel + uzuvlar + seviye bonusu (`computeStats(loadout, level)`); doğuşta ve seviye atlayınca aynı hesap. Golem ekranında her stat satırında seviyeden gelen pay yeşil gösterilir.
- 3c: eğri ve seviye başına artış `src/data/levels.json`'da; düşman XP'si ve seviyesi `enemies.json`'da. Seviye farkı ±2 içinde tam XP; çok düşük seviyeli düşman az XP verir (en az %10), yüksek seviyeli düşman bonus verir (en çok 1,5×). Düşman ölünce 30 u içindeki her canlı golem XP alır (çok oyunculuya hazır). Seviye atlayınca can dolar, hafif efekt ve "Seviye N" duyurusu çıkar. HUD: HP barı altında XP barı + seviye rozeti.

## Uzuv ve yetenek sistemi

Takılan uzuvlar savaş yeteneklerini belirler. Dört sabit aktif beceri kaldırılacak. İlk örnekler kemik fırlatma, iskeletleri yönlendirme ve Bone Lord’un başıyla altı savaşçı çağırmadır. [Koşullar ve açık kararlar](design/RPG_SYSTEMS.md).

### Tarihsel skill sistemi ve uygulama notları
- Skill'ler skill puanı harcanarak açılır.
- Her skill kullanıldıkça kendi tecrübesini kazanır.
- Skill'in tecrübe barı dolunca skill seviye atlamaya hazır olur. Seviye atlatmak için skill puanı harcanır.
- Skill seviyesi arttıkça hasar, alan, bekleme süresi gibi değerleri gelişir.
- Skill ağacı ekranı olur. Skill'lerin bir kısmı uzuvlardan gelir (örneğin bir kol uzvu kendine özgü bir skill açar).
- Ekranda en fazla 4 aktif skill butonu olur, hangi skill'in takılacağı seçilebilir.
- 5a ilk dört skill (Yer Sarsıntısı, Rün Çemberi, Taş Kabuk, Çekirdek Işını) Aşama 13'te R7 revizyonuyla değişti (eski kimlikler kayıt/anlık görüntüde yenilere eşlenir).
- Aşama 13 (R7, R13 altyapısı): `src/data/skills.json` + durum sistemi `src/data/status.json` (`sim/systems/status.ts`). Durumlar tick bazlı: havada (yalnız görsel `lift` yayı; inişte `land` olayı + kısa yerde), yerde, kör; havada/yerde düşman yürümez/saldırmaz, kör düşman hedef almaz, yavaş rastgele dolaşır (RNG'siz hash), kurulu yakın saldırısı ıskalar, menzilli ateş etmez. Yatay fırlatma engelde (collision geri itince), güvenli bölge sınırında ve harita kenarında durur.
  - S1 Yer Vuruşu (Sv 1): 4 u, ×2,2, 0,8 sn havada; yerdeki düşmana kesin kritik; 7 sn.
  - S2 Taş Tozu (Sv 5): golemi izleyen 4,5 u alan, 5 sn; içinde golemin takımı ×0,5 hasar alır (dost varlık yok: yalnız golem); saniyede ×0,4 + %25 3 sn kör; 14 sn.
  - S3 Kafa Darbesi (Sv 10): 70° koni, 5 u, ×3; havadakini 6 u ileri fırlatır (0,45 sn uçuş), diğerlerini 0,8 u iter; 9 sn.
  - S4 Deprem (Sv 15): döküldüğü yerde 7 u, 4 sn; saniyede ×1,2 + 1/3 ihtimalle 1,5 sn yere düşme; 24 sn.
  - Alanlar `world.zones` (ilk vuruş döküm tick'inde, sonra saniyede bir; anlık görüntü v11). Rank (R13): `ranks[]` (hasar, alan, bekleme, süre çarpanı + `unlock.level`), oyuncuda `skillRanks`, kayıt v7 `golem.skillRanks` (v1–v6 boş = rank 1). Yükseltme arayüzü/NPC yok; Yetenekler penceresi rank'i gösterir.
  - Render: mevcut halka/koni/parçacık havuzları + çatlak InstancedMesh (+1 draw, yalnız görünürken); "kör"/"yerde" DamageNumbers DOM havuzundan; yerdeki düşman yan yatar.

## Golem ve uzuv sistemi
- Golemin 6 slotu var: Kafa, Göğüs, Sol Kol, Sağ Kol, Sol Bacak, Sağ Bacak.
- Uzuvlar takılıp çıkarılabilir ve golemin görünümünü değiştirir.
- Her uzuv bir item'dır: isim, slot, nadirlik (Common / Rare / Epic / Legendary), seviye, statlar, rastgele ek özellikler (affix).
- Slot rolleri:
  - Kollar: saldırı ve hasar, skill.
  - Bacaklar: hız, dash.
  - Kafa: kritik, menzil, aura.
  - Göğüs: can, zırh.
- Uzuv kaynakları: **yalnızca craft** (2026-12-08 kararı). Yaratıklar uzuv düşürmez; köyleri yağmalamışlardır ve yağmaladıkları eşyaları (materyaller: tahta, taş, demir hurdası, deri, kemik, kumaş; `src/data/materials.json`) düşürürler. Oyuncu bu materyallerle köylerde uzuv üretir (`src/data/recipes.json`: uzuv → maliyet, köy gereksinimi alanı). İleride görev ödülleri ve boss'lar da materyal/tarif verebilir.
- Envanter ekranı: uzva dokununca detay kartı ve takılı uzuvla karşılaştırma. "Tak", "Sat", "Parçala" seçenekleri.
- 6b (güncel): `loot.json` düşman türü başına bağımsız materyal zarları (şans, min..max yığın), ayrı seed'li `world.lootRng`. Yerde en çok 24 yığın (aşılırsa en eskisi en yakın golemde, yer yoksa kaybolur), toplama yarıçapı 1,3. Materyal envanteri tür başına sayaç, tür başına yığın sınırı (`stack`); sınır doluysa sığmayan kısım yerde kalır, bir kez "X dolu". Craft deterministik: maliyet düşer, uzuv uzuv envanterine (24) girer, mevcut Tak akışıyla takılır. Craft yeri (2026-12-08 kararı, 5d): uzuvlar **köylerdeki craft istasyonunda** üretilir (oyun içinde istasyona yaklaş → "Atölye" istemi → aynı `CraftPanel`); uzuv takma ana menüdeki golem ekranında kalır. Ana menüdeki Atölye sekmesi yalnız geliştirmede `?devcraft=1` ile açılır.
- **Loot (Aşama 23.7, kesin):** düşman ganimeti **yerde görünmez**; düşüş doğrudan öldürenin envanterine gider (aynı zarlar, `lootRng` değişmez), kısa bildirim ("+2 Bone", nadir uzuv nadirlik renginde, aynı tür birleşir). Envanter doluysa bekleyen kuyruk (en çok 50, `godot/data/port/sim.json pendingLootMax`; HUD "Bekleyen: N"), yer açılınca kendiliğinden aktarılır; kuyruk kayda girer. Toplama düğümleri değişmedi. `lootMode` ground = eski yerde yığın (golden/test). **Ayrıntı açık karar** (nadirlik sunumu, bildirim, kuyruk sınırı ve taşma; Aşama 23.8).

## Kurtarma seferi (uzun oynanış, R25–R29)
Golem bir kurtarma seferindedir: yağmalanan köyleri kurtarır, kurtarılanlar ittifak ağını kurar, ağ bir bölgeyi güvene alır, bölgeler krallığı oluşturur.

**Katmanlar**
- Köy: yağmacıları temizle, onar; kurtarılan köy haritada mavi, ittifak listesinde (R26). Seviyeler köy → kasaba → şehir; kaynak üretir; hızlı yolculuk noktasıdır.
- İttifak ağı: kurtarılan köyler birbirini destekler (üretim, ticaret, görev); köy büyüyüp şehre dönüşebilir, savunmasız kaldığında yağmalanıp yok olabilir.
- Bölge (R27): 4–6 köy, 1 haydut ini, 1 zindan, 1 patron, tehdit göstergesi (yağmacı baskısı).
- Krallıkların kurtuluşu dünya ilerlemesidir. Bone Lord yenildiğinde ana hikâye biter. Aynı kayıtta mücadele, köy gelişimi, ittifaklar ve golem gelişimi sürer.

**Süre hedefi (taslak)**
| Katman | Hedef süre |
|---|---|
| Köy | 20–40 dk |
| Bölge (4–6 köy + in + zindan + patron) | 3–5 sa |
| Ana hikâye (bölge sayısı taslak) | 20–30 sa |
| Oyun sonu | açık uçlu |

**İlerleme:** golem bölgeye bağlı malzeme kademeleri, setler ve rünlerle gelişir (R29). İçerik şablon + seed ile üretilir, önemli anlar (patronlar, hikâye perdeleri) elle yazılır (R28).

**Dil:** ana dil İngilizce, isimler İngilizce/fantastik, Türkçe ikinci dil (R23).

**Açık kararlar**
- Ana düşman Bone Lord. Komutanların kimlikleri ve finalin yeri henüz kesinleşmedi.
- Bölge sayısı, şehir/krallık biçimi, savunma olayı sıklığı, kademe sayısı: ilk dikey kesitte (Aşama 29) ölçülüp kararlaştırılır.

## Bosslar
- Dünyada belirli noktalarda bölge bossları bulunur. Ayrıca zindanların sonunda bosslar olur.
- Her boss'un uyarı göstergeli (telegraph) skilleri, dodge çözümleri ve faz sistemi vardır.
- Boss davranışları state machine ile, data-driven yazılır.

## Kayıt sistemi
- Kaydedilenler: golem seviyesi, XP, skill'ler, envanter, görev durumu, keşfedilen harita, konum.
- Otomatik kayıt: köye girerken ve görev tamamlanınca.
- Kayıt formatı ileride buluta taşınabilecek şekilde tasarlanır.
- 3d (temel kayıt): sürümlü düz JSON (`src/save/save.ts`, `version` + `savedAt`), değiştirilebilir depolama arayüzü (şimdi localStorage). Golem seviyesi, XP, takılı uzuvlar ve konum saklanır; köye girerken (`world.json` `village`), ana menüye dönerken ve uygulama arka plana geçince otomatik kayıt; "Oyna" kayıttan devam eder. Bozuk veri oyunu bozmaz (güvenli varsayılanlar). v2: uzuv envanteri; v3: materyaller (id → adet). Eski kayıtlar açılır: eksik alanlar boş başlar, v2'de düşmüş uzuvlar envanterde kalır.

- v4 (5d): köy başına görünüm (`world.villages`). v5 (5e): `progress` = görev günlüğü (görev id → durum + hedef sayaçları) ve diyalog bayrakları; v1–v4 kayıtlar boş günlükle açılır, bilinmeyen görevler/bozuk girdiler atılır. Görev eylemi seçilince ve köye girince kayıt.

## Mimari (multiplayer'a hazırlık)
- Oyun mantığı (simulation) görselleştirmeden (rendering) ayrı.
- Sabit tick rate ile simülasyon.
- Inputlar komut nesnelerine çevrilir (MoveDir, MoveTo, Attack, UseSkill, Dodge, Interact).
- Entity'ler ID ile yönetilir, state serialize edilebilir.
- Şimdilik multiplayer yazılmaz.

## Teknik kararlar

### Chunk ve performans
- Ağaç, kaya, bina gibi statik objelerin chunk **yerleşimi** derleme sırasında önceden hazırlanır (pre-bake): `npm run world` → `public/world/<dünya>.json` (chunk başına model, konum, dönüş, ölçek, renk tonu, temas gölgesi, kalite önceliği).
  - Uygulama notu (2a): Birleştirilmiş geometrinin kendisi derlemede üretilmez. Dünya büyüdükçe bu APK'ya megabaytlarca vertex verisi ekler (40 MB hedefi). Yerleşim dosyası çok küçüktür (çayır: 48 KB); geometri çalışma anında worker'da birleştirilir.
- Çalışma anında gereken geometri işleri ana thread'de yapılmaz. 2–4 worker'lık bir Web Worker havuzu (çekirdek sayısı − 1) kurulur; chunk işleri yakından uzağa sırayla dağıtılır, sonuçlar (konum, normal, renk, rüzgar ağırlığı, bounding sphere) transferable ArrayBuffer ile aktarılır.
- GPU'ya yükleme ana thread'de, kare başına zaman bütçesiyle (2 ms) birkaç kareye yayılarak yapılır. Oyun girişinde başlangıç çevresi yükleme ekranında hazırlanır.
- Chunk'lar yükleme yarıçapının bir chunk ötesine çıkınca kaldırılır ve geometrileri dispose edilir.
- Kalite ayarı (Düşük/Orta/Yüksek) her nesnenin önceden belirlenmiş önceliğine göre ne kadarının çizileceğini belirler; kalite başına ayrı dosya gerekmez.
- Ayarlarda "30 FPS sınırı" seçeneği bulunur (sabit 33,3 ms zaman çizelgesiyle kare temposu).
- Ayarlar: `src/data/world.json` → `chunkSize` (16), `loadRadius` (2 chunk), `halfSize` (yürünebilir alan, 150).
- Durum: 2a'da uygulandı.

### Arazi (2b)
- Tek doğruluk kaynağı: `src/world/terrain.ts` (saf, DOM/three.js yok). Veri `world.json` → `terrain` (tepe oktavları, düzlenen alanlar, gölet, yollar, dere, köprüler). Sim (`entity.y`), bake (dekor y'si), worker (zemin ağı) ve render (su, köprü) aynı `heightAt(x, z)` fonksiyonunu kullanır; görünen zemin = yürünen zemin.
- Yükseklik analitiktir (tamsayı hash'li value noise + yol/dere/gölet maskeleri), harita verisi saklanmaz; yol/dere uzaklık sorguları 16 u'luk bölme ızgarasıyla hızlıdır.
- Zemin chunk başına worker'da üretilir (`terrainMesh.ts`): `loadRadius` ile aynı akış, ortak indeks tamponu, normaller kenar çakışmasız (sınır ızgarası). Düşük kalitede 16×16, Orta/Yüksek'te 20×20 hücre/chunk (`terrainSegs`). Yol ve çamurlu kıyı vertex maskesidir (`aSurf`), shader'da gürültülü kenarla karışır.
- Su: gölet ve dere kendi shader'ıyla (2 çizim); dere yüzeyi kaynaktan göle doğru alçalır. Köprü tek birleşik prosedürel mesh (asset yok); köprü güvertesi `heightAt`'e dahildir, golem üstünden yürür.
- Sim'de `entity.y` her tick zeminden türetilir (davranışı etkilemez, çarpışma 2c'de). Kamera y'si yumuşatılır; telegraph/gölge çıkartmaları eğime oturur.

### Motor kararı ve karar kapısı
- Motor: TypeScript sürümü (Three.js + Capacitor) Aşama 20'de dondu; yeni geliştirme Godot 4'te (R19/R24, Aşama 21 deneme, 22–25 taşıma, 26 eşitlik).
- 2a adımının **en başında**, chunk sistemi tamamlanmadan önce bir stres testi sahnesi kurulur:
  - Yoğun ağaç ve çimen (açık dünyanın en kötü durumunu temsil eden yoğunluk).
  - 30'dan fazla animasyonlu düşman.
  - Sürekli chunk yükleme/kaldırma içeren bir koşu.
- FPS, Samsung Galaxy Tab S10 FE'de hem açılışta hem 10 dakika oynadıktan sonra (ısınma etkisi) ölçülür.
- Kapı (karara bağlandı): Godot 4'e geçiş kararlaştırıldı (R19); Aşama 21 denemesi ölçümle doğrular.
- Geçiş kararı en geç 4. aşamadan (köy, NPC, görev) önce verilir; sonrasında geçişin maliyeti çok artar.

#### Karar (2a, 3 Aralık 2026): Three.js'te kalınıyor
Stres testi: 32 animasyonlu düşman, efektler, çayırın ~3 katı yoğunlukta ağaç/çim, golem 2 dakika boyunca arenada koşarken optimizasyonsuz (ana thread) chunk yükleme.

| Cihaz | Kalite | Ort. FPS | En düşük (1 sn) | %1 düşük | Takılma | Chunk (ort / en uzun) |
|---|---|---|---|---|---|---|
| Tab S10 FE (Xclipse 540) | Orta | 60,1 | 48,5 | 48,1 | 3 (tek kare 220 ms) | 2,4 / 4,7 ms |
| Tab S10 FE | Düşük | 60,2 | 58,7 | 48,3 | 1 | 1,6 / 3,0 ms |
| Realme 8 (Mali-G76 MC4) | Düşük | 55,0 | 31,6 | 24,0 | 171 (%2,6) | 3,0 / 7,2 ms |
| Realme 8 | Düşük + 30 FPS sınırı | 28,2 | 24,2 | 13,6 | 1190 (kare temposu hatası) | 4,2 / 14,2 ms |

Ortak değerler: ~257 draw call, ~280–300 bin üçgen.

Sonuç: Hedef cihazda (Tab S10 FE) ölçüt rahatça sağlandı; Three.js + Capacitor ile devam. Zayıf cihaz (Realme 8) için optimizasyon listesi:
1. 30 FPS sınırında kare temposu (frame pacing) düzeltmesi.
2. Shader/materyal ön derleme (ilk görünüşteki tek seferlik takılma).
3. Düşmanlarda ortak materyal, uzak düşman animasyonunun seyreltilmesi, ekran dışı düşmanların çizilmemesi.
4. Chunk işlerinin worker havuzuna taşınması.
- Yeniden ölçüm (worker'lı sürüm 0449f13, 3 Aralık 2026): Realme 8 Düşük + 30 FPS sınırı 29,5 ort / 23,0 en düşük / 402 takılma (%11,4) KALDI; Realme 8 Düşük sınırsız 46,6 / 19,8 / 643 (%11,5) KALDI; Tab S10 FE Orta 60,1 / 53,0 / 2 takılma GEÇTİ. Worker'da geometri üretimi kullanıcı tarafından onaylandı. Chunk işi ana thread'de en fazla 1,8 ms. Realme 8 hâlâ ölçütün altında (draw call ~207, 32 düşman); zayıf cihaz iyileştirmesi sonraya.
- 2b sonrası stres dünyası aynı araziyi kullanır (tepe, yol, dere, köprü; 200×200, 3× yoğunluk) ve bot yol/köprü/tepe rotasını izler: eski sonuçlarla birebir karşılaştırılamaz, yeni ölçüm referans olur.
- "10 dakika sonra" ölçümü (ısınma) daha sonra eklenecek. Stres testi butonu her büyük adımdan sonra yeniden ölçüm için menüde kalır.

## Geliştirme aşamaları
Güncel istek listesi ve durumları: `docs/ROADMAP.md` (R1–R14). Aşağıdaki liste ilk plandır (tarihçe).
1. Yeni görsel tarz
   - 1a. Aydınlık atmosfer: gökyüzü, sıcak güneş ışığı, açık sis; düz bir test çayırı.
   - 1b. Golem, nadirlik parıltıları, efektler ve arayüzün yeni palete uyarlanması.
   - 1c. CC0 doğa asset paketlerinin seçimi ve asset hattına eklenmesi (APK boyutu raporu).
   - 1d. Rüzgarda sallanan çimen/ağaç shader'ı, su shader'ı.
2. Açık dünya temeli
   - 2a. Önce stres testi sahnesi ve FPS ölçümü (motor karar kapısı). Ardından dünya veri formatı ve chunk ızgarası; chunk yükleme/kaldırma, worker havuzu, kare bütçeli GPU yükleme, dispose, 30 FPS sınırı.
   - 2b. Arazi: hafif tepeler, yollar, dereler.
   - 2c. Simülasyonda statik çarpışma (mekânsal ızgara).
   - 2d. Köy yerleşimi. (yapıldı)
   - 2e. Ortam canlıları (kuş, kelebek) ve ses sistemi (ortam, müzik, ayrı savaş sesi ayarı).
   - 2f. Düşmana / NPC'ye dokunarak hedefleme ve Interact komutu.
3. Düşman kampları, XP ve temel kayıt
   - 3a. Kamp sistemi: kamplar, fark etme/kampa dönme, yeniden doğma. (yapıldı)
   - 3b. Simülasyonun sadece oyuncu çevresinde çalışması (uzak kamplar uyur). (yapıldı)
   - 3c. XP ve seviye sistemi, XP barı. (yapıldı)
   - 3d. Temel kayıt: konum, seviye, XP, takılı uzuvlar. (yapıldı)
4. Köy, NPC'ler, diyalog ve görev sistemi
   - 4a. NPC'ler, güvenli bölge, ünlem işaretleri.
   - 4b. Diyalog sistemi.
   - 4c. Görev sistemi, görev takibi ve günlüğü.
   - 4d. Köy ambiyansı.
5. Skill sistemi
   - 5a. Skill'lerin data'ya taşınması.
   - 5b. Skill puanı, skill ağacı ekranı, 4 aktif slot.
   - 5c. Kullanımla skill tecrübesi ve seviye atlatma.
   - 5d. Uzuvlardan gelen skill'ler.
6. Envanter ve ekonomi
   - 6a. Item instance'ları ve affix'ler.
   - 6b. Drop ve ganimet toplama. (Yapıldı: düşmanlar materyal düşürür, yerde toplama, materyal envanteri, Atölye'de craft, Tak + stat farkı; uzuv = tanım id'si, affix yok.)
   - 6c. Envanter ekranı (karşılaştırma, Tak / Sat / Parçala).
   - 6d. Para, tüccar, golem ustası.
7. Harita ve kayıt
   - 7a. Keşif sisi.
   - 7b. Mini harita ve büyük harita.
   - 7c. Tam kayıt sistemi (otomatik kayıt, buluta taşınabilir format).
8. İlk bölge bossu
   - 8a. Data-driven boss state machine altyapısı.
   - 8b. İlk boss: telegraph'lı mekanikler ve faz sistemi.
9. Yeni bölgeler ve içerik.
10. Play Store hazırlığı.

## Çalışma kuralları
- Her oturumda tek bir aşama veya alt adım üzerinde çalış.
- Küçük adımlarla ilerle, her adımdan sonra commit et.
- Her aşama sonunda: web test linki, APK linki ve kısa bir test listesi ver.
- Bu doküman değişirse güncellemeyi GDD.md'ye işle.
