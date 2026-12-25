"""Loose clothes grown from the body surface: hoodie, track jacket, puffer, joggers, beanie, school backpack.
Lengths are decimetres (MakeHuman units). Texture and normals are baked from functions of the rest position."""
import os
import numpy as np
from PIL import Image, ImageDraw, ImageFilter, ImageFont
from scipy.sparse import coo_matrix, diags

UP = np.array([0, 1., 0])


def smooth_matrix(f, n):
    e = np.concatenate([f[:, [0, 1]], f[:, [1, 2]], f[:, [2, 0]]]); e = np.concatenate([e, e[:, ::-1]])
    a = coo_matrix((np.ones(len(e)), (e[:, 0], e[:, 1])), shape=(n, n)).tocsr(); a.data[:] = 1
    return diags(1 / np.maximum(np.asarray(a.sum(1)).ravel(), 1)) @ a


def normals(v, f):
    n = np.zeros_like(v); c = np.cross(v[f[:, 1]] - v[f[:, 0]], v[f[:, 2]] - v[f[:, 0]])
    for k in range(3): np.add.at(n, f[:, k], c)
    return n / np.maximum(np.linalg.norm(n, axis=1, keepdims=True), 1e-9)


def border(f, n):
    e = np.sort(np.concatenate([f[:, [0, 1]], f[:, [1, 2]], f[:, [2, 0]]]), 1)
    u, c = np.unique(e, axis=0, return_counts=True); b = np.zeros(n, bool); b[u[c == 1].ravel()] = True
    return b


def split(v, vt, f, ft, *extra):
    """One midpoint subdivision; every attribute is interpolated."""
    def mid(idx, arrs):
        e = np.concatenate([idx[:, [0, 1]], idx[:, [1, 2]], idx[:, [2, 0]]]); s = np.sort(e, 1)
        u, inv = np.unique(s, axis=0, return_inverse=True); inv = inv.ravel(); n = len(arrs[0]); m = len(idx)
        out = [np.concatenate([a, (a[u[:, 0]] + a[u[:, 1]]) / 2]) for a in arrs]
        a, b, c = inv[:m] + n, inv[m:2 * m] + n, inv[2 * m:] + n
        return out, np.concatenate([np.stack([idx[:, 0], a, c], 1), np.stack([a, idx[:, 1], b], 1), np.stack([c, b, idx[:, 2]], 1), np.stack([a, b, c], 1)])
    g, f2 = mid(f, [v, *extra]); (t,), ft2 = mid(ft, [vt])
    return g[0], t, f2, ft2, *g[1:]


def noise(p, freq, seed, n=14):
    """Smooth random field from plane waves, about -1..1."""
    r = np.random.default_rng(seed); k = r.normal(size=(n, 3)) * freq; ph = r.random(n) * 6.28
    return np.sin(p @ k.T + ph).sum(-1) / np.sqrt(n / 2) / 1.6


def folds(p, freq, seed, sharp=2.5):
    """Ridged folds: soft crests and tight valleys."""
    q = p + .35 * np.stack([noise(p, freq * .5, seed + i) for i in range(1, 4)], -1)
    return 1 - np.abs(noise(q, freq, seed)) ** (1 / sharp) * 2


def raster(vt, ft, f, attrs, size):
    """Interpolates vertex attributes into texture space."""
    out = np.zeros((size, size, sum(a.shape[1] for a in attrs)), np.float32); hit = np.zeros((size, size), bool); A = np.concatenate(attrs, 1)
    T = np.stack([vt[:, 0] * size, (1 - vt[:, 1]) * size], 1)
    for t, g in zip(ft, f):
        a, b, c = T[t]; lo = np.floor(np.minimum(np.minimum(a, b), c)).astype(int) - 1; hi = np.ceil(np.maximum(np.maximum(a, b), c)).astype(int) + 1
        lo = np.clip(lo, 0, size - 1); hi = np.clip(hi, 0, size); d = (b[0] - a[0]) * (c[1] - a[1]) - (c[0] - a[0]) * (b[1] - a[1])
        if abs(d) < 1e-9 or (hi <= lo).any(): continue
        x, y = np.meshgrid(np.arange(lo[0], hi[0]) + .5, np.arange(lo[1], hi[1]) + .5)
        w1 = ((x - a[0]) * (c[1] - a[1]) - (c[0] - a[0]) * (y - a[1])) / d; w2 = ((b[0] - a[0]) * (y - a[1]) - (x - a[0]) * (b[1] - a[1])) / d; w0 = 1 - w1 - w2
        tol = -.7 / max(np.sqrt(abs(d)), 1); m = (w0 >= tol) & (w1 >= tol) & (w2 >= tol)
        if m.any():
            yy, xx = y[m].astype(int), x[m].astype(int); out[yy, xx] = np.stack([w0[m], w1[m], w2[m]], 1) @ A[g]; hit[yy, xx] = True
    return out, hit


def bake(vt, ft, f, attrs, size, paint):
    """paint(attributes) -> colour, height in dm. Returns diffuse and normal images."""
    size = size // int(os.environ.get("QUICK", 1))
    a, hit = raster(vt, ft, f, attrs, size); col = np.zeros((size, size, 3)); h = np.zeros((size, size))
    c, hh = paint(a[hit]); col[hit] = c; h[hit] = hh
    P = a[..., :3]; ok = hit & np.roll(hit, 1, 0) & np.roll(hit, -1, 0) & np.roll(hit, 1, 1) & np.roll(hit, -1, 1); g = []
    for ax in (1, 0):
        dh = np.roll(h, -1, ax) - np.roll(h, 1, ax); dl = np.linalg.norm(np.roll(P, -1, ax) - np.roll(P, 1, ax), axis=-1)
        g.append(np.where(ok & (dl > 1e-5) & (dl < .5), dh / np.maximum(dl, 1e-5), 0))
    n = np.stack([-g[0], g[1], np.ones_like(h)], -1); n /= np.linalg.norm(n, axis=-1, keepdims=True)
    im = Image.fromarray((np.clip(col, 0, 1) * 255).astype("uint8")); m = Image.fromarray((hit * 255).astype("uint8")); back = im
    for r in (2, 4, 8): back = Image.composite(back, back.filter(ImageFilter.MaxFilter(2 * r + 1)), m if r == 2 else m.filter(ImageFilter.MaxFilter(2 * r - 3)))
    return back, Image.fromarray(((n * .5 + .5) * 255).astype("uint8"))


def tube(path, radius, rn=10, flat=None, closed=False):
    """Swept band. flat = (normals, thickness) makes a strap."""
    path = np.asarray(path, float); n = len(path)
    t = np.roll(path, -1, 0) - np.roll(path, 1, 0) if closed else np.gradient(path, axis=0); t /= np.linalg.norm(t, axis=1, keepdims=True)
    if flat is not None: a = flat - (flat * t).sum(1, keepdims=True) * t
    else: a = np.cross(t, [0.3, 1, .2])
    a /= np.linalg.norm(a, axis=1, keepdims=True); b = np.cross(t, a); an = np.linspace(0, 2 * np.pi, rn + 1)
    ra, rb = radius if isinstance(radius, tuple) else (radius, radius); c, s = np.cos(an), np.sin(an)
    if flat is not None: c, s = np.sign(c) * np.abs(c) ** .5, np.sign(s) * np.abs(s) ** .5
    v = path[:, None] + a[:, None] * c[None, :, None] * np.reshape(ra, (-1, 1, 1)) + b[:, None] * s[None, :, None] * np.reshape(rb, (-1, 1, 1))
    L = np.append(0, np.cumsum(np.linalg.norm(np.diff(path, axis=0), axis=1)))
    uv = np.stack(np.broadcast_arrays(np.linspace(0, 1, rn + 1)[None], L[:, None] / max(L[-1], 1e-6)), -1)
    if closed: v = np.concatenate([v, v[:1]]); uv = np.concatenate([uv, uv[:1] * [1, 0] + [0, 1]]); n += 1
    i, j = np.meshgrid(np.arange(n - 1), np.arange(rn), indexing="ij"); q = i * (rn + 1) + j; q = q.ravel(); w = rn + 1
    return v.reshape(-1, 3), uv.reshape(-1, 2), np.concatenate([np.stack([q, q + 1, q + w], 1), np.stack([q + 1, q + w + 1, q + w], 1)])


def join(parts):
    v, t, f, k = [], [], [], 0
    for a, b, c in parts: v.append(a); t.append(b); f.append(c + k); k += len(a)
    return np.concatenate(v), np.concatenate(t), np.concatenate(f)


def orient(v, f, centre):
    """Makes faces look away from the nearest centre point."""
    c = v[f].mean(1); n = np.cross(v[f[:, 1]] - v[f[:, 0]], v[f[:, 2]] - v[f[:, 0]]); out = ((c - centre(c)) * n).sum()
    return f if out > 0 else f[:, ::-1]


class Wardrobe:
    def __init__(self, v, rest, idx, wm, base):
        self.v, self.rest, self.I, self.W, self.base = v, rest, idx, wm, base
        self.body = base[4] == "body"; self.arm = {}
        self.wa = sum(wm[:, i] for n, i in idx.items() if n[:3] in ("arm", "for", "han", "fin")); self.head = wm[:, idx["head"]] + wm[:, idx["jaw"]] + wm[:, idx["neck1"]] + sum(wm[:, i] for n, i in idx.items() if n[:3] in ("lid", "eye"))
        t = np.zeros(len(v)); l = np.zeros(len(v))
        for s, sg in (("L", 1), ("R", -1)):
            m = np.sign(v[:, 0]) == sg; a, b, c = (rest[idx[f"{n}.{s}"]] for n in ("arm", "forearm", "hand"))
            u = ((v - a) @ (b - a)) / ((b - a) @ (b - a)); w = ((v - b) @ (c - b)) / ((c - b) @ (c - b)); t[m] = np.where(w > 0, 1 + w, np.minimum(u, 1))[m]
            a, b, c = (rest[idx[f"{n}.{s}"]] for n in ("thigh", "shin", "foot")); w = (b[1] - v[:, 1]) / (b[1] - c[1]); u = (a[1] - v[:, 1]) / (a[1] - b[1]); l[m] = np.where(w > 0, 1 + w, u)[m]
        self.t, self.l = t, l                                  # 0..1 upper limb, 1..2 lower limb

    def body_v(self):
        m = np.zeros(len(self.v), bool); m[self.base[2][self.body].ravel()] = True; return m

    def shell(self, mask, offset, loops=12, keep=.55):
        """Offsets a body region, relaxes anatomy away and keeps clear of the skin."""
        f = self.base[2][self.body & mask[self.base[2]].all(1)]; ft = self.base[3][self.body & mask[self.base[2]].all(1)]
        used, inv = np.unique(f, return_inverse=True); f = inv.reshape(-1, 3); tu, ti = np.unique(ft, return_inverse=True)
        p = self.v[used]; n = normals(self.v, self.base[2][self.body])[used]; off = offset[used][:, None]; M = smooth_matrix(f, len(p)); b = border(f, len(p))
        for _ in range(6): n = M @ n
        n /= np.linalg.norm(n, axis=1, keepdims=True); q = p + n * off; edge = q.copy()
        for _ in range(loops):
            q = .45 * q + .55 * (M @ q); q[b] = edge[b] * .7 + q[b] * .3
            d = ((q - p) * n).sum(1, keepdims=True); q += n * np.maximum(off * keep - d, 0)
        return dict(v=q, f=f, vt=self.base[1][tu], ft=ti.reshape(-1, 3), w=self.W[used], used=used)

    def finish(self, s, height, paint, size=1024):
        """Subdivides, adds folds and bakes colour."""
        u = s["used"]; at = np.stack([self.t[u], self.wa[u], self.l[u]], 1); v, vt, f, ft, w, at = split(s["v"], s["vt"], s["f"], s["ft"], s["w"], at)
        n = normals(v, f); flat = v.copy(); v = v + n * height(np.concatenate([v, at], 1))[:, None]
        im, nm = bake(vt, ft, f, [flat, at], size, paint)
        return dict(v=v, vt=vt, fv=f, ft=ft, w=w, im=im, nm=nm)

    def nearest(self, p, s):
        from scipy.spatial import cKDTree
        d, i = cKDTree(s["v"]).query(p, k=6); k = 1 / (d + .05); return (s["w"][i] * k[..., None]).sum(1) / k.sum(1)[:, None]

    def limb(self, a, b):
        """Bare skin around a wrist or ankle."""
        m = self.body_v() & (self.W[:, self.I[a]] + self.W[:, self.I[b]] > .4); return dict(v=self.v[m])

    def ring(self, s, centre, axis, width, thick, bins=40, grow=.0):
        """Ribbed band hugging a sleeve or trouser end: (points, uv, faces)."""
        axis = axis / np.linalg.norm(axis); q = s["v"] - centre; h = q @ axis; m = np.abs(h) < .3; q = q[m] - h[m][:, None] * axis
        a = np.cross(axis, [0, 0, 1.]); a /= np.linalg.norm(a); b = np.cross(axis, a); an = np.arctan2(q @ b, q @ a); r = np.linalg.norm(q, axis=1); keep = r < np.median(r) * 1.7; an, r = an[keep], r[keep]
        g = np.linspace(-np.pi, np.pi, bins, endpoint=False); d = np.abs((an[None] - g[:, None] + np.pi) % (2 * np.pi) - np.pi); rr = np.array([r[x < .35].mean() if (x < .35).any() else np.median(r) for x in d])
        rr = (np.roll(rr, 1) + rr + np.roll(rr, -1)) / 3 + grow; pts = centre + (np.cos(g) * rr)[:, None] * a + (np.sin(g) * rr)[:, None] * b
        return tube(pts, (thick, width / 2), 10, flat=pts - centre, closed=True)


def rib(size=256, tone=.8, count=48):
    u = np.linspace(0, count * 2 * np.pi, size); h = np.sin(u); c = tone * (.86 + .14 * h); im = np.repeat(np.repeat(c[:, None, None], size, 1), 3, 2)
    n = np.zeros((size, size, 3)); n[..., 1] = -.5 * np.cos(u)[:, None]; n[..., 2] = 1; n /= np.linalg.norm(n, axis=-1, keepdims=True)
    return Image.fromarray((im * 255).astype("uint8")), Image.fromarray(((n * .5 + .5) * 255).astype("uint8"))


def weave(p, seed=0): return .97 + .05 * noise(p, 9, 91 + seed) + .035 * np.random.default_rng(seed).normal(size=len(p))


def line(d, w): return np.exp(-(d / w) ** 2)
