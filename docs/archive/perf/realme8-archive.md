# Realme 8: ölçüm arşivi

Durum: **arşiv.** 2026-12-08 kararıyla Realme 8 test hedefinden çıkarıldı; hedef cihaz yalnızca
Galaxy Tab S10 FE. Bu dosya yalnız kayıt içindir; bu verilere göre kod değişikliği yapılmadı.

> Uyarı: aşağıdaki her satır **tek koşu**. Ortam (Chrome / APK WebView), build, 30 FPS sınırı ve
> ekran durumu (tam ekran ya da değil) koşudan koşuya farklı olduğundan sayılar **birbiriyle
> karşılaştırılamaz**. Hitch tanımı: kare > 34,8 ms (30 FPS sınırı açıkken > 50 ms).

## Chrome, 30 FPS sınırı kapalı, build f9adb93

| Kalite | Dinamik çözünürlük | Ort FPS | Hitch | En uzun kare (ms) | Not |
|---|---|---|---|---|---|
| Düşük | belirtilmedi | 53,1 | 111 | 160,3 | |
| Orta | açık | 50,5 | 155 | 157,6 | canvas 457×160 (= 762×267 css × 0,6): tarayıcı çubuğu görünürken, tam ekran değil |
| Orta | kapalı | 45,0 | 272 | 103,1 | canvas 1000×450 (= 800×360 css × 1,25): tam ekran |
| Yüksek | belirtilmedi | 28,5 | 584 | 187,6 | |

Ek gözlemler (aynı dönem):
- Orta, DR açık/kapalı: medyan kare 16,6 → 17,3 ms (canvas ~6 kat büyükken bile); darboğaz piksel değil.
- Chunk yüklenirken > 50 ms kare: 1–3.
- Dinamik çözünürlük açıkken siyah kare (resize çizimden sonra) görüldü; build 9d68cee'de düzeltildi (Tab'de doğrulandı).

## APK / WebView, 30 FPS sınırı açık, build 9d68cee

| Kalite | Hitch |
|---|---|
| Düşük | 127 |
| Orta | 209–227 |
| Yüksek | 419 |

- Yüksek'te her dinamik çözünürlük resize'ı ana thread'de 116–171 ms sürdü ve 148–218 ms'lik
  kareye yol açtı (Tab S10 FE'de aynı işlem 13–30 ms).

## Daha eski Realme 8 kayıtları

`docs/PROGRESS.md` "Biten adımlar" içinde (stres testi, 2b–2c dönemi) ve `docs/PERF_PLAN.md` (arşiv).
