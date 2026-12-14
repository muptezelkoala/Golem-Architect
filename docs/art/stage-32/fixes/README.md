# Aşama 32.1 — hatalar ve parlaklık (PC Orta, 2026-12-14)

Her şerit: **sol = önce** (`../start/`, 32.0), **sağ = sonra**. Aynı kamera noktası (`tools/art/pc-shot`, 1680×1050, golem `--invulnerable`).
Son kareler: r3 (tam set) + r4 (köy akşam, kamp öğle: öğle sisi kapalı + döşeme parlaması kısıldı). Düşük kareleri `QUALITY=0`.

| Madde | Neden | Düzeltme | Durum (kareye bakarak) |
|---|---|---|---|
| E1 ızgara (`e1_*`) | Orta'da "lite normal" her döşeme hücresinin kenarında düzleşiyordu (pürüzlü kare + düz çizgi); 3. katman tek ızgara okunuyordu | lite normal kalktı; Orta/Yüksek baskın katman iki ızgaralı normal (fullDominant); pikselde en çok 2 katman | düzeldi (köy akşam/gündüz kare yok); döşemede alçak güneş parlaması kısıldı ama ıslak taş gibi hâlâ açık |
| E2 ot (`e2_*`) | 0,5 m titreşimli ızgarada hücre başına tek tutam, aynı boy | 2,4 m titreşimli küme merkezleri (hücre dışına kayar), küme başına 2–14 tutam, gauss dağılım, ortası uzun, boy/tür karışık, arada tek tük | ızgara izi yok; ama Orta yoğunluğunda kümeler seyrek kaldı, "kümeli" his bu karelerde zayıf → kısmen |
| E3 kamp öğle (`e3_camp_noon`) | açık gri yer sisi (gündüz rengi #8a8c90) + soğuk çakıl + mavi ortam ışığı | öğle sisi 0, ortam ışığı nötr-sıcak, ton çekme 0,45 (çakıl ısınır), kamp çevresinde çakıl 1,1 → 0,45 | mavi-gri kar görünümü gitti; sağ altta ince açık yay izi hâlâ seçiliyor (kaynağı tam ayrılmadı) |
| E4 kamp daire (`e4_*`) | kamp alanı 6–17 m düz yarıçap (zemin + sis); sisin golem çevresi açık bölgesi 2,4–6 m daire | kamp alanı ±4,5 m gürültülü yarıçap, 15 m geçiş (splat yeniden pişti); sis açık bölgesi 2–14 m, gürültülü; sis yaprağı en yüksek zemine oturur | zemin dairesi gitti; yükseklik platformu (sim) değişmedi |
| E5 fener lekesi (`e5_*`) | OmniLight zayıflaması 0,45 + menzil penceresi = düz plato + keskin kenar; düz parıltı kartı zeminde kesiliyordu | zayıflama 1,4 (enerji/menzil telafi), parıltı dokusu gauss, kart ×1,5 boy / ×0,45 alfa | düzeldi (köprü alacakaranlık, kamp gece: yumuşak havuz) |
| E6 tekrar/benek (`e6_*`) | 2–3 m karolar, 3 zıt tonlu katman | karo ×1,6 (3,2–7,2 m), pikselde 2 katman, katman başı ton çekme 0,45 (sınır 0,8–1,3) | tekrar ve benek azaldı; kalıcı çözüm 32.2 adaylarıyla |

## Parlaklık (`p_*`; 3B alan 0,2–0,8 × 0,18–0,82, sRGB lüma; ref gündüz p50 0,24–0,32, p10 ≥ 0,09; d5 alacakaranlık p50 0,19)
| Saat | p50 önce → sonra | p10 önce → sonra | renk (önce → sonra) |
|---|---|---|---|
| Gündüz (köprü/kamp/köy/vahşi/su) | 0,135/0,145/0,162/0,083/0,147 → 0,244/0,288/0,282/0,241/0,268 | 0,04/0,04/0,06/0,00/0,04 → 0,15/0,15/0,19/0,04/0,14 | sıcak toprak korunur |
| Alacakaranlık | 0,067/0,088/0,106/0,036/0,039 → 0,121/0,186/0,188/0,116/0,098 | 0,01–0,03 → 0,04–0,10 | mavi (B>R) → nötr-sıcak (R>B) |
| Gece | 0,068/0,094/0,122/0,038/0,047 → 0,100/0,151/0,170/0,083/0,087 | 0,01–0,05 → 0,02–0,08 | nötr-soğuk |
Ayar: pozlama gündüz 2,0 (gece 2,05, alacakaranlık 2,15–2,3), ortam ışığı gündüz 1,9 nötr, LUT lift yükseldi, sis rengi açık, arazi parlaklığı 0,82 → 0,95.
Açık: vahşi (orman gölgesi) gündüz p10 0,04 hedefin altında; gece/alacakaranlık su/vahşi p50 < 0,12.

## Düşük ucuz arazi yolu (`low_*`)
2 doku okuması (pişmiş renk haritası `data/terrain/low.bin` + tek detay), normal haritası yok, gürültü/bulut okuması yok. `tools/terrain/bake_splat.gd`
her doku seçiminde aynı yöntemle yeniden pişirir (katman ortalaması + ton çekme + nem/birikinti/kanal tonu). `low_camp_day_close`: sol ot detayı, sağ toprak detayı (son).
