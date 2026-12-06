"""Drawings of spec 030. Run from the repository root: python -I specs/030-unified-world/art.py .

1. Friends the design folder does not have (hermit crab, whale) and a sleeping pose for every
   friend, in the structure of the eight design friends (130 x 130 canvas).
2. Outfits under their catalog ids: the eight design accessories, plus a life vest and a cape.
3. With --flatten (once): the old scene and map drawings turned flat in place (gradients become
   their middle colour, dark outlines go), geometry unchanged.
"""
import pathlib
import re
import sys

SVG = ('<svg xmlns="http://www.w3.org/2000/svg" width="256" height="256" viewBox="0 0 130 130" '
       'role="img" aria-label="{label}">{body}</svg>')
INK = '#0A2A6B'


def clean(text):
    text = re.sub(r'<metadata>.*?</metadata>', '', text, flags=re.S)
    return text.replace(' xmlns:c2pa="http://c2pa.org/manifest"', '').strip()


def write(path, text):
    path.parent.mkdir(parents=True, exist_ok=True)
    path.write_text(text + '\n', encoding='utf-8', newline='\n')


def face(y, mouth_y):
    """The friends' face: blush, bean eyes with a glint, a small smile."""
    blush = ''.join(
        f'<ellipse cx="{x}" cy="{y + 12}" rx="7" ry="4.5" fill="#FF9DB0" opacity=".7"/>'
        for x in (38, 92))
    eyes = ''.join(f'<circle cx="{x}" cy="{y}" r="5" fill="{INK}"/>' for x in (49, 81))
    glints = ''.join(f'<circle cx="{x}" cy="{y - 1.8}" r="1.7" fill="#fff"/>' for x in (50.8, 82.8))
    smile = (f'<path d="M56 {mouth_y} q9 8 18 0" stroke="{INK}" stroke-width="3.2" fill="none" '
             'stroke-linecap="round"/>')
    return blush + eyes + glints + smile


def hermit(crab_body):
    """The design crab carrying a spiral shell (catalog friend Bơ)."""
    shell = (
        '<circle cx="86" cy="42" r="33" fill="#F6C98B"/>'
        '<path d="M86 42 m0 -6 a6 6 0 1 1 -6 6 a12 12 0 1 0 12 -14 a21 21 0 1 0 14 26" '
        'stroke="#D79A57" stroke-width="5" fill="none" stroke-linecap="round"/>'
        '<ellipse cx="72" cy="24" rx="10" ry="5" transform="rotate(-30 72 24)" fill="#fff" '
        'fill-opacity=".35"/>')
    return shell + crab_body


def whale():
    """Bự the whale: slate blue and wide, with a spout and belly grooves, unlike Gret."""
    return (
        '<path d="M65 30 C65 20 65 16 65 12 M65 18 C58 8 50 8 46 14 M65 18 C72 8 80 8 84 14" '
        'stroke="#9FE3FF" stroke-width="5" fill="none" stroke-linecap="round"/>'
        '<path d="M106 78 C122 74 128 60 122 50 C118 60 112 62 106 62 C108 52 104 46 96 44 '
        'C98 56 96 66 98 74Z" fill="#4F6FC0"/>'
        '<ellipse cx="60" cy="74" rx="54" ry="42" fill="#6F8FDC"/>'
        '<path d="M12 90 C28 118 92 118 108 90 C90 100 30 100 12 90Z" fill="#DCE8FF"/>'
        '<path d="M34 102 C48 108 72 108 86 102 M44 110 C54 113 66 113 76 110" stroke="#B7CBF2" '
        'stroke-width="3" fill="none" stroke-linecap="round"/>'
        '<ellipse cx="36" cy="50" rx="14" ry="6" transform="rotate(-24 36 50)" fill="#fff" '
        'fill-opacity=".35"/>' + face(70, 83).replace('cx="38"', 'cx="30"'))


def asleep(text):
    """Closed eyes and two small z in place of the open eyes."""
    eyes = re.findall(r'<circle cx="(49|81)" cy="([\d.]+)" r="5" fill="#0A2A6B"/>', text)
    assert len(eyes) == 2, 'friend eyes not found'
    y = float(eyes[0][1])
    text = re.sub(r'<circle cx="(?:49|81|50\.8|82\.8)" cy="[\d.]+" r="(?:5|1\.7)" '
                  r'fill="#(?:0A2A6B|fff)"/>', '', text)
    closed = ''.join(
        f'<path d="M{x} {y:g} q6 6 12 0" stroke="{INK}" stroke-width="3.2" fill="none" '
        'stroke-linecap="round"/>' for x in (43, 75))
    zed = ('<path d="M100 20 h11 l-11 12 h11 M116 6 h8 l-8 9 h8" stroke="#6FC6F5" '
           'stroke-width="3.2" fill="none" stroke-linecap="round" stroke-linejoin="round"/>')
    return text.replace('</svg>', closed + zed + '</svg>')


OUTFITS = {
    'pink_bow': 'bow',
    'goggles': 'goggles',
    'coral_scarf': 'scarf',
    'sailor_hat': 'sailor',
    'headphones': 'phones',
    'sunglasses': 'shades',
    'coral_crown': 'crown',
    'wizard_hat': 'wizard',
}

# Self-drawn: a vest band round the belly (behind a scarf) and a cape behind the body.
VEST = ('<path d="M16 86 C34 100 96 100 114 86 L111 104 C94 119 36 119 19 104Z" fill="#FF8A3D"/>'
        '<path d="M19 98 C38 111 92 111 111 98" stroke="#fff" stroke-width="5" fill="none" '
        'stroke-linecap="round"/>'
        f'<rect x="59" y="99" width="12" height="15" rx="4" fill="{INK}"/>')
CAPE = ('<path d="M34 56 C10 66 1 96 4 124 C20 114 32 122 46 114 C56 122 74 122 84 114 '
        'C98 122 112 114 126 124 C129 96 120 66 96 56Z" fill="#E4574F"/>'
        '<path d="M34 56 C22 70 18 94 20 112 M96 56 C108 70 112 94 110 112" stroke="#B83A3A" '
        'stroke-width="4" fill="none" stroke-linecap="round" opacity=".6"/>')


def mascots(root):
    friends = root / 'assets/mascots/friends'
    crab = clean((friends / 'friend-crab.svg').read_text(encoding='utf-8'))
    crab_body = crab[crab.index('>') + 1:crab.rindex('</svg>')]
    write(friends / 'friend-hermit.svg', SVG.format(label='Cua ẩn sĩ', body=hermit(crab_body)))
    write(friends / 'friend-whale.svg', SVG.format(label='Cá voi', body=whale()))
    for path in sorted(friends.glob('friend-*.svg')):
        if path.stem.endswith('-sleep'):
            continue
        write(path.with_name(f'{path.stem}-sleep.svg'),
              asleep(clean(path.read_text(encoding='utf-8'))))

    outfits = root / 'assets/mascots/outfits'
    design = root / 'design/redesign-2026-11/mascots'
    for catalog_id, name in OUTFITS.items():
        source = design / f'acc-{name}.svg'
        if source.exists():
            write(outfits / f'{catalog_id}.svg', clean(source.read_text(encoding='utf-8')))
    write(outfits / 'life_vest.svg', SVG.format(label='Áo phao', body=VEST))
    write(outfits / 'hero_cape.svg', SVG.format(label='Áo choàng anh hùng', body=CAPE))


def flatten(text):
    """Gradients become their middle (or first) colour; outlines on filled shapes go."""
    colours = {}
    for name, body in re.findall(r'<(?:radial|linear)Gradient id="(\w+)"[^>]*>(.*?)'
                                 r'</(?:radial|linear)Gradient>', text, flags=re.S):
        stops = re.findall(r'<stop ([^>]*?)/>', body)
        middle = stops[len(stops) // 2] if len(stops) > 2 else stops[0]
        colour = re.search(r'stop-color="([^"]+)"', middle).group(1)
        opacity = re.search(r'stop-opacity="([^"]+)"', middle)
        alpha = float(opacity.group(1)) if opacity else 1.0
        if len(stops) == 2 and alpha < 1:  # a soft shadow: keep it faint
            alpha *= 0.5
        colours[name] = (colour, alpha)
    text = re.sub(r'<defs>.*?</defs>\s*', lambda m: '' if 'Gradient' in m.group(0) else m.group(0),
                  text, flags=re.S)

    def element(match):
        tag = match.group(0)
        fill = re.search(r' fill="url\(#(\w+)\)"', tag)
        if fill:
            colour, alpha = colours[fill.group(1)]
            extra = f' fill="{colour}"' + (f' fill-opacity="{alpha:g}"' if alpha < 1 else '')
            tag = tag.replace(fill.group(0), extra)
        stroke = re.search(r' stroke="url\(#(\w+)\)"', tag)
        if stroke:
            tag = tag.replace(stroke.group(0), f' stroke="{colours[stroke.group(1)][0]}"')
        filled = re.search(r' fill="(?!none)[^"]+"', tag)
        if filled and ' stroke=' in tag:
            tag = re.sub(r' stroke(?:-width|-linecap|-linejoin|-opacity)?="[^"]*"', '', tag)
        return tag

    return re.sub(r'<(?:path|ellipse|circle|rect|polygon|line|polyline)\b[^>]*>', element, text)


def main():
    root = pathlib.Path(sys.argv[1])
    mascots(root)
    if '--flatten' in sys.argv:
        for folder in ('assets/scene', 'assets/map'):
            for path in sorted((root / folder).glob('*.svg')):
                write(path, flatten(path.read_text(encoding='utf-8').strip()))
    print('done')


if __name__ == '__main__':
    main()
