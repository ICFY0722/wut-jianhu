extends CharacterBody3D
## Player ground origin is at the soles. Facing follows the intent, not the camera.
signal footstep(speed: float)
signal landed
const WALK := 2.55  # Hub18 pacing for --legacy-gait only.
const NATURAL_WALK := 1.56
const RUN := 6.05
const GRAVITY := 19.8
const JUMP := 6.45
const CAMERA_MASK := 1
const START := Vector3(0.0, 0.19, 61.7)
var yaw := 0.0
var pitch := -0.04
var sensitivity := 0.0026
var radius := 4.85
var arm := 4.85
var jump_queued := 0.0
var grace := 0.0
var step_m := 0.0
var moving_speed := 0.0
var camera := Camera3D.new()
var visual := preload("res://scripts/pose.gd").new()
var control_enabled := true
var test_mode := false
var camera_shape := SphereShape3D.new()
var focus_height := 1.96
var last_floor := false
var was_airborne := false
var look_distance := 0.0
var close_up := false
var postcard := false
const PHOTO_ORIGIN:=Vector3(-540.85,1.65,471.14)
const PHOTO_ANGLES:=Vector3(.368,-1.038,-.009)
const PHOTO_FOV:=51.8
const PHOTO_RATIO:=1280./1857.
var previous_view := Vector3(0.,-.04,4.85)

func _ready() -> void:
    name = "Explorer"
    collision_layer = 4
    collision_mask = 3
    floor_snap_length = 0.26
    floor_max_angle = deg_to_rad(48)
    floor_constant_speed = true
    var body := CollisionShape3D.new()
    var shape := CapsuleShape3D.new()
    shape.radius = 0.285
    shape.height = 1.75
    body.shape = shape
    body.position.y = 0.875
    add_child(body)
    add_child(visual)
    visual.name = "Student"
    visual.position.y = 0.002
    camera.name = "WalkCamera"
    camera.near = 0.055
    camera.far = 650.0
    camera.fov = 53.0
    add_child(camera)
    camera.top_level = true
    camera.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
    camera.current = true
    camera_shape.radius = 0.2
    _bind_inputs()
    respawn()

func _bind_inputs() -> void:
    for pair in [["go_left", KEY_A], ["go_right", KEY_D], ["go_up", KEY_W],
                 ["go_down", KEY_S], ["sprint", KEY_SHIFT], ["hop", KEY_SPACE]]:
        if not InputMap.has_action(pair[0]):
            InputMap.add_action(pair[0])
            var key := InputEventKey.new()
            key.physical_keycode = pair[1]
            if test_mode: key.device = 17
            InputMap.action_add_event(pair[0], key)

func set_close_up(enabled: bool) -> void:
    if close_up == enabled: return
    close_up=enabled
    if enabled:
        previous_view=Vector3(yaw,pitch,radius)
        yaw=wrapf(visual.rotation.y,-PI,PI)
        pitch=-.04
        radius=1.15
        camera.fov=35.
    else:
        yaw=previous_view.x
        pitch=previous_view.y
        radius=previous_view.z
        camera.fov=53.
    arm=radius

var passage_outline:=PackedVector2Array()
func in_link()->bool:
    if position.x> -206. or position.z>373. or position.x< -603.:return false
    return Geometry2D.is_point_in_polygon(Vector2(position.x,position.z),passage_outline)

func in_park()->bool:
    return ((position.x< -386. and position.z>310.) or (position.x< -650. and position.z>110.)) and not in_link()

func set_postcard(on:bool)->void:
    if on==postcard:return
    set_close_up(false)
    postcard=on
    control_enabled=not on
    visual.visible=not on
    jump_queued=0.
    camera.fov=PHOTO_FOV if on else 53.
    if on:
        camera.global_position=PHOTO_ORIGIN
        camera.rotation=PHOTO_ANGLES
        velocity=Vector3.ZERO
    camera.reset_physics_interpolation()

func postcard_image(im:Image)->Image:
    var width:=mini(im.get_width(),roundi(im.get_height()*PHOTO_RATIO))
    return im.get_region(Rect2i((im.get_width()-width)>>1,0,width,im.get_height()))

func respawn(at := START, heading := 0.0, tilt := -0.04) -> void:
    set_postcard(false)
    set_close_up(false)
    global_position = at
    velocity = Vector3.ZERO
    yaw = heading
    pitch = tilt
    grace = 0.0
    jump_queued = 0.0
    moving_speed = 0.0
    step_m = 0.0
    was_airborne = false
    last_floor = false
    visual.rotation.y = yaw + PI
    arm = radius
    reset_physics_interpolation()

func _unhandled_input(event: InputEvent) -> void:
    if not control_enabled or (not test_mode and Input.mouse_mode != Input.MOUSE_MODE_CAPTURED):
        return
    if test_mode and event.device != 17:
        return
    if event is InputEventMouseMotion:
        var offset: Vector2 = event.screen_relative * sensitivity * (.64 if close_up else 1.)
        yaw = wrapf(yaw - offset.x, -PI, PI)
        pitch = clampf(pitch - offset.y, -.78 if close_up else -1.11, .50 if close_up else 1.21)
        look_distance += offset.length()
    if event is InputEventMouseButton and event.pressed:
        if event.button_index == MOUSE_BUTTON_WHEEL_UP:
            radius = maxf(.9,radius-.11) if close_up else maxf(2.15, radius - 0.38)
        if event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
            radius = minf(3.6,radius+.15) if close_up else minf(7.6, radius + 0.38)
    if event.is_action_pressed("hop"):
        jump_queued = 0.135

func _physics_process(delta: float) -> void:
    if not control_enabled:
        return
    if global_position.y < -8.0 or (global_position.y < -3.0 and not in_link()):
        respawn()
    var stick := Input.get_vector("go_left", "go_right", "go_up", "go_down")
    if close_up and (not stick.is_zero_approx() or jump_queued>0.0):
        set_close_up(false)
    var intent := Vector3(stick.x,0,stick.y).rotated(Vector3.UP,yaw)
    var speed := RUN if Input.is_action_pressed("sprint") else WALK
    if not visual.legacy_gait and not Input.is_action_pressed("sprint"):
        speed = NATURAL_WALK
    var grounded := is_on_floor()
    if grounded:
        grace = 0.105
        velocity.y = -0.12
    else:
        grace = maxf(0.0,grace - delta)
        velocity.y = maxf(-42.0,velocity.y - GRAVITY * delta)
    if Input.is_action_just_pressed("hop"):
        jump_queued = 0.135
    if jump_queued > 0.0 and grace > 0.0:
        velocity.y = JUMP
        jump_queued = 0.0
        grace = 0.0
    jump_queued = maxf(0.0, jump_queued - delta)
    var v := Vector3(velocity.x,0,velocity.z)
    var accel := 24.0 if grounded else 8.2
    if grounded and stick.is_zero_approx():
        accel = 32.0
    if not visual.legacy_gait and grounded and speed == NATURAL_WALK:
        # Softer weight pickup; braking from sprint still needs full authority.
        if v.length() <= NATURAL_WALK + .01:
            accel = 11.3 if stick.is_zero_approx() else 9.6
    v = v.move_toward(intent * speed, accel * delta)
    velocity.x = v.x
    velocity.z = v.z
    if not stick.is_zero_approx():
        var target_yaw := atan2(intent.x,intent.z)
        if visual.legacy_gait:
            visual.rotation.y = lerp_angle(visual.rotation.y, target_yaw, 1.0-exp(-16.0*delta))
        else:
            var eased := lerp_angle(visual.rotation.y, target_yaw, 1.0-exp(-13.0*delta))
            var pivot := lerpf(7.1, 10., smoothstep(NATURAL_WALK, RUN, v.length()))
            visual.rotation.y = rotate_toward(visual.rotation.y, eased, pivot * delta)
    var prev := global_position
    move_and_slide()
    var displacement := Vector2(position.x-prev.x,position.z-prev.z).length()
    moving_speed = displacement / delta
    if is_on_floor():
        if was_airborne and not last_floor:
            landed.emit()
        was_airborne = false
        if visual.legacy_gait:
            step_m += displacement
            if step_m > lerpf(0.77, 1.43, clampf((moving_speed-WALK)/(RUN-WALK),0,1)):
                footstep.emit(moving_speed)
                step_m = 0.0
    elif velocity.y < -1.8:
        was_airborne = true
    last_floor = is_on_floor()
    if not visual.legacy_gait:
        visual.track_ground(global_position - prev)
    visual.update_pose(delta,moving_speed,last_floor,velocity.y)
    if not visual.legacy_gait and visual.touchdown:
        footstep.emit(moving_speed)

func _process(delta: float) -> void:
    if not control_enabled:
        return
    var near_height := lerpf(1.048, focus_height, smoothstep(2.15,4.85,radius))
    if close_up:
        near_height=lerpf(1.554,1.006,smoothstep(1.15,3.18,radius))
    var target := get_global_transform_interpolated().origin + Vector3.UP * near_height
    # Keep the horizon stable over the low rounded speed humps while retaining
    # the real elevation change at the character's feet and on the stairs.
    if is_on_floor() and (position.z>69.8 or position.x< -386.) and absf(position.y)<.08:
        target.y=near_height
    var axes := Basis.from_euler(Vector3(pitch,yaw,0))
    # Swept volume protects near corners as well as the central viewing ray.
    var query := PhysicsShapeQueryParameters3D.new()
    query.shape = camera_shape
    query.collision_mask = CAMERA_MASK
    query.transform = Transform3D(Basis.IDENTITY,target)
    query.motion = axes.z * radius
    query.margin = 0.025
    var hit := get_world_3d().direct_space_state.cast_motion(query)
    var limit := maxf(0.09, radius * hit[0] - 0.045)
    arm = minf(limit, lerpf(arm, limit, 1.0-exp(-9.0*delta)))
    visual.visible = arm > 0.68
    camera.global_transform = Transform3D(axes, target + axes.z * arm)
    var target_fov := 35.0 if close_up else 53.0 + clampf((moving_speed-WALK)/(RUN-WALK),0,1) * 3.0
    camera.fov = lerpf(camera.fov, target_fov, 1.0-exp(-4.0*delta))
