extends Node3D
## W04: the only opening is the photo-backed south door in menu item 11.
## Floor plan, operational behavior, furniture and all interior finishes are game fiction.
const DIR:="res://addons/wut_mw_w04/"
const TYPE:=preload("res://addons/wut_mw_w04/YifuForecourt-SC.otf")
const Q_DOOR:=.820
const HALF:=.665
const STROKE:=1.352
const HEAD:=2.965
var spec:Dictionary={}
var visual:Dictionary={}
var shape_root:StaticBody3D
var leaves:Array[AnimatableBody3D]=[]
var lamps:Array[OmniLight3D]=[]
var caption:Label
var scene:Node
var opened:=false
var amount:=0.
var transitions:=0
var ready_stamp:=false
var focal_saved:=0.
var camera_clamp_frames:=0
var focal_actor:CharacterBody3D

func prepare(data:Dictionary)->bool:
    name="W04_YifuSouthFoyer"
    var item:Variant=JSON.parse_string(FileAccess.get_file_as_string(DIR+"portal.json"))
    if not item is Dictionary or item.get("schema","")!="whut.w04/1":return false
    if item.get("way","")!="w265390614" or item.get("scene","")!="MWY":return false
    var landmark:Dictionary=data.get("yifu",{})
    if landmark.get("plan_uid","")!="w265390614" or landmark.get("axis_origin_local_xz",[])!=item.origin_local_xz:return false
    if data.get("zone","")!="MW" or data.get("zone_origin_xz_m",[])!=[256.,-1024.]:return false
    for key:String in item.original:
        if FileAccess.get_sha256("res://"+key)!=item.original[key]:return false
    for key:String in item.visual_swaps:
        var new_file:String="res://"+str(item.visual_swaps[key].path)
        if FileAccess.get_sha256(new_file)!=item.visual_swaps[key].sha256 or not ResourceLoader.exists(new_file,"PackedScene"):return false
        visual["res://"+key]=new_file
    var wall_ids:Array[int]=[]
    for row:Dictionary in item.collision:
        var current:int=data.colliders.find(row.before)
        if current<0 or data.colliders.count(row.before)!=1 or current in wall_ids:return false
        wall_ids.append(current)
    if wall_ids.size()!=3:return false
    for i in wall_ids.size():
        var rec:Dictionary=item.collision[i]
        data.colliders[wall_ids[i]]=rec.replace
        data.colliders.append_array(rec.append)
    position=Vector3(item.origin_local_xz[0],0.,item.origin_local_xz[1])
    rotation.y=float(item.yaw)
    spec=item
    data.w04_entry={"uid":"w265390614","scope":"MWY only","location":"south","game_foyer":true,"no_rear_or_laboratory":true}
    set_meta("scope","Actual south front as a public exterior reference; room and door motion inferred for the game.")
    set_meta("osm","w265390614")
    return true

func _material(tint:Color,rough:=.85,metal:=0.,glass:=false)->StandardMaterial3D:
    var s:=StandardMaterial3D.new()
    s.albedo_color=tint
    s.roughness=rough
    s.metallic=metal
    if glass:
        s.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
        s.cull_mode=BaseMaterial3D.CULL_DISABLED
    return s

func _block(owner:Node3D,tag:String,at:Vector3,dim:Vector3,finish:Material)->void:
    var m:=MeshInstance3D.new()
    m.name=tag
    var solid:=BoxMesh.new()
    solid.size=dim
    m.mesh=solid
    m.position=at
    m.material_override=finish
    if finish is StandardMaterial3D and finish.transparency!=BaseMaterial3D.TRANSPARENCY_DISABLED:
        m.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    owner.add_child(m)

func _coll(owner:Node3D,at:Vector3,dim:Vector3)->void:
    var sh:=BoxShape3D.new()
    sh.size=dim
    var c:=CollisionShape3D.new()
    c.shape=sh
    c.position=at
    owner.add_child(c)

func _fixture(owner:Node3D,tag:String,at:Vector3,dim:Vector3,finish:Material)->void:
    _block(owner,tag,at,dim,finish)
    _coll(shape_root,at,dim)

func _pier(mark:String,x:float,y:float,h:float,r:float,finish:Material)->void:
    var m:=MeshInstance3D.new()
    m.name=mark
    m.position=Vector3(x,y,3.792)
    var shell:=CylinderMesh.new()
    shell.height=h
    shell.top_radius=r
    shell.bottom_radius=r
    shell.radial_segments=20
    shell.rings=1
    m.mesh=shell
    m.material_override=finish
    add_child(m)
    # The untouched original approach boxes support these replacements.

func _label(words:String,at:Vector3,design_m:float,ink:Color)->void:
    var l:=Label3D.new()
    l.name="FoyerPlaque"
    l.font=TYPE
    l.font_size=110
    l.pixel_size=design_m/110.
    l.position=at
    l.text=words
    l.modulate=ink
    l.outline_modulate=Color("342b25")
    l.outline_size=0
    l.double_sided=false
    l.shaded=false
    l.visibility_range_end=24.
    add_child(l)

func _light(at:Vector3,reach:float,tint:Color)->void:
    var l:=OmniLight3D.new()
    l.position=at
    l.omni_range=reach
    l.light_color=tint
    l.omni_attenuation=1.8
    l.light_specular=.194
    l.distance_fade_enabled=true
    l.distance_fade_begin=16.
    l.distance_fade_length=16.
    l.shadow_enabled=false
    add_child(l)
    lamps.append(l)

func _finish()->void:
    var warm:=_material(Color("c7beaf"))
    var plaster:=_material(Color("ded6c2"))
    var stone:=_material(Color("a49985"),.74)
    var skirting:=_material(Color("77746c"))
    var dark:=_material(Color("283032"),.51,.19)
    var pearl:=_material(Color("b4b7af"),.43,.12)
    var brass:=_material(Color("9d8050"),.36,.47)
    var ceiling:=_material(Color("e6dcc6"))
    var diffuse:=_material(Color("ffe5ad"),.42)
    diffuse.emission_enabled=true
    diffuse.emission=Color(.98,.72,.42)
    diffuse.emission_energy_multiplier=.48
    for s:float in [-1.,1.]:
        var suffix: String="West" if s<0. else "East"
        _pier("RoundCanopyPier"+suffix,s*3.27,3.301,6.503,.247,warm)
        _pier("RoundStoneSeat"+suffix,s*3.27,.221,.435,.318,stone)
        _pier("RoundPierCap"+suffix,s*3.27,6.420,.164,.300,pearl)
    _fixture(self,"FoyerWestWall",Vector3(-2.86,1.87,-3.03),Vector3(.20,3.74,6.184),plaster)
    _fixture(self,"FoyerEastWall",Vector3(2.86,1.87,-3.03),Vector3(.20,3.74,6.184),plaster)
    _fixture(self,"FoyerBack",Vector3(0.,1.87,-6.169),Vector3(5.82,3.74,.23),plaster)
    _fixture(self,"FoyerCeiling",Vector3(0.,3.825,-3.00),Vector3(5.85,.21,6.30),ceiling)
    # Floor collision is the existing walkable y=0 world floor, not a second overlapping plane.
    _block(self,"FloorBed",Vector3(0.,.002,-2.515),Vector3(5.52,.010,7.15),skirting)
    var floor_finishes:Array[Material]=[
        _material(Color("bcb39f")),_material(Color("c5baa5")),_material(Color("b0a894")),
        _material(Color("c2baa9")),_material(Color("beb4a0"))]
    for j in 11:
        for i in 8:
            var shift:=.040 if j%2==0 else -.040
            _block(self,"Travertine",Vector3((i-3.5)*.685+shift,.010,.782-j*.628),
                Vector3(.671,.006,.614),floor_finishes[(i*13+j*19+i*j)%floor_finishes.size()])
    _block(self,"ThresholdStrip",Vector3(0.,.015,.830),Vector3(2.667,.013,.18),pearl)
    for s:float in [-1.,1.]:
        _block(self,"Skirting",Vector3(s*2.741,.137,-2.96),Vector3(.037,.238,6.06),skirting)
        _block(self,"LinedDado",Vector3(s*2.739,1.07,-3.21),Vector3(.047,.04,5.04),brass)
        for j in 5:
            _block(self,"WarmWallPanel",Vector3(s*2.738,1.56,-1.3-j*.925),Vector3(.025,.944,.836),warm)
        _block(self,"DoorJamb",Vector3(s*1.344,1.479,Q_DOOR),Vector3(.053,2.958,.21),pearl)
        _block(self,"ReturnGuide",Vector3(s*1.37,2.923,Q_DOOR-.10),Vector3(.065,.14,.960),dark)
    _block(self,"DoorLintelEdge",Vector3(0.,2.952,Q_DOOR),Vector3(2.74,.061,.219),pearl)
    for zz:float in [-1.47,-3.55,-5.20]:
        _block(self,"CeilingLinearMount",Vector3(0.,3.719,zz),Vector3(2.17,.038,.16),dark)
        _block(self,"WarmDiffuser",Vector3(0.,3.694,zz),Vector3(1.96,.014,.087),diffuse)
    _block(self,"FoyerBackFeature",Vector3(0.,1.83,-6.038),Vector3(4.41,2.304,.06),warm)
    _block(self,"FoyerInset",Vector3(0.,1.830,-5.995),Vector3(3.991,1.946,.05),plaster)
    _block(self,"PlaqueRule",Vector3(0.,1.786,-5.967),Vector3(2.86,.018,.014),brass)
    _label("逸夫楼",Vector3(0.,2.215,-5.959),.280,Color("63543a"))
    _label("游戏前厅 · 非实景",Vector3(0.,1.426,-5.959),.127,Color("6b675b"))
    _fixture(self,"SeatLeft",Vector3(-2.23,.241,-4.63),Vector3(.91,.435,1.90),stone)
    _block(self,"SeatLeatherTop",Vector3(-2.23,.495,-4.63),Vector3(.933,.107,1.921),dark)
    _fixture(self,"SeatRight",Vector3(2.23,.241,-4.63),Vector3(.91,.435,1.90),stone)
    _block(self,"SeatLeatherTop",Vector3(2.23,.495,-4.63),Vector3(.933,.107,1.921),dark)
    _light(Vector3(0.,2.980,-.57),4.02,Color("ffdc9b"))
    _light(Vector3(.01,3.40,-3.03),4.82,Color("ffeada"))
    _light(Vector3(0.,3.24,-5.20),3.45,Color("f1cc91"))

func _leaf(s:float)->void:
    var moving:=AnimatableBody3D.new()
    moving.name="W04GlassLeft" if s<0. else "W04GlassRight"
    moving.sync_to_physics=false
    moving.collision_layer=1
    moving.collision_mask=0
    moving.position=Vector3(s*HALF,0.,Q_DOOR)
    _coll(moving,Vector3(0.,1.430,0.),Vector3(1.338,2.861,.122))
    var glass:=_material(Color(.39,.55,.60,.205),.24,.16,true)
    var silver:=_material(Color("a7a9a3"),.31,.45)
    var metal:=_material(Color("8c7349"),.28,.55)
    _block(moving,"BlueGreyGlass",Vector3(0.,1.43,0.),Vector3(1.267,2.723,.031),glass)
    for side:float in [-1.,1.]:
        _block(moving,"VerticalDoorTrim",Vector3(side*.641,1.435,0.),Vector3(.040,2.876,.076),silver)
    for y:float in [.064,2.79]:
        _block(moving,"HorizontalDoorTrim",Vector3(0.,y,0.),Vector3(1.322,.098,.078),silver)
    _block(moving,"MidDoorTrim",Vector3(0.,1.022,0.),Vector3(1.31,.028,.055),silver)
    for k:float in [-1.,1.]:
        _block(moving,"Handle",Vector3(-s*.444,1.207,k*.083),Vector3(.034,.357,.045),metal)
    add_child(moving)
    leaves.append(moving)

func _hint()->void:
    var layer:=CanvasLayer.new()
    layer.name="YifuFoyerCue"
    layer.layer=8
    add_child(layer)
    caption=Label.new()
    caption.name="Cue"
    caption.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
    caption.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
    caption.mouse_filter=Control.MOUSE_FILTER_IGNORE
    caption.add_theme_font_override("font",TYPE)
    caption.add_theme_font_size_override("font_size",19)
    caption.add_theme_color_override("font_color",Color("fff2d9"))
    var p:=StyleBoxFlat.new()
    p.bg_color=Color("1c2528ee")
    p.set_corner_radius_all(6)
    p.border_color=Color("baa274ae")
    p.border_width_bottom=2
    caption.add_theme_stylebox_override("normal",p)
    layer.add_child(caption)
    caption.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
    caption.offset_left=-181.
    caption.offset_right=181.
    caption.offset_top=-147.
    caption.offset_bottom=-108.
    caption.hide()

func _ready()->void:
    process_priority=-12
    scene=get_parent().get_parent()
    shape_root=StaticBody3D.new()
    shape_root.name="YifuFoyerShell"
    shape_root.collision_layer=1
    shape_root.collision_mask=0
    add_child(shape_root)
    _finish()
    _leaf(-1.)
    _leaf(1.)
    _hint()
    ready_stamp=true
    sync(1.,0.)

func sync(dusk:float,night:float)->void:
    if not ready_stamp:return
    lamps[0].light_energy=.62+.31*dusk-.08*night
    lamps[1].light_energy=1.21+.24*dusk+.38*night
    lamps[2].light_energy=.81+.22*dusk+.23*night

func _can_act()->bool:
    if not ready_stamp or not is_instance_valid(scene):return false
    var hero=scene.get("player")
    return is_instance_valid(hero) and hero.is_inside_tree() and hero.control_enabled and hero.camera.is_current() and not get_tree().paused

func _near(q:Vector3)->bool:
    return absf(q.x)<1.15 and q.z>-.62 and q.z<2.36 and q.y>=-.04 and q.y<.82

func _unhandled_input(event:InputEvent)->void:
    if not event is InputEventKey or not event.pressed or event.echo or event.alt_pressed or event.is_command_or_control_pressed():return
    if (event.physical_keycode if event.physical_keycode!=KEY_NONE else event.keycode)!=KEY_E:return
    if not _can_act() or (scene.testing and event.device!=17):return
    if not _near(to_local(scene.player.global_position)):return
    get_viewport().set_input_as_handled()
    opened=true

func _physics_process(dt:float)->void:
    if not _can_act():
        if is_instance_valid(caption):caption.hide()
        return
    var q:=to_local(scene.player.global_position)
    if q.z>7.9 or absf(q.x)>5.45 or q.z< -6.42:opened=false
    elif amount>0. and absf(q.x)<2.84 and q.z<5.9:opened=true
    var weight:=move_toward(amount,1. if opened else 0.,dt/.62)
    if weight!=amount:
        if amount<=0. and weight>0.:transitions+=1
        amount=weight
        var travel:=HALF+STROKE*smoothstep(0.,1.,amount)
        leaves[0].position.x=-travel
        leaves[1].position.x=travel
    var s:=""
    if _near(q) and not opened:s="逸夫楼    ·    E 开门"
    elif absf(q.x)<2.85 and q.z<-.25 and q.z> -6.12:s="游戏前厅 · 非实景"
    elif absf(q.x)<3.44 and q.z>.95 and q.z<7.2:s="逸夫楼 · 南门入口"
    var visible_:bool=not s.is_empty() and is_instance_valid(scene.hud) and scene.hud.visible
    if visible_ and caption.text!=s:caption.text=s
    if caption.visible!=visible_:caption.visible=visible_

func _process(_dt:float)->void:
    if not _can_act():return
    var hero:CharacterBody3D=scene.player
    var q:=to_local(hero.get_global_transform_interpolated().origin)
    if absf(q.x)>1.29 or absf(q.z-Q_DOOR)>1.12 or q.y<.59:return
    # A rising chase arm (when the player tilts down) can touch the adjacent
    # lip before the next Jolt query. Reserve the local .2 m sphere, query
    # margin and up-angle travel. Restore the ordinary pivot in this frame.
    var arm_rise:float=maxf(0.,-sin(float(hero.get("pitch"))))*.80
    var ceiling_clear:float=maxf(1.02,HEAD-.356-arm_rise-q.y)
    var present:float=hero.get("focus_height")
    if present<=ceiling_clear:return
    camera_clamp_frames+=1
    focal_actor=hero
    focal_saved=present
    hero.set("focus_height",ceiling_clear)
    call_deferred("_restore_camera")

func _restore_camera()->void:
    if is_instance_valid(focal_actor):focal_actor.set("focus_height",focal_saved)
    focal_actor=null

func _exit_tree()->void:
    _restore_camera()
