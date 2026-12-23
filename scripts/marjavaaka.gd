extends Node3D
## Marjanostajan lattiavaaka (vaala.gd _build_marjaostaja): lavetti, pylväs ja kellotaulu 0–10 kg. Kaupassa pelaajan ämpäri
## nostetaan maasta lavetille ja osoitin heilahtaa kiloihin (main.gd _ostaja_osta). Ämpärissä näkyvät oikea laji ja määrä.
## Akselit: +Z = ajokaistalle (taulun etupuoli), origo lavetin keskellä maassa.

const B := preload("res://scripts/build.gd")
const Sorvi := preload("res://scripts/metsan_antimet.gd")

const TAULU := Vector3(0, 1.02, -0.24)
const TAYSI := 10.0  # kg, taulun kierros
const LAVETTI_Y := 0.102
const MAASSA := Vector3(0.05, 0.0, 0.47)  # ämpärin paikka lavetin edessä ennen punnitusta
const NOSTO := 0.55  # s, maasta lavetille
const LITROJA := 10.0  # ämpärin tilavuus
const VARIT := {"mustikka": Color(0.17, 0.19, 0.42), "puolukka": Color(0.75, 0.07, 0.1), "hilla": Color(1.0, 0.56, 0.1),
	"kantarelli": Color(0.97, 0.66, 0.12), "herkkutatti": Color(0.52, 0.32, 0.17)}
const KORKEUS := 0.25
const R_YLA := 0.145
const R_ALA := 0.112

var kilot := 0.0  # osoittimen tavoite
var naytto := 0.0  # osoittimen lukema nyt

var _osoitin: Node3D
var _ampari: Node3D
var _sisus: Node3D
var _t := -1.0  # aika punnituksen alusta, -1 = levossa


func rakenna() -> void:
	var grey := Color(0.4, 0.45, 0.42)
	B.mesh(self, B.boxm(Vector3(0.55, 0.09, 0.55)), Vector3(0, 0.045, 0), grey)
	B.mesh(self, B.boxm(Vector3(0.5, 0.012, 0.5)), Vector3(0, 0.096, 0), Color(0.25, 0.27, 0.26))
	B.mesh(self, B.boxm(Vector3(0.06, 0.85, 0.06)), Vector3(0, 0.52, -0.24), grey)
	B.mesh(self, B.cyl(0.17, 0.17, 0.08, 28), TAULU, Color(0.85, 0.2, 0.15), Vector3(90, 0, 0))
	B.mesh(self, B.cyl(0.15, 0.15, 0.085, 28), TAULU, Color(0.97, 0.96, 0.92), Vector3(90, 0, 0))
	for i in 50:  # asteikko: kilon viivat pitkinä, 200 g:n välit lyhyinä
		var a := TAU * i / 50.0
		var iso := i % 5 == 0
		var l := 0.02 if iso else 0.01
		B.mesh(self, B.boxm(Vector3(0.005 if iso else 0.0025, l, 0.002)), TAULU + Vector3(sin(a), cos(a), 0) * (0.143 - l / 2.0) + Vector3(0, 0, 0.0435),
			Color(0.1, 0.1, 0.1), Vector3(0, 0, -rad_to_deg(a)))
		if iso:
			var n := Label3D.new()
			n.text = str(i / 5)
			n.font_size = 48
			n.pixel_size = 0.0006
			n.modulate = Color(0.1, 0.1, 0.1)
			n.outline_size = 0
			n.double_sided = false
			n.position = TAULU + Vector3(sin(a), cos(a), 0) * 0.105 + Vector3(0, 0, 0.0445)
			add_child(n)
	_osoitin = Node3D.new()
	_osoitin.position = TAULU + Vector3(0, 0, 0.049)
	add_child(_osoitin)
	B.mesh(_osoitin, B.boxm(Vector3(0.007, 0.15, 0.003)), Vector3(0, 0.05, 0), Color(0.8, 0.1, 0.1))
	B.mesh(_osoitin, B.cyl(0.014, 0.014, 0.006, 14), Vector3.ZERO, Color(0.15, 0.15, 0.15), Vector3(90, 0, 0))
	_ampari = _tee_ampari()
	_ampari.visible = false
	add_child(_ampari)
	set_process(false)


static func _tee_ampari() -> Node3D:
	var n := Node3D.new()
	n.name = "Ampari"
	var st := Sorvi._aloita()
	var v := Color(0.92, 0.92, 0.89)
	Sorvi._sorvi(st, [Vector2(0, 0), Vector2(R_ALA, 0), Vector2(R_ALA + 0.002, 0.004), Vector2(R_YLA - 0.004, KORKEUS - 0.03), Vector2(R_YLA + 0.004, KORKEUS - 0.028),
		Vector2(R_YLA + 0.006, KORKEUS), Vector2(R_YLA - 0.004, KORKEUS), Vector2(R_ALA - 0.002, 0.006), Vector2(0, 0.006)], Transform3D(),
		func(_k: float, i: int) -> Color: return v.darkened(0.1) if i in [3, 4] else (v.darkened(0.16) if i >= 7 else v), 28)
	# Sanka lepää reunaa vasten etupuolella.
	var ed := Vector3.ZERO
	for k in 13:
		var a := PI * k / 12.0
		var p := Vector3(cos(a) * (R_YLA + 0.01), KORKEUS - 0.014 - sin(a) * 0.085, sin(a) * (R_YLA + 0.004))
		if k > 0:
			_lanka(st, ed, p, 0.0028, Color(0.62, 0.63, 0.64))
		ed = p
	for s: float in [-1.0, 1.0]:
		Sorvi._pallo(st, Vector3(s * (R_YLA + 0.008), KORKEUS - 0.014, 0), Vector3.ONE * 0.009, v.darkened(0.1))
	Sorvi._valmis(st, n, "Muovi")
	return n


static func _lanka(st: SurfaceTool, a: Vector3, b: Vector3, r: float, vari: Color) -> void:
	var y := (b - a).normalized()
	var x := y.cross(Vector3.UP if absf(y.y) < 0.9 else Vector3.RIGHT).normalized()
	Sorvi._sorvi(st, [Vector2(r, 0), Vector2(r, a.distance_to(b))], Transform3D(Basis(x, y, x.cross(y)), a), func(_k: float, _i: int) -> Color: return vari, 6)


## Ämpärin sisältö: pinta litrojen mukaisella korkeudella ja päällimmäiset marjat tai sienet.
func _tayta(laji: String, litrat: float) -> void:
	if _sisus != null:
		_sisus.queue_free()
	_sisus = Node3D.new()
	_ampari.add_child(_sisus)
	var u := clampf(litrat / LITROJA, 0.12, 0.96)
	var y := KORKEUS * u
	var r := lerpf(R_ALA, R_YLA, u) - 0.009
	var vari: Color = VARIT.get(laji, Color(0.5, 0.3, 0.2))
	var st := Sorvi._aloita()
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(laji)
	Sorvi._sorvi(st, [Vector2(r, -0.006), Vector2(r * 0.6, 0.002), Vector2(0, 0.006)], Transform3D(Basis(), Vector3(0, y, 0)),
		func(_k: float, _i: int) -> Color: return vari.darkened(0.45), 18)
	var marja := laji in ["mustikka", "puolukka", "hilla"]
	var n := 70 if marja else (11 if laji == "kantarelli" else 7)
	for i in n:
		var a := i * 2.39996
		var kr := (r - (0.012 if marja else 0.035)) * sqrt((i + 0.5) / n)
		var p := Vector3(cos(a) * kr, y + 0.004 + rng.randf() * 0.006, sin(a) * kr)
		if marja:
			Sorvi._pallo(st, p, Vector3.ONE * rng.randf_range(0.0085, 0.0115), vari.lightened(rng.randf_range(0.0, 0.16)), 6, 4)
		else:
			var k := Basis(Vector3.UP, rng.randf() * TAU) * Basis(Vector3.RIGHT, rng.randf_range(0.5, 1.3))
			if laji == "kantarelli":
				Sorvi.kantarelli(st, Transform3D(k.scaled(Vector3.ONE * 0.75), p - k.y * 0.03), rng)
			else:
				Sorvi.tatti(st, Transform3D(k.scaled(Vector3.ONE * 0.5), p - k.y * 0.03), false, rng)
	Sorvi._valmis(st, _sisus, "Sisus")


## Ämpäri maahan lavetin viereen odottamaan (kauppapuhe alkaa).
func ampari(laji: String, litrat: float) -> void:
	_tayta(laji, litrat)
	_ampari.visible = true
	_ampari.position = MAASSA
	kilot = 0.0
	naytto = 0.0
	_t = -1.0
	_osoitin.rotation.z = 0.0


## Punnitus: ämpäri maasta lavetille (seuraava laji on oma ämpärillisensä) ja osoitin kiloihin.
func punnitse(laji: String, litrat: float, kg: float) -> void:
	_ampari.position = MAASSA
	_tayta(laji, litrat)
	_ampari.visible = true
	kilot = kg
	_t = 0.0
	set_process(true)


func tyhjaksi() -> void:
	_ampari.visible = false
	kilot = 0.0
	naytto = 0.0
	_t = -1.0
	_osoitin.rotation.z = 0.0
	set_process(false)


func ampari_vaalla() -> bool:
	return _ampari.visible and _ampari.position.y > LAVETTI_Y - 0.005 and _ampari.position.z < 0.1


func _process(delta: float) -> void:
	_t += delta
	var lava := Vector3(0, LAVETTI_Y, 0.03)
	var u := clampf(_t / NOSTO, 0.0, 1.0)
	if u < 1.0:
		var k := smoothstep(0.0, 1.0, u)
		_ampari.position = MAASSA.lerp(lava, k) + Vector3(0, sin(k * PI) * 0.14, 0)
	if u >= 1.0:
		_ampari.position = lava
		var s := _t - NOSTO
		naytto = kilot * (1.0 - exp(-3.2 * s) * cos(10.0 * s))
		_osoitin.rotation.z = -TAU * naytto / TAYSI
		if s > 2.6:
			naytto = kilot
			_osoitin.rotation.z = -TAU * kilot / TAYSI
			set_process(false)
