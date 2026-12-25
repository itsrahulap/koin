import { mkdirSync, writeFileSync } from 'node:fs';

const themes = {
  pine: { label: 'Pine and lavender', hero: '#24424D', onHero: '#FFFFFF', heroMute: '#A9BFC6', sheet: '#FFFFFF', soft: '#F4F5F9', ink: '#111418', mute: '#7A8089', a: '#CFC3F2', b: '#CDF267', c: '#82D08B', d: '#F8EFE7', btn: '#24424D', onBtn: '#FFFFFF', nav: '#24424D', navOn: '#CDF267', bad: '#C2413B', good: '#23804A', warn: '#A86412' },
  mint: { label: 'Mint and cream', hero: '#BFD9CB', onHero: '#171A18', heroMute: '#4C5C54', sheet: '#F7F6EF', soft: '#FFFFFF', ink: '#171A18', mute: '#70756F', a: '#E8DC84', b: '#B5D3C4', c: '#DAD5BC', d: '#EEECDD', btn: '#1F1F1F', onBtn: '#FFFFFF', nav: '#1F1F1F', navOn: '#E8DC84', bad: '#B23A32', good: '#1F7A4D', warn: '#8F5A0A' },
  mono: { label: 'Black and pastel', hero: '#0B0B0C', onHero: '#FFFFFF', heroMute: '#9A9AA0', sheet: '#FFFFFF', soft: '#F6F4F1', ink: '#0B0B0C', mute: '#77777F', a: '#E3DDEE', b: '#C9E1DC', c: '#EFEBE5', d: '#F3E4D7', btn: '#0B0B0C', onBtn: '#FFFFFF', nav: '#FFFFFF', navOn: '#0B0B0C', bad: '#BC3D36', good: '#1F7A4D', warn: '#99610C' },
};

const icons = {
  bank: 'M3 10l9-6 9 6M5 10v8M10 10v8M14 10v8M19 10v8M3 20h18',
  card: 'M3 7a2 2 0 012-2h14a2 2 0 012 2v10a2 2 0 01-2 2H5a2 2 0 01-2-2zM3 10h18M7 15h4',
  food: 'M7 3v8M4 3v5a3 3 0 006 0V3M7 11v10M17 21V3c-3 2-4 5-4 9h4',
  car: 'M4 16V12l2-5h12l2 5v4zM4 12h16M7 16v3M17 16v3',
  cart: 'M3 4h3l2 11h10l2-8H7M10 20h.01M17 20h.01',
  home: 'M4 11l8-7 8 7M6 10v10h12V10',
  bag: 'M5 8h14l-1 13H6zM9 9V6a3 3 0 016 0v3',
  work: 'M4 8h16v12H4zM9 8V5h6v3M4 13h16',
  bill: 'M6 3h12v18l-3-2-3 2-3-2-3 2zM9 8h6M9 12h6',
  more: 'M5 12h.01M12 12h.01M19 12h.01',
  grid: 'M5 5h5v5H5zM14 5h5v5h-5zM5 14h5v5H5zM14 14h5v5h-5z',
  list: 'M8 6h12M8 12h12M8 18h12M4 6h.01M4 12h.01M4 18h.01',
  pie: 'M12 3a9 9 0 109 9h-9z M15 3.5A9 9 0 0120.500 9H15z',
  target: 'M12 3a9 9 0 100 18 9 9 0 000-18zM12 8a4 4 0 100 8 4 4 0 000-8z',
  back: 'M19 12H5M11 6l-6 6 6 6',
  close: 'M6 6l12 12M18 6L6 18',
  chevron: 'M9 6l6 6-6 6',
};

const W = 360;
const esc = (s) => String(s).replace(/&/g, '&amp;').replace(/</g, '&lt;');

function screen(t, draw) {
  const out = [];
  let y = 0;
  const rect = (x, ry, w, h, fill, r = 0, extra = '') => out.push(`<rect x="${x}" y="${ry}" width="${w}" height="${h}" rx="${r}" fill="${fill}" ${extra}/>`);
  const circle = (cx, cy, r, fill, extra = '') => out.push(`<circle cx="${cx}" cy="${cy}" r="${r}" fill="${fill}" ${extra}/>`);
  const text = (x, ty, s, { size = 14, fill = t.ink, weight = 400, anchor = 'start', spacing = 0 } = {}) =>
    out.push(`<text x="${x}" y="${ty}" font-size="${size}" font-weight="${weight}" fill="${fill}" text-anchor="${anchor}" letter-spacing="${spacing}">${esc(s)}</text>`);
  const icon = (name, x, iy, size = 22, color = t.ink) =>
    out.push(`<path d="${icons[name]}" transform="translate(${x} ${iy}) scale(${size / 24})" fill="none" stroke="${color}" stroke-width="1.9" stroke-linecap="round" stroke-linejoin="round"/>`);
  const bar = (x, by, w, p, fill = t.hero, track = '#0000001A') => { rect(x, by, w, 6, track, 3); rect(x, by, (w * Math.min(p, 100)) / 100, 6, fill, 3); };
  const textWidth = (s, size) => [...s].length * size * 0.55;
  const status = (color) => text(24, 26, '9:41', { size: 12, weight: 600, fill: color });

  const ui = {
    t, rect, circle, text, icon, bar, status,
    get y() { return y; },
    set y(v) { y = v; },
    hero(height, { title, big, note, back, close, action } = {}) {
      rect(0, 0, W, height + 40, t.hero);
      circle(326, 34, 58, t.a, 'opacity="0.35"');
      circle(286, 4, 30, t.b, 'opacity="0.5"');
      status(t.onHero);
      let hy = 62;
      if (back || close) icon(back ? 'back' : 'close', 20, 44, 24, t.onHero);
      if (action) { rect(W - 20 - textWidth(action, 13) - 24, 42, textWidth(action, 13) + 24, 30, t.sheet, 15); text(W - 32, 62, action, { size: 13, weight: 600, anchor: 'end' }); }
      if (back || close) hy = 100;
      text(24, hy + 6, title, { size: 17, weight: 600, fill: t.onHero });
      if (big) text(24, hy + 52, big, { size: 40, weight: 700, fill: t.onHero, spacing: -1 });
      if (note) text(24, hy + 76, note, { size: 12, fill: t.heroMute });
      rect(0, height, W, 60, t.sheet, 28);
      out.push(`<rect x="0" y="${height + 32}" width="${W}" height="4000" fill="${t.sheet}"/>`);
      y = height + 14;
    },
    heading(label, more = '') {
      y += 30;
      text(24, y, label, { size: 17, weight: 700 });
      if (more) text(W - 24, y, more, { size: 12, fill: t.mute, anchor: 'end' });
      y += 14;
    },
    row({ icon: name, tile, title, sub, value, color, percent, barColor }) {
      const h = percent === undefined ? 62 : 74;
      rect(20, y, W - 40, h, t.soft, 16);
      rect(32, y + 12, 38, 38, tile ?? t.a, 12);
      icon(name, 40, y + 20, 22, '#111418');
      text(82, y + 28, title, { weight: 600 });
      text(82, y + 46, sub ?? '', { size: 11, fill: t.mute });
      text(W - 34, y + 36, value ?? '', { weight: 700, fill: color ?? t.ink, anchor: 'end' });
      if (percent !== undefined) bar(82, y + 58, W - 116, percent, barColor ?? t.hero === '#BFD9CB' ? (barColor ?? '#1F1F1F') : t.hero);
      y += h + 8;
    },
    chips(list, on = 0, soft = false) {
      let x = 20;
      for (const [i, s] of list.entries()) {
        const w = Math.round(textWidth(s, 13) + 28);
        if (x + w > W - 16) { x = 20; y += 42; }
        const picked = i === on;
        rect(x, y, w, 34, picked ? (soft ? t.a : t.btn) : t.soft, 17);
        text(x + w / 2, y + 22, s, { size: 13, anchor: 'middle', weight: picked ? 600 : 400, fill: picked && !soft ? t.onBtn : t.ink });
        x += w + 8;
      }
      y += 34;
    },
    segments(list, on) {
      const w = (W - 46) / list.length;
      rect(20, y, W - 40, 42, t.soft, 21);
      list.forEach((s, i) => {
        if (i === on) rect(23 + i * w, y + 3, w, 36, t.btn, 18);
        text(23 + i * w + w / 2, y + 26, s, { size: 13, anchor: 'middle', weight: i === on ? 600 : 400, fill: i === on ? t.onBtn : t.mute });
      });
      y += 42;
    },
    button(label, x = 20, w = W - 40) { rect(x, y, w, 52, t.btn, 18); text(x + w / 2, y + 32, label, { weight: 600, fill: t.onBtn, anchor: 'middle' }); y += 52; },
    tile(x, ty, w, h, fill, name, title, value, note) {
      rect(x, ty, w, h, fill, 20);
      rect(x + 14, ty + 14, 36, 36, '#FFFFFF', 12);
      icon(name, x + 21, ty + 21, 22, '#111418');
      text(x + 14, ty + 74, title, { size: 12, fill: '#3A3F45' });
      text(x + 14, ty + 98, value, { size: 20, weight: 700, fill: '#111418' });
      text(x + 14, ty + 116, note, { size: 11, fill: '#3A3F45' });
    },
  };

  const { nav, keypad, height } = draw(ui) ?? {};
  const bottom = nav !== undefined ? 96 : keypad ? 224 : 20;
  const H = height ?? Math.max(780, y + 16 + bottom);

  if (nav !== undefined) {
    const top = H - 80;
    rect(16, top, W - 32, 62, t.nav, 24, t.nav === '#FFFFFF' ? 'stroke="#E7E5E2"' : '');
    const off = t.nav === '#FFFFFF' ? '#A2A2A8' : '#FFFFFF99';
    const on = t.navOn;
    [['grid', 'Home', 54], ['list', 'Activity', 112], ['pie', 'Insights', 248], ['target', 'Budgets', 306]].forEach(([name, label, x], i) => {
      icon(name, x - 11, top + 10, 22, i === nav ? on : off);
      text(x, top + 50, label, { size: 10, anchor: 'middle', fill: i === nav ? on : off, weight: i === nav ? 700 : 400 });
    });
    circle(180, top + 31, 25, t.b);
    text(180, top + 40, '+', { size: 28, fill: '#111418', anchor: 'middle' });
  }
  if (keypad) {
    ['1', '2', '3', '4', '5', '6', '7', '8', '9', '.', '0', '⌫'].forEach((k, i) =>
      text(70 + (i % 3) * 110, H - 186 + Math.floor(i / 3) * 50, k, { size: 24, weight: 500, anchor: 'middle' }));
  }

  return `<svg xmlns="http://www.w3.org/2000/svg" width="${W}" height="${H}" viewBox="0 0 ${W} ${H}" font-family="-apple-system, Roboto, sans-serif">
<clipPath id="f"><rect width="${W}" height="${H}" rx="34"/></clipPath>
<g clip-path="url(#f)">
<rect width="${W}" height="${H}" fill="${t.sheet}"/>
${out.join('\n')}
</g>
</svg>
`;
}

const screens = [
  ['01-first-start', 'First start', (u) => {
    const { t, rect, circle, text } = u;
    rect(0, 0, W, 780, t.hero);
    circle(96, 40, 150, t.b);
    circle(322, 160, 62, t.c);
    circle(180, 318, 150, t.a);
    circle(26, 30, 30, t.d);
    rect(88, 368, 26, 26, t.b, 3, 'transform="rotate(45 101 381)"');
    rect(306, 56, 22, 22, '#FFFFFF', 2, 'transform="rotate(45 317 67)"');
    u.status('#111418');
    text(28, 540, 'Know where', { size: 34, weight: 700, fill: t.onHero, spacing: -1 });
    text(28, 580, 'your money goes', { size: 34, weight: 700, fill: t.onHero, spacing: -1 });
    text(28, 614, 'Add your banks and cards once.', { size: 13, fill: t.heroMute });
    text(28, 634, 'The first of each is picked for you.', { size: 13, fill: t.heroMute });
    u.y = 690;
    u.button('Get started', 28, W - 56);
    return { height: 780 };
  }],
  ['02-home', 'Home', (u) => {
    const { t } = u;
    u.hero(176, { title: 'Spent in December', big: '₹ 24,860', note: '₹ 4,740 less than November', action: 'Settings' });
    u.y += 14;
    u.tile(20, u.y, 154, 130, t.a, 'bank', 'Bank · 2', '₹ 70,500', 'Tap to see each');
    u.tile(186, u.y, 154, 130, t.d, 'card', 'Credit card · 2', '- 15,630', '9,800 due 5 Jan');
    u.y += 134;
    u.heading('Card bill', 'in 12 days');
    u.row({ icon: 'bill', tile: t.b, title: 'Everyday card', sub: 'Due 5 Jan', value: '₹ 9,800', color: t.warn });
    u.heading('Recent', 'See all');
    u.row({ icon: 'food', tile: t.a, title: 'Eating out', sub: 'Food · Everyday card', value: '- 420' });
    u.row({ icon: 'car', tile: t.c, title: 'Fuel', sub: 'Travel · Salary bank', value: '- 1,200' });
    u.row({ icon: 'cart', tile: t.b, title: 'Groceries', sub: 'Food · Salary bank', value: '- 860' });
    return { nav: 0 };
  }],
  ['03-banks-and-cards', 'Banks and cards', (u) => {
    const { t } = u;
    u.hero(196, { title: 'Bank total', big: '₹ 70,500', note: '2 banks · card spend - ₹ 15,630', back: true, action: '+ Add' });
    u.heading('Banks', '★ is the default');
    u.row({ icon: 'bank', tile: t.a, title: 'Salary bank ★', sub: 'Default', value: '₹ 48,200' });
    u.row({ icon: 'bank', tile: t.c, title: 'Savings bank', sub: 'Tap ★ to make default', value: '₹ 22,300' });
    u.heading('Credit cards', '- ₹ 15,630');
    u.row({ icon: 'card', tile: t.d, title: 'Everyday card ★', sub: 'Limit 80,000', value: '- 12,450', color: t.bad, percent: 16 });
    u.row({ icon: 'card', tile: t.b, title: 'Travel card', sub: 'Limit 50,000', value: '- 3,180', color: t.bad, percent: 6 });
    return { nav: 0 };
  }],
  ['04-add-spend', 'Add a spend', (u) => {
    const { t, text } = u;
    u.hero(216, { title: 'New spend', big: '₹ 420', note: 'Today · add note', close: true, action: 'Save' });
    u.y += 8;
    u.segments(['Expense', 'Income', 'Transfer'], 0);
    u.heading('Paid from');
    u.segments(['Bank', 'Credit card'], 1);
    u.y += 10; u.chips(['Everyday card', 'Travel card'], 0, true);
    u.heading('Category');
    u.chips(['Food', 'Home', 'Travel', 'Shopping', 'Other']);
    u.heading('Subcategory');
    u.chips(['Eating out', 'Groceries', 'Snacks'], 0, true);
    return { keypad: true };
  }],
  ['05-activity', 'Activity', (u) => {
    const { t, rect, text } = u;
    u.hero(202, { title: 'Activity', big: '- ₹ 24,860', note: 'December 2026' });
    ['Mo 21', 'Tu 22', 'We 23', 'Th 24', 'Fr 25'].forEach((d, i) => {
      const [name, num] = d.split(' '), x = 24 + i * 64, on = i === 3;
      rect(x, u.y + 6, 56, 62, on ? t.btn : t.soft, 18);
      text(x + 28, u.y + 29, name.toUpperCase(), { size: 10, anchor: 'middle', fill: on ? t.onBtn : t.mute });
      text(x + 28, u.y + 51, num, { size: 16, weight: 700, anchor: 'middle', fill: on ? t.onBtn : t.ink });
    });
    u.y += 80; u.chips(['All', 'Bank', 'Card', 'Category']);
    u.heading('Today', '- ₹ 2,480');
    u.row({ icon: 'food', tile: t.a, title: 'Eating out', sub: 'Everyday card', value: '- 420' });
    u.row({ icon: 'car', tile: t.c, title: 'Fuel', sub: 'Salary bank', value: '- 1,200' });
    u.row({ icon: 'cart', tile: t.b, title: 'Groceries', sub: 'Salary bank', value: '- 860' });
    u.heading('22 December', '- ₹ 640');
    u.row({ icon: 'car', tile: t.d, title: 'Cab', sub: 'Everyday card', value: '- 640' });
    return { nav: 1 };
  }],
  ['06-insights', 'Insights', (u) => {
    const { t, rect, circle, text } = u;
    u.hero(124, { title: 'Insights · December', note: '' });
    const cx = 180, cy = u.y + 120, r = 88, len = 2 * Math.PI * r;
    let from = 0;
    for (const [share, color] of [[33, t.a], [30, t.hero], [19, t.b], [13, t.c], [5, t.d]]) {
      circle(cx, cy, r, 'none', `stroke="${color}" stroke-width="28" stroke-dasharray="${((share - 0.6) / 100) * len} ${len}" stroke-dashoffset="${(-from / 100) * len}" transform="rotate(-90 ${cx} ${cy})"`);
      from += share;
    }
    text(cx, cy + 4, '₹ 24.9k', { size: 28, weight: 700, anchor: 'middle' });
    text(cx, cy + 26, 'spent', { size: 12, fill: t.mute, anchor: 'middle' });
    u.y += 236;
    u.heading('Month by month');
    [['Jul', 31.2], ['Aug', 28.4], ['Sep', 33.9], ['Oct', 27.1], ['Nov', 29.6], ['Dec', 24.9]].forEach(([m, v], i) => {
      const x = 28 + i * 52, h = v * 2.6;
      rect(x, u.y + 96 - h, 40, h, i === 5 ? t.btn : t.a, 12);
      text(x + 20, u.y + 114, m, { size: 11, fill: t.mute, anchor: 'middle' });
    });
    u.y += 118;
    u.heading('Where it went');
    u.row({ icon: 'food', tile: t.a, title: 'Food · 33%', sub: 'Groceries 4,100 · Eating out 3,020', value: '8,240', percent: 33 });
    u.row({ icon: 'home', tile: t.c, title: 'Home · 30%', sub: 'Rent 6,500 · Bills 1,000', value: '7,500', percent: 30 });
    u.row({ icon: 'car', tile: t.b, title: 'Travel · 19%', sub: 'Fuel 2,800 · Cab 1,820', value: '4,620', percent: 19 });
    u.row({ icon: 'bag', tile: t.d, title: 'Shopping · 13%', sub: 'Clothes 2,100 · Electronics 1,200', value: '3,300', percent: 13 });
    u.row({ icon: 'more', tile: t.c, title: 'Other · 5%', sub: '', value: '1,200', percent: 5 });
    return { nav: 2 };
  }],
  ['07-budgets', 'Budgets', (u) => {
    const { t, bar } = u;
    u.hero(208, { title: 'Left this month', big: '₹ 10,140', note: 'of 35,000 · about ₹ 1,448 a day', action: '+ New' });
    bar(24, 180, W - 48, 71, t.hero === '#BFD9CB' ? '#1F1F1F' : t.b, t.hero === '#BFD9CB' ? '#00000022' : '#FFFFFF33');
    u.heading('Budgets', '7 days left');
    u.row({ icon: 'food', tile: t.a, title: 'Food', sub: '8,240 of 9,000', value: '760 left', percent: 92, barColor: t.warn });
    u.row({ icon: 'car', tile: t.c, title: 'Travel', sub: '4,620 of 4,000', value: '620 over', color: t.bad, percent: 100, barColor: t.bad });
    u.row({ icon: 'bag', tile: t.b, title: 'Shopping', sub: '3,300 of 5,000', value: '1,700 left', percent: 66 });
    u.row({ icon: 'home', tile: t.d, title: 'Home', sub: '7,500 of 8,000', value: '500 left', percent: 94, barColor: t.warn });
    return { nav: 3 };
  }],
  ['08-card-billing', 'Card billing', (u) => {
    const { t, rect, circle, text, bar } = u;
    u.hero(124, { title: 'Everyday card', back: true, action: 'Edit' });
    u.y += 10;
    rect(20, u.y, W - 40, 180, t.a, 24);
    circle(306, u.y + 40, 26, 'none', 'stroke="#111418" stroke-width="1.5" opacity="0.5"');
    circle(282, u.y + 40, 26, 'none', 'stroke="#111418" stroke-width="1.5" opacity="0.5"');
    text(40, u.y + 36, 'Spent on card', { size: 12, fill: '#3A3F45' });
    text(40, u.y + 82, '- ₹ 12,450', { size: 34, weight: 700, fill: '#111418' });
    text(40, u.y + 112, '•••• 4821', { size: 13, fill: '#3A3F45', spacing: 1 });
    bar(40, u.y + 134, W - 80, 16, '#111418', '#1114181F');
    text(40, u.y + 162, '67,550 available of 80,000', { size: 11, fill: '#3A3F45' });
    u.y += 180;
    u.heading('Bill of 15 Dec', 'due 5 Jan · 12 days');
    text(24, u.y + 34, '₹ 9,800', { size: 34, weight: 700 });
    u.y += 52;
    const y = u.y;
    u.button('Pay from Salary bank', 20, 204);
    u.y = y; u.button('Mark paid', 232, 108);
    u.heading('Not billed yet', '₹ 2,650');
    u.row({ icon: 'food', tile: t.a, title: 'Eating out', sub: '24 Dec', value: '- 420' });
    u.row({ icon: 'car', tile: t.c, title: 'Cab', sub: '22 Dec', value: '- 640' });
    u.row({ icon: 'bag', tile: t.b, title: 'Clothes', sub: '18 Dec', value: '- 1,590' });
    return { nav: 0 };
  }],
  ['09-categories', 'Categories', (u) => {
    const { t, rect, text } = u;
    u.hero(150, { title: 'Categories', back: true, action: '+ Add' });
    u.y += 6;
    u.segments(['Spend', 'Income'], 0);
    u.y += 16;
    [['food', 'Food', '3 subcategories', t.a], ['home', 'Home', 'Rent, Bills', t.d], ['car', 'Travel', 'Fuel, Cab', t.b], ['bag', 'Shopping', '2 subcategories', t.c]].forEach(([name, title, note, fill], i) => {
      const x = 20 + (i % 2) * 166, ty = u.y + Math.floor(i / 2) * 116;
      rect(x, ty, 154, 104, fill, 20, i === 0 ? `stroke="${t.ink}" stroke-width="2"` : '');
      rect(x + 14, ty + 14, 36, 36, '#FFFFFF', 12);
      u.icon(name, x + 21, ty + 21, 22, '#111418');
      text(x + 14, ty + 74, title, { weight: 700, fill: '#111418' });
      text(x + 14, ty + 92, note, { size: 11, fill: '#3A3F45' });
    });
    u.y += 228;
    u.heading('Food', 'Rename');
    u.row({ icon: 'cart', tile: t.a, title: 'Groceries', sub: 'Tap to edit', value: '' });
    u.row({ icon: 'food', tile: t.a, title: 'Eating out', sub: 'Tap to edit', value: '' });
    u.row({ icon: 'bag', tile: t.a, title: 'Snacks', sub: 'Tap to edit', value: '' });
    u.y += 8; u.button('Add subcategory');
  }],
];

const sections = [];
for (const [key, t] of Object.entries(themes)) {
  mkdirSync(key, { recursive: true });
  for (const [file, , draw] of screens) writeFileSync(`${key}/${file}.svg`, screen(t, draw));
  sections.push(`<h2 id="${key}">${t.label}</h2>
<main>${screens.map(([file, label], i) => `<figure><figcaption>${i + 1}. ${label}</figcaption><a href="${key}/${file}.svg"><img src="${key}/${file}.svg" alt="${label}" width="320"></a></figure>`).join('')}</main>`);
}

writeFileSync('index.html', `<!doctype html>
<html lang="en">
<meta charset="utf-8">
<title>Kasu Lite screens v2</title>
<style>body{margin:0;padding:28px;background:#CFD9DB;color:#141726;font:14px -apple-system,sans-serif}main{display:flex;flex-wrap:wrap;gap:28px;align-items:flex-start}figure{margin:0}figcaption{font-weight:600;margin-bottom:8px}img{display:block;height:auto;filter:drop-shadow(0 14px 24px #1B2A3033)}nav a{margin-right:16px}h2{margin-top:36px}</style>
<h1>Kasu Lite</h1>
<nav>${Object.entries(themes).map(([k, t]) => `<a href="#${k}">${t.label}</a>`).join('')}<a href="../index.html">Earlier version</a></nav>
${sections.join('\n')}
`);
