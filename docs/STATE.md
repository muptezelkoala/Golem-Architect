# Durum (yeni oturum yalnız CLAUDE.md + bu dosya + ilgili ROADMAP satırını okur)

Son güncelleme: 2026-12-09 · son aşama: 14 (R5 toplama, R6 ağaçlar, ceset bütçesi) · her aşama sonunda güncelle (en çok 60 satır).

## Güncel durum
- Açık dünya çayır (300×300), tek köy (harap → onarım), 3 kamp, görev zinciri (Köy Muhtarı), loot → craft → Tak, XP/seviye.
- Skill'ler (R7): Yer Vuruşu / Taş Tozu / Kafa Darbesi / Deprem (Sv 1/5/10/15), durumlar havada/yerde/kör (`status.json`), alanlar `world.zones`. Rank şeması var, yükseltme yolu yok.
- Pause menüsü: harita, envanter, codex, yetenekler, görevler, tarif defteri. HUD sol üst: can, görev, FPS.
- Dünya akışı (R1): kamp yalnız golemin 36 u'sunda aktif (çıkış 44 u), en çok 32 aktif yaratık; uyuyan kamp soyut.
- Toplama (R5): 25 düğüm (13 kütük → Tahta 2-4, 12 kaya → Taş 2-3), "Topla" 1 sn, 150 sn yeniden oluşma (`nodes.json`, `sim/nodes.ts`).
  Keşif (15 u) codex v2'de, haritada ikon; tükenme kayda girmez. İpucu satırı düğüm türünü de yazar ("…; Kaya").
- R6: tüm ağaç gövdeleri sim çarpıştırıcısı (zaten vardı). Kamp temizliği spread + 12 u, düğüm 3,5 u. Ağaç tepeleri golem + en yakın
  yaratıklar (Düşük 0 / Orta 5 / Yüksek 8) önündeyse dither ile delinir (`render.json` canopyCut, dekor malzemesi, ek draw yok).
- Ceset çizimi (yalnız render, `render.json` corpse): en çok 8, 1,2 sn; sim ceseti 2 sn tutar (kamp sayaçları aynı).
- Kayıt v8 (codex v2 `nodes`; v1–v7 açılır). Sim anlık görüntüsü v12. Test 527 kontrol (`npm run check`).
- Perf tabanı (bench:quick, Orta, DR kapalı, 32 düşman): 60,0 FPS / %1 low 44,4 / 188 draw / 262k (`docs/perf/tab-s10-fe-2026-12-09-quick-s14.md`).
  Efekt tabanı (`skills=1` → `?autoskill=1`, 1 koşu): 60,0 / 46,3 / 198 / 276k (`...-quick-s14-sk.md`); bench JSON'da `corpses` (ort/en çok).

## Tamamlanan aşamalar (ayrıntı `docs/PROGRESS.md`, tam geçmiş `docs/archive/`)
Kurulum · çekirdek sim · savaş · 1a–1d görsel · 2a–2d dünya/çarpışma/köy · 3a–3d kamp/uyku/XP/kayıt · 5a skill ·
5d–5h köy/görev/NPC/denge/bot/ipucu · 6b loot/craft · Aşama 10 (R8, R9, R14) · Aşama 11 (R1 kısmen) · Aşama 12 (token) ·
Aşama 13 (R7, R13 altyapı) · Aşama 14 (R5, R6 kısmen, ceset bütçesi).

## Açık kararlar (kullanıcı)
- Dinamik çözünürlük varsayılanı: Tab'de gereksiz görünüyor (DR kapalı Yüksek 60,1 / %1 49,5), kapatma önerisi.
- Denge (Aşama 13): skill değerleri ilk tahmin; stres düzeninde öldürme hızı eskinin 2,5 katı (Deprem). Bot zinciri ideal 3,8 / 3,2 dk (önce 4,5 / 6,8).
- Denge: Sv 7 sonrası XP duvarı (`docs/balance/baseline-q10.md`); görev zinciri süresi (`baseline-q1.md`).
- Denge: toplama verimi/süresi ilk tahmin (tahmini rota: 5 kütük ≈ 6 Tahta/dk, tümü ≈ 15,6/dk; kaya 5 / 12 Taş/dk). Bot ideal 4,4 / 3,7 dk (bot düğüm kullanmaz).
- Seviye 1 golem için ilk kampların zorluğu (batı kampı 6 kişi).
- Sonraki iş paketi: ROADMAP'ten kullanıcı seçecek (R1 kalan, R2/R3 köy, R5 toplama, R6 ağaçlar, R7 skill).
- Android gerçek upload key yok (test anahtarı). Quaternius canavar modelleri kullanıcı yükleyecek. Görsel cila ertelendi.

## Bekleyen cihaz testleri (kullanıcı)
3c/3d kayıt ve XP · 2d köy düzeni · 5a skill · 6b drop/tarif · 5d Atölye · 5e Muhtar/görev · 5g köy yürüyüşü · 5h ipucu ·
Aşama 10 (geri hareketi, harita yakınlaştırma) · Aşama 11 (kamp belirme, kovalayan dönüşü, `?debugactive=1`, `?camps=12`) ·
Aşama 13 (skill hissi, havada/yerde/kör görünümü, çatlak/toz/koni efektleri, yeni ikonlar) ·
Aşama 14 (Topla + halka, düğüm işareti/tonu, tükenme/yeniden oluşma, harita ikonu, ağaç tepesi kesimi, ceset kaybolması, havadaki gölge).

## Bilinen eksikler
- R1 kalan: haritada 5-6 kamp (bugün 3), köy içinde yaratıklar (R2 ile). 4. kamp bütçeye sığmazsa uyur.
- Düşman ve bot yol bulmaz (düz hat + kayma); içbükey köşede golem durur.
- Tek köy (bake tek köy katmanı); onarım tek seferde, karartma altında. Güvenli bölge sınırı görünmez.
- NPC iskelet modeli, animasyonsuz; HUD yalnız ilk aktif görev. Metinler taslak.
- Skill ve tarif/drop değerleri dengelenmedi; skill butonu sırası sabit. Dost varlık yok (Taş Tozu yalnız golemi korur).
- Kör/yerde göstergesi kısa yüzen yazı (sürekli işaret yok). Rank yükseltme arayüzü/NPC yok (R13).
- Bot toplama düğümü kullanmaz. Düğümlerin çarpıştırıcısı yok (içinden geçilir). Uzak/kalabalık yaratıklar ağaç tepesinde kaybolabilir.
- Yerdeki yığınlar ve kamp durumu kayda girmez. Tak yalnız ana menüdeki golem ekranında.
- Güney evleri pazarı örtüyor (kesim yalnız ağaç tepesinde). Stres dünyası/butonu geçici.

## Sonraki aşama
Kullanıcının promptu (şablon `docs/STAGE_TEMPLATE.md`); özellik metni ROADMAP R maddesinden okunur.
