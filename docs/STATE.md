# Durum (yeni oturum yalnız CLAUDE.md + bu dosya + ilgili ROADMAP satırını okur)

Son güncelleme: 2026-12-09 · son aşama: 20 (TS hata düzeltme 2: pembe golem, HUD, Phosphor ikonlar, işaretçiler, dekor, Çanta listesi + 100 yer, kayıt) · önceki: 19 (TS hata düzeltme: tasarım değişkenleri + Arayüz boyutu, opak pencereler (kök neden: CSS özgüllüğü), Çanta tek ızgara + önizleme, ana menü Devam Et/Yeni Oyun/Yükle, kayıt yuvaları v12) · önceki: 18 (TS son özellik aşaması; sekme çubuğu, birleşik envanter, Muhtar eşliği, köprüde doğma, balon azaltma, kayıt v11, Godot şartnamesi) · önceki: 17 (denge: yaratık canı/hasarı, kamp/drop; demir madeni, dekor temizliği, doğma noktası, kuyu) · her aşama sonunda güncelle (en çok 60 satır).

## Güncel durum
- Açık dünya çayır (300×300), tek köy, 3 kamp, görev zinciri (Köy Muhtarı), loot → craft → Tak, XP/seviye. Dünya akışı (R1): kamp yalnız golemin 36 u'sunda aktif (çıkış 44 u), en çok 32 aktif yaratık; uyuyan kamp soyut.
- NPC'ler (R4, `npcs.json`): düğme yazısı rolden (`roles[].prompt`: Üret / Ticaret / Yetenek Geliştir / Konuş), Demirci `direct` (ilk dokunuşta Atölye). Muhtar (hep), Demirci (cleared), Toplayıcı (onarım aşama 1), Tüccar (aşama 2), Usta (repaired).
  Açılış sim'de (`npcUnlocked`, aşama olayında `syncVillages`); kapıdan `path` yol noktalarıyla yürür (evlerden geçmez, test). Yakında DOM rol etiketi, haritada rol ikonu.
- Altın (`sim/economy.ts`): her öldürmede yığın (`loot.json` gold; miktar/saçılma hash, lootRng değişmez), üst sınır 99999, görev ödülü.
  Tüccar: `economy.json` satış fiyatı, alış = ceil(×2,5), sınırlı stok, 300 sn dolum (`world.shops`, kayda girmez); `Trade` komutu.
  Toplayıcı: tekrarlanabilir `gather_wood`/`gather_stone` (deliver → altın + XP, bekleme `QuestLog.cd`). Usta: `RankUp` (`ranks[].cost`, seviye şartı). Intro (R11, `intro.json` 3 yer tutucu sayfa): yeni oyunda bir kez (Geç/İleri), `introSeen` kayıtta, Ayarlar → "Girişi yeniden izle". Yağmacı tasması köy merkezinden 15+6 u.
- Köy durum makinesi (R2/R3, `sim/village.ts`, `villages.json`): invaded (9 yağmacı = bir kez oluşan kamp `raid_start`, güvenli bölge kapalı,
  yangın, Atölye kapalı, Muhtar dışarıda, ölünce dışarıda doğar) → cleared (bölge açık, yangın 90 sn'de söner, 6 köylü kapıdan çıkar)
  → repairing (Q2 ödülü; 3 aşama / 180 sn, yalnız köy chunk'ları işçide yeniden kurulur) → repaired. Q1 "Köyü kurtar" = clear hedefi.
- Köylüler: prosedürel insansı, tek InstancedMesh (+1 draw). Yangın/duman 2 instanced (+2, sönünce 0). Balonlar DOM (`bubbles.json`, en çok 4). R6: ağaç gövdeleri çarpıştırıcı, kamp temizliği spread + 12 u, ağaç tepesi dither kesimi (`render.json` canopyCut). Ceset çizimi en çok 8, 1,2 sn.
- Skill'ler (R7): Yer Vuruşu / Taş Tozu / Kafa Darbesi / Deprem (Sv 1/5/10/15), durumlar havada/yerde/kör (`status.json`), alanlar `world.zones`. Rank yükseltme Usta'da (R13).
- Aşama 18: TS dondu. Sekme çubuğu alt orta (`ui/tabBar.ts`, ≥48 dp, joystick/skill'e binmez, test). Pause: Devam/Ayarlar/Kaydet/Çık. Üretim yalnız Demirci. Envanter+Golem tek pencere (`inventoryView.ts`; `render/LimbIcons.ts` yalnız 6 takılı slot ikonu, malzeme glifleri, Tak/Çıkar yalnız ana menüde). Doğma: köprü (`outsideSpawn`), yeni oyunda Muhtar eşliği (`villages.json` escort, `escortSystem`, bayraklar escort_pending/go/done); balonlar ilk görüşte bir kez + nadir ambiyans (≥240 sn, `BubbleDirector`). Kayıt v11 (`story`). `docs/PORT_SPEC.md`, `docs/golden/` (`npx tsx tools/dev/golden.ts`, test golden).
- Aşama 20: golem flaşı (`render/golem/hitFlash.ts`): dt=0 karesinde (diyalog/pencere) sıfırlanır (kök neden: duraklı karede sayaç düşmüyor, pembe-kırmızı emissive takılıyordu). HUD: XP çubuğu can çubuğunun altında bitişik/aynı boyut, turuncu; altın yalnız Çanta'da; etkileşim düğmesi küçük, sekme çubuğunun üstünde. Sekme/pencere şeridi: Phosphor duotone SVG (`src/assets/icons/phosphor/` → `npm run icons` → `ui/phosphorIcons.ts`, MIT, `docs/LICENSE-phosphor-icons.txt`, Ayarlar → Hakkında/Atıflar), etiket konteyner birimiyle küçülür. Dünya işaretçisi: yalnız NPC başı !/? (30 px); düğüm pinleri kalktı. Dekor: `themes.json decorKeep` (zemin 0,5 / ağaç 0,75, eşit aralıklı seyreltme, rng akışı aynı). Çanta: büyük önizleme + 6 slot altta + dar stat sütunu; sağda metin listesi (≥44 px satır), altta sabit detay şeridi, "Yer N/100" + Altın. Envanter: `loot.json inventorySlots` 100 (uzuv 1 + malzeme türü 1, yığın sınırsız; `sim/inventory.ts` slotsUsed/canTakeMaterial; eski kayıt yığınları korunur, kayıt v12 aynı). Kayıt: elle `saveManual` yalnız seçilen yuva (eski hata: ikinci yuva = otomatik de yazılıyordu), otomatik tek yuva: köye giriş (`villageCooldownSec` 120) + arka plan, 60 sn/olay yok; 5 elle yuva.
- Aşama 19: CSS tokenlar (`:root`, Ayarlar'da Arayüz boyutu %80–120), opak tam ekran pencereler (HUD gizli), ana menü Devam Et/Yeni Oyun/Yükle, kayıt yuvaları `save/slots.ts`, önizleme `render/offscreen.ts` (ikinci WebGL bağlamı yok), `npm run test:ui` gerçek tarayıcı denetimi.
- Aşama 17: doğma noktası (yeni oyun + ölüm) `villages.json` outsideSpawn (repaired değilken, Muhtar yanı) / insideSpawn (repaired, kuyu yanı); `safeZoneFrom` (varsayılan cleared).
  Kuyu (`well`): cleared+ köyde 3 u içinde 4 can/sn (= Sv 1 başlangıç maks. can / 30 sn, mutlak), hasarda 2 sn durur, yeşil "+" (`wellSystem`).
  Düşman dengesi `levels.json` enemyBalance (can çarpanı tür başına, büyücü hasarı ×1,334). Sv 1 temel saldırı: büyücü 4,1 / haydut 5,0 / er 6,9 / savaşçı 11,8 vuruş.
- Toplama (R5): 41 düğüm (17 kütük → Tahta 2-4, 16 kaya → Taş 2-3, 8 demir madeni → Demir Hurdası 1-2, 1,5 sn / 240 sn), "Topla" 1 sn, 150 sn yeniden oluşma (`nodes.json` placement.extra grupları, n0–n24 sabit).
  Toplanamayan kaya/kütük dekoru yok (yol sonu kapıları ve köy yol taşları hariç). Keşif (15 u) codex v2'de, haritada ikon; tükenme kayda girmez. İpucu satırı düğüm türünü de yazar ("…; Kaya").
- Kayıt v12 (v1–v11 açılır; Aşama 20'de biçim aynı), anlık görüntü v14. Test 812 (`npm run check`), test:ui 252. Perf tabanı (bench:quick, Orta, DR kapalı, 32 düşman, Aşama 20, 1 koşu, dekor seyreltmeli): 60,0 FPS / %1 low 44,8 / 172 draw / 220k (`docs/perf/tab-s10-fe-2026-12-09-quick-s20.md`; Aşama 17: 59,9 / 44,6 / 173 / 245k).

## Tamamlanan aşamalar (ayrıntı `docs/PROGRESS.md`, tam geçmiş `docs/archive/`)
Kurulum · çekirdek sim · savaş · 1a–1d görsel · 2a–2d dünya/çarpışma/köy · 3a–3d kamp/uyku/XP/kayıt · 5a skill ·
5d–5h köy/görev/NPC/denge/bot/ipucu · 6b loot/craft · Aşama 10 (R8, R9, R14) · Aşama 11 (R1 kısmen) · Aşama 12 (token) ·
Aşama 13 (R7, R13 altyapı) · Aşama 14 (R5, R6 kısmen, ceset bütçesi) · Aşama 15 (R2, R3, R4 kısmen) · Aşama 16 (R4, R13, R11 altyapı) · Aşama 17 (denge, R5 ek).

## Açık kararlar (kullanıcı)
- Dinamik çözünürlük varsayılanı: Tab'de gereksiz görünüyor (DR kapalı Yüksek 60,1 / %1 49,5), kapatma önerisi.
- Denge (Aşama 13): skill değerleri ilk tahmin; stres düzeninde öldürme hızı eskinin 2,5 katı (Deprem). Bot zinciri ideal 3,8 / 3,2 dk (önce 4,5 / 6,8). Denge: Sv 7 sonrası XP duvarı (`docs/balance/baseline-q10.md`); görev zinciri süresi (`baseline-q1.md`).
- Denge (Aşama 16): altın düşüşü (1-2/2-3/3-5/4-6), fiyatlar, stok, rank maliyetleri ilk tahmin; bot zincirde 19–27 altın/dk (yalnız düşüş).
  Aşama 17: Q1 temizlik ideal 0,23 / human 0,30 dk (savurma yayı toplu yağmacıyı birlikte vurur). Zincir ideal 1,0 / 1,7, human 1,6 / 2,4 dk; Q2 malzeme 0,6–1,7 dk (toplama açık), 1,6–3,4 dk (kapalı).
- Denge: toplama verimi/süresi, enemyBalance, kuyu hızı ilk tahmin. Q2 hedefi (≤ 8 dk) çok rahat tutuyor: toplama ağırlıklı oyunda kolay olabilir.
- Android gerçek upload key yok (test anahtarı). Quaternius canavar modelleri kullanıcı yükleyecek. Görsel cila ertelendi.

## Bekleyen cihaz testleri (kullanıcı)
3c/3d kayıt ve XP · 2d köy düzeni · 5a skill · 6b drop/tarif · 5d Atölye · 5e Muhtar/görev · 5g köy yürüyüşü · 5h ipucu ·
Aşama 10 (geri hareketi, harita yakınlaştırma) · Aşama 11 (kamp belirme, kovalayan dönüşü, `?debugactive=1`, `?camps=12`) ·
Aşama 13 (skill hissi, havada/yerde/kör görünümü, çatlak/toz/koni efektleri, yeni ikonlar) ·
Aşama 14 (Topla + halka, düğüm işareti/tonu, tükenme/yeniden oluşma, harita ikonu, ağaç tepesi kesimi, ceset kaybolması, havadaki gölge) ·
Aşama 15 (yangın/duman görünümü, köylü modeli, balon konumu/okunurluğu, Muhtar yürüyüşü, aşamalı onarımda takılma, eski kayıt açılışı) ·
Aşama 16 (NPC renk/ölçek, rol etiketi, harita ikonu, Ticaret/Yetenek Geliştir/intro pencereleri ve dokunma hedefleri, altın yığını rengi) ·
Aşama 17 (demir madeni beneği, XP yazısı/altın satırı, doğma noktası, kuyu "+", Üret tek dokunuş, savaş zorluğu).

## Bilinen eksikler
- R1 kalan: haritada 5-6 kamp (bugün 3), köy içinde yaratıklar (R2 ile). 4. kamp bütçeye sığmazsa uyur.
- Düşman ve bot yol bulmaz (düz hat + kayma); içbükey köşede golem durur.
- Tek köy (bake tek köy katmanı). NPC/köylü yürüyüşü sabit yol noktaları (genel yol bulma yok). Köylüler konuşmaz.
- Görev öncesi köy temizlenirse Q1 hemen hazır olur. Bot ticaret/rank/Toplayıcı görevi kullanmaz; toplama yalnız düz hattı açık düğümlerde (yol bulma yok).
- Skill ve tarif/drop değerleri dengelenmedi; skill butonu sırası sabit. Dost varlık yok (Taş Tozu yalnız golemi korur).
- Kör/yerde göstergesi kısa yüzen yazı (sürekli işaret yok). Intro metni yer tutucu. HUD yalnız ilk aktif görev. Metinler/balon satırları taslak.
- Düğümlerin çarpıştırıcısı yok (içinden geçilir). Kuyu güvenli bölge içinde: savaş duraklaması yalnız bölge kapalıyken (safeZoneFrom repaired) işler. Uzak/kalabalık yaratıklar ağaç tepesinde kaybolabilir. Yerdeki yığınlar ve kamp durumu kayda girmez. Tak yalnız ana menüdeki Çanta'da.

## Sonraki aşama
Aşama 21: Godot denemesi. Kararlar (Aşama 20 sonrası belge turu, R23–R29): ana dil İngilizce + CSV `tr()`, kurtarma seferi yapısı (GDD), ittifak/bölge/içerik/golem ilerlemesi maddeleri. Aşama tablosu: 21 deneme · 22–25 taşıma (İngilizce metin baştan; görev ödülü kaybolma hatası) · 26 eşitlik · 27 çoklu harita/bölge + hızlı yolculuk · 28 ittifak · 29 dikey kesit · 30 içerik hattı · 31 golem ilerlemesi · 32 grafik · 33+ bölgeler/ses/denge. İsim eşleme taslağı `docs/PORT_SPEC.md` §7 (onay bekliyor).
Cihaz testi bekliyor: Aşama 18–20. Kullanıcının promptu (şablon `docs/STAGE_TEMPLATE.md`); özellik metni ROADMAP R maddesinden okunur.
