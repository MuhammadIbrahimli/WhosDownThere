"""Sounds of doors and machines of the bigger shelter. Usage: python make_works.py <assets/sfx>
Same synthesis helpers as make_sounds.py, own random stream, so older files stay as they are."""
import sys, re, numpy as np
source = open(__file__.replace("make_works", "make_sounds"), encoding="utf8").read()
exec(source[:source.index('\nfor k, n in (("concrete"')])
R = np.random.default_rng(77)
s = 6; L = s + 1; q = t(L)
hum = sum(np.sin(2 * np.pi * 48 * k * q + k) / k ** 1.2 for k in range(1, 9)); belt = np.zeros(int(L * SR))
for a in np.arange(0, L - .1, .118): put(belt, band(noise(.06) * np.exp(-t(.06) / .008), 300, 2400), a, R.uniform(.7, 1.))
water = band(noise(L), 250, 1400, 1) * wander(L, .16, .2, 1.); gulp = np.zeros(int(L * SR))
for _ in range(60): d = t(.09); f = R.uniform(180, 520); put(gulp, np.sin(2 * np.pi * (f * d + 900 * d * d)) * np.exp(-d / .03), R.uniform(0, L - .1), R.uniform(.2, 1.))
save("work_pump", loop(hum / hum.std() * .5 + belt / belt.std() * .22 + water / water.std() * .3 + gulp / gulp.std() * .2, s), .55, False)
q = t(7.4); pitch = 90 + 420 * np.clip(q / 3., 0, 1) ** .7 * np.where(q > 4.6, np.exp(-(q - 4.6) / 1.5), 1.); ph = 2 * np.pi * np.cumsum(pitch) / SR
x = sum(np.sin(k * ph) / k ** .9 for k in range(1, 12)) * np.clip(q / .5, 0, 1) * np.clip((7.4 - q) / 2.2, 0, 1) ** 1.3 * (pitch / 510) ** .8; save("work_siren", low(x + .08 * band(noise(7.4), 400, 2500) * (pitch / 510), 3800), .8)
q = t(.8); sq = band(np.sign(np.sin(2 * np.pi * np.cumsum(150 + 50 * np.sin(q * 6)) / SR)) * wander(.8, .06, .05, 1.), 140, 1300) * np.sin(np.pi * q / .8) ** .8; x = np.concatenate([sq * .3, np.zeros(int(.3 * SR))]); put(x, thump(.25, 130, 62, .05), .5, .9); put(x, ring([(188, .6), (402, .3), (930, .12)], .45, .07), .5, .45); save("work_door", x, .5)
x = np.zeros(int(.5 * SR)); put(x, thump(.06, 700, 320, .01), .02, .8); put(x, band(noise(.09), 900, 5000) * np.sin(np.pi * np.linspace(0, 1, int(.09 * SR))), .05, .3); put(x, ring([(1300, .5), (2600, .2)], .15, .02), .15, .5); put(x, thump(.05, 520, 260, .01), .15, .8); save("work_slide", x, .4)
x = np.zeros(int(2.2 * SR)); put(x, thump(.3, 140, 58, .06), .01, 1.); put(x, low(noise(.1) * np.exp(-t(.1) / .02), 900), .01, .5)
for a in np.arange(.25, 1.9, .27): put(x, ring([(1700, .5), (2550, .3), (3900, .1)], .12, .02), a + R.uniform(-.03, .03), .09)
save("work_bag", x, .6)
q = t(.9); sq = band(np.sign(np.sin(2 * np.pi * np.cumsum(95 + 60 * q + 25 * np.sin(q * 11)) / SR)) * wander(.9, .05, 0., 1.), 160, 1700) * np.sin(np.pi * q / .9); x = np.concatenate([sq, np.zeros(int(.2 * SR))]); put(x, thump(.15, 200, 90, .03), .82, .35); save("work_creak", low(x, 2600), .4)
