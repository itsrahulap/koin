INK, MUTE, SOFT, LINE, HERO, LAV, LIME, GREEN, CREAM = '#111418', '#6D737D', '#F4F5F8', '#E6E7EC', '#24424D', '#CFC3F2', '#CDF267', '#82D08B', '#F8EFE7'
out = []
def rect(x, y, w, h, fill, r=0, extra=''): out.append(f'<rect x="{x}" y="{y}" width="{w}" height="{h}" rx="{r}" fill="{fill}" {extra}/>')
def circle(x, y, r, fill): out.append(f'<circle cx="{x}" cy="{y}" r="{r}" fill="{fill}"/>')
def text(x, y, s, size=14, fill=INK, w=400, a='middle'): out.append(f'<text x="{x}" y="{y}" font-size="{size}" font-weight="{w}" fill="{fill}" text-anchor="{a}">{s}</text>')
def path(d, stroke, width=2): out.append(f'<path d="{d}" fill="none" stroke="{stroke}" stroke-width="{width}" stroke-linecap="round" stroke-linejoin="round"/>')

TYPES, PERIODS = ['Spend', 'Income', 'Transfer'], ['Day', 'Week', 'Month', 'Year', 'Once']
ARROWS = {'Spend': 'M0 10L10 0M3 0h7v7', 'Income': 'M10 0L0 10M7 10H0V3', 'Transfer': 'M0 3h10M7 0l3 3-3 3M10 9H0M3 6L0 9l3 3'}

def underline(x, y, items, on):
    w = 320 / len(items)
    rect(x, y + 40, 320, 1.5, LINE)
    for i, s in enumerate(items):
        text(x + i * w + w / 2, y + 26, s, 15 if i == on else 14, INK if i == on else MUTE, 700 if i == on else 400)
        if i == on: rect(x + i * w + w / 2 - 16, y + 38, 32, 4, HERO, 2)

def chips(x, y, items, on):
    w = (320 - 8 * (len(items) - 1)) / len(items)
    for i, s in enumerate(items):
        px = x + i * (w + 8)
        rect(px, y + 6, w, 38, LIME if i == on else '#fff', 12, '' if i == on else f'stroke="{LINE}" stroke-width="1.5"')
        text(px + w / 2, y + 30, s, 13, INK, 700 if i == on else 400)

def tiles(x, y, items, on):
    w = (320 - 8 * (len(items) - 1)) / len(items)
    for i, s in enumerate(items):
        px = x + i * (w + 8)
        fill = [LAV, GREEN, CREAM][i % 3]
        rect(px, y, w, 72, fill if i == on else SOFT, 18, f'stroke="{INK}" stroke-width="2"' if i == on else '')
        if s in ARROWS:
            circle(px + w / 2, y + 27, 15, '#fff')
            out.append(f'<g transform="translate({px + w / 2 - 5} {y + 22})">'); path(ARROWS[s], INK); out.append('</g>')
        else:
            text(px + w / 2, y + 36, {'Day': '1', 'Week': '7', 'Month': '30', 'Year': '365', 'Once': '✓'}[s], 17, INK, 700)
        text(px + w / 2, y + 60, s, 12, INK, 700 if i == on else 400)

def headline(x, y, items, on):
    px = x
    for i, s in enumerate(items):
        size = (26 if i == on else 18) if len(items) < 4 else (22 if i == on else 14)
        width = len(s) * size * 0.56
        text(px, y + 30, s, size, INK if i == on else '#B4B8C0', 800 if i == on else 600, 'start')
        if i == on: circle(px + width / 2, y + 44, 3.5, GREEN)
        px += width + (18 if len(items) < 4 else 14)

def raised(x, y, items, on):
    w = 312 / len(items)
    rect(x, y, 320, 48, '#ECEEF2', 14)
    for i, s in enumerate(items):
        if i == on:
            rect(x + 4 + i * w, y + 4, w, 40, '#fff', 11, 'filter="url(#s)"')
            circle(x + 4 + i * w + w / 2, y + 37, 2.5, HERO)
        text(x + 4 + i * w + w / 2, y + 28, s, 13, INK if i == on else MUTE, 700 if i == on else 400)

def dropdown(x, y, items, on):
    label = 'Type' if len(items) < 4 else 'Repeats every'
    rect(x, y, 320, 52, SOFT, 16)
    text(x + 18, y + 31, label, 13, MUTE, 400, 'start')
    rect(x + 196, y + 9, 112, 34, HERO, 17)
    text(x + 244, y + 31, items[on], 13, '#fff', 700)
    path(f'M{x + 286} {y + 23}l5 6 5-6', '#fff')

options = [
    ('A · Underline', 'Light and quiet. Takes the least height.', underline),
    ('B · Lime chips', 'Separate buttons, easy to tap.', chips),
    ('C · Picture tiles', 'The boldest, matches the colour tiles.', tiles),
    ('D · Big words', 'Premium, magazine look. No box at all.', headline),
    ('E · Raised card', 'Closest to now, but softer.', raised),
    ('F · Drop-down row', 'One line; the choices open when tapped.', dropdown),
]
W, H, CH = 800, 60 + 3 * 250, 230
for k, (name, note, draw) in enumerate(options):
    x, y = 24 + (k % 2) * 388, 24 + (k // 2) * 250
    rect(x, y, 364, CH, '#fff', 26)
    text(x + 22, y + 34, name, 18, INK, 800, 'start')
    text(x + 22, y + 54, note, 12, MUTE, 400, 'start')
    draw(x + 22, y + 74, TYPES, 0)
    draw(x + 22, y + 150, PERIODS, 2)
H = 24 + 3 * 250
open('options.svg', 'w').write(f'<svg xmlns="http://www.w3.org/2000/svg" width="{W}" height="{H}" viewBox="0 0 {W} {H}" font-family="-apple-system, Helvetica, sans-serif"><filter id="s" x="-20%" y="-30%" width="140%" height="180%"><feDropShadow dx="0" dy="3" stdDeviation="4" flood-opacity="0.16"/></filter><rect width="100%" height="100%" fill="#CFD9DB"/>{"".join(out)}</svg>')
