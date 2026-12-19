extends Node
## Private SceneTree trial driver. Not a new production autoload.
const TRIAL:=preload("eleven.gd")
const ACTUAL:="res://mafangshan_east.tscn"
const FLAG:="--c07-east-run"
const PINS:={
    "res://mafangshan_east.tscn":"599a576651144d8e1f769020b3edaf322725b6c4abfee35428ff0cfd2a34154e",
    "res://addons/wut_me/me_play.gd":"ed3260dde7e92ddbf1e9ce421da14f0a84dd21c27d2fe93e172fa70e56ea6375",
    "res://addons/wut_me/site_me.json":"1292884ec0881d550af559509d610924ea82484d0e5f2a2b680ad9e81044bd82",
    "res://scripts/explorer.gd":"281b19db416614962874cf194ec5e065306fcf3fa1c251d06d3f6d1727fcb292"
}
var router:Node
var story:Dictionary={"mode":"","completed":0,"visits":0,"marks":[],"pace_at_end":false}
var ledger:Dictionary={"events":[]}
var latest:WeakRef
var iso_font:FontFile
func _ready()->void:
    if not OS.get_cmdline_user_args().has(FLAG):return
    router=get_tree().root.get_node_or_null("WutCampusHub")
    if router and router.has_signal("reached"):router.reached.connect(_arrived)

func _is_exact(id:String,s:Node)->bool:
    if id!="ME" or not is_instance_valid(router) or router.busy or router.active_id!=id:return false
    if not is_instance_valid(s) or get_tree().current_scene!=s or s.scene_file_path!=ACTUAL:return false
    var script:=s.get_script() as Script
    if script==null or script.resource_path!="res://addons/wut_me/me_play.gd":return false
    var n:=0
    for e:Dictionary in router.entries:
        if e.id==id or e.scene==ACTUAL:
            if e.id!=id or e.scene!=ACTUAL:return false
            n+=1
    return n==1

func _arrived(id:String,scene:Node)->void:
    if not _is_exact(id,scene):return
    for i in 24:await get_tree().physics_frame
    if not _is_exact(id,scene) or scene.has_node("C07LastElevenMetres"):return
    for source:String in PINS:
        if not FileAccess.file_exists(source):return
        if FileAccess.get_sha256(source)!=PINS[source]:return
    if not iso_font:
        var f:=FontFile.new()
        var here:String=get_script().resource_path.get_base_dir()
        if f.load_dynamic_font(here.path_join("Practice-SC.otf"))!=OK:return
        iso_font=f
    var trial:=TRIAL.new()
    trial.name="C07LastElevenMetres"
    scene.add_child(trial)
    if trial.try_build(scene,router,story,ledger,iso_font):
        latest=weakref(trial)
    else:
        trial.queue_free()

