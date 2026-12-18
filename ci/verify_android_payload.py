#!/usr/bin/env python3
"""Fail the Android handoff if required plain-text resources were dropped."""
import argparse
import hashlib
import re
from pathlib import Path, PurePosixPath
from urllib.parse import urlsplit
from zipfile import BadZipFile, ZipFile

ROOT = Path(__file__).resolve().parents[1]
DEVELOPMENT = ("docs/", "tests/", "tools/")
WORLD_ENTRY_POINTS = ("project.binary", "scenes/main.tscn.remap", "scripts/internet_session.gd.remap")


def verify(path, flavor, resource_pack, revision=None):
    # Godot 4.5 packages AAB project files in its install-time asset module,
    # not the base Android feature module. APK and resource ZIP retain their
    # own layouts. Do not satisfy a missing install pack from base assets.
    prefix = "" if resource_pack else ("assetPackInstallTime/assets/" if flavor == "play" else "assets/")
    scanned = (prefix,"base/assets/") if flavor == "play" and not resource_pack else (prefix,)
    with ZipFile(path) as archive:
        resources = {
            entry[len(prefix):]: entry for entry in archive.namelist()
            if entry.startswith(prefix)
        }
        inspected = {entry[len(root):] for entry in archive.namelist()
                     for root in scanned if entry.startswith(root)}
        forbidden = sorted(entry for entry in inspected if entry.startswith(DEVELOPMENT))
        # Godot may export imported screenshots under a hidden path that no
        # longer has the docs/ prefix. Match their original imported names.
        dev_root = ROOT / "docs" / "screenshots"
        dev_imports = set()
        for source in dev_root.glob("*"):
            if source.is_file() and source.suffix.lower() in {".jpg", ".jpeg", ".png", ".webp"}:
                uri = "res://" + source.relative_to(ROOT).as_posix()
                digest = hashlib.md5(uri.encode("utf-8"), usedforsecurity=False).hexdigest()
                dev_imports.add(f"{source.name}-{digest}")
        forbidden += [
            entry for entry in sorted(inspected)
            if entry.startswith(".godot/imported/") and
            PurePosixPath(entry).stem in dev_imports
        ]
        if forbidden:
            raise ValueError(f"{len(forbidden)} development-only entries, e.g. {forbidden[0]}")
        for entry in WORLD_ENTRY_POINTS:
            if entry not in resources:
                raise ValueError(f"missing game resource {prefix}{entry}")
        required = ["config/online_server.txt", "assets/licenses/Rajdhani-OFL.txt",
                    "assets/licenses/Kenney-UI-CC0.txt", "assets/licenses/ASSET-SOURCES.md"]
        if flavor == "play":
            required.append("monetization_config.cfg")
        elif "monetization_config.cfg" in resources:
            raise ValueError("the debug export must not carry Play store configuration")
        for entry in required:
            if entry not in resources or archive.read(resources[entry]) != (ROOT / entry).read_bytes():
                raise ValueError(f"missing or incorrect packaged resource {entry}")
        stamp = "config/diagnostic-revision.txt"
        if revision is not None:
            if not re.fullmatch(r"[0-9a-f]{40}", revision):
                raise ValueError("expected an exact lowercase build revision")
            if archive.namelist().count(prefix + stamp) != 1 or (
                    archive.read(resources[stamp]) != (revision + "\n").encode("ascii")):
                raise ValueError("missing, duplicated or mismatched diagnostic build revision")
        elif stamp in resources:
            raise ValueError("unexpected diagnostic build revision in unstamped export")
        address = urlsplit(archive.read(resources["config/online_server.txt"]).decode("utf-8").strip())
        if address.scheme != "wss" or not address.hostname or address.username or address.password:
            raise ValueError("the packaged default online endpoint must be a public secure WebSocket URL")
    print(f"ANDROID_PAYLOAD_PASS: {flavor} configuration retained and development files excluded ({prefix or 'resource pack'})")


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("archive", type=Path)
    parser.add_argument("--flavor", choices=("debug", "play"), required=True)
    parser.add_argument("--resource-pack", action="store_true", help="inspect a Godot resource ZIP")
    parser.add_argument("--revision", help="expected exact revision embedded in this CI export")
    args = parser.parse_args()
    try:
        verify(args.archive, args.flavor, args.resource_pack, args.revision)
    except (OSError, ValueError, BadZipFile) as exc:
        raise SystemExit(f"ANDROID_PAYLOAD_BLOCKED: {exc}") from exc


if __name__ == "__main__":
    main()
