extends "res://tools/testit/juomat_kuvat.gd"
## Avoimet juomalasit läheltä (scripts/juomalasit.gd, docs/juomat.md): lajit, juomat, tasot, kallistus, ylhäältä ja hämärässä; mitat ja pintojen
## suunnat tarkistetaan verkoista. Ajo: tools/testit/aja.sh tscn tools/testit/juomalasit_kuvat.tscn [kansio] [--vain=lajit,tasot]

const Lasit := preload("res://scripts/juomalasit.gd")
const TAYDET := [["tuoppi", {"juoma": "olut"}], ["olutlasi", {"juoma": "olut"}], ["viinilasi", {"juoma": "punaviini"}], ["kuohulasi", {"juoma": "kuohuviini"}],
	["kolalasi", {"juoma": "kola", "jaita": 3, "pilli": true}], ["juomalasi", {"juoma": "vesi"}]]


func _ready() -> void:
	var out := "user://juomalasit_kuvat"
	var vain: PackedStringArray = []
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--vain="):
			vain = a.trim_prefix("--vain=").split(",")
		elif not a.begins_with("--"):
			out = a
	DirAccess.make_dir_recursive_absolute(out)
	_valot()
	_tarkista()
	var tyhjat := TAYDET.map(func(q: Array) -> Array: return [q[0], {}])
	var tasot := [1.0, 0.75, 0.5, 0.25, 0.0].map(func(t: float) -> Array: return ["tuoppi", {"juoma": "olut", "taso": t}])
	var tasot2 := [["olutlasi", 1.0], ["olutlasi", 0.5], ["viinilasi", 0.5], ["kuohulasi", 0.4], ["kolalasi", 0.5]].map(func(q: Array) -> Array:
		return [q[0], {"juoma": {"olutlasi": "olut", "viinilasi": "valkoviini", "kuohulasi": "kuohuviini", "kolalasi": "kola"}[q[0]], "taso": q[1], "jaita": 3 if q[0] == "kolalasi" else 0}])
	var sarjat := {
		"lajit": [TAYDET, 0.115, Vector3(0, 0.35, 1), Vector3.ZERO], "ylha": [TAYDET, 0.115, Vector3(0, 1.3, 1), Vector3.ZERO], "tyhjat": [tyhjat, 0.115, Vector3(0, 0.35, 1), Vector3.ZERO],
		"tasot": [tasot, 0.125, Vector3(0, 0.30, 1), Vector3.ZERO], "tasot2": [tasot2, 0.115, Vector3(0, 0.55, 1), Vector3.ZERO],
		"kahva": [[TAYDET[0], TAYDET[0], tyhjat[0]], 0.17, Vector3(0, 0.30, 1), Vector3(0, 1.2, 2.6)]}
	for nimi: String in sarjat:
		if vain.is_empty() or vain.has(nimi):
			var q: Array = sarjat[nimi]
			await _rivi(out, nimi, q[0], q[1], q[2], q[3])
	if vain.is_empty() or vain.has("kallista"):
		await _kallista(out)
	if vain.is_empty() or vain.has("hamara"):
		await _hamara(out)
	print("LASIT %s: %d vikaa" % ["OK" if _viat == 0 else "VIKA", _viat])
	get_tree().quit(0 if _viat == 0 else 1)


## Mitat, seinämän paksuus joka korkeudella, tilavuus ja se, että pohja ja juoman pinta näyttävät etupuolensa.
func _tarkista() -> void:
	for q: Array in TAYDET:
		var laji: String = q[0]
		var tie: Dictionary = Lasit.LASIT[laji]
		var n := Lasit.tee(laji, {"juoma": q[1].juoma})
		var a: AABB = (n.get_node("Lasi") as MeshInstance3D).mesh.get_aabb()
		var ohuin := INF
		var y: float = float(tie.pohja) + 0.004
		var tilavuus := 0.0
		var taynna: float = Lasit.pinta(laji, 1.0)
		while y < float(tie.h) - 0.002:
			var ulko := Lasit._ulko_r(tie.u, y)
			for j in 48:
				ohuin = minf(ohuin, ulko * Lasit._muoto(laji, TAU * j / 48.0, y) - Lasit._sisa_r(tie.s, y))
			if y < taynna:
				tilavuus += PI * pow(Lasit._sisa_r(tie.s, y), 2.0) * 0.001 * 1000.0
			y += 0.001
		var huuli := Lasit.pinta(laji, 1.0) + Lasit.vaahto(q[1].juoma, 1.0) < float(tie.h) - 0.004
		var ok := absf(a.end.y - float(tie.h)) < 0.001 and absf(a.position.y) < 0.0005 and ohuin > 0.0007 and huuli
		print("LASI %s %s: h %.4f, pohja %.4f, ohuin seinämä %.1f mm, juomaa %.0f ml" % ["OK" if ok else "VIKA", laji, a.end.y, a.position.y, ohuin * 1000.0, tilavuus * 1000.0])
		_viat += 0 if ok else 1
		n.get_node("Varjo").free()  # peittäisi nurin kääntyneen pinnan
		_umpi(laji, {}, true, n)
		_umpi(laji, {}, false, n)
		n.free()


func _rivi(out: String, nimi: String, lasit: Array, vali: float, suunta: Vector3, kierrot: Vector3) -> void:
	var juuri := Node3D.new()
	add_child(juuri)
	for i in lasit.size():
		var n := Lasit.tee(lasit[i][0], lasit[i][1])
		n.position.x = (i - (lasit.size() - 1) / 2.0) * vali
		n.rotation.y = kierrot[i] if kierrot != Vector3.ZERO else -n.position.x * 0.5
		juuri.add_child(n)
	var kohta := Vector3(0, 0.088, 0)
	_cam.position = kohta + suunta.normalized() * ((lasit.size() * vali + 0.04) / 2.0 / tan(deg_to_rad(_cam.fov / 2.0)) / 1.72)
	_cam.look_at(kohta)
	await _kuva(out, nimi)
	juuri.queue_free()


## Kallistus 0-75 astetta: pinta vaakasuorassa ja huulen alla, eikä levy tule seinämän läpi.
func _kallista(out: String) -> void:
	var juuri := Node3D.new()
	add_child(juuri)
	for i in 5:
		for r in 2:
			var n := Lasit.tee(["tuoppi", "viinilasi"][r], {"juoma": ["olut", "punaviini"][r]})
			n.position = Vector3((i - 2) * 0.25 - 0.05 * i / 4.0, 0.33 - r * 0.29, 0)
			n.rotation = Vector3(0, 0, -deg_to_rad([0.0, 20.0, 40.0, 58.0, 75.0][i]))
			juuri.add_child(n)
	_cam.position = Vector3(0, 0.62, 1.75)
	_cam.look_at(Vector3(0.03, 0.26, 0))
	await _kuva(out, "kallista")
	juuri.queue_free()


## Kapakan hämärä: tumma tausta ja yksi lamppu yläpuolella.
func _hamara(out: String) -> void:
	var env: Environment = (find_children("*", "WorldEnvironment", true, false)[0] as WorldEnvironment).environment
	var au: DirectionalLight3D = find_children("*", "DirectionalLight3D", true, false)[0]
	env.background_color = Color(0.05, 0.035, 0.03)
	env.ambient_light_energy = 0.16
	au.light_energy = 0.12
	var lamppu := OmniLight3D.new()
	lamppu.position = Vector3(0.1, 0.9, 0.3)
	lamppu.light_color = Color(1.0, 0.78, 0.5)
	lamppu.light_energy = 1.4
	lamppu.omni_range = 3.0
	add_child(lamppu)
	var seina := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(3, 1.2, 0.05)
	seina.mesh = bm
	seina.position = Vector3(0, 0.5, -0.8)
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.30, 0.17, 0.10)
	seina.material_override = m
	add_child(seina)
	await _rivi(out, "hamara", TAYDET, 0.115, Vector3(0, 0.45, 1), Vector3.ZERO)
