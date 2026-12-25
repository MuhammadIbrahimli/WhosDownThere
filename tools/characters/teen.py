"""What a Russian schoolboy wears to climb behind the garages: hoodie, olympic jacket, puffer, joggers, beanie, school backpack."""
import numpy as np
from garments import *

GREY = np.array([.62, .62, .62])


def mixcol(c, new, m): return c * (1 - m[:, None]) + np.asarray(new, float) * m[:, None]


def outfit(I, WM, BASE):
    def make(v, rest):
        D = Wardrobe(v, rest, I, WM, BASE); out = {}; J = lambda n: rest[I[n]]
        hipy, neck = J("thigh.L")[1], J("neck"); hem, waist = hipy + .15, hipy + .95; ch = J("chest")
        arm_f = lambda t: np.clip(1 - np.abs(t - 1) / .45, 0, 1); sleeve_end = lambda t: np.clip((t - 1.55) / .35, 0, 1) * (t < 1.97)
        # ---- tops
        wrist = np.where(D.wa > .5, D.t < 1.97, True); fingers = sum(WM[:, i] for n, i in I.items() if n[:6] == "finger" or n[:4] == "hand") > .55
        slope = v[:, 1] - neck[1] + .42 * (v[:, 2] - neck[2])                    # collar is lower at the throat
        top = wrist & ~fingers & (D.head < .5) & (slope < .62) & ((v[:, 1] > hem) | (D.wa > .5))
        torso = 1 - np.clip(D.wa * 1.4, 0, 1)
        sy = v[:, 1]; blouse = np.exp(-((sy - hem - .55) / .5) ** 2) * torso
        base_off = .2 + .22 * blouse + .1 * torso * (sy < ch[1]) + .12 * D.wa * np.clip((D.t - .1) * 2, 0, 1) + (.14 * np.exp(-((D.t - 1.78) / .12) ** 2) - .2 * np.clip((D.t - 1.86) / .1, 0, 1)) * D.wa

        def tops_h(k, seed):
            def h(a):
                p, t, w = a[:, :3], a[:, 3], np.clip(a[:, 4] * 1.4, 0, 1); lim = arm_f(t) + 1.3 * sleeve_end(t)
                cuffs = np.sin(t * 34 + 2.5 * noise(p, 1.3, seed)) * .055 * lim * w
                body = (1 - w) * (.075 * folds(p * [1, .8, 1], .95, seed + 5) * (.5 + np.exp(-((p[:, 1] - hem - .7) / .9) ** 2)) + .04 * noise(p * [1, 2.2, 1], 1.1, seed + 9))
                return k * (cuffs + body + w * .04 * noise(p, 1.6, seed + 2))
            return h

        def fine(a, seed):
            p, t, w = a[:, :3], a[:, 3], np.clip(a[:, 4] * 1.4, 0, 1); lim = .25 + arm_f(t) + sleeve_end(t)
            return .035 * folds(p, 2.1, seed) * (w * lim + (1 - w) * .55) + .012 * noise(p, 5, seed + 3)

        def seams(p, t, w):
            sh = line(w - .62, .035); return sh

        def hoodie(a):
            p, t, w = a[:, :3], a[:, 3], a[:, 4]; h = fine(a, 11); s = seams(p, t, w); front = p[:, 2] > neck[2]
            y = p[:, 1] - hem; x = np.abs(p[:, 0]); edge = 1.25 - np.clip(y - .5, 0, 1.2) * .42                   # kangaroo pocket
            pocket = front & (y < 1.75) & (x < edge) & (w < .4); d = np.minimum(np.abs(x - edge) * (y < 1.75), np.where(x < edge, np.abs(y - 1.75), 9)) * 1.; d = np.where(front & (w < .4) & (y < 1.8), d, 9)
            c = np.repeat((GREY * 1.0)[None], len(p), 0) * weave(p, 1)[:, None]; dirt = np.clip(noise(p, .8, 40) * .8 + .1, 0, 1) * np.where((w > .5) & (t > 1.3) | (y < 1.6), .35, .12)
            c = mixcol(c * (1 - .28 * line(d, .05) - .22 * s)[:, None], [.36, .31, .25], dirt); return c, h + .06 * pocket - .05 * line(d, .035) - .05 * s

        def track(a):
            p, t, w = a[:, :3], a[:, 3], a[:, 4]; h = fine(a, 23) * .8; s = seams(p, t, w); front = p[:, 2] > neck[2]
            y = p[:, 1] - ch[1]; c = np.repeat(np.array([[.035, .05, .13]]), len(p), 0); white, red = [.72, .72, .7], [.42, .035, .04]
            v_ = y - .1 + .25 * np.abs(p[:, 0]) * front; body = w < .62
            c = mixcol(c, white, ((v_ > .05) & (v_ < .75) & body).astype(float)); c = mixcol(c, red, ((v_ > .28) & (v_ < .52) & body).astype(float))
            side = (w >= .62) & (t > .15) & (t < 1.9); ax = noise(p, .01, 1) * 0 + 1; top_ = np.abs(p[:, 2] - np.interp(t, [0, 1, 2], [J("arm.L")[2], J("forearm.L")[2], J("hand.L")[2]])); out_ = nrm(p)[:, 1] > 0
            c = mixcol(c, white, (side & out_ & (top_ < .16)).astype(float)); zipm = front & (np.abs(p[:, 0]) < .04) & body
            c = mixcol(c, [.3, .3, .3], zipm * (.6 + .4 * np.sin(p[:, 1] * 60))); c = c * weave(p, 2)[:, None] * (1 - .2 * s)[:, None]
            dirt = np.clip(noise(p, .8, 41) * .8, 0, 1) * .16; return mixcol(c, [.3, .27, .22], dirt), h - .04 * s + .03 * zipm - .03 * line(np.abs(p[:, 0]) - .1, .03) * (front & body)

        def nrm(p):
            c = np.stack([p[:, 0], np.interp(np.abs(p[:, 0]), [abs(J("arm.L")[0]), abs(J("forearm.L")[0]), abs(J("hand.L")[0])], [J("arm.L")[1], J("forearm.L")[1], J("hand.L")[1]]), p[:, 2] * 0], 1)
            return p - c

        def quilt(p, t, w):
            u = np.where(w > .5, t * 3.4, (p[:, 1] - hem) * 1.28); return np.abs(np.sin(np.pi * u)) ** .55

        def puff_h(a):
            p, t, w = a[:, :3], a[:, 3], a[:, 4]; q = quilt(p, t, w); return .3 * q - .1 + .05 * noise(p, 1.7, 61) * q

        def puffer(a):
            p, t, w = a[:, :3], a[:, 3], a[:, 4]; q = quilt(p, t, w); front = p[:, 2] > neck[2]; z = front & (np.abs(p[:, 0]) < .08) & (w < .5)
            h = .05 * q + .05 * folds(p * np.where((w > .5)[:, None], 1, [1.8, .5, 1.8]), 1.9, 62) * (1.1 - q) + .02 * folds(p, 3, 63)
            c = np.repeat(GREY[None], len(p), 0) * (.72 + .28 * np.clip(q * 1.4, 0, 1))[:, None]; c = mixcol(c, [.12, .12, .12], z * 1.); dirt = np.clip(noise(p, .8, 44) * .8, 0, 1) * .2
            return mixcol(c, [.34, .3, .24], dirt), h + .04 * z

        rb, rn = rib(tone=.6); drk = rib(tone=.9)
        def bands(s, rgb, collar, cuff=.62):
            parts = []; W = []
            for sd in "LR":
                a, b = J(f"forearm.{sd}"), J(f"hand.{sd}"); c = a + (b - a) * .97; parts.append(D.ring(D.limb(f"forearm.{sd}", f"hand.{sd}"), c, b - a, cuff, .06, grow=.13 if collar < .8 else .2)); W.append(D.nearest(parts[-1][0], s)); W[-1][:] = 0; W[-1][:, I[f"hand.{sd}"]] = .35; W[-1][:, I[f"forearm.{sd}"]] = .65
            m = (D.wa[s["used"]] < .3); q = dict(v=s["v"][m]); c = np.array([0, hem + .12, s["v"][m][np.abs(s["v"][m][:, 1] - hem) < .5][:, 2].mean()]); r = D.ring(q, c, UP, .62, .08, grow=.0); parts.append(r); W.append(D.nearest(r[0], s))
            if collar:
                m = np.where(border(s["f"], len(s["v"])) & (s["v"][:, 1] > ch[1] + .8) & (np.abs(s["v"][:, 0]) < 1.2))[0]; q = s["v"][m]; o = q.mean(0); an = np.arctan2(q[:, 0], q[:, 2]); k = np.argsort(an); g = np.linspace(-np.pi, np.pi, 40, endpoint=False)
                pts = np.stack([np.interp(g, an[k], q[k, i], period=2 * np.pi) for i in range(3)], 1)
                for _ in range(3): pts = (np.roll(pts, 1, 0) + pts + np.roll(pts, -1, 0)) / 3
                nrml = pts - o; nrml[:, 1] = 0; nrml /= np.linalg.norm(nrml, axis=1, keepdims=True); r = tube((pts - o) * [.93, 1, .93] + o + UP * collar * .3 + np.stack([0 * g, -.16 * np.clip(np.cos(g), 0, 1), 0 * g], 1) - nrml * .03, (.075, collar / 2), 10, flat=nrml, closed=True); parts.append(r); W.append(D.nearest(r[0], s))
            pv, pt, pf = join(parts); pt = pt[:, ::-1] * [1, 1]; ims, nms = rib(tone=1.0); a = np.asarray(ims).astype(float) * np.array(rgb); return dict(v=pv, vt=pt, fv=pf[:, ::-1] if flip(pv, pf) else pf, ft=pf[:, ::-1] if flip(pv, pf) else pf, w=np.concatenate(W), im=Image.fromarray(a.astype("uint8")), nm=nms, double=True)

        def flip(pv, pf):
            c = pv[pf].mean(1); n = np.cross(pv[pf[:, 1]] - pv[pf[:, 0]], pv[pf[:, 2]] - pv[pf[:, 0]]); o = np.zeros_like(c); m = np.abs(c[:, 0]) < 3; o[:, 1] = c[:, 1]; o[:, 2] = pv[:, 2].mean(); return ((c - o) * n)[m].sum() < 0

        s = D.shell(top, base_off); out["Hoodie"] = D.finish(s, tops_h(1, 7), hoodie); out["HoodieRib"] = bands(s, (.62, .62, .62), 0)
        out["Hood"] = hood(D, s, J, neck)
        s2 = D.shell(top, base_off * .88); out["Track"] = D.finish(s2, tops_h(.8, 17), track); out["TrackRib"] = bands(s2, (.05, .065, .16), .62)
        s3 = D.shell(top, base_off * .8 + .18); out["Puffer"] = D.finish(s3, puff_h, puffer); out["PufferRib"] = bands(s3, (.3, .3, .3), .8, .35); out["Puffer"]["rough"] = .5
        # ---- trousers
        leg = (D.wa < .3) & (v[:, 1] < waist) & (D.l < 1.97) & (sum(WM[:, I[f"foot.{x}"]] for x in "LR") < .6)
        off = .14 + .1 * np.clip(D.l * 2, 0, 1) + .1 * np.clip(D.l - .8, 0, 1) + .14 * np.exp(-((D.l - 1.76) / .12) ** 2) - .14 * np.clip((D.l - 1.86) / .1, 0, 1)
        s = D.shell(leg, off)

        def leg_h(a):
            p, l = a[:, :3], a[:, 5]; k = np.exp(-((l - 1.05) / .22) ** 2) + 1.4 * np.exp(-((l - 1.78) / .16) ** 2) + .7 * np.exp(-((l - .15) / .2) ** 2)
            return .05 * k * np.sin(l * 26 + 2.6 * noise(p, 1.1, 71)) + .045 * noise(p, 1.3, 72)

        def legs(stripe):
            def f(a):
                p, l = a[:, :3], a[:, 5]; h = .035 * folds(p * [1, 1.5, 1], 1.7, 73) + .012 * noise(p, 5, 74); th, sh, ft = (J(f"{n}.L") for n in ("thigh", "shin", "foot"))
                cz = np.interp(-p[:, 1], [-th[1], -sh[1], -ft[1]], [th[2], sh[2], ft[2]]); cx = np.interp(-p[:, 1], [-th[1], -sh[1], -ft[1]], [th[0], sh[0], ft[0]]); o = np.abs(p[:, 0]) > cx; z = p[:, 2] - cz
                c = np.repeat((GREY if not stripe else np.array([.022, .022, .026]))[None], len(p), 0) * weave(p, 5)[:, None]
                if stripe: c = mixcol(c, [.62, .62, .6], (o & (np.abs(np.abs(z) - .13) < .065) & (l > .02)).astype(float))
                pk = o & (l > -.05) & (l < .33); d = np.where(pk, np.abs(z - .42 + l * .5), 9); c *= (1 - .35 * line(d, .03))[:, None]
                dirt = np.clip(noise(p, .9, 45) * .7 + .1, 0, 1) * (.1 + .4 * np.clip(l - 1.35, 0, 1) + .35 * np.exp(-((l - 1) / .12) ** 2) * (z > 0)); return mixcol(c, [.33, .285, .22], dirt), h - .05 * line(d, .03)
            return f
        ank = []; W = []
        for sd in "LR":
            a, b = J(f"shin.{sd}"), J(f"foot.{sd}"); m = np.sign(s["v"][:, 0]) == (1 if sd == "L" else -1); r = D.ring(D.limb(f"shin.{sd}", f"foot.{sd}"), a + (b - a) * .93, b - a, .62, .07, grow=.17); ank.append(r); w = np.zeros((len(r[0]), WM.shape[1])); w[:, I[f"shin.{sd}"]] = .75; w[:, I[f"foot.{sd}"]] = .25; W.append(w)
        for label, st in (("Joggers", True), ("Sweats", False)):
            out[label] = D.finish(s, leg_h, legs(st)); pv, pt, pf = join(ank); ims, nms = rib(); t = (.03, .03, .035) if st else (.7, .7, .7)
            out[label + "Rib"] = dict(v=pv, vt=pt[:, ::-1], fv=pf, ft=pf, w=np.concatenate(W), im=Image.fromarray((np.asarray(ims) * np.array(t) / .8).astype("uint8")), nm=nms, double=True)
        out["Beanie"] = beanie(D, J); out["Pack"] = pack(D, s3, J, neck, hem)
        return out
    return make


def rigid(D, n, bone): w = np.zeros((n, D.W.shape[1])); w[:, D.I[bone]] = 1; return w


def hood(D, s, J, neck):
    """A hood lying on the shoulders: thick roll at the neck, sagging bag behind."""
    g = np.linspace(-2.75, 2.75, 44); back = (1 - np.cos(g - np.pi * 0)) * 0; b = np.clip(np.cos((np.abs(g) - 0) / 2), 0, 1)      # g = 0 is the back
    rx, rz = 1.0, .92; path = np.stack([np.sin(g) * (rx + .1 * b), np.zeros_like(g), -np.cos(g) * rz - .22 * b], 1)
    path += [0, neck[1] + .28, neck[2] + .12]; path[:, 1] += .12 * b - .55 * (1 - b) ** 2
    path[:, 0] *= 1 - .25 * (1 - b) ** 3; r = .2 + .2 * b ** 2; parts = [tube(path, (r * .95, r * 1.12), 14, flat=np.stack([np.sin(g), .1 + 0 * g, -np.cos(g)], 1))]
    u, t = np.meshgrid(np.linspace(-1, 1, 30), np.linspace(0, 1, 18)); wd = 1.12 * np.sqrt(np.clip(1 - .72 * t ** 2.4, 0, 1)); x = u * wd
    zc = neck[2] - .78 - .55 * np.sin(np.pi * np.clip(t * .92 + .04, 0, 1)) * (1 - .55 * u ** 2) - .28 * t; y = neck[1] + .5 - 2.0 * t + .3 * t * u ** 2
    vv = np.stack([x, y, zc], -1).reshape(-1, 3); vv += .06 * noise(vv, 1.6, 81)[:, None] * [0, .4, 1]; n, m = 18, 30; i, j = np.meshgrid(np.arange(n - 1), np.arange(m - 1), indexing="ij"); q = (i * m + j).ravel()
    parts.append((vv, np.stack([u, t], -1).reshape(-1, 2) * [.5, 1] + [.5, 0], np.concatenate([np.stack([q, q + 1, q + m], 1), np.stack([q + 1, q + m + 1, q + m], 1)])))
    for sd in (-1, 1):                                                         # drawstrings
        k = np.linspace(0, 1, 9); z = neck[2] + .95 + .1 * k; parts.append(tube(np.stack([sd * (.24 + .03 * np.sin(k * 3)), neck[1] - .25 - 1.5 * k, z + .22 * k], 1), .035, 6))
    pv, pt, pf = join(parts); fr = D.v[(D.wa < .2) & D.body_v()] ; pull = parts and len(parts[0][0]) + len(parts[1][0])
    for i in range(pull, len(pv)):                                             # rest the strings on the chest
        near = s["v"][(np.abs(s["v"][:, 0] - pv[i, 0]) < .25) & (np.abs(s["v"][:, 1] - pv[i, 1]) < .25)]
        if len(near): pv[i, 2] = near[:, 2].max() + .09
    im, nm = bake(np.clip(pt, 0, 1), pf, pf, [pv], 512, lambda a: (np.repeat(GREY[None], len(a), 0) * weave(a, 3)[:, None], .03 * folds(a, 1.9, 82)))
    return dict(v=pv, vt=np.clip(pt, 0, 1), fv=pf, ft=pf, w=D.nearest(pv, s), im=im, nm=nm, double=True)


def beanie(D, J):
    v = D.v; hd = J("head"); eye = J("eye.L"); y0 = eye[1] + .42; line_y = y0 + .3 * (v[:, 2] - eye[2])
    m = (v[:, 1] > line_y) & (D.head > .5); s = D.shell(m, np.full(len(v), .13), 25, .7); hi = s["v"][:, 1].max(); c = s["v"].mean(0)
    k = np.clip((s["v"][:, 1] - c[1]) / (hi - c[1]), 0, 1); s["v"][:, 1] += .22 * k ** 2; s["v"][:, 2] -= .22 * k ** 2
    def paint(a):
        an = np.arctan2(a[:, 0], a[:, 2] - c[2]); q = np.sin(an * 46); return np.repeat(GREY[None], len(a), 0) * (.86 + .14 * q)[:, None], .03 * q + .02 * noise(a[:, :3], 3, 5)
    o = D.finish(s, lambda a: .03 * noise(a[:, :3], 1.5, 6), paint, 512); b = s["v"][border(s["f"], len(s["v"]))]; an = np.arctan2(b[:, 0], b[:, 2] - c[2]); k = np.argsort(an); g = np.linspace(-np.pi, np.pi, 48, endpoint=False)
    pts = np.stack([np.interp(g, an[k], b[k, i], period=2 * np.pi) for i in range(3)], 1)
    for _ in range(4): pts = (np.roll(pts, 1, 0) + pts + np.roll(pts, -1, 0)) / 3
    n = pts - [0, 0, c[2]]; n[:, 1] = 0; n /= np.linalg.norm(n, axis=1, keepdims=True); r = tube(pts - n * .02 + UP * .22, (.055, .3), 12, flat=n, closed=True)
    size = 512; im, nm = bake(r[1] * .98 + .01, r[2], r[2], [r[0]], size, paint); W2 = np.concatenate([np.asarray(o["im"]), np.asarray(im)], 1); N2 = np.concatenate([np.asarray(o["nm"]), np.asarray(nm)], 1); nv = len(o["v"]); nt = len(o["vt"])
    return dict(v=np.concatenate([o["v"], r[0]]), vt=np.concatenate([o["vt"] * [.5, 1], (r[1] * .98 + .01) * [.5, 1] + [.5, 0]]), fv=np.concatenate([o["fv"], r[2] + nv]), ft=np.concatenate([o["ft"], r[2] + nt]), w=rigid(D, nv + len(r[0]), "head"), im=Image.fromarray(W2), nm=Image.fromarray(N2), double=True)


def rbox(c, half, bulge=.25, n=14, e=.35):
    """Rounded, slightly stuffed box."""
    a, b = np.meshgrid(np.linspace(-np.pi, np.pi, n * 3), np.linspace(-np.pi / 2, np.pi / 2, n * 2)); f = lambda x: np.sign(x) * np.abs(x) ** e
    p = np.stack([f(np.cos(b)) * f(np.sin(a)), f(np.sin(b)), f(np.cos(b)) * f(np.cos(a))], -1); m = n * 3; k = n * 2
    uv = np.stack([(a / np.pi + 1) / 2, (b / np.pi + .5)], -1).reshape(-1, 2); v = p.reshape(-1, 3) * half; v *= 1 + bulge * .3 * (1 - (v / half)[:, [1]] ** 2) * [.35, 0, 1]
    i, j = np.meshgrid(np.arange(k - 1), np.arange(m - 1), indexing="ij"); q = (i * m + j).ravel(); return v + c, uv, np.concatenate([np.stack([q, q + 1, q + m], 1), np.stack([q + 1, q + m + 1, q + m], 1)])


def pack(D, s, J, neck, hem):
    q = s["v"][D.wa[s["used"]] < .35]; zb = q[(np.abs(q[:, 0]) < .8) & (q[:, 1] > neck[1] - 3)][:, 2].min(); top = neck[1] - .55; cy = top - 2.15
    c = np.array([0, cy, zb - .55]); parts = [rbox(c, np.array([1.42, 2.15, .72])), rbox(c + [0, -.75, -.72], np.array([1.12, 1.05, .32])), rbox(c + [0, .95, -.68], np.array([.95, .42, .14]))]
    parts.append(tube(np.stack([np.linspace(-.3, .3, 9), top + .32 * np.sin(np.linspace(0, np.pi, 9)) - .05, np.full(9, zb - .35)], 1), .07, 8)); nb = sum(len(x[0]) for x in parts)
    for sd in (-1, 1):
        x0 = 1.02; pts = []; o = np.array([0, neck[1] - 1.5, q[:, 2].mean()])
        for a in np.linspace(-1.9, 2.55, 34):                                   # over the shoulder in the side plane, 0 = up, + = front
            x = sd * (x0 + .3 * np.clip(a - .6, 0, 2) * .55); d = np.array([0, np.cos(a), np.sin(a)]); r = q[np.abs(q[:, 0] - x) < .3] - o; an = np.arctan2(r[:, 2], r[:, 1]); sel = np.abs((an - a + np.pi) % (2 * np.pi) - np.pi) < .16
            pts.append(o * [0, 1, 1] + [x, 0, 0] + d * ((r[sel] @ d).max() + .1 if sel.any() else 1.4))
        pts = np.array(pts)
        for _ in range(4): pts[1:-1] = (pts[:-2] + pts[1:-1] + pts[2:]) / 3
        nn = pts - o; nn[:, 0] = 0; parts.append(tube(pts, (.05, .27), 10, flat=nn))
    pv, pt, pf = join(parts); L = [len(x[0]) for x in parts]; cu = np.cumsum([0] + L); lay = [(0, .5, .6, .5), (0, 0, .4, .5), (.4, 0, .3, .25), (.7, 0, .1, .25), (.6, .5, .2, .5), (.8, .5, .2, .5)]; uv = pt.copy()
    for k, (x, y, w, h) in enumerate(lay): uv[cu[k]:cu[k + 1]] = np.clip(pt[cu[k]:cu[k + 1]], .01, .99) * [w, h] + [x, y]
    ids = np.concatenate([np.full(l, i) for i, l in enumerate(L)]).astype(float)[:, None]
    def paint(a):
        p, k = a[:, :3], np.round(a[:, 3]); col = np.repeat(GREY[None] * .9, len(p), 0) * weave(p, 6)[:, None]; h = .03 * folds(p, 1.5, 85) + .01 * np.sin(p[:, 0] * 60) * np.sin(p[:, 1] * 60)
        z = np.zeros(len(p)); z = np.where((k == 0) & (np.abs(p[:, 1] - (cy + 1.55)) < .07) & (p[:, 2] < c[2] + .3), 1, z); z = np.where((k == 1) & (np.abs(p[:, 1] - (cy + .02)) < .06), 1, z); refl = (k == 1) & (np.abs(p[:, 1] - (cy - 1.15)) < .11) | (k > 3) & (np.abs(p[:, 1] - (neck[1] - 1.55)) < .13) & (p[:, 2] > neck[2])
        col = mixcol(col, [.1, .1, .1], z); col = mixcol(col, [.95, .95, .88], refl * 1.); return col, h - .06 * z
    im, nm = bake(uv, pf, pf, [pv, ids], 1024, paint); w = D.nearest(pv, s); w[:nb] = 0; w[:nb, D.I["chest"]] = .6; w[:nb, D.I["spine1"]] = .4
    return dict(v=pv, vt=uv, fv=pf, ft=pf, w=w, im=im, nm=nm, double=True, rough=.85)


def covered(I, WM):
    """Skin that no outfit ever shows."""
    def f(v, rest):
        wa = sum(WM[:, i] for n, i in I.items() if n[:3] in ("arm", "for")); core = sum(WM[:, I[n]] for n in ("hips", "spine", "spine1", "chest", "clavicle.L", "clavicle.R", "thigh.L", "thigh.R", "shin.L", "shin.R", "foot.L", "foot.R", "toe.L", "toe.R")); y = v[:, 1] - rest[I["neck"]][1]
        up = y + .42 * (v[:, 2] - rest[I["neck"]][2]) < .1; fore = np.zeros(len(v), bool)
        for s in "LR":
            a, b = rest[I[f"forearm.{s}"]], rest[I[f"hand.{s}"]]; fore |= (WM[:, I[f"forearm.{s}"]] + WM[:, I[f"arm.{s}"]] > .6) & (((v - a) @ (b - a)) / ((b - a) @ (b - a)) < .85)
        return ((core > .55) & up) | fore
    return f
