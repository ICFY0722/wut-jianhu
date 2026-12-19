extends Node3D
## EL01 | Actual south-wing porch; intentionally independent of all other East views.
## Hash and every relevant original collider must match before any stock mutation.
const ASSET:="res://addons/wut_me_frontages/east_library_south.glb"
const DATA:="res://addons/wut_me_frontages/east_library_south_cells.json"
const MODEL_SHA:="9f077e551b164de52d5e0a7fbad642b4bea014b3607246e909c5e5a2926dfea4"
const CELL_SHA:="483320eed63fc8051bf34fb6c4bcb397706bdb8139bc42e3e8fcad6d6ef44ab4"
const TARGET_SCENE:="res://mafangshan_east_frontages.tscn"
const FONT=preload("res://campus_hub/Trail-SC.otf")
const ORIGINAL_SOURCES:=[
    "addons/wut_me_frontages/east_frontages.glb",
    "addons/wut_me_frontages/frontage.json",
    "addons/wut_me/site_me.json",
    "addons/wut_me/mafangshan_east.glb",
]
const NAMES:=["EL01KeeperShell","EL01KeeperTrim","EL01Approach","EL01Vestibule","EL01DoorL","EL01DoorR"]
const POS:=Vector3(35.5145,0.,-39.662)
const WIDTH:=1.132
const FLOOR_Y:=2.24
const DOOR_Y:=2.281
const DOOR_Z:=-.222
const SWING:=1.47
const BLOCK_AT:=4.66
const NEAR:=1.69
const ROOM_DEPTH:=5.55
const OLD_LABEL_ROLE:="archive_confirmed_name_estimated_type"
var active:=false
var opening:=false
var phase:=0.
var _empty_time:=0.
var accepted_uses:=0
var doors:Array[AnimatableBody3D]=[]
var shell:StaticBody3D
var supports:StaticBody3D
var guards:StaticBody3D
var host_scene:Node
var cue:Label

static func p3(a:Array)->Vector3:
    return Vector3(float(a[0]),float(a[1]),float(a[2]))

static func fp(r:String)->String:
    return FileAccess.get_sha256(r) if FileAccess.file_exists(r) else ""

func _bundle()->Dictionary:
    if fp(ASSET)!=MODEL_SHA or fp(DATA)!=CELL_SHA or not ResourceLoader.exists(ASSET,"PackedScene"):
        return {}
    var data:Variant=JSON.parse_string(FileAccess.get_file_as_string(DATA))
    if not data is Dictionary:return {}
    if data.schema!="wut.el01.1" or data.model_sha256!=MODEL_SHA or p3(data.origin)!=POS:
        return {}
    var model:=ResourceLoader.load(ASSET,"PackedScene",ResourceLoader.CACHE_MODE_IGNORE) as PackedScene
    if not is_instance_valid(model):return {}
    var geometry:=model.instantiate() as Node3D
    if not is_instance_valid(geometry):return {}
    var mesh:Dictionary={}
    for k:String in NAMES:
        var part:=geometry.find_child(k,true,false) as MeshInstance3D
        if not is_instance_valid(part) or part.mesh==null or not part.transform.is_equal_approx(Transform3D.IDENTITY):
            geometry.free()
            return {}
        mesh[k]=part.mesh
    geometry.free()
    return {"mesh":mesh,"data":data}

func install(site:Node3D,art:Node3D)->bool:
    var play:=site.get_parent()
    if not is_instance_valid(play) or play.scene_file_path!=TARGET_SCENE:
        return false
    var kit:=_bundle()
    if kit.is_empty():return false
    var d:Dictionary=kit.data
    for key:String in ORIGINAL_SOURCES:
        if fp("res://"+key)!=String(d.source_hashes.get(key,"!")):
            return false
    var c:=site.get_node_or_null(String(d.existing_group)) as StaticBody3D
    if not _existing(c,d.original_shell):return false
    var a:Array[StaticBody3D]=[]
    for row:Dictionary in d.original_approach:
        var n:=site.get_node_or_null(String(row.name)) as StaticBody3D
        if not _existing(n,[row]):return false
        a.append(n)
    var v:Array[MeshInstance3D]=[]
    for name_:String in d.original_geometry:
        var q:=art.find_child(name_,true,false) as MeshInstance3D
        if not is_instance_valid(q) or q.mesh==null or not q.transform.is_equal_approx(Transform3D.IDENTITY):
            return false
        v.append(q)
    if v[0].mesh.get_surface_count()!=8 or v[1].mesh.get_surface_count()!=10:
        return false
    var routes:Dictionary=site.info.routes
    var arriving:Array=routes.gate_to_archive
    var leaving:Array=routes.archive_to_library
    var old_trail:Array=d.gate_to_archive_old_trailing
    var old_head:Array=d.archive_to_library_old_leading
    if arriving.size()<4 or leaving.size()<4 or old_trail.size()!=3 or old_head.size()!=3:
        return false
    if arriving.slice(arriving.size()-3)!=old_trail or leaving.slice(0,3)!=old_head:
        return false
    if site.frontage.portals.library!=d.existing_north_portal or site.frontage.archive.way!="w264580775":
        return false

    # This is the first mutation. Keep the exact same shells, except for the two
    # explicitly pinned convex prisms through which the short entrance passes.
    _cut_pinned(c,d)
    for n:StaticBody3D in a:
        site.static_objects.erase(n)
        site.remove_child(n)
        n.free()
    v[0].mesh=kit.mesh.EL01KeeperShell
    v[1].mesh=kit.mesh.EL01KeeperTrim
    var west_toe_bypass:=p3_to_a(Vector3(-8.48,0.,5.68))
    routes.gate_to_archive=arriving.slice(0,arriving.size()-3)+[west_toe_bypass,d.safe_plaza]
    routes.archive_to_library=[d.safe_plaza,leaving[1],west_toe_bypass]+leaving.slice(2)
    routes.el01_upper_west=_stairs_for(d.safe_plaza,-1.)
    routes.el01_upper_east=_stairs_for(d.safe_plaza,1.)
    _construct(d,kit.mesh,play)
    active=true
    return true

static func _existing(s:StaticBody3D, specs:Array)->bool:
    if not is_instance_valid(s) or s.get_child_count()!=specs.size() or not s.transform.is_equal_approx(Transform3D.IDENTITY):
        return false
    if s.collision_layer!=int(specs[0].layer) or s.collision_mask!=0 or s.get_meta("evidence","")!=specs[0].source:
        return false
    for n in range(specs.size()):
        var a:=s.get_child(n) as CollisionShape3D
        if not is_instance_valid(a) or not a.shape is ConvexPolygonShape3D or not a.transform.is_equal_approx(Transform3D.IDENTITY):
            return false
        var points:PackedVector3Array=a.shape.points
        var expected:Array=specs[n].points
        if points.size()!=expected.size():
            return false
        for i in range(points.size()):
            if points[i].distance_squared_to(p3(expected[i]))>0.000000007:
                return false
    return true

static func _add_poly(parent:StaticBody3D,spec:Array)->void:
    var sat:=ConvexPolygonShape3D.new()
    var v:=PackedVector3Array()
    for a:Array in spec:v.append(p3(a))
    sat.points=v
    var s:=CollisionShape3D.new()
    s.shape=sat
    parent.add_child(s)

static func _cut_pinned(c:StaticBody3D,d:Dictionary)->void:
    for idx:int in [int(d.cut_indices[1]),int(d.cut_indices[0])]:
        var s:=c.get_child(idx)
        c.remove_child(s)
        s.free()
    for row:Array in d.remaining_shell_points:
        _add_poly(c,row)

func _stairs_for(plaza:Array, s:float)->Array:
    return [plaza,p3_to_a(Vector3(4.06*s,0.,5.28)),p3_to_a(Vector3(4.06*s,1.12,2.82)),
        p3_to_a(Vector3(4.06*s,FLOOR_Y,.37)),p3_to_a(Vector3(0.,FLOOR_Y,.36))]

static func p3_to_a(v:Vector3)->Array:
    var ang:=atan2(2.484,12.683)
    var q:=POS+Basis(Vector3.UP,ang)*v
    return [q.x,q.y,q.z]

func _construct(d:Dictionary,geometry:Dictionary,play:Node)->void:
    name="EL01_Entry"
    position=POS
    rotation.y=float(d.angle)
    host_scene=play
    supports=StaticBody3D.new()
    guards=StaticBody3D.new()
    for body:StaticBody3D in [supports,guards]:
        body.name="EL01Walkable" if body==supports else "EL01Boundary"
        body.collision_layer=2 if body==supports else 1
        body.collision_mask=0
        var friction:=PhysicsMaterial.new()
        friction.friction=.95
        body.physics_material_override=friction
        body.add_to_group("me_collision")
        add_child(body)
    for spec:Dictionary in d.local_colliders:
        _add_poly(supports if int(spec.layer)==2 else guards,spec.points)
    for n in ["EL01Approach","EL01Vestibule"]:
        var mesh:=MeshInstance3D.new()
        mesh.name=n
        mesh.mesh=geometry[n]
        add_child(mesh)
    for i in range(2):
        var s:float=-1. if i==0 else 1.
        var door:=AnimatableBody3D.new()
        door.name="EL01DoorL" if i==0 else "EL01DoorR"
        door.position=Vector3(s*WIDTH,DOOR_Y,DOOR_Z)
        door.collision_layer=1
        door.collision_mask=0
        door.sync_to_physics=false
        var panel:=MeshInstance3D.new()
        panel.mesh=geometry[String(door.name)]
        door.add_child(panel)
        var xs:=CollisionShape3D.new()
        var edge:=BoxShape3D.new()
        edge.size=Vector3(1.104,2.449,.095)
        xs.shape=edge
        xs.position=Vector3(-s*.5535,1.184,0.)
        door.add_child(xs)
        doors.append(door)
        add_child(door)
    for x in range(3):
        _letter("图书馆".substr(x,1),Vector3((x-1)*.52,5.054,.324),.00358,Color("deb16d"),true)
    _letter("下行不开放",Vector3(0.,.648,BLOCK_AT+.031),.00183,Color("dfd4a9"),true)
    _letter("东院图书馆 · 南侧入口",Vector3(0.,3.98,-5.463),.00392,Color("f3d9a8"),true)
    _letter("门内为游戏设计 · 原门返回",Vector3(0.,3.44,-5.461),.00271,Color("e1c5a2"),true)
    for p in [Vector3(0.,4.59,-2.58),Vector3(0.,4.55,-4.71)]:
        var l:=OmniLight3D.new()
        l.position=p
        l.light_color=Color("ffe3bc")
        l.light_energy=.82
        l.light_specular=.17
        l.omni_range=4.8
        l.omni_attenuation=1.49
        l.distance_fade_enabled=true
        l.distance_fade_begin=20.
        l.distance_fade_length=9.
        l.shadow_enabled=false
        add_child(l)

func _letter(t:String,p:Vector3,size:float,color_:Color,both:bool)->void:
    var l:=Label3D.new()
    l.name="EL01Letter"
    l.font=FONT
    l.font_size=90
    l.pixel_size=size
    l.modulate=color_
    l.alpha_cut=Label3D.ALPHA_CUT_DISCARD
    l.shaded=true
    l.outline_size=4
    l.outline_modulate=Color("28271f")
    l.double_sided=both
    l.text=t
    l.position=p
    add_child(l)

func _ready()->void:
    if not active:
        set_physics_process(false)
        set_process_unhandled_input(false)
        return
    var hud:=CanvasLayer.new()
    hud.name="EL01DoorHint"
    hud.layer=9
    add_child(hud)
    cue=Label.new()
    cue.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
    cue.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
    cue.offset_left=-340.
    cue.offset_right=340.
    cue.offset_top=-119.
    cue.offset_bottom=-85.
    cue.add_theme_font_override("font",FONT)
    cue.add_theme_font_size_override("font_size",19)
    cue.add_theme_color_override("font_color",Color("f0dfba"))
    cue.add_theme_color_override("font_outline_color",Color("25211b"))
    cue.add_theme_constant_override("outline_size",6)
    cue.mouse_filter=Control.MOUSE_FILTER_IGNORE
    cue.hide()
    hud.add_child(cue)

func _pawn()->CharacterBody3D:
    if not is_instance_valid(host_scene):return null
    var p:CharacterBody3D=host_scene.get("player") as CharacterBody3D
    if not is_instance_valid(p) or not p.is_inside_tree() or p.get("control_enabled")!=true:
        return null
    return p

func _close_enough(q:Vector3)->bool:
    return absf(q.x)<1.61 and absf(q.y-FLOOR_Y)<.34 and q.z> -1.49 and q.z<NEAR

func _unhandled_input(event:InputEvent)->void:
    if not active or not event is InputEventKey or not event.pressed or event.echo or event.alt_pressed or event.is_command_or_control_pressed():
        return
    if (event.physical_keycode if event.physical_keycode!=0 else event.keycode)!=KEY_E:
        return
    var p:=_pawn()
    if p==null or not _close_enough(to_local(p.global_position)):return
    opening=true
    _empty_time=0.
    accepted_uses+=1
    get_viewport().set_input_as_handled()

func _physics_process(dt:float)->void:
    var p:=_pawn()
    if p==null:
        if is_instance_valid(cue):cue.hide()
        return
    var q:=to_local(p.global_position)
    if is_instance_valid(cue):
        cue.visible=_close_enough(q) and phase<.96
        if cue.visible:
            cue.text="东院图书馆南门 · E 开门" if q.z>DOOR_Z else "原门返回 · E 开门"
    var blocked:=absf(q.x)<2.63 and absf(q.y-FLOOR_Y)<.77 and q.z>-1.96 and q.z<1.22
    if blocked and phase>.15 and not opening:
        opening=true
    if opening:
        if q.z>=2.93 or absf(q.x)>3.56 or q.z<=-2.68 or absf(q.y-FLOOR_Y)>.8:
            _empty_time+=dt
        else:
            _empty_time=0.
        if _empty_time>1.55:
            opening=false
    var a:=move_toward(phase,1. if opening else 0.,dt/(.58 if opening else .62))
    if not is_equal_approx(a,phase):
        phase=a
        var rotation_amount:=smoothstep(0.,1.,a)*SWING
        doors[0].rotation.y=rotation_amount
        doors[1].rotation.y=-rotation_amount

