import { mkdirSync, writeFileSync } from 'node:fs';

const W = 390;
const esc = (s) => String(s).replace(/&/g, '&amp;').replace(/</g, '&lt;');
const SANS = '-apple-system, Helvetica, Arial, sans-serif';
const SERIF = 'Georgia, Times New Roman, serif';

function canvas() {
  const out = [];
  const c = {
    out,
    rect: (x, y, w, h, fill, r = 0, more = '') => out.push(`<rect x="${x}" y="${y}" width="${w}" height="${h}" rx="${r}" fill="${fill}" ${more}/>`),
    circle: (x, y, r, fill, more = '') => out.push(`<circle cx="${x}" cy="${y}" r="${r}" fill="${fill}" ${more}/>`),
    path: (d, more) => out.push(`<path d="${d}" ${more}/>`),
    text: (x, y, s, size, fill, { w = 400, a = 'start', f = SANS, ls = 0, i = false } = {}) =>
      out.push(`<text x="${x}" y="${y}" font-family="${f}" font-size="${size}" font-weight="${w}" fill="${fill}" text-anchor="${a}" letter-spacing="${ls}" ${i ? 'font-style="italic"' : ''}>${esc(s)}</text>`),
    line: (x1, y1, x2, y2, stroke, width = 1) => out.push(`<line x1="${x1}" y1="${y1}" x2="${x2}" y2="${y2}" stroke="${stroke}" stroke-width="${width}"/>`),
  };
  return c;
}

const ICONS = {
  home: 'M3 11l9-8 9 8M5 10v10h14V10', list: 'M8 6h12M8 12h12M8 18h12M4 6h.01M4 12h.01M4 18h.01',
  pie: 'M12 3a9 9 0 109 9h-9zM15 3.5A9 9 0 0120.5 9H15z', target: 'M12 3a9 9 0 100 18 9 9 0 000-18zM12 8a4 4 0 100 8 4 4 0 000-8z',
  plus: 'M12 5v14M5 12h14', back: 'M19 12H5M11 6l-6 6 6 6', gear: 'M12 9a3 3 0 100 6 3 3 0 000-6zM12 2v3M12 19v3M2 12h3M19 12h3M5 5l2 2M17 17l2 2M19 5l-2 2M7 17l-2 2',
};
const icon = (c, name, x, y, size, color, width = 1.8) => c.path(ICONS[name], `transform="translate(${x} ${y}) scale(${size / 24})" fill="none" stroke="${color}" stroke-width="${width}" stroke-linecap="round" stroke-linejoin="round"`);

const smooth = (pts) => pts.reduce((d, p, k) => {
  if (!k) return `M${p[0]} ${p[1]}`;
  const q = pts[k - 1], m = (q[0] + p[0]) / 2;
  return `${d}C${m} ${q[1]} ${m} ${p[1]} ${p[0]} ${p[1]}`;
}, '');
const spread = (values, x, y, w, h) => values.map((v, k) => [x + (k * w) / (values.length - 1), y + h - (v / 100) * h]);
const arc = (c, cx, cy, r, parts, width, gap = 0.6) => {
  const len = 2 * Math.PI * r;
  let from = 0;
  for (const [share, color] of parts) {
    c.circle(cx, cy, r, 'none', `stroke="${color}" stroke-width="${width}" stroke-dasharray="${((share - gap) / 100) * len} ${len}" stroke-dashoffset="${(-from / 100) * len}" transform="rotate(-90 ${cx} ${cy})"`);
    from += share;
  }
};

const R = (t, s, v, p) => ({ t, s, v, p });
const spends = [R('Restaurant', 'Food · Main bank', '- 420'), R('Shopping', 'Everyday card', '- 1 590'), R('Transport', 'Savings bank', '- 640'), R('Rent', 'Housing · Main bank', '- 3 500')];
const cats = [R('Shopping', '33%', '3 690', 33), R('Housing', '31%', '3 500', 31), R('Transport', '17%', '1 840', 17), R('Food', '11%', '1 280', 11), R('Bills', '8%', '800', 8)];
const budgets = [R('Monthly total', '11 110 of 30 000', '18 890', 37), R('Food', '1 280 of 8 000', '6 720', 16), R('Transport', '1 840 of 3 000', '1 160', 61), R('Shopping', '3 690 of 4 000', '310', 92)];
const daily = [8, 22, 12, 46, 20, 34, 18, 82, 40, 28, 62, 50];

const screens = [
  ['welcome', 'Welcome', [['art'], ['title', 'Money, made', 'quietly clear.'], ['note', 'Add a spend in two taps and see where the month went.'], ['button', 'Get started']]],
  ['home', 'Home', [['top', 'December', false, 'gear'], ['hero', 'Spent this month', '₹11 110', '₹7 210 more than November'], ['stats', [['Bank', '₹121 040'], ['Cash', '₹3 500'], ['Card', '- ₹13 450']]], ['section', 'Recent'], ['rows', spends]], 0],
  ['accounts', 'Accounts', [['top', 'Accounts', true], ['card', 'Everyday card', '- ₹11 050', '•••• 4821'], ['section', 'Banks'], ['rows', [R('Main bank', 'Default', '99 380'), R('Savings bank', 'Bank', '21 660'), R('Cash', 'In hand', '3 500')]], ['section', 'Cards'], ['rows', [R('Travel card', 'Limit 50 000', '- 2 400', 5)]]]],
  ['card', 'Card', [['top', 'Everyday card', true], ['card', 'Outstanding', '- ₹11 050', 'Bill on 15 · due 5'], ['stats', [['Billed', '₹8 600'], ['Days left', '11'], ['Available', '₹68 950']]], ['ask', 'Due 5 Jan  ·  ₹8 600', 'Yes, it is right', 'Edit'], ['section', 'Since the last bill'], ['rows', [spends[1], R('Food', 'Today', '- 860')]], ['button', 'Pay bill']]],
  ['add', 'Add spend', [['top', 'New entry', true], ['tabs', ['Spend', 'Income', 'Transfer'], 0], ['amount', '420', 'Today · add note'], ['section', 'Paid from'], ['tabs', ['Bank', 'Cash', 'Card'], 0], ['chips', ['Main bank', 'Savings bank'], 0], ['section', 'Category'], ['chips', ['Food', 'Transport', 'Shopping', 'Housing', 'Bills', 'Health', 'Travel', 'Other'], 0], ['button', 'Save spend']]],
  ['activity', 'Activity', [['top', 'Activity', false], ['tabs', ['Day', 'Week', 'Month', 'Year', 'All'], 2], ['hero', 'December 2026', '₹11 110', 'In ₹65 000'], ['chart', 'bars'], ['section', 'Today  ·  ₹2 010'], ['rows', spends.slice(0, 3)]], 1],
  ['insights', 'Insights', [['top', 'Insights', false], ['tabs', ['Week', 'Month', 'Year', 'All'], 1], ['chart', 'donut'], ['section', 'Where it went'], ['rows', cats]], 2],
  ['budgets', 'Budgets', [['top', 'Budgets', false, 'plus'], ['hero', 'Left this month', '₹18 890', '7 days · ₹2 698 a day'], ['section', 'All budgets'], ['rows', budgets]], 3],
  ['budget-view', 'Budget view', [['top', 'Monthly total', true], ['hero', 'Left to spend', '₹18 890', '₹11 110 spent of ₹30 000'], ['stats', [['Daily average', '₹444'], ['Daily optimal', '₹2 698']]], ['chart', 'wave'], ['section', 'Where it went'], ['rows', cats.slice(0, 3)], ['section', 'Transactions'], ['rows', spends.slice(0, 2)]]],
  ['budget-edit', 'Budget edit', [['top', 'Edit budget', true, 'delete'], ['fields', [['Name', 'Monthly total'], ['Amount', '₹30 000'], ['Icon', 'Change ›'], ['Starts', '1 January']]], ['section', 'Repeats'], ['tabs', ['Day', 'Week', 'Month', 'Year', 'Once'], 2], ['section', 'Categories'], ['chips', ['All spends', 'Food', 'Transport', 'Shopping', 'Bills'], 0], ['button', 'Save']]],
  ['categories', 'Categories', [['top', 'Categories', true], ['tabs', ['Spend', 'Income'], 0], ['tiles', [['Food', '4 inside'], ['Transport', '4 inside'], ['Shopping', '3 inside'], ['Housing', '2 inside'], ['Bills', '5 inside'], ['Health', '3 inside']]], ['button', 'Add category']]],
  ['category-edit', 'Category edit', [['top', 'Food', true, 'delete'], ['fields', [['Name', 'Food'], ['Icon', 'Change ›']]], ['section', 'Subcategories'], ['rows', [R('Groceries', 'Rename', '×'), R('Restaurant', 'Rename', '×'), R('Snacks', 'Rename', '×'), R('Delivery', 'Rename', '×')]], ['button', 'Save']]],
  ['bills', 'Bills', [['top', 'Bills', true, 'plus'], ['hero', 'Due this month', '₹3 448', '3 bills'], ['section', 'Upcoming'], ['rows', [R('Internet', 'Due 27 Dec · Main bank', '999'), R('Electricity', 'Due 28 Dec', '1 450'), R('Phone', 'Due 2 Jan', '999')]], ['button', 'Add bill']]],
  ['settings', 'Settings', [['top', 'Settings', true], ['logo'], ['rows', [R('Theme', 'Colours and icon', '›'), R('Accounts', 'Banks, cash, cards', '›'), R('Categories', 'And subcategories', '›'), R('Import data', 'Backup or CSV', '›'), R('Export backup', 'Everything', '›')]]]],
  ['theme', 'Theme', [['top', 'Theme', true], ['note', 'Changes colours and the app icon.'], ['tiles', [['Noir', 'Selected'], ['Glass', ''], ['Paper', ''], ['Bento', ''], ['Sage', ''], ['Dusk', '']]], ['button', 'Done']]],
];

const NAV = [['home', 'Home'], ['list', 'Activity'], ['pie', 'Insights'], ['target', 'Budgets']];

const styles = {
  noir: {
    label: 'A · Noir', about: 'Black and champagne gold, serif figures, hairlines. Private-bank calm.', bg: '#0B0B0D',
    render(c, blocks) {
      const G = '#C9A86A', I = '#F3EEE3', M = '#8B8578', H = '#26241F';
      const head = (x, y, s) => c.text(x, y, s.toUpperCase(), 10, G, { ls: 2.4, w: 600 });
      let y = 40;
      for (const [k, a, b, d] of blocks) {
        if (k === 'top') { if (b) icon(c, 'back', 24, y + 6, 22, I, 1.3); c.text(195, y + 23, a.toUpperCase(), 11, I, { a: 'middle', ls: 3 }); if (d === 'gear') icon(c, 'gear', 344, y + 6, 22, G, 1.2); if (d === 'plus') icon(c, 'plus', 344, y + 6, 22, G, 1.2); if (d === 'delete') c.text(366, y + 22, 'Delete', 12, '#C4685E', { a: 'end' }); c.line(24, y + 42, 366, y + 42, H); y += 56; }
        if (k === 'art') { [150, 118, 86, 54].forEach((r, n) => c.circle(195, 250, r, 'none', `stroke="${G}" stroke-width="${n === 3 ? 1.4 : 0.6}" opacity="${0.3 + n * 0.23}"`)); c.text(195, 268, '₹', 52, G, { a: 'middle', f: SERIF }); y = 500; }
        if (k === 'title') { c.text(195, y + 20, a, 38, I, { a: 'middle', f: SERIF }); c.text(195, y + 64, b, 38, G, { a: 'middle', f: SERIF, i: true }); y += 96; }
        if (k === 'note') { c.text(195, y + 12, a, 12, M, { a: 'middle' }); y += 34; }
        if (k === 'hero') { head(195 - a.length * 4.2, y + 16, a); c.text(195, y + 76, b, 52, I, { a: 'middle', f: SERIF }); c.text(195, y + 100, d, 12, M, { a: 'middle', f: SERIF, i: true }); y += 124; }
        if (k === 'amount') { c.text(195, y + 66, '₹' + a, 64, I, { a: 'middle', f: SERIF }); c.line(120, y + 84, 270, y + 84, G); c.text(195, y + 106, b, 11, M, { a: 'middle' }); y += 122; }
        if (k === 'stats') { const w = 342 / a.length; c.line(24, y + 8, 366, y + 8, H); a.forEach(([l, v], n) => { const x = 24 + n * w + w / 2; if (n) c.line(24 + n * w, y + 20, 24 + n * w, y + 66, H); c.text(x, y + 34, l.toUpperCase(), 9, M, { a: 'middle', ls: 1.8 }); c.text(x, y + 60, v, 18, I, { a: 'middle', f: SERIF }); }); c.line(24, y + 78, 366, y + 78, H); y += 92; }
        if (k === 'section') { head(24, y + 24, a); y += 34; }
        if (k === 'rows') { for (const r of a) { c.circle(42, y + 25, 16, 'none', `stroke="${G}" stroke-width="0.8"`); c.text(42, y + 30, r.t[0], 14, G, { a: 'middle', f: SERIF }); c.text(72, y + 22, r.t, 15, I, { f: SERIF }); c.text(72, y + 39, r.s, 10, M, { ls: 0.4 }); c.text(366, y + 30, r.v, 17, r.v.startsWith('-') ? '#D9B7A8' : I, { a: 'end', f: SERIF }); if (r.p !== undefined) { c.line(72, y + 50, 366, y + 50, H, 2); c.line(72, y + 50, 72 + 2.94 * r.p, y + 50, G, 2); } else c.line(72, y + 50, 366, y + 50, H); y += 56; } }
        if (k === 'card') { c.rect(24, y, 342, 190, '#16140F', 6, `stroke="${G}" stroke-width="0.8"`); c.circle(320, y + 40, 16, 'none', `stroke="${G}"`); c.circle(338, y + 40, 16, 'none', `stroke="${G}"`); head(44, y + 44, a); c.text(44, y + 112, b, 40, I, { f: SERIF }); c.text(44, y + 164, d, 12, M, { ls: 2 }); y += 204; }
        if (k === 'ask') { c.rect(24, y, 342, 96, 'none', 4, `stroke="${H}"`); c.text(195, y + 30, a, 14, I, { a: 'middle', f: SERIF }); c.rect(44, y + 48, 190, 34, G, 2); c.text(139, y + 70, b, 12, '#0B0B0D', { a: 'middle', w: 700 }); c.rect(246, y + 48, 100, 34, 'none', 2, `stroke="${G}"`); c.text(296, y + 70, d, 12, G, { a: 'middle' }); y += 110; }
        if (k === 'tabs') { const w = 342 / a.length; a.forEach((s, n) => { const x = 24 + n * w + w / 2; c.text(x, y + 24, s.toUpperCase(), 11, n === b ? G : M, { a: 'middle', ls: 2 }); if (n === b) c.line(x - 18, y + 36, x + 18, y + 36, G); }); y += 48; }
        if (k === 'chips') { let x = 24; a.forEach((s, n) => { const w = s.length * 7.4 + 30; if (x + w > 366) { x = 24; y += 42; } c.rect(x, y + 4, w, 32, n === b ? G : 'none', 2, `stroke="${n === b ? G : '#3A362D'}"`); c.text(x + w / 2, y + 25, s, 12, n === b ? '#0B0B0D' : I, { a: 'middle' }); x += w + 8; }); y += 48; }
        if (k === 'fields') { for (const [l, v] of a) { head(24, y + 20, l); c.text(24, y + 46, v, 20, I, { f: SERIF }); c.line(24, y + 60, 366, y + 60, H); y += 72; } }
        if (k === 'tiles') { a.forEach(([t, s], n) => { const x = 24 + (n % 2) * 175, ty = y + Math.floor(n / 2) * 118; c.rect(x, ty, 167, 108, n === 0 ? '#16140F' : 'none', 4, `stroke="${n === 0 ? G : H}"`); c.text(x + 16, ty + 38, t[0], 24, G, { f: SERIF, i: true }); c.text(x + 16, ty + 74, t, 15, I, { f: SERIF }); c.text(x + 16, ty + 93, s, 10, M); }); y += Math.ceil(a.length / 2) * 118 + 8; }
        if (k === 'chart') y = chart(c, a, y, { line: G, fill: G, grid: H, ink: I, mute: M, parts: [G, '#A58A55', '#7A6A46', '#564C36', '#3A3428'], width: 10, font: SERIF });
        if (k === 'logo') { c.circle(195, y + 44, 40, 'none', `stroke="${G}"`); c.text(195, y + 58, '₹', 38, G, { a: 'middle', f: SERIF }); y += 104; }
        if (k === 'button') { c.rect(24, y + 14, 342, 52, G, 2); c.text(195, y + 46, a.toUpperCase(), 12, '#0B0B0D', { a: 'middle', ls: 3, w: 700 }); y += 76; }
      }
      return y;
    },
    nav(c, H, on) { c.line(0, H - 72, W, H - 72, '#26241F'); NAV.forEach(([, l], n) => { const x = [48, 120, 270, 342][n]; c.text(x, H - 32, l.toUpperCase(), 9, n === on ? '#C9A86A' : '#8B8578', { a: 'middle', ls: 1.6 }); if (n === on) c.circle(x, H - 52, 2.5, '#C9A86A'); }); c.circle(195, H - 72, 24, '#C9A86A'); icon(c, 'plus', 183, H - 84, 24, '#0B0B0D'); },
  },
  glass: {
    label: 'B · Aurora glass', about: 'Deep gradient, frosted cards and a glowing accent. Rich and modern.', bg: 'url(#aurora)',
    render(c, blocks) {
      const A = '#7CF5D2', I = '#FFFFFF', M = '#FFFFFFA6';
      const glass = (x, y, w, h, r = 26, o = 0.11) => c.rect(x, y, w, h, '#fff', r, `fill-opacity="${o}" stroke="#fff" stroke-opacity="0.22"`);
      let y = 44;
      for (const [k, a, b, d] of blocks) {
        if (k === 'top') { if (b) { glass(20, y, 40, 40, 20); icon(c, 'back', 29, y + 9, 22, I); } c.text(b ? 74 : 24, y + 27, a, 20, I, { w: 700 }); if (d) { glass(330, y, 40, 40, 20); if (d === 'delete') c.text(350, y + 26, '×', 22, '#FF9B9B', { a: 'middle' }); else icon(c, d, 339, y + 9, 22, I); } y += 56; }
        if (k === 'art') { c.circle(150, 230, 110, 'url(#orb)'); c.circle(260, 320, 70, 'url(#orb2)', 'opacity="0.9"'); glass(80, 250, 220, 140, 28, 0.14); c.text(104, 292, 'Balance', 12, M); c.text(104, 330, '₹124 540', 28, I, { w: 700 }); c.path(smooth(spread([10, 40, 22, 60, 45, 90], 104, 340, 172, 34)), `fill="none" stroke="${A}" stroke-width="3"`); y = 500; }
        if (k === 'title') { c.text(28, y + 20, a, 38, I, { w: 800, ls: -1 }); c.text(28, y + 64, b, 38, A, { w: 800, ls: -1 }); y += 90; }
        if (k === 'note') { c.text(28, y + 14, a, 13, M); y += 34; }
        if (k === 'hero') { glass(20, y, 350, 132); c.text(40, y + 34, a, 12, M); c.text(40, y + 84, b, 44, I, { w: 800, ls: -1 }); c.text(40, y + 110, d, 12, A); y += 144; }
        if (k === 'amount') { c.circle(195, y + 66, 66, 'url(#orb)', 'opacity="0.45"'); c.text(195, y + 86, '₹' + a, 56, I, { a: 'middle', w: 800 }); c.text(195, y + 118, b, 12, M, { a: 'middle' }); y += 138; }
        if (k === 'stats') { const w = (350 - 8 * (a.length - 1)) / a.length; a.forEach(([l, v], n) => { const x = 20 + n * (w + 8); glass(x, y, w, 78, 20); c.text(x + 12, y + 30, l, 10, M); c.text(x + 12, y + 56, v, 15, I, { w: 700 }); }); y += 90; }
        if (k === 'section') { c.text(24, y + 26, a, 15, I, { w: 700 }); y += 38; }
        if (k === 'rows') { const h = a.reduce((n, r) => n + (r.p !== undefined ? 62 : 54), 12); glass(20, y, 350, h); y += 6; a.forEach((r, n) => { c.circle(50, y + 27, 17, 'url(#orb)', 'opacity="0.85"'); c.text(50, y + 32, r.t[0], 13, '#10132B', { a: 'middle', w: 800 }); c.text(78, y + 24, r.t, 14, I, { w: 600 }); c.text(78, y + 41, r.s, 11, M); c.text(354, y + 32, r.v, 14, r.v.startsWith('-') ? '#FFB4C0' : I, { a: 'end', w: 700 }); if (r.p !== undefined) { c.rect(78, y + 49, 276, 4, '#ffffff2e', 2); c.rect(78, y + 49, 2.76 * r.p, 4, A, 2); y += 8; } y += 54; }); y += 14; }
        if (k === 'card') { c.rect(20, y, 350, 196, 'url(#orb2)', 30, 'opacity="0.92"'); glass(20, y, 350, 196, 30, 0.08); c.rect(44, y + 26, 40, 30, '#ffffffcc', 7); c.text(346, y + 46, a, 13, I, { a: 'end', w: 600 }); c.text(44, y + 122, b, 38, I, { w: 800 }); c.text(44, y + 168, d, 13, I, { ls: 2 }); y += 210; }
        if (k === 'ask') { glass(20, y, 350, 98, 22, 0.16); c.text(40, y + 30, a, 14, I, { w: 700 }); c.rect(40, y + 46, 190, 38, A, 19); c.text(135, y + 70, b, 13, '#10132B', { a: 'middle', w: 700 }); glass(244, y + 46, 104, 38, 19); c.text(296, y + 70, d, 13, I, { a: 'middle' }); y += 112; }
        if (k === 'tabs') { glass(20, y, 350, 42, 21); const w = 344 / a.length; a.forEach((s, n) => { if (n === b) c.rect(23 + n * w, y + 3, w, 36, '#fff', 18); c.text(23 + n * w + w / 2, y + 26, s, 12, n === b ? '#241B55' : I, { a: 'middle', w: n === b ? 700 : 400 }); }); y += 54; }
        if (k === 'chips') { let x = 20; a.forEach((s, n) => { const w = s.length * 7.4 + 30; if (x + w > 370) { x = 20; y += 42; } if (n === b) c.rect(x, y + 4, w, 34, A, 17); else glass(x, y + 4, w, 34, 17); c.text(x + w / 2, y + 26, s, 12, n === b ? '#10132B' : I, { a: 'middle', w: n === b ? 700 : 400 }); x += w + 8; }); y += 50; }
        if (k === 'fields') { for (const [l, v] of a) { glass(20, y, 350, 62, 18); c.text(38, y + 24, l, 11, M); c.text(38, y + 47, v, 16, I, { w: 600 }); y += 70; } }
        if (k === 'tiles') { a.forEach(([t, s], n) => { const x = 20 + (n % 2) * 179, ty = y + Math.floor(n / 2) * 122; glass(x, ty, 171, 112, 24, n === 0 ? 0.24 : 0.11); c.circle(x + 30, ty + 32, 16, n % 2 ? 'url(#orb2)' : 'url(#orb)'); c.text(x + 16, ty + 80, t, 15, I, { w: 700 }); c.text(x + 16, ty + 99, s, 11, M); }); y += Math.ceil(a.length / 2) * 122 + 8; }
        if (k === 'chart') y = chart(c, a, y, { line: A, fill: A, grid: '#ffffff33', ink: I, mute: M, parts: [A, '#9D8CFF', '#FF9BD2', '#FFD37A', '#7FC4FF'], width: 22, font: SANS, glow: true });
        if (k === 'logo') { c.circle(195, y + 44, 42, 'url(#orb)'); c.text(195, y + 58, '₹', 38, '#10132B', { a: 'middle', w: 700 }); y += 104; }
        if (k === 'button') { c.rect(20, y + 14, 350, 54, A, 27, 'filter="url(#glow)"'); c.text(195, y + 47, a, 15, '#10132B', { a: 'middle', w: 700 }); y += 78; }
      }
      return y;
    },
    nav(c, H, on) { c.rect(20, H - 82, 350, 62, '#fff', 31, 'fill-opacity="0.14" stroke="#fff" stroke-opacity="0.25"'); NAV.forEach(([ic], n) => icon(c, ic, [52, 108, 260, 316][n], H - 63, 24, n === on ? '#7CF5D2' : '#FFFFFF99')); c.circle(195, H - 51, 25, '#7CF5D2', 'filter="url(#glow)"'); icon(c, 'plus', 183, H - 63, 24, '#10132B', 2.4); },
  },
  paper: {
    label: 'C · Editorial paper', about: 'Warm paper, big serif headlines, rules and one vermilion accent. Like a finance magazine.', bg: '#F5F1E8',
    render(c, blocks) {
      const X = '#D9481F', I = '#17140F', M = '#7A7265', H = '#D8D1C1';
      let y = 40, section = 0;
      for (const [k, a, b, d] of blocks) {
        if (k === 'top') { if (b) c.text(24, y + 14, '← Back', 12, I); else c.text(24, y + 14, 'KOIN', 11, X, { ls: 3, w: 800 }); if (d) c.text(366, y + 14, d === 'gear' ? 'Settings' : d === 'plus' ? '+ New' : 'Delete', 12, d === 'delete' ? X : I, { a: 'end' }); c.text(22, y + 62, a, 40, I, { f: SERIF, ls: -1 }); c.line(24, y + 78, 366, y + 78, I, 2); y += 90; }
        if (k === 'art') { c.rect(0, 0, W, 430, X); c.circle(290, 120, 150, '#F5F1E8'); c.text(20, 400, '₹', 330, I, { f: SERIF, i: true }); y = 470; }
        if (k === 'title') { c.text(24, y + 24, a, 46, I, { f: SERIF, ls: -1.5 }); c.text(24, y + 74, b, 46, X, { f: SERIF, ls: -1.5, i: true }); y += 102; }
        if (k === 'note') { c.text(24, y + 14, a, 13, M, { f: SERIF, i: true }); y += 34; }
        if (k === 'hero') { c.text(24, y + 20, a, 14, M, { f: SERIF, i: true }); c.text(20, y + 88, b, 68, I, { f: SERIF, ls: -3 }); c.rect(24, y + 114, 28, 4, X); c.text(62, y + 120, d, 12, M); y += 138; }
        if (k === 'amount') { c.text(24, y + 80, '₹' + a, 88, I, { f: SERIF, ls: -3 }); c.text(24, y + 122, b, 13, M, { f: SERIF, i: true }); c.line(24, y + 134, 366, y + 134, H); y += 144; }
        if (k === 'stats') { for (const [l, v] of a) { c.text(24, y + 26, l, 14, I); c.path(`M${34 + l.length * 8} ${y + 24}H${356 - v.length * 11}`, `stroke="${M}" stroke-dasharray="1 5" fill="none"`); c.text(366, y + 26, v, 20, I, { a: 'end', f: SERIF }); y += 34; } y += 8; }
        if (k === 'section') { section++; c.text(24, y + 30, String(section).padStart(2, '0'), 12, X, { f: SERIF, i: true }); c.text(52, y + 30, a.toUpperCase(), 11, I, { ls: 2.5, w: 700 }); c.line(24, y + 40, 366, y + 40, I); y += 44; }
        if (k === 'rows') { for (const r of a) { c.text(24, y + 26, r.t, 19, I, { f: SERIF }); c.text(24, y + 44, r.s, 11, M); c.text(366, y + 32, r.v, 20, r.v.startsWith('-') ? X : I, { a: 'end', f: SERIF, i: true }); if (r.p !== undefined) { c.rect(24, y + 52, 342, 5, H); c.rect(24, y + 52, 3.42 * r.p, 5, r.p > 80 ? X : I); y += 8; } c.line(24, y + 56, 366, y + 56, H); y += 58; } }
        if (k === 'card') { c.rect(24, y, 342, 190, I, 2); c.rect(24, y, 14, 190, X); c.text(58, y + 42, a.toUpperCase(), 11, '#F5F1E8', { ls: 2.5 }); c.text(56, y + 116, b, 44, '#F5F1E8', { f: SERIF }); c.line(58, y + 140, 342, y + 140, '#F5F1E840'); c.text(58, y + 168, d, 13, '#F5F1E8', { f: SERIF, i: true }); y += 204; }
        if (k === 'ask') { c.line(24, y + 4, 366, y + 4, I, 2); c.text(24, y + 34, a, 20, I, { f: SERIF }); c.text(24, y + 56, 'Is this the right amount?', 12, M, { f: SERIF, i: true }); c.rect(24, y + 68, 180, 38, I); c.text(114, y + 92, b, 12, '#F5F1E8', { a: 'middle', w: 700 }); c.text(230, y + 92, d + '  →', 13, X, { w: 700 }); y += 120; }
        if (k === 'tabs') { let x = 24; a.forEach((s, n) => { const size = 19; c.text(x, y + 28, s, size, n === b ? I : '#B4AC9D', { f: SERIF, i: n !== b }); const w = s.length * 10.2; if (n === b) c.rect(x, y + 36, w, 3, X); x += w + 20; }); y += 52; }
        if (k === 'chips') { let x = 24; a.forEach((s, n) => { const w = s.length * 8 + 22; if (x + w > 366) { x = 24; y += 40; } c.rect(x, y + 4, w, 32, n === b ? X : 'none', 0, `stroke="${n === b ? X : I}"`); c.text(x + w / 2, y + 25, s, 13, n === b ? '#fff' : I, { a: 'middle', f: SERIF }); x += w + 6; }); y += 48; }
        if (k === 'fields') { for (const [l, v] of a) { c.text(24, y + 22, l.toUpperCase(), 10, M, { ls: 2 }); c.text(24, y + 52, v, 26, I, { f: SERIF }); c.line(24, y + 64, 366, y + 64, I); y += 74; } }
        if (k === 'tiles') { a.forEach(([t, s], n) => { c.text(24, y + 34, String(n + 1).padStart(2, '0'), 13, X, { f: SERIF, i: true }); c.text(64, y + 36, t, 28, I, { f: SERIF }); c.text(366, y + 34, s || '→', 12, M, { a: 'end' }); c.line(24, y + 52, 366, y + 52, H); y += 58; }); y += 6; }
        if (k === 'chart') y = chart(c, a, y, { line: X, fill: I, grid: H, ink: I, mute: M, parts: [X, I, '#8A8272', '#BCB4A2', '#D8D1C1'], width: 34, font: SERIF });
        if (k === 'logo') { c.text(24, y + 64, 'koin.', 64, I, { f: SERIF, ls: -2 }); c.rect(196, y + 54, 12, 12, X); y += 90; }
        if (k === 'button') { c.rect(24, y + 14, 342, 56, I); c.text(44, y + 48, a, 18, '#F5F1E8', { f: SERIF }); c.text(346, y + 49, '→', 20, X, { a: 'end' }); y += 80; }
      }
      return y;
    },
    nav(c, H, on) { c.rect(0, H - 68, W, 68, '#F5F1E8'); c.line(24, H - 68, 366, H - 68, '#17140F', 2); NAV.forEach(([, l], n) => { const x = [46, 118, 272, 344][n]; c.text(x, H - 32, l, 13, n === on ? '#D9481F' : '#17140F', { a: 'middle', f: SERIF, i: n !== on }); }); c.rect(174, H - 58, 42, 42, '#D9481F'); icon(c, 'plus', 183, H - 49, 24, '#fff'); },
  },
  bento: {
    label: 'D · Bento', about: 'Bold rounded blocks of different sizes, electric blue and lime. Playful and clear.', bg: '#ECEEF3',
    render(c, blocks) {
      const B = '#3552FF', L = '#D4FF4F', I = '#0E1016', M = '#747A88';
      const card = (x, y, w, h, fill = '#fff', r = 28) => c.rect(x, y, w, h, fill, r);
      let y = 40;
      for (const [k, a, b, d] of blocks) {
        if (k === 'top') { if (b) { card(16, y, 44, 44, '#fff', 16); icon(c, 'back', 27, y + 11, 22, I, 2.2); } c.text(b ? 74 : 20, y + 31, a, 24, I, { w: 800, ls: -0.5 }); if (d) { card(330, y, 44, 44, d === 'delete' ? '#FFE3E0' : I, 16); if (d === 'delete') c.text(352, y + 29, '×', 22, '#D2382B', { a: 'middle' }); else icon(c, d, 341, y + 11, 22, '#fff'); } y += 58; }
        if (k === 'art') { card(16, 60, 220, 250, B); card(246, 60, 128, 120, L); card(246, 190, 128, 120, I); card(16, 320, 130, 130, I); card(156, 320, 218, 130, '#fff'); c.text(36, 290, '₹', 150, '#fff', { w: 800 }); c.circle(310, 120, 30, I); c.text(310, 262, '37%', 30, '#fff', { a: 'middle', w: 800 }); arc(c, 81, 385, 36, [[60, L], [40, '#ffffff33']], 14); c.path(smooth(spread(daily, 176, 345, 178, 80)), `fill="none" stroke="${B}" stroke-width="4" stroke-linecap="round"`); y = 490; }
        if (k === 'title') { c.text(20, y + 24, a, 42, I, { w: 800, ls: -2 }); c.text(20, y + 70, b, 42, B, { w: 800, ls: -2 }); y += 92; }
        if (k === 'note') { c.text(20, y + 14, a, 13, M); y += 34; }
        if (k === 'hero') { card(16, y, 358, 150, B); c.circle(340, y + 20, 56, '#ffffff1f'); c.text(36, y + 38, a, 13, '#ffffffc0'); c.text(34, y + 96, b, 50, '#fff', { w: 800, ls: -2 }); c.rect(36, y + 112, d.length * 6.6 + 24, 26, L, 13); c.text(48, y + 130, d, 11, I, { w: 700 }); y += 160; }
        if (k === 'amount') { card(16, y, 358, 138, I); c.text(36, y + 36, 'Amount', 12, '#ffffff99'); c.text(36, y + 100, '₹' + a, 60, '#fff', { w: 800, ls: -2 }); c.text(354, y + 36, b, 12, L, { a: 'end' }); y += 148; }
        if (k === 'stats') { const fills = [[L, I], ['#fff', I], [I, '#fff']]; const wide = a.length === 3 ? [132, 92, 118] : [175, 175]; let x = 16; a.forEach(([l, v], n) => { const [f, t] = fills[n]; card(x, y, wide[n], 92, f, 24); c.text(x + 14, y + 34, l, 11, t, { w: 600 }); c.text(x + 14, y + 68, v, v.length > 8 ? 15 : 20, t, { w: 800 }); x += wide[n] + 8; }); y += 102; }
        if (k === 'section') { c.text(20, y + 26, a, 17, I, { w: 800 }); y += 38; }
        if (k === 'rows') { for (const r of a) { const h = r.p !== undefined ? 70 : 60; card(16, y, 358, h, '#fff', 22); const n = a.indexOf(r) % 3; card(28, y + 12, 36, 36, [B, L, I][n], 13); c.text(46, y + 36, r.t[0], 15, n === 1 ? I : '#fff', { a: 'middle', w: 800 }); c.text(76, y + 28, r.t, 14, I, { w: 700 }); c.text(76, y + 45, r.s, 11, M); c.text(358, y + 36, r.v, 15, I, { a: 'end', w: 800 }); if (r.p !== undefined) { c.rect(76, y + 54, 282, 6, '#ECEEF3', 3); c.rect(76, y + 54, 2.82 * r.p, 6, r.p > 80 ? '#FF6A3D' : B, 3); } y += h + 8; } }
        if (k === 'card') { card(16, y, 358, 196, I, 30); c.circle(330, y + 56, 46, B); c.circle(290, y + 56, 46, L, 'opacity="0.85"'); c.text(36, y + 40, a, 13, '#fff', { w: 700 }); c.text(36, y + 134, b, 42, '#fff', { w: 800, ls: -1 }); c.text(36, y + 172, d, 13, '#ffffff99', { ls: 1.5 }); y += 206; }
        if (k === 'ask') { card(16, y, 358, 104, L, 24); c.text(34, y + 34, a, 16, I, { w: 800 }); c.rect(34, y + 50, 200, 40, I, 20); c.text(134, y + 75, b, 13, '#fff', { a: 'middle', w: 700 }); c.rect(244, y + 50, 112, 40, '#fff', 20); c.text(300, y + 75, d, 13, I, { a: 'middle', w: 700 }); y += 114; }
        if (k === 'tabs') { const w = (358 - 6 * (a.length - 1)) / a.length; a.forEach((s, n) => { const x = 16 + n * (w + 6); card(x, y, w, 42, n === b ? I : '#fff', 15); c.text(x + w / 2, y + 26, s, 12, n === b ? L : M, { a: 'middle', w: 700 }); }); y += 52; }
        if (k === 'chips') { let x = 16; a.forEach((s, n) => { const w = s.length * 7.6 + 30; if (x + w > 374) { x = 16; y += 44; } card(x, y + 4, w, 36, n === b ? B : '#fff', 14); c.text(x + w / 2, y + 27, s, 12, n === b ? '#fff' : I, { a: 'middle', w: 700 }); x += w + 6; }); y += 52; }
        if (k === 'fields') { for (const [l, v] of a) { card(16, y, 358, 66, '#fff', 22); c.text(34, y + 27, l, 11, M, { w: 700 }); c.text(34, y + 50, v, 17, I, { w: 800 }); y += 74; } }
        if (k === 'tiles') { const fills = [[B, '#fff'], ['#fff', I], [L, I], [I, '#fff'], ['#fff', I], [B, '#fff']]; let l = y, r = y; a.forEach(([t, s], n) => { const h = [150, 112, 112, 150, 112, 112][n]; const left = l <= r, x = left ? 16 : 199, ty = left ? l : r; const [f, ink] = fills[n]; card(x, ty, 175, h, f, 28); c.circle(x + 30, ty + 30, 14, ink, 'opacity="0.9"'); c.text(x + 18, ty + h - 34, t, 17, ink, { w: 800 }); c.text(x + 18, ty + h - 15, s, 11, ink); if (left) l += h + 8; else r += h + 8; }); y = Math.max(l, r); }
        if (k === 'chart') { card(16, y, 358, a === 'donut' ? 230 : 156, '#fff', 28); y = chart(c, a, y, { line: B, fill: B, grid: '#E3E5EC', ink: I, mute: M, parts: [B, L, I, '#9AA8FF', '#C9CDD8'], width: 30, font: SANS }) + 4; }
        if (k === 'logo') { card(149, y, 92, 92, B, 30); c.circle(195, y + 46, 24, L); c.text(195, y + 56, '₹', 28, I, { a: 'middle', w: 800 }); y += 108; }
        if (k === 'button') { card(16, y + 14, 358, 58, B, 22); c.text(195, y + 49, a, 15, '#fff', { a: 'middle', w: 800 }); y += 80; }
      }
      return y;
    },
    nav(c, H, on) { c.rect(16, H - 84, 358, 68, '#0E1016', 26); NAV.forEach(([ic, l], n) => { const x = [52, 112, 278, 338][n]; icon(c, ic, x - 11, H - 71, 22, n === on ? '#D4FF4F' : '#8C92A0', 2); c.text(x, H - 32, l, 9, n === on ? '#D4FF4F' : '#8C92A0', { a: 'middle', w: 700 }); }); c.rect(168, H - 77, 54, 54, '#D4FF4F', 20); icon(c, 'plus', 183, H - 62, 24, '#0E1016', 2.6); },
  },
};

function chart(c, kind, y, s) {
  if (kind === 'donut') {
    const cy = y + 116;
    arc(c, 195, cy, 86, [33, 31, 17, 11, 8].map((v, n) => [v, s.parts[n]]), s.width);
    c.text(195, cy + 4, '₹11 110', 24, s.ink, { a: 'middle', w: 700, f: s.font });
    c.text(195, cy + 24, 'spent', 11, s.mute, { a: 'middle' });
    return y + 230;
  }
  if (kind === 'bars') {
    daily.forEach((v, n) => c.rect(34 + n * 27.6, y + 130 - v * 1.2, 16, v * 1.2 + 4, n === 7 ? s.line : s.fill, 6, n === 7 ? '' : 'opacity="0.3"'));
    c.line(30, y + 140, 360, y + 140, s.grid);
    return y + 156;
  }
  const pts = spread(daily, 36, y + 24, 318, 104);
  c.path(`M36 ${y + 52}H354`, `stroke="${s.mute}" stroke-dasharray="3 6" opacity="0.6" fill="none"`);
  c.path(`${smooth(pts)}L354 ${y + 136}L36 ${y + 136}Z`, `fill="${s.fill}" opacity="0.14"`);
  c.path(smooth(pts), `fill="none" stroke="${s.line}" stroke-width="3" stroke-linecap="round" ${s.glow ? 'filter="url(#glow)"' : ''}`);
  c.circle(pts[7][0], pts[7][1], 6, s.ink, `stroke="${s.line}" stroke-width="3"`);
  return y + 156;
}

const DEFS = `<defs>
<linearGradient id="aurora" x1="0" y1="0" x2="0.4" y2="1"><stop offset="0" stop-color="#2A1B66"/><stop offset="0.5" stop-color="#171A45"/><stop offset="1" stop-color="#0A3340"/></linearGradient>
<linearGradient id="orb" x1="0" y1="0" x2="1" y2="1"><stop offset="0" stop-color="#7CF5D2"/><stop offset="1" stop-color="#9D8CFF"/></linearGradient>
<linearGradient id="orb2" x1="0" y1="0" x2="1" y2="1"><stop offset="0" stop-color="#FF8FC7"/><stop offset="1" stop-color="#6D5BFF"/></linearGradient>
<radialGradient id="halo"><stop offset="0" stop-color="#9D5CFF" stop-opacity="0.55"/><stop offset="1" stop-color="#9D5CFF" stop-opacity="0"/></radialGradient>
<filter id="glow" x="-30%" y="-60%" width="160%" height="220%"><feDropShadow dx="0" dy="4" stdDeviation="7" flood-color="#7CF5D2" flood-opacity="0.55"/></filter>
</defs>`;

const sections = [];
for (const [key, style] of Object.entries(styles)) {
  mkdirSync(key, { recursive: true });
  const figures = [], sheet = [];
  screens.forEach(([file, label, blocks, nav], k) => {
    const c = canvas();
    const end = style.render(c, blocks);
    const H = Math.max(844, end + (nav === undefined ? 24 : 104));
    if (nav !== undefined) style.nav(c, H, nav);
    const aura = key === 'glass' ? `<circle cx="330" cy="120" r="220" fill="url(#halo)"/><circle cx="20" cy="${H - 180}" r="240" fill="url(#halo)"/>` : '';
    const body = `<rect width="${W}" height="${H}" fill="${style.bg}"/>${aura}<text x="28" y="26" font-family="${SANS}" font-size="12" font-weight="600" fill="${['noir', 'glass'].includes(key) || (key === 'paper' && file === 'welcome') ? '#fff' : '#111'}">9:41</text>`;
    const svg = (inner) => `<clipPath id="f${k}"><rect width="${W}" height="${H}" rx="38"/></clipPath><g clip-path="url(#f${k})">${inner}</g>`;
    const status = c.out.length && key === 'paper' && file === 'welcome' ? `<text x="28" y="26" font-family="${SANS}" font-size="12" font-weight="600" fill="#fff">9:41</text>` : '';
    const inner = body + c.out.join('') + status;
    const name = `${String(k + 1).padStart(2, '0')}-${file}.svg`;
    writeFileSync(`${key}/${name}`, `<svg xmlns="http://www.w3.org/2000/svg" width="${W}" height="${H}" viewBox="0 0 ${W} ${H}">${DEFS}${svg(inner)}</svg>`);
    figures.push(`<figure><figcaption>${k + 1}. ${label}</figcaption><a href="${key}/${name}"><img src="${key}/${name}" alt="${label}"></a></figure>`);
    sheet.push(`<svg x="${(k % 5) * 410 + 20}" y="${Math.floor(k / 5) * 940 + 20}" width="390" height="920" viewBox="0 0 390 920" preserveAspectRatio="xMidYMin meet">${svg(inner)}</svg>`);
  });
  if (process.env.SHEET) writeFileSync(`${process.env.SHEET}/${key}.svg`, `<svg xmlns="http://www.w3.org/2000/svg" width="2840" height="2840" viewBox="0 0 2840 2840"><rect width="100%" height="100%" fill="#8a8f98"/>${DEFS}${sheet.join('')}</svg>`);
  sections.push(`<section id="${key}"><h2>${style.label}</h2><p>${style.about}</p><main>${figures.join('')}</main></section>`);
}

writeFileSync('index.html', `<!doctype html><html lang="en"><meta charset="utf-8"><title>Koin premium designs</title>
<style>body{margin:0;padding:28px;background:#D5D8DE;color:#141726;font:15px -apple-system,sans-serif}nav{position:sticky;top:0;background:#D5D8DE;padding:10px 0;z-index:1}nav a{display:inline-block;margin-right:10px;padding:8px 16px;border-radius:20px;background:#141726;color:#fff;text-decoration:none}main{display:flex;flex-wrap:wrap;gap:26px;align-items:flex-start}figure{margin:0}figcaption{font-weight:700;margin-bottom:8px}img{display:block;width:290px;height:auto;filter:drop-shadow(0 14px 24px #1B2A3040)}h2{margin:36px 0 4px}</style>
<h1>Koin · four premium directions</h1><nav>${Object.entries(styles).map(([k, s]) => `<a href="#${k}">${s.label}</a>`).join('')}</nav>${sections.join('')}`);
