# Golem Architect

İzometrik açık dünya hack & slash / RPG. Oyuncu, 6 uzuv slotuna (Kafa, Göğüs, Sol/Sağ Kol, Sol/Sağ Bacak)
parça takılan bir taş golemi yönetir; yağmalanmış köyleri kurtarır, görevleri yapar, uzuv üretir.

Hedef platform: **Android** (Google Play), yatay, tamamen dokunmatik. Tasarım: [docs/GDD.md](docs/GDD.md).

**Teknoloji:** Godot 4.7.2 Mobile, GDScript (statik tip). Oyun `godot/` altında.

```
Dokunmatik girdi (joystick + aksiyon düğmeleri, pencereler)
   │  komutlar (MoveDir, Attack, UseSkill, Dodge, Gather, Travel, Trade, Dialog, …)
   ▼
Sim (godot/sim, RefCounted) — sabit 30 Hz, seed'li RNG, iş parçacığında tick, olay listesi
   │  durum (salt okunur)
   ▼
Render / UI (godot/render, godot/ui) — izometrik ortografik kamera, MultiMesh, karanlık fantezi aydınlatma
```

- Tüm modeller, dokular ve ikonlar `tools/art/` betikleriyle seed'li üretilir (hazır varlık yok).
- Test: `tools/godot-check` (GUT + TS sürümünden alınmış golden fikstürler `docs/golden/`).
- Test APK'sı (CI, test anahtarıyla imzalı): https://github.com/muptezelkoala/Golem-Architect/releases/download/godot-dev-latest/golem-architect-godot.apk

Geliştirici ayrıntıları: [docs/DEV.md](docs/DEV.md). Çalışma kılavuzu: [CLAUDE.md](CLAUDE.md).

İlk sürüm TypeScript + Three.js + Capacitor ile yazılmıştı; Aşama 26'da Godot'a taşıma tamamlandı ve TS kaynakları
`legacy-ts/` altında donduruldu (etiket `ts-final`).
