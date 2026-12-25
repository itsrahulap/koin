import { mkdirSync, writeFileSync } from 'node:fs';

const palettes = {
  indigo: ['#4F46E5', '#EEEDFD', '#F6F7FB', '#7C74FF', '#242A45'],
  teal: ['#0F766E', '#E3F4F1', '#F5F8F7', '#2DB5A8', '#12302D'],
  plum: ['#9D2B6B', '#FBEAF3', '#FAF7F9', '#D9589F', '#35192A'],
};
const theme = (name, dark) => {
  const [acc, soft, bg, dacc, dsoft] = palettes[name];
  return dark
    ? { acc: dacc, soft: dsoft, bg: '#0F1117', card: '#171A23', ink: '#F1F3F9', mute: '#9298AD', line: '#262B38', good: '#34D399', bad: '#FF7A7F', warn: '#FBBF24' }
    : { acc, soft, bg, card: '#FFFFFF', ink: '#141726', mute: '#6B7085', line: '#E6E8F0', good: '#0E9F6E', bad: '#E5484D', warn: '#D97706' };
};

const W = 360;
const esc = (s) => String(s).replace(/&/g, '&amp;').replace(/</g, '&lt;');

function screen(c, draw) {
  const out = [];
  let y = 28;
  const rect = (x, ry, w, h, fill, r = 0, extra = '') => out.push(`<rect x="${x}" y="${ry}" width="${w}" height="${h}" rx="${r}" fill="${fill}" ${extra}/>`);
  const text = (x, ty, s, { size = 14, fill = c.ink, weight = 400, anchor = 'start' } = {}) =>
    out.push(`<text x="${x}" y="${ty}" font-size="${size}" font-weight="${weight}" fill="${fill}" text-anchor="${anchor}">${esc(s)}</text>`);
  const bar = (x, by, w, p, fill = c.acc) => { rect(x, by, w, 6, c.line, 3); rect(x, by, (w * Math.min(p, 100)) / 100, 6, fill, 3); };
  const chipWidth = (s) => Math.round([...s].reduce((n, ch) => n + (ch.codePointAt(0) > 0x2000 ? 15 : 7), 0) + 26);

  const ui = {
    c, rect, text, bar,
    get y() { return y; },
    gap(n = 14) { y += n; },
    title(t, action = '') {
      y += 34;
      text(20, y, t, { size: 21, weight: 700 });
      if (action) text(W - 20, y, action, { size: 13, weight: 600, fill: c.acc, anchor: 'end' });
      y += 18;
    },
    label(t, fill = c.mute, x = 20) { y += 16; text(x, y, t, { size: 12, fill }); y += 4; },
    big(t, fill = c.ink) { y += 38; text(20, y, t, { size: 36, weight: 700, fill }); y += 6; },
    section(t) { y += 28; text(20, y, t, { size: 12, weight: 600, fill: c.mute }); y += 10; },
    rows(list) {
      const height = list.reduce((n, r) => n + (r.bar !== undefined ? 66 : 54), 12);
      rect(16, y, W - 32, height, c.card, 16);
      y += 6;
      list.forEach((r, i) => {
        const h = r.bar !== undefined ? 66 : 54;
        rect(28, y + 10, 34, 34, c.soft, 11);
        text(45, y + 33, r.icon, { size: 16, anchor: 'middle' });
        text(74, y + 24, r.title);
        text(74, y + 42, r.sub ?? '', { size: 12, fill: c.mute });
        text(W - 30, y + 32, r.value ?? '', { weight: 600, fill: r.color ?? c.ink, anchor: 'end' });
        if (r.bar !== undefined) bar(74, y + 52, W - 104, r.bar, r.barColor);
        y += h;
        if (i < list.length - 1) rect(74, y - 0.5, W - 102, 1, c.line);
      });
      y += 6;
    },
    subs(list) {
      for (const [a, b, color] of list) { y += 24; text(74, y, a, { size: 13, fill: color ?? c.mute }); text(W - 30, y, b, { size: 13, fill: c.mute, anchor: 'end' }); }
      y += 6;
    },
    chips(list, on = 0, soft = false) {
      let x = 20;
      for (const [i, s] of list.entries()) {
        const w = chipWidth(s);
        if (x + w > W - 16) { x = 20; y += 42; }
        const picked = i === on;
        rect(x, y, w, 34, picked ? (soft ? c.soft : c.acc) : c.card, 17, `stroke="${picked ? c.acc : c.line}"`);
        text(x + w / 2, y + 22, s, { size: 13, anchor: 'middle', fill: picked && !soft ? '#FFFFFF' : c.ink });
        x += w + 8;
      }
      y += 34;
    },
    segments(list, on) {
      const w = (W - 46) / list.length;
      rect(20, y, W - 40, 40, c.line, 12);
      list.forEach((s, i) => {
        if (i === on) rect(23 + i * w, y + 3, w, 34, c.card, 10);
        text(23 + i * w + w / 2, y + 25, s, { size: 13, anchor: 'middle', weight: i === on ? 600 : 400, fill: i === on ? c.ink : c.mute });
      });
      y += 40;
    },
    button(t) { rect(20, y, W - 40, 48, c.acc, 14); text(W / 2, y + 30, t, { weight: 600, fill: '#FFFFFF', anchor: 'middle' }); y += 48; },
  };

  const { nav, keypad } = draw(ui) ?? {};
  const bottom = nav !== undefined ? 76 : keypad ? 232 : 24;
  const H = Math.max(780, y + 20 + bottom);

  if (nav !== undefined) {
    const top = H - 72;
    rect(0, top, W, 72, c.card);
    rect(0, top, W, 1, c.line);
    [['⌂', 'Home', 40], ['≡', 'Activity', 108], ['◔', 'Insights', 252], ['◎', 'Budgets', 320]].forEach(([icon, label, x], i) => {
      const fill = i === nav ? c.acc : c.mute;
      text(x, top + 32, icon, { size: 20, fill, anchor: 'middle' });
      text(x, top + 52, label, { size: 11, fill, anchor: 'middle', weight: i === nav ? 700 : 400 });
    });
    rect(155, top + 11, 50, 50, c.acc, 17);
    text(180, top + 45, '+', { size: 28, fill: '#FFFFFF', anchor: 'middle' });
  }
  if (keypad) {
    ['1', '2', '3', '4', '5', '6', '7', '8', '9', '.', '0', '⌫'].forEach((k, i) =>
      text(70 + (i % 3) * 110, H - 196 + Math.floor(i / 3) * 52, k, { size: 24, anchor: 'middle' }));
  }

  return `<svg xmlns="http://www.w3.org/2000/svg" width="${W}" height="${H}" viewBox="0 0 ${W} ${H}" font-family="-apple-system, Roboto, sans-serif">
<clipPath id="f"><rect width="${W}" height="${H}" rx="32"/></clipPath>
<g clip-path="url(#f)">
<rect width="${W}" height="${H}" fill="${c.bg}"/>
<text x="24" y="24" font-size="12" font-weight="600" fill="${c.ink}">9:41</text>
${out.join('\n')}
</g>
</svg>
`;
}

const row = (icon, title, sub, value, extra = {}) => ({ icon, title, sub, value, ...extra });

const screens = [
  ['01-first-start', 'First start', (u) => {
    u.title('Welcome');
    u.label('Add your banks and cards. The first of each is');
    u.label('picked for you when you add a spend.');
    u.section('BANKS');
    u.rows([row('🏦', 'Salary bank', 'Default', '₹ 48,200')]);
    u.gap(10); u.chips(['+ Add bank'], -1);
    u.section('CREDIT CARDS');
    u.rows([row('💳', 'Everyday card', 'Default · bill on 15, due 5', '- 12,450', { color: u.c.bad })]);
    u.gap(10); u.chips(['+ Add card'], -1);
    u.gap(32); u.button('Start');
  }],
  ['02-home', 'Home', (u) => {
    const { c, rect, text } = u;
    u.title('December', '⚙ Settings');
    u.label('Spent this month');
    u.big('₹ 24,860');
    u.label('₹ 4,740 less than November', c.good);
    u.gap(16);
    [['🏦 Bank · 2', '₹ 70,500', c.ink, 16], ['💳 Credit card · 2', '- ₹ 15,630', c.bad, 186]].forEach(([a, b, color, x]) => {
      rect(x, u.y, 158, 72, c.card, 16);
      text(x + 14, u.y + 26, a, { size: 12, fill: c.mute });
      text(x + 14, u.y + 56, b, { size: 20, weight: 700, fill: color });
    });
    u.gap(84);
    u.rows([row('🧾', 'Card bill due 5 Jan', 'Everyday card', '₹ 9,800', { color: c.warn })]);
    u.section('RECENT');
    u.rows([row('🍽', 'Eating out', 'Food · Everyday card', '- 420'), row('⛽', 'Fuel', 'Travel · Salary bank', '- 1,200'), row('🛒', 'Groceries', 'Food · Salary bank', '- 860')]);
    return { nav: 0 };
  }],
  ['03-banks-and-cards', 'Banks and cards', (u) => {
    u.title('‹ Banks & cards', '+ Add');
    u.label('Bank total');
    u.big('₹ 70,500');
    u.gap();
    u.rows([row('🏦', 'Salary bank', '★ Default', '₹ 48,200'), row('🏦', 'Savings bank', 'Tap ★ to make default', '₹ 22,300')]);
    u.gap(10);
    u.label('Spent on cards');
    u.big('- ₹ 15,630', u.c.bad);
    u.gap();
    u.rows([row('💳', 'Everyday card', '★ Default · limit 80,000', '- 12,450', { color: u.c.bad, bar: 16 }), row('💳', 'Travel card', 'Limit 50,000', '- 3,180', { color: u.c.bad, bar: 6 })]);
    return { nav: 0 };
  }],
  ['04-add-spend', 'Add a spend', (u) => {
    const { c, text } = u;
    u.title('✕', 'Save');
    u.segments(['Expense', 'Income', 'Transfer'], 0);
    u.gap(46); text(W / 2, u.y, '₹ 420', { size: 40, weight: 700, anchor: 'middle' });
    u.gap(22); text(W / 2, u.y, 'Today · add note', { size: 12, fill: c.mute, anchor: 'middle' });
    u.section('PAID FROM');
    u.segments(['🏦 Bank', '💳 Credit card'], 1);
    u.gap(10); u.chips(['Everyday card', 'Travel card'], 0, true);
    u.section('CATEGORY');
    u.chips(['🍽 Food', '🏠 Home', '🚗 Travel', '🛍 Shopping', '⋯ Other']);
    u.section('SUBCATEGORY');
    u.chips(['Eating out', 'Groceries', 'Snacks'], 0, true);
    return { keypad: true };
  }],
  ['05-activity', 'Activity', (u) => {
    u.title('Activity', '‹ Dec 2026 ›');
    u.chips(['All', '🏦 Bank', '💳 Card', 'Category ▾']);
    u.section('TODAY · - ₹ 2,480');
    u.rows([row('🍽', 'Eating out', 'Everyday card', '- 420'), row('⛽', 'Fuel', 'Salary bank', '- 1,200'), row('🛒', 'Groceries', 'Salary bank', '- 860')]);
    u.section('22 DEC · - ₹ 640');
    u.rows([row('🚕', 'Cab', 'Everyday card', '- 640')]);
    u.section('1 DEC · + ₹ 58,500');
    u.rows([row('💼', 'Salary', 'Salary bank', '+ 65,000', { color: u.c.good }), row('🏠', 'Rent', 'Salary bank', '- 6,500')]);
    return { nav: 1 };
  }],
  ['06-insights', 'Insights', (u) => {
    const { c, rect, text } = u;
    u.title('Insights', '‹ Dec 2026 ›');
    rect(16, u.y, W - 32, 196, c.card, 16);
    text(30, u.y + 26, 'Spent', { size: 12, fill: c.mute });
    text(30, u.y + 54, '₹ 24,860', { size: 24, weight: 700 });
    [['Jul', 31.2], ['Aug', 28.4], ['Sep', 33.9], ['Oct', 27.1], ['Nov', 29.6], ['Dec', 24.9]].forEach(([m, v], i) => {
      const x = 32 + i * 50, h = v * 2.8, base = u.y + 170;
      rect(x, base - h, 34, h, i === 5 ? c.acc : c.soft, 7);
      text(x + 17, base + 18, m, { size: 11, fill: c.mute, anchor: 'middle' });
    });
    u.gap(196);
    u.section('WHERE IT WENT');
    u.rows([row('🍽', 'Food', '33%', '8,240', { bar: 33 })]);
    u.subs([['Groceries', '4,100'], ['Eating out', '3,020'], ['Snacks', '1,120']]);
    u.gap(8);
    u.rows([row('🏠', 'Home', '30%', '7,500', { bar: 30 }), row('🚗', 'Travel', '19%', '4,620', { bar: 19 }), row('🛍', 'Shopping', '13%', '3,300', { bar: 13 }), row('⋯', 'Other', '5%', '1,200', { bar: 5 })]);
    return { nav: 2 };
  }],
  ['07-budgets', 'Budgets', (u) => {
    const { c, rect, text, bar } = u;
    u.title('Budgets', '+ New');
    rect(16, u.y, W - 32, 124, c.card, 16);
    text(30, u.y + 26, 'Total · 7 days left', { size: 12, fill: c.mute });
    text(30, u.y + 66, '₹ 10,140', { size: 36, weight: 700 });
    text(30, u.y + 90, 'left of 35,000 · about ₹ 1,448 a day', { size: 12, fill: c.mute });
    bar(30, u.y + 104, W - 60, 71);
    u.gap(138);
    u.rows([
      row('🍽', 'Food', '8,240 of 9,000', '760 left', { bar: 92, barColor: c.warn }),
      row('🚗', 'Travel', '4,620 of 4,000', '620 over', { color: c.bad, bar: 100, barColor: c.bad }),
      row('🛍', 'Shopping', '3,300 of 5,000', '1,700 left', { bar: 66 }),
    ]);
    return { nav: 3 };
  }],
  ['08-card-billing', 'Card billing', (u) => {
    const { c, rect, text, bar } = u;
    u.title('‹ Everyday card', 'Edit');
    u.label('Total spent on card');
    u.big('- ₹ 12,450', c.bad);
    u.label('₹ 67,550 available of 80,000');
    u.gap(6); bar(20, u.y, W - 40, 16);
    u.gap(22);
    rect(16, u.y, W - 32, 138, c.card, 16);
    text(30, u.y + 26, 'Bill of 15 Dec · due 5 Jan (12 days)', { size: 12, fill: c.mute });
    text(30, u.y + 66, '₹ 9,800', { size: 34, weight: 700 });
    rect(30, u.y + 84, 190, 40, c.acc, 20);
    text(125, u.y + 109, 'Pay from Salary bank', { size: 13, weight: 600, fill: '#FFFFFF', anchor: 'middle' });
    rect(228, u.y + 84, 100, 40, c.card, 20, `stroke="${c.line}"`);
    text(278, u.y + 109, 'Mark paid', { size: 13, anchor: 'middle' });
    u.gap(138);
    u.section('NOT BILLED YET · ₹ 2,650');
    u.rows([row('🍽', 'Eating out', '24 Dec', '- 420'), row('🚕', 'Cab', '22 Dec', '- 640'), row('🛍', 'Clothes', '18 Dec', '- 1,590')]);
    return { nav: 0 };
  }],
  ['09-categories', 'Categories', (u) => {
    u.title('‹ Categories', '+ Add');
    u.segments(['Spend', 'Income'], 0);
    u.gap();
    u.rows([row('🍽', 'Food', 'Groceries, Eating out, Snacks', '▾')]);
    u.subs([['Groceries', '✎'], ['Eating out', '✎'], ['Snacks', '✎'], ['+ Add subcategory', '', u.c.acc]]);
    u.gap();
    u.rows([row('🏠', 'Home', 'Rent, Bills', '›'), row('🚗', 'Travel', 'Fuel, Cab', '›'), row('🛍', 'Shopping', 'Clothes, Electronics', '›'), row('⋯', 'Other', 'Cannot be deleted', '')]);
  }],
];

const sections = [];
for (const name of Object.keys(palettes)) {
  for (const dark of [false, true]) {
    const folder = `${name}-${dark ? 'dark' : 'light'}`;
    mkdirSync(folder, { recursive: true });
    for (const [file, , draw] of screens) writeFileSync(`${folder}/${file}.svg`, screen(theme(name, dark), draw));
    sections.push(`<h2 id="${folder}">${name} · ${dark ? 'dark' : 'light'}</h2>
<main>${screens.map(([file, label], i) => `<figure><figcaption>${i + 1}. ${label}</figcaption><a href="${folder}/${file}.svg"><img src="${folder}/${file}.svg" alt="${label}" width="320"></a></figure>`).join('')}</main>`);
  }
}

writeFileSync('index.html', `<!doctype html>
<html lang="en">
<meta charset="utf-8">
<title>Kasu Lite screens</title>
<style>body{margin:0;padding:24px;background:#D9DCE5;color:#141726;font:14px -apple-system,sans-serif}h2{text-transform:capitalize}main{display:flex;flex-wrap:wrap;gap:24px;align-items:flex-start}figure{margin:0}figcaption{font-weight:600;margin-bottom:8px}img{display:block;height:auto}nav a{margin-right:14px;text-transform:capitalize}</style>
<h1>Kasu Lite</h1>
<nav>${Object.keys(palettes).flatMap((n) => [`${n}-light`, `${n}-dark`]).map((f) => `<a href="#${f}">${f.replace('-', ' ')}</a>`).join('')}</nav>
${sections.join('\n')}
`);
