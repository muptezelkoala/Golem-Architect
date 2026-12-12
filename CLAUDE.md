# Golem Architect – çalışma kılavuzu

İzometrik açık dünya hack & slash / RPG. Android (Google Play), yatay, tamamen dokunmatik.
TypeScript + Vite + Three.js (ortografik izometrik kamera) + Capacitor. PC yok: geliştirme ve test
Samsung Galaxy Tab S10 FE üzerinde (tek hedef cihaz), derleme GitHub Actions'ta.

**TypeScript sürümü dondurulmuştur (yalnız hata düzeltme).** Aşama 18 son özellik, Aşama 19–20 düzeltme aşamasıdır; yeni özellikler Godot'ta (R19, `docs/ROADMAP.md` aşama tablosu).

## Oryantasyon (token disiplini)
- Yeni oturum yalnız şunları okur: bu dosya, `docs/STATE.md`, `docs/ROADMAP.md`'nin ilgili R satırı (`grep -n "| R1 " docs/ROADMAP.md`).
- Kod yapısı için `docs/CODEMAP.md`'yi oku, dosyayı değil. CODEMAP'i yenile: `npm run codemap` (dosya ekleyince/silince).
- Dosyaları tamamen okuma: önce CODEMAP/`grep -n`, 300+ satırlık dosyalarda yalnız ilgili aralığı oku (offset/limit, `sed -n`).
- `docs/GDD.md` tasarım referansı: tamamını okuma; `grep -n "^## " docs/GDD.md` ile başlık bul, yalnız o bölümü oku.
- Ayrıntılar (klasörler, ek komutlar, URL bayrakları, ADB, bölme önerileri): `docs/DEV.md`. Geçmiş: `docs/PROGRESS.md` (kısa), `docs/archive/` (tam).
- Read engelli (`.claude/settings.json`): `docs/perf/data/**`, `docs/balance/data/**`, `docs/golden/**`, `docs/archive/**`, `dist/**`,
  `node_modules/**`, `*.apk`, `package-lock.json`, `logs/**`. Gerekirse bash ile özetle: `jq '.fps' dosya.json`, `head -40`, `grep -n`, `tail -20 logs/test.log`.
- Komut çıktısını kısa tut: uzun çıktıyı dosyaya yaz, `tail`/`grep` ile özet bak.

## Komutlar
- Node 24: `export PATH=$HOME/.local/node24/bin:$PATH`. `npm ci` · `npm run dev` · `npm run build` · `npx tsc --noEmit`.
- `npm run check`: build + tam test, tek satır özet ("OK build, 465 test") ya da başarısızların ilk 20 satırı. TS aşama sonunda zorunlu.
- Geliştirme sırasında yalnız ilgili testler: `npm run test:related` (değişen dosyaları doğrudan içe aktaran testler)
  veya `npm run test:related -- camps activation` (dosya adı filtresi). `npm test` tam set (özet ekrana, tam çıktı `logs/test.log`).
- `npm run bench:quick` / `npm run bench:tab -- …`: ekrana en çok 10 satır, tam çıktı `logs/bench-*.log`.
- `npm run codemap`: `docs/CODEMAP.md` üretir. `npm run icons`: `src/assets/icons/phosphor/*.svg` → `src/ui/phosphorIcons.ts`.
- Godot: `tools/godot-check [--export|--install|--bench SEC]` (import + GUT + isteğe bağlı APK/cihaz/bench), `tools/device-smoke` (cihazda giriş + pencere + kayıt testi; iş sonunda bir kez, politika v2), `tools/sync-data` (src/data → godot/data). Ortam: `bash tools/setup-env.sh`, `source ~/.local/golem-env.sh`.
- `npm run test:ui`: gerçek tarayıcı (headless Chromium, playwright-core) UI denetimi: opaklık, kaplama, HUD gizleme, sürükleme, yazı/kontrast. Tarayıcı yoksa atlanır (`docs/DEV.md`).

## Temel kurallar
1. **Data-driven:** içerik `src/data/*.json`'da; koda gömme. Asset id'leri koddan ayrı.
2. **Sim/render ayrımı:** sim sabit 30 Hz, yalnız komut tüketir, olay üretir; render sim durumunu salt okur.
   Girdi → `Command` → `Simulation`. `Math.random()` sim'de yasak (seed'li RNG).
3. **Mobil performans önce:** hedef 60 FPS; az draw call, pooling, GC yok, ağır iş worker'da, GPU yükleme kare bütçeli,
   dispose, shader ön derleme. Her özellikte Düşük/Orta/Yüksek davranışı.
4. **Görsel tarz:** karanlık fantezi (`docs/ART_DIRECTION.md`): düşük ortam ışığı, sis, sınırlı doygunluk, sıcak vurgu yalnız ateşte, golemin mavi enerji çizgileri imza. **Hazır varlık yok:** tüm model ve dokular `tools/art/` betikleriyle seed'li ve tekrar üretilebilir üretilir (istisna yok; Godot arayüz ikonları da `tools/art/make_icons.gd` ile üretilir). TS sürümünde eski CC0 kuralı geçerliydi (`CREDITS.md`).
5. Tek dokunmatik arayüz; klavye/fare yok. Safe-area ve yatay ekran korunur.
6. Oturumda tek aşama. APK yalnız commit mesajında `[apk]` varsa (ya da kullanıcı isterse); web her push'ta.
7. Gizli bilgi (imza anahtarı, şifre) repoya girmez; test anahtarı yalnızca `android/keystores/test.jks`.
8. Kayıt formatı (`src/save/save.ts`) değişirse sürüm artar, eski sürümler açılmaya devam eder.

## Doğrulama politikası v2 (her aşamada varsayılan)
Prompt açıkça daha fazlasını istemedikçe budur. Raporda tek satır: "Doğrulama politikası v2 uygulandı: …".
1. **Madde sonunda:** yalnız ilgili birim testleri (Godot: `tools/godot-check` ya da ilgili GUT testleri) + commit + push (`[skip apk]`). Cihaz testi yok.
2. **Tüm iş bitince bir kez** (bölüm sonlarında değil): `tools/godot-check` (goldenlar dahil), `tools/device-smoke`, `tools/walkthrough` 1 koşu gündüz (ışık/aydınlatma değiştiyse gece de).
   `tools/sim-thread-stress` yalnız sim/thread kodu değiştiyse, ~2 dk, 1 seed.
3. **CI beklenmez:** push et, devam et. Rapora son tam SHA yazılır; CI kontrolü sonraki aşamanın başında yapılır (`gh run list --limit 5 --json headSha,name,status,conclusion`).
4. **Görsel kalite öncelikli:** görsel ayar/deneme turlarında sınır yok; cihazda ekran görüntüsü alıp (`tools/art/device-shot`) sonuç iyi görünene kadar iyileştir.
   Rapora konan görüntü sayısı serbest (`docs/art/stage-N/README.md`), seçim tablosu yok.
5. Rapor: en çok 25 satır, tablo ağırlıklı ("yapıldı / doğrulandı / doğrulanmadı"), sonda kısa "cihazda kontrol et" listesi.
6. TS (dondu, yalnız hata düzeltme): `npm run check` + gerekirse `npm run bench:quick` (taban `docs/STATE.md`).

## Rapor formatı
- Kullanıcıya Türkçe, Doğrulama politikası v2 madde 5 (prompt daha kısa sınır verirse o). Uzun açıklama verme.
- Linkler: Godot APK `https://github.com/muptezelkoala/Golem-Architect/releases/download/godot-dev-latest/golem-architect-godot.apk`;
  TS web `https://muptezelkoala.github.io/Golem-Architect/`, TS APK `…/releases/download/dev-latest/golem-architect.apk`.

## Dosya konumları
- Durum: `docs/STATE.md` (≤ 60 satır). Aşama geçmişi: `docs/PROGRESS.md` (aşama başına ≤ 5 satır). Tam geçmiş: `docs/archive/`.
- İstekler: `docs/ROADMAP.md` (R maddeleri + durum). Tasarım: `docs/GDD.md`. Prompt şablonu: `docs/STAGE_TEMPLATE.md`.
- Kod haritası: `docs/CODEMAP.md`. Geliştirici ayrıntısı: `docs/DEV.md`. İmzalama: `docs/ANDROID_SIGNING.md`.
- Perf: `docs/perf/*.md` (özet), `docs/perf/data/*.json` (ham). Denge: `docs/balance/`. Loglar: `logs/` (git dışı).

## Ortam (tablet)
- Galaxy Tab S10 FE. Termux → proot Ubuntu → kullanıcı `claude`. PC yok.
- ADB kontrol: `adb devices`. Yoksa kullanıcıdan yeni bağlantı portunu iste. Diğer ADB komutları `docs/DEV.md`.

## Oturum kuralları
- Aşama sonunda politika v2 madde 2 doğrulaması, `docs/STATE.md` ve `docs/PROGRESS.md` güncelle, git commit ve push.
- **Ara commit + push zorunlu:** her ana madde (prompttaki numaralı madde / A-B-C bölümü) bitince commit + push, uzun maddede aşama ortasında da. Ortam (Termux) kaybında push edilmemiş iş kaybolur (Aşama 21 spike kaybı). Ara commit'lerde `[skip apk]`.
- Başka uygulamaların verisine, hesaplara, ödemelere, sistem ayarlarına dokunma.
- Silme işlemi yalnızca repo içinde.
