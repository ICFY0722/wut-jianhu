extends Node3D
## Standalone slot. Only scene-local nodes, no autoload, no settings writes, no change of default scene.
const Explorer := preload("res://scripts/explorer.gd")
const Site := preload("res://yujiatou/site.gd")
const LightRig := preload("res://yujiatou/daylight.gd")
const FONT := preload("res://ui/campus.ttf")
const SPAWN := Vector3(0.,.19,48.33)
const TILT := .154
const SOUNDS := {
    "garden":preload("res://art/audio/garden.ogg"),
    "stone0":preload("res://art/audio/stone0.ogg"),"stone1":preload("res://art/audio/stone1.ogg"),
    "grass0":preload("res://art/audio/grass0.ogg"),"grass1":preload("res://art/audio/grass1.ogg"),
    "land":preload("res://art/audio/land.ogg")}
var campus := Site.new()
var player := Explorer.new()
var world := WorldEnvironment.new()
var sunlight := DirectionalLight3D.new()
var lighting := LightRig.new()
var testing := false
var hud := CanvasLayer.new()
var heading := Label.new()
var hint := Label.new()
var place := Label.new()
var elapsed := 0.
var output := AudioStreamPlayer.new()
var ambience := AudioStreamPlayer.new()
var steps := 0
var hard_steps := 0
var soft_steps := 0
var look := Camera3D.new()
var view_index := 0
var unlocked := false
var reset_count := 0
var qa
var actor_surfaces:Array[Material]=[]

func _ready()->void:
    testing=OS.get_cmdline_user_args().has("--yt-qa")
    add_child(lighting)
    lighting.build(self)
    add_child(campus)
    lighting.connect_materials(campus.style_cache)
    lighting.set_time(1,true)
    player.test_mode=testing
    add_child(player)
    player.respawn(SPAWN,0.,TILT)
    # Godot 4.7 dummy renderer may discard skinned mesh overrides before releasing the skeleton.
    # Retain the shared materials through tree teardown; do not change the actual character materials.
    for item:MeshInstance3D in player.find_children("*","MeshInstance3D",true,false):
        for i in item.mesh.get_surface_count():actor_surfaces.append(item.get_surface_override_material(i))
    look.name="Postcard"
    add_child(look)
    player.camera.current=true
    _audio()
    _type()
    if testing:
        hud.visible=false
        qa=load("res://yujiatou/route.gd").new()
        add_child(qa)
        qa.call_deferred("run",self)
    else:
        Input.mouse_mode=Input.MOUSE_MODE_CAPTURED

func _audio()->void:
    add_child(ambience)
    add_child(output)
    var bg:AudioStreamOggVorbis=SOUNDS.garden.duplicate()
    bg.loop=true
    ambience.stream=bg
    ambience.volume_db=-17.5
    output.volume_db=-10.5
    if not testing and DisplayServer.get_name()!="headless":ambience.play()
    player.footstep.connect(_footstep)
    player.landed.connect(_land)

func _footstep(mps:float)->void:
    var hard:=campus.hard_surface(player.position)
    steps+=1
    if hard:hard_steps+=1
    else:soft_steps+=1
    if testing:return
    output.stream=SOUNDS[("stone" if hard else "grass")+str(steps%2)]
    output.pitch_scale=.948+sin(steps*2.173)*.049+clampf((mps-2.55)*.025,.0,.104)
    output.play()

func _land()->void:
    if not testing:
        output.stream=SOUNDS.land
        output.pitch_scale=1.
        output.play()

func _label(l:Label,size:int,c:Color)->void:
    l.add_theme_font_override("font",FONT)
    l.add_theme_font_size_override("font_size",size)
    l.add_theme_color_override("font_color",c)
    l.add_theme_color_override("font_shadow_color",Color(.023,.05,.105,.82))
    l.add_theme_constant_override("shadow_offset_x",1)
    l.add_theme_constant_override("shadow_offset_y",2)
    l.add_theme_constant_override("shadow_outline_size",3)

func _type()->void:
    add_child(hud)
    var credit:=Label.new()
    hud.add_child(credit)
    _label(credit,14,Color(.97,.97,.98,.83))
    credit.text="© OpenStreetMap contributors · ODbL"
    credit.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
    credit.offset_left=-312
    credit.offset_right=-28
    credit.offset_top=-39
    credit.offset_bottom=-16
    credit.horizontal_alignment=HORIZONTAL_ALIGNMENT_RIGHT
    for l in [heading,place,hint]:hud.add_child(l)
    _label(heading,16,Color("ffdda0"))
    heading.position=Vector2(39,32)
    heading.text="YUJIATOU   /   01"
    _label(place,25,Color("fffbef"))
    place.position=Vector2(37,56)
    _label(hint,17,Color("f7f1dc"))
    hint.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
    hint.offset_left=37
    hint.offset_top=-54
    hint.offset_bottom=-20
    hint.offset_right=1220
    _update_hud()

func _update_hud()->void:
    var anchor:Vector3=player.position
    var area:="教学主楼"
    if anchor.z>27. and anchor.x>0. and anchor.x<75.:area="园中"
    if anchor.z>65. and anchor.x< -17.:area="办公楼"
    if anchor.x>81. and anchor.z<22.:area="东配楼"
    if anchor.x< -90. and anchor.z<22.:area="西配楼"
    if anchor.z< -48.:area="水运湖路"
    place.text=area+"  ·  "+lighting.TITLES[lighting.period]
    if unlocked:hint.text="Esc  回到漫游"
    elif view_index:hint.text="P  换景      T  换光      F7  光影      R  回到漫游"
    else:hint.text="WASD  移动      Shift  跑步      空格  跳跃      T  换光      F7  光影      P  换景      R  重置      F1  隐藏"

func _process(delta:float)->void:
    elapsed+=delta
    _update_hud()
    hint.modulate.a=1. if unlocked or view_index else 1.-smoothstep(6.,9.,elapsed)
    if not testing and not view_index and player.position.y < -2.25:_reset()
    if not testing and not unlocked and not view_index and Input.mouse_mode!=Input.MOUSE_MODE_CAPTURED:
        _release(true)

func _release(value:bool)->void:
    unlocked=value
    player.control_enabled=not value and view_index==0
    player.velocity=Vector3.ZERO
    Input.mouse_mode=Input.MOUSE_MODE_VISIBLE if value else Input.MOUSE_MODE_CAPTURED
    elapsed=0.

func _reset()->void:
    reset_count+=1
    _postcard(0)
    player.respawn(SPAWN,0.,TILT)
    elapsed=0.

func _postcard(index:int)->void:
    view_index=posmod(index,4)
    player.control_enabled=not unlocked and view_index==0
    player.velocity=Vector3.ZERO
    player.visual.visible=view_index==0
    if view_index==0:
        player.camera.current=true
        player.camera.reset_physics_interpolation()
    else:
        # Frontal, oblique garden and carved-portal compositions, using the actual 3D scene.
        var shots:=[
            [Vector3(.0,1.66,49.3),Vector3(0.,17.6,0.),47.7],
            [Vector3(-29.1,2.42,35.4),Vector3(-.35,13.51,-1.94),49.62],
            [Vector3(4.74,2.84,13.22),Vector3(-.43,4.43,2.41),50.72]]
        var shot:Array=shots[view_index-1]
        look.global_position=shot[0]
        look.look_at(shot[1],Vector3.UP)
        look.fov=shot[2]
        look.current=true
        look.reset_physics_interpolation()
    elapsed=0.

func _unhandled_input(event:InputEvent)->void:
    if testing and event.device!=17:return
    if event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT and event.pressed and unlocked:
        _release(false)
    if not event is InputEventKey or not event.pressed or event.echo:return
    match event.physical_keycode:
        KEY_ESCAPE:
            if view_index:_postcard(0)
            else:_release(not unlocked)
        KEY_F1:hud.visible=not hud.visible
        KEY_R:_reset()
        KEY_T:lighting.set_time(lighting.period+1)
        KEY_F7:lighting.set_grade(not lighting.warm_grade)
        KEY_P:_postcard(view_index+1)
        KEY_M:ambience.stream_paused=not ambience.stream_paused
        _:return
    elapsed=0.
    get_viewport().set_input_as_handled()

func _exit_tree()->void:
    ambience.stop()
    output.stop()
    if not testing:Input.mouse_mode=Input.MOUSE_MODE_VISIBLE

