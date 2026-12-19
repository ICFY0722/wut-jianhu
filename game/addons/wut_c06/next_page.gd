extends Node3D
## C06 / 下一道题. One fictional student and one bench notebook.
## Everything is per West Library visit. Nothing opens or moves a door.
const SPOT:=Vector3(2.70,1.44,-3.54)
# The old invisible player collision is taller than its upholstered seat.
# Use the verified original W03 GLB fabric top for the book, not its proxy.
const BOOK:=Vector3(2.90,2.054,-4.605)
const EXISTING_BENCH_COLLIDER_Y:=2.2985
const DOOR:="res://addons/wut_mw_w03/reading_entry.gd"
const DOOR_SHA:="8269fff16c6c6a9f6e518e72c0c21f14edd266a4a2b81f4ad4c3dce1f3849d69"
const SHELL:="res://addons/wut_mw_w03/reading.glb"
const SHELL_SHA:="cc9397dd9e4d50718098af4192648a57576bb27e75135153034aac2d19e11b45"
const MODEL_SHA:="811232aa1135197ad52da86780404ec3f2450bfde0edcfd40ce3f0c070d24b0d"
const ASK:=0
const TAKE_A_WALK:=1
const BACK:=2
const DONE:=3
const TALK:="小栗：我折了三个页角，现在连卡在哪页都忘了。\n1 给卡住那页夹张书签\n2 先留张纸，记住想到哪一步\nF 收起"
const ANSWERS:={1:"小栗：回来了？那一页没跑。我们从折角接着算。",2:"小栗：我没写答案。左页留给你，右页是我的。"}
const BOOKMARK:="夹张书签"
const SCRATCH:="留张草稿"
var phase:=ASK
var choice:=0
var opened:=false
var visit_steps:=0.
var replies:=0
var close_count:=0
var sent:=false
var focus:=false
var _held:Dictionary={}
var _game
var _door
var _atlas
var _p:CharacterBody3D
var _model:Node3D
var _rig:Skeleton3D
var _bones:Dictionary={}
var _stand:Node3D
var _tab:Node3D
var _paper_hinge:Node3D
var _spread:Node3D
var _closed_book:Node3D
var _font:FontFile
var _label:Label
var _fail:=false
var _made:=false
var _clock:=0.
var _resolve:=0.
var _away_from_response:=Vector3.INF
var _last_pos:=Vector3.INF

func connect_scene(scene:Node,atlas:Node)->void:
    process_mode=Node.PROCESS_MODE_ALWAYS
    _game=scene
    _atlas=atlas
    _p=_game.player
    _door=get_parent()
    if _door!=_game.campus.reading_foyer or not _door.active or _door.get_meta("osm","")!="w265387578":
        _fail=true
        return
    if not FileAccess.file_exists(DOOR) or FileAccess.get_sha256(DOOR)!=DOOR_SHA or not FileAccess.file_exists(SHELL) or FileAccess.get_sha256(SHELL)!=SHELL_SHA:
        _fail=true

func local_spot()->Vector3:return _door.to_local(_p.global_position)

func _ray(a:Vector3,b:Vector3)->Dictionary:
    return _p.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(_door.to_global(a),_door.to_global(b),1,[_p.get_rid()]))

func _safe_set()->bool:
    for x:float in [-.24,.0,.24]:
        for z:float in [-.21,.0,.21]:
            var a:=SPOT+Vector3(x,.38,z)
            var hit:=_ray(a,a-Vector3.UP*.58)
            if hit.is_empty() or absf(_door.to_local(hit.position).y-SPOT.y)>.026 or hit.normal.y<.96:
                return false
    for x:float in [-.23,.0,.23]:
        for z:float in [-.12,.0,.12]:
            var a:=Vector3(BOOK.x+x,EXISTING_BENCH_COLLIDER_Y+.22,BOOK.z+z)
            var hit:=_ray(a,a-Vector3.UP*.44)
            if hit.is_empty() or absf(_door.to_local(hit.position).y-EXISTING_BENCH_COLLIDER_Y)>.029 or hit.normal.y<.96:
                return false
    var volume:=BoxShape3D.new()
    volume.size=Vector3(.59,1.72,.56)
    var q:=PhysicsShapeQueryParameters3D.new()
    q.shape=volume
    q.collision_mask=1
    q.transform=Transform3D(_door.global_basis,_door.to_global(SPOT+Vector3.UP*.89))
    q.exclude=[_p.get_rid()]
    return _p.get_world_3d().direct_space_state.intersect_shape(q,1).is_empty()

func _paint(col:String)->StandardMaterial3D:
    var m:=StandardMaterial3D.new()
    m.albedo_color=Color(col)
    m.roughness=.95
    return m

func _paper(host:Node3D,v:Vector3,sz:Vector3,col:String,yaw:float=0.)->MeshInstance3D:
    var node:=MeshInstance3D.new()
    var mesh:=BoxMesh.new()
    mesh.size=sz
    node.mesh=mesh
    node.material_override=_paint(col)
    node.position=v
    node.rotation.y=yaw
    host.add_child(node)
    return node

func _new_graph()->void:
    _stand=Node3D.new()
    _stand.name="NextPageOnOriginalBench"
    _stand.position=BOOK
    _stand.rotation.y=-.42
    add_child(_stand)
    _closed_book=Node3D.new()
    _closed_book.name="ExistingChoice_NotYetReplied"
    _stand.add_child(_closed_book)
    _paper(_closed_book,Vector3(0.,.025,0.),Vector3(.415,.044,.318),"4a4154")
    _paper(_closed_book,Vector3(-.005,.035,-.003),Vector3(.377,.026,.277),"bfb3a1")
    _paper(_closed_book,Vector3(0.,.057,-.005),Vector3(.413,.012,.312),"694f60")
    _paper(_closed_book,Vector3(.118,.064,-.011),Vector3(.024,.009,.276),"bf9b6a")
    _tab=Node3D.new()
    _tab.name="FoldedBookmark"
    _stand.add_child(_tab)
    _paper(_tab,Vector3(.007,.022,.022),Vector3(.452,.035,.336),"594b63")
    _paper(_tab,Vector3(0.,.043,.005),Vector3(.424,.018,.294),"f2e3c2")
    _paper_hinge=Node3D.new()
    _paper_hinge.position=Vector3(.048,.053,-.033)
    _paper_hinge.rotation.x=-1.44
    _tab.add_child(_paper_hinge)
    var marker:=_paper(_paper_hinge,Vector3(0.,.170,0.),Vector3(.139,.338,.016),"d58f4d")
    marker.rotation.z=-.12
    _paper(_paper_hinge,Vector3(.004,.274,.005),Vector3(.087,.022,.023),"fff0ca")
    _paper(_paper_hinge,Vector3(.002,.145,.002),Vector3(.117,.021,.023),"ba743f")
    _tab.hide()
    _spread=Node3D.new()
    _spread.name="TwoBlankSides"
    _stand.add_child(_spread)
    # The folded original role's own file cover supports the spread,
    # not a floating 'table' or new furnishing in the real library.
    _paper(_spread,Vector3(0.,.018,.030),Vector3(.575,.032,.358),"4b5367")
    var support:=_paper(_spread,Vector3(0.,.106,-.094),Vector3(.463,.119,.227),"55556a")
    support.rotation.x=.36
    var hinge:=Node3D.new()
    hinge.position=Vector3(0.,.033,.180)
    hinge.rotation.x=.43
    _spread.add_child(hinge)
    for s:float in [-1.,1.]:
        var a:=Node3D.new()
        a.position=Vector3(s*.142,0.,-.179)
        a.rotation.z=s*.09
        hinge.add_child(a)
        _paper(a,Vector3(0.,.023,.007),Vector3(.294,.044,.393),"577474")
        _paper(a,Vector3(0.,.050,.005),Vector3(.268,.019,.366),"f1e5cb")
        for m in 5:
            _paper(a,Vector3(.019,.062,-.114+.054*float(m)),Vector3(.191,.003,.005),"929487")
        _paper(a,Vector3(-.069,.063,.139),Vector3(.067,.003,.008),"9b6549")
    var b:=_paper(hinge,Vector3(.232,.065,-.232),Vector3(.015,.015,.19),"bb804c")
    b.rotation.y=.23
    _spread.hide()

func _make_panel()->void:
    var layer:=CanvasLayer.new()
    layer.layer=10
    add_child(layer)
    var screen:=Control.new()
    layer.add_child(screen)
    screen.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    screen.mouse_filter=Control.MOUSE_FILTER_IGNORE
    _label=Label.new()
    screen.add_child(_label)
    _label.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
    _label.offset_left=-445.
    _label.offset_right=-27.
    _label.offset_top=-253.
    _label.offset_bottom=-109.
    _label.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
    _label.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
    _label.mouse_filter=Control.MOUSE_FILTER_IGNORE
    _label.add_theme_font_override("font",_font)
    _label.add_theme_font_size_override("font_size",18)
    _label.add_theme_color_override("font_color",Color("f2e4cf"))
    var bg:=StyleBoxFlat.new()
    bg.bg_color=Color("272337ee")
    bg.border_color=Color("b5976e")
    bg.set_border_width_all(1)
    bg.set_corner_radius_all(8)
    bg.content_margin_left=14.0
    bg.content_margin_right=14.0
    bg.content_margin_top=8.0
    bg.content_margin_bottom=8.0
    _label.add_theme_stylebox_override("normal",bg)
    _label.hide()

func _mount()->void:
    if not _safe_set():
        _fail=true
        return
    var base:String=get_script().resource_path.get_base_dir()
    var path:=base.path_join("student_next.glb")
    if not FileAccess.file_exists(path) or FileAccess.get_sha256(path)!=MODEL_SHA:
        _fail=true
        return
    _font=FontFile.new()
    if _font.load_dynamic_font(base.path_join("Page-SC.otf"))!=OK:
        _fail=true
        return
    var doc:=GLTFDocument.new()
    var state:=GLTFState.new()
    if doc.append_from_file(path,state)!=OK:
        _fail=true
        return
    var mesh:=doc.generate_scene(state) as Node3D
    if mesh==null:
        _fail=true
        return
    var rigs:=mesh.find_children("*","Skeleton3D",true,false)
    if rigs.size()!=1 or rigs[0].get_bone_count()!=25:
        mesh.free()
        _fail=true
        return
    _rig=rigs[0]
    for key:String in ["ArmL","ArmR","ElbowL","ElbowR","HandL","HandR","Neck","Head","Chest","LidL","LidR"]:
        var bone:=_rig.find_bone(key)
        if bone<0:
            mesh.free()
            _fail=true
            return
        _bones[key]=bone
    _model=mesh
    _model.name="XiaoLi_FictionalStudent"
    _model.position=SPOT
    _model.rotation.y=-1.04
    add_child(_model)
    _new_graph()
    _make_panel()
    _made=true

func _scene_ok()->bool:
    return not _fail and is_instance_valid(_p) and is_instance_valid(_atlas) and _atlas.active_id=="MWL" and not _atlas.busy and get_tree().current_scene==_game

func _focus(q:Vector3)->bool:
    if not _made or not _scene_ok() or get_tree().paused or not _p.control_enabled or _p.get("close_up") or _p.get("postcard") or not is_instance_valid(_game.hud) or not _game.hud.visible:
        return false
    if q.y<1.391 or q.y>1.54 or q.x<-.57 or q.x>2.18 or q.z< -4.63 or q.z> -1.94 or Vector2(q.x-SPOT.x,q.z-SPOT.z).length()>2.36:
        return false
    var cam:Camera3D=_p.get("camera")
    if cam==null or not cam.is_current() or _p.get("moving_speed")>.22:
        return false
    var point:Vector3=_door.to_global(SPOT+Vector3.UP*1.14)
    if not cam.is_position_in_frustum(point) or not cam.get_viewport().get_visible_rect().grow(-35.).has_point(cam.unproject_position(point)):
        return false
    var ray:=PhysicsRayQueryParameters3D.create(cam.get_camera_transform().origin,point,1,[_p.get_rid()])
    return _p.get_world_3d().direct_space_state.intersect_ray(ray).is_empty()

func _pose(k:String,x:float,y:float,z:float)->void:
    _rig.set_bone_pose_rotation(_bones[k],Quaternion.from_euler(Vector3(x,y,z)))

func _idle(dt:float)->void:
    _clock+=dt
    _resolve=move_toward(_resolve,1. if phase==DONE else 0.,dt*3.5)
    var breathe:=sin(_clock*1.72)
    var listen:=.5+.5*sin(_clock*.73)
    var reveal:=_resolve*_resolve*(3.-2.*_resolve)
    _pose("Chest",.018*breathe, .013*listen, -.017)
    _pose("Neck",.025+.013*breathe,0.,.022)
    _pose("Head",.113+.019*breathe-(.208 if choice==1 else .127)*reveal,.029+.125*reveal, .037-.057*reveal)
    _pose("ArmL",-.047,.02,.082)
    _pose("ElbowL",-.18-.036*breathe,-.03,.023)
    _pose("HandL",.018,.0,.0)
    _pose("ArmR",-.055-.13*reveal,-.04,-.095)
    _pose("ElbowR",-.125-(.45 if choice==1 else .26)*reveal,.072,-.035)
    _pose("HandR",.076,.052,.019)
    var w:=fposmod(_clock+.41,3.89)
    var lid:=1.-.94*sin(w/.14*PI) if w<.14 else 1.
    for part:String in ["LidL","LidR"]:
        _rig.set_bone_pose_scale(_bones[part], Vector3(1.,lid,1.))
    if phase==DONE:
        _paper_hinge.rotation.x=lerpf(-1.44,.17,reveal)
        _spread.rotation.y=lerpf(-.46,.0,reveal)

func _present()->void:
    if not focus:
        _label.hide()
        if opened:
            opened=false
            close_count+=1
        return
    _label.show()
    if opened and phase==ASK:_label.text=TALK
    elif opened and phase==DONE:_label.text=ANSWERS[choice]+"\nF 收起"
    elif phase==TAKE_A_WALK:_label.text="小栗低头理纸。先走开两步，再回来。"
    elif phase==BACK:_label.text="F 回到小栗身边"
    else:_label.text="F 和小栗说句话" if phase==ASK else "F 再听一遍"

func _physics_process(dt:float)->void:
    if not _scene_ok():return
    var q:=local_spot()
    if not _made:
        if get_tree().paused or SPOT.distance_squared_to(q)>121.:return
        _mount()
        if not _made:return
    focus=_focus(q)
    if phase==TAKE_A_WALK and not get_tree().paused and _p.control_enabled and _p.is_on_floor() and _p.get("moving_speed")>.23 and absf(q.y-1.44)<.11 and q.z<-.61 and q.z> -8.51 and absf(q.x)<3.89 and _last_pos.is_finite():
        var d:=Vector2(q.x-_last_pos.x,q.z-_last_pos.z).length()
        if d>.003 and d<.12:
            visit_steps+=d
            if visit_steps>=1.25 and Vector2(q.x-SPOT.x,q.z-SPOT.z).length()>=3.18:
                phase=BACK
                _away_from_response=q
    _last_pos=q
    if not get_tree().paused and _p.control_enabled:
        _idle(dt)
    _present()

func _unhandled_key_input(e:InputEvent)->void:
    if not e is InputEventKey:return
    var k:Key=e.physical_keycode if e.physical_keycode!=KEY_NONE else e.keycode
    if k not in [KEY_F,KEY_1,KEY_2]:return
    if not e.pressed:
        _held.erase(k)
        return
    var held:=_held.has(k)
    _held[k]=true
    if held or e.echo or e.alt_pressed or e.shift_pressed or e.is_command_or_control_pressed() or not _scene_ok() or not _focus(local_spot()):
        return
    if k==KEY_F:
        if phase==TAKE_A_WALK:return
        if phase==BACK:
            phase=DONE
            replies+=1
            _closed_book.hide()
            _tab.visible=choice==1
            _spread.visible=choice==2
            sent=true
            opened=true
        else:
            opened=not opened
            if not opened:close_count+=1
    else:
        if phase!=ASK or not opened:return
        choice=1 if k==KEY_1 else 2
        phase=TAKE_A_WALK
        _last_pos=local_spot()
        opened=false
    get_viewport().set_input_as_handled()
    _present()
