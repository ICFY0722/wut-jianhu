extends "res://addons/wut_me_qiushi/qiushi_play.gd"
## Additive 05. Same Explorer, physics world, light rig and route keys.
const LAB_ART=preload("res://addons/wut_me_labs/labs.glb")
const LAB_FONT=preload("res://addons/wut_me_labs/ME-Labs-Sans.otf")
const LAB_LIGHT=preload("res://addons/wut_me_labs/labs_finish.gdshader")
const WEST_BODY=preload("res://addons/wut_mw_yifu/yifu_body.glb")
const WEST_DETAIL=preload("res://addons/wut_mw_yifu/yifu_fittings.glb")
const ART_TYPES={"lb_glass":0,"lb_rain":1,"lb_soft":2,"lb_lit":3,"lb_sidelight":4,
    "lb_plaster":5,"lb_warm":5,"lb_putty":5,"lb_chalk":5,"lb_ochre":5,"lb_brick":6,
    "lb_ground":7,"lb_stone":7,"lb_concrete":7,"lb_pier":7,"lb_green":8,
    "lb_jade":8,"lb_fiber":8,"yftile":9,"yfglass":0,"weststone":7,"mwlight":4,"lb_horizon":10}
const LAB_STILLS:Array[String]=["lab_rainline","lab_recess","lab_clockside","lab_coating","lab_optics","lab_skyline","lab_rotunda","lab_courtyard"]
const LAB_HELP="G 大门  B 图书馆  J 弘毅楼  K 求实楼  T 实验楼街区  P 取景  Tab 换镜"
var labs:Dictionary={}
var labs_art:Node3D
var labs_mats:Dictionary={}
var letters:Array[Label3D]=[]
var west_body:Node3D
var west_detail:Node3D
var lab_postcards:=false
var lab_index:=0

func _ready()->void:
    super()
    labs=JSON.parse_string(FileAccess.get_file_as_string("res://addons/wut_me_labs/labs.json"))
    assert(labs.schema=="wut.me.labs/0.5.0" and labs.origin_xz_m==campus.info.origin_xz_m)
    var front:Dictionary=campus.frontage
    assert(front.boundary==qiushi.boundary and front.ground_envelope==qiushi.ground_envelope)
    campus.info.lookouts.merge(labs.views)
    campus.info.routes.merge(labs.routes)
    front.portals.labs=labs.portal.duplicate()
    front.boundary=labs.boundary.duplicate()
    front.ground_envelope=labs.ground_envelope.duplicate()
    campus.info.ground_envelope=labs.ground_envelope.duplicate()
    campus._extend_ground()
    var prior:StaticBody3D=campus.active_bounds
    assert(prior.name==&"ExtendedSliceBoundary")
    campus.static_objects.erase(prior)
    campus.remove_child(prior)
    prior.queue_free()
    campus._replace_perimeter()
    var old_cells:Array=front.collisions
    front.collisions=labs.collisions
    campus._patch_collision()
    front.collisions=old_cells
    var old_lamps:Array=front.art_lanterns
    front.art_lanterns=labs.art_lanterns
    _front_lamps()
    front.art_lanterns=old_lamps
    labs_art=_labs_insert(LAB_ART,"ME_LabsOverlay",Vector3.ZERO)
    # The west base and our surface map use different local origins.
    # Bring back the exact two immutable authored meshes, not a competing tower.
    var offset:Vector3=campus.xyz(labs.buildings.w265390614.geometry_reuse.offset)
    west_body=_labs_insert(WEST_BODY,"YifuBodyFromHub",offset)
    west_detail=_labs_insert(WEST_DETAIL,"YifuDetailFromHub",offset)
    for row:Dictionary in labs.labels:
        var sign:=Label3D.new()
        sign.text=str(row.text)
        sign.font=LAB_FONT
        sign.font_size=144
        sign.pixel_size=float(row.size)/144.
        sign.modulate=Color(str(row.color))
        sign.outline_size=0
        sign.alpha_cut=Label3D.ALPHA_CUT_DISCARD
        sign.shaded=not row.has("entry") # game guide lettering stays legible at dusk
        sign.double_sided=false
        sign.position=campus.xyz(row.at)
        sign.set_meta("evidence",str(row.role))
        campus.add_child(sign)
        sign.look_at(sign.global_position+campus.global_basis*campus.xyz(row.facing),Vector3.UP,true)
        letters.append(sign)
    _update_style(true)

func _labs_insert(art:PackedScene,tag:String,origin:Vector3)->Node3D:
    var layer:=art.instantiate() as Node3D
    layer.name=tag
    layer.position=origin
    campus.add_child(layer)
    var instances:=layer.find_children("*","MeshInstance3D",true,false)
    if layer is MeshInstance3D:instances.append(layer)
    for inst:MeshInstance3D in instances:
        if inst.name==&"ME_LB_Ground" or str(inst.name).begins_with("ME_LB_Distance_"):
            inst.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
        campus._decorate(inst)
        for i in range(inst.mesh.get_surface_count()):
            var src:Material=inst.mesh.surface_get_material(i)
            if not src is BaseMaterial3D:continue
            var key0:=str(src.resource_name)
            if not ART_TYPES.has(key0):
                if key0 in ["mwbronze","westroof"]:
                    var plain:=src.duplicate() as BaseMaterial3D
                    plain.vertex_color_use_as_albedo=true
                    inst.set_surface_override_material(i,plain)
                continue
            if not labs_mats.has(key0):
                var m:=ShaderMaterial.new()
                m.shader=LAB_LIGHT
                m.set_shader_parameter("sky_atlas",campus.CLOUDS)
                m.set_shader_parameter("ink",src.albedo_color)
                m.set_shader_parameter("kind",ART_TYPES[key0])
                labs_mats[key0]=m
            inst.set_surface_override_material(i,labs_mats[key0])
    return layer

func _update_style(force:bool=false)->void:
    var old_grade:=last_grade
    super(force)
    if labs_mats.is_empty() or (old_grade==last_grade and not force):return
    var ray:Vector3=lighting.sky_material.get_shader_parameter("sun_direction")
    for m:ShaderMaterial in labs_mats.values():
        m.set_shader_parameter("cinematic",cinematic)
        m.set_shader_parameter("sun_dir",ray)
        m.set_shader_parameter("dusk",lighting.dusk)
        m.set_shader_parameter("night",lighting.night)

func _ui()->void:
    super()
    gate_hint.text=LAB_HELP
    gate_hint.add_theme_font_override("font",LAB_FONT)

func _select_shot()->void:
    if not lab_postcards:
        super()
        return
    var token:=LAB_STILLS[lab_index%LAB_STILLS.size()]
    lab_index+=1
    var shot:Dictionary=campus.info.lookouts[token]
    player.control_enabled=false
    player.visual.visible=false
    postcard.global_position=campus.xyz(shot.at)
    postcard.look_at(campus.xyz(shot.target),Vector3.UP)
    postcard.make_current()

func _on_lab_street(where:Vector3)->bool:
    if where.x>106. and where.z< -365.:return true
    return where.z+.188*where.x< (-383.21 if where.x>60. else -385.38)

func _unhandled_input(event:InputEvent)->void:
    if event is InputEventKey and event.pressed and not event.echo and (not test_mode or event.device==17):
        var code:int=event.physical_keycode if event.physical_keycode!=KEY_NONE else event.keycode
        if code==KEY_T:
            scene_snap=false
            lab_postcards=true
            q_active=false
            lab_index=0
            player.control_enabled=true
            player.visual.visible=true
            player.camera.make_current()
            var pos:Vector3=campus.xyz(labs.portal)
            var goal:Vector3=campus.xyz(labs.look_target)-(pos+Vector3.UP*player.focus_height)
            player.respawn(pos,atan2(-goal.x,-goal.z),atan2(goal.y,Vector2(goal.x,goal.z).length()))
            get_viewport().set_input_as_handled()
            return
        if code in [KEY_G,KEY_B,KEY_J,KEY_K,KEY_R]:
            lab_postcards=false
        if code==KEY_P and not scene_snap:
            var street:=_on_lab_street(player.position)
            if street and not lab_postcards:lab_index=0
            lab_postcards=street
    super(event)

func _process(d:float)->void:
    super(d)
    if not is_instance_valid(landing) or scene_snap or frames%12!=0 or labs.is_empty():return
    var p:=player.position
    if not _on_lab_street(p):return
    var v:=p.z+.188*p.x
    var place:="东院 · 实验楼街区"
    if p.x< -227.:place="珞狮路 · 西院远景"
    elif p.x< -158.:place="马房山大厦 · 弧廊"
    elif p.x< -28.:
        if v< -428.:place="东院 · 实验楼后街"
        elif v< -411.5 and p.x> -77.:place="东院 · 窄巷"
        else:place="东院综合实验楼 · 街前"
    elif p.x<22.:place="材料涂层实验室 · 前庭"
    elif p.x<60.:place="东院 · 林间步道"
    elif p.x<106.:place="老光纤楼2 · 前庭"
    else:place="东院 · 外围街区"
    landing.add_theme_font_override("font",LAB_FONT)
    landing.text=place
    landmark_visits[place]=true
