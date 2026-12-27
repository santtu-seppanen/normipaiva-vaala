#!/usr/bin/env bash
# Säilyvätkö tallennus ja asetukset, kun uusi versio asennetaan vanhan päälle (#527)? Linux ja Mac, ajetaan CI:ssä.
# Käyttö: tools/asennus/kokeile_paivitys.sh <asennettu ohjelma> <asennuskomento…>
# Kieltäytyy, jos koneella on jo pelin tallennus (kokeilu kirjoittaisi sen päälle).
set -euo pipefail
peli="$1"
shift
if [[ "$(uname)" == Darwin ]]; then juuri="$HOME/Library/Application Support/Godot"; else juuri="${XDG_DATA_HOME:-$HOME/.local/share}/godot"; fi
data="$juuri/app_userdata/Normipäivä"
[[ ! -e "$data/normipaiva.cfg" ]] || { echo "Tallennus on jo olemassa: kokeilua ei ajeta."; exit 1; }
mkdir -p "$data"
printf '[peli]\npaiva=7\nrahat=123\n' > "$data/normipaiva.cfg"
printf '[settings]\nfov=91.0\nquality=1\nquality_levels=4\n' > "$data/settings.cfg"
cp "$data/normipaiva.cfg" /tmp/ennen.cfg
"$@"  # asennus vanhan päälle
# --ei-taustarakennusta: tallennuksen kanssa maailma rakentuu taustalla, ja --quit-after katkaisisi sen (ks. kaantyyko.sh).
"$peli" --headless --quit-after 60 -- --ei-taustarakennusta 2>&1 | tee /tmp/paivitys_loki.txt
! grep -E "SCRIPT ERROR|Parse Error|Couldn't load project data" /tmp/paivitys_loki.txt
grep -q "^VERSIO " /tmp/paivitys_loki.txt || { echo "VIKA: peli ei tiedä versiotaan"; exit 1; }
cmp /tmp/ennen.cfg "$data/normipaiva.cfg" || { echo "VIKA: tallennus muuttui"; exit 1; }
grep -q "fov=91" "$data/settings.cfg" || { echo "VIKA: asetukset hävisivät"; exit 1; }
echo "OK tallennus ja asetukset säilyivät"
rm "$data/normipaiva.cfg" "$data/settings.cfg"
