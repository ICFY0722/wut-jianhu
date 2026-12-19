"""Local Windows launch helper. Only the unmodified JD2W code can qualify or start a session."""
import argparse
import hashlib
import os
from pathlib import Path
import re
import subprocess
import sys
import time

HOME = Path(__file__).resolve().parent
RUNTIME = HOME / 'jd2w'
INPUT = HOME / 'inputs'
RECORDS = HOME / 'local'
TEMP = Path(os.environ.get('LOCALAPPDATA', '.')) / 'Temp'
# A portable folder can be read-only or shared by several Windows accounts.
# Store only the per-user lookup record here. Qualifier and session paths are unchanged.
if Path(sys.executable).resolve() == HOME / 'runtime' / 'python.exe':
    copy_id = hashlib.sha256(os.path.normcase(str(HOME)).encode('utf8')).hexdigest()[:20]
    RECORDS = TEMP.parent / 'WUT-Jianhu' / 'JD2W-R2' / copy_id
RECEIPT = 'jd2w-native-qualification.json'
PY = [sys.executable, '-I', '-B', '-X', 'utf8']
PINS = {
    'start_jd2w.py': 'b3436af3af87a21f481fe2e72e218ffde7bf87bfc891766ebbe08b9b8d8c0f08',
    'qualify.py': '35bab468ae50739b680d21d5265903cdbf9848b06e68465c21deba0de9569150',
    'windows-runtime.sha256': '4adfb6325cbe7b52c1aced2f8e71842467478c0cbc7f356fa2c6969a2b99648c',
}


def sha(p):
    with p.open('rb') as f:
        return hashlib.file_digest(f, 'sha256').hexdigest()


def location(name):
    if not re.fullmatch('JD2WQ-[0-9a-f]{16}', name):
        raise ValueError('无效的本机目录记录')
    return TEMP / name / RECEIPT


def qualify():
    print('正在执行只读预检，随后由原版程序在新的本机目录中导入和检测显卡。请等待完成。', flush=True)
    args = PY + [RUNTIME / 'qualify.py', '--base', INPUT / 'WUT-Hub36-Libraries-and-Garden-Source-Trial.zip',
                 '--patch', INPUT / 'WUT-Hub36-Optional-Campus-Trial-Patch.zip',
                 '--engine', INPUT / 'Godot_v4.8-stable_win64.exe']
    pre = subprocess.run(args, cwd=HOME, stdout=subprocess.PIPE, encoding='utf8')
    print(pre.stdout, end='', flush=True)
    if pre.returncode != 96 or not pre.stdout.startswith('READ_ONLY_INPUTS:'):
        raise RuntimeError('原始文件预检未通过，停止启动。')
    probed = None
    with subprocess.Popen(args + ['--probe'], cwd=HOME, stdout=subprocess.PIPE, encoding='utf8') as proc:
        for line in proc.stdout:
            print(line, end='', flush=True)
            if line.startswith('Isolated qualification workspace: '):
                probed = Path(line.split(': ', 1)[1].strip())
    if proc.returncode != 0 or not probed or probed.parent != TEMP:
        raise RuntimeError('本机资格未通过，未启动游戏。')
    proof = location(probed.name)
    if not proof.is_file():
        raise RuntimeError('原版探针未产生本机资格。')
    RECORDS.mkdir(parents=True, exist_ok=True)
    with (RECORDS / (str(time.time_ns()) + '.txt')).open('x', encoding='ascii') as f:
        f.write(probed.name + ' ' + sha(proof) + '\n')
    return proof


def main():
    parser = argparse.ArgumentParser(description="鉴湖 JD2W-R2 · Windows 原生试玩")
    options = parser.add_mutually_exclusive_group()
    options.add_argument('--check', action='store_true', help='只定位本机资格文件并校验摘要')
    options.add_argument('--qualify', action='store_true', help='创建并验证全新的 Windows 环境，完成后退出')
    options.add_argument('--rebuild', action='store_true', help='创建新环境并启动游戏，旧环境保留')
    args = parser.parse_args()
    if sys.platform != 'win32' or sys.version_info < (3, 12) or sys.maxsize < 2**32:
        raise RuntimeError('需要本机 Windows x64 和 64 位 Python 3.12 或更高版本。')
    for name, digest in PINS.items():
        if sha(RUNTIME / name) != digest:
            raise RuntimeError('启动校验文件已发生变化，停止启动。' + name)
    records = sorted(RECORDS.glob('*.txt'), reverse=True)
    proof = None
    if records and not (args.rebuild or args.qualify):
        name, digest = records[0].read_text(encoding='ascii').split()
        candidate = location(name)
        if candidate.is_file():
            if sha(candidate) != digest:
                raise RuntimeError('资格记录已变化。请用 Rebuild.cmd 创建独立的新副本。')
            proof = candidate
    if args.check:
        if not proof:
            raise RuntimeError('没有本机资格记录。')
        print('已定位本机资格，未开始游戏。', proof)
        return 0
    if proof is None:
        if not INPUT.is_dir():
            raise RuntimeError('缺少 inputs 文件夹。请在 GitHub Releases 下载 Windows 试玩包，完整解压后运行 Play.cmd。')
        proof = qualify()
    if args.qualify:
        print('本机资格检查通过，未进入游戏。')
        return 0
    print('鉴湖阶段版  |  正在复核原版资格。每局使用新的隔离存档。', flush=True)
    print('总图选 01 或按回车。M 打开地图，F2 返回总图，Alt+F4 退出。', flush=True)
    return subprocess.run(PY + [RUNTIME / 'start_jd2w.py', 'on', proof], cwd=HOME).returncode


if __name__ == '__main__':
    try:
        raise SystemExit(main())
    except (OSError, ValueError, RuntimeError, subprocess.SubprocessError) as exc:
        print('鉴湖阶段版未启动。', exc, file=sys.stderr)
        raise SystemExit(95)
