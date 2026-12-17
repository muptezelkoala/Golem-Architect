# Kalite hedefi referansları: "dark" seti (2026-12-14)

## Güncel kalite kaynakları · Session 03 · 17 Aralık 2026

**Kullanıcı kararı.** Ana çift kamp ve K3 önceliklidir. d1–d7 belirli sorular için tamamlayıcıdır. [Kullanım ilkeleri](../ART_DIRECTION.md) ve [oyun karşılaştırması](ASSET_AUDIT.md) birlikte okunur. Aşağıdaki dosyalar `~/golem-ref/` altındadır. Her PNG açıldı, görsel olarak incelendi ve özgün dosya baytlarından SHA256 hesaplandı. Verilen 12 haneli önekler 9/9 eşleşti. Tam özetler bu incelemenin kaydıdır.

| Öncelik ve dosya | Piksel | SHA256 | Görülen özellik ve değerlendirme alanı |
|---|---|---|---|
| Ana `kamp.png` | 1672×941 | `AD66AA18AA45E30C710891E403C1E466BF9CED7DF4B19BE1BD7B6A2022DBC267` | Ateşin çevresindeki iskeletlerin ince eklemleri, iri taş kütleye karşı seçiliyor. Duman yükselirken çadır kıvrımları, araba tekeri ve çamurdaki kısa yansıma okunuyor. Modelleme, anatomi, kamp objeleri, yerel ışık, atmosfer, zemin ve açık savaş alanı. |
| Ana `K3.png` | 1672×941 | `A092BB23E62AE6C951044B19542ABC7587B39D80E03B6627DD47B84E181B5260` | Teker izleri yükselip ahşap köprüye bağlanıyor. Taş dayanak, yarılmış kıyı, sığlık, kökler ve seyrek örtü süreklilik kuruyor. Arazi profili, patika, ağaç, kaya, bitki ve dere bütünlüğü. |
| Ek `dark/d1.png` | 1672×941 | `A1F61ED05D330BB5955212BEA4AAE23F5CDEC1CBB4519D65B2CA6C90CB747A37` | Gri fonda eklemli taş gövde, kaburga ve eklemleri seçilen iskelet, kırık kemer, ahşap araba, çatlak kaya ve eğrelti. Siluet, birleşim, malzeme ayrımı ve yüzey işçiliği. |
| Ek `dark/d2.png` | 1672×941 | `8CEFC0D255444259AABCB616ECEA6C357EE2929B29901DA69E62727B7B2D9A56` | Islak teker izlerinde gök ışığı, pencere altında sıcak yansıma, uzakta solan yıkıntılar. Yağmur, nem, çamur, sis ve yapıların araziye oturması. |
| Ek `dark/d3.png` | 1536×1024 | `740D1CDE1C51A7E0C7F49EEF1FE8D8C636990FD6E333BA9A78BDE40DEEF28AD3` | Altı yüzey örneğinde likenli taş derzi, ahşap lifleri, paslı perçinler, gömülü döşeme, yapraklı orman tabanı ve yosunlu dere taşları. Ayrıntı ölçeği ve pürüzlülük farkı. |
| Ek `dark/d4.png` | 1672×941 | `6EC74634B3C4E7BDE86DB3020D539590B7A376FE8F8090EC0CB9D92AA9C01D47` | Önde açıkta kökler ve eğreltiler, yol boyunca farklı boylarda çalılar, arkada sise karışan gövdeler. Orman katları, doğal yamaç ve görüş derinliği. |
| Ek `dark/d5.png` | 1672×941 | `20FDF7425C821194796F2862A7C623DAFABFA1925CDC373A7E591A16BB4D6418` | Alacakaranlıkta fener taş yola ve kemerin bir yüzüne vuruyor. Dere tarafı soğuk kalıyor. Yerel ışığın menzili, harabe silueti ve gölgede derz okunurluğu. |
| Ek `dark/d6.png` | 1672×941 | `AD23FCD2AB938FD4FC242C9719B15FD003D0C315D61609BB1D338AAC547D6C6C` | Alçak güneşte çatı kenarları, sıva ve ahşap ayrışıyor. Kuyu çevresindeki insanlarla yapıların oranı seçiliyor. Köy bütünlüğü, NPC duruşu ve gölge yönü. |
| Ek `dark/d7.png` | 1672×941 | `8574F100614AD020D17FA1C6752264F0350849F09289BB0656C3319F21664233` | Kademeli düşüşte beyaz köpük, derinde koyu yeşil su, sığda görünür taşlar ve köklü kıyı. Akıntı yönü, şelale, dere yatağı ve kıyı geçişi. |

### Salt okunur ölçüm bulguları

[ref-stats](../../tools/art/ref-stats) referanslara tam kare uygular. [img.gd](../../tools/art/img.gd) stats hesabı Godot çalıştırılmadan RGB8 piksel verisi üzerinde Pillow ve NumPy ile tekrarlandı. Sol üstten başlayarak x ve y adımı 4 px, bölge (0,0)–(1,1), sağ ve alt sınır hariç. d3 için 98 304, diğer her kare için 98 648 örnek. sRGB kanalları 0–1, Y = 0,2126R + 0,7152G + 0,0722B. Sıralı dizide sıfır tabanlı ⌊n·p⌋, RGB aritmetik ortalaması, HSV doygunluğu ortalaması. Sıcak örnek Y > 0,4 ve R > 1,5B ve S > 0,35. Uzak y/H < 0,30, yakın y/H > 0,70. Kontrast, ilgili bandın Y popülasyon standart sapması σ. Yuvarlama ve toplama hassasiyeti motorla son basamakta ayrışabilir. Tabloda ondalık ayırıcı nokta.

| Dosya | P10 / P50 / P90 | Ortalama R / G / B | S | Sıcak % | Uzak ort. | σ uzak | σ yakın |
|---|---|---|---|---|---|---|---|
| kamp | 0.117 / 0.219 / 0.348 | 0.240 / 0.228 / 0.216 | 0.186 | 1.190 | 0.218 | 0.100 | 0.088 |
| K3 | 0.182 / 0.316 / 0.474 | 0.352 / 0.321 / 0.272 | 0.235 | 4.106 | 0.303 | 0.110 | 0.111 |
| d1 | 0.176 / 0.441 / 0.464 | 0.391 / 0.374 / 0.359 | 0.116 | 0.652 | 0.410 | 0.109 | 0.118 |
| d2 | 0.157 / 0.273 / 0.409 | 0.286 / 0.281 / 0.273 | 0.160 | 0.709 | 0.299 | 0.100 | 0.100 |
| d3 | 0.124 / 0.249 / 0.423 | 0.296 / 0.260 / 0.214 | 0.299 | 1.844 | 0.280 | 0.114 | 0.128 |
| d4 | 0.196 / 0.320 / 0.472 | 0.362 / 0.324 / 0.278 | 0.248 | 3.268 | 0.355 | 0.113 | 0.095 |
| d5 | 0.132 / 0.239 / 0.374 | 0.254 / 0.247 / 0.238 | 0.182 | 2.245 | 0.244 | 0.088 | 0.099 |
| d6 | 0.194 / 0.326 / 0.487 | 0.382 / 0.328 / 0.269 | 0.288 | 10.890 | 0.320 | 0.125 | 0.108 |
| d7 | 0.181 / 0.309 / 0.464 | 0.335 / 0.319 / 0.270 | 0.216 | 3.613 | 0.298 | 0.123 | 0.105 |

**Yorum.** Kampın P50'si 0,219 iken ateş çevresinde dar bir sıcak alan var. K3'te daha yüksek sıcak piksel oranına toprak da katkı yapabilir. Bu eşik ışık kaynağı saymaz. Bantlar kamera derinliğinin yaklaşık göstergesidir. d1'in gri fonu ve d3'ün altı bağımsız yüzeyi nedeniyle bu iki satırın parlaklığı ve bant farkları sahne hedefi olamaz. Tek bir gündüz eşiği de tüm seti temsil etmez. Eski oyun ölçümlerinde HUD dışı varsayılan alan (0,20, 0,06)–(0,75, 0,62), zemin deneyinde (0, 0)–(1, 0,95) olabilir. Kadraj ve saat eşleşmeden doğrudan puanlama güvenilmez. Siluet, temas, yüzey ölçeği ve hareket ayrıca gözle incelenir.

## Tarihsel kayıt · 14 Aralık 2026

Aşağıdaki eski dark dosya adları, makine yolları, tarifler, ölçümler ve hedefler özgün kayıttır. Güncel dosya kimlikleri ve ölçümler üsttedir. Aynı d numarası içerik eşitliği kanıtlamaz.

Görseller repo dışında: `C:\Users\Caglarium\golem-ref\dark\` (7 dosya). Kural (ART_DIRECTION "Referans kullanım kuralı"): **öğe değil, nitelik**.
Bina/köprü/değirmen tasarımları, karakter kıyafeti, golem göğüs motifi, sahne yerleşimi alınmaz. Burada yalnız malzeme, ışık, renk ve atmosfer tarifi ile sayılar var.
Kimlikler: d1 varlık sayfası, d2 yağmurlu akşam sahnesi, d3 malzeme karoları, d4 bulutlu orman yolu, d5 alacakaranlık + fener,
d6 altın saat köy, d7 gündüz şelale/nehir.

## Envanter (2026-12-14)
Geçerli referansların hepsi `C:\Users\Caglarium\golem-ref\` altında: şu an `dark\` klasöründeki 7 görsel (kullanıcı kararı:
eski ref5–ref9 kullanılmıyor). Zemin türlerinin nitelikleri bu görsellerden, özellikle d3 malzeme sayfasından (ıslak taş döşeme,
çamurlu yol, dere taşları) ve aşağıdaki "Zemin" maddesinden alınır.

| Kimlik | Dosya | Nitelik (1–2 cümle) |
|---|---|---|
| d1 | ref-dark-1-assets.png | Varlık sayfası: her yüzey ıslak, yosunlu, yıpranmış; taşta blok başına ton farkı, ahşapta gri-kahve lif ve pas. Her varlık kendi küçük zemin adasıyla (çakıl, ot, birikinti) yere oturuyor. |
| d2 | ref-dark-2-scene.png | Yağmurlu akşam: soğuk gri-mavi dağınık ışık, tek sıcak fener ıslak taşta uzun yansıma bırakıyor. Sis ve dere buharı katmanlı; gölgeler koyu ama okunur. |
| d3 | ref-dark-3-materials.png | Malzeme karoları: ıslak kaldırım, tekerlek izli çamur + çakıl, berrak sığ su, kesme taş, perçinli koyu tahta, arduvaz. Hepsi orta tonlu, ince parlama ve kir katmanlı; düz renk yok. |
| d4 | ChatGPT 02_47_02 | Bulutlu orman yolu: çamurda tekerlek izi ve gök yansıtan birikintiler, kenarda turuncu-kahve yaprak, kuru ot tutamı, yosunlu kaya. Uzak plan gri siste söner, ağaç gövdeleri 3 kademe. |
| d5 | ChatGPT 02_47_37 | Alacakaranlık: soğuk mavi sis ile sıcak fener/ateş adacıkları arasında güçlü sıcak-soğuk kontrast; ıslak tahtada sıcak parlama. Köpüklü su ve kaya en karanlıkta bile ayrıntılı. |
| d6 | ChatGPT 02_48_31 | Altın saat: alçak sıcak güneş, uzun yumuşak gölge, havada duman/toz; çamurda ayak izi ve birikinti, saman. Doygunluk en yüksek ref, yine de toprak tonları baskın. |
| d7 | ChatGPT 02_49_09 | Bulutlu gündüz nehir: sığ berrak suda dip taşları, köpük ve buhar; kayalar köşeli, yosun yamalı. Kuru sarı ot öbekleri soğuk gri-yeşil paleti kırıyor. |

**Zemin türleri için:** çamur + çakıl + tekerlek izi, izlerde gök yansıtan su (d3, d4, d6); yol kenarında kümeli kuru ot,
çürük yaprak, kök, yosunlu taş (d4, d7); taş patika = yarı gömük, aralarında çamur ve ot olan düzensiz levhalar (d3, d4); boş, düz renk zemin yok.

## Malzeme
- **Islaklık her yerde:** taş ve tahtada ince, kırık parlama (pürüzlülük düşük ama tekdüze değil), çukurlarda su birikintisi ve gök yansıması (d2–d4, d3 karo 1–2).
- **Taş:** kesme blokta kırık kenar, yüzeyde ince damar ve leke; derzde yosun ve koyu kir; tek renk değil, blok başına ton farkı (d1, d3).
- **Ahşap:** koyu, gri-kahve, lif ve çatlak belirgin; kenarlar yıpranmış, uçlar kırık; demir perçin ve bağlantıda pas lekesi (d3, d5).
- **Zemin:** çamur + çakıl + tekerlek izi; izlerde su. Kenarda kuru ot, çürük yaprak, kök. Boş, düz renk zemin yok (d3, d4, d6).
- **Kaya:** büyük kütleler köşeli ve kırık, üstte yosun yaması, dipte çakıl ve ot (d1, d7).
- **Su:** sığda dip taşları görünür (berrak, yeşil-gri), akıntıda beyaz köpük, yüzeyde soğuk gök yansıması (d3, d7).
- **Kumaş:** sararmış, yırtık ve sarkık kenar, ıslak lekeler (d1, d5).
- Yüzeylerde her ölçekte kir, aşınma ve onarım izi var; "yeni" yüzey yok.

## Işık
- **Dağınık, yumuşak ana ışık:** bulutlu gökten gelir; gölge yumuşak, kontrast orta. Sert güneş gölgesi yok (d2, d4, d7).
- **Sıcak adacıklar:** fener, ateş, ocak küçük ve yoğun. Çevresinde ıslak zeminde turuncu yansıma, çapı birkaç metre (d2, d5).
- d6 tek istisna: alçak sıcak güneş, uzun gölgeler, havada toz. Kurtarılmış yer hissi için örnek.
- Ortam gölgesi (AO) temas noktalarında güçlü: taş dipleri, derzler, çatı altları.
- Kenar ışığı yok denecek kadar az. Okunurluk siste silüet ve sıcak/soğuk kontrastından geliyor.

## Renk (sayılar: `img.gd stats`, tüm görsel; lüma 0–1)
d1 (düz gri fon üstünde varlık sayfası) tabloda yok: fon ölçümü bozuyor.

| Ref | p10 | p50 | p90 | sat | sıcak % | uzak plan ort. | ort. RGB |
|---|---|---|---|---|---|---|---|
| d2 akşam yağmur | 0,14 | 0,24 | 0,36 | 0,15 | 0,4 | 0,23 | 0,25 0,24 0,25 |
| d3 malzeme | 0,14 | 0,26 | 0,40 | 0,11 | 0,0 | 0,26 | 0,27 0,27 0,26 |
| d4 orman yolu | 0,15 | 0,28 | 0,45 | 0,31 | 4,1 | 0,29 | 0,34 0,28 0,24 |
| d5 alacakaranlık | 0,09 | 0,19 | 0,34 | 0,24 | 2,8 | 0,24 | 0,24 0,20 0,18 |
| d6 altın saat | 0,15 | 0,27 | 0,46 | 0,43 | 13,8 | 0,30 | 0,38 0,27 0,21 |
| d7 gündüz nehir | 0,19 | 0,32 | 0,52 | 0,15 | 2,1 | 0,33 | 0,36 0,34 0,32 |
- Palet: soğuk gri-yeşil ve toprak kahvesi; doygunluk düşük. Doygun renk yalnız ateş/fener turuncusu ve tek tük pas/kırmızı kumaş.
- Karanlık sahnelerde bile (d2, d5) p10 ≥ 0,09: gölgeler ezilmiyor, detay okunuyor. "Karanlık ama okunur".
- **PC taban (Orta, `docs/art/pc-baseline`, 3B alan) ile fark:** oyun gündüz p50 0,12–0,15 (ref 0,24–0,32), gece/alacakaranlık
  0,06–0,12 (ref d5 0,19); p10 0,01–0,07 (ref ≥ 0,09). Yani oyun tümden daha karanlık ve gölgeler eziliyor. Uzak plan
  ortalaması 0,06–0,15 (ref 0,23–0,33): sis/uzak plan ref'te daha açık ve gri. Ölçütün "sat" değeri koyu piksellerde şiştiği için
  oyunda 0,28–0,46 çıkıyor; doygunluk karşılaştırması için koyu pikselleri dışlayan ölçüt gerekiyor.

## Atmosfer
- **Katmanlı sis:** ön plan net; orta plan hafif sisli; uzak plan gri siste söner. Ağaç silüetleri 2–3 kademe (d4, d5).
- **Havada hareket:** ince yağmur çizgileri, nehirden kalkan buhar, bacadan duman (d2, d5, d7). Sahnenin "canlı" kalmasını sağlıyor.
- **Yoğun ölçek ayrıntısı:** her metrede bir şey var (taş, kök, yaprak, ot tutamı, su birikintisi); boş zemin oranı çok düşük.
- **Ağaç:** gerçek oranlı gövde, kabuk dokusu, yosun; yapraksız ağaçta ince dal ağı (d2). Koni/katman ağaç yok.
- **Ölçek:** karakter küçük, çevre büyük. Kamera yüksek ve eğik, perspektif belirgin (d2, d5).
