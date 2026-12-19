extends "res://addons/wut_nn/step.gd"
## First test the added sidewalks, with punch-outs for building bases.
var strips:Array=[]
func _coord_list(points:Array)->PackedVector2Array:
    var result:=PackedVector2Array()
    for p in points:result.append(Vector2(p[0],p[1]))
    return result

func setup(player:CharacterBody3D,layout:Dictionary)->void:
    var site=get_parent().campus
    if site.applied:
        for foot in site.study.footways:
            var rim:=_coord_list(foot.rim)
            var holes:Array=[]
            for hole in foot.holes:holes.append(_coord_list(hole))
            strips.append([rim,holes])
    super.setup(player,layout)

func terrain(pos:Vector3)->int:
    if not strips.is_empty() and pos.x>=-173. and pos.x<=111. and pos.z>=-166. and pos.z<=40.:
        var probe:=Vector2(pos.x,pos.z)
        for area_nn in strips:
            if not Geometry2D.is_point_in_polygon(probe,area_nn[0]):continue
            var cut:=false
            for hole in area_nn[1]:
                if Geometry2D.is_point_in_polygon(probe,hole):
                    cut=true
                    break
            if not cut:return 127
    return super.terrain(pos)
