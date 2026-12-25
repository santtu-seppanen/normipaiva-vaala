#!/usr/bin/env bash
# Jytinätraileri 2027 alusta loppuun: raakaotokset (Movie Maker, 1920x1080) ja leikkaus (jytina.py).
# Käyttö: tools/traileri/jytina.sh [ulos.mp4] [raakakansio]   (oletus ./traileri_2027.mp4 ja /tmp/normipaiva_jytina)
# Olemassa olevaa raakaotosta ei kuvata uudelleen: poista <tunnus>.avi, kun kohtaus muuttuu. RINNAN=3 ajoa yhtä aikaa.
# Kuvataan projektin kloonista (cp -c), jotta override.cfg ja importit eivät koske työpuuhun; jokaisella ajolla on oma
# HOME ja TMPDIR (godot_jono.sh:n lukko suojaa yhteistä tallennusta, jota tässä ei ole).
set -euo pipefail
juuri="$(cd "$(dirname "$0")/../.." && pwd)"
ulos="${1:-$juuri/traileri_2027.mp4}"
export RAAKA="${2:-/tmp/normipaiva_jytina}"
mkdir -p "$RAAKA"
if [[ ! -d "$RAAKA/peli" ]]; then
	cp -Rc "$juuri" "$RAAKA/peli" 2>/dev/null || cp -R "$juuri" "$RAAKA/peli"
fi
cp "$juuri/scripts/main.gd" "$RAAKA/peli/scripts/"
cp "$juuri"/tools/traileri/* "$RAAKA/peli/tools/traileri/"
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
	[[ $id == hylky ]] && grep -h '^OTOS hylky' "$(dirname "$avi")/loki.txt" | awk '{print $3}' > "$RAAKA/hylky.alku"
	ln -sf "$avi" "$RAAKA/$id.avi"
	echo "jytina: $id $(tail -1 "$w/log.txt" | cut -c1-80)"
}
export -f kuvaa
xargs -P "${RINNAN:-3}" -I{} bash -c 'kuvaa {}' <<'LISTA'
600 alkuvideo alkuvideo
300 jytina pako --tr-osa=pako
300 jytina mopopako --tr-osa=mopopako
300 jytina saunapommi --tr-osa=saunapommi
300 jytina pannu --tr-osa=pannu
300 jytina autopommi --tr-osa=autopommi
300 jytina hylky --tr-osa=hylky
300 jytina tarina_tynnyri --tr-osa=tarina_tynnyri
300 jytina tarina_helena --tr-osa=tarina_helena
300 jytina tarina_kajaani --tr-osa=tarina_kajaani
300 turnajaiset turnajaiset
300 mokkisiitaritappelu mokkisiitaritappelu
300 ralli ralli
300 autovarkaus_vaala autovarkaus_vaala
300 mokkilava mokkilava
300 keisarin_kyyti keisarin_kyyti
200 tarina_muutto tarina_muutto
150 penkkarit penkkarit
110 getaway_ajo_vaala getaway_ajo_vaala
LISTA
py="$juuri/venv/bin/python"
[[ -x "$py" ]] || py=python3
"$py" "$juuri/tools/traileri/jytina.py" "$RAAKA" "$ulos"
