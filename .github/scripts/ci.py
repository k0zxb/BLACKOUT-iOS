"""Helpers for ios.yml. Kept out of the YAML so they can be tested on any machine: python3 ci.py selftest"""
import json
import os
import re
import shutil
import subprocess
import sys
from pathlib import Path

DIAGNOSTIC = re.compile(
    r"^(?:(?P<path>/.+?)(?::(?P<line>\d+))?(?::(?P<col>\d+))?: |(?P<tool>[\w./ +-]+: )?)"
    r"(?:fatal )?(?P<kind>error|warning): (?P<text>.+)$")
# Swift Testing prints failures in its own format.
SWIFT_TESTING = re.compile(r"recorded an issue.*? at (?P<file>[\w+-]+\.swift):(?P<line>\d+):\d+: (?P<text>.+)$")
STATUS = re.compile(r"^\*\* .+ \*\*$|^\s*Executed \d+ tests?|Test run with \d+ tests?|^Restarting after|"
                    r"^Test Case .* (passed|failed) \(")
LINKER = re.compile(r"^(ld: |Undefined symbols|duplicate symbol)")
BLOCK_START = re.compile(r"^(The following build commands failed:|Failing tests:|Testing failed:|Undefined symbols)")


def version(text):
    return tuple(int(part) for part in re.findall(r"\d+", text)[:2])


def choose(devices, sdk):
    """(main, small) simulators on the newest iOS runtime the selected Xcode can build for; small may be None."""
    runtimes = {}
    for runtime, entries in devices.items():
        match = re.search(r"\.iOS-([\d-]+)$", runtime)
        phones = [d for d in entries if d.get("isAvailable", True) and d["name"].startswith("iPhone")]
        if match and any(re.fullmatch(r"iPhone \d+( Pro)?", d["name"]) for d in phones):
            runtimes[version(match[1])] = phones
    if not runtimes:
        sys.exit("::error::No available iPhone simulator. See the simulator list in the previous step.")
    newest = max([v for v in runtimes if v <= version(sdk)] or runtimes)
    phones = runtimes[newest]
    # Highest number first; the standard model before the Pro.
    main = max((d for d in phones if re.fullmatch(r"iPhone \d+( Pro)?", d["name"])),
               key=lambda d: (version(d["name"]), "Pro" not in d["name"]))
    small = next((d for pattern in (r"iPhone SE", r"iPhone \d+ mini", r"iPhone \d+e$")
                  for d in phones if re.match(pattern, d["name"])), None)
    return main, small, ".".join(map(str, newest))


def pick():
    run = lambda *args: subprocess.run(args, check=True, capture_output=True, text=True).stdout
    devices = json.loads(run("xcrun", "simctl", "list", "devices", "available", "-j"))["devices"]
    main, small, ios = choose(devices, run("xcrun", "--sdk", "iphonesimulator", "--show-sdk-version"))
    print(f"iOS {ios}: main {main['name']}, small {small['name'] if small else 'none'}")
    with open(os.environ["GITHUB_OUTPUT"], "a") as output:
        output.write(f"main={main['udid']}\nsmall={small['udid'] if small else ''}\n")


def parse(lines):
    """Yields (kind, text, file, line); kind is error, warning or info. Repeated diagnostics are dropped."""
    workspace = os.environ.get("GITHUB_WORKSPACE", "").rstrip("/") + "/"
    seen, in_block = set(), False
    for raw in lines:
        text = raw.rstrip()
        in_block = bool(BLOCK_START.match(text)) or (in_block and text[:1].isspace())
        if match := DIAGNOSTIC.match(text):
            path = (match["path"] or "").removeprefix(workspace)
            message = (match["tool"] or "") + match["text"]
            item = (match["kind"], message, path, match["line"] or "")
        elif match := SWIFT_TESTING.search(text):
            item = ("error", match["text"], f"BlackoutTests/{match['file']}", match["line"])
        elif LINKER.match(text):
            item = ("error", text, "", "")
        elif in_block or STATUS.search(text):
            yield "info", text, "", ""
            continue
        else:
            continue
        if item not in seen:
            seen.add(item)
            yield item


def report(name):
    """Reads xcodebuild output on stdin; prints what matters, annotates and writes the job summary."""
    escape = lambda s: s.replace("%", "%25").replace("\r", "%0D").replace("\n", "%0A")
    errors, warnings, status, tail = [], 0, "", []
    sys.stdin.reconfigure(encoding="utf-8", errors="replace")

    def lines():
        for line in sys.stdin:
            tail.append(line)
            del tail[:-60]
            yield line

    for kind, text, path, line in parse(lines()):
        where = f"{path}:{line}: " if line else f"{path}: " if path else ""
        if kind == "info":
            print(text, flush=True)
            if text.startswith("** "):
                status = text.strip("* ")
            continue
        print(f"{where}{kind}: {text}", flush=True)
        if kind == "warning":
            warnings += 1
            continue
        errors.append(f"{where}{text}")
        if len(errors) <= 10:  # GitHub shows at most 10 error annotations per step.
            location = f"file={escape(path)},line={line}," if path and line else ""
            print(f"::error {location}title={name}::{escape(text)}", flush=True)

    summary = [f"### {name}: {status or 'no final status'}", f"{len(errors)} errors, {warnings} warnings", ""]
    if errors:
        summary += ["```", *errors[:200], "```"]
    elif "SUCCEEDED" not in status:
        print("No error line recognised. Last lines of the log:\n" + "".join(tail))
        summary += ["Last lines of the log:", "```", *(line.rstrip() for line in tail), "```"]
    if path := os.environ.get("GITHUB_STEP_SUMMARY"):
        with open(path, "a", encoding="utf-8") as output:
            output.write("\n".join(summary) + "\n\n")


def attachment_name(suggested):
    """xcresulttool appends "_<index>_<UUID>" to the name the test gave."""
    name = re.sub(r"_\d+_[0-9A-Fa-f-]{36}(?=\.\w+$|$)", "", suggested)
    return re.sub(r"[^\w.\- ]+", "-", name)


def rename(folder):
    """Renames exported attachments from their UUIDs to the names the tests gave them."""
    folder = Path(folder)
    manifest = folder / "manifest.json"
    for test in json.loads(manifest.read_text(encoding="utf-8")):
        for item in test["attachments"]:
            source = folder / item["exportedFileName"]
            wanted = Path(attachment_name(item.get("suggestedHumanReadableName") or source.name))
            target, copy = folder / wanted.name, 2
            while target.exists() and target != source:
                target, copy = folder / f"{wanted.stem}-{copy}{wanted.suffix}", copy + 1
            if source.exists():
                shutil.move(source, target)
                print(target.name)


def selftest():
    import tempfile
    device = lambda name: {"name": name, "udid": name, "isAvailable": True}
    prefix = "com.apple.CoreSimulator.SimRuntime."
    devices = {prefix + "iOS-26-2": [device("iPhone 16e"), device("iPhone 17")],
               prefix + "iOS-26-5": [device(n) for n in ("iPad mini (A17 Pro)", "iPhone 17 Pro", "iPhone 17",
                                                         "iPhone 17 Pro Max", "iPhone 17e", "iPhone Air")],
               prefix + "iOS-27-0": [device("iPhone 18")], prefix + "watchOS-26-0": [device("Apple Watch")]}
    main, small, ios = choose(devices, "26.5\n")
    assert (main["name"], small["name"], ios) == ("iPhone 17", "iPhone 17e", "26.5")
    assert choose({prefix + "iOS-27-0": [device("iPhone 18 Pro")]}, "26.5")[:2] == (device("iPhone 18 Pro"), None)

    os.environ["GITHUB_WORKSPACE"] = "/w/app"
    log = """\
CompileSwift normal arm64 /w/app/Blackout/A.swift
/w/app/Blackout/A.swift:3:9: error: cannot find 'x' in scope
/w/app/Blackout/A.swift:3:9: error: cannot find 'x' in scope
/w/app/Blackout/A.swift:4:1: warning: unused
/w/app/BlackoutUITests/J.swift:20: error: -[BlackoutUITests.J testJ] : XCTAssertTrue failed
/w/app/Blackout/Assets.xcassets: error: Missing icon
xcodebuild: error: Unable to find a destination
error: No profile
/w/app/Blackout.xcodeproj: error: No signing (in target 'Blackout' from project 'Blackout')
\u2718 Test a() recorded an issue at StoreTests.swift:12:5: Expectation failed: 1 == 2
Undefined symbols for architecture arm64:
  "_foo", referenced from:
unrelated text about an error
The following build commands failed:
\tSwiftCompile normal arm64
(1 failure)
** TEST BUILD FAILED **
""".splitlines()
    found = list(parse(log))
    assert [i for i in found if i[0] != "info"] == [
        ("error", "cannot find 'x' in scope", "Blackout/A.swift", "3"),
        ("warning", "unused", "Blackout/A.swift", "4"),
        ("error", "-[BlackoutUITests.J testJ] : XCTAssertTrue failed", "BlackoutUITests/J.swift", "20"),
        ("error", "Missing icon", "Blackout/Assets.xcassets", ""),
        ("error", "xcodebuild: Unable to find a destination", "", ""),
        ("error", "No profile", "", ""),
        ("error", "No signing (in target 'Blackout' from project 'Blackout')", "Blackout.xcodeproj", ""),
        ("error", "Expectation failed: 1 == 2", "BlackoutTests/StoreTests.swift", "12"),
        ("error", "Undefined symbols for architecture arm64:", "", "")], found
    assert [i[1] for i in found if i[0] == "info"] == [
        '  "_foo", referenced from:', "The following build commands failed:", "\tSwiftCompile normal arm64",
        "** TEST BUILD FAILED **"], found

    uuid = "0A1B2C3D-0000-1111-2222-333344445555"
    with tempfile.TemporaryDirectory() as folder:
        names = [f"01-home_0_{uuid}.png", f"01-home_1_{uuid}.png", "App: tree"]
        Path(folder, "manifest.json").write_text(json.dumps([{"attachments": [
            {"exportedFileName": f"{i}.x", "suggestedHumanReadableName": n} for i, n in enumerate(names)]}]))
        for i in range(3):
            Path(folder, f"{i}.x").touch()
        rename(folder)
        assert {p.name for p in Path(folder).iterdir()} == {"manifest.json", "01-home.png", "01-home-2.png", "App- tree"}
    print("selftest ok")


if __name__ == "__main__":
    {"pick": pick, "report": report, "rename": rename, "selftest": selftest}[sys.argv[1]](*sys.argv[2:])
