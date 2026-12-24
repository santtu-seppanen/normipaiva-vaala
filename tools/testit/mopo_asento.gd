extends Node3D
## Mopon kuljettajan asento jokaisella mallilla, kyytiläinen ja turnajaisten ritari (scripts/mopo.gd build_model, make_rider, pose_rider): läpimenotarkistus (Asento.solids) ja jalkojen
## etäisyys tankoon, ote kahvoista (ranne tavoitteessaan, kahvan akseli nyrkin keskellä). Ajo: tools/testit/aja.sh tscn tools/testit/mopo_asento.tscn [kansio]

const Mopo := preload("res://scripts/mopo.gd")
const Asento := preload("res://tools/testit/asento.gd")
const Pose := preload("res://scripts/pose.gd")
const Looks := preload("res://scripts/looks.gd")


const Peli := preload("res://scripts/turnajaiset_game.gd")
const Mokki := preload("res://scripts/mokki.gd")
const KUVAT := {"sivu": [Vector3(3.2, 1.2, 0.0), Vector3(0, 0.85, -0.1)], "edesta": [Vector3(0.9, 1.5, -3.2), Vector3(0, 0.85, -0.1)],
	"ylhaalta": [Vector3(0.1, 4.0, 0.3), Vector3(0, 0.85, -0.1)], "vasen": [Vector3(-0.62, 1.28, -0.95), Vector3(-0.28, 1.08, -0.45)],
	"oikea": [Vector3(0.62, 1.28, -0.95), Vector3(0.28, 1.08, -0.45)], "silmin": [Vector3(-0.3, 1.45, -0.1), Vector3(-0.29, 1.08, -0.45)]}

var _cam: Camera3D
var _out := "user://mopo_asento"
var _look := {}  # kuljettajan ulkonäkö (tyhjä = oletus)


## --osa=pappa|sportti|krossi|kyyti|ritari|ajo: vain yksi osa. --asu=nahkaliivi: kuljettajalla pelaajan asu (Looks.OUTFITS).
func _ready() -> void:
	var osa := ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--osa="):
			osa = a.trim_prefix("--osa=")
		elif a.begins_with("--asu="):
			_look = Looks.player(a.trim_prefix("--asu="))
		elif not a.begins_with("--"):
			_out = a
	DirAccess.make_dir_recursive_absolute(_out)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-40, 150, 0)
	add_child(sun)
	_cam = Camera3D.new()
	add_child(_cam)
	_cam.current = true
	_cam.fov = 38.0
	for tyyli: String in ["pappa", "sportti", "krossi", "kyyti"]:
		if osa in ["", tyyli]:
			await _kuljettaja(tyyli)
	if osa in ["", "ritari"]:
		await _ritari()
	if osa in ["", "ajo"]:
		await _ajo()
	print("TESTI valmis")
	get_tree().quit()


## Kuljettaja mopon selässä; "kyyti" = pappa, jonka tarakan paikalla istuu kyytiläinen.
func _kuljettaja(osa: String) -> void:
	var tyyli := "pappa" if osa == "kyyti" else osa
	var bike := Node3D.new()
	add_child(bike)
	Mopo.build_model(bike, tyyli, Mopo.MopoMalli.PUNAINEN, {"kori": osa == "pappa"})
	var rider: Node3D = Mopo.make_rider(bike, _look, tyyli)
	var hahmot := [rider]
	if osa == "kyyti":
		hahmot.append(Mopo.make_passenger(bike, Mokki.SANTTU_LOOK))
	await _ruutuja(3)
	Mopo.pose_rider(rider)
	await _ruutuja(4)
	for h: Node3D in hahmot:
		var bad := Asento.solids(h, self, 2.0)
		if bad > 0:
			print("TESTI VIKA %s: hahmo menee kappaleiden läpi (%d)" % [osa, bad])
	for lr: String in ["_l", "_r"]:
		_ote(osa, rider, lr)
	await _kuvat(osa, Transform3D(), KUVAT)
	# Käännetty tanko: kädet kahvoissa, eivätkä kädet, polvet tai etupää mene toistensa läpi.
	for kulma: float in [Mopo.OHJAUS_MAX, Mopo.OHJAUS_MAX * 0.5, -Mopo.OHJAUS_MAX * 0.5, -Mopo.OHJAUS_MAX]:
		Mopo.MopoMalli.kaanna(bike, kulma)
		Mopo.pose_rider(rider)
		await _ruutuja(4)
		var nimi := "%s_%s%d" % [osa, "vas" if kulma > 0.0 else "oik", roundi(absf(rad_to_deg(kulma)))]
		for h: Node3D in hahmot:
			var osumat := Asento.solids(h, self, 2.0)
			if osumat > 0:
				print("TESTI VIKA %s: hahmo menee kappaleiden läpi (%d)" % [nimi, osumat])
		for lr: String in ["_l", "_r"]:
			_ote(nimi, rider, lr)
		if absf(kulma) == Mopo.OHJAUS_MAX:
			await _kuvat(nimi, Transform3D(), {"sivu": KUVAT.sivu, "edesta": KUVAT.edesta, "ylhaalta": KUVAT.ylhaalta, "silmin": KUVAT.silmin})
	bike.free()


## Turnajaisten ritari (turnajaiset_game.gd): vasen käsi kahvassa, oikea peitsessä.
func _ritari() -> void:
	var g := Peli.new()
	g.opp = {"look": Mokki.SANTTU_LOOK}
	add_child(g)
	await _ruutuja(2)
	g.set_process(false)
	g._hud.visible = false
	(g._op.root as Node3D).visible = false
	_cam.current = true
	await _ruutuja(3)
	var rd: Dictionary = g._me
	_ote("ritari", rd.ch, "_l")
	var bad := Asento.solids(rd.ch, self, 2.0)
	if bad > 0:
		print("TESTI VIKA ritari: hahmo menee kappaleiden läpi (%d)" % bad)
	var k := KUVAT.duplicate()
	k["peitsi"] = [Vector3(0.75, 1.55, -1.0), Vector3(0.28, 1.25, -0.2)]
	k["peitsi_takaa"] = [Vector3(1.0, 1.5, 0.35), Vector3(0.28, 1.25, -0.2)]
	k["kilpi"] = [Vector3(-1.3, 1.5, -0.9), Vector3(-0.3, 1.15, -0.2)]
	await _kuvat("ritari", (rd.root as Node3D).global_transform, k)
	g.free()


## Pelin mopo (mopo.gd) tasaisella alustalla: tanko kääntyy kaarteen suuntaan, hitaassa vauhdissa enemmän kuin nopeassa, kädet
## pysyvät kahvoilla ja tanko suoristuu kaarteen jälkeen.
func _ajo() -> void:
	var maa := StaticBody3D.new()
	var muoto := CollisionShape3D.new()
	muoto.shape = WorldBoundaryShape3D.new()
	maa.add_child(muoto)
	var pinta := MeshInstance3D.new()
	var levy := PlaneMesh.new()
	levy.size = Vector2(400, 400)
	pinta.mesh = levy
	maa.add_child(pinta)
	add_child(maa)
	var m := Mopo.new()
	add_child(m)
	m.activate_camera()
	m.set_kamera(true, true)
	var kulmat := {}
	for vaihe: Array in [["suora", Vector2(1, 0), 40], ["hidas_vasen", Vector2(0.0, 1), 40], ["hidas_oikea", Vector2(0.3, -1), 50], ["suoristus", Vector2(1, 0), 420],
			["nopea_vasen", Vector2(1, 1), 60]]:
		m.autopilot = vaihe[1]
		var y0 := m.rotation.y
		for i: int in vaihe[2]:
			await get_tree().physics_frame
		var k := Mopo.MopoMalli.kulma(m._visual)
		kulmat[vaihe[0]] = k
		print("AJO %s: vauhti %.1f m/s, tanko %.1f°, kääntyi %.0f°" % [vaihe[0], m.speed, rad_to_deg(k), rad_to_deg(m.rotation.y - y0)])
		for lr: String in ["_l", "_r"]:
			_ote("ajo_" + vaihe[0], m._rider, lr)
		if vaihe[1].y != 0.0 and signf(k) != signf(vaihe[1].y):
			print("TESTI VIKA ajo %s: tanko kääntyy väärään suuntaan" % vaihe[0])
		await load("res://tools/testit/ruutu.gd").kuva(self, _out + "/mopo_ajo_%s.png" % vaihe[0])
		_cam.look_at_from_position(m.global_transform * Vector3(1.1, 1.6, -3.0), m.global_transform * Vector3(0, 0.8, 0))
		_cam.current = true
		await _ruutuja(1)
		await load("res://tools/testit/ruutu.gd").kuva(self, _out + "/mopo_ajo_%s_edesta.png" % vaihe[0])
		m._cam.current = true
	if absf(kulmat.suora) > 0.01 or absf(kulmat.suoristus) > 0.01 or kulmat.hidas_vasen < 0.3 or kulmat.nopea_vasen > kulmat.hidas_vasen * 0.6 or kulmat.nopea_vasen < 0.03:
		print("TESTI VIKA ajo: tangon kulmat %s" % kulmat)
	m.queue_free()
	maa.queue_free()


func _kuvat(osa: String, tf: Transform3D, kuvat: Dictionary) -> void:
	for k: String in kuvat:
		_cam.look_at_from_position(tf * (kuvat[k][0] as Vector3), tf * (kuvat[k][1] as Vector3))
		await _ruutuja(3)
		await load("res://tools/testit/ruutu.gd").kuva(self, _out + "/mopo_%s_%s.png" % [osa, k])


func _ruutuja(n: int) -> void:
	for i in n:
		await get_tree().process_frame


## Ranne ylettyy otteen paikkaan, ja sormien tyvet ja kärjet ovat kahvan ympärillä (etäisyys kahvan akselista).
func _ote(tyyli: String, ch: Node3D, lr: String) -> void:
	var etu := Mopo.MopoMalli.etupaa(ch.get_parent())
	var p := Mopo.MopoMalli.OTE * Vector3(-1.0 if lr == "_l" else 1.0, 1, 1)
	var ero: float = (ch.bone_position("hand" + lr) - (ch._ik["arm" + lr][3] as Vector3)).length()
	var r := []
	for f: String in ["index", "middle", "ring", "pinky"]:
		for n: String in ["_01", "_03"]:
			var q: Vector3 = etu.affine_inverse() * ch.transform * (ch.bone_position(f + n + lr) as Vector3)
			r.append(snappedf(Vector2(q.y - p.y, q.z - p.z).length() * 1000.0, 1.0))
	print("OTE %s%s: ranne tavoitteesta %.1f mm, sormiluut akselista (tyvi, kärki; mm) %s" % [tyyli, lr, ero * 1000.0, r])
	if ero > 0.01 or r.max() > 60.0:
		print("TESTI VIKA %s%s: käsi ei pidä kahvasta" % [tyyli, lr])
