# ~/.config/fish/config.fish: CachyOS's fish setup, with Rivet Fetch saying hello in place of
# fastfetch. customize_airootfs.sh puts it in the live session's skel and liveuser's home, and
# install-target in the installed system's skel (cachyos-fish-config owns that file).
source /usr/share/cachyos-fish-config/cachyos-config.fish

# fish only greets interactive shells; this also keeps it to a terminal.
function fish_greeting
    if isatty stdout; and command -q rivetfetch
        rivetfetch
    end
end
