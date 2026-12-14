# Aşama 32.3a sonu önerileri (2026-12-14, ONAY BEKLİYOR; uygulama yok)

Kaynak: `docs/stages/project-decisions-2026-12-14.md` (kullanıcı, aynen). Bu dosya yalnız öneri; numaralandırma, silme veya
belge birleştirme kullanıcı onayı olmadan yapılmaz.

## 1. Kalıcı kararların kaydı ve önerilen aşamaları

| # | Karar | Kaydedildiği yer | Önerilen aşama | Not |
|---|---|---|---|---|
| 1 | Kalite değişimi hatası (Realme 8: oyunda Yüksek → Düşük etkisiz) | decisions dosyası, ROADMAP "Kalıcı proje kararları" | **32.4** (ilk madde) | kök neden cihazda üretilir; kaydedilen ≠ uygulanan kalite ayrı test; kabul kriterine oyun içi kalite değişim testi |
| 2 | Ortak görsel kalite standardı / üretim rehberi | aynı + bu dosya §2 | **32.4 ile 32.5 arası kısa belge adımı (öneri: 32.4b)** | kod yok; 32.5'in biyom/malzeme kararları bu rehbere dayanır |
| 3 | Gereksiz nesne/model denetimi (ör. kampta iki banner_legion) | aynı | **33 (yapılar) + 34 (props)** başında envanter; silme yalnız o aşamada onayla | kamp şablonları (küçük, devriye, askerî, komutan, terk edilmiş) 34'te |
| 4 | Büyük dünya mimarisi incelemesi | aynı | **32.5 öncesi bağımsız inceleme (öneri: 32.4c, yalnız belge)** | çıktı: yeniden yazılacak noktalar listesi; uygulama 42 (çoklu harita) ve sonrası |
| 5 | Yol haritası tutarlılığı (32 = karakterler yazıyor vb.) | aynı | **32.4b ile birlikte** (aynı belge turu) | eski numaralar tarih olarak kalır; yeni tablo öneri olarak sunulur |
| 6 | Kesin kararlar / fikirler ayrımı, 20–30 saat hedefi | aynı + `docs/design/ORIGINAL_VISION.md`, `CAMPAIGN.md` | sürekli (her tasarım aşaması) | ORIGINAL_VISION değiştirilmez |
| — | Hareketli bitki testi (32.3a ve sonrası) | ROADMAP | **32.3a (yapıldı, PC)**, 32.3b (harita), Realme 8 bekliyor | `tools/art/cover-n4` + `WALK` |

## 2. Ortak görsel üretim rehberi: plan önerisi

**İlke: belge çoğaltmadan.** Bugün üç belge var ve görevleri ayrılır:
- `docs/ART_DIRECTION.md` = **neden** (vizyon, atmosfer ilkesi, referans kuralı, varlık kuralı). Kalır; yalnız eski
  (23.8–27) bölümler "tarihsel" başlığı altına alınır.
- `docs/VISUAL_STANDARD.md` = **nasıl ve ne kadar** (ölçülebilir kurallar). **Tek üretim rehberi bu olur**; Aşama 29
  sürümü genişletilir (yeni dosya açılmaz). Bugün eskimiş noktalar: "hazır varlık yok" (30.5+31 varlık kuralıyla değişti),
  Tab S10 FE tek hedef (Realme 8 ikinci cihaz), bütçe yalnız tek kademe.
- `docs/art/ASSET_AUDIT.md` = **durum** (her varlık rehbere uyuyor mu). Rehberin bölüm numaralarına bağlanır.

VISUAL_STANDARD'a eklenecek / güncellenecek bölümler (her biri ölçü + kontrol yöntemi):

| Bölüm | İçerik | Bugünkü kaynak (taşınacak, kopyalanmayacak) |
|---|---|---|
| Fiziksel dünya ölçeği | tek tablo: golem, insan, iskelet, yapı, props, ağaç **+ bitki (tutam 8–45 cm, eğrelti ≤ 40 cm kart / üstü model), çakıl 1–15 cm, zemin karo = tarama boyutu** | VISUAL_STANDARD §2, zemin kuralları 1–2, 32.2.1 ölçek tablosu |
| Texel density | kamera A/B/C için ekran px/m (32.3a ölçümü: A ≈ 80 px/m, B ≈ 100 px/m @1050p), varlık türü başına texel/m alt sınırı, mip/alfa kuralı | VISUAL_STANDARD §3 + 32.3a görünürlük ölçümü |
| Malzeme aileleri | aile listesi, kütüphane kaynağı (`godot/assets/materials/`), ortak renk düzeltmesi (`tools/assets/grade.json`), albedo/roughness aralıkları | VISUAL_STANDARD §1, MATERIALS.md |
| PBR standardı | albedo/normal/ORM, içe aktarma bayrakları, sıkıştırma (ETC2 / S3TC, 1 bayt/texel), ıslaklık | VISUAL_STANDARD §1, pbr.json |
| Shader standardı | opak varsayılan; alfa yalnız scissor (blend yasak, istisna listesi), dither solma, rüzgâr (kök sabit, dünya tutarlı), gece kendinden parlama yok, kademe başına özellik tablosu | clutter_card / terrain / water shader yorumları |
| Model karmaşıklığı ve LOD | üçgen bütçesi + LOD mesafeleri + siluet LOD; kart örtüsü için "çizilen / üretilen" oranı | VISUAL_STANDARD §4, Aşama 35 planı |
| Eskime, kir, nem, yosun | yosun yalnız doğal maskeyle (kural 7), kir/aşınma yönü, ıslak −%30 albedo, zemin teması (gömülme ≥ 5 cm, dip AO) | zemin kuralları 5–7, VISUAL_STANDARD §2 |
| Mobil performans bütçeleri | **kademe × cihaz** tablosu: Düşük (Realme 8: ≥ 30 FPS harita), Orta/Yüksek (tablet 60 FPS); özellik başına GPU ms payı (ör. örtü Orta ≤ 0,3 ms PC, Düşük ≤ 1 ms Realme 8); çizim çağrısı, primitif, doku belleği | Aşama 32 kuralları, perf belgeleri |
| Animasyon kalitesi | (yeni) kare hızı, kök hareketi, ağırlık/gecikme, VAT sınırları; Aşama 31/32 karakter işinde ayrıntılanır | — |
| Kabul kriterleri | N-4 ortak sahne önce/sonra + sabit kamera noktaları + referans (kamp.png, K3.png) yan yana; testler ≠ görsel kabul; kullanıcı onayı | Aşama 32 kuralları, zemin kuralı 9–10 |

Tahmini iş: 1 oturum, yalnız belge (kod ve varlık değişmez). Çıktı: genişletilmiş VISUAL_STANDARD.md + ASSET_AUDIT
sütunlarının rehber bölümlerine bağlanması + ART_DIRECTION'da tarihsel/güncel ayrımı.

## 3. Yol haritası tutarlılığı (ön tespit, öneri 32.4b'de tamamlanır)
- ROADMAP aşama tablosu 32 = "Karakterler", 33 = yapılar, 34 = props, 36 = ağaçlar/bitki; gerçekte 32.x = zemin + bitki
  örtüsü (32.0–32.5). STATE "Sonraki aşama" satırı farklı numaralar kullanıyor (31 karakterler, 34 ağaçlar, 35 ses ...).
- Öneri: tablo satırları silinmez; 32 satırına "gerçekleşen: zemin ve bitki örtüsü (32.0–32.5)" notu, planlanan modeller
  aynı sırayla bir kaydırılarak "öneri" sütununda gösterilir; kullanıcı onayından sonra tek tablo.
