#!/usr/bin/env bash
# Pelin traileri (tools/traileri/traileri.gd, docs/tarinarunko.md): Movie Maker -ajo 1920x1080 30 fps ja ääneksi päävalikon
# tunnusbiisi (assets/music/normipaiva.mp3) alusta, häivytys lopussa. Tulos: ./traileri.mp4 (tai 1. argumentti).
# Pelin omat äänet jäävät pois: Movie Makerin ääniraita korvataan biisillä.
# Nopea tarkistus ilman videota (kuva jokaisesta otosta): tools/testit/aja.sh scene traileri --tr=kuvat
set -euo pipefail
cd "$(dirname "$0")/../.."
ulos="${1:-$PWD/traileri.mp4}"
loki="$(mktemp)"
# Movie Maker ottaa kuvan koon projektin ikkunakoosta (1280x720), ei --resolutionista: tilapäinen override.cfg (gitignore).
if [[ -e override.cfg ]]; then
	echo "tee: override.cfg on jo olemassa, ei kosketa siihen (video 1280x720)"
else
	printf '[display]\n\nwindow/size/window_width_override=1920\nwindow/size/window_height_override=1080\n' > override.cfg
	trap 'rm -f override.cfg' EXIT
fi
AJO_RESOLUUTIO="${AJO_RESOLUUTIO:-1920x1080}" GODOT_AIKARAJA="${GODOT_AIKARAJA:-3600}" tools/testit/aja.sh --video scene traileri | tee "$loki"
kansio="$(grep -o '/[^ ]*/traileri_[0-9_]*' "$loki" | head -1)"
avi="$kansio/traileri.avi"
[[ -f "$avi" ]] || { echo "tee: videota ei syntynyt ($avi)"; exit 1; }
kesto="$(ffprobe -v error -show_entries format=duration -of csv=p=0 "$avi")"
haivytys="$(awk -v k="$kesto" 'BEGIN { printf "%.2f", k - 3.0 }')"
ffmpeg -hide_banner -loglevel warning -y -i "$avi" -i assets/music/normipaiva.mp3 -map 0:v -map 1:a \
	-c:v libx264 -preset slow -crf 18 -pix_fmt yuv420p -c:a aac -b:a 192k \
	-af "afade=t=in:d=0.5,afade=t=out:st=$haivytys:d=3" -t "$kesto" -movflags +faststart "$ulos"
echo "tee: $ulos (${kesto%.*} s)"
