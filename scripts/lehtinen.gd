extends Control
## Utajärvisten lehtinen (lennokit_vaalassa.gd): vaakasuuntainen A5, joka piirretään sekä maahan putoavien paperien
## kuvaksi (tekstuuri) että luettavaksi ruudulle (nayta). Asia on oikeaa historiaa: Niskan kylä liitettiin Utajärvestä
## Säräisniemeen (nyk. Vaala) vuoden 1954 alusta; Utajärvi menetti 2 754 asukasta (33 %) ja voimaloiden verotuloja ja vastusti
## liitosta (Jussi Kärnä: Kainuun kuopus, Oulun ottopoika, Oulun yliopisto 2023, s. 9–10, lähteenä Mäkelä 2000). Lehtinen,
## sen vaatimukset ja kerho ovat keksittyjä.

const Lippu := preload("res://scripts/utajarvi_lippu.gd")
const B := preload("res://scripts/build.gd")
const KOKO := Vector2(1000, 700)
const PUNA := Color(0.72, 0.1, 0.08)
const MUSTE := Color(0.13, 0.12, 0.13)

static var _vp: SubViewport


func _init() -> void:
	size = KOKO
	mouse_filter = Control.MOUSE_FILTER_IGNORE


## Kuva 3D-papereihin (piirretään kerran; isa pitää näkymän hengissä).
static func tekstuuri(isa: Node) -> Texture2D:
	if not is_instance_valid(_vp):
		_vp = SubViewport.new()
		_vp.size = Vector2i(KOKO)
		_vp.render_target_update_mode = SubViewport.UPDATE_ONCE
		isa.add_child(_vp)
		_vp.add_child((load("res://scripts/lehtinen.gd") as GDScript).new())
	return _vp.get_texture()


## Lehtinen luettavaksi keskelle ruutua. Palauttaa kerroksen (kutsuja poistaa).
static func nayta(isa: Node) -> CanvasLayer:
	var l := CanvasLayer.new()
	l.layer = 8
	isa.add_child(l)
	var n: Control = (load("res://scripts/lehtinen.gd") as GDScript).new()
	l.add_child(n)
	var s := n.get_viewport_rect().size
	var k := minf(s.x * 0.8 / KOKO.x, s.y * 0.8 / KOKO.y)
	n.pivot_offset = KOKO / 2.0
	n.position = s / 2.0 - KOKO / 2.0 - Vector2(0, 14)
	n.scale = Vector2.ONE * k
	n.rotation = -0.025
	return l


func _rivi(f: Font, y: float, t: String, koko: int, vari: Color) -> void:
	draw_string(f, Vector2(40, y), t, HORIZONTAL_ALIGNMENT_CENTER, KOKO.x - 80.0, koko, vari)


func _draw() -> void:
	var iso := B.sys_font(PackedStringArray(["Impact", "Arial Black", "Helvetica Neue"]), 900)
	var kone := B.sys_font(PackedStringArray(["American Typewriter", "Courier New", "Liberation Mono"]), 700)
	draw_rect(Rect2(Vector2.ZERO, KOKO), Color(0.95, 0.92, 0.82))
	# Monistuskoneen jälkiä ja taitos.
	var rng := RandomNumberGenerator.new()
	rng.seed = 1954
	for i in 260:
		draw_circle(Vector2(rng.randf() * KOKO.x, rng.randf() * KOKO.y), rng.randf_range(0.5, 1.6), Color(0.3, 0.27, 0.22, 0.22))
	draw_line(Vector2(500, 0), Vector2(500, 700), Color(0.6, 0.55, 0.45, 0.35), 2.0)
	draw_rect(Rect2(14, 14, 972, 672), PUNA, false, 6.0)
	draw_rect(Rect2(14, 14, 972, 128), PUNA)
	for x: float in [112.0, 888.0]:  # utajärvisten lipun sirppi ja vasara punaisella pohjalla
		for m: PackedVector2Array in Lippu.merkki(Vector2(x, 78), 52.0):
			draw_colored_polygon(m, Lippu.KELTA)
	_rivi(iso, 116.0, "VAALALAISET!", 100, Color(0.97, 0.94, 0.85))
	_rivi(kone, 196.0, "Vuonna 1954 veitte meiltä Niskan kylän:", 38, MUSTE)
	_rivi(kone, 246.0, "2 754 ihmistä eli joka kolmannen utajärvisen,", 34, MUSTE)
	_rivi(kone, 294.0, "ja voimaloitten verot päälle.", 38, MUSTE)
	# Oulujoki ja voimalat: ne, jotka menivät siirretyn alueen mukana.
	var joki := PackedVector2Array()
	for i in 41:
		joki.append(Vector2(120 + i * 19.0, 398 + sin(i * 0.42) * 16.0))
	draw_polyline(joki, Color(0.2, 0.38, 0.6), 20.0, true)
	for q: Array in [[Vector2(600, 398), "NUOJUA"], [Vector2(770, 398), "JYLHÄMÄ"]]:
		var p: Vector2 = q[0]
		draw_rect(Rect2(p - Vector2(13, 34), Vector2(26, 68)), MUSTE)
		var s := PackedVector2Array([p + Vector2(5, -27), p + Vector2(-8, 4), p + Vector2(0, 4), p + Vector2(-5, 27), p + Vector2(9, -5), p + Vector2(1, -5)])
		draw_colored_polygon(s, Color(1.0, 0.82, 0.2))
		draw_string(kone, p + Vector2(-80, 62), q[1], HORIZONTAL_ALIGNMENT_CENTER, 160, 24, MUSTE)
	draw_string(kone, Vector2(130, 460), "UTAJÄRVI", HORIZONTAL_ALIGNMENT_LEFT, -1, 26, MUSTE)
	draw_dashed_line(Vector2(455, 345), Vector2(455, 470), PUNA, 5.0, 14.0)
	_rivi(iso, 600.0, "NISKA TAKASIN!", 124, PUNA)
	_rivi(kone, 655.0, "Utajärviset  ·  Lennokin saa pitää.", 28, MUSTE)
