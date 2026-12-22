extends Node3D
## Titty Twisterin kabinetti (kajaani_baari_interior.gd): verhoilla erotettu nurkkaus baarin oikealla puolella, nojatuoli,
## tupsulamppu, kuohari ja verhoaukko. Kohtaus on kabinetti_show.gd. Paikat baarin avaruudessa (solmun origo = baarin
## origo). Sisään pääsee vain kohtauksessa: aukossa on törmäyskappale, ja katto näkyy vain kohtauksen aikana (baarin
## yläkamera näkee muuten sisään).

const B := preload("res://scripts/build.gd")
const Kalusteet := preload("res://scripts/kalusteet.gd")

const ALUE := Rect2(4.0, -4.6, 3.5, 2.6)
const SEINA_H := 2.4
const AUKKO := Vector2(4.75, 5.6)  # verhoaukon x etuseinässä (z = ALUE.end.y)
const AUKKO_H := 2.05
const TUOLI := Vector3(6.15, 0, -3.3)
const TUOLI_ETU := Vector3(-1, 0, 0)  # nojatuolin istuja katsoo kohti -X
const PISTE := Vector3(5.17, 0, -1.25)  # E-piste verhon edessä
const PUNA := Color(0.42, 0.02, 0.06)
const VALO := 0.9  # tupsulampun teho

var tuoli: Node3D
var lamppu: OmniLight3D
var vasta: OmniLight3D  # vaaleanpunainen vastavalo, vain kohtauksessa
var verho: Node3D
var varattu: Node3D
var katto: Node3D
var _varjostin: StandardMaterial3D


func rakenna() -> void:
	var a := ALUE.position
	var e := ALUE.end
	var ulko := Color(0.2, 0.02, 0.06)
	# Seinät: vasen kylki ja etuseinä aukon molemmin puolin (takaseinä ja oikea kylki ovat baarin omat seinät).
	B.wall(self, Vector2(a.x, a.y), Vector2(a.x, e.y), SEINA_H, ulko, SEINA_H, 0.1)
	B.wall(self, Vector2(a.x, e.y), Vector2(AUKKO.x, e.y), SEINA_H, ulko, SEINA_H, 0.1)
	B.wall(self, Vector2(AUKKO.y, e.y), Vector2(e.x, e.y), SEINA_H, ulko, SEINA_H, 0.1)
	var ak := (AUKKO.x + AUKKO.y) / 2.0
	B.mesh(self, B.boxm(Vector3(AUKKO.y - AUKKO.x, SEINA_H - AUKKO_H, 0.1)), Vector3(ak, (SEINA_H + AUKKO_H) / 2.0, e.y), ulko)
	var esto := StaticBody3D.new()
	esto.position = Vector3(ak, 0, e.y)
	esto.add_child(B.box_shape(Vector3(AUKKO.y - AUKKO.x, 2.0, 0.1), Vector3(0, 1.0, 0)))
	add_child(esto)
	# Samettilaskokset sisäpinnoilla.
	var s := 0.12  # väli seinän keskilinjasta
	_laskos(self, Vector2(a.x + s, a.y + 0.14), Vector2(e.x - 0.14, a.y + 0.14), 0.0, SEINA_H, Vector2(0, 1))
	_laskos(self, Vector2(e.x - 0.14, a.y + 0.14), Vector2(e.x - 0.14, e.y - s), 0.0, SEINA_H, Vector2(-1, 0))
	_laskos(self, Vector2(a.x + s, a.y + 0.14), Vector2(a.x + s, e.y - s), 0.0, SEINA_H, Vector2(1, 0))
	_laskos(self, Vector2(a.x + s, e.y - s), Vector2(AUKKO.x, e.y - s), 0.0, SEINA_H, Vector2(0, -1))
	_laskos(self, Vector2(AUKKO.y, e.y - s), Vector2(e.x - 0.14, e.y - s), 0.0, SEINA_H, Vector2(0, -1))
	_laskos(self, Vector2(AUKKO.x, e.y - s), Vector2(AUKKO.y, e.y - s), AUKKO_H, SEINA_H, Vector2(0, -1))
	# Verho aukossa: liukuu oikealle etuseinän sisäpuolelle.
	verho = Node3D.new()
	verho.position = Vector3(ak, 0, e.y - 0.02)
	add_child(verho)
	var hw := (AUKKO.y - AUKKO.x) / 2.0 + 0.03
	_laskos(verho, Vector2(-hw, 0), Vector2(hw, 0), 0.02, AUKKO_H + 0.03, Vector2(0, 1), true, 1.35)
	B.tube(self, Vector3(AUKKO.x - 0.1, AUKKO_H + 0.05, e.y + 0.07), Vector3(AUKKO.y + 0.1, AUKKO_H + 0.05, e.y + 0.07), 0.014, Color(0.8, 0.62, 0.25))
	var kyltti := B.sign_plate(self, "KABINETTI", Color(0.08, 0.02, 0.06), Color(1.0, 0.75, 0.35), 0.18, 30, Color(0.8, 0.62, 0.25))
	kyltti.position = Vector3(ak, 2.24, e.y + 0.08)
	varattu = B.sign_plate(self, "VARATTU", Color(0.97, 0.95, 0.9), Color(0.6, 0.05, 0.1), 0.14, 24)
	varattu.position = Vector3(ak, 1.45, e.y + 0.09)
	varattu.visible = false
	# Matto, tuoli, pöytä ja kuohari.
	var matto := B.mesh(self, B.cyl(1.15, 1.15, 0.008, 40), Vector3(5.75, 0.004, -3.3), Color(0.3, 0.05, 0.1))
	matto.set_meta("pehmea", true)  # matto painuu jalan alla
	var reuna := B.mesh(self, B.cyl(1.2, 1.2, 0.006, 40), Vector3(5.75, 0.003, -3.3), Color(0.62, 0.45, 0.18))
	reuna.set_meta("pehmea", true)
	tuoli = Kalusteet.nojatuoli(Color(0.45, 0.04, 0.08), Color(0.12, 0.06, 0.05), false)
	tuoli.get_node("Pitsiliina").visible = false  # mummon liina ei kuulu kabinettiin
	tuoli.position = TUOLI
	tuoli.rotation.y = atan2(TUOLI_ETU.x, TUOLI_ETU.z)
	add_child(tuoli)
	var p := Vector3(4.5, 0, -4.1)
	B.mesh(self, B.cyl(0.24, 0.24, 0.03, 24), p + Vector3(0, 0.62, 0), Color(0.12, 0.06, 0.05))
	B.mesh(self, B.cyl(0.025, 0.035, 0.6, 10), p + Vector3(0, 0.3, 0), Color(0.75, 0.58, 0.25))
	B.mesh(self, B.cyl(0.15, 0.16, 0.02, 20), p + Vector3(0, 0.01, 0), Color(0.75, 0.58, 0.25))
	_kuohari(p + Vector3(0.0, 0.635, -0.05))
	_lamppu(Vector3(5.75, 0, -3.3))
	vasta = OmniLight3D.new()
	vasta.light_color = Color(1.0, 0.35, 0.6)
	vasta.light_energy = 0.0
	vasta.omni_range = 3.2
	vasta.position = Vector3(4.6, 1.9, -2.5)
	add_child(vasta)
	katto = B.mesh(self, B.boxm(Vector3(ALUE.size.x + 0.1, 0.04, ALUE.size.y + 0.1)), Vector3(ALUE.get_center().x, SEINA_H + 0.02, ALUE.get_center().y), Color(0.1, 0.01, 0.03))
	katto.visible = false


## Laskostettu samettikangas pisteestä a pisteeseen b (xz), korkeudet y0..y1, n = näkyvän puolen suunta. molemmat = kangas
## näkyy kummaltakin puolelta (oviverho). tiheys = laskosten määrän kerroin.
func _laskos(parent: Node3D, a: Vector2, b: Vector2, y0: float, y1: float, n: Vector2, molemmat := false, tiheys := 1.0) -> MeshInstance3D:
	var l := a.distance_to(b)
	var d := (b - a) / l
	var aalto := 0.15 / tiheys
	var kpl := maxi(int(round(l / aalto)), 1)
	aalto = l / kpl
	var amp := 0.028
	var m := kpl * 8
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in m + 1:
		var x := l * i / m
		var f := sin(x / aalto * TAU)
		var df := cos(x / aalto * TAU) * TAU / aalto * amp
		var q := a + d * x + n * (f * amp)
		var nn := (n - d * df).normalized()
		for y: float in [y0, y1]:
			st.set_normal(Vector3(nn.x, 0, nn.y))
			st.add_vertex(Vector3(q.x, y, q.y))
	var oikein := Vector3(d.x, 0, d.y).cross(Vector3.UP).dot(Vector3(n.x, 0, n.y)) > 0.0
	for i in m:
		var k := i * 2
		for ix: int in ([k, k + 1, k + 2, k + 2, k + 1, k + 3] if oikein else [k, k + 2, k + 1, k + 1, k + 2, k + 3]):
			st.add_index(ix)
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	var mat := StandardMaterial3D.new()
	mat.albedo_color = PUNA
	mat.roughness = 0.85
	mat.rim_enabled = true
	mat.rim = 0.4
	mat.rim_tint = 0.8
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mi.material_override = mat
	mi.set_meta("pehmea", true)  # samettiverho väistää hahmoa
	if not molemmat:
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	return mi


## Kuohupullo jäähdyttimessä ja kaksi lasia.
func _kuohari(p: Vector3) -> void:
	B.mesh(self, B.cyl(0.085, 0.065, 0.15, 18), p + Vector3(0, 0.075, 0), Color(0.75, 0.76, 0.8))
	B.mesh(self, B.cyl(0.034, 0.036, 0.16, 14), p + Vector3(0.01, 0.17, 0), Color(0.08, 0.22, 0.1), Vector3(0, 0, -8))
	B.mesh(self, B.cyl(0.013, 0.03, 0.1, 12), p + Vector3(0.028, 0.295, 0), Color(0.85, 0.68, 0.25), Vector3(0, 0, -8))
	for sx: float in [-0.12, 0.13]:
		var g := p + Vector3(sx, 0, 0.14)
		B.mesh(self, B.cyl(0.028, 0.028, 0.004, 14), g + Vector3(0, 0.002, 0), Color(0.85, 0.88, 0.92))
		B.mesh(self, B.cyl(0.004, 0.004, 0.07, 8), g + Vector3(0, 0.037, 0), Color(0.85, 0.88, 0.92))
		B.mesh(self, B.cyl(0.024, 0.012, 0.1, 14), g + Vector3(0, 0.12, 0), Color(0.95, 0.82, 0.45))


## Kattolamppu tupsuvarjostimella (tanssijan ja istujan yläpuolella).
func _lamppu(p: Vector3) -> void:
	B.mesh(self, B.cyl(0.006, 0.006, 0.2, 6), p + Vector3(0, SEINA_H - 0.1, 0), Color(0.1, 0.08, 0.07))
	var sh := B.mesh(self, B.cyl(0.1, 0.22, 0.2, 24), p + Vector3(0, 2.12, 0), Color.WHITE)
	_varjostin = StandardMaterial3D.new()
	_varjostin.albedo_color = Color(0.75, 0.25, 0.2)
	_varjostin.emission_enabled = true
	_varjostin.emission = Color(1.0, 0.45, 0.25)
	sh.material_override = _varjostin
	for k in 18:
		var an := k * TAU / 18.0
		B.mesh(self, B.cyl(0.004, 0.009, 0.06, 6), p + Vector3(cos(an) * 0.215, 1.99, sin(an) * 0.215), Color(0.85, 0.65, 0.28))
	lamppu = OmniLight3D.new()
	lamppu.position = p + Vector3(0, 1.93, 0)
	lamppu.light_color = Color(1.0, 0.72, 0.5)
	lamppu.omni_range = 3.4
	add_child(lamppu)
	himmennys(1.0)


## Lampun teho 0..1 (varjostin himmenee mukana).
func himmennys(k: float) -> void:
	lamppu.light_energy = VALO * k
	_varjostin.emission_energy_multiplier = 0.9 * k


## Verhon avaus 0 (kiinni) .. 1 (auki).
func verho_auki(k: float) -> void:
	verho.position.x = (AUKKO.x + AUKKO.y) / 2.0 + (AUKKO.y - AUKKO.x + 0.1) * k
	verho.position.z = ALUE.end.y - 0.02 - 0.16 * minf(k * 6.0, 1.0)  # väistää etuseinän sisäpuolelle
