# Görev 06 — arazi shader'ı optimizasyonu (2026-12-18)

## Teşhis: piksel başı doku okuması (Orta/Yüksek, `use_splat`, detail 0, fullDominant)
| Kalem | Okuma | Not |
|---|---|---|
| Sabit alan verisi: splat0-2, tfield, tsurf (aynı UV) + 2 gürültü | 7 | her pikselde |
| Baskın katman, iki ızgaralı stokastik albedo + normal | ~3,2 (A hücresi içi 2, diğer 4) | `textureGrad` dizi |
| Dik yüz kaya triplanar (3 albedo) + 2. katman (1-2) + bulut (1) | 3 + ~1,6 + 1 | eğimde / geçişte |
Düz zemin ~13, eğimde ~16 okuma; Düşük `low_path` 2. Tanı: Realme Orta köyde arazi ≈ 65 ms GPU (`terrainflat` / `t_lowpath`).

## Değişiklik
- Orta/Yüksek: kamera mesafesi `terrainMacro` × canlı kadraj mesafesi (IsoCamera, Realme 22,6 m, tablet 26,3 m) ötesinde
  pişmiş makro zemin (`low.bin` rengi + 1 detay + pişmiş kabartma normali + bulut = 4 okuma), arada geçiş. Orta [0,95, 1,2], Yüksek [1,15, 1,45].
  Yollar tam karışımda kalır (`low.bin` Düşük'e özgü yol parlatması uzakta açık çift şerit çiziyordu).
- Orta: 2. katman tek ızgara (`terrainCheap2`, stokastik karo yalnız baskın katmanda). Normal haritası zaten yalnız yakında.
- Aynı UV'li 5 okuma dizide birleştirilmedi: okuma sayısı değişmez. Dallar zaten uniform (kademe sabiti).
- Isıtma: tek arazi pipeline'ı, prewarm köy/kamp/yol noktalarını geziyor; ilk 30 sn tepeleri GPU'da (ana iş parçacığı 8-15 ms), derleme değil.
- A/B tanısı: `--art-diag nomacro,nocheap2` (= eski davranış).

## Ölçüm (aynı rota, gündüz, izole `perftest` paketi; önce = aynı APK + `nomacro,nocheap2`)
| Cihaz / kalite | | FPS | %1 low | GPU ms | köy GPU | pil °C |
|---|---|---|---|---|---|---|
| Realme 8 Orta | önce (soğuk) | 7,9 | 6,8 | 130,2 | 154,4 | 30,8 → 34,0 |
| Realme 8 Orta | önce (sıcak, sonrakinden sonra) | 7,8 | 6,8 | 135,8 | 160,1 | 35,2 → 36,2 |
| Realme 8 Orta | sonra | 9,0 | 6,8 | 109,9 | 137,2 | 33,1 → 35,2 |
| Realme 8 Düşük | Görev 05 → sonra (değişmeyen yol) | 29,2 → 28,4 | 15,3 → 15,4 | 28,6 → 30,4 | | 35,4 → 36,3 |
| Tab S10 FE Orta | önce → sonra | 48,7 → 50,5 | 28,8 → 31,8 | 17,7 → 17,2 | 21,0 → 19,9 | 25,4 (önce), 27,9 (sonra) |
| Tab S10 FE Yüksek | önce → sonra | 43,0 → 42,0 | 23,2 → 27,8 | 19,9 → 20,4 | 23,6 → 23,3 | 26,2 (önce), 28,2 (sonra) |
Hedefler karşılanmadı: Realme Orta ≥ 20 yalnız araziyle olanaksız (arazi tamamen Düşük yolunda bile köy 11-12 FPS, GPU ~80 ms);
Realme Düşük'te arazi zaten Düşük yolunda (arazi değil); tablet Orta/Yüksek 60 için asıl pay dekor (`nodecor` köy 56 FPS) ve gölge.
İlk "sonra" turu (sabit 30 m mesafe, makro bölge Realme'de ekran dışında) GPU −3,5 ms verdi; canlı mesafeye bağlanınca −26 ms.
Görsel: `docs/art/task-06/` (PC Orta, köprü / köy / kamp önce-sonra): üst yarıda zemin biraz daha düz, yollar ve yakın zemin aynı.
