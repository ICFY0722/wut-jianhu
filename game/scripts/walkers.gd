extends Node3D
## Independent paths authored on open ground. Local yielding does not constrain the player.
const LOOKS:=[preload("res://art/people/student_0.glb"),
              preload("res://art/people/student_1.glb"),preload("res://art/people/student_2.glb")]
const KINDS:={"skin":1,"shine":2,"eyes":2,"hair":3,"lace":4,"complexion":5}
var crowd:Array[Walker]=[]
var actor
var contact:PlaneMesh
var shaders:={}
var travel:=0.
var enabled:=true
var _c03_photo

# A visual preference only. It never touches the narrative save or live walkers.
const CROWD_PREF_PATH:="user://wut_crowd.cfg"
const CROWD_PREF_SECTION:="appearance"
const CROWD_PREF_KEY:="varied_walkers"
var varied_next:=false
var varied_active:=false
var varied_locked:=false
var varied_fallback:=false

class Walker:
    var root:Node3D
    var cast_override:Node3D
    # C02: scalar defaults preserve the original gait. No controller on each model.
    var torso_bias:=.026
    var arm_arc:=.275
    var elbow_rest:=.2
    var hair_response:=1.
    var follow:=0.
    var has_close_pose:=false
    var rig:Skeleton3D
    var bones:Dictionary
    var a:Vector3
    var end:Vector3
    var heading:Vector3
    var normal:Vector3
    var stride:float
    var pace:float
    var track:float
    var phase:float
    var length:float
    var slack:float
    var speed:float
    var max_step:float
    var wait:=0.
    var side:=0.
    var time:=0.
    var sign:=1.
    func pose(key:String,x:=0.,y:=0.,z:=0.)->void:
        rig.set_bone_pose_rotation(bones[key],Quaternion.from_euler(Vector3(x,y,z)))
    func move(delta:float,player:Vector3,eye:Vector3)->void:
        var point:=a+heading*track
        var rel:=player-point
        var angle:=heading*sign
        var crossing:=rel.dot(normal)
        var along:=rel.dot(angle)
        var avoid:=0.
        var target_speed:=pace
        var close:=rel.length_squared()
        if absf(crossing)<1.04 and absf(along)<2.56:
            var weight:=1.-smoothstep(.36,2.56,absf(along))
            var route:=1. if crossing<0. else -1.
            if absf(crossing)<.18 and absf(side)>.16:route=signf(side)
            avoid=route*weight*max_step*(1.-smoothstep(.26,1.04,absf(crossing)))
            if close<2.15 and along>0. and absf(crossing-side)<.59:
                target_speed*=.43
        side=move_toward(side,avoid,delta*2.1)
        time+=delta
        if wait>0.:
            wait=maxf(0.,wait-delta)
            target_speed=0.
        speed=move_toward(speed,target_speed,delta*3.9)
        var previous:=root.position
        track=clampf(track+speed*delta*sign,0.,length)
        if (track>=length and sign>0.) or (track<=0. and sign<0.):
            wait=slack
            sign=-sign
            speed=0.
        root.position=a+heading*track+normal*side
        var look:=root.position-previous
        if look.length_squared()<.000001:look=heading*sign
        root.rotation.y=lerp_angle(root.rotation.y,atan2(look.x,look.z),1.-exp(-delta*7.))
        phase=fposmod(phase+delta*speed*TAU/stride,TAU)
        if close>101.*101.:
            root.visible=false
            return
        # Camera may pass through a pedestrian, without blocking an escape route.
        var near_cam:=eye-(root.position+Vector3.UP*1.14)
        root.visible=near_cam.length_squared()>.72 and close>.145
        if not root.visible:return
        if cast_override != null:
            cast_override.set_walk_speed(speed)
            cast_override.step_pose(delta)
            return
        var blend:=speed/pace
        var wave:=sin(phase)
        var pivot:=rig.get_bone_rest(bones.Pelvis).origin
        pivot.y+=(-.022+.018*cos(phase*2.+PI))*blend
        pivot.x+=.014*cos(phase)*blend
        rig.set_bone_pose_position(bones.Pelvis,pivot)
        pose("Spine",torso_bias+.038*blend,-.071*wave*blend,.012*cos(phase))
        pose("Chest",.012*sin(time*2.05),-.052*wave*blend)
        var glance:=.105*sin(time*1.35)
        if close<6.5:glance+=.28*clampf(-crossing*sign,-1.,1.)
        pose("Head",-.016+.032*sin(time*1.614),glance,.023*sin(time*1.13))
        pose("Pony",hair_response*(.046+.091*cos(phase*2.+.18)),hair_response*.18*wave,hair_response*.048*sin(time*2.2))
        pose("Hem",.01+.036*blend,0.,.025*wave*blend)
        var close_rig:=follow!=0. and (close<900. or has_close_pose)
        var sole:=1.
        for i in 2:
            var s:=1. if i==0 else -1.
            var key:="L" if i==0 else "R"
            var a1:=phase+PI*i
            var z:=.292*cos(a1)*blend
            var lift:=.093*maxf(0.,-sin(a1))*blend
            var down:=.757+pivot.y-.89-lift
            var r:=clampf(sqrt(down*down+z*z),.11,.7576)
            var bend:=PI-acos(clampf((.39145*.39145+.36669*.36669-r*r)/(.7829*.36669),-1.,1.))-.103
            var theta:=(-atan2(z,down)-bend*.483)*blend
            pose("Leg"+key,theta)
            pose("Knee"+key,bend*blend)
            var roll:=.24*maxf(0.,-sin(a1))*blend
            pose("Foot"+key,-theta-bend*blend+roll)
            if close_rig:
                # C02's actual local knee, ankle and toe offsets in metres. No ray or
                # per-bone update query; only a visual Root offset, never the route.
                var shin:=theta+bend*blend
                var ankle:=pivot.y-.022-.391*cos(theta)-.018*sin(theta)-.366*cos(shin)+.021*sin(shin)
                sole=minf(sole,ankle-.111*cos(roll)-.149*sin(roll))
            pose("Arm"+key,.115+arm_arc*cos(a1)*blend,0.,s*(.016+.022*wave))
            pose("Elbow"+key,-elbow_rest-.055*blend-absf(follow)*1.45*s*wave*blend)
        if close_rig:
            # Only settle the carry/wrist bones once on leaving the 18–30 m blend.
            # Profile and primary stride never change with distance.
            var weight:=1.-smoothstep(324.,900.,close)
            has_close_pose=weight>0.
            rig.set_bone_pose_position(bones.Root,Vector3(0.,-sole*weight,0.))
            var pulse:=sin(phase-.42)*blend
            var hand:=(.018*sin(time*1.42)+pulse*.105)*weight
            pose("HandR",hand,.026*weight,-.035*weight)
            pose("HandL",-hand,-.026*weight,.035*weight)
            pose("Pack",follow*weight*(.46*cos(phase*2.)*blend+.12*sin(time*2.)),0.,follow*weight*pulse)
        var blink:=fposmod(time,4.85)
        var opening:=1. if blink>.159 else 1.-.99*sin(blink/.159*PI)
        for key in ["LidR","LidL"]:
            rig.set_bone_pose_scale(bones[key],Vector3(1.,opening,1.))

func _material(key:String,coat:String)->Material:
    var id:=key+coat if key=="accent" else key
    if shaders.has(id):return shaders[id]
    var mat:=ShaderMaterial.new()
    if key=="iris":
        mat.shader=preload("res://shaders/iris.gdshader")
    elif key=="closed":
        mat.shader=preload("res://shaders/blink.gdshader")
    else:
        mat.shader=preload("res://shaders/lin.gdshader")
        mat.set_shader_parameter("kind",KINDS.get(key,0))
        if key=="accent":mat.set_shader_parameter("dye",Color(coat))
    shaders[id]=mat
    return mat

func _load_variety_preference()->bool:
    var preferences:=ConfigFile.new()
    if preferences.load(CROWD_PREF_PATH)!=OK:return false
    var stored=preferences.get_value(CROWD_PREF_SECTION,CROWD_PREF_KEY,false)
    return typeof(stored)==TYPE_BOOL and stored

func request_variety_for_next_area(value:bool)->Error:
    if varied_locked:return ERR_UNAUTHORIZED
    if value==varied_next:return OK
    var preferences:=ConfigFile.new()
    preferences.set_value(CROWD_PREF_SECTION,CROWD_PREF_KEY,value)
    var staged:=CROWD_PREF_PATH+".%d.tmp"%OS.get_process_id()
    var result:=preferences.save(staged)
    if result==OK:result=DirAccess.rename_absolute(staged,CROWD_PREF_PATH)
    if result!=OK:
        if FileAccess.file_exists(staged):DirAccess.remove_absolute(staged)
        return result
    varied_next=value
    return OK

func setup(hero:CharacterBody3D)->void:
    actor=hero
    contact=PlaneMesh.new()
    contact.size=Vector2(1.06,.95)
    var shade:=ShaderMaterial.new()
    shade.shader=preload("res://shaders/footing.gdshader")
    contact.material=shade
    var paths:Array=JSON.parse_string(FileAccess.get_file_as_string("res://world/walkers.json"))
    # No preloading: the opt-in meshes and builder must not load during normal play.
    var wardrobe=null
    var args:=OS.get_cmdline_user_args()
    var legacy:=args.has("--legacy-walkers")
    var forced:=args.has("--varied-walkers")
    var qa:=args.has("--qa")
    varied_locked=legacy or forced or qa
    varied_next=not legacy and (forced or (not qa and _load_variety_preference()))
    var tailor:="res://addons/wut_crowd_c02/wardrobe.gd"
    if varied_next and ResourceLoader.exists(tailor):
        var factory=load(tailor)
        if factory!=null:
            wardrobe=factory.for_hub(paths.size(),FileAccess.get_sha256("res://world/walkers.json"))
    varied_active=wardrobe!=null
    varied_fallback=varied_next and not varied_active
    for i in paths.size():
        var data:Array=paths[i]
        var w:=Walker.new()
        w.cast_override=preload("res://addons/wut_cast_c01/routes.gd").spawn(i,float(data[6]))
        if w.cast_override != null:
            w.root=Node3D.new()
            w.root.add_child(w.cast_override)
        else:
            if wardrobe!=null:
                wardrobe.fit(i,w)
            if w.root==null:
                w.root=LOOKS[int(data[0])].instantiate()
        add_child(w.root)
        w.root.name="Walker%02d"%i
        w.root.scale=Vector3.ONE*data[6]
        w.rig=w.root.find_children("*","Skeleton3D",true,w.cast_override==null)[0]
        for j in w.rig.get_bone_count():
            w.bones[w.rig.get_bone_name(j)]=j
        for obj:MeshInstance3D in w.root.find_children("*","MeshInstance3D",true,w.cast_override==null):
            for j in obj.mesh.get_surface_count():
                var name_:String=obj.mesh.surface_get_material(j).resource_name
                # Use the native 19 costume material cache and the existing time-of-day blend.
                if w.cast_override != null and name_=="ink":name_="eyes"
                obj.set_surface_override_material(j,_material(name_,data[1]))
        var patch:=MeshInstance3D.new()
        patch.mesh=contact
        patch.position=Vector3(.0,.019,.0)
        patch.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
        w.root.add_child(patch)
        w.a=Vector3(data[2][0],.0,data[2][1])
        w.end=Vector3(data[3][0],.0,data[3][1])
        w.heading=w.a.direction_to(w.end)
        w.normal=w.heading.cross(Vector3.UP)
        w.length=w.a.distance_to(w.end)
        w.track=w.length*data[4]
        w.phase=TAU*data[4]
        w.pace=data[5]
        w.stride=1.24*data[6]
        w.speed=w.pace
        w.slack=1.12+fposmod(float(i)*.771,2.48)
        w.time=i*.561
        w.max_step=.395 if i in [1,4,8] else .68
        w.root.position=w.a+w.heading*w.track
        w.root.rotation.y=atan2(w.heading.x,w.heading.z)
        w.root.reset_physics_interpolation()
        crowd.append(w)
    if varied_active and args.has("--c03-photographer") and crowd.size()==128:
        var addon:="res://addons/wut_c03/photographer.gd"
        if ResourceLoader.exists(addon):
            var photo:=load(addon) as Script
            if photo and photo.has_method("for_press"):
                _c03_photo=photo.call("for_press",crowd[0],FileAccess.get_sha256("res://world/walkers.json"))

    if varied_active and args.has("--c05-yard-apron"):
        var atlas:=get_node_or_null("/root/WutCampusHub")
        if atlas!=null and atlas.has_signal("reached"):
            atlas.connect("reached",_c05_arrived,CONNECT_ONE_SHOT)

func _c05_arrived(id:String,scene:Node)->void:
    # NN and NS reuse main.tscn. Check the actual reached card, not its scene
    # path or active_id during setup. The old launcher used this same signal.
    if id!="NN" or scene!=get_parent():
        return
    var helper_path:="res://addons/wut_c05/yard_swap.gd"
    if not ResourceLoader.exists(helper_path):
        return
    var helper:=load(helper_path) as Script
    if helper!=null and helper.has_method("try_preview"):
        helper.call("try_preview",self,"res://addons/wut_c05/yard_hand.glb",true)

func _physics_process(delta:float)->void:
    if not enabled:return
    if _c03_photo!=null:_c03_photo.restore()
    var loc:Vector3=actor.position
    var view:Vector3=actor.camera.global_position
    for w in crowd:
        w.move(delta,loc,view)
    if _c03_photo!=null:_c03_photo.finish_tick(actor)
    travel+=delta
