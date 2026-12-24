# Blender 5.3: decoration meshes for TimerCapsule and LastChanceCapsule (batch 2; batch 1 = make_capsule_parts.py).
# Same conventions: 1 BU = 1 stud of BattleCapsule, emblems in the XZ plane facing -Y, origin = bbox centre.
# Run: blender -b -P make_capsule_parts2.py  -> capsule_parts2.blend / .fbx / _dims.json
import bpy, bmesh, math, os, json
from mathutils import Vector, Matrix

OUT = os.path.dirname(os.path.abspath(__file__))
bpy.ops.wm.read_factory_settings(use_empty=True)
TAU = math.tau

def new_obj(name, bm):
    me = bpy.data.meshes.new(name)
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    bmesh.ops.triangulate(bm, faces=bm.faces, quad_method='BEAUTY', ngon_method='BEAUTY')
    bm.normal_update(); bm.to_mesh(me); bm.free()
    ob = bpy.data.objects.new(name, me)
    bpy.context.collection.objects.link(ob)
    return ob

def prism(bm, pts2d, y0, y1, M=Matrix.Identity(4)):
    a = [bm.verts.new(M @ Vector((x, y0, z))) for x, z in pts2d]
    b = [bm.verts.new(M @ Vector((x, y1, z))) for x, z in pts2d]
    bm.faces.new(a[::-1]); bm.faces.new(b)
    for i in range(len(pts2d)):
        j = (i + 1) % len(pts2d)
        bm.faces.new((a[i], a[j], b[j], b[i]))

def box(bm, c, s, M=Matrix.Identity(4)):
    hx, hy, hz = s[0]/2, s[1]/2, s[2]/2
    prism(bm, [(-hx, -hz), (hx, -hz), (hx, hz), (-hx, hz)], -hy, hy, M @ Matrix.Translation(c))

def cyl(bm, z0, z1, r0, r1, n=12, c=(0, 0)):
    lo = [bm.verts.new((c[0] + r0*math.cos(i*TAU/n), c[1] + r0*math.sin(i*TAU/n), z0)) for i in range(n)]
    if r1 <= 0:
        t = bm.verts.new((c[0], c[1], z1)); bm.faces.new(lo[::-1])
        for i in range(n): bm.faces.new((lo[i], lo[(i+1) % n], t))
        return
    hi = [bm.verts.new((c[0] + r1*math.cos(i*TAU/n), c[1] + r1*math.sin(i*TAU/n), z1)) for i in range(n)]
    bm.faces.new(lo[::-1]); bm.faces.new(hi)
    for i in range(n): bm.faces.new((lo[i], lo[(i+1) % n], hi[(i+1) % n], hi[i]))

T = 0.05

# ---------------- TIMER ----------------
bm = bmesh.new()  # clock bezel + hour ticks (the white face is the shared Badge_Disc)
for i in range(32):
    a = i*TAU/32
    box(bm, (0, 0, 0.175), (0.036, T, 0.03), Matrix.Rotation(a, 4, 'Y'))
for i in range(12):
    big = i % 3 == 0
    box(bm, (0, -0.01, 0.13 if big else 0.138), (0.03 if big else 0.016, T, 0.05 if big else 0.03), Matrix.Rotation(i*TAU/12, 4, 'Y'))
new_obj("Timer_Emblem", bm)
bm = bmesh.new()  # hands at ~10:10 + hub, in front of the ticks
box(bm, (0, -0.035, 0.05), (0.03, 0.02, 0.1), Matrix.Rotation(math.radians(-60), 4, 'Y'))   # hour
box(bm, (0, -0.045, 0.07), (0.02, 0.02, 0.14), Matrix.Rotation(math.radians(60), 4, 'Y'))   # minute
prism(bm, [(0.025*math.cos(i*TAU/10), 0.025*math.sin(i*TAU/10)) for i in range(10)], -0.06, -0.02)
new_obj("Timer_Hands", bm)
bm = bmesh.new()  # hourglass frame: base, cap, 3 posts
cyl(bm, 0.0, 0.03, 0.11, 0.11, 12); cyl(bm, 0.30, 0.33, 0.11, 0.11, 12)
for k in range(3):
    a = k*TAU/3 + 0.5
    cyl(bm, 0.03, 0.30, 0.014, 0.014, 6, (0.09*math.cos(a), 0.09*math.sin(a)))
cyl(bm, 0.33, 0.37, 0.035, 0.0, 8)  # little finial
new_obj("Timer_HourglassFrame", bm)
bm = bmesh.new()  # two glass bulbs
cyl(bm, 0.03, 0.165, 0.075, 0.012, 12); cyl(bm, 0.165, 0.30, 0.012, 0.075, 12)
new_obj("Timer_HourglassGlass", bm)
bm = bmesh.new()  # sand: pile at the bottom, a stream, the rest at the top
cyl(bm, 0.035, 0.09, 0.062, 0.0, 12)
cyl(bm, 0.09, 0.17, 0.005, 0.005, 4)
cyl(bm, 0.21, 0.255, 0.03, 0.058, 12)
new_obj("Timer_HourglassSand", bm)

# ---------------- LAST CHANCE ----------------
def heart(t):
    return (16*math.sin(t)**3, 13*math.cos(t) - 5*math.cos(2*t) - 2*math.cos(3*t) - math.cos(4*t))
K = 0.0145
crack = [(0, -17), (1.6, -12), (-1.4, -7), (1.8, -2), (-0.6, 2), (0, 5)]  # bottom tip -> top notch
GAP = 0.9
bm = bmesh.new()
for side in (1, -1):
    curve = [heart(t) for t in [i*math.pi/18 for i in range(1, 18)]]   # top notch -> bottom tip, x>0
    pts = [(side*x, y) for x, y in curve] + [(cx + side*GAP, cy) for cx, cy in crack]
    if side < 0: pts = pts[::-1]
    prism(bm, [(x*K, y*K) for x, y in pts], -T, T, Matrix.Translation((side*0.012, 0, 0)))
new_obj("Last_Emblem", bm)
bm = bmesh.new()  # low-HP bar standing on the dial: frame + post
W, H, t = 0.36, 0.11, 0.024
box(bm, (0, 0, H/2 - t/2 + 0.12), (W, 0.04, t)); box(bm, (0, 0, -H/2 + t/2 + 0.12), (W, 0.04, t))
box(bm, (W/2 - t/2, 0, 0.12), (t, 0.04, H)); box(bm, (-W/2 + t/2, 0, 0.12), (t, 0.04, H))
box(bm, (0, 0, 0.12), (W - t, 0.02, H - t))           # dark back panel
cyl(bm, 0.0, 0.065, 0.025, 0.025, 8)                   # post (vertical, along Z)
new_obj("Last_HPFrame", bm)
bm = bmesh.new()  # the last sliver of HP (Neon red)
box(bm, (-W/2 + t + 0.03, -0.015, 0.12), (0.06, 0.02, H - 2*t - 0.012))
new_obj("Last_HPFill", bm)

# ---------------- origins, export ----------------
info, CENTERS = {}, {}
for ob in bpy.data.objects:
    cs = [v.co for v in ob.data.vertices]
    CENTERS[ob.name] = [round((min(c[i] for c in cs) + max(c[i] for c in cs)) / 2, 4) for i in range(3)]
for ob in bpy.data.objects:
    bpy.context.view_layer.objects.active = ob
    ob.select_set(True)
    bpy.ops.object.origin_set(type='ORIGIN_GEOMETRY', center='BOUNDS')
    ob.location = (0, 0, 0)
    d = ob.dimensions
    info[ob.name] = {"size": [round(d.x, 4), round(d.y, 4), round(d.z, 4)], "center": CENTERS[ob.name]}
    ob.select_set(False)
for i, ob in enumerate(sorted(bpy.data.objects, key=lambda o: o.name)):
    ob.location = ((i % 6) * 1.2, 0, (i // 6) * 1.2)
for ob in bpy.data.objects: ob.select_set(True)
bpy.ops.wm.save_as_mainfile(filepath=os.path.join(OUT, "capsule_parts2.blend"))
bpy.ops.export_scene.fbx(filepath=os.path.join(OUT, "capsule_parts2.fbx"), use_selection=True,
                         apply_unit_scale=True, apply_scale_options='FBX_SCALE_NONE',
                         axis_forward='-Z', axis_up='Y', mesh_smooth_type='FACE', object_types={'MESH'})
with open(os.path.join(OUT, "capsule_parts2_dims.json"), "w") as f:
    json.dump(info, f, indent=1)
print("OK", len(info))
for k, v in sorted(info.items()): print(k, v)
