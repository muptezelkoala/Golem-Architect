# Aşama 32.3 (otlar ve küçük bitkiler): durum özeti + uygulama planı (TASLAK, kullanıcı onayı bekliyor)

Yazıldı: 2026-12-14, 32.2.1 kapanışında. Kod yazılmadı. Kurallar: `docs/stages/stage-32-rules.md` (Aşama 32 kuralları + zemin
kuralları 1-10), CLAUDE.md kural 4 (zemin dolgusu), `docs/stages/stage-32.5-notes.md`.

## 1. Mevcut 32.3 tanımı

Ayrıntılı bir 32.3 tanımı yazılmamış. Bilinenler:
- 32.2 kapsamı: "Otlar (32.3), otomatik kademe ve kamp yayı (32.4) bu adımda YOK"; "Z3 seyrek çimen: 3D ot kartları 32.3'te".
- CLAUDE.md kural 4 (Aşama 32): küçük ot tutamları ve küçük yabani bitkiler CC0 fotoğraf tabanlı kartlar; çakıl, küçük taş, kök,
  dal, yaprak CC0 fotogrametri (mobil için sadeleştirilir); çalı, ağaç, büyük bitki YALNIZ projeye özgü model.
- 32.2.1 K3 farkları: "bitki örtüsü: K3'te çim tutamları, eğrelti, yosunlu kaya; bizde çim yalnız doku → 32.3".
Bu belge 32.3 tanımının önerisidir; onaylanınca `docs/stages/stage-32.3.md` olarak sabitlenir.

## 2. İlgili kurallar (özet)

| Kural | 32.3'e etkisi |
|---|---|
| Lisans CC0 / CC BY, sources.json + sha256 + CREDITS | ot kaynakları sources.json'da olmalı (şu an değil, bkz. 4) |
| Gerçekçi karanlık fantezi; parlak doygun yeşil yok | sarı çiçekli kartlar (karahindiba, kırlangıçotu) gözden geçirilir |
| Fiziksel ölçek, gerçek dışı büyütme yok | tutam boyu 10-45 cm, yaprak 3-8 cm, dal 20-60 cm |
| Sert sınır / yama görünümü yok | örtü kümeleri gürültüyle, sınırları zemin geçişlerini izler |
| Bir bölgede tek mevsim/iklim paleti | ot rengi Z1/Z3/Z6 paletinden; ortak renk düzeltmesi |
| Her özellik kademeye bağlı; Düşük'te kapanır ya da sadeleşir | Düşük şu an örtüsüz; Realme 8 Düşük FPS korunur |
| Görsel doğrulama kare kare, sayısal benzerlik kabul değil | N-4 önce/sonra + sabit kamera noktaları |
| Mekanik, sim, kamera, arayüz değişmez | örtü yalnız render, chunk worker içinde |

## 3. Mevcut ot sisteminin teknik durumu

- **Kod:** `godot/render/ground_clutter.gd` (516 satır, `GroundClutter.build`), chunk worker'da (iş parçacığı güvenli, saf) chunk
  başına iki birleşik yüzey: (1) opak taş/çakıl (yordamsal köşeli kaya, triplanar kaya dokusu, gömük taban, alt AO);
  (2) alfa kart yüzeyi (çapraz dikey kart: ot ve yabani bitki; zemine yatık kart: dal). `_grass_clumps` (32.1): 2,4 m ızgarada
  küme merkezi, küme başına 2-14 tutam, ortada uzun, kümeler arası boşluk. Yerleşim katman ağırlıklarından (grass, dry_heath,
  moss, leaf_litter, gravel, scree, paving...), pişmiş nem/akış alanından (`TerrainBake`), yol uzaklığından, yerleşim çiğnemesinden.
  Pilot alanda yol taşları gerçek ağ. Olasılık katsayıları koda gömülü (kural 1 data-driven ihlali; 32.3'te JSON'a taşınmalı).
- **Shader:** `render/shaders/clutter_card.gdshader`: alfa scissor + keskin alfa, golemden uzaklıkla dither solma (fade_near/far),
  gölgesiz, dipte pişmiş AO, yalnız uçta rüzgâr, tek ortak renk düzeltmesi (sat 0,55, kuru koyu ton). Işık: kart normali düz;
  arkadan ışık geçirme (translucency) yok.
- **Atlas:** `godot/assets/terrain/cover_atlas.png` (4×2 hücre, 512 px, 1 MB) + `cover_atlas.json`, Blender'da
  `tools/terrain/cover_cards.py` ile fotoğraf albedosundan render (boyama yok).
- **Kalite** (`godot/data/art/view.json`): Düşük `clutter 0` (örtü yok); Orta `0.3`, solma 9/15 m; Yüksek `0.4` + ikinci bitki
  adayı (`clutterExtra`); genel `fadeNear 12 / fadeFar 20 / radius 22`.
- **Deneme alanı:** N-4 (`debug/ground_trial.gd`) örtü çizmiyor; GroundClutter haritanın GroundLayers ağırlıklarına bağlı.

## 4. Kullanılan varlıklar

| Hücre | Kaynak (Poly Haven, CC0) | Tür | Not |
|---|---|---|---|
| 0, 2 | grass_medium_01 (kuru), ön + yan | ot | iyi; tek tür, tekrar riski |
| 1 | grass_medium_02 | çayır otu | daha yeşil |
| 3 | nettle_plant | yabani bitki | nemli kenar |
| 4 | weed_plant_02 | yabani bitki | |
| 5 | dandelion_01 | yabani bitki | sarı çiçek: karanlık fanteziye aykırı olabilir |
| 6 | celandine_01 | yabani bitki | sarı çiçek: aynı |
| 7 | dry_branches_medium_01, üstten | dal | |
| — | yordamsal köşeli taş (ağ), triplanar kaya | taş/çakıl | kural 4'e göre fotogrametri olmalı |

**Kayıt açığı:** bu 7 kaynak CREDITS.md'de var ama `tools/assets/sources.json`'da yok (adres + sha256 kilidi yok);
`cover_cards.py` önbellekteki adlarla (`cover_grass_a` ...) çalışıyor. 32.3'ün ilk işi: `cover` grubu resolve.py → sources.json → fetch.sh --lock.

## 5. Performans bütçesi

| Ölçü | Şimdiki | 32.3 sınırı (öneri) |
|---|---|---|
| Realme 8 Düşük (harita) | ~30 FPS (32.1), örtü yok | düşmez; Düşük'te örtü yalnız ölçülerek ve ≤ 1 ms ise |
| Realme 8 Düşük (N-3 deneme) | 56 FPS, GPU 14,3 ms | aynı alan örtülü ölçülür, rapor satırı |
| PC Orta (1680×1050) | N-4 0,48 ms GPU | örtü eklentisi ≤ +0,3 ms (alfa overdraw ölçülür) |
| Çizim çağrısı | chunk başına 1 kart + 1 taş yüzeyi | değişmez (atlas tek doku) |
| Üçgen | kart 4, taş ≤ 60 (VISUAL_STANDARD) | chunk başına üst sınır JSON'da |
| Doku belleği | atlas 1 MB PNG (2048×1024) | 2048×2048'e kadar (ETC2 ≈ 4 MB→ sıkıştırılmış ~2,7 MB) |
| Tablet | yok, beklemede | — |

## 6. Uygulama planı (öneri)

İki adım: **32.3a** aday + deneme alanı (haritaya uygulanmaz, seçim için DUR), **32.3b** seçilenlerin haritaya uygulanması.

**32.3a**
1. **Kayıt düzeltmesi:** mevcut 7 kaynak `sources.json` grup `cover` (sha256 kilitli); `cover_cards.py` fetch önbelleğinden okur.
2. **Aday taraması (CC0 Poly Haven bitki modelleri + ambientCG/PH fotogrametri):**
   - ot tutamı 4-6 aday (kuru, yarı kuru, seyrek ince yaprak; boy 10-45 cm);
   - küçük yabani bitki 4-6 aday (ısırgan, yabani ot, küçük eğrelti?, ölü bitki sapı; sarı/parlak çiçek yok);
   - zemin dolgusu: çürük yaprak kümesi, dal, kök, küçük taş/çakıl (fotogrametri, sadeleştirilmiş).
   Aday kartları aynı ortak renk düzeltmesinden; her aday N-4'te golem yanında yakın plan + oyun uzaklığı.
3. **Atlas:** 4×4 hücre (2048²), hücre başına fiziksel boyut `cover_atlas.json`'da (büyütme yok); her tür için 2-3 varyant (tekrar).
4. **Yerleşim kuralları veriye:** `godot/data/art/cover.json` (yeni): malzeme → örtü türü olasılıkları, küme boyutu, boy aralığı,
   yol/patika merkezi seyreltme, kaya dibi/ağaç kökü yoğunlaştırma, nem/akış katsayıları. Katman adları biyomdan; 32.5'te Z1-Z6
   biyoma girince yalnız eşlem değişir. K3'e göre hedef: patika kenarında ve taş aralarında tutam, kaya dibinde yoğun, yol
   ortasında seyrek, kümeler arası çıplak toprak, tutam boyu ve yönü değişken.
5. **Kart aydınlatması:** normal yukarı bükük (yumuşak, düz kart parlamasız), alacakaranlık/fener için hafif arkadan geçirgenlik
   (Orta/Yüksek), Düşük'te kapalı. Renk biyom paletinden (Z3/Z1/Z6 tonları), parlak yeşil yok.
6. **Deneme alanına bağlama:** `ground_trial.gd` N-4 ağırlıklarını GroundLayers adlarına eşleyip aynı `GroundClutter.build`'i
   çağırır (debug; üretim kodu değişmeden). `tools/art/n4-compare` ile önce/sonra kareleri.
7. **Kademe:** Düşük 0 (ya da ölçülürse golemin 6 m çevresinde çok seyrek, ≤ 1 ms); Orta yoğunluk/solma ayarı; Yüksek + varyant.
8. **Aday sayfası** `docs/art/stage-32/cover/README.md`: aday kareleri, yorum, öneri, N-4 önce/sonra, ölçüm. Seçim şablonu. **DUR.**

**32.3b** (seçimden sonra)
9. Seçilen kartlar atlasa; `cover.json` haritaya; sabit kamera noktaları (köprü, kamp, köy, vahşi alan, su; 12:00 / alacakaranlık /
   gece; oyun uzaklığı + yakın plan) önce/sonra; N-4 önce/sonra.
10. Doğrulama: godot-check + goldenlar, device-smoke, walkthrough gündüz + gece, Realme 8 Düşük ve PC Orta ölçümü, commit + push, CI.

## 7. Kullanıcı kararı gereken konular

1. 32.3'ü a (aday + deneme, DUR) / b (haritaya uygulama) diye ikiye bölmek uygun mu?
2. Sarı çiçekli kartlar (karahindiba, kırlangıçotu) çıkarılsın mı, koyu/kuru türlerle değiştirilsin mi?
3. Küçük eğrelti "küçük yabani bitki" (CC0 foto kart) sayılır mı, yoksa büyük bitki gibi yalnız projeye özgü model mi?
4. Küçük taş/çakıl: yordamsal köşeli taşlar kural 4'e göre fotogrametriyle değiştirilsin mi (32.3'te mi, Aşama 33'te mi)?
5. Düşük kademede çok seyrek yakın örtü denensin mi (ölçülerek), yoksa Düşük örtüsüz mü kalsın?
