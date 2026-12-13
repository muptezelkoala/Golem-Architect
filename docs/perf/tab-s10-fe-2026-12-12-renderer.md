# Aşama 30.5+31 B1: Forward+ / Mobile (Tab S10 FE, Yüksek, aynı APK)
Forward+ `user://renderer.cfg` (application/config/project_settings_override) ile; logcat: "Vulkan 1.3.279 - Forward+ - Samsung Xclipse 540".
Yeni ışık ayarları her iki koşuda açık (AgX, gök ortam ışığı + yansıma, 4 kademe gölge, problar, LUT, temas AO); SSAO yalnız Forward+.

| Ölçüm | Mobile gündüz | Mobile gece | Forward+ gündüz | Forward+ gece |
|---|---|---|---|---|
| Ortalama FPS | 59,9 | 60,0 | 41,6 | 42,0 |
| %1 düşük FPS | 46,9 | 55,8 | 29,1 | 28,7 |
| p99 kare süresi | 16,67 ms | 16,67 ms | 32,91 ms | 31,78 ms |
| GPU (bacak ort.) | 11,7-14,3 ms | 12,4-14,3 ms | 20,6-22,9 ms | 20,6-22,1 ms |
| Açılış (kontrol) | 22,9 s | 22,1 s | 37,7 s | 17,3 s |
| Bellek (PSS, ~100 s) | 986 MB | – | 1243 MB | – |

Karar kuralı: 10 dk sonra Yüksek %1 düşük ≥ 45 ve ortalama ≥ 55 ise Forward+ tutulur. Forward+ 10 dakikaya gerek kalmadan
ilk 2 dakikada bile kalmıyor (41,6 / 29,1). **Karar: Mobile kalır** (tüm kademeler). Ayarlarda renderer seçeneği yok;
override dosyası yalnız ölçüm/hata ayıklama içindir. SSAO ve hacimsel sis kapalı kalır; yerine pişmiş/temas AO (zemin UV2.x),
PBR modellerin ORM AO'su, yükseklik + mesafe sisi.
| Mobile 10 dk soak (gündüz, 5 tur) | 59,9 ort. / %1 53,8 / dakika başı 59,7-60,0 |

## C3: kademeler (Mobile, soğuk cihazda; bench önceden hep Orta'ydı, `--quality N` eklendi)
| Kademe | Gündüz ort. / %1 | Gece ort. / %1 | Not |
|---|---|---|---|
| Düşük (0,67, 1 kademe) | 60,0 / 57,4 | 60,0 / 56,4 | |
| Orta (0,75, 2 kademe, örtü 0,5) | 59,9 / 46,9 | 60,0 / 55,8 | gündüz %1 hedefin (50) altında: ilk 30 s takılması (150 ms) |
| Yüksek eski (1,0 + MSAA 2x + detay 2 + 4 kademe 4096 + prob + 2 yerel gölge) | 21,2 / 14,2 | 21,6 / 14,4 | GPU 40-60 ms |
| Yüksek ara (0,8, detay 1, 4 kademe, 1 yerel gölge) | 49,8 / 26,8 | 49,4 / 22,6 | |
| Yüksek ara (0,75, 4 kademe, örtü 0,6) | 59,3 / 37,1 | 58,8 / 33,6 | |
| **Yüksek son** (0,75, 2 kademe 2048, örtü 0,6, gök yansıması) | **59,8 / 48,3** | **59,8 / 44,7** | |
Isınma: arka arkaya koşularda termal durum 3 (yüzey 45 °C) ve Orta %1 40'a iniyor; ölçümler durum ≤ 1'de alındı.
