# Aşama 27: görsel yeniden yapım, oyun içi diyalog, arayüz kaplaması

Galaxy Tab S10 FE, tam ekran, `tools/art/device-shot` (`--shot <yer> --time 11|23 --time-scale 0`), 1600 px JPG.

| Yer | Gündüz | Gece | Not |
|---|---|---|---|
| Köprü | ![](bridge_day.jpg) | ![](bridge_night.jpg) | Köprü ucu meşaleleri, soğuk ay ışığında nehir, yeni HUD ve kontroller |
| Köy | ![](village_day.jpg) | ![](village_night.jpg) | Yanan harabeler, köy mangalları, kapı meşaleleri, Legion sancakları (işgal) |
| Kamp | ![](camp_day.jpg) | ![](camp_night.jpg) | Çadır, çit, mangal, Legion sancağı (salınır), sandık/fıçı, uçurum yüzü |
| Vadi / şelale | ![](valley_falls_day.jpg) | ![](valley_falls_night.jpg) | Nehir basamağı (perde + köpük/sis), güz ağaçları |
| Yayla / kule | ![](highland_tower_day.jpg) | ![](highland_night.jpg) | Uçurum (prosedürel kaya, yosunlu tepe), bozulmuş kule tabanı (sağ üst) |
| Yol | ![](trail_day.jpg) | ![](trail_night.jpg) | Taş döşeli toprak yol, yol kenarı meşalesi, gotik sütun |

| Diyalog paneli | Ana menü |
|---|---|
| ![](dialog.jpg) | ![](main_menu.jpg) |

## Notlar
- **Işık:** okunabilirlik yerel sıcak ışık havuzlarından gelir (8 gölgesiz ışık, öncelik ateş > mangal > meşale/fener; kalanı alev
  parçacığı + yer parıltısı). Gece soğuk mavi-gri ay; gündüz kasvetli, doygun renk yalnız güz ve sancak kırmızısı.
- **Golem parlaması (kök neden):** golem gölgelendiricisi albedoyu ×1,45 parlatıyor, fresnel rim emisyonu ve göz parıltısı bloom'a
  taşıyordu; menü malzemeyi tema uygulanmadan (shader varsayılanları, enerji çizgisi açık) çiziyordu. Hepsi kaldırıldı, mat taş.
- **Diyalog:** altta yarı saydam taş/demir panel, daktilo metni (dokununca tamamlanır), seçenekler sağda; kamera golem ile NPC'nin
  ortasına yaklaşır ve konuşanları panelin üstüne kaldırır; dünya görünür, sim durur. Ticaret/üretim/usta pencereleri tam ekran, yeni kaplamayla.
- **Arayüz:** 9-slice taş/dövme demir paneller, bakır köşe süsleri, taş halka + rün ikonlu düğmeler, bakır bekleme halkası,
  demir joystick, yarım boy sekme çubuğu (dokunma alanı 48 dp), yeni HUD çubukları (kan kırmızısı HP, bakır XP).

## Ölçüm: ışık havuzu / karanlık kontrastı
3B alanın lüma yüzdelikleri (HUD ve kontrol bölgesi hariç; p25 = karanlık, p98 = ışık havuzu, "yanık" = lüma > 0,35).

| Görüntü | p25 | p50 | p98 | p98/p25 | yanık |
|---|---|---|---|---|---|
| köprü gece | 0,042 | 0,085 | 0,316 | 7,4 | %1,2 |
| köy gece | 0,034 | 0,059 | 0,863 | 25,7 | %10,2 |
| kamp gece | 0,036 | 0,048 | 0,418 | 11,6 | %2,9 |
| yol gece | 0,028 | 0,037 | 0,247 | 8,9 | %0,6 |
| vadi gece | 0,040 | 0,087 | 0,269 | 6,8 | %0,6 |
| köprü gündüz | 0,166 | 0,232 | 0,534 | 3,2 | %7,8 |
| kamp gündüz | 0,176 | 0,194 | 0,505 | 2,9 | %8,9 |
| köy gündüz | 0,140 | 0,165 | 0,819 | 5,8 | %13,6 |

Hedef (ART_DIRECTION, Aşama 27): gece p25 0,03–0,08 ve p98/p25 ≥ 6; gündüz p50 0,15–0,25 ve oran 2–6. Tümü hedefte.
