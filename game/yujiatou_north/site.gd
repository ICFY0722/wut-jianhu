extends "res://yujiatou_south/site.gd"
## This scene imports its own masks; reuse South's bucketed instancer, not its manifest.
const NORTH_PATH:="res://yujiatou_north/"
const WATER:=preload("res://yujiatou_north/water.gdshader")
const PETAL:=preload("res://yujiatou_north/petal.gdshader")
const SHORE:=preload("res://yujiatou_north/shore_coat.gdshader")
const TYPEFACE:=preload("res://yujiatou_north/waterline.otf")
var water_materials:Array[ShaderMaterial]=[]
var flora_count:=0
var bloom_cells:=0
var shadow_receivers:Array[ShaderMaterial]=[]

func _ready()->void:
    name="LakeAndPort"
    manifest=JSON.parse_string(FileAccess.get_file_as_string(NORTH_PATH+"north.json"))
    var mask:Array=manifest.ground_mask
    extent=Vector2(mask[0],mask[1])
    density=float(mask[2])
    samples=Vector2i(int(mask[3]),int(mask[4]))
    surface_mask=FileAccess.get_file_as_bytes(NORTH_PATH+"surface.dat")
    var ao:=FileAccess.get_file_as_bytes(NORTH_PATH+"ambient.dat")
    assert(ao.size()==samples.x*samples.y and surface_mask.size()==ao.size())
    var ambient:=Image.create_from_data(samples.x,samples.y,false,Image.FORMAT_R8,ao)
    ambient.generate_mipmaps()
    ambient_field=ImageTexture.create_from_image(ambient)
    body.name="LakeMasonry"
    barriers.name="LakeLimits"
    barriers.collision_layer=2
    add_child(exhibit)
    exhibit.add_child(exhibit_body)
    exhibit_body.collision_layer=0
    add_child(body)
    add_child(barriers)
    _build_physics()
    for key:String in manifest.mesh_keys:
        var packed:PackedScene=load(NORTH_PATH+key+".glb")
        var obj:=packed.instantiate()
        obj.name=key
        _style(obj)
        add_child(obj)
        buildings[key]=obj
        if key.ends_with("_water") or key=="landscape":
            exclude_from_mirror(obj,key.ends_with("_water"))
    for key:String in manifest.instances:_instances(key,manifest.instances[key])
    for key:String in manifest.flower_patches:_flora(key,manifest.flower_patches[key])
    _letters()
    _lighting()

func _material(original:Material)->Material:
    if not original:return null
    var k:=original.resource_name
    if style_cache.has(k):return style_cache[k]
    if k in ["lake","pond","petal"]:
        var custom:=ShaderMaterial.new()
        custom.shader=PETAL if k=="petal" else WATER
        custom.resource_name=k
        style_cache[k]=custom
        if k!="petal":
            custom.set_shader_parameter("test_pond",k=="pond")
            water_materials.append(custom)
        return custom
    if FINISH_YT.has(k):
        var mat:=ShaderMaterial.new()
        mat.resource_name=k
        mat.shader=SHORE
        mat.set_shader_parameter("finish",FINISH_YT[k])
        mat.set_shader_parameter("ambient_field",ambient_field)
        mat.set_shader_parameter("metric_offset",extent)
        mat.set_shader_parameter("metric_size",Vector2(samples)/density)
        style_cache[k]=mat
        shadow_receivers.append(mat)
        return mat
    return super._material(original)

func _flora(key:String,data:Array)->void:
    var packed:PackedScene=load(NORTH_PATH+key+".glb")
    var obj:=packed.instantiate()
    var all_nodes:=obj.find_children("*","MeshInstance3D",true,false)
    if obj is MeshInstance3D:all_nodes.append(obj)
    assert(all_nodes.size()==1)
    var src:MeshInstance3D=all_nodes.front()
    var cells:Dictionary={}
    for rec:Array in data:
        var at:=Vector3(rec[0],rec[1],rec[2])
        var cell:=Vector2i(floori(at.x/35.),floori(at.z/35.))
        if not cells.has(cell):cells[cell]=[]
        var t:=Transform3D(Basis(Vector3.UP,float(rec[3])).scaled(Vector3.ONE*float(rec[4])),at)
        cells[cell].append(t*src.transform)
        flora_count+=1
    var mat:=_material(src.mesh.surface_get_material(0))
    for transforms:Array in cells.values():
        var mm:=MultiMesh.new()
        mm.transform_format=MultiMesh.TRANSFORM_3D
        mm.mesh=src.mesh
        mm.instance_count=transforms.size()
        for i in transforms.size():mm.set_instance_transform(i,transforms[i])
        var node:=MultiMeshInstance3D.new()
        node.name=key
        node.multimesh=mm
        node.material_override=mat
        node.visibility_range_end=134.
        node.visibility_range_end_margin=7.
        node.extra_cull_margin=.24
        add_child(node)
        bloom_cells+=1
    obj.free()

func _letters()->void:
    super._letters()
    for obj:MeshInstance3D in text_nodes:
        var glyph:=obj.mesh as TextMesh
        var pt:=obj.position+obj.basis*glyph.get_aabb().get_center()
        glyph.font=TYPEFACE
        obj.position=pt-obj.basis*glyph.get_aabb().get_center()

func exclude_from_mirror(obj:Node,water_surface:=false)->void:
    if obj is GeometryInstance3D:
        obj.layers=2
        if water_surface:obj.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    for child in obj.get_children():exclude_from_mirror(child,water_surface)

func join_light(rig)->void:
    var merged:Dictionary=rig.materials.duplicate()
    for key:String in style_cache:
        merged["north/"+key]=style_cache[key]
    rig.materials=merged
    for key:String in ["paint","pavers","grass","asphalt","trim","granite"]:
        if style_cache.has(key):rig.contact.append(style_cache[key])
    for key:String in ["glass","lake","pond"]:
        if style_cache.has(key):style_cache[key].set_shader_parameter("sky_image",rig.sky_texture)
    update_light(rig)

func update_light(rig)->void:
    super.update_light(rig)
    var solar:Vector3=rig.sun.global_basis.z.normalized()
    for mat:ShaderMaterial in shadow_receivers+water_materials+[style_cache.petal]:
        mat.set_shader_parameter("dusk",rig.dusk)
        mat.set_shader_parameter("night",rig.night)
        mat.set_shader_parameter("sun_direction",solar)
        if mat.shader!=PETAL:mat.set_shader_parameter("cinematic",rig.cinematic)
        if mat.shader==SHORE:mat.set_shader_parameter("warm_grade",rig.warm_grade)

func surface_bits(at:Vector3)->int:
    var p:=Vector2i((Vector2(at.x,at.z)-extent)*density)
    if p.x<0 or p.x>=samples.x or p.y<0 or p.y>=samples.y:return 0
    return surface_mask[p.y*samples.x+p.x]

func hard_surface(at:Vector3)->bool:
    return at.y>.3 or (surface_bits(at)&1)!=0
