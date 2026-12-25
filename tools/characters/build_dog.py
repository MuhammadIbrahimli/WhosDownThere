"""Original mongrel: smooth-union distance field, surface nets, own skeleton and gaits.
UV/UV2 carry the rest position for the fur shader. Usage: python build_dog.py <assets/characters>"""
import json, sys
import numpy as np
from scipy.spatial.transform import Rotation as Ro
from glb import Glb
from garments import noise, normals, smooth_matrix, tube, join

A = lambda *x: np.array(x, float)
BONES = [("hips", None, (0, .455, -.2)), ("spine", "hips", (0, .465, -.06)), ("chest", "spine", (0, .46, .1)), ("neck", "chest", (0, .49, .25)), ("head", "neck", (0, .625, .385)), ("jaw", "head", (0, .6, .43)),
         ("tail1", "hips", (0, .5, -.31)), ("tail2", "tail1", (0, .53, -.40)), ("tail3", "tail2", (0, .60, -.46)), ("tail4", "tail3", (0, .68, -.45))]
for s, x in (("L", 1), ("R", -1)):
    BONES += [(f"ear.{s}", "head", (x * .046, .69, .415)), (f"upper.{s}", "chest", (x * .07, .385, .205)), (f"fore.{s}", f"upper.{s}", (x * .074, .245, .135)), (f"wrist.{s}", f"fore.{s}", (x * .074, .075, .165)),
              (f"thigh.{s}", "hips", (x * .065, .405, -.22)), (f"shin.{s}", f"thigh.{s}", (x * .08, .265, -.145)), (f"hock.{s}", f"shin.{s}", (x * .08, .145, -.285)), (f"foot.{s}", f"hock.{s}", (x * .08, .035, -.265))]
N = [b[0] for b in BONES]; I = {n: i for i, n in enumerate(N)}; PAR = [-1 if b[1] is None else I[b[1]] for b in BONES]; REST = np.array([b[2] for b in BONES], float)
FPS = 30


def ell(p, c, r): q = (p - A(*c)) / A(*r); k = np.linalg.norm(q, axis=-1); return (k - 1) * min(r) * (.55 + .45 * np.minimum(k, 1.6))
def cap(p, a, b, ra, rb, flat=(1, 1, 1)):
    a, b, f = A(*a), A(*b), A(*flat); d = b - a; t = np.clip(((p - a) @ d) / (d @ d), 0, 1); return np.linalg.norm((p - a - t[..., None] * d) / f, axis=-1) - (ra + (rb - ra) * t)
def smin(a, b, k): h = np.clip(.5 + .5 * (b - a) / k, 0, 1); return b * (1 - h) + a * h - k * h * (1 - h)


def field(p):
    q = p.copy(); q[..., 0] = np.abs(q[..., 0]); d = ell(q, (0, .415, .165), (.098, .132, .17))
    for e, k in ((ell(q, (0, .335, .25), (.055, .06, .06)), .05), (ell(q, (0, .43, -.03), (.086, .092, .2)), .06), (ell(q, (0, .445, -.215), (.083, .092, .115)), .06), (cap(q, (0, .455, .235), (0, .6, .375), .098, .076), .05),
                 (ell(q, (.055, .4, .2), (.04, .085, .06)), .03), (cap(q, (.07, .36, .2), (.074, .245, .135), .044, .03), .03), (cap(q, (.074, .245, .135), (.074, .045, .168), .03, .021), .012), (ell(q, (.074, .027, .187), (.029, .025, .042)), .018),
                 (ell(q, (.055, .37, -.2), (.045, .1, .085)), .04), (cap(q, (.068, .35, -.18), (.08, .265, -.145), .058, .038), .03), (cap(q, (.08, .265, -.145), (.08, .15, -.28), .036, .02), .015), (cap(q, (.08, .15, -.283), (.08, .045, -.265), .018, .017), .01), (ell(q, (.08, .026, -.238), (.028, .025, .042)), .016)): d = smin(d, e, k)
    h = ell(q, (0, .64, .43), (.066, .06, .08))
    for e, k in ((cap(q, (0, .628, .49), (0, .616, .582), .044, .029, (1, .86, 1)), .025), (ell(q, (.032, .612, .445), (.034, .036, .05)), .02), (ell(q, (.026, .668, .478), (.017, .012, .02)), .012)): h = smin(h, e, k)
    h = np.maximum(h, -(ell(q, (.0315, .652, .4985), (.0135, .0115, .012)) + .0))
    ear = np.minimum(cap(q, (.044, .682, .415), (.064, .738, .412), .036, .02, (1, 1, .42)), cap(q, (.062, .742, .412), (.074, .712, .452), .021, .008, (1, .6, 1))); h = smin(h, ear, .012); d = smin(d, h, .03)
    for a, b, ra, rb in ((6, 7, .032, .04), (7, 8, .04, .043), (8, 9, .043, .036)): d = smin(d, cap(p, REST[a], REST[b], ra, rb), .03)
    return smin(d, cap(p, REST[9], (0, .70, -.37), .036, .012), .02)


def nets(fn, lo, hi, h):
    ax = [np.arange(l, u, h) for l, u in zip(lo, hi)]; G = np.stack(np.meshgrid(*ax, indexing="ij"), -1); D = fn(G); S = D < 0; c = [S[i:S.shape[0] - 1 + i, j:S.shape[1] - 1 + j, k:S.shape[2] - 1 + k] for i in (0, 1) for j in (0, 1) for k in (0, 1)]
    n = sum(x.astype(int) for x in c); act = (n > 0) & (n < 8); idx = -np.ones(act.shape, int); idx[act] = np.arange(act.sum()); base = np.argwhere(act); acc = np.zeros((len(base), 3)); cnt = np.zeros(len(base)); cor = np.array([(i, j, k) for i in (0, 1) for j in (0, 1) for k in (0, 1)])
    for a in range(8):
        for b in range(a + 1, 8):
            if np.abs(cor[a] - cor[b]).sum() != 1: continue
            da, db = D[tuple((base + cor[a]).T)], D[tuple((base + cor[b]).T)]; m = (da < 0) != (db < 0); t = np.where(m, da / np.where(m, da - db, 1), 0); acc += np.where(m[:, None], cor[a] + t[:, None] * (cor[b] - cor[a]), 0); cnt += m
    v = (base + acc / cnt[:, None]) * h + A(*lo); f = []
    for ax_ in range(3):
        o = np.roll(np.arange(3), -ax_); u_, v_ = o[1], o[2]; s0 = np.take(S, range(S.shape[ax_] - 1), ax_); s1 = np.take(S, range(1, S.shape[ax_]), ax_); e = np.argwhere(s0 != s1); e = e[(e[:, u_] > 0) & (e[:, v_] > 0) & (e[:, u_] < act.shape[u_]) & (e[:, v_] < act.shape[v_])]
        U, V = np.eye(3, dtype=int)[u_], np.eye(3, dtype=int)[v_]; q = np.stack([idx[tuple((e - a * U - b * V).T)] for a, b in ((0, 0), (1, 0), (1, 1), (0, 1))], 1); flip = ~s0[tuple(e.T)]; q[flip] = q[flip][:, ::-1]; f += [q[:, [0, 1, 2]], q[:, [0, 2, 3]]]
    return v, np.concatenate(f)


def weights(v):
    seg = {"hips": [("hips", "spine")], "spine": [("spine", "chest")], "chest": [("chest", "neck")], "neck": [("neck", "head")], "head": [("head", (0, .61, .6))], "tail1": [("tail1", "tail2")], "tail2": [("tail2", "tail3")], "tail3": [("tail3", "tail4")], "tail4": [("tail4", (0, .70, -.37))]}
    for s, x in (("L", 1), ("R", -1)): seg.update({f"ear.{s}": [(f"ear.{s}", (x * .066, .75, .415))], f"upper.{s}": [(f"upper.{s}", f"fore.{s}")], f"fore.{s}": [(f"fore.{s}", f"wrist.{s}")], f"wrist.{s}": [(f"wrist.{s}", (x * .074, .02, .21))], f"thigh.{s}": [(f"thigh.{s}", f"shin.{s}")], f"shin.{s}": [(f"shin.{s}", f"hock.{s}")], f"hock.{s}": [(f"hock.{s}", f"foot.{s}")], f"foot.{s}": [(f"foot.{s}", (x * .08, .02, -.21))]})
    P = lambda a: REST[I[a]] if isinstance(a, str) else A(*a); W = np.zeros((len(v), len(N))); rad = dict(hips=.085, spine=.085, chest=.1, neck=.07, head=.05, thigh=.05, upper=.035, ear=.012)
    for n, l in seg.items():
        for a, b in l:
            d = np.maximum(cap(v, P(a), P(b), 0, 0) - rad.get(n.split(".")[0], .02), .002); w = 1 / d ** 3
            if n[-1] in "LR" and n[-2] == ".": w *= np.clip(.5 + v[:, 0] * (1 if n[-1] == "L" else -1) / .03, 0, 1)
            if n.startswith("ear"): w *= v[:, 1] > .69
            if n[:4] in ("tail",): w *= v[:, 2] < -.29
            W[:, I[n]] += w
    return W / W.sum(1, keepdims=True)


def rot(a, b):
    a, b = a / np.linalg.norm(a), b / np.linalg.norm(b); q = np.append(np.cross(a, b), 1 + a @ b); return Ro.from_quat(q / np.linalg.norm(q))


def ik(root, target, la, lb, pole):
    d = target - root; L = np.clip(np.linalg.norm(d), abs(la - lb) + .005, la + lb - .002); u = d / np.linalg.norm(d); c = (la * la + L * L - lb * lb) / (2 * la * L); p = pole - (pole @ u) * u; p /= np.linalg.norm(p); return root + u * la * c + p * la * np.sqrt(max(0, 1 - c * c))


def pose(body, spine=(0, 0, 0), chest=(0, 0, 0), neck=(0, 0, 0), head=(0, 0, 0), jaw=0, tail=((0, 0, 0),) * 4, ears=(0, 0), paws=None, hocks=0., pitch=None):
    """Angles in degrees (x = nod down, y = turn left, z = roll). paws: world targets FL FR HL HR (ankle joints)."""
    E = lambda e: Ro.from_euler("YXZ", [e[1], e[0], e[2]], degrees=True); W = [None] * len(N); P = np.zeros((len(N), 3)); hp, he = body; W[0] = E(he); P[0] = hp; loc = {"spine": spine, "chest": chest, "neck": neck, "head": head, "jaw": (jaw, 0, 0), "tail1": tail[0], "tail2": tail[1], "tail3": tail[2], "tail4": tail[3], "ear.L": (ears[0], 0, 0), "ear.R": (ears[1], 0, 0)}
    for i, n in enumerate(N):
        if i == 0: continue
        p = PAR[i]; P[i] = P[p] + W[p].apply(REST[i] - REST[p]); W[i] = W[p]
        if n in loc: W[i] = W[p] * E(loc[n])
    for k, s in enumerate("LR"):
        u, f, w = I[f"upper.{s}"], I[f"fore.{s}"], I[f"wrist.{s}"]; t = paws[k]; la, lb = np.linalg.norm(REST[f] - REST[u]), np.linalg.norm(REST[w] - REST[f]); e = ik(P[u], t[:3], la, lb, W[I["chest"]].apply(A(0, .15, -1)))
        W[u] = rot(REST[f] - REST[u], e - P[u]); P[f] = e; W[f] = rot(REST[w] - REST[f], t[:3] - e); P[w] = e + W[f].apply(REST[w] - REST[f]); W[w] = Ro.from_euler("YX", [t[4] if len(t) > 4 else he[1], t[3] if len(t) > 3 else 0], degrees=True)
        a, b, h, f = (I[f"{n}.{s}"] for n in ("thigh", "shin", "hock", "foot")); t = paws[k + 2]; back = Ro.from_euler("YX", [t[4] if len(t) > 4 else he[1], t[3] if len(t) > 3 else 0], degrees=True); hk = t[:3] + back.apply(REST[h] - REST[f]); la, lb = np.linalg.norm(REST[b] - REST[a]), np.linalg.norm(REST[h] - REST[b])
        e = ik(P[a], hk, la, lb, W[0].apply(A(0, .1, 1))); W[a] = rot(REST[b] - REST[a], e - P[a]); P[b] = e; W[b] = rot(REST[h] - REST[b], hk - e); P[h] = e + W[b].apply(REST[h] - REST[b]); W[h] = back; P[f] = P[h] + back.apply(REST[f] - REST[h]); W[f] = Ro.from_euler("YX", [t[4] if len(t) > 4 else he[1], (t[5] if len(t) > 5 else 0)], degrees=True)
    return np.array([(W[i] if PAR[i] < 0 else W[PAR[i]].inv() * W[i]).as_quat() for i in range(len(N))]), P[0]


ST = [REST[I[n]] for n in ("wrist.L", "wrist.R", "foot.L", "foot.R")]
sn = lambda x: np.sin(2 * np.pi * x)


def clip(T, fn): r = [fn(t / FPS, t / FPS / T) for t in range(int(round(T * FPS)) + 1)]; return np.array([a for a, _ in r]), np.array([b for _, b in r])


def gait(T, stride, duty, phase, lift, bob, sway, neck, head, tail_up=0):
    def f(t, u):
        paws = []
        for k in range(4):
            p = (u + phase[k]) % 1; b = ST[k].copy(); a = 0
            if p < duty: b[2] += stride * (.5 - p / duty)
            else: s = (p - duty) / (1 - duty); e = s * s * (3 - 2 * s); b[2] += stride * (e - .5); b[1] += lift * np.sin(np.pi * s) ** .8; a = 48 * np.sin(np.pi * s) * (1 if k > 1 else 1.3)
            b[0] *= .8; paws.append(np.append(b, a))
        y = bob * np.cos(4 * np.pi * u); return pose((REST[0] + A(0, y - .012, 0), (sway * .4 * np.cos(4 * np.pi * u), sway * sn(u), sway * .6 * sn(u + .25))), (0, -sway * sn(u), 0), (-sway * .3 * np.cos(4 * np.pi * u), -sway * .6 * sn(u), 0), (neck + 3 * np.cos(4 * np.pi * u), sway * .5 * sn(u), 0), (head - 3 * np.cos(4 * np.pi * u), 0, 0), 4, ((tail_up, 9 * sn(u), 0), (0, 8 * sn(u - .1), 0), (0, 8 * sn(u - .2), 0), (0, 6 * sn(u - .3), 0)), (6 * np.cos(4 * np.pi * u), 6 * np.cos(4 * np.pi * u)), paws)
    r = clip(T, f); return *r, stride / duty / T


def stand(T, neck=(4, 0, 0), head=(6, 0, 0), wag=6, wf=1, look=0, low=0, pant=0):
    return clip(T, lambda t, u: pose((REST[0] + A(0, .003 * sn(2 * u) - .012 - low, 0), (0, 1.2 * sn(u), 0)), (.8 * sn(2 * u), 0, 0), (.8 * sn(2 * u) + low * 160, 0, 0), (neck[0] + 2 * sn(u), neck[1] + look * sn(u), 0), (head[0] + 2 * sn(u + .2), head[1] + look * .6 * sn(u - .06), 3 * sn(u)), pant * (10 + 4 * sn(round(T * 3.2) * u)), ((0, wag * sn(wf * u), 0), (0, wag * sn(wf * u - .08), 0), (0, wag * sn(wf * u - .16), 0), (0, wag * sn(wf * u - .24), 0)), (3 * sn(3 * u), -3 * sn(2 * u)), ST))


def bark(T=1.6):
    def f(t, u):
        e = max(np.exp(-((t - .28) / .09) ** 2), np.exp(-((t - .72) / .09) ** 2)); d = max(np.exp(-((t - .14) / .1) ** 2), np.exp(-((t - .57) / .09) ** 2)); return pose((REST[0] + A(0, -.03 + .012 * e, -.02 + .03 * e), (3 - 3 * e, 0, 0)), (0, 0, 0), (6 - 7 * e, 0, 0), (12 - 22 * e + 6 * d, 0, 0), (-4 - 13 * e + 8 * d, 0, 0), 26 * e, ((-10, 0, 0), (-8, 4 * sn(4 * u), 0), (0, 4 * sn(4 * u), 0), (0, 0, 0)), (-18 * e, -18 * e), ST)
    return clip(T, f)


def lying(k):
    """k = 0 curled asleep, 1 propped on the chest with the head up."""
    L = lambda a, b: A(*a) * (1 - k) + A(*b) * k; hip = L((0, .115, -.2), (0, .135, -.2))
    fl = [np.append(L((.13, .05, .11), (.085, .03, .36)), L((60,), (80,))), np.append(L((.02, .035, .17), (-.085, .03, .34)), L((70,), (80,))), np.append(L((.16, .05, -.02), (.12, .03, -.06)), 0), np.append(L((.02, .035, .02), (-.11, .03, -.05)), 0)]
    return lambda br, nod=0, tw=0: pose((hip + A(0, .002 * br, 0), L((0, -38, 14), (-3, 0, 4))), L((2, 40, -4), (0, 3, 0)), L((3 + .8 * br, 42, 0), (-2 + br * .6, 2, 0)), L((50, 56, 8), (-6 + nod, 0, 0)), L((-20, 40, 12), (8 - nod * .5, 0, 0)), 0, (L((-26, -52, 0), (-30, -20, 0)), L((-34, -40, 0), (-24, -16, 0)), L((-36, -38, 0), (-10, -10, 0)), L((-20, -26, 0), (0, -10, 0))), (tw - 10 * (1 - k), -10 * (1 - k)), [np.concatenate([x[:3], [x[3], -18 * (1 - k)]]) for x in fl])


def material(g, name, rgb, rough): return g.material(name, None, None, rough, None, False, (*rgb, 1))


if __name__ == "__main__":
    v, f = nets(field, (-.16, -.01, -.54), (.16, .82, .66), .0068); M = smooth_matrix(f, len(v)); v = .5 * v + .5 * (M @ v); n = normals(v, f); W = weights(v)
    for _ in range(4): W = M @ W
    W /= W.sum(1, keepdims=True); x, y, z = np.abs(v[:, 0]), v[:, 1], v[:, 2]; no = noise(v, 14, 3) * .02 + noise(v, 40, 4) * .008; st = lambda a, b, t: np.clip((t - a) / (b - a), 0, 1)
    c = np.tile(A(.37, .19, .085), (len(v), 1)); mix = lambda c, k, m: c * (1 - m[:, None]) + A(*k) * m[:, None]
    c = mix(c, (.07, .048, .035), st(.455, .52, y + no) * st(-.36, -.24, z) * st(.36, .2, z)); c = mix(c, (.62, .5, .36), st(.375, .31, y + no) * st(.03, .1, z) * (x < .06)); c = mix(c, (.6, .47, .33), st(.13, .06, y + no)); c = mix(c, (.6, .46, .3), st(.625, .6, y + no * .4) * st(.44, .48, z)); c = mix(c, (.09, .06, .045), st(.54, .59, z + no) * st(.6, .62, y) * .9)
    c = mix(c, (.1, .065, .045), st(.7, .73, y + no * .5) * st(.35, .37, z)); c = mix(c, (.12, .075, .05), st(-.44, -.47, z + no) * .5); c = mix(c, (.55, .42, .28), st(.03, .0, x) * st(.655, .69, y) * st(.4, .46, z) * .6); c *= (.86 + .2 * st(-1, 1, noise(v, 30, 8)))[:, None]
    fur = .02 * np.ones(len(v)); fur = np.where(z > .4, .007, fur); fur *= 1 - .62 * st(.3, .2, y); fur += .012 * st(.05, 0, x) * st(.3, .4, y) * (z > .2) * (z < .4); fur = np.where(z < -.33, np.maximum(fur, .03 * (y > .45)), fur); fur *= 1 - .9 * st(.57, .6, z); fur = M @ (M @ fur); eye = np.linalg.norm(np.stack([x - .0315, y - .652, z - .4985], 1), axis=1); fur *= st(.012, .022, eye); c = mix(c, (.03, .02, .018), st(.02, .0145, eye))
    g = Glb(); loc = np.array([REST[i] - (REST[p] if p >= 0 else 0) for i, p in enumerate(PAR)]); ib = np.tile(np.eye(4), (len(N), 1, 1)); ib[:, :3, 3] = -REST; g.skeleton(N, PAR, loc, ib)
    def put(name, v, n, f, W, m, c=None, fur=None):
        top = np.argsort(-W, 1)[:, :4]; tw = np.take_along_axis(W, top, 1); tw /= tw.sum(1, keepdims=True); g.mesh(name, v, n, v[:, :2], f, top, tw, m, np.stack([v[:, 2], fur if fur is not None else v[:, 0] * 0], 1), None if c is None else np.concatenate([c, np.ones((len(c), 1))], 1))
    R = lambda n_, b: np.eye(len(N))[np.full(n_, I[b])]
    put("Coat", v, n, f, W, material(g, "coat", (1, 1, 1), .9), c, fur); print("coat", len(v), len(f))
    jv, jf = nets(lambda p: cap(p, (0, .594, .465), (0, .5915, .572), .025, .0165, (1, .62, 1)), (-.05, .55, .4), (.05, .64, .62), .004); put("Jaw", jv, normals(jv, jf), jf, R(len(jv), "jaw"), material(g, "jaw", (1, 1, 1), .9), np.tile(A(.5, .38, .26), (len(jv), 1)), np.full(len(jv), .003))
    def ball(c_, r, k=14): a, b = np.meshgrid(np.linspace(0, 2 * np.pi, k * 2), np.linspace(0, np.pi, k)); p = np.stack([np.cos(a) * np.sin(b), np.cos(b), np.sin(a) * np.sin(b)], -1).reshape(-1, 3); i, j = np.meshgrid(np.arange(k - 1), np.arange(2 * k - 1), indexing="ij"); q = (i * 2 * k + j).ravel(); return p * A(*r) + A(*c_), p, np.concatenate([np.stack([q, q + 1, q + 2 * k], 1), np.stack([q + 1, q + 2 * k + 1, q + 2 * k], 1)])
    for nm, items, rgb, ro, bone in (("Eyes", [((s * .0315, .652, .4975), (.0105,) * 3) for s in (1, -1)], (.018, .009, .005), .08, "head"), ("Lids", [((s * .0315, .652, .4977), (.0118,) * 3) for s in (1, -1)], (.05, .033, .025), .9, "head"), ("Nose", [((0, .6235, .612), (.0145, .011, .011)), ((0, .615, .608), (.007, .013, .01))], (.012, .011, .012), .32, "head"), ("Tongue", [((0, .604, .53), (.014, .0045, .05))], (.45, .13, .13), .4, "jaw")):
        b = [ball(*q) for q in items]; vv, nn, ff = join(b); put(nm, vv, nn, ff, R(len(vv), bone), material(g, nm.lower(), rgb, ro))
    S, U = lying(0), lying(1); mixp = lambda a: lying(a); sp = {}
    clips = dict(lay=clip(4, lambda t, u: S(sn(u))), stir=clip(3.4, lambda t, u: lying(.16 + .1 * sn(u))(sn(2 * u), 0, 22 * max(0, sn(5 * u)) * (u < .4))), lie_alert=clip(3, lambda t, u: U(sn(2 * u), 5 * sn(u), 8 * sn(3 * u))), idle=stand(4, look=14), sniff=stand(3, (34, 0, 0), (20, 0, 0), 5, 1, 10, .035), pant=stand(3.125, (-2, 0, 0), (2, 0, 0), 20, 6, 4, 0, 1), growl=stand(3, (22, 0, 0), (-10, 0, 0), 2, 1, 2, .03), bark=bark())
    clips["walk"] = gait(.92, .42, .62, (0, .5, .75, .25), .055, .006, 4, 14, 2); clips["run"] = gait(.5, .46, .45, (0, .5, .5, 0), .085, .014, 3, 4, 0, -8)
    for k, r in clips.items():
        g.animation(k, FPS, r[0], r[1])
        if len(r) > 2: sp[k] = round(float(r[2]), 3)
    g.save(f"{sys.argv[1]}/dog.glb"); json.dump(sp, open(f"{sys.argv[1]}/dog_speeds.json", "w")); print(sp, round(len(g.blob) / 1e6, 1), "MB")
