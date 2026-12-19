extends Node
## O toggles the atmosphere, not the grade, sun, camera or shadow profile.
## In the released Atlas each entry starts with the selected launch default.
var initial:=OS.get_cmdline_user_args().has("--legacy-sky")
var original:=initial

func _ready()->void:
    get_tree().scene_changed.connect(_on_scene)
    _on_scene()

func _on_scene()->void:
    _apply(initial)

func _apply(old:bool)->void:
    original=old
    # All manual reflection shaders are driven together, not just the nearest pane.
    RenderingServer.global_shader_parameter_set(&"wut_original_sky",original)
    var scene:=get_tree().current_scene
    if not is_instance_valid(scene):return
    var rig=scene.get("lighting")
    if not is_instance_valid(rig):return
    # An actual sky material property invalidates cached sky radiance on change.
    # West switches between two materials on F7; keep both synchronized.
    for material in [rig.sky_material,scene.get("grade_sky")]:
        if material is ShaderMaterial:
            material.set_shader_parameter(&"wut_original_env",original)

func _unhandled_key_input(event:InputEvent)->void:
    if not event is InputEventKey or not event.pressed or event.echo:return
    if event.ctrl_pressed or event.alt_pressed or event.meta_pressed or event.shift_pressed:return
    var key:int=event.physical_keycode if event.physical_keycode!=KEY_NONE else event.keycode
    if key!=KEY_O or get_tree().paused:return
    var scene:=get_tree().current_scene
    if not is_instance_valid(scene):return
    var router:=get_node_or_null("/root/WutCampusHub")
    if router and router.get("busy"):return
    var rig=scene.get("lighting")
    if not is_instance_valid(rig) or not is_instance_valid(rig.sky_material):return
    get_viewport().set_input_as_handled()
    var message:="SKY   ·   CLASSIC   (F7)"
    if rig.cinematic:
        _apply(not original)
        message="SKY   ·   V5" if original else "SKY   ·   S01"
    if rig.has_method("_show_shadow_notice"):rig.call("_show_shadow_notice",message)
    print("WUT ",message)
