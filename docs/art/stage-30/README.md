# Aşama 30: arayüz ölçeği ve düzenleyici, zemin geçişleri, su

Galaxy Tab S10 FE, Orta kalite. Telefon görüntüleri tablette `--ui-view 2400x1080 2.5` öykünmesiyle (siyah bantlar öykünmeden; oyunda bant yok).
Önce/sonra görüntülerinde **sol ÖNCE | sağ SONRA**, aynı nokta ve saat.

## Arayüz ölçeği: sekme çubuğu ve düğmeler %80 / %100 / %120
Sekme düğmeleri yetenek/atılma düğmesi çapında, etiket altında. %100 = bu ekrana sığan varsayılan yerleşim; %120 sığmıyorsa üst sınır
cihazda düşer (tablet 16:10 %105, telefon 2400×1080 %110). Ayarlar tek sayı gösterir.

Tablet (2304×1440):
![tablet](ui_tablet.jpg)

Telefon (2400×1080):
![telefon](ui_phone.jpg)

## Arayüz düzenleyici (Ayarlar → Edit layout)
Oyun durur; öğeler çerçeveli ve adlı. Sürükle = taşı (ızgara, ekran içi, çakışma reddedilir); dokun = seç, kaydırıcı/−/+ ile öğe boyutu;
Reset to default; Done kaydeder (`user://ui_layout.json`, cihaz ve ekran boyutu başına).
![düzenleyici](ui_editor.jpg)

## Zemin geçişleri (yeşil çimen → seyrek çimen → kuru ot → toprak)
Köprü (nehir kenarı yeşil, uzaklaştıkça seyrelir; önceki keskin çim/toprak sınırı yok):
![köprü](ground_bridge.jpg)
Kamp kenarı, oyun mesafesi ve yakın (kamp çevresi çorak, yumuşak geçiş):
![kamp](ground_camp.jpg)
![kamp yakın](ground_campnear.jpg)
Köy kenarı:
![köy](ground_village.jpg)
![köy yakın](ground_villnear.jpg)
Açık arazi:
![arazi](ground_wild.jpg)
![arazi yakın](ground_wildnear.jpg)
Zemin katmanları (9; üst: toprak, çamur, yeşil çimen, yaprak; orta: çakıl, döşeme, kayalık, kuru ot; alt: seyrek çimen):
![katmanlar](ground_layers.jpg)

## Su
Düz koyu leke ve sert kıyı yerine: akış yönünde kayan dalgalar, kırık ve yumuşak parlama (boydan boya şerit yok), derinlikle koyulaşan
renk, kıyıda solan kenar ve ıslak toprak şevi.

Gündüz tablet / telefon / yakın:
![su gündüz tablet](water_day_tab.jpg)
![su gündüz telefon](water_day_ph.jpg)
![su gündüz yakın](water_day_near.jpg)
Gece tablet / telefon / yakın:
![su gece tablet](water_night_tab.jpg)
![su gece telefon](water_night_ph.jpg)
![su gece yakın](water_night_near.jpg)
