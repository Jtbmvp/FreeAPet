# Blender 5.3: loading-screen sprites from logo.blend -> capsule.png (512, transparent) + stud_tile.png (128, tileable).
# Run after make_logo.py:  blender -b logo.blend -P make_loading_assets.py
import bpy, os, math

OUT = os.path.dirname(os.path.abspath(bpy.data.filepath))
sc = bpy.context.scene
cap = bpy.data.objects["Capsule"]
keep = {cap} | set(cap.children_recursive)
for o in sc.objects:
    if o.type in ('MESH', 'FONT') and o not in keep:
        o.hide_render = True
cam = sc.camera
cap.rotation_euler = (math.radians(-90 + 18), 0, math.radians(8))
cap.location = (0, 0, 0); cap.scale = (1, 1, 1)
cam.data.ortho_scale = 2.75
cam.location = (0.0, -12 * math.tan(math.radians(10.5)) + 0.08, 12)
sc.render.resolution_x = sc.render.resolution_y = 512; sc.render.resolution_percentage = 100
sc.cycles.samples = 128
sc.render.filepath = os.path.join(OUT, "capsule.png")
bpy.ops.render.render(write_still=True)

# stud tile: one round stud per tile, light from top-left, white with alpha (tinted in-game)
N = 128
img = bpy.data.images.new("stud", N, N, alpha=True)
px = [0.0] * (N * N * 4)
cx = cy = N / 2; R = N * 0.30
for y in range(N):
    for x in range(N):
        dx, dy = x + 0.5 - cx, y + 0.5 - cy  # y up
        d = math.hypot(dx, dy)
        a = 0.0; v = 1.0
        # drop shadow (bottom-right)
        ds = math.hypot(dx - N * 0.035, dy + N * 0.045)
        if ds < R + 1.5:
            a = 0.22 * min(1, R + 1.5 - ds); v = 0.0
        if d < R + 1:
            edge = min(1.0, R + 1 - d)
            shade = 0.5 + 0.5 * ((-dx + dy) / (R * 1.414))  # 0..1, bright top-left
            rim = max(0.0, (d - R * 0.78) / (R * 0.22))     # ring near edge
            v = 0.55 + 0.45 * shade
            a = max(a, edge * (0.10 + 0.16 * rim * (1 - shade) + 0.18 * rim * shade))
            if d < R * 0.7:  # soft top-left highlight on the cap
                hl = max(0.0, 1 - math.hypot(dx + R * 0.25, dy - R * 0.25) / (R * 0.45))
                a = max(a, 0.10 + 0.18 * hl); v = 1.0
        i = (y * N + x) * 4
        px[i:i + 4] = (v, v, v, a)
img.pixels[:] = px
img.filepath_raw = os.path.join(OUT, "stud_tile.png"); img.file_format = 'PNG'; img.save()
print("DONE")
