# Android imzalama anahtarı (PC'siz, sadece tablet + GitHub)

Play Store'a yüklenen her AAB bir **upload key** ile imzalanır. Bu anahtarı
GitHub Actions üzerinde ürettirip şifreli olarak GitHub Secrets'ta tutuyoruz.
Google Play "Play App Signing" kullandığı için asıl uygulama anahtarını Google
saklar. Upload key kaybolursa Play Console'dan sıfırlatabilirsin, yine de yedeğini al.

Secret'lar ayarlanana kadar APK'lar herkese açık **TEST** anahtarıyla imzalanır
(`android/keystores/test.jks`). Bu APK'lar tablete kurulur ve üst üste güncellenir,
ama Play Store'a yüklenemez.

> Not: Test anahtarından gerçek anahtara geçtiğinde tabletteki uygulamayı **bir kez
> kaldırıp** yeni APK'yı kurman gerekir (imza değiştiği için).

## Adım 1: Şifreni belirle ve secret olarak ekle
1. GitHub'da repo → **Settings** → **Secrets and variables** → **Actions**.
2. **New repository secret**:
   - Name: `ANDROID_KEYSTORE_PASSWORD`
   - Secret: en az 8 karakterlik güçlü bir şifre (bir şifre yöneticisine de kaydet!).

## Adım 2: Anahtarı GitHub'a ürettir
1. Repo → **Actions** → soldan **"Keystore Oluştur (tek seferlik)"**.
2. **Run workflow** → `confirm` alanına `EVET` yaz → **Run workflow**.
3. İş bitince (≈1 dk) çalışmaya tıkla, en altta **Artifacts** bölümünden
   `upload-keystore-encrypted` dosyasını indir.

## Adım 3: Şifreli anahtarı secret olarak ekle
1. Tablette **Dosyalarım** → İndirilenler → zip'e dokun → **Çıkart**.
2. `ANDROID_KEYSTORE_ENC.txt` dosyasını bir metin düzenleyicide aç → **Tümünü seç** → **Kopyala**.
3. GitHub → Settings → Secrets and variables → Actions → **New repository secret**:
   - Name: `ANDROID_KEYSTORE_ENC`
   - Secret: kopyaladığın metin (tek uzun satır).

## Adım 4: Yedek
- `ANDROID_KEYSTORE_ENC.txt` dosyasını Google Drive vb. bir yere yedekle.
  Şifren olmadan işe yaramaz; şifreyi **ayrı** bir yerde (şifre yöneticisi) sakla.
- Tabletteki indirilen zip ve txt'yi sonra silebilirsin.

## Sonrası
- Her push'ta APK artık upload key ile imzalanır (Actions log'unda "İmza: upload key").
- Play Store için AAB: `v0.1.0` gibi bir tag at **veya** Actions → Android →
  Run workflow → "Play Store AAB de üret" kutusunu işaretle.
