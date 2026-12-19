extends "res://scripts/campus.gd"
## Private mesh/physics loader. Intentionally bypasses the Jianhu manifest.
const BASE := "res://yujiatou/"
const FINISH_YT := {"paint":0,"pavers":1,"grass":2,"asphalt":3,"cladding":4,
                     "glass":5,"bark":6,"light":7,"trim":8,"brick":9,
                     "tile":10,"granite":11,"satin":12}
const COAT := preload("res://yujiatou/heritage.gdshader")
var surface_mask:PackedByteArray
var extent:Vector2
var samples:Vector2i
var density:float
var buildings := {}
var text_nodes := []

func _ready() -> void:
    name = "Yujiatou"
    manifest = JSON.parse_string(FileAccess.get_file_as_string(BASE+"court.json"))
    var mask: Array = manifest.ground_mask
    extent=Vector2(mask[0],mask[1])
    density=float(mask[2])
    samples=Vector2i(int(mask[3]),int(mask[4]))
    surface_mask=FileAccess.get_file_as_bytes(BASE+"terrain.dat")
    var ao:=FileAccess.get_file_as_bytes(BASE+"court_ao.dat")
    assert(ao.size()==samples.x*samples.y and surface_mask.size()==ao.size())
    var ambient:=Image.create_from_data(samples.x,samples.y,false,Image.FORMAT_R8,ao)
    ambient.generate_mipmaps()
    ambient_field=ImageTexture.create_from_image(ambient)
    body.name = "Masonry"
    barriers.name = "SliceLimits"
    barriers.collision_layer=2
    add_child(exhibit)
    exhibit.add_child(exhibit_body)
    exhibit_body.collision_layer=0
    add_child(body)
    add_child(barriers)
    var central:=preload("res://yujiatou/central_entry.gd").new()
    if central.prepare(manifest):add_child(central)
    else:
        central.free()
        central=null
    _build_physics()
    for key:String in manifest.mesh_keys:
        var obj:Node3D
        if central and central.owns_mesh(key):
            obj=central.historic_mesh(key)
        else:
            var scene:PackedScene=load(BASE+key+".glb")
            obj=scene.instantiate()
        obj.name=key
        _style(obj)
        add_child(obj)
        buildings[key]=obj
    if central:central.finish(self)
    for key in manifest.instances:_instances(key,manifest.instances[key])
    _letters()

func _material(original:Material)->Material:
    if not original:return null
    var key:=original.resource_name
    if style_cache.has(key):return style_cache[key]
    if not FINISH_YT.has(key):return super._material(original)
    var mat:=ShaderMaterial.new()
    mat.resource_name=key
    mat.shader=COAT
    mat.set_shader_parameter("finish",FINISH_YT[key])
    mat.set_shader_parameter("ambient_field",ambient_field)
    mat.set_shader_parameter("metric_offset",extent)
    mat.set_shader_parameter("metric_size",Vector2(samples)/density)
    style_cache[key]=mat
    return mat

func _letters()->void:
    # Matte gilded relief over the portico. The letters do not self-illuminate.
    var bronze:=StandardMaterial3D.new()
    bronze.albedo_color=Color("eac779")
    bronze.metallic=.41
    bronze.roughness=.32
    for record:Array in manifest.signs:
        var sign:=MeshInstance3D.new()
        sign.name="PorticoMotto_"+str(text_nodes.size())
        var glyph:=TextMesh.new()
        glyph.font=preload("res://yujiatou/YardSC.otf")
        glyph.font_size=168
        glyph.pixel_size=.01163
        glyph.depth=.098
        glyph.text=record[0]
        glyph.curve_step=1.25
        glyph.material=bronze
        sign.mesh=glyph
        sign.position=_v(record[1])-glyph.get_aabb().get_center()
        add_child(sign)
        text_nodes.append(sign)

func hard_surface(at:Vector3)->bool:
    if at.y>.3:return true
    var p:=Vector2i((Vector2(at.x,at.z)-extent)*density)
    if p.x<0 or p.x>=samples.x or p.y<0 or p.y>=samples.y:return true
    return surface_mask[p.y*samples.x+p.x]>0

