extends RefCounted
## Native resource evidence only, no gameplay launch/authorization or cache writes.
const HASH:="6b1d9928daae3867beddb1110a99468b4b09cf34"
const R2_HASH:="45ddc3d167c1ae8674f84c3be9e64234ba9c34cfac13a9f1414d1385f24e92ab"
const ACTOR:="res://cast/xu_miao.glb"
const PACKED:=[ACTOR,"res://art/site/waterline.glb","res://art/site/landscape.glb"]
const FONTS:=[
    "res://story_c01/Evening-SC.otf","res://story_c01/Afterword-SC.otf",
    "res://campus_hub/Trail-SC.otf","res://yujiatou_south/Y01-Watch.otf",
    "res://addons/wut_mw_hall/W01SideHall.otf","res://ui/campus.ttf"]
var out:Dictionary
func deny(reason:String)->Dictionary:
    out["error"]=reason
    return out
func inspect(author:String,expected_user:String)->Dictionary:
    out={"scope":"Jianhu added gameplay resource readback only","ok":false,
        "platform":OS.get_name(),"native_display":DisplayServer.get_name(),
        "driver":RenderingServer.get_current_rendering_driver_name(),
        "game_route_played":false,"win_or_visual_release_approved":false}
    if Engine.get_version_info().hash!=HASH or Engine.get_version_info().string!="4.8-stable (official)" or expected_user.is_empty() or OS.get_user_data_dir().simplify_path()!=expected_user.simplify_path():
        return deny("exact official engine and already isolated in-process user:// required")
    if FileAccess.get_sha256(author)!=R2_HASH:return deny("wrong authored R2 resource owner")
    var sc:=load(author) as Script
    if sc==null:return deny("R2 script not available")
    var constants:=sc.get_script_constant_map()
    if constants.get("BOOKFONTS")!=FONTS or not constants.get("WORDS") is Array:
        return deny("author fonts/glyph inventory")
    var packed_game:Dictionary={}
    for path:String in PACKED:
        var pr:=ResourceLoader.load(path) as PackedScene
        if pr==null or not pr.can_instantiate() or pr.get_state().get_node_count()<1:
            return deny("native PackedScene refused for "+path)
        packed_game[path]=pr.get_state().get_node_count()
        if path==ACTOR:
            var a:=pr.instantiate()
            if not is_instance_valid(a):return deny("missing authored actor")
            var rigs:=a.find_children("*","Skeleton3D",true,false)
            var bones:=0
            var pad:=-1
            if rigs.size()==1:
                var rig:Skeleton3D=rigs[0]
                bones=rig.get_bone_count()
                pad=rig.find_bone("Pad")
            a.free()
            if bones!=27 or pad<0:return deny("authored R2 skeleton/Pad mismatch")
            out["actor_rig"]={"bones":bones,"pad_idx":pad}
    out["packed_scenes"]=packed_game
    var fonts:Array[Font]=[]
    for path:String in FONTS:
        var f:=ResourceLoader.load(path) as Font
        if f==null:return deny("native Font refused for "+path)
        fonts.append(f)
    var checked:Dictionary={}
    for line:String in constants["WORDS"]:
        for i in line.length():
            var code:=line.unicode_at(i)
            if checked.has(code):continue
            if not fonts.any(func(f):return f.has_char(code)):
                return deny("missing R2 glyph "+line.substr(i,1))
            checked[code]=true
    var title:="门内为游戏设计"
    for i in title.length():
        if not fonts.back().has_char(title.unicode_at(i)):
            return deny("missing N04 game-design notice glyph "+title.substr(i,1))
    out["fonts"]=FONTS
    out["r2_codepoints"]=checked.size()
    out["n04_codepoints"]=title.length()
    out["ok"]=true
    return out
