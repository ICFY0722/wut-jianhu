extends Node
## Source-only, opt-in C07 startup. Off does not load the figure, fonts, or
## connect an event. No menu, source scene, or input map override.
const FLAG:="--c07-east-run"
const ROUTER:="res://campus_hub/router.gd"
const ROUTER_UID:="uid://c4mgogkismuhd"
const ROUTER_SHA:="3cf0f7f572114e48a21a203aa8a2e8033c05d4e31e3c597f149b885391954061"
const ROOT:="res://addons/wut_optional_c07/"
const PIN:={
    "driver.gd":"503bae0a7b6642fd6ea2a15dcc70643a662d26228d0483010df03e372ee04312",
    "censhan.gd":"1c7a5e865ebf9908024e82194b56089ab328afcbe060101bf680f5bb85f08073",
    "eleven.gd":"bca2f2e325b91c0c043b6def8ed583cf79b35a76e64f7c29da21214d6dd85ea1",
    "floor_map.gd":"7ceb8f305c8beea03fdc9a9396ada53a6f782435b70ab6d7b4f487dcaf627f32",
    "Practice-SC.otf":"2e9793de5721b8749b575ebfbdc7aa3988fc784c35c1ce97ff8a5c6b1eaa8b07"
}
func _ready()->void:
    if not OS.get_cmdline_user_args().has(FLAG):return
    var holder:=get_tree().root
    if get_parent()!=holder or name!="WutC07EastTrial":return
    var hub:=holder.get_node_or_null("WutCampusHub")
    if hub==null or not hub.has_signal("reached") or hub.get_script()==null:return
    if hub.get_script().resource_path!=ROUTER or not FileAccess.file_exists(ROUTER+".uid"):return
    if FileAccess.get_file_as_string(ROUTER+".uid").strip_edges()!=ROUTER_UID:return
    if FileAccess.get_sha256(ROUTER)!=ROUTER_SHA or not is_same(hub.get_script(),load(ROUTER)):return
    for file:String in PIN:
        var path:=ROOT+file
        if not FileAccess.file_exists(path) or FileAccess.get_sha256(path)!=PIN[file]:return
    var code:=load(ROOT+"driver.gd") as Script
    if code==null or code.resource_path!=ROOT+"driver.gd":return
    var driver:Node=code.new()
    driver.name="C07Session"
    add_child(driver)
