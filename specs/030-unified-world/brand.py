"""Draws logo C (spec 030 FR-012): the ring "D" of the redesign, on the brand navy.

Writes the two SVG sources and every PNG made from them: python -I specs/030-unified-world/brand.py .
Then: dart run flutter_launcher_icons && dart run flutter_native_splash:create
Needs Pillow. Geometry is the board's 120 x 120 (see lib/widgets/ui/disgret_mark.dart).
"""
import math
import pathlib
import sys

from PIL import Image, ImageDraw

NAVY = '#1C2469'
RING = '#4CC9F0'
LETTER = '#FFFFFF'
BOARD, RADIUS, STROKE = 120, 36, 10
START, SWEEP = -60, 360 * 190 / 226
D_PATH = 'M47 44 H59 C71 44 77 51 77 60 C77 69 71 76 59 76 H47 Z'
# The mark's outer diameter on the board.
MARK = 2 * RADIUS + STROKE


def bezier(p0, p1, p2, p3, steps=48):
    for i in range(steps + 1):
        t, u = i / steps, 1 - i / steps
        yield tuple(u**3 * a + 3 * u * u * t * b + 3 * u * t * t * c + t**3 * d
                    for a, b, c, d in zip(p0, p1, p2, p3))


def png(size, share, background=None, corner=0.0):
    """A size x size picture with the mark [share] of its width, on an optional tile."""
    big = size * 4
    image = Image.new('RGBA', (big, big), (0, 0, 0, 0))
    draw = ImageDraw.Draw(image)
    if background:
        draw.rounded_rectangle([0, 0, big - 1, big - 1], radius=corner * big, fill=background)
    scale = big * share / MARK

    def at(x, y):
        return (big / 2 + (x - BOARD / 2) * scale, big / 2 + (y - BOARD / 2) * scale)

    outer = RADIUS + STROKE / 2
    box = [*at(60 - outer, 60 - outer), *at(60 + outer, 60 + outer)]
    draw.arc(box, START, START + SWEEP, fill=RING, width=round(STROKE * scale))
    for angle in (START, START + SWEEP):
        x = 60 + RADIUS * math.cos(math.radians(angle))
        y = 60 + RADIUS * math.sin(math.radians(angle))
        draw.ellipse([*at(x - STROKE / 2, y - STROKE / 2), *at(x + STROKE / 2, y + STROKE / 2)],
                     fill=RING)
    letter = [(47, 44), (59, 44)]
    letter += bezier((59, 44), (71, 44), (77, 51), (77, 60))
    letter += bezier((77, 60), (77, 69), (71, 76), (59, 76))
    letter.append((47, 76))
    draw.polygon([at(*p) for p in letter], fill=LETTER)
    return image.resize((size, size), Image.LANCZOS)


def svg(share, tile):
    view = MARK / share
    start = (BOARD - view) / 2
    back = (f'<rect x="{start:g}" y="{start:g}" width="{view:g}" height="{view:g}" '
            f'rx="{view * 0.22:g}" fill="{NAVY}"/>' if tile else '')
    return (f'<svg xmlns="http://www.w3.org/2000/svg" width="1024" height="1024" '
            f'viewBox="{start:g} {start:g} {view:g} {view:g}">{back}'
            f'<circle cx="60" cy="60" r="{RADIUS}" fill="none" stroke="{RING}" '
            f'stroke-width="{STROKE}" stroke-linecap="round" stroke-dasharray="190 36" '
            f'transform="rotate({START} 60 60)"/><path d="{D_PATH}" fill="{LETTER}"/></svg>\n')


def main(root):
    launcher = root / 'assets/launcher'
    (launcher / 'logo.svg').write_text(svg(0.68, True), encoding='utf-8', newline='\n')
    (launcher / 'logo_free.svg').write_text(svg(0.56, False), encoding='utf-8', newline='\n')
    # Legacy icon on its tile; adaptive foreground inside the 61 % safe circle.
    png(1024, 0.68, NAVY, 0.22).save(launcher / 'logo.png')
    png(1024, 0.50).save(launcher / 'logo_foreground.png')
    # Android 12+ keeps only the middle two thirds of its splash icon.
    png(1152, 0.46).save(launcher / 'splash_android12.png')
    png(512, 0.62).save(launcher / 'splash_logo.png')
    web = root / 'web'
    png(32, 0.84, NAVY, 0.22).save(web / 'favicon.png')
    for size in (192, 512):
        png(size, 0.68, NAVY, 0.22).save(web / f'icons/Icon-{size}.png')
        png(size, 0.56, NAVY).save(web / f'icons/Icon-maskable-{size}.png')


if __name__ == '__main__':
    main(pathlib.Path(sys.argv[1]))
