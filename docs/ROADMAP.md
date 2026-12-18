# Yol haritası (istekler)

## 18 Aralık 2026 · Oyun tasarımı ve bağımlılıklar

[Sefer](design/CAMPAIGN.md) · [Dünya tarihi](design/WORLD_HISTORY.md) · [Sistemler](design/RPG_SYSTEMS.md)

Güncel tasarım R26’daki kayıp yasağını ve eski dört aktif beceri düzenini değiştirir. Bu bölüm tasarım kapsamıdır. Teknik görevlerin numaraları korunur. Aşağıdaki uygulama sırası öneridir.

| Çalışma | İlk doğrulanabilir sonuç |
|---|---|
| Dünya ve kalıcı durum | İki ayrı köy, siyasi bağlılıklar, ziyaret edilmeyen bölgelerde yerleşim durumu ve zindan girişleri kayıtla korunur. Büyük dünya ve bölgesel yükleme incelemesi burada ele alınır. |
| Açılış ve Orin | Rün taşı alınan korucu uyanır. Yardım çağrısı, kurtarma, makine onarımı, toplama, ticaret ve ilk kemik yeteneği aynı kayıtta çalışır. |
| İlk general | Komutanın mektubu haritayı açar. Oyuncu hazırlanabilir, dalgaları ve generali yenerek sağ kolu kazanabilir. |
| Yaşayan dünya | NPC ve kitaplardan öğrenme, zanaat, taraf seçimi, yerleşim büyümesi ve kaybı gözlemlenir. |
| Final ve devam | Bone Lord’un başı ve müttefikleri aynı kayıtta çalışır. Ara hikâye ve sonraki zindanların kapsamı açık kalır. |

## Session 03B · güncellenmiş sıra · ONAY BEKLEYEN ÖNERİ

Session 03 sırasına önerilen değişiklik erken sabit ışık kontrolü ve toplu çevre üretiminden önce karakter pilotudur. Aşağıdaki bağımlılıklar tarihsel aşama numaralarını değiştirmez.

- Referans ve envanter teknik temeli hazır. [Üretim mimarisi](art/MODEL_PRODUCTION_PIPELINE.md) ve [pilot tasarımı](stages/visual-pilot-plan.md) incelemede. 32.3b-2 görsel kararı ayrıca bekliyor.
- İzin sonrası kalite değiştirme hatası ve güvenilir performans ölçümü, ardından 32.5 öncesi bağımsız büyük dünya incelemesi. Sonucuna göre gerekli yükleyici ve materyal iyileştirmeleri, üretim ortamı doğrulaması ve tekrarlanabilir ışık tabanı.
- Pilot A tekil çevre modelleri → Pilot B 32.5 kararlarıyla yerel çevre bütünlüğü → Pilot C bir golem, bir etkin iskelet ve kamp → Pilot D birleşik Android doğrulaması → kullanıcı görsel kararı.
- Ancak ayrı kabul ve izinlerden sonra kategori bazlı yenileme, harita genelinde üretim ve kompozisyon, son optimizasyon ve uyum. Session 03 kapsamındaki tüm aileler ve uzun vadeli hedefler korunur. Bu kayıt uygulama başlatmaz.

## Grafik çalışmalarının güncel durumu · Session 03 · 17 Aralık 2026

**Gerçekleşen çalışma.** [STATE çalışan aşama](STATE.md) ve [PROGRESS son kaydı](PROGRESS.md) birlikte esas alınır. Aşama 32 arazi ve bitki örtüsüdür. 32.0 hazırlık, 32.1 arazi ve performans, 32.2 ve 32.2.1 zemin seçimi, 32.3a deneme, 32.3b-1 örtü revizyonu, [32.3b-2 gerçek harita](art/stage-32/cover-production/README.md) A–J teknik olarak bitti. **32.3b-2 kullanıcı değerlendirmesi bekliyor.** Düşük L0, Orta/Yüksek R1, LB deneme ve R2 saklı. 32.4 ayrı duruyor. Görev 02 ile [32.5 zemin ve biyom entegrasyonu](stages/stage-32.5-notes.md) gerçek haritaya uygulandı. Session 03 bir belge incelemesidir.

**Kullanıcı kararı.** [Güncel kalite kaynakları](art/REFS_DARK.md) kamp ve K3 öncelikli dokuz görseldir. Eski ref1 ile kıyas ve ref4 tarifleri geçmişe aittir. [Sanat yönü](ART_DIRECTION.md), [teknik öneriler](VISUAL_STANDARD.md) ve [mevcut envanter](art/ASSET_AUDIT.md) ayrı okunur. [Kalıcı kararlar](stages/project-decisions-2026-12-14.md) korunur.

### Tarihsel numara farkları · teknik bulgu

| Kayıt | Tarihteki eşleme | Bugünkü anlamı |
|---|---|---|
| PROGRESS 29, ASSET_AUDIT ilk tablo ve VISUAL_STANDARD 29 | Denetim grupları yapı 30, props ve golem 31, ağaç 32, karakter 33. Standart o dönemin ölçütleri | Grup ve eski bütçe tamamlanma kaydı sayılmaz |
| PROGRESS 30, ASSET_AUDIT 30 sonrası, STATE son paragraf | Karakter 31, yapı 32, props ve golem 33, ağaç 34, STATE ses 35 ve golem ilerlemesi 40 | STATE başındaki çalışan aşama daha güncel. 31 ve 31.1 kütüphane, biyom ve atmosfer çalışmaları içerdi |
| Aşağıdaki tarihsel tablo ve 31.1 kapsam listesi | Karakter ve animasyon 32, yapı 33, props ve golem 34, chunk 35, ağaç 36, su 37, VFX 38, kompozisyon 39, uyum 40 | Gerçek 32 ile çakışır. Karakterler hâlâ açık. Ses 41 ve sonrası da STATE ile farklı |
| Diğer eski istek numaraları | R16/R27 harita altyapısı 28, R26 ittifak 29, R17/R27 ilk bölge 30, R28 içerik 31. Aşama tablosundaki karşılıklar sırasıyla 42, 43, 44, 45 | R20 için 33+ cila ile 46+ grafik kaydı da farklı. İstek kimlikleri korunur, bunlar bir başlangıç talimatı vermez |
| Ağaç ve kaya | Ağaç için denetimde 32/34, C2'de 35, kapsamda 36. Kaya 28 pilot, 29 yüzey, 30.5+31 kütüphane, 32 erozyon ve G7, tabloda 39 yoğunluk | Taç, çalı, iri kaya, küçük taş ve sadece materyali değişen parçaların ayrı kabulü eksik |
| Golem ve ekipman | 28 PBR pilot, 31/33/34 son görünüm, R29 istek satırında 32, STATE sonunda 40, aşama tablosunda 46 ilerleme | Altı slotun görünüm bağlantısı için net takvim yok. İlerleme, model teslimi ve 24 tanım ayrı kapsamlar |
| ART_DIRECTION ve eski görsel notlar | 23.x, 27, 30.5+31, 31.1 sanat kararları ve eski referanslar | Bunlar yeni iş numarası vermez. Yeni set kalite amacıyla onaylı |
| [32.3a önerileri](stages/stage-32.3a-proposals.md) | 32.4b rehber ve yol haritası, 32.4c bağımsız mimari inceleme önerisi | İsimler onaylanmadı. Bu taslak 32.4b kapanışı sayılmaz. 32.5 öncesi bağımsız inceleme yapılmadı |

### ONAY BEKLEYEN ÖNERİ · numarasız uygulama sırası

Her satır öncekinin değerlendirilmesine bağlıdır. Aşağıdaki sıra tarihsel aşama tablosunu değiştirmez. Yeni numara ve uygulama yetkisi verilmedi.

| Sıra bağı | Korunacak iş ve çıkış koşulu |
|---|---|
| Önce karar | ARCHITECT belge denetimi ve kullanıcı standardı değerlendirmesi. 32.3b-2 için ayrıca görsel karar, gerekirse sınırlı düzeltme |
| Performans tabanı | [32.4 notları](stages/stage-32.4-notes.md) kapsamında önce kalite geçişi ve gerçek kademe kanıtı. Arazi, gölge, çözünürlük, görüş, R2 ve otomatik seçim ayrı ölçüm ve kararlar |
| 32.5 öncesi zorunlu bağımsız inceleme | Büyük dünya için bölgesel veri, streaming, yükleme ve boşaltma, kalıcı kimlik, kayıt göçü, koordinat hassasiyeti, deterministik üretim, uzak sim ve aktivasyon, yol bulma, şehir yoğunluğu, biyomlar, materyal belleği ve chunk/LOD. Çıktı yeniden ele alınacak sistemlerin listesi, uygulama ayrı |
| Yerel kalite denemesi | [32.5 notları](stages/stage-32.5-notes.md) ve mimari sonuçlarıyla mevcut köprü–dere kesitinde topografya, zemin ve küçük örtü. N-4 kontrolü, sınırlı kaya, köprü, ağaç ve çalı pilotu. Üretim A korunur |
| Doğal çevre | Pilot kabulünden sonra arazi ve patika geçişleri, küçük örtü, özgün ağaç, çalı ve büyük bitkiler, kayalar, su, şelale ve dere yatakları. Chunk yükleme ve LOD her ailede ölçülür |
| Yerleşim ve savaş alanı | Köy ve yapılar, köprüler, harabeler, kamp ve çevre objeleri, yüzey izleri. İşlev, tekrar, yerleşim durumu ve collider denetimi |
| Figürler ve hareket | Golem ve altı uzuv için bağlantı/önizleme kararı, etkin iskeletler, NPC'ler, animasyonlar ve savaş zamanlaması. Gelecek düşmanlar ayrıca kararlaştırılır |
| Bütünlük | Aydınlatma, gölgeler, atmosfer, gökyüzü, hava, VFX, savaş efektleri, kompozisyon ve genel görsel uyum. Pilot boyunca sabit ışık kontrolü, sonunda tüm saat ve cihaz kademeleriyle chunk/LOD ve hareket doğrulaması. Kamera B/C ayrı çalışma |

[Özgün vizyon](design/ORIGINAL_VISION.md) ve [sefer hedefi](design/CAMPAIGN.md) korunur. Yaklaşık 20–30 saatlik ana oyun, Orin'den Bone Lord'a uzanan sefer, sonrasında aynı dünyada gelişim, krallıklar, ittifaklar, yerleşim gelişimi, uzuvlar ve golem ilerlemesi kapsamda kalır. Ses, çoklu harita, dikey kesit, içerik hattı, yeni bölgeler, hikâye, denge ve çeviri kayıtları saklıdır. Hedefler mevcut oyunda tamamlanmış içerik olarak okunmaz.

## Özgün istekler ve tarihsel aşama kayıtları

Aşağıdaki istekler, karar metinleri ve aşama tablosu olduğu gibi korunmuştur. Çakışan takvim ve referanslar için üstteki durum özeti geçerlidir.

Kullanıcı istekleri, kimlikleriyle olduğu gibi. Durum: **yapıldı** / **kısmen** / **planlı**. Aşama numaraları kullanıcının iş paketleri (Aşama 9 = 5h görev ipucu, Aşama 10 = pause menüsü + harita + codex); GDD'deki eski "Geliştirme aşamaları" listesi tarihçedir. Tasarım ayrıntısı: `docs/GDD.md`.

| Kimlik | İstek | Durum |
|---|---|---|
| R1 | Harita başına 5-6 kamp. Kamplar ve yaratıklar yalnız golemin görüş mesafesi + marj kadar render/simüle edilir (marj JSON parametresi, performansa göre ayarlanacak). Eşzamanlı aktif yaratık sınırı (Orta 32). Köyün içinde de yaratıklar olacak. | kısmen (Aşama 11: görüş + marj aktivasyonu, histerezis, eşzamanlı aktif yaratık sınırı 32, uyuyan kamp soyut durum, parametreler `src/data/activation.json`. Kalan: haritada 5-6 kamp (bugün 3), köy içinde yaratıklar) |
| R2 | Köye ilk gelindiğinde köy harap, evlerde yangın, yaratıklar köyün içinde. Köylü köyün dışında bekler, yaratığa benzemez (insansı), uzaktan görününce başında "yardım edin" benzeri balon çıkar. | yapıldı (Aşama 15: invaded durumu, 9 köy yağmacısı bir kez, yangın/duman, insansı köylü, Muhtar dışarıda + yardım balonu) |
| R3 | Köyün içindeki yaratıklar temizlenince: yangın yavaşça söner, evler kademeli yeniden inşa edilir, köylüler evlerden çıkar, başlarında teşekkür balonları ("taş golem gerçekmiş, hayatımızı kurtardı, teşekkürler" gibi), köy zamanla onarılır. | yapıldı (Aşama 15: cleared → yangın söner, köylüler çıkar, teşekkür balonları; Q2 teslimi → 3 aşamalı onarım 180 sn) |
| R4 | Köyde NPC'ler: köy yöneticisi, demirci, tüccar, toplayıcı ve craft/gathering/vendor ihtiyaçlarını karşılayacak diğerleri. | yapıldı (Aşama 16: Muhtar, Demirci (Üret), Toplayıcı (tekrarlanabilir görev), Tüccar (al/sat, stok), Usta; Altın) |
| R5 | Toplama (gathering): yerdeki kütükler, taşlar (ve çubuk) toplanabilir, belirli süre sonra yeniden oluşur. | yapıldı (Aşama 14: kütük → Tahta, kaya → Taş, çubuk = Tahta; `src/data/nodes.json`, 25 düğüm, 150 sn yeniden oluşma; değerler ilk tahmin) Aşama 17: demir madeni (Demir Hurdası), toplanamayan kaya/kütük dekoru silindi, 41 düğüm. |
| R6 | Ağaçlar sorunlu: yaratıklar ağaçların içinde kayboluyor/görünmüyor. | kısmen (Aşama 14: kamp/düğüm temizleme yarıçapı, golem + en yakın yaratıklar için ağaç tepesi dither kesimi; uzak/çok sayıda yaratıkta örtme kalabilir, cihazda bakılacak) |
| R7 | Skill revizyonu: skiller birbirine benziyor. S1 yere vurunca yaratıklar havaya zıplar; zaten yerde olan yaratığa kritik vuruş. S2 golemin etrafında taş tozu alanı: alan içinde golem ve dostları %50 az hasar alır, alandakilere her saniye hasar, %25 ihtimalle kör etme. S3 koni şeklinde sert kafa darbesi; S1 ile havaya fırlatılmış düşmanı ileri fırlatır. S4 deprem, en güçlü skill: alanda her saniye hasar, rakiplerin 1/3 ihtimalle yere düşmesi. | yapıldı (Aşama 13: dört skill + durum sistemi `status.json`; dost varlık yok, S2 yalnız golemi korur) |
| R8 | Harita gerçek dünyayı andırmalı (arazi şekli/renk), pause menüsünden açılır. Minimap kaldırılır. Haritada her yaratık kırmızı nokta. Yaratık isimleri ve loot bilgisi keşfe bağlı açık/kapalıdır: oyuncu o yaratığı öldürüp loot kazanınca bilgi sisteme (veritabanına) girer ve codex'te görünür. | yapıldı (Aşama 10) |
| R9 | Pause menüsünden açılan bölmeler: harita, envanter, codex, yetenekler, görevler, üretim (tarif defteri). Bu pencereler açıkken oyun duraklı kalır. HUD sol üst: can barı, altında görev, altında FPS HUD (açılıp kapanabilir). | yapıldı (Aşama 10) |
| R10 | Oyun haritalara bölünecek; her harita ayrı dünya, aralarında teleport. Büyücülerden portal düşer, portallarla sürpriz haritalara ışınlanılır. Şimdilik başlangıç haritasında köy + 5-6 kamp. | planlı |
| R11 | Oyun açılışında intro: taş golem bir köyün koruyucusuydu, köyünü ve dostlarını kaybettikten sonra ıssız diyarlarda gördüğü bütün köylere yardım etti, yağmalardan korudu. Metni kullanıcı sonra verecek. | altyapı (Aşama 16: `intro.json` 3 yer tutucu sayfa, bir kez + Ayarlar; metin bekleniyor) |
| R12 | İleride: ses, model/görsel değişimi, yeni haritalar, daha büyük ölçekli oyun motoru (WebGL dışı), APK. Motor kararı Aşama 16'da ölçümle verilecek. | planlı (APK hattı var) |
| R13 | Köyde usta/öğretmen NPC: yetenek geliştirme sistemi. | yapıldı (Aşama 16: Usta NPC "Yetenek Geliştir", rank maliyeti `ranks[].cost` altın + malzeme, seviye şartı) |
| R14 | Oyun tamamen dokunmatik. Klavye/fare kısayolu (M, F, Esc vb.) yok. | yapıldı (kod tabanında klavye kısayolu yok; Aşama 10'da da eklenmedi) |
| R15 | Oyun tek oyunculu (co-op belki sonra, MMO yok). | karar (Aşama 18) |
| R16 | Haritalar arası geçiş teleport / scroll ile. | planlı (Aşama 28, Godot; hızlı yolculuk dahil) |
| R17 | Başlangıç haritası öğretici, kolay bitmeyecek; zindan / haydut ini bölgeleri eklenecek. | planlı (Aşama 30, Godot: dikey kesit) |
| R18 | Yaratık, XP, görev, NPC, skill dahil her şey zamanla dengelenecek. | planlı (Aşama 33+, denge/ses) |
| R19 | Motor Godot. Ortam: tablette Termux + Ubuntu/Debian proot, kablosuz adb sürekli bağlı. | **yapıldı** (Aşama 21–26: Godot taşıması tamam, TS `legacy-ts/` altında dondu, etiket `ts-final`) |
| R20 | Grafik yenileme: model değişimi, palet yeşilden sarı/gri tonlara. | değişti: karanlık fantezi (Aşama 23.6–23.7, `docs/ART_DIRECTION.md`); Aşama 33+ cila |
| R21 | Alt sekme çubuğu (Harita, Çanta, Görevler, Codex, Yetenekler). | yapıldı (Aşama 18) |
| R22 | Üretim yalnız Demirci'den (tarif defteri ve Atölye istasyonu etkileşimi yok). | yapıldı (Aşama 18) |
| R23 | Ana dil İngilizce; karakter, yer, bölge isimleri İngilizce/fantastik. Türkçe ikinci dil. Godot'ta görünen tüm metin anahtarla (`tr()`), CSV dil dosyası. | karar (Aşama 22–25'te uygulanır) |
| R24 | Motor Godot; geliştirme ortamı tabletteki Termux proot Ubuntu/Debian içindeki Claude Code, kablosuz adb. | karar |
| R25 | Uzun oynanış: kurtarma seferi yapısı (köy → ittifak ağı → bölge → krallık), hedef 20–30 sa ana hikâye + aynı kayıtta açık uçlu dünya. | karar (GDD "Kurtarma seferi") |
| R26 | Kurtarılan köyler haritada mavi, ittifak listesinde; köy seviyeleri (köy / kasaba / şehir), kaynak üretimi, hızlı yolculuk noktası. Üretim durabilir. Savunmasız yerleşim yağmalanabilir ve yok olabilir. | planlı (Aşama 29) |
| R27 | Bölge: 4–6 köy, 1 haydut ini, 1 zindan, 1 patron, tehdit göstergesi. | planlı (Aşama 28 altyapı, 30 ilk bölge) |
| R28 | İçerik şablon + seed ile üretilir; önemli anlar elle yazılır. | planlı (Aşama 31) |
| R29 | Golem ilerlemesi bölgeye bağlı malzeme kademeleri, setler, rünler. | planlı (Aşama 32) |

## Kalıcı proje kararları (2026-12-14, `docs/stages/project-decisions-2026-12-14.md`, aynen)
- **32.4 kritik hata:** Realme 8'de oyun içinde Yüksek → Düşük geçişi görüntüyü/FPS'i değiştirmiyor (yeniden başlatınca düzeliyor). Kök neden cihazda üretilip düzeltilecek (win_settings, Settings.apply, Save.write, RELOAD_SLOT, GameUi.restart, main.gd kalite başlatma); kaydedilen ve uygulanan kalite ayrı doğrulanır; kabul kriterine oyun içi kalite değişim testleri.
- **Ortak görsel kalite standardı:** eski modeller yeni dokulara referans değil, yeni malzemeler eskilere göre kötüleştirilmez; referans kamp.png + K3.png. Tüm oyun için görsel üretim rehberi (ART_DIRECTION.md + ASSET_AUDIT.md üzerinde, belge çoğaltmadan): ölçek, texel density, malzeme aileleri, PBR, shader, model karmaşıklığı, LOD, eskime/kir/nem/yosun, mobil bütçeler, animasyon, kabul kriterleri. Plan 32.3a sonunda önerilir.
- **Nesne/model denetimi:** her nesnenin amacı olacak; kamp türüne göre şablonlar (küçük, devriye, askerî, komutan, terk edilmiş); örn. kamp şablonunda iki banner_legion istenmiyor. Gereksiz/eski/kopya/kullanılmayan varlık ve collider raporu ilgili yenileme aşamasında; şimdilik silme yok.
- **Büyük dünya hedefi:** Krallık → bölge → başkent/şehir/kasaba/köy/kale/kamp/zindan; ırklar, kültürler. 32.5 öncesi bağımsız büyük dünya mimarisi incelemesi (streaming, bölgesel veri, kalıcı kimlikler, kayıt sürümleme/göç, deterministik üretim, uzak sim, aktivasyon, koordinat hassasiyeti, yol bulma, boşaltma, şehir yoğunluğu, çoklu biyom, bölgesel içerik); uygulama yok, yeniden yazılacak noktalar belirlenir.
- **Yol haritası tutarlılığı:** aşağıdaki tabloda 32 = karakterler yazıyor, gerçekte 32 zemin/bitki örtüsü; model yenileme numaraları belgeler arasında farklı; GDD'de eski TS/tablet bilgisi. Tarih korunarak tutarlı öneri hazırlanacak; gelecek aşamalar onaysız yeniden numaralanmaz/silinmez.
- **[Sefer ve Codex](design/CAMPAIGN.md)** (planlı) • Orin’in köyü → ilk ipucu → karşılaşma → zafer ve yeni izler → Bone Lord. Sonrasında aynı dünyada gelişim sürer. İlk bölge testinde bir komutan zincirini doğrula.
- **Orijinal vizyon:** kullanıcının hikâyesi ve mekanik fikirleri aynen `docs/design/ORIGINAL_VISION.md` (değiştirilmez/genişletilmez; öneriler ve kesin kararlar ayrı).
- **Hareketli bitki testi (32.3a ve sonrası):** L0/L1/L2 ve Orta testlerinde sabit karelere ek olarak golem yürürken/koşarken/atılırken ve chunk sınırı geçerken: bitkiler oyuncuyla kaymaz, görünür ot çemberi yok, ani belirme/kaybolma yok, geri dönünce aynı yerleşim, geometri yenilemesi takılma yapmaz; kare süresi sıçramaları ve %1 düşük ölçülür. V0 örtüsüz referans, V1 seyrek, V2 dengeli, V3 yoğun.
- **Oyun hedefi:** 20–30 saat ana hikâye + açık uçlu dünya; Bone Lord, işgal altındaki krallıklar, kurtarma seferi, ittifaklar, yerleşim gelişimi, golem ilerlemesi, bölgesel içerik korunur; 46+ hedefleri ayrı sistem/aşamalara bölünür; kesin kararlar ile fikirler ayrılır.

## Aşama kayıtları
- Aşama 9 (5h): görev ipucu (diyalog eksik listesi + kaynağı), iki satırlık HUD görev ilerlemesi, minimap + tam harita, renkli yığınlar. Minimap Aşama 10'da R8 gereği kaldırıldı.
- Aşama 10: R8, R9, R14 (pause menüsü bölmeleri, arazi haritası + kırmızı noktalar, codex, kayıt v6).
- Aşama 11: R1 dünya akışı (kamp aktivasyonu + üst sınır, `getMapEnemies()` kamp durumundan, `?camps=N` stres, `?debugactive=1`).
- Aşama 13: R7 skill revizyonu + durum sistemi, R13 rank altyapısı (kayıt v7, `?autoskill=1`).
- Aşama 14: R5 toplama düğümleri, R6 ağaç temizleme + tepe kesimi, ceset çizim bütçesi, havadaki düşmanın gölgesi zeminde (kayıt v8).
- Aşama 12: token disiplini (CLAUDE.md sade, `docs/STATE.md`, `docs/CODEMAP.md`, `npm run check`, Read engelleri). Oyun davranışı değişmedi.
- Aşama 18: TypeScript sürümünün son özellik aşaması (R21, R22, pencereler, envanter+golem birleşimi, Muhtar eşliği, balon azaltma, port hazırlığı). R9'daki "üretim (tarif defteri)" bölmesi R22 ile kalktı.

## Aşama tablosu (Aşama 20'den sonra; 18–20 TypeScript'te yapıldı)
| Aşama | İçerik |
|---|---|
| 21 | Godot denemesi (ortam, dilim, ölçüm): **GO**, varyant A (`docs/perf/godot-spike.md`) |
| 22 | Godot 1/4: iskelet, sim çekirdeği (RNG, sabit adım, çarpışma, aktivasyon), dünya üretimi (golden birebir), golem + kontrol, dil CSV: **yapıldı** |
| 23–25 | Godot'a taşıma (23 AI/savaş/skill/loot, 24 UI, 25 kayıt/ses); İngilizce metin + dil dosyası (CSV, `tr()`) baştan; envanter doluyken görev ödülü kaybolma hatası düzeltilir |
| 23.5 | Sanat yönü denemesi (CC0 varlık, tema A/B/C, VAT düşman, kendi iskelet): **yapıldı**, 23.6 ile değişti |
| 23.6 | Karanlık fantezi sanat yönü (seçenekli): `docs/ART_DIRECTION.md`, hazır varlıkların kaldırılması (hepsi `tools/art/` üretimi), yol dokusu düzeltmesi, 3 dünya stili (S1–S3) + corruption, 9 model ailesi × 3 varyant, seçim sayfası `docs/art/stage-23.6/`, kare dengesi (sim arka plan iş parçacığında): **yapıldı**, kullanıcı seçimi bekliyor |
| 23.7 | S3 kilidi, golem ışık kaynağı değil, loot yerde görünmez (doğrudan envanter + bekleyen kuyruk), S3 ışık kurguları L1–L3 + GPU VFX, modüler iskelet üreteci (4 tür × V1–V3 + 5 gelecek tür model sayfası), sim iş parçacığı denetimi + stres testi: **yapıldı**, seçim `docs/art/stage-23.7/README.md` bekliyor |
| 23.8 | Tek tutarlı karanlık görünüm (tek tema/model ailesi, varyantlar kaldırıldı, yeni yol, harita denetimi), gece-gündüz döngüsü + mobil aydınlatma (güneş/ay, gök, bloom, PCF, bulut gölgesi, huzme, lens), golem taş yüzü, düşman tek dil, basılı tutarak kullanım, HUD'dan altın, yürüyüş bench'i + yükleme ekranı/ön ısıtma: **yapıldı** |
| 23.9 | Görsel ve savaş hissi: huzme/sis paneli kaldırıldı, gölge kararlılığı + yumuşak saat geçişleri + glow eşiği, gece kasvetli ama okunur (luma gece 57–68 / alacakaranlık 65–74 / gündüz 91–115), VFX (depth fade, HDR kıvılcım/kor, mermi izi, kemik parçaları), golem mat/kirli taş, hit-stop + sarsıntı + 3'lü saldırı zinciri + sendeleme/devrilme/çökme + telegraph, iskelet 4 × 8 görünüm, köylü 6 görünüm, kuru ağaç ailesi: **yapıldı** |
| 24 | UI pencereleri (Godot): sekme çubuğu (Harita/Çanta/Görevler/Kodeks/Yetenekler), Çanta (önizleme + 6 slot + liste + Tak/Çıkar + Altın + bekleyen), Harita (keşif), Görevler, Kodeks, Yetenekler, Duraklat, Ayarlar, ana menü, 1 oto + 5 elle kayıt yuvası: **yapıldı** |
| — | Düşük seviye telefon optimizasyonu (Realme 8: her kalitede ~20 FPS; önce 26–33 görüldü): ileride ayrı madde (kalite Düşük ön ayarı, gölge/dekor/VFX ölçeği, 3B çözünürlük) |
| 25 | Köy durumları + yağmacılar, NPC'ler + diyalog + Muhtar eşliği + balonlar, Tüccar/Demirci/Usta/Toplayıcı, görevler + izleyici, Kodeks TS kuralları, haritadan hareket (A* + Travel), elle çizilmiş sekme ikonları (Phosphor Godot'tan kalktı), kayıt şeması 3 (köy/NPC bayrakları/eşlik/görev/stok/Kodeks): **yapıldı** (Türkçe donduruldu: yeni metinler yalnız İngilizce, `tr` boş = İngilizce; toplu çeviri sonra) |
| 26 | Küçük düzeltmeler (Orin yürüyüşü, HUD Slots, büyük kontroller + HUD Arayüz boyutu, Çanta ikonu) + eşitlik (özellik denetimi PORT_SPEC §9, 4 eksik tamamlandı; TS ideal botu Godot'ta seed 1/2 bit düzeyinde eşit) + TS kapanışı (`legacy-ts/`, etiket `ts-final`, TS iş akışları ve GitHub Pages kapalı, veri sahipliği `godot/data`): **yapıldı — taşıma tamam** |
| 27 | Görsel yeniden yapım (referans yönü: sıcak ışık havuzları + soğuk sis, yükselti/uçurum/şelale, gotik harabe, kamp props, Legion sancağı, bozulmuş kule, güz vurgusu, zincirli golem, mat golem) + oyun içi diyalog paneli + arayüz kaplaması (taş/demir 9-slice, yarım sekme çubuğu) — model: Opus: **yapıldı** |
| 28 | PBR üretim hattı pilotu (Blender + numpy, seed'li: aile dokuları albedo/normal/ORM, bake, glb; pilotlar harabe duvarı/kemer, araba, uçurum kayaları, golem 39 blok + kendi bake, zincir yok) + güz ağaçları/koni alev/koni ot kalktı + Arayüz boyutu ekrana sığar (2400×1080, 1600×720) + perf (pişmiş arazi gürültüsü, props hücreleri, sim tahmini) + kamp/kapı çarpıştırıcıları (bot golden yeniden) — yapıldı |
| 29 | Görsel standart (`docs/VISUAL_STANDARD.md`) + varlık denetimi (`docs/art/ASSET_AUDIT.md`) + zemin 8 katman/örtü/birikinti + uçurum triplanar + kaya yeniden + perspektif kamera/derinlik sisi/dither + görüntü kalıntıları (parlama, kırmızı alan, sayılar, debug satırı, şelale, açık albedo) — model: Opus: **yapıldı** |
| 30 | Arayüz düzeltmeleri (tek ölçü tablosu, sekme = düğme boyu, %100 = ekrana sığan, tek sayı) + arayüz düzenleyici + zemin geçişleri (yeşil -> seyrek -> kuru ot -> toprak) + su + atmosfer ilkesi — model: Opus |
| 30.5+31 | Varlık kuralı (CC0 doku kütüphanesi, projeye özgü modeller) + kütüphane (27 malzeme) + veri odaklı biyom sistemi (ekolojik dağılım, yükseklik tabanlı geçiş, kar/bataklık/kül yalnız debug) + ışık/render yükseltmesi (renderer denemesi, gölge, ortam/yansıma, AO, ton eşleme/LUT, sis, glow) + birleşik ince ayar — model: Opus |
| 31.1 | Referansa göre atmosfer (katmanlı sis, kasvetli gök + ay halesi, uzak plan, havada parçacıklar, okunur alacakaranlık) + zemin makro varyasyon ve örtü + performans (shader ısıtma, Yüksek bütçesi, APK/bellek, termal) + görsel kapsam listesi — model: Opus |
| 32 | Karakterler ve animasyon: iskeletler, köylüler, NPC'ler (dokular kütüphaneden, geometri projeye özgü) — model: Opus |
| 33 | Yapılar ve çıkartmalar: ev, harabe, sütun, köprü, çit, kapı, kuyu; zemin/duvar çıkartmaları (kir, yosun, kan, kurum) — model: Opus |
| 34 | Props ve golem son hali (ref4 niteliği: iri, ağır, dokulu taş blok, kaba yüz, zincirsiz): çadır, fıçı, sandık, araba, mangal, meşale — model: Opus |
| 35 | Chunk / görüş mesafesi / LOD (uzak plan, kare bütçeli yükleme, siluet LOD) — model: Opus |
| 36 | Ağaçlar, bitki örtüsü, rüzgâr shader'ı (aynı varlık kuralı; hazır taban yalnız onayla) — model: Opus |
| 37 | Su, gökyüzü, hava durumu (yağmur, sis cepheleri, bulut gölgesi) — model: Opus |
| 38 | VFX / parçacık ve kamera efektleri (vuruş, büyü, toz, sarsıntı, odak) — model: Opus |
| 39 | Yoğunluk ve kompozisyon: harabe, kaya, çit, örtü ile boş zemin oranını düşürme — model: Opus |
| 40 | Uyum turu (tüm görsel katmanlar ref1 niteliğine göre, kademe bütçeleri) — model: Opus |
| 41 | Ses efektleri + ortam sesi (savaş, adım, UI, köy/doğa ambiyansı; sentezlenmiş, hazır ses yok) — model: Opus |
| 42 | Çoklu harita / bölge altyapısı + hızlı yolculuk (R10, R16, R27) — model: Opus |
| 43 | İttifak sistemi: kurtarılan köyler, seviyeler, kaynak üretimi (R26) — model: Sonnet |
| 44 | Dikey kesit: başlangıç bölgesi (3 köy + in + zindan + patron + savunma olayları) (R17, R27) — model: Opus |
| 45 | İçerik üretim hattı: şablon + seed (R28) — model: Sonnet |
| 46 | Golem ilerlemesi: kademeler, setler, rünler (R29) — model: Sonnet |
| 46+ | Grafik yenileme (R20), yeni bölgeler, hikâye perdeleri, şehir/krallık, denge (R18), Türkçe toplu çeviri |

Görsel aşamalar (31.1-40) kuralı: her aşama raporuna ref1 ile yan yana kare (yerel değerlendirme; ref1 repoya girmez, repoya yalnız oyun karesi) ve `docs/art/ASSET_AUDIT.md` "görsel kapsam listesi"nin güncel hali eklenir.
