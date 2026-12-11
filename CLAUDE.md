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
- `npm run check`: build + tam test, tek satır özet ("OK build, 465 test") ya da başarısızların ilk 20 satırı. Aşama sonunda zorunlu.
- Geliştirme sırasında yalnız ilgili testler: `npm run test:related` (değişen dosyaları doğrudan içe aktaran testler)
  veya `npm run test:related -- camps activation` (dosya adı filtresi). `npm test` tam set (özet ekrana, tam çıktı `logs/test.log`).
- `npm run bench:quick` / `npm run bench:tab -- …`: ekrana en çok 10 satır, tam çıktı `logs/bench-*.log`.
- `npm run codemap`: `docs/CODEMAP.md` üretir. `npm run icons`: `src/assets/icons/phosphor/*.svg` → `src/ui/phosphorIcons.ts`.
- Godot: `tools/godot-check [--export|--install|--bench SEC]` (import + GUT + isteğe bağlı APK/cihaz/bench), `tools/device-smoke` (cihazda giriş testi: kontrol dikdörtgenleri + joystick/atılma ile golem hareketi; Godot aşamalarında zorunlu), `tools/sync-data` (src/data → godot/data). Ortam: `bash tools/setup-env.sh`, `source ~/.local/golem-env.sh`.
- `npm run test:ui`: gerçek tarayıcı (headless Chromium, playwright-core) UI denetimi: opaklık, kaplama, HUD gizleme, sürükleme, yazı/kontrast. Tarayıcı yoksa atlanır (`docs/DEV.md`).

## Temel kurallar
1. **Data-driven:** içerik `src/data/*.json`'da; koda gömme. Asset id'leri koddan ayrı.
2. **Sim/render ayrımı:** sim sabit 30 Hz, yalnız komut tüketir, olay üretir; render sim durumunu salt okur.
   Girdi → `Command` → `Simulation`. `Math.random()` sim'de yasak (seed'li RNG).
3. **Mobil performans önce:** hedef 60 FPS; az draw call, pooling, GC yok, ağır iş worker'da, GPU yükleme kare bütçeli,
   dispose, shader ön derleme. Her özellikte Düşük/Orta/Yüksek davranışı.
4. **Görsel tarz:** karanlık fantezi (`docs/ART_DIRECTION.md`): düşük ortam ışığı, sis, sınırlı doygunluk, sıcak vurgu yalnız ateşte, golemin mavi enerji çizgileri imza. **Hazır varlık yok:** tüm model ve dokular `tools/art/` betikleriyle seed'li ve tekrar üretilebilir üretilir (istisna: Phosphor arayüz ikonları, MIT). TS sürümünde eski CC0 kuralı geçerliydi (`CREDITS.md`).
5. Tek dokunmatik arayüz; klavye/fare yok. Safe-area ve yatay ekran korunur.
6. Oturumda tek aşama. APK yalnız commit mesajında `[apk]` varsa (ya da kullanıcı isterse); web her push'ta.
7. Gizli bilgi (imza anahtarı, şifre) repoya girmez; test anahtarı yalnızca `android/keystores/test.jks`.
8. Kayıt formatı (`src/save/save.ts`) değişirse sürüm artar, eski sürümler açılmaya devam eder.

## Doğrulama politikası (her aşamada varsayılan)
Prompt başka ölçüm şartı yazsa bile varsayılan budur; prompt açıkça daha fazla ölçüm isterse o yapılır. Raporda tek satırla belirt ("Doğrulama politikası uygulandı: …").
1. `npm run bench:quick`: Orta, DR kapalı, 32 düşman, 1 koşu × 30 sn; çıktı `docs/perf/data/` (+ özet `docs/perf/`).
2. Taban: önceki commit'in benchmark sonucu `docs/perf/data/`'da varsa "önce" yeniden koşulmaz (güncel taban `docs/STATE.md`'de). Taban yoksa ya da cihaz/koşul değiştiyse bir kez koşulur ve kaydedilir (temiz ölçüm için ayrı worktree).
3. Perf etkisi olmayan değişiklik: yalnız `bench:quick`. Render etkili değişiklik: 1 konfigürasyon × 2 koşu × 45 sn (`npm run bench:tab -- --only q=medium,dr=off,enemies=32,reps=2 --sec 45 --tag X`). Fark FPS ≥ −2, %1 low ≥ −3 düşüşe ulaşırsa ya da draw call/üçgen artarsa: 3 koşu medyan + gereken ek konfigürasyonlar.
4. Bot: normal aşamada 2 seed × ideal profil. 5 seed ve human profil yalnız denge aşamalarında veya açıkça istenince. 90+ dk sim koşuları yalnız açıkça istenince.
5. CI: tam SHA ile `gh run list --limit 5 --json headSha,name,status,conclusion`, en çok 10 dk bekle, sonra "doğrulanamadı".
6. Tablet ekran görüntüsü doğrulaması yok: görsel/dokunmatik doğrulamayı kullanıcı kendi cihazında yapar. Claude Code yalnız birim testi, sayısal log, `bench:quick` ve CI ile doğrular. Ekran görüntüsü yalnız bir hata teşhisi gerekirse alınır.
7. Rapor: en fazla 40 satır, tablo ağırlıklı, "yapıldı / doğrulandı / doğrulanmadı" sütunları; sonda kullanıcıya kısa "cihazda kontrol et" listesi.

## Rapor formatı
- Kullanıcıya Türkçe. Aşama raporu: Doğrulama politikası 7. madde (prompt daha kısa sınır verirse o).
- Linkler: web `https://muptezelkoala.github.io/Golem-Architect/`, APK varsa
  `https://github.com/muptezelkoala/Golem-Architect/releases/download/dev-latest/golem-architect.apk`.
- Ekran görüntüsü ve uzun açıklama verme.

## Dosya konumları
- Durum: `docs/STATE.md` (≤ 60 satır). Aşama geçmişi: `docs/PROGRESS.md` (aşama başına ≤ 5 satır). Tam geçmiş: `docs/archive/`.
- İstekler: `docs/ROADMAP.md` (R maddeleri + durum). Tasarım: `docs/GDD.md`. Prompt şablonu: `docs/STAGE_TEMPLATE.md`.
- Kod haritası: `docs/CODEMAP.md`. Geliştirici ayrıntısı: `docs/DEV.md`. İmzalama: `docs/ANDROID_SIGNING.md`.
- Perf: `docs/perf/*.md` (özet), `docs/perf/data/*.json` (ham). Denge: `docs/balance/`. Loglar: `logs/` (git dışı).

## Ortam (tablet)
- Galaxy Tab S10 FE. Termux → proot Ubuntu → kullanıcı `claude`. PC yok.
- ADB kontrol: `adb devices`. Yoksa kullanıcıdan yeni bağlantı portunu iste. Diğer ADB komutları `docs/DEV.md`.

## Oturum kuralları
- Her aşama sonunda test et (`npm run check`), `docs/STATE.md` ve `docs/PROGRESS.md` güncelle, git commit ve push.
- **Ara commit + push zorunlu:** her ana madde (prompttaki numaralı madde / A-B-C bölümü) bitince commit + push, uzun maddede aşama ortasında da. Ortam (Termux) kaybında push edilmemiş iş kaybolur (Aşama 21 spike kaybı). Ara commit'lerde `[skip apk]`.
- Başka uygulamaların verisine, hesaplara, ödemelere, sistem ayarlarına dokunma.
- Silme işlemi yalnızca repo içinde.
