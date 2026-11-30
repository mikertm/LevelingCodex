"""Install the working copy into a WoW AddOns folder for in-game testing.

    python tools/install.py "C:\\Program Files (x86)\\World of Warcraft\\_forever_\\Interface\\AddOns"
    python tools/install.py            # uses LEVELINGCODEX_ADDONS, else the path above

Installs the core and native feature folders, verifies the bytes and removes
stale Lua/XML at the top level of those addon folders. Each installed TOC
gets the version from git describe in place of @project-version@.
Then /reload in game (or restart the client if a .toc changed).
"""
import os
import subprocess
import sys
from pathlib import Path

from modules import ROOT, layout, write_files

DEFAULT = r"C:\Program Files (x86)\World of Warcraft\_forever_\Interface\AddOns"


def version():
    try:
        out = subprocess.run(["git", "describe", "--tags", "--always", "--dirty"], cwd=ROOT,
                             capture_output=True, text=True, timeout=20)
        v = out.stdout.strip()
        if out.returncode == 0 and v:
            return v
    except (OSError, subprocess.SubprocessError):
        pass
    return "dev"


def main():
    addons = Path(sys.argv[1] if len(sys.argv) > 1 else os.environ.get("LEVELINGCODEX_ADDONS", DEFAULT)).resolve()
    if not addons.is_dir():
        sys.exit(f"AddOns folder not found: {addons}")
    ver = version()
    files = layout(ver.encode("ascii"))
    folders = {relative.split("/", 1)[0] for relative in files}
    for name in folders:
        if (addons / name).resolve() != addons / name:
            sys.exit(f"Addon folder redirects outside its install path: {addons / name}")
    for relative in files:
        path = addons / relative
        if path.resolve() != path:
            sys.exit(f"Addon file redirects outside its install path: {path}")
    write_files(addons, files)
    removed = []
    for name in sorted(folders):
        for path in (addons / name).iterdir():
            if path.is_file() and path.suffix.lower() in {".lua", ".xml"} and f"{name}/{path.name}" not in files:
                path.unlink()
                removed.append(f"{name}/{path.name}")
    print(f"installed and verified {len(files)} files in {len(folders)} addon folders at {addons} (version {ver})")
    if removed:
        print("removed stale code from older builds: " + ", ".join(sorted(removed)))
    print("restart the client so it can discover the feature folders")


if __name__ == "__main__":
    main()
