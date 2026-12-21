"""Draw the Howard campus rooms (The Yard, Burr Gymnasium, Greene Stadium) as pixel art.

Everything is drawn on a half-size canvas (600x360) and scaled 2x with nearest
neighbour, so every room shares one pixel grid. Buildings follow the real campus:
Founders Library and its white clock tower, Douglass Hall, Andrew Rankin Chapel,
the Carnegie Building, Locke Hall and the Blackburn Center, with the Yard's big
shade trees, globe lamp posts with blue and red banners, and brick walks.

Run from the repo root:  python3 tools/gen_howard_rooms.py
It rewrites assets/rooms/{yard,arena,field}_*.png and the obstacle lists in
Scenes/Rooms/Stages/{Yard,Arena,Field}/*.tscn.
"""
import random, re
from PIL import Image, ImageDraw

S = 2                      # pixel size
W, H = 600, 360            # canvas in art pixels (1200x720 on screen)
OUT = 'assets/rooms/'

# Howard blue / red / white and a warm campus palette
BLUE, BLUE_D, RED, RED_D = (0, 58, 99), (0, 36, 66), (228, 25, 55), (160, 18, 40)
WHITE, WHITE_S, WHITE_D = (242, 238, 226), (208, 202, 188), (170, 164, 150)
BRICK, BRICK_D, BRICK_L = (166, 70, 50), (132, 52, 40), (184, 88, 64)
GLASS, GLASS_L = (48, 64, 92), (110, 140, 176)
SLATE, SLATE_D = (84, 88, 100), (60, 62, 72)
SKY_T, SKY_B = (128, 186, 228), (196, 226, 244)
GRASS = [(92, 150, 58), (100, 160, 62), (86, 142, 54), (108, 166, 66)]
BLADE_L, BLADE_D = (128, 184, 80), (70, 120, 44)
LEAF = [(46, 100, 46), (60, 122, 52), (78, 142, 60), (104, 166, 74)]
BARK, BARK_D = (104, 70, 44), (72, 46, 30)
PAVER, PAVER_D, PAVER_L, EDGE = (176, 84, 62), (146, 64, 48), (196, 104, 78), (214, 204, 170)
SKIN = [(92, 58, 40), (120, 78, 52), (150, 100, 66), (178, 126, 88), (70, 44, 30)]

rng = random.Random(1867)  # Howard's founding year

def canvas():
    im = Image.new('RGB', (W, H))
    return im, ImageDraw.Draw(im)

def rect(d, x0, y0, x1, y1, c):
    d.rectangle((x0, y0, x1 - 1, y1 - 1), fill=c)


# 5x7 bitmap letters (the TTF's tiny B reads as G, so signs use these)
GLYPHS = {
 'A': ['01110','10001','10001','11111','10001','10001','10001'], 'B': ['11110','10001','10001','11110','10001','10001','11110'],
 'C': ['01111','10000','10000','10000','10000','10000','01111'], 'D': ['11110','10001','10001','10001','10001','10001','11110'],
 'E': ['11111','10000','10000','11110','10000','10000','11111'], 'F': ['11111','10000','10000','11110','10000','10000','10000'],
 'G': ['01111','10000','10000','10011','10001','10001','01111'], 'H': ['10001','10001','10001','11111','10001','10001','10001'],
 'I': ['11111','00100','00100','00100','00100','00100','11111'], 'K': ['10001','10010','10100','11000','10100','10010','10001'],
 'L': ['10000','10000','10000','10000','10000','10000','11111'], 'M': ['10001','11011','10101','10101','10001','10001','10001'],
 'N': ['10001','11001','10101','10011','10001','10001','10001'], 'O': ['01110','10001','10001','10001','10001','10001','01110'],
 'P': ['11110','10001','10001','11110','10000','10000','10000'], 'R': ['11110','10001','10001','11110','10100','10010','10001'],
 'S': ['01111','10000','10000','01110','00001','00001','11110'], 'T': ['11111','00100','00100','00100','00100','00100','00100'],
 'U': ['10001','10001','10001','10001','10001','10001','01110'], 'W': ['10001','10001','10001','10101','10101','11011','10001'],
 'Y': ['10001','10001','01010','00100','00100','00100','00100'], ' ': ['000','000','000','000','000','000','000'],
 '0': ['01110','10001','10011','10101','11001','10001','01110'], '1': ['00100','01100','00100','00100','00100','00100','01110'],
 '2': ['01110','10001','00001','00010','00100','01000','11111'], '3': ['11110','00001','00001','01110','00001','00001','11110'],
 '4': ['00010','00110','01010','10010','11111','00010','00010'], '5': ['11111','10000','11110','00001','00001','10001','01110'],
}

def text(d, xy, s, c, scale=1, anchor='mm'):
    w = sum(len(GLYPHS[ch][0]) + 1 for ch in s) - 1
    x = xy[0] - (w * scale) // 2
    y = xy[1] - (7 * scale) // 2
    for ch in s:
        g = GLYPHS[ch]
        for j, row in enumerate(g):
            for i, bit in enumerate(row):
                if bit == '1':
                    rect(d, x + i * scale, y + j * scale, x + (i + 1) * scale, y + (j + 1) * scale, c)
        x += (len(g[0]) + 1) * scale

def save(im, name):
    im.resize((W * S, H * S), Image.NEAREST).save(OUT + name + '.png')

# ---------------------------------------------------------------- the Yard --
WALL = 88  # back wall height in art pixels (176 on screen)

def sky(d):
    for y in range(WALL):
        t = y / WALL
        rect(d, 0, y, W, y + 1, tuple(int(SKY_T[i] + (SKY_B[i] - SKY_T[i]) * t) for i in range(3)))
    for cx, cy in [(70, 14), (250, 8), (470, 18), (560, 6)]:  # a few pixel clouds
        for dx, dy, r in [(0, 0, 5), (6, 1, 4), (-6, 2, 3), (11, 3, 3)]:
            d.ellipse((cx + dx - r, cy + dy - r // 2, cx + dx + r, cy + dy + r // 2 + 1), fill=(240, 246, 250))

def brick_wall(d, x0, y0, x1, y1, base=BRICK, dark=BRICK_D):
    rect(d, x0, y0, x1, y1, base)
    for y in range(y0 + 1, y1, 2):
        rect(d, x0, y, x1, y + 1, dark)
        off = 3 if (y // 2) % 2 else 0
        for x in range(x0 + off, x1, 6):
            d.point((x, y - 1), fill=dark)

def window(d, x, y, w=7, h=11, arch=False):
    rect(d, x - 1, y - 1, x + w + 1, y + h + 1, WHITE)
    rect(d, x, y, x + w, y + h, GLASS)
    rect(d, x + 1, y + 1, x + 3, y + 3, GLASS_L)
    rect(d, x + w // 2, y, x + w // 2 + 1, y + h, WHITE)      # muntins
    rect(d, x, y + h // 2, x + w, y + h // 2 + 1, WHITE)
    if arch:
        d.pieslice((x - 1, y - 5, x + w, y + 4), 180, 360, fill=WHITE)
        d.pieslice((x, y - 4, x + w - 1, y + 3), 180, 360, fill=GLASS)
    rect(d, x - 2, y + h + 1, x + w + 2, y + h + 2, WHITE_S)  # sill

def cornice(d, x0, x1, y):
    rect(d, x0 - 2, y, x1 + 2, y + 2, WHITE)
    rect(d, x0 - 2, y + 2, x1 + 2, y + 3, WHITE_D)

def hip_roof(d, x0, x1, y, h=6):
    d.polygon([(x0, y), (x1 - 1, y), (x1 - 1 - h, y - h), (x0 + h, y - h)], fill=SLATE)
    rect(d, x0 + h, y - h, x1 - h, y - h + 1, SLATE_D)

def quoins(d, x0, x1, y0, y1):
    for y in range(y0, y1, 4):
        rect(d, x0, y, x0 + 3, y + 2, WHITE_S)
        rect(d, x1 - 3, y, x1, y + 2, WHITE_S)

def portico(d, cx, top, w=56, cols=4, ground=WALL):
    """White Georgian portico: pediment, entablature, columns, steps and a door."""
    x0, x1 = cx - w // 2, cx + w // 2
    d.polygon([(x0 - 2, top + 10), (cx, top), (x1 + 2, top + 10)], fill=WHITE)
    d.polygon([(x0 + 4, top + 9), (cx, top + 3), (x1 - 4, top + 9)], fill=WHITE_S)
    rect(d, x0 - 2, top + 10, x1 + 2, top + 15, WHITE)
    rect(d, x0 - 2, top + 15, x1 + 2, top + 16, WHITE_D)
    rect(d, x0, top + 16, x1, ground - 4, (120, 46, 36))          # shaded porch wall
    rect(d, cx - 8, ground - 22, cx + 8, ground - 4, (54, 34, 28))  # doorway (the N door)
    rect(d, cx - 6, ground - 20, cx - 1, ground - 4, (80, 50, 38))
    rect(d, cx + 1, ground - 20, cx + 6, ground - 4, (80, 50, 38))
    d.pieslice((cx - 8, ground - 30, cx + 8, ground - 14), 180, 360, fill=GLASS)
    step = (w - 4) / (cols - 1)
    for i in range(cols):
        x = int(x0 + 2 + i * step) - 2
        rect(d, x, top + 16, x + 4, ground - 4, WHITE)
        rect(d, x + 3, top + 16, x + 4, ground - 4, WHITE_S)
        rect(d, x - 1, top + 16, x + 5, top + 18, WHITE)
    for i in range(3):
        rect(d, x0 - 4 - i * 2, ground - 4 + i, x1 + 4 + i * 2, ground - 3 + i, WHITE_S if i % 2 else WHITE)

def clock_tower(d, cx, base):
    """Founders Library's white clock tower, cupola and spire (44 px tall)."""
    brick_wall(d, cx - 12, base - 14, cx + 12, base)
    quoins(d, cx - 12, cx + 12, base - 14, base)
    cornice(d, cx - 11, cx + 11, base - 16)
    rect(d, cx - 10, base - 27, cx + 10, base - 16, WHITE)          # clock stage
    rect(d, cx + 7, base - 27, cx + 10, base - 16, WHITE_S)
    d.ellipse((cx - 6, base - 27, cx + 6, base - 16), fill=WHITE_D)
    d.ellipse((cx - 5, base - 26, cx + 5, base - 17), fill=(252, 250, 240))
    d.line((cx, base - 22, cx, base - 25), fill=(30, 30, 30))
    d.line((cx, base - 22, cx + 3, base - 21), fill=(30, 30, 30))
    rect(d, cx - 9, base - 29, cx + 9, base - 27, WHITE_D)
    rect(d, cx - 7, base - 36, cx + 7, base - 29, WHITE)             # belfry
    for ox in (-5, 2):
        rect(d, cx + ox, base - 34, cx + ox + 3, base - 29, (70, 74, 86))
    rect(d, cx - 8, base - 37, cx + 8, base - 36, WHITE_D)
    d.pieslice((cx - 6, base - 43, cx + 6, base - 32), 180, 360, fill=WHITE)  # cupola
    d.pieslice((cx - 2, base - 43, cx + 6, base - 34), 270, 360, fill=WHITE_S)
    rect(d, cx, base - 47, cx + 1, base - 40, WHITE)                        # spire
    d.point((cx, base - 48), fill=(240, 200, 90))

def georgian_hall(d, x0, x1, top, rows=2, door=False, portico_cols=0):
    hip_roof(d, x0, x1, top)
    brick_wall(d, x0, top, x1, WALL)
    quoins(d, x0, x1, top + 3, WALL)
    cornice(d, x0, x1, top)
    cx = (x0 + x1) // 2
    gap = 34 if portico_cols else (12 if door else 0)
    ys = [top + 8 + i * ((WALL - top - 12) // rows) for i in range(rows)]
    for y in ys:
        for x in range(x0 + 7, x1 - 12, 14):
            if abs(x + 3 - cx) < gap:
                continue
            window(d, x, y, 7, 10 if y != ys[-1] else 12, arch=(y == ys[-1] and rows > 1))
    if portico_cols:
        portico(d, cx, top - 8, 54, portico_cols)
    elif door:
        rect(d, cx - 8, WALL - 22, cx + 8, WALL - 2, WHITE)
        rect(d, cx - 6, WALL - 20, cx + 6, WALL - 2, (54, 34, 28))
        d.pieslice((cx - 8, WALL - 28, cx + 8, WALL - 14), 180, 360, fill=WHITE)
        d.pieslice((cx - 6, WALL - 26, cx + 6, WALL - 16), 180, 360, fill=GLASS)

def founders_library(d, cx):
    """Founders Library, Howard's landmark (1939): wings, centre block, portico, clock tower."""
    for side in (-1, 1):
        a, b = sorted((cx + side * 96, cx + side * 176))
        georgian_hall(d, a, b, 54, rows=2)
    clock_tower(d, cx, 50)
    georgian_hall(d, cx - 96, cx + 96, 46, rows=2)
    portico(d, cx, 40, 56, 4)

def rankin_chapel(d, cx):
    """Andrew Rankin Memorial Chapel (1894): steep slate gable, rose window, bell tower."""
    x0, x1 = cx - 34, cx + 34
    brick_wall(d, x0, 44, x1, WALL)
    d.polygon([(x0 - 3, 46), (cx, 16), (x1 + 3, 46)], fill=SLATE)
    d.polygon([(x0 + 3, 46), (cx, 22), (x1 - 3, 46)], fill=BRICK)
    for y in range(26, 46, 2):
        half = int((y - 22) * 31 / 24)
        rect(d, cx - half, y, cx + half, y + 1, BRICK_D)
    d.ellipse((cx - 7, 28, cx + 7, 42), fill=WHITE)
    d.ellipse((cx - 6, 29, cx + 6, 41), fill=(170, 60, 70))
    for a in range(0, 360, 45):
        import math
        d.line((cx, 35, cx + int(5 * math.cos(math.radians(a))), 35 + int(5 * math.sin(math.radians(a)))), fill=(240, 200, 90))
    for x in (x0 + 8, x1 - 15):
        window(d, x, 56, 7, 16, arch=True)
    rect(d, cx - 9, WALL - 24, cx + 9, WALL, WHITE_S)
    rect(d, cx - 7, WALL - 22, cx + 7, WALL, (70, 40, 32))
    d.pieslice((cx - 9, WALL - 32, cx + 9, WALL - 14), 180, 360, fill=WHITE_S)
    d.pieslice((cx - 7, WALL - 30, cx + 7, WALL - 16), 180, 360, fill=(70, 40, 32))
    tx = x1 + 2  # bell tower
    brick_wall(d, tx, 22, tx + 20, WALL)
    d.polygon([(tx - 2, 22), (tx + 10, 4), (tx + 22, 22)], fill=SLATE)
    rect(d, tx + 6, 28, tx + 14, 38, (60, 60, 70))
    d.pieslice((tx + 6, 24, tx + 14, 32), 180, 360, fill=(60, 60, 70))
    for x in (tx + 6,):
        window(d, x, 52, 7, 12)

def locke_hall(d, x0, x1):
    """Alain Locke Hall: mid-century brick block with long window bands."""
    rect(d, x0, 30, x1, 33, WHITE_D)
    brick_wall(d, x0, 33, x1, WALL, (176, 112, 76), (150, 92, 62))
    for y in (40, 54, 68):
        rect(d, x0 + 4, y, x1 - 4, y + 8, GLASS)
        for x in range(x0 + 4, x1 - 4, 8):
            rect(d, x, y, x + 1, y + 8, WHITE_S)
        rect(d, x0 + 4, y + 8, x1 - 4, y + 9, WHITE)

def blackburn(d, x0, x1):
    """Armour J. Blackburn University Center: modern brown brick and glass."""
    brick_wall(d, x0, 28, x1, WALL, (122, 74, 54), (100, 58, 42))
    rect(d, x0, 26, x1, 30, (90, 54, 40))
    rect(d, x0 + 10, 36, x1 - 10, 60, GLASS)
    for x in range(x0 + 10, x1 - 10, 10):
        rect(d, x, 36, x + 1, 60, (150, 160, 170))
        rect(d, x + 2, 38, x + 4, 42, GLASS_L)
    rect(d, x0 + 20, 63, x1 - 20, 74, BLUE)
    text(d, ((x0 + x1) // 2, 68), 'BLACKBURN', WHITE)

def tree_canopy_bg(d, cx, base, r=22):
    """A big shade tree standing behind the buildings."""
    for dx, dy, rr in [(0, -r, r), (-r * 0.7, -r * 0.6, r * 0.7), (r * 0.7, -r * 0.6, r * 0.7)]:
        d.ellipse((cx + dx - rr, base + dy - rr, cx + dx + rr, base + dy + rr), fill=LEAF[0])
    for dx, dy, rr in [(-4, -r - 4, r * 0.6), (r * 0.4, -r * 0.8, r * 0.4)]:
        d.ellipse((cx + dx - rr, base + dy - rr, cx + dx + rr, base + dy + rr), fill=LEAF[1])

def ground_line(d):
    rect(d, 0, WALL - 2, W, WALL, (110, 100, 84))

# --- ground ---
def grass(d, y0=WALL):
    for y in range(y0, H, 2):
        for x in range(0, W, 2):
            rect(d, x, y, x + 2, y + 2, rng.choice(GRASS))
    for _ in range(700):
        x, y = rng.randrange(0, W), rng.randrange(y0 + 2, H)
        d.point((x, y), fill=BLADE_L)
        d.point((x, y + 1), fill=BLADE_D)

def paver_band(d, x0, y0, x1, y1, vertical=False):
    rect(d, x0, y0, x1, y1, PAVER)
    if vertical:
        for y in range(y0, y1, 4):
            rect(d, x0, y + 3, x1, y + 4, PAVER_D)
            off = 0 if (y // 4) % 2 else 4
            for x in range(x0 + off, x1, 8):
                rect(d, x, y, x + 1, y + 3, PAVER_D)
                d.point((x + 2, y + 1), fill=PAVER_L)
    else:
        for x in range(x0, x1, 4):
            rect(d, x + 3, y0, x + 4, y1, PAVER_D)
            off = 0 if (x // 4) % 2 else 4
            for y in range(y0 + off, y1, 8):
                rect(d, x, y, x + 3, y + 1, PAVER_D)
                d.point((x + 1, y + 2), fill=PAVER_L)

# door lines up with the game's door triggers: N/S at x 282-318, W/E at y 172-215
HP = (196, 234)   # horizontal walk (art px)
VP = (281, 319)   # vertical walk

def cross_walks(d):
    paver_band(d, 0, HP[0], W, HP[1])
    paver_band(d, VP[0], WALL, VP[1], H, vertical=True)
    for r in [(0, HP[0] - 3, W, HP[0]), (0, HP[1], W, HP[1] + 3)]:
        rect(d, *r, EDGE)
    for y0, y1 in [(WALL, HP[0] - 3), (HP[1] + 3, H)]:
        rect(d, VP[0] - 3, y0, VP[0], y1, EDGE)
        rect(d, VP[1], y0, VP[1] + 3, y1, EDGE)

def yard_circle(d):
    """The paved circle with eight radiating walks, like the real Yard."""
    cx, cy = 300, 215
    import math
    for a in range(0, 360, 45):
        if a in (0, 90, 180, 270):
            continue
        ex, ey = cx + 600 * math.cos(math.radians(a)), cy + 600 * math.sin(math.radians(a))
        d.line((cx, cy, ex, ey), fill=EDGE, width=22)
        d.line((cx, cy, ex, ey), fill=PAVER, width=16)
    cross_walks(d)
    d.ellipse((cx - 62, cy - 44, cx + 62, cy + 44), fill=EDGE)
    d.ellipse((cx - 58, cy - 40, cx + 58, cy + 40), fill=PAVER)
    for rr in range(8, 58, 8):
        d.ellipse((cx - rr, cy - rr * 0.69, cx + rr, cy + rr * 0.69), outline=PAVER_D)
    d.ellipse((cx - 14, cy - 10, cx + 14, cy + 10), fill=BLUE)
    d.ellipse((cx - 11, cy - 8, cx + 11, cy + 8), fill=WHITE)
    text(d, (cx, cy), 'HU', BLUE)

def shade_tree(im, x, y, big=1.0):
    """Ground tree: trunk at (x, y) in art px. Returns the trunk rect in screen px."""
    d = ImageDraw.Draw(im)
    r = int(24 * big)
    rect(d, x - 4, y - 18, x + 4, y, BARK)
    rect(d, x + 1, y - 18, x + 4, y, BARK_D)
    rect(d, x - 7, y - 2, x + 7, y, BARK_D)
    d.ellipse((x - r - 4, y - 4, x + r + 4, y + 4), fill=(60, 104, 40))   # shadow
    blobs = [(0, -r - 14, r), (-r * 0.75, -r * 0.7 - 10, r * 0.7), (r * 0.75, -r * 0.7 - 10, r * 0.7),
             (-r * 0.4, -r * 1.5 - 8, r * 0.6), (r * 0.45, -r * 1.45 - 8, r * 0.6)]
    for i, col in enumerate(LEAF):
        shrink = i * 3
        for dx, dy, rr in blobs:
            rr2 = rr - shrink
            if rr2 > 2:
                ox, oy = (-i * 1.5, -i * 2)
                d.ellipse((x + dx + ox - rr2, y + dy + oy - rr2, x + dx + ox + rr2, y + dy + oy + rr2), fill=col)
    for _ in range(int(60 * big)):
        a, b = rng.uniform(-r * 1.3, r * 1.3), rng.uniform(-r * 2.3 - 8, -14)
        if (a / (r * 1.4)) ** 2 + ((b + r + 10) / (r * 1.4)) ** 2 < 1:
            d.point((x + a, y + b), fill=rng.choice(LEAF[:2]))
    return [(x - 6) * S, (y - 14) * S, 12 * S, 14 * S]

def lamp(im, x, y):
    """Black globe lamp post with Howard blue and red banners."""
    d = ImageDraw.Draw(im)
    rect(d, x - 3, y - 3, x + 3, y, (30, 30, 34))
    rect(d, x - 1, y - 44, x + 1, y - 3, (34, 34, 40))
    d.ellipse((x - 4, y - 53, x + 4, y - 44), fill=(250, 246, 222))
    d.point((x - 2, y - 51), fill=(255, 255, 255))
    rect(d, x - 3, y - 45, x + 3, y - 43, (34, 34, 40))
    rect(d, x - 8, y - 40, x - 1, y - 24, BLUE)
    rect(d, x + 1, y - 40, x + 8, y - 24, RED)
    for bx in (x - 8, x + 1):
        d.polygon([(bx, y - 24), (bx + 3, y - 21), (bx + 7, y - 24)], fill=BLUE if bx < x else RED)
    rect(d, x - 6, y - 35, x - 3, y - 34, WHITE); rect(d, x - 6, y - 32, x - 3, y - 31, WHITE)
    rect(d, x - 6, y - 37, x - 5, y - 29, WHITE); rect(d, x - 4, y - 37, x - 3, y - 29, WHITE)  # an H
    rect(d, x + 3, y - 36, x + 6, y - 28, WHITE)                                               # a star-ish stripe
    rect(d, x + 4, y - 37, x + 5, y - 27, WHITE)
    return [(x - 3) * S, (y - 6) * S, 6 * S, 6 * S]

def bench(im, x, y):
    d = ImageDraw.Draw(im)
    rect(d, x - 14, y - 12, x + 14, y - 4, (36, 36, 40))
    for i in range(3):
        rect(d, x - 13, y - 11 + i * 2, x + 13, y - 10 + i * 2, (140, 92, 54))
    rect(d, x - 14, y - 4, x + 14, y - 1, (120, 76, 44))
    rect(d, x - 13, y - 1, x - 11, y + 1, (30, 30, 30)); rect(d, x + 11, y - 1, x + 13, y + 1, (30, 30, 30))
    return [(x - 14) * S, (y - 8) * S, 28 * S, 9 * S]

def yard_room(name, backdrop, props, circle=False):
    im, d = canvas()
    grass(d)
    (yard_circle if circle else cross_walks)(d)
    sky(d)          # drawn after the walks so the diagonals stop at the wall
    backdrop(d)
    ground_line(d)
    obs = [p[0](im, *p[1:]) for p in sorted(props, key=lambda p: p[2])]
    save(im, name)
    return obs

def bd_founders(d):
    for x in (36, 564):
        tree_canopy_bg(d, x, 80, 26)
    founders_library(d, 300)

def bd_douglass(d):
    tree_canopy_bg(d, 132, 70, 22); tree_canopy_bg(d, 470, 72, 22)
    rankin_chapel(d, 64)
    georgian_hall(d, 186, 414, 30, rows=3, portico_cols=4)           # Douglass Memorial Hall

    locke_hall(d, 450, 600)

def bd_carnegie(d):
    # Founders' tower peeks over the treeline in the distance
    for x in range(0, W, 40):
        tree_canopy_bg(d, x + 20, 66, 18)
    georgian_hall(d, 0, 150, 40, rows=2)
    georgian_hall(d, 220, 380, 34, rows=2, portico_cols=2)           # Carnegie Building
    blackburn(d, 440, 600)

def bd_locke(d):
    tree_canopy_bg(d, 190, 70, 24); tree_canopy_bg(d, 420, 72, 24)
    locke_hall(d, 0, 170)
    georgian_hall(d, 200, 400, 32, rows=3, door=True)
    rankin_chapel(d, 470)

rooms = {}
rooms[('Yard', 'Normal_01')] = yard_room('yard_1', bd_douglass, [
    (shade_tree, 105, 168, 1.1), (shade_tree, 495, 168, 1.1), (lamp, 250, 186), (lamp, 350, 186),
    (shade_tree, 115, 330, 1.0), (bench, 470, 322)])
rooms[('Yard', 'Normal_02')] = yard_room('yard_2', bd_carnegie, [
    (shade_tree, 165, 176, 1.0), (shade_tree, 435, 176, 1.0), (shade_tree, 165, 324, 1.0), (shade_tree, 435, 324, 1.0)])
rooms[('Yard', 'Normal_03')] = yard_room('yard_3', bd_locke, [
    (shade_tree, 80, 172, 1.2), (lamp, 235, 186), (lamp, 365, 186), (bench, 200, 330), (bench, 400, 330),
    (shade_tree, 520, 332, 1.0)])
rooms[('Yard', 'Boss')] = yard_room('yard_boss', bd_founders, [
    (lamp, 150, 150), (lamp, 450, 150), (shade_tree, 70, 330, 1.1), (shade_tree, 530, 330, 1.1)], circle=True)

# ---------------------------------------------------- crowds and stadiums --
def crowd(d, y0, y1, rows, seat, seat_d):
    rh = (y1 - y0) // rows
    for i in range(rows):
        ry = y0 + i * rh
        rect(d, 0, ry, W, ry + rh, seat if i % 2 == 0 else seat_d)
        rect(d, 0, ry + rh - 1, W, ry + rh, (20, 24, 34))
        for x in range(2 + (i % 2) * 3, W, 6):
            if rng.random() < 0.12:
                continue  # empty seat
            shirt = rng.choice([BLUE, BLUE, RED, RED, WHITE, WHITE, (40, 40, 48), (120, 130, 150)])
            rect(d, x, ry + 4, x + 5, ry + rh - 1, shirt)
            rect(d, x + 1, ry + 1, x + 4, ry + 4, rng.choice(SKIN))
            if rng.random() < 0.25:
                rect(d, x + 1, ry, x + 4, ry + 1, (24, 18, 16))   # hair/cap
            if rng.random() < 0.06:
                rect(d, x + 1, ry - 3, x + 2, ry + 1, rng.choice(SKIN))  # hands up

def fascia(d, y, label):
    rect(d, 0, y, W, y + 10, BLUE_D)
    rect(d, 0, y, W, y + 1, RED)
    rect(d, 0, y + 9, W, y + 10, RED)
    for x in range(30, W, 150):
        text(d, (x + 45, y + 5), label, WHITE)

AW = 75  # stands height in art px (150 on screen)

def stands(d, title, sign):
    rect(d, 0, 0, W, 14, (30, 34, 46))
    for x in range(0, W, 120):   # championship banners
        if 200 < x + 21 < 400:
            continue
        rect(d, x + 12, 1, x + 30, 13, RED if (x // 120) % 2 else BLUE)
        d.polygon([(x + 12, 13), (x + 21, 17), (x + 30, 13)], fill=RED if (x // 120) % 2 else BLUE)
        rect(d, x + 14, 4, x + 28, 5, WHITE); rect(d, x + 14, 8, x + 28, 9, WHITE)
    rect(d, 220, 1, 380, 13, WHITE)
    text(d, (300, 7), title, BLUE)
    crowd(d, 14, AW - 12, 5, (40, 52, 90), (32, 42, 76))
    fascia(d, AW - 12, sign)
    rect(d, 0, AW - 2, W, AW, (20, 20, 26))

def court_floor():
    src = Image.open('assets/gpt tilesets/gym/ChatGPT Image Apr 1 2025 (3).png').convert('RGB')
    return src.crop((0, 150, 1024, 862)).resize((W, H - AW), Image.NEAREST)

def ball_rack(im, x, y):
    d = ImageDraw.Draw(im)
    rect(d, x, y, x + 44, y + 24, (56, 58, 66)); rect(d, x, y + 22, x + 44, y + 24, (24, 24, 30))
    for i in range(3):
        for j in range(2):
            cx, cy = x + 8 + i * 14, y + 7 + j * 10
            d.ellipse((cx - 5, cy - 5, cx + 5, cy + 5), fill=(226, 112, 34))
            d.line((cx - 5, cy, cx + 5, cy), fill=(70, 30, 8)); d.line((cx, cy - 5, cx, cy + 5), fill=(70, 30, 8))
    return [x * S, y * S, 44 * S, 24 * S]

def team_bench(im, x, y, w=90):
    d = ImageDraw.Draw(im)
    rect(d, x, y, x + w, y + 20, BLUE); rect(d, x, y + 16, x + w, y + 20, BLUE_D)
    for i in range(0, w, 15):
        rect(d, x + i + 2, y + 3, x + i + 13, y + 13, (20, 44, 80))
        rect(d, x + i + 4, y + 5, x + i + 11, y + 7, RED)
    return [x * S, y * S, w * S, 20 * S]

def arena_room(name, props):
    im, d = canvas()
    im.paste(court_floor(), (0, AW))
    stands(d, 'BURR GYMNASIUM', 'HOWARD BISON')
    obs = [p[0](im, *p[1:]) for p in props]
    save(im, name)
    return obs

rooms[('Arena', 'Normal_01')] = arena_room('arena_1', [(team_bench, 80, 130), (team_bench, 430, 130), (ball_rack, 278, 280)])
rooms[('Arena', 'Normal_02')] = arena_room('arena_2', [(ball_rack, 125, 150), (ball_rack, 430, 150), (ball_rack, 125, 270), (ball_rack, 430, 270)])
rooms[('Arena', 'Normal_03')] = arena_room('arena_3', [(team_bench, 150, 210, 120), (team_bench, 330, 210, 120)])
rooms[('Arena', 'Boss')] = arena_room('arena_boss', [])

# Greene Stadium: track, then the field with yard lines 10..50..10
TURF, TURF_L = (46, 122, 66), (54, 136, 74)
TRACK = (170, 72, 52)
def bison_logo():
    src = Image.open('assets/gpt tilesets/field/ChatGPT Image Apr 1 2025 from Rogue Bison (1).png').convert('RGBA')
    head = src.crop((398, 422, 626, 612))
    px = head.load()
    for y in range(head.height):
        for x in range(head.width):
            r, g, b, a = px[x, y]
            if (g > r + 25 and g > b) or (r > 150 and abs(r - b) < 30 and y > 150):  # drop turf and hash marks
                px[x, y] = (0, 0, 0, 0)
    return head.resize((90, 75), Image.NEAREST)

LOGO = bison_logo()
def field_floor(im, d):
    top = AW
    rect(d, 0, top, W, top + 12, TRACK)
    for y in range(top + 3, top + 12, 3):
        rect(d, 0, y, W, y + 1, (226, 196, 180))
    rect(d, 0, top + 12, W, H, TURF)
    for i in range(0, 11):
        x0 = i * 60 - 30
        if i % 2:
            rect(d, x0, top + 12, x0 + 60, H, TURF_L)
    rect(d, 0, top + 20, W, top + 22, WHITE)       # sideline
    rect(d, 0, H - 6, W, H - 4, WHITE)
    labels = ['10', '20', '30', '40', '50', '40', '30', '20', '10']
    for i, lab in enumerate(labels):
        x = 60 + i * 60
        rect(d, x - 1, top + 22, x + 1, H - 6, WHITE if lab != '50' else (240, 240, 240))
        for yy in (top + 40, top + 150):   # numbers near each sideline
            text(d, (x, yy), lab, WHITE, 2)
        for t in range(x + 12, x + 60, 12):  # hash marks
            if t < W:
                for hy in (top + 82, top + 196):
                    rect(d, t, hy, t + 1, hy + 4, WHITE)
    im.paste(LOGO, (300 - LOGO.width // 2, (top + H) // 2 - LOGO.height // 2 + 6), LOGO)

def dummy(im, x, y):
    d = ImageDraw.Draw(im)
    d.ellipse((x - 11, y - 4, x + 11, y + 4), fill=(36, 36, 40))
    rect(d, x - 8, y - 35, x + 8, y, RED); rect(d, x + 4, y - 35, x + 8, y, RED_D)
    rect(d, x - 8, y - 25, x + 8, y - 20, WHITE)
    d.pieslice((x - 8, y - 40, x + 8, y - 30), 180, 360, fill=RED)
    return [(x - 10) * S, (y - 20) * S, 20 * S, 22 * S]

def sled(im, x, y):
    d = ImageDraw.Draw(im)
    rect(d, x, y, x + 80, y + 13, (90, 92, 100)); rect(d, x, y + 11, x + 80, y + 13, (40, 40, 46))
    for i in range(3):
        rect(d, x + 5 + i * 26, y - 17, x + 23 + i * 26, y + 2, BLUE)
        rect(d, x + 5 + i * 26, y - 17, x + 23 + i * 26, y - 14, BLUE_D)
        rect(d, x + 12 + i * 26, y - 12, x + 16 + i * 26, y - 4, WHITE)
    return [x * S, (y - 17) * S, 80 * S, 30 * S]

def field_room(name, props):
    im, d = canvas()
    field_floor(im, d)
    stands(d, 'GREENE STADIUM', 'HOWARD BISON')
    obs = [p[0](im, *p[1:]) for p in props]
    save(im, name)
    return obs

rooms[('Field', 'Normal_01')] = field_room('field_1', [(dummy, 150, 180), (dummy, 450, 180), (dummy, 150, 300), (dummy, 450, 300)])
rooms[('Field', 'Normal_02')] = field_room('field_2', [(sled, 110, 165), (sled, 410, 280)])
rooms[('Field', 'Normal_03')] = field_room('field_3', [(dummy, 225, 160), (dummy, 375, 160), (sled, 260, 290)])
rooms[('Field', 'Boss')] = field_room('field_boss', [])

# ---------------------------------------------------- Cramton Auditorium --
CW = 88   # back wall (176 on screen), same as the Yard
STONE, STONE_D = (226, 218, 198), (196, 186, 164)
SEAT, SEAT_D, SEAT_L = (176, 24, 44), (120, 14, 30), (214, 60, 76)
CARPET, CARPET_D = (92, 30, 42), (72, 22, 32)

def carpet(d, y0=CW):
    rect(d, 0, y0, W, H, CARPET)
    for y in range(y0, H, 8):
        for x in range((y // 8) % 2 * 8, W, 16):
            rect(d, x + 3, y + 3, x + 5, y + 5, CARPET_D)
            d.point((x + 4, y + 2), fill=(150, 110, 60))

def terrazzo(d, y0=CW):
    rect(d, 0, y0, W, H, (200, 192, 176))
    for _ in range(2600):
        x, y = rng.randrange(W), rng.randrange(y0, H)
        d.point((x, y), fill=rng.choice([(170, 160, 146), (220, 212, 196), (150, 120, 100), (90, 100, 120)]))
    for x in range(0, W, 60):
        rect(d, x, y0, x + 1, H, (176, 168, 150))
    for y in range(y0, H, 60):
        rect(d, 0, y, W, y + 1, (176, 168, 150))

def stage_floor(d, y0=CW):
    rect(d, 0, y0, W, H, (40, 38, 44))
    for y in range(y0, H, 6):
        rect(d, 0, y + 5, W, y + 6, (32, 30, 36))
    for x, y in [(120, 160), (300, 140), (470, 210), (200, 280), (420, 300)]:  # spike tape
        rect(d, x, y, x + 8, y + 2, (240, 200, 60)); rect(d, x + 3, y - 3, x + 5, y + 5, (240, 200, 60))

def seat_row(im, x, y, n):
    d = ImageDraw.Draw(im)
    for i in range(n):
        sx = x + i * 9
        rect(d, sx, y, sx + 8, y + 9, SEAT_D)
        rect(d, sx + 1, y + 1, sx + 7, y + 6, SEAT)
        rect(d, sx + 1, y + 1, sx + 7, y + 2, SEAT_L)
        rect(d, sx, y + 9, sx + 8, y + 12, (40, 30, 30))
    return [x * S, y * S, n * 9 * S, 12 * S]

def seat_block(im, x, y, n, rows):
    r = [seat_row(im, x, y + k * 14, n) for k in range(rows)]
    return [r[0][0], r[0][1], r[0][2], rows * 14 * S - 2 * S]

def proscenium(d):
    rect(d, 0, 0, W, CW, (36, 20, 26))
    rect(d, 60, 0, 540, CW - 6, (150, 20, 36))                       # main curtain
    for x in range(60, 540, 10):
        rect(d, x, 0, x + 3, CW - 6, (176, 30, 48)); rect(d, x + 7, 0, x + 10, CW - 6, (120, 14, 30))
    rect(d, 60, 0, 540, 14, (120, 14, 30))                           # valance
    for x in range(60, 540, 20):
        d.pieslice((x, 6, x + 20, 22), 0, 180, fill=(120, 14, 30))
    rect(d, 0, 0, 60, CW, STONE); rect(d, 540, 0, W, CW, STONE)      # white stone proscenium
    rect(d, 56, 0, 60, CW, STONE_D); rect(d, 540, 0, 544, CW, STONE_D)
    rect(d, 0, CW - 8, W, CW, (90, 60, 40)); rect(d, 0, CW - 8, W, CW - 7, (140, 100, 64))  # stage lip
    for x in (20, 580):   # house lights
        rect(d, x - 6, 20, x + 6, 50, STONE_D); d.ellipse((x - 4, 24, x + 4, 32), fill=(255, 236, 170))
    rect(d, 236, 58, 364, 72, BLUE)
    text(d, (300, 65), 'CRAMTON AUDITORIUM', WHITE)

def lobby_wall(d):
    rect(d, 0, 0, W, CW, STONE)
    for x in range(0, W, 40):
        rect(d, x, 0, x + 1, CW, STONE_D)
    rect(d, 0, 0, W, 8, (60, 64, 76))
    rect(d, 262, 24, 338, CW, (40, 44, 56))   # glass doors into the house (N door sits here)
    rect(d, 266, 28, 334, CW, GLASS); rect(d, 299, 28, 301, CW, (200, 200, 210))
    rect(d, 270, 32, 276, 38, GLASS_L); rect(d, 304, 32, 310, 38, GLASS_L)
    rect(d, 250, 12, 350, 22, BLUE)
    text(d, (300, 17), 'CRAMTON', WHITE)
    for x, col, label in [(60, RED, 'HOMECOMING'), (150, BLUE, 'GOSPEL'), (450, (200, 140, 40), 'YARDFEST'), (540, RED, 'FASHION SHOW')]:
        rect(d, x - 30, 22, x + 30, 70, col); rect(d, x - 28, 24, x + 28, 68, tuple(min(255, c + 30) for c in col))
        rect(d, x - 26, 30, x + 26, 50, (250, 230, 200)); rect(d, x - 10, 34, x + 10, 46, col)
        text(d, (x, 59), label if len(label) < 10 else label.split()[0], WHITE)
    rect(d, 0, CW - 4, W, CW, STONE_D)

def backstage_wall(d):
    brick_wall(d, 0, 0, W, CW, (90, 60, 56), (70, 46, 44))
    for x in (40, 120, 480, 560):  # rigging lines
        rect(d, x, 0, x + 1, CW - 10, (200, 190, 160))
    rect(d, 0, 6, W, 10, (50, 50, 56))
    for x in range(30, W, 70):     # stage lights on the pipe
        rect(d, x, 10, x + 8, 20, (30, 30, 34)); d.ellipse((x + 1, 16, x + 7, 22), fill=(255, 230, 150))
    rect(d, 250, 34, 350, 50, (30, 30, 34))
    text(d, (300, 42), 'BACKSTAGE', (240, 200, 60))
    rect(d, 0, CW - 4, W, CW, (60, 40, 38))

def road_case(im, x, y, w=40, h=24):
    d = ImageDraw.Draw(im)
    rect(d, x, y, x + w, y + h, (30, 30, 34)); rect(d, x + 1, y + 1, x + w - 1, y + 3, (70, 70, 78))
    for cx in (x, x + w - 4):
        rect(d, cx, y, cx + 4, y + 4, (170, 170, 180)); rect(d, cx, y + h - 4, cx + 4, y + h, (170, 170, 180))
    rect(d, x + w // 2 - 6, y + 10, x + w // 2 + 6, y + 14, (170, 170, 180))
    return [x * S, y * S, w * S, h * S]

def costume_rack(im, x, y):
    d = ImageDraw.Draw(im)
    rect(d, x, y - 34, x + 60, y - 32, (150, 150, 160)); rect(d, x, y - 34, x + 2, y, (150, 150, 160)); rect(d, x + 58, y - 34, x + 60, y, (150, 150, 160))
    for i, c in enumerate([RED, BLUE, WHITE, (200, 140, 40), RED, BLUE]):
        rect(d, x + 5 + i * 9, y - 31, x + 12 + i * 9, y - 12, c)
    return [x * S, (y - 14) * S, 60 * S, 14 * S]

def stanchions(im, x, y, n=4):
    d = ImageDraw.Draw(im)
    for i in range(n):
        sx = x + i * 26
        rect(d, sx - 1, y - 14, sx + 1, y, (210, 170, 60)); d.ellipse((sx - 3, y - 2, sx + 3, y + 2), fill=(170, 130, 40))
        if i < n - 1:
            d.arc((sx, y - 16, sx + 26, y - 6), 0, 180, fill=SEAT, width=2)
    return [(x - 3) * S, (y - 8) * S, ((n - 1) * 26 + 6) * S, 10 * S]

def ticket_booth(im, x, y):
    d = ImageDraw.Draw(im)
    rect(d, x, y - 30, x + 50, y, (110, 70, 44)); rect(d, x + 4, y - 28, x + 46, y - 16, GLASS)
    rect(d, x, y - 34, x + 50, y - 30, BLUE)
    text(d, (x + 25, y - 8), 'TICKETS', (240, 200, 60))
    return [x * S, (y - 20) * S, 50 * S, 20 * S]

def cramton_room(name, wall, floor, props):
    im, d = canvas()
    floor(d)
    wall(d)
    obs = [p[0](im, *p[1:]) for p in props]
    save(im, name)
    return obs

rooms[('Final', 'Auditorium')] = cramton_room('auditorium', proscenium, carpet, [
    (seat_block, 36, 226, 15, 3), (seat_block, 428, 226, 15, 3)])
rooms[('Final', 'Lobby')] = cramton_room('cramton_lobby', lobby_wall, terrazzo, [
    (ticket_booth, 60, 160), (stanchions, 160, 300), (stanchions, 370, 300), (bench, 500, 170)])
rooms[('Final', 'House')] = cramton_room('cramton_house', proscenium, carpet, [
    (seat_block, 40, 140, 12, 2), (seat_block, 452, 140, 12, 2), (seat_block, 150, 270, 10, 2), (seat_block, 360, 270, 10, 2)])
rooms[('Final', 'Backstage')] = cramton_room('cramton_backstage', backstage_wall, stage_floor, [
    (road_case, 90, 140), (road_case, 470, 140), (costume_rack, 260, 300), (road_case, 120, 280, 56, 28), (road_case, 430, 290, 56, 28)])

# ----------------------------------------------------- update the scenes --
for (stage, room), obs in rooms.items():
    path = f'Scenes/Rooms/Stages/{stage}/{room}.tscn'
    src = open(path).read()
    arr = ', '.join('Rect2(%d, %d, %d, %d)' % tuple(o) for o in obs)
    src = re.sub(r'obstacles = Array\[Rect2\]\(\[.*?\]\)', 'obstacles = Array[Rect2]([%s])' % arr, src)
    open(path, 'w').write(src)
    print(path, len(obs), 'obstacles')
