"""Flat copies of the Diji drawings (spec 032, research R6).

Run: python -I specs/032-diji-nudges/art.py .

Solid indigo instead of the body gradient, two translucent circles instead of the lamp's halo
gradient, Gret's white highlight arc, no metadata.
"""
import pathlib
import re
import sys

BODY = '#5C6FE0'
LAMP = '#FFD166'
HIGHLIGHT = ('<path d="M30 66 C40 46 90 46 100 66" stroke="#fff" stroke-opacity=".28" '
             'stroke-width="5" fill="none" stroke-linecap="round"/>')

root = pathlib.Path(sys.argv[1])
source = root / 'design/redesign-2026-11/mascots'
target = root / 'assets/mascots/diji'
target.mkdir(parents=True, exist_ok=True)

for state in ['calm', 'alert', 'cheer', 'sleep']:
    svg = (source / f'diji-{state}.svg').read_text(encoding='utf-8')
    svg = re.sub(r'<metadata>.*?</metadata>', '', svg, flags=re.S)
    opacity = re.search(r'<radialGradient[^>]*><stop offset="0"[^>]*stop-opacity="([\d.]+)"', svg)
    glow = float(opacity.group(1)) if opacity else 0.4
    svg = re.sub(r'<defs>.*?</defs>', '', svg, flags=re.S)

    def halo(match):
        cx, cy, r = match.group(1), match.group(2), float(match.group(3))
        # The outer circle (0.8 r) stays inside the drawing, or its top is cut flat.
        r = min(r, (float(cy) - 1) / 0.8)
        return ''.join(
            f'<circle cx="{cx}" cy="{cy}" r="{r * share:g}" fill="{LAMP}" '
            f'fill-opacity="{glow * alpha:.2f}"/>'
            for share, alpha in [(0.8, 0.3), (0.55, 0.45)])

    svg = re.sub(r'<circle cx="(\d+)" cy="(\d+)" r="([\d.]+)" fill="url\(#dh\d+\)"/>', halo, svg)
    svg, bodies = re.subn(r'(<ellipse [^>]*fill=")url\(#db\d+\)("/>)', rf'\g<1>{BODY}\g<2>{HIGHLIGHT}',
                          svg)
    assert bodies == 1 and 'url(' not in svg, state
    svg = re.sub(r' style="flex:none"| xmlns:c2pa="[^"]*"', '', svg)
    (target / f'diji-{state}.svg').write_text(svg + '\n', encoding='utf-8', newline='\n')
    print(state, len(svg))
