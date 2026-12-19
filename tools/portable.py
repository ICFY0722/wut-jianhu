"""Build the offline Win64 GUI bundle from a verified JD2W-R2 checkout."""
import argparse
import os
from pathlib import Path
import shutil
import subprocess
import sys
import tempfile
from zipfile import ZipFile

sys.path.insert(0, str(Path(__file__).resolve().parent))
import release

BUNDLE = "WUT-Jianhu"
EMBED = "python-3.14.11-embed-amd64.zip"
# https://www.python.org/downloads/release/python-31411/
EMBED_SHA = "52b9775fe08eb7344068fb2ea161482cd78fdccbbe921603271cd60aaaec5964"
WINDOWS = release.ROOT / "windows"


def runtime(package, staging):
    release.require(release.digest(package) == EMBED_SHA, "Wrong CPython embeddable ZIP")
    files = {}
    with ZipFile(package) as archive:
        for entry in archive.infolist():
            name = entry.filename
            release.require(name.isascii() and not entry.is_dir() and Path(name).name == name
                            and ":" not in name and name not in files, f"Bad runtime entry: {name}")
            path = staging / name
            with path.open("xb") as f:
                f.write(archive.read(entry))
            files[name] = path
    release.require(len(files) == 37 and {"python.exe", "python314._pth", "python314.zip",
                    "python314.dll", "LICENSE.txt"} <= files.keys(), "Incomplete Python runtime")
    return {"runtime/" + name: path for name, path in files.items()}


def create(inputs, output):
    release.require(os.name == "nt" and sys.maxsize > 2**32, "Build on Windows x64")
    release.require(not output.exists() and output.suffix.lower() == ".zip", "Choose a new ZIP")
    game, bridge = release.check_source()
    release.check_inputs(inputs, game)
    files = release.bundle_files(inputs, game, bridge)
    for name in ("Play.cmd", "Rebuild.cmd", "START-HERE.txt"):
        files.pop(name)
    pwsh = shutil.which("pwsh.exe")
    release.require(pwsh is not None, "PowerShell 7.2+ required for the build only")
    with tempfile.TemporaryDirectory(prefix="Jianhu-build-") as tmp:
        work = Path(tmp)
        files.update(runtime(inputs / EMBED, work))
        checksums = work / "files.sha256"
        with checksums.open("x", encoding="ascii", newline="\n") as f:
            for name, path in sorted(files.items()):
                if name.startswith(("runtime/", "jd2w/", "inputs/")) or name == "play.py":
                    f.write(f"{release.digest(path)}  {name}\n")
        launcher = work / "Jianhu.exe"
        subprocess.run([pwsh, "-NoProfile", "-NonInteractive", "-File", WINDOWS / "build.ps1",
                        "-OutputFile", launcher, "-Checksums", checksums], check=True)
        bundle = {"Data/" + n: p for n, p in files.items()}
        bundle.update({"Jianhu.exe": launcher, "README.txt": WINDOWS / "README.txt"})
        release.build(output, bundle, folder=BUNDLE)


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--inputs", type=Path, required=True, help="two stock ZIPs, Godot, CPython ZIP")
    parser.add_argument("--output", type=Path, required=True, help="new portable ZIP")
    args = parser.parse_args()
    try:
        create(args.inputs.resolve(), args.output.resolve())
    except (ValueError, OSError, subprocess.CalledProcessError) as exc:
        sys.exit(str(exc))
