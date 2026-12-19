extends Node3D
## Y03R • The six-pier Qingyuanyuan side has a blind central inset and two
## photographed doorways. Hub36 retains its right-only path unless --y03-paired is supplied.
## The precise space connecting that leaf to the bounded hall is game interpretation.
const ROOT:="res://yujiatou/"
const KIT:="res://yujiatou/central_main_y03r.glb"
const MAIN_HASH:="194d45763c989f4fb05925bbc1574a29203089019d07a42f3be4c8b82d437e38"
const PORTICO_HASH:="34cbbccd04d72b26e2db73af7a4104c7803c3c91c85d749b212782219f7e7c7d"
const ORIGINAL:={"w158669493":"Y03OriginalMain","portico":"Y03OriginalPortico"}
const EXPECTED:=["Y03OriginalMain","Y03OriginalPortico","Y03CentralHall","Y03StairGlimpse","Y03ThresholdStone","Y03LeafLeft","Y03LeafRight","Y03CenterRelief"]
const FONT:=preload("res://ui/campus.ttf")
const FLOOR:=1.680
const AXIS:=3.650
const OPEN_HALF:=.988
const OPEN_TOP:=4.600
const TRACK:=.213
const PIVOT:=.970
const ANGLE:=1.526
const WIDTH:=6.281
const STOP:=-8.620
const FRONT:=[-42.954,-.3,0., 42.954,-.3,0., 42.954,20.45,0., -42.954,-.3,0., 42.954,20.45,0., -42.954,20.45,0.]
const CAPTIONS:=["教学主楼侧门  ·  E 开门","教学主楼  ·  门内连接为游戏设计","楼上未开放  ·  原门返回","返回前院  ·  E 开门"]
const PAIRED_KIT:="res://yujiatou/central_main_y03b.glb"
const PAIRED_SHA:="d1c98bc2f9b1390dc0771ffbafa810145cf108c6a8736abafc216bf1b15a37f2"
const COURT_SHA:="8cbe06471a4d6ea9d0983b4b4b6c819ff63b843bbae6461965d5b7b9605407c0"
var paired:=false
var left_requested:=false
var left_progress:=0.
var left_sign:=1.
var left_leaves:Array[AnimatableBody3D]=[]
var active:=false
var prepared:=false
var progress:=0.
var desired:=false
var sweep_sign:=1.
var hall_audio:=0.
var original_audio:float=-17.5
var last_audio:float=-17.5
var parts:Node3D
var walls:StaticBody3D
var courtyard:Node3D
var game
var panes:StandardMaterial3D
var leaf_glass:StandardMaterial3D
var leaves:Array[AnimatableBody3D]=[]
var lamps:Array[OmniLight3D]=[]
var labels:Array[Label3D]=[]
var light_cycle:=Vector2(-1.,-1.)
var prompt:Label

func _spec(row:Variant,at:Vector3,size:Vector3)->bool:
    if not row is Array or row.size()!=5 or not row[0] is Array or not row[1] is Array or row[0].size()!=3 or row[1].size()!=3:return false
    if row[3]!=1 or row[4]!="" or absf(float(row[2]))>.00003:return false
    var p:=Vector3(row[0][0],row[0][1],row[0][2])
    var s:=Vector3(row[1][0],row[1][1],row[1][2])
    return p.distance_to(at)<.0005 and s.distance_to(size)<.0005

func _matches(data:Dictionary)->bool:
    if not data.has("boxes") or not data.has("mesh_keys") or data.boxes.size()<=43:return false
    if not data.has("tris") or not data.tris is Array or data.tris.size()<54:return false
    for n in FRONT.size():
        if absf(float(data.tris[36+n])-FRONT[n])>.000036:return false
    if not data.mesh_keys.has("w158669493") or not data.mesh_keys.has("portico"):return false
    if not _spec(data.boxes[0],Vector3(0.,.84,2.525),Vector3(15.95,1.68,5.05)):return false
    for v:Array in [[35,-3.65],[38,0.],[41,3.65]]:
        if not _spec(data.boxes[v[0]],Vector3(v[1],3.138,.146),Vector3(2.854,3.78,.306)):return false
    for v:Array in [[36,-1.626],[37,1.626],[39,2.024],[40,5.276]]:
        if not _spec(data.boxes[v[0]],Vector3(v[1],3.29,1.36),Vector3(.398,6.58,2.72)):return false
    return true

# prepare() runs before the router emits reached, so active_id would still
# refer to the previous scene. Prove that the installing manifest belongs to
# the current root of the one catalogued YT/4 scene, not a derived walk.
func _atlas_four(data:Dictionary)->bool:
    var tree:=Engine.get_main_loop() as SceneTree
    if not tree or not is_instance_valid(tree.current_scene):return false
    var route=tree.root.get_node_or_null("WutCampusHub")
    if not is_instance_valid(route) or not route.busy:return false
    var record:Dictionary=route.entry("YT")
    if record.get("id")!="YT" or int(record.get("number",-1))!=4:return false
    var scene:=tree.current_scene
    if "campus" not in scene or not is_instance_valid(scene.campus):return false
    if scene.campus.get_parent()!=scene or not is_same(scene.campus.manifest,data):return false
    var target:String=record.get("scene","")
    if target.is_empty() or scene.scene_file_path!=target:return false
    var matches:=0
    for row:Dictionary in route.entries:
        if row.get("scene")==target:matches+=1
    if matches!=1:return false
    var origin:=load(target) as PackedScene
    if not origin:return false
    var layout:=origin.get_state()
    for i in layout.get_node_property_count(0):
        if layout.get_node_property_name(0,i)==&"script":
            return is_same(layout.get_node_property_value(0,i),scene.get_script())
    return false

# Source-only trial. Missing or incompatible art must leave the pre-existing
# right-hand scene in place. Do not alter any runtime collider before validation.
func _pair_available(data:Dictionary)->bool:
    if not OS.get_cmdline_user_args().has("--y03-paired"):return false
    if not _atlas_four(data):return false
    for v:Array in [[33,-5.276],[34,-2.024]]:
        if not _spec(data.boxes[v[0]],Vector3(v[1],3.29,1.36),Vector3(.398,6.58,2.72)):return false
    if not FileAccess.file_exists(PAIRED_KIT) or not FileAccess.file_exists(PAIRED_KIT+".import"):return false
    if FileAccess.get_sha256(ROOT+"court.json")!=COURT_SHA or FileAccess.get_sha256(PAIRED_KIT)!=PAIRED_SHA:return false
    var remap:=ConfigFile.new()
    if remap.load(PAIRED_KIT+".import")!=OK:return false
    var loc:String=remap.get_value("remap","path","")
    if loc!="res://.godot/imported/central_main_y03b.glb-736938d656238770de49de6f8d605bee.scn":return false
    return FileAccess.file_exists(loc) and ResourceLoader.exists(PAIRED_KIT)

func _check_parts(node:Node3D,both:bool)->bool:
    if not is_instance_valid(node):return false
    for key:String in EXPECTED:
        if not node.find_child(key,true,false) is MeshInstance3D:return false
    if both:
        var sill:=node.find_child("Y03ThresholdStone",true,false) as MeshInstance3D
        if not sill.mesh or sill.get_aabb().position.x> -4.63 or sill.get_aabb().end.x<4.63:return false
    return true

func _portal(data:Dictionary,index:int,center:float)->void:
    var row:Array=data.boxes[index]
    row[0][1]=(5.028+OPEN_TOP)*.5
    row[1][1]=5.028-OPEN_TOP
    _span(center-1.427,center-OPEN_HALF,1.248,OPEN_TOP,-.007,.299)
    _span(center+OPEN_HALF,center+1.427,1.248,OPEN_TOP,-.007,.299)
    _span(center-OPEN_HALF,center+OPEN_HALF,1.248,FLOOR,-.007,.299)
    for s:float in [-1.,1.]:
        var x:=center+s*(OPEN_HALF+.022)
        _span(x-.031,x+.031,FLOOR,OPEN_TOP+.120,-.250,.335)

func prepare(data:Dictionary)->bool:
    name="CentralTeachingEntry"
    if not _matches(data) or not ResourceLoader.exists(KIT):return false
    if FileAccess.file_exists(KIT+".import"):
        var remap:=ConfigFile.new()
        if remap.load(KIT+".import")!=OK:return false
        var res:String=remap.get_value("remap","path","")
        if res.is_empty() or not FileAccess.file_exists(res):return false
    for key:String in ORIGINAL:
        var path:=ROOT+key+".glb"
        if not ResourceLoader.exists(path):return false
        if FileAccess.file_exists(path) and FileAccess.get_sha256(path)!=(MAIN_HASH if key=="w158669493" else PORTICO_HASH):return false
    if FileAccess.file_exists(KIT) and FileAccess.get_sha256(KIT)!="61542e1a8c2e40514f51b5cc175af296e9c1e4eb6acd46176ef5c2e0cfa1165f":return false
    paired=_pair_available(data)
    if paired:
        var candidate:=load(PAIRED_KIT) as PackedScene
        if candidate!=null:
            parts=candidate.instantiate() as Node3D
        paired=_check_parts(parts,true)
        if not paired and is_instance_valid(parts):
            parts.free()
            parts=null
    if not paired:
        var original:=load(KIT) as PackedScene
        if original==null:return false
        parts=original.instantiate() as Node3D
        if not _check_parts(parts,false):return false
    walls=StaticBody3D.new()
    walls.name="CentralHallShell"
    add_child(walls)
    # The two photographed neighbors, never center row 38.
    _portal(data,41,AXIS)
    if paired:_portal(data,35,-AXIS)
    _span(-1.23,1.23,FLOOR,2.162,.439,1.119)
    _span(-WIDTH,WIDTH,1.492,1.682,STOP-.28,.063)
    _span(-WIDTH,WIDTH,6.212,6.47,STOP-.258,-.187)
    _span(-WIDTH,-WIDTH+.21,FLOOR,6.311,STOP-.232,-.208)
    _span(WIDTH-.21,WIDTH,FLOOR,6.311,STOP-.232,-.208)
    if paired:
        _span(-WIDTH,-AXIS-OPEN_HALF,FLOOR,6.41,-.248,-.105)
        _span(-AXIS+OPEN_HALF,AXIS-OPEN_HALF,FLOOR,6.41,-.248,-.105)
        _span(-AXIS-OPEN_HALF,-AXIS+OPEN_HALF,OPEN_TOP,6.41,-.248,-.105)
    else:_span(-WIDTH,AXIS-OPEN_HALF,FLOOR,6.41,-.248,-.105)
    _span(AXIS+OPEN_HALF,WIDTH,FLOOR,6.41,-.248,-.105)
    _span(AXIS-OPEN_HALF,AXIS+OPEN_HALF,OPEN_TOP,6.41,-.248,-.105)
    _span(-WIDTH,-2.06,FLOOR,6.27,STOP-.24,STOP+.11)
    _span(2.06,WIDTH,FLOOR,6.27,STOP-.24,STOP+.11)
    _span(-2.075,2.075,4.74,6.27,STOP-.239,STOP+.103)
    _span(-2.073,2.073,FLOOR,3.156,STOP+.194,STOP+.327)
    _span(.621,2.008,2.486,3.06,STOP+.272,STOP+.369)
    for spec:Vector2 in [Vector2(-3.672,-3.06),Vector2(3.672,-3.06),Vector2(-5.83,-6.629),
            Vector2(5.83,-6.629),Vector2(-3.672,-8.486),Vector2(3.672,-8.486)]:
        var s:=.352 if absf(spec.x)<4. else .263
        _span(spec.x-s,spec.x+s,FLOOR,6.1,spec.y-s,spec.y+s)
    _span(3.72,5.484,FLOOR,2.123,-7.303,-6.815)
    # The original large baked masonry triangles were a second wall behind
    # the individual portico leaf. Replace only their exact rectangle with
    # per-bay rectangles. Every other triangle stays unchanged.
    var tri:Array=data.tris
    var keep:Array=tri.slice(0,36)
    if paired:
        keep.append_array(_rect(-42.954,-AXIS-OPEN_HALF,-.3,20.45))
        keep.append_array(_rect(-AXIS-OPEN_HALF,-AXIS+OPEN_HALF,-.3,FLOOR))
        keep.append_array(_rect(-AXIS-OPEN_HALF,-AXIS+OPEN_HALF,OPEN_TOP,20.45))
    var start_x:float=-AXIS+OPEN_HALF if paired else -42.954
    for spec:Array in [[start_x,AXIS-OPEN_HALF,-.3,20.45],[AXIS+OPEN_HALF,42.954,-.3,20.45],
            [AXIS-OPEN_HALF,AXIS+OPEN_HALF,-.3,FLOOR],[AXIS-OPEN_HALF,AXIS+OPEN_HALF,OPEN_TOP,20.45]]:
        keep.append_array(_rect(spec[0],spec[1],spec[2],spec[3]))
    keep.append_array(tri.slice(54))
    data.tris=keep
    prepared=true
    return true

func _rect(a:float,b:float,c:float,d:float)->Array:
    return [a,c,0., b,c,0., b,d,0., a,c,0., b,d,0., a,d,0.]

func _collision(pos:Vector3,extent:Vector3,parent:PhysicsBody3D=walls)->void:
    var c:=CollisionShape3D.new()
    var s:=BoxShape3D.new()
    s.size=extent
    c.shape=s
    c.position=pos
    parent.add_child(c)

# Match the two vertical pulls on each leaf of the imported paired kit.
# A flat plate alone misses the pull by up to 64 mm while the bay is open.
func _grips(hinge:AnimatableBody3D,direction:float)->void:
    for offset:float in [-.085,.097]:
        var handle:=CollisionShape3D.new()
        var cylinder:=CylinderShape3D.new()
        cylinder.radius=.025
        cylinder.height=.309
        handle.shape=cylinder
        handle.position=Vector3(direction*(PIVOT-.146),2.8225,offset)
        hinge.add_child(handle)

func _span(x0:float,x1:float,y0:float,y1:float,z0:float,z1:float)->void:
    _collision(Vector3(x0+x1,y0+y1,z0+z1)*.5,Vector3(x1-x0,y1-y0,z1-z0))

func _take(key:String)->MeshInstance3D:
    var own:=parts.find_child(key,true,false) as MeshInstance3D
    own.owner=null
    own.get_parent().remove_child(own)
    return own

func owns_mesh(key:String)->bool:
    return ORIGINAL.has(key)

func historic_mesh(key:String)->Node3D:
    assert(prepared and owns_mesh(key))
    return _take(ORIGINAL[key])

func _label(at:Vector3,word:String,px:float,ink:Color)->void:
    var n:=Label3D.new()
    n.position=at
    n.rotation.y=0.
    n.font=FONT
    n.font_size=62
    n.pixel_size=px
    n.text=word
    n.shaded=false
    n.double_sided=false
    n.modulate=ink
    n.outline_modulate=Color("262521")
    n.outline_size=2
    n.alpha_cut=Label3D.ALPHA_CUT_OPAQUE_PREPASS
    n.texture_filter=BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
    add_child(n)
    labels.append(n)

func _finish_mat(obj:MeshInstance3D)->void:
    for i in obj.mesh.get_surface_count():
        var mat:=obj.mesh.surface_get_material(i)
        if not mat:continue
        if mat.resource_name=="Y03HallGlass":obj.set_surface_override_material(i,panes)
        elif mat.resource_name=="Y03DoorGlass":obj.set_surface_override_material(i,leaf_glass)

func finish(art:Node3D)->void:
    assert(prepared)
    panes=StandardMaterial3D.new()
    panes.resource_name="Y03HallGlass"
    panes.vertex_color_use_as_albedo=true
    panes.roughness=.53
    panes.metallic=.11
    panes.emission_enabled=true
    panes.emission=Color("8ba3b5")
    leaf_glass=StandardMaterial3D.new()
    leaf_glass.resource_name="Y03DoorGlass"
    leaf_glass.vertex_color_use_as_albedo=false
    leaf_glass.albedo_color=Color(.16,.22,.23,.62)
    leaf_glass.roughness=.29
    leaf_glass.metallic=.13
    leaf_glass.cull_mode=BaseMaterial3D.CULL_DISABLED
    leaf_glass.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA_DEPTH_PRE_PASS
    courtyard=art
    for k:String in ["Y03CentralHall","Y03StairGlimpse","Y03ThresholdStone","Y03CenterRelief"]:
        var piece:=_take(k)
        courtyard._style(piece)
        _finish_mat(piece)
        add_child(piece)
    for i in 2:
        var hinge:=AnimatableBody3D.new()
        hinge.name="MainLeafLeft" if i==0 else "MainLeafRight"
        hinge.sync_to_physics=false
        var sign_:float=1. if i==0 else -1.
        hinge.position=Vector3(AXIS-sign_*PIVOT,0.,TRACK)
        add_child(hinge)
        var leaf:=_take(EXPECTED[5+i])
        courtyard._style(leaf)
        _finish_mat(leaf)
        hinge.add_child(leaf)
        _collision(Vector3(sign_*(PIVOT-.01)*.5,(FLOOR+OPEN_TOP)*.5,0.),Vector3(PIVOT-.02,OPEN_TOP-FLOOR-.022,.116),hinge)
        leaves.append(hinge)
        if paired:
            _grips(hinge,sign_)
            var second:=hinge.duplicate(0) as AnimatableBody3D
            second.name="OtherLeafLeft" if i==0 else "OtherLeafRight"
            second.position.x-=AXIS*2.
            add_child(second)
            left_leaves.append(second)
    parts.free()
    parts=null
    _label(Vector3(-5.06,2.948,STOP+.242),"教学主楼",.00635,Color("f4e0b4"))
    _label(Vector3(-5.06,2.666,STOP+.242),"原武汉水运工程学院",.00307,Color("d9cdb0"))
    _label(Vector3(1.312,2.896,STOP+.372),"楼上未开放",.00365,Color("f2d9a7"))
    _label(Vector3(1.312,2.67,STOP+.372),"门内连接为游戏设计",.00282,Color("e0d1b3"))
    for at:Vector3 in [Vector3(-3.84,5.392,-1.80),Vector3(3.84,5.392,-1.80),
            Vector3(0.,5.268,-5.167),Vector3(0.,4.551,-10.067)]:
        var l:=OmniLight3D.new()
        l.position=at
        l.omni_range=7.52 if at.z>-8. else 5.2
        l.omni_attenuation=1.24
        l.light_specular=.145
        l.shadow_enabled=false
        l.distance_fade_enabled=true
        l.distance_fade_begin=30.
        l.distance_fade_length=14.
        add_child(l)
        lamps.append(l)
    active=true
    _lighting(0.,0.)

func _ready()->void:
    process_mode=Node.PROCESS_MODE_PAUSABLE
    game=get_parent().get_parent()
    if not is_instance_valid(game) or not "hud" in game:return
    prompt=Label.new()
    prompt.name="CentralTeachingPrompt"
    prompt.position=Vector2(39.,97.)
    prompt.mouse_filter=Control.MOUSE_FILTER_IGNORE
    prompt.add_theme_font_override("font",FONT)
    prompt.add_theme_font_size_override("font_size",18)
    prompt.add_theme_color_override("font_color",Color("f2deb2"))
    prompt.add_theme_color_override("font_shadow_color",Color(.019,.033,.048,.91))
    prompt.add_theme_constant_override("shadow_offset_x",1)
    prompt.add_theme_constant_override("shadow_offset_y",2)
    prompt.add_theme_constant_override("shadow_outline_size",4)
    prompt.hide()
    game.hud.add_child(prompt)

func _eligible()->bool:
    return active and leaves.size()==2 and is_instance_valid(game) and "player" in game and is_instance_valid(game.player) and game.player.is_inside_tree()

func _playing()->bool:
    return game.player.control_enabled and not game.player.postcard and not game.unlocked and not game.view_index         and not ("guide" in game and is_instance_valid(game.guide) and game.guide.visible)

func _near(p:Vector3)->bool:
    return absf(p.x-AXIS)<1.238 and absf(p.y-FLOOR)<.39 and absf(p.z-TRACK)<1.77

func _inside(p:Vector3)->bool:
    return absf(p.x)<WIDTH-.18 and p.z<TRACK-.08 and p.z>STOP-.08 and absf(p.y-FLOOR)<.42

func _caption(p:Vector3)->String:
    if not _playing():return ""
    if paired and _near(Vector3(-p.x,p.y,p.z)) and not left_requested:
        return CAPTIONS[3] if _inside(p) else CAPTIONS[0]
    if _inside(p):
        if paired and p.z<-5.22:return "楼上未开放  ·  侧门返回"
        if not desired and _near(p):return CAPTIONS[3]
        if p.z<-5.22:return CAPTIONS[2]
        return CAPTIONS[1]
    if _near(p) and not desired:return CAPTIONS[0]
    return ""

func _lighting(dusk:float,night:float)->void:
    if light_cycle.distance_squared_to(Vector2(dusk,night))<.000016:return
    light_cycle=Vector2(dusk,night)
    for i in lamps.size():
        var warm:=Color("ffdb9d")
        lamps[i].light_color=Color("dfeafb").lerp(warm,.43*dusk+.28*night) if i<2 else Color("f2edda").lerp(warm,.57*dusk+.38*night)
        lamps[i].light_energy=([1.477,1.477,1.664,.963][i]+.46*dusk+.78*night)*(.72 if i==3 else 1.)
    panes.emission=Color("9aadbf").lerp(Color("e8b892"),.31*dusk).lerp(Color("506c8d"),.8*night)
    panes.emission_energy_multiplier=.35+.168*dusk-.307*night

func _mix(p:Vector3,dt:float)->void:
    if not ("ambience" in game and is_instance_valid(game.ambience)):return
    var target:=smoothstep(.32,3.7,-p.z) if _inside(p) else 0.
    if target<=0. and hall_audio<=0.:return
    var sound:AudioStreamPlayer=game.ambience
    if hall_audio==0.:
        original_audio=sound.volume_db
        last_audio=original_audio
    elif absf(sound.volume_db-last_audio)>.072:
        hall_audio=0.
        return
    hall_audio=lerpf(hall_audio,target,1.-exp(-dt*7.45))
    if hall_audio<.0001:hall_audio=0.
    last_audio=original_audio-3.22*hall_audio
    sound.volume_db=last_audio

func _physics_process(dt:float)->void:
    if not _eligible():return
    var p:Vector3=game.player.global_position
    if is_instance_valid(prompt):
        var message:=_caption(p)
        if message!=prompt.text:prompt.text=message
        prompt.visible=message!=""
    _mix(p,dt)
    if absf(p.x)<39. and absf(p.z)<38. and "lighting" in game and is_instance_valid(game.lighting):
        _lighting(game.lighting.dusk,game.lighting.night)
    if not _playing():return
    if paired:
        if left_requested and not _inside(p) and (p.z>10.1 or absf(p.x)>10.2 or p.z<STOP-.092 or absf(p.y-FLOOR)>3.52):
            left_requested=false
        elif not left_requested and left_progress>0. and absf(p.z-TRACK)<4.16 and absf(p.x+AXIS)<2.12 and absf(p.y-FLOOR)<2.43:
            left_requested=true
        var next:=move_toward(left_progress,1. if left_requested else 0.,dt*(1.48 if left_requested else .982))
        if next!=left_progress:
            left_progress=next
            var angle:=left_sign*ANGLE*smoothstep(0.,1.,left_progress)
            left_leaves[0].rotation.y=angle
            left_leaves[1].rotation.y=-angle
    if desired and not _inside(p) and (p.z>10.1 or absf(p.x)>10.2 or p.z<STOP-.092 or absf(p.y-FLOOR)>3.52):
        desired=false
    elif not desired and progress>0. and absf(p.z-TRACK)<4.16 and absf(p.x-AXIS)<2.12 and absf(p.y-FLOOR)<2.43:
        desired=true
    var amount:=move_toward(progress,1. if desired else 0.,dt*(1.48 if desired else .982))
    if amount==progress:return
    progress=amount
    var rot:=sweep_sign*ANGLE*smoothstep(0.,1.,progress)
    leaves[0].rotation.y=rot
    leaves[1].rotation.y=-rot

func _unhandled_input(e:InputEvent)->void:
    if not e is InputEventKey or not e.pressed or e.echo or e.alt_pressed or e.is_command_or_control_pressed():return
    if (e.physical_keycode if e.physical_keycode!=KEY_NONE else e.keycode)!=KEY_E:return
    if not _eligible() or not _playing() or (game.testing and e.device!=17):return
    var p:Vector3=game.player.global_position
    if not game.player.is_on_floor():return
    if paired and _near(Vector3(-p.x,p.y,p.z)):
        get_viewport().set_input_as_handled()
        if left_requested:return
        if left_progress<=.0001:left_sign=1. if p.z>=TRACK else -1.
        left_requested=true
        return
    if not _near(p):return
    get_viewport().set_input_as_handled()
    if desired:return
    if progress<=.0001:sweep_sign=1. if p.z>=TRACK else -1.
    desired=true

func _exit_tree()->void:
    if is_instance_valid(prompt):prompt.queue_free()
    if hall_audio>0. and is_instance_valid(game) and "ambience" in game and is_instance_valid(game.ambience) and absf(game.ambience.volume_db-last_audio)<.073:
        game.ambience.volume_db=original_audio

func _notification(what:int)->void:
    if what==NOTIFICATION_PREDELETE and is_instance_valid(parts):parts.free()
