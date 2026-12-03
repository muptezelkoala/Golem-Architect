# Golem Architect

İzometrik hack & slash / RPG. Oyuncu, 6 uzuv slotuna (Kafa, Göğüs, Sol/Sağ Kol,
Sol/Sağ Bacak) parça takılan bir golemi yönetir.

Hedef platform: **sadece Android** (Google Play), tamamen dokunmatik.

**Teknoloji:** TypeScript · Vite · Three.js (ortografik izometrik kamera) · Capacitor (Android)

## Mimari

```
Input (dokunmatik: solda joystick, sağda aksiyon butonları)
   │  Command nesneleri (MoveDir, MoveTo, Attack, UseSkill, Dodge)  ← ağ üzerinden gönderilebilir
   ▼
Simulation (src/sim)  — sabit 30 Hz tick, seed'li RNG, ID'li entity'ler, serialize edilebilir state
   │  World state (salt okunur)
   ▼
Renderer (src/render) — Three.js, tick'ler arası interpolasyon, object pooling, instancing
```

- `src/sim/` DOM'a veya Three.js'e **hiç** bağımlı değil. Entity'ler düz JSON verisi.
- `src/assets/AssetRegistry.ts` asset id → görsel üretir. Şu an placeholder
  geometriler; sonradan GLTF modellerle değiştirilebilir.
- Grafik kalitesi (Düşük/Orta/Yüksek): piksel oranı, gölgeler, dekor yoğunluğu.

## İçerik (data-driven)

| Dosya | İçerik |
|---|---|
| `src/data/limbs.json` | Uzuv item'ları: slot, nadirlik, seviye, statlar, prosedürel görünüm |
| `src/data/enemies.json` | Düşman tipleri: can, hız, saldırı, telegraph, animasyonlar |
| `src/data/stages.json` | Stage'ler ve dalgaları |
| `src/data/themes.json` | Stage görsel temaları: zemin, ışık, sis, dekor |

## Görseller

- **Golem:** `src/render/golem/` içinde tamamen prosedürel taş parçaları; nadirliğe göre
  shader deseni (rün / çatlak / altın damar), parlayan eklemler.
- **Düşman ve dekor:** CC0 KayKit paketleri (bkz. [CREDITS.md](CREDITS.md)).
  `npm run assets` paketleri indirir, sadece kullanılanları alır, birleştirir ve
  meshopt ile sıkıştırır → `public/models/` (~1,2 MB).

## Komutlar

```bash
npm ci
npm run dev        # yerel geliştirme (tarayıcıda dokunmatik emülasyonu ile)
npm run build      # tip kontrolü + üretim derlemesi (dist/)
npm test           # headless simülasyon testi (stage + determinizm)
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
