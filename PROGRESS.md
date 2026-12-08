# Golem Architect: durum özeti (devir için)

Ayrıntılı adım günlüğü `docs/PROGRESS.md`, tasarım `docs/GDD.md`, çalışma kuralları `CLAUDE.md` içinde.
Son güncelleme: 2026-12-08, son biten adım 2d (köy yerleşimi).

## 1. Tür, platform, teknoloji
- İzometrik açık dünya hack & slash / RPG. Oyuncu taş bir golem; uzuvları (6 yuva) değiştirerek güçlenir.
- Hedef: Android (Google Play), yatay ekran, tamamen dokunmatik. Web sürümü GitHub Pages'te.
- TypeScript + Vite + Three.js (ortografik izometrik kamera) + Capacitor (Android). Motor yok, Three.js elle.
- Simülasyon render'dan ayrı: sabit 30 Hz, komut tabanlı, seed'li RNG (ileride multiplayer için).
- Derleme: GitHub Actions (web her push'ta, APK yalnızca commit mesajında `[apk]` varsa). PC yok, test tablette.

## 2. Klasör yapısı
- `src/sim/` simülasyon (entity, AI, savaş, çarpışma, kamplar, XP); DOM ve Three.js yok.
- `src/render/` görüntüleme: prosedürel golem, efektler, chunk akışı (worker), çevre, su, rüzgar.
- `src/world/` saf mantık: arazi/yükseklik, zemin ağı, dekor yerleşimi.
- `src/game/` oyun akışı, döngü, stres testi. `src/ui/` menüler, HUD. `src/input/` dokunmatik.
- `src/save/` kayıt. `src/data/*.json` tüm içerik (düşman, uzuv, kamp, seviye, dünya, köy, çarpışma).
- `tools/assets/` model hattı (Kenney/KayKit → paletli GLB), `tools/world/` dünya bake.
- `public/models/` işlenmiş modeller. `tests/` headless testler + tarayıcı scriptleri. `android/` Capacitor.

## 3. Çalışan özellikler
- Ana menü, golem ekranı (uzuv takma, nadirlik çerçeveleri), ayarlar (kalite Düşük/Orta/Yüksek, FPS göstergesi, 30 FPS sınırı, dinamik çözünürlük, joystick konumu/boyutu, arayüz düzenleme modu).
- Hareket: sabit tabanlı joystick (ekranda her yönde eşit hız), dodge, temel saldırı, yer sarsıntısı skill'i.
- Savaş: 4 düşman türü (yakın dövüş, telegraph'lı saldırı, menzilli), hasar/kritik/zırh, ölüm ve köyde yeniden doğma sekansı.
- Açık dünya: 300×300 çayır, tepeler, 4 yol, dere, gölet, köprü; chunk yükleme worker'da.
- Statik çarpışma (ağaç, ev, çit, köprü korkuluğu, su, dünya sınırı), düşmanlar engel etrafından dolanır.
- Düşman kampları: fark etme, kovalama, kampa dönme, yeniden doğma (60 sn, temizlenince 30 sn); uzak kamplar uyur.
- XP ve seviye (en çok 30): seviye farkına göre XP, seviye atlayınca stat artışı + can dolması + efekt, XP barı.
- Kayıt (localStorage, sürümlü JSON): seviye, XP, uzuvlar, konum, köy durumu. Köye girince, menüye dönünce, arka plana geçince otomatik.
- Başlangıç köyü: 6 ev, pazar, kuyu, fenerler; temiz ve harabe görünümü (şimdilik ayarlardan test anahtarıyla).
- Stres testi (geçici menü butonu): bot rotası, FPS/kare süresi raporu, darboğaz tahmini.

## 4. Yarım kalan / geçici özellikler
- Skill butonlarından yalnız yer sarsıntısı çalışıyor; diğer 3 buton kilitli yer tutucu (skill sistemi 5. aşama).
- Golem ekranındaki stat tablosu seviye bonuslarını göstermiyor (yalnız uzuvlar).
- Uzuvlar sabit bir listeden; drop, envanter, para, tüccar yok (6. aşama).
- Köy harabe→temiz dönüşümü oyun içinde tetiklenmiyor; "Köy görünümü (test)" anahtarı geçici (4. aşamada onarım).
- NPC, diyalog, görev, harita, boss, ses/müzik yok.
- Köy "güvenli bölge" değil: düşman kuralı henüz yok (4a).
- Stres testi butonu ve geliştirme URL parametreleri (`?lvl=`, `?xp=`, `?pos=`) geçici.

## 5. Bilinen hatalar ve performans
- Tab S10 FE (ana cihaz): Orta kalitede 60 FPS, köyde ~55 draw call, ~37–40k üçgen.
- Realme 8 (zayıf cihaz), Düşük kalite: hedef ort ≥45 / min ≥30 FPS. Son ölçüm 54,0 ort / 42,6 min (geçti), ama çarpışma eklendikten sonraki bir ölçümde 41,3 / 20,0 (kaldı). Sonrasında düşük poligon düşman, daha az dekor, görüş dışı düşmanı çizmeme eklendi; yeni sürümle ölçüm bekleniyor.
- Realme 8'de darboğaz GPU üçgen sayısı (çözünürlük değil) ve ~%3 takılma (chunk yükleme ile çakışma). Plan: `docs/PERF_PLAN.md`.
- Denge: seviye 1 golem 6 kişilik kampa girince birkaç saniyede ölüyor.
- Köyün kameraya yakın evleri arkalarındaki pazarı kısmen örtüyor (çatı saydamlaştırma yok).
- Realme 8'de kenar pürüzü (Düşük çözünürlük çarpanı 0,7), cihazda tekrar bakılacak.
- JS paketi ~850 KB (gzip ~230 KB), henüz bölünmedi.
- Dinamik çözünürlükte siyah kare (resize çizimden sonra) düzeltildi; resize yine 13–30 ms sürüyor, ayrık basamak + 2,5 sn bekleme ile seyrek. Realme 8'de doğrulanmadı.

## 6. Grafik / asset durumu
- Tarz: aydınlık, pastel, low-poly; bulut gölgeleri, rüzgarda sallanan çimen/ağaç, gölet shader'ı.
- Golem: tamamen kodla üretiliyor (prosedürel taşlar, nadirlik parıltısı). Kalıcı tasarım, placeholder değil.
- Düşmanlar: KayKit Skeletons (CC0), animasyonlu; Düşük kalite için düşük poligon sürümleri.
- Doğa: Kenney Nature Kit; köy: Kenney Fantasy Town Kit (CC0). Hepsi palete boyanıp vertex rengine pişiriliyor.
- Harabe köy varyantları hattın içinde Kenney parçalarından birleştiriliyor (kırık duvar, eksik çatı, yosun).
- Yazı tipi Cinzel (OFL). Kaynaklar `CREDITS.md`.
- Placeholder sayılabilecekler: arayüz ikonları ve skill ikonları basit, ses hiç yok, NPC/boss modeli yok,
  düşmanların hepsi iskelet ailesinden (bölgeye özel yaratık yok).

## 7. Sonraki 5 iş
1. Kullanıcı cihaz testi: 2d köy düzeni ve harabe görünümü; Realme 8 + Tab S10 FE stres ölçümü bu sürümle.
2. Denge: ilk kampların zorluğu ve ilk seviyelerin hızı (`camps.json`, `levels.json`, `enemies.json`).
3. 4a: köy güvenli bölge, NPC'ler, ünlem işaretleri (ya da kullanıcı seçerse 2e ortam canlıları + ses, 2f dokunarak hedefleme).
4. 4b–4c: diyalog ve görev sistemi; köy onarımının görev/kamp temizliğiyle tetiklenmesi (test anahtarını kaldır).
5. Zayıf cihaz performansı: chunk yükleme takılması ve üçgen bütçesi (`docs/PERF_PLAN.md` sırasıyla).
