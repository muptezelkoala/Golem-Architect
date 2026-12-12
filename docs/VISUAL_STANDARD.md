# Görsel standart (Aşama 29) — her varlık bu kurallarla ölçülür

Taban: Aşama 28 tuğla duvar/kemer pilotu (`tools/art/blender/ruins.py`). Hedef gerçekçi PC oyunu değil: tutarlı, dokulu,
karanlık fantezi; 60 FPS (Tab S10 FE). Hazır varlık yok: model ve doku `tools/art/` betikleriyle seed'li üretilir.

## 1. Malzeme
- Her model UV'li ve PBR: albedo + normal (OpenGL, Godot'ta `normal_map=1`) + ORM (R AO, G roughness, B metal). **Yalnız vertex rengi YASAK**
  (vertex rengi yalnız ton/AO/yosun çarpanı olabilir).
- Aile başına tek malzeme (`data/art/pbr.json`, `ArtDirector.pbr_mat`); glTF yüzey adı = aile. Ateş/parıltı emisyonu yalnız ayrı yüzey.
- Doku yapılı olmalı: kaya katmanı, kırık, çatlak, tuğla/derz, ahşap damarı, toprakta taş/kök/yaprak. **Benekli gürültü dokusu YASAK**
  (ölçü: doku tek başına fbm/Worley ise reddedilir; en az bir yapısal öğe ve yükseklikten türeyen normal zorunlu).

| Malzeme | Albedo sRGB lüma (min–maks) | Roughness | Metal |
|---|---|---|---|
| Kaya, taş tuğla | 0,10–0,38 | 0,70–0,95 | 0 |
| Toprak, çamur, yaprak | 0,06–0,30 (ıslak −%30) | 0,55–1,0 (ıslak 0,25–0,5) | 0 |
| Ahşap | 0,08–0,32 | 0,60–0,90 | 0 |
| Demir (paslı) | 0,10–0,30 | 0,45–0,85 | 0,3–0,9 |
| Kumaş (çadır, sancak) | 0,08–0,40 | 0,80–1,0 | 0 |
| Kemik, beyaz sıva/sütun | **en çok 0,55** | 0,60–0,85 | 0 |
| Su | koyu 0,02–0,08 | 0,05–0,15 | 0 |

Açık albedo üst sınırı 0,55 (kemik, beyaz sıva, kumaş ateş yanında patlamasın); sahnede `art_grade` ayrıca 0,62'de yumuşak keser.

## 2. Model
- Kenarlar pahlı (bevel ≥ 1 segment, en küçük kenarın %3–8'i); düz kutu/silindir silüeti yok, kırık/aşınmış kenar.
- Zemine oturma: taban zemine en az 5 cm gömülü (havada duran top/kaya yok); dibinde pişmiş AO.
- Tek ölçek sistemi (1 u = 1 m):

| Varlık | Yükseklik (m) | Not |
|---|---|---|
| Golem | 2,4–2,6 | Oyuncu; en iri insansı |
| İskelet (minion/rogue/warrior) | 1,8–1,85 | Kaptan 2,2 |
| İnsan (köylü, NPC) | 1,65–1,75 | Baş = boy/7,5 |
| Kapı (ev) | 2,0–2,2 | Golem eğilerek sığar |
| Ev duvarı / çatı tepesi | 2,8 / 5,0–5,5 | |
| Sandık / fıçı | 0,8 / 1,0 | |
| Meşale direği / fener | 2,4 / 2,7 | |
| Çam / kuru ağaç | 5–6 / 4–5,5 | |

## 3. Doku yoğunluğu (texel/m)
- Oyun kamerasında 1 ekran pikseli ≈ 1,5–2 cm: yakın varlıklar ≥ 256 texel/m (512 doku 2 m'lik yüze), zemin ≥ 128 texel/m + detay.
- Büyük yüzeyler (zemin, uçurum, duvar): döşenebilir doku + makro renk değişimi + detay normal; tek doku tekrar periyodu < 4 m ise
  stokastik döndürme/karıştırma zorunlu.
- Dik yüzeyde dünya-XZ UV yasak: triplanar (dünya Y'sine hizalı katman) veya UV'li ayrı model; gerilme oranı ≤ 1,5.

## 4. Bütçe (üçgen / doku, oyun içi)

| Kategori | Üçgen (LOD0) | LOD1 (≥ 35 m) | Doku |
|---|---|---|---|
| Golem | ≤ 4 k | – | 1024 kendi bake |
| Karakter (iskelet, köylü) | ≤ 2,5 k | ≤ 1 k | aile 512 |
| Yapı (ev, harabe, köprü) | ≤ 5 k | ≤ 2 k | aile 512 + trim |
| Props (sandık, araba, mangal) | ≤ 3 k | ≤ 1 k | props trim 512 |
| Kaya / uçurum kayası | ≤ 1,5 k | ≤ 600 | rock 512 |
| Ağaç | ≤ 2 k | ≤ 800 | kabuk/yaprak 512 |
| Zemin örtüsü (çakıl, dal, ot) | ≤ 60 | – | zemin dizisi |

Sahne: ≤ 280 çizim çağrısı, ≤ 500 k primitif (64 düşman bench), GPU ≤ 10 ms.

## 5. Işık ve renk
- Sıcak renk yalnız ateşte; sancak kırmızısı tek doygun vurgu. Vuruş flaşı nötr, kenar ağırlıklı, ≤ 0,12 s, renk kayması yok.
- Gece okunurluk: ışık havuzu/karanlık kontrastı (ART_DIRECTION ölçüsü).

## 6. Kontrol yöntemi (her varlık, her aşama)
1. `--model-sheet <aile>`: sabit kamera yakın plan + oyun mesafesi, gündüz ve gece (`tools/art/device-shot`).
2. Oyunda aynı kamera konumundan önce/sonra (`--shot <yer> --time 11|23 --time-scale 0`, yakın plan `--zoom 0.4`).
3. Ölçülenler: üçgen ve doku boyutu (`docs/art/ASSET_AUDIT.md` betiği), albedo lüma aralığı (doku ortalaması ve %98),
   UV var/yok, normal haritası içe aktarma bayrağı (`test_pbr_assets`).
4. Uymayan varlık ASSET_AUDIT'te "uymuyor" kalır; otomatik "tamam" yok.
