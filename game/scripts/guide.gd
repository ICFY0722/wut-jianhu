extends Control
## Campus guide and keyboard-accessible pause overlays.
const FONT:=preload("res://ui/campus.ttf")
const WTZ_FONT:=preload("res://addons/wut_wtz01/WenzhiApron-SC.otf")
const WTZ_HINT:="沿门前步道走到路缘，暂未开放过街。"
const MAPS:=[preload("res://ui/guide.svg"),preload("res://ui/north.svg"),preload("res://ui/park.svg"),preload("res://ui/link.svg"),preload("res://ui/boxue.svg"),preload("res://ui/zhiyuan.svg"),preload("res://ui/huiyuan.svg"),preload("res://ui/athletics.svg"),preload("res://ui/southeast.svg")]
const PAGES:=["鉴湖与教学区","学海与运动场","南湖 · 大创园","南北通道","南湖 · 博学","南湖 · 智园","南湖 · 慧园","体育中心","卓园与越园"]
const INK:=Color("172f52")
const DEEP:=Color("102340")
const TEAL:=Color("08777e")
const PALE:=Color("d6f1ec")
const GOLD:=Color("ffda8a")
const PAPER:=Color("fffdf7")
const MUTED:=Color("546780")
const STOPS:=[
    ["爱特楼","鉴主广场",Vector3(0.,.17,61.7),0.,-.04],
    ["鉴湖路","连续减速带",Vector3(-94,.12,75.),-1.556,-.116],
    ["鉴湖东岸","柳影与落日",Vector3(-85.,.09,127.),1.9,-.032],
    ["中轴花园","远望鉴湖主楼",Vector3(10.7,.12,127.),.08,.228],
    ["鉴湖北岸","崇文双塔与和成中心",Vector3(-117.35,.12,87.8),2.902,.272],
    ["武理之根","南湖大创园望和成中心",Vector3(-536.54,.12,468.79),-1.0464,.301],
    ["鉴三教学楼","北教三南侧入口",Vector3(87.86,.12,68.05),.016,.157],
    ["学海公寓","A 栋六边形楼群",Vector3(36.4,.12,-39.2),.94,.162],
    ["学海园区","三舍与六舍之间",Vector3(-12.52,.12,-145.28),.0,.118],
    ["北区宿舍","北三舍门前",Vector3(-215.0,.12,40.2),.143,.138]]
const LAYERS:=[0,0,0,0,0,2,0,0,1,0]
var tab:=0
var visible_map:Dictionary
var main_bounds:=PackedVector2Array()
var wtz_bounds:=PackedVector2Array()
const WALK:=0
const PAUSE:=1
const GUIDE:=2
var main
var actor
var plan:Dictionary
var page:=WALK
var show_hud:=true
var headline:=""
var note:=""
var note_time:=0.
var intro:=12.
var fade:=1.
var capturing:=false
var elapsed:=0.
var edge:=false
var last_cursor:=Vector2(-1.,-1.)
var buttons:Dictionary={}
var hover:=""
var photos:String
var latest:=""
var photo_count:=0
var map_origin:=Vector2.ZERO
var map_scale:=3.0
var ready_to_pause:=false
var crowd_switch:CheckButton
var crowd_mouse_button:=false

func setup(scene:Node) -> void:
    main=scene
    actor=main.player
    plan=main.campus.manifest.modes.plan
    for coord in plan.limits:main_bounds.append(Vector2(coord[0],coord[1]))
    for coord in main.campus.manifest.modes.get("wtz01",{}).get("edge",[]):
        wtz_bounds.append(Vector2(coord[0],coord[1]))
    photos=OS.get_user_data_dir().path_join("Photos")
    if main.testing and not OS.get_environment("WHUT_QA_DIR").is_empty():
        photos=OS.get_environment("WHUT_QA_DIR").path_join("photos")
    mouse_filter=Control.MOUSE_FILTER_IGNORE
    process_mode=Node.PROCESS_MODE_ALWAYS
    set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    if not main.testing:
        var settings:=ConfigFile.new()
        if settings.load("user://settings.cfg")==OK:
            main.sound.mute(not settings.get_value("play","audio",true))
            main.sound.score=settings.get_value("play","music",true)
            main.set_detail(settings.get_value("play","quality",true))
            actor.sensitivity=clampf(settings.get_value("play","sensitivity",.0026),.0011,.005)
        get_window().focus_exited.connect(_focus_lost)
    resized.connect(_place_crowd_switch)
    ready_to_pause=true
    queue_redraw()

func _save_preferences()->void:
    if main.testing:return
    var settings:=ConfigFile.new()
    settings.set_value("play","quality",main.lighting.high_quality)
    settings.set_value("play","audio",main.sound.enabled)
    settings.set_value("play","music",main.sound.score)
    settings.set_value("play","sensitivity",actor.sensitivity)
    if settings.save("user://settings.cfg")!=OK:
        toast("本次设置将在退出后重置")

func _crowd_switch_style(color:Color,border:Color,width:=1)->StyleBoxFlat:
    var style:=StyleBoxFlat.new()
    style.bg_color=color
    style.border_color=border
    style.set_border_width_all(width)
    style.set_corner_radius_all(8)
    for side in [SIDE_LEFT,SIDE_RIGHT]:style.set_content_margin(side,12.)
    return style

func _place_crowd_switch()->void:
    if not is_instance_valid(crowd_switch):return
    crowd_switch.position=(size-Vector2(992,694))*.5+Vector2(412,376)
    crowd_switch.size=Vector2(259,40)

func _show_crowd_switch(show_control:bool)->void:
    if show_control and crowd_switch==null:
        crowd_switch=CheckButton.new()
        crowd_switch.name="CrowdVariety"
        crowd_switch.focus_mode=Control.FOCUS_ALL
        crowd_switch.mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND
        crowd_switch.add_theme_font_override("font",FONT)
        crowd_switch.add_theme_font_size_override("font_size",18)
        crowd_switch.add_theme_color_override("font_color",INK)
        crowd_switch.add_theme_color_override("font_hover_color",INK)
        crowd_switch.add_theme_color_override("font_pressed_color",TEAL)
        crowd_switch.add_theme_color_override("font_hover_pressed_color",TEAL)
        crowd_switch.add_theme_color_override("font_focus_color",INK)
        crowd_switch.add_theme_color_override("font_disabled_color",MUTED)
        crowd_switch.add_theme_color_override("button_checked_color",TEAL)
        crowd_switch.add_theme_color_override("button_unchecked_color",MUTED)
        crowd_switch.add_theme_stylebox_override("normal",_crowd_switch_style(Color("f0f4f5"),Color("cfdae2")))
        crowd_switch.add_theme_stylebox_override("hover",_crowd_switch_style(PALE,TEAL))
        crowd_switch.add_theme_stylebox_override("pressed",_crowd_switch_style(Color("e0f4ec"),TEAL))
        crowd_switch.add_theme_stylebox_override("hover_pressed",_crowd_switch_style(PALE,TEAL))
        crowd_switch.add_theme_stylebox_override("disabled",_crowd_switch_style(Color("eaf0f3"),Color("cbdae1")))
        crowd_switch.add_theme_stylebox_override("focus",_crowd_switch_style(Color.TRANSPARENT,Color("a05e0b"),2))
        add_child(crowd_switch)
        _place_crowd_switch()
        crowd_switch.toggled.connect(_toggle_crowd_next)
    if crowd_switch==null:return
    crowd_mouse_button=false
    crowd_switch.visible=show_control
    if show_control:_sync_crowd_switch()
    else:crowd_switch.release_focus()

func _sync_crowd_switch()->void:
    var state:bool=main.walkers.varied_next
    crowd_switch.disabled=main.walkers.varied_locked
    crowd_switch.set_pressed_no_signal(state)
    crowd_switch.text="路人风格 · "+("开启" if state else "关闭")
    crowd_switch.tooltip_text="南湖两院 · F2 返回地图后，再到南湖"
    queue_redraw()

func _toggle_crowd_next(value:bool)->void:
    if page!=PAUSE or capturing or WutCampusHub.busy:
        _sync_crowd_switch()
        return
    var result:int=main.walkers.request_variety_for_next_area(value)
    _sync_crowd_switch()
    if result!=OK:toast("本次设置未保存")

func _crowd_switch_hint()->String:
    var active:bool=main.walkers.varied_active
    var next:bool=main.walkers.varied_next
    if next and main.walkers.varied_fallback:return "校验失败 · 当前关闭"
    if main.walkers.varied_locked:return "启动设置 · 当前"+("开启" if active else "关闭")
    if active!=next:return "F2 返回地图 · 再到南湖"
    return "南湖两院 · Tab 后按空格切换"

func _focus_lost()->void:
    if ready_to_pause and page==WALK and not capturing:open(PAUSE)

func open(mode:int) -> void:
    page=mode
    _show_crowd_switch(mode==PAUSE)
    if mode==GUIDE:tab=_active_tab()
    get_tree().paused=(mode!=WALK)
    main.sound.quiet=mode!=WALK
    if mode!=WALK:
        actor.jump_queued=0.
        note_time=0.
        last_cursor=get_local_mouse_position()
    else:
        last_cursor=Vector2(-1.,-1.)
    hover=""
    buttons.clear()
    if not main.testing:
        Input.mouse_mode=Input.MOUSE_MODE_CAPTURED if mode==WALK else Input.MOUSE_MODE_VISIBLE
    Input.set_default_cursor_shape(Input.CURSOR_ARROW)
    queue_redraw()

func toast(text:String,seconds:=2.45)->void:
    note=text
    note_time=seconds
    queue_redraw()

func _in_southeast(pos:Vector3)->bool:
    # The civil engineering forecourt crosses the internal South05/06 seam.
    return pos.z>634.95 and (pos.x>= -820. or (pos.x> -838. and pos.z>=676. and pos.z<=708.5))

func _in_sports(pos:Vector3)->bool:
    return pos.z>634.95 and pos.x< -819.9

func _in_zhiyuan(pos:Vector3)->bool:
    return pos.x< -1164. and pos.z>277.

func _in_boxue(pos:Vector3)->bool:
    return pos.z>110. and (pos.x< -819. or (pos.x< -650. and pos.z<336.))

func _active_tab()->int:
    if actor.in_link():return 3
    if _in_southeast(actor.position):return 8
    if _in_sports(actor.position):return 7 if actor.position.z>=974. else 6
    if _in_zhiyuan(actor.position):return 5
    if _in_boxue(actor.position):return 4
    if actor.in_park():return 2
    if actor.position.x> -62. and actor.position.z< -41.:return 1
    return 1 if actor.position.z< -61. and actor.position.x> -206. else 0

func _locate(pos:Vector3)->String:
    if actor.in_link():return "南湖地下通道"
    if wtz_bounds.size() >= 3 and pos.z > 1293.7 and pos.x >= -966.2 and pos.x <= -941.2 and \
            Geometry2D.is_point_in_polygon(Vector2(pos.x,pos.z),wtz_bounds):
        return "卓越门 · 文治街门前步道"
    if _in_southeast(pos):
        var near_door:=""
        var range_xz:=10.92
        for site_se in main.campus.manifest.modes.southeast.landmarks:
            var pin_se:Array=site_se.approach
            var gap_se:=Vector2(pos.x-pin_se[0],pos.z-pin_se[2]).length()
            if gap_se<range_xz:
                near_door=str(site_se.label)
                range_xz=gap_se
        if not near_door.is_empty():return near_door
        for arch_se in main.campus.manifest.modes.southeast.portals:
            if absf(pos.z-arch_se.centre[2])<3.5 and pos.x>=arch_se.x_range[0]-.45 and pos.x<=arch_se.x_range[1]+.45:
                return "卓园 · 架空连廊"
        if pos.z<669.:return "理工大道"
        if pos.z>960. and pos.z<983.:return "厚德路"
        if pos.x< -676. and pos.z<859.:return "南湖 · 土木工程教学实验中心"
        if pos.x> -677. and pos.z<961.:return "南湖越园"
        if pos.x> -681. and pos.z<=1204.:return "南湖卓园"
        return "南湖校区南院"
    if _in_sports(pos):
        var best:=""
        var nearest_distance:=10.9
        for place_sports in main.campus.manifest.modes.sports.landmarks:
            var target_sports:Array=place_sports.approach
            if abs(pos.y-target_sports[1])>2.5:continue
            var separation:=Vector2(pos.x-target_sports[0],pos.z-target_sports[2]).length()
            if separation<nearest_distance:
                best=str(place_sports.label)
                nearest_distance=separation
        if not best.is_empty():return best
        if pos.z<669.:return "理工大道"
        if pos.z>1266.:return "南湖校区南门"
        if pos.z>1115. and pos.z<1165. and pos.x> -1144. and pos.x< -1032.:
            return "两馆连廊" if pos.y>4.2 else "两馆之间"
        if pos.z>978. and pos.x< -1199.:return "南湖主体育场"
        if pos.z>977. and pos.x< -1025.:return "南湖游泳馆" if pos.z>1154. else "南湖体育馆"
        if pos.z>960. and pos.z<983.:return "厚德路"
        if pos.x< -1357.:return "南湖慧园"
        if pos.x< -1187.:return "球场区" if pos.z>876. else "慧园东侧运动场"
        if pos.x< -1164.:return "思睿路"
        return "南湖南院"
    if _in_zhiyuan(pos):
        var nearby:=""
        var near_squared:=94.
        for point_zh in main.campus.manifest.modes.zhiyuan.landmarks:
            var at_zh:Array=point_zh.approach
            var d2:=Vector2(pos.x-at_zh[0],pos.z-at_zh[2]).length_squared()
            if d2<near_squared:
                nearby=str(point_zh.label)
                near_squared=d2
        if not nearby.is_empty():return nearby
        if pos.x> -1180.:return "味苑路"
        if pos.z<340.:return "梅岭大道"
        if pos.x> -1302. and pos.x< -1222. and pos.z<445.:return "南湖篮球场"
        if pos.x< -1331. and pos.z>442. and pos.z<460.:return "笃信路"
        return "南湖智园"
    if _in_boxue(pos):
        for entry_boxue in main.campus.manifest.modes.boxue.landmarks:
            var pin:Array=entry_boxue.approach
            if Vector2(pos.x-pin[0],pos.z-pin[2]).length_squared()<94.:return str(entry_boxue.label)
        if pos.z<196. or (pos.x< -1010. and pos.z<272.) or (pos.x> -812. and pos.z<266.):return "龙韵湖"
        if pos.z<347.:return "博学楼群"
        if pos.x< -1010.:return "智慧路西侧"
        if pos.x> -839.:return "卓越路"
        if pos.z<515.:return "博学广场"
        return "南湖图书馆"
    if pos.x< -386. and pos.z>310.:
        for facade in main.campus.manifest.modes.nanhu_facades:
            var at:Array=facade.approach
            if Vector2(pos.x-at[0],pos.z-at[2]).length_squared()<68.:
                return str(facade.label)
        if pos.x< -677. and pos.z<465.:return "伯乐山"
        if pos.x< -680.:return "理学院"
        if pos.x< -647.:return "东坡路"
        if pos.x< -555.:
            if pos.z>575.:return "化学楼"
            return "化生大楼" if pos.z>460. else "资环学院楼"
        if pos.x< -526.:return "大创路"
        if pos.z<395.:return "立心楼"
        if pos.z>524.:return "越苑食堂"
        if pos.z<426.:return "立行楼"
        if pos.z<460.:return "立言楼"
        if pos.x> -499. and pos.z<481.:return "立功楼"
        if pos.z>481. and pos.x> -519.:return "立德楼"
        return "大创园"
    if pos.z< -36. or pos.x< -180.:
        for hall in main.campus.manifest.modes.houses:
            var entry:Array=hall[3]
            if Vector2(pos.x-entry[0],pos.z-entry[2]).length_squared()<65.:
                return hall[0]
    if pos.x< -193. or (pos.x< -176. and pos.z< -17.):
        if pos.z< -13.:return "北二舍"
        if pos.z<46.:return "北三舍"
        return "北四舍"
    if pos.x>=-63. and pos.z< -143.:
        if pos.z< -312. and pos.x>30.:return "学海七舍"
        if pos.z< -221. and pos.x>51.:return "学海八舍"
        if pos.z< -268.:return "学海一舍 · 四舍"
        if pos.z< -222.:return "学海二舍 · 五舍"
        return "学海三舍 · 六舍"
    if pos.x< -63. and pos.z< -52.:
        if pos.z< -167.:return "鉴湖足球场"
        if pos.z< -95.:return "鉴湖篮球场"
        return "鉴湖网球场"
    if pos.z< -41. and pos.x< -4. and pos.x> -63.:return "北一舍"
    if pos.z< -32. and pos.x> -4.:
        if pos.x>77. and pos.z> -96.:return "雅苑食堂"
        return "学海公寓"
    if pos.z<69.8:
        if pos.x>44.:return "鉴三教学楼"
        if pos.x< -144.:return "鉴二教学楼"
        if pos.x< -102.:return "韵苑食堂"
        if pos.x< -40.:return "鉴一教学楼"
        if pos.z<37.:return "爱特楼"
        return "鉴主广场"
    if pos.z<82.:return "鉴湖路"
    if pos.x< -74.:
        if pos.z<96.:return "鉴湖北岸"
        if pos.x< -146.:return "鉴湖西岸"
        if pos.z>163.:return "鉴湖南岸"
        return "鉴湖东岸"
    if pos.x< -21.:return "湖畔草坪"
    return "中轴花园"

func _process(delta:float)->void:
    if not visible:return
    elapsed+=delta
    var refresh:=false
    if page==WALK:
        if intro>0.:
            intro-=delta*(2. if actor.moving_speed>1. else 1.)
            if intro<.8:
                fade=smoothstep(0.,.8,intro)
                refresh=true
        var here:=_locate(actor.position)
        if here!=headline:
            headline=here
            refresh=true
        var p:Vector3=actor.position
        var at_edge:=false
        if not actor.in_link():
            var here2:=Vector2(p.x,p.z)
            for i in range(1,main_bounds.size()):
                if here2.distance_squared_to(Geometry2D.get_closest_point_to_segment(here2,main_bounds[i-1],main_bounds[i]))<2.55:
                    at_edge=true
                    break
        if at_edge!=edge:
            edge=at_edge
            refresh=true
    if note_time>0.:
        note_time-=delta
        if note_time<.32:refresh=true
    if refresh:queue_redraw()

func _input(event:InputEvent)->void:
    if not ready_to_pause or (main.testing and event.device!=17):return
    if event is InputEventKey and event.pressed and not event.echo:
        var id:int=event.physical_keycode if event.physical_keycode!=KEY_NONE else event.keycode
        if actor.postcard and page==WALK and id in [KEY_W,KEY_A,KEY_S,KEY_D,KEY_SPACE,KEY_ESCAPE]:
            actor.set_postcard(false)
            note_time=0.
            queue_redraw()
            if id==KEY_ESCAPE:
                get_viewport().set_input_as_handled()
                return
        var action: String={KEY_L:"light",KEY_F7:"cinema",KEY_G:"festival",KEY_H:"hud",KEY_N:"music",KEY_T:"audio",KEY_C:"card",
            KEY_V:"portrait",KEY_F11:"fullscreen",KEY_F12:"photo",KEY_R:"home",KEY_M:"guide",
            KEY_ESCAPE:"pause",KEY_Q:"quality",KEY_BRACKETLEFT:"slower",KEY_BRACKETRIGHT:"faster"}.get(id,"")
        if page==PAUSE and is_instance_valid(crowd_switch) and not crowd_switch.disabled:
            if id==KEY_TAB and not event.is_command_or_control_pressed() and not event.alt_pressed:
                if crowd_switch.has_focus():crowd_switch.release_focus()
                else:crowd_switch.grab_focus()
                get_viewport().set_input_as_handled()
                return
            # Leave accept to the native toggle only while it owns focus.
            if crowd_switch.has_focus() and id in [KEY_ENTER,KEY_KP_ENTER,KEY_SPACE]:return
        if id in [KEY_ENTER,KEY_KP_ENTER] and page!=WALK:action="resume"
        if page==GUIDE:
            if id>=KEY_1 and id<=KEY_9:action="jump"+str(id-KEY_1)
            if id==KEY_0:action="jump9"
            if id==KEY_TAB:action="tab"+str((tab+1)%PAGES.size())
        if not action.is_empty():
            get_viewport().set_input_as_handled()
            activate(action)
    if page==WALK:return
    if event is InputEventMouseMotion or event is InputEventMouseButton:
        last_cursor=event.position
        var target:=button_at(last_cursor)
        if hover!=target:
            hover=target
            Input.set_default_cursor_shape(Input.CURSOR_POINTING_HAND if hover!="" else Input.CURSOR_ARROW)
            queue_redraw()
        if page==PAUSE and is_instance_valid(crowd_switch):
            # Let native hover and left-button capture complete, including release
            # outside the switch. Other custom pause controls keep their behavior.
            if event is InputEventMouseMotion:return
            if event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT:
                var inside:=crowd_switch.get_global_rect().has_point(event.position)
                var native:=inside or crowd_mouse_button
                crowd_mouse_button=event.pressed and inside
                if native:
                    return
        if event is InputEventMouseButton and event.pressed:
            if event.button_index==MOUSE_BUTTON_LEFT and target!="":activate(target)
            elif event.button_index==MOUSE_BUTTON_RIGHT:open(WALK)
        get_viewport().set_input_as_handled()

func button_at(point:Vector2)->String:
    for k in buttons:
        if buttons[k].has_point(point):return k
    return ""

func activate(action:String)->void:
    if capturing:return
    if action.begins_with("tab"):
        tab=int(action.right(1))
        buttons.clear()
        hover=""
        queue_redraw()
        return
    if action=="summit":
        var view:Array=main.campus.manifest.modes.hill.summit
        travel(Vector3(view[0],view[1]+.12,view[2]),-1.39,-.114)
        toast("伯乐山   ·   林间步道为游戏设计")
        return
    if action.begins_with("east"):
        var point_se:Dictionary=main.campus.manifest.modes.southeast.landmarks[int(action.substr(4))]
        var gate_se:Array=point_se.approach
        travel(Vector3(gate_se[0],gate_se[1]+.12,gate_se[2]),point_se.yaw,.095)
        toast("已到达   "+str(point_se.label))
        return
    if action == "wenzhi01":
        var data: Dictionary = main.campus.manifest.modes.get("wtz01", {})
        if data.is_empty():return
        var at: Array = data.inner_start
        travel(Vector3(at[0],.11,at[1]),float(data.start_yaw),-.03)
        toast("卓越门内侧   ·   往门外西侧步道步行，止于文治街路缘")
        return
    if action.begins_with("sport"):
        var point:Dictionary=main.campus.manifest.modes.sports.landmarks[int(action.substr(5))]
        var approach:Array=point.approach
        travel(Vector3(approach[0],approach[1]+.12,approach[2]),point.yaw,.102 if approach[1]<1. else .056)
        toast("已到达   "+str(point.label))
        return
    if action.begins_with("zy"):
        var target:Dictionary=main.campus.manifest.modes.zhiyuan.landmarks[int(action.substr(2))]
        var gate:Array=target.approach
        travel(Vector3(gate[0],gate[1]+.12,gate[2]),target.yaw,.074)
        toast("已到达   "+str(target.label))
        return
    if action.begins_with("boxue"):
        var mark:Dictionary=main.campus.manifest.modes.boxue.landmarks[int(action.substr(5))]
        var landing:Array=mark.approach
        travel(Vector3(landing[0],landing[1]+.12,landing[2]),mark.yaw,.173 if landing[1]>3. else .085)
        toast("已到达   "+str(mark.label))
        return
    if action.begins_with("south"):
        var place:Dictionary=main.campus.manifest.modes.nanhu_facades[int(action.substr(5))]
        var point:Array=place.approach
        travel(Vector3(point[0],.12,point[2]),place.yaw,.115)
        toast("已到达   "+str(place.label))
        return
    if action.begins_with("passage"):
        var stations:Array=main.campus.manifest.modes.tunnel.stations
        var at_north:=action=="passage0"
        var entry_point:Array=stations.front() if at_north else stations.back()
        travel(Vector3(entry_point[0],.12,entry_point[2]),1.656 if at_north else -.89,-.068)
        toast("沿金色导向带，可步行至另一院区")
        return
    if action.begins_with("hall"):
        var hall:Array=main.campus.manifest.modes.houses[int(action.substr(4))]
        var entry:Array=hall[3]
        travel(Vector3(entry[0],.12,entry[2]),hall[4],.116)
        toast("已到达   "+str(hall[0]))
        return
    if action.begins_with("jump") or action.begins_with("map"):
        visit(int(action.right(1)))
        return
    match action:
        "pause":open(PAUSE if page==WALK else WALK)
        "guide":open(GUIDE if page!=GUIDE else WALK)
        "resume":open(WALK)
        "home":visit(0)
        "exit":
            get_tree().paused=false
            get_tree().quit()
        "cinema":
            main.lighting.set_cinematic(not main.lighting.cinematic)
            toast("V5 光影   ·   ON" if main.lighting.cinematic else "V5 光影   ·   OFF")
        "light":
            main.lighting.set_time(main.lighting.period+1,page!=WALK)
            toast(main.lighting.TITLES[main.lighting.period])
        "festival":
            if not main.campus.exhibit.visible and main.inside_festival():
                toast("请先离开装置底座范围")
            else:
                main.campus.set_festival(not main.campus.exhibit.visible)
                toast("晴潮装置已开启" if main.campus.exhibit.visible else "晴潮装置已隐藏")
        "hud":
            if page==WALK:
                show_hud=not show_hud
                if show_hud:intro=6.
                fade=1.
        "card":
            if page!=WALK:open(WALK)
            if actor.in_park():
                actor.set_postcard(not actor.postcard)
                if actor.postcard:toast("武理之根   ·   L 光影   F12 保存竖图   C 返回",3.4)
                else:note_time=0.
            else:toast("按 M 再按 6，前往南湖大创园取景")
        "portrait":
            if page!=WALK:open(WALK)
            actor.set_postcard(false)
            actor.set_close_up(not actor.close_up)
            if actor.close_up:
                toast("人物近景   ·   鼠标环绕   滚轮变焦   V 返回",3.1)
            else:note_time=0.
        "quality":
            main.set_detail(not main.lighting.high_quality)
            _save_preferences()
            toast("画质   ·   精致" if main.lighting.high_quality else "画质   ·   流畅")
        "audio":
            main.sound.mute(main.sound.enabled)
            _save_preferences()
            toast("声音已开启" if main.sound.enabled else "已静音")
        "music":
            main.sound.score=not main.sound.score
            _save_preferences()
            toast("配乐已开启" if main.sound.score else "配乐已关闭")
        "slower","faster":
            var add:=.0003 if action=="faster" else -.0003
            actor.sensitivity=clampf(actor.sensitivity+add,.0011,.005)
            _save_preferences()
            toast("镜头灵敏度   %d%%"%roundi(actor.sensitivity/.0026*100))
        "fullscreen":
            var full:=DisplayServer.window_get_mode()==DisplayServer.WINDOW_MODE_FULLSCREEN
            DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED if full else DisplayServer.WINDOW_MODE_FULLSCREEN)
        "folder":
            DirAccess.make_dir_recursive_absolute(photos)
            if not main.testing:OS.shell_open(photos)
        "photo":
            if page!=WALK:open(WALK)
            photograph()
    if action in ["pause","guide","light","festival","quality","audio","music","portrait"]:
        main.sound.chime()
    queue_redraw()

func travel(point:Vector3,heading:float,tilt:float)->void:
    open(WALK)
    actor.set_close_up(false)
    actor.radius=4.85
    actor.respawn(point,heading,tilt)
    main.sound.chime()
    headline=_locate(actor.position)

func visit(index:int)->void:
    if index<0 or index>=STOPS.size():return
    var stop:Array=STOPS[index]
    travel(stop[2],stop[3],stop[4])
    if index==5:toast("和成中心   ·   按 C 切换到照片机位",4.8)
    else:toast("已到达   "+str(stop[0]))

func photograph()->void:
    if capturing:return
    capturing=true
    visible=false
    await RenderingServer.frame_post_draw
    var frame:=get_viewport().get_texture().get_image()
    if actor.postcard:frame=actor.postcard_image(frame)
    var stamp:=Time.get_datetime_string_from_system().replace(":","-")
    DirAccess.make_dir_recursive_absolute(photos)
    latest=photos.path_join("Jianhu_"+stamp+".png")
    var suffix:=1
    while FileAccess.file_exists(latest):
        latest=photos.path_join("Jianhu_"+stamp+"_"+str(suffix)+".png")
        suffix+=1
    var ok:=frame.save_png(latest)==OK
    capturing=false
    visible=true
    if ok:
        photo_count+=1
        main.sound.chime()
    toast("照片已保存   ·   Esc 查看相册" if ok else "保存失败，请检查可用空间")

func _box(rect:Rect2,col:Color,radius:=0,outline:=Color.TRANSPARENT,stroke:=0)->void:
    var style:=StyleBoxFlat.new()
    style.bg_color=col
    style.set_corner_radius_all(radius)
    if stroke>0:
        style.set_border_width_all(stroke)
        style.border_color=outline
    style.anti_aliasing=radius>1
    draw_style_box(style,rect)

func _local_label_font(value: String) -> Font:
    return WTZ_FONT if value.contains("文治街") or value == WTZ_HINT else FONT

func _text(at:Vector2,value:String,px:int,color:Color,align:=0,shadow:=false)->void:
    var font:=_local_label_font(value)
    var t:=font.get_string_size(value,HORIZONTAL_ALIGNMENT_LEFT,-1,px)
    var where:=at+Vector2(-t.x*align*.5,(font.get_ascent(px)-font.get_descent(px))*.5)
    where=where.round()
    if shadow:
        draw_string_outline(font,where+Vector2(0,1),value,HORIZONTAL_ALIGNMENT_LEFT,-1,px,4,Color("122a4b8c"))
    draw_string(font,where,value,HORIZONTAL_ALIGNMENT_LEFT,-1,px,color)

func _key(at:Vector2,value:String,width:int=35,dark:=false,alpha:=1.0)->void:
    var surface:=Color("edf3f8") if dark else Color("ffffff")
    var letters:=INK
    var r:=Rect2(at-Vector2(width*.5,14),Vector2(width,28))
    _box(r,Color(surface,alpha*.94),6,Color(INK,alpha*.23),1)
    _text(at,value,16,Color(letters,alpha),1)

func _mark(at:Vector2,scale_factor:float,light:Color,gold:Color)->void:
    draw_arc(at,22.*scale_factor,0,TAU,58,light,1.55*scale_factor,true)
    draw_circle(at+Vector2(5,-6)*scale_factor,5.8*scale_factor,gold,true,-1.,true)
    for i in 3:
        var points:=PackedVector2Array()
        for j in 24:
            var t:=j/23.
            points.append(at+Vector2((t-.5)*(32.-i*2.),2.+i*4.6+2.48*sin(t*TAU-2.))*scale_factor)
        draw_polyline(points,light,1.7*scale_factor,true)

func _button(id:String,rect:Rect2,label:String,key:="",strong:=false)->void:
    buttons[id]=rect
    var lit:=id==hover
    var bg:=Color("087983") if strong else Color("eaf1f6")
    if lit:bg=Color("13999e") if strong else Color("cde8eb")
    var fg:=PAPER if strong else INK
    _box(rect,bg,10)
    _text(Vector2(rect.position.x+18,rect.get_center().y),label,20,fg)
    if key!="":
        var wide:=maxf(33.,FONT.get_string_size(key,HORIZONTAL_ALIGNMENT_LEFT,-1,16).x+16.)
        _key(Vector2(rect.end.x-13-wide*.5,rect.get_center().y),key,int(wide),not strong)

func _draw()->void:
    buttons.clear()
    if page==WALK:
        if not show_hud:return
        if actor.postcard:
            var side:float=maxf(.0,(size.x-size.y*actor.PHOTO_RATIO)*.5)
            draw_rect(Rect2(0,0,side,size.y),Color("091321ed"))
            draw_rect(Rect2(size.x-side,0,side,size.y),Color("091321ed"))
            if side>245.:
                _text(Vector2(39,60),"南湖    /    大创路",17,PALE)
                _text(Vector2(38,106),"和成中心",34,PAPER)
                _text(Vector2(38,151),"「武理之根」",20,GOLD)
                _text(Vector2(39,size.y-77),"L   光影     F12   竖幅照片",17,PAPER)
                _text(Vector2(39,size.y-42),"C   返回步行",17,PAPER)
        elif not actor.close_up:
            _hud()
    else:
        draw_rect(Rect2(Vector2.ZERO,size),Color("0a193876"))
        if page==PAUSE:
            _pause_page()
        else:
            _map_page()
    if note_time>0.:
        var opacity:=smoothstep(0.,.315,note_time)
        var w:=_local_label_font(note).get_string_size(note,HORIZONTAL_ALIGNMENT_LEFT,-1,20).x+54.
        var top:=56. if page==WALK else size.y-44.
        _box(Rect2(size.x*.5-w*.5,top-23,w,46),Color(DEEP,.86*opacity),23)
        _text(Vector2(size.x*.5,top),note,20,Color(PAPER,opacity),1)

func _hud()->void:
    var w:=_local_label_font(headline).get_string_size(headline,HORIZONTAL_ALIGNMENT_LEFT,-1,25).x
    _box(Rect2(38,34,w+118,73),Color(DEEP,.72),17,Color("ffffff36"),1)
    _mark(Vector2(76,70),1.03,PAPER,GOLD)
    _text(Vector2(114,56),"南北通道" if actor.in_link() else ("南湖南院" if actor.in_park() else "鉴湖校区"),15,Color("e1ecff"))
    _text(Vector2(113,83),headline,25,PAPER)
    var c:=Vector2(size.x-115,63)
    _box(Rect2(c-Vector2(84,25),Vector2(168,50)),Color(DEEP,.74),22)
    _key(c+Vector2(-53,0),"M")
    _text(c+Vector2(-14,0),"地图",18,PAPER,1)
    draw_line(c+Vector2(18,-10),c+Vector2(18,10),Color("8ea7bd"),1.)
    _key(c+Vector2(49,0),"Esc",45)
    if edge:
        _box(Rect2(size.x*.5-208,size.y-158,416,46),Color(DEEP,.83),22)
        _text(Vector2(size.x*.5,size.y-135),"已到达样板边界    ·    M 打开校园地图",19,PAPER,1)
    if fade>.003:
        var items:=[["WASD",73,"移动"],["鼠标",56,"环顾"],["Shift",61,"跑步"],["空格",56,"跳跃"],["V",33,"近景"],["L",33,"光影"]]
        var at:=Vector2(size.x*.5-414.,size.y-61.+(1.-fade)*9)
        _box(Rect2(at+Vector2(-23,-29),Vector2(875,58)),Color(DEEP,.74*fade),16)
        for i in items:
            _key(at+Vector2(i[1]*.5,0),i[0],i[1],false,fade)
            _text(at+Vector2(i[1]+11,0),i[2],19,Color(PAPER,fade))
            at.x+=i[1]+86.
    _text(Vector2(38,size.y-24),"© OpenStreetMap contributors  ·  ODbL 1.0",14,Color("ffffffee"),0,true)

func _title(at:Vector2,title:String,small:String)->void:
    _mark(at+Vector2(27,0),1.13,TEAL,Color("efa844"))
    _text(at+Vector2(71,-9),title,28,INK)
    _text(at+Vector2(72,19),small,15,MUTED)

func _pause_page()->void:
    var pos:=(size-Vector2(992,694))*.5
    _box(Rect2(pos+Vector2(0,8),Vector2(992,697)),Color("07153147"),24)
    _box(Rect2(pos,Vector2(992,694)),PAPER,24)
    _title(pos+Vector2(41,62),"漫步鉴湖","WHUT OPEN WORLD   /   "+headline)
    _text(pos+Vector2(946,61),"已暂停",21,MUTED,2)
    draw_line(pos+Vector2(44,115),pos+Vector2(947,115),Color("d5dfe7"),1.)
    var actions:=[["resume","继续漫步","Esc"],["guide","校园地图","M"],["home","回到广场","R"],
        ["portrait","退出近景" if actor.close_up else "人物近景","V"],["photo","拍摄照片","F12"],["folder","打开相册",""],["exit","退出游戏",""]]
    for i in actions.size():
        var a:Array=actions[i]
        _button(a[0],Rect2(pos+Vector2(43,145+i*67),Vector2(314,54)),a[1],a[2],i==0)
    var x:=pos.x+412.
    var y:=pos.y+147.
    _text(Vector2(x,y+9),"画面与声音",23,INK)
    var options:=[
        ["light","光影",main.lighting.TITLES[main.lighting.period],"L"],
        ["festival","晴潮装置","开启" if main.campus.exhibit.visible else "隐藏","G"],
        ["quality","画质","精致" if main.lighting.high_quality else "流畅","Q"],
        ["fullscreen","显示","全屏" if DisplayServer.window_get_mode()==DisplayServer.WINDOW_MODE_FULLSCREEN else "窗口","F11"],
        ["audio","声音","开启" if main.sound.enabled else "静音","T"],
        ["music","风过鉴湖","播放" if main.sound.score else "关闭","N"]]
    for i in options.size():
        var o:Array=options[i]
        var at:=Vector2(x+(i%2)*275.,y+37+floori(i/2.)*62)
        var rect:=Rect2(at,Vector2(259,51))
        buttons[o[0]]=rect
        _box(rect,PALE if hover==o[0] else Color("f0f4f5"),8)
        _text(at+Vector2(14,26),o[1],18,INK)
        _text(at+Vector2(178,26),o[2],18,TEAL,2)
        _key(at+Vector2(225,26),o[3],48,true)
    _text(Vector2(x+2,y+283),_crowd_switch_hint(),14,MUTED)
    _text(Vector2(x+276,y+250),"镜头灵敏度",17,INK)
    _text(Vector2(x+429,y+250),"%d%%"%roundi(actor.sensitivity/.0026*100),17,TEAL,2)
    _button("slower",Rect2(x+443,y+229,41,40),"－")
    _button("faster",Rect2(x+493,y+229,41,40),"＋")
    draw_line(Vector2(x,y+299),Vector2(x+534,y+299),Color("d5dfe7"),1.)
    _text(Vector2(x,y+331),"操作",22,INK)
    var actions2:=[["WASD","移动"],["鼠标","转动视角"],["Shift","按住跑步"],["滚轮","拉近或拉远"],["空格","跳跃"],["H","隐藏或显示界面"]]
    for i in actions2.size():
        var at:=Vector2(x+(i%2)*275,y+376+floori(i/2.)*42)
        _key(at+Vector2(36,0),actions2[i][0],72,true)
        _text(at+Vector2(88,0),actions2[i][1],18,MUTED)
    _text(pos+Vector2(44,655),"校园户外样板     0.1.0",15,MUTED)
    _text(pos+Vector2(949,655),"© OpenStreetMap contributors   ·   ODbL 1.0   ·   openstreetmap.org/copyright",15,MUTED,2)


func _xy(x:float,z:float)->Vector2:
    return map_origin+(Vector2(x,z)-Vector2(visible_map.x,visible_map.z))*map_scale

func _south_label(item:Array,action:String)->void:
    var spot:=_xy(item[0],item[1])
    var text:=str(item[2])
    var w:=FONT.get_string_size(text,HORIZONTAL_ALIGNMENT_LEFT,-1,17).x+16.
    var rect:=Rect2(spot-Vector2(w*.5,13.),Vector2(w,26.))
    var lit:=hover==action
    _box(rect,TEAL if lit else Color("fffaf0ee"),7,Color("c48f56"),1)
    _text(spot,text,17,PAPER if lit else Color("694b3a"),1)
    buttons[action]=rect.grow(3.)

func _map_page()->void:
    var pos:=(size-Vector2(1352,804))*.5
    _box(Rect2(pos+Vector2(0,7),Vector2(1352,805)),Color("081e3436"),24)
    _box(Rect2(pos,Vector2(1352,804)),PAPER,24)
    _title(pos+Vector2(39,52),"校园地图","WHUT OPEN WORLD")
    _button("resume",Rect2(pos+Vector2(1162,28),Vector2(155,47)),"返回","Esc")
    for i in PAGES.size():
        var r:=Rect2(pos+Vector2(261+i*99,28),Vector2(94,47))
        buttons["tab"+str(i)]=r
        var bg:=TEAL if tab==i else (PALE if hover=="tab"+str(i) else Color("eaf0f4"))
        _box(r,bg,10)
        _text(r.get_center(),PAGES[i].replace(" · ","·"),15,PAPER if tab==i else INK,1)
    visible_map=main.campus.manifest.modes.plans[tab]
    var content:=Rect2(pos+Vector2(34,102),Vector2(768,634))
    var extent:=Vector2(visible_map.width,visible_map.height)
    map_scale=minf(content.size.x/extent.x,content.size.y/extent.y)
    map_origin=content.get_center()-extent*map_scale*.5
    var area:=Rect2(map_origin,extent*map_scale)
    _box(content,Color("e3efeb"),11)
    draw_texture_rect(MAPS[tab],area,false)
    draw_rect(area,Color("92adae"),false,1.)
    var captions:Array
    var residences:Array=[]
    if tab==0:
        captions=[[-71,33,"鉴一"],[0,1,"爱特楼"],[-165,21,"教育超市"],[-117,13,"韵苑食堂"],
                [-125,126,"鉴   湖"],[-52,79,"鉴湖路"],[-166,-6,"鉴二"],[77,27,"鉴三"],[96,-49,"雅苑食堂"]]
        residences=[[-28,-60,"北一舍",0],[-235,-41,"北二舍",1],[-228,13,"北三舍",2],[-211,73,"北四舍",3]]
    elif tab==1:
        captions=[[-109,-227,"鉴湖足球场"],[-119,-128,"篮球场"],[-129,-76,"网球场"],[94,-69,"雅苑食堂"]]
        residences=[[-33,-72,"北一舍",0],[14,-53,"A1",4],[19,-87,"A2",5],[27,-121,"A3",6],[64,-117,"A4",7],
            [-35,-301,"一舍",8],[-39,-247,"二舍",9],[-35,-201,"三舍",10],[20,-302,"四舍",11],
            [20,-249,"五舍",12],[11,-205,"六舍",13],[65,-330,"七舍",14],[82,-270,"八舍",15]]
    elif tab==2:
        captions=[[-448,409,"立行楼"],[-445,446,"立言楼"],[-455,475,"立功楼"],
                  [-483,494,"立德楼"],[-538,422,"大创路"],[-657,435,"东坡路"]]
        _south_label([-759,412,"伯乐山"],"summit")
        var labels:=[[-603,598,"化学楼"],[-726,505,"数学与统计楼"],[-706,474,"理学院办公楼"],
            [-767,546,"力学楼"],[-769,594,"物理楼"],[-600,544,"化生大楼"],[-484,350,"立心楼"],
            [-484,564,"越苑食堂"],[-593,396,"资环学院楼"]]
        for j in labels.size():
            _south_label(labels[j],"south"+str(j))
    elif tab==3:
        captions=[[-115,62,"鉴湖校区"],[-374,72,"北段"],[-537,252,"南段"],
            [-473,443,"大创园"],[-657,400,"东坡路"]]
        _south_label([-202,-38,"鉴湖入口"],"passage0")
        _south_label([-616,334,"南湖入口"],"passage1")
    elif tab==4:
        captions=[[-1050,469,"智慧路"],[-814,390,"卓越路"],[-732,475,"理学院"]]
        var pins:=[[-917,523],[-917,605],[-915,296],[-776,298],[-1069,303],
                   [-913,230],[-1093,584],[-916,162],[-916,430]]
        for j in pins.size():
            var name_boxue:=str(main.campus.manifest.modes.boxue.landmarks[j].label)
            _south_label([pins[j][0],pins[j][1],name_boxue],"boxue"+str(j))
    elif tab==5:
        captions=[[-1234,311,"梅岭大道"],[-1143,429,"味苑路"]]
        var dorms:=[[-1386,582,"北一"],[-1400,551,"北二"],[-1419,513,"北三"],[-1437,482,"北四"],
            [-1456,444,"北五"],[-1470,413,"北六"],[-1413,361,"北七"],[-1493,377,"北八"],
            [-1340,343,"智园9"],[-1359,388,"智园10"],[-1379,431,"智园11"],
            [-1205,490,"智园12"],[-1206,572,"智园13"],[-1275,590,"智园14"],
            [-1280,483,"智苑食堂"],[-1373,613,"教育超市"],[-1418,328,"服务楼"],
            [-1499,346,"公寓附2"],[-1254,391,"篮球场"]]
        for j in dorms.size():_south_label(dorms[j],"zy"+str(j))
    elif tab==6:
        captions=[[-1112,654,"理工大道"],[-1177,801,"思睿路"],[-971,791,"智慧路"]]
        var hy_pins:=[[-1393,751,"慧园1舍"],[-1406,792,"慧园2舍"],[-1416,835,"慧园3舍"],
            [-1419,877,"慧园4舍"],[-1420,920,"慧园5舍"],[-1414,963,"慧园6舍"],
            [-1384,691,"慧苑食堂"],[-1243,767,"运动场"],[-1326,813,"网球场"],
            [-1227,918,"篮球场"],[-1314,944,"排球场"],[-1334,901,"羽毛球"]]
        for i in hy_pins.size():_south_label(hy_pins[i],"sport"+str(i))
    elif tab==7:
        captions=[[-1156,976,"厚德路"]]
        if main.campus.manifest.modes.has("wtz01"):
            _south_label([-927,1284,"卓越门内侧"],"wenzhi01")
        else:
            captions.append([-931,1288,"南门"])
        var arena_pins:=[[-1296,1100,"南湖主体育场"],[-1092,1014,"体育馆北门"],[-1092,1105,"体育馆南门"],
            [-1087,1219,"游泳馆南门"],[-1087,1167,"游泳馆北门"]]
        for i in arena_pins.size():_south_label(arena_pins[i],"sport"+str(i+12))
    elif tab==8:
        captions=[[-763,975,"厚德路"],[-763,899,"南湖校区南院"]]
        var se_pins:=[[-604,684,"越园1舍"],[-610,729,"越园2舍"],[-600,777,"越园3舍"],
            [-614,820,"越园4舍"],[-615,865,"越园5舍"],[-619,907,"越园6舍"],[-620,953,"越园7舍"],
            [-616,995,"卓园1舍"],[-618,1045,"卓园2舍"],[-621,1093,"卓园3舍"],
            [-622,1135,"卓园4舍"],[-624,1183,"卓园5舍"],[-785,692,"土木实验中心"]]
        for i in se_pins.size():_south_label(se_pins[i],"east"+str(i))
    for item in captions:
        _text(_xy(item[0],item[1]),item[2],18 if item[2]!="鉴   湖" else 24,PAPER,1,true)
    for item in residences:
        var spot:=_xy(item[0],item[1])
        var id:="hall"+str(item[3])
        var lit:=hover==id
        var width:=FONT.get_string_size(item[2],HORIZONTAL_ALIGNMENT_LEFT,-1,18).x+13.
        var label:=Rect2(spot-Vector2(width*.5,13.),Vector2(width,26.))
        _box(label,TEAL if lit else Color("fff9edeb"),6,Color("b18a69"),1)
        _text(spot,item[2],18,PAPER if lit else Color("663c29"),1)
        buttons[id]=label.grow(4.)
    var north:=content.position+Vector2(37,38)
    draw_circle(north,25.,Color("fffffff1"),true,-1.,true)
    var v:=Vector2.UP.rotated(plan.north)
    var t:=v.orthogonal()
    draw_colored_polygon(PackedVector2Array([north+v*18.,north+t*7.-v*5.,north,north-t*7.-v*5.]),TEAL)
    _text(north+Vector2(0,12),"N",13,INK,1)
    var offsets:=[Vector2(-21,-32),Vector2(30,-31),Vector2(30,18),Vector2(31,26),
                  Vector2(-29,17),Vector2(-31,24),Vector2(31,-19),Vector2(31,26),
                  Vector2(33,24),Vector2(-34,13)]
    for i in STOPS.size():
        if LAYERS[i]!=tab:continue
        var target:Vector3=STOPS[i][2]
        var pin:=_xy(target.x,target.z)
        var head:Vector2=pin+offsets[i]
        var color:=TEAL if hover in ["jump"+str(i),"map"+str(i)] else INK
        draw_line(head,pin,color,3.,true)
        draw_circle(pin,4.,color,true,-1.,true)
        draw_circle(head,18.,PAPER,true,-1.,true)
        draw_circle(head,15.,color,true,-1.,true)
        _text(head,str((i+1)%10),17,PAPER,1)
        buttons["map"+str(i)]=Rect2(head-Vector2(21,21),Vector2(42,42))
    var p:=_xy(actor.position.x,actor.position.z)
    if area.has_point(p):
        var facing:=Vector2(-sin(actor.yaw),-cos(actor.yaw))
        var side:=facing.orthogonal()
        draw_circle(p,14.,PAPER,true,-1.,true)
        draw_circle(p,11.,Color("ed693f"),true,-1.,true)
        draw_colored_polygon(PackedVector2Array([p+facing*20.,p+facing*6.+side*7.,p+facing*6.-side*7.]),Color("ed693f"))
        draw_circle(p,4.,PAPER,true,-1.,true)
    if tab!=_active_tab():
        _button("tabhome"+str(_active_tab()),Rect2(content.end-Vector2(151,57),Vector2(141,44)),"回到当前位置")
    var x:=pos.x+839.
    var y:=pos.y+111.
    draw_circle(Vector2(x+7,y+9),7.,Color("ed693f"),true,-1.,true)
    _text(Vector2(x+27,y+9),"当前位置   ·   "+headline,21,INK)
    var help:="点击楼名或地点前往   ·   数字键直达   ·   Tab 换页" if tab!=2 else "点击地点或按数字键前往   ·   Tab 切换地图"
    if tab==3:help="点击入口可前往。沿金色步行道连接南北院。"
    if tab==6:help="点选慧园门牌或场地。网球、排球与羽毛球网需从两侧绕行。"
    if tab==7:help="从体育馆北坡上行，经两侧连廊到游泳馆南坡。室内未开放。"
    if tab==8:help="卓园东侧三处架空连廊可步行穿过。楼门与通道位置为游戏设计。"
    if hover.begins_with("east"):
        help="点击前往   ·   "+str(main.campus.manifest.modes.southeast.landmarks[int(hover.substr(4))].label)
    if hover == "wenzhi01":help=WTZ_HINT
    if hover.begins_with("sport"):
        help="点击前往   ·   "+str(main.campus.manifest.modes.sports.landmarks[int(hover.substr(5))].label)
    if tab==5:help="点击门牌或球场前往。宿舍为室外场景，门位按游戏设计。"
    if hover.begins_with("zy"):
        help="点击前往   ·   "+str(main.campus.manifest.modes.zhiyuan.landmarks[int(hover.substr(2))].label)
    if tab==4:help="点击楼名直达门前。图书馆南北两侧均可登阶。"
    if hover.begins_with("boxue"):
        help="点击前往   ·   "+str(main.campus.manifest.modes.boxue.landmarks[int(hover.substr(5))].label)
    if hover.begins_with("south"):
        help="点击前往   ·   "+str(main.campus.manifest.modes.nanhu_facades[int(hover.substr(5))].label)
    if hover.begins_with("hall"):
        help="点击前往   ·   "+str(main.campus.manifest.modes.houses[int(hover.substr(4))][0])
    _text(Vector2(x,y+51),help,17,TEAL if hover.begins_with("hall") else MUTED)
    for i in STOPS.size():
        var row:=Rect2(x,y+78+i*48.,478.,43.)
        buttons["jump"+str(i)]=row
        var lit:=hover in ["jump"+str(i),"map"+str(i)]
        _box(row,PALE if lit else Color("edf3f6"),9)
        var at:=row.position
        var point:=at+Vector2(28,21.5)
        draw_circle(point,15.,TEAL if lit or LAYERS[i]==tab else MUTED,true,-1.,true)
        _text(point,str((i+1)%10),17,PAPER,1)
        _text(at+Vector2(59,21),STOPS[i][0],19,INK)
        _text(at+Vector2(196,21),STOPS[i][1],17,MUTED)
        _text(at+Vector2(452,21),"→",22,TEAL,1)
    _text(Vector2(x,y+586),"白色虚线内开放探索。通道步行线为游戏艺术复原。",17,MUTED)
    _text(Vector2(x,y+617),"游戏场景含艺术化改编，请勿用于现实导航。",17,MUTED)
    _text(pos+Vector2(34,776),"© OpenStreetMap contributors   ·   ODbL 1.0   ·   openstreetmap.org/copyright",15,MUTED)
    _text(pos+Vector2(1316,776),"M 关闭地图",16,MUTED,2)

