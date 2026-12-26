extends Node3D
## Kylttikirjaston (scripts/kyltit.gd) jokainen tyyppi seinällä: yleiskuva, lähikuvat ja iltakuva (valomainokset palavat).
## Ajo: tools/testit/aja.sh tscn tools/testit/kyltit_tyypit.tscn [--kaukana] [--yleiset]
## --kaukana: seinä on Kajaanin kartan paikassa ja vinossa (sijainti pyöristyy 2 mm:iin): kirjainten ja kuvioiden pitää näyttää samalta kuin
## origossa. Aja myös selaimen piirrolla (gl_compatibility). --yleiset: vain yleiskuvat.

const Kyltit := preload("res://scripts/kyltit.gd")
const B := preload("res://scripts/build.gd")
const Merkit := preload("res://scripts/liikennemerkit.gd")
const Ruutu := preload("res://tools/testit/ruutu.gd")

var _out := "user://kyltit_tyypit"
var _cam: Camera3D
var _env: Environment
var _sun: DirectionalLight3D
var _lahi: Array = []


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a == "--kaukana":
			transform = Transform3D(Basis(Vector3.UP, 0.65), Vector3(-26000, 0, 26000))  # Kajaanin vanha paikka: ankarampi kuin pelin nykyiset
		if not a.begins_with("--"):
			_out = a
	DirAccess.make_dir_recursive_absolute(_out)
	_env = Environment.new()
	_env.background_mode = Environment.BG_COLOR
	_env.background_color = Color(0.62, 0.72, 0.82)
	_env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	_env.ambient_light_color = Color(0.75, 0.8, 0.88)
	_env.ambient_light_energy = 0.7
	_env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	var we := WorldEnvironment.new()
	we.environment = _env
	add_child(we)
	_sun = DirectionalLight3D.new()
	_sun.rotation_degrees = Vector3(-42, 35, 0)
	_sun.shadow_enabled = true
	add_child(_sun)
	_cam = Camera3D.new()
	_cam.fov = 45.0
	add_child(_cam)
	_cam.current = true
	var wall := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(20, 9, 0.2)
	wall.mesh = bm
	wall.position = Vector3(0, 3, -0.1)
	wall.material_override = B.mat(Color(0.80, 0.76, 0.68))
	add_child(wall)
	_rakenna()
	_kuvaa.call_deferred()


func _l(n: Node3D, x: float, y: float, z := 0.0) -> void:
	n.position = Vector3(x, y, z)
	_lahi.append(n)


func _rakenna() -> void:
	var W := Color(0.96, 0.96, 0.94)
	var K := Color(0.06, 0.06, 0.07)
	_l(B.sign_plate(self, "AVOINNA\nma-pe 9-18", W, K, 0.18, 28, K), -5.6, 5.4, 0.03)
	_l(Kyltit.levy(self, "PÄÄSY KIELLETTY\nAsiattomilta alueella oleskelu\nvaara-alueen vuoksi", Color(0.93, 0.76, 0.1), K, {"font": 26, "otsikko": true}), -3.2, 5.4, 0.03)
	_l(Kyltit.levy(self, "Kiertotie", W, K, {"laji": Kyltit.EMALI, "font": 34, "kuluma": 0.8}), -0.6, 5.4, 0.03)
	_l(Kyltit.levy(self, "UITTOTUPA\nKahvia ja pullaa", Color(0.36, 0.18, 0.1), Color(0.97, 0.93, 0.8), {"laji": Kyltit.PUU, "font": 36, "fontti": "cooper", "otsikko": true, "kuluma": 0.7}), 2.2, 5.4, 0.03)
	_l(Kyltit.laatta(self, "KAROLINEBURG\n1836"), 4.6, 5.4)
	_l(Kyltit.lappu(self, "SULJETTU\nTulen kohta!"), 5.7, 5.4)
	_l(Kyltit.valolaatikko(self, "APTEEKKI", W, Color(0.0, 0.42, 0.25), {"font": 80}), -5.0, 3.6)
	_l(Kyltit.valolaatikko(self, "GRILLI", Color(0.80, 0.08, 0.07), Color(1.0, 0.95, 0.85), {"font": 80, "fontti": "cooper"}), -2.2, 3.6)
	_l(Kyltit.irtokirjaimet(self, "RAUTATIEASEMA", Color(0.10, 0.12, 0.2), 0.32), 1.6, 3.6)
	_l(Kyltit.irtokirjaimet(self, "Kukkakauppa", Color(0.75, 0.1, 0.25), 0.3, {"fontti": "sivellin", "kisko": false}), 5.6, 3.6)
	_l(Kyltit.banderolli(self, "KESÄTANSSIT LA 21-02", W, Color(0.75, 0.08, 0.1), {"font": 50}), -3.6, 2.1)
	_l(Kyltit.levy(self, "AMPUMA-ALUE", Color(0.93, 0.76, 0.1), K, {"fontti": "sapluuna", "font": 50}), 1.0, 2.1, 0.03)
	_l(Kyltit.irtokirjaimet(self, "KASSI", Color(0.78, 0.66, 0.42), 0.4, {"metalli": true}), 4.4, 2.1)
	_l(Kyltit.karhukyltti(self), -6.0, 2.1, 0.04)
	_l(Kyltit.kiekko(self, "MATTO\nPEKKA", 0.45, W, Color(0.8, 0.1, 0.1), K, {"font": 40}), 6.4, 2.1, 0.1)
	var julisteet := [["KESÄ-\nTEATTERI", Color(0.95, 0.8, 0.2), K, "cooper"], ["RUNO-\nVIIKKO", Color(0.2, 0.35, 0.65), W, "antiikva"], ["TANSSIT\nLA 21–01", Color(0.8, 0.15, 0.15), W, "sivellin"]]
	for k in 3:
		var ju: Array = julisteet[k]
		_l(Kyltit.juliste(self, ju[0], ju[1], ju[2], Vector2(0.5, 0.75), {"fontti": ju[3], "siemen": k}), 6.7 + 0.65 * k, 3.4 if k == 9 else 5.2)
	_l(B.trail_sign(self, Vector3.ZERO, "Keskimmäisen laavu", 0.0), 6.2, -0.4, 0.2)
	# Tolppaan kiinnitetyt: teksti vain edessä, takana paljas pinta ja kiinnikkeet; pystykyltit: kirjaimet mahtuvat koteloon.
	for q: Array in [[-6.6, "RIISTAPOLKU", Kyltit.PUU, Color(0.32, 0.24, 0.14), Color(0.92, 0.88, 0.78), "funkis"], [-4.6, "PYSÄKÖINTI\nKIELLETTY", Kyltit.PELTI, W, K, "virallinen"]]:
		var tolppa := B.sign_pole(self, Vector3(q[0], -1.9, 1.2), 1.6)
		var pl := Kyltit.levy(tolppa, q[1], q[3], q[4], {"laji": q[2], "fontti": q[5], "font": 30, "yksi": true, "kuluma": 0.6})
		pl.position.y = 1.3
		Kyltit.tolppaan(pl)
		_lahi.append(pl)
	var px := -2.6
	for q: Array in [["YHDYSPANKKI", "funkis"], ["CITY BINGO", "lihava"], ["VAPO", "lihava"]]:
		_l(Kyltit.valolaatikko(self, "\n".join(str(q[0]).split("")), W, Color(0.1, 0.5, 0.25), {"font": 30, "fontti": q[1], "kaksi": true}), px, -1.0, 0.3)
		px += 0.7
	var pieni := B.sign_plate(self, "OTTAKAA\nNUMERO", Color(0.95, 0.9, 0.5), K, 0.3, 44)
	Kyltit.skaalaa(pieni, 0.35)
	_l(pieni, px, -1.0, 0.03)
	var x := -5.8
	for m: Array in [["umpitie"], ["taksi"], ["kiertoliittyma"], ["ohitus"], ["suojatie"], ["pysakointi"], ["pysakki"], ["paikallispysakki"], ["korkeus", "4,6 m"], ["nopeus", "50"], ["stop"], ["kolmio"]]:
		_l(Merkit.merkki(self, m[0], {"arvo": m[1] if m.size() > 1 else ""}), x, 0.7, 0.05)
		x += 1.05


func _kuva(nimi: String, kohde: Vector3, et: float, sivu := 0.0) -> void:
	_cam.look_at_from_position(kohde + global_basis * Vector3(sivu * et, -0.04 * et, et), kohde)
	await Ruutu.kuva(self, "%s/%s.png" % [_out, nimi])
	print("kuva " + nimi)


func _kuvaa() -> void:
	for i in 5:
		await get_tree().process_frame
	await _kuva("yleis", to_global(Vector3(0.1, 3.2, 0)), 9.6)
	await _kuva("merkit", to_global(Vector3(-0.2, 0.0, 0)), 6.4)
	await _kuva("tolpat", to_global(Vector3(-4.2, -0.6, 1.2)), 2.8, 0.3)
	await _kuva("tolpat_takaa", to_global(Vector3(-5.6, -0.6, 1.2)), -1.05, -0.4)
	if "--yleiset" in OS.get_cmdline_user_args():
		get_tree().quit()
		return
	for i in _lahi.size():
		var n: Node3D = _lahi[i]
		await _kuva("lahi_%02d" % i, n.global_position, float(n.get_meta("width", 1.2)) * 0.8 + 0.25, 0.35)
	_sun.light_energy = 0.02
	_env.ambient_light_energy = 0.12
	_env.background_color = Color(0.05, 0.07, 0.14)
	get_tree().call_group("katuvalot", "aseta", true)
	await _kuva("yo", to_global(Vector3(0.1, 3.2, 0)), 9.6)
	print("KYLTTITYYPIT OK")
	get_tree().quit()
