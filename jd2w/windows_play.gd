extends SceneTree
## Sole Windows source preview: ordinary Atlas UI; exact N04e only.
const REV:="6b1d9928daae3867beddb1110a99468b4b09cf34"
const EXE:="8c7728414c31641c0ce9411dc0e00f2f06915890d7fbf94e63b6592379ee491c"
const ENTRY:="b58651f35d6c2bca749e1edc9ec314f6ae087e6a9b85859a77784378dd25550d"
const CUT:="c4960387f8598c613f23a38bb8c7523044f6a4cfbc9d68b8457b880e72ee3122"
const R2P:="45ddc3d167c1ae8674f84c3be9e64234ba9c34cfac13a9f1414d1385f24e92ab"
const FLAG:="--n04-private"
const SCHEMA:="wut-jianhu-jd2w-windows-native-target/v1"
const DENY:=["llvmpipe","lavapipe","swiftshader","softpipe","software","microsoft basic","warp"]
var h:Node
var author:Script
var book_author:Script
var book:WeakRef
var door:WeakRef
var old_scene:WeakRef
var mounted:=0
func _initialize()->void:boot.call_deferred()
func no(reason:String)->void:
    print("JD2W_PLAY_REFUSED ",reason)
    quit(95)
func boot()->void:
    if OS.get_name()!="Windows" or not OS.has_feature("x86_64"):
        no("native-win64-only");return
    var v:=Engine.get_version_info()
    var box:=OS.get_environment("JD2W_SESSION").simplify_path()
    var actual:=OS.get_user_data_dir().simplify_path()
    var expected:=OS.get_environment("JD2W_EXPECTED_USER").simplify_path()
    var mode:=OS.get_environment("JD2W_MODE")
    if v.hash!=REV or v.string!="4.8-stable (official)" or FileAccess.get_sha256(OS.get_executable_path())!=EXE or not mode in ["on","off"] or box.is_empty() or expected.is_empty() or expected!=actual or actual!=OS.get_environment("APPDATA").replace("\\","/").simplify_path()+"/Godot/app_userdata/WHUT Open World" or not actual.begins_with(box+"/Roaming/"):
        no("exact-engine-private-profile");return
    if OS.get_environment("LOCALAPPDATA").replace("\\","/").simplify_path()!=box+"/Local" or OS.get_environment("TEMP").replace("\\","/").simplify_path()!=box+"/Temp" or OS.get_environment("TMP").replace("\\","/").simplify_path()!=box+"/Temp":
        no("unexpected-process-local-state");return
    var actual_flags:=Array(OS.get_cmdline_user_args())
    if actual_flags!=([FLAG] if mode=="on" else []):
        no("exact-switch-only");return
    var ev:=OS.get_environment("JD2W_PROOF")
    var stamp:=OS.get_environment("JD2W_PROOF_SHA")
    if ev.is_empty() or stamp.length()!=64 or FileAccess.get_sha256(ev)!=stamp:
        no("missing-scope-native-win-proof");return
    var cert:Variant=JSON.parse_string(FileAccess.get_file_as_string(ev))
    if not cert is Dictionary or cert.get("schema")!=SCHEMA or cert.get("status")!="QUALIFIED_JD2W_PREVIEW" or cert.get("platform")!="Windows" or cert.get("engine_sha256")!=EXE or cert.get("engine_hash")!=REV or not cert.get("probe") is Dictionary or cert.probe.get("n04_detached_cut")!=true or cert.probe.get("original_author")!={"entry.gd":ENTRY,"cut.gd":CUT} or cert.probe.get("atlas_started")!=false:
        no("qualification-not-for-this-door");return
    var r2_probe:Variant=cert.probe.get("r2_resources")
    if cert.probe.get("r2_author_sha256")!=R2P or not r2_probe is Dictionary or r2_probe.get("platform")!="Windows" or r2_probe.get("ok")!=true or r2_probe.get("game_route_played")!=false:
        no("missing-independent-r2-native-readback");return
    if str(cert.get("game","")).replace("\\","/").simplify_path()!=ProjectSettings.globalize_path("res://").trim_suffix("/").simplify_path():
        no("not-the-imported-private-project");return
    var method:=RenderingServer.get_current_rendering_method()
    var driver:=RenderingServer.get_current_rendering_driver_name()
    var gpu:=RenderingServer.get_video_adapter_name().strip_edges()
    var kind:=RenderingServer.get_video_adapter_type()
    if method!="forward_plus" or driver!="vulkan" or DisplayServer.get_name().to_lower()!="windows" or RenderingServer.get_rendering_device()==null or kind not in [RenderingDevice.DEVICE_TYPE_INTEGRATED_GPU,RenderingDevice.DEVICE_TYPE_DISCRETE_GPU] or gpu.is_empty() or gpu!=cert.probe.adapter or int(kind)!=int(cert.probe.device_type):
        no("different-physical-vulkan-adapter");return
    for word:String in DENY:
        if gpu.to_lower().contains(word):
            no("software-device");return
    var base:String=get_script().resource_path.get_base_dir()
    if FileAccess.get_sha256(base+"/n04/entry.gd")!=ENTRY or FileAccess.get_sha256(base+"/n04/cut.gd")!=CUT or FileAccess.get_sha256(base+"/ink_r2.gd")!=R2P:
        no("frozen-author-byte-mismatch");return
    if mode=="on":
        author=load(base+"/n04/entry.gd") as Script
        book_author=load(base+"/ink_r2.gd") as Script
        if author==null or book_author==null or not author.can_instantiate() or not book_author.can_instantiate():
            no("author-source-load-failed");return
    h=root.get_node_or_null("WutCampusHub")
    if h==null or not h.has_signal("reached"):
        no("stock-router-missing");return
    if mode=="on":h.reached.connect(reached)
    root.content_scale_aspect=Window.CONTENT_SCALE_ASPECT_KEEP
    if change_scene_to_file("res://campus_hub/hub.tscn")!=OK:
        no("stock-atlas-failed");return
    print("JD2W_PLAY READY ",mode," stock atlas; target Atlas1, M→5 R2 and M→7 N04e")
func reached(id:String,s:Node)->void:
    if id!="NN" or not is_instance_valid(s) or s!=current_scene:return
    await physics_frame
    if not is_instance_valid(s) or s!=current_scene or h.busy or h.active_id!="NN":return
    if s.scene_file_path!="res://main.tscn" or h.entry("NN").get("number")!=1 or s.has_node("N04e_only") or s.has_node("JianhuWindowInk") or (book!=null and book.get_ref()!=null) or (door!=null and door.get_ref()!=null) or (old_scene!=null and old_scene.get_ref()!=null):
        no("strict-scope-or-old-scene-not-unloaded");return
    var note:Node3D=book_author.new()
    if not note.bind(s,h):
        note.free()
        no("original R2 bind refused");return
    # The original author calls _safe again on approach. Evaluating it now
    # can deny both before a visible split outcome, without new motion/input.
    if not note._safe():
        note.free()
        no("original R2 pavers / standing area refused");return
    var node:Node3D=author.new()
    if not node.mount(s,h):
        var why:String=str(node.why)
        node.free()
        note.free()
        no("original N04e refused "+why);return
    door=weakref(node)
    book=weakref(note)
    old_scene=weakref(s)
    mounted+=1
    print("JD2W_PLAY R2 + N04e scoped under their original author guards #",mounted)
