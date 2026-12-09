# Godot taşıma şartnamesi (R19; TypeScript sürümü Aşama 19'da dondu (18: son özellik, 19: arayüz + kayıt düzeltmeleri))

Amaç: sim çekirdeğini ve veriyi aynen taşımak; eşitlik `docs/golden/*.json` ile doğrulanır (Aşama 26).
Kaynak yapısı için `docs/CODEMAP.md`, kurallar için `CLAUDE.md`. Godot'ta GDScript/C# serbest; **sim sabit 30 Hz**, render ayrı.

## 1. Sistem listesi (sim)
| Sistem | Kaynak | Not |
|---|---|---|
| Çekirdek | `sim/World.ts`, `Simulation.ts`, `entity.ts`, `commands.ts`, `events.ts` | `World.step(commands)` sırası aşağıda; olaylar `world.events` (her tick sıfırlanır) |
| Adım sırası | `World.step` | komutlar → hareket/ayrışma → AI → savaş (saldırı, mermi) → durum/alanlar → çarpışma → loot → düğümler → köy → kuyu → eşlik → ceset/süreler |
| RNG | `sim/rng.ts` (mulberry32) | `world.rng` (savaş), `lootRng`, `nodeRng`; gold miktarı hash ile (`economy.goldFor`). Sim'de `Math.random` yok. Aynı tohum = aynı koşu |
| Aktivasyon | `systems/camps.ts`, `activation.json` | kamp yalnız golemin viewDistance+margin'inde; en çok 32 aktif; uyuyan kamp soyut (sayaçlar işler) |
| Durum / skill | `systems/status.ts`, `combat.ts`, `skills.json`, `status.json` | havada/yerde/kör, alanlar (`world.zones`), rank çarpanları |
| Loot / envanter | `systems/loot.ts`, `inventory.ts`, `craft.ts`, `loot.json`, `recipes.json` | düşüş zarları `lootRng`; yığın üst sınırı; üretim yalnız Demirci menzilinde |
| Ekonomi | `economy.ts`, `economy.json` | altın, Tüccar stok/dolum (kayda girmez), RankUp |
| Toplama | `nodes.ts`, `nodes.json` | deterministik yerleşim (`placement` + `extra` grupları), Topla süresi/yeniden oluşma |
| Köy / NPC / görev / diyalog | `village.ts`, `villagers.ts`, `quests.ts`, `dialog.ts`, `villages.json`, `npcs.json`, `quests.json`, `dialogs.json` | durum makinesi invaded→cleared→repairing→repaired; kuyu iyileşme; Muhtar eşliği (`escortSystem`) |
| Kayıt | `save/save.ts` (v12), `save/slots.ts`, `save/autosave.ts` | düz JSON; v1–v11 açılır; `story` = ilk-görüş bayrakları + eşlik; v12 `playSec`. Yuvalar: auto + 3 elle (`saves.json`), eski `golem.save` otomatik yuvaya taşınır; otomatik kayıt olaylarda + 60 sn + arka plana geçişte |
| Dünya | `world/terrain.ts`, `layout.ts`, `collision.ts`, `colliders.ts`, `tools/world/bake.ts` | arazi yükseklik modeli sim ile paylaşılır; bake çıktısı `public/world/*.json` (sim yalnız colliders okur) |
| UI/render (taşınmaz, yeniden yazılır) | `render/`, `ui/`, `game/Game.ts` | sekme çubuğu yerleşimi saf: `ui/tabBar.ts` |

## 2. JSON şemaları envanteri (`src/data/*.json`; alan açıklamaları dosyaların `_doc` alanında)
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
| `enemies.json` | enemyBalance sonrası can/hasar/zırh/hız/XP ve Sv 1 temel saldırı ortalama vuruş sayısı |
Eşitlik ölçütü (Aşama 26): tablolar birebir; bot koşusu aynı seed ile aynı tick/konum (RNG ve sıra aynıysa), değilse süre ±%5, sayılar ±1 öldürme.
Okuma engeli: `docs/golden/**` (CLAUDE.md); gerekirse `jq` ile özetle.

## 6. Davranış sözleşmesi (kısa)
- Sim 30 Hz, `DT = 1/30`; konum/dönüş `quantize` ile ızgaraya oturur (`sim/math.ts`).
- Komutlar: MoveDir, MoveTo, Stop, Attack, UseSkill, Dodge, Craft, Dialog, Gather, Trade, RankUp, Respawn.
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
- **Bilinen hata (TS):** envanter doluyken (100 yer) yeni türdeki görev ödülü malzemesi kayboluyor (`completeQuest` → `addMaterial` 0 döner). Godot taşımasında düzeltilir (ör. ödül yere düşer / bekler).
- **Golden başlangıcı köy içi:** `docs/golden/bot-ideal.json` koşusu köy içinde başlar; köprüde doğma + Muhtar eşliği yolunu kapsamaz. Eşitlikte bu fark bilinerek karşılaştırılır.
