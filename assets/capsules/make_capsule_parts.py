# Blender 5.3: themed decoration meshes for the 6 new capsules (FreeAPet).
# Units: 1 BU = 1 stud of the in-game BattleCapsule (~1.73 x 2.0 x 1.55 studs).
# Emblems lie in the XZ plane facing -Y. Each object has its origin at its own bbox centre.
# Run: blender -b -P make_capsule_parts.py
import bpy, bmesh, math, os, json
from mathutils import Vector, Matrix

OUT = os.path.dirname(os.path.abspath(__file__))
bpy.ops.wm.read_factory_settings(use_empty=True)
TAU = math.tau

def new_obj(name, bm):
    me = bpy.data.meshes.new(name)
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    bm.normal_update(); bm.to_mesh(me); bm.free()
    ob = bpy.data.objects.new(name, me)
    bpy.context.collection.objects.link(ob)
    return ob

def prism(bm, pts2d, y0, y1, M=Matrix.Identity(4)):
    """Extrude a 2D outline (x,z) along Y from y0 to y1."""
    a = [bm.verts.new(M @ Vector((x, y0, z))) for x, z in pts2d]
    b = [bm.verts.new(M @ Vector((x, y1, z))) for x, z in pts2d]
    n = len(pts2d)
    bm.faces.new(a[::-1]); bm.faces.new(b)
    for i in range(n):
        j = (i + 1) % n
        bm.faces.new((a[i], a[j], b[j], b[i]))

def box(bm, c, s, M=Matrix.Identity(4)):
    hx, hy, hz = s[0]/2, s[1]/2, s[2]/2
    pts = [(-hx, -hz), (hx, -hz), (hx, hz), (-hx, hz)]
    prism(bm, pts, -hy, hy, M @ Matrix.Translation(c))

def cone(bm, base, tip, r, n=6, r2=0.0):
    d = (Vector(tip) - Vector(base)); h = d.length
    q = d.normalized().to_track_quat('Z', 'Y').to_matrix().to_4x4()
    M = Matrix.Translation(base) @ q
    ring = [bm.verts.new(M @ Vector((r*math.cos(i*TAU/n), r*math.sin(i*TAU/n), 0))) for i in range(n)]
    bm.faces.new(ring[::-1])
    if r2 <= 0:
        t = bm.verts.new(M @ Vector((0, 0, h)))
        for i in range(n): bm.faces.new((ring[i], ring[(i+1) % n], t))
    else:
        top = [bm.verts.new(M @ Vector((r2*math.cos(i*TAU/n), r2*math.sin(i*TAU/n), h))) for i in range(n)]
        bm.faces.new(top)
        for i in range(n): bm.faces.new((ring[i], ring[(i+1) % n], top[(i+1) % n], top[i]))

def crystal(bm, base, tip, r, n=6):
    """Hexagonal prism with a pointed tip."""
    b, t = Vector(base), Vector(tip)
    mid = b.lerp(t, 0.72)
    cone(bm, b, mid, r, n, r2=r)
    cone(bm, mid, t, r, n)

def sphere(bm, c, r, seg=8, rings=5):
    res = bmesh.ops.create_uvsphere(bm, u_segments=seg, v_segments=rings, radius=r)
    bmesh.ops.translate(bm, verts=res['verts'], vec=Vector(c))

def ring(bm, r_in, r_out, h, n=24, y0=0.0, a0=0.0, a1=TAU, twist=0.0, sel=None):
    """Annulus around Z (height h). Optional arc [a0,a1], twist offsets the top edge angle."""
    full = abs(a1 - a0 - TAU) < 1e-6
    cnt = n if full else n + 1
    rows = []
    for i in range(cnt):
        a = a0 + (a1 - a0) * i / n
        rows.append(a)
    for i in range(n if full else n):
        if sel and not sel(i): continue
        A, B = rows[i], rows[(i + 1) % cnt] if full else rows[i + 1]
        if full and i == n - 1: B = a0 + TAU
        def v(a, r, z): return bm.verts.new((r*math.cos(a), r*math.sin(a), z))
        q = [v(A, r_in, y0), v(B, r_in, y0), v(B, r_out, y0), v(A, r_out, y0),
             v(A+twist, r_in, y0+h), v(B+twist, r_in, y0+h), v(B+twist, r_out, y0+h), v(A+twist, r_out, y0+h)]
        for f in [(0,1,2,3)[::-1], (4,5,6,7), (0,1,5,4), (1,2,6,5), (2,3,7,6), (3,0,4,7)]:
            bm.faces.new([q[k] for k in f])

def star_pts(n, ro, ri, rot=math.pi/2):
    return [((ro if i % 2 == 0 else ri) * math.cos(rot + i*math.pi/n),
             (ro if i % 2 == 0 else ri) * math.sin(rot + i*math.pi/n)) for i in range(2*n)]

def ellipse_pts(rx, rz, n=12, cz=0.0, cx=0.0):
    return [(cx + rx*math.cos(i*TAU/n), cz + rz*math.sin(i*TAU/n)) for i in range(n)]

T = 0.05  # emblem thickness

# ---------------- FROST ----------------
bm = bmesh.new()
for k in range(6):
    R = Matrix.Rotation(k*TAU/6, 4, 'Y')
    box(bm, (0, 0, 0.11), (0.05, T, 0.22), R)
    for s in (-1, 1):
        Rb = R @ Matrix.Translation((0, 0, 0.13)) @ Matrix.Rotation(s*math.radians(45), 4, 'Y')
        box(bm, (0, 0, 0.04), (0.035, T*0.9, 0.08), Rb)
prism(bm, [(0.07*math.cos(i*TAU/6), 0.07*math.sin(i*TAU/6)) for i in range(6)], -T*0.7, T*0.7)
new_obj("Frost_Emblem", bm)

bm = bmesh.new()
crystal(bm, (0, 0, 0), (0, 0, 0.42), 0.075)
for a, l, tilt in [(0, 0.28, 28), (1.3, 0.22, 32), (2.5, 0.3, 25), (3.9, 0.2, 35), (5.1, 0.25, 30)]:
    d = Vector((math.cos(a)*math.sin(math.radians(tilt)), math.sin(a)*math.sin(math.radians(tilt)), math.cos(math.radians(tilt))))
    b = Vector((math.cos(a)*0.05, math.sin(a)*0.05, 0))
    crystal(bm, b, b + d*l, 0.05)
new_obj("Frost_Crystals", bm)

bm = bmesh.new()
for i in range(14):
    a = i*TAU/14 + 0.1
    L = [0.16, 0.24, 0.12, 0.2, 0.28, 0.14, 0.22][i % 7]
    r = 0.69
    cone(bm, (r*math.cos(a), r*math.sin(a), 0), (r*math.cos(a)*0.97, r*math.sin(a)*0.97, -L), 0.035, 5)
ring(bm, 0.66, 0.72, 0.03, n=28, y0=-0.015)
new_obj("Frost_Icicles", bm)

# ---------------- SAND ----------------
bm = bmesh.new()
prism(bm, ellipse_pts(0.09, 0.115, 12, cz=-0.03), -T, T)                    # body
prism(bm, ellipse_pts(0.055, 0.04, 10, cz=0.11), -T*0.8, T*0.8)             # head
prism(bm, ellipse_pts(0.075, 0.075, 14, cz=0.2), -T*0.4, T*0.4)             # sun disk
for s in (-1, 1):
    for zz, ang in [(0.03, 30), (-0.04, 0), (-0.11, -30)]:
        R = Matrix.Translation((s*0.09, 0, zz)) @ Matrix.Rotation(s*math.radians(ang), 4, 'Y')
        box(bm, (s*0.05, 0, 0), (0.1, T*0.8, 0.025), R)
    # outstretched wings (classic winged scarab)
    prism(bm, [(s*0.08, 0.02), (s*0.21, 0.07), (s*0.2, 0.01), (s*0.16, -0.05), (s*0.08, -0.04)][::s], -T*0.5, T*0.5)
new_obj("Sand_Emblem", bm)

bm = bmesh.new()
for k, (w, h) in enumerate([(0.34, 0.07), (0.26, 0.07), (0.18, 0.07), (0.1, 0.07)]):
    z = k*0.07
    pts = [(-w/2, -w/2), (w/2, -w/2), (w/2, w/2), (-w/2, w/2)]
    a = [bm.verts.new((x, y, z)) for x, y in pts]; b = [bm.verts.new((x, y, z+h)) for x, y in pts]
    bm.faces.new(a[::-1]); bm.faces.new(b)
    for i in range(4): bm.faces.new((a[i], a[(i+1) % 4], b[(i+1) % 4], b[i]))
new_obj("Sand_Pyramid", bm)
bm = bmesh.new()
cone(bm, (0, 0, 0), (0, 0, 0.09), 0.07, 4)
new_obj("Sand_PyramidCap", bm)

bm = bmesh.new()
ring(bm, 0.70, 0.745, 0.12, n=32)
new_obj("Sand_Band", bm)
bm = bmesh.new()
for i in range(16):
    a = i*TAU/16
    M = Matrix.Rotation(a + math.pi/2, 4, 'Z') @ Matrix.Translation((0, -0.755, 0.06))
    if i % 3 == 0:   prism(bm, ellipse_pts(0.03, 0.018, 8), -0.015, 0.015, M)        # eye
    elif i % 3 == 1: box(bm, (0, 0, 0), (0.02, 0.03, 0.07), M)                      # staff
    else:            prism(bm, [(-0.025, -0.03), (0.025, -0.03), (0, 0.03)], -0.015, 0.015, M)  # triangle
new_obj("Sand_Glyphs", bm)

# ---------------- LEAF ----------------
def leaf_pts(L, W, n=8):
    pts = []
    for i in range(n + 1):
        t = i / n; pts.append((W*math.sin(math.pi*t)*(1 - 0.35*t), -L/2 + L*t))
    for i in range(n - 1, 0, -1):
        t = i / n; pts.append((-W*math.sin(math.pi*t)*(1 - 0.35*t), -L/2 + L*t))
    return pts

bm = bmesh.new()
prism(bm, leaf_pts(0.36, 0.13, 10), -T*0.8, T*0.8, Matrix.Rotation(math.radians(-20), 4, 'Y'))
box(bm, (0, 0, -0.22), (0.025, T*0.8, 0.08), Matrix.Rotation(math.radians(-20), 4, 'Y'))
new_obj("Leaf_Emblem", bm)
bm = bmesh.new()
Rv = Matrix.Rotation(math.radians(-20), 4, 'Y')
box(bm, (0, 0, 0.0), (0.018, 0.02, 0.3), Rv @ Matrix.Translation((0, -T*0.8, 0)))
for z in (-0.07, 0.0, 0.07):
    for s in (-1, 1):
        box(bm, (s*0.035, -T*0.8, z + 0.02), (0.07, 0.02, 0.012), Rv @ Matrix.Translation((0, 0, 0)) @ Matrix.Translation((0, 0, z+0.02)) @ Matrix.Rotation(s*math.radians(35), 4, 'Y') @ Matrix.Translation((0, 0, -(z+0.02))))
new_obj("Leaf_EmblemVein", bm)

bm = bmesh.new()
cone(bm, (0, 0, 0), (0.02, 0, 0.18), 0.025, 6, r2=0.018)
for s, tilt in [(-1, 50), (1, 40)]:
    M = Matrix.Translation((0.02, 0, 0.17)) @ Matrix.Rotation(math.radians(90), 4, 'X') @ Matrix.Rotation(s*math.radians(tilt), 4, 'Z')
    prism(bm, [(x, z + 0.12) for x, z in leaf_pts(0.24, 0.08, 8)], -0.015, 0.015, Matrix.Rotation(s*math.radians(tilt), 4, 'Y') @ Matrix.Translation((0, 0, 0.17)) @ Matrix.Translation((0, 0, 0)))
new_obj("Leaf_Sprout", bm)

bm = bmesh.new()
pts = []
N = 40
for i in range(N + 1):
    t = i / N; a = t * TAU * 1.25; r = 0.615 + 0.012*math.sin(t*20)
    pts.append(Vector((r*math.cos(a), r*math.sin(a), 0.02 + t*0.66)))
for i in range(N):
    cone(bm, pts[i], pts[i+1], 0.025, 5, r2=0.025)
new_obj("Leaf_Vine", bm)
bm = bmesh.new()
for i in range(3, N, 5):
    p = pts[i]; out = Vector((p.x, p.y, 0)).normalized()
    side = out.cross(Vector((0, 0, 1)))
    M = Matrix.Translation(p + out*0.03) @ Matrix((side.to_4d(), out.to_4d(), Vector((0, 0, 1, 0)), Vector((0, 0, 0, 1)))).transposed()
    M = M @ Matrix.Rotation(math.radians(55 if i % 2 else -55), 4, 'Y') @ Matrix.Translation((0, 0, 0.06))
    prism(bm, leaf_pts(0.12, 0.05, 6), -0.01, 0.01, M)
new_obj("Leaf_VineLeaves", bm)

# ---------------- ROYAL ----------------
bm = bmesh.new()
crown = [(-0.17, -0.1), (0.17, -0.1), (0.19, 0.1), (0.1, 0.02), (0.05, 0.13), (0.0, 0.03),
         (-0.05, 0.13), (-0.1, 0.02), (-0.19, 0.1)]
prism(bm, [(-0.17, -0.1), (0.17, -0.1), (0.19, 0.1), (0.1, 0.0), (0.0, 0.14), (-0.1, 0.0), (-0.19, 0.1)], -T, T)
box(bm, (0, 0, -0.085), (0.38, T*2.4, 0.05))
for x, z in [(-0.19, 0.12), (0.0, 0.16), (0.19, 0.12)]:
    sphere(bm, (x, 0, z), 0.032, 8, 5)
new_obj("Royal_Emblem", bm)

def gem(bm, r, h_top, h_bot, n=8, table=0.55):
    top = [bm.verts.new((r*table*math.cos(i*TAU/n + math.pi/n), r*table*math.sin(i*TAU/n + math.pi/n), h_top)) for i in range(n)]
    gir = [bm.verts.new((r*math.cos(i*TAU/n), r*math.sin(i*TAU/n), 0)) for i in range(n)]
    tip = bm.verts.new((0, 0, -h_bot))
    bm.faces.new(top)
    for i in range(n):
        j = (i + 1) % n
        bm.faces.new((gir[i], gir[j], top[i])); bm.faces.new((top[i], gir[j], top[j]) if False else (gir[j], top[j], top[i]))
        bm.faces.new((gir[j], gir[i], tip))
bm = bmesh.new(); gem(bm, 0.13, 0.07, 0.14); new_obj("Royal_Gem", bm)
bm = bmesh.new(); gem(bm, 0.045, 0.025, 0.04); bmesh.ops.rotate(bm, verts=bm.verts, matrix=Matrix.Rotation(math.radians(-90), 3, 'X')); new_obj("Royal_EmblemGem", bm)

bm = bmesh.new()
ring(bm, 0.31, 0.37, 0.07, n=32)
for i in range(8):
    a = i*TAU/8
    c = Vector((0.34*math.cos(a), 0.34*math.sin(a), 0.07))
    cone(bm, c, c + Vector((0, 0, 0.13)), 0.05, 4)
    sphere(bm, c + Vector((0, 0, 0.145)), 0.022, 6, 4)
new_obj("Royal_Coronet", bm)

# ---------------- QUICK ----------------
bm = bmesh.new()
prism(bm, [(0.05, 0.19), (-0.1, -0.01), (-0.01, -0.01), (-0.06, -0.19), (0.11, 0.04), (0.02, 0.04), (0.08, 0.19)], -T, T)
new_obj("Quick_Emblem", bm)
bm = bmesh.new()
for s in (-1, 1):
    wing = [(0, -0.02), (0.0, 0.14), (0.1, 0.1), (0.34, 0.2), (0.22, 0.05), (0.36, 0.06), (0.2, -0.04), (0.3, -0.1), (0.1, -0.08)]
    wing = [(y*1.7, z*1.7) for y, z in wing]
    # wing lies in the YZ plane (sweeps backwards along +Y), thickness along X
    a = [bm.verts.new((0.0, y, z)) for y, z in wing]; b = [bm.verts.new((s*0.045, y, z)) for y, z in wing]
    bm.faces.new(a[::-1] if s > 0 else a); bm.faces.new(b if s > 0 else b[::-1])
    n = len(wing)
    for i in range(n):
        j = (i + 1) % n
        f = (a[i], a[j], b[j], b[i])
        bm.faces.new(f if s > 0 else f[::-1])
    bmesh.ops.translate(bm, verts=a + b, vec=Vector((s*0.8, -0.05, 0)))
new_obj("Quick_Wings", bm)
bm = bmesh.new()
for s in (-1, 1):
    for k, (z, span) in enumerate([(0.0, 0.9), (0.09, 0.65), (0.18, 0.42)]):
        a0 = -math.pi/2 + 0.35; a1 = a0 + span          # front -> right side
        if s < 0: a0, a1 = math.pi - a1, math.pi - a0   # mirrored: front -> left side
        ring(bm, 0.715, 0.75, 0.045, n=10, y0=z, a0=a0, a1=a1)
new_obj("Quick_Stripes", bm)

# ---------------- shared emblem badge (round plate behind every emblem) ----------------
bm = bmesh.new()
n = 20
cone(bm, (0, 0.03, 0), (0, -0.01, 0), 0.215, n, r2=0.215)
cone(bm, (0, -0.01, 0), (0, -0.03, 0), 0.215, n, r2=0.19)   # bevelled front
new_obj("Badge_Disc", bm)
bm = bmesh.new()
for i in range(n):
    a0, a1 = i*TAU/n, (i+1)*TAU/n
    def v(a, r, y): return bm.verts.new((r*math.cos(a), y, r*math.sin(a)))
    q = [v(a0, 0.2, -0.02), v(a1, 0.2, -0.02), v(a1, 0.235, -0.02), v(a0, 0.235, -0.02),
         v(a0, 0.2, -0.05), v(a1, 0.2, -0.05), v(a1, 0.235, -0.05), v(a0, 0.235, -0.05)]
    for f in [(3, 2, 1, 0), (4, 5, 6, 7), (0, 1, 5, 4), (1, 2, 6, 5), (2, 3, 7, 6), (3, 0, 4, 7)]:
        bm.faces.new([q[k] for k in f])
new_obj("Badge_Rim", bm)

# ---------------- CHRISTMAS ----------------
bm = bmesh.new()
prism(bm, star_pts(5, 0.15, 0.065), -0.04, 0.04)
# star stands upright in XZ plane facing -Y
new_obj("Xmas_Star", bm)

def holly_pts(L=0.26, W=0.09, spikes=4):
    pts = []
    for i in range(spikes*2 + 1):
        t = i / (spikes*2); w = W*math.sin(math.pi*t)*(1.25 if i % 2 else 0.8)
        pts.append((w, -L/2 + L*t))
    for i in range(spikes*2 - 1, 0, -1):
        t = i / (spikes*2); w = W*math.sin(math.pi*t)*(1.25 if i % 2 else 0.8)
        pts.append((-w, -L/2 + L*t))
    return pts
bm = bmesh.new()
for s in (-1, 1):
    M = Matrix.Translation((s*0.1, 0, -0.01)) @ Matrix.Rotation(s*math.radians(65), 4, 'Y')
    prism(bm, holly_pts(), -T*0.7, T*0.7, M)
new_obj("Xmas_Holly", bm)
bm = bmesh.new()
for x, z in [(-0.04, 0.03), (0.04, 0.03), (0.0, -0.035)]:
    sphere(bm, (x, -0.04, z), 0.045, 8, 6)
new_obj("Xmas_Berries", bm)

bm = bmesh.new(); ring(bm, 0.70, 0.745, 0.13, n=20, twist=0.25, sel=lambda i: i % 2 == 0); new_obj("Xmas_BandRed", bm)
bm = bmesh.new(); ring(bm, 0.70, 0.745, 0.13, n=20, twist=0.25, sel=lambda i: i % 2 == 1); new_obj("Xmas_BandWhite", bm)

# ---------------- origins, export ----------------
info = {}
CENTERS = {}
for ob in bpy.data.objects:
    cs = [v.co for v in ob.data.vertices]
    CENTERS[ob.name] = [round((min(c[i] for c in cs) + max(c[i] for c in cs)) / 2, 4) for i in range(3)]
for ob in bpy.data.objects:
    bpy.context.view_layer.objects.active = ob
    ob.select_set(True)
    bpy.ops.object.origin_set(type='ORIGIN_GEOMETRY', center='BOUNDS')
    ob.location = (0, 0, 0)
    d = ob.dimensions
    # bbox centre in Blender space before centring (Roblox = (x, z, -y)); lets Studio keep sub-part offsets
    info[ob.name] = {"size": [round(d.x, 4), round(d.y, 4), round(d.z, 4)], "center": CENTERS[ob.name]}
    ob.select_set(False)
# space them out so the uploaded Model is readable (Studio re-places each part anyway)
for i, ob in enumerate(sorted(bpy.data.objects, key=lambda o: o.name)):
    ob.location = ((i % 6) * 1.2, 0, (i // 6) * 1.2)
for ob in bpy.data.objects: ob.select_set(True)
bpy.ops.wm.save_as_mainfile(filepath=os.path.join(OUT, "capsule_parts.blend"))
bpy.ops.export_scene.fbx(filepath=os.path.join(OUT, "capsule_parts.fbx"), use_selection=True,
                         apply_unit_scale=True, apply_scale_options='FBX_SCALE_NONE',
                         axis_forward='-Z', axis_up='Y', mesh_smooth_type='FACE', object_types={'MESH'})
with open(os.path.join(OUT, "capsule_parts_dims.json"), "w") as f:
    json.dump(info, f, indent=1)
print("OK", len(info), "objects")
for k, v in sorted(info.items()):
    print(k, v, sum(len(p.vertices) for p in [bpy.data.objects[k].data]))
