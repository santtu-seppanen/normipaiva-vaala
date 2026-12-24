#!/bin/bash
# Koontiarkki välianimaatioiden kuvista (cut_kuvaaja.gd): 3 saraketta, 640x360 ruudut. Vaatii ffmpegin.
# Käyttö: tools/testit/cut_arkki.sh ulos.png kuva.png...
out=$1; shift
n=$#
if [[ $n -lt 2 ]]; then
	cp "$1" "$out"
	exit
fi
args=(); fc=""; lab=""; l=""; i=0
for f in "$@"; do
	args+=(-i "$f")
	fc+="[$i:v]scale=640:360[v$i];"
	lab+="[v$i]"
	l+="${l:+|}$(( (i % 3) * 644 ))_$(( (i / 3) * 364 ))"
	i=$((i + 1))
done
ffmpeg -y -loglevel error "${args[@]}" -filter_complex "$fc${lab}xstack=inputs=$n:layout=$l:fill=black[o]" -map "[o]" -frames:v 1 "$out"
