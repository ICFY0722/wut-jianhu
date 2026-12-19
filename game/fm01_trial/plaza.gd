extends MeshInstance3D
## FM01, an opt-in source experiment after a real MW (3) arrival.
## Replaces only the twelve original visual streams, not the plaza, sculpture,
## pool, pedestal, GPU profile, or collision. Not a claim of normal operating hours.
const FLOW := "res://fm01_trial/flow.gdshader"
const FLOW_SHA := "b122379ec60a13a7da8054d113cfb87c0077ba59f7c04bc0769c399247ca2b35"
const MW := "res://mafangshan_west.tscn"
const SCENE := "res://addons/wut_mw/scene.gd"
const SITE := "res://addons/wut_mw/site.gd"
const STOCK := "res://art/site/mw_detail.glb"
const BODY := "res://world/mw/scene.json"
const JET := "res://addons/wut_mw/water_jet.gdshader"
const PINS := {
    MW:"18f34bf175579d7256d62be8bc42293e10abf7e48e4ffcabce078fc6d8109bb3",
    SCENE:"008af245e46e0a216bf4daddf5f1c7f4122ed6cbe32870c7e61c5d25a075484b",
    SITE:"74b7ab48dc41bbf684693ca81aeca7bf04715d9164895c1d3672d0a1ccee0b2a",
    STOCK:"6fca4a9000e264a18bb164be22e1c22d2ca3a4761d6e872ec4f2dbce86937db4",
    BODY:"fb597e9ec8af386d56500f0a850fefb32b2f0d96e284b93499345af4e0b7c407",
    JET:"40e9d86ba1a2a117e16f79e20127b7bb607fb557a1bc0d7c407096c4ff4004ea"
}
const ORIGIN := Vector3(-20.1316,0.,-56.5314)
const COUNT := 24
const STEPS := 22
const SIDES := 5
const SLOT := 4
var donor:MeshInstance3D
var before:Material
var removed:StandardMaterial3D

func install(hub,scene)->bool:
    if donor or not OS.get_cmdline_user_args().has("--fm01"):return false
    if not is_instance_valid(hub) or hub.busy or hub.active_id!="MW":return false
    if not is_instance_valid(scene) or not scene.is_inside_tree() or scene.get_tree().current_scene!=scene:return false
    if scene.scene_file_path!=MW or not scene.get_script() or scene.get_script().resource_path!=SCENE:return false
    var site=scene.get("campus")
    if not is_instance_valid(site) or not site.get_script() or site.get_script().resource_path!=SITE or site.get_parent()!=scene or site.has_node("FM01"):return false
    if site.data.get("zone")!="MW" or not site.global_transform.is_equal_approx(Transform3D.IDENTITY):return false
    if not site.data.has("plaza_centre_local_xz") or site.data.plaza_centre_local_xz!=[-20.1316,-56.5314]:return false
    for path:String in PINS:
        if not FileAccess.file_exists(path) or FileAccess.get_sha256(path)!=PINS[path]:return false
    if not FileAccess.file_exists(FLOW) or FileAccess.get_sha256(FLOW)!=FLOW_SHA:return false
    var root_node:Node3D=site.get_node_or_null("mw_detail")
    if not root_node or root_node.scene_file_path!=STOCK:return false
    var m:=root_node.get_node_or_null("mw_detail") as MeshInstance3D
    if not m or not m.visible or m.material_override or m.material_overlay or not m.global_transform.is_equal_approx(Transform3D.IDENTITY):return false
    if not m.mesh or m.mesh.get_surface_count()!=6:return false
    if m.mesh.surface_get_array_len(SLOT)!=1140 or m.mesh.surface_get_array_index_len(SLOT)!=4680:return false
    var jet:=m.get_surface_override_material(SLOT) as ShaderMaterial
    if not jet or not jet.shader or jet.shader.resource_path!=JET or jet.resource_name!="mwjet" or site.all_materials.get("mwjet")!=jet:return false
    var points:PackedVector3Array=m.mesh.surface_get_arrays(SLOT)[Mesh.ARRAY_VERTEX]
    var hi:=-INF
    var lo:=INF
    for p in points:
        if not p.is_finite():return false
        var radius:=Vector2(p.x-ORIGIN.x,p.z-ORIGIN.z).length()
        if radius<1.37 or radius>2.39:return false
        hi=maxf(hi,p.y);lo=minf(lo,p.y)
    if absf(hi-2.5974)>.005 or absf(lo-.318)>.005:return false
    var flow:=load(FLOW) as Shader
    if not flow or flow.get_mode()!=Shader.MODE_SPATIAL:return false
    var film:=ShaderMaterial.new()
    film.shader=flow
    film.resource_name="FM01 Water"
    var arcs:=_make()
    if not arcs or arcs.get_surface_count()!=1 or not arcs.get_aabb().has_volume():return false
    arcs.surface_set_material(0,film)
    name="FM01"
    position=ORIGIN
    mesh=arcs
    cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    gi_mode=GeometryInstance3D.GI_MODE_DISABLED
    # Keep the large donor mesh untouched, including the prism-hall tread provider.
    # The original water slot is local to this instance. No duplicate visible arcs.
    var quiet:=StandardMaterial3D.new()
    quiet.resource_name="FM01 replaced original streams"
    quiet.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
    quiet.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
    quiet.depth_draw_mode=BaseMaterial3D.DEPTH_DRAW_DISABLED
    quiet.albedo_color=Color(0.,0.,0.,0.)
    quiet.disable_receive_shadows=true
    quiet.disable_fog=true
    donor=m;before=jet;removed=quiet
    donor.set_surface_override_material(SLOT,removed)
    return true

func _exit_tree()->void:
    if is_instance_valid(donor) and donor.mesh and donor.mesh.get_surface_count()==6 and donor.get_surface_override_material(SLOT)==removed:
        donor.set_surface_override_material(SLOT,before)
    donor=null
    before=null
    removed=null

func _make()->ArrayMesh:
    # 24 artistic streams, each starting AND landing on the existing y=.72
    # upper stone face. The actual WHUT tour shows a high inward spray; head,
    # velocity, count and width are not surveyed dimensions.
    var xyz:=PackedVector3Array()
    var normals:=PackedVector3Array()
    var tex:=PackedVector2Array()
    var idx:=PackedInt32Array()
    for k in COUNT:
        var a:=TAU*(float(k)+.13)/COUNT
        var ray:=Vector3(cos(a),0.,sin(a))
        var east:=Vector3(-ray.z,0.,ray.x)
        var seed:=fposmod(float(k)*.61803398875+.183,1.)
        var rise:=3.92+.146*sin(2.39996*k+.24)+.053*cos(k*1.61)
        var start:=1.808+.042*cos(1.536*k)
        var end:=.939+.035*sin(2.198*k+.93)
        for j in STEPS+1:
            var u:=2.*j/STEPS-1.
            var t:=.5+.5*signf(u)*pow(absf(u),1.47)
            var center:=ray*lerpf(start,end,t)+Vector3.UP*(.710+4.*rise*t*(1.-t))
            var tang:=ray*(end-start)+Vector3.UP*(4.*rise*(1.-2.*t))
            var axis:=tang.normalized().cross(east).normalized()
            var wet:=smoothstep(.025,.36,t)*(1.-smoothstep(.70,1.,t))
            var halfwidth:=.012+.020*wet+.004*t
            # Bound the radial width by curvature at the tight parabolic tip.
            var rho:=pow(tang.length(),3.)/(8.*rise*(start-end))
            var thickness:=minf(halfwidth,.49*rho)
            var base:=xyz.size()
            for s in SIDES:
                var theta:=TAU*s/SIDES
                var direction:=east*cos(theta)*halfwidth+axis*sin(theta)*thickness
                xyz.append(center+direction)
                normals.append((east*cos(theta)/halfwidth+axis*sin(theta)/thickness).normalized())
                tex.append(Vector2(t,seed))
                if j>0:
                    var m:=base+s
                    var n:=base+(s+1)%SIDES
                    # Godot takes clockwise front faces. Normals point outward.
                    idx.append_array(PackedInt32Array([m-SIDES,m,n,n,n-SIDES,m-SIDES]))
    var buffers:=[]
    buffers.resize(Mesh.ARRAY_MAX)
    buffers[Mesh.ARRAY_VERTEX]=xyz
    buffers[Mesh.ARRAY_NORMAL]=normals
    buffers[Mesh.ARRAY_TEX_UV]=tex
    buffers[Mesh.ARRAY_INDEX]=idx
    var result:=ArrayMesh.new()
    result.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,buffers)
    return result
