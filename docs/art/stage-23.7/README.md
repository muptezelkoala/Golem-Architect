# Aşama 23.7: ışık, VFX ve düşman çeşitliliği seçim sayfası

Tüm görüntüler tabletten alındı: tam ekran, Orta kalite, 1280 px. Stil **S3 (gotik harabe)** kilitli.
Seçimini aşağıdaki **SEÇİM TABLOSU**na yaz (ya da `godot/data/art/choices.json` içindeki `choice` alanlarına).
Şu anki değerler yalnız geçici yer tutucudur, varsayılan sayılmaz:
- ışık: **L1** (`provisionalLighting`);
- golem: V1;
- düşmanlar: V1–V3 kampta karışık.

Kilitleme Aşama 23.8'de yapılacak. Bütün model ve dokular `tools/art/` betikleriyle üretildi, hazır varlık yok.

Debug'da denemek için:
- `--lighting L2`, ya da oyun içindeki "Işık" düğmesi;
- `--model-sheet enemy_rogue` / `future`;
- `--shot camp --fx quake`.

## a) Işık kurguları (S3)

Her kurgu: gölgeli en çok 1 ışık (güneş/ay) ve gölgesiz nokta ışık havuzu. Nokta ışıkları golemin yakınından
seçilir, mesafeyle söner ve titrer. Ucuz sahte ışık olarak zeminde additive parıltı lekeleri kullanılır.
LightmapGI yok. Okunabilirlik için düşmanlarda ve golemde kenar ışığı var, düşman gözleri güçlendirildi.
Golemin kendi ışığı ve enerji parçacıkları kaldırıldı; enerji çizgileri parametre olarak duruyor, varsayılanı kapalı.

| Kurgu | Ana ışık | Nokta ışık (en çok) | Sis / renk | Ortam efekti |
|---|---|---|---|---|
| **L1 Ay ışığı ve meşaleler** | soğuk mavi ay, alçak, gölgeli | 6: meşale direkleri, kamp ateşi + 2 meşale | orta soğuk sis | sis panelleri, toz zerreleri |
| **L2 Sisli alacakaranlık** | alçak turuncu güneş, uzun gölgeler | 3: yalnız kamp ateşi (meşaleler sönük) | kalın sıcak sis | sahte ışık huzmeleri (additive kartlar), yoğun sis panelleri, sıcak zerreler |
| **L3 Karanlık gece, ateş ve büyü** | çok zayıf ay, gölgesiz | 8: meşale, kamp ateşi, pencereler, yetenek flaşı | koyu lacivert sis | koyu sis panelleri, soluk zerreler |

| Konum | L1 | L2 | L3 |
|---|---|---|---|
| Köprü | ![](L1-kopru.png) `L1-kopru` | ![](L2-kopru.png) `L2-kopru` | ![](L3-kopru.png) `L3-kopru` |
| Yol | ![](L1-yol.png) `L1-yol` | ![](L2-yol.png) `L2-yol` | ![](L3-yol.png) `L3-yol` |
| Harap köy | ![](L1-koy.png) `L1-koy` | ![](L2-koy.png) `L2-koy` | ![](L3-koy.png) `L3-koy` |
| Kamp savaşı | ![](L1-kamp.png) `L1-kamp` | ![](L2-kamp.png) `L2-kamp` | ![](L3-kamp.png) `L3-kamp` |

Performans (64 düşman, savaş + yetenekler, 45 sn):

| Kurgu | FPS | %1 low | draw | Nokta ışık (ort.) |
|---|---|---|---|---|
| L1 | 59,9 | 49,4 | 188 | 6 |
| L2 | 59,9 | 54,6 | 190 | 1,9 |
| L3 | 59,9 | 47,1 | 154 | 6 |

Ayrıntı: `docs/perf/godot-s23.7.md`.

## b) VFX (savaşta, L1)

GPU'da hareket eden, havuzlu parçacıklar kullanılır: 2 MultiMesh halka tampon (additive + alfa), CPU yalnız
doğumda yazar. Atlas `tools/art/make_vfx.gd` ile üretilir. Toplam ek maliyet 2 draw; ortalama ~230 canlı
parçacık, yetenek patlamasında ~1150.

| Efekt | Görüntü | İçerik |
|---|---|---|
| Yer Vuruşu | ![](vfx-yer-vurusu.png) `vfx-yer-vurusu` | şok halkası, toz, zemin çatlağı, taş kırıntısı |
| Taş Tozu | ![](vfx-tas-tozu.png) `vfx-tas-tozu` | yayılan toz bulutu, alan boyunca toz |
| Kafa Darbesi | ![](vfx-kafa-darbesi.png) `vfx-kafa-darbesi` | kıvılcım, koni izi |
| Deprem | ![](vfx-deprem.png) `vfx-deprem` | çatlaklar, titreyen toz, halka |
| Vuruş | ![](vfx-vurus.png) `vfx-vurus` | temel vuruş kıvılcımı (kritikte daha büyük) |
| Ölüm | ![](vfx-olum.png) `vfx-olum` | kemik tozu ve kırıntısı |

Ayrıca oyunda: kamp ateşi + kor + duman, meşale alevi, zemin sis panelleri, havada toz zerreleri.

## c) Golem (enerji efektleri kapalı)

![](golem.png) `golem-V1` `golem-V2` `golem-V3` (satırlar V1, V2, V3; sütunlar ön / yan / arka / 3/4 / yürüme / saldırı)

## d) Düşman çeşitliliği

Tek iskelet ve tek animasyon seti kullanılır (10 klip). Değişen öğeler: kemik yaşı/rengi, kumaş rengi, miğfer, zırh,
omuzluk, pelerin/cüppe/paçavra, silah, kalkan/hançer/yay, sırt eşyası, eğik duruş ve boy.

Teknik: VAT ve görünüm başına bir MultiMesh. 64 düşmanda 4 → 12 MultiMesh, yani +8 draw (gölge geçişiyle en çok +16).
İsimler yer tutucudur, oynanış değişmedi.

| Tür (sim) | Görüntü | V1 | V2 | V3 |
|---|---|---|---|---|
| Soldier (minion) | ![](enemy-soldier.png) | `enemy-soldier-V1` paslı yuvarlak miğfer, göğüs zırhı, kılıç + yuvarlak kalkan (2276 üçgen) | `enemy-soldier-V2` bascinet, omuzluk, kılıç + damla kalkan (2372) | `enemy-soldier-V3` miğfersiz, paçavra, kırık kılıç + kırık kalkan, koyu yaşlı kemik (2192) |
| Rogue | ![](enemy-rogue.png) | `enemy-rogue-V1` kapüşon, kısa pelerin, iki hançer, eğik (2252) | `enemy-rogue-V2` başlık, kemer, iki hançer, en eğik (2204) | `enemy-rogue-V3` kapüşon, uzun pelerin, kris + hançer (2240) |
| Brute (warrior) | ![](enemy-brute.png) | `enemy-brute-V1` bascinet, ağır zırh, iki elli balta (2392) | `enemy-brute-V2` boynuzlu miğfer, dikenli omuzluk, gürz (2452) | `enemy-brute-V3` kapalı büyük miğfer, kısa pelerin, iki elli kılıç (2424) |
| Acolyte (mage) | ![](enemy-acolyte.png) | `enemy-acolyte-V1` kapüşon, cüppe, kafatası asa (2372) | `enemy-acolyte-V2` taç, cüppe + pelerin, kıvrık asa (2398) | `enemy-acolyte-V3` başlık, cüppe, kristal asa (2356) |

Boy: Brute ×1,14–1,2, Rogue ×0,93–0,96 (`godot/data/art/enemies.json`).

### Gelecek türler (yalnız model sayfası, oyunda yok)

![](enemy-future.png)

| Kod | Tarif | Üçgen |
|---|---|---|
| `future-risen` | çıplak, paçavralı, eğik, silahsız | 2124 |
| `future-bone-archer` | kapüşon, yay, sırtta sadak | 2308 |
| `future-shieldbearer` | bascinet, kule kalkanı + mızrak | 2352 |
| `future-legion-captain` | sorguçlu miğfer, ağır zırh, pelerin, kılıç, sırtta sancak | 2530 |
| `future-bone-hound` | dört ayaklı ayrı iskelet (20 kemik, 3 klip: bekleme / yürüme / ısırma), görüntüde 1,5× | 2242 |

## SEÇİM TABLOSU

Her satıra "beğenildi / değişmeli / çıkarılsın" ya da bir seçenek kodu yaz. Değişmeli dediğin satıra kısa bir not ekle.

| Konu | Seçenekler | Senin seçimin | Not |
|---|---|---|---|
| Işık kurgusu | L1 / L2 / L3 | | |
| Golem görünümü | golem-V1 / V2 / V3 | | |
| Soldier görünümleri | V1 / V2 / V3 (karışık kalabilir: "hepsi" ya da "V1,V3") | | |
| Rogue görünümleri | V1 / V2 / V3 | | |
| Brute görünümleri | V1 / V2 / V3 | | |
| Acolyte görünümleri | V1 / V2 / V3 | | |
| VFX: Yer Vuruşu | beğenildi / değişmeli / çıkarılsın | | |
| VFX: Taş Tozu | beğenildi / değişmeli / çıkarılsın | | |
| VFX: Kafa Darbesi | beğenildi / değişmeli / çıkarılsın | | |
| VFX: Deprem | beğenildi / değişmeli / çıkarılsın | | |
| VFX: vuruş + ölüm | beğenildi / değişmeli / çıkarılsın | | |
| Gelecek: Risen | beğenildi / değişmeli / çıkarılsın | | |
| Gelecek: Bone Archer | beğenildi / değişmeli / çıkarılsın | | |
| Gelecek: Shieldbearer | beğenildi / değişmeli / çıkarılsın | | |
| Gelecek: Legion Captain | beğenildi / değişmeli / çıkarılsın | | |
| Gelecek: Bone Hound | beğenildi / değişmeli / çıkarılsın | | |
