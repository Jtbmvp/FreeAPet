# Blender 5.3: "PET BATTLES" game logo (toy/plastic 3D letters, sticker outline, own capsule design).
# Run: blender -b -P make_logo.py  -> logo.blend, logo.png (1024x512, transparent), logo_2048.png
import bpy, math, os, sys
from mathutils import Vector

OUT = os.path.dirname(os.path.abspath(__file__))
FONT = r"C:\Windows\Fonts\ariblk.ttf"
FAST = "--fast" in sys.argv
bpy.ops.wm.read_factory_settings(use_empty=True)
sc = bpy.context.scene
font = bpy.data.fonts.load(FONT)

def hexc(h, a=1.0):
    h = h.lstrip('#')
    c = [int(h[i:i+2], 16) / 255 for i in (0, 2, 4)]
    return tuple(((x / 12.92) if x <= 0.04045 else ((x + 0.055) / 1.055) ** 2.4) for x in c) + (a,)

# ---------- materials ----------
def mat_plastic(name, top, bot, side, rough=0.28, studs=True, stud_k=5.0):
    m = bpy.data.materials.new(name); m.use_nodes = True
    nt = m.node_tree; N = nt.nodes; L = nt.links
    bsdf = N["Principled BSDF"]
    bsdf.inputs["Roughness"].default_value = rough
    bsdf.inputs["Coat Weight"].default_value = 0.6
    bsdf.inputs["Coat Roughness"].default_value = 0.08
    tc = N.new("ShaderNodeTexCoord")
    sep = N.new("ShaderNodeSeparateXYZ"); L.new(tc.outputs["Generated"], sep.inputs[0])
    ramp = N.new("ShaderNodeValToRGB")
    ramp.color_ramp.elements[0].color = hexc(bot); ramp.color_ramp.elements[1].color = hexc(top)
    ramp.color_ramp.elements[0].position = 0.15; ramp.color_ramp.elements[1].position = 0.85
    L.new(sep.outputs["Y"], ramp.inputs[0])
    # front vs side by object-space normal
    sepn = N.new("ShaderNodeSeparateXYZ"); L.new(tc.outputs["Normal"], sepn.inputs[0])
    front = N.new("ShaderNodeMath"); front.operation = 'GREATER_THAN'; front.inputs[1].default_value = 0.8
    L.new(sepn.outputs["Z"], front.inputs[0])
    mix = N.new("ShaderNodeMix"); mix.data_type = 'RGBA'
    mix.inputs["A"].default_value = hexc(side)
    L.new(front.outputs[0], mix.inputs["Factor"]); L.new(ramp.outputs["Color"], mix.inputs["B"])
    L.new(mix.outputs["Result"], bsdf.inputs["Base Color"])
    if studs:  # subtle stud dots on the front face
        sepo = N.new("ShaderNodeSeparateXYZ"); L.new(tc.outputs["Object"], sepo.inputs[0])
        def fr(sock):
            mu = N.new("ShaderNodeMath"); mu.operation = 'MULTIPLY'; mu.inputs[1].default_value = stud_k
            L.new(sock, mu.inputs[0])
            f = N.new("ShaderNodeMath"); f.operation = 'FRACT'; L.new(mu.outputs[0], f.inputs[0])
            s = N.new("ShaderNodeMath"); s.operation = 'SUBTRACT'; s.inputs[1].default_value = 0.5
            L.new(f.outputs[0], s.inputs[0]); return s
        cxy = N.new("ShaderNodeCombineXYZ")
        L.new(fr(sepo.outputs["X"]).outputs[0], cxy.inputs[0]); L.new(fr(sepo.outputs["Y"]).outputs[0], cxy.inputs[1])
        ln = N.new("ShaderNodeVectorMath"); ln.operation = 'LENGTH'; L.new(cxy.outputs[0], ln.inputs[0])
        sm = N.new("ShaderNodeMapRange"); sm.interpolation_type = 'SMOOTHSTEP'
        sm.inputs["From Min"].default_value = 0.34; sm.inputs["From Max"].default_value = 0.26
        L.new(ln.outputs["Value"], sm.inputs["Value"])
        mk = N.new("ShaderNodeMath"); mk.operation = 'MULTIPLY'
        L.new(sm.outputs["Result"], mk.inputs[0]); L.new(front.outputs[0], mk.inputs[1])
        bump = N.new("ShaderNodeBump"); bump.inputs["Strength"].default_value = 0.22
        bump.inputs["Distance"].default_value = 0.02
        L.new(mk.outputs[0], bump.inputs["Height"]); L.new(bump.outputs["Normal"], bsdf.inputs["Normal"])
    return m

def mat_flat(name, col, rough=0.4, emit=None, strength=0.0, alpha=1.0, trans=0.0):
    m = bpy.data.materials.new(name); m.use_nodes = True
    b = m.node_tree.nodes["Principled BSDF"]
    b.inputs["Base Color"].default_value = hexc(col); b.inputs["Roughness"].default_value = rough
    if emit:
        b.inputs["Emission Color"].default_value = hexc(emit); b.inputs["Emission Strength"].default_value = strength
    if trans:
        b.inputs["Transmission Weight"].default_value = trans; b.inputs["IOR"].default_value = 1.3
    if alpha < 1: b.inputs["Alpha"].default_value = alpha
    return m

NAVY = "#141836"
M_OUT = mat_flat("Outline", NAVY, 0.6)
M_WHITE = mat_flat("Sticker", "#FFFFFF", 0.5)
M_PET = mat_plastic("PetPlastic", "#FFE95C", "#FF8A12", "#C2560A")
M_BAT = mat_plastic("BattlesPlastic", "#6FD8FF", "#2A5BFF", "#1A2FA0")

# ---------- text ----------
def text(body, size, loc, mat, extrude, bevel, offset=0.0, z=0.0, rot=0.0, spacing=1.0):
    cu = bpy.data.curves.new(body, 'FONT'); cu.body = body; cu.font = font
    cu.size = size; cu.align_x = 'CENTER'; cu.align_y = 'CENTER'; cu.space_character = spacing
    cu.extrude = extrude; cu.bevel_depth = bevel; cu.bevel_resolution = 4; cu.offset = offset
    ob = bpy.data.objects.new(body, cu); sc.collection.objects.link(ob)
    ob.location = (loc[0], loc[1], z); ob.rotation_euler = (0, 0, math.radians(rot))
    ob.data.materials.append(mat); return ob

def logo_word(body, size, loc, mat, rot=0.0, spacing=1.0):
    text(body, size, loc, mat, 0.16, 0.035, 0.0, 0.0, rot, spacing)            # plastic letters
    text(body, size, loc, M_OUT, 0.30, 0.0, 0.075, -0.30, rot, spacing)       # dark outline
    text(body, size, (loc[0] + 0.05, loc[1] - 0.13), M_OUT, 0.30, 0.0, 0.075, -0.32, rot, spacing)  # drop depth
    text(body, size, (loc[0] + 0.05, loc[1] - 0.07), M_WHITE, 0.2, 0.0, 0.15, -0.62, rot, spacing)  # sticker rim

logo_word("PET", 1.75, (0.95, 0.78), M_PET, rot=3.0, spacing=1.02)
logo_word("BATTLES", 1.55, (0.0, -0.78), M_BAT, rot=-2.0, spacing=1.0)

# ---------- capsule (our design: white base, glowing glass chamber with paw, red armored lid) ----------
def add(prim, name, mat, **kw):
    getattr(bpy.ops.mesh, prim)(**kw); ob = bpy.context.active_object; ob.name = name
    ob.data.materials.append(mat)
    bv = ob.modifiers.new("bv", 'BEVEL'); bv.width = 0.04; bv.segments = 4; bv.limit_method = 'ANGLE'
    bpy.ops.object.shade_smooth(); return ob

M_CWHITE = mat_flat("CapWhite", "#F4F6FA", 0.25)
M_CBLACK = mat_flat("CapBlack", "#1B1E2C", 0.35)
M_CRED = mat_flat("CapRed", "#FF3B30", 0.22)
M_GLASS = mat_flat("CapGlass", "#9FF3FF", 0.05, emit="#38E1FF", strength=0.6, trans=0.85)
M_NEON = mat_flat("CapNeon", "#FF7A2E", 0.3, emit="#FF8A3D", strength=6.0)
M_PAW = mat_flat("Paw", "#E9FFFF", 0.3, emit="#5FF2FF", strength=4.0)

cap = []
r = 0.62
cap.append(add("primitive_cylinder_add", "base", M_CWHITE, radius=r, depth=0.42, vertices=48, location=(0, 0, -0.62)))
cap.append(add("primitive_cylinder_add", "base_band", M_CBLACK, radius=r * 1.02, depth=0.1, vertices=48, location=(0, 0, -0.42)))
cap.append(add("primitive_cylinder_add", "base_glow", M_NEON, radius=r * 0.9, depth=0.05, vertices=48, location=(0, 0, -0.84)))
cap.append(add("primitive_cylinder_add", "glass", M_GLASS, radius=r * 0.84, depth=0.78, vertices=48, location=(0, 0, 0.0)))
cap.append(add("primitive_cylinder_add", "collar", M_CBLACK, radius=r * 0.98, depth=0.1, vertices=48, location=(0, 0, 0.42)))
cap.append(add("primitive_cylinder_add", "lid", M_CRED, radius=r * 1.04, depth=0.34, vertices=48, location=(0, 0, 0.62)))
cap.append(add("primitive_uv_sphere_add", "lid_dome", M_CRED, radius=r * 0.86, segments=48, ring_count=24, location=(0, 0, 0.74), scale=(1, 1, 0.42)))
cap.append(add("primitive_cylinder_add", "lid_cap", M_CBLACK, radius=0.3, depth=0.1, vertices=32, location=(0, 0, 0.97)))
cap.append(add("primitive_cylinder_add", "lid_glow", M_NEON, radius=r * 1.05, depth=0.04, vertices=48, location=(0, 0, 0.5)))
cap.append(add("primitive_cube_add", "front_plate", M_CBLACK, size=1, location=(0, -r * 1.0, -0.62), scale=(0.26, 0.08, 0.24)))
cap.append(add("primitive_cube_add", "plate_led", M_NEON, size=1, location=(0, -r * 1.05, -0.62), scale=(0.12, 0.04, 0.07)))
# holo paw inside the chamber, facing the camera (-Y)
for nm, (x, z, sx, sz) in {"pad": (0, -0.12, 0.2, 0.15), "t1": (-0.25, 0.09, 0.07, 0.085), "t2": (-0.09, 0.2, 0.07, 0.09),
                           "t3": (0.09, 0.2, 0.07, 0.09), "t4": (0.25, 0.09, 0.07, 0.085)}.items():
    cap.append(add("primitive_uv_sphere_add", "paw_" + nm, M_PAW, radius=1, segments=24, ring_count=12,
                   location=(x, -0.42, z), scale=(sx, 0.03, sz)))
root = bpy.data.objects.new("Capsule", None); sc.collection.objects.link(root)
for o in cap: o.parent = root
root.rotation_euler = (math.radians(-90 + 20), 0, math.radians(14))  # stand up, lean toward camera, tilt
root.location = (-2.3, 0.95, 0.35); root.scale = (0.92,) * 3

# ---------- clash spark behind the capsule ----------
import bmesh
def star(name, n, r0, r1, mat, loc, z, rot=0.0, depth=0.05):
    bm = bmesh.new(); vs = []
    for i in range(n * 2):
        a = math.pi * i / n + math.radians(rot); rr = r1 if i % 2 == 0 else r0
        vs.append(bm.verts.new((math.cos(a) * rr, math.sin(a) * rr, 0)))
    bm.faces.new(vs)
    me = bpy.data.meshes.new(name); bm.to_mesh(me); bm.free()
    ob = bpy.data.objects.new(name, me); sc.collection.objects.link(ob)
    ob.location = (loc[0], loc[1], z); ob.data.materials.append(mat); return ob
M_SPARK = mat_plastic("Spark", "#FFF6B0", "#FFB21F", "#D07A00", studs=False)
star("spark", 11, 0.78, 1.32, M_SPARK, (-2.3, 0.95), -0.9, 8)
star("spark_out", 11, 0.9, 1.5, M_OUT, (-2.3, 0.95), -1.0, 8)
star("spark_rim", 11, 1.02, 1.66, M_WHITE, (-2.3, 0.95), -1.1, 8)
# little impact streaks on the right of PET
for i, (x, y, a, l) in enumerate([(3.35, 1.3, 25, 0.45), (3.55, 0.85, 0, 0.5), (3.35, 0.4, -25, 0.45)]):
    for mat, w, zz in ((M_SPARK, 0.11, -0.2), (M_OUT, 0.2, -0.35)):
        bpy.ops.mesh.primitive_cube_add(size=1, location=(x, y, zz), rotation=(0, 0, math.radians(a)), scale=(l + w - 0.11, w, 0.05))
        bpy.context.active_object.data.materials.append(mat)

# ---------- camera / light / render ----------
cam = bpy.data.objects.new("Cam", bpy.data.cameras.new("Cam")); sc.collection.objects.link(cam)
cam.data.type = 'ORTHO'; cam.data.ortho_scale = 8.7
cam.location = (0.25, -2.2, 12); cam.rotation_euler = (math.radians(10.5), 0, 0); sc.camera = cam
cam.location.y = 0.32 - 12 * math.tan(math.radians(10.5))
def light(name, kind, loc, rot, energy, size=4, col=(1, 1, 1)):
    l = bpy.data.lights.new(name, kind); l.energy = energy; l.color = col
    if kind == 'AREA': l.size = size
    o = bpy.data.objects.new(name, l); sc.collection.objects.link(o)
    o.location = loc; o.rotation_euler = [math.radians(a) for a in rot]
light("Key", 'AREA', (-4, -5, 9), (35, 0, -30), 1400, 6)
light("Fill", 'AREA', (5, -3, 7), (25, 20, 35), 500, 6, (0.85, 0.9, 1))
light("Top", 'AREA', (0, 4, 8), (-30, 0, 0), 500, 8)
w = bpy.data.worlds.new("W"); sc.world = w; w.use_nodes = True
w.node_tree.nodes["Background"].inputs[0].default_value = (0.55, 0.6, 0.7, 1); w.node_tree.nodes["Background"].inputs[1].default_value = 0.6

sc.render.engine = 'CYCLES'
try:
    pr = bpy.context.preferences.addons["cycles"].preferences
    for t in ("OPTIX", "CUDA"):
        try:
            pr.compute_device_type = t; pr.get_devices()
            if any(d.type == t for d in pr.devices):
                for d in pr.devices: d.use = True
                sc.cycles.device = 'GPU'; break
        except Exception: pass
except Exception as e: print("gpu", e)
sc.cycles.samples = 24 if FAST else 160; sc.cycles.use_denoising = True
sc.render.film_transparent = True
sc.view_settings.view_transform = 'Standard'; sc.view_settings.look = 'None'
sc.render.image_settings.file_format = 'PNG'; sc.render.image_settings.color_mode = 'RGBA'
sc.render.resolution_x, sc.render.resolution_y = 2048, 1024
sc.render.resolution_percentage = 50 if FAST else 100
sc.render.filepath = os.path.join(OUT, "logo_2048.png" if not FAST else "logo_preview.png")
bpy.ops.render.render(write_still=True)
if not FAST:
    img = bpy.data.images.load(sc.render.filepath); img.scale(1024, 512)
    img.filepath_raw = os.path.join(OUT, "logo.png"); img.file_format = 'PNG'; img.save()
    bpy.ops.wm.save_as_mainfile(filepath=os.path.join(OUT, "logo.blend"))
print("DONE")
