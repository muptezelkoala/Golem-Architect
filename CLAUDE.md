# Golem Architect – çalışma kılavuzu

İzometrik, açık dünya hack & slash / RPG. Android (Google Play) hedefli, tamamen dokunmatik.
TypeScript + Vite + Three.js (ortografik izometrik kamera) + Capacitor. PC yok: geliştirme ve test
Samsung Galaxy Tab S10 FE üzerinden (tek hedef/test cihazı; Realme 8 çıkarıldı, arşiv `docs/perf/realme8-archive.md`),
derleme GitHub Actions'ta. Benchmark matrisi: `npm run bench:tab` (adb, kullanıcı müdahalesi yok).

## Önce oku
- `docs/PROGRESS.md`: biten adımlar, sıradaki adım, bilinen hatalar, bekleyen kararlar.
- `docs/GDD.md`: ana tasarım referansı. **Tamamını okuma**; `grep -n "^## " docs/GDD.md` ile
  başlıkları bul, sadece çalıştığın adımın bölümünü oku. Tasarım değişirse GDD'yi güncelle.

## Klasörler
- `src/sim/` simülasyon (sabit 30 Hz, komutlar, ID'li entity'ler, seed'li RNG). DOM/three.js YOK.
- `src/render/` Three.js görüntüleme: `golem/` (prosedürel golem), `fx/`, `chunks/` (chunk akışı + worker),
  `Environment.ts`, `views.ts`, `wind.ts`, `Water.ts`.
- `src/world/` saf mantık (derlemede, worker'da, sim'de, testte çalışır): `terrain.ts` arazi/yükseklik modeli, `terrainMesh.ts` zemin ağı, `layout.ts` dekor yerleşimi, `noise.ts`.
- `src/game/` Game (akış), GameLoop, StressTest (geçici). `src/ui/` DOM arayüz. `src/input/` dokunmatik girdi.
- `src/data/*.json` içerik: `enemies`, `limbs`, `themes`, `world` (arazi: tepe, yol, dere, köprü dahil).
- `tools/assets/` model hattı (`npm run assets`), `tools/world/` dünya bake. `public/models/` işlenmiş GLB.
- `tests/` headless sim testi + tarayıcı test sayfaları/scriptleri. `android/` Capacitor projesi.

## Komutlar
- `npm ci` · `npm run dev` · `npm run build` (tip kontrolü + derleme) · `npm test` (sim testi)
- `npm run world` (dünya yerleşimi → `public/world/`, dev/build öncesi otomatik)
- `npx tsx tools/world/map.ts out.png [ppu] [public/world/meadow.json]` yukarıdan arazi haritası (hata ayıklama)
- `npm run assets` (model hattı, internet gerekir; çıktı repoda)
- `npx tsc --noEmit` hızlı tip kontrolü. Node 24 gerekir (tablette `~/.local/node24/bin`).
- Tarayıcı testi: `npx vite --port 5173` + Playwright (yazılımsal GPU, FPS ölçülmez: 4–10 FPS normal).

## Temel kurallar
1. **Data-driven:** içerik JSON'da (düşman, uzuv, dünya, tema); koda gömme. Asset id'leri koddan ayrı.
2. **Simülasyon/render ayrımı:** sim yalnızca komut tüketir, olay üretir; render sim durumunu salt okur.
   Girdi → `Command` (MoveDir, Attack, UseSkill, Dodge, Respawn…) → `Simulation`. `Math.random()` sim'de yasak.
3. **Mobil performans önce:** hedef 60 FPS; draw call az (chunk başına birleştirme, ortak materyal),
   object pooling, GC üretme, ana thread'de ağır iş yok (chunk işi worker'da), GPU yükleme kare bütçeli,
   dispose et, shader'ları önceden derle. Her özellikte Düşük/Orta/Yüksek davranışı düşün.
4. **Görsel tarz:** aydınlık, pastel, yumuşak, doğala yakın; karanlık/doygun tonlar yok. Asset'ler CC0
   (Kenney, KayKit), `CREDITS.md`'ye yaz. Renkler asset hattında ortak palete çekilir.
5. Android için tek dokunmatik arayüz; mouse/klavye yok. Safe-area ve yatay ekran korunur.
6. Çalışma: oturumda tek adım, küçük commit'ler, her adım sonunda `docs/PROGRESS.md` güncelle.
   APK sadece commit mesajında `[apk]` varsa veya kullanıcı isterse derlenir; web her push'ta.
7. Gizli bilgi (imza anahtarı, şifre) repoya girmez; test anahtarı yalnızca `android/keystores/test.jks`.

## Doğrulama politikası (her aşamada varsayılan)
Prompt başka ölçüm şartı yazsa bile varsayılan budur; prompt açıkça daha fazla ölçüm isterse o yapılır. Raporda tek satırla belirt ("Doğrulama politikası uygulandı: …").
1. `npm run bench:quick`: Orta, DR kapalı, 32 düşman, 1 koşu × 30 sn; çıktı `docs/perf/data/` (+ özet `docs/perf/`).
2. Taban: önceki commit'in benchmark sonucu `docs/perf/data/`'da varsa "önce" yeniden koşulmaz. Taban yoksa ya da cihaz/koşul değiştiyse bir kez koşulur ve kaydedilir (temiz ölçüm için ayrı worktree).
3. Perf etkisi olmayan değişiklik: yalnız `bench:quick`. Render etkili değişiklik: 1 konfigürasyon × 2 koşu × 45 sn (`npm run bench:tab -- --only q=medium,dr=off,enemies=32,reps=2 --sec 45 --tag X`). Fark FPS ≥ −2, %1 low ≥ −3 düşüşe ulaşırsa ya da draw call/üçgen artarsa: 3 koşu medyan + gereken ek konfigürasyonlar.
4. Bot: normal aşamada 2 seed × ideal profil. 5 seed ve human profil yalnız denge aşamalarında veya açıkça istenince. 90+ dk sim koşuları yalnız açıkça istenince.
5. CI: tam SHA ile `gh run list --limit 5`, en çok 10 dk bekle, sonra "doğrulanamadı".
6. Tablet ekran görüntüsü doğrulaması yok: görsel/dokunmatik doğrulamayı kullanıcı kendi cihazında yapar. Claude Code yalnız birim testi, sayısal log, `bench:quick` ve CI ile doğrular. Ekran görüntüsü yalnız bir hata teşhisi gerekirse alınır.
7. Rapor: en fazla 40 satır, tablo ağırlıklı, "yapıldı / doğrulandı / doğrulanmadı" sütunları; sonda kullanıcıya kısa "cihazda kontrol et" listesi.

## Rapor formatı (kullanıcıya; aşama raporu için Doğrulama politikası 7. madde geçerli)
- **Yapılanlar:** madde madde, kısa
- **Linkler:** web (`https://muptezelkoala.github.io/Golem-Architect/`), APK varsa
  (`https://github.com/muptezelkoala/Golem-Architect/releases/download/dev-latest/golem-architect.apk`)
- **Test listesi:** en fazla 5 madde
- **Bilinen sorunlar**
Ekran görüntüsü, uzun açıklama, ölçüm tablosu verme (istenirse ayrıca). Kullanıcıya Türkçe yaz.

## Ortam (tablet)
- Galaxy Tab S10 FE. Termux → proot Ubuntu → kullanıcı `claude`. PC yok.
- Önce `docs/PROGRESS.md` oku. Kaldığı aşamadan devam et.
- Node 24 burada `~/.local/node24/bin` içinde (`export PATH=$HOME/.local/node24/bin:$PATH`).

## ADB
- Kontrol: `adb devices`. Yoksa kullanıcıdan yeni bağlantı portunu iste.
- Ekran görüntüsü (yalnız hata teşhisi): `adb exec-out screencap -p > /tmp/s.png`, sonra Read ile bak
- Girdi: `adb shell input tap X Y | swipe | text | keyevent`
- UI ağacı: `adb shell uiautomator dump /sdcard/ui.xml`
- APK: `adb install -r`, başlat: `adb shell monkey -p PAKET 1`, log: `adb logcat -d`

## Oturum kuralları
- Her aşama sonunda test et, `docs/PROGRESS.md` güncelle, git commit ve push.
- Başka uygulamaların verisine, hesaplara, ödemelere, sistem ayarlarına dokunma.
- Silme işlemi yalnızca repo içinde.
