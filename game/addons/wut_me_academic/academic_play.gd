extends "res://addons/wut_me_frontages/frontage_play.gd"
## Stand-alone MEA, built on unmodified East v0.1 + v0.2.1 scenes.
## Old routes and signals stay live. There is one ground and one perimeter; no streaming seam.
const ACADEMIC_VIS=preload("res://addons/wut_me_academic/academic.glb")
const ACADEMIC_FONT=preload("res://addons/wut_me_academic/ME-Academic-Sans.otf")
const HY01=preload("res://addons/wut_me_academic/hy01_south_entry.gd")
const CURTAIN=preload("res://addons/wut_me_academic/academic_glass.gdshader")
const SUMMARY="G 大门   B 图书馆   J 弘毅楼   P 取景   Tab 换镜"
const POINTS:Array[String]=["hongyi","hy_porch","wugong","wg_gallery","hy_garden","front","gate","archive","courtyard","glass","track"]
var academic:Dictionary
var lecture_art:Node3D
var special_surfaces:Dictionary={}
var signed_letters:Array[Label3D]=[]

func _ready()->void:
    super()
    academic=JSON.parse_string(FileAccess.get_file_as_string("res://addons/wut_me_academic/academic.json"))
    assert(academic.schema=="wut.me.academic/0.3.2" and academic.origin_xz_m==campus.info.origin_xz_m)
    _add_academic_overlay()
    _add_signs()
    _update_style(true)

func _add_academic_overlay()->void:
    var front:Dictionary=campus.frontage
    campus.info.lookouts.merge(academic.views)
    campus.info.routes.merge(academic.routes)
    front.portals.academic=academic.portal.duplicate()
    front.boundary=academic.boundary.duplicate()
    front.ground_envelope=academic.ground_envelope.duplicate()
    campus.info.ground_envelope=academic.ground_envelope.duplicate()
    campus._extend_ground()
    var previous:StaticBody3D=campus.active_bounds
    assert(previous.name==&"ExtendedSliceBoundary")
    campus.static_objects.erase(previous)
    campus.remove_child(previous)
    previous.queue_free()
    campus._replace_perimeter()
    # Reuse the old shape and light builders, not their source manifests.
    # The temporary arrays here select only the new rows; old rows are never built twice.
    lecture_art=ACADEMIC_VIS.instantiate()
    lecture_art.name="ME_AcademicOverlay"
    var hy=HY01.new()
    var mounted:bool=hy.prepare(self,lecture_art,academic.collisions)
    if not mounted:
        hy.free()
    var protected_cells:Array=front.collisions
    front.collisions=hy.edited_cells if mounted else academic.collisions
    # Separate source-only visual/physical trial. The inherited HY01 cells
    # remain the base; the extension validates the active Atlas root first.
    var wg
    if OS.get_cmdline_user_args().has("--wg01"):
        const src:="res://addons/wut_me_academic/wg01.gd"
        if FileAccess.file_exists(src) and FileAccess.get_sha256(src)=="478d46c832c0a7da2fa3a211eb3d49b52988b83f71dda85210de8f2b07b8afb3":
            var code:=load(src) as Script
            if code and code.can_instantiate():
                wg=code.new()
                if wg.prepare(self,lecture_art,front.collisions):
                    front.collisions=wg.edited
                else:
                    wg.free()
                    wg=null
    campus._patch_collision()
    front.collisions=protected_cells
    var previous_lights:Array=front.art_lanterns
    front.art_lanterns=academic.art_lanterns
    _front_lamps()
    front.art_lanterns=previous_lights
    campus.add_child(lecture_art)
    for inst in lecture_art.find_children("*","MeshInstance3D",true,false):
        if inst.name==&"ME_Acad_Ground":
            inst.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
        campus._decorate(inst)
        _glass(inst)
    if mounted:
        campus.add_child(hy)
    if is_instance_valid(wg):campus.add_child(wg)

func _glass(inst:MeshInstance3D)->void:
    for i in range(inst.mesh.get_surface_count()):
        var m:Material=inst.mesh.surface_get_material(i)
        if not m is BaseMaterial3D:continue
        var tag:=str(m.resource_name)
        if not (tag.begins_with("hy_teal") or tag in ["hy_warm_room","hy_lantern","wg_opal"]):continue
        if not special_surfaces.has(tag):
            var custom:=ShaderMaterial.new()
            custom.shader=CURTAIN
            custom.set_shader_parameter("pane_tint",m.albedo_color)
            custom.set_shader_parameter("sky_atlas",campus.CLOUDS)
            custom.set_shader_parameter("kind",2 if tag in ["hy_lantern","wg_opal"] else (1 if tag=="hy_warm_room" else 0))
            special_surfaces[tag]=custom
        inst.set_surface_override_material(i,special_surfaces[tag])

func _add_signs()->void:
    for item in academic.labels:
        var label:=Label3D.new()
        label.text=str(item.text)
        label.font=ACADEMIC_FONT
        label.font_size=120
        label.pixel_size=float(item.size)/120.
        label.modulate=Color(str(item.color))
        label.outline_size=0
        label.shaded=true
        label.double_sided=false
        label.alpha_cut=Label3D.ALPHA_CUT_DISCARD
        label.position=campus.xyz(item.at)
        label.set_meta("evidence",str(item.role))
        campus.add_child(label)
        label.look_at(label.global_position+campus.global_basis*campus.xyz(item.facing),Vector3.UP,true)
        if item.role=="wugong_inferred_plaque" and campus.has_node("WG01"):
            label.position=campus.get_node("WG01").transform*Vector3(0.,2.659,.343)
            # Width of the three characters is about 44% of the 3.6 m
            # glass opening in the WHUT-linked panorama, not a survey.
            var heading:=FontVariation.new()
            heading.base_font=ACADEMIC_FONT
            heading.set_spacing(TextServer.SPACING_GLYPH,86)
            label.font=heading
            label.pixel_size=.36/120.
            label.modulate=Color("ddad58")
            label.set_meta("evidence","WHUT_6191775_recessed_stone_lintel")
        signed_letters.append(label)

func _update_style(force:bool=false)->void:
    var previous:=last_grade
    super(force)
    if special_surfaces.is_empty() or (previous==last_grade and not force):return
    var sky_dir:Vector3=lighting.sky_material.get_shader_parameter("sun_direction")
    for custom:ShaderMaterial in special_surfaces.values():
        custom.set_shader_parameter("cinematic",cinematic)
        custom.set_shader_parameter("sun_dir",sky_dir)
        custom.set_shader_parameter("dusk",lighting.dusk)
        custom.set_shader_parameter("night",lighting.night)

func _ui()->void:
    super()
    gate_hint.text=SUMMARY
    gate_hint.add_theme_font_override("font",ACADEMIC_FONT)

func _select_shot()->void:
    var key:String=POINTS[point_index%POINTS.size()]
    point_index+=1
    var shot:Dictionary=campus.info.lookouts[key]
    player.control_enabled=false
    player.visual.visible=false
    postcard.global_position=campus.xyz(shot.at)
    postcard.look_at(campus.xyz(shot.target),Vector3.UP)
    postcard.make_current()

func _unhandled_input(event:InputEvent)->void:
    if event is InputEventKey and event.pressed and not event.echo and (not test_mode or event.device==17):
        var k:int=event.physical_keycode if event.physical_keycode!=KEY_NONE else event.keycode
        if k==KEY_J:
            scene_snap=false
            player.control_enabled=true
            player.visual.visible=true
            player.camera.make_current()
            var pos:Vector3=campus.xyz(academic.portal)
            var direction:Vector3=campus.xyz(academic.look_target)-(pos+Vector3.UP*player.focus_height)
            player.respawn(pos,atan2(-direction.x,-direction.z),atan2(direction.y,Vector2(direction.x,direction.z).length()))
            get_viewport().set_input_as_handled()
            return
    super(event)

func _process(d:float)->void:
    super(d)
    if not is_instance_valid(landing) or scene_snap or frames%12!=0:return
    var pos:=player.position
    if pos.z>=-138.:return
    var place:="马房山东院 · 北侧步道"
    if pos.z< -212. and pos.x< -108.:place="思源楼 · 莘子苑食堂"
    elif pos.z< -208. and pos.x<55.:place="桂竹园北路"
    elif pos.z< -227.:place="桂竹园北路"
    elif pos.x< -104.:place="莘子苑食堂 · 西侧步道"
    elif pos.x< -25.:place="武工路 · 林荫步道"
    elif pos.x>17. and pos.x<59. and pos.z> -180.5 and pos.z< -166.:place="武工楼 · 白廊"
    elif pos.x<53. and pos.z< -163.:place="武工楼 · 南侧门廊"
    elif pos.x>=67. and pos.z< -161.:place="弘毅楼 · 南广场"
    elif pos.x>=48. and pos.x<79.:place="机电路"
    elif pos.x>=79.:place="桂竹园南路"
    landing.add_theme_font_override("font",ACADEMIC_FONT)
    landing.text=place
    landmark_visits[place]=true
