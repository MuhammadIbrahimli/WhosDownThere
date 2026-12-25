"""Signs, chalk, posters and the filmstrip of the western, eastern and lower rooms. All texts are fictional.
Usage: python make_wing.py <assets/decals>"""
import sys, math, random
import numpy as np
from PIL import Image, ImageDraw, ImageFilter
import make_decals as m
from make_decals import font, centre, fit, save, age, plate, arrow, stencil, paper, scratches, INK
G, K = (222, 222, 212, 255), (26, 26, 24, 255)


def chalkboard():
    w, h = 1536, 680; im = Image.new("RGBA", (w, h), (28, 46, 38, 255)); dust = m.cloud(w, h, (3, 7, 20), 4)[..., None]; a = np.asarray(im).astype(float); a[..., :3] = a[..., :3] * (.8 + .3 * dust) + 26 * dust ** 3; im = Image.fromarray(a.clip(0, 255).astype("uint8")); c = Image.new("L", (w, h), 0); d = ImageDraw.Draw(c); f = lambda s: font("segoepr", s)
    d.text((60, 34), "18 октября", font=f(46), fill=190); d.text((430, 26), "Тема: Правила заполнения убежища", font=f(56), fill=225)
    for i, t in enumerate(("1. Вход — по одному, дежурный считает", "2. Места — по списку", "3. Перекличка каждый час", "4. Выход — по одному, дежурный считает")): d.text((80, 140 + i * 78), t, font=f(46), fill=205)
    d.text((1120, 170), "Вошло  16", font=f(56), fill=220); d.text((1120, 260), "Вышло 17", font=f(56), fill=225); d.line((1120, 356, 1430, 348), fill=230, width=6); d.text((1160, 370), "= ?", font=f(80), fill=235); d.ellipse((1100, 250, 1460, 352), outline=200, width=5)
    d.text((80, 500), "Дз: стр. 41–47, выучить сигналы", font=f(40), fill=130); grain = np.random.default_rng(3).random((h, w)) > .28; c = Image.fromarray((np.asarray(c.filter(ImageFilter.GaussianBlur(1.2))) * grain).astype("uint8")); im.paste((222, 220, 208, 255), (0, 0), c); save(age(im, 5, .12, .3), "chalkboard")


def gym_poster(name, title, sub, seed, c1, c2):
    w, h = 620, 860; im = Image.new("RGBA", (w, h), c1); d = ImageDraw.Draw(im); d.rectangle((0, h * .72, w, h), fill=c2)
    # An anonymous strongman in silhouette: a poster anybody could print.
    cx = w / 2; body = (24, 20, 22, 255); d.ellipse((cx - 46, 170, cx + 46, 280), fill=body); d.polygon([(cx - 150, 320), (cx + 150, 320), (cx + 80, 610), (cx - 80, 610)], fill=body)
    for s in (-1, 1): d.line((cx + s * 130, 340, cx + s * 220, 250, ), fill=body, width=64); d.line((cx + s * 220, 260, cx + s * 175, 130), fill=body, width=50)
    d.line((40, 130, w - 40, 130), fill=body, width=16); [d.rectangle((x - 16, 50, x + 16, 210), fill=body) for x in (60, 98, w - 60, w - 98)]
    centre(d, (20, 630, w - 20, 740), title, fit("arialbd", title, w - 60, 96), (240, 232, 214, 255)); centre(d, (20, 745, w - 20, 840), sub, fit("arial", sub, w - 80, 60), (240, 232, 214, 255)); save(age(im, seed, .22, .5), name)


def menu(d, w, h):
    d.text((w / 2, 50), "РАСКЛАДКА НА УЧЕНИЯ", font=font("timesbd", 34), fill=INK, anchor="mm"); d.text((w / 2, 92), "18–20 октября, 16 чел.", font=font("times", 26), fill=INK, anchor="mm")
    for i, (a, b) in enumerate((("Каша гречневая", "16"), ("Тушёнка, банок", "8"), ("Хлеб, буханок", "6"), ("Чай, кружек", "16"), ("Сахар, кусков", "64"))): y = 150 + i * 56; d.text((40, y), a, font=font("times", 30), fill=INK); d.text((w - 60, y), b, font=font("times", 30), fill=INK, anchor="ra"); d.line((40, y + 42, w - 40, y + 42), fill=INK, width=1)
    f = font("segoeprb", 34); d.text((60, 470), "по факту съедено 17", font=f, fill=(40, 50, 130, 255)); d.text((60, 530), "и миска стоит немытая", font=f, fill=(40, 50, 130, 255)); d.text((60, 640), "Повар Лукина", font=font("segoepr", 30), fill=(40, 50, 130, 255))


def hooks():
    w, h = 2048, 80; im = Image.new("RGBA", (w, h), (0, 0, 0, 0)); d = ImageDraw.Draw(im); f = font("arialbd", 44)
    for i in range(17): d.text((w * (.03 + i * .0588), h / 2), str(i + 1), font=f, fill=(206, 200, 182, 255), anchor="mm")
    save(age(im, 21, .4, .5), "hooks")


def board():
    """Time board of the plant: a hook and a number for everyone on the shift."""
    w, h = 1024, 660; im = Image.new("RGBA", (w, h), (74, 58, 40, 255)); d = ImageDraw.Draw(im); [d.line((0, y, w, y + 6), fill=(58, 44, 30, 255), width=3) for y in range(20, h, 46)]; d.rectangle((10, 10, w - 10, h - 10), outline=(36, 27, 18, 255), width=14); d.rectangle((60, 36, w - 60, 130), fill=G); centre(d, (60, 36, w - 60, 130), "УХОДЯ, ПОВЕСЬ ЖЕТОН", font("arialbd", 56), K)
    for i in range(17): x = 100 + (i % 6) * 165; y = 170 + (i // 6) * 160; d.text((x, y), str(i + 1), font=font("arialbd", 34), fill=(226, 220, 200, 255), anchor="mm"); d.ellipse((x - 7, y + 24, x + 7, y + 38), fill=(20, 18, 16, 255))
    save(age(im, 30, .06, .5), "board")


def tag():
    s = 256; im = Image.new("RGBA", (s, s), (0, 0, 0, 0)); d = ImageDraw.Draw(im); d.ellipse((6, 6, s - 6, s - 6), fill=(134, 104, 52, 255), outline=(70, 52, 24, 255), width=8); d.ellipse((s / 2 - 16, 24, s / 2 + 16, 56), fill=(12, 11, 10, 255)); d.text((s / 2, 150), "17", font=font("arialbd", 110), fill=(48, 34, 16, 255), anchor="mm"); d.text((s / 2, 222), "ВЕТРОМАШ", font=font("arialbd", 20), fill=(48, 34, 16, 255), anchor="mm"); save(age(im, 31, .03, .6), "tag17")


def man(d, x, y, s, fill, step=0, face=None):
    d.ellipse((x - .13 * s, y - s, x + .13 * s, y - .72 * s), fill=fill); d.rounded_rectangle((x - .2 * s, y - .7 * s, x + .2 * s, y - .28 * s), .08 * s, fill=fill)
    for k in (-1, 1): d.line((x + k * .09 * s, y - .32 * s, x + k * (.09 + step) * s, y), fill=fill, width=max(2, int(.12 * s))); d.line((x + k * .19 * s, y - .64 * s, x + k * (.24 + step * .5) * s, y - .34 * s), fill=fill, width=max(2, int(.08 * s)))
    if face: d.ellipse((x - .1 * s, y - .97 * s, x + .1 * s, y - .75 * s), fill=face)


def slides():
    """Eight frames of a teaching filmstrip that goes wrong at the sixth."""
    w, h = 1024, 768; sky, floor = (196, 176, 132, 255), (120, 100, 72, 255); dark, red, skin = (52, 44, 38, 255), (150, 56, 38, 255), (214, 182, 142, 255)
    def frame(n, draw, text, tone=sky, low=floor):
        im = Image.new("RGBA", (w, h), tone); d = ImageDraw.Draw(im); d.rectangle((0, 440, w, 590), fill=low); draw(d); d.rectangle((0, 590, w, h), fill=(236, 224, 192, 255)); centre(d, (40, 596, w - 40, h - 14), text, fit("arialbd", text, w - 120, 110), (40, 34, 30, 255)); d.text((w - 46, h - 40), str(n), font=font("arialbd", 26), fill=(120, 100, 72, 255), anchor="mm")
        a = np.asarray(im.convert("RGB")).astype(float); g = m.cloud(w, h, (3, 6, 90), 50 + n)[..., None]; yy, xx = np.mgrid[0:h, 0:w]; v = 1 - .55 * (((xx - w / 2) / w * 1.5) ** 2 + ((yy - h / 2) / h * 1.5) ** 2)[..., None]; a = a * (.84 + .28 * g) * v * np.array([1.05, .96, .8]); r = np.random.default_rng(n)
        for _ in range(9): x = r.integers(0, w); a[:, x:x + 1] += r.uniform(20, 70)
        for _ in range(40): x, y, k = r.integers(0, w - 8), r.integers(0, h - 8), r.integers(1, 6); a[y:y + k, x:x + k] *= .3
        Image.fromarray(a.clip(0, 255).astype("uint8")).save(f"{m.OUT}/slide_{n}.png")
    door = lambda d, x: (d.rectangle((x, 130, x + 240, 520), fill=(88, 92, 84, 255), outline=dark, width=8), d.rectangle((x + 40, 180, x + 200, 520), fill=(28, 26, 24, 255)))
    def one(d): d.rectangle((0, 0, w, 590), fill=(70, 90, 84, 255)); d.rectangle((90, 70, w - 90, 520), outline=(230, 214, 176, 255), width=6); centre(d, (110, 90, w - 110, 400), "ПОРЯДОК\nЗАПОЛНЕНИЯ\nУБЕЖИЩА", font("arialbd", 82), (238, 224, 186, 255)); d.text((w / 2, 460), "учебный диафильм", font=font("arial", 36), fill=(238, 224, 186, 255), anchor="mm")
    def two(d): door(d, 740); [man(d, 120 + i * 130, 540 - 6 * (i % 2), 250, [red, (64, 84, 92, 255), dark][i % 3], .1, skin) for i in range(5)]
    def three(d): door(d, 700); man(d, 640, 545, 290, dark, .02, skin); d.rectangle((690, 360, 740, 430), fill=(236, 224, 192, 255)); [man(d, 90 + i * 120, 545, 230, [(64, 84, 92, 255), red][i % 2], .08, skin) for i in range(4)]
    def four(d):
        for i in range(3):
            x = 90 + i * 300
            for y in (250, 420): d.rectangle((x, y, x + 240, y + 16), fill=(104, 72, 44, 255)); d.rounded_rectangle((x + 14, y - 44, x + 200, y), 20, fill=[(64, 84, 92, 255), red, dark][(i + y) % 3]); d.ellipse((x + 180, y - 56, x + 232, y - 4), fill=skin)
            [d.rectangle((x + k, 170, x + k + 10, 560), fill=dark) for k in (0, 230)]
    def five(d): [man(d, 70 + (i % 8) * 126, 360 + 190 * (i // 8), 170, [(64, 84, 92, 255), red, dark][i % 3], .02, skin) for i in range(16)]
    def six(d): d.rectangle((0, 0, w, 590), fill=(10, 9, 9, 255)); d.text((w / 2, 300), "17", font=font("arialbd", 210), fill=(44, 38, 32, 255), anchor="mm")
    def seven(d): [man(d, 60 + (i % 9) * 113, 360 + 190 * (i // 9), 165, [(64, 84, 92, 255), red, dark][i % 3] if i != 12 else (12, 10, 10, 255), .02, skin if i != 12 else None) for i in range(17)]
    def eight(d):
        # The benches of this very room, seen from the screen.
        d.rectangle((0, 0, w, 590), fill=(46, 54, 56, 255)); d.polygon([(0, 590), (w, 590), (800, 300), (224, 300)], fill=(66, 60, 52, 255)); d.rectangle((224, 80, 800, 300), fill=(62, 74, 78, 255)); d.rectangle((560, 130, 650, 300), fill=(8, 8, 8, 255))
        for i, (y, a) in enumerate(((340, .5), (420, .75), (530, 1.1))): d.rectangle((512 - 330 * a, y, 512 + 330 * a, y + 14 * a), fill=(112, 84, 56, 255)); [d.rectangle((512 + k * 300 * a, y, 512 + k * 300 * a + 8, y + 50 * a), fill=(40, 36, 32, 255)) for k in (-1, 1)]
        d.ellipse((398, 232, 438, 282), fill=(10, 9, 9, 255)); d.rounded_rectangle((382, 280, 454, 345), 16, fill=(10, 9, 9, 255))
    for n, (f, t) in enumerate(((one, "Ветрогорск, 1974"), (two, "По сигналу иди в убежище. Не беги."), (three, "Дежурный считает каждого, кто вошёл."), (four, "Займи место, которое тебе указали."), (five, "Каждый час дежурный проводит перекличку."), (six, "Если отозвалось больше, чем вошло, —"), (seven, "— пересчитай ещё раз."), (eight, "Не оборачивайся.")), 1): frame(n, f, t)
    print("slides")


def cookie():
    """Beam of a cheap torch: hot spot, reflector rings, a soft uneven rim."""
    s = 512; yy, xx = np.mgrid[0:s, 0:s] / (s - 1) * 2 - 1; r = np.hypot(xx, yy); a = np.arctan2(yy, xx); v = .34 * np.exp(-(r / .24) ** 2) + .5 * (1 / (1 + np.exp((r - .7) * 9.5))) * (.86 + .025 * np.cos(r * 40 + .9 * np.sin(a * 3)) * np.exp(-((r - .5) / .3) ** 2)); v *= .93 + .1 * m.cloud(s, s, (3, 8), 6); v *= np.clip((.985 - r) / .12, 0, 1)
    Image.fromarray((np.clip(v, 0, 1) ** .45 * 255).astype("uint8")).convert("RGB").save(f"{m.OUT}/beam.png"); print("beam")



def photo():
    """The crew before the shift: sixteen faces and one that moved."""
    w, h = 900, 620; rng = random.Random(4); im = Image.new("L", (w, h), 128); d = ImageDraw.Draw(im); d.rectangle((0, 0, w, 330), fill=150); d.rectangle((300, 70, 600, 330), fill=36); d.rectangle((280, 50, 620, 78), fill=112); d.rectangle((0, 330, w, h), fill=104)
    def person(x, y, s, moved=False):
        coat = rng.randint(38, 74); face = rng.randint(176, 206); lay = Image.new("L", (w, h), 0); val = Image.new("L", (w, h), 0); a, b = ImageDraw.Draw(lay), ImageDraw.Draw(val)
        for box, r, v in (((x - .36 * s, y - .02 * s, x + .36 * s, y + 1.5 * s), .2 * s, coat), ((x - .1 * s, y - .16 * s, x + .1 * s, y + .06 * s), .05 * s, face - 25), ((x - .15 * s, y - .5 * s, x + .15 * s, y - .06 * s), .14 * s, face), ((x - .18 * s, y - .56 * s, x + .18 * s, y - .38 * s), .08 * s, coat - 10)): a.rounded_rectangle(box, r, fill=255); b.rounded_rectangle(box, r, fill=v)
        for k in (-1, 1): b.ellipse((x + k * .062 * s - .022 * s, y - .34 * s, x + k * .062 * s + .022 * s, y - .3 * s), fill=60)
        b.line((x - .04 * s, y - .16 * s, x + .04 * s, y - .16 * s), fill=110, width=2)
        if moved:
            for k in range(-9, 10): im.paste(val.transform((w, h), Image.AFFINE, (1, 0, k * 2.4, 0, 1, 0)), (0, 0), lay.transform((w, h), Image.AFFINE, (1, 0, k * 2.4, 0, 1, 0)).point(lambda v: v * 24 // 255))
        else: im.paste(val, (0, 0), lay)
    for i in range(6): person(190 + i * 104, 250 + rng.randint(-6, 6), 118)
    for i in range(6): person(140 + i * 124, 340 + rng.randint(-6, 6), 128, i == 5)
    for i in range(5): person(200 + i * 126, 440 + rng.randint(-5, 5), 134)
    im = im.filter(ImageFilter.GaussianBlur(1.6)); a = np.asarray(im).astype(float) + np.random.default_rng(6).normal(0, 9, (h, w)); a = np.stack([a * 1.0, a * .9, a * .72], -1).clip(0, 255); page = Image.new("RGBA", (w + 70, h + 110), (214, 204, 176, 255)); page.paste(Image.fromarray(a.astype("uint8")), (35, 35)); ImageDraw.Draw(page).text((60, h + 48), "Бригада, нижний ярус. Ноябрь 1962", font=font("segoepr", 34), fill=(40, 44, 90, 255)); save(age(page, 61, .16, .5), "photo")


photo(); m.plan_map(); m.shelter_sign(); chalkboard(); hooks(); board(); tag(); slides(); cookie()
for i, (n, t, s) in enumerate((("n_west", "ОТСЕКИ № 1, 5, 6", (900, 170)), ("arrow_west", "ОТСЕКИ № 1, 5, 6", (900, 170)), ("arrow_east", "СТОЛОВАЯ · РАДИОУЗЕЛ", (1024, 160)), ("n_class", "ОТСЕК № 1", (768, 180)), ("n_5", "ОТСЕК № 5", (768, 180)), ("n_6", "ОТСЕК № 6", (768, 180)), ("n_7", "ОТСЕК № 7", (768, 180)), ("n_pump", "НАСОСНАЯ", (640, 170)), ("n_store", "КЛАДОВАЯ", (640, 170)), ("n_radio", "РАДИОУЗЕЛ", (640, 170)), ("n_cloak", "ГАРДЕРОБ", (640, 170)))): plate(n, t, s, G, K, K, 200 + i)
arrow("arrow_down", "НИЖНИЙ ЯРУС", True, 230)
D, L = (34, 34, 32), (196, 190, 172)
stencil("st_class", "ЗНАЙ СИГНАЛЫ ОПОВЕЩЕНИЯ", (1400, 170), D, 231); stencil("st_quiet", "ПОСЛЕ ОТБОЯ НЕ ХОДИТЬ", (1300, 170), D, 232); stencil("st_drain", "СТОК НИЖНЕГО ЯРУСА", (1100, 170), D, 233); stencil("st_bread", "ПОЕЛ — УБЕРИ ЗА СОБОЙ", (1300, 170), D, 234); stencil("st_ration", "НЗ. БЕЗ ПРИКАЗА НЕ БРАТЬ", (1300, 170), (150, 26, 20), 235); stencil("st_signal", "ВНИМАНИЕ ВСЕМ", (900, 170), (150, 26, 20), 236); stencil("st_level2", "НИЖНИЙ ЯРУС", (800, 170), L, 237); stencil("st_builders", "ПОСТРОЕНО БРИГАДОЙ № 3.  1962", (1500, 170), L, 238)
scratches("scratch_low", (("я тут", 60, 40, 84, 3), ("я тут", 420, 180, 60, -4), ("откройте", 90, 300, 90, 2)), 240); scratches("tally_small", (("IIII  IIII  IIII  IIII", 20, 40, 90, 1), ("Света и Юра 86", 80, 260, 54, -2)), 241)
gym_poster("poster_gym", "ЖМИ ДО КОНЦА", "зал «Подвал», 1994", 242, (206, 160, 60, 255), (140, 36, 28, 255)); gym_poster("poster_gym2", "БЕЗ ЖЕЛЕЗА НИКУДА", "первенство района", 243, (116, 140, 150, 255), (40, 52, 70, 255))
paper("menu", (560, 740), menu, (222, 214, 190, 255), 244)
