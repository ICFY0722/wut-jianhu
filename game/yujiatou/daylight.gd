extends "res://scripts/lighting.gd"
## The sample's own reversible warm profile uses the frozen sky and base player contact shadows.
## It does not edit or require any Jianhu lighting code.
var warm_grade:=true
var grade_ready:=false
var portico_bulbs:Array[OmniLight3D]=[]
func build(parent:Node3D)->void:
    super.build(parent)
    grade_ready=true

func connect_materials(cache:Dictionary)->void:
    super.connect_materials(cache)
    for pos:Array in get_parent().campus.manifest.lamps:
        var bulb:=OmniLight3D.new()
        bulb.position=Vector3(pos[0],pos[1],pos[2])
        bulb.omni_range=5.4
        bulb.omni_attenuation=1.39
        bulb.light_color=Color("ffcb88")
        bulb.shadow_enabled=false
        bulb.light_specular=.14
        bulb.distance_fade_enabled=true
        bulb.distance_fade_begin=33.
        bulb.distance_fade_length=12.
        portico_bulbs.append(bulb)
        add_child(bulb)
    _apply(dusk)

func set_grade(active:bool)->void:
    warm_grade=active
    _apply(dusk)

func _apply(value:float)->void:
    super._apply(value)
    if not grade_ready:return
    var env:=world.environment
    var glow:=smoothstep(.55,.99,value)
    for lamp in portico_bulbs:
        lamp.visible=glow>.005
        lamp.light_energy=glow*(1.61+night*2.76)
    var towards:=sun.global_basis.z.normalized()
    if warm_grade:
        env.tonemap_mode=Environment.TONE_MAPPER_FILMIC
        env.tonemap_white=2.87
        env.tonemap_exposure=lerpf(1.06,1.15,value)-night*.125
        env.adjustment_contrast=1.057
        env.adjustment_saturation=1.104
        env.ssao_intensity=2.35
        env.ssao_power=1.42
        env.fog_light_color=Color("c5d8f5").lerp(Color("ebb79c"),value).lerp(Color("535d8b"),night)
        env.fog_density=lerpf(.00138,.00227,value)+.00073*night
        env.fog_aerial_perspective=.245
        env.fog_sky_affect=.012
        env.fog_sun_scatter=(.067+.162*value)*(1.-night)
        env.ambient_light_color=Color("c6d9ff").lerp(Color("acbaff"),value).lerp(Color("a5baff"),night)
        env.ambient_light_energy=lerpf(.485,.419,value)-.189*night
        env.glow_hdr_threshold=1.129
        env.glow_bloom=.012
        env.glow_intensity=.224+.076*value+.102*night
        var el:=lerpf(.712,.296,value)
        var az:=lerpf(.913,-1.023,value)
        towards=Vector3(sin(az)*cos(el),sin(el),cos(az)*cos(el)).slerp(Vector3(-.72,.541,.8).normalized(),night)
        sun.look_at(-towards,Vector3.UP)
        sun.light_color=Color("fff1df").lerp(Color("ffbd78"),value).lerp(Color("a0c5ff"),night)
        sun.light_energy=lerpf(1.49,2.374,value)-night*1.87
        edge_sun_angle((.56+.13*value) if high_quality else 0.)
    else:
        env.tonemap_mode=Environment.TONE_MAPPER_LINEAR
        env.tonemap_white=1.
        env.tonemap_exposure=1.
        env.adjustment_saturation=1.046
        env.adjustment_contrast=1.039
        env.ssao_intensity=3.15
        env.ssao_power=1.64
        env.fog_sky_affect=.036
        env.fog_sun_scatter=0.
        env.fog_aerial_perspective=.18
        env.glow_hdr_threshold=.96
        env.glow_bloom=.045
    sky_material.set_shader_parameter("sun_direction",towards)
    for k in materials:
        var mat:ShaderMaterial=materials[k]
        if mat.shader==preload("res://yujiatou/heritage.gdshader"):
            sync_heritage(mat,towards,value)

func sync_heritage(mat:ShaderMaterial,towards:Vector3,value:float)->void:
    mat.set_shader_parameter("cinematic",cinematic)
    mat.set_shader_parameter("sun_direction",towards)
    mat.set_shader_parameter("dusk",value)
    mat.set_shader_parameter("night",night)
    mat.set_shader_parameter("warm_grade",warm_grade)
