# Görev 12 · Dövüş takılmaları (ölüm tezgâhı)

Tezgâh: `tools/death-bench` → `godot/bench/death_bench.gd`. Golem + 18 iskelet, sabit seed ve halka. AutoScale donuk, ölçek scaleMin.
Senaryolar: (a) tek tek, (b) Yer Vuruşu / Deprem ile toplu ölüm (HP 1), (c) Taş Tozu alanında dövüş, (ab) c üzerinde GPU A/B.
Kalem süreleri `FrameProf` ile ölçülür (yalnız tezgâhta açık): main.gd olay tüketicileri ve görünüm senkronları, HUD, worker beklemesi, sim sistemleri.
Ham veri: `docs/perf/data/godot-death-2026-12-18-*`.

## Ölüm karesi CPU kalemleri, Realme 8 Low (ms / ölüm karesi)

| Kalem | a önce | a sonra | b önce* | b sonra | Not |
|---|---|---|---|---|---|
| ev_vfx (kemik tozu, vuruş) | 4,36 | 2,54 | ~21 | 9,27 | patlama önceden derleniyor, kare başına tek tampon |
| v_enemy (VAT, ceset) | 2,56 | 2,70 | – | 1,42 | değişmedi |
| ui_hud (XP / seviye) | 1,88 | 2,31 | – | 2,16 | değişmedi |
| ev_numbers (hasar sayısı) | 1,60 | 1,21 | – | 1,96 | tema override yerine self_modulate |
| ev_toast (loot satırı) | 0,99 | 0,34 | – | 0,78 | satır başına logcat yazımı kalktı (smoke hariç) |
| sim:combat (worker) | 1,98 | 1,74 | – | 0,93 | ana iş parçacığında değil |
| Ölüm karesi ana iş ort. / en çok | 16,3 / 26,5 | 14,0 / 23,8 | 28,2 / 58,0 | 20,5 / 41,1 | |

\* İlk tabanda bekleme karelerinin kalemleri ilk kayıt karesine yığılıyordu (b kalemleri şişkin). Ana iş ort./en çok kare başına ölçülür ve geçerlidir.
Ceset oluşturma, MultiMesh boyutlandırma, Kodeks, otomatik kayıt ve sinyaller: her biri < 0,3 ms. Ölüm başına düğüm oluşturulmuyor (sayı, loot satırı ve VFX zaten havuzlu).

## GPU

50 ms üstü karelerin %90'ından fazlası GPU > 40 ms ve ölüm karesi değil (a 17/18, c 33/35). b'de (hareket ve hazırlık yok) neredeyse hiç yok.
A/B (c, Realme Low): VFX, alan/koni diskleri, hasar sayıları, ışıklar, arayüz, sarsıntı, vuruş parlaması ve düşmanlar tek tek kapatıldı.
Hiçbiri sıçramayı kaldırmadı. Dönüşümlü tekrarda taban 13, alan diski kapalı 25 sıçrama.
Sıçrama sayısı koşudan koşuya çok değişiyor (aynı tezgâh Minimum c: 1 → 25). Kök neden belirlenmedi; cihaz GPU frekansı veya ısı olabilir, doğrulanmadı.

## Özet (önce → sonra)

| Ölçüm | Realme Low | Realme Minimum | Tab High |
|---|---|---|---|
| Tezgâh a %1 / >50 | 15,7 / 18 → 18,7 / 10 | 19,0 / 8 → 17,2 / 13 | 58,7 / 0 → 60,0 / 0 |
| Tezgâh b %1 / >50 | 18,5 / 2 → 22,4 / 0 | 24,0 / 1 → 15,3 / 7 | 51,9 / 0 → 47,2 / 0 |
| Tezgâh c %1 / >50 | 13,5 / 35 → 21,1 / 3 | 23,0 / 1 → 14,9 / 25 | 56,5 / 0 → 60,0 / 0 |
| Gündüz rotası FPS / %1 / >50 | 36,0 / 16,7 / 24 → 33,5 / 19,2 / 16 | 37,1 / 19,8 / 10 → 37,6 / 20,5 / 9 | 58,1 / 33,4 / 0 → 59,4 / 37,0 / 0 |

Hedef (Realme Low %1 ≥ 25, dövüşte >50 ms ≈ 0) tutmadı: kalan sıçramalar GPU kaynaklı.
