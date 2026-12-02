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

## Komutlar

```bash
npm ci
npm run dev        # yerel geliştirme (tarayıcıda dokunmatik emülasyonu ile)
npm run build      # tip kontrolü + üretim derlemesi (dist/)
npx cap sync android
```

## CI / CD (PC gerekmez)

| Workflow | Tetik | Çıktı |
|---|---|---|
| `android.yml` | her push | İmzalı APK (artifact + `dev-latest` release) |
| `android.yml` | `v*` tag veya manuel | Play Store AAB |
| `keystore.yml` | manuel, tek sefer | Şifreli upload key |

İmzalama kurulumu: [docs/ANDROID_SIGNING.md](docs/ANDROID_SIGNING.md)
