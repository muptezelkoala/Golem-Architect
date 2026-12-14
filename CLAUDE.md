# Golem Architect – çalışma kılavuzu

İzometrik açık dünya hack & slash / RPG. Android (Google Play), yatay, tamamen dokunmatik.
Godot 4.7.2 Mobile (GDScript, statik tip) — `godot/`. PC yok: geliştirme ve test Samsung Galaxy Tab S10 FE üzerinde
(tek hedef cihaz), derleme yerelde (`tools/godot-check --export`) ve GitHub Actions'ta.

TypeScript sürümü Aşama 26'da kapandı: `legacy-ts/` altında donduruldu (etiket `ts-final`), bakım yok, okuma gerekmez.

## Oryantasyon (token disiplini)
- Hikâye, Codex, görev, ilerleme, dünya ve ilişkiler üzerinde çalışmadan önce `docs/design/ORIGINAL_VISION.md` ile `docs/design/CAMPAIGN.md` dosyalarını oku. Güncel kararları uygula, onay bekleyen önerileri ayrı tut.
- Yeni oturum yalnız şunları okur: bu dosya, `docs/STATE.md`, `docs/ROADMAP.md`'nin ilgili satırı (`grep -n "| 27 " docs/ROADMAP.md`).
- Kod yapısı için `docs/CODEMAP.md`'yi oku, dosyayı değil. CODEMAP'i yenile: `node tools/codemap.mjs` (dosya ekleyince/silince).
- Dosyaları tamamen okuma: önce CODEMAP/`grep -n`, 300+ satırlık dosyalarda yalnız ilgili aralığı oku (offset/limit, `sed -n`).
- `docs/GDD.md` tasarım referansı: tamamını okuma; `grep -n "^## " docs/GDD.md` ile başlık bul, yalnız o bölümü oku.
- Ayrıntılar (klasörler, araçlar, bayraklar, ADB, ortam): `docs/DEV.md`. Geçmiş: `docs/PROGRESS.md` (kısa), `docs/archive/` (tam). Eşitlik/taşıma: `docs/PORT_SPEC.md`.
- Read engelli (`.claude/settings.json`): `docs/perf/data/**`, `docs/balance/data/**`, `docs/golden/**`, `docs/archive/**`, `dist/**`,
  `node_modules/**`, `*.apk`, `package-lock.json`, `logs/**`. Araçlar özet satırı basar (ör. `GOLEM_STRESS SUMMARY`); log okumaya gerek kalmasın.
- Komut çıktısını kısa tut: uzun çıktıyı dosyaya yaz, `tail`/`grep` ile özet bak.

## Komutlar
- Ortam: `bash tools/setup-env.sh` (bir kez), her oturumda `source ~/.local/golem-env.sh` (godot, adb, node, jq).
- `tools/godot-check [--export|--install|--bench SEC N]`: import + GUT (goldenlar dahil) + isteğe bağlı APK / cihaza kurulum / dövüş bench'i.
- Tek test: `"$GODOT" --headless --path godot -s addons/gut/gut_cmdln.gd -gdir=res://tests -gselect=<ad> -gexit -glog=1`.
- `tools/device-smoke` (cihazda giriş + pencere + kayıt + köy akışı), `tools/walkthrough [day|night|both]` (gerçek rota FPS),
  `tools/sim-thread-stress [--min M] [SEED]` (tek satır özet + çıkış kodu), `tools/map-audit`, `tools/art/make-all [..]` (varlık üreteçleri),
  `tools/art/device-shot OUT.png "ARGS"` (cihaz ekran görüntüsü).
- Yeni `class_name` ya da `strings.csv` değişince: `"$GODOT" --headless --path godot --import`.

## Windows geliştirme (2026-12-14'ten beri ana ortam; tablet akışı korunur)
- PC: i9-13900K, 32 GB, RTX 4060 Ti 16 GB. Kabuk Git Bash; `bash tools/setup-env.sh` Windows'u algılayıp `tools/setup-env-windows.sh`'ye geçer
  (Godot 4.7.2 + JDK 17 `C:\Tools\`, şablonlar `%APPDATA%\Godot\export_templates`, SDK `%LOCALAPPDATA%\Android\Sdk`, Blender/jq/gh winget).
  Aynı `~/.local/golem-env.sh` üretilir: `GODOT` = console exe (headless), `GODOT_GUI` = pencereli exe.
- Çalışan: `tools/godot-check [--export]`, `tools/sim-thread-stress`, `tools/map-audit`, `tools/art/make-pbr` (Blender 5.3), `tools/assets/fetch.sh`.
  Cihaz araçları (`device-smoke`, `walkthrough`, `device-shot`, `godot-check --install/--bench`) ilk argüman `--device SERIAL` ya da `DEVICE=SERIAL`
  (yoksa tek adb cihazı). Realme 8 (USB, `9LU84XCMTO7XEA4X`, zayıf ikinci cihaz; hedefleri ayrı, `docs/perf/realme8-*.md`): `SMOKE_SLOW=2.5`. `tools/terrain/bake` Windows'ta w64devkit gcc ile (x86'da `-mfma`: tablet çıktısıyla 1 ulp içinde).
- **PC test penceresi (kalıcı, 2026-12-14):** PC'de otomatik test/render/bench/ekran görüntüsü için açılan her Godot penceresi
  ortak başlatıcı `tools/pc-godot` ile açılır: pencereli, sol üstte X=10 Y=30, 640x400, tam ekran yok, ortalanmaz, her zaman üstte değil,
  odak istemez (`--pc-test-window` → NO_FOCUS; Windows yeni pencereyi yine de bir kez öne alabilir). Çıktı çözünürlüğü pencereden bağımsız:
  `--capture-size` (varsayılan 1680x1050) kök viewport'u tam o boyutta çizer; kamera, FOV, HUD, oran ve GPU ölçümü değişmez.
  Yeni PC aracı da Godot'yu yalnız bu başlatıcıyla açar (`pc-shot`, `ground-trial` → `cover-n4`, `n4-compare`, `cover-lineup`). Android ve normal oyun etkilenmez.
- PC görüntüsü: `tools/art/pc-shot OUTDIR [day dusk night]` (gerçek GPU, debug `--capture`; PC FPS cihaz FPS'inin yerine geçmez).
- Blender örneği: `blender -b --factory-startup --python tools/blender/export_glb_example.py -- OUT.glb` (zemin örtüsü Blender'da üretilmez).
- Referanslar: `C:\Users\Caglarium\golem-ref\` (repo dışı); nitelik notu `docs/art/REFS_DARK.md`.

## Temel kurallar
1. **Data-driven:** içerik `godot/data/*.json`'da (tek kaynak); koda gömme. Godot'a özgü sabitler `godot/data/port/`.
2. **Sim/render ayrımı:** sim sabit 30 Hz, yalnız komut tüketir, olay üretir; render sim durumunu salt okur.
   Girdi → komut → `Sim`. Sim'de motor rastgeleliği yasak (seed'li RNG); sim'de Vector2/3 yok, JS yuvarlama `I32.js_round`.
3. **Mobil performans önce:** hedef 60 FPS; az draw call, MultiMesh/pooling, kare bütçeli yükleme, shader ön ısıtma. Her özellikte Düşük/Orta/Yüksek davranışı.
4. **Görsel tarz:** karanlık fantezi (`docs/ART_DIRECTION.md`): düşük ortam ışığı, sis, sınırlı doygunluk, sıcak vurgu yalnız ateşte, golemin mavi enerji çizgileri imza.
   Görsel yön (Aşama 30.5+31): **gerçekçi karanlık fantezi** (Kenshi, Wartales, KCD); stilize/düşük poligon/oyuncak görünüm yok.
   **Varlık kuralı (Aşama 30.5+31):**
   - **Dokular:** CC0 fotogrametri PBR setleri serbest (Poly Haven, ambientCG); hepsi ortak renk düzeltmesinden geçer (`tools/assets/process.py`).
   - **Zemin dolgusu (Aşama 32):** küçük ot tutamları ve küçük yabani bitkiler CC0 fotoğraf tabanlı kartlar; çakıl, küçük taş,
     kök, dal, yaprak CC0 fotogrametri (mobil için sadeleştirilir). Çalı, ağaç ve büyük bitki YALNIZ projeye özgü model.
   - **Karakter, NPC, iskelet, golem, yapı, props, ağaç:** YALNIZ projeye özgü modeller (geometri Claude Code'un, `tools/art/`); dokuları
     kütüphaneden (`godot/assets/materials/`). Ağaçta hazır taban yalnız kullanıcı onayıyla. Arayüz ikonları `tools/art/` betikleriyle.
   - **Lisans:** yalnız CC0 ve CC BY (`CREDITS.md`: kaynak, yazar, lisans, değişiklik). NC/SA/ND, ücretli ve açık depoda tutulamayan dosya yasak.
   - Depoya yalnız oyunda kullanılan küçültülmüş sürüm (1K, zeminde gerekirse 2K). Kaynak adresi + sha256 `tools/assets/sources.json`,
     indirme `tools/assets/fetch.sh` (önbellek git dışı). Ayrıntı `docs/art/MATERIALS.md`.
5. Tek dokunmatik arayüz; klavye/fare yok. Safe-area ve yatay ekran korunur. Ayarlar'daki Arayüz boyutu pencereleri ve HUD'u ölçekler.
6. Oturumda tek aşama. `godot-dev-latest` APK'sı `main`'e her godot/ değişikliğinde CI'da yenilenir (`[apk]`/`[skip apk]` etkisiz); belge commit'leri derleme tetiklemez.
7. Gizli bilgi (imza anahtarı, şifre) repoya girmez; test anahtarı yalnızca `android/keystores/test.jks`.
8. Kayıt şeması (`godot/autoload/save.gd` SCHEMA) değişirse sürüm artar, eski şemalar açılmaya devam eder.
9. Metinler `godot/data/loc/strings.csv`; Türkçe donduruldu: yeni metinler yalnız İngilizce, boş `tr` hücresi İngilizce gösterir.

## Doğrulama politikası v2 (her aşamada varsayılan)
Prompt açıkça daha fazlasını istemedikçe budur. Raporda tek satır: "Doğrulama politikası v2 uygulandı: …".
1. **Madde sonunda:** yalnız ilgili GUT testleri + commit + push (`[skip apk]`). Cihaz testi yok.
2. **Tüm iş bitince bir kez** (bölüm sonlarında değil): `tools/godot-check` (goldenlar dahil), `tools/device-smoke`, `tools/walkthrough` 1 koşu gündüz (ışık/aydınlatma değiştiyse gece de).
   `tools/sim-thread-stress --min 2` yalnız sim/thread kodu değiştiyse, 1 seed.
3. **CI beklenmez:** push et, devam et. Rapora son tam SHA yazılır; CI kontrolü sonraki aşamanın başında yapılır (`gh run list --limit 5 --json headSha,name,status,conclusion`).
4. **Görsel kalite öncelikli:** görsel ayar/deneme turlarında sınır yok; cihazda ekran görüntüsü alıp (`tools/art/device-shot`) sonuç iyi görünene kadar iyileştir.
   Rapora konan görüntü sayısı serbest (`docs/art/stage-N/README.md`), seçim tablosu yok.
5. Rapor: en çok 25 satır, tablo ağırlıklı ("yapıldı / doğrulandı / doğrulanmadı"), sonda kısa "cihazda kontrol et" listesi.

## Rapor formatı
- Kullanıcıya Türkçe, Doğrulama politikası v2 madde 5 (prompt daha kısa sınır verirse o). Uzun açıklama verme.
- APK: `https://github.com/muptezelkoala/Golem-Architect/releases/download/godot-dev-latest/golem-architect-godot.apk`.

## Dosya konumları
- Durum: `docs/STATE.md` (≤ 60 satır). Aşama geçmişi: `docs/PROGRESS.md` (aşama başına ≤ 5 satır). Tam geçmiş: `docs/archive/`.
- İstekler: `docs/ROADMAP.md` (R maddeleri + aşama tablosu). Tasarım: `docs/GDD.md`. Prompt şablonu: `docs/STAGE_TEMPLATE.md`.
- Kod haritası: `docs/CODEMAP.md`. Geliştirici ayrıntısı: `docs/DEV.md`. İmzalama: `docs/ANDROID_SIGNING.md`.
- Perf: `docs/perf/*.md` (özet), `docs/perf/data/*.json` (ham). Golden fikstürler: `docs/golden/` (sabit). Loglar: `logs/` (git dışı).

## Ortam (tablet)
- Galaxy Tab S10 FE. Termux → proot Ubuntu. PC yok.
- ADB kontrol: `adb devices`. Yoksa kullanıcıdan yeni bağlantı portunu iste. Diğer ADB komutları `docs/DEV.md`.

## Oturum kuralları
- Aşama sonunda politika v2 madde 2 doğrulaması, `docs/STATE.md` ve `docs/PROGRESS.md` güncelle, git commit ve push.
- **Ara commit + push zorunlu:** her ana madde (prompttaki numaralı madde / A-B-C bölümü) bitince commit + push, uzun maddede aşama ortasında da. Ortam (Termux) kaybında push edilmemiş iş kaybolur (Aşama 21 spike kaybı). Ara commit'lerde `[skip apk]`.
- **İlerleme kaydı (Aşama 30'dan beri):** her madde bitince commit + push'tan ÖNCE `docs/STATE.md` "Çalışan aşama" bölümünü güncelle:
  aşama no, her madde için durum (bitti / yarım / başlanmadı), yarım maddede nerede kalındığı (1-2 satır), son SHA, sıradaki adım.
  Bağlam/kullanım sınırına yaklaşıldığı uyarısı gelirse yeni maddeye başlama: işi commit + push et, STATE'i güncelle, kısa özet yaz, dur.
- Cihaz ekran görüntüsü yalnız oyun ön plandayken alınır (`device-shot` odak kontrolü); tablet kullanımdaysa görüntü işini ertele.
- Başka uygulamaların verisine, hesaplara, ödemelere, sistem ayarlarına dokunma.
- Silme işlemi yalnızca repo içinde.
