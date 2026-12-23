extends "res://scripts/loyly_game.gd"
## Laavun löylykisa Keskimmäisen tynnyrisaunassa (docs/tarinarunko.md "Laavun porukka", rikos/porukka.gd): sankari istuu
## ylälauteen oven puoleisessa päässä, Joni ja Esa kiukaan puolella, ja Korpi-Kalle heittää löylyä alalauteelta. Säännöt ja hengitysrengas ovat samat kuin
## iltakivan löylykisassa (loyly_game.gd), mutta sauna on oikea tynnyri: sisusta cutscene.gd tynnyrihuone, mitat TYN_*.
## Porukkaan pääsee, kun kestää kauemmin kuin edes toinen kavereista (tulos "paasi"). Kaikilla on uimahousut.
## Huoneen akselit = tynnyrin kehys (mokki.gd barrel_frame): +Z ovelle ja järvelle, ylälaude -X-kyljellä (istujat kasvot +X),
## alalaude +X-kyljellä, kiuas takanurkassa. Kamera on pukuhuoneessa ja katsoo sisään; väliseinä piilotetaan.

const Pose := preload("res://scripts/pose.gd")
const Ote := preload("res://scripts/ote.gd")

const LATTIA := 0.68  # cutscene.gd tynnyrihuone: keskiviiva 1,55 - 0,87
const ISTUJA_X := -0.6  # lantio ylälauteella
const ISTUJA_Z := [-0.07, -0.62, -1.17]  # 0 pelaaja oven puolella (lähinnä kameraa), 1 Joni keskellä, 2 Esa kiukaan vieressä
const KALLE_AT := Vector3(0.63, 1.1, -0.2)  # lantio alalauteella (pinta 0,42 m lattiasta)
const KAUHA := 0.78  # kauha pienempi kuin isossa saunassa: tynnyrissä ei mahdu heilumaan
const PIIPPU := Vector3(0.38, 1.23, -1.25)
const HOUSUT := [Color(0.1, 0.28, 0.62), Color(0.88, 0.86, 0.8), Color(0.2, 0.31, 0.17), Color(0.36, 0.25, 0.16)]

var paasi_jo := false  # porukassa jo ennen kisaa: tulos ja repliikit sen mukaan
var _sovitettu := 0  # 0 = istutus kesken, 1 = lantio ja jalat paikoillaan, 2 = myös kädet
var _pidin: Node3D  # kauhan kahva Kallen kädessä (Ote.hold): +Y = varren suunta kuppiin


func _ready() -> void:
	super()
	if not paasi_jo:
		_story = "Löylykisa! Kestä lauteilla kauemmin kuin Joni tai Esa, niin pääset porukkaan. Hengitä ulos, kun rengas on vihreällä."


func _build() -> void:
	_room = Node3D.new()
	anchor.get_parent().add_child(_room)
	_room.top_level = true
	_room.global_transform = Transform3D(Basis(), anchor.global_position + Vector3(0, 250, 0))
	if sun != null:
		_sun_mask = sun.light_cull_mask
		sun.light_cull_mask = _sun_mask & ~Hall.LAYER
	var huone := Cutscene.tynnyrihuone(_room, _room.global_transform, Cutscene.SAUNA_TYNNYRI.barrel)
	for n: String in ["Valiseina", "Naulakko"]:  # kameran ja lauteiden välissä
		(huone.get_node("Kuori/" + n) as Node3D).visible = false
	_seat_people()
	_istuja(3, KALLE_AT, Vector3(-1, 0, 0))
	_ladle = _make_ladle()
	_ladle.scale = Vector3.ONE * KAUHA
	_ladle_rest = Vector3(0.2, LATTIA + 0.6, -0.86)  # kuppi kiulun yllä Kallen oikean polven edessä
	# Kiulu lattialla alalauteen edessä Kallen ja kiukaan välissä.
	var kiulu := Vector3(0.33, LATTIA + 0.025, -0.86)
	B.mesh(_room, B.cyl(0.1, 0.085, 0.17, 16), kiulu + Vector3(0, 0.085, 0), Color(0.62, 0.42, 0.22))
	B.mesh(_room, B.cyl(0.088, 0.088, 0.005, 16), kiulu + Vector3(0, 0.16, 0), Color(0.35, 0.5, 0.6))
	var kiv: Vector3 = Cutscene.TYN_KIUAS
	_valot_ja_kamera(Vector3(kiv.x - 0.35, LATTIA + 0.35, kiv.z + 0.1), Vector3(0.1, 2.3, -0.1), Vector3(kiv.x, LATTIA + 0.8, kiv.z))
	# Pieni huone: vaimeampi kattovalo, jotta laudat erottuvat, ja seinien raoista näkyy pimeää eikä sumun väriä.
	_env.fog_sky_affect = 0.0
	_env.background_color = Color(0.05, 0.03, 0.02)
	_env.ambient_light_energy = 0.3
	for l in _room.get_children():
		if l is OmniLight3D and l != _glow:
			l.light_energy = 0.55
			l.light_color = Color(1.0, 0.86, 0.7)
	_glow.light_energy = 0.9
	_steam.scale_amount_min = 0.7
	_steam.scale_amount_max = 1.5
	_steam.direction = Vector3(-0.2, 1, 0.4)
	# Takaikkunan päivänvalo: kylmä sävy istujien selän puolelta, muuten sauna on pelkkää oranssia.
	var paiva := OmniLight3D.new()
	paiva.light_color = Color(0.7, 0.85, 1.0)
	paiva.light_energy = 0.7
	paiva.omni_range = 2.2
	paiva.position = Vector3(0.0, 1.85, -1.35)
	paiva.light_cull_mask = Hall.LAYER
	_room.add_child(paiva)


## Istuja (people[i]) lauteelle: lantio pisteeseen, kasvot suuntaan etu. Tarkka korkeus ja jalat vasta, kun verkko on
## paistettu (_sovita).
func _istuja(i: int, at: Vector3, etu: Vector3) -> Node3D:
	var c := Looks.make(_room, _asu(people[i].look, i))
	c.play("Sitting_Idle", 0.0)
	Pose.nojaa_eteen(c, [0.34, 0.42, 0.3, 0.12][i])  # Kalle suorempana: kuvassa hän on muiden edessä
	Pose.seat(c, etu, at)
	_chars.append(c)
	return c


func _seat_people() -> float:
	for s in 3:
		_istuja(s, Vector3(ISTUJA_X, Cutscene.TYN_BENCH_Y, ISTUJA_Z[s]), Vector3(1, 0, 0))
		_sitters.append({"pain": 0.0, "out": false, "sisu": 1.0, "skill": 0.75, "breath_t": _rng.randf() * BREATH,
			"done_cycle": -1, "nod": 0.0})
		var tw := MeshInstance3D.new()  # istuinpyyhe, jää lauteelle paetessa
		tw.mesh = B.boxm(Vector3(0.36, 0.012, 0.46))
		tw.material_override = B.mat([Color(0.95, 0.95, 0.92), Color(0.85, 0.3, 0.2), Color(0.42, 0.5, 0.35)][s])
		tw.position = Vector3(ISTUJA_X + 0.02, Cutscene.TYN_BENCH_Y + 0.006, ISTUJA_Z[s])
		_room.add_child(tw)
		_towels.append(tw)
	_sitters[1].skill = 0.68  # Joni: tasainen
	_sitters[2].sisu = 0.85  # Esa: sisukas erämies
	_sitters[2].skill = 0.8
	return LATTIA


## Uimahousut, kullakin oma väri (people-järjestys: pelaaja, Joni, Esa, Kalle).
func _asu(base: Dictionary, i := -1) -> Dictionary:
	var look := Cutscene.swim_look(base)
	look["pants"] = HOUSUT[clampi(i, 0, 3)]
	return look


## Lantio lauteen pintaan paistetusta verkosta, jalkapohjat lattialle ja kädet reisille. Kolme ruutua hahmojen luonnista
## (verkko on silloin paistettavissa). Kallen jalat vedetään alalauteen alle: vastapäätä on Jonin polvet.
func _sovita() -> void:
	_sovitettu = 1
	for i in 4:
		var c: Node3D = _chars[i]
		if i < 3 and _sitters[i].out:
			continue
		var pinta: float = Cutscene.TYN_BENCH_Y + 0.012 if i < 3 else KALLE_AT.y
		var etu := Vector3(1, 0, 0) if i < 3 else Vector3(-1, 0, 0)
		Pose.pakarat_pintaan(c, _room, pinta)
		Pose.feet_to_floor(c, LATTIA + 0.026, etu)
		if i == 3:
			for lr: String in ["_l", "_r"]:
				var hip: Vector3 = c.transform * c.bone_position("thigh" + lr)
				var tgt := Vector3(0.5, LATTIA + 0.026 + Pose.FOOT_H, hip.z)
				c.set_ik("leg" + lr, "thigh" + lr, "calf" + lr, "foot" + lr, c.transform.affine_inverse() * tgt,
					c.transform.affine_inverse() * ((hip + tgt) / 2.0 + Vector3(-0.4, 0.15, 0)))
		c.refresh_pose()


## Kädet reisille vasta, kun jalkojen IK on ehtinyt verkkoon (reiden pinta mitataan siitä): kaksi ruutua myöhemmin.
func _kadet() -> void:
	_sovitettu = 2
	for i in 4:
		if i == 3 or not _sitters[i].out:
			Pose.hands_on_thighs(_chars[i], _room, false, i < 3)


func _process(delta: float) -> void:
	var ika: int = Engine.get_process_frames() - int(_chars[3].born_frame)
	if _sovitettu == 0 and ika >= 3:
		_sovita()
	elif _sovitettu == 1 and ika >= 6:
		_kadet()
	super(delta)


## Kauha Kallen oikeassa kädessä voimaotteessa (Ote.hold): ranne viedään IK:lla ja varsi suunnataan kuppia kohti ranteen ja
## kyynärvarren rajoissa (set_grip_up). Levossa kuppi on kiulun yllä, heitossa kiukaan kivien yllä.
func _place_ladle(delta: float) -> void:
	var w: Node3D = _chars[3]
	if _pidin == null:
		if _sovitettu < 2:
			_ladle.visible = false
			return
		_pidin = Node3D.new()
		_ladle.get_parent().remove_child(_ladle)
		_pidin.add_child(_ladle)
		_ladle.visible = true
		_ladle.transform = Transform3D(Basis(Vector3.RIGHT, Vector3.BACK, Vector3.DOWN) * Basis.from_scale(Vector3.ONE * KAUHA), Vector3.ZERO)
		Ote.hold(w, "_r", _pidin, 0.0165 * KAUHA, Vector3.ZERO, {"pysty": 1.0, "kyynarpaa": false})
		_set_layers(w)
	_throw_anim += delta
	var t := _throw_anim
	var reach := smoothstep(0.0, 0.55, t) * (1.0 - smoothstep(1.3, 1.9, t))
	var pour := smoothstep(0.6, 0.85, t) * (1.0 - smoothstep(1.05, 1.35, t))
	var pit := LADLE_LEN * KAUHA
	var kiv: Vector3 = Cutscene.TYN_KIUAS
	var sh := _room.to_local(w.to_global(w.bone_position("upperarm_r")))
	var over := Vector3(kiv.x - 0.02, LATTIA + 0.98, kiv.z + 0.1)
	var cup := _ladle_rest.lerp(over, reach) + Vector3(0, 0.1 * sin(reach * PI), 0)
	var dir := (cup - sh).normalized()
	var grip := cup - dir * pit
	var ulottuu := clampf(grip.distance_to(sh), 0.3, 0.5)
	grip = sh + (grip - sh).normalized() * ulottuu
	var inv := w.transform.affine_inverse()
	w.set_ik("arm_r", "upperarm_r", "lowerarm_r", "hand_r", inv * (grip - dir * 0.05 + Vector3(0, 0.03, 0)),
		inv * (grip + Vector3(0.3, -0.35, 0.25)))
	w.set_grip_up("_r", _room.global_basis * dir)
	var cg := _ladle.global_transform * Vector3(0, -0.04, -LADLE_LEN)
	var fwd := -_ladle.global_basis.z
	fwd.y = 0.0
	fwd = fwd.normalized()
	_ladle_cup.global_transform = Transform3D(Basis(fwd.cross(Vector3.UP).normalized(), -pour * 1.7) * Basis.from_scale(Vector3.ONE * KAUHA), cg)
	_ladle_water.visible = t < 0.8 or t > 2.2
	for i in 11:  # rako piippuun
		var q: Vector3 = _room.to_local(_ladle.global_position.lerp(cg, i / 10.0))
		if q.y > PIIPPU.y:
			_ladle_min_gap = minf(_ladle_min_gap, Vector2(q.x - PIIPPU.x, q.z - PIIPPU.z).length() - 0.06 - (0.045 if i == 10 else 0.015))


## Kamera pukuhuoneesta väliseinän aukosta: haetaan lähin paikka, josta kaikkien päät, kiuas ja Kalle mahtuvat ruudulle
## (projisoitu). Päiden ylle jää tila puhekuplille ja tilannelaatikolle.
func _frame_cam() -> void:
	var vs := get_viewport().get_visible_rect().size
	var pts := [Vector3(ISTUJA_X - 0.05, 2.02, ISTUJA_Z[1]), Vector3(ISTUJA_X - 0.05, 2.02, ISTUJA_Z[2]), Vector3(-0.15, 1.05, ISTUJA_Z[1]),
		Vector3(0.45, 1.45, -1.25), Vector3(0.8, 1.95, -0.2), Vector3(0.72, 1.15, -0.1), Vector3(-0.75, 1.3, ISTUJA_Z[0])]
	var paras := INF
	for fov: float in [46.0, 50.0, 54.0, 58.0, 62.0]:
		_cam.fov = fov
		for zi in 6:
			for xi in 3:  # hieman oikealta: istujat erottuvat toisistaan, ja kiuas jää heidän ja Kallen väliin
				var eye := Vector3(0.42 + xi * 0.05, 1.88, 1.0 + zi * 0.1)
				for ai in 7:
					var aim := Vector3(-0.3 + ai * 0.08, 1.42, -0.75)
					_cam.transform = Transform3D(Basis.looking_at(aim - eye, Vector3.UP), eye)
					var vika := 0.0
					for i in pts.size():
						var p := _cam.unproject_position(_room.to_global(pts[i])) / vs
						vika += maxf(0.0, 0.05 - p.x) + maxf(0.0, p.x - 0.95) + maxf(0.0, (0.2 if i < 2 else 0.12) - p.y) + maxf(0.0, p.y - 0.88)
					var hinta := vika * 40.0 + eye.distance_to(aim) * 0.3 + (fov - 46.0) * 0.02
					if hinta < paras:
						paras = hinta
						_cam_base = _cam.transform
						_cam.set_meta("fov", fov)
	_cam.fov = _cam.get_meta("fov")
	_cam.transform = _cam_base
	print("LOYLYKAMERA tynnyri: paikka %s, fov %.0f, virhe %.3f" % [_cam_base.origin.snapped(Vector3.ONE * 0.01), _cam.fov, paras])


## Pako: höyryn seasta oviaukkoon ja pukuhuoneen läpi ulos. Lähtijä ilmestyy oviaukon eteen, koska lauteiden ja Kallen polvien
## välistä ei mahdu kävelemään ilman, että kaikki nousevat.
func _pako_reitti(_s: int) -> Array:
	_steam.restart()
	return [Vector3(-0.05, LATTIA + 0.026, 0.1), Vector3(-0.12, LATTIA, 1.5), 1.1]


## Pääsikö pelaaja porukkaan: kesti ainakin toisen kaverin yli.
func paasi() -> bool:
	return _order.find(0) != 0


func _tulosaani(w: int) -> String:
	return "voitto" if w == 0 else "onnistuminen" if paasi() else "havio"


func _end() -> void:
	super()
	var w := _winner()
	if w == 0:
		_story = "Voitit! %d löylyä. Joni ja Esa vilvoittelevat pihalla, ja sää istut vielä lauteilla." % _heat
	elif paasi():
		_story = "%s voitti %d löylyllä, mutta %s lähti ennen sua.%s" % [people[w].name, _heat, people[int(_order[0])].name,
			"" if paasi_jo else " Se riittää porukkaan."]
		_say(3, _line("paasi", "Kestit sentään toisen."))
	else:
		_story = "Lähdit ekana. %s" % ("Makkaraa saa silti." if paasi_jo else "Porukkaan pääsee, kun kestää edes toisen yli. Kisata saa uudestaan.")


func _finish(r: Dictionary) -> void:
	r["paasi"] = not r.get("luovutti", false) and paasi()
	super(r)


func _hall_center() -> Vector3:
	return _room.to_global(Vector3(-0.2, 1.3, -0.6))


func test_closeup() -> void:
	var p := Vector3(-0.35, 1.45, -0.7)
	var eye := Vector3(0.5, 1.75, 0.55)
	_cam_base = Transform3D(Basis.looking_at(p - eye, Vector3.UP), eye)
	_cam.transform = _cam_base


func test_closeup2() -> void:
	_throw_anim = 0.82
	var p := Vector3(0.3, 1.4, -0.9)
	var eye := Vector3(-0.25, 1.95, 0.35)
	_cam_base = Transform3D(Basis.looking_at(p - eye, Vector3.UP), eye)
	_cam.transform = _cam_base
