extends RefCounted
## Everything in this file acts on the current demo instance. Original resources are read-only.
static func inside(x:float,z:float)->bool:
    return x< -111.6 and z>=8.0 and z<=551.8

static func trim_ground(site:Node,key:String,path:String)->bool:
    var old:Node=site.buildings[key]
    var src:=old.find_children("*","MeshInstance3D",true,false)
    if old is MeshInstance3D:src.append(old)
    var copy:Node=(load("res://yujiatou_west/"+path+".glb") as PackedScene).instantiate()
    var dst:=copy.find_children("*","MeshInstance3D",true,false)
    if copy is MeshInstance3D:dst.append(copy)
    if src.size()!=1 or dst.size()!=1:
        copy.free()
        push_error("Unrecognised ground scene: "+key)
        return false
    var first:MeshInstance3D=src[0]
    var replacement:MeshInstance3D=dst[0]
    if first.mesh.get_surface_count()!=replacement.mesh.get_surface_count() or not first.transform.is_equal_approx(replacement.transform):
        copy.free()
        push_error("Unrecognised terrain layout: "+key)
        return false
    for i in first.mesh.get_surface_count():
        if first.mesh.surface_get_material(i).resource_name!=replacement.mesh.surface_get_material(i).resource_name:
            copy.free()
            push_error("Unexpected surface order: "+key)
            return false
    first.mesh=replacement.mesh
    site._style(first)
    copy.free()
    return true
