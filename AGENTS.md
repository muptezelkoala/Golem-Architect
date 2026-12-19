# AGENTS.md (Codex ve diğer ajanlar)

## Kalıcı çalışma politikası · 17 Aralık 2026

Bu politika eski çalışma yöntemlerinin önüne geçer. Teknik ayrıntılar CLAUDE.md içindedir.

- En az kullanımla somut ilerleme sağla. Standartlara göre rutin teknik ve sanatsal kararları ver, küçük eksikleri gider. Yalnız temel tasarımı değiştiren, geri dönüşü zor veya gerçekten engelleyici kararlarda danış. Onaysız oyun içeriği icat etme.
- Yalnız ilgili dosya ve bölümleri incele. Araştırma tekrarı, gereksiz internet, alt ajan, uzun plan ve gereksiz terminal çıktısı yok. Mevcut araçları kullan, çalışan sistemi gerekçesiz yeniden yazma.
- Model başına doğrudan üretim kalitesinde tek çözüm uygula. A/B/C, alternatif seçimi ve gereksiz pilot veya prototip yok. Başarılı varlıkları yeniden üretme. Aynı aileyi mevcut Blender ve PBR hattında topluca, doğal çeşitliliği parametrik üret. Gerçek oyun haritasına bağla.
- İlgili hızlı testleri ve kritik regresyon kontrollerini çalıştır. Başarılı testi gereksiz tekrarlama. Paket sonunda en fazla üç gerekli gerçek oyun görüntüsü al. Galeri, HTML, kıyas tablosu ve nesne başına performans testi yok. Kapsamlı cihaz ve performans testleri büyük aşama sonunda veya gerçek riskte yapılır.
- Analizden uygulamaya geç. Görevin tüm maddelerini sırayla tamamla, küçük nesnelerde durma veya aynı plan için tekrar onay isteme. İlgisiz kullanıcı değişikliklerini koru. İlerlemeyi docs/STATE.md'ye kısaca yaz. Anlamlı paketleri commit ve push et ([skip apk]). Kullanım sınırı riski varsa küçük, kurtarılabilir commitlere böl.
- Felaketten birkaç yıl sonra geçen post-apokaliptik karanlık fantezi. Kül, yanık kabuk, kuru dallar ve aşınmış harabeler baskın. Yer yer canlı bitkiler var, yemyeşil orman görünümünden kaçın. K3, d4 ve kampın materyal, ışık ve model kalitesini doğal geometri ve Android performans hedefiyle koru.
- Dal politikası (18 Aralık 2026): geliştirme `main` dalında sürer (`visual-pilots` 2026-12-18'de fast-forward ile aktarıldı, dal silinmez, arşiv). Her tamamlanan görev sonunda `main`'e commit ve push. Force push yok; `main`'e her godot/ değişikliği CI'da `godot-dev-latest` APK'sını yeniler.
- **Görüntülü test (kalıcı, Görev 20h):** görsel, render, dünya, grafik ayarı veya düşman değiştiren görev `tools/visual-check` (PC, `godot-check` içinde) ve tablette `tools/visual-check --device` geçmeden kapanmaz; FAIL = build FAIL. `walkthrough` yalnız FPS ölçer. Görev 57'ye kadar yeni grafik/perf görevi yok; yalnız görüntülü test FAIL'i düzeltilir.
- Türkçe sonuç raporu en çok 10 satır. Tamamlananlar, gerçek oyun entegrasyonu, testler, commit ve push, gerçek engel veya eksik ve sıradaki iş. Test edilmeyeni başarılı gösterme.

- Proje: izometrik karanlık fantezi hack & slash / RPG, Android (yatay, dokunmatik). Godot 4.7.2 Mobile, GDScript statik tip, `godot/`.
- Oryantasyon: `CLAUDE.md`, `docs/STATE.md`, kod yapısı için `docs/CODEMAP.md`. Büyük dosyaları tamamen okuma.
- Okuma: `docs/perf/data/`, `docs/balance/data/`, `docs/golden/`, `docs/archive/`, `dist/`, `node_modules/`, `logs/`, `*.apk` okunmaz; araçların özet satırları yeter.
- Temel kurallar (ayrıntı `CLAUDE.md`):
  - İçerik `godot/data/*.json`'da.
  - Sim/render ayrımı: sim 30 Hz, seed'li RNG, Vector yok.
  - Mobil performans önce (60 FPS).
  - Görsel yön: gerçekçi karanlık fantezi, `docs/ART_DIRECTION.md`.
  - Varlık ve lisans kuralı: yalnız CC0 / CC BY.
  - Kayıt şeması değişirse sürüm artar.
  - Yeni metinler yalnız İngilizce (`godot/data/loc/strings.csv`).
- Ortam: Windows'ta `bash tools/setup-env.sh` (Git Bash), sonra `source ~/.local/golem-env.sh`. Ayrıntı `CLAUDE.md` "Windows geliştirme".
- Sim, Android export, CI ve kritik regresyon kontrollerini koru. Gizli bilgi ve referans görüntüleri repoya girmez.
- **Cihaz kuralı (kalıcı, 2026-12-19):** kullanıcı aksini söyleyene kadar yalnız PC ve Galaxy Tab S10 FE. Realme 8 kullanılmaz (Görev 20 dahil hiçbir ölçüm/kurulum).
- frontier / region-bake arazi paketleri kullanıcı onayı olmadan yeniden üretilmez ve commit'lenmez (her bake git geçmişine ~243 MB ekler).
