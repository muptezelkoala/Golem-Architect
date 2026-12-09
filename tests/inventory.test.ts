// Aşama 18: inventory window data (grid items, badges, detail card, Tak/Çıkar, sources) + icon glyphs.
import { DEFAULT_LOADOUT, LIMBS, MATERIALS } from '../src/sim/data';
import { itemDetail, limbItems, materialItems } from '../src/ui/inventoryView';
import { MATERIAL_GLYPHS } from '../src/ui/icons';
import { SLOTS } from '../src/sim/data';

let bad = 0;
const ok = (c: boolean, m: string) => {
  console.log(`${c ? 'ok  ' : 'FAIL'} inventory: ${m}`);
  if (!c) bad++;
};
const spare = LIMBS.find((l) => !Object.values(DEFAULT_LOADOUT).includes(l.id))!;
const items = limbItems([spare.id, spare.id], DEFAULT_LOADOUT, SLOTS);
ok(items.filter((i) => i.worn).length === 6 && items.filter((i) => !i.worn).length === 1 && items.find((i) => !i.worn)!.count === 2, '6 takılı + aynı uzuv tek hücre, rozet 2');
ok(itemDetail(items.find((i) => !i.worn)!, () => []).action === 'equip' && itemDetail(items[0], () => []).action === 'unequip', 'Tak / Çıkar');
const mats = materialItems({ wood: 5 });
ok(mats.length === MATERIALS.length && mats[0].count === 5, 'malzeme ızgarası: hepsi, rozet = taşınan');
ok(itemDetail(mats[0], () => ['Goblin']).sources[0] === 'Goblin' && itemDetail(mats[0], () => []).action === null, 'malzeme detayı: gözlenen kaynak, eylem yok');
ok(MATERIALS.every((m) => MATERIAL_GLYPHS[m.id]) && !!MATERIAL_GLYPHS.gold, 'her malzeme + altın için ikon');
if (bad) process.exit(1);
