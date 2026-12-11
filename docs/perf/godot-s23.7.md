# Godot Aşama 23.7: S3 ışık kurguları × 64 düşman (karışık görünümler, savaş + yetenek efektleri)

Galaxy Tab S10 FE, Mobile renderer, Orta kalite, VAT düşman görünümü, sim iş parçacığı açık, 45 sn/faz
(vsync açık: FPS/%1 low; vsync kapalı: CPU/GPU ms). Bench: golem dairede yürür, saldırı + 4 yetenek sırayla,
64 serbest düşman (Soldier/Rogue/Brute/Acolyte, her biri V1–V3 seed'li karışık = 12 VAT MultiMesh).
Ham veri: `docs/perf/data/godot-bench-2026-12-11-18{16,18,20}-s23.7-L{1,2,3}-n64.json`.

| Işık | FPS | %1 low | takılma | sim ms/adım (işçi) | AI ms/adım | CPU görünüm ms | CPU render ms | GPU ms | draw | üçgen/kare | nokta ışık (ort.) | parçacık ort. / en çok | bellek statik / video MB |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| L1 ay + meşale | 59,9 | 49,4 | 0 | 3,73 | 0,72 | 6,4 | 0,80 | 9,9 | 188 | 391k | 6,0 | 224 / 1148 | 81,4 / 83,6 |
| L2 sisli alacakaranlık | 59,9 | 54,6 | 0 | 3,74 | 0,70 | 6,4 | 0,77 | 9,3 | 190 | 392k | 1,9 | 241 / 1172 | 81,8 / 83,9 |
| L3 karanlık gece | 59,9 | 47,1 | 0 | 3,79 | 0,75 | 6,6 | 0,69 | 9,7 | 154 | 199k | 6,0 | 217 / 1149 | 81,7 / 73,9 |

Hedef (ort. ≥ 58, %1 low ≥ 45): üç kurgu da geçti; ışık/parçacık/kart kesintisi gerekmedi.

**23.6 S3 tabanına göre** (aynı bench, 64 düşman, 4 tür = 4 MultiMesh: 60,0 / 60,0, GPU 9,1 ms, 154 draw, 353k):
- Düşman görünümleri 4 → 12 MultiMesh: +8 draw (gölge geçişiyle en çok +16).
- Işık havuzu + zemin parıltısı (1 MultiMesh) + VFX (2 MultiMesh) + kamp ateşi/meşale modelleri: L1/L2'de toplam +34–36 draw.
- L3'te güneş gölgesi kapalı (gece), bu yüzden draw ve üçgen düşük.
- %1 low 60 → 47–55: düşüş nokta ışıklarından gelir (L1/L3 6 ışık, L2 ~2 ışık; L2 en iyi). GPU +0,2–0,8 ms.
- Parçacık: ortalama ~230 canlı, yetenek patlamalarında ~1150 (Orta kapasite 768 + 640 halka). CPU yalnız doğumda yazar.
- Bellek: video belleği +4–14 MB (12 VAT dokusu + VFX atlas 512²).
