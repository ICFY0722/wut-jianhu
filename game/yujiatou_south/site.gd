extends "res://yujiatou/site.gd"
## Maritime ward, Y01 and Y02 local entrances. Other scenes retain their authored boundaries.
const SOUTH_PATH := "res://yujiatou_south/"
const DETAIL_COAT := preload("res://yujiatou_south/detail.gdshader")
const SOUTH_FINISH := {"skyglass":0,"stone_mark":1,"canopy_roof":2,"canopy":3}
var south_lamps:Array[OmniLight3D]=[]
var decor_materials:Dictionary={}
var released_seam:=false

func _ready()->void:
    name="MaritimeCorridor"
    manifest=JSON.parse_string(FileAccess.get_file_as_string(SOUTH_PATH+"south.json"))
    var mask:Array=manifest.ground_mask
    extent=Vector2(mask[0],mask[1])
    density=float(mask[2])
    samples=Vector2i(int(mask[3]),int(mask[4]))
    surface_mask=FileAccess.get_file_as_bytes(SOUTH_PATH+"surface.dat")
    var ao:=FileAccess.get_file_as_bytes(SOUTH_PATH+"ambient.dat")
    assert(ao.size()==samples.x*samples.y and surface_mask.size()==ao.size())
    var ambient:=Image.create_from_data(samples.x,samples.y,false,Image.FORMAT_R8,ao)
    ambient.generate_mipmaps()
    ambient_field=ImageTexture.create_from_image(ambient)
    body.name="MaritimeMasonry"
    barriers.name="MaritimeLimits"
    barriers.collision_layer=2
    add_child(exhibit)
    exhibit.add_child(exhibit_body)
    exhibit_body.collision_layer=0
    add_child(body)
    add_child(barriers)
    var planetarium:=preload("res://yujiatou_south/planetarium_entry.gd").new()
    var target:Node3D=load(SOUTH_PATH+"w1216414494.glb").instantiate()
    planetarium.prepare(manifest,target)
    add_child(planetarium)
    var maritime:=preload("res://yujiatou_south/maritime_entrance.gd").new()
    var hall:Node3D=load(SOUTH_PATH+"w158654391.glb").instantiate()
    maritime.prepare(manifest,hall)
    add_child(maritime)
    _build_physics()
    var terrace:=preload("res://yujiatou_south/library_y04.gd").new()
    var library:=terrace.prepare(manifest,body)
    if library:add_child(terrace)
    else:terrace.free()
    for key:String in manifest.mesh_keys:
        var obj:Node3D
        if key=="w158662297" and library:obj=library
        else:obj=target if key=="w1216414494" else (hall if key=="w158654391" else load(SOUTH_PATH+key+".glb").instantiate())
        obj.name=key
        _style(obj)
        add_child(obj)
        buildings[key]=obj
        if key=="w1216414494":planetarium.finish(obj)
        if key=="w158654391":maritime.finish(hall)
    for key:String in manifest.instances:_instances(key,manifest.instances[key])
    _letters()
    if library:terrace.caption(text_nodes[0])
    _lighting()

func _material(original:Material)->Material:
    if not original:return null
    var k:=original.resource_name
    if not SOUTH_FINISH.has(k):return super._material(original)
    if style_cache.has(k):return style_cache[k]
    var mat:=ShaderMaterial.new()
    mat.resource_name=k
    mat.shader=DETAIL_COAT
    mat.set_shader_parameter("finish",SOUTH_FINISH[k])
    style_cache[k]=mat
    decor_materials[k]=mat
    return mat

func _letters()->void:
    for rec:Array in manifest.signs:
        var text:=MeshInstance3D.new()
        var glyph:=TextMesh.new()
        glyph.font=preload("res://campus_hub/Hub-Sans.otf")
        glyph.font_size=90
        glyph.pixel_size=float(rec[3])*.1
        glyph.depth=float(rec[5])
        glyph.text=rec[0]
        glyph.curve_step=.95
        var mat:=StandardMaterial3D.new()
        mat.albedo_color=Color(rec[4])
        mat.roughness=.79
        mat.metallic=.015
        glyph.material=mat
        text.mesh=glyph
        text.rotation.y=float(rec[2])
        text.position=_v(rec[1])-text.basis*glyph.get_aabb().get_center()
        add_child(text)
        text_nodes.append(text)

func _lighting()->void:
    for at:Array in manifest.lamps:
        var lamp:=OmniLight3D.new()
        lamp.position=Vector3(at[0],at[1],at[2])
        lamp.light_color=Color(at[4])
        lamp.omni_range=float(at[3])
        lamp.omni_attenuation=1.43
        lamp.shadow_enabled=false
        lamp.light_specular=.16
        lamp.distance_fade_enabled=true
        lamp.distance_fade_begin=30.
        lamp.distance_fade_length=16.
        south_lamps.append(lamp)
        add_child(lamp)

func attach_to(legacy)->bool:
    # Do not change any authored collision other than the one old sample-limit seam.
    # Match its precise extent, position, orientation and thickness before dropping the guard.
    var matches:Array[CollisionShape3D]=[]
    for p:CollisionShape3D in legacy.barriers.get_children():
        if p.shape is not BoxShape3D:continue
        var box:BoxShape3D=p.shape
        if absf(p.position.z-float(manifest.legacy_open_run_z))<.001 and box.size.x>222.9 and box.size.x<223.1 and absf(box.size.z-.33)<.001 and is_zero_approx(p.rotation.y):
            matches.append(p)
    if matches.size()!=1:
        push_error("Yujiatou south requires the unchanged v0.1.1 limit seam")
        return false
    matches.front().set_deferred("disabled",true)
    released_seam=true
    return true

func join_light(rig)->void:
    var merged:Dictionary=rig.materials.duplicate()
    for k:String in style_cache:
        merged["south/"+k]=style_cache[k]
    rig.materials=merged
    for k:String in ["paint","pavers","grass","asphalt","trim","granite"]:
        if style_cache.has(k):rig.contact.append(style_cache[k])
    for k:String in ["glass","skyglass"]:
        if style_cache.has(k):style_cache[k].set_shader_parameter("sky_image",rig.sky_texture)
    # The ward joins after the rig's first _apply. Initialise the inherited
    # glass at the current sun and time before the first rendered frame.
    var pane=style_cache.get("glass")
    if pane is ShaderMaterial and pane.shader==COAT:
        rig.sync_heritage(pane,rig.sky_material.get_shader_parameter("sun_direction"),rig.dusk)
    update_light(rig)

func update_light(rig)->void:
    var a:float=rig.dusk
    var n:float=rig.night
    var ambient:=smoothstep(.46,.97,a)
    for lamp:OmniLight3D in south_lamps:
        lamp.visible=ambient>.004
        lamp.light_energy=(2.19+2.48*n)*ambient
    for mat:ShaderMaterial in decor_materials.values():
        mat.set_shader_parameter("dusk",a)
        mat.set_shader_parameter("cinematic",rig.cinematic)
        mat.set_shader_parameter("night",n)
        mat.set_shader_parameter("sun_direction",rig.sun.global_basis.z.normalized())
        mat.set_shader_parameter("warm_grade",rig.warm_grade)

func _instances(key: String, transforms: Array) -> void:
    # Ignore cached subresources so styling the south trees cannot restyle the legacy trees.
    var scene:=ResourceLoader.load("res://art/props/" + key + ".glb","PackedScene",ResourceLoader.CACHE_MODE_IGNORE_DEEP) as PackedScene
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


