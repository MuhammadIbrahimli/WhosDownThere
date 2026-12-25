"""Minimal GLB writer: skinned meshes, embedded textures and baked bone animation."""
import json, struct
import numpy as np


class Glb:
    def __init__(self):
        self.blob = bytearray()
        self.j = dict(asset=dict(version="2.0", generator="WhosDownThere"), scene=0, scenes=[dict(nodes=[])], nodes=[], meshes=[],
                      accessors=[], bufferViews=[], materials=[], textures=[], images=[], samplers=[{}], skins=[], animations=[])

    def view(self, data, target=None):
        while len(self.blob) % 4:
            self.blob.append(0)
        v = dict(buffer=0, byteOffset=len(self.blob), byteLength=len(data))
        if target:
            v["target"] = target
        self.blob += data
        self.j["bufferViews"].append(v)
        return len(self.j["bufferViews"]) - 1

    def acc(self, a, kind, target=None):
        a = np.ascontiguousarray(a)
        ct = {"float32": 5126, "uint32": 5125, "uint16": 5123, "uint8": 5121}[a.dtype.name]
        d = dict(bufferView=self.view(a.tobytes(), target), componentType=ct, count=len(a), type=kind)
        if kind in ("VEC3", "SCALAR") and a.dtype == np.float32:
            f = a.reshape(len(a), -1)
            d["min"], d["max"] = f.min(0).tolist(), f.max(0).tolist()
        self.j["accessors"].append(d)
        return len(self.j["accessors"]) - 1

    def image(self, data, mime):
        self.j["images"].append(dict(bufferView=self.view(data), mimeType=mime))
        self.j["textures"].append(dict(source=len(self.j["images"]) - 1, sampler=0))
        return len(self.j["textures"]) - 1

    def material(self, name, diffuse, normal=None, rough=0.9, cutoff=None, double=False, color=(1, 1, 1, 1)):
        m = dict(name=name, pbrMetallicRoughness=dict(metallicFactor=0, roughnessFactor=rough, baseColorFactor=list(color)), doubleSided=double)
        if diffuse is not None:
            m["pbrMetallicRoughness"]["baseColorTexture"] = dict(index=diffuse)
        if normal is not None:
            m["normalTexture"] = dict(index=normal)
        if cutoff:
            m.update(alphaMode="MASK", alphaCutoff=cutoff)
        self.j["materials"].append(m)
        return len(self.j["materials"]) - 1

    def node(self, **k):
        self.j["nodes"].append(k)
        return len(self.j["nodes"]) - 1

    def skeleton(self, names, parents, rest_local_pos, inverse_bind, armature="Armature"):
        first = len(self.j["nodes"])
        for n, p in zip(names, rest_local_pos):
            self.node(name=n, translation=[float(x) for x in p], rotation=[0, 0, 0, 1])
        for i, p in enumerate(parents):
            if p >= 0:
                self.j["nodes"][first + p].setdefault("children", []).append(first + i)
        root = self.node(name=armature, children=[first + i for i, p in enumerate(parents) if p < 0])
        self.j["scenes"][0]["nodes"].append(root)
        self.root, self.first = root, first
        ib = np.transpose(inverse_bind, (0, 2, 1)).astype(np.float32).reshape(-1, 16)
        self.j["skins"].append(dict(joints=[first + i for i in range(len(names))], skeleton=root, inverseBindMatrices=self.acc(ib, "MAT4")))

    def mesh(self, name, v, n, uv, f, joints, weights, mat, uv2=None, color=None):
        prim = dict(attributes=dict(
            POSITION=self.acc(v.astype(np.float32), "VEC3", 34962), NORMAL=self.acc(n.astype(np.float32), "VEC3", 34962),
            TEXCOORD_0=self.acc(uv.astype(np.float32), "VEC2", 34962), JOINTS_0=self.acc(joints.astype(np.uint8), "VEC4", 34962),
            WEIGHTS_0=self.acc(weights.astype(np.float32), "VEC4", 34962)), indices=self.acc(f.astype(np.uint32).ravel(), "SCALAR", 34963), material=mat)
        if uv2 is not None: prim["attributes"]["TEXCOORD_1"] = self.acc(uv2.astype(np.float32), "VEC2", 34962)
        if color is not None: prim["attributes"]["COLOR_0"] = self.acc(color.astype(np.float32), "VEC4", 34962)
        self.j["meshes"].append(dict(name=name, primitives=[prim]))
        i = self.node(name=name, mesh=len(self.j["meshes"]) - 1, skin=0)
        self.j["nodes"][self.root].setdefault("children", []).append(i)

    def animation(self, name, fps, rot, hips_pos, hips=0):
        """rot: frames x bones x 4 (xyzw), hips_pos: frames x 3."""
        t = self.acc((np.arange(len(rot)) / fps).astype(np.float32), "SCALAR")
        a = dict(name=name, channels=[], samplers=[])
        def add(node, path, data, kind):
            a["samplers"].append(dict(input=t, output=self.acc(data.astype(np.float32), kind), interpolation="LINEAR"))
            a["channels"].append(dict(sampler=len(a["samplers"]) - 1, target=dict(node=self.first + node, path=path)))
        for b in range(rot.shape[1]):
            q = rot[:, b].copy()
            for i in range(1, len(q)):
                if np.dot(q[i], q[i - 1]) < 0:
                    q[i] = -q[i]
            if np.abs(q - [0, 0, 0, 1]).max() > 1e-4:
                add(b, "rotation", q, "VEC4")
        add(hips, "translation", hips_pos, "VEC3")
        self.j["animations"].append(a)

    def save(self, path):
        while len(self.blob) % 4:
            self.blob.append(0)
        self.j["buffers"] = [dict(byteLength=len(self.blob))]
        j = json.dumps({k: v for k, v in self.j.items() if v != []}, separators=(",", ":")).encode()
        j += b" " * (-len(j) % 4)
        with open(path, "wb") as f:
            f.write(struct.pack("<III", 0x46546C67, 2, 28 + len(j) + len(self.blob)))
            f.write(struct.pack("<II", len(j), 0x4E4F534A) + j + struct.pack("<II", len(self.blob), 0x004E4942) + self.blob)
