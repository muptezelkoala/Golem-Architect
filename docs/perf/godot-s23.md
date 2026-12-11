# Godot Aşama 23 — dövüş benchmark'ı (Galaxy Tab S10 FE)

Koşul: debug APK, Orta, gerçek dünya (Batı Kampı çevresi), golem 9 u yarıçaplı tur + Vur + 4 skill (Sv 15), N AI düşman (tür karışık, kampsız, ölen yenilenir).
30 sn dikey senk. açık (FPS, %1 low, draw, üçgen) + 30 sn kapalı (CPU/GPU ms, sim ms/adım; profil sistem başına). 1 koşu. Ham: `docs/perf/data/godot-bench-2026-12-11-0958-n*.json`.

| N | FPS | %1 low | sim ms/adım | AI ms/adım | sim ms/kare | GPU ms | draw | üçgen |
|---|---|---|---|---|---|---|---|---|
| 32 | 60,1 | 56,8 | 2,61 | 0,59 | 1,30 | 3,19 | 122 | 28k |
| 64 | 60,1 | 59,6 | 4,35 | 0,98 | 2,18 | 3,24 | 134 | 34k |
| 128 | 60,0 | 51,1 | 7,35 | 1,57 | 3,68 | 3,13 | 154 | 43k |

Bütçe "64 aktifte sim+AI ≤ 4 ms": adım başına 4,35 ms (+0,35), kare başına 2,18 ms (sim 30 Hz, kare 60 Hz). Profil önce (64, ms/adım): ilk ölçüm 12,0 — zemin y'si 7,1 (her hareket eden varlıkta tam arazi örneği), ayırma O(n²) nesne alanı okuma 2,0, mermi başına entities.values() 1,0.
Düzeltmeler (golden değişmedi): zemin y 1 u ızgara önbelleği (port `groundGrid`, y yalnız çizim) 7,1 → 0,34; ayırma paketli dizi (aynı çift sırası) 2,0 → 0,76; mermi hedefi takım listesi + eksen ön testi 1,0 → 0,27; lastSafe varlık alanında 0,84 → 0,72.
Kademeli AI (`ai.thinkTicks` 2, bayrak) yalnız 0,2 ms kazandırdı (`-think2-n64`): varsayılan 1 (TS) kaldı. Kalan maliyet dağınık (AI 0,98, ayırma 0,76, çarpışma 0,72, combat 0,36, zemin 0,34). Uzamsal ızgara yoğun sürüde (64 düşman golemin çevresinde) çift sayısını düşürmüyor; ertelendi.
