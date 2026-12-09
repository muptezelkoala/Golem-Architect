# Düşük kalite performans planı (Realme 8) — ölçüme göre güncellendi

> ARŞİV (2026-12-08): Realme 8 test hedefinden çıkarıldı, hedef cihaz yalnızca Tab S10 FE. Bu plan tarihçe olarak duruyor; Realme verileri `docs/archive/perf/realme8-archive.md`, güncel ölçümler `docs/perf/`.

## Ölçüm (sürüm fc4fbc5, Düşük, 120 sn stres, 32 düşman, 3× dekor)
| | Dinamik çöz. AÇIK | KAPALI |
|---|---|---|
| Ort / en düşük FPS | 54,0 / 42,6 | 53,2 / 44,6 |
| Medyan kare | 16,5 ms | 16,6 ms |
| Takılma (>34,8 ms) | %3,02 (en uzun 182 ms) | %3,32 (en uzun 113 ms) |
| Çözünürlük çarpanı | 0,51 | 0,70 |
| Draw / üçgen | 205 / 260k | 194 / 246k |
| Kare: sim+anim+gönderim / bekleme | 10,1 / 8,4 ms | 10,0 / 8,8 ms |

Sonuçlar:
- **Darboğaz GPU, ama piksel tarafı değil**: çarpan 0,70 → 0,51 (piksel −%47) FPS'i değiştirmedi. Yük vertex/üçgen (260k) ve takılmalar. Medyan 60 FPS; ortalamayı %3 takılma 54'e çeker. Dinamik çözünürlük Düşükte kazanç sağlamadı (yalnız bulanıklık, 182 ms'lik en uzun kare) → alt sınır 0,6'ya çıkarıldı.
- Stres hedefi (ort ≥ 45, en düşük ≥ 30) **zaten karşılanıyor**; ölçüt buna göre 45/30 yapıldı.
- Üçgenlerin çoğu **düşmanda**: stres botu 32 düşmanı golemin 17 birim çevresinde tutar, hepsi ekranda. Düşman başına ~5,7–7 bin üçgen (iskelet modeli) → ~190k üçgen. Dekor chunk başına zaten tek birleşik mesh (3 draw/chunk) ve kamera dışı chunk'lar kırpılıyor.
- Eski plan maddeleri **elendi**: "sis yakınlaştır / yükleme yarıçapı küçült" (kırpma zaten kamera dışını çizmiyor, sis görüş içine girmiyor → çizim yükü değişmez), "dekoru instanced birleştir" (zaten birleşik; draw call'un çoğu düşman: ~4 prim × 32).

## Sıra
1. **Düşük için düşük poligonlu düşman** — UYGULANDI: `tools/assets/enemy-lod.mjs` → `public/models/enemy_*_lo.glb` (%35 oran: 5,8k→2,2k, 7,0k→3,2k, 5,7k→2,3k, 6,1k→2,5k). Düşükte kullanılır (`EnemyView`, havuz anahtarı `:lo`). Beklenen: stres üçgeni 260k → ~150k.
2. **Düşük dekor yoğunluğu 0,45 → 0,32** — UYGULANDI (`propDensity`). Dekor üçgeni ~−%30.
3. **Görüş dışı düşman: çizme + animasyon yok** — UYGULANDI (Düşükte 21 u, diğerlerinde 26 u; görüş köşesi ~17 u). Stres testine etkisi yok (hepsi 17 u içinde), normal oyunda kampların uzak üyeleri için kazanç.
4. **Takılma teşhisi** — UYGULANDI: stres raporuna "Takılmaların chunk yüklemeyle çakışanı: X/Y" satırı. Şüphe: yeni chunk'ın ilk çiziminde GPU buffer yüklemesi (non-indexed, 40 B/vertex). Çoğu takılma çakışıyorsa sıradaki iş: vertex formatı küçültme (renk Uint8, normal Int8, indeksli geometri) ve chunk başına yüklemeyi kareye yaymak.
5. Bekleyen (gerekirse): düşman animasyonu Düşükte 10 Hz'e sabitleme; uzak düşmanda silah primitiflerini gizleme (draw call).

## Hedef ve durum
- Stres, Realme 8 Düşük: ort ≥ 45, en düşük ≥ 30 → önceki ölçümde 54,0 / 42,6 (geçti). Değişiklikler sonrası ölçülmedi.
- Normal oyun ≥ 50 FPS: ölçülmedi (köy meydanı ve 5–8 düşman boş bırakıldı). Beklenti: stres 32 düşman + 3× dekor olduğundan normal oyun ondan hafif olmalı; doğrulanmadı.
