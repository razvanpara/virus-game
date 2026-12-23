"""Models every piece of furniture. Run with Blender, then pack for Godot:

  Blender -b --factory-startup -P tools/furniture.py -- <Kenney kit>/Models <dir>
  Godot --headless --path . -s tools/pack_furniture.gd -- <dir>

Coordinates are the game's: metres, Y up, front towards +Z, standing on y = 0, centred.
Colours are sRGB; a lit colour glows (slot 6 of shaders/paint.gdshader).
"""
import base64, json, math, os, random, struct, sys
import bmesh, bpy
from mathutils import Matrix, Vector

KIT, OUT = sys.argv[sys.argv.index("--") + 1:][:2]
WOOD, DARK, PALE, STEEL, IRON = "7a5636", "4a3324", "a98558", "8b979b", "3a4247"
WHITE, CREAM, GREY, BLACK, GREEN = "dfe5e6", "d6ccb0", "6b7579", "1c2023", "4f7562"
RED, BLUE, BRASS, GLASS, SCREEN = "8f3a30", "3f5f7a", "b3914a", "a9c6cc", "8fd0ee"
KENNEY = {"wood": WOOD, "woodDark": DARK, "metal": STEEL, "metalDark": IRON, "metalMedium": GREY, "metalLight": "b7c0c2",
          "carpet": "7a4a3c", "carpetWhite": "d8d6cc", "carpetDarker": "5a362c", "glass": GLASS, "lamp": "*ffd9a0", "plant": "4f7a4a",
          "_defaultMat": CREAM, "fur": "8a6a4a"}
parts, done = [], []


def rgb(c):
    lit = c.startswith("*")
    c = c.lstrip("*")
    return tuple(int(c[i:i + 2], 16) / 255 for i in (0, 2, 4)) + (0.75 if lit else 0.0,)


def shade(c, k):
    v = [min(1, max(0, x * k)) for x in rgb(c)[:3]]
    return ("*" if c[0] == "*" else "") + "".join("%02x" % round(x * 255) for x in v)


def put(bm, colours, angle=35):
    """colours: one for all faces, or one per face."""
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    bm.faces.index_update()
    cols = [colours] * len(bm.faces) if isinstance(colours, str) else colours
    for f, c in zip(bm.faces, cols):
        f.smooth = True
        f.material_index = 0
    lay = bm.faces.layers.int.new("c")
    names = sorted(set(cols))
    for f, c in zip(bm.faces, cols):
        f[lay] = names.index(c)
    bmesh.ops.triangulate(bm, faces=bm.faces)
    ids = [names[f[lay]] for f in bm.faces]
    me = bpy.data.meshes.new("p")
    bm.to_mesh(me)
    bm.free()
    me.set_sharp_from_angle(angle=math.radians(angle))
    parts.append((me, ids))


def turn(rot):
    m = Matrix.Identity(4)
    for a, axis in zip(rot, "XYZ"):
        m = Matrix.Rotation(math.radians(a), 4, axis) @ m
    return m


def box(at, size, c, bev=0.015, rot=(0, 0, 0), seg=1):
    bm = bmesh.new()
    bmesh.ops.create_cube(bm, size=1)
    bmesh.ops.transform(bm, matrix=Matrix.Diagonal((*size, 1)), verts=bm.verts)
    b = min(bev, min(size) * 0.45)
    if b > 0.002:
        bmesh.ops.bevel(bm, geom=bm.edges[:], offset=b, segments=seg, affect="EDGES", profile=0.5)
    bmesh.ops.transform(bm, matrix=Matrix.Translation(at) @ turn(rot), verts=bm.verts)
    put(bm, c)


def pad(at, size, c, rot=(0, 0, 0)):
    box(at, size, c, min(size) * 0.42, rot, 3)


def rod(a, b, r, c, seg=8, r2=None):
    a, b = Vector(a), Vector(b)
    bm = bmesh.new()
    bmesh.ops.create_cone(bm, cap_ends=True, segments=seg, radius1=r, radius2=r if r2 is None else r2, depth=(b - a).length)
    q = Vector((0, 0, 1)).rotation_difference(b - a).to_matrix().to_4x4()
    bmesh.ops.transform(bm, matrix=Matrix.Translation((a + b) / 2) @ q, verts=bm.verts)
    put(bm, c, 50 if seg < 10 else 35)


def path(pts, r, c, seg=6):
    for a, b in zip(pts, pts[1:]):
        rod(a, b, r, c, seg)


def lathe(at, prof, c, seg=14, flat=1.0):
    """prof: (radius, y) from the bottom up."""
    bm = bmesh.new()
    rings = [[bm.verts.new((at[0] + r * math.cos(math.tau * i / seg), at[1] + y, at[2] + r * flat * math.sin(math.tau * i / seg)))
              for i in range(seg)] for r, y in prof]
    for p, q in zip(rings, rings[1:]):
        for i in range(seg):
            bm.faces.new((p[i], p[(i + 1) % seg], q[(i + 1) % seg], q[i]))
    bm.faces.new(rings[0])
    bm.faces.new(rings[-1])
    bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=0.0005)
    put(bm, c, 40)


def kit(name, at, size, yaw=0, swap={}):
    """A model from Kenney's kit, fitted to size (0 = in proportion), front to +Z."""
    vs, faces, cols, mat = [], [], [], "_defaultMat"
    for line in open(os.path.join(KIT, name + ".obj")):
        w = line.split()
        if not w:
            continue
        if w[0] == "v":
            vs.append(Vector((-float(w[1]), float(w[2]), -float(w[3]))))
        elif w[0] == "usemtl":
            mat = w[1]
        elif w[0] == "f":
            faces.append([int(x.split("/")[0]) - 1 for x in w[1:]])
            cols.append(swap.get(mat, KENNEY.get(mat, CREAM)))
    used = [vs[i] for f in faces for i in f]
    lo = Vector([min(v[i] for v in used) for i in range(3)])
    hi = Vector([max(v[i] for v in used) for i in range(3)])
    k = [size[i] / (hi[i] - lo[i]) if size[i] else 0 for i in range(3)]
    k = [x or max(k) for x in k]
    mid = Vector(((lo.x + hi.x) / 2, lo.y, (lo.z + hi.z) / 2))
    m = Matrix.Translation(at) @ Matrix.Rotation(math.radians(yaw), 4, "Y") @ Matrix.Diagonal((*k, 1)) @ Matrix.Translation(-mid)
    bm = bmesh.new()
    bv = [bm.verts.new(m @ v) for v in vs]
    keep = []
    for f, c in zip(faces, cols):
        if len(set(f)) == len(f):
            try:
                bm.faces.new([bv[i] for i in f])
                keep.append(c)
            except ValueError:   # the same face twice
                pass
    lay = bm.faces.layers.int.new("k")
    names = sorted(set(keep))
    bm.faces.ensure_lookup_table()
    for f, c in zip(bm.faces, keep):
        f[lay] = names.index(c)
    bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=0.0008)
    bmesh.ops.delete(bm, geom=[v for v in bm.verts if not v.link_faces], context="VERTS")
    put(bm, [names[f[lay]] for f in bm.faces])


def save(name):
    pos, nor, col = [], [], []
    for me, ids in parts:
        n = me.corner_normals
        for poly, c in zip(me.polygons, ids):
            q = rgb(c)
            for li in reversed(poly.loop_indices):   # Godot winds clockwise
                pos.extend(me.vertices[me.loops[li].vertex_index].co)
                nor.extend(n[li].vector)
                col.extend(q)
        bpy.data.meshes.remove(me)
    parts.clear()
    b = lambda a: base64.b64encode(struct.pack("<%df" % len(a), *a)).decode()
    json.dump({"v": b(pos), "n": b(nor), "c": b(col)}, open(os.path.join(OUT, name + ".json"), "w"))
    done.append(name)
    print("piece", name, len(pos) // 9, "tris", [round(max(pos[i::3]) - min(pos[i::3]), 2) for i in range(3)])


# ------------------------------------------------------------------ small things

def mug(x, y, z, c=WHITE):
    lathe((x, y, z), [(0.035, 0), (0.042, 0.09), (0.034, 0.09), (0.03, 0.03)], c, 8)


def papers(x, y, z, a=8):
    box((x, y + 0.012, z), (0.24, 0.024, 0.33), "e4e0d2", 0, (0, a, 0))
    box((x + 0.03, y + 0.028, z + 0.02), (0.22, 0.008, 0.3), "cfcab8", 0, (0, a - 14, 0))


def bottle(x, y, z, c, h=0.3):
    lathe((x, y, z), [(0.036, 0), (0.04, h * 0.05), (0.04, h * 0.58), (0.014, h * 0.78), (0.014, h)], c, 7)


def screen(x, y, z, yaw=0, c=SCREEN):
    """A bulky old monitor: this is a city that never throws anything away."""
    m = turn((0, yaw, 0))
    p = lambda a, b, d: tuple(m @ Vector((a, b, d)) + Vector((x, y, z)))
    box(p(0, 0.03, 0), (0.3, 0.06, 0.28), "a9a594", 0.01, (0, yaw, 0))
    box(p(0, 0.27, 0.02), (0.52, 0.42, 0.24), "bdb8a4", 0.03, (0, yaw, 0))
    box(p(0, 0.27, -0.16), (0.38, 0.32, 0.18), "a9a594", 0.04, (0, yaw, 0))
    box(p(0, 0.285, 0.142), (0.42, 0.31, 0.012), "*" + c, 0, (0, yaw, 0))
    kit("computerKeyboard", p(0, 0, 0.34), (0.44, 0, 0), yaw, {"_defaultMat": "bdb8a4", "metalDark": "8a8674"})


def flask(x, y, z, c, s=1.0):
    lathe((x, y, z), [(0.075 * s, 0), (0.08 * s, 0.015), (0.028 * s, 0.13 * s), (0.028 * s, 0.2 * s), (0.036 * s, 0.21 * s)], c, 10)


def drawers(x, z, w, h, d, c, n=3, face=1):
    box((x, h / 2 + 0.03, z), (w, h - 0.06, d), c, 0.012)
    for i in range(n):
        hh = (h - 0.1) / n
        y = 0.07 + hh * (i + 0.5)
        box((x, y, z + face * d / 2), (w - 0.05, hh - 0.025, 0.03), shade(c, 1.12), 0.008)
        box((x, y + hh * 0.2, z + face * (d / 2 + 0.025)), (0.14, 0.022, 0.025), BRASS, 0.005)


def crate(x, y, z, w, h, d, c=PALE, rot=0):
    m = turn((0, rot, 0))
    p = lambda a, b, e: tuple(m @ Vector((a, b, e)) + Vector((x, y, z)))
    r = (0, rot, 0)
    box(p(0, h / 2, 0), (w - 0.06, h - 0.04, d - 0.06), shade(c, 0.6), 0, r)
    n = max(2, round(h / 0.2))
    for i in range(n):
        yy = h * (i + 0.5) / n
        for s in (-1, 1):
            box(p(0, yy, s * (d / 2 - 0.02)), (w, h / n - 0.025, 0.035), shade(c, 0.92 + 0.12 * (i % 2)), 0.006, r)
            box(p(s * (w / 2 - 0.02), yy, 0), (0.035, h / n - 0.025, d), shade(c, 0.86 + 0.12 * (i % 2)), 0.006, r)
    k = max(3, round(w / 0.24))
    for i in range(k):
        box(p(w * ((i + 0.5) / k - 0.5), h - 0.01, 0), (w / k - 0.02, 0.035, d), shade(c, 1.0 + 0.1 * (i % 2)), 0.006, r)
    for s in (-1, 1):
        box(p(s * (w / 2 - 0.08), h / 2, d / 2 + 0.01), (0.1, h, 0.03), shade(c, 1.15), 0.006, r)


# ---------------------------------------------------------------------- offices

def desk(name, w, d, h=0.8, c=WOOD, leather=False, lamp=True, computer=True):
    box((0, h - 0.03, 0), (w, 0.06, d), shade(c, 1.15), 0.02)
    pw = min(0.55, w * 0.24)
    for s in (-1, 1):
        drawers(s * (w / 2 - pw / 2 - 0.06), 0, pw, h - 0.06, d - 0.14, c)
    box((0, h * 0.55, -d / 2 + 0.1), (w - 0.3, h * 0.72, 0.04), shade(c, 0.85), 0.008)
    if leather:
        box((0, h + 0.004, 0.08), (w * 0.4, 0.012, d * 0.62), "34503f", 0.004)
    if computer:
        screen(-w * 0.04, h, -0.12)
    if lamp:
        x = -w / 2 + 0.3
        lathe((x, h, -d / 2 + 0.28), [(0.11, 0), (0.11, 0.02), (0.02, 0.035)], IRON, 12)
        path([(x, h + 0.02, -d / 2 + 0.28), (x - 0.04, h + 0.38, -d / 2 + 0.24), (x + 0.12, h + 0.48, -d / 2 + 0.36)], 0.014, BRASS)
        lathe((x + 0.14, h + 0.4, -d / 2 + 0.38), [(0.12, 0), (0.05, 0.12), (0.02, 0.14)], "34684f", 12)
        box((x + 0.14, h + 0.4, -d / 2 + 0.38), (0.12, 0.015, 0.12), "*ffd9a0", 0)
    papers(w * 0.24, h, 0.06)
    papers(-w * 0.27, h, 0.16, -20)
    kit("books", (w * 0.38, h, -d / 2 + 0.24), (0.42, 0, 0), 0, {"_defaultMat": RED})
    mug(w * 0.15, h, d * 0.2, "c9c3ae")
    save(name)


def chair(at=(0, 0, 0), yaw=0, c=WOOD, h=0.92):
    kit("chair", at, (0.46, h, 0.48), yaw, {"wood": c})


def reception(name, w, d=1.2, h=1.1, c=WOOD, top=PALE, face=None, computer=True):
    """Counter with its public side to +Z and its working side open."""
    box((0, h - 0.035, 0.03), (w, 0.07, d - 0.06), top, 0.02)
    box((0, h / 2, d / 2 - 0.12), (w - 0.08, h - 0.08, 0.1), face or c, 0.01)
    for s in (-1, 1):
        box((s * (w / 2 - 0.07), h / 2, 0), (0.08, h - 0.08, d - 0.14), shade(c, 0.9), 0.01)
    n = max(2, round(w / 0.85))
    for i in range(n):
        x = w * ((i + 0.5) / n - 0.5)
        box((x, h * 0.55, d / 2 - 0.06), (w / n - 0.12, h * 0.6, 0.035), shade(face or c, 1.16), 0.014)
        drawers(x, -0.18, w / n - 0.06, h - 0.32, d * 0.5, shade(c, 0.9), 2, -1)
    box((0, 0.07, d / 2 - 0.1), (w - 0.06, 0.12, 0.13), BLACK, 0.01)
    if computer:
        screen(-w * 0.2, h, 0.0, 180)
        if w > 4.5:
            screen(w * 0.24, h, 0.0, 180)
        x = w * 0.05
        box((x, h + 0.04, -0.05), (0.24, 0.08, 0.22), IRON, 0.02)
        box((x, h + 0.12, -0.05), (0.32, 0.055, 0.07), IRON, 0.02)
        papers(-w * 0.4, h, 0.05)
        papers(w * 0.12, h, 0.12, -12)
        lathe((w * 0.38, h, 0.1), [(0.05, 0), (0.05, 0.12), (0.04, 0.12), (0.035, 0.03)], BLUE, 8)
        for i, r in enumerate((-12, 6, 15)):
            rod((w * 0.38, h + 0.04, 0.1), (w * 0.38 + 0.012 * r / 3, h + 0.2, 0.1 + 0.01 * i), 0.006, [RED, BRASS, BLACK][i], 5)
    save(name)


desk("desk_3", 3, 1.2)
desk("desk_archive", 3, 1.0, c="6d5138")
desk("desk_police", 2.6, 1.2, c="5b6468")
desk("desk_minister", 4, 1.6, c="5a3524", leather=True)
reception("reception_4", 4, 1.2, 1.0, "7f8c90", "c3ccce", GREEN)
reception("reception_5", 5, 1.2, 1.1, "9fb0b0", "dbe2e0", "6f9a94")
reception("reception_police", 6, 0.9, 1.1, "4b5560", "8a7a5c", "3b4a60")
reception("reception_ministry", 6, 1.4, 1.1, "5a3a26", "8a6a45", "6d4a30")
reception("reception_clinic", 5, 1.2, 1.0, "9fb0b0", "dbe2e0", "8fb0a4")

# Guard's desk: a bank of cameras showing nothing.
box((0, 0.77, 0), (2.6, 0.06, 1.0), "8a7a64", 0.02)
for s in (-1, 1):
    drawers(s * 0.98, 0, 0.5, 0.74, 0.86, "4f5a5e")
box((0, 1.12, -0.32), (1.9, 0.62, 0.3), IRON, 0.03)
for i in range(3):
    for k in range(2):
        box((-0.6 + i * 0.6, 0.98 + k * 0.29, -0.165), (0.5, 0.24, 0.012), "*" + ["7fb8d8", "5f98b8", "8fc4d0"][(i + k) % 3], 0.004)
mug(0.7, 0.8, 0.2, RED)
papers(0.35, 0.8, 0.22)
kit("radio", (-0.95, 0.8, 0.1), (0.42, 0, 0), 10, {"_defaultMat": DARK})
save("desk_guard")

kit("chairDesk", (0, 0, 0), (0.72, 1.12, 0.72), 0, {"carpet": "2f3a44", "_defaultMat": "2f3a44"})
save("chair_office")

# A pair of steel lockers.
for i in range(2):
    x = -0.3 + i * 0.6
    box((x, 0.95, 0), (0.59, 1.86, 0.66), "5d7480", 0.012)
    box((x, 0.96, 0.335), (0.53, 1.74, 0.03), "6d8794", 0.012)
    for q in range(4):
        box((x, 1.62 - q * 0.055, 0.355), (0.28, 0.018, 0.015), "33444c", 0)
    box((x + 0.19, 0.98, 0.365), (0.035, 0.14, 0.03), "b7c0c2", 0.008)
    box((x, 1.32, 0.355), (0.16, 0.07, 0.012), CREAM, 0)
box((0.1, 1.95, 0.02), (0.5, 0.12, 0.42), "7a6a4a", 0.02, (0, 12, 0))
save("lockers")

for z in (-0.24, 0, 0.24):
    box((0, 0.47, z), (3, 0.05, 0.2), PALE, 0.015)
for x in (-1.25, 0, 1.25):
    box((x, 0.22, 0), (0.06, 0.44, 0.6), IRON, 0.015)
    box((x, 0.03, 0), (0.1, 0.05, 0.7), IRON, 0.01)
save("bench_locker")

# Coffee machine nobody has serviced.
box((0, 0.92, -0.02), (1.36, 1.8, 0.62), "7c2f2a", 0.05)
box((-0.17, 1.16, 0.3), (0.9, 1.1, 0.05), BLACK, 0.02)
box((-0.17, 1.52, 0.33), (0.82, 0.28, 0.02), "*ffcf8a", 0.005)
for i in range(4):
    lathe((-0.46 + i * 0.2, 0.92, 0.31), [(0.05, 0), (0.065, 0.16)], ["d8d2c0", "a85a3a"][i % 2], 8)
box((-0.17, 0.89, 0.33), (0.86, 0.04, 0.12), STEEL, 0.01)
for i in range(5):
    box((0.5, 1.6 - i * 0.12, 0.31), (0.18, 0.07, 0.03), "*9fe8b0" if i == 0 else CREAM, 0.008)
box((0.5, 0.86, 0.31), (0.2, 0.22, 0.03), IRON, 0.01)
box((-0.1, 0.34, 0.3), (0.94, 0.3, 0.04), "5a211d", 0.015)
save("vending")

kit("pottedPlant", (0, 0, 0), (0.95, 1.6, 1.0), 20, {"_defaultMat": "8a5a42", "carpet": "8a5a42"})
save("plant")

# --------------------------------------------------------------------- hospital

def castors(w, d, c=IRON):
    for x in (-1, 1):
        for z in (-1, 1):
            rod((x * w / 2 - 0.02, 0.07, z * d / 2), (x * w / 2 + 0.02, 0.07, z * d / 2), 0.07, BLACK, 10)
            rod((x * w / 2, 0.07, z * d / 2), (x * w / 2, 0.34, z * d / 2), 0.022, c)


castors(0.86, 1.9, STEEL)
box((0, 0.36, 0), (0.98, 0.08, 2.16), STEEL, 0.02)
pad((0, 0.49, 0.02), (0.96, 0.2, 2.1), "e4eaea")
pad((0, 0.63, -0.8), (0.72, 0.15, 0.42), "f2f5f5")
pad((0, 0.55, 0.78), (1.0, 0.16, 0.62), "6fa39c")
for z, h in ((-1.12, 1.05), (1.12, 0.8)):
    for x in (-0.46, 0.46):
        rod((x, 0.3, z), (x, h, z), 0.025, "b7c0c2")
    box((0, h - 0.14, z), (0.9, 0.34, 0.05), "c9b48c", 0.03)
for s in (-1, 1):
    path([(s * 0.53, 0.42, -0.62), (s * 0.53, 0.76, -0.56), (s * 0.53, 0.76, 0.06), (s * 0.53, 0.42, 0.12)], 0.016, "b7c0c2")
    rod((s * 0.53, 0.59, -0.6), (s * 0.53, 0.59, 0.1), 0.012, "b7c0c2")
box((0, 0.7, 1.17), (0.26, 0.32, 0.03), CREAM, 0.01)
rod((-0.72, 0.03, -0.95), (-0.72, 1.75, -0.95), 0.016, "b7c0c2")
lathe((-0.72, 0, -0.95), [(0.17, 0), (0.17, 0.03), (0.03, 0.06)], STEEL, 10)
rod((-0.84, 1.75, -0.95), (-0.6, 1.75, -0.95), 0.012, "b7c0c2")
pad((-0.6, 1.58, -0.95), (0.14, 0.26, 0.06), "bfe0dc")
path([(-0.6, 1.46, -0.95), (-0.62, 1.0, -0.85), (-0.45, 0.68, -0.6)], 0.006, "bfe0dc", 4)
save("bed_hospital")

lathe((0, 0, 0), [(0.4, 0), (0.4, 0.08), (0.16, 0.14), (0.13, 0.7), (0.24, 0.76)], STEEL, 14, 1.4)
for z, l in ((-0.82, 0.62), (0.0, 0.94), (0.82, 0.62)):
    box((0, 0.8, z), (0.74, 0.06, l), STEEL, 0.015)
    pad((0, 0.88, z), (0.72, 0.13, l), "3f6f6a")
box((0.0, 0.96, 0.25), (0.8, 0.03, 1.3), "8fc4b8", 0.012)
for s in (-1, 1):
    box((s * 0.4, 0.82, 0.25), (0.02, 0.26, 1.3), "7fb4a8", 0.008)
save("table_operating")

rod((0, 0.04, 0), (0, 1.9, 0), 0.03, "b7c0c2")
lathe((0, 0, 0), [(0.3, 0), (0.3, 0.05), (0.05, 0.1)], STEEL, 14)
path([(0, 1.9, 0), (0.25, 2.1, 0), (0.6, 1.95, 0)], 0.025, "b7c0c2")
lathe((0.62, 1.78, 0), [(0.3, 0), (0.3, 0.05), (0.12, 0.16), (0.04, 0.2)], WHITE, 16)
for i in range(6):
    lathe((0.62 + 0.18 * math.cos(i * 1.047), 1.765, 0.18 * math.sin(i * 1.047)), [(0.07, 0), (0.07, 0.02)], "*e8f4ee", 8)
save("lamp_surgical")

castors(0.5, 0.7)
for y in (0.4, 0.86):
    box((0, y, 0), (0.6, 0.03, 0.82), "b7c0c2", 0.01)
for x in (-1, 1):
    for z in (-1, 1):
        rod((x * 0.26, 0.3, z * 0.36), (x * 0.26, 0.92, z * 0.36), 0.014, "b7c0c2")
box((0, 0.885, 0), (0.46, 0.02, 0.6), "7fb4a8", 0)
for i in range(6):
    rod((-0.14, 0.905, -0.22 + i * 0.085), (0.12, 0.905, -0.22 + i * 0.085), 0.008, "dfe7e8", 5)
box((0, 0.47, 0), (0.36, 0.12, 0.3), WHITE, 0.015)
save("trolley")

random.seed(4)
for x in (-0.98, 0, 0.98):
    box((x, 0.9, 0), (0.04, 1.8, 0.66), GREY, 0.006)
for k in range(5):
    box((0, 0.06 + k * 0.42, 0), (2, 0.035, 0.68), "7f898d", 0.006)
    if k == 4:
        break
    for half in (-0.94, 0.04):
        x = half
        while x < half + 0.82:
            w = random.uniform(0.05, 0.1)
            h = random.uniform(0.27, 0.35)
            box((x + w / 2, 0.08 + k * 0.42 + h / 2, 0.02), (w - 0.006, h, 0.5), random.choice(["9a7f52", "b39a68", "7f8f7a", "6a7f8f", "8f5a4a", "c0b494"]), 0.004)
            x += w + (0.12 if random.random() < 0.1 else 0)
for x in (-0.5, 0.45):
    crate(x, 1.76, 0, 0.6, 0.3, 0.44, "a08a60", 6)
save("shelf_files")

# ------------------------------------------------------------------- laboratory
box((0, 0.87, 0), (4, 0.06, 1.4), "4a5558", 0.015)
for i in range(5):
    drawers(-1.6 + i * 0.8, 0.0, 0.77, 0.84, 1.24, "c3cccf", 3 if i % 2 else 1)
box((0, 1.28, -0.1), (3.6, 0.03, 0.32), GLASS, 0.008)
for x in (-1.75, 0, 1.75):
    box((x, 1.12, -0.1), (0.04, 0.48, 0.3), STEEL, 0.008)
random.seed(9)
for i in range(9):
    flask(-1.5 + i * 0.36, 1.295, -0.1 + random.uniform(-0.06, 0.06), ["*6fe39a", "9fc4c8", "*4fb890", "b8a0c8", "c9d8d8"][i % 5], random.uniform(0.75, 1.1))
for x in (-1.2, 1.1):
    box((x, 0.95, 0.3), (0.5, 0.1, 0.16), PALE, 0.012)
    for i in range(6):
        rod((x - 0.19 + i * 0.076, 0.92, 0.3), (x - 0.19 + i * 0.076, 1.12, 0.3), 0.018, "*6fe39a" if i % 3 == 0 else GLASS, 7)
box((-0.1, 0.92, 0.32), (0.22, 0.04, 0.28), IRON, 0.012)   # microscope
box((-0.1, 1.08, 0.24), (0.07, 0.32, 0.08), "c9ccc4", 0.02)
rod((-0.1, 1.03, 0.36), (-0.1, 1.32, 0.3), 0.03, IRON, 9)
box((-0.1, 0.99, 0.35), (0.18, 0.02, 0.16), BLACK, 0.004)
papers(0.45, 0.9, 0.35)
for i in range(3):
    lathe((1.6, 0.9, 0.05 + i * 0.2), [(0.07, 0), (0.075, 0.02)], GLASS, 12)
box((-1.7, 1.0, 0.35), (0.34, 0.2, 0.36), WHITE, 0.03)
save("bench_lab")

box((0, 0.36, 0), (3.2, 0.72, 0.74), "2f383d", 0.03)
box((0, 0.76, 0.08), (3.2, 0.1, 0.86), "414c52", 0.03, (14, 0, 0))
for i in range(4):
    box((-1.2 + i * 0.8, 0.4, 0.38), (0.7, 0.56, 0.02), "39444a", 0.012)
    for q in range(3):
        box((-1.2 + i * 0.8, 0.28 + q * 0.07, 0.395), (0.44, 0.02, 0.01), BLACK, 0)
for i in range(22):
    c = ["*63e59a", "*e0a840", "*d85a4a", CREAM, "8a9498"][i * 7 % 5]
    box((-1.4 + (i % 11) * 0.28, 0.835 - 0.055 * (i // 11), 0.0 + 0.2 * (i // 11)), (0.09, 0.03, 0.07), c, 0.006, (14, 0, 0))
for i in range(3):
    box((-1.05 + i * 1.05, 1.32, -0.2), (0.98, 0.78, 0.16), "262d31", 0.03)
    box((-1.05 + i * 1.05, 1.33, -0.112), (0.86, 0.62, 0.012), "*245f42", 0.004)
    for q in range(4):
        box((-1.05 + i * 1.05 - 0.08 * (q % 3), 1.54 - q * 0.13, -0.1), (0.62 - 0.12 * (q * (i + 1) % 3), 0.035, 0.01), "*7cf0ae", 0)
save("console")


def tank(name, w, h, glow, d=None, lump=True):
    r = w / 2 - 0.06
    lathe((0, 0, 0), [(r + 0.06, 0), (r + 0.06, 0.24), (r - 0.02, 0.3)], "3c494d", 20)
    lathe((0, 0.3, 0), [(r - 0.05, 0), (r - 0.05, h - 0.62)], "*" + glow, 20)
    lathe((0, h - 0.34, 0), [(r - 0.02, 0), (r + 0.05, 0.05), (r + 0.05, 0.2), (r * 0.5, 0.32), (r * 0.18, 0.34)], "4f5f64", 20)
    for i in range(8):
        a = math.tau * (i + 0.5) / 8
        rod((r * math.cos(a), 0.26, r * math.sin(a)), (r * math.cos(a), h - 0.3, r * math.sin(a)), 0.03, STEEL, 6)
    for y in (0.36, h * 0.52, h - 0.38):
        lathe((0, y, 0), [(r - 0.04, 0), (r + 0.015, 0.0), (r + 0.015, 0.05), (r - 0.04, 0.05)], "5f7075", 20)
    if lump:      # something is growing in it
        lathe((0, h * 0.36, r - 0.09), [(0.02, 0), (r * 0.3, 0.12), (r * 0.36, 0.3), (r * 0.2, 0.52), (0.02, 0.6)], shade(glow, 0.35), 9, 0.25)
    path([(r * 0.4, h - 0.1, -r * 0.3), (r * 0.7, h + 0.12, -r * 0.6), (r * 0.7, h + 0.12, -r - 0.1), (r * 0.7, 0.2, -r - 0.05)], 0.04, "7a5a48", 8)
    box((r * 0.75, 0.62, r * 0.72), (0.26, 0.3, 0.12), IRON, 0.02, (0, 45, 0))
    box((r * 0.82, 0.66, r * 0.79), (0.16, 0.1, 0.02), "*e0a840", 0, (0, 45, 0))
    save(name)


tank("tank", 1.6, 2.2, "3f9a72")
tank("tank_tall", 1.6, 2.6, "3fae7a")
tank("vat", 3.2, 2.4, "b8482e")

# Stacked cages.
for k in range(2):
    y = k * 0.7
    box((0, y + 0.04, 0), (1.3, 0.07, 0.9), "4c585c", 0.012)
    box((0, y + 0.66, 0), (1.3, 0.05, 0.9), "59656a", 0.012)
    box((0, y + 0.35, -0.42), (1.24, 0.58, 0.03), "2c3538", 0)
    for x in (-0.63, 0, 0.63):
        box((x, y + 0.35, 0), (0.04, 0.6, 0.88), "59656a" if x else "3a4549", 0.008)
    for i in range(13):
        x = -0.58 + i * 0.0966
        rod((x, y + 0.07, 0.42), (x, y + 0.64, 0.42), 0.009, "a9b4b6", 5)
    rod((-0.62, y + 0.36, 0.43), (0.62, y + 0.36, 0.43), 0.01, "a9b4b6", 5)
    for x in (-0.32, 0.32):
        box((x, y + 0.09, 0), (0.54, 0.05, 0.76), "9a8450", 0.02)
        box((x + 0.2, y + 0.36, 0.45), (0.09, 0.09, 0.03), BRASS, 0.01)
    x = 0.3 if k else -0.34
    pad((x, y + 0.2, -0.05), (0.26, 0.17, 0.36), "b8b4aa")
    pad((x, y + 0.2, 0.17), (0.15, 0.13, 0.16), "b8b4aa")
box((0.2, 1.43, 0), (0.5, 0.06, 0.36), CREAM, 0.01, (0, 14, 0))
save("cages")

for w in (1.4, 1.6, 2.0, 2.2):
    a = w * 0.56
    crate(-w / 2 + a / 2, 0, 0, a - 0.02, 0.98, 1.14)
    b = w - a
    crate(w / 2 - b / 2, 0, 0.1, b - 0.02, 0.52, 0.9, "94744c")
    kit("cardboardBoxClosed", (w / 2 - b / 2, 0.52, 0.08), (min(0.52, b - 0.04), 0.4, 0.5), 9, {"_defaultMat": "a8875a", "wood": "a8875a", "woodDark": "8a6c46"})
    save("crates_%d" % round(w * 10))


def boiler(name, w):
    r = 0.62
    for z in (-w * 0.28, w * 0.28):
        box((0, 0.14, z), (1.3, 0.28, 0.24), "4a3a34", 0.02)
    bm_z = w / 2 - 0.14
    prof = [(0.1, -bm_z), (r * 0.7, -bm_z + 0.02), (r, -bm_z + 0.16), (r, bm_z - 0.1), (r * 0.98, bm_z)]
    a = [Vector((0, 0.86, z)) for _, z in prof]
    for (r1, z1), (r2, z2) in zip(prof, prof[1:]):
        rod((0, 0.86, z1), (0, 0.86, z2), r1, "6d4c3e", 20, r2)
    for q in range(4):
        z = -bm_z + 0.3 + q * (2 * bm_z - 0.6) / 3
        rod((0, 0.86, z - 0.04), (0, 0.86, z + 0.04), r + 0.02, "543a30", 20)
    rod((0, 0.86, bm_z), (0, 0.86, bm_z + 0.05), r * 0.9, "3a2c28", 20)
    box((0, 0.62, bm_z + 0.08), (0.62, 0.4, 0.07), IRON, 0.03)
    box((0, 0.62, bm_z + 0.12), (0.46, 0.24, 0.015), "*ff6a2a", 0)
    for i in range(5):
        rod((-0.18 + i * 0.09, 0.5, bm_z + 0.135), (-0.18 + i * 0.09, 0.74, bm_z + 0.135), 0.014, BLACK, 5)
    lathe((0.0, 1.12, bm_z + 0.05), [(0.1, 0), (0.1, 0.03)], CREAM, 12)
    rod((0, 1.14, bm_z + 0.05), (0, 1.14, bm_z + 0.09), 0.1, CREAM, 12)
    rod((-0.35, 1.4, -w * 0.2), (-0.35, 2.1, -w * 0.2), 0.12, "543a30", 12)
    path([(0.3, 1.4, 0.1), (0.3, 1.66, 0.1), (1.1, 1.66, 0.1), (1.1, 0.0, 0.1)], 0.06, "7a5a48", 8)
    for x in (-1.05, ):       # coal
        random.seed(3)
        for i in range(22):
            s = random.uniform(0.14, 0.3)
            box((x + random.uniform(-0.4, 0.25), s * 0.35 + 0.16 * (i % 3), random.uniform(-0.8, 0.8) * (1 - 0.25 * (i % 3))), (s, s * 0.8, s), ["16181a", "202326", "2a2d30"][i % 3], 0.03,
                (random.uniform(0, 80), random.uniform(0, 90), 0))
    lathe((1.2, 0.9, 0.1), [(0.02, 0), (0.12, 0.0), (0.12, 0.04), (0.02, 0.04)], RED, 10)
    save(name)


boiler("boiler_34", 3.4)
boiler("boiler_30", 3.0)

# ------------------------------------------------------------- bars and kitchens

def bar(name, w, c, top, seats):
    """Customers on `seats` (+1 is +Z), the barkeep on the other side."""
    f = seats
    h = 1.1
    box((0, h - 0.04, f * 0.04), (w, 0.08, 0.92), top, 0.025)
    box((0, h / 2 - 0.04, f * 0.26), (w - 0.1, h - 0.1, 0.12), c, 0.01)
    n = round(w / 1.0)
    for i in range(n):
        x = w * ((i + 0.5) / n - 0.5)
        box((x, 0.58, f * 0.335), (w / n - 0.14, 0.62, 0.04), shade(c, 1.22), 0.018)
        for y in (0.12, 0.52):     # the barkeep's shelves
            box((x, y, -f * 0.08), (w / n - 0.04, 0.035, 0.56), shade(c, 0.85), 0.006)
        box((x - w / n / 2, 0.52, -f * 0.08), (0.05, 1.0, 0.58), shade(c, 0.8), 0.006)
        for q in range(5):
            xx = x + (q - 2) * (w / n) * 0.17
            if (i + q) % 4:
                if (i // 2) % 2:
                    bottle(xx, 0.54, -f * 0.18, ["4a7a52", "8a5a2a", "b8a878", "7a2f2a"][(i + q) % 4], 0.32)
                else:
                    lathe((xx, 0.54, -f * 0.2), [(0.04, 0), (0.05, 0.14)], GLASS, 8)
            lathe((xx, 0.14, -f * 0.16), [(0.07, 0), (0.07, 0.24)], ["8a7a5a", "6a7276"][q % 2], 8)
    rod((-w / 2 + 0.1, 0.2, f * 0.46), (w / 2 - 0.1, 0.2, f * 0.46), 0.025, BRASS)
    for i in range(3):      # taps
        x = -w * 0.08 + i * 0.16
        rod((x, h, 0), (x, h + 0.26, 0), 0.022, BRASS)
        rod((x, h + 0.2, 0), (x, h + 0.2, -f * 0.12), 0.014, BRASS)
        box((x, h + 0.33, 0), (0.04, 0.13, 0.04), [RED, "e0c070", GREEN][i], 0.012)
    random.seed(int(w))
    for i in range(int(w * 1.4)):
        x = random.uniform(-w / 2 + 0.3, w / 2 - 0.3)
        if abs(x + w * 0.08 - 0.16) < 0.5:
            continue
        if i % 3 == 0:
            bottle(x, h, random.uniform(-0.1, 0.2), ["4a7a52", "8a5a2a"][i % 2], 0.28)
        else:
            lathe((x, h, random.uniform(-0.1, 0.3)), [(0.036, 0), (0.044, 0.12)], ["d8a040", GLASS][i % 2], 8)
    lathe((w * 0.32, h, 0.02), [(0.11, 0), (0.11, 0.012)], IRON, 12)
    kit("radio", (w * 0.42, h, -f * 0.1), (0.4, 0, 0), 180 if f < 0 else 0, {"_defaultMat": DARK})
    k = int(w / 1.5)
    for i in range(k):
        kit("stoolBar", (w * ((i + 0.5) / k - 0.5), 0, f * 0.72), (0.42, 0.78, 0.42), i * 25, {"_defaultMat": RED, "carpet": RED})
    save(name)


bar("bar_12", 12, "5a3a24", "8a5f38", -1)
bar("bar_10", 10, "4f3a2a", "7d5a3a", 1)


def back_bar(name, w, c):
    """Bottles against the wall behind the barkeep, lit from below. Open both ways."""
    box((0, 0.4, 0), (w, 0.8, 0.36), c, 0.015)
    n = round(w / 1.2)
    for i in range(n):
        x = w * ((i + 0.5) / n - 0.5)
        for f in (-1, 1):
            box((x, 0.42, f * 0.185), (w / n - 0.08, 0.6, 0.02), shade(c, 1.2), 0.012)
    for y in (0.82, 1.24):
        box((0, y, 0), (w, 0.035, 0.32), shade(c, 1.35), 0.008)
        box((0, y + 0.022, 0), (w - 0.1, 0.01, 0.06), "*e08a35", 0)
    for i in range(n + 1):
        box((w * (i / n - 0.5) * 0.995, 1.05, 0), (0.05, 0.48, 0.3), c, 0.008)
    random.seed(7)
    for y in (0.845, 1.262):
        x = -w / 2 + 0.12
        while x < w / 2 - 0.1:
            c2 = random.choice(["4a7a52", "8a5a2a", "c8a050", "7a2f2a", "9fc4c8", "3f5f7a", "d8d2c0"])
            bottle(x, y, random.uniform(-0.05, 0.05), c2, random.uniform(0.24, 0.36))
            x += random.uniform(0.1, 0.19)
    save(name)


back_bar("backbar_12", 11.4, "4a2f1e")
back_bar("backbar_10", 9.4, "43301f")

# Canteen counter: trays, soup, a glass guard.
h = 1.1
box((0, h - 0.2, 0), (14, 0.06, 1.0), "b7c0c2", 0.015)
box((0, 0.44, 0), (13.8, 0.84, 0.86), "8a7a5c", 0.02)
for i in range(12):
    box((-6.35 + i * 1.154, 0.46, 0.44), (1.0, 0.64, 0.03), "a08e68", 0.016)
for z in (0.62, 0.7, 0.78):
    rod((-6.8, 0.84, z), (6.8, 0.84, z), 0.018, "b7c0c2")
for i in range(7):
    x = -5.4 + i * 1.8
    if i % 2 == 0:
        lathe((x, 0.93, -0.05), [(0.26, 0), (0.28, 0.02), (0.28, 0.32), (0.25, 0.32), (0.25, 0.27)], STEEL, 16)
        lathe((x, 1.19, -0.05), [(0.245, 0), (0.24, 0.012)], ["a8502a", "8a9a4a"][i // 2 % 2], 16)
        rod((x + 0.1, 1.15, -0.05), (x + 0.34, 1.46, -0.12), 0.014, "b7c0c2")
    else:
        box((x, 0.96, -0.05), (1.1, 0.08, 0.6), "9aa4a6", 0.02)
        for q in range(3):
            box((x - 0.35 + q * 0.35, 0.995, -0.05), (0.3, 0.03, 0.5), ["c8a050", "7a8a4a", "b06a4a"][q], 0.014)
for i in range(8):
    rod((-6.65 + i * 1.9, 0.92, 0.36), (-6.65 + i * 1.9, 1.42, 0.3), 0.018, "b7c0c2")
box((0, 1.42, 0.2), (13.4, 0.025, 0.42), GLASS, 0.006, (12, 0, 0))
for i in range(9):
    lathe((6.35, 0.93 + i * 0.02, -0.2), [(0.12, 0), (0.15, 0.018)], WHITE, 12)
for i in range(6):
    box((-6.4, 0.94 + i * 0.022, 0.05), (0.5, 0.016, 0.38), "a8674a", 0.004, (0, i * 2, 0))
save("counter_canteen")

lathe((0, 0, 0), [(0.32, 0), (0.32, 0.05), (0.07, 0.1), (0.06, 0.68), (0.16, 0.71)], IRON, 14)
lathe((0, 0.71, 0), [(0.58, 0), (0.6, 0.02), (0.6, 0.05)], "7a5636", 20)
for i in range(4):
    a = math.radians(45 + 90 * i)
    kit("stoolBar", (0.62 * math.cos(a), 0, 0.62 * math.sin(a)), (0.38, 0.5, 0.38), i * 31, {"_defaultMat": RED, "carpet": RED})
lathe((0.03, 0.76, 0), [(0.05, 0), (0.055, 0.1)], "*ff9d4a", 10)
for a, c in ((0.8, "d8a040"), (3.4, GLASS), (4.6, "d8a040")):
    lathe((0.34 * math.cos(a), 0.76, 0.34 * math.sin(a)), [(0.036, 0), (0.046, 0.13)], c, 8)
bottle(-0.12, 0.76, 0.2, "4a7a52")
lathe((0.2, 0.76, -0.25), [(0.07, 0), (0.09, 0.025)], GREY, 10)
save("table_bar")

box((0, 0.72, 0), (2.4, 0.05, 0.84), "a08a60", 0.02)
for x in (-0.95, 0.95):
    for s in (-1, 1):
        rod((x, 0, s * 0.34), (x, 0.7, s * 0.2), 0.025, GREY)
        rod((x, 0.0, s * 0.7), (x, 0.42, s * 0.62), 0.022, GREY)
    rod((x, 0.3, -0.62), (x, 0.3, 0.62), 0.02, GREY)
for s in (-1, 1):
    box((0, 0.44, s * 0.62), (2.3, 0.05, 0.28), "8a744c", 0.018)
for x, z, c in ((-0.7, 0.18, "a8502a"), (0.1, -0.2, "8a9a4a"), (0.75, 0.15, "a8502a")):
    box((x, 0.755, z), (0.42, 0.015, 0.3), "6d7a7c", 0.004)
    lathe((x, 0.762, z), [(0.05, 0), (0.1, 0.05), (0.09, 0.05), (0.085, 0.04)], WHITE, 12)
    lathe((x, 0.795, z), [(0.084, 0), (0.083, 0.004)], c, 12)
    mug(x + 0.15, 0.762, z - 0.05)
save("table_canteen")

# -------------------------------------------------------------- homes and school
for x in (-1.02, 1.02):
    box((x, 0.67, 0), (1.8, 0.05, 0.62), PALE, 0.02, (5, 0, 0))
    box((x, 0.5, -0.02), (1.68, 0.2, 0.5), shade(PALE, 0.8), 0.012)
    for s in (-1, 1):
        for z in (-0.22, 0.24):
            rod((x + s * 0.8, 0, z), (x + s * 0.8, 0.62, z), 0.02, "4f7a68")
    for s in (-0.42, 0.42):
        kit("chair", (x + s, 0, 0.52), (0.4, 0.8, 0.4), 180, {"wood": "8a6a42"})
        box((x + s, 0.715, 0.04), (0.3, 0.018, 0.22), [WHITE, "c86a4a", "5f8aa0"][int(x + s * 5) % 3], 0.003, (5, 9 * s, 0))
save("desks_school")

kit("tableCloth", (0, 0, 0), (1.9, 0.78, 1.1), 0, {"_defaultMat": "b0603f", "wood": DARK, "carpetWhite": "c9bfa2"})
for x, z, y in ((-0.5, 0.74, 180), (0.45, 0.76, 172), (0.0, -0.76, 4), (1.15, 0, -86)):
    chair((x, 0, z), y, "6b4a30")
lathe((0, 0.78, 0), [(0.07, 0), (0.1, 0.06), (0.05, 0.16), (0.07, 0.2)], BLUE, 12)
for i in range(5):
    rod((0, 0.94, 0), (0.1 * math.cos(i * 1.3), 1.16, 0.1 * math.sin(i * 1.3)), 0.012, "5a8a4a", 5)
    lathe((0.1 * math.cos(i * 1.3), 1.14, 0.1 * math.sin(i * 1.3)), [(0.02, 0), (0.045, 0.03), (0.01, 0.06)], "d8a040", 7)
for x, z in ((-0.55, 0.28), (0.5, -0.25)):
    lathe((x, 0.78, z), [(0.08, 0), (0.12, 0.02)], WHITE, 12)
    mug(x + 0.2, 0.78, z, "c86a4a")
save("table_home")

for i, n in enumerate(["kitchenCabinetDrawer", "kitchenSink", "kitchenCabinet", "kitchenStove"]):
    kit(n, (-2.0 + i * 1.02 + (0.03 if n == "kitchenStove" else 0), 0, 0), (1.0, 1.24 if n == "kitchenSink" and False else 1.0, 0.95), 0, {"_defaultMat": CREAM, "wood": "9aa88a", "woodDark": PALE, "metal": "b7c0c2"})
kit("kitchenFridge", (2.05, 0, 0), (0.85, 1.75, 0.85), 0, {"_defaultMat": "d8d2bc", "metal": "d8d2bc", "metalLight": "c8c2ac"})
lathe((1.0, 1.0, -0.15), [(0.13, 0), (0.15, 0.03), (0.13, 0.16), (0.03, 0.2)], RED, 14)
kit("radio", (0.0, 1.0, -0.2), (0.4, 0, 0), 12, {"_defaultMat": DARK})
for i in range(3):
    lathe((-2.2 + i * 0.2, 1.0, -0.2), [(0.07, 0), (0.07, 0.17 - i * 0.03), (0.02, 0.2 - i * 0.03)], [CREAM, "c86a4a", "7a9a8a"][i], 10)
save("kitchen")

kit("bedDouble", (0, 0, 0), (2.1, 1.05, 3.0), 0, {"_defaultMat": "d6ccb8", "carpet": "7d4f58", "carpetWhite": "d6ccb8", "wood": "6b4a30", "carpetDarker": "633c46"})
save("bed_double")

kit("sideTableDrawers", (0, 0, 0), (0.85, 0.66, 0.6), 0, {"wood": "8a6a42", "woodDark": "6b4a30"})
kit("lampRoundTable", (-0.16, 0.66, 0), (0, 0.52, 0), 0)
kit("books", (0.2, 0.66, 0.05), (0.3, 0, 0), 14, {"_defaultMat": BLUE})
save("nightstand")

kit("rugRectangle", (0, 0, 0), (3.0, 0.03, 2.0), 0, {"carpet": "7a3f34", "carpetWhite": "b89a68", "carpetDarker": "5a2f2a", "_defaultMat": "b89a68"})
save("rug")

kit("cabinetTelevision", (0, 0, 0), (1.5, 0.5, 0.5), 0, {"wood": "6b4a30"})
kit("televisionVintage", (0, 0.5, 0), (0.75, 0, 0), 0, {"_defaultMat": "5a3f2a", "glass": "*7f9ab8"})
kit("plantSmall1", (0.55, 0.5, 0), (0, 0.3, 0), 0)
save("television")

kit("loungeSofa", (0, 0, 0), (2.0, 0.85, 0.85), 0, {"carpet": "5f6f5a", "_defaultMat": "5f6f5a", "carpetDarker": "4c5a48"})
pad((-0.6, 0.55, 0.05), (0.4, 0.36, 0.16), "b0603f", (-18, 14, 0))
save("sofa")

kit("coatRackStanding", (0, 0, 0), (0.55, 1.8, 0.55), 0, {"wood": DARK})
pad((0.14, 1.2, 0.1), (0.3, 0.8, 0.2), "4a5560")
save("coat_rack")


def cot(name, blanket):
    for x in (-0.46, 0.46):
        for z in (-1.0, 1.0):
            rod((x, 0, z), (x, 0.72 if z < 0 else 0.6, z), 0.024, IRON)
        rod((x, 0.32, -1), (x, 0.32, 1), 0.022, IRON)
    for z, h in ((-1.0, 0.72), (1.0, 0.6)):
        rod((-0.46, h, z), (0.46, h, z), 0.024, IRON)
        for i in range(4):
            rod((-0.28 + i * 0.187, 0.32, z), (-0.28 + i * 0.187, h, z), 0.012, IRON, 5)
    pad((0, 0.42, 0), (0.92, 0.16, 1.96), "c9c4b4")
    pad((0, 0.48, 0.32), (0.98, 0.12, 1.3), blanket)
    pad((0, 0.53, -0.76), (0.62, 0.12, 0.34), "dcd8ca")
    save(name)


cot("cot_green", "5f6f52")
cot("cot_grey", "6a7378")

# ----------------------------------------------------------- factory, port, yard

def tractor(name, c):
    """Half built, sitting on the line. Nose to +X; 5 long."""
    box((0, 0.14, 0), (5, 0.28, 1.3), "3a3f42", 0.03)
    for i in range(9):
        rod((-2.2 + i * 0.55, 0.3, -0.6), (-2.2 + i * 0.55, 0.3, 0.6), 0.06, GREY, 8)
    box((0.9, 0.86, 0), (1.9, 0.4, 0.5), "33383b", 0.04)
    box((1.05, 1.22, 0), (1.7, 0.5, 0.62), c, 0.12, seg=2)
    box((1.92, 1.1, 0), (0.06, 0.62, 0.54), "2a2e30", 0.02)
    for z in (-0.17, 0.17):
        rod((1.94, 1.28, z), (1.98, 1.28, z), 0.08, CREAM, 10)
    rod((1.2, 1.45, 0.16), (1.2, 2.0, 0.16), 0.04, IRON)
    box((-0.4, 0.88, 0), (1.0, 0.26, 0.9), "33383b", 0.03)
    pad((-0.62, 1.16, 0), (0.44, 0.16, 0.46), BLACK)
    pad((-0.84, 1.4, 0), (0.12, 0.42, 0.46), BLACK)
    rod((0.12, 1.1, 0), (-0.1, 1.42, 0), 0.02, IRON)
    rod((-0.12, 1.41, 0), (-0.09, 1.45, 0), 0.19, BLACK, 14)
    for x in (-1.05, 0.12):
        for z in (-0.5, 0.5):
            rod((x, 1.0, z), (x * 0.92, 2.2, z * 0.92), 0.035, c)
    box((-0.45, 2.22, 0), (1.35, 0.06, 1.12), c, 0.03)
    for z, s in ((-0.86, -1), (0.86, 1)):
        rod((-0.55, 0.92, z - 0.17), (-0.55, 0.92, z + 0.17), 0.64, "1d2022", 22)
        for q in range(14):
            a = math.tau * q / 14
            box((-0.55 + 0.65 * math.cos(a), 0.92 + 0.65 * math.sin(a), z), (0.08, 0.1, 0.34), "2a2d2f", 0.01, (0, 0, math.degrees(a)))
        rod((-0.55, 0.92, z + s * 0.12), (-0.55, 0.92, z + s * 0.19), 0.36, "c8a040", 16)
        box((-0.55, 1.62, z * 0.95), (1.1, 0.05, 0.4), c, 0.02)
        if s < 0:      # the near front wheel is still missing
            rod((1.5, 0.64, z * 0.72 - 0.1), (1.5, 0.64, z * 0.72 + 0.1), 0.36, "1d2022", 18)
    rod((1.5, 0.64, 0.2), (1.5, 0.64, 0.66), 0.05, STEEL)
    box((-1.9, 0.5, 0.1), (0.7, 0.36, 0.9), "7a5f3c", 0.02)
    for i in range(5):
        rod((-2.1 + i * 0.1, 0.72, -0.2), (-1.9 + i * 0.05, 0.74, 0.4), 0.03, STEEL, 6)
    save(name)


tractor("tractor_red", "9a3f2e")
tractor("tractor_grey", "66787c")


def drum(name, c):
    lathe((0, 0, 0), [(0.4, 0), (0.42, 0.02), (0.42, 0.36), (0.44, 0.38), (0.44, 0.42), (0.42, 0.44), (0.42, 0.76), (0.44, 0.78), (0.44, 0.82), (0.42, 0.84),
                      (0.42, 1.16), (0.43, 1.2), (0.38, 1.2), (0.38, 1.16)], c, 18)
    lathe((0.2, 1.16, 0.08), [(0.05, 0), (0.05, 0.03)], IRON, 8)
    lathe((0, 0.5, 0), [(0.424, 0), (0.424, 0.2)], shade(c, 1.5), 18)
    save(name)


drum("drum_rust", "8a4a2a")
drum("drum_blue", "3f5a6a")

for k in range(3):
    for i in range(7):
        box((-1.02 + i * 0.34, 0.245 + k * 0.25, 0), (0.28, 0.035, 1.78), shade(PALE, 0.86 + 0.1 * ((i + k) % 3)), 0.008)
    for x in (-1.05, 0, 1.05):
        box((x, 0.17 + k * 0.25, 0), (0.12, 0.11, 1.74), shade(PALE, 0.72), 0.01)
    for z in (-0.8, 0, 0.8):
        box((0, 0.095 + k * 0.25, z), (2.36, 0.035, 0.14), shade(PALE, 0.8), 0.008)
save("pallets")

for name, c in (("cargo_wood", "8a6a42"), ("cargo_blue", "5a7486")):
    crate(0, 0, 0, 1.56, 1.26, 1.26, c)
    box((0.2, 0.7, 0.67), (0.5, 0.3, 0.02), CREAM, 0)
    save(name)
crate(-0.78, 0, 0, 1.42, 1.0, 2.2, "8a6a42")
crate(0.76, 0, 0.1, 1.42, 1.3, 1.9, "7a5a38")
crate(-0.75, 1.0, -0.1, 1.1, 0.6, 1.2, "94744c", 7)
save("cargo_big")

lathe((0, 0, 0), [(0.3, 0), (0.3, 0.06), (0.17, 0.12), (0.15, 0.46), (0.27, 0.56), (0.27, 0.66), (0.14, 0.72)], "b8942f", 16)
save("bollard")

# Cold Store: racks of white boxes and things in sacking.
for x in (-1.95, 0, 1.95):
    for z in (-0.92, 0.92):
        box((x, 0.8, z), (0.07, 1.6, 0.07), "5f7c8a", 0.01)
random.seed(12)
for y in (0.12, 0.86):
    box((0, y, 0), (4, 0.06, 1.9), "7f98a4", 0.012)
    for i in range(6):
        for k in range(2):
            if random.random() < 0.14:
                continue
            hh = random.uniform(0.32, 0.52)
            box((-1.65 + i * 0.66, y + 0.04 + hh / 2, -0.44 + k * 0.88), (0.58, hh, 0.76), random.choice(["d2dfe4", "b9ccd4", "c4d4da", "8a9a8a", "a8c0ca"]), 0.03, (0, random.uniform(-6, 6), 0))
box((0, 1.6, 0), (4, 0.05, 1.9), "7f98a4", 0.012)
for x in (-1.3, -0.4, 1.0):
    box((x, 1.76, random.uniform(-0.4, 0.4)), (0.6, 0.28, 0.7), "d2dfe4", 0.03, (0, x * 9, 0))
save("rack_cold")

# Vaccine fridge, glass front.
box((0, 1.0, -0.05), (2.6, 2.0, 1.28), "ccd5d7", 0.04)
box((0, 1.12, 0.6), (2.36, 1.5, 0.03), "*3f6f90", 0.01)
for k in range(4):
    box((0, 0.44 + k * 0.38, 0.62), (2.3, 0.02, 0.04), WHITE, 0.004)
    for i in range(16):
        if (i * 5 + k) % 7:
            lathe((-1.08 + i * 0.144, 0.45 + k * 0.38, 0.63), [(0.032, 0), (0.032, 0.13), (0.014, 0.16), (0.02, 0.2)], ["*a8dcff", "d8e8ee", "*8fd0ff"][(i + k) % 3], 6)
for x in (-1.2, 0, 1.2):
    box((x, 1.12, 0.66), (0.06, 1.56, 0.06), "9fabae", 0.012)
for x in (-0.12, 0.12):
    rod((x, 0.9, 0.72), (x, 1.4, 0.72), 0.018, IRON)
box((0, 0.2, 0.61), (2.3, 0.2, 0.03), IRON, 0.01)
save("fridge_vaccine")

# Lift doors.
def lift(name, w):
    box((0, 1.2, -0.1), (w, 2.4, 0.4), "4a5458", 0.03)
    box((0, 1.1, 0.12), (w * 0.62, 2.1, 0.06), "2c3336", 0.01)
    for s in (-1, 1):
        box((s * w * 0.147, 1.08, 0.16), (w * 0.285, 2.02, 0.05), "a3adb0", 0.012)
        box((s * w * 0.147, 1.08, 0.19), (w * 0.2, 1.8, 0.01), "b7c0c2", 0.008)
        box((s * w * 0.33, 1.1, 0.14), (0.1, 2.2, 0.12), BRASS, 0.02)
    box((0, 2.24, 0.14), (w * 0.72, 0.16, 0.12), BRASS, 0.02)
    box((0, 2.24, 0.21), (0.34, 0.09, 0.01), "*ffb84a", 0)
    box((w * 0.41, 1.15, 0.12), (0.16, 0.3, 0.04), BRASS, 0.01)
    lathe((w * 0.41, 1.16, 0.14), [(0.03, 0), (0.03, 0.03)], "*e85a3a", 8)
    save(name)


lift("lift_3", 3)
lift("lift_4", 4)


def bars(name, w, h, d):
    """A barred partition along X."""
    box((0, 0.09, 0), (w, 0.18, d), "566260", 0.02)
    for y in (h * 0.55, h - 0.04):
        box((0, y, 0), (w, 0.06, 0.07), "3b4648", 0.01)
    n = round(w / 0.2)
    for i in range(n + 1):
        rod((w * (i / n - 0.5) * 0.985, 0.16, 0), (w * (i / n - 0.5) * 0.985, h, 0), 0.02, "7c888a", 6)
    save(name)


bars("bars_cell", 4.6, 1.1, 0.5)
bars("bars_long", 6.6, 1.3, 0.16)

# Playground. The swing's frame feet are at x = -1.5 and 1.5.
for s in (-1, 1):
    for z in (-1.5, 1.5):
        rod((s * 1.5, 0, z), (s * 1.5, 2.6, 0), 0.055, "4f7fa8", 10)
        lathe((s * 1.5, 0, z), [(0.12, 0), (0.1, 0.05)], GREY, 10)
    rod((s * 1.5, 0.95, -0.95), (s * 1.5, 0.95, 0.95), 0.035, "4f7fa8")
rod((-1.62, 2.6, 0), (1.62, 2.6, 0), 0.06, "c8a040", 10)
for x, sw in ((-0.7, 0.0), (0.7, 0.5)):
    for q in (-0.24, 0.24):
        rod((x + q, 2.58, 0), (x + q, 0.62 + sw * 0.15, sw), 0.014, "a9b4b6", 5)
    box((x, 0.6 + sw * 0.15, sw), (0.6, 0.05, 0.26), RED, 0.02, (sw * -30, 0, 0))
save("swing")

box((0, 0.42, 0), (2.6, 0.07, 0.26), "c8603f", 0.02, (0, 0, 9))
box((0, 0.2, 0), (0.22, 0.4, 0.34), "4f7fa8", 0.04)
for s in (-1, 1):
    y = 0.42 + s * 0.16
    pad((s * 1.08, y + 0.07, 0), (0.34, 0.08, 0.3), "d8a040")
    path([(s * 0.8, y - 0.03, -0.14), (s * 0.8, y + 0.26, -0.14), (s * 0.8, y + 0.26, 0.14), (s * 0.8, y - 0.03, 0.14)], 0.02, "a9b4b6")
save("seesaw")

# Fountain, off since 1991.
bx, bz = 4.0, 2.0
for z in (-1, 1):
    box((0, 0.3, z * (bz - 0.17)), (bx * 2, 0.6, 0.34), "8a969c", 0.05)
    box((0, 0.62, z * (bz - 0.17)), (bx * 2 + 0.08, 0.09, 0.44), "a9b4b8", 0.03)
for x in (-1, 1):
    box((x * (bx - 0.17), 0.3, 0), (0.34, 0.6, bz * 2 - 0.5), "8a969c", 0.05)
    box((x * (bx - 0.17), 0.62, 0), (0.44, 0.09, bz * 2 - 0.4), "a9b4b8", 0.03)
box((0, 0.3, 0), (bx * 2 - 0.6, 0.08, bz * 2 - 0.6), "a8c4d0", 0)
lathe((0, 0.3, 0), [(0.6, 0), (0.4, 0.16), (0.22, 0.3), (0.2, 0.9), (0.34, 1.0), (1.05, 1.14), (1.1, 1.22), (0.98, 1.22), (0.3, 1.1), (0.14, 1.16), (0.1, 1.6), (0.24, 1.72), (0.02, 1.86)], "93a0a5", 20)
for i in range(9):
    a = math.tau * i / 9 + 0.2
    rod((1.04 * math.cos(a), 1.44, 1.04 * math.sin(a)), (1.04 * math.cos(a), 1.16 - 0.12 * (i % 3), 1.04 * math.sin(a)), 0.045, "c4dce6", 6, 0.005)
save("fountain")


def shed(name, w, h, d, c, roof, garage=False):
    """A lock-up or shack; door on the south."""
    box((0, h / 2, 0), (w - 0.1, h, d - 0.1), c, 0.03)
    n = round(w / 0.36)
    dw = w * 0.62 if garage else 1.1
    for i in range(n):
        x = w * ((i + 0.5) / n - 0.5) * 0.985
        if abs(x) > dw / 2:
            box((x, h / 2, d / 2 - 0.05), (w / n - 0.05, h - 0.06, 0.07), shade(c, 0.94 + 0.12 * (i % 3)), 0.012)
    m = round(d / 0.36)
    for i in range(m):
        box((w / 2 - 0.05, h / 2, d * ((i + 0.5) / m - 0.5) * 0.98), (0.07, h - 0.06, d / m - 0.05), shade(c, 0.94 + 0.12 * (i % 3)), 0.012)
    if garage:
        for k in range(6):
            box((0, 0.2 + k * 0.37, d / 2 - 0.02), (dw - 0.06, 0.34, 0.06), "8a8f86" if k % 2 else "7d827a", 0.014)
        box((0, 0.42, d / 2 + 0.03), (0.3, 0.05, 0.04), IRON, 0.01)
    else:
        for i in range(4):
            box((-0.4 + i * 0.265, 0.96, d / 2 - 0.01), (0.25, 1.86, 0.06), shade(c, 0.6 + 0.08 * (i % 2)), 0.01)
        box((0.32, 0.95, d / 2 + 0.04), (0.05, 0.14, 0.05), BRASS, 0.01)
        if w > 3:
            box((-w * 0.32, 1.3, d / 2 + 0.0), (0.7, 0.6, 0.06), "*c88a48", 0.01)
            box((-w * 0.32, 1.3, d / 2 + 0.03), (0.06, 0.66, 0.05), shade(c, 0.7), 0.006)
    k = round(w / 0.3)
    for i in range(k):
        box((w * ((i + 0.5) / k - 0.5) * 1.05, h + 0.06 + 0.02 * (i % 2), 0.05), (w / k * 1.02, 0.07, d + 0.35), shade(roof, 0.92 + 0.14 * (i % 2)), 0.02, (3, 0, 0))
    if not garage:
        rod((w * 0.3, h, -d * 0.2), (w * 0.3, h + 0.7, -d * 0.2), 0.09, IRON, 10)
        lathe((w * 0.3, h + 0.72, -d * 0.2), [(0.16, 0), (0.02, 0.12)], IRON, 10)
        lathe((-w * 0.2, h + 0.06, d * 0.1), [(0.26, 0), (0.34, 0.1), (0.3, 0.2), (0.16, 0.2)], "1c1e20", 14)   # a tyre holds the roof down
    save(name)


shed("garage_brown", 6.6, 2.7, 5, "7a6250", "8a8f86", True)
shed("garage_grey", 6.6, 2.7, 5, "647078", "7f7a70", True)
shed("shack", 4, 2.05, 3.4, "6b563f", "5a7a8a")
shed("shed_nest", 7, 2.5, 5, "625048", "6a4a3c")
print("pieces", len(done))
