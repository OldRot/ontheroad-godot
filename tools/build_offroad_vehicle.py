"""Procedural heavy off-road SUV for Godot.
Run: blender -b --python tools/build_offroad_vehicle.py -- --out assets/vehicle --mode clay --samples 8 --res 960
Coordinate convention: Blender Z-up, vehicle forward -Y, width X, metres.
glTF export converts -Y forward to Godot -Z forward.
"""
import argparse
import math
import os
import sys
import bpy
import bmesh
from mathutils import Vector

def parse_args():
    argv = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    parser = argparse.ArgumentParser()
    parser.add_argument("--out", default="assets/vehicle")
    parser.add_argument("--mode", choices=["clay", "pbr"], default="clay")
    parser.add_argument("--samples", type=int, default=16)
    parser.add_argument("--res", type=int, default=960)
    parser.add_argument("--views", default="hero,front,side,rear")
    parser.add_argument("--skip-render", action="store_true")
    args, _ = parser.parse_known_args(argv)
    return args

ARGS = parse_args()
OUT_DIR = os.path.abspath(ARGS.out)
PROJECT_DIR = os.path.dirname(os.path.dirname(OUT_DIR))
SOURCE_DIR = os.path.join(PROJECT_DIR, "tools", "source_art")
RENDER_DIR = os.path.join(PROJECT_DIR, "tools", "renders")
os.makedirs(OUT_DIR, exist_ok=True)
os.makedirs(SOURCE_DIR, exist_ok=True)
os.makedirs(RENDER_DIR, exist_ok=True)
bpy.ops.object.select_all(action="SELECT")
bpy.ops.object.delete(use_global=False)
for collection in list(bpy.data.collections):
    bpy.data.collections.remove(collection)
scene = bpy.context.scene
scene.unit_settings.system = "METRIC"
scene.unit_settings.scale_length = 1.0

def make_collection(name):
    col = bpy.data.collections.new(name)
    scene.collection.children.link(col)
    return col

BODY_COL = make_collection("SUV_Body")
LOD_COL = make_collection("SUV_Body_LOD")
WHEEL_COL = make_collection("SUV_Wheel")
STUDIO_COL = make_collection("Studio")

def material(name, color, metallic=0.0, roughness=0.5, emission=None, alpha=1.0, transmission=0.0):
    mat = bpy.data.materials.new(name)
    mat.use_nodes = True
    bsdf = mat.node_tree.nodes.get("Principled BSDF")
    bsdf.inputs["Base Color"].default_value = (*color, alpha)
    bsdf.inputs["Metallic"].default_value = metallic
    bsdf.inputs["Roughness"].default_value = roughness
    bsdf.inputs["Alpha"].default_value = alpha
    if "Transmission Weight" in bsdf.inputs:
        bsdf.inputs["Transmission Weight"].default_value = transmission
    if emission:
        bsdf.inputs["Emission Color"].default_value = (*emission[0], 1.0)
        bsdf.inputs["Emission Strength"].default_value = emission[1]
    if alpha < 1.0:
        mat.surface_render_method = "DITHERED"
    return mat

if ARGS.mode == "clay":
    BODY_MAT = material("ClayBody", (0.68, 0.70, 0.70), roughness=0.75)
    ARMOR_MAT = material("ClayArmor", (0.76, 0.77, 0.75), roughness=0.75)
    DARK_MAT = material("ClayDark", (0.14, 0.15, 0.16), roughness=0.8)
    GLASS_MAT = material("ClayGlass", (0.20, 0.29, 0.32), roughness=0.35)
    CHROME_MAT = material("ClayChrome", (0.42, 0.46, 0.48), metallic=0.5, roughness=0.4)
    LIGHT_MAT = material("ClayLight", (0.88, 0.89, 0.72), roughness=0.4)
    AMBER_MAT = material("ClayAmber", (0.85, 0.18, 0.03), roughness=0.4)
    RED_MAT = material("ClayRed", (0.62, 0.03, 0.015), roughness=0.4)
    SEAT_MAT = material("ClaySeat", (0.50, 0.36, 0.22), roughness=0.85)
    TIRE_MAT = material("ClayTire", (0.10, 0.105, 0.11), roughness=0.85)
    TREAD_MAT = material("ClayTread", (0.075, 0.08, 0.085), roughness=0.9)
    SIDEWALL_MAT = material("ClaySidewall", (0.13, 0.135, 0.14), roughness=0.88)
    RIM_MAT = material("ClayRim", (0.40, 0.42, 0.43), metallic=0.35, roughness=0.48)
else:
    BODY_MAT = material("BodyPaint", (0.085, 0.090, 0.100), metallic=0.50, roughness=0.38)
    ARMOR_MAT = material("ArmorPanel", (0.130, 0.135, 0.145), metallic=0.45, roughness=0.46)
    DARK_MAT = material("RawMetal", (0.055, 0.065, 0.068), metallic=0.55, roughness=0.60)
    GLASS_MAT = material("SmokedGlass", (0.015, 0.045, 0.060), roughness=0.08, alpha=0.72, transmission=0.0)
    CHROME_MAT = material("GalvanizedMetal", (0.25, 0.29, 0.31), metallic=0.9, roughness=0.38)
    LIGHT_MAT = material("Headlight", (0.72, 0.75, 0.58), roughness=0.18, emission=((0.85, 0.88, 0.66), 0.35))
    AMBER_MAT = material("AmberBeacon", (1.0, 0.30, 0.02), roughness=0.2, emission=((1.0, 0.22, 0.01), 0.5))
    RED_MAT = material("Taillight", (0.30, 0.004, 0.002), roughness=0.24, emission=((0.32, 0.003, 0.001), 1.0))
    SEAT_MAT = material("SeatFabric", (0.16, 0.09, 0.045), roughness=0.92)
    TIRE_MAT = material("TireRubber", (0.032, 0.034, 0.036), roughness=0.92)
    TREAD_MAT = material("TireTread", (0.022, 0.023, 0.025), roughness=0.97)
    SIDEWALL_MAT = material("TireSidewall", (0.052, 0.047, 0.041), roughness=0.88)
    RIM_MAT = material("OffRoadRim", (0.19, 0.21, 0.22), metallic=0.82, roughness=0.52)


def move_to_collection(obj, collection):
    for col in list(obj.users_collection):
        col.objects.unlink(obj)
    collection.objects.link(obj)

def assign_material(obj, mat):
    obj.data.materials.clear()
    obj.data.materials.append(mat)

def bevel(obj, width=0.025, segments=2):
    if width <= 0:
        return
    mod = obj.modifiers.new("EdgeBevel", "BEVEL")
    mod.width = width
    mod.segments = segments
    mod.limit_method = "ANGLE"
    mod.angle_limit = math.radians(35)
    bpy.context.view_layer.objects.active = obj
    bpy.ops.object.modifier_apply(modifier=mod.name)

def box(name, location, scale, mat, bevel_width=0.025, collection=None, parent=None):
    bpy.ops.mesh.primitive_cube_add(location=location)
    obj = bpy.context.object
    obj.name = name
    obj.dimensions = scale
    bpy.ops.object.transform_apply(location=False, rotation=False, scale=True)
    assign_material(obj, mat)
    bevel(obj, bevel_width, 3)
    smooth_weighted(obj)
    move_to_collection(obj, collection or BODY_COL)
    if parent:
        obj.parent = parent
    return obj

def prism_yz(name, x_center, width, profile, mat, collection=None, parent=None):
    """Extrude a Y/Z side-profile into a solid body panel."""
    count = len(profile)
    vertices = [(x_center - width / 2.0, y, z) for y, z in profile]
    vertices += [(x_center + width / 2.0, y, z) for y, z in profile]
    faces = [tuple(reversed(range(count))), tuple(range(count, count * 2))]
    for index in range(count):
        next_index = (index + 1) % count
        faces.append((index, next_index, count + next_index, count + index))
    mesh = bpy.data.meshes.new("%sMesh" % name)
    mesh.from_pydata(vertices, [], faces)
    mesh.update()
    bm = bmesh.new()
    bm.from_mesh(mesh)
    bmesh.ops.recalc_face_normals(bm, faces=list(bm.faces))
    bm.to_mesh(mesh)
    bm.free()
    obj = bpy.data.objects.new(name, mesh)
    (collection or BODY_COL).objects.link(obj)
    assign_material(obj, mat)
    bevel(obj, 0.035, 2)
    if parent:
        obj.parent = parent
    return obj


def beam(name, start, end, width, depth, mat, collection=None, parent=None):
    """Create a rectangular strut between arbitrary 3D points."""
    start_v = Vector(start)
    end_v = Vector(end)
    delta = end_v - start_v
    obj = box(name, (start_v + end_v) * 0.5, (width, depth, delta.length), mat, 0.012, collection, parent)
    obj.rotation_euler = delta.to_track_quat("Z", "Y").to_euler()
    return obj


def smooth_weighted(obj):
    """Keep bevelled body panels readable without rounded cube shading."""
    if obj is None or obj.type != "MESH":
        return
    for polygon in obj.data.polygons:
        polygon.use_smooth = True
    modifier = obj.modifiers.new("WeightedCornerNormals", "WEIGHTED_NORMAL")
    modifier.keep_sharp = True
    modifier.weight = 40
    bpy.context.view_layer.objects.active = obj
    bpy.ops.object.modifier_apply(modifier=modifier.name)


def panel_yz(name, x_center, width, profile, mat, collection=None, parent=None, bevel_width=0.018):
    """Extrude a side-panel profile with its mesh origin at the panel centre."""
    count = len(profile)
    y_center = (min(point[0] for point in profile) + max(point[0] for point in profile)) * 0.5
    z_center = (min(point[1] for point in profile) + max(point[1] for point in profile)) * 0.5
    vertices = [(-width * 0.5, y - y_center, z - z_center) for y, z in profile]
    vertices += [(width * 0.5, y - y_center, z - z_center) for y, z in profile]
    faces = [tuple(reversed(range(count))), tuple(range(count, count * 2))]
    for index in range(count):
        next_index = (index + 1) % count
        faces.append((index, next_index, count + next_index, count + index))
    mesh = bpy.data.meshes.new("%sMesh" % name)
    mesh.from_pydata(vertices, [], faces)
    mesh.update()
    bm = bmesh.new()
    bm.from_mesh(mesh)
    bmesh.ops.recalc_face_normals(bm, faces=list(bm.faces))
    bm.to_mesh(mesh)
    bm.free()
    obj = bpy.data.objects.new(name, mesh)
    obj.location = (x_center, y_center, z_center)
    (collection or BODY_COL).objects.link(obj)
    assign_material(obj, mat)
    bevel(obj, bevel_width, 3)
    smooth_weighted(obj)
    if parent:
        obj.parent = parent
    return obj


def door_profile(y0, y1, bottom, top, axle_y=None, arch_radius=0.90):
    """Return a door outline with a true concave wheel-arch clearance."""
    if axle_y is None:
        return [(y0, bottom), (y1, bottom), (y1, top), (y0, top)]
    half_span = math.sqrt(max(arch_radius * arch_radius - (top - 0.66) ** 2, 0.0))
    cut0 = max(y0, axle_y - half_span)
    cut1 = min(y1, axle_y + half_span)
    if cut1 - cut0 < 0.08:
        return [(y0, bottom), (y1, bottom), (y1, top), (y0, top)]
    points = [(y0, bottom), (cut0, bottom)]
    for step in range(13):
        angle = math.pi - math.pi * step / 12.0
        points.append((axle_y + math.cos(angle) * half_span, 0.66 + math.sin(angle) * half_span))
    points.extend(((cut1, bottom), (y1, bottom), (y1, top), (y0, top)))
    return points


def fender_side_profile(y0, y1, bottom, top, axle_y, wheel_z=0.66, arch_radius=0.90):
    """Closed side-panel outline with a concave circular wheel opening."""
    half_span = math.sqrt(max(arch_radius * arch_radius - (bottom - wheel_z) ** 2, 0.0))
    cut0 = axle_y - half_span
    cut1 = axle_y + half_span
    points = [(y0, bottom), (cut0, bottom)]
    for step in range(17):
        angle = math.pi - math.pi * step / 16.0
        points.append((axle_y + math.cos(angle) * half_span, wheel_z + math.sin(angle) * half_span))
    points.extend(((cut1, bottom), (y1, bottom), (y1, top), (y0, top)))
    return points


def fender_arch(name, side, axle_y, wheel_z, radius, mat, collection=None, parent=None):
    """Rounded half-arch in the Y/Z plane, replacing rectangular wheel boxes."""
    segments = 12
    inner_radius = radius - 0.075
    outer_radius = radius + 0.075
    x_inner = side * 1.14
    x_outer = side * 1.29
    vertices = []
    for index in range(segments + 1):
        angle = math.pi * index / segments
        cosine = math.cos(angle)
        sine = math.sin(angle)
        inner_y = axle_y - cosine * inner_radius
        outer_y = axle_y - cosine * outer_radius
        inner_z = wheel_z + sine * inner_radius
        outer_z = wheel_z + sine * outer_radius
        vertices.extend(((x_inner, inner_y, inner_z), (x_outer, inner_y, inner_z), (x_outer, outer_y, outer_z), (x_inner, outer_y, outer_z)))
    faces = []
    for index in range(segments):
        base = index * 4
        next_base = base + 4
        faces.extend((
            (base, next_base, next_base + 1, base + 1),
            (base + 1, next_base + 1, next_base + 2, base + 2),
            (base + 2, next_base + 2, next_base + 3, base + 3),
            (base + 3, next_base + 3, next_base, base),
        ))
    faces.append((0, 1, 2, 3))
    last = segments * 4
    faces.append((last + 3, last + 2, last + 1, last))
    mesh = bpy.data.meshes.new("%sMesh" % name)
    mesh.from_pydata(vertices, [], faces)
    mesh.update()
    bm = bmesh.new()
    bm.from_mesh(mesh)
    bmesh.ops.recalc_face_normals(bm, faces=list(bm.faces))
    bm.to_mesh(mesh)
    bm.free()
    obj = bpy.data.objects.new(name, mesh)
    (collection or BODY_COL).objects.link(obj)
    assign_material(obj, mat)
    bevel(obj, 0.022, 2)
    if parent:
        obj.parent = parent
    return obj


def cylinder(name, location, radius, depth, mat, rotation=(0, 0, 0), vertices=16, collection=None, parent=None):
    bpy.ops.mesh.primitive_cylinder_add(location=location, vertices=vertices, radius=radius, depth=depth)
    obj = bpy.context.object
    obj.name = name
    obj.rotation_euler = rotation
    assign_material(obj, mat)
    bevel(obj, 0.012, 1)
    move_to_collection(obj, collection or BODY_COL)
    if parent:
        obj.parent = parent
    return obj


def cut_wheel_openings(obj, axle_positions=(-2.30, 2.30), wheel_z=0.66, radius=0.78):
    """Subtract the full wheel volumes from a body volume."""
    if obj is None or obj.type != "MESH":
        return
    for axle_y in axle_positions:
        cutter = cylinder("__WheelOpeningCutter", (0.0, axle_y, wheel_z), radius, 4.0, DARK_MAT, (0.0, math.pi * 0.5, 0.0), 48, BODY_COL)
        modifier = obj.modifiers.new("WheelOpening", "BOOLEAN")
        modifier.operation = "DIFFERENCE"
        modifier.solver = "EXACT"
        modifier.object = cutter
        bpy.context.view_layer.objects.active = obj
        bpy.ops.object.modifier_apply(modifier=modifier.name)
        bpy.data.objects.remove(cutter, do_unlink=True)
    smooth_weighted(obj)

def torus(name, location, major, minor, mat, rotation=(0, 0, 0), collection=None, parent=None):
    bpy.ops.mesh.primitive_torus_add(location=location, major_radius=major, minor_radius=minor, major_segments=24, minor_segments=10)
    obj = bpy.context.object
    obj.name = name
    obj.rotation_euler = rotation
    assign_material(obj, mat)
    move_to_collection(obj, collection or WHEEL_COL)
    if parent:
        obj.parent = parent
    return obj

def join_meshes(objects, name):
    meshes = [obj for obj in objects if obj and obj.type == "MESH"]
    if not meshes:
        return None
    bpy.ops.object.select_all(action="DESELECT")
    for obj in meshes:
        obj.select_set(True)
    bpy.context.view_layer.objects.active = meshes[0]
    if len(meshes) > 1:
        bpy.ops.object.join()
    result = bpy.context.object
    result.name = name
    return result

def empty(name, location=(0, 0, 0), collection=None, parent=None):
    obj = bpy.data.objects.new(name, None)
    obj.empty_display_type = "PLAIN_AXES"
    obj.empty_display_size = 0.5
    obj.location = location
    (collection or BODY_COL).objects.link(obj)
    if parent:
        obj.parent = parent
    return obj

# -----------------------------------------------------------------------------
# Vehicle body. Forward is -Y. Ground is Z=0; wheel centres are Z=0.66.
# -----------------------------------------------------------------------------
def build_body(high=True):
    col = BODY_COL if high else LOD_COL
    root = empty("SUV_Root", collection=col)
    root["asset_role"] = "vehicle_body"
    root["forward_axis_blender"] = "-Y"
    root["unit"] = "metre"

    box("Chassis", (0, 0, 0.58), (1.92, 6.25, 0.38), DARK_MAT, 0.055, col, root)
    # The lower body is one continuous tub with real circular wheel wells.
    lower_tub = box("LowerBodyTub", (0, 0.05, 0.91), (2.32, 5.90, 0.46), BODY_MAT, 0.065, col, root)
    cut_wheel_openings(lower_tub, (-2.30, 2.30), 0.66, 0.78)
    for side in (-1, 1):
        box(f"Rocker_{side}", (side * 1.12, -0.05, 0.88), (0.20, 4.15, 0.22), BODY_MAT, 0.045, col, root)
    hood = prism_yz("RaisedHood", 0, 2.34, [(-3.02, 1.34), (-1.62, 1.36), (-1.48, 1.70), (-2.84, 1.60)], BODY_MAT, col, root)
    panel_yz("HoodPowerDome", 0, 1.52, [(-2.78, 1.57), (-1.68, 1.62), (-1.60, 1.76), (-2.68, 1.72)], ARMOR_MAT, col, root, 0.025)
    box("HoodFrontLip", (0, -2.98, 1.32), (2.20, 0.12, 0.28), ARMOR_MAT, 0.025, col, root)

    # Open-sided cabin: floor, roof and pillars form a shell around real door
    # apertures instead of a solid block behind the movable panels.
    box("CabinFloor", (0, 0.18, 1.06), (2.08, 3.34, 0.14), DARK_MAT, 0.025, col, root)
    prism_yz("Roof", 0, 2.38, [(-1.52, 2.64), (2.58, 2.64), (2.46, 2.82), (-1.38, 2.82)], ARMOR_MAT, col, root)
    box("RoofCrown", (0, 0.50, 2.845), (1.74, 3.46, 0.07), BODY_MAT, 0.03, col, root)
    for side in (-1, 1):
        box(f"CantRail_{side}", (side * 1.15, 0.46, 2.52), (0.12, 4.00, 0.20), BODY_MAT, 0.025, col, root)
        for y in (-1.72, -0.52, 0.58, 1.95):
            box(f"CabinPillar_{side}_{y}", (side * 1.15, y, 1.92), (0.11, 0.09, 1.72), BODY_MAT, 0.018, col, root)
    box("WindshieldHeader", (0, -1.48, 2.56), (2.32, 0.18, 0.18), BODY_MAT, 0.03, col, root)
    prism_yz("Cowl", 0, 2.18, [(-1.62, 1.55), (-1.45, 1.55), (-1.35, 2.05), (-1.52, 2.05)], BODY_MAT, col, root)
    for side in (-1, 1):
        beam(f"WindshieldPillar_{side}", (side * 1.12, -1.55, 1.68), (side * 1.12, -1.22, 2.66), 0.11, 0.11, BODY_MAT, col, root)
        beam(f"RearPillar_{side}", (side * 1.12, 2.36, 1.58), (side * 1.12, 2.12, 2.66), 0.12, 0.12, BODY_MAT, col, root)
    box("CargoFloor", (0, 2.05, 1.17), (2.05, 2.10, 0.06), DARK_MAT, 0.015, col, root)

    windshield = box("Windshield", (0, -1.52, 2.12), (1.98, 0.06, 1.02), GLASS_MAT, 0.01, col, root)
    windshield.rotation_euler.x = math.radians(-18)

    # Two passenger doors per side (long front, shorter rear) plus a FIXED rear
    # quarter panel with its own window. The fixed panel carries no handle,
    # seals or hinges, so the side reads as a two-door wagon, not three doors.
    door_layout = [
        (1, -1.55, -0.55, -1.05, 1.03, 1.86, None),
        (2, -0.50, 0.55, 0.025, 1.03, 1.86, None),
        (3, 0.62, 2.28, 1.45, 1.03, 1.86, None),
    ]
    for side in (-1, 1):
        suffix = "L" if side < 0 else "R"
        for index, y0, y1, center_y, bottom, top, axle_y in door_layout:
            is_fixed = index == 3
            profile = door_profile(y0, y1, bottom, top, axle_y, 0.90)
            door = panel_yz(f"Door_{index}_{suffix}", side * 1.205, 0.12, profile, BODY_MAT, col, root, 0.014)
            if not is_fixed:
                box(f"Door_{index}_{suffix}_Inset", (side * 0.068, 0.0, -0.08), (0.03, (y1-y0)*0.72, 0.40), ARMOR_MAT, 0.012, col, door)
                box(f"Door_{index}_{suffix}_Crease", (side * 0.070, 0.0, 0.20), (0.02, (y1-y0)*0.88, 0.045), CHROME_MAT, 0.006, col, door)
                box(f"Door_{index}_{suffix}_Beltline", (side * 0.055, 0.0, 0.39), (0.025, (y1-y0)*0.90, 0.04), CHROME_MAT, 0.006, col, door)
                box(f"Door_{index}_{suffix}_InnerTrim", (-side * 0.068, 0.0, -0.08), (0.025, (y1-y0)*0.80, 0.55), DARK_MAT, 0.012, col, door)
                box(f"Door_{index}_{suffix}_Sill", (0.0, 0.0, bottom - 1.45), (0.16, (y1-y0)*0.92, 0.07), DARK_MAT, 0.018, col, door)
            frame_height = 0.74
            frame_center = 0.74
            frame_mat = BODY_MAT if is_fixed else DARK_MAT
            box(f"Door_{index}_{suffix}_WindowFrameTop", (0.0, 0.0, frame_center + frame_height * 0.5), (0.085, (y1-y0)*0.94, 0.065), frame_mat, 0.012, col, door)
            for edge in (-1, 1):
                box(f"Door_{index}_{suffix}_WindowFrame_{edge}", (0.0, edge * (y1-y0) * 0.45, frame_center), (0.085, 0.065, frame_height), frame_mat, 0.012, col, door)
            window_name = {1: "Front", 2: "Rear", 3: "Cargo"}[index]
            box(f"{window_name}Window_{suffix}", (-side * 0.052, 0.0, frame_center), (0.04, (y1-y0)*0.86, frame_height*0.92), GLASS_MAT, 0.01, col, door)
            if not is_fixed:
                box(f"Handle_{index}_{suffix}", (side * 1.29, center_y + 0.24, 1.68), (0.075, 0.26, 0.07), CHROME_MAT, 0.014, col, root)
                for hinge_z in (1.28, 1.66):
                    box(f"Hinge_{index}_{suffix}_{hinge_z}", (side * 1.26, y0 + 0.03, hinge_z), (0.07, 0.09, 0.17), DARK_MAT, 0.010, col, root)
                # Fixed rubber seals frame each aperture and remain on the body when
                # the door opens, producing a real shut-line instead of a cut edge.
                for edge_y in (y0, y1):
                    box(f"DoorSeal_{index}_{suffix}_{edge_y}", (side * 1.275, edge_y, (bottom + top) * 0.5), (0.03, 0.04, top - bottom), DARK_MAT, 0.008, col, root)
                box(f"DoorSealTop_{index}_{suffix}", (side * 1.275, center_y, top), (0.03, y1 - y0, 0.04), DARK_MAT, 0.008, col, root)
        box(f"SideStep_{side}", (side * 1.29, 0.15, 0.47), (0.30, 3.38, 0.13), DARK_MAT, 0.025, col, root)
        for y in (-0.70, 0.85):
            box(f"StepBracket_{side}_{y}", (side * 1.17, y, 0.43), (0.20, 0.14, 0.36), DARK_MAT, 0.015, col, root)
        box(f"MirrorArm_{side}", (side * 1.36, -1.58, 2.17), (0.44, 0.10, 0.10), DARK_MAT, 0.012, col, root)
        box(f"Mirror_{side}", (side * 1.56, -1.56, 2.19), (0.18, 0.22, 0.34), DARK_MAT, 0.035, col, root)
        box(f"MirrorGlass_{side}", (side * 1.56, -1.435, 2.19), (0.14, 0.02, 0.27), CHROME_MAT, 0.008, col, root)

    # Solid side quarters cover the wheel wells; boolean-cut openings remove
    # the tyre volume without producing fragile, self-intersecting profiles.
    for side in (-1, 1):
        front = box(f"FrontFenderPanel_{side}", (side * 1.19, -2.34, 1.17), (0.16, 1.56, 0.90), BODY_MAT, 0.025, col, root)
        rear = box(f"RearQuarter_{side}", (side * 1.19, 2.24, 1.30), (0.16, 1.88, 1.16), BODY_MAT, 0.025, col, root)
        cut_wheel_openings(front, (-2.30,), 0.66, 0.78)
        cut_wheel_openings(rear, (2.30,), 0.66, 0.78)
    box("RearHeader", (0, 2.85, 2.60), (2.30, 0.68, 0.14), BODY_MAT, 0.03, col, root)
    box("RearSill", (0, 3.08, 1.30), (2.30, 0.20, 0.34), BODY_MAT, 0.03, col, root)
    for side in (-1, 1):
        box(f"RearCorner_{side}", (side * 1.13, 2.85, 2.25), (0.16, 0.70, 0.80), BODY_MAT, 0.025, col, root)

    # Slim arch lips finish the opening without looking like detached rings.
    # Mud flaps hang BEHIND each tyre (toward the rear), clear of the tread.
    for side in (-1, 1):
        for axle, y in (("F", -2.30), ("R", 2.30)):
            fender_arch(f"FenderArch_{axle}_{side}", side, y, 0.66, 0.82, ARMOR_MAT, col, root)
            flap_y = y + 0.78
            box(f"MudFlap_{axle}_{side}", (side * 1.32, flap_y, 0.42), (0.36, 0.05, 0.52), DARK_MAT, 0.015, col, root)

    # Simple interior volumes remain visible through the openings and glass.
    for side in (-1, 1):
        for row, y in enumerate((-0.78, 0.34)):
            box(f"SeatBase_{side}_{row}", (side * 0.55, y, 1.28), (0.60, 0.58, 0.18), SEAT_MAT, 0.06, col, root)
            box(f"SeatBack_{side}_{row}", (side * 0.55, y + 0.23, 1.65), (0.60, 0.18, 0.72), SEAT_MAT, 0.06, col, root)
            box(f"HeadRest_{side}_{row}", (side * 0.55, y + 0.25, 2.08), (0.38, 0.16, 0.22), SEAT_MAT, 0.045, col, root)
    box("CenterConsole", (0, -0.78, 1.42), (0.34, 0.85, 0.34), DARK_MAT, 0.04, col, root)
    prism_yz("Dashboard", 0, 1.92, [(-1.45, 1.35), (-1.10, 1.35), (-1.18, 1.78), (-1.42, 1.78)], DARK_MAT, col, root)
    box("DashboardTop", (0, -1.34, 1.78), (1.84, 0.30, 0.07), DARK_MAT, 0.02, col, root)
    cylinder("SteeringWheel", (-0.55, -1.05, 1.73), 0.22, 0.045, DARK_MAT, (math.pi / 2, 0, 0), 16, col, root)

    build_front(col, root, high)
    build_rear(col, root, high)
    build_roof_rig(col, root, high)
    return root

    obj.empty_display_size = 0.5
    obj.location = location
    (collection or BODY_COL).objects.link(obj)
    if parent:
        obj.parent = parent

def build_front(col, root, high):
    box("FrontBumper", (0, -3.02, 0.78), (2.66, 0.38, 0.44), DARK_MAT, 0.05, col, root)
    box("Splitter", (0, -3.13, 0.54), (2.30, 0.26, 0.09), DARK_MAT, 0.018, col, root)
    box("GrilleBack", (0, -2.82, 1.43), (1.54, 0.10, 0.86), DARK_MAT, 0.015, col, root)
    for x in (-0.60, -0.30, 0.0, 0.30, 0.60):
        box(f"GrilleV_{x}", (x, -2.89, 1.43), (0.07, 0.09, 0.78), CHROME_MAT, 0.008, col, root)
    for z in (1.10, 1.35, 1.60, 1.80):
        box(f"GrilleH_{z}", (0, -2.90, z), (1.42, 0.08, 0.07), CHROME_MAT, 0.008, col, root)
    for side in (-1, 1):
        box(f"HeadlightHousing_{side}", (side * 0.93, -2.84, 1.54), (0.40, 0.14, 0.76), CHROME_MAT, 0.018, col, root)
        box(f"HeadlightLens_{side}", (side * 0.93, -2.93, 1.56), (0.27, 0.035, 0.58), LIGHT_MAT, 0.012, col, root)
        box(f"TurnSignal_{side}", (side * 0.93, -2.94, 1.17), (0.29, 0.035, 0.11), AMBER_MAT, 0.008, col, root)
    box("WinchMount", (0, -3.21, 1.07), (0.68, 0.16, 0.22), CHROME_MAT, 0.02, col, root)
    cylinder("WinchDrum", (0, -3.28, 1.07), 0.17, 0.40, DARK_MAT, (math.pi / 2, 0, 0), 16, col, root)
    box("WinchHook", (0, -3.40, 0.93), (0.14, 0.18, 0.10), CHROME_MAT, 0.025, col, root)
    box("TowPoint", (0, -3.43, 0.74), (0.40, 0.12, 0.11), CHROME_MAT, 0.02, col, root)

def build_rear(col, root, high):
    box("RearBumper", (0, 3.16, 0.80), (2.56, 0.30, 0.40), DARK_MAT, 0.045, col, root)
    box("RearStepPad", (0, 3.18, 1.02), (1.70, 0.32, 0.06), DARK_MAT, 0.015, col, root)
    for side in (-1, 1):
        box(f"TailLightHousing_{side}", (side * 1.04, 3.13, 1.88), (0.22, 0.12, 0.72), DARK_MAT, 0.018, col, root)
        box(f"TailLightLensRed_{side}", (side * 1.04, 3.20, 2.04), (0.16, 0.04, 0.36), RED_MAT, 0.010, col, root)
        box(f"TailLightLensAmber_{side}", (side * 1.04, 3.20, 1.72), (0.16, 0.04, 0.16), AMBER_MAT, 0.010, col, root)
    door = box("Door_4", (0, 3.175, 2.00), (2.02, 0.07, 1.06), ARMOR_MAT, 0.02, col, root)
    box("TailgateWindowFrame", (0.0, 0.045, 0.28), (1.30, 0.03, 0.46), DARK_MAT, 0.010, col, door)
    box("TailgateWindow", (0.0, 0.065, 0.28), (1.22, 0.03, 0.38), GLASS_MAT, 0.008, col, door)
    box("TailgateHandle", (0.0, 0.06, -0.38), (0.34, 0.04, 0.06), CHROME_MAT, 0.010, col, door)
    box("TailgateInset", (0.0, 0.045, -0.18), (1.70, 0.025, 0.30), BODY_MAT, 0.010, col, door)
    box("TailgateHingeBar", (0.0, 0.02, 0.53), (1.90, 0.09, 0.07), DARK_MAT, 0.012, col, door)
    box("LicensePlateFrame", (-0.82, 3.315, 0.82), (0.60, 0.025, 0.22), DARK_MAT, 0.008, col, root)
    box("LicensePlate", (-0.82, 3.335, 0.82), (0.54, 0.03, 0.17), CHROME_MAT, 0.008, col, root)
    box("TowHitch", (0, 3.30, 0.52), (0.18, 0.34, 0.14), DARK_MAT, 0.015, col, root)
    cylinder("ExhaustPipe", (0.95, 3.02, 0.40), 0.055, 0.55, DARK_MAT, (math.pi / 2, 0, 0), 12, col, root)
    cylinder("ExhaustTip", (0.95, 3.34, 0.40), 0.068, 0.14, CHROME_MAT, (math.pi / 2, 0, 0), 12, col, root)
    if high:
        # The spare rides on the tailgate itself, so it swings up with the door.
        box("SpareCarrierArm_L", (-0.38, 0.12, -0.55), (0.08, 0.36, 0.08), DARK_MAT, 0.012, col, door)
        box("SpareCarrierArm_R", (0.38, 0.12, -0.55), (0.08, 0.36, 0.08), DARK_MAT, 0.012, col, door)
        cylinder("SpareMount", (0, 0.17, -0.35), 0.07, 0.32, DARK_MAT, (math.pi / 2, 0, 0), 12, col, door)
        cylinder("SpareTire", (0, 0.285, -0.35), 0.48, 0.26, DARK_MAT, (math.pi / 2, 0, 0), 20, col, door)
        cylinder("SpareHub", (0, 0.43, -0.35), 0.20, 0.045, CHROME_MAT, (math.pi / 2, 0, 0), 14, col, door)
        box("SpareLatch", (0, 0.455, -0.35), (0.16, 0.04, 0.07), CHROME_MAT, 0.010, col, door)

def build_roof_rig(col, root, high):
    box("RoofPlatform", (0, 0.42, 2.90), (1.70, 3.70, 0.05), DARK_MAT, 0.015, col, root)
    for side in (-1, 1):
        box(f"RoofRail_{side}", (side * 0.91, 0.42, 2.94), (0.11, 4.02, 0.12), CHROME_MAT, 0.018, col, root)
    for y in (-1.45, 0.42, 2.30):
        box(f"RoofCrossbar_{y}", (0, y, 2.95), (1.96, 0.10, 0.10), CHROME_MAT, 0.015, col, root)
    for x in (-0.68, 0.0, 0.68):
        cylinder(f"SpotlightHousing_{x}", (x, -1.30, 3.12), 0.16, 0.20, DARK_MAT, (math.pi / 2, 0, 0), 14, col, root)
        cylinder(f"SpotlightLens_{x}", (x, -1.42, 3.12), 0.12, 0.03, LIGHT_MAT, (math.pi / 2, 0, 0), 14, col, root)
    box("BeaconBase", (0.68, 1.52, 3.07), (0.34, 0.24, 0.08), DARK_MAT, 0.015, col, root)
    box("Beacon", (0.68, 1.52, 3.20), (0.20, 0.15, 0.18), AMBER_MAT, 0.035, col, root)
    for foot_x in (-0.91, 0.91):
        for foot_y in (-1.20, 2.00):
            box(f"RoofRailFoot_{foot_x}_{foot_y}", (foot_x, foot_y, 2.90), (0.16, 0.16, 0.12), DARK_MAT, 0.015, col, root)
    if high:
        cylinder("SnorkelLower", (1.30, -1.90, 1.70), 0.10, 1.10, DARK_MAT, (0, 0, 0), 12, col, root)
        cylinder("SnorkelElbow", (1.30, -1.99, 2.30), 0.10, 0.36, DARK_MAT, (math.radians(55), 0, 0), 12, col, root)
        cylinder("SnorkelUpper", (1.30, -2.08, 2.72), 0.10, 0.82, DARK_MAT, (0, 0, 0), 12, col, root)
        box("SnorkelHead", (1.30, -2.14, 3.16), (0.28, 0.34, 0.18), ARMOR_MAT, 0.035, col, root)
        box("SnorkelIntake", (1.30, -2.32, 3.16), (0.20, 0.04, 0.12), DARK_MAT, 0.008, col, root)
        box("SnorkelBracketLow", (1.24, -1.90, 1.45), (0.20, 0.11, 0.11), DARK_MAT, 0.010, col, root)
        box("SnorkelBracketHigh", (1.24, -2.00, 2.45), (0.20, 0.11, 0.11), DARK_MAT, 0.010, col, root)


# -----------------------------------------------------------------------------
# Wheel asset with centred pivot and X axle.
# -----------------------------------------------------------------------------
def build_wheel():
    root = empty("Wheel_Root", collection=WHEEL_COL)
    root["asset_role"] = "wheel"
    root["radius_m"] = 0.66
    root["tread_pattern"] = "staggered_mud_terrain"

    # The torus is rotated so its axle is X. Its visual outer radius stays
    # inside the 0.66 m physics radius; tread blocks reach the tread line.
    torus("TireCarcass", (0, 0, 0), 0.505, 0.145, TIRE_MAT, (0, math.pi / 2, 0), WHEEL_COL, root)

    # Thick sidewalls read as a separate, slightly dusty rubber band.
    sidewall_parts = []
    for side in (-1, 1):
        sidewall_parts.append(torus(f"Sidewall_{side}", (side * 0.125, 0, 0), 0.45, 0.028, SIDEWALL_MAT, (0, math.pi / 2, 0), WHEEL_COL, root))
    join_meshes(sidewall_parts, "SidewallBands")

    # Aggressive staggered mud-terrain tread: alternating centre blocks and
    # paired shoulder lugs. Blocks are joined by material to limit draw calls.
    centre_blocks = []
    shoulder_blocks = []
    block_count = 24
    for index in range(block_count):
        angle = math.tau * index / block_count
        stagger = math.pi / block_count if index % 2 else 0.0
        centre = box(
            f"TreadCentre_{index:02d}",
            (0, math.cos(angle) * 0.642, math.sin(angle) * 0.642),
            (0.22, 0.13, 0.09),
            TREAD_MAT,
            0.014,
            WHEEL_COL,
            root,
        )
        centre.rotation_euler.x = angle - math.pi / 2 + stagger
        centre_blocks.append(centre)

        for side in (-1, 1):
            shoulder_angle = angle + side * math.pi / block_count
            shoulder = box(
                f"TreadShoulder_{index:02d}_{side}",
                (side * 0.105, math.cos(shoulder_angle) * 0.605, math.sin(shoulder_angle) * 0.605),
                (0.15, 0.10, 0.075),
                TREAD_MAT,
                0.010,
                WHEEL_COL,
                root,
            )
            shoulder.rotation_euler.x = shoulder_angle - math.pi / 2
            shoulder_blocks.append(shoulder)
    join_meshes(centre_blocks, "TreadCentreBlocks")
    join_meshes(shoulder_blocks, "TreadShoulderBlocks")

    # Heavy steel rim with a recessed face, six spokes, hub cap and bolts.
    torus("RimBarrel", (0.02, 0, 0), 0.325, 0.032, RIM_MAT, (0, math.pi / 2, 0), WHEEL_COL, root)
    torus("RimLip", (0.155, 0, 0), 0.335, 0.035, RIM_MAT, (0, math.pi / 2, 0), WHEEL_COL, root)

    spokes = []
    for index in range(6):
        angle = math.tau * index / 6
        spoke = box(
            f"RimSpoke_{index}",
            (0.172, math.cos(angle) * 0.17, math.sin(angle) * 0.17),
            (0.062, 0.062, 0.27),
            RIM_MAT,
            0.012,
            WHEEL_COL,
            root,
        )
        spoke.rotation_euler.x = angle - math.pi / 2
        spokes.append(spoke)
    join_meshes(spokes, "RimSpokes")

    cylinder("Hub", (0.02, 0, 0), 0.115, 0.34, DARK_MAT, (0, math.pi / 2, 0), 14, WHEEL_COL, root)
    cylinder("HubCap", (0.205, 0, 0), 0.082, 0.035, CHROME_MAT, (0, math.pi / 2, 0), 14, WHEEL_COL, root)

    bolts = []
    for index in range(6):
        angle = math.tau * index / 6
        bolt = cylinder(
            f"RimBolt_{index}",
            (0.205, math.cos(angle) * 0.125, math.sin(angle) * 0.125),
            0.024,
            0.038,
            DARK_MAT,
            (0, math.pi / 2, 0),
            8,
            WHEEL_COL,
            root,
        )
        bolt.rotation_euler.x = -angle
        bolts.append(bolt)
    join_meshes(bolts, "RimBolts")
    return root

def studio():
    bpy.ops.mesh.primitive_plane_add(size=200, location=(0, 0, 0))
    ground = bpy.context.object
    ground.name = "Ground"
    assign_material(ground, material("StudioGround", (0.16, 0.18, 0.14), roughness=0.9))
    move_to_collection(ground, STUDIO_COL)
    world = bpy.data.worlds.new("StudioWorld")
    scene.world = world
    world.use_nodes = True
    world.node_tree.nodes["Background"].inputs[0].default_value = (0.42, 0.52, 0.62, 1)
    world.node_tree.nodes["Background"].inputs[1].default_value = 0.35
    sun_data = bpy.data.lights.new("KeySun", "SUN")
    sun_data.energy = 3.1
    sun_data.angle = math.radians(10)
    sun = bpy.data.objects.new("KeySun", sun_data)
    sun.rotation_euler = (math.radians(38), math.radians(-28), math.radians(-32))
    STUDIO_COL.objects.link(sun)
    fill_data = bpy.data.lights.new("FillArea", "AREA")
    fill_data.energy = 1400
    fill_data.size = 7
    fill = bpy.data.objects.new("FillArea", fill_data)
    fill.location = (4, 2, 6)
    fill.rotation_euler = (math.radians(35), 0, math.radians(150))
    STUDIO_COL.objects.link(fill)
    scene.render.engine = "CYCLES"
    scene.cycles.samples = ARGS.samples
    scene.cycles.use_denoising = True
    scene.render.resolution_x = ARGS.res
    scene.render.resolution_y = ARGS.res
    scene.render.image_settings.file_format = "PNG"
    scene.view_settings.look = "AgX - Medium High Contrast"

def camera(name, location, target):
    data = bpy.data.cameras.new(name)
    data.lens = 52
    obj = bpy.data.objects.new(name, data)
    obj.location = location
    direction = Vector(target) - obj.location
    obj.rotation_euler = direction.to_track_quat("-Z", "Y").to_euler()
    STUDIO_COL.objects.link(obj)
    return obj

def render_views():
    views = {
        "hero": ((-8.8, -9.4, 5.2), (0, 0.1, 1.35)),
        "front": ((0, -11.5, 3.4), (0, -0.3, 1.45)),
        "side": ((11.5, 0.2, 3.0), (0, 0.2, 1.35)),
        "rear": ((7.8, 9.6, 4.8), (0, 0.8, 1.35)),
    }
    for view in ARGS.views.split(","):
        view = view.strip()
        if view not in views:
            continue
        loc, target = views[view]
        cam = camera(f"Camera_{view}", loc, target)
        scene.camera = cam
        scene.render.filepath = os.path.join(RENDER_DIR, f"{ARGS.mode}_{view}.png")
        bpy.ops.render.render(write_still=True)

def select_collection(col):
    bpy.ops.object.select_all(action="DESELECT")
    for obj in col.objects:
        if obj.type == "MESH":
            obj.select_set(True)
    bpy.context.view_layer.objects.active = next((o for o in col.objects if o.type == "MESH"), None)

def export_glb(col, filename):
    select_collection(col)
    if col == LOD_COL:
        bpy.ops.object.join()
        decimate = bpy.context.object.modifiers.new("MobileDecimate", "DECIMATE")
        decimate.ratio = 0.35
        decimate.use_collapse_triangulate = True
        bpy.context.view_layer.objects.active = bpy.context.object
        bpy.ops.object.modifier_apply(modifier=decimate.name)
    # Modifiers are already applied in Blender. Keeping export_apply disabled
    # avoids baking object transforms into vertices while retaining the same
    # node transform, which would otherwise double every imported position.
    bpy.ops.export_scene.gltf(filepath=os.path.join(OUT_DIR, filename), export_format="GLB", use_selection=True, export_apply=False, export_yup=True)

def add_preview_wheels(wheel_root):
    """Duplicate the production wheel asset at the four axle positions."""
    for x in (-1.34, 1.34):
        for y in (-2.30, 2.30):
            preview_root = wheel_root.copy()
            preview_root.data = None
            preview_root.name = f"PreviewWheel_{x}_{y}".replace("-", "m").replace(".", "p")
            STUDIO_COL.objects.link(preview_root)
            preview_root.location = (x, y, 0.66)
            preview_root.rotation_euler = (0.0, 0.0, 0.0)
            for child in wheel_root.children:
                child_copy = child.copy()
                child_copy.data = child.data
                child_copy.parent = preview_root
                child_copy.matrix_parent_inverse = child.matrix_parent_inverse.copy()
                STUDIO_COL.objects.link(child_copy)

def main():
    # Only the high-detail body participates in preview renders. Building the
    # LOD afterwards prevents two coincident body shells from z-fighting.
    build_body(True)
    wheel_root = build_wheel()
    add_preview_wheels(wheel_root)
    studio()
    if not ARGS.skip_render:
        render_views()
    build_body(False)
    export_glb(BODY_COL, "offroad_suv_body_high.glb")
    export_glb(LOD_COL, "offroad_suv_body_lod.glb")
    export_glb(WHEEL_COL, "offroad_suv_wheel.glb")
    bpy.ops.wm.save_as_mainfile(filepath=os.path.join(SOURCE_DIR, "offroad_suv.blend"))
    print("DONE_OFFROAD_SUV", OUT_DIR)

if __name__ == "__main__":
    main()
