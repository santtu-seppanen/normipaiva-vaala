extends RefCounted
## Rallin ilmoittautumispiste Vaalan torilla Asematien varressa (vaala.gd): katos, pöytä, kyltti ja toimitsija. Ovi "ralli" ->
## main.gd _start_ralli. Paikka on rallin reitin alussa (assets/ralli/kartta.json: lähtöviiva 28 m reitin alusta).

const B := preload("res://scripts/build.gd")
const Kyltit := preload("res://scripts/kyltit.gd")
const Looks := preload("res://scripts/looks.gd")
const TIE := Vector2(8359.5, -5974.0)  # Asematien keskiviiva
const SUUNTA := Vector2(-0.41, -0.912)


static func rakenna(vl: Node3D) -> void:
	var siv := Vector2(-SUUNTA.y, SUUNTA.x)  # oikealle ajosuunnassa
	var p := TIE + siv * 8.2
	var n := Node3D.new()
	n.name = "Ralli"
	vl.add_child(n)
	n.position = Vector3(p.x, vl.h(p.x, p.y) + 0.03, p.y)
	n.rotation.y = atan2(-siv.x, -siv.y)  # +Z tielle
	var puu := Color(0.62, 0.48, 0.32)
	for x: float in [-1.5, 1.5]:
		for z: float in [-1.1, 1.1]:
			B.mesh(n, B.cyl(0.03, 0.03, 2.5, 8), Vector3(x, 1.25, z), Color(0.85, 0.85, 0.87))
	for sz: float in [-1.0, 1.0]:
		B.mesh(n, B.boxm(Vector3(3.3, 0.04, 1.35)), Vector3(0, 2.68, sz * 0.62), [Color(0.8, 0.1, 0.1), Color(0.95, 0.95, 0.93)][int(sz > 0)], Vector3(sz * 17.0, 0, 0))
		B.kamerakatto(n, Vector3(3.3, 0.04, 1.35), Vector3(0, 2.68, sz * 0.62), Vector3(deg_to_rad(sz * 17.0), 0, 0))
	B.solid(n, Vector3(2.2, 0.06, 0.75), Vector3(0, 0.75, 0.45), puu)
	for x: float in [-0.95, 0.95]:
		B.mesh(n, B.boxm(Vector3(0.06, 0.72, 0.65)), Vector3(x, 0.36, 0.45), puu.darkened(0.25))
	for k in 3:
		B.mesh(n, B.boxm(Vector3(0.21, 0.015, 0.3)), Vector3(-0.6 + k * 0.32, 0.79, 0.45), Color(0.95, 0.95, 0.9), Vector3(0, 8.0 * k - 6.0, 0))
	B.mesh(n, B.cyl(0.12, 0.1, 0.26, 14), Vector3(0.75, 0.91, 0.4), Color(0.75, 0.6, 0.15))  # pokaali
	B.mesh(n, B.cyl(0.06, 0.09, 0.05, 14), Vector3(0.75, 0.79, 0.4), Color(0.2, 0.14, 0.1))
	var k := B.sign_plate(n, "VAALA–JAALANKA\nHAASTA TIMO JA TERO 20 MK", Color(0.75, 0.08, 0.1), Color.WHITE, 0.5, 50, Color.WHITE, "lihava", {"laji": Kyltit.PUU, "otsikko": true})
	k.position = Vector3(0, 2.3, 1.285)  # katoksen etureunassa (z 1,265)
	var c := Looks.make(n, {"shirt": Color(0.95, 0.75, 0.1), "pants": Color(0.2, 0.22, 0.3), "shoes": Color(0.1, 0.1, 0.1), "shoe": "nauhakenka",
		"hair": "Hair_Buzzed", "iakas": true, "hair_color": Color(0.6, 0.58, 0.55), "height": 1.78, "belly": 0.7, "beard": true})
	c.position = Vector3(0.1, 0, -0.35)
	c.rotation.y = B.yaw_to(Vector3(0, 0, 1))
	c.play("Idle_Talking", 0.0)
	var e := TIE + siv * 6.2
	vl.doors.append({"id": "ralli", "pos": Vector3(e.x, vl.h(e.x, e.y), e.y), "out": Vector3(-siv.x, 0, -siv.y), "r": 3.4, "walk": true, "hint": "ralliin"})
