#!/usr/bin/env python3
"""Point README.md at the latest ISO.

  readme-iso.py README ISO_NAME TAG
      Between <!-- latest-iso --> and <!-- /latest-iso -->, replace every
      ISO file name with ISO_NAME and every release download link's tag
      with TAG. Writes the file only when something changed, and prints
      whether it did.
"""
import re
import sys

NAME = re.compile(r"rivet-mixtape-\d{4}\.\d{2}\.\d{2}-x86_64\.iso")
TAG = re.compile(r"(/releases/download/)[^/\s]+/")
BLOCK = re.compile(r"(<!-- latest-iso -->)(.*?)(<!-- /latest-iso -->)", re.S)


def main():
    if len(sys.argv) != 4:
        sys.exit(__doc__)
    path, name, tag = sys.argv[1:]
    if not NAME.fullmatch(name):
        sys.exit(f"{name} is not an ISO file name this script can find again")
    if not re.fullmatch(r"v\d+\.\d+\.\d+", tag):
        sys.exit(f"{tag} is not a release tag")

    with open(path, encoding="utf-8") as f:
        old = f.read()

    def rewrite(block):
        body = NAME.sub(name, block.group(2))
        body = TAG.sub(lambda m: f"{m.group(1)}{tag}/", body)
        return block.group(1) + body + block.group(3)

    new, blocks = BLOCK.subn(rewrite, old)
    if blocks == 0:
        sys.exit(f"no <!-- latest-iso --> blocks in {path}")
    if new == old:
        print(f"{path} already points at {name}")
        return
    with open(path, "w", encoding="utf-8") as f:
        f.write(new)
    print(f"{path} now points at {name} ({tag})")


if __name__ == "__main__":
    main()
