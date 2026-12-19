extends Node3D
## WG01: a single photo-visible entry slice, not a surveyed public interior.
## No geometry or collider is edited before the scene, art and cell checks succeed.
const BASE:="res://addons/wut_me_academic/"
const KIT:=BASE+"wg01.glb"
const CELLS:=BASE+"wg01.json"
const IMPORTED:="res://.godot/imported/wg01.glb-707b1519bf134372013f123921ed573d.scn"
const PINS:={
    BASE+"academic.glb":"beefb90f4aca9d9c35169c7388f5d4e8a85acb3d95ac147dc3497478c63bc46e",
    BASE+"academic.json":"b92de07c334645fc6e491208047fa9218bf666667b2ded8418597d5fb2858538",
    KIT:"e7e63cdc38a1a2ae80e560698ab750750a8bf2c213f4f64f4deb07933a62d856",
    CELLS:"eae2b220bd58e07ba6ba493b16bbf3b7193a11bf7c16f792cc82cb47ded8a6f7"
}
const ORIGINAL:=[&"ME_Wugong",&"ME_Wugong_Door"]
const ADDED:=[&"WG01Portal",&"WG01Recess",&"WG01Details",&"WG01LeafL",&"WG01LeafR"]
const FONT:=preload("res://campus_hub/Trail-SC.otf")
const OPEN:="武工楼  ·  E 开门"
const INSIDE:="武工楼  ·  门内示意  /  原门返回"
const BACK:="武工楼  ·  请后退一步"
const RADIUS:=.285
const PAD:=.086
const O:=Vector3(38.12,.348,-189.3675)
const YAW:=.18399351401489605
const TRACK:=.226
const SLIDE:=.839
var scene
var active:=false
var desired:=false
var progress:=0.
var granted:=0
var edited:Array=[]
var parts:Dictionary={}
var panels:Array[StaticBody3D]=[]
var cue:Label

# All academic extensions inherit academic_play.gd, but only one live Atlas
# transition actually instantiates the exact listed root and script.
func _atlas9(play:Node,art:Node3D)->bool:
    var tree:=play.get_tree()
    if tree==null or tree.current_scene!=play or play.lecture_art!=art:return false
    var hub=tree.root.get_node_or_null("WutCampusHub")
    if not is_instance_valid(hub) or not hub.busy:return false
    var entry:Dictionary=hub.entry("MEA")
    if entry.get("id")!="MEA" or int(entry.get("number",-1))!=9:return false
    var target:String=entry.get("scene","")
    if target=="" or play.scene_file_path!=target or play.campus.get_parent()!=play:return false
    var hits:=0
    for row:Dictionary in hub.entries:
        if row.get("scene")==target:hits+=1
    if hits!=1:return false
    var root:=load(target) as PackedScene
    if not root:return false
    var saved:=root.get_state()
    for j in saved.get_node_property_count(0):
        if saved.get_node_property_name(0,j)==&"script":
            return is_same(saved.get_node_property_value(0,j),play.get_script())
    return false

func _mesh_ok(m:Mesh,count:Dictionary)->bool:
    if not is_instance_valid(m) or m.get_surface_count()!=count.size():return false
    var seen:Dictionary={}
    for i in m.get_surface_count():
        var mat:=m.surface_get_material(i)
        if not mat or seen.has(mat.resource_name):return false
        var indices:PackedInt32Array=m.surface_get_arrays(i)[Mesh.ARRAY_INDEX]
        if indices.size()!=3*int(count.get(mat.resource_name,-1)):return false
        seen[mat.resource_name]=true
    return true

func prepare(play:Node,art:Node3D,cells:Array)->bool:
    if not OS.get_cmdline_user_args().has("--wg01") or not _atlas9(play,art):return false
    for f:String in PINS:
        if not FileAccess.file_exists(f) or FileAccess.get_sha256(f)!=PINS[f]:return false
    if not FileAccess.file_exists(KIT+".import") or not FileAccess.file_exists(IMPORTED):return false
    var remap:=ConfigFile.new()
    if remap.load(KIT+".import")!=OK or remap.get_value("remap","path","")!=IMPORTED:return false
    if remap.get_value("remap","type","")!="PackedScene" or remap.get_value("deps","source_file","")!=KIT:return false
    var dest=remap.get_value("deps","dest_files",[])
    if not dest is Array or dest.size()!=1 or dest[0]!=IMPORTED:return false
    # This is intentionally a source-tree trial. Corrupt or stale imports must
    # fall back to the uncut original before loading an untrusted .scn.
    var receipt:=IMPORTED.get_basename()+".md5"
    if not FileAccess.file_exists(receipt):return false
    var lines:=FileAccess.get_file_as_string(receipt).strip_edges().replace("\r","").split("\n")
    if lines.size()!=2 or lines[0]!='source_md5="%s"'%FileAccess.get_md5(KIT) or lines[1]!='dest_md5="%s"'%FileAccess.get_md5(IMPORTED):return false
    if not ResourceLoader.exists(KIT,"PackedScene"):return false
    var config:Dictionary=JSON.parse_string(FileAccess.get_file_as_string(CELLS))
    if config.schema!="WG01.1" or config.source.size()!=3 or config.portions.size()!=17:return false
    var kept:Array=[]
    var found:Dictionary={}
    var guarded:=0
    for c:Dictionary in cells:
        if c.name.begins_with("ME_Wugong_Shell.") or c.name=="ME_Wugong_Door_Closure":
            if c not in config.source or found.has(c.name):return false
            found[c.name]=true
        elif c.name in ["ME_Wugong_Landing_Slab","ME_Wugong_Landing_StairPitch"]:
            # Keep the original plane & stair slope. Their layer 2 alone lets
            # an upward-tilted camera drop below the visible stone landing.
            if int(c.layer)!=2:return false
            var surface:=c.duplicate()
            surface.layer=3
            guarded+=1
            kept.append(surface)
        else:kept.append(c)
    if found.size()!=3 or guarded!=2:return false
    var packed:=load(KIT) as PackedScene
    if not packed:return false
    var patch:=packed.instantiate() as Node3D
    if not is_instance_valid(patch):return false
    var old:Dictionary={}
    for tag:StringName in ORIGINAL+ADDED:
        var n:=patch.find_child(str(tag),true,false) as MeshInstance3D
        if not is_instance_valid(n) or not n.transform.is_equal_approx(Transform3D.IDENTITY) or not _mesh_ok(n.mesh,config.after[str(tag)]):
            patch.free()
            return false
        if tag in ORIGINAL:
            var existing:=art.find_child(str(tag),true,false) as MeshInstance3D
            if not is_instance_valid(existing) or not existing.transform.is_equal_approx(Transform3D.IDENTITY) or not _mesh_ok(existing.mesh,config.before[str(tag)]):
                patch.free()
                return false
            old[tag]=existing
        parts[tag]=n.mesh
    patch.free()
    for tag:StringName in ORIGINAL:old[tag].mesh=parts[tag]
    edited=kept+config.portions
    scene=play
    return true

func _piece(root:Node,tag:StringName)->void:
    var m:=MeshInstance3D.new()
    m.name=tag
    m.mesh=parts[tag]
    root.add_child(m)
func _shape(body:PhysicsBody3D,center:Vector3,extent:Vector3)->void:
    var geom:=BoxShape3D.new()
    geom.size=extent
    var box:=CollisionShape3D.new()
    box.shape=geom
    box.position=center
    body.add_child(box)
func _solid(tag:String,center:Vector3,extent:Vector3,layer:=1)->void:
    var body:=StaticBody3D.new()
    body.collision_layer=layer;body.collision_mask=0
    body.name=tag
    body.set_meta("evidence","WG01_photo_bounded_gameplay")
    add_child(body)
    _shape(body,center,extent)

func _ready()->void:
    name="WG01"
    set_meta("evidence","WHUT_6191775_visible_recess_interpretation")
    position=O;rotation.y=YAW
    for tag:StringName in ADDED.slice(0,3):_piece(self,tag)
    _solid("SillFloor",Vector3(0.,-.074,-2.23),Vector3(4.15,.148,4.18),3)
    _solid("Cove",Vector3(0.,2.819,-2.28),Vector3(4.16,.212,4.146))
    _solid("FrameHead",Vector3(0.,2.553,.016),Vector3(4.36,.664,.641))
    _solid("RearLintel",Vector3(0.,2.615,-3.787),Vector3(4.165,.552,.198))
    _solid("FarWall",Vector3(0.,1.43,-4.261),Vector3(4.16,2.86,.213))
    _solid("Glazing",Vector3(.828,1.169,-4.139),Vector3(1.161,1.022,.084))
    for i in 2:
        var side:float=-1. if i==0 else 1.
        var end:="Left" if i==0 else "Right"
        _solid("Wall"+end,Vector3(2.036*side,1.425,-2.265),Vector3(.098,2.865,4.09))
        _solid("RearPier"+end,Vector3(1.994*side,1.29,-3.785),Vector3(.174,2.58,.24))
        _solid("Lamp"+end,Vector3(1.945*side,1.602,-1.285),Vector3(.083,.292,.186))
        _solid("Jamb"+end,Vector3(1.996*side,1.145,.017),Vector3(.416,2.29,.603))
        _solid("Glass"+end,Vector3(1.36*side,1.118,.105),Vector3(.884,2.237,.032))
        var wing:=StaticBody3D.new()
        wing.name="Leaf"+end
        wing.collision_layer=1;wing.collision_mask=0
        wing.position.z=TRACK
        add_child(wing)
        panels.append(wing)
        _piece(wing,ADDED[3+i])
        _shape(wing,Vector3(.467*side,1.114,0.),Vector3(.934,2.21,.027))
        for front:float in [-1.,1.]:
            var handle:=CollisionShape3D.new()
            var cylinder:=CylinderShape3D.new()
            cylinder.radius=.016
            cylinder.height=.513
            handle.shape=cylinder
            handle.position=Vector3(.065*side,.9625,.063*front)
            wing.add_child(handle)
            for y:float in [.788,1.146]:
                _shape(wing,Vector3(.065*side,y,.0315*front),Vector3(.028,.028,.063))
        # A grip extends 79 mm off the rail. Reserve that swept depth
        # plus 7 mm only for the actor at grip height, not the camera.
        # A player can press the panel but cannot be raked by its handle.
        var envelope:=StaticBody3D.new()
        envelope.name="HandleTravel"
        envelope.collision_layer=2;envelope.collision_mask=0
        wing.add_child(envelope)
        _shape(envelope,Vector3(.467*side,.9625,0.),Vector3(.934,.521,PAD*2.))
    # No added scene lights; the original ambient and the authored
    # fixture materials remain. No light is projected on existing paths.
    cue=Label.new()
    cue.name="WG01Cue"
    cue.hide()
    var hud:=CanvasLayer.new()
    hud.layer=15
    add_child(hud)
    hud.add_child(cue)
    cue.add_theme_font_override("font",FONT)
    cue.add_theme_font_size_override("font_size",18)
    cue.add_theme_color_override("font_color",Color("fff1d6"))
    cue.add_theme_color_override("font_shadow_color",Color("152733"))
    cue.add_theme_constant_override("shadow_offset_x",1)
    cue.add_theme_constant_override("shadow_offset_y",2)
    cue.mouse_filter=Control.MOUSE_FILTER_IGNORE
    cue.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
    cue.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
    cue.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
    cue.offset_left=-188;cue.offset_right=188
    cue.offset_top=-154;cue.offset_bottom=-111
    active=true

func _enabled()->bool:
    return active and is_instance_valid(scene) and is_instance_valid(scene.player) and scene.player.is_inside_tree() and scene.player.control_enabled and scene.player.camera.current and not scene.scene_snap and not get_tree().paused
func _near(q:Vector3)->bool:
    return absf(q.x)<1.34 and absf(q.y)<.08 and q.z>.304 and q.z<2.35
func _unhandled_input(event:InputEvent)->void:
    if not event is InputEventKey or not event.pressed or event.echo or event.alt_pressed or event.meta_pressed or event.ctrl_pressed or event.shift_pressed:return
    if (event.physical_keycode if event.physical_keycode!=KEY_NONE else event.keycode)!=KEY_E:return
    if not _enabled() or (scene.test_mode and event.device!=17) or not scene.player.is_on_floor():return
    if not _near(to_local(scene.player.global_position)):return
    if not desired:granted+=1
    desired=true
    get_viewport().set_input_as_handled()
func _obstructed(q:Vector3,old_x:float,new_x:float)->bool:
    # Each leaf travels outward from x=0. Test the entire symmetric
    # swept strip, not only the destination or the player's centre.
    # Static bodies avoid adding lateral platform velocity on contact.
    if q.y>2.22 or q.y< -1.75:return false
    var left:=minf(old_x,new_x)
    var right:=maxf(old_x,new_x)+.934
    var dx:=absf(q.x)-clampf(absf(q.x),left,right)
    var dz:=maxf(absf(q.z-TRACK)-.079,0.)
    return dx*dx+dz*dz < (RADIUS+.002)*(RADIUS+.002)

func _physics_process(dt:float)->void:
    if not _enabled():
        if is_instance_valid(cue) and cue.visible:cue.hide()
        return
    var q:=to_local(scene.player.global_position)
    if q.length_squared()>784. and not desired and progress==0.:
        if cue.visible:cue.hide()
        return
    if q.length_squared()>77.:desired=false
    elif progress>0. and q.length_squared()<16.:desired=true
    var next:=move_toward(progress,1. if desired else 0.,dt/(.69 if desired else 1.17))
    var blocked:=false
    if next!=progress:
        var u:=smoothstep(0.,1.,next)*SLIDE
        blocked=_obstructed(q,panels[1].position.x,u)
        if not blocked:
            progress=next
            panels[0].position.x=-u
            panels[1].position.x=u
    var s:=""
    if blocked:s=BACK
    elif not desired and _near(q):s=OPEN
    elif absf(q.x)<2.04 and q.z<-.06 and q.z> -4.31 and absf(q.y)<1.51:s=INSIDE
    var show_hint:bool=s!="" and is_instance_valid(scene.overlay) and scene.overlay.visible
    if show_hint and cue.text!=s:cue.text=s
    if cue.visible!=show_hint:cue.visible=show_hint
