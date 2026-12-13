# Zemin tanısı (Aşama 32, madde 0b)

Aşama 31.1 sonu zemininin kök nedenleri. Her bulgu kod ve ölçümle doğrulandı ya da düzeltildi. Ölçüm: haritada 2 m ızgarada
yürünebilir zemin (su ve kaya dışı, 20 759 nokta).

| # | Bulgu (prompt) | Durum | Kanıt |
|---|---|---|---|
| 1 | Kabartma ±1,45 m / 64 m dalga + ±0,5 m / 26 m; pratikte düz, mikro kabartma yok | **Doğru** | `world.json terrain.hills` [1,45 / 64, 0,5 / 26]. Düzlükler (köy 15 m, merkez 7 m) tepeyi %90, yol çevresi %50 bastırır. Yürünebilir yükseklik −1,65..+3,86 m (uçlar dere yatağı ve uçurum eteği). Eğim: %24 < 0,02, %51 0,02–0,05, %21 0,05–0,1, %3 0,1–0,3, %1 ≥ 0,3. 1 m altında biçim yok: kayma, oyuk, sırt, birikinti yok. |
| 2 | Düşük/Orta'da normal haritası yalnız baskın katmanda, karo kenarında düzleşir | **Doğru, ama yalnız Düşük/Orta değil: üç kademede de böyle** | `view.json` `terrainDetail` Düşük, Orta ve Yüksek'te 0. Yol 1 (tam normal) hiçbir kademede açık değil. `lite_normals` bloğu baskın katmanı A ızgarasında bir kez okur, A hücre kenarına doğru (0,3–0,48) düze iner. Dolayısıyla karo kenarı ve ikinci katman hep düz. |
| 3 | Ağırlıklar 1 m köşe başına; piksel başına en güçlü 2 katman | **Doğru** | `world_view._chunk_arrays`: CHUNK 16 / RES 16 = 1 m (uçurum chunk'ında 0,5 m). COLOR + CUSTOM0/1 içinde 12 ağırlık var. Shader'da `b1/b2` seçilir, `b3` çıkarılır; ancak 2 katman çizilir. Bölge sınırı 1 m köşe ızgarasını gürültüyle bozar. |
| 4 | 90° dönüşlü stokastik döşeme deseni kırar | **Düzeltme: 31.1'den beri 8 yön** (4 dönüş × ayna, A/B ızgara çapraz geçiş) | `rot4` + `layer_sample`. Desen yakında kırılıyor. Uzakta 2,6–4 m karo ve aynı fotoğraf yine okunur, çünkü katman yeri şekle bağlı değil (madde 6). |
| 5 | Fotoğraf albedonun üstünde 8–9 şekilden bağımsız gürültü renk katmanı | **Doğru (9)** | `mcr` makro (0,008), `wetf` içinde `mcr`, `hue` sürüklenme (0,0031), `pm` 40–60 m leke (2 doku), `lane` patika, su birikintisi (`fn`·`mcr`), döşeme tonu `pq`, döşeme kiri `pr`, bulut gölgesi. Bulut dışında hiçbiri yükseklik, akış ya da eğimden gelmiyor. Bölge sınırını da `e1/e2/fn` gürültüsü çiziyor. |
| 6 | Ot kartları Blender atlası, fotoğraf değil | **Doğru** | `tools/art/blender/ground.py clutter_atlas()` → `ground_clutter.png` 1024. Çizilmiş tutam, yabani ot, yaprak ve dal; fotoğraf değil. Taşlar chunk başına prosedürel model. |
| 7 | Yol boyalı maske, geometri değil | **Doğru** | `Terrain.sample`: `out_path` mesafe maskesi. Yol yüksekliği yalnız tepeyi %50 bastırır: çukur, set, kenar sırtı yok. Döşeme `biomes.json` katmanı. `UV.x` = yol uzaklığıyla iz ve şerit boyanıyor. UV dünya XZ, yol yönüne hizalı değil. |

## Ek bulgular
- **Dağılım alanı tek ölçekli.** Nem, çukur (4 m Laplace) ve eğim köşe başına, 1 m kabartma üstünde hesaplanıyor. Kabartma düz
  olduğu için "ekoloji" pratikte gürültü ve mesafe alanlarından geliyor (yol, su, yerleşim).
- **Sim yüksekliği.** `Terrain.sample` her çağrıda analitik hesap yapıyor (tepe gürültüsü, düzlük, yol ve dere en yakın parça,
  köprü). Sim yalnız varlık `y` değeri için kullanıyor (`SimMath.quantize`). Yürünemezlik su + uçurum bit haritası; eğim sim'de yok.
- **Kayalar.** Uçurum yüzü triplanar kütüphane kayası. Serbest kaya, kayşat ve yarı gömük blok yok.

## Sonuç → Aşama 32 planı
1. **Yükseklik** önceden pişmiş yükseklik haritasından gelir: C üreteci `tools/terrain/` → `godot/data/terrain/`. Çok ölçekli
   kabartma + hidrolik/termal erozyon. Yer tutucular sabit: yol ve yerleşim yumuşak platform, dere yatağı oyulmuş. Sim dosyayı
   deterministik bilineer float32 okur.
2. **Dağılım** erozyon çıktılarından (akış, tortu, eğim, içbükeylik, nem) 0,25–0,5 m splat. Piksel başına 3–4 katman. Gürültü
   renk katmanları kalkar (bulut gölgesi kalır).
3. **Yol** geometri olur (gömük, kenar sırtı, yön UV'si, kenar geçişi, yakında gerçek taş).
4. **Örtü** CC0 fotoğraf kartlarıyla, erozyon/nem öbekleriyle.
5. **Kayalar** dik ve aşınmış yerden çıkan doğal kaya ailesi + kayşat.
