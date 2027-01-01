extends CanvasLayer
## Bändikämpän treenirumpali (#52): pelimaailmassa 3D:nä Nurmikadun harjoituskämpässä (bandikamppa_interior.gd:
## start_drums istuttaa pelaajan hahmon rumpujakkaralle ja rajaa kameran setin eteen, Jonna ja Pete soittavat).
## Routasielun rumpali Make on ranne kipsissä, joten pelaaja soittaa yhden läpimenon lauantain keikkaa varten.
## Rytmi: hi-hat, virveli ja bassorumpu tahdissa (112 bpm, 8 tahtia, kaksi fillausta). Nuotit tulevat oikealta
## osumaviivalle; näppäimet asetuksista (vasen = virveli, oikea = hi-hat, hyppy = bassorumpu). Osuma-aika ratkaisee:
## tarkka / hyvä / ohi. Taustalla syntetisoitu basso ja kitaran kompit, rummut soivat vain osumista.
## Humalassa (drunk) painallukset heittelevät. F pohjassa lopettaa. finished(score 0..1, result {"perfect", "good",
## "miss", "huti", "quit"}).

signal finished(score: float, result: Dictionary)

const MG := preload("res://scripts/mg_draw.gd")
## Peliohjaimen poikkeukset (syote.gd): A basso, X virveli, Y hi-hat; ristiohjain toimii myös.
const OHJAIN := {"paa": "jump", "toinen": "left", "kyyti": "right"}
const BPM := 112.0
const BARS := 8
const LEAD := 3.0  # alku ennen ensimmäistä iskua (s): 4 iskun sisäänlaskenta
const WIN_PERFECT := 0.06
const WIN_GOOD := 0.14
const AHEAD := 2.0  # nuotti näkyy näin kauan ennen osumaa (s)
const RATE := 22050
const LANES := ["hihat", "snare", "kick"]
const LANE_NAMES := ["HI-HAT", "VIRVELI", "BASSO"]
const LANE_ACTIONS := ["right", "left", "jump"]
const LANE_COLS := [Color(0.95, 0.8, 0.3), Color(0.92, 0.92, 0.95), Color(0.85, 0.25, 0.2)]

var kamppa: Node3D
var drunk := 0.0
var score := 0.0

var _notes: Array = []  # [aika, kaista, tila: 0 tulossa / 1 tarkka / 2 hyvä / 3 ohi]
var _t := -1.5
var _phase := "intro"
var _hud: Control
var _keys: Control
var _say := ""
var _say_t := 0.0
var _say_col := Color(0.98, 0.94, 0.82)
var _combo := 0
var _best := 0
var _huti := 0
var _arm := {"snare": 0.0, "hihat": 0.0}
var _flash := [0.0, 0.0, 0.0]
var _done := false
var _end_t := 0.0
var _backing: AudioStreamPlayer
var _hits := {}  # kaista -> AudioStreamWAV
var _counted := -1
var _jitter := 0.0


static func beat() -> float:
	return 60.0 / BPM


## Kahdeksasosien kuvio tahdeittain: hi-hat iskuilla, virveli 2 ja 4, basso 1 ja 3 (tahdeissa 2 ja 6 myös 3+),
## tahdeissa 4 ja 8 fillaus (virveli kahdeksasosina tahdin loppupuolella, basso alussa).
static func chart() -> Array:
	var out: Array = []
	var e := beat() / 2.0
	for bar in BARS:
		var t0 := LEAD + bar * 4.0 * beat()
		var fill := bar == 3 or bar == 7
		for k in 8:
			var t := t0 + k * e
			if fill and k >= 4:
				out.append([t, 1, 0])
				continue
			if k % 2 == 0:
				out.append([t, 0, 0])
			if k == 2 or k == 6:
				out.append([t, 1, 0])
			if k == 0 or k == 4 or (k == 5 and (bar == 1 or bar == 5)):
				out.append([t, 2, 0])
	return out


func _ready() -> void:
	add_to_group("minipeli")
	layer = 6
	_notes = chart()
	_hud = Control.new()
	_hud.anchor_right = 1.0
	_hud.anchor_bottom = 1.0
	_hud.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hud.draw.connect(_draw_hud)
	add_child(_hud)
	_keys = preload("res://scripts/hint_bar.gd").new()
	_keys.compact = true
	_keys.centered = true
	add_child(_keys)
	_hits = {0: _synth_hat(), 1: _synth_snare(), 2: _synth_kick()}
	_backing = AudioStreamPlayer.new()
	_backing.stream = _synth_backing()
	_backing.volume_db = -6.0
	add_child(_backing)
	kamppa.start_drums()
	_comment("Pete: \"Make veti ranteen jumiin lumitöissä, ja lauantaina on keikka. Soita meille läpimeno, niin nähään pysytäänkö kasassa.\"", 3.5)
	_update_keys()


func _comment(t: String, dur := 2.4, col := Color(0.98, 0.94, 0.82)) -> void:
	_say = t
	_say_t = dur
	_say_col = col


func _process(delta: float) -> void:
	_hud.queue_redraw()
	_say_t -= delta
	for k in 3:
		_flash[k] = maxf(0.0, _flash[k] - delta * 4.0)
	for k in _arm:
		_arm[k] = maxf(0.0, _arm[k] - delta * 7.0)
	if kamppa != null:
		kamppa.drum_pose(_arm.snare, _arm.hihat)
	if _done:
		return
	# Tulosvaiheessa lopetus ohittaa odotuksen: valmis suoritus ei muutu keskeytykseksi.
	if Lopetus.pyydetty(_phase != "loppu"):
		_finish(_phase != "loppu")
		return
	match _phase:
		"intro":
			_t += delta
			if _t >= 0.0:
				_t = 0.0
				_phase = "soitto"
				_backing.play()
		"soitto":
			_t += delta
			_count_in()
			for k in 3:
				if Input.is_action_just_pressed(LANE_ACTIONS[k]):
					press(k)
			_check_misses()
			if _t > _notes[-1][0] + 1.0:
				_phase = "loppu"
				_end_t = 2.2
				score = _score()
				var pct := roundi(score * 100.0)
				if score >= 0.6:
					_comment("Jonna: \"Toimii! Lauantaina Kaukametsään vaan.\" (%d %%)" % pct, 2.4, Color(0.75, 1.0, 0.7))
					kamppa.say(kamppa.make, "Hyvä! Mää en ois parempaan pystyny.", 2.4)
				else:
					_comment("Pete: \"Noh... rumpali on bändin tärkein jäsen. Make, parane pian.\" (%d %%)" % pct, 2.4, Color(1.0, 0.75, 0.55))
		"loppu":
			_end_t -= delta
			if _end_t <= 0.0:
				_finish(false)
	_update_keys()


## Make laskee sisään kapuloiden sijaan ääneen (neljä iskua ennen ensimmäistä tahtia).
func _count_in() -> void:
	var start := LEAD - 4.0 * beat()
	if _t < start or _t >= LEAD:
		return
	var i := int(floor((_t - start) / beat()))
	if i != _counted and i < 4:
		_counted = i
		kamppa.say(kamppa.make, ["Yks", "kaks", "kol", "nel!"][i], beat())
		_play(0, -10.0)


## Painallus kaistalla k: lähin osumaton nuotti ikkunan sisällä. Humalassa painallus heittää.
func press(k: int) -> void:
	if k == 1:
		_arm.snare = 1.0
	elif k == 0:
		_arm.hihat = 1.0
	_flash[k] = 1.0
	kamppa.shake(LANES[k])
	_play(k)
	var t := _t + (randf_range(-1.0, 1.0) * drunk * 0.09 if drunk > 0.05 else 0.0)
	var best := -1
	var bd := WIN_GOOD
	for i in _notes.size():
		var n: Array = _notes[i]
		if n[1] != k or n[2] != 0:
			continue
		var d := absf(n[0] - t)
		if d <= bd:
			bd = d
			best = i
	if best < 0:
		_huti += 1
		_combo = 0
		return
	_notes[best][2] = 1 if bd <= WIN_PERFECT else 2
	_combo += 1
	_best = maxi(_best, _combo)
	if _combo == 16:
		kamppa.say(kamppa.jonna, "Nyt groovaa!", 1.6)
	elif _combo == 32:
		kamppa.say(kamppa.pete, "Jee! Tää on se meidän soundi!", 1.8)


func _check_misses() -> void:
	for n: Array in _notes:
		if n[2] == 0 and _t - n[0] > WIN_GOOD:
			n[2] = 3
			if _combo >= 8:
				kamppa.say(kamppa.jonna, ["Hups!", "Tahti!", "Missä mennään?"].pick_random(), 1.2)
			_combo = 0


func _score() -> float:
	var p := 0.0
	for n: Array in _notes:
		p += {1: 1.0, 2: 0.7}.get(n[2], 0.0)
	return clampf((p - _huti * 0.25) / float(_notes.size()), 0.0, 1.0)


func result() -> Dictionary:
	var r := {"perfect": 0, "good": 0, "miss": 0, "huti": _huti, "best": _best}
	for n: Array in _notes:
		match n[2]:
			1: r.perfect += 1
			2: r.good += 1
			_: r.miss += 1
	return r


func _finish(quit: bool) -> void:
	if _done:
		return
	_done = true
	if quit:
		score = _score()
	var r := result()
	r["quit"] = quit
	_keys.set_text("")
	_backing.stop()
	if kamppa != null:
		kamppa.end_drums()
	finished.emit(score, r)
	queue_free()


func _update_keys() -> void:
	if _phase == "soitto" or _phase == "intro":
		_keys.set_text("%s virveli   %s hi-hat   %s bassorumpu   %s lopeta" % [Settings.cap("left"), Settings.cap("right"),
			Settings.cap("jump"), Lopetus.cap()])
	else:
		_keys.set_text("%s lopeta" % Lopetus.cap())


func _play(k: int, db := -4.0) -> void:
	var p := AudioStreamPlayer.new()
	p.stream = _hits[k]
	p.volume_db = db
	add_child(p)
	p.play()
	p.finished.connect(p.queue_free)


# --- Ruutu -------------------------------------------------------------------------------------------------------

## Otsikko ylhäällä, kerronta sen alla ja nuottiraita alareunassa (kolme kaistaa, osumaviiva vasemmalla).
func _draw_hud() -> void:
	var ci := _hud
	var s := ci.size
	var f := ThemeDB.fallback_font
	var w := 560.0
	MG.box(ci, Rect2((s.x - w) / 2.0, 14, w, 44), Color(0.08, 0.07, 0.06, 0.82), 8)
	ci.draw_string(f, Vector2((s.x - w) / 2.0, 44), "ROUTASIELU · TREENI · \"Pakkasen poika\"", HORIZONTAL_ALIGNMENT_CENTER, w, 19, Color(1, 0.97, 0.9))
	if _say_t > 0.0 and _say != "":
		var bw := 720.0
		var hgt := f.get_multiline_string_size(_say, HORIZONTAL_ALIGNMENT_CENTER, bw - 28, 18).y
		var br := Rect2((s.x - bw) / 2.0, 66, bw, hgt + 20)
		MG.box(ci, br, Color(0.08, 0.07, 0.06, 0.85), 10, 4, _say_col.darkened(0.4), 2)
		ci.draw_multiline_string(f, br.position + Vector2(14, 28), _say, HORIZONTAL_ALIGNMENT_CENTER, bw - 28, 18, -1, _say_col)
	# Nuottiraita.
	var lane_h := 34.0
	var track := Rect2(70, s.y - 72 - lane_h * 3.0 - 16, s.x - 140, lane_h * 3.0 + 16)
	MG.box(ci, track, Color(0.06, 0.05, 0.05, 0.82), 10)
	var hit_x := track.position.x + 120.0
	var px_s := (track.end.x - 20.0 - hit_x) / AHEAD
	for k in 3:
		var y := track.position.y + 8 + k * lane_h
		ci.draw_rect(Rect2(track.position.x + 8, y + 2, track.size.x - 16, lane_h - 4), Color(1, 1, 1, 0.04 + 0.12 * _flash[k]))
		ci.draw_string(f, Vector2(track.position.x + 14, y + lane_h * 0.68), LANE_NAMES[k], HORIZONTAL_ALIGNMENT_LEFT, 90, 14, LANE_COLS[k])
	ci.draw_line(Vector2(hit_x, track.position.y + 6), Vector2(hit_x, track.end.y - 6), Color(1, 1, 0.9, 0.9), 3.0)
	# Tahtiviivat.
	var bar_len := 4.0 * beat()
	for b in BARS + 1:
		var bx := hit_x + (LEAD + b * bar_len - _t) * px_s
		if bx > hit_x - 10 and bx < track.end.x - 10:
			ci.draw_line(Vector2(bx, track.position.y + 8), Vector2(bx, track.end.y - 8), Color(1, 1, 1, 0.12), 1.0)
	for n: Array in _notes:
		var x: float = hit_x + (n[0] - _t) * px_s
		if x < track.position.x + 100 or x > track.end.x - 12:
			continue
		var y: float = track.position.y + 8 + n[1] * lane_h + lane_h / 2.0
		var col: Color = LANE_COLS[n[1]]
		if n[2] == 3:
			col = Color(0.4, 0.4, 0.4, 0.6)
		elif n[2] != 0:
			continue
		ci.draw_circle(Vector2(x, y), 11, col.darkened(0.45))
		ci.draw_circle(Vector2(x, y - 1), 9, col)
		ci.draw_circle(Vector2(x - 3, y - 4), 3, Color(1, 1, 1, 0.6))
	# Tilanne: putki ja osumat.
	var r := result()
	var info := "Putki %d   Tarkka %d   Hyvä %d   Ohi %d" % [_combo, r.perfect, r.good, r.miss - _notes.filter(func(n: Array) -> bool: return n[2] == 0).size()]
	ci.draw_string(f, Vector2(track.position.x, track.position.y - 8), info, HORIZONTAL_ALIGNMENT_RIGHT, track.size.x, 16, Color(1, 0.97, 0.9))


# --- Äänet (syntetisoitu) ------------------------------------------------------------------------------------------

func _wav(data: PackedFloat32Array) -> AudioStreamWAV:
	var bytes := PackedByteArray()
	bytes.resize(data.size() * 2)
	for i in data.size():
		bytes.encode_s16(i * 2, int(clampf(data[i], -1.0, 1.0) * 32000.0))
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = RATE
	w.data = bytes
	return w


func _synth_kick() -> AudioStreamWAV:
	var d := PackedFloat32Array()
	d.resize(int(RATE * 0.3))
	var ph := 0.0
	for i in d.size():
		var t := i / float(RATE)
		ph += TAU * (45.0 + 110.0 * exp(-t * 30.0)) / RATE
		d[i] = sin(ph) * exp(-t * 9.0) * 0.95
	return _wav(d)


func _synth_snare() -> AudioStreamWAV:
	var d := PackedFloat32Array()
	d.resize(int(RATE * 0.22))
	for i in d.size():
		var t := i / float(RATE)
		d[i] = (randf_range(-1.0, 1.0) * 0.6 * exp(-t * 18.0) + sin(TAU * 190.0 * t) * 0.4 * exp(-t * 30.0)) * 0.9
	return _wav(d)


func _synth_hat() -> AudioStreamWAV:
	var d := PackedFloat32Array()
	d.resize(int(RATE * 0.08))
	var prev := 0.0
	for i in d.size():
		var t := i / float(RATE)
		var n := randf_range(-1.0, 1.0)
		d[i] = (n - prev) * 0.5 * exp(-t * 55.0)  # ylipäästö: sihisevä
		prev = n
	return _wav(d)


## Taustaraita: basso kahdeksasosina (E E G A -kulku) ja kitaran särökompit (kvinttisointu, katkottu).
func _synth_backing() -> AudioStreamWAV:
	var total := LEAD + BARS * 4.0 * beat() + 1.0
	var d := PackedFloat32Array()
	d.resize(int(RATE * total))
	var e := beat() / 2.0
	var roots := [41.2, 41.2, 49.0, 55.0, 41.2, 41.2, 36.7, 49.0]  # E1 E1 G1 A1 E1 E1 D1 G1 (tahdeittain)
	for i in d.size():
		var t := i / float(RATE)
		var u := t - LEAD
		if u < 0.0 or u > BARS * 4.0 * beat():
			continue
		var bar := int(u / (4.0 * beat()))
		var f0: float = roots[bar % roots.size()]
		var in8 := fmod(u, e)
		var env := exp(-in8 * 6.0)
		var bass := (fmod(t * f0 * 2.0, 1.0) * 2.0 - 1.0) * 0.32 * env
		var gtr := 0.0
		var half := fmod(u, 2.0 * beat())
		if half < 1.4 * beat():
			var g := sin(TAU * f0 * 4.0 * t) + sin(TAU * f0 * 6.0 * t) + 0.6 * sin(TAU * f0 * 8.0 * t)
			gtr = clampf(g * 2.2, -1.0, 1.0) * 0.16 * exp(-half * 1.2)
		d[i] = bass + gtr
	return _wav(d)
