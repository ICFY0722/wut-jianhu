"""Offline, fail-closed preflight. No patch installation, no game launch, no cleanup."""
import argparse, hashlib, io, json, os, platform, re, secrets, shutil, stat, subprocess, sys, zipfile
from pathlib import Path, PurePosixPath

HERE = Path(__file__).absolute().parent
SCHEMA = 'wut-jianhu-jd2w-windows-native-target/v1'
ENGINE = 'Godot_v4.8-stable_win64.exe'
CONSOLE = 'Godot_v4.8-stable_win64_console.exe'
VERSION = '6b1d9928daae3867beddb1110a99468b4b09cf34'
PINS = {
    'base_sha256':'7621e551f0609544c9d2c1ce6c0492896badc7897bbdfbdceb517a556f7b9cd2',
    'patch_sha256':'2dd57d1d4598da9bcd6e1575cb879c598d8a856117f8a0f3a56874e5e11e9ba3',
    'baseline_sha256':'dac1e2fab9bc8e1446bd6cc3c8456a786502f416b8d94747eb7f45d8edca1dac',
    'policy_sha256':'d89d1e18509564f3039ea3f2de8a2f4fa61a4984cb27e6e1d465c0abc46b31dd',
    'engine_archive_sha256':'a7e86c1dcbf8a1846f5f26c3d35a2bdd222459b5fc74c52f13f4422941e38001',
    'engine_sha256':'8c7728414c31641c0ce9411dc0e00f2f06915890d7fbf94e63b6592379ee491c',
    'engine_hash':VERSION
}
CONSOLE_SHA = 'ed6b4ff9746751385a42427bc2000307002a220d3672a9aed9c0fea44669527e'
TOOLS = {'identity.gd': '755d0509f39448a7e0665990d5ffa140718b782dc50728ead5723900c11cacd2', 'physical.gd': '0b18848b912d8cd85c7c8776b73dccadee7755d56a8af867e0a6e8722d13d2c1', 'n04/entry.gd': 'b58651f35d6c2bca749e1edc9ec314f6ae087e6a9b85859a77784378dd25550d', 'n04/cut.gd': 'c4960387f8598c613f23a38bb8c7523044f6a4cfbc9d68b8457b880e72ee3122', 'ink_r2.gd': '45ddc3d167c1ae8674f84c3be9e64234ba9c34cfac13a9f1414d1385f24e92ab', 'jd2_resources.gd': 'd11f673facfa40ed0fd68c0f961a188324be2bf7f9984871e41c45a879bd44ef'}
LOADS = ['res://art/site/architecture_n03.glb', 'res://art/site/architecture.glb', 'res://art/site/streets.glb', 'res://ui/campus.ttf']
APP = 'WHUT Open World'
PROBE = 'JD2W_Qualification'
DEMO = b'config_version=5\n[application]\nconfig/name="JD2W_Qualification"\n'
class Refusal(Exception): pass
def need(cond, msg):
    if not cond: raise Refusal(msg)
def sha(data): return hashlib.sha256(data).hexdigest()
def md(data): return hashlib.md5(data, usedforsecurity=False).hexdigest()
def native():
    need(sys.platform=='win32' and os.name=='nt' and platform.machine().lower() in ('amd64','x86_64')
         and sys.maxsize>2**32 and sys.version_info >= (3,12),'requires native Windows x64 and Python 3.12+; no Windows result')
def node(p,folder=False):
    t = p.lstat()
    need(not (getattr(t,'st_file_attributes',0) & stat.FILE_ATTRIBUTE_REPARSE_POINT) and
         (stat.S_ISDIR(t.st_mode) if folder else stat.S_ISREG(t.st_mode) and t.st_nlink == 1),
         'missing or linked input: '+p.name)
    return t
def absolute(p, folder=False):
    p=Path(p)
    need(p.is_absolute() and '..' not in p.parts and 'app_userdata' not in {x.lower() for x in p.parts},
         'choose an absolute local path outside saves')
    if os.name=='nt':
        import ctypes
        need(re.fullmatch(r'[a-zA-Z]:',p.drive) and all(':' not in x and x==x.rstrip(' .') for x in p.parts[1:]),
             'no special paths')
        need(ctypes.windll.kernel32.GetDriveTypeW(ctypes.c_wchar_p(p.anchor))==3,'only local fixed disks')
    for parent in reversed(p.parents): node(parent,True)
    node(p,folder)
    need(p.resolve(strict=True)==p,'unresolved path alias')
    return p
def raw(p,limit=240_000_000):
    need(node(p).st_size <=limit,'unexpected file size: '+p.name)
    return p.read_bytes()
def pin(p,h,size=None):
    if size is not None: need(node(p).st_size==size,'wrong byte count: '+p.name)
    b=raw(p)
    need(sha(b)==h,'SHA mismatch: '+p.name)
    return b
def fresh(p,b):
    with p.open('xb') as f:f.write(b)
    pin(p,sha(b))
def config():
    absolute(HERE,True)
    base=json.loads(pin(HERE/'baseline.json',PINS['baseline_sha256']))
    policy=json.loads(pin(HERE/'policy.json',PINS['policy_sha256']))
    for n,h in TOOLS.items():pin(HERE/n,h)
    need(len(base)==1067 and policy['base']==PINS['baseline_sha256'] and
         len(policy['signed_delta'])==165 and len(policy['extra_sidecars'])==83,'bad manifest')
    return base,policy
def game_archives(base, patch, manifest):
    """Hash full archives in memory; read only game/ members on a known list."""
    bins=[pin(absolute(Path(p)),PINS[k+'_sha256'],n) for p,k,n in
        [(base,'base',102443126),(patch,'patch',794426)]]
    src={}
    for blob,count in zip(bins,(1040,30)):
        with zipfile.ZipFile(io.BytesIO(blob)) as z:
            entries=[n for n in z.namelist() if n.startswith('game/') and not n.endswith('/')]
            need(len(entries)==len(set(entries))==count,'wrong original member set')
            for n in entries: src[n[5:]]=blob
    need(src.keys()==manifest.keys(),'unknown ZIP inventory')
    return src,bins
def members(src,bins,manifest,write_to=None):
    original={}
    with zipfile.ZipFile(io.BytesIO(bins[0])) as a,zipfile.ZipFile(io.BytesIO(bins[1])) as b:
        for n,h in manifest.items():
            content=(a if src[n] is bins[0] else b).read('game/'+n)
            need(sha(content)==h,'different project member: '+n)
            if n.endswith('.import'):original[n]=content
            if write_to is not None:
                path=write_to/n
                path.parent.mkdir(parents=True,exist_ok=True)
                fresh(path,content)
    return original
def choose_engine(p):
    p=Path(p)
    need(p.name in (ENGINE,CONSOLE),'select the official 4.8 standard Win64 editor')
    if p.name==CONSOLE:
        pin(absolute(p),CONSOLE_SHA,205672)
        p=p.with_name(ENGINE)
    return pin(absolute(p),PINS['engine_sha256'],159709848)
def listed(d):
    node(d,True)
    result=set()
    for p in d.rglob('*'):
        if p.is_dir(): node(p,True)
        else:
            node(p)
            result.add(p.relative_to(d).as_posix())
    return result
def side_schema(name,b):
    if name.endswith('.uid'):
        need(re.fullmatch(rb'uid://[a-z0-9]+\n?',b),'unrecognized UID: '+name)
        return 'engine-generated-random-uid'
    pat=re.compile(rb'^uid="uid://[a-z0-9]+"$',re.M)
    need(name.endswith('.import') and b'\r' not in b and len(pat.findall(b))==1 and
        ('source_file="res://'+name[:-7]+'"').encode() in b,'wrong generated sidecar: '+name)
    return sha(pat.sub(b'uid="<engine-generated>"',b))
def sources(game,base,policy,cold):
    full=listed(game)
    extra=policy['extra_sidecars']; delta=policy['signed_delta']
    need({n for n in full if not n.startswith('.godot/')}==base.keys()|extra.keys(),'non-stock game or missing sidecar')
    for n,h in base.items():
        b=raw(game/n)
        if cold and n in delta:
            row=delta[n]
            need(n.endswith('.import') and h==row['old'] and sha(b)==row['new'],'unrecognized cold delta: '+n)
            lines=b.splitlines(keepends=True)
            for add in row['extra']:
                line=(add+'\n').encode()
                need(lines.count(line)==1,'unexpected importer rule: '+n)
                lines.remove(line)
            need(sha(b''.join(lines))==h,'migration changed more than signed defaults: '+n)
        else: need(sha(b)==h,'original guard: '+n)
    values={}
    for n,h in extra.items():
        b=raw(game/n,1_000_000)
        need(side_schema(n,b)==h,'new sidecar metadata mismatch: '+n)
        values[n]=sha(b)
    return values
def cache(game,base,extra):
    """Every remap, referenced data file, and Godot source/result checksum must agree."""
    imp=game/'.godot/imported'
    node(imp.parent,True)
    actual={'.godot/imported/'+n for n in listed(imp)}
    out={}
    for n in sorted(base.keys()|extra.keys()):
        if not n.endswith('.import'):continue
        s=raw(game/n,1_000_000).decode('utf8')
        dest=re.findall(r'^path="res://(\.godot/imported/[^/\\:"]+)"$',s,re.M)
        src=n[:-7]
        need(src in base and len(dest)==1 and dest[0] in actual and dest[0] not in out and
             'source_file="res://'+src+'"' in s and 'dest_files=["res://'+dest[0]+'"]' in s,
             'bad imported resource pointer: '+src)
        art=dest[0]
        stamp=PurePosixPath(art).with_suffix('.md5').as_posix()
        need(stamp in actual and stamp not in out,'no cache provenance: '+src)
        meta=raw(game/stamp,2048)
        buf=raw(game/art)
        need(buf and meta.decode('ascii').split()==['source_md5="'+md(raw(game/src))+'"','dest_md5="'+md(buf)+'"'],
             'cache not derived from expected source: '+src)
        out[art],out[stamp]=sha(buf),sha(meta)
    need(len(out)==560 and set(out)==actual,'unexpected native cache inventory')
    # Executable extension/patch hooks are not accepted as generated editor metadata.
    aux={}
    for n in listed(game/'.godot'):
        if n.startswith(('imported/','editor/','shader_cache/')):continue
        need(n in ('.gdignore','uid_cache.bin','global_script_class_cache.cfg'),'unexpected generated entry: '+n)
        aux[n]=sha(raw(game/'.godot'/n))
    need('uid_cache.bin' in aux,'no uid cache')
    return out,aux

def local_temp():
    native()
    local=absolute(Path(os.environ['LOCALAPPDATA']),True)
    return absolute(local/'Temp',True)
def box_env(root):
    # Do not inherit app/user paths, plugin search paths, or any WUT settings.
    env={k:os.environ[k] for k in ('SystemRoot','WINDIR','SystemDrive','COMSPEC','PROCESSOR_ARCHITECTURE','NUMBER_OF_PROCESSORS') if k in os.environ}
    system=absolute(Path(os.environ['SystemRoot']),True)
    box=root/'box'
    for n in ['Roaming','Local','Temp','Profile']:(box/n).mkdir(parents=True,exist_ok=False)
    env.update(APPDATA=str(box/'Roaming'),LOCALAPPDATA=str(box/'Local'),
        TEMP=str(box/'Temp'),TMP=str(box/'Temp'),USERPROFILE=str(box/'Profile'),
        HOME=str(box/'Profile'),PATH=str(system/'System32')+';'+str(system))
    return env
def userdata(root,name):
    return root/'box/Roaming/Godot/app_userdata'/name
def run_control(root, project, env, phase, name, options, timeout):
    native()
    exe=root/'bin'/ENGINE
    pin(exe,PINS['engine_sha256'],159709848)
    need(listed(exe.parent)=={ENGINE},'untrusted launch directory')
    log=root/(phase+'.log')
    need(not log.exists() and not log.is_symlink(),'preexisting log')
    user=userdata(root,name)
    need(str(user).startswith(str(root)) and str(project.parent)==str(root),'unexpected project path')
    flags=['--log-file',str(log),'--path',str(project),'--audio-driver','Dummy',*options]
    r=subprocess.run([str(exe),*flags],cwd=root,env={**env,'JD2W_EXPECT':user.as_posix()},
        stdin=subprocess.DEVNULL,stdout=subprocess.PIPE,stderr=subprocess.STDOUT,timeout=timeout,check=False)
    need(r.returncode==0,'official Godot rejected '+phase+' (exit '+str(r.returncode)+')')
    data=r.stdout+(raw(log,12_000_000) if log.exists() else b'')
    need(not re.search(rb'(?im)^\s*(?:ERROR|SCRIPT ERROR|Parse Error|SHADER ERROR|FATAL):',data),'engine error in '+phase)
    if phase=='import':return None
    # This path is constructed locally, never from engine output.
    target=user/(phase+'.json')
    for p in (root/'box',root/'box/Roaming',root/'box/Roaming/Godot',root/'box/Roaming/Godot/app_userdata',user):
        node(p,True)
    body=json.loads(raw(target,32768))
    control(body,root,name)
    return body
def control(d,root,name):
    need(d.get('platform')=='Windows' and d.get('user_dir')==userdata(root,name).as_posix()
        and d.get('hash')==VERSION and d.get('version')=='4.8-stable (official)','version or isolated user data not proved')
    if name==APP:
        gpu=d.get('adapter','').strip().lower()
        need(d.get('method')=='forward_plus' and d.get('driver')=='vulkan'
             and d.get('display','').lower()=='windows' and type(d.get('device_type'))==int and d['device_type'] in (1,2)
             and gpu and not re.search('llvmpipe|lavapipe|swiftshader|softpipe|software|microsoft basic|warp',gpu)
             and d.get('width',0)>=64 and d.get('height',0)>=64 and d.get('loaded') is True and d.get('resources')==LOADS
             and d.get('n04_detached_cut') is True and d.get('atlas_started') is False
             and d.get('original_author')=={'entry.gd':TOOLS['n04/entry.gd'],'cut.gd':TOOLS['n04/cut.gd']},
             'physical Forward+, frame or imported scenes unavailable')
        r=d.get('r2_resources')
        need(type(r) is dict and r.get('ok') is True and r.get('platform')=='Windows' and r.get('driver')=='vulkan'
             and r.get('native_display','').lower()=='windows' and r.get('game_route_played') is False and r.get('win_or_visual_release_approved') is False
             and r.get('actor_rig')=={'bones':27,'pad_idx':12} and r.get('r2_codepoints')==68 and r.get('n04_codepoints')==7
             and r.get('fonts')==['res://story_c01/Evening-SC.otf','res://story_c01/Afterword-SC.otf','res://campus_hub/Trail-SC.otf','res://yujiatou_south/Y01-Watch.otf','res://addons/wut_mw_hall/W01SideHall.otf','res://ui/campus.ttf']
             and set(r.get('packed_scenes',{}))=={'res://cast/xu_miao.glb','res://art/site/waterline.glb','res://art/site/landscape.glb'}
             and d.get('r2_author_sha256')==TOOLS['ink_r2.gd'] and d.get('r2_probe_sha256')==TOOLS['jd2_resources.gd'],
             'R2 native font/actor/shore import witness missing or wrong scope')
def new_root():
    parent=local_temp()
    need(len(str(parent))<=81 and shutil.disk_usage(parent).free>=2*1024**3,'short local scratch path and 2 GiB free required')
    root=parent/('JD2WQ-'+secrets.token_hex(8))
    root.mkdir(mode=0o700,exist_ok=False)
    return absolute(root,True)
def probe(src,bins,base,policy,orig,binary):
    native()
    root=new_root()
    print('Isolated qualification workspace:',root,flush=True)
    for folder in ('game','identity','bin','n04'):(root/folder).mkdir()
    exe=root/'bin'/ENGINE
    game=root/'game'
    fresh(exe,binary)
    fresh(root/'identity/project.godot',DEMO)
    for n,h in TOOLS.items():fresh(root/n,pin(HERE/n,h))
    env=box_env(root)
    ident=run_control(root,root/'identity',env,'identity',PROBE,
        ['--headless','--script',str(root/'identity.gd')],45)
    # No game files loaded until the isolated user path has been observed in-process.
    members(src,bins,base,game)
    need(not (game/'.godot').exists() and listed(game)==set(base),'not a pristine source stage')
    print('Isolated stock import; no N04e content or UI has been loaded.',flush=True)
    run_control(root,game,env,'import',APP,['--headless','--import'],420)
    extra=sources(game,base,policy,True)
    cold,aux=cache(game,base,extra)
    # Only this newly-created copy can ever reach this branch. No substitutions for a changed byte.
    for n,row in policy['signed_delta'].items():
        target=game/n
        pin(target,row['new'])
        need(sha(orig[n])==row['old']==base[n],'invalid import restoration input')
        candidate=target.with_suffix('.jd2wtmp')
        fresh(candidate,orig[n])
        candidate.replace(target)
    need(sources(game,base,policy,False)==extra,'warm source mismatch')
    print('Native Windows N04e qualification: checking Forward+, detached door cutter plus R2 shore/actor/typography; no game.',flush=True)
    pin(root/'physical.gd',TOOLS['physical.gd'])
    physical=run_control(root,game,env,'physical',APP,
        ['--rendering-method','forward_plus','--rendering-driver','vulkan','--script',str(root/'physical.gd')],120)
    need(sources(game,base,policy,False)==extra and cache(game,base,extra)==(cold,aux),'unexpected change after native probe')
    content=dict(PINS,schema=SCHEMA,status='QUALIFIED_JD2W_PREVIEW',platform='Windows',root=str(root),game=str(game),engine=str(exe),
        identity=ident,probe=physical,source_count=1067,restored_imports=165,extra_files=extra,cache_files=cold,
        cache_aux=aux,qualifier_sha256=sha(raw(HERE/'qualify.py')))
    receipt=root/'jd2w-native-qualification.json'
    fresh(receipt,(json.dumps(content,ensure_ascii=False,sort_keys=True,indent=2)+'\n').encode())
    print('QUALIFIED only for a subsequent isolated source trial; no game, patch, visuals or FPS claim.',receipt)
    return receipt
def verify_for_launch(path):
    """Revalidate local fresh-stage assets, evidence and pin set; caller separately checks actual device on each launch."""
    native()
    p=Path(path)
    need(p.name=='jd2w-native-qualification.json' and re.fullmatch('JD2WQ-[0-9a-f]{16}',p.parent.name)
         and p.parent.parent==local_temp(),'qualification must be in original private local stage')
    p=absolute(p)
    root=p.parent; game=root/'game'; exe=root/'bin'/ENGINE
    d=json.loads(raw(p,600_000))
    need(all(d.get(k)==v for k,v in PINS.items()) and d.get('schema')==SCHEMA and d.get('status')=='QUALIFIED_JD2W_PREVIEW'
        and d.get('platform')=='Windows' and d.get('root')==str(root) and d.get('game')==str(game) and d.get('engine')==str(exe)
        and d.get('qualifier_sha256')==sha(raw(HERE/'qualify.py')) and d.get('source_count')==1067 and d.get('restored_imports')==165,'wrong local result or provenance')
    base,policy=config()
    need(listed(root/'bin')=={ENGINE},'unexpected companion binary')
    pin(exe,PINS['engine_sha256'],159709848)
    for n,h in TOOLS.items():pin(root/n,h)
    for phase,key,name in [('identity','identity',PROBE),('physical','probe',APP)]:
        for parent in (root/'box',root/'box/Roaming',root/'box/Roaming/Godot',root/'box/Roaming/Godot/app_userdata',userdata(root,name)):node(parent,True)
        value=json.loads(raw(userdata(root,name)/(phase+'.json'),32768))
        control(value,root,name)
        need(value==d[key],'probe evidence changed')
    extra=sources(game,base,policy,False)
    need(extra==d['extra_files'] and cache(game,base,extra)==(d['cache_files'],d['cache_aux']),'stale import inventory')
    return d
def main():
    native()
    p=argparse.ArgumentParser(description='Qualification only. Files preflight is read-only unless --probe is selected.')
    for a in ('base','patch','engine'):p.add_argument('--'+a,type=Path,required=True)
    p.add_argument('--probe',action='store_true')
    args=p.parse_args()
    base,policy=config()
    src,bins=game_archives(args.base,args.patch,base)
    binary=choose_engine(args.engine)
    orig=members(src,bins,base)
    print('READ_ONLY_INPUTS: both original ZIPs, 1067 source hashes and official Windows 4.8 editor match. NOT QUALIFIED.',flush=True)
    if args.probe:probe(src,bins,base,policy,orig,binary)
    else:return 96
    return 0
if __name__=='__main__':
    try: sys.exit(main())
    except (Refusal, OSError, ValueError, TypeError, KeyError, AttributeError, zipfile.BadZipFile,subprocess.SubprocessError) as ex:
        print('N04e NOT QUALIFIED:',str(ex),file=sys.stderr)
        sys.exit(95)
