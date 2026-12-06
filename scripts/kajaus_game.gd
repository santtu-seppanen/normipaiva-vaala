extends Node3D
## Radio Kajaus: aamun toivekonsertti (#109 idea 4). Pelaaja on DJ:nä Radio Kajauksen studiossa: kuuntelijat soittavat,
## toivottu levy etsitään levykortistosta, mikki avataan, kun soiva kappale loppuu, terveiset luetaan ja seuraava levy
## lähtee soimaan ilman hiljaisuutta. Yksi soittajista toivoo ulkomaista teknoa, mutta pomon sääntö on "kotimaista
## soitetaan" (kortti EI LÖYDY). Oma 3D-lavastus (CLAUDE.md malli 2): studion sisäkuvaa ei löytynyt, joten studio on
## 90-luvun paikallisradion yleiskuva (V-rivi docs/avoimet-viat.md).
##
## Esikuva: Radio Kajauksen perusti kajaanilainen liikemies Pekka Turpeinen 1989; asema soitti etenkin kotimaista
## musiikkia (Yle 19.8.2016). Talo Kauppakatu 21 (Raatihuoneentorin laita), räystään alla RADIO KAJAUS (Commons 2009).
## Keksittyä: studio, soittajat, terveiset, pomon sääntö (Turpeisen Lordi-kommentin pohjalta) ja aikataulu.
##
## Kulku: aamun avauskappale soi (deck 0). Puhelin soi (E vastaa, ANSWER_S aikaa) -> soittaja kertoo toiveen ja
## terveiset -> kortisto (vasen / oikea selaa, E valitsee) -> levy toiselle soittimelle. Kun soiva kappale on loppumassa
## (viimeiset CUE_WIN s, palkki keltainen), E avaa mikin: musiikki hiljenee, terveiset luetaan (READ_S), ja E käynnistää
## seuraavan levyn. Kappaleen loputtua ilman mikkiä tai uutta levyä on hiljaisuutta (_dead). Viisi toivetta (ROUNDS),
## sitten lopetusjuonto. Laulut ovat pelin vapaat iskelmät ja tanssibiisit (iskelmat.gd); kappale soi tiivistettynä SONG_S s.
##
## Akselit: studion lattian keskipiste origossa, -Z = pöytä (takaseinä), +X = levyhylly, -X = ikkuna torille.
## finished(score, quit, info): score 0–1, info {"right", "wrong", "missed", "techno", "dead", "rounds"}.

signal finished(score: float, quit: bool, info: Dictionary)

const B := preload("res://scripts/build.gd")
const Looks := preload("res://scripts/looks.gd")
const Pose := preload("res://scripts/pose.gd")
const MG := preload("res://scripts/mg_draw.gd")
const Iskelmat := preload("res://scripts/iskelmat.gd")
const Headphones := preload("res://scripts/headphones.gd")
const HintBar := preload("res://scripts/hint_bar.gd")

const ROUNDS := 5
const SONG_S := 24.0  # yksi kappale tiivistettynä (oikea 3 min)
const CUE_WIN := 6.0  # mikin voi avata kappaleen viimeisinä sekunteina
const ANSWER_S := 9.0  # puhelin soi näin kauan
const CALL_S := 5.0  # soittajan puhe ennen kortistoa
const READ_S := 4.5  # terveisten lukuaika
const ROOM_W := 5.0
const ROOM_D := 4.2
const ROOM_H := 2.7
const DESK_Z := -1.75  # pöydän keskilinja
const DESK_H := 0.75
const SEAT_H := 0.48
const CHAIR := Vector3(0.1, 0, -0.85)
const DECK_X := [-1.45, -0.85]  # levysoittimet pöydällä
const EI_LOYDY := "EI LÖYDY"
const CALLERS := [
	["Raija", "Paltaniemeltä", "Terveiset Ristijärvelle Eskolle, joka täyttää tänään viisikymmentä!"],
	["Arvo", "Vuolijoelta", "Terveiset mummolle Otanmäkeen. Kahvit on keitetty."],
	["Sirpa", "Sotkamosta", "Terveiset Kajaanin paperitehtaan aamuvuorolle, jaksakaa!"],
	["Pena", "Lehtikankaalta", "Terveiset Hoikankankaan alokkaille. Kohta pääsee lomille!"],
	["Tuula", "Teppanasta", "Terveiset Hokin pojille, illalla voitetaan!"],
	["Eino", "Paltamosta", "Terveiset kaikille, jotka on jo heränneet, ja muillekin."],
	["Marjatta", "Kuluntalahdesta", "Terveiset Marttojen leipojille, pullat oli hyviä."],
]
const MISSING := [
	{"title": "Rosvo-Roope", "artist": "Tapio Rautavaara"},
	{"title": "Ruusuja hopeamaljassa", "artist": "Eino Grön"},
]
const POMO := "Pomo puhelimessa: \"Jos teknoa soi meidän radiossa, niin se on lähtö. Kotimaista soitetaan!\""
const BG := Color(0.08, 0.07, 0.06, 0.82)
const PAPER := Color(0.98, 0.94, 0.82, 0.96)
const INK := Color(0.2, 0.14, 0.08)

var drunk := 0.0
var seed_i := 0
var bot := false  # testi: syöte press()/browse()-kutsuilla ja aika advance()-kutsuilla
var start_min := 8.0 * 60.0  # pelin kello alussa (studiokello)

var _songs: Array = []  # kotimaiset {"title", "artist", "path"}
var _foreign: Array = []  # ulkomaiset (kuulokkeiden biisit)
var _cards: Array = []  # kortisto: EI LÖYDY + kotimaiset + ulkomaiset, aakkosjärjestyksessä esittäjän mukaan
var _requests: Array = []  # {"kind": "song"/"techno"/"missing", "want": {...}, "caller": [...]}
var _round := 0  # seuraava toive (0..ROUNDS)
var _st := "soi"  # soi | juonto | loppu
var _deck := 0  # soiva soitin
var _playing: Dictionary = {}  # soiva kappale
var _cued: Dictionary = {}  # seuraava kappale {"song", "req", "ok"} (tyhjä = ei mitään)
var _song_t := 0.0
var _ring_at := 4.0
var _ring_t := -1.0  # >= 0: puhelin soi
var _call_t := -1.0  # >= 0: puhelu käynnissä
var _card_open := false
var _card_i := 0
var _mic := false
var _read_t := 0.0
var _read_text := ""
var _dead := 0.0
var _pomo_pending := false
var _t := 0.0
var _right := 0
var _wrong := 0
var _missed := 0
var _techno := 0
var _say := ""
var _say_t := 0.0
var _ended := false
var _press := false
var _browse := 0
var _end_t := -1.0

var _cam: Camera3D
var _prev_cam: Camera3D
var _hud: CanvasLayer
var _hud_c: Control
var _keys: Control
var _music: AudioStreamPlayer
var _ring: AudioStreamPlayer
var _dj: Node3D
var _discs: Array = []  # levyt soittimilla (Node3D)
var _arms: Array = []  # äänivarret
var _faders: Array = []  # mikserin kanavaliukujen nupit
var _needles: Array = []  # VU-mittarien neulat
var _onair_on: Node3D
var _onair_off: Node3D
var _phone_lamp: MeshInstance3D
var _handset: Node3D
var _sec_hand: Node3D
var _min_hand: Node3D
var _hour_hand: Node3D
var _cd_lamp: MeshInstance3D
var _held: Node3D  # luuri DJ:n kädessä puhelun aikana
var _cord: MeshInstance3D
var _on_phone := false
var _lamp_on := B.unshaded(Color(1.0, 0.2, 0.15))
var _lamp_off := B.unshaded(Color(0.3, 0.05, 0.05))


func _ready() -> void:
	add_to_group("esc_lopettaa")
	seed(seed_i if seed_i != 0 else int(Time.get_ticks_usec()))
	_load_songs()
	_make_requests()
	_build_room()
	_build_desk()
	_build_shelf()
	_build_dj()
	_prev_cam = get_viewport().get_camera_3d()
	_cam = Camera3D.new()
	_cam.fov = 55.0
	add_child(_cam)
	_cam.current = true
	_frame_cam()
	_build_hud()
	_music = AudioStreamPlayer.new()
	_music.bus = "Music"
	add_child(_music)
	_ring = AudioStreamPlayer.new()
	_ring.bus = "SFX"
	_ring.stream = _ring_stream()
	_ring.volume_db = -10.0
	add_child(_ring)
	# Aamun avaus: tunnari tai ensimmäinen iskelmä soi jo, kun pelaaja istuu alas.
	_start_song({"song": _songs[0], "req": {}, "ok": true})
	_tell("Aamun toivekonsertti alkaa. Puhelin soi pian: vastaa, etsi levy kortistosta ja juonna terveiset ennen kuin kappale loppuu.", 6.0)


# --- Kappaleet ja toiveet --------------------------------------------------------------------------------------------

func _load_songs() -> void:
	for sg: Dictionary in Iskelmat.tunnari() + Iskelmat.available() + Iskelmat.saapasjalat():
		_songs.append({"title": sg.title, "artist": sg.artist, "path": sg.path, "foreign": false})
	for k: String in Headphones.TITLES:
		if k == Headphones.TUNNARI_90S:
			continue
		for ext in ["mp3", "ogg"]:
			var p := "res://assets/music/kuulokkeet/%s.%s" % [k, ext]
			if ResourceLoader.exists(p):
				var parts: PackedStringArray = str(Headphones.TITLES[k]).split(" – ")
				_foreign.append({"title": parts[0], "artist": parts[1] if parts.size() > 1 else "", "path": p, "foreign": true})
	if _songs.is_empty():  # ilman musiikkitiedostoja (testi ilman assetteja): nimet ilman ääntä
		for sg: Dictionary in Iskelmat.SONGS:
			_songs.append({"title": sg.title, "artist": sg.artist, "path": "", "foreign": false})
	var all: Array = _songs + _foreign.slice(0, 3)
	all.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return str(a.artist) + str(a.title) < str(b.artist) + str(b.title))
	_cards = [{"title": EI_LOYDY, "artist": "soitetaan jotain samantapaista kotimaista", "path": "", "foreign": false}] + all


## Viisi toivetta: kolme kotimaista kortistosta, yksi ulkomainen tekno ja yksi kappale, jota kortistossa ei ole.
func _make_requests() -> void:
	var pool: Array = _songs.slice(1)
	pool.shuffle()
	var callers: Array = CALLERS.duplicate()
	callers.shuffle()
	var kinds := ["song", "song", "techno", "song", "missing"]
	if _foreign.is_empty():
		kinds[2] = "song"
	for i in ROUNDS:
		var r := {"kind": kinds[i], "caller": callers[i]}
		match kinds[i]:
			"song":
				r.want = pool[i % pool.size()]
			"techno":
				r.want = _foreign[randi() % mini(3, _foreign.size())]
			"missing":
				r.want = MISSING[randi() % MISSING.size()]
		_requests.append(r)


## Oikea kortti toiveelle: sama kappale tai EI LÖYDY (tekno ja puuttuva).
func right_card(r: Dictionary) -> int:
	if r.kind != "song":
		return 0
	for i in _cards.size():
		if _cards[i].title == r.want.title and _cards[i].artist == r.want.artist:
			return i
	return 0


func _request_text(r: Dictionary) -> String:
	var c: Array = r.caller
	var w: Dictionary = r.want
	var ask := "%s: %s" % [w.artist, w.title]
	if r.kind == "techno":
		ask = "sitä teknoa, %s, \"%s\". Poika kuunteli sitä Oulussa" % [w.artist, w.title]
	return "Puhelimessa %s %s: \"Huomenta! Toivoisin %s. %s\"" % [c[0], c[1], ask, c[2]]


# --- Syöte (myös testi) ----------------------------------------------------------------------------------------------

func press() -> void:
	_press = true


func browse(d: int) -> void:
	_browse = d


func state() -> String:
	if _st == "loppu":
		return "loppu"
	if _card_open:
		return "kortisto"
	if _call_t >= 0.0:
		return "puhelu"
	if _ring_t >= 0.0:
		return "soi_puhelin"
	return _st


func song_left() -> float:
	return SONG_S - _song_t


func cued() -> Dictionary:
	return _cued


func score() -> float:
	return clampf((float(_right) - float(_techno) * 0.5) / float(ROUNDS) - _dead * 0.02, 0.0, 1.0)


func info() -> Dictionary:
	return {"right": _right, "wrong": _wrong, "missed": _missed, "techno": _techno, "dead": _dead, "rounds": _round}


# --- Kulku -----------------------------------------------------------------------------------------------------------

func _process(delta: float) -> void:
	if _ended or bot:
		return  # testi (bot) kuljettaa aikaa itse advance()-kutsuilla: hidas ohjelmistopiirto ei venytä lähetystä
	var step := 0
	if Input.is_action_just_pressed("left"):
		step = -1
	elif Input.is_action_just_pressed("right"):
		step = 1
	if Input.is_action_just_pressed("mount") or Input.is_key_pressed(KEY_ESCAPE):
		_end(true)
		return
	_step(minf(delta, 0.25), Input.is_action_just_pressed("interact"), step)


## Testin aika-askel: press()/browse()-syöte tähän askeleeseen.
func advance(dt: float) -> void:
	var just := _press
	var step := _browse
	_press = false
	_browse = 0
	_step(dt, just, step)


func _step(delta: float, just: bool, step: int) -> void:
	_t += delta
	_say_t -= delta
	_tick(delta, just, step)
	_animate(delta)
	_hud_c.queue_redraw()


func _tick(delta: float, just: bool, step: int) -> void:
	if _st == "loppu":
		if _end_t >= 0.0 and _t - _end_t > 3.5 and not bot:
			_end(false)
		return
	# Kappaleen kulku: loputtua hiljaisuus kasvaa, kunnes uusi levy lähtee tai mikki on auki.
	if not _playing.is_empty():
		_song_t += delta
		if _song_t >= SONG_S:
			_music.stop()
			_playing = {}
	if _playing.is_empty() and not _mic:
		_dead += delta
	# Puhelin: soi kesken kappaleen, jos toiveita on jäljellä eikä seuraava levy ole jo valittu.
	if _ring_t < 0.0 and _call_t < 0.0 and not _card_open and _cued.is_empty() and _st == "soi" and not _playing.is_empty() \
			and _song_t >= _ring_at:
		if _pomo_pending:
			_pomo_pending = false
			_tell(POMO, 5.5)
			Sfx.play("alert", -10.0)
			_ring_at = _song_t + 2.0
		elif _round < ROUNDS:
			_ring_t = 0.0
			_ring.play()
	if _ring_t >= 0.0:
		_ring_t += delta
		if just:
			just = false
			_ring_t = -1.0
			_ring.stop()
			Sfx.play("pickup", -8.0, 0.8)
			_call_t = 0.0
			_tell(_request_text(_requests[_round]), CALL_S + 4.0)
		elif _ring_t > ANSWER_S:
			# Soittaja luovutti: DJ laittaa oman suosikin, terveiset jäävät lukematta.
			_ring_t = -1.0
			_ring.stop()
			_missed += 1
			var own: Dictionary = _songs[randi() % _songs.size()]
			_cue({"song": own, "req": _requests[_round], "ok": false, "missed": true})
			_round += 1
			_tell("Puhelin lakkasi soimasta. Laitat soittimelle oman suosikin: %s, %s." % [own.artist, own.title], 3.5)
	if _call_t >= 0.0:
		_call_t += delta
		if _call_t >= CALL_S or just:
			just = false
			_call_t = -1.0
			_card_open = true
			_card_i = 0
			Sfx.play("cloth", -10.0, 1.3)
	if _card_open:
		if step != 0:
			_card_i = wrapi(_card_i + step, 0, _cards.size())
			Sfx.play("step_wood", -16.0, 1.8)
		if just:
			just = false
			_card_open = false
			_choose(_card_i)
		return
	# Mikki ja seuraava levy.
	if _st == "soi" and just:
		if _cued.is_empty() and _round < ROUNDS:
			_tell("Seuraava levy puuttuu vielä. Odota puhelua.", 2.5)
		elif _playing.is_empty() or song_left() <= CUE_WIN:
			_open_mic()
		else:
			_tell("Kappale soi vielä. Avaa mikki, kun palkki muuttuu keltaiseksi.", 2.2)
	elif _st == "juonto":
		_read_t += delta
		if _read_t >= READ_S and just:
			if _cued.is_empty():
				_finish()
			else:
				_mic = false
				_dj_anim("Sitting_Idle")
				_start_song(_cued)
				_cued = {}
				_st = "soi"


func _open_mic() -> void:
	_mic = true
	_st = "juonto"
	_read_t = 0.0
	Sfx.play("pickup", -12.0, 1.6)
	_dj_anim("Sitting_Talking")
	if _cued.is_empty():
		_read_text = "Radio Kajaus, kello on %s. Kiitos kaikille soittajille, toivekonsertti jatkuu taas huomenna!" % _clock_text()
	elif _cued.get("missed", false):
		_read_text = "Seuraavaksi toimittajan oma valinta: %s, %s." % [_cued.song.artist, _cued.song.title]
	else:
		var r: Dictionary = _cued.req
		_read_text = "%s %s toivoi tätä. %s Ja nyt: %s, %s." % [r.caller[0], r.caller[1], str(r.caller[2]).trim_suffix("!").trim_suffix("."),
			_cued.song.artist, _cued.song.title]
	if _music.playing:
		_music.volume_db = -18.0  # musiikki hiljaa juonnon alle


## Kortti valittu: levy toiselle soittimelle. Tekno soitettuna -> pomo soittaa seuraavan kappaleen aikana.
func _choose(i: int) -> void:
	var r: Dictionary = _requests[_round]
	var c: Dictionary = _cards[i]
	var ok := i == right_card(r)
	var song := c
	if c.title == EI_LOYDY:
		song = _songs[randi() % _songs.size()]
		_tell("\"%s ei löydy levyhyllystä, mutta tässä jotain samantapaista.\" Valitset: %s, %s." % [r.want.title, song.artist, song.title] if ok \
			else "Toive löytyi kortistosta, mutta laitoit jotain muuta: %s, %s." % [song.artist, song.title], 3.5)
	elif c.foreign:
		_techno += 1
		_pomo_pending = true
		_tell("Ulkomaista teknoa Radio Kajaukseen? Pomo kuuntelee aina aamulähetyksen...", 3.5)
	elif ok:
		_tell("Levy löytyi: %s, %s. Se odottaa soittimella %d." % [c.artist, c.title, 2 - _deck], 3.0)
	else:
		_tell("Soittimelle meni %s, %s. Toivottiin %s." % [c.artist, c.title, r.want.title], 3.5)
	if ok:
		_right += 1
	else:
		_wrong += 1
	_cue({"song": song, "req": r, "ok": ok})
	_round += 1
	Sfx.play("cloth", -8.0, 1.0)


func _cue(c: Dictionary) -> void:
	_cued = c
	var d: Node3D = _discs[1 - _deck]
	d.visible = true
	(d.get_meta("label") as MeshInstance3D).material_override = B.mat(Color.from_hsv(fposmod(str(c.song.title).hash() * 0.0001, 1.0), 0.6, 0.85))


func _start_song(c: Dictionary) -> void:
	_deck = 1 - _deck if not _playing.is_empty() or _t > 0.0 else 0
	_playing = c.song
	_song_t = 0.0
	_ring_at = randf_range(3.0, 7.0)
	_music.stop()
	_music.volume_db = -6.0
	var p: String = c.song.get("path", "")
	if p != "" and ResourceLoader.exists(p):
		_music.stream = load(p)
		_music.play(8.0)  # kappaleen alun hiljaisuus ja intro ohi
	for i in 2:
		(_discs[i] as Node3D).visible = i == _deck
	Sfx.play("pickup", -14.0, 0.7)


func _finish() -> void:
	_st = "loppu"
	_mic = false
	_end_t = _t
	_music.stop()
	_dj_anim("Sitting_Idle")
	var s := score()
	var grade := "Kuuntelijat soittavat kiitoksia!" if s >= 0.8 else ("Ihan kelpo aamu." if s >= 0.5 else "Pomo: \"Huomenna aamuvuoroon joku muu.\"")
	_tell("Toivekonsertti ohi: %d / %d toivetta oikein, hiljaisuutta %d s. %s" % [_right, ROUNDS, roundi(_dead), grade], 99.0)
	Sfx.play("win_small" if s >= 0.8 else "lose", -6.0)


func _end(quit: bool) -> void:
	if _ended:
		return
	_ended = true
	_music.stop()
	_ring.stop()
	if is_instance_valid(_prev_cam):
		_prev_cam.current = true
	finished.emit(score(), quit and _st != "loppu", info())
	queue_free()


func _tell(t: String, secs: float) -> void:
	_say = t
	_say_t = secs


func _clock_text() -> String:
	var m := start_min + _t / 3.0  # studiokello: lähetys (n. 3 min) on tiivistetty tunti
	return "%d.%02d" % [int(m / 60.0) % 24, int(m) % 60]


func _dj_anim(a: String) -> void:
	if _dj != null:
		_dj.play(a, 0.3)


## Puhelimen soittoääni (kaksi lyhyttä pirinää ja tauko), tehty koodissa.
func _ring_stream() -> AudioStreamWAV:
	var rate := 22050
	var n := rate * 3
	var data := PackedByteArray()
	data.resize(n * 2)
	for i in n:
		var t := float(i) / rate
		var on := (t < 0.4) or (t > 0.6 and t < 1.0)
		var v := 0.0
		if on:
			v = (sin(TAU * 440.0 * t) + sin(TAU * 480.0 * t)) * 0.25 * (1.0 if fmod(t * 25.0, 1.0) < 0.5 else 0.6)
		data.encode_s16(i * 2, int(clampf(v, -1.0, 1.0) * 30000.0))
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = rate
	w.data = data
	w.loop_mode = AudioStreamWAV.LOOP_FORWARD
	w.loop_end = n
	return w


# --- Studio ----------------------------------------------------------------------------------------------------------

func _build_room() -> void:
	var hw := ROOM_W / 2.0
	var hd := ROOM_D / 2.0
	B.mesh(self, B.boxm(Vector3(ROOM_W, 0.05, ROOM_D)), Vector3(0, -0.025, 0), Color(0.33, 0.3, 0.36))  # harmaa kokolattiamatto
	B.mesh(self, B.boxm(Vector3(ROOM_W, 0.05, ROOM_D)), Vector3(0, ROOM_H + 0.025, 0), Color(0.86, 0.86, 0.84))
	var wall := Color(0.62, 0.6, 0.56)
	B.mesh(self, B.boxm(Vector3(ROOM_W, ROOM_H, 0.1)), Vector3(0, ROOM_H / 2.0, -hd - 0.05), wall)
	B.mesh(self, B.boxm(Vector3(ROOM_W, ROOM_H, 0.1)), Vector3(0, ROOM_H / 2.0, hd + 0.05), wall)
	B.mesh(self, B.boxm(Vector3(0.1, ROOM_H, ROOM_D)), Vector3(hw + 0.05, ROOM_H / 2.0, 0), wall)
	# Vasen seinä: nauhaikkuna torille (talon 2. kerroksen tumma ikkunavyö), alla ja yllä seinää.
	B.mesh(self, B.boxm(Vector3(0.1, 1.0, ROOM_D)), Vector3(-hw - 0.05, 0.5, 0), wall)
	B.mesh(self, B.boxm(Vector3(0.1, 0.5, ROOM_D)), Vector3(-hw - 0.05, ROOM_H - 0.25, 0), wall)
	var sky := MeshInstance3D.new()
	sky.mesh = B.boxm(Vector3(0.02, 1.2, ROOM_D))
	sky.position = Vector3(-hw - 0.3, 1.6, 0)
	sky.material_override = B.unshaded(Color(0.78, 0.86, 0.95))
	add_child(sky)
	for k in 5:  # tummat puitteet
		B.mesh(self, B.boxm(Vector3(0.08, 1.2, 0.06)), Vector3(-hw - 0.05, 1.6, -hd + k * ROOM_D / 4.0), Color(0.2, 0.18, 0.16))
	B.mesh(self, B.boxm(Vector3(0.3, 0.04, ROOM_D)), Vector3(-hw + 0.1, 1.0, 0), Color(0.75, 0.73, 0.7))  # ikkunalauta
	# Torin talot ikkunan takana (matala siluetti).
	for k in 4:
		var hh := 0.4 + k % 2 * 0.25
		var ff := MeshInstance3D.new()
		ff.mesh = B.boxm(Vector3(0.02, hh, 0.9))
		ff.position = Vector3(-hw - 0.28, 1.0 + hh / 2.0, -1.5 + k)
		ff.material_override = B.unshaded([Color(0.93, 0.9, 0.84), Color(0.7, 0.55, 0.45), Color(0.85, 0.83, 0.75), Color(0.6, 0.62, 0.6)][k])
		add_child(ff)
	# Akustiikkalevyt: tummat paneelit ja niissä pystyurat (takaseinä ja oikea seinä).
	for side: int in [0, 1]:
		for k in 4:
			var pc := Vector3(-1.8 + k * 1.2, 1.75, -hd + 0.03) if side == 0 else Vector3(hw - 0.03, 1.75, -1.4 + k * 0.95)
			if side == 1 and k == 3:
				continue
			var pw := Vector3(1.0, 1.1, 0.05) if side == 0 else Vector3(0.05, 1.1, 0.8)
			if side == 0 and (k == 1 or k == 2):
				continue  # keskellä kello ja ON AIR
			B.mesh(self, B.boxm(pw), pc, Color(0.22, 0.24, 0.3))
			for r in 5:
				var off := (r - 2) * 0.18
				var rp := pc + (Vector3(off, 0, 0.03) if side == 0 else Vector3(-0.03, 0, off))
				B.mesh(self, B.boxm(Vector3(0.05, 1.0, 0.03) if side == 0 else Vector3(0.03, 1.0, 0.05)), rp, Color(0.17, 0.18, 0.23))
	# Loisteputket katossa.
	for x in [-1.2, 1.2]:
		var tube := MeshInstance3D.new()
		tube.mesh = B.boxm(Vector3(1.3, 0.05, 0.18))
		tube.position = Vector3(x, ROOM_H - 0.04, -0.4)
		tube.material_override = B.unshaded(Color(1.0, 0.99, 0.94))
		add_child(tube)
	var lamp := OmniLight3D.new()
	lamp.position = Vector3(0, ROOM_H - 0.4, -0.6)
	lamp.omni_range = 6.0
	lamp.light_energy = 1.4
	lamp.light_color = Color(1.0, 0.97, 0.9)
	lamp.shadow_enabled = true
	add_child(lamp)
	var fill := OmniLight3D.new()
	fill.position = Vector3(-1.5, 1.8, 1.2)
	fill.omni_range = 5.0
	fill.light_energy = 0.6
	fill.light_color = Color(0.85, 0.9, 1.0)
	add_child(fill)
	var we := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.1, 0.1, 0.12)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.55, 0.55, 0.6)
	env.ambient_light_energy = 0.6
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	we.environment = env
	add_child(we)
	# Takaseinällä studiokello ja ON AIR -valo; ovessa juliste (keskellä takaseinää pöydän yllä).
	var clock := Node3D.new()
	clock.position = Vector3(-0.6, 2.05, -hd + 0.02)
	add_child(clock)
	B.mesh(clock, B.cyl(0.22, 0.22, 0.04, 32), Vector3.ZERO, Color(0.12, 0.12, 0.13), Vector3(90, 0, 0))
	B.mesh(clock, B.cyl(0.2, 0.2, 0.045, 32), Vector3(0, 0, 0.003), Color(0.96, 0.96, 0.94), Vector3(90, 0, 0))
	for k in 12:
		var a := TAU * k / 12.0
		B.mesh(clock, B.boxm(Vector3(0.012, 0.035 if k % 3 == 0 else 0.02, 0.01)), Vector3(sin(a) * 0.17, cos(a) * 0.17, 0.03), Color(0.1, 0.1, 0.1),
			Vector3(0, 0, -rad_to_deg(a)))
	_hour_hand = _hand(clock, 0.1, 0.016, Color(0.1, 0.1, 0.1))
	_min_hand = _hand(clock, 0.15, 0.011, Color(0.1, 0.1, 0.1))
	_sec_hand = _hand(clock, 0.17, 0.005, Color(0.85, 0.1, 0.08))
	_onair_off = B.sign_plate(self, "ON AIR", Color(0.25, 0.08, 0.08), Color(0.45, 0.25, 0.25), 0.2, 70, Color(0.15, 0.15, 0.16))
	_onair_off.position = Vector3(0.35, 2.1, -hd + 0.03)
	_onair_on = B.sign_plate(self, "ON AIR", Color(0.95, 0.08, 0.06), Color(1.0, 0.95, 0.9), 0.2, 70, Color(0.15, 0.15, 0.16))
	_onair_on.position = _onair_off.position + Vector3(0, 0, 0.005)
	_onair_on.visible = false
	var glow := OmniLight3D.new()
	glow.omni_range = 1.4
	glow.light_color = Color(1.0, 0.2, 0.15)
	glow.light_energy = 1.2
	glow.position = Vector3(0, 0, 0.3)
	_onair_on.add_child(glow)
	# Oikealla seinällä pomon lappu ja aseman juliste.
	var note := B.sign_plate(self, "KOTIMAISTA\nSOITETAAN!\n-Pomo", Color(1.0, 0.95, 0.55), Color(0.15, 0.12, 0.3), 0.12, 34, Color(0.95, 0.9, 0.5))
	note.position = Vector3(hw - 0.02, 1.45, 1.05)
	note.rotation.y = -PI / 2.0
	note.rotation.z = deg_to_rad(4.0)
	var post := B.sign_plate(self, "RADIO KAJAUS\nKAINUUN ÄÄNI", Color(0.12, 0.3, 0.65), Color(1, 1, 1), 0.2, 60, Color(0.95, 0.85, 0.2))
	post.position = Vector3(hw - 0.02, 1.9, 1.5)
	post.rotation.y = -PI / 2.0
	# Ovi selän takana.
	B.mesh(self, B.boxm(Vector3(0.95, 2.05, 0.06)), Vector3(1.4, 1.025, hd - 0.02), Color(0.5, 0.36, 0.22))
	B.mesh(self, B.sphere(0.035, 8), Vector3(1.05, 1.0, hd - 0.08), Color(0.8, 0.78, 0.7))


func _hand(clock: Node3D, ln: float, w: float, col: Color) -> Node3D:
	var p := Node3D.new()
	p.position = Vector3(0, 0, 0.035)
	clock.add_child(p)
	B.mesh(p, B.boxm(Vector3(w, ln, 0.006)), Vector3(0, ln / 2.0 - 0.02, 0), col)
	return p


func _build_desk() -> void:
	var wood := Color(0.42, 0.3, 0.2)
	var top := Color(0.24, 0.24, 0.26)
	# Pöytälevy (laminaatti, puinen reunalista) ja päätyjalat; edessä ei paneelia, jotta polvet mahtuvat.
	B.mesh(self, B.boxm(Vector3(3.8, 0.04, 0.75)), Vector3(0, DESK_H - 0.02, DESK_Z), top)
	B.mesh(self, B.boxm(Vector3(3.8, 0.05, 0.04)), Vector3(0, DESK_H - 0.03, DESK_Z + 0.39), wood)
	for x in [-1.85, 1.85]:
		B.mesh(self, B.boxm(Vector3(0.05, DESK_H - 0.04, 0.7)), Vector3(x, (DESK_H - 0.04) / 2.0, DESK_Z), wood)
	B.mesh(self, B.boxm(Vector3(3.7, 0.5, 0.03)), Vector3(0, 0.45, DESK_Z - 0.35), wood)  # takapaneeli
	# Levysoittimet: harmaa runko, alumiinilautanen, levy, äänivarsi.
	for i in 2:
		var tt := Node3D.new()
		tt.position = Vector3(DECK_X[i], DESK_H, DESK_Z + 0.05)
		add_child(tt)
		B.mesh(tt, B.boxm(Vector3(0.45, 0.1, 0.36)), Vector3(0, 0.05, 0), Color(0.2, 0.2, 0.21))
		B.mesh(tt, B.boxm(Vector3(0.45, 0.01, 0.36)), Vector3(0, 0.103, 0), Color(0.32, 0.32, 0.34))
		B.mesh(tt, B.cyl(0.155, 0.155, 0.018, 40), Vector3(-0.05, 0.115, 0), Color(0.72, 0.72, 0.74))
		var disc := Node3D.new()
		disc.position = Vector3(-0.05, 0.127, 0)
		tt.add_child(disc)
		B.mesh(disc, B.cyl(0.15, 0.15, 0.005, 40), Vector3.ZERO, Color(0.05, 0.05, 0.06))
		for rr in [0.13, 0.11, 0.09]:  # urat
			B.mesh(disc, B.cyl(rr, rr, 0.0052, 40), Vector3.ZERO, Color(0.09, 0.09, 0.1))
			B.mesh(disc, B.cyl(rr - 0.004, rr - 0.004, 0.0054, 40), Vector3.ZERO, Color(0.05, 0.05, 0.06))
		var lab := B.mesh(disc, B.cyl(0.045, 0.045, 0.006, 24), Vector3.ZERO, Color(0.85, 0.2, 0.15))
		B.mesh(disc, B.boxm(Vector3(0.03, 0.007, 0.006)), Vector3(0.02, 0, 0), Color(0.95, 0.95, 0.9))  # etiketin teksti näkyy pyörivänä
		disc.set_meta("label", lab)
		disc.visible = i == 0
		_discs.append(disc)
		var arm := Node3D.new()
		arm.position = Vector3(0.16, 0.13, -0.12)
		tt.add_child(arm)
		B.mesh(arm, B.cyl(0.02, 0.02, 0.03, 12), Vector3.ZERO, Color(0.6, 0.6, 0.62))
		B.tube(arm, Vector3(0, 0.02, 0), Vector3(-0.05, 0.02, 0.2), 0.005, Color(0.75, 0.75, 0.78))
		B.mesh(arm, B.boxm(Vector3(0.02, 0.012, 0.035)), Vector3(-0.05, 0.015, 0.21), Color(0.15, 0.15, 0.15))
		_arms.append(arm)
		for b in 2:  # käynnistysnapit
			B.mesh(tt, B.cyl(0.015, 0.015, 0.01, 10), Vector3(-0.18 + b * 0.04, 0.108, 0.14), Color(0.8, 0.8, 0.8) if b == 0 else Color(0.2, 0.7, 0.3))
	# Mikseri: kalteva paneeli, kuusi kanavaa (nupit ja liu'ut), kaksi VU-mittaria.
	var mix := Node3D.new()
	mix.position = Vector3(-0.1, DESK_H, DESK_Z + 0.05)
	add_child(mix)
	B.mesh(mix, B.boxm(Vector3(0.8, 0.08, 0.5)), Vector3(0, 0.04, 0), Color(0.3, 0.3, 0.32))
	var panel := Node3D.new()
	panel.position = Vector3(0, 0.085, 0)
	panel.rotation.x = deg_to_rad(8.0)
	mix.add_child(panel)
	B.mesh(panel, B.boxm(Vector3(0.78, 0.01, 0.48)), Vector3.ZERO, Color(0.55, 0.56, 0.58))
	var knob_cols := [Color(0.85, 0.15, 0.12), Color(0.2, 0.45, 0.8), Color(0.95, 0.8, 0.2), Color(0.25, 0.25, 0.25)]
	for ch in 6:
		var x := -0.3 + ch * 0.12
		for k in 4:
			B.mesh(panel, B.cyl(0.013, 0.015, 0.02, 12), Vector3(x, 0.012, -0.2 + k * 0.05), knob_cols[k])
		B.mesh(panel, B.boxm(Vector3(0.008, 0.004, 0.16)), Vector3(x, 0.007, 0.13), Color(0.08, 0.08, 0.08))  # liukurako
		var cap := B.mesh(panel, B.boxm(Vector3(0.03, 0.02, 0.02)), Vector3(x, 0.017, 0.18), Color(0.92, 0.92, 0.92) if ch < 2 else Color(0.2, 0.2, 0.2))
		_faders.append(cap)
		B.mesh(panel, B.boxm(Vector3(0.05, 0.004, 0.018)), Vector3(x, 0.007, 0.03), Color(0.9, 0.9, 0.85))  # kanavan nimiliuska
	var vu := Node3D.new()
	vu.position = Vector3(0, 0.16, -0.24)
	vu.rotation.x = deg_to_rad(-15.0)
	mix.add_child(vu)
	B.mesh(vu, B.boxm(Vector3(0.36, 0.13, 0.05)), Vector3.ZERO, Color(0.2, 0.2, 0.22))
	for s in 2:
		var face := MeshInstance3D.new()
		face.mesh = B.boxm(Vector3(0.14, 0.09, 0.01))
		face.position = Vector3(-0.085 + s * 0.17, 0, 0.026)
		face.material_override = B.unshaded(Color(0.98, 0.9, 0.62))
		vu.add_child(face)
		B.mesh(vu, B.boxm(Vector3(0.04, 0.008, 0.012)), Vector3(-0.04 + s * 0.17, 0.025, 0.028), Color(0.85, 0.15, 0.1))  # punainen alue
		var nd := Node3D.new()
		nd.position = Vector3(-0.085 + s * 0.17, -0.04, 0.034)
		vu.add_child(nd)
		B.mesh(nd, B.boxm(Vector3(0.003, 0.075, 0.003)), Vector3(0, 0.037, 0), Color(0.08, 0.08, 0.08))
		_needles.append(nd)
	# CD-soitin ja kaksi kasettidekkiä pinossa, oikealla puhelin.
	var rack := Node3D.new()
	rack.position = Vector3(0.95, DESK_H, DESK_Z + 0.02)
	add_child(rack)
	for k in 3:
		var y := 0.045 + k * 0.095
		B.mesh(rack, B.boxm(Vector3(0.44, 0.09, 0.34)), Vector3(0, y, 0), Color(0.13, 0.13, 0.14))
		B.mesh(rack, B.boxm(Vector3(0.44, 0.004, 0.34)), Vector3(0, y + 0.046, 0), Color(0.22, 0.22, 0.24))
		if k < 2:  # kasettiluukku ja kelat
			B.mesh(rack, B.boxm(Vector3(0.16, 0.06, 0.005)), Vector3(-0.08, y, 0.171), Color(0.3, 0.32, 0.35))
			for r in 2:
				B.mesh(rack, B.cyl(0.012, 0.012, 0.004, 10), Vector3(-0.12 + r * 0.08, y, 0.175), Color(0.9, 0.9, 0.9), Vector3(90, 0, 0))
			for b in 4:  # painikerivi
				B.mesh(rack, B.boxm(Vector3(0.022, 0.012, 0.006)), Vector3(0.06 + b * 0.03, y - 0.015, 0.172), Color(0.75, 0.75, 0.75))
		else:  # CD-luukku ja näyttö
			B.mesh(rack, B.boxm(Vector3(0.24, 0.015, 0.005)), Vector3(-0.06, y - 0.01, 0.171), Color(0.25, 0.25, 0.27))
			_cd_lamp = MeshInstance3D.new()
			_cd_lamp.mesh = B.boxm(Vector3(0.09, 0.025, 0.004))
			_cd_lamp.position = Vector3(0.13, y + 0.012, 0.172)
			_cd_lamp.material_override = B.unshaded(Color(0.2, 0.9, 0.6))
			rack.add_child(_cd_lamp)
	var ph := Node3D.new()
	ph.position = Vector3(1.55, DESK_H, DESK_Z + 0.12)
	ph.rotation.y = deg_to_rad(-15.0)
	add_child(ph)
	B.mesh(ph, B.boxm(Vector3(0.2, 0.07, 0.22)), Vector3(0, 0.035, 0), Color(0.75, 0.12, 0.1))
	for k in 12:
		B.mesh(ph, B.boxm(Vector3(0.025, 0.008, 0.02)), Vector3(-0.045 + (k % 3) * 0.045, 0.072, -0.06 + (k / 3) * 0.04), Color(0.95, 0.94, 0.9))
	_handset = Node3D.new()
	_handset.position = Vector3(0, 0.09, 0.0)
	ph.add_child(_handset)
	B.mesh(_handset, B.boxm(Vector3(0.22, 0.035, 0.05)), Vector3.ZERO, Color(0.7, 0.1, 0.08))
	for s in [-1, 1]:
		B.mesh(_handset, B.boxm(Vector3(0.05, 0.03, 0.065)), Vector3(s * 0.085, -0.012, 0), Color(0.7, 0.1, 0.08))
	_phone_lamp = MeshInstance3D.new()
	_phone_lamp.mesh = B.sphere(0.014, 8)
	_phone_lamp.position = Vector3(0.08, 0.075, 0.09)
	_phone_lamp.material_override = B.unshaded(Color(0.3, 0.05, 0.05))
	ph.add_child(_phone_lamp)
	B.tube(self, ph.position + Vector3(-0.1, 0.03, -0.05), ph.position + Vector3(-0.2, -0.0, -0.3), 0.004, Color(0.1, 0.1, 0.1))  # johto
	# Mikrofoni puomissa: jalka pöydän takareunassa, puomi kohti tuolin päätä.
	var base := Vector3(0.55, DESK_H, DESK_Z - 0.28)
	B.mesh(self, B.cyl(0.03, 0.04, 0.05, 12), base + Vector3(0, 0.025, 0), Color(0.15, 0.15, 0.16))
	var joint := base + Vector3(0, 0.45, 0)
	B.tube(self, base + Vector3(0, 0.05, 0), joint, 0.012, Color(0.18, 0.18, 0.19))
	var mic := Vector3(CHAIR.x + 0.12, 1.2, CHAIR.z - 0.42)
	B.tube(self, joint, mic + Vector3(0, 0.08, 0.05), 0.01, Color(0.18, 0.18, 0.19))
	var mh := B.mesh(self, B.cyl(0.03, 0.026, 0.13, 14), mic, Color(0.12, 0.12, 0.13), Vector3(70, 0, 0))
	mh.name = "Mikki"
	B.mesh(self, B.sphere(0.034, 12), mic + Vector3(0, 0.02, 0.06), Color(0.25, 0.25, 0.27))
	# Kuulokkeet pöydällä ja lähetyslista paperina.
	B.mesh(self, B.boxm(Vector3(0.21, 0.003, 0.3)), Vector3(0.45, DESK_H + 0.002, DESK_Z + 0.2), Color(0.97, 0.97, 0.95), Vector3(0, 12, 0))
	for k in 6:
		B.mesh(self, B.boxm(Vector3(0.15, 0.002, 0.006)), Vector3(0.44 + k * 0.004, DESK_H + 0.004, DESK_Z + 0.1 + k * 0.035), Color(0.3, 0.3, 0.35),
			Vector3(0, 12, 0))
	var hp := Vector3(-0.55, DESK_H, DESK_Z + 0.22)
	for s in [-1, 1]:
		B.mesh(self, B.cyl(0.045, 0.045, 0.03, 16), hp + Vector3(s * 0.08, 0.015, 0), Color(0.1, 0.1, 0.1))
	B.tube(self, hp + Vector3(-0.08, 0.03, 0), hp + Vector3(0.08, 0.03, 0), 0.008, Color(0.15, 0.15, 0.15))
	# Kahvikuppi.
	B.mesh(self, B.cyl(0.035, 0.03, 0.08, 14), Vector3(1.3, DESK_H + 0.04, DESK_Z + 0.28), Color(0.95, 0.95, 0.93))
	B.mesh(self, B.cyl(0.031, 0.031, 0.005, 14), Vector3(1.3, DESK_H + 0.075, DESK_Z + 0.28), Color(0.25, 0.15, 0.08))


## Levyhylly oikealla seinällä: LP-selät riveissä ja kasettiteline.
func _build_shelf() -> void:
	var hw := ROOM_W / 2.0
	var sx := hw - 0.2
	var wood := Color(0.5, 0.37, 0.24)
	for k in 4:
		B.mesh(self, B.boxm(Vector3(0.36, 0.025, 1.6)), Vector3(sx, 0.15 + k * 0.38, -0.1), wood)
	for z in [-0.9, 0.7]:
		B.mesh(self, B.boxm(Vector3(0.36, 1.45, 0.025)), Vector3(sx, 0.72, z), wood)
	for k in 3:
		var y0 := 0.165 + k * 0.38
		var z := -0.87
		var i := 0
		while z < 0.66:
			var th := 0.008 + float((i * 7 + k * 3) % 5) * 0.003
			var col := Color.from_hsv(fposmod(float(i * 37 + k * 11) * 0.031, 1.0), 0.45 + float(i % 3) * 0.15, 0.4 + float(i % 4) * 0.13)
			B.mesh(self, B.boxm(Vector3(0.31, 0.31, th)), Vector3(sx, y0 + 0.155, z + th / 2.0), col)
			z += th + 0.001
			i += 1
	# Kasetit ylimmällä hyllyllä vaakarivissä.
	for i in 22:
		B.mesh(self, B.boxm(Vector3(0.11, 0.07, 0.016)), Vector3(sx + 0.05, 1.29 + 0.035, -0.85 + i * 0.065),
			Color.from_hsv(fposmod(i * 0.13, 1.0), 0.3, 0.85))


func _build_dj() -> void:
	# Toimistotuoli: viisihaarainen jalka, kaasujousi, istuin ja selkänoja. Etu = -Z (pöytä).
	var c := CHAIR
	for k in 5:
		var a := TAU * k / 5.0
		B.tube(self, c + Vector3(0, 0.07, 0), c + Vector3(sin(a) * 0.3, 0.05, cos(a) * 0.3), 0.018, Color(0.15, 0.15, 0.16))
		B.mesh(self, B.sphere(0.025, 8), c + Vector3(sin(a) * 0.3, 0.025, cos(a) * 0.3), Color(0.1, 0.1, 0.1))
	B.mesh(self, B.cyl(0.025, 0.025, SEAT_H - 0.12, 10), c + Vector3(0, 0.07 + (SEAT_H - 0.12) / 2.0, 0), Color(0.3, 0.3, 0.32))
	B.mesh(self, B.boxm(Vector3(0.48, 0.07, 0.46)), c + Vector3(0, SEAT_H - 0.035, 0), Color(0.15, 0.2, 0.35))
	B.mesh(self, B.boxm(Vector3(0.44, 0.5, 0.06)), c + Vector3(0, SEAT_H + 0.35, 0.27), Color(0.15, 0.2, 0.35), Vector3(-8, 0, 0))
	B.tube(self, c + Vector3(0, SEAT_H - 0.05, 0.2), c + Vector3(0, SEAT_H + 0.15, 0.27), 0.015, Color(0.3, 0.3, 0.32))
	_dj = Looks.make(self, Looks.player())
	_dj.play("Sitting_Idle", 0.0)
	# Sitting_Idle: lantion verkon alin kohta on HIP_OVER_SEAT-arviota alempana; istutuspistettä nostetaan 2,4 cm
	# (mitattu Asento.seat_report: 5,6 cm jätti lantion 3,4 cm pehmusteen yläpuolelle).
	Pose.seat(_dj, Vector3(0, 0, -1), c + Vector3(0, SEAT_H + 0.024, 0))
	Pose.feet_to_floor(_dj, 0.0, Vector3(0, 0, -1))
	_dj.set_meta("kajaus_dj", true)
	# Luuri kädessä (puhelun ajan): sama muoto kuin pöydän luuri, DJ:n avaruudessa.
	_held = Node3D.new()
	_dj.add_child(_held)
	B.mesh(_held, B.boxm(Vector3(0.05, 0.22, 0.035)), Vector3.ZERO, Color(0.7, 0.1, 0.08))
	for sy in [-1, 1]:
		B.mesh(_held, B.boxm(Vector3(0.065, 0.05, 0.03)), Vector3(-0.012, sy * 0.085, 0), Color(0.7, 0.1, 0.08))
	_held.visible = false
	_cord = B.mesh(self, B.cyl(0.004, 0.004, 1.0, 5), Vector3.ZERO, Color(0.1, 0.1, 0.1))
	_cord.visible = false
	set_meta("kajaus_seat", c + Vector3(0, SEAT_H, 0))


# --- Kamera ja animointi ---------------------------------------------------------------------------------------------

## Kamera DJ:n oikean olan takaa: pöytä (vasen levysoitin -> puhelin) keskellä ja n. 80 % ruudun leveydestä.
## Paikka haetaan projisoimalla pöydän päät (unproject_position), ei arvaamalla.
func _frame_cam() -> void:
	var size := Vector2(get_viewport().get_visible_rect().size)
	var la := to_global(Vector3(DECK_X[0] - 0.25, DESK_H + 0.1, DESK_Z))
	var lb := to_global(Vector3(1.65, DESK_H + 0.1, DESK_Z))
	var look := to_global(Vector3(-0.05, DESK_H + 0.05, DESK_Z))
	var best := INF
	var best_eye := Vector3.ZERO
	for hi in 10:
		for zi in 12:
			for xi in 5:
				var eye := to_global(Vector3(0.3 + xi * 0.15, 1.35 + hi * 0.08, 0.2 + zi * 0.12))
				_cam.look_at_from_position(eye, look)
				var a := _cam.unproject_position(la)
				var b := _cam.unproject_position(lb)
				var span := (b.x - a.x) / size.x
				var mid := (a + b) / 2.0
				var err := absf(span - 0.82) * 2.0 + absf(mid.x / size.x - 0.5) + absf(mid.y / size.y - 0.58)
				if err < best:
					best = err
					best_eye = eye
	_cam.look_at_from_position(best_eye, look)


func _animate(delta: float) -> void:
	for i in 2:
		var d: Node3D = _discs[i]
		if d.visible and i == _deck and not _playing.is_empty():
			d.rotation.y -= delta * TAU * 33.3 / 60.0
		var arm: Node3D = _arms[i]
		var on := i == _deck and not _playing.is_empty()
		arm.rotation.y = lerp_angle(arm.rotation.y, deg_to_rad(28.0 + 14.0 * clampf(_song_t / SONG_S, 0.0, 1.0)) if on else 0.0, minf(1.0, delta * 4.0))
	for i in _faders.size():
		var f: MeshInstance3D = _faders[i]
		var up := (i == _deck and not _playing.is_empty()) or (i == 2 and _mic)
		f.position.z = lerpf(f.position.z, 0.07 if up else 0.18, minf(1.0, delta * 6.0))
	var lvl := 0.0
	if _music.playing:
		lvl = 0.55 + 0.35 * sin(_t * 9.0) * sin(_t * 3.7) + randf() * 0.1
		if _mic:
			lvl *= 0.4
	if _mic and _st == "juonto" and _read_t < READ_S:
		lvl = maxf(lvl, 0.5 + 0.4 * absf(sin(_t * 12.0)))
	for nd: Node3D in _needles:
		nd.rotation.z = lerpf(nd.rotation.z, deg_to_rad(45.0 - 90.0 * clampf(lvl, 0.0, 1.0)), minf(1.0, delta * 10.0))
	_onair_on.visible = _mic
	var ringing := _ring_t >= 0.0
	_phone_lamp.material_override = _lamp_on if ringing and fmod(_t, 0.5) < 0.25 else _lamp_off
	_handset.position.y = 0.09 + (0.006 * sin(_t * 60.0) if ringing else 0.0)
	_handset.visible = _call_t < 0.0
	_cd_lamp.visible = fmod(_t, 2.0) < 1.6
	_phone_pose()
	var m := start_min + _t / 3.0
	_sec_hand.rotation.z = -TAU * fmod(m * 60.0, 60.0) / 60.0
	_min_hand.rotation.z = -TAU * fmod(m, 60.0) / 60.0
	_hour_hand.rotation.z = -TAU * fmod(m / 60.0, 12.0) / 12.0


## Puhelun aikana luuri oikeassa kädessä korvalla (IK kuten alkukohtaus.gd puhelinkopissa), johto pöydän puhelimeen.
## Puhelun loputtua IK pois ja jalat takaisin lattialle (clear_ik nollaa myös jalat).
func _phone_pose() -> void:
	var on := _call_t >= 0.0
	_held.visible = on
	_cord.visible = on
	if on:
		const EAR := Vector3(0.09, 0.09, -0.01)  # oikea korva pään luusta (cutscene.gd wasted_phone)
		var fingers := Vector3(0.0, 1.0, -0.35).normalized()
		var ear: Vector3 = _dj.bone_position("Head") + _dj.bone_delta("Head") * EAR
		# Kuuloke (yläpää) korvalla, mikrofonipää alempana suun edessä: keskikohta korvasta alas ja eteen (-Z = etu),
		# yläpää kallistettu taakse.
		var hold := ear + Vector3(0.04, -0.07, -0.04)
		_held.position = hold
		_held.basis = Basis(Vector3.RIGHT, 0.45) * Basis(Vector3.UP, -PI / 2.0)
		var wrist := hold + Vector3(0.035, 0.0, 0.0) - fingers * 0.07
		_dj.set_ik("arm_r", "upperarm_r", "lowerarm_r", "hand_r", wrist, wrist + Vector3(0.15, -0.6, 0.25))
		_dj.set_ik_orient("arm_r", Pose.palm_on(fingers, Vector3.LEFT, false), 1.0)
		var a := to_local(_held.global_position - _held.global_basis.y * 0.1)
		var c := Vector3(1.45, DESK_H + 0.04, DESK_Z + 0.05)
		var d := c - a
		_cord.position = (a + c) / 2.0
		_cord.basis = Basis(Quaternion(Vector3.UP, d.normalized())).scaled(Vector3(1, d.length(), 1))
		_on_phone = true
	elif _on_phone:
		_on_phone = false
		_dj.clear_ik()
		Pose.feet_to_floor(_dj, 0.0, Vector3(0, 0, -1))


# --- Käyttöliittymä --------------------------------------------------------------------------------------------------

func _build_hud() -> void:
	_hud = CanvasLayer.new()
	_hud.layer = 6
	add_child(_hud)
	_hud_c = Control.new()
	_hud_c.set_anchors_preset(Control.PRESET_FULL_RECT)
	_hud_c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hud_c.draw.connect(_draw_hud)
	_hud.add_child(_hud_c)
	_keys = HintBar.new()
	_keys.compact = true
	_keys.centered = true
	_hud.add_child(_keys)


func _keys_text() -> String:
	var e := Settings.cap("interact")
	var q := Settings.cap("mount")
	match state():
		"soi_puhelin":
			return "%s vastaa puhelimeen   %s lopeta" % [e, q]
		"puhelu":
			return "%s kortistoon   %s lopeta" % [e, q]
		"kortisto":
			return "%s selaa kortteja   %s valitse levy   %s lopeta" % [Settings.pair("left", "right"), e, q]
		"juonto":
			return ("%s käynnistä levy" % e if not _cued.is_empty() else "%s lopeta lähetys" % e) + "   %s lopeta" % q \
				if _read_t >= READ_S else "Luet terveisiä...   %s lopeta" % q
		"loppu":
			return ""
	if not _cued.is_empty() or _round >= ROUNDS:
		return "%s avaa mikki, kun kappale loppuu   %s lopeta" % [e, q]
	return "Odota puhelua   %s lopeta" % q


func _draw_hud() -> void:
	var ci := _hud_c
	var s := ci.size
	var font := ThemeDB.fallback_font
	_keys.set_text(_keys_text())
	# Yläreunan tilanne: kello, toiveet, hiljaisuus ja soivan kappaleen palkki.
	var w := 720.0
	var x0 := (s.x - w) / 2.0
	MG.box(ci, Rect2(x0, 12, w, 74), BG, 8)
	ci.draw_string(font, Vector2(x0 + 16, 38), "RADIO KAJAUS · TOIVEKONSERTTI · kello %s · toive %d / %d · oikein %d" % [_clock_text(),
		mini(_round + (1 if _ring_t >= 0.0 or _call_t >= 0.0 or _card_open else 0), ROUNDS), ROUNDS, _right], HORIZONTAL_ALIGNMENT_LEFT, w - 32, 17,
		Color(1, 0.97, 0.9))
	var dead_col := Color(1, 0.35, 0.3) if _playing.is_empty() and not _mic and fmod(_t, 0.6) < 0.4 else Color(0.85, 0.82, 0.75)
	ci.draw_string(font, Vector2(x0 + 16, 74), "HILJAISUUS %d s" % roundi(_dead), HORIZONTAL_ALIGNMENT_LEFT, -1, 15, dead_col)
	var bx := x0 + 170.0
	var bw := w - 186.0
	ci.draw_rect(Rect2(bx, 60, bw, 16), Color(0.2, 0.2, 0.22))
	if not _playing.is_empty():
		var k := clampf(_song_t / SONG_S, 0.0, 1.0)
		var col := Color(0.95, 0.8, 0.2) if song_left() <= CUE_WIN else Color(0.35, 0.75, 0.45)
		ci.draw_rect(Rect2(bx, 60, bw * k, 16), col)
		ci.draw_rect(Rect2(bx + bw * (1.0 - CUE_WIN / SONG_S), 58, 2, 20), Color(1, 1, 1, 0.7))
		var tt := "♪ %s – %s" % [_playing.artist, _playing.title]
		ci.draw_string_outline(font, Vector2(bx + 6, 73), tt, HORIZONTAL_ALIGNMENT_LEFT, bw - 12, 13, 4, Color(0.05, 0.05, 0.05))
		ci.draw_string(font, Vector2(bx + 6, 73), tt, HORIZONTAL_ALIGNMENT_LEFT, bw - 12, 13, Color(1, 1, 1))
	elif _mic:
		ci.draw_string(font, Vector2(bx + 6, 73), "MIKKI AUKI", HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color(1, 0.4, 0.35))
	# Puhelin soi: merkki puhelimen kohdalla (käyttöliittymä).
	if _ring_t >= 0.0:
		var pp := _cam.unproject_position(to_global(Vector3(1.55, DESK_H + 0.12, DESK_Z + 0.12)))
		var r := 26.0 + 6.0 * absf(sin(_t * 10.0))
		ci.draw_arc(pp, r, 0, TAU, 24, Color(1, 0.85, 0.2, 0.95), 3.0)
		ci.draw_string(font, pp + Vector2(-60, -r - 8), "PUHELIN SOI!", HORIZONTAL_ALIGNMENT_CENTER, 120, 16, Color(1, 0.9, 0.3))
	# Juonto: terveiset kirjoittuvat esiin luettaessa.
	if _st == "juonto" and _read_text != "":
		var n := int(float(_read_text.length()) * clampf(_read_t / READ_S, 0.0, 1.0))
		var rw := 760.0
		MG.box(ci, Rect2((s.x - rw) / 2.0, s.y - 190, rw, 74), Color(0.12, 0.04, 0.04, 0.9), 10, 4, Color(0.95, 0.2, 0.15), 2)
		ci.draw_string(font, Vector2((s.x - rw) / 2.0 + 14, s.y - 166), "ON AIR", HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color(1, 0.4, 0.35))
		ci.draw_multiline_string(font, Vector2((s.x - rw) / 2.0 + 14, s.y - 146), _read_text.substr(0, n), HORIZONTAL_ALIGNMENT_LEFT, rw - 28, 17, 2,
			Color(1, 0.97, 0.92))
	# Kortisto: kolme korttia näkyvissä, keskimmäinen valittuna.
	if _card_open:
		var cw := 300.0
		var ch := 150.0
		var cy := s.y * 0.5 - ch / 2.0
		for d: int in [-1, 1, 0]:
			var i := wrapi(_card_i + d, 0, _cards.size())
			var c: Dictionary = _cards[i]
			var cx := s.x / 2.0 - cw / 2.0 + d * (cw + 24.0)
			var sel := d == 0
			var r := Rect2(cx, cy + (0.0 if sel else 14.0), cw, ch)
			MG.box(ci, r, Color(0.99, 0.97, 0.88) if sel else Color(0.86, 0.84, 0.76, 0.9), 6, 4, Color(0.45, 0.35, 0.2), 3 if sel else 1)
			ci.draw_line(r.position + Vector2(12, 40), r.position + Vector2(cw - 12, 40), Color(0.85, 0.3, 0.25), 1.5)
			for l in 3:
				ci.draw_line(r.position + Vector2(12, 70 + l * 24), r.position + Vector2(cw - 12, 70 + l * 24), Color(0.6, 0.75, 0.9, 0.6), 1.0)
			ci.draw_string(font, r.position + Vector2(14, 30), str(c.artist) if c.title != EI_LOYDY else EI_LOYDY, HORIZONTAL_ALIGNMENT_LEFT,
				cw - 28, 17, INK)
			ci.draw_string(font, r.position + Vector2(14, 64), str(c.title) if c.title != EI_LOYDY else "", HORIZONTAL_ALIGNMENT_LEFT, cw - 28, 20, INK)
			var note: String = ("ULKOMAINEN · tuliaislevy" if c.foreign else "kotimainen") if c.title != EI_LOYDY else str(c.artist)
			ci.draw_multiline_string(font, r.position + Vector2(14, 92), note, HORIZONTAL_ALIGNMENT_LEFT, cw - 28, 14, 2,
				Color(0.7, 0.15, 0.1) if c.foreign else Color(0.35, 0.3, 0.25))
		ci.draw_string(font, Vector2(s.x / 2.0 - 200, cy - 20), "LEVYKORTISTO  %d / %d" % [_card_i + 1, _cards.size()], HORIZONTAL_ALIGNMENT_CENTER, 400, 18,
			Color(1, 0.97, 0.9))
		if not _requests.is_empty() and _round < ROUNDS:
			var rq: Dictionary = _requests[_round]
			var t := "Toive: %s – %s" % [rq.want.artist, rq.want.title]
			MG.box(ci, Rect2(s.x / 2.0 - 300, cy + ch + 34, 600, 36), BG, 8)
			ci.draw_string(font, Vector2(s.x / 2.0 - 290, cy + ch + 58), t, HORIZONTAL_ALIGNMENT_CENTER, 580, 17, Color(1, 0.97, 0.9))
	# Kerronta ja soittajan puhe (puhuja ei näy: laatikko, ei puhekuplaa).
	if _say_t > 0.0 and not _card_open:
		var bw2 := 780.0
		MG.box(ci, Rect2((s.x - bw2) / 2.0, 100, bw2, 70), PAPER, 10, 4, Color(0.35, 0.25, 0.15), 2)
		ci.draw_multiline_string(font, Vector2((s.x - bw2) / 2.0 + 16, 126), _say, HORIZONTAL_ALIGNMENT_CENTER, bw2 - 32, 17, 3, INK)
