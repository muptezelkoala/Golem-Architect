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
DOĞRULAMA: politika v2 (CLAUDE.md; madde sonu birim test + push, iş sonunda bir kez godot-check + device-smoke + walkthrough). Ek: ... (yalnız gerekiyorsa)
COMMIT: her ana madde sonunda commit + push ([skip apk]); CI beklenmez, raporda son SHA.
RAPOR: ≤ 25 satır; görüntüler docs/art/stage-N/ (sayı serbest, seçim tablosu yok).
  APK: https://github.com/muptezelkoala/Golem-Architect/releases/download/godot-dev-latest/golem-architect-godot.apk
```

Aşama sonu: politika v2 madde 2 (Godot: `tools/godot-check`, `tools/device-smoke`, `tools/walkthrough`; TS: `npm run check`), `docs/STATE.md` + `docs/PROGRESS.md` (≤ 5 satır) + ROADMAP durum sütunu, gerekiyorsa
`npm run codemap`, commit, push.
