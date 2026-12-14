# Aşama 32.2.1: fiziksel ölçek, Z6 yosunlu orman zemini, K-3 / K-4, doğal deneme alanı

Spec: `docs/stages/stage-32.2.1.md`. Ana haritaya, üretim kamerasına ve oyun shader'larına hiçbir şey uygulanmadı.
Kareler debug deneme alanından (`--ground-trial`, x = 600, harita dışı) ekran dışı sabit çözünürlükte (1680×1050) alındı ve
1600 px JPG'ye çevrildi. Dokular depo dışında (`golem-cache/cand`) duruyor; referanslar (kamp.png, K3.png) repoya girmedi.

Kare adları: `a` oyun uzaklığı 12:00 · `b` 18:30 alacakaranlık · `c` yakın plan (zoom 0.4) · `n` 23:00 gece + fener ·
`L` öneki Düşük kalite (ucuz 2 örneklemeli yol) · `B` soneki kamera B. Ölçüm: `fps.txt` (PC GPU ms), kamera: `cam.txt`.
Yeniden üretme: `PHYS=1 [LAYOUT=k3|natural] [COMBO=..] tools/art/ground-trial CAND_DIR OUT KODLAR KARELER`.

## D. Fiziksel ölçek (seçilen 5 + Z4-E)

| Tür | Tarama | Kaynak fiziksel boyut | Kullanılan karo | Gerekçe | En görünür ayrıntı (gerçek) | Oyundaki karo (32.1) | Büyütme |
|---|---|---|---|---|---|---|---|
| Z1-A orman toprağı | PH mud_forest | 2.35 m | **2.35 m** | tarama boyutu | yaprak 3–6 cm, fide 5–10 cm | 4.8 m | ×2.0 (yaprak 6–12 cm) |
| Z2-C taş döşeme | PH monastery_stone_floor | 1.8 m | **1.8 m** | tarama boyutu, 7 m yasak | levha 20–60 cm, derz 1–3 cm | 4.2 m | ×2.3 (levha 0.5–1.4 m) |
| Z3-E seyrek çim | ACG Ground037 | 2.1 m | **2.1 m** | tarama boyutu | ot/yosun tutamı 1–3 cm, yama 30–50 cm | 3.2 m | ×1.5 |
| Z4-A çamurlu çakıl | PH brown_mud_rocks_01 | 1.3 m | **1.3 m** | tarama boyutu | çakıl 1–4 cm, en büyük taş ≈ 6 cm | 3.5 m | ×2.7 (taş 16 cm) |
| Z5-A ıslak çamur | PH brown_mud_03 | 1.3 m | **1.3 m** | tarama boyutu | ayak izi / tekerlek izi 10–25 cm | 3.5 m | ×2.7 (iz 70 cm: yanlış) |
| Z4-E dere taşı (ikincil) | PH ganges_river_pebbles | 2.16 m | **2.16 m** | tarama boyutu | çakıl 3–7 cm | — | — |

Kareler: `Z*_fiz_a.jpg` (oyun uzaklığı), `Z*_fiz_c.jpg` (golem yanında yakın plan; golem ≈ 2.2 m, kaya ölçek için).
**Uyumsuzluk:** 32.1 oyun karoları taramaları ×1.5–2.7 büyütüyor (en kötüsü Z5 ayak izi, Z2 levha, Z4 taş).
**Düzeltme:** bu aşamanın bütün kareleri fiziksel boyutta (`PHYS=1`, `meta.json size_m`); üretim karoları ana haritaya
dokunulmadığı için 32.5'te biyoma girerken bu tablodaki değerlerle ayarlanır (`docs/stages/stage-32.5-notes.md`).
Fiziksel ölçekte 1.3 m'lik Z4-A / Z5-A oyun uzaklığında hafif tekrar gösteriyor: çözüm büyütme değil 32.5'in makro
varyasyonu / karo kırma.

## E. Z6 yosunlu orman zemini (6 aday, ortak düzeltme, fiziksel ölçek)

| Kod | Kaynak | Boyut | Yorum |
|---|---|---|---|
| Z6-A | PH forest_leaves_02 | 3.0 m | Kahverengi yaprak + yer yer yosun, gerçek orman tabanı; ama Z1-A ile aynı ton ve yaprak dili, ayrışmıyor. |
| Z6-B | PH brown_mud_leaves_01 | 1.3 m | Çamur + yaprak + az yosun, iyi nem; 1.3 m'de çapraz desen tekrarı oyun uzaklığında okunuyor. |
| Z6-C | ACG Moss003 | 2.0 m | Düz, doygun yeşil halı yosunu: çim gibi parlak, hedefin tersi. **Elendi.** |
| Z6-D | ACG Ground068 | 2.0 m | Kahverengi toprakta zeytin yosun damarları, taşlı; iyi karışım, gündüz biraz sıcak/kızıl. |
| Z6-E | ACG Ground001 | 2.0 m | Koyu zeytin-gri, nemli toprak üstünde ince yosun; parlak değil, çim gibi değil, Düşük'te de koyu kalıyor. |
| Z6-F | ACG Ground020 | 2.0 m | Gri toprak + dağınık yaprak; yosun çok az, Z6 yerine soğuk toprak gibi okunuyor. |

**1. öneri: Z6-E** (hedefe en yakın: koyu zeytin, nemli, toprakla karışık; Z1'in kahvesinden belirgin ayrışır).
**2. öneri: Z6-D** (daha çok toprak ve damar yosunu; sıcak tonu 32.5'te ortak düzeltmeyle soğutulabilir).
**Z6 ile Z1 ilişkisi:** Z1-A açık orman toprağı (kahve, yaprak), Z6 gölgeli ve nemli alt katman. Z6 Z1'in yerine geçmez;
Z1'in içinde kaya dibi, ağaç kökü, gölgeli çukur maskesiyle yer yer görünür (J5). Z6-A Z1'e fazla benzediği için seçilmedi.
Kareler: `Z6-*_{a,b,c,La}.jpg`.

## F. K-3 ve K-4 (düz alan, gürültülü yumuşak maskeler)

K-3 = Z1-A toprak, Z2-C yol, Z3-E çim, Z4-A çakıl, Z5-A çamur (fiziksel karolar 2.35/1.8/2.1/1.3/1.3 m). Yol ortada
kıvrımlı, solda toprak, sağda çim; çamur yol kenarında ve ıslak lekelerde, çakıl alçak/kaya dibinde. Maskeler 3 ölçekli
gürültü (yuvarlak leke, düz kenar yok), katman geçişi shader'ın yükseklik karışımı. Fener: lamp_post + tema "lamp" ışığı.
K-4 = K-3 + Z6-E (J5: kaya dibi, ağaç kökü, gölgeli orman zemini, ıslak çukur; yol ortasında seyrek).
Kareler: `K-3_{a,b,n,c}.jpg`, `K-4_{a,b,n,c}.jpg`.

## G / J2. Doğal deneme alanı (N-3 = K-3 malzemeleri, N-4 = + Z6-E)

70 m kabartılı alan: yumuşak inişli çıkışlı zemin (orman tarafına doğru yükselir), kıvrımlı taş yol (taş aralarında toprak),
yol kenarında yer yer çamur, bir yanda orman zemini, öbür yanda seyrek çim, çukurlarda çakıl, farklı boyda yarı gömülü
kayalar (rock_boulder, rock_slab, cliff_rock), çam ve kuru ağaç, kütükler, kesik ağaç, fener, ölçek için golem.
Yalnız mevcut modeller; ağaç/kaya modelleri eski (Aşama 34'te yenilenecek). Yeni köprü, su, ağaç, yapı yok.
Kareler: `N-3_*`, `N-4_*` (a, b, bB, n, nB, c, La, Lb).

## J3. Kamera karşılaştırması (alacakaranlık, doğal alan)

| | Yükseklik (hedeften) | Eğim | FOV | Hedef uzaklığı | Kare |
|---|---|---|---|---|---|
| A (oyun kamerası, değişmedi) | 13.8 m | 30° | 28° | 26.3 m | `N-3_b.jpg`, `N-4_b.jpg` |
| B (K3'e yakın) | 6.4 m | 32° | 50° | 11.0 m | `N-3_bB.jpg`, `N-4_bB.jpg` |

B daha yakın ve geniş açılı: zemin ayrıntısı ve perspektif (yakın alan büyük, uzak alan sisle küçülür) K3'e yaklaşıyor,
golem ekranın ≈ %20'si. Görüş alanı ≈ 2.4 kat daralıyor; savaş okunurluğu için üretimde ancak yakınlaştırma kademesi
olarak düşünülebilir (karar kullanıcının; üretim kamerası değiştirilmedi).

## J4. Düşük / Orta (aynı kamera ve ışık)

| | Orta (`N-*_b`, `_a`) | Düşük (`N-*_Lb`, `_La`) |
|---|---|---|
| Zemin bulanıklığı | keskin, taş derzleri ve yaprak okunuyor | genel ton + ortak ayrıntı, kabul edilebilir bulanık |
| Malzeme ayrımı | toprak / yol / çim net | **sorun:** yol neredeyse kayboluyor (renk haritası ortalamaları birbirine yakın) |
| Geçiş kalitesi | yumuşak, düzensiz | yumuşak ama düz renk geçişi |
| Tekrar görünürlüğü | 1.3 m katmanlarda hafif | yok |
| Fener altı yüzey | ıslak çamur ve yolda sıcak, mat havuz | yalnız renk; yüzey tepkisi yok |

Gerçek cihaz: `N-3_Lb_realme8.jpg` (Realme 8, 2400×1080, Düşük, 18:30). PC kareleri PC'de gerçek GPU ile, cihaz simülasyonu değil.

## Ölçüm

| Ölçüm | Değer |
|---|---|
| Realme 8 Düşük, doğal alan N-3, 18:30 | **56.0 FPS** (min 37), GPU 14.3 ms |
| PC Orta (RTX 4060 Ti) K-3 / K-4 / N-3 / N-4 gündüz | 0.42 / 0.43 / 0.43 / 0.48 ms GPU |
| PC Orta gece + fener | 0.45–0.47 ms GPU |
| PC Düşük N-3 / N-4 | 0.13 ms GPU |

## Öz değerlendirme (kare kare sorunlar)

- **Sert sınır:** K-3/K-4 `a`: toprak/çim sınırı yumuşak ama uzun, neredeyse düz bir köşegen; uzaktan şerit gibi okunuyor.
- **Yama görüntüsü:** çim tarafındaki toprak lekeleri (`N-3_a`) yer yer aynı biçimde tekrar ediyor; tek gürültü ölçeği baskın.
- **Tekrar:** Z4-A çakıl şeridi 1.3 m'de oyun uzaklığında hafif desen gösteriyor; Z2-C yolda tekrar okunmuyor.
- **Plastik parlama:** ilk denemede Z5 ıslaklık 1.0 ile yol kenarında beyaz süt gibi parlama vardı; 0.55'e indirildi,
  artık mat-ıslak. 23:00 karelerinde çim tarafında hafif gri sis/ışıltı kalıyor (`N-4_nB` sağ kenar).
- **Parlak yeşil:** yalnız Z6-C (elendi). Z3-E çim gündüz biraz düz zeytin-yeşil halı; 32.3 çim kartları bunu kıracak.
- **Yosun:** K-4/N-4'te Z6-E kaya diplerinde ve gölgede var ama ton Z1/Z3'e yakın olduğundan zayıf okunuyor.
- **Düşük kalite:** yol ayrımı kayboluyor (Realme karesinde net). 32.5'te Düşük renk haritasına yol kontrastı +
  taşlı pay (a kanalı) ayrıntısı gerekiyor; iki örneklemeli yol korunur.
- **Fener:** ışık havuzu sıcak ve mat; K3'teki gibi ıslak taşta parlak yansıma yok (yolun ıslaklığı 0).

## J6. K3.png ile karşılaştırma (kalan farklar)

K3.png repoya girmez; yan yana görüntü yalnız yerelde incelendi. Karşılaştırılan kare: `N-4_bB.jpg` / `N-4_nB.jpg`.

| Başlık | Fark | Çözecek aşama |
|---|---|---|
| Zemin malzemeleri | K3'te yol taşları ıslak ve koyu, yansımalı; bizde kuru-mat. Çamur K3'te koyu, su birikintili. | 32.5 (Z5 koyu/ıslak, yol ıslaklık maskesi) |
| Geçişler | K3'te taş kenarları çamura gömülü, düzensiz; bizde yumuşak ama gürültü ölçeği tekdüze, toprak/çim sınırı uzun köşegen. | 32.5 (geçiş maskeleri, makro varyasyon) |
| Arazi geometrisi | K3'te yol hafif çukur, kenarlarda tümsek ve kök; bizde yumuşak kabartı, yol oluğu çok sığ. | 32.5 (yol oluğu, kenar kabartısı) |
| Bitki örtüsü | K3'te çim tutamları, eğrelti, yosunlu kaya; bizde çim yalnız doku. | 32.3 (otlar, küçük yabani bitkiler; çakıl/dal/yaprak dolgusu) |
| Aydınlatma | K3'te fener havuzu ıslak yüzeyde yansır, sıcak/soğuk ayrımı güçlü; bizde mat havuz. | 32.4 (kamp yayı, otomatik kademe), 32.5 (ıslak yüzey yansıması) |
| Atmosferik derinlik | K3'te katmanlı sis, uzak ağaçlar griye kaçar; bizde sis tek katman, uzak alan net. | henüz atanmadı (öneri: 32.4 kamp yayıyla birlikte) |
| Kamera | K3 alçak ve geniş açılı (kamera B'ye yakın); oyun kamerası yüksek ve dar. | kullanıcı kararı (J3); üretim kamerası değişmedi |
| Model niteliği | Ağaç, kaya, fener, kütük eski düşük poligon; K3'te gerçekçi, yosunlu. | 34 (ağaç, props, fener; kullanıcı notu), kayalar 33/34 |

## Seçim (kullanıcı, 2026-12-14)

| Tür | Seçim | Kaynak | sources.json |
|---|---|---|---|
| Z1 orman toprağı | A | PH mud_forest | z1_forest_mud |
| Z2 taş patika | C | PH monastery_stone_floor | z2_flagstone |
| Z3 seyrek çimen | E | ACG Ground037 | z3_sparse_grass |
| Z4 toprağa gömülü çakıl | A | PH brown_mud_rocks_01 | z4_mud_gravel |
| Z5 nemli çamur | A | PH brown_mud_03 | z5_wet_mud |
| **Z6 yosunlu orman zemini** | **E** | ACG Ground001 | z6_moss_floor |
| Z4-E dere yatağı / su kenarı (ikincil) | E | PH ganges_river_pebbles | z4e_river_pebbles |

Notlar: onay malzeme seçimidir, genel grafik kalitesi değil. Z6-E biraz gri ve soluk (zeytin dengesi 32.5). Yosun kuralları,
kamera C, N-4 ortak karşılaştırma sahnesi: `docs/stages/stage-32-rules.md` 7-10; 32.5 kritik notları `docs/stages/stage-32.5-notes.md`.
