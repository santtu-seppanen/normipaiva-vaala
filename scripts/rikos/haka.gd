extends "res://scripts/rikos/osa.gd"
## Kajaanin Haka kotiottelussa (#51) Kajaanin liikuntapuiston kentällä. Kentän (nurmi, rata, viivat, maalit, kulmaliput)
## rakentaa `kajaani.gd _build_liikuntapuisto`; tämä osa tuo vain vaihtopenkin ja ottelun (pelaajat, yleisö, koju).
## Kaikki paikat ovat kentän kehyksessä (`_kentta`: origo keskipisteessä LP_C, +Z = pituusakseli LP_U etelään, +X itään),
## joten ottelu on samassa asennossa kuin viivat (kenttä on 4,7° kallellaan). Katsomo on länsilaidalla (kartta.json
## 706889996, Lönnrotinkatu 1c).
## Lauantaisin klo 15–16.50 Haka pelaa kotiottelun (vastustajana Ilves, ei tuloksia: Haka oli syksyllä 1993 lähellä
## liigaa, mutta lopputulosta ei näytetä). Katsomon edessä yleisö ja Hakan kannattaja (talker "hakafani": "melkein
## liigaan", kerrotaan-muodossa), päädyssä makkarakoju (makkara ja kahvi). Kerran ottelussa pallo lentää yli kentän
## pohjoispään: pelaaja hakee pallon (E) ja vie sen rajamiehelle (E) -> maine +1 kerran ("haka_pallo").
## Pelaajat liikkuvat yksinkertaisella mallilla: muodostelma siirtyy pallon mukana, lähin pelaaja jahtaa palloa,
## pallo kulkee syöttöinä kaarena ja välillä laukauksena maalille (veto ohi tai maalivahdille).

const B := preload("res://scripts/build.gd")
const Looks := preload("res://scripts/looks.gd")

const Kajaani := preload("res://scripts/kajaani.gd")
const C := Vector2.ZERO  # kentän keskipiste kentän kehyksessä (kajaani.gd LP_C)
const PITCH := Vector2(64.0, 100.0)  # leveys (x) ja pituus (z); maalit päädyissä z = ±50 (= kajaani.gd LP_KENTTA)
const TRACK_OUT := Vector2(42.0, 84.0)  # juoksuradan ulkoreuna (puolikkaat): LP_SADE + 4 rataa, LP_SUORA / 2 + sama
const NOSTO := 0.08  # liikuntapuiston nurmen nosto maanpinnasta (kajaani.gd _build_liikuntapuisto)
const OTTELU := Vector2(15 * 60, 16 * 60 + 50)
const LAUANTAI := 5
const NAKYY_R := 320.0
const PUHE_R := 2.4
const NOSTO_R := 1.5
const MAINE := 1.0
const HAKA_PAITA := Color(0.78, 0.1, 0.12)  # arvio (V-126)
const HAKA_HOUSUT := Color(0.08, 0.08, 0.1)
const ILVES_PAITA := Color(0.95, 0.82, 0.15)
const ILVES_HOUSUT := Color(0.1, 0.42, 0.2)
const MAKKARA_HINTA := 2.5
const KAHVI_HINTA := 1.0
## 4-4-2 omalla puoliskolla: [x (osuus leveydestä -0.5..0.5), syvyys (0 = oma maali, 1 = keskiviiva)].
const MUOTO := [[0.0, 0.03], [-0.32, 0.28], [-0.11, 0.24], [0.11, 0.24], [0.32, 0.28], [-0.34, 0.62], [-0.12, 0.56],
	[0.12, 0.56], [0.34, 0.62], [-0.1, 0.9], [0.1, 0.92]]
const FANI_EKA := "Moro! Tuu kattoon. Haka on tänä vuonna ollu niin lähellä, että melkein haistaa liigan."
const FANI_HELLO := ["No nyt! Paina ääntä, Haka tarvii sua.", "Kato tuota kymppiä. Kajaanin oma poika, kaikki on täältä.",
	"Ilves on kova, mutta kotikentällä me ollaan kovempia."]
const FANI_LIIGA := "Kerrotaan, että joukkueen pelaajista melkein kaikki on kajaanilaisen jalkapallokoulun kasvatteja. " + \
	"Kolmanneksi Ykkösessä, ja karsinnoissa vielä mahollisuus. Mää en sano mitään, ettei mee jinxiksi."
const FANI_KARSINTA := "Karsinnan kotipeleissä oli kuulemma tuhat katsojaa joka kerta. Koko Kajaani tuli. Ja Oulussa oli " + \
	"kaks ja puol tuhatta. Kai sää kuulit, miten siinä kävi? No, ei puhuta siitä."
const FANI_MAKKARA := "Makkara päädystä. Sinappia ja ketsuppia, kahvi tulee termarista. Ei oo liigatasoa, mutta on meijän."
const KUULUTUS := "Kuulutus: \"Tervetuloa Liikuntapuistoon! Tänään kotikentällä Kajaanin Haka ja Ilves. " + \
	"Makkaraa ja kahvia katsomon päädystä!\""

var tavattu := false
var pallo_day := -1  # pallo lensi yli tänään
var pallossa_day := -1  # pelaaja nosti pallon
var palautus_day := -1
var palautukset := 0
var _kuulutus_day := -1

var _kentta: Node3D  # kentän kehys ja vaihtopenkki (aina)
var _v: Dictionary = {}  # ottelu: juuri, pelaajat, pallo, yleisö, fani, myyjä, rajamies, ylilyönti
var _deck: Array = []
var _t := 0.0
var _hold := -1  # pallon haltija (indeksi pelaajiin) tai -1 = lennossa
var _fly := {}  # pallon lento: from, to, t, dur, h, kind
var _poss := 0  # 0 = Haka, 1 = Ilves
var _next_pass := 1.5
var _yli_t := 25.0  # aika ylilyöntiin, kun pelaaja on lähellä
var _kupla_t := 0.0
var _rak_ruudut := 0  # montako ruutua viime rakennus kesti (testi)
var _rakentuu := false  # ottelun rakennus kesken (usean ruudun aikana)


func _init() -> void:
	talkers = ["hakafani"]


func ottelu() -> bool:
	return game._weekday() == LAUANTAI and game._between(game.clock_min, OTTELU)


## Kentän kehyksen piste (x itään, z etelään) kajaani.gd:n kehykseen.
static func _k2(x: float, z: float) -> Vector2:
	return Kajaani.LP_C + Kajaani.LP_U.orthogonal() * x + Kajaani.LP_U * z


## Nurmen pinta kentän kehyksen pisteessä (kehys on vaakasuora ja korkeudella 0, joten y on sama kuin kajaani.gd:ssä).
func _y(k: Node3D, x: float, z: float) -> float:
	var p := _k2(x, z)
	return k.h(p.x, p.y) + NOSTO


## Kajaani.gd:n kehyksen paikka kentän kehykseen.
func _paik(p: Vector3) -> Vector3:
	return _kentta.transform.affine_inverse() * p


# --- Kenttä -------------------------------------------------------------------------------------------------------

func _rakenna_kentta(k: Node3D) -> void:
	_kentta = Node3D.new()
	_kentta.name = "HakaKentta"
	k.add_child(_kentta)
	_kentta.position = Vector3(Kajaani.LP_C.x, 0.0, Kajaani.LP_C.y)
	_kentta.rotation.y = atan2(Kajaani.LP_U.x, Kajaani.LP_U.y)  # +Z = LP_U, +X = LP_U.orthogonal()
	# Vaihtopenkki katsomon puolella keskiviivan kohdalla, sivurajan ja radan välissä.
	var bp := Vector2(-PITCH.x / 2.0 - 2.4, 0)
	var by := _y(k, bp.x, bp.y)
	B.mesh(_kentta, B.boxm(Vector3(0.6, 0.45, 5.0)), Vector3(bp.x, by + 0.28, bp.y), Color(0.2, 0.3, 0.6))
	B.mesh(_kentta, B.boxm(Vector3(0.1, 1.5, 5.2)), Vector3(bp.x - 0.4, by + 0.8, bp.y), Color(0.85, 0.85, 0.88))


# --- Ottelu ------------------------------------------------------------------------------------------------------

## Ruudun tauko rakennuksen keskellä; false, jos ottelun juuri vapautui sillä välin (Kajaanista poistuttiin).
func _tauko(root: Node3D) -> bool:
	await game.get_tree().process_frame
	return is_instance_valid(root) and is_instance_valid(_kentta)


## Ottelun n. 55 hahmoa rakennetaan usean ruudun aikana (6 hahmoa ruudussa), ettei kenttää lähestyttäessä nykäise
## (V-139). Juuri on piilossa ja `_v` tyhjä, kunnes kaikki on valmista.
func _rakenna_ottelu(k: Node3D) -> void:
	_rakentuu = true
	var f0 := Engine.get_process_frames()
	var root := Node3D.new()
	root.name = "HakaOttelu"
	root.visible = false
	_kentta.add_child(root)
	var pelaajat: Array = []
	var rng := RandomNumberGenerator.new()
	rng.seed = 51
	for team in 2:
		for i in 11:
			var keeper := i == 0
			var paita: Color = (HAKA_PAITA if team == 0 else ILVES_PAITA)
			if keeper:
				paita = Color(0.15, 0.15, 0.15) if team == 0 else Color(0.2, 0.45, 0.85)
			var ch := Looks.make(root, {"shirt": paita, "pants": HAKA_HOUSUT if team == 0 else ILVES_HOUSUT, "shorts_y": 0.62, "sleeve_x": 0.22, "bare_skin": Color(0.9, 0.72, 0.6),
				"shoes": Color(0.08, 0.08, 0.08), "shoe": "lenkkari", "hair": ["Hair_Buzzed", "Hair_SimpleParted"][rng.randi() % 2],
				"hair_color": Color(rng.randf_range(0.15, 0.7), rng.randf_range(0.1, 0.5), 0.1), "height": rng.randf_range(1.74, 1.9),
				"stripes": false})
			ch.set_meta("team", team)
			ch.set_meta("i", i)
			ch.play("Idle", 0.0)
			ch.anim.advance(rng.randf() * 2.0)
			pelaajat.append(ch)
			ch.position = _koti(k, team, i, Vector2.ZERO)
			if i % 6 == 5 and not await _tauko(root):
				_rakentuu = false
				return
	var tuomari := Looks.make(root, {"shirt": Color(0.06, 0.06, 0.07), "pants": Color(0.06, 0.06, 0.07), "shorts_y": 0.62, "sleeve_x": 0.22, "bare_skin": Color(0.9, 0.72, 0.6),
		"shoes": Color(0.05, 0.05, 0.05), "shoe": "lenkkari", "hair": "Hair_Buzzed", "hair_color": Color(0.2, 0.15, 0.1), "height": 1.8})
	tuomari.play("Idle", 0.0)
	tuomari.position = Vector3(C.x - 10.0, _y(k, C.x - 10.0, C.y + 6.0), C.y + 6.0)  # keskiympyrän sivulla, ei kartan origossa
	var pallo := Node3D.new()
	root.add_child(pallo)
	B.mesh(pallo, B.sphere(0.11, 12), Vector3.ZERO, Color(0.97, 0.97, 0.95))
	for a in 5:
		B.mesh(pallo, B.sphere(0.035, 6), Vector3(cos(a * TAU / 5.0), 0.3, sin(a * TAU / 5.0)).normalized() * 0.1, Color(0.08, 0.08, 0.08))
	# Ylilyöty pallo pohjoispään takana (nostettava) ja rajamies vaihtopenkin luona (pallo palautetaan hänelle).
	var yli := Node3D.new()
	root.add_child(yli)
	B.mesh(yli, B.sphere(0.11, 12), Vector3(0, 0.11, 0), Color(0.97, 0.97, 0.95))
	for a in 5:
		B.mesh(yli, B.sphere(0.035, 6), Vector3(0, 0.11, 0) + Vector3(cos(a * TAU / 5.0), 0.3, sin(a * TAU / 5.0)).normalized() * 0.1, Color(0.08, 0.08, 0.08))
	yli.visible = false
	yli.position = yli_paikka(k)  # latauksen jälkeen pallo on yhä kentän takana, ei origossa
	var raja := Looks.make(root, {"shirt": Color(0.06, 0.06, 0.07), "pants": Color(0.06, 0.06, 0.07), "shorts_y": 0.62, "sleeve_x": 0.22, "bare_skin": Color(0.9, 0.72, 0.6),
		"shoes": Color(0.05, 0.05, 0.05), "shoe": "lenkkari", "hair": "Hair_SimpleParted", "hair_color": Color(0.5, 0.45, 0.4), "height": 1.76})
	var rp := C + Vector2(-PITCH.x / 2.0 - 1.5, 12.0)
	raja.position = Vector3(rp.x, _y(k, rp.x, rp.y), rp.y)
	raja.rotation.y = B.yaw_to(Vector3(1, 0, 0))
	raja.play("Idle", 0.0)
	var lippu := Node3D.new()
	B.tube(lippu, Vector3(0, -0.05, 0), Vector3(0, 0.45, 0), 0.01, Color(0.9, 0.9, 0.9))
	B.mesh(lippu, B.boxm(Vector3(0.01, 0.2, 0.25)), Vector3(0, 0.35, 0.13), Color(0.95, 0.75, 0.1))
	raja.attach("hand_r", lippu, Vector3(0, -0.03, 0.02))
	# Yleisö katsomon edessä (radan ja katsomon välissä) ja kannattaja eturivissä.
	var yleiso: Array = []
	var body := StaticBody3D.new()
	root.add_child(body)
	var takit := [Color(0.2, 0.3, 0.55), Color(0.55, 0.15, 0.15), Color(0.3, 0.3, 0.3), Color(0.75, 0.7, 0.6), Color(0.15, 0.35, 0.25),
		Color(0.85, 0.85, 0.8), Color(0.45, 0.3, 0.2)]
	for i in 28:
		var row := i % 2
		var z := C.y - 24.0 + float(i / 2) * 3.5 + rng.randf_range(-0.6, 0.6)
		var x := C.x - TRACK_OUT.x - 1.8 - row * 1.3 + rng.randf_range(-0.2, 0.2)
		var p := Looks.make(root, {"model": "female" if rng.randf() < 0.35 else "male", "shirt": takit[rng.randi() % takit.size()],
			"pants": Color(0.15, 0.17, 0.25), "jeans": rng.randf() < 0.5, "shoes": Color(0.15, 0.12, 0.1),
			"hair": ["Hair_Buzzed", "Hair_SimpleParted", "Hair_Long", "Hair_Buns"][rng.randi() % 4],
			"hair_color": Color(rng.randf_range(0.1, 0.8), rng.randf_range(0.08, 0.6), 0.1), "height": rng.randf_range(1.6, 1.88)})
		p.position = Vector3(x, _y(k, x, z), z)
		p.rotation.y = B.yaw_to(Vector3(1, 0, rng.randf_range(-0.3, 0.3)))
		p.play("Idle", 0.0)
		p.anim.advance(rng.randf() * 3.0)
		yleiso.append(p)
		if i % 6 == 5 and not await _tauko(root):
			_rakentuu = false
			return
	var fp := C + Vector2(-TRACK_OUT.x - 1.6, 2.0)
	var fani := Looks.make(root, {"shirt": HAKA_PAITA, "pants": Color(0.1, 0.12, 0.2), "jeans": true, "shoes": Color(0.9, 0.9, 0.88),
		"shoe": "lenkkari", "hair": "Hair_Buzzed", "hair_color": Color(0.35, 0.25, 0.15), "beard": true, "belly": 0.5, "height": 1.8})
	fani.position = Vector3(fp.x, _y(k, fp.x, fp.y), fp.y)
	fani.rotation.y = B.yaw_to(Vector3(1, 0, 0))
	fani.play("Idle", 0.0)
	var huivi := Node3D.new()  # kannattajahuivi kaulassa
	B.mesh(huivi, B.cyl(0.11, 0.12, 0.07, 14), Vector3.ZERO, HAKA_PAITA)
	B.mesh(huivi, B.boxm(Vector3(0.08, 0.32, 0.02)), Vector3(0.05, -0.17, -0.12), HAKA_PAITA)
	B.mesh(huivi, B.boxm(Vector3(0.082, 0.05, 0.022)), Vector3(0.05, -0.25, -0.12), Color(0.95, 0.95, 0.95))
	fani.attach("neck_01", huivi, Vector3(0, -0.02, 0.0))
	# Kannattaja huutaa kentän yli ("Hae se! Rajamiehelle!", 100+ m): kupla ilman etäisyysrajaa (B.BUBBLE_RANGE).
	var kupla := B.bubble(fani, Vector3(0, 2.0, 0), Color.WHITE, 0.7, true, 0.0)
	# Makkarakoju katsomon eteläpäädyssä: koju, katos, kyltti, grilli ja myyjä tiskin takana.
	var kp := C + Vector2(-TRACK_OUT.x - 4.0, 30.0)
	var ky := _y(k, kp.x, kp.y)
	var koju := Node3D.new()
	root.add_child(koju)
	koju.position = Vector3(kp.x, ky, kp.y)
	koju.rotation.y = B.yaw_to(Vector3(1, 0, 0))  # tiski radan puolelle (+X)
	B.mesh(koju, B.boxm(Vector3(2.4, 1.0, 0.7)), Vector3(0, 0.5, -0.0), Color(0.85, 0.8, 0.7))
	B.mesh(koju, B.boxm(Vector3(2.5, 0.05, 0.8)), Vector3(0, 1.02, 0), Color(0.55, 0.38, 0.22))
	for sx: float in [-1.15, 1.15]:
		B.mesh(koju, B.boxm(Vector3(0.06, 1.3, 0.06)), Vector3(sx, 1.65, 0.6), Color(0.4, 0.4, 0.42))
		B.mesh(koju, B.boxm(Vector3(0.06, 1.3, 0.06)), Vector3(sx, 1.65, -0.6), Color(0.4, 0.4, 0.42))
	B.mesh(koju, B.boxm(Vector3(2.6, 0.06, 1.6)), Vector3(0, 2.32, 0), Color(0.78, 0.12, 0.12))
	var kyltti := B.sign_plate(koju, "MAKKARA 2,50 · KAHVI 1,-", Color(0.98, 0.95, 0.85), Color(0.6, 0.08, 0.08), 0.22, 34)
	kyltti.position = Vector3(0, 2.05, -0.42)
	kyltti.rotation.y = PI  # etupuoli -Z = asiakkaan puolelle
	B.mesh(koju, B.boxm(Vector3(0.7, 0.08, 0.4)), Vector3(0.6, 1.08, 0.05), Color(0.1, 0.1, 0.1))  # grilli
	for s in 4:
		var mk := B.mesh(koju, B.cyl(0.018, 0.018, 0.16, 8), Vector3(0.38 + s * 0.14, 1.14, 0.05), Color(0.6, 0.25, 0.15))
		mk.rotation.x = PI / 2.0
	B.mesh(koju, B.cyl(0.07, 0.07, 0.3, 10), Vector3(-0.7, 1.2, 0.05), Color(0.75, 0.1, 0.1))  # termari
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = Vector3(2.4, 1.0, 0.7)
	cs.shape = bs
	var kb := StaticBody3D.new()
	koju.add_child(kb)
	kb.position = Vector3(0, 0.5, 0)
	kb.add_child(cs)
	var myyja := Looks.make(koju, {"model": "female", "shirt": Color(0.9, 0.9, 0.88), "pants": Color(0.2, 0.2, 0.25),
		"shoes": Color(0.2, 0.15, 0.1), "hair": "Hair_Buns", "hair_color": Color(0.6, 0.5, 0.4), "height": 1.64, "belly": 0.4})
	myyja.position = Vector3(0, 0, 0.75)
	myyja.rotation.y = 0.0  # hahmon kasvot ovat -Z: tiskin yli asiakkaaseen (myyntipaikka z = -1.2)
	myyja.play("Idle", 0.0)
	var myynti: Vector3 = koju.transform * Vector3(0, 0, -1.2)  # kentän kehyksessä
	_v = {"root": root, "pelaajat": pelaajat, "tuomari": tuomari, "pallo": pallo, "yli": yli, "raja": raja, "yleiso": yleiso,
		"fani": fani, "kupla": kupla, "myyja": myyja, "myynti": myynti, "koju": koju}
	_hold = 9
	_poss = 0
	_fly = {}
	_rakentuu = false
	_rak_ruudut = Engine.get_process_frames() - f0


## Pelaajan kotipaikka: joukkue 0 (Haka) puolustaa etelämaalia (+z), joukkue 1 pohjoismaalia (-z). Muodostelma siirtyy
## pallon mukana (pallo suhteessa keskipisteeseen) ja hyökkäävä joukkue nousee.
func _koti(k: Node3D, team: int, i: int, ball: Vector2) -> Vector3:
	var f: Array = MUOTO[i]
	var dirz := 1.0 if team == 0 else -1.0  # oma maali
	var depth: float = f[1]
	var hz := PITCH.y / 2.0
	var z := dirz * (hz - depth * hz)
	var x: float = f[0] * PITCH.x
	if i > 0:
		x += ball.x * 0.35
		z += ball.y * 0.45 + (-dirz * 8.0 if team == _poss else dirz * 4.0)
	else:
		z = dirz * (hz - 2.0) + clampf(ball.y * 0.05, -2.0, 2.0)
		x = clampf(ball.x * 0.1, -3.0, 3.0)
	var w := C + Vector2(clampf(x, -PITCH.x / 2.0 + 1.0, PITCH.x / 2.0 - 1.0), clampf(z, -hz + 0.5, hz - 0.5))
	return Vector3(w.x, _y(k, w.x, w.y), w.y)


func _pallo2() -> Vector2:
	var p: Vector3 = (_v.pallo as Node3D).position
	return Vector2(p.x - C.x, p.z - C.y)


func _sim(k: Node3D, dt: float) -> void:
	_t += dt
	var pelaajat: Array = _v.pelaajat
	var pallo: Node3D = _v.pallo
	var bp := _pallo2()
	# Pallo: haltijan jaloissa tai lennossa.
	if _hold >= 0:
		var h: Node3D = pelaajat[_hold]
		var fwd := -h.global_basis.z
		pallo.position = h.position + Vector3(fwd.x, 0, fwd.z).normalized() * 0.45 + Vector3(0, 0.16, 0)
		_next_pass -= dt
		if _next_pass <= 0.0:
			_potku(k)
	elif not _fly.is_empty():
		_fly.t += dt
		var u: float = clampf(_fly.t / _fly.dur, 0.0, 1.0)
		var a: Vector3 = _fly.from
		var b: Vector3 = _fly.to
		pallo.position = a.lerp(b, u) + Vector3(0, sin(u * PI) * _fly.h, 0)
		if u >= 1.0:
			_saapuu(k)
	# Pelaajat: lähin kummastakin joukkueesta jahtaa palloa, muut muodostelmaan.
	var lahin := [-1, -1]
	var ld := [INF, INF]
	for n in pelaajat.size():
		var ch: Node3D = pelaajat[n]
		var t: int = ch.get_meta("team")
		if ch.get_meta("i") == 0:
			continue
		var d := Vector2(ch.position.x - pallo.position.x, ch.position.z - pallo.position.z).length()
		if d < ld[t]:
			ld[t] = d
			lahin[t] = n
	for n in pelaajat.size():
		var ch: Node3D = pelaajat[n]
		var t: int = ch.get_meta("team")
		var target := _koti(k, t, ch.get_meta("i"), bp)
		var speed := 2.2
		if n == lahin[t] and n != _hold:
			target = Vector3(pallo.position.x, target.y, pallo.position.z)
			speed = 5.0
		if n == _hold:
			var goal_z := C.y + (-PITCH.y / 2.0 if t == 0 else PITCH.y / 2.0)
			target = Vector3(ch.position.x * 0.9 + C.x * 0.1, target.y, goal_z)
			speed = 3.6
		var d3 := target - ch.position
		d3.y = 0.0
		var dist := d3.length()
		var anim := "Idle"
		if dist > 0.6:
			var step := minf(dist, speed * dt)
			ch.position += d3 / dist * step
			ch.position.y = _y(k, ch.position.x, ch.position.z)
			ch.rotation.y = lerp_angle(ch.rotation.y, B.yaw_to(d3), minf(1.0, dt * 8.0))
			anim = "Sprint" if speed > 4.0 and dist > 3.0 else "Walk"
		else:
			var to_b := Vector3(pallo.position.x - ch.position.x, 0, pallo.position.z - ch.position.z)
			if to_b.length() > 0.1:
				ch.rotation.y = lerp_angle(ch.rotation.y, B.yaw_to(to_b), minf(1.0, dt * 4.0))
		if ch.get_meta("anim", "") != anim:
			ch.set_meta("anim", anim)
			ch.play(anim, 0.25)
	# Tuomari seuraa palloa sivusta.
	var tm: Node3D = _v.tuomari
	var tt := Vector3(pallo.position.x - 10.0, 0, pallo.position.z + 6.0)
	var dd := tt - tm.position
	dd.y = 0.0
	if dd.length() > 1.0:
		tm.position += dd.normalized() * minf(dd.length(), 3.0 * dt)
		tm.position.y = _y(k, tm.position.x, tm.position.z)
		tm.rotation.y = B.yaw_to(dd)
		if tm.get_meta("anim", "") != "Walk":
			tm.set_meta("anim", "Walk")
			tm.play("Walk", 0.3)
	elif tm.get_meta("anim", "") != "Idle":
		tm.set_meta("anim", "Idle")
		tm.play("Idle", 0.3)


## Haltija potkaisee: maalin lähellä laukaus, muuten syöttö joukkuetoverille eteenpäin.
func _potku(k: Node3D) -> void:
	var pelaajat: Array = _v.pelaajat
	var h: Node3D = pelaajat[_hold]
	var t: int = h.get_meta("team")
	var goal_z := C.y + (-PITCH.y / 2.0 if t == 0 else PITCH.y / 2.0)
	var from: Vector3 = (_v.pallo as Node3D).position
	Sfx.play_at(_kentta.to_global(from), "punch", -14.0, 1.6)
	if absf(from.z - goal_z) < 24.0:
		var gx := C.x + randf_range(-6.0, 6.0)
		_fly = {"from": from, "to": Vector3(gx, _y(k, gx, goal_z) + 0.1, goal_z - signf(goal_z - C.y) * -0.5), "t": 0.0,
			"dur": 0.9, "h": randf_range(0.6, 2.2), "kind": "veto", "team": t}
		_hold = -1
		return
	var best := -1
	var bs := -INF
	for n in pelaajat.size():
		var ch: Node3D = pelaajat[n]
		if n == _hold or ch.get_meta("team") != t:
			continue
		var fwd := (from.z - ch.position.z) * (1.0 if t == 0 else -1.0)  # eteenpäin kohti vastustajan maalia
		var d := Vector2(ch.position.x - from.x, ch.position.z - from.z).length()
		var s := fwd * 0.4 - absf(d - 15.0) * 0.5 + randf_range(0.0, 8.0)
		if s > bs:
			bs = s
			best = n
	var tgt: Node3D = pelaajat[best]
	var to := tgt.position + Vector3(0, 0.12, 0)
	var dist := Vector2(to.x - from.x, to.z - from.z).length()
	_fly = {"from": from, "to": to, "t": 0.0, "dur": clampf(dist / 16.0, 0.4, 2.0), "h": clampf(dist * 0.08, 0.2, 4.0),
		"kind": "syotto", "team": t, "kohde": best}
	_hold = -1


func _saapuu(k: Node3D) -> void:
	var pelaajat: Array = _v.pelaajat
	var kind: String = _fly.kind
	var t: int = _fly.team
	if kind == "veto":
		# Maalivahti ottaa kiinni tai pallo menee ohi (maalipotku): tuloksia ei pidetä.
		var keeper := 11 if t == 0 else 0
		_hold = keeper
		_poss = 1 - t
		_next_pass = 1.2
		var kupla: Label3D = _v.kupla
		kupla.text = ["Voi ei! Melkein!", "Tolppa!", "Hyvä yritys, Haka!", "Torjunta! Ei se mittään."].pick_random() if t == 0 \
			else ["Huh! Hyvä veska!", "Ohi, ohi!", "Puolustus herätys!"].pick_random()
		_kupla_t = 2.5
		_fly = {}
		return
	var kohde: int = _fly.kohde
	# Vastustajan lähin voi katkaista syötön.
	var to: Vector3 = _fly.to
	var cut := -1
	for n in pelaajat.size():
		var ch: Node3D = pelaajat[n]
		if ch.get_meta("team") == t:
			continue
		if Vector2(ch.position.x - to.x, ch.position.z - to.z).length() < 4.0 and randf() < 0.45:
			cut = n
			break
	_hold = cut if cut >= 0 else kohde
	_poss = (pelaajat[_hold] as Node3D).get_meta("team")
	_next_pass = randf_range(1.0, 2.6)
	_fly = {}


## Ylilyönti: pallo lentää pohjoispään yli kentän ulkopuolelle; peli jatkuu varapallolla.
func ylilyonti(k: Node3D) -> void:
	pallo_day = game.day
	var yli: Node3D = _v.yli
	var p := yli_paikka(k)
	yli.position = p
	yli.visible = true
	Sfx.play_at(_kentta.to_global(p), "whoosh", -6.0)
	game._show_message("Pallo lentää pohjoispään yli kentän taakse! Kuulutus: \"Pallo kadulle. Olisiko joku ystävällinen ja toisi sen rajamiehelle?\"", 4.5)
	(_v.kupla as Label3D).text = "Hae se! Rajamiehelle!"
	_kupla_t = 3.0


func yli_paikka(k: Node3D) -> Vector3:
	var q := C + Vector2(12.0, -TRACK_OUT.y - 8.0)
	return Vector3(q.x, _y(k, q.x, q.y), q.y)


func _nayta(on: bool) -> void:
	if _v.is_empty() or not is_instance_valid(_v.root):
		return
	(_v.root as Node3D).visible = on
	(_v.yli as Node3D).visible = pallo_day == game.day and pallossa_day != game.day  # juuren lapsi: piiloon sen mukana


# --- Logiikka ------------------------------------------------------------------------------------------------------

func tick_kajaani(e: bool) -> void:
	var k: Node3D = game.kajaani
	if k == null or not k.built:
		return
	if _kentta == null or not is_instance_valid(_kentta):
		_v = {}
		_rakentuu = false
		_rakenna_kentta(k)
	var d0: int = game.day
	# Pallo pelaajalla: ottelu jatkuu (lisäaika), kunnes pallo on palautettu, ettei se jää käteen.
	var on: bool = ottelu() or (pallossa_day == d0 and palautus_day != d0 and game._weekday() == LAUANTAI)
	var w: Node3D = k.walker
	var wp: Vector3 = _paik(k.mopo.position if k.riding else w.position)  # kentän kehyksessä
	var dist := Vector2(wp.x - C.x, wp.z - C.y).length()
	if not on and not _v.is_empty():
		# Ottelu ohi: n. 55 hahmoa pois muistista (rakennetaan uudelleen seuraavana lauantaina).
		if is_instance_valid(_v.root):
			(_v.root as Node3D).queue_free()
		_v = {}
	if on and _v.is_empty() and dist < NAKYY_R and not _rakentuu:
		_rakenna_ottelu(k)  # vasta näköetäisyydellä
	if _v.is_empty():
		return
	var nakyy: bool = on and dist < NAKYY_R
	_nayta(nakyy)
	if not nakyy:
		return
	var dt: float = game.get_process_delta_time()
	_sim(k, dt)
	var d: int = game.day
	if dist < 150.0 and _kuulutus_day != d:
		_kuulutus_day = d
		game._show_message(KUULUTUS, 4.5)
	if dist < 110.0 and pallo_day != d:
		_yli_t -= dt
		if _yli_t <= 0.0:
			_yli_t = 25.0
			ylilyonti(k)
	var kupla: Label3D = _v.kupla
	_kupla_t -= dt
	if _kupla_t <= 0.0 and kupla.text != "":
		kupla.text = ""
	if game._talk_box.is_open() or k.riding or game._hint.text != "":
		return
	var yli: Node3D = _v.yli
	if yli.visible and Vector2(wp.x - yli.position.x, wp.z - yli.position.z).length() < NOSTO_R:
		game._hint.text = "%s Nosta pallo" % Settings.cap("interact")
		if e and Engine.get_process_frames() != game._talk_end_frame:
			nosta()
		return
	var raja: Node3D = _v.raja
	if pallossa_day == d and palautus_day != d and Vector2(wp.x - raja.position.x, wp.z - raja.position.z).length() < 2.6:
		game._hint.text = "%s Anna pallo rajamiehelle" % Settings.cap("interact")
		if e and Engine.get_process_frames() != game._talk_end_frame:
			palauta()
		return
	var my: Vector3 = _v.myynti
	if Vector2(wp.x - my.x, wp.z - my.z).length() < 1.6:
		game._hint.text = "%s Makkara (%s mk)   %s Kahvi (%s mk)" % [Settings.cap("interact"), game._eur(MAKKARA_HINTA),
			Settings.cap("eat"), game._eur(KAHVI_HINTA)]
		game._eat_varattu = Engine.get_process_frames()  # T ostaa kahvin: syömisvalikko ei aukea (main.gd _indoor_eat)
		if e and Engine.get_process_frames() != game._talk_end_frame:
			osta("makkara")
		elif Input.is_action_just_pressed("eat"):
			osta("kahvi")
		return
	var fani: Node3D = _v.fani
	if Vector2(wp.x - fani.position.x, wp.z - fani.position.z).length() < PUHE_R:
		game._talk_hint("hakafani", fani, true)


func nosta() -> void:
	pallossa_day = game.day
	(_v.yli as Node3D).visible = false
	Sfx.play("pickup", -4.0)
	game._show_message("Nahkapallo, märkä nurmesta ja vähän kulunut. Vie se rajamiehelle vaihtopenkin luo.", 3.5)
	game.kajaani.block_interact()


func palauta() -> void:
	palautus_day = game.day
	palautukset += 1
	Sfx.play("cloth", -4.0)
	var info := ""
	if game.tilat.first("haka_pallo", 0.3):
		game.maine = clampf(game.maine + MAINE, 0.0, 100.0)
		info = " Maine +%d." % int(MAINE)
	game.mielihyva = clampf(game.mielihyva + 2.0, 0.0, 100.0)
	(_v.kupla as Label3D).text = "Hyvä! Kunnon kajaanilainen!"
	_kupla_t = 3.0
	Sfx.play("aplodit_sali", -8.0)
	game._show_message("Rajamies nostaa lippua kiitokseksi. Kuulutus: \"Kiitos pallonhakijalle!\" Katsomosta taputetaan.%s" % info, 4.0)
	game.kajaani.block_interact()


func osta(mita: String) -> void:
	var hinta := MAKKARA_HINTA if mita == "makkara" else KAHVI_HINTA
	if game.money < hinta:
		game._show_message("Rahat ei riitä. Myyjä: \"Ei se mittään, ens kerralla.\"", 2.5)
		return
	game.money -= hinta
	Sfx.play("coin", -4.0)
	game.tilat.first("haka_makkara" if mita == "makkara" else "haka_kahvi", 0.1)
	if mita == "makkara":
		game._eat(0.35)
		game.mielihyva = clampf(game.mielihyva + 1.5, 0.0, 100.0)
		game._show_message("Grillimakkara sinapilla, pahvialustalla. Katsomossa makkara maistuu aina paremmalta. −%s mk." % game._eur(hinta), 3.5)
	else:
		game.tilat.add("vireys", 0.08)
		game.mielihyva = clampf(game.mielihyva + 0.5, 0.0, 100.0)
		game._show_message("Termarikahvi muovimukista. Kuumaa ja vahvaa. −%s mk." % game._eur(hinta), 3.0)
	game.kajaani.block_interact()


# --- Puhe ----------------------------------------------------------------------------------------------------------

func hello(who: String) -> String:
	if who != "hakafani":
		return ""
	var eka := not tavattu
	tavattu = true
	game.tilat.first("haka_fani", 0.1)
	if not _v.is_empty():
		(_v.fani as Node3D).play("Idle_Talking", 0.3)
	return FANI_EKA if eka else FANI_HELLO.pick_random()


func options(who: String, o: Array) -> void:
	if who != "hakafani":
		return
	o.append(game._opt("hk_liiga", "Miten Hakalla menee?", true, "", true))
	o.append(game._opt("hk_karsinta", "Mitä karsinnoissa tapahtu?"))
	o.append(game._opt("hk_makkara", "Mistä saa makkaraa?"))


func choose(id: String) -> bool:
	if not id.begins_with("hk_"):
		return false
	match id:
		"hk_liiga":
			game._talk_box.reply(FANI_LIIGA, game._talk_options(), "")
		"hk_karsinta":
			game._talk_box.reply(FANI_KARSINTA, game._talk_options(), "")
		"hk_makkara":
			game._talk_box.reply(FANI_MAKKARA, game._talk_options(), "Makkarakoju on katsomon eteläpäädyssä.")
	return true


func save_to(cfg: ConfigFile) -> void:
	cfg.set_value("rikos_haka", "tila", {"tavattu": 1 if tavattu else 0, "pallo_day": pallo_day, "pallossa_day": pallossa_day,
		"palautus_day": palautus_day, "palautukset": palautukset})


func load_from(cfg: ConfigFile) -> void:
	var d := _ints(cfg.get_value("rikos_haka", "tila", {}))
	tavattu = d.get("tavattu", 0) == 1
	pallo_day = d.get("pallo_day", -1)
	pallossa_day = d.get("pallossa_day", -1)
	palautus_day = d.get("palautus_day", -1)
	palautukset = d.get("palautukset", 0)


func tavarat() -> Array:
	if pallossa_day == game.day and palautus_day != game.day:
		return [["jalkapallo", "Jalkapallo", "Hakan ottelupallo. Vie se rajamiehelle vaihtopenkin luo."]]
	return []


# --- Testi: --scene=haka ---------------------------------------------------------------------------------------------

var _vikoja := 0


func _vika(t: String) -> void:
	_vikoja += 1
	print("TESTI VIKA haka: " + t)


func _tf(n: int) -> void:
	for i in n:
		await game.get_tree().process_frame


func _kuva(suffix: String) -> void:
	var path := "user://haka%s.png" % suffix
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--shot="):
			path = a.substr(7).replace(".png", "%s.png" % suffix)
	await game.get_tree().process_frame
	await RenderingServer.frame_post_draw
	game.get_viewport().get_texture().get_image().save_png(path)
	print("HAKA kuva " + path)


func _lahikuva(suffix: String, from: Vector3, at: Vector3, fov := 45.0) -> void:
	var prev: Camera3D = game.get_viewport().get_camera_3d()
	var cam := Camera3D.new()
	cam.far = 3000.0
	game.add_child(cam)
	cam.fov = fov
	cam.look_at_from_position(from, at)
	cam.make_current()
	await _tf(4)
	await _kuva(suffix)
	cam.queue_free()
	if prev != null:
		prev.make_current()


## Paikat kentän kehyksessä.
func _siirra(at_local: Vector3, look_local: Vector3) -> void:
	var k: Node3D = game.kajaani
	var w: Node3D = k.walker
	var p := _k2(at_local.x, at_local.z)
	w.position = Vector3(p.x, k.h(p.x, p.y) + 0.3, p.y)
	var d := look_local - at_local
	d.y = 0.0
	w.rotation.y = B.yaw_to(d) + _kentta.rotation.y
	w.velocity = Vector3.ZERO
	for i in 8:
		await game.get_tree().physics_frame
	await _tf(3)


func _g(k: Node3D, x: float, z: float, up: float) -> Vector3:
	var p := _k2(x, z)
	return k.to_global(Vector3(p.x, k.h(p.x, p.y) + up, p.y))


func testi(_arg: String) -> void:
	_vikoja = 0
	tavattu = false
	pallo_day = -1
	pallossa_day = -1
	palautus_day = -1
	for f in ["haka_pallo", "haka_fani", "haka_makkara", "haka_kahvi"]:
		game.tilat.firsts.erase(f)
	var tw := 0
	while (game.cutscene.busy or game.state != "ulkona") and tw < 600:
		await game.get_tree().process_frame
		tw += 1
	game._ensure_kajaani()
	game.kajaani.ensure_built()
	game._enter_kajaani()
	await _tf(30)
	var k: Node3D = game.kajaani
	# Aikaikkuna: perjantaina ei, lauantaina klo 14 ei, lauantaina klo 15.30 kyllä.
	game.day = 5
	game.clock_min = 15.5 * 60.0
	if ottelu():
		_vika("ottelu perjantaina")
	game.day = 6
	game.clock_min = 14.0 * 60.0
	if ottelu():
		_vika("ottelu lauantaina klo 14")
	game.clock_min = 15.5 * 60.0
	if not ottelu():
		_vika("ei ottelua lauantaina klo 15.30")
	game.money = 20.0
	_yli_t = 9999.0
	await _siirra(Vector3(C.x - TRACK_OUT.x - 6.0, 0, C.y + 8.0), Vector3(C.x, 0, C.y))
	await _tf(3)
	var rk := 0
	while _v.is_empty() and rk < 120:
		await game.get_tree().process_frame
		rk += 1
	print("HAKA ottelu rakentui %d ruudun aikana" % _rak_ruudut)
	if _rak_ruudut < 4:
		_vika("ottelu rakentui yhdessä ruudussa (%d)" % _rak_ruudut)
	await _tf(10)
	if _kentta == null or _v.is_empty():
		_vika("kenttä tai ottelu puuttuu")
		return
	print("HAKA kuulutus '%s'" % game._msg.text)
	if not game._msg.text.contains("Liikuntapuistoon"):
		_vika("kuulutus puuttuu")
	await _lahikuva("_01_ylhaalta", _g(k, C.x - 20.0, C.y + 120.0, 110.0), _g(k, C.x, C.y, 0.0), 55.0)
	await _lahikuva("_02_katsomosta", _g(k, C.x - TRACK_OUT.x - 7.0, C.y + 6.0, 6.0), _g(k, C.x + 5.0, C.y - 5.0, 0.0), 60.0)
	# Peli käyntiin hetkeksi.
	for i in 240:
		await game.get_tree().process_frame
	await _lahikuva("_03_peli", _g(k, C.x - TRACK_OUT.x + 2.0, C.y + 30.0, 6.0), (_v.pallo as Node3D).global_position, 55.0)
	var gz := C.y - PITCH.y / 2.0
	await _lahikuva("_04_maali", _g(k, C.x + 8.0, gz + 14.0, 2.2), _g(k, C.x, gz, 1.2), 50.0)
	var fani: Node3D = _v.fani
	await _lahikuva("_04b_penkki", _g(k, -PITCH.x / 2.0 + 5.0, 7.0, 2.5), _g(k, -PITCH.x / 2.0 - 2.4, 0.0, 0.5), 50.0)
	await _lahikuva("_05_fani", fani.global_position + Vector3(4.0, 1.6, 1.5), fani.global_position + Vector3(0, 1.0, 0), 45.0)
	var koju: Node3D = _v.koju
	await _lahikuva("_06_koju", koju.global_position + koju.global_basis * Vector3(1.5, 1.6, -4.5), koju.global_position + Vector3(0, 1.2, 0), 50.0)
	# Läpimenot (yleisö, fani, myyjä, rajamies).
	var Asento: GDScript = load("res://tools/testit/asento.gd")
	var lapi := 0
	for ch: Node3D in (_v.yleiso as Array) + [fani, _v.myyja, _v.raja]:
		lapi += Asento.solids(ch, k, 2.0)
	if lapi > 0:
		_vika("läpimenoja %d" % lapi)
	# Fani.
	await _siirra(fani.position + Vector3(-1.4, 0, 0.3), fani.position)
	await _tf(5)
	game._talk_open("hakafani", fani)
	await _tf(5)
	if not tavattu:
		_vika("fani ei tervehtinyt")
	game._talk_choose("hk_liiga")
	await _tf(3)
	if fani._current != "Idle_Talking":
		_vika("fani ei puhu keskustelun aikana (%s)" % fani._current)
	game._talk_box.close()
	await _tf(3)
	if fani._current == "Idle_Talking":
		_vika("fani jäi puheanimaatioon keskustelun jälkeen")
	# Makkara ja kahvi.
	var my: Vector3 = _v.myynti
	await _siirra(my, (_v.koju as Node3D).position)
	var m0: float = game.money
	osta("makkara")
	# Kahvi T:llä, kun repussa on syötävää: näppäin on kojun, syömisvalikko ei saa aueta (V-139).
	var pulla0: int = game.food.get("pulla", 0)
	game.food["pulla"] = pulla0 + 1
	await _tf(6)
	if not game._hint.text.contains("Kahvi"):
		_vika("kojun vihje puuttuu ('%s')" % game._hint.text)
	Input.action_press("eat")
	await _tf(3)
	Input.action_release("eat")
	await _tf(2)
	print("HAKA osto: rahat %.2f -> %.2f, syömisvalikko auki %s" % [m0, game.money, game._item_menu.is_open()])
	if game._item_menu.is_open():
		_vika("syömisvalikko aukesi kojulla T:llä")
		game._item_menu.visible = false
	game.food["pulla"] = pulla0
	if absf(m0 - game.money - MAKKARA_HINTA - KAHVI_HINTA) > 0.01:
		_vika("makkaran ja kahvin hinta ei täsmää (T ei ostanut kahvia)")
	# Ylilyönti, nosto ja palautus.
	var maine0: float = game.maine
	ylilyonti(k)
	await _tf(5)
	var yli: Node3D = _v.yli
	if not yli.visible:
		_vika("ylilyöty pallo ei näy")
	await _lahikuva("_07_ylilyonti", yli.global_position + Vector3(4.0, 2.2, 3.0), yli.global_position, 50.0)
	await _siirra(yli.position + Vector3(0.6, 0, 0.6), yli.position)
	await _tf(4)
	if not game._hint.text.contains("Nosta pallo"):
		_vika("pallon nostovihje puuttuu ('%s')" % game._hint.text)
	nosta()
	if game.rikos_osa("haka").tavarat().is_empty():
		_vika("pallo ei ole repussa")
	var raja: Node3D = _v.raja
	await _siirra(raja.position + Vector3(-1.5, 0, 0.0), raja.position)
	await _tf(4)
	if not game._hint.text.contains("rajamiehelle"):
		_vika("palautusvihje puuttuu ('%s')" % game._hint.text)
	palauta()
	await _tf(3)
	await _lahikuva("_08_palautus", raja.global_position + Vector3(-4.0, 1.8, 2.5), raja.global_position + Vector3(0, 1.0, 0), 50.0)
	print("HAKA maine %.0f -> %.0f, viesti '%s'" % [maine0, game.maine, game._msg.text])
	if game.maine != maine0 + MAINE:
		_vika("pallonhausta ei mainetta")
	# Ottelu päättyy: pelaajat piiloon.
	game.clock_min = 17.0 * 60.0
	await _tf(5)
	if not _v.is_empty():
		_vika("ottelu on yhä rakennettuna klo 17")
	await _lahikuva("_09_tyhja", _g(k, C.x - TRACK_OUT.x - 7.0, C.y + 6.0, 6.0), _g(k, C.x + 5.0, C.y - 5.0, 0.0), 60.0)
	# Tallennus.
	var cfg := ConfigFile.new()
	save_to(cfg)
	palautus_day = -1
	load_from(cfg)
	if palautus_day != game.day:
		_vika("tallennus ei säilynyt")
	print("HAKA valmis, vikoja %d" % _vikoja)
