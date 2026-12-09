# Geliştirici ayrıntıları (CLAUDE.md'den taşındı)

## Klasörler
- `src/sim/` simülasyon (30 Hz, komutlar, ID'li entity'ler, seed'li RNG). DOM/three.js yok. `systems/` sistemler.
- `src/render/` Three.js: `golem/` prosedürel golem, `fx/`, `chunks/` (chunk akışı + worker), `Environment.ts`, `views.ts`, `wind.ts`, `Water.ts`.
- `src/world/` saf mantık (derleme, worker, sim, test): `terrain.ts`, `terrainMesh.ts`, `layout.ts`, `noise.ts`.
- `src/game/` Game (akış), GameLoop, StressTest/Benchmark (ölçüm), harita verisi. `src/ui/` DOM arayüz. `src/input/` dokunmatik.
- `src/data/*.json` içerik (düşman, uzuv, kamp, aktivasyon, seviye, dünya, köy, görev, tarif, skill, çarpışma).
- `src/save/` kayıt. `tools/assets/` model hattı, `tools/world/` dünya bake, `tools/bench/` tablet benchmark, `tools/bot/` headless oyun botu, `tools/dev/` test/check/codemap/log.
- `public/models/` işlenmiş GLB. `tests/` headless testler (`*.test.ts`) + tarayıcı sayfaları/scriptleri. `android/` Capacitor.

## Komutlar (ayrıntı)
- `npm run world` dünya yerleşimi → `public/world/` (dev/build öncesi otomatik).
- `npx tsx tools/world/map.ts out.png [ppu] [public/world/meadow.json]` yukarıdan arazi haritası (hata ayıklama).
- `npm run assets` model hattı (internet gerekir; çıktı repoda).
- Tarayıcı testi: `npx vite --port 5173` + Playwright (yazılımsal GPU, FPS ölçülmez: 4–10 FPS normal). Vite'ı ayrı komutla kapat: `pgrep -f "[v]ite --port" | xargs -r kill`.
- Bench: `npm run bench:tab -- --only q=medium,dr=off,enemies=32,reps=2[,pickups=20,skills=1,village=1,camps=N,ruined=1|repair] --sec 45 --tag X`.
  Çıktı: `docs/perf/tab-s10-fe-<tarih>-<tag>.md` (özet) + `docs/perf/data/*.json` (ham), ekran özeti + `logs/bench-*.log`.
- Bot: politika kontrolü `npx tsx tools/bot/quick.ts 1,2` (yazmaz); denge tabanı `npx tsx tools/bot/run.ts` (docs/balance'ı yeniden yazar).
- URL bayrakları: `?autoskill=1` (stres/bench: hazır skill'leri at; bench `skills=1`), `?debugactive=1`, `?camps=N`, `?debugloot=1`, `?village=ruined|repaired|repair` (Aşama 15: ruined = köy invaded + yangın + yağmacı + köylüler çizili; repaired = 5 sn sonra temizle + onarımı başlat; repair = bench, onarım aşamalarının kare ölçümü, `?repairsec=N`, varsayılan 18), `?stress=20`, `?enemies=64`, `?invillage=1|dense`.

## ADB (tablet)
- Girdi: `adb shell input tap X Y | swipe | text | keyevent`. UI ağacı: `adb shell uiautomator dump /sdcard/ui.xml`.
- APK: `adb install -r`, başlat `adb shell monkey -p PAKET 1`, log `adb logcat -d`.
- Ekran görüntüsü (yalnız hata teşhisi): `adb exec-out screencap -p > /tmp/s.png`.
- Tarayıcıda Android geri tuşu sayfa geçmişinde gezer; gerçek geri yalnız APK'da.

## Büyük kaynak dosyalar (bölme önerisi)
- `src/game/Game.ts` (~1230 satır, tek sınıf): stres/bench akışı (`enterStressWorld`, `finishStress`, kare metrikleri) → `StressSession`;
  FPS HUD/istatistik satırları → `StatsOverlay`; dünya kurulumu (`enterWorld` gövdesi) → `worldSetup.ts`. Mekanik değil (sınıf durumu paylaşılıyor), ayrı aşamada.
