extends Node3D
## Pure East Campus kit. Its local style and collision fixture can be used without the standalone wrapper.
signal site_built
const ME_MESH=preload("res://addons/wut_me/mafangshan_east.glb")
const FONT=preload("res://addons/wut_me/ME-Sans.otf")
const SURFACE=preload("res://addons/wut_me/me_surface.gdshader")
const LEAF=preload("res://addons/wut_me/me_foliage.gdshader")
const CLOUDS=preload("res://art/sky/summer.png")
const CAM=preload("res://addons/wut_me/me_camphor.png")
const CEDAR=preload("res://addons/wut_me/me_cedar.png")
const SHAPED:= { "pavers":1,"granite":1,"step":1,"asphalt":2,"grass":3,"mown_a":3,"mown_b":3,
    "track":4,"track_fade":4,"roof":5,"seam":5,"bark":6,"bark_cool":6,"glass":7 }
var info:Dictionary
var surfaces:Dictionary
var glasses:Array[ShaderMaterial]=[]
var foliage:Array[ShaderMaterial]=[]
var static_objects:Array[StaticBody3D]=[]
var floor:StaticBody3D
var landmark_only:bool=false
var manifest:Dictionary={"instances":{"lantern":[]}}
var originated:=false
var gym

func _ready()->void:
    if not originated:build()

func xyz(arr:Array)->Vector3:
    return Vector3(float(arr[0]),float(arr[1]),float(arr[2]))

func build()->void:
    if originated:return
    originated=true
    info=JSON.parse_string(FileAccess.get_file_as_string("res://addons/wut_me/site_me.json"))
    assert(not info.is_empty())
    name="ME_CampusKit"
    var art=ME_MESH.instantiate()
    art.name="ME_Artwork"
    add_child(art)
    _physics_fixture()
    gym=preload("res://addons/wut_me/gym_entry.gd").new()
    if gym.install(self,art):
        add_child(gym)
    else:
        gym.free()
        gym=null
        push_warning("G02: incompatible hall; left the original closed façade in place.")
    for child in art.find_children("*","MeshInstance3D",true,false):
        _decorate(child)
    _labels()
    site_built.emit()

func _decorate(inst:MeshInstance3D)->void:
    var model:Mesh=inst.mesh
    if inst.name in [&"ME_Terrain",&"ME_DryLeaves",&"ME_Track", &"ME_PlazaCrossing"]:
        inst.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    for i in range(model.get_surface_count()):
        var src:Material=model.surface_get_material(i)
        if not src is BaseMaterial3D:continue
        var id:=str(src.resource_name)
        if id not in surfaces:
            if id.begins_with("leaf_"):
                var out:=ShaderMaterial.new()
                out.shader=LEAF
                var cedar:=id=="leaf_cedar"
                out.set_shader_parameter("species",1 if cedar else 0)
                out.set_shader_parameter("leaf_atlas",CEDAR if cedar else CAM)
                out.set_shader_parameter("leaf_tint",src.albedo_color)
                foliage.append(out)
                surfaces[id]=out
            elif id in SHAPED or id.begins_with("stone_") or id.begins_with("bld_"):
                var out:=ShaderMaterial.new()
                out.shader=SURFACE
                out.set_shader_parameter("color_tint",src.albedo_color)
                out.set_shader_parameter("rough",src.roughness)
                out.set_shader_parameter("metal",src.metallic)
                out.set_shader_parameter("sky_atlas",CLOUDS)
                out.set_shader_parameter("surface_kind",SHAPED.get(id,0))
                if id=="glass":glasses.append(out)
                surfaces[id]=out
            else:surfaces[id]=src
        inst.set_surface_override_material(i,surfaces[id])

func shade(dark:float,evening:float,sun:Vector3) -> void:
    if is_instance_valid(gym):gym.shade(dark,evening)
    for item in glasses:
        item.set_shader_parameter("dusk",dark)
        item.set_shader_parameter("night",evening)
        item.set_shader_parameter("east_sun",sun)
    for item in foliage:
        item.set_shader_parameter("dusk",dark)

func _new_body(group_name:String,layer:int)->StaticBody3D:
    var a:=StaticBody3D.new()
    a.name=group_name.validate_node_name()
    a.collision_layer=layer
    a.collision_mask=0
    var normal:=PhysicsMaterial.new()
    normal.friction=.95
    a.physics_material_override=normal
    a.add_to_group("me_collision")
    add_child(a)
    static_objects.append(a)
    return a

func _physics_fixture()->void:
    var b:Array=info.ground_envelope
    floor=_new_body("GroundSurface",2)
    var ground:=CollisionShape3D.new()
    var shape:=BoxShape3D.new()
    shape.size=Vector3(b[2]-b[0],.55,b[3]-b[1])
    ground.shape=shape
    ground.position=Vector3((b[0]+b[2])*.5,-.275,(b[1]+b[3])*.5)
    floor.add_child(ground)
    var by_key:Dictionary={}
    for cell in info.collisions:
        var k:=String(cell.name).split(".")[0]
        if not by_key.has(k):
            by_key[k]=_new_body(k,int(cell.layer))
            by_key[k].set_meta("evidence",str(cell.source))
        var collider:StaticBody3D=by_key[k]
        var poly:=ConvexPolygonShape3D.new()
        var p:=PackedVector3Array()
        for q in cell.points:p.append(xyz(q))
        poly.points=p
        var node:=CollisionShape3D.new()
        node.shape=poly
        collider.add_child(node)

func _labels()->void:
    var labels:Array=JSON.parse_string(FileAccess.get_file_as_string("res://addons/wut_me/labels.json"))
    for item in labels:
        var nameplate:=Label3D.new()
        nameplate.text=str(item.text)
        nameplate.font=FONT
        nameplate.font_size=90
        nameplate.pixel_size=float(item.size)/90.
        nameplate.modulate=Color(str(item.color))
        nameplate.no_depth_test=false
        nameplate.shaded=true
        nameplate.outline_size=0
        nameplate.double_sided=false
        nameplate.alpha_cut=Label3D.ALPHA_CUT_DISCARD
        add_child(nameplate)
        nameplate.position=xyz(item.at)
        var facing:=xyz(item.facing)
        if item.role=="ground_marks":
            nameplate.look_at(nameplate.global_position+Vector3.UP,-(global_basis*facing),true)
        else:
            nameplate.look_at(nameplate.global_position+global_basis*facing,Vector3.UP,true)
        nameplate.set_meta("evidence",str(item.role))
