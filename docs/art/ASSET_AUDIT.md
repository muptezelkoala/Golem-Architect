# Varlık denetimi (Aşama 29) — 30–33. aşamaların iş listesi

## Session 03B · üretime geçiş notu

**Bulgu.** Aşağıdaki pivotlar yalnız mevcut modelin ölçümüdür. Köprü kaynak kiti tekrarlarından sonra ortak materyal kullanıyor. VAT dönüşümünde tangent aktarımı eksik. Yeni adaylarda bu üç varsayım ayrıca incelenmeli.

**ONAY BEKLEYEN ÖNERİ.** Session 03'teki pivot koruma önerisi yalnız eski kontrol modeline uygulansın. Yeni bağlantılar anatomi ve hareket zarfından türetilsin. [Üretim sözleşmeleri ve 21 aile](MODEL_PRODUCTION_PIPELINE.md) yeni teslim taslağıdır. Aşağıdaki teknik envanterin kabul durumu değişmedi.

## Güncel denetim · Session 03 · 17 Aralık 2026

**Teknik bulgu · 5723fc1.** [Dokuz referans](REFS_DARK.md) kalite hedefi. [Üretim standardı](../VISUAL_STANDARD.md) A–J ve aşağıdaki yenileme yöntemleri **ONAY BEKLEYEN ÖNERİ**. 32.3b-2 teknik çalışma tamamlandı, görsel kabul kullanıcıda. Bu incelemede hiçbir aile için tam standart uygunluğu veya görsel kabul verilmedi. Doğrulanan alt koşullar ayrıca gösterildi.

### Oyun kareleriyle karşılaştırma

Doğrudan incelenen kaynaklar [28 pilotları](stage-28/), [N-4](stage-32/candidates-2/), [örtü revizyonu](stage-32/cover-revision/n4/) ve [üretim sonrası](stage-32/cover-production/after/). Kısa adlar son dizindeki JPG'lerdir. 28'deki köprü ve kampla karşılaştırıldığında yeni zeminde öbekler ve malzeme farkları daha belirgin. Köprü döşemesi ve çadırların büyük düz yüzleri hâlâ göze çarpıyor. Farklı sürüm ve kadrajlar kontrollü bir maliyet deneyi oluşturmaz.

N-4 a/b/c/n ve La/Lb karelerinde orta yol izi Düşük'te çevresine karışıyor. bB/nB yalnız tarihsel kamera örnekleri. Revizyonda aynı b açısından R0'daki açık benekler R1'de daha az baskın, R2 ayrımı küçük. R1 gece karesinde yol kıyısı güç seçiliyor. N-4 harita dışı deneme alanı. K3.png ile K-3 denemesi ayrı kaynaklar.

Her satırda kareden görüleni, olası nedeni ve kaynakta kesin olan mekanizmayı ayrı okuyun. Son sütun tek başına nedensellik kanıtı vermez. Eş numaralı [kabul ölçütleri](../VISUAL_STANDARD.md) J bölümünde.

| Alan | Hedef | Gözlem | Olası neden | Doğrulanan teknik dayanak |
|---|---|---|---|---|
| 01 Arazi | K3 kot ve oyuntu | bridge_day girişinde kıyı ve yol düz şeritler | Küçük kot farkları örneklemede kaybolabilir | world.json pilot sınırı, WorldView 1 m ağ ve pişmiş yükseklik |
| 02 Zemin | K3, d3 gömülü çakıl | bridge_dusk ve N-4 Lb'de iz zayıf, camp_day'de benek baskın | Ton yakınsaması ve karo ölçeği | terrain shader katman kazancı, L0 renk + ayrıntı, Z seçimi henüz dünya biyomu değil |
| 03 Ağaç | d4, K3 açık dallanma | forest_day ve close'da üst üste koyu koniler | Tekrarlayan taç ve gölgede kaybolan hacim | tree_pine tek ağ, renkli köşeler, tema birden fazla türü buna bağlar |
| 04 Çalı ve büyük bitki | d4 ara yükseklik | forest_day_close'da soluk çubuklar ve ot üstünde boşluk | Tür ve boy aralığı dar | bush iki kuru model arasında seçilir |
| 05 Küçük örtü | K3 nem ve kullanım gradyanı | wild_day ve N-4 b'de tutamlar var, öbek sınırları yer yer belirgin | Maske, mip veya solma katkısı | CoverWorld alanları, CoverScatter tutamı ve alfa kesmesi |
| 06 Kaya | d1, K3 katmanlı kırık | water_day'de yuvarlak tek taş, ruin_day'de kopuk parçalar | Temas ölçeği ve aile geçişi | Dekor, uçurum ve erozyon üç ayrı üretim yolu |
| 07 Su | d7 sığlık ve akış | water_day, bridge_day/dusk'ta geniş gri bant, az kıyı ayrımı | Kıyı geometrisi ile köpük dağılımı uyuşmayabilir | WorldView su yüzeyi, water shader sığ/derin ton, gürültü, köpük ve gök rengi |
| 08 Köy ve köprü | d6 ve K3 taşıyıcı detay | village_day/dusk'ta yangın cepheleri örtüyor, köprüde eş aralıklı açık tahtalar | Düz malzeme ve ışık baskınlığı | Eski ev kiti, köprü üç tekrarlı parça |
| 09 Harabe | d1, d5 kırık kemer ve moloz | ruin_day/dusk'ta tuğla seçiliyor, ince dik parçaların tabanı çıplak | Farklı üretim dönemleri ve zayıf dip geçişi | İki yüzeyli GLB ile eski sütun aynı yerleşimde |
| 10 Kamp | kamp kaplama, bağ ve boşluk | camp_day/dusk'ta benzer çadırlar, iki kırmızı sancak ve açık kutular | Şablon tekrarı ve düz renk | props.camp tekrarları, kumaş ve kutuda UV yok |
| 11 Golem | kamp, d1 kütle ve eklem | camp_day_close ve forest_day_close'da taş okunuyor, omuz ve ayaklar kutulu | Ortak rijit parçalar ve sabit pivotlar | GolemView dört ağdan altı parça kuruyor |
| 12 Düşman | kamp, d1 okunur kemik ve metal | camp_day_close'da açık ince kemikler, uzakta zeminle yarışıyor | Atlas ayrıntısı ve parlaklık aralığı | 256² atlas, UV bandıyla yüzey tepkisi |
| 13 NPC | d6 doğal insan oranı | bridge_day/dusk'ta Orin'in giysisi tek renk uzun kütle | Poz ve malzeme ayrımı sınırlı | VillagerView rijit parça, VillageView model_mat |
| 14 Animasyon | kamp, d4 ağırlık aktarımı | camp_day_close'da kollar gövdeden ayrılıyor. Tek kareden kayma ölçülemez | Sabit salınım adımla uyumsuz olabilir | GolemView fazı, VillagerView.pose ve düşman klipleri ayrı |
| 15 Işık | kamp, d5 sıcak odak | village_dusk yangın çekirdeği çok açık, bridge_dusk ağaçları koyu | Pozlama, emisyon ve temas dengesi | AgX, LUT, yönlü gölge ve havuz ışıkları |
| 16 Atmosfer | d2, d4 derinlik | forest_dusk arka sıra koyu tek bant, ruin_dusk tabanda sisli | Sis yoğunluğu ve siluet örtüşmesi | Derinlik sisi ile yer sisi örtüsü ayrı |
| 17 Savaş VFX | kamp figürler arasında net odak | camp_dusk'ta açık iz, duman, can çubukları ve ateş yakın. Süre belirsiz | Saydam katmanlar aynı alanda birikebilir | CombatFx uyarı geometrisi ve Vfx parçacık havuzları ayrı |

### Dosyadan ölçülen geometri ve malzeme

Yollar `godot/` altında. M = `assets/gen/models/<kimlik>.scn`, P = `assets/gen/pbr/<kimlik>.glb`. 89 M dosyasının RSCC blokları bellekte açıldı. ArrayMesh kayıtları, yüzey formatı, üçgen primitive türü ve üçe tam bölünen index_count alanları karşılaştırıldı. M'de her ağ tek yüzey, ek lods alanı görülmedi. 9 P için GLB JSON, TRIANGLES ve indices accessor count/3 kullanıldı. Tablodaki ağ/yüzey sayısı dosya başınadır. Üçgen toplamları her kaynak ağını bir kez içerir. İçe aktarım, tekrar, görünürlük, gölge ve çizim maliyeti ayrıca ölçülmeli. Eski tablo ve üretim stats JSON'ları ölçüm kaynağı yapılmadı.

- M üreticileri `tools/art/artkit.gd` üstünde **M1** `tools/art/make_models.gd`, **M2** `tools/art/make_props.gd`, **M3** `tools/art/make_skeleton.gd`. M3 dışındaki M kayıtları renk kanallı, UV'siz (alt format 0x100f). Malzeme varsayılanı vertex rengi, normal dokusu ve ORM yok. Üç taş istisnası aşağıda. Statik, 1 ağ/1 yüzey, özel animasyon ve parça istisnaları belirtilmiştir.
- **P** hattı `tools/art/make-pbr` ve `tools/art/blender/` altında pbrkit.py, textures.py, aile betikleri. ground.py eski zemin üretimidir. Dokuzunda da pozisyon, normal, UV0 ve renk doğrulandı. ruin_wall_b kaynak primitive'lerinde tangent yok, importta kontrol edilmeli. `meshes/generate_lods` ayarı çalışma anında LOD kullanıldığını kanıtlamaz. `data/art/pbr.json` ve ArtDirector.pbr_mat üzerinden albedo, normal ve ORM bağlı. rock kütüphaneden, diğer kullanılan aileler `assets/gen/pbr/tex/` PNG setlerinden. Sekiz tanımlı aileden wood, metal, cloth, bone bu dokuz GLB'de yüzey adı olarak kullanılmıyor.
- **Aktif** üretim çağrısı ve veri bağlantısı var demektir. **Koşullu** tema, durum, konum veya yerleştirme testine bağlıdır. Tek tek örneklerin ekranda çizildiği iddia edilmez. D = `data/themes/world.json` decor/nodeModels → DecorMeshes → ArtAssets → WorldView. PZ = `data/props.json` → PropsPlace → WorldProps (model, durum ve 40 m hücre başına MultiMesh). D çarpışması özgün yerleşim kimliği ve `data/colliders.json` üzerinden WorldGen'de hesaplanır. PZ için şekil tanımı, başarılı yerleşim, collide ve always koşulları gerekir. Ağ değişimi sim şekillerini güncellemez.

| Alan ve üretici | Kimlik ve üçgen | Bağlantı, durum ve çarpışma |
|---|---|---|
| 03 M1 | tree_pine 184, tree_dead 216, tree_dead_b 376, tree_dead_c 300, tree_log 106, tree_stump 88 | Eski D ağaç/kütük, occluder. tree_log ayrıca toplama görünümü, düğüm collider'ı ayrı değerlendirilir |
| 04–05 M2 | heath_dry 462, grass_dry 84 | Eski D bush, pine_small, grass, flower seçenekleri. R1 atlasından bağımsız |
| 06 P rocks.py | cliff_rock 1438, cliff_rock_b 1500, rock_boulder 510, rock_slab 300 | Yenilenmiş pilot, her biri 1/1 rock. WorldProps.cliff_rocks görsel, ayrıca D büyük/yassı taş ve node. İlk kaya eski 1440 kaydından farklı |
| 06, 09 M1 | rock_shard 96, ruin_block 96, ruin_column 180 | Yalnız materyal güncel. D küçük/büyük taş, sütun ayrıca PZ. LIB_STONE triplanar rock 2 m veya stone_brick 1,7 m, albedo + normal + ORM |
| 08 M1 | house 314, house_ruin 816, fence 72, well 484 | Eski D köy, durum ve model tanımlarına bağlı çarpışma. Evler occluder |
| 08 M1 | bridge 100 (48 + 32 + 20) | Aktif 3/3 deck, rail, post. WorldView._build_bridges tekrarları ve sim korkuluk kutuları ayrı |
| 08 M2 | tower_corrupt 840 | Eski PZ landmarks, uzak dekor, collider yok |
| 09 P ruins.py | ruin_wall 2716, ruin_wall_b 2376, ruin_gate 4136 | Geometri pilotu PZ, wall_b ayrıca D. Her biri 1/2 stone_brick + rock, PZ şekilleri var |
| 10 M2 | tent 106, palisade 364, crate 204, barrel 360, cage 452, brazier 672, torch_post 120 | Eski PZ kamp/köy/yol/köprü, her birine şekil tanımlı, campColliders açık. Ateş efekti ayrı |
| 10 P cart.py | cart 3080 | PZ kamp ve D stall adayı, PZ kutusu. 1/1 props_trim pilotu |
| 10 M1 | campfire 628 | Eski SceneLights kamp ateşi, çarpışmasız, alev ve ışık ayrı |
| 08, 10 M2 | banner_legion 304, banner_town 156, lamp_post 118 | Legion PZ, diğerleri D banner/pole koşullu. Sancak shader salınımı. PZ şekli yalnız Legion ve lamp_post için tanımlı |
| Bağlantısı bulunmayan M1 | tree_gnarled 468, tree_heath 120, ruin_arch 180, gate 180, post 44 | Taranan üretim eşleme ve doğrudan çağrılarında kullanılmıyor. Köprü post çocuğu ayrı. Silme kararı yok |
| Yerini P'ye bırakan M1/M2 | rock_boulder 108, rock_slab 108, cliff_rock 372, cliff_rock_b 480, cart 488, ruin_gate 540, ruin_wall 1056, ruin_wall_b 984 | Eski SCN, P mevcutken normal ArtAssets.path seçimi dışında. GLB bulunamazsa geri dönüş olasılığı korunur |

### 11–14 · Karakterler ve hareket

**Golem, aktif PBR pilotu.** `tools/art/blender/golem.py` → P golem, kendi bake'i. body 654, head 257, arm 458, leg 232. 4 ağ/4 yüzey, toplam 1601. `render/golem_view.gd` iki kol ve iki bacak kurduğu için tam figür kaynak hesabı 2291 üçgen, 6 parça, ortak golem materyali. Çarpışma sim varlığında. Hareket iki sim adımı arasında enterpolasyon, fazlı yürüyüş, üç saldırı pozu, 0,32 s takip ve hasar flaşı. Parça başına yeni collider yok.

`data/limbs.json` içinde her satırın kimliği slot + alt çizgi + sütun nadirliği. Hücrede visual.shape ve seed. 24 tanımın tamamı aşağıda.

| Slot ve bağlantı | common | rare | epic | legendary |
|---|---|---|---|---|
| head → body altı baş | block 11 | horned 12 | crest 13 | crown 14 |
| chest → body | barrel 21 | broad 22 | broad 23 | fortress 24 |
| arm_l → arm | club 31 | shield 32 | claw 33 | shield 34 |
| arm_r → arm | club 41 | hammer 42 | claw 43 | hammer 44 |
| leg_l → leg | pillar 51 | strider 52 | strider 53 | strider 54 |
| leg_r → leg | pillar 61 | strider 62 | strider 63 | strider 64 |

`sim/inventory_ops.gd` equip/unequip ile loadout değişir ve istatistikler yeniden hesaplanır. Tablodaki bağlantılar anatomik karşılıktır. GolemView._ready sabit parça adlarını okur, sync takılı kimliği, shape veya seed'i görünüme bağlamaz. `ui/golem_preview.gd` de GolemView kurar. GDD'deki nadirlik/görünüm hedefi bu yolla gerçekleşmiyor.

**ONAY BEKLEYEN ÖNERİ.** Önce mevcut yerel pivotları koruyan bağlantı sözleşmesi. Gövde y=1,25 m, baş gövdeye göre (0, 0,66, 0,06), omuzlar (±0,90, 1,62, 0), kalçalar (±0,34, 0,82, 0). Sol x negatif. Ortak eksen, bağlantı çapı, dinlenme pozu, ayak tabanı, materyal ailesi ve hareket zarfı kaydedilsin. Boş slotta temel parça, aynı kimlikte aynı görünüm. Her slot değişimi iki yanda, uç pozlarda ve önizlemede kontrol edilsin. Paylaşılan taban, kaplama ve varyant sayısı ayrı karar. 24 özgün mesh kararı alınmadı.

**Düşman, eski animasyonlu M3.** `data/enemies.json`, `data/art/enemies.json` types ve choices.json aynı dört tipi etkinleştirir. M `enemy_<tip>_v<N>` başına 1/1. Aşağıda v1'den v8'e dosya üçgenleri. Sim gövdesi görünümden bağımsız.

| Durum | Tip | Üçgen |
|---|---|---|
| Aktif seçim | minion | 2276, 2372, 2252, 2236, 2352, 2332, 1988, 2532 |
| Aktif seçim | rogue | 2252, 2336, 2164, 2216, 2164, 2316, 2108, 2264 |
| Aktif seçim | warrior | 2392, 2524, 2424, 2320, 2352, 2464, 2240, 2420 |
| Aktif seçim | mage | 2372, 2416, 2398, 2332, 2392, 2322, 2512, 2404 |
| Gelecek, yalnız v1 | risen, archer, shieldbearer, captain, hound | sırasıyla 2124, 2308, 2352, 2530, 2242 |

M3 alt format 0x1c17, UV, kemik ve ağırlık içerir. Gömülü mipli RGB8 renk atlası 256². `render/shaders/enemy_common.gdshaderinc` UV ile albedo okur, U bantları göz, pürüz ve metal tepkisini belirler. Normal/ORM haritası yok. Vertex rengi açıklaması eski tabloda hatalı. İnsansılar ortak rig ve tek kemik ağırlıklı rijit parçalar, hound ayrı dört ayaklı rig. `render/skeleton_kit.gd` ilk yüzeyleri tek yüzeyde birleştirir, ilk materyali taşır. `data/art/view.json` varsayılanı VAT 30 Hz, skinned alternatif. `render/vat_enemy_view.gd` görünüm başına MultiMesh kullanır. `render/shaders/enemy_vat.gdshader` kemik matrisini bind başına üç texelden okur. CUSTOM0/1 indeks/ağırlık, INSTANCE_CUSTOM.r kare, COLOR durum tint'i. UV atlas içindir. Sekiz görünümün tamamı seçilebilir, eşzamanlı çizim sayısı ölçülmedi.

**NPC, eski M1.** `villager_1`–`villager_11` kaynak toplamları sırayla 494, 508, 502, 524, 484, 538, 628, 558, 628, 634, 626. İlk altı köylü, son beş mevcut adlandırılmış NPC. Köy durumuna bağlı. 4 ağ/4 yüzey (body/head/arm/leg), kollar 66 ve bacaklar 72 üçgenlik ağları iki kez kullandığından figür başına toplam +138. `render/villager_view.gd` poz üretir, `render/village_view.gd` figür başına dört MultiMesh ile altı dönüşüm uygular. model_mat, vertex rengi, UV/atlas, normal dokusu, ORM ve VAT yok. Yürüme ve bekleme prosedürel, sim rotası ayrı. Render parçası çarpışma eklemez.

### Dünya ve efekt katmanları

- **01–02 kısmi yenileme.** `tools/terrain/` altında dump_base.gd, erode.c ve bake_splat.gd, `data/world.json` ve `data/terrain/` altında height.bin, splat.bin, low.bin. Rölyef pilotu x −77…73, z −109…41, 20 m geçiş. Pişmiş WorldView ağında 16 m chunk, 1 m adımda yüzey 512, dört etek 128 üçgen (indeks döngüsünden, tek arazi yüzeyi). UV yol/uçurum, UV2 temas/nem. Sim yükseklik ve geçişi ayrı okur. `tools/assets/` sources.json, grade.json ve process.py → `assets/materials/library.json` 27 kayıt. [Kütüphane](MATERIALS.md) ile karşılaştırıldığında güncel temperate 11 katman, karo 3,2–7,2 m. `assets/materials/biomes/temperate_{alb,nrm}.webp` şeritleri 1024×11264 ve 512×5632. Albedo+pürüz, normal XY+AO+yükseklik paketleri. snow, swamp, ash alternatif tanımlar. terrain.gdshader ve view.json Orta/Yüksek baskın normal açık, Düşük pişmiş renk ve tek ayrıntı. Z1–Z6 seçimi tüm katmanların değiştiğini göstermez.
- **05–06 aktif R1, görsel kabul bekliyor.** `tools/terrain/cover_cards.py`, `tools/art/cover/make_configs.py`, `data/art/cover.json` → CoverWorld ve CoverScatter. `assets/terrain/cover_r1.png` 2048², 16 hücre. Çapraz tutam 2, eğrelti 3 dörtgen. `cover_stones.json` G7-A0…4, B0…3, C0 toplam 10 taş, kayıt başına 89–110 üçgen, atlas 1024². UV atlas, UV2 solma merkezi, taban rengi AO. Kart ve taş için en çok birer yüzey, normal/ORM dokusu yok. Orta 12–20 m, Yüksek 15–24 m, tutam solması, mip_alpha 0,15. Düşük L0, LB deneme, R2 saklı. GroundClutter yol taşları ve build_rocks erozyon kayaları ayrı, clutter_stone kaya albedosu kullanır. Örtü çarpışmasız. Toplam geometri kümeye bağlı.
- **07 eski/kısmi.** WorldView, `render/shaders/water.gdshader` ve `render/shaders/waterfall.gdshader`. Akış hareketli gürültü ve yüzey normali, şelale UV boyunca kayan saydam perde. Klasik ORM seti yok. Geçilebilirlik sim arazisinden gelir. İncelenen üretim karelerinde şelale kalitesi doğrulanamadı.
- **15–16 kısmi.** `render/art_director.gd`, `render/day_night.gd`, `render/scene_lights.gd`, `data/art/daynight.json` ve tema. Yönlü gölge 2048, 1/2/2 bölme, yerel gölge 0/0/0. Tema ve havuz sınırı 8 ateş ışığı. Eski yorumdaki 4 güncel değil. sky, fog_sheet ve havada parçacıklar ayrı. Yer sisi yaklaşık 2 m ızgarada saydam örtü. Yağış görünümü doğrulanmadı.
- **17 eski/kısmi.** `render/combat_fx.gd` uyarı havuzu, `render/vfx.gd` eklemeli ve alfa MultiMesh, `data/art/vfx.json`, `tools/art/make_vfx.gd` → `assets/gen/tex/vfx_atlas.png`. GPU hareketi, saydam sprite UV'si, PBR seti ve sim collider'ı yok. Anlık üçgen, yüzey ve piksel yükü olaylara bağlı.

### Yükleme ve ölçekleme sınırları

**Bulgu.** `render/art_assets.gd` model_mesh ve mesh, _find ile ilk MeshInstance3D'yi alır. merged onun bütün yüzeylerini yerel dönüşümle kopyalar. PBR aile adı yüzey materyalinden gelir, bilinmeyen ad stone_brick'e düşebilir. Ayrı kardeş mesh'ler ve üst düğüm dönüşüm zinciri korunmaz. Dekorda ayrıca wide/tall ölçekleme ve taban kaydırması vardır. SceneLights._mesh ilk ağı alır. Köprü yolu deck, rail ve post çocuklarının yalnız ilk yüzeyini kullanır. Golem ve köylü doğrudan çocuk adlarına ve ortak materyal geçersiz kılmasına bağlıdır. Tek GLB teslimi bu yolların tümünde çoklu malzeme desteği sağlamaz.

**Risk.** 16 m chunk, yükleme yarıçapı 1/2/2, bir ek boşaltma halkası, karede en çok iki olağan yükleme. Yakın/uzak çözünürlük mantığı mevcut ama view.json her ikisini 1 m seçiyor. Dekor mesafesi 60/80/100 m, PZ 70 m. Menzil kesmesi, import ayarı ve gerçek model LOD'u ayrı. Ağ yeniden kurulduğunda örtü işi yinelenebilir. Harita genelindeki bake/LB, paylaşılan ağ ve görünüm önbellekleri, biyom dizileri, uzak şehirlerin yüzey sayısı ve geç boşalan hücreler büyüdükçe bellek, yükleme ve çizim riski artar. [Üretim kaydı](stage-32/cover-production/README.md) telefonda geç gelen örtüyü bildiriyor. Bu risk listesi 32.5 öncesi bağımsız mimari incelemenin yerini tutmaz.

## Tarihsel denetim · Aşama 29 ve izleyen notlar

Aşağıdaki sayılar, silme notları, uygunluk ifadeleri ve aşama numaraları kendi dönemine aittir. Güncel durum ve düzeltmeler üsttedir. Eski satırlar silme veya görsel kabul yetkisi vermez.

Ölçüt: `docs/VISUAL_STANDARD.md`. Sayılar `assets/gen` taramasından (üçgen = LOD0 toplamı, UV = mesh'te UV dizisi).
Pilotlar dahil hiçbir varlık otomatik "tamam" değil. Grup: 29 bu aşama (zemin/kaya/su), 30 yapılar, 31 props + golem,
32 ağaç/bitki, 33 karakterler; "–" = silinecek / kapsam dışı.

**Aşama 30 sonrası:** zemin (9 katman, geçişler), uçurum yüzü, 4 PBR kaya, su yüzeyi uyuyor; şelale ve sis kısmen; rock_shard uymuyor. Gruplar: 31 karakterler, 32 yapılar, 33 props + golem, 34 ağaçlar.

**Özet (Aşama 29 öncesi):** 50 kalem, standarda uyan 0, uymayan 45, kapsam dışı/silinecek 5. Sorun türü (bir kalemde birden çok):
doku 37, modelleme 34, shader 6. Tek tam PBR olanlar Aşama 28 pilotları (9 model); geri kalan
52 model yalnız vertex rengi (standartta yasak).

| Varlık | Grup | Dosya | Üçgen | UV | Doku | Üretim | Standart | Sorun | Not |
|---|---|---|---|---|---|---|---|---|---|
| ruin_wall (PBR) | 30 | ruin_wall.glb | 2716 | var | PBR 512–1024 | yeni (Blender) | uymuyor | model | Pilot tabanı; kırık üst sıra, yosun. Eksik: tuğla yoğunluğu yakında düşük, LOD yok |
| ruin_wall_b (PBR) | 30 | ruin_wall_b.glb | 2376 | var | PBR 512–1024 | yeni (Blender) | uymuyor | model | Pilot; sivri pencere. LOD yok |
| ruin_gate (PBR) | 30 | ruin_gate.glb | 4136 | var | PBR 512–1024 | yeni (Blender) | uymuyor | model | Pilot; kemer taşları. 4,1k üçgen (bütçe içi), LOD yok |
| ruin_column | 30 | ruin_column.scn | 180 | yok | yok (vertex) | eski (GDScript Kit) | uymuyor | doku+model | Düz beyaz sütun, dokusuz, ateş yanında patlıyor |
| ruin_block | 30 | ruin_block.scn | 96 | yok | yok (vertex) | eski (GDScript Kit) | uymuyor | doku+model | Vertex renkli kutu |
| ruin_arch | 30 | ruin_arch.scn | 180 | yok | yok (vertex) | eski (GDScript Kit) | uymuyor | doku+model | Kullanılmıyor (sil) |
| house | 30 | house.scn | 314 | yok | yok (vertex) | eski (GDScript Kit) | uymuyor | doku+model | Vertex renkli kutu ev |
| house_ruin | 30 | house_ruin.scn | 816 | yok | yok (vertex) | eski (GDScript Kit) | uymuyor | doku+model | Vertex renkli yanık ev |
| bridge | 30 | bridge.scn | 100 | yok | yok (vertex) | eski (GDScript Kit) | uymuyor | doku+model | Tahta parçalar vertex renkli |
| fence | 30 | fence.scn | 72 | yok | yok (vertex) | eski (GDScript Kit) | uymuyor | doku+model | Düz çıta |
| gate | 30 | gate.scn | 180 | yok | yok (vertex) | eski (GDScript Kit) | uymuyor | doku+model | Köy kapısı vertex renkli |
| well | 30 | well.scn | 484 | yok | yok (vertex) | eski (GDScript Kit) | uymuyor | doku+model | Vertex renkli |
| palisade | 30 | palisade.scn | 364 | yok | yok (vertex) | eski (GDScript Kit) | uymuyor | doku+model | Düz koyu kazıklar, dokusuz |
| tower_corrupt | 30 | tower_corrupt.scn | 840 | yok | yok (vertex) | eski (GDScript Kit) | uymuyor | doku | Uzak dekor; vertex renkli |
| tent | 31 | tent.scn | 106 | yok | yok (vertex) | eski (GDScript Kit) | uymuyor | doku+model | Düz renk kumaş, kıvrım yok |
| barrel | 31 | barrel.scn | 360 | yok | yok (vertex) | eski (GDScript Kit) | uymuyor | doku+model | Dokusuz silindir |
| crate | 31 | crate.scn | 204 | yok | yok (vertex) | eski (GDScript Kit) | uymuyor | doku+model | Dokusuz kutu |
| cart (PBR) | 31 | cart.glb | 3080 | var | PBR 512–1024 | yeni (Blender) | uymuyor | doku | Pilot; trim sheet. Tahta yakında bulanık |
| cart (eski) | 31 | cart.scn | 488 | yok | yok (vertex) | eski (GDScript Kit) | – | – | Yerini PBR aldı (sil) |
| cage | 31 | cage.scn | 452 | yok | yok (vertex) | eski (GDScript Kit) | uymuyor | doku+model | Vertex renkli |
| brazier | 31 | brazier.scn | 672 | yok | yok (vertex) | eski (GDScript Kit) | uymuyor | doku+model | Dokusuz demir |
| torch_post | 31 | torch_post.scn | 120 | yok | yok (vertex) | eski (GDScript Kit) | uymuyor | doku+model | Dokusuz çubuk |
| lamp_post | 31 | lamp_post.scn | 118 | yok | yok (vertex) | eski (GDScript Kit) | uymuyor | doku+model | Dokusuz |
| post | 31 | post.scn | 44 | yok | yok (vertex) | eski (GDScript Kit) | uymuyor | doku+model | Dokusuz direk |
| campfire | 31 | campfire.scn | 628 | yok | yok (vertex) | eski (GDScript Kit) | uymuyor | doku+model | Taş halka + kütük düz renk |
| banner_legion | 31 | banner_legion.scn | 304 | yok | yok (vertex) | eski (GDScript Kit) | uymuyor | doku | Düz kırmızı kumaş, amblem vertex |
| banner_town | 31 | banner_town.scn | 156 | yok | yok (vertex) | eski (GDScript Kit) | uymuyor | doku | Düz kumaş |
| golem (PBR) | 31 | golem.glb | 1601 | var | PBR 512–1024 | yeni (Blender) | uymuyor | model+shader | 39 blok, kendi bake. Flaş pembe (29'da düzeltildi); son hali 31 |
| cliff_rock (PBR) | 29 | cliff_rock.glb | 1440 | var | PBR 512–1024 | yeni (Blender) | uyuyor (29) | – | Tabakalı kaya dokusu, 14 kırık düzlemi, şişkinlik yok |
| cliff_rock_b (PBR) | 29 | cliff_rock_b.glb | 1500 | var | PBR 512–1024 | yeni (Blender) | uyuyor (29) | – | Aynı |
| rock_boulder (PBR) | 29 | rock_boulder.glb | 510 | var | PBR 512–1024 | yeni (Blender) | uyuyor (29) | – | Aynı |
| rock_slab (PBR) | 29 | rock_slab.glb | 300 | var | PBR 512–1024 | yeni (Blender) | uyuyor (29) | – | Aynı |
| cliff_rock / _b / boulder / slab (eski) | – | cliff_rock.scn | 372 | yok | yok (vertex) | eski (GDScript Kit) | – | – | Yerini PBR aldı (sil) |
| rock_shard | 29 | rock_shard.scn | 96 | yok | yok (vertex) | eski (GDScript Kit) | uymuyor | doku+model | Vertex renkli → 29 |
| tree_pine | 32 | tree_pine.scn | 184 | yok | yok (vertex) | eski (GDScript Kit) | uymuyor | doku+model | Düz koni katmanları, dokusuz |
| tree_dead / _b / _c | 32 | tree_dead.scn | 216 | yok | yok (vertex) | eski (GDScript Kit) | uymuyor | doku+model | Düz dallar, dokusuz kabuk |
| tree_log / tree_stump | 32 | tree_log.scn | 106 | yok | yok (vertex) | eski (GDScript Kit) | uymuyor | doku+model | Vertex renkli |
| tree_gnarled / tree_heath | – | tree_gnarled.scn | 468 | yok | yok (vertex) | eski (GDScript Kit) | – | – | Kullanılmıyor (sil) |
| grass_dry | 32 | grass_dry.scn | 84 | yok | yok (vertex) | eski (GDScript Kit) | uymuyor | doku | İnce yaprak, vertex renkli |
| heath_dry | 32 | heath_dry.scn | 462 | yok | yok (vertex) | eski (GDScript Kit) | uymuyor | doku | Dallı funda, vertex renkli |
| İskelet minion/rogue/warrior/mage (×8 görünüm) | 33 | enemy_minion_v1.scn | 2276 | var | yok (vertex) | eski (GDScript Kit) | uymuyor | doku+model | UV yalnız VAT; malzeme vertex renkli |
| İskelet archer/captain/hound/risen/shieldbearer | 33 | enemy_archer_v1.scn | 2308 | var | yok (vertex) | eski (GDScript Kit) | uymuyor | doku+model | Aynı |
| Köylü ×11, NPC | 33 | villager_1.scn | 494 | yok | yok (vertex) | eski (GDScript Kit) | uymuyor | doku+model | Vertex renkli parçalar |
| Arazi zemini | 29 | terrain.gdshader | – | – | shader/doku | shader | uyuyor (29) | – | 8 katman dizi dokusu, stokastik döşeme, yükseklik karışımı, örtü + birikinti |
| Uçurum/sırt yüzü | 29 | terrain.gdshader | – | – | shader/doku | shader | uyuyor (29) | – | Dik yüzde dünya hizalı triplanar kaya (gerilme yok) |
| Su (nehir, gölet) | 29 | water | – | – | shader/doku | shader | uyuyor (30) | – | Akış dalgası, kırık parlama, derinlik rengi, yumuşak kıyı |
| Şelale | 29 | waterfall.gdshader | – | – | shader/doku | shader | kısmen (29) | shader | Akan perde + köpük + sis; arkadaki kaya yüzü eski |
| Gökyüzü / sis | 29 | day_night | – | – | shader/doku | shader | kısmen (29) | shader | Perspektif + gerçek mesafe sisi; katmanlı yükseklik sisi 27'den |
| VFX atlası | – | vfx_atlas.png | – | – | shader/doku | shader | – | – | Aşama 28 alev uygun; standarda ek iş yok |
| UI (9-slice, ikonlar) | – | assets/gen/ui | – | – | shader/doku | shader | – | – | Standart kapsamı dışı (2B) |

Aşama 29 sonu durumu: kaya/uçurum ve zemin satırları bu aşamada yeniden yapıldı; sonuç ve kalanlar `docs/art/stage-29/README.md`.


## Aşama 30.5+31 C2: yeni ışıkta (AgX + gök ortamı + LUT, Mobile) kontrol
| Varlık | Gözlem | Bu aşamada | Sonraki |
|---|---|---|---|
| Golem (PBR taş) | Taş dokusu ve kütle iyi okunuyor, gece ay ışığında soğuk kenar | – | 34 (son hali, rün çizgileri) |
| İskeletler (vertex renk) | Beyaz, gece ay ışığında parlıyordu | Sahne albedo tavanı 0,55/0,62 → 0,45/0,52 (art_common) | 32 (PBR kemik, kütüphane `bone`) |
| Köylüler, Elder Orin | Düz, plastik kumaş | – | 32 (kütüphane `fabric`, `leather`) |
| Köprü tahtaları, çit | Açık gri, dokusuz | Tavanla koyulaştı | 33 (kütüphane `planks`, `old_wood`) |
| Çadır, sandık, fıçı | Düz gri/bej bloklar, plastik | Tavanla koyulaştı | 34 (`fabric`, `planks`, `rusty_metal`) |
| Yanan ev duvarları | Ateş yanında açık, dokusuz | Tavanla patlama azaldı | 33 (`plaster`, `stone_brick`) |
| ruin_block / ruin_column / rock_shard | Beyaz dokusuz bloklardı (kullanıcı gözlemi 5) | Kütüphane taşı triplanar (`lib_triplanar`) | 33 (geometri) |
| Ağaçlar (çam) | Düz koyu siluet, kabuk yok | – | 35 |

## Görsel kapsam listesi (Aşama 31.1'den itibaren her görsel aşamada güncellenir)
Durum: **eski** (Aşama 27-29 prosedürel / vertex renk), **yenilendi** (kütüphane/yeni teknik, ince ayar sürüyor), **standarda uygun** (VISUAL_STANDARD + ref1 niteliği).

| Katman | Durum | Not | Aşama |
|---|---|---|---|
| Zemin (katmanlar, geçiş, makro, örtü) | yenilendi | CC0 kütüphane + ekolojik biyom; 31.1 makro leke, patika, hafif normal/AO, öbekli örtü; kullanıcı kararı: arazi şekli + erozyon ile kökten yeniden | 32 |
| Işık / render (ton eşleme, LUT, gölge, ortam, yansıma) | yenilendi | Mobile, AgX, LUT; 31.1 ref1'e göre ölçülü (gündüz p50 0,189 / ref 0,160), gece/alacakaranlık nötr; Orta/Yüksek ölçek 0,70 | 40 |
| Sis / gökyüzü / hava | yenilendi (sis) / eski (gök) | 31.1: yer sisi örtüsü (çukur/su/nem), saate bağlı renk, ateş yakını sıcak tint; gök shader'ı değişmedi (izometrik kamerada görünmüyor; ay halesi, ufuk siluetleri, hava durumu) | 37 |
| Su | eski | Aşama 30 shader'ı; yansıma gök ile | 37 |
| VFX / parçacık | eski (havada parçacık yenilendi) | 31.1 kül/toz + gece böcekleri, kademe oranlı | 38 |
| Çıkartmalar (decal) | yok | kir, yosun, kan, kurum | 33 |
| Karakter + animasyon | eski | iskelet, köylü vertex renk, basit animasyon | 32 |
| Yapılar | eski | ev, harabe, köprü vertex renk; taş bloklar kütüphane triplanar | 33 |
| Props | eski | çadır, sandık, fıçı düz renk | 34 |
| Golem | yenilendi (kısmen) | PBR taş blok (Aşama 28); son hal ref4 niteliği | 34 |
| Ağaç / bitki | eski | düz koyu çam siluetleri; ot kartları kütüphane | 36 |
| Chunk / görüş mesafesi / LOD | eski | sabit chunk halkası, LOD yok | 35 |
| Kamera | standarda uygun | perspektif izometrik (Aşama 29), derinlik sisi | 38 (efektler) |
| Arayüz uyumu | standarda uygun | Aşama 30 ölçek/düzenleyici; renk dili koyu-bronz | 40 |
