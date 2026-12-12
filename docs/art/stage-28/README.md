# Aşama 28 – PBR pilotu + düzeltmeler

Galaxy Tab S10 FE, tam ekran, `tools/art/device-shot` (`--shot <yer> --time 11|23 --time-scale 0`), 1600 px JPG.
Eski hâller için `../stage-27/` (aynı yerler, aynı saatler).

## Pilotlar: eski / yeni

| | |
|---|---|
| Oyun kamerası mesafesi (üst: Aşama 27, alt: PBR) | ![](pilots_old_new.jpg) |
| Yakın plan (harabe duvarı + kemer, araba, kaya kümesi, golem) | ![](pilots_close.jpg) |
| Golem: ön / yan / arka / 3/4 / yürüme / saldırı (39 blok, kendi UV atlası, normal + AO + ton bake, zincir yok) | ![](golem_model_sheet.jpg) |

## Oyunda (gündüz / gece)

| Yer | Gündüz | Gece | Not | Aşama 27 |
|---|---|---|---|---|
| Kamp | ![](camp_day.jpg) | ![](camp_night.jpg) | PBR kayalar + golem, yumuşak alev parçacığı, kuru ot tutamları; kamp eşyaları çarpışır | ![](../stage-27/camp_day.jpg) |
| Köy | ![](village_day.jpg) | ![](village_night.jpg) | PBR araba, kapı meşaleleri çarpışır | ![](../stage-27/village_day.jpg) |
| Köprü | ![](bridge_day.jpg) | ![](bridge_night.jpg) | Güz ağaçları yok (koyu çam + kuru ağaç) | ![](../stage-27/bridge_day.jpg) |
| Harabe | ![](ruins_day.jpg) | ![](ruins_night.jpg) | PBR tuğla duvar / kemer, dallı kuru funda (koni ot kümeleri yok) | – |

Gündüz kamp/köy karelerinde golemin pembe görünmesi vuruş flaşı (o an hasar alıyor).

## Arayüz 2400×1080 (telefon yoğunluğu 2,5 px/dp)

`--ui-view 2400x1080 2.5 --ui-scale S` (yalnız debug; tablette letterbox). %120 bu ekranda sığmaz: etkin ölçek %110.

| %80 | %100 | %120 (etkin %110) | %120 Çanta |
|---|---|---|---|
| ![](ui_2400x1080_0.8.jpg) | ![](ui_2400x1080_1.0.jpg) | ![](ui_2400x1080_1.2.jpg) | ![](ui_2400x1080_1.2_bag.jpg) |
