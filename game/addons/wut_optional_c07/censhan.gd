extends Node3D
## Original stylized study model. Neither Tide nor XiaoLi is used.
const FOOT_FLOOR:=preload("floor_map.gd")
static var stock_render_calibrated:=false
static var stock_render_checked:=false
var floor_fades:Array[float]=[0.,0.]

var palette:Dictionary={}
var chest:Node3D
var head:Node3D
var upper:Array[Node3D]=[]
var fore:Array[Node3D]=[]
var hips:Array[Node3D]=[]
var knees:Array[Node3D]=[]
var wrist_lamp:MeshInstance3D
var watch:MeshInstance3D
var run_meter:=0.
var tick:=0.
var mix_run:=0.
# The B-return reminder only. Authored geometry and gait are untouched.
var return_watch_u:=0.

func tint(hex:String)->StandardMaterial3D:
    if palette.has(hex):return palette[hex]
    var m:=StandardMaterial3D.new()
    m.albedo_color=Color(hex)
    m.roughness=.82
    palette[hex]=m
    return m

func mesh(tag:String, p:Node3D, shape:Mesh, at:Vector3, hex:String)->MeshInstance3D:
    var a:=MeshInstance3D.new()
    a.name=tag
    a.mesh=shape
    a.material_override=tint(hex)
    a.position=at
    p.add_child(a)
    return a

func sphere(tag:String,p:Node3D,at:Vector3,sz:Vector3,hex:String)->MeshInstance3D:
    var primitive:=SphereMesh.new()
    primitive.radius=1.
    primitive.height=2.
    primitive.radial_segments=16
    primitive.rings=9
    var a:=mesh(tag,p,primitive,at,hex)
    a.scale=sz
    return a

func box(tag:String,p:Node3D,at:Vector3,s:Vector3,hex:String)->MeshInstance3D:
    var primitive:=BoxMesh.new()
    primitive.size=s
    return mesh(tag,p,primitive,at,hex)

func joint(tag:String,p:Node3D,at:Vector3)->Node3D:
    var a:=Node3D.new()
    a.name=tag
    a.position=at
    p.add_child(a)
    return a

func smooth_profile(tag:String,p:Node3D,at:Vector3,rings:Array,hex:String)->MeshInstance3D:
    var verts:=PackedVector3Array()
    const SIDES:=14
    for r:Vector4 in rings:
        for k in SIDES:
            var t:=TAU*float(k)/SIDES
            verts.append(Vector3(sin(t)*r.y,r.x,cos(t)*r.z+r.w))
    var surface:=SurfaceTool.new()
    surface.begin(Mesh.PRIMITIVE_TRIANGLES)
    surface.set_smooth_group(0)
    for i in range(1,rings.size()):
        for j in SIDES:
            var k:=(j+1)%SIDES
            var a:Vector3=verts[(i-1)*SIDES+j]
            var b:Vector3=verts[i*SIDES+j]
            var c:Vector3=verts[i*SIDES+k]
            var d:Vector3=verts[(i-1)*SIDES+k]
            for q:Vector3 in [a,b,c,a,c,d]:surface.add_vertex(q)
    for j in SIDES:
        var k:=(j+1)%SIDES
        for v:Vector3 in [Vector3(0.,rings[0].x,rings[0].w),verts[j],verts[k]]:
            surface.add_vertex(v)
        var last:=SIDES*(rings.size()-1)
        for v:Vector3 in [Vector3(0.,rings[-1].x,rings[-1].w),verts[last+k],verts[last+j]]:
            surface.add_vertex(v)
    surface.index()
    surface.generate_normals()
    return mesh(tag,p,surface.commit(),at,hex)

func _ready()->void:
    if not stock_render_checked:
        stock_render_checked=true
        stock_render_calibrated=FileAccess.file_exists(FOOT_FLOOR.SOURCE) and FileAccess.get_sha256(FOOT_FLOOR.SOURCE)==FOOT_FLOOR.RAW_SHA
    name="CenShan_OriginalCampusRunner"
    chest=joint("WarmupJacket",self,Vector3(0,1.092,0))
    smooth_profile("WindbreakerBody",chest,Vector3.ZERO,[
        Vector4(-.275,.147,.098,-.010),Vector4(-.238,.167,.112,-.004),Vector4(-.115,.190,.111,0.),
        Vector4(.019,.203,.106,0.),Vector4(.152,.202,.092,-.006),Vector4(.235,.167,.083,-.010),
        Vector4(.262,.054,.055,-.014)],"354755")
    smooth_profile("RaisedSoftCollar",chest,Vector3(0,.241,-.012),[
        Vector4(-.038,.078,.059,0.),Vector4(.0,.069,.058,0.),Vector4(.040,.064,.050,0.)],"718185")
    var jacket_zip:=box("NarrowZip",chest,Vector3(.006,-.005,.114),Vector3(.008,.320,.004),"899b9a")
    jacket_zip.rotation.z=-.016
    var seam:=box("MutedChestSeam",chest,Vector3(-.095,.097,.103),Vector3(.107,.012,.004),"d4c7ac")
    seam.rotation.z=-.09
    box("RustPullCord",chest,Vector3(.012,.118,.113),Vector3(.014,.037,.012),"aa5848")
    smooth_profile("CollarNeck",chest,Vector3(0,.294,-.006),[
        Vector4(-.054,.050,.050,-.004),Vector4(.032,.047,.041,0.)],"b78468")
    head=joint("ShortHairHead",chest,Vector3(0,.417,-.011))
    smooth_profile("OriginalFaceContour",head,Vector3.ZERO,[
        Vector4(-.132,.023,.023,.044),Vector4(-.107,.063,.055,.028),Vector4(-.075,.082,.072,.019),
        Vector4(-.024,.102,.093,.006),Vector4(.036,.093,.088,.003),Vector4(.085,.073,.069,-.008),
        Vector4(.106,.030,.033,-.014)],"c79578")
    smooth_profile("ShortBackCap",head,Vector3.ZERO,[
        Vector4(-.032,.092,.063,-.028),Vector4(.015,.105,.095,-.009),Vector4(.074,.104,.090,-.011),
        Vector4(.115,.079,.072,-.016),Vector4(.132,.039,.045,-.023)],"302c29")
    var fringe:=sphere("SideSunkFringe",head,Vector3(.026,.041,.080),Vector3(.073,.033,.024),"38322e")
    fringe.rotation.z=-.38
    for sg:float in [-1.,1.]:
        sphere("SmallEar"+str(sg),head,Vector3(sg*.093,-.023,0.),Vector3(.015,.021,.014),"bb876c")
        sphere("EyeWhite"+str(sg),head,Vector3(sg*.038,-.010,.093),Vector3(.024,.010,.005),"e2d2b9")
        sphere("BrownIris"+str(sg),head,Vector3(sg*.036,-.009,.097),Vector3(.009,.010,.004),"40352f")
        var brow:=box("Brow"+str(sg),head,Vector3(sg*.038,.013,.094),Vector3(.038,.005,.005),"493b32")
        brow.rotation.z=sg*.12
    sphere("NoseBridge",head,Vector3(0,-.034,.096),Vector3(.014,.019,.011),"cd9a7d")
    sphere("MouthRest",head,Vector3(0,-.066,.088),Vector3(.018,.004,.007),"995c53")
    for i in 2:
        var sg:float=-1. if i==0 else 1.
        var a:=joint("RelaxedUpperArm"+str(i),chest,Vector3(sg*.181,.136,-.007))
        upper.append(a)
        smooth_profile("UpperSleeve",a,Vector3.ZERO,[
            Vector4(-.251,.047,.042,0.),Vector4(-.211,.053,.047,0.),Vector4(-.115,.063,.055,-.005),
            Vector4(-.033,.073,.062,-.004),Vector4(.032,.059,.050,0.)],"435765")
        var b:=joint("LooseElbow"+str(i),a,Vector3(0,-.223,0))
        fore.append(b)
        smooth_profile("ForearmSleeve",b,Vector3.ZERO,[
            Vector4(-.224,.035,.034,0.),Vector4(-.185,.046,.039,0.),Vector4(-.094,.048,.046,-.006),
            Vector4(.023,.049,.043,0.)],"405465")
        smooth_profile("SoftCuff",b,Vector3(0,-.202,0),[
            Vector4(-.032,.036,.031,0.),Vector4(.024,.042,.036,0.)],"34444a")
        smooth_profile("JoinedWristAndHand",b,Vector3(0,-.234,0),[
            Vector4(-.073,.017,.015,.013),Vector4(-.037,.026,.022,.009),
            Vector4(.001,.025,.023,0.),Vector4(.028,.026,.024,0.)],"c49072")
        if i==0:
            var strap:=box("BrickRedTimingWristStrap",b,Vector3(0,-.200,.031),Vector3(.061,.044,.022),"9b574b")
            strap.rotation.z=.10
            watch=sphere("WatchGlass",b,Vector3(.001,-.199,.048),Vector3(.022,.020,.006),"b5c2a8")
            wrist_lamp=sphere("TwoMarkSignal",b,Vector3(.004,-.194,.053),Vector3(.011,.009,.004),"e2aa68")
        var leg:=joint("HipHinge"+str(i),self,Vector3(sg*.096,.828,-.005))
        hips.append(leg)
        smooth_profile("KneeLoomTrousers",leg,Vector3.ZERO,[
            Vector4(-.387,.055,.049,-.002),Vector4(-.281,.066,.050,0.),Vector4(-.146,.083,.060,-.004),
            Vector4(.039,.090,.073,0.)],"505d55")
        var knee:=joint("KneeHinge"+str(i),leg,Vector3(0,-.36,0.))
        knees.append(knee)
        smooth_profile("TaperedCalf",knee,Vector3.ZERO,[
            Vector4(-.388,.041,.042,-.005),Vector4(-.303,.047,.047,-.007),
            Vector4(-.155,.053,.047,-.010),Vector4(.047,.056,.051,0.)],"4b5751")
        var ankle:=joint("ArticulatedShoe"+str(i),knee,Vector3(0,-SHIN,0.))
        ankles.append(ankle)
        var toe:=sphere("CanvasRunningShoe",ankle,Vector3(0,-.033,.057),Vector3(.065,.038,.124),"303b44")
        var sole:=sphere("LightSeparatedSole",ankle,Vector3(0,-.053,.062),Vector3(.065,.019,.126),"c8bb9e")
        var unique:Dictionary={}
        var profile:=PackedVector2Array()
        for shape:MeshInstance3D in [toe,sole]:
            for v:Vector3 in shape.mesh.get_faces():
                var t:Vector3=shape.transform*v
                var p:=Vector2(t.y,t.z)
                var k:=Vector2i(roundi(p.x*10000000.),roundi(p.y*10000000.))
                if not unique.has(k):unique[k]=true;profile.append(p)
        contact_profiles.append(profile)
    shoes_base()
    # Mount the idle pose even before the original player approaches the window.
    pose(0.,0.,false)

func shoes_base()->void:
    for i in 2:
        upper[i].rotation.z=.12 if i==0 else -.12
        fore[i].rotation.x=-.23
    wrist_lamp.hide()

func cue(on:bool)->void:
    if wrist_lamp:wrist_lamp.visible=on


# Contact-only gait study. Exact original shoes are sampled; no gameplay root
# motion, CharacterBody shape, optional path/timing logic or new dependency.
const STEP_LEN:=1.275
const PLANTED:=.435
const THIGH:=.360
const SHIN:=.392
const MARGIN:=.0015
const IDLE_HIP:=.814
var ankles:Array[Node3D]=[]
var contact_profiles:Array[PackedVector2Array]=[]
var hips_now:float=IDLE_HIP

func _support(theta:float,verts:PackedVector2Array)->Vector2:
    var c:=cos(theta)
    var s:=sin(theta)
    var low:=INF
    for yz:Vector2 in verts:low=minf(low,c*yz.x-s*yz.y)
    # Continuous sole support controls the forward heel-to-toe pivot, not
    # the quantized minimum mesh index (which can flip between vertices).
    var dy:=-.053
    var dz:=.062
    var ry:=.019
    var rz:=.126
    var rr:=maxf(.001,Vector2(ry*c,rz*s).length())
    var pivot:=dy*s+dz*c+(rz*rz-ry*ry)*s*c/rr
    return Vector2(low,pivot)

func _stride(t:float)->Vector3:
    # Returned Z is the sole's support point relative to the character.
    var a:=STEP_LEN*PLANTED*.5
    if t<PLANTED:
        var u:=t/PLANTED
        return Vector3(a-STEP_LEN*t,0.,-.11*(1.-smoothstep(.00,.28,u))+.13*smoothstep(.65,1.,u))
    var u:=(t-PLANTED)/(1.-PLANTED)
    var u2:=u*u
    var u3:=u2*u
    var tangent:=-STEP_LEN*(1.-PLANTED)
    var z:=a*(-4.*u3+6.*u2-1.)+tangent*(2.*u3-3.*u2+u)
    var lift:=.118*pow(maxf(0.,sin(PI*u)),1.43)
    var roll:=.13*(1.-smoothstep(.0,.37,u))-.11*smoothstep(.56,1.,u)-.055*sin(PI*u)*sin(PI*u)
    return Vector3(z,lift,roll)

func _down(dir:Vector3)->Basis:
    var y:Vector3=-dir.normalized()
    var z:Vector3=Vector3.BACK-y*y.dot(Vector3.BACK)
    if z.length_squared()<.0001:z=Vector3.UP-y*y.dot(Vector3.UP)
    z=z.normalized()
    var x:Vector3=y.cross(z).normalized()
    return Basis(x,y,x.cross(y).normalized())

func _leg(i:int,at:Vector3,want:Vector3,theta:float)->void:
    var ray:=want-at
    var aim:=ray.normalized()
    var length:=clampf(ray.length(),.110,THIGH+SHIN-.0007)
    var heel:=at+aim*length
    var pole:Vector3=(Vector3.BACK-aim*aim.dot(Vector3.BACK)).normalized()
    var along:=(THIGH*THIGH-SHIN*SHIN+length*length)/(2.*length)
    var k:=at+aim*along+pole*sqrt(maxf(0.,THIGH*THIGH-along*along))
    var ub:=_down(k-at)
    var lb:=_down(heel-k)
    hips[i].position=at
    hips[i].basis=ub
    knees[i].basis=ub.inverse()*lb
    ankles[i].basis=lb.inverse()*Basis(Vector3.RIGHT,theta)

func pose(delta:float,travel:float,watching:bool,returning_watch:bool=false)->void:
    tick+=delta
    run_meter+=travel
    mix_run=lerpf(mix_run,clampf(travel/maxf(delta,.001)/1.5,0.,1.),1.-exp(-8.*delta))
    var phase:=fposmod(run_meter/STEP_LEN,1.)
    var waving:=TAU*phase
    var active:=smoothstep(.04,.96,mix_run)
    var points:Array[Vector3]=[]
    var rolls:Array[float]=[]
    var wanted_hip:=lerpf(IDLE_HIP,.777+.014*cos(TAU*(2.*phase+.065)),active)
    var hip_ceiling:=INF
    for i in 2:
        var sg:float=-1. if i==0 else 1.
        var q:=_stride(fposmod(phase+i*.5,1.))
        var angle:float=q.z*active
        var p:=_support(angle,contact_profiles[i])
        var heel:=Vector3(sg*lerpf(.102,.108,active),MARGIN+q.y*active-p.x,
            lerpf(.063,q.x,active)-p.y)
        if stock_render_calibrated:
            # Artist surfaces rise a few centimetres above the collision floor.
            # Calibrate only this foot; the start/finish timings and model root
            # remain on their previously pinned path exactly.
            var ctx:=global_basis
            var z_radius:=Vector2(.019*sin(angle),.126*cos(angle)).length()+.009
            var world:=to_global(Vector3(heel.x,0.,heel.z-.053*sin(angle)+.062*cos(angle)))
            var w:=Vector2(ctx.x.x,ctx.x.z).normalized()
            var ref:=FOOT_FLOOR.shoe_level(Vector2(world.x,world.z),w,.068,z_radius)
            floor_fades[i]=maxf(ref,lerpf(floor_fades[i],ref,1.-exp(-22.*delta)))
            heel.y+=floor_fades[i]
        points.append(heel)
        rolls.append(angle)
        var spans:=Vector2(heel.x-sg*.096,heel.z)
        var limit:=THIGH+SHIN-.002
        hip_ceiling=minf(hip_ceiling,heel.y+sqrt(maxf(.10,limit*limit-spans.length_squared())))
    var target:=minf(wanted_hip,hip_ceiling)
    hips_now=minf(hip_ceiling,lerpf(hips_now,target,1.-exp(-16.*delta)))
    for i in 2:
        var sg:float=-1. if i==0 else 1.
        _leg(i,Vector3(sg*.096,hips_now,0.),points[i],rolls[i])
    chest.rotation.z=sin(waving)*.024*active
    chest.rotation.x=.055*active+sin(tick*2.2)*.012
    chest.position.y=1.092+(hips_now-.828)+sin(tick*2.2)*.004
    # Acknowledge F immediately. Only the drawing of the arm catches up.
    # Preserve the old crossing/done signals exactly; only B-return reads.
    return_watch_u=move_toward(return_watch_u,float(returning_watch),delta/(.34 if returning_watch else .27))
    var lift_watch:=smoothstep(.02,.98,return_watch_u)
    var settle_watch:=smoothstep(.19,.93,return_watch_u)
    var old_watch:=watching and not returning_watch
    head.rotation.y=sin(tick*.8)*.034-.29*settle_watch
    head.rotation.x=.075*float(old_watch)-.02*active+.41*settle_watch
    for i in 2:
        var w:=waving+PI*i
        upper[i].rotation.x=-sin(w)*.27*active-.27*float(old_watch and i==0)
        fore[i].rotation.x=-.20-(.37+.13*sin(w))*active-.33*float(old_watch and i==0)
    upper[0].rotation.x-=.46*lift_watch
    upper[0].rotation.z=.12-.105*lift_watch
    fore[0].rotation.x-=.80*lift_watch
    # A slight turn of the rigid sleeve keeps the watch with the cuff.
    # Head inclination follows the hand instead of snapping at F.
    fore[0].rotation.z=.10*settle_watch

