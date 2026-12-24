extends "res://scripts/kota_minigame.gd"
## Tervahauta (issue #109, idea 5), FPS-minipeli metsässä mökin itäpuolella (mokki.gd TERVA_LOCAL). Neljä vaihetta:
## 1) kasaa pilkotut kannot ympyrään keskeltä ulospäin, 2) peitä kasa havuilla ja turpeella (savuaukko ylös),
## 3) sytytä ylhäältä (nappi pohjassa), 4) vahdi: hauta ei saa kuumeta eikä sammua. Savun väri ja mittari
## kertovat lämmön; turve (vasen nappi) jäähdyttää, ilmareikä (oikea nappi) kuumentaa. Roihuava kohta ja
## tukkeutunut ilmareikä ovat tähdättäviä: osuma vaikuttaa tuplasti. Sopivalla lämmöllä terva valuu kourua
## tynnyriin. Paloi tai sammui = tulos jää vajaaksi. Vahti on tiivistetty ~1 min (kolme vuorokautta, kello näkyy).
## mokki.gd:n lapsi: origo = haudan keskikohta maan tasalla, pelaaja katsoo -Z-suuntaan (+Z = pelaajan puoli),
## kouru ja tynnyri ovat +X-puolella (kameran oikealla).

const EYE := Vector3(0.25, 1.6, 3.5)
const POHJA_LIFT := 0.035  # haudan pohjan paksuus maan päällä
const WALK_RING := Vector2(2.2, 5.0)  # kävelyalue haudan keskeltä (m)
const DOME_R := 1.45  # kasan peitteen (puolipallo) vaakasäde ja korkeus
const DOME_H := 1.4
const WATCH_S := 64.0  # vahdin pituus (s), vastaa 72 tuntia
const SWEET := Vector2(0.38, 0.68)  # sopiva lämpö (terva valuu täysillä)
const OK_ZONE := Vector2(0.28, 0.78)  # vajaa valunta
const BARREL_L := 40.0
const BARREL_POS := Vector3(2.15, 0.0, -0.1)
const GUTTER_FROM := Vector3(1.3, 0.34, -0.1)
const GUTTER_TO := Vector3(1.95, 0.2, -0.1)
const SANTTU_SPOT := Vector3(-2.7, 0, 1.6)
## Kantojen kerrokset: [määrä, tyven säde, latvan säde, latvan korkeus, kulman siirto]
const RINGS := [[4, 0.34, 0.05, 1.24, 0.4], [7, 0.74, 0.16, 1.1, 0.2], [11, 1.12, 0.3, 0.9, 0.0]]
## Turpeet: [määrä, napakulma (asteina huipusta), kulman siirto]
const TURF_RINGS := [[9, 72.0, 0.0], [6, 47.0, 0.3], [3, 22.0, 0.6]]

const LINES := {
	"start": [["santtu", "Tervahauta on kärsivällisyyttä. Kannot ensin keskeltä ulospäin."], ["santtu", "Isoisä poltti näitä kolme vuorokautta putkeen. Mää kattelen."]],
	"stack": [["santtu", "Tiiviisti vaan, ei raottoja."], ["santtu", "Latvat keskelle, tyvet ulos."], ["santtu", "Hyvä pino. Ei oo huonompia nähty."]],
	"turf": [["santtu", "Turve päälle, ettei happea pääse liikaa."], ["santtu", "Savuaukko jätetään ylös. Muuten kasa tukehtuu."]],
	"lit": [["santtu", "Syttyi! Nyt sen pitää kyteä, ei roihuta."], ["santtu", "Kuuntele, kohta alkaa tihkua."]],
	"good": [["santtu", "Savu on valkoista, just sopivaa."], ["santtu", "Terva tippuu, kuulet sen."], ["santtu", "Noin sen pitää kypsyä."]],
	"hot": [["santtu", "Savu mustuu! Turvetta päälle!"], ["santtu", "Roihu puskee läpi, tuki se!"]],
	"cold": [["santtu", "Savu ohenee. Tökkää ilmareikä auki."], ["santtu", "Hiillos hiipuu, anna ilmaa!"]],
	"flare": [["santtu", "Tuolta puskee tuli läpi, lapiolla siihen!"]],
	"hole": [["santtu", "Tuo ilmareikä on tukossa, tökkää se auki!"]],
	"flare_ok": [["santtu", "Hyvä, tukit vuodon."]],
	"hole_ok": [["santtu", "Noin, ilmaa lisää."]],
	"burn": [["santtu", "Voi helkkari, se meni roihuksi! Hiiltä, ei tervaa."]],
	"out": [["santtu", "Sammui... Turhaa työtä, se on vaikeaa."]],
	"done": [["santtu", "Kaunista tervaa! Tästä riittää savusaunan seinälle."], ["santtu", "Hyvin vahdittu. Isäkin ois ylpeä."]],
	"gust": [["santtu", "Tuuli yltyy, katso lämpöä!"]],
	"idle": [["santtu", "Ei se hauta itsestään valmistu."]],
}

## Lopputulos: "ok" (vahti loppui), "paloi", "sammui", "luovutus" (lopetti kesken).
var result := ""
var litres := 0
var drunk := 0.0
## Testi voi pitää nappia pohjassa ilman hiirtä.
var sim_press := false
var phase := "stack"  # stack, turf, light, watch, end

var heat := 0.5
var tar := 0.0  # kertynyt terva (sekunteina sopivaa lämpöä, täysi = WATCH_S)
var burned_t := 0.0
var out_t := 0.0
var watch_t := 0.0

var _stumps: Array = []  # [{base: Vector3, top: Vector3, done: bool, node: Node3D, marker: MeshInstance3D, ring: int}]
var _turfs: Array = []  # [{pos: Vector3, normal: Vector3, done: bool, node: Node3D, marker: MeshInstance3D}]
var _holes: Array = []  # ilmareiät [{pos, node}]
var _dome: MeshInstance3D
var _site: Node3D  # mokki.gd:n paikan rekvisiitta (piilotetaan pelin ajaksi)
var _hand: Node3D
const OTTEET := {"soihtu_r": [5.236, Vector3(0.3, -1.0, 0.1)], "lapio_r": [0.262, Vector3(1.0, 0.6, 0.1)],
	"lapio_l": [6.021, Vector3(0.6, -0.3, 0.8)]}  # [kierto, kyynärpään suunta] (oma_kadet.gd hae)
var _varret: Array = []  # [varsi, kohta varrella, säde]: kädet näihin (_kadet)
var _otteet := {}
var _hand_kind := ""
var _swing := 0.0
var _place_cd := 0.0
var _act_cd := 0.0
var _armed := false
var _light_p := 0.0
var _smoke: CPUParticles3D
var _smoke_mat: StandardMaterial3D
var _glow: OmniLight3D
var _fire_snd: AudioStreamPlayer3D
var _flares: Array = []  # [{slot: int, node: Node3D}]
var _flare_next := 0.0
var _hole_i := -1
var _hole_mark: MeshInstance3D
var _drift := 0.0
var _drift_t := 0.0
var _stream: MeshInstance3D
var _heat_c: Control
var _night: ColorRect
var _clock_l: Label
var _end_t := -1.0
var _idle_t := 0.0
var _hot_said := 0.0
var _cold_said := 0.0
var _good_said := 0.0
var _flash: ColorRect
var _lit := false


func _init() -> void:
	eye = EYE
	lines = LINES
	watcher_spots = {"santtu": SANTTU_SPOT}
	help_text = "%s %s kävele   %s kasaa, peitä, sytytä, jäähdytä (turve)   %s ilmareikä (kuumentaa)   %s lopeta" % [
		Settings.pair("forward", "back"), Settings.pair("left", "right"), Settings.cap("interact", "Hiiri vasen"),
		Settings.cap("bell", "Hiiri oikea"), Settings.cap("mount")]


# --- Rakennus ---------------------------------------------------------------------------------------------------

func _start() -> void:
	var aim := _aim_to(Vector3(0.25, 0.55, 0.0))
	yaw_center = aim.x
	_yaw = aim.x
	_pitch = aim.y
	yaw_limit = 0.8
	pitch_min = -1.0
	pitch_max = 0.5
	watch_at = Vector3(0, 0.5, 0)
	mouse_aims = true
	# Haudan ympäri saa kävellä koko pelin ajan (kauempien kantopaikkojen ja ilmareikien luo). Esteet: kanto- ja
	# turvepino, tynnyri ja Santtu.
	walk_ring = WALK_RING
	walk_block = [[Vector3(-1.76, 0, 0.4), 0.55], [Vector3(1.7, 0, 1.5), 0.55], [BARREL_POS, 0.55], [SANTTU_SPOT, 0.55]]
	eye_height = EYE.y
	var santtu: Node3D = _watcher("santtu")
	santtu.position.y = kota.h(position.x + santtu.position.x, position.z + santtu.position.z) - position.y
	_site = kota.get("terva_props")
	if _site != null:
		_site.visible = false
	var rest: Node3D = kota.get("terva_jaannos")
	if rest != null:
		rest.visible = false
	_build_ground()
	_build_slots()
	_build_gutter()
	_build_effects()
	_set_hand("kanto")
	_fire_snd = Sfx.loop_on(self, "nuotio", -60.0)
	if _fire_snd != null:
		_fire_snd.position = Vector3(0, 0.6, 0)
	_build_game_hud()
	_say_kind("start")


func _build_ground() -> void:
	# Haudan pohja: tumma multa ja havut maaston muodon mukaan (rinteessä tasainen levy jäi osin maan alle).
	var gy := func(q: Vector2) -> float: return ground_y(q)
	var soil := ground_disc(1.85, POHJA_LIFT, gy, Color(0.2, 0.15, 0.1))
	soil.name = "Pohja"
	add_child(soil)
	var needles := ground_disc(1.45, POHJA_LIFT + 0.015, gy, Color(0.28, 0.22, 0.1))
	needles.name = "Havut"
	add_child(needles)
	# Kanto-, turve- ja lapiopino pelaajan vasemmalla (näkyvät pelin ajan, rekvisiitta piilossa).
	var rng := RandomNumberGenerator.new()
	rng.seed = 4711
	for i in 9:
		var s := _make_stump(0.62 + rng.randf_range(-0.1, 0.1), 0.09)
		add_child(s)
		s.position = Vector3(-2.0 + (i % 3) * 0.24, 0.1 + (i / 3) * 0.18, 0.4 + rng.randf_range(-0.05, 0.05))
		s.position.y += ground_y(Vector2(s.position.x, s.position.z))
		s.rotation = Vector3(PI / 2.0, 0, 0.0)
		s.rotation.y = rng.randf_range(-0.12, 0.12)
	for i in 5:
		var t := _make_turf(Vector3(0.62, 0.1, 0.42))
		add_child(t)
		t.position = Vector3(1.7 + rng.randf_range(-0.04, 0.04), 0.06 + i * 0.1 + ground_y(Vector2(1.7, 1.5)), 1.5)
		t.rotation.y = rng.randf_range(-0.15, 0.15)


## Pilkottu kanto: umpinainen sylinteri, tyvi- ja latvapinnoilla oma vaalea pää, kuori ympärillä. Mallinnettu
## pystyyn (y = pituus), origo keskellä.
## Haudan pohjan pinta tässä kehyksessä (maasto + POHJA_LIFT).
func pohja_y(q: Vector2) -> float:
	return ground_y(q) + POHJA_LIFT


## Pyöreä levy maaston muodon mukaan (gy: (x, z) -> maan korkeus kehyksessä): pinta lift metrin korkeudella maasta ja
## reuna viistää maahan. Käytössä myös mökin pihan rekvisiitassa (mokki.gd _build_terva_site).
static func ground_disc(r: float, lift: float, gy: Callable, col: Color) -> MeshInstance3D:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rings := 8
	var segs := 36
	var pt := func(ri: int, k: int) -> Vector3:
		var a := TAU * k / segs
		if ri > rings:  # viiste maahan
			var q2 := Vector2(cos(a), sin(a)) * r * 1.04
			return Vector3(q2.x, float(gy.call(q2)) - 0.04, q2.y)
		var q := Vector2(cos(a), sin(a)) * r * ri / rings
		return Vector3(q.x, float(gy.call(q)) + lift, q.y)
	st.set_normal(Vector3.UP)
	for ri in rings + 1:
		for k in segs:
			var a0: Vector3 = pt.call(ri, k)
			var a1: Vector3 = pt.call(ri, k + 1)
			var b0: Vector3 = pt.call(ri + 1, k)
			var b1: Vector3 = pt.call(ri + 1, k + 1)
			for v in [a0, a1, b1, a0, b1, b0]:
				st.add_vertex(v)
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	var m := B.mat(col).duplicate() as StandardMaterial3D
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	mi.material_override = m
	return mi


func _make_stump(length: float, radius: float) -> Node3D:
	var n := Node3D.new()
	B.mesh(n, B.cyl(radius, radius * 1.04, length, 10), Vector3.ZERO, Color(0.38, 0.27, 0.17))
	B.mesh(n, B.cyl(radius * 0.97, radius * 0.97, 0.012, 10), Vector3(0, length / 2.0 + 0.004, 0), Color(0.82, 0.68, 0.46))
	B.mesh(n, B.cyl(radius * 1.0, radius * 1.0, 0.012, 10), Vector3(0, -length / 2.0 - 0.004, 0), Color(0.72, 0.58, 0.38))
	# Halkaisun pinta: vaalea sivu ja halkeamaviiva.
	B.mesh(n, B.boxm(Vector3(radius * 0.18, length * 0.96, radius * 0.1)), Vector3(0, 0, radius * 0.97), Color(0.2, 0.14, 0.09))
	return n


func _make_turf(size: Vector3) -> Node3D:
	var n := Node3D.new()
	B.mesh(n, B.boxm(Vector3(size.x, size.y * 0.7, size.z)), Vector3(0, -size.y * 0.15, 0), Color(0.3, 0.2, 0.12))
	B.mesh(n, B.boxm(Vector3(size.x * 1.02, size.y * 0.35, size.z * 1.02)), Vector3(0, size.y * 0.25, 0), Color(0.3, 0.42, 0.16))
	for k in 5:
		B.mesh(n, B.boxm(Vector3(0.02, 0.05, 0.02)), Vector3((k - 2) * size.x * 0.2, size.y * 0.46, sin(k * 2.1) * size.z * 0.25),
			Color(0.38, 0.52, 0.2))
	return n


func _build_slots() -> void:
	for ri in RINGS.size():
		var rg: Array = RINGS[ri]
		for k in int(rg[0]):
			var a: float = TAU * k / float(rg[0]) + float(rg[4])
			var base := Vector3(cos(a) * rg[1], 0.0, sin(a) * rg[1])
			base.y = pohja_y(Vector2(base.x, base.z)) + 0.04
			var top := Vector3(cos(a) * rg[2], rg[3], sin(a) * rg[2])
			var mk := B.mesh(self, B.cyl(0.2, 0.2, 0.012, 16), base + Vector3(0, 0.012, 0), Color(1, 0.9, 0.3))
			mk.material_override = B.unshaded(Color(1, 0.9, 0.3, 0.7))
			_stumps.append({"base": base, "top": top, "done": false, "node": null, "marker": mk, "ring": ri})
	for tr in TURF_RINGS:
		for k in int(tr[0]):
			var th: float = TAU * k / float(tr[0]) + float(tr[2])
			var ph := deg_to_rad(float(tr[1]))
			var p := Vector3(DOME_R * sin(ph) * cos(th), DOME_H * cos(ph), DOME_R * sin(ph) * sin(th))
			var nrm := Vector3(sin(ph) * cos(th) / DOME_R, cos(ph) / DOME_H, sin(ph) * sin(th) / DOME_R).normalized()
			var mk2 := B.mesh(self, B.boxm(Vector3(0.5, 0.02, 0.36)), p + nrm * 0.03, Color(1, 0.9, 0.3))
			mk2.material_override = B.unshaded(Color(1, 0.9, 0.3, 0.45))
			mk2.basis = _basis_up(nrm, th)
			mk2.visible = false
			_turfs.append({"pos": p, "normal": nrm, "done": false, "node": null, "marker": mk2})
	# Ilmareiät kasan tyvellä (kolme kappaletta): kasa-aukot, joista veto kulkee.
	for k in 3:
		var th2 := TAU * k / 3.0 + 0.9
		var p2 := Vector3(DOME_R * 0.97 * cos(th2), 0.14, DOME_R * 0.97 * sin(th2))
		var hn := B.mesh(self, B.cyl(0.07, 0.07, 0.06, 10), p2, Color(0.04, 0.03, 0.03))
		hn.visible = false
		hn.basis = _basis_up(Vector3(cos(th2), 0.0, sin(th2)), th2)
		_holes.append({"pos": p2, "node": hn})
	_refresh_markers()


## Kanto asetetaan reunalta reunaan: yksi suuntavektori (latva - tyvi) määrää pituuden ja kallistuksen.
func _stump_transform(s: Dictionary) -> Transform3D:
	var d: Vector3 = s.top - s.base
	var up := d.normalized()
	var ref := Vector3.RIGHT if absf(up.dot(Vector3.RIGHT)) < 0.9 else Vector3.FORWARD
	var x := ref.cross(up).normalized()
	var z := x.cross(up).normalized()
	return Transform3D(Basis(x, up, z), (s.base + s.top) / 2.0)


## Pinnan normaalin mukainen kanta (up = normaali), kulma th vain kierron vaihteluun.
func _basis_up(up: Vector3, th: float) -> Basis:
	var n := up.normalized()
	var x := Vector3.UP.cross(n)
	if x.length() < 0.01:
		x = Vector3.RIGHT
	x = x.normalized()
	var z := x.cross(n).normalized()
	return Basis(x, n, z) * Basis(Vector3.UP, sin(th * 3.0) * 0.2)


func _build_gutter() -> void:
	# Kouru: pohjalauta ja kaksi reunaa, joka laskee kasan tyveltä tynnyriin; tynnyri on maahan kaivettu.
	var gut := Node3D.new()
	add_child(gut)
	var d := GUTTER_TO - GUTTER_FROM
	var mid := (GUTTER_FROM + GUTTER_TO) / 2.0
	gut.position = mid
	gut.rotation.y = 0.0
	gut.rotation.z = atan2(d.y, d.x)
	var len := d.length()
	var wood := Color(0.45, 0.33, 0.2)
	B.mesh(gut, B.boxm(Vector3(len, 0.03, 0.14)), Vector3.ZERO, wood)
	for sz in [-0.07, 0.07]:
		B.mesh(gut, B.boxm(Vector3(len, 0.07, 0.025)), Vector3(0, 0.04, sz), wood.darkened(0.15))
	# Telineet kourun alla.
	B.mesh(self, B.boxm(Vector3(0.06, GUTTER_TO.y, 0.06)), Vector3(GUTTER_TO.x - 0.1, GUTTER_TO.y / 2.0, GUTTER_TO.z), wood.darkened(0.25))
	# Tynnyri: vanerinen tervatynnyri vanteineen, osin maassa; sisällä musta terva.
	var barrel := Node3D.new()
	barrel.position = BARREL_POS + Vector3(0, ground_y(Vector2(BARREL_POS.x, BARREL_POS.z)), 0)
	barrel.name = "Tynnyri"
	add_child(barrel)
	B.mesh(barrel, B.cyl(0.26, 0.26, 0.5, 14), Vector3(0, 0.0, 0), Color(0.5, 0.34, 0.18))
	B.mesh(barrel, B.cyl(0.2, 0.2, 0.505, 14), Vector3(0, 0.0, 0), Color(0.5, 0.34, 0.18))
	for hy in [-0.14, 0.16]:
		B.mesh(barrel, B.cyl(0.262, 0.262, 0.03, 14), Vector3(0, hy, 0), Color(0.18, 0.18, 0.2))
	var mouth := B.mesh(barrel, B.cyl(0.22, 0.22, 0.01, 14), Vector3(0, 0.255, 0), Color(0.04, 0.03, 0.02))
	mouth.name = "TervaPinta"
	B.mesh(self, B.cyl(0.45, 0.5, 0.03, 16), barrel.position + Vector3(0, 0.02, 0), Color(0.15, 0.1, 0.07))  # kaivettu kuoppa
	_stream = B.mesh(self, B.cyl(0.012, 0.012, 1.0, 6), Vector3(GUTTER_TO.x + len * 0.0 + 0.2, 0.2, GUTTER_TO.z), Color(0.08, 0.05, 0.03))
	_stream.visible = false


func _build_effects() -> void:
	_smoke = CPUParticles3D.new()
	_smoke.position = Vector3(0, DOME_H + 0.05, 0)
	_smoke.amount = 48
	_smoke.lifetime = 3.6
	_smoke.emitting = false
	_smoke.local_coords = false
	_smoke.direction = Vector3(0.15, 1, 0)
	_smoke.spread = 14.0
	_smoke.initial_velocity_min = 0.7
	_smoke.initial_velocity_max = 1.2
	_smoke.gravity = Vector3(0.1, 0.2, 0)
	_smoke.scale_amount_min = 0.7
	_smoke.scale_amount_max = 1.5
	_smoke.scale_amount_curve = _grow_curve()
	var puff := SphereMesh.new()
	puff.radius = 0.18
	puff.height = 0.36
	_smoke_mat = B.unshaded(Color(0.95, 0.95, 0.9, 0.5))
	_smoke_mat.vertex_color_use_as_albedo = true
	puff.material = _smoke_mat
	_smoke.mesh = puff
	add_child(_smoke)
	_glow = OmniLight3D.new()
	_glow.position = Vector3(0, 1.0, 0.6)
	_glow.light_color = Color(1.0, 0.55, 0.2)
	_glow.omni_range = 6.0
	_glow.light_energy = 0.0
	add_child(_glow)


func _grow_curve() -> Curve:
	var c := Curve.new()
	c.add_point(Vector2(0, 0.3))
	c.add_point(Vector2(1, 1.6))
	return c


func _build_game_hud() -> void:
	_heat_c = Control.new()
	_heat_c.anchor_left = 1.0
	_heat_c.anchor_right = 1.0
	_heat_c.anchor_top = 0.5
	_heat_c.anchor_bottom = 0.5
	_heat_c.offset_left = -150
	_heat_c.offset_right = -20
	_heat_c.offset_top = -170
	_heat_c.offset_bottom = 170
	_heat_c.draw.connect(_draw_meters)
	_layer.add_child(_heat_c)
	_night = ColorRect.new()
	_night.color = Color(0.03, 0.05, 0.16, 0.0)
	_night.anchor_right = 1.0
	_night.anchor_bottom = 1.0
	_layer.add_child(_night)
	_layer.move_child(_night, 0)
	_flash = ColorRect.new()
	_flash.color = Color(1.0, 0.45, 0.1, 0.0)
	_flash.anchor_right = 1.0
	_flash.anchor_bottom = 1.0
	_layer.add_child(_flash)
	_clock_l = _label(24, 0.0, 130, 164)
	_clock_l.add_theme_color_override("font_color", Color(1.0, 0.9, 0.7))


## Lämpömittari (pystypalkki sopiva-alueineen) ja tynnyrin täyttö; vain käyttöliittymää.
func _draw_meters() -> void:
	var c := _heat_c
	var f := ThemeDB.fallback_font
	c.draw_rect(Rect2(0, 0, 130, 340), Color(0, 0, 0, 0.45))
	c.draw_string(f, Vector2(8, 22), "LÄMPÖ", HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color(1, 0.9, 0.7))
	var bx := 16.0
	var top := 36.0
	var hgt := 250.0
	c.draw_rect(Rect2(bx, top, 26, hgt), Color(0.12, 0.12, 0.14))
	# Kylmä alhaalla, kuuma ylhäällä: vyöhykkeet.
	var zy := func(v: float) -> float: return top + hgt * (1.0 - v)
	c.draw_rect(Rect2(bx, zy.call(1.0), 26, zy.call(OK_ZONE.y) - zy.call(1.0)), Color(0.75, 0.2, 0.1, 0.7))
	c.draw_rect(Rect2(bx, zy.call(OK_ZONE.y), 26, zy.call(SWEET.y) - zy.call(OK_ZONE.y)), Color(0.8, 0.7, 0.2, 0.7))
	c.draw_rect(Rect2(bx, zy.call(SWEET.y), 26, zy.call(SWEET.x) - zy.call(SWEET.y)), Color(0.25, 0.75, 0.3, 0.9))
	c.draw_rect(Rect2(bx, zy.call(SWEET.x), 26, zy.call(OK_ZONE.x) - zy.call(SWEET.x)), Color(0.8, 0.7, 0.2, 0.7))
	c.draw_rect(Rect2(bx, zy.call(OK_ZONE.x), 26, zy.call(0.0) - zy.call(OK_ZONE.x)), Color(0.2, 0.4, 0.75, 0.7))
	var my: float = zy.call(clampf(heat, 0.0, 1.0))
	c.draw_colored_polygon(PackedVector2Array([Vector2(bx - 8, my - 8), Vector2(bx + 2, my), Vector2(bx - 8, my + 8)]), Color(1, 1, 1))
	c.draw_rect(Rect2(bx - 2, my - 1.5, 30, 3), Color(1, 1, 1, 0.9))
	c.draw_string(f, Vector2(bx + 32, top + 14), "kuuma", HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color(1, 0.6, 0.5))
	c.draw_string(f, Vector2(bx + 32, top + hgt), "kylmä", HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color(0.6, 0.8, 1))
	# Tynnyri: täyttö litroina.
	var fill := clampf(tar / WATCH_S, 0.0, 1.0)
	c.draw_rect(Rect2(bx + 62, top + 40, 30, hgt - 40), Color(0.12, 0.12, 0.14))
	var fh := (hgt - 40.0) * fill
	c.draw_rect(Rect2(bx + 62, top + hgt - fh, 30, fh), Color(0.1, 0.06, 0.03))
	c.draw_string(f, Vector2(bx + 56, top + 30), "TERVA", HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color(1, 0.9, 0.7))
	c.draw_string(f, Vector2(8, 334), "%d / %d l" % [roundi(fill * BARREL_L), roundi(BARREL_L)], HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color(1, 0.95, 0.8))


# --- Kädessä pidettävä työkalu -----------------------------------------------------------------------------------

func _set_hand(kind: String) -> void:
	if _hand != null:
		_hand.queue_free()
	_hand_kind = kind
	_hand = Node3D.new()
	_cam.add_child(_hand)
	_varret = []
	match kind:
		"kanto":
			_hand.position = Vector3(0.3, -0.32, -0.55)
			var s := _make_stump(0.45, 0.07)
			s.rotation = Vector3(-0.5, 0.0, 0.25)
			_hand.add_child(s)
		"lapio":
			# Lapio: varsi tulee kameran oikealta alhaalta eteen, terä on varren päässä edessä (-Z = eteen).
			_hand.position = Vector3(0.0, 0.0, 0.0)
			var p0 := Vector3(0.3, -0.3, 0.1)
			var p1 := Vector3(0.03, -0.2, -0.62)
			var dir := (p1 - p0).normalized()
			var rod := Node3D.new()
			rod.position = (p0 + p1) / 2.0
			rod.basis = Basis(Quaternion(Vector3.UP, dir))
			_hand.add_child(rod)
			B.mesh(rod, B.cyl(0.018, 0.018, p0.distance_to(p1), 14), Vector3.ZERO, Color(0.72, 0.58, 0.36))
			_varret = [[rod, -0.06, 0.018], [rod, 0.2, 0.018]]
			B.mesh(rod, B.boxm(Vector3(0.05, 0.05, 0.05)), Vector3(0, -p0.distance_to(p1) / 2.0 + 0.04, 0), Color(0.5, 0.36, 0.2))  # kahva
			var blade := Node3D.new()
			blade.position = Vector3(0, p0.distance_to(p1) / 2.0 + 0.1, 0)
			rod.add_child(blade)
			B.mesh(blade, B.boxm(Vector3(0.22, 0.3, 0.014)), Vector3.ZERO, Color(0.6, 0.62, 0.66))
			B.mesh(blade, B.boxm(Vector3(0.23, 0.03, 0.02)), Vector3(0, 0.12, 0), Color(0.82, 0.84, 0.88))
		"soihtu":
			_hand.position = Vector3(0.3, -0.3, -0.55)
			var st := B.mesh(_hand, B.cyl(0.02, 0.02, 0.6, 14), Vector3(0, 0.1, 0), Color(0.5, 0.36, 0.2))
			st.rotation_degrees = Vector3(20, 0, -8)
			_varret = [[st, -0.12, 0.02]]
			B.mesh(st, B.cyl(0.034, 0.028, 0.09, 12), Vector3(0, 0.27, 0), Color(0.16, 0.1, 0.06))  # tervattu tuohi- ja riepukäärö päässä
			var flame := B.mesh(_hand, B.cyl(0.0, 0.055, 0.22, 10), st.transform * Vector3(0, 0.31, 0) + Vector3(0, 0.1, 0), Color(1.0, 0.6, 0.15))
			flame.material_override = B.unshaded(Color(1.0, 0.6, 0.15, 0.85))
			flame.name = "Liekki"


## Kädet lapion ja soihdun varressa (oikea lähempänä, vasen lapion varren keskellä). Ote lasketaan kerran työkalua kohden.
func _kadet() -> void:
	if _varret.is_empty():
		if _omat != null:
			_omat.paivita(0.0, {})
		return
	if _omat == null:
		_omat = OmaKadet.new(self)
	var t := {}
	for i in _varret.size():
		var lr := "_r" if i == 0 else "_l"
		var v: Node3D = _varret[i][0]
		var x: Transform3D = _cam.transform * _hand.transform * v.transform
		var avain := "%s%s" % [_hand_kind, lr]
		if not _otteet.has(avain):
			_otteet[avain] = _omat.ote(lr, _varret[i][2], Vector3(0, _varret[i][1], 0), OTTEET[avain][0], OTTEET[avain][1])
		t[lr] = [_otteet[avain], x]
	_omat.paivita(0.15, t)


func _animate_hand(delta: float) -> void:
	if _hand == null:
		return
	_swing = maxf(0.0, _swing - delta * 3.5)
	var s := sin(_swing * PI)
	var rest := Vector3(0.3, -0.32, -0.55)
	match _hand_kind:
		"lapio":
			rest = Vector3.ZERO
		"soihtu":
			rest = Vector3(0.3, -0.3, -0.55)
	_hand.position = rest + Vector3(-0.1, 0.12, -0.22) * s + Vector3(0.006 * sin(_t * 1.7), 0.005 * sin(_t * 2.3), 0)
	_hand.rotation.x = -0.9 * s
	var fl := _hand.get_node_or_null("Liekki")
	if fl != null:
		fl.scale = Vector3(1.0 + 0.2 * sin(_t * 17.0), 1.0 + 0.3 * sin(_t * 13.0 + 1.0), 1.0 + 0.2 * sin(_t * 15.0))


# --- Tähtäys --------------------------------------------------------------------------------------------------------

## Tähtäinsäteen etäisyys pisteestä p (m), INF jos piste on kameran takana.
func _ray_dist(p: Vector3) -> float:
	var o := _cam.transform.origin
	var d := -_cam.transform.basis.z
	var v := p - o
	if v.dot(d) < 0.0:
		return INF
	return (v - d * v.dot(d)).length()


func _pressed() -> bool:
	if not Input.is_action_pressed("interact") and not Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
		_armed = true  # aloittava E pitää päästää ennen kuin E toimii
	var real := (Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT) or (_armed and Input.is_action_pressed("interact"))) \
		and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED
	return real or sim_press


func _slot_at(slots: Array, ring_ok: Callable) -> int:
	var best := -1
	var bd := 0.45 + drunk * 0.3
	for i in slots.size():
		var s: Dictionary = slots[i]
		if s.done or not ring_ok.call(s):
			continue
		var p: Vector3 = s.base if s.has("base") else s.pos
		var dd := _ray_dist(p + Vector3(0, 0.35 if s.has("base") else 0.0, 0))
		if dd < bd:
			bd = dd
			best = i
	return best


func _cur_ring() -> int:
	for s in _stumps:
		if not s.done:
			return s.ring
	return -1


func _refresh_markers() -> void:
	var cr := _cur_ring()
	for s in _stumps:
		s.marker.visible = phase == "stack" and not s.done and s.ring == cr
	for t in _turfs:
		t.marker.visible = phase == "turf" and not t.done


# --- Vaiheet --------------------------------------------------------------------------------------------------------

func _tick(delta: float) -> void:
	_idle_t += delta
	_place_cd = maxf(0.0, _place_cd - delta)
	_act_cd = maxf(0.0, _act_cd - delta)
	_flash.color.a = maxf(0.0, _flash.color.a - delta * 1.2)
	_animate_hand(delta)
	_kadet()
	# Käsien huojunta (humala) ja väsynyt tähtäin.
	_yaw += sin(_t * 1.3) * drunk * 0.0025
	_pitch += cos(_t * 1.1) * drunk * 0.002
	match phase:
		"stack":
			_tick_stack()
		"turf":
			_tick_turf()
		"light":
			_tick_light(delta)
		"watch":
			_tick_watch(delta)
		"end":
			_tick_end(delta)
	_update_texts()
	_heat_c.visible = phase == "watch" or phase == "end"
	_heat_c.queue_redraw()
	if _idle_t > 14.0 and phase != "end":
		_idle_t = 0.0
		_say_kind("idle")


func _tick_stack() -> void:
	if not _pressed() or _place_cd > 0.0:
		return
	var cr := _cur_ring()
	var i := _slot_at(_stumps, func(s: Dictionary) -> bool: return s.ring == cr)
	if i < 0:
		return
	_idle_t = 0.0
	_place_cd = 0.22
	_swing = 1.0
	var s: Dictionary = _stumps[i]
	s.done = true
	s.marker.visible = false
	var n := _make_stump(s.top.distance_to(s.base), 0.075 + 0.012 * s.ring)
	add_child(n)
	n.transform = _stump_transform(s)
	s.node = n
	# Pudotus: kanto tulee ylhäältä ja läsähtää paikalleen.
	var end_t := n.transform
	n.position += Vector3(0, 0.5, 0.3)
	var tw := n.create_tween()
	tw.tween_property(n, "transform", end_t, 0.14).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	Sfx.play("rattle_hard", -8.0, randf_range(0.5, 0.7))
	_puff(s.base + Vector3(0, 0.1, 0), Color(0.5, 0.4, 0.28, 0.5), 6)
	_shake = 0.25
	var left := _stumps.filter(func(x: Dictionary) -> bool: return not x.done).size()
	if left == _stumps.size() / 2:
		_say_kind("stack")
	if left == 0:
		_next_phase("turf")
	else:
		_refresh_markers()


func _tick_turf() -> void:
	if not _pressed() or _place_cd > 0.0:
		return
	var i := _slot_at(_turfs, func(_s: Dictionary) -> bool: return true)
	if i < 0:
		return
	_idle_t = 0.0
	_place_cd = 0.2
	_swing = 1.0
	var t: Dictionary = _turfs[i]
	t.done = true
	t.marker.visible = false
	var n := _make_turf(Vector3(0.62, 0.1, 0.44))
	add_child(n)
	n.position = t.pos
	n.basis = t.marker.basis
	t.node = n
	var sc := n.scale
	n.scale = sc * 1.4
	var tw := n.create_tween()
	tw.tween_property(n, "scale", sc, 0.12).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	Sfx.play("cloth", -4.0, randf_range(0.55, 0.75))
	_puff(t.pos, Color(0.35, 0.28, 0.18, 0.5), 4)
	_shake = 0.15
	if _turfs.filter(func(x: Dictionary) -> bool: return not x.done).is_empty():
		_next_phase("light")


func _tick_light(delta: float) -> void:
	var on := _pressed()
	var top := Vector3(0, DOME_H, 0)
	var aimed := _ray_dist(top) < 0.5 + drunk * 0.3
	if on and aimed:
		_light_p += delta / 1.6
		_swing = 0.55
		if randf() < 0.2:
			_puff(top, Color(0.9, 0.7, 0.3, 0.5), 2)
		if _light_p >= 1.0:
			_ignite()
	else:
		_light_p = maxf(0.0, _light_p - delta * 0.6)


func _ignite() -> void:
	_lit = true
	_next_phase("watch")
	heat = 0.5
	_smoke.emitting = true
	_flash.color = Color(1.0, 0.7, 0.2, 0.5)
	Sfx.play("whoosh", -3.0, 0.8)
	_say_kind("lit")


func _next_phase(p: String) -> void:
	phase = p
	_idle_t = 0.0
	match p:
		"turf":
			_build_dome()
			_set_hand("lapio")
			_say_kind("turf")
			Sfx.nappi("poiminta")
		"light":
			_set_hand("soihtu")
			Sfx.nappi("poiminta")
		"watch":
			_set_hand("lapio")
			for h in _holes:
				h.node.visible = true
	_refresh_markers()


## Havuista ja tuohesta tehty peite (puolipallo), jonka päälle turpeet asetetaan; nousee kasvaen.
func _build_dome() -> void:
	var sm := SphereMesh.new()
	sm.radius = 1.0
	sm.height = 1.0
	sm.is_hemisphere = true
	sm.radial_segments = 28
	sm.rings = 12
	_dome = MeshInstance3D.new()
	_dome.mesh = sm
	_dome.material_override = B.mat(Color(0.3, 0.25, 0.11))
	_dome.scale = Vector3(DOME_R, DOME_H, DOME_R)
	_dome.position = Vector3(0, 0.04, 0)
	add_child(_dome)
	var tw := _dome.create_tween()
	_dome.scale = Vector3(DOME_R, 0.05, DOME_R)
	tw.tween_property(_dome, "scale", Vector3(DOME_R, DOME_H, DOME_R), 0.6).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


# --- Vahti --------------------------------------------------------------------------------------------------------------

func _tick_watch(delta: float) -> void:
	watch_t += delta
	_hot_said -= delta
	_cold_said -= delta
	_good_said -= delta
	# Lämmön ajelehtiminen: hidas satunnainen vire ja tuulenpuuskat.
	_drift_t -= delta
	if _drift_t <= 0.0:
		_drift_t = randf_range(2.0, 4.5)
		_drift = randf_range(-0.07, 0.085)
	heat += (_drift * 0.5 + 0.17 * _gust_env()) * delta
	# Toimet: vasen nappi = turve (jäähdyttää), oikea = ilmareikä (kuumentaa): _action ja _alt_action.
	heat = clampf(heat, 0.0, 1.0)
	# Terva valuu sopivalla lämmöllä.
	var rate := 0.0
	if heat >= SWEET.x and heat <= SWEET.y:
		rate = 1.0
	elif heat >= OK_ZONE.x and heat <= OK_ZONE.y:
		rate = 0.35
	tar = minf(WATCH_S, tar + rate * delta)
	_update_watch_visuals(delta, rate)
	if rate >= 1.0 and _good_said <= 0.0 and randf() < delta * 0.4:
		_good_said = 14.0
		_say_kind("good")
	# Vuodot ja tukkeutuneet reiät.
	_flare_next -= delta
	if heat > 0.74 and _flares.is_empty() and _flare_next <= 0.0:
		_add_flare()
	if heat < 0.3 and _hole_i < 0 and _flare_next <= 0.0:
		_hole_i = randi() % _holes.size()
		_flare_next = 3.0
		_say_kind("hole")
	if heat > 0.5 and _hole_i >= 0:
		_hole_i = -1
	# Tulos: palaa tai sammuu.
	if heat >= 0.96:
		burned_t += delta
		if burned_t > 2.2:
			_finish("paloi")
			return
	else:
		burned_t = maxf(0.0, burned_t - delta)
	if heat <= 0.05:
		out_t += delta
		if out_t > 3.0:
			_finish("sammui")
			return
	else:
		out_t = maxf(0.0, out_t - delta)
	if watch_t >= WATCH_S:
		_finish("ok")


func _use_turf() -> void:
	_act_cd = 0.5
	_swing = 1.0
	var amt := 0.13
	var hit := _flares.filter(func(f: Dictionary) -> bool: return _ray_dist(_turfs[f.slot].pos) < 0.5)
	if not hit.is_empty():
		amt = 0.3
		for f in hit:
			f.node.queue_free()
			_flares.erase(f)
		_say_kind("flare_ok")
		Sfx.palaute("onnistuminen")
	elif _ray_dist(Vector3(0, 0.7, 0)) > 1.4:
		return
	heat -= amt
	Sfx.play("cloth", -4.0, 0.6)
	_puff(Vector3(0, 0.9, 0), Color(0.4, 0.32, 0.2, 0.5), 4)
	_shake = 0.2


func _use_poke() -> void:
	_act_cd = 0.5
	_swing = 1.0
	var amt := 0.13
	if _hole_i >= 0 and _ray_dist(_holes[_hole_i].pos) < 0.5:
		amt = 0.26
		_hole_i = -1
		_say_kind("hole_ok")
		Sfx.palaute("onnistuminen")
	elif _ray_dist(Vector3(0, 0.5, 0)) > 1.6:
		return
	heat += amt
	Sfx.play("rattle", -4.0, 0.6)
	_puff(Vector3(0, 0.3, 0.9), Color(0.7, 0.7, 0.7, 0.4), 4)
	_shake = 0.2


func _alt_action() -> void:
	if phase == "watch" and _act_cd <= 0.0:
		_use_poke()


func _action() -> void:
	if phase == "watch" and _act_cd <= 0.0:
		_use_turf()


func _add_flare() -> void:
	var idx := randi() % _turfs.size()
	var p: Vector3 = _turfs[idx].pos
	var n := Node3D.new()
	var fl := B.mesh(n, B.cyl(0.0, 0.14, 0.55, 8), Vector3(0, 0.25, 0), Color(1.0, 0.5, 0.1))
	fl.material_override = B.unshaded(Color(1.0, 0.5, 0.1, 0.85))
	var core := B.mesh(n, B.cyl(0.0, 0.07, 0.35, 8), Vector3(0, 0.17, 0), Color(1.0, 0.9, 0.4))
	core.material_override = B.unshaded(Color(1.0, 0.9, 0.4, 0.9))
	n.position = p + _turfs[idx].normal * 0.08
	add_child(n)
	_flares.append({"slot": idx, "node": n})
	_flare_next = 2.5
	_say_kind("flare")
	Sfx.play("whoosh", -8.0, 0.7)


func _update_watch_visuals(delta: float, rate: float) -> void:
	# Savun väri ja määrä, hehku ja liekit lämmön mukaan: kylmä = ohut sininen, sopiva = valkoinen, kuuma = musta.
	var col: Color
	if heat < SWEET.x:
		col = Color(0.7, 0.78, 0.88, 0.25).lerp(Color(0.95, 0.94, 0.88, 0.7), clampf((heat - 0.1) / (SWEET.x - 0.1), 0.0, 1.0))
	elif heat <= SWEET.y:
		col = Color(0.95, 0.94, 0.88, 0.75)
	else:
		col = Color(0.95, 0.94, 0.88, 0.75).lerp(Color(0.1, 0.09, 0.08, 0.95), clampf((heat - SWEET.y) / 0.25, 0.0, 1.0))
	_smoke.color = col
	_smoke.initial_velocity_max = 0.8 + heat * 1.2
	_glow.light_energy = 0.5 + heat * 2.4 + 0.2 * sin(_t * 13.0)
	if _fire_snd != null:
		_fire_snd.volume_db = lerpf(-36.0, -6.0, heat)
	for f in _flares:
		f.node.scale = Vector3(1.0 + 0.2 * sin(_t * 17.0), 1.0 + 0.3 * sin(_t * 11.0), 1.0 + 0.2 * sin(_t * 14.0))
	for i in _holes.size():
		var hn: MeshInstance3D = _holes[i].node
		var mark := i == _hole_i
		hn.material_override = B.unshaded(Color(1.0, 0.55 + 0.4 * sin(_t * 8.0), 0.1)) if mark else B.mat(Color(0.04, 0.03, 0.03))
	# Terva kourussa.
	_stream.visible = rate > 0.0
	if rate > 0.0:
		var from := GUTTER_TO + Vector3(0.04, 0.0, 0.0)
		var to := BARREL_POS + Vector3(0.0, 0.25 - 0.08 * (tar / WATCH_S), 0.0)
		_stream.position = (from + to) / 2.0
		_stream.scale = Vector3(1.0, from.distance_to(to), 1.0)
		_stream.rotation.z = 0.0
		_stream.scale.x = 0.6 + 0.4 * rate + 0.2 * sin(_t * 9.0)
	if heat > SWEET.y and _hot_said <= 0.0 and heat > 0.8:
		_hot_said = 9.0
		_say_kind("hot")
	if heat < SWEET.x - 0.05 and _cold_said <= 0.0 and heat < 0.25:
		_cold_said = 9.0
		_say_kind("cold")
	# Vuorokausi: yöllä ruutu tummuu.
	var hours := 8.0 + watch_t / WATCH_S * 72.0
	var hr := fmod(hours, 24.0)
	var dark := 0.0
	if hr >= 22.0 or hr < 4.0:
		dark = 0.5
	elif hr >= 20.0:
		dark = (hr - 20.0) / 2.0 * 0.5
	elif hr < 6.0:
		dark = (6.0 - hr) / 2.0 * 0.5
	_night.color.a = lerpf(_night.color.a, dark, delta * 2.0)
	var day_i := int((hours - 8.0) / 24.0) + 1
	_clock_l.text = "Vuorokausi %d / 3 · klo %02d" % [mini(day_i, 3), int(hr)]


func _finish(res: String) -> void:
	result = res
	phase = "end"
	_end_t = 0.0
	var frac := clampf(tar / WATCH_S, 0.0, 1.0)
	litres = roundi(frac * BARREL_L * (0.5 if res == "paloi" else 1.0))
	_smoke.emitting = res == "ok"
	if res == "paloi":
		_flash.color = Color(1.0, 0.4, 0.05, 0.7)
		_shake = 1.0
		Sfx.palaute("vaara")
		_say_kind("burn")
		for k in 3:
			_add_flare()
	elif res == "sammui":
		Sfx.palaute("havio")
		_say_kind("out")
	else:
		Sfx.palaute("onnistuminen")
		_say_kind("done")
	_stream.visible = false


func _tick_end(delta: float) -> void:
	_end_t += delta
	_smoke.emitting = result != "sammui" and _end_t < 2.5
	if result == "paloi":
		_smoke.color = Color(0.1, 0.09, 0.08, 0.95)
		_glow.light_energy = 3.0 + 0.5 * sin(_t * 15.0)
	_stream.visible = false
	for f in _flares:
		f.node.scale = Vector3(1.0 + 0.2 * sin(_t * 17.0), 1.0 + 0.3 * sin(_t * 11.0), 1.0)
	if _end_t > 4.2:
		_quit()


func _update_texts() -> void:
	match phase:
		"stack":
			var done := _stumps.filter(func(s: Dictionary) -> bool: return s.done).size()
			_task.text = "Pinoa kannot ympyrään keskeltä ulospäin"
			_count.text = "Kantoja %d / %d" % [done, _stumps.size()]
		"turf":
			var tdone := _turfs.filter(func(s: Dictionary) -> bool: return s.done).size()
			_task.text = "Peitä kasa turpeella, savuaukko jää ylös"
			_count.text = "Turpeita %d / %d" % [tdone, _turfs.size()]
		"light":
			_task.text = "Sytytä hauta ylhäältä: pidä nappia pohjassa savuaukon kohdalla"
			_count.text = "Sytytys %d %%" % roundi(_light_p * 100.0)
		"watch":
			_task.text = "Vahdi hautaa: pidä lämpö vihreällä"
			_count.text = "Terva %d / %d l" % [roundi(tar / WATCH_S * BARREL_L), roundi(BARREL_L)]
		"end":
			_task.text = {"ok": "Hauta on palanut: tervaa %d litraa" % litres, "paloi": "Hauta paloi hiileksi: tervaa %d litraa" % litres,
				"sammui": "Hauta sammui: tervaa %d litraa" % litres}.get(result, "")
			_count.text = ""


# --- Apu --------------------------------------------------------------------------------------------------------------------

func _puff(pos: Vector3, col: Color, n: int) -> void:
	var p := CPUParticles3D.new()
	p.position = pos
	p.one_shot = true
	p.emitting = true
	p.amount = n
	p.lifetime = 0.9
	p.explosiveness = 1.0
	p.direction = Vector3(0, 1, 0)
	p.spread = 60.0
	p.initial_velocity_min = 0.4
	p.initial_velocity_max = 1.0
	p.gravity = Vector3(0, -0.8, 0)
	var m := SphereMesh.new()
	m.radius = 0.04
	m.height = 0.08
	m.material = B.unshaded(col)
	p.mesh = m
	add_child(p)
	_add_debris(p, 1.6)


func _can_quit() -> bool:
	return true


func _gust_comment_ok() -> bool:
	return phase == "watch"


func _cleanup() -> void:
	if _fire_snd != null:
		_fire_snd.stop()
	if _site != null:
		_site.visible = true
	if result == "":
		result = "luovutus"
		litres = 0
