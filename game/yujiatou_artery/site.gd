extends "res://yujiatou_west/site.gd"
## Scene-local extension. Do not edit the 0.4 manifest or global input/quality settings.
const ARTERY_BASE := "res://yujiatou_artery/"
var cut_count := 0
var built := false

func _read_mask(id:String)->ImageTexture:
    var bytes:=FileAccess.get_file_as_bytes(ARTERY_BASE+id+".dat")
    if bytes.size()!=samples.x*samples.y:return null
    var im:=Image.create_from_data(samples.x,samples.y,false,Image.FORMAT_R8,bytes)
    im.generate_mipmaps()
    return ImageTexture.create_from_image(im)

func _ready()->void:
    name="Artery05"
    add_child(exhibit)
    exhibit.add_child(exhibit_body)
    exhibit_body.collision_layer=0
    body.name="ArteryMasonry"
    barriers.name="ArteryLimits"
    barriers.collision_layer=2
    add_child(body)
    add_child(barriers)
    manifest=JSON.parse_string(FileAccess.get_file_as_string(ARTERY_BASE+"artery.json"))
    if manifest.get("format")!="whut.yt.artery/0.5r1":return
    var mask:Array=manifest.ground_mask
    extent=Vector2(mask[0],mask[1])
    density=float(mask[2])
    samples=Vector2i(int(mask[3]),int(mask[4]))
    surface_mask=FileAccess.get_file_as_bytes(ARTERY_BASE+"surface.dat")
    ambient_field=_read_mask("ambient")
    crown_field=_read_mask("crowns")
    if not ambient_field or not crown_field or surface_mask.size()!=samples.x*samples.y:return
    if manifest.mesh_keys.size()!=2 or manifest.shell.uid!="w378253758":return
    for key:String in manifest.mesh_keys:
        var packed:=load(ARTERY_BASE+key+".glb") as PackedScene
        if packed==null:return
        var obj:=packed.instantiate()
        obj.name=key
        _style(obj)
        add_child(obj)
        buildings[key]=obj
    for key:String in manifest.instances:_instances(key,manifest.instances[key])
    _lighting()
    _build_physics()
    built=barriers.get_child_count()>=6 and south_lamps.size()==7 and style_cache.has_all(["glass","rain","leaves","pavers","asphalt"])

func open_edge(legacy)->bool:
    if not built or legacy.manifest.format!="whut.yt.west/0.4" or cut_count!=0:return false
    var rec:Array=manifest.legacy_edge
    var exact:Array[CollisionShape3D]=[]
    for nd:CollisionShape3D in legacy.barriers.get_children():
        if nd.disabled or not nd.shape is BoxShape3D:continue
        if nd.position.distance_to(_v(rec[0]))<.0002 and nd.shape.size.distance_to(_v(rec[1]))<.0002 and is_zero_approx(nd.rotation.y):exact.append(nd)
    if exact.size()!=1:return false
    # The new body carries two replacements for the retained north/south pieces,
    # the 48 cm returns to the floor edge and the continuous outer rim.
    exact[0].disabled=true
    cut_count=1
    return true

func join_light(rig)->void:
    var merged:Dictionary=rig.materials.duplicate()
    for key:String in style_cache:merged["artery/"+key]=style_cache[key]
    rig.materials=merged
    for key:String in ["paint","grass","asphalt","pavers","granite","trim","rain"]:
        if style_cache.has(key):rig.contact.append(style_cache[key])
    for key in ["glass","rain"]:style_cache[key].set_shader_parameter("sky_image",rig.sky_texture)
    update_light(rig)

func update_light(rig)->void:
    super.update_light(rig)
    for key in ["leaves","fir","blades"]:
        if style_cache.has(key):
            style_cache[key].set_shader_parameter("cinematic",rig.cinematic)
            style_cache[key].set_shader_parameter("golden",rig.dusk*(1.-rig.night))
