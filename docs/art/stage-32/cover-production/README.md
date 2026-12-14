# Aşama 32.3b-2: üretim zemin örtüsü (R1, gerçek harita) ve Düşük için LB

Tanım: `docs/stages/stage-32.3b-2.md`. Önceki aşama: `docs/art/stage-32/cover-revision/README.md` (32.3b-1).
Kareler: `before/` (eski üretim, 32.3a), `after/` (bu aşama), `pilot/` (pilot bölge), `lb/` (L0 / LB).
Ham ölçüm: `data/pc/fps.txt` (PC), `data/realme8/walk.txt` + `*.log` (Realme 8, walkthrough).

## 1. Kesin seçimler (A)

| Kalite | Örtü | Solma | Not |
|---|---|---|---|
| Düşük | yok (L0, temel); LB hazır, varsayılan değil | – | 2 doku okumalı arazi yolu korunur |
| Orta | R1, tutam başına solma | 12-20 m | `data/art/cover.json` quality.medium |
| Yüksek | R1, tutam başına solma | 15-24 m | quality.high, rüzgâr açık |
| (saklı) | R2 | – | `data/art/cover_r2.json`, kullanılmıyor (zayıf Orta, otomatik kalite adayı) |

Çıkarılan: G2-E (G2-A + G2-AW kullanılır), G4-B. G1-E yalnız hücre tonu [.42,.47,.34] ile. Kayıtlar: `tools/assets/sources.json`
(`cover32b`, `dropped: true`), `tools/assets/sources-cand-32.3a.json` (`production_32_3b2`, `dropped_32_3b2`), `CREDITS.md`.

## 2. Üretim atlası (B)

- `godot/assets/terrain/cover_r1.png` 2048² (4×4 hücre, 512 px, pad 12), `cover_stones.png` 1024². Tanım `tools/art/cover/spec_prod.json`,
  üretim `tools/art/cover/make-atlas prod`. Boşalan 3 hücreye küme varyantı: G1-A3, G2-A2, G3-B2 (aynı fotoğraf, başka kesim).
- Fiziksel boyut, R1 renk düzeltmesi, `mip_alpha` 0,15, tutam solması, `normal_bend` 0,35 korundu.
- Mip alfa kapsamı (eşik 0,4, mip 0-5): 1,0 / 0,99 / 0,96 / 0,93 / 0,91 / 0,78; `mip_alpha` 0,15 ile 12 px'te %107-205.
- Hücreler arası renk taşması yok: pad 12 ile 32 aynı sonucu verdi. Kalan renk kayması (mip 5-6'da ≤ 28/255) hücre içindeki ince
  yaprak ortalaması. Boş saydam alan: hücre kırpması kapsam ≥ %35.
- Kart shader'ı normal haritası kullanmıyor; ikinci doku taş atlası. Sıkıştırma: VRAM (PC s3tc, Android ETC2), mip'li.
- **Cihazda doğrulandı:** Realme 8 `GOLEM_COVER_ATLAS cover_r1.png format=31 (ETC2_RGBA8) mips=true 2048x2048`.
- Kullanılmayan dosyalar (silinmedi): `assets/terrain/cover_atlas.png` (1 MB, eski 32.3a atlası) yalnız örtü kapalı yolda
  (`--art-diag nocover2`, yapılandırma yoksa) yükleniyor; ileride kaldırılabilir. `cover32b`'deki G2-E/G4-B kaynakları yalnız
  kayıt (`dropped`), depoda dosyası yok. Eski 32.3a deneme yapılandırması `tools/art/cover/cover_r0.json`'a taşındı.

## 3. Gerçek harita (C)

- `render/cover_world.gd` (CoverWorld): chunk başına alan örneklemesi (1 m adım, 3 m pay), zemin katmanından bölgeye eşleme,
  engel ızgaraları (8 m kova). `render/world_view.gd` chunk işçisinde `CoverScatter.build` çağırır; kartlar ve taşlar mevcut
  "Clutter" düğümüne iki ek yüzey olarak eklenir (chunk başına +2 draw call). Eski kart çimi kapandı (`GroundClutter.cards_off`),
  yol taşları kaldı.
- **Eşleme veride** (`cover.json` world.zones): katman adı → Z1-Z6 ağırlığı. 32.5'te Z1-Z6 zemine geçişte yalnız bu tablo ve
  ayar değişir. Bu aşamada yeni zemin dokusu yok.
- Bölge kuralları: orman Z1 (yaprak, dal, orman otu), çayır Z3 (doğal küme), yol merkezi boş ve kenarı kuru ot (`path_d`),
  kaya dibi yoğun (`rock_d`), ağaç çevresi küçük bitki (`tree_d`), nemli alan eğrelti (Z6/nem), çakılda seyrek dayanıklı bitki (Z4),
  köy döşeme ve avlu seyrek (Z2), harabe çevresi daha yoğun (ruin `rock_d`).
- Hariç: ateş 3,5 m, çadır 2,8 m, NPC 1,5 m, kuyu, doğuş noktası, toplanabilir düğüm, tüm çarpışma kutuları, köprü güvertesi,
  su (`is_water`) ve dere kenarı içi.
- Pilot (köprü + kamp, `pilot/`) doğrulandıktan sonra tüm haritaya açıldı. Golem, iskelet ve ganimet örtü altında kalmıyor:
  dik kartlar en çok 0,45 m (kuru ot), yaprak ve dal düz (0,6 m'ye kadar yere yatık); golem ~2 m, iskelet ~1,8 m.

## 4. Görsel önce / sonra (G)

Aynı kamera noktaları, aynı ton eşleme, sis ve ortam ışığı (değiştirilmedi). Oyun kamerası ana görünüm; yakın plan kamp, orman
ve açık arazide (`*_close`). Gündüz ve alacakaranlık 7 noktada (köprü, kamp, köy, orman, açık arazi, dere kenarı, harabe); gece
köprü, kamp ve köyde. N-4 karşılaştırma sahnesi korundu (`--ground-trial`, varsayılan artık üretim `cover.json`).

**K3.png ve kamp.png ile kalan farklar** (örtü dışı, sonraki aşamalara):
- Arazi düz ve geniş: referansta kaya çıkıntıları, dik yamaç ve kademeli dere yatağı var (32.5 zemin/arazi).
- Büyük bitki yok: referanstaki eğrelti öbekleri ve çalılar dizi boyu; bizde örtü en çok 0,55 m. Çalı ve büyük bitki proje
  modeli gerektirir (ağaç/çalı aşaması).
- Kaya diplerinde yosun ve ıslak yüzey yok (32.5 Z6 ve ıslaklık maskesi).
- Ağaçlar düşük poligon koniler; referansta gerçek gövde ve dal (ağaç aşaması).
- Gece fener ışığında ıslak yol parlaması yok (32.5 notu).
- Örtünün kendisi referansa yakın: tutam kümeleri, kuru ot kenarları, kamp çevresinde seyrek, yol okunur.

## 5. LB: Düşük için pişirilmiş örtü (D)

`tools/terrain/bake_lb.gd`: Orta örtünün aynı yerleşimi (aynı küme, tohum ve eşleme) Düşük renk haritasına işlenir. Tutam
başına yumuşak iz × hücre kapsamı × tür ağırlığı, renk = hücrenin ortalama rengi × tutam tonu × kart shader'ı derecelendirmesi.
Ayarlar `cover.json` lowbake. Çıktı `data/terrain/low_lb.bin` (low.bin ile aynı yapı, 636 bin tutam, dokuların %74'ü, ortalama
karışım 0,24, 17 s). Çalışma anında geometri ve ek doku okuması yok; yalnız renk haritası değişir. Seçim veride
(`view.json` quality.low.lowMap), deneme için `--art-diag lb|nolb`. 32.5'te zemin pişirmesinden sonra yeniden çalıştırılır.

**Realme 8, aynı APK, Düşük, gündüz walkthrough, dönüşümlü 3 tekrar, ortanca:**

| | FPS | 1% low | GPU ms | CPU ana ms | draw | video bellek |
|---|---|---|---|---|---|---|
| L0 | 29,6 | 18,2 | 29,2 | 10,5 | 163 | 176-179 MB |
| LB | 29,5 | 18,1 | 29,3 | 10,6 | 163 | aynı (+0 doku, renk haritası aynı boyut) |

Fark ölçüm gürültüsü içinde (tekrarlar arası ±0,4 FPS). Bellek: LB, L0 renk haritasıyla aynı boyutta ikinci bir harita; yalnız
LB seçilince yüklenir (L0'ın yerine kullanılır, ek örnekleme yok). APK'ya +0,5 MB (`low_lb.bin`, zstd).
**Görsel** (`lb/L0`, `lb/LB` PC; `lb/realme8_*` cihaz): açık arazi ve dere kenarında doğal ot kümeleri ve yumuşak yol kenarı,
L0'dan belirgin şekilde daha canlı. Köyde ve geniş düz alanda büyük, yeşilimsi lekeler kamuflaj desenine yaklaşıyor.
**Öneri:** kullanıcı değerlendirmesine kadar varsayılan L0. LB seçilirse köyde güç düşürülmeli (lowbake strength/max, ya da
Z2'de tür ağırlığı).

## 6. Performans önce / sonra (H)

**PC (RTX 4060 Ti, 1680×1050, vsync kapalı, 5 nokta × 3 dönüşümlü tekrar, ortanca), GPU ms:**

| Nokta | Orta önce → sonra | Yüksek önce → sonra |
|---|---|---|
| Köprü | 0,58 → 0,58 | 0,62 → 0,68 |
| Kamp | 0,62 → 0,56 | 0,65 → 0,64 |
| Köy | 0,66 → 0,84 (+0,18) | 0,76 → 0,97 (+0,21) |
| Açık arazi | 0,37 → 0,59 (+0,22) | 0,47 → 0,70 (+0,23) |
| Orman | 0,37 → 0,55 (+0,18) | 0,40 → 0,67 (+0,27) |

PC Orta örtü bütçesi +0,3 ms: en kötü nokta +0,22 ms, bütçe içinde. CPU ana iş parçacığı düştü (4,6 → 2,1-4,1 ms; eski kart üretimi
ana iş parçacığından kalktı). Draw call +1-5, üçgen +75-150 bin, doku belleği +3,3 MB, video belleği +46-52 MB (örtü chunk
vertex buffer'ları). PC walkthrough (hareket karışımı, Orta/Yüksek): 60 FPS (vsync), 1% low 60, > 50 ms kare yok.

**Realme 8 (walkthrough gündüz, 3 dönüşümlü tekrar, ortanca):**

| | FPS | 1% low | GPU ms | CPU ana | draw | üçgen |
|---|---|---|---|---|---|---|
| Düşük önce | 29,0 | 18,6 | 30,1 | 10,8 | 163 | 93 bin |
| Düşük sonra (L0) | 29,6 | 18,2 | 29,2 | 10,5 | 163 | 93 bin |
| Orta önce (tanı) | 8,6 | 6,8 | 114,2 | 23,9 | 273 | 266 bin |
| Orta sonra (tanı) | 8,2 | 6,8 | 120,9 | 24,0 | 275 | 345 bin |

Realme 8 Düşük korundu (örtü Düşük'te yok). Orta %5 düştü (GPU +6,7 ms); Orta zaten bu cihazda oynanabilir değil (32.4).

**Chunk örtü üretim süresi** (işçi iş parçacığı, ana kareyi beklemez): PC ortalama 48-52 ms, en kötü 76 ms; Realme 8 ortalama
210-231 ms, en kötü 540 ms. Telefonda yeni chunk'ın örtüsü yaklaşık 0,5 s geç belirebilir; ana kare süresinde iz yok.

## 7. Hareket ve bellek (F)

Ölçüm ile ekran görüntüsü ayrı koşularda (walkthrough görüntü almaz). `--move-mix`: açık bacaklarda 6 s döngü (yürüme 0,45,
koşu, 4. saniyede atılma, 0,4 s ters dönüş). Rota köy → orman → açık arazi → başlangıç ve chunk geçişlerini içerir.

| Koşu | FPS | > 50 ms | atılma | not |
|---|---|---|---|---|
| Realme 8 Düşük | 30,2 | 7 | 15 | en kötü 71,7 ms köyde (GPU 49 ms, chunk değişimi yok); diğerleri dövüş anında sim tick 18-24 ms |
| Realme 8 Orta | 8,3 | tüm kareler | 14 | kare süresi zaten ~120 ms (GPU), örtü kaynaklı ek sıçrama yok |
| PC Orta / Yüksek | 60 / 60 | 0 / 0 | 16 / 15 | |

50-60 ms kareler: 6 kare, hepsi dövüş anında (iskelet sayısı 21 → 28, sim tick 18-24 ms) ya da köyde ateş/parçacık yükü. Chunk
sayısı değişmiyor, örtüyle ilgili değil.
**Uzun rota (Realme 8 Orta, 10 dk, 5 tur):** statik bellek 119,0 → 124,6 MB (ilk 2 dk'da 124,5'e çıkıp sabit), video 266 → 274 MB,
chunk sayısı 35-36 sabit (uzak chunk'lar serbest bırakılıyor), FPS dakika başına 8,1-9,4 sabit. Büyüme yok.

## 8. Büyük dünya uyumu (E, yalnız rapor)

Uyumlu: örtü chunk bazlı ve tembel (yalnız yüklü chunk'larda), uzak chunk `queue_free` ile belleği bırakıyor (uzun rota sabit),
yerleşim dünya ızgarası + sabit tohum (aynı yer → aynı tutam, dönüşte aynı), küme sahibi merkez chunk'ı (seam'de çift/eksik yok,
test `test_deterministic_and_seamless`), yeni biyom = `world.zones`'a satır.

Engeller:
1. LOD ya da clutter değişiminde chunk'ın örtüsü baştan üretiliyor (10 dk'da 36 chunk için 626 üretim). Sonuç önbelleği
   (chunk anahtarı) gerekli.
2. Telefonda chunk başına 210-540 ms üretim: daha büyük dünyada hızlı yolculukta örtü gecikmesi. Alan örneklemesi (17×17 terrain.sample
   + bake) ve kova araması asıl maliyet; önceden pişmiş alan ya da daha seyrek adım.
3. Engel ızgaraları (`CoverWorld._block/_rock/_tree`) açılışta tüm layout ve props listesinden kuruluyor; harita büyüyünce
   bölge bazlı kurulmalı.
4. `GroundLayers` orman/yapı ızgaraları ve splat bake tek dosya ve `half_size` varsayımı taşıyor; dünya karolara bölününce
   bake de karolu olmalı.
5. LB tüm harita için tek renk haritası; büyük dünyada karo başına LB.

## 9. 32.4 notları (I)

`docs/stages/stage-32.4-notes.md`: Realme 8 Orta ~8,2-8,7 FPS; oyun içi kalite değişmeme hatası, otomatik kalite, arazi shader
maliyeti, gölge maliyeti, çözünürlük ölçeği, görüş mesafesi, R2 uygunluğu, Orta'nın daha çok cihazda çalışması ayrı ayrı
değerlendirilecek.

## 10. Bilinen sorunlar

- LB köyde lekeli (bölüm 5); varsayılan L0.
- Realme 8'de yeni chunk örtüsü ~0,5 s geç (bölüm 6).
- LOD değişiminde örtünün yeniden üretimi (bölüm 8.1).
- Eski `cover_atlas.png` yalnız örtü kapalı yolda; ileride kaldırılabilir.
