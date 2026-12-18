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
