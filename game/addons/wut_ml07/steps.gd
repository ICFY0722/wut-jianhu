extends "res://scripts/sound.gd"
var ext:=PackedByteArray()
var local_grid:Dictionary={}

func setup(player:CharacterBody3D,layout:Dictionary)->void:
    if layout.modes.has("ml07"):
        local_grid=layout.modes.ml07.foot
        ext=FileAccess.get_file_as_bytes("res://addons/wut_ml07/foot.dat")
    super.setup(player,layout)

func terrain(pos:Vector3)->int:
    if not ext.is_empty():
        var u:=floori((pos.x-local_grid.x)*2.)
        var v:=floori((pos.z-local_grid.z)*2.)
        if u>=0 and u<local_grid.w and v>=0 and v<local_grid.h:
            var value:=ext[u+v*int(local_grid.w)]
            if value!=0:return value
    return super.terrain(pos)
