extends "res://scripts/campus.gd"
## Optional NN07 extension. All edits are in this instance's in-memory manifest.
const ROOT_NN := "res://addons/wut_nn/"
var nn_data:Dictionary
var nn_active:=false
var north_ambient:ImageTexture
var lane_meshes:Dictionary={}

func _ready()->void:
    nn_data=JSON.parse_string(FileAccess.get_file_as_string(ROOT_NN+"patch.json"))
    nn_active=FileAccess.get_sha256("res://world/layout.json")==nn_data.get("base_layout_sha256","")
    if not nn_active:
        push_error("NN07 needs the pinned Hub06 manifest; loading the unaltered campus.")
        super._ready()
        return
    var img:=Image.create_from_data(1088,1152,false,Image.FORMAT_R8,FileAccess.get_file_as_bytes(ROOT_NN+"street_ao.dat"))
    img.generate_mipmaps()
    north_ambient=ImageTexture.create_from_image(img)
    super._ready()
    for stem in ["inn","edges","boulevard"]:
        var asset:PackedScene=load(ROOT_NN+stem+".glb")
        var instance:=asset.instantiate()
        _style(instance)
        add_child(instance)
        lane_meshes[stem]=instance
    for row in nn_data.labels:
        var label:=Label3D.new()
        label.font=preload("res://addons/wut_nn/Road-SC.otf")
        label.text=row[0]
        label.position=_v(row[1])
        label.pixel_size=row[2]
        label.font_size=int(row[3])
        label.rotation.y=row[4]
        label.modulate=Color(row[5])
        label.outline_size=0
        label.double_sided=false
        label.shaded=false
        label.alpha_cut=Label3D.ALPHA_CUT_OPAQUE_PREPASS
        label.texture_filter=BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
        label.visibility_range_end=74.
        label.visibility_range_end_margin=6.
        add_child(label)

func _material(original:Material)->Material:
    var mat:=super._material(original)
    if nn_active and mat is ShaderMaterial and original.resource_name in ["grass","pavers","asphalt"]:
        if mat.shader!=preload("res://addons/wut_nn/ground.gdshader"):
            mat.shader=preload("res://addons/wut_nn/ground.gdshader")
            mat.set_shader_parameter("finish",FINISH[original.resource_name])
            mat.set_shader_parameter("ambient_field",ambient_field)
            mat.set_shader_parameter("north_field",north_ambient)
    return mat

func _build_physics()->void:
    if nn_active:
        for table in ["boxes","posts"]:
            var indices:Array=nn_data.remove_rows if table=="boxes" else nn_data.remove_posts
            for i in range(indices.size()-1,-1,-1):
                manifest[table].remove_at(int(indices[i]))
            manifest[table].append_array(nn_data[table])
        for kind in nn_data.remove_instances:
            var indices:Array=nn_data.remove_instances[kind]
            for i in range(indices.size()-1,-1,-1):
                manifest.instances[kind].remove_at(int(indices[i]))
        for kind in nn_data.instances:
            manifest.instances[kind].append_array(nn_data.instances[kind])
        manifest.modes.plan.limits=nn_data.limits
        manifest.modes.plan.play=nn_data.play_bounds
        manifest.modes.plans[1]=nn_data.map
    super._build_physics()
