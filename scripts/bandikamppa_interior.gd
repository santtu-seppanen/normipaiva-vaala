extends Node3D
## Nurmikadun bändikämppä (#52): kaupungin sivistystoimen nuorisotila Nurmikadulla (Lehtikangas), joka oli Kajaanin
## bändien päämaja noin kaksi vuosikymmentä (Yle 2012, Kainuun Sanomat 2006). Talo ei selvinnyt: pelissä Nurmikatu 3
## (arvaus, V-125). Kaupunki antoi tilat ilmaiseksi, soittimia sai säilyttää ja harjoitusvuorot varattiin listasta.
## Sisäkuvia ei ole: asu on arvio (kellarimainen harjoitushuone: maalattu tiili, munakennolevyt, matot, rumpusetti, vahvistimet,
## sohva, kaapelikela pöytänä, julisteet). Kalusteet: sisustus.gd, kalusteet.gd, ravintola.gd, soittimet.gd. Bändi Routasielu on keksitty (ei oikeaa bändiä).
## Paikallinen +Z = ovi (matala etuseinä kävelykameraa varten), -Z = takaseinä, jonka edessä rumpusetti (soittaja katsoo
## +Z). main.gd: tila "in_bandi"; bändi -> keskustelu, lista -> varauslista, rummut -> rumpu_game.gd, ovi -> ulos.

const B := preload("res://scripts/build.gd")
const Kyltit := preload("res://scripts/kyltit.gd")
const Juomat := preload("res://scripts/juomat.gd")
const Kipsi := preload("res://scripts/kipsi.gd")
const Looks := preload("res://scripts/looks.gd")
const Pose := preload("res://scripts/pose.gd")
const Walker := preload("res://scripts/player_walker.gd")
const K := preload("res://scripts/kalusteet.gd")
const S := preload("res://scripts/sisustus.gd")
const Ravintola := preload("res://scripts/ravintola.gd")
const Soittimet := preload("res://scripts/soittimet.gd")
const Kaljakori := preload("res://scripts/kaljakori.gd")
const Ote := preload("res://scripts/ote.gd")

const HALF := Vector2(4.5, 3.6)
const WALL_H := 2.5
const SISA := Vector2(4.4, 3.5)  # seinien sisäpinnat
const IKKUNA_Z := 2.95  # kellarin ikkuna vasemmalla seinällä
const ETEEN := Vector3(0, 0, 1)
const VAS := Vector3(1, 0, 0)  # vasemman seinän esineiden etu
const OIK := Vector3(-1, 0, 0)
const KIT := Vector3(0.0, 0, -2.0)  # rumpusetin keskikohta (bassorumpu); jakkara takana -Z
const THRONE := Vector3(0.0, 0.5, -2.95)  # rumpujakkaran istuinpinta, soittaja katsoo +Z
const SNARE := Vector3(0.34, 0.72, -2.5)  # virvelin kalvon keskikohta (soittajan vasemmalla: +X, koska hän katsoo +Z)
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
const KAPULA := 0.25  # rumpukapula otteesta kärkeen
const KAPULA_R := 0.008
var _sticks: Array[Node3D] = []
var _ikkunat: Array = []


func ensure_built() -> void:
	if built:
		return
	built = true
	_build_room()
	_build_gear()
	S.yhdista(self)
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
	S.paivita_taivas(_ikkunat, S.kello_min(self))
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
		# Kapula -Z-akselillaan, ote origossa: drum_pose asettaa sen joka ruutu rummun mukaan ja käsi tarttuu siihen (Ote.tartu).
		for k in 2:
			var st := Node3D.new()
			st.name = "Kapula%d" % k
			add_child(st)
			B.tube(st, Vector3(0, 0, 0.1), Vector3(0, 0, -KAPULA + 0.005), KAPULA_R, Color(0.86, 0.72, 0.5))
			B.mesh(st, B.sphere(0.011, 8), Vector3(0, 0, -KAPULA), Color(0.9, 0.78, 0.58))
			_sticks.append(st)
	me_drum.visible = true
	for st in _sticks:
		st.visible = true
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
	for st in _sticks:
		st.visible = false
	me_drum.clear_ik()
	busy = false
	walker.visible = true
	walker.position = spots.rummut[0]
	walker.activate()
	block_interact()


## Kädet lyönnin vaiheeseen: sn ja hh 0..1 (1 = kapula kalvossa / lautasessa, 0 = koholla). Oikea käsi virvelille ja vasen
## hi-hatille (avokätinen soitto): ristiin lyödessä oikea käsi ei yllä hi-hatille, vaan nivelrajat pysäyttävät sen syliin.
## Osumakohdat ja kyynärpään vihjeet on haettu mittaamalla: ote pysyy ja oikea kyynärvarsi kulkee 8 cm vatsan edessä.
func drum_pose(sn: float, hh: float) -> void:
	if me_drum == null or _sticks.size() < 2:
		return
	_kapula(0, "_r", SNARE + Vector3(-0.07, 0.012, 0.04), Vector3(0.3, -0.28, 0.93), 1.0 - sn, Vector3(-0.45, 0.6, -2.8))
	_kapula(1, "_l", HIHAT + Vector3(-0.09, 0.03, -0.06), Vector3(-0.1, -0.25, 0.96), 1.0 - hh, Vector3(0.5, 0.7, -3.15))


## Yksi kapula: karki = osumakohta, suunta = kädestä kärkeen osuessa, nosto 0..1 (kapula kääntyy ranteesta ylös), vihje = kyynärpää.
func _kapula(k: int, lr: String, karki: Vector3, suunta: Vector3, nosto: float, vihje: Vector3) -> void:
	var ote := karki - suunta.normalized() * KAPULA + Vector3(0, 0.03 * nosto, 0)
	var d := (karki + Vector3(0, 0.03 + 0.13, 0) * nosto - ote).normalized()
	var st := _sticks[k]
	st.transform = Transform3D(Basis.looking_at(d, Vector3.UP), ote)
	var inv := me_drum.transform.affine_inverse()
	var olka := Vector3(-0.17 if lr == "_r" else 0.17, 1.05, THRONE.z)
	Ote.tartu(me_drum, lr, KAPULA_R, inv * ote, inv.basis * d, inv.basis * Vector3.DOWN, inv.basis * (ote - olka), inv * vihje)


## Osuman tärähdys: "snare", "hihat" tai "kick".
func shake(kind: String) -> void:
	_shake[kind] = 0.12


func _process(delta: float) -> void:
	if not built:
		return
	if active:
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

## Kellarihuone: maalattu tiiliseinä kahdessa värissä, maalattu betonilattia, munakennot takana ja sivuilla, putket, pieni kellarin
## ikkuna ja patteri sohvan jatkona, ovi matalassa etuseinässä.
func _build_room() -> void:
	var tiili := K.tapetti(Color(0.74, 0.71, 0.63), Color(0.66, 0.63, 0.56), Color(0.58, 0.56, 0.5), 5, 0.27, 0.6, 1.02, Color(0.32, 0.41, 0.38))
	var ik := Vector4(IKKUNA_Z, 0.9, 1.72, 0.46)  # z, leveys, alareuna, korkeus
	S.huone(self, SISA, WALL_H, K.lattia(0, Color(0.44, 0.44, 0.42), Color(0.33, 0.33, 0.32), 0.5), tiili, {
		"vasen": [[ik.x + SISA.y - ik.y / 2.0, ik.x + SISA.y + ik.y / 2.0, ik.z, ik.z + ik.w]],
		"etu": [[2.6 + SISA.x, 4.0 + SISA.x, 0.0, 0.0]]}, Color(0.2, 0.22, 0.22), S.ETU_H, 0.07)
	S.aseta(self, S.etuovi(1.4, Color(0.3, 0.33, 0.34), "NURMIKADULLE"), Vector3(3.3, 0, SISA.y), Vector3(0, 0, -1))
	var ikk := S.ikkuna(ik.y, ik.w, 2, 1, Color(0.86, 0.85, 0.8))
	S.aseta(self, ikk, Vector3(-SISA.x, ik.z, ik.x), VAS)
	_ikkunat.append(ikk)
	S.aseta(self, K.patteri(0.9, true), Vector3(-SISA.x, 0, 2.95), VAS)
	# Katto näkyy vain alhaalta (yksipuolinen), pelikamera katsoo sen läpi.
	var ceil := MeshInstance3D.new()
	var cq := QuadMesh.new()
	cq.size = HALF * 2.0
	ceil.mesh = cq
	ceil.position = Vector3(0, WALL_H, 0)
	ceil.rotation_degrees.x = 90.0
	ceil.material_override = B.mat(Color(0.62, 0.6, 0.56))
	ceil.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(ceil)
	_munakennot()
	# Putket takaseinän yläreunassa ja nurkassa: kaksi lämpöputkea, viemäri ja kannakkeet.
	var valk := K.emali(Color(0.8, 0.78, 0.71))
	for q: Array in [[2.42, 0.022, 0.06], [2.345, 0.022, 0.06]]:
		K.putki(self, Vector3(-SISA.x + 0.05, q[0], -SISA.y + q[2]), Vector3(SISA.x - 0.14, q[0], -SISA.y + q[2]), q[1], valk, 14)
	K.putki(self, Vector3(SISA.x - 0.09, 0, -SISA.y + 0.09), Vector3(SISA.x - 0.09, WALL_H, -SISA.y + 0.09), 0.055, K.emali(Color(0.5, 0.5, 0.48)), 20)
	var e := S.Era.new()
	for k in 5:
		e.laatikko(Vector3(0.025, 0.14, 0.09), Vector3(-3.8 + k * 1.85, 2.385, -SISA.y + 0.045), Color(0.5, 0.5, 0.48))
	for y: float in [0.5, 1.9]:
		e.lierio(0.064, 0.064, 0.06, Vector3(SISA.x - 0.09, y, -SISA.y + 0.09), Color(0.42, 0.42, 0.4), Vector3.ZERO, 20)
	e.valmis(self, "Putkien kannakkeet")
	# Loisteputket sivuseinillä, yleisvalo ja lämmin kohdevalo rumpujen päällä.
	S.aseta(self, S.loisteputki(1.25), Vector3(-SISA.x, 2.38, 0.9), VAS)
	S.aseta(self, S.loisteputki(1.25), Vector3(SISA.x, 2.38, 1.5), OIK)
	for lp: Vector3 in [Vector3(-2.2, 2.2, 1.2), Vector3(2.2, 2.2, 1.2), Vector3(0, 2.2, -1.0)]:
		S.valo(self, lp, Color(1.0, 0.95, 0.85), 0.6, 6.0)
	var spot_l := SpotLight3D.new()
	spot_l.position = Vector3(0, 2.4, -0.6)
	spot_l.rotation_degrees.x = -60.0
	spot_l.spot_range = 4.0
	spot_l.spot_angle = 45.0
	spot_l.light_energy = 1.0
	spot_l.light_color = Color(1.0, 0.85, 0.65)
	add_child(spot_l)
	# Rumpumatto (kulunut itämainen) ja räsymatto sohvan edessä.
	_itamainen(Vector3(0, 0, -2.3), Vector2(2.4, 1.95))
	S.aseta(self, K.rasymatto(Vector2(2.1, 1.5), Color(0.5, 0.3, 0.2), Color(0.28, 0.36, 0.42), Color(0.76, 0.68, 0.5)), Vector3(-2.75, 0, 1.4))
	_julisteet()
	_varauslista(Vector3(SISA.x, 1.5, 1.6))
	S.aseta(self, S.sahko(0), Vector3(SISA.x, 1.1, 2.62), OIK)
	S.aseta(self, S.sahko(1), Vector3(SISA.x, 0.3, 0.7), OIK)
	S.aseta(self, S.sammutin(), Vector3(SISA.x, 0.6, 3.1), OIK)
	S.aseta(self, S.roskakori(0), Vector3(4.1, 0, 0.35))
	_jouluvalot()


## Munakennolevyt oikeina 30 × 30 cm:n kennoina: pahvin sävy vaihtelee, muutama on irronnut tai vinossa. Kuopat tekee varjostin.
func _munakennot() -> void:
	var e := S.Era.new()
	var rng := RandomNumberGenerator.new()
	rng.seed = 52
	var a := 0.3
	for q: Array in [[Vector3(-4.2, 0.24, -SISA.y), Vector3(1, 0, 0), 28, 7], [Vector3(-SISA.x, 0.24, -3.45), Vector3(0, 0, 1), 19, 7],
			[Vector3(SISA.x, 0.24, -3.15), Vector3(0, 0, 1), 11, 7]]:
		var u: Vector3 = q[1]
		var n := ETEEN if u.x > 0.5 else (OIK if q[0].x > 0.0 else VAS)
		for i in int(q[2]):
			for j in int(q[3]):
				if rng.randf() < 0.025:
					continue
				var c: Color = [Color(0.5, 0.48, 0.44), Color(0.54, 0.5, 0.43), Color(0.45, 0.46, 0.46), Color(0.42, 0.47, 0.42)][rng.randi_range(0, 3) if rng.randf() < 0.5 else 0]
				c = c.darkened(rng.randf_range(0.0, 0.14))
				var p: Vector3 = q[0] + u * (i + 0.5) * a + Vector3(0, (j + 0.5) * a, 0) + n * 0.02
				var kb := Basis(n, deg_to_rad(rng.randf_range(-1.6, 1.6) + (7.0 if rng.randf() < 0.02 else 0.0))) * Basis(Vector3.UP.cross(n), Vector3.UP, n)
				e.b.add(B.boxm(Vector3(a - 0.006, a - 0.006, 0.036)), Transform3D(kb, p), c)
	e.valmis(self, "Munakennot", _foam_material())


## Munakenno: kohoumat 5 cm:n välein molempiin suuntiin, normaali kallistetaan pinnassa ja kuopat tummennetaan. Väri pisteväreistä.
func _foam_material() -> ShaderMaterial:
	var sh := Shader.new()
	sh.code = """shader_type spatial;
varying vec3 wp;
varying vec3 wn;
void vertex() { wp = VERTEX; wn = NORMAL; }
vec3 lin(vec3 c) { return OUTPUT_IS_SRGB ? c : pow(c, vec3(2.2)); }  // OpenGL (selain) ottaa värin sRGB:nä
void fragment() {
	vec3 an = abs(wn);
	vec2 q = an.z > 0.7 ? wp.xy : (an.x > 0.7 ? wp.zy : wp.xz);
	float f = 6.2831 / 0.05;
	float h = 0.5 + 0.5 * cos(q.x * f) * cos(q.y * f);
	vec2 g = vec2(-sin(q.x * f) * cos(q.y * f), -cos(q.x * f) * sin(q.y * f)) * 0.75;
	float kauko = clamp(1.6 - fwidth(q.x) * f * 0.45, 0.0, 1.0);
	g *= kauko;
	vec3 n = an.z > 0.7 ? normalize(wn - vec3(g, 0.0)) : (an.x > 0.7 ? normalize(wn - vec3(0.0, g.y, g.x)) : wn);
	NORMAL = normalize((VIEW_MATRIX * MODEL_MATRIX * vec4(n, 0.0)).xyz);
	ALBEDO = lin(COLOR.rgb) * mix(0.72, mix(0.42, 1.05, smoothstep(0.05, 0.75, h)), kauko);
	ROUGHNESS = 1.0;
	SPECULAR = 0.1;
}"""
	var m := ShaderMaterial.new()
	m.shader = sh
	return m


## Itämainen matto: kuviollinen pohja, kolme reunanauhaa ja hapsut päissä.
func _itamainen(at: Vector3, koko: Vector2) -> void:
	var n := Node3D.new()
	n.name = "Rumpumatto"
	S.aseta(self, n, at)
	var pun := Color(0.42, 0.1, 0.09)
	S.laatikko(n, Vector3(koko.x, 0.007, koko.y), Vector3(0, 0.0035, 0), K.kangas(pun, 4, Color(0.7, 0.52, 0.3), Color(0.13, 0.16, 0.28), 0.12, 0.5))
	var y := 0.007
	for r: Array in [[0.0, 0.05, Color(0.13, 0.13, 0.22)], [0.05, 0.13, Color(0.62, 0.46, 0.27)], [0.18, 0.03, Color(0.13, 0.13, 0.22)]]:
		var s: float = r[0]
		var w: float = r[1]
		var m := K.kangas(r[2], 2 if w > 0.1 else 5, Color(0.42, 0.1, 0.09), Color(0.16, 0.2, 0.3), 0.045, 0.4)
		for t: float in [-1.0, 1.0]:
			S.laatikko(n, Vector3(koko.x - 2.0 * s, 0.002, w), Vector3(0, y + 0.001, t * (koko.y / 2.0 - s - w / 2.0)), m)
			S.laatikko(n, Vector3(w, 0.002, koko.y - 2.0 * s - 2.0 * w), Vector3(t * (koko.x / 2.0 - s - w / 2.0), y + 0.001, 0), m)
	for t: float in [-1.0, 1.0]:
		S.laatikko(n, Vector3(0.05, 0.003, koko.y * 0.98), Vector3(t * (koko.x / 2.0 + 0.025), 0.0015, 0), K.pitsi(Color(0.8, 0.74, 0.6), 0.014))


## Keikkajulisteet vasemmalla seinällä kennojen päällä (keksityt keikat ja bändit) ja bändin lakana rumpujen takana.
func _julisteet() -> void:
	var x := -SISA.x + 0.04
	for q: Array in [["ROUTASIELU", Color(0.12, 0.1, 0.1), Color(0.95, 0.3, 0.2), 0, Vector2(0.56, 0.8), -2.5, 1.5, 1.5],
			["KAINUUN ROCK", Color(0.93, 0.78, 0.2), Color(0.97, 0.95, 0.9), 0, Vector2(0.5, 0.7), -1.82, 1.6, -2.0],
			["PAKKASYÖ", Color(0.16, 0.22, 0.46), Color(0.92, 0.95, 1.0), 0, Vector2(0.5, 0.72), -1.2, 1.5, 1.0],
			["KUOLLEET KÄRPÄSET", Color(0.2, 0.34, 0.2), Color(0.95, 0.92, 0.5), 0, Vector2(0.52, 0.7), -0.54, 1.62, 2.5]]:
		var j: Node3D = S.aseta(self, K.juliste(q[0], q[1], q[2], q[3], q[4]), Vector3(x, q[6], q[5]), VAS)
		j.rotate_object_local(Vector3(0, 0, 1), deg_to_rad(q[7]))
	# Lakana: maalattu bändin nimi, laskokset ja naulat yläkulmissa.
	var l := Node3D.new()
	l.name = "Lakana"
	S.aseta(self, l, Vector3(0, 1.98, -SISA.y + 0.05))
	S.laatikko(l, Vector3(2.3, 0.56, 0.006), Vector3(0, 0, 0.004), K.kangas(Color(0.86, 0.83, 0.75), 5, Color.WHITE, Color.BLACK, 0.05, 0.5))
	S.laatikko(l, Vector3(2.3, 0.02, 0.012), Vector3(0, 0.275, 0.006), K.kangas(Color(0.78, 0.75, 0.67), 5))
	var t := S.teksti(l, BAND.to_upper(), Vector3(0, -0.01, 0.0085), 40, Color(0.5, 0.07, 0.07))
	t.font = Kyltit.fontti("sivellin")  # pensselillä lakanaan
	S.sovita(t, 2.05)
	var e := S.Era.new()
	for s: float in [-1.0, 1.0]:
		e.lierio(0.012, 0.012, 0.012, Vector3(s * 1.12, 0.26, 0.012), Color(0.55, 0.55, 0.57), Vector3(90, 0, 0), 12)
		e.laatikko(Vector3(1.9, 0.022, 0.001), Vector3(0, s * 0.215, 0.0076), Color(0.5, 0.07, 0.07), Vector3(0, 0, s * 0.4))
	e.valmis(l, "Maalaus")


## Varauslista korkkitaululla: kaupungin lomake ruudukkoineen, viikon vuorot, avainnauha ja muistilaput.
func _varauslista(at: Vector3) -> void:
	var n := Node3D.new()
	n.name = "Varauslista"
	S.aseta(self, n, at, OIK)
	S.laatikko(n, Vector3(1.16, 0.86, 0.016), Vector3(0, 0, 0.008), K.kangas(Color(0.66, 0.47, 0.29), 0, Color(0.55, 0.38, 0.22), Color(0.42, 0.28, 0.16), 0.012))
	for s: float in [-1.0, 1.0]:
		S.puu(n, Vector3(1.2, 0.035, 0.026), Vector3(0, s * 0.43, 0.013), Color(0.62, 0.43, 0.25))
		S.puu(n, Vector3(0.035, 0.825, 0.026), Vector3(s * 0.5825, 0, 0.013), Color(0.62, 0.43, 0.25))
	var e := S.Era.new()
	var p := Vector3(-0.14, 0.0, 0.0175)
	var musta := Color(0.12, 0.13, 0.17)
	e.laatikko(Vector3(0.66, 0.74, 0.001), p, Color(0.96, 0.95, 0.9))
	e.laatikko(Vector3(0.6, 0.075, 0.001), p + Vector3(0, 0.255, 0.0006), Color(0.13, 0.32, 0.55))
	S.teksti(n, "KAJAANI · NUORISOTILA", p + Vector3(0, 0.33, 0.0015), 4, musta)
	S.teksti(n, "HARJOITUSVUOROT", p + Vector3(0, 0.255, 0.0022), 5, Color.WHITE)
	var rivit := [["MA", "17–20", "Pakkasyö"], ["TI", "18–21", "VARATTU"], ["KE", "17–22", "Routasielu"], ["TO", "18–21", "Kuolleet Kärpäset"], ["PE", "", "vapaa"],
		["LA", "", "keikkapäivä"], ["SU", "", "siivous!"]]
	for i in rivit.size():
		var y := 0.18 - i * 0.075
		e.laatikko(Vector3(0.6, 0.0025, 0.001), p + Vector3(0, y - 0.0375, 0.0006), Color(0.45, 0.48, 0.55))
		var kasin := Color(0.1, 0.16, 0.5) if i != 1 else Color(0.7, 0.12, 0.1)
		for s in 3:
			var l := S.teksti(n, rivit[i][s], p + Vector3([-0.285, -0.205, -0.055][s], y, 0.0015), 4, musta if s < 2 else kasin, "virallinen" if s < 2 else "kasin")
			l.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	for x: float in [-0.3, -0.215, -0.07, 0.3]:
		e.laatikko(Vector3(0.0025, 0.525, 0.001), p + Vector3(x, -0.045, 0.0006), Color(0.45, 0.48, 0.55))
	# Muistilaput: "SIIVOA JÄLKESI", vahtimestarin numero ja irrotettavat liuskat ("myydään basso").
	e.laatikko(Vector3(0.24, 0.17, 0.001), Vector3(0.4, 0.27, 0.0175), Color(0.97, 0.9, 0.45), Vector3(0, 0, -3))
	S.teksti(n, "SIIVOA\nJÄLKESI!", Vector3(0.4, 0.27, 0.019), 5, Color(0.7, 0.1, 0.08), "tussi").rotation.z = deg_to_rad(-3.0)
	e.laatikko(Vector3(0.22, 0.2, 0.001), Vector3(0.41, 0.02, 0.0175), Color(0.94, 0.94, 0.95), Vector3(0, 0, 2))
	S.teksti(n, "MYYDÄÄN\nBASSO 800 MK", Vector3(0.41, 0.05, 0.019), 3, musta, "kasin").rotation.z = deg_to_rad(2.0)
	for k in 7:
		if k != 2 and k != 5:
			e.laatikko(Vector3(0.026, 0.06, 0.001), Vector3(0.32 + k * 0.03, -0.108 + k * 0.001, 0.0177), Color(0.94, 0.94, 0.95))
	e.laatikko(Vector3(0.18, 0.13, 0.001), Vector3(0.4, -0.27, 0.0175), Color(0.82, 0.92, 0.85), Vector3(0, 0, -4))
	for k in 4:
		e.laatikko(Vector3(0.13 - 0.02 * (k % 2), 0.005, 0.001), Vector3(0.4, -0.235 - k * 0.022, 0.0187), Color(0.25, 0.25, 0.4), Vector3(0, 0, -4))
	for q: Array in [[p + Vector3(-0.3, 0.35, 0), 0], [p + Vector3(0.3, 0.35, 0), 1], [Vector3(0.4, 0.34, 0.0175), 2], [Vector3(0.41, 0.108, 0.0175), 0], [Vector3(0.4, -0.215, 0.0175), 1]]:
		e.pallo(0.009, q[0] + Vector3(0, 0, 0.004), [Color(0.8, 0.12, 0.1), Color(0.12, 0.3, 0.7), Color(0.1, 0.5, 0.25)][q[1]], Vector3(1, 1, 0.7))
	e.valmis(n, "Laput")


## Jouluvalot takaseinän yläreunassa: roikkuva vihreä johto ja värilliset kynttilälamput.
func _jouluvalot() -> void:
	var pts: Array[Vector3] = []
	var varit := [Color(1.0, 0.25, 0.15), Color(1.0, 0.75, 0.2), Color(0.25, 0.8, 0.35), Color(0.3, 0.5, 1.0)]
	for i in 49:
		var u := i / 48.0
		pts.append(Vector3(-4.1 + u * 7.9, 2.27 - 0.1 * absf(sin(u * PI * 5.0)), -SISA.y + 0.075))
	K.putkiketju(self, pts, 0.004, B.mat(Color(0.08, 0.22, 0.12)), 6)
	for k in 4:
		var m := K.hehku(varit[k], 1.6)
		for i in range(1 + k * 2, 48, 8):
			S.osa(self, B.cyl(0.004, 0.011, 0.045, 10), pts[i] + Vector3(0, -0.024, 0.006), m, Vector3(180, 0, 0))


# --- Soittimet ------------------------------------------------------------------------------------------------------

func _build_gear() -> void:
	_rumpusetti()
	# Vahvistimet: kitaran nuppi ja kaappi vasemmalla, basson iso kaappi oikealla, laulukaiutin nurkassa.
	S.aseta(self, Soittimet.vahvistin(Vector3(0.62, 0.5, 0.3), "KAJO"), Vector3(-2.3, 0, -2.95))
	S.aseta(self, Soittimet.vahvistin(Vector3(0.6, 0.9, 0.4), "KAJO"), Vector3(2.2, 0, -2.85))
	S.aseta(self, Ravintola.kaiutin(Vector3(0.45, 0.85, 0.4)), Vector3(3.75, 0, -2.85), Vector3(-0.35, 0, 1).normalized())
	S.aseta(self, Ravintola.mikrofoni(1.5, Vector3(0.5, 0, -1.5)), Vector3(1.4, 0, -1.0))
	# Johdot lattialla: kitara, basso ja jatkojohto pistorasioineen, vyyhti vahvistimen vieressä.
	var jm := B.mat(Color(0.05, 0.05, 0.055))
	for j: Array in [[Vector3(-2.2, 0.006, -2.75), Vector3(-1.6, 0.006, -1.45), 0.22], [Vector3(2.15, 0.006, -2.6), Vector3(1.65, 0.006, -1.55), -0.2],
			[Vector3(3.6, 0.006, -2.6), Vector3(3.95, 0.006, -1.5), 0.12]]:
		var pts: Array[Vector3] = []
		var sivu: Vector3 = (j[1] - j[0]).cross(Vector3.UP).normalized()
		for i in 15:
			var u := i / 14.0
			pts.append((j[0] as Vector3).lerp(j[1], u) + sivu * sin(u * TAU) * j[2])
		K.putkiketju(self, pts, 0.005, jm, 6)
	for k in 4:
		var tor := TorusMesh.new()
		tor.inner_radius = 0.1 + 0.008 * (k % 2)
		tor.outer_radius = tor.inner_radius + 0.011
		tor.rings = 32
		tor.ring_segments = 8
		S.osa(self, tor, Vector3(-1.72 + 0.006 * k, 0.006 + k * 0.009, -3.05), jm)
	S.laatikko(self, Vector3(0.3, 0.035, 0.055), Vector3(2.85, 0.018, -2.2), K.emali(Color(0.92, 0.91, 0.86)), Vector3(0, 24, 0))
	for k in 4:
		S.osa(self, B.cyl(0.018, 0.018, 0.002, 16), Vector3(2.85, 0.036, -2.2) + Basis(Vector3.UP, deg_to_rad(24.0)) * Vector3(-0.105 + k * 0.07, 0, 0), B.mat(Color(0.55, 0.54, 0.5)))
	_varakitara(Vector3(-3.55, 0, -2.95))
	_kitaralaukku(Vector3(-4.22, 0, -1.6))
	_mikserihylly()
	_oleskelu()


## Rumpusetti: helmiäisviininpunaiset kuoret, vanteet, kiristysruuvit, kalvot, telineet, pedaalit ja jakkara. drums-solmut tärähtävät
## osumasta (shake), joten ne ja niiden osat jäävät erilleen ryhmityksestä (meta liikkuu).
func _rumpusetti() -> void:
	var kuori := StandardMaterial3D.new()
	kuori.albedo_color = Color(0.42, 0.04, 0.06)
	kuori.metallic = 0.35
	kuori.roughness = 0.28
	kuori.clearcoat_enabled = true
	kuori.clearcoat = 0.7
	var kromi := K.kromi()
	var kalvo := B.mat(Color(0.92, 0.91, 0.87))
	var kick := Node3D.new()
	kick.name = "Bassorumpu"
	add_child(kick)
	kick.position = KIT + Vector3(0, 0.3, 0)
	kick.set_meta("base", kick.position)
	kick.set_meta("liikkuu", true)
	S.osa(kick, B.cyl(0.28, 0.28, 0.4, 48), Vector3.ZERO, kuori, Vector3(90, 0, 0))
	for s: float in [-1.0, 1.0]:
		var tor := TorusMesh.new()
		tor.inner_radius = 0.268
		tor.outer_radius = 0.3
		tor.rings = 48
		tor.ring_segments = 12
		S.osa(kick, tor, Vector3(0, 0, s * 0.2), K.emali(Color(0.1, 0.03, 0.03)), Vector3(90, 0, 0)).scale = Vector3(1, 1.5, 1)
		S.osa(kick, B.cyl(0.272, 0.272, 0.008, 48), Vector3(0, 0, s * 0.206), kalvo, Vector3(90, 0, 0))
		for i in 8:
			var a := TAU * (i + 0.5) / 8.0
			var o := Vector3(cos(a), sin(a), 0)
			S.laatikko(kick, Vector3(0.05, 0.02, 0.03), o * 0.3 + Vector3(0, 0, s * 0.205), kromi, Vector3(0, 0, rad_to_deg(a)))
			S.laatikko(kick, Vector3(0.022, 0.026, 0.06), o * 0.289 + Vector3(0, 0, s * 0.09), kromi, Vector3(0, 0, rad_to_deg(a)))
			S.osa(kick, B.cyl(0.0035, 0.0035, 0.1, 8), o * 0.303 + Vector3(0, 0, s * 0.15), kromi, Vector3(90, 0, 0))
	# Etukalvo: painettu nimi, rengasraita ja mikrofonireikä.
	var logo := S.teksti(kick, BAND.to_upper(), Vector3(0, 0.035, 0.2115), 48, Color(0.1, 0.1, 0.1), "sivellin")
	logo.pixel_size = 0.0014
	S.osa(kick, B.cyl(0.05, 0.05, 0.002, 28), Vector3(0.13, -0.14, 0.2105), B.mat(Color(0.03, 0.03, 0.03)), Vector3(90, 0, 0))
	var reika := TorusMesh.new()
	reika.inner_radius = 0.047
	reika.outer_radius = 0.057
	S.osa(kick, reika, Vector3(0.13, -0.14, 0.211), kromi, Vector3(90, 0, 0)).scale = Vector3(1, 0.4, 1)
	for sx: float in [-1.0, 1.0]:
		K.putki(kick, Vector3(sx * 0.23, -0.14, 0.12), Vector3(sx * 0.36, -0.292, 0.2), 0.008, kromi, 10)
		S.osa(kick, B.sphere(0.014, 12), Vector3(sx * 0.36, -0.287, 0.2), Ravintola.musta(0.6))
	drums["kick"] = kick
	# Poljin: jalkalevy, ketju, nuija.
	var pz := KIT.z - 0.24
	S.laatikko(self, Vector3(0.09, 0.012, 0.27), Vector3(0, 0.055, pz - 0.17), K.rosteri(Color(0.6, 0.61, 0.63)), Vector3(12, 0, 0))
	S.laatikko(self, Vector3(0.1, 0.012, 0.32), Vector3(0, 0.014, pz - 0.15), K.rosteri(Color(0.45, 0.46, 0.48)))
	for sx: float in [-1.0, 1.0]:
		K.putki(self, Vector3(sx * 0.055, 0.02, pz), Vector3(sx * 0.055, 0.17, pz), 0.008, kromi, 10)
	K.putki(self, Vector3(-0.065, 0.17, pz), Vector3(0.065, 0.17, pz), 0.007, kromi, 10)
	K.putki(self, Vector3(0, 0.17, pz), Vector3(0, 0.32, pz - 0.03), 0.004, kromi, 8)
	S.osa(self, B.cyl(0.024, 0.024, 0.045, 18), Vector3(0, 0.32, pz - 0.03), K.kangas(Color(0.85, 0.82, 0.74), 5), Vector3(90, 0, 0))
	K.putki(self, Vector3(0, 0.17, pz + 0.012), Vector3(0, 0.08, pz - 0.05), 0.004, Ravintola.musta(0.4), 6)
	# Virveli, tom, lattiatomi.
	drums["snare"] = _rumpu("Virveli", SNARE, 0.18, 0.14, K.kromi(), kalvo)
	drums["tom"] = _rumpu("Tomi", KIT + Vector3(0.15, 0.78, 0.0), 0.14, 0.18, kuori, kalvo)
	drums["floor"] = _rumpu("Lattiatomi", Vector3(-0.52, 0.5, -2.55), 0.21, 0.36, kuori, kalvo)
	K.putki(self, KIT + Vector3(0.0, 0.56, 0.0), KIT + Vector3(0.0, 0.72, 0.0), 0.013, kromi, 12)
	K.putki(self, KIT + Vector3(0.0, 0.7, 0.0), KIT + Vector3(0.1, 0.68, 0.0), 0.01, kromi, 12)
	_kolmijalka(Vector3(SNARE.x, 0, SNARE.z), 0.5, 0.26, 0.4)
	for k in 3:  # virvelin kori
		var a := k * TAU / 3.0 + 0.5
		K.putki(self, Vector3(SNARE.x, 0.5, SNARE.z), SNARE + Vector3(sin(a) * 0.175, -0.145, cos(a) * 0.175), 0.006, kromi, 8)
		S.osa(self, B.sphere(0.012, 10), SNARE + Vector3(sin(a) * 0.182, -0.14, cos(a) * 0.182), Ravintola.musta(0.7))
		var b := k * TAU / 3.0 + 0.3
		var j := Vector3(-0.52 + sin(b) * 0.226, 0, -2.55 + cos(b) * 0.226)
		K.putki(self, j + Vector3(0, 0.34, 0), j + Vector3(0, 0.012, 0), 0.007, kromi, 10)
		S.laatikko(self, Vector3(0.028, 0.06, 0.028), j + Vector3(0, 0.3, 0), kromi, Vector3(0, rad_to_deg(b), 0))
		S.osa(self, B.sphere(0.014, 10), j + Vector3(0, 0.012, 0), Ravintola.musta(0.7))
	# Lautaset: hi-hat, ride ja crash.
	drums["hihat"] = _lautanen("Hihat", HIHAT, 0.17, true, 0.0)
	drums["ride"] = _lautanen("Ride", RIDE, 0.25, false, 7.0)
	_lautanen("Crash", Vector3(0.35, 1.25, -1.95), 0.21, false, 12.0)
	S.laatikko(self, Vector3(0.085, 0.012, 0.26), Vector3(HIHAT.x, 0.05, HIHAT.z - 0.15), K.rosteri(Color(0.6, 0.61, 0.63)), Vector3(11, 0, 0))
	# Jakkara: pyöreä musta istuin ja kolmijalka.
	S.osa(self, B.cyl(0.165, 0.175, 0.055, 32), THRONE - Vector3(0, 0.045, 0), Ravintola.paallinen(Color(0.07, 0.07, 0.075)))
	var tyyny := S.osa(self, B.sphere(0.172, 28), THRONE - Vector3(0, 0.022, 0), Ravintola.paallinen(Color(0.07, 0.07, 0.075)))
	tyyny.scale = Vector3(1, 0.13, 1)
	_kolmijalka(Vector3(THRONE.x, 0, THRONE.z), THRONE.y - 0.07, 0.24, 0.27, 0.014)
	# Kapulapussi lattiatomissa ja vesipullo jakkaran vieressä.
	S.laatikko(self, Vector3(0.012, 0.3, 0.11), Vector3(-0.755, 0.32, -2.55), K.kangas(Color(0.1, 0.1, 0.11), 5))
	for k in 5:
		K.putki(self, Vector3(-0.765, 0.3, -2.585 + k * 0.017), Vector3(-0.772, 0.53 + 0.012 * (k % 3), -2.595 + k * 0.022), 0.0065, B.mat(Color(0.86, 0.72, 0.5)), 8)
		S.osa(self, B.sphere(0.0075, 8), Vector3(-0.772, 0.532 + 0.012 * (k % 3), -2.595 + k * 0.022), B.mat(Color(0.9, 0.78, 0.58)))


## Rumpu: c = yläkalvon keskikohta. Kuori, vanteet, kiristysruuvit ja lyönnistä harmaantunut kalvo.
func _rumpu(nimi: String, c: Vector3, r: float, syv: float, kuori: Material, kalvo: Material) -> Node3D:
	var d := Node3D.new()
	d.name = nimi
	add_child(d)
	d.position = c
	d.set_meta("base", c)
	d.set_meta("liikkuu", true)
	var kromi := K.kromi()
	S.osa(d, B.cyl(r, r, syv, 40), Vector3(0, -syv / 2.0 - 0.004, 0), kuori)
	S.osa(d, B.cyl(r - 0.002, r - 0.002, 0.004, 40), Vector3(0, -0.002, 0), kalvo)
	S.osa(d, B.cyl(r * 0.42, r * 0.42, 0.0012, 28), Vector3(0.01, 0.0005, 0.012), B.mat(Color(0.8, 0.79, 0.75)))
	for y: float in [0.0, -syv]:
		var tor := TorusMesh.new()
		tor.inner_radius = r - 0.004
		tor.outer_radius = r + 0.012
		tor.rings = 40
		tor.ring_segments = 10
		S.osa(d, tor, Vector3(0, y, 0), kromi)
	for i in 8:
		var a := TAU * i / 8.0
		var o := Vector3(cos(a), 0, sin(a))
		S.laatikko(d, Vector3(0.018, minf(syv * 0.4, 0.07), 0.018), o * (r + 0.006) + Vector3(0, -syv / 2.0, 0), kromi, Vector3(0, -rad_to_deg(a), 0))
		S.osa(d, B.cyl(0.003, 0.003, syv + 0.016, 8), o * (r + 0.012) + Vector3(0, -syv / 2.0 + 0.002, 0), kromi)
		S.osa(d, B.cyl(0.0055, 0.0055, 0.01, 8), o * (r + 0.012) + Vector3(0, 0.009, 0), kromi)
	return d


## Lautanen: kartiomainen levy, kupu, huopa ja siipimutteri kallistettuna; teline erikseen.
func _lautanen(nimi: String, c: Vector3, r: float, hattu: bool, kallistus: float) -> Node3D:
	var d := Node3D.new()
	d.name = nimi
	add_child(d)
	d.position = c
	d.set_meta("base", c)
	d.set_meta("cymbal", true)
	d.set_meta("liikkuu", true)
	var k := Node3D.new()
	k.rotation_degrees.x = -kallistus
	d.add_child(k)
	var pronssi := StandardMaterial3D.new()
	pronssi.albedo_color = Color(0.8, 0.62, 0.27)
	pronssi.metallic = 0.75
	pronssi.roughness = 0.3
	var kromi := K.kromi()
	S.osa(k, B.cyl(r * 0.27, r, 0.014, 56), Vector3(0, 0.0, 0), pronssi)
	S.osa(k, B.cyl(r * 0.12, r * 0.27, 0.014, 40), Vector3(0, 0.014, 0), pronssi)
	for q in 4:  # sorvausurat
		var tor := TorusMesh.new()
		var rr := r * (0.4 + q * 0.16)
		tor.inner_radius = rr - 0.0012
		tor.outer_radius = rr + 0.0012
		tor.rings = 48
		tor.ring_segments = 6
		S.osa(k, tor, Vector3(0, 0.0075 - 0.014 * (rr / r - 0.27) / 0.73 - 0.0006, 0), B.mat(Color(0.5, 0.36, 0.13)))
	if hattu:
		S.osa(k, B.cyl(r, r * 0.27, 0.014, 56), Vector3(0, -0.028, 0), pronssi)
		S.osa(k, B.cyl(r * 0.27, r * 0.12, 0.014, 40), Vector3(0, -0.042, 0), pronssi)
	S.osa(k, B.cyl(0.014, 0.014, 0.012, 16), Vector3(0, 0.027, 0), B.mat(Color(0.35, 0.34, 0.33)))
	S.osa(k, B.cyl(0.005, 0.005, 0.05 if not hattu else 0.12, 10), Vector3(0, 0.045 if not hattu else 0.08, 0), kromi)
	S.laatikko(k, Vector3(0.034, 0.012, 0.005), Vector3(0, 0.043, 0), kromi)
	_kolmijalka(Vector3(c.x, 0, c.z), c.y - (0.05 if hattu else 0.02), 0.3, 0.26, 0.011)
	return d


## Rumputelineen jalusta: kaksiosainen putki siipiruuvilla ja kolme jalkaa kumitassuineen. at lattialla, h = putken yläpää.
func _kolmijalka(at: Vector3, h: float, jalan_y: float, sade: float, r := 0.011) -> void:
	var kromi := K.kromi()
	K.putki(self, at + Vector3(0, 0.09, 0), at + Vector3(0, h * 0.62, 0), r * 1.25, kromi, 14)
	K.putki(self, at + Vector3(0, h * 0.6, 0), at + Vector3(0, h, 0), r * 0.8, kromi, 12)
	S.osa(self, B.cyl(r * 1.7, r * 1.7, 0.03, 16), at + Vector3(0, h * 0.62, 0), Ravintola.musta(0.4))
	S.laatikko(self, Vector3(0.036, 0.012, 0.006), at + Vector3(0.026, h * 0.62, 0), kromi)
	S.osa(self, B.cyl(r * 1.8, r * 1.8, 0.028, 16), at + Vector3(0, jalan_y, 0), kromi)
	S.osa(self, B.cyl(r * 1.7, r * 1.7, 0.02, 16), at + Vector3(0, 0.1, 0), kromi)
	for k in 3:
		var a := k * TAU / 3.0 + at.x * 3.0
		var o := Vector3(sin(a), 0, cos(a))
		K.putki(self, at + o * r + Vector3(0, jalan_y, 0), at + o * sade + Vector3(0, 0.014, 0), r * 0.62, kromi, 10)
		K.putki(self, at + o * r + Vector3(0, 0.1, 0), at + o * sade * 0.52 + Vector3(0, jalan_y * 0.5 + 0.005, 0), r * 0.42, kromi, 8)
		S.osa(self, B.sphere(0.013, 10), at + o * sade + Vector3(0, 0.013, 0), Ravintola.musta(0.7))


## Varakitara A-telineessä vahvistimen vieressä.
func _varakitara(at: Vector3) -> void:
	var n := Node3D.new()
	n.name = "Kitarateline"
	S.aseta(self, n, at, Vector3(0.3, 0, 1).normalized())
	var g := Soittimet.sahkokitara(1, Color(0.62, 0.32, 0.08), false, Color(0.08, 0.07, 0.06))
	n.add_child(g)
	g.position = Vector3(0, 0.37, 0.02)
	g.rotation_degrees.x = -13.0
	var m := Ravintola.musta(0.5)
	K.putki(n, Vector3(0, 0.02, -0.2), Vector3(0, 0.72, -0.1), 0.01, m, 10)
	K.putki(n, Vector3(0, 0.72, -0.1), Vector3(0, 0.72, -0.075), 0.01, m, 10)
	for s: float in [-1.0, 1.0]:
		K.putki(n, Vector3(0, 0.3, -0.16), Vector3(s * 0.2, 0.012, 0.13), 0.009, m, 10)
		K.putki(n, Vector3(s * 0.09, 0.16, -0.02), Vector3(s * 0.09, 0.16, 0.12), 0.01, m, 10)
		K.putki(n, Vector3(s * 0.09, 0.16, 0.12), Vector3(s * 0.09, 0.2, 0.13), 0.01, m, 10)
		K.putki(n, Vector3(0, 0.2, -0.17), Vector3(s * 0.09, 0.16, -0.02), 0.009, m, 10)
	S.este(n, Vector3(0.4, 1.0, 0.36), Vector3(0, 0.5, -0.02))


## Kitaralaukku vasenta seinää vasten: muotoiltu musta kova laukku, reunanauha, lukot, kahva ja tarrat.
func _kitaralaukku(at: Vector3) -> void:
	var n := Node3D.new()
	n.name = "Kitaralaukku"
	S.aseta(self, n, at, VAS)
	n.rotate_object_local(Vector3(1, 0, 0), deg_to_rad(-7.0))
	var rk := Soittimet._sulava([Vector2(0.0, 0.0), Vector2(0.17, 0.02), Vector2(0.215, 0.16), Vector2(0.17, 0.31), Vector2(0.175, 0.42), Vector2(0.1, 0.52), Vector2(0.075, 0.75),
		Vector2(0.085, 1.0), Vector2(0.05, 1.07), Vector2(-0.05, 1.07), Vector2(-0.085, 1.0), Vector2(-0.075, 0.75), Vector2(-0.1, 0.52), Vector2(-0.175, 0.42), Vector2(-0.17, 0.31),
		Vector2(-0.215, 0.16), Vector2(-0.17, 0.02)], 4)
	S.osa(n, Soittimet.levy(rk, 0.1, 0.012), Vector3(0, 0, 0), B.mat(Color(0.07, 0.07, 0.075)))
	var e := S.Era.new()
	for i in rk.size():
		var a: Vector2 = rk[i]
		var b: Vector2 = rk[(i + 1) % rk.size()]
		var d := b - a
		e.laatikko(Vector3(d.length() + 0.004, 0.006, 0.014), Vector3((a.x + b.x) / 2.0, (a.y + b.y) / 2.0, 0.0), Color(0.6, 0.6, 0.62), Vector3(0, 0, rad_to_deg(d.angle())))
	for q: Array in [[Vector2(0.21, 0.13), 90.0], [Vector2(0.168, 0.4), 80.0], [Vector2(0.078, 0.86), 88.0]]:
		e.laatikko(Vector3(0.04, 0.02, 0.05), Vector3(q[0].x, q[0].y, 0.012), Color(0.8, 0.68, 0.34), Vector3(0, 0, q[1]))
	for q: Array in [[Vector3(-0.05, 0.2, 0.0505), Vector3(0.14, 0.09, 0.001), Color(0.9, 0.75, 0.15), 12.0], [Vector3(0.07, 0.33, 0.0505), Vector3(0.1, 0.1, 0.001), Color(0.75, 0.12, 0.1), -9.0],
			[Vector3(0.01, 0.62, 0.0505), Vector3(0.09, 0.06, 0.001), Color(0.9, 0.9, 0.88), 80.0]]:
		e.laatikko(q[1], q[0], q[2], Vector3(0, 0, q[3]))
		e.laatikko((q[1] as Vector3) * Vector3(0.7, 0.24, 1.0), q[0] + Vector3(0, 0, 0.0007), Color(0.1, 0.1, 0.12), Vector3(0, 0, q[3]))
	e.valmis(n, "Heloja ja tarroja")
	K.putkiketju(n, [Vector3(0.165, 0.28, 0), Vector3(0.21, 0.29, 0), Vector3(0.215, 0.34, 0), Vector3(0.175, 0.36, 0)], 0.009, Ravintola.musta(0.5), 10)
	S.este(n, Vector3(0.42, 1.0, 0.12), Vector3(0, 0.5, 0))


## Matala hylly oikealla seinällä: mikseri, kasettimankka, kasetteja, johtoja ja kitaran kieliä.
func _mikserihylly() -> void:
	var z := -1.25
	var h := S.aseta(self, S.avohylly(1.15, 0.86, 0.38, 2, Color(0.55, 0.38, 0.22), Color(0.4, 0.26, 0.14), true), Vector3(SISA.x - 0.04, 0, z), OIK)
	var n := Node3D.new()
	n.name = "Mikseri ja mankka"
	S.aseta(self, n, Vector3(SISA.x - 0.04, 0.86, z), OIK)
	# Mikseri: vino paneeli, kuusi kanavaa säätimineen ja liukuineen.
	S.laatikko(n, Vector3(0.46, 0.06, 0.32), Vector3(-0.28, 0.035, 0.2), B.mat(Color(0.12, 0.12, 0.13)), Vector3(7, 0, 0))
	for s: float in [-1.0, 1.0]:
		S.puu(n, Vector3(0.018, 0.085, 0.33), Vector3(-0.28 + s * 0.238, 0.042, 0.2), Color(0.4, 0.22, 0.1))
	var e := S.Era.new()
	var kb := Basis(Vector3(1, 0, 0), deg_to_rad(7.0))
	var pala := func(koko: Vector3, q: Vector3, c: Color) -> void:
		e.b.add(B.boxm(koko), Transform3D(kb, Vector3(-0.28, 0.035, 0.2) + kb * q), c)
	for k in 7:
		var x := -0.19 + k * 0.062
		pala.call(Vector3(0.004, 0.001, 0.29), Vector3(x + 0.031, 0.0305, 0), Color(0.3, 0.3, 0.32))
		pala.call(Vector3(0.005, 0.0012, 0.09), Vector3(x, 0.0306, 0.09), Color(0.02, 0.02, 0.02))
		pala.call(Vector3(0.024, 0.014, 0.012), Vector3(x, 0.037, 0.06 + 0.012 * ((k * 3) % 5)), Color(0.9, 0.9, 0.88) if k < 6 else Color(0.8, 0.12, 0.1))
		for r in 4:
			var c: Color = [Color(0.75, 0.14, 0.12), Color(0.2, 0.4, 0.75), Color(0.2, 0.4, 0.75), Color(0.85, 0.85, 0.8)][r]
			e.b.add(B.cyl(0.0085, 0.01, 0.014, 12), Transform3D(kb, Vector3(-0.28, 0.035, 0.2) + kb * Vector3(x, 0.037, -0.125 + r * 0.036)), c)
	# Mankka: kaksi kaiutinta, kasettipesä, asteikko, napit ja kahva.
	var mk := Vector3(0.28, 0.0, 0.17)
	S.osa(n, S.pehmuste(Vector3(0.5, 0.2, 0.12), 0.014), mk + Vector3(0, 0.105, 0), K.emali(Color(0.16, 0.165, 0.175)))
	for s: float in [-1.0, 1.0]:
		S.osa(n, B.cyl(0.075, 0.075, 0.006, 32), mk + Vector3(s * 0.165, 0.095, 0.061), Ravintola.musta(0.9), Vector3(90, 0, 0))
		var tor := TorusMesh.new()
		tor.inner_radius = 0.07
		tor.outer_radius = 0.08
		S.osa(n, tor, mk + Vector3(s * 0.165, 0.095, 0.063), K.rosteri(), Vector3(90, 0, 0)).scale = Vector3(1, 0.5, 1)
		S.osa(n, B.cyl(0.022, 0.03, 0.006, 20), mk + Vector3(s * 0.165, 0.095, 0.066), K.rosteri(Color(0.4, 0.41, 0.43)), Vector3(90, 0, 0))
		K.putki(n, mk + Vector3(s * 0.21, 0.2, 0), mk + Vector3(s * 0.21, 0.25, -0.01), 0.007, K.kromi(), 10)
	K.putki(n, mk + Vector3(-0.21, 0.25, -0.01), mk + Vector3(0.21, 0.25, -0.01), 0.009, Ravintola.musta(0.5), 10)
	e.laatikko(Vector3(0.13, 0.075, 0.004), mk + Vector3(0, 0.075, 0.061), Color(0.32, 0.33, 0.35))
	e.laatikko(Vector3(0.09, 0.035, 0.002), mk + Vector3(0, 0.078, 0.0635), Color(0.88, 0.86, 0.78))
	for s: float in [-1.0, 1.0]:
		e.lierio(0.007, 0.007, 0.003, mk + Vector3(s * 0.02, 0.075, 0.0645), Color(0.1, 0.1, 0.1), Vector3(90, 0, 0), 12)
	e.laatikko(Vector3(0.16, 0.022, 0.003), mk + Vector3(0, 0.17, 0.0605), Color(0.85, 0.75, 0.45))
	e.laatikko(Vector3(0.002, 0.022, 0.001), mk + Vector3(0.03, 0.17, 0.0625), Color(0.85, 0.1, 0.05))
	for k in 6:
		e.laatikko(Vector3(0.017, 0.01, 0.018), mk + Vector3(-0.055 + k * 0.022, 0.208, 0.03), Color(0.75, 0.76, 0.78) if k != 1 else Color(0.8, 0.15, 0.1))
	# Kasetit hyllyllä ja pinoissa, kielipussit, pahvilaatikko ja johtovyyhti.
	var rng := RandomNumberGenerator.new()
	rng.seed = 9
	var tasot: Array = h.get_meta("tasot")
	for t in tasot.size():
		var y: float = tasot[t] - 0.86
		var x := -0.5
		while x < (0.1 if t == 1 else -0.12):
			var c := Color.from_hsv(rng.randf(), rng.randf_range(0.1, 0.7), rng.randf_range(0.4, 0.9))
			e.laatikko(Vector3(0.0165, 0.07, 0.108), Vector3(x, y + 0.035, 0.24), Color(0.8, 0.82, 0.84))
			e.laatikko(Vector3(0.012, 0.062, 0.002), Vector3(x, y + 0.035, 0.2945), c)
			x += 0.018 + (0.03 if rng.randf() < 0.06 else 0.0)
	var alin: float = tasot[0] - 0.86
	e.laatikko(Vector3(0.42, 0.22, 0.26), Vector3(0.28, alin + 0.11, 0.19), Color(0.62, 0.46, 0.29))
	e.laatikko(Vector3(0.422, 0.222, 0.05), Vector3(0.28, alin + 0.11, 0.19), Color(0.72, 0.58, 0.38))
	e.laatikko(Vector3(0.13, 0.07, 0.001), Vector3(0.22, alin + 0.13, 0.3215), Color(0.95, 0.94, 0.9))
	for k in 3:
		e.laatikko(Vector3(0.11, 0.004, 0.11), Vector3(0.34 + 0.01 * k, tasot[1] - 0.86 + 0.002 + k * 0.004, 0.22), [Color(0.85, 0.2, 0.15), Color(0.95, 0.8, 0.2), Color(0.2, 0.4, 0.7)][k], Vector3(0, k * 14.0, 0))
	e.valmis(n, "Hyllyn tavarat")


## Sohva, kaapelikela pöytänä, tölkit, lehdet, tuhkakuppi ja kaljakori.
func _oleskelu() -> void:
	var kv := K.kangas(Color(0.46, 0.3, 0.15), 1, Color(0.62, 0.45, 0.24), Color(0.3, 0.17, 0.09), 0.055, 0.6)
	var kt := K.kangas(Color(0.36, 0.22, 0.11), 1, Color(0.5, 0.34, 0.18), Color(0.24, 0.13, 0.07), 0.055, 0.6)
	S.aseta(self, Ravintola.nahkasohva(2.0, 3, Color.WHITE, true, kv, kt), Vector3(-SISA.x + 0.02, 0, 1.4), VAS)
	S.osa(self, S.pehmuste(Vector3(0.4, 0.38, 0.13), 0.06, 0.03), Vector3(-4.0, 0.62, 2.02), K.kangas(Color(0.2, 0.32, 0.4), 2, Color(0.75, 0.68, 0.5), Color(0.5, 0.16, 0.12), 0.06, 0.3), Vector3(-16, 78, 0))
	# Kaapelikela: kaksi lautalevyä, tynnyri, pultit ja keskireikä.
	var c := Vector3(-2.3, 0, 1.5)
	var puu := K.puu(Color(0.6, 0.45, 0.28), 0)
	for y: float in [0.03, 0.42]:
		S.osa(self, B.cyl(0.37, 0.37, 0.04, 40), c + Vector3(0, y, 0), puu)
	S.osa(self, B.cyl(0.17, 0.17, 0.36, 28), c + Vector3(0, 0.225, 0), K.puu(Color(0.5, 0.36, 0.22), 1))
	var e := S.Era.new()
	for k in range(-2, 3):
		var x := k * 0.125 + 0.03
		var pit := sqrt(maxf(0.369 * 0.369 - x * x, 0.0)) * 2.0
		e.laatikko(Vector3(0.004, 0.001, pit), c + Vector3(x, 0.4402, 0), Color(0.16, 0.1, 0.06))
	e.lierio(0.035, 0.035, 0.002, c + Vector3(0, 0.4405, 0), Color(0.05, 0.04, 0.03), Vector3.ZERO, 20)
	for k in 4:
		var a := k * TAU / 4.0 + 0.4
		e.lierio(0.014, 0.014, 0.008, c + Vector3(cos(a) * 0.14, 0.444, sin(a) * 0.14), Color(0.5, 0.47, 0.44), Vector3.ZERO, 8)
	Ravintola.tuhkakuppi(e, c + Vector3(0.2, 0.44, 0.13), 7)
	# Plektroja ja nuottilappu
	for q: Array in [[Vector3(0.05, 0.442, 0.24), Color(0.8, 0.15, 0.1)], [Vector3(0.09, 0.442, 0.27), Color(0.95, 0.85, 0.3)], [Vector3(-0.24, 0.442, -0.18), Color(0.2, 0.5, 0.3)]]:
		e.b.add(B.cyl(0.012, 0.012, 0.0016, 3), Transform3D(Basis(Vector3.UP, (q[0] as Vector3).x * 9.0), c + q[0]), q[1])
	e.laatikko(Vector3(0.15, 0.001, 0.21), c + Vector3(-0.13, 0.4412, -0.17), Color(0.95, 0.94, 0.9), Vector3(0, 21, 0))
	for k in 7:
		e.b.add(B.boxm(Vector3(0.1 - 0.02 * (k % 3), 0.001, 0.003)), Transform3D(Basis(Vector3.UP, deg_to_rad(21.0)), c + Vector3(-0.13, 0.4418, -0.17) + Basis(Vector3.UP, deg_to_rad(21.0)) * Vector3(-0.01, 0, -0.08 + k * 0.024)), Color(0.2, 0.25, 0.5))
	e.valmis(self, "Kelan tavarat")
	S.este(self, Vector3(0.66, 0.44, 0.66), c + Vector3(0, 0.22, 0))
	for k in 3:
		var can := Juomat.tee("tolkki:" + ["kontio", "lapin_kuuma", "kontio"][k], {"auki": true})
		can.transform = Juomat.pysty(c + Vector3([-0.02, 0.17, 0.24][k], 0.44, [0.13, -0.17, -0.05][k]), 0.7 - k * 0.9)
		add_child(can)
	var kori := Node3D.new()
	S.aseta(self, kori, Vector3(-3.95, 0, 2.72), Vector3(1, 0, 0.15).normalized())
	Kaljakori.rakenna(kori, Kaljakori.PUNAINEN, "KONTIO")
	S.este(self, Vector3(0.3, 0.3, 0.42), Vector3(-3.95, 0.15, 2.72))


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
	Pose.seat(make, Vector3(1, 0, 0), Vector3(-3.84, 0.43, 1.2))
	Pose.feet_to_floor(make, 0.0, Vector3(1, 0, 0))
	Kipsi.ranne(make, "r", ["PETE", "Jonna"])
	for c: Node3D in [jonna, pete, make]:
		_bubbles[c] = B.bubble(c, Vector3(0, 1.95 if c != make else 1.45, 0), Color.WHITE, 0.6)


## Sähkökitara olkahihnassa lantion edessä (soittimet.gd): kaula soittajan vasemmalle ylös (lepoasennossa hahmon vasen = -X, etu -Z).
## Kädet sovitetaan kaulalle ja kielille joka ruutu (_fit_hands), koska kitara liikkuu lantion mukana.
func _guitar(c: Node3D, col: Color, bass := false) -> void:
	var juuri := Node3D.new()
	juuri.name = "Kitara"
	var g := Node3D.new()
	g.rotation_degrees.z = -22.0  # kaula (-X) nousee
	juuri.add_child(g)
	var s := Soittimet.sahkokitara(0, col, bass, Color(0.95, 0.93, 0.88) if not bass else Color(0.12, 0.1, 0.1))
	s.basis = Basis(Vector3(0, -1, 0), Vector3(-1, 0, 0), Vector3(0, 0, -1))
	g.add_child(s)
	c.attach("pelvis", juuri, Vector3(0.03, 0.12, -0.2))
	c.set_meta("kitara", [g, bass])


## Kitaristin kädet: vasen kaulan ympäri (kämmen alta, sormet edestä kielille), oikea rungon yli kielille.
func _fit_hands() -> void:
	for c: Node3D in [jonna, pete]:
		var m: Array = c.get_meta("kitara")
		var g: Node3D = m[0]
		if not c.has_meta("hihna"):
			c.set_meta("hihna", true)
			_hihna(c, g)
		var inv := c.global_transform.affine_inverse()
		var k := inv * g.global_transform
		var p := k * Vector3(-0.5 if m[1] else -0.41, 0.0, -0.022)
		var ylos := Vector3(0, 0.92, 0.38).normalized()
		Ote.tartu(c, "_l", 0.024, p, (k.basis * Vector3(-1, 0, 0)).normalized(), ylos, Vector3(0, 0.38, -0.92).normalized(), p + Vector3(-0.05, -0.4, 0.25))
		c.set_ik("arm_r", "upperarm_r", "lowerarm_r", "hand_r", k * Vector3(0.11, 0.06, -0.075), k * Vector3(0.42, 0.1, 0.22))


## Olkahihna kireänä: vartalon leikkaus tasossa, joka kulkee kitaran sarven, vasemman olan ja hihnatapin kautta, ja leikkauksen
## kupera peite sarvesta olan yli selän takaa tappiin.
func _hihna(c: Node3D, g: Node3D) -> void:
	var inv := c.global_transform.affine_inverse()
	var pts := Pose.limb_points(c, c, ["pelvis", "spine_01", "spine_02", "spine_03", "clavicle_l", "clavicle_r"], 1, null, null, true)
	if pts.is_empty():
		return
	var k := inv * g.global_transform
	var a := k * Vector3(-0.205, 0.115, 0)
	var b := k * Vector3(0.2, 0, 0)
	var ola: Vector3 = c.bone_position("upperarm_l")
	var o := Vector3(ola.x * 0.55, ola.y + 0.06, ola.z)
	var n := (o - a).cross(b - a).normalized()
	var u := (o - (a + b) * 0.5).normalized()
	var v := n.cross(u)
	var taso := PackedVector2Array([Vector2.ZERO, Vector2((b - a).dot(u), (b - a).dot(v))])
	for q in pts:
		var d := q - a
		if absf(d.dot(n)) < 0.028:
			taso.append(Vector2(d.dot(u), d.dot(v)))
	var peite := Geometry2D.convex_hull(taso)
	peite.resize(peite.size() - 1)  # viimeinen piste toistaa ensimmäisen
	var ia := 0
	var ib := 0
	for i in peite.size():
		if peite[i].distance_to(taso[0]) < peite[ia].distance_to(taso[0]):
			ia = i
		if peite[i].distance_to(taso[1]) < peite[ib].distance_to(taso[1]):
			ib = i
	var olka := Vector2((o - a).dot(u), (o - a).dot(v))
	var polku := PackedVector2Array()
	for suunta: int in [1, -1]:  # se kierto, joka kulkee olan kautta
		polku = PackedVector2Array([peite[ia]])
		var lahin := INF
		var i := ia
		while i != ib and polku.size() <= peite.size():
			i = posmod(i + suunta, peite.size())
			lahin = minf(lahin, Geometry2D.get_closest_point_to_segment(olka, polku[-1], peite[i]).distance_to(olka))
			polku.append(peite[i])
		if lahin < 0.08:
			break
	var kesk := Vector2.ZERO
	for q in peite:
		kesk += q / peite.size()
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var ed := []
	for i in polku.size():
		var d := (polku[mini(i + 1, polku.size() - 1)] - polku[maxi(i - 1, 0)]).normalized()
		var ulos := Vector2(-d.y, d.x)
		if ulos.dot(polku[i] - kesk) < 0.0:
			ulos = -ulos
		var q := polku[i] + ulos * 0.005
		var p := a + u * q.x + v * q.y
		var nn := u * ulos.x + v * ulos.y
		var nyt := [p - n * 0.024, p + n * 0.024, nn]
		if i > 0:
			for t: Array in [[ed[0], ed[2]], [ed[1], ed[2]], [nyt[0], nn], [nyt[0], nn], [ed[1], ed[2]], [nyt[1], nn]]:
				st.set_normal(t[1])
				st.add_vertex(t[0])
		ed = nyt
	var mi := MeshInstance3D.new()
	mi.name = "Hihna"
	mi.mesh = st.commit()
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.07, 0.06, 0.06)
	mat.roughness = 0.7
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mi.material_override = mat
	var kiinni := BoneAttachment3D.new()
	kiinni.bone_name = "spine_03"
	c.skeleton.add_child(kiinni)
	kiinni.add_child(mi)
	mi.global_transform = c.global_transform
