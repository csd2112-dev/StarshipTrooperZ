"""Render transparent game sprites of the ACV Meridian from starship_frontier_ship.blend.

Run:  blender -b assets/ship/starship_frontier_ship.blend -P blender/render_game_sprites.py
Outputs into starship_frontier/assets/images/ship_*.png
"""
import bpy, math
from mathutils import Vector
from pathlib import Path

ROOT = Path(bpy.data.filepath).resolve().parents[2]
OUT = ROOT / "starship_frontier" / "assets" / "images"
OUT.mkdir(parents=True, exist_ok=True)
scene = bpy.context.scene

meshes = [o for o in scene.objects if o.type == 'MESH' and not o.hide_render]
lo = Vector((1e9, 1e9, 1e9)); hi = Vector((-1e9, -1e9, -1e9))
for o in meshes:
    for c in o.bound_box:
        w = o.matrix_world @ Vector(c)
        lo = Vector(map(min, lo, w)); hi = Vector(map(max, hi, w))
center = (lo + hi) / 2; size = hi - lo
print("BOUNDS", tuple(lo), tuple(hi), "MESHES", len(meshes))

scene.render.film_transparent = True
scene.render.image_settings.file_format = 'PNG'
scene.render.image_settings.color_mode = 'RGBA'
scene.render.resolution_percentage = 100

def look_at(obj, target):
    d = Vector(target) - obj.location
    obj.rotation_euler = d.to_track_quat('-Z', 'Y').to_euler()

def render(name, cam, w, h):
    scene.camera = cam
    scene.render.resolution_x = w; scene.render.resolution_y = h
    scene.render.filepath = str(OUT / name)
    bpy.ops.render.render(write_still=True)
    print("WROTE", OUT / name)

# Top-down orthographic sprite: ship nose must point to +X in the image (map heading 0 = east).
bpy.ops.object.camera_add(location=(center.x, center.y, hi.z + 20))
top = bpy.context.object; top.name = "Sprite top camera"
top.data.type = 'ORTHO'
top.data.ortho_scale = max(size.x, size.y) * 1.08
top.rotation_euler = (0, 0, 0)
render("ship_top.png", top, 512, 512)

# Hero 3/4 view, transparent.
hero = next((o for o in scene.objects if o.type == 'CAMERA' and o.name.startswith('Hero')), None)
if hero is None:
    bpy.ops.object.camera_add(location=(14.5, -18.5, 7.5)); hero = bpy.context.object; hero.data.lens = 52
    look_at(hero, (0, 0, 0))
render("ship_hero.png", hero, 1600, 1000)

# Side profile for the ship status screen.
bpy.ops.object.camera_add(location=(center.x, lo.y - 40, center.z))
side = bpy.context.object; side.data.type = 'ORTHO'; side.data.ortho_scale = max(size.x, size.z) * 1.1
look_at(side, center)
render("ship_side.png", side, 1400, 600)
