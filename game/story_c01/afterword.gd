extends Node3D
## A small, independent exhibit in the existing B01 foyer. All coordinates
## are B01's game coordinates, not a survey. Never changes existing actors.
const Data := preload("res://story_c01/afterword_data.gd")
const FACTORY := "res://cast/campus_actor.gd"
const TEXT := preload("res://story_c01/Afterword-SC.otf")
const AT := {"note":Vector3(-6.39,5.425,31.08), "caption":Vector3(-11.22,5.425,24.36), "margin":Vector3(9.86,5.425,24.37)}
const REACH := 1.95
const READ_TITLES := ["南厅小展","这里可以坐一会儿","把最后一点留着","留一张椅子","往下接一笔","先留一格"]
var entrance
var data
var fixtures: Dictionary = {}
var stand_labels: Dictionary = {}
var pieces: Dictionary = {}
var person: Node3D
var ready_for_story := false
var available := false
var materials: Dictionary = {}
var station := ""
var signature := ""

func begin(door, kept: Dictionary) -> void:
    name = "AfterwordSouthHall"
    entrance = door
    data = Data.new(kept)
    # Existing story uses stand-ins if no cast; leave that behavior alone.
    # This chapter requires both named classmates and is hidden on a base
    # without the optional original cast resources.
    available = ResourceLoader.exists(FACTORY) and absf(entrance.DECK-AT.note.y)<.02
    for key: String in Data.ROUTES:
        available = available and ResourceLoader.exists("res://cast/"+str(Data.CAST[key])+".glb")
    global_transform = entrance.global_transform
    visible = false

func _piece(host: Node3D,at: Vector3,size: Vector3,tone: Color,matte := .88,glow := 0.) -> MeshInstance3D:
    var name_key := "%s %.2f %.2f" % [tone.to_html(false),matte,glow]
    if not materials.has(name_key):
        var mat := StandardMaterial3D.new()
        mat.albedo_color = tone
        mat.roughness = matte
        mat.emission_enabled = glow>0.
        mat.emission = tone
        mat.emission_energy_multiplier = glow
        materials[name_key] = mat
    var obj := MeshInstance3D.new()
    var mesh := BoxMesh.new()
    mesh.size = size
    obj.mesh = mesh
    obj.position = at
    obj.material_override = materials[name_key]
    obj.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    obj.visibility_range_end = 35.
    obj.visibility_range_end_margin = 3.
    host.add_child(obj)
    return obj

func _label(host: Node3D, at: Vector3, px: float, ink: Color) -> Label3D:
    var obj := Label3D.new()
    obj.position = at
    obj.font = TEXT
    obj.font_size = 52
    obj.pixel_size = px
    obj.outline_size = 0
    obj.double_sided = false
    obj.modulate = ink
    obj.alpha_cut = Label3D.ALPHA_CUT_OPAQUE_PREPASS
    obj.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
    obj.visibility_range_end = 14.
    obj.visibility_range_end_margin = 2.4
    host.add_child(obj)
    return obj

func mount_if_safe() -> void:
    if ready_for_story or not available: return
    # Sample the intact floor before any optional decoration. Require every
    # fixture's actor and stand footprint to fit in the original public hall.
    var space: PhysicsDirectSpaceState3D = get_world_3d().direct_space_state
    for key: String in AT:
        var anchor: Vector3 = AT[key]
        var anchors: Array = [anchor] if key=="note" else [anchor,anchor+Vector3(.92,0,-.38)]
        for center: Vector3 in anchors:
            if entrance._near(center)>=0:
                available = false
                return
            for v: Vector3 in [Vector3.ZERO,Vector3(.44,0,.35),Vector3(.44,0,-.35),Vector3(-.44,0,.35),Vector3(-.44,0,-.35)]:
                var p: Vector3 = to_global(center+v)
                var q := PhysicsRayQueryParameters3D.create(p+Vector3.UP*.041,p+Vector3.UP*1.85,1)
                var ray := PhysicsRayQueryParameters3D.create(p+Vector3.UP*.46,p-Vector3.UP*.038,1)
                var hit := space.intersect_ray(ray)
                if hit.is_empty() or absf(p.y-hit.position.y)>.014:
                    available = false
                    return
                if not space.intersect_ray(q).is_empty():
                    available = false
                    return
    ready_for_story = true

func _keep_space(host: Node3D, box: Vector3) -> StaticBody3D:
    var area := StaticBody3D.new()
    area.name = "ExhibitClearance"
    area.collision_layer = 0
    area.collision_mask = 0
    var shape := CollisionShape3D.new()
    var bbox := BoxShape3D.new()
    bbox.size = box
    shape.shape = bbox
    shape.position.y = box.y*.5
    area.add_child(shape)
    host.add_child(area)
    return area

func _board(root: Node3D,key: String,offset: Vector3) -> void:
    var board := Node3D.new()
    board.name = "PaperStand"
    board.position = offset
    root.add_child(board)
    var walnut := Color("815549")
    var ash := Color("ce9a71")
    var paper := Color("fcf2cf")
    var steel := Color("2f4c55")
    for x: float in [-.246,.246]:
        _piece(board,Vector3(x,.55,-.019),Vector3(.045,1.13,.046),walnut).rotation.z = -.14*signf(x)
        _piece(board,Vector3(x*1.28,.026,-.02),Vector3(.145,.04,.265),steel)
    _piece(board,Vector3(0,.59,-.096),Vector3(.039,1.17,.045),walnut).rotation.x = -.19
    _piece(board,Vector3(0,1.012,.043),Vector3(.622,.029,.092),ash)
    _piece(board,Vector3(0,1.218,.018),Vector3(.588,.412,.038),ash)
    _piece(board,Vector3(0,1.221,.043),Vector3(.545,.381,.014),paper,.81,.12)
    _piece(board,Vector3(-.199,1.411,.052),Vector3(.092,.029,.019),steel)
    _piece(board,Vector3(.199,1.411,.052),Vector3(.092,.029,.019),steel)
    stand_labels[key] = [_label(board,Vector3(0,1.342,.055),.00113,steel),_label(board,Vector3(0,1.101,.055),.00105,Color("834b40"))]
    var card := Node3D.new()
    card.name = "ResultPaper"
    board.add_child(card)
    pieces[key] = card
    var brass := Color("b87656")
    if key=="caption" or key=="note":
        var mark := Node3D.new()
        mark.name = "Chair"
        card.add_child(mark)
        for row: Array in [[-.068,1.225,.016,.119],[0.,1.204,.137,.014],[-.069,1.179,.012,.047],[.064,1.182,.012,.045]]:
            _piece(mark,Vector3(row[0],row[1],.06),Vector3(row[2],row[3],.005),steel)
        mark.visible = false
    if key=="margin" or key=="note":
        var mark := Node3D.new()
        mark.name = "PencilLine"
        card.add_child(mark)
        var prev := Vector2(-.17,1.227)
        for i in range(1,12):
            var t := float(i)/11.
            var next := Vector2(-.17+t*.284,1.227+sin(t*PI*1.3)*.031-t*.024)
            var cv := (prev+next)*.5
            _piece(mark,Vector3(cv.x,cv.y,.06),Vector3(prev.distance_to(next)+.001,.008,.005),steel).rotation.z = prev.angle_to_point(next)
            prev = next
        _piece(mark,Vector3(.153,1.220,.062),Vector3(.038,.007,.006),brass).rotation.z = .57
        mark.visible = false
    _keep_space(board,Vector3(.55,1.41,.20))

func _new_station(key: String) -> bool:
    var f := Node3D.new()
    f.name = "C01A_"+key
    f.position = AT[key]
    add_child(f)
    fixtures[key] = f
    if key=="note":
        _board(f,key,Vector3.ZERO)
        return true
    var factory := load(FACTORY) as Script
    if factory and factory.has_method("create_actor"):
        person = factory.call("create_actor",Data.CAST[key]) as Node3D
    if not is_instance_valid(person):
        f.queue_free()
        fixtures.erase(key)
        available = false
        return false
    f.add_child(person)
    person.set_meta("afterword_role",key)
    person.set_state("idle")
    # Keep the approach wide and the original pillars/stairs unmodified.
    var body := StaticBody3D.new()
    body.name = "ClassmateClearance"
    body.collision_layer = 0
    body.collision_mask = 0
    var capsule := CapsuleShape3D.new()
    capsule.radius = .27
    capsule.height = 1.61
    var col := CollisionShape3D.new()
    col.shape = capsule
    col.position.y = .805
    body.add_child(col)
    f.add_child(body)
    _board(f,key,Vector3(.92,0,-.38))
    return true

func _show_fixture(key: String,show: bool) -> void:
    if not fixtures.has(key):return
    var n: Node3D = fixtures[key]
    if n.visible==show:return
    n.visible = show
    n.process_mode = Node.PROCESS_MODE_PAUSABLE if show else Node.PROCESS_MODE_DISABLED
    if show:n.reset_physics_interpolation()
    for node in n.find_children("*","StaticBody3D",true,false):
        node.set_deferred("collision_layer",2 if show else 0)

func _refresh() -> void:
    var key := str(data.state.phase)+":"+str(data.state.route)+":"+str(fixtures.size())
    if key==signature:return
    signature = key
    for item: String in stand_labels:
        var labels: Array = stand_labels[item]
        labels[0].text = READ_TITLES[0]
        labels[1].text = READ_TITLES[5]
        var art: Node3D = pieces[item]
        var chair := art.get_node_or_null("Chair")
        var pencil := art.get_node_or_null("PencilLine")
        var c: bool = data.state.phase=="shown" and data.state.route=="caption"
        var m: bool = data.state.phase=="shown" and data.state.route=="margin"
        if chair:chair.visible = c
        if pencil:pencil.visible = m
        if c:
            labels[0].text = READ_TITLES[1]
            labels[1].text = READ_TITLES[3]
        if m:
            labels[0].text = READ_TITLES[2]
            labels[1].text = READ_TITLES[4]

func park() -> void:
    visible = false
    station = ""
    for key: String in fixtures:_show_fixture(key,false)

func place(local_player: Vector3, dusk: bool, can_stand: bool, talking: String, dt: float) -> void:
    station = ""
    if not dusk or not available:
        park()
        return
    mount_if_safe()
    if not ready_for_story: return
    visible = true
    var contact: String = data.chapter_station()
    # A save fault may pull the next cue, but never the portrait subject
    # from a currently open message. Dismissal then hides the stale role.
    if contact.is_empty() and talking in Data.ROUTES and fixtures.has(talking):contact = talking
    for key: String in ["note",contact]:
        if key.is_empty():continue
        var p: Vector3 = AT[key]
        var range_sq := local_player.distance_squared_to(p)
        if not fixtures.has(key) and range_sq < 17.*17. and range_sq > .79*.79:
            if not _new_station(key):park();return
            fixtures[key].visible = false
        _show_fixture(key,range_sq < 24.*24.)
        if can_stand and fixtures.has(key) and fixtures[key].visible and range_sq < REACH*REACH             and absf(local_player.y-p.y)<.36:
            station = key
        if key!="note" and is_instance_valid(person) and fixtures[key].visible and talking.is_empty():
            var delta := local_player-p
            var angle := atan2(-delta.x,-delta.z) if delta.length_squared()<9. else PI
            person.rotation.y = lerp_angle(person.rotation.y,angle,1.-exp(-4.8*dt))
    if contact.is_empty():
        for key: String in Data.ROUTES:_show_fixture(key,false)
    _refresh()

func begin_talk(which: String, local_player: Vector3) -> void:
    if which=="note" or not is_instance_valid(person):return
    person.set_state("listen")
    var facing: Vector3 = local_player-AT[which]
    person.rotation.y = atan2(-facing.x,-facing.z)
