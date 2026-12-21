"""Run Abismo checks with a separate Godot user directory for each test."""
import argparse
from concurrent.futures import ThreadPoolExecutor
import os
from pathlib import Path
import re
import shutil
import subprocess
import sys
import tempfile
import time

ROOT = Path(__file__).resolve().parents[1]
LOGS = ROOT / "tmp/tests"
QUICK = ["boot", "flow_config", "source_fidelity", "chapter_test", "save_restore"]
# The default cases already exercise ch2 and the dust ending.
EXTRA = {
    "chapter_test": [
        "--entry=" + key for key in (
            "ch0", "ch1", "ch3_correction", "ch3_resistance", "ch3_transcend",
            "finale_dust", "finale_godslayer", "finale_calm", "finale_clear_snow",
        )
    ],
    "runtime_routes": ["--route=calm", "--route=godslayer", "--route=clear"],
    "source_fidelity": ["--part=preprocess"],
    "static_progression": ["--study", "--corridor"],
}
ERROR = re.compile(r"SCRIPT ERROR:|ERROR:|FAIL:|There was an error|failures=[1-9]")
SHUTDOWN = re.compile(r"^ERROR: \d+ resources still in use at exit ")


def run_case(engine, scripts, case):
    name, argument = case
    label = name + ("_" + argument.removeprefix("--").split("=")[-1] if argument else "")
    log = LOGS / (label + ".log")
    command = [engine, "--path", str(ROOT)]
    if name == "folio_ui":
        # Pixel measurements require a real rendered frame.
        command += ["--audio-driver", "Dummy", "--rendering-method", "gl_compatibility"]
        if sys.platform == "win32":
            command += ["--position", "-32000,-32000"]
    else:
        command.append("--headless")
    if name == "boot":
        command += ["--quit-after", "15"]
    else:
        command += ["--script", "res://" + scripts[name].relative_to(ROOT).as_posix()]
        if argument:
            command += ["--", argument]

    start = time.monotonic()
    with tempfile.TemporaryDirectory(prefix="abismo-") as profile, log.open("wb") as out:
        env = os.environ.copy()
        for key in ("APPDATA", "LOCALAPPDATA", "XDG_DATA_HOME", "XDG_CONFIG_HOME", "XDG_CACHE_HOME", "HOME"):
            env[key] = profile
        try:
            result = subprocess.run(
                command, cwd=ROOT, env=env, stdout=out, stderr=subprocess.STDOUT,
                timeout=720 if name == "all_map_clicks" else 360,
                creationflags=getattr(subprocess, "CREATE_NO_WINDOW", 0),
            )
            status = result.returncode
        except subprocess.TimeoutExpired:
            status = "timeout"

    lines = log.read_text(encoding="utf-8", errors="replace").splitlines()
    errors = [s for s in lines if ERROR.search(s) and not SHUTDOWN.match(s)]
    passed = status == 0 and not errors
    summary = f"{'PASS' if passed else 'FAIL'} {label} ({time.monotonic() - start:.1f}s)"
    if not passed:
        summary += f" exit={status} {log}\n" + "\n".join(errors[:5])
    print(summary, flush=True)
    return passed, any(SHUTDOWN.match(s) for s in lines)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("tests", nargs="*", help="Test names without validate_ (default: quick checks)")
    parser.add_argument("--all", action="store_true", help="All scripts, chapter entries and ending routes")
    parser.add_argument("--jobs", type=int, default=2, help="Maximum concurrent Godot processes")
    args = parser.parse_args()
    scripts = {}
    for path in (ROOT / "tests").rglob("validate_*.gd"):
        key = path.stem.removeprefix("validate_")
        if key in scripts:
            parser.error(f"Duplicate test name: {key}")
        scripts[key] = path
    if args.jobs < 1 or (args.tests and args.all):
        parser.error("Use a positive --jobs value and choose either test names or --all")
    names = ["boot", *sorted(scripts)] if args.all else (args.tests or QUICK)
    cases = []
    for name in dict.fromkeys(names):
        if name != "boot" and name not in scripts:
            parser.error(f"Unknown test: {name}. Available: boot, {', '.join(sorted(scripts))}")
        cases.append((name, ""))
        if args.all:
            cases.extend((name, arg) for arg in EXTRA.get(name, []))

    if subprocess.call([sys.executable, "-X", "utf8", str(ROOT / "tools/check_project.py")]):
        return 1
    engine = shutil.which(os.environ.get("GODOT_BIN", "godot"))
    if not engine:
        parser.error("Add godot to PATH or set GODOT_BIN to the executable path")
    LOGS.mkdir(parents=True, exist_ok=True)
    (LOGS.parent / ".gdignore").touch()
    with ThreadPoolExecutor(max_workers=args.jobs) as pool:
        results = list(pool.map(lambda case: run_case(engine, scripts, case), cases))
    passed = sum(ok for ok, _ in results)
    warnings = sum(warn for _, warn in results)
    print(f"{passed}/{len(results)} passed. Logs: {LOGS}")
    if warnings:
        print(f"{warnings} runs reported resources still in use at exit. See logs for details.")
    return int(passed != len(results))


if __name__ == "__main__":
    sys.exit(main())
