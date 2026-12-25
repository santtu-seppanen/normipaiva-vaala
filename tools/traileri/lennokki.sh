#!/usr/bin/env bash
# Sotatraileri (Utajärven ja Vaalan sota): viisi kuvausajoa ja leikkaus (lennokki.py). Kuvaus kuten jytina.sh: projektin
# klooni, oma HOME ja TMPDIR, olemassa olevaa otosta ei kuvata uudelleen.
# Käyttö: tools/traileri/lennokki.sh [ulos.mp4] [raakakansio]   (oletus ./traileri_sota.mp4 ja /tmp/normipaiva_sota)
set -euo pipefail
juuri="$(cd "$(dirname "$0")/../.." && pwd)"
ulos="${1:-$juuri/traileri_sota.mp4}"
export RAAKA="${2:-/tmp/normipaiva_sota}"
mkdir -p "$RAAKA"
if [[ ! -d "$RAAKA/peli" ]]; then
	cp -Rc "$juuri" "$RAAKA/peli" 2>/dev/null || cp -R "$juuri" "$RAAKA/peli"
fi
find "$juuri/scripts" -maxdepth 1 -type f -exec cp {} "$RAAKA/peli/scripts/" \;
find "$juuri/tools/traileri" -maxdepth 1 -type f -exec cp {} "$RAAKA/peli/tools/traileri/" \;
# vsync pois: peitetty ikkuna odottaisi muuten näyttöä (ajo 2–5 kertaa hitaampi)
printf '[display]\n\nwindow/size/window_width_override=1920\nwindow/size/window_height_override=1080\nwindow/vsync/vsync_mode=0\n\n[editor]\n\nmovie_writer/mjpeg_quality=0.95\n' > "$RAAKA/peli/override.cfg"

kuvaa() {  # <aikaraja s> <kohtaus> <tunnus> [lisäargumentti]
	local raja=$1 s=$2 id=$3 w avi
	shift 3
	[[ -s "$RAAKA/$id.avi" ]] && return 0
	w="$RAAKA/w/$id"
	mkdir -p "$w/tmp"
	cd "$RAAKA/peli"
	# Osa pelin testikohtauksista on pitkiä: aikaraja katkaisee ne, kun tarvittu pätkä on kuvattu (aja.sh: VIKA rc=143).
	TMPDIR="$w/tmp" AJO_KANSIO="$w/ajot" AJO_RESOLUUTIO=1920x1080 GODOT_AIKARAJA=$raja TYO_KANSIO="$w" \
		tools/testit/aja.sh --video scene "$s" "$@" > "$w/log.txt" 2>&1 || true
	avi="$(ls -t "$w"/ajot/"${s}"_*/"$s".avi 2>/dev/null | head -1)"
	[[ -s "$avi" ]] || { echo "jytina: VIKA $id: videota ei syntynyt ($w/log.txt)"; return 1; }
	ln -sf "$(dirname "$avi")/loki.txt" "$RAAKA/$id.txt"
	[[ $id == hylky ]] && grep -h '^OTOS hylky' "$(dirname "$avi")/loki.txt" | awk '{print $3}' > "$RAAKA/hylky.alku"
	ln -sf "$avi" "$RAAKA/$id.avi"
	echo "jytina: $id $(tail -1 "$w/log.txt" | cut -c1-80)"
}
export -f kuvaa
xargs -P "${RINNAN:-3}" -I{} bash -c 'kuvaa {}' <<'LISTA'
300 jytina sota_kentta --tr-osa=sota_kentta
300 jytina sota_tappelu --tr-osa=sota_tappelu
300 jytina lennokki --tr-osa=lennokki
300 jytina lennokki_peli --tr-osa=lennokki_peli
300 jytina lennokki_vaala --tr-osa=lennokki_vaala
LISTA
py="$juuri/venv/bin/python"
[[ -x "$py" ]] || py=python3
kartta="$juuri/tools/traileri/rajakartta"
[[ "$RAAKA/kartta.avi" -nt "$kartta.py" && "$RAAKA/kartta.avi" -nt "$kartta.json" ]] || "$py" "$kartta.py" "$RAAKA/kartta.avi"
"$py" "$juuri/tools/traileri/lennokki.py" "$RAAKA" "$ulos"
