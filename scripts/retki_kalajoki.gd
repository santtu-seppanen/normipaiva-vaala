extends Node3D
## Kalajoki (retket.gd "kalajoki"): Hiekkasärkät, taskukohtaus kuten retki_kajaani.gd. Kävely player_walker.gd:llä.
## Takana meri, keskellä rantajalkapallokenttä (E: peli rantapallo_game.gd, joka pelataan tällä samalla kentällä), vasemmalla
## Hiekkasärkät-kyltti, oikealla turnauksen järjestäjä, kentän takana rantaväkeä, varjoja ja pukukoppi. Juhannuksena
## (set_juhannus) kentän ympärille nousevat koivut ja lippusiima ja katsojia on enemmän. Tiedot "sanotaan"-muodossa, tarkistettava.
## Peli käyttää kentän mittoja (KENTTA, PUOLI, MAALI_*) ja solmuja pallo, vastustaja ja katsojat(); peli(true) siirtää
## järjestäjän tuomariksi takalaidalle (muuten hän seisoisi kameran ja kentän välissä) ja piilottaa kävelijän.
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
const Ravintola := preload("res://scripts/ravintola.gd")
const HALF := Vector2(8.0, 6.0)
const KENTTA := Vector3(0, 0, -0.6)
const PUOLI := Vector2(6.0, 2.5)  # maaliviivat x = ±6,0, sivurajat 2,5 m keskilinjasta
const MAALI_H := 1.5
const MAALI_HZ := 1.5  # maalin suun puolikas
const MAALI_SYV := 1.25  # verkon syvyys hiekan tasalla
const PALLO_R := 0.2  # oikeaa (0,11 m) isompi, jotta pallo näkyy kaukaa
const NAUHA := Color(0.1, 0.3, 0.68)
const JARJESTAJA := Vector3(5.2, 0, 2.6)
const TUOMARI := Vector3(-2.1, 0, -3.8)
const VASTUSTAJA := Vector3(1.15, 0, -0.75)
const VAHTI_X := 5.62  # maalivahti maaliviivan edessä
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
	"kyltti": [Vector3(-6.7, 0, -2.5), "[E] Hiekkasärkät-kyltti"],
	"jarjestaja": [Vector3(5.2, 0, 3.2), "[E] Turnauksen järjestäjä"],
}
var _enter_frame := -1
var _organizer: Node3D
var _koivut: Node3D
var pallo: MeshInstance3D
var vastustaja: Node3D
var vahdit: Array[Node3D] = []  # pelaajan ja vastustajan maalivahti
var _yleiso: Array[Node3D] = []
var _juhlayleiso: Array[Node3D] = []
var _bubble: Label3D
var _bubble_t := 0.0
const BUBBLE_AT := Vector3(1.8, 0.4, 3.8)  # järjestäjän vasemmalla puolella (leveä teksti ei peitä häntä)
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
	for ch in _juhlayleiso:
		ch.visible = on


## Kentän laidalla olevat katsojat (juhannuksena enemmän).
func katsojat() -> Array[Node3D]:
	return _yleiso + _juhlayleiso if _koivut.visible else _yleiso


func jarjestaja() -> Node3D:
	return _organizer


## Peli alkaa tai loppuu: järjestäjä tuomariksi takalaidalle, pallo ja vastustaja takaisin paikoilleen pelin jälkeen.
func peli(on: bool) -> void:
	hush()
	walker.visible = not on
	_organizer.position = TUOMARI if on else JARJESTAJA
	_organizer.play("Idle", 0.0)
	if not on:
		pallo.position = KENTTA + Vector3(0, PALLO_R, 0)
		vastustaja.position = VASTUSTAJA
		vastustaja.rotation = Vector3(0, B.yaw_to(Vector3(-0.5, 0, 1)), 0)
		vastustaja.clear_ik_chain("leg_r")
		vastustaja.clear_ik_chain("leg_l")
		vastustaja.play("Idle", 0.0)
		_vahdit_paikoilleen()
		for ch in _yleiso + _juhlayleiso:
			ch.play("Idle", 0.2)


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


func _vahdit_paikoilleen() -> void:
	for i in vahdit.size():
		var s := -1.0 if i == 0 else 1.0
		vahdit[i].position = KENTTA + Vector3(s * VAHTI_X, 0, 0)
		vahdit[i].rotation = Vector3(0, B.yaw_to(Vector3(-s, 0, 0.35)), 0)
		vahdit[i].clear_ik_chain("arm_l")
		vahdit[i].clear_ik_chain("arm_r")
		vahdit[i].play("Idle", 0.0, 0.85 + 0.1 * i)


# --- Rakennus -------------------------------------------------------------------------------

func _goal(x: float) -> void:
	var dir := -signf(x)  # maali aukeaa kentän keskelle, verkko on ulompana
	var n := E.juuri(self, "Maali", Vector3(x, 0, KENTTA.z))
	var tolppa := K.emali(Color(0.95, 0.95, 0.92))
	const H := MAALI_H
	const HZ := MAALI_HZ
	var ylos := Vector3(-dir * 0.45, H, 0)  # katon takareuna
	var alas := Vector3(-dir * MAALI_SYV, 0.03, 0)  # verkon alareuna hiekassa
	for s: float in [-1.0, 1.0]:
		var z := Vector3(0, 0, s * HZ)
		K.putki(n, z + Vector3(0, -0.1, 0), z + Vector3(0, H, 0), 0.05, tolppa, 14)
		K.putki(n, z + Vector3(0, H, 0), z + ylos, 0.022, tolppa, 10)
		K.putki(n, z + ylos, z + alas, 0.022, tolppa, 10)
		K.putki(n, z + Vector3(0, 0.03, 0), z + alas, 0.022, tolppa, 10)
		E.este(n, Vector3(0.12, 1.6, 0.12), z + Vector3(0, 0.8, 0))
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


## Kulmalippu: valkoinen keppi hiekassa ja oranssi viiri.
func _kulmalippu(p: Vector3, i: int) -> void:
	S.osa(self, B.cyl(0.014, 0.017, 1.25, 10), p + Vector3(0, 0.5, 0), K.emali(Color(0.94, 0.94, 0.9)))
	var g := []
	for k in 7:
		var u := k / 6.0
		var h := 0.13 * (1.0 - 0.55 * u)
		var a := 0.035 * u * sin(u * 5.0 + i)
		g.append(PackedVector3Array([Vector3(0.36 * u, h, a), Vector3(0.36 * u, 0, a * 1.3), Vector3(0.36 * u, -h, a * 0.7)]))
	var v := E.kangas(self, g, Color(0.95, 0.42, 0.08))
	v.position = p + Vector3(0.014, 0.97, 0)
	v.rotation.y = -0.25 + 0.12 * i


## Pukukoppi: uimarannan sinivalkoinen lautakoppi, seinät irti maasta ja oviaukon edessä suojaseinä.
func _pukukoppi(p: Vector3, yaw: float) -> void:
	var n := E.juuri(self, "Pukukoppi", p, yaw)
	var valk := Color(0.9, 0.91, 0.88)
	var sini := Color(0.24, 0.42, 0.6)
	var seina := func(a: Vector2, b: Vector2) -> void:
		var m := maxi(2, roundi(a.distance_to(b) / 0.105))
		var kulma := -rad_to_deg((b - a).angle())
		for k in m:
			var q := a.lerp(b, (k + 0.5) / m)
			S.puu(n, Vector3(0.096, 1.55 - 0.012 * ((k * 7) % 3), 0.02), Vector3(q.x, 1.13, q.y), (sini if (k / 2) % 2 == 0 else valk).darkened(0.05 * ((k * 5) % 3)), Vector3(0, kulma, 0))
		for y: float in [0.5, 1.72]:
			var c := (a + b) / 2.0
			S.puu(n, Vector3(a.distance_to(b), 0.07, 0.035), Vector3(c.x, y, c.y) + Vector3(sin(deg_to_rad(kulma)), 0, cos(deg_to_rad(kulma))) * -0.028, valk.darkened(0.12), Vector3(0, kulma, 0))
	seina.call(Vector2(-0.8, 0.8), Vector2(-0.8, -0.8))
	seina.call(Vector2(-0.8, -0.8), Vector2(0.8, -0.8))
	seina.call(Vector2(0.8, -0.8), Vector2(0.8, 0.8))
	seina.call(Vector2(0.05, 0.8), Vector2(0.8, 0.8))
	for q: Vector2 in [Vector2(-0.8, 0.8), Vector2(-0.8, -0.8), Vector2(0.8, -0.8), Vector2(0.8, 0.8), Vector2(0.05, 0.8)]:
		S.puu(n, Vector3(0.08, 2.1, 0.08), Vector3(q.x, 0.95, q.y), valk.darkened(0.15))


## Pelastusrengas telineessään: tolppa, punainen taululevy ja punavalkoinen rengas naruineen.
func _pelastusrengas(p: Vector3) -> void:
	var n := E.juuri(self, "Pelastusrengas", p, 0.2)
	S.puu(n, Vector3(0.09, 2.1, 0.09), Vector3(0, 0.95, 0), Color(0.86, 0.85, 0.8))
	S.puu(n, Vector3(0.86, 0.86, 0.025), Vector3(0, 1.45, 0.06), Color(0.93, 0.92, 0.87))
	for k in 8:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for i in 6:
			for j in 12:
				for c: Array in [[i, j], [i + 1, j], [i + 1, j + 1], [i, j], [i + 1, j + 1], [i, j + 1]]:
					var a: float = TAU * (k + c[0] / 6.0) / 8.0
					var b: float = TAU * c[1] / 12.0
					var ulos := Vector3(cos(a), sin(a), 0)
					st.set_normal(ulos * cos(b) + Vector3(0, 0, sin(b)))
					st.add_vertex(ulos * (0.29 + 0.062 * cos(b)) + Vector3(0, 0, 0.055 * sin(b)))
		var mi := MeshInstance3D.new()
		mi.mesh = st.commit()
		var m := B.mat(Color(0.82, 0.12, 0.05) if k % 2 == 0 else Color(0.95, 0.94, 0.9)).duplicate() as StandardMaterial3D
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
		mi.material_override = m
		mi.position = Vector3(0, 1.45, 0.135)
		n.add_child(mi)
	for k in 4:
		var a := TAU * (k + 0.25) / 4.0
		var b := TAU * (k + 1.25) / 4.0
		var ed := Vector3(cos(a), sin(a), 0) * 0.355
		for i in range(1, 9):
			var c := lerpf(a, b, i / 8.0)
			var q := Vector3(cos(c), sin(c), 0) * (0.355 + 0.03 * sin(PI * i / 8.0))
			K.putki(n, Vector3(0, 1.45, 0.14) + ed, Vector3(0, 1.45, 0.14) + q, 0.006, K.emali(Color(0.9, 0.88, 0.8)), 6)
			ed = q


## Purjevene kaukana merellä: runko, masto ja kaksi purjetta.
func _purjevene(p: Vector3, k: float, vari := Color(0.96, 0.95, 0.92)) -> void:
	var n := E.juuri(self, "Purjevene", p, 0.3 * k)
	n.rotation.z = 0.07
	B.mesh(n, B.sphere(1.0, 16), Vector3(0, 0.25, 0), Color(0.9, 0.9, 0.9)).scale = Vector3(3.4, 0.7, 1.0)
	B.mesh(n, B.cyl(0.06, 0.08, 9.0), Vector3(0.2, 5.0, 0), Color(0.75, 0.75, 0.77))
	for q: Array in [[Vector3(0, 1.3, 0), Vector3(-3.0, 1.3, 0), Vector3(0.1, 9.2, 0)], [Vector3(0.5, 1.2, 0), Vector3(3.2, 1.0, 0), Vector3(0.4, 8.2, 0)]]:
		var g := []
		for i in 7:
			var u := i / 6.0
			var a: Vector3 = (q[0] as Vector3).lerp(q[2], u)
			var b: Vector3 = (q[1] as Vector3).lerp(q[2], u)
			var rivi := PackedVector3Array()
			for j in 5:
				rivi.append(a.lerp(b, j / 4.0) + Vector3(0, 0, 0.5 * sin(PI * j / 4.0) * (1.0 - u)))
			g.append(rivi)
		E.kangas(n, g, vari)


## Mankka pyyhkeen päässä: kaiuttimet, kasettipesä, asteikko, kahva ja antenni.
func _mankka(p: Vector3, yaw: float) -> void:
	var n := E.juuri(self, "Mankka", p, yaw)
	S.osa(n, S.pehmuste(Vector3(0.56, 0.24, 0.14), 0.016), Vector3(0, 0.12, 0), K.emali(Color(0.5, 0.51, 0.54)))
	for s: float in [-1.0, 1.0]:
		S.osa(n, B.cyl(0.085, 0.085, 0.006, 28), Vector3(s * 0.18, 0.11, 0.071), Ravintola.musta(0.9), Vector3(90, 0, 0))
		S.osa(n, B.cyl(0.026, 0.034, 0.008, 18), Vector3(s * 0.18, 0.11, 0.076), K.rosteri(), Vector3(90, 0, 0))
		K.putki(n, Vector3(s * 0.23, 0.23, 0), Vector3(s * 0.23, 0.3, 0), 0.008, K.kromi(), 8)
	K.putki(n, Vector3(-0.23, 0.3, 0), Vector3(0.23, 0.3, 0), 0.01, Ravintola.musta(0.5), 8)
	B.mesh(n, B.boxm(Vector3(0.15, 0.085, 0.006)), Vector3(0, 0.085, 0.071), Color(0.13, 0.13, 0.14))
	B.mesh(n, B.boxm(Vector3(0.1, 0.04, 0.004)), Vector3(0, 0.09, 0.075), Color(0.88, 0.85, 0.75))
	B.mesh(n, B.boxm(Vector3(0.18, 0.026, 0.004)), Vector3(0, 0.195, 0.071), Color(0.86, 0.76, 0.45))
	K.putki(n, Vector3(0.24, 0.24, -0.04), Vector3(0.48, 0.72, -0.06), 0.004, K.kromi(), 6)


## Rantaväki kentän takalaidalla (katsoo +Z:aan, peliä). juhla = vain juhannuksena.
func _katsoja(p: Vector3, yaw: float, look: Dictionary, juhla: bool) -> void:
	var l := {"shorts_y": 0.62, "stripes": false, "shine": 0.0, "shoe": "paljas", "barefoot": true}
	l.merge(look, true)
	var ch := Looks.make(self, l)
	ch.position = p
	ch.rotation.y = B.yaw_to(Vector3(sin(yaw), 0, cos(yaw)))
	ch.play("Idle", 0.0, 0.8 + 0.07 * (_yleiso.size() + _juhlayleiso.size()))
	ch.visible = not juhla
	(_juhlayleiso if juhla else _yleiso).append(ch)


## Rantavarjo: kahdeksan kaitaleen raitakangas, ruoteet ja tanko hiekassa, alla kylmälaukku ja pyyhe.
func _varjo(p: Vector3, vari := Color(0.82, 0.16, 0.12), pyyhe := Color(0.15, 0.4, 0.65)) -> void:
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
		E.kangas(n, g, vari if i % 2 == 0 else Color(0.95, 0.93, 0.86))
	S.osa(self, S.pehmuste(Vector3(0.8, 0.02, 1.7), 0.01), p + Vector3(-0.75, 0.02, 0.4), K.kangas(pyyhe, 1, Color(0.95, 0.9, 0.75), pyyhe.darkened(0.3)), Vector3(0, 14, 0))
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
	# Kenttä: rajat sinisellä nauhalla hiekassa (viivaa ei voi maalata hiekkaan), kulmaliput ja maalit maaliviivoilla.
	for sz: float in [-1.0, 1.0]:
		B.mesh(self, B.boxm(Vector3(PUOLI.x * 2.0 + 0.07, 0.01, 0.07)), KENTTA + Vector3(0, 0.012, sz * PUOLI.y), NAUHA)
		for sx: float in [-1.0, 1.0]:
			_kulmalippu(KENTTA + Vector3(sx * PUOLI.x, 0, sz * PUOLI.y), int(sx + sz))
	for x: float in [-PUOLI.x, 0.0, PUOLI.x]:
		B.mesh(self, B.boxm(Vector3(0.07, 0.01, PUOLI.y * 2.0)), KENTTA + Vector3(x, 0.013, 0), NAUHA)
	_goal(-PUOLI.x)
	_goal(PUOLI.x)
	pallo = MeshInstance3D.new()
	pallo.mesh = B.sphere(PALLO_R, 28)
	pallo.material_override = B.shader_mat("res://shaders/jalkapallo.gdshader")
	pallo.position = KENTTA + Vector3(0, PALLO_R, 0)
	add_child(pallo)
	_pukukoppi(Vector3(-12.8, 0, -5.0), 0.45)
	_pelastusrengas(Vector3(8.6, 0, -5.4))
	_mankka(Vector3(-3.95, 0, -4.75), 0.25)
	_purjevene(Vector3(26, -0.3, -110), 1.0)
	_purjevene(Vector3(-58, -0.3, -170), -1.0, Color(0.95, 0.62, 0.3))
	# Kyltit (kallistettu kameraa kohti, iso fontti).
	var bg := Color(0.1, 0.3, 0.45)
	var fg := Color(0.99, 0.95, 0.8)
	var edge := Color(0.9, 0.75, 0.35)
	var t1 := B.sign_plate(self, "HIEKKASÄRKÄT", bg, fg, 0.34, 72, edge, "cooper", {"laji": Kyltit.PUU, "yksi": true})
	t1.position = Vector3(-9.5, 1.7, -4.2)  # kentän takana: ei pelin kameran ja kentän välissä
	t1.rotation_degrees.x = TILT
	Kyltit.jaloille(t1)
	E.kyltti_este(self, t1)
	var t2 := B.sign_plate(self, "RANTAJALKAPALLO\nJUHANNUSTURNAUS", Color(0.95, 0.9, 0.8), Color(0.12, 0.3, 0.45), 0.34, 60, Color(0.9, 0.75, 0.35), "cooper", {"laji": Kyltit.PUU, "yksi": true, "otsikko": true})
	t2.position = Vector3(0.0, 1.7, -4.3)
	t2.rotation_degrees.x = -30.0
	Kyltit.jaloille(t2)
	E.kyltti_este(self, t2)
	# Juhannuskoristeet: koivut kentän kulmissa ja siimalippu maalien välillä.
	_koivut = Node3D.new()
	_koivut.visible = false
	add_child(_koivut)
	# Juhannuskoivut ovat solakoita nuoria puita: metsän koivu kavennettuna (lyhyeksi skaalattu puu oli pallopensas).
	for sx: float in [-7.0, 7.0]:
		for z: float in [-3.6, 2.5]:
			var koivu := Forest.new()
			koivu.position = Vector3(sx, -0.05, z)
			koivu.scale = Vector3(0.5, 0.8, 0.5)
			_koivut.add_child(koivu)
			koivu.load_list([{"pos": Vector3.ZERO, "h": 4.7, "sp": Forest.BIRCH}], 3 + int(sx + z))
	# Sinivalkoinen viirisiima takakoivujen välissä, keskeltä painuneena (edessä se peittäisi pelin).
	var ed := Vector3(-6.95, 3.05, -3.6)
	var viirit := [K.kangas(Color(0.12, 0.3, 0.7)), K.kangas(Color(0.95, 0.95, 0.92))]
	for k in range(1, 41):
		var u := k / 40.0
		var p := Vector3(lerpf(-6.95, 6.95, u), 3.05 - 0.5 * sin(u * PI), -3.6)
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
	_organizer.position = JARJESTAJA
	_organizer.rotation.y = B.yaw_to(Vector3(0, 0, 1))
	_organizer.play("Idle", 0.0)
	_varjo(Vector3(4.7, 0, -5.7))
	_varjo(Vector3(-4.7, 0, -5.9), Color(0.13, 0.36, 0.62), Color(0.75, 0.3, 0.16))
	# Paikallinen pelaaja pallon vieressä: vastustaja odottaa kentällä.
	vastustaja = Looks.make(self, {"shirt": Color(0.96, 0.78, 0.12), "pants": Color(0.14, 0.24, 0.55), "hair": "Hair_SimpleParted", "hair_color": Color(0.25, 0.17, 0.11),
		"height": 1.82, "shorts_y": 0.62, "stripes": false, "shine": 0.0, "shoe": "paljas", "barefoot": true})
	vastustaja.position = VASTUSTAJA
	vastustaja.rotation.y = B.yaw_to(Vector3(-0.5, 0, 1))
	vastustaja.play("Idle", 0.0, 0.9)
	# Maalivahdit: pelaajan maalissa vihreä, paikallisten maalissa oranssi pitkähihainen paita.
	for l: Dictionary in [{"shirt": Color(0.1, 0.46, 0.3), "pants": Color(0.1, 0.12, 0.14), "hair": "Hair_Buzzed", "hair_color": Color(0.55, 0.42, 0.25), "height": 1.84},
			{"shirt": Color(0.93, 0.45, 0.1), "pants": Color(0.12, 0.13, 0.2), "hair": "Hair_Long", "hair_color": Color(0.3, 0.2, 0.12), "height": 1.86}]:
		l.merge({"shorts_y": 0.62, "stripes": false, "shine": 0.0, "shoe": "paljas", "barefoot": true})
		vahdit.append(Looks.make(self, l))
	_vahdit_paikoilleen()
	_katsoja(Vector3(-3.3, 0, -4.1), 0.2, {"model": "female", "shirt": Color(0.95, 0.96, 0.98), "pants": Color(0.2, 0.45, 0.7), "hair": "Hair_Long", "hair_color": Color(0.82, 0.66, 0.38), "height": 1.68}, false)
	_katsoja(Vector3(2.6, 0, -4.2), -0.15, {"shirt": Color(0.2, 0.55, 0.5), "pants": Color(0.85, 0.78, 0.6), "hair": "Hair_Buzzed", "hair_color": Color(0.35, 0.3, 0.28), "height": 1.8, "belly": 0.6}, false)
	_katsoja(Vector3(3.45, 0, -4.0), -0.35, {"model": "female", "shirt": Color(0.9, 0.45, 0.55), "pants": Color(0.95, 0.95, 0.95), "hair": "Hair_Buns", "hair_color": Color(0.4, 0.22, 0.12), "height": 1.64}, false)
	_katsoja(Vector3(-5.2, 0, -4.0), 0.4, {"shirt": Color(0.85, 0.84, 0.78), "pants": Color(0.16, 0.2, 0.3), "hair": "Hair_SimpleParted", "hair_color": Color(0.5, 0.36, 0.2), "height": 1.84}, true)
	_katsoja(Vector3(-4.35, 0, -4.05), 0.25, {"model": "female", "shirt": Color(0.3, 0.42, 0.75), "pants": Color(0.9, 0.86, 0.74), "hair": "Hair_Long", "hair_color": Color(0.36, 0.2, 0.1), "height": 1.7}, true)
	_katsoja(Vector3(5.6, 0, -4.0), -0.45, {"shirt": Color(0.82, 0.2, 0.15), "pants": Color(0.3, 0.32, 0.36), "hair": "Hair_Long", "hair_color": Color(0.7, 0.56, 0.32), "height": 1.79, "belly": 0.4}, true)
	_katsoja(Vector3(6.35, 0, -4.35), -0.5, {"model": "female", "shirt": Color(0.96, 0.85, 0.4), "pants": Color(0.35, 0.5, 0.72), "hair": "Hair_Buns", "hair_color": Color(0.78, 0.62, 0.36), "height": 1.66}, true)
	_bubble = B.bubble(self, BUBBLE_AT, Color.WHITE, 0.9)
	var lamp := OmniLight3D.new()
	lamp.position = Vector3(0, 4.0, 1.0)
	lamp.light_color = Color(1.0, 0.97, 0.88)
	lamp.light_energy = 0.3
	lamp.omni_range = 12.0
	add_child(lamp)
