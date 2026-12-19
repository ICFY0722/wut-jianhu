extends "res://scripts/lighting.gd"
var porch:Array[SpotLight3D]=[]

func _configure_profile()->void:
    super._configure_profile()
    for key in ["grass","pavers","asphalt"]:
        if materials.has(key):materials[key].set_shader_parameter("cinematic",cinematic)

func connect_materials(cache:Dictionary)->void:
    var campus=get_parent().campus
    if campus.nn_active:
        for pos in campus.nn_data.porch_lights:
            var lamp:=SpotLight3D.new()
            lamp.position=Vector3(pos[0],pos[1],pos[2])
            lamp.light_color=Color("ffd7a6")
            lamp.light_specular=.18
            lamp.spot_range=6.25
            lamp.spot_angle=44.
            lamp.spot_attenuation=1.29
            lamp.spot_angle_attenuation=1.4
            lamp.distance_fade_enabled=true
            lamp.distance_fade_begin=24.
            lamp.distance_fade_length=14.
            lamp.shadow_enabled=false
            lamp.visible=false
            add_child(lamp)
            lamp.look_at(lamp.global_position+Vector3(.29,-1.,-.005),Vector3.UP)
            porch.append(lamp)
    super.connect_materials(cache)

func _apply(amount:float)->void:
    super._apply(amount)
    var strength:=smoothstep(.41,.91,amount)
    for lamp in porch:
        lamp.light_energy=strength*(2.7+night*1.9)
        lamp.visible=strength>.001
