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
