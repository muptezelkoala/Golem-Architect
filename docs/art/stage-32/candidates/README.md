# Aşama 32.2: zemin doku adayları

**Nasıl okunur.** 5 zemin türü × 6 CC0 aday (Poly Haven, ambientCG), hepsi aynı deneme alanında (`--ground-trial`, haritadan bağımsız, 30 × 30 m düz zemin, ortada golem, kenarda kaya + kütük; zemin kare taşmasın diye 120 m'ye uzatıldı), oyunun kamerası, ışığı, sisi ve ton eşlemesi (32.1 sonrası). Her aday için kareler:
**a** oyun mesafesi, 12:00, karo 7 m · **b** alacakaranlık (18:30), 7 m · **c** yakın plan (zoom 0,4), 12:00, 7 m · **d** oyun mesafesi, 12:00, türün bugünkü oyun karosu (32.1 ×1,6: Z1 4,8 / Z2 4,2 / Z3 3,2 / Z4 3,5 / Z5 3,5 m) · **e** Düşük kademe ucuz yol (pişirilmiş renk + tek detay dokusu, normal haritası yok), 7 m. Z2'de ayrıca **f**: taramanın fiziksel boyutunda karo (1,8-2,4 m). Kademe a-d: Orta. Kare altındaki yazı: aday, karo, saat, kademe.

**Ortak renk düzeltmesi** (`tools/assets/candidates.py` → `process.py grade()`): tüm adaylara aynı işlem: büyük ölçekli parlaklık kayması %55 silinir (karo tekrarı), doygunluk ×0,78, soğuk kaydırma 0,035, ortalama sRGB lüma 0,13'e çekilir, açık tonlar 0,30 tavanında yumuşak sıkıştırılır, pürüzlülük 0,55-1. Tür başına ton farkı (çamur daha koyu, patika daha açık) **bilerek yok**: karşılaştırma adil olsun diye. Seçimden sonra 32.5'te tür tonu ayarlanır.

| Düzeltmesiz (K-1) | Ortak düzeltme (K-1) |
|---|---|
| ![](K-1_raw.jpg) | ![](K-1_a.jpg) |

Düzeltmesiz taramalar 0,15-0,56 lüma arası dağınık (çimen sarıya patlıyor, patika pembe); düzeltmeyle aynı ortamdan geliyorlar.

**Not: karo 6-8 m.** Yumuşak türlerde (toprak, çimen, çamur, çakıl) 7 m karo tekrarı oyun mesafesinde gizliyor, ayrıntı hâlâ yeterli. **Taş döşemede (Z2) 7 m yanlış:** 2 m'lik tarama 3,5 kat büyüyor, taşlar 1-2 m levhaya dönüşüyor (Z2 a-d). Z2 için **f** karelerine bakın; önerim 2-2,6 m karo + shader'ın taş tonu çeşitlemesi.

## Z1 Orman toprağı + yaprak

**Z1 Orman toprağı + yaprak — hedef nitelik**
Kaynak: d4 (orman yolu kenarı), d1 (varlık adaları), d6 (çamur + saman). Koyu, nemli kahve toprak; sRGB albedo ortalaması ~0,10–0,13,
sıcak-kahve ama düşük doygunluk (turuncu yalnız dağınık yaprakta). Tane: 2–8 cm yaprak ve dal parçası, 20–40 cm'lik seyrek yaprak
öbekleri; tek başına okunan > 50 cm leke yok. Islaklık: mat (pürüzlülük 0,8–0,95), çukurda koyulaşma. Doku yoğunluğu yüksek (her
metrede yaprak/dal), kenar karakteri yumuşak: çimene ve çamura dağınık yaprakla geçer.

| Kod | a | b | c | d | e | Kaynak | Lisans | Boyut |
|---|---|---|---|---|---|---|---|---|
| **Z1-A** | [a](Z1-A_a.jpg) | [b](Z1-A_b.jpg) | [c](Z1-A_c.jpg) | [d](Z1-A_d.jpg) | [e](Z1-A_e.jpg) | [Mud Forest](https://polyhaven.com/a/mud_forest) (Poly Haven, `mud_forest`, 2.35 m) | CC0 | 1833 KB |
| **Z1-B** | [a](Z1-B_a.jpg) | [b](Z1-B_b.jpg) | [c](Z1-B_c.jpg) | [d](Z1-B_d.jpg) | [e](Z1-B_e.jpg) | [Forest Leaves 04](https://polyhaven.com/a/forest_leaves_04) (Poly Haven, `forest_leaves_04`, 1.5 m) | CC0 | 2071 KB |
| **Z1-C** | [a](Z1-C_a.jpg) | [b](Z1-C_b.jpg) | [c](Z1-C_c.jpg) | [d](Z1-C_d.jpg) | [e](Z1-C_e.jpg) | [Forest Ground 06](https://polyhaven.com/a/forest_ground_06) (Poly Haven, `forest_ground_06`, 2.11 m) | CC0 | 2005 KB |
| **Z1-D** | [a](Z1-D_a.jpg) | [b](Z1-D_b.jpg) | [c](Z1-D_c.jpg) | [d](Z1-D_d.jpg) | [e](Z1-D_e.jpg) | [Leaves Forest Ground](https://polyhaven.com/a/leaves_forest_ground) (Poly Haven, `leaves_forest_ground`, 1.26 m) | CC0 | 1851 KB |
| **Z1-E** | [a](Z1-E_a.jpg) | [b](Z1-E_b.jpg) | [c](Z1-E_c.jpg) | [d](Z1-E_d.jpg) | [e](Z1-E_e.jpg) | [Ground 023](https://ambientcg.com/view?id=Ground023) (ambientCG, `Ground023`, 2.0 m) | CC0 | 1553 KB |
| **Z1-F** | [a](Z1-F_a.jpg) | [b](Z1-F_b.jpg) | [c](Z1-F_c.jpg) | [d](Z1-F_d.jpg) | [e](Z1-F_e.jpg) | [Ground 042](https://ambientcg.com/view?id=Ground042) (ambientCG, `Ground042`, 2.0 m) | CC0 | 1924 KB |

| Z1-? a (oyun mesafesi) | | |
|---|---|---|
| ![Z1-A](Z1-A_a.jpg) | ![Z1-B](Z1-B_a.jpg) | ![Z1-C](Z1-C_a.jpg) |
| ![Z1-D](Z1-D_a.jpg) | ![Z1-E](Z1-E_a.jpg) | ![Z1-F](Z1-F_a.jpg) |

- **Z1-A** (mud_forest): Koyu nemli toprak, dağınık çürük yaprak ve küçük yeşil filiz; 7 m karoda tekrar seçilmiyor, alacakaranlıkta da okunuyor. Filizler yakında biraz "çıkartma" gibi duruyor, 3B otlarla örtülür.
- **Z1-B** (forest_leaves_04): İnce yaprak/dal döküntüsü, en doğal orman zemini hissi; oyun mesafesinde hafif çizgisel dal izi var, ızgara yok. Z1-A'dan biraz daha kuru ve açık.
- **Z1-C** (forest_ground_06): Oyun mesafesinde neredeyse düz kahve: "boş, düz renk zemin" (REFS_DARK) tam bu; yaprak yok. Kullanılmaz.
- **Z1-D** (leaves_forest_ground): Sık yaprak halısı; oyun mesafesinde benekli (yüksek frekanslı açık-koyu yaprak) ve gürültülü, toprak görünmüyor. Yaprak kümesi katmanı olarak düşünülebilir, ana zemin değil.
- **Z1-E** (Ground023): Gri-yeşile kayan toprak + yaprak; okunur ama soğuk ve biraz donuk, Z1-A/B ile aynı ormandan gelmiş gibi durmuyor.
- **Z1-F** (Ground042): Yaprak + toprak dengesi iyi, tekrar yok; ama düzeltme sonrası morumsu-pembe ton kalıyor (ortak düzeltme sıcak tonu bastırınca).

**Öneri:** 1. **Z1-A**, 2. **Z1-B**. A: koyu nemli toprak + seyrek yaprak, hedefe en yakın ve tekrar yok. B: daha kuru orman döküntüsü; ikisi birlikte (nemli/kuru) iki katman olarak da kullanılabilir.

## Z2 Taş patika / döşeme

**Z2 Taş patika / döşeme — hedef nitelik**
Kaynak: d3 (ıslak kaldırım karosu), d4, d1. Düzensiz, yarı gömük yassı taşlar (20–60 cm), aralarında koyu çamur ve ot; taş başına
ton farkı, kırık kenar. Renk: soğuk gri-kahve, albedo ~0,12–0,16. Islaklık: taş üstünde ince, kırık parlama (pürüzlülük 0,55–0,8,
tekdüze değil), derzlerde koyu kir ve yosun. Düzenli ızgara, tuğla ya da desenli döşeme yok; yoğunluk orta, kenar karakteri:
taşlar seyrekleşerek toprağa/çamura karışır.

| Kod | a | b | c | d | e | f | Kaynak | Lisans | Boyut |
|---|---|---|---|---|---|---|---|---|---|
| **Z2-A** | [a](Z2-A_a.jpg) | [b](Z2-A_b.jpg) | [c](Z2-A_c.jpg) | [d](Z2-A_d.jpg) | [e](Z2-A_e.jpg) | [f](Z2-A_f.jpg) | [Grassy Cobblestone](https://polyhaven.com/a/grassy_cobblestone) (Poly Haven, `grassy_cobblestone`, 2.0 m) | CC0 | 1308 KB |
| **Z2-B** | [a](Z2-B_a.jpg) | [b](Z2-B_b.jpg) | [c](Z2-B_c.jpg) | [d](Z2-B_d.jpg) | [e](Z2-B_e.jpg) | [f](Z2-B_f.jpg) | [Stone Pathway](https://polyhaven.com/a/stone_pathway) (Poly Haven, `stone_pathway`, 2.0 m) | CC0 | 1155 KB |
| **Z2-C** | [a](Z2-C_a.jpg) | [b](Z2-C_b.jpg) | [c](Z2-C_c.jpg) | [d](Z2-C_d.jpg) | [e](Z2-C_e.jpg) | [f](Z2-C_f.jpg) | [Monastery Stone Floor](https://polyhaven.com/a/monastery_stone_floor) (Poly Haven, `monastery_stone_floor`, 1.8 m) | CC0 | 1211 KB |
| **Z2-D** | [a](Z2-D_a.jpg) | [b](Z2-D_b.jpg) | [c](Z2-D_c.jpg) | [d](Z2-D_d.jpg) | [e](Z2-D_e.jpg) | [f](Z2-D_f.jpg) | [Grey Stone Path](https://polyhaven.com/a/grey_stone_path) (Poly Haven, `grey_stone_path`, 1.8 m) | CC0 | 1391 KB |
| **Z2-E** | [a](Z2-E_a.jpg) | [b](Z2-E_b.jpg) | [c](Z2-E_c.jpg) | [d](Z2-E_d.jpg) | [e](Z2-E_e.jpg) | [f](Z2-E_f.jpg) | [Cobblestone Floor 001](https://polyhaven.com/a/cobblestone_floor_001) (Poly Haven, `cobblestone_floor_001`, 2.4 m) | CC0 | 1329 KB |
| **Z2-F** | [a](Z2-F_a.jpg) | [b](Z2-F_b.jpg) | [c](Z2-F_c.jpg) | [d](Z2-F_d.jpg) | [e](Z2-F_e.jpg) | [f](Z2-F_f.jpg) | [Paving Stones 115 A](https://ambientcg.com/view?id=PavingStones115A) (ambientCG, `PavingStones115A`, 2.0 m) | CC0 | 1327 KB |

| Z2-? a (oyun mesafesi) | | |
|---|---|---|
| ![Z2-A](Z2-A_a.jpg) | ![Z2-B](Z2-B_a.jpg) | ![Z2-C](Z2-C_a.jpg) |
| ![Z2-D](Z2-D_a.jpg) | ![Z2-E](Z2-E_a.jpg) | ![Z2-F](Z2-F_a.jpg) |

- **Z2-A** (grassy_cobblestone): Düzensiz yassı levha, koyu derzli; derz ağı çok düzenli ve kontrastlı, oyun mesafesinde "kurumuş çamur çatlağı" deseni gibi tekrar ediyor.
- **Z2-B** (stone_pathway): Düzensiz levhalar, taş başına ton farkı, yumuşak derz; fiziksel ölçekte (f, 2 m) en doğal patika. Derzde çamur/ot az, yol tonu çeşitliliği shader'dan geliyor.
- **Z2-C** (monastery_stone_floor): Kırık kenarlı koyu levhalar, açık çatlak izleri, ton farkı belirgin; d3 ıslak kaldırımına en yakın. 7 m'de levhalar 2-3 m'ye büyüyor (bkz. not).
- **Z2-D** (grey_stone_path): Bugünkü oyun döşemesi (grey_stone_path): düzgün, okunur; Z2-C'den biraz daha düzenli ve soğuk. Karşılaştırma için tutuldu.
- **Z2-E** (cobblestone_floor_001): Taş başına ton alanıyla birlikte büyük siyah kareler oluşuyor: açık IZGARA (a ve d karelerinde). Elendi.
- **Z2-F** (PavingStones115A): Düzenli gri küp taş, modern/temiz, mavi-gri; ızgara hissi var, karanlık fantezi köy yoluna uymuyor.

**Öneri:** 1. **Z2-C**, 2. **Z2-B**. C: kırık kenarlı koyu levhalar d3'e en yakın. B: daha yumuşak derzli, köy içi için daha sakin. İkisi de fiziksel ölçekte (~2-2,6 m) kullanılmalı.

## Z3 Seyrek çimen zemini

**Z3 Seyrek çimen zemini — hedef nitelik**
Kaynak: d7 (kuru sarı ot öbekleri), d4 (yol kenarı tutamları). Toprak üzerinde kısa, kuru-yeşil karışık ot; zeytin yeşili ile
saman sarısı arası, doygunluk düşük, albedo ~0,12–0,15. Tane: 1–5 cm ot sapı, 30–80 cm'lik yeşil/kuru öbek değişimi; çim halısı
(lawn) görünümü yok. Mat (pürüzlülük 0,85–0,95). Kenar karakteri: öbekler halinde toprağa dağılır (3B ot kartları 32.3'te üstüne gelir).

| Kod | a | b | c | d | e | Kaynak | Lisans | Boyut |
|---|---|---|---|---|---|---|---|---|
| **Z3-A** | [a](Z3-A_a.jpg) | [b](Z3-A_b.jpg) | [c](Z3-A_c.jpg) | [d](Z3-A_d.jpg) | [e](Z3-A_e.jpg) | [Sparse Grass](https://polyhaven.com/a/sparse_grass) (Poly Haven, `sparse_grass`, 2.0 m) | CC0 | 2019 KB |
| **Z3-B** | [a](Z3-B_a.jpg) | [b](Z3-B_b.jpg) | [c](Z3-B_c.jpg) | [d](Z3-B_d.jpg) | [e](Z3-B_e.jpg) | [Grass Ground](https://polyhaven.com/a/grass_ground) (Poly Haven, `grass_ground`, 2.51 m) | CC0 | 1878 KB |
| **Z3-C** | [a](Z3-C_a.jpg) | [b](Z3-C_b.jpg) | [c](Z3-C_c.jpg) | [d](Z3-C_d.jpg) | [e](Z3-C_e.jpg) | [Forest Ground 01](https://polyhaven.com/a/forrest_ground_01) (Poly Haven, `forrest_ground_01`, 2.0 m) | CC0 | 1987 KB |
| **Z3-D** | [a](Z3-D_a.jpg) | [b](Z3-D_b.jpg) | [c](Z3-D_c.jpg) | [d](Z3-D_d.jpg) | [e](Z3-D_e.jpg) | [Leafy Grass](https://polyhaven.com/a/leafy_grass) (Poly Haven, `leafy_grass`, 2.0 m) | CC0 | 2119 KB |
| **Z3-E** | [a](Z3-E_a.jpg) | [b](Z3-E_b.jpg) | [c](Z3-E_c.jpg) | [d](Z3-E_d.jpg) | [e](Z3-E_e.jpg) | [Ground 037](https://ambientcg.com/view?id=Ground037) (ambientCG, `Ground037`, 2.1 m) | CC0 | 1434 KB |
| **Z3-F** | [a](Z3-F_a.jpg) | [b](Z3-F_b.jpg) | [c](Z3-F_c.jpg) | [d](Z3-F_d.jpg) | [e](Z3-F_e.jpg) | [Ground 003](https://ambientcg.com/view?id=Ground003) (ambientCG, `Ground003`, 2.0 m) | CC0 | 2146 KB |

| Z3-? a (oyun mesafesi) | | |
|---|---|---|
| ![Z3-A](Z3-A_a.jpg) | ![Z3-B](Z3-B_a.jpg) | ![Z3-C](Z3-C_a.jpg) |
| ![Z3-D](Z3-D_a.jpg) | ![Z3-E](Z3-E_a.jpg) | ![Z3-F](Z3-F_a.jpg) |

- **Z3-A** (sparse_grass): Kuru ot, oyun mesafesinde düz okra-sarı; doygun ve tekdüze, toprak görünmüyor.
- **Z3-B** (grass_ground): Zeytin yeşili + kuru ot, koyu yamalar; düz ama doğal, büyük leke yok. Z1 ile yan yana uyumlu.
- **Z3-C** (forrest_ground_01): Koyu büyük lekeler: 3,2 m karoda (d) baklava deseninde TEKRAR, 7 m'de de lekeler okunuyor. Elenmeye yakın.
- **Z3-D** (leafy_grass): İnce, tekdüze zeytin-kahve; tekrar yok ama karakter de az (yaprak/ot ayrımı mesafede kayboluyor).
- **Z3-E** (Ground037): Yeşil-kuru yamalı karışım, d7'deki soğuk gri-yeşil palete en yakın; tekrar yok. Not: aynı tarama bugün "moss" katmanı olarak oyunda.
- **Z3-F** (Ground003): Z3-E'ye benzer, biraz daha yeşil ve düz; yakında küçük açık benekler.

**Öneri:** 1. **Z3-E**, 2. **Z3-B**. E: yeşil-kuru yamalı karışım, d7 paletine en yakın. B: zeytin-kuru, en sakin; 3B ot kartları üstüne gelince ikisi de çalışır.

## Z4 Çakıl ve taş

**Z4 Çakıl ve taş — hedef nitelik**
Kaynak: d7 (dere kıyısı taşları), d3 (dere taşları + çakıl karosu), d1 (adalarda çakıl). Karışık boy: 1–3 cm çakıl, arada 5–15 cm
taş; köşeli ve yuvarlak karışık, gri-kahve, albedo ~0,12–0,16. Nemli: taşların arası koyu toprak/çamur, taş üstü hafif parlak
(pürüzlülük 0,6–0,85). Tek başına okunan iri kaya yok; yoğunluk yüksek, kenar: çakıl toprağa seyrelerek karışır.

| Kod | a | b | c | d | e | Kaynak | Lisans | Boyut |
|---|---|---|---|---|---|---|---|---|
| **Z4-A** | [a](Z4-A_a.jpg) | [b](Z4-A_b.jpg) | [c](Z4-A_c.jpg) | [d](Z4-A_d.jpg) | [e](Z4-A_e.jpg) | [Brown Mud Rocks 01](https://polyhaven.com/a/brown_mud_rocks_01) (Poly Haven, `brown_mud_rocks_01`, 1.3 m) | CC0 | 1809 KB |
| **Z4-B** | [a](Z4-B_a.jpg) | [b](Z4-B_b.jpg) | [c](Z4-B_c.jpg) | [d](Z4-B_d.jpg) | [e](Z4-B_e.jpg) | [Rocks Ground 03](https://polyhaven.com/a/rocks_ground_03) (Poly Haven, `rocks_ground_03`, 3.0 m) | CC0 | 1948 KB |
| **Z4-C** | [a](Z4-C_a.jpg) | [b](Z4-C_b.jpg) | [c](Z4-C_c.jpg) | [d](Z4-C_d.jpg) | [e](Z4-C_e.jpg) | [River Small Rocks](https://polyhaven.com/a/river_small_rocks) (Poly Haven, `river_small_rocks`, 2.9 m) | CC0 | 1705 KB |
| **Z4-D** | [a](Z4-D_a.jpg) | [b](Z4-D_b.jpg) | [c](Z4-D_c.jpg) | [d](Z4-D_d.jpg) | [e](Z4-D_e.jpg) | [Rocky Trail](https://polyhaven.com/a/rocky_trail) (Poly Haven, `rocky_trail`, 2.0 m) | CC0 | 1890 KB |
| **Z4-E** | [a](Z4-E_a.jpg) | [b](Z4-E_b.jpg) | [c](Z4-E_c.jpg) | [d](Z4-E_d.jpg) | [e](Z4-E_e.jpg) | [Ganges River Pebbles](https://polyhaven.com/a/ganges_river_pebbles) (Poly Haven, `ganges_river_pebbles`, 2.16 m) | CC0 | 1356 KB |
| **Z4-F** | [a](Z4-F_a.jpg) | [b](Z4-F_b.jpg) | [c](Z4-F_c.jpg) | [d](Z4-F_d.jpg) | [e](Z4-F_e.jpg) | [Ground 108](https://ambientcg.com/view?id=Ground108) (ambientCG, `Ground108`, 1.5 m) | CC0 | 1499 KB |

| Z4-? a (oyun mesafesi) | | |
|---|---|---|
| ![Z4-A](Z4-A_a.jpg) | ![Z4-B](Z4-B_a.jpg) | ![Z4-C](Z4-C_a.jpg) |
| ![Z4-D](Z4-D_a.jpg) | ![Z4-E](Z4-E_a.jpg) | ![Z4-F](Z4-F_a.jpg) |

- **Z4-A** (brown_mud_rocks_01): Nemli toprakta karışık çakıl, ince yosun; tekrar yok, toprakla geçişi doğal. Mesafede biraz düz okunuyor.
- **Z4-B** (rocks_ground_03): Toprak + seyrek iri taş; oyun mesafesinde çapraz çizgisel tekrar izi (d karesinde belirgin).
- **Z4-C** (river_small_rocks): Gri-kahve karışık taş; okunur, nötr, tekrar yok. Z4-A ile benzer rol.
- **Z4-D** (rocky_trail): Mesafede düz, taş seçilmiyor: çakıl türünün işini yapmıyor.
- **Z4-E** (ganges_river_pebbles): Yuvarlak dere taşları + çakıl, en güçlü "taş" okuması, ref kontrastına en yakın (p10-p90). Mesafede hafif benekli; geniş alanda değil kıyı/kamp şeridinde kullanılmalı.
- **Z4-F** (Ground108): Kırık açık yongalar dağınık; okunur ama açık yongalar mesafede kar tanesi gibi beneklenmiş.

**Öneri:** 1. **Z4-E**, 2. **Z4-A**. E: en güçlü taş okuması (dere kıyısı, kamp şeridi). A: toprağa gömülü karışık çakıl, yamaç/geçiş alanı için daha yumuşak.

## Z5 Çamur

**Z5 Çamur — hedef nitelik**
Kaynak: d3 (tekerlek izli çamur + çakıl), d4 (gök yansıtan birikintili çamur yolu), d6 (ayak izi). Koyu, ıslak kahve-gri; albedo
~0,08–0,11 (en koyu tür). Tane: ayak/tekerlek izi, 10–40 cm sırt ve çukur, seyrek küçük çakıl; birikinti hissi için çukurlar
düşük pürüzlülük (0,3–0,6). Islaklık en yüksek; doku yoğunluğu orta, kenar: çakıl ve toprağa ince ıslak kenarla geçer.

| Kod | a | b | c | d | e | Kaynak | Lisans | Boyut |
|---|---|---|---|---|---|---|---|---|
| **Z5-A** | [a](Z5-A_a.jpg) | [b](Z5-A_b.jpg) | [c](Z5-A_c.jpg) | [d](Z5-A_d.jpg) | [e](Z5-A_e.jpg) | [Brown Mud 03](https://polyhaven.com/a/brown_mud_03) (Poly Haven, `brown_mud_03`, 1.3 m) | CC0 | 1292 KB |
| **Z5-B** | [a](Z5-B_a.jpg) | [b](Z5-B_b.jpg) | [c](Z5-B_c.jpg) | [d](Z5-B_d.jpg) | [e](Z5-B_e.jpg) | [Muddy Tracks](https://polyhaven.com/a/muddy_tracks) (Poly Haven, `muddy_tracks`, 2.25 m) | CC0 | 1817 KB |
| **Z5-C** | [a](Z5-C_a.jpg) | [b](Z5-C_b.jpg) | [c](Z5-C_c.jpg) | [d](Z5-C_d.jpg) | [e](Z5-C_e.jpg) | [Rocks Ground 08](https://polyhaven.com/a/rocks_ground_08) (Poly Haven, `rocks_ground_08`, 3.0 m) | CC0 | 1971 KB |
| **Z5-D** | [a](Z5-D_a.jpg) | [b](Z5-D_b.jpg) | [c](Z5-D_c.jpg) | [d](Z5-D_d.jpg) | [e](Z5-D_e.jpg) | [Brown Mud 02](https://polyhaven.com/a/brown_mud_02) (Poly Haven, `brown_mud_02`, 1.3 m) | CC0 | 1757 KB |
| **Z5-E** | [a](Z5-E_a.jpg) | [b](Z5-E_b.jpg) | [c](Z5-E_c.jpg) | [d](Z5-E_d.jpg) | [e](Z5-E_e.jpg) | [Brown Mud](https://polyhaven.com/a/brown_mud) (Poly Haven, `brown_mud`, 1.3 m) | CC0 | 1587 KB |
| **Z5-F** | [a](Z5-F_a.jpg) | [b](Z5-F_b.jpg) | [c](Z5-F_c.jpg) | [d](Z5-F_d.jpg) | [e](Z5-F_e.jpg) | [Ground 050](https://ambientcg.com/view?id=Ground050) (ambientCG, `Ground050`, 2.0 m) | CC0 | 968 KB |

| Z5-? a (oyun mesafesi) | | |
|---|---|---|
| ![Z5-A](Z5-A_a.jpg) | ![Z5-B](Z5-B_a.jpg) | ![Z5-C](Z5-C_a.jpg) |
| ![Z5-D](Z5-D_a.jpg) | ![Z5-E](Z5-E_a.jpg) | ![Z5-F](Z5-F_a.jpg) |

- **Z5-A** (brown_mud_03): Islak çatlak çamur, sırtlarda ince parlama; d3 çamur karosuna en yakın doku. Ortak düzeltmede fazla açık (bkz. not).
- **Z5-B** (muddy_tracks): Tekerlek izleri çok iyi (d3/d4 izi), ama kızıl-kahve doygun renk ortak düzeltmeden sonra da pembe kalıyor. Renk düzeltmesi ayrı yapılırsa yeniden değerlendirilebilir.
- **Z5-C** (rocks_ground_08): Büyük açık/koyu lekeler: 3,5 m'de (d) belirgin DAMA tekrarı. Elendi.
- **Z5-D** (brown_mud_02): Ayak izli, hafif sırtlı çamur; düzenli tekrar yok, kenara yayılan yapı iyi. Z5-A'dan daha kuru.
- **Z5-E** (brown_mud): Düz gri, yapısız; mesafede boş zemin. Kullanılmaz.
- **Z5-F** (Ground050): Dalgalı sırtlar mesafede şerit şerit TEKRAR ediyor; parlak "plastik" sırtlar yakın planda belirgin.

**Öneri:** 1. **Z5-A**, 2. **Z5-D**. A: ıslak çatlak çamur + parlama (su kenarı, çukur). D: ayak izli daha kuru çamur (yol kenarı). İkisinin de tonu 32.5'te koyulaştırılmalı.

## Elenen adaylar

Kare sonrası (yukarıdaki yorumlar): **Z1-C** düz renk, yaprak yok; **Z2-E** büyük siyah karelerle ızgara; **Z3-C** büyük leke, baklava tekrarı; **Z5-C** dama tekrarı; **Z5-E** yapısız düz gri; **Z4-D** mesafede taş okunmuyor; **Z5-F** şerit tekrarı + plastik sırt.

Ön eleme (önizleme küresinden, indirilmedi; ölçüt numarası 1 hedef nitelik, 2 tek başına okunan leke/desen, 4 doygunluk):

- Z1: forest_leaves_02 (PH): yeşil yosun baskın
- Z1: forest_leaves_03 (PH): yaprak halısı, toprak yok, çok koyu
- Z1: forrest_ground_03 (PH): açık, çam iğnesi tozlu
- Z1: dirt_floor, forest_ground_05 (PH): açık/düz kuru toprak
- Z1: brown_mud_leaves_01 (PH): parlak yeşil yosun yamaları
- Z1: dry_decay_leaves (PH): yalnız yaprak, toprak yok (oyunda zaten leaf_litter)
- Z1: Ground020, Ground038, Ground070, Ground076 (aCG): yeşil / mavi-gri / turuncu doygun
- Z2: rock_path (PH): taş okunmuyor
- Z2: stone_pathway_02, cobblestone_floor_04, mossy_cobblestone (PH): düzenli blok ızgarası
- Z2: slate_floor_02, wood_stone_pathway (PH): turuncu düz / şeritli desen
- Z2: PavingStones139, 134, 121, 055, 148 (aCG): doygun yeşil, mozaik, tuğla kırmızı, mavi, balıksırtı
- Z3: withered_grass, grass_path_2 (PH): açık bej / patika
- Z3: Ground013, Grass007, Grass008, Ground030 (aCG): çim halısı (lawn), doygun yeşil, beyaz
- Z4: rocks_ground_02, rocks_ground_06 (PH): tek başına okunan iri açık kaya
- Z4: dry_river_pebbles (PH): iri taş yığını, toprak yok
- Z4: gravel_stones, leaf_scattered_gravel, rock_ground_02 (PH): siyah ince / benzer, daha zayıf
- Z4: Gravel029, Gravel015, Ground085, Ground081, Gravel042, Rocks022 (aCG): yeşil benek, açık bej, turuncu, beyaz çakıl
- Z5: red_mud_stones (PH): kırmızı
- Z5: Ground049A, Ground051, Ground036, Ground083, Ground100, Ground071 (aCG): açık bej, sarı, şeritli, saman

## Komşuluk kareleri

Patika ortada (görüş derinliği boyunca), solda orman toprağı, sağda çimen; patikanın sol kenarında çamur şeridi + sol önde çamur yaması, sağ kenarında çakıl şeridi + sağda çakıl yaması. Pikselde en çok 2 katman, yükseklik tabanlı geçiş (oyunun terrain shader'ı). Patika 2,6 m karo, diğerleri 7 m.

| | a 12:00 | b alacakaranlık | c yakın |
|---|---|---|---|
| **K-1** Z1-A, Z2-C, Z3-E, Z4-E, Z5-A (1. tercihler) | ![](K-1_a.jpg) | ![](K-1_b.jpg) | ![](K-1_c.jpg) |
| **K-2** Z1-B, Z2-B, Z3-B, Z4-A, Z5-D (2. tercihler) | ![](K-2_a.jpg) | ![](K-2_b.jpg) | ![](K-2_c.jpg) |

K-1 daha kontrastlı ve "ıslak" (dere taşları, ıslak çamur); K-2 daha sakin ve kuru. İki sette de türler aynı ortamdan geliyor. Kalan sorunlar: çakıl yaması kenarı yükseklik geçişinde net (taşlar toprağı hemen bastırıyor, 32.5'te blend_depth); çimen 3B otsuz tekdüze (32.3).

## Ölçüm

- **Doku boyutu:** oyunda her katman 1K albedo + 512 normal/AO/yükseklik dizisi (ETC2): **1,67 MB VRAM, tüm adaylarda aynı** (biçim sabit). Repo boyutu (1K WebP albedo + normal) tablolarda "Boyut" sütununda: 0,95-2,1 MB (seçilenler 512 normalle ~%40 küçülür).
- **Realme 8 (Düşük, deneme alanı, Z1-A):** ucuz yol **53,8 FPS** (en kötü 31, GPU 14,0 ms); aynı sahne normal yolla (Düşük, katman dizisi) 41,0 FPS / 22,5 ms. Tek ölçüm yeterli: ucuz yol adaydan bağımsız 2 doku okur (pişmiş renk + tek detay), tüm adaylar aynı biçim ve boyutta.
- **PC Orta (RTX 4060 Ti, 1680×1050, vsync kapalı):** tek aday 0,27-0,29 ms GPU (~1100 FPS), kombinasyon 0,34-0,35 ms, Düşük ucuz yol 0,09 ms. Adaylar arası fark ölçüm gürültüsü içinde (tüm satırlar `fps.txt`).
- **Referans karşılaştırması** (`tools/art/ref-stats`, REGION 0 0 1 0,95; lüma):

| Kare | ref | p10 | p50 | p90 | sat | uzak ort. | yakın std |
|---|---|---|---|---|---|---|---|
| d3 |  | 0.136 | 0.257 | 0.403 | 0.106 | 0.256 | 0.112 |
| d4 |  | 0.150 | 0.282 | 0.446 | 0.311 | 0.291 | 0.118 |
| d7 |  | 0.192 | 0.324 | 0.523 | 0.146 | 0.326 | 0.116 |
| Z1-A_a | d4 | 0.210 | 0.278 | 0.368 | 0.400 | 0.295 | 0.081 |
| Z1-B_a | d4 | 0.170 | 0.254 | 0.336 | 0.378 | 0.265 | 0.074 |
| Z2-C_f | d3 | 0.250 | 0.295 | 0.342 | 0.239 | 0.304 | 0.042 |
| Z2-B_f | d3 | 0.233 | 0.299 | 0.347 | 0.256 | 0.301 | 0.045 |
| Z3-E_a | d7 | 0.274 | 0.311 | 0.343 | 0.293 | 0.316 | 0.031 |
| Z3-B_a | d7 | 0.252 | 0.283 | 0.311 | 0.319 | 0.290 | 0.024 |
| Z4-E_a | d7 | 0.153 | 0.255 | 0.385 | 0.150 | 0.274 | 0.094 |
| Z4-A_a | d7 | 0.215 | 0.302 | 0.393 | 0.226 | 0.312 | 0.081 |
| Z5-A_a | d3 | 0.239 | 0.340 | 0.427 | 0.137 | 0.351 | 0.075 |
| Z5-D_a | d3 | 0.253 | 0.341 | 0.423 | 0.135 | 0.356 | 0.069 |
| K-1_a |  | 0.223 | 0.300 | 0.356 | 0.282 | 0.306 | 0.054 |
| K-2_a |  | 0.214 | 0.284 | 0.343 | 0.297 | 0.284 | 0.050 |

Okuma: parlaklık (p50 0,25-0,30) referans aralığında (0,26-0,32); **ton aralığı dar** (p90−p10 0,10-0,23, ref 0,27-0,33): düz zemin + tek doku, ışık havuzu/gölge/ot yok; en yakını Z4-E (0,23). **Çamur fazla açık** (p50 0,34, hedef en koyu tür): ortak düzeltmenin sonucu, 32.5'te tür tonu. Doygunluk sayısı koyu piksellerde şişiyor (REFS_DARK notu); görsel değerlendirmede palet uyumlu.

## Öz denetim

- 30 adayın 163 karesine tek tek bakıldı (tür başına temas sayfası + K kareleri). Izgara: Z2-E (siyah kareler). Belirgin tekrar: Z3-C, Z5-C (d), Z5-F (şerit), Z4-B (çizgi), Z2-A (derz deseni). Benekli: Z1-D, Z4-F, kısmen Z4-E. Plastik parlaklık: Z5-F sırtları; Z5-A'nın parlaması ince, kabul sınırında.
- Her türde en az 2 aday kullanılabilir (Z1: A, B, F · Z2: B, C, D · Z3: B, E, F, D · Z4: A, C, E · Z5: A, D). Ek arama gerekmedi.
- Haritaya hiçbir şey uygulanmadı; dosyalar repo dışında (`C:\Users\Caglarium\golem-cache\cand\`, 2K), kaynak taslağı `tools/assets/candidates-32.2.json`.

## Nasıl açılır

- GitHub: https://github.com/muptezelkoala/Golem-Architect/blob/main/docs/art/stage-32/candidates/README.md
- Yerel: `C:\Users\Caglarium\Documents\GitHub\Golem-Architect\docs\art\stage-32\candidates\README.md` (VS Code: Ctrl+Shift+V önizleme; kareler aynı klasörde).
- Yeniden üretmek: `blender -b --factory-startup --python tools/assets/candidates.py -- C:/Users/Caglarium/golem-cache/cand`, sonra `tools/art/ground-trial C:/Users/Caglarium/golem-cache/cand docs/art/stage-32/candidates Z1-A a b c d e`.

## Seçim (kullanıcı, 2026-12-14)

`Z1: A, Z2: C, Z3: E, Z4: A, Z5: A` (kayıt: `tools/assets/sources.json` grup `ground32`, sha256 kilitli; 32.5'e dek oyunda değil).

| Tür | Seçilen | Kaynak | Yazar | Lisans | Fiziksel boyut | sources.json adı |
|---|---|---|---|---|---|---|
| Z1 orman toprağı + yaprak | Z1-A | [Mud Forest](https://polyhaven.com/a/mud_forest) (Poly Haven) | eye-candy.xyz | CC0 | 2,35 m | `z1_forest_mud` |
| Z2 taş patika | Z2-C | [Monastery Stone Floor](https://polyhaven.com/a/monastery_stone_floor) (Poly Haven) | Amal Kumar | CC0 | 1,8 m | `z2_flagstone` |
| Z3 seyrek çimen | Z3-E | [Ground 037](https://ambientcg.com/view?id=Ground037) (ambientCG) | Lennart Demes | CC0 | 2,1 m | `z3_sparse_grass` |
| Z4 çakıl ve taş | Z4-A | [Brown Mud Rocks 01](https://polyhaven.com/a/brown_mud_rocks_01) (Poly Haven) | Rob Tuytel | CC0 | 1,3 m | `z4_mud_gravel` |
| Z5 çamur | Z5-A | [Brown Mud 03](https://polyhaven.com/a/brown_mud_03) (Poly Haven) | Rob Tuytel | CC0 | 1,3 m | `z5_wet_mud` |
| Saklı: dere yatağı / su kenarı | Z4-E | [Ganges River Pebbles](https://polyhaven.com/a/ganges_river_pebbles) (Poly Haven) | Amal Kumar | CC0 | 2,16 m | `z4e_river_pebbles` |

Notlar: Z2-C yalnız fiziksel ölçekte (7 m karo kesinlikle yok); hiçbir doku tekrarı gizlemek için büyütülmez; Z5-A 32.5'te koyu, nemli, yer yer hafif yansımalı; sert sınır ve yapıştırılmış yama kabul edilmez (kurallar `docs/stages/stage-32-rules.md`, 32.5 notları `docs/stages/stage-32.5-notes.md`). Diğer adaylar repo dışında (`C:\Users\Caglarium\golem-cache\cand\`).
