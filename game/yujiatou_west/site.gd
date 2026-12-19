extends "res://yujiatou_south/site.gd"
const BASE_W:="res://yujiatou_west/"
const COAT_W:=preload("res://yujiatou_west/west.gdshader")
const NET_W:=preload("res://yujiatou_west/net.gdshader")
const EXTRA:={"rubber":13,"stripe":14,"turf":15,"rain":16}
const FONT_W:=preload("res://yujiatou_west/Westwalk.otf")
var crown_field:ImageTexture
var receivers:Array[ShaderMaterial]=[]

func _map_texture(key:String)->ImageTexture:
    var data:=FileAccess.get_file_as_bytes(BASE_W+key+".dat")
    assert(data.size()==samples.x*samples.y)
    var img:=Image.create_from_data(samples.x,samples.y,false,Image.FORMAT_R8,data)
    img.generate_mipmaps()
    return ImageTexture.create_from_image(img)

func _ready()->void:
    name="Westwalk"
    manifest=JSON.parse_string(FileAccess.get_file_as_string(BASE_W+"west.json"))
    assert(manifest.format=="whut.yt.west/0.4" and manifest.probe_roofs.size()==5)
    var mask:Array=manifest.ground_mask
    extent=Vector2(mask[0],mask[1])
    density=float(mask[2])
    samples=Vector2i(int(mask[3]),int(mask[4]))
    surface_mask=FileAccess.get_file_as_bytes(BASE_W+"surface.dat")
    assert(surface_mask.size()==samples.x*samples.y)
    ambient_field=_map_texture("ambient")
    crown_field=_map_texture("crowns")
    body.name="WestMasonry"
    barriers.name="WestLimits"
    barriers.collision_layer=2
    add_child(exhibit)
    exhibit.add_child(exhibit_body)
    exhibit_body.collision_layer=0
    add_child(body)
    add_child(barriers)
    _build_physics()
    for key:String in manifest.mesh_keys:
        var packed:PackedScene=load(BASE_W+key+".glb")
        var obj:=packed.instantiate()
        obj.name=key
        _style(obj)
        add_child(obj)
        buildings[key]=obj
    for key:String in manifest.instances:_instances(key,manifest.instances[key])
    _letters()
    _lighting()

func _material(original:Material)->Material:
    if not original:return null
    var k:=original.resource_name
    if style_cache.has(k):return style_cache[k]
    if k=="net":
        var net:=ShaderMaterial.new()
        net.resource_name=k
        net.shader=NET_W
        style_cache[k]=net
        return net
    if FINISH_YT.has(k) or EXTRA.has(k):
        var mat:=ShaderMaterial.new()
        mat.resource_name=k
        mat.shader=COAT_W
        mat.set_shader_parameter("finish",FINISH_YT[k] if FINISH_YT.has(k) else EXTRA[k])
        mat.set_shader_parameter("ambient_field",ambient_field)
        mat.set_shader_parameter("crown_field",crown_field)
        mat.set_shader_parameter("metric_offset",extent)
        mat.set_shader_parameter("metric_size",Vector2(samples)/density)
        style_cache[k]=mat
        receivers.append(mat)
        return mat
    return super._material(original)

func _letters()->void:
    super._letters()
    for obj:MeshInstance3D in text_nodes:
        var glyph:=obj.mesh as TextMesh
        var centre:=obj.position+obj.basis*glyph.get_aabb().get_center()
        glyph.font=FONT_W
        obj.position=centre-obj.basis*glyph.get_aabb().get_center()

func join_light(rig)->void:
    var merged:Dictionary=rig.materials.duplicate()
    for key:String in style_cache:merged["west/"+key]=style_cache[key]
    rig.materials=merged
    for key:String in ["paint","pavers","grass","asphalt","trim","granite","rubber","stripe","turf","rain"]:
        if style_cache.has(key):rig.contact.append(style_cache[key])
    for key:String in ["glass","rain"]:style_cache[key].set_shader_parameter("sky_image",rig.sky_texture)
    update_light(rig)

func update_light(rig)->void:
    super.update_light(rig)
    var dir:Vector3=rig.sun.global_basis.z.normalized()
    for mat:ShaderMaterial in receivers:
        mat.set_shader_parameter("dusk",rig.dusk)
        mat.set_shader_parameter("night",rig.night)
        mat.set_shader_parameter("sun_direction",dir)
        mat.set_shader_parameter("cinematic",rig.cinematic)
        mat.set_shader_parameter("warm_grade",rig.warm_grade)
