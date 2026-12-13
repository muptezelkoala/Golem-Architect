# Geliştirici ayrıntıları (Godot)

## Klasörler
- `godot/` oyun (Godot 4.7.2 Mobile, GDScript statik tip). `sim/` saf simülasyon (30 Hz, komutlar, seed'li RNG, Node yok), `render/` görünüm,
  `ui/` dokunmatik arayüz ve pencereler, `autoload/` Data/Loc/Save/Sim/Settings, `debug/` problar ve botlar, `bench/`, `tests/` GUT.
- `godot/data/*.json` içerik (tek kaynak), `godot/data/port/` Godot'a özgü sabitler ve bayraklar, `godot/data/loc/strings.csv` metinler.
- `tools/` betikler (godot-check, device-smoke, walkthrough, sim-thread-stress, map-audit, art/ üreteçler, codemap.mjs).
- `legacy-ts/`: dondurulmuş TypeScript sürümü (etiket `ts-final`; kaynak, testler, TS araçları, Capacitor android, TS iş akışları `legacy-ts/workflows/` (etkin değil), Phosphor lisansı). Bakım yok.

## ADB (tablet)
- Girdi: `adb shell input tap X Y | swipe | text | keyevent`. UI ağacı: `adb shell uiautomator dump /sdcard/ui.xml`.
- APK: `adb install -r`, başlat `adb shell monkey -p PAKET 1`, log `adb logcat -d`.
- Ekran görüntüsü (yalnız hata teşhisi): `adb exec-out screencap -p > /tmp/s.png`.

## Ortam kurulumu (Termux sıfırlanınca)
- Tek komut: `bash tools/setup-env.sh` (tekrar çalıştırmak güvenli), sonra `source ~/.local/golem-env.sh`. Hepsi `~/.local` altında:
  Node 24 (`node24/`, yalnız `tools/codemap.mjs` ve JSON düzenleme), jq, JDK 17 Temurin (`jdk17/`), Godot 4.7.2 linux.arm64 (`godot/godot`, `bin/godot`) + Android export şablonları
  (`share/godot/export_templates/4.7.2.stable/`), Android SDK (`android-sdk/`: cmdline-tools, platform-tools, build-tools 35.0.1, android-35).
- Google'ın adb/aapt ikilileri x86_64: adb arm64 Ubuntu paketinden `apt-get download` + `dpkg-deb -x` ile `debroot/`'a açılır, `bin/adb` sarmalayıcı
  (`LD_LIBRARY_PATH`), `android-sdk/platform-tools/adb` ona bağlanır. box64 gerekmez. unzip yoksa aynı yolla açılır.
- İmza (Aşama 23): yerel export da CI gibi depodaki test anahtarıyla (`android/keystores/test.jks`, test/golemtest); yerel ↔ CI APK geçişinde uninstall gerekmez (bir kez: eski debug.keystore imzalı paket varsa `adb uninstall com.golemarchitect.godot`). Editör ayarı `~/.config/godot/editor_settings-4.7.tres`: SDK/JDK/keystore yolları, `shutdown_adb_on_exit = false`
  (true iken her export sonunda adb sunucusu kapanıyordu → Aşama 21'deki adb düşmeleri).
- adb: `adb devices`; yeni kurulumda anahtar yeni olduğundan kablosuz hata ayıklamada yeniden eşleştirme gerekebilir (`adb pair IP:PORT KOD`, sonra `adb connect IP:PORT`).

## Godot araçları
- `tools/godot-check`: import + GUT testleri (goldenlar `docs/golden/` sabit fikstürlerle); `--export` (debug APK `godot/build/`), `--install` (+ adb kurulum/başlatma; imza farkında eskisini kaldırır), `--bench SEC N[,N…]` (+ oyun içi dövüş bench'i: golem tur atar, Vur + skill'ler, N AI düşman sabit tutulur, golem ölmez; dikey senk. açık FPS/%1 low, kapalı CPU/GPU ms + sistem başına sim ms/adım → `docs/perf/data/godot-bench-<tarih>-n<N>.json`, sonuç cihazdaki `files/bench.json`'dan okunur), `--bench-only` (kurulum yok). Ek argüman: `BENCH_EXTRA="--think 2"` (kademeli AI), `BENCH_TAG=x`. Çıktı kısa, tam log `logs/godot-*.log`.
- `tools/device-smoke [--no-install]`: debug APK'yı kurar, `--smoke` ile başlatır; uygulama 0,5 sn'de bir `GOLEM_SMOKE {json}` (golem konumu, atılma sayısı, dokunma sayaçları, kontrol dikdörtgenleri ekran pikselinde) yazar; Aşama 23: prob golemi Batı Kampı'nın 20 u güneyine koyar; betik joystick'i kamp yönüne 2,5 sn tutar (`input motionevent`), Vur'a 6 kez ve Yer Vuruşu'na dokunur; kontrolleri (görünür, ekranda), hareketi (> 1 u), Vur/skill sayaçlarını, düşmana en az bir hasar olayını ve düşman HP toplamının düştüğünü doğrular. Tablet uygulamaları serbest pencerede (pop-up) açabiliyor: pencere kökeni `dumpsys window` `mAppBounds`'tan okunur (Godot 0,0 bildirir).
- Aşama 23.7: device-smoke ayrıca 16 Vur dokunuşu yapar; öldürme ≥ 1, loot bildirimi (`GOLEM_LOOT` logcat) ≥ 1, envanter artışı ve yerde 0 yığın doğrulanır.
- Aşama 23.8: device-smoke ayrıca Vur'u 3 sn basılı tutar (≥ 3 vuruş) ve Atıl'ı bekleme + 1,2 sn basılı tutar (≥ 2 atılma; prob `dashes`).
- `tools/walkthrough [--no-install] [day|night|both]` (Aşama 23.8; görsel aşamalarda zorunlu): yeni oyun başlangıcından sabit rota (köprü → kuzey yolu → harabe köy → güney yolu → GB kampı → batı orman yolu git-gel → batı kampı → orman → doğu kampı → dönüş; ~110 sn, kamplarda dövüş, golem ölmez), `--time 12|0 --time-scale 0`. Ölçüm yükleme ekranından sonra başlar: ort. FPS, %1 low, p50/p90/p99, >50/>100 ms, ilk 30 sn, en kötü 10 kare (bacak, konum), bacak başına FPS/GPU/draw/gölge draw, CPU ana/sim, takılma bölmesi (`prev` = önceki karenin ana iş/sim süresi, olay türleri), en ağır noktada A/B tanı (gölge/dekor/glow/VFX/sis kapalı). Çıktı `docs/perf/data/godot-walk-<tarih>-<day|night>.json`. Rota mantığı headless da koşar: `godot --headless --path godot -- --walkthrough --time 12 --time-scale 0` (GPU 0).
- `tools/map-audit` (Aşama 23.8, headless): bölge (köy, kamplar, yol, nehir kıyısı, yaban) × zemin katmanı oranı × model sayısı; sorun = zemin dışı katman, prosedürel yedek, aile dışı model → `logs/map-audit.md` (`debug/map_audit.gd`, test `tests/test_map_audit.gd`).
- Aşama 25 bayrakları: `--village invaded|cleared|repairing|repaired` köy durumunu zorlar; `--smoke --village invaded --village-flow` (debug) uygulama içinde Orin diyaloğu + Q1, Tüccar satışı, harita seç + Go akışını sürer ve `GOLEM_FLOW {json}` yazar (device-smoke adım 7). Sekme ikonları: `tools/art/make-all icons` (`make_icons.gd`).
- Aşama 24 bayrakları: düz açılış ana menüyü gösterir (bench/smoke/shot/walkthrough göstermez); `--menu` smoke'ta menüyü zorlar, `--no-menu` atlar, `--open bag|map|quests|codex|skills|pause|settings|saves_save|saves_load` (debug) yükleme bitince pencereyi açar (`tools/art/device-shot x.png "--no-menu --open bag"`); Aşama 30: `--open ui_edit[:öğe]` arayüz düzenleyicisini açar. `device-shot` oyun ön planda değilse görüntüyü kaydetmez (çıkış 3). bench_request süreç başına bir kez okunur (Engine meta; Devam/Yükle sahne yeniden yüklemesi için). Smoke kayıtları `user://smoke_saves/`.
- Aşama 30.5+31: `--material-sheet library|biomes` (kütüphane malzemeleri / biyom karoları, kendi kamerası), walkthrough `--soak SEC`
  (`WALK_EXTRA="--soak 600" WALK_WAIT=800 tools/walkthrough day`: tur tekrarı, dakika başı FPS), `tools/art/stage-shots OUT TAG [day night dusk]`
  (sabit önce/sonra seti; var olanı atlar, `SHOTS_FORCE=1`), `tools/art/img.gd -- stats IN x0 y0 x1 y1` (lüma yüzdelikleri + ortalama renk +
  histogram; referans karşılaştırması). Renderer denemesi: `user://renderer.cfg` (`application/config/project_settings_override`) içine
  `[rendering] renderer/rendering_method.mobile="forward_plus"` yaz (`adb shell run-as com.golemarchitect.godot`), silince Mobile. Diag: `nolut`, `norefl`, `nossao`, `noprobe`, `nolocalsh`, `nomist`, `nolite`, `agx|aces`. Aşama 31.1: `--quality 0|1|2` (bench/shot kademesi), `tools/art/ref-stats FRAME..` (ref1 ölçümü; `~/golem-ref/`, repo dışı), stage-shots `SHOT_PLACES` (+ `ref` geniş açı).
  Malzeme hattı: `tools/assets/fetch.sh` + Blender `process.py` (`docs/art/MATERIALS.md`).
- Yükleme ekranı (`render/prewarm.gd`, 23.8): oyun başında opak panel arkasında kamera başlangıç/köy/3 kamp/orman yolunu 3'er kare gezer (parçalar anında kurulur, efektler bir kez oynar, sim duraklı) + `EnemyView.prewarm_looks` (VAT pişirme). `--no-prewarm` kapatır, `--shot` atlar. Saat: `--time H`, `--time-scale K` (0 = dur), debug kaydırıcı + hız (x1/x10/x60/dur).
- `tools/sim-thread-stress [TICKS] [SEED]` veya `--min M [SEED]` (Aşama 23.7, 26'da özet): aynı seed + bot girdisi senkron ve iş parçacıklı (`Sim._pre_draw`/`_finish_task`) koşulur; titreşimli kare süreleri, işçi tick'i sürerken kayıt, tick başı tutarlılık; 1800 tickte bir hash ara noktası. Son satır `GOLEM_STRESS SUMMARY seed S ticks T hash equal|DIFFERENT errors N time S s`, çıkış kodu 0/1 (log okumaya gerek yok); tam çıktı `logs/sim-thread-stress-<seed>.log`.
- Eşitlik botu (Aşama 26): `debug/play_bot.gd` (TS ideal botunun taşıması), `tests/test_bot_parity.gd` seed 1/2 `docs/golden/bot-ideal.json` ile bit düzeyinde.
- Veri: `godot/data/*.json` tek kaynak (Aşama 26'dan beri; `data/port/` Godot'a özgü sabitler). `docs/golden/*.json` TS'ten üretilmiş sabit fikstürlerdir, yeniden üretilmez (üreteçler `legacy-ts/tools/dev/`).
- Başlatıcı aktivite intent argümanlarını iletmiyor: debug APK'da argüman dosyası `adb shell "run-as com.golemarchitect.godot sh -c 'echo --bench --sec 30 > files/bench_request'"` (`--bench --sec 30 --enemies 64 [--think N]`; `--village repaired|cleared`: köy bayrağı). Başlat: `adb shell am start -n com.golemarchitect.godot/com.godot.game.GodotAppLauncher`, log `adb logcat -s godot`.
- Yeni `class_name` ekleyince önce import (`godot --headless --path godot --import`); `Noise` gibi motor sınıf adlarını kullanma. Sim'de Vector2/3 yok (float32), JS `Math.round` için `I32.js_round`.
- CI `godot-android.yml`: `main`'e her push'ta godot/ veya docs/golden değiştiyse test + export, imza `android/keystores/test.jks` (yerel export ile aynı anahtar), `godot-dev-latest` sürümü her seferinde yenilenir (commit mesajındaki `[apk]`/`[skip apk]` buna etki etmez; yalnız belge commit'lerinde derleme atlanır çünkü yol filtresi tetiklemez).
- CODEMAP: `node tools/codemap.mjs` (dosya ekleyince/silince).
