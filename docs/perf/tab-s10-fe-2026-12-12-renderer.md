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
