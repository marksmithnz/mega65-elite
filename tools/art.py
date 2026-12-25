"""Draw the MEGA65 dashboard and the struts either side of the space view, and save them in the MEGA65's format.

The result is art.bin: 40 x 7 dashboard tiles, then 16 strut tiles, then 40 tiles for the strip below the text screens.
build.py adds the C64 dashboard that the game draws on (the game's own drawing shows through wherever it differs from that).
"""
import os, re
import numpy as np
from PIL import Image

HERE = os.path.dirname(os.path.abspath(__file__)) + '/'
FONT = {
 'A':'.##.#..######..##..#','B':'###.#..####.#..####.','C':'.####...#...#....###','D':'###.#..##..##..####.','E':'#####...###.#...####',
 'F':'#####...###.#...#...','G':'.####...#.###..#.###','H':'#..##..######..##..#','I':'###..#...#...#..###.','K':'#..##.#.##..#.#.#..#',
 'L':'#...#...#...#...####','M':'#..######..##..##..#','N':'#..###.##.###..##..#','O':'.##.#..##..##..#.##.','P':'###.#..####.#...#...',
 'R':'###.#..####.#.#.#..#','S':'.####....##....####.','T':'###..#...#...#...#..','U':'#..##..##..##..#.##.','Y':'#..##..#.###...#.##.',
 '1':'.#..##...#...#..###.','2':'###....#.##.#...####','3':'###....#.##....####.','4':'#.#.#.#.####..#...#.',' ':'.'*20}


def palette():
    d = open(HERE + '../mega65/elite-m65-data.asm').read()
    p = [[(int(x, 16) & 15) << 4 | int(x, 16) >> 4 for x in re.findall(r'\$(\w\w)', d.split('.%s\n' % n)[1].split('\n.')[0])]
         for n in ('palr', 'palg', 'palb')]
    return np.array(list(zip(*p)), float)


PAL = palette()
rgb = lambda *c: np.array(c, float)
STEEL = rgb(88, 104, 132)
W, H, S = 320, 56, 8                                     # Draw at eight times the size and shrink it
ys, xs = np.mgrid[0:H * S, 0:W * S] / S + 0.5 / S
img = np.zeros((H * S, W * S, 3))


def blend(mask, col):
    m = mask[..., None].astype(float) if mask.dtype == bool else mask[..., None]
    img[:] = img * (1 - m) + col * m


def rrect(x0, y0, x1, y1, r):
    dx = np.maximum(np.maximum(x0 + r - xs, xs - (x1 - r)), 0); dy = np.maximum(np.maximum(y0 + r - ys, ys - (y1 - r)), 0)
    return (dx * dx + dy * dy <= r * r) & (xs >= x0) & (xs < x1) & (ys >= y0) & (ys < y1)


def ell(cx, cy, a, b):
    return ((xs - cx) / a) ** 2 + ((ys - cy) / b) ** 2


def line(x0, y0, x1, y1, w):
    L = np.hypot(x1 - x0, y1 - y0); t = np.clip(((xs - x0) * (x1 - x0) + (ys - y0) * (y1 - y0)) / L / L, 0, 1)
    return np.hypot(xs - x0 - t * (x1 - x0), ys - y0 - t * (y1 - y0)) < w / 2


def recess(x0, y0, x1, y1, r, col):                      # A panel set into the metal
    blend(rrect(x0 - 1, y0 - 1, x1 + 1, y1 + 1, r + 1), STEEL * .32)
    blend(rrect(x0 - 1, y0, x1 + 1, y1 + 1, r + 1) & (ys > (y0 + y1) / 2), STEEL * 1.35)
    blend(rrect(x0, y0, x1, y1, r), col)


def text(out, x, y, s, col):
    for ch in s:
        for i, c in enumerate(FONT[ch]):
            if c == '#':
                out[y + i // 4, x + i % 4] = col * (1.0 - .07 * (i // 4))
        x += 5


def dashboard():
    shade = 1.0 - ys / H * .55
    blend(np.ones_like(xs), rgb(0, 0, 0)); img[:] = STEEL * .62 * shade[..., None]
    blend(ys < 1, STEEL * 1.6); blend((ys >= 1) & (ys < 2), STEEL * 1.0); blend(ys > H - 1, STEEL * .2)
    dark = rgb(6, 10, 22)
    recess(17, 1.5, 81, 54.5, 3, dark)                   # Left and right gauges
    recess(239, 1.5, 317, 54.5, 3, dark); 
    recess(84, 1.5, 236, 54.5, 4, rgb(3, 8, 18))         # Scanner
    cx, cy, a, b = 157, 29.5, 68.5, 18
    e = ell(cx, cy, a, b)
    g = np.clip(1.15 - e, 0, 1)[..., None]
    img[:] = np.where((e < 1)[..., None], rgb(0, 26, 40) + g * rgb(0, 26, 34), img)
    grid = rgb(18, 122, 140)
    for k in (.33, .66):
        w = np.abs(np.sqrt(e) - k) * 30
        blend(w < .35, grid * .62)
    inside = e < 1
    for x0, x1 in ((-26, -52), (26, 52), (0, 0)):
        blend(line(cx + x0, cy - 17, cx + x1, cy + 17, .8) & inside, grid * .8)
    for y in (19.5, 28.5, 38.5):
        blend((np.abs(ys - y) < .5) & inside, grid * (1.0 if y == 28.5 else .7))
    blend(line(cx, cy - 1, cx - 22, cy - 17.2, .9) & inside, rgb(70, 190, 120)); blend(line(cx, cy - 1, cx + 22, cy - 17.2, .9) & inside, rgb(70, 190, 120))
    d = np.abs(np.sqrt(e) - 1) * np.sqrt(e) / np.maximum(np.hypot((xs - cx) / a / a, (ys - cy) / b / b), 1e-4)
    blend(np.clip(1.25 - d, 0, 1), rgb(60, 205, 225))
    blend(rrect(cx - 3, cy - .4, cx + 3, cy + .6, 0), rgb(235, 240, 255))
    e = np.hypot(xs - 226, ys - 11.5)                    # Compass
    blend(e < 11.3, STEEL * .95); blend(e < 10.2, STEEL * .3)
    img[:] = np.where((e < 9.4)[..., None], rgb(4, 14, 44) + np.clip(1 - e / 10, 0, 1)[..., None] * rgb(6, 26, 60), img)
    blend(((np.abs(xs - 226) < .5) | (np.abs(ys - 11.5) < .5)) & (e < 9) & (e > 3), rgb(48, 83, 209))
    for x in (92, 228):                                # Lamps for the ECM and the station
        blend(rrect(x - 5.5, 38.5, x + 5.5, 51.5, 2.5), STEEL * .7); blend(rrect(x - 4.5, 39.5, x + 4.5, 50.5, 2), rgb(8, 14, 26))
    blend(rrect(127, 48, 187, 54.4, 2), rgb(96, 74, 10)); blend(rrect(128, 48.8, 186, 53.8, 2), rgb(20, 14, 4))
    for side in (48, 240):                               # Slots for the gauges
        for k in range(7):
            if side == 48 and k == 6: continue
            blend(rrect(side - .5, k * 8 + 1.5, side + 32.5, k * 8 + 6, 1), rgb(0, 0, 0))
            blend((ys >= k * 8 + 6) & (ys < k * 8 + 7) & (xs >= side) & (xs < side + 32), rgb(26, 44, 66))
            for t in range(0, 33, 8):
                blend((ys >= k * 8 + 5) & (ys < k * 8 + 7) & (np.abs(xs - side - min(max(t, .5), 31.5)) < .5), rgb(90, 120, 160))
    for k in range(4):
        x = 48 + 8 * k
        blend(rrect(x - .3, 48.5, x + 6.8, 54.2, 1.2), STEEL * .45)
    for x, y in ((5, 6), (5, 50)):                       # Bolts
        blend(np.hypot(xs - x - 3, ys - y) < 2.4, STEEL * .35); blend(np.hypot(xs - x - 3, ys - y) < 1.6, STEEL * 1.3)
    blend((np.abs(xs - 8) < 1.5) & (ys > 14) & (ys < 42), STEEL * .22)
    for k in range(6):
        blend((np.abs(xs - 8) < 5) & (np.abs(ys - 16 - k * 5) < 1), STEEL * .25)
        blend((np.abs(xs - 8) < 5) & (np.abs(ys - 17.5 - k * 5) < .5), STEEL * .95)
    out = img.reshape(H, S, W, S, 3).mean((1, 3))
    white, cyan = rgb(209, 219, 235), rgb(110, 225, 235)
    for k, s in enumerate(('FORE', 'AFT', 'FUEL', 'CABIN', 'LASER', 'ALT', 'MISSL')):
        text(out, 46 - 5 * len(s), k * 8 + (1 if k < 6 else 1) + 1 - (k == 6), s, white if k < 2 else cyan)
    for k, s in enumerate(('SPEED', 'ROLL', 'PITCH', 'BANK 1', 'BANK 2', 'BANK 3', 'BANK 4')):
        text(out, 277, k * 8 + 2 - (k == 6), s, cyan if k < 3 else white)
    text(out, 145, 49, 'ELITE', rgb(255, 214, 90))
    return out


def struts():
    out = np.zeros((16, 64, 3))                          # Four tiles for each side, with and without a joint
    for side in range(2):
        for x in range(32):
            d = x if side else 31 - x                    # Distance from the view
            for y in range(16):
                if d == 0: c = rgb(209, 179, 19)         # The frame around the view
                elif d < 2: c = rgb(0, 0, 0)
                elif d < 4: c = STEEL * (1.45 if d == 2 else 1.0)
                elif d < 13: c = STEEL * (.42 + .4 * np.sin((d - 4) / 9 * np.pi))
                elif d < 15: c = STEEL * (.12 if d == 13 else .85)
                else: c = STEEL * (.55 - .4 * (d - 15) / 17)
                if y == 3 and d > 3: c = c * .3
                if y == 4 and d > 3: c = np.minimum(c * 1.6, 255)
                if d in (22, 23, 24) and y in (0, 1, 7, 6, 5) and y < 8 and y in (6, 7): c = STEEL * (1.2 if y == 6 else .5)
                out[y, side * 32 + x] = c
    return out


def console():
    """The strip along the bottom of the text screens"""
    out = np.zeros((8, 320, 3)); edge = struts()[8]
    out[:, :32] = edge[:32]; out[:, 288:] = edge[32:]
    for y, c in enumerate((rgb(209, 179, 19), rgb(0, 0, 0), STEEL * 1.5, STEEL * .95, STEEL * .75, STEEL * .6, STEEL * .45, STEEL * .25)):
        out[y, 31:289] = c
    out[1, 29:291] = 0
    for x in (44, 45, 274, 275): out[4:6, x] = STEEL * (1.4 if x % 2 == 0 else .3)
    out[2:8, 143:177] = rgb(20, 14, 4)
    text(out, 148, 2, 'ELITE', rgb(255, 214, 90))
    return out


def quantise(a):
    d = ((a[:, :, None, :] - PAL[None, None, :, :]) ** 2 * [3, 4, 2]).sum(-1)
    for hue in (1, 4, 10, 11, 12, 13, 15): d[..., hue * 16:hue * 16 + 16] = 1e9
    return d.argmin(-1).astype(np.uint8)


def tiles(q):
    return b''.join(q[y:y + 8, x:x + 8].tobytes() for y in range(0, q.shape[0], 8) for x in range(0, q.shape[1], 8))


if __name__ == '__main__':
    d, s, c = quantise(dashboard()), quantise(struts()), quantise(console())
    open(HERE + 'art.bin', 'wb').write(tiles(d) + tiles(s) + tiles(c))
    Image.fromarray(PAL[d].astype(np.uint8)).save(HERE + 'dashboard.png')
