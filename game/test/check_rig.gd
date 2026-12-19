extends SceneTree
func _initialize():
    var obj = load("res://art/player/tide.glb").instantiate()
    root.add_child(obj)
    obj.print_tree_pretty()
    var rig = obj.find_children("*","Skeleton3D")[0]
    assert(rig.get_bone_count()==38)
    print(rig.get_bone_count())
    for i in range(rig.get_bone_count()):
        print(rig.get_bone_name(i), ": ",rig.get_bone_rest(i))
    for o in obj.find_children("*","MeshInstance3D"):
        for i in o.mesh.get_surface_count():print(o.mesh.surface_get_material(i).resource_name)
    obj.free()
    quit()
