extends Node3D
## City Bingon sali (scripts/bingohalli.gd), pelilippu, tussi ja bingopeli (scripts/bingo_game.gd) ilman koko maailmaa.
## aja.sh tscn tools/testit/bingo_kuvat.tscn -- --osa=malli
##   vaiheet: koko ilta pelattuna (bingo_ajo.gd), kuva joka vaiheesta ja käsien mittaus. --voitot=1,0, --huono=0, --siemen, --humala, --kuvat=0.
##   kiinteat: läpimenot (Asento.solids) istujista, kuuluttajasta ja emännästä levossa, voittohuudossa ja palkintoa ojentaessa.
##   hae: tussiotteen haku nivelrajoissa (kierto, kääntö, otteen kohta rungon ympäri, kallistus), --siirto=x,y,z = hartiat.
##   hartiat: vartalon paikka, kyynärpää ja käden seuranta valitulle tussiotteelle (kärki paperissa ja koholla).
##   veto: lipun vetävän vasemman käden reitti ja asento.
##   lepo: lepäävän vasemman käden sovitus pöytään.
##   malli: sali joka suunnasta, pönttö, taulu, palkinnot, pelaajat ja pelaajan oma näkymä lähikuvina.

const Halli := preload("res://scripts/bingohalli.gd")
const Lippu := preload("res://scripts/bingo_lippu.gd")
const Peli := preload("res://scripts/bingo_game.gd")
const Ajo := preload("res://tools/testit/bingo_ajo.gd")
const Asento := preload("res://tools/testit/asento.gd")
const Mitat := preload("res://tools/testit/kasi_mitat.gd")
const Pose := preload("res://scripts/pose.gd")

var out := "user://bingo"
var vikoja := 0
var cam: Camera3D
var halli: Node3D
var g: Node3D


func _ok(cond: bool, t: String) -> void:
	print(("KG OK " if cond else "TESTI VIKA ") + t)
	if not cond:
		vikoja += 1


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _snap(nimi: String) -> void:
	await load("res://tools/testit/ruutu.gd").kuva(self, out.path_join("bi_%s.png" % nimi))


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
		"lepo":
			await _hae_lepo()
		"hartiat":
			await _hae_hartiat()
		"veto":
			await _hae_veto()
		"vaiheet":
			await _vaiheet()
		"kiinteat":
			await _kiinteat()
	print("KG valmis, vikoja %d, kuvat %s" % [vikoja, out])
	get_tree().quit()


## Sali kuten pelissä: taivaan hajavalo ja aurinko (main.gd _env illalla).
func _sali() -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.55, 0.62, 0.75)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.80, 0.84, 0.92)
	env.ambient_light_energy = 0.45
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	var l := DirectionalLight3D.new()
	l.rotation_degrees = Vector3(-30, 35, 0)
	l.light_energy = 0.6
	l.shadow_enabled = true
	l.directional_shadow_max_distance = 20.0
	add_child(l)
	var t0 := Time.get_ticks_usec()
	halli = Halli.new()
	halli.position = Vector3(2000, 0, 3600)
	add_child(halli)
	halli.kello(17.5 * 60.0)
	print("KG sali rakennettu %.0f ms" % ((Time.get_ticks_usec() - t0) / 1000.0))
	cam = Camera3D.new()
	cam.near = 0.01
	add_child(cam)
	cam.current = true


## Kuva salin kehyksessä.
func _kuva(nimi: String, silma: Vector3, kohde: Vector3, fov: float) -> void:
	cam.fov = fov
	cam.current = true
	cam.look_at_from_position(halli.to_global(silma), halli.to_global(kohde))
	await _frames(3)
	await _snap(nimi)


func _mallit() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	var numerot := range(1, 76)
	for i in 22:
		halli.taulu.syty(numerot.pop_at(rng.randi() % numerot.size()))
	halli.naytto(halli.taulu.viimeisin)
	halli.puhaltaa = true
	var lippu: Control = Lippu.luo(halli)
	var kortit: Array = []
	for k in 3:
		var kortti: Array = []
		for i in 25:
			kortti.append(i % 5 * 15 + 1 + (i / 5 * 3 + k * 2) % 15)
		kortit.append(kortti)
	lippu.uusi(kortit, 0)
	for q: Array in [[0, 0, 0], [0, 2, 3], [1, 1, 1], [1, 4, 4], [2, 2, 2], [2, 0, 4]]:
		lippu.leimaa(Lippu.piste(q[0], q[1], q[2]) + Vector3(rng.randf_range(-0.002, 0.002), 0, rng.randf_range(-0.002, 0.002)), rng.randf())
	for l: Dictionary in lippu.leimat:
		l.ika = 1.0
	lippu.paivita()
	var mi := MeshInstance3D.new()
	mi.mesh = Halli.lippuverkko()
	mi.material_override = Halli.lippuaine(lippu.vp.get_texture())
	mi.position = Vector3(0, 0.0012, 0)
	halli.poyta.add_child(mi)
	var t := Halli.tussi(halli.poyta)
	t.transform = Transform3D(Basis(Vector3(0.4, 0, -1).normalized(), 0.9), Vector3(0.10, 0.012, 0.03))
	Halli.korkki(halli.poyta, Vector3(0.245, 0, -0.10))
	Halli.peikko(halli.poyta, Vector3(-0.27, 0, -0.12))
	await _frames(40)
	await _kuva("kuuluttaja_lepo", Vector3(-1.2, 1.75, -3.0), Vector3(-1.6, 1.55, -4.9), 34.0)
	halli.nosta(halli.taulu.viimeisin)
	for i in 3:
		await get_tree().create_timer([0.42, 0.25, 0.45][i]).timeout
		await _kuva("kuuluttaja_%d" % i, Vector3(-1.2, 1.75, -3.0), Vector3(-1.6, 1.55, -4.9), 34.0)
	await get_tree().create_timer(1.3).timeout
	var P: Vector3 = Halli.PAIKKA
	await _kuva("oma_sali", P + Vector3(0.03, 0.46, 0.42), Vector3(0.2, 1.45, -5.0), 58.0)
	await _kuva("oma_kortti", P + Vector3(0, 0.40, 0.22), P + Vector3(0, 0, 0.0), 46.0)
	await _kuva("oma_taulu", P + Vector3(0.03, 0.50, 0.40), Vector3(0.55, 1.72, -5.2), 33.0)
	await _kuva("yleis_takaa", Vector3(-0.6, 2.7, 5.2), Vector3(-0.1, 0.9, -3.0), 66.0)
	await _kuva("yleis_edesta", Vector3(0.6, 2.4, -5.2), Vector3(-0.2, 0.8, 0.6), 72.0)
	await _kuva("ylhaalta", Vector3(-0.3, 3.2, 1.6), Vector3(-0.3, 0.7, -1.4), 80.0)
	await _kuva("pontto", Vector3(-1.3, 1.45, -2.4), Vector3(-1.6, 1.15, -4.6), 46.0)
	await _kuva("ikkuna", Vector3(-1.45, 0.95, -3.2), Vector3(-1.55, 0.80, -4.4), 40.0)
	await _kuva("palkinnot", Vector3(1.7, 1.45, -3.6), Vector3(2.05, 0.92, -5.2), 58.0)
	await _kuva("eila_aune", Vector3(1.9, 1.75, -3.3), Vector3(2.0, 0.90, -1.8), 44.0)
	await _kuva("raili_veikko", Vector3(-2.8, 1.75, -3.3), Vector3(-2.9, 0.90, -1.8), 44.0)
	await _kuva("martta", Vector3(0.15, 1.25, -0.75), Vector3(1.0, 0.95, 0.35), 48.0)
	await _kuva("martta_sivu", Vector3(2.4, 1.1, 0.35), Vector3(1.0, 0.8, 0.35), 42.0)
	await _kuva("tussi", P + Vector3(0.10, 0.20, 0.24), P + Vector3(0.09, 0.0, 0.0), 44.0)
	await _kuva("lippu_lahi", P + Vector3(-0.08, 0.14, 0.10), P + Vector3(-0.08, 0, -0.01), 46.0)
	await _kuva("peikko", P + Vector3(-0.25, 0.09, 0.08), P + Vector3(-0.27, 0.05, -0.12), 34.0)
	await _kuva("emanta", Vector3(0.1, 1.4, -1.9), Vector3(-0.42, 1.0, -3.6), 56.0)
	await _kuva("ikkunat", Vector3(1.0, 1.7, -1.8), Vector3(-5.0, 1.6, -2.8), 58.0)
	await _kuva("kahvio", Vector3(2.0, 1.6, -1.6), Vector3(5.0, 1.2, -2.7), 58.0)


# --- Peli ja otteiden haku --------------------------------------------------------------------------------------------------------------

func _peli() -> void:
	g = Peli.new()
	g.halli = halli
	g.siemen = int(_arg("--siemen", "7"))
	g.drunk = float(_arg("--humala", "0"))
	g.bot = true
	halli.poyta.add_child(g)


func _asetu(kulma: String) -> void:
	var r: Array = g._rajaukset()[kulma]
	g._silma = r[0]
	g._katsekohde = r[1]
	g._fov = r[2]
	g.eye = r[0]
	var si := _arg("--siirto", "").split_floats(",")
	g._omat.siirto = Vector3(si[0], si[1], si[2]) if si.size() == 3 else g._omat.katse().inverse() * (g.SILMA + g.HARTIAT - g.eye)
	var k: Vector2 = g._aim_to(r[1])
	g._yaw = PI + wrapf(k.x - PI, -PI, PI)
	g._pitch = k.y


func _virhe(lr: String, o: Dictionary, tf: Transform3D) -> float:
	var h: Node3D = g._omat.hahmo
	var x: Transform3D = h.transform.affine_inverse() * tf * (o.kasi as Transform3D)
	var sk: Skeleton3D = h.skeleton
	var nyt: Basis = (h.model.transform * sk.transform * sk.get_bone_global_pose(sk.find_bone("hand" + lr))).basis.orthonormalized()
	return g._omat.virhe(lr, [o, tf]) * 25.0 + nyt.get_rotation_quaternion().angle_to(x.basis.orthonormalized().get_rotation_quaternion()) + 0.01 * float(h.nivel_korjaukset)


## Käden syvyys pöydän sisällä (m) ja peitto: osuus ruudun ja sen naapureiden (3 x 3) alasta, jonka käsi peittää.
func _haitta(lr: String, kohta: Array) -> Array:
	var r := Lippu.ruutu(kohta[0], kohta[1], kohta[2])
	var oma := PackedVector2Array()
	for c: Vector2 in [r.position, r.position + Vector2(r.size.x, 0), r.end, r.position + Vector2(0, r.size.y)]:
		oma.append(g._cam.unproject_position(g.to_global(Lippu.metreina(c))))
	var b := Rect2(oma[0], Vector2.ZERO).expand(oma[1]).expand(oma[2]).expand(oma[3])
	var ruudut := {}
	var syva := 0.0
	for p: Vector3 in Pose.limb_points(g._omat.hahmo, g, Mitat._luut(lr) + ["lowerarm" + lr]):
		syva = maxf(syva, -p.y if p.z < 0.23 else 0.0)
		var q: Vector2 = g._cam.unproject_position(g.to_global(p))
		if b.has_point(q):
			ruudut[Vector2i(((q - b.position) / b.size * 6.0).floor())] = true
	return [syva, ruudut.size() / 36.0]


const PAIKAT := [[0, 0, 0], [0, 4, 0], [1, 2, 2], [2, 0, 4], [2, 4, 4]]


func _hae() -> void:
	_peli()
	await _frames(6)
	g.set_process(false)
	var h: Node3D = g._omat.hahmo
	var l := []
	var akselit := [Vector3(0.65, 1.0, 0.2), Vector3(0.65, 1.0, 0.0), Vector3(0.5, 1.0, 0.25), Vector3(0.8, 1.0, 0.2), Vector3(0.45, 1.0, 0.1)]
	for kaanto in 2:
		var pohja: Dictionary = g.tee_ote("tussi", 0.0, kaanto, 0.0)
		for ai in akselit.size():
			g.tussi_akseli = akselit[ai]
			for yi in 12:
				g.tussi_kierto = yi * TAU / 12.0
				for i in range(0, 24, 2):
					var o := pohja.duplicate()
					o.kasi = _kierra(pohja.kasi, i)
					for ky: Vector3 in [Vector3(1, 0.1, 0.1), Vector3(0.9, 0.5, 0.1), Vector3(0.9, -0.4, 0.2)]:
						o.kyynar = ky
						var virhe := 0.0
						for q: Array in PAIKAT:
							_asetu("kortti")
							var tf: Transform3D = g.tussi_kehys(Lippu.piste(q[0], q[1], q[2]) + Vector3(0, 0.0016, 0))
							g._omat.paivita(g.kumarrus, {"_r": [o, tf]})
							h.refresh_pose()
							virhe = maxf(virhe, _virhe("_r", o, tf))
							if virhe > 0.9:
								break
						if virhe < 0.9:
							l.append([virhe, kaanto, ai, yi, i, ky, o.duplicate()])
	l.sort_custom(func(x: Array, y: Array) -> bool: return x[0] < y[0])
	print("KG tussi: %d kelvollista" % l.size())
	if l.is_empty():
		return
	var hyvat := []
	l = l.filter(func(q: Array) -> bool: return q[0] < maxf(0.40, float(l[0][0]) + 0.1))
	for j in range(0, l.size(), maxi(1, l.size() / 260)):
		var q: Array = l[j]
		g.tussi_akseli = akselit[q[2]]
		g.tussi_kierto = q[3] * TAU / 12.0
		var syva := 0.0
		var peitto := 0.0
		for p: Array in PAIKAT:
			_asetu("kortti")
			g.super_kamera()
			g._omat.paivita(g.kumarrus, {"_r": [q[6], g.tussi_kehys(Lippu.piste(p[0], p[1], p[2]) + Vector3(0, 0.0016, 0))]})
			h.refresh_pose()
			var m := _haitta("_r", p)
			syva = maxf(syva, m[0])
			peitto = maxf(peitto, m[1])
		hyvat.append([q[0] * 2.0 + peitto * 4.0 + maxf(0.0, syva - 0.001) * 120.0, q[0], peitto, syva * 1000.0] + q.slice(1))
	hyvat.sort_custom(func(x: Array, y: Array) -> bool: return x[0] < y[0])
	for q: Array in hyvat.slice(0, 10):
		print("KG   virhe %.2f peitto %.2f läpi %.1f mm kääntö %d akseli %d rungon ympäri %d/12 kierto %d/24 kyynär %s" % q.slice(1, 9))
	for j in mini(4, hyvat.size()):
		var q: Array = hyvat[j * (1 if hyvat.size() < 12 else 3)]
		g.tussi_akseli = akselit[q[5]]
		g.tussi_kierto = q[6] * TAU / 12.0
		for p: Array in [PAIKAT[0], PAIKAT[2], PAIKAT[4]]:
			_asetu("kortti")
			var tf: Transform3D = g.tussi_kehys(Lippu.piste(p[0], p[1], p[2]) + Vector3(0, 0.0016, 0))
			g._tussi.transform = tf
			g._omat.paivita(g.kumarrus, {"_r": [q[9], tf]})
			g.super_kamera()
			await _snap("hae_%d_%d%d%d" % [j, p[0], p[1], p[2]])


## Ote kierrettynä otekohdan ympäri rungon X-akselilla (kierto i/24).
func _kierra(kasi: Transform3D, i: int) -> Transform3D:
	var at: Vector3 = g.OTTEET.tussi[1]
	return Transform3D(Basis(), at) * Transform3D(Basis(Vector3.RIGHT, i * TAU / 24.0), Vector3.ZERO) * Transform3D(Basis(), -at) * kasi


var _kyynar := Vector3(0.7, -0.6, 0.3)


## Lepäävän käden sovitus pöytään: koordinaattihaku lepokasi-arvoille, hinta = kämmenen kannan ja sormenpäiden etäisyys pinnasta.
func _lepohinta(tulosta := false) -> float:
	var h: Node3D = g._omat.hahmo
	var o: Dictionary = g.tee_ote("lepo", NAN, -1, NAN, _kyynar, "_l")
	var tf: Transform3D = g.lepokehys(Vector3(g.lepokasi.x, 0, g.lepokasi.z), g.lepokasi.kaanto)
	g._omat.paivita(g.kumarrus, {"_l": [o, tf]})
	h.refresh_pose()
	var hinta := _virhe("_l", o, tf) * 3.0
	var rivi := "virhe %.2f" % _virhe("_l", o, tf)
	for osa: Array in [["kämmen", ["hand_l"]], ["etu", ["index_03_l"]], ["keski", ["middle_03_l"]], ["nimetön", ["ring_03_l"]], ["pikku", ["pinky_03_l"]], ["peukalo", ["thumb_03_l"]],
			["muut", ["index_01_l", "index_02_l", "middle_01_l", "middle_02_l", "ring_01_l", "ring_02_l", "pinky_01_l", "pinky_02_l", "thumb_01_l", "thumb_02_l"]], ["varsi", ["lowerarm_l"]]]:
		var lo := INF
		for p: Vector3 in Pose.limb_points(h, g, osa[1]):
			if p.z < 0.23:
				lo = minf(lo, p.y)
		rivi += "  %s %.1f" % [osa[0], lo * 1000.0]
		var tavoite := 0.0022 if osa[0] in ["etu", "keski", "nimetön", "pikku"] else 0.0010  # sormet lipun päällä
		hinta += maxf(0.0, tavoite - lo) * 500.0
		if not osa[0] in ["muut", "varsi"]:
			hinta += maxf(0.0, lo - tavoite - 0.001) * (120.0 if osa[0] != "peukalo" else 40.0)
	if tulosta:
		print("KG lepo hinta %.2f %s: %s" % [hinta, g.lepokasi, rivi])
	return hinta


func _hae_lepo() -> void:
	_peli()
	await _frames(6)
	g.set_process(false)
	_asetu("kortti")
	var alku: Dictionary = g.lepokasi.duplicate()
	var kaikki := []
	var ky := Vector3(0.9, 0.1, 0.2)
	_kyynar = ky
	for a: Array in [[-0.25, 0.0, 0.3], [-0.25, 0.2, 0.7], [-0.12, 0.05, 0.5], [-0.12, 0.3, 0.9], [0.0, 0.0, 0.2], [0.0, 0.3, 1.0], [-0.35, 0.1, 0.5]]:
		g.lepokasi = alku.duplicate()
		g.lepokasi.kallistus = a[0]
		g.lepokasi.nokka = a[1]
		g.lepokasi.sormet = a[2]
		kaikki.append([_sovita_lepo(), ky, g.lepokasi])
	kaikki.sort_custom(func(x: Array, y: Array) -> bool: return x[0] < y[0])
	_kyynar = kaikki[0][1]
	g.lepokasi = kaikki[0][2]
	print("KG lepo kyynär %s" % _kyynar)
	_lepohinta(true)
	g.super_kamera()
	await _snap("lepo")


func _sovita_lepo() -> float:
	var askel := {"korkeus": 0.006, "nokka": 0.12, "kallistus": 0.10, "sormet": 0.15, "peukalo": 0.25}
	var paras := _lepohinta()
	for kierros in 14:
		var parani := false
		for k: String in askel:
			for s: float in [1.0, -1.0]:
				var ennen: float = g.lepokasi[k]
				g.lepokasi[k] = ennen + s * float(askel[k])
				var x := _lepohinta()
				if x < paras - 0.001:
					paras = x
					parani = true
					break
				g.lepokasi[k] = ennen
		if not parani:
			for k: String in askel:
				askel[k] = float(askel[k]) * 0.5
	return _lepohinta(true)


## Vartalon paikka valitulle tussiotteelle: virhe, läpimeno ja peitto pahimmassa ruudussa, kärki paperissa ja koholla.
func _hae_hartiat() -> void:
	_peli()
	await _frames(6)
	g.set_process(false)
	var h: Node3D = g._omat.hahmo
	_asetu("kortti")
	g.super_kamera()
	var l := []
	var vasen: Dictionary = g._ote("lepo", "_l")
	var vtf: Transform3D = g.lepokehys(Vector3(g.lepokasi.x, 0, g.lepokasi.z), g.lepokasi.kaanto)
	for ky: Vector3 in [Vector3(0.9, -0.4, 0.2), Vector3(1.0, 0.0, 0.1), Vector3(0.8, -0.7, 0.2)]:
		var o: Dictionary = g.tee_ote("tussi", NAN, -1, NAN, ky)
		for seuraa: float in [0.8, 1.2, 1.6, 2.0]:
			g.tussi_seuraa = seuraa
			for x: float in [-0.10, -0.06, -0.03, 0.0]:
				for y: float in [0.04, 0.07, 0.10]:
					for z: float in [0.0, 0.04, 0.08]:
						g._omat.siirto = Vector3(x, y, z)
						var virhe := 0.0
						for q: Array in PAIKAT:
							for ylos: float in [0.0, 0.020]:
								var tf: Transform3D = g.tussi_kehys(Lippu.piste(q[0], q[1], q[2]) + Vector3(0, 0.0016 + ylos, 0))
								g._omat.paivita(g.kumarrus, {"_l": [vasen, vtf], "_r": [o, tf]})
								h.refresh_pose()
								virhe = maxf(virhe, _virhe("_r", o, tf))
							if virhe > 0.5:
								break
						if virhe <= 0.5:
							l.append([virhe, ky, seuraa, Vector3(x, y, z), o])
	l.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	print("KG hartiat: %d kelvollista" % l.size())
	var hyvat := []
	for q: Array in l.slice(0, 60):
		g.tussi_seuraa = q[2]
		g._omat.siirto = q[3]
		var syva := 0.0
		var peitto := 0.0
		for p: Array in PAIKAT:
			g._omat.paivita(g.kumarrus, {"_l": [vasen, vtf], "_r": [q[4], g.tussi_kehys(Lippu.piste(p[0], p[1], p[2]) + Vector3(0, 0.0016, 0))]})
			h.refresh_pose()
			var m := _haitta("_r", p)
			syva = maxf(syva, m[0])
			peitto = maxf(peitto, m[1])
			syva = maxf(syva, _haitta("_l", p)[0])
		hyvat.append([q[0] * 2.0 + peitto * 3.0 + maxf(0.0, syva - 0.001) * 120.0, q[0], peitto, syva * 1000.0, q[1], q[2], q[3]])
	hyvat.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	for q: Array in hyvat.slice(0, 12):
		print("KG   virhe %.2f peitto %.2f läpi %.1f mm kyynär %s seuraa %.1f hartiat %s" % q.slice(1))


## Lippua vetävä vasen käsi: virhe ja käden ja hihan läpimeno koko reitillä.
func _hae_veto() -> void:
	_peli()
	await _frames(6)
	g.set_process(false)
	var h: Node3D = g._omat.hahmo
	_asetu("kortti")
	g._omat.siirto = g.HARTIAT
	g.super_kamera()
	var o_r: Dictionary = g._ote("tussi", "_r")
	var tr: Transform3D = g.tussi_kehys(Vector3(0.265, 0.0256, 0.055))
	var l := []
	for ky: Vector3 in [Vector3(0.9, 0.1, 0.2), Vector3(1.0, 0.8, 0.0), Vector3(0.5, 1.0, 0.0), Vector3(1.0, 0.4, -0.3)]:
		var o: Dictionary = g.tee_ote("veto", NAN, -1, NAN, ky, "_l")
		for a: Vector3 in [Vector3(-0.185, 0.003, 0.10), Vector3(-0.21, 0.003, 0.05), Vector3(-0.19, 0.003, 0.0)]:
			for b: Vector3 in [Vector3(-0.30, 0.04, 0.42), Vector3(-0.42, 0.05, 0.30), Vector3(-0.52, 0.03, 0.14)]:
				for ka: float in [-0.6, -0.2, 0.2]:
					for kb: float in [-0.5, 0.0, 0.5]:
						for nokka: float in [0.05, 0.3]:
							g.veto = {"a": a, "b": b, "ka": ka, "kb": kb, "nokka": nokka, "kyynar": ky}
							var virhe := 0.0
							for i in 6:
								var tf: Transform3D = g.vetokehys(i / 5.0)
								g._omat.paivita(g.kumarrus, {"_l": [o, tf], "_r": [o_r, tr]})
								h.refresh_pose()
								virhe = maxf(virhe, _virhe("_l", o, tf))
								if virhe > 0.6:
									break
							if virhe <= 0.6:
								l.append([virhe, g.veto.duplicate(), o])
	l.sort_custom(func(x: Array, y: Array) -> bool: return x[0] < y[0])
	print("KG veto: %d kelvollista" % l.size())
	var hyvat := []
	for j in range(0, l.size(), maxi(1, l.size() / 120)):
		g.veto = l[j][1]
		var syva := 0.0
		for i in 6:
			g._omat.paivita(g.kumarrus, {"_l": [l[j][2], g.vetokehys(i / 5.0)], "_r": [o_r, tr]})
			h.refresh_pose()
			for p: Vector3 in Pose.limb_points(h, g, Mitat._luut("_l") + ["lowerarm_l"]):
				if p.z < 0.23 and p.y > -0.1 and p.x > -0.62:
					syva = maxf(syva, -p.y)
		hyvat.append([l[j][0] + maxf(0.0, syva - 0.001) * 150.0, l[j][0], syva * 1000.0, l[j][1]])
	hyvat.sort_custom(func(x: Array, y: Array) -> bool: return x[0] < y[0])
	for q: Array in hyvat.slice(0, 10):
		print("KG   virhe %.2f läpi %.1f mm %s" % q.slice(1))


# --- Koko ilta ----------------------------------------------------------------------------------------------------------------------------

var pahin := {}  # "vaihe avain_käsi" -> [virhe mm, rajattuja, selite]
var lapi := {}
var _mitta_i := 0
var _edellinen := {}


func _vaiheet() -> void:
	_peli()
	var ajo: RefCounted = Ajo.new(g)
	var alkuun := Time.get_ticks_msec()
	if _arg("--kuvat", "1") == "1":
		ajo.kuva = _snap
	ajo.ruutu = _mittaa
	await _frames(30)
	var vo := _arg("--voitot", "1,0").split(",")
	await ajo.pelaa([vo[0] == "1", vo[1] == "1"], _arg("--huono", "1") == "1")
	for v: String in ajo.viat:
		_ok(false, v)
	_ok(ajo.loppu, "ilta loppui")
	print("KG tulos %s, seinäaika %.1f s" % [g.tulos(), (Time.get_ticks_msec() - alkuun) / 1000.0])
	_ok(g.tulos().voitot == [vo[0] == "1", vo[1] == "1"], "voitot %s" % [g.tulos().voitot])
	for k: String in pahin:
		print("KG käsi %-24s virhe %5.1f mm, rajattuja %d (%s)" % [k, pahin[k][0], pahin[k][1], pahin[k][2]])
		if not "pois" in k:
			_ok(float(pahin[k][0]) < 12.0, "käsi yltää: " + k)
	for k: String in lapi:
		print("KG läpi %-24s %5.1f mm %s" % [k, lapi[k][0] * 1000.0, lapi[k][1]])
		_ok(float(lapi[k][0]) < 0.004, "ei läpimenoa: " + k)


## Pinnat laatikoina pelin kehyksessä (keskipiste, koko).
const LAATIKOT := [["pöytä", Vector3(0, -0.05, -0.03), Vector3(3.0, 0.1, 0.52)], ["kuppi", Vector3(-0.392, 0.035, -0.140), Vector3(0.07, 0.07, 0.07)],
	["asetti", Vector3(-0.392, 0.008, -0.140), Vector3(0.11, 0.014, 0.11)], ["peikko", Vector3(-0.262, 0.035, -0.130), Vector3(0.035, 0.07, 0.03)],
	["korkki", Vector3(0.262, 0.014, -0.105), Vector3(0.026, 0.028, 0.026)], ["hylly", Vector3(0, 0.23, -0.35), Vector3(3.0, 0.03, 0.20)]]


func _mittaa() -> void:
	_mitta_i += 1
	if g._omat == null or g._done:
		return
	var h: Node3D = g._omat.hahmo
	for lr: String in ["_l", "_r"]:
		if not g._omat._tyokalut.has(lr):
			continue
		var l: Dictionary = g._liuku[lr]
		var k := "%s %s%s" % [g._vaihe, l.avain, lr]
		var v: float = g._omat.virhe(lr, g._omat._tyokalut[lr]) * 1000.0
		if not pahin.has(k):
			pahin[k] = [0.0, 0, ""]
		# Luut ovat edellisen ruudun asennossa: mitataan vain, kun kohde on lähes paikallaan
		var kohde: Vector3 = (g._omat._tyokalut[lr][1] as Transform3D).origin
		var liikkuu: bool = kohde.distance_to(_edellinen.get(lr, Vector3.INF)) > 0.002
		_edellinen[lr] = kohde
		if v > 8.0 and lr == "_r" and _arg("--tutki", "0") == "1":
			print("KG TUTKI %s vt %.2f virhe %.1f kohde %s liikkuu %s leimaus %.2f runko %s rajat %d" % [g._vaihe, g._vt, v, kohde.snapped(Vector3.ONE * 0.001), liikkuu, g._leimaus, h.position.snapped(Vector3.ONE * 0.001), h.nivel_korjaukset])
		if v > pahin[k][0] and l.t > 0.12 and not liikkuu:
			pahin[k][0] = v
			pahin[k][2] = "t %.2f, vaihe %.2f" % [l.t, g._vt]
		pahin[k][1] = maxi(pahin[k][1], int(h.nivel_korjaukset))
		if _mitta_i % 12 != 0:
			continue
		for osa: Array in [["käsi", Mitat._luut(lr)], ["varsi", ["lowerarm" + lr, "upperarm" + lr]]]:
			for p: Vector3 in Pose.limb_points(h, g, osa[1]):
				for q: Array in LAATIKOT:
					var d := (p - (q[1] as Vector3)).abs() - (q[2] as Vector3) * 0.5
					var s := -maxf(d.x, maxf(d.y, d.z))
					if s > 0.0015 and s > float(lapi.get(k + " " + osa[0], [0.0])[0]):
						lapi[k + " " + osa[0]] = [s, "%s, kohta %s, t %.2f, vaihe %.2f" % [q[0], p.snapped(Vector3.ONE * 0.001), l.t, g._vt]]
	if _mitta_i % 12 == 0 and g._omat._tyokalut.size() == 2:
		var r := Mitat.lapi(h, g)
		if r > 0.002 and r > float(lapi.get("kädet " + g._vaihe, [0.0])[0]):
			lapi["kädet " + g._vaihe] = [r, "ristissä, vaihe %.2f" % g._vt]


func _solids(n: String, ketka: Array) -> void:
	for h: Node3D in ketka:
		_ok(Asento.solids(h, halli, 1.6) == 0, "%s: %s ei mene kappaleiden läpi" % [n, h.name])


func _kiinteat() -> void:
	await _frames(40)
	for n: String in halli.pelaajat:
		halli.pelaajat[n].name = n
	halli.kuuluttaja.name = "Kuuluttaja"
	halli.emanta.name = "Emäntä"
	var kaikki: Array = halli.pelaajat.values() + [halli.kuuluttaja, halli.emanta]
	_solids("lepo", kaikki)
	for n: String in halli.pelaajat:
		halli.leimaa(n)
	halli.nosta(34)
	await get_tree().create_timer(0.28).timeout
	_solids("leima ja pallo", kaikki)
	for n: String in ["Eila", "Martta"]:
		halli.voittaja = n
		halli.katsokaa((halli.pelaajat[n] as Node3D).position + Vector3(0, 0.75, 0), 1.0, n)
		var hp: Vector3 = halli.pelaajat[n].position
		for i in 6:
			await get_tree().create_timer(0.10).timeout
			await _kuva("nousu_%s_%d" % [n, i], hp + Vector3(0.75, 1.45, -1.35), hp + Vector3(0.05, 1.02, -0.1), 48.0)
		halli.voittaja = ""
		halli.katsokaa(Vector3.ZERO, 0.0)
		await get_tree().create_timer(0.8).timeout
	for n: String in ["Raili", "Eila", "Martta", ""]:
		halli.emanta_kotiin()
		halli.voittaja = n
		var laji := "kahvi" if n != "Eila" else "kortti"
		var valmis := [false]
		halli.tuo_palkinto(laji, n, func() -> void: valmis[0] = true)
		while halli._ojennus < 0.0:
			await _frames(1)
		var p: Vector3 = halli.emanta.position
		var kohti: Vector3 = halli.reitti(n)[1]
		var sivu := Vector3(kohti.x - p.x, 0, kohti.z - p.z).normalized().cross(Vector3.UP)
		await _kuva("tuo_%s_kanto" % (n if n != "" else "oma"), p + sivu * 1.5 + Vector3(0, 1.35, 0) + (kohti - p) * 0.4, p + Vector3(0, 0.95, 0) + (kohti - p) * 0.3, 52.0)
		while halli._ojennus < 0.80:
			await _frames(1)
		_solids("ojennus " + n, [halli.emanta] + ([halli.pelaajat[n]] if n != "" else []))
		await _kuva("tuo_%s_ojennus" % (n if n != "" else "oma"), p + sivu * 1.5 + Vector3(0, 1.35, 0) + (kohti - p) * 0.4, p + Vector3(0, 0.95, 0) + (kohti - p) * 0.3, 52.0)
		while not valmis[0]:
			await _frames(1)
		await _kuva("tuo_%s_valmis" % (n if n != "" else "oma"), p + sivu * 1.5 + Vector3(0, 1.35, 0) + (kohti - p) * 0.4, p + Vector3(0, 0.95, 0) + (kohti - p) * 0.3, 52.0)
