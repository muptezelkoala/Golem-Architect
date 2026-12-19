# HANDOFF · her hesap/oturum işe buradan başlar

Son güncelleme: 2026-12-20 (24 saatlik deneme hesabı devri). Teknik ayrıntı: `CLAUDE.md`, `docs/STATE.md`, `docs/CODEMAP.md`.
Araç sınırı: `docs/perf/data/`, `docs/balance/data/`, `docs/golden/`, `docs/archive/`, `dist/`, `node_modules/`, `logs/`, `*.apk` okunmaz.

## Güncel durum (STATE özeti)

- Godot 4.7.2 Mobile, Android yatay dokunmatik, GDScript statik tip (untyped = hata). Paket `com.golemarchitect.godot`.
- Görev 17–20 **bitti**: bölgesel arazi kiremitleri, bölge akışı, uyku simülasyonu, akış kuyruğu kare bütçesi (4 ms), 3 sabit grafik kademesi, ilk yükleme ekranı, Google Play AAB.
- **Grafik/perf turu kapandı (Görev 57'ye kadar).** Yeni grafik/perf görevi açılmaz; yalnız görüntülü test FAIL'i düzeltilir.
- Sıradaki iş: **ilk hikâye bölümü** — `docs/stages/task32-first-chapter.md` (CAMPAIGN §1–5) ve `.agent/QUEUE.md` kuyruğu.
- Kayıt şeması **7**. Veri `godot/data/*.json` tek kaynak. Sim 30 Hz, seed'li RNG, sim'de Vector yok.
- Test: `tools/godot-check --export` = import + GUT (`godot/tests`, goldenlar `docs/golden/`) + Android Debug export. PC görüntülü test `tools/visual-check` (godot-check içinde, FAIL = build FAIL).

## Kalıcı kurallar

- **Cihaz:** yalnız PC ve Galaxy Tab S10 FE. Realme 8 kullanılmaz (ölçüm, kurulum, test).
  Tablet seri numarası `R52YA00FEZA` (model `SM_X520`, `gts10fewifi`); cihaz araçlarında `DEVICE=R52YA00FEZA` ya da `--device R52YA00FEZA`.

- **Görüntülü test zorunlu:** görsel, render, dünya, grafik ayarı veya düşman değiştiren her görev `tools/visual-check` (PC) ve tablette `tools/visual-check --device` geçmeden kapanmaz. `walkthrough` yalnız FPS ölçer.
- **Arazi paketleri:** frontier / region-bake paketleri kullanıcı onayı olmadan yeniden üretilmez, commit'lenmez (her bake ~243 MB).
- **Grafik kademeleri:** yalnız 3 sabit kademe Low/Medium/High (`data/art/graphics.json`, %70/%85/%100, sınır 60 FPS). **AutoScale yok**, dinamik çözünürlük yok. Kademe oynanışı değiştirmez.
- **Metinler:** yeni metin yalnız İngilizce, `godot/data/loc/strings.csv` (en, tr) ve kodda `tr()`; Türkçe donduruldu (toplu çeviri 35+).
- **Varlık:** yalnız CC0 / CC BY; kaynak `sources.json` + `CREDITS.md`. Yeni model üretmeden mevcut model + renk/ölçek varyantı kullanılır.
- **Veri/oynanış:** veri odaklı içerik (`godot/data/`), sim/render ayrımı korunur, goldenlar bilinçli değişmedikçe aynı kalır.
- **İmzalı AAB (Windows yolu, Godot Unix yolunu açamıyor):**
  ```bash
  read -rsp "Upload key şifresi: " GOLEM_UPLOAD_KEYSTORE_PASSWORD; echo; export GOLEM_UPLOAD_KEYSTORE_PASSWORD GOLEM_UPLOAD_KEYSTORE="C:/Users/kemik/golem-keys/golem-upload.jks" GOLEM_UPLOAD_KEY_ALIAS=upload; bash tools/android-aab; unset GOLEM_UPLOAD_KEYSTORE_PASSWORD
  ```

## İlk bölüm planı (CAMPAIGN §1–5)

Ayrıntı ve kabul ölçütleri: `docs/stages/task32-first-chapter.md`. Kuyruk sırası `.agent/QUEUE.md`:
betikli sahne (32a) → yeni oyun açılışı (32b) → ev köyü harabesi (32c) → Orin'in çağrısı (33a) →
uzuv veri modeli (23a) → uzuv arayüzü (23b) → rün makinesi onarımı (34a) → kemik kol (34b) →
komutan + mektup (35a) → zindan (36a) → dalga savaşı (37a) → general boss (37b) → sağ kol yeteneği (38a).

## Otomatik döngü

- **Başlat:** `py -3 tools/agent_loop.py --max-tasks 20` (ayrı pencere; `tools/agent_config.json` sabitleri). Önce `--dry-run`.
- **Durdur:** `.agent/STOP` dosyası oluştur (döngü tur başında, denemeler arasında ve limit beklemesinde durur). Yeniden başlatmadan önce sil.
- **Tek döngü:** `.agent/LOCK` döngü başında oluşur, bitince silinir; dosya varsa ikinci döngü çalışmaz.
- **Roller:** MİMAR (`.agent/TASK.md` yazar) → GELİŞTİRİCİ → başarısızsa TEŞHİS → başarılı commit sonrası **DENETÇİ** (`.agent/prompts/review.md`, yalnız `.agent/QUEUE.md` yazabilir). Günlük `.agent/LOG.md`.
- Çalışma ağacı temiz olmalı (döngü başarısız denemeyi geri alır). Commit + push otomatik.

## Yedekler

- Git etiketi: `backup/pre-trial-2026-12-20` (origin'e push edildi).
- Bundle (repo dışı): `C:/Users/kemik/golem-backup-2026-12-20.bundle`, `--all`, ~688 MB (721.393.359 bayt).
- Upload anahtarı: `C:/Users/kemik/golem-keys/golem-upload.jks` (repo dışı; şifre ayrı yerde).

Deneme hesabı 2026-12-20 01:59'da bitti. Döngü kesilmişse .agent/LOCK kalmış olabilir: döngü çalışmıyorsa sil. Commit'lenmemiş değişiklik varsa silme; önce git diff ile incele.

