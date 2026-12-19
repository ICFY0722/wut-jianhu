extends RefCounted
## N04e geometric cut only. Barycentric interpolation preserves imported
## attributes; every triangle not intersecting the exact aperture keeps its
## old indices. Runtime helper, never imported into the game project.
const LO:=Vector3(-1.984,-.215,-.016)
const HI:=Vector3(-.086,2.447,2.207)
const PAD:=.000015
const BASIS_POINTS:=[Vector3(1,0,0),Vector3(0,1,0),Vector3(0,0,1)]
const PLANES:=[[0,-1],[0,1],[1,-1],[1,1],[2,-1],[2,1]]
var why:=""
var atlas:Dictionary={}
func point(verts:PackedVector3Array,w:Vector3)->Vector3:
    return verts[0]*w.x+verts[1]*w.y+verts[2]*w.z
func cut(verts:PackedVector3Array)->Dictionary:
    for axis in 3:
        if minf(verts[0][axis],minf(verts[1][axis],verts[2][axis]))>=HI[axis]-PAD or maxf(verts[0][axis],maxf(verts[1][axis],verts[2][axis]))<=LO[axis]+PAD:
            return {}
    var inner:Array[Vector3]=[Vector3(1,0,0),Vector3(0,1,0),Vector3(0,0,1)]
    var outside:Array=[]
    for plane in PLANES:
        var axis:int=plane[0]
        var sign_:float=float(plane[1])
        var line:float=HI[axis] if sign_>0. else LO[axis]
        var low:Array[Vector3]=[]
        var high:Array[Vector3]=[]
        for j in inner.size():
            var a:Vector3=inner[j]
            var b:Vector3=inner[(j+1)%inner.size()]
            var d:float=sign_*(point(verts,a)[axis]-line)
            var e:float=sign_*(point(verts,b)[axis]-line)
            if d<=PAD:low.append(a)
            if d>PAD:high.append(a)
            if (d>PAD)!=(e>PAD):
                var w:Vector3=a.lerp(b,d/(d-e))
                low.append(w);high.append(w)
        if low.size()<3:return {}
        if high.size()>=3:outside.append(high)
        inner=low
    var area:float=0.
    for j in range(1,inner.size()-1):
        area+=(point(verts,inner[j])-point(verts,inner[0])).cross(point(verts,inner[j+1])-point(verts,inner[0])).length()*.5
    if area<.0000005:return {}
    return {"pieces":outside,"removed_m2":area}
func weight(a:Variant,ids:Vector3i,w:Vector3)->Variant:
    return a[ids.x]*w.x+a[ids.y]*w.y+a[ids.z]*w.z
func vertex(ar:Array,ids:Vector3i,w:Vector3)->int:
    var next:int=ar[0].size()
    for j in [0,1,3,4]:
        if ar[j]==null:continue
        var data:Variant=ar[j]
        var val:Variant=weight(data,ids,w)
        if j==1:val=val.normalized()
        data.append(val);ar[j]=data
    if ar[2]!=null:
        var data:PackedFloat32Array=ar[2]
        var d:=Vector3(0.,0.,0.);var si:float=0.
        for i in 3:
            var index:=ids[i]*4
            d+=Vector3(data[index],data[index+1],data[index+2])*w[i]
            si+=data[index+3]*w[i]
        d=d.normalized()
        data.append_array(PackedFloat32Array([d.x,d.y,d.z,1. if si>=0. else -1.]))
        ar[2]=data
    return next
func face_points(pts:PackedVector3Array,ids:Vector3i,space:Transform3D)->PackedVector3Array:
    return PackedVector3Array([space*pts[ids.x],space*pts[ids.y],space*pts[ids.z]])
func arrays(ar:Array,space:Transform3D,kind:String)->Dictionary:
    var supported:Array=[0,1,2,3,4,12]
    for j in ar.size():
        if ar[j]!=null and not j in supported:why="unknown vertex attribute %d"%j;return {}
    if not ar[0] is PackedVector3Array or not ar[12] is PackedInt32Array:why="target topology";return {}
    for j:int in [1,2,3,4]:
        if ar[j]!=null and ar[j].size()!=ar[0].size()*(4 if j==2 else 1):why="attribute stride";return {}
    var pts:PackedVector3Array=ar[0]
    var ids:PackedInt32Array=ar[12]
    if ids.size()%3!=0:why="bad indices";return {}
    var bound:=space.affine_inverse()*AABB(LO,HI-LO)
    var newmesh:Array=ar.duplicate()
    for slot:int in [0,1,2,3,4]:
        if ar[slot]!=null:newmesh[slot]=ar[slot].duplicate()
    var nid:=PackedInt32Array()
    var touches:=PackedInt32Array()
    var prioroutside:=PackedInt32Array()
    var styles:=PackedInt32Array()
    var removed:=0.
    for i in range(0,ids.size(),3):
        var key:=Vector3i(ids[i],ids[i+1],ids[i+2])
        var coarse:=AABB(pts[key.x],Vector3.ZERO).expand(pts[key.y]).expand(pts[key.z])
        var a:=face_points(pts,key,space) if bound.intersects(coarse.grow(.0001)) else PackedVector3Array()
        var hit:=cut(a) if a.size()==3 else {}
        if hit.is_empty():
            nid.append(key.x);nid.append(key.y);nid.append(key.z)
            prioroutside.append(i/3)
            continue
        touches.append(i/3)
        removed+=hit.removed_m2
        for poly in hit.pieces:
            for j in range(1,poly.size()-1):
                var x:Vector3=poly[0];var y:Vector3=poly[j];var z:Vector3=poly[j+1]
                var point_a:=point(a,x);var point_b:=point(a,y);var point_c:=point(a,z)
                if (point_b-point_a).cross(point_c-point_a).length_squared()<1e-15:continue
                nid.append(vertex(newmesh,key,x));nid.append(vertex(newmesh,key,y));nid.append(vertex(newmesh,key,z))
                styles.append(i/3)
    newmesh[12]=nid
    return {"array":newmesh,"initial":ids.size()/3,"unchanged":prioroutside,"changed":touches,"added_for":styles,"removed_m2":removed,"surface":kind}
func raw_kept(record:Dictionary,old:Array,b:Dictionary)->Dictionary:
    if not record.has("index_data") or not record.has("index_count") or not record.index_data is PackedByteArray:
        why="old native index records";return {}
    var oldbytes:PackedByteArray=record.index_data
    var ns:int=old[12].size()
    if ns<=0 or record.index_count!=ns:why="native index count";return {}
    var stride:int=oldbytes.size()/ns
    if not stride in [2,4] or stride*ns!=oldbytes.size():why="native index stride";return {}
    var keep:PackedInt32Array=b.unchanged
    var counts:=keep.size()*3
    var v:=PackedByteArray()
    v.resize(counts*stride)
    for a_ in keep.size():
        var dst:int=a_*stride*3
        var src:int=keep[a_]*stride*3
        for b_ in range(3*stride):v[dst+b_]=oldbytes[src+b_]
    var r:=record.duplicate()
    r.index_data=v
    r.index_count=counts
    return r
func local_patch(old:Array,info:Dictionary)->Array:
    var nx:int=old[0].size()
    var a:Array=info.array.duplicate()
    for j in [0,1,2,3,4]:
        if a[j]!=null:a[j]=a[j].slice(nx*(4 if j==2 else 1))
    var count:int=a[0].size()
    if count%3!=0 or count!=info.added_for.size()*3:why="candidate patch triangle count vs exact surviving faces";return []
    var ix:=PackedInt32Array()
    ix.resize(count)
    for j in count:ix[j]=j
    a[12]=ix
    return a
func mesh(old:ArrayMesh,space:Transform3D,tag:String,shadow:bool=false)->ArrayMesh:
    if old==null or old.get_blend_shape_count()!=0:why="mesh missing or blend";return null
    var result:=ArrayMesh.new()
    var data:Array=[]
    var source_raw:Variant=old.get("_surfaces")
    if not source_raw is Array or source_raw.size()!=old.get_surface_count():why="pinned original surface records";return null
    var raw:Array=[]
    var extra:Array=[]
    var extra_src:Array=[]
    var keep_data:Array=[]
    var is_base:=tag.begins_with("base")
    var vars:Array=([1] if is_base else [1,2,3,4,5])
    var exists_expected:=0
    for i in old.get_surface_count():
        if old.surface_get_primitive_type(i)!=Mesh.PRIMITIVE_TRIANGLES:why="different triangle primitive";return null
        var before:Array=old.surface_get_arrays(i)
        var n:String=str(old.surface_get_material(i).resource_name) if old.surface_get_material(i) else "shadow"
        var info:Dictionary=arrays(before,space,n) if i in vars else {"array":before,"initial":before[12].size()/3,"changed":[],"unchanged":[],"added_for":[],"removed_m2":0.,"surface":n}
        if info.is_empty():return null
        var changed:int=info.changed.size()
        if is_base and i in vars and changed!=1:why="old N04 wall requires precisely the lower triangle; got "+str(info.changed);return null
        if not is_base and i in vars and not changed in range(2,80):why="recess topology does not localize "+n+":"+str(info.changed);return null
        exists_expected+=changed
        if source_raw[i].has("lods") and not source_raw[i].lods.is_empty():why="untested distance LOD";return null
        if changed==0:
            raw.append(source_raw[i]);keep_data.append(null)
            data.append({"surface":n,"initial":info.initial,"changed":[],"replacement":[],"final":info.initial,"area_m2":0.,"original_packed":true})
            continue
        var kept:=raw_kept(source_raw[i],before,info)
        if kept.is_empty():return null
        raw.append(kept)
        keep_data.append(info.unchanged)
        var arr:=local_patch(before,info)
        if arr.is_empty():return null
        if not arr[0].is_empty():
            var patch:=ArrayMesh.new()
            patch.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arr,[],{},0)
            patch.surface_set_material(0,old.surface_get_material(i))
            patch.surface_set_name(0,old.surface_get_name(i)+"_N04e_remainder")
            var decoded:Array=patch.surface_get_arrays(0)
            if decoded.size()!=Mesh.ARRAY_MAX or decoded[0]!=arr[0] or decoded[12]!=arr[12]:why="local patch changed exact authored positions/indices";return null
            var packed:Variant=patch.get("_surfaces")
            if not packed is Array or packed.size()!=1:why="patched surface packing";return null
            extra.append(packed[0]);extra_src.append(i)
        data.append({"surface":n,"initial":info.initial,"changed":Array(info.changed),"replacement":Array(info.added_for),"retained":info.unchanged.size(),"area_m2":info.removed_m2,"original_packed_except_indices":true})
    if exists_expected==0:why="no actual cut";return null
    raw.append_array(extra)
    result.set("_surfaces",raw)
    if result.get_surface_count()!=raw.size() or result.get("_surfaces")!=raw:why="raw surfaces not byte-preserved by native importer";return null
    for i in old.get_surface_count():
        if keep_data[i]==null:continue
        var after:Array=result.surface_get_arrays(i)
        var before:Array=old.surface_get_arrays(i)
        for j in [0,1,2,3,4]:
            if before[j]!=after[j]:why="original decoded attribute drift "+tag+":"+str(i)+":"+str(j);return null
        var ix:PackedInt32Array=after[12]
        for j in keep_data[i].size():
            var offset:int=keep_data[i][j]*3
            if ix[j*3]!=before[12][offset] or ix[j*3+1]!=before[12][offset+1] or ix[j*3+2]!=before[12][offset+2]:why="original untouched triangle mismatch";return null
    if not shadow:result.lightmap_size_hint=old.lightmap_size_hint
    result.resource_name=old.resource_name+"_N04e_near_only"
    result.custom_aabb=old.custom_aabb
    if not shadow:
        var shade:=mesh(old.shadow_mesh,space,tag+"_shadow",true)
        if shade==null:return null
        if atlas[tag+"_shadow_extra"]!=extra_src:why="colored and shadow surface splits do not match";return null
        result.shadow_mesh=shade
    atlas[tag]=data
    atlas[tag+"_extra"]=extra_src
    return result
func collision_cut(old:ConcavePolygonShape3D)->ConcavePolygonShape3D:
    if not old or old.get_faces().size()!=240:why="N04Arcade original shape";return null
    var verts:PackedVector3Array=old.get_faces()
    var out:=PackedVector3Array()
    var touches=[]
    var exact_shapes=[]
    var preserve:=0
    for i in range(0,verts.size(),3):
        var triangle:=PackedVector3Array([verts[i],verts[i+1],verts[i+2]])
        var c:=cut(triangle)
        if c.is_empty():out.append_array(triangle);preserve+=1;continue
        touches.append(i/3)
        var bb:=AABB(triangle[0],Vector3.ZERO).expand(triangle[1]).expand(triangle[2])
        exact_shapes.append([i/3,bb.position,bb.end])
        for poly in c.pieces:
            for j in range(1,poly.size()-1):
                var x:=point(triangle,poly[0]);var y:=point(triangle,poly[j]);var z:=point(triangle,poly[j+1])
                if (y-x).cross(z-x).length_squared()<1e-15:continue
                out.append(x);out.append(y);out.append(z)
    if touches!=[0,1,6,7,8,9,14,15]:why="exact N04Arcade front/back and born underside triangles, got "+str(touches);return null
    var newshape:=ConcavePolygonShape3D.new()
    newshape.backface_collision=old.backface_collision
    newshape.set_faces(out)
    atlas["collision"]={"original":80,"preserved":preserve,"touched":touches,"local_sections":exact_shapes,"final":out.size()/3}
    return newshape

