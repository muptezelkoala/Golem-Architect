# Aşama 32.0 başlangıç kareleri (PC, Orta, 2026-12-14)

Görünüm değişikliği yok: Aşama 32'nin bundan sonraki her adımının "önce" karesi bu settir.
Komut: `ALL=1 VIEWS="game close" SPOTS="village:evening camp:noon" QUALITY=1 tools/art/pc-shot docs/art/stage-32/start day dusk night`
(RTX 4060 Ti, 1680×1050, vsync açık, 12 s bekleme, golem `--invulnerable`; kurallar `docs/stages/stage-32-rules.md`).

| Nokta | Konum | Saatler | Görünüm |
|---|---|---|---|
| bridge | `--shot at:19,-56` | day 12:00, dusk 18:30, night 23:00 | oyun mesafesi + `_close` (`--zoom 0.4`) |
| camp | `--shot camp` | aynı | aynı |
| village | `--shot at:26,-8` | aynı | aynı |
| wild | `--shot at:-55,40` | aynı | aynı |
| water | `--shot at:47,-64` | aynı | aynı |
| E listesi | `village_evening` (17:00), `camp_noon` (12:00) | | oyun mesafesi + yakın |

34 kare, `fps.txt` (vsync açık, her yerde 60). PC Orta vsync kapalı (gündüz): köprü 815, kamp 645 (tek kare 114), köy 607 FPS.
Köyde golem iskelet kuşatmasında 1 HP'de kalır (ölümsüzlük yalnız debug; sim golden'ları değişmez).
