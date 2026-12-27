#!/usr/bin/env bash
# Mac-paketti (#526): .dmg viedystä zipistä, mukana linkki Ohjelmat-kansioon, ja sama peli takaisin zipiksi. Vain macOS:ssä.
# Käyttö: tools/asennus/mac.sh <Normipaiva-Mac.zip> <ulos.dmg>
set -euo pipefail
k="$(mktemp -d)"
ditto -x -k "$1" "$k"
app="$(find "$k" -maxdepth 1 -name '*.app')"
test -d "$app"
# Linuxissa tehdyn viennin ad hoc -allekirjoitus ei täsmää sisältöön ("a sealed resource is missing or invalid"), jolloin macOS
# voi väittää peliä vioittuneeksi. Allekirjoitetaan uudelleen; ensimmäinen tarkistus kertoo lokiin, mikä tiedosto ei täsmää.
codesign --verify --deep --strict --verbose=4 "$app" || true
codesign --force --deep --sign - --preserve-metadata=entitlements "$app"
codesign --verify --deep --strict --verbose=2 "$app"
rm -f "$1"
ditto -c -k --keepParent "$app" "$1"
ln -s /Applications "$k/Ohjelmat"
rm -f "$2"
hdiutil create -volname "Normipäivä Vaalassa" -srcfolder "$k" -fs HFS+ -format UDZO "$2"
