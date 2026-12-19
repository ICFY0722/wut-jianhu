extends Node3D
## Side scene, independent of main.tscn. Tested at baseline; shared V5 can provide its own LUT.
signal home_requested
const Player=preload("res://scripts/explorer.gd")
const LightRig=preload("res://campus_hub/east_sun.gd")
const Site=preload("res://addons/wut_me/me_site.gd")
const FONT=preload("res://addons/wut_me/ME-Sans.otf")
var player:=Player.new()
var world:=WorldEnvironment.new()
var sunlight:=DirectionalLight3D.new()
var lighting:=LightRig.new()
var campus:=Site.new()
var test_mode:=false
var testing:=false # Shared optional V5 rig compatibility.
var detailed:=true
var cinematic:=true
var status:Label
var landing:Label
var overlay:CanvasLayer
var frames:=0
var scene_snap:=false
var foot:AudioStreamPlayer3D
var air:AudioStreamPlayer
var step_count:=0
var respawns:=0
var step_clip:=false
var garden_lights:Array[OmniLight3D]=[]
var last_grade:=Vector2(-1.,-1.)
var postcard:=Camera3D.new()
var point_index:=0
var landmark_visits:Dictionary={}
const PANEL_COLOR:=Color("182333d9")
const INK:=Color("f1e7d2")
const ACCENT:=Color("e1c98d")
const FOCUS:=["front","glass","track"]

func _ready()->void:
    process_priority=24
    var a:=OS.get_cmdline_user_args()
    test_mode=a.has("--me-test")
    testing=test_mode
    cinematic=not a.has("--classic")
    detailed=not a.has("--me-low")
    player.test_mode=test_mode
    add_child(lighting)
    lighting.build(self)
    campus.name="MafangshanEastSite"
    add_child(campus)
    add_child(player)
    if lighting.has_method("connect_people"):
        var empty:=Node3D.new()
        lighting.call("connect_people",player.visual,empty)
        empty.free()
    _configure_quality()
    if lighting.has_method("set_cinematic"):lighting.call("set_cinematic",cinematic)
    lighting.set_time(1 if cinematic else 0,true)
    _real_lamps()
    _reset_spawn()
    if not test_mode:
        _sound()
        Input.mouse_mode=Input.MOUSE_MODE_CAPTURED
    player.footstep.connect(_step)
    postcard.name="EastPostcardCamera"
    postcard.fov=53.
    postcard.far=650.
    add_child(postcard)
    _ui()
    _update_style(true)

func _real_lamps()->void:
    for p in campus.info.art_lanterns:
        var lamp:=OmniLight3D.new()
        lamp.position=campus.xyz(p)
        lamp.light_color=Color("ffc58c")
        lamp.omni_range=7.1
        lamp.omni_attenuation=1.6
        lamp.light_specular=.26
        lamp.distance_fade_enabled=true
        lamp.distance_fade_begin=36.
        lamp.distance_fade_length=17.
        lamp.shadow_enabled=false
        add_child(lamp)
        garden_lights.append(lamp)

func _sound()->void:
    foot=AudioStreamPlayer3D.new()
    foot.volume_db=-13.5
    foot.max_distance=33.
    player.add_child(foot)
    air=AudioStreamPlayer.new()
    var loop:=preload("res://art/audio/garden.ogg").duplicate() as AudioStreamOggVorbis
    loop.loop=true
    air.stream=loop
    air.volume_db=-21.5
    add_child(air)
    air.play()

func _step(speed:float)->void:
    step_count+=1
    if not is_instance_valid(foot):return
    step_clip=not step_clip
    foot.stream=preload("res://art/audio/stone0.ogg") if step_clip else preload("res://art/audio/stone1.ogg")
    foot.pitch_scale=lerpf(.94,1.08,smoothstep(2.,6.2,speed))
    foot.play()

func _reset_spawn()->void:
    scene_snap=false
    player.control_enabled=true
    player.camera.make_current()
    player.respawn(campus.xyz(campus.info.spawn),float(campus.info.spawn_yaw),.09)
    respawns+=1

func _configure_quality()->void:
    lighting.detail(detailed)
    get_viewport().msaa_3d=Viewport.MSAA_4X if detailed else Viewport.MSAA_DISABLED
    last_grade=Vector2(-1,-1)

func _display_state()->String:
    return "%s  ·  %s  ·  %s"%[["晴日","夕照","夜景"][lighting.period],"剧场版光影" if cinematic else "原版光影","画质优先" if detailed else "流畅"]

func _update_style(force:bool=false)->void:
    var t:float=lighting.dusk
    var n:float=lighting.night
    var new:=Vector2(t,n)
    if not force and new==last_grade:return
    last_grade=new
    var direction:Vector3=lighting.sky_material.get_shader_parameter("sun_direction")
    if cinematic:
        # Venue-specific angle for photographed frontage. Physical sun and painted sky share it.
        var az:=lerpf(1.016,-.56,t)
        var el:=lerpf(.70,.218,t)
        direction=Vector3(sin(az)*cos(el),sin(el),cos(az)*cos(el)).slerp(Vector3(-.72,.541,.8).normalized(),n)
        sunlight.look_at(-direction,Vector3.UP)
        lighting.sky_material.set_shader_parameter("sun_direction",direction)
        var e:=world.environment
        e.tonemap_mode=Environment.TONE_MAPPER_FILMIC
        e.tonemap_exposure=lerpf(.99,1.07,t)*(1.-.055*n)
        e.tonemap_white=2.64
        e.glow_hdr_threshold=.99
        e.glow_bloom=.040
        e.ambient_light_color=Color("c7d6ff").lerp(Color("b4c3ed"),t).lerp(Color("9db8f2"),n)
        e.ambient_light_energy=lerpf(.50,.454,t)*(1.-.54*n)
        e.fog_density=lerpf(.00122,.00183,t)+n*.00122
        e.fog_light_color=Color("b8d2ec").lerp(Color("f0c1ab"),t).lerp(Color("484d6f"),n)
        e.fog_aerial_perspective=.12
        e.adjustment_saturation=lerpf(1.024,1.082,t)*(1.-.11*n)
        e.adjustment_contrast=1.034
        sunlight.light_energy=lerpf(1.39,2.79,t)*(1.-.816*n)
        sunlight.light_color=Color("fff3df").lerp(Color("ffc68d"),t).lerp(Color("97c3ff"),n)
        lighting.edge_sun_angle(lerpf(.68,.86,t) if detailed else 0.)
        sunlight.directional_shadow_max_distance=149. if detailed else 81.
    else:
        world.environment.tonemap_mode=Environment.TONE_MAPPER_LINEAR
        world.environment.tonemap_exposure=1.
        world.environment.adjustment_saturation=1.046
    for lamp in garden_lights:
        lamp.visible=t>.02
        lamp.light_energy=(.20+1.84*n)*t
    for item in campus.glasses:item.set_shader_parameter("cinematic",cinematic)
    campus.shade(t,n,direction)
    if is_instance_valid(status):status.text=_display_state()

func _panel(at:Vector2,bottom:bool=false)->VBoxContainer:
    var cap:=PanelContainer.new()
    var theme:=StyleBoxFlat.new()
    theme.bg_color=PANEL_COLOR
    theme.border_color=Color("bd9e6a75")
    theme.set_border_width_all(1)
    theme.set_corner_radius_all(9)
    theme.content_margin_left=20.
    theme.content_margin_right=20.
    theme.content_margin_top=12.
    theme.content_margin_bottom=12.
    cap.add_theme_stylebox_override("panel",theme)
    cap.mouse_filter=Control.MOUSE_FILTER_IGNORE
    var ve:=VBoxContainer.new()
    ve.add_theme_constant_override("separation",5)
    ve.mouse_filter=Control.MOUSE_FILTER_IGNORE
    overlay.add_child(cap)
    cap.add_child(ve)
    cap.position=at
    if bottom:
        # Stable anchoring under window resize.
        cap.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
        cap.offset_left=24
        cap.offset_top=-91
        cap.offset_bottom=-19
    return ve

func _label(s:String,px:int,tint:Color,box:VBoxContainer)->Label:
    var a:=Label.new()
    a.text=s
    a.add_theme_font_override("font",FONT)
    a.add_theme_font_size_override("font_size",px)
    a.add_theme_color_override("font_color",tint)
    a.mouse_filter=Control.MOUSE_FILTER_IGNORE
    box.add_child(a)
    return a

func _ui()->void:
    overlay=CanvasLayer.new()
    overlay.layer=8
    add_child(overlay)
    var box:=_panel(Vector2(24.,23.))
    _label("M E  /  马房山东院",15,ACCENT,box)
    landing=_label("东院体育馆 · 夕照广场",31,INK,box)
    status=_label(_display_state(),16,Color("c4d3db"),box)
    var tips:=_panel(Vector2.ZERO,true)
    _label("WASD 行走  Shift 跑步  滚轮 视距  L 昼夜  F7 光影  Q 画质  P 镜头  R 起点  H 隐藏"+("  F6 回鉴湖" if ResourceLoader.exists("res://main.tscn") else ""),15,INK,tips)
    _label("可游玩样段 · 非导航   |   地图数据 © OpenStreetMap contributors / ODbL 1.0",13,Color("b7c8cb"),tips)
    overlay.visible=not test_mode

func _shot()->void:
    scene_snap=not scene_snap
    if scene_snap:
        _select_shot()
    else:
        player.control_enabled=true
        player.visual.visible=true
        player.camera.make_current()

func _select_shot()->void:
    var key: String=FOCUS[point_index%FOCUS.size()]
    point_index+=1
    var shot:Dictionary=campus.info.lookouts[key]
    player.control_enabled=false
    player.visual.visible=false
    postcard.global_position=campus.xyz(shot.at)
    postcard.look_at(campus.xyz(shot.target),Vector3.UP)
    postcard.make_current()

func _unhandled_input(event:InputEvent)->void:
    if test_mode and event.device!=17:return
    if event is InputEventMouseButton and event.pressed and not test_mode and Input.mouse_mode==Input.MOUSE_MODE_VISIBLE:
        Input.mouse_mode=Input.MOUSE_MODE_CAPTURED
    if not event is InputEventKey or not event.pressed or event.echo:return
    var key:int=event.physical_keycode if event.physical_keycode!=KEY_NONE else event.keycode
    match key:
        KEY_L:lighting.set_time(lighting.period+1)
        KEY_F7:
            cinematic=not cinematic
            _configure_quality()
            if lighting.has_method("set_cinematic"):lighting.call("set_cinematic",cinematic)
            _update_style(true)
        KEY_Q:_switch_quality()
        KEY_R:_reset_spawn()
        KEY_H:overlay.visible=not overlay.visible
        KEY_V:player.set_close_up(not player.close_up)
        KEY_P:_shot()
        KEY_TAB:
            if scene_snap:_select_shot()
            else:return
        KEY_F6:
            get_viewport().set_input_as_handled()
            if home_requested.has_connections():home_requested.emit()
            elif not test_mode and ResourceLoader.exists("res://main.tscn"):get_tree().call_deferred("change_scene_to_file","res://main.tscn")
            return
        KEY_ESCAPE:
            if not test_mode:Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
        _:return
    get_viewport().set_input_as_handled()

func _switch_quality()->void:
    detailed=not detailed
    _configure_quality()
    _update_style(true)

func _physics_process(_d:float)->void:
    if player.global_position.y < -2.85:_reset_spawn()

func _process(_delta:float)->void:
    _update_style()
    frames+=1
    if frames%12!=0 or not is_instance_valid(landing) or scene_snap:return
    var pos:=player.position
    var area:="东院体育馆 · 夕照广场"
    if pos.z>=111.:area="东院体育场 · 八道田径场"
    elif pos.z < -74.:area="东院图书馆 · 南侧步道"
    elif pos.z < -25.:area="东院档案馆 · 馆前林荫"
    landing.text=area
    landmark_visits[area]=true

func _exit_tree()->void:
    if is_instance_valid(air):air.stop()
    if is_instance_valid(foot):foot.stop()
