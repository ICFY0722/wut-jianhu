extends Node3D
## Launch this additive study directly; the original Hub entry and campuses remain intact.
var player := preload("res://addons/wut_ng08/player.gd").new()
var campus := preload("res://addons/wut_ng08/site.gd").new()
var sunlight := DirectionalLight3D.new()
var world := WorldEnvironment.new()
var testing := false
var lake := preload("res://scripts/lake.gd").new()
var sound := preload("res://addons/wut_ng08/steps.gd").new()
var lighting := preload("res://addons/wut_ml07/lighting.gd").new()
var guide := preload("res://addons/wut_ng08/map.gd").new()
var walkers := preload("res://scripts/walkers.gd").new()

func _ready() -> void:
    testing = OS.get_cmdline_user_args().has("--qa")
    add_child(lighting)
    lighting.build(self)
    add_child(campus)
    lighting.connect_materials(campus.style_cache)
    player.test_mode = testing
    for corner in campus.manifest.modes.tunnel.walk_limits:
        player.passage_outline.append(Vector2(corner[0],corner[1]))
    if campus.gate_applied:
        for at in campus.district.sector:player.north_area.append(Vector2(at[0],at[1]))
    add_child(player)
    if campus.applied:
        if campus.gate_applied:
            player.respawn(campus._v(campus.district.entry),campus.district.direction[0],campus.district.direction[1])
        else:player.respawn(campus._v(campus.study.entry),-.14,-.032)
        if not OS.get_cmdline_user_args().has("--classic"):
            lighting.set_time(1,true)
    add_child(lake)
    lake.setup(player.camera,campus.style_cache.lake)
    add_child(sound)
    sound.setup(player,campus.manifest)
    add_child(walkers)
    walkers.setup(player)
    lighting.connect_people(player.visual,walkers)
    var canvas:=CanvasLayer.new()
    canvas.name="Interface"
    add_child(canvas)
    canvas.add_child(guide)
    guide.setup(self)
    sound.process_mode=Node.PROCESS_MODE_ALWAYS
    if testing:
        AudioServer.set_bus_mute(0,true)
        call_deferred("_qa")
    else:
        Input.mouse_mode=Input.MOUSE_MODE_CAPTURED

func set_detail(enabled:bool) -> void:
    lighting.detail(enabled)
    lake.quality=enabled
    get_viewport().msaa_3d=Viewport.MSAA_4X if enabled else Viewport.MSAA_DISABLED

func inside_festival()->bool:
    var v:=Vector2(player.position.x,player.position.z)
    for at in [Vector3(-20.81,26.92,1.18),Vector3(21.13,27.75,.74)]:
        var p:Vector2=(v-Vector2(at.x,at.y))/(Vector2(7.68,2.84)*at.z+Vector2(.7,.7))
        if p.length_squared()<1.:return true
    return false

func _qa() -> void:
    if not campus.gate_applied or not OS.get_cmdline_user_args().has("--ng08-run"):
        push_error("Cannot run: NG08 requires the pinned layout and --ng08-run.")
        get_tree().quit(2)
        return
    var runner:Node=load("res://addons/wut_ng08/walk.gd").new()
    runner.process_mode=Node.PROCESS_MODE_ALWAYS
    add_child(runner)
    await runner.run(self)
