# Credits

Third-party assets used in Golem Architect. Only CC0 and CC BY are allowed (CLAUDE.md rule 4).

## Textures (CC0 photogrammetry PBR sets)

Changes for every texture: downscaled to 1024 px (ground layers of debug-only biomes 512 px), common colour grade (tools/assets/grade.json: target luma, saturation, cool shift, large-scale drift removal), roughness clamped, maps repacked (albedo + roughness, normal xy + AO + height, ORM), lossy WebP (tools/assets/process.py).

| In game | Group | Source asset | Author | Licence | Use |
|---|---|---|---|---|---|
| forest_soil | ground | [Poly Haven: forest_ground_04](https://polyhaven.com/a/forest_ground_04) | Rob Tuytel, Rico Cilliers | CC0 | dark forest soil with small stones and twigs |
| packed_earth | ground | [Poly Haven: stony_dirt_path](https://polyhaven.com/a/stony_dirt_path) | eye-candy.xyz | CC0 | trodden road / yard earth |
| mud | ground | [Poly Haven: brown_mud_02](https://polyhaven.com/a/brown_mud_02) | Rob Tuytel | CC0 | wet mud, banks and hollows |
| moss | ground | [ambientCG: Ground037](https://ambientcg.com/view?id=Ground037) | ambientCG (Lennart Demes) | CC0 | damp mossy ground under trees / north banks |
| leaf_litter | ground | [Poly Haven: dry_decay_leaves](https://polyhaven.com/a/dry_decay_leaves) | Amal Kumar | CC0 | rotten leaf litter, forest floor |
| dry_heath | ground | [Poly Haven: withered_grass](https://polyhaven.com/a/withered_grass) | Charlotte Baglioni | CC0 | dry grass / heath |
| grass | ground | [Poly Haven: sparse_grass](https://polyhaven.com/a/sparse_grass) | Amal Kumar | CC0 | short dark grass, meadows |
| gravel | ground | [Poly Haven: rocks_ground_01](https://polyhaven.com/a/rocks_ground_01) | Rob Tuytel | CC0 | angular gravel in soil |
| paving | ground | [Poly Haven: grey_stone_path](https://polyhaven.com/a/grey_stone_path) | Amal Kumar | CC0 | old flagstone paving (village) |
| scree | ground | [Poly Haven: rocks_ground_05](https://polyhaven.com/a/rocks_ground_05) | Rob Tuytel | CC0 | rocky scree with embedded stones, ridges and cliff feet |
| pebbles | ground | [Poly Haven: river_small_rocks](https://polyhaven.com/a/river_small_rocks) | Rob Tuytel, Rico Cilliers | CC0 | rounded pebbles at the water edge |
| snow | climate | [Poly Haven: snow_01](https://polyhaven.com/a/snow_01) | Rob Tuytel | CC0 | wind-drifted snow |
| frozen_soil | climate | [ambientCG: Snow015](https://ambientcg.com/view?id=Snow015) | ambientCG (Lennart Demes) | CC0 | frozen ground with patchy snow |
| bog_mud | climate | [Poly Haven: brown_mud_03](https://polyhaven.com/a/brown_mud_03) | Rob Tuytel | CC0 | glossy bog mud |
| reeds | climate | [ambientCG: ThatchedRoof001A](https://ambientcg.com/view?id=ThatchedRoof001A) | ambientCG (Lennart Demes) | CC0 | flattened dry reed litter (thatch scan used as reed bed) |
| ash | climate | [Poly Haven: dirt](https://polyhaven.com/a/dirt) | Charlotte Baglioni | CC0 | ash (fine dirt scan graded to ash grey) |
| burnt_soil | climate | [Poly Haven: burned_ground_01](https://polyhaven.com/a/burned_ground_01) | Rob Tuytel | CC0 | burnt soil |
| stone_brick | object | [Poly Haven: stone_wall_04](https://polyhaven.com/a/stone_wall_04) | Amal Kumar | CC0 | cut stone blocks |
| plaster | object | [Poly Haven: white_plaster_rough_01](https://polyhaven.com/a/white_plaster_rough_01) | Rob Tuytel | CC0 | rough lime plaster |
| planks | object | [Poly Haven: weathered_brown_planks](https://polyhaven.com/a/weathered_brown_planks) | Dimitrios Savva, Rico Cilliers | CC0 | weathered planks |
| old_wood | object | [Poly Haven: rough_wood](https://polyhaven.com/a/rough_wood) | Rob Tuytel | CC0 | old split wood and A2 bridge timbers |
| bark | object | [Poly Haven: pine_bark](https://polyhaven.com/a/pine_bark) | Dimitrios Savva | CC0 | pine bark |
| fabric | object | [ambientCG: Fabric061](https://ambientcg.com/view?id=Fabric061) | ambientCG (Lennart Demes) | CC0 | rough canvas / linen |
| leather | object | [ambientCG: Leather030](https://ambientcg.com/view?id=Leather030) | ambientCG (Lennart Demes) | CC0 | dark worn leather |
| rusty_metal | object | [Poly Haven: rust_coarse_01](https://polyhaven.com/a/rust_coarse_01) | Dimitrios Savva, Rico Cilliers | CC0 | coarse rusted iron |
| bone | object | [Poly Haven: dry_ground_01](https://polyhaven.com/a/dry_ground_01) | Rob Tuytel | CC0 | bone (fine cracked dry clay scan graded to old bone) |
| bank_a1 C3 | rock | [Poly Haven: Lichen Rock](https://polyhaven.com/a/lichen_rock) | Rico Cilliers | CC0 | Production rock_bank (A1 C3 LOD1), 2 m scan, colour grade, triplanar projection, damp and moss masks, baked ORM and normals. Hashes in tools/art/blender/bank_source.json |
| rock | rock | [Poly Haven: rock_wall_08](https://polyhaven.com/a/rock_wall_08) | Amal Kumar | CC0 | dark layered rock face |
| z1_forest_mud | ground32 | [Poly Haven: mud_forest](https://polyhaven.com/a/mud_forest) | eye-candy.xyz | CC0 | Z1-A forest soil + leaves: dark damp soil, scattered rotten leaves |
| z2_flagstone | ground32 | [Poly Haven: monastery_stone_floor](https://polyhaven.com/a/monastery_stone_floor) | Amal Kumar | CC0 | Z2-C stone path: irregular dark flagstones (physical scale only, never a 7 m tile) |
| z3_sparse_grass | ground32 | [ambientCG: Ground037](https://ambientcg.com/view?id=Ground037) | ambientCG (Lennart Demes) | CC0 | Z3-E sparse grass: green / dry patchy mix (same scan as moss) |
| z4_mud_gravel | ground32 | [Poly Haven: brown_mud_rocks_01](https://polyhaven.com/a/brown_mud_rocks_01) | Rob Tuytel | CC0 | Z4-A gravel and stone: mixed gravel in damp soil |
| z5_wet_mud | ground32 | [Poly Haven: brown_mud_03](https://polyhaven.com/a/brown_mud_03) | Rob Tuytel | CC0 | Z5-A mud: wet cracked mud (32.5: darker, wet mask, faint reflection) |
| z4e_river_pebbles | ground32 | [Poly Haven: ganges_river_pebbles](https://polyhaven.com/a/ganges_river_pebbles) | Amal Kumar | CC0 | Z4-E kept as a secondary special material: stream bed and water edge |
| z6_moss_floor | ground32 | [ambientCG: Ground001](https://ambientcg.com/view?id=Ground001) | ambientCG (Lennart Demes) | CC0 | Z6-E mossy forest floor: dark olive damp soil with thin moss |

## Code

- GUT (Godot Unit Test) 9.7.1, MIT, `godot/addons/gut/` (tests only, not exported).

## Aşama 32 ground cover (CC0, Poly Haven; rendered to photo cards by tools/terrain/cover_cards.py, colour graded in clutter_card.gdshader)
Sources, sha256 and physical size: `tools/assets/sources.json` group `cover`.
| Asset | Author | License | Use / change |
|---|---|---|---|
| [grass_medium_01](https://polyhaven.com/a/grass_medium_01) (dry) | Rob Tuytel (photo), Rico Cilliers (model) | CC0 | dry grass tussock cards (front + side render) |
| [grass_medium_02](https://polyhaven.com/a/grass_medium_02) | Rico Cilliers | CC0 | meadow grass card |
| [nettle_plant](https://polyhaven.com/a/nettle_plant) | Rob Tuytel, Rico Cilliers | CC0 | nettle card |
| [weed_plant_02](https://polyhaven.com/a/weed_plant_02) | Rob Tuytel, Rico Cilliers | CC0 | weed card |
| [dandelion_01](https://polyhaven.com/a/dandelion_01) | Rob Tuytel, Rico Cilliers | CC0 | dandelion card (32.3a: out of this region's default distribution) |
| [celandine_01](https://polyhaven.com/a/celandine_01) | Rob Tuytel, Rico Cilliers | CC0 | celandine card (32.3a: out of this region's default distribution) |
| [dry_branches_medium_01](https://polyhaven.com/a/dry_branches_medium_01) | Rico Cilliers | CC0 | twigs (top view flat card) |

## Aşama 32.3b-2 production ground cover (CC0; cards rendered / composed by tools/terrain/cover_cards.py, atlas
`godot/assets/terrain/cover_r1*.png`, stones `cover_stones.png`; colour graded per type in data/art/cover.json + clutter_card.gdshader)
Sources, sha256 and physical size: `tools/assets/sources.json` group `cover32b` (G2-E Foliage001 and G4-B weed_plant_02 dropped).
| Asset | Author | License | Use / change |
|---|---|---|---|
| [grass_medium_01](https://polyhaven.com/a/grass_medium_01) | Rob Tuytel, Rico Cilliers | CC0 | G1-A short grass, G2-A / G2-AW forest grass (rendered clumps) |
| [nettle_plant](https://polyhaven.com/a/nettle_plant) | Rob Tuytel, Rico Cilliers | CC0 | G4-A nettle card |
| [fern_02](https://polyhaven.com/a/fern_02) | Rob Tuytel, Rico Cilliers | CC0 | G5-A / G5-C fern cards |
| [dry_branches_medium_01](https://polyhaven.com/a/dry_branches_medium_01) | Rico Cilliers | CC0 | G6-D twigs (top view flat card) |
| [stone_01](https://polyhaven.com/a/stone_01) | Dario Barresi, Rico Cilliers | CC0 | G7-C small stone (decimated) |
| [namaqualand_stones_01](https://polyhaven.com/a/namaqualand_stones_01) | Greg Zaal, Jenelle van Heerden | CC0 | G7-A small stones (decimated) |
| [Foliage005](https://ambientcg.com/view?id=Foliage005) | ambientCG (Lennart Demes) | CC0 | G3-E dry grass blades composed into tufts |
| [Foliage007](https://ambientcg.com/view?id=Foliage007) | ambientCG (Lennart Demes) | CC0 | G1-E grass blades composed into tufts, darkened to olive |
| [LeafSet012](https://ambientcg.com/view?id=LeafSet012) | ambientCG (Lennart Demes) | CC0 | G6-B fallen leaf clusters (flat cards) |
