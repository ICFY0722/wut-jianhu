extends Node
## Whole-scene switching for geographically separate slices. No save writes.
const MENU:="res://campus_hub/hub.tscn"
const CATALOG:="res://campus_hub/catalog.json"
const FONT_PATH="res://campus_hub/Hub-Sans.otf"
const GATE_SIGN:=preload("res://campus_hub/gate_tablets.gd")
signal reached(id:String,active_scene:Node)
signal rejected(id:String,reason:String)
# The west route already ships a licensed SC subset. Select it just for
# this entry and its map; do not replace fonts shared by other play areas.
var west_font:Font
var labs_font:Font
var arch_font:Font
const ARCH_FONT_PATH="res://addons/wut_me_arch/ME-Arch-Sans.otf"
const ARCH_TRACE="arc_to_lime_court"
var forum_font:Font
const FORUM_FONT_PATH="res://addons/wut_me_forum/ME-Forum-Sans.otf"
const FORUM_TRACE="glazed_eaves_to_arc"
const LAB_FONT_PATH="res://addons/wut_me_labs/ME-Labs-Sans.otf"
var entries:Array
var last_id:="NN"
var active_id:="HUB"
var busy:=false
var veiling:CanvasLayer
var shade:ColorRect
var words:Label
var transition_count:=0

func _ready()->void:
    process_mode=Node.PROCESS_MODE_ALWAYS
    var cfg=JSON.parse_string(FileAccess.get_file_as_string(CATALOG))
    assert(cfg is Dictionary and cfg.schema=="whut.hub/1")
    entries=cfg.entries
    arch_font=load(ARCH_FONT_PATH) if ResourceLoader.exists(ARCH_FONT_PATH) else load(FONT_PATH)
    forum_font=load(FORUM_FONT_PATH) if ResourceLoader.exists(FORUM_FONT_PATH) else load(FONT_PATH)
    labs_font=load(LAB_FONT_PATH) if ResourceLoader.exists(LAB_FONT_PATH) else load(FONT_PATH)
    west_font=load("res://yujiatou_west/Westwalk.otf") if ResourceLoader.exists("res://yujiatou_west/Westwalk.otf") else load(FONT_PATH)
    veiling=CanvasLayer.new()
    veiling.layer=950
    add_child(veiling)
    shade=ColorRect.new()
    shade.color=Color("172732ee")
    veiling.add_child(shade)
    shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    shade.mouse_filter=Control.MOUSE_FILTER_STOP
    words=Label.new()
    if ResourceLoader.exists(FONT_PATH):words.add_theme_font_override("font",load(FONT_PATH))
    words.add_theme_font_size_override("font_size",23)
    words.add_theme_color_override("font_color",Color("e1d1aa"))
    words.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
    words.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
    words.mouse_filter=Control.MOUSE_FILTER_IGNORE
    shade.add_child(words)
    words.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    shade.visible=false

func entry(id:String)->Dictionary:
    for row:Dictionary in entries:
        if row.id==id:return row
    return {}

# Independent entries, not alternatives of the shared North/South game.
# The old scenes can load without an incompatible layer. Do not silently
# call that a visit or lose the last usable selection.
const ITINERARIES={
    "NN08":["C","NN","w240587939",[-115.75,.19,76.5]],
    "NN09":["J","NN","w240453459",[-9.1,.19,148.]],
    "ML07":["M","NS","w240495963",[-916.937,.18,187.353]],
    "MW04":["B","MW","w1518647173",[173.98006,.16,-157.17208]],
    "NG08":["G","NS","w240617305",[-452.28066,.16,144.24123]],
    "YT05":["P","YT","w387066475",[-255.76306,.192,358.33134]],
    "ME07":["E","ME","w265391739",[-35.883132,.12,-531.013369]],
    "ME06":["V","ME","w264580780",[112.379921,.124,61.03679]]
}
const ROUTE_KEYS={KEY_C:"NN08",KEY_J:"NN09",KEY_M:"ML07",KEY_B:"MW04",KEY_G:"NG08",KEY_P:"YT05",KEY_V:"ME06",KEY_E:"ME07"}
const EXTENDED={
    "ME07":["res://mafangshan_east_arch.tscn","res://addons/wut_me_arch/",["arch.json"],["arch.glb","ME-Arch-Sans.otf","lime_finish.gdshader","lime_glass.gdshader","arch_play.gd"]],
    "ME06":["res://mafangshan_east_forum.tscn","res://addons/wut_me_forum/",["forum.json"],["forum.glb","ME-Forum-Sans.otf","pigment.gdshader"]],
    "MW04":["res://mafangshan_west_luoying.tscn","res://addons/wut_mw_luoying/",["delta.json"],["blossom.svg","north_mass.glb","verge.glb"]],
    "NG08":["res://ng08.tscn","res://addons/wut_ng08/",["district.json","ground.dat","foot.dat"],["xiongchu.glb","approach.glb"]],
    "YT05":["res://yujiatou_artery/demo.tscn","res://yujiatou_artery/",["artery.json","ambient.dat","crowns.dat","surface.dat"],["distant_eaves.glb","shade_lane.glb"]]
}
const TRAIL_FONT=preload("res://campus_hub/Trail-SC.otf")

func trail_available(id:String,record:Dictionary)->bool:
    if not ITINERARIES.has(id):return false
    var spec:Array=ITINERARIES[id]
    var path:String=EXTENDED[id][0] if EXTENDED.has(id) else "res://"+id.to_lower()+".tscn"
    if record.get("id")!=id or record.get("scene")!=path:return false
    if record.get("trigger")!=spec[0] or record.get("map_parent")!=spec[1] or record.get("anchor")!=spec[2] or record.get("portal")!=spec[3]:return false
    var trace:String=ARCH_TRACE if id=="ME07" else (FORUM_TRACE if id=="ME06" else id)
    if record.get("trace_key")!=trace:return false
    if EXTENDED.has(id):
        var extra:Array=EXTENDED[id]
        for piece:String in extra[2]:
            if not FileAccess.file_exists(extra[1]+piece):return false
        for piece:String in extra[3]:
            if not ResourceLoader.exists(extra[1]+piece):return false
        if id=="ME07":
            return record.get("format")=="wut.me.arch/0.7.0" and record.get("look_target")==[-34.825174,3.216,-538.584058] and available("ME06")
        if id=="ME06":
            return record.get("format")=="wut.me.forum/0.6.0" and record.get("look_target")==[130.332273,7.564,41.264723] and available("MEL")
        if id=="NG08":return trail_available("ML07",entry("ML07"))
        return available("MWY" if id=="MW04" else "YTW")
    var groups:Array=["nn08","nn09"] if id=="NN09" else [id.to_lower()]
    for folder in groups:
        var base:="res://addons/wut_"+str(folder)+"/"
        if not FileAccess.file_exists(base+"spec.json"):return false
        var art:Array
        if folder=="ml07":
            art=["crossing.glb","frontages.glb","terrain.glb","markers.glb","gongfen.glb","lve.glb","yulan.glb","gongfen.svg","lve.svg","yulan.svg"]
            if not FileAccess.file_exists(base+"ground.dat") or not FileAccess.file_exists(base+"foot.dat"):return false
        else:
            art=["courtyard.glb","backdrop.glb"] if folder=="nn08" else ["south.glb"]
            if not FileAccess.file_exists(base+"contact.dat"):return false
        for model in art:
            if not ResourceLoader.exists(base+model):return false
    return true

# Separate from the 05 labs guard: its old boundary must still pass only on T.
func _forum_installed(scene:Node,record:Dictionary)->bool:
    if not is_instance_valid(scene) or not trail_available("ME06",record) or scene.scene_file_path!=record.scene:return false
    var data=scene.get("forum")
    if not data is Dictionary or data.get("schema")!=record.format or data.get("zone")!="ME":return false
    var c=scene.get("campus")
    if not is_instance_valid(c) or not scene.is_ancestor_of(c):return false
    if data.get("origin_xz_m")!=[768.,-768.] or c.info.origin_xz_m!=data.origin_xz_m:return false
    var gate:Dictionary=data.get("gates",{}).get("M",{})
    if gate.get("point")!=record.portal or gate.get("look")!=record.look_target:return false
    if c.frontage.portals.get("forum_M")!=record.portal or c.frontage.portals.get("forum_N")!=[-17.245,.122,-474.673]:return false
    if data.get("extension",[]).size()!=8 or c.frontage.get("forum_perimeter_xz")!=data.extension:return false
    if c.info.get("ground_envelope")!=[-317.,-549.,222.,366.]:return false
    var walk:Array=data.get("routes",{}).get(FORUM_TRACE,[])
    if walk.size()!=95 or walk[0]!=record.portal or c.info.routes.get(FORUM_TRACE)!=walk:return false
    if data.get("buildings",{}).size()!=6 or not data.buildings.has(record.anchor):return false
    for key in ["forum_art","labs_art","qiushi_art","lecture_art"]:
        var n=scene.get(key)
        if not is_instance_valid(n) or not c.is_ancestor_of(n):return false
    if scene.forum_art.name!=&"ME_ForumOverlay" or scene.forum_mats.size()!=8 or scene.removed_visuals.size()!=6:return false
    if scene.forum_cards.M.size()!=4 or scene.forum_cards.N.size()!=7:return false
    return is_instance_valid(scene.get("player")) and scene.has_signal("home_requested")

func _forum_arrival(scene:Node,record:Dictionary)->bool:
    if not _forum_installed(scene,record):return false
    # Invoke the existing local M handler, never broadcast a second Atlas key.
    var action:=InputEventKey.new()
    action.pressed=true
    action.physical_keycode=KEY_M
    action.keycode=KEY_M
    if scene.test_mode and DisplayServer.get_name()=="headless":action.device=17
    scene.call("_unhandled_input",action)
    return scene.player.position.distance_to(scene.campus.xyz(record.portal))<.001

# East07 extends the earlier perimeter. Keep its guard separate so that an
# old East06 scene cannot be mistaken for a working water-cement laboratory.
func _arch_installed(scene:Node,record:Dictionary)->bool:
    if not is_instance_valid(scene) or not trail_available("ME07",record) or scene.scene_file_path!=record.scene:return false
    var data=scene.get("arch")
    if not data is Dictionary or data.get("schema")!=record.format or data.get("zone")!="ME":return false
    var c=scene.get("campus")
    if not is_instance_valid(c) or not scene.is_ancestor_of(c):return false
    if data.get("origin_xz_m")!=[768.,-768.] or c.info.origin_xz_m!=data.origin_xz_m:return false
    var door:Dictionary=data.get("gates",{}).get("C",{})
    if door.get("point")!=record.portal or door.get("look")!=record.look_target:return false
    if c.frontage.portals.get("lime_C")!=record.portal or c.frontage.portals.get("forum_N")!=data.gates.N.point:return false
    if data.get("extension",[]).size()!=12 or c.frontage.get("forum_perimeter_xz")!=data.extension:return false
    var walk:Array=data.get("routes",{}).get(ARCH_TRACE,[])
    if walk.size()!=57 or walk[0]!=data.gates.N.point or walk[-1]!=walk[0] or c.info.routes.get(ARCH_TRACE)!=walk:return false
    if not c.info.routes.has(FORUM_TRACE) or data.get("buildings",{}).size()!=1 or not data.buildings.has(record.anchor):return false
    for key in ["arch_art","forum_art","labs_art","qiushi_art","lecture_art"]:
        var n=scene.get(key)
        if not is_instance_valid(n) or not c.is_ancestor_of(n):return false
    if scene.arch_art.name!=&"ME_LimeCourtOverlay" or scene.arch_mats.size()!=5 or scene.arch_labels.size()!=6:return false
    if scene.removed_visuals.size()!=7 or scene.labs.distant_proxies.has(record.anchor):return false
    return is_instance_valid(scene.get("player")) and scene.has_signal("home_requested") and scene.has_method("_arrival")

func _arch_arrival(scene:Node,record:Dictionary)->bool:
    if not _arch_installed(scene,record):return false
    # Use East07's own C action directly, without forwarding a C into the menu.
    scene.call("_arrival")
    return scene.player.position.distance_to(scene.campus.xyz(record.portal))<.001

func trail_ready(scene:Node,id:String,record:Dictionary)->bool:
    if not is_instance_valid(scene) or not trail_available(id,record) or scene.scene_file_path!=record.scene:return false
    var c=scene.get("campus")
    var p=scene.get("player")
    if not is_instance_valid(c) or not is_instance_valid(p) or not scene.is_ancestor_of(c) or not scene.is_ancestor_of(p):return false
    if Vector2(p.position.x,p.position.z).distance_to(Vector2(record.portal[0],record.portal[2]))>.06:return false
    if id=="ME07":
        if not _arch_installed(scene,record) or not scene.arch_active or scene.scene_snap or scene.q_active or scene.lab_postcards:return false
        return p.control_enabled and p.visual.visible and p.camera.current and scene.arch_index==0
    if id=="ME06":
        if not _forum_installed(scene,record) or scene.forum_area!="M" or scene.scene_snap or scene.q_active or scene.lab_postcards:return false
        return p.control_enabled and p.visual.visible and p.camera.current and scene.forum_index==0
    if id=="MW04":
        if not c.get("active_north") or c.data.get("mw04")!="mw.luoying.04/1":return false
        if c.luo.get("spawn")!=record.portal or c.luo.road_measures.get(record.anchor,{}).get("play_after",0.)<257.:return false
        if c.luo.additional.size()!=12 or c.data.buildings.size()!=62 or not c.all_materials.has("blossom"):return false
        if c.data.yifu.plan_uid!="w265390614" or scene.lighting.lanterns.size()!=5:return false
        var nodes:Array=[]
        for mesh:Node in c.geometry_nodes:
            if not is_instance_valid(mesh) or not c.is_ancestor_of(mesh):return false
            nodes.append(str(mesh.name))
        return nodes.has("north_mass") and nodes.has("verge") and nodes.has("yifu_street") and not nodes.has("mw_routes")
    if id=="YT05":
        if not scene.get("joined") or not scene.get("active_lane"):return false
        var lane=scene.get("lane")
        if not is_instance_valid(lane) or not scene.is_ancestor_of(lane) or not lane.built or lane.cut_count!=1:return false
        if lane.manifest.get("format")!="whut.yt.artery/0.5r1" or lane.manifest.get("shell",{}).get("uid")!="w378253758":return false
        if scene.west.manifest.format!="whut.yt.west/0.4" or scene.guide.lane!=lane.manifest or lane.south_lamps.size()!=7:return false
        for key in ["shade_lane","distant_eaves"]:
            if not is_instance_valid(lane.buildings.get(key)) or not lane.is_ancestor_of(lane.buildings[key]):return false
        return true
    if not c.get("applied") or not c.get("study") is Dictionary:return false
    if id=="NG08":
        if not c.get("gate_applied") or not c.get("gate_valid") or not c.get("validated") or c.study.get("version")!="ML07":return false
        if c.district.get("version")!="NG08-R1" or c.district.get("entry")!=record.portal or c.district.get("figures",[]).size()!=6:return false
        for key in ["xiongchu","approach"]:
            if not is_instance_valid(c.north_models.get(key)) or not c.is_ancestor_of(c.north_models[key]):return false
        return c.manifest.modes.get("ng08")==c.district and scene.guide.north_info==c.district and c.district.roof_ids.size()==30
    if id=="ML07":
        if not c.get("validated") or c.study.get("version")!="ML07" or c.study.get("entry")!=record.portal:return false
        if c.study.get("ridge_way")!=240495963 or c.study.get("bridge_keys")!=[840813158.,1527960393.]:return false
        if c.sprigs!={"gongfen":104,"lve":68,"yulan":29} or scene.lighting.mini_lamps.size()!=9:return false
        for k in ["terrain","crossing","markers","frontages"]:
            if not is_instance_valid(c.models.get(k)) or not c.is_ancestor_of(c.models[k]):return false
        return c.manifest.modes.get("ml07")==c.study and scene.guide.meiling==c.study
    if not c.get("candidate_ok") or not c.get("nn_active") or c.study.get("version")!="NN08":return false
    if c.study.get("hall",{}).get("uid")!="w240587939" or not c.lane_meshes.has_all(["inn","edges","boulevard"]):return false
    if c.contact_count!=3 or scene.lighting.porch.size()!=5:return false
    for k in ["courtyard","backdrop"]:
        if not is_instance_valid(c.additions.get(k)) or not c.is_ancestor_of(c.additions[k]):return false
    if id=="NN08":return c.study.shells.size()==4 and not c.study.shells.has("w240587941")
    if not c.get("approved_inputs") or not c.get("fitted") or c.local_crops!=2:return false
    if not is_instance_valid(c.road_mesh) or not c.is_ancestor_of(c.road_mesh) or c.road.get("version")!="NN09":return false
    return c.road.shells.size()==2 and c.road.shells.has_all(["w240587941","w240587942"]) and c.study.shells.size()==6

func available(id:String)->bool:
    var item:=entry(id)
    if ITINERARIES.has(id) and not trail_available(id,item):return false
    if id=="YTW" and (not ResourceLoader.exists("res://yujiatou_west/Westwalk.otf") or not FileAccess.file_exists("res://yujiatou_west/west.json")):return false
    if id=="MEL" and (not ResourceLoader.exists(LAB_FONT_PATH) or not ResourceLoader.exists("res://addons/wut_me_labs/labs.glb") or not FileAccess.file_exists("res://addons/wut_me_labs/labs.json")):return false
    return not item.is_empty() and not str(item.scene).is_empty() and ResourceLoader.exists(item.scene,"PackedScene")

func landmark_index(landmarks:Array,anchor:Dictionary)->int:
    # Match by identity, not by an order that changes as the district grows.
    var found:=-1
    for i in landmarks.size():
        if landmarks[i].label!=anchor.anchor:continue
        if anchor.has("osm") and int(landmarks[i].get("osm",-1))!=int(anchor.osm):continue
        if found!=-1:return -1
        found=i
    return found

func north_ready(campus:Node,record:Dictionary)->bool:
    # The extension can fail closed and load the old manifest; never present a
    # generic Aite spawn as the street, or clear the previous valid selection.
    if campus==null or not campus.get("nn_active") or campus.get("lane_meshes")==null:return false
    var assets:Dictionary=campus.get("lane_meshes")
    if not assets.has_all(["inn","edges","boulevard"]):return false
    var homes:Array=campus.get("manifest").modes.houses
    if homes.size()<=14 or "w"+str(int(homes[14][1]))!=record.anchor:return false
    var count:=0
    for site:Dictionary in campus.get("nn_data").buildings:
        if site.uid==record.street_anchor:count+=1
    return count==1

func qiushi_ready(scene:Node,record:Dictionary)->bool:
    # Refuse a stale East-only fallback rather than labelling it as Qiushi.
    if scene==null or scene.scene_file_path!=record.scene:return false
    var data=scene.get("qiushi")
    if not data is Dictionary or data.get("schema")!="wut.me.qiushi/0.4.0":return false
    var b:Dictionary=data.get("buildings",{})
    var passages:Dictionary=data.get("skywalks",{})
    if not b.has(record.anchor) or not passages.has_all(record.passages):return false
    if not is_instance_valid(scene.get("qiushi_art")) or not scene.is_ancestor_of(scene.qiushi_art):return false
    return data.origin_xz_m==scene.campus.info.origin_xz_m and data.portal==scene.campus.frontage.portals.qiushi

func westwalk_ready(scene:Node,record:Dictionary)->bool:
    # Never advertise a successful Westwalk arrival for a legacy YT slice or
    # a mixed scene carrying the incorrect group of roofs and doors.
    if not is_instance_valid(scene) or record.get("id")!="YTW" or record.get("map_parent")!="YT":return false
    if scene.scene_file_path!="res://yujiatou_west/demo.tscn" or scene.scene_file_path!=record.get("scene"):return false
    if not scene.get("joined") or record.get("anchor")!="w158671326":return false
    var west=scene.get("west")
    if not is_instance_valid(west) or not scene.is_ancestor_of(west):return false
    var m=west.get("manifest")
    if not m is Dictionary or m.get("format")!="whut.yt.west/0.4" or record.get("west_format")!=m.format:return false
    var keys=record.get("halls")
    if not keys is Array or keys.size()!=5 or not keys.has(record.anchor):return false
    if not m.get("entries") is Dictionary or not m.entries.has_all([record.anchor,"w158684084"]):return false
    for group in ["halls","probe_roofs"]:
        if not m.get(group) is Dictionary or m[group].size()!=5 or not m[group].has_all(keys):return false
        for key in m[group]:
            if not keys.has(key):return false
    var art=west.get("buildings")
    if not art is Dictionary or not art.has_all(["grandstand","oval","courts_west","west_roads","promenade"]):return false
    for id in keys:
        if not is_instance_valid(art.get(id)) or not west.is_ancestor_of(art[id]):return false
    return scene.campus.clipped and scene.south.clipped and scene.south.released_seam and scene.guide.west==m

func labs_ready(scene:Node,record:Dictionary)->bool:
    # A failed 05 load must never relabel the 04 garden as the lab block.
    if not is_instance_valid(scene) or record.get("id")!="MEL" or record.get("map_parent")!="ME":return false
    if scene.scene_file_path!="res://mafangshan_east_labs.tscn" or scene.scene_file_path!=record.get("scene"):return false
    if record.get("trigger")!="T" or record.get("anchor")!="w265392089" or record.get("trace_key")!="t_long_court":return false
    var data=scene.get("labs")
    if not data is Dictionary or data.get("schema")!="wut.me.labs/0.5.0" or data.schema!=record.get("format"):return false
    if not data.get("buildings") is Dictionary or not data.buildings.has_all([record.anchor,"w1491130484","w265390614"]):return false
    if not data.get("routes") is Dictionary or not data.routes.has(record.trace_key):return false
    var campus=scene.get("campus")
    if not is_instance_valid(campus):return false
    for field in ["labs_art","west_body","west_detail","qiushi_art","lecture_art"]:
        var item=scene.get(field)
        if not is_instance_valid(item) or not campus.is_ancestor_of(item):return false
    if data.get("origin_xz_m")!=[768.,-768.] or data.origin_xz_m!=campus.info.origin_xz_m:return false
    if data.get("portal")!=record.get("portal") or data.portal!=campus.frontage.portals.get("labs"):return false
    if data.get("look_target")!=record.get("look_target") or data.get("boundary")!=campus.frontage.boundary:return false
    return campus.info.ground_envelope==data.ground_envelope and data.routes[record.trace_key]==campus.info.routes.get(record.trace_key)

func _labs_arrival(scene:Node,record:Dictionary)->bool:
    if not labs_ready(scene,record):return false
    # Reuse exactly the scene's T handler (shot index, HUD mode, active
    # camera, heading and pitch). No duplicate arrival preset or fake input
    # in the public event queue. Verify before updating the last good card.
    var action:=InputEventKey.new()
    action.keycode=KEY_T
    action.physical_keycode=KEY_T
    action.pressed=true
    scene.call("_unhandled_input",action)
    var p=scene.player
    if scene.scene_snap or not scene.lab_postcards or scene.q_active or scene.lab_index!=0:return false
    if not p.control_enabled or not p.visual.visible or not p.camera.current:return false
    return p.position.distance_to(scene.campus.xyz(record.portal))<.001

func visit(id:String,alternate:=false,civil:=false)->bool:
    if busy or (alternate and civil) or ((alternate or civil) and id!="NS"):return false
    if id!="HUB" and not available(id):
        rejected.emit(id,"该片区还没有可玩的联调场景。")
        return false
    var old:=get_tree().current_scene
    if id=="HUB" and old!=null and old.scene_file_path==MENU:return false
    busy=true
    words.text="返回地图…" if id=="HUB" else "前往  "+str(entry(id).title)+" …"
    if id=="YTW":words.text="进入  "+str(entry(id).title)
    words.add_theme_font_override("font",west_font if id=="YTW" else load(FONT_PATH))
    if id=="MEL":words.add_theme_font_override("font",labs_font)
    if ITINERARIES.has(id):words.add_theme_font_override("font",forum_font if id=="ME06" else TRAIL_FONT)
    if id=="ME07":words.add_theme_font_override("font",arch_font)
    if alternate:words.text="前往  南湖 · 体育馆北门 …"
    if civil:words.text="前往  南湖 · 土木工程教学实验中心 …"
    shade.visible=true
    _travel.call_deferred(id,alternate,civil)
    return true

func _release_old(scene:Node)->void:
    if scene==null:return
    for a:AudioStreamPlayer in scene.find_children("*","AudioStreamPlayer",true,false):a.stop()
    for a:AudioStreamPlayer3D in scene.find_children("*","AudioStreamPlayer3D",true,false):a.stop()
    if scene.has_method("prepare_departure"):
        scene.call("prepare_departure")
    else:
        # Clear SkinnedMesh overrides before the Dummy renderer discards the
        # actual materials. Keep production daytime sources untouched.
        for item:MeshInstance3D in scene.find_children("*","MeshInstance3D",true,false):
            if item.skin==null or item.mesh==null:continue
            for i in item.mesh.get_surface_count():
                if item.get_surface_override_material(i)!=null:item.set_surface_override_material(i,null)

func _travel(id:String,alternate:bool,civil:bool)->void:
    await get_tree().process_frame
    var filepath:String=MENU if id=="HUB" else entry(id).scene
    var packed:=ResourceLoader.load(filepath,"PackedScene") as PackedScene
    if not packed:
        shade.visible=false
        busy=false
        rejected.emit(id,"载入失败，仍保留当前片区。")
        return
    var tree:=get_tree()
    tree.paused=false
    for act:StringName in [&"go_up",&"go_down",&"go_left",&"go_right",&"sprint",&"hop"]:
        if InputMap.has_action(act):Input.action_release(act)
    var old:=tree.current_scene
    if is_instance_valid(west_sheet):_close_west_map()
    _release_old(old)
    # With a simulated clock, the dummy audio thread must get real time
    # before the old scene's Ogg streams become unreachable.
    if DisplayServer.get_name()=="headless":
        for i in 18:
            OS.delay_msec(8)
            await tree.process_frame
    var err:=tree.change_scene_to_packed(packed)
    if err!=OK:
        shade.visible=false
        busy=false
        rejected.emit(id,"切换失败： "+str(err))
        return
    await tree.scene_changed
    var current:=tree.current_scene
    if id=="NS" and entry(id).mode=="summit":
        var guide= current.get("guide")
        if guide!=null and guide.has_method("activate"):
            var modes:Dictionary=current.campus.manifest.modes
            if civil or alternate:
                var anchor:Dictionary=entry(id).civil if civil else entry(id).alternate
                var landmarks:Array=modes.southeast.landmarks if civil else modes.sports.landmarks
                var index:=landmark_index(landmarks,anchor)
                if index<0:
                    # Never silently substitute the hill for a missing landmark.
                    shade.visible=false
                    busy=false
                    rejected.emit(id,"南院入口数据未连接。")
                    visit("HUB")
                    return
                if civil:
                    # Start on the pedestrian apron, further back than the map pin.
                    # The panorama is derived from the actual door normal; the pin
                    # and scored walking loop both keep the original close view.
                    var site:Dictionary=landmarks[index]
                    var apron:=Vector3(site.approach[0],site.approach[1],site.approach[2])
                    var door:=Vector3(site.door[0],site.approach[1],site.door[2])
                    var margin:Vector3=(apron-door).normalized()*float(anchor.setback_m)
                    guide.travel(apron+margin+Vector3.UP*.12,site.yaw,anchor.pitch_rad)
                    guide.toast("土木工程教学实验中心   ·   M  卓园与越园")
                else:
                    guide.activate("sport"+str(index))
            else:
                guide.activate("summit")
        else:
            shade.visible=false
            busy=false
            rejected.emit(id,"南院入口数据未连接。")
            return
    if id=="MWY" and (not current.campus.data.has("yifu") or current.campus.data.yifu.plan_uid!=entry(id).anchor):
        # A stale West delta can fall back to the Library scene. Never label
        # this as a successful Yifu arrival or overwrite the previous choice.
        busy=false
        rejected.emit(id,"逸夫楼与西院基础数据版本不符。")
        visit("HUB")
        return
    if id=="NN7" and not north_ready(current.campus,entry(id)):
        busy=false
        rejected.emit(id,"北街与鉴湖基础数据版本不符。")
        visit("HUB")
        return
    if id=="MEQ" and not qiushi_ready(current,entry(id)):
        busy=false
        rejected.emit(id,"求实楼与东院基础数据版本不符。")
        visit("HUB")
        return
    if id=="YTW" and not westwalk_ready(current,entry(id)):
        busy=false
        rejected.emit(id,"余家头西线与基础数据版本不符。")
        visit("HUB")
        return
    if id=="MEL":
        if not _labs_arrival(current,entry(id)):
            busy=false
            rejected.emit(id,"实验楼与东院基础数据版本不符。")
            visit("HUB")
            return
        GATE_SIGN.mount(current.campus)
    if id=="ME06":
        if not _forum_arrival(current,entry(id)):
            busy=false
            rejected.emit(id,"东院机电楼入口与基础数据版本不符。")
            visit("HUB")
            return
        GATE_SIGN.mount(current.campus)
    if id=="ME07":
        if not _arch_arrival(current,entry(id)):
            busy=false
            rejected.emit(id,"东院水泥楼与基础数据版本不符。")
            visit("HUB")
            return
        GATE_SIGN.mount(current.campus)
    if ITINERARIES.has(id) and not trail_ready(current,id,entry(id)):
        busy=false
        rejected.emit(id,"入口与基础数据版本不符。")
        visit("HUB")
        return
    if id=="MWL":
        # This is an arrival point, not a shortcut used by the route tests.
        var stair:Array=current.campus.data.library_frontage.landmarks
        var nx:float=current.campus.data.library_frontage.axis_normal_xz[0]
        var nz:float=current.campus.data.library_frontage.axis_normal_xz[1]
        current.player.respawn(Vector3(stair[0][1]+nx*4.5,.17,stair[0][2]+nz*4.5),atan2(nx,nz),.116)
    elif id=="MEF":
        GATE_SIGN.mount(current.campus)
        current.call("_select_arrival","main_gate")
        # Take in the forecourt as well as its lettering. From the outside apron,
        # walking straight reaches the existing G shortcut and then the footway.
        var axis:Vector3=current.campus.xyz(current.campus.frontage.gate.axis)
        current.player.respawn(current.player.position-axis*5.30,current.player.yaw,.093)
    elif id=="MEA":
        GATE_SIGN.mount(current.campus)
        # Frame the entire tower and leave the sign clear of the player avatar.
        # J keeps its separate close view; G and B retain their original targets.
        var pos:=Vector3(105.,.123,-137.)
        var target:Vector3=current.campus.xyz(current.academic.look_target)+Vector3(8.6,0.,0.)
        var delta:Vector3=target-(pos+Vector3.UP*current.player.focus_height)
        current.player.respawn(pos,atan2(-delta.x,-delta.z),.25)
    elif id=="MEQ":
        # Use the same south-garden framing and postcard deck as the in-scene
        # K control, not the older lecture-building or athletics spawn.
        GATE_SIGN.mount(current.campus)
        var pos:Vector3=current.campus.xyz(current.qiushi.portal)
        var direction:Vector3=current.campus.xyz(current.qiushi.look_target)-(pos+Vector3.UP*current.player.focus_height)
        current.q_active=true
        current.q_shot=0
        current.player.respawn(pos,atan2(-direction.x,-direction.z),atan2(direction.y,Vector2(direction.x,direction.z).length()))
    elif id=="YTS":
        # Keep both the glass crown and the entrance in frame, not just the doorway.
        current.player.respawn(Vector3(-8.6556,.18,674.3286),atan2(-28.1156,-6.08),.249)
    if id in ["ME","MEF","MEA","MEQ","MEL","ME06","ME07"] and current.has_signal("home_requested"):
        current.connect("home_requested",_return_north)
    if id=="HUB":
        Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
    elif DisplayServer.get_name()!="headless":
        Input.mouse_mode=Input.MOUSE_MODE_CAPTURED
    # Keep the transit layer up until the new camera has followed the spawn.
    if id!="HUB":
        for delay in 3:await tree.physics_frame
    await tree.process_frame
    active_id=id
    if id!="HUB":last_id=id
    transition_count+=1
    busy=false
    shade.visible=false
    reached.emit(id,current)

func _return_north()->void:
    visit("NN")

# The west scene has no native local map. Pause it behind a live-position
# atlas in this route only. Keep F2/F6 available even while the sheet is up.
var west_sheet:CanvasLayer
var west_map:Control
var previous_pointer:=Input.MOUSE_MODE_CAPTURED
func _open_west_map()->void:
    if active_id!="MW04" or busy or get_tree().paused:return
    var scene:=get_tree().current_scene
    if scene==null or scene.scene_file_path!=entry("MW04").scene:return
    var actor=scene.get("player")
    if not is_instance_valid(actor):return
    previous_pointer=Input.mouse_mode
    west_sheet=CanvasLayer.new()
    west_sheet.layer=940
    add_child(west_sheet)
    var shade_map:=ColorRect.new()
    shade_map.color=Color("0b213ad0")
    west_sheet.add_child(shade_map)
    shade_map.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    west_map=load("res://campus_hub/map.gd").new()
    west_map.set("entries",entries)
    west_map.set("selected","MW04")
    shade_map.add_child(west_map)
    west_map.anchor_left=.20
    west_map.anchor_right=.80
    west_map.anchor_top=.06
    west_map.anchor_bottom=.94
    west_map.call("locate_west",actor.position,actor.yaw)
    Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
    get_tree().paused=true

func _close_west_map()->void:
    if not is_instance_valid(west_sheet):return
    west_sheet.queue_free()
    west_sheet=null
    west_map=null
    get_tree().paused=false
    Input.mouse_mode=previous_pointer

func _input(event:InputEvent)->void:
    if not event is InputEventKey or not event.pressed or event.echo:return
    var k:int=event.physical_keycode if event.physical_keycode!=KEY_NONE else event.keycode
    if busy:
        get_viewport().set_input_as_handled()
        return
    if active_id=="MW04" and not event.is_command_or_control_pressed() and not event.alt_pressed:
        if is_instance_valid(west_sheet) and k in [KEY_M,KEY_ESCAPE]:
            _close_west_map()
            get_viewport().set_input_as_handled()
            return
        if k==KEY_M and not event.shift_pressed:
            _open_west_map()
            get_viewport().set_input_as_handled()
            return
    if k==KEY_F2:
        visit("HUB")
        get_viewport().set_input_as_handled()
    elif k==KEY_F6 and get_tree().current_scene!=null and get_tree().current_scene.scene_file_path in ["res://mafangshan_west.tscn","res://mafangshan_east.tscn","res://mafangshan_west_library.tscn","res://mafangshan_west_yifu.tscn","res://mafangshan_west_luoying.tscn","res://mafangshan_east_frontages.tscn","res://mafangshan_east_academic.tscn","res://mafangshan_east_qiushi.tscn","res://mafangshan_east_labs.tscn"]:
        # Older East variants and the West scene have no transfer signal.
        if not get_tree().current_scene.has_signal("home_requested"):
            _return_north()
            get_viewport().set_input_as_handled()
