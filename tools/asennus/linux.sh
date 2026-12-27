#!/usr/bin/env bash
# Linux-paketti (#526): AppImage viedystä binääristä. Käyttö: tools/asennus/linux.sh <Normipaiva.x86_64> <ulos.AppImage>
# appimagetool haetaan PATHista tai muuttujasta APPIMAGETOOL.
set -euo pipefail
dir="$(cd "$(dirname "$0")" && pwd)"
app="$(mktemp -d)/Normipaiva.AppDir"
mkdir -p "$app/usr/bin"
install -m 755 "$1" "$app/usr/bin/Normipaiva"
ln -s usr/bin/Normipaiva "$app/AppRun"
cp "$dir/kuvake.png" "$app/normipaiva.png"
cat > "$app/normipaiva.desktop" <<'LOPPU'
[Desktop Entry]
Type=Application
Name=Normipäivä Vaalassa
Exec=Normipaiva
Icon=normipaiva
Categories=Game;
Terminal=false
LOPPU
# Extract-and-run: CI-koneessa ei ole FUSEa.
ARCH=x86_64 APPIMAGE_EXTRACT_AND_RUN=1 "${APPIMAGETOOL:-appimagetool}" --no-appstream "$app" "$2"
