extends Node
## Isolated FM01 source test. Register as a separate reached subscriber in
## a QA scene tree only. No edits to project, renderer, routers or base scenes.
const SCRIPT:="res://fm01_trial/plaza.gd"
const SIGNATURE:="7429922a065b22b556954de710e88cb3334954ff0adcbfff1343673b0d57be3e"
var hub
func _ready()->void:
    if not OS.get_cmdline_user_args().has("--fm01"):return
    hub=get_tree().root.get_node_or_null("WutCampusHub")
    if is_instance_valid(hub) and hub.has_signal("reached"):hub.reached.connect(_at)
func _at(id:String,play:Node)->void:
    if id!="MW" or not is_instance_valid(play) or hub.busy or hub.active_id!=id or get_tree().current_scene!=play:return
    if not FileAccess.file_exists(SCRIPT) or FileAccess.get_sha256(SCRIPT)!=SIGNATURE:return
    var source:=load(SCRIPT) as Script
    if not source or not source.can_instantiate():return
    var visitor=source.new()
    if visitor.install(hub,play):play.campus.add_child(visitor)
    else:visitor.free()
