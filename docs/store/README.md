# Play mağaza varlıkları (Görev 58a)

| Dosya | Play alanı |
|---|---|
| `icon-512.png` | Uygulama simgesi 512×512 (oyunun `guardian.png` simgesi) |
| `feature-1024x500.png` | Öne çıkan görsel 1024×500 (açılış sanatından kırpma) |
| `screenshot-1..4.png` | Telefon/tablet ekran görüntüleri, yatay 1680×1050 (PC, High, frontier; görüntülü testten geçen sabit noktalar: spawn, Orin, uzak arazi, uzak kamp içi) |
| `listing-en.md`, `listing-tr.md` | Kısa (≤ 80) + uzun açıklama; erken erişim belirtilir |

Yeniden üretim: `godot --headless --path godot -s "$PWD/tools/art/make_store.gd" -- docs/store KARE1.png ...`
(kareler: `WORLDS=frontier TIERS=high SPOTS="spawn,orin,far,camp" tools/visual-check OUTDIR`).

Gizlilik politikası: `docs/legal/` → GitHub Pages (Settings → Pages → Branch `main`, klasör `/docs`) →
https://muptezelkoala.github.io/Golem-Architect/legal/
