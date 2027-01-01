extends Node
## Walkman ja kasetit: soitin on aina repussa, ja pelin kaikki biisit ovat kasetteina, yksi biisi kasettia kohden (kasetit()).
## Kasetin vaihto: repun kasettikotelo (inventory.gd) tai N (seuraava). Kasetti kääntyy lopussa itsestään (auto reverse), eli sama
## biisi alkaa alusta. Mix tape on kasetti, jonka pelaaja äänittää itse kotelossa (mix): sen biisit soivat peräkkäin, ja N hyppää
## nauhan seuraavaan biisiin. Kuulokkeiden ollessa päässä ympäristöäänet (linnut, varikset, koirat, tuuli) vaimenevat selvästi ja muut äänet
## (poliisi, juntti) kuuluvat heikommin ja tunkkaisemmin: kuulokkeissa on riskinsä. Ruudun vasemmassa alakulmassa näkyy soiva biisi.
## Kansion MUSIC_DIR 90-luvun biisejä soittavat myös lavan disko, autot ja teinien soittimet (playlist, random_90s, disco_tracks).

const Iskelmat := preload("res://scripts/iskelmat.gd")
const Oulujarvi := preload("res://scripts/oulujarvibiisit.gd")
const Kasettibiisit := preload("res://scripts/kasettibiisit.gd")
const MUSIC_DIR := "res://assets/music/kuulokkeet"
const FALLBACK := ["res://assets/music/slow_stride.ogg"]
## 90-luvun tyyliset CC BY -biisit (docs/tekijanoikeudet.md: tekijät ja lisenssit). Tiedostonimi -> näytettävä nimi.
const TITLES := {
	"00_Normipaiva_90s": "Normipäivä 90s – Vaala",  # pelin oma 90-luvun versio: lavan disko ja Siitari
	"01_Robotertanz": "Robotertanz – Shane Ivers",
	"02_90s_Racer_Techno": "90s Racer Techno – Bogart VGM",
	"03_Acid_Action": "Acid Action – Bogart VGM",
	"04_Im_Free": "I´m Free – Snabisch",
	"05_Its_Love": "It´s Love – Snabisch",
	"06_Dance_and_Jump": "Dance and Jump – Snabisch",
	"07_Bitten_by_the_Rave_Spider": "Bitten by the Rave Spider – Woolly Jammoth",
}
const TUNNARI_90S := "00_Normipaiva_90s"  # "Normipäivä 90s": diskon, Siitarin ja kasettisoittimien biisi
const AMB_DB := -20.0     # ympäristöäänet kuulokkeiden läpi
const AMB_CUTOFF := 700.0
const SFX_DB := -9.0      # vaarat ja muut äänet kuuluvat heikommin
const SFX_CUTOFF := 2200.0
const SONG_DB := -6.0
const MIX_PUOLI := 10  # biisejä mix tapen puolella (A ja B)
const MIX_MAX := MIX_PUOLI * 2

var found := true  # kuuluu aina varusteisiin
var on := false
var title := ""  # soiva biisi
var _player: AudioStreamPlayer
var lista: Array = []  # kasetit()
var _idx := -1  # soittimessa oleva kasetti
var mix: Array[String] = []  # mix tapen biisit (polut) äänitysjärjestyksessä
var mix_i := -1  # mix tape soittimessa: nauhan kohdalla oleva biisi (-1 = soittimessa on tavallinen kasetti)
var kuuntelu := false  # kasettikotelo auki repussa: biisi soi, vaikka peli on tauolla
var _fx := {}  # väylä -> omat efektit [lowpass, amplify]


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_player = AudioStreamPlayer.new()
	_player.bus = "Music"
	_player.volume_db = SONG_DB
	_player.finished.connect(_loppui)
	add_child(_player)
	for b in [["Ambience", AMB_CUTOFF, AMB_DB], ["SFX", SFX_CUTOFF, SFX_DB]]:
		var bi := AudioServer.get_bus_index(b[0])
		if bi < 0:
			continue
		var lp := AudioEffectLowPassFilter.new()
		lp.cutoff_hz = b[1]
		var amp := AudioEffectAmplify.new()
		amp.volume_db = b[2]
		AudioServer.add_bus_effect(bi, lp)
		AudioServer.add_bus_effect(bi, amp)
		_fx[b[0]] = [lp, amp]
	_apply()
	lista = kasetit()


## Väylät elävät kentän uudelleenlatauksen yli: omat efektit pois, muuten jokainen lataus lisäisi uudet ja päälle jääneet
## vaimentaisivat pelin äänet pysyvästi.
func _exit_tree() -> void:
	for b: String in _fx:
		var bi := AudioServer.get_bus_index(b)
		for i in range(AudioServer.get_bus_effect_count(bi) - 1, -1, -1):
			if AudioServer.get_bus_effect(bi, i) in _fx[b]:
				AudioServer.remove_bus_effect(bi, i)
	_fx.clear()


## 90-luvun biisit satunnaisessa järjestyksessä: kansion biisit (vientipaketissa tiedostot näkyvät .import/.remap-päätteisinä), muuten pelin omat.
static func playlist() -> Array[String]:
	var out: Array[String] = []
	var d := DirAccess.open(MUSIC_DIR)
	if d != null:
		for f in d.get_files():
			var name := f.trim_suffix(".import").trim_suffix(".remap")
			var ext := name.get_extension().to_lower()
			var path := MUSIC_DIR.path_join(name)
			if ext in ["ogg", "mp3", "wav"] and not path in out and ResourceLoader.exists(path):
				out.append(path)
	if out.is_empty():
		for f in FALLBACK:
			if ResourceLoader.exists(f):
				out.append(f)
	out.shuffle()
	return out


## Biisin nimi tiedostonimestä: "02_Me_ollaan_rallikansa.mp3" -> "Me ollaan rallikansa".
static func song_title(path: String) -> String:
	if TITLES.has(path.get_file().get_basename()):
		return TITLES[path.get_file().get_basename()]
	var t := path.get_file().get_basename().replace("_", " ").strip_edges()
	var rx := RegEx.create_from_string(r"^\d+\s*[-.]?\s*")
	t = rx.sub(t, "")
	if path.ends_with("slow_stride.ogg"):
		return "Slow Stride – isaiah658"
	return t


## Kaikki pelin biisit kasetteina aina samassa järjestyksessä: [{path, nimi, esittaja, vari}]. Etiketin väri kertoo lajin.
static func kasetit() -> Array:
	var out: Array = []
	var lisaa := func(polku: String, nimi: String, esittaja: String, vari: Color) -> void:
		if polku != "" and ResourceLoader.exists(polku):
			out.append({"path": polku, "nimi": nimi, "esittaja": esittaja, "vari": vari})
	for sg: Dictionary in Iskelmat.tunnari():
		lisaa.call(sg.path, sg.title, sg.artist, Color(0.96, 0.76, 0.2))
	for p: String in disco_tracks():
		var osat := song_title(p).split(" – ", true, 1)
		lisaa.call(p, osat[0], osat[1] if osat.size() > 1 else "", Color(0.92, 0.3, 0.6))
	for sg: Dictionary in Oulujarvi.SONGS:
		lisaa.call(sg.file, sg.title, "Children of the Lake Oulujarvi", Color(0.25, 0.6, 0.85))
	for sg: Dictionary in Iskelmat.saapasjalat():
		lisaa.call(sg.path, sg.title, sg.artist, Color(0.35, 0.68, 0.35))
	for f: String in FALLBACK:
		var osat := song_title(f).split(" – ", true, 1)
		lisaa.call(f, osat[0], osat[1] if osat.size() > 1 else "", Color(0.6, 0.45, 0.8))
	for sg: Dictionary in Iskelmat.available():
		lisaa.call(sg.path, sg.title, "%s (%d)" % [sg.artist, sg.year], Color(0.85, 0.5, 0.28))
	for sg: Dictionary in Kasettibiisit.SONGS:  # viimeisenä: tallennus (main.gd "kuulokkeet") muistaa kasetin numeron
		lisaa.call(sg.file, sg.title, sg.artist, Kasettibiisit.VARI)
	return out


## Soittimessa oleva kasetti ({} = tyhjä).
func kasetti() -> Dictionary:
	return lista[_idx] if _idx >= 0 and _idx < lista.size() else {}


## Kasetin numero kotelossa (-1 = ei ole).
func nro(polku: String) -> int:
	for i in lista.size():
		if lista[i].path == polku:
			return i
	return -1


## Kasetti i soittimeen ja kuulokkeet päähän.
func vaihda(i: int) -> void:
	if i < 0 or i >= lista.size():
		return
	mix_i = -1
	_idx = i
	var k: Dictionary = lista[i]
	_player.stream = Iskelmat.stream(k.path)
	title = _otsikko(i)
	on = _player.stream != null  # soitin ei näytä soivaa kasettia, jos tiedosto ei aukea
	_apply()
	if not on:
		return
	_player.play()
	_player.stream_paused = _tauolla()


## Biisi loppui: mix tape jatkuu seuraavaan (lopusta alkuun), tavallinen kasetti kääntyy (auto reverse).
func _loppui() -> void:
	if mix_i >= 0 and mix.size() > 1:
		soita_mix(mix_i + 1)
	else:
		_player.play()


## Mix tape soittimeen ja soimaan nauhan biisistä k (yli menevä alkaa alusta). Biisi, jota kotelossa ei ole, ohitetaan.
func soita_mix(k: int) -> void:
	for n in mix.size():
		var j := posmod(k + n, mix.size())
		var i := nro(mix[j])
		if i >= 0:
			vaihda(i)
			mix_i = j
			return


## Äänittää biisin mix tapen loppuun. false = nauha on täynnä tai biisi on jo nauhalla.
func aanita(polku: String) -> bool:
	if mix.size() >= MIX_MAX or polku in mix:
		return false
	mix.append(polku)
	return true


## Biisi k pois nauhalta. Jos juuri se on kohdalla, tilalle tulee seuraava; tyhjentynyt nauha vaihtuu biisin omaan kasettiin.
func poista_mix(k: int) -> void:
	if k < 0 or k >= mix.size():
		return
	mix.remove_at(k)
	if mix_i > k:
		mix_i -= 1
	elif mix_i == k:
		mix_i = -1
		if on:
			soita_mix(k)
		elif not mix.is_empty():
			_mix_valmiiksi(k)


func tyhjenna_mix() -> void:
	mix.clear()
	mix_i = -1


## Mix tape soittimeen biisin k kohdalle ilman soittoa.
func _mix_valmiiksi(k: int) -> void:
	mix_i = posmod(k, mix.size())
	_idx = nro(mix[mix_i])
	_player.stream = null  # toggle() lataa biisin


## Jatko tallennuksesta: kasetti i (tai mix tapen biisi m) soimaan kohdasta s (sekunteina).
func jatka(i: int, s: float, m := -1) -> void:
	if m >= 0 and m < mix.size():
		soita_mix(m)
		i = _idx
	else:
		vaihda(i)
	if _idx == i:
		_player.play(s)
		_player.stream_paused = _tauolla()


## Kasetti valmiiksi soittimeen ilman soittoa (tallennuksesta).
func aseta(polku: String) -> void:
	var i := nro(polku)
	if i >= 0:
		_idx = i


## Kasetit uudelleen, kun loputkin biisit ovat latautuneet (main.gd): soittimen kasetti pysyy samana, vaikka numerot muuttuvat.
func lue_kasetit() -> void:
	var nyt: String = kasetti().get("path", "")
	lista = kasetit()
	aseta(nyt)


## Nauhalta pois biisit, joita kotelossa ei ole (esim. tallennus versiosta, jossa niitä oli enemmän).
func siivoa_mix() -> void:
	for k in range(mix.size() - 1, -1, -1):
		if nro(mix[k]) < 0:
			poista_mix(k)


## Mix tape tallennuksesta: biisit ja nauhan kohta, jos nauha oli soittimessa (-1 = ei ollut).
func aseta_mix(biisit: Array, m: int) -> void:
	mix.clear()
	for b in biisit:
		if b is String:
			aanita(b)
	mix_i = -1
	if m >= 0 and m < mix.size():
		_mix_valmiiksi(m)


func toggle() -> bool:
	if not found or lista.is_empty():
		return false
	if not on and _player.stream == null:
		if mix_i >= 0:
			soita_mix(mix_i)
		else:
			vaihda(maxi(_idx, 0))
		return true
	on = not on
	_apply()
	_player.stream_paused = _tauolla()
	return true


## Seuraava kasetti kotelosta, tai mix tapen seuraava biisi, kun nauha on soittimessa.
func next() -> void:
	askel(1)


## d kasettia (tai mix tapen biisiä) eteen- tai taaksepäin; valintapyörän rulla.
func askel(d: int) -> void:
	if mix_i >= 0:
		soita_mix(mix_i + d)
	elif not lista.is_empty():
		vaihda(_askel_i(d))


func _askel_i(d: int) -> int:
	return posmod((_idx if d > 0 else maxi(_idx, 0)) + d, lista.size())


## Mikä soisi d askeleen päässä. Pyörä näyttää nimen heti ja vaihtaa kasetin vasta, kun rulla pysähtyy: biisin lataus kestää.
func askel_nimi(d: int) -> String:
	if mix_i >= 0:
		var i := nro(mix[posmod(mix_i + d, mix.size())])
		return _otsikko(i) if i >= 0 else title
	return _otsikko(_askel_i(d)) if not lista.is_empty() else ""


func _otsikko(i: int) -> String:
	var k: Dictionary = lista[i]
	return "%s – %s" % [k.nimi, k.esittaja] if k.esittaja != "" else String(k.nimi)


## Pelin oma musiikki (välikuvat, onnelliset loput, valikko) menee Walkmanin edelle.
func _tauolla() -> bool:
	return not on or (Sfx._music != null and Sfx._music.playing) or (get_tree().paused and not kuuntelu)


func _process(_delta: float) -> void:
	if _player.stream != null:
		_player.stream_paused = _tauolla()


func _apply() -> void:
	for b in _fx:
		var bi := AudioServer.get_bus_index(b)
		for i in AudioServer.get_bus_effect_count(bi):
			if AudioServer.get_bus_effect(bi, i) in _fx[b]:
				AudioServer.set_bus_effect_enabled(bi, i, on)


## Satunnainen 90-luvun biisi (lavan disko, teinien kasettisoittimet) silmukkana; null, jos biisejä ei ole.
static func random_90s() -> AudioStream:
	var keys := TITLES.keys()
	keys.shuffle()
	keys.erase(TUNNARI_90S)
	keys.push_front(TUNNARI_90S)  # pelin oma biisi aina ensin
	for k in keys:
		for ext in ["mp3", "ogg"]:
			var path := MUSIC_DIR.path_join("%s.%s" % [k, ext])
			if ResourceLoader.exists(path):
				var st: AudioStream = load(path).duplicate()
				if st is AudioStreamMP3 or st is AudioStreamOggVorbis:
					st.loop = true
				return st
	return null


static func random_90s_path() -> String:
	var tracks := disco_tracks()
	var own := MUSIC_DIR.path_join(TUNNARI_90S + ".mp3")  # DJ soittaa oletuksena pelin oman 90s-biisin
	return own if own in tracks else (tracks.pick_random() if not tracks.is_empty() else "")


## Pelin 90-luvun biisit (TITLES) järjestyksessä: lavan DJ:n toivelista.
static func disco_tracks() -> Array[String]:
	var out: Array[String] = []
	for k in TITLES:
		for ext in ["mp3", "ogg"]:
			var path := MUSIC_DIR.path_join("%s.%s" % [k, ext])
			if ResourceLoader.exists(path):
				out.append(path)
				break
	return out


## HUD-rivi (tyhjä, kun kuulokkeet eivät ole päässä).
func hud_text(next_key: String) -> String:
	if not on:
		return ""
	if mix_i >= 0:
		return "Mix tape %d/%d  ♫ %s   [%s] seuraava biisi" % [mix_i + 1, mix.size(), title, next_key]
	return "Walkman  ♫ %s   [%s] seuraava kasetti" % [title if title != "" else "–", next_key]
