extends Node3D
## N03 • A local, continuous entry behind the street-photo doorway.
## Original game site keeps its streets, world limits, player, camera and sun.
## Whole playable foyer is a design interpretation, not a WHUT floor survey.
const MESH := "res://art/site/architecture_n03.glb"
const SOURCE_MESH := "res://art/site/architecture.glb"
const SOURCE_HASH := "9ccc2aa596f567ae3837f3d5ff314a768f872e7dbe73f701cbb50df82ce6c311"
const FONT := preload("res://ui/campus.ttf")
const BASE := Vector3(82.4545,0.,-54.266)
const SPIN := 1.613864499554176
const EDGE := 24.016758918991858
const CENTER := 4.65
const HALF := 1.46
const TOP := 2.84
const FLOOR := .047
const GATE := -.132
const SEAM := .724
const LEAF_TRAVEL := 1.51
const FOYER_HALF := 3.557
const CAPTIONS := ["雅苑食堂  ·  E 开门","返回鉴湖  ·  E 开门","雅苑食堂  ·  门内为游戏设计","返回鉴湖"]
const EXPECTED := ["N03WestFacade","N03TerraceAndStairs","N03PedestrianApron","N03GroundFoyer","N03LeafWest","N03LeafEast"]
var prepared := false
var active := false
var assembly:Node3D
var walls:StaticBody3D
var glass:StandardMaterial3D
var game
var leaves:Array[AnimatableBody3D]=[]
var lamps:Array[OmniLight3D]=[]
var progress:=0.
var open_wanted:=false
var nearby:=false
var room_mix:=0.
var light_state:=Vector2(-1.,-1.)
var prompt_owned:=false
var captions_3d:Array[Label3D]=[]

func _read_vector(v:Variant)->Vector3:
    return Vector3(v[0],v[1],v[2])

func _shape(p:Vector3,s:Vector3,parent:PhysicsBody3D=walls)->void:
    var collider:=CollisionShape3D.new()
    var box:=BoxShape3D.new()
    box.size=s
    collider.shape=box
    collider.position=p
    parent.add_child(collider)

func _span(a:float,b:float,y:float,h:float,d:float,w:float)->void:
    _shape(Vector3(a+b,y+h,d+w)*.5,Vector3(b-a,h-y,w-d))

func _ramp(a:float,b:float,z0:float,z1:float,y0:float,y1:float)->void:
    var left:=Vector3(a,y0,z0)
    var right:=Vector3(b,y0,z0)
    var left_high:=Vector3(a,y1,z1)
    var right_high:=Vector3(b,y1,z1)
    var col:=CollisionShape3D.new()
    var s:=ConcavePolygonShape3D.new()
    s.backface_collision=true
    s.set_faces(PackedVector3Array([left,left_high,right_high,left,right_high,right]))
    col.shape=s
    walls.add_child(col)

func _matching(layout:Dictionary)->bool:
    if not layout.has("boxes") or layout.boxes.size()<=199:return false
    var expected:=[[196,Vector3(94.5715,5.875,-78.834),Vector3(26.35209982,11.75,.22),.044531583641741194],
        [197,Vector3(108.751,5.875,-55.437),Vector3(48.03512935,11.75,.22),-1.5279172342210516],
        [198,Vector3(96.634,5.875,-30.869),Vector3(26.34301976,11.75,.22),-3.0971217646917606],
        [199,Vector3(82.4545,5.875,-54.266),Vector3(48.03351784,11.75,.22),SPIN]]
    for rule:Array in expected:
        var row:Variant=layout.boxes[rule[0]]
        if not row is Array or row.size()!=5 or not row[0] is Array or not row[1] is Array or row[0].size()!=3 or row[1].size()!=3:return false
        if row[3]!=1 or row[4]!="" or absf(float(row[2])-float(rule[3]))>.00005:return false
        if _read_vector(row[0]).distance_to(rule[1])>.0006 or _read_vector(row[1]).distance_to(rule[2])>.0006:return false
    return true

func prepare(layout:Dictionary)->bool:
    name="YayuanEntrance"
    # Partial installs and mismatched door slots keep the legacy façade and
    # its original wall. Check all nodes before touching the manifest.
    if not _matching(layout) or not ResourceLoader.exists(MESH):return false
    if FileAccess.file_exists(MESH+".import"):
        var map:=ConfigFile.new()
        if map.load(MESH+".import")!=OK:return false
        var destination:String=map.get_value("remap","path","")
        if destination.is_empty() or not FileAccess.file_exists(destination):return false
    if not ResourceLoader.exists(SOURCE_MESH):return false
    if FileAccess.file_exists(SOURCE_MESH) and FileAccess.get_sha256(SOURCE_MESH)!=SOURCE_HASH:return false
    var packed:=load(MESH) as PackedScene
    if packed==null:return false
    assembly=packed.instantiate() as Node3D
    if assembly==null:return false
    if assembly.find_child("N03Mount",true,false)==null:return false
    for part:String in EXPECTED:
        if not assembly.find_child(part,true,false) is MeshInstance3D:return false
    position=BASE
    rotation.y=SPIN
    walls=StaticBody3D.new()
    walls.name="FoyerAndApron"
    add_child(walls)
    var row:Array=layout.boxes[199]
    var end_left:=CENTER-HALF
    var end_right:=CENTER+HALF
    var center:=BASE+Basis(Vector3.UP,SPIN)*Vector3((end_left-EDGE)*.5,5.875,0.)
    row[0]=[center.x,5.875,center.z]
    row[1][0]=EDGE+end_left
    # Same original solid outside the sole aperture: retain the row's index,
    # near-side dimensions, horizontal position, and open only at grade.
    _span(end_right,EDGE,0.,11.75,-.11,.11)
    _span(end_left,end_right,TOP,11.75,-.11,.11)
    for sign_:float in [-1.,1.]:
        var jamb_x:=CENTER+sign_*(HALF+.083)
        _span(jamb_x-.075,jamb_x+.075,FLOOR,TOP+.13,-.243,.283)
    # Original surrounding terrain is not changed. Match authored arcade rise.
    _ramp(-23.40,23.35,-6.98,-6.091,.002,.038)
    _span(-23.4,23.35,-.019,.038,-6.091,-.03)
    _ramp(end_left,end_right,-.976,-.426,.038,FLOOR)
    _span(CENTER-FOYER_HALF,CENTER+FOYER_HALF,-.019,FLOOR,-.426,5.95)
    _span(CENTER-FOYER_HALF,CENTER+FOYER_HALF,3.20,3.39,.236,5.95)
    _span(CENTER-FOYER_HALF,CENTER-FOYER_HALF+.193,FLOOR,3.218,.221,5.95)
    _span(CENTER+FOYER_HALF-.188,CENTER+FOYER_HALF,FLOOR,3.218,.221,5.95)
    _span(CENTER-FOYER_HALF,CENTER+FOYER_HALF,FLOOR,3.216,5.722,5.95)
    _span(CENTER-FOYER_HALF+.275,CENTER-FOYER_HALF+.77,FLOOR,.476,3.21,5.526)
    _span(CENTER+FOYER_HALF-.817,CENTER+FOYER_HALF-.325,FLOOR,1.043,4.61,5.22)
    _span(-10.97,11.45,3.38,3.715,-5.73,-.31)
    for x:float in [-10.78,-2.88,7.79,11.32]:
        _span(x-.117,x+.117,.037,3.403,-5.236,-4.997)
    for x:float in [-18.2,-13.8,17.97,21.47]:
        _span(x-.46,x+.46,.035,.387,-1.68,-.82)
    _span(-22.46,-22.31,.038,1.39,-5.76,-2.823)
    _span(22.31,22.46,.038,1.39,-5.76,-2.823)
    # Collision under the actual sloped exterior rail silhouettes, not an
    # invisible wall across the public arcade. Upper terrace is visual only.
    _slope_edge(-22.22,-10.97,.08,3.70)
    _slope_edge(11.45,22.28,3.70,.093)
    prepared=true
    return true

func _slope_edge(a:float,b:float,y0:float,y1:float)->void:
    var t:=Vector2(b-a,y1-y0)
    for at:float in [-5.719,-2.891,-4.347]:
        var col:=CollisionShape3D.new()
        var box:=BoxShape3D.new()
        box.size=Vector3(t.length(),1.146 if at!=-4.347 else .215,.137 if at!=-4.347 else 2.72)
        col.position=Vector3((a+b)*.5,(y0+y1)*.5+(.557 if at!=-4.347 else -.106),at)
        col.rotation.z=t.angle()
        col.shape=box
        walls.add_child(col)

func _sign(text:String,at:Vector3,px:float,ink:Color,lit:=false)->void:
    var label:=Label3D.new()
    label.font=FONT
    label.text=text
    label.position=at
    label.rotation.y=PI
    label.font_size=56
    label.pixel_size=px
    label.outline_size=3
    label.outline_modulate=Color("34271e")
    label.modulate=ink
    label.double_sided=false
    label.shaded=not lit
    label.alpha_cut=Label3D.ALPHA_CUT_OPAQUE_PREPASS
    label.texture_filter=BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
    label.visibility_range_end=92.
    label.visibility_range_end_margin=9.
    add_child(label)
    captions_3d.append(label)

func take_geometry()->Node3D:
    assert(prepared and assembly!=null)
    var instance:=assembly
    assembly=null
    return instance

func finish(mesh:Node3D)->void:
    glass=StandardMaterial3D.new()
    glass.resource_name="N03DoorGlass"
    glass.albedo_color=Color(.54,.715,.728,.31)
    glass.roughness=.29
    glass.metallic=.11
    glass.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA_DEPTH_PRE_PASS
    glass.cull_mode=BaseMaterial3D.CULL_DISABLED
    for i in 2:
        var body:=AnimatableBody3D.new()
        body.name="NorthSlide" if i==0 else "SouthSlide"
        body.position=Vector3(CENTER+(-SEAM if i==0 else SEAM),0.,GATE)
        # Explicit local pose is updated in the physics tick, and only while
        # no player occupies the leaf sweep.
        body.sync_to_physics=false
        add_child(body)
        var model:=mesh.find_child(EXPECTED[4+i],true,false) as MeshInstance3D
        model.owner=null
        model.get_parent().remove_child(model)
        body.add_child(model)
        model.transform=Transform3D.IDENTITY
        for s in model.mesh.get_surface_count():
            if model.mesh.surface_get_material(s).resource_name=="N03DoorGlass":
                model.set_surface_override_material(s,glass)
        _shape(Vector3(0.,(TOP+FLOOR)*.5,0.),Vector3(1.446,TOP-FLOOR-.019,.115),body)
        leaves.append(body)
    # Historical lettering on the photo-derived mast, current place name at
    # the threshold. This reuses the game's existing CJK font; no new fonts.
    for i in 4:
        _sign("西七食堂".substr(i,1),Vector3(-22.637,9.795-.937*i,-.594),.012,Color("b92324"))
    _sign("雅苑食堂",Vector3(CENTER,3.117,-.327),.0103,Color("603d29"),true)
    _sign("门内为游戏设计",Vector3(CENTER,2.083,5.584),.0103,Color("f2e5be"),true)
    _sign("J28  /  WEST ENTRY",Vector3(CENTER,1.745,5.583),.0039,Color("cab899"),true)
    _sign("未开放",Vector3(-22.415,1.276,-4.54),.0057,Color("ead1a2"),true)
    _sign("未开放",Vector3(22.415,1.276,-4.54),.0057,Color("ead1a2"),true)
    for at:Vector3 in [Vector3(CENTER,2.88,1.586),Vector3(CENTER,2.91,3.93),Vector3(CENTER,3.029,-3.021)]:
        var light:=OmniLight3D.new()
        light.position=at
        light.omni_range=5.9 if at.z>0 else 5.1
        light.omni_attenuation=1.18
        light.light_specular=.113
        light.shadow_enabled=false
        light.distance_fade_enabled=true
        light.distance_fade_begin=20.
        light.distance_fade_length=15.
        add_child(light)
        lamps.append(light)
    active=true
    _adapt_light(0.,0.)

func _ready()->void:
    game=get_parent().get_parent()
    process_mode=Node.PROCESS_MODE_PAUSABLE

func _exit_tree()->void:
    if is_instance_valid(assembly):assembly.free()
    if room_mix>0. and is_instance_valid(game) and "sound" in game and is_instance_valid(game.sound) and "room_mix" in game.sound:
        game.sound.room_mix=0.

func _notification(what:int)->void:
    if what==NOTIFICATION_PREDELETE and is_instance_valid(assembly):assembly.free()

func _game_ready()->bool:
    return active and is_instance_valid(game) and "player" in game and "guide" in game and         is_instance_valid(game.player) and game.player.is_inside_tree() and is_instance_valid(game.guide) and game.guide.is_inside_tree()

func _can_open()->bool:
    if not _game_ready() or not game.player.control_enabled or game.player.postcard:return false
    if "testing" in game and not game.testing and Input.mouse_mode!=Input.MOUSE_MODE_CAPTURED:return false
    return game.guide.page==game.guide.WALK and not game.guide.capturing

func _near(p:Vector3)->bool:
    return absf(p.x-CENTER)<1.622 and absf(p.z-GATE)<1.93 and absf(p.y-FLOOR)<.35

func _adapt_light(dusk:float,night:float)->void:
    if light_state.distance_squared_to(Vector2(dusk,night))<.000016:return
    light_state=Vector2(dusk,night)
    for i in lamps.size():
        lamps[i].light_color=Color("e4eed9").lerp(Color("ffcf92"),.53*dusk+.28*night)
        lamps[i].light_energy=(1.387+.354*dusk+.893*night) if i<2 else (.722+.21*dusk+1.03*night)

func _owns_note()->bool:
    return prompt_owned and _game_ready() and str(game.guide.note) in CAPTIONS

func _note(text:String,seconds:float)->void:
    if game.guide.visible and game.guide.show_hud and not game.guide.capturing:
        game.guide.toast(text,seconds)
        prompt_owned=true

func _physics_process(dt:float)->void:
    if not _game_ready():return
    var p:=to_local(game.player.global_position as Vector3)
    var l:=absf(p.x-CENTER)
    if l<27. and absf(p.z)<22. and "lighting" in game and is_instance_valid(game.lighting):
        _adapt_light(game.lighting.dusk,game.lighting.night)
    var depth:=smoothstep(.24,2.38,p.z) if l<FOYER_HALF-.17 and p.z<5.72 and p.y<3.1 else 0.
    if room_mix>0. or depth>0.:
        room_mix=lerpf(room_mix,depth,1.-exp(-dt*7.2))
        if room_mix<.0001:room_mix=0.
        if "sound" in game and is_instance_valid(game.sound) and "room_mix" in game.sound:
            game.sound.room_mix=room_mix
    if not _can_open():
        nearby=false
        return
    var near:=_near(p)
    if near and not open_wanted and (not nearby or game.guide.note_time<=0.):
        _note(CAPTIONS[0 if p.z<GATE else 1],3.75)
    elif nearby and not near and _owns_note() and str(game.guide.note) in [CAPTIONS[0],CAPTIONS[1]]:
        game.guide.note_time=0.
        game.guide.queue_redraw()
        prompt_owned=false
    nearby=near
    # Delay re-closing until the player is far from both sides (inside the
    # short room it always remains open) and the camera can clear the leaf.
    if open_wanted and (p.z<-9.5 or l>9.5 or p.y>4.5 or p.z>9.2):
        open_wanted=false
    elif not open_wanted and progress>0. and absf(p.z-GATE)<2.72 and l<3.35 and p.y<2.9:
        open_wanted=true
    var amount:=move_toward(progress,1. if open_wanted else 0.,dt*(1.875 if open_wanted else 1.17))
    if amount==progress:return
    progress=amount
    var shift:=SEAM+LEAF_TRAVEL*smoothstep(0.,1.,amount)
    leaves[0].position.x=CENTER-shift
    leaves[1].position.x=CENTER+shift

func _unhandled_input(event:InputEvent)->void:
    if not event is InputEventKey or not event.pressed or event.echo or event.alt_pressed or event.is_command_or_control_pressed():return
    if (event.physical_keycode if event.physical_keycode!=KEY_NONE else event.keycode)!=KEY_E:return
    if not _can_open() or ("testing" in game and game.testing and event.device!=17):return
    var p:=to_local(game.player.global_position as Vector3)
    if not _near(p) or not game.player.is_on_floor():return
    get_viewport().set_input_as_handled()
    if not open_wanted:
        open_wanted=true
        _note(CAPTIONS[2 if p.z<GATE else 3],3.2)
