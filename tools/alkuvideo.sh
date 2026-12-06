#!/usr/bin/env bash
# Alkuvideo: tallentaa alun välianimaation (scripts/alkukohtaus.gd) Movie Makerilla ja muuntaa sen pelin
# latausvideoksi assets/video/alkuvideo.ogv (Theora + Vorbis, 960x540). Vaatii ffmpegin (libtheora, libvorbis).
# Käyttö: tools/alkuvideo.sh            (Linuxilla ilman näyttöä: xvfb-run -a tools/alkuvideo.sh)
# Ajo kestää useita minuutteja: Movie Maker tallentaa kiinteällä 30 fps:llä, ja kartan lataus on mukana alussa
# (leikataan pois rivin "ALKUKOHTAUS alku ruutu N" mukaan).
set -euo pipefail
cd "$(dirname "$0")/.."
export GODOT_AIKARAJA="${GODOT_AIKARAJA:-6000}"  # ohjelmistorenderöinnillä n. 1 ruutu/s: koko kohtaus vie 45 min
rivi=$(tools/testit/aja.sh --video scene alkuvideo | tee /dev/stderr | grep '^aja: \(OK\|VIKA\)' || true)
kansio=$(echo "$rivi" | sed -n 's/.*kuvat \([^ ]*\) .*/\1/p')
avi="$kansio/alkuvideo.avi"
[[ -f "$avi" ]] || { echo "alkuvideo: tallennetta ei löydy ($rivi)"; exit 1; }
alku=$(grep -o 'ALKUKOHTAUS alku ruutu [0-9]*' "$kansio/loki.txt" | grep -o '[0-9]*$' | head -1)
loppu=$(grep -o 'ALKUKOHTAUS loppu ruutu [0-9]*' "$kansio/loki.txt" | grep -o '[0-9]*$' | head -1)
# Movie Maker numeroi ruudut omasta alustaan; Engine.get_frames_drawn on samassa tahdissa (yksi kirjoitettu ruutu per piirto).
ss=$(python3 -c "print(max(0, ($alku) / 30.0))")
kesto=$(python3 -c "print(max(1, (($loppu) - ($alku)) / 30.0))")
ffmpeg -y -loglevel error -ss "$ss" -t "$kesto" -i "$avi" -vf "scale=960:540" -c:v libtheora -q:v 6 -c:a libvorbis -q:a 4 \
	assets/video/alkuvideo.ogv
ls -la assets/video/alkuvideo.ogv
