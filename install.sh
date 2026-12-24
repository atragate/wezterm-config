#!/bin/sh
# Install the setup for the current user. Files it replaces are kept as *.bak.<time>.
set -eu
repo=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
stamp=$(date +%Y%m%d-%H%M%S)
appimage="$HOME/AppImages/wezterm.appimage"

put() { # source destination mode
    mkdir -p "$(dirname "$2")"
    if [ -e "$2" ] && ! cmp -s "$1" "$2"; then cp -p "$2" "$2.bak.$stamp"; fi
    install -m "$3" "$1" "$2"
    echo "  $2"
}

[ -x "$appimage" ] || echo "Warning: $appimage not found. Put the WezTerm AppImage there and make it executable."
command -v wl-paste >/dev/null 2>&1 ||
    echo "Warning: wl-clipboard not found, so Ctrl+V cannot paste images. Install it (pacman -S wl-clipboard, apt install wl-clipboard, or dnf install wl-clipboard)."

echo "Installing:"
put "$repo/wezterm.lua" "$HOME/.wezterm.lua" 644
put "$repo/config/session.lua" "$HOME/.config/wezterm/session.lua" 644
put "$repo/config/SHORTCUTS.md" "$HOME/.config/wezterm/SHORTCUTS.md" 644
put "$repo/bin/wezterm" "$HOME/.local/bin/wezterm" 755
put "$repo/nautilus/open_in_wezterm.py" "$HOME/.local/share/nautilus-python/extensions/open_in_wezterm.py" 644
for f in metadata.json extension.js; do
    put "$repo/gnome-extension/raise-wezterm@local/$f" \
        "$HOME/.local/share/gnome-shell/extensions/raise-wezterm@local/$f" 644
done

tmp=$(mktemp)
sed "s#@HOME@#$HOME#g" "$repo/desktop/wezterm.desktop" > "$tmp"
put "$tmp" "$HOME/.local/share/applications/wezterm.desktop" 644
rm -f "$tmp"

mkdir -p "$HOME/.local/state/wezterm" # where the open tabs are saved

cat <<'NEXT'

Done. To finish:
  1. Log out and back in, so GNOME loads the extension.
  2. gnome-extensions enable raise-wezterm@local
  3. Run `nautilus -q` to load the Files menu entry.
NEXT
