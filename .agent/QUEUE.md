# Görev kuyruğu (TEŞHİS yazar, MİMAR önce buradan seçer)

`- [ ]` bekliyor · `- [x]` döngü tamamladı. Satırları silme; yalnız ekle.

python tools/agent_loop.py --max-tasks 6

## 2026-12-18 · ARCHITECT (sohbet) · Görev 17 kapanışı + Görev 18
- [ ] Bölge akışı render tarafı kare bütçeli | tag: [AUTO] | complexity: high | dosyalar: godot/render/ (WorldView, dekor MultiMesh, CoverWorld, SplatWindow doku yüklemesi) | kabul: godot-check --export geçer; bölge geçişinde ana iş parçacığı akış işi kare başına ≤ 4 ms bütçeyle kuyruktan tüketilir (dekor/örtü kurulumu iş parçacığında, GPU doku yüklemesi kareye yayılır); bütçeyi doğrulayan GUT testi; sim determinizmi ve goldenlar değişmez
- [ ] Görev 18: yerleşim kayıtları veri odaklı | tag: [AUTO] | complexity: high | dosyalar: godot/data/ (settlements), sim/village_sys.gd, autoload/save.gd | kabul: tek köy varsayımı kalkar; her yerleşim kendi kaydı (id, bölge, tür, durum, NPC listesi), ev köyü "destroyed" ayrı kayıt, Orin köyü mevcut akışla aynı; iki köy aynı olayı/kaydı paylaşmaz (CAMPAIGN §2); kayıt şeması +1, eski şemalar açılır; GUT + goldenlar geçer
- [ ] Görev 18: frontier kamp yuvalarını doldur | tag: [AUTO] | complexity: low | dosyalar: godot/data/worlds/frontier.json, data/camps.json | kabul: 6 kamp yuvasının hepsi camps.json kamplarıyla dolu, bölgesel uyku kurallarıyla çalışır; 300 m dünya değişmez; GUT geçer
- [ ] Görev 18: harita yerleşim işaretleri yerleşim kaydından | tag: [AUTO] | complexity: low | dosyalar: ui/ (MapMarkers), data/port/ui.json | kabul: ev köyü harabe, Orin köyü ve buluşma noktası işaretleri yerleşim kayıtlarından ve durumlarından üretilir; GUT geçer
- [ ] TilePack.forget_all sonrası golden farkının kök nedeni | tag: [AUTO] | complexity: high | dosyalar: .agent/TASK.md'deki mevcut taslak | kabul: mevcut taslaktaki kabul kriterleri
