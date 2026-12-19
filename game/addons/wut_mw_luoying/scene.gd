extends "res://addons/wut_mw_library/scene.gd"
## Standalone additive scene. The library and first courtyard stay independently loadable.
const ExtendedWest=preload("res://addons/wut_mw_luoying/site.gd")

func _ready()->void:
    # Use the Hub11 Yifu rig locally. The source scenes and shared rig are not modified.
    lighting.free()
    lighting=preload("res://addons/wut_mw_yifu/yifu_light.gd").new()
    var extended:=ExtendedWest.new()
    if not extended.valid_patch():
        push_error("Luoying 04 requires pinned Hub11 Yifu 03 and Library 02 geometry; opening the original West Library scene.")
        extended.free()
        super._ready()
        return
    campus.free()
    campus=extended
    super._ready()
    lighting.set("bound_to_yifu",true)

func _label(kind:String,px:int,tint:Color)->Label:
    if kind=="图书馆 · 腾飞西路" and campus is ExtendedWest:
        var label:=super._label("珞樱路 · 北段",px,tint)
        label.add_theme_font_override("font",FONT)
        return label
    return super._label(kind,px,tint)

var released:=false
func prepare_departure()->void:
    if released:return
    released=true
    super.prepare_departure()

func _exit_tree()->void:
    # Direct command-line close does not go through the scene switcher's teardown.
    prepare_departure()

func _reset_player()->void:
    if not (campus is ExtendedWest):
        super._reset_player()
        return
    var s:Array=campus.data.local_spawn
    # Sight uphill along the northern stretch before the fork.
    player.respawn(Vector3(s[0],s[1],s[2]),campus.data.spawn_yaw,.043)

func _sync_lighting()->void:
    super._sync_lighting()
    if not cinematic or not (campus is ExtendedWest):return
    var ca:float=lighting.dusk
    var night:float=lighting.night
    var az:=lerpf(1.038,-.639,ca)
    var el:=lerpf(.70,.284,ca)
    var sun:=Vector3(sin(az)*cos(el),sin(el),cos(az)*cos(el)).slerp(Vector3(-.72,.541,.8).normalized(),night)
    if sun.is_equal_approx(last_sun):return
    sunlight.look_at(-sun,Vector3.UP)
    grade_sky.set_shader_parameter("sun_direction",sun)
    campus.sync_surfaces(ca,night,sun,cinematic)
    last_sun=sun
