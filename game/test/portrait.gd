extends Node
## Inspect the real skinned mesh under gameplay light. Freeze only for matched angles.
var folder: String
var failures:=0

func shot(view: String) -> void:
    for _i in 6: await get_tree().process_frame
    await RenderingServer.frame_post_draw
    var img:=get_viewport().get_texture().get_image()
    if img.save_png(folder.path_join(view+".png"))!=OK:failures+=1
    print("Portrait ",view," ",img.get_size())

func run(scene: Node) -> void:
    var p = scene.player
    folder=OS.get_environment("WHUT_QA_DIR")
    if folder.is_empty():folder="user://qa"
    DirAccess.make_dir_recursive_absolute(folder)
    for _i in 24:await get_tree().physics_frame
    p.control_enabled=false
    var focus:Vector3=p.position+Vector3(0,1.583,-.03)
    p.camera.fov=32.
    for pair in [["face",0.],["angle",34.],["profile",87.],["crown",167.],["brow",-23.]]:
        var a:=deg_to_rad(pair[1])
        p.camera.global_position=focus+Vector3(sin(a),.024,-cos(a))*.986
        p.camera.look_at(focus)
        await shot(pair[0])
    p.camera.global_position=focus+Vector3(.01,.016,-.85)
    p.camera.look_at(focus)
    p.visual.eyelash.set_shader_parameter("aperture",.003)
    for bone in ["LidR","LidL"]:
        p.visual.skeleton.set_bone_pose_scale(p.visual.bones[bone],Vector3(1.,.003,1.))
    await shot("blink")
    print("END PORTRAIT failures=",failures)
    get_tree().quit(failures)
