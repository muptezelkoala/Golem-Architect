// Aşama 19: save slots (1 auto + 5 manual): save / load / delete, summaries, legacy migration, boot choice ("Devam Et" = newest), autosave triggers.
import { DEFAULT_LOADOUT } from '../src/sim/data';
import { makeSave, parseSave, type SaveStorage } from '../src/save/save';
import { AUTO, SAVE_CFG, SLOT_IDS, bootSave, deleteSlot, fmtPlay, latestSlot, listSlots, migrateLegacy, readSlot, saveManual, slotKey, summaryOf, writeSlot, LEGACY_KEY } from '../src/save/slots';
import { villageSaveDue } from '../src/save/autosave';
import savesJson from '../src/data/saves.json';

let bad = 0;
const ok = (c: boolean, m: string) => {
  console.log(`${c ? 'ok  ' : 'FAIL'} slots: ${m}`);
  if (!c) bad++;
};
const mem = (): SaveStorage & { data: Map<string, string> } => {
  const data = new Map<string, string>();
  return { data, read: (k) => data.get(k) ?? null, write: (k, v) => void data.set(k, v), remove: (k) => void data.delete(k) };
};
const save = (level: number, iso: string, playSec = 0, village: 'invaded' | 'cleared' | 'repairing' | 'repaired' = 'invaded') =>
  makeSave({ level, xp: 0, loadout: { ...DEFAULT_LOADOUT }, x: 1, z: 2 }, { start: { state: village, sec: 0 } }, new Date(iso), undefined, { playSec });

// 1. layout
ok(SLOT_IDS.length === 1 + SAVE_CFG.manualSlots && SLOT_IDS[0] === AUTO && SAVE_CFG.manualSlots === 5, `1 otomatik + ${SAVE_CFG.manualSlots} elle yuva`);

// 2. save / load / delete + summary
{
  const st = mem();
  writeSlot('2', save(7, '2026-12-09T10:00:00Z', 3725, 'cleared'), st);
  const e = listSlots(st).find((x) => x.id === '2')!;
  ok(e.summary!.level === 7 && e.summary!.playSec === 3725 && e.summary!.village === 'cleared' && e.summary!.savedAt.startsWith('2026-12-09'), 'özet: seviye, oyun süresi, tarih, köy durumu');
  ok(fmtPlay(3725) === '1s 02d', `süre biçimi ${fmtPlay(3725)}`);
  ok(listSlots(st).filter((x) => x.data).length === 1 && readSlot('1', st) === null, 'yalnız dolu yuva dolu görünür');
  writeSlot('2', save(8, '2026-12-09T11:00:00Z'), st);
  ok(readSlot('2', st)!.golem.level === 8, 'aynı yuvaya kaydetmek üzerine yazar');
  deleteSlot('2', st);
  ok(readSlot('2', st) === null && !st.data.has(slotKey('2')), 'sil');
  writeSlot('9', save(1, '2026-12-09T11:00:00Z'), st);
  ok(!st.data.has(slotKey('9')), 'bilinmeyen yuva yazılmaz');
  st.data.set(slotKey('3'), '{bozuk');
  ok(readSlot('3', st) === null && listSlots(st).find((x) => x.id === '3')!.data === null, 'bozuk yuva boş sayılır');
}

// 3. migration of the single old file
{
  const st = mem();
  st.data.set(LEGACY_KEY, JSON.stringify({ ...save(5, '2026-12-01T00:00:00Z'), version: 11, playSec: undefined }));
  ok(migrateLegacy(st) && !st.data.has(LEGACY_KEY), 'eski tek kayıt taşındı, eski anahtar silindi');
  const a = readSlot(AUTO, st)!;
  ok(a.version === 12 && a.golem.level === 5 && a.playSec === 0, `otomatik yuvada v${a.version}, Sv ${a.golem.level}`);
  // an existing auto slot is not overwritten by a stale legacy file
  const st2 = mem();
  writeSlot(AUTO, save(9, '2026-12-09T00:00:00Z'), st2);
  st2.data.set(LEGACY_KEY, JSON.stringify(save(2, '2026-11-01T00:00:00Z')));
  migrateLegacy(st2);
  ok(readSlot(AUTO, st2)!.golem.level === 9, 'var olan otomatik yuva ezilmez');
  // old versions open
  for (const v of [1, 4, 8, 10, 11]) ok(parseSave(JSON.stringify({ ...save(3, '2026-12-01T00:00:00Z'), version: v, playSec: undefined }))?.version === 12, `v${v} kayıt açılır → v12`);
}

// 4. "Devam Et" = newest slot; load picks the slot; new game = nothing
{
  const st = mem();
  writeSlot(AUTO, save(4, '2026-12-09T10:00:00Z'), st);
  writeSlot('1', save(6, '2026-12-09T12:00:00Z'), st);
  writeSlot('3', save(5, '2026-12-09T11:00:00Z'), st);
  ok(latestSlot(st)!.id === '1' && bootSave(null, st)!.golem.level === 6, 'Devam Et en son kaydedilen yuvayı seçer');
  ok(bootSave('3', st)!.golem.level === 5 && bootSave(AUTO, st)!.golem.level === 4, 'Yükle seçilen yuvayı açar');
  ok(bootSave('new', st) === null, 'Yeni Oyun kayıtsız başlar');
  ok(bootSave('2', st)!.golem.level === 6, 'boş yuva seçilirse en son yuva');
  ok(bootSave(null, mem()) === null, 'hiç kayıt yok → Devam Et yok');
  const sm = summaryOf(readSlot('1', st)!);
  ok(sm.level === 6, 'özet okunur');
}

// 5. manual save writes ONLY the chosen slot (Aşama 20: it used to write the auto slot too, two slots per manual save)
{
  const st = mem();
  writeSlot(AUTO, save(4, '2026-12-09T10:00:00Z'), st);
  writeSlot('2', save(5, '2026-12-09T10:30:00Z'), st);
  const before = [...st.data.entries()].map(([k, v]) => `${k}=${v}`).sort().join('|');
  ok(saveManual('3', save(9, '2026-12-09T12:00:00Z'), st), 'elle kayıt yuva 3');
  ok(readSlot('3', st)!.golem.level === 9 && readSlot(AUTO, st)!.golem.level === 4 && readSlot('2', st)!.golem.level === 5, 'elle kayıt yalnız seçilen yuvayı değiştirdi (otomatik ve diğer yuva aynı)');
  ok(st.data.size === 3, `elle kayıt sonrası 3 anahtar (iki yuva üretmedi): ${st.data.size}`);
  ok(!saveManual(AUTO, save(1, '2026-12-09T13:00:00Z'), st) && !saveManual('9', save(1, '2026-12-09T13:00:00Z'), st) && readSlot(AUTO, st)!.golem.level === 4, 'elle kayıt otomatik/bilinmeyen yuvaya yazmaz');
  const fresh = mem();
  saveManual('1', save(2, '2026-12-09T09:00:00Z'), fresh);
  ok(fresh.data.size === 1 && !fresh.data.has(slotKey(AUTO)), 'boş depoda elle kayıt otomatik yuva oluşturmaz');
  ok(before.length > 0, 'taban');
}

// 6. auto slot: one fixed slot, village-entry trigger with a cooldown; the 60 s / event triggers are gone
{
  const cd = SAVE_CFG.villageCooldownSec;
  ok(cd > 0 && !('autoSaveSec' in (savesJson as object)), `köy girişi bekleme süresi ${cd} sn (JSON); 60 sn zamanlayıcısı yok`);
  ok(villageSaveDue(-1e9, 0), 'ilk köy girişi kaydeder');
  ok(!villageSaveDue(100, 100 + cd - 1) && villageSaveDue(100, 100 + cd), 'bekleme süresi içinde sınırdan çıkıp girmek tekrar kaydetmez');
  const st = mem();
  writeSlot(AUTO, save(4, '2026-12-09T10:00:00Z'), st);
  writeSlot(AUTO, save(5, '2026-12-09T11:00:00Z'), st);
  ok(st.data.size === 1 && readSlot(AUTO, st)!.golem.level === 5, 'otomatik yuva tek ve kendi üzerine yazılır');
}
if (bad) process.exit(1);
