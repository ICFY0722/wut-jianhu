"""Verify the tagged R2 source, or build a Windows trial from the original inputs.

This tool never launches Godot, changes an existing file, or issues a qualification.
It uses only Python's standard library. Run from a clean checkout of the release tag.
"""
from argparse import ArgumentParser
from hashlib import file_digest, sha256
import json
from pathlib import Path, PurePosixPath
import shutil
import sys
from zipfile import ZIP_DEFLATED, ZIP_STORED, ZipFile, ZipInfo

ROOT = Path(__file__).resolve().parents[1]
BRIDGE = ROOT / "jd2w"
ENGINE = "Godot_v4.8-stable_win64.exe"
BASE = "WUT-Hub36-Libraries-and-Garden-Source-Trial.zip"
PATCH = "WUT-Hub36-Optional-Campus-Trial-Patch.zip"
ARCHIVES = {
    BASE: "7621e551f0609544c9d2c1ce6c0492896badc7897bbdfbdceb517a556f7b9cd2",
    PATCH: "2dd57d1d4598da9bcd6e1575cb879c598d8a856117f8a0f3a56874e5e11e9ba3",
}
ENGINE_SHA = "8c7728414c31641c0ce9411dc0e00f2f06915890d7fbf94e63b6592379ee491c"
PINS = {
    "start_jd2w.py": "b3436af3af87a21f481fe2e72e218ffde7bf87bfc891766ebbe08b9b8d8c0f08",
    "windows-runtime.sha256": "4adfb6325cbe7b52c1aced2f8e71842467478c0cbc7f356fa2c6969a2b99648c",
}
BUNDLE = "WUT-Jianhu-JD2W-R2"
ROOT_FILES = (
    "LICENSE", "NOTICE.md", "START-HERE.txt", "BASELINE-SHA256.txt",
    "Play.cmd", "Rebuild.cmd", "play.py", "docs/ROUTE.md",
)
LICENSES = (
    "Godot-AUTHORS.md", "Godot-COPYRIGHT.txt", "Godot-LICENSE.txt",
    "OFL-NotoSansSC.txt", "Noto-CJK.txt", "CC-BY-4.0.md",
)
PICTURES = (
    "plaza", "map", "sketchbook", "teaching-building", "bike-shelter",
    "west-door", "open-doors", "vestibule", "outside",
)


def require(ok, msg):
    if not ok:
        raise ValueError(msg)


def digest(path):
    require(path.is_file() and not path.is_symlink(), f"Not a regular file: {path}")
    with path.open("rb") as f:
        return file_digest(f, "sha256").hexdigest()


def check_tree(root, expected):
    actual = {p.relative_to(root).as_posix() for p in root.rglob("*") if p.is_file()}
    require(set(expected) == actual, f"Unexpected or missing entries in {root.name}: "
            f"{sorted(set(expected) ^ actual)[:8]}")
    for name, fingerprint in expected.items():
        path = PurePosixPath(name)
        require(not path.is_absolute() and ".." not in path.parts and "\\" not in name
                and ":" not in name, f"Bad path: {name}")
        require(digest(root / name) == fingerprint, f"Changed: {root.name}/{name}")


def check_source():
    for name, fingerprint in PINS.items():
        require(digest(BRIDGE / name) == fingerprint, f"Bridge changed: {name}")
    bridge = dict(PINS)
    for line in (BRIDGE / "windows-runtime.sha256").read_text("ascii").splitlines():
        fingerprint, name = line.split("  ", 1)
        bridge[name] = fingerprint
    require(len(bridge) == 12, "Unexpected runtime manifest")
    check_tree(BRIDGE, bridge)
    originals = {}
    for line in (ROOT / "BASELINE-SHA256.txt").read_text("utf-8-sig").splitlines():
        fingerprint, name = line.split()
        originals[name] = fingerprint
    require(originals == ARCHIVES, "Wrong archive manifest")
    game = json.loads((BRIDGE / "baseline.json").read_bytes())
    require(len(game) == 1067, "Unexpected game manifest")
    check_tree(ROOT / "game", game)
    print(f"OK: {len(game)} game files and {len(bridge)} original JD2W files")
    return game, bridge


def check_inputs(inputs, game):
    for name, fingerprint in {**ARCHIVES, ENGINE: ENGINE_SHA}.items():
        require(digest(inputs / name) == fingerprint, f"Input mismatch: {name}")
    merged = {}
    for archive in ARCHIVES:
        with ZipFile(inputs / archive) as z:
            for entry in z.infolist():
                if entry.is_dir():
                    continue
                name = entry.filename
                if name.startswith("game/"):
                    merged[name[5:]] = sha256(z.read(entry)).hexdigest()
                else:
                    doc = ROOT / "docs/upstream" / name
                    require(doc.read_bytes() == z.read(entry), f"Release notes differ: {name}")
    require(merged == game, "The merged game differs from the original ZIPs")
    print("OK: both original archives, their merged contents and the Win64 engine")


def bundle_files(inputs, game, bridge):
    # A fixed allowlist avoids shipping local credentials, player data or sessions.
    files = {name: ROOT / name for name in ROOT_FILES}
    files.update({f"jd2w/{name}": BRIDGE / name for name in bridge})
    for n in LICENSES:
        files["LICENSES/" + n] = ROOT / "LICENSES" / n
    for n in PICTURES:
        files[f"docs/images/{n}.jpg"] = ROOT / "docs/images" / (n + ".jpg")
    for name in game:
        if name.endswith((".txt", ".md")):
            files["LICENSES/game/" + name] = ROOT / "game" / name
    for name in (*ARCHIVES, ENGINE):
        files["inputs/" + name] = inputs / name
    return files


def build(output, files, *, folder=BUNDLE):
    require(output.suffix.lower() == ".zip", "Output must be a ZIP file")
    checksums = {n: digest(p) for n, p in files.items()}
    output.parent.mkdir(exist_ok=True, parents=True)
    with ZipFile(output, "x") as z:
        for name, path in sorted(files.items()):
            info = ZipInfo(folder + "/" + name, (2026, 12, 19, 0, 0, 0))
            info.create_system = 3
            info.external_attr = 0o100644 << 16
            info.compress_type = ZIP_STORED if path.suffix in (".zip", ".jpg") else ZIP_DEFLATED
            with path.open("rb") as src, z.open(info, "w") as dst:
                shutil.copyfileobj(src, dst, 1024 * 1024)
    with ZipFile(output) as z:
        require(len(z.infolist()) == len(files), "Bundle contains unexpected entries")
        for name, expected in checksums.items():
            with z.open(folder + "/" + name) as src:
                require(file_digest(src, "sha256").hexdigest() == expected, f"Bad copy: {name}")
    print(f"OK: {len(files)} release members\n{digest(output)}  {output.name}")


def main():
    parser = ArgumentParser(description=__doc__)
    parser.add_argument("--inputs", type=Path, help="folder with both ZIPs and the official Win64 GUI")
    parser.add_argument("--output", type=Path, help="create a new Windows ZIP, requires --inputs")
    args = parser.parse_args()
    if args.output and not args.inputs:
        parser.error("--output requires --inputs")
    game, bridge = check_source()
    if args.inputs:
        check_inputs(args.inputs, game)
        if args.output:
            build(args.output, bundle_files(args.inputs, game, bridge))


if __name__ == "__main__":
    try:
        main()
    except (ValueError, OSError) as exc:
        sys.exit(str(exc))
