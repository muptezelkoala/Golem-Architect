# Durum (yeni oturum yalnız CLAUDE.md + bu dosya + ilgili ROADMAP satırını okur)

Son güncelleme: 2026-12-09 · son aşama: 16 (R4 NPC rolleri + Altın/ticaret, R13 Usta, R11 intro altyapısı) · her aşama sonunda güncelle (en çok 60 satır).

## Güncel durum
- Açık dünya çayır (300×300), tek köy, 3 kamp, görev zinciri (Köy Muhtarı), loot → craft → Tak, XP/seviye.
- NPC'ler (R4, `npcs.json`): Muhtar (hep), Demirci (cleared, diyalog "Üret" = Atölye), Toplayıcı (onarım aşama 1), Tüccar (aşama 2), Usta (repaired).
  Açılış sim'de (`npcUnlocked`, aşama olayında `syncVillages`); kapıdan `path` yol noktalarıyla yürür (evlerden geçmez, test). Yakında DOM rol etiketi, haritada rol ikonu.
- Altın (`sim/economy.ts`): her öldürmede yığın (`loot.json` gold; miktar/saçılma hash, lootRng değişmez), üst sınır 99999, görev ödülü.
  Tüccar: `economy.json` satış fiyatı, alış = ceil(×2,5), sınırlı stok, 300 sn dolum (`world.shops`, kayda girmez); `Trade` komutu.
  Toplayıcı: tekrarlanabilir `gather_wood`/`gather_stone` (deliver → altın + XP, bekleme `QuestLog.cd`). Usta: `RankUp` (`ranks[].cost`, seviye şartı).
- Intro (R11, `intro.json` 3 yer tutucu sayfa): yeni oyunda bir kez (Geç/İleri), `introSeen` kayıtta, Ayarlar → "Girişi yeniden izle". Yağmacı tasması köy merkezinden 15+6 u.
- Köy durum makinesi (R2/R3, `sim/village.ts`, `villages.json`): invaded (9 yağmacı = bir kez oluşan kamp `raid_start`, güvenli bölge kapalı,
  yangın, Atölye kapalı, Muhtar dışarıda, ölünce dışarıda doğar) → cleared (bölge açık, yangın 90 sn'de söner, 6 köylü kapıdan çıkar)
  → repairing (Q2 ödülü; 3 aşama / 180 sn, yalnız köy chunk'ları işçide yeniden kurulur) → repaired. Q1 "Köyü kurtar" = clear hedefi.
- Köylüler: prosedürel insansı, tek InstancedMesh (+1 draw). Yangın/duman 2 instanced (+2, sönünce 0). Balonlar DOM (`bubbles.json`, en çok 4).
- Skill'ler (R7): Yer Vuruşu / Taş Tozu / Kafa Darbesi / Deprem (Sv 1/5/10/15), durumlar havada/yerde/kör (`status.json`), alanlar `world.zones`. Rank yükseltme Usta'da (R13).
- Pause menüsü: harita, envanter, codex, yetenekler, görevler, tarif defteri. HUD sol üst: can, görev, FPS.
- Dünya akışı (R1): kamp yalnız golemin 36 u'sunda aktif (çıkış 44 u), en çok 32 aktif yaratık; uyuyan kamp soyut.
- Toplama (R5): 25 düğüm (13 kütük → Tahta 2-4, 12 kaya → Taş 2-3), "Topla" 1 sn, 150 sn yeniden oluşma (`nodes.json`, `sim/nodes.ts`). Keşif (15 u) codex v2'de, haritada ikon; tükenme kayda girmez. İpucu satırı düğüm türünü de yazar ("…; Kaya").
- R6: ağaç gövdeleri çarpıştırıcı, kamp temizliği spread + 12 u, ağaç tepesi dither kesimi (`render.json` canopyCut). Ceset çizimi en çok 8, 1,2 sn.
- Kayıt v10 (golem.gold, progress.cd, introSeen; v1–v9 açılır: altın 0, intro görülmüş). v9: köy {state, sec, dead}. Anlık görüntü v14 (shops). Test 620 (`npm run check`).
- Perf tabanı (bench:quick, Orta, DR kapalı, 32 düşman, Aşama 16, 3 koşu medyan): 60,0 FPS / %1 low 45,0 / 190 draw / 266k (`docs/perf/tab-s10-fe-2026-12-09-quick-s16b.md`;
  draw kadrajdaki düşmanla 186–190 oynar). Köy harap + köy içi: 60,0 / 43,3 / 121 draw; onarım + köy içi (NPC'ler açık): 59,9 / 45,2 / 122.
  Efekt tabanı (`skills=1` → `?autoskill=1`, 1 koşu): 60,0 / 46,3 / 198 / 276k (`...-quick-s14-sk.md`); bench JSON'da `corpses` (ort/en çok).

## Tamamlanan aşamalar (ayrıntı `docs/PROGRESS.md`, tam geçmiş `docs/archive/`)
Kurulum · çekirdek sim · savaş · 1a–1d görsel · 2a–2d dünya/çarpışma/köy · 3a–3d kamp/uyku/XP/kayıt · 5a skill ·
5d–5h köy/görev/NPC/denge/bot/ipucu · 6b loot/craft · Aşama 10 (R8, R9, R14) · Aşama 11 (R1 kısmen) · Aşama 12 (token) ·
Aşama 13 (R7, R13 altyapı) · Aşama 14 (R5, R6 kısmen, ceset bütçesi) · Aşama 15 (R2, R3, R4 kısmen) · Aşama 16 (R4, R13, R11 altyapı).

## Açık kararlar (kullanıcı)
- Dinamik çözünürlük varsayılanı: Tab'de gereksiz görünüyor (DR kapalı Yüksek 60,1 / %1 49,5), kapatma önerisi.
- Denge (Aşama 13): skill değerleri ilk tahmin; stres düzeninde öldürme hızı eskinin 2,5 katı (Deprem). Bot zinciri ideal 3,8 / 3,2 dk (önce 4,5 / 6,8). Denge: Sv 7 sonrası XP duvarı (`docs/balance/baseline-q10.md`); görev zinciri süresi (`baseline-q1.md`).
- Denge (Aşama 16): altın düşüşü (1-2/2-3/3-5/4-6), fiyatlar, stok, rank maliyetleri ilk tahmin; bot zincirde 19–27 altın/dk (yalnız düşüş).
  Q1: ideal bot Sv 1 ile köyü 0,14 dk'da temizler (yağmacılar toplu gelir, Yer Vuruşu tek atar) — kolay olabilir.
- Denge: toplama verimi/süresi ilk tahmin (tahmini rota: 5 kütük ≈ 6 Tahta/dk, tümü ≈ 15,6/dk; kaya 5 / 12 Taş/dk). Bot ideal 4,4 / 3,7 dk (bot düğüm kullanmaz).
- Android gerçek upload key yok (test anahtarı). Quaternius canavar modelleri kullanıcı yükleyecek. Görsel cila ertelendi.

## Bekleyen cihaz testleri (kullanıcı)
3c/3d kayıt ve XP · 2d köy düzeni · 5a skill · 6b drop/tarif · 5d Atölye · 5e Muhtar/görev · 5g köy yürüyüşü · 5h ipucu ·
Aşama 10 (geri hareketi, harita yakınlaştırma) · Aşama 11 (kamp belirme, kovalayan dönüşü, `?debugactive=1`, `?camps=12`) ·
Aşama 13 (skill hissi, havada/yerde/kör görünümü, çatlak/toz/koni efektleri, yeni ikonlar) ·
Aşama 14 (Topla + halka, düğüm işareti/tonu, tükenme/yeniden oluşma, harita ikonu, ağaç tepesi kesimi, ceset kaybolması, havadaki gölge) ·
Aşama 15 (yangın/duman görünümü, köylü modeli, balon konumu/okunurluğu, Muhtar yürüyüşü, aşamalı onarımda takılma, eski kayıt açılışı) ·
Aşama 16 (NPC renk/ölçek, rol etiketi, harita ikonu, Ticaret/Yetenek Geliştir/intro pencereleri ve dokunma hedefleri, altın yığını rengi).

## Bilinen eksikler
- R1 kalan: haritada 5-6 kamp (bugün 3), köy içinde yaratıklar (R2 ile). 4. kamp bütçeye sığmazsa uyur.
- Düşman ve bot yol bulmaz (düz hat + kayma); içbükey köşede golem durur.
- Tek köy (bake tek köy katmanı). NPC/köylü yürüyüşü sabit yol noktaları (genel yol bulma yok). Köylüler konuşmaz.
- Görev öncesi köy temizlenirse Q1 hemen hazır olur. Bot ticaret/rank/Toplayıcı görevi kullanmaz. Altın HUD'da yok (envanter + pencereler).
- HUD yalnız ilk aktif görev. Metinler/balon satırları taslak.
- Skill ve tarif/drop değerleri dengelenmedi; skill butonu sırası sabit. Dost varlık yok (Taş Tozu yalnız golemi korur).
- Kör/yerde göstergesi kısa yüzen yazı (sürekli işaret yok). Intro metni yer tutucu.
- Bot toplama düğümü kullanmaz. Düğümlerin çarpıştırıcısı yok (içinden geçilir). Uzak/kalabalık yaratıklar ağaç tepesinde kaybolabilir.
- Yerdeki yığınlar ve kamp durumu kayda girmez. Tak yalnız ana menüdeki golem ekranında.

## Sonraki aşama
Kullanıcının promptu (şablon `docs/STAGE_TEMPLATE.md`); özellik metni ROADMAP R maddesinden okunur.
