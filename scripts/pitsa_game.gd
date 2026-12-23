extends Node3D
## Siitarin pitsahaaste (Vaala, siitari_interior.gd): Siitarista saa kylän parasta pitsaa, ja baarin seinällä on
## haasteen sankaritaulu. Pelaaja istuu salin vapaaseen pöytään (TABLE), kokki tuo 45 cm perhepitsan (8 siivua), ja
## koko pitsa on syötävä AIKA sekunnissa. Voittaja syö ilmaiseksi ja pääsee taululle; muuten pitsa maksaa (main.gd).
## Mekaniikka kuten lettukisassa (lettu_game.gd): haukku täyttää suuta HAUKKU verran ja suu tyhjenee nielemällä, mutta
## maha täyttyy, ja täysi maha hidastaa nielemistä (_nielu). Kokis (hyppy) huuhtoo suuta, kulauksia on KULAUKSET.
## Liian iso suullinen = juusto valuu ja yskit (YSKA s).
## Pitsa on umpinaisista paloista (CLAUDE.md: syötävä esine paloista): jokainen siivu on kolme palaa (kärki, keski,
## reuna), joista jokaisella on oma kansi, pohja, kaaret ja leikkauspinnat; täytteet ovat palan lapsia.
## Kohtaus on pelimaailmassa 3D:nä (Siitarin sali, valot ja asiakkaat tulevat huoneesta), oma kamera pöydän edessä.
## Ruudulla vain käyttöliittymä: tilanne ylhäällä, suu- ja mahamittari alhaalla, kerronta laatikossa, näppäinohje.

signal finished(result: Dictionary)

const B := preload("res://scripts/build.gd")
const Looks := preload("res://scripts/looks.gd")
const Pose := preload("res://scripts/pose.gd")
const MG := preload("res://scripts/mg_draw.gd")
const Lakit := preload("res://scripts/lakit.gd")
const Riemu := preload("res://scripts/riemu.gd")
const Ilmeet := preload("res://scripts/ilmeet.gd")

const TABLE := Vector3(0.6, 0.0, -0.2)  # siitari_interior.gd _build_tables: vapaa pyöreä pöytä salin keskellä
const TABLE_TOP := 0.775
const SEAT := Vector3(0.6, 0.0, -0.98)  # tuoli pöydän takana (-Z), pelaajan kasvot +Z:aan (kameraa kohti)
const FACE := Vector3(0, 0, 1)
const PIZZA_C := Vector3(0.6, 0.0, -0.17)  # pitsan keskipiste pöydällä (y = pöydän kansi)
const PIZZA_R := 0.225
const PIZZA_H := 0.012  # täytteellisen pohjan paksuus
const RIM_R := 0.2  # reunan (kuoren) alku
const RIM_H := 0.026
const SLICES := 8
const RINGS := [0.0, 0.09, 0.155, PIZZA_R]  # palat siivussa: kärki, keski, reuna
const HAUKKU := 0.34
const NIELU := 0.11  # suun tyhjenemä sekunnissa tyhjällä mahalla
const YSKA := 2.0
const AIKA := 90.0
const KULAUKSET := 4
const KULAUS := 0.45  # kulaus kokista vie suusta
const ENNATYS := 72.0  # taulun alkuperäinen ennätys (Rane, 1.12)
const OTE_R := 0.207  # sormet pitävät siivua reunasta (säde pitsan keskeltä)
const SORMET := 0.085  # ranteesta sormien tyveen, jossa siivun reuna on
## Kokki pelaajan oikealla puolella pöydän takakulmassa (0,85 m pöydän keskeltä, pöydän säde 0,55), kameraa vinosti
## kohti: lähempänä kameraa kuin pelaaja, jotta pää ja hattu mahtuvat kuvaan (V-256 1: 0,95 m takana pää rajautui).
const COOK_AT := Vector3(1.25, 0.0, -0.75)
const COOK_LOOK := {"kuka": "kokki",  # kasvot (ilmeet.gd): kokki puhuu lähikuvassa koko haasteen ajan
	"shirt": Color(0.96, 0.96, 0.94), "pants": Color(0.2, 0.2, 0.22), "shoes": Color(0.1, 0.1, 0.1),
	"shoe": "nauhakenka", "hair": "Hair_Buzzed", "hair_color": Color(0.1, 0.08, 0.06), "beard": true, "height": 1.76,
	"belly": 0.7, "skin": Color(0.9, 0.74, 0.6)}
const COOK_LINES := {
	"alku": ["Siitarin perhepitsa: kinkkua, salamia, ananasta ja tuplajuusto. Puolitoista minuuttia. Aloita!",
		"Neljäkymmentäviis senttiä Siitarin ylpeyttä. Kello käy kun sanon nyt. NYT!"],
	"yska": ["Hengitä välillä, poika!", "Juusto on kuumaa, ei sitä tarvi kerralla.", "Kokista välissä!"],
	"puoli": ["Puolet mennyt. Nyt alkaa se oikea haaste.", "Puoliväli! Maha sanoo kohta vastaan."],
	"voitto": ["No niin! Kuva seinälle ja pitsa talon piikkiin.", "Siitarin sankari! Mää en uskonu."],
	"havio": ["Ei se mitään. Kuusitoista markkaa ja loput mukaan foliossa.", "Pitsa voitti tällä kertaa."],
}
const CHEER := ["Anna mennä!", "Vielä siivu!", "Ei tuo pojan maha anna periksi!", "Puree kuin Ranekin aikoinaan!"]

var room: Node3D  # siitari_interior.gd
var auto := false  # testi: syö tekoälyllä
var best := ENNATYS  # main.gd antaa taulun ennätyksen
var best_name := "Rane"

var _cam: Camera3D
var _prev_cam: Camera3D
var _me: Node3D
var _cook: Node3D
var _hud: CanvasLayer
var _ui: Control
var _keys: Node
var _props: Array[Node3D] = []
var _pieces: Array = []  # siivu -> [kärki, keski, reuna] (Node3D tai null)
var _tray: Node3D
var _glass_liquid: MeshInstance3D
var _siivu: Node3D  # kädessä oleva siivu: -Z kärkeen päin, origo sormien kohdalla reunassa
var _siivu_palat: Array = [null, null, null]  # siivun jäljellä olevat palat (kärki, keski, reuna)
var _siivu_alku := Transform3D()  # siivun paikka vuoalla, kun se otettiin
var _otto := 1.0  # 0..1 siivu vuoalta käteen
var _pito := 0.0  # 0..1 käsi levossa vuoan vieressä -> siivu kädessä rinnan edessä
var _nosto := 0.0  # 0..1 siivu suulle
var _suuhun := -1  # pala, joka lähtee siivusta, kun käsi on suulla
var _phase := "alku"  # alku, haaste, loppu, valmis
var _t := 0.0
var _time := 0.0
var _mouth := 0.0
var _maha := 0.0
var _cough := 0.0
var _sips := KULAUKSET
var _bites := 0
var _lift_t := 9.0
var _nod := 0.0
var _shake := 0.0
var _cam_base: Transform3D
var _story := ""
var _bubble := ""
var _bubble_t := 0.0
var _half_said := false
var _cheer_t := 8.0
var _next := 0.3
var _result := {}
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	_rng.seed = 1996
	_build()
	_hud = CanvasLayer.new()
	_hud.layer = 6
	add_child(_hud)
	_ui = Control.new()
	_ui.set_anchors_preset(Control.PRESET_FULL_RECT)
	_ui.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ui.draw.connect(_draw_ui)
	_hud.add_child(_ui)
	_keys = preload("res://scripts/hint_bar.gd").new()
	_keys.compact = true
	_keys.centered = true
	_hud.add_child(_keys)
	_story = "Siitarin pitsahaaste: koko perhepitsa puolessatoista minuutissa. Haukkaa, kun suussa on tilaa, ja huuhtele kokiksella."
	_cook_say(COOK_LINES.alku.pick_random())


func _exit_tree() -> void:
	for h in _hidden:
		if is_instance_valid(h):
			h.visible = true
	for p in _props:
		if is_instance_valid(p):
			p.queue_free()


# --- Pöytä, tuoli, pitsa ja hahmot ---------------------------------------------------------------------------------

## Pöydän omat astiat (siitari_interior.gd _build_tables: tuoppi ja kahvikuppi) jäisivät pitsan alle: piiloon haasteen
## ajaksi ja takaisin lopuksi.
var _hidden: Array[Node3D] = []


func _hide_table_props() -> void:
	for c in room.get_children():
		if c is MeshInstance3D and c.visible:
			var d: Vector3 = c.position - TABLE
			if absf(d.y - 0.83) < 0.06 and Vector2(d.x, d.z).length() < 0.35:
				c.visible = false
				_hidden.append(c)


func _build() -> void:
	_hide_table_props()
	# Tuoli pöydän taakse (istuin 0,48, selkänoja takana -Z:ssa).
	var chair := Node3D.new()
	room.add_child(chair)
	_props.append(chair)
	var wood := Color(0.35, 0.2, 0.12)
	B.mesh(chair, B.boxm(Vector3(0.45, 0.06, 0.45)), SEAT + Vector3(0, 0.45, 0), wood)
	for dx in [-0.18, 0.18]:
		for dz in [-0.18, 0.18]:
			B.mesh(chair, B.cyl(0.02, 0.02, 0.45, 6), SEAT + Vector3(dx, 0.22, dz), Color(0.2, 0.2, 0.2))
	B.mesh(chair, B.boxm(Vector3(0.45, 0.42, 0.04)), SEAT + Vector3(0, 0.72, -0.21), wood)
	# Pelaaja istumaan (kuten siitari_interior.gd _sit).
	_me = Looks.make(room, Looks.player())
	_props.append(_me)
	_me.play("Sitting_Idle", 0.0)
	Pose.seat(_me, FACE, SEAT + FACE * 0.08 + Vector3(0, 0.48, 0))
	Pose.feet_to_floor(_me, 0.0, FACE)
	# Kokki pöydän vieressä esiliinassa.
	_cook = Looks.make(room, COOK_LOOK)
	_props.append(_cook)
	_cook.position = COOK_AT
	_cook.rotation.y = B.yaw_to((TABLE - COOK_AT).normalized())
	_cook.play("Idle", 0.0)
	# Kokin hattu päähän luuhun kiinni (valkoinen paita ja hattu: kokki).
	Lakit.kokinhattu(_cook)
	# Pitsa alumiinivuoalla, kokis lasissa, servettipino ja mauste.
	var top := TABLE_TOP
	_tray = Node3D.new()
	room.add_child(_tray)
	_props.append(_tray)
	_tray.position = Vector3(PIZZA_C.x, top, PIZZA_C.z)
	B.mesh(_tray, B.cyl(PIZZA_R + 0.02, PIZZA_R + 0.012, 0.008, 40), Vector3(0, 0.004, 0), Color(0.78, 0.79, 0.82))
	B.mesh(_tray, B.cyl(PIZZA_R + 0.02, PIZZA_R + 0.02, 0.003, 40), Vector3(0, 0.0095, 0), Color(0.86, 0.87, 0.9))
	var mat := B.vcol_srgb_mat().duplicate() as StandardMaterial3D
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	for s in SLICES:
		var a0 := TAU * s / SLICES
		var a1 := TAU * (s + 1) / SLICES
		var row: Array = []
		for k in 3:
			var p := Node3D.new()
			p.position = Vector3(0, 0.011, 0)
			_tray.add_child(p)
			var m := MeshInstance3D.new()
			m.mesh = _piece_mesh(a0, a1, RINGS[k], RINGS[k + 1], k == 2)
			m.material_override = mat
			p.add_child(m)
			_toppings(p, a0, a1, RINGS[k], minf(RINGS[k + 1], RIM_R - 0.008))
			row.append(p)
		_pieces.append(row)
	var glass_at := TABLE + Vector3(-0.3, top, 0.22)
	var glass := B.mesh(room, B.cyl(0.04, 0.034, 0.15, 16), glass_at + Vector3(0, 0.075, 0), Color(0.85, 0.92, 0.95, 0.35))
	(glass.material_override as StandardMaterial3D).transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_props.append(glass)
	_glass_liquid = B.mesh(room, B.cyl(0.036, 0.031, 0.12, 16), glass_at + Vector3(0, 0.065, 0), Color(0.22, 0.09, 0.05))
	_props.append(_glass_liquid)
	var napkins := B.mesh(room, B.boxm(Vector3(0.12, 0.03, 0.12)), TABLE + Vector3(0.36, top + 0.015, 0.18), Color(0.97, 0.97, 0.95))
	_props.append(napkins)
	var orega := B.mesh(room, B.cyl(0.02, 0.02, 0.08, 10), TABLE + Vector3(-0.34, top + 0.04, -0.12), Color(0.35, 0.45, 0.2))
	_props.append(orega)
	# Siivu käteen: vuoan palat siirtyvät tähän (_ota_siivu).
	_siivu = Node3D.new()
	room.add_child(_siivu)
	_props.append(_siivu)
	# Oma kamera pöydän edestä.
	_prev_cam = get_viewport().get_camera_3d()
	_cam = Camera3D.new()
	_cam.fov = 50.0
	room.add_child(_cam)
	_props.append(_cam)
	_cam.current = true
	_frame_cam()


## Rengaslohko: kansi (yläpinta y1), pohja (0), ulkokaari, sisäkaari (r0 > 0) ja leikkauspinnat a0, a1.
static func _ring(vs: PackedVector3Array, ns: PackedVector3Array, cs: PackedColorArray, a0: float, a1: float, r0: float,
		r1: float, y1: float, top_col: Callable, side: Color) -> void:
	var n := 6
	var quad := func(p: Array, nrm: Vector3, col: Array) -> void:
		for k: int in [0, 1, 2, 0, 2, 3]:
			vs.append(p[k])
			ns.append(nrm)
			cs.append(col[k])
	for i in n:
		var u0 := lerpf(a0, a1, float(i) / n)
		var u1 := lerpf(a0, a1, float(i + 1) / n)
		var d0 := Vector3(cos(u0), 0, sin(u0))
		var d1 := Vector3(cos(u1), 0, sin(u1))
		var t := [d0 * r0 + Vector3(0, y1, 0), d1 * r0 + Vector3(0, y1, 0), d1 * r1 + Vector3(0, y1, 0), d0 * r1 + Vector3(0, y1, 0)]
		quad.call(t, Vector3.UP, [top_col.call(t[0]), top_col.call(t[1]), top_col.call(t[2]), top_col.call(t[3])])
		var bt := [d0 * r0, d0 * r1, d1 * r1, d1 * r0]
		var bc := Color(0.82, 0.62, 0.32)
		quad.call(bt, Vector3.DOWN, [bc, bc, bc, bc])
		var na := (d0 + d1).normalized()
		quad.call([d0 * r1, d0 * r1 + Vector3(0, y1, 0), d1 * r1 + Vector3(0, y1, 0), d1 * r1], na, [side, side, side, side])
		if r0 > 0.0:
			var sc := Color(0.97, 0.88, 0.62)  # sisus (purtu pinta)
			quad.call([d1 * r0, d1 * r0 + Vector3(0, y1, 0), d0 * r0 + Vector3(0, y1, 0), d0 * r0], -na, [sc, sc, sc, sc])
	for u: float in [a0, a1]:
		var d := Vector3(cos(u), 0, sin(u))
		var nrm := Vector3(sin(u), 0, -cos(u)) * (1.0 if u == a0 else -1.0)
		var cut := [Color(0.95, 0.85, 0.55), Color(0.95, 0.85, 0.55), Color(0.98, 0.8, 0.35), Color(0.98, 0.8, 0.35)]
		quad.call([d * r0, d * r1, d * r1 + Vector3(0, y1, 0), d * r0 + Vector3(0, y1, 0)], nrm, cut)


## Pala: täytteinen pohja (juusto ja tomaattikastike) ja reunapalassa paistettu kuori (RIM_R..PIZZA_R, korkeampi).
static func _piece_mesh(a0: float, a1: float, r0: float, r1: float, rim: bool) -> ArrayMesh:
	var vs := PackedVector3Array()
	var ns := PackedVector3Array()
	var cs := PackedColorArray()
	var cheese := func(p: Vector3) -> Color:
		var n := sin(p.x * 91.0) * cos(p.z * 77.0) + sin((p.x + p.z) * 143.0) * 0.5
		var c := Color(1.0, 0.86, 0.42).lerp(Color(0.93, 0.55, 0.2), clampf(n * 0.5, 0.0, 0.6))
		return c.lerp(Color(0.85, 0.25, 0.12), 0.25) if n < -0.9 else c  # kastike pilkistää
	var crust := func(p: Vector3) -> Color:
		var n := sin(p.x * 120.0 + p.z * 60.0)
		return Color(0.86, 0.6, 0.28).lerp(Color(0.62, 0.36, 0.14), clampf(n * 0.5 + 0.3, 0.0, 0.7))
	if rim:
		_ring(vs, ns, cs, a0, a1, r0, RIM_R, PIZZA_H, cheese, Color(0.9, 0.7, 0.35))
		_ring(vs, ns, cs, a0, a1, RIM_R, r1, RIM_H, crust, Color(0.72, 0.45, 0.2))
	else:
		_ring(vs, ns, cs, a0, a1, r0, r1, PIZZA_H, cheese, Color(0.9, 0.7, 0.35))
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in range(0, vs.size(), 3):
		for k: int in [0, 2, 1]:
			st.set_normal(ns[i + k])
			st.set_color(cs[i + k])
			st.add_vertex(vs[i + k])
	return st.commit()


## Täytteet palan päälle: salamiviipaleet, kinkkukuutiot ja ananaspalat (palan lapsia, lähtevät palan mukana).
func _toppings(p: Node3D, a0: float, a1: float, r0: float, r1: float) -> void:
	if r1 - r0 < 0.03:
		return
	var area := (r1 * r1 - r0 * r0) * (a1 - a0) / 2.0
	var n := maxi(1, int(area / 0.0016))
	for i in n:
		var a := _rng.randf_range(a0 + 0.08, a1 - 0.08)
		var r := sqrt(_rng.randf_range(r0 * r0, r1 * r1))
		r = clampf(r, r0 + 0.018, r1 - 0.018)
		var at: Vector3 = Vector3(cos(a) * r, PIZZA_H, sin(a) * r)
		match i % 3:
			0:
				B.mesh(p, B.cyl(0.019, 0.019, 0.004, 14), at + Vector3(0, 0.002, 0), Color(0.68, 0.12, 0.1))
				B.mesh(p, B.cyl(0.004, 0.004, 0.0045, 6), at + Vector3(0.007, 0.0025, 0.004), Color(0.95, 0.85, 0.78))
			1:
				B.mesh(p, B.boxm(Vector3(0.022, 0.006, 0.016)), at + Vector3(0, 0.003, 0), Color(0.95, 0.62, 0.6),
					Vector3(0, _rng.randf() * 180.0, 0))
			_:
				B.mesh(p, B.boxm(Vector3(0.016, 0.008, 0.012)), at + Vector3(0, 0.004, 0), Color(1.0, 0.88, 0.3),
					Vector3(0, _rng.randf() * 180.0, 0))
		if _rng.randf() < 0.5:  # oregano
			B.mesh(p, B.boxm(Vector3(0.004, 0.001, 0.004)), at + Vector3(0.012, 0.001, -0.01), Color(0.25, 0.4, 0.15))


## Kamera pöydän edestä ja yläviistosta: pitsa keskellä ja isona (n. 40 % ruudun leveydestä), pelaajan pää ylhäällä
## näkyvissä. Etäisyys haetaan projisoimalla pitsan reunat ja pää (ei arvata).
func _frame_cam() -> void:
	# Pitsa ruudun alakeskelle (y n. 64 %) ja isoksi; pelaajan pää ja kokin rinta ruudussa (projisoidaan luista).
	# Kameraa loitonnetaan, kunnes ne mahtuvat ja pitsa on enintään 36 % leveydestä.
	var vs := get_viewport().get_visible_rect().size
	var pc := Vector3(PIZZA_C.x, TABLE_TOP, PIZZA_C.z)
	var dir := Vector3(0.15, 0.75, 1.0).normalized()
	var heads: Array[Vector3] = []
	heads.append(_me.to_global(_me.bone_position("Head")) + Vector3(0, 0.16, 0))
	heads.append(_cook.to_global(_cook.bone_position("Head")) + Vector3(0, 0.34, 0))  # kokin hatun yläreuna (V-256 1:
	# pää rajautui, ja puhekuplan nuoli osoitti yläreunaan)
	for i in 80:
		var eye := pc + dir * (0.8 + i * 0.03)
		_cam.global_transform = Transform3D(Basis.looking_at(room.to_global(pc) - room.to_global(eye), Vector3.UP),
			room.to_global(eye))
		for j in 40:
			if _cam.unproject_position(room.to_global(pc)).y >= vs.y * 0.64:
				break
			_cam.rotate_object_local(Vector3.RIGHT, deg_to_rad(0.5))
		var l := _cam.unproject_position(room.to_global(pc + Vector3(-PIZZA_R, 0, 0)))
		var r := _cam.unproject_position(room.to_global(pc + Vector3(PIZZA_R, 0, 0)))
		var ok := r.x - l.x <= vs.x * 0.36
		for h in heads:
			var hp := _cam.unproject_position(h)
			ok = ok and not _cam.is_position_behind(h) and hp.y >= vs.y * 0.2 and hp.x > vs.x * 0.05 and hp.x < vs.x * 0.95
		if ok:
			break
	_cam_base = _cam.transform
	print("PITSA rajaus: kamera %.2f m pitsasta, pitsa %.0f px, kokin hattu y %.0f, pelaajan pää y %.0f (ruutu %d)" % [
		_cam.global_position.distance_to(room.to_global(pc)),
		_cam.unproject_position(room.to_global(pc + Vector3(PIZZA_R, 0, 0))).x - _cam.unproject_position(room.to_global(pc - Vector3(PIZZA_R, 0, 0))).x,
		_cam.unproject_position(heads[1]).y, _cam.unproject_position(heads[0]).y, int(vs.y)])


# --- Haaste --------------------------------------------------------------------------------------------------------

func _process(delta: float) -> void:
	_t += delta
	if _bubble_t > 0.0:
		_bubble_t -= delta
		if _bubble_t <= 0.0:
			_bubble = ""
	if Input.is_action_just_pressed("mount") and _phase in ["alku", "haaste"]:
		_end(false, true)
		return
	match _phase:
		"alku":
			if _t > 3.0:
				_phase = "haaste"
				_t = 0.0
				_story = ""
				Sfx.play("bell", -6.0, 1.0)
		"haaste":
			_time += delta
			Sfx.aika(AIKA - _time)
			_tick(delta)
			if _time >= AIKA:
				_end(false, false)
		"loppu":
			if _pressed() or (auto and _t > 2.0):
				_phase = "valmis"
				_close()
				return
	_arm(delta)
	_nod = move_toward(_nod, 0.0, delta * 2.2)
	var cn := sin(_t * 26.0) * 0.25 if _cough > 0.0 else 0.0
	_me.set_override("neck_01", Vector3.RIGHT, _nod + cn)
	_shake = maxf(0.0, _shake - delta * 2.5)
	_cam.transform = _cam_base.translated_local(Vector3(randf_range(-1, 1), randf_range(-1, 1), 0) * _shake * 0.03)
	_update_keys()
	_ui.queue_redraw()


func _pressed() -> bool:
	return Input.is_action_just_pressed("interact")


## Nieleminen hidastuu, kun maha täyttyy (yli puolen: täydellä vain 45 %).
func _nielu() -> float:
	return NIELU * (1.0 - 0.55 * clampf((_maha - 0.5) / 0.5, 0.0, 1.0))


func _tick(delta: float) -> void:
	_mouth = maxf(0.0, _mouth - _nielu() * delta)
	if _cough > 0.0:
		_cough -= delta
		return
	if auto:
		_next -= delta
		if _next <= 0.0:
			_next = 0.15
			if _mouth > 0.55 and _sips > 0 and _maha > 0.3:
				_drink()
			elif _mouth + HAUKKU <= 1.0:
				_bite()
	else:
		if _pressed():
			_bite()
		elif Input.is_action_just_pressed("jump"):
			_drink()
	_cheer_t -= delta
	if _cheer_t <= 0.0:
		_cheer_t = _rng.randf_range(9.0, 14.0)
		var crowd: Array = room.get("_seurue") if room.get("_seurue") != null else []
		if not crowd.is_empty():
			room.say(crowd[_rng.randi() % crowd.size()], CHEER.pick_random(), 2.6)


func _next_piece() -> Array:
	for s in SLICES:
		for k in 3:
			if _pieces[s][k] != null:
				return [s, k]
	return []


func _bite() -> void:
	var nx := _next_piece()
	if nx.is_empty():
		return
	_nielaise()  # edellinen pala ehti jäädä kesken: pois ennen seuraavaa
	if nx[1] == 0:
		_ota_siivu(nx[0])
	_pieces[nx[0]][nx[1]] = null
	_suuhun = nx[1]
	_bites += 1
	_mouth += HAUKKU
	_maha = minf(1.0, _maha + 0.92 / (SLICES * 3))
	_nod = 0.35
	_lift_t = 0.0
	Sfx.play("cloth", -10.0, _rng.randf_range(0.5, 0.7))
	if _bites == SLICES * 3 / 2 and not _half_said:
		_half_said = true
		_cook_say(COOK_LINES.puoli.pick_random())
	if _mouth > 1.0:
		_choke()
	elif _next_piece().is_empty():
		_end(true, false)


func _drink() -> void:
	if _sips <= 0 or _cough > 0.0:
		return
	_sips -= 1
	_mouth = maxf(0.0, _mouth - KULAUS)
	_maha = minf(1.0, _maha + 0.02)
	_glass_liquid.scale.y = maxf(0.05, float(_sips) / KULAUKSET)
	_glass_liquid.position.y = TABLE_TOP + 0.005 + 0.06 * _glass_liquid.scale.y
	Sfx.play("kilahdus", -8.0)
	_nod = -0.2


func _choke() -> void:
	_cough = YSKA
	_mouth = 0.4
	_shake = 1.0
	var mouth := _me.to_global(_me.bone_position("Head")) + _me.global_basis * Vector3(0, 0.02, -0.12)
	_burst(mouth, Color(1.0, 0.85, 0.35), 24, 1.4)
	Sfx.play("grunt", -6.0, 1.1)
	_cook_say(COOK_LINES.yska.pick_random())


func _burst(at: Vector3, col: Color, n: int, speed := 0.8) -> void:
	var p := CPUParticles3D.new()
	p.one_shot = true
	p.emitting = false
	p.amount = n
	p.lifetime = 0.7
	p.explosiveness = 0.95
	p.direction = Vector3(0, 1, 0.6)
	p.spread = 55.0
	p.initial_velocity_min = speed * 0.5
	p.initial_velocity_max = speed
	p.gravity = Vector3(0, -6, 0)
	var m := SphereMesh.new()
	m.radius = 0.008
	m.height = 0.016
	p.mesh = m
	p.material_override = B.mat(col)
	room.add_child(p)
	p.global_position = at
	p.emitting = true
	get_tree().create_timer(1.2).timeout.connect(p.queue_free)


## Siivu s vuoalta käteen: sen kolme palaa siirtyvät _siivun lapsiksi niin, että kärki on -Z:aan ja reuna sormissa.
func _ota_siivu(s: int) -> void:
	var a := TAU * (s + 0.5) / SLICES
	var kadessa := Transform3D(Basis(Vector3.UP, a - PI / 2.0), Vector3(0, -PIZZA_H / 2.0, -OTE_R))
	for k in 3:
		var p: Node3D = _pieces[s][k]
		if k == 0:
			_siivu_alku = _tray.transform * p.transform * kadessa.affine_inverse()
		p.get_parent().remove_child(p)
		_siivu.add_child(p)
		p.transform = kadessa
		for m in p.find_children("*", "MeshInstance3D", true, false):
			m.set_meta("pehmea", true)  # kärki menee suuhun ja sormet painuvat taikinaan
		_siivu_palat[k] = p
	_siivu.transform = _siivu_alku
	_otto = 0.0


## Suulla oleva pala lähtee siivusta: muruja, ja jäljelle jää purtu reuna (palojen omat päätypinnat).
func _nielaise() -> void:
	if _suuhun < 0:
		return
	var p: Node3D = _siivu_palat[_suuhun]
	_siivu_palat[_suuhun] = null
	_suuhun = -1
	if p != null:
		p.queue_free()
		_burst(_suu(), Color(0.98, 0.82, 0.4), 10)


## Pelaajan suu maailmassa.
func _suu() -> Vector3:
	return _me.to_global(_me.bone_position("Head") + Vector3(0, -0.055, -0.115))


## Oikea käsi (IK): lepää vuoan vieressä, pitää siivua reunasta rinnan edessä ja nostaa sen kärjen suulle haukatessa.
func _arm(delta: float) -> void:
	_lift_t += delta
	var kadessa := _siivu_palat.any(func(p: Variant) -> bool: return p != null)
	_nosto = move_toward(_nosto, 1.0 if _suuhun >= 0 or (_lift_t < 0.4 and _nosto > 0.0) else 0.0, delta / (0.2 if _suuhun >= 0 else 0.35))
	_pito = move_toward(_pito, 1.0 if kadessa else 0.0, delta / 0.25)
	_otto = move_toward(_otto, 1.0, delta / 0.2)
	if _nosto >= 1.0:
		_nielaise()
	var inv := (room.global_transform.affine_inverse() * _me.global_transform).affine_inverse()
	var side := signf(room.to_local(_me.to_global(_me.bone_position("upperarm_r"))).x - SEAT.x)
	var suu := room.to_local(_suu())
	# Siivun kärki: ensimmäinen jäljellä oleva pala. Käsi jää niin kauas suusta, että kärki osuu huulille.
	var karki := 0
	while karki < 2 and _siivu_palat[karki] == null:
		karki += 1
	# Käsi on siivun reunan takana: sormet poikittain reunan alla vartalon keskelle päin, kämmen ylös ja kasvoihin päin.
	var sormet := Vector3(-side * 0.85, 0.35, 0.1).normalized()
	var kammen := Vector3(0, 0.8, -0.6)
	kammen = (kammen - sormet * kammen.dot(sormet)).normalized()
	var ote := sormet * SORMET + kammen * 0.03  # ranteesta siivun reunaan
	var ulos := Vector3(side * 0.3, -0.3, 0.9).normalized()  # suusta siivun reunaan
	var suulla: Vector3 = suu + ulos * (OTE_R - RINGS[karki] - 0.02) - ote
	var pidossa := suu + Vector3(side * 0.17, -0.2, 0.3)
	var lepo := Vector3(PIZZA_C.x + side * 0.16, TABLE_TOP + 0.05, PIZZA_C.z - 0.2)
	var k := smoothstep(0.0, 1.0, _nosto)
	var pk := smoothstep(0.0, 1.0, _pito)
	var hand := lepo.lerp(pidossa, pk).lerp(suulla, k)
	var kohti := (suu.lerp(suu + Vector3(0, -0.15, 0), 1.0 - k) - hand - ote).normalized()  # levossa siivu on loivemmin
	_me.set_ik("arm_r", "upperarm_r", "lowerarm_r", "hand_r", inv * hand, inv * (hand + Vector3(side * 0.4, -0.35, -0.15)))
	_me.set_ik_orient("arm_r", Pose.palm_basis(_me, "_r", inv.basis * sormet, inv.basis * kammen), pk)
	_me.set_open_hand("_r", 0.35 * pk)
	var perilla := Transform3D(Basis.looking_at(kohti, Vector3.UP), hand + ote)
	_siivu.transform = _siivu_alku.interpolate_with(perilla, smoothstep(0.0, 1.0, _otto))


func _end(won: bool, quit: bool) -> void:
	_phase = "loppu"
	_t = 0.0
	var eaten := float(_bites) / 3.0
	var record := won and _time < best
	_result = {"voitto": won, "aika": _time, "siivut": eaten, "ennatys": record, "luovutti": quit}
	if won:
		Sfx.palaute("voitto")
		_story = "Koko pitsa %s:ssa! Pitsa talon piikkiin ja kuva seinälle." % _mmss(_time)
		if record:
			_story += " UUSI ENNÄTYS (%s oli %s)." % [best_name, _mmss(best)]
		_cook_say(COOK_LINES.voitto.pick_random())
		_cook.play("Idle", 0.2)
		Riemu.juhli(self, [_me], 3, 3.4, false)
		Riemu.juhli(self, [_cook], 3 if record else 2, 3.4)
	else:
		Sfx.palaute("havio")
		_story = ("Luovutit. " if quit else "Aika loppui. ") + "Söit %.1f siivua kahdeksasta. Pitsa maksaa." % eaten
		_cook_say(COOK_LINES.havio.pick_random())
	if quit:
		_phase = "valmis"
		_close()


func _close() -> void:
	if _prev_cam != null and is_instance_valid(_prev_cam):
		_prev_cam.current = true
	finished.emit(_result)
	queue_free()


static func _mmss(s: float) -> String:
	return "%d.%02d" % [floori(s / 60.0), floori(fmod(s, 60.0))]


func _cook_say(text: String) -> void:
	_bubble = "Kokki: " + text
	_bubble_t = 3.6
	Ilmeet.repliikki(_cook, text)


# --- Käyttöliittymä ------------------------------------------------------------------------------------------------

func _update_keys() -> void:
	match _phase:
		"haaste":
			_keys.set_text("%s haukkaa   %s kulaus kokista (%d)   %s luovuta" % [Settings.cap("interact"), Settings.cap("jump"),
				_sips, Settings.cap("mount")])
		"loppu":
			_keys.set_text("%s jatka" % Settings.cap("interact"))
		_:
			_keys.set_text("%s luovuta" % Settings.cap("mount"))


func _draw_ui() -> void:
	var vs := _ui.size
	var font := ThemeDB.fallback_font
	var left := maxf(0.0, AIKA - _time)
	var top := "PITSAHAASTE   aikaa %s   syöty %.1f / %d siivua   ennätys %s (%s)" % [_mmss(left) if _phase != "alku" else
		"valmiina...", float(_bites) / 3.0, SLICES, _mmss(best), best_name]
	_box(Rect2(vs.x / 2.0 - 400, 14, 800, 40), Color(0, 0, 0, 0.55))
	_ui.draw_string(font, Vector2(vs.x / 2.0 - 390, 42), top, HORIZONTAL_ALIGNMENT_CENTER, 780, 20, Color.WHITE)
	if _story != "":
		var r := Rect2(vs.x / 2.0 - 400, 62, 800, 60)
		_box(r, Color(0.05, 0.04, 0.03, 0.8))
		_ui.draw_multiline_string(font, r.position + Vector2(16, 25), _story, HORIZONTAL_ALIGNMENT_LEFT, r.size.x - 32, 18, 2,
			Color(1.0, 0.92, 0.75))
	if _phase == "alku":
		_ui.draw_string(font, Vector2(0, vs.y * 0.45), str(maxi(1, 3 - floori(_t))), HORIZONTAL_ALIGNMENT_CENTER, vs.x, 96,
			Color(1, 0.95, 0.8))
	if _bubble != "" and is_instance_valid(_cook):
		# Kupla kokin pään viereen (korkea hattu jää näkyviin), nuoli suun korkeudelle posken viereen. Vasemmalle, jos oikealla ei ole tilaa.
		var head := _cook.to_global(_cook.bone_position("Head"))
		var suu := _cam.unproject_position(head + Vector3(0, 0.03, 0))
		var pr := maxf(24.0, absf(_cam.unproject_position(head + _cam.global_basis.x * 0.13 + Vector3(0, 0.03, 0)).x - suu.x))
		var tw := font.get_string_size(_bubble, HORIZONTAL_ALIGNMENT_LEFT, -1, 18).x
		var w := minf(tw + 28.0, 380.0)
		var lines := 1 if tw + 28.0 <= 380.0 else clampi(ceili(tw * 1.08 / (w - 28.0)), 2, 3)
		var bh := font.get_height(18) * lines + 16.0
		var puoli := 1.0 if suu.x + pr + 34.0 + w < vs.x - 10.0 else -1.0
		var hp := Vector2(suu.x + puoli * pr, clampf(suu.y, 150.0, vs.y - 220.0))  # pää voi rajautua ruudun yli: nuoli jää reunaan
		var br := Rect2(hp.x + 34.0 if puoli > 0.0 else hp.x - 34.0 - w, clampf(hp.y - bh * 0.6, 130.0, vs.y - bh - 200.0), w, bh)
		MG.bubble(_ui, br, hp, "", 18)
		_ui.draw_multiline_string(font, br.position + Vector2(14, 26), _bubble, HORIZONTAL_ALIGNMENT_LEFT, w - 28.0, 18, 3,
			Color(0.1, 0.08, 0.06))
	# Suumittari: vihreä = tilaa haukulle, punainen = juusto valuu.
	var mr := Rect2(vs.x / 2.0 - 220, vs.y - 104, 440, 24)
	_box(mr.grow(6), Color(0, 0, 0, 0.6))
	var safe := (1.0 - HAUKKU) * mr.size.x
	_ui.draw_rect(Rect2(mr.position, Vector2(safe, mr.size.y)), Color(0.2, 0.55, 0.25, 0.55))
	_ui.draw_rect(Rect2(mr.position + Vector2(safe, 0), Vector2(mr.size.x - safe, mr.size.y)), Color(0.7, 0.15, 0.12, 0.55))
	_ui.draw_rect(Rect2(mr.position, Vector2(clampf(_mouth, 0.0, 1.0) * mr.size.x, mr.size.y)), Color(1.0, 0.93, 0.7))
	_ui.draw_rect(mr, Color(1, 1, 1, 0.6), false, 2.0)
	var label := "SUU TÄYNNÄ" if _mouth > 1.0 - HAUKKU else "SUU: tilaa haukulle"
	if _cough > 0.0:
		label = "YSKIT JUUSTOA..."
	_box(Rect2(mr.position + Vector2(mr.size.x / 2.0 - 110, -32), Vector2(220, 22)), Color(0, 0, 0, 0.7))
	_ui.draw_string(font, mr.position + Vector2(0, -15), label, HORIZONTAL_ALIGNMENT_CENTER, mr.size.x, 16, Color.WHITE)
	# Mahamittari pystyssä oikealla: täysi maha hidastaa nielemistä.
	var hr := Rect2(vs.x / 2.0 + 250, vs.y - 190, 26, 110)
	_box(hr.grow(5), Color(0, 0, 0, 0.6))
	var fill := clampf(_maha, 0.0, 1.0) * hr.size.y
	_ui.draw_rect(Rect2(hr.position + Vector2(0, hr.size.y - fill), Vector2(hr.size.x, fill)),
		Color(0.95, 0.7, 0.3).lerp(Color(0.85, 0.25, 0.15), clampf((_maha - 0.5) * 2.0, 0.0, 1.0)))
	_ui.draw_rect(hr, Color(1, 1, 1, 0.6), false, 2.0)
	_ui.draw_string(font, hr.position + Vector2(-20, -10), "MAHA", HORIZONTAL_ALIGNMENT_CENTER, 66, 14, Color.WHITE)


func _box(r: Rect2, col: Color) -> void:
	_ui.draw_rect(r, col)
	_ui.draw_rect(r, Color(1, 1, 1, 0.25), false, 1.0)


# --- Testi (tools/testit/pitsa.gd) ---------------------------------------------------------------------------------

## Lähikuva pitsasta ja pelaajan kasvoista.
func test_closeup() -> void:
	var pc := Vector3(PIZZA_C.x, TABLE_TOP, PIZZA_C.z)
	var eye := pc + Vector3(0.05, 0.5, 0.45)
	_cam_base = Transform3D(Basis.looking_at(pc + Vector3(0, 0.12, -0.2) - eye, Vector3.UP), eye)
	_cam.transform = _cam_base


func test_target() -> Array:
	return [room.to_global(Vector3(PIZZA_C.x, TABLE_TOP, PIZZA_C.z)), PIZZA_R]
