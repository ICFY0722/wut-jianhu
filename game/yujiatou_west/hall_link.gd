extends "res://yujiatou_north/hall_link.gd"
const CUT:=preload("res://yujiatou_west/seam.gd")
var west_limits:=0
var west_posts:=0
var west_trees:=0
var clipped:=false

func _ready()->void:
    super._ready()
    clipped=CUT.trim_ground(self,"courts","seam_park")

func _build_physics()->void:
    for row:Array in manifest.boxes:
        if row[3]==2 and _v(row[0]).is_equal_approx(Vector3(-112.165,3.,19.)) and _v(row[1]).is_equal_approx(Vector3(.33,6.5,179.)) and is_zero_approx(row[2]):
            west_limits+=1
            row[0][2]=-31.25
            row[1][2]=78.5
    var keep:Array=[]
    for p:Array in manifest.posts:
        if CUT.inside(p[0],p[1]):west_posts+=1
        else:keep.append(p)
    if west_limits!=1 or west_posts!=37:push_error("Unsupported main-court western seam")
    manifest.posts=keep
    super._build_physics()

func _instances(key:String,transforms:Array)->void:
    var kept:Array=[]
    for t:Array in transforms:
        if CUT.inside(t[0],t[2]):west_trees+=1
        else:kept.append(t)
    if not kept.is_empty():super._instances(key,kept)
