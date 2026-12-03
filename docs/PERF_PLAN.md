# Düşük kalite azaltma planı (Realme 8) — TASLAK, ölçüm bekliyor

Durum: Realme 8 Düşük = ort 41,3 FPS, takılma %16,8, 217 draw, 281k üçgen (KALDI).
Yeni stres raporu (kare süresi dökümü + "Darboğaz tahmini" + çözünürlük çarpanı) bu cihazda henüz ölçülmedi.
Aşağıdaki kazançlar **tahmindir** (kod okumasına dayanır, ölçülmedi); ölçümden sonra sıralama değişebilir.
Uygulanmadı.

Karar kuralı: rapor "GPU" derse 1–3. madde önce; "CPU" derse 4–5. madde önce.

1. **Üçgen bütçesi: 281k → ≤150k.** Düşükte dekor yoğunluğu 0,45 → ~0,30 ve uzak halkada (chunk yarıçapı 2'nin dış halkası) yalnız ağaç/ev/kaya, çim/çiçek yok; ağaç modellerinin düşük LOD'u (asset hattında ikinci düşük poli GLB). Tahmin: GPU kare süresi −%25…35, +6…10 FPS.
2. **Sis yakınlaştırma + uzak chunk'ı erken kes.** Sis far 44 → ~32 (Düşükte), yükleme yarıçapı 2 → 1,5 (köşe chunk'lar yüklenmez). Daha az üçgen ve vertex; sis rengi zeminle uyumlu olduğundan görüntü kaybı az. Tahmin: −%10…15 GPU, +3…5 FPS.
3. **Dinamik çözünürlük (yapıldı) + Düşükte taban 0,6 başlangıç.** Hâlihazırda 0,7; fragment yükü piksel sayısıyla doğru orantılı. Dinamik çözünürlük 0,5'e kadar iner (en fazla −%49 piksel). Tahmin: GPU bağımlıysa 0,7→0,55 ≈ +%30–40 FPS ama kenar pürüzü artar; bu yüzden diğer maddeler önce.
4. **Draw call 217 → ~100: chunk başına dekoru model başına instanced birleştir.** Şu an chunk × model ayrı çağrı; ortak geometri + `InstancedMesh` (rüzgar shader'ı uyumlu). Tahmin: render gönderimi (CPU) −%40…50; CPU darboğazıysa +4…8 FPS.
5. **Düşman/animasyon maliyeti: Düşükte aynı anda en çok 16 düşman çizimi + uzaktakiler 10 Hz animasyon, parçacık/telegraph azaltma.** Animasyon LOD zaten var; düşman sayısı bütçesi ve güncelleme sıklığı eklenir. Tahmin: animasyon ms −%30…40 (CPU ~1–2 ms), takılmada azalma.

Sıra önerisi: ölçüm → (GPU ise 1,2 → 3; CPU ise 4,5). Her madde ayrı adım + ayrı Realme 8 stres ölçümü.
