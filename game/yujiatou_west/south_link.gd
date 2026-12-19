extends "res://yujiatou_north/south_link.gd"
const CUT:=preload("res://yujiatou_west/seam.gd")
var west_limits:=0
var west_foliage:=0
var clipped:=false

func _ready()->void:
    super._ready()
    clipped=CUT.trim_ground(self,"streets_south","seam_track")

func _build_physics()->void:
    # Shorten only the old vertical boundary. Do not alter highway barriers, elevation or bridge.
    for row:Array in manifest.boxes:
        if row[3]==2 and _v(row[0]).is_equal_approx(Vector3(-112.165,3.25,476.)) and _v(row[1]).is_equal_approx(Vector3(.33,7.,738.15)) and is_zero_approx(row[2]):
            west_limits+=1
            row[0][2]=698.4375
            row[1][2]=293.275
    if west_limits!=1:push_error("Unsupported south-west seam")
    super._build_physics()

func _instances(key:String,transforms:Array)->void:
    var kept:Array=[]
    for t:Array in transforms:
        if CUT.inside(t[0],t[2]):west_foliage+=1
        else:kept.append(t)
    if not kept.is_empty():super._instances(key,kept)
