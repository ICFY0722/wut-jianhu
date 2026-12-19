extends Node3D
## G02 | Two real façade bays, provisional playable vestibules. No route to
## spectator seats, no whole-building collision toggle, no camera/actor warp.
## All coordinates below, except ORIGIN, are in the hall's tangent/up/out frame.
const KIT=preload("res://addons/wut_me/gym_porch.glb")
const TYPE=preload("res://campus_hub/Trail-SC.otf")
const ORIGINAL=["ME_SportHall_Architecture","ME_SportHall_Glazing","ME_SportHall_VisibleDepth"]
const NEW=["Foyer","SeatsAndRelief","WingL","WingR","WingSide","Closed"]
const ORIGIN:=Vector3(55.059,3.35,62.142)
const ANGLE:=.1961485740468106
const X:=10.35
const HALF:=3.402
const DEPTH:=3.81
const OPEN:=1.106
const BASE_Y:=-3.55
const TOP:=11.75
const LEAF:=.56
const TRAVEL:=.508
const SWIFT:=1. / .625
const GUIDE:="东院体育馆  ·  按 E 开门"
const STUDY:="东院体育馆  ·  室内示意"
var active:=false
var bays:Array[Node3D]=[]
var still:Array[MeshInstance3D]=[]
var wing:Array[AnimatableBody3D]=[]
var anchors:Array[Vector3]=[]
var lamps:Array[OmniLight3D]=[]
var desired:=[false,false]
var progress:=[0.,0.]
var scene
var cue:Label
var hud:CanvasLayer
var installed_us:=0

func install(host:Node3D,art:Node3D)->bool:
    var started:=Time.get_ticks_usec()
    name="G02_StairLanding"
    position=ORIGIN
    rotation.y=ANGLE
    var keeper:=host.get_node_or_null("HallFootprint") as StaticBody3D
    if not _fits(host,keeper,art):return false
    var donor:=KIT.instantiate()
    var meshes:Dictionary={}
    for key:String in ORIGINAL+NEW:
        var node:=donor.find_child(key,true,false) as MeshInstance3D
        if not is_instance_valid(node) or not is_instance_valid(node.mesh) or not node.transform.is_equal_approx(Transform3D.IDENTITY):
            donor.free()
            return false
        meshes[key]=node.mesh
    donor.free()
    # Validate both independent assemblies before making the first mutation.
    # Only the three source meshes intersecting the openings are replaced; the
    # normal ME material pass still owns their surfaces and the glass uniforms.
    for key:String in ORIGINAL:
        var src:=art.find_child(key,true,false) as MeshInstance3D
        src.mesh=meshes[key]
    for item:Node in keeper.get_children():
        keeper.remove_child(item)
        item.free()
    _recover_shell(host.info.venue.footprint_xz,keeper)
    _landing_guards(host.info.collisions)
    for sign_value:float in [-1.,1.]:
        _bay(sign_value,meshes,keeper)
    active=true
    installed_us=Time.get_ticks_usec()-started
    return true

func _fits(host:Node3D,hall:StaticBody3D,art:Node3D)->bool:
    if not is_instance_valid(hall) or hall.collision_layer!=1 or hall.get_child_count()!=2:return false
    if hall.get_meta("evidence","")!="w264580783" or not hall.transform.is_equal_approx(Transform3D.IDENTITY):return false
    if not art.transform.is_equal_approx(Transform3D.IDENTITY):return false
    var corners:=[Vector2(16.649,26.173),Vector2(24.979,68.119),Vector2(85.139,56.165),Vector2(76.80,14.220)]
    var hall_data:Dictionary=host.info.venue
    if hall_data.footprint_xz.size()!=4 or absf(float(hall_data.upper_landing_m_estimate)-ORIGIN.y)>.001:return false
    if host.xyz(hall_data.front_direction).distance_to(basis.z)>.00001:return false
    for i in 4:
        var pt:Array=hall_data.footprint_xz[i]
        if Vector2(pt[0],pt[1]).distance_to(corners[i])>.0008:return false
    for i in 2:
        var part:=hall.get_child(i) as CollisionShape3D
        if not is_instance_valid(part) or not part.shape is ConvexPolygonShape3D or part.disabled:return false
        var poly:=part.shape as ConvexPolygonShape3D
        if poly.points.size()!=6 or not part.transform.is_equal_approx(Transform3D.IDENTITY):return false
        for j in 6:
            var which:int=[[0,3,2],[2,1,0]][i][j%3]
            var anchor:Vector2=corners[which]
            if poly.points[j].distance_to(Vector3(anchor.x,-.2 if j<3 else 15.1,anchor.y))>.001:return false
    for i in ORIGINAL.size():
        var src:=art.find_child(ORIGINAL[i],true,false) as MeshInstance3D
        if not is_instance_valid(src) or not is_instance_valid(src.mesh):return false
        if src.mesh.get_surface_count()!=[10,2,1][i] or not src.transform.is_equal_approx(Transform3D.IDENTITY):return false
    return true

func _prism(hall:StaticBody3D,border:Array)->void:
    var v:=PackedVector3Array()
    for y:float in [BASE_Y,TOP]:
        for p:Vector3 in border:v.append(Vector3(p.x,y,p.z))
    var solid:=ConvexPolygonShape3D.new()
    solid.points=v
    var piece:=CollisionShape3D.new()
    piece.shape=solid
    piece.transform=transform
    hall.add_child(piece)

func _block(hall:StaticBody3D,x0:float,x1:float,y0:float,y1:float,z0:float,z1:float)->void:
    var geom:=BoxShape3D.new()
    geom.size=Vector3(x1-x0,y1-y0,z1-z0)
    var p:=CollisionShape3D.new()
    p.shape=geom
    p.transform=transform*Transform3D(Basis.IDENTITY,Vector3((x0+x1)*.5,(y0+y1)*.5,(z0+z1)*.5))
    hall.add_child(p)

func _recover_shell(footprint:Array,hall:StaticBody3D)->void:
    var q:Array[Vector3]=[]
    for row:Array in footprint:q.append(transform.affine_inverse()*Vector3(row[0],ORIGIN.y,row[1]))
    var west:=q[1].lerp(q[0],(-DEPTH-q[1].z)/(q[0].z-q[1].z))
    var east:=q[2].lerp(q[3],(-DEPTH-q[2].z)/(q[3].z-q[2].z))
    # Preserve the original four slightly asymmetric corners and exact edges.
    _prism(hall,[q[0],west,east,q[3]])
    _prism(hall,[west,q[1],Vector3(-X-HALF,0.,0.),Vector3(-X-HALF,0.,-DEPTH)])
    _prism(hall,[Vector3(X+HALF,0.,-DEPTH),Vector3(X+HALF,0.,0.),q[2],east])
    _block(hall,-X+HALF,X-HALF,BASE_Y,TOP,-DEPTH,0.)

func _landing_guards(records:Array)->void:
    # Imported ground and stair supports are layer 2 (feet); Explorer sweeps
    # the camera against layer 1 only. Work below those surfaces so upward
    # pitch cannot sink the camera through the landing outside an open door.
    var shield:=StaticBody3D.new()
    shield.name="UpperLandingCamera"
    shield.collision_layer=1
    shield.collision_mask=0
    add_child(shield)
    for s:float in [-1.,1.]:
        var lip:=BoxShape3D.new()
        lip.size=Vector3(6.82,.14,2.30)
        var node:=CollisionShape3D.new()
        node.shape=lip
        node.position=Vector3(s*X,-.105,1.33)
        shield.add_child(node)
    for item:Dictionary in records:
        if item.name not in ["ME_SportHall_SplitStair_East_Slope","ME_SportHall_SplitStair_West_Slope"]:continue
        var slope:=ConvexPolygonShape3D.new()
        var vertices:=PackedVector3Array()
        for v:Array in item.points:
            vertices.append(transform.affine_inverse()*Vector3(v[0],v[1]-.035,v[2]))
        slope.points=vertices
        var slope_node:=CollisionShape3D.new()
        slope_node.shape=slope
        shield.add_child(slope_node)

func _hardware(mesh:Mesh,host:Node3D,tag:String)->MeshInstance3D:
    var inst:=MeshInstance3D.new()
    inst.name=tag
    inst.mesh=mesh
    host.add_child(inst)
    return inst

func _lettering(bay:Node3D,content:String,y:float,size:float,tint:Color)->void:
    var lettering:=Label3D.new()
    lettering.font=TYPE
    lettering.text=content
    lettering.font_size=112
    lettering.pixel_size=size/112.
    lettering.modulate=tint
    lettering.double_sided=false
    lettering.alpha_cut=Label3D.ALPHA_CUT_DISCARD
    lettering.outline_size=0
    lettering.shaded=true
    lettering.position=Vector3(0.,y,-3.502)
    lettering.visibility_range_end=35.
    lettering.visibility_range_end_margin=4.
    lettering.set_meta("evidence","G02 original exhibit, not a photographed sign")
    bay.add_child(lettering)

func _bay(s:float,meshes:Dictionary,hall:StaticBody3D)->void:
    var x:=s*X
    var bay:=Node3D.new()
    bay.name="WestBay" if s<0. else "EastBay"
    bay.position.x=x
    bay.set_meta("evidence","w264580783 | photo-aligned canopy, model-centred threshold; interior is an original study")
    add_child(bay)
    bays.append(bay)
    # The old upper landing begins 18 cm outside the mapped wall. The stepped
    # support is continuous, including that narrow gap, at the old 3.35 m level.
    _block(hall,x-HALF,x+HALF,BASE_Y,0.,-DEPTH,0.)
    _block(hall,x-1.945,x+1.945,-.223,0.,0.,.182)
    _block(hall,x-HALF,x+HALF,3.038,TOP,-DEPTH,0.)
    _block(hall,x-HALF,x+HALF,0.,3.038,-DEPTH,-3.502)
    _block(hall,x-OPEN,x+OPEN,2.578,3.038,-.341,.18)
    for t:float in [-1.,1.]:
        var j:=x+t*OPEN
        var outside:=x+t*HALF
        var extra:=x+t*2.719
        _block(hall,minf(j,outside),maxf(j,outside),0.,3.038,-.372,0.)
        # Actual side seats have low fronts and taller backs, both camera solid.
        _block(hall,minf(extra,outside),maxf(extra,outside),0.,.433,-2.926,-1.026)
        _block(hall,minf(x+t*3.031,outside),maxf(x+t*3.031,outside),.433,.85,-2.926,-1.026)
        _block(hall,minf(x+t*3.151,outside),maxf(x+t*3.151,outside),0.,3.038,-3.502,-.372)
    _hardware(meshes.Foyer,bay,"Portal")
    var details:=_hardware(meshes.SeatsAndRelief,bay,"Sideline")
    details.visibility_range_end=51.
    details.visibility_range_end_margin=5.
    still.append(_hardware(meshes.Closed,bay,"ShutGlass"))
    _lettering(bay,"东院体育馆",1.993,.312,Color("ffefce"))
    _lettering(bay,"EAST  CAMPUS    /    2025.12",1.648,.091,Color("b5dfed"))
    for t:float in [-1.,1.]:
        for rank in 2:
            var slide:=AnimatableBody3D.new()
            slide.name=("L" if t<0. else "R")+str(rank)
            slide.sync_to_physics=false
            slide.collision_layer=1
            slide.collision_mask=0
            slide.position=Vector3(t*(.5+rank)*LEAF,0.,.124 if rank==0 else .012)
            anchors.append(slide.position)
            wing.append(slide)
            var sensor:=CollisionShape3D.new()
            var body:=BoxShape3D.new()
            body.size=Vector3(LEAF,2.584,.09)
            sensor.position.y=1.292
            sensor.shape=body
            slide.add_child(sensor)
            var key:="WingSide" if rank==1 else ("WingL" if t<0. else "WingR")
            _hardware(meshes[key],slide,"MovingGlass").visible=false
            bay.add_child(slide)
    var fixture:=OmniLight3D.new()
    fixture.name="Cove"
    fixture.position=Vector3(0.,2.569,-2.16)
    fixture.omni_range=4.16
    fixture.omni_attenuation=1.23
    fixture.light_color=Color("ffebcd")
    fixture.light_energy=1.7
    fixture.light_specular=.24
    fixture.distance_fade_enabled=true
    fixture.distance_fade_begin=24.
    fixture.distance_fade_length=14.
    fixture.shadow_enabled=false
    lamps.append(fixture)
    bay.add_child(fixture)

func shade(dusk:float,night:float)->void:
    for lamp in lamps:lamp.light_energy=1.33+.4*dusk+.89*night

func _ready()->void:
    scene=get_parent().get_parent()
    if not is_instance_valid(scene) or not "player" in scene or not "overlay" in scene:
        set_physics_process(false)
        set_process_unhandled_input(false)
        return
    hud=CanvasLayer.new()
    hud.name="G02_Sign"
    hud.layer=9
    add_child(hud)
    cue=Label.new()
    cue.name="ThresholdCue"
    cue.mouse_filter=Control.MOUSE_FILTER_IGNORE
    cue.add_theme_font_override("font",TYPE)
    cue.add_theme_font_size_override("font_size",18)
    cue.add_theme_color_override("font_color",Color("fff3dd"))
    var bg:=StyleBoxFlat.new()
    bg.bg_color=Color("152737de")
    bg.set_corner_radius_all(8)
    bg.content_margin_left=18.
    bg.content_margin_right=18.
    bg.content_margin_top=8.
    bg.content_margin_bottom=8.
    cue.add_theme_stylebox_override("normal",bg)
    cue.text=GUIDE
    cue.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
    hud.add_child(cue)
    cue.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
    cue.offset_left=-166.
    cue.offset_right=166.
    cue.offset_top=-153.
    cue.offset_bottom=-104.
    cue.hide()

func _can_drive()->bool:
    return is_instance_valid(scene) and is_instance_valid(scene.player) and scene.player.is_inside_tree() and scene.player.control_enabled and not scene.scene_snap and scene.player.camera.is_current() and not get_tree().paused

func _near(q:Vector3)->int:
    if absf(q.y)>1.16 or q.z>2.48 or q.z<-.82 or absf(absf(q.x)-X)>1.934:return -1
    return 0 if q.x<0. else 1

func _unhandled_input(event:InputEvent)->void:
    if not active or not event is InputEventKey or not event.pressed or event.echo or event.alt_pressed or event.is_command_or_control_pressed():return
    if (event.physical_keycode if event.physical_keycode!=KEY_NONE else event.keycode)!=KEY_E:return
    if not _can_drive() or (scene.test_mode and event.device!=17):return
    var i:=_near(to_local(scene.player.global_position))
    if i<0:return
    get_viewport().set_input_as_handled()
    desired[i]=true

func _slide(i:int,a:float)->void:
    var offset:=smoothstep(0.,1.,a)*TRAVEL
    if still[i].visible!=(a==0.):
        still[i].visible=a==0.
        for j in range(i*4,i*4+4):wing[j].get_node("MovingGlass").visible=a>0.
    for j in range(i*4,i*4+4):
        var origin:=anchors[j]
        wing[j].position=origin+Vector3(signf(origin.x)*(2-j%2)*offset,0.,0.)

func _physics_process(dt:float)->void:
    if not active or not _can_drive():
        if is_instance_valid(cue):cue.hide()
        return
    var q:=to_local(scene.player.global_position)
    if q.length_squared()>2500. and progress[0]==0. and progress[1]==0. and not desired.has(true):
        if cue.visible:cue.hide()
        return
    var near:=_near(q)
    var in_room:=q.z<-.35 and q.z> -3.86 and absf(absf(q.x)-X)<HALF and absf(q.y)<1.9
    var caption:=""
    if near>=0 and not desired[near]:caption=GUIDE
    elif in_room:caption=STUDY
    if not caption.is_empty() and cue.text!=caption:cue.text=caption
    var show_caption:bool=not caption.is_empty() and is_instance_valid(scene.overlay) and scene.overlay.visible
    if cue.visible!=show_caption:cue.visible=show_caption
    for i in 2:
        var dist:float=Vector2(q.x-bays[i].position.x,q.z).length_squared()
        # Keep the door open throughout an interior visit and until even a
        # fully extended 7.6 m camera has cleared it, not just the actor's feet.
        if desired[i] and dist>100.:desired[i]=false
        if progress[i]>0. and dist<12.25:desired[i]=true
        var amount:=move_toward(progress[i],1. if desired[i] else 0.,dt*SWIFT)
        if amount==progress[i]:continue
        progress[i]=amount
        _slide(i,amount)

