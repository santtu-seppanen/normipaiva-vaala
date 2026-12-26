extends Node
## Kajaanin baarien taustamusiikki (kajaani_baari_interior.gd): soittolista paikan mukaan, biisi vaihtuu loppuessa ja
## pyynnöstä (jukeboksi, DJ). Vaikenee, kun Sfx-musiikki soi (Titty Twisterin kabinetti), ja jatkaa sen jälkeen samasta
## kohdasta. Domino on yökerho (disko), Marilyn tanssiravintola (disko), Titty Twisterissä vuorottelevat Oulujärven
## biisit, ja Kympin paikassa ja Asemanbaarissa soi iskelmä.

const Biisit := preload("res://scripts/oulujarvibiisit.gd")
const Headphones := preload("res://scripts/headphones.gd")
const Iskelmat := preload("res://scripts/iskelmat.gd")
const DB := {"domino": -9.0, "marilyn": -9.0, "titty_twister": -10.0, "kympin_paikka": -12.0, "asemanbaari": -14.0}
const ISKELMAPAIKAT := ["kympin_paikka", "asemanbaari"]

var kind := "domino"
var lista: Array = []  # [[polku, nimi], ...]
var _i := -1
var _p: AudioStreamPlayer
var _paalla := false


static func soittolista(k: String) -> Array:
	var out := []
	if k in ISKELMAPAIKAT:
		for sg: Dictionary in Iskelmat.available():
			out.append([sg.path, "%s – %s" % [sg.title, sg.artist]])
		return out
	for sg: Dictionary in Biisit.SONGS:
		if ResourceLoader.exists(sg.file):
			out.append([sg.file, sg.title])
	if k != "titty_twister":
		for f in Headphones.disco_tracks():
			out.append([f, Headphones.song_title(f)])
	return out


func _ready() -> void:
	lista = soittolista(kind)
	_p = AudioStreamPlayer.new()
	_p.bus = "Music" if AudioServer.get_bus_index("Music") >= 0 else "Master"
	_p.volume_db = DB.get(kind, -9.0)
	_p.finished.connect(seuraava)
	add_child(_p)


## Sisään tultaessa: Oulujärven biisit alkavat vuorotellen eri käynneillä, iskelmistä arvotaan.
func aloita() -> void:
	if lista.is_empty():
		return
	_paalla = true
	if kind in ISKELMAPAIKAT:
		_i = randi() % lista.size()
	else:
		_i = (_i + 1) % mini(lista.size(), Biisit.SONGS.size())
	_soita()


func lopeta() -> void:
	_paalla = false
	_p.stop()


func seuraava() -> void:
	if not _paalla or lista.is_empty():
		return
	_i = (_i + 1) % lista.size()
	_soita()


func nimi() -> String:
	return lista[_i][1] if _i >= 0 and _i < lista.size() else ""


func soi() -> bool:
	return _p != null and _p.playing and not _p.stream_paused


## Soivan biisin tahti tanssijoille (kaarmetanssi.gd): Vector2(iskua minuutissa, iskut biisin ensimmäisestä iskusta), tai
## Vector2.ZERO, kun mikään ei soi tai biisin tahtia ei tiedetä (oulujarvibiisit.gd "bpm", "isku").
func tahti() -> Vector2:
	if not soi() or _i < 0 or _i >= lista.size():
		return Vector2.ZERO
	var tiedosto: String = lista[_i][0]
	for sg: Dictionary in Biisit.SONGS:
		if sg.file == tiedosto and sg.has("bpm"):
			var paikka := _p.get_playback_position() + AudioServer.get_time_since_last_mix() - AudioServer.get_output_latency()
			return Vector2(float(sg.bpm), (paikka - float(sg.get("isku", 0.0))) * float(sg.bpm) / 60.0)
	return Vector2.ZERO


func _soita() -> void:
	var st: AudioStream = load(lista[_i][0]).duplicate()  # sama tiedosto voi olla muualla silmukkana
	if st is AudioStreamMP3 or st is AudioStreamOggVorbis:
		st.loop = false
	_p.stream = st
	_p.play()


func _process(_delta: float) -> void:
	if _paalla:
		var muu: bool = Sfx.music_pos() >= 0.0
		if _p.stream_paused != muu:
			_p.stream_paused = muu
