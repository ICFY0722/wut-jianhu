extends RefCounted
## This encounter is a two-evening short story, not a university calendar.
## Only explicit actions below can persist. Reopening a scene and toggling the
## rendering period cannot advance the story. Rapport is derived, never farmed.
const FILE := "user://wut_story_c01/borrowed_light.json"
const NEW := {"format":"wut/light/1", "phase":"meet", "choice":"", "ending":""}
const ROUTES := ["help", "later", "pass"]
const ENDINGS := {"help":["echo", "lag"], "later":["inside", "outside"], "pass":["pause", "hurry"]}
const TITLES := {"echo":"碰面", "lag":"慢半拍", "inside":"留座", "outside":"放学", "pause":"歇一会儿", "hurry":"风从门里来"}
const FEELING := {"echo":"速写搭档", "lag":"速写搭档", "inside":"如约而至", "outside":"如约而至", "pause":"初识", "hurry":"点头之交"}
const ACTOR_ID := "xu_miao"
const NAME := "许渺"
const EPISODE := "借一格晚霞"
const DUSK := 1
var state := NEW.duplicate()
var unavailable := false

func _init() -> void:
    var current := _read()
    unavailable = current.is_empty()
    if not unavailable: state = current

func _valid(record: Dictionary) -> bool:
    if record.size() != NEW.size(): return false
    for key in NEW:
        if not record.get(key) is String: return false
    if record.format != NEW.format: return false
    if record.phase == "meet": return record == NEW
    if record.choice not in ROUTES: return false
    if record.phase == "kept": return record.ending in ENDINGS[record.choice]
    if record.ending != "": return false
    return record.phase in ["tonight", "tomorrow"] or (record.phase == "walk" and record.choice == "help")

func _read() -> Dictionary:
    if not FileAccess.file_exists(FILE): return NEW.duplicate()
    var f := FileAccess.open(FILE, FileAccess.READ)
    if not f or f.get_length() > 1024: return {}
    var parser := JSON.new()
    if parser.parse(f.get_as_text()) != OK: return {}
    var parsed: Variant = parser.data
    if not parsed is Dictionary or not _valid(parsed): return {}
    return parsed

func _commit(next: Dictionary) -> bool:
    if unavailable or not _valid(next) or state == next: return false
    # Reject corrupt / newer / stale saves rather than overwriting them.
    if _read() != state:
        unavailable = true
        return false
    var path := ProjectSettings.globalize_path(FILE)
    if DirAccess.make_dir_recursive_absolute(path.get_base_dir()) != OK: return false
    var tmp := path + "." + str(OS.get_process_id()) + ".pending"
    var f := FileAccess.open(tmp, FileAccess.WRITE)
    if not f: return false
    var text := JSON.stringify(next)
    f.store_string(text)
    f.flush()
    var ok := f.get_error() == OK
    f.close()
    if not ok or FileAccess.get_file_as_string(tmp) != text or _read() != state: return false
    if DirAccess.rename_absolute(tmp, path) != OK: return false
    if _read() != next:
        unavailable = true
        return false
    state = next
    return true

func choose(id: String) -> bool:
    if state.phase != "meet" or id not in ROUTES: return false
    var next := state.duplicate()
    next.phase = "walk" if id == "help" else "tonight"
    next.choice = id
    return _commit(next)

func finish_walk() -> bool:
    if state.phase != "walk": return false
    var next := state.duplicate()
    next.phase = "tonight"
    return _commit(next)

func wait_one_evening() -> bool:
    if state.phase != "tonight": return false
    var next := state.duplicate()
    next.phase = "tomorrow"
    return _commit(next)

func keep(id: String) -> bool:
    if state.phase != "tomorrow" or id not in ENDINGS[state.choice]: return false
    var next := state.duplicate()
    next.phase = "kept"
    next.ending = id
    return _commit(next)

func day() -> int:
    return 2 if state.phase in ["tomorrow", "kept"] else 1

func prompt() -> String:
    if unavailable: return "速写本暂不可用"
    match state.phase:
        "meet": return "和画画的同学打个招呼"
        "walk": return "再问问怎么走"
        "tonight": return "看看许渺的速写" if state.choice == "help" else "和许渺聊两句"
        "tomorrow": return "第二天 · 再见许渺"
        _: return "随许渺翻看书签"

func page() -> Dictionary:
    var title := NAME
    var body := ""
    var buttons := ["收起"]
    var feeling := "初遇"
    var label := EPISODE
    var choice: String = state.choice
    match state.phase:
        "meet":
            body = "速写作业要画「有人经过的建筑」。可我一低头，人就走没了。你愿意从这扇门走一趟吗？"
            buttons = ["好，我走给你画", "约明晚吧", "先走一步"]
        "walk":
            feeling = "临时模特"
            body = "从南门出去，过了门槛再转身回来。别看我啊……你一看我，我也紧张。"
            buttons = ["去走一趟"]
        "tonight":
            buttons = ["先去逛逛", "等到明晚（仅支线）"]
            match choice:
                "help":
                    feeling = "临时模特"
                    body = "等一下，别动！纸上两个你，刚好在门口碰面了。明晚我带上成稿，你帮它取个名字？"
                "later":
                    feeling = "有约"
                    body = "那就明晚，还是南门。我先画楼，给你留一格没上色的晚霞。"
                "pass":
                    title = "南门"
                    feeling = "擦肩"
                    body = "你摆了摆手。晚风吹起一角纸，许渺低下头，在纸上飞快地补了一笔。"
        "tomorrow":
            match choice:
                "help":
                    feeling = "临时模特"
                    body = "昨天你回来时，影子还在往外走。我把它们画在一张书签上了。给这两个你取个名字吧。"
                    buttons = ["《碰面》", "《慢半拍》"]
                "later":
                    feeling = "有约"
                    body = "你真的来了！昨天答应留给你的那格晚霞还空着。你想往哪儿走？"
                    buttons = ["进去，给你留座", "出去，一起吃饭"]
                "pass":
                    feeling = "擦肩"
                    body = "昨天你走得真快，我只画到了门缝里灌进来的风。今天也赶时间吗？"
                    buttons = ["今天能坐一会儿", "还得赶路，回见"]
        "kept":
            label = "书签 · " + str(TITLES[state.ending])
            feeling = FEELING[state.ending]
            body = {
                "echo":"我给两个你中间加了一只手。仔细看，他们偷偷击了个掌。下次，换你画我吧。",
                "lag":"那我把影子再往后挪半格。这样就算你迟到了，也有人陪你一起跑。",
                "inside":"那你给我留靠窗的吧。我把书签画成了两把椅子，等你来的时候就不用找啦。",
                "outside":"好！我给门口添了两串脚印。第二串有点歪……我一饿，走路就这样。",
                "pause":"坐。我把昨天那一笔风留着了。今天，在它旁边画一张空长椅。",
                "hurry":"那就不耽误你了。你走你的，我画我的。下次擦肩的时候，点个头就好。"
            }[state.ending]
            buttons = ["收好书签"]
    return {"title":title,"body":body,"buttons":buttons,"label":label,"feeling":feeling,
        "choice":choice,"day":day(),"ending":state.ending,"phase":state.phase}

