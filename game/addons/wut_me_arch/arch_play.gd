extends "res://addons/wut_me_forum/forum_play.gd"
## ME 07 is a child scene. The original 06, Atlas V shortcut and world sources are never overwritten.
const ARCH_ART=preload("res://addons/wut_me_arch/arch.glb")
const ARCH_FONT=preload("res://addons/wut_me_arch/ME-Arch-Sans.otf")
const ARCH_SHADE=preload("res://addons/wut_me_arch/lime_finish.gdshader")
const ARCH_PANE=preload("res://addons/wut_me_arch/lime_glass.gdshader")
const ARCH_KIND={"lc_cream":0,"lc_pearl":0,"lc_lavender":0,"lc_tint":1,"lc_dark_glass":2}
const ARCH_HINT="G 大门  B 图书馆  J 弘毅楼  K 求实楼  T 实验楼  M 机电楼  N 弧廊  C 水泥楼  P 取景  Tab 换镜"
const ARCH_PIN="w265391739"
var arch:Dictionary={}
var arch_art:Node3D
var arch_labels:Array[Label3D]=[]
var arch_mats:Dictionary={}
var arch_active:=false
var arch_index:=0

func _create_perimeter(front:Dictionary)->void:
    # Called by forum_play after it registers the earlier architecture.
    # Replace only the middle 57.74m of the old north edge. One floor; no overlapping collision rings.
    var ring:Array=arch.extension
    assert(ring.size()==12 and forum.extension.size()==8)
    for i in range(8):
        assert(ring[i if i<3 else i+4]==forum.extension[i])
    front.forum_perimeter_xz=ring.duplicate(true)
    front.boundary=[labs.boundary[0],ring[4][1],labs.boundary[2],labs.boundary[3]]
    front.ground_envelope=labs.ground_envelope.duplicate()
    front.ground_envelope[1]=float(ring[4][1])-14.5
    campus.info.ground_envelope=front.ground_envelope.duplicate()
    campus._extend_ground()
    _unlink_body(campus.active_bounds)
    var body:StaticBody3D=campus._new_body("LimeCourtPerimeter",1)
    body.set_meta("evidence","game_slice_boundary_not_real_gate")
    campus.active_bounds=body
    for i in range(ring.size()):
        var a:Array=ring[i]
        var b:Array=ring[(i+1)%ring.size()]
        var v:=Vector3(a[0],1.7,a[1])
        var w:=Vector3(b[0],1.7,b[1])
        assert(is_equal_approx(v.x,w.x)!=is_equal_approx(v.z,w.z))
        campus._edge(body,(v+w)*.5,Vector3(absf(v.x-w.x)+.35,5.5,absf(v.z-w.z)+.35))

func _ready()->void:
    arch=JSON.parse_string(FileAccess.get_file_as_string("res://addons/wut_me_arch/arch.json"))
    assert(arch.schema=="wut.me.arch/0.7.0")
    super()
    assert(arch.origin_xz_m==forum.origin_xz_m and arch.gates.N==forum.gates.N)
    var retired:String=arch.buildings[ARCH_PIN].retired
    assert(labs.distant_proxies[ARCH_PIN].mesh==retired)
    var silhouette:=labs_art.find_child(retired,true,false) as MeshInstance3D
    assert(silhouette!=null and silhouette.visible)
    silhouette.hide()
    silhouette.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    labs.distant_proxies.erase(ARCH_PIN)
    removed_visuals.append(retired)
    var front:Dictionary=campus.frontage
    var save:Array=front.collisions
    front.collisions=arch.collisions
    campus._patch_collision()
    front.collisions=save
    var lamps:Array=front.art_lanterns
    front.art_lanterns=arch.local_lights
    _front_lamps()
    front.art_lanterns=lamps
    campus.info.lookouts.merge(arch.views)
    campus.info.routes.merge(arch.routes)
    front.portals.lime_C=arch.gates.C.point.duplicate()
    arch_art=_labs_insert(ARCH_ART,"ME_LimeCourtOverlay",Vector3.ZERO)
    for inst:MeshInstance3D in arch_art.find_children("*","MeshInstance3D",true,false):
        if inst.name==&"LC_Paving":inst.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
        if inst.name in [&"LC_Finework",&"LC_Service",&"LC_Leaves"]:
            inst.visibility_range_end=68. if inst.name==&"LC_Finework" else 111.
            inst.visibility_range_end_margin=12.
            inst.visibility_range_fade_mode=GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF
        for j in range(inst.mesh.get_surface_count()):
            var src:Material=inst.mesh.surface_get_material(j)
            if not src is BaseMaterial3D:continue
            var token:=str(src.resource_name)
            if not ARCH_KIND.has(token):continue
            if not arch_mats.has(token):
                var mat:=ShaderMaterial.new()
                mat.shader=ARCH_PANE if token=="lc_dark_glass" else ARCH_SHADE
                mat.set_shader_parameter("pigment",src.albedo_color)
                mat.set_shader_parameter("kind",ARCH_KIND[token])
                mat.set_shader_parameter("sky_atlas",campus.CLOUDS)
                arch_mats[token]=mat
            inst.set_surface_override_material(j,arch_mats[token])
    for pin:Dictionary in arch.labels:
        var l:=Label3D.new()
        l.text=pin.text
        l.font=ARCH_FONT
        l.font_size=144
        l.pixel_size=float(pin.size)/144.
        l.modulate=Color(pin.color)
        l.alpha_cut=Label3D.ALPHA_CUT_DISCARD
        l.double_sided=false
        l.outline_size=0
        l.shaded=false
        l.position=campus.xyz(pin.at)
        l.set_meta("evidence",pin.role)
        l.visibility_range_end=34. if pin.size<.1 else 67.
        l.visibility_range_end_margin=4.
        l.visibility_range_fade_mode=GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF
        campus.add_child(l)
        l.look_at(l.global_position+campus.global_basis*campus.xyz(pin.facing),Vector3.UP,true)
        arch_labels.append(l)
    _update_style(true)

func _update_style(force:bool=false)->void:
    var before:=last_grade
    super(force)
    if arch_mats.is_empty() or (before==last_grade and not force):return
    var dir:Vector3=lighting.sky_material.get_shader_parameter("sun_direction")
    for mat:ShaderMaterial in arch_mats.values():
        mat.set_shader_parameter("cinematic",cinematic)
        mat.set_shader_parameter("sun_dir",dir)
        mat.set_shader_parameter("night",lighting.night)
        mat.set_shader_parameter("dusk",lighting.dusk)

func _ui()->void:
    super()
    gate_hint.text=ARCH_HINT
    gate_hint.add_theme_font_override("font",ARCH_FONT)

func _at_lime(point:Vector3)->bool:
    return point.x> -60.34 and point.x< -2.6 and point.z< -528.55

func _select_shot()->void:
    if not arch_active:
        super()
        return
    var token:String=arch.views.keys()[arch_index%arch.views.size()]
    arch_index+=1
    var shot:Dictionary=arch.views[token]
    player.control_enabled=false
    player.visual.visible=false
    postcard.fov=shot.vertical_fov
    postcard.global_position=campus.xyz(shot.at)
    postcard.look_at(campus.xyz(shot.target),Vector3.UP)
    postcard.make_current()

func _arrival()->void:
    var gate:Dictionary=arch.gates.C
    arch_active=true
    arch_index=0
    forum_area=""
    scene_snap=false
    lab_postcards=false
    q_active=false
    player.control_enabled=true
    player.visual.visible=true
    player.camera.make_current()
    var origin:Vector3=campus.xyz(gate.point)
    var dir:Vector3=campus.xyz(gate.look)-(origin+Vector3.UP*player.focus_height)
    player.respawn(origin,atan2(-dir.x,-dir.z),atan2(dir.y,Vector2(dir.x,dir.z).length()))

func _unhandled_input(event:InputEvent)->void:
    if event is InputEventKey and event.pressed and not event.echo and (not test_mode or event.device==17):
        var code:int=event.physical_keycode if event.physical_keycode!=KEY_NONE else event.keycode
        if code==KEY_C:
            _arrival()
            get_viewport().set_input_as_handled()
            return
        if code in [KEY_G,KEY_B,KEY_J,KEY_K,KEY_T,KEY_M,KEY_N,KEY_R]:
            arch_active=false
            arch_index=0
            postcard.fov=old_postcard_fov
        elif code==KEY_P and not scene_snap:
            var here:=_at_lime(player.position)
            if here!=arch_active:arch_index=0
            arch_active=here
    super(event)

func _process(d:float)->void:
    super(d)
    if not is_instance_valid(landing) or scene_snap or frames%12!=0:return
    var pos:=player.position
    if not _at_lime(pos):return
    var title:="水泥混凝土实验楼 · 门厅"
    if pos.z< -554. and pos.x< -28. and pos.z> -578.:title="水泥楼 · 林荫小院"
    elif pos.z< -540.:title="水泥楼 · 北侧步道"
    landing.add_theme_font_override("font",ARCH_FONT)
    landing.text=title
    landmark_visits[title]=true
