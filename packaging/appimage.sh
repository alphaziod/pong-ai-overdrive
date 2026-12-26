#!/bin/bash
# Wraps the exported Linux game in an AppImage. Usage: packaging/appimage.sh <game binary> <appimagetool> <output>
set -euo pipefail
game=$1 tool=$2 out=$3
root=$(cd "$(dirname "$0")/.." && pwd)
dir=$(mktemp -d)/AppDir
name=pong-ai-overdrive
mkdir -p "$dir/usr/bin" "$dir/usr/share/icons/hicolor/512x512/apps"
install -m755 "$game" "$dir/usr/bin/$name"
install -m644 "$root/packaging/icon.png" "$dir/$name.png"
install -m644 "$root/packaging/icon.png" "$dir/usr/share/icons/hicolor/512x512/apps/$name.png"
cat > "$dir/$name.desktop" <<'D'
[Desktop Entry]
Type=Application
Name=Pong AI Overdrive
Comment=Un Pong contre des IA qui trichent
Exec=pong-ai-overdrive
Icon=pong-ai-overdrive
Terminal=false
Categories=Game;ArcadeGame;
StartupWMClass=Pong AI Overdrive
D
cat > "$dir/AppRun" <<'R'
#!/bin/sh
here=$(dirname "$(readlink -f "$0")")
exec "$here/usr/bin/pong-ai-overdrive" "$@"
R
chmod 755 "$dir/AppRun"
ARCH=x86_64 "$tool" --appimage-extract-and-run "$dir" "$out"
