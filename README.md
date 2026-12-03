# Golem Architect

İzometrik hack & slash / RPG. Oyuncu, 6 uzuv slotuna (Kafa, Göğüs, Sol/Sağ Kol,
Sol/Sağ Bacak) parça takılan bir golemi yönetir.

Hedef platform: **Android** (Google Play), tamamen dokunmatik. Web sürümü sadece hızlı test için.

Tasarım dokümanı: [docs/GDD.md](docs/GDD.md) (ana referans).

**Teknoloji:** TypeScript · Vite · Three.js (ortografik izometrik kamera) · Capacitor (Android)

## Mimari

```
Input (dokunmatik: solda joystick, sağda aksiyon butonları)
   │  Command nesneleri (MoveDir, MoveTo, Attack, UseSkill, Dodge, Respawn)  ← ağ üzerinden gönderilebilir
   ▼
Simulation (src/sim)  — sabit 30 Hz tick, seed'li RNG, ID'li entity'ler, serialize edilebilir state
   │  World state (salt okunur)
   ▼
Renderer (src/render) — Three.js, tick'ler arası interpolasyon, object pooling, chunk akışı
```

Açık dünya chunk sistemi:

```
derleme:  themes.json + world.json ──(tools/world/bake.ts)──► public/world/<dünya>.json  (chunk başına yerleşim)
çalışma:  ChunkManager ──► Web Worker havuzu (2–4) ──transferable──► kare başına 2 ms bütçeyle sahneye ekleme
          uzaklaşan chunk'lar kaldırılır + dispose
```

- `src/sim/` DOM'a veya Three.js'e **hiç** bağımlı değil. Entity'ler düz JSON verisi.
- `src/assets/ModelLibrary.ts` GLB modelleri yükler (meshopt); dekor modelleri tek ortak materyali paylaşır.
- Grafik kalitesi (Düşük/Orta/Yüksek): çizim çözünürlüğü, gölgeler, dekor yoğunluğu, efektler; ayrıca 30 FPS sınırı.

## İçerik (data-driven)

| Dosya | İçerik |
|---|---|
| `src/data/limbs.json` | Uzuv item'ları: slot, nadirlik, seviye, statlar, prosedürel görünüm |
| `src/data/enemies.json` | Düşman tipleri: can, hız, saldırı, telegraph, animasyonlar |
| `src/data/world.json` | Dünya: tema, alan boyutu, doğma/yeniden doğma noktası, chunk ayarları, geçici düşman grupları |
| `src/data/themes.json` | Görsel tema: ışık, sis, zemin, dekor dağılım kuralları, köy yerleşimi, göletler |

## Görseller

- **Golem:** `src/render/golem/` içinde tamamen prosedürel taş parçaları; nadirliğe göre
  shader deseni (rün / çatlak / altın damar), parlayan eklemler.
- **Düşmanlar:** CC0 KayKit iskeletleri. **Doğa ve köy:** CC0 Kenney Nature Kit + Fantasy Town Kit,
  ortak pastel palete çevrilip vertex rengine pişirilmiş (bkz. [CREDITS.md](CREDITS.md)).
  `npm run assets` paketleri indirir, sadece kullanılanları alır, birleştirir ve
  meshopt ile sıkıştırır → `public/models/` (~1,2 MB).
- **Ortam:** rüzgar (GPU'da), su shader'ı, bulut gölgeleri.

## Komutlar

```bash
npm ci
npm run dev        # yerel geliştirme (önce dünya yerleşimini üretir)
npm run build      # tip kontrolü + üretim derlemesi (dist/)
npm test           # headless simülasyon testi (savaş, yeniden doğma, determinizm)
npm run world      # dünya yerleşimini üret (public/world/, build'de otomatik)
npm run assets     # 3D asset'leri yeniden üret (internet gerekir)
npx cap sync android
```

## CI / CD (PC gerekmez)

| Workflow | Tetik | Çıktı |
|---|---|---|
| `web.yml` | main'e push | Hızlı test için web sürümü (GitHub Pages) |
| `android.yml` | her push | İmzalı APK (artifact + `dev-latest` release) |
| `android.yml` | `v*` tag veya manuel | Play Store AAB |
| `keystore.yml` | manuel, tek sefer | Şifreli upload key |

İmzalama kurulumu: [docs/ANDROID_SIGNING.md](docs/ANDROID_SIGNING.md)

## Performans testi

Ana menüdeki **Stres Testi (geçici)**: 200×200 yoğun dünya, 32 düşman, otomatik koşu, 2 dakika;
sonunda kopyalanabilir rapor (FPS, takılmalar, draw call, chunk süreleri, cihaz/GPU).
Ölçüm sonuçları: GDD → "Teknik kararlar".
