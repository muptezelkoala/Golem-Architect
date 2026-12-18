# Aşama promptu şablonu

Özellik ayrıntısı `docs/ROADMAP.md` R maddesinden okunur; promptta yalnız kimlik ve sapmalar yazılır.
Kalıcı kurallar (doğrulama politikası, rapor biçimi) CLAUDE.md'de; promptta tekrarlanmaz.

```
MODEL: <Opus|Sonnet>. Aşama N: R<x>[, R<y>] (ROADMAP). Oku: CLAUDE.md, docs/STATE.md, ROADMAP R<x>. CODEMAP ile ilgili dosyaları bul.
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

Aşama sonu: politika v2 madde 2 (`tools/godot-check`, `tools/device-smoke`, `tools/walkthrough`; sim/thread değiştiyse `tools/sim-thread-stress --min 2`), `docs/STATE.md` + `docs/PROGRESS.md` (≤ 5 satır) + ROADMAP durum sütunu, gerekiyorsa
`node tools/codemap.mjs`, commit, push. TypeScript sürümü `legacy-ts/` altında dondu (Aşama 26); TS komutu yok.

## Otomatik döngü (`tools/agent_loop.py`, 2026-12-18)

Aşama takibi değişmez: MİMAR sıradaki adımı `docs/STATE.md` + aktif aşama dosyasından (`tools/agent_config.json` → `active_stage_file`, şu an `docs/stages/task12-world-foundation.md`) çıkarır; plan dışı görev açmaz, kullanıcı kararı bekleyen maddeyi seçmez. GELİŞTİRİCİ yalnız `.agent/TASK.md`'yi uygular ve STATE.md sonuna tek satır `- agent · ...` notu ekler. Rol talimatları `.agent/prompts/{architect,developer,diagnose}.md` (düzenlenebilir); her rol ayrı `claude -p` (temiz bağlam), izin modu `acceptEdits` + rol başına izinli araçlar, sorulan izin reddedilir (`--permission-prompts none`).

- **Başlatma:** commit edilmemiş değişiklik olmamalı (döngü başarısız denemeyi `git checkout` ile geri alır). `py -3 tools/agent_loop.py [--max-tasks 10]`; önce `--dry-run` (mimar TASK.md yazar, geliştirici çalışmaz, build tek başına denenir). Claude Code PATH'te değilse `CLAUDE_BIN` ya da masaüstü uygulamasının CLI'ı kendiliğinden bulunur.
- **Doğrulama:** `bash tools/godot-check --export` (import + GUT + goldenlar + "Android Debug" headless export; CI ile aynı adımlar). Başarı = çıkış 0 ve çıktıda/import-export loglarında `SCRIPT ERROR` / `ERROR` yok → `git commit "agent: <başlık>"` (push kapalı: `git.push`). Başarısız → geri al, en çok 3 deneme; sonra TEŞHİS kök nedeni bulup görevi `.agent/QUEUE.md`'ye küçük adımlar olarak ekler, MİMAR sonraki turda önce kuyruktan seçer.
- **Durdurma:** `.agent/STOP` dosyası oluştur (`New-Item .agent/STOP`); döngü tur başında, denemeler arasında ve limit beklemesinde durur. Yeniden başlatmadan önce sil. Kullanım limiti hatasında 30 dk bekler, tekrar dener (bekleme sayısı LOG'da).
- **REVIEW.md:** [VISUAL] görevler uygulanır ve commit'lenir, `.agent/REVIEW.md`'ye `- [ ] tarih | alan | başlık` eklenir; aynı alanda açık kayıt varken ikinci [VISUAL] açılmaz, döngü [AUTO] görevlere geçer. Kullanıcı: onay → `- [x]`, red → `- [!]` + satır sonuna neden (MİMAR buna göre düzeltme görevi açar). Satır silinmez.
- **Model yönlendirme** (`tools/agent_config.json`): mimar ve teşhis `claude-opus-5-5`; geliştirici [AUTO] + low → `claude-sonnet-5-5`, [AUTO] + high veya [VISUAL] → `claude-opus-5-5`; Sonnet aynı görevde 2 kez build'i geçemezse 3. deneme Opus.
- **Günlük:** `.agent/LOG.md` tur başına tek satır: zaman | görev | etiket | model | deneme | yükseltme | sonuç. Geçici çıktılar `.agent/tmp/` (git dışı; yerel yollar içerebilir, repoya girmez).
