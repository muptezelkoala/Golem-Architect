# Model üretim mimarisi · Session 03B

Güncel uygulamada AGENTS.md ve ART_DIRECTION.md önceliklidir. A3 revizyonu ve A4 C üretim ailesi doğrudan haritada kullanılır. Aşağıdaki eski aday, onay, sunum ve ölçüm adımları tarihsel referanstır.

### Köy mimarisi · Görev 04

`bash tools/art/make-pbr village` altı konutun hasarlı ve onarılmış çiftlerini, pazar tezgâhlarını ve köy donatılarını üretir. Evlerin yerel +Z cephesi kapıya bakar. Blender ölçüleri metre cinsindendir. Dışa aktarımda yerleşim ölçeği geri alınır. Kırık çatı ve eksik duvarlar modelin merkezini kaydırmamalıdır.

`data/themes/world.json` içindeki villageHouses dizisi köy öğe indeksini, villageModels ise yerleşim model adını kullanır. Yerleşim sırası değişirse ev eşlemelerini de kontrol et. Mevcut onarım aşaması görünürlük gruplarını seçer. Ev ve tezgâh malzemeleri oyuncunun önünü kapattığında seyrelir. Pencere ışığı mevcut gün döngüsüne bağlıdır.

### Yapılar ve çevre · Görev 03

`bash tools/art/make-pbr environment` mevcut 19 dekorun geometrisini, köşe gölgelemesini ve malzeme yüzeylerini Blender ile topluca üretir. Ölçüler metre, yerel Y yukarı, başlangıç noktası mevcut yerleşim üzerindedir. Aydınlatma bağlantıları SceneLights içinde kalır. Dünya modeli listesi ve ortak malzemeler `godot/data/art/pbr.json` dosyasındadır.

A1 C3 LOD1, yarım boyutlu haritalarıyla rock_bank olarak büyük taş grubundadır. A2 kit1 ve kit2 parçalarını `render/bridge_kit.gd` gerçek açıklığa göre birleştirir. Düşük kalite kit2 kullanır. Yenilemede üretim kopyalarının import kimliklerini koru. Oyun kaynakları debug dizinlerine bağlı değildir.

### Haritadaki bitki ailesi · 17 Aralık 2026

Mevcut Blender çıktıları kullanılır. `debug/tree_a3/rev/` içindeki pine_r125, pine_rv1, pine_rv2 sırasıyla tree_a3_0..2, `debug/shrub_a4/` içindeki C ailesi shrub_v0..2 ise bush_c_0..2 olarak `assets/vegetation/` altında. Düşük LOD2, Orta ve Yüksek LOD1 kullanır. Güncellemede aynı GLB ve yarım boyutlu leaf/needle atlas dosyalarını değiştir, üretim import kimliklerini koru. Pilot dizinleri Android paketine girmez. ArtAssets kabuk için ortak bark kütüphanesini kullanır. plant_weather.gdshaderinc konuma göre kuruma, yanık ve seyrek canlılık tonlarını paylaşır. Yerleşimler ve çarpışmalar korunur.

### Önceki öneri

**ONAY BEKLEYEN ÖNERİ.** 5723fc1 üzerindeki bulgular ile önerilen yöntemler ayrıdır. [Ortak ölçütler](../VISUAL_STANDARD.md), [mevcut envanter](ASSET_AUDIT.md), [referanslar](REFS_DARK.md) ve [pilot deneyleri](../stages/visual-pilot-plan.md) kendi belgelerinde tutulur. Bu tasarım uygulama izni vermez.

## Yerel kanıt ve sınırlar

- Windows'ta `C:/Tools/blender-5.3.1-windows-x64/blender.exe` --version sonucu 5.3.1 (6dba84d904e6). PowerShell varsayılan PATH'inde bulunmadı, golem-env.sh Git Bash yoluna ekliyor. Fabrika ayarlarıyla arka planda yalnız yetenek sorgusu yapıldı. Python 3.13.13, NumPy 2.3.4, bpy, bmesh, mathutils mevcut. PIL ve SciPy bu yorumlayıcıda yok. İncelenen Blender betikleri bunları gerektirmiyor. Harici süreçler Bash, sha1sum ve Node kullanıyor. [make-pbr](../../tools/art/make-pbr) ve [pbrkit](../../tools/art/blender/pbrkit.py) birincil kanıt.
- Eski kit başlığında 5.0.1, CLAUDE Windows notunda 5.3 yazıyor. Dokuz GLB'nin asset.generator alanı Khronos glTF Blender I/O v5.0.21. Bu dışa aktarıcı sürümünden eski Blender yamasını kesinleştiremiyoruz.
- tools/art/blender, tools/assets ve tools/terrain Python kaynaklarındaki 16 farklı doğrudan bpy.ops çağrısının anahtarları yerel RNA ile eşleşti. GLB dinamik enum listesinde görünmedi, kurulu io_scene_gltf2/__init__.py içinde GLB seçeneği bulundu. Bağlam, modifier, shader soketi, renk yönetimi ve dosya üretimi çalıştırılarak sınanmadı.
- Cycles derlemede açık. Yerel object.bake listesinde NORMAL, AO, EMIT ve ROUGHNESS var. Kit CPU seçiyor. Windows CIM i5-10200H, 4 çekirdek, yaklaşık 15,8 GiB RAM, nvidia-smi GTX 1650 Ti 4096 MiB ve 581.57 sürücü bildirdi. Cycles CUDA listesinde kart ve CPU görüldü. GPU bake çalışması, süre ve tepe bellek bilinmiyor. Önce CPU'da tek parça, tek hedef harita, sıralı bake önerilir. 4096² RGBA float tampon tek başına 256 MiB tutar. Büyük kaynaklar aynı anda açılmamalı.
- **Üretim engeli.** [pbr-import.mjs](../../tools/art/pbr-import.mjs) kökü URL.pathname ile hesaplıyor. Node v24.24.0 üzerinde yalnız yol ifadesi denenince sürücü iki kez geldi, hedef bulunamadı. Aynı URL için fileURLToPath ile dizin bulundu. make-pbr son adımında bu betiği çağırıyor. Ayrı izinle platforma uygun dönüşüm, boşluk ve Türkçe karakter testi, yazmadan önce kök ve hedef doğrulaması önerilir. Betik çalıştırılmadı. Ayrıca mevcut import sınırı golem için 1024, diğer tekil PNG'ler için 512. Yeni 1K adayları için açık politika gerekir.
- Yöntem kaynağı [Blender 5.2 LTS Cycles bake](https://docs.blender.org/manual/en/latest/render/cycles/baking.html?highlight=bake). Erişilen latest sayfası 5.2 idi. 5.3 çevrim içi kılavuzu doğrulanamadı. Seçili kaynaktan aktif hedefe ışın aktarımı ve kafes kavramları için kullanıldı. 5.3.1 yeteneklerinin kanıtı yerel sorgudur.

## Bugünkü hat · kaynak incelemesi

İlk dört satır [tools/art](../../tools/art/), Python adımları [blender](../../tools/art/blender/) altında. Seed veya sabit parametre tekrar edilebilir girdiyi gösterir. Sürümler arasında aynı bayt çıktısı sınanmadı. N normal, AO ortam kapanmasıdır.

| Araç | Biçim, UV ve yüzey | N/AO ve varyasyon | Mobil avantaj, hedef için korunacak ve değişecek yön |
|---|---|---|---|
| artkit.gd | Kutu, tüp, elipsoid, üçgen, isteğe bağlı UV ve renk | Seed hash, yükseklikten N yardımcısı, genel yüksek kaynak aktarımı yok | Ucuz basit ağ ve deterministik yardımcılar kalsın, anatomik yüzey sınırlı |
| make_models.gd | Kit ile ev, ağaç, köprü ve rijit köylü, UV'siz renk | Sabit seçim ve köylü varyantları, N/AO bake yok | Parça arayüzleri değerli, ana biçimler ve kaplama değişmeli |
| make_props.gd | Tahta, kazık, kumaş şeridi ve kutular, vertex renk | Seed ve alfa işaretleri, N/ORM yok | Örnekleme ucuz, yerleşim korunsun, kumaş gerilimi ve bağlantılar yeniden kurulsun |
| make_skeleton.gd | Kemiklere rijit kit, UV renk bantları | Modüler görünüm reçeteleri, 256² atlas, N/AO aktarımı yok | Tek yüzey ve klipler değerli, eklem anatomisi ve bant bağımlılığı sınırlı |
| make-pbr ve pbr-import | Aile adımlarını ve import ayarını yönetir, geometri üretmez | Kit ve adım SHA1 önbelleği, normal bayrağı, mip | Küçük teslim, sürüm ve dış girdiler anahtara katılmalı, Windows yolu düzeltilmeli |
| pbrkit.py | Hexa, bevel, displacement, box/smart/trim UV, GLB | Seed, yükseklik N/AO, vertex AO ve seçili kaynaktan görüntü bake seçenekleri | Paylaşılan işlevler korunsun, kanal ve dönüşüm doğrulaması eklensin |
| golem.py | Ortak blok tanımından ayrı yüksek ve düşük ağ, benzersiz atlas | Yüksekte üç segment pah ve subdivision, düşükte tek pah. Blok NORMAL, parça AO, EMIT ton/kenar, mikro N | Gerçek yüksekten düşüğe aktarım örneği. Dört ağ ekonomik, anatomik ana kütle yeniden tasarlanmalı |
| rocks.py | Daralan blok, kesit, çatlak, displacement, decimate, smart UV | Seed ve vertex AO, rock seti. Ayrı yüksekten N aktarımı yok | Siluet üretimi uygun, düşük ağ kaybını özgün bake ile karşılaştır |
| ruins.py | Duvar profili, tuğla ve kama, kutu ve smart UV | Seed, vertex AO, stone_brick ve rock, özel N aktarımı yok | İki yüzey yeterli aday, kırık kenar ve dip birleşimi geliştirilsin |
| cart.py | Tahta, halka ve teker, yönlü trim | Seed eğrilik, vertex AO ve props_trim, özel N aktarımı yok | Tek yüzey korunsun, mil ve ahşap temasları iyileştirilsin |
| textures.py | 2B aile ve trim, damar ve çatlak alanı | Seed, yükseklik türevi N/AO, ORM | Tekrar ucuz, geometri bake'i yok. Yapısal maskeleri koru, tabanda izinli kütüphane kullan |
| ground.py | Tarihsel karo, Voronoi, yaprak ve kart atlası | Seed, yükseklik ve ek AO, kaynak ağ yok | Küçük kart fikri korunur, güncel biyom ve R1 yerine geçirilmez |

## Yöntem seçimi · ONAY BEKLEYEN ÖNERİ

Nitel tahmin. Kalite alanları sıra ile genel potansiyel, siluet, anatomi, doğal çeşitlilik. Kontrol alanları UV, bake, topoloji, hareket. Y yüksek, O orta, D düşük, – uygulanmaz. Süre göreli üretim emeğidir. A–E özgün geometri, üçüncü taraf girdilerde mevcut lisans ve kaynak kaydı zorunlu. Hiçbir yol kullanıcıdan elle üretim beklemez.

| Yol | Kalite | Kontrol | Tekrar ve otomasyon, geliştirici uygulanabilirliği | Süre, kaynak, Android |
|---|---|---|---|---|
| A Godot kit | D/D/D/O | D/D/O/O | Y/Y, mevcut örnek | Kısa, reçete ve SCN, az yüzey |
| B Blender parametrik | O/Y/O/Y | O/O/O/O | Y/Y, mevcut örnek | Orta, seed ve GLB, sadeleştirme gerekli |
| C İki ağ ve bake | Y/Y/O/Y | Y/Y/Y/O | Y/Y, golem örneği var, yeni aile sınanmadı | Uzun, iki ağ reçetesi ve haritalar, doku maliyeti |
| D Yerleşik araçlar ve Python | Y/Y/O/Y | Y/Y/Y/Y | O/O, modifier ve rig otomasyonu mümkün, ileri anatomi kanıtlanmadı | Uzun, işlem sırası ve kontrol ağı, deformasyon maliyeti |
| E Modüler özgün | Y/Y/O/O | Y/O/Y/O | Y/Y, mimari kitler uygulanabilir | Orta, modül ve trim, tekrar ucuz ama yüzey artabilir |
| F İzinli fotogrametri | Y/O/–/Y | O/O/O/– | Y/Y, mevcut process ve cover_cards | Orta, CC0 kaynak ve SHA256, alfa ve doku baskısı |

Tercih statikte B+E, önemli yüzeylerde C, organik kütle ve kontrollü eklemlerde D+C. F yalnız izinli malzeme ve küçük zemin ayrıntılarında. Betikle oluşturulan kontrol halkaları, taşıyıcı eğriler ve düzeltme kafesleri manuel sculpt yerine denenebilir. Otomatik anatomi başarısı belirsizdir. Başarısızlıkta kontrol ağını revize et, ek araç veya dış model varsayma.

## Üretim ve teslim sırası · ONAY BEKLEYEN ÖNERİ

| Adım | Girdi → çıktı | Araç ve otomasyon | Risk ve kontrol |
|---|---|---|---|
| 1 Kaynak | Kimlik, seed, metre → yüksek kaynak | Blender Python parametre kaydı | Tekrar kaybı, sürüm ve girdi özeti |
| 2 Kütle | Ölçü → ana hacimler | BMesh profilleri | Oran hatası, A siluet çifti |
| 3 Yüzey | Hacim → katmanlar | Sınırlı displacement | Şişme, dış sınır kıyası |
| 4 Kenar | Yük noktası → pah ve kırık | Açı ve maske seçimi | Eş aşınma, yandan ışık |
| 5 Orta detay | Eklem ve temas → çıkıntılar | Modül dağıtımı | Tekrar, üç komşu kontrolü |
| 6 Mobil | Ana profil → düşük ağ | Ayrı halka düzeni, statikte kontrollü decimate | Eklem çökmesi, uç poz ve sınır |
| 7 UV | Düşük ağ → adalar | Kesim, açma ve paketleme | Üst üste bake adası sıfır, C bölümündeki yoğunluk |
| 8 Üçgen | UV ağı → sabit indeks | Triangulate, normal ve tangent kaydı | Farklı köşegen, teslimle aynı indeks düzeni |
| 9 N | Eş yüksek/düşük → tangent normal | Cycles selected-to-active, parça başına kafes | Yanlış yüz isabeti, kaçan ışın, +Y ve dikiş kontrolü |
| 10 AO | Parça ve komşuluk → kapanma | Cycles AO, hareketli eklemi ayır | Hayalet gölge, açık ve kapalı poz kıyası |
| 11 Maske | Malzeme kimliği → kir ve aşınma | EMIT ve NumPy | Sızıntı, kimlik sınırı görünümü |
| 12 PBR | Maskeler → albedo ve ORM | process.py ilkeleri, kanal paketleme | Pas metal kalmasın, doğrusal ORM ve sRGB renk kontrolü |
| 13 Atlas | Adalar → trim veya özel set | Kenar taşırma ve mip taraması | En uzak kullanılan mipte komşu renk yok |
| 14 LOD | Sabit düşük ağ → iki sade ağ | Siluet ve UV sınırı kilidi | Geçişte kontur sıçraması, pivot sapması |
| 15 GLB | Ağlar → oyun dosyası | glTF dışa aktarıcı ve bildirim karşılaştırması | Eksen, negatif ölçek, ad ve kanal kaybı |
| 16 Import | GLB ve dokular → Godot kaynakları | İleride izinli import ve sayaçlar | Tangent, sıkıştırma, materyal ve LOD sayısı |
| 17 Yükleme | Kaynak → gerçek görünüm | İlgili yükleyici ve parça dökümü | Kardeş kaybı, AABB ve yüzey eşlemesi |
| 18 Mobil | Aynı rota → maliyet farkı | Pilot D ölçüm protokolü | Termal sapma, eş koşulu tekrarla |
| 19 Kabul | Kare ve hareket → kullanıcı kararı | Standarttaki kayıt şablonu | Eksik kanıtı açık bırak |

Yüksek kaynak, ara bake ve denemeler repo dışında. Teslimde yalnız kullanılan oyun çıktısı ve izinli üretim tanımı. Kafes mesafesi parça ölçeğine göre en kısa güvenli değere ayarlanır. Komşuyu yakalarsa ayrı bake yapılır. UV dikişi ve sert kenarda tangent işareti sabit üçgenleme sonrasında kontrol edilir. Aynalamayı kaynakta uygula, yüz sırası ve tangent yönünü yeniden kur. Yüksek kaynak silueti düşük ağda değişiyorsa normal haritasıyla telafi bekleme.

## Yükleyici kararı · ONAY BEKLEYEN ÖNERİ

**Kanıt.** [ArtAssets](../../godot/render/art_assets.gd) ilk mesh ve yerel src.transform ile tüm yüzeyleri kopyalar. ArtDirector.pbr_mat bilinmeyen aileyi stone_brick'e düşürebilir. WorldProps bu yola bağlı. SceneLights ilk mesh ve model_mat kullanır. Dönüşüm, rig ve LOD korunması ayrı sınanmalı. Temel sözleşme [glTF 2.0](https://registry.khronos.org/glTF/specs/2.0/glTF-2.0.html) node, primitive ve attribute yapısı ile [Godot 4.7 SurfaceTool](https://docs.godotengine.org/en/4.7/classes/class_surfacetool.html) yüzey işlemlerine dayanır.

| Yol | Parça, materyal ve dönüşüm | Kanal, pivot, hareket ve LOD | MultiMesh, çizim ve bellek | Geçiş kontrolü |
|---|---|---|---|---|
| A Tek yüzey | Tek gövde, tek aile, uygulanmış dönüşüm | Tek UV seti ve sabit pivot, statik LOD | Uygun, grup başına yaklaşık 1 çizim/geçiş, az ağ | Genel yol, tek yüzeyi say |
| B Tek mesh | Aile başına yüzey, aynı kök | Her yüzey tam kanallı, ortak pivot ve LOD | Uygun, yüzey kadar çizim, sınırda vertex artar | Mevcut harabelerle ad kıyası |
| C Üretimde birleştir | Statik kardeşleri köke dönüştür, aileleri grupla | UV adalarını koru, normal ve tangent yenile, bağımsız pivot kaybolur | A/B gibi, birleşik ağ paylaşılır | Tercih, parça listesi ve birleşik AABB kıyası |
| D Yüklemede birleştir | Özyinelemeli kök göreli matris, aile başına topla | UV kopyası, ters transpoz normal, yeniden tangent, LOD başına işlem | Sonuç örneklenir, geçici ikinci ağ ve CPU maliyeti | Yalnız değişken statik kit, iç içe dönüşüm testi |
| E Özel yol | Her ad ve yerel pivot korunur | Rig veya bağımsız dönüşüm, parça LOD ve kanal sözleşmesi | Parça veya görünüm başına grup, poz ve önbellek maliyeti | Mevcut özel yollar ayrı, uç poz testi |

Bütün yollar sim collider'ını aynen kullanır. Statik A–D hareketli eklemi birleştirmez. Aile tablosunda C sonrası A/B, köprüde özel kurucu ve D önerilir.

- Yeni teslim ad deseni `<aile>_<varyant>.glb`, mesh `<kimlik>_lod0`, ayrı LOD varsa lod1/lod2. Özel çocuk adları sözleşmede aynen tutulur. Mevcut dokuz dosyanın adları değişmez. Materyal adı pbr.json ailesiyle tam eşleşir. Yeni ad önce kayıt ve yükleyici kararı ister. Varsayılan bir, en çok iki yüzey/mesh, her birine tek aile.
- PBR için indeksli üçgen, POSITION, NORMAL, TANGENT ve işaret, TEXCOORD_0, COLOR_0 (nötr beyaz, alfa 1, yosun için kontrollü düşüş). İkinci UV yalnız tüketici tanımlıysa. Rig için JOINTS_0 ve normalize WEIGHTS_0. Godot yerel +Y yukarı, proje figüründe +Z ön. Kitin Blender dönüşümü (x,−z,y), export_yup bir kez. 1 m, pozitif birim ölçek, taban merkezli kök veya kayıtlı soket.
- Teslim listesinde beklenen parça yolları, matris, pivot, yüzey ve aile sırası, kanal, üçgen, yerel ve birleşik AABB, hareket zarfı, LOD ve lisans tutulur. İçe aktarımda ve canlı yükleyicide eksik/fazla ad, görünmeyen kardeş, boş yüzey veya yanlış materyalde kimlik, yol, beklenen ve bulunan bildirilir. Yeni teslim reddedilir. Sessiz taş ikamesi kabul edilmez.
- Önce dokuz GLB için mevcut çıktıyı sabitle. Yeni yol yalnız aday kimliğinde denensin. Dört kaya, üç harabe, cart ve özel golem için önce/sonra parça, görünüm, LOD, gölge ve bellek karşılaştırılsın. Eksik kardeş, bilinmeyen aile ve ters ölçek olumsuz örnekleri yakalanmadan yayma. Hata halinde eski seçim korunur.

### İlk kaya için teslim kararı · ONAY BEKLEYEN ÖNERİ

Mevcut rock ailesi kütüphaneye bağlı. Aynı adı koruyarak özel normal haritası çıkarmak bu haritayı oyuna bağlamaz. İlk kontrol sürümü tek ağ ve mevcut rock ailesiyle kesit, siluet ve vertex AO'yu sınasın. İkinci sürüm aynı düşük ağda benzersiz UV, kaynak kayadan tangent normal ve AO, izinli kaya yüzeyinin aynı UV'ye aktarılmış albedo ve pürüzü ile sınansın. İkinci sürüm için ayrı aday aile kaydı, PBR seçim listesi ve import boyutu onayı gerekir. Diğer kayaların ortak materyalini değiştirme. Aynı siluetle bake farkı görünmüyorsa özel setin bellek maliyetini üstlenme. İki sürümde de son AABB'yi wide ölçeklemesinden sonra denetle.

## Köprü · teknik bulgu ve öneri

[WorldView](../../godot/render/world_view.gd#L749) doğrudan deck, rail, post çocuklarından yüzey 0 alıyor, bütün köprüleri tek ağ ve ortak override ile kaplıyor. [Terrain](../../godot/sim/terrain.gd#L446) yarı uzunluğu nehir yarı eni × 1,25 + 1,8, yarı eni yol yarı eni + 0,15, deck_y değerini su seviyesi + 0,34 olarak belirliyor. [Korkuluk kutuları](../../godot/sim/colliders.gd#L40) yanlarda yarı en + 0,12, yarı uzunlukta +0,1 − 1,3 kullanıyor. Sim yönü, merkez, yükseklik, yaklaşma eğimi, su geçişi ve kutular aynen kalır.

L tam boy, W tam en, S=max(1,round(L)), P=max(2,round(L/2,5)+1). Mevcut üçgen formülü S×(48+2×32)+2P×20. L=10 m örneğinde 1320 üçgen. Bu varsayımsal ölçüdür. Kaynak kit toplamı 100.

**ONAY BEKLEYEN ÖNERİ.** Tek atlas ve mevcut ölçekleme ucuz ama lif ve perçinleri uzatır. Her boy için hazır ağ bellek ve bakım yükünü artırır. Tercih yerel koordinatta sabit kesitli modül, son sırada kesilmiş tahta, ayrı dikme ve aileye göre birleştirmedir. Güverte ekseninde L/S ve en yönünde W uygulandıktan sonra UV'yi tahta başlangıcından lif boyunca ve enine metre izdüşümü / ilgili fiziksel karo boyu ile hesapla. Komşu modülde birikimli uzunluğu taşı. Trim sınırını aşan yüzü böl, metal bağlantıyı ölçekleme. Taş dayanak kıyı ailesinde ayrı kalsın.

Pilot öncesi asgari değişiklik önerisi çocuk ve yüzey doğrulaması, eksen ve UV düzeltmesi, tüm yüzeylerin aileye göre toplanması, ortak override yerine aile materyali ve köprü başına sınır kutusu. Uzakta korkuluk dış hattını koru, metal detayı dokuya geçir. En kısa ve uzun, dar ve geniş örneklerde her iki yönde geçiş, giriş dönüşü, gömülme, gölge ve UV ızgarası denetlensin. K3 temas kalitesi değerlendirilir.

## Figür kararları · ONAY BEKLEYEN ÖNERİ

**Golem.** [GolemView](../../godot/render/golem_view.gd) bugünkü rijit salınım için kontrol örneği. Envanterdeki pivotlar yalnız güncel ölçümdür. Yeni oranlar önce ayak destek yüzeyi, ağırlık merkezi, kalça, daralan bel, geniş göğüs ve baş yuvasıyla kurulmalı. Omuz ve kalça çok eksenli, dirsek ve diz bükülme eksenli, bilek ve ayak kontrollü dönüşlü denenir. Yeni erişim sim menzilini veya hitbox'ı değiştirmez.

chest taşıyıcı, head boyun, arm_l/r omuz, leg_l/r kalça bağlantısı kullanır. Her bağlantıda dinlenme matrisi, sağ/sol yön, temas halkası, izinli dönüş ve yasak hacim kaydedilir. Tek rijit uzuv ucuz ama diz/dirsek kısıtlı. İlk aday eklemli rijit alt parçalar, çizim sayısı taşarsa aynı parçaları tek kemik ağırlıklarıyla ortak rig'de karşılaştır. Omuz ve göğüs, el ve kalça, iki diz, taban ve zemin çakışmasını uç pozlarda ve geçişte denetle. Gevşek eklemin arkasından ışık sızmamalı.

[InventoryOps](../../godot/sim/inventory_ops.gd) yükünü salt oku. Aynı çözümleyici oyunda ve önizlemede slot, kimlik, visual.shape, seed ve mevcut nadirlik üzerinden uyumlu taban ve kontrollü yüzey varyantı seçsin. Boşta temel parça. 24 ayrı model benzersiz biçimde esnek ama kombinasyon bakımı pahalı. Altı arayüz ve paylaşılabilen kontrollü seçenekler tercih edilir. Dört tanım + boş ile 5⁶=15625 olası veri kombinasyonunda bağlantı kontrolü, hareket için çiftler ve uç hacimler önerilir. Yeni istatistik veya içerik yok.

**İskelet ve NPC.** [SkeletonKit](../../godot/render/skeleton_kit.gd) ve [VAT shader](../../godot/render/shaders/enemy_vat.gdshader) güncel 256² UV atlasını, ağırlıkları, görünüm başına MultiMesh ve 30 Hz matris örneklemesini destekliyor. Birleştirme ilk yüzeyle sınırlı. VAT ağında tangent taşınmıyor, shader normal döndürüyor. Normal haritası için tangent ve işareti bütün zincirde taşıma ve pozla döndürme veya önce atlaslı sade kontrol gerekli. Göz ve metal UV bantları korunmalı veya açıkça eşlenmeli.

| Deneme | Kazanç | Risk ve karar |
|---|---|---|
| Mevcut sistem | Karşılaştırma tabanı | Rijit anatomi sınırlı |
| Yeni ağ ve mevcut VAT | Klip ve toplu çizim korunabilir | İlk tercih minion tek görünüm. Bind sırası, dinlenme pozu, ağırlık ve atlas doğrulanmalı |
| Blender rig ve klip | Eklem kontrolü | Yeniden hedefleme, eksen ve zamanlama maliyeti. İlk tercih başarısızsa |
| Godot iskelet animasyonu | Yakın poz ve geçiş esnekliği | Figür CPU ve draw yükünü VAT ile karşılaştır |
| Uzak GPU varyantı | Az vertex, ortak poz verisi | Görünüm grubu artışı ve LOD faz atlaması ölçülmeli |

Aktif minion, rogue, warrior, mage sekizer görünüm. risen, archer, shieldbearer, captain ve dört ayaklı hound gelecek kayıtlarıdır. NPC için önce mevcut dört mesh ve altı rijit dönüşüm, giysi deformasyonu yetersizse ortak rig denemesi. Sabit 30 Hz sim, hit-stop, windup ve hasar anı korunur. 30 ve 60 FPS çizimde aynı olay dizisiyle bekleme, yürüme, koşma, atılma, vuruş, tepki, ölüm ve geçişler mevcut kliplerle kontrol edilir. Ayak kayması ve temas için ortak G ölçütleri deneysel. Hareket eksikse kabul açık kalır.

## Aile reçeteleri · ONAY BEKLEYEN ÖNERİ

M1 make_models, M2 make_props, M3 make_skeleton, P ilgili Blender pilotu. A–E son sütunda yükleyici yoludur. Geometri sütunu mevcut açığı ve tutulacak silueti, yüzey sütunu normal ayrıntısını, renk/pürüz aşınmasını ve UV yöntemini belirtir. Varyasyonlar sabit seed ile. Çarpışma kodları S sim figürü, D mevcut yerleşim, PZ koşullu props, K köprü, Ø görsel. Her kod mevcut kuralları korur. Statik aileler için hareket gerekmez.

| Kimlik ve mevcut | Hedef, geometrik müdahale | N, renk/pürüz ve UV | Varyasyon, yükleme, temas ve kabul |
|---|---|---|---|
| 01 Gövde P | kamp/d1 kutulu bel → anatomik plakalar | Yontu, taş kenarı açılması, özel atlas | Derz, E S, dönüşte omuz serbest |
| 02 Baş P | d1 belirsiz profil → oyuk ve alın | Çentik, kirli taş, gövde atlası | Kırık yönü, E S, A'da bakış seçilir |
| 03 İki kol P | kamp tek blok → dirsek, bilek ve el | Çatlak, sürtünmüş taş, ortak atlas | Yan uyumu, E S, saldırıda gövdeye girmez |
| 04 İki bacak P | d4 düz basış → diz, topuk, taban | Küçük kırık, çamurlu taş, ortak atlas | Dip izi, E S, adımda destek korunur |
| 05 İskelet M3 | kamp/d1 ince gövde → kafatası ve kaburga araları | Kemik gözenekleri, matlaşma, görünüm atlası | Mevcut minion görünümü, E S, VAT pozu okunur |
| 06 Diğer etkin M3 | kamp tekdüze kontur → mevcut zırh ve giysi profili | Perçin, metal pası ve kumaş kiri, atlas | rogue/warrior/mage, E S, tip ve hazırlık ayrılır |
| 07 NPC M1 | d6 rijit giysi → insan kontrol halkaları ve kıvrım hacmi | Dikiş, solmuş kumaş ve deri, atlas | Mevcut görünümler, E S, yürüyüşte etek ve el ayrılır |
| 08 Gövde M1 | d4 koni → eğri boyunca halka ve kök çıkışı | Kabuk yarığı, nemli dip, boyuna UV | Eğrilik, B D, toprakta boşluk yok |
| 09 Dal ve taç M1 | K3 kapalı taç → dal çatalları ve seyrek yaprak grupları | Damar, kuru uç, yaprak atlası | Dal açısı, B D, rüzgârda gövde sabit ve boşluk görünür |
| 10 Çalı M2 | d4 çubuk → özgün yay biçimli sürgünler | Yaprak damarı, dip kararması, atlas | Grup boyu, B D, hareketli uçta kart çizgisi yok |
| 11 İri kaya P | K3/d1 kopuk kütle → kırık düzlem, gömülü taban | Çatlak, oyukta yosun ve nem, özel UV | Tabaka eğimi, A D/Ø, yandan gerçek kırık okunur |
| 12 Küçük taş ve döküntü G7/R1 | d3 tekdüze zemin → izinli sade taş ve kart | İnce detay albedoda, sabit pürüz, atlas | Boy ve yön, E Ø, solmada sıçrama yok |
| 13 Ev M1 | d6 kutu → taşıyıcı modül ve saçak | Sıva kırığı, kirli kaide, taş ve tahta trim | Tahta tonu, C+B D, çatı taşınıyor görünür |
| 14 Yıkık ev M1 | d2 düz kesit → açık kiriş ve kabuk | Yanık lif, mat kurum, ev trimi | Hasar kenarı, C+B D, aynı temelde iki durum oturur |
| 15 Harabe P/M1 | d5 düzenli sıra → kama, kırık üst ve moloz | Harç, nemli taş, döşeme UV | Kırık dizisi, B PZ/D, kemer ve dip birleşir |
| 16 Köprü M1 | K3 düz tahta → kesit, korkuluk ve dikme | Lif, ıslak ahşap ve paslı metal, yönlü trim | Ton ve uç, D K, en değişse de lif sabit |
| 17 Çit, kapı, kuyu M1 | d6 düz profil → kazık, lento, taş halka | Çentik, aşınmış ahşap ve taş, trim | Taş sırası, C+B D, geçit açık. gate yalnız bağlantı doğrulanırsa |
| 18 Çadır M2 | kamp düz panel → sabit uçlu gergi eğrileri, sarkma ve kat | İnce kat, tozlu kumaş, dikiş yönlü atlas | Gerilim, A PZ, bez ağırlığı ışıkta okunur |
| 19 Fıçı, sandık, araba M2/P | d1 blok → kasnak, kapak, teker ve mil | Damar, paslı bant ve sürtünme, props_trim | Kenar izi, C+A PZ/D, birleşimler ayrılır |
| 20 Meşale, mangal, lamba M2 | d5 düz çubuk → yuva ve taşıyıcı | Dövme izi, isli demir, trim | Kurum, B PZ/D, efekt ayrı, alev doğru merkezde |
| 21 Diğer M1/M2 | kamp/d2 tekrar → kazık, kafes, sancak, ateş halkası ve kule profili | Lif ve taş kırığı, kirli kumaş, ortak atlas | Aşınma, A veya salınım/ateşte E, PZ/D/Ø, amblem ve odak korunur |

## Aile başına deneysel maliyet · ONAY BEKLEYEN ÖNERİ

Mevcut sütunu kaynak ölçümü, yıldız örneklenmiş hesap. Yeni sayılar **ölçülmedi**. LOD0 alt/hedef/üst alternatifleri kalite deneyi içindir. Alt düzey ana konturu, hedef reçetedeki eklemleri, üst düzey yalnız yakın planda kanıtlanabilir farkı sınar. LOD1 orta çıkıntıları, LOD2 yalnız ana konturu taşır. Uzakta 0 menzil kesimidir. Şekli zaten yeterli ağ artırılmaz.

S/M yüzey ve materyal, tek öğe için. T teorik ortak set başına çözünürlük ve MiB. X 1024²/4, Y 512²/1, Z 256²/0,25 üç harita, varsayım 8 bit/piksel ve mip. R1 2048² tek harita yaklaşık 5,33, G7 1024² yaklaşık 1,33. Aynı set bir kez sayılır. Golem X paylaşır. İki ayrı set varsa iki maliyet toplanır. Örnek sütunu planlama yüküdür. Gölge 1 her etkin geçişte bir ek ağ, 0 kapalı, a kesmeli pahalı gölge. Hareket r rijit, v VAT, w rüzgâr, f efekt, – sabit. Risk Y/O/D.

| Aile | Mevcut | LOD0 alt/hedef/üst | LOD1/2 | S/M | T | Örnek | Gölge/hareket | Risk ve bütçe nedeni |
|---|---|---|---|---|---|---|---|---|
| 01 | 654 | 1400/2000/2600 | 1000/500 | 1/1 | X | 1 | 1/r | O omuz derzleri |
| 02 | 257 | 500/800/1000 | 400/200 | 1/1 | X | 1 | 1/r | D bakış profili |
| 03 tek | 458 | 800/1200/1600 | 600/300 | 1/1 | X | 2 | 1/r | O el ve dirsek |
| 04 tek | 232 | 700/1000/1400 | 500/250 | 1/1 | X | 2 | 1/r | O basış kenarı |
| Tam golem | 2291* | 4900/7200/9600 | 3600/1800 | 6/1 | X | 1 | 1/r | Y altı parça toplamı, A'da yakın kalır |
| 05 | 1988–2532 | 2000/3200/4200 | 1500/600 | 1/1 | Y | 1–16 | 1/v | Y kaburga boşlukları |
| 06 | 2108–2524 | 2200/3600/4600 | 1600/650 | 1/1 | Y | 1–16 | 1/v | Y silah ve örtüşme |
| 07 | 484–634 | 1800/3000/4000 | 1400/600 | 1/1 | Y | 1–8 | 1/r | O giysi hacmi, parça başına yüzey |
| 08 | çam 184 toplam | 600/1100/1600 | 500/180 | 1/1 | Y | 4–20 | 1/– | O kök ve çatallar |
| 09 | 08 içinde | 800/1600/2400 | 700/200 | 1/1 | Y | 4–20 | a/w | Y boşluk ve alfa |
| 10 | 84/462 | 240/600/900 | 240/60 | 1/1 | Y | 4–24 | 0/w | Y ara katman yoğunluğu |
| 11 | 300–1500 | 600/1400/2200 | 600/200 | 1/1 | X | 2–12 | 1/– | O kırık kontur |
| 12 taş | 89–110 | 40/90/110 | 36/0 | 1/1 | G7 | 20–200 | 0/– | O çok tekrar |
| 12 kart | 2/quad | 2/4/6 | 2/0 | 1/1 | R1 | 100–1500 | 0/w | Y piksel alanı |
| 13 | 314 | 2500/5000/7500 | 2200/700 | 2/2 | Y | 1–6 | 1/– | Y çatı ve cephe |
| 14 | 816 | 3000/6000/8500 | 2600/850 | 2/2 | Y | 1–6 | 1/– | Y açık iç kesit |
| 15 | 2716/2376/4136 | 2200/4000/6000 | 1800/600 | 2/2 | Y | 2–8 | 1/– | O kemer taşları |
| 16 modül | 112* | 160/260/400 | 120/40 | 2/2 | Y | S | 1/– | O döşeme ve iki korkuluk |
| 16 dikme | 20 | 24/40/60 | 20/8 | 1/1 | Y | 2P | 1/– | D kapak ve kesit |
| 16 tam 10 m | 1320* | 1840/3000/4600 | 1400/480 | 2/2 | Y | 1 | 1/– | O S=10, P=5, birleşik |
| 17 | 72/180/484 | 200/800/1600 | 350/100 | 2/2 | Y | 2–12 | 1/– | O basit çit alt, kuyu üst |
| 18 | 106 | 900/1800/2800 | 800/260 | 1/1 | Y | 1–3 | 1/– | O bez gergisi |
| 19 | 360/204/3080 | 350/1200/3500 | 550/180 | 1/1 | Y | 2–10 | 1/– | O kasa alt, tekerli üst |
| 20 | 120/672/118 | 150/500/900 | 200/60 | 2/2 | Y | 2–8 | 0/f | Y ateş dolumu |
| 21 | 156–840 | 150/600/1600 | 250/80 | 1/1 | Y | 2–12 | 1/w | O sancak alt, kule üst |

NPC kaynakları 484–634, iki ek uzuvla 622–772. Her bütçe figür başınadır. İskelet hedefi toplamda 16+16 yakın düşmanı varsaymaz. 32 yakın düşman × 3600 = 115200, tek başına Düşük önerisini aşar. Aynı 32 için 4 yakın, 8 orta, 20 uzak örneği 40200 eder. Ekran boyutu izin vermiyorsa sahte uzak LOD zorlanmaz. Gölgeler ve çizimler ayrıca ölçülür. Geometri azaltmak için sim varlık sayısı değiştirilmez.
