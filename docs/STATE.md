# Durum (yeni oturum yalnız CLAUDE.md + bu dosya + ilgili ROADMAP satırını okur)

Son güncelleme: 2026-12-11 · son aşama: 23 (Godot taşıma 2/4: AI, savaş, skill/durum, loot, XP, kuyu, ölüm; combat golden) · 22.1 (kontroller + renk, `tools/device-smoke`) · 22 (Godot iskeleti + sim çekirdeği + dünya, taşımanın 1/4'ü) · önceki: 21 (Godot denemesi: **GO**, varyant A, `docs/perf/godot-spike.md`) · 20 ve öncesi TypeScript (dondu) · her aşama sonunda güncelle (en çok 60 satır).

## Godot (godot/, Aşama 22–23; ayrıntı CODEMAP "Godot", PORT_SPEC §1 durum sütunu)
- Godot 4.7.2 Mobile, GDScript statik tip (untyped = hata), autoload Data/Loc/Save/Sim, `sim/` saf (RefCounted), `render/`, `ui/`, `tests/` (GUT 9.7.1, MIT). Paket com.golemarchitect.godot.
- Sim: mulberry32 bit-bit (10k golden), 30 Hz sabit adım (en çok 5 adım, alpha), hareket/atılma/ayrışma/çarpışma (statik ızgara, su geçilmez, kayma yardımı), kamp aktivasyonu (36/44 u, 32 üst sınır, uyuyan kamp).
- Savaş (23): `combat.gd` (hasar/zırh/kritik/varyans, temel saldırı, 4 skill × rank, mermi), `status_sys.gd` (havada/yerde/kör, alanlar), `enemy_ai.gd` (bekle/kovala/saldır/dön, tasma 20 = camps.json, `ai.thinkTicks` 1 = TS), `loot.gd` (düşüş, altın, 100 yer, yerde 24), `progress_sys.gd` (XP/seviye, Topla + yeniden büyüme, kuyu), ölüm → 4 sn → doğma (köprü / köy onarılınca kuyu, bayrak). Golden `docs/golden/combat.json` (`npx tsx tools/dev/combat-golden.ts`) 2785 eşleşen / 0. Port bayrakları `godot/data/port/sim.json` (TS kod sabitleri + sapmalar): `campKeepHp`, `dropWhenFull` (dolu envanterde yeni tür/uzuv yere düşer, PORT_SPEC §8 düzeltildi), `groundGrid` (y yalnız çizim, 1 u ızgara), `villageState`/`villageRepaired` (Aşama 25'e dek).
- Dünya: arazi/nehir/köprü/yol/gölet, dekor (decorKeep), köy (harap görünüm), düğümler, kamp yuvaları, NPC/kuyu/doğma TS ile birebir: golden `docs/golden/world.json` (`npx tsx tools/dev/world-golden.ts`) 32303 eşleşen / 0.
- Render: arazi parçaları iş parçacığında (16 u, yükleme bütçesi), dekor MultiMesh blok×tür (visibility range), su/köprü, prosedürel düz renkli modeller, izometrik ortografik kamera, derinlik sisi. Renk: vertex renkleri sRGB, ACES + tema pozlaması, ışık = three.js yoğunluğu/π (TS ile ±5/255). Joystick/atılma CanvasLayer altında viewport boyutlu (22.1). Aşama 23: `render/enemy_view.gd` = düşman çizim arayüzü (sync(world, alpha, dt) + on_events; tür başına tek mesh yer tutucu, durumlar dönüşüm/renk, ceset ≤ 8, HP çubukları, mermiler; 23.5'te iskelet/VAT ile değişir), `combat_fx.gd` (alan/koni diskleri, yerdeki ganimet), `ui/hud.gd` (HP + bitişik XP, Sv rozeti, Yer N/100), `ui/damage_numbers.gd` (havuz 32), düğmeler Vur/Atıl/4 skill/Topla (çoklu dokunma, Sv rozeti, bekleme halkası). Açılır pencere başlığı üstü örter: HUD üst boşluğu ≥ %9. Dil: `data/loc/strings.csv` (en varsayılan, tr), `tr()`.
- Veri: `src/data` tek kaynak → `tools/sync-data` → `godot/data` (test + CI bayatlık kontrolü); Aşama 26'da sahiplik godot/data'ya geçer.
- Komut: `tools/godot-check [--export|--install|--bench SEC N[,N]]` (dövüş benchmark'ı, sistem başına ms), `tools/device-smoke` (kampa yürü, Vur + Yer Vuruşu, hasar + HP düşüşü); yerel export ve CI aynı test anahtarı (`android/keystores/test.jks`). Godot test 48. Bench (23, dövüş, Orta, 30 sn): 32 düşman 60 / %1 56,8, sim 2,6 ms/adım (AI 0,59); 64: 60 / 59,6, sim 4,35 (AI 0,98; bütçe 4, +0,35), GPU 3,2 ms, 134 draw, 34k üçgen; 128: 60 / 51,1, sim 7,4 (`docs/perf/godot-s23.md`).

## Güncel durum (TypeScript, dondu)
- Açık dünya çayır (300×300), tek köy, 3 kamp, görev zinciri (Köy Muhtarı), loot → craft → Tak, XP/seviye. Dünya akışı (R1): kamp yalnız golemin 36 u'sunda aktif (çıkış 44 u), en çok 32 aktif yaratık; uyuyan kamp soyut.
- NPC'ler (R4, `npcs.json`): düğme yazısı rolden (`roles[].prompt`: Üret / Ticaret / Yetenek Geliştir / Konuş), Demirci `direct` (ilk dokunuşta Atölye). Muhtar (hep), Demirci (cleared), Toplayıcı (onarım aşama 1), Tüccar (aşama 2), Usta (repaired).
  Açılış sim'de (`npcUnlocked`, aşama olayında `syncVillages`); kapıdan `path` yol noktalarıyla yürür (evlerden geçmez, test). Yakında DOM rol etiketi, haritada rol ikonu.
- Altın (`sim/economy.ts`): her öldürmede yığın (`loot.json` gold; miktar/saçılma hash, lootRng değişmez), üst sınır 99999, görev ödülü.
  Tüccar: `economy.json` satış fiyatı, alış = ceil(×2,5), sınırlı stok, 300 sn dolum (`world.shops`, kayda girmez); `Trade` komutu.
  Toplayıcı: tekrarlanabilir `gather_wood`/`gather_stone` (deliver → altın + XP, bekleme `QuestLog.cd`). Usta: `RankUp` (`ranks[].cost`, seviye şartı). Intro (R11, `intro.json` 3 yer tutucu sayfa): yeni oyunda bir kez (Geç/İleri), `introSeen` kayıtta, Ayarlar → "Girişi yeniden izle". Yağmacı tasması köy merkezinden 15+6 u.
- Köy durum makinesi (R2/R3, `sim/village.ts`, `villages.json`): invaded (9 yağmacı = bir kez oluşan kamp `raid_start`, güvenli bölge kapalı,
  yangın, Atölye kapalı, Muhtar dışarıda, ölünce dışarıda doğar) → cleared (bölge açık, yangın 90 sn'de söner, 6 köylü kapıdan çıkar)
  → repairing (Q2 ödülü; 3 aşama / 180 sn, yalnız köy chunk'ları işçide yeniden kurulur) → repaired. Q1 "Köyü kurtar" = clear hedefi.
- Köylüler: prosedürel insansı, tek InstancedMesh (+1 draw). Yangın/duman 2 instanced (+2, sönünce 0). Balonlar DOM (`bubbles.json`, en çok 4). R6: ağaç gövdeleri çarpıştırıcı, kamp temizliği spread + 12 u, ağaç tepesi dither kesimi (`render.json` canopyCut). Ceset çizimi en çok 8, 1,2 sn.
- Skill'ler (R7): Yer Vuruşu / Taş Tozu / Kafa Darbesi / Deprem (Sv 1/5/10/15), durumlar havada/yerde/kör (`status.json`), alanlar `world.zones`. Rank yükseltme Usta'da (R13).
- Aşama 18: TS dondu. Sekme çubuğu alt orta (`ui/tabBar.ts`, ≥48 dp, joystick/skill'e binmez, test). Pause: Devam/Ayarlar/Kaydet/Çık. Üretim yalnız Demirci. Envanter+Golem tek pencere (`inventoryView.ts`; `render/LimbIcons.ts` yalnız 6 takılı slot ikonu, malzeme glifleri, Tak/Çıkar yalnız ana menüde). Doğma: köprü (`outsideSpawn`), yeni oyunda Muhtar eşliği (`villages.json` escort, `escortSystem`, bayraklar escort_pending/go/done); balonlar ilk görüşte bir kez + nadir ambiyans (≥240 sn, `BubbleDirector`). Kayıt v11 (`story`). `docs/PORT_SPEC.md`, `docs/golden/` (`npx tsx tools/dev/golden.ts`, test golden).
- Aşama 20: golem flaşı (`render/golem/hitFlash.ts`): dt=0 karesinde (diyalog/pencere) sıfırlanır (kök neden: duraklı karede sayaç düşmüyor, pembe-kırmızı emissive takılıyordu). HUD: XP çubuğu can çubuğunun altında bitişik/aynı boyut, turuncu; altın yalnız Çanta'da; etkileşim düğmesi küçük, sekme çubuğunun üstünde. Sekme/pencere şeridi: Phosphor duotone SVG (`src/assets/icons/phosphor/` → `npm run icons` → `ui/phosphorIcons.ts`, MIT, `docs/LICENSE-phosphor-icons.txt`, Ayarlar → Hakkında/Atıflar), etiket konteyner birimiyle küçülür. Dünya işaretçisi: yalnız NPC başı !/? (30 px); düğüm pinleri kalktı. Dekor: `themes.json decorKeep` (zemin 0,5 / ağaç 0,75, eşit aralıklı seyreltme, rng akışı aynı). Çanta: büyük önizleme + 6 slot altta + dar stat sütunu; sağda metin listesi (≥44 px satır), altta sabit detay şeridi, "Yer N/100" + Altın. Envanter: `loot.json inventorySlots` 100 (uzuv 1 + malzeme türü 1, yığın sınırsız; `sim/inventory.ts` slotsUsed/canTakeMaterial; eski kayıt yığınları korunur, kayıt v12 aynı). Kayıt: elle `saveManual` yalnız seçilen yuva (eski hata: ikinci yuva = otomatik de yazılıyordu), otomatik tek yuva: köye giriş (`villageCooldownSec` 120) + arka plan, 60 sn/olay yok; 5 elle yuva.
- Aşama 19: CSS tokenlar (`:root`, Ayarlar'da Arayüz boyutu %80–120), opak tam ekran pencereler (HUD gizli), ana menü Devam Et/Yeni Oyun/Yükle, kayıt yuvaları `save/slots.ts`, önizleme `render/offscreen.ts` (ikinci WebGL bağlamı yok), `npm run test:ui` gerçek tarayıcı denetimi.
- Aşama 17: doğma noktası (yeni oyun + ölüm) `villages.json` outsideSpawn (repaired değilken, Muhtar yanı) / insideSpawn (repaired, kuyu yanı); `safeZoneFrom` (varsayılan cleared).
  Kuyu (`well`): cleared+ köyde 3 u içinde 4 can/sn (= Sv 1 başlangıç maks. can / 30 sn, mutlak), hasarda 2 sn durur, yeşil "+" (`wellSystem`).
  Düşman dengesi `levels.json` enemyBalance (can çarpanı tür başına, büyücü hasarı ×1,334). Sv 1 temel saldırı: büyücü 4,1 / haydut 5,0 / er 6,9 / savaşçı 11,8 vuruş.
- Toplama (R5): 41 düğüm (17 kütük → Tahta 2-4, 16 kaya → Taş 2-3, 8 demir madeni → Demir Hurdası 1-2, 1,5 sn / 240 sn), "Topla" 1 sn, 150 sn yeniden oluşma (`nodes.json` placement.extra grupları, n0–n24 sabit).
  Toplanamayan kaya/kütük dekoru yok (yol sonu kapıları ve köy yol taşları hariç). Keşif (15 u) codex v2'de, haritada ikon; tükenme kayda girmez. İpucu satırı düğüm türünü de yazar ("…; Kaya").
- Kayıt v12 (v1–v11 açılır; Aşama 20'de biçim aynı), anlık görüntü v14. Test 812 (`npm run check`), test:ui 252. Perf tabanı (bench:quick, Orta, DR kapalı, 32 düşman, Aşama 20, 1 koşu, dekor seyreltmeli): 60,0 FPS / %1 low 44,8 / 172 draw / 220k (`docs/perf/tab-s10-fe-2026-12-09-quick-s20.md`; Aşama 17: 59,9 / 44,6 / 173 / 245k).

## Tamamlanan aşamalar (ayrıntı `docs/PROGRESS.md`, tam geçmiş `docs/archive/`)
TS: kurulum … Aşama 20 (dondu) · Aşama 21 Godot denemesi (GO) · Aşama 22 Godot iskeleti + sim çekirdeği + dünya · 22.1 · 23 savaş/AI/skill/loot.

## Açık kararlar (kullanıcı)
- Dinamik çözünürlük varsayılanı: Tab'de gereksiz görünüyor (DR kapalı Yüksek 60,1 / %1 49,5), kapatma önerisi.
- Denge (Aşama 13): skill değerleri ilk tahmin; stres düzeninde öldürme hızı eskinin 2,5 katı (Deprem). Bot zinciri ideal 3,8 / 3,2 dk (önce 4,5 / 6,8). Denge: Sv 7 sonrası XP duvarı (`docs/balance/baseline-q10.md`); görev zinciri süresi (`baseline-q1.md`).
- Denge (Aşama 16): altın düşüşü (1-2/2-3/3-5/4-6), fiyatlar, stok, rank maliyetleri ilk tahmin; bot zincirde 19–27 altın/dk (yalnız düşüş).
  Aşama 17: Q1 temizlik ideal 0,23 / human 0,30 dk (savurma yayı toplu yağmacıyı birlikte vurur). Zincir ideal 1,0 / 1,7, human 1,6 / 2,4 dk; Q2 malzeme 0,6–1,7 dk (toplama açık), 1,6–3,4 dk (kapalı).
- Denge: toplama verimi/süresi, enemyBalance, kuyu hızı ilk tahmin. Q2 hedefi (≤ 8 dk) çok rahat tutuyor: toplama ağırlıklı oyunda kolay olabilir.
- Android gerçek upload key yok (test anahtarı). Quaternius canavar modelleri kullanıcı yükleyecek. Görsel cila ertelendi.

## Bekleyen cihaz testleri (kullanıcı)
TS: 3c–Aşama 20 listesi `docs/PROGRESS.md` sonunda (kayıt, köy, skill, toplama, NPC pencereleri, doğma, kuyu…). Godot Aşama 22/22.1: joystick/atılma, renkler, kamera, arazi/su/köprü/dekor, sis, parça akışı. Aşama 23: Vur/skill düğmeleri (aynı anda joystick), HUD, hasar sayıları, düşman HP çubukları/durum görünümü, toplama, ölüm kararması, kuyu.

## Bilinen eksikler
- R1 kalan: haritada 5-6 kamp (bugün 3), köy içinde yaratıklar (R2 ile). 4. kamp bütçeye sığmazsa uyur.
- Düşman ve bot yol bulmaz (düz hat + kayma); içbükey köşede golem durur.
- Tek köy (bake tek köy katmanı). NPC/köylü yürüyüşü sabit yol noktaları (genel yol bulma yok). Köylüler konuşmaz.
- Görev öncesi köy temizlenirse Q1 hemen hazır olur. Bot ticaret/rank/Toplayıcı görevi kullanmaz; toplama yalnız düz hattı açık düğümlerde (yol bulma yok).
- Skill ve tarif/drop değerleri dengelenmedi; skill butonu sırası sabit. Dost varlık yok (Taş Tozu yalnız golemi korur).
- Kör/yerde göstergesi kısa yüzen yazı (sürekli işaret yok). Intro metni yer tutucu. HUD yalnız ilk aktif görev. Metinler/balon satırları taslak.
- Düğümlerin çarpıştırıcısı yok (içinden geçilir). Kuyu güvenli bölge içinde: savaş duraklaması yalnız bölge kapalıyken (safeZoneFrom repaired) işler. Uzak/kalabalık yaratıklar ağaç tepesinde kaybolabilir. Yerdeki yığınlar ve kamp durumu kayda girmez. Tak yalnız ana menüdeki Çanta'da.

## Sonraki aşama
Aşama 23.5: grafik yönü (düşük doygunluk, dokulu, CC0 animasyonlu modeller; EnemyView arkası). Sonra 24 UI pencereleri, 25 köy/NPC/görev/kayıt, 26 eşitlik. Cihaz testi bekliyor: Aşama 18–20 (TS), 22–23 (Godot APK).
