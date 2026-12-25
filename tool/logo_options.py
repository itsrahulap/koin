from PIL import Image, ImageDraw, ImageFont

BG, W, LAV, LIME, GREEN = '#24424D', '#FFFFFF', '#CFC3F2', '#CDF267', '#82D08B'
K = 12
S = 72 * K

class Pen:
    def __init__(self, bg=BG):
        self.img = Image.new('RGB', (S, S), bg)
        self.d = ImageDraw.Draw(self.img)
    def box(self, x0, y0, x1, y1): return [x0 * K, y0 * K, x1 * K, y1 * K]
    def circle(self, x, y, r, c, outline=None, width=0):
        self.d.ellipse(self.box(x - r, y - r, x + r, y + r), fill=c, outline=outline, width=int(width * K))
    def rect(self, x0, y0, x1, y1, r, c, outline=None, width=0):
        self.d.rounded_rectangle(self.box(x0, y0, x1, y1), r * K, fill=c, outline=outline, width=int(width * K))
    def pie(self, x, y, r, a, b, c): self.d.pieslice(self.box(x - r, y - r, x + r, y + r), a, b, fill=c)
    def arc(self, x, y, r, a, b, c, width): self.d.arc(self.box(x - r, y - r, x + r, y + r), a, b, fill=c, width=int(width * K))
    def line(self, points, c, width):
        self.d.line([(x * K, y * K) for x, y in points], fill=c, width=int(width * K), joint='curve')
        for x, y in points: self.circle(x, y, width / 2, c)
    def poly(self, points, c): self.d.polygon([(x * K, y * K) for x, y in points], fill=c)

def shapes_k(p):
    p.rect(17, 13, 28, 59, 5.5, W); p.pie(31, 13, 22, 0, 90, LAV); p.pie(31, 59, 22, 270, 360, LIME); p.circle(49, 36, 6, GREEN)
def coins(p):
    p.circle(29, 36, 18, LAV); p.circle(45, 36, 18, LIME); p.circle(45, 36, 11, None, BG, 3)
def coin_cut(p):
    p.circle(36, 36, 25, LIME); p.line([(28, 24), (28, 48)], BG, 7); p.line([(46, 24), (32, 36), (46, 48)], BG, 7)
def stack(p):
    for y, c in ((48, GREEN), (37, LAV), (26, LIME)):
        p.d.ellipse(p.box(15, y - 9, 57, y + 9), fill=c, outline=BG, width=int(2.5 * K))
def donut(p):
    for a, b, c in ((-90, 40, LIME), (47, 150, LAV), (157, 263, GREEN)): p.arc(36, 36, 24, a, b, c, 11)
    p.circle(36, 36, 6, W)
def wallet(p):
    p.rect(14, 24, 56, 56, 9, LAV); p.rect(19, 16, 47, 30, 6, LIME); p.rect(14, 26, 56, 56, 9, LAV); p.rect(38, 34, 60, 48, 7, W); p.circle(45.5, 41, 3.5, BG)
def cards(p):
    p.rect(14, 18, 48, 40, 6, GREEN); p.rect(22, 30, 60, 55, 6, LAV, BG, 2.5); p.rect(27, 36, 37, 43, 2, BG); p.line([(28, 49), (48, 49)], BG, 2.5)
def stroke_k(p):
    p.line([(23, 17), (23, 55)], W, 10); p.line([(50, 17), (31, 36)], LIME, 10); p.line([(36, 33), (50, 55)], LAV, 10)
def bars(p):
    for x, y, c in ((16, 42, GREEN), (31, 33, LAV), (46, 27, LIME)): p.rect(x, y, x + 11, 57, 5.5, c)
    p.circle(51.5, 17, 7, W)
def rupee(p):
    p.circle(36, 36, 25, LAV); p.circle(36, 36, 19.5, None, BG, 1.6); p.line([(27, 24), (45, 24)], BG, 3.6); p.line([(27, 31.5), (45, 31.5)], BG, 3.6); p.arc(33, 31.5, 9.3, 270, 90, BG, 3.6); p.line([(27, 39), (33, 39), (43, 50)], BG, 3.6)
def chevron(p):
    p.rect(15, 14, 27, 58, 6, LIME); p.poly([(30, 36), (48, 14), (60, 14), (42, 36), (60, 58), (48, 58)], W)
def quarters(p):
    p.pie(35, 35, 22, 180, 270, LAV); p.pie(37, 35, 22, 270, 360, LIME); p.pie(35, 37, 22, 90, 180, GREEN); p.circle(48, 48, 11, W)
def slot(p):
    p.pie(36, 35, 20, 180, 360, LIME); p.circle(36, 27, 4, BG); p.rect(13, 35, 59, 43, 4, W); p.pie(36, 47, 14, 0, 180, LAV)
def rings(p):
    p.arc(36, 36, 26, 40, 320, LAV, 7); p.arc(36, 36, 16, 220, 140, LIME, 7); p.circle(36, 36, 6, W)
def sprout(p):
    p.line([(36, 58), (36, 30)], W, 5); p.pie(36, 16, 20, 90, 180, LIME); p.pie(36, 22, 20, 0, 90, GREEN); p.circle(36, 58, 5, LAV)
def dots(p):
    for y in (17, 30, 43, 56): p.circle(22, y, 5.8, W)
    for x, y, c in ((35, 36, LIME), (45, 26, LAV), (53, 17, LAV), (45, 47, GREEN), (53, 56, GREEN)): p.circle(x, y, 5.8, c)

designs = [shapes_k, coins, coin_cut, stack, donut, wallet, cards, stroke_k, bars, rupee, chevron, quarters, slot, rings, sprout, dots]
cell, gap, label = 260, 40, 44
sheet = Image.new('RGB', (4 * cell + 5 * gap, 4 * (cell + label) + 5 * gap), '#EEF0F4')
draw = ImageDraw.Draw(sheet)
font = ImageFont.truetype('/System/Library/Fonts/Supplemental/Arial Bold.ttf', 30)
mask = Image.new('L', (cell * 4, cell * 4), 0)
ImageDraw.Draw(mask).rounded_rectangle([0, 0, cell * 4 - 1, cell * 4 - 1], cell * 4 * 0.28, fill=255)
mask = mask.resize((cell, cell), Image.LANCZOS)
for i, design in enumerate(designs):
    pen = Pen()
    design(pen)
    x = gap + (i % 4) * (cell + gap)
    y = gap + (i // 4) * (cell + label + gap)
    sheet.paste(pen.img.resize((cell, cell), Image.LANCZOS), (x, y), mask)
    draw.text((x + cell / 2, y + cell + 24), str(i + 1), font=font, fill='#141726', anchor='mm')
sheet.save('design/logo-options.png')
