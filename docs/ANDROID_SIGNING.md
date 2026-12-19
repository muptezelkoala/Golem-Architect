# ▶ Play'e yüklenecek imzalı AAB — tek komut (Git Bash, repo kökünde)

```bash
read -rsp "Upload key şifresi: " GOLEM_UPLOAD_KEYSTORE_PASSWORD; echo; export GOLEM_UPLOAD_KEYSTORE_PASSWORD GOLEM_UPLOAD_KEYSTORE="C:/Users/kemik/golem-keys/golem-upload.jks" GOLEM_UPLOAD_KEY_ALIAS=upload; bash tools/android-aab; unset GOLEM_UPLOAD_KEYSTORE_PASSWORD
```

- Şifre yalnız o kabukta, ekrana yazılmadan okunur; hiçbir dosyaya yazılmaz. Anahtar yoksa önce aşağıdaki §1.
- Çıktı: `godot/build/golem-architect-godot.aab` (son satırlarda `signed: upload key` yazmalı). Sürüm: versionCode 1, versionName 0.1.0
  (`godot/export_presets.cfg`, preset "Android Play"; sonraki her Play yüklemesinde `version/code` +1).

# Android imzalama ve Google Play paketleme (Görev 20c)

İki derleme yolu var:

| Yol | Araç | Biçim | İmza | Nereye |
|---|---|---|---|---|
| Sideload | `tools/godot-check --export`, CI `godot-android.yml` → `godot-dev-latest` | APK (gradle'sız, preset "Android Debug") | herkese açık TEST anahtarı `android/keystores/test.jks` | tablet / Realme |
| Play | `tools/android-aab`, CI `godot-aab.yml` (elle çalıştırma ya da `v*` etiketi) | AAB (gradle, preset "Android Play") | **upload key** (senin anahtarın) | Play Console |

Google Play "Play App Signing" kullanır: Play'e yüklenen AAB'yi senin **upload key**'in imzalar,
kullanıcıya giden asıl uygulama anahtarını Google saklar. Upload key kaybolursa Play Console'dan
sıfırlatılabilir, yine de yedekle. Anahtar ve şifre **asla repoya girmez** (`*.jks` `.gitignore`'da; yalnız test.jks istisna).

## Paket yapısı (Play Asset Delivery)
- Godot 4.7.2'nin gradle şablonu AAB'de dışa aktarılan tüm proje dosyalarını (res://, frontier arazi paketleri dahil)
  yerleşik **install-time asset pack** modülüne `assetPackInstallTime` koyar ([godotengine/godot#106152](https://github.com/godotengine/godot/pull/106152)).
  Temel modülde yalnız kod ve yerel kütüphaneler kalır. Install-time paketler kurulumda uygulamanın assets'ine eklenir,
  bu yüzden oyun kodu (TilePack/TileStore `res://data/worlds/frontier/...`) değişmeden okur.
- Asset pack'teki dosyalar sıkıştırmasız saklanır (`Store`), parça okuma (`seek`) hızlı kalır.
- Boyutlar (Görev 20c, bundletool get-size, indirme, en çok): temel ~28 MB, asset pack ~300 MB, toplam ~330 MB.
  Play sınırları: temel ≤ 200 MB, asset pack başına ≤ 1,5 GB, install-time toplam ≤ 4 GB.
- SDK: targetSdk 36 (Play: 31 Ağustos 2026'dan itibaren yeni uygulama ve güncellemeler API 36 hedefler), minSdk 24.
  Gradle şablonu Android SDK platform 36 + build-tools 36.1.0 ister; `tools/android-aab` eksikse kurar.

## 1. Upload key oluştur (bir kez, kendi bilgisayarında)
JDK 17'nin `keytool`'u ile (Windows'ta `C:\Tools\jdk17\bin\keytool.exe`). Dosyayı repo klasörünün **dışında** tut:

```powershell
keytool -genkeypair -v -keystore "$env:USERPROFILE\golem-keys\golem-upload.jks" -storetype PKCS12 -alias upload -keyalg RSA -keysize 4096 -validity 10000 -dname "CN=Golem Architect, O=Golem Architect"
```

- Önce `golem-keys` klasörünü oluştur (`mkdir "$env:USERPROFILE\golem-keys"`). keytool şifreyi sorar: güçlü bir şifre seç
  ve şifre yöneticisine kaydet (PKCS12'de anahtar şifresi = depo şifresi).
- Yedek: `.jks` dosyasını şifreli bir yere (ör. şifreli bulut klasörü), şifreyi **ayrı** bir yere koy.
- Parmak izi (Play Console'da upload key'i doğrulamak için):
  `keytool -list -v -keystore "$env:USERPROFILE\golem-keys\golem-upload.jks" -alias upload`

## 2. Yerelde imzalı AAB
Ortam değişkenleri (yalnız o oturum için; dosyaya yazma):

```powershell
$env:GOLEM_UPLOAD_KEYSTORE = "$env:USERPROFILE\golem-keys\golem-upload.jks"; $env:GOLEM_UPLOAD_KEY_ALIAS = "upload"; $env:GOLEM_UPLOAD_KEYSTORE_PASSWORD = Read-Host "Upload key şifresi"
```

```powershell
bash tools/android-aab
```

- Çıktı: `godot/build/golem-architect-godot.aab` ve bir `GOLEM_AAB SUMMARY` satırı (modül boyutları).
- Araç bu değişkenleri Godot'nun kendi değişkenlerine çevirir: `GODOT_ANDROID_KEYSTORE_RELEASE_PATH`,
  `GODOT_ANDROID_KEYSTORE_RELEASE_USER`, `GODOT_ANDROID_KEYSTORE_RELEASE_PASSWORD`. Şifre `export_presets.cfg`'ye yazılmaz.
- Değişkenler yoksa AAB TEST anahtarıyla imzalanır: bundletool denemesi için uygun, **Play'e yüklenemez**.
- bundletool: [google/bundletool](https://github.com/google/bundletool/releases) `bundletool-all-*.jar` → `C:\Tools\bundletool\bundletool.jar`
  (ya da `BUNDLETOOL=...`). Yerel kurulum denemesi (cihaz bağlıyken):
  `java -jar C:\Tools\bundletool\bundletool.jar install-apks --apks=godot/build/golem-architect-godot.apks`
  (`--local-testing` ile üretilir; asset pack'ler Play olmadan kurulur).

## 3. CI'da imzalı AAB (GitHub Secrets)
1. Anahtarı base64'e çevir (kendi bilgisayarında; çıktı dosyasını sonra sil):
   ```powershell
   [Convert]::ToBase64String([IO.File]::ReadAllBytes("$env:USERPROFILE\golem-keys\golem-upload.jks")) | Set-Content -Encoding ascii "$env:USERPROFILE\golem-keys\upload.b64"
   ```
2. GitHub → repo → **Settings** → **Secrets and variables** → **Actions** → **New repository secret**, üç secret:
   - `ANDROID_UPLOAD_KEYSTORE_B64`: `upload.b64` dosyasının içeriği (tek satır)
   - `ANDROID_UPLOAD_KEYSTORE_PASSWORD`: upload key şifresi
   - `ANDROID_UPLOAD_KEY_ALIAS`: `upload`
3. `upload.b64` dosyasını sil.
4. Derleme: **Actions** → **Godot Play AAB** → **Run workflow**, ya da `v0.22.0` gibi bir etiket push'la.
   Çıktı: çalışmanın **Artifacts** bölümünde `golem-architect-godot-aab-N` (log'da bundletool modül boyutları).

## 4. Play Console
- İlk yüklemede **Play App Signing**'i kabul et (Google'ın ürettiği uygulama anahtarı önerilir), AAB'yi yükle.
- Her yeni yüklemede `export_presets.cfg` → preset "Android Play" `version/code` artmalı (Play aynı kodu reddeder).

## Notlar
- Sideload APK (test anahtarı) ile Play sürümü farklı imzalı: aynı cihazda geçişte uygulamayı bir kez kaldır.
- Eski "Keystore Oluştur" iş akışı (anahtarı GitHub'da üretme) kaldırıldı: anahtar yalnız kendi bilgisayarında üretilir.
