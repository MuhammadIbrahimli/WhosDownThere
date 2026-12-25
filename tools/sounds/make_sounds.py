"""Synthesises ambience, footsteps and small foley. Usage: python make_sounds.py <assets/sfx>"""
import sys, numpy as np
from scipy.signal import butter, sosfilt, sosfiltfilt
from scipy.io import wavfile
SR = 32000; OUT = sys.argv[1]; R = np.random.default_rng(12)
band = lambda x, lo, hi, o=2: sosfilt(butter(o, [lo, hi], "band", fs=SR, output="sos"), x)
low = lambda x, f, o=2: sosfilt(butter(o, f, "low", fs=SR, output="sos"), x)
high = lambda x, f, o=2: sosfilt(butter(o, f, "high", fs=SR, output="sos"), x)
noise = lambda s: R.standard_normal(int(s * SR))
t = lambda s: np.arange(int(s * SR)) / SR


def save(name, x, peak=.6, fade=True):
    x = x - x.mean()
    if fade: n = min(len(x) // 8, 400); x[:40] *= np.linspace(0, 1, 40); x[-n:] *= np.linspace(1, 0, n)
    x = x / np.abs(x).max() * peak; wavfile.write(f"{OUT}/{name}.wav", SR, (x * 32767).astype("int16")); print(name, round(len(x) / SR, 2))


def loop(x, s):
    """Crossfades the tail into the head for a seamless loop of s seconds."""
    n = int(s * SR); k = len(x) - n; w = np.linspace(0, 1, k); y = x[:n].copy(); y[:k] = y[:k] * np.sqrt(w) + x[n:] * np.sqrt(1 - w); return y


def wander(s, period, lo, hi):
    k = max(4, int(s / period)); p = R.uniform(lo, hi, k + 1); p[-1] = p[0]; x = np.linspace(0, k, int(s * SR)); i = np.minimum(x.astype(int), k - 1); f = x - i; f = f * f * (3 - 2 * f); return p[i] * (1 - f) + p[i + 1] * f


def thump(s, f0, f1, decay):
    q = t(s); return np.sin(2 * np.pi * np.cumsum(f1 + (f0 - f1) * np.exp(-q * 45)) / SR) * np.exp(-q / decay)


def put(x, y, at, g=1.):
    i = int(at * SR); n = min(len(y), len(x) - i); x[i:i + n] += y[:n] * g


def grit(s, count, lo, hi, width=.0015):
    x = np.zeros(int(s * SR))
    for _ in range(count): d = R.uniform(.4, 2.5) * width; put(x, noise(d * 6) * np.exp(-t(d * 6) / d), R.uniform(0, s * .8), R.uniform(.1, 1) ** 2)
    return band(x, lo, hi)


def step(kind):
    x = np.zeros(int(.42 * SR)); toe = R.uniform(.07, .1)
    for at, g in ((0, 1.), (toe, .55)):
        n = noise(.16) * np.exp(-t(.16) / R.uniform(.016, .026)) * np.minimum(1, t(.16) / .004)
        if kind == "concrete": put(x, thump(.16, 150, R.uniform(62, 78), .022), at, .8 * g); put(x, band(n, 180, 1500), at, 1.1 * g); put(x, band(n, 1500, 3600), at, .07 * g)
        if kind == "wood": put(x, thump(.3, 190, R.uniform(92, 118), .05), at, 1.1 * g); put(x, thump(.2, 420, R.uniform(230, 290), .028), at, .4 * g); put(x, band(n, 250, 2200), at, .5 * g)
        if kind == "snow": put(x, thump(.14, 110, 55, .02), at, .5 * g); put(x, band(n, 150, 900), at, .5 * g)
        if kind == "wet": put(x, thump(.14, 140, 66, .02), at, .6 * g); put(x, band(n, 200, 1700), at, .8 * g)
    if kind == "concrete": put(x, grit(.24, 22, 900, 3800), .02, .2)
    if kind == "wood":
        q = t(.2); put(x, band(np.sign(np.sin(2 * np.pi * np.cumsum(R.uniform(260, 330) + 60 * np.sin(q * 21)) / SR)) * np.sin(np.pi * q / .2) ** 2, 400, 2600), .1, R.uniform(.02, .11))
    if kind == "snow": g = grit(.26, 190, 1100, 7500, .0022); put(x, g * np.sin(np.pi * np.linspace(.12, 1, len(g))), .0, 1.1)
    if kind == "wet":
        put(x, high(noise(.2) * np.exp(-t(.2) / .045), 1800) * .28, .02)
        for _ in range(5): q = t(.03); f = R.uniform(700, 2100); put(x, np.sin(2 * np.pi * (f * q + 6000 * q * q)) * np.exp(-q / .008), R.uniform(.03, .22), .14)
    return low(x, 6500 if kind == "snow" else 4200)


def creep(kind):
    """A crouched step: the sole is rolled down, no heel strike, a little dust under it."""
    s = R.uniform(.34, .42); q = np.linspace(0, 1, int(s * SR)); x = np.zeros(int(.5 * SR)); roll = np.sin(np.pi * q) ** 1.6
    if kind == "snow": put(x, grit(s, 120, 700, 3600, .003) * roll, 0, 1.); return low(x, 3800)
    put(x, band(noise(s), 160, 720, 1)[:len(q)] * roll, 0, .5); put(x, thump(.12, 90, 58, .03), .1, .25); g = grit(s, 16, 700, 2600, .002); put(x, g * roll[:len(g)], 0, .35); return low(x, 2600)


def ring(freqs, s, decay):
    """Struck metal: a few inharmonic partials dying at their own pace."""
    q = t(s); return sum(np.sin(2 * np.pi * f * R.uniform(.985, 1.015) * q + R.uniform(0, 6)) * g * np.exp(-q / (decay * R.uniform(.7, 1.2) / (1 + i * .5))) for i, (f, g) in enumerate(freqs)) * np.minimum(1, q / .0012)


def throat(x, formants):
    """Mouth and nose as a few wide resonances."""
    return sum(band(x, max(60, f - w), f + w, 1) * g for f, w, g in formants)


def snore():
    """Breath in with a loose palate, a rest, a long quiet breath out."""
    s = R.uniform(1.25, 1.55); q = np.linspace(0, 1, int(s * SR)); x = np.zeros(int(4.7 * SR)); shape = np.clip(q / .35, 0, 1) ** 1.5 * np.clip((1 - q) / .16, 0, 1) ** .7
    air = throat(noise(s), [(420, 160, .7), (1150, 300, .45), (2300, 500, .15)])[:len(q)]
    flap = np.zeros(len(q)); at = 0.; base = R.uniform(34, 44)
    while at < s - .04:
        k = at / s; d = R.uniform(.0035, .006); put(flap, low(noise(.032), 1500) * np.exp(-t(.032) / d) + .9 * thump(.032, 210, 120, .008), at, R.uniform(.6, 1.)); at += 1 / (base * (1 + .35 * k) * R.uniform(.86, 1.14))
    put(x, air / air.std() * shape * .14 + throat(flap, [(230, 90, 1.), (620, 160, .7), (1400, 300, .25)]) / flap.std() * shape ** 1.6 * .5, .05)
    e = R.uniform(1.5, 1.8); q = np.linspace(0, 1, int(e * SR)); out = throat(noise(e), [(520, 200, .8), (1500, 450, .5)])[:len(q)]; put(x, out / out.std() * np.sin(np.pi * q ** .6) ** 1.4 * .075, s + R.uniform(.45, .6)); return low(x, 3200)


def cough():
    x = np.zeros(int(1.1 * SR))
    for at, g in ((.03, 1.), (.4, .7)):
        n = noise(.3); e = np.minimum(1, t(.3) / .004) * (np.exp(-t(.3) / .035) + .35 * np.exp(-t(.3) / .11)); put(x, throat(n * e, [(480, 150, 1.), (1250, 260, .8), (2600, 500, .3)]) + .5 * thump(.3, 260, 150, .03), at, g)
    return low(x, 4200)


def sigh():
    s = 1.3; q = np.linspace(0, 1, int(s * SR)); n = throat(noise(s), [(560, 200, 1.), (1500, 400, .5)])[:len(q)]; return low(n * np.sin(np.pi * q ** .5) ** 1.5, 3000)


def knock():
    x = np.zeros(int(1.5 * SR))
    for at, g in ((.02, .8), (.36, 1.), (.7, .9)): put(x, ring([(96, 1.), (171, .7), (263, .45), (418, .22), (690, .1)], .7, .16), at, g); put(x, band(noise(.03) * np.exp(-t(.03) / .004), 200, 1800), at, .5)
    return x


def drip():
    x = np.zeros(int(.5 * SR)); f = R.uniform(900, 1900)
    for at, g, k in ((0, 1, 1), (R.uniform(.05, .11), .4, 1.35)): q = t(.12); put(x, np.sin(2 * np.pi * np.cumsum(f * k * (1 + .55 * (1 - np.exp(-q * 60)))) / SR) * np.exp(-q / .016), at, g)
    put(x, high(noise(.01) * np.exp(-t(.01) / .0015), 2500), 0, .25); return x


for k, n in (("concrete", 5), ("wood", 4), ("snow", 5), ("wet", 4)):
    for i in range(n): save(f"step_{k}_{i + 1}", step(k), .62)
for i in range(4): save(f"drip_{i + 1}", drip(), .5)
s = 23; L = s + 3
air = low(np.cumsum(noise(L)) * .004, 160); air = high(air, 28); air /= air.std(); vent = band(noise(L), 170, 520, 1); vent /= vent.std(); q = t(L)
hum = sum(np.sin(2 * np.pi * f * q + f) * g for f, g in ((50, .5), (100, .32), (150, .1)))
save("amb_under", loop(air * wander(L, 4, .6, 1.) + vent * wander(L, 5, .05, .16) + hum * .1, s), .4, False)
s = 40; L = s + 5
wind = band(noise(L), 160, 620, 1); wind /= wind.std(); town = low(high(np.cumsum(noise(L)) * .004, 35), 170); town /= town.std(); leaves = band(noise(L), 900, 2600, 1); leaves /= leaves.std(); gust = wander(L, 6.5, .45, 1.)
save("amb_yard", loop(wind * gust * .5 + town * .55 + leaves * gust ** 3 * .035, s), .34, False)
s = 9; L = s + 1; fire = low(noise(L), 320); fire /= fire.std(); fire *= wander(L, .5, .25, .6)
for _ in range(150): d = R.uniform(.0006, .004); put(fire, noise(d * 7) * np.exp(-t(d * 7) / d), R.uniform(0, L - .1), R.uniform(.2, 2.6) ** 1.6)
save("fire", loop(high(fire, 60), s), .55, False)
q = t(2); buzz = sum(np.sin(2 * np.pi * 100 * k * q + k * k) / k ** .8 for k in range(1, 30)) * (1 + .12 * np.sin(2 * np.pi * 1.5 * q)); save("lamp", band(np.concatenate([buzz, buzz]), 180, 3600)[len(q):], .3, False)
x = np.zeros(int(.09 * SR)); [put(x, band(noise(.02) * np.exp(-t(.02) / .0018), 1400, 9000) + .6 * thump(.02, 900, 500, .004), a, g) for a, g in ((0, .7), (.034, 1))]; save("click", x, .45)
x = np.zeros(int(.62 * SR)); put(x, band(noise(.42), 500, 4200) * np.sin(np.pi * np.linspace(0, 1, int(.42 * SR))) ** 1.5 * wander(.42, .04, .2, 1), 0, .7); put(x, thump(.2, 170, 75, .04), .3, .8); put(x, grit(.2, 30, 900, 5000), .28, .6); save("bag", x, .5)
for i in range(4): save(f"creep_stone_{i + 1}", creep("stone"), .3); save(f"creep_snow_{i + 1}", creep("snow"), .3)
for i in range(3): save(f"snore_{i + 1}", snore(), .5); save(f"rung_{i + 1}", ring([(310, 1.), (742, .5), (1290, .25), (2150, .1)], .6, .12) + .6 * np.pad(thump(.2, 160, 80, .03), (0, int(.6 * SR) - int(.2 * SR))), .45)
save("cough", cough(), .5); save("sigh", sigh(), .35); save("thing_knock", knock(), .6)
x = np.zeros(int(1.3 * SR)); [put(x, band(noise(d), 300, 2600) * np.sin(np.pi * np.linspace(0, 1, int(d * SR))) ** 1.5 * wander(d, .06, .3, 1), a, g) for a, d, g in ((0, .5, .6), (.45, .7, .8))]; put(x, thump(.2, 120, 70, .04), .5, .5); save("thing_cloth", x, .4)
x = np.zeros(int(.4 * SR)); put(x, ring([(820, .6), (1730, .4), (2900, .15)], .25, .03), 0, .5); put(x, thump(.15, 300, 170, .02), .09, 1.); put(x, ring([(610, .6), (1480, .3)], .25, .04), .09, .6); save("thing_fuse", x, .5)
x = np.zeros(int(1.1 * SR)); put(x, thump(.3, 200, 80, .05), .02, 1.); put(x, ring([(240, 1.), (560, .5), (1320, .2)], .8, .12), .02, .7); put(x, band(noise(.12) * np.exp(-t(.12) / .02), 900, 5000), .02, .35); q = t(1.); put(x, sum(np.sin(2 * np.pi * 100 * k * q) / k for k in (1, 2, 3, 4)) * np.exp(-q / .4), .08, .16); save("thing_switch", x, .65)
x = np.zeros(int(.5 * SR)); [put(x, ring([(430, .6), (990, .3)], .2, .03), a, g) for a, g in ((0, .8), (.09, .5), (.2, .6))]; save("thing_rattle", x, .35)
x = np.zeros(int(3.6 * SR)); q = t(1.3); sq = band(np.sign(np.sin(2 * np.pi * np.cumsum(190 + 45 * np.sin(q * 4.5)) / SR)) * wander(1.3, .1, .1, 1.), 180, 1500); put(x, sq * np.sin(np.pi * q / 1.3), .0, .2); put(x, ring([(130, 1.), (310, .5), (720, .2)], .9, .2), 1.32, 1.); q = t(1.9); gr = band(np.sign(np.sin(2 * np.pi * np.cumsum(88 + 26 * np.sin(q * 2.3 + 1)) / SR)) * wander(1.9, .08, .05, 1.), 70, 900); put(x, gr * np.sin(np.pi * q / 1.9) ** .7, 1.6, .5); put(x, low(noise(1.9), 260) * np.sin(np.pi * q / 1.9), 1.6, .9); save("thing_bolt", x, .6)
x = np.zeros(int(.7 * SR)); put(x, thump(.1, 420, 240, .015), .02, .8); put(x, ring([(1450, .5), (2300, .25)], .3, .05), .03, .3); put(x, band(noise(.05) * np.exp(-t(.05) / .008), 500, 3500), .02, .4); save("thing_phone", x, .4)
q = t(3.4); e = np.clip(q / .8, 0, 1) * np.clip((3.4 - q) / 1.1, 0, 1); x = band(noise(3.4), 120, 700, 1) * e; x /= np.abs(x).max(); [put(x, ring([(260, .6), (590, .3)], .15, .02), a, .12) for a in np.arange(.15, 3.1, .21)]; save("thing_fan", low(x, 2400), .45)
x = np.zeros(int(2.6 * SR)); q = t(.7); put(x, band(np.sign(np.sin(2 * np.pi * np.cumsum(410 + 70 * np.sin(q * 9)) / SR)) * np.sin(np.pi * q / .7), 350, 2200), 0, .14); put(x, low(noise(1.5), 300) * np.sin(np.pi * np.linspace(0, 1, int(1.5 * SR))) ** 2 * wander(1.5, .07, 0, 1), .7, 2.); [put(x, drip(), a, .5) for a in (1.3, 1.9)]; save("thing_tap", x, .4)
q = t(.75); x = band(np.sign(np.sin(2 * np.pi * np.cumsum(330 + 110 * np.sin(q * 5.5)) / SR)) * wander(.75, .05, .05, 1.), 300, 2100) * np.sin(np.pi * q / .75) * .35; x = np.concatenate([x, np.zeros(int(.3 * SR))]); put(x, thump(.15, 190, 110, .025), .7, .5); save("thing_hinge", x, .3)
x = np.zeros(int(.8 * SR)); put(x, ring([(980, .5), (2100, .2)], .15, .02), 0, .4); put(x, ring([(980, .5), (2100, .2)], .15, .02), .12, .35); put(x, band(noise(.3), 250, 1500) * np.sin(np.pi * np.linspace(0, 1, int(.3 * SR))), .2, .25); put(x, thump(.25, 170, 90, .05), .5, .9); save("thing_lid", x, .45)
x = np.zeros(int(2.4 * SR)); [put(x, ring([(1180, 1.), (1490, .8), (2960, .25)], .4, .13), a, .5) for a in np.arange(0, 1.45, .055)]; save("thing_ring", x, .4)
