# Aşama 32.3b-1: zemin örtüsü revizyonu (R0 / R1 / R2, L0 / L1-R)

Yalnız deneme alanı N-4 (`--ground-trial`, x=600 harita dışı, debug). Üretim haritası, `godot/data/art/cover.json`, üretim
atlası ve mekanikler değişmedi. Kart shader'ına eklenen `mip_alpha` ve `tuft_fade` varsayılanda kapalı (32.3a çıktısı birebir,
test `test_cover_scatter`). Tanım: `docs/stages/stage-32.3b-1.md`.

Yapılandırmalar `tools/art/cover/` (üreteç `make_configs.py`): `cover_r1.json`, `cover_r2.json`, `cover_r1_mix2.json`;
R1 atlası `spec_r1.json` + `make-atlas r1` (önbellek `~/golem-cache/cover/atlas_r1.*`, repo dışı). Ölçüm araçları
`perf-pc` (PC, dönüşümlü tekrar), `perf-median`, `od-diff.gd`, `tools/art/cover-device` (Realme 8), `tools/art/cover-vis.gd`
(`MIP_ALPHA` ile).

## 1. Seçimler (A) ve uygun olmayan ikinci varyantlar

Kayıt: `tools/assets/sources-cand-32.3a.json` (`selected_32_3b`), `tools/assets/sources.json` grup `cover32b` (11 `cv_*`
girdisi, 32.3b-2'ye kadar oyunda yok). G3-B üretim kaynağı `cover_grass_a`.

| Grup | Seçim | R1 hücreleri (ağırlık) | Not |
|---|---|---|---|
| G1 kısa ot | A+E | G1-A .4, G1-A2 .3, G1-E .3 | E yalnız renk düzeltmesiyle (hücre tonu [.42,.47,.34]) |
| G2 orman otu | A+E | G2-A .5, G2-E .2, G2-AW .3 | E yakında düz şerit gibi; ağırlık .2'ye indi |
| G3 kuru ot | E+B | G3-E .45, G3-B .35, G3-EW .2 | |
| G4 ısırgan/yabani | A+B | G4-A .75, G4-B .25 | |
| G5 eğrelti | A+C | G5-A .6, G5-C .4 | |
| G6 yaprak/dal | B+D | G6-B, G6-D | düz kartlar |
| G7 taş | A+C | G7-A0..A4, G7-C0 (1,5) | G7-B (pembe) dışarıda |

**Atlas bütçesi ya da gerçek görünürlük için uygun olmayanlar:**
- **G4-B** (7 cm düz rozet): kamera A'da 12 px altı, zeminle kontrast 2,45 (en düşük). Hücre maliyetine değmiyor; 32.3b-2'de
  çıkarılması önerilir. Yer bırakırsa atlasta G4-A ikinci kesimi kullanılmalı.
- **G2-E** (geniş yaprak): yakın planda kalın düz şerit görünümü. Yalnız düşük ağırlıkla.
- **G1-E**: ham renk çok parlak (kontrast 7,6), yalnız ton düzeltmesiyle kullanılabilir.

## 2. Karışım ve bölge karakteri (B)

N-4, Orta, aynı tohum (DRY sayımı, `tools/art/ground-trial DRY=1`).

| | tutam | kart | G1 | G2 | G3 | G4 | G5 | hedef |
|---|---|---|---|---|---|---|---|---|
| R0 (V2) | 31 145 | 60 733 | %73 | | | | | – |
| R1 | 27 206 | 53 789 | %41 | %28 | %17 | %9 | %4 | 35/30/20/10/5 |
| R2 | 19 605 | 38 587 (−%28) | | | | | | R1'e benzer |

Bölgeler: Z1 orman otu + eğrelti + yaprak/dal (kuru ot Z1'den çıkarıldı: soluk saman benekleri). Z2 yol çekirdeği boş, kenarda
kuru ot (path edge 1,6). Z3 kısa + orta ot. Z4 seyrek kuru ot. Z5 çamur merkezi boş. Z6 eğrelti + nemli bitki.
G6/G7 oranlardan bağımsız. Kart sayısı artırılmadı; önce kümelenme (hücre boşluğu 1,6-2,4 m, küme yarıçapı 0,8-2,2 m,
makro gürültü 14 m tabanı .38) ve görünürlük düzeltildi.

## 3. Renk (C) ve G1-A neden kayboluyor

- Kök koyu ve zemine yakın (`root` .62), uç kontrollü (`tip`), hücre tonu ile tek renk kart görünümü kırıldı.
  Kuru ot saman/kahve ([.95,.86,.66] × ton .62), yeşiller mat zeytin ([.8,1,.62], [.82,1,.72]). Fiziksel boy değişmedi.
- **G1-A kaybolmasının nedeni mip alfa kapsamı.** İnce yapraklar küçültülünce alfa ortalanıyor, 0,4 eşiği altında kalıyor.
  R1 atlas mip kapsamı [1, .994, .976, .953, .912, .763]; kamera A'da G1 kartı 12-17 px → mip 3,5-5,3. `cover-vis`
  (`data/cells_vis_mip*.txt`): `mip_alpha` 0'da hücrelerin 12 px kapsamı %76-117. 0,4'te %111-255 (uzakta kalın lekeler,
  soluk yeşil benekler: `mip/*mip06*`, `mip03`). **Seçim 0,15:** %101-166 (tahmin tam mip seviyesine yuvarlar, üst sınır);
  kareler `mip/N4-V2-medium-R1-mip015_*`. Ek maliyet ölçülemeyecek kadar küçük (bölüm 6).
- Zemin kontrastı (`cells_vis`): yeşiller 2,7-3,9, kuru ot 3,7-5,4. G1 kamera A'da çoğunlukla doku gibi okunuyor (kart boyu).
- **Gece / fener** (`night/`): `normal_bend` 0 ay ışığında otları soluk ve parlak yapıyor; 0,6 fazla koyu; **0,35 dengeli**
  (korundu). `backlight` 0 ile 0,25 arasında gece fark yok denecek kadar az (geçirgenlik yalnız güneşe karşı). Fener çevresinde
  otlar sıcak ışığı alıyor, beyaz benek yok.

## 4. Mesafe ve solma (D)

| Solma (Orta/Yüksek) | kamera A görüşte | tamamen solmuş | etkin | GPU ms (PC) | değerlendirme |
|---|---|---|---|---|---|
| A 9-15 m | 4 255 | 1 976 (%46) | 1 625 | 0,61 | üst çeyrek çıplak, yapay halka |
| **B 12-20 m** | 4 255 | 1 156 (%27) | 2 447 | 0,64 | **öneri (Orta)** |
| C 15-24 m (Yüksek, deneysel) | 4 255 | 416 (%10) | 3 032 | 0,65 | kamera B'de ufka kadar dolu |

- Piksel başına Bayer dither solma bandında noktalı halka bırakıyor (`fade/N4-V2-medium-R1-f*_bB`). **`tuft_fade`** (tutam
  başına eşik + kısa geçiş) halkayı kaldırıyor, uzakta doğal seyrelme (`fade/*-tf-*`). Maliyet aynı.
- Ani beliriş: tutam eşikleri 0-0,85 arası dağıldığı için solma 8 m'lik banda yayılıyor; tek tutam .15 içinde geçiyor.
  Hareketli testte görülmedi (bölüm 8). Beyaz kenar yok (alfa kesme + fwidth keskinleştirme korunuyor).

## 5. N-4 kareleri (I): R0 / R1 / R2

Aynı ışık, kamera, tohum, arazi; kamera/ışık/atmosfer değiştirilmedi. `n4/N4-V2-medium-{R0,R1,R2}_{a,b,bB,n,c}.jpg`:
a = kamera A 12:00, b = kamera A 18:30 alacakaranlık, bB = kamera B alacakaranlık, n = gece fener, c = yakın plan.
Hareketli test `walk/`.

- **R0:** kısa ot zeminle aynı tonda, kamera A'da çoğu seçilmiyor; uzak kenarlar boş.
- **R1:** koyu zeytin kümeler, yol kenarında kuru ot, Z1'de orman otu ve eğrelti; uzakta da kütle okunuyor.
- **R2:** R1 ile aynı karakter, kümeler biraz daha seyrek. Kamera A'da fark zor seçiliyor; yakın planda ve kamera B'de belirgin.

## 6. Performans, PC (E)

RTX 4060 Ti, 1680×1050, vsync kapalı, `tools/pc-godot` penceresi (640×400, çıktı 1680×1050). Her yapılandırma 3 tur,
turlar dönüşümlü (her turda hepsi bir kez), ortanca. Ham: `data/pc/fps.txt`. GPU tekrarlar arası ±0,02 ms.

| Kare | n | FPS | GPU ms | CPU ms | %1 düşük | DC | primitif | tutam | kart | build ms | en kötü chunk ms | etkin görünen |
|---|---|---|---|---|---|---|---|---|---|---|---|---|
| V0_a | 3 | 968.70 | 0.51 | 3.08 | 720 | 55 | 284518 | – | – | – | – | – |
| V0_bB | 3 | 976.20 | 0.51 | 2.92 | 720 | 44 | 281518 | – | – | – | – | – |
| R0_a | 3 | 941.40 | 0.63 | 3.28 | 720 | 75 | 359654 | 30874 | 60733 | 511.60 | 33.60 | 2566 |
| R0_bB | 3 | 963.50 | 0.61 | 2.98 | 715.10 | 67 | 357188 | 30874 | 60733 | 510.70 | 33.60 | 1962 |
| R1_a | 3 | 962.90 | 0.64 | 2.97 | 713.50 | 74 | 347118 | 26952 | 53789 | 466.30 | 27 | 2447 |
| R1_bB | 3 | 954.70 | 0.63 | 3.06 | 720 | 65 | 340450 | 26952 | 53789 | 471.40 | 27.10 | 1974 |
| R2_a | 3 | 953.40 | 0.62 | 3.17 | 720 | 74 | 331762 | 19351 | 38587 | 361.40 | 19.20 | 1779 |
| R2_bB | 3 | 954.10 | 0.61 | 3.01 | 720 | 65 | 326534 | 19351 | 38587 | 368.60 | 20.30 | 1430 |
| R1-fA9_15_a | 3 | 954.70 | 0.61 | 2.92 | 720 | 74 | 347132 | 26952 | 53789 | 465 | 27 | 1625 |
| R1-fA9_15_bB | 3 | 972.70 | 0.60 | 2.82 | 477.40 | 65 | 340464 | 26952 | 53789 | 455.40 | 26.40 | 1225 |
| R1-fC15_24_a | 3 | 969.60 | 0.65 | 2.91 | 710.70 | 74 | 347134 | 26952 | 53789 | 463.10 | 26.90 | 3032 |
| R1-fC15_24_bB | 3 | 959.10 | 0.65 | 2.87 | 720 | 65 | 340466 | 26952 | 53789 | 465.90 | 26.90 | 2579 |
| R1-dither_a | 3 | 949.40 | 0.65 | 2.99 | 719.80 | 74 | 347132 | 26952 | 53789 | 471.30 | 26.90 | 2447 |
| R1-dither_bB | 3 | 972.70 | 0.63 | 2.94 | 720 | 65 | 340464 | 26952 | 53789 | 466.90 | 26.80 | 1974 |
| R1-nomip_a | 3 | 965.40 | 0.62 | 2.96 | 720 | 74 | 347130 | 26952 | 53789 | 470.10 | 26.90 | 2447 |
| R1-nomip_bB | 3 | 960.30 | 0.61 | 3.03 | 720 | 65 | 340462 | 26952 | 53789 | 467 | 26.60 | 1974 |

V0 = örtüsüz. R1 satırları `mip_alpha` 0,4 ile ölçüldü (son seçim 0,15; `R1-nomip` = 0 ile fark ölçülemiyor). fA/fC = solma A/C,
`dither` = eski piksel dither. Üçgen = kart × 2. DC farkı yalnız chunk yüzeyleri (R0/R1/R2 aynı).

Overdraw (`overdraw/`, Godot overdraw görünümü, V0'a göre fark `od-diff.gd`): örtünün katman eklediği ekran payı kamera A'da
**R0 %51, R1 %41, R2 %36**; katman yoğunluğu (parlaklık .43 → .62-.64) üçünde aynı. Bellek: doku belleği üçünde 172,7 MB
(atlas boyu aynı, 2048² RGBA kart atlası + 1024² taş atlası), video belleği R0 261,7, R1 259,8, R2 256,3 MB.

**Sonuç:** R1, R0'dan %11 az kartla daha görünür; GPU farkı ölçüm gürültüsünde (PC'de örtünün tamamı ≈ 0,12 ms).
R2 ek %28 kart ve %22 chunk üretimi kazandırıyor, en kötü chunk 27 → 19 ms. Görsel fark kamera A'da küçük.
Görülmeyen kart maliyeti için öneri: Orta = R1, R2'nin seyreltmesi Düşük-Orta arası cihazlar için yedekte.

## 7. Düşük katman, Realme 8 (F) ve ETC2 / bellek (G)

L0 = örtüsüz (üretim). L1-R = R1 türleriyle golemin 7 m çevresinde çok seyrek orman otu, kuru ot ve eğrelti (yoğunluk 1,
solma 5-7 m, rüzgâr ve arkadan ışık kapalı; `cover_r1.json` `low_l1r`): 394 tutam, 834 kart. 32.3a L1: 488 tutam.
Realme 8 (Mali-G52, 2400×1080, vsync açık, debug APK). Aynı sahne, kamera, saat, nesneler, zemin, çözünürlük ve ısınma
(10 sn bekleme). Yalnız örtü farklı. Ham `realme8/fps.txt`.

**Durağan (La 12:00):** iki blok halinde ölçüldü. Önce L0 → L1-R RGBA → L1-R ETC2 sırasıyla 3 tekrar, sonra ters sıra
L1-R ETC2 → L0 → 32.3a L1 ile 3 tekrar.

| Kare | n | FPS ortanca | GPU ms ortanca (aralık) | %1 düşük | DC | doku MB | video MB |
|---|---|---|---|---|---|---|---|
| L0 | 6 | 56,0 | 14,20 (14,16-14,96) | 33,3 | 30 | 142,0 | 191,5 |
| L1-R, sıkıştırmasız atlas | 3 | 42,7 | 19,24 (18,18-19,87) | 28,3 | 35 | 169,9 | 235,7 |
| L1-R, içe aktarılmış ETC2 atlas | 6 | 44,5 | 18,14 (17,28-19,80) | 33,5 | 35 | 153,2 | 219,2 |
| 32.3a L1 (karşılaştırma) | 3 | 44,4 | 18,22 (14,24-18,70) | 32,9 | 31 | 169,9 | 236,0 |
| L0 Lb / L1-R ETC2 Lb | 1/1 | 56,7 / 44,1 | 14,21 / 18,45 | | | | |

**Yürüyüş (bölüm 8):** L0 54,9 FPS, L1-R 55,3 FPS. Fark yok.

**Yorum:** durağan ölçüm ile yürüyüş çelişiyor. Durağan karede herhangi bir örtü (394 ya da 488 tutam) GPU'yu 14,2 → ~18 ms'ye
çıkarıyor. Ama aynı örtü yürüyüşte maliyet göstermiyor. 32.3a L1'in bir koşusu L0 ile aynı (55,7 FPS, 14,24 ms) çıktı. GPU
süresi iki seviyede kümeleniyor (≈14 ve ≈18-20 ms). Bu, kart iş yükünden çok GPU frekans/durum geçişine işaret ediyor; kanıtlanmadı.
**Ölçülen değerle L1-R, ≤ 1 ms hedefini durağan karede aşıyor; yürüyüşte karşılıyor.**

**Görsel (`realme8/N4-V0-low_l1r_La_realme8.jpg` ve `N4-V2-low_l1r-etc2_La_realme8.jpg`):** L1-R, 32.3a L1'den farklı olarak
seçiliyor: golemin solunda ve fenerin dibinde birkaç zeytin yeşili küme. Ama çevre yarıçapı nedeniyle kaya dibi ve orman
kenarındaki kümeler kadrajın çoğunda yok. Kazanç küçük.

**Düşük önerisi: L0 kalsın.** L1-R hazır ve görünür, ama durağan ölçümdeki +4 ms açıklanana kadar açılmamalı.
32.3b-2'de L1-R, üretim haritasında yürüyüş ve durağan olarak tekrar ölçülmeli.

**ETC2 ve bellek (G):** üretimde çalışma anı ETC2 yok. Deneme atlası yalnız debug klasörde (`godot/debug/cover_import/`, git
dışı, `tools/art/cover-import`) üretim içe aktarma ayarlarıyla (`compress/mode=2`, `etc2_astc`, mipmap) içe aktarıldı.
Üretim atlası değişmedi.

| | img_fmt | GPU formatı (RenderingDevice) | boyut / mip | kuramsal KB | doku MB (Godot) | video MB (Godot) |
|---|---|---|---|---|---|---|
| sıkıştırmasız (çalışma anı PNG) | 5 (RGBA8) | R8G8B8A8_UNORM | 2048² / 12 | 27 306 | 169,9 | 235,7 |
| içe aktarılmış ETC2 | 31 (ETC2_RGBA8) | **ETC2_R8G8B8A8_UNORM_BLOCK** | 2048² / 12 | 10 922 | 153,2 | 219,2 |

- Kuramsal değer: atlas 2048² × 1 B (ETC2) ya da 4 B × 4/3 mip, artı 1024² RGBA8 taş atlası (G7, 5 461 KB, debug denemede sıkıştırılmıyor).
  Ölçülen fark 16,7 MB, kuramsal 16,0 MiB.
- Cihazda doğrulanan: GPU'daki format ETC2 blok, 12 mip seviyesi. Doğrulanmayan: sürücünün gerçek ayırması (hizalama,
  dolgu) ve toplam süreç belleği. Godot sayaçları yalnız kendi ayırdığını sayar.
- Not: taş atlası (1024², 5,3 MB) de sıkıştırılmalı (kart shader normal haritası kullanmıyor, normal geometriden bükülüyor); 32.3b-2 için öneri.

## 8. Hareketli test

Rota: yürüme 3 m/s, koşu 6 m/s, 3 atılma 14 m/s, başlangıca dönüş, 2 tur. Akışlı chunk (iş parçacığında üretim), rüzgâr
kapalı. `dönüş farkı` = başlangıç/dönüş karesi piksel farkı.

**PC** (1 koşu her biri, ekran görüntüsü açık, `walk/N4-{R0,R1,R2}-walk_{a,b}.jpg`):

| | FPS | %1 düşük | en uzun kare ms | sıçrama | chunk üretimi | en uzun üretim ms | dönüş farkı |
|---|---|---|---|---|---|---|---|
| R0 | 918 | 643 | 14,5 | 0 | 100 | 37,0 | 0,006 |
| R1 | 936 | 649 | 14,1 | 0 | 137 | 34,2 | 0,007 |
| R2 | 940 | 399 | 14,7 | 0 | 137 | 27,3 | 0,006 |

PC'de en uzun kare (≈14 ms) tur 1'in ilk karesi, ekran görüntüsü; tur 2'de ≤ 2,6 ms. Sıçrama yok, ani beliriş ve chunk sınırı
boşluğu karelerde görülmedi (tutam başına solma).

**Realme 8** (ekran görüntüsü kapalı, 2 tur, 3 tekrar L0 → L1-R dönüşümlü; ham `realme8/fps.txt`, `trace.txt`):

| Tekrar | L0 FPS / %1 / en uzun ms | L1-R (ETC2) FPS / %1 / en uzun ms | L1-R chunk üretimi / en uzun ms |
|---|---|---|---|
| 1 | 56,0 / 36,0 / 30,7 | 55,5 / 33,4 / 32,2 | 61 / 6,4 |
| 2 | 54,9 / 34,1 / 34,8 | 55,3 / 31,9 / 42,9 | 61 / 5,5 |
| 3 (cihaz ısındı) | 45,1 / 32,2 / 32,1 | 44,5 / 32,1 / 32,6 | 61 / 5,8 |
| ortanca | 54,9 / 34,1 / 32,1 | 55,3 / 32,1 / 32,6 | 61 / 5,8 |

Yürüyüşte L1-R maliyeti cihaz gürültüsü içinde (FPS farkı ≤ 0,6). Tek 42,9 ms kare (tekrar 2, tur 2) bir chunk'ın
bırakıldığı (`disp=1`) ve bir önceki karede chunk eklenen (`adds=1`) kareye denk geliyor. Örtü akışıyla ilişkili olabilir.
122 chunk değişiminden yalnız birinde görüldü, kanıt tek örnek. 32.3b-2'de bırakma işini kareler arasına yaymak için not. Başlangıç/dönüş kareleri ayrı koşuda: `realme8/*-shots_La_walk_{a,b}.jpg`.

## 9. Takılmalar (H): 115-145 ms kareler

Realme 8, V0 (gerçek örtüsüz) ve V2 low_l1, ekran görüntüsü açık/kapalı, 2 tur, 3 tekrar dönüşümlü (12 koşu,
`realme8-stutter/fps.txt`, `trace.txt`). Her kare için iz: dt, tur, evre, chunk ekleme sayısı ve süresi, readback süresi,
pipeline derleme farkı, doku belleği ve statik bellek farkı, TIME_PROCESS.

| Koşu (3 tekrar) | tur 1 en uzun kare ms | tur 1 sıçrama | tur 2 en uzun | tur 2 sıçrama | en uzun karede |
|---|---|---|---|---|---|
| V0 görüntü açık | 138 / 124 / 122 | 1/1/1 | 33 / 32 / 33 | 0 | kare 0, readback 45-77 ms, statik +7,4 MB, pipeline 0, chunk 0 |
| V2 görüntü açık | 128 / 133 / 122 | 1/1/1 | 34 / 33 / 31 | 0 | aynı (readback 36-53 ms, +7,4 MB) |
| V0 görüntü kapalı | 30 / 32 / 60 | 0/0/5 | 32 / 33 / 51 | 0/0/6 | evre "back", readback 0 |
| V2 görüntü kapalı | 29 / 32 / 59 | 0/0/3 | 32 / 32 / 31 | 0 | |

- **Kanıt:** 115-145 ms kare her soğuk koşuda turun **ilk karesi** ve yalnız ekran görüntüsü açıkken oluşuyor. O karede
  viewport readback 36-77 ms, 2400×1080 görüntü ayırma (statik bellek +7 591 KB) ve JPEG kaydı var. Pipeline derlemesi 0,
  chunk ağa dönüşümü 0, doku yükleme 0. Örtüsüz V0'da da aynı. **Kaynak test aracının ekran görüntüsü; ot sistemi değil.**
- Isınmış tur 2'de sıçrama yok. Görüntü kapalı koşulardan birinde (3. tekrar, hem V0 hem V2) 50-60 ms kareler var: readback,
  pipeline, chunk yok; sim/arka plan (cihaz ısıl ya da sistem) olası. Tek tekrarda görüldü, örtüden bağımsız; kesin hüküm yok.
- 32.3a "L0" yürüyüşü örtüsü gizli V2'ydi, gerçek örtüsüz değildi; bu ölçümde düzeltildi.
- Kayıt: oyunda ekran görüntüsü yok, üretimi etkilemiyor. Test aracı notu: başlangıç karesi ölçüm penceresinin dışına alınmalı
  ya da görüntü ayrı koşuda alınmalı (bu aşamada `shots:false` ile yapıldı).

## 10. K3'e göre kalan farklar

| Konu | Durum (R1) | Kalan fark |
|---|---|---|
| Doğal kümelenme | kümeler ve boşluklar var, yol kenarı kuru ot şeridi | K3'te çim kesintisiz halı + seyrek iri tutam; bizde tutam ağırlıklı, aradaki zemin çıplak (zemin dokusunun işi, 32.3b-2/zemin) |
| Zemine oturma | kök koyu, AO | K3'te çim dibinde yosun/nem geçişi; kartların zemine geçişi hâlâ keskin |
| Çeşitlilik | 16 hücre, ton/uç değişimi | orman kenarında eğrelti K3'teki kadar iri ve baskın değil |
| Uzaktan okunurluk | mip_alpha + 12-20 m ile kütle okunuyor | K3'te uzak çim renk kütlesi olarak sürüyor; bizde 20 m sonrası zemin dokusuna kalıyor |
| Yoğunluk dengesi | Z3 orta, Z4 seyrek, Z5 boş | açık çayırda K3 daha dolu; kart artırmadan zemin dokusuyla desteklenmeli |
| Hareket kararlılığı | tutam başına solma, sabit yerleşim, dönüş farkı ≈ 0 | rüzgâr açıkken cihazda titreme gözle denetlenmedi |

## 11. Öneriler (onay bekliyor; 32.3b-2'ye geçilmedi)

1. **Orta: R1** (16 hücreli R1 atlası, karışım 41/28/17/9/4, `mip_alpha` 0,15, `tuft_fade`, solma 12-20 m,
   `normal_bend` 0,35). R0'a göre %11 az kart, daha okunur; GPU farkı PC'de ölçülemiyor.
2. **Yüksek: R1 + solma 15-24 m** (deneysel, kamera B'de ufka kadar dolu, +0,01-0,02 ms PC).
3. **R2** (−%28 kart, −%22 chunk üretimi): kamera A'da R1'e çok yakın; zayıf cihaz Orta'sı için yedek.
4. **Düşük: L0.** L1-R hazır, ama durağan ölçümdeki +4 ms açıklanmadan açılmamalı.
5. Atlas: G4-B çıkarılsın; G2-E düşük ağırlıkta kalsın; G1-E yalnız ton düzeltmesiyle kullanılsın. Taş atlası sıkıştırılsın (32.3b-1 raporundaki "normal haritası" ifadesi yanlıştı: ikinci doku taş atlası).
6. Takılma: üretimde ekran görüntüsü yok, ot sistemi temiz. Akışta chunk bırakma işi kareler arasına yayılsın (tek 43 ms kare).
7. Zemin dokusu: K3'teki kesintisiz çim halısı kartla değil zemin dokusuyla verilmeli (kart artırmadan).

**Onay bekleyen:** R1 (Orta), R1 15-24 m (Yüksek), L0 (Düşük), G4-B'nin çıkarılması. Onaydan sonra 32.3b-2 (gerçek harita).
