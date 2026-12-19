extends "res://addons/wut_me_academic/academic_play.gd"
## One root, one Explorer, one connected Jolt world. No secondary lobby or scene reload.
const Q_SUN=preload("res://addons/wut_me_qiushi/qiushi_sun.gd")
const Q_ART=preload("res://addons/wut_me_qiushi/qiushi.glb")
const Q_FONT=preload("res://addons/wut_me_qiushi/ME-Qiushi-Sans.otf")
const Q_NORTH=preload("res://addons/wut_me_qiushi/qs01_entry.gd")
const Q_LIGHT=preload("res://addons/wut_me_qiushi/qiushi_light.gdshader")
const Q_KINDS={"qs_window":0,"qs_sky":0,"qs_interior":1,"qs_frost":2,"qs_lamp":3,"qs_water":4}
const Q_POINTS:Array[String]=["qs_reflection","qs_sunset","qs_west","qs_north","qs_atrium","qs_east","qs_portal"]
const Q_TEXT="G 大门   B 图书馆   J 弘毅楼   K 求实楼   P 取景   Tab 换镜"
var qiushi:Dictionary
var qiushi_art:Node3D
var qs01:Node3D
var qiushi_mats:Dictionary={}
var q_shot:=0
var q_active:=false

func _ready()->void:
    if lighting.get_script()==preload("res://scripts/lighting.gd"):
        # Keep the original node. Hub uses a sibling script with a narrower
        # static type; only standalone East 0.3.2 needs this blend callback.
        lighting.set_script(Q_SUN)
    super()
    qiushi=JSON.parse_string(FileAccess.get_file_as_string("res://addons/wut_me_qiushi/qiushi.json"))
    assert(qiushi.schema=="wut.me.qiushi/0.4.0" and qiushi.origin_xz_m==campus.info.origin_xz_m)
    var front:Dictionary=campus.frontage
    campus.info.lookouts.merge(qiushi.views)
    campus.info.routes.merge(qiushi.routes)
    front.portals.qiushi=qiushi.portal.duplicate()
    front.boundary=qiushi.boundary.duplicate()
    front.ground_envelope=qiushi.ground_envelope.duplicate()
    campus.info.ground_envelope=qiushi.ground_envelope.duplicate()
    campus._extend_ground()
    var prior:StaticBody3D=campus.active_bounds
    assert(prior.name==&"ExtendedSliceBoundary")
    campus.static_objects.erase(prior)
    campus.remove_child(prior)
    prior.queue_free()
    campus._replace_perimeter()
    qiushi_art=Q_ART.instantiate()
    qiushi_art.name="ME_QiushiOverlay"
    campus.add_child(qiushi_art)
    var candidate=Q_NORTH.new()
    if candidate.prepare(self,qiushi_art,qiushi.collisions):qs01=candidate
    else:
        candidate.free()
        push_warning("QS01: source mismatch; kept original north glass closed.")
    var inherited:Array=front.collisions
    front.collisions=qs01.edited_cells if is_instance_valid(qs01) else qiushi.collisions
    campus._patch_collision()
    front.collisions=inherited
    var old_lights:Array=front.art_lanterns
    front.art_lanterns=qiushi.art_lanterns
    _front_lamps()
    front.art_lanterns=old_lights
    for inst:MeshInstance3D in qiushi_art.find_children("*","MeshInstance3D",true,false):
        if inst.name==&"ME_QS_Land":
            inst.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
        campus._decorate(inst)
        for i in range(inst.mesh.get_surface_count()):
            var mat:Material=inst.mesh.surface_get_material(i)
            if not mat is BaseMaterial3D:continue
            var name0:=str(mat.resource_name)
            if not Q_KINDS.has(name0):continue
            if not qiushi_mats.has(name0):
                var shader:=ShaderMaterial.new()
                shader.shader=Q_LIGHT
                shader.set_shader_parameter("sky_atlas",campus.CLOUDS)
                shader.set_shader_parameter("base_tint",mat.albedo_color)
                shader.set_shader_parameter("kind",Q_KINDS[name0])
                qiushi_mats[name0]=shader
            inst.set_surface_override_material(i,qiushi_mats[name0])
    if is_instance_valid(qs01):campus.add_child(qs01)
    _update_style(true)

func _update_style(force:bool=false)->void:
    var old_grade:=last_grade
    super(force)
    if qiushi_mats.is_empty() or (old_grade==last_grade and not force):return
    var dir:Vector3=lighting.sky_material.get_shader_parameter("sun_direction")
    lighting.sky_material.set_shader_parameter("cinematic",cinematic)
    for shader:ShaderMaterial in qiushi_mats.values():
        shader.set_shader_parameter("cinematic",cinematic)
        shader.set_shader_parameter("sun_dir",dir)
        shader.set_shader_parameter("dusk",lighting.dusk)
        shader.set_shader_parameter("night",lighting.night)

func _ui()->void:
    super()
    gate_hint.text=Q_TEXT
    gate_hint.add_theme_font_override("font",Q_FONT)

func _select_shot()->void:
    if not q_active:
        super()
        return
    var token:=Q_POINTS[q_shot%Q_POINTS.size()]
    q_shot+=1
    var shot:Dictionary=campus.info.lookouts[token]
    player.control_enabled=false
    player.visual.visible=false
    postcard.global_position=campus.xyz(shot.at)
    postcard.look_at(campus.xyz(shot.target),Vector3.UP)
    postcard.make_current()

func _unhandled_input(event:InputEvent)->void:
    if event is InputEventKey and event.pressed and not event.echo and (not test_mode or event.device==17):
        var code:int=event.physical_keycode if event.physical_keycode!=KEY_NONE else event.keycode
        if code==KEY_K:
            scene_snap=false
            q_active=true
            q_shot=0
            player.control_enabled=true
            player.visual.visible=true
            player.camera.make_current()
            var pos:Vector3=campus.xyz(qiushi.portal)
            var direction:Vector3=campus.xyz(qiushi.look_target)-(pos+Vector3.UP*player.focus_height)
            player.respawn(pos,atan2(-direction.x,-direction.z),atan2(direction.y,Vector2(direction.x,direction.z).length()))
            get_viewport().set_input_as_handled()
            return
        if code in [KEY_G,KEY_B,KEY_J,KEY_R]:q_active=false
        if code==KEY_P and not scene_snap:
            var near:=player.position.z< -242. and player.position.x> -214.
            if near and not q_active:q_shot=0
            q_active=near
    super(event)

func _process(d:float)->void:
    super(d)
    if not is_instance_valid(landing) or scene_snap or frames%12!=0 or qiushi.is_empty():return
    var p:=player.position
    if p.z>=-242.:return
    var u:float=(p-campus.xyz(qiushi.facade_basis.origin)).dot(campus.xyz(qiushi.facade_basis.tangent))
    var v:float=(p-campus.xyz(qiushi.facade_basis.origin)).dot(campus.xyz(qiushi.facade_basis.normal))
    var place:="马房山东院 · 北侧步道"
    if u>171. and v>48.:place="东十舍 · 东侧步道"
    elif u< -53. and v>7.:place="东院七舍 · 林间小路"
    elif u< -15. or u>148.:place="马房山东院 · 北侧步道"
    elif absf(u-6.67)<5.44 and v>25. and v<44.:place="求实楼 · 西连廊"
    elif absf(u-87.12)<4.67 and v>25. and v<44.:place="求实楼 · 东连廊"
    elif v<23. and u>10. and u<83.:place="求实楼 · 北广场"
    elif v<22.:place="求实楼 · 北侧步道"
    elif u<13.:place="武工路 · 林荫步道"
    elif u>74.:place="求实楼 · 东侧步道"
    elif v<53.:place="求实楼 · 南门厅"
    else:place="求实楼 · 南庭水景"
    landing.add_theme_font_override("font",Q_FONT)
    landing.text=place
    landmark_visits[place]=true
