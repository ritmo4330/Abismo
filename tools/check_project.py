"""Check repository layout and resource references without opening the editor."""
import argparse
import fnmatch
from functools import cache
import json
import re
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
OWNED = ("game", "assets", "content", "tests", "tools", "docs")
TEXT = {".gd", ".gdshader", ".tscn", ".tres", ".dch", ".dtl", ".json", ".godot"}
IMPORTED = {".png", ".jpg", ".svg", ".ttf", ".otf", ".mp3", ".ogg", ".wav"}
RESOURCE = re.compile(r'res://([^"\\\n]+)\\?"')
NAME = re.compile(r"[a-z0-9]+(?:_[a-z0-9]+)*(?:\.[a-z0-9]+)*")
EXTERNAL = re.compile(r'^\[ext_resource .*?uid="([^"]+)" path="res://([^"]+)"', re.MULTILINE)


@cache
def resource_uid(name):
    path = ROOT / name
    for candidate in (Path(str(path) + ".uid"), Path(str(path) + ".import"), path):
        if candidate.is_file():
            with candidate.open("rb") as stream:
                header = stream.read(512).split(b"\n[", 1)[0]
            match = re.search(rb"uid://[a-z0-9]+", header)
            return match[0].decode() if match else None
    return None


def inventory():
    # Compare original spelling even on a case-insensitive filesystem.
    for folder in (*OWNED, "addons"):
        yield Path(folder)
        for path in (ROOT / folder).rglob("*"):
            if "__pycache__" not in path.parts:
                yield path.relative_to(ROOT)


def check_indexes(project, files, errors, sync):
    for extension in ("dch", "dtl"):
        entries = {}
        for path in sorted(files):
            if path.endswith("." + extension):
                name = Path(path).stem
                if name in entries:
                    errors.append(f"Duplicate Dialogic ID {name} in {path} and {entries[name]}")
                entries[name] = "res://" + path
        key = f"directories/{extension}_directory="
        match = re.search(r"^" + key + r"(\{.*?\})$", project, re.MULTILINE | re.DOTALL)
        if not match or not entries:
            errors.append(f"Missing Dialogic index or content for {extension}")
        elif json.loads(match[1]) != entries:
            if sync:
                index = json.dumps(entries, ensure_ascii=False, indent=0, sort_keys=True)
                project = project[:match.start(1)] + index + project[match.end(1):]
            else:
                errors.append(f"Stale {extension} index. Run python tools/check_project.py --sync")
    return project


def check_rooms(files, errors):
    settings = json.loads((ROOT / "content/rooms.json").read_text(encoding="utf-8"))
    art = settings["asset_root"].removeprefix("res://")
    scenes = {Path(name).stem for name in files if name.endswith(".tscn")}

    def check_view(room_id, view):
        asset = view.get("asset")
        if asset and f"{art}{asset}.png" not in files and not view.get("fallback_script"):
            errors.append(f"{room_id} has no background for {asset}")
        for variant in view.get("variants", []):
            check_view(room_id, variant)
        for child in view.get("views", {}).values():
            check_view(room_id, child)

    for room_id, room in settings["rooms"].items():
        if room_id not in scenes:
            errors.append(f"Missing scene for {room_id}")
        check_view(room_id, room)


def check_exports(files, errors):
    presets = (ROOT / "export_presets.cfg").read_text(encoding="utf-8")
    includes = re.findall(r'^include_filter="(.*)"', presets, re.MULTILINE)
    if not includes or len(includes) != len(re.findall(r"^\[preset\.\d+\]$", presets, re.MULTILINE)):
        errors.append("Every export preset needs an include_filter")
    for index, patterns in enumerate(includes):
        for name in files:
            runtime_json = name.startswith("content/") and name.endswith(".json")
            notice = name.startswith(("assets/fonts/", "assets/audio/kenney_ui/")) and name.endswith(".txt")
            if runtime_json or notice:
                if not any(fnmatch.fnmatchcase(name, rule.strip()) for rule in patterns.split(",")):
                    errors.append(f"Export preset {index} does not include {name}")


def check_uids(files, project, errors):
    owners = {}
    for name in sorted(files):
        suffix = Path(name).suffix
        if suffix not in (".uid", ".import", ".tscn", ".tres"):
            continue
        source = name.rsplit(".", 1)[0] if suffix in (".uid", ".import") else name
        uid = resource_uid(source)
        if uid is None:
            if suffix == ".uid":
                errors.append(f"Invalid UID file {name}")
            continue
        if uid in owners and owners[uid] != source:
            errors.append(f"Duplicate {uid} in {source} and {owners[uid]}")
        owners[uid] = source
    for uid in re.findall(r'"[*]?(uid://[a-z0-9]+)"', project):
        if uid not in owners:
            errors.append(f"project.godot references missing {uid}")


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--sync", action="store_true", help="Update only the two Dialogic path indexes")
    args = parser.parse_args()
    paths = list(inventory())
    files = {p.as_posix() for p in paths if (ROOT / p).is_file()}
    known = {p.as_posix() for p in paths}
    speakers = {Path(name).stem for name in files if name.endswith(".dch")}
    errors = []
    config = ROOT / "project.godot"
    original = config.read_text(encoding="utf-8")
    project = check_indexes(original, files, errors, args.sync)
    check_uids(files, project, errors)
    for path in [*paths, Path("project.godot")]:
        name = path.as_posix()
        vendor = path.parts[0] == "addons"
        if not vendor and path.name != ".gdignore" and not NAME.fullmatch(path.name):
            errors.append(f"Expected lower snake_case in {name}")
        if name != "project.godot" and name not in files:
            continue
        if vendor and path.suffix not in (".tscn", ".tres"):
            continue
        if path.suffix in (".uid", ".import"):
            source = path.with_suffix("").as_posix()
            if source not in files:
                errors.append(f"Orphan metadata {name}")
            elif path.suffix == ".import":
                data = (ROOT / path).read_text(encoding="utf-8")
                if f'source_file="res://{source}"' not in data:
                    errors.append(f"Stale source path in {name}")
        if path.suffix in (".gd", ".gdshader", ".dch", ".dtl") and name + ".uid" not in files:
            errors.append(f"Missing UID for {name}. Import the project with Godot")
        if name.startswith("assets/") and path.suffix in IMPORTED and name + ".import" not in files:
            errors.append(f"Missing import metadata for {name}. Import the project with Godot")
        if path.suffix not in TEXT or path.parts[0] == "docs":
            continue
        text = project if name == "project.godot" else (ROOT / path).read_text(encoding="utf-8-sig")
        if path.suffix == ".dtl":
            for speaker in re.findall(r"(?m)^[ \t]*(\w+)(?:[ \t]*\([^\n]*?\))?:[ \t]+", text):
                if speaker not in speakers:
                    errors.append(f"{name} uses unregistered speaker {speaker}")
        # Third-party editor scenes also contain sample paths in tooltip text.
        if vendor:
            text = "\n".join(line for line in text.splitlines() if line.startswith("[ext_resource "))
        for uid, target in EXTERNAL.findall(text):
            if resource_uid(target) != uid:
                errors.append(f"{name} has a stale UID for {target}")
        for target in RESOURCE.findall(text):
            if "%" in target or target == "addons/dialogic_additions":
                continue
            if target.rstrip("/") not in known:
                errors.append(f"{name} references missing res://{target}")
    check_rooms(files, errors)
    check_exports(files, errors)
    if errors:
        print("\n".join(sorted(set(errors))), file=sys.stderr)
        return 1
    if project != original:
        config.write_text(project, encoding="utf-8", newline="\n")
        print("Updated Dialogic indexes.")
    print("Repository layout, resource references, Dialogic indexes and export filters passed.")
    return 0


if __name__ == "__main__":
    sys.exit(main())
