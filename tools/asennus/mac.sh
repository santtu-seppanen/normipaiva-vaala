#!/usr/bin/env bash
# Mac-paketti (#526): .dmg viedystä zipistä, mukana linkki Ohjelmat-kansioon. Vain macOS:ssä (hdiutil).
# Käyttö: tools/asennus/mac.sh <Normipaiva-Mac.zip> <ulos.dmg>
set -euo pipefail
k="$(mktemp -d)"
ditto -x -k "$1" "$k"  # säilyttää allekirjoituksen ja oikeudet
app="$(find "$k" -maxdepth 1 -name '*.app')"
test -d "$app"
codesign --verify --deep "$app"  # ad hoc -allekirjoitus: ilman ehjää allekirjoitusta Apple Silicon ei käynnistä peliä
ln -s /Applications "$k/Ohjelmat"
rm -f "$2"
hdiutil create -volname "Normipäivä Vaalassa" -srcfolder "$k" -fs HFS+ -format UDZO "$2"
