extends Node3D
## Katuvalojen valo illalla ja yöllä (V-569). Pylväät rakentaa kartta (vaala.gd _build_lamps, vaala_raitti.gd rakenna_lyhdyt,
## kajaani.gd _build_furniture); tämä solmu lisää niihin hehkuvan lasin ja maahan osuvan valokeilan. Hehku on jokaisessa
## valaisimessa (yksi MultiMesh), mutta oikeita valoja on vain VALOJA kpl: ne siirretään aina kameran lähimpiin valaisimiin.
## main.gd _day_rhythm kytkee valot auringon korkeuden mukaan (ryhmä RYHMA, kutsu `aseta`).

const B := preload("res://scripts/build.gd")
const RYHMA := "katuvalot"
const VALOJA := 6
const VALI := 0.3  # s, valojen uudelleensijoitus
const SYTTYY := 9.0  # aste: valot palavat, kun aurinko on tätä alempana (n. klo 21.50–5.10)
const VARI := Color(1.0, 0.72, 0.38)  # suurpainenatrium
const TEHO := 6.0
const HIMMENEE := 70.0  # m kamerasta: valo himmenee tästä ...
const SAMMUU := 95.0  # ... tähän, ettei siirtyvä valo välähdä

var _paat := PackedVector3Array()
var _valot: Array[SpotLight3D] = []
var _hehku: MultiMeshInstance3D
var _t := 0.0


## paat = lasin alapinnan keskipisteet v:n avaruudessa, lasi = lasin koko (x, z). Palauttaa solmun (valot sammuksissa).
static func lisaa(v: Node3D, paat: PackedVector3Array) -> Node3D:
	if paat.is_empty():
		return null
	var n: Node3D = load("res://scripts/katuvalot.gd").new()
	n.name = "Katuvalot"
	n._paat = paat
	v.add_child(n)
	return n


func _ready() -> void:
	add_to_group(RYHMA)
	visible = false
	set_process(false)
	var kupu := B.sphere(0.5, 10)
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = kupu
	mm.instance_count = _paat.size()
	for i in _paat.size():
		mm.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3(0.46, 0.1, 0.46)), _paat[i]))
	_hehku = MultiMeshInstance3D.new()
	_hehku.multimesh = mm
	_hehku.material_override = B.unshaded(Color(1.0, 0.84, 0.55))
	_hehku.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_hehku)
	for i in VALOJA:
		var s := SpotLight3D.new()
		s.light_color = VARI
		s.light_energy = 0.0
		s.spot_range = 17.0
		s.spot_angle = 62.0
		s.spot_attenuation = 0.8
		s.rotation_degrees = Vector3(-90, 0, 0)
		add_child(s)
		_valot.append(s)


## Sytyttää tai sammuttaa kaikki kartan valot.
func aseta(paalla: bool) -> void:
	if paalla == visible:
		return
	visible = paalla
	set_process(paalla)
	_t = 0.0


func _process(delta: float) -> void:
	_t -= delta
	if _t > 0.0:
		return
	_t = VALI
	var cam := get_viewport().get_camera_3d()
	if cam == null or not is_visible_in_tree():
		return
	var c := to_local(cam.global_position)
	var lahimmat: Array = []  # [etäisyys², indeksi], pienin ensin
	for i in _paat.size():
		var d := _paat[i].distance_squared_to(c)
		if d < SAMMUU * SAMMUU and (lahimmat.size() < VALOJA or d < lahimmat[-1][0]):
			lahimmat.append([d, i])
			lahimmat.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
			if lahimmat.size() > VALOJA:
				lahimmat.pop_back()
	for i in VALOJA:
		var s := _valot[i]
		s.visible = i < lahimmat.size()
		if s.visible:
			s.position = _paat[lahimmat[i][1]] + Vector3(0, -0.06, 0)
			s.light_energy = TEHO * (1.0 - smoothstep(HIMMENEE, SAMMUU, sqrt(lahimmat[i][0])))
