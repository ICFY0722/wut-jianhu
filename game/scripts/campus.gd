extends Node3D
## Generated geometry is static. Repeated kit pieces use one draw per mesh surface.
var manifest: Dictionary
var body := StaticBody3D.new()
# Keep one shared triangle terrain and the original switchable exhibition body.
# Static props use identity-space cell bodies: same centres, layers and rotation.
# Avoid re-baking thousands of unrelated shapes every time Jolt adds a prop.
var collision_tiles:Dictionary={}
var group_static_props:=false
const COLLISION_CELL:=80.
var exhibit := Node3D.new()
var exhibit_body := StaticBody3D.new()
var barriers := StaticBody3D.new()
var style_cache := {}
var ambient_field:ImageTexture

func _ready() -> void:
    name = "JianhuCampus"
    var ambient:=Image.create_from_data(1680,2200,false,Image.FORMAT_R8,
                        FileAccess.get_file_as_bytes("res://world/shade.dat"))
    ambient.generate_mipmaps()
    ambient_field=ImageTexture.create_from_image(ambient)
    add_child(body)
    add_child(barriers)
    add_child(exhibit)
    exhibit.name = "WaveExhibition"
    exhibit.add_child(exhibit_body)
    body.name = "Structures"
    barriers.name = "WalkLimits"
    barriers.collision_layer = 2
    manifest = JSON.parse_string(FileAccess.get_file_as_string("res://world/layout.json"))
    group_static_props=true
    var library_entry:=preload("res://scripts/library_entry.gd").new()
    library_entry.prepare(manifest)
    add_child(library_entry)
    var aite_entry:=preload("res://scripts/aite_entry.gd").new()
    aite_entry.prepare(manifest)
    add_child(aite_entry)
    var boxue_entry:=preload("res://scripts/boxue_entry.gd").new()
    boxue_entry.prepare(manifest)
    add_child(boxue_entry)
    var management:=preload("res://scripts/management_entry.gd").new()
    management.prepare(manifest)
    add_child(management)
    var food_entry:=preload("res://scripts/yayuan_entry.gd").new()
    if food_entry.prepare(manifest):add_child(food_entry)
    else:food_entry.free()
    if OS.get_cmdline_user_args().has("--lx01") and ResourceLoader.exists("res://addons/wut_lx01/lx01.gd"):
        var lx_class:=load("res://addons/wut_lx01/lx01.gd") as Script
        if lx_class and lx_class.can_instantiate():
            var lx=lx_class.new()
            if lx.has_method("prime") and lx.prime(manifest):add_child(lx)
            else:lx.free()
    _build_physics()
    _load_part("streets")
    _load_part("waterline")
    _load_part("aite")
    _load_part("architecture")
    _load_part("hecheng")
    _load_part("park")
    for piece in ["nanhu_link","nanhu_garden","nanhu_science","nanhu_study","nanhu_ground",
            "boxue_library","boxue_teaching","boxue_gardens","longyun",
            "zhiyuan_north","zhiyuan_court","zhiyuan_halls","zhiyuan_sport",
            "huiyuan","nanhu_courts","nanhu_track","nanhu_stand_west","nanhu_stand_east",
            "nanhu_gate","nanhu_deck","nanhu_arena","nanhu_natatorium","nanhu_sports_avenue",
            "yueyuan","zhuoyuan","nanhu_civil","nanhu_east_avenue"]:
        _load_part(piece)
    _tunnel_lighting()
    _load_part("halls_outdoor")
    for dorm_group in ["north_halls","apartments","xuehai_west","xuehai_east","xuehai_north"]:
        _load_part(dorm_group)
    _load_part("landscape")
    _load_part("furniture")
    _load_part("festival",exhibit)
    for row in manifest.signs:
        var text := Label3D.new()
        text.font = preload("res://ui/campus.ttf")
        text.text = row[0]
        text.position = _v(row[1])
        text.pixel_size = row[2]
        text.font_size = row[3]
        text.rotation.y = row[4]
        text.modulate = Color(row[5])
        text.outline_modulate = text.modulate.darkened(.11)
        text.outline_size = 2 if row[6] else 0
        text.double_sided = false
        text.shaded = false
        text.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
        text.alpha_cut = Label3D.ALPHA_CUT_OPAQUE_PREPASS
        add_child(text)
    for key in manifest.instances:
        _instances(key,manifest.instances[key])

const FINISH := {"paint":0,"pavers":1,"grass":2,"asphalt":3,"cladding":4,
                 "glass":5,"bark":6,"light":7,"trim":8,"brick":9,
                 "foyer":10,"granite":11,"satin":12}
func _material(original: Material) -> Material:
    if not original: return null
    var key := original.resource_name
    if style_cache.has(key): return style_cache[key]
    var mat := ShaderMaterial.new()
    mat.resource_name = key
    var leaves := ["leaves","fir","willow","blades"]
    if key in leaves:
        mat.shader = preload("res://shaders/foliage.gdshader")
        mat.set_shader_parameter("sprig",load("res://art/flora/"+key+".svg"))
        mat.set_shader_parameter("species",leaves.find(key))
    elif key in ["hecheng","diamond"]:
        mat.shader=preload("res://shaders/hecheng.gdshader")
        mat.set_shader_parameter("crystal",key=="diamond")
    elif key=="nanhu_glow":
        mat.shader=preload("res://shaders/nanhu_lamp.gdshader")
    elif key=="warmglass":
        mat.shader=preload("res://shaders/lamp.gdshader")
    elif key=="lake":
        mat.shader=preload("res://shaders/lake.gdshader")
    elif key=="petal":
        mat.shader = preload("res://shaders/petal.gdshader")
    elif key in ["wave","foam","float"]:
        mat.shader = preload("res://shaders/festival.gdshader")
        mat.set_shader_parameter("part",["wave","foam","float"].find(key))
    elif key=="flag":
        mat.shader = preload("res://shaders/flag.gdshader")
    elif key=="hedge":
        mat.shader = preload("res://shaders/hedge.gdshader")
    elif FINISH.has(key):
        mat.shader = preload("res://shaders/campus.gdshader")
        mat.set_shader_parameter("finish",FINISH[key])
        mat.set_shader_parameter("ambient_field",ambient_field)
    else:
        return original
    style_cache[key] = mat
    return mat

func _tunnel_lighting()->void:
    # Ceiling fixtures are permanently lit. Short fade volumes limit live
    # sources to the nearest few luminaires, including in daylight.
    var lamps:=Node3D.new()
    lamps.name="PassageLights"
    add_child(lamps)
    for slot in manifest.modes.tunnel.lamps:
        var light:=OmniLight3D.new()
        light.position=_v(slot)
        light.light_color=Color("ffe3b3") if int(slot[3])!=0 else Color("d0edff")
        light.omni_range=8.24
        light.omni_attenuation=1.26
        light.light_energy=3.37
        light.light_specular=.16
        light.shadow_enabled=false
        light.distance_fade_enabled=true
        light.distance_fade_begin=28.
        light.distance_fade_length=19.
        lamps.add_child(light)

func _style(obj: Node) -> void:
    if obj is MeshInstance3D:
        for s in obj.mesh.get_surface_count():
            var mat := _material(obj.mesh.surface_get_material(s))
            if mat: obj.set_surface_override_material(s,mat)
    for child in obj.get_children():
        _style(child)

func _load_part(key: String, group: Node = self) -> void:
    var food_entry:=get_node_or_null("YayuanEntrance") if key=="architecture" else null
    var obj:Node
    if food_entry!=null:
        obj=food_entry.take_geometry()
    elif key=="nanhu_study" and has_node("LXEntrance"):
        obj=get_node("LXEntrance").take_geometry()
    else:
        var scene:PackedScene=load("res://art/site/" + key + ".glb")
        obj=scene.instantiate()
    _style(obj)
    if food_entry!=null:food_entry.finish(obj)
    if key=="nanhu_study" and has_node("LXEntrance"):get_node("LXEntrance").finish(obj)
    if key=="boxue_teaching":
        get_node("BoxueEntrances").finish(obj)
        get_node("ManagementEntrance").finish(obj)
    if key=="boxue_library":get_node("LibraryEntrance").finish(obj)
    if key=="aite":get_node("AiteEntrance").finish(obj)
    if key in ["waterline","longyun"]:
        for item: MeshInstance3D in obj.find_children("*","MeshInstance3D",true,false):
            item.layers = 2
            item.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    group.add_child(obj)

func _instances(key: String, transforms: Array) -> void:
    var scene: PackedScene = load("res://art/props/" + key + ".glb")
    var obj := scene.instantiate()
    var all_meshes := obj.find_children("*","MeshInstance3D",true,false)
    if obj is MeshInstance3D: all_meshes.append(obj)
    for item: MeshInstance3D in all_meshes:
        var local := item.transform
        var parent := item.get_parent()
        while parent is Node3D:
            local = parent.transform * local
            parent = parent.get_parent()
        for i in item.mesh.get_surface_count():
            var src := item.mesh.surface_get_material(i)
            var mat := _material(src)
            if mat != src:
                item.mesh.surface_set_material(i,mat)
        # Tile dense foliage. One distant tree no longer pulls the whole campus
        # into the light's shadow passes or the reflection viewport.
        var tiles := {}
        var small := key in ["tuft","hedge_tip","bush","lilac","bluebloom"]
        var cell_size:=39. if small else 68.
        for t in transforms:
            var cell:=Vector2i.ZERO
            if transforms.size()>65 or key in ["pennant","willow"] or t[0]< -386.:
                cell=Vector2i(floori(t[0]/cell_size+.5),floori(t[2]/cell_size+.5))
            if not tiles.has(cell): tiles[cell]=[]
            var axes := Basis(Vector3.UP,t[3]).scaled_local(Vector3(t[4],t[5],t[6]))
            tiles[cell].append(Transform3D(axes,Vector3(t[0],t[1],t[2]))*local)
        for batch:Array in tiles.values():
            var multi := MultiMesh.new()
            multi.transform_format=MultiMesh.TRANSFORM_3D
            multi.mesh=item.mesh
            multi.instance_count=batch.size()
            for i in batch.size():
                multi.set_instance_transform(i,batch[i])
            var inst:=MultiMeshInstance3D.new()
            inst.name=key
            inst.multimesh=multi
            if small:
                inst.visibility_range_end=85. if key in ["tuft","hedge_tip"] else 119.
                inst.visibility_range_end_margin=6.
            if key in ["tuft","hedge_tip","pennant"]:
                inst.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
            add_child(inst)
    obj.free()

func _v(v: Array) -> Vector3:
    return Vector3(v[0],v[1],v[2])

func _shape(shape: Shape3D, pos: Vector3, angle: float, layer: int, group: String) -> void:
    var nd := CollisionShape3D.new()
    nd.shape = shape
    nd.position = pos
    nd.rotation.y = angle
    var dest := exhibit_body if not group.is_empty() else (barriers if layer==2 else body)
    if group_static_props and dest!=exhibit_body and not shape is ConcavePolygonShape3D:
        var id:=Vector3i(floori(pos.x/COLLISION_CELL),layer,floori(pos.z/COLLISION_CELL))
        if not collision_tiles.has(id):
            var part:=StaticBody3D.new()
            part.name="Structures_%d_%d_%d"%[id.x,id.y,id.z]
            part.collision_layer=dest.collision_layer
            part.collision_mask=dest.collision_mask
            add_child(part)
            collision_tiles[id]=part
        dest=collision_tiles[id]
    dest.add_child(nd)

func _build_physics() -> void:
    var surface := ConcavePolygonShape3D.new()
    var triangles := PackedFloat32Array(manifest.tris).to_byte_array().to_vector3_array()
    surface.set_faces(triangles)
    surface.backface_collision = true
    _shape(surface,Vector3.ZERO,0.0,1,"")
    for row in manifest.boxes:
        var shape := BoxShape3D.new()
        shape.size = _v(row[1])
        _shape(shape,_v(row[0]),row[2],row[3],row[4])
    for row in manifest.posts:
        var shape := CylinderShape3D.new()
        shape.radius = row[2]
        shape.height = row[3]
        _shape(shape,Vector3(row[0],row[6]+row[3]*0.5,row[1]),0,row[4],row[5])

func set_festival(on: bool) -> void:
    exhibit.visible=on
    exhibit_body.collision_layer=1 if on else 0
