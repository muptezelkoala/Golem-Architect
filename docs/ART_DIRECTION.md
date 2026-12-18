# Sanat yönü: karanlık fantezi dünyası (Aşama 23.6'dan itibaren)

[18 Aralık dünya tarihi](design/WORLD_HISTORY.md) · Canlı yeşil ormanlar felaket öncesi döneme aittir. Açılışta korucunun başından rün taşı sökülmüştür. Bone Lord’un başı final ödülüdür. Altı müttefik, düşman iskeletlerinden görünüş ve hareket içinde ayırt edilebilmelidir.

Felaketten birkaç yıl sonra geçen post-apokaliptik karanlık fantezi. Kül, yanık kabuk, kuru dallar ve aşınmış harabeler baskın. Yer yer canlı bitkiler var, yemyeşil orman görünümünden kaçın. K3, d4 ve kampın materyal, ışık ve model kalitesini doğal geometri ve Android performans hedefiyle koru.

## Güncel sanat yönü ve yetki · Session 03 · 17 Aralık 2026

**Kullanıcı kararı.** Gerçekçi karanlık fantezi, ağır ve aşınmış biçimler, soğuk nötr çevre ve sınırlı sıcak ışık korunur. İşgal ve kurtuluş aynı dünyanın farklı durumlarıdır. Golemin taş kütlesi, mevcut rün dili ve Bone Legion kimliği oyunun kendi tasarımından gelir. Karanlıkta bile oyuncunun ayağı, düşmanın saldırı yönü ve geçilebilir zemin seçilmelidir. Eski modeller kalite ölçütü olamaz. Yeni zemin ve malzemelerin niteliği eski modellere uyum uğruna düşürülmez.

[Dokuz onaylı görsel](art/REFS_DARK.md) içinde **kamp.png** model, anatomi, kamp objeleri, savaş boşluğu, zemin, ateş ve atmosfer için, **K3.png** arazi, patika, kaya, bitki katları, köprü ve dere bütünlüğü için ana kaynaktır. Tamamlayıcılar d1 biçim ve yüzey, d2 yağış ve nem, d3 malzeme ayrıntısı, d4 orman derinliği, d5 alacakaranlık, d6 köy ve insan ölçeği, d7 akış ve kıyı için kullanılır.

- Siluet, fiziksel oran, geometrik ayrıntı, aşınma, renk ilişkisi, ışık dağılımı, temas ve kompozisyon incelenir. Örneğin köprüde geçişin zemine nasıl oturduğu, kampta ateşin hangi yüzleri görünür kıldığı değerlendirilir.
- Onay yalnız kaliteyi kapsar. Karakter, özel golem biçimi veya sembolü, silah, zırh, eşya, NPC türü veya mesleği, düşman, bina, harita yerleşimi, mekanik, biyom ve başka yaratıcı içerik aktarılmaz. Görseller, kırpımlar ve türevler repo dışında kalır. Referanstan doku çıkarılmaz.
- Mevcut özgün geometri ve lisans politikası korunur. Teknik değerlendirme [üretim standardında](VISUAL_STANDARD.md), kanıtlar [envanterde](art/ASSET_AUDIT.md), sıra [yol haritasında](ROADMAP.md) tutulur. **Görsel kabul kullanıcıya aittir.** 32.3b-2 değerlendirmesi açıktır.
- Aşağıdaki geçmiş kararlarda ref1, ref4 ve eski dark setine yapılan atıflar tarihseldir. ref5–ref9 kullanılmaz. Eski seçim yetkisi, karşılaştırma istisnası veya aşama numarası bu güncel kapsamı genişletmez. Diğer sanat ve tasarım kararları korunur.

## Oyunun vizyonu (Aşama 31.1, kullanıcı)
- **Mobilde iyi seviye:** Android tablet ve telefonda akıcı (60 FPS hedef, kademe bütçeleri), görsel kalite mobil sınırında en iyisi.
- **Çocuksu değil:** oyuncak, çizgi film, parlak doygun renk, yuvarlak sevimli biçim yok.
- **Gerçekçi karanlık fantezi:** gerçek malzeme, gerçek ölçek, aşınmış ve kirli dünya (Kenshi, Wartales, KCD).
- **Atmosferik, iç karartıcı ama içine çeken:** karanlık zemin, katmanlı sis, uzak planda derinlik, küçük sıcak ateş adacıkları,
  soğuk ay ışığı; kasvetli ama oyuncuyu dışlamayan, keşfe çağıran.
- **Akıcı ve sürükleyici:** takılmasız kare süresi, okunur dövüş, kesintisiz dünya.

Golem, Bone Lord'un işgal ettiği krallıklarda yağmalanmış köyleri kurtarır. İşgal altındaki dünya karanlık, sisli ve soğuktur;
kurtarılan yerler ısınır ve açılır. **Aşama 23.8'den itibaren tek dil:** tek tema (`godot/data/themes/world.json`), her model
tek dosya, seçim tablosu yok; kararları Claude verir ve gerekçesini yazar (`godot/data/art/choices.json` tek değerli kayıt).

## Görsel yön: gerçekçi karanlık fantezi (Aşama 30.5+31, kullanıcı kararı; çelişen eski maddelerin önüne geçer)
Referans: Kenshi, Wartales, Kingdom Come: Deliverance. Gerçek ölçekli, gerçek malzemeli, ağır ve yıpranmış bir dünya;
stilize, düşük poligon, oyuncak/kil görünümü, düz renkli yüzey ve abartılı oran YOK. Platform yalnız Android (Tab S10 FE ana cihaz).
- **Malzeme gerçekliği:** zemin, kaya, ahşap, taş, metal, kumaş, deri, kemik CC0 fotogrametri PBR dokularından
  (`godot/assets/materials/`, `docs/art/MATERIALS.md`); hepsi tek renk düzeltmesinden geçer (palet: soğuk, az doygun, toprak
  tonları; VISUAL_STANDARD albedo aralıkları). Prosedürel "benek" doku kalmaz.
- **Işık gerçekliği:** fiziksel tabanlı ışık (ton eşleme, pozlama, ortam/yansıma, AO, kademeli gölge); karanlık ama okunur.
- **Zemin = ekoloji:** dağılım nem, eğim, yükseklik, suya/yola/yerleşime uzaklık ve büyük bölgelerden gelir (`data/biomes.json`);
  rastgele yama yok, geçişler yükseklik tabanlı ve geniş (ot toprak çatlağından, toprak çakıl arasından çıkar).

## Referans kullanım kuralı (Aşama 30.5+31, kullanıcı)
Kullanıcının hedef görselleri (`~/golem-ref/`, repo dışı; kaynağı belirsiz, depo herkese açık) yalnız ölçüm ve nitelik için kullanılır.
- **Alınır (nitelik):** palet ve parlaklık dağılımı (histogram, ortalama renk), ışık oranı (karanlık zemin + küçük sıcak ateş/meşale
  adacıkları + soğuk ay ışığı), katmanlı sis ve uzak plan derinliği, düşük boş zemin oranı (örtü yoğun), aşınmış/ıslak/kirli malzeme hissi.
- **Alınmaz (öğe):** belirli bina/kule/kale tasarımları, sancak sembolü, zincirli golem, sahne yerleşiminin aynısı. Görseller repoya,
  belgelere veya karşılaştırma kareleri dışında hiçbir çıktıya girmez; belgelerde yalnız sayısal ölçüm ve nitelik tarifi yer alır.
- Ölçüm: aynı kamera açısından oyun karesi ile referansın lüma histogramı ve ortalama rengi (3B alan, HUD hariç); hedef atmosfer, detay değil.

## Özgün stil katmanı (gerçekçi tabanın üstünde oyunun kendi imzası; tüm projeye özgü modeller buna uyar)
- **Ortak şekil dili:** köşeli, ağır, aşınmış. Kalın kütleler, pahlı ve kırık kenarlar, yontulmuş yüzeyler; ince, zarif, yuvarlak
  "sevimli" form yok. Ahşap kaba yontulmuş, taş kesme ve çatlak, metal dövme ve paslı; her nesnede kullanım izi (aşınma, kir, onarım).
- **Bone Legion sembolleri:** üçlü kaburga yayı + dikey omurga çizgisi amblemi (sancak, kalkan, kamp direği); kemik kakma, ham
  demir perçin, kan kırmızısı kumaş (tek doygun vurgu). Lejyon yapıları kazık, kemik ve paslı demirden; insan yapısının
  üstüne çakılmış, köşeli ve düzensiz.
- **Golem rün motifleri:** köşeli, düz çizgili kazıma rünler (yuvarlak hat yok), blok derzlerini izler; yalnız golem ve onun
  etkilerinde soğuk mavi (enerji kapalıyken oyuk ve gölge olarak okunur). Köydeki onarılmış yapılarda aynı rün dili küçük
  taş işaretlerde (golemin dokunduğu yer) tekrar eder.
- **Köy/insan yapısı:** ahşap iskelet + sıva/taş dolgu, saz/tahta çatı, kaba demir bağlantılar; savaş hasarı (yanık, kırık, eksik).

## Atmosfer ilkesi (Aşama 30, kullanıcı tanımı; sonraki tüm görsel kararlar buna göre)
"İç karartıcı ama içine çeken, sürükleyici, derinliği yüksek atmosfer."
- **Karanlık sabit, dünya yer yer aydınlanır:** işgal altındaki taban karanlık, soğuk ve sislidir; oyuncu ilerledikçe ve köy
  kurtardıkça yerel olarak açılır (kurtarılan köyde sis çekilir, ışık ısınır, renk biraz canlanır). Aydınlanma ödüldür, varsayılan değil.
- **Sıcak ışık havuzları = umut ve hedef:** ateş, meşale, pencere ışığı karanlıkta yön gösterir; oyuncunun gözü ve adımı onlara çekilir.
  Sıcak renk yalnız ateşte ve kurtarılmış yerde.
- **Çevre anlatımı:** harabeler, yıkık çitler, terk edilmiş arabalar, kemik ve kalıntılar ne olduğunu sözsüz anlatır; boş alan bırakılmaz,
  her kümede bir "olmuş olay" izi bulunur.
- **Merak uyandıran uzak silüetler:** sisin içinde kule, sırt, dev ağaç, yıkık kale gibi okunur biçimler; derinlik katmanları
  (ön plan koyu, orta plan okunur, uzak plan siste söner) her kadrajda korunur.
- **Okunabilirlik bozulmaz:** karanlık atmosfer golem, düşman ve arayüzü gizlemez (kenar ışığı, silüet kontrastı, ışık havuzu).

## Aşama 27: referans yönü (geçerli kurallar; aşağıdaki eski maddelerle çelişirse bu bölüm geçer)
- **Işık havuzları + soğuk sis:** okunabilirlik genel ışıktan değil, yerel sıcak ışık havuzlarından ve silüet kontrastından gelir.
  Gece: soğuk mavi-gri ay (`daynight.json` ışık #93acd8 3,0, ortam #4e5c7c 3,2, `readabilityFloor` 0,9). Gündüz de kasvetli ve
  az doygun. Doygun renk yalnız sancak kırmızısı (`art_common` vurgu koruması: gerçek kırmızı/pas turuncusu doygunluğunu
  korur, soğuk tona ve toza girmez); ateş tek sıcak ışık. Aşama 28: turuncu güz ağaçları/çalıları kaldırıldı.
- **Ateş kaynakları (`render/scene_lights.gd`):** kamp ateşi, yanan harabe, mangal (kamp, köy), meşale (köy kapıları, köprü
  uçları, yol kenarı her 24 u), fener (onarılan köy). Gölgesiz nokta ışık en çok 8 (mesafe / öncelik: ateş 1,4 > mangal 1,2 >
  meşale/fener 1); kalanı alev + kor + duman parçacığı ve yer parıltısı (sahte). Alev sprite'ı yumuşak, yalayan dil (geniş yuvarlak taban,
  yırtık uçlar, yumuşak alfa); sarı koni alev yok. Yükseklik sisi vadide yoğun (`heightFog`).
- **Ölçü (yeni hedef, `docs/art/stage-27/README.md`):** 3B alanın lüma yüzdelikleri (HUD hariç). Gece: karanlık p25 0,03–0,08,
  havuz/karanlık p98/p25 ≥ 6, yanık piksel (> 0,35) %0,5–10. Gündüz: p50 0,15–0,25, oran 2–6. Eski "ortalama lüma" hedefi kalktı.
- **Arazi:** uçurum/sırt (`world.json terrain.cliffs`, sim'de geçilmez), nehir kanyonu, şelale (`rivers[].falls`; perde
  gölgelendiricisi + köpük/sis), taş döşeli toprak yol (düzensiz, eksik taşlar), dik yüz kaya (hücre/çatlak deseni yok; Aşama 28'den beri
  piksel başı gürültü yerine pişmiş `terrain_noise.png`), düz tepeler yosunlu toprak, uçurum eteğinde kaya blokları.
- **Props (`tools/art/make_props.gd`, `data/props.json`):** gotik harabe (duvar, sivri kemer, sütun), çadır, çit, araba,
  sandık, fıçı, kafes, mangal, meşale, fener, Legion sancağı (kırmızı, kemik amblem, rüzgarda salınır), köy sancağı, uzak
  bozulmuş kule (kırmızı yarıklar, yaylada, ulaşılmaz). Ağaç ailesi: koyu çam + çıplak kuru ağaç. Yer bitkisi: ince yapraklı
  kuru ot tutamı + alçak dallı kuru funda (koyu koni "ot kümeleri" yok).
- **PBR hattı (Aşama 28, `tools/art/make-pbr`, Blender + numpy, seed'li):** aile malzemeleri (taş tuğla, kaya, ahşap, metal,
  kumaş, kemik, props trim sheet) döşenebilir 1024 albedo / normal (OpenGL) / ORM, oyunda 512 (golem 1024), ETC2/ASTC + mipmap;
  aile başına tek malzeme (`render/shaders/pbr.gdshader`, Düşük'te normal kapalı). Pilotlar: harabe duvarı/kemer, araba, uçurum
  kayaları, golem. Hiçbir modelde triplanar çizgi/çatlak deseni yok.
- **Zemin, kaya, kamera (Aşama 29; ölçülebilir kurallar `docs/VISUAL_STANDARD.md`):** zemin 8 yapılı katman (toprak, çamur,
  yosun, çürük yaprak, çakıl, taş döşeme, kayalık, kuru ot; `tools/art/blender/ground.py`, benek yok, öğe damgası), köşe ağırlıkları
  (eğim/ıslaklık/yol/köy/kamp/uçurum), stokastik döşeme + yükseklik karışımı, ıslakta düşük pürüzlülük ve birikinti; kameraya yakın örtü
  (fasetli taş + kuru ot/yaprak/dal kartları). Dik yüz dünya hizalı triplanar tabakalı kaya (yatay tabaka, eklem, kırık yüz; gerilme
  yok), kaya modelleri köşeli. Kamera dar FOV perspektif, 30°; uzak silüetler siste söner; golemi örten ağaç/ev dither ile açılır.
  Vuruş parlaması nötr ve kısa; açık albedo tavanı (sRGB 0,55 → 0,62 yumuşak) ateş yanında patlamayı önler.
- **Golem (Aşama 28):** kaslara uyan kesme taş blok ve plakalar (39), derin derzler, iri omuz/ön kol, büyük yumruklar, öne eğik
  duruş, aşınmış kenarlar, blok başına ton, derzde kir/yosun, insan dışı taş yüz; ZİNCİR YOK. Kendi UV atlası + yüksek -> düşük
  normal / AO / ton bake (`tools/art/blender/golem.py`), triplanar yok. Mat taş: parlama kaynağı (albedo
  ×1,45 + fresnel rim emisyonu + göz parıltısı + enerji çizgisi, bloom'a taşıyordu) kaldırıldı; ROUGHNESS 1, speküler 0,04.
  Menü önizlemesi oyundaki malzemenin aynısı (tema değerleri malzeme oluşturulurken uygulanır).
- **Arayüz dili (Aşama 24'ün yerine):** koyu taş / dövme demir 9-slice paneller, oyma iç kenar, bakır köşe süsleri ve perçin,
  bakır ve kan kırmızısı vurgular (`tools/art/make_ui.gd` → `assets/gen/ui/`). Taş halka + rün ikonlu düğmeler, bakır bekleme
  halkası, demir joystick. Sekme çubuğu yarım boy (dokunma alanı 48 dp). NPC diyaloğu tam ekran değil: altta yarı saydam
  çerçeveli panel, daktilo metni, kamera NPC'ye yaklaşır. Varsayılan Godot fontu.

## Ortak ilkeler
- **Gece-gündüz (Aşama 23.8, `render/day_night.gd`, `data/art/daynight.json`):** 24 dk döngü (10 gündüz / 2 alacakaranlık /
  10 gece / 2 şafak), yeni oyun alacakaranlıkta (17:00), saat kayda girer, oynanışa etkisi yok. Tek DirectionalLight: gündüz güneş
  yayı, gece ay yayı (soğuk mavi-gri, uzun yumuşak gölge; ay ≥ 18°), geçişte söner. Ortam/sis/pozlama/glow/gök/ateş/huzme/rim
  saat eğrilerinden. Gece karanlık ama okunur; gündüz soluk, bulutlu, sınırlı doygunluk.
- **Sis/pus:** derinlik sisi her stilde açık; rengi ve yoğunluğu stile göre.
- **Sınırlı doygunluk:** renk ayarı doygunluğu 0,45–0,7; saf renk yalnız vurgu için.
- **Sıcak vurgu yalnız ateşte:** meşale, pencere, kor, ateş. Başka hiçbir yüzey sıcak parlak değildir.
- **Işık sahneden gelir:** golem ışık kaynağı değildir (mavi ışık ve enerji parçacığı yok).
  **Aydınlatma teknolojisi (mobil, Aşama 23.8):** gölgeli tek ışık (güneş/ay) + PCF yumuşak gölge (açısal mesafe), gökyüzü
  gölgelendiricisi (gradyan, güneş/ay diski, gece yıldız, ucuz bulut), glow/bloom (ekran karışımı, eşik 0,95), ACES + saate
  göre pozlama, arazide kayan bulut gölgesi, ıslak zemin ve zırh speküleri, düşman/golemde ince rim, alçak güneşte sahte
  huzme kartları (additive), güneşe bakarken soluk lens kartı. Yok: SSAO, SSIL, hacimsel sis, LightmapGI.
  Nokta ışık: dekoratif meşale/fener yok; yalnız kamp ateşi + işgalli köyde en çok 3 yanan harabe (gölgesiz, en çok 4,
  mesafeyle söner, gece güçlü gündüz zayıf; `render/scene_lights.gd`).
  Golemin enerji çizgileri/kristal emisyonu parametre (`golem.energyOn`, varsayılan kapalı); mavi yalnız golemde ve onun etkilerinde.
- **Okunabilirlik eşiği (karanlıkta bile):** ortam enerjisi ≥ 1,6 ve rim ≥ 0,3 (`daynight.json readabilityFloor`);
  ölçü: 3B alanın ort. sRGB lüması (cihaz) gündüz 80–90, alacakaranlık/gece ≥ 25–45 (Aşama 23.8: gündüz 84–89, gece 32–39).
  Golem, düşman, yol ve etkileşim noktaları en karanlık saatte de ayırt edilir. Ayrıca:
  - düşman göz parıltısı rütbe rengi (asker soluk yeşil, haydut kehribar, savaşçı kırmızı, büyücü mor; `data/art/view.json` eyes);
  - karakterlerde rim light (kenar ışığı);
  - loot ve etkileşim parıltısı (nadirlik rengi, yerdeki uzuv modeli);
  - HP çubukları ve hasar sayıları ışıktan bağımsız (unshaded).
- **Malzeme:** pürüzlü, kirli, aşınmış; yalnız ıslak zemin/izler ve zırh metali/pası hafif speküler; tüm dokular prosedürel,
  mipmap + anizotropik + ETC2/ASTC.

## Aşama 23.9 düzeltmeleri
- **Sahte huzme kartı ve sis paneli yok:** kenarı görünen, ışıkla yanlış etkileşen kart kalmadı; pus yalnız derinlik sisi.
- **Kararlı ışık:** ışık yönü 0,75° adımla değişir (gölge kenarı kaymaz), saat anahtarları arası smoothstep, ufukta 0,8 sa sönme.
- **Glow yalnız parlak kaynakta:** HDR eşiği 1,25 (güneş/ay diski, ateş, büyü, kıvılcım; VFX `hdr` çarpanı); yüzeyde süt beyazı yok.
- **Gece = kasvetli, zifiri değil:** soğuk mavi-gri ay, belirgin silüet, yol seçilir. Hedef luma gece 55–70, alacakaranlık 60–80, gündüz 90–120.
- **Golem:** kaya ailesi tonu, mat (pürüzlülük 0,97, speküler 0,15), kir, yosun, ince çatlak, köşe AO; parlak/yapay görünüm yok.
- **Savaş hissi (yalnız görsel):** hit-stop 65–85 ms, sönümlü kamera sarsıntısı (kapatılabilir), 3'lü saldırı zinciri, sendeleme/devrilme/çökme, düşman saldırı telegraph'ı (`data/art/feel.json`).
- **Legion çeşitliliği:** slotlar kafatası/miğfer/göğüs/omuzluk/kol bandı/tabard/pelerin/silah/kalkan/beden/kemik rengi/hasar; tür başına 8 görünüm, tür kimliği silah ve kıyafetle okunur.
- **Köylü:** gerçekçi oran, soluk kirli ortaçağ kıyafeti, 6 görünüm; sevimli/komik oran yok. **Ağaç:** kuru/ölü ağaç ana aile, az koyu iğne yapraklı.

## Arayüz dili (Aşama 24, TS'de onaylı)
- Koyu, minimal, **opak** paneller (`ui/ui_theme.gd`: zemin #101216, panel #181b21, vurgu #7fb2ff); pencere tam ekran, açıkken oyun durur ve HUD gizlenir.
- Küçük ama okunur yazı: gövde 13, etiket 11, başlık 16 px (1080 px referans, Arayüz boyutu %80–120); metin/zemin kontrastı ≥ 4,5 (test).
- İkonlar yalnız Phosphor duotone (MIT, tek hazır varlık istisnası); dokunma hedefi ≥ 48 dp; listeler resimsiz metin, uzuv adı nadirlik renginde.

## Yol ilkesi (Aşama 23.8)
Yol, köy/orman arasında doğal aşınmış bir izdir; zeminden ayrı bir "kaplama" değildir. Sıkışmış toprak/çamur, golemin ayağından
küçük seyrek çakıl, iki tekerlek izi, ortada otlu şerit, ayak izi çukurları; kenarı ot ve yosunla düzensiz kırılır. Zeminle aynı
renk ailesi ve parlaklık; çokgen taş ve kalın derz yok. Tekrar görünmez: iki açılı örnekleme + makro gürültü. Uzak/orta/yakın
mesafede göze batmaz (`terrain.gdshader`, arazi UV.x = yol merkezine uzaklık).

## corruption parametresi (0..1)
| | 1 = Bone Lord işgali | 0 = kurtarılmış |
|---|---|---|
| Işık | soğuk, düşük, gri-mor ortam | sıcak, daha yüksek güneş, açık ortam |
| Sis | yoğun, yakın, soğuk renk | açık, uzak, sıcak pus |
| Renk ayarı | düşük doygunluk ve pozlama | biraz daha doygun, parlak |

Her tema dosyası işgal değerlerini ve `freed` bloğunda kurtarılmış değerleri taşır; ara değerler doğrusal karışım.
Debug: `--corruption 0..1`. Oynanış bağı (köy kurtarılınca düşer) Aşama 28.

## Tek dünya dili (Aşama 23.8; eski S1/S2/S3 ve L1–L3 kaldırıldı)
Gotik harabe + kurumuş fundalık (eski S3) + L1 karakteri. Tek zemin seti `ground_{base,earth,path,veg}` + kaya (aynı gri-kahve
aile), tek ağaç ailesi (budaklı, ölü, fundalık; kütük/devrik gövde), tek ev/çit/köprü/kaya/harabe ailesi, golem V1 (taş yüz:
çıkıntılı kaş, derin göz oyukları, çene kayası; ağız/burun yok), düşman türü başına 1–2 görünüm, ortak kemik/metal/kumaş paleti.
Bölgeler arasında yalnız yumuşak fark (köyde biraz daha fazla taş). Denetim: `tools/map-audit` (bölge × doku katmanı × model).

## Varlık kuralı (Aşama 30.5+31; eski "hazır varlık yok" kuralının yerine, CLAUDE.md kural 4)
- Dokular: CC0 fotogrametri PBR (Poly Haven, ambientCG) serbest; `tools/assets/sources.json` + `fetch.sh` + `process.py`
  (ortak renk düzeltmesi, Godot normal yönü, ORM) → `godot/assets/materials/<ad>/`. Zemin dolgusu (Aşama 32): küçük ot/yabani bitki = CC0 fotoğraf kartı; çakıl, taş, kök, dal, yaprak = CC0 fotogrametri; çalı, ağaç, büyük bitki yalnız projeye özgü.
- Model geometrisi (karakter, NPC, iskelet, golem, yapı, props, ağaç) yalnız projeye özgü (`tools/art/`); ağaçta hazır taban kullanıcı onayıyla.
- Lisans yalnız CC0 / CC BY (`CREDITS.md`); NC/SA/ND, ücretli yasak. Depoda yalnız oyunda kullanılan küçültülmüş sürüm (1K, zemin 2K'ya kadar).
- Bütçe ve içe aktarma: VISUAL_STANDARD; mipmap + VRAM sıkıştırma (ETC2/ASTC), normal haritası `normal_map=1`.

## Bone Legion (adlar yer tutucu)
Bone Lord'un ordusu: komutanlar (her bölgede bir) ve iskelet askerleri. Asker türleri ve rütbeler Aşama 23.7'de üreteçle
(`tools/art/make_skeleton.gd` parametreleri: zırh, kemik yaşı, silah) çeşitlenir.
Aşama 23.7: tek iskelet + tek animasyon seti; görünüm = kemik yaşı/rengi, kumaş, miğfer, zırh, omuzluk, pelerin/cüppe/paçavra,
silah, kalkan/hançer/yay, sırt eşyası, eğik duruş, boy (`data/art/enemies.json`). Soldier paslı zırh + kalkan + kılıç, Rogue
kapüşon + iki hançer + eğik, Brute iri + ağır zırh + iki elli silah, Acolyte cüppe + asa; kampta seed'li karışık, görünüm başına
VAT MultiMesh. Gelecek türler (yalnız model sayfası): Risen, Bone Archer, Shieldbearer, Legion Captain, Bone Hound (dört ayaklı
ayrı iskelet). Efektler (VFX): GPU'da hareket eden havuzlu parçacıklar (`render/vfx.gd`, `data/art/vfx.json`); sıcak renk
yalnız ateş/kıvılcımda, toz ve kemik tozu soğuk gri.
