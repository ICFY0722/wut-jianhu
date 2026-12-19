extends RefCounted
## Small mounting plates on the two asymmetric gate beams.
## Keep the original scene and baked label data unchanged; this is a local art layer.
## +Z faces the reader. Clearances are in metres. No collision or visual depth override.
const SIGN_PREFIX:="official_circulation_"
const METAL:=Color("a58253")
const GLEAM:=Color("d5b078")
const EDGE:=Color("5d5747")
const INK:=Color("20393d")
static func _v(b:SurfaceTool,pos:Vector3,n:Vector3,tint:Color)->void:
    b.set_color(tint)
    b.set_normal(n)
    b.add_vertex(pos)
static func _tri(b:SurfaceTool,a:Vector3,p:Vector3,q:Vector3,n:Vector3,tint:Color)->void:
    _v(b,a,n,tint)
    _v(b,p,n,tint)
    _v(b,q,n,tint)
static func _ring(x:float,y:float,r:float,z:float)->PackedVector3Array:
    var a:=PackedVector3Array()
    for i in 4:
        var base:=Vector3((x-r)*(1 if i==0 or i==3 else -1),(y-r)*(1 if i<2 else -1),z)
        for j in 5:
            var theta:float=(float(i)+float(j)*.25)*PI*.5
            a.append(base+Vector3(cos(theta)*r,sin(theta)*r,0.))
    return a
static func _link(b:SurfaceTool,a:PackedVector3Array,d:PackedVector3Array,tint:Color)->void:
    for i in a.size():
        var j:=(i+1)%a.size()
        var n:Vector3=(a[j]-a[i]).cross(d[i]-a[i]).normalized()
        _tri(b,a[i],d[i],a[j],n,tint)
        _tri(b,a[j],d[i],d[j],n,tint)
static func _plate()->ArrayMesh:
    var b:=SurfaceTool.new()
    b.begin(Mesh.PRIMITIVE_TRIANGLES)
    var mat:=StandardMaterial3D.new()
    mat.resource_name="Gate · brushed edge and enamel"
    mat.vertex_color_use_as_albedo=true
    mat.vertex_color_is_srgb=true
    mat.metallic=.27
    mat.roughness=.55
    b.set_material(mat)
    var back:=_ring(.91,.169,.031,-.055)
    var side:=_ring(.91,.169,.031,-.009)
    var rim:=_ring(.904,.163,.025,0.)
    var inset:=_ring(.89,.149,.018,0.)
    var face:=_ring(.887,.146,.015,-.003)
    _link(b,back,side,EDGE)
    _link(b,side,rim,GLEAM)
    _link(b,rim,inset,METAL)
    _link(b,inset,face,EDGE)
    for i in face.size():
        var j:=(i+1)%face.size()
        _tri(b,Vector3(0,0,-.003),face[j],face[i],Vector3.BACK,INK)
        _tri(b,Vector3(0,0,-.055),back[i],back[j],Vector3.FORWARD,EDGE)
    var mesh:=b.commit()
    mesh.resource_name="East rain shelter · inset wayfinding plaque"
    return mesh
static func mount(site:Node3D)->int:
    var gate:Dictionary=site.frontage.gate
    var o:=Vector3(gate.raw_gate_link_point[0],0.,gate.raw_gate_link_point[1])
    var axis:=Vector3(gate.axis[0],0.,gate.axis[2]).normalized()
    var side:=Vector3(-axis.z,0.,axis.x)
    var shared:=_plate()
    var n:=0
    for label:Label3D in site.find_children("*","Label3D",true,false):
        if not str(label.get_meta("evidence","")).begins_with(SIGN_PREFIX) or label.has_meta("hub04_tablet"):continue
        var v:float=(label.position-o).dot(side)
        if absf(absf(v)-6.92)>.02:continue
        # Gate beam front: centre - 3 pitches - half the 98 mm beam depth.
        var front:float=(8.52 if v>0. else 9.075)-.049
        var origin:=o+side*v+axis*(front-.045)+Vector3.UP*3.677
        var plate:=MeshInstance3D.new()
        plate.name="WayfindingSouth" if v>0. else "WayfindingNorth"
        plate.mesh=shared
        plate.transform=Transform3D(label.basis,origin)
        plate.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_ON
        site.add_child(plate)
        label.position=origin-axis*.008
        label.set_meta("hub04_tablet",plate.name)
        n+=1
    return n
