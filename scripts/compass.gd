extends Control
## Kompassinauha ruudun yläreunassa: ilmansuunnat liikkuvat kameran suunnan mukaan (P ylös kartalla = -Z).
## Paperikartalta valittu kohde näkyy nauhalla omassa suunnassaan, näkökentän ulkopuolella reunalla nuolena, ja sen
## alla matka (alle 80 m "lähellä"); perillä (alle 10 m) kohde poistuu. Mökillä lähin viinakätkö näkyy geokätkön
## tapaan keltaisena pullona, jonka alla matka metreinä (main.gd _viina_kompassiin). Tarinan tavoite on oranssi "!"
## (tavoite_paikka.gd): silloin mopomatkan kohdetta (Siitari tai Paapeli) ei piirretä erikseen.

const SPAN := 180.0  # asteita nauhan reunasta reunaan
const NEAR := 80.0
const ARRIVE := 10.0  # oma kohde poistuu, kun ollaan näin lähellä
const NAMES := {0: "P", 45: "KO", 90: "I", 135: "KA", 180: "E", 225: "LO", 270: "L", 315: "LU"}
const TARGET_COL := Color(0.9, 0.15, 0.1)
const CACHE_COL := Color(1.0, 0.75, 0.1)
const TAVOITE_COL := Color(1.0, 0.55, 0.12)  # sama oranssi kuin tutkassa (arki.gd MERKKI)
const TAVOITE_PERILLA := 5.0  # näin lähellä (m) merkkiä ei enää näytetä

var player: Node3D
var paper: Control  # paper_map.gd: has_target, target_world() (maailman x/z tai null)
var only_target := false  # Kajaanissa ja varuskunnassa: vain oma kohde (main.gd), ei kätköä eikä matkan kohdetta
var has_cache := false
var cache := Vector2.ZERO  # viinakätkö (maailman x/z)
var has_viina := false  # lähin viinakätkö Neittävällä (main.gd _viina_kompassiin): näkyy myös matkan kohteen (cache) rinnalla
var viina := Vector2.ZERO
var tavoitteet: Array = []  # tarinan tavoitteen paikat kartan kehyksessä (main.gd _tavoite_merkit): näytetään lähin
var _varatut: Array[float] = []  # tässä piirrossa kirjoitettujen matkojen x: aivan viereen ei kirjoiteta toista päälle
var cache_text := ""  # merkin alla; tyhjä = matka metreinä (mopomatkalla kohteen nimi ja todellinen matka)


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	anchor_left = 0.5
	anchor_right = 0.5
	offset_top = 10
	offset_bottom = 54


func _process(_delta: float) -> void:
	# Oma kohde poistuu perillä (myös kun kompassi on piilossa).
	if paper != null and paper.has_target:
		var t: Variant = paper.target_world()
		var me: Variant = paper.me_world()
		if t != null and me != null and (t as Vector2).distance_to(me) < ARRIVE:
			paper.perilla()
			Sfx.palaute("onnistuminen", -6.0)
	var w := minf(440.0, get_viewport_rect().size.x * 0.36)
	offset_left = -w / 2.0
	offset_right = w / 2.0
	queue_redraw()


## Kameran suunta asteina: 0 = pohjoinen, 90 = itä.
func _heading() -> float:
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return 0.0
	var f := -cam.global_transform.basis.z
	return fposmod(rad_to_deg(atan2(f.x, -f.z)), 360.0)


func _x_for(deg: float, heading: float) -> float:
	return size.x / 2.0 + wrapf(deg - heading, -180.0, 180.0) / SPAN * size.x


func _draw() -> void:
	var font := ThemeDB.fallback_font
	var w := size.x
	var h := size.y
	draw_rect(Rect2(Vector2.ZERO, size), Color(0, 0, 0, 0.35))
	draw_line(Vector2(0, h - 1), Vector2(w, h - 1), Color(1, 1, 1, 0.3), 1.0)
	var heading := _heading()
	for d in range(0, 360, 15):
		var x := _x_for(d, heading)
		if x < 4.0 or x > w - 4.0:
			continue
		if NAMES.has(d):
			var txt: String = NAMES[d]
			var main := d % 90 == 0
			var fs := 20 if main else 14
			var col := Color(1, 0.35, 0.3) if d == 0 else (Color.WHITE if main else Color(0.85, 0.85, 0.85))
			var tw := font.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
			draw_string_outline(font, Vector2(x - tw / 2.0, 24), txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, 4, Color.BLACK)
			draw_string(font, Vector2(x - tw / 2.0, 24), txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, col)
		else:
			draw_line(Vector2(x, h - 12), Vector2(x, h - 4), Color(1, 1, 1, 0.6), 1.5)
	# Keskikohta.
	var c := w / 2.0
	draw_colored_polygon(PackedVector2Array([Vector2(c - 6, h), Vector2(c + 6, h), Vector2(c, h - 8)]), Color(1, 1, 1, 0.9))
	_varatut.clear()
	_draw_target(heading)
	_draw_tavoite(heading)
	if has_cache and tavoitteet.is_empty() and not (has_viina and cache.distance_to(viina) < 1.0):
		_draw_merkki(heading, cache, cache_text, false)
	if has_viina:
		_draw_merkki(heading, viina, "", true)


## Ilmansuunta tekstinä (P, KO, I, ...) asteista: 0 = pohjoinen, 90 = itä.
static func dir_name(deg: float) -> String:
	return NAMES[int(roundf(fposmod(deg, 360.0) / 45.0)) % 8 * 45]


## Suunta asteina pisteestä a pisteeseen b (maailman x/z; pohjoinen = -Z).
static func bearing_deg(a: Vector2, b: Vector2) -> float:
	var d := b - a
	return fposmod(rad_to_deg(atan2(d.x, -d.y)), 360.0)


## Matka merkin alle, ellei aivan vieressä ole jo toista.
func _matka(x: float, txt: String, col: Color) -> void:
	for v in _varatut:
		if absf(x - v) < 48.0:
			return
	_varatut.append(x)
	var font := ThemeDB.fallback_font
	var at := Vector2(x - font.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 13).x / 2.0, size.y + 14)
	draw_string_outline(font, at, txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, 4, Color.BLACK)
	draw_string(font, at, txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, col)


static func matka_teksti(d: float) -> String:
	return "%d m" % roundi(d) if d < 1000.0 else "%s km" % String.num(d / 1000.0, 1).replace(".", ",")


## Lähin tarinan tavoitteen paikka: [maailman x/z, matka] tai [] (ei paikkaa tai ollaan perillä).
func lahin_tavoite() -> Array:
	var me: Variant = paper.me_world() if paper != null and not tavoitteet.is_empty() else null
	if me == null:
		return []
	var out: Array = []
	for p: Vector2 in tavoitteet:
		var w: Variant = paper._frame_to_world(p)
		if w != null and (out.is_empty() or (w as Vector2).distance_to(me) < float(out[1])):
			out = [w, (w as Vector2).distance_to(me)]
	return [] if out.is_empty() or float(out[1]) < TAVOITE_PERILLA else out


## Tarinan tavoite: "!" nauhan yläosassa omassa suunnassaan, näkökentän ulkopuolella sillä reunalla nuolen kanssa.
func _draw_tavoite(heading: float) -> void:
	var t := lahin_tavoite()
	if t.is_empty():
		return
	var rel := wrapf(bearing_deg(paper.me_world(), t[0]) - heading, -180.0, 180.0)
	var c := Vector2(size.x / 2.0 + rel / SPAN * size.x, 14.0)
	if absf(rel) > SPAN / 2.0 - 8.0:
		var s := signf(rel)
		c.x = size.x / 2.0 + s * (size.x / 2.0 - 22.0)
		draw_colored_polygon(PackedVector2Array([
			c + Vector2(s * 20.0, 0), c + Vector2(s * 9.0, -7), c + Vector2(s * 9.0, 7)]), TAVOITE_COL)
	draw_circle(c, 10.5, Color.BLACK)
	draw_circle(c, 9.0, TAVOITE_COL)
	draw_rect(Rect2(c.x - 1.5, c.y - 6.0, 3.0, 7.5), Color.BLACK)
	draw_rect(Rect2(c.x - 1.5, c.y + 3.0, 3.0, 3.0), Color.BLACK)
	_matka(c.x, matka_teksti(t[1]), TAVOITE_COL.lightened(0.25))


## Keltainen merkki suuntaan to: nauhalla vinoneliö (viinakätkö = pullo) ja matka tai teksti, sivulla nuoli alareunassa.
func _draw_merkki(heading: float, to: Vector2, teksti: String, pullo: bool) -> void:
	if player == null or only_target:
		return
	var p := Vector2(player.global_position.x, player.global_position.z)
	var rel := wrapf(bearing_deg(p, to) - heading, -180.0, 180.0)
	var h := size.y
	if absf(rel) > SPAN / 2.0 - 4.0:
		var s := signf(rel)
		var ex := size.x / 2.0 + s * (size.x / 2.0 - 4.0)
		draw_colored_polygon(PackedVector2Array([
			Vector2(ex, h - 11), Vector2(ex - s * 11, h - 19), Vector2(ex - s * 11, h - 3)]), CACHE_COL)
		return
	var x := size.x / 2.0 + rel / SPAN * size.x
	var m := Vector2(x, h - 8)
	if pullo:
		for r: Array in [[1.5, Color.BLACK], [0.0, CACHE_COL]]:
			draw_rect(Rect2(m.x - 4.0, m.y - 3.0, 8.0, 10.0).grow(r[0]), r[1])
			draw_rect(Rect2(m.x - 1.5, m.y - 9.0, 3.0, 7.0).grow(r[0]), r[1])
		draw_rect(Rect2(m.x - 4.0, m.y - 3.0, 8.0, 10.0), CACHE_COL)
	else:
		draw_colored_polygon(PackedVector2Array([m + Vector2(0, -8), m + Vector2(7, 0), m + Vector2(0, 8), m + Vector2(-7, 0)]), Color.BLACK)
		draw_colored_polygon(PackedVector2Array([m + Vector2(0, -6), m + Vector2(5, 0), m + Vector2(0, 6), m + Vector2(-5, 0)]), CACHE_COL)
	_matka(x, teksti if teksti != "" else "%d m" % roundi(p.distance_to(to)), CACHE_COL)


func _draw_target(heading: float) -> void:
	if paper == null or not paper.has_target:
		return
	# Pelaaja kartan kautta: Kajaanissa ja varuskunnassa kävelijä on eri kappale kuin player.
	var tw_: Variant = paper.target_world()
	var me: Variant = paper.me_world()
	if tw_ == null or me == null:
		return  # kohde toisella kartalla
	var d: Vector2 = (tw_ as Vector2) - (me as Vector2)
	var bearing := rad_to_deg(atan2(d.x, -d.y))
	var rel := wrapf(bearing - heading, -180.0, 180.0)
	var h := size.y
	if absf(rel) > SPAN / 2.0 - 4.0:
		# Näkökentän ulkopuolella: nuoli reunaan.
		var s := signf(rel)
		var x := size.x / 2.0 + s * (size.x / 2.0 - 4.0)
		draw_colored_polygon(PackedVector2Array([
			Vector2(x, h / 2.0), Vector2(x - s * 12, h / 2.0 - 9), Vector2(x - s * 12, h / 2.0 + 9)]), TARGET_COL)
		return
	var x := size.x / 2.0 + rel / SPAN * size.x
	var m := Vector2(x, h - 8)
	draw_circle(m, 6.0, Color.BLACK)
	draw_circle(m, 4.5, TARGET_COL)
	# Matka kohteeseen kuten kätköillä; lähellä sana.
	_matka(x, "lähellä" if d.length() < NEAR else matka_teksti(d.length()), TARGET_COL.lightened(0.3))
