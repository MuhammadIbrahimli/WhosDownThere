"""Builds the skinned people from CC0 MakeHuman data and CMU motion capture.
Usage: python build_humans.py <source dir with mh/, mhzip/, bvh/> <assets/characters>"""
import io, json, posixpath, re, sys, zipfile
import numpy as np
from PIL import Image, ImageFilter
from scipy.spatial.transform import Rotation as Ro
from bvh import B
from glb import Glb

SRC, OUT = sys.argv[1:3]
ZIPS = [zipfile.ZipFile(f"{SRC}/mhzip/{n}.zip") for n in ("makehuman_system_assets",)]
FPS = 30


def read(name):
    name = posixpath.normpath(name)
    for z in ZIPS:
        try:
            return z.read(name)
        except KeyError:
            pass
    raise KeyError(name)


def obj(text):
    v, vt, fv, ft, g, groups = [], [], [], [], "", []
    for l in text.split("\n"):
        if l.startswith("v "): v.append([float(x) for x in l.split()[1:4]])
        elif l.startswith("vt "): vt.append([float(x) for x in l.split()[1:3]])
        elif l.startswith("g "): g = l[2:].strip()
        elif l.startswith("f "):
            c = [x.split("/") for x in l.split()[1:]]
            i = [int(x[0]) - 1 for x in c]; t = [int(x[1]) - 1 if len(x) > 1 and x[1] else 0 for x in c]
            for k in range(1, len(i) - 1):
                fv.append([i[0], i[k], i[k + 1]]); ft.append([t[0], t[k], t[k + 1]]); groups.append(g)
    return np.array(v), np.array(vt or [[0, 0]]), np.array(fv), np.array(ft), np.array(groups)


BASE = obj(open(f"{SRC}/mh/base.obj").read())


def shaped(targets):
    v = BASE[0].copy()
    for name, amount in targets:
        for l in open(f"{SRC}/mh/{name}.target"):
            if l.strip() and l[0] != "#":
                p = l.split(); v[int(p[0])] += amount * np.array([float(x) for x in p[1:4]])
    return v


SK = json.load(open(f"{SRC}/mh/default.mhskel"))
W = json.load(open(f"{SRC}/mh/default_weights.mhw"))["weights"]
KEEP = {"root": "hips", "spine05": "spine", "spine03": "spine1", "spine02": "chest", "neck01": "neck", "neck03": "neck1", "head": "head", "jaw": "jaw"}
for s in "LR":
    KEEP.update({f"upperleg01.{s}": f"thigh.{s}", f"lowerleg01.{s}": f"shin.{s}", f"foot.{s}": f"foot.{s}", f"toe1-1.{s}": f"toe.{s}",
                 f"clavicle.{s}": f"clavicle.{s}", f"upperarm01.{s}": f"arm.{s}", f"lowerarm01.{s}": f"forearm.{s}", f"wrist.{s}": f"hand.{s}",
                 f"orbicularis03.{s}": f"lid.{s}", f"eye.{s}": f"eye.{s}"})
    for a in range(1, 6):
        for b in range(1, 4):
            KEEP[f"finger{a}-{b}.{s}"] = f"finger{a}{b}.{s}"


def owner(b):
    if b.startswith("toe"): return "toe1-1." + b[-1]
    while b not in KEEP: b = SK["bones"][b]["parent"]
    return b


ORDER = []
def visit(b):
    if b in KEEP: ORDER.append(b)
    for k, x in SK["bones"].items():
        if x["parent"] == b: visit(k)
visit("root")
NAMES = [KEEP[b] for b in ORDER]
IDX = {n: i for i, n in enumerate(NAMES)}
PAR = []
for b in ORDER:
    p = SK["bones"][b]["parent"]
    PAR.append(-1 if not p else IDX[KEEP[owner(p)]])
WM = np.zeros((len(BASE[0]), len(NAMES)))
for b, l in W.items():
    i = IDX[KEEP[owner(b)]]
    for v, w in l: WM[v, i] += w
WM /= np.maximum(WM.sum(1, keepdims=True), 1e-9)


def joint(v, name): return v[SK["joints"][name]].mean(0)


def clothes(path, v):
    """Fits an .mhclo asset; returns geometry, weights and hidden body vertices."""
    t = read(path).decode("utf8", "ignore"); folder = path.rsplit("/", 1)[0]
    scale = np.ones(3); rows = []; hide = set(); mode = ""; objf = mat = ""
    for l in t.split("\n"):
        p = l.split()
        if not p or p[0].startswith("#"): continue
        if p[0] == "obj_file": objf = l.split(None, 1)[1].strip()
        elif p[0] == "material": mat = l.split(None, 1)[1].strip()
        elif p[0] in ("x_scale", "y_scale", "z_scale"):
            a = "xyz".index(p[0][0]); scale[a] = abs(v[int(p[1]), a] - v[int(p[2]), a]) / float(p[3])
        elif p[0] == "vertexboneweights_file": continue
        elif p[0] == "verts": mode = "v"
        elif p[0] == "delete_verts": mode = "d"
        elif mode == "v" and re.match(r"^-?[\d.]", p[0]): rows.append([float(x) for x in p])
        elif mode == "d" and re.match(r"^\d", p[0]):
            k = 0
            while k < len(p):
                if k + 2 < len(p) and p[k + 1] == "-": hide.update(range(int(p[k]), int(p[k + 2]) + 1)); k += 3
                else: hide.add(int(p[k])); k += 1
        elif mode: mode = ""
    mat = mat or next(n for z in ZIPS for n in z.namelist() if n.startswith(folder) and n.endswith(".mhmat")).split("/")[-1]
    o = obj(read(folder + "/" + objf).decode("utf8", "ignore"))
    pos, w = np.zeros((len(rows), 3)), np.zeros((len(rows), len(NAMES)))
    for i, r in enumerate(rows):
        if len(r) == 1: pos[i] = v[int(r[0])]; w[i] = WM[int(r[0])]
        else:
            ids = [int(x) for x in r[:3]]; bw = np.array(r[3:6])
            pos[i] = bw @ v[ids] + np.array(r[6:9]) * scale; w[i] = np.clip(bw, 0, None) @ WM[ids]
    w /= np.maximum(w.sum(1, keepdims=True), 1e-9)
    return dict(v=pos, vt=o[1], fv=o[2], ft=o[3], w=w, hide=hide, folder=folder, mat=read(folder + "/" + mat).decode("utf8", "ignore"))


def tex(folder, mat, key):
    m = re.search(rf"^{key}\s+(.+)$", mat, re.M)
    return Image.open(io.BytesIO(read(folder + "/" + m.group(1).strip()))) if m else None


def grime(im, tint, dirt, seed=3):
    """Multiplies cloth with a tint, blotchy dirt and fine dust."""
    a = np.asarray(im.convert("RGBA")).astype(float) / 255
    rng = np.random.default_rng(seed); h, w = a.shape[:2]; n = np.zeros((h, w))
    for k, amp in ((8, .5), (24, .3), (90, .2)):
        n += amp * np.asarray(Image.fromarray((rng.random((k, k)) * 255).astype("uint8")).resize((w, h), Image.BICUBIC)) / 255
    n = np.clip((n - .38) * 3, 0, 1)[..., None]
    c = a[..., :3]; g = c.mean(2, keepdims=True); c = (c * .55 + g * .45) * np.array(tint)
    c = c * (1 - dirt * n) + np.array([.17, .135, .1]) * dirt * n * (.4 + g)
    a[..., :3] = np.clip(c * (0.94 + .12 * rng.random((h, w, 1))), 0, 1)
    return Image.fromarray((a * 255).astype("uint8"))


def enc(im, size, alpha=False):
    im = im.convert("RGBA" if alpha else "RGB")
    if max(im.size) > size: im = im.resize((size, size * im.size[1] // im.size[0]), Image.LANCZOS)
    b = io.BytesIO()
    im.save(b, "PNG") if alpha else im.save(b, "JPEG", quality=90)
    return b.getvalue(), "image/png" if alpha else "image/jpeg"


def emit(g, name, v, vt, fv, ft, w, mat):
    key = fv.astype(np.int64) * 1000003 + ft
    u, first, inv = np.unique(key, return_index=True, return_inverse=True)
    iv, it = fv.ravel()[first], ft.ravel()[first]
    n = np.zeros_like(v); c = np.cross(v[fv[:, 1]] - v[fv[:, 0]], v[fv[:, 2]] - v[fv[:, 0]])
    for k in range(3): np.add.at(n, fv[:, k], c)
    n /= np.maximum(np.linalg.norm(n, axis=1, keepdims=True), 1e-9)
    top = np.argsort(-w, 1)[:, :4]; tw = np.take_along_axis(w, top, 1); tw /= np.maximum(tw.sum(1, keepdims=True), 1e-9)
    uv = vt[it] * [1, -1] + [0, 1]
    g.mesh(name, v[iv], n[iv], uv, inv.reshape(-1, 3), top[iv], tw[iv], mat)


# ---- Motion -------------------------------------------------------------
CMU = {"hips": "Hips", "spine": "LowerBack", "spine1": "Spine", "chest": "Spine1", "neck": "Neck", "neck1": "Neck1", "head": "Head"}
for s, S in (("L", "Left"), ("R", "Right")):
    CMU.update({f"thigh.{s}": S + "UpLeg", f"shin.{s}": S + "Leg", f"foot.{s}": S + "Foot", f"toe.{s}": S + "ToeBase",
                f"clavicle.{s}": S + "Shoulder", f"arm.{s}": S + "Arm", f"forearm.{s}": S + "ForeArm", f"hand.{s}": S + "Hand"})
CHILD = {}
for s in "LR":
    CHILD.update({f"thigh.{s}": f"shin.{s}", f"shin.{s}": f"foot.{s}", f"arm.{s}": f"forearm.{s}", f"forearm.{s}": f"hand.{s}", f"foot.{s}": f"toe.{s}"})


def arc(a, b):
    a, b = a / np.linalg.norm(a), b / np.linalg.norm(b); c = np.cross(a, b); d = a @ b
    q = np.append(c, 1 + d); return Ro.from_quat(q / np.linalg.norm(q))


def retarget(bvh, rest, t0, t1):
    """World rotation deltas from the source are applied to the target rest pose."""
    b = B(f"{SRC}/bvh/{bvh}.bvh"); R, P = b.fk(4)
    i0, i1 = int(t0 * FPS), min(int(t1 * FPS), len(P)); n = {k: i for i, k in enumerate(b.n)}
    F = i1 - i0; W_ = [None] * len(NAMES); src = {}
    zero = np.zeros((len(b.n), 3))
    for j, p in enumerate(b.par):
        if p >= 0: zero[j] = zero[p] + b.off[j]
    for i, name in enumerate(NAMES):
        if name in CMU:
            r = R[n[CMU[name]]][i0:i1]
            if name in CHILD:
                c = CHILD[name]
                r = r * arc(rest[IDX[c]] - rest[i], zero[n[CMU[c]]] - zero[n[CMU[name]]])
            W_[i] = r
        else: W_[i] = W_[PAR[i]]
    loc = np.zeros((F, len(NAMES), 4))
    for i in range(len(NAMES)):
        loc[:, i] = (W_[i] if PAR[i] < 0 else W_[PAR[i]].inv() * W_[i]).as_quat()
    k = (rest[IDX["thigh.L"], 1] - rest[IDX["foot.L"], 1]) / np.linalg.norm(b.off[n["LeftLeg"]]) if False else None
    leg_s = np.linalg.norm(b.off[n["LeftLeg"]]) + np.linalg.norm(b.off[n["LeftFoot"]])
    leg_t = np.linalg.norm(rest[IDX["shin.L"]] - rest[IDX["thigh.L"]]) + np.linalg.norm(rest[IDX["foot.L"]] - rest[IDX["shin.L"]])
    hips = P[i0:i1, 0] * leg_t / leg_s
    return loc, hips


def fk(loc, hips, rest):
    F = len(loc); W_ = []; P = np.zeros((F, len(NAMES), 3))
    for i, p in enumerate(PAR):
        r = Ro.from_quat(loc[:, i])
        if p < 0: W_.append(r); P[:, i] = hips
        else: W_.append(W_[p] * r); P[:, i] = P[:, p] + W_[p].apply(rest[i] - rest[p])
    return W_, P


def ground(loc, hips, rest, clear):
    """Places the lowest body point on the floor, frame by frame but smoothly."""
    _, P = fk(loc, hips, rest)
    low = (P[..., 1] - clear).min(1)
    k = 9; pad = np.pad(low, k, "edge"); low = np.convolve(pad, np.ones(2 * k + 1) / (2 * k + 1), "valid")
    hips = hips.copy(); hips[:, 1] -= low
    return hips


def yaw(loc, hips, angle, origin):
    r = Ro.from_euler("y", angle); loc = loc.copy(); loc[:, 0] = (r * Ro.from_quat(loc[:, 0])).as_quat()
    return loc, r.apply(hips - origin)


def heading(loc): 
    f = Ro.from_quat(loc[:, 0]).apply([0, 0, 1]); return np.arctan2(f[..., 0], f[..., 2])


def slerp(a, b, t):
    b = np.where((a * b).sum(-1, keepdims=True) < 0, -b, b); q = a * (1 - t) + b * t
    return q / np.linalg.norm(q, axis=-1, keepdims=True)


def cycle(loc, hips, rest, lo, hi):
    """Cuts one stride out of a walk, removes travel and closes the seam."""
    W_, P = fk(loc, hips, rest); q = P - P[:, :1]; best = None
    for a in range(4, len(P) - lo - 6):
        for L in range(lo, min(hi, len(P) - a - 6)):
            if np.linalg.norm((hips[a + L] - hips[a])[[0, 2]]) < 7: continue
            e = np.abs(q[a:a + 3] - q[a + L:a + L + 3]).mean() + .05 * abs(hips[a, 1] - hips[a + L, 1])
            if best is None or e < best[0]: best = (e, a, L)
    e, a, L = best; d = hips[a + L] - hips[a]; ang = -np.arctan2(d[0], d[2])
    l, h = loc[a:a + L + 1].copy(), hips[a:a + L + 1].copy(); t = np.linspace(0, 1, L + 1)[:, None]
    h = h - t * (d * [1, 0, 1]); l, h = yaw(l, h, ang, h.mean(0) * [1, 0, 1])
    m = L // 2                                  # spread the residual over the second half
    for i in range(L + 1):
        s = max(0., (i - m) / (L - m)); s = s * s * (3 - 2 * s)
        l[i] = slerp(l[i], slerp(l[i], l[0], 1.), s * (1. if i == L else s)); h[i] = h[i] * (1 - s * s) + (h[0] if i == L else h[i] * (1 - s) + h[0] * s) * s * s
    print("   stride", L / FPS, "s", round(np.linalg.norm(d[[0, 2]]) / 10, 2), "m, error", round(e, 3))
    return l, h, np.linalg.norm(d[[0, 2]]) / 10 / (L / FPS)


def pingpong(l, h): return np.concatenate([l, l[-2::-1]]), np.concatenate([h, h[-2::-1]])


def curl(loc, amount, side="LR"):
    """Relaxed fingers; mocap has no finger data."""
    for s in side:
        sg = 1 if s == "L" else -1
        for a in range(2, 6):
            for b in range(1, 4):
                loc[:, IDX[f"finger{a}{b}.{s}"]] = Ro.from_euler("z", -sg * amount * (.6 + .12 * a)).as_quat()
    return loc


def both(name, amount): return [(f"{s}-{name}", amount) for s in "lr"]


def build(name, targets, skin, wear, clips, height, extra=None, cover=None, crop=False, faces=()):
    v = shaped(targets); heads = [shaped(targets + f["targets"]) for f in faces]
    ground_y = v[SK["joints"]["foot.L____tail"]].mean(0)[1] if "foot.L____tail" in SK["joints"] else 0
    body = np.unique(BASE[2][BASE[4] == "body"]); lift, size = v[body, 1].min(), height * 10 / (v[body, 1].max() - v[body, 1].min())
    v = (v - [0, lift, 0]) * size; heads = [(h - [0, lift, 0]) * size for h in heads]
    rest = np.array([joint(v, SK["bones"][b]["head"]) for b in ORDER]); rest[0] = (rest[IDX["thigh.L"]] + rest[IDX["thigh.R"]]) / 2 
    g = Glb(); S = .1
    local = np.array([(rest[i] - (rest[p] if p >= 0 else 0)) * S for i, p in enumerate(PAR)])
    ib = np.tile(np.eye(4), (len(NAMES), 1, 1)); ib[:, :3, 3] = -rest * S
    g.skeleton(NAMES, PAR, local, ib)
    hide = set(); parts = []
    for path, opt in wear:
        c = clothes(path, heads[opt["face"]] if "face" in opt else v); hide |= c["hide"] if opt.get("hide", True) else set(); parts.append((path, opt, c))
    hidden = np.zeros(len(v), bool); hidden[[i for i in hide if i < len(v)]] = True
    if extra: extra = extra(v, rest)
    if cover: hidden |= cover(v, rest)
    keep = (BASE[4] == "body") & ~hidden[BASE[2]].all(1)
    if crop:                                    # hidden skin is not shipped: flat tone everywhere but face, hands and neck
        from garments import raster
        _, hit = raster(BASE[1], BASE[3][keep], BASE[2][keep], [v], 512); mask = Image.fromarray((hit * 255).astype("uint8")).filter(ImageFilter.MaxFilter(9)).resize(skin.size)
        bare = lambda im, at: Image.composite(buzz(at, rest, im, crop == "beard").convert("RGB"), Image.new("RGB", im.size, (214, 172, 146)), mask)
        for f, h in zip(faces, heads): f["skin"] = bare(tone(f["skin"], f.get("tone", (1, 1, 1))), h)
        skin = bare(skin, v)
    m = g.material("skin", g.image(*enc(skin, 2048)), rough=.68)
    limb = sum(WM[:, i] for n, i in IDX.items() if n[:3] in ("arm", "for", "han", "fin")) > .5; limb = limb[BASE[2]].all(1)
    for k, f in enumerate(faces):
        emit(g, f"Head{k}", heads[k] * S, BASE[1], BASE[2][keep & ~limb], BASE[3][keep & ~limb], WM, g.material(f"face{k}", g.image(*enc(f["skin"], 2048)), rough=.68))
    for part, sel in (("Head", keep & ~limb), ("Hands", keep & limb))[1 if faces else 0:]: emit(g, part, v * S, BASE[1], BASE[2][sel], BASE[3][sel], WM, m)
    for path, opt, c in parts:
        d = opt.get("image") or tex(c["folder"], c["mat"], "diffuseTexture"); n = tex(c["folder"], c["mat"], "normalmapTexture")
        cut = opt.get("cut")
        if "solid" in opt: d = d.convert("RGBA"); flat = Image.new("RGBA", d.size, (*opt["solid"], 255)); flat.putalpha(d.getchannel("A")); d = flat
        d = d.convert("L").convert("RGB").filter(ImageFilter.GaussianBlur(3)) if opt.get("plain") else d; d = grime(d, opt.get("tint", (1, 1, 1)), opt.get("dirt", 0))
        m = g.material(path.split("/")[-2], g.image(*enc(d, opt.get("size", 1024), bool(cut))), g.image(*enc(n, 1024)) if n else None, opt.get("rough", .95), cut, bool(cut) or opt.get("double", False))
        w = c["w"]
        if "tilt" in opt:
            o = c["v"].mean(0); c["v"] = Ro.from_euler("x", opt["tilt"]).apply((c["v"] - o) * opt.get("grow", 1)) + o + np.array(opt.get("move", (0, 0, 0)))
        if opt.get("rigid"): w = np.zeros_like(w); w[:, IDX[opt["rigid"]]] = 1
        emit(g, opt["name"], c["v"] * S, c["vt"], c["fv"], c["ft"], w, m)
    for label, d in (extra or {}).items():
        m = g.material(label, g.image(*enc(d["im"], 1024)), g.image(*enc(d["nm"], 1024)) if d.get("nm") else None, d.get("rough", .92), None, d.get("double", False), (*d.get("color", (1, 1, 1)), 1))
        emit(g, label, d["v"] * S, d["vt"], d["fv"], d["ft"], d["w"], m)
    if crop == "beard": beard(g, v, rest)
    clear = np.array([1.05 if k == "hips" else .95 if k in("spine","spine1","chest","head","neck","neck1") else .55 if k[:3] in ("shi", "thi", "arm", "cla", "for") else rest[i, 1] if k[:3] in ("foo", "toe") else .3 for i, k in enumerate(NAMES)])
    for k in ("lid.L", "lid.R", "eye.L", "eye.R", "jaw"): clear[IDX[k]] = -9
    speeds = {}
    for cname, fn in clips.items():
        print(" ", cname); r = fn(rest, clear); l, h = r[:2]
        if len(r) > 2: speeds[cname] = round(float(r[2]), 3)
        g.animation(cname, FPS, l, h * S)
    g.save(f"{OUT}/{name}.glb"); json.dump(speeds, open(f"{OUT}/{name}_speeds.json", "w")); print(name, round(len(g.blob) / 1e6, 1), "MB", speeds)


def walk(src, t0, t1, lo, hi, fingers=.35):
    def f(rest, clear):
        l, h = retarget(src, rest, t0, t1); h = ground(l, h, rest, clear); l, h, s = cycle(l, h, rest, lo, hi); return curl(l, fingers), h, s
    return f


def hold(src, t0, t1, loop=False, face=True, fingers=.35, keep_travel=False, anchor=None):
    """Plain section; anchor is the time whose facing and place define the origin."""
    def f(rest, clear):
        l, h = retarget(src, rest, t0, t1); h = ground(l, h, rest, clear); k = int(((anchor if anchor is not None else t0) - t0) * FPS)
        if 0 <= k < len(l): al, ah = l[k:k + 1], h[k]
        else: al, q = retarget(src, rest, anchor, anchor + .2); al, ah = al[:1], q[0]
        l, h = yaw(l, h, -heading(al)[0], ah * [1, 0, 1])
        if loop: l, h = pingpong(l, h)
        return curl(l, fingers), h
    return f


def level(fn, target=-.04, ref=None):
    """Keeps the average gaze level: head marker offsets differ between actors."""
    def f(rest, clear):
        r = list(fn(rest, clear)); l = (ref or fn)(rest, clear)[0] if ref else r[0]
        W_, _ = fk(l, np.zeros((len(l), 3)), rest); d = W_[IDX["head"]].apply([0, 0, 1])
        fix = np.arcsin(np.clip(d[:, 1].mean(), -1, 1)) - target
        for b, k in (("neck", .3), ("neck1", .3), ("head", .4)):
            r[0][:, IDX[b]] = (Ro.from_quat(r[0][:, IDX[b]]) * Ro.from_euler("x", fix * k)).as_quat()
        return r
    return f


def calm(fn, keep=.3, slow=2):
    """A person at rest: the same pose with only a part of the actor's sway, played slower."""
    def f(rest, clear):
        l, h = fn(rest, clear)[:2]; l = np.where((l * l[:1]).sum(-1, keepdims=True) < 0, -l, l); m = l.mean(0, keepdims=True); m /= np.linalg.norm(m, axis=-1, keepdims=True)
        l = slerp(np.repeat(m, len(l), 0), l, keep); h = h.mean(0) + (h - h.mean(0)) * keep
        t = np.linspace(0, len(l) - 1, (len(l) - 1) * slow + 1); i = np.minimum(t.astype(int), len(l) - 2); k = (t - i)[:, None]
        l, h = slerp(l[i], l[i + 1], k[..., None]), h[i] * (1 - k) + h[i + 1] * k; return l, ground(l, h, rest, clear)
    return f


def frame(f, n):
    """Rotation whose columns are a direction, a normal made square to it, and their cross product."""
    f = f / np.linalg.norm(f); n = n - f * (n @ f); n /= np.linalg.norm(n); return Ro.from_matrix(np.stack([f, n, np.cross(f, n)], 1))


def grip(rest, s):
    """Rest frame of a hand: along the fingers, out of the palm."""
    w, m, i, o = (rest[IDX[f"{k}.{s}"]] for k in ("hand", "finger31", "finger21", "finger51")); f = m - w; n = np.cross(f, o - i) * (-1 if s == "L" else 1)
    return frame(f, n)


def set_arm(W_, i, rest, s, upper, fore, fingers, palm):
    """World rotations of one arm for frame i; the turn of the palm is shared by the forearm."""
    a, e, h = (IDX[f"{k}.{s}"] for k in ("arm", "forearm", "hand")); W_[a][i] = arc(rest[e] - rest[a], upper); F = arc(rest[h] - rest[e], fore); H = frame(fingers, palm) * grip(rest, s).inv()
    t = (H * F.inv()).as_rotvec(); d = fore / np.linalg.norm(fore); W_[e][i] = Ro.from_rotvec(d * (t @ d) * .5) * F; W_[h][i] = H


def relocal(l, W_):
    """Local rotations from edited world ones; untouched bones (fingers, lids) keep theirs."""
    l = l.copy()
    for k in ("arm", "forearm", "hand", "thigh", "shin", "foot"):
        for s in "LR":
            i = IDX[f"{k}.{s}"]; l[:, i] = (Ro.concatenate(W_[PAR[i]]).inv() * Ro.concatenate(W_[i])).as_quat()
    return l


def easy(fn):
    """Walking and running: palms face the thighs whatever the actor's wrist markers said."""
    def f(rest, clear):
        o = list(fn(rest, clear)); l, h = o[:2]; W0, P = fk(l, h, rest); W_ = [list(w) for w in W0]
        for i in range(len(l)):
            side = W0[IDX["chest"]][i].apply([1, 0, 0])
            for s, g in (("L", 1), ("R", -1)):
                a, e, w = (P[i, IDX[f"{k}.{s}"]] for k in ("arm", "forearm", "hand")); set_arm(W_, i, rest, s, e - a, w - e, w - e, -g * side - np.array([0, .25, 0]))
        o[0] = relocal(l, W_); return tuple(o)
    return f


def stand(fn, pose="hang"):
    """At ease: feet under the hips, weight on one leg; arms hang, warm at a fire or hold the straps."""
    def f(rest, clear):
        l, h = fn(rest, clear)[:2]; W0, P = fk(l, h, rest); W_ = [list(w) for w in W0]; j = lambda n: rest[IDX[n]]
        for s, g in (("L", 1), ("R", -1)):
            t, k, a = j(f"thigh.{s}"), j(f"shin.{s}"), j(f"foot.{s}"); bend = .1 if s == "L" else .0
            up = arc(k - t, np.array([g * .035, -1, .04 + bend * 1.4])); lo = arc(a - k, np.array([g * .03, -1, -.05 - bend * 1.5])); ft = Ro.from_euler("y", g * (.28 if s == "L" else .16))
            sh = P[0, IDX[f"arm.{s}"]]; A, B_ = (np.linalg.norm(j(f"{y}.{s}") - j(f"{x}.{s}")) for x, y in (("arm", "forearm"), ("forearm", "hand")))
            if pose == "hang": u, v_, fi, pa = [g * .13, -1, -.03], [g * .02, -1, .2], [0, -1, .16], [-g, 0, -.3]
            else:
                goal, pole = {"warm": ([g * .95, 10.6 + g * .15, 4.1], [g * .7, -1, -.4]), "straps": ([g * 1.62, 11.9 + g * .25, 1.7], [g * .3, -1, -.15])}[pose]; goal, pole = np.array(goal), np.array(pole)
                d = goal - sh; q = min(np.linalg.norm(d), A + B_ - .05); d /= np.linalg.norm(d); x = (A * A + q * q - B_ * B_) / (2 * A * q); pole = pole - d * (pole @ d); pole /= np.linalg.norm(pole)
                u = d * A * x + pole * A * np.sqrt(max(0, 1 - x * x)); v_ = d * q - u; fi, pa = ([-g * .1, .25, 1], [0, -.8, .6]) if pose == "warm" else ([-g * .35, .95, .2], [-g * .75, .1, -.8])
            for i in range(len(l)): set_arm(W_, i, rest, s, np.array(u, float), np.array(v_, float), np.array(fi, float), np.array(pa, float)); W_[IDX[f"thigh.{s}"]][i] = up; W_[IDX[f"shin.{s}"]][i] = lo; W_[IDX[f"foot.{s}"]][i] = ft
        l = relocal(l, W_); l = curl(l, .85) if pose == "straps" else curl(l, .12 if pose == "warm" else .3); h = h * [0, 1, 0]
        return l, ground(l, h, rest, clear)
    return f


def tone(im, c): return Image.fromarray(np.clip(np.asarray(im.convert("RGB")) * np.array(c), 0, 255).astype("uint8"))


def beard(g, v, rest):
    """Own beard: the face surface below the cheek line, grown at runtime by the fur shader (see build_dog.py for the layout)."""
    from garments import noise
    f = BASE[2][(BASE[4] == "body") & ((WM[:, IDX["head"]] + WM[:, IDX["jaw"]])[BASE[2]].min(1) > .3)]
    if f.shape[1] == 4: f = np.concatenate([f[:, [0, 1, 2]], f[:, [0, 2, 3]]])
    ids, f = np.unique(f, return_inverse=True); f = f.reshape(-1, 3); p, W = v[ids], WM[ids]
    e, h = rest[IDX["eye.L"]], rest[IDX["head"]]
    near = lambda q: (q[:, 1] - e[1] < .1) & (q[:, 1] - e[1] > -2) & (q[:, 2] - h[2] > -.3)
    f = f[near(p)[f].any(1)]
    for _ in range(2):                          # finer edge for the lips and the cheek line
        s = np.sort(np.concatenate([f[:, [0, 1]], f[:, [1, 2]], f[:, [2, 0]]]), 1); u, inv = np.unique(s, axis=0, return_inverse=True); inv = inv.ravel()
        a, b, c = (inv[i * len(f):(i + 1) * len(f)] + len(p) for i in range(3)); p = np.concatenate([p, p[u].mean(1)]); W = np.concatenate([W, W[u].mean(1)])
        f = np.concatenate([np.stack(t, 1) for t in ((f[:, 0], a, c), (a, f[:, 1], b), (c, b, f[:, 2]), (a, b, c))])
    n = np.zeros_like(p); fn = np.cross(p[f[:, 1]] - p[f[:, 0]], p[f[:, 2]] - p[f[:, 0]])
    for i in range(3): np.add.at(n, f[:, i], fn)
    n /= np.linalg.norm(n, axis=1, keepdims=True) + 1e-9
    x, y, z = np.abs(p[:, 0]), p[:, 1] - e[1], p[:, 2] - h[2]; no = noise(p, 4, 9)
    up = np.interp(x, [0, .3, .38, .6, .8], [-.53, -.58, -.66, -.42, -.05]) + no * .04; lips = np.clip(((x / .27) ** 2 + ((y + .73) / .075) ** 2 - .8) / .7, 0, 1)
    t = np.clip((up - y) / .16, 0, 1) * np.clip((y + 1.5) / .35, 0, 1) * np.clip((z + .05) / .35, 0, 1) * lips * ~((x > .74) & (y > -.6))
    long_ = .011 + .017 * np.clip((-.8 - y) / .25, 0, 1) * np.clip(1 - x / .75, 0, 1); hair = t * long_ * (1 + .25 * no)
    grey = np.clip(.45 + .4 * noise(p, 3, 5) + .35 * np.clip(1 - x / .3, 0, 1), 0, 1)[:, None]; col = np.array([.17, .125, .095]) * (1 - grey) + np.array([.42, .39, .36]) * grey
    on = (hair[f] > .001).any(1); ids, f = np.unique(f[on], return_inverse=True); f = f.reshape(-1, 3); p, n, W, hair, col = p[ids] * .1, n[ids], W[ids], hair[ids], col[ids]
    top = np.argsort(-W, 1)[:, :4]; tw = np.take_along_axis(W, top, 1); tw /= tw.sum(1, keepdims=True)
    g.mesh("Beard", p, n, p[:, :2], f, top, tw, g.material("beard", None, None, .9), np.stack([p[:, 2], hair], 1), np.concatenate([col, np.ones((len(col), 1))], 1)); print("beard", len(p), len(f))


def buzz(v, rest, skin, beard=False):
    """Close-cropped scalp painted into the skin; longer hair covers it."""
    from garments import raster, noise
    m = (BASE[4] == "body") & ((WM[:, IDX["head"]] + (WM[:, IDX["jaw"]] if beard else 0))[BASE[2]].min(1) > .5); k = 1024; a, hit = raster(BASE[1], BASE[3][m], BASE[2][m], [v], k)
    e = rest[IDX["eye.L"]]; x, y, z = np.abs(a[..., 0]), a[..., 1] - e[1], a[..., 2] - rest[IDX["head"]][2]; front = e[2] - rest[IDX["head"]][2]
    line_ = np.interp(z, [-1.2, -.1, .25, front - .75, front - .5, front + .4], [-.75, -.45, -.1, .25, .75, .82]) - .12 * noise(a[..., :3].reshape(-1, 3), 3, 4).reshape(k, k) * .4
    t = np.clip((y - line_) / .12, 0, 1) * hit; ear = (x > .74) & (np.abs(z - .02) < .3) & (y < .1) & (y > -.6); t = np.where(ear, 0, t)
    if beard:
        n = noise(a[..., :3].reshape(-1, 3), 4, 9).reshape(k, k) * .05; up = np.interp(x, [0, .3, .38, .6, .8], [-.5, -.56, -.62, -.4, .0]) + n; lips = (x / .27) ** 2 + ((y + .73) / .085) ** 2 < 1
        t = np.maximum(t, .92 * np.clip((up - y) / .1, 0, 1) * np.clip((y + 1.5) / .3, 0, 1) * np.clip((z + .1) / .3, 0, 1) * ~lips * hit * ~ear)
    im = np.asarray(skin.convert("RGB")).astype(float); w = np.asarray(Image.fromarray((t * 255).astype("uint8")).resize(skin.size, Image.BICUBIC)).astype(float)[..., None] / 255
    r = np.random.default_rng(2).random(im.shape[:2])[..., None]; return Image.fromarray(np.clip(im * (1 - w) + w * (im * .28 + np.array([30, 24, 19]) + 34 * r), 0, 255).astype("uint8"))


sys_skin = lambda n: Image.open(io.BytesIO(read(n)))
if __name__ == "__main__":
    P = "clothes/{0}/{0}.mhclo".format
    sit = calm(hold("114_11", 2.2, 4.4, True, anchor=3.2), .15, 3)
    dweller = dict(
        lay=level(hold("114_11", 8.6, 10.6, True, anchor=3.2), ref=sit), rise=level(hold("114_11", 10.6, 21.4, anchor=20.8), ref=sit),
        sit_up=level(hold("114_11", 3.2, 8.6, anchor=3.2), ref=sit), sit=level(sit), idle=level(calm(hold("77_02", 1, 6.5, True)), -.1),
        walk=level(walk("91_27", 1, 22, 28, 60), -.14), talk=level(hold("18_08", 9, 14.5, True)), upset=level(hold("18_10", .8, 5, True)))
    calm_boy = calm(hold("77_02", 1, 6.5, True), .22)
    digger = dict(idle=level(stand(calm_boy)), warm=level(stand(calm_boy, "warm")), straps=level(stand(calm_boy, "straps")), walk=level(easy(walk("136_21", .4, 4.8, 26, 42))), run=level(easy(walk("02_03", .1, 1.45, 16, 27))),
        crouch_walk=level(easy(walk("136_09", 2, 9.3, 26, 54))), crouch=level(easy(hold("136_09", 1.9, 2.3, True))), pickup=hold("115_06", .2, 1.4))
    which = sys.argv[3:] or ["dweller", "digger"]
    if "dweller" in which:
        from teen import outfit, covered
        old = outfit(IDX, WM, BASE); worn = dict(Puffer=(.2, .22, .27), PufferRib=(.35, .36, .4), Sweats=(.2, .19, .17), SweatsRib=(.2, .19, .17), Beanie=(.24, .13, .1))
        def used(v, rest):
            o = {k: d for k, d in old(v, rest).items() if k in worn}
            for k, d in o.items(): d["color"] = (1, 1, 1); d["rough"] = .95; d["im"] = grime(d["im"], [c / .55 for c in worn[k]], .7, 8)
            return o
        build("dweller", [("caucasian-male-old", .7), ("caucasian-male-young", .3), ("universal-male-old-averagemuscle-averageweight", .3), ("universal-male-old-averagemuscle-minweight", .4)],
            sys_skin("skins/old_caucasian_male/old_lightskinned_male_diffuse.png"), [
            (P("shoes03"), dict(name="Shoes", tint=(.8, .68, .55), dirt=.6)),
            ("eyes/high-poly/high-poly.mhclo", dict(name="Eyes", image=sys_skin("eyes/materials/grey_eye.png"), rough=.15, hide=False, cut=.5)),
            ("eyebrows/eyebrow009/eyebrow009.mhclo", dict(name="Brows", cut=.35, solid=(96, 86, 76), hide=False))], dweller, 1.72, used, covered(IDX, WM), crop="beard")
    if "digger" in which:
        from teen import outfit, covered
        # Four classmates: own bones, skin, eyes and brows on one body.
        faces = [
            dict(targets=[("head-oval", .6), ("head-scale-horiz-decr", .3), ("nose-width1-decr", .6), ("nose-scale-vert-incr", .35), ("chin-width-decr", .6), ("mouth-scale-horiz-decr", .35), ("eyebrows-trans-up", .4)] + both("cheek-volume-decr", .5) + both("eye-scale-incr", .25),
                 skin="young_caucasian_male/young_lightskinned_male_diffuse", eyes="grey", brow="008", rgb=(92, 70, 50)),
            dict(targets=[("head-round", .7), ("head-fat-incr", .3), ("head-scale-horiz-incr", .12), ("nose-point-up", .8), ("nose-scale-vert-decr", .6), ("nose-width3-incr", .6), ("chin-height-decr", .5), ("mouth-lowerlip-volume-incr", .5), ("mouth-angles-up", .4)] + both("cheek-volume-incr", .45) + both("eye-trans-out", .3),
                 skin="young_caucasian_male2/young_lightskinned_male_diffuse2", eyes="brownlight", brow="012", rgb=(120, 88, 58), tone=(1.03, .97, .95)),
            dict(targets=[("head-triangular", .45), ("head-age-decr", .5), ("head-scale-vert-incr", .12), ("nose-hump-incr", .35), ("nose-scale-depth-incr", .35), ("nose-scale-vert-incr", .25), ("chin-width-decr", .5), ("eyebrows-angle-up", .7), ("eyebrows-trans-up", .5), ("mouth-scale-horiz-incr", .3), ("mouth-angles-up", .3)] + both("ear-wing-incr", 1.) + both("ear-scale-incr", .5) + both("eye-scale-incr", .3) + both("cheek-volume-decr", .4),
                 skin="young_caucasian_male/young_lightskinned_male_diffuse", eyes="bluegreen", brow="010", rgb=(140, 108, 72), tone=(1.05, 1.02, .99)),
            dict(targets=[("head-age-decr", .3), ("head-square", .3), ("head-scale-horiz-incr", .3), ("nose-width1-incr", .7), ("nose-curve-concave", .5), ("nose-width2-incr", .4), ("chin-jaw-drop-decr", .4), ("mouth-scale-horiz-incr", .4), ("eyebrows-angle-up", .1)] + both("cheek-bones-incr", 1.) + both("eye-eyefold-down", .8) + both("eye-height2-decr", .5) + both("eye-corner2-up", .6),
                 skin="young_asian_male/young_lightskinned_male_diffuse3", eyes="brown", brow="001", rgb=(30, 24, 20), tone=(1.02, 1., .97))]
        hair = lambda n, label, tint, face, cut=.42: (f"hair/{n}/{n}.mhclo", dict(name=label, cut=cut, tint=tint, hide=False, face=face))
        looks = [w for k, f in enumerate(faces) for w in (
            ("eyes/high-poly/high-poly.mhclo", dict(name=f"Eyes{k}", image=sys_skin(f"eyes/materials/{f['eyes']}_eye.png"), rough=.15, hide=False, cut=.5, tint=(.86, .8, .74), face=k, size=512)),
            (f"eyebrows/eyebrow{f['brow']}/eyebrow{f['brow']}.mhclo", dict(name=f"Brows{k}", cut=.3, solid=f["rgb"], hide=False, face=k, size=512)))]
        for f in faces: f["skin"] = sys_skin(f"skins/{f['skin']}.png")
        build("digger", [("caucasian-male-child", .55), ("caucasian-male-young", .45), ("universal-male-child-averagemuscle-minweight", .3), ("universal-male-young-averagemuscle-averageweight", .2), ("universal-male-young-averagemuscle-minweight", .25)],
            sys_skin("skins/young_caucasian_male/young_lightskinned_male_diffuse.png"), [
            (P("shoes05"), dict(name="Shoes", tint=(.62, .62, .64), dirt=.45, plain=True))] + looks + [
            hair("short03", "HairFringe", (1.0, .92, .8), 0), hair("short01", "HairShort", (1.6, 1.35, 1.1), 2), hair("short02", "HairMessy", (.42, .38, .36), 3)],
            digger, 1.73, outfit(IDX, WM, BASE), covered(IDX, WM), crop="buzz", faces=faces)
