import { writeFileSync } from 'node:fs';

const t = { hero: '#24424D', mute: '#6D737D', heroMute: '#A9BFC6', ink: '#111418', soft: '#F4F5F8', line: '#E6E7EC', a: '#CFC3F2', b: '#CDF267', c: '#82D08B', d: '#F8EFE7', bad: '#C2413B', good: '#23804A' };
const W = 360, H = 780;
let out = [];
const esc = (s) => String(s).replace(/&/g, '&amp;').replace(/</g, '&lt;');
const rect = (x, y, w, h, fill, r = 0, more = '') => out.push(`<rect x="${x}" y="${y}" width="${w}" height="${h}" rx="${r}" fill="${fill}" ${more}/>`);
const circle = (x, y, r, fill, more = '') => out.push(`<circle cx="${x}" cy="${y}" r="${r}" fill="${fill}" ${more}/>`);
const path = (d, more) => out.push(`<path d="${d}" ${more}/>`);
const text = (x, y, s, size = 13, { fill = t.ink, w = 400, a = 'start' } = {}) => out.push(`<text x="${x}" y="${y}" font-size="${size}" font-weight="${w}" fill="${fill}" text-anchor="${a}">${esc(s)}</text>`);
const status = (fill) => text(24, 30, '11:08', 12, { fill, w: 600 });
const back = (fill, x = 20, y = 58) => path(`M${x + 16} ${y}H${x}m6 -6l-6 6 6 6`, `fill="none" stroke="${fill}" stroke-width="2" stroke-linecap="round"`);
const pencil = (fill, x = 322, y = 58) => path(`M${x} ${y + 8}l2-6 10-10 4 4-10 10z`, `fill="none" stroke="${fill}" stroke-width="2" stroke-linejoin="round"`);
const bar = (x, y, w, p, fill, track = t.line, h = 8) => { rect(x, y, w, h, track, h / 2); rect(x, y, Math.max(h, w * p), h, fill, h / 2); };
const dot = (x, y, fill, letter) => { rect(x, y, 36, 36, fill, 12); text(x + 18, y + 23, letter, 13, { w: 700, a: 'middle' }); };
const button = (y, label) => { rect(20, y, 320, 50, t.hero, 18); text(180, y + 31, label, 14, { fill: '#fff', w: 600, a: 'middle' }); };
const pill = (x, y, w, label, on) => { rect(x, y, w, 32, on ? t.hero : t.soft, 16); text(x + w / 2, y + 21, label, 12, { a: 'middle', fill: on ? '#fff' : t.ink, w: on ? 600 : 400 }); };
const check = (x, y, on, mixed) => { rect(x, y, 20, 20, on || mixed ? t.hero : 'none', 6, `stroke="${on || mixed ? t.hero : '#9AA0A8'}" stroke-width="2"`); if (on) path(`M${x + 5} ${y + 10}l4 4 6-7`, 'fill="none" stroke="#fff" stroke-width="2.5"'); if (mixed) rect(x + 5, y + 9, 10, 2.5, '#fff', 1); };
const cats = [['F', 'Food & Drinks', '₹250', 0.71, t.a], ['S', 'Shopping', '₹100.50', 0.29, t.d]];
const entries = (y) => [['F', 'Food & Drinks', 'HDFC · today', '- ₹250', t.a], ['S', 'Shopping', 'Visa · today', '- ₹100.50', t.d]].forEach(([l, n, s, v, c], i) => { dot(24, y + i * 50, c, l); text(72, y + 16 + i * 50, n, 13, { w: 600 }); text(72, y + 32 + i * 50, s, 11, { fill: t.mute }); text(336, y + 24 + i * 50, v, 13, { w: 700, a: 'end' }); });

const screens = {
  'View A · Ring': () => {
    rect(0, 0, W, 470, t.hero); status('#fff'); back('#fff'); pencil('#fff');
    text(180, 64, 'Total', 17, { fill: '#fff', w: 700, a: 'middle' });
    text(180, 100, '‹   1 – 31 December   ›', 12, { fill: t.heroMute, a: 'middle' });
    circle(180, 236, 104, 'none', 'stroke="#FFFFFF22" stroke-width="20"');
    circle(180, 236, 104, 'none', `stroke="${t.b}" stroke-width="20" stroke-linecap="round" stroke-dasharray="${0.04 * 653} 653" transform="rotate(-90 180 236)"`);
    text(180, 236, '₹12 149', 34, { fill: '#fff', w: 700, a: 'middle' }); text(180, 260, 'left of ₹12 500', 12, { fill: t.heroMute, a: 'middle' }); text(180, 282, '3% used', 12, { fill: t.b, w: 700, a: 'middle' });
    [['₹350', 'spent', 62], ['₹14', 'a day so far', 180], ['₹1 518', 'safe per day', 298]].forEach(([v, l, x]) => { rect(x - 52, 372, 104, 62, '#FFFFFF18', 16); text(x, 400, v, 17, { fill: '#fff', w: 700, a: 'middle' }); text(x, 419, l, 10, { fill: t.heroMute, a: 'middle' }); });
    rect(0, 450, W, 340, '#fff', 28);
    text(24, 492, 'Where it went', 17, { w: 700 }); text(336, 492, '9 categories ›', 12, { fill: t.mute, a: 'end' });
    cats.forEach(([l, n, v, p, c], i) => { const y = 510 + i * 52; dot(24, y, c, l); text(72, y + 14, n, 13, { w: 600 }); text(336, y + 14, v, 13, { w: 700, a: 'end' }); bar(72, y + 24, 264, p, t.hero, t.line, 6); });
    text(24, 640, 'Entries', 17, { w: 700 }); entries(656);
  },
  'View B · Daily bars': () => {
    status(t.ink); back(t.ink); pencil(t.ink);
    text(24, 108, 'Total · December', 13, { fill: t.mute });
    text(24, 150, '₹12 149.50', 38, { w: 700 }); text(24, 172, 'left of ₹12 500 · 7 days to go', 12, { fill: t.mute });
    rect(20, 190, 320, 200, t.soft, 22);
    text(36, 216, 'Spent per day', 12, { w: 600 }); text(324, 216, 'safe ₹1 518', 11, { fill: t.good, a: 'end' });
    path('M36 262H324', `stroke="${t.good}" stroke-width="1.5" stroke-dasharray="4 4" fill="none"`);
    for (let i = 0; i < 31; i++) { const h = i === 23 ? 90 : i < 24 ? [4, 6, 4, 8, 5][i % 5] : 4; rect(36 + i * 9.35, 362 - h, 6, h, i === 23 ? t.hero : i < 24 ? t.a : t.line, 3); }
    ['1', '8', '15', '22', '31'].forEach((d) => text(39 + (d - 1) * 9.35, 378, d, 9, { fill: t.mute, a: 'middle' }));
    text(24, 428, 'Where it went', 17, { w: 700 });
    rect(24, 442, 223, 18, t.a, 9); rect(250, 442, 86, 18, t.d, 9);
    cats.forEach(([l, n, v, p, c], i) => { const y = 484 + i * 30; circle(31, y - 4, 6, c); text(46, y, n, 13); text(268, y, `${Math.round(p * 100)}%`, 12, { fill: t.mute, a: 'end' }); text(336, y, v, 13, { w: 700, a: 'end' }); });
    rect(20, 540, 320, 44, t.soft, 16); text(36, 567, 'Counts 9 categories, all accounts', 12); text(324, 567, '›', 16, { fill: t.mute, a: 'end' });
    text(24, 620, 'Entries', 17, { w: 700 }); entries(636);
  },
  'View C · Pace and tiles': () => {
    rect(0, 0, W, 290, t.hero); status('#fff'); back('#fff'); pencil('#fff');
    text(180, 64, 'Total', 17, { fill: '#fff', w: 700, a: 'middle' });
    text(24, 122, 'Left to spend', 12, { fill: t.heroMute }); text(24, 162, '₹12 149.50', 38, { fill: '#fff', w: 700 });
    bar(24, 190, 312, 0.03, t.b, '#FFFFFF2A', 12); rect(265, 182, 3, 28, '#fff', 1.5); text(266, 226, 'today', 10, { fill: t.heroMute, a: 'middle' });
    rect(24, 236, 190, 30, t.b, 15); text(119, 256, '✓ ₹9 300 under pace', 12, { w: 700, a: 'middle' });
    rect(0, 270, W, 520, '#fff', 28);
    [['Spent', '₹350.50', t.a], ['Safe per day', '₹1 518', t.b], ['Daily average', '₹14', t.d], ['Forecast', '₹452', t.c]].forEach(([l, v, c], i) => { const x = 20 + (i % 2) * 166, y = 292 + Math.floor(i / 2) * 82; rect(x, y, 154, 72, c, 18); text(x + 14, y + 26, l, 11); text(x + 14, y + 54, v, 20, { w: 700 }); });
    text(24, 486, 'Where it went', 17, { w: 700 });
    [['F', 'Food', '₹250', t.a], ['S', 'Shopping', '₹100', t.d], ['+', '7 more', '₹0', t.soft]].forEach(([l, n, v, c], i) => { const x = 20 + i * 109; rect(x, 500, 101, 100, c, 18); circle(x + 26, 526, 15, '#fff'); text(x + 26, 531, l, 12, { w: 700, a: 'middle' }); text(x + 14, 568, n, 12); text(x + 14, 588, v, 14, { w: 700 }); });
    text(24, 640, 'Entries', 17, { w: 700 }); entries(656);
  },
  'Edit A · Short form': () => {
    status(t.ink); back(t.ink); text(56, 64, 'Edit budget', 19, { w: 700 });
    text(180, 122, 'Amount', 12, { fill: t.mute, a: 'middle' }); text(180, 168, '₹12 500', 44, { w: 700, a: 'middle' });
    rect(20, 196, 320, 56, t.soft, 18); dot(30, 206, t.b, '◎'); text(78, 230, 'Total', 15, { w: 600 }); text(324, 229, 'Icon and name', 11, { fill: t.mute, a: 'end' });
    text(24, 286, 'Repeats', 13, { w: 700 });
    ['Day', 'Week', 'Month', 'Year', 'Once'].forEach((s, i) => pill(20 + i * 65, 298, 60, s, i === 2));
    [['Starts', '1 December'], ['Every', '1 month'], ['Accounts', 'All accounts'], ['Categories', '8 + 1 subcategory']].forEach(([l, v], i) => { const y = 350 + i * 66; rect(20, y, 320, 56, t.soft, 18); text(36, y + 33, l, 13, { w: 600 }); text(312, y + 33, v, 13, { fill: t.mute, a: 'end' }); text(326, y + 34, '›', 16, { fill: t.mute, a: 'end' }); });
    text(180, 650, 'Delete budget', 13, { fill: t.bad, a: 'middle' }); button(700, 'Save');
  },
  'Edit A · Category sheet': () => {
    rect(0, 0, W, H, '#00000066'); status('#fff'); rect(0, 90, W, 720, '#fff', 28); rect(160, 102, 40, 4, t.line, 2);
    text(24, 140, 'Categories', 19, { w: 700 }); text(336, 140, 'Clear', 13, { fill: t.mute, a: 'end' });
    rect(20, 158, 320, 44, t.soft, 22); text(40, 185, 'Search categories', 12, { fill: t.mute });
    let y = 220;
    [['Food & Drinks', t.a, true], ['Transport', t.c, true], ['Shopping', t.d, true], ['Giving', t.b, false, true]].forEach(([n, c, on, mixed]) => {
      dot(24, y, c, n[0]); text(72, y + 23, n, 14, { w: 600 }); text(292, y + 23, mixed ? '⌃' : '⌄', 14, { fill: t.mute, a: 'middle' }); check(314, y + 8, on, mixed); y += 50;
      if (mixed) { [['Splits', false], ['Long time', true], ['Charity', false]].forEach(([s, v]) => { text(72, y + 16, s, 13); check(314, y + 3, v); y += 36; }); y += 6; }
    });
    [['Housing', t.a], ['Bills', t.c]].forEach(([n, c]) => { dot(24, y, c, n[0]); text(72, y + 23, n, 14, { w: 600 }); text(292, y + 23, '⌄', 14, { fill: t.mute, a: 'middle' }); check(314, y + 8, true); y += 50; });
    button(710, 'Done · 8 + 1 picked');
  },
  'Edit B · Tiles': () => {
    rect(0, 0, W, 240, t.hero); status('#fff'); back('#fff'); text(180, 64, 'Edit budget', 17, { fill: '#fff', w: 700, a: 'middle' });
    text(180, 134, '₹12 500', 46, { fill: '#fff', w: 700, a: 'middle' }); rect(100, 156, 160, 34, '#FFFFFF1F', 17); text(180, 178, 'Total', 13, { fill: '#fff', a: 'middle' });
    rect(0, 214, W, 580, '#fff', 28);
    ['Week', 'Month', 'Year', 'Once'].forEach((s, i) => pill(20 + i * 81, 236, 74, s, i === 1));
    text(24, 304, 'Categories', 16, { w: 700 }); text(336, 304, 'Hold for subcategories', 11, { fill: t.mute, a: 'end' });
    ['Food', 'Transport', 'Shopping', 'Housing', 'Bills', 'Vehicle', 'Leisure', 'Family', 'Giving'].forEach((n, i) => { const x = 20 + (i % 3) * 109, ty = 318 + Math.floor(i / 3) * 96, on = i < 8; rect(x, ty, 101, 88, on ? [t.a, t.c, t.d, t.b][i % 4] : t.soft, 20, i === 8 ? `stroke="${t.hero}" stroke-width="2" stroke-dasharray="5 4"` : ''); circle(x + 26, ty + 28, 15, '#fff'); text(x + 26, ty + 33, n[0], 12, { w: 700, a: 'middle' }); if (on) check(x + 71, ty + 10, true); else text(x + 82, ty + 24, '1 of 3', 10, { fill: t.mute, a: 'end' }); text(x + 14, ty + 72, n, 12, { w: 600 }); });
    rect(20, 614, 320, 44, t.soft, 16); text(36, 641, 'All accounts · starts 1 December', 12); text(324, 641, '›', 16, { fill: t.mute, a: 'end' });
    button(700, 'Save');
  },
  'Edit C · Three steps': () => {
    status(t.ink); back(t.ink); text(180, 64, 'Step 2 of 3', 13, { fill: t.mute, a: 'middle' });
    [0, 1, 2].forEach((i) => rect(20 + i * 110, 84, 100, 6, i < 2 ? t.hero : t.line, 3));
    text(24, 138, 'What counts?', 28, { w: 700 }); text(24, 162, 'Pick categories for this budget.', 13, { fill: t.mute });
    pill(20, 184, 120, 'All spends', false); pill(148, 184, 120, 'Pick some', true);
    let x = 20, y = 238;
    ['Food & Drinks', 'Transport', 'Shopping', 'Housing', 'Bills', 'Vehicle', 'Leisure', 'Family', 'Other', 'Giving ▾'].forEach((n, i) => { const w = n.length * 7.4 + 34; if (x + w > 340) { x = 20; y += 44; } rect(x, y, w, 36, i < 9 ? t.a : '#fff', 18, i === 9 ? `stroke="${t.hero}" stroke-width="2"` : ''); text(x + w / 2, y + 23, (i < 9 ? '✓ ' : '') + n, 12, { a: 'middle', w: 600 }); x += w + 8; });
    y += 56; rect(20, y, 320, 96, t.soft, 18); text(36, y + 28, 'Inside Giving', 12, { fill: t.mute });
    pill(36, y + 46, 70, 'Splits', false); pill(114, y + 46, 104, '✓ Long time', true); pill(226, y + 46, 82, 'Charity', false);
    rect(20, 700, 100, 50, t.soft, 18); text(70, 731, 'Back', 14, { a: 'middle', w: 600 }); rect(132, 700, 208, 50, t.hero, 18); text(236, 731, 'Next: repeat', 14, { fill: '#fff', w: 600, a: 'middle' });
  },
};

const wave = (pts) => pts.reduce((d, p, i) => {
  if (!i) return `M${p[0]} ${p[1]}`;
  const q = pts[i - 1], mid = (q[0] + p[0]) / 2;
  return `${d}C${mid} ${q[1]} ${mid} ${p[1]} ${p[0]} ${p[1]}`;
}, '');
const fill = (id, color, pts, base, strength = 0.55, stroke = color, width = 3) => {
  out.push(`<linearGradient id="${id}" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="${color}" stop-opacity="${strength}"/><stop offset="1" stop-color="${color}" stop-opacity="0"/></linearGradient>`);
  path(`${wave(pts)}L${pts.at(-1)[0]} ${base}L${pts[0][0]} ${base}Z`, `fill="url(#${id})"`);
  path(wave(pts), `fill="none" stroke="${stroke}" stroke-width="${width}" stroke-linecap="round"`);
};
const spread = (values, x0, x1, base, k) => values.map((v, i) => [x0 + (i * (x1 - x0)) / (values.length - 1), base - v * k]);
const daily = [20, 44, 18, 70, 36, 52, 24, 88, 40, 30, 64, 46];
const total = [4, 12, 20, 34, 42, 56, 62, 80];
const lower = (top) => {
  text(24, top, 'Where it went', 17, { w: 700 });
  rect(24, top + 14, 223, 14, t.a, 7); rect(250, top + 14, 86, 14, t.d, 7);
  cats.forEach(([l, n, v, p, c], i) => { const y = top + 52 + i * 28; circle(31, y - 4, 6, c); text(46, y, n, 13); text(268, y, `${Math.round(p * 100)}%`, 12, { fill: t.mute, a: 'end' }); text(336, y, v, 13, { w: 700, a: 'end' }); });
  text(24, top + 128, 'Entries', 17, { w: 700 }); entries(top + 142);
};
const head = () => { status(t.ink); back(t.ink); pencil(t.ink); text(24, 108, 'Total · December', 13, { fill: t.mute }); text(24, 150, '₹12 149.50', 38, { w: 700 }); text(24, 172, 'left of ₹12 500 · 7 days to go', 12, { fill: t.mute }); };
const range = (y, on) => ['Daily', 'Total', 'Months'].forEach((s, i) => pill(62 + i * 82, y, 74, s, i === on));

const waves = {
  'B1 · Daily wave': () => {
    head(); rect(20, 190, 320, 232, t.soft, 22);
    text(36, 216, 'Spent per day', 12, { w: 600 }); text(324, 216, 'safe ₹1 518', 11, { fill: t.good, a: 'end' });
    path('M36 248H324', `stroke="${t.good}" stroke-width="1.5" stroke-dasharray="4 4" fill="none"`);
    const pts = spread(daily, 36, 324, 344, 1); fill('g1', t.hero, pts, 350, 0.3);
    const [px, py] = pts[7]; circle(px, py, 6, '#fff', `stroke="${t.hero}" stroke-width="3"`); rect(px - 34, py - 34, 68, 22, t.hero, 11); text(px, py - 19, '₹250', 11, { fill: '#fff', w: 700, a: 'middle' });
    ['1', '8', '15', '22', '31'].forEach((d, i) => text(38 + i * 71, 366, d, 9, { fill: t.mute, a: 'middle' }));
    range(378, 0); lower(456);
  },
  'B2 · Wave in the header': () => {
    rect(0, 0, W, 420, t.hero); status('#fff'); back('#fff'); pencil('#fff');
    text(180, 64, 'Total', 17, { fill: '#fff', w: 700, a: 'middle' });
    text(24, 116, 'Left to spend', 12, { fill: t.heroMute }); text(24, 156, '₹12 149.50', 38, { fill: '#fff', w: 700 }); text(24, 178, 'of ₹12 500 · safe ₹1 518 a day', 12, { fill: t.heroMute });
    const pts = spread(daily, 0, 360, 334, 1.35); fill('g2', t.b, pts, 372, 0.5);
    circle(pts[7][0], pts[7][1], 6, t.hero, `stroke="${t.b}" stroke-width="3"`);
    range(362, 0); rect(0, 408, W, 380, '#fff', 28); lower(450);
  },
  'B3 · Total against limit': () => {
    head(); rect(20, 190, 320, 232, t.soft, 22);
    text(36, 216, 'Total spent', 12, { w: 600 }); text(324, 216, 'limit ₹12 500', 11, { fill: t.bad, a: 'end' });
    path('M36 238H324', `stroke="${t.bad}" stroke-width="1.5" stroke-dasharray="4 4" fill="none"`);
    path('M36 348L324 238', `stroke="#9AA0A8" stroke-width="1.5" stroke-dasharray="2 5" fill="none"`);
    const pts = spread(total, 36, 252, 348, 1); fill('g3', t.hero, pts, 350, 0.3);
    path(wave([pts.at(-1), [288, 260], [324, 252]]), `fill="none" stroke="${t.hero}" stroke-width="2.5" stroke-dasharray="3 6" stroke-linecap="round"`);
    circle(pts.at(-1)[0], pts.at(-1)[1], 6, '#fff', `stroke="${t.hero}" stroke-width="3"`);
    text(264, 322, 'today', 10, { fill: t.mute }); text(324, 278, 'forecast', 10, { fill: t.mute, a: 'end' }); text(36, 366, 'grey line = even pace', 10, { fill: t.mute });
    range(378, 1); lower(456);
  },
  'B4 · This month and last': () => {
    head(); rect(20, 190, 320, 232, t.a, 22, 'fill-opacity="0.35"');
    circle(40, 214, 5, t.hero); text(52, 218, 'December', 11, { w: 600 }); circle(126, 214, 5, '#8F7BD8'); text(138, 218, 'November', 11, { fill: t.mute });
    fill('g4', '#8F7BD8', spread([30, 46, 40, 66, 58, 84, 72, 96, 88, 110], 36, 324, 352, 1), 356, 0.25, '#8F7BD8', 2);
    fill('g5', t.hero, spread([18, 30, 34, 48, 44, 62, 70, 74], 36, 255, 352, 1), 356, 0.3);
    circle(255, 278, 6, '#fff', `stroke="${t.hero}" stroke-width="3"`); rect(36, 238, 128, 24, t.b, 12); text(100, 254, '₹2 100 less so far', 10, { w: 700, a: 'middle' });
    range(378, 2); lower(456);
  },
};
const waveCards = Object.entries(waves).map(([name, draw]) => {
  out = [];
  draw();
  const file = name.toLowerCase().replace(/ · /g, '-').replace(/ /g, '-') + '.svg';
  writeFileSync(file, `<svg xmlns="http://www.w3.org/2000/svg" width="${W}" height="${H}" viewBox="0 0 ${W} ${H}" font-family="-apple-system, Helvetica, sans-serif"><clipPath id="c"><rect width="${W}" height="${H}" rx="34"/></clipPath><g clip-path="url(#c)"><rect width="${W}" height="${H}" fill="#fff"/>${out.join('')}</g></svg>`);
  return `<figure><figcaption>${name}</figcaption><a href="${file}"><img src="${file}" alt="${name}"></a></figure>`;
});
writeFileSync('waves.html', `<!doctype html><html lang="en"><meta charset="utf-8"><title>Koin wave graphs</title>
<style>body{margin:0;padding:28px;background:#CFD9DB;color:#141726;font:16px -apple-system,sans-serif}main{display:flex;flex-wrap:wrap;gap:28px}figure{margin:0}figcaption{font-weight:700;margin-bottom:8px}img{display:block;width:320px;height:auto;filter:drop-shadow(0 14px 24px #1B2A3033)}</style>
<h1>View B with a wave graph</h1><main>${waveCards.join('')}</main>`);

const cards = Object.entries(screens).map(([name, draw]) => {
  out = [];
  draw();
  const file = name.toLowerCase().replace(/ · /g, '-').replace(/ /g, '-') + '.svg';
  writeFileSync(file, `<svg xmlns="http://www.w3.org/2000/svg" width="${W}" height="${H}" viewBox="0 0 ${W} ${H}" font-family="-apple-system, Helvetica, sans-serif"><clipPath id="c"><rect width="${W}" height="${H}" rx="34"/></clipPath><g clip-path="url(#c)"><rect width="${W}" height="${H}" fill="#fff"/>${out.join('')}</g></svg>`);
  return [name, `<figure><figcaption>${name}</figcaption><a href="${file}"><img src="${file}" alt="${name}"></a></figure>`];
});
const row = (kind) => cards.filter(([n]) => n.startsWith(kind)).map(([, html]) => html).join('');
writeFileSync('index.html', `<!doctype html><html lang="en"><meta charset="utf-8"><title>Koin budget designs</title>
<style>body{margin:0;padding:28px;background:#CFD9DB;color:#141726;font:16px -apple-system,sans-serif}main{display:flex;flex-wrap:wrap;gap:28px}figure{margin:0}figcaption{font-weight:700;margin-bottom:8px}img{display:block;width:320px;height:auto;filter:drop-shadow(0 14px 24px #1B2A3033)}</style>
<h1>View a budget</h1><main>${row('View')}</main><h1>Edit a budget</h1><main>${row('Edit')}</main>`);
