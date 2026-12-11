# Aşama 23.6: karanlık fantezi seçim sayfası

Tüm görüntüler tabletten alındı: tam ekran, Orta kalite, 1280 px. Seçimi aşağıdaki **SEÇİM TABLOSU**na yaz
(ya da `godot/data/art/choices.json` içindeki `choice` alanlarına). Seçim boşken oyun geçici olarak **S1 + V1**
kullanır. Bu bir varsayılan değil, yalnız yer tutucudur. Kilitleme Aşama 23.7'de yapılacak.

Bütün model ve dokular `tools/art/` betikleriyle üretildi. Hazır (indirilmiş) varlık yok. Yeniden üretmek için:
`tools/art/make-all`. Debug'da denemek için: `--style s2`, `--variant golem=V3,trees=V2`, `--corruption 0`,
`--model-sheet <aile>`.

## Stiller

Üç stilde de aynı yerleşim kullanıldı (dünya ve golden'lar değişmedi). Görüntüler corruption = 1 (Bone Lord işgali) ile alındı.

| Stil | Zemin dokuları (taban / toprak / yol / bitki) | Bitki örtüsü | Işık / sis / renk |
|---|---|---|---|
| **S1 Lanetli orman** | yosun, kara toprak, çamur yol + gömük taşlar, iğne yaprak + kök | sık koyu çam, ölü ağaç, çalı | soğuk soluk güneş, alçak yeşilimsi sis, doygunluk 0,6 |
| **S2 Kül toprakları** | kül, yanık çatlak toprak, cüruf taşı yol, kömür + kor (parıltı) | kömürleşmiş ağaç (kor çatlakları), kütük | is kahvesi ışık, kalın gri sis, kor parıltısı, doygunluk 0,5 |
| **S3 Gotik harabeler ve bozkır** | soğuk toprak, kırağılı gri toprak, kesme taş yol, kuru funda | boğumlu ağaç, funda, harabe sütun ve kemer | mavi ay ışığı, soğuk sis, doygunluk 0,55 |

Ortak öğeler: golemin mavi nokta ışığı ve enerji çizgileri, düşman gözlerinde rütbe rengi (minion açık mavi,
rogue yeşil, warrior turuncu, mage mor), kenar ışığı, meşale ve pencerelerde sıcak ışık.

| Konum | S1 | S2 | S3 |
|---|---|---|---|
| Köprü | ![](S1-kopru.png) `S1-kopru` | ![](S2-kopru.png) `S2-kopru` | ![](S3-kopru.png) `S3-kopru` |
| Orman / doğa içi yol | ![](S1-yol.png) `S1-yol` | ![](S2-yol.png) `S2-yol` | ![](S3-yol.png) `S3-yol` |
| Harap köy | ![](S1-koy.png) `S1-koy` | ![](S2-koy.png) `S2-koy` | ![](S3-koy.png) `S3-koy` |
| Kamp savaşı | ![](S1-kamp.png) `S1-kamp` | ![](S2-kamp.png) `S2-kamp` | ![](S3-kamp.png) `S3-kamp` |

**Corruption (S1, harap köy):** 1 = işgal (karanlık, sisli, soğuk), 0 = kurtarılmış (sis açılır, ışık ısınır).
Oynanışa bağlanması Aşama 28'de.

| corruption 1 | corruption 0 |
|---|---|
| ![](S1-corruption-1.png) `S1-corruption-1` | ![](S1-corruption-0.png) `S1-corruption-0` |

## Modeller

Her sayfada satırlar V1 / V2 / V3. Sütunlar: ön, yan, arka, 3/4; karakterlerde ek olarak yürüme ve saldırı (köylüde bekleme) kareleri.
Bütçe: karakter ≤ 5000, bina ≤ 3000 üçgen; dokular 512 px, ETC2, mipmap.

| Aile | V1 | V2 | V3 | Üçgen (V1 / V2 / V3) |
|---|---|---|---|---|
| Golem | kaba kaya | yontma bloklar, rün taşı | katmanlı arduvaz + mavi kristal | 1152 / 540 / 1452 |
| İskelet asker | paslı kılıçlı çıplak kemik | miğfer, zırh, kalkan, balta | kadim koyu kemik, kapüşon + pelerin, mızrak | 2096 / 2372 / 2160 |
| Köylü | kapüşonlu pelerin | tunik, önlük, hasır şapka | yırtık battaniyeli mülteci | 340 / 372 / 364 |
| Köy evi (sağlam / harap) | yarı ahşap, saman çatı | taş kulübe, arduvaz çatı, baca | gotik kara tahta, dik çatı | 314–816 / 434–936 / 386–984 |
| Köprü (1 m kit) | kalas + halat | taş blok + korkuluk duvarı | kara kereste + demir + sivri direk | ~100 |
| Ağaç seti | dolgun | seyrek / çarpık | uzun / ince | çam 318 / 252 / 360 |
| Kaya + harabe | aşınmış yuvarlak | keskin köşeli | katmanlı + yosun | 48–372 |
| Çit / kapı / kuyu / meşale | kaba ahşap + halat | taş + demir (mangal) | Bone Lord: kara ağaç, kemik, kafatası | 72–528 |
| Yerdeki uzuv (ganimet) | taş uzuv + rün bandı | kemik + demir + çekirdek | kristal damarlı | 256 / 270 / 288 |

![](model-golem.png) `golem` · ![](model-skeleton.png) `skeleton` · ![](model-villager.png) `villager`

![](model-house.png) `house` · ![](model-bridge.png) `bridge`

![](model-trees.png) `trees` (çam, ölü, kömürleşmiş) · ![](model-trees2.png) `trees2` (boğumlu, funda, çalı, ot, kütük)

![](model-rocks.png) `rocks` · ![](model-ruins.png) `ruins` (kemer, sütun) · ![](model-props.png) `props` (kuyu, kapı, çit, meşale)

![](model-loot.png) `loot` (nadirlik parıltısı: sıradan gri, nadir mavi, efsanevi turuncu; malzemeye göre geçici eşleme, ganimet tasarımı Aşama 23.7)

Kodlar seçimde aile + varyant olarak yazılır (ör. `golem-V3`, `trees-V2`).

## Yol düzeltmesi

| Önce (Aşama 23.5) | Sonra (Aşama 23.6, S1) |
|---|---|
| ![](yol-oncesi.png) `yol-oncesi` | ![](yol-sonrasi.png) `yol-sonrasi` |

**Kök neden:** dokular malzemeye koddan atanıyordu. Bu yüzden Godot 3B kullanımını algılamadı ve dokuları
mipmap'siz, sıkıştırmasız içe aktardı. Buna yüksek frekanslı çakıl fotoğrafı, sert maske kenarı ve %75 çözünürlük
eklenince yol kumlu ve kıpır kıpır göründü.

**Düzeltme:**
- `project.godot` importer_defaults: tüm dokular mipmap ve VRAM sıkıştırmasıyla (ETC2) içe aktarılır.
- Anizotropik süzme: arazi, model, golem ve düşman gölgelendiricilerinde.
- Üretilmiş, düşük frekanslı yol dokusu; 1/0,14 m döşeme.
- Yumuşak kenar geçişi + makro kırılma.

## SEÇİM TABLOSU

| Aile | Seçenekler | Seçim |
|---|---|---|
| Dünya stili | S1 / S2 / S3 | |
| golem | V1 / V2 / V3 | |
| skeleton | V1 / V2 / V3 | |
| villager | V1 / V2 / V3 | |
| house | V1 / V2 / V3 | |
| bridge | V1 / V2 / V3 | |
| trees | V1 / V2 / V3 | |
| rocks (+ ruins) | V1 / V2 / V3 | |
| props | V1 / V2 / V3 | |
| loot | V1 / V2 / V3 | |
