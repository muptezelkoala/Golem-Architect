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
DOĞRULAMA: politika (varsayılan). Ek: ... (yalnız gerekiyorsa)
COMMIT: tek commit, [apk] | [skip apk], push, CI tam SHA ≤ 10 dk.
RAPOR: ≤ 40 satır (politika 7); ek isteğe özel tablo: ...
```

Aşama sonu: `npm run check`, `docs/STATE.md` + `docs/PROGRESS.md` (≤ 5 satır) + ROADMAP durum sütunu, gerekiyorsa
`npm run codemap`, commit, push.
