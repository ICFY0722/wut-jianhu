extends Node3D
## W03 | West Library, w265387578. Only this game threshold opens.
## Public photos anchor the red canopy, approach and glazing. The foyer and
## sliding mechanism are invented. No real lecture room or restricted space.
const PACK:=preload("res://addons/wut_mw_w03/reading.glb")
const TYPE:=preload("res://addons/wut_mw_w03/WestReadingW03.otf")
const O:=Vector3(-109.579,0.,-105.9225)
const YAW:=1.799939153589793
const TAB:=0.974
const TOP:=3.355
const DOOR_Q:=.181
const HALF:=.488
const SLIDE:=.989
const FLOOR:=1.44
const PARTS:=["Portal","ReadingFoyer","Details","LeafLeft","LeafRight"]
var mesh_data:Dictionary={}
var changed_index:=-1
var shapes:StaticBody3D
var leaves:Array[AnimatableBody3D]=[]
var lamps:Array[OmniLight3D]=[]
var caption:Label
var host
var scene
var active:=false
var desired:=false
var progress:=0.
var stamp:=0
var install_us:=0

func _row(left:float,right:float,low:float,high:float)->Array:
    var c:=transform*Vector3((left+right)*.5,(low+high)*.5,0.)
    return [[c.x,c.y,c.z],[right-left,high-low,.16],YAW]

func prepare(data:Dictionary)->bool:
    stamp=Time.get_ticks_usec()
    name="W03_ReadingFoyer"
    position=O
    rotation.y=YAW
    var f:Dictionary=data.get("library_frontage",{})
    if data.get("zone","")!="MW" or data.get("zone_origin_xz_m",[])!=[256.,-1024.]:return false
    if f.get("footprint_uid","")!="w265387578" or f.get("risers",0)!=12 or f.get("top_y",0.)!=FLOOR:return false
    var count:=0
    for item:Dictionary in data.get("buildings",[]):
        if item.get("uid","")=="w265387578" and item.get("style","")=="library" and item.get("bounds_local_xz")==[-130.68,-116.744,-107.055,-90.656]:count+=1
    if count!=1:return false
    var old:=[[-109.579,8.7,-105.9225],[22.2789,17.4,.16],-1.3416535]
    if not data.has("colliders") or data.colliders.count(old)!=1:return false
    changed_index=data.colliders.find(old)
    var package:=PACK.instantiate()
    for key:String in PARTS:
        var mi:=package.find_child(key,true,false) as MeshInstance3D
        if not is_instance_valid(mi) or mi.mesh==null or not mi.transform.is_equal_approx(Transform3D.IDENTITY):
            package.free()
            return false
        mesh_data[key]=mi.mesh
    package.free()
    # One row of the original 17.4 m shell is split in memory. No relative
    # indices of existing walls or W01/W02 deltas shift. Collision support
    # below the sill is dedicated; no terrain vertices are moved.
    data.colliders[changed_index]=_row(-11.13945,-TAB,0.,17.4)
    data.colliders.append(_row(TAB,11.13945,0.,17.4))
    data.colliders.append(_row(-TAB,TAB,TOP,17.4))
    data.w03_entry={"uid":"w265387578","covered_scenes":["MWL","MWY","MW04"],
        "game_foyer":true,"real_lecture_room":false,"unchanged_approach_risers":12}
    set_meta("osm","w265387578")
    set_meta("scope","Public exterior image reference; inferred foyer and motion; not a surveyed opening or auditorium.")
    return true

func _ready()->void:
    process_priority=-1
    host=get_parent()
    scene=host.get_parent()
    shapes=StaticBody3D.new()
    shapes.name="ReadingFoyerShell"
    shapes.collision_layer=1
    shapes.collision_mask=0
    add_child(shapes)
    for key:String in ["Portal","ReadingFoyer","Details"]:_mesh(key,self)
    _geometry_collision()
    _leaf(-1.)
    _leaf(1.)
    _label_3d("RoomTitle","阅览前厅",Vector3(0.,3.354,-8.544),.320,Color("473b31"))
    _label_3d("RoomTranslation","READING   FOYER",Vector3(0.,3.012,-8.542),.110,Color("776047"))
    _label_3d("ScopeMark","游戏示意 · 非实景",Vector3(0.,2.137,-8.542),.102,Color("68594a"))
    _light("DoorSpill",Vector3(.06,3.289,-1.11),4.65,Color("e3d8c3"))
    _light("ReadingLamp",Vector3(-.13,3.995,-4.75),5.26,Color("ffe6be"))
    _light("BackWash",Vector3(.03,3.760,-7.844),2.93,Color("ffe5c3"))
    _cue()
    active=true
    sync(1.,0.)
    install_us=Time.get_ticks_usec()-stamp

func _mesh(key:String,owner_:Node3D)->void:
    var m:=MeshInstance3D.new()
    m.name=key
    m.mesh=mesh_data[key]
    m.visibility_range_end=36. if key=="Details" else 70.
    m.visibility_range_end_margin=4.
    owner_.add_child(m)

func _box(node:Node3D,at:Vector3,size:Vector3)->void:
    var sh:=BoxShape3D.new()
    sh.size=size
    var c:=CollisionShape3D.new()
    c.shape=sh
    c.position=at
    node.add_child(c)

func _slab(a:float,b:float,c:float,d:float,e:float,f:float)->void:
    _box(shapes,Vector3((a+b)*.5,(c+d)*.5,(e+f)*.5),Vector3(b-a,d-c,f-e))

func _geometry_collision()->void:
    # The existing ramp stops at q=.06 with its foot plane at y=1.44.
    # This coplanar bridge meets it, followed by the local foyer deck.
    _slab(-4.036,4.036,1.299,FLOOR,-8.825,.122)
    _slab(-4.228,-4.012,1.406,4.69,-8.781,-.12)
    _slab(4.012,4.228,1.406,4.69,-8.781,-.12)
    _slab(-4.186,4.186,4.65,4.933,-8.892,-.065)
    _slab(-4.154,4.154,1.419,4.685,-8.862,-8.592)
    _slab(-4.10,-TAB,1.439,4.637,-.379,.277)
    _slab(TAB,4.10,1.439,4.637,-.379,.277)
    _slab(-TAB,TAB,TOP,4.637,-.356,.274)
    # Precisely preserve the two original canopy surfaces, including its lip.
    _slab(-5.95,5.95,3.477,3.851,-.05,2.598)
    _slab(-5.95,5.95,3.382,3.481,2.559,2.632)
    for row:Array in [[-2.011,2.20],[-4.468,2.70],[-6.977,2.70]]:
        _slab(-row[1],row[1],4.212,4.292,row[0]-.09,row[0]+.09)
    for s:float in [-1.,1.]:
        _box(shapes,Vector3(s*3.071,1.869,-6.099),Vector3(1.123,.859,3.716))
        _box(shapes,Vector3(s*3.020,1.869,-2.467),Vector3(1.142,.862,.711))
        _box(shapes,Vector3(s*3.61,1.63,-8.31),Vector3(.37,.38,.37))

func _leaf(s:float)->void:
    var door:=AnimatableBody3D.new()
    door.name="ReadingLeft" if s<0. else "ReadingRight"
    door.sync_to_physics=false
    door.collision_layer=1
    door.collision_mask=0
    door.position=Vector3(s*HALF,0.,DOOR_Q)
    # Marginal overlap at centre when sealed, never a gap through the frame.
    _box(door,Vector3(0.,2.405,0.),Vector3(.981,1.889,.136))
    _mesh("LeafLeft" if s<0. else "LeafRight",door)
    add_child(door)
    leaves.append(door)

func _label_3d(id:String,words:String,at:Vector3,h:float,tint:Color)->void:
    var a:=Label3D.new()
    a.name=id
    a.text=words
    a.font=TYPE
    a.font_size=110
    a.pixel_size=h/110.
    a.position=at
    a.modulate=tint
    a.shaded=false
    a.double_sided=false
    a.alpha_cut=Label3D.ALPHA_CUT_DISCARD
    a.visibility_range_end=24.
    a.visibility_range_end_margin=3.
    a.set_meta("fiction",true)
    add_child(a)

func _light(id:String,at:Vector3,r:float,v:Color)->void:
    var l:=OmniLight3D.new()
    l.name=id
    l.position=at
    l.omni_range=r
    l.omni_attenuation=1.75
    l.light_color=v
    l.light_specular=.29
    l.distance_fade_enabled=true
    l.distance_fade_begin=18.
    l.distance_fade_length=16.
    l.shadow_enabled=false
    add_child(l)
    lamps.append(l)

func sync(dusk:float,night:float)->void:
    if not active:return
    lamps[0].light_energy=1.09+.33*dusk-.58*night
    lamps[1].light_energy=1.01+.49*dusk+.74*night
    lamps[2].light_energy=.86+.36*dusk+.42*night

func _cue()->void:
    var layer:=CanvasLayer.new()
    layer.name="ReadingCue"
    layer.layer=8
    add_child(layer)
    var ink:=StyleBoxFlat.new()
    ink.bg_color=Color("1e2929ea")
    ink.border_color=Color("dac29cae")
    ink.border_width_bottom=2
    ink.set_corner_radius_all(5)
    caption=Label.new()
    caption.name="Hint"
    caption.mouse_filter=Control.MOUSE_FILTER_IGNORE
    caption.add_theme_font_override("font",TYPE)
    caption.add_theme_font_size_override("font_size",18)
    caption.add_theme_color_override("font_color",Color("fff0d9"))
    caption.add_theme_stylebox_override("normal",ink)
    caption.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
    caption.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
    layer.add_child(caption)
    caption.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
    caption.offset_left=-181.
    caption.offset_right=181.
    caption.offset_top=-153.
    caption.offset_bottom=-111.
    caption.hide()

func _can_act()->bool:
    return active and is_instance_valid(scene) and is_instance_valid(scene.get("player")) and scene.player.is_inside_tree() and scene.player.control_enabled and scene.player.camera.is_current() and not get_tree().paused

func _near(q:Vector3)->bool:
    return absf(q.x)<1.14 and q.z>-.53 and q.z<1.43 and q.y>1.331 and q.y<2.37

func _unhandled_input(event:InputEvent)->void:
    if not event is InputEventKey or not event.pressed or event.echo or event.alt_pressed or event.is_command_or_control_pressed():return
    if (event.physical_keycode if event.physical_keycode!=KEY_NONE else event.keycode)!=KEY_E:return
    if not _can_act() or (scene.testing and event.device!=17):return
    if not _near(to_local(scene.player.global_position)):return
    get_viewport().set_input_as_handled()
    desired=true

func _physics_process(dt:float)->void:
    if not _can_act():
        if is_instance_valid(caption) and caption.visible:caption.hide()
        return
    var actor:CharacterBody3D=scene.player
    var q:=to_local(actor.global_position)
    if q.length_squared()>198. and not desired and progress<=0.:
        if caption.visible:caption.hide()
        return
    # A full return path remains open until the model and chase camera have
    # both left the porch. Immediate returns reverse a partly closing stroke.
    if q.z>8.38 or absf(q.x)>7.13 or q.z< -9.34:desired=false
    elif progress>0. and q.z<5.77 and absf(q.x)<4.92:desired=true
    var phase:=move_toward(progress,1. if desired else 0.,dt/.55)
    if phase!=progress:
        progress=phase
        var x:=HALF+SLIDE*smoothstep(0.,1.,progress)
        leaves[0].position.x=-x
        leaves[1].position.x=x
    var msg:=""
    if _near(q) and not desired:msg="西院图书馆   ·   E 开门"
    elif absf(q.x)<4.07 and q.z< -.55 and q.z> -8.73:msg="阅览前厅   ·   游戏示意"
    elif absf(q.x)<4.8 and q.z>1.30 and q.z<8.95:msg="西院图书馆   ·   入口"
    var show_:bool=not msg.is_empty() and is_instance_valid(scene.hud) and scene.hud.visible
    if show_ and caption.text!=msg:caption.text=msg
    if caption.visible!=show_:caption.visible=show_

func _zone(v:float,lo:float,hi:float,fringe:float)->float:
    return smoothstep(lo-fringe,lo,v)*(1.-smoothstep(hi,hi+fringe,v))

# Godot's shapecast ignores colliders that overlap at the start. Restrict the
# existing pivot only for this camera and this frame near the actual surfaces,
# rather than widening the historic brow or changing any shared camera code.
func _process(_dt:float)->void:
    if not _can_act():return
    var actor:CharacterBody3D=scene.player
    if actor.global_position.distance_squared_to(global_position)>166.:return
    var q:=to_local(actor.get_global_transform_interpolated().origin)
    if q.y<.10 or absf(q.x)>7.0 or q.z>3.48 or q.z< -9.53:return
    var available:=4.90
    # Lower early enough for a trailing camera just behind the lintel, not
    # only once the actor crosses it. Additional clearance smoothly follows
    # the upward chase-arm component; the user's aim itself is left alone.
    var up:=maxf(0.,-sin(actor.pitch))*.74
    var w:=_zone(q.x,-6.18,6.18,.46)*_zone(q.z,-.287,2.848,.55)
    available=minf(available,lerpf(4.90,3.227-up,w))
    w=_zone(q.x,-6.18,6.18,.46)*_zone(q.z,2.326,2.864,.67)
    available=minf(available,lerpf(4.90,3.129-up,w))
    w=_zone(q.x,-1.24,1.24,.73)*_zone(q.z,-1.40,1.35,1.00)
    available=minf(available,lerpf(4.90,3.069-up,w))
    w=_zone(q.x,-4.38,4.38,.56)*_zone(q.z,-9.14,-.135,.54)
    available=minf(available,lerpf(4.90,4.381-up,w))
    for depth:float in [-2.011,-4.468,-6.977]:
        w=_zone(q.x,-2.907,2.907,.43)*_zone(q.z,depth-.437,depth+.437,.53)
        available=minf(available,lerpf(4.90,3.956-up,w))
    var original:float=actor.focus_height
    var capped:=maxf(1.024,available-q.y)
    if capped>=original:return
    actor.focus_height=capped
    _restore_focus.call_deferred(actor,original,capped)

func _restore_focus(actor:CharacterBody3D,original:float,busy:float)->void:
    if is_instance_valid(actor) and is_equal_approx(actor.focus_height,busy):actor.focus_height=original
