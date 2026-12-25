import { writeFileSync } from 'node:fs';

const t = { hero: '#24424D', heroMute: '#A9BFC6', mute: '#6D737D', ink: '#111418', soft: '#F4F5F8', a: '#CFC3F2', b: '#CDF267', c: '#82D08B', d: '#F8EFE7', good: '#23804A' };
let out = [];
const rect = (x, y, w, h, fill, r = 0) => out.push(`<rect x="${x}" y="${y}" width="${w}" height="${h}" rx="${r}" fill="${fill}"/>`);
const text = (x, y, s, size = 13, { fill = t.ink, w = 400, a = 'start' } = {}) => out.push(`<text x="${x}" y="${y}" font-size="${size}" font-weight="${w}" fill="${fill}" text-anchor="${a}">${s.replace(/&/g, '&amp;')}</text>`);
const mid = (x, y, s, size, o = {}) => text(x, y, s, size, { ...o, a: 'middle' });
const end = (x, y, s, size, o = {}) => text(x, y, s, size, { ...o, a: 'end' });
const pill = (x, y, w, s, on) => { rect(x, y, w, 30, on ? t.hero : t.soft, 15); mid(x + w / 2, y + 20, s, 12, { fill: on ? '#fff' : t.ink, w: on ? 600 : 400 }); };
const row = (y, color, title, sub, amount, income) => { rect(20, y, 320, 58, t.soft, 18); rect(32, y + 11, 36, 36, color, 12); mid(50, y + 34, title[0], 13, { w: 700 }); text(80, y + 26, title, 13, { w: 600 }); text(80, y + 43, sub, 11, { fill: t.mute }); end(326, y + 34, amount, 13, { w: 700, fill: income ? t.good : t.ink }); };
const head = (y, label, total) => { text(24, y, label, 13, { w: 600 }); end(336, y, total, 13, { fill: t.mute }); };
const filters = (y) => { pill(20, y, 52, 'All', true); pill(80, y, 60, 'Bank'); pill(148, y, 60, 'Card'); pill(216, y, 104, 'Category ▾'); };
const nav = () => { rect(16, 694, 328, 66, t.hero, 28); [['Home', 52], ['Activity', 112], ['Insights', 248], ['Budgets', 308]].forEach(([s, x]) => mid(x, 732, s, 11, { fill: s === 'Activity' ? t.b : t.heroMute })); out.push(`<circle cx="180" cy="727" r="26" fill="${t.b}"/>`); mid(180, 736, '+', 26); };
const list = (y) => { head(y, 'Today', '- ₹690.50'); row(y + 12, t.a, 'Restaurant', 'Food & Drinks · Demo Bank', '- ₹340'); row(y + 78, t.d, 'Shopping', 'Visa', '- ₹100.50'); row(y + 144, t.d, 'Other', 'HDFC', '+ ₹5 000', true); head(y + 228, 'Dec 22', '- ₹2 000'); row(y + 240, t.c, 'Vehicle', 'Demo Bank · Fuel', '- ₹2 000'); };
const save = (name, body) => { out = []; rect(0, 0, 360, 780, '#fff'); body(); writeFileSync(`${name}.svg`, `<svg xmlns="http://www.w3.org/2000/svg" width="360" height="780" viewBox="0 0 360 780" font-family="-apple-system, Helvetica, sans-serif"><clipPath id="c"><rect width="360" height="780" rx="34"/></clipPath><g clip-path="url(#c)">${out.join('')}</g></svg>\n`); };

save('a-tabs', () => {
  text(24, 70, 'Activity', 24, { w: 700 });
  rect(20, 92, 320, 38, t.soft, 19);
  rect(150, 95, 62, 32, t.hero, 16);
  ['Day', 'Week', 'Month', 'Year', 'All'].forEach((s, i) => mid(53 + i * 64, 116, s, 12, { fill: i === 2 ? '#fff' : t.ink, w: i === 2 ? 600 : 400 }));
  mid(36, 166, '‹', 22); mid(324, 166, '›', 22);
  mid(180, 162, 'December 2026', 15, { w: 700 });
  mid(180, 182, 'Spent ₹10 869.50 · In ₹90 000', 12, { fill: t.mute });
  filters(200);
  list(264);
  nav();
});

save('b-picker', () => {
  text(24, 70, 'Activity', 24, { w: 700 });
  rect(204, 48, 136, 32, t.soft, 16); mid(272, 69, 'December ▾', 12, { w: 600 });
  text(24, 110, 'Spent', 12, { fill: t.mute }); text(24, 140, '₹10 869.50', 28, { w: 700 });
  filters(160);
  list(224);
  out.push('<rect width="360" height="780" fill="#000" fill-opacity="0.4"/>');
  rect(0, 400, 360, 400, '#fff', 28);
  rect(160, 412, 40, 4, t.soft, 2);
  text(24, 446, 'Show', 18, { w: 700 });
  [['Day', 'Today, Dec 24'], ['Week', 'Dec 20 - 26'], ['Month', 'December 2026'], ['Year', '2026'], ['All time', 'Since July 2026'], ['Custom', 'Pick two dates']].forEach(([s, sub], i) => {
    const y = 462 + i * 50;
    if (i === 2) rect(16, y, 328, 46, t.soft, 16);
    text(32, y + 28, s, 14, { w: i === 2 ? 700 : 400 }); end(328, y + 28, sub, 12, { fill: t.mute });
  });
});

save('c-chart', () => {
  rect(0, 0, 360, 372, t.hero, 0);
  text(24, 62, 'Activity', 20, { w: 700, fill: '#fff' });
  ['D', 'W', 'M', 'Y', 'All'].forEach((s, i) => { const x = 170 + i * 34; if (i === 2) rect(x, 42, 32, 28, t.b, 14); mid(x + 16, 61, s, 12, { fill: i === 2 ? t.ink : t.heroMute, w: 600 }); });
  mid(36, 108, '‹', 22, { fill: '#fff' }); mid(324, 108, '›', 22, { fill: '#fff' });
  mid(180, 104, 'December 2026', 13, { fill: t.heroMute });
  mid(180, 148, '₹10 869.50', 34, { w: 700, fill: '#fff' });
  mid(180, 170, 'In ₹90 000 · ₹560.50 more than November', 11, { fill: t.heroMute });
  [20, 62, 34, 48, 90, 28, 56, 40, 24, 70, 36, 80].forEach((h, i) => rect(32 + i * 25, 300 - h, 16, h, i === 11 ? t.b : '#3F5C66', 6));
  text(32, 318, '1', 10, { fill: t.heroMute }); end(323, 318, '24', 10, { fill: t.heroMute });
  mid(180, 348, 'Tap a bar to see that day', 11, { fill: t.heroMute });
  filters(388);
  list(450);
  nav();
});

writeFileSync('index.html', `<!doctype html><meta charset="utf-8"><title>Activity options</title><body style="margin:0;padding:32px;background:#e9ebef;font-family:-apple-system,sans-serif;display:flex;flex-wrap:wrap;gap:32px">${[['a-tabs', 'A · Tabs'], ['b-picker', 'B · Picker'], ['c-chart', 'C · Chart']].map(([f, l]) => `<figure style="margin:0"><img src="${f}.svg" width="360" alt="${l}"><figcaption style="padding-top:8px;text-align:center">${l}</figcaption></figure>`).join('')}`);
