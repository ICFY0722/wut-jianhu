extends Node
## The sun, sky, window reflections, indirect light and lake share one time-of-day blend.
var sun:DirectionalLight3D
var world:WorldEnvironment
var sky_material:ShaderMaterial
var sky_texture:=preload("res://art/sky/summer.png")
var materials:Dictionary
var dusk:=0.0
var evening:=false
var night:=0.0
var period:=0
const TITLES := ["晴日","夕照","夜景"]
var high_quality:=true
var cinematic:=true
var grade:ImageTexture3D
const Grade:=preload("res://scripts/summer_grade.gd")
var travel:Tween
var actor
var contact:Array[ShaderMaterial]=[]
var costume:Array[ShaderMaterial]=[]
var lanterns:Array[OmniLight3D]=[]

# Image MSAA does not increase the resolution of shadows on a single surface.
# Keep the sun's physical angular size, grade, caster masks and range independent
# of the atlas. Only the current scene owns a sun; the two server calls are global.
const SHADOW_ORIGINAL:=Vector2i(4096,RenderingServer.SHADOW_QUALITY_SOFT_MEDIUM)
const SHADOW_FINE:=Vector2i(8192,RenderingServer.SHADOW_QUALITY_SOFT_ULTRA)
var fine_shadows:=not OS.get_cmdline_user_args().has("--legacy-shadows")
var shadow_device_limit:=0
var shadow_request:=Vector2i.ZERO
var _shadow_notice:Label
var _shadow_notice_tween:Tween

# S02 steady receiver filter. Baseline PCSS keeps the variable sun disc.
# Optional Z uses 32-tap Ultra PCF instead: in Forward+ the coarser cascade
# enters only in the last 10% of each split, not throughout the entire split.
# Remember scene-specific authored angles and blur through every F7, Q and
# time-of-day tween, including East and Yujiatou overrides. No per-frame hook.
var steady_shadows:=OS.get_cmdline_user_args().has("--steady-shadows")
var _edge_disk:=.72
var _edge_blur:=1.12
var _edge_fixed:=false

func edge_sun_angle(degrees:float)->void:
    _edge_disk=degrees
    if not _edge_fixed:sun.light_angular_distance=degrees

func edge_sun_blur(value:float)->void:
    _edge_blur=value
    if not _edge_fixed:sun.shadow_blur=value

func _edge_configure(refined:bool,full:bool)->void:
    _edge_fixed=steady_shadows and refined
    if _edge_fixed:
        # Godot 4.7 Ultra PCF kernel radius is 4 * shadow_blur texels.
        # Use 1.5 (8K) / 1.0 (4K) to avoid a very large grazing-angle footprint.
        # Bias pair is bounded in an inclined-receiver synthetic sweep, not
        # proof of on-device contact quality. Z always restores authored PCSS.
        sun.light_angular_distance=0.
        sun.shadow_blur=.375 if full else .25
        sun.shadow_bias=.060 if full else .070
        sun.shadow_normal_bias=1.30 if full else 1.40
    else:
        sun.light_angular_distance=_edge_disk
        sun.shadow_blur=_edge_blur
        sun.shadow_bias=.032
        sun.shadow_normal_bias=.62

func _edge_steady_toggle()->void:
    if not high_quality:
        _show_shadow_notice("Z  ·  请先切换至精致画质")
    elif shadow_device_limit<SHADOW_ORIGINAL.x:
        _show_shadow_notice("Z  ·  DEFAULT")
    elif not fine_shadows:
        _show_shadow_notice("Z  ·  I  /  ULTRA")
    else:
        steady_shadows=not steady_shadows
        _configure_shadows()
        _show_shadow_notice("Z  ·  "+_edge_brief())
    _edge_record("Z")

# S02: temporal reconstruction is opt-in. It stabilizes screen-space shading
# samples; it is not a higher-resolution shadow map. Own only a false -> true
# transition on the main viewport. An already active user preset is never reset.
var _edge_owned:=false

func _edge_release()->void:
    if not _edge_owned:return
    _edge_owned=false
    var vp:=get_viewport()
    if is_instance_valid(vp):vp.use_taa=false

func _exit_tree()->void:
    _edge_release()

func _edge_mode()->String:
    if shadow_request==Vector2i.ZERO:return "default"
    if not high_quality:return "performance"
    if not fine_shadows:return "legacy"
    if shadow_device_limit<SHADOW_FINE.x:return "fallback_4k"
    return "fine"

func _edge_brief()->String:
    if shadow_request==Vector2i.ZERO:return "DEFAULT"
    var text:="REQ %d / %s"%[shadow_request.x,"ULTRA" if shadow_request.y==SHADOW_FINE.y else "MEDIUM"]
    if high_quality:text+="  PCF" if _edge_fixed else "  PCSS"
    if _edge_mode()=="fallback_4k":text+="  回退"
    return text

func _edge_record(reason:String)->Dictionary:
    var vp:=get_viewport()
    var device:=RenderingServer.get_rendering_device()
    var info:={
        "reason":reason,"method":RenderingServer.get_current_rendering_method(),
        "driver":RenderingServer.get_current_rendering_driver_name(),
        "device_available":device!=null,"adapter":RenderingServer.get_video_adapter_name(),
        "display":DisplayServer.get_name(),"engine":Engine.get_version_info().string,
        "window":str(get_window().size),"viewport":str(vp.get_visible_rect().size),
        "msaa_3d_enum":vp.msaa_3d,"screen_aa_enum":vp.screen_space_aa,
        "taa_requested":vp.use_taa,"scaling_mode":vp.scaling_3d_mode,
        "scale":vp.scaling_3d_scale,"high_quality":high_quality,
        "shadow_mode":_edge_mode(),"fine_selected":fine_shadows,"limit_px":shadow_device_limit,
        "shadow_request_px":shadow_request.x,"filter_request_enum":shadow_request.y,
        "shadow_override":shadow_request!=Vector2i.ZERO,
        "project_shadow_px":ProjectSettings.get_setting_with_override("rendering/lights_and_shadows/directional_shadow/size"),
        "project_filter_enum":ProjectSettings.get_setting_with_override("rendering/lights_and_shadows/directional_shadow/soft_shadow_filter_quality"),
        "steady_selected":steady_shadows,"steady_active":_edge_fixed,
        "blur":sun.shadow_blur,"bias":sun.shadow_bias,"normal_bias":sun.shadow_normal_bias,
        "sun_disk_authored_deg":_edge_disk,"shadow_blur_authored":_edge_blur,
        "split_ratios":[sun.directional_shadow_split_1,sun.directional_shadow_split_2,sun.directional_shadow_split_3],
        "ssao":world.environment.ssao_enabled,"period":period,"cinematic":cinematic,
        "sun_angular_deg":sun.light_angular_distance,"sun_shadow_distance":sun.directional_shadow_max_distance}
    # RenderingServer exposes setters, not the allocated directional atlas size.
    # Zero means engine default/no request. A GPU limit is never an allocation.
    print("WUT EDGE ",JSON.stringify(info))
    return info

func _edge_toggle()->void:
    var vp:=get_viewport()
    var note:="X  ·  NATIVE"
    if _edge_owned:
        _edge_release()
    elif not high_quality:
        note="X  ·  请先切换至精致画质"
    elif shadow_device_limit<SHADOW_ORIGINAL.x or RenderingServer.get_current_rendering_method()!="forward_plus" or OS.has_feature("mobile"):
        note="X  ·  FORWARD+ ONLY"
    elif vp.use_taa:
        note="X  ·  TAA PRESET"
    elif vp.scaling_3d_mode!=Viewport.SCALING_3D_MODE_BILINEAR or not is_equal_approx(vp.scaling_3d_scale,1.):
        note="X  ·  SCALE PRESET"
    else:
        vp.use_taa=true
        _edge_owned=vp.use_taa
        note="X  ·  TAA" if _edge_owned else "X  ·  UNAVAILABLE"
    if shadow_request!=Vector2i.ZERO:
        note+="   /   I  "+_edge_brief()
    _show_shadow_notice(note)
    _edge_record("X")

func _shadow_device_limit()->int:
    if RenderingServer.get_current_rendering_method()!="forward_plus" or OS.has_feature("mobile"):
        return 0
    var rd:=RenderingServer.get_rendering_device()
    if rd==null:return 0
    return mini(rd.limit_get(RenderingDevice.LIMIT_MAX_TEXTURE_SIZE_2D),
        mini(rd.limit_get(RenderingDevice.LIMIT_MAX_FRAMEBUFFER_WIDTH),
             rd.limit_get(RenderingDevice.LIMIT_MAX_FRAMEBUFFER_HEIGHT)))

func _configure_shadows()->void:
    # Never force an 8K depth texture on the mobile, dummy or compatibility path.
    var supported:=shadow_device_limit>=SHADOW_ORIGINAL.x
    var refined:=supported and high_quality and fine_shadows
    var full:=refined and shadow_device_limit>=SHADOW_FINE.x
    sun.directional_shadow_mode=DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS if high_quality else DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
    # PCSS 12.24 m instead of 10.61 m at Jianhu: keep more of the player's long
    # dusk shadow inside the first split even when zoomed out. Never move
    # the boundaries farther out on a 4K map. East retains its 149 m reach.
    _edge_configure(refined,full)
    sun.directional_shadow_split_1=(.09 if full and not _edge_fixed else .078) if high_quality else .27
    sun.directional_shadow_split_2=.238 if full else .223
    sun.directional_shadow_split_3=.50 if full else .49
    if not supported:return
    var request:=Vector2i(SHADOW_FINE.x if full else SHADOW_ORIGINAL.x,
                          SHADOW_FINE.y if refined else SHADOW_ORIGINAL.y)
    if request==shadow_request:return
    var depth16:=bool(ProjectSettings.get_setting_with_override("rendering/lights_and_shadows/directional_shadow/16_bits"))
    RenderingServer.directional_shadow_atlas_set_size(request.x,depth16)
    RenderingServer.directional_soft_shadow_filter_set_quality(request.y as RenderingServer.ShadowQuality)
    shadow_request=request
    print("WUT SHADOW request=",request.x," filter=",request.y," 16bit=",depth16)

func _unhandled_key_input(event:InputEvent)->void:
    # I is independent of F7 (film grade), L/T (time) and Q (overall quality).
    if not event is InputEventKey or not event.pressed or event.echo:return
    if event.ctrl_pressed or event.alt_pressed or event.meta_pressed or event.shift_pressed:return
    var key:int=event.physical_keycode if event.physical_keycode!=KEY_NONE else event.keycode
    if key not in [KEY_I,KEY_X,KEY_Z] or not is_instance_valid(sun):return
    if key in [KEY_X,KEY_Z]:
        if get_tree().paused or get_tree().current_scene!=get_parent():return
        var router:=get_node_or_null("/root/WutCampusHub")
        if router and router.get("busy"):return
        get_viewport().set_input_as_handled()
        if key==KEY_Z:_edge_steady_toggle()
        else:_edge_toggle()
        return
    get_viewport().set_input_as_handled()
    if not high_quality:
        _show_shadow_notice("请先切换至精致画质")
        return
    if shadow_device_limit<SHADOW_ORIGINAL.x:
        _edge_record("I")
        _show_shadow_notice("日影   ·   DEFAULT")
        return
    fine_shadows=not fine_shadows
    _configure_shadows()
    _edge_record("I")
    _show_shadow_notice("日影   ·   "+_edge_brief())

func _show_shadow_notice(message:String)->void:
    # Where F12 exists, use its HUD so an immediate photo stays clean.
    var guide=get_parent().get("guide")
    if is_instance_valid(guide) and guide.has_method("toast"):
        guide.toast(message,1.35)
        return
    if not is_instance_valid(_shadow_notice):
        var layer:=CanvasLayer.new()
        layer.layer=40
        add_child(layer)
        _shadow_notice=Label.new()
        _shadow_notice.mouse_filter=Control.MOUSE_FILTER_IGNORE
        _shadow_notice.add_theme_font_override("font",preload("res://ui/campus.ttf"))
        _shadow_notice.add_theme_font_size_override("font_size",19)
        _shadow_notice.add_theme_color_override("font_outline_color",Color("15243bdd"))
        _shadow_notice.add_theme_constant_override("outline_size",6)
        _shadow_notice.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
        layer.add_child(_shadow_notice)
        _shadow_notice.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
        _shadow_notice.position.y=74.
    if _shadow_notice_tween and _shadow_notice_tween.is_valid():_shadow_notice_tween.kill()
    _shadow_notice.text=message
    _shadow_notice.modulate.a=1.
    _shadow_notice_tween=create_tween()
    _shadow_notice_tween.tween_interval(1.1)
    _shadow_notice_tween.tween_property(_shadow_notice,"modulate:a",0.,.25)

func build(parent:Node3D) -> void:
    actor=parent.player
    process_priority=12
    world=parent.world
    sun=parent.sunlight
    var env:=Environment.new()
    env.background_mode=Environment.BG_SKY
    env.sky=Sky.new()
    sky_material=ShaderMaterial.new()
    sky_material.shader=preload("res://shaders/summer.gdshader")
    sky_material.set_shader_parameter("clouds",sky_texture)
    env.sky.sky_material=sky_material
    env.sky.radiance_size=Sky.RADIANCE_SIZE_128
    env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
    env.ambient_light_sky_contribution=0.0
    env.reflected_light_source=Environment.REFLECTION_SOURCE_SKY
    env.fog_enabled=true
    env.fog_aerial_perspective=.18
    env.fog_sky_affect=.036
    env.ssao_enabled=true
    env.ssao_radius=.93
    env.ssao_intensity=3.15
    env.ssao_power=1.64
    env.ssao_detail=.82
    env.ssao_sharpness=.90
    env.ssao_light_affect=.33
    env.glow_enabled=true
    env.glow_blend_mode=Environment.GLOW_BLEND_MODE_ADDITIVE
    env.glow_normalized=true
    env.glow_strength=1.04
    env.glow_hdr_threshold=.96
    env.glow_hdr_scale=1.3
    env.glow_bloom=.045
    env.adjustment_enabled=true
    env.adjustment_brightness=1.0
    env.adjustment_contrast=1.039
    env.adjustment_saturation=1.046
    env.tonemap_mode=Environment.TONE_MAPPER_LINEAR
    world.environment=env
    parent.add_child(world)
    sun.shadow_enabled=true
    sun.shadow_bias=.032
    sun.shadow_normal_bias=.62
    # Build the shared directional atlas once per quality change, not per tween.
    shadow_device_limit=_shadow_device_limit()
    _configure_shadows()
    sun.directional_shadow_fade_start=.83
    sun.directional_shadow_blend_splits=true
    sun.directional_shadow_max_distance=136.
    edge_sun_blur(1.12)
    edge_sun_angle(.72)
    parent.add_child(sun)
    cinematic=not OS.get_cmdline_user_args().has("--classic")
    _configure_profile()
    # Keep the original QA day-to-night sequence; show golden hour on launch.
    set_time(1 if cinematic and not parent.testing else 0,true)
    _edge_record("scene")

func set_cinematic(enabled:bool) -> void:
    if cinematic==enabled:return
    cinematic=enabled
    _configure_profile()
    # Do not restart the current transition or move the A/B camera.
    _apply(dusk)

func _configure_profile() -> void:
    var env:=world.environment
    if cinematic and grade==null:grade=Grade.build()
    env.adjustment_color_correction=grade if cinematic else null
    env.tonemap_mode=Environment.TONE_MAPPER_FILMIC if cinematic else Environment.TONE_MAPPER_LINEAR
    env.tonemap_white=2.68 if cinematic else 1.
    env.adjustment_contrast=1.049 if cinematic else 1.039
    env.adjustment_saturation=1.093 if cinematic else 1.046
    env.glow_hdr_threshold=1.06 if cinematic else .96
    env.glow_hdr_scale=1.1 if cinematic else 1.3
    env.glow_bloom=.012 if cinematic else .045
    env.fog_sky_affect=.012 if cinematic else .036
    env.fog_aerial_perspective=.26 if cinematic else .18
    env.ssao_intensity=2.37 if cinematic else 3.15
    env.ssao_power=1.42 if cinematic else 1.64
    edge_sun_blur(1.03 if cinematic else 1.12)
    sky_material.set_shader_parameter("cinematic",cinematic)
    for key in materials:
        if materials[key].shader in [preload("res://shaders/campus.gdshader"),
                preload("res://shaders/hecheng.gdshader"),preload("res://shaders/foliage.gdshader"),
                preload("res://shaders/lake.gdshader"),preload("res://shaders/lamp.gdshader")]:
            materials[key].set_shader_parameter("cinematic",cinematic)

func connect_materials(cache: Dictionary) -> void:
    materials=cache
    _configure_profile()
    for k in ["paint","pavers","grass","asphalt","trim","granite"]:
        if cache.has(k):contact.append(cache[k])
    for shader in ["glass","hecheng","diamond","foyer"]:
        if materials.has(shader):materials[shader].set_shader_parameter("sky_image",sky_texture)
    for at in get_parent().campus.manifest.instances.lantern:
        var bulb:=OmniLight3D.new()
        bulb.position=Vector3(at[0],4.31,at[2])
        bulb.light_color=Color("ffbf70")
        bulb.omni_range=7.4
        bulb.omni_attenuation=1.23
        bulb.distance_fade_enabled=true
        bulb.distance_fade_begin=39.
        bulb.distance_fade_length=18.
        bulb.light_specular=.22
        bulb.shadow_enabled=false
        lanterns.append(bulb)
        add_child(bulb)
    _apply(dusk)

func connect_people(hero:Node,walkers:Node) -> void:
    # Shared materials are de-duplicated. This is a one-time setup; a walking
    # camera never traverses meshes or needs a separate lighting pass.
    for group in [hero,walkers]:
        for item:MeshInstance3D in group.find_children("*","MeshInstance3D",true,false):
            for surface in item.mesh.get_surface_count():
                var mat:=item.get_surface_override_material(surface) as ShaderMaterial
                if mat and mat.shader==preload("res://shaders/lin.gdshader") and mat not in costume:
                    costume.append(mat)
    _set_rim()

func _set_rim() -> void:
    var strength:=dusk*(1.-night) if cinematic else 0.
    for mat in costume:mat.set_shader_parameter("golden",strength)

func select(value:bool,immediate:=false) -> void:
    set_time(1 if value else 0,immediate)

func set_time(id:int,immediate:=false) -> void:
    if travel!=null and travel.is_valid():travel.kill()
    period=posmod(id,3)
    evening=period!=0
    var goal:=Vector2(1. if evening else 0.,1. if period==2 else 0.)
    if immediate:
        _blend(goal)
        return
    travel=create_tween()
    travel.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
    travel.tween_method(_blend,Vector2(dusk,night),goal,2.15)

func _blend(weights:Vector2)->void:
    night=weights.y
    _apply(weights.x)

func _apply(amount:float) -> void:
    dusk=amount
    _set_rim()
    var env:=world.environment
    var azimuth:=lerpf(1.038,-1.28,amount)
    var elevation:=lerpf(.706,.235,amount)
    if cinematic:
        # Trace the western garden canopy across the stairs with the actual
        # shadow map, instead of overlaying a camera-locked leaf vignette.
        azimuth=lerpf(1.038,-1.204,amount)
        elevation=lerpf(.698,.182,amount)
    var dir:=Vector3(sin(azimuth)*cos(elevation),sin(elevation),cos(azimuth)*cos(elevation))
    dir=dir.slerp(Vector3(-.72,.541,.8).normalized(),night)
    sun.look_at(-dir,Vector3.UP)
    sun.light_color=Color("fff0d7").lerp(Color("ffbd78"),amount)
    sun.light_energy=lerpf(1.36,1.97,amount)
    edge_sun_angle(lerpf(.77,1.23,amount) if high_quality else 0.)
    env.ambient_light_color=Color("becfff").lerp(Color("b3bafc"),amount)
    env.ambient_light_energy=lerpf(.48,.446,amount)
    env.fog_density=lerpf(.00161,.00272,amount)
    env.fog_light_color=Color("bed5ff").lerp(Color("ffc5b1"),amount)
    env.glow_intensity=lerpf(.36,.40,amount)
    env.tonemap_exposure=1.
    env.fog_sun_scatter=0.
    if cinematic:
        sun.light_color=Color("fff1d8").lerp(Color("ffaf67"),amount)
        sun.light_energy=lerpf(1.42,2.92,amount)
        edge_sun_angle(lerpf(.51,.68,amount) if high_quality else 0.)
        env.ambient_light_color=Color("bbd3ff").lerp(Color("b6bff8"),amount)
        env.ambient_light_energy=lerpf(.50,.455,amount)
        env.fog_density=lerpf(.00136,.00208,amount)
        env.fog_light_color=Color("c1daff").lerp(Color("e1b6ae"),amount)
        env.fog_sun_scatter=lerpf(.067,.24,amount)*(1.-night)
        env.tonemap_exposure=lerpf(1.01,1.09,amount)*(1.-.066*night)
        env.glow_intensity=lerpf(.22,.29,amount)
    sun.light_color=sun.light_color.lerp(Color("96c5ff"),night)
    sun.light_energy=lerpf(sun.light_energy,.486,night)
    env.ambient_light_color=env.ambient_light_color.lerp(Color("a6c1f7"),night)
    env.ambient_light_energy=lerpf(env.ambient_light_energy,.204,night)
    env.fog_density=lerpf(env.fog_density,.00294,night)
    env.fog_light_color=env.fog_light_color.lerp(Color("546285"),night)
    env.glow_intensity=lerpf(env.glow_intensity,.43 if cinematic else .58,night)
    sky_material.set_shader_parameter("night",night)
    sky_material.set_shader_parameter("sun_direction",dir)
    sky_material.set_shader_parameter("dusk",amount)
    var power:=smoothstep(.44,.94,amount)
    for bulb in lanterns:
        bulb.visible=power>.001
        bulb.light_energy=(4.15+night*5.21)*power
    if materials.has("warmglass"):
        materials.warmglass.set_shader_parameter("dusk",amount)
    for k in ["leaves","fir","willow","blades"]:
        if materials.has(k):materials[k].set_shader_parameter("golden",amount*(1.-night))
    for k in ["glass","light","lake","hecheng","diamond","foyer","satin","paint","granite","brick","pavers","trim"]:
        if materials.has(k):
            materials[k].set_shader_parameter("dusk",amount)
            materials[k].set_shader_parameter("sun_direction",dir)
            materials[k].set_shader_parameter("night",night)

func detail(enabled:bool) -> void:
    if not enabled:_edge_release()
    high_quality=enabled
    world.environment.ssao_enabled=enabled
    world.environment.glow_enabled=enabled
    sun.directional_shadow_max_distance=136. if enabled else 81.
    _configure_shadows()
    _apply(dusk)
    _edge_record("quality")

func _process(_delta:float):
    var pose:Node3D=actor.visual
    var sk:Skeleton3D=actor.visual.skeleton
    var torso:Vector3=actor.get_global_transform_interpolated().origin
    var model:Transform3D=sk.get_global_transform_interpolated()
    var left:Transform3D=model*sk.get_bone_global_pose(actor.visual.bones.FootL)
    var right:Transform3D=model*sk.get_bone_global_pose(actor.visual.bones.FootR)
    var offset:=Vector3(0.,-.102,.033)
    var axis:=Vector2(pose.global_basis.z.x,pose.global_basis.z.z).normalized()
    for mat in contact:
        mat.set_shader_parameter("anchor",torso)
        mat.set_shader_parameter("foot_axis",axis)
        mat.set_shader_parameter("foot_l",left*offset)
        mat.set_shader_parameter("foot_r",right*offset)
