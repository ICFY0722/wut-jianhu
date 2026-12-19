extends SceneTree
## Rasterize the authored vector at each native resolution for the Windows shell.
func _initialize():
    var svg:=FileAccess.get_file_as_string("res://ui/wave.svg")
    var levels:=[16,32,48,64,128,256]
    var out:=FileAccess.open("res://ui/wave.ico",FileAccess.WRITE)
    out.store_16(0)
    out.store_16(1)
    out.store_16(levels.size())
    var offset:=6+16*levels.size()
    var blobs:Array[PackedByteArray]=[]
    for dim in levels:
        var im:=Image.new()
        var err:=im.load_svg_from_string(svg,float(dim)*4./256.)
        assert(err==OK)
        im.resize(dim,dim,Image.INTERPOLATE_LANCZOS)
        var data:=im.save_png_to_buffer()
        out.store_8(dim%256)
        out.store_8(dim%256)
        out.store_16(0)
        out.store_16(1)
        out.store_16(32)
        out.store_32(data.size())
        out.store_32(offset)
        blobs.append(data)
        offset+=data.size()
    for data in blobs:out.store_buffer(data)
    out.close()
    print("Windows icon generated ",levels)
    quit()
