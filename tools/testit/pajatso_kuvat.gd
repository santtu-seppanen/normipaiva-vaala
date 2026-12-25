extends Node3D
## Pajatso (scripts/pajatso_kone.gd) ja sen peli (scripts/pajatso_game.gd) hämärässä baarin nurkassa ilman koko maailmaa.
## aja.sh tscn tools/testit/pajatso_kuvat.tscn -- --osa=malli
##   hae: otteiden haku (kierto, kääntö, kyynärpää) nivelrajoissa; --ote=kolikko,sormi rajaa.
##   tilasto: tuhansia lyöntejä pelin omalla radalla (palautus, jumit, rahan säilyminen).
##   vaiheet: kuva jokaisesta vaiheesta (syöttö, lyönti, lento, rako, maksu, vaihto, siima, kiinni jääminen).
##   viat: siima, tilt, tyhjät putket, rahan loppuminen, lopetus kesken ja rahojen täsmääminen.
##   malli: kone edestä, kulmista, alhaalta ja lähikuvina (kilpi, raot, pylväät, kouru, vaihtokone, kylki, kolikko).

const Kone := preload("res://scripts/pajatso_kone.gd")
const Peli := preload("res://scripts/pajatso_game.gd")
const Looks := preload("res://scripts/looks.gd")
const Pose := preload("res://scripts/pose.gd")
const Nivelet := preload("res://scripts/nivelet.gd")
const B := preload("res://scripts/build.gd")
const Kasimitat := preload("res://tools/testit/kasi_mitat.gd")

var out := "user://pajatso"
var vikoja := 0
var cam: Camera3D
var kone: Dictionary


func _ok(cond: bool, t: String) -> void:
	print(("KG OK " if cond else "TESTI VIKA ") + t)
	if not cond:
		vikoja += 1


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _snap(nimi: String) -> void:
	await load("res://tools/testit/ruutu.gd").kuva(self, out.path_join("pj_%s.png" % nimi))


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		out = args[0]
	DirAccess.make_dir_recursive_absolute(out)
	var osa := "malli"
	for a in args:
		if a.begins_with("--osa="):
			osa = a.trim_prefix("--osa=")
	_huone()
	kone = Kone.rakenna(self)
	match osa:
		"malli":
			await _malli()
		"hae":
			await _hae()
		"viat":
			await _viat()
		"tilasto":
			await _tilasto()
		"vaiheet":
			await _vaiheet()
	print("KG valmis, vikoja %d, kuvat %s" % [vikoja, out])
	get_tree().quit()


func _huone() -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.05, 0.04, 0.05)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.8, 0.75, 0.7)
	env.ambient_light_energy = 0.35
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	for q in [Vector3(-1.8, 2.7, 2.2), Vector3(2.2, 2.7, 2.6)]:
		var l := OmniLight3D.new()
		l.position = q
		l.omni_range = 8.0
		l.light_energy = 0.9
		l.light_color = Color(1.0, 0.86, 0.68)
		l.shadow_enabled = true
		add_child(l)
	B.mesh(self, B.boxm(Vector3(8, 0.1, 8)), Vector3(0, -0.05, 4), Color(0.42, 0.28, 0.18))
	B.mesh(self, B.boxm(Vector3(8, 3, 0.1)), Vector3(0, 1.5, -0.05), Color(0.5, 0.42, 0.3))
	cam = Camera3D.new()
	cam.near = 0.02
	add_child(cam)
	cam.current = true


const ASEMAT := {"edesta": [Vector3(0, 0.95, 2.5), Vector3(0, 0.88, 0.1), 42.0], "viisto": [Vector3(1.35, 1.5, 1.5), Vector3(0, 0.95, 0.1), 46.0],
	"vasen": [Vector3(-1.2, 1.4, 1.3), Vector3(0, 1.0, 0.1), 46.0], "lauta": [Vector3(0, 1.3, 1.02), Vector3(0, 1.2, 0.18), 50.0],
	"raot": [Vector3(0.02, 1.43, 0.5), Vector3(0.02, 1.40, 0.18), 40.0], "raot_oikea": [Vector3(0.2, 1.42, 0.42), Vector3(0.22, 1.42, 0.18), 45.0],
	"kilpi": [Vector3(0, 1.66, 0.62), Vector3(0, 1.62, 0.2), 40.0], "aukko": [Vector3(0.42, 1.85, 0.5), Vector3(0.28, 1.68, 0.17), 38.0],
	"pylvaat": [Vector3(-0.05, 1.05, 0.5), Vector3(-0.05, 1.0, 0.18), 45.0], "kouru": [Vector3(0.05, 1.05, 0.55), Vector3(0, 0.76, 0.18), 40.0],
	"vaihto": [Vector3(0.36, 1.14, 0.55), Vector3(0.33, 1.11, 0.2), 32.0], "kylki": [Vector3(0.95, 1.3, 0.45), Vector3(0.37, 1.2, 0.13), 45.0],
	"jalusta": [Vector3(0.7, 0.5, 1.2), Vector3(0, 0.33, 0.12), 45.0], "ylaviisto": [Vector3(-0.5, 2.1, 1.0), Vector3(0, 1.4, 0.12), 45.0]}


func _malli() -> void:
	var kasa := MeshInstance3D.new()
	kasa.mesh = Kone.kolikko(true)
	kasa.position = Vector3(1.0, 1.0, 0.5)
	kasa.basis = Kone.pystyssa()
	add_child(kasa)
	var t := 0
	for mi: MeshInstance3D in (kone.solmu as Node3D).find_children("*", "MeshInstance3D", true, false):
		for i in mi.mesh.get_surface_count():
			var ix: Variant = mi.mesh.surface_get_arrays(i)[Mesh.ARRAY_INDEX]
			t += (ix.size() if ix != null else mi.mesh.surface_get_arrays(i)[Mesh.ARRAY_VERTEX].size()) / 3
	print("KG kolmioita %d, pintoja %d, kolikko %d" % [t, (kone.runko as MeshInstance3D).mesh.get_surface_count(), Kone.kolikko().surface_get_arrays(0)[Mesh.ARRAY_VERTEX].size() / 3])
	var ab: AABB = (kone.runko as MeshInstance3D).mesh.get_aabb()
	_ok(ab.position.z >= -0.001 and ab.position.y >= -0.001, "kone ei mene seinään eikä lattiaan (%s)" % ab)
	for k: String in ASEMAT:
		cam.fov = ASEMAT[k][2]
		cam.look_at_from_position(ASEMAT[k][0], ASEMAT[k][1])
		await _frames(3)
		await _snap("malli_" + k)
	cam.fov = 30.0
	cam.look_at_from_position(Vector3(1.0, 1.0, 0.58), Vector3(1.0, 1.0, 0.5))
	await _frames(3)
	await _snap("malli_kolikko")


func _arg(nimi: String, oletus: String) -> String:
	for a in OS.get_cmdline_user_args():
		if a.begins_with(nimi + "="):
			return a.trim_prefix(nimi + "=")
	return oletus


var g: Node3D


var isanta: Node3D
var vieras: Node3D
var loppu := {}  # edellisen pelin tulos


func _peli(rahat := 23.0) -> void:
	g = Peli.new()
	if isanta != null:
		g.isanta = {"nimi": "Isäntä", "solmu": isanta}
		g.huutelijat = [{"nimi": "Raahe", "paikka": vieras.global_position + Vector3(0, 1.6, 0), "mista": ""}]
	g.kone = kone
	g.money = rahat
	g.testi_alas = 0
	(kone.solmu as Node3D).add_child(g)
	loppu = {}
	var x := g
	g.finished.connect(func() -> void:
		loppu = {"money": x.money, "pot": x.pot, "caught": x.caught, "syy": x.caught_reason, "siima": x.siima_used}
		g = null)


# --- Otteiden haku -------------------------------------------------------------------------------------------------------

## Asento, jossa ote tehdään: [kuvakulma, esineen asento] vaiheittain.
func _asennot(malli: String) -> Array:
	var y := Peli.KANTA_YLA
	match malli:
		"kolikko":
			return [["syota", Transform3D(y, Kone.RAKO_YLA + Vector3(0, 0.034, 0))], ["syota", Transform3D(y, Kone.RAKO_YLA + Vector3(0, 0.011, 0))]]
		"vitonen":
			return [["vaihda", Transform3D(Basis(), Kone.VAIHTORAKO + Vector3(0, 0, 0.03))], ["vaihda", Transform3D(Basis(), Kone.VAIHTORAKO)]]
		"nuppi":
			return [0.0, -0.55, -1.1].map(func(a: float) -> Array: return ["vaihda", Transform3D(Basis(Vector3.BACK, a), Kone.NUPPI)])
		"vipu":
			return [0.0, -0.3, -0.62].map(func(a: float) -> Array: return ["maksa", Transform3D(Basis(), Kone.VIPU + Basis(Vector3.BACK, a) * Vector3(Kone.VIPU_PIT + 0.006, 0, 0))])
		"kahmi":
			return [["vaihda", Transform3D(Basis(), Kone.KUPPI + Vector3(0, 0.022, 0.006))]]
		"sormi":
			return [["lyo", g._rengas()]]
	return []


## Käden pisteet koneen sisällä (m, syvin): kaappi, jalusta ja kaapin päällä oleva kolikkokotelo.
func _sisalla(lr: String) -> float:
	var h: Node3D = g._omat.hahmo
	var luut := ["hand" + lr, "lowerarm" + lr]
	for so: String in ["thumb", "index", "middle", "ring", "pinky"]:
		for q in ["01", "02", "03"]:
			luut.append("%s_%s%s" % [so, q, lr])
	var pahin := 0.0
	for p: Vector3 in Pose.limb_points(h, g, luut):
		if p.y > Kone.ALA and p.y < Kone.YLA:
			pahin = maxf(pahin, minf(Kone.LEV / 2.0 - absf(p.x), Kone.ZE - p.z))
		var o := Kone.RAKO_YLA
		if p.y >= Kone.YLA and p.y < o.y and absf(p.x - o.x) < 0.02 and p.z < Kone.ZK + 0.027:
			pahin = maxf(pahin, minf(0.02 - absf(p.x - o.x), o.y - p.y))
	return pahin


func _virhe(o: Dictionary, tf: Transform3D) -> float:
	var h: Node3D = g._omat.hahmo
	var x: Transform3D = h.transform.affine_inverse() * tf * (o.kasi as Transform3D)
	var sk: Skeleton3D = h.skeleton
	var nyt: Basis = (h.model.transform * sk.transform * sk.get_bone_global_pose(sk.find_bone("hand_r"))).basis.orthonormalized()
	return g._omat.virhe("_r", [o, tf]) * 10.0 + nyt.get_rotation_quaternion().angle_to(x.basis.orthonormalized().get_rotation_quaternion()) + 0.01 * float(h.nivel_korjaukset)


## Vartalon nojaus (m) sen lisäksi, mitä silmän paikka antaa: suuri = käsi ei yllä luontevasti.
func _nojaus() -> float:
	var h: Node3D = g._omat.hahmo
	return (h.transform * (g._omat._olat["_r"] as Vector3)).distance_to(g._omat.olka("_r", g.eye, 0.08))


## Kuinka monta sataa ruudun pistettä oma vartalo peittää: rungon ja olkavarren pinnan pisteiden osuus, joka osuu kuvaan (0..1).
func _vartaloa_kuvassa(lr := "_r") -> float:
	var h: Node3D = g._omat.hahmo
	var s := get_viewport().get_visible_rect()
	var n := 0
	var pts: Array = Pose.limb_points(h, g, ["spine_01", "spine_02", "spine_03", "clavicle_l", "clavicle_r", "upperarm" + lr])
	for q: Vector3 in pts:
		var w: Vector3 = g.to_global(q)
		if not g._cam.is_position_behind(w) and s.has_point(g._cam.unproject_position(w)):
			n += 1
	return float(n) / maxf(pts.size(), 1.0)


func _asetu(kulma: String) -> void:
	g._silma = Peli.RAJAUS[kulma][0]
	g._katsekohde = Peli.RAJAUS[kulma][1]
	g.eye = g._silma
	g._yaw = PI


func _hae() -> void:
	_peli()
	await _frames(3)
	g.set_process(false)
	var h: Node3D = g._omat.hahmo
	var vain := _arg("--ote", "")
	if vain == "kammen":
		_hae_kammen()
		await _snap("hae_kammen")
		return
	for malli: String in Peli.OTTEET:
		if vain != "" and not malli in vain.split(","):
			continue
		var l := []
		var asennot := _asennot(malli)
		for kall: float in [0.0, 0.6, 1.2]:
			for kaanto in 2:
				var pohja: Dictionary = g.tee_ote(malli, 0.0, kaanto, kall)
				for i in 24:
					var at: Vector3 = Peli.OTTEET[malli][1]
					var o := pohja.duplicate()
					o.kasi = Transform3D(Basis(Vector3.RIGHT, i * TAU / 24.0), at) * Transform3D(Basis(), -at) * (pohja.kasi as Transform3D)
					for ky: Vector3 in [Vector3(0.6, -0.8, 0.2), Vector3(1, 0.1, 0.1), Vector3(0.9, -0.4, 0.2), Vector3(0.3, -1, 0.1), Vector3(0.6, -0.3, 0.8)]:
						o.kyynar = ky
						var pahin := 0.0
						for a: Array in asennot:
							_asetu(a[0])
							g._omat.paivita(0.08, {"_r": [o, a[1]]})
							h.refresh_pose()
							pahin = maxf(pahin, _virhe(o, a[1]) + _nojaus() * 4.0)
							if pahin > 1.0:
								break
						if pahin < 1.0:
							l.append([pahin, kall, kaanto, i, ky])
		l.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
		# Parhaista tarkistetaan läpimeno kaapista paistetusta verkosta.
		var hyvat := []
		for q: Array in l.slice(0, 40):
			var o: Dictionary = g.tee_ote(malli, q[3], q[2], q[1], q[4])
			var sis := 0.0
			var runko := 0.0
			for a: Array in asennot:
				_asetu(a[0])
				g._omat.paivita(0.08, {"_r": [o, a[1]]})
				h.refresh_pose()
				sis = maxf(sis, _sisalla("_r"))
				g.super_kamera()
				runko = maxf(runko, _vartaloa_kuvassa())
			hyvat.append([q[0] + sis * 40.0 + runko, q[0], sis * 1000.0, runko * 100.0] + q.slice(1))
		hyvat.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
		print("KG ote %s: %d kelvollista" % [malli, l.size()])
		for q: Array in hyvat.slice(0, 5):
			print("KG   virhe %.2f sisällä %.1f mm vartaloa %.0f %% kallistus %.1f kääntö %d kierto %d kyynär %s" % q.slice(1))
		if not hyvat.is_empty():
			var q: Array = hyvat[0]
			var o: Dictionary = g.tee_ote(malli, q[6], q[5], q[4], q[7])
			_asetu(asennot[0][0])
			g._omat.paivita(0.08, {"_r": [o, asennot[0][1]]})
			g.super_kamera()
			await _snap("hae_" + malli)


func _hae_kammen() -> void:
	var h: Node3D = g._omat.hahmo
	_asetu("kone")
	g._vasen = 1.0
	var l := []
	for x: float in [-0.24, -0.2, -0.16]:
		for y: float in [-0.26, -0.21, -0.17]:
			for z: float in [-0.42, -0.36, -0.3]:
				for ki: float in [-0.4, 0.0, 0.4, 0.8, 1.2]:
					for ky: Vector3 in [Vector3(0.35, -1.0, 0.25), Vector3(0.8, -0.6, 0.2), Vector3(0.1, -1, 0.1), Vector3(-0.2, -1, 0.2)]:
						g.kammen_paikka = Vector3(x, y, z)
						g.kammen_kierto = ki
						var o: Dictionary = g._kammenote()
						o.kyynar = ky
						g._omat.paivita(0.08, {"_l": [o, g._kammen_tf()]})
						h.refresh_pose()
						var t: Transform3D = g._kammen_tf()
						var e: Transform3D = g._omat.kadessa("_l")
						l.append([e.origin.distance_to(t.origin) * 10.0 + e.basis.orthonormalized().get_rotation_quaternion().angle_to(t.basis.get_rotation_quaternion()), g.kammen_paikka, ki, ky, h.nivel_korjaukset])
	l.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	for q: Array in l.slice(0, 8):
		print("KG kammen virhe %.2f paikka %s kierto %.1f kyynär %s nivel %d" % q)
	g.kammen_paikka = l[0][1]
	g.kammen_kierto = l[0][2]
	var o: Dictionary = g._kammenote()
	o.kyynar = l[0][3]
	g._omat.paivita(0.08, {"_l": [o, g._kammen_tf()]})
	h.refresh_pose()
	# Kämmenen pinnan korkeus kasan kehyksessä 1 cm:n ruuduissa: rivi = z (sormien suunta -), sarake = x.
	var inv: Transform3D = g._kammen_tf().affine_inverse()
	var ruudut := {}
	for q: Vector3 in Pose.limb_points(h, g, ["hand_l", "index_01_l", "middle_01_l", "ring_01_l", "pinky_01_l", "thumb_01_l", "thumb_02_l"]):
		var v := inv * q
		var c := Vector2i(roundi(v.x * 100.0), roundi(v.z * 100.0))
		ruudut[c] = maxf(ruudut.get(c, -1.0), v.y)
	for z in range(-7, 8):
		var rivi := ""
		for x in range(-6, 7):
			var y: float = ruudut.get(Vector2i(x, z), -1.0)
			rivi += "%5s" % ("." if y < -0.5 else "%.0f" % (y * 1000.0))
		print("KG pinta z %2d %s" % [z, rivi])
	g._kammen.transform = g._kammen_tf()
	g._kammen.tayta(7)
	g.super_kamera()


# --- Vaiheet --------------------------------------------------------------------------------------------------------------

func _odota(ehto: Callable, raja := 12.0) -> bool:
	var t0 := Time.get_ticks_msec()
	while not ehto.call():
		if Time.get_ticks_msec() - t0 > raja * 1000.0:
			_ok(false, "odotus ei täyttynyt")
			return false
		await get_tree().process_frame
	return true


func _odota_s(s: float) -> void:
	await get_tree().create_timer(s).timeout


var _kadet_lapi := 0.0  # kuinka syvällä vasemman käden pisteet ovat oikean sisällä kolikkoa noukkiessa (m)
var _mitat := {}  # käden vaihe -> [suurin virhe (m), nivelten korjauksia]


## Käsi perillä otteessa: osuuko se tavoitteeseen ja kuinka monta niveltä jouduttiin rajaamaan.
func _process(_d: float) -> void:
	if g == null or g._omat == null or not g._omat.hahmo.visible:
		return
	if g._vasen > 0.3 and g._coin_state == "insert":
		g._omat.hahmo.refresh_pose()
		_kadet_lapi = maxf(_kadet_lapi, Kasimitat.lapi(g._omat.hahmo, g))
	if g._ka_avain != "pois" and g._ka_t > 0.36:
		var v: float = (g._omat.kadessa("_r") as Transform3D).origin.distance_to((g._kn.h as Transform3D).origin)
		var m: Array = _mitat.get(g._ka_avain, [0.0, 0])
		_mitat[g._ka_avain] = [maxf(m[0], v), maxi(m[1], g._omat.hahmo.nivel_korjaukset)]


func _vaiheet() -> void:
	_peli()
	await _odota_s(0.8)
	await _snap("v01_alku")
	g._action()
	await _odota(func() -> bool: return g._insert_t > 0.2)
	await _snap("v02_ota")
	await _odota(func() -> bool: return g._insert_t > 0.56 or g._coin_state != "insert")
	await _snap("v03_raolle")
	await _odota(func() -> bool: return g._coin_state == "ready")
	await _odota_s(0.5)
	await _snap("v04_valmis")
	g.testi_alas = 1
	await _odota(func() -> bool: return g._tension > 0.45)
	await _snap("v05_jannitys")
	Input.action_press("jump")
	await _odota_s(0.35)
	await _snap("v05b_peukalotuki")
	Input.action_release("jump")
	g.testi_alas = 0
	await _frames(3)
	await _snap("v06_isku")
	await _odota_s(0.25)
	await _snap("v07_lento")
	await _odota(func() -> bool: return g._coin_state == "" or g._ohi)
	await _snap("v08_ohi")
	await _odota(func() -> bool: return g._coin_state == "")
	await _odota_s(0.6)
	await _snap("v09_pinossa")
	g._cup(4)
	await _frames(8)
	await _snap("v10_kaksitoista")
	await _odota_s(1.5)
	await _snap("v11_vipu_odottaa")
	g._collect()
	await _odota(func() -> bool: return g._lever_t > 0.38)
	await _snap("v12_vipu")
	await _odota_s(0.45)
	await _snap("v13_maksaa")
	await _odota(func() -> bool: return g._kouru.matkalla() == 0)
	await _odota_s(0.9)
	await _snap("v14_kouru")
	g._change()
	await _odota(func() -> bool: return g._change_t > 0.45)
	await _snap("v15_vitonen")
	await _odota(func() -> bool: return g._change_t > 0.85)
	await _snap("v16_nuppi")
	await _odota(func() -> bool: return g._change_t > 1.35)
	await _snap("v17_kuppi")
	print("KG kädet toistensa läpi noukkiessa enintään %.1f mm" % (_kadet_lapi * 1000.0))
	_ok(_kadet_lapi < 0.004, "kädet eivät mene toistensa läpi")
	for k: String in _mitat:
		print("KG käsi %s: virhe %.1f mm, niveliä rajattu %d" % [k, _mitat[k][0] * 1000.0, _mitat[k][1]])


# --- Tilasto ----------------------------------------------------------------------------------------------------------------

## Lyöntejä pelin omalla radalla ilman piirtoa. Tasainen voima = umpimähkään lyövä; --voima=0.4 --hajonta=0.02 = tähtäävä pelaaja.
func _tilasto() -> void:
	_peli(0.0)
	await _frames(2)
	g.set_process(false)
	var n := int(_arg("--n", "3000"))
	var voima := float(_arg("--voima", "-1"))
	var haj := float(_arg("--hajonta", "0.02"))
	var osumat := [0, 0, 0, 0, 0, 0, 0, 0, 0]
	var maksu := 0
	var pisin := 0.0
	var yht := 0.0
	var alussa: int = g.pot
	var kassaan := 0
	seed(5)
	for i in n:
		if i % 40 == 0:
			g.maarat = Kone.jaa(80)
			alussa = g.pot
			kassaan = 0
		var ennen: int = g.pot
		g._hit_cup = -1
		g._launch(randf() if voima < 0.0 else clampf(voima + randf_range(-haj, haj), 0.0, 1.0))
		var t := 0.0
		while g._coin_state != "" and t < 30.0:
			g._coin_step(1.0 / 240.0)
			t += 1.0 / 240.0
		yht += t
		pisin = maxf(pisin, t)
		if t >= 14.0:
			_ok(false, "kolikko jumissa %.1f s kohdassa %s" % [t, g._cp])
		if g.pot == ennen:
			kassaan += 1
		if not (g.pot - ennen in [0, 1]):
			_ok(false, "pylväisiin tuli %d kolikkoa" % (g.pot - ennen))
		if g._hit_cup >= 0:
			osumat[g._hit_cup] += 1
			maksu += maxi(Kone.PRIZES[g._hit_cup], 1)
			g._pending[g._hit_cup] = 0
		g._kassaan.clear()
		g._putoajat.clear()
		g._kupissa = {}
	print("KG tilasto n=%d voima %.2f palautus %.3f osumat %s keskikesto %.2f s pisin %.2f s" % [n, voima, float(maksu) / n, osumat, yht / n, pisin])


# --- Viat -------------------------------------------------------------------------------------------------------------------

func _lepaa(raja := 20.0) -> void:
	await _odota(func() -> bool: return g == null or (g._coin_state == "" and g._lever_t < 0.0 and g._change_t < 0.0 and g._kouru.matkalla() == 0 and g._hit_t <= 0.0 and g._putoajat.is_empty() and g._kupissa.is_empty()), raja)


func _viat() -> void:
	isanta = Looks.make(self, {"shirt": Color(0.95, 0.95, 0.93), "pants": Color(0.08, 0.08, 0.1), "shoes": Color(0.08, 0.08, 0.08),
		"shoe": "nauhakenka", "hair": "Hair_SimpleParted", "hair_color": Color(0.25, 0.18, 0.12), "beard": true, "height": 1.8, "belly": 0.4})
	isanta.position = Vector3(-1.9, 0, 1.6)
	isanta.rotation.y = B.yaw_to(Vector3(-1, 0, 0.4))
	isanta.play("Idle", 0.0)
	vieras = Looks.make(self, Looks.RAAHEN_JATKAT[0])
	vieras.position = Vector3(1.3, 0, 1.2)
	vieras.rotation.y = B.yaw_to(Vector3(-1, 0, -0.6))
	vieras.play("Idle", 0.0)
	var y0 := isanta.rotation.y
	seed(3)

	# Siima: isäntä vilkuilee, nykäisy onnistuu tai siima katkeaa, ja katsoessa kiinni.
	_peli()
	g.siima = true
	await _odota_s(0.6)
	g._siima_key()
	_ok(g._tied and g.siima_used, "siima sidottu")
	await _odota_s(0.8)
	await _snap("s01_siima_kadessa")
	g._action()
	await _odota(func() -> bool: return g._coin_state == "ready")
	g._launch(0.6)
	await _odota_s(0.35)
	await _snap("s02_siima_lento")
	g._coin_state = "free"
	g._ohi = false
	g._cup(6)
	_ok(g._yank_cup == 6, "siimakolikko raossa")
	g._katsoo = true
	g._katse_t = 3.0
	await _odota(func() -> bool: return g._katse > 0.98)
	await _odota_s(0.4)
	_ok(g.nakee() and absf(angle_difference(isanta.rotation.y, y0)) > 0.3, "isäntä kääntyi konetta kohti")
	await _snap("s03_isanta_katsoo")
	g._katsoo = false
	g._katse_t = 9.0
	await _odota(func() -> bool: return g._katse < 0.02)
	var potti: int = g.pot
	g._coin_state = "yank"
	g._yank_t = 0.0
	g._cp = Vector2(Kone.SLOTS[6], Kone.BAND_Y + 30.0)
	await _odota_s(0.12)
	await _snap("s04_nykaisy")
	await _odota(func() -> bool: return g._coin_state == "")
	await _odota_s(1.0)
	_ok(g.pot >= potti - 1, "varanto ennallaan nykäisyn jälkeen")
	g._yank_cup = 6
	g._tied = true
	g._katsoo = true
	g._katse_t = 9.0
	await _odota(func() -> bool: return g._katse > 0.98)
	for i in 40:
		if g.caught:
			break
		g._yank_cup = 6
		g._tied = true
		g._coin_state = ""
		g._yank()
	_ok(g.caught and g.caught_reason == "siima", "nykäisy isännän katsoessa: kiinni")
	await _odota_s(1.6)
	await _snap("s05_kiinni")
	await _odota(func() -> bool: return g == null)
	_ok(loppu.get("caught", false) and loppu.syy == "siima", "ulos siiman takia")
	_ok(absf(angle_difference(isanta.rotation.y, y0)) < 0.01, "isäntä kääntyi takaisin")

	# Tilt: kolmas hälytys heittää ulos.
	_peli()
	await _odota_s(0.4)
	for k in 60:
		if g == null or g.caught:
			break
		if g._coin_state == "":
			g._coin_state = "ready"
		g._launch(0.6)
		await _frames(2)
		var ennen: int = g._tilts
		g._nudge()
		if g._tilts == 1 and ennen == 0:
			await _odota_s(0.12)
			await _snap("t01_tilt")
		if not g.caught:
			await _lepaa()
	_ok(g != null and g.caught and g.caught_reason == "tilt", "kolmas tilt: ulos")
	await _odota_s(1.4)
	await _snap("t02_ulos")
	await _odota(func() -> bool: return g == null)

	# Tyhjät putket.
	_peli()
	await _odota_s(0.4)
	g.pot = 0
	g._cup(4)
	await _lepaa()
	_ok(g._pending[4] == 12, "voitto odottaa vipua")
	var m0: float = g.money
	g._collect()
	await _odota_s(0.9)
	await _snap("x01_tyhja")
	await _lepaa()
	_ok(is_equal_approx(g.money, m0 + 1.0), "tyhjästä koneesta vain oma kolikko (%s -> %s)" % [m0, g.money])

	# Rahat loppu, ja vitonen ilman markan kolikoita.
	g.money = 0.0
	g.coins = 0
	g._kammen.tayta(0)
	g._action()
	await _odota_s(0.4)
	_ok(g._coin_state == "" and g._viesti.begins_with("Rahat loppu"), "rahat loppu")
	await _snap("x02_rahat_loppu")
	g.money = 6.0
	g.coins = 1
	g._action()
	await _odota(func() -> bool: return g._coin_state == "ready")
	g._launch(0.3)
	await _lepaa()
	g.coins = 0
	g.money = 5.0
	g._pending.fill(0)
	g._action()
	_ok(g._change_t >= 0.0, "ilman kolikoita vitonen vaihtoon")
	await _lepaa()
	_ok(g.coins == 5 and is_equal_approx(g.money, 5.0), "vitosesta viisi markkaa")
	# Lopetus: lyömätön kolikko takaisin ja odottavat voitot taskuun.
	g._action()
	await _odota(func() -> bool: return g._coin_state == "ready")
	g.pot = 60
	g._pending[2] = 3
	g._quit()
	_ok(is_equal_approx(loppu.money, 8.0) and loppu.pot == 57, "lopetus: %s" % loppu)
	await _odota_s(0.3)

	# Rahat täsmäävät: pelissä olevat kolikot vain siirtyvät pelaajan ja koneen välillä.
	_peli(40.0)
	await _frames(3)
	g.pot = 36
	var alku: float = g.money + g.pot
	Engine.time_scale = 5.0
	for k in 24:
		if g.coins == 0:
			g._change()
			await _lepaa(60.0)
		g._action()
		await _odota(func() -> bool: return g._coin_state == "ready", 60.0)
		g._launch(randf_range(0.2, 0.75))
		await _lepaa(60.0)
		if g._pending_total() > 0:
			g._collect()
			await _frames(2)
			await _lepaa(60.0)
		if absf(g.money + g.pot - alku) > 0.01:
			_ok(false, "rahat eivät täsmää kierroksella %d: %s + %d, alussa %s" % [k, g.money, g.pot, alku])
			break
		if g.coins < g._tray + g._cup_coins:
			_ok(false, "kolikoita %d, kourussa %d, kupissa %d" % [g.coins, g._tray, g._cup_coins])
	Engine.time_scale = 1.0
	print("KG rahaa %s, varanto %d, kolikoita %d, kourussa %d" % [g.money, g.pot, g.coins, g._tray])
	await _snap("x03_pelin_jalkeen")
	g._quit()
	_ok(is_equal_approx(float(loppu.money) + float(loppu.pot), alku), "rahat täsmäävät lopussa")
