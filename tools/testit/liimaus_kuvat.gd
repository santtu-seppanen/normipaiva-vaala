extends Node3D
## Filmin liimaus (scripts/kino_liimaus_game.gd), puristin ja filmi (filmipuristin.gd) oikeassa salissa (kino_kalevala_interior.gd) ilman koko
## maailmaa.
## aja.sh tscn tools/testit/liimaus_kuvat.tscn -- --osa=malli
##   malli: kärry, puristin eri asennoissa, filmi, teippi ja työvalo lähikuvina.
##   hae: otteiden haku (kierto, kääntö, kyynärpää, sormen kulmat) nivelrajoissa ja puristimen pintaa vasten; --ote=kahva rajaa.
##   vaiheet: koko peli kuvina (--huono=1: virheet), kädet ja otteet numeroina.
##   pieleen: yli viisi hukkaa.
##   hartiat: hartioiden paikka kahvaotteelle.

const F := preload("res://scripts/filmipuristin.gd")
const Kino := preload("res://scripts/kino_kalevala_interior.gd")
const B := preload("res://scripts/build.gd")
const Peli := preload("res://scripts/kino_liimaus_game.gd")
const Ajo := preload("res://tools/testit/liimaus_ajo.gd")
const Mitat := preload("res://tools/testit/kasi_mitat.gd")
const Pose := preload("res://scripts/pose.gd")

var out := "user://liimaus"
var vikoja := 0
var cam: Camera3D
var kino: Node3D
var pur: Node3D


func _ok(cond: bool, t: String) -> void:
	print(("KG OK " if cond else "TESTI VIKA ") + t)
	if not cond:
		vikoja += 1


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _snap(nimi: String) -> void:
	await load("res://tools/testit/ruutu.gd").kuva(self, out.path_join("lk_%s.png" % nimi))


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
	_sali()
	match _arg("--osa", "malli"):
		"malli":
			await _mallit()
		"hae":
			await _hae()
		"hartiat":
			await _hartiat()
		"vaiheet":
			await _vaiheet()
		"pieleen":
			await _pieleen()
	print("KG valmis, vikoja %d, kuvat %s" % [vikoja, out])
	get_tree().quit()


## Sali kuten pelissä: taivaan hajavalo ja matala aurinko (main.gd _env iltaisin).
func _sali() -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.1, 0.12, 0.18)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.62, 0.66, 0.78)
	env.ambient_light_energy = 0.45
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	var l := DirectionalLight3D.new()
	l.rotation_degrees = Vector3(-42, 35, 0)
	l.light_energy = 0.5
	l.shadow_enabled = true
	l.directional_shadow_max_distance = 20.0
	add_child(l)
	kino = Kino.new()
	kino.position = Vector3(-1200, 0, 2000)
	add_child(kino)
	kino.ensure_built()
	cam = Camera3D.new()
	cam.near = 0.01
	add_child(cam)
	cam.current = true


## Kuva puristimen kehyksessä.
func _kuva(nimi: String, silma: Vector3, kohde: Vector3, fov: float) -> void:
	cam.fov = fov
	cam.current = true
	cam.look_at_from_position(pur.to_global(silma), pur.to_global(kohde))
	await _frames(3)
	await _snap(nimi)


func _mallit() -> void:
	pur = kino.liimaus.puristin
	F.katko(kino.liimaus, true)
	var t := 0
	for mi: Node in pur.find_children("*", "MeshInstance3D", true, false):
		var m: Mesh = (mi as MeshInstance3D).mesh
		for i in m.get_surface_count():
			var ix: Variant = m.surface_get_arrays(i)[Mesh.ARRAY_INDEX]
			t += (ix.size() if ix != null else m.surface_get_arrays(i)[Mesh.ARRAY_VERTEX].size()) / 3
	print("KG puristin: kolmioita %d, piirtokutsuja %d" % [t, pur.find_children("*", "MeshInstance3D", true, false).size()])
	cam.fov = 50.0
	cam.look_at_from_position(kino.to_global(Vector3(1.1, 1.75, 4.6)), kino.to_global(Vector3(0.1, 1.0, 3.4)))
	await _frames(3)
	await _snap("karry")
	await _kuva("edesta", Vector3(0.10, 0.20, 0.36), Vector3(0, 0.0, 0.02), 32.0)
	await _kuva("ylhaalta", Vector3(0.0, 0.42, 0.05), Vector3(0, 0.0, 0.03), 30.0)
	await _kuva("takaa", Vector3(-0.22, 0.20, -0.24), Vector3(0, 0.01, 0.02), 32.0)
	await _kuva("reitti", Vector3(0.75, 0.75, 1.0), Vector3(0.0, -0.05, -0.05), 48.0)
	await _kuva("reitti_vasen", Vector3(-0.25, 0.85, 0.75), Vector3(-0.1, 0.2, -0.1), 50.0)
	var va: ShaderMaterial = kino.liimaus.vasen.material_override
	var oa: ShaderMaterial = kino.liimaus.oikea.material_override
	va.set_shader_parameter("siirto", 3.0 * F.JAKO)
	va.set_shader_parameter("nosto", 0.0)
	var s := Vector3(0.0, 0.205, 0.155)
	await _kuva("filmi_vasen", s, Vector3(0, 0, 0.003), 15.5)
	va.set_shader_parameter("leikattu", 1.0)
	va.set_shader_parameter("leikkaus", -3.0)
	oa.set_shader_parameter("siirto", -0.5 * F.JAKO)
	await _kuva("filmi_oikea", s, Vector3(0, 0, 0.003), 15.5)
	await _kuva("filmi_lahi", Vector3(0.0, 0.07, 0.05), Vector3(0, 0, 0.0), 26.0)
	oa.set_shader_parameter("siirto", -3.0 * F.JAKO)
	oa.set_shader_parameter("nosto", 0.0)
	oa.set_shader_parameter("leikattu", 1.0)
	oa.set_shader_parameter("leikkaus", 3.0)
	var tp := F.teippipala()
	tp.position.y = 0.0003
	(tp.material_override as ShaderMaterial).set_shader_parameter("reiat", 1.0)
	pur.add_child(tp)
	await _kuva("sauma", Vector3(0.0, 0.07, 0.05), Vector3(0, 0, 0.0), 26.0)
	(tp.material_override as ShaderMaterial).set_shader_parameter("kuplat", 0.75)
	tp.position.x = 0.003
	await _kuva("sauma_kupla", Vector3(0.0, 0.07, 0.05), Vector3(0, 0, 0.0), 26.0)
	(pur.get_meta("kahva") as Node3D).rotation.x = -0.35
	await _kuva("kahva_puolessa", Vector3(0.16, 0.12, 0.26), Vector3(0, 0.02, 0.02), 34.0)
	(pur.get_meta("kahva") as Node3D).rotation.x = 0.0
	await _kuva("kahva_alhaalla", Vector3(0.16, 0.12, 0.26), Vector3(0, 0.02, 0.02), 34.0)
	await _kuva("kahva_sivulta", Vector3(0.36, 0.03, 0.04), Vector3(0, 0.01, 0.04), 30.0)


# --- Peli ----------------------------------------------------------------------------------------------------------------------

var g: Node3D
var ajo: RefCounted
var pahin := {}  # vaihe + ote -> [virhe (mm), rajattuja niveliä]
var _edel := {}
var kohta := {}  # vaihe + ote -> missä ja milloin syvin
var otekohta := {}
var projektoriin := {}  # vaihe + ote -> syvyys projektorin sisällä (m)
var varsi := {}  # käden osa -> [pienin etäisyys kahvan varteen (m), kahvan asento]


func _peli() -> void:
	kino._set_screen(2.0)
	kino.show_phase = "katkennut"
	kino.walker.visible = false
	kino._kerholainen_paikalle(true)
	pur = kino.liimaus.puristin
	g = Peli.new()
	g.osat = kino.liimaus
	g.isanta = {"nimi": "Kerholainen", "solmu": kino.clubber}
	g.drunk = float(_arg("--humala", "0"))
	for h: Node3D in kino.audience.slice(5, 7):
		g.huutelijat.append({"nimi": "Katsoja", "paikka": h.global_position + Vector3(0, 1.2, 0), "mista": "katsomosta"})
	pur.get_parent().add_child(g)
	ajo = Ajo.new(g)


func _virhe(lr: String, o: Dictionary, tf: Transform3D) -> float:
	var h: Node3D = g._omat.hahmo
	var x: Transform3D = h.transform.affine_inverse() * tf * (o.kasi as Transform3D)
	var sk: Skeleton3D = h.skeleton
	var nyt: Basis = (h.model.transform * sk.transform * sk.get_bone_global_pose(sk.find_bone("hand" + lr))).basis.orthonormalized()
	return g._omat.virhe(lr, [o, tf]) * 25.0 + nyt.get_rotation_quaternion().angle_to(x.basis.orthonormalized().get_rotation_quaternion()) + 0.01 * float(h.nivel_korjaukset)


func _asetu(kulma: String) -> void:
	var r: Array = g._rajaukset()[kulma]
	g._silma = r[0]
	g._katsekohde = r[1]
	g._fov = r[2]
	g.eye = r[0]
	var si := _arg("--siirto", "").split_floats(",")
	g._omat.siirto = Vector3(si[0], si[1], si[2]) if si.size() == 3 else g.SIIRTO[kulma]
	var a: Vector2 = g._aim_to(r[1])
	g._yaw = PI + wrapf(a.x - PI, -PI, PI)
	g._pitch = a.y


## Puristimen pinta karkeasti: [syvyys sisällä (m), osuus liitoksen seudusta, jonka käsi peittää]. ilman = sormet, jotka saavat koskea.
func _pinnat(lr: String, ilman := []) -> Array:
	var luut := ["hand" + lr, "lowerarm" + lr, "upperarm" + lr]
	for so: String in ["thumb", "index", "middle", "ring", "pinky"]:
		for q in ["01", "02", "03"]:
			if not so + q in ilman:
				luut.append("%s_%s%s" % [so, q, lr])
	var lapi := 0.0
	var peitto := {}
	var a: Vector2 = g._cam.unproject_position(g.to_global(Vector3(-0.022, 0, 0)))
	var b: Vector2 = g._cam.unproject_position(g.to_global(Vector3(0.004, 0, 0)))
	for p: Vector3 in Pose.limb_points(g._omat.hahmo, g, luut):
		var kansi := -1.0
		if absf(p.x) < F.RUNKO.x + 0.004 and p.z > F.RUNKO.y and p.z < 0.030:
			kansi = 0.0016
		elif absf(p.x) < 0.024 and p.z >= 0.030 and p.z < 0.118:
			kansi = -0.010 if absf(p.z - F.RULLA.z) > F.RULLA_R else F.RULLA.y + sqrt(F.RULLA_R * F.RULLA_R - pow(p.z - F.RULLA.z, 2.0))
		elif p.y < -F.KORKEUS and p.z < 0.135 and p.x < 0.1:  # kärryn kansi; sen edessä kyynärpää saa roikkua
			kansi = -F.KORKEUS
		if kansi > -1.0 and p.y > -F.KORKEUS - 0.02:
			lapi = maxf(lapi, minf(kansi - p.y, 0.02))
		lapi = maxf(lapi, _projektoriin(p))
		var q: Vector2 = g._cam.unproject_position(g.to_global(p))
		var u := (q - a).dot(b - a) / (b - a).length_squared()
		if u > -0.05 and u < 1.05 and q.distance_to(a.lerp(b, u)) < 70.0:
			peitto[int(clampf(u, 0.0, 0.99) * 10.0)] = true
	return [lapi, peitto.size() / 10.0]


## Pisteen syvyys projektorin sisällä (m, 0 = ulkona). Laatikot kuten kino_kalevala_interior.gd _build_projector (salin kehys).
const PROJEKTORI := [[Vector3(0, 0.905, 3.4), Vector3(0.3, 0.05, 0.54)], [Vector3(-0.055, 1.11, 3.4), Vector3(0.16, 0.36, 0.46)], [Vector3(0.085, 1.075, 3.52), Vector3(0.13, 0.27, 0.2)]]


func _projektoriin(p: Vector3) -> float:
	var syvyys := 0.0
	for l: Array in PROJEKTORI:
		var d := ((p + F.PAIKKA - (l[0] as Vector3)).abs() - (l[1] as Vector3) * 0.5)
		syvyys = maxf(syvyys, -maxf(d.x, maxf(d.y, d.z)))
	return syvyys


## Oteen tarkistusasennot: [[rajaus, kohde], ...].
func _asennot(malli: String, lr: String) -> Array:
	match malli:
		"kahva":
			return [["kahva", g.kahvan_tf(0.0)], ["kahva", g.kahvan_tf(0.5)], ["kahva", g.kahvan_tf(1.0)]]
		"teippi":
			var l := []
			for t: float in [0.0, 0.02, 0.040]:
				g._te = t
				l.append(["teippi", g._teipin_tf()])
			g._te = 0.0
			return l
		"filmi", "filmi_v":
			var s := 1.0 if lr == "_r" else -1.0
			var l := []
			g._vaihe = "kaanto"
			for t: Array in [[0.4, 0.004], [0.9, 0.042], [1.8, 0.042], [2.2, 0.004]]:
				g._vt = t[0]
				g._ylos = t[1]
				l.append(["kaanto", g.filmin_ote(lr, s)])
			g._vaihe = "tarkistus"
			g._ylos = 0.0
			g._tark = 1.0
			l.append(["valo", g.filmin_ote(lr, s)])
			g._tark = 0.0
			return l
	return []


func _hae() -> void:
	_peli()
	await _frames(5)
	g.set_process(false)
	var h: Node3D = g._omat.hahmo
	var vain := _arg("--ote", "kahva,teippi,filmi,filmi_v_l,sormi_filmi_l,sormi_filmi_r,sormi_painike_r,sormi_hiero_r").split(",")
	for nimi: String in vain:
		if nimi == "kahva":
			await _hae_kahva()
			continue
		if nimi.begins_with("sormi_"):
			await _hae_sormi(nimi.split("_")[1], "_" + nimi.split("_")[2])
			continue
		var lr := "_l" if nimi.ends_with("_l") else "_r"
		var malli := nimi.trim_suffix("_l")
		var l := []
		var asennot := _asennot(malli, lr)
		for kall: float in ([0.0] if malli == "kahva" else [0.0, 0.6, 1.2]):
			for kaanto in 2:
				var pohja: Dictionary = g.tee_ote(malli, 0.0, kaanto, kall, Vector3.ZERO, lr)
				var at: Vector3 = Peli.OTTEET[malli][1]
				for i in 24:
					var o := pohja.duplicate()
					if malli == "kahva":
						o = g.tee_ote(malli, i, kaanto, kall, Vector3.ZERO, lr)
					else:
						o.kasi = Transform3D(Basis(Vector3.RIGHT, i * TAU / 24.0), at) * Transform3D(Basis(), -at) * (pohja.kasi as Transform3D)
					for ky: Vector3 in [Vector3(0.6, -0.8, 0.2), Vector3(1, 0.1, 0.1), Vector3(0.9, -0.4, 0.2), Vector3(0.3, -1, 0.1), Vector3(0.6, -0.3, 0.8)]:
						o.kyynar = ky
						var virhe := 0.0
						for a: Array in asennot:
							_asetu(a[0])
							g._omat.paivita(g.kumarrus, {lr: [o, a[1]]})
							h.refresh_pose()
							virhe = maxf(virhe, _virhe(lr, o, a[1]))
							if virhe > 1.2:
								break
						if virhe < 1.2:
							l.append([virhe, kall, kaanto, i, ky, o.duplicate()])
		l.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
		var hyvat := []
		l = l.filter(func(q: Array) -> bool: return q[0] < maxf(0.15, float(l[0][0]) + 0.05))
		var askel := maxi(1, l.size() / 260)
		for j in range(0, l.size(), askel):
			var q: Array = l[j]
			var m := [0.0, 0.0]
			for a: Array in asennot:
				_asetu(a[0])
				g.super_kamera()
				g._omat.paivita(g.kumarrus, {lr: [q[5], a[1]]})
				h.refresh_pose()
				var p := _pinnat(lr, ["index03", "thumb03"])
				m = [maxf(m[0], p[0]), maxf(m[1], p[1])]
			hyvat.append([q[0] + m[0] * 60.0 + m[1] * 0.5, q[0], m[0] * 1000.0, m[1]] + q.slice(1))
		hyvat.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
		print("KG ote %s: %d kelvollista" % [nimi, l.size()])
		for q: Array in hyvat.slice(0, 5):
			print("KG   virhe %.2f läpi %.1f mm peitto %.1f kallistus %.1f kääntö %d kierto %d kyynär %s" % q.slice(1, 8))
		if not hyvat.is_empty():
			for j in asennot.size():
				_asetu(asennot[j][0])
				if malli == "kahva":
					(pur.get_meta("kahva") as Node3D).rotation.x = F.KAHVA_AUKI * (1.0 - j * 0.5)
				g._omat.paivita(g.kumarrus, {lr: [hyvat[0][8], asennot[j][1]]})
				g.super_kamera()
				await _snap("hae_%s_%d" % [nimi, j])
			(pur.get_meta("kahva") as Node3D).rotation.x = F.KAHVA_AUKI


## Etäisyys kahvan varren pintaan (m, sisällä negatiivinen); p puristimen kehyksessä, kahva osuuden u alhaalla.
func _varteen(p: Vector3, u: float) -> float:
	var q: Vector3 = Basis(Vector3.RIGHT, F.KAHVA_AUKI * (1.0 - u)).inverse() * (p - F.AKSELI)
	var r := [Vector2(0.050, 0.0165), Vector2(0.078, 0.0240), Vector2(0.108, 0.0345), Vector2(0.135, 0.0405), Vector2(0.158, 0.0410)]
	var paras := INF
	for i in 4:
		var a: Vector2 = r[i]
		var b: Vector2 = r[i + 1]
		var v := Vector2(q.z, q.y)
		var c := Geometry2D.get_closest_point_to_segment(v, a, b)
		var t := (b - a).normalized()
		var d := v - c
		var paksu := absf(d.dot(Vector2(-t.y, t.x))) - 0.0042
		var paa := absf(d.dot(t))
		var leveys := absf(q.x) - 0.0105
		paras = minf(paras, maxf(paksu, leveys) if paa < 0.00001 else maxf(maxf(paksu, paa), leveys))
	return paras


## Kahvan koukkuote: käden kulma ylhäällä, puolessa ja alhaalla, sormien koukku, nosto, hartiat ja kyynärpää.
func _hae_kahva() -> void:
	var h: Node3D = g._omat.hahmo
	var l := []
	var siirrot := []
	for x: float in [0.0, 0.06, 0.12]:
		for y: float in [0.24, 0.30, 0.36]:
			for z: float in [0.07, 0.11]:
				siirrot.append(Vector3(x, y, z))
	for si: Vector3 in siirrot:
		g.SIIRTO.kahva = si
		_asetu("kahva")
		g._omat.siirto = si
		for ky: Vector3 in [Vector3(0.6, -0.8, 0.2), Vector3(1, 0.1, 0.1), Vector3(0.9, -0.4, 0.2), Vector3(0.3, -1, 0.1)]:
			var o: Dictionary = g.tee_ote("kahva", 0.0, -1, NAN, ky)
			var parhaat := []
			for u: float in [0.0, 0.5, 1.0]:
				var p := []
				for i in 24:
					var a := (i - 12) * TAU / 24.0
					g.kahvaote = [a, a, a, 0.3, 0.012, 0.0, 0.014]
					var tf: Transform3D = g.kahvan_tf(u)
					g._omat.paivita(g.kumarrus, {"_r": [o, tf]})
					h.refresh_pose()
					p.append([_virhe("_r", o, tf), a])
				p.sort_custom(func(x: Array, y: Array) -> bool: return x[0] < y[0])
				parhaat.append(p.slice(0, 7))
			for a: Array in parhaat[0]:
				for c: Array in parhaat[2]:
					for b: Array in parhaat[1]:
						if absf(b[1] - (a[1] + c[1]) * 0.5) < 0.3 and absf(a[1] - c[1]) < 1.4:
							l.append([a[0] + b[0] + c[0], a[1], b[1], c[1], si, ky, o])
	l.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	print("KG kahva: %d kelvollista, paras virhe %.2f" % [l.size(), l[0][0]])
	var hyvat := []
	for q: Array in l.slice(0, 40):
		_asetu("kahva")
		g._omat.siirto = q[4]
		for koukku: float in [0.3, 0.5]:
			for nosto: float in [0.0, 0.006, 0.012]:
				g.kahvaote = [q[1], q[2], q[3], koukku, nosto, 0.0, 0.014]
				var hinta: float = q[0]
				var raot := []
				for u: float in [0.0, 1.0]:
					if u == 0.0 and (koukku > 0.3 or nosto > 0.0) and not hyvat.is_empty() and hyvat[-1][1] == q:
						raot.append(hyvat[-1][3][0])
					else:
						g._kahva = u
						g._omat.paivita(g.kumarrus, {"_r": [{"rots": g._sormet("kahva", q[6]), "kasi": q[6].kasi, "kyynar": q[5]}, g.kahvan_tf(u)]})
						h.refresh_pose()
						var m := INF
						for p: Vector3 in Pose.limb_points(h, g, ["hand_r", "index_01_r", "index_02_r", "index_03_r", "middle_01_r", "middle_02_r", "middle_03_r", "thumb_02_r", "thumb_03_r"]):
							m = minf(m, _varteen(p, u))
						raot.append(m)
					hinta += maxf(0.0, -float(raot[-1]) - 0.0005) * 150.0 + maxf(0.0, float(raot[-1]) - 0.001) * 60.0
				hyvat.append([hinta, q, g.kahvaote.duplicate(), raot])
	g._kahva = 0.0
	hyvat.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	for q: Array in hyvat.slice(0, 6):
		print("KG   hinta %.2f virhe %.2f kahvaote %s raot %.1f %.1f mm siirto %s kyynär %s" % [q[0], q[1][0], q[2], q[3][0] * 1000.0, q[3][1] * 1000.0, q[1][4], q[1][5]])
	# Siirto ylhäällä: käsi irti varren sisältä.
	var paras: Array = hyvat[0]
	_asetu("kahva")
	g._omat.siirto = paras[1][4]
	for dy: float in [0.0]:
		for dz: float in [0.014]:
			for u: float in [0.0, 0.5]:
				g.kahvaote = paras[2].slice(0, 5) + [dy, dz]
				g._kahva = u
				g._omat.paivita(g.kumarrus, {"_r": [{"rots": g._sormet("kahva", paras[1][6]), "kasi": paras[1][6].kasi, "kyynar": paras[1][5]}, g.kahvan_tf(u)]})
				h.refresh_pose()
				var osat_ := {}
				for luu: String in ["hand_r", "index_01_r", "index_02_r", "index_03_r", "middle_01_r", "middle_02_r", "middle_03_r", "ring_01_r", "ring_02_r", "ring_03_r", "thumb_02_r", "thumb_03_r"]:
					var m := INF
					for p: Vector3 in Pose.limb_points(h, g, [luu]):
						m = minf(m, _varteen(p, u))
					osat_[luu] = roundf(m * 10000.0) / 10.0
				print("KG   dy %.3f dz %.3f u %.1f %s" % [dy, dz, u, osat_])
	for n in 2:
		var q: Array = hyvat[n * 3]
		g.kahvaote = q[2]
		_asetu("kahva")
		g._omat.siirto = q[1][4]
		for u: float in [0.0, 0.5, 1.0]:
			g._kahva = u
			(pur.get_meta("kahva") as Node3D).rotation.x = F.KAHVA_AUKI * (1.0 - u)
			g._omat.paivita(g.kumarrus, {"_r": [{"rots": g._sormet("kahva", q[1][6]), "kasi": q[1][6].kasi, "kyynar": q[1][5]}, g.kahvan_tf(u)]})
			g.super_kamera()
			await _snap("hae_kahva%d_%d" % [n, int(u * 2.0)])
	g._kahva = 0.0
	(pur.get_meta("kahva") as Node3D).rotation.x = F.KAHVA_AUKI


## Osoittavan sormen kulmat (lasku, sivu, kierre) ja kyynärpää.
func _hae_sormi(mihin: String, lr: String) -> void:
	var h: Node3D = g._omat.hahmo
	var kohdat: Array = {"filmi": [Vector3(0.032, 0.0015, 0.001), Vector3(0.050, 0.0015, 0.001), Vector3(0.070, 0.0015, 0.001)], "painike": [F.NAPPI], "hiero": [Vector3(-0.003, 0.0005, 0.0), Vector3(0.007, 0.0005, 0.0)]}[mihin]
	var rajaus: String = "teippi" if mihin == "hiero" else "filmi"
	_asetu(rajaus)
	var l := []
	for ky: Vector3 in [Vector3(0.7, -0.6, 0.2), Vector3(0.9, -0.4, 0.2), Vector3(0.3, -1, 0.1), Vector3(1, 0.1, 0.1), Vector3(0.6, -0.3, 0.8)]:
		var o: Dictionary = g.tee_ote("osoitus", NAN, -1, NAN, ky, lr)
		for lasku: float in ([0.95, 1.1, 1.25, 1.4] if mihin == "hiero" or lr == "_l" else [0.5, 0.65, 0.8, 0.95, 1.1]):
			for sivu: float in ([0.5, 0.75, 1.0, 1.25, 1.5] if mihin == "hiero" else ([0.2, 0.4, 0.55, 0.7, 0.85] if lr == "_l" else [0.0, 0.25, 0.5, 0.75, 1.0])):
				for kierre: float in ([-1.2, -0.9, -0.6, -0.3, 0.0] if lr == "_l" else [-0.6, -0.3, 0.0, 0.3, 0.6]):
					g.sormi[mihin] = [lasku, sivu, kierre]
					var virhe := 0.0
					var m := [0.0, 0.0]
					for k: Vector3 in kohdat:
						var tf: Transform3D = g.sormi_tf(lr, k * Vector3(1.0 if lr == "_r" or mihin != "filmi" else -1.0, 1, 1), mihin)
						g._omat.paivita(g.kumarrus, {lr: [o, tf]})
						h.refresh_pose()
						virhe = maxf(virhe, _virhe(lr, o, tf))
						if virhe > 0.5:
							break
						g.super_kamera()
						var p := _pinnat(lr, ["index03"])
						m = [maxf(m[0], p[0]), maxf(m[1], p[1])]
					if virhe <= 0.5:
						l.append([virhe + m[0] * 60.0 + m[1] * 0.8, virhe, m[0] * 1000.0, m[1], [lasku, sivu, kierre], ky])
	l.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	print("KG sormi %s%s: %d kelvollista" % [mihin, lr, l.size()])
	for q: Array in l.slice(0, 5):
		print("KG   virhe %.2f läpi %.1f mm peitto %.1f [lasku, sivu, kierre] %s kyynär %s" % q.slice(1))
	if l.is_empty():
		return
	g.sormi[mihin] = l[0][4]
	var o: Dictionary = g.tee_ote("osoitus", NAN, -1, NAN, l[0][5], lr)
	var tf: Transform3D = g.sormi_tf(lr, (kohdat[0] as Vector3) * Vector3(1.0 if lr == "_r" or mihin != "filmi" else -1.0, 1, 1), mihin)
	g._omat.paivita(g.kumarrus, {lr: [o, tf]})
	h.refresh_pose()
	# Sormenpään ihon rako pintaan: alin etusormen piste.
	var alin := INF
	for p: Vector3 in Pose.limb_points(h, g, ["index_03" + lr]):
		alin = minf(alin, p.y)
	print("KG   sormenpää %.1f mm pinnasta" % ((alin - (kohdat[0] as Vector3).y) * 1000.0))
	g.super_kamera()
	await _snap("hae_sormi_%s%s" % [mihin, lr])


## Hartioiden paikan ja käden käännön haku kahvalle: nykyinen ote koko liikeradalla ja hengityksen (Idle) eri vaiheissa.
func _hartiat() -> void:
	_peli()
	await _frames(3)
	g.set_process(false)
	var h: Node3D = g._omat.hahmo
	var l := []
	for x: float in [-0.12, -0.05, 0.0, 0.06]:
		for y: float in [0.30, 0.38]:
			for z: float in [0.07, 0.12]:
				for yaw: float in [-0.3, -0.15, 0.0, 0.15, 0.3]:
					g.SIIRTO.kahva = Vector3(x, y, z)
					g.kahvakaanto = yaw
					_asetu("kahva")
					var pahin_v := 0.0
					var rajat := 0
					var rako := INF
					for i in 20:
						h.anim.advance(0.37)
						g._kahva = float(i % 5) / 4.0
						var o: Dictionary = g.tee_ote("kahva", 0.0)
						g._omat.paivita(g.kumarrus, {"_r": [{"rots": g._sormet("kahva", o), "kasi": o.kasi, "kyynar": o.kyynar}, g.kahvan_tf(g._kahva)]})
						h.refresh_pose()
						pahin_v = maxf(pahin_v, g._omat.virhe("_r", g._omat._tyokalut["_r"]))
						rajat += h.nivel_korjaukset
						if i < 5:
							for so: String in ["middle_03_r", "ring_03_r", "index_03_r"]:
								for p: Vector3 in Pose.limb_points(h, g, [so]):
									rako = minf(rako, _varteen(p, g._kahva))
					l.append([pahin_v * 1000.0, rajat, rako * 1000.0, g.SIIRTO.kahva, yaw])
	l.sort_custom(func(a: Array, b: Array) -> bool: return a[0] + a[1] < b[0] + b[1])
	for q: Array in l.slice(0, 14) + l.filter(func(a: Array) -> bool: return a[4] == 0.0).slice(0, 4):
		print("KG hartiat: virhe %.1f mm, rajattu %d, rako %.1f mm, siirto %s, kääntö %.2f" % q)


## Mittaa kädet, kun ne ovat perillä.
func _mittaa() -> void:
	if not is_instance_valid(g):
		return
	for lr: String in ["_r", "_l"]:
		var ko: Array = g._kaden_kohde() if lr == "_r" else g._vasemman_kohde()
		if ko.is_empty() or g._liuku[lr].avain != ko[0] or g._liuku[lr].t < ko[3] or not g._omat._tyokalut.has(lr):
			continue
		var avain := "%s %s%s" % [g._vaihe, ko[0], lr]
		var q: Array = pahin.get(avain, [0.0, 0])
		var nyt: float = g._omat.virhe(lr, g._omat._tyokalut[lr]) * 1000.0
		var v := minf(nyt, _edel.get(avain, 0.0))
		_edel[avain] = nyt
		if v > float(q[0]) and v > 3.0:
			otekohta[avain] = "t %.2f, hartiat %.0f mm perässä" % [g._vt, g.hartiaero() * 1000.0]
		pahin[avain] = [maxf(q[0], v), maxi(q[1], g._omat.hahmo.nivel_korjaukset)]
		if Engine.get_process_frames() % 12 == 0:
			var osa := ["hand" + lr, "lowerarm" + lr, "upperarm" + lr]
			for so: String in ["thumb", "index", "middle", "ring", "pinky"]:
				osa.append_array([so + "_01" + lr, so + "_02" + lr, so + "_03" + lr])
			for luu: String in osa:
				for p: Vector3 in Pose.limb_points(g._omat.hahmo, g, [luu]):
					var d := _projektoriin(p)
					if d > float(projektoriin.get(avain, 0.0)):
						kohta[avain] = "%s %s, t %.2f, hartiat %.0f mm perässä" % [luu, p + F.PAIKKA, g._vt, g.hartiaero() * 1000.0]
					projektoriin[avain] = maxf(projektoriin.get(avain, 0.0), d)
		if ko[0] == "kahva" and Engine.get_process_frames() % 6 == 0:
			for so: String in ["hand_r", "index_03_r", "middle_01_r", "middle_03_r", "ring_01_r", "ring_03_r", "thumb_03_r"]:
				for p: Vector3 in Pose.limb_points(g._omat.hahmo, g, [so]):
					var d := _varteen(p, g._kahva)
					if d < float(varsi.get(so, [INF])[0]):
						varsi[so] = [d, g._kahva]


func _vaiheet() -> void:
	var huono := _arg("--huono", "0") == "1"
	_peli()
	ajo.kuva = func(nimi: String) -> void: await _snap(("huono_" if huono else "") + nimi)
	ajo.ruutu = _mittaa
	await ajo.pelaa(huono)
	for v: String in ajo.viat:
		_ok(false, v)
	var t: Dictionary = g.tulos() if is_instance_valid(g) else {}
	print("KG tulos ", t, " palaneet ", g._palo, " leikattu ", g._n)
	if huono:
		_ok(t.misses == 3 and g._turhat() == 2 and g._vinot == 1, "huono liimaus: hukkaa %d, turhia ruutuja %d, vinoja %d" % [t.misses, g._turhat(), g._vinot])
	else:
		_ok(t.misses == 0 and float(t.quality) > 0.95, "huolellinen liimaus: laatu %.2f" % t.quality)
	for k: String in pahin:
		print("KG käsi %s: virhe %.1f mm, niveliä rajattu %d %s" % [k, pahin[k][0], pahin[k][1], otekohta.get(k, "")])
		_ok(pahin[k][0] < 6.0, "käsi pysyy otteessa: " + k)
	for k: String in projektoriin:
		_ok(float(projektoriin[k]) < 0.001, "%s: käsivarsi projektorin sisällä %.1f mm %s" % [k, projektoriin[k] * 1000.0, kohta.get(k, "")])
	var syvin := 0.0
	for so: String in varsi:
		print("KG varsi %s: %.1f mm (kahva %.1f)" % [so, varsi[so][0] * 1000.0, varsi[so][1]])
		syvin = minf(syvin, varsi[so][0])
	_ok(syvin > -0.0025, "käsi ei mene kahvan varren sisään: %.1f mm (sormenpään pehmeä osa saa painua 2,5 mm)" % (syvin * 1000.0))
	var peli := g
	peli.press()
	await _frames(3)
	_ok(ajo.loppu and (not is_instance_valid(peli) or peli.ok), "peli päättyy")


func _pieleen() -> void:
	_peli()
	ajo.kuva = _snap
	await ajo.pilaa()
	await ajo.kunnes(func() -> bool: return ajo.loppu)
	_ok(ajo.loppu, "yli viisi hukkaa lopettaa pelin")
