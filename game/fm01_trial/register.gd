extends Node
## Optional source trial. No session or observer on a normal launch.
const BRIDGE := "res://fm01_trial/bridge.gd"
const ROUTER := "res://campus_hub/router.gd"
const PINS := {
    ROUTER: "3cf0f7f572114e48a21a203aa8a2e8033c05d4e31e3c597f149b885391954061",
    BRIDGE: "97e08987ab434168b099815eb0b9a9d017c2501104ba897df81c39f9f182e081",
    "res://fm01_trial/plaza.gd": "7429922a065b22b556954de710e88cb3334954ff0adcbfff1343673b0d57be3e",
    "res://fm01_trial/flow.gdshader": "b122379ec60a13a7da8054d113cfb87c0077ba59f7c04bc0769c399247ca2b35"
}
func _ready()->void:
    if not OS.get_cmdline_user_args().has("--fm01"):return
    var router:=get_node_or_null("/root/WutCampusHub")
    if not router or not router.get_script() or router.get_script().resource_path!=ROUTER:return
    for path:String in PINS:
        if not FileAccess.file_exists(path) or FileAccess.get_sha256(path)!=PINS[path]:return
    var source:=load(BRIDGE) as Script
    if not source or not source.can_instantiate():return
    var session:=source.new() as Node
    session.name="FM01Session"
    add_child(session)
