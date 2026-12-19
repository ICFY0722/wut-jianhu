extends Node
## Optional node in main.tscn. No autoload, input map edits or building edits.
## The South Library already exists in the connected Jianhu + Nanhu scene.
const Book := preload("res://story_c01/chronicle.gd")
const Crossing := preload("res://story_c01/threshold.gd")
const Sheet := preload("res://story_c01/panel.gd")
const Proxy := preload("res://story_c01/standin.gd")
const Appendix := preload("res://story_c01/afterword.gd")
const CAST_PATH := "res://cast/campus_actor.gd"
const SPOT := Vector3(2.38,5.425,31.15)
const RANGE := 2.86
var game
var player
var entrance
var guide
var hub
var book
var crossing := Crossing.new()
var sheet
var nearby := false
var actor: Node3D
var uses_cast := false
var anchor: Node3D
var shot: Camera3D
var active := false
var last_mouse := Input.MOUSE_MODE_VISIBLE
var pose := ""
var hold := 0.
var return_hint := 0.
var can_talk := false
var loaded := false
var failure := false
var afterword: Appendix
var side_talk := ""
var allow_afterword := not OS.get_cmdline_user_args().has("--no-afterword")

func _ready() -> void:
    process_mode = Node.PROCESS_MODE_ALWAYS
    set_process_input(false)
    set_physics_process(false)
    set_process(false)
    _mount.call_deferred()

func _mount() -> void:
    game = get_parent()
    if not is_inside_tree() or not game or game.testing or OS.get_cmdline_user_args().has("--no-story"): return
    entrance = game.campus.get_node_or_null("LibraryEntrance")
    if not is_instance_valid(entrance) or not entrance.active or entrance.panes.size() != 4: return
    if absf(entrance.DECK-SPOT.y) > .02 or absf(entrance.LIP-36.704) > .01: return
    player = game.player
    guide = game.guide
    hub = get_node_or_null("/root/WutCampusHub")
    # InputEvent is delivered in reverse tree order: keep F / Esc modal ahead
    # of the normal guide. Only F, if actually available, is taken while idle.
    game.move_child(self,-1)
    var layer := CanvasLayer.new()
    layer.layer = 12
    layer.name = "EveningSketch"
    add_child(layer)
    sheet = Sheet.new()
    layer.add_child(sheet)
    sheet.reply.connect(_reply)
    sheet.dismiss.connect(_close)
    sheet.approach.connect(_open)
    # Avoid an extra camera/render pass outside dialogue: the camera exists
    # only as an inactive sibling until the player voluntarily starts talking.
    shot = Camera3D.new()
    shot.name = "MarginPortrait"
    shot.near = .06
    shot.far = 180.
    shot.fov = 47.
    shot.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
    add_child(shot)
    shot.current = false
    anchor = Node3D.new()
    anchor.name = "LibrarySketch"
    add_child(anchor)
    anchor.global_transform = entrance.global_transform * Transform3D(Basis.IDENTITY,SPOT)
    anchor.visible = false
    set_physics_process(true)
    set_process_input(true)
    set_process(true)
    loaded = true

func _make_actor() -> void:
    if ResourceLoader.exists(CAST_PATH):
        var factory := load(CAST_PATH) as Script
        if factory and factory.has_method("create_actor"):
            actor = factory.call("create_actor",Book.ACTOR_ID) as Node3D
    uses_cast = is_instance_valid(actor)
    if not uses_cast: actor = Proxy.new()
    anchor.add_child(actor)
    actor.set_meta("encounter_id",Book.ACTOR_ID)
    var body := StaticBody3D.new()
    body.name = "KeepSpace"
    body.collision_layer = 2 # Same as rail limits: player only; not camera.
    body.collision_mask = 0
    var capsule := CapsuleShape3D.new()
    capsule.height = 1.59
    capsule.radius = .26
    var collider := CollisionShape3D.new()
    collider.shape = capsule
    collider.position.y = .80
    body.add_child(collider)
    anchor.add_child(body)
    _set_pose("sketch")

func _show_actor(value: bool) -> void:
    if anchor.visible == value: return
    if value and not is_instance_valid(actor): _make_actor()
    anchor.visible = value
    anchor.process_mode = Node.PROCESS_MODE_PAUSABLE if value else Node.PROCESS_MODE_DISABLED
    anchor.get_node("KeepSpace").collision_layer = 2 if value else 0
    if value:
        anchor.reset_physics_interpolation()
    else:
        nearby = false
        crossing.reset()
        if active: _close()

func _set_pose(value: String) -> void:
    if not is_instance_valid(actor) or pose == value: return
    pose = value
    if actor.has_method("set_state"): actor.call("set_state",value)

func _busy() -> bool:
    return (hub and hub.busy) or get_tree().paused or get_tree().current_scene != game \
        or guide.page != guide.WALK or guide.capturing or not guide.visible \
        or player.postcard or player.close_up

func _physics_process(delta: float) -> void:
    var pos: Vector3 = entrance.to_local(player.global_position)
    var d2 := pos.distance_squared_to(SPOT)
    var dusk: bool = game.lighting.period == Book.DUSK
    var present := dusk and d2 < 34.*34. and (anchor.visible or d2 > .69*.69)
    _show_actor(present)
    if not present:
        if is_instance_valid(afterword): afterword.park()
        return
    if not book: book = Book.new()
    if allow_afterword and book.state.phase=="kept" and not book.unavailable:
        if not is_instance_valid(afterword):
            afterword = Appendix.new()
            add_child(afterword)
            afterword.begin(entrance,book.state)
        afterword.place(pos,dusk,player.is_on_floor(),side_talk,delta)
    if _busy():
        crossing.reset()
        return
    # Body faces the hall while sketching. After an approach she turns to
    # the speaker instead. No adjustment of the player or existing camera.
    var facing := Vector3(0.,0.,-1.)
    nearby = d2 < RANGE*RANGE and absf(pos.y-SPOT.y)<.48 and player.is_on_floor()
    if nearby:
        facing = pos-SPOT
        facing.y = 0.
        facing = facing.normalized()
    if not active:
        actor.rotation.y = lerp_angle(actor.rotation.y,atan2(-facing.x,-facing.z),1.-exp(-5.*delta))
    if book.state.phase == "walk" and not active:
        var crossed := crossing.sample(pos,player.is_on_floor(),entrance.progress[1],entrance.LIP,entrance.DECK)
        if crossed:
            if not book.finish_walk():
                failure = true
            else:
                _set_pose("nod")
                hold = 1.
                return_hint = 4.8
    elif active:
        crossing.reset()

func _process(dt: float) -> void:
    if not anchor.visible or _busy():
        can_talk = false
        if active: _close()
        if sheet.cue.visible: sheet.set_cue("",false)
        return
    if active: return
    hold = maxf(0.,hold-dt)
    return_hint = maxf(0.,return_hint-dt)
    if hold <= 0.: _set_pose("sketch")
    var side_near: bool = is_instance_valid(afterword) and not afterword.station.is_empty()
    can_talk = (nearby or side_near) and player.control_enabled and guide.show_hud and player.camera.current
    if not guide.show_hud or not player.camera.current or not player.control_enabled:
        sheet.set_cue("",false)
    elif can_talk:
        sheet.set_cue("F    "+(book.prompt() if nearby else afterword.data.prompt(afterword.station)),true,not nearby)
    elif return_hint > 0. and book and book.state.phase == "tonight":
        sheet.set_cue("许渺画好了  ·  回到南门内侧找她",false)
    elif book and book.state.phase == "walk" and not book.unavailable:
        var p: Vector3 = entrance.to_local(player.global_position)
        if p.distance_squared_to(SPOT) > 13.*13.:
            sheet.set_cue("",false)
        else:
            sheet.set_cue("从南门回到许渺身边" if crossing.leg >= 2 else "走出南门再回来  ·  E 开门",false)
    else:
        sheet.set_cue("",false)

func _compose_at(feet: Vector3, has_face: bool) -> void:
    var me: Vector3 = player.global_position
    var front := me-feet
    front.y = 0.
    if front.length() < .34: return
    front = front.normalized()
    var side := front.cross(Vector3.UP)
    var point := feet + Vector3.UP*(1.20 if has_face else .94)
    if get_viewport().get_visible_rect().size.y < 500.: point.y -= .23
    # Keep the original medium shot. At arm's length step the lens wider
    # on a constant-radius arc, instead of falling back behind the player.
    # First retain either clear shoulder; only widen when both are blocked.
    var world: PhysicsDirectSpaceState3D = player.get_world_3d().direct_space_state
    var face := feet + Vector3.UP*(1.47 if has_face else 1.115)
    for arm: Vector2 in [Vector2(1.54,.81),Vector2(1.54,-.81),Vector2(1.294,1.164),
            Vector2(1.294,-1.164),Vector2(1.04,1.40),Vector2(1.04,-1.40)]:
        var eye := feet + (arm.x*front+arm.y*side) + Vector3.UP*(1.46 if has_face else 1.18)
        var ray := PhysicsRayQueryParameters3D.create(eye,point,1)
        if not world.intersect_ray(ray).is_empty(): continue
        # Avoid a cut through the player if the approach hugs the NPC.
        if Geometry3D.get_closest_point_to_segment(Vector3(me.x,point.y,me.z), Vector3(eye.x,point.y,eye.z), point).distance_to(Vector3(me.x,point.y,me.z)) < .33: continue
        # At the capsule boundary the central ray can miss a covered cheek.
        # Check both the hall and the actual player, only when starting a talk.
        var right := Vector3.UP.cross(eye-face).normalized()
        var clear := true
        for x: float in [-.085,0.,.085]:
            for y: float in [-.055,0.,.055]:
                var tip := face + x*right + y*Vector3.UP
                if not world.intersect_ray(PhysicsRayQueryParameters3D.create(eye,tip,1|4)).is_empty():
                    clear = false
                    break
            if not clear: break
        if not clear: continue
        shot.global_position = eye
        shot.look_at(point)
        shot.reset_physics_interpolation()
        shot.make_current()
        return

func _open() -> void:
    if active or not can_talk or _busy() or not player.control_enabled or not player.camera.current: return
    if game.lighting.period != Book.DUSK or not guide.show_hud or not player.is_on_floor(): return
    var focus: Node3D = anchor
    var side := ""
    var range_for_focus := RANGE
    if not nearby:
        if not is_instance_valid(afterword) or afterword.station.is_empty():return
        side = afterword.station
        focus = afterword.fixtures.get(side)
        range_for_focus = Appendix.REACH
        if not is_instance_valid(focus) or not focus.is_visible_in_tree():return
    if focus.global_position.distance_squared_to(player.global_position) > range_for_focus*range_for_focus: return
    active = true
    side_talk = side
    return_hint = 0.
    last_mouse = Input.mouse_mode
    player.control_enabled = false
    Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
    sheet.set_cue("",false)
    if not side_talk.is_empty():
        sheet.open(afterword.data.page(side_talk))
        afterword.begin_talk(side_talk,entrance.to_local(player.global_position))
        _compose_at(focus.global_position,side_talk!="note")
        return
    if book.unavailable or failure: _fault()
    else: sheet.open(book.page())
    _set_pose("listen")
    var to_player: Vector3 = player.global_position - anchor.global_position
    actor.global_rotation.y = atan2(-to_player.x,-to_player.z)
    _compose_at(anchor.global_position,uses_cast)

func _fault() -> void:
    failure = true
    sheet.open({"title":"书签","label":Book.EPISODE,"day":book.day(),"choice":"","ending":"",
        "feeling":"暂不可用","phase":"fault","buttons":["收起"],"body":"支线存档暂时无法读写，未用新进度覆盖。请检查后重新进入校区。"})

func _close() -> void:
    if not active: return
    active = false
    if not side_talk.is_empty() and is_instance_valid(afterword) and is_instance_valid(afterword.person):
        afterword.person.set_state("idle")
    side_talk = ""
    if is_instance_valid(sheet): sheet.close()
    if not is_instance_valid(player): return
    player.control_enabled = not player.postcard
    if is_instance_valid(shot) and shot.current and player.camera.is_inside_tree(): player.camera.make_current()
    if is_instance_valid(guide) and guide.page == guide.WALK and not get_tree().paused:
        Input.mouse_mode = last_mouse
    if hold <= 0.: _set_pose("sketch")

func _reply(i: int) -> void:
    if not active or _busy() or i < 0 or i >= sheet.buttons_count: return
    if not side_talk.is_empty():
        var result: String = afterword.data.reply(side_talk,i)
        if result=="close":
            _close()
            return
        if result=="fault":
            afterword.data.unavailable = true
        elif side_talk!="note" and is_instance_valid(afterword.person):
            afterword.person.set_state("nod")
        sheet.open(afterword.data.page(side_talk))
        return
    if failure or book.unavailable:
        _close()
        return
    match book.state.phase:
        "meet":
            if not book.choose(Book.ROUTES[i]): _fault(); return
        "tonight":
            if i == 1 and not book.wait_one_evening(): _fault(); return
            _close()
            return
        "tomorrow":
            if not book.keep(Book.ENDINGS[book.state.choice][i]): _fault(); return
        _:
            _close()
            return
    _set_pose("nod")
    hold = .78
    sheet.open(book.page())

func _input(event: InputEvent) -> void:
    if not loaded or (not active and not can_talk): return
    if _busy():
        if active: _close()
        return
    # Process the original gesture once, never the platform-generated second
    # copy. The real mouse and the original touchscreen still both work.
    if event.device == InputEvent.DEVICE_ID_EMULATION and (event is InputEventScreenTouch or event is InputEventMouseButton):
        if active or (sheet.cue.visible and sheet.cue.get_global_rect().has_point(event.position)):
            get_viewport().set_input_as_handled()
        return
    if event is InputEventScreenTouch:
        if not event.pressed or event.index != 0: return
        if not active:
            if sheet.cue.visible and sheet.cue.get_global_rect().has_point(event.position):
                get_viewport().set_input_as_handled()
                _open()
        else:
            get_viewport().set_input_as_handled()
            if sheet.closer.get_global_rect().has_point(event.position):
                _close()
            else:
                for i in sheet.buttons_count:
                    if sheet.actions[i].get_global_rect().has_point(event.position):
                        _reply(i)
                        break
        return
    if active and event is InputEventMouseButton and event.double_click:
        get_viewport().set_input_as_handled()
        return
    if not event is InputEventKey: return
    var key: int = event.physical_keycode if event.physical_keycode else event.keycode
    if not active:
        if key == KEY_F and event.pressed and not event.echo and not event.alt_pressed and not event.is_command_or_control_pressed():
            _open()
            if active: get_viewport().set_input_as_handled()
        return
    if key == KEY_F2:
        _close()
        return
    if not event.pressed: return
    get_viewport().set_input_as_handled()
    if event.echo or event.alt_pressed or event.is_command_or_control_pressed(): return
    match key:
        KEY_ESCAPE: _close()
        KEY_RIGHT, KEY_DOWN: sheet.move_selection(1)
        KEY_LEFT, KEY_UP: sheet.move_selection(-1)
        KEY_TAB: sheet.move_selection(-1 if event.shift_pressed else 1)
        KEY_ENTER, KEY_KP_ENTER: _reply(sheet.selected)
        KEY_1, KEY_2, KEY_3: _reply(key-KEY_1)
        KEY_KP_1, KEY_KP_2, KEY_KP_3: _reply(key-KEY_KP_1)

func _exit_tree() -> void:
    if active: _close()

