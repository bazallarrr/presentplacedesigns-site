# Draws the Play Store icon and feature graphic.  Usage: python3 android/play/make-graphics.py android/play
import sys, math, random
from PIL import Image, ImageDraw, ImageFont, ImageFilter
OUTD = sys.argv[1]
RED, GREEN, BLACK, CREAM = (198, 40, 40), (46, 125, 50), (26, 26, 26), (243, 229, 196)

def board(d, c, R, cy=None):
    cx = c; cy = c if cy is None else cy
    d.ellipse((cx - R * 1.1, cy - R * 1.1, cx + R * 1.1, cy + R * 1.1), fill=(17, 17, 17))
    for i in range(20):
        a0, a1 = -99 + i * 18, -81 + i * 18
        for r0, cols in ((1, (RED, GREEN)), (.95, (BLACK, CREAM)), (.63, (RED, GREEN)), (.58, (BLACK, CREAM))):
            d.pieslice((cx - R * r0, cy - R * r0, cx + R * r0, cy + R * r0), a0, a1, fill=cols[i % 2])
    d.ellipse((cx - R * .1, cy - R * .1, cx + R * .1, cy + R * .1), fill=GREEN)
    d.ellipse((cx - R * .04, cy - R * .04, cx + R * .04, cy + R * .04), fill=RED)

def dart(d, tx, ty, ang_deg, L, w):
    ang = math.radians(ang_deg)
    ex, ey = tx + math.sin(ang) * L, ty + math.cos(ang) * L
    d.line((tx, ty, tx + math.sin(ang) * L * .25, ty + math.cos(ang) * L * .25), fill=(200, 200, 205), width=max(2, w // 3))
    d.line((tx + math.sin(ang) * L * .22, ty + math.cos(ang) * L * .22, ex, ey), fill=(69, 90, 100), width=w)
    fx, fy = tx + math.sin(ang) * L * .8, ty + math.cos(ang) * L * .8
    px, py = math.cos(ang) * w * 2.9, -math.sin(ang) * w * 2.9
    d.polygon([(fx, fy), (ex + px, ey + py), (ex, ey), (ex - px, ey - py)], fill=(229, 57, 53))

# --- icon 512 (full-bleed square: Play applies its own rounded mask) ---
S = 512; im = Image.new('RGB', (S, S), (43, 29, 20)); d = ImageDraw.Draw(im)
board(d, S / 2, S * 0.40)
dart(d, S / 2 + 4, S / 2 - 4, 35, 210, 16)
im.save(OUTD + '/icon-512.png')

# --- feature graphic 1024x500 ---
W, H = 1024, 500
fg = Image.new('RGB', (W, H), (60, 38, 24)); d = ImageDraw.Draw(fg)
random.seed(7)
for y in range(0, H, 50):  # wood planks
    base = random.randint(55, 75)
    d.rectangle((0, y, W, y + 49), fill=(base + 25, base, base - 25 if base > 40 else 20))
    for _ in range(60):
        yy = y + random.randint(2, 47); x0 = random.randint(-100, W); ln = random.randint(80, 400)
        sh = random.randint(-14, 10)
        d.line((x0, yy, x0 + ln, yy + random.randint(-2, 2)), fill=(base + 25 + sh, base + sh, max(10, base - 25 + sh)), width=1)
    d.line((0, y + 49, W, y + 49), fill=(30, 18, 10), width=2)
# vignette
vig = Image.new('L', (W, H), 0); vd = ImageDraw.Draw(vig)
for i in range(60):
    vd.rectangle((i * 4, i * 3, W - i * 4, H - i * 3), fill=int(i * 3.2))
vig = vig.filter(ImageFilter.GaussianBlur(30))
fg = Image.composite(fg, Image.new('RGB', (W, H), (12, 7, 4)), vig); d = ImageDraw.Draw(fg)
# board on the right with soft shadow
bx, by, BR = 760, 250, 175
sh = Image.new('L', (W, H), 0); ImageDraw.Draw(sh).ellipse((bx - BR * 1.1 + 14, by - BR * 1.1 + 18, bx + BR * 1.1 + 14, by + BR * 1.1 + 18), fill=170)
sh = sh.filter(ImageFilter.GaussianBlur(16))
fg = Image.composite(Image.new('RGB', (W, H), (0, 0, 0)), fg, sh); d = ImageDraw.Draw(fg)
board(d, bx, BR, by)
# see-through cartoon face hint on the board
ov = Image.new('RGBA', (W, H), (0, 0, 0, 0)); od = ImageDraw.Draw(ov)
fr = BR * .62
od.ellipse((bx - fr, by - fr * 1.08, bx + fr, by + fr * 1.08), fill=(255, 205, 160, 80))
for ex in (-.36, .36):
    od.ellipse((bx + fr * ex - 16, by - fr * .3 - 18, bx + fr * ex + 16, by - fr * .3 + 18), fill=(255, 255, 255, 170))
    od.ellipse((bx + fr * ex - 7, by - fr * .3 - 6, bx + fr * ex + 7, by - fr * .3 + 10), fill=(20, 20, 20, 190))
od.arc((bx - fr * .5, by + fr * .05, bx + fr * .5, by + fr * .65), 20, 160, fill=(80, 20, 20, 190), width=9)
fg = Image.alpha_composite(fg.convert('RGBA'), ov).convert('RGB'); d = ImageDraw.Draw(fg)
dart(d, bx + 3, by - 3, 38, 190, 15)
# title
def font(sz):
    for f in ('/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf', '/usr/share/fonts/truetype/liberation/LiberationSans-Bold.ttf'):
        try: return ImageFont.truetype(f, sz)
        except OSError: pass
    return ImageFont.load_default()
F, F2 = font(112), font(36)
for txt, y, f, col in (('Dart', 92, F, (255, 241, 214)), ('Face', 206, F, (255, 82, 82))):
    for o in range(8, 0, -1):
        d.text((70 + o, y + o), txt, font=f, fill=(20, 10, 5))
    d.text((70, y), txt, font=f, fill=col, stroke_width=3, stroke_fill=(40, 20, 10))
d.text((74, 352), 'Swipe. Throw. Hit the bull!', font=F2, fill=(255, 230, 190), stroke_width=2, stroke_fill=(30, 15, 8))
fg.save(OUTD + '/feature-graphic-1024x500.png')
print('ok')
