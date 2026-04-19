#!/bin/bash
set -e
cd "$(dirname "$0")"
PKGDIR="$(pwd)/package"
PLUGIN_ID="org.kde.latte-revival"
INSTALL_DIR="$HOME/.local/share/plasma/plasmoids/$PLUGIN_ID"

# Plasma 6
if command -v kpackagetool6 &>/dev/null; then
    [ -d "$INSTALL_DIR" ] && rm -rf "$INSTALL_DIR"
    kpackagetool6 --type Plasma/Applet --install "$PKGDIR"
# Plasma 5 fallback
elif command -v plasmapkg2 &>/dev/null; then
    plasmapkg2 --type plasmoid --install "$PKGDIR" \
        || plasmapkg2 --type plasmoid --upgrade "$PKGDIR"
else
    echo "Error: neither kpackagetool6 nor plasmapkg2 found." >&2
    exit 1
fi

echo "Installed. Restart plasmashell or add 'Latte Revival' from the widget picker."
