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

## Gerçek tarayıcı UI testi (Aşama 19)
`npm run test:ui` (`tools/dev/uitest.mjs`): dev sunucusunu açar, headless Chromium (playwright-core, SwiftShader) ile 16:10 / 20:9 / 16:9'da oyunu başlatır;
her pencerede hesaplanmış arka plan alfası = 1, tam ekran, noktasal sızıntı yok, HUD gizli, sekme şeridi ayrı satır, yazı boyutu/kontrast, Çanta ızgarası + önizleme
canvas'ı + sürükleme, ana menü dokunmatik sürükleme, kayıt süresi. Aşama 20: HUD çubuk hizası/boyutu, rozet ve etkileşim düğmesi çakışması, sekme etiketi taşması (3 en-boy, %80/100/120), Çanta metin listesi, golem flaş sıfırlama, kayıt tetikleyicileri. Yalnız sayı; sonuç `logs/ui-test.json`. `npm run check`'e dahil değil (yavaş).
Kurulum (tek sefer, tablette kök yok): `npx playwright-core install chromium-headless-shell`; eksik sistem kütüphanelerini `apt-get download` ile indirip
`dpkg-deb -x` ile bir klasöre aç, `LD_LIBRARY_PATH` ver (libglib, libnss3, libnspr4, libatk, libdbus, libXcomposite/Damage/Fixes/Randr/Render/Xi/XRes, libgbm, libxkbcommon, libasound, libatspi, libdrm, libatomic).
Tarayıcı/kütüphane yoksa test "atlandı" der. SwiftShader bazen bağlam veremez: sayfa 4 kez yeniden denenir, her görünüm ayrı tarayıcıdır.

## Ortam kurulumu (Termux sıfırlanınca)
- Tek komut: `bash tools/setup-env.sh` (tekrar çalıştırmak güvenli), sonra `source ~/.local/golem-env.sh`. Hepsi `~/.local` altında:
  Node 24 (`node24/`), jq, JDK 17 Temurin (`jdk17/`), Godot 4.7.2 linux.arm64 (`godot/godot`, `bin/godot`) + Android export şablonları
  (`share/godot/export_templates/4.7.2.stable/`), Android SDK (`android-sdk/`: cmdline-tools, platform-tools, build-tools 35.0.1, android-35).
- Google'ın adb/aapt ikilileri x86_64: adb arm64 Ubuntu paketinden `apt-get download` + `dpkg-deb -x` ile `debroot/`'a açılır, `bin/adb` sarmalayıcı
  (`LD_LIBRARY_PATH`), `android-sdk/platform-tools/adb` ona bağlanır. box64 gerekmez. unzip yoksa aynı yolla açılır.
- İmza (Aşama 23): yerel export da CI gibi depodaki test anahtarıyla (`android/keystores/test.jks`, test/golemtest); yerel ↔ CI APK geçişinde uninstall gerekmez (bir kez: eski debug.keystore imzalı paket varsa `adb uninstall com.golemarchitect.godot`). Editör ayarı `~/.config/godot/editor_settings-4.7.tres`: SDK/JDK/keystore yolları, `shutdown_adb_on_exit = false`
  (true iken her export sonunda adb sunucusu kapanıyordu → Aşama 21'deki adb düşmeleri).
- adb: `adb devices`; yeni kurulumda anahtar yeni olduğundan kablosuz hata ayıklamada yeniden eşleştirme gerekebilir (`adb pair IP:PORT KOD`, sonra `adb connect IP:PORT`).

## Godot (Aşama 22+)
- `tools/godot-check`: veri bayatlığı (`tools/sync-data --check`) + import + GUT testleri; `--export` (debug APK `godot/build/`), `--install` (+ adb kurulum/başlatma; imza farkında eskisini kaldırır), `--bench SEC N[,N…]` (+ oyun içi dövüş bench'i: golem tur atar, Vur + skill'ler, N AI düşman sabit tutulur, golem ölmez; dikey senk. açık FPS/%1 low, kapalı CPU/GPU ms + sistem başına sim ms/adım → `docs/perf/data/godot-bench-<tarih>-n<N>.json`, sonuç cihazdaki `files/bench.json`'dan okunur), `--bench-only` (kurulum yok). Ek argüman: `BENCH_EXTRA="--think 2"` (kademeli AI), `BENCH_TAG=x`. Çıktı kısa, tam log `logs/godot-*.log`.
- `tools/device-smoke [--no-install]`: debug APK'yı kurar, `--smoke` ile başlatır; uygulama 0,5 sn'de bir `GOLEM_SMOKE {json}` (golem konumu, atılma sayısı, dokunma sayaçları, kontrol dikdörtgenleri ekran pikselinde) yazar; Aşama 23: prob golemi Batı Kampı'nın 20 u güneyine koyar; betik joystick'i kamp yönüne 2,5 sn tutar (`input motionevent`), Vur'a 6 kez ve Yer Vuruşu'na dokunur; kontrolleri (görünür, ekranda), hareketi (> 1 u), Vur/skill sayaçlarını, düşmana en az bir hasar olayını ve düşman HP toplamının düştüğünü doğrular. Tablet uygulamaları serbest pencerede (pop-up) açabiliyor: pencere kökeni `dumpsys window` `mAppBounds`'tan okunur (Godot 0,0 bildirir).
- Aşama 23.7: device-smoke ayrıca 16 Vur dokunuşu yapar; öldürme ≥ 1, loot bildirimi (`GOLEM_LOOT` logcat) ≥ 1, envanter artışı ve yerde 0 yığın doğrulanır.
- Aşama 23.8: device-smoke ayrıca Vur'u 3 sn basılı tutar (≥ 3 vuruş) ve Atıl'ı bekleme + 1,2 sn basılı tutar (≥ 2 atılma; prob `dashes`).
- `tools/walkthrough [--no-install] [day|night|both]` (Aşama 23.8; görsel aşamalarda zorunlu): yeni oyun başlangıcından sabit rota (köprü → kuzey yolu → harabe köy → güney yolu → GB kampı → batı orman yolu git-gel → batı kampı → orman → doğu kampı → dönüş; ~110 sn, kamplarda dövüş, golem ölmez), `--time 12|0 --time-scale 0`. Ölçüm yükleme ekranından sonra başlar: ort. FPS, %1 low, p50/p90/p99, >50/>100 ms, ilk 30 sn, en kötü 10 kare (bacak, konum), bacak başına FPS/GPU/draw/gölge draw, CPU ana/sim, takılma bölmesi (`prev` = önceki karenin ana iş/sim süresi, olay türleri), en ağır noktada A/B tanı (gölge/dekor/glow/VFX/sis kapalı). Çıktı `docs/perf/data/godot-walk-<tarih>-<day|night>.json`. Rota mantığı headless da koşar: `godot --headless --path godot -- --walkthrough --time 12 --time-scale 0` (GPU 0).
- `tools/map-audit` (Aşama 23.8, headless): bölge (köy, kamplar, yol, nehir kıyısı, yaban) × zemin katmanı oranı × model sayısı; sorun = zemin dışı katman, prosedürel yedek, aile dışı model → `logs/map-audit.md` (`debug/map_audit.gd`, test `tests/test_map_audit.gd`).
- Aşama 25 bayrakları: `--village invaded|cleared|repairing|repaired` köy durumunu zorlar; `--smoke --village invaded --village-flow` (debug) uygulama içinde Orin diyaloğu + Q1, Tüccar satışı, harita seç + Go akışını sürer ve `GOLEM_FLOW {json}` yazar (device-smoke adım 7). Sekme ikonları: `tools/art/make-all icons` (`make_icons.gd`).
- Aşama 24 bayrakları: düz açılış ana menüyü gösterir (bench/smoke/shot/walkthrough göstermez); `--menu` smoke'ta menüyü zorlar, `--no-menu` atlar, `--open bag|map|quests|codex|skills|pause|settings|saves_save|saves_load` (debug) yükleme bitince pencereyi açar (`tools/art/device-shot x.png "--no-menu --open bag"`). bench_request süreç başına bir kez okunur (Engine meta; Devam/Yükle sahne yeniden yüklemesi için). Smoke kayıtları `user://smoke_saves/`.
- Yükleme ekranı (`render/prewarm.gd`, 23.8): oyun başında opak panel arkasında kamera başlangıç/köy/3 kamp/orman yolunu 3'er kare gezer (parçalar anında kurulur, efektler bir kez oynar, sim duraklı) + `EnemyView.prewarm_looks` (VAT pişirme). `--no-prewarm` kapatır, `--shot` atlar. Saat: `--time H`, `--time-scale K` (0 = dur), debug kaydırıcı + hız (x1/x10/x60/dur).
- `tools/sim-thread-stress [TICKS] [SEED]` (Aşama 23.7, headless): aynı seed + bot girdisi senkron ve iş parçacıklı (`Sim._pre_draw`/`_finish_task`) koşulur; titreşimli kare süreleri, işçi tick'i sürerken kayıt, tick başı tutarlılık; 1800 tickte bir hash ara noktası, sonda hash eşitliği. Çıktı `logs/sim-thread-stress.log`.
- Veri: `src/data/*.json` değişince `tools/sync-data` (Aşama 26'ya dek tek kaynak `src/data`). Dünya golden: `npx tsx tools/dev/world-golden.ts` (TS'te dünya kuralı değişirse; Godot testi aynısını üretmeli).
- Başlatıcı aktivite intent argümanlarını iletmiyor: debug APK'da argüman dosyası `adb shell "run-as com.golemarchitect.godot sh -c 'echo --bench --sec 30 > files/bench_request'"` (`--bench --sec 30 --enemies 64 [--think N]`; `--village repaired|cleared`: köy bayrağı). Başlat: `adb shell am start -n com.golemarchitect.godot/com.godot.game.GodotAppLauncher`, log `adb logcat -s godot`.
- Yeni `class_name` ekleyince önce import (`godot --headless --path godot --import`); `Noise` gibi motor sınıf adlarını kullanma. Sim'de Vector2/3 yok (float32), JS `Math.round` için `I32.js_round`.
- CI `godot-android.yml`: godot/, src/data, docs/golden değişince test + export, imza `android/keystores/test.jks` (yerel export ile aynı anahtar), sürüm `godot-dev-latest`.
