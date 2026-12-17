# AGENTS.md

## What this is

A minimal CachyOS-based live ISO that boots straight into the Rivet desktop:
Softcore (compositor, spawns Rivet Shell), Rivet Shell and the everyday Rivet
apps. Rivet Greeter is the login screen after logout; greetd autologins
`liveuser` into Softcore.

## Rules

- Apps are installed with pacman from Rivet's signed `[rivet]` repository.
  No AppImages, no Flatpaks, and no Rivet Manager — keep the image minimal.
- `iso/profile/` is the mkarchiso profile and `packages.x86_64` is the list of
  what ships. Builds run on a copy in a scratch directory: edit the profile,
  not generated files. `iso/out/`, `iso/run/` and `iso/test-results/` are
  generated and gitignored.
- Session behaviour lives in the airootfs overlay (greetd config, Softcore
  settings, skel files), not in post-install scripts.
- `.github/workflows/iso.yml` builds the ISO on `v*` tags and attaches it to
  the release; the tag must match `VERSION`.
- `.github/workflows/new-rivet-packages.yml` runs daily: when the `[rivet]`
  packages the profile installs change, it bumps `VERSION`'s patch number,
  tags it, makes the release with the versions in its notes and
  `rivet-packages.txt`, and starts `iso.yml` for the tag.

## Commands

```sh
./build.sh   # build the ISO
./run.sh     # boot it in an interactive QEMU window
./test.sh    # unattended QEMU smoke test
```
