"""Draw the horizontal cross sections of the six inn dolls (Python + Pillow).

64px cells face south. Body 0..63, sleeves 64..87 / 88..111, boot 112..127,
then alternate facial sections for heights 32..47. There are no rendered poses.
"""
from math import cos, sin, sqrt
from pathlib import Path

from PIL import Image, ImageDraw

OUT = Path(__file__).resolve().parents[1] / 'assets' / 'diorama'
# Coat, collar, hair, complexion, eyes
CAST = {
    'traveler': ('18868b', 'ffcc78', '97472b', 'ffbe89', '784122'),
    'mira': ('a12645', 'ffe1ab', 'aa4329', 'ffc593', '6b3421'),
    'oren': ('285783', '56dbed', 'dae0eb', 'efa76d', '306779'),
    'eve': ('4e3da0', '75dffc', 'b992ff', 'ffcaab', '6841c9'),
    'finn': ('387648', 'ee9538', '883525', 'ffc28d', '26835c'),
    'lyra': ('bb4444', '34b9af', '3b2534', 'cf805a', '643327'),
}
GOLD, INK, BOOT, IVORY = 'ffc054', '271625', '864023', 'ffebc9'


def tint(color, value):
    return tuple(min(255, round(c * value)) for c in bytes.fromhex(color))


class Slice:
    def __init__(self):
        self.image = Image.new('RGBA', (64, 64))
        self.pen = ImageDraw.Draw(self.image)

    def oval(self, x, y, rx, ry, color, light=1):
        if rx < 0 or ry < 0:
            return
        for dx in range(-round(rx), round(rx)+1):
            normal = dx / max(1, round(rx))
            depth = round(ry * sqrt(max(0, 1-normal**2)))
            shade = .68 + .36 * sqrt(max(0, 1-normal**2)) - .16 * normal
            self.patch(x+dx, y-depth, 1, 2*depth+1, color, round(shade*6)/6 * light)

    def patch(self, x, y, w, h, color, light=1):
        x, y = round(x) + 32, round(y) + 32
        self.pen.rectangle((x, y, x+w-1, y+h-1), tint(color, light))


def bulge(z, center, radius):
    return sqrt(max(0, 1 - ((z - center) / radius) ** 2))


def features(s, z, skin, iris, mood):
    for side in (-1, 1):
        x = side * 5
        if 36 <= z <= 40:
            if mood == 'laugh':
                if z == 39:
                    s.patch(x-1, 10, 3, 3, INK)
                if z == 38:
                    s.patch(x-2, 10, 5, 3, INK)
            else:
                s.patch(x-2, 9, 5, 4, 'fff0dd')
                s.patch(x-1, 10, 3, 4, INK if z >= 38 else iris)
                if z == 39:
                    s.patch(x-1, 13, 1, 1, 'ffffff')
                if z == 40:
                    s.patch(x-2, 11, 5, 3, INK)
        if z == 42:
            s.patch(x-2, 10, 5, 3, '6e3631')
        if mood in ('concern', 'determined') and z == (43 if mood == 'concern' else 41):
            s.patch(x-side*2, 11, 2, 2, '512330')
        if z in (35, 36):
            s.patch(side*8-1, 8, 3, 3, 'ef866e')
    if z == 36:
        s.patch(-1, 12, 2, 2, skin)
    if z == 33 or (mood == 'laugh' and z == 32):
        s.patch(-1, 11, 3, 2, '962d3a')
    if mood in ('smile', 'laugh') and z == 34:
        for x in (-2, 2):
            s.patch(x, 11, 1, 2, '962d3a')


def body(who, z, mood='smile'):
    s = Slice()
    coat, collar, hair, skin, iris = CAST[who]
    gown = who in ('mira', 'eve', 'oren')
    hem = 7 if gown else 13
    if hem <= z <= 29:
        r = 7 + max(0, 21-z) * (.37 if gown else .21) + max(0, z-24) * .4
        s.oval(0, 0, r, r*.77, GOLD if z in (hem+1, hem+3) else coat, .9 if z < 21 else 1.05)
        if who == 'mira' and 11 <= z <= 26:
            s.oval(0, r*.62, 5, 2, IVORY)
        if who in ('oren', 'eve'):
            s.patch(-1, 4, 3, round(r*.77)-2, GOLD if z % 4 else collar)
        if z in (19, 20, 21):
            s.oval(0, 0, r+1, r*.77+1, BOOT)
            s.patch(-2, 7, 5, 2, GOLD)
        if who == 'lyra':
            s.patch(round((z-25)*1.1), 6, 3, 2, BOOT)
    if 26 <= z <= 31:
        s.oval(0, 0, 10 if z < 29 else 8, 8, collar, .8 if z == 26 else 1.1)
        s.oval(-2, 7, 2, 2, GOLD)
    if who == 'traveler' and 15 <= z <= 27:
        s.oval(0, -7, 8, 4, 'a05c30' if z not in (17, 24) else GOLD)
        if z >= 23:
            s.oval(0, -9, 9, 3, collar)
    if who == 'lyra' and 12 <= z <= 21:
        s.oval(-9, 4, 5, 4, BOOT if z != 17 else GOLD)
        s.patch(-10, 8, 3, 1, GOLD)
    if who == 'finn' and 16 <= z <= 32:
        s.oval(-4, 9, 7*bulge(z, 22, 7), 3, 'e29437')
        if 20 <= z <= 24:
            s.oval(-3, 12, 2, 1, INK)
        if z > 21:
            s.oval((z-21)*1.38, 10, 3 if z >= 30 else 2, 2, BOOT)
            s.patch(round((z-21)*1.38), 12, 1, 1, GOLD)
    if who in ('mira', 'lyra', 'eve') and (18 if who == 'eve' else 25) <= z <= 49:
        r = bulge(z, 36, 18)
        s.oval(0, -6, 13*r, 7*r, hair)
    if 30 <= z <= 52:
        shape = bulge(z, 41, 12)
        s.oval(0, 1, 13*shape, 12*shape, skin, 1.08)
        if 36 <= z <= 40:
            for x in (-12, 12):
                s.oval(x, 1, 2, 2, skin)
        features(s, z, skin, iris, mood)
    if 34 <= z <= 55:
        r = bulge(z, 43, 12.5)
        s.oval(0, -4, 14*r, 11*r, hair)
        for side in (-1, 1):
            s.oval(12*side*r, 3, 2.5, 4, hair, .76)
    if 43 <= z <= 55:
        r = bulge(z, 43, 12.5)
        s.oval(0, 1, 14*r, 13*r, hair, .84 + (z-43)*.035)
    if who != 'oren':
        for x, bottom in [(-10, 39), (-7, 43), (-2, 42), (3, 44), (9, 41)]:
            if bottom <= z <= 51:
                r = min(4, 1 + (z-bottom)*.65)
                s.oval(x+(z-45)*.27, 10-abs(x)*.38, r, r, hair, 1.18 if z in (47, 48) else 1.0)
    if who == 'oren' and 23 <= z <= 35:
        r = bulge(z, 33, 11)
        s.oval(0, 9, 9*r, 5*r, hair)
        if z >= 33:
            for x in (-4, 4):
                s.oval(x, 12, 4, 2, 'ffffff')
    if who == 'finn' and 45 <= z <= 57:
        r = 17 if z < 48 else 12-(z-48)*.77
        s.oval(0, -2, r, r*.92, GOLD if z in (46, 49) else coat)
        if z >= 48:
            s.oval(-10-(z-48)*.84, 1, 3, 2, IVORY)
    if who == 'mira' and 48 <= z <= 60:
        r = bulge(z, 54, 6.5)*7
        s.oval(-5, -6, r, r, GOLD if z == 53 else hair)
    if who == 'lyra' and 44 <= z <= 55:
        s.oval(0, -3, 15*bulge(z, 43, 13), 15*bulge(z, 43, 13), collar if z == 45 else '22615e')
    if who == 'eve' and 41 <= z <= 53:
        s.oval(11, 6, 3, 3, GOLD if z in (42, 49) else collar)
    return s.image


def arm(who, z, side):
    s = Slice()
    coat, collar, _, skin, _ = CAST[who]
    if 4 <= z <= 20:
        r = 3 if z < 14 else 4*bulge(z, 16, 5)
        s.oval(0, max(0, 16-z)*.37, r, r, skin if z <= 8 else GOLD if z <= 10 else coat)
    if side > 0 and who == 'oren' and z < 16:
        s.oval(3, 7, 4, 4, collar if 3 <= z <= 9 else BOOT)
        if z in (2, 10):
            s.oval(3, 7, 5, 5, GOLD)
    if side > 0 and who == 'mira' and 6 <= z <= 13:
        s.oval(2, 6, 4, 4, IVORY if z == 13 else GOLD if z in (7, 12) else BOOT)
    if side < 0 and who == 'eve' and 7 <= z <= 23:
        r = 4*(1-abs(z-16)/9)
        s.oval(-3, 5, r, r, '89ffff' if z > 15 else '398bfd', 1.3)
    return s.image


def boot(z):
    s = Slice()
    s.oval(0, 2 if z < 5 else 0, 3.5 if z <= 8 else 3, 5 if z < 5 else 3,
           INK if z == 0 or z > 8 else GOLD if z == 8 else BOOT)
    return s.image


def bake(who):
    cells = [body(who, z) for z in range(64)]
    cells += [arm(who, z, side) for side in (-1, 1) for z in range(24)]
    cells += [boot(z) for z in range(16)]
    for mood in ('laugh', 'determined', 'concern', 'neutral'):
        cells += [body(who, z, mood) for z in range(32, 48)]
    atlas = Image.new('RGBA', (512, 64*len(cells)//8))
    for index, image in enumerate(cells):
        atlas.paste(image, (64*(index % 8), 64*(index//8)))
    atlas.save(OUT / f'{who}.png')


def furnishings():
    # Each pair is a repeating body section and a finished cap. The exposed
    # front edge catches the light; the perpendicular end remains in shade.
    atlas = Image.new('RGBA', (128, 128))
    for y in range(64):
        for x in range(64):
            edge = min(63-x, 63-y)
            side = 209 if y >= x else 136
            if edge < 4 and (x if y >= x else y) % 16 in (0, 15):
                side -= 20
            grain = round(7*sin(y*.94 + .28*sin(.17*x)) + 4*cos(x*.25))
            top = 255 if edge < 2 else 232 + grain
            atlas.putpixel((x, y), (side, side, side, 255))
            atlas.putpixel((x+64, y), (top, top, top, 255))
            dx, dy = (x-31.5)/32, (y-31.5)/32
            radius = dx*dx + dy*dy
            if radius <= 1:
                ring = round(160 - dx*63 + 40*dy)
                lid = 255 if radius > .87 else round(210 - dx*31 + dy*12)
                atlas.putpixel((x, y+64), (ring, ring, ring, 255))
                atlas.putpixel((x+64, y+64), (lid, lid, lid, 255))
    atlas.save(OUT / 'sections.png')


if __name__ == '__main__':
    OUT.mkdir(exist_ok=True)
    for name in CAST:
        bake(name)
    furnishings()
