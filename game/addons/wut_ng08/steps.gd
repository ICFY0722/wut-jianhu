extends "res://addons/wut_ml07/steps.gd"
var north:=PackedByteArray()
var local_tiles:Dictionary={}
func setup(player:CharacterBody3D,layout:Dictionary)->void:
    if layout.modes.has("ng08"):
        local_tiles=layout.modes.ng08.foot
        north=FileAccess.get_file_as_bytes("res://addons/wut_ng08/foot.dat")
    super.setup(player,layout)
func terrain(pos:Vector3)->int:
    if not north.is_empty() and pos.y>=-.42:
        var u:=floori((pos.x-local_tiles.x)*2.)
        var v:=floori((pos.z-local_tiles.z)*2.)
        if u>=0 and u<local_tiles.w and v>=0 and v<local_tiles.h:
            var value:=north[u+v*int(local_tiles.w)]
            if value!=0:return value
    return super.terrain(pos)
