extends "res://addons/wut_me_labs/labs_play.gd"
## East 06 shares the East 05 avatar, loaded world, sky and hub return signal.
const FORUM_ART=preload("res://addons/wut_me_forum/forum.glb")
const FORUM_FONT=preload("res://addons/wut_me_forum/ME-Forum-Sans.otf")
const FORUM_SHADER=preload("res://addons/wut_me_forum/pigment.gdshader")
const FORUM_PAINT={"fm_brick":0,"fm_tile":1,"fm_tile_hi":1,"fm_ridge":1,"fm_clay":2,"fm_weathered":3,"fm_pale":3,"fm_fog":3}
const FORUM_HINT="G 大门  B 图书馆  J 弘毅楼  K 求实楼  T 实验楼  M 机电楼  N 弧廊  P 取景  Tab 换镜"
const FACING="w264580780"
var forum:Dictionary={}
var forum_art:Node3D
var forum_mats:Dictionary={}
var forum_labels:Array[Label3D]=[]
var forum_cards:Dictionary={"M":[],"N":[]}
var forum_area:=""
var forum_index:=0
var old_postcard_fov:=53.
var removed_visuals:Array[String]=[]

func _unlink_body(prior:StaticBody3D)->void:
    assert(prior!=null and prior.get_parent()==campus)
    campus.static_objects.erase(prior)
    campus.remove_child(prior)
    prior.queue_free()

func _create_perimeter(front:Dictionary)->void:
    # The former north edge is retained on each side of the courtyard.
    # A plain bounding rectangle would allow walking into unrelated low-detail silhouettes.
    if forum.extension.is_empty():return
    var ring:Array=forum.extension
    front.forum_perimeter_xz=ring.duplicate(true)
    front.boundary=[labs.boundary[0],ring[2][1],labs.boundary[2],labs.boundary[3]]
    front.ground_envelope=labs.ground_envelope.duplicate()
    front.ground_envelope[1]=float(ring[2][1])-14.5
    campus.info.ground_envelope=front.ground_envelope.duplicate()
    campus._extend_ground()
    _unlink_body(campus.active_bounds)
    var b:StaticBody3D=campus._new_body("ForumPerimeter",1)
    b.set_meta("evidence","game_slice_boundary_not_real_gate")
    campus.active_bounds=b
    for j in range(ring.size()):
        var v:Array=ring[j]
        var w:Array=ring[(j+1)%ring.size()]
        var p:=Vector3(v[0],1.7,v[1])
        var q:=Vector3(w[0],1.7,w[1])
        assert(is_equal_approx(p.x,q.x)!=is_equal_approx(p.z,q.z))
        campus._edge(b,(p+q)*.5,Vector3(absf(q.x-p.x)+.35,5.5,absf(q.z-p.z)+.35))

func _ready()->void:
    super()
    forum=JSON.parse_string(FileAccess.get_file_as_string("res://addons/wut_me_forum/forum.json"))
    assert(forum.schema=="wut.me.forum/0.6.0" and forum.origin_xz_m==campus.info.origin_xz_m)
    var front:Dictionary=campus.frontage
    assert(front.boundary==labs.boundary)
    old_postcard_fov=postcard.fov
    for id:String in forum.buildings:
        var previous:String=forum.buildings[id].retired
        var layer:Node=campus.get_node("ME_Artwork") if id==FACING else labs_art
        var old:=layer.find_child(previous,true,false) as MeshInstance3D
        assert(old!=null)
        old.visible=false
        old.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
        if id==FACING:
            var anchor:=campus.get_node(previous) as StaticBody3D
            assert(anchor.get_meta("evidence","")==id)
            _unlink_body(anchor)
        else:
            assert(labs.distant_proxies.has(id) and labs.distant_proxies[id].mesh==previous)
            labs.distant_proxies.erase(id)
        removed_visuals.append(previous)
    _create_perimeter(front)
    var saved:Array=front.collisions
    front.collisions=forum.collisions
    campus._patch_collision()
    front.collisions=saved
    var lamps:Array=front.art_lanterns
    front.art_lanterns=forum.local_lights
    _front_lamps()
    front.art_lanterns=lamps
    campus.info.lookouts.merge(forum.views)
    campus.info.routes.merge(forum.routes)
    for token:String in forum.views:
        var group:String="M" if token.begins_with("me_jidian_") else "N"
        forum_cards[group].append(token)
    for hotkey:String in ["M","N"]:
        if forum.gates.has(hotkey):
            front.portals["forum_"+hotkey]=forum.gates[hotkey].point.duplicate()
    forum_art=_labs_insert(FORUM_ART,"ME_ForumOverlay",Vector3.ZERO)
    for inst:MeshInstance3D in forum_art.find_children("*","MeshInstance3D",true,false):
        if inst.name==&"FE_Pavement":inst.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
        if inst.name in [&"FE_PanTileRibs",&"FE_MechanicalGear",&"FE_RidgeEnds"]:
            inst.visibility_range_end=124.
            inst.visibility_range_end_margin=19.
            inst.visibility_range_fade_mode=GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF
        for j in range(inst.mesh.get_surface_count()):
            var src:Material=inst.mesh.surface_get_material(j)
            if not src is BaseMaterial3D:continue
            var paint:=str(src.resource_name)
            if not FORUM_PAINT.has(paint):continue
            if not forum_mats.has(paint):
                var material:=ShaderMaterial.new()
                material.shader=FORUM_SHADER
                material.set_shader_parameter("pigment",src.albedo_color)
                material.set_shader_parameter("kind",FORUM_PAINT[paint])
                material.set_shader_parameter("sky_atlas",campus.CLOUDS)
                forum_mats[paint]=material
            inst.set_surface_override_material(j,forum_mats[paint])
    for row:Dictionary in forum.labels:
        var word:=Label3D.new()
        word.text=row.text
        word.font=FORUM_FONT
        word.font_size=128
        word.pixel_size=float(row.size)/128.
        word.modulate=Color(row.color)
        word.outline_size=0
        word.double_sided=false
        word.shaded=false
        word.alpha_cut=Label3D.ALPHA_CUT_DISCARD
        word.position=campus.xyz(row.at)
        word.set_meta("evidence",row.role)
        campus.add_child(word)
        word.look_at(word.global_position+campus.global_basis*campus.xyz(row.facing),Vector3.UP,true)
        forum_labels.append(word)
    _update_style(true)

func _update_style(force:bool=false)->void:
    var was:=last_grade
    super(force)
    if forum_mats.is_empty() or (was==last_grade and not force):return
    var ray:Vector3=lighting.sky_material.get_shader_parameter("sun_direction")
    for paint:ShaderMaterial in forum_mats.values():
        paint.set_shader_parameter("cinematic",cinematic)
        paint.set_shader_parameter("sun_dir",ray)
        paint.set_shader_parameter("dusk",lighting.dusk)
        paint.set_shader_parameter("night",lighting.night)

func _ui()->void:
    super()
    gate_hint.text=FORUM_HINT
    gate_hint.add_theme_font_override("font",FORUM_FONT)

func _courtyard(p:Vector3)->String:
    if p.x>91.5 and p.z>3. and p.z<72.:return "M"
    if p.x>=-171. and p.x<=38. and p.z< -435.5:return "N"
    return ""

func _select_shot()->void:
    if forum_area=="" or forum_cards[forum_area].is_empty():
        postcard.fov=old_postcard_fov
        super()
        return
    var group:Array=forum_cards[forum_area]
    var shot:Dictionary=forum.views[group[forum_index%group.size()]]
    forum_index+=1
    player.control_enabled=false
    player.visual.visible=false
    postcard.fov=float(shot.vertical_fov)
    postcard.global_position=campus.xyz(shot.at)
    postcard.look_at(campus.xyz(shot.target),Vector3.UP)
    postcard.make_current()

func _unhandled_input(event:InputEvent)->void:
    if event is InputEventKey and event.pressed and not event.echo and (not test_mode or event.device==17):
        var code:int=event.physical_keycode if event.physical_keycode!=KEY_NONE else event.keycode
        if code in [KEY_M,KEY_N]:
            var area:="M" if code==KEY_M else "N"
            if forum.gates.has(area):
                forum_area=area
                forum_index=0
                scene_snap=false
                lab_postcards=false
                q_active=false
                player.control_enabled=true
                player.visual.visible=true
                player.camera.make_current()
                var pos:Vector3=campus.xyz(forum.gates[area].point)
                var dir:Vector3=campus.xyz(forum.gates[area].look)-(pos+Vector3.UP*player.focus_height)
                player.respawn(pos,atan2(-dir.x,-dir.z),atan2(dir.y,Vector2(dir.x,dir.z).length()))
                get_viewport().set_input_as_handled()
                return
        if code in [KEY_G,KEY_B,KEY_J,KEY_K,KEY_T,KEY_R]:
            forum_area=""
            forum_index=0
            postcard.fov=old_postcard_fov
        if code==KEY_P and not scene_snap:
            var group:=_courtyard(player.position)
            if group!=forum_area:forum_index=0
            forum_area=group
    super(event)

func _process(d:float)->void:
    super(d)
    if not is_instance_valid(landing) or scene_snap or frames%12!=0 or forum.is_empty():return
    var p:=player.position
    var area:=_courtyard(p)
    if area.is_empty():return
    var place:="机电楼 · 青瓦长廊"
    if area=="N":
        if p.x> -18.:place="东院 · 弧廊树影"
        elif p.z< -494.:place="东院 · 实验楼北庭"
        elif p.x> -81.:place="复材楼 · 林间小路"
        else:place="东院 · 土木结构实验楼"
    landing.add_theme_font_override("font",FORUM_FONT)
    landing.text=place
    landmark_visits[place]=true
