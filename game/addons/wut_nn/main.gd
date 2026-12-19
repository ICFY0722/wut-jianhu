extends Node3D

const Campus := preload("res://addons/wut_nn/campus.gd")
const Explorer := preload("res://scripts/explorer.gd")
var player := Explorer.new()
var campus := Campus.new()
var sunlight := DirectionalLight3D.new()
var world := WorldEnvironment.new()
var testing := false
var lake := preload("res://scripts/lake.gd").new()
var sound := preload("res://addons/wut_nn/step.gd").new()
var lighting := preload("res://addons/wut_nn/lighting.gd").new()
var guide := preload("res://addons/wut_nn/guide.gd").new()
var walkers := preload("res://scripts/walkers.gd").new()

func _ready() -> void:
    testing = OS.get_cmdline_user_args().has("--qa")
    _light()
    add_child(campus)
    # Gate 2 is visual-only on this exact NN07 visit; older/main atlas views stay stock.
    if scene_file_path=="res://nn07.tscn" and campus.nn_active:
        var gate2_path:="res://addons/wut_gate2/mount.gd"
        if ResourceLoader.exists(gate2_path,"Script"):
            var gate2_script:Script=load(gate2_path)
            if gate2_script!=null and gate2_script.can_instantiate():
                var gate2:Object=gate2_script.new()
                if gate2.has_method("mount"):gate2.call("mount",self,campus,"NN7")
    lighting.connect_materials(campus.style_cache)
    player.test_mode = testing
    for corner in campus.manifest.modes.tunnel.walk_limits:
        player.passage_outline.append(Vector2(corner[0],corner[1]))
    add_child(player)
    if campus.nn_active and (not testing or OS.get_cmdline_user_args().has("--nn-run")):
        player.respawn(Vector3(69.1575,.19,-317.5261),-1.39,-.047)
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
        if not OS.get_cmdline_user_args().has("--tour") or Engine.get_write_movie_path().is_empty():
            AudioServer.set_bus_mute(0,true)
        guide.visible=OS.get_cmdline_user_args().has("--ui")
    if testing:
        call_deferred("_qa")
    else:
        Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func _light() -> void:
    add_child(lighting)
    lighting.build(self)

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
    var runner: Node
    if OS.get_cmdline_user_args().has("--nn-run"):
        runner=preload("res://test/nn07_route.gd").new()
    elif OS.get_cmdline_user_args().has("--southeast"):
        runner = preload("res://test/southeast_run.gd").new()
    elif OS.get_cmdline_user_args().has("--sports"):
        runner = preload("res://test/sports_run.gd").new()
    elif OS.get_cmdline_user_args().has("--zhiyuan"):
        runner = preload("res://test/zhiyuan_run.gd").new()
    elif OS.get_cmdline_user_args().has("--nanhu-west"):
        runner = preload("res://test/boxue_run.gd").new()
    elif OS.get_cmdline_user_args().has("--nanhu"):
        runner = preload("res://test/nanhu_run.gd").new()
    elif OS.get_cmdline_user_args().has("--tour"):
        runner = preload("res://test/tour.gd").new()
    elif OS.get_cmdline_user_args().has("--ui"):
        runner = preload("res://test/interface_test.gd").new()
    elif OS.get_cmdline_user_args().has("--landmarks"):
        runner=preload("res://test/landmarks.gd").new()
    elif OS.get_cmdline_user_args().has("--ridges"):
        runner = preload("res://test/ridges.gd").new()
    elif OS.get_cmdline_user_args().has("--benchmark"):
        runner = preload("res://test/benchmark.gd").new()
    elif OS.get_cmdline_user_args().has("--gait"):
        runner = preload("res://test/gait.gd").new()
    elif OS.get_cmdline_user_args().has("--portrait"):
        runner = preload("res://test/portrait.gd").new()
    elif OS.get_cmdline_user_args().has("--park"):
        runner = preload("res://test/park_run.gd").new()
    elif OS.get_cmdline_user_args().has("--campus"):
        runner = preload("res://test/campus_run.gd").new()
    elif OS.get_cmdline_user_args().has("--route"):
        runner = preload("res://test/route.gd").new()
    else:
        runner = preload("res://test/walkthrough.gd").new()
    runner.process_mode=Node.PROCESS_MODE_ALWAYS
    add_child(runner)
    await runner.run(self)
