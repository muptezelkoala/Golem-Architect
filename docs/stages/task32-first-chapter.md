# İlk bölüm · uygulama planı ve kabul ölçütleri (CAMPAIGN §1–5)

2026-12-20. Kaynak: `docs/design/CAMPAIGN.md` §1–5, `docs/design/RPG_SYSTEMS.md`. Bu dosya ilk hikâye bölümünün
sırasını ve kabulünü sabitler; `.agent/QUEUE.md` maddeleri buraya dayanır. Kural: **yeni model üretilmez** —
mevcut modeller, renk/ölçek varyantları ve mevcut props kullanılır. Grafik/perf görevi açılmaz (Görev 57'ye kadar).

## Kapsam (CAMPAIGN §1–5)

| § | Anlatı | Oyunda karşılığı |
|---|---|---|
| 1 | Taşsız uyanış: köy yakılmış, rün taşı sökülmüş, golem enkazda uyanır | Yeni oyun açılışı ev köyü harabesinde (spawn `home`), rün taşı yok, iç konuşma satırları |
| 2 | Elder Orin'in yardım çağrısı; Orin'in köyü kurtarılabilir ilk merkez | Tetikleyici + mevcut köy baskın akışı (`start`), Orin diyaloğu, görev günlüğü kaydı |
| 3 | Komutanın mektubu: generalin koordinatı, yok etme emri, buluşma noktası | Komutan düşmanı (baskın kampı), mektup kritik eşya, `revealed=true` + Codex ipucu |
| 4 | Gelmeyen komutan: oyuncu hazırlanır, buluşma noktasına gider | Harita işareti → zindan girişi; zorunlu seviye/bekleme yok |
| 5 | İlk general zindanı: dört yandan dalga, sonra general; ödül sağ kol | Ayrı dünya (`world` id), dalga savaşı, general boss, sağ kol uzvu |

## Uygulama sırası (kuyruk maddeleri)

1. **32a Betikli sahne sistemi** — `godot/data/scenes/*.json` veri odaklı: kamera yolu, diyalog ve iç konuşma satırları, dokunarak geç/atla. Sim durumu bozulmaz (sahne sim'i durdurmaz, komut üretmez).
2. **32b Yeni oyun açılışı** — ev köyü harabesinde uyanış (spawn `home`), rün taşı yok, §1 iç konuşmaları (İngilizce, `tr()`), yürürken ara ara iç konuşma, Orin'in yardım çığlığına yönlendirme.
3. **32c Ev köyü harabesi** — mevcut harabe/yanık props ile yerleşim (`regions.json` `home`), görüntülü test noktası (`visual-check` SPOTS).
4. **33a Orin'in yardım çağrısı** — tetikleyici + mevcut köy baskın akışı, Orin diyaloğu (§2), görev günlüğüne kayıt.
5. **23a Uzuv veri modeli** — yuvalar `head, torso, left_arm, right_arm, legs`; uzuv → aktif/pasif yetenek; mevcut 4 yetenek varsayılan uzuvlardan türetilir (geri uyum); kayıt şeması +1, eski kayıt geçişi + test.
6. **23b Uzuv takma/çıkarma arayüzü** (Çanta) — takılı uzuv mevcut modelde renk/ölçek ile ayırt edilir.
7. **34a Rün makinesi onarım görevi** — Orin köyü, malzeme; onarılınca uzuv değişimi açılır.
8. **34b Kemik kol** — iskelet ganimeti kemik parçaları → üretim → "Bone Throw" aktif yeteneği (veri odaklı, denge ilk tahmin).
9. **35a Komutan ve mektup** — baskın kampında komutan düşmanı; mektup kritik eşya (rastlantıya bağlı değil, kaybolmaz); okununca buluşma işareti `revealed=true` + Codex ipucu.
10. **36a Zindan sistemi** — buluşma noktasında giriş, ayrı oyun alanı (ayrı dünya id), giriş/çıkış ve kayıt; açık dünya durumu korunur.
11. **37a Dalga savaşı** — dört yandan veri odaklı dalgalar; eşzamanlı düşman üst sınırı veride (mobil bütçe).
12. **37b General boss** — mevcut iskelet modelinin büyütülmüş/renk varyantı, 2–3 saldırı kalıbı; yenilince sağ kol uzvu ödülü, zindan tamamlanır.
13. **38a Sağ kol yeteneği** — çevredeki iskeletleri seçilen yöne sevk etme ve birbirine saldırtma.

## Kabul ölçütleri (her madde)

- `tools/godot-check --export` geçer: import + GUT (`godot/tests`) + goldenlar (`docs/golden/`) + Android Debug export, `SCRIPT ERROR` yok.
- Maddeye ait GUT testleri yazılır/geçer; davranış testi gerçek yolu (sim komutu, veri, kayıt) sınar.
- Sim determinizmi korunur: seed'li RNG, 30 Hz sabit adım, sim'de Vector yok, goldenlar bilinçli değişmedikçe aynı; `tools/sim-thread-stress` eşit.
- Yeni metinler yalnız İngilizce `tr()` anahtarıyla (`godot/data/loc/strings.csv`).
- Görsel/dünya/render/düşman değişen maddelerde `tools/visual-check` (PC) ve tablette `tools/visual-check --device` geçer; yeni görüntülü test noktası gerekiyorsa `SPOTS`'a eklenir. FAIL = build FAIL.
- Kayıt şeması değişirse `godot/autoload/save.gd` `SCHEMA` +1, eski kayıt geçişi ve geçiş testi; kayıp/geri dönüş yok.
- Kapsam dışı değişiklik yok; `docs/CODEMAP.md` (`node tools/codemap.mjs`) ve `docs/STATE.md` sonuna tek satır ilerleme notu.

## Kısıtlar

- **Yeni model yok:** mevcut `k_*` harabe/yanık props, `skeleton_kit`/iskelet modeli, renk/ölçek varyantları.
- frontier / region-bake paketleri onaysız yeniden üretilmez, commit'lenmez.
- Cihaz yalnız PC + Galaxy Tab S10 FE.
- Grafik kademesi/oynanış ayrımı korunur; kademe düşman sayısını veya davranışını değiştirmez.
- Kararlar kullanıcıya: uzvu yetenekle eşleştiren kesin denge değerleri, general saldırı kalıplarının ayrıntısı, dalga sayıları ilk tahmin.
