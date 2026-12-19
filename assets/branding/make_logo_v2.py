# Blender 5.3: "PET BATTLES" logo v2 - display font (OFL/Apache, see fonts/), per-letter staggered arc,
# overlapping letters, 3D side, navy + white + navy outlines, gloss band, soft shadow, capsule + clash spark,
# two creatures facing off at the sides.
# Run: blender -b -P make_logo_v2.py -- --font LuckiestGuy --layout 1 --out logo_varA [--fast] [--blend]
import bpy, bmesh, math, os, sys
from mathutils import Vector

OUT = os.path.dirname(os.path.abspath(__file__))
argv = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
def arg(k, d):
    return argv[argv.index(k) + 1] if k in argv else d
FONT = arg("--font", "LuckiestGuy"); LAYOUT = int(arg("--layout", "1")); NAME = arg("--out", "logo")
FAST = "--fast" in argv
bpy.ops.wm.read_factory_settings(use_empty=True)
sc = bpy.context.scene
font = bpy.data.fonts.load(os.path.join(OUT, "fonts", FONT + "-Regular.ttf"))

def hexc(h):
    h = h.lstrip('#'); c = [int(h[i:i+2], 16) / 255 for i in (0, 2, 4)]
    return tuple(((x / 12.92) if x <= 0.04045 else ((x + 0.055) / 1.055) ** 2.4) for x in c) + (1.0,)

# ---------------- materials ----------------
def m_basic(name, col, rough=0.45, emit=None, strength=0.0, trans=0.0):
    m = bpy.data.materials.new(name); m.use_nodes = True
    b = m.node_tree.nodes["Principled BSDF"]
    b.inputs["Base Color"].default_value = hexc(col); b.inputs["Roughness"].default_value = rough
    if emit: b.inputs["Emission Color"].default_value = hexc(emit); b.inputs["Emission Strength"].default_value = strength
    if trans: b.inputs["Transmission Weight"].default_value = trans; b.inputs["IOR"].default_value = 1.25
    return m

def m_face(name, stops, gloss=0.22):
    """Vertical gradient (Generated Y) + crisp cartoon gloss band on the upper part + clear coat."""
    m = bpy.data.materials.new(name); m.use_nodes = True
    nt = m.node_tree; N = nt.nodes; L = nt.links
    b = N["Principled BSDF"]; b.inputs["Roughness"].default_value = 0.3
    b.inputs["Coat Weight"].default_value = 0.8; b.inputs["Coat Roughness"].default_value = 0.05
    tc = N.new("ShaderNodeTexCoord"); sp = N.new("ShaderNodeSeparateXYZ"); L.new(tc.outputs["Generated"], sp.inputs[0])
    ramp = N.new("ShaderNodeValToRGB"); cr = ramp.color_ramp
    cr.elements[0].position, cr.elements[0].color = stops[0][0], hexc(stops[0][1])
    cr.elements[1].position, cr.elements[1].color = stops[-1][0], hexc(stops[-1][1])
    for p, c in stops[1:-1]:
        e = cr.elements.new(p); e.color = hexc(c)
    L.new(sp.outputs["Y"], ramp.inputs[0])
    band = N.new("ShaderNodeMapRange"); band.interpolation_type = 'SMOOTHSTEP'
    band.inputs["From Min"].default_value = 0.6; band.inputs["From Max"].default_value = 0.64
    L.new(sp.outputs["Y"], band.inputs["Value"])
    fade = N.new("ShaderNodeMapRange"); fade.inputs["From Min"].default_value = 0.98; fade.inputs["From Max"].default_value = 0.7
    L.new(sp.outputs["Y"], fade.inputs["Value"])
    k = N.new("ShaderNodeMath"); k.operation = 'MULTIPLY'; L.new(band.outputs["Result"], k.inputs[0]); L.new(fade.outputs["Result"], k.inputs[1])
    k2 = N.new("ShaderNodeMath"); k2.operation = 'MULTIPLY'; k2.inputs[1].default_value = gloss; L.new(k.outputs[0], k2.inputs[0])
    mix = N.new("ShaderNodeMix"); mix.data_type = 'RGBA'; mix.inputs["B"].default_value = (1, 1, 1, 1)
    L.new(k2.outputs[0], mix.inputs["Factor"]); L.new(ramp.outputs["Color"], mix.inputs["A"])
    L.new(mix.outputs["Result"], b.inputs["Base Color"])
    return m

def m_hull(name, col):
    """Inverted-hull outline for 3D props: only the far shell shows (Cycles)."""
    m = bpy.data.materials.new(name); m.use_nodes = True
    nt = m.node_tree; N = nt.nodes; L = nt.links
    for n in list(N):
        if n.type != 'OUTPUT_MATERIAL': N.remove(n)
    em = N.new("ShaderNodeEmission"); em.inputs[0].default_value = hexc(col); em.inputs[1].default_value = 1.0
    tr = N.new("ShaderNodeBsdfTransparent"); geo = N.new("ShaderNodeNewGeometry")
    mx = N.new("ShaderNodeMixShader")
    L.new(geo.outputs["Backfacing"], mx.inputs[0]); L.new(tr.outputs[0], mx.inputs[1]); L.new(em.outputs[0], mx.inputs[2])
    L.new(mx.outputs[0], N["Material Output"].inputs[0])
    return m

NAVY = "#15123A"
M_NAVY = m_basic("Navy", NAVY, 0.6)
M_WHITE = m_basic("White", "#FFFFFF", 0.5)
M_HULL = m_hull("Hull", NAVY)
PAL = {
    "PET": (m_face("PetFace", [(0.08, "#FF8A12"), (0.5, "#FFC21F"), (0.92, "#FFE45A")]), m_basic("PetSide", "#C24A0A", 0.4)),
    "BAT": (m_face("BatFace", [(0.08, "#6A2CFF"), (0.48, "#2F7BFF"), (0.92, "#6FDCFF")]), m_basic("BatSide", "#2A1580", 0.4)),
}

# ---------------- letters ----------------
DEPTH = Vector((0.03, -0.15))
def tcurve(ch, size, offset=0.0, extrude=0.0, bevel=0.0):
    cu = bpy.data.curves.new(ch, 'FONT'); cu.body = ch; cu.font = font; cu.size = size
    cu.align_x = 'CENTER'; cu.align_y = 'CENTER'; cu.offset = offset; cu.extrude = extrude
    cu.bevel_depth = bevel; cu.bevel_resolution = 3
    return cu
def place(cu, mat, x, y, z, rot):
    ob = bpy.data.objects.new(cu.name, cu); sc.collection.objects.link(ob)
    ob.location = (x, y, z); ob.rotation_euler = (0, 0, math.radians(rot)); ob.data.materials.append(mat); return ob

def letter_width(ch, size):
    ob = place(tcurve(ch, size), M_NAVY, 0, 0, 0, 0); bpy.context.view_layer.update()
    w, h = ob.dimensions.x, ob.dimensions.y; bpy.data.objects.remove(ob); return w, h

def word(text, key, size, cx, cy, arch, overlap, zbase, stagger):
    ws = [letter_width(c, size) for c in text]
    adv = [w * overlap for w, _ in ws]; total = sum(adv); hw = total / 2
    x = cx - hw; out = []
    face_m, side_m = PAL[key]
    for i, c in enumerate(text):
        lx = x + adv[i] / 2; x += adv[i]
        u = (lx - cx) / hw
        ly = cy + arch * (1 - u * u) + (stagger if i % 2 else -stagger) * 0.5
        rot = math.degrees(math.atan(-2 * arch * u / hw)) + (2.5 if i % 2 else -2.5)
        z = zbase + i * 0.6
        for t in (0.0, 0.5, 1.0):   # outline 1 (navy) around face + side
            place(tcurve(c, size, 0.075, 0.02), M_NAVY, lx + DEPTH.x * t, ly + DEPTH.y * t, z, rot)
            place(tcurve(c, size, 0.16, 0.02), M_WHITE, lx + DEPTH.x * t, ly + DEPTH.y * t, -9.0, rot)   # outline 2, merged
            place(tcurve(c, size, 0.20, 0.02), M_NAVY, lx + DEPTH.x * t, ly + DEPTH.y * t, -9.3, rot)    # thin rim, merged
        for k in range(1, 7):        # 3D side
            t = k / 6
            place(tcurve(c, size, 0.0, 0.02), side_m, lx + DEPTH.x * t, ly + DEPTH.y * t, z + 0.3 - t * 0.2, rot)
        place(tcurve(c, size, 0.0, 0.05, 0.035), face_m, lx, ly, z + 0.45, rot)
        out.append((lx, ly, ws[i][1]))
    return total, out

# ---------------- props ----------------
PROPS = []
def prim(kind, name, mat, outline=0.045, apply=True, **kw):
    getattr(bpy.ops.mesh, kind)(**kw); ob = bpy.context.active_object; ob.name = name
    if apply: bpy.ops.object.transform_apply(location=False, rotation=True, scale=True)
    ob.data.materials.append(mat)
    bpy.ops.object.shade_smooth()
    if outline: PROPS.append(ob)
    if False:
        ob.data.materials.append(M_HULL)
        s = ob.modifiers.new("hull", 'SOLIDIFY'); s.thickness = outline; s.offset = 1; s.use_flip_normals = True
        s.material_offset = 1; s.use_rim = False; s.use_even_offset = True
    return ob

def group(objs, name, loc, rot, scale):
    root = bpy.data.objects.new(name, None); sc.collection.objects.link(root)
    for o in objs: o.parent = root
    root.location = loc; root.rotation_euler = [math.radians(a) for a in rot]; root.scale = (scale,) * 3
    return root

M_CW = m_basic("CapWhite", "#F6F7FB", 0.25); M_CB = m_basic("CapBlack", "#1C1E2E", 0.35)
M_CR = m_basic("CapRed", "#FF3B30", 0.2); M_GL = m_basic("Glass", "#9FF3FF", 0.05, "#38E1FF", 0.8, 0.8)
M_NE = m_basic("Neon", "#FF7A2E", 0.3, "#FF8A3D", 6.0); M_PAW = m_basic("Paw", "#E9FFFF", 0.3, "#5FF2FF", 4.0)

def capsule():
    r = 0.62; o = []
    o.append(prim("primitive_cylinder_add", "base", M_CW, radius=r, depth=0.42, vertices=48, location=(0, 0, -0.62)))
    o.append(prim("primitive_cylinder_add", "band", M_CB, 0, radius=r * 1.02, depth=0.1, vertices=48, location=(0, 0, -0.42)))
    o.append(prim("primitive_cylinder_add", "glass", M_GL, 0, radius=r * 0.84, depth=0.78, vertices=48, location=(0, 0, 0)))
    o.append(prim("primitive_cylinder_add", "collar", M_CB, 0, radius=r * 0.98, depth=0.1, vertices=48, location=(0, 0, 0.42)))
    o.append(prim("primitive_cylinder_add", "lid", M_CR, radius=r * 1.04, depth=0.34, vertices=48, location=(0, 0, 0.62)))
    o.append(prim("primitive_uv_sphere_add", "dome", M_CR, segments=48, ring_count=24, radius=1, location=(0, 0, 0.76), scale=(r * 0.86, r * 0.86, r * 0.36)))
    o.append(prim("primitive_cylinder_add", "knob", M_CB, 0.03, radius=0.26, depth=0.12, vertices=32, location=(0, 0, 0.98)))
    o.append(prim("primitive_cylinder_add", "lidglow", M_NE, 0, radius=r * 1.05, depth=0.04, vertices=48, location=(0, 0, 0.5)))
    o.append(prim("primitive_cube_add", "plate", M_CB, 0, size=1, location=(0, -r, -0.62), scale=(0.26, 0.08, 0.24)))
    o.append(prim("primitive_cube_add", "led", M_NE, 0, size=1, location=(0, -r * 1.06, -0.62), scale=(0.12, 0.04, 0.07)))
    for nm, (x, z, sx, sz) in {"pad": (0, -0.12, 0.2, 0.15), "t1": (-0.25, 0.09, 0.07, 0.085), "t2": (-0.09, 0.2, 0.07, 0.09),
                               "t3": (0.09, 0.2, 0.07, 0.09), "t4": (0.25, 0.09, 0.07, 0.085)}.items():
        o.append(prim("primitive_uv_sphere_add", nm, M_PAW, 0, segments=24, ring_count=12, radius=1, location=(x, -0.42, z), scale=(sx, 0.03, sz)))
    return o

def creature(kind, body, belly, facing):
    """Cute head peeking up, front = +Z (camera). facing: +1 looks right, -1 looks left."""
    M_B = m_basic(kind + "Body", body, 0.35); M_I = m_basic(kind + "Inner", belly, 0.4)
    M_E = m_basic("EyeBlack", "#141225", 0.15); M_EW = m_basic("EyeWhite", "#FFFFFF", 0.3, "#FFFFFF", 0.3)
    M_CH = m_basic("Cheek", "#FF8FB0", 0.5)
    o = [prim("primitive_uv_sphere_add", "head", M_B, 0.05, segments=48, ring_count=24, radius=1, scale=(0.66, 0.56, 0.5))]
    if kind == "fox":
        for s in (-1, 1):
            e = prim("primitive_cone_add", "ear", M_B, 0.05, apply=False, vertices=24, radius1=0.24, depth=0.55, location=(s * 0.36, 0.55, 0), rotation=(math.radians(-90), 0, math.radians(-s * 22)))
            bpy.ops.object.transform_apply(location=False, rotation=True, scale=True); o.append(e)
            i = prim("primitive_cone_add", "earin", M_I, 0, apply=False, vertices=24, radius1=0.13, depth=0.34, location=(s * 0.35, 0.53, 0.12), rotation=(math.radians(-90), 0, math.radians(-s * 22)))
            bpy.ops.object.transform_apply(location=False, rotation=True, scale=True); o.append(i)
        o.append(prim("primitive_uv_sphere_add", "muzzle", M_I, 0, segments=32, ring_count=16, radius=1, location=(0, -0.2, 0.3), scale=(0.34, 0.22, 0.22)))
    else:
        for s in (-1, 1):
            o.append(prim("primitive_uv_sphere_add", "ear", M_B, 0.05, segments=32, ring_count=16, radius=1, location=(s * 0.46, 0.42, -0.05), scale=(0.21, 0.21, 0.14)))
            o.append(prim("primitive_uv_sphere_add", "earin", M_I, 0, segments=24, ring_count=12, radius=1, location=(s * 0.46, 0.42, 0.06), scale=(0.12, 0.12, 0.06)))
        o.append(prim("primitive_uv_sphere_add", "muzzle", M_I, 0, segments=32, ring_count=16, radius=1, location=(0, -0.2, 0.3), scale=(0.3, 0.2, 0.2)))
    o.append(prim("primitive_uv_sphere_add", "nose", M_E, 0, segments=16, ring_count=8, radius=1, location=(0, -0.1, 0.52), scale=(0.07, 0.05, 0.04)))
    for s in (-1, 1):
        o.append(prim("primitive_uv_sphere_add", "eye", M_E, 0, segments=24, ring_count=12, radius=1, location=(s * 0.22, 0.08, 0.47), scale=(0.1, 0.13, 0.06)))
        o.append(prim("primitive_uv_sphere_add", "glint", M_EW, 0, segments=12, ring_count=6, radius=1, location=(s * 0.22 - 0.03, 0.13, 0.53), scale=(0.035, 0.04, 0.02)))
        o.append(prim("primitive_cube_add", "brow", M_E, 0, size=1, location=(s * 0.22, 0.27, 0.46), rotation=(0, 0, math.radians(s * 20)), scale=(0.17, 0.045, 0.03)))
        o.append(prim("primitive_uv_sphere_add", "cheek", M_CH, 0, segments=16, ring_count=8, radius=1, location=(s * 0.38, -0.08, 0.38), scale=(0.09, 0.06, 0.03)))
    root = group(o, kind, (0, 0, 0), (0, facing * 24, 0), 1.2)
    return root

def star(name, n, r0, r1, mat, loc, z, rot=0.0):
    bm = bmesh.new()
    vs = [bm.verts.new((math.cos(math.pi * i / n + math.radians(rot)) * (r1 if i % 2 == 0 else r0),
                        math.sin(math.pi * i / n + math.radians(rot)) * (r1 if i % 2 == 0 else r0), 0)) for i in range(2 * n)]
    bm.faces.new(vs); me = bpy.data.meshes.new(name); bm.to_mesh(me); bm.free()
    ob = bpy.data.objects.new(name, me); sc.collection.objects.link(ob); ob.location = (loc[0], loc[1], z)
    ob.data.materials.append(mat); return ob
M_SPARK = m_face("Spark", [(0.0, "#FF9A1F"), (0.6, "#FFD23A"), (1.0, "#FFF8C0")], 0.0)
def clash(x, y, s):
    star("spark", 9, 0.62 * s, 1.15 * s, M_SPARK, (x, y), -8.5, 10)
    star("spark_o", 9, 0.72 * s, 1.3 * s, M_NAVY, (x, y), -8.6, 10)
    star("spark_w", 9, 0.86 * s, 1.47 * s, M_WHITE, (x, y), -9.0, 10)
    star("spark_r", 9, 0.92 * s, 1.55 * s, M_NAVY, (x, y), -9.3, 10)
def sparkle(x, y, s):
    star("tw", 4, 0.13 * s, 0.5 * s, M_WHITE, (x, y), 6.0, 45)
    star("tw_o", 4, 0.2 * s, 0.62 * s, M_NAVY, (x, y), 5.9, 45)

# ---------------- composition ----------------
bW, _ = letter_width("BATTLES", 1.0); pW, _ = letter_width("PET", 1.0)
bs = 7.4 / (bW * 0.9); ps = 3.3 / (pW * 0.9)
_, bh = letter_width("B", bs); _, ph = letter_width("P", ps)
BY = -0.9
btot, bl = word("BATTLES", "BAT", bs, 0, BY, 0.38, 0.9, -8.0, 0.08)
PY = BY + 0.38 + bh / 2 + ph / 2 - 0.12
pcx = -0.55 if LAYOUT == 1 else 0.55
ptot, pl = word("PET", "PET", ps, pcx, PY, 0.12, 0.9, -3.5, 0.1)

side = 1 if LAYOUT == 1 else -1
cx = pcx + side * (ptot / 2 + 0.75); cy = PY + 0.12
clash(cx, cy, 1.0)
cap = group(capsule(), "Capsule", (cx, cy + 0.05, 2.0), (-72, 0, -side * 14), 0.92)
sparkle(cx + side * 1.25, cy + 0.95, 0.8); sparkle(cx - side * 0.2, cy + 1.35, 0.5)
sparkle(-side * (ptot / 2 + 1.6) + pcx * 0.0, PY + 0.45, 0.55)

ex = btot / 2
fx = creature("fox", "#FF8A3A", "#FFF1DD", +1); fx.location = (-ex - 0.3, BY + 1.2, -9.6); fx.rotation_euler.z = math.radians(16)
bx = creature("bear", "#4FC9B0", "#E8FFF6", -1); bx.location = (ex + 0.3, BY + 1.2, -9.6); bx.rotation_euler.z = math.radians(-16)
for c in ():
    for s in (-1, 1):  # little paws gripping the letters
        p = prim("primitive_uv_sphere_add", "grip", c.children[0].data.materials[0], 0.04, segments=24, ring_count=12, radius=1,
                 location=(0, 0, 0), scale=(0.17, 0.13, 0.1))
        p.location = (c.location.x + s * 0.3 + (0.25 if c is fx else -0.25), BY + 0.05, 7.0)

# ---------------- camera / light / render ----------------
pc = bpy.data.collections.new("Props"); sc.collection.children.link(pc)
from mathutils import Matrix
bpy.context.view_layer.update()
for o in PROPS:  # silhouette outline: slightly larger navy copy just behind (camera looks down -Z)
    d = o.copy(); d.data = o.data.copy(); d.data.materials.clear(); d.data.materials.append(M_NAVY); d.modifiers.clear()
    sc.collection.objects.link(d); d.parent = None
    mw = o.matrix_world.copy(); f = 1 + 0.15 / max(max(o.dimensions) * mw.to_scale()[0], 0.2)
    loc = mw.to_translation(); d.matrix_world = Matrix.Translation(loc + Vector((0, 0, -0.5))) @ Matrix.Scale(f, 4) @ Matrix.Translation(-loc) @ mw
for o in PROPS:
    for c in list(o.users_collection): c.objects.unlink(o)
    pc.objects.link(o)
sc.render.use_freestyle = False; sc.render.line_thickness_mode = "ABSOLUTE"
fs = bpy.context.view_layer.freestyle_settings; ls = fs.linesets[0] if fs.linesets else fs.linesets.new("L")
ls.select_by_collection = True; ls.collection = pc; ls.select_by_visibility = True
ls.select_silhouette = True; ls.select_border = True; ls.select_crease = False; ls.select_external_contour = True
if ls.linestyle is None: ls.linestyle = bpy.data.linestyles.new("LS")
ls.linestyle.color = hexc(NAVY)[:3]; ls.linestyle.thickness = 7 if not FAST else 3.5
bpy.context.view_layer.update()
mn = Vector((1e9, 1e9)); mx = Vector((-1e9, -1e9))
for o in sc.objects:
    if o.type in ('MESH', 'FONT'):
        for c in o.bound_box:
            w = o.matrix_world @ Vector(c); mn.x = min(mn.x, w.x); mn.y = min(mn.y, w.y); mx.x = max(mx.x, w.x); mx.y = max(mx.y, w.y)
cxy = (mn + mx) / 2; size = mx - mn
catch = bpy.data.objects.new("catcher", bpy.data.meshes.new("c")); sc.collection.objects.link(catch)
bm = bmesh.new(); bmesh.ops.create_grid(bm, x_segments=1, y_segments=1, size=30); bm.to_mesh(catch.data); bm.free()
catch.location = (0, 0, -11); catch.is_shadow_catcher = True
cam = bpy.data.objects.new("Cam", bpy.data.cameras.new("Cam")); sc.collection.objects.link(cam)
cam.data.type = 'ORTHO'; cam.data.ortho_scale = max(size.x * 1.05, size.y * 2 * 1.07); cam.data.clip_end = 100
cam.location = (cxy.x, cxy.y - 0.08, 30); sc.camera = cam
def light(name, loc, energy, size, col=(1, 1, 1)):
    l = bpy.data.lights.new(name, 'AREA'); l.energy = energy; l.size = size; l.color = col
    o = bpy.data.objects.new(name, l); sc.collection.objects.link(o); o.location = loc
    d = Vector((cxy.x, cxy.y, 0)) - Vector(loc); o.rotation_euler = d.to_track_quat('-Z', 'Y').to_euler()
light("Key", (cxy.x - 4, cxy.y + 5, 26), 5000, 10)
light("Fill", (cxy.x + 8, cxy.y - 4, 20), 1300, 10, (0.85, 0.9, 1))
w = bpy.data.worlds.new("W"); sc.world = w; w.use_nodes = True
w.node_tree.nodes["Background"].inputs[0].default_value = (0.6, 0.65, 0.75, 1); w.node_tree.nodes["Background"].inputs[1].default_value = 0.7

sc.render.engine = 'CYCLES'
pr = bpy.context.preferences.addons["cycles"].preferences
for t in ("OPTIX", "CUDA"):
    try:
        pr.compute_device_type = t; pr.get_devices()
        if any(d.type == t for d in pr.devices):
            for d in pr.devices: d.use = True
            sc.cycles.device = 'GPU'; break
    except Exception: pass
sc.cycles.samples = 32 if FAST else 200; sc.cycles.use_denoising = True
sc.render.film_transparent = True
sc.view_settings.view_transform = 'Standard'
sc.render.image_settings.file_format = 'PNG'; sc.render.image_settings.color_mode = 'RGBA'
sc.render.resolution_x, sc.render.resolution_y = 2048, 1024
sc.render.resolution_percentage = 50 if FAST else 100
sc.render.filepath = os.path.join(OUT, NAME + ("_2048.png" if not FAST else ".png"))
bpy.ops.render.render(write_still=True)
if not FAST:
    img = bpy.data.images.load(sc.render.filepath); img.scale(1024, 512)
    img.filepath_raw = os.path.join(OUT, NAME + ".png"); img.file_format = 'PNG'; img.save()
if "--blend" in argv:
    bpy.ops.wm.save_as_mainfile(filepath=os.path.join(OUT, NAME + ".blend"))
print("DONE")
if FAST:  # preview on a game-like backdrop
    import numpy as np
    im = bpy.data.images.load(sc.render.filepath); a = np.array(im.pixels[:]).reshape(-1, 4)
    bg = np.array([0.05, 0.16, 0.10]); al = a[:, 3:4]; a[:, :3] = a[:, :3] * al + bg * (1 - al); a[:, 3] = 1
    im.pixels[:] = a.ravel(); im.filepath_raw = sc.render.filepath.replace(".png", "_bg.png"); im.save()
