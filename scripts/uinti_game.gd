extends Node3D
## Oulujoen uintikilpailu (#183) oikealla paikallaan lavan niemen rannassa: 50 m ponkkarilta myötävirtaan maalilautalle.
## Säännöt ja liike ovat uinti_malli.gd:ssä, asennot krooli.gd:ssä ja laituri ponkkari.gd:ssä. Solmu on Vaalan lapsi ja sen
## kehys on radan kehys (vaala.gd ponkkari_tf): +X uintisuuntaan, +Z joelle, y = 0 vedenpinta, rata i kohdassa -i * RATA.
##
## Ohjaus: hyppynäppäin pohjassa jännittää jalat, irrotus HEP-huudosta. Vasen ja oikea vuorotellen vetävät käsiä (tai
## toimintonäppäin / hiiri vetää aina seuraavalla kädellä), hyppynäppäin pyytää henkeä seuraavaan vetoon.
## finished(sija, aika): sija 0 = keskeytetty.

signal finished(place: int, time: float)

const MG := preload("res://scripts/mg_draw.gd")
const B := preload("res://scripts/build.gd")
const Kyltit := preload("res://scripts/kyltit.gd")
const Looks := preload("res://scripts/looks.gd")
const Cutscene := preload("res://scripts/cutscene.gd")
const Roiskeet := preload("res://scripts/roiskeet.gd")
const Riemu := preload("res://scripts/riemu.gd")
const Huutelu := preload("res://scripts/huutelu.gd")
const HintBar := preload("res://scripts/hint_bar.gd")
const Pose := preload("res://scripts/pose.gd")
const Malli := preload("res://scripts/uinti_malli.gd")
const Krooli := preload("res://scripts/krooli.gd")
const Ponkkari := preload("res://scripts/ponkkari.gd")

const RATA := Ponkkari.RATA
const NIMET := ["SÄÄ", "Jere", "Mikko"]
const INK := Color(0.07, 0.11, 0.16)
const KERMA := Color(0.97, 0.95, 0.88)
const SINI := Color(0.12, 0.3, 0.5)
const MAALI_KAM := Vector3(45.6, 1.7, 5.4)
const MAALI_KOHDE := Vector3(49.6, 0.85, -1.5)
const KANSI_M := 0.4  # maalilautan kansi vedestä
const LAUTTA_X := Malli.MATKA + 0.14  # lautan reuna, johon sormet osuvat
const PINTA := -0.075  # uimarin lantio vedenpinnasta
const NOUSU := 0.17  # uidessa hartiat ja pää ovat lantiota ylempänä (rad)
const VEDEN_KOKO := Vector2(84.0, 30.0)
const VEDEN_KESKI := Vector2(24.0, 1.0)
const HUUDOT := {
	"varas": [["", "Varaslähtö! Takasin ponkkarille!"], ["", "Elä hättäile! Uusiksi!"]],
	"hyva": [["", "Komia hyppy!"], ["", "Sehän meni ku lohi!"]],
	"maha": [["", "Auts! Mahalleen!"], ["", "Kuulu varmaan Säräisniemelle asti!"]],
	"tihea": [["", "Elä räpiköi! Pitkiä vetoja!"], ["", "Rauhassa, tahti tasaseksi!"]],
	"harva": [["", "Vejä, vejä!"], ["", "Elä nukaha sinne!"]],
	"happi": [["", "Muista hengittää!"], ["", "Henkeä välillä!"]],
	"kako": [["", "Nyt meni joki väärään kurkkuun!"], ["", "Ei sitä pitäny juua!"]],
	"karki": [["", "Sää johat! Pidä se!"], ["", "Hyvä setä!"]],
	"pera": [["", "Kiri, kiri! Ne karkaa!"], ["", "Nyt pohkeisiin löpinää!"]],
	"loppu": [["", "Kymmenen metriä! Nyt täysiä!"], ["", "Lautta näkkyy jo, vejä!"]],
	"voitto": [["", "Setä on joen kuningas!"], ["", "Ei oo totta, se voitti!"]],
	"havio": [["", "Hyvin uitu, setä!"], ["", "Ens kerralla sitte!"]],
}
const LAHETTAJA := {"paikoillanne": [["", "Paikoillanne…"]], "valmiina": [["", "Valmiina…"]], "hep": [["", "HEP!"]]}

var drunk := 0.0
var testi := false  # testi ohjaa mallia, syötettä ei lueta
var bot := false  # peli ui itse (testi, video)
var taito := 0.85

var malli: RefCounted
var _vl: Node3D
var _t := 0.0
var _loppunut := false
var _tulos_t := 0.0
var _kertyma := 0.0
var _uimarit: Array[Node3D] = []
var _mitat: Array[Dictionary] = []
var _kasi := []  # uimarin käsien vaiheet {"_l", "_r"} ja nopeus
var _potku := [0.0, 1.0, 2.0]
var _y := [0.0, 0.0, 0.0]
var _kulma := [0.0, 0.0, 0.0]  # vartalon akseli vaakatasosta (rad)
var _henki := [0.0, 0.0, 0.0]
var _alku := [Vector3.ZERO, Vector3.ZERO, Vector3.ZERO]
var _alku_kulma := [0.0, 0.0, 0.0]
var _kaantynyt := [0.0, 0.0, 0.0]  # maalissa pystyyn 0..1
var _uinti_u := [0.0, 0.0, 0.0]  # nuolesta krooliin 0..1
var _roiskunut := [false, false, false]
var _kyykky := [0.0, 0.0, 0.0]
var _vaahto := [0.0, 0.0, 0.0]
var _vesi: MeshInstance3D
var _vesi_mat: ShaderMaterial
var _vanha_vesi: Material
var _renkaat: Array[Vector4] = []
var _rengas_i := 0
var _lahettaja: Node3D
var _kello: Node3D
var _juoksija: Node3D
var _juoksu_x := -4.0
var _polku := PackedVector3Array()
var _sekuntikello: Node3D
var _huuto_v := 0
var _cam: Camera3D
var _kam := Vector3(3.9, 1.75, 4.7)
var _kohde := Vector3(-0.5, 1.5, -1.6)
var _ui: CanvasLayer
var _root: Control
var _keys: Control
var _huutelu := Huutelu.new()
var _lahto := Huutelu.new()
var _merkki := ""
var _merkki_t := 0.0
var _merkki_vari := Color.WHITE
var _tihea := 0
var _bot_v := 0.6
var _bot_pito := 0.9
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	add_to_group("esc_lopettaa")
	_vl = get_parent()
	transform = _vl.ponkkari_tf
	_rng.randomize()
	malli = Malli.new()
	malli.humala = drunk
	for ch: Node3D in _vl.yard_teens:
		ch.visible = false
	_vesi_auki()
	_rakenna_rata()
	_hahmot()
	_cam = Camera3D.new()
	_cam.fov = 45.0
	_cam.far = 3000.0
	add_child(_cam)
	_cam.make_current()
	_ui = CanvasLayer.new()
	_ui.layer = 6
	add_child(_ui)
	_root = Control.new()
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_STOP
	_root.draw.connect(_piirra)
	_ui.add_child(_root)
	_keys = HintBar.new()
	_keys.compact = true
	_keys.centered = true
	_ui.add_child(_keys)
	_huutelu.rivit = HUUDOT
	_huutelu.yla_raja = 92.0
	_lahto.rivit = LAHETTAJA
	_lahto.yla_raja = 92.0
	_lahto.huutelijat = [{"nimi": "Lähettäjä", "paikka": to_global(_suu(_lahettaja))}]
	_nayta(1.0)


func _exit_tree() -> void:
	if is_instance_valid(_vl):
		if is_instance_valid(_vl.vesi):
			_vl.vesi.material_override = _vanha_vesi
		for ch: Node3D in _vl.yard_teens:
			if is_instance_valid(ch):
				ch.visible = true


func _suu(ch: Node3D) -> Vector3:
	return ch.transform * ((ch.bone_position("Head") as Vector3) + Vector3(0, 0.08, -0.08))


# --- Rata ------------------------------------------------------------------------------------------------------------

## Joen pintaan aukko radan kohdalle ja sen tilalle läpikuultava lähivesi.
func _vesi_auki() -> void:
	_vanha_vesi = _vl.vesi.material_override
	var puoli := VEDEN_KOKO / 2.0
	_vl.vesi.material_override = B.shader_mat("res://shaders/water_aukko.gdshader", {"kehys": Projection(global_transform.affine_inverse()),
		"aukko": Vector4(VEDEN_KESKI.x, VEDEN_KESKI.y, puoli.x - 0.02, puoli.y - 0.02)})
	_vesi = MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = VEDEN_KOKO
	_vesi.mesh = pm
	_vesi_mat = B.shader_mat("res://shaders/uinti_vesi.gdshader", {"puoli": puoli, "keski": VEDEN_KESKI})
	_vesi_mat.render_priority = -1
	_vesi.material_override = _vesi_mat
	_vesi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_vesi.position = Vector3(VEDEN_KESKI.x, 0.0, VEDEN_KESKI.y)
	add_child(_vesi)
	for i in 8:
		_renkaat.append(Vector4.ZERO)


func _rakenna_rata() -> void:
	_koydet()
	_lautta()
	# Kisojen lakana ponkkarin takana: maalattu kangas kahden kepin välissä.
	var lakana := B.sign_plate(self, "PONKKARIN KISAT", Color(0.94, 0.93, 0.89), Color(0.75, 0.12, 0.1), 0.52, 90, Color(0.94, 0.93, 0.89), "tussi", {"laji": Kyltit.KANGAS, "ruuvit": 0.0})
	var lev: float = lakana.get_meta("width")
	lakana.position = Vector3(Ponkkari.TASO.position.x + 0.1, Ponkkari.KANSI + 1.35, -2.35)
	lakana.rotation.y = PI / 2.0
	for s: float in [-1.0, 1.0]:
		B.mesh(self, B.cyl(0.026, 0.032, 1.85, 8), Vector3(Ponkkari.TASO.position.x + 0.07, Ponkkari.KANSI + 0.92, -2.35 + s * (lev / 2.0 + 0.02)), Color(0.55, 0.42, 0.28))
	# Pyyhkeet, kassi ja uimalasit odottavat laiturilla.
	for k in 6:
		B.mesh(self, B.boxm(Vector3(0.66, 0.014, 0.12)), Vector3(-3.55, Ponkkari.KANSI + 0.008, -3.9 + k * 0.12), Color(0.88, 0.3, 0.26) if k % 2 == 0 else Color(0.96, 0.94, 0.89))
	B.mesh(self, B.boxm(Vector3(0.3, 0.24, 0.52)), Vector3(-3.75, Ponkkari.KANSI + 0.12, -1.0), Color(0.13, 0.25, 0.5))
	B.mesh(self, B.boxm(Vector3(0.305, 0.05, 0.525)), Vector3(-3.75, Ponkkari.KANSI + 0.13, -1.0), Color(0.93, 0.93, 0.9))
	for s: float in [-0.1, 0.1]:
		B.tube(self, Vector3(-3.75 + s, Ponkkari.KANSI + 0.33, -1.15), Vector3(-3.75 + s, Ponkkari.KANSI + 0.33, -0.85), 0.012, Color(0.1, 0.1, 0.12))


## Rataköydet: ohut nylonnaru ja verkonkohot, kymmenen metrin välein luudanvarsi ja vaneriin maalattu lukema.
func _koydet() -> void:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	var koho := CapsuleMesh.new()
	koho.radius = 0.05
	koho.height = 0.2
	koho.radial_segments = 14
	koho.rings = 4
	mm.mesh = koho
	var vali := 0.42
	var n := int((Malli.MATKA - 2.6) / vali)
	mm.instance_count = n * 4
	for i in n * 4:
		var rivi := i / n
		var k := i % n
		var x := 1.7 + k * vali
		var z := RATA * 0.5 - rivi * RATA + 0.05 * sin(x * 0.42 + rivi * 1.7)
		mm.set_instance_transform(i, Transform3D(Basis(Vector3.UP, 0.05 * cos(x * 0.42 + rivi * 1.7)) * Basis(Vector3.BACK, PI / 2.0 + 0.06 * sin(k * 1.9 + rivi)),
			Vector3(x, 0.012 + 0.008 * sin(k * 0.8 + rivi), z)))
		mm.set_instance_color(i, Color(0.95, 0.4, 0.1) if (k / 3) % 2 == 0 else Color(0.95, 0.94, 0.9))
		if k > 0:
			var x0 := x - vali
			B.tube(self, Vector3(x0, 0.012, RATA * 0.5 - rivi * RATA + 0.05 * sin(x0 * 0.42 + rivi * 1.7)), Vector3(x, 0.012, z), 0.007, Color(0.2, 0.42, 0.66)) if k % 3 == 0 else null
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.vertex_color_is_srgb = true
	m.roughness = 0.42
	mi.material_override = m
	add_child(mi)
	for k in range(1, 5):
		var p := Vector3(k * 10.0, 0, -RATA * 2.5 - 0.7)
		var pallo := B.mesh(self, B.sphere(0.2, 20), p + Vector3(0, 0.06, 0), Color(0.96, 0.42, 0.08))
		pallo.scale.y = 0.92
		B.mesh(self, B.cyl(0.05, 0.06, 0.07, 12), p + Vector3(0, 0.27, 0), Color(0.12, 0.2, 0.45))
		B.mesh(self, B.cyl(0.013, 0.013, 1.0, 8), p + Vector3(0, 0.72, 0), Color(0.8, 0.66, 0.42))
		var kyl := B.sign_plate(self, "%d m" % (k * 10), Color(0.86, 0.74, 0.54), Color(0.1, 0.09, 0.09), 0.3, 50, Color(0.68, 0.55, 0.36), "tussi", {"laji": Kyltit.PUU, "kuluma": 0.3})
		kyl.position = p + Vector3(0, 1.12, 0.02)


## Maalilautta: lankkukansi sinisten tynnyrien päällä, kuusirangat ja lakanasta maalattu MAALI.
func _lautta() -> void:
	var x0 := LAUTTA_X
	var z0 := -5.5
	var z1 := 1.5
	var kohdat: Array[Transform3D] = []
	var x := x0 + 0.075
	while x < x0 + 2.75:
		kohdat.append(Transform3D(Basis(Vector3.UP, _rng.randf_range(-0.004, 0.004)), Vector3(x, KANSI_M - 0.022, (z0 + z1) / 2.0 + _rng.randf_range(-0.03, 0.03))))
		x += 0.154
	var pohja := StaticBody3D.new()
	add_child(pohja)
	Ponkkari._lankut(pohja, Vector3(0.142, 0.044, z1 - z0), kohdat, Color(0.62, 0.53, 0.4), Vector3.BACK)
	for k in 4:
		B.mesh(self, B.boxm(Vector3(2.7, 0.1, 0.12)), Vector3(x0 + 1.38, KANSI_M - 0.095, lerpf(z0 + 0.2, z1 - 0.2, k / 3.0)), Color(0.36, 0.29, 0.21))
	var muovi := StandardMaterial3D.new()
	muovi.albedo_color = Color(0.08, 0.24, 0.55)
	muovi.roughness = 0.38
	for rivi in 2:
		for k in 5:
			var p := Vector3(x0 + 0.42 + rivi * 1.9, KANSI_M - 0.145 - 0.27, lerpf(z0 + 0.62, z1 - 0.62, k / 4.0))
			B.mesh(self, B.cyl(0.27, 0.27, 0.9, 22), p, Color.WHITE, Vector3(90, 0, 0)).material_override = muovi
			for r: float in [-0.22, 0.22, -0.43, 0.43]:
				B.mesh(self, B.cyl(0.279, 0.279, 0.035, 22), p + Vector3(0, 0, r), Color.WHITE, Vector3(90, 0, 0)).material_override = muovi
	for z: float in [z0 + 0.15, z1 - 0.15]:
		B.mesh(self, B.cyl(0.035, 0.05, 3.0, 9), Vector3(x0 + 2.45, KANSI_M + 1.4, z), Color(0.5, 0.36, 0.23))
		var tuki := B.mesh(self, B.cyl(0.03, 0.035, 1.5, 8), Vector3(x0 + 2.0, KANSI_M + 0.62, z), Color(0.5, 0.36, 0.23))
		tuki.rotation.z = -0.62
	var b := B.sign_plate(self, "M A A L I", Color(0.94, 0.93, 0.89), Color(0.78, 0.13, 0.1), 0.8, 150, Color(0.94, 0.93, 0.89), "tussi", {"laji": Kyltit.KANGAS, "ruuvit": 0.0})
	b.position = Vector3(x0 + 2.4, KANSI_M + 2.35, (z0 + z1) / 2.0)
	b.rotation.y = -PI / 2.0
	var bl: float = b.get_meta("width")
	for s: float in [-1.0, 1.0]:  # narut lakanan kulmista rankoihin
		for dy: float in [-0.32, 0.32]:
			B.tube(self, Vector3(x0 + 2.41, KANSI_M + 2.35 + dy, (z0 + z1) / 2.0 + s * (bl / 2.0 - 0.02)), Vector3(x0 + 2.44, KANSI_M + 2.4 + dy * 1.25, (z0 + z1) / 2.0 + s * ((z1 - z0) / 2.0 - 0.15)), 0.007, Color(0.85, 0.82, 0.7))
	for k in 15:  # viirinaru lakanan yllä
		var u := k / 14.0
		var p := Vector3(x0 + 2.45, KANSI_M + 2.88 - 0.2 * sin(u * PI), lerpf(z0 + 0.2, z1 - 0.2, u))
		var v := B.mesh(self, B.cyl(0.0, 0.1, 0.2, 3), p - Vector3(0, 0.1, 0), [Color(0.95, 0.95, 0.93), Color(0.1, 0.3, 0.68), Color(0.95, 0.77, 0.16)][k % 3], Vector3(180, 0, 0))
		v.scale = Vector3(0.1, 1, 1)


# --- Hahmot ----------------------------------------------------------------------------------------------------------

func _hahmot() -> void:
	for i in 3:
		var look: Dictionary = Cutscene.swim_look(Looks.player() if i == 0 else Looks.PLAYER)
		look.pants = [Color(0.75, 0.1, 0.1), Color(0.1, 0.3, 0.68), Color(0.93, 0.72, 0.12)][i]
		if i > 0:
			look.merge({"hair_color": [Color(0.85, 0.7, 0.35), Color(0.12, 0.09, 0.07)][i - 1], "hair": ["Hair_Buzzed", "Hair_SimpleParted"][i - 1],
				"height": [1.72, 1.8][i - 1], "belly": 0.0, "bulk": -0.55}, true)
			for k: String in ["tattoo", "beard", "beard_color", "stubble", "grime", "chest_hair", "body_hair"]:
				look.erase(k)
		var ch := Looks.make(self, look)
		ch.play("Idle", 0.0)
		_uimarit.append(ch)
		_mitat.append(Krooli.mitat(ch))
		_kasi.append({"_l": 0.0, "_r": 0.0, "nop": 1.0})
	var asut := [{"shirt": Color(0.12, 0.12, 0.14), "pants": Color(0.3, 0.3, 0.33), "shoes": Color(0.2, 0.2, 0.2), "shoe": "lenkkari", "hair": "Hair_SimpleParted",
			"hair_color": Color(0.12, 0.1, 0.08), "height": 1.8, "bulk": -0.7},
		{"model": "female", "shirt": Color(0.9, 0.85, 0.3), "pants": Color(0.12, 0.12, 0.15), "shoes": Color(0.15, 0.15, 0.15), "shoe": "lenkkari", "hair": "Hair_Long",
			"hair_color": Color(0.3, 0.18, 0.1), "height": 1.63, "bulk": -0.6},
		{"shirt": Color(0.75, 0.75, 0.78), "pants": Color(0.25, 0.32, 0.5), "shoes": Color(0.9, 0.9, 0.9), "hair": "Hair_Buzzed",
			"hair_color": Color(0.85, 0.75, 0.5), "height": 1.74, "bulk": -0.6, "tracksuit": {"a": Color(0.1, 0.5, 0.3), "b": Color(0.85, 0.85, 0.85)}}]
	_lahettaja = Looks.make(self, asut[0])
	Looks.add_cap(_lahettaja)
	_lahettaja.position = Vector3(-1.75, Ponkkari.KANSI, 1.3)  # laiturin kulmassa, pää ja käsi kuvassa
	_lahettaja.rotation.y = B.yaw_to(Vector3(0.8, 0, -0.6))
	_lahettaja.play("Idle", 0.0)
	_kello = Looks.make(self, asut[1])
	_kello.position = Vector3(LAUTTA_X + 1.35, KANSI_M, -3.4)
	_kello.rotation.y = B.yaw_to(Vector3(-1, 0, 0.35))
	_kello.play("Idle", 0.0)
	_tee_sekuntikello()
	_polku = _rantapolku()
	_juoksija = Looks.make(self, asut[2])
	_juoksija.play("Idle", 0.0)
	_paivita_juoksija(0.0)


func _tee_sekuntikello() -> void:
	var k := Node3D.new()
	var levy := B.cyl(0.028, 0.028, 0.014, 20)
	B.mesh(k, levy, Vector3.ZERO, Color(0.72, 0.74, 0.77), Vector3(90, 0, 0))
	B.mesh(k, B.cyl(0.023, 0.023, 0.0155, 20), Vector3.ZERO, Color(0.97, 0.97, 0.94), Vector3(90, 0, 0))
	B.mesh(k, B.boxm(Vector3(0.002, 0.018, 0.017)), Vector3(0, 0.008, 0), Color(0.8, 0.1, 0.1))
	B.mesh(k, B.cyl(0.006, 0.006, 0.014, 8), Vector3(0, 0.034, 0), Color(0.72, 0.74, 0.77))
	_sekuntikello = k
	add_child(k)


## Juoksijan reitti törmän laella: x -> paikka, joka väistää runkoja.
func _rantapolku() -> PackedVector3Array:
	var out := PackedVector3Array()
	var rungot := PackedVector2Array()
	var inv := global_transform.affine_inverse()
	for n: Node in [_vl.forest, _vl.get_node_or_null("LavanLehto")]:
		if n == null or not n.has_method("trunks_near"):
			continue
		for x: float in [0.0, 25.0, 50.0]:
			for q: Vector4 in n.trunks_near(to_global(Vector3(x, 0, -12.0)), 22.0, 0.6):
				var p := inv * Vector3(q.x, q.y, q.z)
				rungot.append(Vector2(p.x, p.z))
	var zz := -9.0
	for k in 57:
		var x := -4.0 + k
		var z := -6.0
		while z > -24.0 and _maa(x, z) < 1.25:
			z -= 0.25
		z -= 1.7
		zz = z if k == 0 else clampf(z, zz - 0.9, zz + 0.9)
		out.append(Vector3(x, 0, zz))
	for kierros in 30:
		for k in out.size():
			var p := Vector2(out[k].x, out[k].z)
			for r in rungot:
				var d := p.distance_to(r)
				if d < 1.0:
					out[k].z += (-1.0 if p.y < r.y else 1.0) * (1.0 - d) * 0.4
		for k in range(1, out.size() - 1):
			out[k].z = lerpf(out[k].z, (out[k - 1].z + out[k + 1].z) / 2.0, 0.35)
	return out


## Maanpinta pelin kehyksessä.
func _maa(x: float, z: float) -> float:
	var q := transform * Vector3(x, 0, z)
	return _vl.h(q.x, q.z) - transform.origin.y


func _polulla(x: float) -> Vector3:
	var f := clampf(x + 4.0, 0.0, _polku.size() - 1.001)
	var k := int(f)
	var p := _polku[k].lerp(_polku[k + 1], f - k)
	p.y = _maa(p.x, p.z)
	for q: Vector2 in [Vector2(0.16, 0), Vector2(-0.16, 0), Vector2(0, 0.16), Vector2(0, -0.16)]:
		p.y = maxf(p.y, _maa(p.x + q.x, p.z + q.y) - 0.012)
	return p


# --- Kulku -----------------------------------------------------------------------------------------------------------

func _lopeta() -> void:
	if _loppunut:
		return
	_loppunut = true
	var valmis: bool = malli.vaihe == "loppu"
	finished.emit(malli.jarjestys.find(0) + 1 if valmis else 0, malli.u[0].aika)
	queue_free()


func _unhandled_input(ev: InputEvent) -> void:
	if ev is InputEventKey and ev.pressed and not ev.echo and ev.keycode == KEY_ESCAPE:
		_lopeta()
		get_viewport().set_input_as_handled()


func _nappaimet() -> void:
	if Input.is_action_just_pressed("mount") and _t > 0.4:
		_lopeta()
		return
	var toiminto := Input.is_action_just_pressed("interact")
	var hyppy := Input.is_action_just_pressed("jump")
	match String(malli.u[0].vaihe):
		"lauta":
			if (hyppy or toiminto) and _t > 0.3:
				malli.jannita(true)
			elif not Input.is_action_pressed("jump") and not Input.is_action_pressed("interact"):
				malli.jannita(false)
		"liuku", "uinti":
			if hyppy:
				malli.hengita(0)
			if Input.is_action_just_pressed("left"):
				malli.veda(0, "_l")
			if Input.is_action_just_pressed("right"):
				malli.veda(0, "_r")
			if toiminto:
				malli.veda(0, "_r" if malli.u[0].puoli == "_l" else "_l")
		"maali":
			if malli.vaihe == "loppu" and _tulos_t > 1.6 and (hyppy or toiminto):
				_lopeta()


func _botti() -> void:
	var p: Dictionary = malli.u[0]
	match String(p.vaihe):
		"lauta":
			if malli.vaihe == "valmis":
				if malli.t > malli.hep - _bot_pito and p.pito < 0.0:
					malli.jannita(true)
				elif malli.t > malli.hep + 0.22 and p.pito >= 0.0:
					malli.jannita(false)
			elif p.pito >= 0.0 and malli.t > 0.22:
				malli.jannita(false)
		"liuku":
			if p.v < 2.1:
				malli.veda(0, "_l")
		"uinti":
			if p.kako <= 0.0 and p.vali >= _bot_v:
				if p.happi < 0.32 and _rng.randf() < taito + 0.1:
					malli.hengita(0)
				malli.veda(0, "_l" if p.puoli == "_r" else "_r")
				_bot_v = maxf(0.25, 0.6 + _rng.randfn(0.0, 0.16 * (1.0 - taito)))


func _process(delta: float) -> void:
	if _loppunut:
		return
	_t += delta
	if bot:
		_botti()
	elif not testi:
		_nappaimet()
		if _loppunut:
			return
	_kertyma = minf(_kertyma + delta, 0.1)
	while _kertyma >= 1.0 / 120.0:
		_kertyma -= 1.0 / 120.0
		malli.askel(1.0 / 120.0)
	_tapahtumat()
	_lahto_huudot()
	_merkki_t = maxf(0.0, _merkki_t - delta)
	if malli.vaihe == "loppu":
		_tulos_t += delta
	_huuto_paikat()
	_huutelu.askel(delta)
	_lahto.askel(delta)
	_ohjeet()
	_nayta(delta)
	_root.queue_redraw()


func _sano(t: String, c: Color, s := 0.9) -> void:
	_merkki = t
	_merkki_t = s
	_merkki_vari = c


func _tapahtumat() -> void:
	var vihrea := Color(0.6, 0.95, 0.5)
	var kelta := Color(1.0, 0.85, 0.4)
	var puna := Color(1.0, 0.55, 0.42)
	for e: Array in malli.tapahtumat:
		var i: int = e[1]
		var oma := i == 0
		var x: float = malli.u[i].x if i >= 0 else 0.0
		var z := -i * RATA
		match String(e[0]):
			"hep":
				_lahettaja_sano("hep")
				Sfx.play("alert", -7.0, 1.3)
			"varas":
				_huuto_v = 0
				_huutelu.huuda("varas", 1.0, true)
				Sfx.palaute("virhe")
				for k in 3:
					_roiskunut[k] = false
			"hyppy":
				var ch := _uimarit[i]
				var m := _mitat[i]
				_alku[i] = ch.transform * Vector3(0, m.lonkka.y + 0.06, 0)
				_alku_kulma[i] = asin(clampf((ch.basis * Vector3.UP).y, -1.0, 1.0))
				Sfx.play("whoosh", -9.0 if oma else -16.0, 0.9 + e[2] * 0.3)
				if oma:
					_sano("KOMIA HYPPY!" if e[2] > 0.8 else ("IHAN HYVÄ" if e[2] >= 0.38 else "ONNETON PONNISTUS"), vihrea if e[2] > 0.8 else (kelta if e[2] >= 0.38 else puna), 1.3)
			"veteen":
				_molskahdus(Vector3(x + 0.7, 0, z), 0.8, 34, oma)
				if oma:
					_huutelu.huuda("hyva", 0.9 if e[2] > 0.8 else 0.0)
			"maha":
				_molskahdus(Vector3(x + 0.1, 0, z), 1.7, 90, oma)
				if oma:
					_sano("MAHAPLÄTTI!", puna, 1.6)
					_huutelu.huuda("maha", 1.0, true)
					Sfx.play("isku", -6.0, 0.8)
			"pintaan":
				_rengas(Vector2(x + 0.4, z), 0.5)
				if oma and malli.u[0].vedot <= 1:
					_sano("HYVÄ LIUKU" if e[2] > 0.5 else "LIUKU JÄI KESKEN", vihrea if e[2] > 0.5 else kelta, 1.0)
			"veto":
				_veto(i, malli.u[i].puoli, e[2])
				if oma:
					_tahti_palaute(e[2])
			"lapsi":
				if oma:
					Sfx.play("roiske", -9.0, 1.3)
					_sano("TOINEN KÄSI!", puna, 0.7)
					_loiskaus(Vector3(x + 0.7, 0, z + (0.3 if malli.u[0].puoli == "_r" else -0.3)), 12, 1.8)
			"henki":
				if oma:
					Sfx.play("breath", -5.0, 1.15)
			"kako":
				_loiskaus(Vector3(x + 0.8, 0, z), 26, 1.7)
				if oma:
					Sfx.play("groan", -5.0, 1.35)
					_sano("VETTÄ KURKKUUN!", puna, 1.7)
					_huutelu.huuda("kako", 1.0, true)
			"maali":
				_loiskaus(Vector3(LAUTTA_X - 0.15, 0, z), 16, 1.6)
				Sfx.play("bike_clunk", -12.0, 0.8)
				if oma:
					_perilla(e[2])
	malli.tapahtumat.clear()


func _tahti_palaute(q: float) -> void:
	if q > 0.93:
		_tihea = maxi(0, _tihea - 1)
		if malli.u[0].hyvat % 6 == 0:
			_sano("HYVÄ TAHTI", Color(0.6, 0.95, 0.5), 0.7)
	elif q < 0.7 and malli.u[0].vedot > 1:
		_tihea += 1
		_sano("LIIAN TIHEÄ", Color(1.0, 0.85, 0.4), 0.6)
		if _tihea >= 3:
			_tihea = 0
			_huutelu.huuda("tihea", 1.0, true)
	if malli.u[0].happi < 0.25 and not malli.u[0].pyynto:
		_huutelu.huuda("happi", 1.0, true)


func _perilla(sija: int) -> void:
	Sfx.palaute("voitto" if sija == 1 else ("onnistuminen" if sija == 2 else "havio"))
	_huutelu.huuda("voitto" if sija == 1 else "havio", 1.0, true)
	Riemu.juhli(self, [_kello, _juoksija], [3, 2, 1][sija - 1], 4.5)


func _lahettaja_sano(laji: String) -> void:
	_lahto.ika = 99.0
	_lahto.huuda(laji, 1.0, true)
	_lahto.aika = 1.25 if laji != "hep" else 0.9


func _lahto_huudot() -> void:
	if malli.vaihe != "valmis":
		return
	if _huuto_v == 0 and malli.t > 0.8:
		_huuto_v = 1
		_lahettaja_sano("paikoillanne")
	elif _huuto_v == 1 and malli.t > malli.hep - 1.35:
		_huuto_v = 2
		_lahettaja_sano("valmiina")


## Kuulolla olevat ja tilanteeseen sopivat huudot uinnin aikana.
func _huuto_paikat() -> void:
	_huutelu.huutelijat = []
	if malli.matka(0) > 38.0:  # kumpi on kuvassa: poika rannalla vai tyttö lautalla
		_huutelu.huutelijat.append({"nimi": "Tyttö", "mista": "lautalta", "paikka": to_global(_suu(_kello))})
	else:
		_huutelu.huutelijat.append({"nimi": "Poika", "mista": "rannalta", "paikka": to_global(_suu(_juoksija))})
	var p: Dictionary = malli.u[0]
	if p.vaihe != "uinti":
		return
	var m: float = malli.matka(0)
	if m > 39.5 and m < 41.0:
		_huutelu.huuda("loppu")
	elif p.vali > 1.1 and p.kako <= 0.0:
		_huutelu.huuda("harva", 0.02)
	elif p.x > maxf(malli.u[1].x, malli.u[2].x) + 0.8:
		_huutelu.huuda("karki", 0.004)
	elif p.x < minf(malli.u[1].x, malli.u[2].x) - 0.8:
		_huutelu.huuda("pera", 0.006)


func _ohjeet() -> void:
	var t := ""
	match String(malli.u[0].vaihe):
		"lauta":
			t = "%s pohjaan: jännitä jalat   Päästä irti, kun kuuluu HEP!   [Esc] Lopeta" % Settings.cap("jump")
		"ilma":
			t = "[Esc] Lopeta"
		"liuku":
			t = "%s tai %s Ensimmäinen veto, kun vauhti hiipuu   [Esc] Lopeta" % [Settings.cap("left"), Settings.cap("right")]
		"uinti":
			t = "%s ja %s vuorotellen vetää   %s Henkeä   [Esc] Lopeta" % [Settings.cap("left"), Settings.cap("right"), Settings.cap("jump")]
		"maali":
			t = "%s Valmis" % Settings.cap("interact") if _tulos_t > 1.6 else ""
	_keys.set_text(t)


# --- Vesi ------------------------------------------------------------------------------------------------------------

func _rengas(p: Vector2, voima: float) -> void:
	_renkaat[_rengas_i] = Vector4(p.x, p.y, 0.0, voima)
	_rengas_i = (_rengas_i + 1) % _renkaat.size()


func _loiskaus(p: Vector3, maara: int, nopeus: float) -> void:
	var r := Roiskeet.polly3d(self, Vector3(p.x, 0.02, p.z), Color(0.9, 0.95, 0.97, 0.85), maara, nopeus, 0.045, false, -9.8, 0.65)
	r.spread = 48.0
	r.scale_amount_min = 0.35


func _molskahdus(p: Vector3, voima: float, maara: int, oma: bool) -> void:
	_rengas(Vector2(p.x, p.z), voima)
	_loiskaus(p, maara, 2.6 + voima * 1.2)
	var kruunu := Roiskeet.polly3d(self, Vector3(p.x, 0.0, p.z), Color(0.93, 0.97, 0.98, 0.5), int(12 + voima * 12), 1.7 + voima, 0.2, false, -9.0, 0.55)
	kruunu.spread = 34.0
	Sfx.play("molskahdus", (-3.0 if oma else -11.0) + voima * 1.5, 1.15 - voima * 0.15)


func _veto(i: int, puoli: String, q: float) -> void:
	var s := 1.0 if puoli == "_r" else -1.0
	var k: Dictionary = _kasi[i]
	k[puoli] = 0.001
	k.nop = clampf(1.0 + (1.0 - q) * 1.6, 1.0, 2.6)
	var p := Vector3(malli.u[i].x + 0.95, 0, -i * RATA + s * 0.2)
	_loiskaus(p, 7 if q > 0.7 else 16, 1.1 if q > 0.7 else 1.9)
	_rengas(Vector2(p.x, p.z), 0.18 if q > 0.7 else 0.4)
	Sfx.play("airo" if q > 0.7 else "airo_kova", -8.0 if i == 0 else -20.0, _rng.randf_range(0.98, 1.2))


# --- Näkymä ----------------------------------------------------------------------------------------------------------

func _nayta(delta: float) -> void:
	for i in 3:
		_uimari(i, delta)
	_paivita_juoksija(delta)
	_vakijoukko()
	var tieto := PackedVector4Array()
	for i in 3:
		var p: Dictionary = malli.u[i]
		var vedessa: bool = p.vaihe in ["liuku", "uinti"] and _y[i] > -0.25
		_vaahto[i] = lerpf(_vaahto[i], (0.35 + 0.35 * clampf(p.v / 2.0, 0.0, 1.0)) if vedessa and p.vaihe == "uinti" else 0.0, 1.0 - exp(-delta * 4.0))
		tieto.append(Vector4(p.x - 0.35, -i * RATA, p.v if vedessa else 0.0, _vaahto[i]))
	_vesi_mat.set_shader_parameter("uimari", tieto)
	var r := PackedVector4Array()
	for k in _renkaat.size():
		_renkaat[k].z += delta
		if _renkaat[k].z > 5.0:
			_renkaat[k].w = 0.0
		r.append(_renkaat[k])
	_vesi_mat.set_shader_parameter("rengas", r)
	_kamera(delta)


func _uimari(i: int, delta: float) -> void:
	var ch := _uimarit[i]
	var m := _mitat[i]
	var p: Dictionary = malli.u[i]
	var z := -i * RATA
	var kaanto := Basis(Vector3.UP, -PI / 2.0)
	var ycom: float = m.lonkka.y + 0.06
	var pehmea := 1.0 - exp(-delta * 9.0)
	_potku[i] += delta * TAU * clampf(1.0 + float(p.v) * 0.75, 1.0, 2.6)
	if p.vaihe == "lauta":
		var c: float = p.lataus if i == 0 else smoothstep(malli.hep - 1.3, malli.hep - 0.8, malli.t) * (1.0 if malli.vaihe == "valmis" else 1.0)
		_kyykky[i] = lerpf(_kyykky[i], c, 1.0 - exp(-delta * 12.0))
		var tarina := _t if i == 0 and p.pito > Malli.TARINA_S else 0.0
		Krooli.laudalla(ch, m, Vector3(-0.1, Ponkkari.PONKKARI_Y, z), atan2(Ponkkari.PONKKARI_Y - Ponkkari.KANSI - 0.2, 2.0), 0.12 + 0.88 * float(_kyykky[i]), tarina)
		_y[i] = 0.0
		_roiskunut[i] = false
		_uinti_u[i] = 0.0
		_kaantynyt[i] = 0.0
		return
	if p.vaihe == "maali":
		_maalissa(i, delta)
		return
	var paikka := Vector3(p.x, 0, z)
	var vaaka := Basis(Vector3.RIGHT, -PI / 2.0)
	if p.vaihe == "ilma":
		var u := clampf(p.t / Malli.ILMASSA, 0.0, 1.0)
		var a: Vector3 = _alku[i]
		var maha := Malli.mahalasku(p.hyppy)
		var vy: float = (-0.06 - a.y + 4.9 * Malli.ILMASSA * Malli.ILMASSA) / Malli.ILMASSA
		var s: float = p.t
		paikka = Vector3(p.x + (a.x - Malli.LAHTO_X) * (1.0 - u), a.y + vy * s - 4.9 * s * s, lerpf(a.z, z, u))
		var loppu := deg_to_rad(6.0) if maha else deg_to_rad(-lerpf(26.0, 40.0, p.hyppy))
		var huippu := deg_to_rad(16.0)
		_kulma[i] = lerpf(_alku_kulma[i], huippu, smoothstep(0.0, 0.42, u)) if u < 0.42 else lerpf(huippu, loppu, smoothstep(0.42, 1.0, u))
		_y[i] = paikka.y
		ch.basis = kaanto * vaaka * Basis(Vector3.RIGHT, _kulma[i])
		Krooli.nuoli(ch, m, _potku[i], 0.1, smoothstep(0.35, 0.9, u) if maha else 0.0)
		# Kädet heilahtavat takaa eteen ponnistuksen aikana.
		var kad := smoothstep(0.0, 0.3, u)
		if kad < 1.0:
			ch.set_override("spine_02", Vector3.RIGHT, lerpf(-0.3, 0.06, kad))
			for lr: String in ["_l", "_r"]:
				var sv := 1.0 if lr == "_r" else -1.0
				var o := Vector3(sv * absf(m.olka.x), m.olka.y, m.olka.z)
				var kulma := lerpf(-2.5, 0.0, kad)
				var suunta := Vector3(sv * lerpf(0.26, -0.1, kad), cos(kulma), sin(kulma))
				ch.set_ik("arm" + lr, "upperarm" + lr, "lowerarm" + lr, "hand" + lr, o + suunta * float(m.kasi) * 0.93, o + Vector3(sv * 0.8, 0.1, 0.4 - 0.4 * kad))
				ch.set_ik_orient("arm" + lr, Pose.palm_basis(ch, lr, suunta.normalized(), Vector3(-sv, 0, -0.6 * kad).normalized()), 0.6)
		if not _roiskunut[i] and u > 0.86 and not maha:
			_roiskunut[i] = true
			_loiskaus(Vector3(paikka.x + 1.0, 0, z), 18, 2.0)
	else:
		# Pinnan alla nuolena, kunnes vauhti hiipuu; ensimmäinen veto vie pintaan.
		var tavoite := PINTA + 0.012 * sin(_t * 1.9 + i * 2.0)
		if p.vaihe == "liuku":
			var maha := Malli.mahalasku(p.hyppy)
			var u := clampf(p.t / 1.9, 0.0, 1.0)
			tavoite = PINTA - (0.12 if maha else 0.62) * sin(PI * pow(u, 0.55))
		elif p.kako > 0.0:
			tavoite -= 0.05
		var ennen: float = _y[i]
		_y[i] = lerpf(ennen, tavoite, 1.0 - exp(-delta * (6.5 if p.vaihe == "liuku" else 4.5)))
		var nousu: float = atan2((_y[i] - ennen) / maxf(delta, 0.001), maxf(p.v, 0.6)) if delta < 0.5 else 0.0
		var kulma := clampf(nousu, -0.7, 0.45) + (NOUSU if p.vaihe == "uinti" else 0.0) + (0.35 if p.kako > 0.0 else 0.0)
		_kulma[i] = lerpf(_kulma[i], kulma, 1.0 - exp(-delta * 7.0))
		paikka.y = _y[i] + 0.035 * _henki[i]
		_uinti_u[i] = move_toward(_uinti_u[i], 1.0 if p.vaihe == "uinti" else 0.0, delta * 4.0)
		var k: Dictionary = _kasi[i]
		var kier := 0.0
		if p.vaihe == "uinti" and p.kako <= 0.0:
			for lr: String in ["_l", "_r"]:
				if k[lr] > 0.0:
					k[lr] += delta * float(k.nop) / 1.02
					if k[lr] >= 1.0:
						k[lr] = 0.0
			kier = Krooli.kierto(k._l, k._r)
			_henki[i] = lerpf(_henki[i], 1.0 if p.henki > 0.12 else 0.0, 1.0 - exp(-delta * 13.0))
		else:
			_henki[i] = lerpf(_henki[i], 0.0, pehmea)
		ch.basis = kaanto * vaaka * Basis(Vector3.RIGHT, _kulma[i]) * Basis(Vector3.UP, kier)
		if p.kako > 0.0:
			# Kakoessa kädet lyövät vettä levällään ja pää nousee.
			Krooli.nuoli(ch, m, _potku[i], 1.0, 0.75 + 0.25 * sin(_t * 13.0))
			ch.set_override("neck_01", Vector3.RIGHT, 0.62)
			if int(_t * 8.0) != int((_t - delta) * 8.0):
				_loiskaus(paikka + Vector3(0.7, 0, 0.45 if int(_t * 8.0) % 2 == 0 else -0.45), 6, 1.4)
		elif p.vaihe == "uinti":
			Krooli.uinti(ch, m, {"_l": k._l, "_r": k._r}, _potku[i], 0.75, _henki[i], 1.0 if p.puoli == "_l" else -1.0)
		else:
			Krooli.nuoli(ch, m, _potku[i], 0.25 if p.v < 2.6 else 0.05)
	ch.position = paikka - ch.basis * Vector3(0, ycom, 0)
	if p.vaihe == "uinti" and int(_potku[i] / PI) != int((_potku[i] - delta * 12.0) / PI) and _rng.randf() < 0.55:
		_loiskaus(ch.transform * Vector3(0, 0.1, 0.05), 3, 0.9)


## Lautan reunalla: vartalo kääntyy pystyyn ja kädet jäävät kannelle.
func _maalissa(i: int, delta: float) -> void:
	var ch := _uimarit[i]
	var m := _mitat[i]
	var z := -i * RATA
	_kaantynyt[i] = move_toward(_kaantynyt[i], 1.0, delta / 0.7)
	var u: float = smoothstep(0.0, 1.0, _kaantynyt[i])
	var ycom: float = m.lonkka.y + 0.06
	var pysty := -deg_to_rad(5.0)
	ch.basis = Basis(Vector3.UP, -PI / 2.0) * Basis(Vector3.RIGHT, lerpf(-PI / 2.0 + float(_kulma[i]), pysty, u))
	var pohja := _maa(LAUTTA_X - 0.5, z)
	# Seisoo joen pohjalla polvet hieman koukussa, lantio jalkojen yllä.
	var pystyssa := Vector3(LAUTTA_X - 0.47, pohja + ycom - 0.045 + 0.01 * sin(_t * 1.9 + i), z)
	ch.position = Vector3(malli.u[i].x, PINTA, z).lerp(pystyssa, u) - ch.basis * Vector3(0, ycom, 0)
	_henki[i] = 0.0
	var tuuletus := 0.0
	if i == 0 and malli.jarjestys[0] == 0:
		tuuletus = smoothstep(0.9, 1.4, _tulos_t) * (1.0 - smoothstep(4.6, 5.2, _tulos_t))
	Krooli.reunalla(ch, m, Vector3(LAUTTA_X, KANSI_M, z), pohja, _t * 5.0 + i, u, tuuletus, _t)


func _paivita_juoksija(delta: float) -> void:
	var px: float = clampf(malli.u[0].x, -3.0, 47.5)
	var kohti := px + 0.8 if malli.vaihe != "valmis" else -3.0
	var ennen := _juoksu_x
	if malli.vaihe == "valmis" or delta >= 0.9:
		_juoksu_x = -2.6
	else:
		_juoksu_x = move_toward(_juoksu_x, kohti, delta * clampf(absf(kohti - _juoksu_x) * 1.6, 0.0, 4.2))
	var v := (_juoksu_x - ennen) / maxf(delta, 0.001) if delta < 0.9 else 0.0
	var p := _polulla(_juoksu_x)
	_juoksija.position = p
	var suunta := (_polulla(_juoksu_x + 0.6) - _polulla(_juoksu_x - 0.2))
	if v > 0.5:
		_juoksija.rotation.y = lerp_angle(_juoksija.rotation.y, B.yaw_to(suunta), 1.0 - exp(-delta * 8.0))
		_juoksija.play("Jog_Fwd", 0.2, clampf(v / 2.6, 0.7, 1.5))
	else:
		_juoksija.rotation.y = lerp_angle(_juoksija.rotation.y, B.yaw_to(Vector3(0.15, 0, 1)), 1.0 - exp(-minf(delta, 0.1) * 8.0)) if delta < 0.9 else B.yaw_to(Vector3(0.15, 0, 1))
		_juoksija.play("Idle", 0.25)


## Lähettäjä nostaa käden ja pudottaa sen HEP-huudolla; tyttö lautalla pitää sekuntikelloa.
func _vakijoukko() -> void:
	var ylos := 0.0
	if malli.vaihe == "valmis":
		ylos = smoothstep(malli.hep - 1.5, malli.hep - 1.1, malli.t) * (1.0 - smoothstep(malli.hep, malli.hep + 0.14, malli.t))
	if ylos > 0.01:
		var o: Vector3 = _lahettaja.bone_position("upperarm_r")
		var alas := o + Vector3(0.22, -0.5, -0.05)
		var yla := o + Vector3(0.06, 0.53, -0.08)
		_lahettaja.set_ik("arm_r", "upperarm_r", "lowerarm_r", "hand_r", alas.lerp(yla, ylos) + Vector3(0.25, 0, -0.18) * sin(PI * ylos), o + Vector3(0.45, 0.2, -0.55))
		_lahettaja.set_open_hand("_r", 1.0)
	else:
		_lahettaja.clear_ik_chain("arm_r")
	var uimassa: bool = malli.vaihe != "loppu"
	if uimassa:
		var k: Vector3 = _kello.bone_position("upperarm_r")
		_kello.set_ik("arm_r", "upperarm_r", "lowerarm_r", "hand_r", Vector3(0.07, k.y - 0.16, -0.31), k + Vector3(0.5, -0.6, 0.1))
		_kello.set_ik_orient("arm_r", Pose.palm_basis(_kello, "_r", Vector3(-0.7, 0.5, -0.35).normalized(), Vector3(-0.25, 0.35, 0.9).normalized()), 1.0)
	elif _tulos_t < 0.1:
		_kello.clear_ik_chain("arm_r")
	var ote: Vector3 = _kello.bone_position("hand_r")
	var sormet: Vector3 = _kello.bone_position("middle_01_r")
	_sekuntikello.visible = uimassa
	_sekuntikello.transform = _kello.transform * Transform3D(Basis(Vector3.RIGHT, -0.35), ote.lerp(sormet, 0.95) + Vector3(-0.01, 0.035, 0.03))


func _kamera(delta: float) -> void:
	var p: Dictionary = malli.u[0]
	var px: float = p.x
	var kam := Vector3(3.7, 1.7, 4.6)
	var kohde := Vector3(-0.75, 1.62, -1.75)
	var tahti := 3.4
	match String(p.vaihe):
		"ilma":
			kam = Vector3(4.6, 1.35, 5.0)
			kohde = Vector3(px + 0.3, 0.9, -1.0)
		"liuku":
			kam = Vector3(px - 0.4, 1.75, 4.1)
			kohde = Vector3(px + 0.75, -0.1, -0.6)
			tahti = 4.0
		"uinti":
			kam = Vector3(px - 1.0, 1.22, 3.75)
			kohde = Vector3(px + 0.85, 0.12, -0.95)
			tahti = 5.0
			if px > Malli.MATKA - 9.0:  # lautta kuvaan
				var u := smoothstep(Malli.MATKA - 9.0, Malli.MATKA - 1.0, px)
				kam = kam.lerp(MAALI_KAM, u)
				kohde = kohde.lerp(MAALI_KOHDE, u)
		"maali":
			var u := smoothstep(0.4, 3.0, _tulos_t)
			kam = MAALI_KAM.lerp(Vector3(46.9, 1.35, 3.8), u)
			kohde = MAALI_KOHDE.lerp(Vector3(50.0, 0.95, -1.5), u)
			tahti = 2.6
	var f := 1.0 - exp(-delta * tahti)
	_kam = _kam.lerp(kam, f)
	_kohde = _kohde.lerp(kohde, f)
	if p.vaihe in ["liuku", "uinti"]:  # sivusuunnassa kamera ei jää jälkeen
		_kam.x += p.v * delta * (1.0 - f)
		_kohde.x += p.v * delta * (1.0 - f)
	_cam.look_at_from_position(to_global(_kam), to_global(_kohde), Vector3.UP)
	if drunk > 0.02:
		_cam.rotate_object_local(Vector3.FORWARD, 0.04 * drunk * sin(_t * 0.9))


# --- Piirto (vain käyttöliittymä) ------------------------------------------------------------------------------------

func _ruutu(p: Vector3) -> Vector2:
	var w := to_global(p)
	return Vector2(-999, -999) if _cam.is_position_behind(w) else _cam.unproject_position(w)


func _teksti(c: Control, at: Vector2, t: String, lev: float, koko: int, vari: Color, tasaus := HORIZONTAL_ALIGNMENT_CENTER, reuna := 6) -> void:
	var f := ThemeDB.fallback_font
	c.draw_string_outline(f, at, t, tasaus, lev, koko, reuna, Color(0.04, 0.08, 0.13, 0.85 * vari.a))
	c.draw_string(f, at, t, tasaus, lev, koko, vari)


func _piirra() -> void:
	var c := _root
	var w := c.size.x
	var h := c.size.y
	var f := ThemeDB.fallback_font
	var p: Dictionary = malli.u[0]
	var esteet: Array[Rect2] = []
	for i in 3:
		var q := _ruutu(_uimarit[i].transform * Vector3(0, _mitat[i].paa + (0.34 if malli.u[i].vaihe in ["lauta", "maali"] else 0.0), 0.0) + Vector3(0, 0.0 if malli.u[i].vaihe in ["lauta", "maali"] else 0.5, 0))
		esteet.append(Huutelu.este(_cam, [to_global(_uimarit[i].transform * Vector3(0, 0.1, 0)), to_global(_uimarit[i].transform * Vector3(0, _mitat[i].paa + 0.3, 0))], 40.0, c.size))
		if q.x > 0.0 and q.x < w and q.y > 90.0 and malli.u[i].vaihe != "ilma":
			_teksti(c, q - Vector2(60, 0), NIMET[i], 120.0, 18, (Ponkkari.VARIT[i] as Color).lightened(0.5))
	# Tilanne: matka, aika ja uimarien paikat radalla.
	var r := Rect2(24, 16, 250, 60)
	MG.sign(c, r, "", INK, KERMA, 18, SINI.lightened(0.35))
	c.draw_string(f, r.position + Vector2(16, 25), "OULUJOKI %d m" % int(Malli.MATKA), HORIZONTAL_ALIGNMENT_LEFT, -1, 17, KERMA)
	c.draw_string(f, r.position + Vector2(16, 49), "%.1f s" % p.aika, HORIZONTAL_ALIGNMENT_LEFT, -1, 21, Color(1, 0.93, 0.62))
	c.draw_string(f, r.position + Vector2(0, 49), "%d m" % int(malli.matka(0)), HORIZONTAL_ALIGNMENT_RIGHT, r.size.x - 16, 18, Color(KERMA, 0.8))
	esteet.append(r)
	var jana := Rect2(304, 42, w - 304 - 344, 8)
	MG.box(c, jana.grow(12), Color(INK, 0.72), 12)
	MG.box(c, jana, Color(0.35, 0.58, 0.72), 4)
	for k in range(1, 5):
		var x := jana.position.x + jana.size.x * k * 0.2
		c.draw_line(Vector2(x, 40), Vector2(x, 52), Color(1, 1, 1, 0.5), 2.0)
	for i in [2, 1, 0]:
		var q := Vector2(jana.position.x + jana.size.x * malli.matka(i) / Malli.MATKA, 46)
		c.draw_circle(q, 11.0 if i == 0 else 8.0, INK)
		c.draw_circle(q, 9.0 if i == 0 else 6.0, Ponkkari.VARIT[i])
	esteet.append(jana.grow(12))
	_piirra_happi(c, Rect2(w - 316, 16, 292, 60), p, f)
	esteet.append(Rect2(w - 316, 16, 292, 60))
	if p.vaihe == "lauta":
		_piirra_lataus(c, p)
	elif p.vaihe in ["liuku", "uinti"]:
		esteet.append(_piirra_tahti(c, p, f, Vector2(w / 2.0, h - 122.0)))
	if _merkki_t > 0.0 and p.vaihe != "maali":
		var at := Vector2(w / 2.0 - 200.0, h - 196.0 if p.vaihe in ["liuku", "uinti"] else h - 150.0)
		_teksti(c, at, _merkki, 400.0, 25, Color(_merkki_vari, clampf(_merkki_t * 4.0, 0.0, 1.0)), HORIZONTAL_ALIGNMENT_CENTER, 8)
	if malli.vaihe == "loppu" and _tulos_t > 0.7:
		var sija: int = malli.jarjestys.find(0)
		var rr := Rect2(24, 96, 430, 128)
		MG.box(c, rr, KERMA, 12, 10, SINI, 4)
		MG.sign(c, Rect2(rr.position + Vector2(40, 16), Vector2(350, 46)), ["VOITTO!", "TOINEN SIJA", "KOLMAS SIJA"][clampi(sija, 0, 2)], SINI, Color.WHITE, 27)
		c.draw_string(f, rr.position + Vector2(0, 102), "Aikasi %.1f s" % p.aika, HORIZONTAL_ALIGNMENT_CENTER, rr.size.x, 28, INK)
		esteet.append(rr)
	_huutelu.piirra(c, _cam, esteet, p.vaihe)
	_lahto.piirra(c, _cam, esteet, "lahto")


func _piirra_happi(c: Control, r: Rect2, p: Dictionary, f: Font) -> void:
	MG.sign(c, r, "", INK, KERMA, 18, SINI.lightened(0.35))
	var vajaa: bool = p.happi < 0.3 and p.vaihe == "uinti"
	var vilkku := 0.5 + 0.5 * sin(_t * 12.0)
	c.draw_string(f, r.position + Vector2(16, 25), "HAPPI", HORIZONTAL_ALIGNMENT_LEFT, -1, 17, KERMA)
	if p.pyynto or p.henki > 0.0:
		c.draw_string(f, r.position + Vector2(0, 25), "henkeä…", HORIZONTAL_ALIGNMENT_RIGHT, r.size.x - 16, 16, Color(0.7, 0.92, 1.0))
	elif vajaa:
		c.draw_string(f, r.position + Vector2(0, 25), "%s hengitä!" % Settings.action_key("jump"), HORIZONTAL_ALIGNMENT_RIGHT, r.size.x - 16, 16, Color(1.0, 0.75, 0.5).lerp(Color.WHITE, vilkku))
	var q := Rect2(r.position + Vector2(16, 35), Vector2(r.size.x - 32, 13))
	MG.box(c, q.grow(2), Color(0.03, 0.05, 0.08), 5)
	var vari := Color(0.4, 0.75, 0.92) if p.happi > 0.45 else (Color(0.95, 0.75, 0.28) if p.happi > 0.25 else Color(0.93, 0.35, 0.25))
	if p.happi > 0.01:
		MG.box(c, Rect2(q.position, Vector2(q.size.x * clampf(p.happi, 0.0, 1.0), q.size.y)), vari, 4)


## Jalkojen jännitys: kaari pelaajan vieressä täyttyy; täysi kaari on vihreä.
func _piirra_lataus(c: Control, p: Dictionary) -> void:
	if p.pito < 0.0:
		return
	var at := _ruutu(_uimarit[0].transform * Vector3(0, _mitat[0].lonkka.y, 0)) + Vector2(-86, 0)
	var taysi: bool = p.lataus >= 0.97
	if p.pito > Malli.TARINA_S:
		at += Vector2(sin(_t * 47.0), cos(_t * 53.0)) * 2.5
	c.draw_arc(at, 30.0, 0.0, TAU, 48, Color(0.04, 0.07, 0.11, 0.6), 13.0, true)
	c.draw_arc(at, 30.0, -PI / 2.0, -PI / 2.0 + TAU * float(p.lataus), 48, Color(0.5, 0.9, 0.42) if taysi else Color(1.0, 0.82, 0.35), 8.0, true)


## Vuorossa oleva käsi: näppäinhattu on kirkas, ja rengas sulkeutuu siihen, kun on aika vetää. Palauttaa alueensa.
func _piirra_tahti(c: Control, p: Dictionary, f: Font, keski: Vector2) -> Rect2:
	var vuoro := "_l" if p.puoli == "_r" else ("_r" if p.puoli == "_l" else "")
	var u: float
	if p.vaihe == "liuku":
		u = clampf(1.0 - (p.v - 2.2) / 1.6, 0.0, 1.0)
	else:
		u = clampf(p.vali / Malli.TAHTI.x, 0.0, 1.0)
	var myohassa: bool = p.vaihe == "uinti" and p.vali > Malli.TAHTI.y + 0.12
	for k in 2:
		var lr: String = ["_l", "_r"][k]
		var at := keski + Vector2((k * 2 - 1) * 74.0, 0)
		var nyt: bool = (vuoro == "" or vuoro == lr) and p.kako <= 0.0
		var a := 1.0 if nyt else 0.42
		c.draw_circle(at, 27.0, Color(0.04, 0.07, 0.11, 0.6 * a))
		MG.box(c, Rect2(at - Vector2(20, 19), Vector2(40, 38)), Color(KERMA, a), 8, 0, Color(SINI, a), 3)
		c.draw_string(f, at + Vector2(-20, 9), Settings.action_key(["left", "right"][k]), HORIZONTAL_ALIGNMENT_CENTER, 40, 22, Color(INK, a))
		if nyt:
			var osuu := u >= 1.0 and not myohassa
			c.draw_arc(at, 30.0, 0.0, TAU, 44, Color(0.5, 0.92, 0.42, 1.0 if osuu else 0.55), 5.0, true)
			var sade := lerpf(64.0, 30.0, u)
			if not osuu:
				var vari := Color(1.0, 0.7, 0.35, 0.95) if myohassa else Color(1, 1, 1, 0.9)
				c.draw_arc(at, sade, 0.0, TAU, 52, Color(0.04, 0.07, 0.11, 0.4), 7.0, true)
				c.draw_arc(at, sade, 0.0, TAU, 52, vari, 4.0, true)
	return Rect2(keski - Vector2(145, 90), Vector2(290, 165))
