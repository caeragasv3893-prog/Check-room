import bpy
import bmesh
import math
import sys
from pathlib import Path
from mathutils import Matrix, Vector

root_dir = Path(__file__).resolve().parent.parent
output = root_dir / 'Assets' / 'Models' / 'Lewis.glb'
scene_path = root_dir / 'player.tscn'
if not scene_path.exists():
    raise RuntimeError('Extrai o ZIP para a raiz do CheckRoom (junto ao player.tscn).')

# Pick the visible, skinned character instead of the custom controller widgets.
meshes = []
for obj in bpy.context.scene.objects:
    if obj.type != 'MESH' or obj.name.startswith('WGT-') or not len(obj.data.vertices):
        continue
    for mod in obj.modifiers:
        if mod.type == 'ARMATURE' and mod.object and mod.object.type == 'ARMATURE':
            if mod.object.data.bones.get('head') and mod.object.data.bones.get('thigh_l'):
                meshes.append((obj, mod.object))
                break
if not meshes:
    raise RuntimeError('Nao encontrei a malha com o rig Lewis.')
visible = [item for item in meshes if item[0].visible_get()]
primary, armature = max(visible or meshes, key=lambda item: len(item[0].data.vertices))
print('LEWIS:', primary.name, armature.name)
# The file has alternative copies of the suit; export the principal skinned mesh only.
armature.data.pose_position = 'REST'
armature.animation_data_clear()
primary.animation_data_clear()
bpy.context.view_layer.update()
coords = [primary.matrix_world @ v.co for v in primary.data.vertices]
foot = armature.data.bones.get('foot_l')
ball = armature.data.bones.get('ball_l')
forward = armature.matrix_world.to_3x3() @ (ball.head_local - foot.head_local) if foot and ball else Vector((0,-1,0))
forward.z = 0
if forward.length < 0.001:
    forward = Vector((0,-1,0))
rotation = Matrix.Rotation(math.pi/2 - math.atan2(forward.y, forward.x), 4, 'Z')
rotated = [rotation @ v for v in coords]
lo = min(v.z for v in rotated)
hi = max(v.z for v in rotated)
if hi-lo < 0.001:
    raise RuntimeError('Altura invalida da malha.')
scale = 1.80 / (hi-lo)
pelvis = armature.data.bones.get('pelvis')
center = rotation @ (armature.matrix_world @ pelvis.head_local) if pelvis else sum(rotated, Vector()) / len(rotated)
normalization = Matrix.Translation(Vector((-center.x*scale, -center.y*scale, -lo*scale))) @ Matrix.Scale(scale, 4) @ rotation

# Split helmet/head faces into a separate skinned mesh; the Godot script makes it shadow-only.
weights = []
head_ids = {g.index for g in primary.vertex_groups if g.name.lower() == 'head' or g.name.lower().startswith(('head_', 'helmet'))}
for v in primary.data.vertices:
    weights.append(sum(g.weight for g in v.groups if g.group in head_ids))
head_faces = {p.index for p in primary.data.polygons if sum(weights[i] for i in p.vertices)/len(p.vertices) >= 0.42}
if not head_faces or len(head_faces) == len(primary.data.polygons):
    raise RuntimeError('Nao consegui separar o capacete de forma segura; nao foi alterada a cena Godot.')

def recortar(obj, keep_head):
    bm = bmesh.new()
    bm.from_mesh(obj.data)
    bm.faces.ensure_lookup_table()
    remove = [f for f in bm.faces if (f.index in head_faces) != keep_head]
    bmesh.ops.delete(bm, geom=remove, context='FACES_ONLY')
    loose = [v for v in bm.verts if not v.link_faces]
    if loose:
        bmesh.ops.delete(bm, geom=loose, context='VERTS')
    bm.to_mesh(obj.data)
    bm.free()
    obj.data.update()

head = primary.copy()
head.data = primary.data.copy()
bpy.context.scene.collection.objects.link(head)
head.matrix_world = primary.matrix_world.copy()
head.name = 'LEWIS_HEAD_SHADOW'
head.data.name = 'LEWIS_HEAD_SHADOW'
primary.data = primary.data.copy()
primary.name = 'LEWIS_BODY'
primary.data.name = 'LEWIS_BODY'
recortar(head, True)
recortar(primary, False)

# Put the rig and both skinned parts beneath a clean, normalized export root.
anchor = bpy.data.objects.new('LewisRoot', None)
bpy.context.scene.collection.objects.link(anchor)
anchor.matrix_world = Matrix.Identity(4)
for obj in [armature, primary, head]:
    mat = obj.matrix_world.copy()
    obj.parent = anchor if obj == armature else armature
    obj.matrix_world = mat
    obj.hide_set(False)
    obj.hide_viewport = False
    obj.hide_render = False
anchor.matrix_world = normalization
bpy.context.view_layer.update()
for obj in bpy.context.view_layer.objects:
    obj.select_set(False)
for obj in [anchor, armature, primary, head]:
    obj.select_set(True)
bpy.context.view_layer.objects.active = armature
output.parent.mkdir(parents=True, exist_ok=True)
bpy.ops.export_scene.gltf(filepath=str(output), export_format='GLB', use_selection=True,
                         export_animations=False, export_skins=True, export_yup=True)
if not output.is_file() or output.stat().st_size < 1000:
    raise RuntimeError('A exportacao GLB falhou.')

# Only edit the player's scene after a successful conversion. Keep an exact backup.
text = scene_path.read_text(encoding='utf-8-sig')
if 'res://Assets/Models/lewis_player.gd' not in text:
    import re
    backup = scene_path.with_suffix('.tscn.lewis-backup')
    if not backup.exists():
        backup.write_bytes(scene_path.read_bytes())
    text = re.sub(r'load_steps=(\d+)', lambda m: 'load_steps='+str(int(m.group(1))+1), text, count=1)
    first = re.search(r'^\[ext_resource ', text, re.M)
    if not first:
        raise RuntimeError('player.tscn sem recursos externos; GLB exportado, cena nao alterada.')
    text = text[:first.start()] + '[ext_resource type="Script" path="res://Assets/Models/lewis_player.gd" id="lewis_player_script"]\n\n' + text[first.start():]
    text = text.rstrip() + '\n\n[node name="ModeloLewis" type="Node3D" parent="."]\nscript = ExtResource("lewis_player_script")\n'
    scene_path.write_text(text, encoding='utf-8')
print('LEWIS_OK: GLB exportado e cena atualizada. Abre o Godot e aguarda a importacao.')
