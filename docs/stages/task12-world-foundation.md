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
