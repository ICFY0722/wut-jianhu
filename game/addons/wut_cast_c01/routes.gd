extends RefCounted
## Optional C01 slots in the existing 128-route crowd. No new route or character nodes
## outside walkers.setup; no player callbacks, global signals, groups or persistent state.
const SLOT_IDS := {1:"shen_ke",2:"qiao_yue"}
const FACTORY := "res://cast/campus_actor.gd"

static func spawn(slot: int, route_scale: float) -> Node3D:
    if not SLOT_IDS.has(slot) or route_scale <= .001 or OS.get_cmdline_user_args().has("--legacy-walkers"):
        return null
    if not ResourceLoader.exists(FACTORY) or not ResourceLoader.exists("res://cast/cloth.gdshader"):
        return null
    var factory = load(FACTORY)
    if not factory:
        return null
    var student = factory.create_actor(SLOT_IDS[slot])
    if not student:
        return null
    # Keep each Walker's original transform and heading. The story factory points
    # along -Z, but this legacy route controller advances along +Z. Undo only the
    # per-slot scale: the new model already has its own authored height.
    student.rotation.y = PI
    student.scale = Vector3.ONE/route_scale
    student.set_external_clock(true)
    # Godot enables scripted _process during ready, not construction.
    student.ready.connect(student.set_process.bind(false),Object.CONNECT_ONE_SHOT)
    return student
