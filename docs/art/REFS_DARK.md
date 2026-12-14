# Kalite hedefi referansları: "dark" seti (2026-12-14)

Görseller repo dışında: `C:\Users\Caglarium\golem-ref\dark\` (7 dosya). Kural (ART_DIRECTION "Referans kullanım kuralı"): **öğe değil, nitelik**.
Bina/köprü/değirmen tasarımları, karakter kıyafeti, golem göğüs motifi, sahne yerleşimi alınmaz. Burada yalnız malzeme, ışık, renk ve atmosfer tarifi ile sayılar var.
Kimlikler: d1 varlık sayfası, d2 yağmurlu akşam sahnesi, d3 malzeme karoları, d4 bulutlu orman yolu, d5 alacakaranlık + fener,
d6 altın saat köy, d7 gündüz şelale/nehir.

## Envanter (2026-12-14, Aşama 32.0)
`C:\Users\Caglarium\golem-ref\` altında yalnız `dark\` var (7 dosya). **ref5–ref9 (orman toprağı + yaprak, taş patika, kümeli seyrek
çimen, çakıl/taş, çamur) PC'de yok**: tablette kaldı (Aşama 32 pilotu yalnız sayılarını kaydetti, `docs/art/stage-32/README.md`).
Gelene dek zemin nitelikleri aşağıdaki "Zemin yerine" maddesinden alınır.

| Kimlik | Dosya | Nitelik (1–2 cümle) |
|---|---|---|
| d1 | ref-dark-1-assets.png | Varlık sayfası: her yüzey ıslak, yosunlu, yıpranmış; taşta blok başına ton farkı, ahşapta gri-kahve lif ve pas. Her varlık kendi küçük zemin adasıyla (çakıl, ot, birikinti) yere oturuyor. |
| d2 | ref-dark-2-scene.png | Yağmurlu akşam: soğuk gri-mavi dağınık ışık, tek sıcak fener ıslak taşta uzun yansıma bırakıyor. Sis ve dere buharı katmanlı; gölgeler koyu ama okunur. |
| d3 | ref-dark-3-materials.png | Malzeme karoları: ıslak kaldırım, tekerlek izli çamur + çakıl, berrak sığ su, kesme taş, perçinli koyu tahta, arduvaz. Hepsi orta tonlu, ince parlama ve kir katmanlı; düz renk yok. |
| d4 | ChatGPT 02_47_02 | Bulutlu orman yolu: çamurda tekerlek izi ve gök yansıtan birikintiler, kenarda turuncu-kahve yaprak, kuru ot tutamı, yosunlu kaya. Uzak plan gri siste söner, ağaç gövdeleri 3 kademe. |
| d5 | ChatGPT 02_47_37 | Alacakaranlık: soğuk mavi sis ile sıcak fener/ateş adacıkları arasında güçlü sıcak-soğuk kontrast; ıslak tahtada sıcak parlama. Köpüklü su ve kaya en karanlıkta bile ayrıntılı. |
| d6 | ChatGPT 02_48_31 | Altın saat: alçak sıcak güneş, uzun yumuşak gölge, havada duman/toz; çamurda ayak izi ve birikinti, saman. Doygunluk en yüksek ref, yine de toprak tonları baskın. |
| d7 | ChatGPT 02_49_09 | Bulutlu gündüz nehir: sığ berrak suda dip taşları, köpük ve buhar; kayalar köşeli, yosun yamalı. Kuru sarı ot öbekleri soğuk gri-yeşil paleti kırıyor. |

**Zemin yerine (ref5–9 gelene dek):** çamur + çakıl + tekerlek izi, izlerde gök yansıtan su (d3, d4, d6); yol kenarında kümeli kuru ot,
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
