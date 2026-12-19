extends Node3D
## Procedural two-link gait. Foot targets advance in metres, independent of render FPS.
const SOURCE := preload("res://art/player/tide.glb")
const L1 := 0.417156
const L2 := 0.390653
const MATERIALS := {"skin":1, "face":1,"shine":2,"eyes":2,"hair":3,"lace":4,"complexion":5,"silk":6}
var skeleton: Skeleton3D
var bones := {}
var clock := 0.0
var cycle := 0.0
var weight := 0.0
var run := 0.0
var air := 0.0
var lean := 0.0
var landing := 0.0
var prev_fall := false
var yaw_prev := 0.0
var turn := 0.0
var swing := 0.0
var swing_speed := 0.0
var last_velocity := 0.0

# J08 | Small middle-tail yaw carry after steering from ordinary steady walk.
# Root yaw/input, tail base, local fin spring, and locomotion stay unchanged.
var _tail_walk_calm := 0.
var _tail_walk_turn_time := 0.
var _tail_steer_carry := 0.

# J07 | Re-shape only the brief over-fast elbow fold after settled walk
# acceleration. Store the applied pose separately so shoulder, original
# forearm dynamics, wrist local angle, skin weights and stride stay exact.
var _elbow_cruise_age := 0.
var _elbow_accel_age := 1.
var _elbow_accel_weight := 0.
var _elbow_last_pitches := Vector2.ZERO
var _elbow_flex_reserve := Vector2.ZERO
var eyelash: ShaderMaterial

# One instance per joint, in local radians. Integrate the damped second-order
# response exactly over a tick, driving it with the midpoint of successive
# targets. No frame-dependent Verlet damping or state shared by avatars.
class Follow:
    var angle := Vector3.ZERO
    var rate := Vector3.ZERO
    var previous := Vector3.ZERO
    var started := false

    func advance(goal: Vector3, omega: float, damping: float, dt: float) -> Vector3:
        if not started or dt > .2:
            angle = goal
            rate = Vector3.ZERO
            previous = goal
            started = true
            return goal
        var target := (previous + goal) * .5
        previous = goal
        var offset := angle - target
        if damping == 1.:
            # Repeated root of the damped oscillator. The existing underdamped
            # branch remains exact for --hub22-pose and --legacy-gait.
            var carry := rate + offset * omega
            var fade := exp(-omega * dt)
            angle = target + (offset + carry * dt) * fade
            rate = (rate - omega * carry * dt) * fade
            return angle
        var drag := omega * damping
        var w := sqrt(omega * omega - drag * drag)
        var decay := exp(-drag * dt)
        var c := cos(w * dt) * decay
        var s := sin(w * dt) * decay / w
        angle = target + offset * c + (rate + offset * drag) * s
        rate = rate * c - (offset * (omega * omega) + rate * drag) * s
        return angle

var shoulders := [Follow.new(), Follow.new()]
var elbows := [Follow.new(), Follow.new()]
var wrists := [Follow.new(), Follow.new()]
var tail_root := Follow.new()
var tail_mid := Follow.new()
var tail_fin := Follow.new()
var prior_speed := 0.
var push := 0.

# A single small skin under the original 38-bone rig. Neither the body
# mesh nor the wrist transforms need to be duplicated for hand poses.
var _hand_skin: MeshInstance3D
var _soft := PackedInt32Array()
var _carry := PackedInt32Array()
var _grip := Vector2(.06, .06)

func _ready() -> void:
    var obj := SOURCE.instantiate()
    add_child(obj)
    skeleton = obj.find_children("*","Skeleton3D")[0]
    for i in skeleton.get_bone_count():
        bones[skeleton.get_bone_name(i)] = i
    for m: MeshInstance3D in obj.find_children("*","MeshInstance3D"):
        if m.get_blend_shape_count() == 4 and m.find_blend_shape_by_name(&"HandSoftL") >= 0:
            _hand_skin = m
            for suffix in ["R", "L"]:
                _soft.append(m.find_blend_shape_by_name("HandSoft" + suffix))
                _carry.append(m.find_blend_shape_by_name("HandCarry" + suffix))
        for i in m.mesh.get_surface_count():
            var key := m.mesh.surface_get_material(i).resource_name
            var mat := ShaderMaterial.new()
            mat.shader = preload("res://shaders/lin.gdshader")
            if key == "iris":
                mat.shader = preload("res://shaders/iris.gdshader")
            elif key == "closed":
                mat.shader = preload("res://shaders/blink.gdshader")
                eyelash=mat
            else:
                mat.set_shader_parameter("kind",MATERIALS.get(key,0))
            if key in ["cloth","hair","skin","face"]:
                var ink := ShaderMaterial.new()
                ink.shader = preload("res://shaders/ink.gdshader")
                ink.set_shader_parameter("width",.00165 if key!="face" else .0011)
                mat.next_pass = ink
            m.set_surface_override_material(i,mat)
    yaw_prev = rotation.y

func pose(key: String, x := 0.0, y := 0.0, z := 0.0) -> void:
    skeleton.set_bone_pose_rotation(bones[key],Quaternion.from_euler(Vector3(x,y,z)))

# E01. Locomotion is measured in metres per complete L + R cycle.
# --legacy-gait leaves the H01 body animation and Hub18 pacing intact.
var legacy_gait := OS.get_cmdline_user_args().has("--legacy-gait")
# A/B keeps the same default movement/foot solver. This flag only selects the
# previous upper body pose; --legacy-gait retains the separate old full gait.
var hub22_pose := OS.get_cmdline_user_args().has("--hub22-pose")
var _counter := Follow.new()
var _trail_load := Vector2.ZERO
var touchdown := false
var _stride := 1.50
var _stance := .55
var _span := .4125
var _heel := -.22
var _toe := .68
var _hip_basis := Basis.IDENTITY
var _hip_yaw := 0.
var _hip_roll := 0.
var _engage := 0.
var _pace := 1.
var _hip_height := .94054
var _vertical_rate := 0.
var _air_curve := 0.
var _landing_clock := 1.

# A short-lived contact in avatar coordinates. Update the anchor with the
# measured post-collision displacement. It is never a second physics body.
class Sole:
    var planted := false
    var flat := Vector3.ZERO
    var drift := Vector3.ZERO
    var yaw := 0.
    var release := Vector3.ZERO
    var release_yaw := 0.
    var last := Vector4.ZERO
    var park := Vector4.ZERO
    var park_yaw := 0.
    var delayed := false
    var pivot_load := 0.
    var swing_load := 0.
    var j14_excess := 0.
    var j14_debt := 0.
    var j14_visible := 0.
    var j14_exit := 0.
    var j14_exit_age := 0.

# J14 candidate: the initial stationary contact can briefly trail the
# authored widening stride. It is a visual correction, not a new plant.
var _j14_window := 0.
var _j14_side := 0.
var _j14_ok := false
var _j14_held := false

var _shoe_l := Sole.new()
var _shoe_r := Sole.new()
var _turn_delta := 0.
var _ground_delta := Vector3.ZERO
var _measured := false
var _park_age := 1.
var _moving := false
var _stride_speed := 0.
var _turn_load := 0.
var _lead_foot := 0.
var _current_grade := 0.
var _step_rise := 0.
var _last_stance_l := Vector4.ZERO
var _last_stance_r := Vector4.ZERO
var _preserve_hub23_plants := OS.get_cmdline_user_args().has("--hub23-plant")

# J03: settle vertically on a measured flat stop. The original IK contacts,
# pose timing and game movement remain authoritative.
var _hub28_brake := OS.get_cmdline_user_args().has("--hub28-brake")
var _braking := false
var _uncoil_rate := 0.
var _uncoil_time := 1.

# T04 is strictly opt-in by an art-aware entrance. No floor/player transform
# writes, and the P03 names, contacts, cadence and step signal stay authoritative.
var stair_art: Callable
var stair_scope: Callable
var _tread_l := 0.
var _tread_r := 0.
var _raw_sole_l := Vector3.INF
var _raw_sole_r := Vector3.INF
var _stairs_off := OS.get_cmdline_user_args().has("--hub26-steps")
const SOLE_CHECKS := [
    Vector3(0.,-.109,-.059),Vector3(0.,-.109,.103),Vector3(0.,-.102,.126),
    Vector3(-.034,-.108,.056),Vector3(.034,-.108,.056),
    Vector3(-.031,-.107,-.037),Vector3(.031,-.107,-.037),
    Vector3(-.030,-.106,.094),Vector3(.030,-.106,.094),Vector3(0.,-.109,.033),
]

func accepts_tread_provider() -> bool:
    return not legacy_gait and not _stairs_off

func set_tread_provider(region: Callable, visible_surface: Callable) -> void:
    if not accepts_tread_provider():
        return
    stair_scope = region
    stair_art = visible_surface

func _stair_goal(key: String, phase: float, dt: float) -> float:
    var world := skeleton.global_transform * skeleton.get_bone_global_pose(bones["Foot" + key])
    var gap := INF
    var reach := 0.
    var raw := world.origin
    var prev := _raw_sole_l if key == "L" else _raw_sole_r
    if key == "L": _raw_sole_l = raw
    else: _raw_sole_r = raw
    var delta := raw - prev if prev.is_finite() else Vector3.ZERO
    delta.y = 0.
    var foot_v := delta.limit_length(7.1 * dt) / maxf(.001, dt)
    var leading := phase > _stance or phase < _stance * .12
    # Compare the outsole to visible triangles, not to the existing proxy ramp.
    # The second sample sees a rising edge just before the sole reaches it;
    # taper rather than pinning a shoe through a whole stride.
    for offset: Vector3 in SOLE_CHECKS:
        var p := world * offset
        var height: float = stair_art.call(p)
        if is_finite(height):
            gap = minf(gap, p.y - height)
        if leading and _moving and foot_v.length_squared() > .18:
            var front: float = stair_art.call(p + .049 * foot_v)
            if is_finite(front):
                reach = maxf(reach, (front - p.y - .025) * .54)
    if not is_finite(gap):
        return 0.
    if gap < -.001 or reach > .002:
        return minf(.174, maxf(reach,maxf(0., .004 - gap)))
    if (phase < _stance * .92 or _park_age > .39 and not _moving) and gap > .015:
        # The loaded foot can settle onto a lower tread. Preserve toe/heel
        # roll and do not lower an intended swing through a riser.
        var hip_world := skeleton.global_transform * skeleton.get_bone_global_pose(bones["Leg" + key])
        var unused := 1. - smoothstep(.702, .782, world.origin.distance_to(hip_world.origin))
        return maxf(-.061, (.012 - gap) * .73) * unused
    return 0.

func _stairs(left: Vector4, right: Vector4, hip: Vector3, rise: float, dt: float, baseline: Vector2) -> Vector2:
    if _stairs_off or not stair_scope.is_valid() or not stair_art.is_valid() or air > .42 or not is_inside_tree():
        _tread_l = 0.
        _tread_r = 0.
        _raw_sole_l = Vector3.INF
        _raw_sole_r = Vector3.INF
        return baseline
    var proximity: float = stair_scope.call(global_position) * (1. - smoothstep(.025, .42, air))
    if proximity < .0001:
        _tread_l = 0.
        _tread_r = 0.
        _raw_sole_l = Vector3.INF
        _raw_sole_r = Vector3.INF
        return baseline
    # Let the park/replant finish before settling into two firm contacts.
    # The underlying P03 park pose holds one foot for a beat: continuing
    # to force that ankle upward through the release looks like a kick.
    var load := smoothstep(.26, .86, _stride_speed) if _moving else smoothstep(.37, .58, _park_age)
    var steer := 1. - .55 * smoothstep(3.2, 8.8, absf(_turn_delta) / maxf(.001, dt))
    var gain := proximity * load * steer
    var l := _stair_goal("L", cycle, dt) * gain
    var r := _stair_goal("R", fposmod(cycle + .5, 1.), dt) * gain
    var raise := lerpf(1.52, 2.35, run) * dt
    var settle := lerpf(1.09, 1.54, run) * dt
    _tread_l += clampf((l - _tread_l) * (1. - exp(-31. * dt)), -settle, raise)
    _tread_r += clampf((r - _tread_r) * (1. - exp(-31. * dt)), -settle, raise)
    left.y += _tread_l
    right.y += _tread_r
    return Vector2(_plant("L", 1., left, hip, rise), _plant("R", -1., right, hip, rise))


func track_ground(displacement: Vector3) -> void:
    _step_rise = displacement.y
    _ground_delta = displacement.rotated(Vector3.UP, -rotation.y)
    _ground_delta.y = 0.
    _measured = true

func _prepare_brake(dt: float, speed: float, grounded: bool) -> void:
    # Read the movement after CharacterBody collisions; turn reversals, wall
    # stops, step providers, jumps and slope changes are separate problems.
    _uncoil_time = minf(1., _uncoil_time + dt)
    if dt < .001 or dt > .05 or _hub28_brake or _preserve_hub23_plants or not _measured or stair_scope.is_valid():
        _uncoil_time = 1.
        _braking = false
        return
    if not grounded or air > 0. or _landing_clock < .25 \
            or absf(_step_rise) > .070 * dt \
            or absf(_turn_delta) > .55 * dt or _turn_load > .025 or absf(_ground_delta.x) > .10 * dt:
        _braking = false
        return
    var loss := (prior_speed - speed) / dt
    if loss < -1. or loss > 36. or (not _moving and _park_age > .50):
        _braking = false
    elif not _braking and (loss > 27. or (speed < 1.52 and loss > 6.)):
        _braking = true
        if _uncoil_time >= .11:
            _uncoil_rate = _vertical_rate
    if _braking:
        _uncoil_time = 0.

func _settle_heel(z: float, previous: float, delay: float) -> float:
    # Reproject the last target into this tick's forward travel. Leave
    # planted/quiet feet alone, and don't drag an extended running leg.
    var drift := previous - _ground_delta.z - z
    var ease := smoothstep(.008, .021, absf(drift))
    var stretched := smoothstep(.04, .32, run) * smoothstep(.266, .365, z * signf(drift))
    return z + clampf(drift * delay * ease, -.033, .033) * (1. - stretched)

func _stop_height(y: float, free_y: float, left: Vector4, right: Vector4, dt: float) -> float:
    # A trailing foot can be caught again as the shrinking stride widens
    # support. Load gradually instead of dropping onto its new reach limit.
    var pressure := smoothstep(.21, .72, -push) * (1. - smoothstep(2.7, 5.5, _stride_speed))
    pressure *= smoothstep(.42, .85, _engage) * smoothstep(.16, .30, -minf(left.z, right.z))
    var goal := minf(y, lerpf(free_y, minf(free_y, .873), .72 * pressure)) if _braking else y
    # A unilateral critically damped return. Never raise the pelvis above
    # the two-link reach safety ceiling or move a sole anchor to mask a pop.
    var offset := _hip_height - goal
    var carry := _uncoil_rate + 40. * offset
    var fade := exp(-40. * dt)
    var next := (offset + carry * dt) * fade
    if next >= 0.:
        _uncoil_rate = clampf(-offset / dt, -.45, .72)
        return goal
    _uncoil_rate = (_uncoil_rate - 40. * carry * dt) * fade
    return goal + maxf(-.036, next)

func _prepare_feet(dt: float, speed: float, grounded: bool) -> void:
    _prepare_brake(dt, speed, grounded)
    if not _measured:
        _step_rise = 0.
        # Direct pose samples or an older caller: assume forward travel.
        _ground_delta = Vector3.BACK * speed * dt
    _measured = false
    _last_stance_l = _shoe_l.last
    _last_stance_r = _shoe_r.last
    var walking := speed > .024 or not grounded
    if _moving and not walking:
        _park_age = 0.
        _shoe_l.park = _shoe_l.last
        _shoe_r.park = _shoe_r.last
        _shoe_l.park_yaw = _shoe_l.yaw
        _shoe_r.park_yaw = _shoe_r.yaw
        # Bring the unloaded foot home first. The other shoe bears weight
        # for a beat rather than sliding both feet towards the midpoint.
        _shoe_l.delayed = _shoe_l.last.y < _shoe_r.last.y
        _shoe_r.delayed = not _shoe_l.delayed
    _moving = walking
    _park_age = 1. if walking else minf(1., _park_age + dt)
    if not grounded or absf(_turn_delta) > .56 or _ground_delta.length_squared() > .10:
        _shoe_l.planted = false
        _shoe_r.planted = false
    _stride_speed = lerpf(_stride_speed, speed, 1. - exp(-17. * dt))
    if not _preserve_hub23_plants:
        var omega := _turn_delta / maxf(.001, dt)
        var rise_rate := absf(_step_rise) / maxf(.001, dt)
        var grade := maxf(0., 1. - smoothstep(.09, .47, rise_rate))
        _current_grade = lerpf(_current_grade, grade, 1. - exp(-27. * dt))
        var shear := smoothstep(2.8, 7.5, absf(omega))
        shear *= maxf(.82 * run, smoothstep(.75, 3.8, speed)) if grounded else 0.
        shear *= _current_grade
        _turn_load = lerpf(_turn_load, shear, 1. - exp(-26. * dt))
        var advance := clampf(omega * .034, -.26, .26) * _turn_load
        _lead_foot = lerpf(_lead_foot, advance, 1. - exp(-23. * dt))

func _recover(foot: Sole, side: float) -> Vector4:
    var delay := .181 if foot.delayed else 0.
    var u := clampf((_park_age - delay) / .216, 0., 1.)
    var t := smoothstep(0., 1., u)
    var target := foot.park.lerp(Vector4(side * .08161, .111, -.0028, 0.), t)
    var lift := sin(PI * u)
    var pivot := -.0608 if target.w < 0. else .1281
    target.y = maxf(target.y, .109 * cos(target.w) + pivot * sin(target.w))
    target.y += .032 * lift * lift * smoothstep(.018, .205, absf(foot.park.z))
    foot.yaw = foot.park_yaw * (1. - t)
    foot.planted = false
    foot.swing_load = 0.
    foot.last = target
    return target

func _track_sole(foot: Sole, side: float, phase: float, flat: Vector3) -> Vector3:
    var on_ground := phase <= _stance and _moving and air < .05
    foot.j14_excess = 0.
    if _j14_ok and _j14_side == 0 and on_ground:
        _j14_side = int(side)
    if on_ground:
        if foot.planted:
            # During a single existing support period, do not shrink its
            # reach window. It is released at the next normal toe-off.
            foot.pivot_load = maxf(_turn_load, foot.pivot_load)
            var anchor := foot.flat.rotated(Vector3.UP, -_turn_delta) - _ground_delta
            var error := anchor - flat
            # Release before the knees cross or a sharp reversal forces a split.
            var lane := .056 - .102 * smoothstep(.135, .329, absf(flat.z))
            var widening := foot.pivot_load * _current_grade
            var limit_x := .135 + widening * .112
            var limit_z := .095 + widening * .126
            var yaw_guard := .320 + widening * .322
            var other := _last_stance_r if side > 0. else _last_stance_l
            var separate := smoothstep(.10, .285, absf(other.z - anchor.z))
            separate = maxf(separate, smoothstep(.19, .27, other.y))
            var lane_limit := lerpf(.018, -.039, separate)
            lane -= widening * lerpf(.026, .093, separate)
            lane = lerpf(lane, maxf(lane_limit, lane), widening)
            foot.drift = Vector3(clampf(error.x, -limit_x, limit_x), 0., clampf(error.z, -limit_z, limit_z))
            if _j14_ok and int(side) == _j14_side:
                foot.j14_excess = maxf(0., error.z - limit_z)
            var placed := maxf(lane, side * (flat.x + foot.drift.x))
            if widening > .001:
                # Do not preserve a contact by levering the knee outside the
                # hip/garment corridor. Dissolve the constraint at normal toe off.
                placed = minf(placed, .247)
            foot.drift.x = side * placed - flat.x
            foot.yaw = clampf(foot.yaw - _turn_delta, -yaw_guard, yaw_guard)
        else:
            foot.pivot_load = _turn_load
            foot.swing_load = 0.
            foot.drift = Vector3.ZERO
            foot.yaw = 0.
        foot.release = foot.drift
        foot.release_yaw = foot.yaw
    else:
        if foot.planted:
            # A heel recovering from a loaded pivot must not forget that
            # load midway through the first part of swing.
            foot.swing_load = foot.pivot_load
        foot.pivot_load = 0.
        var u := (phase - _stance) / (1. - _stance)
        var trail := 1. - smoothstep(.0, .48, u) if _moving and air < .05 else 0.
        foot.drift = foot.release * trail
        foot.yaw = foot.release_yaw * trail
    foot.planted = on_ground
    foot.flat = flat + foot.drift
    return foot.flat

func _advance_gait(delta: float, speed: float, grounded: bool) -> void:
    # Cadence, stride and pose are different signals. The old solver demanded
    # a whole 1.36 m cycle every 0.53 s at a stroll. Bounded contact travel
    # prevents an unreachable straight leg as stride length grows into flight.
    _prepare_feet(delta, speed, grounded)
    _pace = smoothstep(.06, 1.56, _stride_speed)
    var fast := clampf((_stride_speed - 1.56) / 4.49, 0., 1.)
    _stride = .54 + .96 * _pace + 2.10 * fast
    var support := lerpf(.56, .55, _pace) - .35 * fast
    _stance = minf(support, lerpf(.796, .680, fast) / _stride)
    _span = .5 * _stride * _stance
    _heel = -lerpf(.092, .224, _pace) + .168 * fast
    _toe = lerpf(.31, .68, _pace) + .147 * fast
    _engage = weight * (1. - air)
    if speed < .025 and weight < .001:
        cycle = .268
    var next := cycle + minf(speed, 6.3) * delta / _stride
    touchdown = grounded and speed > .13 and _landing_clock > .132 and air < .12 and weight > .34 and floori(next * 2.) != floori(cycle * 2.)
    cycle = fposmod(next, 1.)

func _foot_path(side: float, phase: float) -> Vector4:
    var foot := _shoe_l if side > 0. else _shoe_r
    if _park_age < .40:
        return _recover(foot, side)
    # Start at heel contact. Roll around heel and toe, not the ankle. The
    # pivot lengths below are measured on Lin's shoes in their bind pose.
    var offset := -.039 * _pace - .011 * run
    var z := _span - _stride * phase + offset
    var contact := phase / _stance
    var toe := _heel * (1. - smoothstep(0., .24, contact))
    toe += _toe * smoothstep(.71 - .215 * run, 1.17 - .13 * run, contact)
    var clearance := 0.
    if phase > _stance:
        # Cubic Hermite; match the support foot's velocity on both ends.
        # Double-zero lift avoids a velocity pop when weight changes feet.
        var t := (phase - _stance) / (1. - _stance)
        var u := t * t * (3. - 2. * t)
        var wave := sin(PI * t)
        z += _stride * u
        toe = lerpf(toe, _heel, smoothstep(.045, .82, t)) + (.216 + .577 * run) * wave * wave
        # Early heel recovery, then knee drive and a delayed unfolding of
        # the shin. The sine-squared envelope preserves the double zero.
        var c := cos(PI * t)
        var c2 := 2. * c * c - 1.
        var c3 := 2. * c * c2 - c
        var c4 := 2. * c2 * c2 - 1.
        var walk_z := -.023 + .125 * c - .044 * c2 + .033 * c3 - .011 * c4
        var run_z := -.410 + .697 * c - .207 * c2 + .173 * c3 - .049 * c4
        var walk_y := .069 + .058 * c + .005 * c2 + .016 * c3
        var run_y := .271 + .096 * c + .095 * c2 - .035 * c3 + .049 * c4
        z += wave * wave * lerpf(walk_z * _pace, run_z, run)
        clearance = wave * wave * maxf(.008, lerpf(walk_y * (.57 + .43 * _pace), run_y, run))
    var pivot := -.0608 if toe < 0. else .1281
    var roll := .109 * sin(toe) + pivot * (1. - cos(toe))
    var height := .109 * cos(toe) + pivot * sin(toe) + clearance
    # A slightly narrower line of travel than the idle pose. Blend targets,
    # not knee angles, so the supporting shoe remains on the same plane.
    var x := side * (.068 + .011 * run)
    var rest := Vector3(side * .08161, .111, -.0028)
    # Swing toward the next, slightly turned, support position rather than
    # placing in the pre-turn lane, then forcing the planted shoe to cross it.
    if absf(_lead_foot) > .0001:
        var extra := Vector3(x, 0., z).rotated(Vector3.UP, _lead_foot)
        x = side * maxf(.036, extra.x * side)
        z = extra.z
    var ankle := rest.lerp(Vector3(x, height, z), weight)
    var flat := _track_sole(foot, side, phase, Vector3(ankle.x, 0., ankle.z))
    var yaw := side * .038 + foot.yaw
    ankle.x = flat.x + sin(yaw) * roll * weight
    ankle.z = flat.z + cos(yaw) * roll * weight
    if phase <= _stance:
        ankle.z = clampf(ankle.z, -.403 - .019 * foot.pivot_load, .353 - .039 * run + .020 * foot.pivot_load)
    elif _moving and air < .06 and maxf(_turn_load, foot.swing_load) > .015:
        # Separate the unlocked foot during the middle of swing, where its
        # existing clearance already permits a sidestep. Do not push the
        # planted shoe away or move its timestamp.
        var other := _last_stance_r if side > 0. else _last_stance_l
        var u := (phase - _stance) / (1. - _stance)
        var sw := smoothstep(.012, .20, u) * (1. - smoothstep(.69, .98, u))
        var axial := 1. - smoothstep(.067, .216, absf(ankle.z - other.z))
        var below := 1. - smoothstep(.078, .163, absf(ankle.y - other.y))
        var space := maxf(0., .101 - side * (ankle.x - other.x))
        var blend := smoothstep(.02, .29, _turn_load)
        ankle.x += side * minf(space, .063) * axial * below * sw * blend
        # A narrowly bounded heel recover prevents an overextended turn
        # anchor making the shin snap when the normal swing reaches back.
        var reach := -.405 - .010 * run
        var feather := .027
        var edge := maxf(0., feather - absf(ankle.z - reach))
        var soft := maxf(ankle.z, reach) + edge * edge / (4. * feather)
        var carry := smoothstep(.09, .35, maxf(_turn_load, foot.swing_load)) * _current_grade
        ankle.z = lerpf(ankle.z, soft, carry * smoothstep(.018, .125, u) * (1. - smoothstep(.38, .65, u)))
    foot.last = Vector4(ankle.x, ankle.y, ankle.z, toe * weight)
    return foot.last

func _hip_limit(hip: Vector3, side: float, target: Vector4) -> float:
    var leg := hip + _hip_basis * Vector3(.07224 * side, -.02254, 0.)
    var dx := leg.x - target.x
    var dz := leg.z - target.z
    # Keep a small knee bend rather than clipping a long stride at full extension.
    var extension := .80706 - .0028 * weight
    return target.y - leg.y + sqrt(maxf(.01, extension * extension - dx * dx - dz * dz))

func _plant(key: String, side: float, target: Vector4, hip: Vector3, rise: float) -> float:
    var leg := hip + _hip_basis * skeleton.get_bone_rest(bones["Leg" + key]).origin
    var d := Vector3(target.x, target.y, target.z) - leg
    # Remove the two small lateral offsets from Lin's actual rest vectors
    # before solving in the plane. Then undo the pelvic turn at the ankle.
    var lateral := .00936 * side
    var down := sqrt(maxf(.001, d.x * d.x + d.y * d.y - lateral * lateral))
    var roll := atan2(d.x, -d.y) - atan2(lateral, down)
    var length := Vector2(d.z, down).length()
    # Use one smooth reach envelope on both sides of heel contact.
    # The free shin can unfold without snapping to a ruler-straight pose.
    var reach := .8045 - .015 * run
    var feather := .003 + .007 * run
    var edge := maxf(0., feather - absf(length - reach))
    var limited := minf(length, reach) - edge * edge / (4. * feather)
    length = lerpf(length, limited, weight)
    length = clampf(length, .14, L1 + L2 - .00012)
    var thigh := -atan2(d.z, down) - acos(clampf((length * length + L1 * L1 - L2 * L2) / (2. * length * L1), -1., 1.)) + .0382
    var knee := PI - acos(clampf((L1 * L1 + L2 * L2 - length * length) / (2. * L1 * L2), -1., 1.)) - .0862
    var jumping := -.385 + .45 * side + .12 * (1. - rise)
    thigh = lerpf(thigh, jumping, air)
    knee = lerpf(knee, .76 + .28 * rise, .94 * air)
    roll = lerpf(roll, .025 * side, air)
    var upper := Basis(Vector3.BACK, roll) * Basis(Vector3.RIGHT, thigh)
    var lower := upper * Basis(Vector3.RIGHT, knee)
    var swivel := _shoe_l.yaw if side > 0. else _shoe_r.yaw
    var shoe := Basis(Vector3.UP, side * .038 + swivel) * Basis(Vector3.RIGHT, target.w)
    var ankle := (lower.transposed() * shoe).get_rotation_quaternion()
    skeleton.set_bone_pose_rotation(bones["Leg" + key], (_hip_basis.transposed() * upper).get_rotation_quaternion())
    pose("Knee" + key, knee)
    skeleton.set_bone_pose_rotation(bones["Foot" + key], ankle.slerp(Quaternion(Vector3.RIGHT, .31), air))
    return clampf(-sin(thigh) * L1 - .217 + (.28 - L1 * cos(thigh)) * .54, 0., .225)

func _transfer(phase: float, rise: float, dt: float) -> Vector2:
    var hip := skeleton.get_bone_rest(bones.Pelvis).origin
    var across := sin(phase - .20)
    var drive := cos(phase - .10)
    _hip_yaw = -(.083 + .029 * run) * drive * _engage
    _hip_roll = (.032 - .012 * run) * across * _engage
    _hip_basis = Basis.from_euler(Vector3(0., _hip_yaw, _hip_roll))
    skeleton.set_bone_pose_rotation(bones.Pelvis, _hip_basis.get_rotation_quaternion())
    hip.x += ((.028 - .017 * run) * across + turn * .0024) * _engage
    var left := _foot_path(1., cycle)
    var right := _foot_path(-1., fposmod(cycle + .5, 1.))
    if _braking:
        var delay := .46 * (1. - smoothstep(2., 4.3, _stride_speed)) * smoothstep(.035, .19, -push)
        left.z = _settle_heel(left.z, _last_stance_l.z, delay)
        right.z = _settle_heel(right.z, _last_stance_r.z, delay)
    # Walking is lowest just after double support; running compresses at
    # mid-stance. The lower envelope is a reach safety limit, not a bounce.
    var walk_low := (.007 + .032 * _pace) + (.005 + .022 * _pace) * cos(phase * 2. - .21)
    var run_low := .058 + .028 * cos(phase * 2. - 1.25)
    var lift := -lerpf(walk_low, run_low, run) * weight
    var free_y := hip.y + lift
    var other := fposmod(cycle + .5, 1.)
    if cycle <= _stance or _park_age < .40:
        lift = minf(lift, _hip_limit(hip, 1., left))
    if other <= _stance or _park_age < .40:
        lift = minf(lift, _hip_limit(hip, -1., right))
    hip.y += lerpf(lift, -.027, air) - landing
    if _uncoil_time < .11:
        # If a stop is interrupted, release the remaining displacement over
        # a short interval rather than snapping to the new gait in one tick.
        hip.y = lerpf(_stop_height(hip.y, free_y, left, right, dt), hip.y, smoothstep(0., .11, _uncoil_time))
    _vertical_rate = clampf((hip.y - _hip_height) / maxf(dt, .001), -.72, .72)
    _hip_height = hip.y
    skeleton.set_bone_pose_position(bones.Pelvis, hip)
    var active: bool = _j14_ok or _shoe_l.j14_visible > .00001 or _shoe_r.j14_visible > .00001
    var stair_region: bool = active and stair_scope.is_valid() and not _stairs_off and float(stair_scope.call(global_position)) > .0001
    var lv := _j14_display(_shoe_l, 1, left, dt, stair_region)
    var rv := _j14_display(_shoe_r, -1, right, dt, stair_region)
    var base := Vector2(_plant("L", 1., lv, hip, rise), _plant("R", -1., rv, hip, rise))
    return _stairs(left, right, hip, rise, dt, base)


func _j14_display(foot: Sole, side: int, target: Vector4, dt: float, stairs: bool) -> Vector4:
    if stairs or dt <= 0. or dt > .05:
        foot.j14_visible = 0.
        foot.j14_exit_age = 0.
        _j14_held = false
        return target
    if _j14_ok and _j14_side == side and foot.planted:
        foot.j14_debt = minf(.037, foot.j14_debt + foot.j14_excess)
        foot.j14_visible = minf(minf(foot.j14_debt, .020), foot.j14_visible + .5502 * dt)
        foot.j14_exit_age = 0.
    elif _j14_side == side and not foot.planted:
        _j14_held = false
    if (not _j14_ok or not foot.planted) and foot.j14_visible > .00001:
        if foot.j14_exit_age <= .00001:
            foot.j14_exit = foot.j14_visible
        foot.j14_exit_age += dt
        foot.j14_visible = foot.j14_exit * (1. - smoothstep(.024,.12,foot.j14_exit_age))
    if foot.j14_visible > .00001:
        target.z += foot.j14_visible
    return target


func _leg(key: String, s: float, phase: float, lift: float, jump_rise: float) -> float:
    var stance := lerpf(.51,.305,run)
    var stride := lerpf(1.36,2.71,run)
    var span := .5 * stride * stance
    var z := 0.0
    var y := 0.0
    var toe := 0.0
    if phase < stance:
        var t := phase / stance
        z = lerpf(span,-span,t)
        toe = lerpf(-.14,.35,t)*pow(absf(2.0*t-1.0),3)
        y = maxf(0.,toe)*.124 + maxf(0.,-toe)*.053
    else:
        var t := (phase-stance)/(1.-stance)
        var wave := sin(t*PI)
        z = -span*cos(t*PI) - .087*sin(2.*PI*t)
        y = wave*lerpf(.118,.355,run)*(1.+.37*cos(t*PI))
        toe = wave*(.44+run*.72)*cos(t*PI*.8)+.28*(1.-t)-.14*t
    var down := .807+lift-y
    var length := clampf(sqrt(z*z+down*down),.14,L1+L2-.00012)
    var thigh := -atan2(z,down)-acos(clampf((length*length+L1*L1-L2*L2)/(2.*length*L1),-1.,1.))+.046
    var knee := PI-acos(clampf((L1*L1+L2*L2-length*length)/(2.*L1*L2),-1.,1.))-.103
    var ankle := toe-thigh-knee
    var jumping := -.385 + .45*s + .12*(1.-jump_rise)
    thigh = lerpf(thigh*weight,jumping,air)
    knee = lerpf(knee*weight,.76+.28*jump_rise,.94*air)
    ankle = lerpf(ankle*weight,.31,air)
    pose("Leg"+key,thigh,0.,s*.025*air)
    pose("Knee"+key,knee)
    pose("Foot"+key,ankle,s*.045)
    # Forward projection of the knee plus the extra room needed on the upswing.
    return clampf(-sin(thigh)*L1-.217+(.28-L1*cos(thigh))*.54,0.,.225)

func update_pose(delta: float, speed: float, grounded: bool, vy: float) -> void:
    clock += delta
    var blend := 1.0-exp(-12.*delta)
    if legacy_gait:
        weight = lerpf(weight,clampf(speed/1.35,0.,1.),blend)
        run = lerpf(run, smoothstep(2.55,6.05,speed),blend)
    else:
        weight = lerpf(weight, smoothstep(.03, .71, speed), 1. - exp(-13. * delta))
        run = lerpf(run, smoothstep(1.56, 4.75, speed), blend)
    if legacy_gait:
        air = lerpf(air,0. if grounded else 1.,1.-exp(-16.*delta))
        if prev_fall and grounded:
            landing = .10
        prev_fall = not grounded and vy < -1.1
        landing = move_toward(landing,0.,.39*delta)
    else:
        _air_curve = move_toward(_air_curve, 0. if grounded else 1., delta / .138)
        air = smoothstep(0., 1., _air_curve)
        _landing_clock = 0. if prev_fall and grounded else minf(1., _landing_clock + delta)
        prev_fall = not grounded and vy < -1.1
        landing = .040 * smoothstep(0., .070, _landing_clock) * (1. - smoothstep(.070, .240, _landing_clock))
    _turn_delta = angle_difference(yaw_prev, rotation.y)
    var angular := clampf(angle_difference(yaw_prev,rotation.y)/maxf(delta,.001),-4.5,4.5)
    yaw_prev = rotation.y
    turn = lerpf(turn,angular,1.-exp(-5.*delta))
    if legacy_gait:
        cycle = fposmod(cycle+minf(speed,6.3)*delta/lerpf(1.36,2.71,run),1.)
    else:
        if not hub22_pose and not _preserve_hub23_plants and not _hub28_brake:
            _j14_window = maxf(0., _j14_window - delta)
            var clean_frame := grounded and air < .003 and absf(_turn_delta) < .005 and absf(turn) < .080 \
                and absf(_step_rise) < .00065 and absf(_ground_delta.x) < .00032 and run < .014 and speed < 1.65
            if clean_frame and prior_speed < .035 and speed > .070 and speed < .30 and _park_age > .66 and weight < .16:
                _j14_window = .34
                _j14_side = 0
                _j14_held = true
                _shoe_l.j14_debt = 0.
                _shoe_r.j14_debt = 0.
            _j14_ok = _j14_window > 0. and _j14_held and clean_frame
            if not clean_frame:
                _j14_held = false
        _advance_gait(delta, speed, grounded)
    if not legacy_gait and not hub22_pose:
        _prepare_elbow_accel(delta, speed, grounded)
    var swing1 := sin(cycle*TAU)
    # The leading foot reaches its forward limit before ground contact in a run.
    var stride_angle := cycle * TAU + lerpf(.12, .59, run)
    if not legacy_gait:
        stride_angle = cycle * TAU + lerpf(-.07, .35, run)
    var swing2 := cos(stride_angle)
    var accel := clampf((speed - prior_speed) / maxf(delta, .001), -32., 24.)
    prior_speed = speed
    push = lerpf(push, accel / 28., 1. - exp(-10. * delta))
    var pulse := cos((cycle+.048*run)*2.*TAU)
    var breathe := sin(clock*2.15)
    var step := weight*(1.-air)
    var rise := smoothstep(-5.,5.,vy)
    var left_knee: float
    var right_knee: float
    if legacy_gait:
        var lift := (-.047-.037*pulse-.031*run)*step - landing
        var hip := skeleton.get_bone_rest(bones.Pelvis).origin
        hip.y += lift
        hip.x += .016*swing1*step
        skeleton.set_bone_pose_position(bones.Pelvis,hip)
        left_knee = _leg("L",1.,cycle,lift,rise)
        right_knee = _leg("R",-1.,fposmod(cycle+.5,1.),lift,rise)
    else:
        var lift_pair := _transfer(cycle * TAU, rise, delta)
        left_knee = lift_pair.x
        right_knee = lift_pair.y
    var tuck:=skeleton.get_bone_rest(bones.Pleat).origin
    var flex:float=(1.-.40*air)*.87
    tuck.z+=maxf(left_knee,right_knee)*flex
    skeleton.set_bone_pose_position(bones.Pleat,tuck)
    pose("Pleat",0.,(right_knee-left_knee)*1.18*flex)
    if legacy_gait:
        pose("Spine",.022+.055*step+.145*run+.048*air+landing+.053*push, .088*swing2*step,-turn*.019)
        pose("Chest",.017*breathe + .014, (.087+.047*run)*swing2*step+turn*.011, .041*swing1*step)
        pose("Neck",-.052-.067*step-.096*run, -swing2*.14*step+turn*.022, .014*sin(clock*.88))
        pose("Head",-.02*breathe-.052*air,.070*sin(clock*.85)*(1.-weight),-.02*swing1*step+.049*sin(clock*.67+.6)*(1.-weight))
    elif not hub22_pose:
        _ribcage(stride_angle, step, breathe, delta)
        _soften_walk_head(delta, speed, grounded)
    else:
        # Ease the rib cage across the supporting hip; let the gaze stay level.
        var shift := sin(stride_angle - .24) * step
        pose("Spine", .019 + .032 * step + .160 * run + .048 * air + landing + .067 * push,
            .069 * swing2 * step - _hip_yaw, -turn * .018 - _hip_roll - .013 * shift)
        pose("Chest", .014 * breathe + .015, (.061 + .065 * run) * cos(stride_angle - .16) * step + turn * .013, .032 * shift)
        pose("Neck", -.047 - .045 * step - .103 * run, -.106 * swing2 * step + turn * .028, .011 * sin(clock * .88))
        pose("Head", -.016 * breathe - .052 * air, .053 * sin(clock * .85) * (1. - weight), -.016 * shift + .03 * sin(clock * .67 + .6) * (1. - weight))
    pose("Hem",.013+.053*step,.045*cos(cycle*TAU)*step,.009*swing1)
    pose("DressFront",-.03-(.19+.17*run)*step-.35*air-.049*pulse*step)
    pose("DressBack",.031+(.13+.12*run)*step+.205*air+.029*pulse*step)
    pose("DressLeft",.14*step+.12*air,0.,.014+.034*step+.052*air)
    pose("DressRight",.14*step+.12*air,0.,-.014-.034*step-.052*air)
    var blink_time := fposmod(clock+1.36,4.64)
    var blink := 1.0-.997*pow(maxf(0.,sin(PI*clampf(blink_time/.176,0.,1.))),1.18) if blink_time<.176 else 1.0
    if eyelash: eyelash.set_shader_parameter("aperture",blink)
    if legacy_gait:
        _tail(stride_angle,step,rise,delta)
    elif hub22_pose:
        _trail(rise,delta)
    else:
        _follow_tail(rise, delta, speed, grounded)
    if legacy_gait or hub22_pose:
        _hands(stride_angle, step, breathe, delta)
    else:
        _soften_grip(step, breathe, delta)
    for i in 2:
        var side := -1. if i==0 else 1.
        var key := "R" if i==0 else "L"
        var lead := .33 if legacy_gait else lerpf(.26, .41, run)
        if legacy_gait or hub22_pose:
            _arm(i,key,side,stride_angle + lead,step,breathe,rise,delta)
        else:
            _swing_chain(i, key, side, stride_angle + lead, step, breathe, rise, delta)
        # The back-swing displaces the side lock. The trailing ribbon follows
        # the base only fractionally so it doesn't move like a welded fin.
        var clear := smoothstep(.08,.81,shoulders[i].angle.x)
        pose("Lock"+key,.033*sin(clock*2.4+side)+.142*step+.215*run+.17*clear,0.,-turn*.016+.015*side)
        pose("Curl"+key,.047*sin(clock*2.8+side)+.205*step+.186*run+.077*clear,0.,-turn*.036+.024*side)
        if legacy_gait:
            pose("Tie"+key,.047+.22*step+.19*run+.16*air+.039*pulse*step,.04*side,side*.080 + .66*tail_root.angle.z - turn*.021 + .048*sin(clock*3.64+side))
        else:
            pose("Tie"+key, .073 + .165 * step + .12 * run + .136 * air + .026 * pulse * step,
                .052 * side, side * .152 + .45 * tail_root.angle.z - turn * .012 + .022 * sin(clock * 2.1 + side))
        skeleton.set_bone_pose_scale(bones["Lid"+key],Vector3(1.,blink,1.))
    # Damped secondary response. Large changes in vertical velocity move the ponytail.
    var desired := .027+.12*step+.165*run+.19*air+.055*pulse*step
    swing_speed += clampf(vy-last_velocity,-7.,7.)*.19
    last_velocity = vy
    swing_speed += ((desired-swing)*122.-swing_speed*15.)*minf(delta,.03)
    swing = clampf(swing+swing_speed*minf(delta,.03),.0,1.)
    var trailing := swing if legacy_gait else swing + .05 * absf(turn) + .035 * step
    pose("Pony",trailing,turn*.037,-.028*turn+.035*swing1*step)
    pose("Tip",.10*step+.12*run-.042*swing_speed,.052*sin(clock*2.),-.055*turn+.035*sin(clock*2.2)+.088*swing1*step)
    pose("Fringe",-.017*pulse*step,0.,.023*sin(clock*2.8)-.02*turn)

# +Z is forward. The hand trails a relaxed upper arm on the way back,
# then bends and cuts slightly in front of the body on the recovery.
# The chest leads the shoulder, which leads the wrist. This keeps the
# rear silhouette readable even behind Lin's full-length hair and sleeves.
func _arm(i: int, key: String, side: float, phase: float, step: float,
        breathe: float, rise: float, dt: float) -> void:
    var back := side * cos(phase)
    var through := side * sin(phase)
    var drive := back * .95 + .05 * side * cos(phase * 3.) + .066 * sin(phase * 2.)
    var reach := .5 - .5 * back
    var bias := side * turn * .019
    var lift := .012 * breathe + .014 * sin(clock * 1.47 + side)
    var x := .098 + lift + step * (.032 + .039 * run + drive * lerpf(.427, .765, run) + bias)
    var y := .021 - step * (.076 + .105 * run + reach * .038)
    var z := .144 + step * (.039 + .016 * through + .032 * back + .018 * run)
    if not legacy_gait:
        # Shorter backward reach, an unhurried return through the elbow,
        # and a small lateral arc rather than two hinged straight rods.
        var length := lerpf(.254, .346, _pace)
        var sweep := back * .94 + .06 * side * cos(phase * 3. - .5) + .061 * sin(phase * 2. - .31)
        x = .088 + lift + step * (.046 + .065 * run + sweep * lerpf(length, .702, run) + bias) + .045 * push
        y = .021 - step * (.056 + .108 * run + .055 * reach + .036 * through)
        z = .146 + step * (.048 + .020 * through + .037 * back + .024 * run)
    x = lerpf(x, .07 + side * (.39 + .28 * rise) - (1. - rise) * .11, air)
    z += .32 * air + .075 * absf(bias) + .27 * landing
    var upper: Vector3 = shoulders[i].advance(Vector3(x, side * y, side * z), 44., .81, dt)
    pose("Arm" + key, upper.x, upper.y, upper.z)

    # Flexion and rotation need different arcs: full extension can look like
    # a rigid windmill, constant bend like a marching toy. Keep knees and
    # the dress-contact solver completely independent of the upper body.
    var bend := lerpf(.454 - .198 * back + .080 * through,
                       1.32 - .425 * back + .113 * through, run)
    if not legacy_gait:
        bend = lerpf(.371 - .137 * back + .109 * through, 1.18 - .372 * back + .092 * through, run)
        bend += .029 * sin(phase * 2. - 1.04) + .11 * push
    var fold := .20 + .017 * breathe + step * (bend - .20) + air * (.35 + .34 * rise)
    var twist := -.052 * step * through - .064 * run * reach
    var elbow: Vector3 = elbows[i].advance(Vector3(-fold, side * twist, side * (.029 - .075 * reach) * step), 35., .78, dt)
    pose("Elbow" + key, elbow.x, elbow.y, elbow.z)
    var loose := step * (.067 + .103 * through - .045 * back) + .023 * sin(clock * 2.13 + side)
    if not legacy_gait:
        loose = step * (.074 + .131 * through - .025 * back + .026 * sin(phase * 2.)) + .026 * sin(clock * 2.13 + side)
    var wrist: Vector3 = wrists[i].advance(Vector3(loose + .12 * air, side * (.105 + .154 * step * back),
            side * (.046 + step * (.092 * through + .038 * run))), 28. if legacy_gait else 21., .73, dt)
    pose("Hand" + key, wrist.x, wrist.y, wrist.z)

# The swept fish tail is a separate Pelvis child, not the Head/Pony/Tip
# hair chain. Tilt the root away from the skirt before the bend travels
# down the tapered section. Do not add the full steering impulse three times.
# E01: let the pelvis tow a curved spine rather than driving each joint
# with a separate swimming cycle. Relative trunk motion and steering load
# the root. The lower links follow with increasing delay and compliance.
func _trail(rise: float, dt: float) -> void:
    var breath := sin(clock * 2.15)
    var base_pitch := .289 + .195 * weight + .211 * run
    var carry := .093 * air * (1.35 - rise) + .063 * push - .57 * landing - .041 * _vertical_rate
    var bend := -.066 - .019 * turn - .62 * _hip_yaw - .60 * _hip_roll
    var roll := .036 + .012 * turn - 1.02 * _hip_roll + .006 * breath
    var base := tail_root.advance(Vector3(base_pitch + carry + .009 * breath, bend, roll), 24., .83, dt)
    pose("Tail", base.x, base.y, base.z)
    var lag := clampf(base.x - base_pitch, -.15, .15)
    var arc := .121 + .043 * weight + .06 * air + .88 * lag - .36 * landing - .065 * _vertical_rate
    var twist := -.120 + .68 * (base.y + .066) - .014 * turn
    var mid := tail_mid.advance(Vector3(arc, twist, .87 * base.z + .009 * turn), 17., .73, dt)
    pose("TailEnd", mid.x, mid.y, mid.z)
    var fan := tail_fin.advance(Vector3(.034 + .64 * mid.x,
        .58 * mid.y, .84 * mid.z + .013 * turn), 12.6, .69, dt)
    pose("Flukes", fan.x, fan.y, fan.z)


func _tail(phase: float, step: float, rise: float, dt: float) -> void:
    var lateral := sin(phase - .18) * step
    var beat := cos(2. * phase - .38) * step
    var drift := sin(clock * 1.73) * (.072 - .041 * weight)
    var sway := (.128 + .038 * run) * lateral + drift + .041 * turn
    var pitch := .210 + .167 * weight + .139 * run + .12 * air * (1.3 - rise)
    pitch += .038 * sin(clock * 2.69) + (.086 + .026 * run) * beat + .078 * push
    var base := tail_root.advance(Vector3(pitch, -.88 * sway, .81 * sway), 27., .77, dt)
    pose("Tail", base.x, base.y, base.z)
    var arch := .06 * sin(clock * 2.69 - .7) + .045 * weight + .085 * air
    arch += .81 * (base.x - .210 - .167 * weight - .139 * run) - .73 * landing
    var mid := tail_mid.advance(Vector3(arch, .87 * base.y, .98 * base.z), 21., .69, dt)
    pose("TailEnd", mid.x, mid.y, mid.z)
    var fan := .65 * mid.x + .113 * weight + .056 * sin(clock * 2.69 - 1.)
    var fin := tail_fin.advance(Vector3(fan, .66 * mid.y + .035 * sin(clock * 1.9),
            1.21 * mid.z + .062 * sin(clock * 2.35)), 17., .67, dt)
    pose("Flukes", fin.x, fin.y, fin.z)


# Uncurl slightly when airborne and tighten only gently with the forward
# elbow. The two sides use opposite swing phases but not opposing fists.
func _hands(phase: float, step: float, breathe: float, dt: float) -> void:
    if not _hand_skin:
        return  # Graceful fallback for the unmodified character file.
    for i in 2:
        var side := -1. if i == 0 else 1.
        var reach := .5 - .5 * side * cos(phase - .19)
        var rest := .056 + .018 * breathe
        var held := lerpf(.126 + .094 * reach, .78 + .115 * reach, run)
        if not legacy_gait:
            held = lerpf(.081 + .205 * reach, .717 + .157 * reach, run)
        var target := lerpf(rest, held, step) + .024 * air + .26 * landing
        _grip[i] = lerpf(_grip[i], clampf(target, 0., 1.), 1. - exp(-14. * dt))
        # In-between pose prevents a straight-line shortcut through the palm.
        var full := maxf(0., _grip[i] * 2. - 1.)
        var soft := 1. - absf(2. * _grip[i] - 1.)
        _hand_skin.set_blend_shape_value(_soft[i], soft)
        _hand_skin.set_blend_shape_value(_carry[i], full)

# J02 | A compact upper-body counter-swing; soft reaction to actual turning,
# not to camera yaw. Legs, movement speed and footstep phase stay independent.
func _ribcage(phase: float, step: float, breath: float, dt: float) -> void:
    var rock := sin(phase - .31) * step
    var twist := cos(phase - .21) * step
    var wake := _counter.advance(Vector3(
        .021 + .024 * step + .142 * run + .045 * air + .76 * landing + .059 * push,
        (.051 + .007 * run) * twist - .011 * turn,
        -.018 * turn - .011 * rock), 32., 1., dt)
    pose("Spine", wake.x, wake.y - _hip_yaw, wake.z - _hip_roll)
    pose("Chest", .013 * breath + .012, (.039 + .047 * run) * twist + .015 * turn, .025 * rock)
    pose("Neck", -.046 - .038 * step - .091 * run, -.081 * twist + .025 * turn, .010 * sin(clock * .88))
    pose("Head", -.014 * breath - .047 * air, .049 * sin(clock * .85) * (1. - weight), -.015 * rock + .028 * sin(clock * .67 + .6) * (1. - weight))



# J15. Hold a little of the double-support dip at the nape. The head and
# its hair stay together; no change to the pelvis, contacts, or camera.
var _hub33_head := OS.get_cmdline_user_args().has("--hub33-head")
var _head_support := 0.0

func _soften_walk_head(dt: float, speed: float, grounded: bool) -> void:
    if _hub33_head or _preserve_hub23_plants or _hub28_brake or _stairs_off:
        return
    var flat := absf(_step_rise) < .07 * dt and maxf(absf(_tread_l), absf(_tread_r)) < .001
    var regular := grounded and flat and speed >= 1.44 and speed <= 1.66 \
        and weight > .99 and run < .025 and air < .005 and _landing_clock > .30 \
        and absf(_turn_delta) < .45 * dt and absf(turn) < .25 and _j14_window <= 0.
    if not regular and _head_support <= 0.:
        return
    # Ease both edges: a turn or take-off must not snap the nape to rest.
    _head_support = move_toward(_head_support, 1. if regular else 0., dt / (.24 if regular else .115))
    var nape := skeleton.get_bone_rest(bones.Head).origin
    # Take up at most 8 mm on the low half of the 54 mm step. Do not
    # push the hair below its authored clearance on the high half.
    var carry := .5 + .5 * cos(cycle * TAU * 2. - .21 + .38)
    nape.y += .008 * smoothstep(0., 1., _head_support) * carry
    skeleton.set_bone_pose_position(bones.Head, nape)

func _prepare_elbow_accel(dt: float, speed: float, grounded: bool) -> void:
    var straight := grounded and absf(turn) < .25
    var cruise := straight and speed >= 1.45 and speed <= 1.64 and run < .035
    if _elbow_accel_age > .73 and _elbow_cruise_age >= .18 and straight and speed >= 1.68 and speed <= 2.45:
        _elbow_accel_age = 0.
    _elbow_cruise_age = minf(.31, _elbow_cruise_age + dt) if cruise else 0.
    _elbow_accel_age = minf(1., _elbow_accel_age + dt)
    _elbow_accel_weight = 1. - smoothstep(.235, .36, _elbow_accel_age) if grounded and absf(turn) < .50 else 0.


func _pace_elbow_pitch(i: int, value: float, dt: float) -> float:
    var prior := _elbow_last_pitches[i]
    _elbow_last_pitches[i] = value
    var reserve := _elbow_flex_reserve[i]
    if dt <= .000001 or dt > .2:
        _elbow_flex_reserve[i] = 0.
        return value
    if _elbow_accel_weight <= 0. and reserve <= 0.:
        return value
    var tick := value - prior
    var pitch_rate := tick / dt
    # Settled sprint stays just below 3.2 rad/s on this rig. Take only
    # excess folds, not outward extension or the ordinary wrist action.
    var excess := maxf(0., -pitch_rate - 3.35)
    var raw := _elbow_accel_weight * dt * excess * excess / (excess + .46)
    # Approach the angular reserve continuously rather than clipping a
    # fast fold against a hard cap. The return also changes continuously
    # with remaining load and available pitch, including direction changes.
    var capacity := maxf(.00000001, .125 - reserve)
    var carry := capacity * (1. - exp(-raw / capacity))
    var room := smoothstep(-3.25, -.15, pitch_rate)
    var relief := minf(reserve, dt * .80 * (1. - exp(-22. * reserve / .80)) * room)
    reserve += carry - relief
    _elbow_flex_reserve[i] = reserve if reserve >= .00008 else 0.
    return value + _elbow_flex_reserve[i] if _elbow_flex_reserve[i] > 0. else value


func _swing_chain(i: int, key: String, side: float, phase: float, step: float,
        breath: float, rise: float, dt: float) -> void:
    # The shoulder leads the elbow. Keep the elbow bending into the forward
    # return rather than rotating a straight arm from the collar like a lever.
    var back := side * cos(phase)
    var cross := side * sin(phase)
    var reach := .5 - .5 * back
    var drive := lerpf(.215 + .092 * _pace, .625, run)
    var back_arc := back - .057 * side * cos(phase * 3.) + .038 * sin(phase * 2. - .28)
    var brake := clampf(-push, 0., .89)
    var x := .091 + .010 * breath + .012 * sin(clock * 1.39 + side)
    x += step * (.039 + .057 * run + drive * back_arc + .018 * side * turn) + .034 * push
    x = lerpf(x, .077 + side * (.365 + .253 * rise) - .117 * (1. - rise), air)
    var y := .020 - step * (.051 + .108 * run + .053 * reach + .027 * cross)
    var z := .158 + step * (.055 + .016 * cross + .029 * back + .020 * run)
    z += .30 * air + .065 * absf(turn * .019) + .21 * landing + .022 * brake
    var upper: Vector3 = shoulders[i].advance(Vector3(x, side * y, side * z), 40., .91, dt)
    pose("Arm" + key, upper.x, upper.y, upper.z)
    var elbow_phase := phase - lerpf(.31, .23, run)
    var late := side * cos(elbow_phase)
    var across := side * sin(elbow_phase)
    var hold := .5 - .5 * late
    var bend := lerpf(.39 - .098 * late + .091 * across,
                     1.08 - .303 * late + .093 * across, run)
    bend += .016 * sin(elbow_phase * 2. - 1.04) + .059 * push + .057 * brake
    var fold := .21 + .015 * breath + step * (bend - .21) + air * (.335 + .307 * rise)
    var elbow: Vector3 = elbows[i].advance(Vector3(-fold,
        side * (-.045 * step * across - .055 * run * hold),
        side * (.025 - .064 * hold) * step), 33., .90, dt)
    pose("Elbow" + key, _pace_elbow_pitch(i, elbow.x, dt), elbow.y, elbow.z)

    # Delayed forearm load, in radians/s. Moderate wrist counter-bend plus
    # pronation; the original dual-weight wrist remains joined to the cuff.
    var fall: float = clampf(elbows[i].rate.x * .018, -.085, .085)
    var wrist_phase := phase - lerpf(.55, .42, run)
    var drag := side * sin(wrist_phase)
    var ease := side * cos(wrist_phase)
    var carry := .060 + .027 * sin(clock * 2.04 + side)
    carry += step * (.102 * drag - .042 * ease + .018 * sin(2. * wrist_phase)) - fall + .106 * air
    var wrist: Vector3 = wrists[i].advance(Vector3(carry,
        side * (.106 + .128 * step * ease - .018 * step * drag),
        side * (.053 + step * (.077 * drag + .030 * run))), 21., .92, dt)
    pose("Hand" + key, wrist.x, wrist.y, wrist.z)


func _tail_walk_carry(dt: float, speed: float, grounded: bool) -> void:
    if dt <= .000001 or dt > .20:
        _tail_walk_calm = 0.
        _tail_walk_turn_time = 0.
        _tail_steer_carry = 0.
        return
    var angle_rate := absf(_turn_delta) / dt
    var flat := 1. - smoothstep(.07, .28, absf(_step_rise) / dt)
    var loaded_walk := grounded and run < .05 and weight > .92 and speed >= 1.44 and speed <= 1.66 and flat > .80
    if _tail_walk_calm >= .16 and angle_rate >= .65 and grounded:
        _tail_walk_turn_time = .42
    _tail_walk_calm = minf(.24, _tail_walk_calm + dt) if loaded_walk and angle_rate < .60 else 0.
    _tail_walk_turn_time = maxf(0., _tail_walk_turn_time - dt)
    var walk_share := (1. - smoothstep(1.66, 2., speed)) * smoothstep(.74, 1.22, speed)
    # A previously planted carry may finish while the character takes
    # off. No walk turn is admitted in air, and authority then fades with
    # air blend. Cutting it abruptly would pull the fin at the next yaw.
    var support := flat if grounded else (1. - smoothstep(.035, .37, air) if absf(_tail_steer_carry) > .00007 else 0.)
    walk_share *= smoothstep(.74, .93, weight) * (1. - smoothstep(.035, .145, run)) * support
    var steer := _turn_delta * smoothstep(.12, .65, angle_rate) * smoothstep(0., .09, _tail_walk_turn_time)
    # With the exact Tide resting lever, .36 transfers about 17% of the
    # avatar's impulsive planar velocity change into a later follow-through.
    _tail_steer_carry = _tail_steer_carry * exp(-10.8 * dt) - .36 * steer * walk_share
    if absf(_tail_steer_carry) < .00007:
        _tail_steer_carry = 0.
        return
    # Rotate the already-authored middle joint about avatar UP through its
    # own pivot. Preserve inherited height and all local fin articulation.
    var joint: int = bones["TailEnd"]
    var axis := (skeleton.get_bone_global_pose(bones["Tail"]).basis.orthonormalized().transposed() * Vector3.UP).normalized()
    var carried := .145 * tanh(_tail_steer_carry / .145)
    skeleton.set_bone_pose_rotation(joint, Quaternion(axis, carried) * skeleton.get_bone_pose_rotation(joint))


func _follow_tail(rise: float, dt: float, speed: float, grounded: bool) -> void:
    # The measured post-collision velocity is already in avatar coordinates.
    # Take sideways loading from the route, not sightline or a fixed wag loop.
    var cross := clampf(_ground_delta.x / maxf(dt, .001), -3.25, 3.25)
    _trail_load = _trail_load.lerp(Vector2(cross / 3.25, _vertical_rate), 1. - exp(-11. * dt))
    var breath := sin(clock * 2.05)
    var trim := .302 + .180 * weight + .202 * run
    # The broad fin sweeps asymmetrically behind the skirt. Lift its root
    # a little during a loaded pivot before the chain can tuck into the hem.
    var pivot := smoothstep(.60, 2.68, absf(turn))
    var clearance := pivot * (.062 * weight + .056 * smoothstep(.09, .67, push))
    # Tail is towed away from the skirt as gait accelerates. Ease this
    # clearance out once the run pose is carrying the weight on its own.
    var pull := smoothstep(.15, .72, push) * (1. - smoothstep(.75, .995, run))
    var pitch := trim + clearance + .092 * pull + .084 * air * (1.34 - rise) + .043 * push - .43 * landing - .022 * _trail_load.y
    var load := (-.018 * turn - .025 * _trail_load.x) * (.64 + .36 * weight)
    var bend := -.066 + load - .51 * _hip_yaw - .43 * _hip_roll
    var roll := .037 - .68 * _hip_roll - .22 * load + .004 * breath
    var a := tail_root.advance(Vector3(pitch + .006 * breath, bend, roll), 22., 1., dt)
    # Short-range direct balance is carried with the hip. The compliant
    # chain still lags steering; remove only part of the vertical step bob.
    var neutral := .940545 - (.036 + .019 * run) * weight
    var rise_correction := clampf((neutral - _hip_height) * .88, -.048, .049) * (1. - air)
    var swing_cancel := Vector2(_hip_yaw * (.36 - .15 * pivot), _hip_roll * .33)
    pose("Tail", a.x + rise_correction, a.y - swing_cancel.x, a.z - swing_cancel.y)
    var curve := .129 + .036 * weight + .047 * air
    curve += .63 * clampf(a.x - trim, -.14, .14) - .28 * landing - .027 * _trail_load.y
    var b := tail_mid.advance(Vector3(curve,
        -.118 + .68 * (a.y + .066) - .005 * turn, .055 + .57 * (a.z - .037)), 16.7, 1., dt)
    pose("TailEnd", b.x, b.y, b.z)
    _tail_walk_carry(dt, speed, grounded)
    var c := tail_fin.advance(Vector3(.044 + .59 * b.x,
        -.070 + .54 * (b.y + .116), .038 + .70 * (b.z - .055)), 14.4, 1., dt)
    pose("Flukes", c.x, c.y, c.z)


func _soften_grip(step: float, breath: float, dt: float) -> void:
    if not _hand_skin:return
    for i in 2:
        var side := -1. if i == 0 else 1.
        var arm: Follow = shoulders[i]
        var wrist: Follow = wrists[i]
        # Fingers close mainly on the forward recovery, a beat after the elbow.
        # Rest and jog share the midpoint without a derivative kink in either key.
        var in_front := 1. - smoothstep(-.37, .27, arm.angle.x - .019 * wrist.rate.x)
        var rest := .067 + .017 * breath + .009 * sin(clock * 1.37 + side)
        var held := lerpf(.104 + .253 * in_front, .566 + .207 * in_front, run)
        var target := lerpf(rest, held, step) + .017 * air + .22 * landing
        _grip[i] = lerpf(_grip[i], clampf(target, 0., 1.), 1. - exp(-12. * dt))
        # Piecewise cubic Hermite, continuous value and first derivative at
        # the hand-authored half pose; no simultaneous full-morph add.
        var soft := smoothstep(0., .5, float(_grip[i])) * (1. - smoothstep(.5, 1., float(_grip[i])))
        var full := smoothstep(.5, 1., float(_grip[i]))
        _hand_skin.set_blend_shape_value(_soft[i], soft)
        _hand_skin.set_blend_shape_value(_carry[i], full)
