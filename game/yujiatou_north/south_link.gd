extends "res://yujiatou_south/site.gd"
## Only shorten the inherited eastern playtest limit. Do not touch original bridge or safety rails.
var matched_limits:=0
func _build_physics()->void:
    for row:Array in manifest.boxes:
        if row[3]==2 and _v(row[0]).is_equal_approx(Vector3(108.165,3.25,476.)) and _v(row[1]).is_equal_approx(Vector3(.33,7.,738.15)):
            matched_limits+=1
            row[0][2]=624.0
            row[1][2]=442.43
    if matched_limits!=1:push_error("Unrecognized maritime east seam")
    super._build_physics()

func _instances(key:String,transforms:Array)->void:
    var keep:Array=[]
    for t:Array in transforms:
        if t[0]<=108. or t[2]>=408.:keep.append(t)
    if not keep.is_empty():super._instances(key,keep)

func _letters()->void:
    super._letters()
    for t:MeshInstance3D in text_nodes:
        var content:=t.mesh as TextMesh
        var pivot:=t.position+t.basis*content.get_aabb().get_center()
        content.font=preload("res://yujiatou_north/waterline.otf")
        t.position=pivot-t.basis*content.get_aabb().get_center()
