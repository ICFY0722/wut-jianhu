extends Node3D
## Additive scene: no changes to main, guide, assets or global footprint on existing campus scenes.
const Explorer=preload("res://scripts/explorer.gd")
const LightRig=preload("res://scripts/lighting.gd")
const Site=preload("res://addons/wut_mw_library/site.gd")
const WEST_SKY=preload("res://addons/wut_mw_library/sky.gdshader")
const CLOUDS=preload("res://art/sky/summer.png")
const FONT=preload("res://campus_hub/Hub-Sans.otf")
var player:=Explorer.new()
var campus:=Site.new()
var sunlight:=DirectionalLight3D.new()
var world:=WorldEnvironment.new()
var testing:=false
var lighting:=LightRig.new()
var cinematic:=true
var high_quality:=true
var hud:Control
var context_label:Label
var foot:AudioStreamPlayer3D
var ambient:AudioStreamPlayer
var grade_sky:ShaderMaterial
var original_sky:ShaderMaterial
var last_light:=Vector3(-1.,-1.,-1.)
var last_sun:=Vector3.DOWN
var stride:=0
var step_count:=0
var fall_resets:=0

func _ready()->void:
    testing=OS.get_cmdline_user_args().has("--mw-test")
    cinematic=not OS.get_cmdline_user_args().has("--classic")
    high_quality=not OS.get_cmdline_user_args().has("--mw-low")
    add_child(lighting)
    lighting.build(self)
    original_sky=lighting.sky_material
    grade_sky=ShaderMaterial.new()
    grade_sky.shader=WEST_SKY
    grade_sky.set_shader_parameter("clouds",CLOUDS)
    add_child(campus)
    lighting.connect_materials(campus.style_cache)
    player.test_mode=testing
    add_child(player)
    if lighting.has_method("connect_people"):
        var empty_crowd:=Node3D.new()
        lighting.call("connect_people",player.visual,empty_crowd)
        empty_crowd.free()
    player.footstep.connect(_step)
    if not testing:_soundscape()
    lighting.detail(high_quality)
    lighting.set_time(1,true)
    if lighting.has_method("set_cinematic"):lighting.call("set_cinematic",cinematic)
    _reset_player()
    _sync_lighting()
    _hud()
    if not testing:Input.mouse_mode=Input.MOUSE_MODE_CAPTURED

    if OS.get_cmdline_user_args().has("--c06-next-page") and scene_file_path=="res://mafangshan_west_library.tscn":
        var atlas:=get_node_or_null("/root/WutCampusHub")
        if atlas!=null and atlas.has_signal("reached"):
            atlas.connect("reached",_c06_arrived,CONNECT_ONE_SHOT)

func _c06_arrived(id:String,scene:Node)->void:
    # Other West scenes share this class; only the actual Atlas6 arrival qualifies.
    if id!="MWL" or scene!=self or not is_instance_valid(campus.reading_foyer) or not campus.reading_foyer.active:
        return
    var helper:="res://addons/wut_c06/next_page.gd"
    if not ResourceLoader.exists(helper):
        return
    var page:=load(helper) as Script
    if page==null or not page.can_instantiate():
        return
    var guest:Node3D=page.new()
    guest.name="NextPageC06"
    campus.reading_foyer.add_child(guest)
    guest.call("connect_scene",self,get_node("/root/WutCampusHub"))

func _reset_player()->void:
    var s:Array=campus.data.local_spawn
    player.respawn(Vector3(s[0],s[1],s[2]),campus.data.spawn_yaw,.015)

func _soundscape()->void:
    foot=AudioStreamPlayer3D.new()
    foot.volume_db=-14.
    foot.max_distance=48.
    player.add_child(foot)
    ambient=AudioStreamPlayer.new()
    var source:AudioStreamOggVorbis=load("res://art/audio/garden.ogg")
    var loop:=source.duplicate() as AudioStreamOggVorbis
    loop.loop=true
    ambient.stream=loop
    ambient.volume_db=-19.
    add_child(ambient)
    ambient.play()

func _step(speed:float)->void:
    step_count+=1
    if not is_instance_valid(foot):return
    foot.stream=preload("res://art/audio/stone0.ogg") if stride%2==0 else preload("res://art/audio/stone1.ogg")
    foot.pitch_scale=lerpf(.92,1.08,smoothstep(2.,6.2,speed))
    stride+=1
    foot.play()

func _label(kind:String,px:int,tint:Color)->Label:
    var label:=Label.new()
    label.text=kind
    label.add_theme_font_override("font",FONT)
    label.add_theme_font_size_override("font_size",px)
    label.add_theme_color_override("font_color",tint)
    label.add_theme_color_override("font_outline_color",Color("1c2b39b0"))
    label.add_theme_constant_override("outline_size",2)
    label.mouse_filter=Control.MOUSE_FILTER_IGNORE
    return label

func _panel(container:Control,outline:Color,fill:Color)->PanelContainer:
    var box:=PanelContainer.new()
    var theme:=StyleBoxFlat.new()
    theme.bg_color=fill
    theme.set_corner_radius_all(13)
    theme.set_border_width_all(1)
    theme.border_color=outline
    theme.content_margin_left=20
    theme.content_margin_right=20
    theme.content_margin_top=12
    theme.content_margin_bottom=13
    box.add_theme_stylebox_override("panel",theme)
    box.mouse_filter=Control.MOUSE_FILTER_IGNORE
    container.add_child(box)
    return box

func _hud()->void:
    var level:=CanvasLayer.new()
    add_child(level)
    hud=Control.new()
    level.add_child(hud)
    hud.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    hud.mouse_filter=Control.MOUSE_FILTER_IGNORE
    var marker:=_panel(hud,Color("ddcb9072"),Color("182c36dd"))
    marker.position=Vector2(28,30)
    var v:=VBoxContainer.new()
    v.add_theme_constant_override("separation",3)
    v.mouse_filter=Control.MOUSE_FILTER_IGNORE
    marker.add_child(v)
    v.add_child(_label("M W   /   马房山西院",16,Color("e9d4aa")))
    v.add_child(_label("图书馆 · 腾飞西路",31,Color("fff4d8")))
    context_label=_label("夕照   ·   电影光影",17,Color("c5dadc"))
    v.add_child(context_label)
    var footer:=_panel(hud,Color("d3cba372"),Color("172734c8"))
    footer.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
    footer.offset_left=28
    footer.offset_bottom=-26
    footer.offset_top=-100
    var bottom:=VBoxContainer.new()
    bottom.mouse_filter=Control.MOUSE_FILTER_IGNORE
    footer.add_child(bottom)
    bottom.add_child(_label("WASD 步行    Shift 跑步    L 时段    F7 光影    Q 画质    R 返回起点    F6 回鉴湖    H 隐藏界面",16,Color("f2ebda")))
    bottom.add_child(_label("切片原型 · 非导航   |   地图数据 © OpenStreetMap contributors (ODbL 1.0)",13,Color("bbd0d4")))
    hud.visible=not testing
    _display_mode()

func _display_mode()->void:
    if is_instance_valid(context_label):
        context_label.text="%s   ·   %s   ·   %s" % [["晴日","夕照","夜景"][lighting.period],
                "电影光影" if cinematic else "经典光影","精致" if high_quality else "流畅"]

func _unhandled_input(event:InputEvent)->void:
    if testing and event.device!=17:return
    if event is InputEventMouseButton and event.pressed and not testing and Input.mouse_mode==Input.MOUSE_MODE_VISIBLE:
        Input.mouse_mode=Input.MOUSE_MODE_CAPTURED
    if not event is InputEventKey or not event.pressed or event.echo:return
    var k:int=event.physical_keycode if event.physical_keycode!=KEY_NONE else event.keycode
    match k:
        KEY_L:lighting.set_time(lighting.period+1)
        KEY_F7:
            cinematic=not cinematic
            if lighting.has_method("set_cinematic"):lighting.call("set_cinematic",cinematic)
            else:
                var env:=world.environment
                env.glow_hdr_threshold=.96
                env.adjustment_saturation=1.046
                env.tonemap_white=1.
                lighting.call("_apply", lighting.dusk)
        KEY_Q:
            high_quality=not high_quality
            lighting.detail(high_quality)
            last_light=Vector3(-1.,-1.,-1.)
            get_viewport().msaa_3d=Viewport.MSAA_4X if high_quality else Viewport.MSAA_DISABLED
        KEY_H:hud.visible=not hud.visible
        KEY_R:_reset_player()
        KEY_V:player.set_close_up(not player.close_up)
        KEY_ESCAPE:
            if not testing:Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
        KEY_F6:
            if not testing:
                get_viewport().set_input_as_handled()
                prepare_departure()
                get_tree().call_deferred("change_scene_to_file","res://main.tscn")
            return
        _:return
    _display_mode()
    get_viewport().set_input_as_handled()

func _sync_lighting()->void:
    var t:float=lighting.dusk
    var night:float=lighting.night
    var direction:Vector3=original_sky.get_shader_parameter("sun_direction")
    var signature:=Vector3(t,night,1. if cinematic else 0.)
    if signature==last_light and (not cinematic or sunlight.global_basis.z.dot(last_sun)>.999999):return
    last_light=signature
    if cinematic:
        # West frontage has a different bearing from Aite. A scene-level sunset
        # orientation lights the yellow plaster while trees cast long shadows.
        var az:=lerpf(1.038,-.955,t)
        var el:=lerpf(.70,.235,t)
        direction=Vector3(sin(az)*cos(el),sin(el),cos(az)*cos(el)).slerp(Vector3(-.72,.541,.8).normalized(),night)
        sunlight.look_at(-direction,Vector3.UP)
        grade_sky.set_shader_parameter("sun_direction",direction)
        grade_sky.set_shader_parameter("dusk",t)
        grade_sky.set_shader_parameter("night",night)
        if world.environment.sky.sky_material!=grade_sky:world.environment.sky.sky_material=grade_sky
        var env:=world.environment
        env.tonemap_mode=Environment.TONE_MAPPER_FILMIC
        env.tonemap_exposure=lerpf(.99,1.09,t)*(1.-.068*night)
        env.tonemap_white=2.68
        env.glow_hdr_threshold=1.04
        env.ambient_light_color=Color("bfd4ff").lerp(Color("a7b9e0"),t)
        env.ambient_light_energy=lerpf(.50,.43,t)*(1.-.54*night)
        env.fog_density=lerpf(.00118,.00188,t)+night*.00073
        env.adjustment_saturation=1.055
        sunlight.light_energy=lerpf(1.38,2.43,t)*(1.-.80*night)
        sunlight.light_color=Color("fff0d7").lerp(Color("ffd096"),t).lerp(Color("96c5ff"),night)
    else:
        # The rig's time remains intact; only the grade is toggled. Existing
        # projects with V5 handle their own LUT; this also supports classic V4.
        if world.environment.sky.sky_material!=original_sky:world.environment.sky.sky_material=original_sky
        world.environment.tonemap_mode=Environment.TONE_MAPPER_LINEAR
        world.environment.tonemap_exposure=1.
    last_sun=direction
    campus.sync_surfaces(t,night,direction,cinematic)

func _process(_dt:float)->void:
    if not is_instance_valid(campus) or campus.data.is_empty():return
    _sync_lighting()

func _physics_process(_dt:float)->void:
    if not is_instance_valid(campus) or campus.data.is_empty():return
    if player.position.y<-.90:
        fall_resets+=1
        _reset_player()

func prepare_departure()->void:
    if is_instance_valid(foot):foot.stop()
    if is_instance_valid(ambient):ambient.stop()
    # Detach geometry before releasing its shader resources. Keep shared
    # existing campus assets packaged and unmodified.
    for item:MeshInstance3D in find_children("*","MeshInstance3D",true,false):
        if item.mesh==null:continue
        for i in item.mesh.get_surface_count():
            if item.get_surface_override_material(i)!=null:item.set_surface_override_material(i,null)
    for batch:MultiMeshInstance3D in campus.find_children("*","MultiMeshInstance3D",true,false):
        batch.multimesh=null
