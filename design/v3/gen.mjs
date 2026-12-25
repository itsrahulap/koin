import { mkdirSync, writeFileSync } from 'node:fs';

const base = { sheet: '#FFFFFF', soft: '#F4F5F8', ink: '#111418', mute: '#767C86', line: '#E8E9EE', onHero: '#FFFFFF', bad: '#C2413B', good: '#23804A', warn: '#A86412' };
const themes = {
  pine: { ...base, label: 'Pine', hero: '#24424D', heroMute: '#A9BFC6', a: '#CFC3F2', b: '#CDF267', c: '#82D08B', d: '#F8EFE7', btn: '#24424D', onBtn: '#FFFFFF' },
  mint: { ...base, label: 'Mint', hero: '#BFD9CB', onHero: '#171A18', heroMute: '#45554D', sheet: '#F7F6EF', soft: '#FFFFFF', line: '#E4E2D6', a: '#E8DC84', b: '#B5D3C4', c: '#DAD5BC', d: '#EEECDD', btn: '#1F1F1F', onBtn: '#FFFFFF' },
  mono: { ...base, label: 'Mono', hero: '#0B0B0C', heroMute: '#9A9AA0', soft: '#F6F4F1', a: '#E3DDEE', b: '#C9E1DC', c: '#EFEBE5', d: '#F3E4D7', btn: '#0B0B0C', onBtn: '#FFFFFF' },
  sky: { ...base, label: 'Sky', hero: '#B9CBE6', onHero: '#1B2438', heroMute: '#47557A', sheet: '#EDF1FA', soft: '#F8FAFF', line: '#D9E0F0', a: '#C8D6F0', b: '#8FE3B4', c: '#D5EFE6', d: '#E4E9F7', btn: '#26345C', onBtn: '#FFFFFF' },
  midnight: { ...base, label: 'Midnight', hero: '#0E1430', heroMute: '#9AA3C7', a: '#6FD9E4', b: '#A6F06A', c: '#F4A09A', d: '#C9D4FF', btn: '#14307A', onBtn: '#FFFFFF' },
  dark: { ...base, label: 'Dark', hero: '#1B1E29', heroMute: '#9298AD', sheet: '#0F1117', soft: '#1A1E28', ink: '#F1F3F9', mute: '#9298AD', line: '#2A2F3D', a: '#C9BEF5', b: '#C6EF6B', c: '#86D8C0', d: '#F1D3B8', btn: '#7C74FF', onBtn: '#FFFFFF', bad: '#FF7A7F', good: '#34D399', warn: '#FBBF24' },
};

const icons = {
  bank: 'M3 10l9-6 9 6M5 10v8M10 10v8M14 10v8M19 10v8M3 20h18',
  card: 'M3 7a2 2 0 012-2h14a2 2 0 012 2v10a2 2 0 01-2 2H5a2 2 0 01-2-2zM3 10h18M7 15h4',
  food: 'M7 3v8M4 3v5a3 3 0 006 0V3M7 11v10M17 21V3c-3 2-4 5-4 9h4',
  car: 'M4 16V12l2-5h12l2 5v4zM4 12h16M7 16v3M17 16v3',
  cart: 'M3 4h3l2 11h10l2-8H7M10 20h.01M17 20h.01',
  home: 'M4 11l8-7 8 7M6 10v10h12V10',
  bag: 'M5 8h14l-1 13H6zM9 9V6a3 3 0 016 0v3',
  bill: 'M6 3h12v18l-3-2-3 2-3-2-3 2zM9 8h6M9 12h6',
  more: 'M5 12h.01M12 12h.01M19 12h.01',
  grid: 'M5 5h5v5H5zM14 5h5v5h-5zM5 14h5v5H5zM14 14h5v5h-5z',
  list: 'M8 6h12M8 12h12M8 18h12M4 6h.01M4 12h.01M4 18h.01',
  pie: 'M12 3a9 9 0 109 9h-9zM15 3.5A9 9 0 0120.5 9H15z',
  target: 'M12 3a9 9 0 100 18 9 9 0 000-18zM12 8a4 4 0 100 8 4 4 0 000-8z',
  gear: 'M12 9a3 3 0 100 6 3 3 0 000-6zM12 3v3M12 18v3M3 12h3M18 12h3M6 6l2 2M16 16l2 2M18 6l-2 2M8 16l-2 2',
  search: 'M11 4a7 7 0 100 14 7 7 0 000-14zM16 16l5 5',
  back: 'M19 12H5M11 6l-6 6 6 6',
  close: 'M6 6l12 12M18 6L6 18',
  plus: 'M12 5v14M5 12h14',
  check: 'M5 12l5 5 9-10',
  chevron: 'M9 6l6 6-6 6',
  calendar: 'M4 6h16v14H4zM4 10h16M8 3v5M16 3v5',
};

const W = 360;
const esc = (s) => String(s).replace(/&/g, '&amp;').replace(/</g, '&lt;');
const DARK = '#111418';

function screen(t, draw) {
  const out = [];
  const add = (s) => out.push(s);
  const rect = (x, y, w, h, fill, r = 0, x2 = '') => add(`<rect x="${x}" y="${y}" width="${w}" height="${h}" rx="${r}" fill="${fill}" ${x2}/>`);
  const circle = (cx, cy, r, fill, x2 = '') => add(`<circle cx="${cx}" cy="${cy}" r="${r}" fill="${fill}" ${x2}/>`);
  const path = (d, x2) => add(`<path d="${d}" ${x2}/>`);
  const text = (x, y, s, { size = 14, fill = t.ink, weight = 400, anchor = 'start', spacing = 0 } = {}) =>
    add(`<text x="${x}" y="${y}" font-size="${size}" font-weight="${weight}" fill="${fill}" text-anchor="${anchor}" letter-spacing="${spacing}">${esc(s)}</text>`);
  const icon = (name, x, y, size = 22, color = t.ink) =>
    path(icons[name], `transform="translate(${x} ${y}) scale(${size / 24})" fill="none" stroke="${color}" stroke-width="1.9" stroke-linecap="round" stroke-linejoin="round"`);
  const bar = (x, y, w, p, fill, track = t.line) => { rect(x, y, w, 6, track, 3); rect(x, y, (w * Math.min(p, 100)) / 100, 6, fill, 3); };
  const width = (s, size) => [...s].length * size * 0.55;
  const status = (fill = t.ink) => text(26, 28, '9:41', { size: 12, weight: 600, fill });
  const iconBox = (name, x, y, size, fill, color = DARK) => { rect(x, y, size, size, fill, size * 0.32); icon(name, x + size * 0.22, y + size * 0.22, size * 0.56, color); };
  const button = (y, label, x = 24, w = W - 48) => { rect(x, y, w, 52, t.btn, 18); text(x + w / 2, y + 32, label, { weight: 600, fill: t.onBtn, anchor: 'middle' }); };
  const heading = (y, label, more = '') => { text(24, y, label, { size: 18, weight: 700 }); if (more) text(W - 24, y, more, { size: 12, fill: t.mute, anchor: 'end' }); };
  const row = (y, { name, fill, title, sub, value, note, color }) => {
    iconBox(name, 24, y, 42, fill);
    text(78, y + 17, title, { weight: 600 });
    text(78, y + 35, sub, { size: 11, fill: t.mute });
    text(W - 24, y + 17, value, { weight: 700, anchor: 'end', fill: color ?? t.ink });
    if (note) text(W - 24, y + 35, note, { size: 11, anchor: 'end', fill: t.mute });
  };
  const softRow = (y, r) => { rect(18, y, W - 36, 62, t.soft, 16); row(y + 10, r); icon('chevron', W - 44, y + 22, 18, t.mute); };
  const chips = (y, list, on = 0, tone = t.btn, onTone = t.onBtn) => {
    let x = 24;
    list.forEach((s, i) => {
      const w = Math.round(width(s, 13) + 26);
      if (x + w > W - 18) { x = 24; y += 42; }
      rect(x, y, w, 34, i === on ? tone : t.soft, 17, i === on ? '' : `stroke="${t.line}"`);
      text(x + w / 2, y + 22, s, { size: 13, anchor: 'middle', fill: i === on ? onTone : t.ink, weight: i === on ? 600 : 400 });
      x += w + 8;
    });
    return y + 34;
  };
  const header = (h, fill = t.hero) => { rect(0, 0, W, h + 40, fill); };
  const sheet = (y, fill = t.sheet) => { rect(0, y, W, 60, fill, 30); rect(0, y + 32, W, 3000, fill); };
  const nav = (y, on) => {
    rect(0, y, W, 80, t.hero);
    const off = `${t.onHero}88`;
    [['grid', 'Home', 42], ['list', 'Activity', 108], ['pie', 'Insights', 252], ['target', 'Budgets', 318]].forEach(([name, label, x], i) => {
      icon(name, x - 11, y + 14, 22, i === on ? t.onHero : off);
      text(x, y + 54, label, { size: 10, anchor: 'middle', fill: i === on ? t.onHero : off, weight: i === on ? 700 : 400 });
    });
    circle(180, y + 34, 25, t.b);
    icon('plus', 168, y + 22, 24, DARK);
  };
  const shadow = 'filter="url(#soft)"';

  const H = draw({ t, rect, circle, path, text, icon, bar, status, iconBox, button, heading, row, softRow, chips, header, sheet, nav, shadow, add, width }) ?? 780;

  return `<svg xmlns="http://www.w3.org/2000/svg" width="${W}" height="${H}" viewBox="0 0 ${W} ${H}" font-family="-apple-system, Roboto, sans-serif">
<defs><clipPath id="f"><rect width="${W}" height="${H}" rx="36"/></clipPath>
<filter id="soft" x="-30%" y="-30%" width="160%" height="170%"><feDropShadow dx="0" dy="10" stdDeviation="14" flood-color="#2A3A66" flood-opacity="0.18"/></filter>
<linearGradient id="holo" x1="0" y1="0" x2="1" y2="1"><stop offset="0" stop-color="#F6B8E0"/><stop offset="0.35" stop-color="#C9B8F8"/><stop offset="0.65" stop-color="#A8E6E0"/><stop offset="1" stop-color="#F4EBA6"/></linearGradient>
<linearGradient id="fade" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="${t.b}" stop-opacity="0.55"/><stop offset="1" stop-color="${t.b}" stop-opacity="0"/></linearGradient></defs>
<g clip-path="url(#f)">
<rect width="${W}" height="${H}" fill="${t.sheet}"/>
${out.join('\n')}
</g>
</svg>
`;
}

const screens = [
  ['01-welcome-shapes', 'Welcome 1 · big shapes', 'First health screen', ({ t, rect, circle, text, status }) => {
    rect(0, 0, W, 780, t.hero);
    circle(108, 34, 152, t.b);
    circle(318, 172, 64, t.c);
    circle(180, 330, 156, t.a);
    circle(24, 30, 32, t.d);
    rect(94, 390, 28, 28, t.b, 3, 'transform="rotate(45 108 404)"');
    rect(306, 66, 24, 24, '#FFFFFF', 2, 'transform="rotate(45 318 78)"');
    status(DARK);
    text(30, 564, 'Knowing your', { size: 36, weight: 700, fill: t.onHero, spacing: -1 });
    text(30, 606, 'money is easy', { size: 36, weight: 700, fill: t.onHero, spacing: -1 });
    text(30, 646, 'Add a spend in two taps and see', { size: 13, fill: t.heroMute });
    text(30, 666, 'where the month went.', { size: 13, fill: t.heroMute });
    text(30, 716, 'Get started', { weight: 700, fill: t.onHero });
    rect(30, 726, 82, 3, t.b);
  }],
  ['02-welcome-rings', 'Welcome 2 · line rings', 'bankme first screen', ({ t, rect, circle, path, text, status }) => {
    rect(0, 0, W, 780, t.a);
    const line = `stroke="${DARK}" stroke-width="4"`;
    circle(20, 250, 74, t.b, line);
    circle(186, 372, 110, 'none', line);
    path('M186 262A110 110 0 0 0 76 372L186 372Z', `fill="${DARK}"`);
    path('M186 372C226 344 274 352 292 392C270 448 226 470 190 482C176 444 172 404 186 372Z', 'fill="url(#holo)"');
    circle(360, 250, 210, 'none', line);
    path('M0 540C60 390 230 330 380 470', `fill="none" ${line}`);
    circle(262, 236, 22, t.d, line);
    status(DARK);
    text(36, 620, 'kasu.', { size: 44, weight: 800, fill: DARK, spacing: -1 });
    text(36, 658, 'Banks, cards and spends in one', { size: 14, fill: DARK });
    text(36, 680, 'place, so you decide with confidence.', { size: 14, fill: DARK });
    rect(36, 706, 288, 52, DARK, 18);
    text(180, 738, 'Continue', { weight: 600, fill: '#FFFFFF', anchor: 'middle' });
  }],
  ['03-welcome-art', 'Welcome 3 · drawing', 'Illustrated banking screens', ({ t, rect, circle, path, text, status, button }) => {
    rect(0, 0, W, 780, t.d);
    status(DARK);
    const line = `fill="none" stroke="${DARK}" stroke-width="2.5" stroke-linecap="round"`;
    circle(196, 270, 96, 'none', `stroke="${t.b}" stroke-width="46"`);
    circle(196, 270, 96, 'none', `stroke="${DARK}" stroke-width="46" stroke-dasharray="120 484" transform="rotate(20 196 270)"`);
    path('M40 200C80 150 110 170 118 214', line);
    circle(40, 200, 9, t.d, `stroke="${DARK}" stroke-width="2.5"`);
    circle(118, 214, 9, DARK);
    path('M20 100C90 70 170 80 230 110M250 420C290 400 330 410 350 440M30 420q30-30 60 0t60 0', line);
    rect(92, 320, 170, 112, t.a, 18, `stroke="${DARK}" stroke-width="2.5" transform="rotate(-8 177 376)"`);
    rect(108, 344, 34, 26, DARK, 6, 'transform="rotate(-8 177 376)"');
    path('M108 404h120', `${line} transform="rotate(-8 177 376)"`);
    circle(300, 150, 16, t.a, `stroke="${DARK}" stroke-width="2.5"`);
    text(180, 540, 'Get more', { size: 34, weight: 800, fill: DARK, anchor: 'middle' });
    text(180, 580, 'from your', { size: 34, weight: 800, fill: DARK, anchor: 'middle' });
    text(180, 620, 'money', { size: 34, weight: 800, fill: DARK, anchor: 'middle' });
    button(690, 'Set up banks and cards');
  }],
  ['04-home', 'Home', 'Dark header, white sheet, tiles', ({ t, rect, circle, text, icon, status, iconBox, heading, row, header, sheet, nav }) => {
    header(232);
    circle(322, 40, 52, 'none', `stroke="${t.onHero}" stroke-opacity="0.18" stroke-width="3"`);
    circle(282, 6, 34, 'none', `stroke="${t.onHero}" stroke-opacity="0.18" stroke-width="3"`);
    status(t.onHero);
    icon('gear', 24, 46, 24, t.onHero);
    circle(316, 60, 22, t.a); text(316, 66, 'R', { weight: 700, anchor: 'middle', fill: DARK });
    text(24, 110, 'Okay, you spent', { size: 15, weight: 600, fill: t.onHero });
    text(24, 150, '₹ 24,860', { size: 40, weight: 700, fill: t.onHero, spacing: -1 });
    text(24, 172, '₹ 4,740 less than November', { size: 11, fill: t.heroMute });
    rect(24, 186, 312, 38, t.onHero, 12, 'fill-opacity="0.12"');
    icon('search', 36, 196, 18, t.heroMute);
    text(62, 210, 'Search by note or category', { size: 12, fill: t.heroMute });
    sheet(236);
    heading(276, 'Bills', '- ₹ 11,299  ›');
    [['card', 'Everyday card', '9,800', 'Due 5 Jan', t.d], ['bill', 'Internet', '999', 'In 2 days', t.a], ['home', 'Power', '500', 'In 4 days', t.b]].forEach(([name, title, value, when, fill], i) => {
      const x = 24 + i * 112;
      rect(x, 292, 102, 118, fill, 18);
      icon(name, x + 14, 304, 28, DARK);
      text(x + 14, 354, title, { size: 11, fill: DARK });
      text(x + 14, 380, `₹${value}`, { size: 18, weight: 700, fill: DARK });
      text(x + 14, 398, when, { size: 10, fill: '#4A4F57' });
    });
    heading(446, 'Categories', 'All  ›');
    [['food', 'Food', '8,240', t.a], ['home', 'Home', '7,500', t.d], ['car', 'Travel', '4,620', t.c]].forEach(([name, title, value, fill], i) => {
      const x = 24 + i * 112;
      rect(x, 462, 102, 116, fill, 18);
      iconBox(name, x + 12, 474, 34, '#FFFFFF');
      text(x + 12, 542, title, { weight: 700, fill: DARK });
      text(x + 12, 562, `₹ ${value}`, { size: 11, fill: '#4A4F57' });
    });
    text(24, 610, 'Today', { size: 13, fill: t.mute });
    row(624, { name: 'food', fill: t.a, title: 'Eating out', sub: 'Everyday card', value: '- 420', note: '24 Dec' });
    row(678, { name: 'car', fill: t.c, title: 'Fuel', sub: 'Salary bank', value: '- 1,200', note: '24 Dec' });
    nav(740, 0);
    return 820;
  }],
  ['05-banks-and-cards', 'Banks and cards', 'Card, round row, service tiles', ({ t, rect, circle, text, icon, status, heading, nav }) => {
    status();
    icon('back', 24, 46, 24);
    text(180, 64, 'Banks & cards', { size: 17, weight: 700, anchor: 'middle' });
    rect(24, 90, 312, 170, t.b, 22);
    circle(330, 190, 96, t.c, 'opacity="0.55"');
    circle(284, 228, 17, 'none', `stroke="${DARK}" stroke-width="1.5"`);
    circle(304, 228, 17, 'none', `stroke="${DARK}" stroke-width="1.5"`);
    text(44, 122, 'Everyday card ★', { weight: 600, fill: DARK });
    text(44, 156, 'Spent', { size: 11, fill: DARK });
    text(44, 190, '- ₹ 12,450', { size: 30, weight: 700, fill: DARK });
    text(44, 236, '•••• 4821', { size: 12, fill: DARK });
    heading(300, 'Banks', '₹ 70,500');
    circle(50, 346, 26, DARK === t.ink ? DARK : t.ink); icon('plus', 38, 334, 24, t.sheet);
    [['SB', 'Salary ★', '48,200', t.a], ['SV', 'Savings', '22,300', t.d]].forEach(([short, name, value, fill], i) => {
      const x = 126 + i * 90;
      circle(x, 346, 26, fill); text(x, 351, short, { size: 13, weight: 700, anchor: 'middle', fill: DARK });
      text(x, 390, name, { size: 11, anchor: 'middle' });
      text(x, 406, value, { size: 11, anchor: 'middle', fill: t.mute });
    });
    text(50, 390, 'Add', { size: 11, anchor: 'middle' });
    heading(450, 'Cards', '- ₹ 15,630');
    [['card', 'Everyday', '- 12,450', t.a, true], ['card', 'Travel', '- 3,180', t.soft, false], ['plus', 'Add card', '', t.soft, false]].forEach(([name, title, value, fill, on], i) => {
      const x = 24 + i * 108, ink = on ? DARK : t.ink;
      rect(x, 466, 96, 132, fill, 18);
      circle(x + 48, 506, 22, on ? '#FFFFFF' : t.line);
      icon(name, x + 37, 495, 22, ink);
      text(x + 48, 554, title, { size: 12, weight: 600, anchor: 'middle', fill: ink });
      text(x + 48, 576, value, { size: 12, anchor: 'middle', fill: ink });
    });
    heading(642, 'Shortcuts');
    [['bill', 'Pay a bill'], ['bank', 'Transfer']].forEach(([name, title], i) => {
      const x = 24 + i * 162;
      rect(x, 658, 150, 56, t.soft, 16);
      icon(name, x + 16, 674, 22);
      text(x + 48, 690, title, { size: 13, weight: 600 });
    });
    nav(740, 0);
    return 820;
  }],
  ['06-card-stack', 'Cards · stack', 'Podcast card stack', ({ t, rect, circle, path, text, icon, status, header }) => {
    header(480);
    rect(0, 490, W, 30, t.hero, 30);
    status(t.onHero);
    icon('back', 24, 46, 24, t.onHero);
    circle(180, 58, 20, t.a); text(180, 63, 'R', { weight: 700, anchor: 'middle', fill: DARK });
    icon('search', 312, 46, 24, t.onHero);
    rect(66, 114, 246, 390, t.c, 24, 'transform="rotate(5 189 309)"');
    rect(50, 110, 250, 396, t.a, 24, `transform="rotate(-4 175 308)" filter="url(#soft)"`);
    path('M92 200a70 70 0 10140 0 70 70 0 10-140 0M128 200a70 70 0 10140 0', `fill="none" stroke="${DARK}" stroke-width="2" opacity="0.35" transform="rotate(-4 175 308)"`);
    text(175, 366, 'Everyday card', { size: 20, weight: 700, anchor: 'middle', fill: DARK });
    text(175, 404, '- ₹ 12,450', { size: 34, weight: 700, anchor: 'middle', fill: DARK });
    text(175, 432, '₹ 9,800 due 5 Jan', { size: 13, anchor: 'middle', fill: DARK });
    text(175, 468, 'Swipe for Travel card', { size: 11, anchor: 'middle', fill: '#4A4F57' });
    [[86, 618, 'check', 'Mark paid', 28, t.sheet, t.ink], [180, 650, 'card', 'Pay now', 36, t.btn, t.onBtn], [274, 618, 'plus', 'Add spend', 28, t.sheet, t.ink]].forEach(([x, y, name, label, r, fill, color]) => {
      circle(x, y, r, fill, 'filter="url(#soft)"');
      icon(name, x - 12, y - 12, 24, color);
      text(x, y + r + 22, label, { size: 11, anchor: 'middle', fill: t.mute });
    });
  }],
  ['07-card-detail', 'Card billing', 'Profile header, stats, tiles, bottom bar', ({ t, rect, circle, text, icon, status, heading }) => {
    rect(0, 0, W, 250, t.hero, 30); rect(0, 0, W, 60, t.hero);
    status(t.onHero);
    icon('back', 24, 46, 24, t.onHero);
    icon('more', 312, 46, 24, t.onHero);
    rect(40, 112, 104, 164, t.a, 18, 'filter="url(#soft)"');
    icon('card', 66, 150, 52, DARK);
    text(92, 236, '•••• 4821', { size: 11, anchor: 'middle', fill: DARK });
    text(170, 144, 'Everyday card', { size: 19, weight: 600, fill: t.onHero });
    text(170, 166, 'Bill on 15 · due on 5', { size: 12, fill: t.heroMute });
    circle(178, 192, 8, t.b); icon('check', 172, 186, 12, DARK);
    text(192, 196, 'Default card', { size: 12, fill: t.onHero });
    [['card', '12,450', 'Spent', 62], ['bill', '9,800', 'Billed', 180], ['calendar', '12', 'Days left', 298]].forEach(([name, value, label, x]) => {
      icon(name, x - 11, 306, 22, t.mute);
      text(x, 358, value, { size: 18, weight: 600, anchor: 'middle' });
      text(x, 376, label, { size: 11, anchor: 'middle', fill: t.mute });
    });
    heading(432, 'Spent on this card', '•••');
    [['food', 'Food', '5,120', t.a, 180], ['car', 'Travel', '3,640', t.c, 132], ['bag', 'Shopping', '2,590', t.b, 132]].forEach(([name, title, value, fill, h], i) => {
      const x = 24 + i * 112;
      rect(x, 452, 100, h, fill, 20, 'filter="url(#soft)"');
      icon(name, x + 36, 474, 28, DARK);
      text(x + 50, 536, title, { size: 13, anchor: 'middle', fill: DARK });
      text(x + 50, h > 150 ? 586 : 562, value, { size: 17, weight: 600, anchor: 'middle', fill: DARK });
      if (h > 150) text(x + 50, 606, '6 spends', { size: 11, anchor: 'middle', fill: '#4A4F57' });
    });
    rect(0, 690, W, 90, t.hero, 30);
    circle(52, 735, 24, t.d); icon('bill', 40, 723, 24, DARK);
    text(88, 731, 'Bill ₹ 9,800', { size: 15, weight: 600, fill: t.onHero });
    text(88, 750, 'Due 5 Jan', { size: 12, fill: t.heroMute });
    rect(248, 718, 88, 36, t.b, 18); text(292, 741, 'Pay', { weight: 700, anchor: 'middle', fill: DARK });
  }],
  ['08-add-spend', 'Add a spend', 'Arc amount and choice list', ({ t, rect, circle, path, text, icon, status, button, chips }) => {
    status();
    icon('close', 24, 46, 24);
    icon('calendar', 312, 46, 24);
    const arc = 'M112 252A96 96 0 1 1 248 252';
    path(arc, `fill="none" stroke="${t.a}" stroke-width="10" stroke-linecap="round"`);
    path('M112 252A96 96 0 0 1 86 164', `fill="none" stroke="${t.ink}" stroke-width="5" stroke-linecap="round"`);
    circle(86, 164, 17, t.ink); icon('plus', 76, 154, 20, t.sheet);
    text(180, 180, '₹ 420', { size: 38, weight: 700, anchor: 'middle' });
    text(180, 208, 'Tap to type the amount', { size: 12, anchor: 'middle', fill: t.mute });
    const choice = (y, on, title, sub) => {
      circle(38, y, 12, on ? t.ink : 'none', `stroke="${on ? t.ink : t.line}" stroke-width="2"`);
      if (on) icon('check', 30, y - 8, 16, t.sheet);
      text(66, y + 5, title, { weight: 700 });
      text(66, y + 27, sub, { size: 12, fill: t.mute });
    };
    choice(300, false, 'Bank', 'Salary bank is used');
    rect(66, 346, 270, 1, t.line);
    choice(378, true, 'Credit card', 'Added to the next bill');
    chips(418, ['Everyday card', 'Travel card'], 0, t.a, DARK);
    text(24, 488, 'Category', { size: 13, weight: 700 });
    chips(500, ['Food', 'Home', 'Travel', 'Shopping', 'Other']);
    text(24, 610, 'Subcategory', { size: 13, weight: 700 });
    chips(622, ['Eating out', 'Groceries', 'Snacks'], 0, t.a, DARK);
    button(704, 'Save spend', 60, 240);
  }],
  ['09-activity', 'Activity', 'Week strip and grouped list', ({ t, rect, text, icon, status, softRow, button, nav }) => {
    status();
    icon('back', 24, 46, 24);
    icon('calendar', 312, 46, 24);
    text(24, 116, 'Spend plan', { size: 26, weight: 700 });
    ['MO 21', 'TU 22', 'WE 23', 'TH 24', 'FR 25', 'SA 26', 'SU 27'].forEach((d, i) => {
      const [day, num] = d.split(' '), x = 20 + i * 46, on = i === 3;
      if (on) rect(x, 136, 44, 70, t.hero, 18);
      text(x + 22, 160, day, { size: 10, anchor: 'middle', fill: on ? t.onHero : t.mute });
      text(x + 22, 182, num, { size: 15, weight: 700, anchor: 'middle', fill: on ? t.onHero : t.ink });
      if ([0, 1, 3].includes(i)) rect(x + 16, 192, 12, 3, t.b, 1.5);
    });
    rect(0, 222, W, 1, t.line);
    text(24, 256, 'Today · - ₹ 2,480', { weight: 600 });
    softRow(270, { name: 'food', fill: t.a, title: 'Eating out', sub: 'Everyday card', value: '' });
    text(294, 306, '- 420', { weight: 700, anchor: 'end' });
    softRow(340, { name: 'car', fill: t.c, title: 'Fuel', sub: 'Salary bank', value: '' });
    text(294, 376, '- 1,200', { weight: 700, anchor: 'end' });
    softRow(410, { name: 'cart', fill: t.b, title: 'Groceries', sub: 'Salary bank', value: '' });
    text(294, 446, '- 860', { weight: 700, anchor: 'end' });
    text(24, 508, '22 December · - ₹ 640', { weight: 600 });
    softRow(522, { name: 'car', fill: t.d, title: 'Cab', sub: 'Everyday card', value: '' });
    text(294, 558, '- 640', { weight: 700, anchor: 'end' });
    button(664, 'Add spend', 56, 248);
    nav(740, 1);
    return 820;
  }],
  ['10-insights', 'Insights', 'Donut and percent tiles', ({ t, rect, circle, text, icon, status, heading, nav }) => {
    status();
    icon('back', 24, 46, 24);
    ['Week', 'Month', 'Year'].forEach((s, i) => {
      const x = 100 + i * 80;
      text(x, 96, s, { anchor: 'middle', weight: i === 1 ? 700 : 400 });
      if (i === 1) rect(x - 24, 104, 48, 2, t.ink);
    });
    const cx = 180, cy = 236, r = 80, len = 2 * Math.PI * r;
    circle(cx, cy, 108, 'none', `stroke="${t.line}" stroke-width="3"`);
    let from = 0;
    for (const [share, color] of [[33, t.a], [30, t.b], [19, t.c], [13, t.ink], [5, t.d]]) {
      circle(cx, cy, r, 'none', `stroke="${color}" stroke-width="32" stroke-dasharray="${(share / 100) * len} ${len}" stroke-dashoffset="${(-from / 100) * len}" transform="rotate(-90 ${cx} ${cy})"`);
      from += share;
    }
    text(cx, cy + 9, '- ₹24.9k', { size: 22, weight: 700, anchor: 'middle' });
    heading(388, 'Where it went', '›');
    [['33%', 'Food', '8,240', t.a], ['30%', 'Home', '7,500', t.b], ['19%', 'Travel', '4,620', t.c], ['13%', 'Shopping', '3,300', t.d]].forEach(([pct, title, value, fill], i) => {
      const x = 24 + (i % 2) * 162, y = 406 + Math.floor(i / 2) * 134;
      rect(x, y, 150, 122, t.soft, 18);
      circle(x + 40, y + 40, 24, fill);
      text(x + 40, y + 45, pct, { size: 12, weight: 700, anchor: 'middle', fill: DARK });
      text(x + 18, y + 94, title, { size: 13 });
      text(x + 132, y + 94, `-${value}`, { size: 13, weight: 700, anchor: 'end' });
      text(x + 18, y + 112, 'Tap for subcategories', { size: 9, fill: t.mute });
    });
    nav(740, 2);
    return 820;
  }],
  ['11-budgets', 'Budgets', 'Soft dial and growth chart', ({ t, rect, circle, path, text, icon, status, nav }) => {
    status();
    icon('back', 24, 46, 24);
    text(180, 64, 'December', { size: 17, weight: 700, anchor: 'middle' });
    circle(320, 58, 22, t.b); icon('plus', 309, 47, 22, DARK);
    [['71', '%', 'used', 66], ['1.4k', '₹', 'per day', 180], ['7', 'd', 'left', 294]].forEach(([v, unit, label, x], i) => {
      const y = 126 + (i === 1 ? 14 : 0);
      text(x, y, v, { size: 30, weight: 300, anchor: 'middle' });
      text(x + 30, y - 16, unit, { size: 11, fill: t.mute });
      text(x, y + 20, label, { size: 11, fill: t.mute, anchor: 'middle' });
    });
    circle(180, 278, 100, t.soft, 'filter="url(#soft)"');
    circle(180, 278, 88, 'none', `stroke="${t.line}" stroke-width="14"`);
    circle(180, 278, 88, 'none', `stroke="${t.b}" stroke-width="14" stroke-linecap="round" stroke-dasharray="${0.71 * 2 * Math.PI * 88} 999" transform="rotate(-90 180 278)"`);
    circle(180, 278, 66, t.sheet, 'filter="url(#soft)"');
    text(180, 280, '10,140', { size: 30, weight: 300, anchor: 'middle' });
    text(180, 302, 'left of 35,000', { size: 11, anchor: 'middle', fill: t.mute });
    text(24, 416, 'Spending', { size: 18, weight: 700 });
    rect(240, 398, 96, 30, t.soft, 15); text(288, 418, 'Edit budgets', { size: 11, anchor: 'middle' });
    const pts = [[30, 530], [86, 516], [142, 498], [198, 476], [254, 454]];
    path(`M${pts.map((p) => p.join(' ')).join('L')}L254 548L30 548Z`, 'fill="url(#fade)"');
    path(`M${pts.map((p) => p.join(' ')).join('L')}`, `fill="none" stroke="${t.mute}" stroke-width="1.2"`);
    pts.forEach(([x, y], i) => circle(x, y, i === 4 ? 7 : 4, t.sheet, `stroke="${i === 4 ? t.good : t.mute}" stroke-width="${i === 4 ? 3 : 1.5}"`));
    rect(270, 440, 66, 108, t.a, 8, 'opacity="0.45"');
    text(303, 500, 'Forecast', { size: 10, anchor: 'middle' });
    text(30, 562, '24,860 so far · 32,100 by 31 Dec', { size: 11, fill: t.mute });
    [['Food', '760 left', 92, t.warn], ['Travel', '620 over', 100, t.bad], ['Shopping', '1,700 left', 66, t.good]].forEach(([title, value, p, color], i) => {
      const y = 596 + i * 46;
      text(24, y, title, { size: 13, weight: 600 });
      text(336, y, value, { size: 12, anchor: 'end', fill: p === 100 ? t.bad : t.mute });
      rect(24, y + 10, 312, 6, t.line, 3); rect(24, y + 10, 3.12 * p, 6, color, 3);
    });
    nav(740, 3);
    return 820;
  }],
  ['12-category-detail', 'Category', 'Facts column and large picture', ({ t, rect, circle, text, icon, status }) => {
    status();
    icon('back', 24, 46, 24, t.mute);
    circle(246, 58, 22, t.b); icon('plus', 235, 47, 22, DARK);
    text(276, 54, 'Add', { size: 12 }); text(276, 70, 'spend', { size: 12 });
    text(24, 128, 'Food', { size: 30, weight: 700 });
    text(24, 148, 'December', { size: 12, fill: t.mute });
    circle(318, 400, 150, t.a, 'opacity="0.55"');
    circle(268, 372, 92, t.sheet, 'filter="url(#soft)"');
    icon('food', 222, 326, 92);
    [['Spent', '₹ 8,240'], ['Groceries', '₹ 4,100'], ['Eating out', '₹ 3,020'], ['Snacks', '₹ 1,120'], ['Budget left', '₹ 760']].forEach(([label, value], i) => {
      const y = 214 + i * 74;
      text(24, y, label, { size: 11, fill: t.mute });
      text(24, y + 24, value, { size: 17 });
    });
    text(24, 612, 'See all spends', { weight: 700 });
    rect(24, 622, 104, 3, t.b);
    text(30, 700, 'Compare months', { size: 13 });
    rect(196, 670, 140, 52, t.sheet, 26, 'filter="url(#soft)"');
    text(266, 702, 'Next', { weight: 600, anchor: 'middle' });
  }],
  ['13-categories', 'Categories', 'Colour tiles', ({ t, rect, circle, text, icon, status, iconBox, button }) => {
    status();
    icon('back', 24, 46, 24);
    text(24, 116, 'Categories', { size: 26, weight: 700 });
    text(336, 116, 'Spend ▾', { size: 13, anchor: 'end', fill: t.mute });
    [['food', 'Food', '3 subcategories', t.a], ['home', 'Home', 'Rent, Bills', t.d], ['car', 'Travel', 'Fuel, Cab', t.c], ['bag', 'Shopping', '2 subcategories', t.b], ['more', 'Other', 'Always kept', t.d], ['plus', 'New', 'Add category', t.soft]].forEach(([name, title, note, fill], i) => {
      const x = 24 + (i % 2) * 162, y = 140 + Math.floor(i / 2) * 170, ink = fill === t.soft ? t.ink : DARK;
      rect(x, y, 150, 156, fill, 22);
      iconBox(name, x + 14, y + 14, 40, '#FFFFFF');
      text(x + 14, y + 112, title, { size: 16, weight: 700, fill: ink });
      text(x + 14, y + 134, note, { size: 11, fill: fill === t.soft ? t.mute : '#3A3F45' });
    });
    button(690, 'Add category', 56, 248);
  }],
  ['14-themes', 'Theme', 'User picks the colours', ({ t, rect, circle, text, icon, status, button }) => {
    status();
    icon('back', 24, 46, 24);
    text(24, 116, 'Theme', { size: 26, weight: 700 });
    text(24, 140, 'Changes colours only. Layouts stay.', { size: 12, fill: t.mute });
    Object.values(themes).forEach((x, i) => {
      const y = 162 + i * 80, on = x.label === t.label;
      rect(24, y, 312, 68, t.soft, 18, on ? `stroke="${t.ink}" stroke-width="2"` : '');
      [x.hero, x.a, x.b, x.c].forEach((c, k) => circle(56 + k * 24, y + 34, 17, c, `stroke="${t.sheet}" stroke-width="2"`));
      text(170, y + 39, x.label, { weight: 600 });
      if (on) icon('check', 298, y + 22, 24);
    });
    button(690, 'Done');
  }],
];

const keys = Object.keys(themes);
for (const key of keys) {
  mkdirSync(key, { recursive: true });
  for (const [file, , , draw] of screens) writeFileSync(`${key}/${file}.svg`, screen(themes[key], draw));
}

writeFileSync('index.html', `<!doctype html>
<html lang="en">
<meta charset="utf-8">
<title>Kasu Lite layouts</title>
<style>body{margin:0;padding:28px;background:#CFD9DB;color:#141726;font:14px -apple-system,sans-serif}
input{position:absolute;opacity:0}label{display:inline-block;padding:8px 18px;margin-right:8px;border-radius:20px;border:1px solid #6b7a80;cursor:pointer}
main{display:none;flex-wrap:wrap;gap:28px;align-items:flex-start;margin-top:24px}figure{margin:0;width:320px}figcaption{font-weight:600;margin-bottom:8px}figcaption small{display:block;font-weight:400;opacity:.7}img{display:block;width:320px;height:auto;filter:drop-shadow(0 14px 24px #1B2A3033)}
${keys.map((k) => `#t-${k}:checked~#m-${k}{display:flex}#t-${k}:checked~label[for=t-${k}]{background:#141726;color:#fff}#t-${k}:focus-visible~label[for=t-${k}]{outline:3px solid #4F46E5}`).join('\n')}</style>
<body>
<h1>Kasu Lite · pick a theme</h1>
${keys.map((k, i) => `<input type="radio" name="t" id="t-${k}"${i ? '' : ' checked'}>`).join('')}
${keys.map((k) => `<label for="t-${k}">${themes[k].label}</label>`).join('')}
${keys.map((k) => `<main id="m-${k}">${screens.map(([file, label, from], i) => `<figure><figcaption>${i + 1}. ${label}<small>${from}</small></figcaption><a href="${k}/${file}.svg"><img src="${k}/${file}.svg" alt="${label}"></a></figure>`).join('')}</main>`).join('\n')}
`);
