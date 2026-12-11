# Aşama 23.5 — sanat yönü denemesi (Godot, Galaxy Tab S10 FE, tam ekran 2304×1440, Orta kalite)

Üç tema varyantı × üç sabit kamera konumu (`tools/art/device-shot`, `--theme a|b|c --shot bridge|village|camp`).
Düşmanlar bu görüntülerde **KayKit iskeletleri (geçici model)**: kirli/soluk tema dokusuyla, VAT çizimi. Varsayılan model artık kendi prosedürel iskeletimiz (aşağıda karşılaştırma).

| Varyant | Köprü | Köy kenarı | Kamp savaşı |
|---|---|---|---|
| **A — Kenshi kuru** (alçak sıcak güneş 17°, sarı-gri pus, doygunluk 0,68) | ![](a-kenshi-kopru.png) | ![](a-kenshi-koy-kenari.png) | ![](a-kenshi-kamp-savasi.png) |
| **B — Wartales soluk** (güneş 27°, serin gri pus, doygunluk 0,64) | ![](b-wartales-kopru.png) | ![](b-wartales-koy-kenari.png) | ![](b-wartales-kamp-savasi.png) |
| **C — karışım** (güneş 21°, toprak pus, doygunluk 0,66) | ![](c-karisim-kopru.png) | ![](c-karisim-koy-kenari.png) | ![](c-karisim-kamp-savasi.png) |

## Kendi iskeletimiz ve KayKit (aynı kamera, ışık, tema A)
Solda KayKit (yürüme, saldırı; büyük kafa), sağda `tools/art/make_skeleton.gd` (gerçekçi oran 1,8 m, 2056 üçgen, 10 klip, kirli kemik dokusu, paslı kılıç). Ortada yeniden üretilen golem (`tools/art/make_golem.gd`: kaya parçaları + fotogrametri taş dokusu + soluk mavi enerji çizgileri).

![](compare-skeleton.png)

## Daha gerçekçi oranlı hareketli model adayları (indirilmedi)
| Aday | Kaynak | Lisans | Üçgen | Animasyonlar | Uygunluk |
|---|---|---|---|---|---|
| Universal Base Characters (Regular oran) | quaternius.com/packs/universalbasecharacters.html | CC0 | ~13k (ort.) | UAL rig'i ile uyumlu | İnsan gövdesi; iskelet değil, LOD/sadeleştirme gerekir |
| Universal Animation Library 1–2 | quaternius.com/packs/universalanimationlibrary.html | CC0 | – (yalnız animasyon) | 120+ / 130+ (yürü, koş, saldırı, ölüm, vuruş) | Kendi iskeletimizi bu rig'e bağlarsak en zengin set |
| Skeleton (GreyFrogGames) | greyfroggames.itch.io/skeleton | CC BY 4.0 | belirtilmemiş | ücretsiz: Idle, Walk, Jump (saldırı ücretli katmanda) | Oran uygun görünüyor; ücretsiz sürümde saldırı yok |
| Low Poly Ice Skeleton | opengameart.org/content/low-poly-ice-skeleton | CC0 | doğrulanmadı | Attack, Hit, Walk | Biçim/oran doğrulanmadı |
| Skeleton Warrior | opengameart.org/content/skeleton-warrior | CC BY 3.0 | doğrulanmadı | hareketli (2B sprite üretimi için) | "3B oyun için bitmemiş" notu var |
| LowPoly Animated Monsters (Quaternius) | quaternius.itch.io/lowpoly-animated-monsters | CC0 | düşük | saldırı, ölüm, yürüme | Stilize; gerçekçi oran değil |
