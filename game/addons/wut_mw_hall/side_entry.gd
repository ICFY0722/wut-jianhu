extends Node3D
## W01 | one side of w240453582. Photo-informed surround; west bearing and
## door position inferred, interior foyer invented. No stage or hall route.
## No movement script changes, no forced camera, no global input or autoload.
const PACK:=preload("res://addons/wut_mw_hall/echo.glb")
const TYPE:=preload("res://addons/wut_mw_hall/W01SideHall.otf")
const O:=Vector3(-53.41960405,0.,-122.25576891)
const THETA:=1.8106787-PI
const SPAN:=1.
const TOP:=2.38
const OUTSIDE:="西院大礼堂   ·   沿红叶小径"
const OPEN_CUE:="西院大礼堂   ·   侧门示意    /    E 开门"
const INSIDE:="西院大礼堂   ·   门厅示意"
const BALCONY:="楼上未开放"
const PARTS:=["GableWing","Jamb","GrandStair","QuietDetails","SlateWalk","ListeningRoom","WaitingBench","Afterglow","OakLeft","OakRight","GardenBase","YoungLeaves"]
var shapes:StaticBody3D
var active:=false
var scene
var host
var wing:Array[AnimatableBody3D]=[]
var desired:=false
var progress:=0.
var caption:Label
var downlight:OmniLight3D
var doorway:OmniLight3D
var mesh_data:Dictionary={}
var changed_index:=-1
var install_us:=0
var stamp:=0

func _row(x0:float,x1:float,y0:float,y1:float,z0:float,z1:float)->Array:
    var q:=transform*Vector3((x0+x1)*.5,(y0+y1)*.5,(z0+z1)*.5)
    return [[q.x,q.y,q.z],[x1-x0,y1-y0,z1-z0],THETA]

func prepare(data:Dictionary)->bool:
    stamp=Time.get_ticks_usec()
    name="W01_SideHall"
    position=O
    rotation.y=THETA
    if not data.has("zone") or data.zone!="MW" or data.zone_origin_xz_m!=[256.,-1024.]:return false
    var one:=0
    for item:Dictionary in data.buildings:
        if item.uid=="w240453582" and item.style=="hall" and item.bounds_local_xz==[-55.824,-139.658,-14.552,-90.253]:one+=1
    if one!=1:return false
    var previous:=[[-51.4595,5.775,-114.242],[36.79502,11.55,.16],1.8106787]
    changed_index=data.colliders.find(previous)
    if changed_index<0 or data.colliders.count(previous)!=1:return false
    var source:=PACK.instantiate()
    for key:String in PARTS:
        var m:=source.find_child(key,true,false) as MeshInstance3D
        if not is_instance_valid(m) or m.mesh==null or not m.transform.is_equal_approx(Transform3D.IDENTITY):
            source.free()
            return false
        mesh_data[key]=m.mesh
    source.free()
    # One old row is split around the same geometric edge. Append, rather
    # than insert, so all old fence and extension indices remain stable.
    data.colliders[changed_index]=_row(-10.14751,-SPAN,0.,11.55,-.29,.075)
    data.colliders.append(_row(SPAN,26.64751,0.,11.55,-.29,.075))
    data.colliders.append(_row(-SPAN,SPAN,TOP,11.55,-.29,.334))
    set_meta("osm","w240453582")
    set_meta("source","WHUT 2021-06-14 side photo; west face and positioning inferred, not surveyed")
    set_meta("scope","One fictional foyer; the auditorium and stage are not connected")
    return true

func _ready()->void:
    host=get_parent()
    scene=host.get_parent()
    shapes=StaticBody3D.new()
    shapes.name="FoyerAndStair"
    shapes.collision_layer=1
    shapes.collision_mask=0
    add_child(shapes)
    for key:String in PARTS:
        if key.begins_with("Oak"):continue
        var piece:=_mesh(key,self)
        if key in ["QuietDetails","YoungLeaves","Afterglow","WaitingBench"]:
            piece.visibility_range_end=47.
            piece.visibility_range_end_margin=6.
        if key=="YoungLeaves":piece.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    _structure()
    for s:float in [-1.,1.]:_hinge(s)
    _text("余音",2.645,.275,Color("ffedcc"))
    _text("AFTERGLOW    /    MUSIC",2.353,.068,Color("ffe3a6"))
    downlight=_light("MusicCove",Vector3(0.,2.697,-3.176),4.11,Color("ffe3bc"),1.85)
    doorway=_light("Lantern",Vector3(0.,2.746,.941),3.24,Color("ffdfaa"),.38)
    _cue()
    active=true
    install_us=Time.get_ticks_usec()-stamp

func _mesh(key:String,parent:Node3D)->MeshInstance3D:
    var m:=MeshInstance3D.new()
    m.name=key
    m.mesh=mesh_data[key]
    for i in m.mesh.get_surface_count():
        var original:=m.mesh.surface_get_material(i)
        var mat:Material=host._style(original)
        if mat and mat!=original:m.set_surface_override_material(i,mat)
    parent.add_child(m)
    return m

func _text(word:String,y:float,h:float,tint:Color)->void:
    var mark:=Label3D.new()
    mark.text=word
    mark.name="PosterTitle" if word=="余音" else "Subtitle"
    mark.font=TYPE
    mark.font_size=112
    mark.pixel_size=h/112.
    mark.modulate=tint
    mark.outline_size=0
    mark.shaded=true
    mark.alpha_cut=Label3D.ALPHA_CUT_DISCARD
    mark.double_sided=false
    mark.position=Vector3(0.,y,-4.451)
    mark.visibility_range_end=24.
    mark.visibility_range_end_margin=4.
    mark.set_meta("fiction","An invented concert print. No real date or performers.")
    add_child(mark)

func _light(id:String,at:Vector3,range_m:float,tint:Color,energy:float)->OmniLight3D:
    var lamp:=OmniLight3D.new()
    lamp.name=id
    lamp.position=at
    lamp.omni_range=range_m
    lamp.omni_attenuation=1.44
    lamp.light_color=tint
    lamp.light_energy=energy
    lamp.light_specular=.24
    lamp.distance_fade_enabled=true
    lamp.distance_fade_begin=22.
    lamp.distance_fade_length=11.
    lamp.shadow_enabled=false
    add_child(lamp)
    return lamp

func sync(dusk:float,night:float)->void:
    if not active:return
    downlight.light_energy=1.30+.63*dusk+.95*night
    doorway.light_energy=.09+.42*dusk+1.13*night

func _box(parent:Node3D,centre:Vector3,extents:Vector3)->void:
    var collision:=CollisionShape3D.new()
    var box:=BoxShape3D.new()
    box.size=extents
    collision.position=centre
    collision.shape=box
    parent.add_child(collision)

func _block(x0:float,x1:float,y0:float,y1:float,z0:float,z1:float)->void:
    _box(shapes,Vector3((x0+x1)*.5,(y0+y1)*.5,(z0+z1)*.5),Vector3(x1-x0,y1-y0,z1-z0))

func _ramp(x0:float,x1:float,y0:float,y1:float,z0:float,z1:float,low:float,high:float)->void:
    var vertices:=PackedVector3Array()
    for z:float in [z0,z1]:
        for t:float in [low,high]:
            vertices.append(Vector3(x0,y0+t,z))
            vertices.append(Vector3(x1,y1+t,z))
    var hull:=ConvexPolygonShape3D.new()
    hull.points=vertices
    var wall:=CollisionShape3D.new()
    wall.shape=hull
    shapes.add_child(wall)

func _structure()->void:
    # Floor is the same unbroken MW surface on both sides of the opening.
    _block(-3.60,3.60,0.,3.46,-4.92,-4.475)
    _block(-3.60,3.60,3.09,3.51,-4.73,-.289)
    for s:float in [-1.,1.]:
        _box(shapes,Vector3(s*3.479,1.592,-2.503),Vector3(.29,3.184,4.594))
        _box(shapes,Vector3(s*2.994,.231,-2.593),Vector3(.702,.462,2.383))
        _box(shapes,Vector3(s*3.25,.706,-2.593),Vector3(.276,.492,2.383))
        _box(shapes,Vector3(s*1.109,1.2,.03),Vector3(.218,2.40,.673))
        _box(shapes,Vector3(s*2.393,1.455,3.895),Vector3(.172,2.91,.172))
        _box(shapes,Vector3(s*2.41,.217,12.8),Vector3(.526,.434,17.3))
    _block(-9.96,-2.685,0.,.44,3.65,4.16)
    _block(2.685,20.07,0.,.44,3.65,4.16)
    _block(-10.12,-1.78,0.,11.43,.062,.265)
    for x:float in [-8.927,-7.445,-4.983,-3.568,18.844,23.013]:
        _box(shapes,Vector3(x,.496,.601),Vector3(.99,.992,.738))
    for i in 7:_box(shapes,Vector3(2.+i*3.97,5.625,.223),Vector3(.647,11.25,.356))
    for x:float in [7.955,15.895,23.835]:_box(shapes,Vector3(x,1.164,.18),Vector3(2.23,2.328,.374))
    _block(14.77,17.014,5.625,8.0,.066,.38)
    # Upper landing is only an exterior lookout. Its doors stay solid.
    for leg:Array in [[2.49,7.19,0.,2.82],[10.415,15.115,2.82,5.64]]:
        var x0:float=leg[0]
        var x1:float=leg[1]
        var y0:float=leg[2]
        var y1:float=leg[3]
        _ramp(x0-.08,x1,y0,y1,.34,2.175,-.435,0.)
        for a:float in [.343,2.097]:_ramp(x0,x1,y0,y1,a,a+.087,-.31,1.162)
    for row:Array in [[7.19,10.415,2.82],[15.115,17.786,5.64]]:
        var a:float=row[0]
        var b:float=row[1]
        var y:float=row[2]
        _block(a,b,y-.388,y,.313,2.19)
        _block(a,b,y-.12,y+1.155,2.096,2.193)
    _block(17.712,17.805,5.27,6.816,.36,2.181)
    for x:float in [9.965,17.882]:_box(shapes,Vector3(x,1.29,.989),Vector3(.352,2.58,1.271))

func _hinge(side:float)->void:
    var door:=AnimatableBody3D.new()
    door.name="LeftLeaf" if side<0. else "RightLeaf"
    door.sync_to_physics=false
    door.collision_layer=1
    door.collision_mask=0
    door.position=Vector3(side*.996,0.,.054)
    _box(door,Vector3(-side*.498,1.19,0.),Vector3(.993,2.38,.169))
    _mesh("OakLeft" if side<0. else "OakRight",door)
    add_child(door)
    wing.append(door)

func _cue()->void:
    var layer:=CanvasLayer.new()
    layer.name="WestThreshold"
    layer.layer=8
    add_child(layer)
    var ink:=StyleBoxFlat.new()
    ink.bg_color=Color("1c2b37e3")
    ink.border_color=Color("ceae7f9c")
    ink.border_width_bottom=2
    ink.set_corner_radius_all(7)
    caption=Label.new()
    caption.name="EntryHint"
    caption.mouse_filter=Control.MOUSE_FILTER_IGNORE
    caption.add_theme_font_override("font",TYPE)
    caption.add_theme_font_size_override("font_size",18)
    caption.add_theme_color_override("font_color",Color("fff0d1"))
    caption.add_theme_stylebox_override("normal",ink)
    caption.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
    caption.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
    layer.add_child(caption)
    caption.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
    caption.offset_left=-169.
    caption.offset_right=169.
    caption.offset_top=-162.
    caption.offset_bottom=-116.
    caption.hide()

func _can_act()->bool:
    return active and is_instance_valid(scene) and is_instance_valid(scene.get("player")) and scene.player.is_inside_tree() and scene.player.control_enabled and scene.player.camera.is_current() and not get_tree().paused

func _near(q:Vector3)->bool:
    return absf(q.x)<1.80 and q.z>=-.34 and q.z<=2.54 and absf(q.y)<1.19

func _unhandled_input(e:InputEvent)->void:
    if not e is InputEventKey or not e.pressed or e.echo or e.alt_pressed or e.is_command_or_control_pressed():return
    if (e.physical_keycode if e.physical_keycode!=KEY_NONE else e.keycode)!=KEY_E:return
    if not _can_act() or (scene.testing and e.device!=17):return
    if not _near(to_local(scene.player.global_position)):return
    get_viewport().set_input_as_handled()
    desired=true

func _physics_process(dt:float)->void:
    if not _can_act():
        if is_instance_valid(caption):caption.hide()
        return
    var q:=to_local(scene.player.global_position)
    var sq:=q.length_squared()
    if sq>1400. and not desired and progress<=0.:
        if caption.visible:caption.hide()
        return
    # Never sweep a door on an occupant or a retreating camera.
    if sq>112.36:desired=false
    elif progress>0. and sq<20.25:desired=true
    var u:=move_toward(progress,1. if desired else 0.,dt/.696)
    if progress!=u:
        progress=u
        wing[0].rotation.y=smoothstep(0.,.962,u)*1.567
        wing[1].rotation.y=-smoothstep(.048,1.,u)*1.567
    var msg:=""
    if _near(q) and not desired:msg=OPEN_CUE
    elif q.z<-.34 and q.z> -4.87 and absf(q.x)<3.49 and absf(q.y)<2.59:msg=INSIDE
    elif q.y>5.29 and q.x>14.95 and q.x<17.88 and q.z>.26 and q.z<2.11:msg=BALCONY
    elif absf(q.x)<4.2 and q.z>7.8 and q.z<31.88 and q.y<1.2:msg=OUTSIDE
    var on:bool=not msg.is_empty() and is_instance_valid(scene.hud) and scene.hud.visible
    if on and caption.text!=msg:caption.text=msg
    if caption.visible!=on:caption.visible=on

