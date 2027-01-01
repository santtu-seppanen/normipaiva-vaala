#!/usr/bin/env bash
# Yksi komento kaikille testiajoille, jotta kukaan ei rakenna Godot-komentoa käsin (unohtunut --shot jätti pelin
# päävalikkoon, unohtunut quit() jumitti ajon). Hoitaa: eristetyn HOME:n, jonon (godot_jono.sh), aikarajan, oikeat
# argumentit, lokin talteen ja tarkistuksen. Lopussa yksi rivi: OK tai VIKA. OK vaatii, että
#   - Godot päättyi itse koodilla 0 ja ilman aikarajaa,
#   - lokissa ei ole skriptivirheitä,
#   - testi itse ei löytänyt vikoja (ks. LOYDOT alla; uudet testit: tulosta vikarivi muodossa "TESTI VIKA <selitys>"),
#   - kuvia syntyi (paitsi --ei-kuvia, --headless tai logiikkakohtaukset.txt:n kohtaus).
# Rivit, joissa lukee "ei tarkistettu", raportoidaan varoituksina (testi ei voinut mitata, esim. headless).
#
# Käyttö:
#   tools/testit/aja.sh kaantyy                                  # kääntyykö peli ilman editoria (kaantyyko.sh)
#   tools/testit/aja.sh [valinnat] scene <nimi> [lisä...]        # main.gd:n testikohtaus, esim. scene asennot --asento=a
#   tools/testit/aja.sh [valinnat] tscn <polku.tscn> [lisä...]   # erillinen kohtaus; saa tulostekansion 1. argumenttina
# Valinnat: --headless (ei ikkunaa, ei kuvia), --ei-kuvia (logiikkatesti ikkunalla),
#   --video (scene ja tscn: ajaa Movie Maker -tilassa, 30 fps, <nimi>.avi ajokansioon ja tarkistaa sen; aikaraja oletus 900 s),
#   --kiintea (scene ja tscn ilman videota: --fixed-fps 60, pelin aika kulkee 1/60 s ruudussa koneen nopeudesta riippumatta;
#   toistettavat luvut, kun testi myös siementää satunnaisuuden; AJO_KIINTEA_FPS=<n> muuttaa tahdin, esim. 6 kuvasarjoihin)
# Ympäristö: AJO_KANSIO (oletus ${TMPDIR:-/tmp}/normipaiva_ajot), GODOT_AIKARAJA (oletus 600 s), AJO_JATKA=1 (jatka
# edellisen testiajon tallennuksesta, oletus tyhjä tallennus), AJO_RESOLUUTIO (oletus 1280x720),
# AJO_FOKUS=1 (ikkuna saa näppäimistön, oletus ei), AJO_KUVANOPEUS (--video, oletus 30), AJO_VIDEOMUOTO (--video scene: avi tai ogv; ogv = Godotin oma Theora-kirjoitin).
set -uo pipefail

LOYDOT='TESTI VIKA|RAKO LÄPI|KONTAKTI JÄÄ|LÄPI .* -> |[^A-ZÄÖ]VIRHE|RISTISSÄ|EI YHTÄÄN ISTUJAA|\[[0-9]+ vikaa\]|[1-9][0-9]* vikaa|✗|JUMI \('
# ✗ ja "JUMI (x, z)": vaala_ajo.gd:n ongelmarivit (AJO  ✗, YHTEYS ✗, tien JUMI); ehjässä ajossa niitä ei tulostu.

dir="$(cd "$(dirname "$0")" && pwd)"
cd "$dir/../.."
juuri="${AJO_KANSIO:-${TMPDIR:-${TMP:-/tmp}}/normipaiva_ajot}"
mkdir -p "$juuri/home"
export HOME="$juuri/home"  # testi ei koske pelaajan omaan tallennukseen
# Windowsin Godot lukee user://-kansion APPDATA:sta eikä HOME:sta (V-922). Git Bash kääntää polun Windowsin muotoon ohjelmalle.
windows=0
case "$(uname)" in MINGW* | MSYS* | CYGWIN*) windows=1 ;; esac
if [[ $windows == 1 ]]; then
	export APPDATA="$(cygpath -w "$HOME/AppData/Roaming")" LOCALAPPDATA="$(cygpath -w "$HOME/AppData/Local")"
	mkdir -p "$HOME/AppData/Roaming" "$HOME/AppData/Local"
fi
# Testi alkaa tyhjästä tallennuksesta, ei edellisen ajon jäljiltä (V-482). Siirron tekee godot_jono.sh jonon lukon alla.
# JATKA (lapipeluu.gd ja ennakkovalikko.gd: "Jatka peliä") tarvitsee edellisen tallennuksen.
[[ "${AJO_JATKA:-0}" == 1 || -n "${JATKA:-}" ]] || export AJO_UUSI_TALLENNUS="$HOME"
# Testi-ikkuna ei ota näppäimistöä (V-520): kesken muun työn painettu Esc tai M menisi muuten peliin ja pysäyttäisi testin.
# Lippu vaikuttaa vain ikkunaa avattaessa, joten se annetaan testikodin override.cfg:ssä (project.godot
# project_settings_override). AJO_FOKUS=1 jättää sen pois, kun testiä ohjataan käsin.
peli="$(sed -n 's/^config\/name="\(.*\)"/\1/p' project.godot)"
if [[ "$(uname)" == Darwin ]]; then
	ohitus="$HOME/Library/Application Support/Godot/app_userdata/$peli/override.cfg"
elif [[ $windows == 1 ]]; then
	ohitus="$HOME/AppData/Roaming/Godot/app_userdata/$peli/override.cfg"
else
	ohitus="$HOME/.local/share/godot/app_userdata/$peli/override.cfg"
fi
if [[ "${AJO_FOKUS:-0}" == 1 ]]; then
	[[ -f "$ohitus" ]] && sed -i.bak '/^window\/size\/no_focus=/d' "$ohitus"
elif ! grep -qs '^window/size/no_focus=true' "$ohitus"; then
	mkdir -p "$(dirname "$ohitus")"
	printf '\n[display]\n\nwindow/size/no_focus=true\n' >> "$ohitus"
fi
leima="$(date +%Y%m%d_%H%M%S)"

headless=0
kuvat=1
video=0
kiintea=()
while [[ "${1:-}" == --* ]]; do
	case "$1" in
		--headless) headless=1; kuvat=0 ;;
		--ei-kuvia) kuvat=0 ;;
		--video) video=1 ;;
		--kiintea) kiintea=(--fixed-fps "${AJO_KIINTEA_FPS:-60}") ;;
		*) echo "aja: tuntematon valinta $1"; exit 2 ;;
	esac
	shift
done
alku=()
[[ $headless == 1 ]] && alku=(--headless)

laji="${1:-}"
shift || true
case "$laji" in
	kaantyy)
		bash "$dir/kaantyyko.sh"
		exit $?
		;;
	scene)
		nimi="${1:?scene vaatii nimen}"
		shift
		# Logiikkatestit tulostavat tuloksen ja lopettavat ilman kuvaa (luettelo: logiikkakohtaukset.txt).
		grep -qxF "$nimi" <(grep -v "^#" "$dir/logiikkakohtaukset.txt" 2>/dev/null) && kuvat=0
		# Kohtaukset, joiden tarkistukset riippuvat peliajan ja ruutujen suhteesta (luettelo: kiinteat_kohtaukset.txt).
		[[ $video == 0 ]] && grep -qxF "$nimi" <(grep -v "^#" "$dir/kiinteat_kohtaukset.txt" 2>/dev/null) && kiintea=(--fixed-fps "${AJO_KIINTEA_FPS:-60}")
		ulos="$juuri/${nimi}_$leima"
		mkdir -p "$ulos"
		if [[ $video == 1 ]]; then
			avi="$ulos/$nimi.${AJO_VIDEOMUOTO:-avi}"
			export GODOT_AIKARAJA="${GODOT_AIKARAJA:-900}"
			args=(${alku[@]+"${alku[@]}"} --path . --resolution "${AJO_RESOLUUTIO:-1280x720}" --fixed-fps "${AJO_KUVANOPEUS:-30}" --write-movie "$avi" -- "--shot=$ulos/kuva.png" "--scene=$nimi" --nohud "$@")
		else
			args=(${alku[@]+"${alku[@]}"} ${kiintea[@]+"${kiintea[@]}"} --path . --resolution "${AJO_RESOLUUTIO:-1280x720}" -- "--shot=$ulos/kuva.png" "--scene=$nimi" --nohud "$@")
		fi
		;;
	tscn)
		polku="${1:?tscn vaatii polun}"
		shift
		ulos="$juuri/$(basename "$polku" .tscn)_$leima"
		mkdir -p "$ulos"
		[[ $video == 0 ]] && grep -qxF "$(basename "$polku")" <(grep -v "^#" "$dir/kiinteat_kohtaukset.txt" 2>/dev/null) && kiintea=(--fixed-fps "${AJO_KIINTEA_FPS:-60}")
		if [[ $video == 1 ]]; then
			# Movie Maker: kiinteä 30 ruudun aika, .avi ajokansioon (kohtauksen tulee päättyä itse quit():iin)
			avi="$ulos/$(basename "$polku" .tscn).avi"
			export GODOT_AIKARAJA="${GODOT_AIKARAJA:-900}"
			args=(${alku[@]+"${alku[@]}"} --path . --resolution 1280x720 --fixed-fps "${AJO_KUVANOPEUS:-30}" --write-movie "$avi" "$polku" -- "$ulos" "$@")
		else
			args=(${alku[@]+"${alku[@]}"} ${kiintea[@]+"${kiintea[@]}"} --path . --resolution "${AJO_RESOLUUTIO:-1280x720}" "$polku" -- "$ulos" "$@")
		fi
		;;
	*)
		sed -n '2,21p' "$0"
		exit 2
		;;
esac

loki="$ulos/loki.txt"
echo "aja: $laji ${nimi:-${polku:-}} -> $ulos (loki $loki)"
bash "$dir/godot_jono.sh" "${args[@]}" > "$loki" 2>&1 &
jono=$!
# Prosessi ja kaikki sen jälkeläiset (lapset ensin). Godot on xvfb-runin lapsi: pelkkä pkill -P jonon lapsille jätti
# Godotin orvoksi pyörimään tunneiksi ja hidastamaan muita ajoja (2026-12-24).
lopeta_puu() {
	local c
	for c in $(pgrep -P "$1" 2>/dev/null); do
		lopeta_puu "$c"
	done
	kill -TERM "$1" 2>/dev/null
}
# Jäsennysvirhe ei korjaudu odottamalla: ajo katkaistaan heti, ettei se odota aikarajaa (10 min).
while kill -0 "$jono" 2>/dev/null; do
	if grep -q "Parse Error" "$loki" 2>/dev/null; then
		sleep 1
		for c in $(pgrep -P "$jono" 2>/dev/null); do
			lopeta_puu "$c"
		done
		echo "aja: Parse Error lokissa, ajo katkaistu heti" >> "$loki"
		break
	fi
	sleep 2
done
wait "$jono"
rc=$?

virheet=$(grep -cE "SCRIPT ERROR|Failed to load script|Parse Error" "$loki" || true)
aikaraja=$(grep -c "^godot_jono: AIKARAJA" "$loki" || true)
loydot=$(grep -cE "$LOYDOT" "$loki" || true)
varoitukset=$(grep -c "ei tarkistettu" "$loki" || true)
# Kuvat: --shot-kansio tai tscn-tulostekansio, muuten lokin "kuvat: <kansio>"-rivi (user://-kansio).
kuvia=$(find "$ulos" -name "*.png" | wc -l)
if [[ $kuvia -eq 0 ]]; then
	ukansio=$(grep -oE "kuvat: .+" "$loki" | tail -1 | sed -e 's/^kuvat: //' -e 's/[[:space:]]*$//')  # polussa voi olla välilyönti (Application Support)
	if [[ -n "$ukansio" && -d "$ukansio" ]]; then
		kuvia=$(find "$ukansio" -name "*.png" -newer "$loki" | wc -l)
		[[ $kuvia -eq 0 ]] && kuvia=$(find "$ukansio" -name "*.png" -mmin -30 | wc -l)
		ulos="$ukansio"
	fi
fi
# Testille annettu tulostekansio (esim. scratchpad): lasketaan sen tuoreet kuvat (V-35).
if [[ $kuvia -eq 0 ]]; then
	for a in "$@"; do
		if [[ -d "$a" ]]; then
			n=$(find "$a" -name "*.png" -mmin -30 | wc -l)
			if [[ $n -gt 0 ]]; then
				kuvia=$n
				ulos="$a"
				break
			fi
		fi
	done
fi
puuttuu_video=0
if [[ $video == 1 ]]; then
	# .avi on syntynyt ja järkevän kokoinen (yli 1 Mt)
	koko=$(wc -c < "$avi" 2>/dev/null || echo 0)
	echo "aja: video $avi $((koko / 1024)) kt"
	[[ $koko -lt 1048576 ]] && puuttuu_video=1
fi
puuttuu_kuvat=0
[[ $kuvat == 1 && $kuvia -eq 0 ]] && puuttuu_kuvat=1

yht="rc=$rc skriptivirheitä=$virheet aikaraja=$aikaraja testin_löydöt=$loydot ei_tarkistettu=$varoitukset kuvia=$kuvia"
# Kirjaus työkansioon (TYO_KANSIO tai uusin .claude/tyo/<slug>/), jotta tilanne näkyy aina ilman raporttia.
tyo="${TYO_KANSIO:-$(ls -td .claude/tyo/*/ 2>/dev/null | head -1)}"
kirjaa() { [[ -n "$tyo" && -d "$tyo" ]] && echo "- $(date "+%Y-%m-%d %H:%M") $1 $laji ${nimi:-${polku:-}} $yht kuvat $ulos" >> "$tyo/ajot.md"; return 0; }
if [[ $rc -ne 0 || $virheet -gt 0 || $aikaraja -gt 0 || $loydot -gt 0 || $puuttuu_kuvat == 1 || $puuttuu_video == 1 ]]; then
	kirjaa VIKA
	echo "aja: VIKA $yht kuvat $ulos (loki $loki)"
	grep -E "SCRIPT ERROR|Failed to load script|Parse Error" -A1 "$loki" | head -6
	grep -E "$LOYDOT" "$loki" | head -10
	exit 1
fi
kirjaa OK
echo "aja: OK $yht kuvat $ulos (loki $loki)"
[[ $varoitukset -gt 0 ]] && grep "ei tarkistettu" "$loki" | head -5
exit 0
