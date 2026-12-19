extends "res://scripts/campus.gd"
## Patch is applied before the original builder consumes arrays. No writeback to layout.json.
const ROOT_ML:="res://addons/wut_ml07/"
var study:Dictionary={}
var applied:=false
var validated:=false
var models:Dictionary={}
var sprigs:Dictionary={}

func _ready()->void:
    var raw=JSON.parse_string(FileAccess.get_file_as_string(ROOT_ML+"spec.json"))
    if raw is Dictionary:study=raw
    validated=_check_inputs()
    if not validated:push_error("ML07 asset mismatch. No wall removed: opening original south district instead.")
    super._ready()
    if not applied:return
    for name_in in study.models:
        var model:PackedScene=load(ROOT_ML+name_in+".glb")
        var element:=model.instantiate()
        _style(element)
        add_child(element)
        models[name_in]=element
    for cultivar in study.blossoms:
        _plant_batch(cultivar,study.blossoms[cultivar])

func _check_inputs()->bool:
    if study.get("version","")!="ML07":return false
    for item in ["world/layout.json","world/park_ground.dat","world/walkers.json"]:
        if FileAccess.get_sha256("res://"+item)!=study.pins[item]:return false
    if FileAccess.get_sha256(ROOT_ML+"ground.dat")!=study.floor_sha:return false
    if FileAccess.get_sha256(ROOT_ML+"foot.dat")!=study.foot.sha:return false
    for kind in study.models:
        if not ResourceLoader.exists(ROOT_ML+kind+".glb"):return false
    for kind in study.blossoms:
        if not ResourceLoader.exists(ROOT_ML+kind+".glb") or not ResourceLoader.exists(ROOT_ML+kind+".svg"):return false
    return true

func _build_physics()->void:
    if validated:
        for k in study.prior_count:
            if manifest[k].size()!=int(study.prior_count[k]):validated=false
    if validated:
        var raw:=FileAccess.get_file_as_bytes(ROOT_ML+"ground.dat")
        if raw.size()!=int(study.floor_bytes) or raw.size()%36!=0:
            push_error("ML07: invalid surface.")
            super._build_physics()
            return
        for id in study.cut_rows:manifest.boxes.remove_at(int(id))
        manifest.boxes.append_array(study.shapes)
        for i in range(study.removed_posts.size()-1,-1,-1):
            manifest.posts.remove_at(int(study.removed_posts[i]))
        manifest.posts.append_array(study.new_posts)
        for kind in study.removed_props:
            var skip:Array=study.removed_props[kind]
            for i in range(skip.size()-1,-1,-1):
                manifest.instances[kind].remove_at(int(skip[i]))
        for kind in study.new_props:manifest.instances[kind].append_array(study.new_props[kind])
        manifest.tris.append_array(Array(raw.to_float32_array()))
        manifest.modes.plan.limits=study.next_limits
        manifest.modes.park.play[1]=-96.582
        manifest.signs.append_array(study.plaques)
        manifest.modes.ml07=study
        applied=true
    super._build_physics()

func _material(original:Material)->Material:
    if not applied or original==null or not study.blossoms.has(original.resource_name):
        return super._material(original)
    var kind:=original.resource_name
    if style_cache.has(kind):return style_cache[kind]
    var m:=ShaderMaterial.new()
    m.resource_name=kind
    m.shader=preload("res://addons/wut_ml07/bloom.gdshader")
    m.set_shader_parameter("twig",load(ROOT_ML+kind+".svg"))
    style_cache[kind]=m
    return m

func _plant_batch(kind:String,roll:Array)->void:
    var asset:PackedScene=load(ROOT_ML+kind+".glb")
    var obj:=asset.instantiate()
    var source:=obj.find_children("*","MeshInstance3D",true,false)
    if obj is MeshInstance3D:source.append(obj)
    var total:=0
    for item:MeshInstance3D in source:
        var local:=item.transform
        var parent:=item.get_parent()
        while parent is Node3D:
            local=parent.transform*local
            parent=parent.get_parent()
        for s in item.mesh.get_surface_count():
            var src:=item.mesh.surface_get_material(s)
            var mat:=_material(src)
            if mat!=src:item.mesh.surface_set_material(s,mat)
        var tiles:Dictionary={}
        for row in roll:
            var id:=Vector2i(floori(row[0]/39.),floori(row[2]/39.))
            if not tiles.has(id):tiles[id]=[]
            var basis3:=Basis(Vector3.UP,row[3]).scaled_local(Vector3.ONE*float(row[4]))
            tiles[id].append(Transform3D(basis3,_v(row))*local)
        for batch:Array in tiles.values():
            var mm:=MultiMesh.new()
            mm.transform_format=MultiMesh.TRANSFORM_3D
            mm.mesh=item.mesh
            mm.instance_count=batch.size()
            for i in batch.size():mm.set_instance_transform(i,batch[i])
            var instance:=MultiMeshInstance3D.new()
            instance.multimesh=mm
            instance.name=kind
            # Keep the distant bark after the alpha-scissored tips fade out.
            instance.visibility_range_end=205.
            instance.visibility_range_end_margin=7.
            add_child(instance)
            total+=batch.size()
    obj.free()
    sprigs[kind]=total
