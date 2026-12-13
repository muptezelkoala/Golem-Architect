# AGENTS.md (Codex ve diğer ajanlar)

Tek kaynak `CLAUDE.md`: kurallar, komutlar, doğrulama politikası ve rapor biçimi oradadır. Bu dosya yalnız kısa bir giriştir;
ikisi çelişirse `CLAUDE.md` geçerlidir. Kural değişikliği yalnız `CLAUDE.md`'ye yazılır.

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
- Doğrulama: `tools/godot-check` (import + GUT + goldenlar). Oyun mekaniği, sim, Android export ve CI (`.github/workflows/`) bozulmaz.
- Gizli bilgi repoya girmez. Referans görselleri (`~/golem-ref/`) repoya girmez.
- Oturumda tek aşama. Kullanıcı onayı olmadan sonraki aşamaya geçilmez. Commit + push madde sonlarında (`[skip apk]`).
- Raporlar Türkçe, kısa (`CLAUDE.md` "Rapor formatı").
