extends "res://scripts/lighting.gd"
var mini_lamps:Array[OmniLight3D]=[]
func connect_materials(cache:Dictionary)->void:
    var place=get_parent().campus
    if place.applied:
        for spot in place.study.spots:
            var bulb:=OmniLight3D.new()
            bulb.position=place._v(spot)
            bulb.light_color=Color("ffd77c")
            bulb.omni_range=spot[3]
            bulb.omni_attenuation=1.31
            bulb.distance_fade_enabled=true
            bulb.distance_fade_begin=26.
            bulb.distance_fade_length=15.
            bulb.light_specular=.22
            bulb.shadow_enabled=false
            mini_lamps.append(bulb)
            add_child(bulb)
    super.connect_materials(cache)

func _apply(amount:float)->void:
    super._apply(amount)
    var gain:=smoothstep(.49,.95,amount)
    for bulb in mini_lamps:
        bulb.visible=gain>.001
        bulb.light_energy=gain*(1.50+night*1.89)
    for k in ["gongfen","lve","yulan"]:
        if not materials.has(k):continue
        var m:ShaderMaterial=materials[k]
        m.set_shader_parameter("late",dusk)
        m.set_shader_parameter("midnight",night)
        m.set_shader_parameter("film",cinematic)
