import base64, glob, os, struct

cards = []
for png in sorted(glob.glob('design/screens/*.png')):
    data = open(png, 'rb').read()
    width, height = (v // 2 for v in struct.unpack('>II', data[16:24]))
    name = os.path.basename(png)[:-4]
    title = name[3:].replace('-', ' ').capitalize()
    open(png[:-4] + '.svg', 'w').write(
        f'<svg xmlns="http://www.w3.org/2000/svg" width="{width}" height="{height}" viewBox="0 0 {width} {height}">'
        f'<clipPath id="c"><rect width="{width}" height="{height}" rx="36"/></clipPath>'
        f'<image clip-path="url(#c)" width="{width}" height="{height}" href="data:image/png;base64,{base64.b64encode(data).decode()}"/></svg>')
    cards.append(f'<figure><figcaption>{int(name[:2])}. {title}</figcaption><a href="{name}.svg"><img src="{name}.svg?v={int(os.path.getmtime(png))}" alt="{title}"></a></figure>')
    os.remove(png)

open('design/screens/index.html', 'w').write(
    '<!doctype html><html lang="en"><meta charset="utf-8"><title>Koin screens</title>'
    '<style>body{margin:0;padding:28px;background:#CFD9DB;color:#141726;font:15px -apple-system,sans-serif}main{display:flex;flex-wrap:wrap;gap:28px;align-items:flex-start}figure{margin:0}figcaption{font-weight:700;margin-bottom:8px}img{display:block;width:300px;height:auto;filter:drop-shadow(0 12px 20px #1B2A3033)}</style>'
    f'<h1>Koin · all {len(cards)} screens, full length</h1><main>{"".join(cards)}</main>')
print(len(cards))
