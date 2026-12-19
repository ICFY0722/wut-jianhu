extends "res://addons/wut_mw_library/site.gd"
## Delta applied to a freshly parsed dictionary, never written back to Library 02.
const WEST_APRON_SCRIPT="res://addons/wut_mw_yifu/w05_apron.gd"
const PATCH="res://addons/wut_mw_yifu/delta.json"
const FACADE=preload("res://addons/wut_mw_yifu/porcelain.gdshader")
const INSERTS=[
    "res://addons/wut_mw_yifu/yifu_neighbours.glb",
    "res://addons/wut_mw_yifu/yifu_body.glb",
    "res://addons/wut_mw_yifu/yifu_fittings.glb",
    "res://addons/wut_mw_yifu/yifu_park.glb"]
var delta:Dictionary
var old_yaw:float
var enable_yifu_south_foyer:=false
const SouthFoyer:=preload("res://addons/wut_mw_w04/entry.gd")
var south_foyer:SouthFoyer

func _ready()->void:
    super._ready()
    if is_instance_valid(south_foyer):add_child(south_foyer)

func valid_patch()->bool:
    var payload:Variant=JSON.parse_string(FileAccess.get_file_as_string(PATCH))
    if not payload is Dictionary or payload.get("schema","")!="west.yifu.03/1":return false
    delta=payload
    return FileAccess.get_sha256(META)==delta.base_sha256

func _physics_objects()->void:
    assert(data.colliders.slice(0,4)==delta.base_fence)
    assert(data.floor_triangles.slice(0,18)==delta.base_terrain)
    # Only replace the outer four stops and two ground triangles in this scene.
    # Existing footprints, stair flights and landing faces are retained intact.
    var walls:Array=delta.new_colliders.duplicate(true)
    walls.append_array(data.colliders.slice(4))
    data.colliders=walls
    var floor_mesh:Array=delta.new_floor.duplicate()
    floor_mesh.append_array(data.floor_triangles.slice(18))
    data.floor_triangles=floor_mesh
    for key:String in delta.cull_previous:
        var indices:Array=delta.cull_previous[key].duplicate()
        indices.reverse()
        for index in indices:data.vegetation[key].remove_at(int(index))
    for key:String in delta.add_vegetation:
        if not data.vegetation.has(key):data.vegetation[key]=[]
        data.vegetation[key].append_array(delta.add_vegetation[key])
    data.buildings.append_array(delta.added_buildings)
    data.route_local=delta.route_local
    data.play_bounds_local_xz=delta.play_local_xz
    data.play_polygon_local_xz=delta.play_polygon_local_xz
    data.road_widths_artistic_m=delta.road_widths_artistic_m
    data.yifu=delta.landmarks.yifu
    data.sail=delta.landmarks.sail
    data.local_spawn=delta.spawn
    old_yaw=data.spawn_yaw
    data.spawn_yaw=delta.yaw
    data.area="西院 · 珞樱路与逸夫楼"
    if enable_yifu_south_foyer:
        south_foyer=SouthFoyer.new()
        if not south_foyer.prepare(data):
            south_foyer.free()
            south_foyer=null
            push_warning("W04: old Yifu geometry mismatch; keeping the south door closed.")
    # Optional local upgrade after Y/B source composition; incompatible data keeps stock boundaries.
    if ResourceLoader.exists(WEST_APRON_SCRIPT,"Script"):
        var script:Script=load(WEST_APRON_SCRIPT)
        if script!=null and script.can_instantiate():
            var apron:Object=script.new()
            if apron.has_method("prepare"):
                apron.call("prepare",data,get_script().resource_path,self)
    super._physics_objects()

func _plaque()->void:
    # The original plaque was tied to the courtyard camera bearing.
    var saved:float=data.spawn_yaw
    data.spawn_yaw=old_yaw
    super._plaque()
    data.spawn_yaw=saved

func _mesh(which:String)->void:
    if which=="res://art/site/mw_routes.glb":
        # Replace, don't duplicate, the old ground-level road layer.
        super._mesh("res://addons/wut_mw_yifu/yifu_street.glb")
        for path:String in INSERTS:
            var directed:String=south_foyer.visual.get(path,path) if is_instance_valid(south_foyer) else path
            super._mesh(directed)
            geometry_nodes.back().name=path.get_file().get_basename()
    else:super._mesh(which)

func _style(original:Material)->Material:
    if not original or original.resource_name not in ["yftile","yfglass"]:
        return super._style(original)
    var key:=original.resource_name
    if all_materials.has(key):return all_materials[key]
    var surface:=ShaderMaterial.new()
    surface.shader=FACADE
    surface.resource_name=key
    surface.set_shader_parameter("is_glass",key=="yfglass")
    surface.set_shader_parameter("sky_image",SKY)
    all_materials[key]=surface
    return surface

func sync_surfaces(dusk:float,night:float,sun:Vector3,film:bool)->void:
    super.sync_surfaces(dusk,night,sun,film)
    if is_instance_valid(south_foyer):south_foyer.sync(dusk,night)
    for key in ["yftile","yfglass"]:
        if not all_materials.has(key):continue
        var m:ShaderMaterial=all_materials[key]
        m.set_shader_parameter("cinematic",film)
        m.set_shader_parameter("phase",dusk)
        m.set_shader_parameter("dark",night)
        m.set_shader_parameter("sun_direction",sun)
