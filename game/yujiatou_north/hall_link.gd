extends "res://yujiatou/site.gd"
## Local scene instance only. Remove two old sample limits + exterior-only horizon planting.
## The west test limit remains. Old south's attach_to still verifies/opens its own seam.
var matched_limits:=0
var removed_posts:=0
func _old_belt(x:float,z:float)->bool:
    return x>106. or (z< -66. and x> -115.)
func _build_physics()->void:
    var retained:Array=[]
    for row:Array in manifest.boxes:
        var centre:=_v(row[0])
        var size:=_v(row[1])
        if row[3]==2 and ((centre.is_equal_approx(Vector3(108.165,3.,19.)) and size.is_equal_approx(Vector3(.33,6.5,179.))) or
            (centre.is_equal_approx(Vector3(-2.,3.,-69.165)) and size.is_equal_approx(Vector3(223.,6.5,.33)))):
            matched_limits+=1
            continue
        retained.append(row)
    if matched_limits!=2:
        push_error("Unrecognized heritage limits; refusing partial join")
    else:
        manifest.boxes=retained
    var kept:Array=[]
    for rec:Array in manifest.posts:
        if _old_belt(rec[0],rec[1]):removed_posts+=1
        else:kept.append(rec)
    manifest.posts=kept
    super._build_physics()
func _instances(key:String,transforms:Array)->void:
    var keep:Array=[]
    for t:Array in transforms:
        if not _old_belt(t[0],t[2]):keep.append(t)
    if not keep.is_empty():super._instances(key,keep)
