extends SceneTree
# Runs only in a newly-created project with an unrelated project name and no WUT autoloads.
func _initialize() -> void:
    var v := Engine.get_version_info()
    var actual := OS.get_user_data_dir().simplify_path()
    var expected := OS.get_environment("JD2W_EXPECT").simplify_path()
    if OS.get_name() != "Windows" or v.hash != "6b1d9928daae3867beddb1110a99468b4b09cf34" or expected.is_empty() or expected != actual:
        quit(95)
        return
    var f := FileAccess.open("user://identity.json",FileAccess.WRITE)
    if f == null:
        quit(95)
        return
    f.store_string(JSON.stringify({"user_dir":actual,"hash":v.hash,"version":v.string,"platform":OS.get_name()}))
    f.close()
    quit(0)
