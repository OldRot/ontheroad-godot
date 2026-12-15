"""SUV aksesuarlari: tavan sepeti, jerry-can, yedek lastik tasiyici (Godot icin GLB).

Calistirma (proje kokunden): blender -b --python tools/build_suv_accessories.py -- --out assets/vehicle/accessories
Koordinat: Blender Z-up, ileri -Y, en X, metre (ana arac scriptiyle ayni).
Her aksesuar kendi GLB'si olarak disari aktarilir; orijin montaj noktasidir:
- roof_rack.glb: orijin tavan yuzeyi merkezi (ayaklar z=0'da)
- jerry_can.glb: orijin taban merkezi
- spare_carrier.glb: orijin montaj plakasi merkezi (lastik +Y (arka) yonunde)
"""
import argparse
import math
import os
import sys
import bpy
from mathutils import Vector


def parse_args():
    argv = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    p = argparse.ArgumentParser()
    p.add_argument("--out", default="assets/vehicle/accessories")
    p.add_argument("--skip-render", action="store_true")
    args, _ = p.parse_known_args(argv)
    return args


ARGS = parse_args()
OUT_DIR = os.path.abspath(ARGS.out)
# --out assets/vehicle/accessories ise kok bir ust (assets/vehicle/accessories -> proje koku)
PROJECT_DIR = os.path.dirname(os.path.dirname(os.path.dirname(OUT_DIR))) if os.path.basename(OUT_DIR) == "accessories" else os.path.dirname(os.path.dirname(OUT_DIR))
SOURCE_DIR = os.path.join(PROJECT_DIR, "tools", "source_art")
RENDER_DIR = os.path.join(PROJECT_DIR, "tools", "renders")
for d in (OUT_DIR, SOURCE_DIR, RENDER_DIR):
    os.makedirs(d, exist_ok=True)

bpy.ops.wm.read_factory_settings(use_empty=True)
scene = bpy.context.scene
scene.unit_settings.system = "METRIC"


def make_collection(name):
    col = bpy.data.collections.new(name)
    scene.collection.children.link(col)
    return col


COL_RACK = make_collection("RoofRack")
COL_CAN = make_collection("JerryCan")
COL_SPARE = make_collection("SpareCarrier")
COL_STUDIO = make_collection("Studio")


def material(name, color, metallic=0.0, roughness=0.5):
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    bsdf = m.node_tree.nodes.get("Principled BSDF")
    bsdf.inputs["Base Color"].default_value = (*color, 1.0)
    bsdf.inputs["Metallic"].default_value = metallic
    bsdf.inputs["Roughness"].default_value = roughness
    return m


STEEL = material("GalvanizedMetal", (0.25, 0.29, 0.31), metallic=0.9, roughness=0.38)
DARK = material("DarkMetal", (0.06, 0.065, 0.07), metallic=0.4, roughness=0.6)
OLIVE = material("JerryOlive", (0.16, 0.20, 0.08), metallic=0.25, roughness=0.55)
OLIVE_D = material("JerryOliveDark", (0.10, 0.13, 0.05), metallic=0.25, roughness=0.6)
TIRE = material("TireRubber", (0.032, 0.034, 0.036), roughness=0.92)
RIM = material("RimSilver", (0.40, 0.42, 0.43), metallic=0.35, roughness=0.48)
WOOD = material("SlatWood", (0.30, 0.18, 0.08), roughness=0.8)

PARTS = {COL_RACK: [], COL_CAN: [], COL_SPARE: []}
BASE = {COL_RACK: (-1.9, 0.0, 0.0), COL_CAN: (0.35, -0.15, 0.0), COL_SPARE: (1.55, -0.2, 0.66)}


def _loc(col, loc):
    b = BASE[col]
    return (loc[0] + b[0], loc[1] + b[1], loc[2] + b[2])


def box(name, col, loc, dims, mat, bevel=0.008, rot=(0, 0, 0)):
    bpy.ops.mesh.primitive_cube_add(location=_loc(col, loc), rotation=rot)
    o = bpy.context.active_object
    o.name = name
    o.dimensions = dims
    bpy.ops.object.transform_apply(location=False, rotation=False, scale=True)
    o.data.materials.append(mat)
    if bevel > 0:
        mod = o.modifiers.new("bev", "BEVEL")
        mod.width = bevel
        mod.segments = 2
    PARTS[col].append(o)
    return o


def cyl(name, col, loc, radius, depth, mat, rot=(0, 0, 0), verts=28):
    bpy.ops.mesh.primitive_cylinder_add(vertices=verts, radius=radius, depth=depth,
                                        location=_loc(col, loc), rotation=rot)
    o = bpy.context.active_object
    o.name = name
    o.data.materials.append(mat)
    PARTS[col].append(o)
    return o


def build_roof_rack():
    c = COL_RACK
    # ayaklar (tavan yuzeyi z=0)
    for sx in (-1, 1):
        for sy in (-1, 1):
            box(f"RackFoot_{sx}_{sy}", c, (sx * 0.62, sy * 0.95, 0.03), (0.10, 0.10, 0.06), DARK)
    # tasıyıcı cubuklar + zemin citeleri
    for sy in (-1, 1):
        box(f"RackCross_{sy}", c, (0, sy * 0.95, 0.075), (1.34, 0.07, 0.05), STEEL)
    for i, y in enumerate((-0.85, -0.43, 0.0, 0.43, 0.85)):
        box(f"RackSlat_{i}", c, (0, y, 0.085), (1.44, 0.10, 0.03), WOOD, bevel=0.006)
    # alt cerceve
    for sx in (-1, 1):
        box(f"RackBaseSide_{sx}", c, (sx * 0.72, 0, 0.11), (0.05, 2.14, 0.05), STEEL)
    for sy in (-1, 1):
        box(f"RackBaseEnd_{sy}", c, (0, sy * 1.05, 0.11), (1.49, 0.05, 0.05), STEEL)
    # dikmeler
    for sx in (-1, 1):
        for y in (-1.05, -0.35, 0.35, 1.05):
            box(f"RackPost_{sx}_{y}", c, (sx * 0.72, y, 0.18), (0.04, 0.04, 0.15), STEEL, bevel=0.004)
    for sy in (-1, 1):
        box(f"RackPostEnd_{sy}", c, (0, sy * 1.05, 0.18), (0.04, 0.04, 0.15), STEEL, bevel=0.004)
    # ust cerceve
    for sx in (-1, 1):
        box(f"RackTopSide_{sx}", c, (sx * 0.72, 0, 0.265), (0.045, 2.14, 0.045), STEEL)
    for sy in (-1, 1):
        box(f"RackTopEnd_{sy}", c, (0, sy * 1.05, 0.265), (1.49, 0.045, 0.045), STEEL)


def build_jerry_can():
    c = COL_CAN
    box("CanBase", c, (0, 0, 0.018), (0.36, 0.17, 0.036), OLIVE_D, bevel=0.01)
    box("CanBody", c, (0, 0, 0.215), (0.35, 0.16, 0.40), OLIVE, bevel=0.02)
    box("CanShoulder", c, (0, 0, 0.425), (0.30, 0.14, 0.05), OLIVE, bevel=0.015)
    # X kabartmasi (on + arka yuz)
    for side in (-1, 1):
        for k, ang in enumerate((0.62, -0.62)):
            box(f"CanX_{side}_{k}", c, (0, side * 0.083, 0.215), (0.33, 0.007, 0.045),
                OLIVE_D, bevel=0.002, rot=(0, ang, 0))
    # tutacak: iki dikme + yatay bar
    for sx in (-1, 1):
        box(f"CanHandlePost_{sx}", c, (sx * 0.095, 0, 0.465), (0.032, 0.04, 0.07), OLIVE, bevel=0.008)
    cyl("CanHandleBar", c, (0, 0, 0.50), 0.017, 0.22, OLIVE_D, rot=(0, math.radians(90), 0))
    # kapak (ust kosede, hafif egik)
    cyl("CanCap", c, (0.125, 0, 0.455), 0.034, 0.05, DARK, rot=(0, math.radians(18), 0))


def build_spare_carrier():
    c = COL_SPARE
    # montaj plakasi + kol + mil
    box("SparePlate", c, (0, 0.0, 0), (0.32, 0.045, 0.32), DARK, bevel=0.01)
    box("SpareArm", c, (0, 0.20, 0), (0.11, 0.36, 0.11), STEEL, bevel=0.01)
    cyl("SpareShaft", c, (0, 0.34, 0), 0.05, 0.34, STEEL, rot=(math.radians(90), 0, 0))
    # lastik (ana tekerlek olcusuyle ayni: dis yaricap 0.65)
    bpy.ops.mesh.primitive_torus_add(major_radius=0.505, minor_radius=0.145, major_segments=36,
                                     minor_segments=16, location=_loc(c, (0, 0.40, 0)),
                                     rotation=(math.radians(90), 0, 0))
    tire = bpy.context.active_object
    tire.name = "SpareTire"
    tire.data.materials.append(TIRE)
    for p in tire.data.polygons:
        p.use_smooth = True
    PARTS[c].append(tire)
    # jant + gobek
    cyl("SpareRim", c, (0, 0.40, 0), 0.335, 0.17, RIM, rot=(math.radians(90), 0, 0))
    cyl("SpareHub", c, (0, 0.44, 0), 0.115, 0.20, STEEL, rot=(math.radians(90), 0, 0))
    cyl("SpareCap", c, (0, 0.55, 0), 0.055, 0.05, DARK, rot=(math.radians(90), 0, 0))
    box("SpareWingNut", c, (0, 0.59, 0), (0.16, 0.04, 0.045), DARK, bevel=0.008)


build_roof_rack()
build_jerry_can()
build_spare_carrier()

# --- Studio (yalnizca render) ---
bpy.ops.mesh.primitive_cube_add(location=(0, 0, -0.021))
ground = bpy.context.active_object
ground.name = "Ground"
ground.dimensions = (6.4, 4.2, 0.04)
bpy.ops.object.transform_apply(location=False, rotation=False, scale=True)
ground.data.materials.append(material("GroundMat", (0.16, 0.17, 0.19), roughness=0.9))
ground.users_collection[0].objects.unlink(ground)
COL_STUDIO.objects.link(ground)


def look_at(obj, target):
    d = Vector(target) - obj.location
    obj.rotation_euler = d.to_track_quat("-Z", "Y").to_euler()


bpy.ops.object.light_add(type="AREA", location=(1.6, -2.2, 3.2))
key = bpy.context.active_object
key.name = "KeyLight"
key.data.energy = 900
key.data.shape = "RECTANGLE"
key.data.size = 3.0
key.data.size_y = 2.0
look_at(key, (0, 0, 0.2))
bpy.ops.object.camera_add(location=(0.5, -6.4, 3.1))
cam = bpy.context.active_object
cam.name = "PreviewCamera"
look_at(cam, (-0.1, 0, 0.25))
cam.data.lens = 38
bpy.context.scene.camera = cam

scene = bpy.context.scene
scene.render.engine = "CYCLES"
scene.cycles.samples = 32
scene.cycles.use_denoising = True
scene.render.resolution_x = 1280
scene.render.resolution_y = 800
world = bpy.data.worlds.new("World")
scene.world = world
world.use_nodes = True
bg = next(n for n in world.node_tree.nodes if n.type == "BACKGROUND")
bg.inputs[0].default_value = (0.012, 0.014, 0.02, 1.0)
bg.inputs[1].default_value = 0.6


def shift(col, delta):
    for o in PARTS[col]:
        o.location = (o.location.x + delta[0], o.location.y + delta[1], o.location.z + delta[2])


def export_accessory(filename, col):
    b = BASE[col]
    shift(col, (-b[0], -b[1], -b[2]))
    bpy.ops.object.select_all(action="DESELECT")
    for o in PARTS[col]:
        o.select_set(True)
    bpy.context.view_layer.objects.active = PARTS[col][0]
    path = os.path.join(OUT_DIR, filename)
    bpy.ops.export_scene.gltf(filepath=path, export_format="GLB", use_selection=True)
    print("GLB:", path, os.path.getsize(path))
    shift(col, (b[0], b[1], b[2]))


if not ARGS.skip_render:
    scene.render.filepath = os.path.join(RENDER_DIR, "suv_accessories_preview.png")
    bpy.ops.render.render(write_still=True)
    print("PREVIEW: tools/renders/suv_accessories_preview.png")

for fname, col in (("roof_rack.glb", COL_RACK), ("jerry_can.glb", COL_CAN), ("spare_carrier.glb", COL_SPARE)):
    export_accessory(fname, col)

bpy.ops.wm.save_as_mainfile(filepath=os.path.join(SOURCE_DIR, "suv_accessories.blend"))
print("DONE")
