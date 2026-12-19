extends RefCounted
## Optional third evening. Old bookmark JSON is read only.
const Book := preload("res://story_c01/chronicle.gd")
const FILE := "user://wut_story_c01/afterword.json"
const FORMAT := "wut/light-afterword/1"
const ROUTES := ["caption", "margin"]
const CAST := {"caption": "shen_ke", "margin": "qiao_yue"}
const NAMES := {"caption": "沈珂", "margin": "乔悦"}
const LABEL := "给晚霞留个位"
const STATE_KEYS := ["format", "origin_choice", "origin_ending", "phase", "route"]
const COPY := {
    "offer": "我把书签描了一份，想留在南厅一晚。请沈珂写张展签，还是空一格让路过的人添一笔？原件你收好。许渺留。",
    "caption_plan": "那就托沈珂写字吧。我把纸夹好了。明晚从南门进去，在左侧找他。别替他把字写满啊。",
    "margin_plan": "那就空着，不用特意喊人。明晚再从南门进来，去右侧看一眼。说不定有人也想留下一笔。",
    "caption_find": "纸在南厅左侧。从南门往里走，沈珂就在那张纸边上。",
    "margin_find": "去南厅右侧看看。从南门往里走，纸边横着一支笔。刚才好像有人折回去了。",
    "caption_arrival": "我本来写了三行。站远半步，谁都看不清。只留一句吧：「这里可以坐一会儿」。你觉得呢？",
    "margin_arrival": "我都走过去了，又倒着走回来。画里的线能借我接一笔吗？不用写名字，还能让后来的人接着画。",
    "caption_actor_done": "好了。字旁画了把空椅子。下一个人不用先认识谁，也能坐一会儿。",
    "margin_actor_done": "我画到纸边，故意没接上最后一点。真想看看第三个人会往哪儿画。",
    "caption_display": "画旁多了一句「这里可以坐一会儿」，下面是沈珂画的一把空椅子。你的书签没动。",
    "margin_display": "纸上没有署名。乔悦的线快碰到纸边时停住了，把最后一点留给下一个人。你的书签没动。",
    "fault": "小展的记录暂时打不开。原书签没有改动。可以先去别处逛逛。"
}
var origin: Dictionary
var state: Dictionary
var unavailable := false

func _init(kept: Dictionary) -> void:
    origin = kept.duplicate()
    state = {"format":FORMAT,"origin_choice":origin.get("choice",""),"origin_ending":origin.get("ending",""),"phase":"offer","route":""}
    if not _matches_origin():
        unavailable = true
        return
    var saved := _read()
    unavailable = saved.is_empty()
    if not unavailable: state = saved

func _matches_origin() -> bool:
    if origin.get("phase") != "kept" or origin.get("format") != Book.NEW.format: return false
    if not origin.get("choice","") in Book.ROUTES: return false
    if not origin.get("ending","") in Book.ENDINGS[origin.choice]: return false
    var f := FileAccess.open(Book.FILE,FileAccess.READ)
    if not f or f.get_length() > 1024: return false
    var parser := JSON.new()
    if parser.parse(f.get_as_text()) != OK or not parser.data is Dictionary: return false
    return parser.data == origin

func _valid(d: Dictionary) -> bool:
    if d.size()!=STATE_KEYS.size(): return false
    for key in STATE_KEYS:
        if not d.get(key) is String: return false
    return d.format==FORMAT and d.origin_choice==origin.choice and d.origin_ending==origin.ending         and d.phase in ["planned","arrived","shown"] and d.route in ROUTES

func _current_empty() -> Dictionary:
    return {"format":FORMAT,"origin_choice":origin.choice,"origin_ending":origin.ending,"phase":"offer","route":""}

func _read() -> Dictionary:
    if not FileAccess.file_exists(FILE): return _current_empty()
    var f := FileAccess.open(FILE,FileAccess.READ)
    if not f or f.get_length()>1024: return {}
    var parser := JSON.new()
    if parser.parse(f.get_as_text()) != OK or not parser.data is Dictionary or not _valid(parser.data):return {}
    return parser.data

func _commit(phase: String,route: String) -> bool:
    if unavailable: return false
    if not _matches_origin() or _read()!=state:
        unavailable = true
        return false
    var next := state.duplicate()
    next.phase = phase
    next.route = route
    if state==next or not _valid(next):return false
    var path := ProjectSettings.globalize_path(FILE)
    var tmp := path + "." + str(OS.get_process_id()) + ".pending"
    # Exactly one small sidecar. The base module owns the parent folder and
    # has already made it to store the kept bookmark.
    var f := FileAccess.open(tmp, FileAccess.WRITE)
    if not f:return false
    var text := JSON.stringify(next)
    f.store_string(text)
    f.flush()
    var ok := f.get_error() == OK
    f.close()
    if not ok or FileAccess.get_file_as_string(tmp)!=text or not _matches_origin() or _read()!=state         or DirAccess.rename_absolute(tmp,path)!=OK:
        if FileAccess.file_exists(tmp): DirAccess.remove_absolute(tmp)
        unavailable = true
        return false
    if _read()!=next:
        unavailable = true
        return false
    state = next
    return true

func day() -> int:
    return 3 if state.phase in ["arrived","shown"] else 2

func chapter_station() -> String:
    return state.route if not unavailable and state.phase in ["arrived","shown"] else ""

func prompt(station: String) -> String:
    if station=="note": return "看看南厅小展"
    return "找%s聊聊小展" % NAMES[station]

func reply(station: String, i: int) -> String:
    if unavailable: return "close"
    if station=="note" and state.phase=="offer" and i in [0,1]:
        return "refresh" if _commit("planned",ROUTES[i]) else "fault"
    if station=="note" and state.phase=="planned" and i==1:
        return "close" if _commit("arrived",state.route) else "fault"
    if station==chapter_station() and state.phase=="arrived" and i==0:
        return "refresh" if _commit("shown",state.route) else "fault"
    return "close"

func page(station: String) -> Dictionary:
    var title := "便条"
    var subtitle := "南厅小展"
    var body: String = COPY.offer
    var buttons := ["请沈珂写展签","先留一格空白","先不决定"]
    var art := "open"
    var path: String = state.route
    if unavailable:
        subtitle = "暂不可用"
        body = COPY.fault
        buttons = ["收起"]
    elif state.phase=="planned":
        subtitle = "明晚见"
        body = COPY[path+"_plan"]
        buttons = ["先去逛逛","等到明晚（仅后记）"]
        art = path+"_pending"
    elif state.phase=="arrived":
        art = path+"_pending"
        if station=="note":
            subtitle = "去侧廊"
            body = COPY[path+"_find"]
            buttons = ["记住了"]
        else:
            title = NAMES[path]
            subtitle = "画边"
            body = COPY[path+"_arrival"]
            buttons = ["就这样贴上去" if path=="caption" else "好，接一笔","先去逛逛"]
    elif state.phase=="shown":
        art = path
        subtitle = "留座" if path=="caption" else "留白"
        body = COPY[path+"_display"] if station=="note" else COPY[path+"_actor_done"]
        if station!="note": title = NAMES[path]
        buttons = ["收起"]
    return {
        "title":title, "body":body, "buttons":buttons, "label":LABEL, "feeling":subtitle,
        "choice":origin.choice,"ending":origin.ending,"phase":"c01_afterword","day":day(),
        "appendix_stamp":art
    }
