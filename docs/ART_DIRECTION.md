# Sanat yönü: karanlık fantezi dünyası (Aşama 23.6'dan itibaren)

Golem, Bone Lord'un işgal ettiği krallıklarda yağmalanmış köyleri kurtarır. İşgal altındaki dünya karanlık, sisli ve soğuktur;
kurtarılan yerler ısınır ve açılır. Seçenekler (stil, model varyantları) kullanıcı tarafından `godot/data/art/choices.json`'da
kilitlenir (Aşama 23.7). O zamana dek her aile geçici olarak V1, stil geçici olarak S1.

## Ortak ilkeler
- **Düşük ortam ışığı:** sahne çoğunlukla gölgede; ana ışık alçak ay/güneş (≤ 25°), soğuk ortam rengi.
- **Sis/pus:** derinlik sisi her stilde açık; rengi ve yoğunluğu stile göre.
- **Sınırlı doygunluk:** renk ayarı doygunluğu 0,45–0,7; saf renk yalnız vurgu için.
- **Sıcak vurgu yalnız ateşte:** meşale, pencere, kor, ateş. Başka hiçbir yüzey sıcak parlak değildir.
- **Işık sahneden gelir (Aşama 23.7):** golem ışık kaynağı değildir (mavi nokta ışık ve enerji parçacıkları kaldırıldı).
  Aydınlatma: gölgeli en çok 1 ışık (ay/güneş) + gölgesiz, mesafeyle sönen, sınırlı nokta ışık havuzu (meşale, kamp ateşi,
  pencere, yetenek flaşı; `render/scene_lights.gd`) + additive zemin parıltısı (sahte ışık); LightmapGI yok. S3 kurguları
  `data/themes/s3_ruins.json lighting` (L1 ay + meşale, L2 sisli alacakaranlık + sahte huzme kartı, L3 karanlık gece).
  Golemin enerji çizgileri/kristal emisyonu parametre (`golem.energyOn`, varsayılan kapalı); mavi yalnız golemde ve onun etkilerinde.
- **Okunabilirlik (karanlıkta bile):**
  - düşman göz parıltısı rütbe rengi (asker soluk yeşil, haydut kehribar, savaşçı kırmızı, büyücü mor; `data/art/view.json` eyes);
  - karakterlerde rim light (kenar ışığı);
  - loot ve etkileşim parıltısı (nadirlik rengi, yerdeki uzuv modeli);
  - HP çubukları ve hasar sayıları ışıktan bağımsız (unshaded).
- **Malzeme:** pürüzlü, kirli, aşınmış; parlak/metalik yüzey yok; tüm dokular prosedürel ve mipmap'li.

## corruption parametresi (0..1)
| | 1 = Bone Lord işgali | 0 = kurtarılmış |
|---|---|---|
| Işık | soğuk, düşük, gri-mor ortam | sıcak, daha yüksek güneş, açık ortam |
| Sis | yoğun, yakın, soğuk renk | açık, uzak, sıcak pus |
| Renk ayarı | düşük doygunluk ve pozlama | biraz daha doygun, parlak |

Her tema dosyası işgal değerlerini ve `freed` bloğunda kurtarılmış değerleri taşır; ara değerler doğrusal karışım.
Debug: `--corruption 0..1`. Oynanış bağı (köy kurtarılınca düşer) Aşama 28.

## Dünya stilleri (seçenek, `godot/data/themes/s*.json`)
- **S1 Lanetli orman:** sık koyu çam, ölü ağaç, yosunlu zemin, kökler, alçak yeşil-gri sis.
- **S2 Kül toprakları:** yanmış arazi, kül, kömürleşmiş gövdeler, kor parıltısı; gri-siyah, turuncu yalnız korlarda.
- **S3 Gotik harabeler ve bozkır:** soğuk taş harabe, kırık sütun ve kemer, kurumuş fundalık, mavimsi ay ışığı.

Üçü de aynı dünya yerleşimini kullanır (sim/golden değişmez); yalnız doku, model eşlemesi, ışık, sis, gök ve renk değişir.

## Varlık kuralı
Hazır (indirilmiş) model ve doku yok. Her model ve doku `tools/art/*.gd` betiğiyle, seed'li ve tekrar üretilebilir üretilir
(çıktılar `godot/assets/gen/`, yeniden üretim `tools/art/make-all`). İstisna: Phosphor arayüz ikonları (MIT).
Bütçe: karakter ≤ 5k üçgen, bina ≤ 3k, doku 512 px, içe aktarma mipmap + VRAM sıkıştırma (ETC2/ASTC; `project.godot`
importer_defaults). Dokular kodla atanır: Godot'un 3B algılaması çalışmaz, bu yüzden varsayılanlar zorunlu (Aşama 23.6 yol hatası).

## Bone Legion (adlar yer tutucu)
Bone Lord'un ordusu: komutanlar (her bölgede bir) ve iskelet askerleri. Asker türleri ve rütbeler Aşama 23.7'de üreteçle
(`tools/art/make_skeleton.gd` parametreleri: zırh, kemik yaşı, silah) çeşitlenir.
Aşama 23.7: tek iskelet + tek animasyon seti; görünüm = kemik yaşı/rengi, kumaş, miğfer, zırh, omuzluk, pelerin/cüppe/paçavra,
silah, kalkan/hançer/yay, sırt eşyası, eğik duruş, boy (`data/art/enemies.json`). Soldier paslı zırh + kalkan + kılıç, Rogue
kapüşon + iki hançer + eğik, Brute iri + ağır zırh + iki elli silah, Acolyte cüppe + asa; kampta seed'li karışık, görünüm başına
VAT MultiMesh. Gelecek türler (yalnız model sayfası): Risen, Bone Archer, Shieldbearer, Legion Captain, Bone Hound (dört ayaklı
ayrı iskelet). Efektler (VFX): GPU'da hareket eden havuzlu parçacıklar (`render/vfx.gd`, `data/art/vfx.json`); sıcak renk
yalnız ateş/kıvılcımda, toz ve kemik tozu soğuk gri.
