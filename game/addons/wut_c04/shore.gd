extends Node3D
## C04: one optional, scene-local encounter at the existing Jianhu east bank.
## This is a fictional student and portable kit, not a claims model of campus facilities.
const STAND:=Vector3(-84.70,0.,129.73)
const ACTOR:=Vector3(-84.34,0.,130.67)
const ENTRY_DISTANCE:=12.
const REACH:=2.50
const RADIO:="res://addons/wut_crowd_c02/radio.glb"
const RADIO_SHA:="e6a7905934d3e39321ad7ff54ba4d2bbe8ddef7e949f064082f3ef72f3c69e87"
const ACTOR_TINT:="res://cast/cloth.gdshader"
const TEXT_FONT:="res://addons/wut_c04/Shore-SC.otf"
const OPEN_LINE:="小弦：我录了三遍，开头都是我在喊试音。要不真让风先说话？"
const A_CHOICE:="［1］让路过的人先看见风"
const B_CHOICE:="［2］把听筒朝湖，先听一会儿"
const END_LINE:={"wind":"小弦：你看，不用我喊，风自己会开场。",
    "listen":"小弦：这一段不用念词。我想把没说话的声音留着。"}
var _game
var _player
var _router
var _stage:Node3D
var _prop:Node3D
var _radio:Node3D
var _skeleton:Skeleton3D
var _mat:Dictionary={}
var _font:FontFile
var _bone:Dictionary={}
var _wind:Node3D
var _ribbon:Node3D
var _horn:Node3D
var _fold:Node3D
var _ui:CanvasLayer
var _label:Label
var _hint:Label
var _opened := false
var _focus := false
var _unfit := false
var _choice := ""
var _clock := 0.
var _react := 0.
var _held := {}
var _input_changes := 0

func connect_scene(game:Node) -> void:
    # Original M/ESC pause the tree; UI must disappear while the prop clock stops.
    process_mode=Node.PROCESS_MODE_ALWAYS
    _game=game
    _player=game.player
    _router=get_node_or_null("/root/WutCampusHub")

func _active_context()->bool:
    return not get_tree().paused and _router!=null and _router.active_id=="NN" and not _router.busy         and get_tree().current_scene==_game and _player.control_enabled         and not _player.close_up and not _player.postcard and _game.guide.visible and _game.guide.show_hud         and _game.guide.page==_game.guide.WALK and not _game.guide.capturing

func _ray(a:Vector3,b:Vector3,mask:int)->Dictionary:
    var q:=PhysicsRayQueryParameters3D.create(a,b,mask,[_player.get_rid()])
    return get_world_3d().direct_space_state.intersect_ray(q)

func _dry_footing(p:Vector3,lateral:float,depth:float)->bool:
    # Use existing ground/collision only. A partly clipped or flooded kit
    # is safer left unmounted; never add a floor or move an old collider.
    for cx:float in [-1.,0.,1.]:
        for cz:float in [-1.,0.,1.]:
            var q:=p+Vector3(cx*lateral,0.,cz*depth)
            var surface:=_ray(q+Vector3.UP*.46,q-Vector3.UP*.19,1)
            if surface.is_empty() or absf(surface.position.y)>.046 or surface.normal.y<.96:
                return false
    var shape:=BoxShape3D.new()
    shape.size=Vector3(2.*lateral,1.87,2.*depth)
    var query:=PhysicsShapeQueryParameters3D.new()
    query.exclude=[_player.get_rid()]
    query.shape=shape
    query.transform=Transform3D(Basis.IDENTITY,p+Vector3.UP*.98)
    query.collision_mask=3
    return get_world_3d().direct_space_state.intersect_shape(query).is_empty()

func _paint(color:Color)->StandardMaterial3D:
    if _mat.has(color):return _mat[color]
    var m:=StandardMaterial3D.new()
    m.albedo_color=color
    m.roughness=.92
    m.cull_mode=BaseMaterial3D.CULL_DISABLED
    _mat[color]=m
    return m

func _mesh(host:Node3D,geometry:Mesh,position_:Vector3,tone:String)->MeshInstance3D:
    var i:=MeshInstance3D.new()
    i.mesh=geometry
    i.position=position_
    i.material_override=_paint(Color(tone))
    i.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    host.add_child(i)
    return i

func _board(host:Node3D,pt:Vector3,size_:Vector3,tone:String)->MeshInstance3D:
    var p:=BoxMesh.new()
    p.size=size_
    return _mesh(host,p,pt,tone)

func _ring(host:Node3D,pt:Vector3,r:float,rb:float,h:float,tone:String)->MeshInstance3D:
    var c:=CylinderMesh.new()
    c.top_radius=r
    c.bottom_radius=rb
    c.height=h
    c.radial_segments=20
    return _mesh(host,c,pt,tone)

func _strut(host:Node3D,from:Vector3,to:Vector3,w:float,tone:String)->void:
    var b:=_board(host,(from+to)*.5,Vector3(w,from.distance_to(to),w),tone)
    var d:=(to-from).normalized()
    b.basis=Basis(Quaternion(Vector3.UP,d))

func _cloth(host:Node3D,offset_y:float,size_y:float,tone:String)->void:
    # Two-tone hand-cut cloth, unbranded. Triangles readable from either side.
    var v:=PackedVector3Array([Vector3(0,offset_y,0),Vector3(0,offset_y-size_y,0),Vector3(.65,offset_y-size_y*.78,.06),
        Vector3(0,offset_y,0),Vector3(.65,offset_y-size_y*.78,.06),Vector3(.65,offset_y-size_y*.22,.06),
        Vector3(.65,offset_y-size_y*.22,.06),Vector3(.65,offset_y-size_y*.78,.06),Vector3(.80,offset_y-size_y*.50,.082)])
    var surface:=SurfaceTool.new()
    surface.begin(Mesh.PRIMITIVE_TRIANGLES)
    for a:Vector3 in v:surface.add_vertex(a)
    surface.generate_normals()
    var flag_mesh:=surface.commit()
    _mesh(host,flag_mesh,Vector3.ZERO,tone)

func _build_kit()->void:
    _prop=Node3D.new()
    _prop.name="SmallBorrowedRecordingKit"
    _prop.position=STAND
    _stage.add_child(_prop)
    # Fold-away trestle and portable tabletop, not a new fixed campus asset.
    for side:float in [-1.,1.]:
        _strut(_prop,Vector3(side*.27,.015,-.17),Vector3(-side*.20,.82,-.17),.037,"837064")
        _strut(_prop,Vector3(side*.27,.015,.17),Vector3(-side*.20,.82,.17),.037,"665659")
    _board(_prop,Vector3(0,.83,0),Vector3(.59,.039,.42),"b69372")
    _board(_prop,Vector3(-.11,.89,.012),Vector3(.25,.053,.19),"454550")
    _board(_prop,Vector3(-.105,.918,-.017),Vector3(.19,.013,.075),"71847e")
    _fold=_board(_prop,Vector3(.15,.894,-.061),Vector3(.18,.064,.18),"d6ba83")
    _wind=Node3D.new()
    _wind.name="HandCutOrangeWindRibbon"
    _wind.position=Vector3(-.22,.89,.063)
    _prop.add_child(_wind)
    _ring(_wind,Vector3(0,.45,0),.017,.027,.91,"d8c3a2")
    _ribbon=Node3D.new()
    _ribbon.position=Vector3(0,.82,0)
    _wind.add_child(_ribbon)
    _cloth(_ribbon,.06,.31,"e67948")
    _cloth(_ribbon,.005,.095,"f8e1b1")
    _horn=Node3D.new()
    _horn.name="TurquoiseListeningCone"
    _horn.position=Vector3(.079,1.113,-.02)
    _prop.add_child(_horn)
    _strut(_horn,Vector3(0,-.25,0),Vector3(0,.03,0),.033,"7c7168")
    var cone:=_ring(_horn,Vector3(0.,0.,.138),.249,.064,.48,"477b80")
    cone.rotation.x=PI*.5
    var rim:=_ring(_horn,Vector3(0.,0.,.371),.255,.246,.044,"a5c7b6")
    rim.rotation.x=PI*.5
    var inside:=_ring(_horn,Vector3(0.,0.,.399),.216,.212,.015,"234652")
    inside.rotation.x=PI*.5
    var mouth:=_ring(_horn,Vector3(0.,0.,-.123),.073,.067,.061,"8cc0b0")
    mouth.rotation.x=PI*.5
    _wind.visible=false
    _horn.visible=false

func _build_radio()->bool:
    if not FileAccess.file_exists(RADIO) or FileAccess.get_sha256(RADIO)!=RADIO_SHA:
        return false
    if not ResourceLoader.exists(RADIO) or not ResourceLoader.exists(ACTOR_TINT) or not FileAccess.file_exists(TEXT_FONT):
        return false
    _font=FontFile.new()
    if _font.load_dynamic_font(TEXT_FONT)!=OK:return false
    var asset:=load(RADIO) as PackedScene
    if not asset:return false
    _radio=asset.instantiate() as Node3D
    if not _radio:return false
    var bones:=_radio.find_children("*","Skeleton3D",true,false)
    if bones.size()!=1:
        _radio.free()
        return false
    _skeleton=bones[0]
    for key:String in ["Chest","Neck","Head","ArmL","ArmR","ElbowL","ElbowR","HandL","HandR"]:
        var n:=_skeleton.find_bone(key)
        if n<0:
            _radio.free()
            return false
        _bone[key]=n
    _radio.name="FictionalRadioStudent"
    _radio.position=ACTOR
    _radio.rotation.y=-2.92
    _stage.add_child(_radio)
    var shader:=load(ACTOR_TINT) as Shader
    var palette:Dictionary={}
    for mesh:MeshInstance3D in _radio.find_children("*","MeshInstance3D",true,false):
        for slot:int in mesh.get_surface_override_material_count():
            var label:=mesh.mesh.surface_get_material(slot).resource_name
            if not palette.has(label):
                var material:=ShaderMaterial.new()
                material.shader=shader
                material.set_shader_parameter("kind",int({"skin":2,"hair":1,"eyes":3}.get(label,0)))
                palette[label]=material
            mesh.set_surface_override_material(slot,palette[label])
    return true

func _mk_label(host:Node,font:Font,pt:Vector2,sz:int)->Label:
    var t:=Label.new()
    t.position=pt
    t.mouse_filter=Control.MOUSE_FILTER_IGNORE
    t.add_theme_font_override("font",font)
    t.add_theme_font_size_override("font_size",sz)
    t.add_theme_color_override("font_color",Color("fff1d7"))
    t.add_theme_color_override("font_shadow_color",Color("182d33"))
    t.add_theme_constant_override("shadow_offset_y",2)
    host.add_child(t)
    return t

func _build_screen()->void:
    _ui=CanvasLayer.new()
    _ui.layer=6
    add_child(_ui)
    _hint=_mk_label(_ui,_font,Vector2(56,250),21)
    _label=_mk_label(_ui,_font,Vector2(56,250),24)
    _hint.text="［E］听听小弦在录什么"
    _hint.hide()
    _label.hide()

func _mount()->void:
    if not _dry_footing(STAND,.66,.56) or not _dry_footing(ACTOR,.34,.35):
        _unfit=true
        return
    _stage=Node3D.new()
    _stage.name="C04ShoreKitAndCast"
    add_child(_stage)
    if not _build_radio():
        _unfit=true
        _stage.queue_free()
        _stage=null
        return
    _build_kit()
    _build_screen()

func _set_open(next:bool)->void:
    _opened=next
    if not _ui:return
    _hint.visible=_focus and not next
    _label.visible=_focus and next
    if next:
        var text:String=OPEN_LINE+"\n\n"+A_CHOICE+"\n"+B_CHOICE if _choice.is_empty() else END_LINE[_choice]+"  ［E］"
        if _label.text!=text:_label.text=text

func _can_talk()->bool:
    if not _stage or not _stage.visible or not _player.is_on_floor():
        return false
    if _player.position.distance_squared_to(STAND)>REACH*REACH:
        return false
    var point:=STAND+Vector3.UP*1.08
    var cam:Camera3D=_player.camera
    return cam.is_position_in_frustum(point) and _ray(cam.get_camera_transform().origin,point,3).is_empty()

func _act(dt:float)->void:
    _clock+=dt
    if not _choice.is_empty():
        _react=minf(1.,_react+dt/.64)
    var s:=smoothstep(0.,1.,_react)
    _wind.visible=_choice=="wind"
    _horn.visible=_choice=="listen"
    _fold.visible=s<.988
    _wind.scale.y=lerpf(.02,1.,s)
    _ribbon.rotation.y=.12*sin(_clock*3.9)+.085*sin(_clock*6.18)
    _ribbon.rotation.x=.057*sin(_clock*5.2)
    _horn.scale=Vector3.ONE*lerpf(.44,1.,s)
    _horn.rotation.y=lerpf(-2.32,-1.34,s)
    if _choice=="wind":
        _skeleton.set_bone_pose_rotation(_bone.Head,Quaternion.from_euler(Vector3(-.115*s,.13*s,.022*sin(_clock*2.1))))
        _skeleton.set_bone_pose_rotation(_bone.Chest,Quaternion.from_euler(Vector3(-.023*s,.051*s,0.)))
    elif _choice=="listen":
        _skeleton.set_bone_pose_rotation(_bone.Head,Quaternion.from_euler(Vector3(.103*s,.324*s,.158*s)))
        _skeleton.set_bone_pose_rotation(_bone.Chest,Quaternion.from_euler(Vector3(.029*s,.118*s,-.062*s)))
    else:
        _skeleton.set_bone_pose_rotation(_bone.Head,Quaternion.from_euler(Vector3(-.016,.054*sin(_clock*.87),.019*sin(_clock*1.1))))
    _skeleton.set_bone_pose_rotation(_bone.ArmL,Quaternion.from_euler(Vector3(-.041,.012,.053)))
    _skeleton.set_bone_pose_rotation(_bone.ArmR,Quaternion.from_euler(Vector3(-.037,-.012,-.055)))
    for k:String in ["ElbowL","ElbowR"]:
        _skeleton.set_bone_pose_rotation(_bone[k],Quaternion.from_euler(Vector3(-.182,0.,0.)))

func _physics_process(delta:float)->void:
    if not is_instance_valid(_player) or _unfit:return
    var here:bool=_active_context() and _player.position.distance_squared_to(STAND)<ENTRY_DISTANCE*ENTRY_DISTANCE
    if here and not _stage:_mount()
    if not _stage:return
    _stage.visible=here
    _focus=here and _can_talk()
    if not _focus and _opened:_opened=false
    _set_open(_opened)
    if here:_act(minf(delta,.034))

func _unhandled_key_input(e:InputEvent)->void:
    if not e is InputEventKey:return
    var key:int=e.physical_keycode if e.physical_keycode!=KEY_NONE else e.keycode
    if not key in [KEY_E,KEY_1,KEY_2]:return
    if not e.pressed:
        _held.erase(key)
        return
    if e.echo or _held.has(key):return
    _held[key]=true
    if not _focus or not _active_context() or not _can_talk():return
    if key==KEY_E:
        _set_open(not _opened)
        _input_changes+=1
        get_viewport().set_input_as_handled()
    elif _opened and _choice.is_empty():
        _choice="wind" if key==KEY_1 else "listen"
        _react=0.
        _input_changes+=1
        _set_open(true)
        get_viewport().set_input_as_handled()
