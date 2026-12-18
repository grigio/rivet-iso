#!/usr/bin/env bash
# Runs inside the ISO chroot after pacstrap has installed every package.
set -euo pipefail

# greetd is a daemon: PAM_TTY is not set, so pam_securetty would refuse the
# login and initial_session would fall back to the greeter.
if [[ -f /etc/pam.d/greetd ]]; then
  sed -i '/pam_securetty\.so/d' /etc/pam.d/greetd
fi

# Initialise the pacman keyring so `pacman -Syu` works in the live system.
# rivet-keyring (from rivet-desktop) trusts Rivet's signing key, so its
# repository can be used there too.
pacman-key --init
pacman-key --populate archlinux cachyos rivet

# Softcore's own portal answers screenshot/screen-sharing requests. Mask the
# generic GTK backend so it cannot fight with it over those interfaces.
if [[ -f /usr/share/dbus-1/services/org.freedesktop.impl.portal.desktop.gtk.service ]]; then
  printf '[D-BUS Service]\nName=org.freedesktop.impl.portal.desktop.gtk\nExec=/usr/bin/true\n' \
    >/usr/share/dbus-1/services/org.freedesktop.impl.portal.desktop.gtk.service
fi

# fish's settings for new accounts and liveuser: CachyOS's, greeting with Rivet Fetch. The skel
# file is cachyos-fish-config's, so it can't come from the overlay, which pacstrap installs over.
install -Dm644 /usr/local/lib/rivet-mixtape/config.fish /etc/skel/.config/fish/config.fish
if id liveuser >/dev/null 2>&1; then
  install -Dm644 -o liveuser -g liveuser /usr/local/lib/rivet-mixtape/config.fish /home/liveuser/.config/fish/config.fish
  chown liveuser:liveuser /home/liveuser/.config/fish
fi

# Rivet Greeter's package makes its shared folder (greetd runs it as its own
# user, which cannot read anyone's home); --setup checks it. Then leave
# liveuser's wallpaper and colors there (Dusk, and the colors in
# ~/.config/rivet/colors.css) so the greeter shows the live desktop's look after
# logout. sync leaves no style, so the Retro one from ~/.config/rivet/look is
# added; Rivet Shell leaves its whole look there again when it starts.
if command -v rivet-greeter >/dev/null 2>&1; then
  rivet-greeter --setup >/dev/null 2>&1 || true
  if id liveuser >/dev/null 2>&1; then
    runuser -u liveuser -- env HOME=/home/liveuser rivet-greeter sync \
      --wallpaper /usr/share/backgrounds/rivet/dusk.png >/dev/null 2>&1 || true
    look=/var/lib/rivet-greeter/liveuser/look
    if [[ -f "$look" ]]; then
      sed -i '/^style=/d' "$look"
      echo 'style=retro' >>"$look"
    fi
  fi
fi

# CachyOS's Calamares is built against one kpmcore, and Arch's can move on before CachyOS
# builds it again (December 2026: cachyos-calamares 3.4.2-10 wants libkpmcore.so.13, and
# kpmcore 26.12 has .14), which stops the installer before its window opens. Then take the
# kpmcore it was built for from the Arch Linux Archive. Once CachyOS rebuilds, this does
# nothing; the build stops if the installer still can't load.
if ldd /usr/bin/calamares | grep -q 'libkpmcore\.so\.13 => not found'; then
  pacman -U --noconfirm https://archive.archlinux.org/packages/k/kpmcore/kpmcore-26.08.3-1-x86_64.pkg.tar.zst
fi
if ldd /usr/bin/calamares /usr/lib/calamares/modules/*/*.so | grep 'not found'; then
  echo "customize_airootfs.sh: the installer is missing libraries" >&2
  exit 1
fi

# The installer: CachyOS's Calamares with CachyOS's online install, which pacstraps a fresh
# CachyOS from its repositories, made into Rivet Mixtape's settings. The desktop page goes
# (the Rivet desktop is the desktop), Rivet's two steps go in after pacstrap and after
# CachyOS's login screen steps, and the window takes Rivet Mixtape's look. Every other page
# and step stays CachyOS's, so a change on their side carries over with the next ISO, and
# the build stops if the lines it changes have moved.
python3 - <<'PY'
import sys

path = "/usr/share/calamares/settings_online.conf"
settings = open(path).read()

def change(old, new):
    global settings
    if settings.count(old) != 1:
        sys.exit(f"customize_airootfs.sh: {path} no longer has {old!r} once")
    settings = settings.replace(old, new)

change("\ninstances:\n", """
instances:

- id:       rivet_packages
  module:   shellprocess
  config:   shellprocess_rivet_packages.conf

- id:       rivet_greeter
  module:   shellprocess
  config:   shellprocess_rivet_greeter.conf
""")
change("  - packagechooser@desktop\n", "")
change("  - pacstrap\n", "  - pacstrap\n  - shellprocess@rivet_packages\n")
change("  - shellprocess@greetd\n", "  - shellprocess@greetd\n  - shellprocess@rivet_greeter\n")
change("\nbranding: cachyos\n", "\nbranding: rivet-mixtape\n")

with open("/etc/calamares/settings.conf", "w") as out:
    out.write("# Made by customize_airootfs.sh from " + path + ".\n" + settings)

# CachyOS's keyring step has Calamares's default 30 seconds, and its pacman -Sy retries
# outlast that when one ranked mirror times out (10 seconds each), which ends the install.
# Give it ten minutes.
path = "/etc/calamares/modules/shellprocess_initialize_pacman.conf"
settings = open(path).read()
change(' - command: "bash /etc/calamares/scripts/create-pacman-keyring"\n   verbose: true\n',
       ' - command: "bash /etc/calamares/scripts/create-pacman-keyring"\n   verbose: true\n   timeout: 600\n')
with open(path, "w") as out:
    out.write(settings)
PY

# Nothing else is trimmed: the image is deliberately small already.
