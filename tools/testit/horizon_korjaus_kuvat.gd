extends Node3D
## Talbot Horizonin moottoritila (scripts/horizon_moottori.gd) ja korjauspeli (scripts/horizon_korjaus_game.gd) ilman koko maailmaa.
## aja.sh tscn tools/testit/horizon_korjaus_kuvat.tscn -- --osa=malli
##   malli: moottoritila pelin asemilta, ylhäältä ja lähikuvina.
##   hae: otteiden haku (käden kierto ja kyynärpää, horizon_korjaus_game.gd TANGOT ja PINSETIT) nivelrajoissa.
##   peli: botti pelaa korjauksen läpi amisten kanssa; kuva jokaisesta vaiheesta (--aloitus=0..2, --akku=loytynyt).
##   porukka: amikset auton ympärillä, läpimenot ja Jipen hallilamppu.
##   viat: väärä järjestys kipinöi, kolmas moka aloittaa vaiheen alusta, liian kireä ja löysä hihna, keskeytys ja jatko.

const Vehicles := preload("res://scripts/vehicles.gd")
const Maali := preload("res://scripts/horizon_maali.gd")
const Moottori := preload("res://scripts/horizon_moottori.gd")
const B := preload("res://scripts/build.gd")
const Peli := preload("res://scripts/horizon_korjaus_game.gd")
const Looks := preload("res://scripts/looks.gd")
const Amikset := preload("res://scripts/rikos/amikset.gd")
const Pose := preload("res://scripts/pose.gd")
const Asento := preload("res://tools/testit/asento.gd")

var out := "user://horizon_korjaus"
var vikoja := 0
var auto: Node3D
var cam: Camera3D
var g: Node3D  # peli
var _valmiit := []
var _huudot := []
var _loppunut := false


func _ok(cond: bool, t: String) -> void:
	print(("KG OK " if cond else "TESTI VIKA ") + t)
	if not cond:
		vikoja += 1


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _snap(nimi: String) -> void:
	await load("res://tools/testit/ruutu.gd").kuva(self, out.path_join("hk_%s.png" % nimi))


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		out = args[0]
	DirAccess.make_dir_recursive_absolute(out)
	var osa := "malli"
	for a in args:
		if a.begins_with("--osa="):
			osa = a.trim_prefix("--osa=")
	match osa:
		"malli":
			await _malli()
		"hae":
			await _hae()
		"peli":
			await _peli()
		"viat":
			await _viat()
		"porukka":
			await _porukka()
	print("KG valmis, vikoja %d, kuvat %s" % [vikoja, out])
	get_tree().quit()


func _valo() -> void:
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color(0.62, 0.74, 0.88)
	env.environment.ambient_light_color = Color(0.75, 0.78, 0.85)
	env.environment.ambient_light_energy = 0.65
	env.environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-50, 150, 0)
	sun.shadow_enabled = true
	add_child(sun)
	B.mesh(self, B.boxm(Vector3(40, 0.1, 40)), Vector3(0, -0.05, 0), Color(0.45, 0.42, 0.37))


func _romu() -> void:
	auto = Node3D.new()
	add_child(auto)
	Vehicles.horizon(auto, Color.WHITE, "VAA-104", Maali.materiaali(ImageTexture.create_from_image(Maali.romu())), true)


func _malli() -> void:
	_valo()
	_romu()
	cam = Camera3D.new()
	cam.near = 0.03
	add_child(cam)
	cam.current = true
	var d: Dictionary = auto.get_meta("moottoritila")
	var kolmioita := 0
	var piirtoja := 0
	for m: MeshInstance3D in (d.juuri as Node3D).find_children("*", "MeshInstance3D", true, false):
		for i in m.mesh.get_surface_count():
			piirtoja += 1
			var ar := m.mesh.surface_get_arrays(i)
			kolmioita += (ar[Mesh.ARRAY_INDEX] as PackedInt32Array).size() / 3 if ar[Mesh.ARRAY_INDEX] != null else (ar[Mesh.ARRAY_VERTEX] as PackedVector3Array).size() / 3
	print("KG moottoritila: %d kolmiota, %d pintaa, %d tekstiä" % [kolmioita, piirtoja, (d.juuri as Node3D).find_children("*", "Label3D", true, false).size()])
	var kuvat := {
		"yleis": [Vector3(0.0, 1.55, -2.75), Vector3(0, 0.85, -1.3), 46.0],
		"edesta": [Vector3(0.0, 1.38, -2.0), Vector3(0.0, 0.7, -1.42), 62.0],
		"ylhaalta": [Vector3(0.0, 2.3, -2.1), Vector3(0.0, 0.6, -1.33), 38.0],
		"akku": [Vector3(-0.34, 1.32, -2.05), Vector3(-0.42, 0.72, -1.6), 46.0],
		"tulpat": [Vector3(0.08, 1.28, -1.98), Vector3(0.09, 0.66, -1.44), 46.0],
		"jakaja": [Vector3(0.12, 1.0, -1.86), Vector3(0.13, 0.64, -1.5), 34.0],
		"hihna": [Vector3(0.8, 1.3, -1.62), Vector3(0.34, 0.47, -1.45), 34.0],
		"putsari": [Vector3(0.05, 1.3, -1.5), Vector3(0.03, 0.8, -1.05), 40.0],
		"pelti": [Vector3(0.0, 0.95, -2.3), Vector3(0.0, 1.35, -1.1), 55.0],
		"sivulta": [Vector3(3.6, 1.5, -3.0), Vector3(0, 0.75, -0.6), 40.0],
	}
	for t: int in [0, 3]:
		Moottori.aseta(d, t)
		for n: String in kuvat:
			if t == 3 and n in ["putsari", "pelti", "sivulta", "jakaja"]:
				continue
			var k: Array = kuvat[n]
			cam.fov = k[2]
			cam.look_at_from_position(k[0], k[1], Vector3.UP)
			await _frames(4)
			await _snap("%d_%s" % [t, n])


func _arg(nimi: String, oletus: String) -> String:
	for a in OS.get_cmdline_user_args():
		if a.begins_with(nimi + "="):
			return a.substr(nimi.length() + 1)
	return oletus


func _tee_peli(aloitus := 0, porukka := true, bot := false) -> void:
	_valmiit = []
	_huudot = []
	_loppunut = false
	g = Peli.new()
	g.aloitus = aloitus
	g.bot = bot
	g.akku_laji = _arg("--akku", "ostettu")
	if porukka:
		for nimi: String in Amikset.LOOKS:
			var ch: Node3D = Looks.make(self, Amikset.LOOKS[nimi])
			g.amikset[nimi] = ch
	g.vaihe_valmis.connect(func(n: int) -> void: _valmiit.append(n))
	g.finished.connect(func() -> void: _loppunut = true)
	auto.add_child(g)
	g._huutelu.huudettu.connect(func(nimi: String, rivi: String) -> void: _huudot.append("%s: %s" % [nimi, rivi]))


# --- Otteiden haku -----------------------------------------------------------------------------------------------------

func _virhe(lr: String, o: Dictionary, tf: Transform3D) -> float:
	var h: Node3D = g._omat.hahmo
	g._omat.paivita(g._kum, {lr: [o, tf]})
	h.refresh_pose()
	var halu: Transform3D = h.transform.affine_inverse() * tf * (o.kasi as Transform3D)
	var sk: Skeleton3D = h.skeleton
	var nyt: Basis = (h.model.transform * sk.transform * sk.get_bone_global_pose(sk.find_bone("hand" + lr))).basis.orthonormalized()
	return g._omat.virhe(lr, [o, tf]) * 10.0 + nyt.get_rotation_quaternion().angle_to(halu.basis.orthonormalized().get_rotation_quaternion()) + 0.05 * float(h.nivel_korjaukset)


## Silmä asemalle ja nojaus niin, että käsi yltää (kuten pelin _walk).
func _nojaan(asema: int, tf: Transform3D, o: Dictionary, lr: String) -> void:
	g._asema = asema
	var a0: Dictionary = g.ASEMAT[asema]
	g._teko = {"noja": true, "kohta": tf}
	g._kum = g._kumarruksen_kohde()
	g._teko = {}
	g._silma = a0.silma + Vector3(float(_arg("--sx", "0")), float(_arg("--sy", "0")), float(_arg("--sz", "0")))
	g.eye = g._silma
	g.yaw_center = g._aim_to(a0.katse).x
	for q in 3:
		var a: Vector2 = g._aim_to(tf.origin)
		g._yaw = a.x
		g._pitch = a.y
		g.eye = g._omat.nojaa(g._silma, g._kum, {lr: [o, tf]}, 0.9)


## Kunkin otteen asennot pelissä: malli -> [käsi, [[asema, esineen asento], ...]].
func _asennot() -> Dictionary:
	var M := Moottori
	var d: Dictionary = g.d
	var out := {}
	var rk := []
	var navat := _arg("--napa", "plus,miinus").split(",")
	for napa: String in navat:
		for k: float in [-0.34, 0.0, 0.34]:
			rk.append([0, g._raikan_asento(napa, k)])
	out["raikka"] = ["_r", rk]
	var hi := []
	var ka := []
	for k: float in [0.12, 0.6, 0.86]:
		M.kireys(d, k)
		ka.append([2, M.kanki(d)])
		for q: float in [-0.34, 0.34]:
			hi.append([2, g._raikan_asento("hihna", q)])
	M.kireys(d, 0.12)
	out["raikka_hihna"] = ["_r", hi]
	out["rauta"] = ["_l", ka]
	var ha := []
	var ke := []
	for napa: String in navat:
		for u: float in [0.0, 0.5, 1.0]:
			d.kengat[napa].asento(M.napakohta(napa), u, 0.0)
			ke.append([0, g._kengan_asento(napa)])
		for t: float in [0.0, 0.1, 0.3]:
			ha.append([0, g._harjan_asento(napa, t)])
		d.kengat[napa].asento(M.napakohta(napa), 0.0, 1.0)
	out["harja"] = ["_r", ha]
	out["kenka"] = ["_r", ke]
	var kahva := []
	for tf: Transform3D in [Transform3D(Basis.IDENTITY, M.AKKU), Transform3D(Basis.IDENTITY, M.AKKU + Vector3(0, 0.4, 0)), Transform3D(Basis(Vector3.UP, -0.3), Vector3(-0.8, 1.08, -1.75)), g._maassa(), (d.uusi as Node3D).transform]:
		var alku: Transform3D = d.vanha.transform
		d.vanha.transform = tf
		M.kahva(d.vanha, 1.0)
		kahva.append([0, g._kahvan_asento(d.vanha)])
		d.vanha.transform = alku
		M.kahva(d.vanha, 0.0)
	out["kahva"] = ["_r", kahva]
	var hl := []
	var ht := []
	for k in 4:
		hl.append([1, M.lepo(k)])
		ht.append([1, M.tulppa(k + 1)])
		ht.append([1, M.tulppa(k + 1).translated_local(Vector3(0, 0, 0.055))])
	out["hattu_lepo"] = ["_r", hl]
	out["hattu"] = ["_r", ht]
	return out


func _hae() -> void:
	_valo()
	_romu()
	_tee_peli(0, _arg("--ote", "") == "lamppu")
	await _frames(3)
	g.set_process(false)
	var haluttu := _arg("--ote", "")
	var t0 := Time.get_ticks_msec()
	if haluttu == "raikka_hihna":
		for q in range(-8, 9):
			g.hihna_kulma = q * 0.15
			print("KG varren kulma %.2f" % g.hihna_kulma)
			_hae_otteet(_asennot(), haluttu, 2)
	elif haluttu == "poiminta":
		_hae_poiminta()
	elif haluttu == "lamppu":
		_hae_lamppu()
	elif haluttu == "raikka":
		for q in range(-5, 6):
			for napa: String in ["plus", "miinus"]:
				g.raikka_kulma[napa] = q * 0.15
			print("KG varren kulma %.2f" % (q * 0.15))
			_hae_otteet(_asennot(), haluttu, 3)
	elif haluttu == "harja":
		for x: float in [-1.4, -0.8, -0.4, 0.0, 0.4]:
			for y: float in [0.1, -0.2, -0.5, -0.9]:
				for napa: String in ["plus", "miinus"]:
					g.harja_varsi[napa] = Vector3(x, y, 1.0)
				print("KG varsi %.1f %.1f" % [x, y])
				_hae_otteet(_asennot(), haluttu, 2)
	else:
		_hae_otteet(_asennot(), haluttu, 6)
	print("KG haku %d ms" % (Time.get_ticks_msec() - t0))
	await _snap("hae")


## Jipen hallilamppu: kahvan suunta, kämmenen puoli ja kyynärpää niin, ettei nivelrajoihin osuta.
func _hae_lamppu() -> void:
	var ch: Node3D = g.amikset["jipe"]
	var sk: Skeleton3D = ch.skeleton
	var l := []
	for paikka: Vector3 in [Vector3(0.8, 1.2, -1.05), Vector3(0.78, 1.12, -1.15)]:
		for suunta: Vector3 in [Vector3(-0.6, 0.1, -0.5), Vector3(-0.6, -0.1, -0.5), Vector3(-0.8, 0.0, -0.3), Vector3(-0.8, 0.0, 0.0)]:
			var tf: Transform3D = g.lampun_asento(paikka, suunta)
			for i in 24:
				for ky: Vector3 in [Vector3(0.45, 0.9, 0.0), Vector3(0.35, 0.7, 0.2), Vector3(-0.45, 0.9, 0.0), Vector3(-0.35, 0.7, 0.2)]:
					g.lampun_ote(tf, i * TAU / 24.0, ky)
					ch.refresh_pose()
					var irti: float = (ch.bone_position("hand_r") as Vector3).distance_to(ch._ik["arm_r"][3]) * 1000.0
					var ky_y: float = (ch.global_transform * (ch.bone_position("lowerarm_r") as Vector3)).y
					l.append([ch.nivel_korjaukset, i, suunta, paikka, ky, irti, ky_y])
	l.sort_custom(func(a: Array, b: Array) -> bool: return a[0] + a[5] * 0.1 + a[6] < b[0] + b[5] * 0.1 + b[6])
	print("KG lamppu rajoitta %d / %d" % [l.filter(func(x: Array) -> bool: return x[0] == 0).size(), l.size()])
	for x: Array in l.slice(0, 14):
		print("KG lamppu nivel %d kierto %d suunta %s paikka %s kyynär %s irti %.0f mm, kyynärpää %.2f m" % x)


## Hatun poiminta jäähdyttimen päältä: käden pinta ei saa mennä säiliön yläpinnan alle.
func _hae_poiminta() -> void:
	var h: Node3D = g._omat.hahmo
	var l := []
	var luut := ["hand_r"]
	for so: String in ["thumb", "index", "middle", "ring", "pinky"]:
		for q in ["01", "02", "03"]:
			luut.append("%s_%s_r" % [so, q])
	for kall: float in [-0.4, -0.2, 0.0, 0.2, 0.4]:
		for q in 17:
			var i := 1.0 + q * 0.25
			var o: Dictionary = g.tee_ote("hattu_lepo", i * TAU / 24.0, Vector3.ZERO, kall)
			for ky: Vector3 in [Vector3(0.6, -0.3, 0.8), Vector3(0.6, 0.2, 0.8), Vector3(0.3, 0.0, 1.0)]:
				o.kyynar = ky
				var pahin := 0.0
				var irti := 0.0
				for k in 4:
					var tf := Moottori.lepo(k)
					_nojaan(1, tf, o, "_r")
					pahin = maxf(pahin, _virhe("_r", o, tf))
					irti = maxf(irti, g._omat.virhe("_r", [o, tf]) * 1000.0)
				if pahin > 0.3:
					continue
				var alin := 9.0
				for p: Vector3 in Pose.limb_points(h, g, luut):
					if p.z < -1.71 and p.z > -1.83:
						alin = minf(alin, p.y)
				l.append([alin, pahin, irti, kall, i, ky])
	l.sort_custom(func(a: Array, b: Array) -> bool: return a[0] - a[1] * 0.05 > b[0] - b[1] * 0.05)
	for x: Array in l.slice(0, 12):
		print("KG poiminta alin %.4f virhe %.2f (%.0f mm) kallistus %.1f kierto %.2f kyynär %s" % x)


func _hae_otteet(asennot: Dictionary, haluttu: String, montako: int) -> void:
	var h: Node3D = g._omat.hahmo
	for malli: String in asennot:
		if haluttu != "" and not (malli in haluttu.split(",")):
			continue
		var lr: String = asennot[malli][0]
		var l := []
		var pohja: Dictionary = g.tee_ote(malli, 0.0)
		h.set_grip(lr, pohja.rots)
		g._omat._otteet = {lr: pohja.rots}
		var pinsetti: bool = Peli.PINSETIT.has(malli)
		var at: Vector3 = Vector3.ZERO if pinsetti else Peli.TANGOT[malli][2]
		for ky: Vector3 in [Vector3(0.6, -0.8, 0.2), Vector3(1, 0.1, 0.1), Vector3(0.9, -0.4, 0.2), Vector3(0.3, -1, 0.1), Vector3(1.0, 0.6, 0.2), Vector3(0.6, -0.3, 0.8)]:
			for i in 24:
				var kasi: Transform3D
				if pinsetti:  # kierto esineen Z-akselin ympäri
					kasi = Transform3D(Basis(Vector3.BACK, 0.0), Vector3.ZERO)
					var k0 := Transform3D(Basis(Vector3.RIGHT, PI / 2.0))
					kasi = k0 * Transform3D(Basis(Vector3.UP, i * TAU / 24.0)) * k0.affine_inverse() * (pohja.kasi as Transform3D)
				else:
					kasi = Transform3D(Basis.IDENTITY, at) * Transform3D(Basis(Vector3.UP, i * TAU / 24.0)) * Transform3D(Basis.IDENTITY, -at) * (pohja.kasi as Transform3D)
				var o := {"rots": pohja.rots, "kyynar": ky, "kasi": kasi}
				var pahin := 0.0
				var summa := 0.0
				for a: Array in asennot[malli][1]:
					_nojaan(a[0], a[1], o, lr)
					var v := _virhe(lr, o, a[1])
					if _arg("--loki", "") == "%d" % i and ky == Vector3(0.6, -0.3, 0.8):
						print("KG loki %s %.2f (%.0f mm) silmä %s yaw %.2f pitch %.2f kum %.2f nivel %d kohta %s" % [malli, v, g._omat.virhe(lr, [o, a[1]]) * 1000.0, g.eye.snappedf(0.001), g._yaw, g._pitch, g._kum, h.nivel_korjaukset, (a[1] as Transform3D).origin.snappedf(0.001)])
					pahin = maxf(pahin, v)
					summa += v
					if pahin > 1.2:
						break
				l.append([pahin, summa / (asennot[malli][1] as Array).size(), i, ky])
		l.sort_custom(func(a: Array, b: Array) -> bool: return a[0] + a[1] < b[0] + b[1])
		print("KG ote %-13s %s" % [malli, "  ".join(range(montako).map(func(q: int) -> String: return "%.2f/%.2f %d %s" % [l[q][0], l[q][1], l[q][2], l[q][3]]))])


# --- Läpipeluu ---------------------------------------------------------------------------------------------------------

func _peli() -> void:
	_valo()
	_romu()
	await _frames(2)
	_tee_peli(int(_arg("--aloitus", "0")), true, true)
	await _frames(2)
	var otettu := {}
	var irti := {}
	var ohita := 0
	var ote_virhe := 0.0
	var t0 := Time.get_ticks_msec()
	while not _loppunut and Time.get_ticks_msec() - t0 < 240000:
		await get_tree().process_frame
		if _loppunut or not is_instance_valid(g):
			break
		var teko: String = g._teko.get("laji", "")
		var avain := ""
		if teko != "":
			var osa: String = g._teko.osa
			var t: float = g._teko.t
			var id := str(g._teko.id)
			match teko:
				"irrota", "kirista", "harjaa":
					if osa == "tyo" and t > float(g._teko.t0) + 0.4:
						avain = "%s_%s" % [teko, id]
				"nosta", "kiinnita":
					if t > 0.55 and t < 0.8:
						avain = "%s_%s" % [teko, id]
				"vanha", "uusi":
					for k: Array in [[0.55, "a"], [1.1, "b"], [1.7, "c"], [2.3, "d"]]:
						if absf(t - float(k[0])) < 0.05:
							avain = "%s_%s" % [teko, k[1]]
				"ota", "paina":
					if t > 0.3 and t < 0.38 or (teko == "paina" and t > 0.36 and t < 0.44):
						avain = "%s_%s" % [teko, id]
				"hihna":
					if osa == "tyo" and g._kierto > 0.35:
						avain = "hihna"
			# Käsi kiinni esineessä: todellinen paikka verrattuna haluttuun.
			var kosketus: bool = osa == "tyo" or {"nosta": t > 0.32 and t < 0.86, "kiinnita": t > 0.32 and t < 0.95, "vanha": t > 0.4 and t < 2.55, "uusi": t > 0.4 and t < 2.55,
				"ota": t > 0.3, "paina": t < 0.42 or g._teko.has("ohi"), "laske": t < 0.36}.get(teko, false)
			if ohita > 0:  # kuvan tallennus pysäytti ruudun: seuraava askel on pitkä
				ohita -= 1
			elif kosketus and g._malli != "":
				for lr: String in ["_r"] + (["_l"] if g._malli_l != "" else []):
					var v: float = g._omat.virhe(lr, [g._ote_nyt if lr == "_r" else g._ote(g._malli_l), g._kt if lr == "_r" else g._kl])
					var kk := "%s %s%s" % [teko, id, lr]
					var e: Array = irti.get(kk, [0.0, 0.0, 0, 0])
					irti[kk] = [maxf(e[0], v), t if v > e[0] else e[1], e[2] + 1, e[3] + (1 if v > 0.012 else 0)]
					ote_virhe = maxf(ote_virhe, v)
		elif g._kadessa >= 0 and g._kohde.get("laji", "") == "paina":
			avain = "kadessa_%d" % g._kadessa
		elif g._loppu_t > 0.8:
			for k: Array in [[1.0, "a"], [2.6, "b"], [5.0, "c"]]:
				if absf(g._loppu_t - float(k[0])) < 0.06:
					avain = "loppu_" + str(k[1])
		elif g._matka.is_empty() and g._odota < 0.0 and not otettu.has("alku_%d" % g.vaihe):
			avain = "alku_%d" % g.vaihe
		if avain != "" and not otettu.has(avain):
			otettu[avain] = true
			await _snap("%02d_%s" % [otettu.size(), avain])
			ohita = 2
	for kk: String in irti:
		if irti[kk][0] > 0.008:
			print("KG ote %-18s suurin ero %.0f mm (t %.2f), %d/%d ruutua yli 12 mm" % [kk, irti[kk][0] * 1000.0, irti[kk][1], irti[kk][3], irti[kk][2]])
	_ok(_loppunut, "peli loppui (%d s)" % ((Time.get_ticks_msec() - t0) / 1000))
	_ok(_valmiit == range(int(_arg("--aloitus", "0")), 3), "vaiheet valmiit %s" % [_valmiit])
	_ok(ote_virhe < 0.03, "käsi pysyy esineessä (suurin ero %.0f mm)" % (ote_virhe * 1000.0))
	print("KG huudot: ", _huudot)


## Odottaa, että ehto täyttyy (enintään s sekuntia). Palauttaa, täyttyikö se.
func _odota(ehto: Callable, s: float) -> bool:
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < s * 1000.0:
		if ehto.call():
			return true
		await get_tree().process_frame
	return ehto.call()


func _vapaa() -> bool:
	return g._vapaa()


## Botti pelaa, kunnes ehto täyttyy; sitten ohjaus takaisin testille.
func _botilla(ehto: Callable, s := 40.0) -> void:
	g.bot = true
	await _odota(ehto, s)
	g.bot = false
	g.testi_alas = 0
	await _odota(_vapaa, 4.0)


func _tee(laji: String, id: Variant, alas := 1) -> void:
	await _odota(_vapaa, 4.0)
	if not g.testi_klikkaa(laji, id):
		print("TESTI VIKA kohdetta ei ole tarjolla: %s %s" % [laji, id])
		return
	g.testi_alas = alas


func _viat() -> void:
	_valo()
	_romu()
	await _frames(2)
	_tee_peli()
	await _frames(20)
	# Lyhyt klikkaus ei väännä: ohje, ei mokaa.
	await _tee("irrota", "miinus", 0)
	await _odota(_vapaa, 3.0)
	_ok(g.virheet == 0 and g._kiri.miinus > 0.95 and g._viesti != "", "lyhyt klikkaus neuvoo pitämään pohjassa")
	# Irti päästäessä väännetty osuus säilyy.
	await _tee("irrota", "miinus")
	await _odota(func() -> bool: return g._kiri.miinus < 0.6, 5.0)
	g.testi_alas = 0
	await _odota(_vapaa, 3.0)
	_ok(g._kiri.miinus < 0.62 and g._kiri.miinus > 0.3 and not g._irti.miinus, "puolitiehen väännetty mutteri jää siihen (%.2f)" % g._kiri.miinus)
	# Plussa ensin: kipinät.
	await _tee("irrota", "plus")
	await _odota(func() -> bool: return g.virheet == 1, 3.0)
	await _frames(3)
	await _snap("kipina_irti")
	_ok(g.virheet == 1 and not g._irti.plus, "plussa ensin irti: kipinät ja moka")
	await _odota(_vapaa, 3.0)
	# Uusi akku ennen vanhan poistoa: vain neuvo.
	await _tee("uusi", 0)
	await _frames(10)
	_ok(g.virheet == 1 and g._uusi == "laatikolla", "uutta akkua ei saa, ennen kuin vanha on pois")
	await _botilla(func() -> bool: return g._uusi == "paikalla")
	_ok(g._uusi == "paikalla" and g._vanha == "maassa", "akku vaihdettu")
	# Miinus ensin kiinni: kipinät.
	await _tee("kiinnita", "miinus")
	await _odota(func() -> bool: return g.virheet == 2, 3.0)
	await _frames(3)
	await _snap("kipina_kiinni")
	await _odota(_vapaa, 3.0)
	_ok(g.virheet == 2 and g._irti.miinus, "miinus ensin kiinni: kipinät, moka ja kenkä takaisin sivuun")
	await _tee("kiinnita", "miinus")
	await _odota(func() -> bool: return g.virheet == 3, 3.0)
	await _snap("kolmas_moka")
	await _odota(func() -> bool: return g._musta > 0.6, 4.0)
	await _snap("alusta_musta")
	await _odota(func() -> bool: return g._musta <= 0.0 and g.virheet == 0, 4.0)
	await _frames(4)
	await _snap("alusta")
	_ok(g.vaihe == 0 and g.virheet == 0 and g._vanha == "paikalla" and g._kiri.plus == 1.0 and not g._irti.miinus and g.d.kengat.plus.mutteri != null, "kolmas moka aloittaa vaiheen alusta")
	# Johdot.
	await _botilla(func() -> bool: return g.vaihe == 1 and _vapaa(), 60.0)
	_ok(g.vaihe == 1 and _valmiit == [0], "akkuvaihe valmis")
	g._alt_action()
	await _odota(_vapaa, 3.0)
	g._yaw = g._aim_to(Moottori.napa(1).origin).x
	g._pitch = g._aim_to(Moottori.napa(1).origin).y
	await _frames(20)
	await _snap("jakaja")
	_ok(g._asema == g.JAKAJA and g._kohde.get("laji", "") == "napa" and g._kohde.id == 1, "jakajan kansi läheltä: 2. napa tähtäimessä (%s)" % [g._kohde.get("nimi", "")])
	g._action()
	await _odota(_vapaa, 3.0)
	await _frames(12)
	await _snap("hehku")
	_ok(g._asema == 1 and g._hehku[1] > 3.0, "navan johto hehkuu, kun katse palaa moottoriin")
	await _tee("ota", 1)
	await _odota(_vapaa, 3.0)
	_ok(g._kadessa == 1, "johto kädessä")
	g._alt_action()
	await _odota(func() -> bool: return g._kadessa < 0, 3.0)
	await _odota(_vapaa, 3.0)
	_ok(g._kadessa == -1, "johto takaisin jäähdyttimen päälle")
	await _tee("ota", 1)
	await _odota(_vapaa, 3.0)
	await _tee("paina", 2)
	await _odota(func() -> bool: return g.virheet == 1, 3.0)
	await _frames(4)
	await _snap("vaara_tulppa")
	await _odota(_vapaa, 3.0)
	_ok(g.virheet == 1 and g._kadessa == 1 and g.d.johdot[1].sylinteri < 0, "väärä tulppa: yskähdys, moka ja johto jää käteen")
	await _botilla(func() -> bool: return g.vaihe == 2 and _vapaa(), 40.0)
	_ok(g.vaihe == 2, "johtovaihe valmis")
	# Hihna: liian aikaisin irti (ei mokaa) ja liian kireälle (moka).
	await _tee("hihna", 0)
	await _odota(func() -> bool: return g._teko.get("osa", "") == "tyo", 3.0)
	while g._kireys < 0.45 and g._teko.get("osa", "") == "tyo":
		g._hiiri.x = -0.012
		await get_tree().process_frame
	g.testi_alas = 0
	await _frames(16)
	await _snap("loysa")
	await _odota(_vapaa, 3.0)
	_ok(g.virheet == 0 and g._kierto == 0.0 and g._kireys < 0.2, "liian löysällä irti: hihna löystyy, ei mokaa")
	await _tee("hihna", 0)
	await _odota(func() -> bool: return g._teko.get("osa", "") == "tyo", 3.0)
	var t0 := Time.get_ticks_msec()
	while g.virheet == 0 and Time.get_ticks_msec() - t0 < 6000:
		g._hiiri.x = -0.03
		await get_tree().process_frame
	await _snap("kirea")
	await _odota(_vapaa, 3.0)
	_ok(g.virheet == 1 and g.vaihe == 2, "liian kireä: moka")
	# Keskeytys ja jatko samasta vaiheesta.
	await _tee("hihna", 0)
	await _odota(func() -> bool: return g._teko.get("osa", "") == "tyo", 3.0)
	g._quit()
	_ok(_loppunut and not g.valmis and _valmiit == [0, 1], "keskeytys kesken työn: valmiit vaiheet %s" % [_valmiit])
	await _frames(4)
	_tee_peli(2)
	await _frames(30)
	await _snap("jatko")
	_ok(g.vaihe == 2 and g._asema == 2 and g.d.johdot.all(func(j: Node3D) -> bool: return j.sylinteri > 0), "jatko hihnavaiheesta: johdot kiinni")
	await _botilla(func() -> bool: return g._loppu_t > 3.0, 30.0)
	_ok(g.valmis, "korjaus valmis")
	g._loppu_t = 4.1
	g._action()
	_ok(_loppunut, "klikkaus lopettaa voittokuvan")
	print("KG huudot: ", _huudot)


# --- Amikset -----------------------------------------------------------------------------------------------------------

## Porukka auton ympärillä: läpimenot ja kuvat neljästä suunnasta, Jipen lamppukäsi läheltä.
func _porukka() -> void:
	_valo()
	_romu()
	await _frames(2)
	_tee_peli()
	await _frames(30)
	var osumia := 0
	for nimi: String in g.amikset:
		print("LG asento ", nimi)
		osumia += Asento.solids(g.amikset[nimi], self)
	print("LG asento loppu")
	_ok(osumia == 0, "amikset eivät mene minkään sisään")
	# Sormenpäät lampun kahvassa: etäisyys kahvan akselista enintään kahvan säde (14,5 mm) + sormen paksuus.
	var ch: Node3D = g.amikset["jipe"]
	var la: Transform3D = g.lampun_asento(g.LAMPPU, g.LAMPPU_SUUNTA).affine_inverse()
	for so: String in ["index", "middle", "ring", "pinky"]:
		var p: Vector3 = la * (ch.global_transform * (ch.bone_position(so + "_04_leaf_r") as Vector3))
		_ok(Vector2(p.x, p.z).length() < 0.03, "Jipen %s lampun kahvassa (%.0f mm akselista)" % [so, Vector2(p.x, p.z).length() * 1000.0])
	g._layer.visible = false
	cam = Camera3D.new()
	cam.near = 0.03
	cam.fov = 45.0
	add_child(cam)
	cam.current = true
	for k: Array in [["edesta", Vector3(0, 1.7, -6.0), Vector3(0, 0.9, -1.0)], ["vasen", Vector3(4.2, 1.6, -2.4), Vector3(0.6, 1.0, -1.0)], ["oikea", Vector3(-5.2, 1.7, -2.6), Vector3(-0.8, 0.95, -0.9)],
			["ylha", Vector3(0, 7.0, -1.2), Vector3(0, 0, -1.0)], ["lamppu", Vector3(0.35, 1.5, -1.9), Vector3(0.8, 1.2, -1.05)], ["lamppu2", Vector3(1.6, 1.75, -1.9), Vector3(0.8, 1.2, -1.05)], ["laatikko", Vector3(-1.9, 0.9, -3.4), Vector3(-1.0, 0.25, -2.2)]]:
		cam.look_at_from_position(k[1], k[2], Vector3.UP if absf((k[2] - k[1]).normalized().y) < 0.98 else Vector3.FORWARD)
		g._cam.current = false
		cam.current = true
		await _frames(2)
		await _snap("porukka_" + str(k[0]))
