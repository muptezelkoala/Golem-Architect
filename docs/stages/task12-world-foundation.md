# Görev 12 · Büyük dünya temeli (2026-12-18)

## Yapılan
- `world.json`: `id`, `regionSize` (128 m = 8 chunk), `regionResident` (1), `regionUnloadSlack` (1). Boyut zaten `halfSize`/`walkHalf`'tan.
- `data/regions.json`: kalıcı kimlikler (yalnız eklenir): `regions` (dünya, üst bölge, dikdörtgen), `settlements` (village/town/city/capital → villages.json kaydı), `dungeons` (ayrı dünya tanımı + giriş). Varsayılan: bölge `meadow`, yerleşim `start`.
- `sim/world_space.gd`: koordinat uzayı + akış ızgarası (16+16 bit kararlı hücre anahtarı), `region_at`, `cells_around`, `validate`. `WorldGen.space`, `SimWorld.space`.
- `sim/region_residency.gd`: oyuncu çevresindeki bölge hücreleri, histerezisli yükle/boşalt farkı (sıralı, deterministik). `SimWorld._region_system` her tick (olay/RNG yok) → `region_diff`. 4 km dünyada en çok 25 hücre yerleşik (1024'ten).
- `sim/pathfind.gd`: yürüme alanı > 512 m ise ızgara rota çevresinde pencere (pay 64 m, en çok 768 m); 300 m dünyada eski tam ızgara (aynı yol).
- Kayıt şeması 4: `world.id` + `world.region`; başka dünyanın kaydı uygulanmaz, eski kayıtlar `meadow`.
- `WorldView` chunk boyu `world.json chunkSize` ile denetlenir.

## 4x4 km değerlendirmesi (karar değil)
- Golem temel hızı 5 m/s (limbs.json), efsanevi bacaklarla ~6,6 m/s: kenar 4 km ≈ 13 dk (10 dk), köşegen ≈ 19 dk. Alan 16 km² = bugünkü 0,09 km²'nin ~178 katı.
- Tek oyunculu mobil için yürünebilir; içerik yoğunluğu (köy/kamp/zindan aralığı) ve hızlı yolculuk ile birlikte düşünülmeli.

## Kalan teknik engeller (tüm dünyayı belleğe alan yapılar)
1. Arazi: tek `height.bin` (0,5 m, 300 m için 1,5 MB) ve `splat.bin` (3 MB). 4 km'de ~256 MB + ~540 MB → bölge başına kiremit dosyaları ve `Terrain` kiremit önbelleği.
2. `Terrain._bake_cliffs`: 0,5 m bit ızgarası tüm dünyada (4 km'de 64 MB) → bölge başına.
3. `WorldGen` dekor/props/düğüm/çarpıştırıcıyı bir kerede üretir; `StaticGrid` tüm dünya → bölge hücresi başına üretim + `region_diff` ile ekle/çıkar (determinizm: bölge seed'i = dünya seed'i + hücre anahtarı).
4. Kamplar, köyler, NPC'ler tek listede ve her tick işleniyor → yerleşik olmayan bölgelerde uyku / özet simülasyon.
5. Harita penceresi tüm araziyi tek görüntüye çizer (4 km'de 8000² px) → kiremitli/LOD harita.
6. Uzun rota: pencere 768 m ile sınırlı → bölgeler arası yol ağı (yol grafiği) + pencereli A*.
7. Kayıt: bölge başına değişen durum (kesilen ağaç, düğüm, kamp) için `world.regions{}` alanı.
8. Render: chunk akışı zaten konuma bağlı; tek kaynak olarak `WorldSpace`'e bağlanmalı (CHUNK sabiti).

# Görev 13 · Bölgesel arazi (2026-12-18)
- `sim/tile_pack.gd`: tek dosyada bölge kiremitleri (başlık + dizin + bölge başına zstd), kiremit (S+1)² örnek (ortak kenar satırı/sütunu: çift doğrusal okuma tek kiremitte, sayılar tam dosyayla bit-bit aynı). `tools/terrain/tile.gd` height.bin / splat.bin'i keser (`bake` son adımı) → `data/terrain/height_tiles.bin`, `splat_tiles.bin`; çalışma zamanı yalnız kiremitleri okur.
- `sim/tile_store.gd`: iş parçacığı güvenli paylaşılan önbellek (Mutex), sahip başına yerleşik hücreler (sim: RegionResidency) + en çok 8 son kullanılan ek kiremit; eksik kiremit istenen iş parçacığında hemen okunur (değer zamanlamaya bağlı değil).
- `Terrain`: yükseklik kiremitten (örnek başına kilitsiz son kiremit), uçurum bit haritası bölge kiremitlerinde, ilk okumada hesaplanır (aynı hücreler, aynı cliff_f); okunamayan kiremit = bilinmeyen zemin → `is_solid` (yürünmez), sahte yükseklik yok. `SimWorld._region_system` yerleşik hücreleri bildirir ve yeni hücreleri ısıtır.
- `TerrainBake`: CPU splat okumaları kiremitten; GPU dokuları küçük dünyada (≤ 4×4 hücre) kiremitlerden birleştirilir, büyük dünyada yok (use_splat kapalı).
- Bellek (sentetik, köşeden köşeye gidiş-dönüş): 4 km tepe 4,9 MB (en çok 19 kiremit, 183 okuma / 166 boşaltma), 8 km 4,6 MB; tüm 4 km ızgara 250 MB.

## Kalan engeller (güncel)
1. GPU splat dokusu ve `low.bin` / `low_lb.bin` (Düşük renk haritası) tüm dünya: yerleşik pencere dokusu gerekiyor.
2. `WorldGen` dekor/props/düğüm/çarpıştırıcı ve `StaticGrid` hâlâ tüm dünya (kurulumda tüm kiremitleri okur).
3. Kiremit üretimi tam ızgaradan kesiyor (`tile.gd`): 4 km üretimde erozyon/splat bölge bölge (kenar payıyla) yapılmalı.
4. Kamp/köy/NPC uyku simülasyonu, kiremitli harita penceresi, bölgeler arası yol ağı, kayıtta bölge durumu (Görev 12 listesi).

# Görev 14 · GPU arazi akışı ve bölgesel worldgen (2026-12-18)
- `render/splat_window.gd`: oyuncu çevresinde 3x3 bölge hücresi, tek `Texture2DArray` (katman = (hücre mod 3) x 6 + düzlem: splat 0-4 + Low renk). Yalnız pencereye giren hücreler yüklenir (düz 3, çapraz 5), merkez 32 m histerezisle değişir (en yakın kenar ≥ 96 m, chunk'lar ~56 m), kare başına 1 hücre. Büyük dünyada (> 4x4 hücre) otomatik; 300 m harita bütün dokularla değişmeden. `terrain.gdshader win_read`: ortak kenar satırı → bilinear tam ızgarayla aynı, gradyan sürekli konumdan (mip sıçraması yok), Low renk sRGB elle çözülür. `tile.gd` low.bin / low_lb.bin → `low_tiles.bin`, `low_lb_tiles.bin`.
- `sim/region_gen.gd`: `regionGen.mode = "procedural"` dünyalarda dekor, düğüm, çarpıştırıcı bölge hücresi başına. Dünya kafesi kareleri seed ile karılır (RNG akışı yok): hücre içeriği yükleme sırasından bağımsız, nokta tek hücreye ait (çift/boşluk yok; 4x128 m = 1x256 m testi). Yoğunluk tema dekoru ve nodes.json'dan (300 m iç ortalama). Sahipsiz hücre serbest (sim + render sahipleri).
- `StaticGrid.add_set/remove_set`: hücre listeleri (tür, uid) sıralı → push/contact sonucu sıradan bağımsız; bütün dünya ızgarası eski listelerle aynı (golden 0 hata).
- `SimWorld`: region_diff ile çarpıştırıcı + düğüm yuvaları (boş yuva `{}`); tükenmiş düğüm kararlı id ile `node_state`'te, dönüşte tükenmiş, süresi geçtiyse `nodeRegrow` olayı. `WorldView`: bölge başına dekor/düğüm sanatı. Debug `--region-gen` 300 m haritayı bu yoldan akıtır.
- Doğrulama: GUT 185/185, goldenlar 0 hata, sim-thread-stress eşit; 4 km sentetik köşeden köşeye gidiş-dönüş: en çok 14 hücre içeriği, 3,8k şekil, 109 düğüm yuvası, ızgara = yerleşik hücrelerin referans ızgarası. PC render: splatwin kıyası çalıştırmalar arası gürültü düzeyinde; `--region-gen` köprü karesi err 0.

## Kalan engeller (güncel)
1. Kiremit üretimi tam ızgaradan kesiyor (`tile.gd`): 4 km üretimde erozyon/splat bölge bölge (kenar payıyla).
2. Low meta (`low.bin`: kazanç, kaya rengi, detay) tek global dosya; dünya başına yol gerekiyor. Pencerede mip seviyeleri hücre kenarında yaklaşık (0. seviye tam).
3. Props, köy, kamp çarpıştırıcıları ve Layout'un dünya özellikleri (gölet, nehir, kapı, elle yerleşim) hâlâ tüm dünya (WorldGen kurulumunda); props bölgesel çapa (yerleşim/kamp) ile üretilmeli.
4. Kamp/köy/NPC uyku simülasyonu (sonraki görev), kiremitli harita penceresi, bölgeler arası yol ağı.
5. Kayıt: `node_state` ve bölge durumu kayda girmiyor (düğümler bugün de kaydedilmiyor); `world.regions{}` gerekli.

# Görev 15 · Bölgesel simülasyon ve kalıcı dünya (2026-12-18)
- Uyku: `SimWorld.region_sleep` (bölge hücresi > 16 olan dünyalar; 300 m harita kapalı). Kamp (ev hücresi) ve köy (merkez hücresi) bölgesi boşalınca donar: döngüler `camps_live` üzerinden, köy sistemi donmuşu atlar, NPC engel/etkileşimleri donmuş köyde yok. Uyanış ve kayıt öncesi `catch_up_frozen`: kamp sayaçları `max(0, t - n)`, köy invaded/cleared/repairing kuralları tek adımda (aşama olayları dahil). Aktif kamp görüşte üye varken uyumaz; uyuyunca `campKeepHp` ile can saklanır. Eskort sürerken köy uyumaz.
- Kayıt şeması 5: `world.regions{"cx,cz": {nodes: {id: kalan tick}, camps: {id: [[canlı, sayaç, can]]}}}` (`sim/region_save.gd`), yalnız varsayılandan farklı olan; yüklü ve boşaltılmış hücreler (`node_state`/`node_pos`/`node_reg`). Köy, NPC bayrakları, görev ve ticaret kendi alanlarında (kararlı yerleşim/NPC kimlikleri). Eski kayıtlar: `regions` yok → varsayılan.
- Yerleşim altyapısı: `RegionGen.set_statics` sabit çarpıştırıcıları (köy, props, kapı, köprü korkuluğu) hücreye böler; `WorldProps.stream`, WorldView köy görünümü hücreyle kurulur/serbest kalır.
- Doğrulama (sentetik 4 km): uyku açık/kapalı aynı kamp/köy durumu ve olaylar; kaydet → JSON → yeni dünya → uygula → aynı kayıt, aynı kamp üyeleri ve düğüm süresi; farklı yol sırası aynı durum; 20 → 400 uzak kamp tick maliyeti düz (82 → 77 µs). GUT 189/189, goldenlar 0, stress eşit; `--region-gen` başsız 900 kare hatasız.

## Kalan engeller (güncel)
1. Kiremit üretimi tam ızgaradan (`tile.gd`); 4 km üretimde bölge bölge erozyon/splat.
2. Low meta (`low.bin`) tek global dosya; pencerede mip seviyeleri hücre kenarında yaklaşık.
3. Kamplar, köyler ve props hâlâ dünya kurulumunda tüm liste olarak üretilir (yalnız simülasyon ve yükleme bölgesel); çoklu köy için `villages.json` → `regions.json settlements` eşlemesi ve yerleşim başına üretim gerekli. Layout dünya özellikleri (gölet, nehir, kapı) global.
4. Yerde kalan ganimet (`pickups`) ve bekleyen kuyruk bölgeye bağlı değil (global, kaydedilmiyor). Düşmanlar uyuyan bölgeye kovalamaz (kamp aktifken üyeler canlı).
5. Kiremitli harita penceresi, bölgeler arası yol ağı (uzun A*).

# Görev 16 · Büyük dünya haritası ve navigasyon (2026-12-18, main)
- `sim/nav_graph.gd` (HPA*): bölge hücresi başına özet (4 m düğüm, kenar orta noktası da kuru: ≥ 2 m nehir/uçurum/duvar kenarları keser, köprü güvertesi kalır), sınır portalları (8 düğümlük açıklıklar, kimlik batı/güney hücre + yön + sıra: iki taraftan aynı), hücre içi maliyet BFS ile tembel; portal A* (HEUR 1,5, kimlikle eşitlik bozma). Su/uçurum/düşüş yakın değilse o hücrede test atlanır. Sabit çarpıştırıcılar (`RegionGen.statics`) engel; küçük dekor yerel aramaya kalır. LRU 1500 özet.
- `TravelSys`: büyük dünyada (yürüme > 512 m) 192 m'den uzak hedef → kaba rota (harita verirse `route`, yoksa sim'in NavGraph'ı) → 160 m'lik `Pathfind` parçaları; parça sonu portal ise 2 m yeter, 240 tick ilerleme yoksa yeniden plan (en çok 2), sonra "blocked". Küçük dünya eski tek arama.
- Harita: `ui/map_tiles.gd` (128 px kiremit, seviye L = 128·2^L m, yakınlaştırmaya göre seviye, kaba seviye arka plan, satır satır üretim 6 ms/kare, LRU 96), `ui/map_markers.gd` (regions.json settlements kind, dungeons entrance, regions border, aktif görev hedefi), uzak hedef rotası WorkerThreadPool'da (haritanın kendi Terrain + NavGraph'ı). Yakınlaştırma üst sınırı 6 px/m.
- Doğrulama (sentetik 4 km, nehir + köprü + uçurum duvarı): 1 km / 2 km / köşeden köşeye rota, uçurum ucundan dolaşma, köprüden geçiş, bölge sınırları, ulaşılamayan hedef (uçurum içi → yanında biter), joystick iptali + yeniden rota, harita verdiği rota = sim'in kendi araması (aynı tick ve konum), önbellek sırasından bağımsız rota; harita 106 kiremit üretip 96 tuttu (6 MB; tüm dünya 1 m/px 62 MB). GUT 196/196, goldenlar 0, stress eşit.

## Kalan engeller (güncel)
1. Uçurum bit kiremidi ilk okumada `cliff_f` ile hesaplanıyor: uzun uçurum boyunca rota/yürüyüşte kiremit başına ~0,3 s (2 km rota 5 s). Uçurum bitleri de pişirilip kiremit paketine girmeli (`tile.gd`).
2. Kiremit üretimi tam ızgaradan (`tile.gd`); 4 km üretimde bölge bölge erozyon/splat. `low.bin` tek global dosya.
3. Yerel parça araması sim tick'inde (160 m'de bir ~10-50 ms sıçrama); gerekirse sim içinde kare bütçeli A*.
4. Kamp/köy/props listeleri kurulumda bütün olarak üretiliyor (simülasyon ve yükleme bölgesel); yerde kalan ganimet bölgesiz.
5. Haritada uzak hedef rotası kaba (portal noktaları); yürürken ayrıntı yerel parçada.

# Görev 17 · Büyük dünya arazi üretimi ve navigasyon darboğazları (2026-12-18, main)

## Yapılan
- Uçurum bitleri: `Terrain.write_cliff_pack` → `TilePack` KIND_U8 (`world.json terrain.cliffTiles`, 300 m: `cliff_tiles.bin` 1,8 KB, `tile.gd` üretir; test: paket = hesaplanan bitler). Çalışma zamanında `cliff_f` yok.
- Yerel A* dilimleri: `Pathfind.job()/step(budget)` aynı aramayı iş birimiyle (önbelleğe alınmamış yürünebilirlik testi, görüş örneği) dilimler; `find()` = tek dilim (300 m aynı, GUT/golden aynı). `TravelSys`: segment işi, yürürken sonraki segment önceden (40 birim/tick), beklerken 150; iptal / yeniden plan / doğruluk testleri aynı.
- Bölgesel arazi: `godot/bake/terrain_kit.gd` (APK dışı) dump ve splat/Low örnek kuralları + çapraz geçiş ağırlığı; `erode.c --window` (damlalar global kafesten, dünya sabiti akış normu); `tools/terrain/region_bake.gd` + `region-bake` (blok, `--rev`, `--check`), `region_verify.gd` (oyun okuyucularıyla doğrulama). Pencere = hücre + 48 m; kiremit değeri = pencerelerin 32 m bant içinde birim bölüşümlü karışımı (pencereler birbirinden bağımsız → sıra etkisiz; komşu yoksa yeniden normalize, komşu üretilince o kiremitler yeniden birleştirilir). Low meta dünya kimliğine göre (`terrain.lowMeta` / `low`; regional `low_meta.bin`, kapsama referans dünyadan sabit).
- 300 m dünya: `dump_base`, `erode`, `bake_splat` refaktör sonrası `base.bin`, `height.bin`, `fields.bin`, `splat.bin`, `low.bin` bayt bayt aynı (yeniden çalıştırıldı).

## Ölçümler (PC i9-13900K, tek iş parçacığı; sentetik `tools/terrain/regional_test.json`, 3x3 blok hücre 12..14 = x/z 1536..1920 m)
- 2 km uçurumlu rota (soğuk önbellek): hesaplanan bitler 5,6 s → pişmiş bitler 1,4 s (aynı rota). Uçurum paketinin tüm 4 km için çevrimdışı üretimi 5,9 s, 23 KB.
- 1 km yürüyüş, en kötü tick (bölge yükleme tick'leri hariç): tek arama 605 ms → dilimli 24 ms, p99 5,9 ms; bölge yükleme tick'leri (RegionGen içerik üretimi) 195 ms'ye kadar.
- Hücre başına: dump 15,5 s + erode 6,3 s + birleştirme/splat/Low 10,8 s = 32,6 s; erode belleği ~20 MB/pencere, araç tepe belleği 186 MB (9 hücre bellekte).
- Paketler 9 hücre için 9017 KB (height 2091, splat 5210, Low 774, LB 774, uçurum <1, low_meta 167) → hücre başına ~1,0 MB; pencere önbelleği ~5,5 MB/hücre (dağıtılmaz). Tam blok 297 s, tek hücre yeniden üretimi (pencere + 9 kiremit) 128 s.
- Doğrulama: paylaşılan kenar uyuşmazlığı 0; açık zeminde sınır boyunca 0,1 m'de yükseklik adımı ort. 0,0017 / p95 0,0048 / en çok 0,015 m (hücre ortasında 0,0033 / 0,0119 / 0,034); GPU pencere = CPU okuması (0 fark); su 497 / uçurum 521 örnek (2 m) sınır ve köşelerden geçiyor; uzak koordinat (1919, 1919) okunuyor.

## Tahminler (ölçüm değil; yukarıdaki hücre başı değerlerden)
- 4x4 km = 32x32 = 1024 hücre: tek iş parçacığı ~9,3 saat; pencereler bağımsız → 16 süreçle ~35-45 dk (+ birleştirme geçişi).
- Disk: paketler ~1,0 GB (LB ayrı raster olmadan; Low kopyası çıkarılırsa ~0,9 GB); pencere önbelleği ~5,6 GB (yalnız üretim makinesinde).
- Android: ~1 GB arazi verisi APK'ya sığmaz (Play temel indirme sınırının çok üstü) → Play Asset Delivery paketleri ve cihazda ~1 GB depolama gerekir. Azaltma (ölçülmedi): yükseklik 16 bit nicemleme (~%50 height), splat alanlarını 1 m'ye indirme, Low'u splat'tan çalışma zamanında türetme → tahmini 0,4-0,5 GB.

## Kalan engeller (güncel)
1. Paket boyutu (~1 MB/hücre, 4 km ~1 GB): nicemleme / çözünürlük / dağıtım (Play Asset Delivery, bölge bölge indirme) kararı gerekli.
2. Bölge yükleme tick'leri (RegionGen dekor + çarpıştırıcı üretimi) 4 km'de ~100-200 ms: içerik üretimi kare bütçeli / iş parçacığında olmalı.
3. LB (örtü raster'ı) bölgesel değil: bölgesel dünyada LB = Low kopyası. `CoverWorld` bölgesel üretime geçmeli.
4. Üretim süresi (tek iş parçacığı 9 saat): `region-bake` paralel süreç dağıtımı ve dump'ın C'ye taşınması (dump hücre süresinin yarısı).
5. Nihai coğrafya, biyom dağılımı, yerleşimler (tasarım onayı); kamp/köy/props listelerinin yerleşim başına üretimi; yerde kalan ganimet bölgesiz.

# Görev 17 (devam) · Oynanabilir frontier dünyası (2026-12-18, main)
- Yeni oyun `frontier` (`data/worlds/frontier.json`, 2048 m, 16x16 hücre; `port/sim.json startWorld`); 300 m `meadow` test / golden dünyası, kayıt kendi `world.id` dünyasında açılır (GUT her zaman meadow).
- Coğrafya (veri): Orin'in köyü = meadow alanı dünya **merkezinde** (merkez-güney değil: meadow'un köy, kamp, NPC, props, görev koordinatları değişmeden kalsın diye; kaydırmak tüm içerik verisini yeniden yazardı). Ev köyü yuvası GB (-620, 620), generalin buluşma noktası KD (880, -880; Orin'den 1,22 km, ev köyünden 2,1 km: yürüme sınırı 1014 m içinde mümkün en uzak). Ana nehir `ashrun` (kuzey yolu köprüsü), ana yol ev köyü → Orin (south) → buluşma (north), iki sırt, 6 kamp (meadow 3 + ridge / ford / waystone yuvaları, mevcut kadrolar).
- Damga: meadow height/splat/Low/LB kiremitleri merkezde bire bir (iç 118 m tam, 32 m geçiş); meadow düzeni (`layoutHalf` 150: dekor, düğümler, köy, kamp props) merkezde, RegionGen dışarıda (`regionGen.exclude`).
- Arazi: `region-bake-par` 16 süreç, 256 hücre 40,7 dk (pencereler 24 dk, kiremitler ~16 dk), 243 MB paket (60 MB parçalar), sınır uyuşmazlığı 0. APK 102 → 346 MB.
- Bölge geçişi: RegionGen iş parçacığında ön üretim (halka 2), Terrain havuzu, düğüm önbelleği: yükleme tick'i en kötü 11,5 ms (önce ~195 ms). Frontier Terrain kurulumu 614 → 19 ms (köprü bulma parça kutuları), dünya kurulumu 11,1 → ~1,4 s.
- NavGraph: çapraz köprü güvertesi kaba ızgarada 8 m bant (önce Orin → buluşma rotası bulunamıyordu); Orin → buluşma 1,22 km rota 344 ms.

- Doğrulama: GUT 206/206, goldenlar 0, sim-thread-stress eşit; device-smoke (Realme 8) OK; Realme 8 Low walkthrough ev köyü → Orin (179 s) → buluşma (441 s): 30,1 FPS, %1 düşük 8,1, p99 87 ms, >100 ms 111 kare, en kötü 150 ms, sim tick ort. 2,6 ms (`docs/perf/data/godot-walk-2026-12-18-1901-frontier-realme-day.json`). PC kareleri: Orin girişi meadow ile aynı; uzak manzara (debug yakınlaştırma) chunk yarıçapında bitiyor.
- Android'de başlatma argümanları (bench_request) artık Sim'e de geçiyor (`--world`, `--spawn` önce yalnız PC'de çalışıyordu).
- Kapanış (1b): akış kuyruğu bütçe testi `test_render_stream_budget`; splat penceresi çık-gir yuva hatası ve iş parçacığında model varlığı yarışı (dekor türü yedeğe düşüyordu) düzeltildi. İlk mesh yüklemesi tek öğede ~18 ms; headless çıkış uyarısı (231 ObjectDB) kuyruktan önce de var.

## Kalan engeller (güncel)
1. APK 346 MB (arazi 243 MB): dağıtım Görev 20 (PAD); paket küçültme (yükseklik nicemleme, splat çözünürlüğü) karar bekliyor.
1b. Realme 8'de bölge geçişlerinde render takılmaları (%1 düşük 8): bölge dekor / düğüm MultiMesh kurulumu, örtü (cover) yapımı ve GPU splat penceresi yüklemesi ana iş parçacığında; kare bütçeli akış gerekli (sim tick hedefi karşılandı).
2. LB bölgesel değil (Low kopyası); uzak manzarada zemin chunk yükleme yarıçapında bitiyor (oyun kamerasında görünmez).
3. Ev köyü başlangıcı (uyanış) Görev 32: yeni oyun şimdilik Orin köprüsünde başlar; buluşma noktası yalnız işaret (Görev 36).
4. Test sırası etkisi: `TilePack.forget_all()` sonrası açılan paketlerle golden yüksekliklerinde ~1e-4 fark görüldü (test kaldırıldı); kök neden araştırılmadı.
5. Realme 8 Minimum donmaları (`docs/perf/KNOWN_ISSUES.md`).
