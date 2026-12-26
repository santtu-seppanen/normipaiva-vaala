extends Node3D
## Hedelmäpeli (scripts/hedelmapeli_game.gd) ja sen kone (scripts/potti_kone.gd) hämärässä baarin nurkassa ilman koko maailmaa.
## aja.sh tscn tools/testit/hedelma_kuvat.tscn -- --osa=malli
##   hae: sormen ja kouran otteet nivelrajoissa ja koneen pintaa vasten; --nappi=pelaa rajaa.
##   poiminta: oikean käden asento kolikon noukkimiseen kämmeneltä niin, etteivät kädet mene toistensa läpi.
##   koura: käden reitti kouruun, hartioiden siirto ja kyynärpää. maksu: voitonmaksun napin asento.
##   otteet: jokainen ote koko hengitysliikkeen ajalta (olkapää liikkuu n. 3 cm): virhe, nivelrajat ja vartalon läpimenon korjaus.
##   vaiheet: kuva jokaisesta vaiheesta (raha, panos, pyöritys, lukitus, voitto, tuplaus, voitonmaksu, kahmaisu).
##   viat: rahojen täsmääminen, rahan loppuminen, lukituksen säännöt, tuplaus, lopetus kesken.
##   tilasto: palautusprosentti pelin omilla nauhoilla ja säännöillä.
##   malli: kone edestä, kulmista ja lähikuvina (paneeli, rullat, konsoli, kouru), valot, pyörivät rullat ja lepotila.

const Kone := preload("res://scripts/potti_kone.gd")
const M := preload("res://scripts/potti_mitat.gd")
const Peli := preload("res://scripts/hedelmapeli_game.gd")
const Voitot := preload("res://scripts/hedelma_voitot.gd")
const Mitat := preload("res://tools/testit/kasi_mitat.gd")
const Looks := preload("res://scripts/looks.gd")
const Pose := preload("res://scripts/pose.gd")
const B := preload("res://scripts/build.gd")

var out := "user://hedelma"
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
	await load("res://tools/testit/ruutu.gd").kuva(self, out.path_join("hp_%s.png" % nimi))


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
	_huone()
	kone = Kone.rakenna(self)
	match _arg("--osa", "malli"):
		"malli":
			await _malli()
		"hae":
			await _hae()
		"maksu":
			await _maksu()
		"otteet":
			await _otteet_kaikki()
		"koura":
			await _koura()
		"poiminta":
			await _poiminta()
		"vaiheet":
			await _vaiheet()
		"viat":
			await _viat()
		"tilasto":
			_tilasto()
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


const ASEMAT := {"edesta": [Vector3(0, 0.95, 2.6), Vector3(0, 0.88, 0.2), 42.0], "viisto": [Vector3(1.45, 1.6, 1.75), Vector3(0, 0.9, 0.2), 46.0],
	"vasen": [Vector3(-1.4, 1.5, 1.6), Vector3(0, 0.95, 0.2), 46.0], "peli": [Vector3(0, 1.62, 1.12), Vector3(0, 1.38, 0.36), 50.0],
	"rullat": [Vector3(-0.01, 1.42, 0.78), Vector3(-0.01, 1.29, 0.4), 45.0], "taulu": [Vector3(-0.1, 1.65, 0.72), Vector3(-0.1, 1.55, 0.32), 45.0],
	"naytot": [Vector3(0.16, 1.64, 0.66), Vector3(0.16, 1.56, 0.32), 40.0], "konsoli": [Vector3(0.05, 1.42, 0.86), Vector3(0.05, 1.15, 0.47), 45.0],
	"rako": [Vector3(0.22, 1.38, 0.62), Vector3(0.18, 1.29, 0.4), 34.0], "kouru": [Vector3(0.1, 0.95, 0.95), Vector3(0.1, 0.58, 0.42), 40.0],
	"kylki": [Vector3(1.1, 1.3, 0.62), Vector3(0.28, 1.25, 0.35), 40.0], "ylaviisto": [Vector3(-0.55, 2.15, 1.25), Vector3(0, 1.4, 0.3), 45.0]}


func _malli() -> void:
	var t := 0
	for mi: MeshInstance3D in (kone.solmu as Node3D).find_children("*", "MeshInstance3D", true, false):
		for i in mi.mesh.get_surface_count():
			var ix: Variant = mi.mesh.surface_get_arrays(i)[Mesh.ARRAY_INDEX]
			t += (ix.size() if ix != null else mi.mesh.surface_get_arrays(i)[Mesh.ARRAY_VERTEX].size()) / 3
	print("KG kolmioita %d, pintoja %d" % [t, (kone.runko as MeshInstance3D).mesh.get_surface_count()])
	var ab: AABB = (kone.runko as MeshInstance3D).mesh.get_aabb()
	_ok(ab.position.z >= -0.001 and ab.position.y >= -0.001, "kone ei mene seinään eikä lattiaan (%s)" % ab)
	Kone.lepo(kone, false)
	Kone.luku(kone, "pelit", 12)
	Kone.luku(kone, "voitto", 40)
	Kone.luku(kone, "nro", 8)
	Kone.valot(kone, {"linja0": 1.0, "linja1": 1.0, "linja2": 1.0, "ruutu0": 1.0, "ruutu1": 1.0, "ruutu2": 1.0, "kello": 0.8, "suuri": 1.0})
	Kone.nappi(kone, "pelaa", 0.0, 1.0)
	Kone.nappi(kone, "maksu", 0.0, 1.0)
	(kone.linjat[0] as Node3D).visible = true
	(kone.linjat[3] as Node3D).visible = true
	for k: String in ASEMAT:
		cam.fov = ASEMAT[k][2]
		cam.look_at_from_position(ASEMAT[k][0], ASEMAT[k][1])
		await _frames(3)
		await _snap("malli_" + k)
	# Pyörivät rullat eri vauhdeissa ja lepotila.
	for l: Node3D in kone.linjat:
		l.visible = false
	for i in 3:
		Kone.rulla(kone, i, 3.3 + i, [0.0, 0.25, 0.9][i])
	cam.fov = ASEMAT.rullat[2]
	cam.look_at_from_position(ASEMAT.rullat[0], ASEMAT.rullat[1])
	await _frames(3)
	await _snap("malli_pyorii")
	Kone.lepo(kone, true)
	cam.fov = ASEMAT.peli[2]
	cam.look_at_from_position(ASEMAT.peli[0], ASEMAT.peli[1])
	await _frames(3)
	await _snap("malli_lepo")


# --- Peli -------------------------------------------------------------------------------------------------------------

var g: Node3D
var isanta: Node3D
var vieras: Node3D
var loppu := {}


func _peli(rahat := 23.0) -> void:
	g = Peli.new()
	if isanta != null:
		g.isanta = {"nimi": "Isäntä", "solmu": isanta}
		g.huutelijat = [{"nimi": "Elsa", "paikka": vieras.global_position + Vector3(0, 1.5, 0), "mista": ""}]
	g.kone = kone
	g.money = rahat
	g.testi_alas = 0
	(kone.solmu as Node3D).add_child(g)
	loppu = {}
	var x := g
	g.finished.connect(func() -> void:
		loppu = {"money": x.money}
		g = null)


## Käden pisteiden syvyys koneen sisällä (m): paneelin, konsolin ja alakaapin pinnat.
func _sisalla(lr := "_r", ilman := []) -> float:
	var luut := ["hand" + lr, "lowerarm" + lr]
	for so: String in ["thumb", "index", "middle", "ring", "pinky"]:
		for q in ["01", "02", "03"]:
			if not so + q in ilman:
				luut.append("%s_%s%s" % [so, q, lr])
	var pahin := 0.0
	for p: Vector3 in Pose.limb_points(g._omat.hahmo, g, luut):
		if absf(p.x) > Kone.LEV / 2.0 or p.y > Kone.YLA:
			continue
		var a: Vector3 = Kone.PB.transposed() * (p - Kone.P0)
		var b: Vector3 = Kone.KB.transposed() * (p - Kone.K0)
		if a.y > 0.0 and a.z < 0.0:
			pahin = maxf(pahin, -a.z)
		elif a.y <= 0.0 and p.y > 1.03 and b.z < 0.0 and b.y > -M.KS:
			pahin = maxf(pahin, minf(-b.z, 0.523 - p.z))
		elif p.y <= 1.03 and p.z < Kone.ZF:  # etulevy ja kourun pohja: matka aukon reunasta
			var au := Vector2(p.x, p.y).clamp(Kone.AUKKO.position, Kone.AUKKO.end)
			pahin = maxf(pahin, minf(Kone.ZF - p.z, au.distance_to(Vector2(p.x, p.y))))
	return pahin


## Sormenpään (etusormen kärkijaos) pienin etäisyys napin pinnasta (m, − = pinnan sisällä).
func _sormen_rako(nappi: String) -> float:
	var tf := Kone.napin_tf(nappi)
	var d := INF
	for p: Vector3 in Pose.limb_points(g._omat.hahmo, g, ["index_03_r"]):
		d = minf(d, tf.basis.z.dot(p - tf.origin))
	return d


func _virhe(o: Dictionary, tf: Transform3D) -> float:
	var h: Node3D = g._omat.hahmo
	var x: Transform3D = h.transform.affine_inverse() * tf * (o.kasi as Transform3D)
	var sk: Skeleton3D = h.skeleton
	var nyt: Basis = (h.model.transform * sk.transform * sk.get_bone_global_pose(sk.find_bone("hand_r"))).basis.orthonormalized()
	return g._omat.virhe("_r", [o, tf]) * 10.0 + nyt.get_rotation_quaternion().angle_to(x.basis.orthonormalized().get_rotation_quaternion()) + 0.01 * float(h.nivel_korjaukset)


func _nojaus() -> float:
	var h: Node3D = g._omat.hahmo
	return (h.transform * (g._omat._olat["_r"] as Vector3)).distance_to(g._omat.olka("_r", g.eye, 0.08))


func _asetu(kulma: String) -> void:
	g._silma = Peli.RAJAUS[kulma][0]
	g._katsekohde = Peli.RAJAUS[kulma][1]
	g.eye = g._silma
	g._omat.siirto = Peli.HARTIAT.get(kulma, Peli.HARTIAT_MUUT)
	g._yaw = PI


func _hae() -> void:
	_peli()
	await _frames(3)
	g.set_process(false)
	var h: Node3D = g._omat.hahmo
	var napit: Array = M.NAPIT.keys() if _arg("--nappi", "") == "" else _arg("--nappi", "").split(",")
	var l := []
	for lasku: float in [0.1, 0.25, 0.4, 0.55, 0.7]:
		for kierre: float in [-0.7, -0.45, -0.2, 0.05, 0.3]:
			g.sormi_lasku = lasku
			g.sormi_kierre = kierre
			for ky: Vector3 in [Vector3(0.6, -0.8, 0.2), Vector3(1, 0.1, 0.1), Vector3(0.9, -0.4, 0.2), Vector3(0.3, -1, 0.1), Vector3(0.7, -0.7, 0.3)]:
				var o: Dictionary = g.tee_ote("osoitus")
				o.kyynar = ky
				var virheet := []
				for k: String in napit:
					_asetu("kone" if k == "pelaa" else "rullat" if k.begins_with("l") else "maksu" if k == "maksu" else "tuplaus")
					var tf: Transform3D = g._sormi_tf(k, 0.0)
					g._omat.paivita(0.08, {"_r": [o, tf]})
					h.refresh_pose()
					virheet.append(_virhe(o, tf) + _nojaus() * 4.0)
				l.append([virheet.max(), lasku, kierre, ky, virheet])
	l.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	for q: Array in l.slice(0, 6):
		print("KG osoitus pahin %.2f lasku %.2f kierre %.2f kyynär %s napeittain %s" % [q[0], q[1], q[2], q[3], q[4].map(func(v: float) -> String: return "%.2f" % v)])
	g.sormi_lasku = l[0][1]
	g.sormi_kierre = l[0][2]
	var o: Dictionary = g.tee_ote("osoitus")
	o.kyynar = l[0][3]
	for k: String in napit:
		_asetu("kone" if k == "pelaa" else "rullat" if k.begins_with("l") else "maksu" if k == "maksu" else "tuplaus")
		g._omat.paivita(0.08, {"_r": [o, g._sormi_tf(k, 0.0)]})
		h.refresh_pose()
		print("KG nappi %s: sormenpää pinnasta %.1f mm, käsi koneen sisällä %.1f mm" % [k, _sormen_rako(k) * 1000.0, _sisalla("_r", ["index03"]) * 1000.0])
		g.super_kamera()
		await _snap("hae_" + k)
	# Raha rakoon ja koura kouruun: kierto, kääntö ja kyynärpää.
	var kohteet := {"raha": ["raha", [Transform3D(Kone.PB, Kone.rako() + Kone.PB.z * 0.03), Transform3D(Kone.PB, Kone.rako() + Kone.PB.z * 0.006)]],
		}
	for malli: String in kohteet:
		_asetu(kohteet[malli][0])
		l = []
		for kall: float in [0.0, 0.6, 1.2]:
			for kaanto in 2:
				var pohja: Dictionary = g.tee_ote(malli, 0.0, kaanto, kall)
				for i in 24:
					var at: Vector3 = Peli.OTTEET[malli][1]
					var q := pohja.duplicate()
					q.kasi = Transform3D(Basis(Vector3.RIGHT, i * TAU / 24.0), at) * Transform3D(Basis(), -at) * (pohja.kasi as Transform3D)
					for ky: Vector3 in [Vector3(0.6, -0.8, 0.2), Vector3(1, 0.1, 0.1), Vector3(0.9, -0.4, 0.2), Vector3(0.3, -1, 0.1)]:
						q.kyynar = ky
						var pahin := 0.0
						for tf: Transform3D in kohteet[malli][1]:
							g._omat.paivita(0.08, {"_r": [q, tf]})
							h.refresh_pose()
							pahin = maxf(pahin, _virhe(q, tf) + _nojaus() * 4.0)
							if pahin > 1.0:
								break
						if pahin < 1.0:
							l.append([pahin, kall, kaanto, i, ky])
		l.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
		var hyvat := []
		for q: Array in l.slice(0, 40):
			var o2: Dictionary = g.tee_ote(malli, q[3], q[2], q[1], q[4])
			var sis := 0.0
			for tf: Transform3D in kohteet[malli][1]:
				g._omat.paivita(0.08, {"_r": [o2, tf]})
				h.refresh_pose()
				sis = maxf(sis, _sisalla())
			hyvat.append([q[0] + sis * 40.0, q[0], sis * 1000.0] + q.slice(1))
		hyvat.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
		print("KG ote %s: %d kelvollista" % [malli, l.size()])
		for q: Array in hyvat.slice(0, 4):
			print("KG   virhe %.2f sisällä %.1f mm kallistus %.1f kääntö %d kierto %d kyynär %s" % q.slice(1))
		if not hyvat.is_empty():
			var q: Array = hyvat[0]
			g._omat.paivita(0.08, {"_r": [g.tee_ote(malli, q[5], q[4], q[3], q[6]), kohteet[malli][1][0]]})
			g.super_kamera()
			await _snap("hae_" + malli)


## Suurin [virhe (m), kiertymä (rad), rajattuja niveliä, läpimenon korjauksia, syvyys koneessa (m), nojaus (m)] Idle-animaation vaiheissa.
func _hengittaen(o: Dictionary, tf: Transform3D, ilman := []) -> Array:
	var h: Node3D = g._omat.hahmo
	var pahin := [0.0, 0.0, 0, 0, 0.0, 0.0]
	var pit: float = h.anim.current_animation_length
	for i in 5:
		h.anim.seek(pit * i / 5.0, true)
		g._omat.paivita(0.08, {"_r": [o, tf]})
		h.refresh_pose()
		var v: float = g._omat.virhe("_r", [o, tf])
		var a := [v, _virhe(o, tf) - v * 10.0 - 0.01 * h.nivel_korjaukset, h.nivel_korjaukset, h.lapimeno_korjaukset, _sisalla("_r", ilman), _nojaus()]
		for k in 6:
			pahin[k] = maxf(pahin[k], a[k])
	return pahin


func _otteet_kaikki() -> void:
	_peli()
	await _frames(3)
	g.set_process(false)
	var l := []
	for k: String in M.NAPIT:
		l.append([k, "kone" if k == "pelaa" else "rullat" if k.begins_with("l") else "maksu" if k == "maksu" else "tuplaus", "osoitus", g._sormi_tf(k, 0.0), ["index03"]])
	for k in ["pieni", "suuri"]:
		l.append([k + " (panos)", "kone", "osoitus", g._sormi_tf(k, 0.0), ["index03"]])
		l.append([k + " (rullat)", "rullat", "osoitus", g._sormi_tf(k, 0.0), ["index03"]])
	# Vasen kämmen levossa ja noukittaessa, oikea käsi napilla.
	for u: float in [0.0, 1.0]:
		_asetu("kone")
		g._vaihe = "raha" if u > 0.0 else "valmis"
		g._raha = 1
		g._raha_t = Peli.RAHA_T[0]
		g._vasen = 1.0
		var pahin := 0.0
		for i in 5:
			g._omat.hahmo.anim.seek(g._omat.hahmo.anim.current_animation_length * i / 5.0, true)
			var d := {"_l": [g._kammenote(), g._kammen_tf()], "_r": [g._ote("osoitus"), g._sormi_tf("pelaa", 0.0)]}
			if u > 0.0:
				d.erase("_r")
			g._omat.paivita(0.08, d)
			g._omat.hahmo.refresh_pose()
			pahin = maxf(pahin, g._omat.virhe("_l", d["_l"]))
		print("KG vasen kämmen %s: virhe %.1f mm" % ["noukinnassa" if u > 0.0 else "levossa", pahin * 1000.0])
		_ok(pahin < 0.01, "vasen kämmen pysyy paikallaan")
	g._vaihe = "valmis"
	l.append(["pelaa (rullat)", "rullat", "osoitus", g._sormi_tf("pelaa", 0.0), ["index03"]])
	l.append(["pelaa (jännitys)", "jannitys", "osoitus", g._sormi_tf("pelaa", 0.0), ["index03"]])
	l.append(["raha raolla", "raha", "raha", Transform3D(Kone.PB, Kone.rako() + Kone.PB.z * 0.03), []])
	l.append(["raha raossa", "raha", "raha", Transform3D(Kone.PB, Kone.rako() + Kone.PB.z * 0.006), ["index03", "thumb03"]])
	for u: float in [0.0, 0.5, 1.0, 1.5, 2.0]:
		l.append(["koura %.1f" % u, "kouru", "koura", g.koura_tf(u), []])
	for q: Array in l:
		_asetu(q[1])
		var a := _hengittaen(g._ote(q[2]), q[3], q[4])
		if a[3] > 0:  # mihin kappaleeseen käsi osuisi ilman korjausta
			const Lapi := preload("res://scripts/lapimenot.gd")
			var h: Node3D = g._omat.hahmo
			h.lapimenot = false
			for i in 5:
				h.anim.seek(h.anim.current_animation_length * i / 5.0, true)
				g._omat.paivita(0.08, {"_r": [g._ote(q[2]), q[3]]})
				h.refresh_pose()
				var ps: Dictionary = Lapi.parts(h)
				var pen: Array = Lapi._limb_pen(h.skeleton, ps, true, "_r", Lapi._obstacles(h.skeleton, ps, true, "_r"))
				print("KG   ilman korjausta %.1f mm: %s" % [pen[0] * 1000.0, pen[3]])
			h.lapimenot = true
		print("KG ote %s: virhe %.1f mm, kiertymä %.2f, niveliä rajattu %d, vartalosta irti %d, koneessa %.1f mm, nojaus %.2f m" % [q[0], a[0] * 1000.0, a[1], a[2], a[3], a[4] * 1000.0, a[5]])
		_ok(a[0] < 0.006 and a[1] < 0.15 and a[4] < 0.004, "ote %s pitää koko hengityksen ajan" % q[0])


## Voitonmaksun napin asento: sormen lasku, sivu ja kierre sekä kyynärpää.
func _maksu() -> void:
	_peli()
	await _frames(3)
	g.set_process(false)
	var h: Node3D = g._omat.hahmo
	_asetu("maksu")
	var o: Dictionary = g.tee_ote("osoitus")
	var l := []
	for lasku: float in [-0.9, -0.7, -0.5, -0.3, -0.1, 0.1, 0.3, 0.5]:
		for sivu: float in [-0.1, 0.1, 0.25, 0.4, 0.55]:
			for kierre: float in [-0.3, 0.0, 0.3, 0.6, 0.9]:
				for ky: Vector3 in [Vector3(0.9, -0.4, 0.2), Vector3(0.6, -0.8, 0.2), Vector3(0.3, -1, 0.1)]:
					g.maksu_asento = [lasku, sivu, kierre]
					o.kyynar = ky
					var tf: Transform3D = g._sormi_tf("maksu", 0.0)
					var a := _hengittaen(o, tf, ["index03"])
					l.append([a[0] * 10.0 + a[1] + a[4] * 60.0 + a[5], a[0] * 1000.0, a[1], a[2], a[3], a[4] * 1000.0, a[5], g.maksu_asento, ky])
	l.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	for q: Array in l.slice(0, 8):
		print("KG maksu %.2f virhe %.1f mm kiertymä %.2f rajattu %d irti %d koneessa %.1f mm nojaus %.2f asento %s kyynär %s" % q)
	g.maksu_asento = l[0][7]
	o.kyynar = l[0][8]
	g._omat.paivita(0.08, {"_r": [o, g._sormi_tf("maksu", 0.0)]})
	h.refresh_pose()
	print("KG sormenpää pinnasta %.1f mm" % (_sormen_rako("maksu") * 1000.0))
	g.super_kamera()
	await _snap("maksu")


## Koura kourussa: koko reitti (suulle, kolikoille, ulos) koko hengitysliikkeen ajan.
func _koura() -> void:
	_peli()
	await _frames(3)
	g.set_process(false)
	_asetu("kouru")
	g._kouru.tayta(40)
	g._kouruvalo.light_energy = 0.45
	var ote: Dictionary = g.tee_ote("koura")
	var l := []
	for siirto: Vector3 in [Vector3(-0.1, 0, -0.13), Vector3(-0.1, 0, -0.06), Vector3(0, 0, -0.06), Vector3(0, 0, -0.01), Vector3(-0.1, 0, 0.0), Vector3(0, 0.05, -0.06)]:
		g._omat.siirto = siirto
		for lasku: float in [0.3, 0.5, 0.7]:
			for sivu: float in [0.1, 0.35, 0.6]:
				for kier: float in [-0.25, 0.0, 0.25]:
					for ky: Vector3 in [Vector3(0.6, -0.8, 0.2), Vector3(0.9, -0.4, 0.2), Vector3(1, 0.1, 0.1)]:
						ote.kyynar = ky
						g.koura_asento = [lasku, sivu, kier]
						var p := [0.0, 0.0, 0]
						for u: float in [1.0, 0.0, 0.5, 2.0]:
							var a := _hengittaen(ote, g.koura_tf(u))
							p = [maxf(p[0], a[0] * 10.0 + a[1]), maxf(p[1], a[4]), maxi(p[2], a[2])]
							if p[0] + p[1] * 60.0 > 0.9:
								break
						if p[0] + p[1] * 60.0 <= 0.9:
							l.append([p[0] + p[1] * 60.0 + p[2] * 0.02, p[0], p[1] * 1000.0, p[2], siirto, g.koura_asento, ky])
	l.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	print("KG koura: %d kelvollista" % l.size())
	for i in mini(6, l.size()):
		var q: Array = l[i]
		print("KG   virhe %.2f sisällä %.1f mm rajattu %d siirto %s asento %s kyynär %s" % q.slice(1))
		g._omat.siirto = q[4]
		g.koura_asento = q[5]
		ote.kyynar = q[6]
		g._omat.paivita(0.08, {"_r": [ote, g.koura_tf(1.0)]})
		g.super_kamera()
		await _snap("koura_%d" % i)


func _poiminta() -> void:
	_peli()
	await _odota(1.2)
	g.set_process(false)
	var h: Node3D = g._omat.hahmo
	_asetu("kone")
	g._vaihe = "raha"
	g._raha = 1
	g._raha_t = Peli.RAHA_T[0]
	g._vasen = 1.0
	var o: Dictionary = g.tee_ote("raha")
	var l := []
	for siirto: Vector3 in [Vector3.ZERO, Vector3(0.08, -0.02, 0.0), Vector3(0.14, -0.03, 0.02), Vector3(0.14, -0.05, 0.06), Vector3(0.2, -0.05, 0.04), Vector3(0.2, -0.07, 0.08)]:
		for kk: float in [-0.7, -0.35, 0.0, 0.35]:
			g.noukinta = [siirto, kk]
			for yaw in 12:
				for nyok: float in [-PI / 2.0, -1.0, -0.4]:
					for kier: float in [0.0, 1.57, 3.14, 4.71]:
						var tf := Transform3D(Basis(Vector3.UP, yaw * TAU / 12.0) * Basis(Vector3.RIGHT, nyok) * Basis(Vector3.BACK, kier), g._kammen_tf().origin + Vector3(0, 0.022, 0))
						for ky: Vector3 in [Vector3(0.6, -0.8, 0.2), Vector3(1, -0.2, 0.1)]:
							o.kyynar = ky
							g._omat.paivita(0.08, {"_r": [o, tf], "_l": [g._kammenote(), g._kammen_tf()]})
							h.refresh_pose()
							var v: float = _virhe(o, tf) + g._omat.virhe("_l", [g._kammenote(), g._kammen_tf()]) * 10.0
							if v < 0.5:
								l.append([v, tf, ky, yaw, nyok, kier, siirto, kk])
	l.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	print("KG poiminta: %d kelvollista" % l.size())
	var hyvat := []
	for q: Array in l.slice(0, 500):
		o.kyynar = q[2]
		g.noukinta = [q[6], q[7]]
		g._omat.paivita(0.08, {"_r": [o, q[1]], "_l": [g._kammenote(), g._kammen_tf()]})
		h.refresh_pose()
		hyvat.append([q[0] + Mitat.lapi(h, g) * 60.0, q[0], Mitat.lapi(h, g) * 1000.0] + q.slice(1))
	hyvat.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	for i in mini(9, hyvat.size()):
		var q: Array = hyvat[i]
		print("KG   virhe %.2f läpi %.1f mm yaw %d nyök %.2f kier %.2f kyynär %s siirto %s kierto %.2f" % [q[1], q[2], q[5], q[6], q[7], q[4], q[8], q[9]])
		o.kyynar = q[4]
		g.noukinta = [q[8], q[9]]
		g._omat.paivita(0.08, {"_r": [o, q[3]], "_l": [g._kammenote(), g._kammen_tf()]})
		g._kammen.transform = g._kammen_tf()
		g.super_kamera()
		await _snap("poiminta_%d" % i)


func _vaki() -> void:
	isanta = Looks.make(self, Looks.GRANDPAS[1])
	isanta.position = Vector3(1.7, 0, 1.6)
	isanta.rotation.y = B.yaw_to(Vector3(-1.4, 0, -1.2))
	isanta.play("Idle", 0.0)
	vieras = Looks.make(self, Looks.HEDELMA_PELAAJAT[0])
	vieras.position = Vector3(-1.25, 0, 0.75)
	vieras.rotation.y = B.yaw_to(Vector3(1.0, 0, -0.35))
	vieras.play("Idle_Talking", 0.0)


## Odottaa pelin aikaa (s) tai ehtoa, enintään raja sekuntia. Pelin aikaa, koska video tallentuu hitaammin kuin kello.
func _odota(s: float, ehto := Callable()) -> void:
	var t := 0.0
	while t < s:
		if ehto.is_valid() and ehto.call():
			return
		await get_tree().process_frame
		t += get_process_delta_time()


func _painettu() -> void:
	await _odota(1.0, func() -> bool: return g._painuma() > 0.9)


func _vaihe(v: String, raja := 8.0) -> void:
	await _odota(raja, func() -> bool: return g == null or g._vaihe == v)


## Käsi: etäisyys halutusta, rajatut nivelet ja koneen sisään menevät pisteet.
func _tarkista_kasi(nimi: String, ilman := [], sallittu := 0.004) -> void:
	var h: Node3D = g._omat.hahmo
	g._omat.paivita(0.08, g._omat._tyokalut)  # sama silmä ja sama kohde: liikkeessä luut ovat ruudun jäljessä
	h.refresh_pose()
	var v: float = g._omat.virhe("_r", g._omat._tyokalut["_r"]) if g._omat._tyokalut.has("_r") else 0.0
	var sis := _sisalla("_r", ilman)
	print("KG käsi %s: virhe %.1f mm, niveliä rajattu %d, koneen sisällä %.1f mm" % [nimi, v * 1000.0, h.nivel_korjaukset, sis * 1000.0])
	_ok(v < 0.012 and sis < sallittu, "käsi %s on paikallaan eikä mene koneeseen" % nimi)


## Pysäyttää rullat halutuille symboleille keskirivillä.
func _pakota(symbolit: Array) -> void:
	for i in 3:
		var n: Array = Voitot.NAUHAT[i]
		g._kohde[i] = n.find(symbolit[i])


func _vaiheet() -> void:
	_vaki()
	_peli(23.0)
	await _odota(1.4)
	_tarkista_kasi("lepo")
	await _snap("1_alku")
	print("KG kädet toistensa läpi levossa %.1f mm" % (Mitat.lapi(g._omat.hahmo, g) * 1000.0))
	g._sivu(true)
	await _painettu()
	_tarkista_kasi("panosnappi", ["index03"])
	await _snap("2_panos")
	await _odota(0.4)
	g._sivu(true)
	await _odota(0.5)
	g.panos = 1
	g._action()
	var lapi := 0.0
	var lapi_t := 0.0
	var kuvattu := false
	while g._raha_t < Peli.RAHA_T[1] and g._vaihe == "raha":
		await get_tree().process_frame
		g._omat.hahmo.refresh_pose()
		var x := Mitat.lapi(g._omat.hahmo, g)
		if x > lapi:
			lapi = x
			lapi_t = g._raha_t
		if g._raha_t > Peli.RAHA_T[0] * 0.9 and not kuvattu:
			kuvattu = true
			await _snap("3_kolikko_kammenelta")
	print("KG kädet toistensa läpi noukkiessa enintään %.1f mm (%.2f s)" % [lapi * 1000.0, lapi_t])
	_ok(lapi < 0.004, "kädet eivät mene toistensa läpi")
	_tarkista_kasi("kolikko", ["index03", "thumb03"], 0.009)
	await _snap("4_kolikko_raolla")
	g.panos = 3
	await _vaihe("pyorii")
	await _odota(0.55)
	await _snap("5_pyorii")
	_pakota([2, 2, 6])
	g._seis_t[2] += 1.2
	await _odota(3.0, func() -> bool: return g._rulla_t[1] > 0.6)
	await _snap("6_jannitys")
	await _vaihe("valmis")
	if g._vaihe == "voitto":
		g.voitto = 0
		g._osumat.clear()
		g._vaihe = "valmis"
	g._lukko_ok = true
	await _odota(1.0)
	g._lukitse(0)
	await _painettu()
	_tarkista_kasi("lukitus", ["index03"])
	await _snap("7_lukitus")
	await _odota(0.3)
	g._lukitse(1)
	await _odota(0.7)
	await _snap("8_lukittu")
	# Voitto kahdella linjalla: seiskat ja kellot.
	g.panos = 5
	g._ota_voitto()
	g.pelit = 0
	_pakota([6, 6, 6])
	g._lukot = [false, false, false]
	g._vaihe = "valmis"
	g._tulos()
	await _odota(0.75)
	await _snap("9_voitto")
	g._huutelu.ika = 9.0
	await _odota(1.6)
	await _snap("10_tuplaako")
	g.voitto = 12
	g._sivu(true)
	await _painettu()
	_tarkista_kasi("tuplausnappi", ["index03"])
	await _snap("11_tuplaus")
	await _odota(0.8)
	g._arpa = 11
	await _snap("12_arpoo")
	await _odota(3.0, func() -> bool: return g._arvaus == "")
	await _odota(0.35)
	await _snap("13_tuplattu")
	await _vaihe("voitto")
	g.voitto = 47
	await _odota(0.6)
	g._voitonmaksu()
	await _painettu()
	_tarkista_kasi("maksunappi", ["index03"])
	await _snap("14_voitonmaksu")
	await _odota(1.9)
	await _snap("15_kolikot_putoavat")
	await _odota(6.0, func() -> bool: return g._kahmi_t > Peli.KAHMI[0] - 0.03)
	_tarkista_kasi("koura", [], 0.012)
	await _snap("16_kahmaisu")
	await _odota(1.0, func() -> bool: return g._kahmi_t > Peli.KAHMI[1] - 0.05)
	await _snap("17_kourassa")
	await _vaihe("valmis")
	await _odota(1.0)
	await _snap("18_lopuksi")
	g._quit()
	await _frames(5)
	await _snap("19_lepotila")


func _nopeasti(k: float) -> void:
	Engine.time_scale = k


func _viat() -> void:
	_vaki()
	_nopeasti(4.0)
	# Rahaton: ei pelaa eikä mene miinukselle.
	_peli(0.5)
	await _odota(0.3)
	g._action()
	await _odota(0.5)
	_ok(g._vaihe == "valmis" and is_equal_approx(g.money, 0.5) and g._viesti != "", "ilman rahaa kone ei pelaa (%s)" % g._viesti)
	_ok(g._can_quit(), "tyhjästä koneesta pääsee heti pois")
	g._quit()
	await _frames(3)
	_ok(is_equal_approx(loppu.money, 0.5), "rahat ennallaan %.2f" % loppu.money)
	# Rahat täsmäävät: taskussa + koneessa + kourussa = alku - panokset + voitot.
	_peli(23.0)
	var odotus := 23.0
	var kierroksia := 0
	var vitosia := 0
	for i in 24:
		if g._vaihe != "valmis" and g._vaihe != "voitto":
			await _odota(20.0, func() -> bool: return g._vaihe in ["valmis", "voitto"])
		g.panos = 1 + i % 5
		var n: int = g.pelatut
		g._action()
		if g._raha == 5 and g._vaihe == "raha":
			vitosia += 1
		await _odota(12.0, func() -> bool: return g.pelatut > n or g._vaihe == "valmis" and g._painaa.is_empty() and g._viesti.begins_with("Rahat"))
		if g.pelatut == n:
			break
		odotus -= g.panos
		await _odota(1.0)
		g._action()  # pysäytys kesken pyörityksen
		await _odota(12.0, func() -> bool: return g._vaihe != "pyorii")
		odotus += g.voitto
		kierroksia += 1
		if absf(g.money + g.pelit + g.voitto - odotus) > 0.01:
			break
	_ok(is_equal_approx(g.money + g.pelit + g.voitto, odotus), "rahat täsmäävät %d kierroksen jälkeen: %.2f / %.2f (vitosia %d)" % [kierroksia, g.money + g.pelit + g.voitto, odotus, vitosia])
	# Lukitus ei muuta lukittua rullaa, ja kaksi lukitusta peräkkäin ei onnistu.
	await _odota(20.0, func() -> bool: return g._vaihe in ["valmis", "voitto"])
	g._ota_voitto()
	g._vaihe = "valmis"
	g.pelit = 10
	odotus = g.money + 10
	g.panos = 1
	g._lukko_ok = true
	g._lukitse(0)
	await _odota(0.6)
	g._lukitse(1)
	await _odota(0.6)
	g._lukitse(2)
	await _odota(0.6)
	_ok(g._lukot == [true, true, false], "kaikkia kolmea ei voi lukita (%s)" % [g._lukot])
	var ennen: Array = g._kohde.duplicate()
	g._action()
	await _vaihe("pyorii")
	await _odota(12.0, func() -> bool: return g._vaihe != "pyorii")
	_ok(g._kohde[0] == ennen[0] and g._kohde[1] == ennen[1], "lukitut rullat pysyivät")
	_ok(not g._lukko_ok and not g._lukot.has(true), "uusi lukitus ei käy heti perään")
	odotus += g.voitto - 1
	# Tuplaus: seiska häviää, oikea arvaus kaksinkertaistaa, yli rajan ei voi tuplata.
	for q: Array in [["pieni", 3, 2], ["pieni", 7, 0], ["suuri", 7, 0], ["suuri", 13, 2], ["pieni", 9, 0]]:
		g._ota_voitto()
		g._vaihe = "voitto"
		g.voitto = 10
		g._tuplaa(q[0])
		await _vaihe("arpoo")
		g._arpa = q[1]
		await _odota(12.0, func() -> bool: return g._vaihe != "arpoo")
		_ok(g.voitto == 10 * q[2], "tuplaus %s, luku %d: voitto %d" % [q[0], q[1], g.voitto])
		odotus += g.voitto
	g._ota_voitto()
	g._vaihe = "voitto"
	g.voitto = Voitot.TUPLA_MAX + 1
	g._tuplaa("pieni")
	await _odota(0.6)
	_ok(g._vaihe == "voitto", "yli %d mk ei tuplata" % Voitot.TUPLA_MAX)
	odotus += g.voitto
	# Lopetus: kone maksaa ensin kaiken kouruun, ja kahmaistut markat ovat taskussa.
	var koneessa: int = g.pelit + g.voitto
	_ok(not g._can_quit(), "koneessa on %d mk: lopetus maksaa ensin" % koneessa)
	await _vaihe("maksaa")
	await _odota(2.2)
	print("KG kourussa %d kolikkoa, pelimarkkoja %d" % [g._kouru.lepo(), g.pelit])
	await _snap("viat_kouru")
	await _odota(20.0, func() -> bool: return g == null)
	_ok(g == null and is_equal_approx(loppu.get("money", -1.0), odotus), "lopuksi taskussa %.2f / %.2f" % [loppu.get("money", -1.0), odotus])
	# Toinen F ohittaa kahmaisun, eikä rahaa katoa.
	_peli(5.0)
	g.pelit = 30
	await _odota(0.3)
	g._can_quit()
	await _odota(1.2)
	_ok(g._can_quit(), "toinen F ohittaa kahmaisun")
	g._quit()
	await _frames(3)
	_ok(is_equal_approx(loppu.money, 35.0), "ohitettu kahmaisu: rahaa %.2f / 35" % loppu.money)
	_ok(not (kone.solmu as Node3D).get_children().any(func(c: Node) -> bool: return c.get_script() == Peli), "peli poistui koneelta")
	_nopeasti(1.0)


## Palautus pelin nauhoilla: ilman lukitusta, tavallisella lukituksella (kaksi samaa) ja viidellä linjalla.
func _tilasto() -> void:
	for q: Array in [[1, false], [5, false], [1, true], [5, true]]:
		var pan: int = q[0]
		var sis := 0.0
		var ulos := 0.0
		var osumia := 0
		var suurin := 0
		var k := [0, 0, 0]
		var saa := false
		for i in 60000:
			var lukot := [false, false, false]
			if q[1] and saa:  # lukitaan kaksi samaa keskilinjalta tai yksin ensimmäisen rullan kirsikka
				var a := range(3).map(func(j: int) -> int: return Voitot.NAUHAT[j][k[j]])
				for p: Array in [[0, 1], [0, 2], [1, 2]]:
					if a[p[0]] == a[p[1]]:
						lukot[p[0]] = true
						lukot[p[1]] = true
						break
			for j in 3:
				if not lukot[j]:
					k[j] = randi() % Voitot.PITUUS
			var v := 0
			for l in pan:
				var r: Array = M.LINJAT[l].rivit
				v += Voitot.linja(Voitot.NAUHAT[0][posmod(k[0] + r[0], 25)], Voitot.NAUHAT[1][posmod(k[1] + r[1], 25)], Voitot.NAUHAT[2][posmod(k[2] + r[2], 25)])[0]
			sis += pan
			ulos += v
			osumia += 1 if v > 0 else 0
			suurin = maxi(suurin, v)
			saa = v < pan and not lukot.has(true)
		print("KG panos %d %s: palautus %.1f %%, voitto joka %.1f. kierros, suurin %d mk" % [pan, "lukituksin" if q[1] else "ilman lukitusta", 100.0 * ulos / sis, 60000.0 / osumia, suurin])
		_ok(ulos / sis < 0.95 and ulos / sis > 0.4, "palautus järkevä")
	# Nauhat: samat symbolimäärät kuin painoissa, eikä sama symboli toistu ikkunassa.
	for n: Array in Voitot.NAUHAT:
		for s in 9:
			_ok(n.count(s) == Voitot.PAINOT[s], "nauhassa %d x %s" % [n.count(s), M.SYMBOLIT[s]])
		for i in 25:
			if n[i] == n[(i + 1) % 25] or n[i] == n[(i + 2) % 25]:
				_ok(false, "sama symboli kahdesti ikkunassa kohdassa %d" % i)
