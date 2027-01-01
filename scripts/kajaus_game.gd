extends Node3D
## Radio Kajaus: aamun toivekonsertti (#109 idea 4). Pelaaja on DJ:nä Radio Kajauksen studiossa: kuuntelijat soittavat,
## toivottu levy etsitään levykortistosta, mikki avataan, kun soiva kappale loppuu, terveiset luetaan ja seuraava levy
## lähtee soimaan ilman hiljaisuutta. Yksi soittajista toivoo ulkomaista teknoa, mutta pomon sääntö on "kotimaista
## soitetaan" (kortti EI LÖYDY). Oma 3D-lavastus (CLAUDE.md malli 2): studion sisäkuvaa ei löytynyt, joten studio on
## 90-luvun paikallisradion yleiskuva (V-rivi docs/avoimet-viat.md).
## Huoneen osat (kuori, laitteet, kalusteet, torinäkymä) ja niiden esikuvat: radiostudio.gd.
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
const Kyltit := preload("res://scripts/kyltit.gd")
const Looks := preload("res://scripts/looks.gd")
const Pose := preload("res://scripts/pose.gd")
const MG := preload("res://scripts/mg_draw.gd")
const Iskelmat := preload("res://scripts/iskelmat.gd")
const Headphones := preload("res://scripts/headphones.gd")
const HintBar := preload("res://scripts/hint_bar.gd")
const K := preload("res://scripts/kalusteet.gd")
const S := preload("res://scripts/sisustus.gd")
const Ravintola := preload("res://scripts/ravintola.gd")
const R := preload("res://scripts/radiostudio.gd")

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
	add_to_group("minipeli")
	Syote.kursori_peliin(self)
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
	_ring.stream = Sfx.stream("puhelin")
	_ring.volume_db = -4.0
	_ring.finished.connect(func() -> void:  # uusi soitto, kunnes vastataan tai soittaja luovuttaa
		if _ring_t >= 0.0:
			_ring.play())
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
	if Lopetus.pyydetty(_st != "loppu"):
		_end(true)
		return
	var klik := Syote.klikattu()
	if _card_open:
		# Rulla selaa. Sivukortin klikkaus tuo sen keskelle, keskimmäisen klikkaus valitsee levyn.
		if Syote.rulla() != 0:
			step = -signi(Syote.rulla())
		if klik:
			klik = false
			for d: int in [0, -1, 1]:
				if _kortin_paikka(d, _hud_c.size).has_point(Syote.kohta("interact")):
					klik = d == 0
					step = d
					break
	_step(minf(delta, 0.25), klik or Input.is_action_just_pressed("interact"), step)


## Kortiston kortti ruudulla: d = 0 keskimmäinen (valittu), -1 ja 1 sen vieressä.
func _kortin_paikka(d: int, s: Vector2) -> Rect2:
	return Rect2(s.x / 2.0 - 150.0 + d * 324.0, s.y * 0.5 - 75.0 + (0.0 if d == 0 else 14.0), 300.0, 150.0)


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
			Sfx.nappi("valinta")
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
			Sfx.play("paperi", -7.0)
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
	Sfx.nappi("valinta", -3.0)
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
	Sfx.play("paperi", -6.0)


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
	Sfx.nappi("valinta", -3.0, 0.8)


func _finish() -> void:
	_st = "loppu"
	_mic = false
	_end_t = _t
	_music.stop()
	_dj_anim("Sitting_Idle")
	var s := score()
	var grade := "Kuuntelijat soittavat kiitoksia!" if s >= 0.8 else ("Ihan kelpo aamu." if s >= 0.5 else "Pomo: \"Huomenna aamuvuoroon joku muu.\"")
	_tell("Toivekonsertti ohi: %d / %d toivetta oikein, hiljaisuutta %d s. %s" % [_right, ROUNDS, roundi(_dead), grade], 99.0)
	Sfx.palaute("onnistuminen" if s >= 0.8 else "havio")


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


# --- Studio ----------------------------------------------------------------------------------------------------------

## Huoneen kuori ja kiintokalusteet (radiostudio.gd, sisustus.gd): kokolattiamatto, reikälevykatto valaisimineen, maalatut seinät,
## taka- ja oikealla seinällä reikälevypaneeli ja akustiikkapaneelit, vasemmalla nauhaikkuna Raatihuoneentorille. Esikuvat ovat
## radiostudio.gd:n alussa. Pelin kamera näkee pöydän, takaseinän alaosan ja ikkunan takanurkan; muu näkyy huoneen kuvissa.
func _build_room() -> void:
	var hw := ROOM_W / 2.0
	var hd := ROOM_D / 2.0
	var pyokki := Color(0.72, 0.56, 0.36)
	var laatta := Vector3(ROOM_W + 2.0 * S.T, 0.1, ROOM_D + 2.0 * S.T)
	S.pinta(self, laatta, Vector3(0, -0.05, 0), K.lattia(7, Color(0.27, 0.3, 0.4), Color(0.19, 0.21, 0.3), 0.16))
	# Alakatto: reikäiset akustiikkalevyt 60 cm ruuduissa ja niihin upotetut loisteputkivalaisimet (ruutujaon kohdalla).
	S.pinta(self, laatta, Vector3(0, ROOM_H + 0.05, 0), R.levy_mat(Color(0.86, 0.85, 0.8), Color(0.3, 0.29, 0.27), 0.6, 0.025, 0.17))
	for q: Vector2 in [Vector2(-1.2, -0.9), Vector2(1.2, -0.9), Vector2(0, 0.9)]:
		S.aseta(self, R.kattovalaisin(1.2, 0.6), Vector3(q.x, ROOM_H, q.y))
	# Seinät: maalattu rappaus. Vasemmalla nauhaikkuna-aukko (talon 2. kerroksen tumma ikkunavyö), edessä oviaukko.
	var maali := Color(0.77, 0.74, 0.67)
	var sm := K.tapetti(maali, maali, maali, 3, 0.3, 0.12)
	var vt := Vector2(-hw, -hd)
	var ot := Vector2(hw, -hd)
	var oe := Vector2(hw, hd)
	var ve := Vector2(-hw, hd)
	var iz0 := -1.95  # ikkuna-aukon päät (z), aukko y 1,0–2,2
	var iz1 := 1.65
	var ovi_x := 1.4
	S.seina(self, vt, ot, ROOM_H, sm)
	S.seina(self, ot, oe, ROOM_H, sm)
	S.seina(self, oe, ve, ROOM_H, sm, [[hw - ovi_x - 0.475, hw - ovi_x + 0.475, 0.0, 2.05]])
	S.seina(self, ve, vt, ROOM_H, sm, [[hd - iz1, hd - iz0, 1.0, 2.2]])
	var lc := Color(0.45, 0.33, 0.2)
	S.lista(self, vt, ot, 0.0, 0.07, 0.014, lc)
	S.lista(self, ot, oe, 0.0, 0.07, 0.014, lc)
	S.lista(self, oe, ve, 0.0, 0.07, 0.014, lc, [[hw - ovi_x - 0.545, hw - ovi_x + 0.545]])
	S.lista(self, ve, vt, 0.0, 0.07, 0.014, lc)
	# Taka- ja oikea seinä: reikälevypaneeli rintakorkeuteen ja pyökkilista sen päällä. Seinää vasten olevat kalusteet ovat
	# 14 mm irti seinästä, levyn edessä.
	# Levy on ruskeaa kovalevyä: pelin valkoinen kortiston otsikko ja vaaleat laitteet erottuvat siitä.
	var levy := R.levy_mat(Color(0.58, 0.45, 0.3), Color(0.16, 0.12, 0.08), 1.25, 0.03, 0.15)
	S.pinta(self, Vector3(ROOM_W, 1.17, 0.012), Vector3(0, 0.655, -hd + 0.006), levy)
	S.pinta(self, Vector3(0.012, 1.17, ROOM_D - 0.012), Vector3(hw - 0.006, 0.655, 0.006), levy)
	S.puu(self, Vector3(ROOM_W, 0.036, 0.022), Vector3(0, 1.258, -hd + 0.011), pyokki)
	S.puu(self, Vector3(0.022, 0.036, ROOM_D - 0.022), Vector3(hw - 0.011, 1.258, 0.011), pyokki)
	# Yläosassa akustiikkapaneelit: takaseinällä kangas ja rimat nurkissa. Kaiuttimet, kello ja oikean seinän kiilavaahto
	# sijoitetaan alempana kylttien mittojen mukaan (kyltit ovat ennallaan, muut osat väistävät niitä).
	for sx: float in [-1.0, 1.0]:
		S.aseta(self, R.rimapaneeli(Vector2(1.0, 0.9)), Vector3(sx * 1.95, 1.9, -hd))
	# Ikkuna torille: karmi, lasit, kaihtimet ja ikkunalauta; lasin takana Raatihuoneentori. Pelin maailmassa aurinko ei saa
	# paistaa aukoista sisään: ikkunan ja oven ulkopuolella on näkymätön varjolevy.
	S.aseta(self, R.nauhaikkuna(iz1 - iz0, 1.2, 4, [0.5, 0.0, 0.0, 0.32]), Vector3(-hw, 1.0, (iz0 + iz1) / 2.0), Vector3(1, 0, 0))
	R.tori(self, -hw - S.T)
	for q: Array in [[Vector3(0.02, 1.6, iz1 - iz0 + 0.4), Vector3(-hw - S.T - 0.03, 1.6, (iz0 + iz1) / 2.0)],
			[Vector3(1.3, 2.3, 0.02), Vector3(ovi_x, 1.1, hd + S.T + 0.03)]]:
		var varjo := S.laatikko(self, q[0], q[1], B.mat(Color.BLACK))
		varjo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
	S.aseta(self, K.patteri(1.4), Vector3(-hw, 0, 0.55), Vector3(1, 0, 0))
	var lauta_y := 1.012  # ikkunalaudan yläpinta
	S.aseta(self, K.kasvi(true), Vector3(-hw + 0.06, lauta_y, 0.3))
	S.aseta(self, R.kasettirivi(0.22, 9), Vector3(-hw + 0.05, lauta_y, -0.75), Vector3(1, 0, 0))
	var ie := S.Era.new()
	Ravintola.kahvikuppi(ie, Vector3(-hw + 0.07, lauta_y, 1.3), 120.0, Color(0.9, 0.75, 0.3), false)  # ikkunalaudalle unohtunut kuppi
	ie.valmis(self, "Ikkunalaudan kuppi")
	S.aseta(self, R.kelanauhuri(), Vector3(-hw + 0.02, 0, -1.0), Vector3(1, 0, 0))
	# Yleisvalo (kattovalaisimet ovat vain näkyvä lähde) ja oma ympäristö.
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
	# Takaseinällä studiokello ja ON AIR -valo (keskellä takaseinää pöydän yllä). Viisarit ovat eri syvyyksillä (6 mm välein).
	var clock := Node3D.new()
	clock.position = Vector3(-0.6, 2.05, -hd + 0.02)
	add_child(clock)
	S.osa(clock, B.cyl(0.22, 0.22, 0.04, 32), Vector3.ZERO, R.muovi(Color(0.1, 0.1, 0.11), 0.4), Vector3(90, 0, 0))
	S.osa(clock, B.cyl(0.2, 0.2, 0.045, 32), Vector3(0, 0, 0.003), R.muovi(Color(0.96, 0.96, 0.93), 0.6), Vector3(90, 0, 0))
	var te := S.Era.new()
	for k in 60:
		var a := TAU * k / 60.0
		var iso := k % 5 == 0
		te.laatikko(Vector3(0.011 if iso else 0.004, 0.034 if iso else 0.014, 0.008),
			Vector3(sin(a), cos(a), 0) * (0.17 if iso else 0.18) + Vector3(0, 0, 0.0285), Color(0.08, 0.08, 0.09), Vector3(0, 0, -rad_to_deg(a)))
	te.lierio(0.014, 0.014, 0.012, Vector3(0, 0, 0.054), Color(0.08, 0.08, 0.09), Vector3(90, 0, 0), 12)
	te.valmis(clock, "Asteikko")
	_hour_hand = _hand(clock, 0.1, 0.016, Color(0.1, 0.1, 0.1), 0.035)
	_min_hand = _hand(clock, 0.15, 0.011, Color(0.1, 0.1, 0.1), 0.041)
	_sec_hand = _hand(clock, 0.17, 0.005, Color(0.85, 0.1, 0.08), 0.047)
	_onair_off = B.sign_plate(self, "ON AIR", Color(0.25, 0.08, 0.08), Color(0.45, 0.25, 0.25), 0.2, 70, Color(0.15, 0.15, 0.16), "lihava",
		{"laji": Kyltit.AKRYYLI, "ruuvit": 0.0})
	Kyltit.skaalaa(_onair_off, 0.5)  # huoneeseen sopiva: noin 0,75 m
	_onair_off.position = Vector3(0.35, 2.1, -hd + Kyltit.seinasta(_onair_off))
	_onair_off.set_meta("liikkuu", true)
	_onair_on = B.sign_plate(self, "ON AIR", Color(0.95, 0.08, 0.06), Color(1.0, 0.95, 0.9), 0.2, 70, Color(0.15, 0.15, 0.16), "lihava",
		{"laji": Kyltit.AKRYYLI, "ruuvit": 0.0, "hehku": 1})
	Kyltit.skaalaa(_onair_on, 0.5)
	_onair_on.position = _onair_off.position + Vector3(0, 0, 0.005)
	_onair_on.visible = false
	_onair_on.set_meta("liikkuu", true)
	var glow := OmniLight3D.new()
	glow.omni_range = 1.4
	glow.light_color = Color(1.0, 0.2, 0.15)
	glow.light_energy = 1.2
	glow.position = Vector3(0, 0, 0.3)
	_onair_on.add_child(glow)
	# Kello ja tarkkailukaiuttimet levyn molemmin puolin: paikat levyn leveydestä (kello r 0,22, kaiutin 0,24 leveä, välit 8 cm).
	var oa_puoli := float(_onair_off.get_meta("width")) * _onair_off.scale.x * 0.5
	clock.position.x = _onair_off.position.x - oa_puoli - 0.08 - 0.22
	S.aseta(self, R.tarkkailukaiutin(), Vector3(clock.position.x - 0.22 - 0.08 - 0.12, 2.2, -hd))
	S.aseta(self, R.tarkkailukaiutin(), Vector3(_onair_off.position.x + oa_puoli + 0.08 + 0.12, 2.2, -hd))
	# Oikealla seinällä pomon lappu ja sen yllä aseman juliste.
	var note := B.sign_plate(self, "KOTIMAISTA\nSOITETAAN!\n-Pomo", Color(1.0, 0.95, 0.55), Color(0.15, 0.12, 0.3), 0.12, 34, Color(0.95, 0.9, 0.5), "tussi",
		{"laji": Kyltit.PAPERI, "ruuvit": 0.0})
	Kyltit.skaalaa(note, 0.42)
	note.position = Vector3(hw - Kyltit.seinasta(note), 1.5, 1.25)
	note.rotation.y = -PI / 2.0
	note.rotation.z = deg_to_rad(4.0)
	note.set_meta("liikkuu", true)  # kyltit jäävät omiksi solmuikseen kuten ennen (ei S.yhdista-verkkoon)
	var post := B.sign_plate(self, "RADIO KAJAUS\nKAINUUN ÄÄNI", Color(0.12, 0.3, 0.65), Color(1, 1, 1), 0.2, 60, Color(0.95, 0.85, 0.2), "cooper",
		{"laji": Kyltit.PAPERI, "ruuvit": 0.0, "otsikko": true})
	Kyltit.skaalaa(post, 0.5)
	post.position = Vector3(hw - Kyltit.seinasta(post), 2.02, 1.4)
	post.rotation.y = -PI / 2.0
	post.set_meta("liikkuu", true)
	# Kiilavaahtopaneelit takanurkan ja kylttien väliin: niin monta 0,78 m:n paneelia kuin vapaaseen seinään mahtuu.
	var vapaa_z1 := minf(post.position.z - float(post.get_meta("width")) * post.scale.x * 0.5, note.position.z - float(note.get_meta("width")) * note.scale.x * 0.5) - 0.1
	var vapaa_z0 := -hd + 0.12
	var vaahtoja := int((vapaa_z1 - vapaa_z0) / 0.86)
	for i in vaahtoja:
		var vz := vapaa_z0 + (vapaa_z1 - vapaa_z0) * (float(i) + 0.5) / float(vaahtoja)
		S.aseta(self, R.vaahtopaneeli(Vector2(0.78, 0.78)), Vector3(hw, 2.05, vz), Vector3(-1, 0, 0))
	S.aseta(self, R.laiteteline(), Vector3(2.2, 0, -hd + 0.014))
	S.aseta(self, S.lehtipino(4, 3), Vector3(2.2, 1.12, -hd + 0.3), Vector3(0.3, 0, 1))
	# Etuseinä (selän takana): ovi, naulakko, katkaisija, ilmoitustaulu ja juliste, kahvipöytä ja vierastuoli.
	S.aseta(self, S.ovi(0.95, 2.05, 0, Color(0.62, 0.45, 0.28), Color(0.86, 0.83, 0.76), {"puulehti": true}), Vector3(ovi_x, 0, hd), Vector3(0, 0, -1))
	S.aseta(self, S.sahko(1), Vector3(0.72, 1.1, hd), Vector3(0, 0, -1))
	S.aseta(self, K.naulakko(4, Color(0.22, 0.3, 0.26)), Vector3(0.1, 1.7, hd), Vector3(0, 0, -1))
	S.aseta(self, K.juliste("VAALAN HUMPPAVEIKOT", Color(0.93, 0.86, 0.6), Color(0.98, 0.95, 0.85), 0, Vector2(0.5, 0.7)), Vector3(-0.55, 1.6, hd),
		Vector3(0, 0, -1))
	S.aseta(self, S.ilmoitustaulu(Vector2(0.9, 0.65), 5), Vector3(-1.35, 1.55, hd), Vector3(0, 0, -1))
	S.aseta(self, S.sammutin(), Vector3(2.2, 0, hd), Vector3(0, 0, -1))
	S.aseta(self, S.aikataulu("OHJELMAKARTTA", Vector2(0.4, 0.56), Color(0.12, 0.3, 0.65), 4), Vector3(2.2, 1.62, hd), Vector3(0, 0, -1))
	var kp := K.poyta(Vector2(0.9, 0.5), 0, Color(0.6, 0.44, 0.27), false)
	S.aseta(self, kp, Vector3(-1.35, 0, hd - 0.3))
	var py: float = kp.get_meta("pinta_y", 0.72)
	S.aseta(self, K.kahvinkeitin(), Vector3(-1.62, py, hd - 0.27), Vector3(0.25, 0, -1))
	var ke := S.Era.new()
	Ravintola.kahvikuppi(ke, Vector3(-1.3, py, hd - 0.36), 200.0)
	Ravintola.kahvikuppi(ke, Vector3(-1.12, py, hd - 0.24), 310.0, Color(0.96, 0.95, 0.92), false)
	ke.lierio(0.075, 0.075, 0.06, Vector3(-1.02, py + 0.03, hd - 0.42), Color(0.16, 0.3, 0.55), Vector3.ZERO, 20)  # keksipurkki
	ke.lierio(0.077, 0.077, 0.012, Vector3(-1.02, py + 0.066, hd - 0.42), Color(0.85, 0.72, 0.3), Vector3.ZERO, 20)
	ke.valmis(self, "Kahvipöydän astiat")
	S.aseta(self, S.roskakori(1), Vector3(-1.32, 0, hd - 0.3))
	S.aseta(self, Ravintola.tuoli(1, Color(0.3, 0.3, 0.32), Color(0.2, 0.3, 0.42), true), Vector3(-0.5, 0, 1.72), Vector3(0.25, 0, -1))
	S.aseta(self, S.lattiakasvi(0, 1.25, 4), Vector3(-2.12, 0, 1.72))


## Kellon viisari: nivel kellon keskellä syvyydellä z, peli kääntää solmua (ei yhdistetä huoneen verkkoon).
func _hand(clock: Node3D, ln: float, w: float, col: Color, z: float) -> Node3D:
	var p := Node3D.new()
	p.position = Vector3(0, 0, z)
	p.set_meta("liikkuu", true)
	clock.add_child(p)
	B.mesh(p, B.boxm(Vector3(w, ln, 0.004)), Vector3(0, ln / 2.0 - 0.02, 0), col)
	return p


## Tarkkaamon pöytä ja laitteet (radiostudio.gd). Pelin käyttämät laitteet ovat samoilla paikoilla kuin ennen: levysoittimet
## DECK_X, mikseri x -0,1, laitepino x 0,95, puhelin x 1,55 ja mikrofoni tuolin edessä.
func _build_desk() -> void:
	var pyokki := Color(0.72, 0.56, 0.36)
	# Pöytälevy (vaalea laminaatti, pyökkinen reunalista) ja päätylevyt; edessä ei paneelia, jotta polvet mahtuvat.
	S.laatikko(self, Vector3(3.8, 0.04, 0.72), Vector3(0, DESK_H - 0.02, DESK_Z + 0.015), R.muovi(Color(0.7, 0.69, 0.65), 0.75))
	S.puu(self, Vector3(3.8, 0.05, 0.035), Vector3(0, DESK_H - 0.025, DESK_Z + 0.3925), pyokki)
	for sx: float in [-1.0, 1.0]:
		S.puu(self, Vector3(0.04, DESK_H - 0.04, 0.7), Vector3(sx * 1.88, (DESK_H - 0.04) / 2.0, DESK_Z + 0.01), pyokki)
	S.puu(self, Vector3(3.72, 0.4, 0.018), Vector3(0, 0.5, DESK_Z - 0.3), pyokki.darkened(0.08))  # sermilevy takana
	S.aseta(self, S.laatikosto(0.45, 0.6, 0.55, 1, 3, Color(0.75, 0.74, 0.7), false, false), Vector3(1.55, 0, DESK_Z - 0.31))
	S.aseta(self, S.roskakori(1), Vector3(-1.5, 0, DESK_Z + 0.05))
	# Levysoittimet: levy pyörii (_discs) ja äänivarsi kääntyy levylle (_arms).
	for i in 2:
		var tt := R.levysoitin()
		tt.position = Vector3(DECK_X[i], DESK_H, DESK_Z + 0.05)
		add_child(tt)
		var disc: Node3D = tt.get_meta("levy")
		disc.visible = i == 0
		_discs.append(disc)
		_arms.append(tt.get_meta("varsi"))
	# Mikseri: kalteva paneeli, kuusi kanavaa (nupit ja liu'ut), kaksi VU-mittaria.
	var mix := R.mikseri()
	mix.position = Vector3(-0.1, DESK_H, DESK_Z + 0.05)
	add_child(mix)
	var liuut: Array = mix.get_meta("liuut")
	var neulat: Array = mix.get_meta("neulat")
	_faders.append_array(liuut)
	_needles.append_array(neulat)
	# CD-soitin ja kaksi kasettidekkiä pinossa, oikealla puhelin.
	var rack := R.laitepino()
	rack.position = Vector3(0.95, DESK_H, DESK_Z + 0.02)
	add_child(rack)
	_cd_lamp = rack.get_meta("cd_valo")
	var ph := R.puhelin()
	ph.position = Vector3(1.55, DESK_H, DESK_Z + 0.12)
	ph.rotation.y = deg_to_rad(-15.0)
	add_child(ph)
	_handset = ph.get_meta("kuuloke")
	_phone_lamp = ph.get_meta("valo")
	# Mikrofoni nivelvarressa: jalka pöydän takareunassa, varsi kohti tuolin päätä.
	var base := Vector3(0.55, DESK_H, DESK_Z - 0.28)
	R.mikrofoni(self, base, base + Vector3(0, 0.45, 0), Vector3(CHAIR.x + 0.12, 1.2, CHAIR.z - 0.42))
	# Lähetyslista, levykortisto, kahvikuppi ja laitepinon päällä kuulokkeet, joiden kierrejohto kulkee pinon takaa mikseriin.
	S.aseta(self, R.lahetyslista(), Vector3(0.5, DESK_H, DESK_Z + 0.2), Vector3(0.21, 0, 0.98))
	S.aseta(self, R.kortisto(), Vector3(1.3, DESK_H, DESK_Z - 0.12), Vector3(0.12, 0, 0.99))
	var e := S.Era.new()
	Ravintola.kahvikuppi(e, Vector3(1.3, DESK_H, DESK_Z + 0.28), 30.0)
	e.valmis(self, "Kahvikuppi")
	var pino_y := DESK_H + 0.277  # laitepinon yläpinta
	S.aseta(self, R.kuulokkeet(), Vector3(0.97, pino_y, DESK_Z + 0.07), Vector3(-0.3, 0, 0.95))
	add_child(K.kierrejohto(PackedVector3Array([Vector3(0.846, pino_y + 0.016, -1.718), Vector3(0.78, pino_y + 0.014, -1.76),
		Vector3(0.722, pino_y - 0.02, -1.79), Vector3(0.705, DESK_H + 0.1, -1.81), Vector3(0.68, DESK_H + 0.012, -1.84),
		Vector3(0.52, DESK_H + 0.012, -1.88), Vector3(0.37, DESK_H + 0.02, -1.87), Vector3(0.326, DESK_H + 0.05, -1.85)]),
		0.006, 0.0017, 120.0, Color(0.09, 0.09, 0.1)))
	# Soivien levyjen kannet nojaavat seinään soittimien takana (keksityt yhtyeet).
	S.aseta(self, R.levynkansi("TORIN TAHDIT", "Lauantaivalssit", [Color(0.16, 0.3, 0.5), Color(0.86, 0.8, 0.62), Color(0.7, 0.2, 0.16)]),
		Vector3(DECK_X[0] - 0.05, DESK_H, DESK_Z - 0.28))
	S.aseta(self, R.levynkansi("RANTAKADUN RYTMI", "Tangoja ja jenkkoja", [Color(0.2, 0.42, 0.3), Color(0.92, 0.88, 0.76), Color(0.16, 0.2, 0.3)],
		Color(0.9, 0.35, 0.2)), Vector3(DECK_X[1] + 0.02, DESK_H, DESK_Z - 0.28))


## Levyhylly oikealla seinällä: LP-selät riveissä, päällä kasettirivi ja esillä olevat kannet.
func _build_shelf() -> void:
	var sx := ROOM_W / 2.0 - 0.014  # hyllyn takapinta reikälevyn edessä
	S.aseta(self, R.levyhylly(1.6, 0.36, 7), Vector3(sx, 0, -0.1), Vector3(-1, 0, 0))
	var yla := 0.1625 + 3 * 0.38  # kannen yläpinta
	S.aseta(self, R.kasettirivi(0.5, 3), Vector3(sx - 0.2, yla, -0.6), Vector3(-1, 0, 0))
	S.aseta(self, R.levynkansi("VAALAN HUMPPAVEIKOT", "Normipäivä", [Color(0.75, 0.3, 0.12), Color(0.95, 0.9, 0.7), Color(0.2, 0.3, 0.45)]),
		Vector3(sx - 0.076, yla, -0.2), Vector3(-1, 0, 0))
	S.aseta(self, R.levynkansi("KOSKEN KAIKU", "Iltasoitto", [Color(0.3, 0.2, 0.4), Color(0.85, 0.7, 0.5), Color(0.15, 0.35, 0.4)],
		Color(0.95, 0.95, 0.9)), Vector3(sx - 0.076, yla, 0.13), Vector3(-1, 0, 0))
	S.aseta(self, R.sinkkupino(9, 5), Vector3(sx - 0.2, yla, 0.5), Vector3(-1, 0, 0.15))


func _build_dj() -> void:
	# Toimistotuoli (radiostudio.gd tuoli): malli on mitoitettu istujan mitatun pinnan mukaan. Etu = -Z (pöytä).
	var c := CHAIR
	S.aseta(self, R.tuoli(SEAT_H), c)
	# Huoneen pienet osat yhteen verkkoon ennen hahmoa; pelin liikuttamat osat on merkitty (meta "liikkuu").
	S.yhdista(self)
	_dj = Looks.make(self, Looks.player())
	_dj.play("Sitting_Idle", 0.0)
	# Sitting_Idle: lantion verkon alin kohta on HIP_OVER_SEAT-arviota alempana; istutuspistettä nostetaan 2,4 cm
	# (mitattu Asento.seat_report: 5,6 cm jätti lantion 3,4 cm pehmusteen yläpuolelle).
	Pose.seat(_dj, Vector3(0, 0, -1), c + Vector3(0, SEAT_H + 0.024, 0))
	Pose.feet_to_floor(_dj, 0.0, Vector3(0, 0, -1))
	_dj.set_meta("kajaus_dj", true)
	# Luuri kädessä (puhelun ajan): sama malli kuin pöydän luuri, DJ:n avaruudessa. Kierrejohto on yksikköpituinen verkko,
	# jonka _phone_pose venyttää luurista puhelimeen.
	# _phone_pose asettaa _held-solmun niin, että sen +Y on luurin pituussuunta ja +Z osoittaa päähän: malli (kupit -X) käännetään
	# solmun sisällä, jotta kuuloke on korvaa ja mikrofonipää suuta vasten eikä osoita eteen mikrofonin tuulisuojaan.
	_held = Node3D.new()
	_dj.add_child(_held)
	var luuri := R.luuri(Color(0.75, 0.1, 0.08))
	luuri.rotation.y = PI / 2.0
	_held.add_child(luuri)
	_held.visible = false
	_cord = R.puhelujohto(Color(0.6, 0.08, 0.06))
	add_child(_cord)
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
		# Kierrejohto (R.puhelujohto) on yksikköpituinen: Y = koko väli luurista puhelimeen, X = roikkuman suunta (alas ja
		# juontajaan päin, pois laitteiden edestä).
		var dn := d.normalized()
		var roikkuu := Vector3(0, -0.75, 0.66)
		roikkuu = (roikkuu - dn * roikkuu.dot(dn)).normalized()
		_cord.position = (a + c) / 2.0
		_cord.basis = Basis(roikkuu, d, roikkuu.cross(dn))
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
	var e := Settings.cap("interact", "Hiiri vasen")
	var q := Lopetus.cap()
	match state():
		"soi_puhelin":
			return "%s vastaa puhelimeen   %s lopeta" % [e, q]
		"puhelu":
			return "%s kortistoon   %s lopeta" % [e, q]
		"kortisto":
			return "%s tai [Rulla] selaa kortteja   %s valitse levy   %s lopeta" % [Settings.pair("left", "right"), e, q]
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
			var sel := d == 0
			var r := _kortin_paikka(d, s)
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
