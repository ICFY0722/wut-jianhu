"""WUT JD2W normal Windows source launcher; can only consume independently qualified staging."""
import hashlib
import json
import os
import platform
from pathlib import Path
import subprocess
import sys
import tempfile
import types

D=Path(__file__).resolve().parent
# Independent read-only Windows qualification module, checked before execution.
QA_SHA='35bab468ae50739b680d21d5265903cdbf9848b06e68465c21deba0de9569150'
WINDOWS_STAGE_SHA='4adfb6325cbe7b52c1aced2f8e71842467478c0cbc7f356fa2c6969a2b99648c'
SCHEMA='wut-jianhu-jd2w-windows-native-target/v1'
ENGINE_SHA='8c7728414c31641c0ce9411dc0e00f2f06915890d7fbf94e63b6592379ee491c'
ENGINE_HASH='6b1d9928daae3867beddb1110a99468b4b09cf34'
ENGINE_ARCHIVE='a7e86c1dcbf8a1846f5f26c3d35a2bdd222459b5fc74c52f13f4422941e38001'
BASE='7621e551f0609544c9d2c1ce6c0492896badc7897bbdfbdceb517a556f7b9cd2'
PATCH='2dd57d1d4598da9bcd6e1575cb879c598d8a856117f8a0f3a56874e5e11e9ba3'
BASELINE='dac1e2fab9bc8e1446bd6cc3c8456a786502f416b8d94747eb7f45d8edca1dac'
POLICY='d89d1e18509564f3039ea3f2de8a2f4fa61a4984cb27e6e1d465c0abc46b31dd'
ARGS=['--n04-private']
MAIN='Godot_v4.8-stable_win64.exe'

class Refused(Exception):pass
def need(ok,why):
    if not ok:raise Refused(why)

def pin(path,digest):
    need(path.is_file() and path.resolve()==path and not path.is_symlink(),'missing/aliased file: '+str(path))
    data=path.read_bytes()
    need(hashlib.sha256(data).hexdigest()==digest,'file hash mismatch: '+str(path))
    return data

def direct_path(raw):
    p=Path(raw)
    need(p.is_absolute() and p.resolve(strict=True)==p and not p.is_symlink() and not p.is_junction(),'path is missing, relative or aliased: '+str(p))
    return p

def check_header(q):
    need(type(q) is dict and q.get('schema')==SCHEMA and q.get('status')=='QUALIFIED_JD2W_PREVIEW' and q.get('platform')=='Windows',
         'missing actual Windows qualification; not a trial build')
    expected={'base_sha256':BASE,'patch_sha256':PATCH,'engine_archive_sha256':ENGINE_ARCHIVE,
        'engine_sha256':ENGINE_SHA,'engine_hash':ENGINE_HASH,'baseline_sha256':BASELINE,'policy_sha256':POLICY,
        'source_count':1067,'restored_imports':165}
    need(all(q.get(k)==v for k,v in expected.items()),'Windows source/engine provenance mismatch')
    need(type(q.get('extra_files')) is dict and len(q['extra_files'])==83 and
         type(q.get('cache_files')) is dict and bool(q['cache_files']),'approved sidecar/cache proof missing')
    p=q.get('probe')
    need(type(p) is dict and p.get('loaded') is True and p.get('hash')==ENGINE_HASH and p.get('version')=='4.8-stable (official)'
         and p.get('n04_detached_cut') is True and p.get('atlas_started') is False and type(p.get('resources')) is list and len(p['resources'])==4 and isinstance(p.get('user_dir'),str) and bool(p['user_dir']),'true isolated Windows original-source probe missing')
    need(type(p.get('r2_resources')) is dict and p['r2_resources'].get('ok') is True and p.get('r2_author_sha256')=='45ddc3d167c1ae8674f84c3be9e64234ba9c34cfac13a9f1414d1385f24e92ab','independent R2 native evidence missing')

def verify_sources():
    raw=pin(D/'windows-runtime.sha256',WINDOWS_STAGE_SHA)
    for line in raw.decode('ascii').splitlines():
        h,name=line.split('  ',1)
        f=D/name
        need(f.resolve().is_relative_to(D),'not a private runtime member')
        pin(f,h)

def run_checker(proof):
    need(len(QA_SHA)==64,'independent Windows checker has not been pinned')
    f=D/'qualify.py'
    code=pin(f,QA_SHA)
    module=types.ModuleType('qualify')
    module.__file__=str(f)
    sys.modules[module.__name__]=module
    exec(compile(code,str(f),'exec'),module.__dict__)
    check=getattr(module,'verify_for_launch',None)
    need(callable(check),'signed verifier does not implement the required read-only launch contract')
    try:
        data=check(proof)
    except module.Refusal as err:
        raise Refused('independent qualification refused: '+str(err)) from None
    check_header(data)
    return data

def make_run(area,proof,proof_sha,mode):
    home=area/'JD2W-play-sessions'
    home.mkdir(mode=0o700,exist_ok=True)
    direct_path(str(home))
    session=Path(tempfile.mkdtemp(dir=home,prefix='play-'))
    roaming=session/'Roaming'
    local=session/'Local'
    temp=session/'Temp'
    profile=session/'Profile'
    for p in (roaming,local,temp,profile):p.mkdir(mode=0o700)
    user=roaming/'Godot/app_userdata/WHUT Open World'
    # As in V1 QA, keep only required system values; don't inherit plugin DLL,
    # Vulkan-loader overrides, user settings paths or alternate HOME.
    system=direct_path(os.environ['SystemRoot'])
    env={k:os.environ[k] for k in ('SystemRoot','WINDIR','SystemDrive','COMSPEC','PROCESSOR_ARCHITECTURE','NUMBER_OF_PROCESSORS') if k in os.environ}
    env.update(PATH=str(system/'System32')+';'+str(system),USERPROFILE=profile.as_posix(),HOME=profile.as_posix(),
       APPDATA=roaming.as_posix(),LOCALAPPDATA=local.as_posix(),TEMP=temp.as_posix(),TMP=temp.as_posix(),
       JD2W_EXPECTED_USER=user.as_posix(),JD2W_PROOF=proof.as_posix(),
       JD2W_PROOF_SHA=proof_sha,JD2W_SESSION=session.as_posix(),JD2W_MODE=mode)
    return session,user,env

def argument_path(argv):
    need(len(argv)==2 and argv[0] in ('on','off'),'usage: python -B start_windows.py on|off <absolute path to actual jd2w-native-qualification.json>')
    p=Path(argv[1])
    need(p.is_absolute() and p.name=='jd2w-native-qualification.json','only the original absolute jd2w-native-qualification.json is accepted')
    return p

def start(argv):
    need(platform.system()=='Windows' and platform.machine().lower() in {'amd64','x86_64'} and hasattr(Path,'is_junction'),
        'Windows x64 / Python 3.12 is required; this Linux run is not a Windows qualification')
    file=argument_path(argv)
    verify_sources()
    # The qualifier rejects non-qualified parent paths before any file contents are read.
    q=run_checker(file)
    file=direct_path(str(file))
    before=file.read_bytes()
    need(json.loads(before)==q,'qualification changed after independently verifying actual files')
    root=direct_path(q['root'])
    game=direct_path(q['game'])
    engine=direct_path(q['engine'])
    need(file==root/'jd2w-native-qualification.json' and game==root/'game' and engine==root/'bin'/MAIN,
        'expected a complete independent Windows staging area, not the original checkout')
    session,user,env=make_run(root,file,hashlib.sha256(before).hexdigest(),argv[0])
    args=[str(engine),'--rendering-method','forward_plus','--rendering-driver','vulkan',
          '--log-file',str(session/'jd2w-preview.log'),'--path',str(game),'--script',str(D/'windows_play.gd'),'--',*(ARGS if argv[0]=='on' else [])]
    print('独立鉴湖进程，会话日志: '+str(session/'jd2w-preview.log'),flush=True)
    return subprocess.run(args,env=env,cwd=session,check=False).returncode

if __name__=='__main__':
    try:
        sys.exit(start(sys.argv[1:]))
    except (Refused,OSError,ValueError,KeyError,TypeError,RuntimeError) as err:
        print('JD2W 保持原状: '+str(err),file=sys.stderr)
        sys.exit(95)
