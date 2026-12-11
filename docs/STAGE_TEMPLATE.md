# Aşama promptu şablonu

Özellik ayrıntısı `docs/ROADMAP.md` R maddesinden okunur; promptta yalnız kimlik ve sapmalar yazılır.
Kalıcı kurallar (doğrulama politikası, rapor biçimi) CLAUDE.md'de; promptta tekrarlanmaz.

```
Aşama N: R<x>[, R<y>] (ROADMAP). Oku: CLAUDE.md, docs/STATE.md, ROADMAP R<x>. CODEMAP ile ilgili dosyaları bul.
Tasarım özeti (≤ 15 satır) yaz, onay bekleme, uygula.

GÖREV:
1. ...
2. ...

KISITLAR: (ör. değerlere dokunma, yeni model/ses yok, ek draw call yok, kayıt sürümü)
DOĞRULAMA: politika (varsayılan). Godot aşamasında ayrıca: `tools/godot-check --export` + `tools/device-smoke`
  (cihaza kur, joystick sürükle + atılma dokun; kontroller ekranda ve golem > 1 u hareket; basılı Saldırı ≥ 3 vuruş, basılı Atılma ≥ 2).
  Görsel/render etkili her Godot aşamasında: `tools/walkthrough` (Aşama 23.8; yeni oyun başlangıcından gerçek rota, gündüz + gece,
  hedef ort. ≥ 58 FPS, %1 low ≥ 45, başlangıçtan sonraki 30 sn'de 0 kare > 100 ms; raporda tablo). Ek: ... (yalnız gerekiyorsa)
COMMIT: her ana madde sonunda commit + push, [apk] | [skip apk], push, CI tam SHA ≤ 10 dk.
RAPOR: ≤ 40 satır (politika 7); ek isteğe özel tablo: ...
  APK bağlantısı (yalnız bu, Godot): https://github.com/muptezelkoala/Golem-Architect/releases/download/godot-dev-latest/golem-architect-godot.apk
```

Aşama sonu: `npm run check` (Godot: `tools/godot-check`, `tools/device-smoke`), `docs/STATE.md` + `docs/PROGRESS.md` (≤ 5 satır) + ROADMAP durum sütunu, gerekiyorsa
`npm run codemap`, commit, push.
