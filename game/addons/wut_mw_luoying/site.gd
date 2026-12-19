extends "res://addons/wut_mw_yifu/site.gd"
## The Hub11 Yifu controller + Library 02 are reused from a fresh in-memory instance.
const LUO_PATCH:="res://addons/wut_mw_luoying/delta.json"
const LUO_SPRIG:=preload("res://addons/wut_mw_luoying/blossom.svg")
const LUO_FOLIAGE:=preload("res://shaders/foliage.gdshader")
var luo:Dictionary
var active_north:=false
var append_start:=-1
var flower_batch:=false

func valid_patch()->bool:
    if not super.valid_patch():return false
    var value:Variant=JSON.parse_string(FileAccess.get_file_as_string(LUO_PATCH))
    if not value is Dictionary or value.get("schema","")!="mw.luoying.04/1":return false
    luo=value
    if FileAccess.get_sha256(PATCH)!=luo.pins.delta or FileAccess.get_sha256(META)!=luo.pins.library:return false
    if delta.new_colliders[int(luo.replace_at)]!=luo.old_wall or luo.additional.size()!=12:return false
    for path in ["north_mass.glb","verge.glb"]:
        if not ResourceLoader.exists(LUO_PATCH.get_base_dir().path_join(path),"PackedScene"):return false
    if not ResourceLoader.exists("res://art/props/spring.glb","PackedScene"):return false
    return true

func _physics_objects()->void:
    var split:=int(luo.replace_at)
    var original:Array=delta.new_colliders
    var edit:Array=original.slice(0,split)
    edit.append_array(luo.fence)
    edit.append_array(original.slice(split+1))
    append_start=edit.size()
    edit.append_array(luo.append_walls)
    delta.new_colliders=edit
    delta.new_floor.append_array(luo.floor_extra)
    delta.play_local_xz=luo.play_box
    delta.play_polygon_local_xz=luo.play_polygon
    delta.added_buildings.append_array(luo.additional)
    for key:String in luo.plants:
        if not delta.add_vegetation.has(key):delta.add_vegetation[key]=[]
        delta.add_vegetation[key].append_array(luo.plants[key])
    delta.road_widths_artistic_m.merge(luo.road_widths,true)
    delta.spawn=luo.spawn
    delta.yaw=luo.yaw
    manifest.instances.lantern=luo.lamps
    super._physics_objects()
    for item:Dictionary in data.buildings:item.play_relation=luo.relation[item.uid]
    data.area="西院 · 珞樱路北段"
    data.mw04=luo.schema
    active_north=true

func _mesh(which:String)->void:
    super._mesh(which)
    if which=="res://art/site/mw_routes.glb":
        super._mesh("res://addons/wut_mw_luoying/north_mass.glb")
        super._mesh("res://addons/wut_mw_luoying/verge.glb")

func _ready()->void:
    super._ready()
    flower_batch=true
    super._props("spring",data.vegetation.spring)
    flower_batch=false

func _style(original:Material)->Material:
    if not flower_batch or not original or original.resource_name!="leaves":return super._style(original)
    if all_materials.has("blossom"):return all_materials.blossom
    # Isolated brush: don't tint other species or mutate shared source meshes.
    var sprig:=ShaderMaterial.new()
    sprig.resource_name="blossom"
    sprig.shader=LUO_FOLIAGE
    sprig.set_shader_parameter("sprig",LUO_SPRIG)
    sprig.set_shader_parameter("species",0)
    all_materials.blossom=sprig
    style_cache.blossom=sprig
    return sprig

func sync_surfaces(dusk:float,night:float,sun:Vector3,film:bool)->void:
    super.sync_surfaces(dusk,night,sun,film)
    if not all_materials.has("blossom"):return
    var brush:ShaderMaterial=all_materials.blossom
    brush.set_shader_parameter("cinematic",film)
    brush.set_shader_parameter("golden",dusk*(1.-night))
