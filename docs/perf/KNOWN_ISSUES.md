# Bilinen performans sorunları (açık)

İncelenmemiş, kök nedeni bilinmeyen gözlemler. Performans aşamasında ele alınır; buraya yalnız gözlem ve tarih yazılır.

- **Realme 8 · Minimum grafik ayarında ciddi donmalar** (kullanıcı gözlemi, 2026-12-18). Aynı cihazda Low ayarında görülmüyor. Çözüldü (Görev 20f, aşağıda).
  - Görev 20a (2026-12-19, Realme 8, zaman sınırı doldu, donma için düzeltme yok): Minimum'da frontier rotası (38,5 FPS, en kötü 147 ms) ve kamp savaşlı rota (35,1 FPS, >100 ms 4 kare) Low ile aynı; ciddi donma yeniden üretilemedi. Elenenler: dinamik çözünürlük salınımı (1 ölçek değişimi, 0,33'te sabit), bellek (LMK öldürme yok), Minimum'a özgü kod yolu (yalnız değer farkı). Görülen: termal durum 4–5 (horae), karede bir SCRIPT ERROR (boş düğüm yuvası, düzeltildi; her kademede vardı). Sıradaki: kullanıcının donduğu yer/süre/zaman akışı bilgisi; normal oyunda uzun oturumda logcat + walkthrough FrameProf. Ayrıntı `realme8-2026-12-19-task20a.md`.
  - **Çözüldü, Görev 20f (2026-12-19):** tetikleyici köy yağmacılarının temizlenmesi. Bozulma geçişinin her %5 adımı `theme_changed` → `world_view.rebuild_art()` ile tüm dünya sanatını yeniden kuruyordu (adım başı ~5 s, Minimuma
