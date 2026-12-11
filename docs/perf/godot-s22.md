# Aşama 22: Godot oyun içi bench (Tab S10 FE)

Ham: `docs/perf/data/godot-bench-2026-12-11-0137.json` (`tools/godot-check --bench 30`). Godot 4.7.2 Mobile, Orta, gerçek dünya (300×300, 4451 dekor) + golem (daire rotası) + 32 yer tutucu düşman (varyant A: tür başına MultiMesh), kamplar kapalı. Faz başına 30 sn, 1 koşu.

| Ölçü | vsync açık | vsync "kapalı" |
|---|---|---|
| FPS / %1 low | 60.0 / 60.0 | 60.0 / 60.0 |
| Takılma (>50 ms) | 0 | 0 |
| CPU kare (sim + görünüm + render) ms | 2.87 | 2.89 |
| · sim (kare başına) / tick ms | 1.21 / 2.32 | 1.24 / 2.37 |
| · görünüm senkronu / render CPU ms | 0.85 / 0.81 | 0.85 / 0.8 |
| GPU ms | 2.89 | 2.96 |
| Draw call / üçgen | 40.9 / 23013 | 40.8 / 22924 |

Bellek: statik 56.5 MB, video 56.5 MB, nesne 7647. APK 28 MB (debug).

Notlar
- Android'de `window_set_vsync_mode(DISABLED)` uygulanmıyor (etkin mod 1 = açık): "kapalı" faz da 60'ta. Kapasite CPU ms + GPU ms ile okunur: ≈ 3 ms + 3 ms → 16,7 ms bütçenin ~%18'i.
- Debug düşman yükü sahnesi (`--enemy-bench`, yalnız debug APK): 32 / 64 / 128 / 256 düşman → 60,1 / 60,0 / 60,0 / 60,0 FPS, %1 low 60.
- `TIME_PROCESS` (motor) 22–24 ms gösteriyor: Android'de vsync beklemesini içeriyor, CPU ölçüsü olarak kullanılmadı.
- Döngü: export 15 sn + kurulum ≈ 18 sn (export → çalışan uygulama). Dünya kurulumu cihazda 660 ms.
- TS karşılaştırma (Aşama 20 bench:quick, Orta, 32 düşman): 60,0 / %1 low 44,8, 172 draw, 220k üçgen.
