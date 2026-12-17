#!/usr/bin/env python3
"""Keep Godot 4.5.1's legacy Back handler on Android 16 Play builds."""
import sys
import xml.etree.ElementTree as ET
from pathlib import Path

ANDROID_NS = "http://schemas.android.com/apk/res/android"
ANDROID = "{" + ANDROID_NS + "}"
BACK = ANDROID + "enableOnBackInvokedCallback"


def launcher_activity(manifest):
    launchers = []
    for app in manifest.findall("application"):
        for activity in app.findall("activity"):
            for intent in activity.findall("intent-filter"):
                if (
                    intent.find(f"action[@{ANDROID}name='android.intent.action.MAIN']") is not None
                    and intent.find(f"category[@{ANDROID}name='android.intent.category.LAUNCHER']") is not None
                ):
                    launchers.append(activity)
                    break
    if len(launchers) != 1:
        raise ValueError(f"expected exactly one concrete Play launcher activity; found {len(launchers)}")
    name = launchers[0].get(ANDROID + "name", "")
    if not name.endswith(".GodotApp"):
        raise ValueError(f"unexpected Play launcher activity: {name!r}")
    return launchers[0]


def configure(path):
    for prefix, uri in (("android", ANDROID_NS), ("tools", "http://schemas.android.com/tools")):
        ET.register_namespace(prefix, uri)
    document = ET.parse(path, parser=ET.XMLParser(target=ET.TreeBuilder(insert_comments=True)))
    activity = launcher_activity(document.getroot())
    if activity.get(BACK) == "false":
        return
    activity.set(BACK, "false")
    document.write(path, encoding="utf-8", xml_declaration=True)


if __name__ == "__main__":
    try:
        configure(Path(sys.argv[1]))
    except (OSError, ValueError, ET.ParseError) as error:
        raise SystemExit(f"PLAY_BACK_PREFLIGHT_BLOCKED: {error}")
