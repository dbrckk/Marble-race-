#!/usr/bin/env python3
"""Compare exported base manifest metadata with the intended Play preset."""
import configparser
import hashlib
import json
import re
import sys
import xml.etree.ElementTree as ET
from pathlib import Path

from android_play_back import ANDROID, BACK, launcher_activity

PACKAGE = "com.dbrckk.marble_race"
TARGET_SDK = 36


def require(condition, message):
    if not condition:
        raise ValueError(message)


def decimal(value, name):
    require(re.fullmatch(r"[0-9]+", value or "") is not None, f"invalid {name}: {value!r}")
    return int(value)


def main(manifest_file, preset_file, archive_file):
    presets = configparser.ConfigParser(interpolation=None)
    with Path(preset_file).open(encoding="utf-8") as file:
        presets.read_file(file)
    candidates = [
        section
        for section in presets.sections()
        if section.startswith("preset.")
        and not section.endswith(".options")
        and presets[section].get("name") == '"Android Play"'
        and presets[section].get("platform") == '"Android"'
    ]
    require(len(candidates) == 1, "expected exactly one Android Play preset")
    options = presets[candidates[0] + ".options"]
    expected_package = json.loads(options["package/unique_name"])
    expected_name = json.loads(options["version/name"])
    expected_code = decimal(options["version/code"], "preset versionCode")
    require(expected_package == PACKAGE, f"unexpected Android Play preset package: {expected_package!r}")
    require(isinstance(expected_name, str) and expected_name.strip() and expected_name.isprintable(),
            "invalid Android Play preset versionName")
    require(expected_code > 0, "preset versionCode must be positive")

    manifest = ET.parse(manifest_file).getroot()
    require(manifest.tag == "manifest", "invalid base manifest root")
    require(launcher_activity(manifest).get(BACK) == "false",
            "Godot 4.5.1 Play launcher must retain legacy Back on Android 16")
    package = manifest.get("package")
    name = manifest.get(ANDROID + "versionName")
    code = decimal(manifest.get(ANDROID + "versionCode"), "manifest versionCode")
    major = decimal(manifest.get(ANDROID + "versionCodeMajor", "0"), "manifest versionCodeMajor")
    uses_sdk = manifest.findall("uses-sdk")
    require(len(uses_sdk) == 1, "expected exactly one base manifest uses-sdk")
    minimum = decimal(uses_sdk[0].get(ANDROID + "minSdkVersion"), "manifest minSdkVersion")
    target = decimal(uses_sdk[0].get(ANDROID + "targetSdkVersion"), "manifest targetSdkVersion")

    require(package == expected_package,
            f"package mismatch: expected {expected_package!r}, observed {package!r}")
    require(name == expected_name,
            f"versionName mismatch: expected {expected_name!r}, observed {name!r}")
    require(code == expected_code and major == 0,
            f"versionCode mismatch: expected {expected_code}, observed {code} (major {major})")
    require(target == TARGET_SDK, f"targetSdkVersion mismatch: expected {TARGET_SDK}, observed {target}")
    require(0 < minimum <= target, f"invalid minSdkVersion: {minimum} for targetSdkVersion {target}")
    configured_min = options.get("gradle_build/min_sdk", "").strip('"')
    if configured_min:
        require(minimum == decimal(configured_min, "preset minSdkVersion"),
                f"minSdkVersion mismatch: expected {configured_min}, observed {minimum}")

    checksum = hashlib.sha256()
    with Path(archive_file).open("rb") as file:
        for chunk in iter(lambda: file.read(1024 * 1024), b""):
            checksum.update(chunk)
    print(f"Package: {package}")
    print(f"Version: {name} (code {code})")
    print(f"Min SDK: {minimum}")
    print(f"Target SDK: {target}")
    print("System Back: legacy callback on the Play launcher activity")
    print(f"AAB SHA-256: {checksum.hexdigest()}")


if __name__ == "__main__":
    try:
        main(*sys.argv[1:])
    except (ValueError, KeyError, OSError, TypeError, ET.ParseError, configparser.Error) as error:
        raise SystemExit(f"Play AAB metadata rejected: {error}")
