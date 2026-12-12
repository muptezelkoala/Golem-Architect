# Godot taşıma şartnamesi (R19; TypeScript sürümü Aşama 19'da dondu (18: son özellik, 19: arayüz + kayıt düzeltmeleri))

Amaç: sim çekirdeğini ve veriyi aynen taşımak (durum sütunu: Aşama 22'den itibaren); eşitlik `docs/golden/*.json` ile doğrulanır (Aşama 26).
Kaynak yapısı için `docs/CODEMAP.md`, kurallar için `CLAUDE.md`. Godot'ta GDScript/C# serbest; **sim sabit 30 Hz**, render ayrı.

## 1. Sistem listesi (sim)
| Sistem | Kaynak | Not | Godot durumu |
|---|---|---|---|
| Çekirdek | `sim/World.ts`, `Simulation.ts`, `entity.ts`, `commands.ts`, `events.ts` | `World.step(commands)` sırası aşağıda; olaylar `world.events` (her tick sıfırlanır) | **yapıldı** (22–23): `sim/sim_world.gd`, `sim_entity.gd` (TS varlık alanları), `sim_data.gd`; komutlar MoveDir/MoveTo/Stop/Dodge/Attack/UseSkill/Gather/Respawn; ölüm/doğma kuralı `autoload/sim.gd` |
| Adım sırası | `World.step` | komutlar → hareket/ayrışma → AI → savaş (saldırı, mermi) → durum/alanlar → çarpışma → loot → düğümler → köy → kuyu → eşlik → ceset/süreler | **yapıldı** (23, TS koduyla aynı): komutlar → kamp → durum/alanlar → AI → saldırı → mermi → hareket → ayrışma → çarpışma → zemin → toplama (yerden) → düğümler → kuyu → temizlik; golden `combat.json` 2785/0 |
| RNG | `sim/rng.ts` (mulberry32) | `world.rng` (savaş), `lootRng`, `nodeRng`; gold miktarı hash ile (`economy.goldFor`). Sim'de `Math.random` yok. Aynı tohum = aynı koşu | **yapıldı** (22): `sim/rng.gd`, `i32.gd` bit-bit (10k golden); rng/lootRng/nodeRng tohumları aynı |
| Aktivasyon | `systems/camps.ts`, `activation.json` | kamp yalnız golemin viewDistance+margin'inde; en çok 32 aktif; uyuyan kamp soyut (sayaçlar işler) | **yapıldı** (22): `sim_world.gd` camp_system (36/44 u, 32, uyuyan kamp, sayaçlar); üyeler yer tutucu |
| Durum / skill | `systems/status.ts`, `combat.ts`, `skills.json`, `status.json` | havada/yerde/kör, alanlar (`world.zones`), rank çarpanları | **yapıldı** (23): `status_sys.gd`, `combat.gd`, `enemy_ai.gd` (bekle/kovala/saldır/dön, tasma, düşünme hızı bayrağı `ai.thinkTicks` = 1 TS); 4 skill × rank 1–3 golden |
| Loot / envanter | `systems/loot.ts`, `inventory.ts`, `craft.ts`, `loot.json`, `recipes.json` | düşüş zarları `lootRng`; yığın üst sınırı; üretim yalnız Demirci menzilinde | **yapıldı** (23, üretim 24): `loot.gd` (düşüş zarları, altın hash, yerde 24 üst sınır, 100 yer); port `dropWhenFull`: dolu envanterde yeni tür/uzuv yere düşer, alınabilir (§8 düzeltildi). **23.7: `lootMode` direct (varsayılan)**: yerde görünmez, aynı zar/id/`drop` olayı, ganimet doğrudan öldürenin envanterine (`lootGain`), dolu → bekleyen kuyruk (`pendingLootMax` 50, `pendingTransferTicks` 6, `lootPending`/`lootLost`); `ground` = TS davranışı (golden testleri) |
| Ekonomi | `economy.ts`, `economy.json` | altın, Tüccar stok/dolum (kayda girmez), RankUp | **yapıldı** (25): `sim/econ_ops.gd`, golden `docs/golden/economy.json` birebir (`tests/test_econ_quests.gd`) |
| Toplama | `nodes.ts`, `nodes.json` | deterministik yerleşim (`placement` + `extra` grupları), Topla süresi/yeniden oluşma | **yapıldı** (23): yerleşim birebir (golden), Topla/yeniden büyüme `progress_sys.gd`; dolu envanterde ret yerine yere düşer (port) |
| Köy / NPC / görev / diyalog | `village.ts`, `villagers.ts`, `quests.ts`, `dialog.ts`, `villages.json`, `npcs.json`, `quests.json`, `dialogs.json` | durum makinesi invaded→cleared→repairing→repaired; kuyu iyileşme; Muhtar eşliği (`escortSystem`) | **yapıldı** (25): `village_sys.gd`, `quest_sys.gd`, `dialog_ops.gd`, `econ_ops.gd`, `render/village_view.gd`, `render/bubbles.gd`, `ui/win_dialog|craft|trade|master.gd`; kayıt şeması 3. Haritadan hareket (Godot'a özgü): `pathfind.gd`, `travel_sys.gd` |
| Kayıt | `save/save.ts` (v12), `save/slots.ts`, `save/autosave.ts` | düz JSON; v1–v11 açılır; `story` = ilk-görüş bayrakları + eşlik; v12 `playSec`. Yuvalar: auto + 3 elle (`saves.json`), eski `golem.save` otomatik yuvaya taşınır; otomatik kayıt olaylarda + 60 sn + arka plana geçişte | **yapıldı (24, Godot biçimi)**: `autoload/save.gd` şema 2 (auto + 5 elle, özet, Devam = en yeni, şema 1 açılır, ileri alanlar quests/village/trade); TS v12 içe aktarma 26 |
| Dünya | `world/terrain.ts`, `layout.ts`, `collision.ts`, `colliders.ts`, `tools/world/bake.ts` | arazi yükseklik modeli sim ile paylaşılır; bake çıktısı `public/world/*.json` (sim yalnız colliders okur) | **yapıldı** (22): `terrain.gd`, `layout.gd`, `colliders.gd`, `static_grid.gd`, `world_gen.gd` (bake çalışma anında, 0,6 sn); golden 32303/0 |
| UI/render (taşınmaz, yeniden yazılır) | `render/`, `ui/`, `game/Game.ts` | sekme çubuğu yerleşimi saf: `ui/tabBar.ts` | kısmen (22–24): render 22–23.9; UI 24: sekme çubuğu (`ui/game_ui.gd` bar_rects, test), Çanta/Harita/Görevler/Kodeks/Yetenekler/Duraklat/Ayarlar/kayıt/ana menü; köy pencereleri (ticaret/üretim/diyalog) 25 |

## 2. JSON şemaları envanteri (`godot/data/*.json`, Aşama 26'ya dek `src/data` kopyası, TS kaynağı artık `legacy-ts/src/data`; alan açıklamaları dosyaların `_doc` alanında)
activation · bubbles · camps · colliders · dialogs · economy · enemies · intro · levels (`enemyBalance`) · limbs · loot · map · materials · nodes (`types`, `placement.extra`) ·
npcs (`roles[].prompt/direct`) · quests · recipes · render · skills (`ranks[].cost`) · status · themes · village (görünüm ögeleri) · villages (`outsideSpawn`, `insideSpawn`, `well`, `escort`, `safeZoneFrom`) · world.
Kural: içerik JSON'da; kod yalnız okur. Tür tanımları `sim/data.ts`'tedir (alan adları aynen korunmalı).

## 3. Dosya eşlemesi (TS → Godot önerisi)
`sim/*` → `sim/` (saf, düğümsüz sınıflar; test edilebilir) · `src/data/*.json` → `data/` (değişmeden) · `world/*` → `world/` (arazi, yerleşim) ·
`render/*` → sahneler/gölgelendirici · `ui/*` → Control sahneleri · `game/Game.ts` → ana sahne betiği · `tools/bot/*` → sim üstünde bot (eşitlik testi için şart).

## 4. Test kataloğu (`tests/*.test.ts`, `npm test`; çıktı biçimi `ok/FAIL <alan>: <metin>`)
sim · collision · dynres · camps · activation · xp · save · village · loot · craft · skills · interact · quests · explore · stuck · bot · hints · codex · nodes · raid · economy ·
well (doğma, kuyu) · balance (HP/hasar/vuruş, kamp, maden, dekor, NPC yazıları) · tabbar (yerleşim) · story (balon, eşlik, kayıt v11, pencere CSS) · golden (bu dosyalar).
Taşımada her dosya aynı denetimleri Godot'ta yeniden yazmalı; sayısal beklentiler testlerin içinde.

## 5. Altın veriler (`docs/golden/`, `npx tsx tools/dev/golden.ts` ile üretilir)
| Dosya | İçerik |
|---|---|
| `bot-ideal.json` | ideal bot, seed 1 ve 2: zincir süreleri, köy temizliği, öldürme/drop/altın, son tick ve konum |
| `skills.json` | Sv 1/5/10/15/20/25 için saldırı hasarı ve skill ham hasarı (rank 1–3), bekleme/alan/süre |
| `economy.json` | satış/alış fiyatları, `economy.json` içeriği, rank maliyetleri |
| `world.json` | Aşama 22 (`npx tsx tools/dev/world-golden.ts`): seed 1337/4242 dünya özeti (sayılar, model toplamları, tüm ağaçlar, ilk 40 örnek, köy, çarpıştırıcı toplamı, kamp yuvaları), köprü, yol/nehir, 31×31 yükseklik, düğüm, NPC, kuyu, doğma. Godot: `tests/test_world_golden.gd` (1e-4) |
| `rng.json` | Aşama 22: mulberry32 ham 32-bit diziler (seed 1: 10k; 3 seed × 1k) + son durum, hash2/noise2 örnekleri. Godot: `tests/test_rng.gd` |
| `enemies.json` | enemyBalance sonrası can/hasar/zırh/hız/XP ve Sv 1 temel saldırı ortalama vuruş sayısı |
Eşitlik ölçütü (Aşama 26): tablolar birebir; bot koşusu aynı seed ile aynı tick/konum (RNG ve sıra aynıysa), değilse süre ±%5, sayılar ±1 öldürme.
Okuma engeli: `docs/golden/**` (CLAUDE.md); gerekirse `jq` ile özetle.

## 6. Davranış sözleşmesi (kısa)
- Sim 30 Hz, `DT = 1/30`; konum/dönüş `quantize` ile ızgaraya oturur (`sim/math.ts`).
- Komutlar: MoveDir, MoveTo, Stop, Attack, UseSkill, Dodge, Craft, Dialog, Gather, Trade, RankUp, Respawn.
- Basılı tutarak kullanım (Godot 23.8, yalnız girdi katmanı): Vur/Atıl/skill düğmesi 0,3 sn'den uzun basılıysa bekleme biter bitmez
  aynı komut yeniden gönderilir (düğme başına en çok iki tikte bir; `ui/hold_repeat.gd` salt okuma). Sim ve komut biçimi aynı.
- Günün saati (Godot 23.8): yalnız görsel (`render/day_night.gd`), sim'e girmez; kayıt `golem.save` `timeOfDay` (yoksa yeni oyun 17:00).
- Doğma: köy onarılana kadar köprüde (`outsideSpawn`), onarılınca kuyu yanı (`insideSpawn`); ölüm aynı kuralı izler.
- Muhtar eşliği yalnız yeni oyunda: `escort_pending` bayrağı → diyalog `escort_go` → yürüyüş (bekleme `waitDist`, devam `resumeDist`) → `escort_done`.
- Balonlar: ilk görüş durum başına bir kez (kayıtlı), ambiyans ≥ 240 sn, tek balon.
- Üretim yalnız Demirci NPC'si (`npcs.json` `open: craft`); Atölye istasyonu yoktur.
- Kuyu iyileşmesi: `maxHp(Sv 1 başlangıç)/30 sn` mutlak; hasarda 2 sn durur; `heal` olayı.

## 7. Metin ve dil (R23, karar)
- Tüm görünen metin İngilizce anahtar ile tanımlanır (`tr("ui.inventory.title")`); değerler CSV dil dosyasında (`en` ana, `tr` ikinci dil). Koda metin gömülmez; JSON verideki `name` alanları anahtara döner.
- Özel isimler İngilizce/fantastik. **İsim eşleme tablosu: ONAYLANDI** (kullanıcı, Aşama 20 sonrası). Ana düşman "the Bone Lord" yer tutucu kalır (hikâye sonra).

| Türkçe | İngilizce (onaylı) |
|---|---|
| Başlangıç Köyü | Ashford |
| Köy Muhtarı | Elder Orin |
| Demirci Ferhat | Blacksmith Garrick |
| Toplayıcı Elif | Gatherer Elara |
| Tüccar Nuri | Merchant Nolan |
| Usta Kerem | Trainer Kaelen |
| Batı / Doğu / Güneybatı Kampı | West / East / Southwest Camp |
| İskelet Er | Skeleton Soldier |
| İskelet Haydut | Skeleton Rogue |
| İskelet Savaşçı | Skeleton Warrior |
| İskelet Büyücü | Skeleton Mage |
| Köy yağmacıları | Raiders |
| Taş golem | Stone Golem |

## 8. Bilinen hata ve altın veri notu
- **Bilinen hata (TS):** envanter doluyken (100 yer) yeni türdeki görev ödülü malzemesi kayboluyor (`completeQuest` → `addMaterial` 0 döner). **Godot (Aşama 23): düzeltildi**: `Loot.give_or_drop` sığmayanı golemin yanına yere bırakır (malzeme, altın, uzuv); yer üst sınırında kimsede yer yoksa yığın silinmez (port bayrağı `dropWhenFull`). Görev ödülü Aşama 25'te bu yolu kullanır.
- **Port sapmaları (Aşama 23, `godot/data/port/sim.json`):** `campKeepHp` (uyuyan↔aktif geçişte HP korunur; TS tam can), `groundGrid` (varlık y'si 1 u ızgaradan, yalnız çizim), `dropWhenFull`; 23.7 `lootMode` (direct: yerde görünmez, bekleyen kuyruk); golden testleri TS davranışıyla koşar (combat golden direct modda da 2785/0: zar/id/olay aynı).
- **Golden başlangıcı köy içi:** `docs/golden/bot-ideal.json` koşusu köy içinde başlar; köprüde doğma + Muhtar eşliği yolunu kapsamaz. Eşitlikte bu fark bilinerek karşılaştırılır.

## 9. Eşitlik denetimi (Aşama 26, TS → Godot)
Ölçüt: TS'de var / Godot'ta var / bilinçli sapma. Bot: `tests/test_bot_parity.gd` seed 1 ve 2 `docs/golden/bot-ideal.json` ile bit düzeyinde eşit (TS loot/kamp kurallarıyla).
| Özellik (TS) | Godot | Not |
|---|---|---|
| Sim çekirdeği, RNG, hareket, çarpışma, kayma yardımı | var | 26: kayma yardımına NPC gövdeleri + moveSpeedOf eklendi (botun ilk farkı) |
| Savaş, skill/rank, durumlar, AI, kamp aktivasyonu | var | golden combat/skills/enemies birebir |
| Loot / envanter / üretim (yalnız Demirci) | var | sapma: lootMode direct + bekleyen kuyruk, dropWhenFull (hiçbir şey silinmez) |
| Kamp uyku ↔ aktif | var | sapma: campKeepHp (TS tam can) |
| Toplama düğümleri, kuyu, doğma kuralı | var | — |
| Köy durum makinesi, yağmacılar, onarım, güvenli bölge | var | — |
| NPC'ler, diyalog, görev zinciri, tekrarlı görevler, Usta, Tüccar | var | economy golden birebir |
| Muhtar eşliği, balonlar (story bayrakları) | var | — |
| Görev ipuçları (malzeme kaynağı: düşman – kamp; düğüm) | **26'da eklendi** | diyalog eksik bloğu + Görevler penceresi (`ui/hints.gd`) |
| Seviye atlama duyurusu (HUD banner) | **26'da eklendi** | Notice satırı |
| Açılış anlatısı (intro.json, bir kez; Ayarlar'dan yeniden) | **26'da eklendi** | `ui/win_intro.gd`, metin yer tutucu (İngilizce) |
| Haritada keşfedilen toplama düğümleri (15 u, kayıtta) | **26'da eklendi** | Kodeks `nodes` |
| Kodeks: düşman (öldürünce), gözlenen düşüşler, loot | var | toplama kaynakları Kodeks'te gösterilmez (küçük) |
| Kayıt yuvaları, oto kayıt, ana menü, duraklat, ayarlar | var | TS kayıtları Godot'a taşınmaz (ayrı paket) |
| Türkçe | sapma | donduruldu: yeni metinler İngilizce, boş tr = İngilizce |
| Gece-gündüz, karanlık fantezi aydınlatma | Godot'a özgü | TS gündüz çayırı |
| Haritadan hareket (A*), elle çizilmiş ikonlar | Godot'a özgü | — |
| Kontrol yerleşim düzenleyicisi (sürükle, boyut, opaklık), joystick tarafı/boyutu | yok (sapma) | yerine Arayüz boyutu %80–120 (26'dan beri HUD dahil) |
| Güvenli bölge sınır halkası (ZoneRing) | yok | küçük görsel |
| Ağaç tepesi kesme (canopyCut) | yok | küçük görsel (kamera açısı ve seyrek ağaç) |
| Yerdeki yığınlar (Pickups) | yok | lootMode direct sonucu |
| Dinamik çözünürlük | yok | Tab'de gereksiz (Kalite ön ayarı var) |
| Loot izi (?debugloot), düzen editörü, stres sahnesi | yok | geliştirici aracı; Godot'ta bench/walkthrough/stress |
Sayılar: oynanışı etkileyen eksik 4 (hepsi 26'da tamamlandı), bilinçli sapma 6, küçük görsel/araç farkı 5.

### 9.1 Bot eşitliği ve kapanış (Aşama 26)
- TS ideal botu → `godot/debug/play_bot.gd`; TS kurallarıyla (lootMode ground, campKeepHp false, dropWhenFull false) seed 1/2 `docs/golden/bot-ideal.json` ile bit düzeyinde eşit (son tick 2215/3261, konum, öldürme, düşüş, altın, toplama). İlk fark (seed 2, tick 694): Godot kayma yardımı NPC gövdelerini engel saymıyordu (TS slideAssist); düzeltildi.
- Port kurallarıyla (direct loot, campKeepHp, dropWhenFull): seed 1 1,21 dk / 37 altın, seed 2 1,81 dk / 56 altın, zincir tamam.
- Kapanış: TS kaynakları `legacy-ts/` (etiket `ts-final`), TS iş akışları devre dışı, GitHub Pages kapalı, veri sahipliği `godot/data` (`tools/sync-data` ve bayatlık testi kaldırıldı). Goldenlar sabit fikstür olarak kalır.
