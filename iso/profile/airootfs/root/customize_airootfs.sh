#!/usr/bin/env bash
# Runs inside the ISO chroot after pacstrap has installed every package.
set -euo pipefail

# greetd is a daemon: PAM_TTY is not set, so pam_securetty would refuse the
# login and initial_session would fall back to the greeter.
if [[ -f /etc/pam.d/greetd ]]; then
  sed -i '/pam_securetty\.so/d' /etc/pam.d/greetd
fi

# Initialise the pacman keyring so `pacman -Syu` works in the live system, and
# trust Rivet's signing key so its repository can be used there too.
pacman-key --init
pacman-key --populate archlinux cachyos
if [[ -f /root/rivet.asc ]]; then
  pacman-key --add /root/rivet.asc
  pacman-key --lsign-key 9D6850C37B9F5792F8B95E9FE72BA066C6912598
  rm -f /root/rivet.asc
fi

# Softcore's own portal answers screenshot/screen-sharing requests. Mask the
# generic GTK backend so it cannot fight with it over those interfaces.
if [[ -f /usr/share/dbus-1/services/org.freedesktop.impl.portal.desktop.gtk.service ]]; then
  printf '[D-BUS Service]\nName=org.freedesktop.impl.portal.desktop.gtk\nExec=/usr/bin/true\n' \
    >/usr/share/dbus-1/services/org.freedesktop.impl.portal.desktop.gtk.service
fi

# Rivet Greeter's package makes its shared folder (greetd runs it as its own
# user, which cannot read anyone's home); --setup checks it. Then leave
# liveuser's wallpaper and look there so the greeter has something to show
# after logout.
if command -v rivet-greeter >/dev/null 2>&1; then
  rivet-greeter --setup >/dev/null 2>&1 || true
  if id liveuser >/dev/null 2>&1; then
    runuser -u liveuser -- rivet-greeter sync \
      --wallpaper /usr/share/backgrounds/rivet-wallpaper.png \
      --name 'Rivet Live' >/dev/null 2>&1 || true
  fi
fi

# Nothing else is trimmed: the image is deliberately small already.
