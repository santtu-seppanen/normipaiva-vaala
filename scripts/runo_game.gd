extends Node3D
## Runonlausunta (#55, Runoviikon runoilta) pelimaailmassa 3D:nä: Kajaanin Eino Leinon patsaan edessä
## (rikos/runoviikko.gd lisää tämän runoillan juuren lapseksi; kehys: +Z = patsaan kasvot kadulle, yleisö +Z:ssa).
## Pelaajan oma hahmo (Looks.PLAYER) lausuu patsaan juurella, opettaja Hilkka ja yleisö ovat runoillan omia hahmoja.
## Kolme kierrosta: säeparin sanat tulevat ruudun runopaperille tahdissa (sana kerrallaan), viimeinen sana puuttuu.
## Valitse neljästä sanasta se, joka sekä soi yhteen (riimi) että sopii merkitykseen, ennen kuin henki loppuu
## (HENKI s). A/D tai hiiri valitsee, E lausuu. Humalassa (drunk) sanat hyppivät. F / Esc lopettaa.
## Kamera rajataan laskemalla: lausujan pää ruudun yläkolmannekseen, patsas taustalle, yleisön päät alareunaan.
## finished(ok: bool, result: Dictionary {"oikein", "kierrokset", "quit"}); ok = vähintään OK_MIN oikein.

signal finished(ok: bool, result: Dictionary)

const Looks := preload("res://scripts/looks.gd")
const MG := preload("res://scripts/mg_draw.gd")
const B := preload("res://scripts/build.gd")
const BEAT := 0.42  # sanan väli lausunnassa (s)
const HENKI := 8.0  # aikaa valita sana (s)
const OK_MIN := 2
const SPEAKER := Vector3(0, 0.09, 1.75)  # lausujan paikka patsaan edessä kiveyksen pinnalla (paikallinen)

## Säeparit: [rivi 1, rivi 2 ilman viimeistä sanaa, oikea, [harhautukset: riimi ilman merkitystä, merkitys ilman riimiä, muu]].
## Omia säkeitä Eino Leinon hengessä (ei lainauksia).
const RUNOT := [
	["Kajaaninjoki virtaa hiljaa yöhön,", "mut aamulla se herättää taas", "työhön", ["vyöhön", "kouluun", "uneen"]],
	["Linnan raunioilla tuuli soittaa,", "kun kesäyö jo aamuksi", "koittaa", ["voittaa", "vaihtuu", "sammuu"]],
	["Junan ikkunasta katsoin kotiin päin,", "ja laiturilla ystävän mä", "näin", ["jäin", "huomasin", "tunsin"]],
	["Torilla kahvi höyryää ja pulla,", "ja ystävä jo kysyy: saanko", "tulla", ["mulla", "jäädä", "istua"]],
	["Kainuun korpi hiljaa huokailee,", "ja kuu sen yllä hopeaa", "valelee", ["kuokailee", "loistaa", "paistaa"]],
	["Mä lähden pois, mut sydän jää,", "kun Kajaanissa on niin kaunis", "sää", ["pää", "ilma", "päivä"]],
]
const KIITOS := ["Kaunis! Kuulitteko, miten se soi?", "Juuri niin. Leino olisi nyökännyt.", "Sana osui kuin kirves halkoon."]
const RIIMI_VAAN := "Soi se, mutta mitä se tarkoittaa?"
const MERKITYS_VAAN := "Hyvä sana, mutta ei soi yhteen."
const HENKI_LOPPUI := "Henki loppui. Ei se mitään, runo odottaa."

var drunk := 0.0
var host: Node3D  # opettaja Hilkka (runoviikko.gd)
var host_bubble: Label3D
var crowd: Array = []  # yleisön hahmot
var rounds: Array = []  # kierrosten runot (RUNOT-alkioita); tyhjä = kolme satunnaista

var _cam: Camera3D
var _prev_cam: Camera3D
var _me: Node3D
var _hud: CanvasLayer
var _c: Control
var _keys: Control
var _i := 0
var _phase := "intro"  # intro / lausu / valitse / tulos / loppu
var _t := 0.0
var _words: Array = []  # kierroksen sanat (rivi 1 + rivi 2)
var _shown := 0
var _opts: Array = []
var _sel := 0
var _results: Array = []  # "ok" / "riimi" / "merkitys" / "muu" / "henki"
var _picked := ""
var _say := ""
var _say_t := 0.0
var _cheer := 0.0
var _jitter := 0.0
var _done := false
var _card_rects: Array = []


func _ready() -> void:
	add_to_group("esc_lopettaa")
	if rounds.is_empty():
		var pool := RUNOT.duplicate()
		pool.shuffle()
		rounds = pool.slice(0, 3)
	_prev_cam = get_viewport().get_camera_3d()
	_cam = Camera3D.new()
	_cam.fov = 50.0
	_cam.far = 2000.0
	add_child(_cam)
	_cam.current = true
	_me = Looks.make(self, Looks.player())  # pelaajan nykyinen asu ja tukka
	_me.position = SPEAKER
	_me.rotation.y = PI  # kasvot +Z:aan (yleisöön)
	_me.play.call_deferred("Idle", 0.0)
	_build_hud()
	_frame_cam.call_deferred()
	_say_host("Tervetuloa runoiltaan! Tässä runossa puuttuu sana. Mikä se on?", 3.5)
	_t = 0.0


## Rajaus laskemalla: kokeillaan kameran etäisyyksiä, korkeuksia, sivusiirtoja ja katsepisteitä yleisön takaa ja valitaan
## se, jossa lausujan pää on keskellä ruudun yläosassa (x 0,5, y 0,36), lausuja on noin kolmannes ruudun korkeudesta,
## Leinon patsaan pää näkyy taustalla (y > 0,06) ja Hilkan pää (puhekupla) on reilusti ruudun sisällä. Ruudun alaosa
## jää runopaperille, joten jalat saavat jäädä paperin alle.
func _frame_cam() -> void:
	var size := Vector2(get_viewport().get_visible_rect().size)
	var head := to_global(SPEAKER + Vector3(0, 1.62, 0))
	var feet := to_global(SPEAKER)
	var statue := to_global(Vector3(0, 3.35, 0))
	var host_head := host.global_position + Vector3(0, 1.75, 0) if host != null else head
	var best := INF
	var b_eye := Vector3.ZERO
	var b_look := Vector3.ZERO
	for di in 16:
		for hi in 8:
			for si in 5:
				for li in 4:
					var eye := SPEAKER + Vector3((si - 2) * 0.5, 1.5 + hi * 0.2, 3.0 + di * 0.4)
					var look := SPEAKER + Vector3(0, 1.0 + li * 0.3, 0)
					_cam.look_at_from_position(to_global(eye), to_global(look))
					var a := _cam.unproject_position(head) / size
					var f := _cam.unproject_position(feet) / size
					var st := _cam.unproject_position(statue) / size
					var hh := _cam.unproject_position(host_head) / size
					var err := absf(a.y - 0.36) + absf(a.x - 0.5) + absf((f.y - a.y) - 0.34) + absf(si - 2) * 0.02
					err += maxf(0.0, 0.08 - st.y) * 8.0 + maxf(0.0, absf(hh.x - 0.5) - 0.32) * 8.0 + maxf(0.0, 0.2 - hh.y) * 8.0
					# Etualan kuulija ei saa peittää lausujaa: kuulijan pää tai hartiat lausujan kohdalla ruudulla.
					for ch: Node3D in crowd:
						for yy: float in [1.6, 1.3]:
							var cp := _cam.unproject_position(ch.global_position + Vector3(0, yy, 0)) / size
							if absf(cp.x - a.x) < 0.09 and cp.y < f.y and cp.y > a.y - 0.05:
								err += 2.0
					if err < best:
						best = err
						b_eye = eye
						b_look = look
	_cam.look_at_from_position(to_global(b_eye), to_global(b_look))


func _say_host(t: String, dur := 2.6) -> void:
	if host_bubble != null:
		host_bubble.text = t
	_say_t = dur


func _build_hud() -> void:
	_hud = CanvasLayer.new()
	_hud.layer = 6
	add_child(_hud)
	_c = Control.new()
	_c.set_anchors_preset(Control.PRESET_FULL_RECT)
	_c.mouse_filter = Control.MOUSE_FILTER_STOP
	_c.draw.connect(_draw_hud)
	_c.gui_input.connect(_gui)
	_hud.add_child(_c)
	_keys = preload("res://scripts/hint_bar.gd").new()
	_keys.compact = true
	_keys.centered = true
	_hud.add_child(_keys)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func _gui(e: InputEvent) -> void:
	if _phase != "valitse":
		return
	if e is InputEventMouseMotion:
		for i in _card_rects.size():
			if (_card_rects[i] as Rect2).has_point(e.position):
				_sel = i
	elif e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
		for i in _card_rects.size():
			if (_card_rects[i] as Rect2).has_point(e.position):
				_sel = i
				_pick()


func _start_round(i: int) -> void:
	_i = i
	var r: Array = rounds[i]
	_words = (String(r[0]) + " " + String(r[1])).split(" ", false)
	_shown = 0
	_opts = [r[2]] + (r[3] as Array)
	_opts.shuffle()
	_sel = 0
	_picked = ""
	_phase = "lausu"
	_t = 0.0
	_me.play("Idle_Talking", 0.3)


func _process(delta: float) -> void:
	_t += delta
	_say_t -= delta
	_cheer = maxf(0.0, _cheer - delta)
	if _say_t <= 0.0 and host_bubble != null:
		host_bubble.text = ""
	_crowd_react()
	_c.queue_redraw()
	if _done:
		return
	# Tulosvaiheessa lopetus ohittaa odotuksen: valmis suoritus ei muutu keskeytykseksi.
	if Input.is_action_just_pressed("mount") or Input.is_key_pressed(KEY_ESCAPE):
		_finish(_phase == "loppu")
		return
	match _phase:
		"intro":
			if _t > 3.2:
				_start_round(0)
		"lausu":
			var n := int(_t / BEAT)
			if n > _shown:
				_shown = mini(n, _words.size())
				Sfx.play("step_wood", -16.0, 1.4)
			if _shown >= _words.size() and _t > (_words.size() + 1) * BEAT:
				_phase = "valitse"
				_t = 0.0
		"valitse":
			if Input.is_action_just_pressed("left"):
				_sel = (_sel + 3) % 4
				Sfx.nappi("liike")
			if Input.is_action_just_pressed("right"):
				_sel = (_sel + 1) % 4
				Sfx.nappi("liike")
			if drunk > 0.05:
				_jitter -= delta
				if _jitter <= 0.0:
					_jitter = randf_range(1.6, 3.0) / (0.5 + drunk)
					if randf() < drunk:
						_sel = (_sel + (1 if randf() < 0.5 else 3)) % 4  # humalassa valinta lipsahtaa
			if Input.is_action_just_pressed("interact"):
				_pick()
			elif _t > HENKI:
				_picked = ""
				_resolve("henki")
		"tulos":
			if _t > 2.6:
				if _i >= rounds.size() - 1:
					_phase = "loppu"
					_t = 0.0
					var n_ok := _results.count("ok")
					_me.play("Idle", 0.4)
					if n_ok >= OK_MIN:
						_cheer = 4.0
						Sfx.palaute("voitto", -8.0)
						Sfx.play("aplodit", -2.0)
						_say_host("Bravo! %d runoa kolmesta soi oikein. Tervetuloa ensi vuonnakin!" % n_ok, 3.0)
					else:
						_say_host("Kiitos rohkeudesta. Runo ei ole kilpailu, mutta harjoitus tekee mestarin.", 3.0)
				else:
					_start_round(_i + 1)
		"loppu":
			if _t > 3.2:
				_finish(true)
	_update_keys()


func _pick() -> void:
	_picked = _opts[_sel]
	var r: Array = rounds[_i]
	if _picked == r[2]:
		_resolve("ok")
	elif _picked == (r[3] as Array)[0]:
		_resolve("riimi")
	elif _picked == (r[3] as Array)[1]:
		_resolve("merkitys")
	else:
		_resolve("muu")


func _resolve(kind: String) -> void:
	_results.append(kind)
	_phase = "tulos"
	_t = 0.0
	match kind:
		"ok":
			_cheer = 1.6
			Sfx.palaute("onnistuminen")
			Sfx.play("aplodit", -9.0)
			_say_host(KIITOS[_i % KIITOS.size()], 2.4)
		"riimi":
			Sfx.palaute("virhe", -4.0)
			_say_host(RIIMI_VAAN, 2.4)
		"merkitys":
			Sfx.palaute("virhe", -4.0)
			_say_host(MERKITYS_VAAN, 2.4)
		"muu":
			Sfx.palaute("virhe", -4.0)
			_say_host("Hmm. Ei ihan. Oikea sana oli \"%s\"." % rounds[_i][2], 2.4)
		"henki":
			Sfx.play("cloth", -8.0)
			_say_host(HENKI_LOPPUI, 2.4)


## Yleisö: hyvästä sanasta kädet ylös ja keinunta (taputus), muuten paikallaan.
func _crowd_react() -> void:
	for i in crowd.size():
		var ch: Node3D = crowd[i]
		if not is_instance_valid(ch):
			continue
		if _cheer > 0.0:
			var sh: Vector3 = ch.bone_position("upperarm_r")
			var sl: Vector3 = ch.bone_position("upperarm_l")
			var clap := absf(sin(_t * 9.0 + i)) * 0.06
			var mid := Vector3(0, sh.y + 0.05, -0.32)
			# Kädet rinnan eteen vastakkain (puoli olkaluun x:n etumerkistä), kyynärpäät ulos ja alas.
			var rs := signf(sh.x)
			var ls := signf(sl.x)
			ch.set_ik("arm_r", "upperarm_r", "lowerarm_r", "hand_r", mid + Vector3(rs * (clap + 0.03), 0, 0), sh + Vector3(rs * 0.4, -0.3, 0.1))
			ch.set_ik("arm_l", "upperarm_l", "lowerarm_l", "hand_l", mid + Vector3(ls * (clap + 0.03), 0, 0), sl + Vector3(ls * 0.4, -0.3, 0.1))
		elif ch.has_meta("taputti"):
			ch.clear_ik()
		if _cheer > 0.0:
			ch.set_meta("taputti", true)
		elif ch.has_meta("taputti"):
			ch.remove_meta("taputti")


func _finish(completed: bool) -> void:
	if _done:
		return
	_done = true
	for ch: Node3D in crowd:
		if is_instance_valid(ch):
			ch.clear_ik()
	if host_bubble != null:
		host_bubble.text = ""
	if is_instance_valid(_prev_cam):
		_prev_cam.current = true
	var n_ok := _results.count("ok")
	_keys.set_text("")
	finished.emit(completed and n_ok >= OK_MIN, {"oikein": n_ok, "kierrokset": _results.size(), "quit": not completed})
	queue_free()


func _update_keys() -> void:
	if _phase == "valitse":
		_keys.set_text("%s valitse sana   %s lausu   %s lopeta" % [Settings.pair("left", "right"), Settings.cap("interact"), Settings.cap("mount")])
	else:
		_keys.set_text("%s lopeta" % Settings.cap("mount"))


## Ruudun päällä: otsikko, kierrosten tulokset, runopaperi (säepari tahdissa ja aukko), sanakortit ja henkimittari.
func _draw_hud() -> void:
	var ci := _c
	var s := ci.size
	var f := ThemeDB.fallback_font
	# Otsikko ja tulospallot vasemmassa yläkulmassa: keskellä ylhäällä näkyy Leinon patsas lausujan takana.
	var w := 330.0
	MG.box(ci, Rect2(18, 14, w, 74), Color(0.08, 0.07, 0.06, 0.82), 8)
	ci.draw_string(f, Vector2(18, 40), "RUNOVIIKKO · RUNOILTA · %d/%d" % [mini(_i + 1, 3), 3], HORIZONTAL_ALIGNMENT_CENTER, w, 18, Color(1, 0.97, 0.9))
	for k in 3:
		var col := Color(0.35, 0.35, 0.35)
		if k < _results.size():
			col = Color(0.4, 0.95, 0.45) if _results[k] == "ok" else Color(0.95, 0.35, 0.3)
		ci.draw_circle(Vector2(18 + w / 2.0 - 50 + k * 50, 66), 10, col)
	_card_rects = []
	if _phase in ["lausu", "valitse", "tulos"]:
		_draw_paper(ci, s, f)
	if _phase == "loppu":
		var n_ok := _results.count("ok")
		var t := "%d / 3 runoa soi oikein. %s" % [n_ok, "Yleisö taputtaa!" if n_ok >= OK_MIN else "Yleisö nyökkää kohteliaasti."]
		var bw := 640.0
		var br := Rect2((s.x - bw) / 2.0, s.y * 0.66, bw, 56)
		MG.box(ci, br, Color(0.08, 0.07, 0.06, 0.85), 10, 4, Color(0.6, 0.55, 0.4), 2)
		ci.draw_string(f, br.position + Vector2(0, 36), t, HORIZONTAL_ALIGNMENT_CENTER, bw, 22, Color(1, 0.96, 0.85))


## Runopaperi: kellertävä paperiarkki, punainen marginaaliviiva ja vaaleansiniset rivit; säkeet tummalla, puuttuva
## sana alleviivattuna aukkona (valinnan jälkeen vihreällä tai punaisella). Kortit paperin alla.
func _draw_paper(ci: Control, s: Vector2, f: Font) -> void:
	var pw := minf(860.0, s.x - 60.0)
	var pr := Rect2((s.x - pw) / 2.0, s.y * 0.6, pw, 132)
	MG.box(ci, Rect2(pr.position + Vector2(5, 6), pr.size), Color(0, 0, 0, 0.35), 6)
	MG.box(ci, pr, Color(0.98, 0.95, 0.85), 6, 0, Color(0.7, 0.62, 0.45), 2)
	for k in 3:
		var y := pr.position.y + 42 + k * 38
		ci.draw_line(Vector2(pr.position.x + 12, y + 6), Vector2(pr.end.x - 12, y + 6), Color(0.6, 0.75, 0.9, 0.6), 1.0)
	ci.draw_line(Vector2(pr.position.x + 46, pr.position.y + 6), Vector2(pr.position.x + 46, pr.end.y - 6), Color(0.85, 0.3, 0.3, 0.7), 1.5)
	var r: Array = rounds[_i]
	var n1 := String(r[0]).split(" ", false).size()
	var l1 := " ".join(_words.slice(0, mini(_shown, n1)))
	var l2 := " ".join(_words.slice(n1, maxi(_shown, n1)))
	var ink := Color(0.15, 0.13, 0.25)
	ci.draw_string(f, pr.position + Vector2(60, 46), l1, HORIZONTAL_ALIGNMENT_LEFT, pw - 80, 26, ink)
	var x2 := pr.position.x + 60
	ci.draw_string(f, Vector2(x2, pr.position.y + 84), l2, HORIZONTAL_ALIGNMENT_LEFT, pw - 80, 26, ink)
	if _shown >= _words.size():
		var gx := x2 + f.get_string_size(l2 + " ", HORIZONTAL_ALIGNMENT_LEFT, -1, 26).x
		var gap := "______" if _picked == "" else _picked
		var gc := ink
		if _phase == "tulos":
			gc = Color(0.15, 0.6, 0.2) if _results[-1] == "ok" else Color(0.8, 0.2, 0.15)
			if _results[-1] == "henki":
				gap = "______"
		ci.draw_string(f, Vector2(gx, pr.position.y + 84), gap, HORIZONTAL_ALIGNMENT_LEFT, -1, 26, gc)
		if _phase == "tulos" and _results[-1] != "ok":
			var wr := gx + f.get_string_size(gap + "  ", HORIZONTAL_ALIGNMENT_LEFT, -1, 26).x
			ci.draw_string(f, Vector2(wr, pr.position.y + 84), "→ %s" % r[2], HORIZONTAL_ALIGNMENT_LEFT, -1, 22, Color(0.15, 0.5, 0.2))
	# Sanakortit ja henkimittari.
	if _phase == "valitse":
		var cw := 150.0
		var gap_x := 18.0
		var total := cw * 4 + gap_x * 3
		var y0 := pr.end.y + 16
		for i in 4:
			var cr := Rect2((s.x - total) / 2.0 + i * (cw + gap_x), y0, cw, 46)
			_card_rects.append(cr)
			var on := i == _sel
			var lift := -6.0 if on else 0.0
			cr.position.y += lift
			MG.box(ci, Rect2(cr.position + Vector2(3, 4), cr.size), Color(0, 0, 0, 0.35), 6)
			MG.box(ci, cr, Color(1.0, 0.92, 0.55) if on else Color(0.95, 0.93, 0.88), 6, 0, Color(0.55, 0.4, 0.15) if on else Color(0.6, 0.58, 0.5), 3 if on else 1)
			ci.draw_string(f, cr.position + Vector2(0, 31), String(_opts[i]), HORIZONTAL_ALIGNMENT_CENTER, cw, 22, ink)
		var left := clampf(1.0 - _t / HENKI, 0.0, 1.0)
		var mr := Rect2((s.x - total) / 2.0, pr.position.y - 18, total, 10)
		MG.box(ci, mr, Color(0.08, 0.07, 0.06, 0.75), 4)
		ci.draw_rect(Rect2(mr.position, Vector2(mr.size.x * left, mr.size.y)), Color(0.45, 0.75, 0.95).lerp(Color(0.95, 0.4, 0.3), 1.0 - left))
		ci.draw_string(f, mr.position + Vector2(0, -6), "HENKI", HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color(1, 0.97, 0.9))
