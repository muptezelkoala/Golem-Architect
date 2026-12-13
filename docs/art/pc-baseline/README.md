# PC taban kareleri (2026-12-14, Windows'a taşıma; grafik değişikliği yok)

Kaynak: SHA 60a694b (Aşama 32 pilot) + yalnız debug yakalayıcı. `tools/art/pc-shot docs/art/pc-baseline` ile alındı.
Pencere 1680×1050 (16:10), Orta kademe (varsayılan), Godot 4.7.2 Mobile renderer, Vulkan, RTX 4060 Ti (sürücü 616.92).
Noktalar stage-shots ile aynı: köprü `at:19,-56`, kamp `camp`, köy `at:26,-8`. Saatler: gündüz 11, alacakaranlık 18,5, gece 23.
Köy kareleri 5 s beklemeyle alındı: 12 s'de golem köydeki iskeletlerce öldürülüyor ve kare canlanma ekranına düşüyordu.

## PC FPS (cihaz FPS'inin yerine geçmez)
- vsync açık: her karede ~60 (kamp/köy en kötü kare 34–59; açılıştaki yükleme takılmaları dahil).
- vsync kapalı (`NOVSYNC=1`): Orta kademede köprü 860–900, kamp ~700, köy ~650–670. Yüksek kademede köprü ~880, kamp ~680, köy ~650–670.
  Kampta tek kare düşüşü (en kötü ~100–116) oluyor.

## Gözlemler (Claude; düzeltme yapılmadı)
- Ağaçlar hâlâ koni katmanlı alçak poligon çam; gerçekçi yönle (ART_DIRECTION) en çok çelişen öğe (Aşama 32+ ağaç işi).
- Golem, çadırlar, sandık/fıçı ve köy evleri düz ve bloklu: doku ayrıntısı uzakta kayboluyor, oyuncak hissi sürüyor.
- Köprü tahtaları açık gri ve düz; çevreye göre fazla parlak, ıslak/kirli değil.
- Zemin: pilot alanda pişmiş splat ve gömük yol okunuyor; örtü kartları seyrek ve tek tek tutam gibi duruyor (boş zemin oranı yüksek).
- Köy: alevler büyük ve opak; ateş havuzları sıcak ve okunur. Ön plandaki koyu kaya kameraya çok yakın, dither yok.
- Alacakaranlık gece kadar soğuk-mavi. Gece okunur (meşale havuzları ve ay ışığı belli).
- Sis bantları kampın sol kenarında ve köprü altında belirgin; gündüzle gece arasında renk farkı az.
- Tablette bildirilen hata listesi ("E listesi") repoda bulunamadı; karşılaştırma için listeyi paylaşın.
