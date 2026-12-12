# Godot varlıkları (Aşama 23.6'dan itibaren)

Üçüncü taraf model ve doku **yok**. Aşama 23.5'te denenen CC0 varlıklar (Poly Haven dokuları/kayaları/ağaçları, KayKit ev ve
iskeletleri) Aşama 23.6'da depodan, varsayılanlardan ve bu listeden kaldırıldı.

Tüm model ve dokular projenin kendi betikleriyle, seed'li ve tekrar üretilebilir üretilir (`docs/ART_DIRECTION.md` varlık kuralı):

| Çıktı (`godot/assets/gen/`) | Betik (`tools/art/`) |
|---|---|
| Arazi dokuları `tex/s{1,2,3}_{base,earth,path,veg}_{albedo,normal}.png`, golem taşı `tex/rock_albedo.png` | `make_textures.gd` |
| Golem `models/golem_v{1,2,3}.scn` | `make_golem.gd` |
| İskelet asker `models/skeleton_v{1,2,3}.scn` (+ doku atlası) | `make_skeleton.gd` |
| Diğer aileler (ev, köprü, ağaç, kaya, çit/kapı/kuyu/meşale, köylü, uzuv) | `make_*.gd` (ayrıntı `tools/art/README` yerine `make-all`) |

Ortak kütüphane: `tools/art/artkit.gd` (hash gürültü, mesh kurucu). Tümünü yeniden üret: `tools/art/make-all`.
Arayüz ikonları (Aşama 25): `make_icons.gd` ile üretilir (taş levha + eskimiş metal simge); istisna yok. Phosphor (MIT) yalnız dondurulmuş TS sürümünde (kök `CREDITS.md`, `legacy-ts/LICENSE-phosphor-icons.txt`).
