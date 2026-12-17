#!/usr/bin/env python3
"""Rivet packages in Rivet Mixtape, read from the [rivet] repository database.

  rivet-packages.py versions PACKAGES_FILE DB_URL
      Print "name version" for every package the profile installs from
      [rivet], and every [rivet] package those depend on, sorted by name.

  rivet-packages.py notes NEW_LIST [OLD_LIST]
      Print the release notes for an ISO with NEW_LIST inside, with what
      changed since OLD_LIST.
"""
import io
import re
import sys
import tarfile
import urllib.request


def read_db(url):
    with urllib.request.urlopen(url, timeout=60) as response:
        data = response.read()
    packages = {}
    with tarfile.open(fileobj=io.BytesIO(data), mode="r:*") as db:
        for member in db.getmembers():
            if not member.isfile() or not member.name.endswith("/desc"):
                continue
            fields, key = {}, None
            for line in db.extractfile(member).read().decode().splitlines():
                if line.startswith("%") and line.endswith("%"):
                    key = line.strip("%")
                    fields[key] = []
                elif line and key:
                    fields[key].append(line)
            name = fields["NAME"][0]
            depends = [re.split(r"[<>=:]", d, maxsplit=1)[0] for d in fields.get("DEPENDS", [])]
            packages[name] = (fields["VERSION"][0], depends)
    if not packages:
        sys.exit(f"no packages in {url}")
    return packages


def profile_packages(path):
    with open(path) as f:
        return [line.split("#", 1)[0].strip() for line in f if line.split("#", 1)[0].strip()]


def versions(packages_file, db_url):
    db = read_db(db_url)
    todo = [p for p in profile_packages(packages_file) if p in db]
    if not todo:
        sys.exit(f"{packages_file} installs nothing from {db_url}")
    seen = set()
    while todo:
        name = todo.pop()
        if name in seen:
            continue
        seen.add(name)
        todo.extend(d for d in db[name][1] if d in db)
    for name in sorted(seen):
        print(name, db[name][0])


def read_list(path):
    result = {}
    with open(path) as f:
        for line in f:
            if line.strip():
                name, version = line.split()
                result[name] = version
    return result


def notes(new_path, old_path=None):
    new = read_list(new_path)
    old = read_list(old_path) if old_path else None
    print("A fresh Rivet Mixtape, because the Rivet packages on it changed.")
    print("The ISO is attached to this release a few minutes after it appears.")
    print()
    if old is not None:
        print("## What changed")
        print()
        for name in sorted(set(new) | set(old)):
            if name not in old:
                print(f"- {name} {new[name]} is new in the ISO")
            elif name not in new:
                print(f"- {name} is no longer in the ISO")
            elif new[name] != old[name]:
                print(f"- {name} {old[name]} → {new[name]}")
        print()
    print("## Rivet packages inside")
    print()
    print("| Package | Version |")
    print("| --- | --- |")
    for name, version in sorted(new.items()):
        print(f"| {name} | {version} |")


if __name__ == "__main__":
    if len(sys.argv) == 4 and sys.argv[1] == "versions":
        versions(sys.argv[2], sys.argv[3])
    elif len(sys.argv) in (3, 4) and sys.argv[1] == "notes":
        notes(*sys.argv[2:])
    else:
        sys.exit(__doc__)
