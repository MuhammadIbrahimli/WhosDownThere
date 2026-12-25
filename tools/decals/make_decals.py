"""Draws every sign, poster, graffito and scrap of paper in the shelter. All texts are fictional.
Usage: python make_decals.py <assets/decals>"""
import sys, math, random
import numpy as np
from PIL import Image, ImageDraw, ImageFilter, ImageFont, ImageChops

OUT = sys.argv[1]; F = "C:/Windows/Fonts/"
font = lambda n, s: ImageFont.truetype(F + n + ".ttf", int(s))


def cloud(w, h, cells, seed):
    r = np.random.default_rng(seed); a = np.zeros((h, w)); amp = 1
    for c in cells:
        n = r.random((max(2, c), max(2, c * w // h))); a += amp * np.asarray(Image.fromarray((n * 255).astype("uint8")).resize((w, h), Image.BICUBIC)) / 255.; amp *= .55
    a -= a.min(); return a / a.max()


def age(im, seed, wear=.35, dirt=.4, rust=0.):
    """Chips, stains and grain. wear eats alpha, rust colours the losses."""
    im = im.convert("RGBA"); w, h = im.size; a = np.asarray(im).astype(float) / 255; big = cloud(w, h, (4, 9, 22, 60), seed); fine = cloud(w, h, (30, 80, 200), seed + 1); d = np.clip((big - .45) * 2.6, 0, 1)[..., None]
    a[..., :3] *= 1 - dirt * d * np.array([.55, .68, .85]); a[..., :3] *= (.9 + .16 * fine)[..., None]; loss = np.clip((fine * .55 + big * .45 - (1 - wear * .62)) * 18, 0, 1)
    if rust: a[..., :3] = a[..., :3] * (1 - loss[..., None]) + np.array([.24, .11, .05]) * (.6 + .8 * fine[..., None]) * loss[..., None]
    else: a[..., 3] *= 1 - loss
    return Image.fromarray((np.clip(a, 0, 1) * 255).astype("uint8"))


def centre(d, box, text, f, fill, gap=1.12):
    x0, y0, x1, y1 = box; lines = text.split("\n"); lh = f.size * gap; y = (y0 + y1) / 2 - lh * len(lines) / 2
    for l in lines: d.text(((x0 + x1) / 2, y + lh / 2), l, font=f, fill=fill, anchor="mm"); y += lh


def fit(name, text, w, h):
    s = h
    while s > 8:
        f = font(name, s); b = max(f.getlength(t) for t in text.split("\n"))
        if b <= w and s * 1.12 * len(text.split("\n")) <= h: return f
        s *= .94
    return font(name, 8)


def save(im, name): im.save(f"{OUT}/{name}.png"); print(name, im.size)


def plate(name, text, size, bg, fg, border=None, seed=1, fname="arialbd", rust=1, wear=.42, screws=True):
    w, h = size; im = Image.new("RGBA", size, bg); d = ImageDraw.Draw(im); m = h * .07
    if border: d.rectangle((m, m, w - m, h - m), outline=border, width=max(3, int(h * .022)))
    centre(d, (0, 0, w, h), text, fit(fname, text, w * .86, h * .78), fg)
    if screws:
        for x in (m * .9, w - m * .9):
            for y in (m * .9, h - m * .9): d.ellipse((x - 6, y - 6, x + 6, y + 6), fill=(60, 50, 42, 255))
    save(age(im, seed, wear, .5, rust), name)


def arrow(name, text, left, seed):
    w, h = 1024, 200; im = Image.new("RGBA", (w, h), (0, 0, 0, 0)); d = ImageDraw.Draw(im); t = 110; p = [(4, 4), (w - t, 4), (w - 4, h / 2), (w - t, h - 4), (4, h - 4)]
    if left: p = [(w - x, y) for x, y in p]
    d.polygon(p, fill=(222, 172, 24, 255), outline=(30, 28, 22, 255), width=7); f = fit("arialbd", text, w - t - 70, h * .66); centre(d, (t if left else 20, 0, w - 20 if left else w - t, h), text, f, (24, 22, 18, 255)); save(age(im, seed, .38, .5, 1), name)


def stencil(name, text, size, colour, seed, wear=.62, fname="bahnschrift"):
    im = Image.new("RGBA", size, (*colour, 0)); m = Image.new("L", size, 0); d = ImageDraw.Draw(m); f = fit(fname, text, size[0] * .95, size[1] * .9); centre(d, (0, 0, *size), text, f, 255); w, h = size
    for x in range(int(f.size * .28), w, int(f.size * .62)): d.line((x, 0, x, h), fill=0, width=max(2, int(f.size * .035)))
    m = m.filter(ImageFilter.GaussianBlur(1.5)); halo = m.filter(ImageFilter.GaussianBlur(9)).point(lambda v: v * .22); im.putalpha(ImageChops.lighter(m.point(lambda v: v * .86), halo)); save(age(im, seed, wear, .2), name)


def spray(name, text, size, colour, seed, fname="segoeprb", drips=7, tilt=0, thick=9):
    w, h = size; m = Image.new("L", size, 0); d = ImageDraw.Draw(m); f = fit(fname, text, w * .86, h * .72); centre(d, (0, 0, w, h * .9), text, f, 255); d2 = ImageDraw.Draw(m); random.seed(seed); base = m.filter(ImageFilter.MaxFilter(thick)); a = np.asarray(base); ys, xs = np.nonzero(a); d3 = ImageDraw.Draw(base)
    for _ in range(drips):
        i = random.randrange(len(xs)); x, y = int(xs[i]), int(ys[i]); l = random.randint(20, int(h * .3)); d3.line((x, y, x, y + l), fill=235, width=random.randint(3, 6)); d3.ellipse((x - 4, y + l - 5, x + 4, y + l + 5), fill=235)
    soft = base.filter(ImageFilter.GaussianBlur(3)); halo = base.filter(ImageFilter.GaussianBlur(22)).point(lambda v: v * .4); r = np.random.default_rng(seed); al = np.maximum(np.asarray(soft).astype(float) * .93, np.asarray(halo).astype(float) * (r.random((h, w)) > .45)); im = Image.new("RGBA", size, (*colour, 255)); im.putalpha(Image.fromarray(al.astype("uint8")).rotate(tilt, Image.BICUBIC)); save(age(im, seed + 5, .3, .1), name)


# ---- posters ---------------------------------------------------------------
INK, RED, CREAM, BLUE = (36, 38, 40, 255), (176, 38, 30, 255), (226, 214, 180, 255), (44, 84, 128, 255)


def mask_man(d, x, y, s, step):
    skin = (214, 176, 140, 255); d.ellipse((x - .62 * s, y + .75 * s, x + .62 * s, y + 2.1 * s), fill=(94, 106, 78, 255)); d.rectangle((x - .16 * s, y + .4 * s, x + .16 * s, y + .9 * s), fill=skin); d.ellipse((x - .42 * s, y - .5 * s, x + .42 * s, y + .58 * s), fill=skin, outline=INK, width=3)
    if step == 0: d.rounded_rectangle((x - .5 * s, y + 1.15 * s, x + .1 * s, y + 1.75 * s), 10, fill=(120, 112, 80, 255), outline=INK, width=3); d.arc((x - .3 * s, y - .1 * s, x + .3 * s, y + .35 * s), 200, 340, fill=INK, width=3)
    else:
        d.ellipse((x - .45 * s, y - .54 * s, x + .45 * s, y + .62 * s), fill=(150, 152, 146, 255), outline=INK, width=4)
        for k in (-1, 1): d.ellipse((x + k * .2 * s - .15 * s, y - .16 * s, x + k * .2 * s + .15 * s, y + .14 * s), fill=(60, 72, 78, 255), outline=INK, width=4)
        d.ellipse((x - .13 * s, y + .22 * s, x + .13 * s, y + .46 * s), fill=(80, 84, 80, 255), outline=INK, width=3)
        if step == 2: d.line((x, y + .46 * s, x + .1 * s, y + .8 * s, x - .1 * s, y + 1.1 * s), fill=(90, 92, 86, 255), width=int(.13 * s)); d.rounded_rectangle((x - .3 * s, y + 1.1 * s, x + .14 * s, y + 1.8 * s), 8, fill=(88, 104, 84, 255), outline=INK, width=4)
        if step == 1: d.line((x - .9 * s, y + 1.2 * s, x - .4 * s, y - .2 * s), fill=skin, width=int(.17 * s)); d.line((x + .9 * s, y + 1.2 * s, x + .4 * s, y - .2 * s), fill=skin, width=int(.17 * s))


def poster(name, title, draw, notes, seed, head=RED):
    w, h = 768, 1080; im = Image.new("RGBA", (w, h), CREAM); d = ImageDraw.Draw(im); d.rectangle((22, 22, w - 22, h - 22), outline=INK, width=4); d.rectangle((22, 22, w - 22, 176), fill=head); centre(d, (40, 26, w - 40, 172), title, fit("arialbd", title, w - 110, 126), (244, 236, 212, 255)); draw(d, im); y = 790
    for i, t in enumerate(notes):
        d.ellipse((52, y - 4, 88, y + 32), fill=head); d.text((70, y + 14), str(i + 1), font=font("arialbd", 24), fill=CREAM, anchor="mm")
        for l in t.split("\n"): d.text((106, y), l, font=font("arial", 26), fill=INK); y += 32
        y += 14
    d.text((w - 40, h - 44), "Штаб ГО · г. Ветрогорск · 1983", font=font("arial", 17), fill=INK, anchor="rm"); a = age(im, seed, .16, .5); q = Image.new("L", (w, h), 255); dq = ImageDraw.Draw(q); random.seed(seed)
    for c in random.sample([(0, 0), (w, 0), (0, h), (w, h)], 2):
        s = random.randint(50, 150); dq.polygon([c, (abs(c[0] - s), c[1]), (abs(c[0] - s * .4), abs(c[1] - s * .5)), (c[0], abs(c[1] - s))], fill=0)
    fold = np.ones((h, w)); fold[h // 2 - 2:h // 2 + 2] = .72; fold[h // 2 + 2:h // 2 + 6] = 1.12; fold[:, w // 2 - 2:w // 2 + 2] *= .78; arr = np.asarray(a).astype(float); arr[..., :3] = np.clip(arr[..., :3] * fold[..., None], 0, 255); a = Image.fromarray(arr.astype("uint8")); a.putalpha(ImageChops.multiply(a.getchannel("A"), q)); save(a.resize((512, 720), Image.LANCZOS), name)


def p_mask(d, im):
    for i, t in enumerate(("Достать", "Надеть", "Выдохнуть")): x = 150 + i * 234; mask_man(d, x, 360, 150 * .62, i); d.text((x, 640), t, font=font("arialbd", 30), fill=INK, anchor="mm"); d.line((36 + (i + 1) * 234, 210, 36 + (i + 1) * 234, 740), fill=INK, width=2) if i < 2 else None
def p_siren(d, im):
    d.polygon([(250, 560), (330, 400), (330, 720)], fill=(120, 126, 122, 255), outline=INK); d.polygon([(330, 400), (560, 260), (560, 720 - 0), (330, 700)], fill=(168, 172, 160, 255), outline=INK); d.ellipse((520, 250, 610, 730), fill=(70, 74, 74, 255), outline=INK, width=5)
    for r in (60, 110, 160): d.arc((580 - r + 60, 490 - r, 580 + r + 60, 490 + r), -45, 45, fill=RED, width=12)
    d.rectangle((120, 500, 260, 620), fill=BLUE, outline=INK, width=4)
def p_shelter(d, im):
    d.polygon([(60, 420), (190, 300), (590, 300), (710, 420)], fill=(112, 128, 80, 255)); d.rectangle((60, 420, 710, 740), fill=(150, 122, 88, 255)); d.rectangle((130, 470, 640, 700), fill=(188, 188, 180, 255), outline=INK, width=8)
    for x in (260, 400, 520): d.line((x, 470, x, 640), fill=INK, width=6)
    for x in (290, 340, 430, 470): d.rectangle((x - 18, 600, x + 18, 612), fill=RED); d.rectangle((x - 18, 650, x + 18, 662), fill=RED)
    d.rectangle((150, 560, 230, 690), fill=(200, 168, 40, 255), outline=INK, width=4); d.rectangle((560, 230, 600, 480), fill=(150, 154, 150, 255), outline=INK, width=4); d.polygon([(540, 230), (620, 230), (580, 200)], fill=INK)
    for x, t in ((190, "ФВУ"), (380, "Отсеки"), (580, "Вход")): d.text((x, 725), t, font=font("arialbd", 24), fill=CREAM, anchor="mm")
def p_rules(d, im):
    for i, t in enumerate(("Не курить", "Не шуметь", "Не жечь\nсвечи", "Беречь\nводу")):
        x, y = 215 + (i % 2) * 340, 330 + (i // 2) * 265; d.ellipse((x - 88, y - 88, x + 88, y + 88), fill=(240, 234, 214, 255), outline=RED if i < 3 else BLUE, width=17)
        if i == 0: d.rectangle((x - 50, y - 8, x + 34, y + 10), fill=INK); d.rectangle((x + 34, y - 8, x + 52, y + 10), fill=(200, 90, 40, 255))
        if i == 1: d.ellipse((x - 34, y - 46, x + 34, y + 40), fill=INK); d.line((x, y - 20, x, y + 62), fill=CREAM, width=15)
        if i == 2: d.rectangle((x - 14, y - 14, x + 14, y + 54), fill=INK); d.ellipse((x - 13, y - 56, x + 13, y - 14), fill=(214, 120, 30, 255))
        if i == 3: d.polygon([(x, y - 58), (x + 38, y + 14), (x - 38, y + 14)], fill=BLUE); d.ellipse((x - 40, y - 16, x + 40, y + 58), fill=BLUE)
        if i < 3: d.line((x - 60, y - 60, x + 60, y + 60), fill=RED, width=15)
        centre(d, (x - 150, y + 92, x + 150, y + 162), t, font("arialbd", 26), INK)
def p_aid(d, im):
    d.rectangle((120, 260, 330, 470), fill=(240, 238, 226, 255), outline=INK, width=4); d.rectangle((205, 290, 245, 440), fill=RED); d.rectangle((150, 345, 300, 385), fill=RED); d.rounded_rectangle((90, 590, 680, 620), 8, fill=(134, 100, 60, 255)); d.ellipse((110, 520, 180, 592), fill=(214, 176, 140, 255), outline=INK, width=3); d.rounded_rectangle((184, 530, 640, 596), 26, fill=(94, 106, 78, 255), outline=INK, width=3); d.rectangle((330, 526, 400, 600), fill=(240, 238, 226, 255), outline=INK, width=3)
    for x in (430, 560): d.ellipse((x - 34, 270, x + 34, 340), fill=(214, 176, 140, 255), outline=INK, width=3); d.rounded_rectangle((x - 46, 344, x + 46, 500), 18, fill=(238, 236, 226, 255) if x == 430 else (94, 106, 78, 255), outline=INK, width=3)


def paper(name, size, draw, bg, seed, dirt=.55):
    im = Image.new("RGBA", size, bg); d = ImageDraw.Draw(im); draw(d, *size); a = age(im, seed, .06, dirt); w, h = size; m = Image.new("L", size, 0); random.seed(seed); pts = []
    for k in range(48): t = k / 48 * 4; s, f = int(t), t - int(t); p = [(f, 0), (1, f), (1 - f, 1), (0, 1 - f)][s]; j = random.uniform(0, .014); pts.append((w * (p[0] * (1 - 2 * j) + j), h * (p[1] * (1 - 2 * j) + j)))
    ImageDraw.Draw(m).polygon(pts, fill=255); a.putalpha(ImageChops.multiply(a.getchannel("A"), m)); save(a, name)


def news(d, w, h):
    d.text((w / 2, 50), "ВЕТРОГОРСКИЙ РАБОЧИЙ", font=fit("timesbd", "ВЕТРОГОРСКИЙ РАБОЧИЙ", w - 60, 64), fill=INK, anchor="mm"); d.line((24, 92, w - 24, 92), fill=INK, width=4); d.text((30, 98), "Орган городского Совета", font=font("times", 15), fill=INK); d.text((w - 30, 98), "Цена 2 коп.", font=font("times", 15), fill=INK, anchor="ra"); random.seed(3)
    d.text((30, 126), "Учения прошли успешно", font=font("timesbd", 34), fill=INK); d.rectangle((300, 180, w - 30, 380), fill=(120, 116, 104, 255)); d.polygon([(310, 370), (380, 260), (450, 320), (520, 240), (w - 40, 370)], fill=(74, 72, 66, 255))
    for c in range(3):
        for y in range(180 if c == 0 else 396, h - 30, 11): x = 30 + c * (w - 50) / 3; d.line((x, y, x + (w - 90) / 3 * random.uniform(.75, 1), y), fill=(70, 66, 58, 255), width=3)


def squared(d, w, h):
    for x in range(0, w, 22): d.line((x, 0, x, h), fill=(150, 172, 200, 255))
    for y in range(0, h, 22): d.line((0, y, w, y), fill=(150, 172, 200, 255))
    d.line((w - 70, 0, w - 70, h), fill=(196, 80, 80, 255), width=2); f = font("segoepr", 25)
    for i, t in enumerate(("завтра, 18:00, гаражи", "", "фонарь (зарядить!)", "батарейки", "перчатки, верёвка", "хлеб деду", "", "маме сказать, что у Лёхи")): d.text((30, 26 + i * 44), t, font=f, fill=(32, 44, 120, 255))


def form(d, w, h):
    d.text((w / 2, 46), "ЖУРНАЛ ОСМОТРА", font=font("timesbd", 36), fill=INK, anchor="mm"); d.text((w / 2, 80), "защитного сооружения № 12", font=font("times", 22), fill=INK, anchor="mm")
    for i in range(12): y = 116 + i * 36; d.line((24, y, w - 24, y), fill=INK, width=1)
    for x in (24, 130, w - 150, w - 24): d.line((x, 116, x, 116 + 11 * 36), fill=INK, width=1)
    for i, (a, b, c) in enumerate((("Дата", "Замечания", "Подпись"), ("04.03.86", "сухо", "Крылов"), ("11.06.86", "течь у входа", "Крылов"), ("02.09.87", "насос не раб.", "Крылов"), ("19.01.89", "сухо", "Крылов"), ("08.10.91", "—", "Крылов"))):
        f = font("timesbd", 19) if i == 0 else font("segoepr", 18); y = 134 + i * 36
        for x, t in ((77, a), ((130 + w - 150) / 2, b), (w - 87, c)): d.text((x, y), t, font=f, fill=INK if i == 0 else (40, 46, 120, 255), anchor="mm")


def advert(d, w, h):
    centre(d, (0, 10, w, h * .7), "ПРОДАМ\nГАРАЖ\nсухой, погреб", fit("arialbd", "сухой, погреб", w * .9, h * .24), INK)
    for i in range(9): x = i * w / 9; d.line((x, h * .74, x, h), fill=INK, width=2); d.rectangle((x + 2, h * .75, x + w / 9 - 2, h), fill=(0, 0, 0, 0)) if i in (1, 4, 5) else [d.line((x + k, h * .78, x + k, h * .96), fill=(90, 90, 90, 255), width=3) for k in (12, 22)]


def pack(name, text, sub, c1, c2, seed, size=(512, 340)):
    w, h = size; im = Image.new("RGBA", size, c1); d = ImageDraw.Draw(im); d.ellipse((-60, h * .5, w + 60, h * 1.6), fill=c2); centre(d, (0, 20, w, h * .68), text, fit("ariblk", text, w * .86, h * .42), (250, 244, 224, 255)); centre(d, (0, h * .7, w, h * .95), sub, fit("arialbd", sub, w * .8, h * .14), (250, 244, 224, 255))
    for x in range(0, w, 12): d.line((x, 0, x, 14), fill=(210, 210, 210, 255), width=5); d.line((x, h - 14, x, h), fill=(210, 210, 210, 255), width=5)
    save(age(im, seed, .1, .4), name)


# ---- handstyles: single strokes, the way a marker or a can is really used ---
STROKES = {
    "V": [[(0, 0), (.4, 1), (.95, -.12)]], "I": [[(.3, 0), (.22, 1)]], "N": [[(0, 1.05), (.1, 0), (.72, .98), (.85, -.2)]], "T": [[(-.15, .06), (.95, -.08)], [(.42, 0), (.3, 1.12)]],
    "B": [[(.1, 1.02), (.12, 0), (.75, .12), (.62, .42), (.16, .5), (.86, .66), (.7, 1), (0, 1.02)]], "O": [[(.62, .02), (.1, .2), (.05, .8), (.5, 1.02), (.9, .62), (.72, .08), (.4, -.02)]], "L": [[(.2, -.1), (.1, .98), (.95, .86)]],
    "S": [[(.86, .1), (.4, -.04), (.12, .28), (.72, .58), (.66, .96), (-.05, 1.0)]], "E": [[(.8, 0), (.12, .1), (.45, .48), (.05, .62), (.2, 1.02), (.9, .92)]], "M": [[(0, 1.05), (.14, 0), (.46, .72), (.82, -.05), (.92, 1.08)]],
    "R": [[(.08, 1.08), (.14, 0), (.8, .16), (.2, .52), (.92, 1.1)]], "K": [[(.14, -.05), (.05, 1.06)], [(.86, -.04), (.16, .55), (.95, 1.12)]],
}


def curve(points, n=26):
    p = [points[0], *points, points[-1]]; out = []
    for i in range(1, len(p) - 2):
        a, b, c, e = (np.array(q, float) for q in p[i - 1:i + 3])
        for t in np.linspace(0, 1, n, endpoint=False): out.append(tuple(.5 * (2 * b + (c - a) * t + (2 * a - 5 * b + 4 * c - e) * t * t + (3 * b - a - 3 * c + e) * t ** 3)))
    return out + [tuple(points[-1])]


def tag(name, word, colour, seed, can=True, under=True):
    """A nickname in one or two breaths; a can leaves mist and a run or two, a marker leaves neither."""
    w, h = 1024, 460; m = Image.new("L", (w, h), 0); d = ImageDraw.Draw(m); random.seed(seed); step = 700 / len(word); x = 130; runs = []
    for i, ch in enumerate(word):
        k = random.uniform(.88, 1.16) * (1.18 if i == 0 else 1); top = 118 + random.uniform(-16, 16) - i * 9
        for path in STROKES[ch]:
            pts = [(x + q[0] * step * .92 * k + (1 - q[1]) * 34, top + q[1] * 205 * k) for q in curve([(a + random.uniform(-.03, .03), b + random.uniform(-.03, .03)) for a, b in path])]
            for j, q in enumerate(pts):
                r = (15 if can else 9) * (1.12 - .34 * abs(math.sin(j / len(pts) * 3.1))) ; d.ellipse((q[0] - r, q[1] - r, q[0] + r, q[1] + r), fill=255)
            runs.append(pts[-1] if random.random() < .5 else pts[len(pts) // 2])
        x += step
    if under:
        for q in curve([(150, 392), (420, 372), (760, 366), (900, 338)], 90): r = 10 if can else 6; d.ellipse((q[0] - r, q[1] - r, q[0] + r, q[1] + r), fill=255)
    if can:
        for q in random.sample(runs, 2): l = random.randint(30, 80); d.line((q[0], q[1], q[0], q[1] + l), fill=225, width=5); d.ellipse((q[0] - 4, q[1] + l - 5, q[0] + 4, q[1] + l + 4), fill=225)
    soft = np.asarray(m.filter(ImageFilter.GaussianBlur(3.2 if can else 1.2))).astype(float); mist = np.asarray(m.filter(ImageFilter.GaussianBlur(26))).astype(float) * .3 * (np.random.default_rng(seed).random((h, w)) > .5) * can
    im = Image.new("RGBA", (w, h), (*colour, 255)); im.putalpha(Image.fromarray(np.maximum(soft * (.92 if can else .8), mist).astype("uint8"))); save(age(im, seed + 5, .34, .1).resize((768, 345), Image.LANCZOS), name)


def scratches(name, lines, seed):
    """Names and dates cut into the paint with a key."""
    w, h = 900, 620; im = Image.new("RGBA", (w, h), (0, 0, 0, 0)); d = ImageDraw.Draw(im); random.seed(seed)
    for t, x, y, s, turn in lines:
        l = Image.new("L", (760, 140), 0); ImageDraw.Draw(l).text((20, 20), t, font=font("Inkfree" if t.isascii() else "segoepr", s), fill=255); l = l.rotate(turn, Image.BICUBIC, expand=True); tone = (206, 202, 190) if random.random() < .6 else (40, 40, 46)
        ink = Image.new("RGBA", l.size, (*tone, 255)); ink.putalpha(l.point(lambda v: int(v * .8))); im.alpha_composite(ink, (x, y))
    save(age(im, seed, .45, .1), name)


def quest_arrow(name):
    """Route mark of a night game: one quick stroke of white paint."""
    m = Image.new("L", (512, 300), 0); d = ImageDraw.Draw(m)
    for path in ([(40, 170), (220, 150), (450, 140)], [(350, 60), (452, 140), (370, 235)]):
        for q in curve(path, 80): r = 15 + 3 * math.sin(q[0] * .05); d.ellipse((q[0] - r, q[1] - r, q[0] + r, q[1] + r), fill=255)
    for x, l in ((180, 60), (300, 34)): d.line((x, 150, x, 160 + l), fill=230, width=6)
    im = Image.new("RGBA", m.size, (212, 208, 196, 255)); im.putalpha(m.filter(ImageFilter.GaussianBlur(2.5)).point(lambda v: int(v * .86))); save(age(im, 91, .5, .2), name)


def shelter_sign():
    """Outside board by the rules: white, black letters, number, owner, where the keys are."""
    w, h = 1024, 850; im = Image.new("RGBA", (w, h), (226, 226, 218, 255)); d = ImageDraw.Draw(im); d.rectangle((18, 18, w - 18, h - 18), outline=INK, width=5); centre(d, (60, 50, w - 60, 250), "УБЕЖИЩЕ", fit("arialbd", "УБЕЖИЩЕ", w - 220, 190), INK)
    for i, t in enumerate(("Инв. № 0412-12", "Принадлежит: завод «Ветромаш»", "Вместимость 600 чел.", "Ключи: проходная завода,", "дежурный ЖЭУ-4, тел. 3-17-44", "Ответственный: Крылов А. П.")): d.text((90, 290 + i * 82), t, font=font("arial", 50), fill=INK)
    save(age(im, 4, .4, .6, 1), "shelter")


def roll_call():
    """The far wall of compartment 4: sixteen strokes every evening, then one more."""
    w, h = 1536, 1024; im = Image.new("RGBA", (w, h), (0, 0, 0, 0)); random.seed(12); chalk = (214, 210, 198)
    m = Image.new("L", (w, h), 0); d = ImageDraw.Draw(m); f = font("segoepr", 40)
    for row, t in enumerate(("22:00", "23:00", "0:00", "1:00", "2:00", "3:00", "4:00", "5:00")):
        y = 70 + row * 112; d.text((40, y - 6), t, font=f, fill=215); x = 230
        for k in range(17):
            if k % 5 == 4: d.line((x - 150, y + 62 + random.randint(-6, 6), x + 8, y + 8 + random.randint(-6, 6)), fill=225, width=7); x += 26
            else: d.line((x + random.randint(-4, 4), y + random.randint(-5, 6), x + random.randint(-4, 4), y + 70 + random.randint(-8, 8)), fill=225, width=7); x += 36
        d.text((980, y - 6), "= 17", font=f, fill=215)
        if row in (2, 5, 7): d.line((1000, y + 30, 1100, y + 22), fill=230, width=6); d.text((1130, y - 6), "16!", font=f, fill=225)
    im = Image.new("RGBA", (w, h), (*chalk, 255)); grain = np.random.default_rng(5).random((h, w)) > .22; im.putalpha(Image.fromarray((np.asarray(m.filter(ImageFilter.GaussianBlur(1.4))) * grain).astype("uint8"))); save(age(im, 13, .3, .1).resize((1024, 683), Image.LANCZOS), "tally")


def plan_map():
    """Evacuation plan of the shelter itself; compartment 4 is scraped off, the lower tier is an inset."""
    w, h = 1536, 1040; im = Image.new("RGBA", (w, h), (222, 214, 186, 255)); d = ImageDraw.Draw(im); d.rectangle((24, 24, w - 24, h - 24), outline=INK, width=4); centre(d, (60, 30, w - 60, 110), "ПЛАН УБЕЖИЩА № 12", font("arialbd", 52), INK)
    # Drawn from the level itself: metres along z go left to right, x goes down the sheet.
    X = lambda z: 100 + (46 - z) * 22.4; Y = lambda x: 640 + x * 20
    def room(x0, x1, z0, z1, text, size=20, dx=0, dy=0): d.rectangle((X(z1) + dx, Y(x0) + dy, X(z0) + dx, Y(x1) + dy), outline=INK, width=5); centre(d, (X(z1) + dx, Y(x0) + dy, X(z0) + dx, Y(x1) + dy), text, font("arialbd", size), INK)
    room(-1.8, 1.8, 34, 42, "ВХОД"); room(-3, 3, 28, 34, "ТАМБУР-\nШЛЮЗ", 18); room(-1.8, 1.8, 14, 28, "КОРИДОР", 22); room(-4.5, 4.5, 5, 14, "ОТСЕК № 2\nСКЛАД", 22); room(-4.5, 4.5, -5, 5, "ОТСЕК № 3", 22); room(-1, 5.4, -11.2, -6.4, "ДЭС", 22)
    room(3.2, 7.2, 23.9, 33, "ФВК", 22); room(1.8, 6.4, 19.2, 23.7, "МЕД-\nПУНКТ", 17); room(1.8, 6.4, 14.2, 19, "ПУНКТ\nУПР.", 17); room(-6.6, -1.8, 18.9, 23.6, "САН-\nУЗЕЛ", 17); d.rectangle((X(44), Y(3.8), X(33), Y(4.8)), outline=INK, width=4)
    room(-19.6, -9.7, 22.3, 32.5, "ОТСЕК № 1\nУЧЕБНЫЙ КЛАСС", 20); room(-19.6, -9.7, 11.1, 22.1, "ОТСЕК № 5\nСПАЛЬНЫЙ", 20); room(-19.6, -9.7, 0.9, 10.9, "ОТСЕК № 6", 20); room(-9.6, -7.4, 1, 33.5, "ЗАПАДНАЯ ГАЛЕРЕЯ", 20); room(-7.2, -4.7, .9, 5.7, "НАСОС-\nНАЯ", 14)
    room(4.6, 13.4, 5, 13, "СТОЛОВАЯ", 20); room(13.5, 18.2, 5, 9.6, "КЛАДО-\nВАЯ", 16); room(6.5, 11.6, 14.2, 19, "РАДИО-\nУЗЕЛ", 17)
    for z in (32.7, 9.5): d.rectangle((X(z + .6), Y(-7.3), X(z - .6), Y(-3 if z > 20 else -4.5)), outline=INK, width=4)
    d.rectangle((X(14.1), Y(8.4), X(13.1), Y(9.6)), outline=INK, width=4)
    d.rectangle((X(1), Y(-9.4), X(-6), Y(-7.6)), outline=INK, width=4); [d.line((X(1 - k * .7), Y(-9.4), X(1 - k * .7), Y(-7.6)), fill=INK, width=2) for k in range(10)]
    room(-6.8, -1.8, 23.9, 27.8, "№ 4", 20); random.seed(9)
    for _ in range(100): x = random.uniform(X(27.9), X(24.2)); y = random.uniform(Y(-6.9), Y(-2.1)); d.line((x, y, x + random.uniform(-20, 20), y + random.uniform(-20, 20)), fill=(206, 196, 166, 255), width=random.randint(5, 12))
    # Lower tier: somebody wrote over it in red.
    room(-19.6, -9.7, -17, -7, "ОТСЕК № 7", 18); room(-9.6, -7.4, -20, -6, "НИЖНИЙ ЯРУС", 17); room(-7.2, -1.6, -16.5, -10.7, "ГАРДЕ-\nРОБ", 16)
    red = (178, 40, 30, 255); hand = font("segoeprb", 44); layer = Image.new("RGBA", (360, 90), (0, 0, 0, 0)); ImageDraw.Draw(layer).text((10, 0), "ЗАТОПЛЕН", font=hand, fill=red); layer = layer.rotate(9, expand=True, resample=Image.BICUBIC); im.alpha_composite(layer, (int(X(-8)) - 60, int(Y(-22)) - 10))
    for a, b in (((-3, 0), (31, 0)), ((31, 0), (38, 0)), ((26.2, 0), (26.2, 4.3)), ((26.2, 4.3), (43.5, 4.3)), ((3, -8.5), (32.7, -8.5)), ((32.7, -8.5), (32.7, -1)), ((9.5, -8.5), (9.5, 9)), ((9.5, 9), (17, 9))): d.line((X(a[0]), Y(a[1]), X(b[0]), Y(b[1])), fill=red, width=5)
    for z, x in ((44.2, 4.3), (39, 0)): d.polygon([(X(z) - 22, Y(x)), (X(z) + 8, Y(x) - 14), (X(z) + 8, Y(x) + 14)], fill=red)
    im.alpha_composite(Image.new("RGBA", (1, 1)), (0, 0)); d.text((100, 900), "— пути выхода. Аварийный выход — через ФВК,\nгалерея 10 м, лаз", font=font("arial", 26), fill=INK); d.text((100, 976), "Составил: Крылов А. П.   1984 г.", font=font("arial", 22), fill=INK); a = age(im, 77, .1, .5); arr = np.asarray(a).astype(float); arr[:, w // 2 - 2:w // 2 + 2, :3] *= .75; arr[h // 2 - 2:h // 2 + 2, :, :3] *= .75; save(Image.fromarray(arr.astype("uint8")), "map")


def p_vent(d, im):
    for i in range(3): x = 180 + i * 130; d.rectangle((x - 44, 360, x + 44, 620), fill=(214, 170, 40, 255), outline=INK, width=4); [d.line((x - 44, y, x + 44, y), fill=INK, width=3) for y in (440, 530)]; d.line((x, 360, x, 290), fill=INK, width=12)
    d.line((180, 290, 640, 290), fill=INK, width=14); d.line((640, 290, 640, 420), fill=INK, width=14); d.ellipse((560, 410, 720, 570), fill=(150, 154, 148, 255), outline=INK, width=5); d.line((640, 490, 700, 600), fill=RED, width=10); d.ellipse((688, 588, 716, 616), fill=RED); d.arc((540, 390, 740, 590), 30, 160, fill=RED, width=7)
    for x, t in ((310, "Поглотители"), (640, "ЭРВ")): d.text((x, 690), t, font=font("arialbd", 28), fill=INK, anchor="mm")


def form_empty(d, w, h):
    d.text((w / 2, 46), "СПИСОК УКРЫВАЕМЫХ", font=font("timesbd", 32), fill=INK, anchor="mm"); d.text((w / 2, 80), "отсек № ____", font=font("times", 22), fill=INK, anchor="mm")
    for i in range(17): y = 112 + i * 36; d.line((24, y, w - 24, y), fill=INK, width=1); d.text((44, y + 18), str(i + 1), font=font("times", 18), fill=INK, anchor="mm") if i < 16 else None
    for x in (24, 68, w - 170, w - 24): d.line((x, 112, x, 112 + 16 * 36), fill=INK, width=1)


if __name__ == "__main__":
    W, K = (232, 228, 212, 255), (26, 26, 24, 255)
    shelter_sign(); roll_call(); plan_map(); quest_arrow("m_arrow")
    G = (222, 222, 212, 255)
    for i, (n, t, size) in enumerate((("n_exit", "АВАРИЙНЫЙ ВЫХОД", (1024, 170)), ("n_fvk", "ФВК", (420, 200)), ("n_med", "МЕДПУНКТ", (640, 170)), ("n_hq", "ПУНКТ УПРАВЛЕНИЯ", (1024, 170)), ("n_wc", "САНУЗЕЛ", (640, 170)), ("n_des", "ДЭС", (420, 200)), ("bunks", "ОТСЕК № 3", (768, 180)), ("storage", "ОТСЕК № 2 · СКЛАД", (1024, 170)), ("corridor", "К ОТСЕКАМ", (640, 150)), ("entry", "ТАМБУР-ШЛЮЗ", (768, 160)))): plate(n, t, size, G, K, K, 100 + i)
    plate("danger", "НЕ ВКЛЮЧАТЬ\nРАБОТАЮТ ЛЮДИ", (640, 330), W, (180, 30, 24, 255), (180, 30, 24, 255), 8)
    tag("t_vint", "VINT", (26, 26, 30), 41); tag("t_bolt", "BOLT", (28, 40, 96), 42, False); tag("t_soen", "SOEN", (122, 126, 128), 43); tag("t_mrk", "MRK", (24, 24, 26), 44, False, False)
    scratches("scratch", (("Серый 14.07.09", 20, 10, 46, 2), ("Макс Костян 2013", 180, 150, 38, -3), ("были тут 2.05.11", 40, 270, 40, 1), ("ANYA", 560, 330, 58, 5), ("Ден 18.10.21", 300, 440, 42, -2)), 45)
    stencil("n_4", "4", (260, 300), (34, 34, 32), 46, .5, "arialbd")
    arrow("arrow_exit", "ВЫХОД", True, 13); arrow("arrow_exit_r", "ВЫХОД", False, 33); arrow("arrow_staff", "В ШТАБ ОПОВЕЩЕНИЯ", False, 14); arrow("arrow_seats", "НА ПОСАДКУ", True, 15)
    stencil("st_smoke", "НЕ КУРИТЬ", (1024, 190), (150, 26, 20), 16); stencil("st_water", "ВОДА ПИТЬЕВАЯ", (1024, 160), (214, 212, 200), 17); stencil("st_fvu", "ФВУ", (420, 220), (30, 30, 28), 18); stencil("st_hydrant", "ПК-4", (420, 200), (166, 30, 22), 19); stencil("st_p6", "Р6", (260, 200), (34, 34, 32), 20); stencil("st_p7", "Р7", (260, 200), (34, 34, 32), 21); stencil("st_fill", "ЗАПОЛНЯТЬ ПО 50 ЧЕЛ.", (1024, 130), (34, 34, 32), 22); stencil("st_crate", "ГП-5  24 шт.", (640, 120), (28, 26, 22), 23, .5); stencil("st_crate2", "НЕ КАНТОВАТЬ", (640, 110), (28, 26, 22), 24, .5); 
    poster("p_vent", "ФИЛЬТРОВЕНТИЛЯЦИЯ\nПОРЯДОК ПУСКА", p_vent, ("Открой клапан, поверни штурвал", "Нет тока — крути рукоятку,\n40 оборотов в минуту", "Меняйся каждые 15 минут"), 55, (58, 92, 62, 255))
    poster("p_mask", "ПРОТИВОГАЗ ГП-5\nКАК НАДЕТЬ", p_mask, ("Задержи дыхание, закрой глаза", "Надень шлем-маску\nснизу вверх, без складок", "Сделай резкий выдох"), 50); poster("p_siren", "СИГНАЛ\n«ВНИМАНИЕ ВСЕМ!»", p_siren, ("Включи радио, слушай штаб ГО", "Выключи свет, газ и воду", "Возьми документы и воду,\nиди в убежище"), 51, (44, 84, 128, 255)); poster("p_shelter", "УСТРОЙСТВО\nУБЕЖИЩА", p_shelter, ("Вход с защитными дверями", "Фильтры чистят воздух", "Отсеки для людей,\nпо 50 человек"), 52, (58, 92, 62, 255)); poster("p_rules", "ПРАВИЛА ПОВЕДЕНИЯ\nВ УБЕЖИЩЕ", p_rules, (), 53); poster("p_aid", "ПЕРВАЯ ПОМОЩЬ", p_aid, ("Успокой человека", "Останови кровь, укрой", "Позови санитара отсека"), 54)
    paper("news", (640, 860), news, (206, 194, 160, 255), 60); paper("note_list", (420, 460), squared, (236, 234, 224, 255), 61, .3); paper("roll", (560, 740), form_empty, (214, 204, 176, 255), 65); paper("form", (560, 740), form, (214, 204, 176, 255), 62); paper("advert", (420, 460), advert, (232, 230, 222, 255), 63, .35); paper("blank", (420, 560), lambda d, w, h: [d.line((40, 60 + i * 26, w - 40 - 60 * (i % 3 == 2), 60 + i * 26), fill=(110, 104, 92, 255), width=4) for i in range(17)], (210, 200, 172, 255), 64)
    pack("pack_chips", "ХРУСТЬ", "сухарики со вкусом бекона", (150, 34, 26, 255), (206, 150, 40, 255), 70); pack("pack_seeds", "СЕМЕЧКИ", "жареные · Ветрогорск", (34, 60, 34, 255), (196, 160, 40, 255), 71); pack("can_volt", "ВОЛЬТ", "энергетик", (16, 24, 40, 255), (40, 160, 90, 255), 72, (512, 256)); pack("pack_noodle", "ЛАПША", "быстрая · острая", (190, 120, 24, 255), (170, 40, 24, 255), 73)
    for i, n in enumerate((14, 17, 21, 22)): stencil(f"garage_{n}", str(n), (256, 200), (214, 210, 196), 80 + i, .4, "arialbd")
