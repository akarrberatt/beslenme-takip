// Kullanim: node tool/foods/build_foods.mjs <usda_sr_legacy_csv_klasoru> <cikti.json>
// USDA FoodData Central SR Legacy (2018-04, kamu malidir) CSV'sini okur; foods_def.mjs'deki
// secimler icin kcal/protein/karb/yag degerlerini fdc_id ile ceker. Uyduruk deger yazmaz:
// bulunamayan fdc_id'de hata verip durur.
import fs from 'node:fs';
import { direct, recipes } from './foods_def.mjs';

const [dir, out] = process.argv.slice(2);
if (!dir || !out) { console.error('kullanim: build_foods.mjs <usda_klasoru> <cikti.json>'); process.exit(2); }

const csv = (f) => fs.readFileSync(`${dir}/${f}`, 'utf8').split(/\r?\n/).slice(1).filter(Boolean).map((l) => l.slice(1, -1).split('","'));
const usda = new Map();
for (const r of csv('food.csv')) usda.set(r[0], { desc: r[2] });
const want = { 1003: 'protein', 1004: 'yag', 1005: 'karb', 1008: 'kcal' };
for (const r of csv('food_nutrient.csv')) {
  const k = want[r[2]]; const f = usda.get(r[1]);
  if (k && f) f[k] = parseFloat(r[3]);
}
const get = (fdc) => {
  const f = usda.get(String(fdc));
  if (!f || ['kcal', 'protein', 'karb', 'yag'].some((k) => typeof f[k] !== 'number')) throw new Error(`USDA kaydi eksik: ${fdc}`);
  return f;
};
const r1 = (x) => Math.round(x * 10) / 10;
const ids = new Set();
const foods = [];
const push = (f) => { if (ids.has(f.id)) throw new Error(`yinelenen id: ${f.id}`); ids.add(f.id); foods.push(f); };

for (const [id, ad, kategori, fdc, porsiyonlar, not] of direct) {
  const u = get(fdc);
  push({
    id, ad, kategori, kcal: Math.round(u.kcal), protein: r1(u.protein), karb: r1(u.karb), yag: r1(u.yag),
    porsiyonlar, kaynak: `USDA FDC ${fdc} (SR Legacy: ${u.desc.replace(/"+/g, '"')})${not ? `; not: ${not}` : ''}`,
  });
}
for (const [id, ad, kategori, parts, total, porsiyonlar] of recipes) {
  const sum = { kcal: 0, protein: 0, karb: 0, yag: 0 };
  const label = [];
  for (const [fdc, g, tag] of parts) {
    if (fdc === null) { label.push(`${g} g ${tag}`); continue; }
    const u = get(fdc);
    for (const k of Object.keys(sum)) sum[k] += (u[k] * g) / 100;
    label.push(`${g} g ${u.desc.split(',')[0].toLowerCase()} (FDC ${fdc})`);
  }
  const k = 100 / total;
  push({
    id, ad, kategori, kcal: Math.round(sum.kcal * k), protein: r1(sum.protein * k), karb: r1(sum.karb * k), yag: r1(sum.yag * k),
    porsiyonlar, kaynak: `hesaplanmış: ${label.join(' + ')}; pişmiş toplam ${total} g (tahmini verim)`,
  });
}
const doc = {
  surum: 1,
  aciklama: 'Değerler 100 g başına. Kaynak: USDA FoodData Central SR Legacy (2018-04, kamu malı); tarifler bileşenlerinden hesaplanmıştır.',
  besinler: foods,
};
fs.writeFileSync(out, JSON.stringify(doc, null, 1) + '\n');
console.log(`${foods.length} besin yazildi (${direct.length} dogrudan, ${recipes.length} hesaplanmis) -> ${out}`);
