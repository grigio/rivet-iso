#!/usr/bin/env bash
# shellcheck disable=SC2034

# Custom mkarchiso boot modes (must be sourced before mkarchiso validates the
# bootmodes array above).
# shellcheck source=limine/mkarchiso-limine.sh
# shellcheck disable=SC1091
. "$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)/limine/mkarchiso-limine.sh"

# The system's name and base, from brand.env (build.sh also fills them into the profile).
# shellcheck source=brand.env
# shellcheck disable=SC1091
. "$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)/brand.env"

# Rivet Mixtape: a CachyOS-based live ISO with the Rivet desktop.
iso_name="rivet-mixtape"
iso_label="RIVET_$(date --date="@${SOURCE_DATE_EPOCH:-$(date +%s)}" +%Y%m)"
iso_publisher="Rivet <https://rivetsoft.org>"
iso_application="${OS_NAME} (${OS_BASE})"
iso_version="$(date --date="@${SOURCE_DATE_EPOCH:-$(date +%s)}" +%Y.%m.%d)"
install_dir="rivet"
# archiso has no built-in Limine mode; these are defined in
# limine/mkarchiso-limine.sh (sourced above). The same menu and bootloader
# files serve both firmware types.
bootmodes=('bios.limine' 'uefi.limine')
arch="x86_64"
pacman_conf="pacman.conf"
airootfs_image_type="squashfs"
# Level 9 rather than 15: with copytoram=n the kernel decompresses reads from
# the medium on demand, and zstd's smaller window means less memory and faster
# first access. The size difference is modest.
airootfs_image_tool_options=('-comp' 'zstd' '-Xcompression-level' '9' '-b' '1M')
file_permissions=(
  ["/etc/shadow"]="0:0:400"
  ["/etc/gshadow"]="0:0:400"
  ["/root"]="0:0:700"
  ["/etc/sudoers.d/99-liveuser"]="0:0:440"
  ["/usr/local/bin/rivet-mixtape-install"]="0:0:755"
  ["/usr/local/lib/rivet-mixtape/install-target"]="0:0:755"
)
