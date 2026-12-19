extends "res://scripts/boxue_entry.gd"
## MG01. The building has its own, strictly scoped record and mesh group.
## Shared leaf motion, prompt gating, lights, pause and teardown remain BX01.
## This opens one playable interpretation of the foreground public hall only.
const SPEC := preload("res://scripts/management_profile.gd").ENTRY

func _valid(layout:Dictionary)->bool:
    if not layout.has("boxes") or not layout.has("signs") or not layout.has("modes"):return false
    var pins:Array=layout.modes.get("boxue",{}).get("landmarks",[])
    if pins.size()<=SPEC.pin or layout.signs.size()<=SPEC.plate[0]:return false
    var door:Dictionary=pins[SPEC.pin]
    if door.get("osm",-1)!=SPEC.osm or door.get("label","")!=SPEC.label:return false
    if absf(door.get("yaw",99.)-SPEC.yaw)>.00001:return false
    for pair:Array in [["door",SPEC.origin],["approach",SPEC.entry]]:
        var pos=door.get(pair[0])
        if not pos is Array or pos.size()!=3 or _v(pos).distance_to(_v(pair[1]))>.0003:return false
    var original:Array=SPEC.plate[1]
    var sign_data:Array=layout.signs[SPEC.plate[0]]
    if sign_data.size()!=original.size():return false
    if _v(sign_data[1]).distance_to(_v(original[1]))>.0003 or absf(sign_data[4]-original[4])>.00001:return false
    for i:int in [0,2,3,5,6]:
        if sign_data[i]!=original[i]:return false
    for r:Array in SPEC.sealed+SPEC.posts:
        if not _match_box(layout.boxes,r):return false
    source=load(ASSET) as PackedScene
    if not source:return false
    var st:=source.get_state()
    var found:Dictionary={}
    for i in st.get_node_count():
        var key:=str(st.get_node_name(i))
        if key in SPEC.meshes:
            if found.has(key) or st.get_node_type(i)!=&"MeshInstance3D":return false
            found[key]=true
    return found.size()==4

func prepare(layout:Dictionary)->void:
    name="ManagementEntrance"
    if not _valid(layout):
        source=null
        push_warning("MG01: unexpected management entrance or source. Retained closed walls.")
        return
    var gate:=Gate.new()
    gate.name=SPEC.id
    gate.spec=SPEC
    gate.rotation.y=SPEC.yaw
    gate.position=_v(SPEC.origin)
    gate.shell.name="Foreground"
    gate.add_child(gate.shell)
    add_child(gate)
    doors.append(gate)
    for r:Array in SPEC.boxes:
        _block(gate.shell,_v(r),Vector3(r[3],r[4],r[5]),r[6])
    for r:Array in SPEC.slopes:_flight(gate.shell,r)
    for r:Array in SPEC.columns:
        var cylinder:=CylinderShape3D.new()
        cylinder.radius=r[3]
        cylinder.height=r[4]
        var shape:=CollisionShape3D.new()
        shape.position=_v(r)
        shape.shape=cylinder
        gate.shell.add_child(shape)
    for outline:Array in SPEC.rocks:
        var pts:=PackedVector3Array()
        for xyz:Array in outline:pts.append(_v(xyz))
        var rock:=ConvexPolygonShape3D.new()
        rock.points=pts
        rock.margin=.002
        var shape:=CollisionShape3D.new()
        shape.shape=rock
        gate.shell.add_child(shape)
    # In-memory patch only, no reindexing and no collision-layer change.
    for parts:Array in SPEC.sealed:
        var row:Array=layout.boxes[parts[0]]
        row[0]=parts[2][0].duplicate()
        row[1]=parts[2][1].duplicate()
    layout.signs[SPEC.plate[0]]=SPEC.plate[2].duplicate(true)
    var mark:Dictionary=layout.modes.boxue.landmarks[SPEC.pin]
    mark.door=SPEC.door.duplicate()
    mark.geometry="MG01: photographed exterior and hall motifs. Dimensions, route and foreground layout are gameplay estimates."
    active=true

func finish(obj:Node)->void:
    if not active:return
    # The shared teaching scene owns BX01 and both moving pairs initially.
    # The four management meshes belong to this component from now on;
    # their authored bind transform already uses campus space.
    super(obj)
    for i:int in [0,1]:
        var mesh:=obj.find_child(SPEC.meshes[i],true,false) as MeshInstance3D
        mesh.owner=null
        mesh.get_parent().remove_child(mesh)
        add_child(mesh)
        if i==1:
            # The campus lamp shader warms white fixtures at dusk. Screens
            # must stay blue, so only their dedicated surface is unshaded.
            for slot in mesh.mesh.get_surface_count():
                var mat:=mesh.get_active_material(slot)
                if not mat or mat.resource_name!="MGDisplay":continue
                var blue:=StandardMaterial3D.new()
                blue.resource_name="MGDisplay"
                blue.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
                blue.vertex_color_use_as_albedo=true
                mesh.set_surface_override_material(slot,blue)
    for t:Array in SPEC.trees:
        var tree_asset:=load("res://art/props/"+t[0]+".glb") as PackedScene
        var tree:=tree_asset.instantiate() as Node3D
        tree.position=Vector3(t[1],.009,t[2])
        tree.scale=Vector3(t[3],t[4],t[3])
        tree.rotation.y=t[5]
        get_parent()._style(tree)
        doors[0].add_child(tree)

func _physics_process(dt:float)->void:
    # A map jump to another campus/entrance releases this mix immediately.
    if mix_last>0. and _live() and has_mixer and doors[0].global_position.distance_squared_to(game.player.global_position)>DISTANCE*DISTANCE:
        mix_last=0.
        game.sound.room_mix=0.
    super(dt)
