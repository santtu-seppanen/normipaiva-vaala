extends CanvasLayer
## Taidemuseon taulujen suoristus (#57): pelimaailmassa 3D:nä taidemuseon pääseinällä (taidemuseo_interior.gd:
## paint_cam rajaa taulun keskelle ja isoksi, pelaajan hahmo vasemmalla reunalla). Taulu roikkuu naulassa narun
## varassa ja heiluu: A/D (tai nuolet) liu'uttaa narua naulalla, jolloin taulun lepokulma muuttuu ja taulu heilahtaa.
## Kehyksen päällä on vesivaaka. E lukitsee taulun (sinitarra kulmiin): kulma alle OK_DEG ja liike lähes pysähtynyt =
## suora, muuten "vino" ja uusi yritys. Kolme taulua, kullekin MAX_TRIES yritystä. Humalassa (drunk) käsi tärisee:
## taulu saa satunnaisia tönäisyjä. F / Esc lopettaa.
## finished(ok: bool, result: Dictionary {"perfect", "tries", "failed", "quit"}).

signal finished(ok: bool, result: Dictionary)

const MG := preload("res://scripts/mg_draw.gd")
const Riemu := preload("res://scripts/riemu.gd")
const OK_DEG := 0.8
const PERFECT_DEG := 0.35
const MAX_VEL := 5.0  # deg/s lukitushetkellä
const MAX_TRIES := 3
const K := 26.0  # heilurin jäykkyys
const DAMP := 2.2
const SLIDE := 7.0  # narun liu'utus (deg/s lepokulmaa)

var museo: Node3D
var drunk := 0.0

var _hud: Control
var _keys: Control
var _i := 0  # taulu 0..2
var _a := 0.0  # kulma (deg)
var _v := 0.0
var _eq := 0.0  # lepokulma
var _tries := 0
var _results: Array = []  # "perfect" / "ok" / "fail"
var _total_tries := 0
var _phase := "intro"  # intro / taulu / valmis / loppu
var _pause := 0.0
var _say := ""
var _say_t := 0.0
var _say_col := Color(0.98, 0.94, 0.82)
var _done := false
var _push_t := 0.0
var _flash := 0.0


func _ready() -> void:
	add_to_group("esc_lopettaa")
	layer = 6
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
	_start_painting(0)
	_phase = "intro"
	_pause = 3.0
	_comment("Museonjohtaja: \"Avajaisiin on tunti, ja taulut roikkuu vinossa. Katso vesivaakaa, kupla merkkien väliin.\"", 3.5)


func _comment(t: String, dur := 2.4, col := Color(0.98, 0.94, 0.82)) -> void:
	_say = t
	_say_t = dur
	_say_col = col


func _start_painting(i: int) -> void:
	_i = i
	_tries = 0
	_eq = (museo.paintings[i] as Node3D).rotation_degrees.z
	if absf(_eq) < 3.0:
		_eq = [7.0, -5.5, 9.0][i]
	_a = _eq
	_v = randf_range(-6.0, 6.0)
	museo.frame_painting(i)
	museo.set_tilt(i, _a)


func _process(delta: float) -> void:
	_hud.queue_redraw()
	_say_t -= delta
	_flash = maxf(0.0, _flash - delta * 2.0)
	if _done:
		return
	# Tulosvaiheessa lopetus ohittaa odotuksen: valmis suoritus ei muutu keskeytykseksi.
	if Input.is_action_just_pressed("mount") or Input.is_key_pressed(KEY_ESCAPE):
		_finish(_phase == "loppu")
		return
	match _phase:
		"intro":
			_swing(delta, 0.0)
			_pause -= delta
			if _pause <= 0.0:
				_phase = "taulu"
		"taulu":
			var dir := Input.get_axis("left", "right")
			_swing(delta, dir)
			if Input.is_action_just_pressed("interact"):
				_lock()
		"valmis":
			_pause -= delta
			if _pause <= 0.0:
				if _i >= 2:
					_phase = "loppu"
					_pause = 3.4
					var ohi := _results.count("fail")
					Riemu.juhli(self, museo.loppukuva(), 3 if _results.count("perfect") == 3 else (2 if ohi == 0 else (1 if ohi < 3 else 0)), 3.2)
					_comment("Museonjohtaja: \"Suorassa kaikki kolme. Nyt kelpaa avata ovet!\"" if not "fail" in _results else
						"Museonjohtaja: \"No, vähän vinossa, mutta moderni taide antaa anteeksi.\"", 2.5)
				else:
					_start_painting(_i + 1)
					_phase = "taulu"
		"loppu":
			_pause -= delta
			if _pause <= 0.0:
				_finish(true)
	_update_keys()


## Heiluri: kulma pyrkii lepokulmaan, vaimenee hitaasti; narun liu'utus siirtää lepokulmaa ja heilauttaa taulua.
## Humalassa satunnaisia tönäisyjä.
func _swing(delta: float, dir: float) -> void:
	_eq = clampf(_eq - dir * SLIDE * delta, -35.0, 35.0)  # naru ei liu'u loputtomiin: taulu ei pyörähdä naulan ympäri
	_v += dir * -12.0 * delta
	_v += (-K * (_a - _eq) - DAMP * _v) * delta
	_a += _v * delta
	_push_t -= delta
	if drunk > 0.05 and _push_t <= 0.0:
		_push_t = randf_range(0.6, 1.4)
		_v += randf_range(-1.0, 1.0) * drunk * 8.0
	museo.set_tilt(_i, _a)


func _lock() -> void:
	_tries += 1
	_total_tries += 1
	if absf(_a) < OK_DEG and absf(_v) < MAX_VEL:
		var perfect := absf(_a) < PERFECT_DEG and _tries == 1
		_results.append("perfect" if perfect else "ok")
		_a = 0.0 if perfect else _a
		_v = 0.0
		museo.set_tilt(_i, _a)
		Sfx.palaute("onnistuminen", -3.0)
		_flash = 1.0
		_comment("Suorassa! %s" % ("Ensimmäisellä yrityksellä, kuin vatupassilla piirretty." if perfect else "Sinitarrat kulmiin, ja se pysyy."), 1.8, Color(0.75, 1.0, 0.7))
		museo.say(museo.guests[2], ["Kaunis!", "Nyt on hyvä.", "Mikä maalaus!"][_i], 2.0)
		_phase = "valmis"
		_pause = 1.8
		return
	Sfx.play("cloth", -6.0, 0.8)
	if _tries >= MAX_TRIES:
		_results.append("fail")
		_comment("Kolmas yritys, ja taulu jäi vinoon (%.1f°). Johtaja huokaa: \"Jätetään se. Taiteilija ei tule avajaisiin.\"" % _a, 2.6, Color(1.0, 0.6, 0.5))
		_phase = "valmis"
		_pause = 2.4
		return
	_v += signf(_a) * 6.0 if _a != 0.0 else 6.0
	var why := "Vino (%.1f°)!" % _a if absf(_a) >= OK_DEG else "Heiluu vielä! Anna sen asettua."
	_comment("%s Sinitarra irti ja uudestaan. (yritys %d/%d)" % [why, _tries, MAX_TRIES], 2.0, Color(1.0, 0.85, 0.5))


func _finish(completed: bool) -> void:
	if _done:
		return
	_done = true
	var r := {"perfect": _results.count("perfect"), "tries": _total_tries, "failed": _results.count("fail"), "quit": not completed}
	_keys.set_text("")
	finished.emit(completed and r.failed == 0, r)
	queue_free()


func _update_keys() -> void:
	if _phase == "taulu":
		_keys.set_text("[%s/%s] liu'uta narua   %s lukitse   %s lopeta" % [Settings.action_key("left"), Settings.action_key("right"),
			Settings.cap("interact"), Settings.cap("mount")])
	else:
		_keys.set_text("%s lopeta" % Settings.cap("mount"))


## Ruudun päällä: otsikko, kallistusmittari (vesivaa'an asteikko), taulujen tulokset ja kerronta.
func _draw_hud() -> void:
	var ci := _hud
	var s := ci.size
	var f := ThemeDB.fallback_font
	var w := 620.0
	MG.box(ci, Rect2((s.x - w) / 2.0, 14, w, 44), Color(0.08, 0.07, 0.06, 0.82), 8)
	var title: String = museo.WORKS[_i][0]
	ci.draw_string(f, Vector2((s.x - w) / 2.0, 44), "TAULUJEN RIPUSTUS · %d/3 · \"%s\"" % [_i + 1, title] if _phase != "loppu" else "TAULUJEN RIPUSTUS · avajaiset", HORIZONTAL_ALIGNMENT_CENTER, w, 19, Color(1, 0.97, 0.9))
	# Kallistusmittari oikeassa reunassa: asteikko ±10°, vihreä alue ±OK_DEG, neula = kulma.
	var mr := Rect2(s.x - 290, s.y * 0.42, 260, 70)  # nimikyltin yläpuolella
	if _phase != "loppu":
		_draw_vaaka(ci, f, mr)
	_draw_tulokset(ci, f, s)


func _draw_vaaka(ci: Control, f: Font, mr: Rect2) -> void:
	MG.box(ci, mr, Color(0.08, 0.07, 0.06, 0.82), 8)
	var bar := Rect2(mr.position.x + 20, mr.position.y + 34, mr.size.x - 40, 18)
	ci.draw_rect(bar, Color(0.75, 0.9, 0.45))
	var sc := bar.size.x / 20.0
	var cx := bar.position.x + bar.size.x / 2.0
	ci.draw_rect(Rect2(cx - OK_DEG * sc, bar.position.y, OK_DEG * 2.0 * sc, bar.size.y), Color(0.3, 0.75, 0.3))
	for k in range(-10, 11, 5):
		ci.draw_line(Vector2(cx + k * sc, bar.position.y - 4), Vector2(cx + k * sc, bar.end.y), Color(0.1, 0.1, 0.1), 1.0)
	var nx := cx + clampf(-_a, -10.0, 10.0) * sc
	ci.draw_circle(Vector2(nx, bar.position.y + bar.size.y / 2.0), 8, Color(1, 1, 0.95))
	ci.draw_arc(Vector2(nx, bar.position.y + bar.size.y / 2.0), 8, 0, TAU, 16, Color(0.2, 0.2, 0.2), 1.5)
	ci.draw_string(f, mr.position + Vector2(0, 24), "VESIVAAKA  %+.1f°" % -_a, HORIZONTAL_ALIGNMENT_CENTER, mr.size.x, 16, Color(1, 0.97, 0.9))


func _draw_tulokset(ci: Control, f: Font, s: Vector2) -> void:
	var rr := Rect2((s.x - 200) / 2.0, 66, 200, 34)
	MG.box(ci, rr, Color(0.08, 0.07, 0.06, 0.7), 8)
	for k in 3:
		var c := Color(0.35, 0.35, 0.35)
		if k < _results.size():
			c = {"perfect": Color(0.4, 0.95, 0.45), "ok": Color(0.95, 0.85, 0.3), "fail": Color(0.95, 0.3, 0.25)}[_results[k]]
		ci.draw_circle(rr.position + Vector2(50 + k * 50, 17), 10, c)
	if _say_t > 0.0 and _say != "":
		var bw := 700.0
		var hgt := f.get_multiline_string_size(_say, HORIZONTAL_ALIGNMENT_CENTER, bw - 28, 18).y
		var br := Rect2((s.x - bw) / 2.0, 108, bw, hgt + 20)
		MG.box(ci, br, Color(0.08, 0.07, 0.06, 0.85), 10, 4, _say_col.darkened(0.4), 2)
		ci.draw_multiline_string(f, br.position + Vector2(14, 28), _say, HORIZONTAL_ALIGNMENT_CENTER, bw - 28, 18, -1, _say_col)
	if _flash > 0.0:
		ci.draw_rect(Rect2(Vector2.ZERO, s), Color(1, 1, 0.9, _flash * 0.15))
