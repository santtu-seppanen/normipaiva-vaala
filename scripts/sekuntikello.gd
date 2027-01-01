extends Object
## Mekaaninen sekuntikello (uinti_game.gd): kromattu pyöristetty kuori, valkoinen taulu asteikolla ja numeroilla 5–60, pikkutaulu
## minuuteille, sinimusta viisari vastapainoineen, nuppi, kaksi sivunappia, sanka ja musta kaulanauha. Halkaisija 54 mm.
## Origo kellon keskellä, taulu +Z, nuppi +Y. Tieto "viisari" = sekuntiviisarin solmu (aseta_aika).

const Muoto := preload("res://scripts/muoto.gd")
const Kyltit := preload("res://scripts/kyltit.gd")

const TAULU := 0.0222  # taulun säde
const PIIRTO := 0.05  # taulu piirretään 20-kertaisena: kylttikirjaimet ja viivat ovat niin tarkkoja kuin isossa kyltissä

static var _verkot := {}


static func _aine(c: Color, metalli: float, karheus: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.metallic = metalli
	m.roughness = karheus
	return m


static func _kuori() -> ArrayMesh:
	var m := Muoto.new()
	var kromi := _aine(Color(0.76, 0.77, 0.79), 0.6, 0.2)
	var kumi := _aine(Color(0.05, 0.05, 0.055), 0.0, 0.7)
	m.sorvi(Vector3.ZERO, Vector3.BACK, [Vector2(0.0, -0.0075), Vector2(0.018, -0.0073), Vector2(0.0232, -0.006), Vector2(0.0262, -0.003), Vector2(0.027, 0.0), Vector2(0.0264, 0.0028), Vector2(0.0252, 0.0044),
		Vector2(0.0243, 0.006), Vector2(0.0232, 0.0064), Vector2(0.0224, 0.006), Vector2(TAULU, 0.0046), Vector2(0.0, 0.0046)], kromi, 48, 24.0)
	m.tanko(Vector3(0, 0.0255, 0), Vector3(0, 0.0315, 0), 0.0034, kromi, -1.0, 18)
	var nuppi := []
	for y: Vector2 in [Vector2(0.031, 0.0046), Vector2(0.032, 0.0056), Vector2(0.0365, 0.0056), Vector2(0.0378, 0.0044)]:
		var r := PackedVector3Array()
		for i in 36:  # pyälletty reuna
			var a := TAU * i / 36.0
			r.append(Vector3(cos(a) * (y.y - (0.0004 if i % 2 == 1 else 0.0)), y.x, sin(a) * (y.y - (0.0004 if i % 2 == 1 else 0.0))))
		nuppi.append(r)
	m.loft(nuppi, kromi, true, 20.0)
	for s: float in [-1.0, 1.0]:
		var d := Vector3(s * sin(0.72), cos(0.72), 0)
		m.tanko(d * 0.0255, d * 0.0288, 0.0019, kromi, -1.0, 12)
		m.sorvi(d * 0.0284, d, [Vector2(0.0031, 0.0), Vector2(0.0033, 0.0008), Vector2(0.0033, 0.0026), Vector2(0.0026, 0.0033), Vector2(0.0, 0.0035)], kromi, 16)
	# Sanka nupin ympäri ja kaulanauha, joka roikkuu kellon takaa alas.
	var sanka := []
	for i in 13:
		var a := lerpf(-0.5, PI + 0.5, i / 12.0)
		sanka.append(Vector3(cos(a) * 0.0088, 0.0335 + sin(a) * 0.0095, 0))
	m.putki(sanka, 0.0009, kromi, 8, 2)
	for s: float in [-1.0, 1.0]:
		m.putki([Vector3(0.0, 0.0432, 0.0), Vector3(s * 0.004, 0.047, -0.005), Vector3(s * 0.012, 0.036, -0.013), Vector3(s * 0.017, 0.004, -0.0135), Vector3(s * 0.013, -0.04, -0.011), Vector3(s * 0.006, -0.085, -0.012), Vector3(0, -0.1, -0.012)], 0.0011, kumi, 6, 5)
	return m.verkko()


static func tee() -> Node3D:
	var n := Node3D.new()
	n.name = "Sekuntikello"
	if not _verkot.has("kuori"):
		_verkot["kuori"] = _kuori()
	var mi := MeshInstance3D.new()
	mi.mesh = _verkot["kuori"]
	n.add_child(mi)
	var t := Node3D.new()
	t.scale = Vector3.ONE * PIIRTO
	t.position.z = 0.0047
	n.add_child(t)
	var r := TAULU / PIIRTO
	var musta := Color(0.06, 0.06, 0.07)
	var d := Kyltit.Piirros.new()
	d.ympyra(Vector2.ZERO, r, Color(0.95, 0.94, 0.9), 64)
	for i in 60:
		var s := Vector2.from_angle(TAU * i / 60.0)
		d.viiva(s * r * (0.86 if i % 5 == 0 else 0.915), s * r * 0.965, 0.011 if i % 5 == 0 else 0.0055, musta)
	d.ympyra(Vector2(0, r * 0.36), r * 0.27, Color(0.70, 0.71, 0.70), 36)
	d.ympyra(Vector2(0, r * 0.36), r * 0.25, Color(0.95, 0.94, 0.9), 36)
	for i in 12:
		var s := Vector2.from_angle(TAU * i / 12.0)
		d.viiva(Vector2(0, r * 0.36) + s * r * 0.18, Vector2(0, r * 0.36) + s * r * 0.235, 0.005, musta)
	d.viiva(Vector2(0, r * 0.33), Vector2(r * 0.05, r * 0.53), 0.008, musta)
	if not _verkot.has("taulu"):
		var tm := d.valmis(t)
		_verkot["taulu"] = [tm.mesh, tm.material_override]
	else:
		var tm := MeshInstance3D.new()
		tm.mesh = _verkot["taulu"][0]
		tm.material_override = _verkot["taulu"][1]
		t.add_child(tm)
	var f := Kyltit.fontti("virallinen")
	for i in 12:
		var a := TAU * (i + 1) / 12.0
		var arvo := (i + 1) * 5
		Kyltit.teksti(t, str(arvo), Vector3(sin(a) * r * 0.735, cos(a) * r * 0.735, Kyltit.RAKO), 13.0 if arvo != 60 else 14.0, Color(0.75, 0.06, 0.05) if arvo == 60 else musta, f)
	Kyltit.teksti(t, "1/5 s", Vector3(0, -r * 0.3, Kyltit.RAKO), 8.0, musta, f)
	# Viisari: ohut kärki, leveämpi vastapaino ja napa.
	var v := Node3D.new()
	v.position.z = 0.0062
	n.add_child(v)
	if not _verkot.has("viisari"):
		var m := Muoto.new()
		var sini := _aine(Color(0.04, 0.05, 0.12), 0.3, 0.35)
		m.tf = Transform3D(Basis(Vector3.UP, PI / 2.0), Vector3.ZERO)
		m.levy(PackedVector2Array([Vector2(-0.0002, 0.0205), Vector2(-0.0007, 0.0), Vector2(-0.0014, -0.0045), Vector2(-0.0014, -0.0072), Vector2(0.0014, -0.0072), Vector2(0.0014, -0.0045), Vector2(0.0007, 0.0), Vector2(0.0002, 0.0205)]), 0.00025, 0.0001, sini, 0.0, 1)
		m.tf = Transform3D.IDENTITY
		m.sorvi(Vector3(0, 0, -0.0012), Vector3.BACK, [Vector2(0.0016, 0.0), Vector2(0.0016, 0.0018), Vector2(0.001, 0.0023), Vector2(0.0, 0.0024)], sini, 16)
		_verkot["viisari"] = m.verkko()
	var vm := MeshInstance3D.new()
	vm.mesh = _verkot["viisari"]
	v.add_child(vm)
	n.set_meta("viisari", v)
	return n


static func aseta_aika(kello: Node3D, sekunnit: float) -> void:
	(kello.get_meta("viisari") as Node3D).rotation.z = -TAU * floorf(sekunnit * 5.0) / 5.0 / 60.0  # nykäyksittäin viidesosasekunnin välein
