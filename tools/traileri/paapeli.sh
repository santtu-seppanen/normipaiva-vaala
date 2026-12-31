#!/usr/bin/env bash
# Paapelin alueen esittelyvideo: otokset (paapeli.gd) kahdessa rinnakkaisessa ajossa ja leikkaus (paapeli.py). Kuvaus kuten
# lennokki.sh: projektin kopio, oma HOME ja TMPDIR, olemassa olevaa otosta ei kuvata uudelleen.
# Käyttö: tools/traileri/paapeli.sh [ulos.mp4] [raakakansio]   (oletus ./paapeli.mp4 ja /tmp/normipaiva_paapeli)
# Ilman näytönohjainta ja näyttöä: GODOT=<OpenGL-käynnistin> xvfb-run -a -s "-screen 0 1920x1080x24" tools/traileri/paapeli.sh ...
set -euo pipefail
juuri="$(cd "$(dirname "$0")/../.." && pwd)"
ulos="${1:-$juuri/paapeli.mp4}"
export RAAKA="${2:-/tmp/normipaiva_paapeli}" RESO="${RESO:-1920x1080}"
mkdir -p "$RAAKA/peli"
tar -C "$juuri" --exclude=./.git -cf - . | tar -C "$RAAKA/peli" -xf -
printf '[display]\n\nwindow/size/window_width_override=%s\nwindow/size/window_height_override=%s\nwindow/vsync/vsync_mode=0\n\n[editor]\n\nmovie_writer/mjpeg_quality=0.95\n' "${RESO%x*}" "${RESO#*x}" > "$RAAKA/peli/override.cfg"

kuvaa() {  # <tunnus> <otokset pilkuin>
	local id=$1 w="$RAAKA/w/$1" avi
	[[ -s "$RAAKA/$id.avi" ]] && return 0
	mkdir -p "$w/tmp"
	cd "$RAAKA/peli"
	TMPDIR="$w/tmp" AJO_KANSIO="$w/ajot" AJO_RESOLUUTIO=$RESO GODOT_AIKARAJA="${RAJA:-10800}" TYO_KANSIO="$w" \
		tools/testit/aja.sh --video scene paapeli_video -- "--tr-osa=$2" > "$w/log.txt" 2>&1 || true
	avi="$(ls -t "$w"/ajot/paapeli_video_*/paapeli_video.avi 2>/dev/null | head -1)"
	[[ -s "$avi" ]] || { echo "paapeli: VIKA $id: videota ei syntynyt ($w/log.txt)"; return 1; }
	ln -sf "$(dirname "$avi")/loki.txt" "$RAAKA/$id.txt"
	ln -sf "$avi" "$RAAKA/$id.avi"
	echo "paapeli: $id $(tail -1 "$w/log.txt" | cut -c1-80)"
}
export -f kuvaa
xargs -P "${RINNAN:-2}" -I{} bash -c 'kuvaa {}' <<'LISTA'
a aamu,jarvi,mokki,kuisti,nurmi,metsa,terva
b ilma,tie,savusauna,huussi,halot,nuotio,loppu
LISTA
python3 "$juuri/tools/traileri/paapeli.py" "$RAAKA" "$ulos"
