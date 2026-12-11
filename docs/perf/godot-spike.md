# Aşama 21: Godot denemesi (spike) sonuçları

Tarih: 2026-12-10 · Cihaz: Galaxy Tab S10 FE · Ortam: Termux → proot Ubuntu 26.04, Godot 4.7.2 (linux.arm64, yerel; box64 yok), Mobile renderer.
Not: spike commit'i (fbfee53) Termux sıfırlanmasında push edilmeden kayboldu; bu belge kullanıcının aktardığı ölçümlerdir. Ham JSON yok.

## Derleme döngüsü
| Ölçü | Değer |
|---|---|
| Gradle'sız Android export (debug APK) | 12,4 sn |
| Düzenle → export → adb install → başlat döngüsü | ≈ 17 sn |

## Düşman yükü (FPS / %1 low)
| Düşman | TS (Three.js) | Godot-A | Godot-B |
|---|---|---|---|
| 32 | 60,0 / 44,1 | 60,2 / 54,6 | 60,2 / 54,5 |
| 64 | 59,7 / 42,7 | 60,2 / 55,2 | 60,2 / 55,1 |
| 128 | 55,4 / 34,0 | 60,2 / 55,5 | 60,2 / 54,7 |
| 256 | 30,8 / 20,1 | 60,2 / 55,4–55,9 | 60,2 / 53,6–54,0 |

- Takılma (uzun kare) sayısı: TS 2 / 3 / 9 / 146 (32/64/128/256), Godot 0 (tüm konfigürasyonlar).
- Godot vsync sınırında (60,2): gerçek kapasite ölçülmedi. Aşama 22 bench'i vsync kapalı CPU ms / GPU ms ayrı ölçer.
- Varyant A/B tanımı spike koduyla kayboldu. Aşama 22'de "varyant A" = düşman türü başına MultiMeshInstance3D (tek draw/tür) olarak yeniden tanımlandı.

## Sorunlar
- adb bağlantısı export sonrası düşüyordu. Neden: Godot editör ayarı `export/android/shutdown_adb_on_exit = true` (export bitince adb sunucusunu kapatır).
  Çözüm: `false` (`tools/setup-env.sh` yazar).

## Karar
**GO**, varyant A. Taşıma Aşama 22–25 (ROADMAP aşama tablosu), eşitlik Aşama 26.
