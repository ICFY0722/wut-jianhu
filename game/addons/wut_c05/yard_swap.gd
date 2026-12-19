extends RefCounted
## C05 appearance trial only. One slot's mesh is replaced, not its actor,
## skeleton, skin binds, route, pose solver, palette or controls.
const OLD := "res://addons/wut_crowd_c02/ball.glb"
const OLD_SHA := "52cf33fe094fe83c3fd95ef2406d65a4ec766e20ef8d21bb46c958ad1214fac2"
const MODEL_SHA := "5edbfc10881e049964c5c1964257ad08393a2edcf56d1658abd306c9d47103cc"
const ROUTE_SHA := "445da37704d65736ab62b0d39a508ff6fdadf99fd52445481e6f952cbf5ae46e"
const SLOT := 3
const SURFACES := ["skin","eyes","hair","cloth","accent"]

static func _mesh(host:Node3D,sk:Skeleton3D) -> MeshInstance3D:
    # Do not touch the route's contact patch. Only the original skin-bound
    # MeshInstance in the exact scene reaches this path.
    var found:Array[MeshInstance3D]=[]
    for m:MeshInstance3D in host.find_children("*","MeshInstance3D",true,false):
        if m.skin and m.get_node_or_null(m.skeleton)==sk:
            found.append(m)
    return found[0] if found.size()==1 else null

static func try_preview(crowd_node,model_path:String,enabled:bool) -> Dictionary:
    if not enabled or not crowd_node.varied_active or crowd_node.crowd.size()!=128:
        return {"changed":false,"reason":"off"}
    var w=crowd_node.crowd[SLOT]
    if w.cast_override!=null or w.root.scene_file_path!=OLD:
        return {"changed":false,"reason":"not original ball slot"}
    if FileAccess.get_sha256(OLD)!=OLD_SHA or FileAccess.get_sha256("res://world/walkers.json")!=ROUTE_SHA:
        return {"changed":false,"reason":"source mismatch"}
    if not FileAccess.file_exists(model_path) or FileAccess.get_sha256(model_path)!=MODEL_SHA:
        return {"changed":false,"reason":"preview asset absent or mismatch"}
    var old_model:=_mesh(w.root,w.rig)
    if old_model==null or w.rig.get_bone_count()!=25 or old_model.skin.get_bind_count()!=25:
        return {"changed":false,"reason":"original rig mismatch"}
    var document:=GLTFDocument.new()
    var st:=GLTFState.new()
    if document.append_from_file(model_path,st)!=OK:
        return {"changed":false,"reason":"parse failed"}
    var stage:=document.generate_scene(st) as Node3D
    if stage==null:
        return {"changed":false,"reason":"scene not created"}
    var rigs:=stage.find_children("*","Skeleton3D",true,false)
    if rigs.size()!=1:
        stage.free()
        return {"changed":false,"reason":"donor rig count"}
    var source:Skeleton3D=rigs[0]
    var donor:=_mesh(stage,source)
    if donor==null or not donor.mesh or not old_model.mesh or donor.skin.get_bind_count()!=25 or source.get_bone_count()!=25:
        stage.free()
        return {"changed":false,"reason":"donor skin mismatch"}
    for i in 25:
        if w.rig.get_bone_name(i)!=source.get_bone_name(i) or w.rig.get_bone_parent(i)!=source.get_bone_parent(i)                 or w.rig.get_bone_rest(i)!=source.get_bone_rest(i) or old_model.skin.get_bind_pose(i)!=donor.skin.get_bind_pose(i):
            stage.free()
            return {"changed":false,"reason":"binding mismatch"}
    var replacement:Mesh=donor.mesh
    var original:Mesh=old_model.mesh
    var material:Array[Material]=[]
    if replacement.get_surface_count()!=5 or original.get_surface_count()!=5:
        stage.free()
        return {"changed":false,"reason":"surface count"}
    for j in 5:
        if replacement.surface_get_material(j).resource_name!=SURFACES[j] or original.surface_get_material(j).resource_name!=SURFACES[j]:
            stage.free()
            return {"changed":false,"reason":"surface order"}
        material.append(old_model.get_surface_override_material(j))
        if material[j]==null:
            stage.free()
            return {"changed":false,"reason":"missing original material"}
    stage.free()
    var skin:=old_model.skin
    var node_count:int=w.root.get_child_count(true)
    # GLTF source simulation nodes were never in the game tree. Only this
    # already rendered Mesh property changes, using existing palette objects.
    old_model.mesh=replacement
    for j in 5:
        old_model.set_surface_override_material(j,material[j])
    if old_model.skin!=skin or old_model.get_node_or_null(old_model.skeleton)!=w.rig or w.root.get_child_count(true)!=node_count:
        old_model.mesh=original
        for j in 5:old_model.set_surface_override_material(j,material[j])
        return {"changed":false,"reason":"original node identity not retained"}
    for j in 5:
        if old_model.get_surface_override_material(j)!=material[j]:
            old_model.mesh=original
            for q in 5:old_model.set_surface_override_material(q,material[q])
            return {"changed":false,"reason":"palette identity not retained"}
    return {"changed":true,"reason":"mesh only","slots":5,"skin_identity":true,"rest_bones":25,"old_palette_identity":true}
