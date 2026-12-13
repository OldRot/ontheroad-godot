"""Procedural detailed trees for OT prototype, rendered as previews.

Run: blender -b --python tools/build_trees.py
Outputs tools/renders/tree_<species>.png (960px) plus tools/source_art/trees.blend.
Species: pine, oak, birch, maple (autumn). Trunks are tapered limb segments;
foliage is noise-displaced icosphere clusters with flat shading.
"""
import math
import os
import random
import sys

import bpy
from mathutils import Vector

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
RENDER_DIR = os.path.join(ROOT, "tools", "renders")
SOURCE_DIR = os.path.join(ROOT, "tools", "source_art")
os.makedirs(RENDER_DIR, exist_ok=True)
os.makedirs(SOURCE_DIR, exist_ok=True)


def material(name, color, roughness=0.95, metallic=0.0):
    mat = bpy.data.materials.new(name)
    mat.use_nodes = True
    bsdf = mat.node_tree.nodes.get("Principled BSDF")
    bsdf.inputs["Base Color"].default_value = (*color, 1.0)
    bsdf.inputs["Roughness"].default_value = roughness
    bsdf.inputs["Metallic"].default_value = metallic
    return mat


BARK = None
BARK_DARK = None
BIRCH_BARK = None
PINE_LEAF = None
OAK_LEAF = None
OAK_LEAF_LIGHT = None
BIRCH_LEAF = None
MAPLE_LEAF = None
MAPLE_LEAF_2 = None
GROUND_MAT = None
SPRUCE_LEAF = None
CYPRESS_LEAF = None
WILLOW_LEAF = None
BEECH_BARK = None
CHERRY_LEAF = None
CHERRY_LEAF_2 = None
PALM_LEAF = None


def setup_materials():
    global BARK, BARK_DARK, BIRCH_BARK, PINE_LEAF, OAK_LEAF, OAK_LEAF_LIGHT, BIRCH_LEAF, MAPLE_LEAF, MAPLE_LEAF_2, GROUND_MAT
    global SPRUCE_LEAF, CYPRESS_LEAF, WILLOW_LEAF, BEECH_BARK, CHERRY_LEAF, CHERRY_LEAF_2, PALM_LEAF
    BARK = material("Bark", (0.165, 0.115, 0.075), 0.95)
    BARK_DARK = material("BarkDark", (0.09, 0.065, 0.045), 0.95)
    BIRCH_BARK = material("BirchBark", (0.72, 0.70, 0.64), 0.8)
    PINE_LEAF = material("PineNeedles", (0.055, 0.14, 0.065), 1.0)
    OAK_LEAF = material("OakLeaf", (0.10, 0.22, 0.075), 1.0)
    OAK_LEAF_LIGHT = material("OakLeafLight", (0.17, 0.30, 0.11), 1.0)
    BIRCH_LEAF = material("BirchLeaf", (0.22, 0.38, 0.14), 1.0)
    MAPLE_LEAF = material("MapleRed", (0.42, 0.13, 0.04), 1.0)
    MAPLE_LEAF_2 = material("MapleAmber", (0.55, 0.26, 0.06), 1.0)
    GROUND_MAT = material("StudioGround", (0.16, 0.18, 0.13), 1.0)
    SPRUCE_LEAF = material("SpruceNeedles", (0.045, 0.11, 0.06), 1.0)
    CYPRESS_LEAF = material("CypressLeaf", (0.035, 0.09, 0.045), 1.0)
    WILLOW_LEAF = material("WillowLeaf", (0.20, 0.34, 0.12), 1.0)
    BEECH_BARK = material("BeechBark", (0.38, 0.36, 0.33), 0.85)
    CHERRY_LEAF = material("CherryBlossom", (0.62, 0.38, 0.44), 1.0)
    CHERRY_LEAF_2 = material("CherryLight", (0.72, 0.52, 0.58), 1.0)
    PALM_LEAF = material("PalmFrond", (0.09, 0.26, 0.10), 1.0)


def limb(name, start, end, radius_start, radius_end, mat):
    start_v = Vector(start)
    end_v = Vector(end)
    midpoint = (start_v + end_v) * 0.5
    length = (end_v - start_v).length
    bpy.ops.mesh.primitive_cone_add(vertices=10, radius1=radius_start, radius2=radius_end, depth=length, location=midpoint)
    obj = bpy.context.object
    obj.name = name
    direction = (end_v - start_v).normalized()
    obj.rotation_mode = "QUATERNION"
    obj.rotation_quaternion = direction.to_track_quat("Z", "Y")
    if mat:
        obj.data.materials.append(mat)
    return obj


def foliage_cluster(name, center, radius, scale_z, mat, seed):
    rng = random.Random(seed)
    bpy.ops.mesh.primitive_ico_sphere_add(subdivisions=2, radius=radius, location=center)
    obj = bpy.context.object
    obj.name = name
    obj.scale.z = scale_z
    for vertex in obj.data.vertices:
        direction = vertex.co.normalized()
        offset = (rng.random() - 0.5) * 2.0 * radius * 0.16
        vertex.co += direction * offset
    obj.data.update()
    for polygon in obj.data.polygons:
        polygon.use_smooth = False
    if mat:
        obj.data.materials.append(mat)
    return obj


def trunk_chain(name, points, radius_start, radius_end, mat):
    segments = len(points) - 1
    for index in range(segments):
        t0 = index / segments
        t1 = (index + 1) / segments
        limb(
            f"{name}_{index}",
            points[index],
            points[index + 1],
            radius_start * (1.0 - t0) + radius_end * t0,
            radius_start * (1.0 - t1) + radius_end * t1,
            mat,
        )


def build_pine():
    trunk_chain("PineTrunk", [(0, 0, 0), (0.06, -0.04, 1.8), (0.16, -0.10, 3.6), (0.28, -0.16, 5.4), (0.34, -0.20, 6.4)], 0.24, 0.07, BARK_DARK)
    rng = random.Random(11)
    for level, (height, reach, pad_radius) in enumerate([(2.5, 1.7, 1.05), (3.4, 1.45, 0.95), (4.3, 1.2, 0.85), (5.2, 0.95, 0.72), (6.0, 0.65, 0.55)]):
        base = Vector((min(0.06 + height * 0.045, 0.34), -height * 0.03, height))
        for branch in range(5):
            angle = math.tau * branch / 5.0 + level * 0.5 + rng.uniform(-0.15, 0.15)
            end = base + Vector((math.cos(angle) * reach, math.sin(angle) * reach, 0.35))
            limb(f"PineBranch_{level}_{branch}", base, end, 0.055, 0.025, BARK_DARK)
            foliage_cluster(f"PinePad_{level}_{branch}", end + Vector((0, 0, 0.18)), pad_radius, 0.42, PINE_LEAF, 100 + level * 10 + branch)
        foliage_cluster(f"PineCrownPad_{level}", base + Vector((0, 0, 0.45)), pad_radius * 0.8, 0.45, PINE_LEAF, 200 + level)


def build_oak():
    trunk_chain("OakTrunk", [(0, 0, 0), (0.05, 0.02, 1.4), (0.10, -0.03, 2.6)], 0.40, 0.22, BARK)

    canopy_points = [
        Vector((-1.7, -0.6, 4.4)), Vector((1.6, -0.8, 4.6)), Vector((-1.2, 1.3, 4.8)),
        Vector((1.4, 1.2, 5.0)), Vector((0.0, 0.0, 5.6)), Vector((-0.3, -1.5, 5.0)), Vector((0.4, 0.6, 4.2)),
    ]
    for index, point in enumerate(canopy_points):
        limb(f"OakLimb_{index}", (0.10, -0.03, 2.6), point, 0.13, 0.05, BARK)
    rng = random.Random(22)
    for index, point in enumerate(canopy_points):
        mat = OAK_LEAF if index % 2 == 0 else OAK_LEAF_LIGHT
        foliage_cluster(f"OakCanopy_{index}", point + Vector((rng.uniform(-0.2, 0.2), rng.uniform(-0.2, 0.2), 0.25)), rng.uniform(1.05, 1.5), 0.82, mat, 300 + index * 7)


def build_birch():
    trunk_chain("BirchTrunk", [(0, 0, 0), (-0.08, 0.03, 2.2), (-0.16, 0.05, 4.4), (-0.20, 0.06, 6.2)], 0.15, 0.05, BIRCH_BARK)
    for index, height in enumerate((0.7, 1.5, 2.3, 3.1, 3.9, 4.7, 5.4)):
        t = height / 6.2
        x = -0.20 * t
        limb(f"BirchBand_{index}", (x, 0.05 * t, height), (x, 0.05 * t, height + 0.055), 0.152 - t * 0.09, 0.152 - t * 0.09, BARK_DARK)
    rng = random.Random(33)
    for level, (height, reach) in enumerate([(3.4, 1.15), (4.3, 1.0), (5.2, 0.8), (5.9, 0.55)]):
        base = Vector((-0.20 * (height / 6.2), 0.05 * (height / 6.2), height))
        for branch in range(4):
            angle = math.tau * branch / 4.0 + level * 0.7
            end = base + Vector((math.cos(angle) * reach, math.sin(angle) * reach, 0.55))
            limb(f"BirchBranch_{level}_{branch}", base, end, 0.035, 0.015, BIRCH_BARK)
            droop = end + Vector((math.cos(angle) * 0.35, math.sin(angle) * 0.35, -0.45))
            foliage_cluster(f"BirchLeaf_{level}_{branch}", droop, 0.62, 0.75, BIRCH_LEAF, 400 + level * 10 + branch)
    foliage_cluster("BirchTop", (-0.20, 0.06, 6.35), 0.55, 0.9, BIRCH_LEAF, 499)


def build_maple():
    trunk_chain("MapleTrunk", [(0, 0, 0), (-0.04, 0.02, 1.3), (-0.06, 0.0, 2.4)], 0.30, 0.16, BARK)
    canopy_points = [
        Vector((-1.5, -0.5, 3.9)), Vector((1.4, -0.6, 4.1)), Vector((-1.1, 1.1, 4.3)),
        Vector((1.2, 1.0, 4.5)), Vector((0.0, 0.1, 5.1)), Vector((-0.2, -1.3, 4.4)),
    ]
    for index, point in enumerate(canopy_points):
        limb(f"MapleLimb_{index}", (-0.06, 0.0, 2.4), point, 0.09, 0.035, BARK)
    rng = random.Random(44)
    for index, point in enumerate(canopy_points):
        mat = MAPLE_LEAF if index % 2 == 0 else MAPLE_LEAF_2
        foliage_cluster(f"MapleCanopy_{index}", point + Vector((rng.uniform(-0.15, 0.15), rng.uniform(-0.15, 0.15), 0.2)), rng.uniform(0.95, 1.3), 0.85, mat, 500 + index * 9)


def build_spruce():
    trunk_chain("SpruceTrunk", [(0, 0, 0), (0.04, -0.02, 2.4), (0.08, -0.04, 4.8), (0.10, -0.05, 7.2)], 0.20, 0.05, BARK_DARK)
    rng = random.Random(55)
    for level, (height, reach, pad_radius) in enumerate([(2.2, 1.55, 0.95), (3.2, 1.35, 0.88), (4.2, 1.12, 0.78), (5.2, 0.88, 0.66), (6.2, 0.6, 0.5)]):
        base = Vector((min(0.04 + height * 0.012, 0.10), -height * 0.008, height))
        for branch in range(5):
            angle = math.tau * branch / 5.0 + level * 0.6
            end = base + Vector((math.cos(angle) * reach, math.sin(angle) * reach, 0.3))
            limb(f"SpruceBranch_{level}_{branch}", base, end, 0.045, 0.02, BARK_DARK)
            foliage_cluster(f"SprucePad_{level}_{branch}", end + Vector((0, 0, 0.15)), pad_radius, 0.38, SPRUCE_LEAF, 600 + level * 10 + branch)
        foliage_cluster(f"SpruceCrown_{level}", base + Vector((0, 0, 0.4)), pad_radius * 0.75, 0.4, SPRUCE_LEAF, 650 + level)


def build_cypress():
    trunk_chain("CypressTrunk", [(0, 0, 0), (0.03, 0, 2.0), (0.05, 0, 4.2), (0.06, 0, 5.8)], 0.13, 0.04, BARK_DARK)
    foliage_cluster("CypressLow", (0.03, 0, 2.0), 0.72, 1.9, CYPRESS_LEAF, 701)
    foliage_cluster("CypressMid", (0.05, 0, 3.6), 0.88, 2.0, CYPRESS_LEAF, 702)
    foliage_cluster("CypressHigh", (0.06, 0, 5.1), 0.66, 1.9, CYPRESS_LEAF, 703)
    foliage_cluster("CypressTop", (0.06, 0, 6.1), 0.4, 1.6, CYPRESS_LEAF, 704)


def build_poplar():
    trunk_chain("PoplarTrunk", [(0, 0, 0), (-0.05, 0.02, 2.6), (-0.10, 0.03, 5.2), (-0.12, 0.04, 7.4)], 0.17, 0.05, BARK)
    rng = random.Random(77)
    for index, height in enumerate((3.6, 4.6, 5.6, 6.5, 7.2)):
        offset = Vector((rng.uniform(-0.3, 0.3), rng.uniform(-0.3, 0.3), height))
        foliage_cluster(f"PoplarCrown_{index}", offset, rng.uniform(0.6, 0.85), 1.85, BIRCH_LEAF, 800 + index * 13)


def build_willow():
    trunk_chain("WillowTrunk", [(0, 0, 0), (0.08, 0.02, 1.3), (0.14, 0.03, 2.3)], 0.28, 0.16, BARK)
    branch_ends = [
        Vector((-2.1, -0.8, 3.2)), Vector((2.0, -1.0, 3.1)), Vector((-1.4, 1.6, 3.4)),
        Vector((1.5, 1.5, 3.3)), Vector((0.2, -2.0, 3.0)), Vector((-0.4, 0.2, 4.2)),
    ]
    for index, end in enumerate(branch_ends):
        limb(f"WillowLimb_{index}", (0.14, 0.03, 2.3), end, 0.09, 0.03, BARK)
        out_dir = Vector((end.x, end.y, 0.0)).normalized()
        foliage_cluster(f"WillowLeafA_{index}", end + out_dir * 0.3 + Vector((0, 0, 0.05)), 0.58, 1.5, WILLOW_LEAF, 900 + index * 17)
        foliage_cluster(f"WillowLeafB_{index}", end + out_dir * 0.62 + Vector((0, 0, -0.55)), 0.5, 1.7, WILLOW_LEAF, 950 + index * 19)
    foliage_cluster("WillowTop", (0.14, 0.03, 4.15), 0.85, 1.2, WILLOW_LEAF, 990)


def build_linden():
    trunk_chain("LindenTrunk", [(0, 0, 0), (0.04, 0, 1.5), (0.07, -0.02, 2.7)], 0.26, 0.13, BARK)
    points = [Vector((-1.4, -0.5, 3.8)), Vector((1.3, -0.6, 4.0)), Vector((-1.0, 1.0, 4.2)), Vector((1.1, 0.9, 4.4)), Vector((0, 0, 5.0))]
    for index, point in enumerate(points):
        limb(f"LindenLimb_{index}", (0.07, -0.02, 2.7), point, 0.08, 0.03, BARK)
        foliage_cluster(f"LindenCanopy_{index}", point + Vector((0, 0, 0.3)), 1.05, 0.95, OAK_LEAF_LIGHT if index % 2 else OAK_LEAF, 1000 + index * 17)


def build_beech():
    trunk_chain("BeechTrunk", [(0, 0, 0), (0.03, 0, 2.4), (0.06, -0.02, 4.8)], 0.22, 0.10, BEECH_BARK)
    points = [Vector((-1.3, -0.4, 5.2)), Vector((1.2, -0.5, 5.4)), Vector((-0.9, 1.0, 5.8)), Vector((1.0, 0.9, 6.0)), Vector((0, 0, 6.6))]
    for index, point in enumerate(points):
        limb(f"BeechLimb_{index}", (0.06, -0.02, 4.8), point, 0.07, 0.025, BEECH_BARK)
        foliage_cluster(f"BeechCanopy_{index}", point + Vector((0, 0, 0.35)), 1.15, 1.15, OAK_LEAF, 1100 + index * 19)


def build_elm():
    trunk_chain("ElmTrunk", [(0, 0, 0), (0.03, 0, 1.1), (0.05, 0, 2.0)], 0.30, 0.17, BARK)
    points = [Vector((-1.6, -0.7, 4.9)), Vector((1.5, -0.8, 5.0)), Vector((-1.2, 1.1, 5.2)), Vector((1.3, 1.0, 5.3)), Vector((0, 0, 5.9))]
    for index, point in enumerate(points):
        limb(f"ElmLimb_{index}", (0.05, 0, 2.0), point, 0.10, 0.03, BARK)
        foliage_cluster(f"ElmCanopy_{index}", point + Vector((0, 0, 0.25)), 1.1, 1.05, OAK_LEAF_LIGHT if index % 2 else OAK_LEAF, 1200 + index * 23)


def build_chestnut():
    trunk_chain("ChestnutTrunk", [(0, 0, 0), (0.06, 0.02, 1.4), (0.10, 0.02, 2.4)], 0.36, 0.20, BARK)
    points = [
        Vector((-2.1, -0.6, 3.9)), Vector((2.0, -0.7, 4.1)), Vector((-1.7, 1.3, 4.3)),
        Vector((1.8, 1.2, 4.5)), Vector((0, 0, 5.2)), Vector((-0.4, -1.6, 4.4)),
    ]
    for index, point in enumerate(points):
        limb(f"ChestnutLimb_{index}", (0.10, 0.02, 2.4), point, 0.11, 0.04, BARK)
        foliage_cluster(f"ChestnutCanopy_{index}", point + Vector((0, 0, 0.3)), 1.45, 0.62, OAK_LEAF, 1300 + index * 29)


def build_palm():
    trunk_chain("PalmTrunk", [(0, 0, 0), (0.25, 0.05, 2.0), (0.65, 0.08, 4.0), (1.05, 0.10, 5.6)], 0.20, 0.11, BARK)
    top = Vector((1.05, 0.10, 5.6))
    for index in range(9):
        angle = math.tau * index / 9.0 + 0.3
        direction = Vector((math.cos(angle), math.sin(angle), 0.15)).normalized()
        end = top + direction * 1.85 + Vector((0, 0, -0.95))
        limb(f"PalmRib_{index}", top, end, 0.035, 0.01, PALM_LEAF)
        frond = foliage_cluster(f"PalmFrond_{index}", top + direction * 1.3 + Vector((0, 0, -0.55)), 1.0, 0.5, PALM_LEAF, 1400 + index * 31)
        frond.scale = (2.1, 0.55, 0.4)
        frond.rotation_mode = "QUATERNION"
        frond.rotation_quaternion = direction.to_track_quat("X", "Z")


def build_cherry():
    trunk_chain("CherryTrunk", [(0, 0, 0), (-0.04, 0.02, 1.2), (-0.07, 0.0, 2.2)], 0.24, 0.13, BARK_DARK)
    points = [Vector((-1.3, -0.5, 3.6)), Vector((1.2, -0.6, 3.8)), Vector((-1.0, 1.0, 4.0)), Vector((1.1, 0.9, 4.2)), Vector((0, 0, 4.7))]
    for index, point in enumerate(points):
        limb(f"CherryLimb_{index}", (-0.07, 0.0, 2.2), point, 0.08, 0.03, BARK_DARK)
        mat = CHERRY_LEAF if index % 2 == 0 else CHERRY_LEAF_2
        foliage_cluster(f"CherryCanopy_{index}", point + Vector((0, 0, 0.3)), 1.0, 0.9, mat, 1500 + index * 37)


def clear_scene():
    bpy.ops.object.select_all(action="SELECT")
    bpy.ops.object.delete(use_global=False)


def setup_studio():
    bpy.ops.mesh.primitive_circle_add(vertices=48, radius=7.0, fill_type="NGON", location=(0, 0, -0.02))
    ground = bpy.context.object
    ground.name = "StudioGround"
    ground.data.materials.append(GROUND_MAT)
    bpy.ops.object.light_add(type="SUN", location=(6, -4, 9))
    sun = bpy.context.object
    sun.data.energy = 3.2
    sun.data.angle = math.radians(8)
    sun.rotation_euler = (math.radians(52), 0, math.radians(35))
    bpy.ops.object.light_add(type="SUN", location=(-6, 4, 5))
    fill = bpy.context.object
    fill.data.energy = 0.9
    fill.data.color = (0.75, 0.85, 1.0)
    fill.rotation_euler = (math.radians(65), 0, math.radians(-120))
    world = bpy.context.scene.world
    world.use_nodes = True
    background = world.node_tree.nodes.get("Background")
    background.inputs[0].default_value = (0.45, 0.55, 0.72, 1.0)
    background.inputs[1].default_value = 0.7
    bpy.ops.object.camera_add(location=(8.5, -9.5, 4.2))
    camera = bpy.context.object
    direction = Vector((0, 0, 3.0)) - camera.location
    camera.rotation_mode = "QUATERNION"
    camera.rotation_quaternion = direction.to_track_quat("-Z", "Y")
    camera.data.lens = 52
    bpy.context.scene.camera = camera


def join_by_material():
    groups = {}
    for obj in list(bpy.context.scene.objects):
        if obj.type != "MESH" or obj.name == "StudioGround":
            continue
        mat_name = obj.data.materials[0].name if obj.data.materials else "None"
        groups.setdefault(mat_name, []).append(obj)
    for objects in groups.values():
        if len(objects) < 2:
            continue
        bpy.ops.object.select_all(action="DESELECT")
        for obj in objects:
            obj.select_set(True)
        bpy.context.view_layer.objects.active = objects[0]
        bpy.ops.object.join()


def export_tree(name):
    trees_dir = os.path.join(ROOT, "assets", "trees")
    os.makedirs(trees_dir, exist_ok=True)
    bpy.ops.object.select_all(action="DESELECT")
    for obj in bpy.context.scene.objects:
        if obj.type == "MESH" and obj.name != "StudioGround":
            obj.select_set(True)
    bpy.ops.export_scene.gltf(filepath=os.path.join(trees_dir, f"tree_{name}.glb"), export_format="GLB", use_selection=True, export_apply=False, export_yup=True)


def main():
    scene = bpy.context.scene
    scene.render.engine = "CYCLES"
    scene.cycles.samples = 24
    scene.cycles.use_denoising = True
    scene.render.resolution_x = 960
    scene.render.resolution_y = 960
    setup_materials()
    builders = {
        "pine": build_pine,
        "oak": build_oak,
        "birch": build_birch,
        "maple": build_maple,
        "spruce": build_spruce,
        "cypress": build_cypress,
        "poplar": build_poplar,
        "willow": build_willow,
        "linden": build_linden,
        "beech": build_beech,
        "elm": build_elm,
        "chestnut": build_chestnut,
        "palm": build_palm,
        "cherry": build_cherry,
    }
    skip_render = "--skip-render" in "".join(sys.argv)
    if "--only" in sys.argv:
        only_names = sys.argv[sys.argv.index("--only") + 1].split(",")
        builders = {name: builder for name, builder in builders.items() if name in only_names}
    for name, builder in builders.items():
        clear_scene()
        setup_studio()
        builder()
        join_by_material()
        export_tree(name)
        if not skip_render:
            scene.render.filepath = os.path.join(RENDER_DIR, f"tree_{name}.png")
            bpy.ops.render.render(write_still=True)
        print("RENDERED", name)
    bpy.ops.wm.save_as_mainfile(filepath=os.path.join(SOURCE_DIR, "trees.blend"))
    print("DONE_TREES")


if __name__ == "__main__":
    main()
