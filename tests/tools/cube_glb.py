"""Claude Design'dan gelen küp modelini (.glb) docs/temalar.md sözleşmesine göre denetler ve onarır.

    python tests/tools/cube_glb.py check <model.glb>
    python tests/tools/cube_glb.py fix   <gelen.glb> assets/models/cube_<tema_id>.glb

check: düğüm ağacı, malzemeler, üçgen/dosya boyutu, 1x1x1 sınırı, 12 animasyon ve ifade durumları.
       Sözleşmeye uymayan her şey "SORUN" diye yazılır; çıkış kodu sorun sayısıdır.
fix:   ölçeği tam 0 olan düğümleri ve ölçek anahtarlarını 0.001 yapar. Godot, 0 ölçekli
       düğümde "Basis must be normalized" hatası verir. Ardından orijinal dosyayı assets
       altından silin; yoksa Godot onu da içe aktarır.
Yalnız Python standart kütüphanesi kullanır.
"""
import json
import struct
import sys

sys.stdout.reconfigure(encoding="utf-8")

MAX_KB = 150
MAX_TRIS = 1800
MAX_OVERHANG = 0.02
FACE_NODES = ["EyeL", "EyeR", "PupilL", "PupilR", "EyeL_Happy", "EyeR_Happy", "EyeL_Sleepy", "EyeR_Sleepy",
              "Mouth_Smile", "Mouth_O", "Mouth_Worried", "Blush"]
VISIBLE = {"EyeL": 1, "EyeR": 1, "Mouth_Smile": 1, "Blush": 1, "EyeL_Happy": 0, "EyeR_Happy": 0,
           "EyeL_Sleepy": 0, "EyeR_Sleepy": 0, "Mouth_O": 0, "Mouth_Worried": 0}
REQUIRED_MATS = ["tint", "face_dark", "face_white", "blush"]
ANIMS = {"idle": 2.0, "idle_look": 3.0, "idle_sleepy": 3.0, "blink": 0.25, "spawn": 0.35, "pickup": 0.25,
         "held": 1.0, "place": 0.4, "invalid": 0.35, "happy": 0.6, "clear": 0.45, "sad": 0.8}
# Bitince yüzü başlangıca döndürmesi gerekmeyenler: kalıcı ya da kendi durumunda dönen döngüler.
END_FREE = {"clear", "sad", "pickup", "held", "idle_sleepy"}


def load(path):
    d = open(path, "rb").read()
    cl, _ = struct.unpack("<II", d[12:20])
    j = json.loads(d[20:20 + cl])
    off = 20 + cl
    bl, _ = struct.unpack("<II", d[off:off + 8])
    return d, j, d[off + 8:off + 8 + bl]


def read(j, b, ai):
    a = j["accessors"][ai]
    bv = j["bufferViews"][a["bufferView"]]
    n = {"SCALAR": 1, "VEC2": 2, "VEC3": 3, "VEC4": 4}[a["type"]]
    st = bv.get("byteOffset", 0) + a.get("byteOffset", 0)
    fmt = {5126: "f", 5123: "H", 5125: "I", 5121: "B"}[a["componentType"]]
    v = struct.unpack_from("<%d%s" % (n * a["count"], fmt), b, st)
    return [v[i * n:(i + 1) * n] for i in range(a["count"])]


def check(path):
    d, j, b = load(path)
    nodes = j["nodes"]
    mats = j.get("materials", [])
    problems = []
    tris = 0

    print("== Düğüm ağacı")

    def show(i, dep):
        nonlocal tris
        n = nodes[i]
        extra = ""
        if "mesh" in n:
            t = 0
            ms = []
            for p in j["meshes"][n["mesh"]]["primitives"]:
                c = j["accessors"][p["indices"]]["count"] if "indices" in p else j["accessors"][p["attributes"]["POSITION"]]["count"]
                t += c // 3
                ms.append(mats[p["material"]]["name"] if "material" in p else "-")
                if "targets" in p:
                    problems.append(f"{n.get('name')}: morph target var")
            tris += t
            extra = f"  üçgen={t} malzeme={ms}"
        if "skin" in n:
            problems.append(f"{n.get('name')}: iskelet (skin) var")
        print("  " * dep + f"{n.get('name')}  konum={n.get('translation', [0, 0, 0])} ölçek={n.get('scale', [1, 1, 1])}{extra}")
        for c in n.get("children", []):
            show(c, dep + 1)

    for s in j["scenes"]:
        for r in s["nodes"]:
            show(r, 0)

    names = {n.get("name"): n for n in nodes}
    for want in ["Cube", "Body", "Face"] + FACE_NODES:
        if want not in names:
            problems.append(f"düğüm eksik: {want}")
    face = names.get("Face")
    if face and abs(face.get("translation", [0, 0, 0])[1] - 0.505) > 0.01:
        problems.append(f"Face y={face.get('translation')} (beklenen 0.505)")
    for nm, vis in VISIBLE.items():
        n = names.get(nm)
        if n:
            sc = max(abs(x) for x in n.get("scale", [1, 1, 1]))
            if abs(sc - vis) > 0.01:
                problems.append(f"{nm} başlangıç ölçeği {sc} (beklenen {vis})")

    kb = len(d) / 1024
    print(f"\n== Boyut: {kb:.1f} KB, {tris} üçgen, görseller: {[im.get('name') for im in j.get('images', [])]}")
    if kb > MAX_KB:
        problems.append(f"dosya {kb:.1f} KB > {MAX_KB} KB")
    if tris > MAX_TRIS * 1.1:
        problems.append(f"{tris} üçgen > {MAX_TRIS} (+%10 tolerans)")
    elif tris > MAX_TRIS:
        print(f"   not: {tris} üçgen, sınırın %{(tris / MAX_TRIS - 1) * 100:.0f} üstünde (tolerans içinde)")

    print("\n== Malzemeler")
    for m in mats:
        pbr = m.get("pbrMetallicRoughness", {})
        print(f"  {m['name']:12s} renk={[round(x, 3) for x in pbr.get('baseColorFactor', [1, 1, 1, 1])]} "
              f"alfa={m.get('alphaMode', 'OPAQUE')} pürüz={pbr.get('roughnessFactor', 1)}{' doku' if 'baseColorTexture' in pbr else ''}")
    mnames = [m["name"] for m in mats]
    for want in REQUIRED_MATS:
        if want not in mnames:
            problems.append(f"malzeme eksik: {want}")

    print("\n== Gövde sınırı (Body)")
    body = names.get("Body")
    if body and "mesh" in body:
        worst = 0.0
        for p in j["meshes"][body["mesh"]]["primitives"]:
            a = j["accessors"][p["attributes"]["POSITION"]]
            mname = mats[p["material"]]["name"] if "material" in p else "-"
            over = max(max(abs(x) for x in a["min"]), max(abs(x) for x in a["max"])) - 0.5
            worst = max(worst, over)
            print(f"  {mname:12s} min={[round(x, 3) for x in a['min']]} max={[round(x, 3) for x in a['max']]}")
        print(f"  en fazla taşma: {max(worst, 0):.3f}")
        if worst > MAX_OVERHANG + 0.005:
            problems.append(f"Body 1x1x1 sınırını {worst:.3f} aşıyor (izin {MAX_OVERHANG})")

    print("\n== Animasyonlar")
    got = {}
    for a in j.get("animations", []):
        nm = a["name"]
        dur = max(j["accessors"][a["samplers"][c["sampler"]]["input"]]["max"][0] for c in a["channels"])
        got[nm] = dur
        notes = []
        for c in a["channels"]:
            node = nodes[c["target"]["node"]].get("name")
            path_ = c["target"]["path"]
            v = read(j, b, a["samplers"][c["sampler"]]["output"])
            if path_ == "scale" and node in VISIBLE and nm not in END_FREE:
                if abs(max(v[-1]) - VISIBLE[node]) > 0.02:
                    problems.append(f"{nm}: {node} bitişte {round(max(v[-1]), 3)} (beklenen {VISIBLE[node]})")
            if node == "Cube" and path_ == "scale":
                notes.append(f"ölçek {tuple(round(x, 3) for x in v[0])}→{tuple(round(x, 3) for x in v[-1])}, "
                             f"en basık Y {min(x[1] for x in v):.3f}, en büyük {max(max(x) for x in v):.3f}")
        print(f"  {nm:12s} {dur:.2f} sn  " + "; ".join(notes))
    for nm, dur in ANIMS.items():
        if nm not in got:
            problems.append(f"animasyon eksik: {nm}")
        elif abs(got[nm] - dur) > 0.05:
            problems.append(f"{nm} süresi {got[nm]:.2f} sn (beklenen {dur})")

    zero = [n.get("name") for n in nodes if "scale" in n and any(abs(c) < 1e-6 for c in n["scale"])]
    if zero:
        print(f"\nnot: {len(zero)} düğümün ölçeği tam 0 — 'fix' ile onarın.")

    print("\n== Sonuç: " + ("SORUN YOK" if not problems else f"{len(problems)} SORUN"))
    for p in problems:
        print("  SORUN:", p)
    return len(problems)


def fix(src, dst, eps=0.001):
    d = bytearray(open(src, "rb").read())
    cl, _ = struct.unpack("<II", d[12:20])
    j = json.loads(d[20:20 + cl])
    binstart = 20 + cl + 8
    nn = 0
    for n in j["nodes"]:
        if "scale" in n and any(abs(c) < 1e-6 for c in n["scale"]):
            n["scale"] = [eps if abs(c) < 1e-6 else c for c in n["scale"]]
            nn += 1
    kk = 0
    for a in j.get("animations", []):
        for c in a["channels"]:
            if c["target"]["path"] != "scale":
                continue
            acc = j["accessors"][a["samplers"][c["sampler"]]["output"]]
            bv = j["bufferViews"][acc["bufferView"]]
            st = binstart + bv.get("byteOffset", 0) + acc.get("byteOffset", 0)
            for i in range(acc["count"] * 3):
                v = struct.unpack_from("<f", d, st + i * 4)[0]
                if abs(v) < eps:
                    struct.pack_into("<f", d, st + i * 4, eps if v >= 0 else -eps)
                    kk += 1
            if "min" in acc:
                acc["min"] = [max(eps, m) if abs(m) < eps else m for m in acc["min"]]
    js = json.dumps(j, separators=(",", ":")).encode()
    js += b" " * ((4 - len(js) % 4) % 4)
    binchunk = d[20 + cl:]
    out = bytearray(b"glTF" + struct.pack("<II", 2, 12 + 8 + len(js) + len(binchunk)))
    out += struct.pack("<I", len(js)) + b"JSON" + js + binchunk
    open(dst, "wb").write(out)
    print(f"onarıldı: {nn} düğüm, {kk} ölçek anahtarı → {dst} ({len(out) / 1024:.1f} KB)")


if __name__ == "__main__":
    if len(sys.argv) >= 3 and sys.argv[1] == "check":
        sys.exit(min(check(sys.argv[2]), 100))
    elif len(sys.argv) >= 4 and sys.argv[1] == "fix":
        fix(sys.argv[2], sys.argv[3])
    else:
        print(__doc__)
        sys.exit(2)
