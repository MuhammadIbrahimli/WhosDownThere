"""Sounds of the extra one, heavy loads and the deep room tone. Usage: python make_extra.py <assets/sfx>"""
import sys, re, numpy as np
source = open(__file__.replace("make_extra", "make_sounds"), encoding="utf8").read()
exec(source[:source.index('\nfor k, n in (("concrete"')])
R = np.random.default_rng(171)
# Everything goes out at once: a relay lets go, the air drops.
q = t(3.0); fall = np.sin(2 * np.pi * np.cumsum(34 + 40 * np.exp(-q / .5)) / SR) * np.exp(-q / 1.0) * np.clip(q / .02, 0, 1)
x = fall * .9; put(x, thump(.12, 300, 120, .02), .0, .7); put(x, ring([(210, .4), (334, .3), (517, .15)], 1.6, .5), .02, .18); put(x, band(noise(1.4), 80, 500) * np.exp(-t(1.4) / .5), .05, .2); save("dread_drop", x, .75)
# A steel case or a coil scrapes over wet concrete.
q = t(.62); x = band(noise(.62), 260, 2600) * wander(.62, .03, .2, 1.) * np.sin(np.pi * q / .62) ** .6 + .6 * low(noise(.62), 220) * np.sin(np.pi * q / .62); put(x, thump(.1, 170, 80, .02), .02, .3); save("haul_drag", x, .5)
# Brass tag on its hook.
x = np.zeros(int(.5 * SR)); put(x, ring([(3150, .5), (4720, .35), (6890, .2)], .3, .06), .01, .5); put(x, ring([(3080, .4), (4600, .3)], .2, .04), .11, .3); save("thing_tag", x, .3)
# Deep tone under everything, for when there is one too many.
s = 14; L = s + 1; q = t(L)
x = sum(np.sin(2 * np.pi * f * q + p) * wander(L, 2.2, .25, 1.) for f, p in ((31, 0), (46.5, 1), (62.4, 2), (93.2, 4))) + .7 * band(noise(L), 60, 190, 1) * wander(L, 1.6, .1, 1.)
save("amb_deep", loop(x / x.std(), s), .5, False)
# The building settles: far steel under load.
for n, f in ((1, 71), (2, 58), (3, 88)):
    L = 3.4; q = t(L); bend = f * (1 + .05 * np.sin(q * 2.1 + n)); ph = 2 * np.pi * np.cumsum(bend) / SR
    x = sum(np.sin(k * ph * (1 + .004 * k)) / k ** 1.1 for k in range(1, 8)) * np.sin(np.pi * np.clip(q / L, 0, 1)) ** 1.6 * wander(L, .2, .2, 1.)
    x = low(x + .25 * band(noise(L), 120, 600) * np.sin(np.pi * q / L) ** 2, 900); put(x, thump(.3, 90, 45, .08), 2.5, .5); save("groan_%d" % n, x, .5)
