extends Node3D
## Perhonsidonta (scripts/perhonsidonta_game.gd), perho (perho_malli.gd) ja pöydän tavarat (perhotarvikkeet.gd) pihavalossa ilman koko maailmaa.
## aja.sh tscn tools/testit/perho_kuvat.tscn -- --osa=malli
##   malli: pöytä, puristin, työkalut, tarvikelaatikko ja perhorasia lähikuvina.
##   hae: otteiden, työkalujen suuntien ja kyynärpään haku pelin kameralla.
##   vaiheet: koko peli kuvina vaihe vaiheelta (--sulka=0..2 --koukku=0..2 --lanka=0..2), kädet ja otteet numeroina.
##   perhot: kolme perhoa vaihe vaiheelta (pohjalanka, pyrstö, sidottu sulka, puolikas kierto, valmis) ja virheiden näyttämät perhot.

const T := preload("res://scripts/perhotarvikkeet.gd")
const Malli := preload("res://scripts/perho_malli.gd")
const Mitat := preload("res://tools/testit/kasi_mitat.gd")
const Looks := preload("res://scripts/looks.gd")
const Pose := preload("res://scripts/pose.gd")
const B := preload("res://scripts/build.gd")
const Peli := preload("res://scripts/perhonsidonta_game.gd")

var out := "user://perho"
var vikoja := 0
var cam: Camera3D
var poyta: Node3D
var osat: Dictionary


func _ok(cond: bool, t: String) -> void:
	print(("KG OK " if cond else "TESTI VIKA ") + t)
	if not cond:
		vikoja += 1


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _snap(nimi: String) -> void:
	await load("res://tools/testit/ruutu.gd").kuva(self, out.path_join("pk_%s.png" % nimi))


func _arg(nimi: String, oletus: String) -> String:
	for a in OS.get_cmdline_user_args():
		if a.begins_with(nimi + "="):
			return a.trim_prefix(nimi + "=")
	return oletus


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		out = args[0]
	DirAccess.make_dir_recursive_absolute(out)
	_piha()
	match _arg("--osa", "malli"):
		"malli":
			await _mallit()
		"perhot":
			await _perhot()
		"hae":
			await _hae()
		"vaiheet":
			await _vaiheet()
	print("KG valmis, vikoja %d, kuvat %s" % [vikoja, out])
	get_tree().quit()


func _piha() -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	var sky := Sky.new()
	var sm := ProceduralSkyMaterial.new()
	sm.sky_top_color = Color(0.35, 0.55, 0.85)
	sm.sky_horizon_color = Color(0.75, 0.82, 0.88)
	sm.ground_horizon_color = Color(0.3, 0.4, 0.42)
	sm.ground_bottom_color = Color(0.16, 0.22, 0.2)
	sky.sky_material = sm
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	var l := DirectionalLight3D.new()
	l.rotation_degrees = Vector3(-42, 35, 0)
	l.light_energy = 1.1
	l.light_color = Color(1.0, 0.94, 0.84)
	l.shadow_enabled = true
	l.directional_shadow_max_distance = 6.0
	add_child(l)
	B.mesh(self, B.boxm(Vector3(12, 0.1, 6)), Vector3(0, -0.05, 1.0), Color(0.3, 0.4, 0.2))
	B.mesh(self, B.boxm(Vector3(60, 0.1, 40)), Vector3(0, -0.45, -22.0), Color(0.16, 0.24, 0.27))
	poyta = Node3D.new()
	poyta.position.y = 0.735
	add_child(poyta)
	var levy := preload("res://scripts/kalusteet.gd").puu(Color(0.78, 0.62, 0.42), 0)
	B.mesh(poyta, B.boxm(Vector3(0.9, 0.03, 0.6)), Vector3(0, -0.015, 0), Color.WHITE).material_override = levy
	B.mesh(poyta, B.boxm(Vector3(0.92, 0.04, 0.62)), Vector3(0, -0.04, 0), Color(0.55, 0.45, 0.3))
	osat = T.poyta(poyta)
	cam = Camera3D.new()
	cam.near = 0.01
	add_child(cam)
	cam.current = true


func _kuva(nimi: String, silma: Vector3, kohde: Vector3, fov: float) -> void:
	cam.fov = fov
	cam.look_at_from_position(poyta.to_global(silma), poyta.to_global(kohde))
	await _frames(3)
	await _snap(nimi)


func _mallit() -> void:
	var t := 0
	var osuus := {}
	for mi: Node in poyta.find_children("*", "GeometryInstance3D", true, false):
		var m: Mesh = (mi as MeshInstance3D).mesh if mi is MeshInstance3D else ((mi as MultiMeshInstance3D).multimesh.mesh if mi is MultiMeshInstance3D else null)
		if m == null:
			continue
		var n := 0
		for i in m.get_surface_count():
			var ix: Variant = m.surface_get_arrays(i)[Mesh.ARRAY_INDEX]
			n += (ix.size() if ix != null else m.surface_get_arrays(i)[Mesh.ARRAY_VERTEX].size()) / 3
		n *= (mi as MultiMeshInstance3D).multimesh.instance_count if mi is MultiMeshInstance3D else 1
		t += n
		var ylin: Node = mi
		while ylin.get_parent() != poyta:
			ylin = ylin.get_parent()
		osuus[ylin.name] = int(osuus.get(ylin.name, 0)) + n
	print("KG kolmioita %d, piirtokutsuja %d" % [t, poyta.find_children("*", "GeometryInstance3D", true, false).size()])
	print("KG osuudet ", osuus)
	var p := Malli.new()
	poyta.add_child(p)
	p.alusta("nymfi", "oliivi", "nymfi")
	p.transform = T.koukun_paikka("nymfi")
	await _kuva("poyta", Vector3(0.1, 0.62, 0.85), Vector3(0, 0.02, 0.0), 46.0)
	await _kuva("puristin", Vector3(0.16, 0.24, 0.62), Vector3(0.01, 0.1, 0.28), 30.0)
	await _kuva("puristin_takaa", Vector3(-0.3, 0.3, 0.1), Vector3(0.01, 0.12, 0.28), 30.0)
	await _kuva("leuat", T.leuka() + Vector3(-0.02, 0.05, 0.16), T.leuka() + Vector3(0, 0, 0), 24.0)
	await _kuva("laatikko", Vector3(0.0, 0.42, 0.22), T.LAATIKKO + Vector3(0, 0.0, 0.0), 34.0)
	await _kuva("koukut", Vector3(0.0, 0.2, 0.16), T.LAATIKKO + Vector3(0, 0.01, 0.06), 40.0)
	await _kuva("sulat", Vector3(0.0, 0.22, 0.05), T.LAATIKKO + Vector3(0, 0.01, -0.05), 48.0)
	await _kuva("tyokalut", Vector3(0.3, 0.2, 0.26), Vector3(0.295, 0.0, 0.09), 46.0)
	await _kuva("rasia", Vector3(-0.27, 0.2, 0.32), Vector3(-0.32, 0.02, 0.08), 42.0)
	await _kuva("tausta", Vector3(-0.1, 0.3, 0.1), Vector3(-0.3, 0.1, -0.21), 50.0)


## Perho puristimessa läheltä kuten pelissä.
func _lahi(nimi: String, p: Node3D, et := 0.2, fov := 22.0) -> void:
	var c: Vector3 = p.transform * Vector3(float(p.k.len) * 0.45, -0.002, 0)
	await _kuva(nimi, c + Vector3(-0.01, 0.055, et), c, fov)


func _perhot() -> void:
	for id: String in Malli.KOUKUT:
		var p := Malli.new()
		poyta.add_child(p)
		p.alusta(id, {"kuiva": "punainen", "nymfi": "oliivi", "streameri": "musta"}[id], id)
		p.transform = T.koukun_paikka(id)
		var fov := 18.0 if id != "streameri" else 24.0
		await _lahi(id + "_0", p, 0.2, fov)
		p.pohjalanka()
		await _lahi(id + "_1", p, 0.2, fov)
		p.pyrsto()
		p.sido(Malli.sidontakohta(id, id))
		await _lahi(id + "_2", p, 0.2, fov)
		p.kierra(0.5)
		await _lahi(id + "_3", p, 0.2, fov)
		p.kierra(1.0)
		p.hopea(1.0)
		p.paa(1.0)
		p.lakkaa("paa", 1.0)
		await _lahi(id + "_4", p, 0.2, fov)
		poyta.remove_child(p)
		p.free()
		# Huono perho: löysiä kierroksia, sulka sivussa, kuidut poikki tai harottaen ja lakka väärässä paikassa.
		var h := Malli.valmis({"type": id, "hook": "nymfi" if id != "nymfi" else "kuiva", "thread": "punainen", "loysat": 4, "siirto": 0.003, "kierto": "rikki" if id != "nymfi" else "loysa",
			"lakka": "silma" if id != "streameri" else "sulka"})
		poyta.add_child(h)
		h.transform = T.koukun_paikka(h.koukku)
		await _lahi(id + "_huono", h, 0.2, fov)
		poyta.remove_child(h)
		h.free()


# --- Peli ---------------------------------------------------------------------------------------------------------------------

var g: Node3D
var loppu := false


func _peli() -> void:
	g = Peli.new()
	g.osat = osat
	g.bot = true
	g.testi_alas = 0
	poyta.add_child(g)
	g.select(0, int(_arg("--koukku", _arg("--sulka", "1"))))
	g.select(1, int(_arg("--lanka", "2")))
	g.select(2, int(_arg("--sulka", "1")))
	g.finished.connect(func() -> void: loppu = true)


func _virhe(lr: String, o: Dictionary, tf: Transform3D) -> float:
	var h: Node3D = g._omat.hahmo
	var x: Transform3D = h.transform.affine_inverse() * tf * (o.kasi as Transform3D)
	var sk: Skeleton3D = h.skeleton
	var nyt: Basis = (h.model.transform * sk.transform * sk.get_bone_global_pose(sk.find_bone("hand" + lr))).basis.orthonormalized()
	return g._omat.virhe(lr, [o, tf]) * 25.0 + nyt.get_rotation_quaternion().angle_to(x.basis.orthonormalized().get_rotation_quaternion()) + 0.01 * float(h.nivel_korjaukset)


func _nojaus(lr: String) -> float:
	var h: Node3D = g._omat.hahmo
	return (h.transform * (g._omat._olat[lr] as Vector3)).distance_to(g._omat.olka(lr, g.eye, g.kumarrus))


func _asetu(kulma: String) -> void:
	var r: Array = g._rajaukset()[kulma]
	g._silma = r[0]
	g._katsekohde = r[1]
	g._fov = r[2]
	g.eye = r[0]
	g._omat.siirto = Peli.HARTIAT
	var a: Vector2 = g._aim_to(r[1])
	g._yaw = PI + wrapf(a.x - PI, -PI, PI)
	g._pitch = a.y


static func _janasta(p: Vector3, a: Vector3, b: Vector3) -> float:
	var u := clampf((p - a).dot(b - a) / (b - a).length_squared(), 0.0, 1.0)
	return p.distance_to(a.lerp(b, u))


## [läpimeno puristimeen (m), osuus varresta, jonka käsi peittää kameralta, varren ja käden pienin väli (m)]
func _pinnat(lr: String, ilman := []) -> Array:
	var luut := ["hand" + lr, "lowerarm" + lr]
	for so: String in ["thumb", "index", "middle", "ring", "pinky"]:
		for q in ["01", "02", "03"]:
			if not so + q in ilman:
				luut.append("%s_%s%s" % [so, q, lr])
	var d := T.hylsyn_suunta()
	var ka: Vector3 = T.NIVEL - d * 0.065
	var a: Vector3 = g._koukku * Vector3(0, 0, 0)
	var b: Vector3 = g._koukku * Vector3(g._varsi(), 0, 0)
	var sa: Vector2 = g._cam.unproject_position(g.to_global(a))
	var sb: Vector2 = g._cam.unproject_position(g.to_global(b))
	var et: float = g._cam.global_position.distance_to(g.to_global(a))
	var lapi := 0.0
	var vali := INF
	var peitto := {}
	for p: Vector3 in Pose.limb_points(g._omat.hahmo, g, luut):
		lapi = maxf(lapi, 0.0075 - _janasta(p, ka, T.leuka() - d * 0.02))
		lapi = maxf(lapi, 0.0050 - _janasta(p, T.TOLPPA, T.NIVEL))
		lapi = maxf(lapi, 0.0125 - _janasta(p, T.TOLPPA, T.TOLPPA + Vector3(0, 0.04, 0)))
		vali = minf(vali, _janasta(p, a, b))
		lapi = maxf(lapi, (0.036 if absf(p.x) < 0.17 and absf(p.z - T.LAATIKKO.z) < 0.1 and p.z > T.LAATIKKO.z + 0.08 else 0.002) - p.y)
		var m: Vector3 = g.to_global(p)
		if g._cam.is_position_behind(m) or g._cam.global_position.distance_to(m) > et + 0.03:
			continue
		var q: Vector2 = g._cam.unproject_position(m)
		var u := (q - sa).dot(sb - sa) / (sb - sa).length_squared()
		if u > -0.1 and u < 1.15 and q.distance_to(sa.lerp(sb, u)) < 48.0:
			peitto[int(clampf(u, 0.0, 1.0) * 10.0)] = true
	return [lapi, peitto.size() / 11.0, vali]


func _kohteet(malli: String) -> Array:
	var l := []
	match malli:
		"pidin":
			for a: float in [0.0, PI / 2.0, PI, -PI / 2.0]:
				g._ang = a
				g._lanka_x = g._varsi() * (0.9 if a != PI else 0.1)
				l.append(g._pitimen_tf())
		"pihdit":
			g._perho.sidottu = g._varsi() * g._merkki()
			for q: Array in [[0.0, 0.0], [0.1, PI / 2.0], [0.0, PI], [0.0, -PI / 2.0], [1.0, 0.0], [1.0, PI]]:
				g._u = q[0]
				g._ang = q[1]
				l.append(g._pihtien_tf())
		"sakset":
			l.append(g._saksien_tf())
		"neula":
			for x: float in [0.55, 1.1]:
				g._neula_x = x
				l.append(g._neulan_tf())
		"koukku":
			l.append(g._koukun_ote_tf())
		"poiminta":
			for i: int in [0, 2, 1]:
				g._sel[0] = i
				l.append(g._poiminnan_tf())
		"nuppi":
			for k: float in [-1.0, 1.0]:
				g._nuppi_kulma = k
				l.append(g._nuppiote()[2])
		"sulka":
			for x: float in [0.12, 1.02]:
				g._feather_x = x
				l.append(g._sulan_tf())
			l.append(g._pyrston_tf())
	return l


func _hae() -> void:
	_peli()
	await _frames(3)
	g.set_process(false)
	g._aloita_sidonta()
	g._perho.alusta(g._hook(), g._thread(), g._feather())
	var h: Node3D = g._omat.hahmo
	var sk: Skeleton3D = h.skeleton
	var mallit: Array = Peli.OTTEET.keys() if _arg("--malli", "") == "" else _arg("--malli", "").split(",")
	for malli: String in mallit:
		var lr := "_l" if malli in ["nuppi", "sulka"] else "_r"
		_asetu("valinta" if malli == "poiminta" else "kierto" if malli == "pihdit" else "lakka" if malli == "neula" else "sido")
		g._update_camera(0.0)
		var sormet: Vector3 = sk.get_bone_rest(sk.find_bone("middle_01" + lr)).origin.normalized()
		var suunnat: Array = [Peli.SUUNTA.get(malli, [0.0, 0.0])]
		if malli == "pihdit":
			suunnat = []
			for n: float in [-0.4, -0.1, 0.2, 0.5, 0.8]:
				for k: float in [-0.6, -0.2, 0.2, 0.6, 1.0]:
					suunnat.append([n, k])
		elif malli == "poiminta":
			g._omat.siirto = Peli.HARTIAT_LAATIKKO
			suunnat = []
			for n: float in [-1.3, -0.9, -0.5, 0.0, 0.5]:
				for k in 8:
					suunnat.append([n, k * TAU / 8.0])
		elif malli in ["pidin", "koukku", "sakset"]:
			suunnat = []
			for n: float in [-0.2, 0.15, 0.5, 0.85]:
				for k: float in [-0.5, 0.0, 0.5]:
					suunnat.append([n, k])
		elif malli == "neula":
			suunnat = [[-0.5, 0.0], [-0.9, 0.0], [-0.5, -0.4], [-0.9, -0.4], [-0.5, 0.4], [-0.9, 0.4], [-1.2, 0.0]]
		elif malli == "sulka":
			suunnat = []
			for n: float in [0.2, 0.5, 0.8]:
				for k: float in [-0.9, -0.5, -0.1, 0.3, 0.7]:
					suunnat.append([n, k])
		var karsi := []
		var omat: Array = range(0, 24, 2) if malli not in ["pihdit", "sakset"] else [6, 18]
		for kall: float in ([0.0, 0.6, 1.2] if malli != "pihdit" else [-0.4, 0.0, 0.4, 0.8, 1.2, 1.6]):
			for kaanto in 2:
				var p0: Dictionary = g.tee_ote(malli, 0.0, kaanto, kall, Vector3.ZERO, lr, 0.0)
				var at: Vector3 = Peli.OTTEET[malli][1]
				for i in 24:
					var k1: Transform3D = Transform3D(Basis(Vector3.RIGHT, i * TAU / 24.0), at) * Transform3D(Basis(), -at) * (p0.kasi as Transform3D)
					for o: int in omat:
						var k2: Transform3D = Transform3D(Basis(Vector3.UP, o * TAU / 24.0), Vector3(0, at.y, 0)) * Transform3D(Basis(), -Vector3(0, at.y, 0)) * k1
						for su: Array in suunnat:
							if g.suunta.has(malli):
								g.suunta[malli] = su
							var tf: Transform3D = _kohteet(malli)[0]
							var x: Transform3D = tf * k2
							for ky: Vector3 in [Vector3(0.6, -0.8, 0.2), Vector3(1, 0.1, 0.1), Vector3(0.9, -0.4, 0.2), Vector3(0.3, -1, 0.1), Vector3(0.7, -0.4, 0.6)]:
								if karsi.is_empty():
									g._omat.paivita(g.kumarrus, {lr: [p0, tf]})
								var kp: Vector3 = g._omat._kyynarpaa(lr, x.origin, ky)
								var kulma := (x.basis * sormet).angle_to(x.origin - kp)
								if kulma < 0.95:
									karsi.append([kulma, kall, kaanto, i, o, su, ky, k2, p0])
								elif karsi.is_empty():
									karsi.append([9.0, kall, kaanto, i, o, su, ky, k2, p0])
		karsi.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
		var l := []
		var n := 0
		for q: Array in karsi:
			n += 1
			if n > 4000:
				break
			if g.suunta.has(malli):
				g.suunta[malli] = q[5]
			var ote := {"rots": q[8].rots, "kasi": q[7], "kyynar": q[6]}
			var pahin := 0.0
			for tf: Transform3D in _kohteet(malli):
				g._omat.paivita(g.kumarrus, {lr: [ote, tf]})
				h.refresh_pose()
				pahin = maxf(pahin, _virhe(lr, ote, tf) + _nojaus(lr) * 3.0)
				if pahin > 0.6:
					break
			if pahin <= 0.6:
				l.append([pahin + 0.2 * float(q[0]), q, ote])
		l.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
		var hyvat := []
		for q: Array in l.slice(0, 40) + l.slice(40, 1200).filter(func(_q: Array) -> bool: return randf() < 0.12):
			if g.suunta.has(malli):
				g.suunta[malli] = q[1][5]
			var s := [0.0, 0.0, INF]
			for tf: Transform3D in _kohteet(malli):
				g._omat.paivita(g.kumarrus, {lr: [q[2], tf]})
				h.refresh_pose()
				var p := _pinnat(lr, ["index03", "thumb03"] if malli in ["koukku", "poiminta", "sulka", "nuppi"] else [])
				s = [maxf(s[0], p[0]), maxf(s[1], p[1]), minf(s[2], p[2])]
			hyvat.append([q[0] + s[0] * 60.0 + s[1] * 2.5 + maxf(0.0, 0.004 - s[2]) * 60.0, q[0], s[0] * 1000.0, s[1], s[2] * 1000.0, q[1].slice(1, 7), q[2]])
		hyvat.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
		print("KG ote %s: %d karsittua, %d kelvollista" % [malli, karsi.size(), l.size()])
		for q: Array in hyvat.slice(0, 5):
			print("KG   hinta %.2f asento %.2f läpi %.1f mm peitto %.2f väli %.1f mm [kall, kääntö, kierto, oma, suunta, kyynär] %s" % q.slice(0, 6))
		for j in mini(2, hyvat.size()):
			var q: Array = hyvat[j]
			if g.suunta.has(malli):
				g.suunta[malli] = q[5][4]
			var ko := _kohteet(malli)
			for m in mini(2, ko.size()):
				g._omat.paivita(g.kumarrus, {lr: [q[6], ko[m * (ko.size() / 2)]]})
				if osat.has(malli) and malli != "nuppi":
					(osat[malli] as Node3D).transform = ko[m * (ko.size() / 2)]
				g._update_camera(0.0)
				await _snap("hae_%s_%d%d" % [malli, j, m])
		if osat.has(malli) and malli != "nuppi":
			(osat[malli] as Node3D).transform = T.lepo(malli)


var _edel := {}  # sama edellisessä ruudussa: luuranko on ruudun jäljessä kohteesta, joten virhe lasketaan kahden ruudun pienemmästä
var pahin := {}  # vaihe + ote -> [virhe (mm), rajattuja niveliä, nojaus (mm)]


## Yksi ruutu: mittaa kädet, kun ne ovat perillä.
func _ruutu() -> void:
	await get_tree().process_frame
	if not is_instance_valid(g) or loppu:
		return
	for lr: String in ["_r", "_l"]:
		var ko: Array = g._kaden_kohde() if lr == "_r" else g._vasemman_kohde()
		if ko.is_empty() or g._liuku[lr].avain != ko[0] or g._liuku[lr].t < ko[3] or not g._omat._tyokalut.has(lr):
			continue
		var avain := "%s %s%s" % [g._vaihe, ko[1], lr]
		var q: Array = pahin.get(avain, [0.0, 0, 0.0])
		var nyt: float = g._omat.virhe(lr, g._omat._tyokalut[lr]) * 1000.0
		var v := minf(nyt, _edel.get(avain, 0.0))
		_edel[avain] = nyt
		pahin[avain] = [maxf(q[0], v), maxi(q[1], g._omat.hahmo.nivel_korjaukset), maxf(q[2], _nojaus(lr) * 1000.0)]


func _kunnes(ehto: Callable, raja := 900) -> bool:
	for i in raja:
		if loppu or ehto.call():
			return true
		await _ruutu()
	print("TESTI VIKA vaihe %s jäi jumiin (aika %.1f)" % [g._vaihe, g._vt])
	vikoja += 1
	return false


func _hetki(vaihe: String, t: float, nimi: String) -> void:
	await _kunnes(func() -> bool: return g._vaihe == vaihe and g._vt >= t)
	await _snap(nimi)


## Koko peli kuvina. --huono=1: löysiä kierroksia, sulka sivuun, kireys yli ja lakka silmään.
func _vaiheet() -> void:
	var huono := _arg("--huono", "0") == "1"
	_peli()
	var n := "%s%s_" % [Malli.SULAT.keys()[int(_arg("--sulka", "1"))], "_huono" if huono else ""]
	await _hetki("istuu", 0.8, n + "01_istuu")
	await _hetki("valinta", 1.4, n + "02_valinta")
	g.press()
	await _hetki("kiinnitys", 0.45, n + "03_koukku")
	await _hetki("kiinnitys", 1.12, n + "04_leukoihin")
	await _hetki("kiinnitys", 1.7, n + "05_mutteri")
	await _hetki("pohja", 0.4, n + "06_pohja")
	for i in Peli.WRAPS:
		var ohi := huono and i < 2
		await _kunnes(func() -> bool: return g._nopea < 0.0 and (absf(g._ang) > 0.9 if ohi else absf(g._ang) < 0.12))
		if i == 1:
			await _snap(n + "07_ylhaalla")
		g.press()
		if i == 1:
			await _kunnes(func() -> bool: return g._nopea > 0.35)
			await _snap(n + "08_kierros")
	await _hetki("pyrsto", 1.1, n + "09_pyrsto")
	await _hetki("sulka", 0.7, n + "10_sulka")
	await _kunnes(func() -> bool: return absf(g._feather_x - g._merkki() + (0.2 if huono else 0.0)) < 0.02)
	g.press()
	await _hetki("sulka", 0.3, n + "11_sidotaan")
	await _hetki("haku", 1.0, n + "12_pihdit")
	var kuvat := [0.1, 0.35, 0.6, 0.9]
	await _kunnes(func() -> bool: return g._vaihe == "kierto")
	while g._vaihe == "kierto" and not loppu:
		g.set_hold(g._tension < (1.2 if huono and g._u < 0.4 else 0.66))
		if not kuvat.is_empty() and g._u >= kuvat[0]:
			await _snap(n + "13_kierto_%d" % int(kuvat.pop_front() * 100))
		await _ruutu()
	g.set_hold(false)
	await _hetki("solmu", 1.2, n + "14_eteen")
	await _hetki("solmu", 2.4, n + "15_paa")
	await _kunnes(func() -> bool: return g._solmu_valmis())
	await _snap(n + "16_sakset")
	g.press()
	await _hetki("lakka", 1.1, n + "17_neula")
	await _kunnes(func() -> bool: return absf(g._neula_x - g._paan_osuus() - (0.12 if huono else 0.0)) < 0.02)
	g.press()
	await _kunnes(func() -> bool: return g._lakka_t > 0.7)
	await _snap(n + "18_lakka")
	await _hetki("valmis", 1.9, n + "19_valmis")
	print("KG perho ", g.fly)
	if huono:
		_ok(float(g.fly.quality) <= 0.45, "huono sidonta: laatu %.2f" % g.fly.quality)
	else:
		_ok(float(g.fly.quality) >= 0.95, "huolellinen sidonta: laatu %.2f" % g.fly.quality)
	for k: String in pahin:
		print("KG käsi %s: virhe %.1f mm, niveliä rajattu %d, nojaus %.0f mm" % [k, pahin[k][0], pahin[k][1], pahin[k][2]])
		_ok(pahin[k][0] < (20.0 if k.contains("poiminta") else 6.0), "käsi pysyy otteessa: " + k)  # työkalu seuraa kättä, virhe on matka tavoitteesta
	var peli := g
	peli.press()
	await _frames(3)
	_ok(loppu and peli.ok if is_instance_valid(peli) else loppu, "peli päättyy")
	for q: String in ["pidin", "pihdit", "sakset", "neula"]:
		_ok((osat[q] as Node3D).transform.is_equal_approx(T.lepo(q)), "%s palaa huovalle" % q)
