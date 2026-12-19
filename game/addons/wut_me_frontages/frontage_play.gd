extends "res://addons/wut_me/me_play.gd"
## F6 signal, default location, Godot player and old East tour remain inherited and compatible.
const FrontageSite=preload("res://addons/wut_me_frontages/frontage_site.gd")
const GateFont=preload("res://addons/wut_me_frontages/ME-Frontage-Sans.otf")
const SCENIC_POINTS:Array[String]=["front","gate","archive","courtyard","glass","track"]
var gate_hint:Label
var local_fixtures:Array[OmniLight3D]=[]

func _ready()->void:
    campus.free()
    campus=FrontageSite.new()
    super()
    _front_lamps()
    _update_style(true)

func _sound()->void:
    # Dummy-only sessions exercise routing and render-independent startup without queuing a real Ogg decode.
    # Interactive desktop builds continue to use the exact base ambience and movement audio.
    if DisplayServer.get_name()!="headless":
        super()

func _front_lamps()->void:
    for pin in campus.frontage.art_lanterns:
        var l:=OmniLight3D.new()
        l.position=campus.xyz(pin)
        l.light_color=Color("ffc994")
        l.omni_range=6.8
        l.light_specular=.24
        l.omni_attenuation=1.61
        l.distance_fade_enabled=true
        l.distance_fade_begin=36.
        l.distance_fade_length=18.
        l.shadow_enabled=false
        add_child(l)
        local_fixtures.append(l)

func _update_style(force:bool=false)->void:
    var prev:=last_grade
    super(force)
    if prev==last_grade and not force:return
    var t:float=lighting.dusk
    var n:float=lighting.night
    if cinematic:
        # Fixed bearings for the entire connected scene (no sudden sun change at gate/forecourt).
        var az:=lerpf(.97,-.72,t)
        var el:=lerpf(.745,.208,t)
        var dir:=Vector3(sin(az)*cos(el),sin(el),cos(az)*cos(el)).slerp(Vector3(-.72,.541,.8).normalized(),n)
        sunlight.look_at(-dir,Vector3.UP)
        lighting.sky_material.set_shader_parameter("sun_direction",dir)
        sunlight.light_energy=lerpf(1.68,2.83,t)*(1.-.816*n)
        sunlight.light_color=Color("fff4df").lerp(Color("ffc283"),t).lerp(Color("9cc8ff"),n)
        lighting.edge_sun_angle(lerpf(.60,.87,t) if detailed else 0.)
        lighting.edge_sun_blur(lerpf(.88,1.10,t))
        var e:=world.environment
        e.ambient_light_color=Color("ccdfff").lerp(Color("afc3ea"),t).lerp(Color("a6c3f5"),n)
        e.ambient_light_energy=lerpf(.454,.419,t)*(1.-.49*n)
        e.tonemap_exposure=lerpf(.995,1.11,t)*(1.-.084*n)
        e.tonemap_white=2.67
        e.glow_hdr_threshold=1.07
        e.glow_bloom=.032
        e.glow_intensity=lerpf(.31,.425,t)+.12*n
        e.fog_density=lerpf(.00103,.00174,t)+n*.00081
        e.fog_light_color=Color("bed9ee").lerp(Color("f3c6ac"),t).lerp(Color("4d5479"),n)
        e.adjustment_saturation=lerpf(1.043,1.081,t)*(1.-.12*n)
        campus.shade(t,n,dir)
    else:
        lighting.edge_sun_blur(1.12)
    for lamp in local_fixtures:
        lamp.visible=t>.02
        lamp.light_energy=(.22+1.67*n)*t

func _ui()->void:
    super()
    var body:=_panel(Vector2(24.,148.))
    gate_hint=_label("G 大门 / B 图书馆南广场 · 可沿大成路徒步往返",15,Color("e6cc93"),body)
    gate_hint.add_theme_font_override("font",GateFont)

func _select_shot()->void:
    var name0: String=SCENIC_POINTS[point_index%SCENIC_POINTS.size()]
    point_index+=1
    var view:Dictionary=campus.info.lookouts[name0]
    player.control_enabled=false
    player.visual.visible=false
    postcard.global_position=campus.xyz(view.at)
    postcard.look_at(campus.xyz(view.target),Vector3.UP)
    postcard.make_current()

func _unhandled_input(event:InputEvent)->void:
    if event is InputEventKey and event.pressed and not event.echo and (not test_mode or event.device==17):
        var code:int=event.physical_keycode if event.physical_keycode!=KEY_NONE else event.keycode
        if code in [KEY_G,KEY_B]:
            _select_arrival("main_gate" if code==KEY_G else "library")
            get_viewport().set_input_as_handled()
            return
    super(event)

func _select_arrival(target_name:String)->void:
    scene_snap=false
    player.control_enabled=true
    player.visual.visible=true
    player.camera.make_current()
    var coords:Vector3=campus.xyz(campus.frontage.portals[target_name])
    var yaw:=float(campus.info.spawn_yaw)
    if target_name=="main_gate":
        var f:Vector3=campus.xyz(campus.frontage.gate.axis)
        yaw=atan2(-f.x,-f.z)
    player.respawn(coords,yaw,.068)

func _process(d:float)->void:
    super(d)
    if not is_instance_valid(landing) or scene_snap or frames%12!=0:return
    if player.position.x < -228.:
        landing.text="东院大门 · 珞狮路"
    elif player.position.x < -88. and player.position.z < 46.:
        landing.text="大成路 · 东院林荫通廊"
    elif player.position.z < -74.:
        landing.text="东院图书馆 · 南广场"
    elif player.position.z < -25.:
        landing.text="东院档案馆 · 馆前广场"
    landing.add_theme_font_override("font",GateFont)
