extends "res://yujiatou/walk.gd"
## Continuity scene instantiates the preserved v0.1.1 slice without changing its own scene.
const South := preload("res://yujiatou_south/site.gd")
const Guide := preload("res://yujiatou_south/guide.gd")
const SOUTH_CAMERAS := [
    [Vector3(-15.39,2.21,671.34),Vector3(19.46,10.67,686.1),48.5,"航海数字天象馆"],
    [Vector3(7.86,1.66,687.16),Vector3(13.35,.942,689.11),41.05,"天象馆文化景观石"],
    [Vector3(-21.351,7.501,561.117),Vector3(-6.111,7.188,589.802),51.7,"理工二桥"],
    [Vector3(-16.76,2.95,437.81),Vector3(-9.0,10.11,478.48),57.4,"余家头图书馆"]]
var south
var guide
var south_qa:=false
var last_light:=Vector3(-1.,-1.,-1.)
var marker_prompt:=Label.new()

# Extension labels need outlined CJK glyphs absent from the old, narrow campus subset.
func _label(l:Label,size:int,c:Color)->void:
    super._label(l,size,c)
    l.add_theme_font_override("font",preload("res://campus_hub/Hub-Sans.otf"))

func _ready()->void:
    super._ready()
    south_qa=OS.get_cmdline_user_args().has("--yt-south-qa")
    south=South.new()
    add_child(south)
    south.attach_to(campus)
    south.join_light(lighting)
    guide=Guide.new()
    guide.name="MaritimeRoute"
    hud.add_child(guide)
    marker_prompt.text="E  ·  读景观石"
    marker_prompt.position=Vector2(40.,96.)
    _label(marker_prompt,18,Color("efca93"))
    marker_prompt.visible=false
    hud.add_child(marker_prompt)
    player.camera.far=995.
    look.far=995.
    heading.text="YUJIATOU   /   MARITIME WALK"
    if south_qa:
        testing=true
        player.test_mode=true
        var test_key:=InputEventKey.new()
        test_key.device=17
        test_key.physical_keycode=KEY_W
        InputMap.action_add_event("go_up",test_key)
        hud.visible=false
        qa=load("res://yujiatou_south/route.gd").new()
        add_child(qa)
        qa.call_deferred("run",self)

func marker_near()->bool:
    if not south:return false
    var pt:Array=south.manifest.stone_marker.location
    return Vector2(player.position.x-float(pt[0]),player.position.z-float(pt[1])).length()<4.92 and player.position.y<1.57

func _update_hud()->void:
    super._update_hud()
    if not south:return
    if view_index>=4:
        place.text=String(SOUTH_CAMERAS[view_index-4][3])+"  ·  "+lighting.TITLES[lighting.period]
    elif view_index==0 and player.position.z>106.8:
        var p:=player.position
        var area:="交通二路"
        if p.z>391. and p.z<536.:area="图书馆前广场"
        elif p.z>=536. and p.z<652.:area="理工二桥"
        elif p.z>=652. and p.z<733.:area="航海数字天象馆"
        elif p.z>=733.:area="航海楼外庭"
        place.text=area+"  ·  "+lighting.TITLES[lighting.period]
    marker_prompt.visible=view_index==0 and marker_near() and guide and not guide.visible
    if not unlocked and not view_index:hint.text+="      Tab  路线"

func _process(delta:float)->void:
    super._process(delta)
    if not south:return
    var lit:=Vector3(lighting.dusk,lighting.night,1. if lighting.warm_grade else .0)
    if not lit.is_equal_approx(last_light):
        south.update_light(lighting)
        last_light=lit
    if guide.visible:
        guide.anchor=player.position
        guide.ticks=elapsed
        guide.queue_redraw()
        if guide.marker_reading and not marker_near():
            guide.marker_reading=false
            guide.visible=false

func _land()->void:
    if DisplayServer.get_name()!="headless":super._land()

func _footstep(mps:float)->void:
    if not south or player.position.z<124.:
        super._footstep(mps)
        return
    var hard:bool=south.hard_surface(player.position)
    steps+=1
    if hard:hard_steps+=1
    else:soft_steps+=1
    if testing:return
    output.stream=SOUNDS[("stone" if hard else "grass")+str(steps%2)]
    output.pitch_scale=.943+sin(steps*2.163)*.055+clampf((mps-2.55)*.025,.0,.104)
    output.play()

func _postcard(index:int)->void:
    var q:=posmod(index,4+SOUTH_CAMERAS.size())
    if q<4:
        super._postcard(q)
        return
    view_index=q
    player.control_enabled=false
    player.velocity=Vector3.ZERO
    player.visual.visible=false
    var shot:Array=SOUTH_CAMERAS[q-4]
    look.global_position=shot[0]
    look.look_at(shot[1],Vector3.UP)
    look.fov=shot[2]
    look.current=true
    look.reset_physics_interpolation()
    elapsed=0.
    if guide:guide.visible=false

func _unhandled_input(event:InputEvent)->void:
    if testing and event.device!=17:return
    if event is InputEventKey and event.pressed and not event.echo:
        match event.physical_keycode:
            KEY_TAB:
                guide.visible=not guide.visible or guide.marker_reading
                guide.marker_reading=false
                guide.queue_redraw()
            KEY_E:
                if not marker_near() or view_index:
                    return
                guide.visible=not guide.marker_reading
                guide.marker_reading=guide.visible
                guide.queue_redraw()
            _:
                super._unhandled_input(event)
                return
        get_viewport().set_input_as_handled()
        return
    super._unhandled_input(event)

