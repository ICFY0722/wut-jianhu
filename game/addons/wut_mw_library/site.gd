extends Node3D
## The whole slice is a rebaseable component in game XZ: see scene.json.zone_origin_xz_m.
const META="res://addons/wut_mw_library/scene.json"
const KITS={
    "mwgrass":3,"mwpaving":1,"mwasphalt":2,"weststone":4,"westroof":5,
    "mwglass":6,"mwbronze":7,"mwwater":8,"mwlight":9
}
const TREE_KEYS=["camphor","cypress","zelkova","hedge_tip","bush"]
const MESH_PATHS=["res://addons/wut_mw_library/mw_civic.glb","res://art/site/mw_routes.glb","res://addons/wut_mw_library/mw_detail.glb"]
const STYLE=preload("res://addons/wut_mw_library/surface.gdshader")
const JET=preload("res://addons/wut_mw_library/water_jet.gdshader")
const SKY=preload("res://art/sky/summer.png")
const FONT=preload("res://addons/wut_mw_library/West-Sans.otf")
var data:Dictionary
var manifest:Dictionary={"instances":{"lantern":[]}}
var style_cache:Dictionary={}
var all_materials:Dictionary={}
var geometry_nodes:Array[Node3D]=[]
var prop_batch_count:=0
var structure:StaticBody3D
var floor_body:StaticBody3D
const HallSide=preload("res://addons/wut_mw_hall/side_entry.gd")
var hall_side:HallSide
const PrismHall=preload("res://addons/wut_mw_gdl/prism_entry.gd")
var prism_hall:PrismHall
const ReadingFoyer=preload("res://addons/wut_mw_w03/reading_entry.gd")
var reading_foyer:ReadingFoyer

func _ready()->void:
    var loaded:Variant=JSON.parse_string(FileAccess.get_file_as_string(META))
    assert(loaded is Dictionary and loaded["zone"]=="MW")
    data=loaded
    assert(data["zone_origin_xz_m"]==[256.0,-1024.0])
    _physics_objects()
    for resource_path in MESH_PATHS:_mesh(resource_path)
    for key in TREE_KEYS:
        if data.vegetation.has(key):_props(key,data.vegetation[key])
    _plaque()
    _library_sign()
    if is_instance_valid(hall_side):add_child(hall_side)
    if is_instance_valid(prism_hall):add_child(prism_hall)
    if is_instance_valid(reading_foyer):add_child(reading_foyer)

func _v(row:Array)->Vector3:
    return Vector3(row[0],row[1],row[2])

func _physics_objects()->void:
    hall_side=HallSide.new()
    if not hall_side.prepare(data):
        hall_side.free()
        hall_side=null
        push_warning("W01: side-hall mismatch; keeping the original wall closed.")
    prism_hall=PrismHall.new()
    if not prism_hall.prepare(data):
        prism_hall.free()
        prism_hall=null
        push_warning("W02: portico mismatch; keeping the original wall closed.")
    reading_foyer=ReadingFoyer.new()
    if not reading_foyer.prepare(data):
        reading_foyer.free()
        reading_foyer=null
        push_warning("W03: library threshold mismatch; keeping the original wall closed.")
    structure=StaticBody3D.new()
    structure.name="Building and plaza extents"
    add_child(structure)
    for row in data.colliders:
        var box:=BoxShape3D.new()
        box.size=_v(row[1])
        var c:=CollisionShape3D.new()
        c.shape=box
        c.position=_v(row[0])
        c.rotation.y=row[2]
        structure.add_child(c)
    floor_body=StaticBody3D.new()
    floor_body.name="Terrain and stairs"
    add_child(floor_body)
    var f:=ConcavePolygonShape3D.new()
    f.set_faces(PackedFloat32Array(data.floor_triangles).to_byte_array().to_vector3_array())
    f.backface_collision=true
    var c:=CollisionShape3D.new()
    c.shape=f
    floor_body.add_child(c)

func _style(original:Material)->Material:
    if not original:return original
    var key:=original.resource_name
    if all_materials.has(key):return all_materials[key]
    var s:=ShaderMaterial.new()
    s.resource_name=key
    if KITS.has(key):
        s.shader=STYLE
        s.set_shader_parameter("finish",KITS[key])
        s.set_shader_parameter("sky_image",SKY)
        var handle:String={"mwgrass":"grass","mwasphalt":"asphalt","mwpaving":"pavers"}.get(key,"")
        if not handle.is_empty():style_cache[handle]=s
    elif key=="mwjet":
        s.shader=JET
    elif key in ["leaves","fir","willow","blades"]:
        s.shader=preload("res://shaders/foliage.gdshader")
        s.set_shader_parameter("sprig",load("res://art/flora/"+key+".svg"))
        s.set_shader_parameter("species",["leaves","fir","willow","blades"].find(key))
        style_cache[key]=s
    elif key in ["bark","paint"]:
        s.shader=STYLE
        s.set_shader_parameter("finish",4)
    else:
        return original
    all_materials[key]=s
    return s

func _mesh(which:String)->void:
    var packed:PackedScene=load(which)
    assert(packed!=null,which)
    var obj:Node3D=packed.instantiate()
    var meshes:=obj.find_children("*","MeshInstance3D",true,false)
    if obj is MeshInstance3D:meshes.append(obj)
    for item:MeshInstance3D in meshes:
        for i in item.mesh.get_surface_count():
            var mat:=_style(item.mesh.surface_get_material(i))
            if mat:item.set_surface_override_material(i,mat)
    obj.name=which.get_file().get_basename()
    add_child(obj)
    geometry_nodes.append(obj)

func _props(key:String,rows:Array)->void:
    var packed:PackedScene=load("res://art/props/"+key+".glb")
    var obj:Node3D=packed.instantiate()
    var meshes:=obj.find_children("*","MeshInstance3D",true,false)
    if obj is MeshInstance3D:meshes.append(obj)
    for item:MeshInstance3D in meshes:
        var local:=item.transform
        var node:=item.get_parent()
        while node is Node3D:
            local=node.transform*local
            node=node.get_parent()
        var copied:Mesh=item.mesh.duplicate()
        for j in copied.get_surface_count():
            var mat:=_style(copied.surface_get_material(j))
            if mat:copied.surface_set_material(j,mat)
        var cells:Dictionary={}
        for t:Array in rows:
            var cell:=Vector2i(floori(t[0]/48.),floori(t[2]/48.))
            if not cells.has(cell):cells[cell]=[]
            var axis:=Basis(Vector3.UP,t[3]).scaled_local(Vector3(t[4],t[5],t[6]))
            cells[cell].append(Transform3D(axis,_v(t))*local)
        for rows_cell:Array in cells.values():
            var multi:=MultiMesh.new()
            multi.transform_format=MultiMesh.TRANSFORM_3D
            multi.mesh=copied
            multi.instance_count=rows_cell.size()
            for i in rows_cell.size():multi.set_instance_transform(i,rows_cell[i])
            var inst:=MultiMeshInstance3D.new()
            inst.multimesh=multi
            inst.name=key
            if key=="hedge_tip":
                inst.visibility_range_end=94.
                inst.visibility_range_end_margin=12.
                inst.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
            add_child(inst)
            prop_batch_count+=1
    obj.free()

func _plaque()->void:
    var row:Array=data.admin_door_local_xz
    var yaw:float=data.spawn_yaw
    var at:=Vector3(row[0],4.04,row[1])
    var label:=Label3D.new()
    label.position=at
    label.rotation.y=yaw
    label.text="腾飞楼"
    label.font=FONT
    label.font_size=104
    label.outline_size=2
    label.pixel_size=.0056
    label.modulate=Color("c8ac72")
    label.shaded=true
    label.alpha_cut=Label3D.ALPHA_CUT_DISCARD
    add_child(label)

func _library_sign()->void:
    var place:Dictionary=data.library_frontage
    var n:Array=place.axis_normal_xz
    var label:=Label3D.new()
    label.position=_v(place.sign_local_xyz)
    label.rotation.y=atan2(n[0],n[1])
    label.text="图 书 馆"
    label.font=FONT
    label.font_size=99
    label.outline_size=1
    label.pixel_size=.0061
    label.modulate=Color("dfb96d")
    label.shaded=true
    label.alpha_cut=Label3D.ALPHA_CUT_DISCARD
    add_child(label)

func sync_surfaces(dusk:float,night:float,sun:Vector3,film:bool)->void:
    if is_instance_valid(hall_side):hall_side.sync(dusk,night)
    if is_instance_valid(prism_hall):prism_hall.sync(dusk,night)
    if is_instance_valid(reading_foyer):reading_foyer.sync(dusk,night)
    for m:ShaderMaterial in all_materials.values():
        if m.shader!=STYLE:continue
        m.set_shader_parameter("cinematic",film)
        m.set_shader_parameter("phase",dusk)
        m.set_shader_parameter("dark",night)
        m.set_shader_parameter("sun_direction",sun)
