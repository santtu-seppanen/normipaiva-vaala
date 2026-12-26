extends Node3D
## Kalajoki (retket.gd "kalajoki"): Hiekkasärkät, taskukohtaus kuten retki_kajaani.gd. Kävely player_walker.gd:llä.
## Takana meri, keskellä rantajalkapallokenttä (E: peli, rantapallo_game.gd), vasemmalla Hiekkasärkät-kyltti, oikealla turnauksen järjestäjä.
## Juhannuksena (set_juhannus) kentän ympärille nousevat koivut ja lippusiima. Tiedot "sanotaan"-muodossa, tarkistettava.
## Paikallinen -Z = meri (takana), +Z = polku ja kamera. Järjestäjä katsoo +Z:aan. Ei istuvia hahmoja.

const B := preload("res://scripts/build.gd")
const Kyltit := preload("res://scripts/kyltit.gd")
const Looks := preload("res://scripts/looks.gd")
const Walker := preload("res://scripts/player_walker.gd")
const RetkiMaasto := preload("res://scripts/retki_maasto.gd")
const E := preload("res://scripts/retki_esineet.gd")

const S := preload("res://scripts/sisustus.gd")
const K := preload("res://scripts/kalusteet.gd")
const Forest := preload("res://scripts/forest.gd")
const HALF := Vector2(8.0, 6.0)
const TILT := -25.0

signal exited
signal acted(kind: String)

var active := false
var busy := false
var walker: CharacterBody3D
var hint := ""
var spot := ""
var legenda: RefCounted
var spots := {
	"ovi": [Vector3(6.4, 0, 4.8), "[E] Ulos: taksille takaisin lähtöpaikkaan"],
	"kentta": [Vector3(0.0, 0, -0.6), "[E] Rantajalkapallokenttä: pelaa"],
	"kyltti": [Vector3(-4.6, 0, 4.3), "[E] Hiekkasärkät-kyltti"],
	"jarjestaja": [Vector3(5.2, 0, 2.6), "[E] Turnauksen järjestäjä"],
}
var _enter_frame := -1
var _organizer: Node3D
var _koivut: Node3D
var _bubble: Label3D
var _bubble_t := 0.0
const BUBBLE_AT := Vector3(1.8, 0.4, 3.2)  # järjestäjän vasemmalla puolella (leveä teksti ei peitä häntä)
const BUBBLE_FAR := 4.5


func _ready() -> void:
	_build()
	walker = Walker.new()
	walker.alusta = "sand"
	walker.position = spots.ovi[0]
	walker.bounds = [Rect2(-HALF.x + 0.6, -HALF.y + 3.4, HALF.x * 2.0 - 1.2, HALF.y * 2.0 - 3.8)]
	add_child(walker)
	RetkiMaasto.kamera(walker)


func enter() -> void:
	active = true
	_enter_frame = Engine.get_process_frames()
	walker.position = spots.ovi[0] + Vector3(-2.6, 0, -0.9)
	walker.rotation.y = B.yaw_to(Vector3(-1, 0, -1))
	walker.visible = true
	walker.activate()


func leave() -> void:
	active = false
	walker.controls_enabled = false


func block_interact() -> void:
	_enter_frame = Engine.get_process_frames()


func say(text: String, t := 4.5) -> void:
	_bubble.text = text
	_bubble_t = t
	_organizer.play("Idle_Talking", 0.2)


## Juhannuskoristeet (koivut ja siimalippu) päälle tai pois.
func set_juhannus(on: bool) -> void:
	_koivut.visible = on


## Piilottaa järjestäjän kuplan (ruutuviesti tulee tilalle, ei päällekkäin).
func hush() -> void:
	_bubble.text = ""
	_bubble_t = 0.0
	_organizer.play("Idle", 0.3)


func _process(delta: float) -> void:
	_bubble_t -= delta
	if _bubble.text != "" and (_bubble_t <= 0.0 or (active and walker.position.distance_to(_organizer.position) > BUBBLE_FAR)):
		_bubble.text = ""
		_organizer.play("Idle", 0.3)
	if not active or busy or not walker.controls_enabled:
		hint = ""
		return
	var p := walker.position
	var best := ""
	var bd := 1.8
	for id in spots:
		var d := Vector2(p.x - spots[id][0].x, p.z - spots[id][0].z).length()
		if d < bd:
			bd = d
			best = id
	hint = ""
	spot = best
	if best == "":
		return
	hint = spots[best][1]
	if not Input.is_action_just_pressed("interact") or Engine.get_process_frames() == _enter_frame:
		return
	if best == "ovi":
		exited.emit()
	else:
		acted.emit(best)


# --- Rakennus -------------------------------------------------------------------------------

func _goal(x: float) -> void:
	var dir := -signf(x)  # maali aukeaa kentän keskelle, verkko on ulompana
	var n := E.juuri(self, "Maali", Vector3(x, 0, -0.6))
	var tolppa := K.emali(Color(0.95, 0.95, 0.92))
	const H := 1.5
	const HZ := 1.5
	var ylos := Vector3(-dir * 0.45, H, 0)  # katon takareuna
	var alas := Vector3(-dir * 1.25, 0.03, 0)  # verkon alareuna hiekassa
	for s: float in [-1.0, 1.0]:
		var z := Vector3(0, 0, s * HZ)
		K.putki(n, z + Vector3(0, -0.1, 0), z + Vector3(0, H, 0), 0.05, tolppa, 14)
		K.putki(n, z + Vector3(0, H, 0), z + ylos, 0.022, tolppa, 10)
		K.putki(n, z + ylos, z + alas, 0.022, tolppa, 10)
		K.putki(n, z + Vector3(0, 0.03, 0), z + alas, 0.022, tolppa, 10)
	K.putki(n, Vector3(0, H, -HZ - 0.05), Vector3(0, H, HZ + 0.05), 0.05, tolppa, 14)
	for p: Vector3 in [ylos, alas]:
		K.putki(n, p - Vector3(0, 0, HZ), p + Vector3(0, 0, HZ), 0.022, tolppa, 10)
	# Verkko: katto, takaseinä ja sivut naruverkkona (goal_net.gdshader, UV metreinä).
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var pala := func(p: Array, uv: Array) -> void:
		for k: int in [0, 1, 2, 0, 2, 3]:
			st.set_uv(uv[k])
			st.add_vertex(p[k])
	var zz := Vector3(0, 0, HZ)
	var ed := Vector3(0, H, 0)
	var pit := ylos.distance_to(alas)
	pala.call([ed - zz, ed + zz, ylos + zz, ylos - zz], [Vector2(0, 0), Vector2(3, 0), Vector2(3, 0.45), Vector2(0, 0.45)])
	pala.call([ylos - zz, ylos + zz, alas + zz, alas - zz], [Vector2(0, 0), Vector2(3, 0), Vector2(3, pit), Vector2(0, pit)])
	for s: float in [-1.0, 1.0]:
		pala.call([ed + zz * s, ylos + zz * s, alas + zz * s, zz * s], [Vector2(0, H), Vector2(0.45, H), Vector2(1.25, 0), Vector2(0, 0)])
	st.generate_normals()
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = B.shader_mat("res://shaders/goal_net.gdshader", {"size": Vector2.ONE, "cell": 0.13, "thick": 0.1})
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.add_child(mi)


## Rantavarjo: kahdeksan kaitaleen raitakangas, ruoteet ja tanko hiekassa, alla kylmälaukku ja pyyhe.
func _varjo(p: Vector3) -> void:
	var n := E.juuri(self, "Rantavarjo", p)
	n.rotation.z = 0.12
	S.osa(n, B.cyl(0.018, 0.022, 2.4, 10), Vector3(0, 1.1, 0), K.puu(Color(0.7, 0.6, 0.45), 1))
	for i in 8:
		var g := []
		for k in 6:
			var t := k / 5.0
			var r := PackedVector3Array()
			for j in 5:
				var a := TAU * (i + j / 4.0) / 8.0
				var rr := 1.25 * t * (1.0 - 0.05 * sin(PI * j / 4.0) * t)
				r.append(Vector3(cos(a) * rr, 2.3 - 0.42 * t * t - 0.05 * t - 0.03 * sin(PI * j / 4.0) * t, sin(a) * rr))
			g.append(r)
		var alin := PackedVector3Array()
		for q: Vector3 in g[5]:
			alin.append(q - Vector3(0, 0.12, 0))
		g.append(alin)
		E.kangas(n, g, Color(0.82, 0.16, 0.12) if i % 2 == 0 else Color(0.95, 0.93, 0.86))
	S.osa(self, S.pehmuste(Vector3(0.8, 0.02, 1.7), 0.01), p + Vector3(-0.75, 0.02, 0.4), K.kangas(Color(0.15, 0.4, 0.65), 1, Color(0.95, 0.9, 0.75), Color(0.1, 0.3, 0.5)), Vector3(0, 14, 0))
	S.osa(self, S.pehmuste(Vector3(0.5, 0.32, 0.32), 0.04), p + Vector3(0.5, 0.17, 0.35), K.emali(Color(0.12, 0.35, 0.6)), Vector3(0, -20, 0))
	S.osa(self, S.pehmuste(Vector3(0.52, 0.09, 0.34), 0.035), p + Vector3(0.5, 0.36, 0.35), K.emali(Color(0.92, 0.92, 0.88)), Vector3(0, -20, 0))


func _build() -> void:
	# Hiekkasärkät: laaja hiekkaranta, Perämeri takana, sivuilla ja reunoilla dyynejä heinineen ja mäntymetsää.
	RetkiMaasto.luo(self, HALF, {"siemen": 23, "nurmi": RetkiMaasto.HIEKKA, "metsa_maa": RetkiMaasto.HIEKKA, "kumpu": 2.6,
		"laikut": [[Vector2(-30, 6), Vector2(16, 13), RetkiMaasto.POLKU, true], [Vector2(32, 8), Vector2(17, 14), RetkiMaasto.POLKU, true]],
		"vedet": [{"alue": Rect2(-400, -600, 800, 593.0), "y": -0.2, "syv": 1.6, "ranta": 9.0, "mutka": 0.5, "syva": Color(0.06, 0.2, 0.29), "lapi": 0.35, "aalto": 0.3, "pohja": RetkiMaasto.HIEKKA, "vaahto": true}],
		"avoin": Vector2(0, -1), "ranta_z": -7.0,
		"metsa": {"n": 90, "osuudet": Vector3(1.0, 0.0, 0.0), "h": Vector2(6, 11), "alue": Rect2(-60, 1.0, 120, 26), "pois": [Rect2(-17, -8, 34, 40)]},
		"ruoho": 0.0, "reunaheina": 1500, "ruoho_tyvi": Color(0.32, 0.33, 0.15), "ruoho_karki": Color(0.68, 0.64, 0.38), "kivet": 6, "varvut": 0})
	for i in 5:
		E.vaahto(self, Vector3(-24.0 + i * 12.0, -0.17, -7.7 - (i % 2) * 1.6), Vector2(14.0, 1.3), 0.9, 0.0, 0.15)
	# Kenttä: hiekan päälle viivat ja kaksi maalia.
	var line := Color(0.98, 0.97, 0.9)
	B.mesh(self, B.boxm(Vector3(12.4, 0.01, 0.09)), Vector3(0, 0.02, -2.8), line)
	B.mesh(self, B.boxm(Vector3(12.4, 0.01, 0.09)), Vector3(0, 0.02, 1.6), line)
	for sx in [-6.2, 6.2]:
		B.mesh(self, B.boxm(Vector3(0.09, 0.01, 4.4)), Vector3(sx, 0.02, -0.6), line)
	B.mesh(self, B.boxm(Vector3(0.09, 0.01, 4.4)), Vector3(0, 0.02, -0.6), line)
	_goal(-5.2)
	_goal(5.2)
	B.mesh(self, B.sphere(0.2, 12), Vector3(0, 0.21, -0.6), Color(0.97, 0.97, 0.95))
	# Kyltit (kallistettu kameraa kohti, iso fontti).
	var bg := Color(0.1, 0.3, 0.45)
	var fg := Color(0.99, 0.95, 0.8)
	var edge := Color(0.9, 0.75, 0.35)
	var t1 := B.sign_plate(self, "HIEKKASÄRKÄT", bg, fg, 0.34, 72, edge, "cooper", {"laji": Kyltit.PUU, "yksi": true})
	t1.position = Vector3(-4.6, 1.7, 3.1)
	t1.rotation_degrees.x = TILT
	Kyltit.jaloille(t1)
	E.kyltti_este(self, t1)
	var t2 := B.sign_plate(self, "RANTAJALKAPALLO\nJUHANNUSTURNAUS", Color(0.95, 0.9, 0.8), Color(0.12, 0.3, 0.45), 0.34, 60, Color(0.9, 0.75, 0.35), "cooper", {"laji": Kyltit.PUU, "yksi": true, "otsikko": true})
	t2.position = Vector3(0.0, 1.7, -3.3)
	t2.rotation_degrees.x = -30.0
	Kyltit.jaloille(t2)
	E.kyltti_este(self, t2)
	# Juhannuskoristeet: koivut kentän kulmissa ja siimalippu maalien välillä.
	_koivut = Node3D.new()
	_koivut.visible = false
	add_child(_koivut)
	# Juhannuskoivut ovat solakoita nuoria puita: metsän koivu kavennettuna (lyhyeksi skaalattu puu oli pallopensas).
	for sx: float in [-6.5, 6.5]:
		for z: float in [-2.8, 1.6]:
			var koivu := Forest.new()
			koivu.position = Vector3(sx, -0.05, z)
			koivu.scale = Vector3(0.5, 0.8, 0.5)
			_koivut.add_child(koivu)
			koivu.load_list([{"pos": Vector3.ZERO, "h": 4.7, "sp": Forest.BIRCH}], 3 + int(sx + z))
	# Sinivalkoinen viirisiima etukoivujen välissä, keskeltä painuneena.
	var ed := Vector3(-6.45, 2.85, 1.6)
	var viirit := [K.kangas(Color(0.12, 0.3, 0.7)), K.kangas(Color(0.95, 0.95, 0.92))]
	for k in range(1, 41):
		var u := k / 40.0
		var p := Vector3(lerpf(-6.45, 6.45, u), 2.85 - 0.5 * sin(u * PI), 1.6)
		B.tube(_koivut, ed, p, 0.007, Color(0.88, 0.88, 0.85))
		if k < 40:
			var viiri := B.mesh(_koivut, B.cyl(0.13, 0.0, 0.3, 3), p - Vector3(0, 0.155, 0), Color.WHITE)
			viiri.scale = Vector3(1, 1, 0.06)
			viiri.rotation.x = 0.18 * sin(k * 2.3)
			viiri.material_override = viirit[k % 2]
		ed = p
	# Järjestäjä (katsoo +Z:aan) ja kioskin sateenvarjo.
	_organizer = Looks.make(self, {"shirt": Color(0.2, 0.5, 0.75), "pants": Color(0.9, 0.85, 0.7),
		"shoes": Color(0.8, 0.7, 0.5), "shoe": "sandaali", "hair": "Hair_SimpleParted", "hair_color": Color(0.8, 0.65, 0.3), "height": 1.74})
	_organizer.position = Vector3(5.2, 0, 2.0)
	_organizer.rotation.y = B.yaw_to(Vector3(0, 0, 1))
	_organizer.play("Idle", 0.0)
	_varjo(Vector3(7.2, 0, -1.2))
	_bubble = B.bubble(self, BUBBLE_AT, Color.WHITE, 0.9)
	var lamp := OmniLight3D.new()
	lamp.position = Vector3(0, 4.0, 1.0)
	lamp.light_color = Color(1.0, 0.97, 0.88)
	lamp.light_energy = 0.3
	lamp.omni_range = 12.0
	add_child(lamp)
