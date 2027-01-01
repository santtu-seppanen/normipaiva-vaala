#!/usr/bin/env bash
# Alkuvideo: tallentaa alun välianimaation (scripts/alkukohtaus.gd) Movie Makerilla ja muuntaa sen pelin
# latausvideoksi assets/video/alkuvideo.ogv (Theora + Vorbis, 960x540). Vaatii ffmpegin (libtheora, libvorbis).
# Käyttö: tools/alkuvideo.sh            (Linuxilla ilman näyttöä: xvfb-run -a tools/alkuvideo.sh)
#         tools/alkuvideo.sh --vain-aani (kuva ennallaan, vain ääni uusiksi; ei vaadi libtheoraa)
# Ajo kestää useita minuutteja: Movie Maker tallentaa kiinteällä 30 fps:llä, ja kartan lataus on mukana alussa
# (leikataan pois rivin "ALKUKOHTAUS alku ruutu N" mukaan).
set -euo pipefail
cd "$(dirname "$0")/.."
export GODOT_AIKARAJA="${GODOT_AIKARAJA:-6000}"  # ohjelmistorenderöinnillä n. 1 ruutu/s: koko kohtaus vie 45 min (Vulkanilla hitaammin: GODOT_AIKARAJA=20000)
# Ilman ffmpegin libtheoraa (Homebrew) Godot kirjoittaa Theoran itse (.ogv, 960x540 tilapäisellä override.cfg:llä,
# avainkuva 30 ruudun välein, laatu ALKUVIDEO_LAATU, oletus 0,30: n. 11 Mt; 0,42: 17 Mt), ja ffmpeg vain rajaa sen kopioimalla (alku osuu lähimpään
# avainkuvaan, enintään 1 s aiemmin).
theora=0
# Ei grep -q: se sulkee putken kesken, ja pipefail tulkitsisi ffmpegin katkenneen kirjoituksen puuttuvaksi kooderiksi.
[[ "$(ffmpeg -hide_banner -encoders 2>/dev/null)" == *libtheora* ]] && theora=1
if [[ $theora == 0 && "${1:-}" != "--vain-aani" ]]; then
	[[ -e override.cfg ]] && { echo "alkuvideo: override.cfg on jo olemassa, poista se ensin"; exit 1; }
	printf '[display]\n\nwindow/size/window_width_override=960\nwindow/size/window_height_override=540\n\n[editor]\n\nmovie_writer/ogv/keyframe_interval=30\nmovie_writer/video_quality=%s\n' "${ALKUVIDEO_LAATU:-0.30}" > override.cfg
	trap 'rm -f override.cfg' EXIT
	export AJO_VIDEOMUOTO=ogv AJO_RESOLUUTIO=960x540
fi
rivi=$(tools/testit/aja.sh --video scene alkuvideo | tee /dev/stderr | grep '^aja: \(OK\|VIKA\)' || true)
kansio=$(echo "$rivi" | sed -n 's/.*kuvat \([^ ]*\) .*/\1/p')
avi="$kansio/alkuvideo.${AJO_VIDEOMUOTO:-avi}"
[[ -f "$avi" ]] || { echo "alkuvideo: tallennetta ei löydy ($rivi)"; exit 1; }
alku=$(grep -o 'ALKUKOHTAUS alku ruutu [0-9]*' "$kansio/loki.txt" | grep -o '[0-9]*$' | head -1)
loppu=$(grep -o 'ALKUKOHTAUS loppu ruutu [0-9]*' "$kansio/loki.txt" | grep -o '[0-9]*$' | head -1)
# Movie Maker numeroi ruudut omasta alustaan; Engine.get_frames_drawn on samassa tahdissa (yksi kirjoitettu ruutu per piirto).
ss=$(python3 -c "print(max(0, ($alku) / 30.0))")
kesto=$(python3 -c "print(max(1, (($loppu) - ($alku)) / 30.0))")
if [[ "${1:-}" == "--vain-aani" ]]; then
	# Vain ääni uusiksi (kuva sama kuin ennen): vanhan videon kuva kopioidaan sellaisenaan, ja ääni koodataan ffmpegin
	# omalla Vorbis-kooderilla. Homebrew'n ffmpegissä ei ole libtheoraa eikä libvorbista.
	vanha=$(mktemp -t alkuvideo).ogv
	cp assets/video/alkuvideo.ogv "$vanha"
	ffmpeg -y -loglevel error -i "$vanha" -ss "$ss" -t "$kesto" -i "$avi" -map 0:v -map 1:a -c:v copy -c:a vorbis -strict -2 \
		-ac 2 -b:a 160k -shortest assets/video/alkuvideo.ogv
elif [[ $theora == 0 ]]; then
	ffmpeg -y -loglevel error -ss "$ss" -t "$kesto" -i "$avi" -c copy assets/video/alkuvideo.ogv
else
	ffmpeg -y -loglevel error -ss "$ss" -t "$kesto" -i "$avi" -vf "scale=960:540" -c:v libtheora -q:v 5 -g 240 -c:a libvorbis -q:a 4 \
		assets/video/alkuvideo.ogv
fi
ls -la assets/video/alkuvideo.ogv
