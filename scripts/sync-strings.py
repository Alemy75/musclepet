#!/usr/bin/env python3 -I
"""Fills the String Catalogs from the strings the compiler extracted (SWIFT_EMIT_LOC_STRINGS).

xcodebuild on the command line does not update .xcstrings files the way the Xcode editor does,
so after a build this script adds every new key, drops keys no code uses any more, and keeps
everything written by hand (plural variations, translations).

Usage: scripts/sync-strings.py          — update both catalogs (after scripts/test-app.sh)
       scripts/sync-strings.py --check  — exit 1 if a catalog is missing a key or has a stale one
"""
import glob
import json
import os
import sys

REPO = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
CATALOGS = {
    "MusclePet": os.path.join(REPO, "App/MusclePet/Resources/Localizable.xcstrings"),
    "MusclePetWidget": os.path.join(REPO, "App/MusclePetWidget/Localizable.xcstrings"),
}


def extracted_keys(target):
    pattern = os.path.expanduser(
        f"~/Library/Developer/Xcode/DerivedData/MusclePet-*/Build/Intermediates.noindex/MusclePet.build/"
        f"Debug-iphonesimulator/{target}.build/Objects-normal/*/*.stringsdata")
    files = glob.glob(pattern)
    if not files:
        sys.exit(f"no extracted strings for {target}: build first (scripts/test-app.sh)")
    keys = {}
    for path in files:
        with open(path, encoding="utf-8") as f:
            data = json.load(f)
        for entry in data.get("tables", {}).get("Localizable", []):
            keys[entry["key"]] = entry.get("comment", "")
    return keys


def main():
    check = "--check" in sys.argv
    problems = []
    for target, path in CATALOGS.items():
        keys = extracted_keys(target)
        if os.path.exists(path):
            with open(path, encoding="utf-8") as f:
                catalog = json.load(f)
        else:
            catalog = {"sourceLanguage": "ru", "strings": {}, "version": "1.0"}
        strings = catalog["strings"]
        missing = sorted(set(keys) - set(strings))
        stale = sorted(k for k in set(strings) - set(keys) if strings[k].get("extractionState") != "manual")
        problems += [f"{target}: missing {k!r}" for k in missing] + [f"{target}: stale {k!r}" for k in stale]
        if check:
            continue
        for key in missing:
            strings[key] = {"comment": keys[key]} if keys[key] else {}
        for key in stale:
            del strings[key]
        catalog["strings"] = dict(sorted(strings.items()))
        with open(path, "w", encoding="utf-8") as f:
            json.dump(catalog, f, ensure_ascii=False, indent=2, separators=(",", " : "))
            f.write("\n")
        print(f"{target}: {len(keys)} keys, +{len(missing)} -{len(stale)}")
    if check and problems:
        print("\n".join(problems))
        sys.exit(1)


main()
