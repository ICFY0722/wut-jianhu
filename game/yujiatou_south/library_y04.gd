extends StaticBody3D
## Yujiatou branch library: daylit exterior ONLY. Never cuts a triangle, registers
## an interaction, spawns a character, changes the camera, or fakes an indoor room.
## Heights/widths are art fits to the old library photo, not measured dimensions.
const SRC := "res://yujiatou_south/"
const ART := SRC+"library_y04.glb"
const ORIGINAL := SRC+"w158662297.glb"
const ART_SHA := "777d8c98fd057ad5ad9d6c7d66e1b3d29e4e493924fe61f1e0df9f370f295a43"
const ORIGINAL_SHA := "e1ad69371332bcf9dc25559f93f0de0e3b27786ea01da540b53eb46bcefb0fe3"
const O := Vector3(-21.38893687,0.,467.2210322)
const YAW := 3.1326524797064557
const LOCAL := Transform3D(Basis(Vector3.UP,YAW),O)
const WALL := [34.95162,.009,467.72474,-63.31007,.009,466.84624,-63.31007,25.05,466.84624,
               34.95162,.009,467.72474,-63.31007,25.05,466.84624,34.95162,25.05,467.72474]
const HALF := 6.15
const INNER := 11.25
const CENTER := 12.625
const W := 2.75
const MID := 2.24
const TOP := 4.62
const AXIS := 2.675

static func _vec(a:Array)->Vector3:
    return Vector3(a[0],a[1],a[2])

static func _approved(layout:Dictionary,base:StaticBody3D)->Array:
    # Match exact wall, ground box, contact point, old steps AND the live bodies.
    # In particular don't assume that their child indices stayed put after Y01/Y02.
    if layout.mesh_keys.count("w158662297")!=1 or layout.boxes.size()<8 or layout.signs.is_empty():return []
    if layout.tris.size()<431*9 or base.collision_layer!=1:return []
    for i in WALL.size():
        if absf(float(layout.tris[429*9+i])-WALL[i])>.0002:return []
    var sign:Array=layout.signs[0]
    if sign[0]!="余家头图书馆" or _vec(sign[1]).distance_to(Vector3(-21.36936,4.47,465.03112))>.002 or absf(sign[2]-YAW)>.0001:return []
    var found:Array[CollisionShape3D]=[]
    for i:int in [0,1,2,3,7]:
        var row:Array=layout.boxes[i]
        var h:=.592-.148*i
        var p:=LOCAL*Vector3(0.,h*.5,.2215+.443*i) if i!=7 else Vector3(-2.,-.183,490.36)
        var size:=Vector3(22.18,h,.449) if i!=7 else Vector3(224.2,.366,709.72)
        var angle:=YAW if i!=7 else 0.
        if row[3]!=1 or row[4]!="" or absf(row[2]-angle)>.0001:return []
        if _vec(row[0]).distance_to(p)>.001 or _vec(row[1]).distance_to(size)>.001:return []
        var match_node:CollisionShape3D
        for q in base.get_children():
            if not q is CollisionShape3D or q.disabled or not q.shape is BoxShape3D:continue
            if q.position.distance_to(p)>.001 or q.shape.size.distance_to(size)>.001:continue
            if not q.basis.is_equal_approx(Basis(Vector3.UP,angle)):continue
            if match_node:return []
            match_node=q
        if not match_node:return []
        if i!=7:found.append(match_node)
    return found

static func _fit(obj:Node3D)->bool:
    var meshes:=obj.find_children("*","MeshInstance3D",true,false)
    if meshes.size()!=4:return false
    for record:Array in [
        ["Y04LibraryShell",5,Transform3D.IDENTITY,Vector3(-63.764,.009,466.623),Vector3(35.174,25.05,522.387)],
        ["Y04Flight",4,LOCAL,Vector3(-14.015,-.488,1.285),Vector3(14.015,5.839,8.941)],
        ["Y04Landing",4,LOCAL,Vector3(-6.166,0.,.27),Vector3(6.166,5.843,4.34)],
        ["Y04Screen",5,LOCAL,Vector3(-15.645,.025,-.025),Vector3(15.645,25.054,1.941)]]:
        var node:=obj.find_child(record[0],true,false) as MeshInstance3D
        if not node or not node.mesh or node.mesh.get_surface_count()!=record[1]:return false
        var frame:=node.transform
        var owner_node:=node.get_parent() as Node3D
        while owner_node:
            frame=owner_node.transform*frame
            owner_node=owner_node.get_parent() as Node3D
        var expected:Transform3D=record[2]
        if frame.origin.distance_to(expected.origin)>.001 or not frame.basis.is_equal_approx(expected.basis):return false
        var aabb:=node.get_aabb()
        if aabb.position.distance_to(record[3])>.015 or aabb.end.distance_to(record[4])>.015:return false
    return true

func prepare(layout:Dictionary,base:StaticBody3D)->Node3D:
    var retire:=_approved(layout,base)
    if retire.size()!=4:return null
    # Raw GLBs may be absent in an exported project. Validate imported art as well.
    if FileAccess.file_exists(ORIGINAL) and FileAccess.get_sha256(ORIGINAL)!=ORIGINAL_SHA:return null
    if FileAccess.file_exists(ART) and FileAccess.get_sha256(ART)!=ART_SHA:return null
    if FileAccess.file_exists(ART+".import"):
        var cfg:=ConfigFile.new()
        if cfg.load(ART+".import")!=OK:return null
        var compiled:String=cfg.get_value("remap","path","")
        if compiled=="" or not FileAccess.file_exists(compiled):return null
    if not ResourceLoader.exists(ART,"PackedScene"):return null
    var packed:=load(ART) as PackedScene
    if not packed:return null
    var obj:=packed.instantiate() as Node3D
    if not obj:return null
    if not _fit(obj):
        obj.free()
        return null
    name="LibraryTerrace"
    transform=LOCAL
    _build()
    for q:CollisionShape3D in retire:q.set_deferred("disabled",true)
    return obj

func caption(sign:MeshInstance3D)->void:
    # Reuse the site's existing font and material, no additional texture or decal.
    var glyph:=sign.mesh as TextMesh
    glyph.text="图\n书\n馆"
    glyph.pixel_size=.0123
    glyph.depth=.045
    glyph.material.albedo_color=Color("b38143")
    sign.position=LOCAL*Vector3(-.65,20.20,.511)-sign.basis*glyph.get_aabb().get_center()

func _box(at:Vector3,size:Vector3,axes:=Basis.IDENTITY)->void:
    var box:=BoxShape3D.new()
    box.size=size
    var shape:=CollisionShape3D.new()
    shape.shape=box
    shape.transform=Transform3D(axes,at)
    add_child(shape)

func _run(a:Vector3,b:Vector3)->void:
    # One continuous plane per flight, aligned with centres of rendered treads.
    # Co-rotated edge bands prevent side entry and clipping through the handrail.
    var u:=a.direction_to(b)
    var side:=u.cross(Vector3.UP).normalized()
    var up:=side.cross(u)
    var basis_run:=Basis(u,up,side)
    var length:=a.distance_to(b)
    var p:=(a+b)*.5
    _box(p-up*.215,Vector3(length,.43,W),basis_run)
    for edge:float in [-1.,1.]:
        _box(p+side*(1.31*edge)+Vector3.UP*.59,Vector3(length+.14,1.16,.155),basis_run)

func _build()->void:
    # The old concave wall is still present; the opaque screen sits just in front.
    _box(Vector3(0.,3.743,.248),Vector3(31.25,7.486,.496))
    _box(Vector3(0.,7.922,.97),Vector3(31.18,.92,1.94))
    _box(Vector3(0.,TOP-.351,2.285),Vector3(12.30,.702,4.03))
    _box(Vector3(0.,TOP+.6,4.20),Vector3(12.30,1.20,.262))
    for s:float in [-1.,1.]:
        _box(Vector3(s*4.72,2.145,3.46),Vector3(.508,4.29,.597))
        _box(Vector3(s*4.72,2.145,.988),Vector3(.472,4.29,.496))
        _box(Vector3(s*CENTER,MID*.5,AXIS),Vector3(W,MID,W))
        _run(Vector3(s*CENTER,0.,8.85),Vector3(s*CENTER,MID,4.05))
        _run(Vector3(s*INNER,MID,AXIS),Vector3(s*HALF,TOP,AXIS))
        _box(Vector3(s*13.935,MID+.60,AXIS),Vector3(.165,1.20,W))
        _box(Vector3(s*CENTER,MID+.60,1.365),Vector3(W,1.20,.165))
        _box(Vector3(s*6.086,TOP+.60,.882),Vector3(.162,1.20,1.04))
        _box(Vector3(s*6.086,TOP+.60,4.065),Vector3(.162,1.20,.392))
