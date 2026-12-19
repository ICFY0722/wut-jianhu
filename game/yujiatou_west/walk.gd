extends "res://yujiatou/walk.gd"
## This is one contiguous scene, not portals to disconnected screenshots.
const LOCAL_FONT:=preload("res://yujiatou_west/Westwalk.otf")
const START_WEST:=Vector3(-183.96,.192,94.72)
const START_YAW:=.818
const START_TILT:=.121
const SHOTS:=[
    [Vector3(-182.164,1.557,94.874),Vector3(-203.79,6.437,75.84),43.7,"青年园南路"],
    [Vector3(-199.38,1.39,84.13),Vector3(-204.86,4.016,76.39),48.1,"体能训练中心"],
    [Vector3(-156.75,4.96,255.08),Vector3(-232.97,3.246,235.214),43.9,"运动场西看台"],
    [Vector3(-239.49,5.34,216.96),Vector3(-179.184,2.088,241.98),45.3,"看台上的风"],
    [Vector3(-227.341,1.524,406.434),Vector3(-233.24,3.21,385.352),42.39,"树影里的回廊"],
    [Vector3(-197.731,1.727,527.52),Vector3(-210.46,5.934,515.16),52.47,"大学生活动中心"],
    [Vector3(174.97,1.91,-174.22),Vector3(107.3,7.88,-158.63),48.2,"水运湖 · 岸边"],
    [Vector3(70.33,1.43,-103.36),Vector3(54.22,3.25,-128.28),44.7,"水运湖 · 荷风"],
    [Vector3(136.36,2.19,-79.58),Vector3(1.38,12.49,-21.1),44.7,"水运湖路"],
    [Vector3(.0,1.66,49.3),Vector3(0.,17.6,0.),47.7,"教学主楼"],
    [Vector3(83.03,1.62,219.15),Vector3(86.46,2.09,213.53),40.4,"港迪路"],
    [Vector3(157.73,1.96,215.77),Vector3(176.46,5.63,229.92),51.3,"室内船池"],
    [Vector3(323.02,1.936,270.23),Vector3(270.71,3.31,288.11),43.4,"露天试验水池"],
    [Vector3(234.653,1.85,301.16),Vector3(279.69,5.56,324.68),46.5,"海虹学生社区"],
    [Vector3(-16.76,2.95,437.81),Vector3(-9.0,10.11,478.48),57.4,"余家头图书馆"],
    [Vector3(-21.351,7.501,561.117),Vector3(-6.111,7.188,589.802),51.7,"理工二桥"],
    [Vector3(-15.39,2.21,671.34),Vector3(19.46,10.67,686.1),48.5,"航海数字天象馆"]]
var west:=preload("res://yujiatou_west/site.gd").new()
var north:=preload("res://yujiatou_north/site.gd").new()
var south:=preload("res://yujiatou_west/south_link.gd").new()
var mirror:=preload("res://yujiatou_north/mirror.gd").new()
var guide:=preload("res://yujiatou_west/guide.gd").new()
var prompt:=Label.new()
var last_light:=Vector3(-1.,-1.,-1.)
var joined:=false

func _ready()->void:
    # The inherited walk allocates a not-yet-mounted default Site. Replace it before the first ready.
    for item in [campus.exhibit_body,campus.exhibit,campus.barriers,campus.body,campus]:item.free()
    campus=preload("res://yujiatou_west/hall_link.gd").new()
    super._ready()
    add_child(south)
    south.attach_to(campus)
    south.join_light(lighting)
    add_child(north)
    north.join_light(lighting)
    north.exclude_from_mirror(campus.buildings.courts)
    north.exclude_from_mirror(south.buildings.streets_south)
    if not (campus.clipped and south.clipped and south.released_seam and campus.west_limits==1 and south.west_limits==1 and campus.west_posts==37 and campus.west_trees==37 and south.west_foliage==59):
        push_error("Unsupported Westwalk dependencies, refusing partial connection")
        player.control_enabled=false
        get_tree().quit(2)
        return
    add_child(west)
    west.join_light(lighting)
    north.exclude_from_mirror(west.buildings.west_roads)
    north.exclude_from_mirror(west.buildings.oval)
    guide.west=west.manifest
    add_child(mirror)
    mirror.setup(north.water_materials)
    guide.atlas=north.manifest
    hud.add_child(guide)
    hud.add_child(prompt)
    prompt.position=Vector2(38.,96.)
    _label(prompt,16,Color("ffd590"))
    prompt.visible=false
    player.camera.far=995.
    look.far=995.
    heading.text="YUJIATOU   /   WEST WALK"
    joined=true
    player.respawn(START_WEST,START_YAW,START_TILT)
    _sync_grade()
    if OS.get_cmdline_user_args().has("--yt-west-qa"):
        testing=true
        player.test_mode=true
        var test_key:=InputEventKey.new()
        test_key.device=17
        test_key.physical_keycode=KEY_W
        InputMap.action_add_event("go_up",test_key)
        hud.visible=false
        qa=load("res://yujiatou_west/route.gd").new()
        add_child(qa)
        qa.call_deferred("run",self)

func _label(l:Label,size:int,c:Color)->void:
    super._label(l,size,c)
    l.add_theme_font_override("font",LOCAL_FONT)

func current_note()->int:
    var p:=Vector2(player.position.x,player.position.z)
    if p.distance_to(Vector2(-204.78,80.03))<6.02:return 4
    if player.position.y>3.34 and p.x< -236. and p.y>180. and p.y<290.:return 5
    if p.distance_to(Vector2(-232.51,392.3))<6.78:return 6
    if p.distance_to(Vector2(-206.39,516.27))<5.48:return 7
    if p.distance_to(Vector2(174.7,-173.7))<7. or p.distance_to(Vector2(70.82,-102.))<5.2:return 0
    if p.distance_to(Vector2(86.346,213.599))<7.8:return 1
    if p.distance_to(Vector2(324.13,266.4))<7.7 or p.distance_to(Vector2(233.6,306.7))<6.4:return 2
    var pt:Array=south.manifest.stone_marker.location
    if p.distance_to(Vector2(pt[0],pt[1]))<4.92 and player.position.y<1.57:return 3
    return -1

func _update_hud()->void:
    super._update_hud()
    if not joined:return
    var p:=player.position
    var area:=""
    if view_index:area=SHOTS[view_index-1][3]
    elif p.x< -111.6 and p.z>7.9 and p.z<551.86:
        if p.z<28.:area="青年园北路"
        elif p.z<87.:area="体能训练中心"
        elif p.z<103.:area="青年园南路"
        elif p.x< -247.:area="交通四路"
        elif p.z<143.:area="球场"
        elif p.z<326.:area="运动场西看台" if p.x< -229. else "运动场"
        elif p.z<370.:area="林荫步道"
        elif p.z<424.:area="树影里的回廊"
        elif p.z<491.:area="西侧校舍"
        else:area="大学生活动中心"
    elif p.z< -75.:area="水运湖"
    elif p.z< -48.:area="水运湖路"
    elif p.z>655.:area="航海数字天象馆" if p.z<733. else "航海楼外庭"
    elif p.z>536.:area="理工二桥"
    elif p.z>403.:area="余家头图书馆"
    elif p.z>347.:area="学子路"
    elif p.x>327. or (p.x>224. and p.z>312.):area="海虹学生社区"
    elif p.x>230. and p.z>243.:area="露天试验水池"
    elif p.x>162. and p.z>221. and p.z<246.:area="室内船池"
    elif p.z>205. and p.z<222. and p.x>79.:area="港迪路"
    elif p.x>145. and p.z<51.:area="青年园北路"
    elif p.x>146.:area="船池东线"
    elif p.z>107.:area="交通三路" if p.x>48. else "交通二路"
    if not area.is_empty():place.text=area+"  ·  "+lighting.TITLES[lighting.period]
    var near:=current_note()
    prompt.visible=not view_index and near>=0 and not guide.visible and not unlocked
    if prompt.visible:prompt.text="E   ·   "+guide.note_title(near)+"札记"
    if not unlocked and not view_index:hint.text="WASD  移动     Shift  跑步     Tab  路线     T  换光     F7  光影     P  换景     R  重置     F1  隐藏"
    if view_index:hint.text="P  下一景     T  换光     F7  光影     Esc  回到漫游"

func _sync_grade()->void:
    var sig:=Vector3(lighting.dusk,lighting.night,1. if lighting.cinematic else 0.)
    if sig.is_equal_approx(last_light):return
    north.update_light(lighting)
    south.update_light(lighting)
    west.update_light(lighting)
    for district in [north,south,west]:
        for key in ["leaves","fir","blades","willow"]:
            if district.style_cache.has(key):
                district.style_cache[key].set_shader_parameter("golden",sig.x*(1.-sig.y))
    last_light=sig

func _process(delta:float)->void:
    super._process(delta)
    if not joined:return
    _sync_grade()
    if guide.visible:
        guide.anchor=player.position
        guide.elapsed=elapsed
        guide.south=player.position.z>402.
        if guide.reading>=0 and guide.reading!=current_note():
            guide.reading=-1
            guide.hide()
        guide.queue_redraw()

func _postcard(index:int)->void:
    var i:=posmod(index,SHOTS.size()+1)
    guide.hide()
    guide.reading=-1
    if i==0:
        super._postcard(0)
        return
    view_index=i
    player.control_enabled=false
    player.velocity=Vector3.ZERO
    player.visual.visible=false
    var shot:Array=SHOTS[i-1]
    look.global_position=shot[0]
    look.look_at(shot[1],Vector3.UP)
    look.fov=shot[2]
    look.current=true
    look.reset_physics_interpolation()
    elapsed=0.

func _reset()->void:
    reset_count+=1
    _postcard(0)
    player.respawn(START_WEST,START_YAW,START_TILT)
    elapsed=0.

func _land()->void:
    if DisplayServer.get_name()!="headless":super._land()

func _footstep(mps:float)->void:
    var pt:=player.position
    var hard:=true
    if pt.x< -111.6 and pt.z>=8.0 and pt.z<=551.8:hard=west.hard_surface(pt)
    elif (north.surface_bits(pt)&128)!=0:hard=north.hard_surface(pt)
    elif pt.z>=124. and pt.x<=187.:hard=south.hard_surface(pt)
    elif pt.z>=-92. and pt.z<124. and pt.x<=185.:hard=campus.hard_surface(pt)
    else:hard=north.hard_surface(pt)
    steps+=1
    if hard:hard_steps+=1
    else:soft_steps+=1
    if testing:return
    output.stream=SOUNDS[("stone" if hard else "grass")+str(steps%2)]
    output.pitch_scale=.948+sin(steps*2.173)*.049+clampf((mps-2.55)*.025,.0,.104)
    output.play()

func _unhandled_input(event:InputEvent)->void:
    if testing and event.device!=17:return
    if event is InputEventKey and event.pressed and not event.echo:
        match event.physical_keycode:
            KEY_TAB:
                if view_index:return
                guide.visible=not guide.visible or guide.reading>=0
                guide.reading=-1
            KEY_E:
                var i:=current_note()
                if view_index or i<0:return
                guide.visible=not guide.visible or guide.reading<0
                guide.reading=i
            KEY_ESCAPE:
                if not guide.visible:
                    super._unhandled_input(event)
                    return
                guide.hide()
                guide.reading=-1
            KEY_F7:
                lighting.set_cinematic(not lighting.cinematic)
                lighting.set_grade(lighting.cinematic)
                _sync_grade()
            _:
                super._unhandled_input(event)
                return
        elapsed=0.
        get_viewport().set_input_as_handled()
        return
    super._unhandled_input(event)
