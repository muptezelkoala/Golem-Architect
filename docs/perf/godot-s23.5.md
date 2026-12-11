# Godot Aşama 23.5 — sanat yönü + düşman çizimi ölçümü (Galaxy Tab S10 FE, tam ekran)

Koşul: debug APK, Orta (MSAA kapalı, 3B ölçek 0,75, arazi detay 0, gölge tek bölme 2048), tema A, dövüş bench'i (s23 ile aynı), **tam ekran** (`am task resize`; s23 pencere modundaydı, kıyaslanamaz). 20 sn dikey senk. açık + 20 sn kapalı, 1 koşu. Ham: `docs/perf/data/godot-bench-2026-12-11-*-m2-*.json`.

| Yöntem (model) | N | FPS | %1 low | GPU ms | CPU render ms | draw | üçgen/kare |
|---|---|---|---|---|---|---|---|
| yer tutucu | 32 / 64 / 128 | 60,1 / 59,7 / 55,9 | 60,0 / 43,2 / 36,4 | 8,9 | 0,6–0,7 | 133 / 147 / 169 | 168k–184k |
| skinned (KayKit) | 32 / 64 / 128 | 45,0 / 42,6 / 30,4 | 29,6 / 30,3 / 23,5 | 11,7 / 15,1 / 18,7 | 2,8 / 5,6 / 7,5 | 803 / 1481 / 2814 | 0,75M–2,4M |
| VAT (KayKit) | 32 / 64 / 128 | 57,2 / 48,0 / 41,4 | 38,0 / 31,2 / 28,4 | 10,5 / 11,8 / 14,4 | 0,7 | 136 / 148 / 172 | 0,54M–1,67M |
| **VAT (kendi iskeletimiz)** | 32 / 64 / 128 | **59,8 / 57,6 / 44,7** | 55,8 / 35,6 / 32,0 | 9,5 / 9,9 / 10,6 | 0,6 | 138 / 149 / 172 | 0,30M–0,71M |
| skinned (kendi) | 64 | 46,5 | 31,4 | 10,7 | 1,6 | 402 | 0,70M |

Ek (64, VAT kendi): düşman gölgesi kapalı 57,7 / 33,8; + ölçek 0,67 59,5 / 41,0. Sim+AI ms/adım yöntemden bağımsız (64: ~4,4).
Bütçe (64: ≥ 58 / %1 ≥ 45) tutmadı: ortalama 57,6 (−0,4); %1 low yer tutucuda da 43 → sınır düşman çizimi değil, sim/kare dağılımı (sim kodu bu aşamada kapsam dışı).
Tanı (yer tutucu, 64, `--art-diag`): yeni görünüm ilk hali GPU 24,5 ms → arazi katman atlama 15,7; MSAA kapalı + ölçek 0,75 + arazi detay 0 → 9,1 (59,3 / 54,9). Gölge, pus, renk ayarı ve dekor her biri ≤ 0,5 ms.
Bellek (64; statik / video MB): yer tutucu 73,9 / 89,6 · VAT kendi 74,7 / 84,3 · VAT KayKit 76,9 / 114,4 · skinned KayKit 94,4 / 130,4 · skinned kendi 81,2 / 92,8.
APK / varlık: 23.5 varlıkları depoda +18,3 MB kaynak (KayKit iskeletleri 14,0 MB; kendi iskelet 0,3 MB, golem 0,1 MB); debug APK 42 → 44 MB (madde 3). KayKit artık varsayılan değil: kaldırılırsa ~14 MB kazanç.
Öneri: **VAT + kendi iskeletimiz** varsayılan (`data/art/view.json` enemyView vat, skeleton own). Draw call düşman sayısından bağımsız, CPU maliyeti yok.
