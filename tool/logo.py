import glob, os
from PIL import Image, ImageDraw

SKINS = {
    'pine': ('24424D', 'CDF267', 'CFC3F2', '82D08B'),
    'mint': ('BFD9CB', '1F1F1F', 'FFFFFF', 'E8DC84'),
    'mono': ('0B0B0C', 'C9E1DC', 'E3DDEE', 'F3E4D7'),
    'sky': ('B9CBE6', '26345C', 'FFFFFF', '8FE3B4'),
    'midnight': ('0E1430', 'A6F06A', '6FD9E4', 'F4A09A'),
    'dark': ('1B1E29', 'C6EF6B', 'C9BEF5', '7C74FF'),
}

def ellipse(cy, rx, ry):
    return f'M{54 - rx},{cy}a{rx},{ry} 0,1 0,{2 * rx},0a{rx},{ry} 0,1 0,{-2 * rx},0Z'

RES = 'android/app/src/main/res'
NS = 'xmlns:android="http://schemas.android.com/apk/res/android"'

def write(path, text):
    os.makedirs(os.path.dirname(path), exist_ok=True)
    open(path, 'w').write(text)

def vector(colors, ring, background=None, solid=False):
    top, middle, bottom = colors
    paths = ''
    for cy, color in ((66, bottom), (55, middle), (44, top)):
        if solid:
            cy = 55 + (cy - 55) * 13 / 11
            paths += f'    <path android:fillColor="#{color}" android:pathData="{ellipse(cy, 21, 5.5)}" />\n'
        else:
            paths += f'    <path android:fillColor="#{color}" android:strokeColor="#{ring}" android:strokeWidth="2.5" android:pathData="{ellipse(cy, 19.75, 7.75)}" />\n'
    view = '108" android:viewportHeight="108'
    body = paths
    if background:
        view = '72" android:viewportHeight="72'
        body = f'    <path android:fillColor="#{background}" android:pathData="M18,0H54A18,18 0,0 1,72,18V54A18,18 0,0 1,54,72H18A18,18 0,0 1,0,54V18A18,18 0,0 1,18,0Z" />\n    <group android:translateX="-18" android:translateY="-18">\n{paths}    </group>\n'
    return f'<vector {NS} android:width="108dp" android:height="108dp" android:viewportWidth="{view}">\n{body}</vector>\n'

write(f'{RES}/drawable/logo_mono.xml', vector(['FFFFFF'] * 3, 'FFFFFF', solid=True))
for name, (bg, *colors) in SKINS.items():
    write(f'{RES}/drawable/logo_{name}.xml', vector(colors, bg))
    write(f'{RES}/mipmap-anydpi/ic_{name}.xml', vector(colors, bg, bg))
    write(f'{RES}/mipmap-anydpi-v26/ic_{name}.xml', f'<adaptive-icon {NS}>\n    <background android:drawable="@color/bg_{name}" />\n    <foreground android:drawable="@drawable/logo_{name}" />\n    <monochrome android:drawable="@drawable/logo_mono" />\n</adaptive-icon>\n')
write(f'{RES}/values/logo_colors.xml', '<resources>\n' + ''.join(f'    <color name="bg_{n}">#{v[0]}</color>\n' for n, v in SKINS.items()) + '</resources>\n')

for stale in glob.glob(f'{RES}/mipmap-*/ic_launcher*') + glob.glob(f'{RES}/drawable/ic_launcher_*'):
    os.remove(stale)

S = 1024
def p(v): return (v - 18) * S / 72
bg, top, middle, bottom = ('#' + c for c in SKINS['pine'])
icon = Image.new('RGB', (S, S), bg)
d = ImageDraw.Draw(icon)
for cy, color in ((66, bottom), (55, middle), (44, top)):
    d.ellipse([p(33), p(cy - 9), p(75), p(cy + 9)], fill=color, outline=bg, width=round(2.5 * S / 72))
for f in glob.glob('ios/Runner/Assets.xcassets/AppIcon.appiconset/*.png'):
    size = Image.open(f).width
    icon.resize((size, size), Image.LANCZOS).save(f)
icon.resize((360, 360), Image.LANCZOS).save('tool/preview.png')
