extends Node3D
## Nurmikadun bändikämppä (#52): kaupungin sivistystoimen nuorisotila Nurmikadulla (Lehtikangas), joka oli Kajaanin
## bändien päämaja noin kaksi vuosikymmentä (Yle 2012, Kainuun Sanomat 2006). Talo ei selvinnyt: pelissä Nurmikatu 3
## (arvaus, V-125). Kaupunki antoi tilat ilmaiseksi, soittimia sai säilyttää ja harjoitusvuorot varattiin listasta.
## Sisäkuvia ei ole: asu on arvio (kellarimainen harjoitushuone, munakennolevyt seinillä, matot, rumpusetti, vahvistimet,
## nojatuoli ja sohva, julisteet). Bändi Routasielu on keksitty (ei oikeaa bändiä).
## Paikallinen +Z = ovi (matala etuseinä kävelykameraa varten), -Z = takaseinä, jonka edessä rumpusetti (soittaja katsoo
## +Z). main.gd: tila "in_bandi"; bändi -> keskustelu, lista -> varauslista, rummut -> rumpu_game.gd, ovi -> ulos.

const B := preload("res://scripts/build.gd")
const Juomat := preload("res://scripts/juomat.gd")
const Looks := preload("res://scripts/looks.gd")
const Pose := preload("res://scripts/pose.gd")
const Walker := preload("res://scripts/player_walker.gd")

const HALF := Vector2(4.5, 3.6)
const WALL_H := 2.5
const WALL_IN := 0.1
const KIT := Vector3(0.0, 0, -2.0)  # rumpusetin keskikohta (bassorumpu); jakkara takana -Z
const THRONE := Vector3(0.0, 0.5, -2.95)  # rumpujakkaran istuinpinta, soittaja katsoo +Z
const SNARE := Vector3(0.34, 0.72, -2.58)  # virvelin kalvon keskikohta (soittajan vasemmalla: +X, koska hän katsoo +Z)
const HIHAT := Vector3(0.66, 0.86, -2.6)  # hi-hatin ylälautanen
const RIDE := Vector3(-0.58, 1.05, -2.2)  # ride-lautanen
const KICK_HEAD := Vector3(0.0, 0.3, -1.79)  # bassorummun etukalvo
const BAND := "Routasielu"

var spots := {
	"ovi": [Vector3(3.3, 0, 3.0), "[E] Ulos Nurmikadulle"],
	"lista": [Vector3(4.0, 0, 1.6), "[E] Lue varauslista"],
	"bandi": [Vector3(-1.3, 0, -0.6), "[E] Juttele bändin kanssa"],
	"make": [Vector3(-2.6, 0, 0.5), "[E] Juttele Maken kanssa"],
	"rummut": [Vector3(0.9, 0, -1.4), "[E] Rumpujen taakse"],
}

signal exited(where: String)
signal acted(kind: String)

var active := false
var busy := false
var walker: CharacterBody3D
var hint := ""
var built := false
var jonna: Node3D  # kitaristi
var pete: Node3D  # basisti ja laulaja
var make: Node3D  # rumpali, ranne paketissa sohvalla
var me_drum: Node3D  # pelaajan hahmo rumpujakkaralla (minipeli)
var drum_cam: Camera3D
var drums := {}  # "snare", "hihat", "ride", "kick" -> Node3D (tärähdys osumasta)
var _shake := {}
var _bubbles := {}
var _enter_frame := -1
var _sticks: Array[Node3D] = []
var _hands_fit := false


func ensure_built() -> void:
	if built:
		return
	built = true
	_build_room()
	_build_gear()
	_build_people()
	walker = Walker.new()
	walker.alusta = "linoleum"
	walker.position = spots.ovi[0]
	walker.bounds = [Rect2(-HALF + Vector2(0.3, 0.3), HALF * 2.0 - Vector2(0.6, 0.6))]
	add_child(walker)
	drum_cam = Camera3D.new()
	drum_cam.fov = 50.0
	add_child(drum_cam)


func enter() -> void:
	ensure_built()
	for who in _bubbles:
		_bubbles[who].text = ""
	active = true
	busy = false
	_enter_frame = Engine.get_process_frames()
	walker.visible = true
	walker.position = (spots.ovi[0] as Vector3) + Vector3(0, 0, -0.8)
	walker.rotation.y = B.yaw_to(Vector3(-0.3, 0, -1))
	walker.activate()


func leave() -> void:
	active = false
	end_drums()
	if walker != null:
		walker.controls_enabled = false


func block_interact() -> void:
	_enter_frame = Engine.get_process_frames()


func say(who: Node3D, text: String, t := 3.6) -> void:
	if not _bubbles.has(who):
		return
	var b: Label3D = _bubbles[who]
	b.text = text
	b.set_meta("t", t)


## Minipeli: pelaajan hahmo rumpujakkaralle, kapulat käteen ja kamera rumpusetin eteen. Rajaus lasketaan:
## virvelin ja bassorummun väli keskelle ruudun alapuoliskoa (yläpuolelle jää kerrontalaatikko), setti noin
## kolmannes ruudun leveydestä; Jonna ja Pete jäävät reunoille.
func start_drums() -> void:
	busy = true
	walker.controls_enabled = false
	walker.visible = false
	if me_drum == null:
		me_drum = Looks.make(self, Looks.player())
		Looks.add_cap(me_drum)
		me_drum.play("Sitting_Idle", 0.0)
		Pose.seat(me_drum, Vector3(0, 0, 1), THRONE)
		Pose.feet_to_floor(me_drum, 0.0, Vector3(0, 0, 1))
		# Kapula -Z-akselillaan; drum_pose kääntää sen joka ruutu kädestä kohti lyötävää rumpua (look_at).
		for side in ["hand_l", "hand_r"]:
			var sx := 1.0 if side == "hand_r" else -1.0
			var holder := Node3D.new()
			var st := Node3D.new()
			holder.add_child(st)
			B.tube(st, Vector3(0, 0, 0.05), Vector3(0, 0, -0.33), 0.008, Color(0.86, 0.72, 0.5))
			B.mesh(st, B.sphere(0.011, 8), Vector3(0, 0, -0.335), Color(0.9, 0.78, 0.58))
			me_drum.attach(side, holder, Vector3(sx * 0.04, -0.02, 0.0))
			_sticks.append(st)
	me_drum.visible = true
	drum_pose(0.0, 0.0)
	_frame_drums()
	drum_cam.current = true


func _frame_drums() -> void:
	var focus := (SNARE + KICK_HEAD) * 0.5 + Vector3(0.05, 0.1, 0)
	var best := Vector3.ZERO
	var best_cost := INF
	var vp := get_viewport().get_visible_rect().size if is_inside_tree() else Vector2(1280, 720)
	for dist in [2.6, 2.9, 3.2, 3.5]:
		for side in [-0.6, -0.3, 0.0, 0.3]:
			for up in [0.7, 0.9, 1.1]:
				var p := focus + Vector3(side, up, dist)
				drum_cam.look_at_from_position(to_global(p), to_global(focus + Vector3(0, 0.15, 0)))
				var c := drum_cam.unproject_position(to_global(focus))
				var l := drum_cam.unproject_position(to_global(HIHAT))
				var r := drum_cam.unproject_position(to_global(RIDE))
				var w := (r.x - l.x) / vp.x
				var cost := absf(c.y / vp.y - 0.62) * 3.0 + absf(c.x / vp.x - 0.5) * 2.0 + absf(w - 0.3) * 4.0
				if cost < best_cost:
					best_cost = cost
					best = p
	drum_cam.look_at_from_position(to_global(best), to_global(focus + Vector3(0, 0.15, 0)))


func end_drums() -> void:
	if not built or me_drum == null or not me_drum.visible:
		return
	me_drum.visible = false
	me_drum.clear_ik()
	busy = false
	walker.visible = true
	walker.position = spots.rummut[0]
	walker.activate()
	block_interact()


## Kädet lyönnin vaiheeseen: sn ja hh 0..1 (1 = kapula kalvossa / lautasessa, 0 = koholla). Vasen käsi virvelille,
## oikea hi-hatille vasemman yli (kädet ristissä kuten rumpalilla). Kohteet IK:lla hahmon avaruudessa.
func drum_pose(sn: float, hh: float) -> void:
	if me_drum == null:
		return
	var inv := me_drum.global_transform.affine_inverse()
	var lift := Vector3(0, 0.16, 0.0)
	# Käsi kapulan tyvessä: kapulan kärki osuu kalvoon noin 0,3 m kädestä eteen (+Z) ja sisään.
	var a := inv * to_global(SNARE + Vector3(0.02, 0.12, -0.2) + lift * (1.0 - sn))
	var b := inv * to_global(HIHAT + Vector3(-0.18, 0.1, -0.2) + lift * (1.0 - hh))
	me_drum.set_ik("arm_l", "upperarm_l", "lowerarm_l", "hand_l", a, inv * to_global(SNARE + Vector3(0.6, -0.2, -0.6)))
	me_drum.set_ik("arm_r", "upperarm_r", "lowerarm_r", "hand_r", b, inv * to_global(HIHAT + Vector3(-0.8, -0.1, -0.6)))
	# Kapulat: vasen virvelin keskelle, oikea hi-hatin reunaan; koholla kärki hieman ylempänä.
	if _sticks.size() == 2:
		var aims := [SNARE + Vector3(-0.03, 0.02 + 0.12 * (1.0 - sn), 0.02), HIHAT + Vector3(-0.08, 0.03 + 0.12 * (1.0 - hh), 0.05)]
		for k in 2:
			var st: Node3D = _sticks[k]
			var from := st.global_position
			var to := to_global(aims[k])
			if from.distance_to(to) > 0.05:
				st.global_basis = Basis.looking_at(to - from, Vector3.UP)


## Osuman tärähdys: "snare", "hihat" tai "kick".
func shake(kind: String) -> void:
	_shake[kind] = 0.12


func _process(delta: float) -> void:
	if not built:
		return
	if not _hands_fit:
		_hands_fit = true
		_fit_hands()
	for who in _bubbles:
		var b: Label3D = _bubbles[who]
		if b.text == "":
			continue
		var left: float = b.get_meta("t") - delta
		b.set_meta("t", left)
		if left <= 0.0:
			b.text = ""
	for k in _shake.keys():
		var t: float = _shake[k] - delta
		var d: Node3D = drums.get(k)
		if d != null:
			var base: Vector3 = d.get_meta("base")
			d.position = base + Vector3(0, -0.012 * sin(maxf(t, 0.0) * 80.0) * (maxf(t, 0.0) / 0.12), 0)
			if d.has_meta("cymbal"):
				d.rotation.x = 0.12 * maxf(t, 0.0) / 0.12 * sin(t * 50.0)
		if t <= 0.0:
			_shake.erase(k)
		else:
			_shake[k] = t
	if not active or busy or not walker.controls_enabled:
		hint = ""
		return
	var p := walker.position
	var best := ""
	var bd := 1.2
	for id in spots:
		var d := Vector2(p.x - spots[id][0].x, p.z - spots[id][0].z).length()
		if d < bd:
			bd = d
			best = id
	hint = "" if best == "" else spots[best][1]
	if best == "" or not Input.is_action_just_pressed("interact") or Engine.get_process_frames() == _enter_frame:
		return
	if best == "ovi":
		exited.emit("ovi")
	else:
		acted.emit(best)


# --- Huone -------------------------------------------------------------------------------------------------------

func _build_room() -> void:
	B.mesh(self, B.boxm(Vector3(40, 0.2, 40)), Vector3(0, -0.2, 0), Color(0.05, 0.05, 0.06))
	# Harmaa betonilattia ja kaksi kulunutta mattoa (rumpumatto punainen, toinen ruskea).
	B.mesh(self, B.boxm(Vector3(HALF.x * 2.0, 0.1, HALF.y * 2.0)), Vector3(0, -0.05, 0), Color(0.46, 0.45, 0.43))
	B.mesh(self, B.boxm(Vector3(2.4, 0.012, 2.0)), Vector3(0, 0.006, -2.3), Color(0.5, 0.12, 0.1))
	B.mesh(self, B.boxm(Vector3(2.4, 0.014, 0.08)), Vector3(0, 0.007, -1.33), Color(0.75, 0.6, 0.3))
	B.mesh(self, B.boxm(Vector3(2.2, 0.012, 1.6)), Vector3(-2.9, 0.006, 1.4), Color(0.42, 0.3, 0.2))
	var foam := _foam_material()
	for w in [[Vector2(-HALF.x, -HALF.y), Vector2(HALF.x, -HALF.y)], [Vector2(-HALF.x, -HALF.y), Vector2(-HALF.x, HALF.y)],
			[Vector2(HALF.x, -HALF.y), Vector2(HALF.x, HALF.y)]]:
		B.wall(self, w[0], w[1], WALL_H, Color(0.62, 0.6, 0.56), WALL_H)
	# Munakennolevyt (vaimennus) taka- ja sivuseinillä: varjostin tekee kuopat ja kohoumat.
	for pane in [[Vector3(0, 1.3, -HALF.y + WALL_IN + 0.02), Vector3(HALF.x * 2.0 - 0.4, 2.1, 0.04), 0.0],
			[Vector3(-HALF.x + WALL_IN + 0.02, 1.3, -0.4), Vector3(0.04, 2.1, HALF.y * 2.0 - 1.6), PI / 2.0],
			[Vector3(HALF.x - WALL_IN - 0.02, 1.3, -1.4), Vector3(0.04, 2.1, 3.6), PI / 2.0]]:
		var mi := B.mesh(self, B.boxm(pane[1]), pane[0], Color(0.32, 0.32, 0.34))
		mi.material_override = foam
	# Matala etuseinä ja ovi (kävelykamera näkee yli).
	B.wall(self, Vector2(-HALF.x, HALF.y), Vector2(2.6, HALF.y), 0.55, Color(0.58, 0.56, 0.52), 0.55)
	B.wall(self, Vector2(4.0, HALF.y), Vector2(HALF.x, HALF.y), 0.55, Color(0.58, 0.56, 0.52), 0.55)
	var out_sign := B.sign_plate(self, "ULOS →", Color(0.1, 0.45, 0.2), Color.WHITE, 0.22, 34)
	out_sign.position = Vector3(3.3, 0.8, HALF.y - 0.05)
	out_sign.rotation.x = -0.6
	# Katto ja loisteputket (kellarin valo, lämmin kohdevalo rumpujen päällä).
	var ceil := MeshInstance3D.new()
	var cq := QuadMesh.new()
	cq.size = HALF * 2.0
	ceil.mesh = cq
	ceil.position = Vector3(0, WALL_H, 0)
	ceil.rotation_degrees.x = 90.0
	ceil.material_override = B.mat(Color(0.7, 0.68, 0.64))
	add_child(ceil)
	for lp: Vector3 in [Vector3(-2.2, 2.3, 1.2), Vector3(2.2, 2.3, 1.2), Vector3(0, 2.3, -1.0)]:
		var l := OmniLight3D.new()
		l.position = lp
		l.omni_range = 6.0
		l.light_energy = 0.6
		l.light_color = Color(1.0, 0.95, 0.85)
		add_child(l)
	var spot_l := SpotLight3D.new()
	spot_l.position = Vector3(0, 2.4, -0.6)
	spot_l.rotation_degrees.x = -60.0
	spot_l.spot_range = 4.0
	spot_l.spot_angle = 45.0
	spot_l.light_energy = 1.0
	spot_l.light_color = Color(1.0, 0.85, 0.65)
	add_child(spot_l)
	# Julisteet takaseinän munakennojen yläpuolelle ei mahdu: sivuseinälle (keksityt keikat ja bändit).
	var posters := [["ROUTASIELU\nLA Kaukametsä", Color(0.12, 0.1, 0.1), Color(0.95, 0.3, 0.2)],
		["KAINUUN ROCK\n-KATSELMUS", Color(0.95, 0.85, 0.2), Color(0.1, 0.1, 0.1)],
		["PAKKASYÖ\nkiertue", Color(0.2, 0.25, 0.5), Color(0.95, 0.95, 0.9)]]
	for k in posters.size():
		var ps: Array = posters[k]
		var pl := B.sign_plate(self, ps[0], ps[1], ps[2], 0.24, 34, Color(0.9, 0.88, 0.82))
		pl.position = Vector3(-HALF.x + WALL_IN + 0.06, 1.65, -2.6 + k * 1.35)
		pl.rotation.y = PI / 2.0
	# Varauslista oven vieressä oikealla seinällä (kaupungin lomake, viikon vuorot).
	var lista := B.sign_plate(self, "NUORISOTILA · HARJOITUSVUOROT\nMA 17–20 Pakkasyö\nTI 18–21 VARATTU\nKE 17–22 Routasielu\nTO 18–21 Kuolleet Kärpäset\nPE vapaa · LA keikkapäivä",
		Color(0.95, 0.94, 0.88), Color(0.12, 0.12, 0.15), 0.16, 22, Color(0.4, 0.4, 0.45))
	lista.position = Vector3(HALF.x - WALL_IN - 0.04, 1.45, 1.6)
	lista.rotation.y = -PI / 2.0


## Munakennolevy: harmaa vaahto, kuoppien ja kohoumien varjo normaalikartasta (sin-kuvio tasossa).
func _foam_material() -> ShaderMaterial:
	var sh := Shader.new()
	sh.code = """shader_type spatial;
varying vec3 wp;
varying vec3 wn;
void vertex() { wp = VERTEX; wn = NORMAL; }
void fragment() {
	vec2 q = abs(wn.z) > 0.5 ? wp.xy : wp.zy;
	float f = 6.2831 / 0.1;
	float hgt = sin(q.x * f) * sin(q.y * f);
	vec2 g = vec2(cos(q.x * f) * sin(q.y * f), sin(q.x * f) * cos(q.y * f));
	NORMAL_MAP = normalize(vec3(-g.x * 0.6, -g.y * 0.6, 1.0)) * 0.5 + 0.5;
	NORMAL_MAP_DEPTH = 1.6;
	ALBEDO = vec3(0.3, 0.3, 0.32) * (0.8 + 0.2 * hgt);
	ROUGHNESS = 1.0;
}"""
	var m := ShaderMaterial.new()
	m.shader = sh
	return m


# --- Soittimet ------------------------------------------------------------------------------------------------------

func _build_gear() -> void:
	var shell := Color(0.55, 0.08, 0.1)  # viininpunainen kuori
	var chrome := Color(0.8, 0.8, 0.82)
	var head := Color(0.93, 0.92, 0.88)
	# Bassorumpu kyljellään soittajasta poispäin (+Z), etukalvossa bändin nimi.
	var kick := Node3D.new()
	add_child(kick)
	kick.position = KIT + Vector3(0, 0.3, 0)
	kick.set_meta("base", kick.position)
	var kb := B.mesh(kick, B.cyl(0.28, 0.28, 0.42, 24), Vector3.ZERO, shell)
	kb.rotation.x = PI / 2.0
	for z in [-0.215, 0.215]:
		var hd := B.mesh(kick, B.cyl(0.285, 0.285, 0.012, 24), Vector3(0, 0, z), head if z > 0 else Color(0.85, 0.85, 0.82))
		hd.rotation.x = PI / 2.0
		var ring := B.mesh(kick, B.cyl(0.295, 0.295, 0.03, 24), Vector3(0, 0, z), chrome)
		ring.rotation.x = PI / 2.0
		ring.position.z = z * 0.93  # vanne kalvon takana: vain reuna näkyy
	var logo := Label3D.new()  # bändin nimi painettuna etukalvoon
	logo.text = BAND.to_upper()
	logo.font_size = 48
	logo.pixel_size = 0.0018
	logo.modulate = Color(0.1, 0.1, 0.1)
	logo.outline_size = 0
	logo.position = Vector3(0, 0.0, 0.224)
	kick.add_child(logo)
	for sx in [-1.0, 1.0]:
		B.tube(kick, Vector3(sx * 0.2, -0.1, 0.1), Vector3(sx * 0.32, -0.3, 0.18), 0.012, chrome)  # tukijalat
	B.mesh(self, B.boxm(Vector3(0.1, 0.05, 0.25)), KIT + Vector3(0, 0.03, -0.35), Color(0.15, 0.15, 0.15))  # poljin
	drums["kick"] = kick
	# Virveli telineellä, hi-hat, tom bassorummun päällä, lattiatomi ja ride-lautanen.
	drums["snare"] = _drum(SNARE, 0.18, 0.14, Color(0.78, 0.78, 0.8), head, chrome)
	drums["tom"] = _drum(KIT + Vector3(0.15, 0.78, 0.0), 0.14, 0.18, shell, head, chrome, true)
	drums["floor"] = _drum(Vector3(-0.52, 0.5, -2.55), 0.21, 0.36, shell, head, chrome)
	drums["hihat"] = _cymbal(HIHAT, 0.17, chrome, true)
	drums["ride"] = _cymbal(RIDE, 0.25, chrome, false)
	_cymbal(Vector3(0.35, 1.25, -1.95), 0.21, chrome, false)  # crash
	# Rumpujakkara.
	B.mesh(self, B.cyl(0.18, 0.18, 0.08, 16), THRONE - Vector3(0, 0.04, 0), Color(0.08, 0.08, 0.08))
	B.mesh(self, B.cyl(0.025, 0.025, 0.42, 8), THRONE - Vector3(0, 0.29, 0), chrome)
	for k in 3:
		var a := k * TAU / 3.0
		B.tube(self, THRONE - Vector3(0, 0.4, 0), THRONE + Vector3(sin(a) * 0.3, -0.5, cos(a) * 0.3), 0.012, chrome)
	# Vahvistimet: kitaracombo vasemmalla, bassokaappi oikealla (kangasverkko, nupit, merkkilaatta).
	_amp(Vector3(-2.3, 0, -2.9), Vector3(0.62, 0.5, 0.28), "KITARA")
	_amp(Vector3(2.2, 0, -2.85), Vector3(0.6, 0.9, 0.4), "BASSO")
	_amp(Vector3(2.2, 0.9, -2.85), Vector3(0.6, 0.28, 0.3), "")
	# Mikrofoniteline Peten edessä ja johdot lattialla.
	B.mesh(self, B.cyl(0.13, 0.13, 0.02, 12), Vector3(1.4, 0.01, -1.0), Color(0.08, 0.08, 0.08))
	B.tube(self, Vector3(1.4, 0.02, -1.0), Vector3(1.4, 1.5, -1.05), 0.01, Color(0.1, 0.1, 0.1))
	B.mesh(self, B.sphere(0.035, 10), Vector3(1.4, 1.55, -0.98), Color(0.3, 0.3, 0.32))
	for cab in [[Vector3(-2.3, 0.01, -2.7), Vector3(-1.6, 0.01, -1.4)], [Vector3(2.2, 0.01, -2.6), Vector3(1.6, 0.01, -1.3)],
			[Vector3(1.4, 0.01, -1.0), Vector3(2.0, 0.01, -2.6)]]:
		B.tube(self, cab[0], cab[1], 0.008, Color(0.05, 0.05, 0.05))
	# Sohva ja nojatuoli vasemmalla, kaljatölkit pöydällä.
	# Sohva vasenta seinää vasten (pitkä sivu Z:n suuntaan, istujan etu +X).
	_solid(Vector3(0.8, 0.42, 2.0), Vector3(-3.9, 0.21, 1.4), Color(0.35, 0.3, 0.22), true)
	_solid(Vector3(0.2, 0.5, 2.0), Vector3(-4.2, 0.67, 1.4), Color(0.33, 0.28, 0.2), false)
	for zz in [0.45, 2.35]:
		_solid(Vector3(0.8, 0.22, 0.12), Vector3(-3.9, 0.53, zz), Color(0.33, 0.28, 0.2), false)  # käsinojat
	B.mesh(self, B.boxm(Vector3(0.7, 0.04, 0.5)), Vector3(-2.3, 0.42, 1.5), Color(0.45, 0.32, 0.2))
	for k in 4:
		B.mesh(self, B.boxm(Vector3(0.04, 0.4, 0.04)), Vector3(-2.3 + (k % 2 - 0.5) * 0.6, 0.2, 1.5 + (k / 2 - 0.5) * 0.4), Color(0.4, 0.28, 0.18))
	for k in 3:
		var can := Juomat.tee("tolkki:" + ["kontio", "lapin_kuuma", "kontio"][k], {"auki": true})
		can.transform = Juomat.pysty(Vector3(-2.45 + k * 0.14, 0.44, 1.45 + (k % 2) * 0.1), 0.7 - k * 0.9)
		add_child(can)


func _drum(c: Vector3, r: float, depth: float, shell: Color, head: Color, chrome: Color, on_kick := false) -> Node3D:
	var d := Node3D.new()
	add_child(d)
	d.position = c
	d.set_meta("base", c)
	B.mesh(d, B.cyl(r, r, depth, 20), Vector3(0, -depth / 2.0, 0), shell)
	B.mesh(d, B.cyl(r + 0.005, r + 0.005, 0.01, 20), Vector3(0, 0, 0), head)
	B.mesh(d, B.cyl(r + 0.012, r + 0.012, 0.018, 20), Vector3(0, -0.002, 0), chrome)
	if not on_kick:
		var leg := c.y - depth
		for k in 3:
			var a := k * TAU / 3.0 + 0.3
			B.tube(self, c - Vector3(0, depth, 0), Vector3(c.x + sin(a) * (r + 0.08), 0.0, c.z + cos(a) * (r + 0.08)), 0.009, chrome)
		if leg < 0.0:
			push_warning("rumpu lattian alla")
	return d


func _cymbal(c: Vector3, r: float, chrome: Color, hat: bool) -> Node3D:
	var d := Node3D.new()
	add_child(d)
	d.position = c
	d.set_meta("base", c)
	d.set_meta("cymbal", true)
	var bronze := Color(0.82, 0.66, 0.3)
	B.mesh(d, B.cyl(r * 0.25, r, 0.012, 24), Vector3.ZERO, bronze)
	if hat:
		B.mesh(d, B.cyl(r, r * 0.25, 0.012, 24), Vector3(0, -0.025, 0), bronze.darkened(0.1))
	B.tube(self, c - Vector3(0, 0.02, 0), Vector3(c.x, 0.0, c.z), 0.01, chrome)
	for k in 3:
		var a := k * TAU / 3.0
		B.tube(self, Vector3(c.x, 0.3, c.z), Vector3(c.x + sin(a) * 0.25, 0.0, c.z + cos(a) * 0.25), 0.009, chrome)
	return d


func _amp(base: Vector3, size: Vector3, label: String) -> void:
	_solid(size, base + Vector3(0, size.y / 2.0, 0), Color(0.08, 0.08, 0.08), true)
	if size.y > 0.4:
		B.mesh(self, B.boxm(Vector3(size.x - 0.08, size.y - 0.14, 0.01)), base + Vector3(0, size.y / 2.0 - 0.03, size.z / 2.0 + 0.002), Color(0.18, 0.17, 0.15))
	else:
		B.mesh(self, B.boxm(Vector3(size.x - 0.06, 0.08, 0.01)), base + Vector3(0, size.y - 0.07, size.z / 2.0 + 0.002), Color(0.75, 0.72, 0.6))
		for k in 6:
			var knob := B.mesh(self, B.cyl(0.012, 0.012, 0.02, 8), base + Vector3(-0.2 + k * 0.08, size.y - 0.07, size.z / 2.0 + 0.012), Color(0.1, 0.1, 0.1))
			knob.rotation.x = PI / 2.0
	if label != "":
		var pl := B.sign_plate(self, label, Color(0.12, 0.12, 0.12), Color(0.92, 0.9, 0.85), 0.07, 18, Color(0.6, 0.6, 0.6))
		pl.position = base + Vector3(0, size.y - 0.07 if size.y > 0.4 else size.y + 0.05, size.z / 2.0 + 0.015)
		pl.scale = Vector3.ONE * 0.6


func _solid(size: Vector3, pos: Vector3, col: Color, collide: bool, yaw := 0.0, col_size := Vector3.ZERO) -> void:
	B.mesh(self, B.boxm(size), pos, col, Vector3(0, rad_to_deg(yaw), 0))
	if collide:
		var body := StaticBody3D.new()
		body.position = pos
		var cs := CollisionShape3D.new()
		var bs := BoxShape3D.new()
		bs.size = col_size if col_size != Vector3.ZERO else size
		cs.shape = bs
		body.add_child(cs)
		add_child(body)


# --- Bändi -----------------------------------------------------------------------------------------------------------

func _build_people() -> void:
	jonna = Looks.make(self, {"kuka": "jonna", "model": "female", "shirt": Color(0.08, 0.08, 0.09), "pants": Color(0.12, 0.14, 0.25), "jeans": true,
		"shoes": Color(0.06, 0.06, 0.06), "shoe": "saapas", "hair": "Hair_Long", "hair_color": Color(0.12, 0.08, 0.06), "height": 1.7})
	jonna.position = Vector3(-1.6, 0, -1.5)
	jonna.rotation.y = B.yaw_to(Vector3(0.5, 0, 1))
	jonna.play("Idle", 0.0)
	_guitar(jonna, Color(0.75, 0.1, 0.1))
	pete = Looks.make(self, {"kuka": "pete", "shirt": Color(0.3, 0.32, 0.36), "pants": Color(0.1, 0.1, 0.12), "jeans": true, "shoes": Color(0.9, 0.9, 0.88),
		"shoe": "lenkkari", "hair": "Hair_Long", "hair_color": Color(0.55, 0.4, 0.22), "long_hair": true, "beard": true, "height": 1.83})
	pete.position = Vector3(1.6, 0, -1.6)
	pete.rotation.y = B.yaw_to(Vector3(-0.4, 0, 1))
	pete.play("Idle", 0.0)
	pete.anim.advance(1.3)
	_guitar(pete, Color(0.2, 0.15, 0.1), true)
	# Rumpali Make sohvalla, oikea ranne kipsissä (lumityöt): siksi bändi tarvitsee lainarumpalin.
	make = Looks.make(self, {"kuka": "make_rumpali", "shirt": Color(0.55, 0.12, 0.12), "pants": Color(0.15, 0.15, 0.18), "jeans": true, "shoes": Color(0.1, 0.1, 0.1),
		"shoe": "lenkkari", "hair": "Hair_Buzzed", "hair_color": Color(0.25, 0.18, 0.12), "height": 1.78, "belly": 0.3})
	make.play("Sitting_Idle", 0.0)
	Pose.seat(make, Vector3(1, 0, 0), Vector3(-3.75, 0.42, 1.2))
	Pose.feet_to_floor(make, 0.0, Vector3(1, 0, 0))
	var kipsi := Node3D.new()
	B.mesh(kipsi, B.cyl(0.045, 0.04, 0.2, 12), Vector3(0, 0.07, 0), Color(0.95, 0.95, 0.93))
	make.attach("hand_r", kipsi, Vector3(0, 0, 0))
	for c: Node3D in [jonna, pete, make]:
		_bubbles[c] = B.bubble(c, Vector3(0, 1.95 if c != make else 1.45, 0), Color.WHITE, 0.6)


## Sähkökitara olkahihnassa lantion edessä: runko kahdesta pyöreästä kaaresta, kaula soittajan vasemmalle ylös
## (lepoasennossa hahmon vasen = -X, etu -Z), hihna olan yli. Kädet sovitetaan kaulalle ja kielille ensimmäisessä
## ruudussa (_fit_hands), kun luut ovat paikallaan. Basso pidempi kaula.
func _guitar(c: Node3D, col: Color, bass := false) -> void:
	var g := Node3D.new()
	g.name = "Kitara"
	var cyl := func(r: float, p: Vector3, cc: Color) -> void:
		var m := B.mesh(g, B.cyl(r, r, 0.045, 20), p, cc)
		m.rotation.x = PI / 2.0
	cyl.call(0.15, Vector3(0.04, -0.03, 0), col)
	cyl.call(0.12, Vector3(-0.1, 0.03, 0), col)
	B.mesh(g, B.boxm(Vector3(0.1, 0.12, 0.008)), Vector3(0.02, 0.0, -0.025), Color(0.95, 0.93, 0.88))  # suojalevy
	for k in 2:
		B.mesh(g, B.boxm(Vector3(0.025, 0.075, 0.008)), Vector3(-0.04 + k * 0.08, 0.0, -0.03), Color(0.1, 0.1, 0.1))
	B.mesh(g, B.boxm(Vector3(0.03, 0.08, 0.01)), Vector3(0.12, -0.02, -0.027), Color(0.15, 0.15, 0.15))  # talla
	var neck := 0.58 if bass else 0.46
	B.mesh(g, B.boxm(Vector3(neck, 0.045, 0.025)), Vector3(-0.2 - neck / 2.0, 0.03, -0.008), Color(0.25, 0.15, 0.08))
	B.mesh(g, B.boxm(Vector3(0.15, 0.06, 0.018)), Vector3(-0.2 - neck - 0.07, 0.03, -0.008), Color(0.1, 0.1, 0.1))
	B.tube(g, Vector3(-0.22, 0.05, 0.02), Vector3(0.05, 0.42, 0.1), 0.012, Color(0.1, 0.1, 0.1))  # hihna olalle
	g.rotation.z = deg_to_rad(-22.0)  # kaula (-X) nousee
	c.attach("pelvis", g, Vector3(0.03, 0.12, -0.2))
	c.set_meta("kitara", [g, neck])


## Kitaristin kädet: vasen kaulalle (otelauta, kolmannes kaulasta), oikea rungon päälle kielille.
func _fit_hands() -> void:
	for c: Node3D in [jonna, pete]:
		var m: Array = c.get_meta("kitara")
		var g: Node3D = m[0]
		var neck: float = m[1]
		var inv := c.global_transform.affine_inverse()
		var fret := inv * g.to_global(Vector3(-0.2 - neck * 0.45, 0.03, -0.05))
		var strum := inv * g.to_global(Vector3(0.02, 0.02, -0.07))
		c.set_ik("arm_l", "upperarm_l", "lowerarm_l", "hand_l", fret, inv * g.to_global(Vector3(-0.3, -0.35, 0.1)))
		c.set_ik("arm_r", "upperarm_r", "lowerarm_r", "hand_r", strum, inv * g.to_global(Vector3(0.35, 0.1, 0.2)))
