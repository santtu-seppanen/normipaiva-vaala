#!/usr/bin/env bash
# Mac-paketti (#526): .dmg viedystä zipistä, mukana linkki Ohjelmat-kansioon, ja sama peli takaisin zipiksi. Vain macOS:ssä.
# Käyttö: tools/asennus/mac.sh <Normipaiva-Mac.zip> <ulos.dmg>
set -euo pipefail
k="$(mktemp -d)"
ditto -x -k "$1" "$k"
app="$(find "$k" -maxdepth 1 -name '*.app')"
test -d "$app"
# Godot nimeää ohjelman ja .pck:n pelin mukaan (Normipäivä). macOS voi purkaa ä:n eri Unicode-muodossa kuin allekirjoituksessa,
# jolloin allekirjoitus ei täsmää ("a sealed resource is missing or invalid") ja peliä voidaan väittää vioittuneeksi. Siksi
# paketin sisällä on vain ASCII-nimiä, ja peli allekirjoitetaan uudelleen (ad hoc). Näkyvä nimi (CFBundleName) ei muutu.
c="$app/Contents"
mv "$c"/MacOS/* "$c/Normipaiva.tmp" && mv "$c/Normipaiva.tmp" "$c/MacOS/Normipaiva"
mv "$c"/Resources/*.pck "$c/peli.tmp" && mv "$c/peli.tmp" "$c/Resources/Normipaiva.pck"
/usr/libexec/PlistBuddy -c "Set :CFBundleExecutable Normipaiva" "$c/Info.plist"
rm -rf "$c/_CodeSignature"
ls -lR "$c"
codesign --force --sign - "$app"
codesign --verify --deep --strict --verbose=2 "$app"
rm -f "$1"
ditto -c -k --keepParent "$app" "$1"
ln -s /Applications "$k/Ohjelmat"
rm -f "$2"
hdiutil create -volname "Normipäivä Vaalassa" -srcfolder "$k" -fs HFS+ -format UDZO "$2"
