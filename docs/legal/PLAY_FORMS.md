# Google Play Console — form cevapları (Görev 58a, sürüm 0.1.0, erken erişim)

Kodla doğrulanan dayanak: AAB manifestinde `uses-permission` yok (bundletool dump manifest); koda gömülü HTTP/WebSocket/ENet/shell_open yok;
reklam / analitik / satın alma / Google Play Services SDK'sı yok; kayıtlar yalnız `user://` (uygulamaya özel). Gizlilik: [PRIVACY.md](PRIVACY.md).

## Uygulama içeriği → Gizlilik politikası
URL: `https://muptezelkoala.github.io/Golem-Architect/legal/` (GitHub Pages, `main` / `/docs`; bkz. docs/store/README.md).

## Uygulama erişimi
**Tüm işlevler özel erişim olmadan kullanılabilir** (giriş, hesap, şifre yok). Talimat gerekmez.

## Reklamlar
**Hayır, uygulamada reklam yok.**

## İçerik derecelendirmesi (IARC anketi)
- Kategori: **Oyun** (e-posta adresi gerekir; sonuç ekrana gelir).
- Şiddet: **Evet — fantastik şiddet** (kılıçla/büyüyle iskelet ve canavar düşmanları yenmek; kan, parçalanma, gerçekçi insana şiddet **yok**:
  düşmanlar iskelet ve yaratıklardır, ölü düşman görünümü kararıp yere gömülür, `render.json corpse`).
  - Gerçekçi/grafik şiddet: Hayır. Kan/gore: **Hayır**. İnsana karşı şiddet: yalnız fantastik savaş bağlamı; gerçekçi insan şiddeti yok. Anket "insan benzeri karakterler" diye sorarsa "fantastik" seç.
  - Çocuklara/hayvanlara şiddet: Hayır.
- Korku: **Hayır / hafif** (karanlık fantezi atmosferi; ürkütme (jump scare) yok) → "Hayır" işaretle; sorarsa "karanlık tema, hafif".
- Cinsellik / çıplaklık: Hayır. Küfür: Hayır. Uyuşturucu, alkol, tütün: Hayır. Kumar / simüle kumar: Hayır.
- Kullanıcı etkileşimi: **Kullanıcılar etkileşemez** (çevrimdışı), kullanıcı içeriği paylaşımı yok, konum paylaşımı yok.
- Dijital satın alma: Hayır. Web'de serbest gezinme: Hayır.
- Beklenen sonuç: fantastik şiddet nedeniyle ESRB Teen / PEGI 12 civarı (IARC hesaplar; kendin tahmin etme, çıkanı kabul et).

## Hedef kitle ve içerik
- Hedef yaş grubu: **yalnız 18+** (yaş aralığı olarak "18 ve üzeri" seç). Çocuklara yönelik değil; "Aile (Designed for Families)" programına katılma.
- Çocukları çekecek unsur yok (çizgi film/oyuncak görünüm yok; karanlık gerçekçi tarz). Mağaza metni 18+ ile tutarlı.
- Not: 18+ hedef kitle ile IARC "Teen" sonucu çelişmez; hedef kitle yayıncı beyanı, derece içerik özelliğidir.

## Veri güvenliği
- Uygulama kullanıcı verisi **toplar mı veya paylaşır mı?** → **Hayır** (hiçbir veri türü toplanmaz, hiçbiri paylaşılmaz).
- Güvenlik uygulamaları: veri aktarımı olmadığından "Veriler aktarım sırasında şifrelenir" **uygulanamaz**; "Silme isteği yolu": uygulama hesap
  oluşturmadığı için gerekmez (kayıtlar cihazda, kaldırınca silinir).
- Sorulursa: Play Families politikası uygulanmaz (hedef kitle 18+). Hesap oluşturma: yok → hesap silme URL'si gerekmez.

## Diğer beyanlar
- Haber uygulaması: Hayır. COVID-19 izleme: Hayır. Devlet uygulaması: Hayır. Finansal özellikler: Hayır. Sağlık: Hayır.
- Reklam kimliği (AD_ID) kullanımı: **Hayır** (manifestte izin yok).
- Hedef API: 36 (Ağustos 2026 şartı karşılanır). Uygulama kategorisi: Oyun → Aksiyon (Role Playing alternatif). Fiyat: Ücretsiz.
- Erken erişim: mağaza metninde belirtilir (docs/store/); Play'in ayrı "erken erişim" programı değil, normal kapalı/açık test pistinden başlanır.
- Mağaza iletişim e-postası Play Console'da zorunlu; dosyalara yazılmadı (kullanıcı kendi adresini girer).
