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
