# Godot varlık atıfları (Aşama 23.5 sanat yönü denemesi)

Tüm üçüncü taraf varlıklar **CC0 1.0 (kamu malı)**; atıf zorunlu değil, yine de yazılır. Hiçbir oyunun varlığı ya da görseli kullanılmaz.
İşleme: modeller `@gltf-transform/cli` 4.5 ile (weld + meshoptimizer simplify, doku 512 px; iskeletlerde yalnız kullanılan 10 animasyon),
dokular `sharp` ile 1024 (albedo) / 512 (normal) px JPG. Godot içe aktarımı VRAM sıkıştırmalı (ETC2/ASTC, `import_etc2_astc=true`).

| Varlık (dosya) | Kaynak id | Yazar | Lisans | İndirme |
|---|---|---|---|---|
| Arazi: kum `assets/textures/terrain/sand_*` | dense_sand | Poly Haven | CC0 | https://polyhaven.com/a/dense_sand |
| Arazi: kuru toprak `earth_*` | dry_ground_01 | Poly Haven | CC0 | https://polyhaven.com/a/dry_ground_01 |
| Arazi: çakıl (yollar) `gravel_*` | bicolour_gravel | Poly Haven | CC0 | https://polyhaven.com/a/bicolour_gravel |
| Arazi: kuru ot `grass_*` | sparse_grass | Poly Haven | CC0 | https://polyhaven.com/a/sparse_grass |
| Golem taş dokusu `assets/textures/golem/rock_*` | rock_boulder_dry | Poly Haven | CC0 | https://polyhaven.com/a/rock_boulder_dry |
| Kaya A `assets/models/rocks/rock_a.glb` (587 üçgen) | namaqualand_boulder_02 | Poly Haven | CC0 | https://polyhaven.com/a/namaqualand_boulder_02 |
| Kaya B `rock_b.glb` (518) | namaqualand_boulder_03 | Poly Haven | CC0 | https://polyhaven.com/a/namaqualand_boulder_03 |
| Kaya C `rock_c.glb` (716) | namaqualand_boulder_05 | Poly Haven | CC0 | https://polyhaven.com/a/namaqualand_boulder_05 |
| Kaya D `rock_d.glb` (592) | rock_07 | Poly Haven | CC0 | https://polyhaven.com/a/rock_07 |
| Kuru seyrek ağaç `assets/models/flora/tree_dry.glb` (1641) | quiver_tree_02 | Poly Haven | CC0 | https://polyhaven.com/a/quiver_tree_02 |
| Kuru çalı/dal (çalıların yerine) `assets/models/flora/shrub_dry.glb` (890) | dead_quiver_branch_01 | Poly Haven | CC0 | https://polyhaven.com/a/dead_quiver_branch_01 |
| Ev `assets/models/buildings/house.gltf` | building_home_A_yellow (Medieval Hexagon Pack 1.0) | Kay Lousberg (KayKit) | CC0 | https://github.com/KayKit-Game-Assets/KayKit-Medieval-Hexagon-Pack-1.0 |
| İskeletler `assets/models/skeletons/skeleton_{minion,rogue,warrior,mage}.glb` + silahlar (blade, axe, staff) | Character Pack: Skeletons 1.0 | Kay Lousberg (KayKit) | CC0 | https://github.com/KayKit-Game-Assets/KayKit-Character-Pack-Skeletons-1.0 |

Animasyonlar (iskelet paketi, adlar korunur): Idle, Walking_D_Skeletons, 1H/2H_Melee_Attack_Chop, Spellcast_Shoot, Hit_A, Death_A, Lie_Idle, Jump_Idle, Spawn_Ground_Skeletons.
Poly Haven lisansı: https://polyhaven.com/license (CC0). KayKit lisansı: paket içindeki LICENSE.txt (CC0).

## Projenin kendi üretimi (Aşama 23.5)
| Varlık | Üretim | Lisans |
|---|---|---|
| Prosedürel iskelet `assets/models/skeletons/bone_skeleton.scn` + `bone_skeleton_albedo.png` (2056 üçgen, 19 kemik, 10 klip, kirli kemik dokusu) | `tools/art/make_skeleton.gd` (Godot headless, rastgelelik yok) | proje (üçüncü taraf varlık yok) |
| Golem parçaları `assets/models/golem/golem_parts.scn` (kaya parçaları, 1152 üçgen) | `tools/art/make_golem.gd`; doku: yukarıdaki rock_boulder_dry (CC0) | proje + CC0 doku |
