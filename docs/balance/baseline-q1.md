# Denge taban ölçümü: başlangıç görev zinciri (5f, profiller 5g)

Headless bot (`tools/bot/bot.ts`, `npx tsx tools/bot/run.ts`), 30 Hz sabit adım, seed başına 60 sim dk sınırı. Yeni oyuncu: Sv 1, varsayılan uzuvlar, materyalsiz, dünya başlangıcı (0, 0), köy harap, kamplar pişmiş haliyle. Yalnız oyuncu komutları (MoveDir, Attack, UseSkill, Respawn) + diyalog ekranının gönderdiği eylemler; ışınlama / `?mats` / `?loot` yok. Düz hat yürüyüş (yol bulma yok), 3 sn ilerleme yoksa geri + yana kaçış (2/4/6 sn, sonra öbür yan). Değerler ölçüldü, hiçbiri değiştirilmedi.

Profiller (`tools/bot/profiles.json`):

| Profil | Tepki gecikmesi | Hedef değiştirme gecikmesi | Skill kullanma olasılığı (fırsat başına; tutmazsa yeniden bakma) | Diyalog süresi | Teslim sonrası bekleme |
|---|---|---|---|---|---|
| ideal | 0 ms | 0 ms | %100 | 0 sn | 0 sn |
| human | 250 ms | 400 ms | %70 (2 sn) | 5 sn | 3 sn |

Tepki gecikmesi: her komut (hareket, saldırı, skill, yeniden doğma) kararın verildiği tick'ten bu kadar sonra simülasyona gider. Diyalog sırasında dünya akmaya devam eder (oyundaki gibi).

## İdeal vs human (yan yana, sim dakikası)

| Seed | 1. görev teslim (ideal / human) | 2. görev materyal (ideal / human) | Toplam (ideal / human) | Ölüm | Sv sonda | Alınan hasar | Öldürme m/r/mg/w (ideal ‖ human) | Takılma olayı |
|---|---|---|---|---|---|---|---|---|
| 1 | 0,54 / 0,82 | 3,82 / 1,48 | 4,49 / 2,51 | 0 / 0 | 4 / 4 | 55 / 66 | 28/2/2/7 ‖ 16/2/0/4 | 0 / 0 |
| 2 | 0,52 / 0,83 | 6,18 / 6,27 | 6,83 / 7,32 | 0 / 0 | 5 / 5 | 48 / 97 | 40/2/2/11 ‖ 40/2/0/12 | 0 / 0 |
| 3 | 0,52 / 0,81 | 3,79 / 7,00 | 4,43 / 8,02 | 0 / 0 | 4 / 5 | 34 / 267 | 28/2/2/7 ‖ 43/2/0/13 | 0 / 0 |
| 4 | 0,54 / 0,78 | 3,80 / 3,03 | 4,47 / 4,02 | 0 / 0 | 4 / 4 | 63 / 120 | 28/2/2/7 ‖ 30/6/0/6 | 0 / 0 |
| 5 | 0,51 / 0,77 | 5,01 / 3,90 | 5,65 / 4,89 | 0 / 0 | 5 / 4 | 41 / 120 | 34/2/2/9 ‖ 28/2/0/8 | 0 / 0 |
| **medyan** | 0,52 / 0,81 | 3,82 / 3,90 | 4,49 / 4,89 | 0 / 0 | 4 / 4 | 48 / 120 | | 0 / 0 |

Bitiren: ideal 5/5, human 5/5. Human / ideal toplam süre medyan oranı ≈ 1,09.

## ideal: ayrıntı

| Seed | Sonuç | 1. görev hazır (dk) | 1. görev teslim (dk) | 2. görev materyal toplama (dk) | Toplam (dk) | Ölüm | Sv (1. görev / son) | Alınan hasar | Öldürme (minion/rogue/mage/warrior) | Takılma (olay / kontrol) |
|---|---|---|---|---|---|---|---|---|---|---|
| 1 | bitti | 0,39 | 0,54 | 3,82 | 4,49 | 0 | 3 / 4 | 55 | 28 / 2 / 2 / 7 | 0 / 0 |
| 2 | bitti | 0,35 | 0,52 | 6,18 | 6,83 | 0 | 3 / 5 | 48 | 40 / 2 / 2 / 11 | 0 / 0 |
| 3 | bitti | 0,35 | 0,52 | 3,79 | 4,43 | 0 | 3 / 4 | 34 | 28 / 2 / 2 / 7 | 0 / 0 |
| 4 | bitti | 0,37 | 0,54 | 3,80 | 4,47 | 0 | 3 / 4 | 63 | 28 / 2 / 2 / 7 | 0 / 0 |
| 5 | bitti | 0,36 | 0,51 | 5,01 | 5,65 | 0 | 3 / 5 | 41 | 34 / 2 / 2 / 9 | 0 / 0 |

## human: ayrıntı

| Seed | Sonuç | 1. görev hazır (dk) | 1. görev teslim (dk) | 2. görev materyal toplama (dk) | Toplam (dk) | Ölüm | Sv (1. görev / son) | Alınan hasar | Öldürme (minion/rogue/mage/warrior) | Takılma (olay / kontrol) |
|---|---|---|---|---|---|---|---|---|---|---|
| 1 | bitti | 0,57 | 0,82 | 1,48 | 2,51 | 0 | 3 / 4 | 66 | 16 / 2 / 0 / 4 | 0 / 0 |
| 2 | bitti | 0,57 | 0,83 | 6,27 | 7,32 | 0 | 3 / 5 | 97 | 40 / 2 / 0 / 12 | 0 / 0 |
| 3 | bitti | 0,55 | 0,81 | 7,00 | 8,02 | 0 | 3 / 5 | 267 | 43 / 2 / 0 / 13 | 0 / 0 |
| 4 | bitti | 0,52 | 0,78 | 3,03 | 4,02 | 0 | 3 / 4 | 120 | 30 / 6 / 0 / 6 | 0 / 0 |
| 5 | bitti | 0,51 | 0,77 | 3,90 | 4,89 | 0 | 3 / 4 | 120 | 28 / 2 / 0 / 8 | 0 / 0 |

## Düşman türü başına düşen materyal / öldürme (iki profil, 10 koşu toplamı)

| Tür | Öldürme | Kemik | Kumaş | Demir Hurdası | Deri | Taş | Tahta |
|---|---|---|---|---|---|---|---|
| minion | 315 | 0,75 (bek. 0,68) | 0,00 | 0,00 | 0,00 | 0,00 | 0,45 (bek. 0,45) |
| rogue | 24 | 0,00 | 0,17 (bek. 0,30) | 0,00 | 0,33 (bek. 0,68) | 0,00 | 0,29 (bek. 0,30) |
| mage | 10 | 0,50 (bek. 0,45) | 1,60 (bek. 0,75) | 0,20 (bek. 0,10) | 0,00 | 0,00 | 0,00 |
| warrior | 84 | 0,00 | 0,00 | 1,00 (bek. 0,75) | 0,18 (bek. 0,20) | 0,79 (bek. 0,90) | 0,00 |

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

- ideal seed 1: 0 olay, 0 kontrol. yok
- ideal seed 2: 0 olay, 0 kontrol. yok
- ideal seed 3: 0 olay, 0 kontrol. yok
- ideal seed 4: 0 olay, 0 kontrol. yok
- ideal seed 5: 0 olay, 0 kontrol. yok
- human seed 1: 0 olay, 0 kontrol. yok
- human seed 2: 0 olay, 0 kontrol. yok
- human seed 3: 0 olay, 0 kontrol. yok
- human seed 4: 0 olay, 0 kontrol. yok
- human seed 5: 0 olay, 0 kontrol. yok

5f ölçümünde (tezgâhlar ayrılmadan, oyuncu kayması yokken) her koşuda köy kuzeyinde (19,5, −10,4) 2 takılma olayı vardı.

Ham veri: `docs/balance/data/baseline-q1-<profil>-seed<N>.json`.


## 5h: oyuncunun bildiği — kamp seçimi (2. görev)

Kök neden ölçümü: 5h öncesi oyunda Taş / Demir Hurdası'nın nereden düştüğü yazmıyordu; 5f/5g botu kampı loot.json'dan seçiyordu (oyuncunun bilmediği bilgi). Seed başına 60 sim dk sınırı; "—" = süre içinde bitmedi.

| Bot | seed 1 | seed 2 | seed 3 | seed 4 | seed 5 | Medyan toplam (dk) | Biten |
|---|---|---|---|---|---|---|---|
| human, ipucu yok (campChoice nearest = 5h öncesi oyuncu) | 30,0 | — | 12,3 | 16,0 | 55,9 | 30,0 | 4/5 |
| human, oyun ipucu (campChoice hint, 5h) | 2,5 | 7,3 | 8,0 | 4,0 | 4,9 | 4,9 | 5/5 |
| human, ipucu + v4 kayıttan (Sv 3, 3 Tahta, köy harap) | 2,3 | 7,2 | 8,0 | 4,2 | 4,8 | 4,8 | 5/5 |
| ideal, loot tablosunu bilir (5f/5g botu) | 4,5 | 6,8 | 4,4 | 4,5 | 5,7 | 4,5 | 5/5 |
