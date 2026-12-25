extends Node3D
## Kajaanin kaupunginteatterin lavatyöntekijä (#109 idea 2). Ensi-illan iltana pelaaja on lavamiehenä kulisseissa:
## inspisientti kuiskaa vihjeet, ja oikealla hetkellä vedetään oikea köysi (tupa, metsä, kuu, esirippu), ravistetaan
## ukkospeltiä tai viedään rekvisiittapöydältä oikea esine oikeaan kulissiin näyttelijälle, joka on tulossa lavalle.
## Rekvisiittapöytä ja ukkospelti ovat vasemmassa kulississa, köysiteline ja inspisientti oikeassa: välillä juostaan
## takakautta taustakankaan takaa. Oma 3D-lavastus (CLAUDE.md malli 2): näyttämö katsomon parvelta nähtynä, kulissit auki.
##
## Esikuva: Kauppakatu 14:n puutalo valmistui 1905 seurojen kokoontumistaloksi (vanha kaupungintalo), ja siinä toimii
## Kajaanin kaupunginteatteri; talo on suojeltu eikä alun perin sopinut teatteriksi (Kainuu.fi, Yle 3-11043138).
## Keksittyä: näytelmä "Kauppaneuvoksen kosinta", näyttelijät, inspisientti, vaiheet ja näyttämön sisätila (V-rivi).
##
## Kulku: käsikirjoitus (SCRIPT) etenee repliikki kerrallaan. Kuiskaus avaa vihjeen: köysi- ja ukkosvihjeen ikkuna
## aukeaa vasta avainrepliikissä (liian aikaisin = virhe), esinevihjeen määräaika on näyttelijän sisääntulo. Myöhästynyt
## vihje hoituu muiden voimin (piste menee), väärä köysi liikuttaa väärää kangasta (yleisö nauraa).
##
## Akselit: näyttämön lattia y = 0, origo näyttämöaukon keskellä etureunassa; +Z = katsomo, -Z = takaseinä, +X = oikea
## (katsomosta). Hahmot katsovat -Z:aan, kun rotation.y = 0 (B.yaw_to).
## finished(score, quit, info): score 0–1, info {"ok", "cues", "wrong", "late", "done"}.

signal finished(score: float, quit: bool, info: Dictionary)

const B := preload("res://scripts/build.gd")
const Kyltit := preload("res://scripts/kyltit.gd")
const Riemu := preload("res://scripts/riemu.gd")
const Looks := preload("res://scripts/looks.gd")
const Pose := preload("res://scripts/pose.gd")
const MG := preload("res://scripts/mg_draw.gd")
const HintBar := preload("res://scripts/hint_bar.gd")

const RUN := 4.0  # lavamiehen juoksuvauhti kulisseissa (m/s)
const WALK := 1.3  # näyttelijät
const NEAR := 0.45  # aseman tavoitusetäisyys polulla
const DROP_Z := -4.7
const CROSS_Z := -6.0
const CURTAIN_Z := 0.45
const FLY_OUT := 6.2  # nostettu kangas tämän verran ylös (yläverhon taakse)
const PULL_S := 1.4  # köyden veto
const SHAKE_S := 1.2  # ukkospellin ravistus
const TABLE := Vector3(-7.4, 0, -3.05)
const TABLE_H := 0.82
const SHEET := Vector3(-9.15, 0, -2.2)
const RAIL_Z := -3.0
const ROPE_X := [7.0, 7.6, 8.2, 8.8]
const ROPE_NAMES := ["1 TUPA", "2 METSÄ", "3 KUU", "4 ESIRIPPU"]
const PATH := [Vector3(-8.6, 0, -2.2), Vector3(-6.3, 0, -2.2), Vector3(-6.3, 0, CROSS_Z), Vector3(6.3, 0, CROSS_Z),
	Vector3(6.3, 0, -2.2), Vector3(8.8, 0, -2.2)]
const WAIT_SPOT := {"L": Vector3(-5.75, 0, -1.15), "R": Vector3(5.75, 0, -1.15)}
const OFF_SPOT := {"L": Vector3(-7.6, 0, -0.5), "R": Vector3(6.9, 0, -0.3)}
const DIRECTOR := Vector3(7.7, 0, -0.55)
const PROPS := ["pannu", "kirje", "lyhty", "sateenvarjo"]
const PROP_NAMES := {"pannu": "kahvipannu", "kirje": "kirje", "lyhty": "lyhty", "sateenvarjo": "sateenvarjo"}
const SIDE_NAMES := {"L": "vasempaan", "R": "oikeaan"}
const BG := Color(0.08, 0.07, 0.06, 0.84)
const PAPER := Color(0.98, 0.94, 0.82, 0.96)
const INK := Color(0.2, 0.14, 0.08)

## Vihjeet: rope = köysi (indeksi ROPE_X) ja tavoitetila (true = alhaalla näkyvissä), prop = esine näyttelijälle
## kulissiin, ukkonen = ukkospelti, vaihto = pimeässä useampi köysi (ropes: {indeksi: tila}).
const CUES := {
	"ylos": {"kind": "rope", "rope": 3, "down": false, "win": 7.0, "card": "ESIRIPPU YLÖS · köysi 4"},
	"pannu": {"kind": "prop", "prop": "pannu", "actor": "matti", "side": "L", "card": "KAHVIPANNU vasempaan kulissiin (Matti)"},
	"ukko1": {"kind": "ukkonen", "win": 5.0, "card": "UKKOSPELTI: \"myrsky nousee\""},
	"kirje": {"kind": "prop", "prop": "kirje", "actor": "neuvos", "side": "R", "card": "KIRJE oikeaan kulissiin (kauppaneuvos)"},
	"vaihto": {"kind": "vaihto", "ropes": {0: false, 1: true}, "win": 20.0, "card": "VAIHTO PIMEÄSSÄ: tupa ylös (1), metsä alas (2)"},
	"kuu": {"kind": "rope", "rope": 2, "down": true, "win": 5.0, "card": "KUU ALAS: \"kuu nousee\" · köysi 3"},
	"lyhty": {"kind": "prop", "prop": "lyhty", "actor": "matti", "side": "L", "card": "LYHTY vasempaan kulissiin (Matti)"},
	"ukko2": {"kind": "ukkonen", "win": 5.0, "card": "UKKOSPELTI: \"Tulen!\""},
	"alas": {"kind": "rope", "rope": 3, "down": true, "win": 9.0, "card": "ESIRIPPU ALAS · köysi 4"},
}

## Käsikirjoitus: say = repliikki (puhuja, teksti; go = avainrepliikki avaa vihjeen ikkunan), whisper = inspisientin kuiskaus
## (open = vihje auki), need = esinevihjeen määräaika, enter / exit = näyttelijä lavalle tai kulissiin, wait = tauko,
## blackout = pimeä vaihto (odottaa vihjettä), light = valot, end = loppu. Esinevihjeen repliikit valitaan tuloksen mukaan
## (ok / vaara / tyhja).
const SCRIPT := [
	{"t": "narrate", "text": "Ensi-ilta: KAUPPANEUVOKSEN KOSINTA. Sali on täynnä. Olet lavamies: kuuntele inspisientin kuiskauksia.", "dur": 3.5},
	{"t": "whisper", "text": "Valot himmenee... Esirippu ylös! Köysi 4, aivan vieressäsi.", "open": "ylos", "go": "ylos", "dur": 3.0},
	{"t": "wait_cue", "cue": "ylos"},
	{"t": "say", "who": "hilma", "text": "Voi tätä aamua. Kauppaneuvos tulee kosimaan, eikä talossa ole kahvia keitetty!"},
	{"t": "whisper", "text": "Matti tulee kohta vasemmalta. Hän tarvitsee KAHVIPANNUN. Pöytä on vasemmassa kulississa, juokse takakautta!",
		"open": "pannu", "dur": 5.0},
	{"t": "say", "who": "hilma", "text": "Matti! Missä se poika taas viipyy?"},
	{"t": "say", "who": "hilma", "text": "Aina se on navetassa, kun pitäisi olla tuvassa."},
	{"t": "say", "who": "hilma", "text": "Ja kahvit keittämättä. Mitä se kauppaneuvos meistä ajattelee?"},
	{"t": "say", "who": "hilma", "text": "Ja verhot pesemättä. Ja lattia lakaisematta. Ja minä tukka pystyssä!"},
	{"t": "need", "cue": "pannu"},
	{"t": "enter", "who": "matti", "side": "L", "to": Vector3(-2.1, 0, -1.7)},
	{"t": "say", "who": "matti", "cue": "pannu", "ok": "Täällä ollaan, äiti! Ja pannu mukana.",
		"vaara": "Täällä ollaan, äiti! Ja... %s mukana?", "tyhja": "Täällä ollaan, äiti! Pannu... jäi navettaan."},
	{"t": "say", "who": "hilma", "cue": "pannu", "ok": "Laita tulille. Ja kuuntele: taivas mustenee.",
		"vaara": "Pannu, Matti. KAHVIPANNU. No, taivas mustenee kuitenkin.", "tyhja": "No keitetään sitten navetassa. Kuuntele: taivas mustenee."},
	{"t": "whisper", "text": "Ukkospelti, kun Matti sanoo: \"myrsky nousee\"! Pelti on vasemmassa kulississa.", "open": "ukko1", "dur": 4.0},
	{"t": "say", "who": "matti", "text": "Niin mustenee. Kuulkaa, äiti..."},
	{"t": "say", "who": "matti", "text": "...myrsky nousee!", "go": "ukko1"},
	{"t": "say", "who": "hilma", "text": "Herra varjele! Juuri kun vieraita tulee."},
	{"t": "whisper", "text": "Kauppaneuvos tulee oikealta KIRJEEN kanssa. Kirje oikeaan kulissiin!", "open": "kirje", "dur": 4.5},
	{"t": "say", "who": "matti", "text": "Ehkä se ei tule tässä säässä."},
	{"t": "say", "who": "hilma", "text": "Tulee se. Se on luvannut tuoda kirjeen, jossa kaikki lukee."},
	{"t": "say", "who": "matti", "text": "Mikä kirje?"},
	{"t": "say", "who": "hilma", "text": "Kosintakirje, poika. Paperilla se on varmempi."},
	{"t": "say", "who": "matti", "text": "Minä menen katsomaan, onko lehmät sisällä."},
	{"t": "exit", "who": "matti", "side": "L"},
	{"t": "say", "who": "hilma", "text": "Mene, mene. Ja pese kädet, ennen kuin tulet takaisin!"},
	{"t": "need", "cue": "kirje"},
	{"t": "enter", "who": "neuvos", "side": "R", "to": Vector3(1.4, 0, -1.8)},
	{"t": "say", "who": "neuvos", "text": "Hyvää päivää, rouva! Kauppaneuvos Kärnä, Kajaanista."},
	{"t": "say", "who": "neuvos", "cue": "kirje", "ok": "Tässä on kirje. Lukekaa se vasta, kun minä olen lähtenyt.",
		"vaara": "Tässä on kirje... eikun %s. Anteeksi, otin väärän salkun.", "tyhja": "Kirje... minä unohdin kirjeen! Sanon sen sitten suoraan."},
	{"t": "say", "who": "hilma", "text": "Lukekaa se itse, herra kauppaneuvos. Minulta jäi lasit metsään."},
	{"t": "say", "who": "neuvos", "text": "Metsään! Sitten mennään metsään. Heti!"},
	{"t": "exit", "who": "hilma", "side": "L"},
	{"t": "exit", "who": "neuvos", "side": "R"},
	{"t": "whisper", "text": "VAIHTO! Pimeää. Tupa ylös, köysi 1, ja metsä alas, köysi 2!", "open": "vaihto", "go": "vaihto", "dur": 4.0},
	{"t": "blackout", "cue": "vaihto"},
	{"t": "enter", "who": "hilma", "side": "L", "to": Vector3(-1.0, 0, -2.0)},
	{"t": "enter", "who": "neuvos", "side": "R", "to": Vector3(1.0, 0, -1.9)},
	{"t": "wait", "dur": 2.5},
	{"t": "say", "who": "neuvos", "text": "Täällä on pimeää kuin säkissä."},
	{"t": "whisper", "text": "Kuu alas, kun Hilma sanoo: \"katsokaa, kuu nousee\". Köysi 3!", "open": "kuu", "dur": 4.0},
	{"t": "say", "who": "hilma", "text": "Odottakaa vähän. Kohta näkyy."},
	{"t": "say", "who": "hilma", "text": "Katsokaa, kuu nousee!", "go": "kuu"},
	{"t": "say", "who": "neuvos", "text": "No nyt näkee. Mutta missä ne lasit on?"},
	{"t": "whisper", "text": "Matti tulee vasemmalta LYHDYN kanssa. Lyhty vasempaan kulissiin!", "open": "lyhty", "dur": 4.5},
	{"t": "say", "who": "hilma", "text": "Ne oli tässä kannon päällä. Tai tuossa."},
	{"t": "say", "who": "neuvos", "text": "Rouva, minä en näe kantoja. Minä näen vain teidät."},
	{"t": "say", "who": "hilma", "text": "Voi kauppaneuvos... Ei tässä iässä."},
	{"t": "say", "who": "neuvos", "text": "Iässä! Minä olen vasta seitsemänkymmentä."},
	{"t": "need", "cue": "lyhty"},
	{"t": "enter", "who": "matti", "side": "L", "to": Vector3(-2.3, 0, -1.6)},
	{"t": "say", "who": "matti", "cue": "lyhty", "ok": "Äiti! Toin lyhdyn, ettei kukaan eksy.",
		"vaara": "Äiti! Toin... %s. Valaiseekohan se?", "tyhja": "Äiti! Lyhty jäi tupaan, mutta minä löysin teidät äänestä."},
	{"t": "say", "who": "hilma", "text": "Ja tuossa ne lasit on! Annahan se kirje, kauppaneuvos."},
	{"t": "whisper", "text": "Viimeinen ukkonen, kun Hilma sanoo: \"Tulen!\" Sitten heti esirippu alas, köysi 4!", "open": "ukko2", "dur": 4.5},
	{"t": "say", "who": "neuvos", "text": "Kirjeessä lukee vain yksi sana: tuletteko?"},
	{"t": "say", "who": "hilma", "text": "Tulen!", "go": "ukko2"},
	{"t": "say", "who": "matti", "text": "No sitten keitetään kahvit. Taas."},
	{"t": "say", "who": "neuvos", "text": "Ja minä tuon ensi kerralla pannun itse."},
	{"t": "whisper", "text": "Nyt! Esirippu alas, köysi 4!", "open": "alas", "go": "alas", "dur": 3.0},
	{"t": "say", "who": "hilma", "text": "Loppu hyvin, kaikki hyvin!"},
	{"t": "wait_cue", "cue": "alas"},
	{"t": "wait", "dur": 2.2},  # esirippu laskeutuu loppuun ennen aplodeja
	{"t": "end"},
]
const ACTORS := {
	"hilma": {"name": "Hilma", "look": {"kuka": "hilma_teatteri", "model": "female", "shirt": Color(0.42, 0.18, 0.2), "pants": Color(0.25, 0.14, 0.16), "shoes": Color(0.15, 0.1, 0.08),
		"shoe": "kavelykenka", "hair": "", "old": false, "perm_col": Color(0.55, 0.42, 0.3), "hair_color": Color(0.55, 0.42, 0.3), "height": 1.64,
		"skin": Color(1.0, 0.88, 0.8), "skirt": Color(0.3, 0.16, 0.18), "shorts_y": 0.35, "bare_skin": Color(0.55, 0.42, 0.36), "belly": 0.3}},
	"matti": {"name": "Matti", "look": {"kuka": "matti", "shirt": Color(0.78, 0.74, 0.62), "pants": Color(0.24, 0.26, 0.32), "shoes": Color(0.2, 0.14, 0.1),
		"shoe": "saapas", "hair": "Hair_SimpleParted", "hair_color": Color(0.75, 0.6, 0.35), "height": 1.8, "skin": Color(1.0, 0.86, 0.76),
		"flannel": true, "bulk": -0.2}},
	"neuvos": {"name": "Kauppaneuvos", "look": {"shirt": Color(0.12, 0.12, 0.15), "pants": Color(0.12, 0.12, 0.15), "shoes": Color(0.05, 0.05, 0.05),
		"shoe": "tyokenka", "hair": "Hair_Buzzed", "old": true, "hair_color": Color(0.8, 0.8, 0.78), "height": 1.72, "skin": Color(0.98, 0.8, 0.72),
		"belly": 0.95, "beard": true}},
}

var drunk := 0.0
var seed_i := 0
var bot := false  # testi: syöte press()/hold_dir()-kutsuilla ja aika advance()-kutsuilla
var start_min := 18.0 * 60.0

var _t := 0.0
var _ended := false
var _press := false
var _dir := 0
var _goto_s := -1.0  # testi: juokse tähän polun kohtaan (walk_to), ei yli
var _s := 0.0  # pelaajan paikka polulla (m)
var _path_len: Array = []  # kumulatiivinen pituus pisteisiin
var _stations: Array = []  # [{"id", "s", "face": Vector3, "label"}]
var _holding := ""  # pelaajan kädessä oleva esine
var _choosing := false
var _choice := 0
var _busy := 0.0  # vedon tai ravistuksen jäljellä oleva aika
var _busy_kind := ""
var _busy_rope := -1
var _line := 0  # SCRIPT-rivin indeksi
var _line_t := 0.0
var _line_dur := 0.0
var _speaker := ""
var _speech := ""
var _whisper := ""
var _whisper_t := 0.0
var _narr := ""
var _narr_t := 0.0
var _open: Dictionary = {}  # vihje -> {"go": bool, "left": float}
var _done: Dictionary = {}  # vihje -> "ok" / "myoha" / "vaara" / "tyhja"
var _given: Dictionary = {}  # näyttelijä -> esine (kulississa annettu, avoimeen esinevihjeeseen)
var _used: Dictionary = {}  # näyttelijä -> esine, jonka hän toi lavalle (sisääntulon repliikit)
var _ok := 0
var _wrong := 0
var _late := 0
var _laugh_t := 0.0
var _flash_t := 0.0
var _dark := false
var _st := "esitys"  # esitys | loppu
var _end_t := -1.0
var _clap_t := 0.0
var _kumarrukset := 0  # lopun kumarrukset: 2 = loistava ensi-ilta (ruusut), 1 = kelpo, 0 = esirippu pysyy kiinni
var _ruusut: Array = []  # [solmu, lähtö, maali, alkuhetki, pyörintä]

var _cam: Camera3D
var _prev_cam: Camera3D
var _hud: CanvasLayer
var _hud_c: Control
var _keys: Control
var _pl: Node3D
var _dir_node: Node3D  # inspisientti
var _actors: Dictionary = {}  # id -> Node3D
var _walk: Dictionary = {}  # id -> kohde (Vector3), lavalla kävely
var _carry: Dictionary = {}  # hahmo-id tai "pl" -> esine-Node3D
var _props: Dictionary = {}  # esine -> Node3D
var _prop_home: Dictionary = {}  # esine -> paikka pöydällä
var _fly: Array = []  # köysien kankaat (Node3D), indeksi = köysi
var _fly_down: Array = [true, false, false, true]  # tupa alhaalla, metsä ja kuu ylhäällä, esirippu kiinni
var _fly_y: Array = [0.0, FLY_OUT, FLY_OUT, 0.0]
var _fly_base: Array = [0.0, 0.0, 3.5, 0.0]  # alas laskettuna (kuun korkeus)
var _ropes: Array = []  # köysien merkit (vetokohta)
var _sheet: Node3D
var _furniture: Node3D
var _stage_lights: Array = []
var _blue_lights: Array = []
var _house_light: OmniLight3D
var _env: Environment
var _thunder: AudioStreamPlayer
var _clap: AudioStreamPlayer
var _laugh: AudioStreamPlayer
var _cam_pos := Vector3.ZERO
var _cam_look := Vector3.ZERO


func _ready() -> void:
	add_to_group("esc_lopettaa")
	seed(seed_i if seed_i != 0 else int(Time.get_ticks_usec()))
	_build_path()
	_build_stage()
	_build_drops()
	_build_wings()
	_build_people()
	_prev_cam = get_viewport().get_camera_3d()
	_cam = Camera3D.new()
	_cam.fov = 50.0
	_cam.far = 200.0
	add_child(_cam)
	_cam.current = true
	_build_hud()
	_thunder = _player(_noise_stream("ukkonen"), -4.0)
	_clap = _player(Sfx.stream("aplodit_sali"), -3.0)
	_laugh = _player(_noise_stream("nauru"), -12.0)
	_s = _station("koysi3").s
	_place_player(0.0)
	_frame_cam(1.0)
	_begin_line()


func _player(st: AudioStream, db: float) -> AudioStreamPlayer:
	var p := AudioStreamPlayer.new()
	p.bus = "SFX"
	p.stream = st
	p.volume_db = db
	add_child(p)
	return p


# --- Syöte (myös testi) ----------------------------------------------------------------------------------------------

func press() -> void:
	_press = true


func hold_dir(d: int) -> void:
	_dir = d
	_goto_s = -1.0


## Testi: juokse polulla kohtaan s ja pysähdy siihen (ohjelmoitu lavamies ei heilu aseman ympärillä).
func walk_to(s: float) -> void:
	_goto_s = s


func state() -> String:
	if _st == "loppu":
		return "loppu"
	if _choosing:
		return "poyta"
	if _busy > 0.0:
		return _busy_kind
	return "esitys"


func score() -> float:
	return clampf((float(_ok) - float(_wrong) * 0.25) / float(CUES.size()), 0.0, 1.0)


func info() -> Dictionary:
	return {"ok": _ok, "cues": CUES.size(), "wrong": _wrong, "late": _late, "done": _done.size()}


func open_cues() -> Dictionary:
	return _open


## Aseman paikka polulla (testi ja mini-kartta).
func _station(id: String) -> Dictionary:
	for st: Dictionary in _stations:
		if st.id == id:
			return st
	return {}


func station_s(id: String) -> float:
	return float(_station(id).get("s", 0.0))


func player_s() -> float:
	return _s


func holding() -> String:
	return _holding


func choice() -> String:
	return PROPS[_choice]


# --- Kulku -----------------------------------------------------------------------------------------------------------

func _process(delta: float) -> void:
	if _ended or bot:
		return  # testi kuljettaa aikaa advance()-kutsuilla
	if Input.is_action_just_pressed("mount") or Input.is_key_pressed(KEY_ESCAPE):
		_end(true)
		return
	var d := 0
	if Input.is_action_pressed("left"):
		d -= 1
	if Input.is_action_pressed("right"):
		d += 1
	_dir = d
	var just := Input.is_action_just_pressed("interact")
	var step := 0
	if _choosing:
		if Input.is_action_just_pressed("left"):
			step = -1
		elif Input.is_action_just_pressed("right"):
			step = 1
	_step(minf(delta, 0.1), just, step)


## Testin aika-askel: press()/hold_dir()-syöte tähän askeleeseen (pöydällä hold_dir valitsee esineen).
func advance(dt: float) -> void:
	var just := _press
	_press = false
	var step := 0
	if _choosing:
		step = _dir
		_dir = 0
	_step(dt, just, step)


func _step(delta: float, just: bool, step: int) -> void:
	_t += delta
	_whisper_t -= delta
	_narr_t -= delta
	_laugh_t -= delta
	_flash_t -= delta
	_clap_t -= delta
	if _st == "loppu":
		if _end_t >= 0.0 and _t - _end_t > [4.0, 5.4, 7.6][_kumarrukset] and not bot:
			_end(false)
	else:
		_player_tick(delta, just, step)
		_script_tick(delta)
		_cue_tick(delta)
	_animate(delta)
	if _st == "loppu" and _kumarrukset > 0:
		_kumarrus_tick()
	_frame_cam(delta)
	_hud_c.queue_redraw()


func _player_tick(delta: float, just: bool, step: int) -> void:
	if _busy > 0.0:
		_busy -= delta
		if _busy <= 0.0:
			_finish_busy()
		return
	if _choosing:
		if step != 0:
			_choice = wrapi(_choice + step, 0, PROPS.size())
			Sfx.play("step_wood", -16.0, 1.8)
		if just:
			_choosing = false
			_take(PROPS[_choice])
		return
	if _goto_s >= 0.0 and not _choosing:
		_dir = 0 if absf(_goto_s - _s) < 0.001 else (1 if _goto_s > _s else -1)
		_s = move_toward(_s, _goto_s, RUN * delta)
	elif _dir != 0:
		_s = clampf(_s + float(_dir) * RUN * delta, 0.0, float(_path_len[-1]))
	_place_player(delta)
	if just:
		var st := _at_station()
		if st.is_empty():
			_say_narr("Täällä ei ole mitään tehtävää. Asemat: rekvisiittapöytä ja ukkospelti vasemmalla, köydet oikealla.", 2.5)
		else:
			_act(st)


func _at_station() -> Dictionary:
	var best := {}
	var bd := NEAR
	for st: Dictionary in _stations:
		var d := absf(float(st.s) - _s)
		if d <= bd:
			bd = d
			best = st
	return best


func _act(st: Dictionary) -> void:
	var id: String = st.id
	if id.begins_with("koysi"):
		var r := int(id.substr(5))
		_busy = PULL_S
		_busy_kind = "koysi"
		_busy_rope = r
		_pl.play("Idle", 0.2)
		Sfx.play("rattle", -10.0, 0.6)
	elif id == "ukkonen":
		_busy = SHAKE_S
		_busy_kind = "ukkonen"
		_pl.play("Idle", 0.2)
		_thunder.play()
		_flash_t = 0.25
		_check_thunder()
	elif id == "poyta":
		if _holding != "":
			_put_back()
		_choosing = true
		_choice = 0
		_pl.play("Idle", 0.2)
	elif id == "anna_L" or id == "anna_R":
		_give(id.substr(5))


## Köyden veto valmis: kangas liikkuu (lasku tai nosto) ja vihje tarkistetaan.
func _finish_busy() -> void:
	_pl.clear_ik()
	if _busy_kind == "koysi" and _busy_rope >= 0:
		var r := _busy_rope
		_fly_down[r] = not _fly_down[r]
		_check_rope(r)
	_busy_kind = ""
	_busy_rope = -1


func _check_rope(r: int) -> void:
	for id: String in _open.keys():
		var c: Dictionary = CUES[id]
		var o: Dictionary = _open[id]
		if c.kind == "rope" and int(c.rope) == r:
			if o.go and bool(_fly_down[r]) == bool(c.down):
				_resolve(id, "ok")
				return
			if not o.go:
				_wrong += 1
				_mistake("Liian aikaisin! %s liikkui ennen vihjettä." % ROPE_NAMES[r].substr(2).capitalize())
				return
		if c.kind == "vaihto" and (c.ropes as Dictionary).has(r):
			if bool(_fly_down[r]) != bool(c.ropes[r]):
				_wrong += 1
				_mistake("Väärään suuntaan: %s." % ROPE_NAMES[r].substr(2).capitalize())
			elif _vaihto_ready(c):
				_resolve(id, "ok")
			return
	_wrong += 1
	_mistake("Väärä köysi: %s liikkui kesken kohtauksen. Yleisö nauraa." % ROPE_NAMES[r].substr(2).capitalize())


func _vaihto_ready(c: Dictionary) -> bool:
	for r: int in (c.ropes as Dictionary).keys():
		if bool(_fly_down[r]) != bool(c.ropes[r]):
			return false
	return true


func _check_thunder() -> void:
	for id: String in _open.keys():
		var c: Dictionary = CUES[id]
		if c.kind == "ukkonen":
			if _open[id].go:
				_resolve(id, "ok")
			else:
				_wrong += 1
				_mistake("Ukkonen jyrisi liian aikaisin. Näyttelijät katsovat kattoon.")
			return
	_wrong += 1
	_mistake("Ukkonen kesken rauhallista kohtausta! Yleisö nauraa.")


func _mistake(t: String) -> void:
	_say_narr(t, 3.0)
	_laugh_t = 2.5
	_laugh.play()
	Sfx.palaute("virhe", -6.0)


func _take(p: String) -> void:
	for k: String in _carry.keys():
		if _carry[k] == _props[p]:
			_say_narr("%s on jo näyttelijällä." % PROP_NAMES[p].capitalize(), 2.0)
			return
	_holding = p
	_carry["pl"] = _props[p]
	_props[p].rotation = Vector3.ZERO
	Sfx.nappi("poiminta", -3.0)
	_say_narr("Otit pöydältä: %s." % PROP_NAMES[p], 2.0)


func _put_back() -> void:
	var p := _holding
	_carry.erase("pl")
	_props[p].position = _prop_home[p]
	_props[p].rotation = Vector3.ZERO
	_holding = ""


## Esine kulississa odottavalle näyttelijälle. Väärä esine menee silti (näyttelijä joutuu improvisoimaan).
func _give(side: String) -> void:
	var who := ""
	for id: String in _open.keys():
		var c: Dictionary = CUES[id]
		if c.kind == "prop" and c.side == side:
			who = c.actor
	if who == "":
		_say_narr("Kukaan ei odota tässä kulississa esinettä.", 2.0)
		return
	if _holding == "":
		_say_narr("%s ojentaa kättä, mutta sinulla ei ole mitään. Pöytä on vasemmassa kulississa." % ACTORS[who].name, 2.5)
		return
	_given[who] = _holding
	_carry.erase("pl")
	_carry[who] = _props[_holding]
	Sfx.play("cloth", -8.0)
	_say_narr("Annoit: %s → %s." % [PROP_NAMES[_holding], ACTORS[who].name], 2.0)
	_holding = ""


## Vihje ratkesi: ok, myöhä (hoitui muiden voimin), väärä tai tyhjä (esine).
func _resolve(id: String, how: String) -> void:
	_open.erase(id)
	_done[id] = how
	if how == "ok":
		_ok += 1
		Sfx.palaute("onnistuminen", -8.0)
	elif how == "myoha":
		_late += 1
		Sfx.palaute("virhe", -8.0)
	var c: Dictionary = CUES[id]
	if how != "ok" and c.kind == "rope":
		_fly_down[int(c.rope)] = bool(c.down)  # inspisientti vetää itse
		_say_narr("Liian myöhään: inspisientti juoksee ja vetää köyttä itse.", 2.5)
	elif how != "ok" and c.kind == "vaihto":
		for r: int in (c.ropes as Dictionary).keys():
			_fly_down[r] = bool(c.ropes[r])
		_say_narr("Vaihto venyi. Muut lavamiehet hoitivat loput, yleisö odotti pimeässä.", 3.0)
	elif how == "myoha" and c.kind == "ukkonen":
		_say_narr("Ukkonen jäi jyrisemättä. Näyttelijät jatkavat kuin olisi jyrissyt.", 2.5)


func _cue_tick(delta: float) -> void:
	for id: String in _open.keys():
		var o: Dictionary = _open[id]
		if o.go:
			o.left = float(o.left) - delta
			if float(o.left) <= 0.0:
				_resolve(id, "myoha")


# --- Käsikirjoitus ---------------------------------------------------------------------------------------------------

func _begin_line() -> void:
	_line_t = 0.0
	_line_dur = 0.0
	if _line >= SCRIPT.size():
		return
	var e: Dictionary = SCRIPT[_line]
	match str(e.t):
		"narrate":
			_say_narr(e.text, e.dur)
			_line_dur = e.dur
		"whisper":
			_whisper = e.text
			_whisper_t = float(e.dur) + 1.5
			_line_dur = e.dur
			if e.has("open"):
				_open[e.open] = {"go": false, "left": float(CUES[e.open].get("win", 0.0))}
				if CUES[e.open].kind == "prop":
					_to_wait(CUES[e.open].actor, CUES[e.open].side)
			if e.has("go"):
				_go(e.go)
		"say":
			_speaker = e.who
			_speech = _line_text(e)
			_line_dur = 1.4 + _speech.length() * 0.05
			if e.has("go"):
				_go(e.go)
			var a: Node3D = _actors[_speaker]
			a.play("Idle_Talking", 0.25)
		"need":
			var id: String = e.cue
			if _open.has(id):
				var c: Dictionary = CUES[id]
				var g: String = _given.get(c.actor, "")
				_resolve(id, "ok" if g == c.prop else ("vaara" if g != "" else "tyhja"))
				_used[c.actor] = g  # repliikit lukevat tämän; seuraavaa esinevihjettä varten näyttelijän käsi tyhjäksi
				_given.erase(c.actor)
				if g != c.prop:
					_wrong += 1 if g != "" else 0
					_late += 0 if g != "" else 1
		"enter":
			var a: Node3D = _actors[e.who]
			if not a.visible:
				a.position = OFF_SPOT[e.side]
				a.visible = true
			_walk[e.who] = e.to
			_line_dur = 0.6
		"exit":
			_walk[e.who] = OFF_SPOT[e.side]
			_line_dur = 1.2
		"wait":
			_line_dur = e.dur
		"wait_cue", "blackout":
			_line_dur = 0.5
			if str(e.t) == "blackout":
				_dark = true
				_furniture.visible = false
		"end":
			_finish()


func _line_text(e: Dictionary) -> String:
	if e.has("text"):
		return e.text
	var how: String = _done.get(e.cue, "tyhja")
	if how == "ok":
		return e.ok
	var c: Dictionary = CUES[e.cue]
	var g: String = _used.get(c.actor, "")
	if g != "" and g != c.prop:
		return str(e.vaara) % PROP_NAMES[g] if str(e.vaara).contains("%s") else str(e.vaara)
	return e.tyhja


func _go(id: String) -> void:
	if _open.has(id):
		_open[id].go = true


func _script_tick(delta: float) -> void:
	if _line >= SCRIPT.size():
		return
	_line_t += delta
	var e: Dictionary = SCRIPT[_line]
	var wait := false
	match str(e.t):
		"wait_cue", "blackout":
			wait = _open.has(e.cue)
		"enter":
			wait = _walk.has(e.who) and _line_t < 6.0
	if _line_t >= _line_dur and not wait:
		if str(e.t) == "say":
			var a: Node3D = _actors[_speaker]
			a.play("Idle", 0.3)
			_speech = ""
			_speaker = ""
		if str(e.t) == "blackout":
			_dark = false
			_furniture.visible = false
		_line += 1
		_begin_line()


## Näyttelijä kulissiin odottamaan esinettä (näkymättömästä suoraan, lavalta kävellen).
func _to_wait(who: String, side: String) -> void:
	var a: Node3D = _actors[who]
	if not a.visible:
		a.visible = true
		a.position = WAIT_SPOT[side]
	else:
		_walk[who] = WAIT_SPOT[side]


func _say_narr(t: String, secs: float) -> void:
	_narr = t
	_narr_t = secs


func _finish() -> void:
	_st = "loppu"
	_end_t = _t
	_clap.play()
	_clap_t = 9.0
	var s := score()
	_kumarrukset = 2 if s >= 0.8 else (1 if s >= 0.5 else 0)
	if _kumarrukset > 0:
		_kumarrus_alkaa()
	else:
		_clap.volume_db = -14.0  # vaisut kohteliaat taputukset
	var grade := "Aplodit eivät lopu! Ohjaaja halaa sinua kulisseissa." if s >= 0.8 else \
		("Ihan kelpo ensi-ilta. Muutama kömmähdys, mutta kukaan ei huomannut... melkein." if s >= 0.5 else
		"Ohjaaja: \"Huomenna joku muu vetää köysiä.\"")
	_say_narr("Esirippu! %d / %d vihjettä ajallaan, virheitä %d. %s" % [_ok, CUES.size(), _wrong, grade], 99.0)
	Sfx.palaute("onnistuminen" if s >= 0.8 else "havio")


## Esiripun eteen kumartamaan: esirippu nousee, näyttelijät ovat rivissä rampin edessä, ja loistavasta ensi-illasta
## katsomosta lentää ruusuja. Ohjaaja ja pelaaja iloitsevat kulisseissa.
func _kumarrus_alkaa() -> void:
	_walk.clear()
	_dark = false
	var k := 0
	for id: String in ["matti", "hilma", "neuvos"]:
		var a: Node3D = _actors[id]
		a.visible = true
		a.position = Vector3(-1.35 + 1.35 * k, 0, -0.75)
		a.rotation.y = B.yaw_to(Vector3(0, 0, 1))
		a.play("Idle", 0.0)
		k += 1
	for id: String in _carry.keys():
		if id != "pl":
			(_carry[id] as Node3D).visible = false
			_carry.erase(id)
	if _kumarrukset == 2:
		var rng := RandomNumberGenerator.new()
		rng.seed = 5
		for i in 11:
			var n := _ruusu()
			add_child(n)
			n.visible = false
			_ruusut.append([n, Vector3(rng.randf_range(-3.0, 3.0), 0.6, 5.0), Vector3(rng.randf_range(-2.3, 2.3), 0.03, rng.randf_range(-0.15, 0.3)),
				2.6 + i * 0.26, rng.randf_range(5.0, 9.0), rng.randf() * TAU])


func _ruusu() -> Node3D:
	var n := Node3D.new()
	B.mesh(n, B.cyl(0.006, 0.006, 0.42, 6), Vector3.ZERO, Color(0.16, 0.42, 0.18))
	B.mesh(n, B.cyl(0.045, 0.02, 0.06, 10), Vector3(0, 0.23, 0), Color(0.78, 0.05, 0.1))
	B.mesh(n, B.sphere(0.034, 10), Vector3(0, 0.255, 0), Color(0.62, 0.02, 0.07))
	for k in 5:
		var a := TAU * k / 5.0
		B.mesh(n, B.boxm(Vector3(0.035, 0.05, 0.008)), Vector3(cos(a) * 0.035, 0.25, sin(a) * 0.035), Color(0.88, 0.1, 0.15), Vector3(0, 90.0 - rad_to_deg(a), 0))
	for k in 3:
		B.mesh(n, B.boxm(Vector3(0.07, 0.004, 0.035)), Vector3(0.035 if k % 2 == 0 else -0.035, -0.08 + k * 0.08, 0), Color(0.2, 0.5, 0.22), Vector3(0, 0, 25 if k % 2 == 0 else -25))
	return n


## Kumarrusten ja ruusujen liike loppukohtauksen kellosta.
func _kumarrus_tick() -> void:
	var u := _t - _end_t
	if u >= 0.7 and _fly_down[3]:  # esirippu nousee, kulisseissa iloitaan
		_fly_down[3] = false
		Riemu.juhli(self, [_dir_node, _pl], 3 if _kumarrukset == 2 else 2, 3.6, false)
	var b := smoothstep(2.4, 2.9, u) * (1.0 - smoothstep(3.5, 4.1, u))
	if _kumarrukset == 2:
		b += smoothstep(5.0, 5.5, u) * (1.0 - smoothstep(6.2, 6.8, u))
	for id: String in _actors:
		var a: Node3D = _actors[id]
		a.set_override("spine_01", Vector3.RIGHT, -0.42 * b)
		a.set_override("spine_02", Vector3.RIGHT, -0.3 * b)
		a.set_override("neck_01", Vector3.RIGHT, -0.2 * b)
	for r: Array in _ruusut:
		var k := clampf((u - float(r[3])) / 0.85, 0.0, 1.0)
		var n: Node3D = r[0]
		n.visible = k > 0.0
		n.position = (r[1] as Vector3).lerp(r[2], k) + Vector3.UP * 4.0 * 1.35 * k * (1.0 - k)
		n.rotation = Vector3(PI / 2.0 + (1.0 - k) * float(r[4]), float(r[5]), 0.0)


func _end(quit: bool) -> void:
	if _ended:
		return
	_ended = true
	for p: AudioStreamPlayer in [_thunder, _clap, _laugh]:
		p.stop()
	if is_instance_valid(_prev_cam):
		_prev_cam.current = true
	finished.emit(score(), quit and _st != "loppu", info())
	queue_free()


func clock_text() -> String:
	var m := start_min + 15.0 + _t / 2.0  # näytös alkaa vartin yli; tiivistetty
	return "%d.%02d" % [int(m / 60.0) % 24, int(m) % 60]


# --- Polku ja pelaaja ------------------------------------------------------------------------------------------------

func _build_path() -> void:
	var acc := 0.0
	_path_len = [0.0]
	for i in range(1, PATH.size()):
		acc += (PATH[i] as Vector3).distance_to(PATH[i - 1])
		_path_len.append(acc)
	var add := func(id: String, p: Vector3, face: Vector3, label: String) -> void:
		_stations.append({"id": id, "s": _s_of(p), "face": face, "label": label})
	add.call("ukkonen", Vector3(-8.6, 0, -2.2), Vector3(-1, 0, 0), "ravista ukkospeltiä")
	add.call("poyta", Vector3(TABLE.x, 0, -2.2), Vector3(0, 0, -1), "rekvisiittapöytä")
	add.call("anna_L", Vector3(-6.3, 0, -2.2), Vector3(0.5, 0, 1).normalized(), "anna esine näyttelijälle")
	add.call("anna_R", Vector3(6.3, 0, -2.2), Vector3(-0.5, 0, 1).normalized(), "anna esine näyttelijälle")
	for i in 4:
		add.call("koysi%d" % i, Vector3(ROPE_X[i], 0, -2.2), Vector3(0, 0, -1), "vedä köyttä %s" % ROPE_NAMES[i])


func _s_of(p: Vector3) -> float:
	var best := INF
	var bs := 0.0
	for i in range(1, PATH.size()):
		var a: Vector3 = PATH[i - 1]
		var b: Vector3 = PATH[i]
		var q := Geometry3D.get_closest_point_to_segment(p, a, b)
		if q.distance_to(p) < best:
			best = q.distance_to(p)
			bs = float(_path_len[i - 1]) + a.distance_to(q)
	return bs


func _path_point(s: float) -> Array:
	for i in range(1, PATH.size()):
		if s <= float(_path_len[i]) or i == PATH.size() - 1:
			var a: Vector3 = PATH[i - 1]
			var b: Vector3 = PATH[i]
			var k := clampf((s - float(_path_len[i - 1])) / maxf(a.distance_to(b), 0.001), 0.0, 1.0)
			return [a.lerp(b, k), (b - a).normalized()]
	return [PATH[-1], Vector3.RIGHT]


func _place_player(delta: float) -> void:
	var pp: Array = _path_point(_s)
	_pl.position = pp[0]
	var face: Vector3 = pp[1] * float(_dir)
	if _dir == 0:
		var st := _at_station()
		face = st.face if not st.is_empty() else Vector3(0, 0, 1)
	var want := B.yaw_to(face)
	_pl.rotation.y = lerp_angle(_pl.rotation.y, want, minf(1.0, delta * 12.0)) if delta > 0.0 else want
	var anim := "Sprint" if _dir != 0 else "Idle"
	if _pl.current() != anim:
		_pl.play(anim, 0.2, 1.3 if _dir != 0 else 1.0)


# --- Näyttämö --------------------------------------------------------------------------------------------------------

func _build_stage() -> void:
	# Lattia: tummat lankut koko näyttämölle ja kulisseihin, etureunassa esinäyttämö (apron).
	B.mesh(self, B.boxm(Vector3(20.0, 0.1, 8.4)), Vector3(0, -0.05, -3.2), Color(0.22, 0.17, 0.13))
	for k in 40:
		B.mesh(self, B.boxm(Vector3(0.02, 0.005, 8.4)), Vector3(-9.75 + k * 0.5, 0.002, -3.2), Color(0.15, 0.11, 0.08))
	B.mesh(self, B.boxm(Vector3(11.0, 0.1, 1.4)), Vector3(0, -0.05, 1.7), Color(0.25, 0.19, 0.14))
	B.mesh(self, B.boxm(Vector3(11.0, 1.1, 0.1)), Vector3(0, -0.6, 2.4), Color(0.12, 0.09, 0.08))  # näyttämön etureuna
	B.mesh(self, B.boxm(Vector3(24.0, 0.1, 14.0)), Vector3(0, -1.2, 7.0), Color(0.06, 0.05, 0.05))  # katsomon pimeä lattia
	B.mesh(self, B.boxm(Vector3(4.5, 1.2, 1.6)), Vector3(-7.75, -0.6, 1.8), Color(0.1, 0.08, 0.07))  # kulissien etureuna
	B.mesh(self, B.boxm(Vector3(4.5, 1.2, 1.6)), Vector3(7.75, -0.6, 1.8), Color(0.1, 0.08, 0.07))
	for x: float in [-4.5, -2.0, 0.5, 3.0]:  # ramppivalot
		B.mesh(self, B.boxm(Vector3(1.6, 0.12, 0.18)), Vector3(x + 0.75, 0.06, 2.2), Color(0.1, 0.1, 0.1))
	# Takaseinä (tiili) ja kulissien sivuseinät.
	B.mesh(self, B.boxm(Vector3(20.0, 9.0, 0.3)), Vector3(0, 4.5, -7.5), Color(0.3, 0.2, 0.17))
	for k in 18:
		B.mesh(self, B.boxm(Vector3(20.0, 0.02, 0.05)), Vector3(0, 0.3 + k * 0.5, -7.33), Color(0.22, 0.14, 0.12))
	for sx: float in [-1.0, 1.0]:
		B.mesh(self, B.boxm(Vector3(0.3, 9.0, 8.4)), Vector3(sx * 10.0, 4.5, -3.2), Color(0.28, 0.24, 0.22))
	# Näyttämöaukko leikkauskuvana: aukon sivuseinät on jätetty pois, jotta kulissit näkyvät parvelle (pilasterit
	# peittäisivät köysitelineen ja pöydän). Katosta roikkuva musta yläverho peittää nostetut kankaat, sivuverhot (legit).
	var red := Color(0.45, 0.06, 0.07)
	for sx: float in [-1.0, 1.0]:
		for z: float in [-1.4, -3.6]:
			_curtain(Vector3(sx * 5.6, 0, z), 0.9, 5.6, Color(0.06, 0.06, 0.07), 5)
	B.mesh(self, B.boxm(Vector3(20.0, 6.0, 0.3)), Vector3(0, 8.0, 1.0), Color(0.07, 0.07, 0.08))
	B.mesh(self, B.boxm(Vector3(11.4, 0.18, 0.6)), Vector3(0, 5.05, 1.0), Color(0.7, 0.55, 0.25))
	var plate := B.sign_plate(self, "KAJAANIN KAUPUNGINTEATTERI", Color(0.36, 0.22, 0.12), Color(0.95, 0.85, 0.55), 0.3,
			60, Color(0.7, 0.55, 0.25), "antiikva", {"laji": Kyltit.PUU})
	plate.position = Vector3(0, 5.5, 1.2)
	# Esirippu (köysi 4): punainen sametti poimuina.
	var cur := Node3D.new()
	add_child(cur)
	_curtain_on(cur, Vector3(0, 0, CURTAIN_Z), 10.8, 5.2, red, 26)
	_fly.resize(4)
	_fly[3] = cur
	# Valot: näyttämön yläpuolelta etuviistosta, sininen työvalo kulisseissa, katsomossa himmeä.
	for x: float in [-3.5, 0.0, 3.5]:
		var sl := SpotLight3D.new()
		sl.position = Vector3(x, 7.5, 4.5)
		sl.look_at_from_position(sl.position, Vector3(x * 0.6, 0.5, -2.0))
		sl.spot_angle = 38.0
		sl.spot_range = 20.0
		sl.light_energy = 3.0
		sl.light_color = Color(1.0, 0.9, 0.75)
		sl.shadow_enabled = x == 0.0
		add_child(sl)
		_stage_lights.append(sl)
	for sx: float in [-1.0, 1.0]:
		for z: float in [-1.8, -5.5]:
			var bl := OmniLight3D.new()
			bl.position = Vector3(sx * 7.6, 3.2, z)
			bl.omni_range = 5.5
			bl.light_energy = 1.1
			bl.light_color = Color(0.6, 0.7, 1.0)
			add_child(bl)
			_blue_lights.append(bl)
	_house_light = OmniLight3D.new()
	_house_light.position = Vector3(0, 4.0, 8.0)
	_house_light.omni_range = 14.0
	_house_light.light_energy = 0.6
	add_child(_house_light)
	var we := WorldEnvironment.new()
	_env = Environment.new()
	_env.background_mode = Environment.BG_COLOR
	_env.background_color = Color(0.02, 0.02, 0.03)
	_env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	_env.ambient_light_color = Color(0.5, 0.5, 0.6)
	_env.ambient_light_energy = 0.35
	we.environment = _env
	add_child(we)
	# Huonekalut (1. näytös): pöytä, kaksi tuolia, kahvihella; vaihdossa muut lavamiehet kantavat ne pois.
	_furniture = Node3D.new()
	add_child(_furniture)
	var wood := Color(0.5, 0.34, 0.2)
	B.mesh(_furniture, B.boxm(Vector3(1.5, 0.06, 0.8)), Vector3(0.0, 0.76, -3.0), wood)
	for dx: float in [-0.68, 0.68]:
		for dz: float in [-0.33, 0.33]:
			B.mesh(_furniture, B.boxm(Vector3(0.06, 0.73, 0.06)), Vector3(dx, 0.365, -3.0 + dz), wood.darkened(0.2))
	B.mesh(_furniture, B.boxm(Vector3(1.55, 0.02, 0.85)), Vector3(0.0, 0.8, -3.0), Color(0.9, 0.9, 0.85))  # liina
	for cx: float in [-1.2, 1.2]:
		B.mesh(_furniture, B.boxm(Vector3(0.45, 0.05, 0.45)), Vector3(cx, 0.46, -3.1), wood)
		B.mesh(_furniture, B.boxm(Vector3(0.45, 0.6, 0.05)), Vector3(cx, 0.78, -3.33), wood)
		for dx: float in [-0.19, 0.19]:
			for dz: float in [-0.19, 0.19]:
				B.mesh(_furniture, B.boxm(Vector3(0.04, 0.46, 0.04)), Vector3(cx + dx, 0.23, -3.1 + dz), wood.darkened(0.2))
	B.mesh(_furniture, B.boxm(Vector3(0.9, 0.8, 0.6)), Vector3(-3.3, 0.4, -3.9), Color(0.85, 0.83, 0.78))  # hella
	B.mesh(_furniture, B.boxm(Vector3(0.92, 0.05, 0.62)), Vector3(-3.3, 0.82, -3.9), Color(0.15, 0.15, 0.16))
	B.mesh(_furniture, B.cyl(0.1, 0.1, 2.6, 10), Vector3(-3.3, 2.1, -4.1), Color(0.2, 0.2, 0.22))


## Poimutettu verho (sivuverhot ja esirippu): vuorotellen vaaleampia ja tummempia pystypoimuja.
func _curtain(c: Vector3, w: float, h: float, col: Color, folds: int) -> void:
	var n := Node3D.new()
	add_child(n)
	_curtain_on(n, c, w, h, col, folds)


func _curtain_on(n: Node3D, c: Vector3, w: float, h: float, col: Color, folds: int) -> void:
	var fw := w / folds
	for k in folds:
		var x := c.x - w / 2.0 + fw * (k + 0.5)
		var shade := col.lightened(0.12) if k % 2 == 0 else col.darkened(0.25)
		B.mesh(n, B.cyl(fw * 0.55, fw * 0.55, h, 8), Vector3(x, h / 2.0, c.z + (0.05 if k % 2 == 0 else -0.05)), shade).scale = Vector3(1, 1, 0.5)
	B.mesh(n, B.boxm(Vector3(w, 0.14, 0.2)), Vector3(c.x, h - 0.07, c.z), col.darkened(0.4))


## Katsomo (ei käytössä: parvikamera ei näe sitä): penkkirivit ja yleisön päät (tummia, ramppivalon kajossa) parven alla.
func _build_house() -> void:
	for row in 5:
		var z := 3.4 + row * 1.0
		var y := -1.1 + row * 0.32
		B.mesh(self, B.boxm(Vector3(14.0, 0.5, 0.12)), Vector3(0, y + 0.25, z + 0.35), Color(0.32, 0.06, 0.08))
		for k in 22:
			if (k * 7 + row * 3) % 9 == 0:
				continue
			var x := -6.6 + k * 0.62 + (0.3 if row % 2 == 1 else 0.0)
			var sh := Color.from_hsv(fposmod(k * 0.17 + row * 0.31, 1.0), 0.35, 0.18)
			B.mesh(self, B.boxm(Vector3(0.42, 0.34, 0.22)), Vector3(x, y + 0.62, z + 0.25), sh)
			var hc: Color = [Color(0.08, 0.06, 0.05), Color(0.35, 0.25, 0.15), Color(0.6, 0.6, 0.58), Color(0.45, 0.3, 0.15)][(k + row) % 4]
			B.mesh(self, B.sphere(0.12, 10), Vector3(x, y + 0.92, z + 0.25), hc)


## Nostettavat kankaat (köydet 1–3): tupa, metsä ja kuu.
func _build_drops() -> void:
	# 1 TUPA: hirsiseinä, ikkuna ja ryijy.
	var tupa := Node3D.new()
	add_child(tupa)
	var log := Color(0.55, 0.38, 0.22)
	B.mesh(tupa, B.boxm(Vector3(11.2, 5.0, 0.05)), Vector3(0, 2.5, DROP_Z), log)
	for k in 16:
		B.mesh(tupa, B.cyl(0.03, 0.03, 11.2, 6), Vector3(0, 0.3 + k * 0.31, DROP_Z + 0.03), log.darkened(0.35), Vector3(0, 0, 90))
	B.mesh(tupa, B.boxm(Vector3(1.6, 1.4, 0.04)), Vector3(2.4, 2.4, DROP_Z + 0.05), Color(0.92, 0.9, 0.82))
	B.mesh(tupa, B.boxm(Vector3(1.4, 1.2, 0.04)), Vector3(2.4, 2.4, DROP_Z + 0.07), Color(0.45, 0.6, 0.78))
	B.mesh(tupa, B.boxm(Vector3(0.06, 1.2, 0.04)), Vector3(2.4, 2.4, DROP_Z + 0.09), Color(0.92, 0.9, 0.82))
	B.mesh(tupa, B.boxm(Vector3(1.4, 0.06, 0.04)), Vector3(2.4, 2.4, DROP_Z + 0.09), Color(0.92, 0.9, 0.82))
	B.mesh(tupa, B.boxm(Vector3(1.3, 1.7, 0.04)), Vector3(-1.4, 2.6, DROP_Z + 0.05), Color(0.7, 0.15, 0.12))  # ryijy
	for k in 5:
		B.mesh(tupa, B.boxm(Vector3(1.1, 0.12, 0.03)), Vector3(-1.4, 1.95 + k * 0.32, DROP_Z + 0.08),
			[Color(0.9, 0.7, 0.2), Color(0.15, 0.3, 0.5), Color(0.9, 0.85, 0.7), Color(0.2, 0.45, 0.25), Color(0.9, 0.7, 0.2)][k])
	B.mesh(tupa, B.boxm(Vector3(0.8, 0.5, 0.04)), Vector3(-4.0, 3.2, DROP_Z + 0.05), Color(0.85, 0.75, 0.5))  # taulu
	_fly[0] = tupa
	# 2 METSÄ: yötaivas ja kuusien siluetit kahdessa kerroksessa.
	var mets := Node3D.new()
	add_child(mets)
	B.mesh(mets, B.boxm(Vector3(11.2, 5.0, 0.05)), Vector3(0, 2.5, DROP_Z - 0.2), Color(0.1, 0.15, 0.3))
	for k in 30:
		var fx := -5.4 + k * 0.37 + sin(k * 3.1) * 0.12
		var hh := 2.0 + fposmod(k * 0.73, 1.0) * 2.0 + (0.6 if k % 3 == 0 else 0.0)
		var col := Color(0.05, 0.14, 0.09) if k % 2 == 0 else Color(0.08, 0.2, 0.12)
		var tri := B.mesh(mets, B.cyl(0.0, 0.55 + hh * 0.12, hh, 4), Vector3(fx, hh / 2.0, DROP_Z - 0.12 + (k % 2) * 0.04), col)
		tri.scale = Vector3(1, 1, 0.08)
	for k in 3:  # matalat mättäät
		B.mesh(mets, B.sphere(1.2, 12), Vector3(-3.5 + k * 3.4, 0.0, DROP_Z + 0.1), Color(0.12, 0.2, 0.1)).scale = Vector3(1.4, 0.4, 0.3)
	B.mesh(mets, B.cyl(0.35, 0.4, 0.45, 10), Vector3(-0.2, 0.22, -2.6), Color(0.35, 0.25, 0.15))  # kanto (näkyy kun metsä alhaalla)
	_fly[1] = mets
	# 3 KUU: vaalea kiekko vaijerissa.
	var kuu := Node3D.new()
	add_child(kuu)
	var disc := MeshInstance3D.new()
	disc.mesh = B.cyl(0.55, 0.55, 0.04, 28)
	disc.rotation_degrees = Vector3(90, 0, 0)
	disc.position = Vector3(2.6, 0, DROP_Z + 0.35)
	disc.material_override = B.unshaded(Color(1.0, 0.95, 0.7))
	kuu.add_child(disc)
	B.mesh(kuu, B.cyl(0.006, 0.006, 6.0, 4), Vector3(2.6, 3.0, DROP_Z + 0.35), Color(0.3, 0.3, 0.32))
	_fly[2] = kuu
	for i in 4:
		_fly_y[i] = float(_fly_base[i]) + (0.0 if _fly_down[i] else FLY_OUT)
		(_fly[i] as Node3D).position.y = _fly_y[i]
	(_fly[1] as Node3D).get_child((_fly[1] as Node3D).get_child_count() - 1).visible = false


## Kulissit: köysiteline oikealla (köydet, naulapuut ja numerokyltit), inspisientin pulpetti, rekvisiittapöytä ja
## ukkospelti vasemmalla.
func _build_wings() -> void:
	var dark := Color(0.12, 0.1, 0.09)
	# Köysiteline: vaakapalkki naulapuineen, köydet ylös vetopyörille.
	B.mesh(self, B.boxm(Vector3(2.6, 0.14, 0.18)), Vector3(7.9, 1.0, RAIL_Z), Color(0.45, 0.3, 0.18))
	for i in 4:
		var x: float = ROPE_X[i]
		B.mesh(self, B.cyl(0.018, 0.018, 7.4, 6), Vector3(x, 4.7, RAIL_Z - 0.1), Color(0.75, 0.65, 0.45))
		B.mesh(self, B.cyl(0.018, 0.018, 7.4, 6), Vector3(x + 0.12, 4.7, RAIL_Z - 0.1), Color(0.75, 0.65, 0.45))
		B.mesh(self, B.cyl(0.02, 0.02, 0.35, 6), Vector3(x, 1.05, RAIL_Z + 0.05), Color(0.55, 0.4, 0.25))  # naulapuu
		var grip := Node3D.new()
		grip.position = Vector3(x, 1.6, RAIL_Z - 0.1)
		add_child(grip)
		B.mesh(grip, B.cyl(0.04, 0.04, 0.12, 8), Vector3.ZERO, [Color(0.9, 0.85, 0.2), Color(0.2, 0.7, 0.3), Color(0.9, 0.9, 0.95), Color(0.85, 0.15, 0.15)][i])
		_ropes.append(grip)
		var pl := B.sign_plate(self, ROPE_NAMES[i], Color(0.95, 0.93, 0.85), Color(0.1, 0.08, 0.06), 0.16,
				30, Color(0.2, 0.15, 0.1), "tussi", {"laji": Kyltit.PAPERI, "ruuvit": 0.0})
		pl.position = Vector3(x + 0.06, 0.72, RAIL_Z + 0.12)
	B.mesh(self, B.boxm(Vector3(2.8, 7.0, 0.1)), Vector3(7.9, 3.5, RAIL_Z - 0.3), dark)
	# Inspisientin pulpetti: kalteva kansi, käsikirjoitus ja sininen lamppu.
	var dp := DIRECTOR + Vector3(0.55, 0, -0.1)
	B.mesh(self, B.boxm(Vector3(0.6, 1.1, 0.5)), dp + Vector3(0, 0.55, 0), Color(0.18, 0.16, 0.15))
	B.mesh(self, B.boxm(Vector3(0.65, 0.04, 0.55)), dp + Vector3(0, 1.14, 0), Color(0.25, 0.22, 0.2), Vector3(0, 0, 15))
	B.mesh(self, B.boxm(Vector3(0.3, 0.03, 0.4)), dp + Vector3(-0.02, 1.17, 0), Color(0.95, 0.93, 0.85), Vector3(0, 0, 15))
	var lamp := MeshInstance3D.new()
	lamp.mesh = B.sphere(0.06, 8)
	lamp.position = dp + Vector3(0.15, 1.45, 0)
	lamp.material_override = B.unshaded(Color(0.5, 0.6, 1.0))
	add_child(lamp)
	# Rekvisiittapöytä: valkoinen paperi ja ääriviivat esineiden paikoista (kuten oikeissa teattereissa).
	B.mesh(self, B.boxm(Vector3(1.9, 0.05, 0.8)), TABLE + Vector3(0, TABLE_H - 0.025, 0), Color(0.4, 0.3, 0.2))
	B.mesh(self, B.boxm(Vector3(1.85, 0.01, 0.75)), TABLE + Vector3(0, TABLE_H + 0.005, 0), Color(0.95, 0.95, 0.92))
	for dx: float in [-0.88, 0.88]:
		for dz: float in [-0.35, 0.35]:
			B.mesh(self, B.boxm(Vector3(0.05, TABLE_H - 0.05, 0.05)), TABLE + Vector3(dx, (TABLE_H - 0.05) / 2.0, dz), Color(0.3, 0.22, 0.15))
	var lab := B.sign_plate(self, "REKVISIITTA", Color(0.95, 0.93, 0.85), Color(0.1, 0.08, 0.06), 0.16,
			30, Color(0.2, 0.15, 0.1), "tussi", {"laji": Kyltit.PAPERI, "ruuvit": 0.0})
	lab.position = TABLE + Vector3(0, TABLE_H - 0.12, 0.42)
	for i in PROPS.size():
		var p: String = PROPS[i]
		var n := _make_prop(p)
		var home := TABLE + Vector3(-0.66 + i * 0.44, TABLE_H + 0.01, 0.05)
		n.position = home
		_props[p] = n
		_prop_home[p] = home
		B.mesh(self, B.boxm(Vector3(0.36, 0.004, 0.36)), home + Vector3(0, 0.0, 0), Color(0.75, 0.75, 0.72))
	# Ukkospelti: iso ohut peltilevy roikkuu ketjuista, alareunassa kahva.
	_sheet = Node3D.new()
	_sheet.position = SHEET + Vector3(0, 3.0, 0)
	add_child(_sheet)
	B.mesh(_sheet, B.boxm(Vector3(0.02, 2.2, 1.1)), Vector3(0, -1.2, 0), Color(0.62, 0.64, 0.66))
	B.mesh(_sheet, B.cyl(0.025, 0.025, 0.4, 6), Vector3(0.05, -2.25, 0), Color(0.2, 0.15, 0.1), Vector3(90, 0, 0))
	for dz: float in [-0.45, 0.45]:
		B.mesh(_sheet, B.cyl(0.006, 0.006, 1.6, 4), Vector3(0, 0.7, dz), Color(0.3, 0.3, 0.32))
	var ul := B.sign_plate(self, "UKKOSPELTI", Color(0.95, 0.93, 0.85), Color(0.1, 0.08, 0.06), 0.16,
			30, Color(0.2, 0.15, 0.1), "tussi", {"laji": Kyltit.PAPERI, "ruuvit": 0.0})
	ul.position = SHEET + Vector3(0.1, 2.5, -0.75)
	ul.rotation.y = PI / 2.0


## Rekvisiitta hieman oikeaa isompana, jotta se näkyy pöydällä (CLAUDE.md: kohde vähintään n. 40 px).
func _make_prop(p: String) -> Node3D:
	var n := Node3D.new()
	add_child(n)
	match p:
		"pannu":
			var cu := Color(0.72, 0.42, 0.22)
			B.mesh(n, B.cyl(0.09, 0.13, 0.2, 16), Vector3(0, 0.1, 0), cu)
			B.mesh(n, B.cyl(0.06, 0.09, 0.05, 14), Vector3(0, 0.225, 0), cu.lightened(0.15))
			B.mesh(n, B.sphere(0.025, 8), Vector3(0, 0.26, 0), Color(0.15, 0.12, 0.1))
			B.tube(n, Vector3(0.1, 0.08, 0), Vector3(0.2, 0.2, 0), 0.02, cu.darkened(0.1))
			B.tube(n, Vector3(-0.08, 0.2, 0), Vector3(-0.16, 0.12, 0), 0.012, Color(0.12, 0.1, 0.08))
			B.tube(n, Vector3(-0.16, 0.12, 0), Vector3(-0.11, 0.04, 0), 0.012, Color(0.12, 0.1, 0.08))
		"kirje":
			# Kirjekuori nojaa pieneen telineeseen, jotta se näkyy edestä.
			var env := B.mesh(n, B.boxm(Vector3(0.3, 0.19, 0.012)), Vector3(0, 0.11, 0), Color(0.96, 0.94, 0.86), Vector3(-20, 0, 0))
			B.mesh(env, B.sphere(0.025, 8), Vector3(0, 0.0, 0.008), Color(0.75, 0.1, 0.1)).scale = Vector3(1, 1, 0.3)
			B.mesh(env, B.boxm(Vector3(0.3, 0.012, 0.004)), Vector3(0, 0.045, 0.007), Color(0.8, 0.78, 0.7), Vector3(0, 0, 16))
			B.mesh(env, B.boxm(Vector3(0.3, 0.012, 0.004)), Vector3(0, 0.045, 0.007), Color(0.8, 0.78, 0.7), Vector3(0, 0, -16))
		"lyhty":
			var blk := Color(0.12, 0.12, 0.13)
			B.mesh(n, B.boxm(Vector3(0.15, 0.025, 0.15)), Vector3(0, 0.012, 0), blk)
			var glass := MeshInstance3D.new()
			glass.mesh = B.boxm(Vector3(0.12, 0.17, 0.12))
			glass.position = Vector3(0, 0.11, 0)
			glass.material_override = B.unshaded(Color(1.0, 0.8, 0.4))
			n.add_child(glass)
			for dx: float in [-0.065, 0.065]:
				for dz: float in [-0.065, 0.065]:
					B.mesh(n, B.boxm(Vector3(0.015, 0.19, 0.015)), Vector3(dx, 0.11, dz), blk)
			B.mesh(n, B.cyl(0.02, 0.1, 0.06, 4), Vector3(0, 0.23, 0), blk, Vector3(0, 45, 0))
			B.mesh(n, B.cyl(0.04, 0.04, 0.01, 12), Vector3(0, 0.3, 0), blk, Vector3(90, 0, 0))
		"sateenvarjo":
			var cl := Color(0.1, 0.2, 0.45)
			B.tube(n, Vector3(-0.32, 0.04, 0), Vector3(0.22, 0.06, 0), 0.008, Color(0.3, 0.3, 0.32))
			var can := B.mesh(n, B.cyl(0.01, 0.045, 0.42, 10), Vector3(-0.02, 0.05, 0), cl, Vector3(0, 0, 88))
			can.scale = Vector3(1, 1, 1)
			B.tube(n, Vector3(0.22, 0.06, 0), Vector3(0.3, 0.1, 0), 0.016, Color(0.4, 0.25, 0.12))
			B.tube(n, Vector3(0.3, 0.1, 0), Vector3(0.34, 0.05, 0), 0.016, Color(0.4, 0.25, 0.12))
	return n


func _build_people() -> void:
	_pl = Looks.make(self, Looks.player())
	_pl.play("Idle", 0.0)
	for id: String in ACTORS.keys():
		var a := Looks.make(self, ACTORS[id].look)
		a.play("Idle", 0.0)
		if id == "neuvos":
			Looks.add_felt_hat(a, Color(0.1, 0.1, 0.11), 1.0)
		a.visible = id == "hilma"
		a.position = Vector3(-0.8, 0, -2.0) if id == "hilma" else OFF_SPOT["L" if id == "matti" else "R"]
		a.rotation.y = PI
		_actors[id] = a
	_dir_node = Looks.make(self, {"model": "female", "shirt": Color(0.08, 0.08, 0.09), "pants": Color(0.08, 0.08, 0.09), "shoes": Color(0.05, 0.05, 0.05),
		"shoe": "lenkkari", "hair": "Hair_Long", "hair_color": Color(0.15, 0.1, 0.08), "height": 1.66, "skin": Color(1.0, 0.88, 0.8),
		"long_hair": true})
	_dir_node.position = DIRECTOR
	_dir_node.rotation.y = B.yaw_to(Vector3(-1, 0, 0.3))
	_dir_node.play("Idle", 0.0)


# --- Kamera ja animointi ---------------------------------------------------------------------------------------------

## Kamera parvelta: näyttämöaukko (x ±5,5) ja pelaajan puoleinen kulissi ruudulla. Paikka haetaan projisoimalla
## (unproject_position): pelaajan puoleisen kulissin ulkoreuna ja vastakkainen aukon reuna osuvat ruudun reunoille.
## Rekvisiittapöydällä kamera tulee lähelle, jotta esineet erottuvat.
func _frame_cam(delta: float) -> void:
	var size := Vector2(get_viewport().get_visible_rect().size)
	var eye: Vector3
	var look: Vector3
	if _choosing:
		look = TABLE + Vector3(0, TABLE_H + 0.1, 0)
		eye = TABLE + Vector3(1.5, 2.3, 1.2)  # sivulta yläviistosta: lavamies ei peitä pöytää
	else:
		var px := _pl.position.x
		var cx := clampf(px * 0.3, -2.4, 2.4)
		look = Vector3(cx, 1.4, -2.6)
		# Etäisyys: 16 m leveä kaista mahtuu ruutuun (kuvakulmasta ja kuvasuhteesta): koko näyttämöaukko ja
		# pelaajan puoleinen kulissi näkyvät.
		var hfov := 2.0 * atan(tan(deg_to_rad(_cam.fov) / 2.0) * size.x / maxf(size.y, 1.0))
		var leveys := 16.0
		if _st == "loppu" and _kumarrukset > 0:  # kumarrus: lähemmäs, näyttelijät ja kulissin väki kuvassa
			var reuna := maxf(absf(_pl.position.x), absf(_dir_node.position.x)) + 0.7  # kulissin puoli, toisella näyttelijärivin pää
			leveys = reuna + 2.5
			look = Vector3((reuna - 2.5) / 2.0 * signf(px), 0.35, -0.75)  # rivi keskikorkeuden yläpuolelle, tekstilaatikko jää alle
		var dist := leveys / 2.0 / tan(hfov / 2.0)
		eye = look + Vector3(0, 0.38, 1.0).normalized() * dist
	if delta >= 1.0 or _cam_pos == Vector3.ZERO:
		_cam_pos = eye
		_cam_look = look
	else:
		var k := minf(1.0, delta * 3.0)
		_cam_pos = _cam_pos.lerp(eye, k)
		_cam_look = _cam_look.lerp(look, k)
	_cam.look_at_from_position(to_global(_cam_pos), to_global(_cam_look))


func _animate(delta: float) -> void:
	# Kankaat liikkuvat kohti tilaansa (köyden veto lyhyt, kangas laskeutuu sen jälkeen).
	for i in 4:
		var want: float = _fly_base[i] if _fly_down[i] else FLY_OUT + _fly_base[i]
		var y: float = _fly_y[i]
		y = move_toward(y, want, delta * 3.2)
		_fly_y[i] = y
		(_fly[i] as Node3D).position.y = y
	(_fly[1] as Node3D).get_child((_fly[1] as Node3D).get_child_count() - 1).visible = _fly_down[1] and _fly_y[1] < 0.5
	# Köyden vetokohdat: punainen merkki liikkuu vedossa.
	for i in 4:
		var g: Node3D = _ropes[i]
		var pulling := _busy_kind == "koysi" and _busy_rope == i
		g.position.y = lerpf(g.position.y, 1.2 if pulling else 1.6, minf(1.0, delta * 5.0))
	# Valot: pimeä vaihto, metsä sinisenä yönä.
	var night: bool = bool(_fly_down[1]) and not bool(_fly_down[0])
	var lvl := 0.08 if _dark else (2.2 if night else 3.0)
	if _st == "loppu" and _kumarrukset > 0:  # kumarrukseen täydet lämpimät valot
		night = false
		lvl = 4.2
	for sl: SpotLight3D in _stage_lights:
		sl.light_energy = lerpf(sl.light_energy, lvl + (6.0 if _flash_t > 0.0 else 0.0), minf(1.0, delta * 6.0))
		sl.light_color = Color(0.55, 0.65, 1.0) if night else Color(1.0, 0.9, 0.75)
	_house_light.light_energy = lerpf(_house_light.light_energy, 0.6 if _line == 0 or _st == "loppu" else 0.05, minf(1.0, delta * 2.0))
	# Ukkospelti heiluu ravistettaessa.
	var shaking := _busy_kind == "ukkonen"
	_sheet.rotation.z = sin(_t * 38.0) * 0.12 * (_busy / SHAKE_S) if shaking else lerpf(_sheet.rotation.z, 0.0, minf(1.0, delta * 5.0))
	_rope_pose()
	# Näyttelijät kävelevät kohteisiinsa.
	for id: String in _walk.keys():
		var a: Node3D = _actors[id]
		var tgt: Vector3 = _walk[id]
		var d := tgt - a.position
		d.y = 0.0
		if d.length() < 0.05:
			_walk.erase(id)
			a.play("Idle", 0.25)
			a.rotation.y = B.yaw_to(Vector3(0, 0, 1)) if tgt.z < -1.25 or absf(tgt.x) < 5.0 else B.yaw_to(_pl.position - a.position)
			if absf(tgt.x) > 6.5:
				a.visible = false
				if _carry.has(id):  # esine takaisin rekvisiittapöydälle (näyttelijä jättää sen kulissiin)
					for p: String in _props.keys():
						if _props[p] == _carry[id]:
							(_carry[id] as Node3D).position = _prop_home[p]
							(_carry[id] as Node3D).rotation = Vector3.ZERO
					_carry.erase(id)
			continue
		a.position += d.normalized() * minf(d.length(), WALK * delta)
		a.rotation.y = lerp_angle(a.rotation.y, B.yaw_to(d), minf(1.0, delta * 8.0))
		if a.current() != "Walk":
			a.play("Walk", 0.2)
	# Puhuja kääntyy hieman yleisöön.
	# Kannettavat esineet käden mukana.
	for k: String in _carry.keys():
		var who: Node3D = _pl if k == "pl" else _actors[k]
		var n: Node3D = _carry[k]
		if k == "pl" and _busy_kind != "":  # köyttä vetäessä tai peltiä ravistaessa esine lattialla jalkojen vieressä
			n.global_position = _pl.global_position + _pl.global_basis.x * 0.45 + _pl.global_basis.z * 0.25
			n.rotation.y = 0.0
			continue
		# Esine roikkuu kädestä kahvastaan (pannu ja lyhty), kirje ja sateenvarjo kämmenen alla: ei käden läpi.
		var hang: float = {"pannu": 0.3, "lyhty": 0.36, "kirje": 0.16, "sateenvarjo": 0.12}.get(_prop_of(n), 0.1)
		n.global_position = who.to_global(who.bone_position("hand_r")) + Vector3(0, -hang, 0)
		n.rotation.y = who.rotation.y
	# Pöydällä valittu esine hehkuu kevyesti (pulssi).
	for i in PROPS.size():
		var n: Node3D = _props[PROPS[i]]
		var sel := _choosing and i == _choice
		n.scale = Vector3.ONE * (1.0 + (0.12 + 0.05 * sin(_t * 8.0) if sel else 0.0))


func _prop_of(n: Node3D) -> String:
	for p: String in _props.keys():
		if _props[p] == n:
			return p
	return ""


## Köyden vedossa kädet köydellä vuorotellen (IK), ukkospellissä oikea käsi kahvassa.
func _rope_pose() -> void:
	if _busy_kind == "koysi" and _busy_rope >= 0:
		var x: float = ROPE_X[_busy_rope]
		var k := 1.0 - clampf(_busy / PULL_S, 0.0, 1.0)
		var ph := fmod(k * 2.0, 1.0)
		var hi := 1.75 - ph * 0.5
		var lo := 1.25 - ph * 0.3
		var r_tgt := Vector3(x + 0.02, hi, RAIL_Z - 0.06)
		var l_tgt := Vector3(x + 0.02, lo, RAIL_Z - 0.06)
		var fingers := Vector3(0, 0, -1)
		_pl.set_ik("arm_r", "upperarm_r", "lowerarm_r", "hand_r", _pl.to_local(to_global(r_tgt)), _pl.to_local(to_global(r_tgt + Vector3(0.5, -0.4, 0.4))))
		_pl.set_ik_orient("arm_r", Pose.palm_on(fingers, Vector3.LEFT, false), 0.8)
		_pl.set_ik("arm_l", "upperarm_l", "lowerarm_l", "hand_l", _pl.to_local(to_global(l_tgt)), _pl.to_local(to_global(l_tgt + Vector3(-0.5, -0.4, 0.4))))
		_pl.set_ik_orient("arm_l", Pose.palm_on(fingers, Vector3.RIGHT, true), 0.8)
	elif _busy_kind == "ukkonen":
		var hp := SHEET + Vector3(0.12, 0.75 + sin(_t * 38.0) * 0.05, 0)
		_pl.set_ik("arm_r", "upperarm_r", "lowerarm_r", "hand_r", _pl.to_local(to_global(hp)), _pl.to_local(to_global(hp + Vector3(0.4, -0.5, 0.5))))


# --- Äänet -----------------------------------------------------------------------------------------------------------

## Tehdyt äänet: ukkospelti (matala jyrinä) ja nauru (lyhyet tuhahdukset).
func _noise_stream(kind: String) -> AudioStreamWAV:
	var rate := 22050
	var secs := {"ukkonen": 2.6, "nauru": 2.2}[kind] as float
	var n := int(rate * secs)
	var data := PackedByteArray()
	data.resize(n * 2)
	var lp := 0.0
	var lp2 := 0.0
	for i in n:
		var t := float(i) / rate
		var w := randf() * 2.0 - 1.0
		var v := 0.0
		match kind:
			"ukkonen":
				lp += (w - lp) * 0.02
				lp2 += (lp - lp2) * 0.05
				var env := minf(t * 8.0, 1.0) * exp(-t * 1.3) * (1.0 + 0.6 * sin(t * 7.0) * sin(t * 2.3))
				v = lp2 * 9.0 * env
			"nauru":
				lp += (w - lp) * 0.3
				var beat := fmod(t * 6.5, 1.0)
				v = lp * (0.5 if beat < 0.45 else 0.08) * exp(-t * 0.9) * (sin(TAU * 220.0 * t) * 0.5 + 0.5)
		data.encode_s16(i * 2, int(clampf(v, -1.0, 1.0) * 26000.0))
	var st := AudioStreamWAV.new()
	st.format = AudioStreamWAV.FORMAT_16_BITS
	st.mix_rate = rate
	st.data = data
	return st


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
	var lr := Settings.pair("left", "right")
	match state():
		"loppu":
			return ""
		"poyta":
			return "%s valitse esine   %s ota   %s lopeta" % [lr, e, q]
		"koysi":
			return "Vedät köyttä...   %s lopeta" % q
		"ukkonen":
			return "Ravistat peltiä...   %s lopeta" % q
	var st := _at_station()
	if not st.is_empty():
		return "%s juokse   %s %s   %s lopeta" % [lr, e, st.label, q]
	return "%s juokse kulisseissa   %s lopeta" % [lr, q]


func _draw_hud() -> void:
	var ci := _hud_c
	var s := ci.size
	var font := ThemeDB.fallback_font
	_keys.set_text(_keys_text())
	# Yläreuna: näytös, kello, onnistuneet ja virheet; alla polun minikartta asemineen ja pelaajan paikka.
	var w := 760.0
	var x0 := (s.x - w) / 2.0
	MG.box(ci, Rect2(x0, 10, w, 78), BG, 8)
	ci.draw_string(font, Vector2(x0 + 16, 34), "KAUPUNGINTEATTERI · ENSI-ILTA · kello %s · vihjeet %d / %d · virheet %d" % [clock_text(), _ok,
		CUES.size(), _wrong], HORIZONTAL_ALIGNMENT_LEFT, w - 32, 16, Color(1, 0.97, 0.9))
	var mx := x0 + 20.0
	var mw := w - 40.0
	var my := 64.0
	var total: float = _path_len[-1]
	ci.draw_line(Vector2(mx, my), Vector2(mx + mw, my), Color(0.6, 0.55, 0.5), 3.0)
	ci.draw_string(font, Vector2(mx + mw * 0.5 - 100, my - 8), "takakautta taustakankaan takaa", HORIZONTAL_ALIGNMENT_CENTER, 200, 11,
		Color(0.7, 0.65, 0.6))
	for st: Dictionary in _stations:
		var sx := mx + mw * float(st.s) / total
		var col := Color(0.95, 0.85, 0.4)
		var lab := ""
		match str(st.id):
			"ukkonen":
				lab = "pelti"
			"poyta":
				lab = "pöytä"
			"anna_L", "anna_R":
				col = Color(0.5, 0.85, 1.0)
				lab = "kulissi"
			_:
				lab = str(int(str(st.id).substr(5)) + 1)
				col = Color(1.0, 0.6, 0.45)
		ci.draw_circle(Vector2(sx, my), 5.0, col)
		var below := str(st.id).begins_with("anna")  # kulissin merkit viivan alle, ettei teksti mene päällekkäin
		ci.draw_string(font, Vector2(sx - 30, my + (17.0 if below else -9.0)), lab, HORIZONTAL_ALIGNMENT_CENTER, 60, 11, col)
	var px := mx + mw * _s / total
	ci.draw_circle(Vector2(px, my), 7.0, Color(0.3, 0.6, 1.0))
	ci.draw_arc(Vector2(px, my), 7.0, 0, TAU, 16, Color.WHITE, 2.0)
	# Inspisientin lappu: avoimet vihjeet, aikaraja palkkina, kun ikkuna on auki.
	var cy := 100.0
	for id: String in _open.keys():
		var c: Dictionary = CUES[id]
		var o: Dictionary = _open[id]
		var r := Rect2(s.x - 360, cy, 344, 44)
		MG.box(ci, r, PAPER, 6, 3, Color(0.45, 0.35, 0.2), 1)
		ci.draw_string(font, r.position + Vector2(10, 19), str(c.card), HORIZONTAL_ALIGNMENT_LEFT, 324, 13, INK)
		var tag := "NYT!" if o.go else "valmiiksi"
		var tcol := Color(0.8, 0.15, 0.1) if o.go else Color(0.35, 0.3, 0.25)
		ci.draw_string(font, r.position + Vector2(10, 37), tag, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, tcol)
		if o.go and float(c.get("win", 0.0)) > 0.0:
			var k := clampf(float(o.left) / float(c.win), 0.0, 1.0)
			ci.draw_rect(Rect2(r.position.x + 80, r.position.y + 29, 250 * k, 8), Color(0.9, 0.35 + 0.5 * k, 0.2))
		cy += 50.0
	if _holding != "":
		MG.box(ci, Rect2(s.x - 360, cy, 344, 30), BG, 6)
		ci.draw_string(font, Vector2(s.x - 350, cy + 20), "Kädessä: %s" % PROP_NAMES[_holding], HORIZONTAL_ALIGNMENT_LEFT, 324, 14,
			Color(1, 0.95, 0.8))
	# Repliikki puhekuplana puhujan pään yllä; kuiskaus inspisientiltä harmaana kuplana.
	if _speaker != "" and _speech != "":
		_bubble(ci, _actors[_speaker], "%s: %s" % [ACTORS[_speaker].name, _speech], Color.WHITE)
	if _whisper_t > 0.0 and _whisper != "":
		_bubble(ci, _dir_node, "Inspisientti kuiskaa: %s" % _whisper, Color(0.86, 0.9, 1.0))
	# Pöydällä: valittavan esineen nimi sen kohdalla.
	if _choosing:
		var n: Node3D = _props[PROPS[_choice]]
		var pp := _cam.unproject_position(n.global_position + Vector3(0, 0.4, 0))
		MG.box(ci, Rect2(pp.x - 80, pp.y - 34, 160, 30), BG, 6)
		ci.draw_string(font, Vector2(pp.x - 80, pp.y - 13), PROP_NAMES[PROPS[_choice]].to_upper(), HORIZONTAL_ALIGNMENT_CENTER, 160, 15,
			Color(1, 0.92, 0.6))
	# Kerronta (virheet, loppu) laatikossa alhaalla.
	if _narr_t > 0.0 and _narr != "":
		var bw := 760.0
		MG.box(ci, Rect2((s.x - bw) / 2.0, s.y - 160, bw, 64), PAPER, 10, 4, Color(0.35, 0.25, 0.15), 2)
		ci.draw_multiline_string(font, Vector2((s.x - bw) / 2.0 + 16, s.y - 136), _narr, HORIZONTAL_ALIGNMENT_CENTER, bw - 32, 16, 3, INK)
	if _laugh_t > 0.0:
		ci.draw_string(font, Vector2(s.x / 2.0 - 150, s.y - 176), "(yleisö nauraa)", HORIZONTAL_ALIGNMENT_CENTER, 300, 16, Color(1, 0.9, 0.6))
	if _st == "loppu" and _clap_t > 0.0:
		ci.draw_string(font, Vector2(s.x / 2.0 - 150, s.y - 176), "(aplodit)", HORIZONTAL_ALIGNMENT_CENTER, 300, 18, Color(1, 0.9, 0.6))


## Puhekupla hahmon pään yläpuolelle, nokka päätä kohti; pysyy ruudulla.
func _bubble(ci: Control, who: Node3D, text: String, col: Color) -> void:
	var font := ThemeDB.fallback_font
	var head := who.to_global(who.bone_position("Head") + Vector3(0, 0.25, 0))
	if _cam.is_position_behind(head):
		return
	var hp := _cam.unproject_position(head)
	var bw := minf(420.0, font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 15).x + 28.0)
	var lines := ceili(font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 15).x / (bw - 24.0))
	var bh := 18.0 * lines + 18.0
	var r := Rect2(clampf(hp.x - bw / 2.0, 8.0, ci.size.x - bw - 8.0), clampf(hp.y - bh - 46.0, 96.0, ci.size.y - bh - 180.0), bw, bh)
	var tail := hp
	var base := Vector2(clampf(tail.x, r.position.x + 20, r.end.x - 20), r.end.y if tail.y > r.end.y else r.position.y)
	ci.draw_colored_polygon(PackedVector2Array([base + Vector2(-10, 0), base + Vector2(10, 0), tail]), col)
	MG.box(ci, r, col, 12, 3, Color(0.15, 0.12, 0.1), 2)
	ci.draw_line(base + Vector2(-10, 0), tail, Color(0.15, 0.12, 0.1), 2.0)
	ci.draw_line(base + Vector2(10, 0), tail, Color(0.15, 0.12, 0.1), 2.0)
	ci.draw_line(base + Vector2(-8, 0), base + Vector2(8, 0), col, 3.0)
	ci.draw_multiline_string(font, r.position + Vector2(12, 22), text, HORIZONTAL_ALIGNMENT_LEFT, bw - 24.0, 15, -1, Color(0.1, 0.08, 0.06))
