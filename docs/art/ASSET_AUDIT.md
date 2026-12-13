# Varlık denetimi (Aşama 29) — 30–33. aşamaların iş listesi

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
