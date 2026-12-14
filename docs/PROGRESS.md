# İlerleme (aşama başına en çok 5 satır)

Tam geçmiş (ölçümler, teşhisler, cihaz geri bildirimleri): `docs/archive/PROGRESS-full-2026-12-09.md`
(Read engelli; gerekirse `grep -n "Aşama 11" docs/archive/...` ile aralık). Güncel durum: `docs/STATE.md`.

- **Kurulum:** Vite + TS + Three.js, Capacitor Android, CI (Pages, `[apk]` ile APK). Dokunmatik joystick + aksiyon butonları.
- **Çekirdek:** 30 Hz sabit sim, komutlar, serialize, seed'li RNG, headless test. Prosedürel taş golem (6 uzuv, nadirlik).
- **Savaş + his:** düşman AI (melee/telegraph/ranged), hasar/kritik/zırh, vuruş efektleri. Menüler, ayarlar.
- **1a–1d görsel:** pastel çayır, Kenney doğa/köy modelleri, rüzgar, gölet. Motor kararı: Three.js'te kalındı (GDD "Teknik kararlar").
- **2a–2b dünya:** açık dünya, chunk akışı (bake + worker), 300×300 arazi, yollar, dere, köprü. Arayüz düzenleme modu.
- **2c çarpışma:** `colliders.json` → statik çarpışma, ekrana sığma (`viewport.ts`), performans araçları.
- **3a kamplar:** `camps.json` (konum, yayılma, üyeler, yeniden doğma), tasma, ölüm sekansı.
- **3b uyku** (Aşama 11'de yerini aktivasyon aldı). **3c** XP/seviye (`levels.json`). **3d** sürümlü kayıt (`save.ts`).
- **2d köy:** `village.json` (35 öğe), harap/onarılmış görünüm. **Perf altyapısı:** FPS HUD, dinamik çözünürlük, `bench:tab`.
- **6b loot/craft:** yaratıklar materyal düşürür, köy Atölyesi'nde tarifle uzuv üretimi.
- **5a skill:** seviye bonusu + 4 skill. **5d köy altyapısı:** güvenli bölge, istasyonlar.
- **5e görev/NPC:** görev + diyalog + Köy Muhtarı, güvenli bölgede savaş yasağı, onarım karartması.
- **5f/5g denge + bot:** headless bot `tools/bot/` (ideal/human), takılma düzeltmesi, `docs/balance/baseline-q*.md`.
- **Aşama 9 (5h):** görev ipucu, iki satır HUD görev ilerlemesi, renkli yığınlar.
- **Aşama 10:** R8/R9/R14: pause menüsü bölmeleri, arazi haritası + kırmızı noktalar, codex, kayıt v6.
- **Doğrulama politikası:** `bench:quick` + taban kuralı (CLAUDE.md).
- **Aşama 11 (R1 kısmen):** kamp aktivasyonu (görüş 26 + marj 10, histerezis 8, en çok 32 aktif yaratık, `activation.json`),
  uyuyan kamp soyut yuva, `getMapEnemies` kamp durumundan, `?camps=N`, `?debugactive=1`. Sim anlık görüntüsü v10, kayıt v6.
  `camps=12` stres: aktif en çok 25, 60 FPS. Test 465 kontrol.
- **Aşama 12 (token disiplini):** CLAUDE.md sadeleşti, `docs/STATE.md`, `docs/CODEMAP.md` (`npm run codemap`),
  `npm run check` / `test:related`, logs/, Read engelleri, geçmiş `docs/archive/`. Davranış değişikliği yok.
- **Aşama 13 (R7, R13 altyapı):** durum sistemi (`status.json`: havada/yerde/kör, fırlatma engelde durur), 4 yeni skill
  (Yer Vuruşu, Taş Tozu, Kafa Darbesi, Deprem), alanlar `world.zones`, rank şeması + kayıt v7 `skillRanks`, anlık görüntü v11.
  Efektler: çatlak InstancedMesh + mevcut halka/koni/parçacık havuzları. `?autoskill=1`. Test 491. Bot ideal 2 seed bitiriyor.

- **Aşama 14 (R5, R6, ceset bütçesi):** ceset çizimi sınırlı (`render.json`: en çok 8, 1,2 sn; sim 2 sn aynı), efekt modunda 213→198 draw.
  Havadaki düşmanın gölgesi zeminde. Toplama düğümleri (`nodes.json`, `sim/nodes.ts`): 13 kütük/12 kaya, seed'li yerleşim + verim,
  1 sn "Topla", 150 sn yeniden oluşma, codex v2 keşif + kaynak, kayıt v8, anlık görüntü v12, harita ikonu. R6: gövde çarpıştırıcısı
  zaten vardı; kamp temizliği 8→12 u, düğüm temizliği 3,5 u, ağaç tepesi dither kesimi (ek draw yok). Test 527.

- **Aşama 15 (R2, R3, R4 kısmen):** köy durum makinesi invaded→cleared→repairing→repaired (`sim/village.ts`), 9 yağmacı bir kez (`once` kamp),
  bölge durumla açılır/kapanır, Atölye invaded'da kapalı, Q1 clear hedefi, Q2 ödülü onarım (3 aşama/180 sn, öge başına bake + yalnız köy chunk'ları
  işçide). İnsansı köylü (1 instanced draw), yangın/duman (2), DOM balonları (`bubbles.json`). Kayıt v9, anlık görüntü v13. Test 567. Bot 3,4 / 2,9 dk.

- **Aşama 16 (R4, R11, R13):** `npcs.json` (Muhtar, Demirci, Toplayıcı, Tüccar, Usta; açılış köy durumu/onarım aşaması, kapıdan yol noktalı yürüyüş,
  rol etiketi + harita ikonu; aynı köylü instanced). Altın (`loot.json` gold, hash ile, lootRng değişmez; üst sınır 99999), Tüccar (`economy.json`,
  Trade komutu, stok 300 sn), Toplayıcı tekrarlanabilir görevler (bekleme kayıtta), Usta "Yetenek Geliştir" (RankUp, `ranks[].cost`), Demirci "Üret".
  Intro (`intro.json`, bir kez + Ayarlar). Yağmacı tasması köy merkezinden 15+6 u. Kayıt v10, anlık görüntü v14. Test 620. Bot 3,5 / 2,9 dk.

- **Aşama 17 (denge + R5 ek):** düşman canı/hasarı `levels.json` enemyBalance (Sv 1 vuruş: büyücü 4,1 / haydut 5,0 / er 6,9 / savaşçı 11,8; Yer Vuruşu tek başına öldürmez),
  Doğu 3 savaşçı (+1 Batı, +1 Güneybatı), Tahta düşüşü 0,25 / 0,15. Demir madeni (8, 1,5 sn, 240 sn, benekli kaya, +1 draw), +8 kütük/kaya (41 düğüm),
  toplanamayan kaya/kütük dekoru silindi (−477 örnek). Doğma noktası köy durumuna göre (dışarıda Muhtar yanı / onarılınca kuyu yanı), kuyuda iyileşme (4 can/sn),
  HUD: altın satırı, XP yazısı kontrastı, kadraj dışı düğüm işareti kaldırıldı; NPC düğmesi role göre, Demirci doğrudan Üret. Bot toplar/kazar. Test 673. Bot 1,0 / 1,7 dk.

- **Aşama 18 (TS son aşama):** sekme çubuğu + opak pencereler, Üretim yalnız Demirci, birleşik envanter (ikon önbelleği), köprüde doğma + Muhtar eşliği, balon azaltma, kayıt v11, PORT_SPEC + altın veriler. Test 739.
- **Aşama 19 (TS hata düzeltme):** CSS tasarım değişkenleri + Arayüz boyutu, opaklık hatası kökten (özgüllük), HUD pencerede gizli, sekme ikonları+etiket, Çanta tek ızgara + canlı önizleme (ana renderer'dan 2D canvas), ana menü Devam Et/Yeni Oyun/Yükle + dokunmatik sürükleme (touch-action), kayıt yuvaları v12 + otomatik kayıt. Gerçek tarayıcı testi `npm run test:ui`.
- **Aşama 20 (TS hata düzeltme 2):** pembe golem kökü (duraklı karede flaş sıfırlanmıyordu, `hitFlash.ts`), HUD (XP çubuğu bitişik, rozet solda, altın HUD'dan kalktı, etkileşim düğmesi küçük), Phosphor duotone sekme ikonları + etiket sığdırma, yerdeki düğüm pinleri kalktı + NPC !/? küçüldü, dekor −%50 zemin / −%25 ağaç (`themes.json decorKeep`),
  Çanta yeniden düzen (büyük önizleme, metin listesi, 100 yer: uzuv 1 + malzeme türü 1, yığın sınırsız), kayıt: elle yalnız seçilen yuva (çift yuva kökü), otomatik tek yuva (köye giriş + arka plan), 5 elle yuva. Test 812, test:ui 252.
- **Aşama 22 (Godot 1/4):** `godot/` iskeleti (Mobile, statik tip, autoload Data/Loc/Save/Sim, GUT), sim çekirdeği (mulberry32 bit-bit, 30 Hz sabit adım, hareket/atılma/çarpışma/su, kamp aktivasyonu), dünya üretimi TS ile birebir (golden 32303/0), render (arazi akışı, MultiMesh dekor, su/köprü, sis), golem + joystick + atılma, dil CSV (en/tr).
  `tools/sync-data`, `tools/godot-check`, `tools/dev/world-golden.ts`, CI `godot-android.yml` (`godot-dev-latest`). Bench Orta 32 düşman: 60 / %1 60, CPU 2,9 ms, GPU 2,9 ms, 41 draw. Godot test 22, TS 812 (değişmedi).

## Bekleyen cihaz testleri (TS, STATE.md'den taşındı)
3c/3d kayıt ve XP · 2d köy düzeni · 5a skill · 6b drop/tarif · 5d Atölye · 5e Muhtar/görev · 5g köy yürüyüşü · 5h ipucu ·
Aşama 10 (geri hareketi, harita yakınlaştırma) · Aşama 11 (kamp belirme, kovalayan dönüşü, `?debugactive=1`, `?camps=12`) ·
Aşama 13 (skill hissi, havada/yerde/kör görünümü, çatlak/toz/koni efektleri, yeni ikonlar) ·
Aşama 14 (Topla + halka, düğüm işareti/tonu, tükenme/yeniden oluşma, harita ikonu, ağaç tepesi kesimi, ceset kaybolması, havadaki gölge) ·
Aşama 15 (yangın/duman görünümü, köylü modeli, balon konumu/okunurluğu, Muhtar yürüyüşü, aşamalı onarımda takılma, eski kayıt açılışı) ·
Aşama 16 (NPC renk/ölçek, rol etiketi, harita ikonu, Ticaret/Yetenek Geliştir/intro pencereleri ve dokunma hedefleri, altın yığını rengi) ·
Aşama 17 (demir madeni beneği, XP yazısı/altın satırı, doğma noktası, kuyu "+", Üret tek dokunuş, savaş zorluğu) · Aşama 18–20.
- **Aşama 22.1 (Godot düzeltme):** kontroller CanvasLayer altında boyut 0 (çapa çözülmüyor) → ekran dışı çizim + dokunuş yakalanmıyordu: viewport boyutu. Renk: vertex renkleri lineer sayılıyordu (soluk/sarımsı) → sRGB, ACES, three.js /π ışık, TS su/yol renkleri.
  `tools/device-smoke` (cihazda swipe/tap, kontrol dikdörtgenleri + hareket) doğrulama adımına eklendi (STAGE_TEMPLATE). Godot test 24.
- **Aşama 23 (Godot taşıma 2/4):** savaş/AI/skill/durum/loot/XP/toplama/kuyu/ölüm sim'de TS ile aynı (golden `combat.json` 2785/0; dünya 32303/0). Port bayrakları `data/port/sim.json` (campKeepHp, dropWhenFull = §8 düzeltmesi, groundGrid, köy bayrağı).
  Render: EnemyView arayüzü (yer tutucu, 23.5'te değişir), efekt/ganimet, HUD (HP + XP, Yer N/100), hasar sayıları, Vur/skill/Topla düğmeleri. Yerel export test anahtarıyla.
  Bench dövüş 64 düşman: 60 FPS, sim 4,35 ms/adım (12,0'dan: zemin y ızgarası, paketli ayırma, mermi hedef listesi). device-smoke kampa yürür + vurur. Godot test 48, TS 812.
- **Aşama 23.5 (sanat yönü):** CC0 varlıklar (Poly Haven arazi/kaya/ağaç/çalı, KayKit ev + iskelet), `CREDITS` kuralı CC0 + CC BY. Tema sistemi A Kenshi / B Wartales / C karışım (`data/themes`, ArtDirector, debug düğmesi). Düşman çizimi 3 uygulama ölçüldü: VAT (kemik dokusu + MultiMesh) varsayılan; kendi prosedürel iskelet (`tools/art/make_skeleton.gd`, 2056 üçgen, 10 klip) ve kaya parçalı golem (`make_golem.gd`).
  Perf: yeni görünüm tam ekranda GPU 24,5 ms → arazi katman atlama + Orta ön ayarı (MSAA yok, ölçek 0,75, arazi detay 0) 8,9 ms. 64 düşman VAT kendi: 57,6 / %1 35,6 (bütçe 58 / 45 tutmadı; yer tutucu da 43). Görüntüler `docs/art/stage-23.5/`. Godot test 51.
- **Aşama 23.6 (karanlık fantezi, seçenekli):** `docs/ART_DIRECTION.md` (corruption; Bone Lord/Bone Legion GDD'de). Hazır varlıklar (KayKit, Poly Haven) kaldırıldı: assets 18,4 → 4,4 MB, APK 44 → 33 MB; hepsi `tools/art/` ile seed'li üretim (`make-all`).
  Yol dokusu kök nedeni: koddan atanan dokular mipmap'siz/sıkıştırmasız içe aktarılıyordu (importer_defaults + anizotropik + düşük frekanslı doku + yumuşak kenar). 3 stil S1 orman / S2 kül / S3 gotik harabe + corruption; 9 aile × V1–V3 (golem, iskelet, köylü, ev, köprü, ağaç, kaya/harabe, çit/kapı/kuyu/meşale, uzuv).
  Kare dengesi: sim adımı çizimle eşzamanlı WorkerThreadPool'da; 64 düşman %1 low 56,9 → 60,0 (3 stil 60/60). Seçim sayfası `docs/art/stage-23.6/README.md` (seçim boş). Godot test 51, golden'lar aynı.
- **Aşama 23.7 (ışık/VFX/düşman çeşitliliği, doğrudan loot):** S3 kilitli. Golemin mavi ışığı ve enerji parçacıkları kalktı (`energyOn` kapalı). Loot yerde görünmez (`lootMode` direct): doğrudan envantere, bildirim, dolu → bekleyen kuyruk (50), `SaveModel`; golden 2785/0 aynı.
  Işık kurguları L1/L2/L3 (gölgesiz OmniLight havuzu 6/3/8, additive zemin parıltısı, kamp ateşi), GPU VFX (2 MultiMesh halka, yetenekler/vuruş/ölüm/ateş/sis/zerre). Modüler iskelet üreteci: 4 tür × V1–V3 (kampta seed'li karışık, görünüm başına VAT MultiMesh) + 5 gelecek tür model sayfası.
  İş parçacığı: erişim denetimi, `Sim.settle`, kayıt adım bitince; olay dizisi her tick yeni (yayımlanmış dizi temizleniyordu), start_new kuyruğu sıfırlar; `tools/sim-thread-stress` 18000 tick, iki seed, hash eşit.
  Bench 64 düşman: L1/L2/L3 59,9 / %1 49,4 / 54,6 / 47,1, draw 188/190/154. Seçim `docs/art/stage-23.7/README.md`. Godot test 59.
- **Aşama 23.8 (tek görünüm, gece-gündüz, performans):** seçim tablosu kalktı. Tek tema `world.json` (S1/S2/S3, L1–L3, varyantlar silindi), tek model ailesi, tek zemin seti; yeni yol (toprak, seyrek çakıl, tekerlek izi, otlu orta şerit, yumuşak kenar); `tools/map-audit` sorun yok. Düşman tür başına 1–2 görünüm, ortak palet.
  Gece-gündüz (`render/day_night.gd`, 24 dk, 17:00 başlar, kayıtta saat): güneş/ay, PCF, gök gölgelendiricisi, glow, ACES, bulut gölgesi, huzme/lens kartı, rim, okunabilirlik tabanı. Parlaklık (luma) gündüz 84–89, gece 32–39 (önce 5,7). Nokta ışık yalnız kamp ateşi + yanan harabe.
  Golem V1 taş yüz (kaş, göz oyuğu, çene). Basılı tutma (Vur/Atıl/skill; device-smoke 12 vuruş / 3 atılma). HUD'dan altın kalktı.
  Yürüyüş bench'i (`tools/walkthrough`): kök neden başlangıç pipeline derlemesi + köyde VAT pişirme (118–150 ms) → yükleme ekranı/ön ısıtma; gündüz 60,0 / %1 59,2, gece 60,0 / 58,9, ilk 30 sn 0 takılma (`docs/perf/godot-s23.8.md`). Godot test 67.
- **Aşama 23.9 (görsel + savaş hissi):** huzme kartı/sis paneli/lens kalktı; ışık yönü 0,75° adım (gölge kararlı), smoothstep saat geçişi, glow HDR 1,25; gece luma 57–68, alacakaranlık 65–74, gündüz 91–115 (önce 32–39 / 24–45 / 68–89).
  VFX: depth fade, HDR kıvılcım/kor, mermi izi, kemik parçaları, alev titremesi. Golem mat/kirli/yosunlu. Savaş hissi (CombatFeel): hit-stop, sarsıntı, 3'lü zincir, sendeleme/devrilme/çökme, telegraph; sim aynı (golden 2785/0, 32303/0).
  İskelet 4 × 8 görünüm (slot sistemi; 64 düşman draw 188 → 240, 59,7 FPS / %1 53,5), köylü 6 görünüm, kuru ağaç ailesi + iğne yapraklı. Yürüyüş gündüz 60,0 / %1 58,4, gece 60,0 / 59,1, draw ~204. Godot test 69.
- **Aşama 24 (Godot UI):** sekme çubuğu (joystick ile sağ düğmeler arasında, 3 oran × 3 boyutta çakışmasız), opak tam ekran pencereler (sim duraklar, HUD gizli), Çanta (önizleme + 6 slot + stat, metin listesi, Tak/Çıkar = sim komutu, bekleyen + Hepsini al), Harita (keşif), Görevler, Kodeks, Yetenekler, Duraklat, Ayarlar (boyut/kalite/sarsıntı/dil/FPS/Hakkında), ana menü (golem önizleme).
  Kayıt şema 2: 1 oto (köy girişi 120 sn, arka plan) + 5 elle, özet, Devam = en yeni, silme onayı, şema 1 açılır; yükleme = sahne yeniden yükleme + pre-warm. Godot test 89; device-smoke: Çanta Tak/Çıkar + kaydet → yeniden başlat → Devam aynı ilerleme. Yürüyüş 60,0 / %1 58,9 (gündüz), 58,8 (gece).
- **Aşama 25 (Godot köy/NPC/ekonomi/görev + haritadan hareket + ikonlar):** köy durumları + yağmacılar + kademeli onarım + yangın sönmesi, Muhtar eşliği, 5 NPC (görünüm/diyalog/balon), Tüccar/Demirci/Usta/Toplayıcı pencereleri, görev izleyici + Görevler penceresi, Kodeks TS kuralları, kayıt şeması 3. Harita: dokun → A* rota → Go (köprü/ev/ağaç etrafı, joystick/düşman durdurur). Elle çizilmiş sekme ikonları, Phosphor Godot'tan kalktı.
  Godot test 122+; economy golden birebir; device-smoke köy akışı (Orin Q1, Tüccar satışı, harita yürüyüşü) OK; yürüyüş gündüz/gece 60,0 FPS (%1 56,7/56,8). Metinler yalnız İngilizce (Türkçe donduruldu).
- **Aşama 26 (küçük düzeltmeler + eşitlik + TS kapanışı; taşıma tamam):** Orin köye girerken 11 u aşıp dönmüyordu (kök neden: npcs.json elder path noktaları yerinin ötesinde) → path [], NPC rota testi. HUD Slots kalktı; joystick ×0,14, sağ düğmeler ×0,093; Arayüz boyutu HUD'u da ölçekler (3 oran × %80/100/120 çakışmasız). Yeni Çanta ikonu.
  Eşitlik: denetim PORT_SPEC §9 (4 eksik tamamlandı: görev ipuçları, seviye duyurusu, açılış anlatısı, haritada düğümler; 6 bilinçli sapma). TS ideal botu Godot'ta seed 1/2 bit düzeyinde eşit (ilk fark: kayma yardımında NPC gövdeleri). sim-thread-stress tek satır özet + çıkış kodu.
  Kapanış: `legacy-ts/` + etiket `ts-final`, TS iş akışları ve GitHub Pages kapalı, veri sahipliği `godot/data`, `tools/codemap.mjs` Godot'a özgü. Godot test 124.
- **Aşama 27 (görsel yeniden yapım + oyun içi diyalog + arayüz kaplaması):** ışık havuzları (mangal/meşale/fener, 8 gölgesiz ışık, öncelik; gece ay + ortam yeniden), uçurum/sırt/kanyon/şelale (sim `is_solid`), taş döşeli yol, props 20 model (gotik harabe, kamp, Legion sancağı salınımlı, bozulmuş kule, güz ağaçları), golem zincirli/iri/mat (parlama: albedo ×1,45 + fresnel rim emisyonu + göz/enerji), menü = oyun malzemesi.
  Diyalog altta yarı saydam panel (daktilo, dokun → tamamla, kamera NPC'ye yaklaşır, dünya görünür, sim durur); UI taş/demir 9-slice + bakır süs, taş halka + rün düğmeler, sekme yarım boy. World golden Godot'tan yeniden alındı (32303/0), bot eşitliği korundu. Godot test 125.
  Yürüyüş gündüz 60,0 / %1 57,1, gece 60,0 / 58,2; bench 64: 58,8 / %1 34,2 (26: 59,8 / 40,2), GPU 12,4 ms. Görüntüler `docs/art/stage-27/`.
- **Aşama 28 (PBR hattı pilotu + düzeltmeler):** `tools/art/make-pbr` (Blender + numpy, seed'li, önbellekli): 7 aile dokusu 1024 (albedo/normal/ORM), pilotlar harabe duvarı/kemer (2,4–4,1k üçgen), araba (3,1k, trim sheet), uçurum kayaları (0,3–1,5k), golem (39 blok, 1,6k üçgen, kendi UV atlası + normal/AO/ton bake 1024, zincir yok, ~190 sn); tek malzeme/aile.
  Güz ağaçları/çalısı, sarı koni alev, koyu koni ot kümeleri kalktı (kuru ot + funda, yumuşak alev). Arayüz boyutu ekrana sığar (`UiTheme.fit_scale`; 2400×1080 %120 → %110), test 5 ekran × 3 boyut tüm pencereler 0 taşma.
  Perf: pişmiş arazi gürültüsü, props hücreleri, sim tahmini; bench 64 GPU 11,9 → 10,1 ms, %1 düşük 31–36 (hedef 40 tutmadı). Kamp/kapı çarpıştırıcıları, bot golden yeniden (seed 2: 1,81 → 2,44 dk).
  Godot test 130; yürüyüş gündüz 60,0 / %1 57,4, gece 60,0 / 54,9; stres 88/88 eşit. Görüntüler `docs/art/stage-28/`.
- **Aşama 29 (görsel standart + zemin/uçurum/kaya + kamera + kalıntılar):** `docs/VISUAL_STANDARD.md` (70 satır, ölçülebilir kurallar), `docs/art/ASSET_AUDIT.md` (50 kalem; 30 yapılar, 31 props + golem, 32 ağaçlar, 33 karakterler; ses 34'e).
  Zemin 8 yapılı katman (Blender, dizi doku), köşe ağırlıkları, 2 katman yükseklik karışımı, stokastik döşeme, birikinti, kameraya yakın taş/ot/yaprak/dal örtüsü; dik yüzde triplanar tabakalı kaya, köşeli kaya modelleri.
  Kamera perspektif FOV 28 / 30°, mesafe sisi, golemi örten ağaç/ev dither'ı (yalnız onlarda: her malzemede discard 2,4 ms + %1 düşük 23,5'e mal oluyordu). Parlama nötr, uyarı ince kenar, sayılar birleşik, debug satırı kapalı, şelale perdesi, açık albedo tavanı.
  Godot test 130 + goldenlar; device-smoke OK (ön ısıtmayı bekler, joystick pitch'i kameradan); yürüyüş gündüz 60,0 / %1 55,6, gece 60,0 / 56,7; bench 64: 57,8 FPS / %1 33,0, GPU 11,5 ms. Görüntüler `docs/art/stage-29/`.
- **Aşama 30 (arayüz düzeltmeleri + düzenleyici + zemin geçişleri + su):** tek ölçü tablosu + UiLayout; sekme düğmeleri yetenek düğmesi boyunda; %100 = ekrana sığan yerleşim, kaydırıcı %80..sığan üst sınır (tablet %105, telefon %110), Ayarlar tek sayı; ölçek her öğede (5 ekran × 3 ölçek öğe başına test). Joystick içeri + yukarı.
  Arayüz düzenleyici: sürükle (ızgara, ekran içi, çakışma reddi), öğe boyutu, Varsayılana dön, kayıt (cihaz/ekran başına). Zemin 9 katman: yeşil çimen → seyrek çimen → kuru ot → toprak zinciri, yeşillik ıslak/çukur/gölgede, çorak yol/kamp/köy/sırtta; örtü aynı geçişi izler.
  Su shader'ı: akış dalgası, kırık yumuşak parlama (şerit yok), derinlik rengi, yumuşak kıyı + ıslak toprak şevi. Atmosfer ilkesi belgelendi; ROADMAP 31 karakterler … 35 ses. device-shot odak kontrolü; CLAUDE.md ilerleme kaydı kuralı.
  Godot test 132 + goldenlar; device-smoke OK; yürüyüş gündüz 60,0 / %1 55,2, gece 60,0 / 56,3. Görüntüler `docs/art/stage-30/`.
- **Aşama 30.5+31 (varlık kuralı + CC0 kütüphane + biyom + ışık/render):** 27 CC0 fotogrametri malzemesi (Poly Haven, ambientCG; fetch.sh +
  sha256, Blender process.py renk düzeltmesi), veri odaklı biyomlar (biomes.json; ekolojik alanlar, 12 katman yükseklik karışımı, makro nem tonu, temas AO;
  kar/bataklık/kül tanımlı, yerleşmedi). Renderer: Forward+ 41,6 / %1 29 → Mobile. AgX, gök ortam/yansıma, LUT (sıcak vurgu korumalı), ay ≥ 28°.
  Yüksek kademe ölçümle yeniden tanımlandı (eski 21 FPS → 59,8 / %1 48,3). Görüntüler `docs/art/stage-30.5-31/`. Referans görseller tablette bulunamadı.
- **Aşama 31.1 (referansa göre atmosfer + zemin + performans):** ref1 ölçümü (`tools/art/ref-stats`): gündüz p50 0,282 → 0,189 (ref 0,160), doygunluk
  0,085 → 0,186 (0,20), uzak plan 0,312 → 0,200 (0,194); gece/alacakaranlık maviden nötre. Yer sisi örtüsü, kül/böcek parçacıkları, zemin hafif normal + makro + patika,
  öbekli örtü. Orta/Yüksek ölçek 0,70: Düşük 60/58, Orta 60/59 (gece 48), Yüksek 60/46. APK biyom dizileri −23 MB, PSS 986 → 870 MB. Gök shader'ı yapılmadı. ARA EK: gece nötr gri, sıcak ışık havuzu (parıltı boyutu değil alfa), gölge tabanı, döşeme 8 yön + taş tonu.
- **Aşama 32 pilot (zemini kökten, köprü + kamplar; onay bekliyor):** C üretici + hidrolik/termal erozyon → `data/terrain/height.bin` (sim bilineer, yürünebilir maske aynı,
  world golden yalnız y), 0,5 m pişmiş splat (3 katman + yükseklik geçişi, gürültü renkleri kalktı), gömük yol + yön UV + yakında gerçek taş, Poly Haven CC0
  fotoğraf kartları, doğal kaya ailesi; dağılım/taş/kaya yalnız pilotta. 31.1 kalanları: soğuk alacakaranlık, sis tutamı, geniş ateş havuzu.
  Perf (31.1 kontrol 59,9): Düşük 60, Orta 57,2 (pilot 59-60, köy 48-50), Yüksek 51,2, 10 dk 53/31,5 takılmasız. 0,5 m ağ bütçeye sığmadı (1 m).
- **Windows taşıma (2026-12-14, grafik yok):** `tools/setup-env.sh` Windows'u algılar → `setup-env-windows.sh` (Godot 4.7.2 + JDK 17 C:\Tools, SDK 35.0.1/android-35, Blender 5.3.1, jq, gh).
  godot-check/export/map-audit/stress Git Bash'te çalışır; `tools/art/pc-shot` (debug `--capture`) PC kareleri `docs/art/pc-baseline/`; `tools/blender/export_glb_example.py`; AGENTS.md. Cihaz testleri beklemede.
- **Aşama 32.0 hazırlık (2026-12-14, görünüm değişmedi):** kurallar `docs/stages/stage-32-rules.md`; Düşük 3B ölçek 0,55 (2666×1200 mantıksal boyuttu, çizim 2400×1080), Realme 8 Düşük 9,7 → 12,7 FPS;
  w64devkit gcc + bake x86'da `-mfma` (tablet çıktısına 1 ulp); ref envanteri (ref5–9 PC'de yok); pc-shot 5 nokta × 3 saat × oyun/yakın + köy akşam/kamp öğle, debug `--invulnerable`; başlangıç kareleri `docs/art/stage-32/start/`.
- **32.1 hatalar + parlaklık (2026-12-14):** arazide lite normal kalktı (kare ızgara), pikselde 2 katman, ton çekme, karo ×1,6; Düşük ucuz arazi yolu (pişmiş renk + tek detay, `low.bin`); ot kümeleri; kamp alanı gürültülü kenar; yer sisi açık bölgesi yumuşak, öğle sisi 0; fener ışığı zayıflaması 1,4 + gauss parıltı; gündüz p50 0,13 → 0,26, alacakaranlık mavi değil. Realme Düşük 12,7 → 30,1 FPS. `walkthrough --diag-at X,Z`.
- **32.2 zemin doku adayları (2026-12-14, haritaya uygulanmadı):** 5 tür × 6 CC0 aday (2K repo dışında `golem-cache/cand`, taslak `tools/assets/candidates-32.2.json`), tek ortak renk düzeltmesi (`tools/assets/candidates.py`); debug deneme alanı `--ground-trial` (`tools/art/ground-trial`), 163 kare + K-1/K-2, sayfa `docs/art/stage-32/candidates/README.md`.
  Öneri Z1 A/B, Z2 C/B (fiziksel karo ~2-2,6 m, 7 m taşı büyütüyor), Z3 E/B, Z4 E/A, Z5 A/D (çamur tonu 32.5'te). Realme deneme alanı Düşük ucuz yol 53,8 FPS. Ara adım: `--capture-size` (çekim ekrandan bağımsız 1680×1050).
- 32.2.1: seçimler sources.json (ground32) + zemin kuralları + 32.5 notları; fiziksel ölçek tablosu (32.1 karoları ×1.5-2.7 büyütüyor); Z6 6 aday (öneri E/D); K-3/K-4 ve doğal deneme alanı (kabartı, kıvrımlı yol, fener, kamera B); Realme 8 Düşük 56 FPS; sayfa `docs/art/stage-32/candidates-2/`.
  Kapanış: Z6-E seçildi (seçim onayı, genel kalite onayı değil); yosun kuralları, kamera C notu, N-4 ortak karşılaştırma sahnesi (`tools/art/n4-compare`), 32.5 kritik notları; 32.3 planı `docs/stages/stage-32.3-plan.md` (onay bekliyor).
- 32.3a doğal örtü adayları (2026-12-14, haritaya uygulanmadı): G1-G7 CC0 adaylar, atlas 4×4 + `_cell_uv`, `cover.json` + `CoverScatter` (deterministik küme), N-4 V0-V3 A/B, Düşük L0-L2, ölçüm (görünürlük, overdraw, atlas belleği, solma, yürüyüş). Sayfa `docs/art/stage-32/cover/README.md`.
  Öneri V2, Orta solma 12-20 m, kısa ot payı ~%40 + ton sınırı; Düşük şimdilik L0 (Realme 8'de L1/L2 maliyetsiz ama seçilmiyor). PC örtü eki V2 +0,09 ms. Kullanıcı seçimi bekleniyor.
- 32.3b-1 örtü revizyonu (2026-12-14, haritaya uygulanmadı): seçimler G1-G7 kayıtlı, R1 atlası/yapılandırması (karışım, renk, kümelenme), shader mip_alpha + tuft_fade (varsayılan kapalı), R0/R1/R2 PC ölçümü + N-4 kareleri, Realme 8 L0/L1-R + içe aktarılmış ETC2 (GPU'da doğrulandı), takılma = test aracı ekran görüntüsü. Öneri Orta R1, Yüksek R1 15-24 m, Düşük L0. Sayfa `docs/art/stage-32/cover-revision/README.md`.
- 32.3b-2 üretim örtüsü (2026-12-15): R1 tüm haritada (Orta 12-20, Yüksek 15-24 m, tutam solması), üretim atlası 16 hücre (G2-E/G4-B yok, ETC2 cihazda doğrulandı), zemin katmanı → Z1-Z6 eşlemesi veride, R2 saklı. PC Orta +0,22 ms GPU (bütçe içi), Realme 8 Düşük korundu (29,6), Orta 8,2 (tanı). LB pişirilmiş örtü maliyetsiz ama köyde lekeli, varsayılan L0. walkthrough `--move-mix` + bellek örnekleri; 10 dk sabit. Sayfa `docs/art/stage-32/cover-production/README.md`.
