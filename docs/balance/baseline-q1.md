# Denge taban ölçümü: başlangıç görev zinciri (5f)

Headless bot (`tools/bot/bot.ts`, `npx tsx tools/bot/run.ts`), 30 Hz sabit adım, seed başına 60 sim dk sınırı. Yeni oyuncu: Sv 1, varsayılan uzuvlar, materyalsiz, dünya başlangıcı (0, 0), köy harap, kamplar pişmiş haliyle. Yalnız oyuncu komutları (MoveDir, Attack, UseSkill, Respawn) + diyalog ekranının gönderdiği eylemler; ışınlama / `?mats` / `?loot` yok. Düz hat yürüyüş (yol bulma yok), 3 sn ilerleme yoksa geri + yana kaçış (2/4/6 sn, sonra öbür yan). Bot her tick kusursuz tepki verir (gerçek oyuncudan hızlı); diyalog süresi 0 sayılır. Değerler ölçüldü, hiçbiri değiştirilmedi.

## Sonuçlar (5 seed)

| Seed | Sonuç | 1. görev hazır (dk) | 1. görev teslim (dk) | 2. görev materyal toplama (dk) | Toplam (dk) | Ölüm | Sv (1. görev / son) | Alınan hasar | Öldürme (minion/rogue/mage/warrior) | Takılma (olay / kontrol) |
|---|---|---|---|---|---|---|---|---|---|---|
| 1 | bitti | 0,43 | 0,60 | 3,09 | 4,05 | 0 | 3 / 4 | 34 | 29 / 4 / 2 / 6 | 2 / 3 |
| 2 | bitti | 0,42 | 0,59 | 3,69 | 4,65 | 0 | 3 / 5 | 70 | 32 / 4 / 2 / 7 | 2 / 3 |
| 3 | bitti | 0,43 | 0,60 | 4,92 | 5,88 | 0 | 3 / 5 | 78 | 38 / 4 / 2 / 9 | 2 / 3 |
| 4 | bitti | 0,43 | 0,60 | 4,23 | 5,21 | 0 | 3 / 5 | 68 | 38 / 10 / 2 / 5 | 2 / 3 |
| 5 | bitti | 0,43 | 0,60 | 3,07 | 4,04 | 0 | 3 / 4 | 58 | 29 / 4 / 2 / 6 | 2 / 3 |
| **medyan** | 5/5 bitti | 0,43 | 0,60 | 3,69 | 4,65 | 0 | | 68 | | |

## Düşman türü başına düşen materyal / öldürme (5 seed toplamı)

| Tür | Öldürme | Kemik | Kumaş | Demir Hurdası | Deri | Taş | Tahta |
|---|---|---|---|---|---|---|---|
| minion | 166 | 0,69 (bek. 0,68) | 0,00 | 0,00 | 0,00 | 0,00 | 0,43 (bek. 0,45) |
| rogue | 26 | 0,00 | 0,23 (bek. 0,30) | 0,00 | 0,54 (bek. 0,68) | 0,00 | 0,27 (bek. 0,30) |
| mage | 10 | 0,60 (bek. 0,45) | 0,60 (bek. 0,75) | 0,10 (bek. 0,10) | 0,00 | 0,00 | 0,00 |
| warrior | 33 | 0,00 | 0,00 | 0,88 (bek. 0,75) | 0,18 (bek. 0,20) | 1,09 (bek. 0,90) | 0,00 |

Hücre: öldürme başına düşen adet (parantezde loot.json beklentisi = şans × (min+max)/2). Düşen yığının hangi türe ait olduğu aynı tick'te ölen en yakın gövdeden atanır.

## Analitik: 10 Tahta + 8 Taş + 5 Demir Hurdası için beklenen öldürme

| Materyal | Gereken | minion | rogue | mage | warrior |
|---|---|---|---|---|---|
| Tahta | 10 | 22,2 | 33,3 | — | — |
| Taş | 8 | — | — | — | 8,9 |
| Demir Hurdası | 5 | — | — | 50,0 | 6,7 |

Tek kaynak tablosu: o materyal için yalnız o türü öldürünce beklenen öldürme (gereken / öldürme başına beklenen). Taş yalnız warrior'dan düşer (0,90/öldürme) → **≈ 8,9 warrior**; demir warrior'dan 6,7 (mage'den 50); tahta minion'dan 22,2 (rogue'dan 33,3).
Doğu Kampı turu (1 warrior + 3 minion): tur başına beklenen Demir Hurdası 0,75, Taş 0,90, Deri 0,20, Kemik 2,03, Tahta 1,35 → teslim için ≈ **8,9 tur** (36 öldürme; darboğaz taş). 1. görev ödülü (4 Tahta, 2 Taş) ve 1. görevde düşenlerle gereken azalır: kalan 6 taş ≈ 6,7 warrior.

## Takılmalar

- seed 1: 2 olay, 3 kontrol. (11, -16) q2:farm → camp southwest ×1; (17, -9) talk:deliver → npc elder ×1; (22, -11) talk:deliver → npc elder ×1
- seed 2: 2 olay, 3 kontrol. (11, -16) q2:farm → camp southwest ×1; (17, -9) talk:deliver → npc elder ×1; (22, -11) talk:deliver → npc elder ×1
- seed 3: 2 olay, 3 kontrol. (11, -16) q2:farm → camp southwest ×1; (17, -9) talk:deliver → npc elder ×1; (22, -11) talk:deliver → npc elder ×1
- seed 4: 2 olay, 3 kontrol. (11, -16) q2:farm → camp southwest ×1; (17, -9) talk:deliver → npc elder ×1; (22, -11) talk:deliver → npc elder ×1
- seed 5: 2 olay, 3 kontrol. (11, -16) q2:farm → camp southwest ×1; (17, -9) talk:deliver → npc elder ×1; (22, -11) talk:deliver → npc elder ×1

Ham veri: `docs/balance/data/baseline-q1-seed<N>.json`.
