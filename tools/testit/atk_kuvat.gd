extends Node3D
## ATK-alkeet (scripts/atk_game.gd), kurssin mikro (mikro386.gd) ja sen kuvaruutu (atk_ruutu.gd) oikeassa luokassa (kirjasto_interior.gd) ilman
## koko maailmaa.
## aja.sh tscn tools/testit/atk_kuvat.tscn -- --osa=malli
##   malli: luokka, kone joka suunnasta, näppäimistö, hiiri, levykeasema ja kuvaruudun tilat lähikuvina.
##   hae: otteiden haku nivelrajoissa: --ote=levy_l|paperi_o_r|paperi_v_l, --siirto=x,y,z = hartiat.
##   hiirikasi: hiirikäden sormet ja kämmen hiiren pintaan (koordinaattihaku), sormi: osoittava sormi (--ote=virta,tyonto,kirj_l,kirj_r).
##   eino: Einon kaukosäädinhetki läheltä.
##   vaiheet: koko peli kuvina (--huono=1: virheet, --napit=1: osoitin näppäimillä, --humala=1), kädet ja otteet numeroina.

const M := preload("res://scripts/mikro386.gd")
const Ruutu := preload("res://scripts/atk_ruutu.gd")
const Kirjasto := preload("res://scripts/kirjasto_interior.gd")
const Peli := preload("res://scripts/atk_game.gd")
const Ajo := preload("res://tools/testit/atk_ajo.gd")
const Mitat := preload("res://tools/testit/kasi_mitat.gd")
const Pose := preload("res://scripts/pose.gd")

var out := "user://atk"
var vikoja := 0
var cam: Camera3D
var kir: Node3D
var kone: Dictionary
var juuri: Node3D
var ruutu: Control


func _ok(cond: bool, t: String) -> void:
	print(("KG OK " if cond else "TESTI VIKA ") + t)
	if not cond:
		vikoja += 1


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _snap(nimi: String) -> void:
	await load("res://tools/testit/ruutu.gd").kuva(self, out.path_join("at_%s.png" % nimi))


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
	_luokka()
	match _arg("--osa", "malli"):
		"malli":
			await _mallit()
		"vaiheet":
			await _vaiheet()
		"hae":
			await _hae()
		"hiirikasi":
			await _hae_hiiri()
		"sormi":
			await _hae_sormi()
		"eino":
			await _einon_kuvat()
		"syli":
			await _hae_syli()
	print("KG valmis, vikoja %d, kuvat %s" % [vikoja, out])
	get_tree().quit()


## Luokka kuten pelissä: taivaan hajavalo ja aurinko (main.gd _env päivällä).
func _luokka() -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.62, 0.74, 0.88)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.80, 0.84, 0.92)
	env.ambient_light_energy = 0.55
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	var l := DirectionalLight3D.new()
	l.rotation_degrees = Vector3(-42, 35, 0)
	l.light_energy = 0.8
	l.shadow_enabled = true
	l.directional_shadow_max_distance = 20.0
	add_child(l)
	kir = Kirjasto.new()
	kir.position = Vector3(-1200, 0, 1200)
	add_child(kir)
	kir.ensure_built()
	kir.set_course(true)
	kone = kir.koneet[kir.CLS_FREE]
	juuri = kone.juuri
	cam = Camera3D.new()
	cam.near = 0.01
	add_child(cam)
	cam.current = true


## Kuva koneen kehyksessä.
func _kuva(nimi: String, silma: Vector3, kohde: Vector3, fov: float) -> void:
	if ruutu != null:
		ruutu.queue_redraw()
	cam.fov = fov
	cam.current = true
	cam.look_at_from_position(juuri.to_global(silma), juuri.to_global(kohde))
	await _frames(3)
	await _snap(nimi)


func _mallit() -> void:
	var t := 0
	var pinnat := 0
	for mi: Node in juuri.find_children("*", "MeshInstance3D", true, false):
		var m: Mesh = (mi as MeshInstance3D).mesh
		for i in m.get_surface_count():
			var ix: Variant = m.surface_get_arrays(i)[Mesh.ARRAY_INDEX]
			t += (ix.size() if ix != null else m.surface_get_arrays(i)[Mesh.ARRAY_VERTEX].size()) / 3
			pinnat += 1
	print("KG kone: kolmioita %d, pintoja %d" % [t, pinnat])
	cam.fov = 60.0
	cam.look_at_from_position(kir.to_global(kir.CLS + Vector3(0.2, 2.1, 3.0)), kir.to_global(kir.CLS + Vector3(0, 0.95, 0)))
	await _frames(4)
	await _snap("luokka")
	var n := Ruutu.nakyma(self)
	var r: Control = n.ruutu
	ruutu = r
	var la: ShaderMaterial = kone.naytto.get_meta("lasi")
	la.set_shader_parameter("kuva", n.vp.get_texture())
	M.virta(kone, true)
	r.tila = "tyopoyta"
	r.auki = true
	r.teksti = "Santtu"
	r.osoitin = Vector2(420, 300)
	await _kuva("edesta", Vector3(0.0, 0.42, 1.05), Vector3(-0.02, 0.17, 0.05), 40.0)
	await _kuva("viistosta", Vector3(0.75, 0.55, 0.75), Vector3(-0.02, 0.13, 0.08), 42.0)
	await _kuva("takaa", Vector3(0.55, 0.60, -0.75), Vector3(-0.08, 0.15, 0.0), 42.0)
	await _kuva("ylhaalta", Vector3(0.0, 1.15, 0.22), Vector3(0.0, 0.0, 0.2), 45.0)
	await _kuva("nappaimisto", Vector3(-0.05, 0.36, 0.56), Vector3(-0.06, 0.01, 0.30), 40.0)
	await _kuva("nappaimet_lahi", Vector3(-0.16, 0.12, 0.42), Vector3(-0.14, 0.02, 0.31), 40.0)
	await _kuva("hiiri", Vector3(0.40, 0.17, 0.46), Vector3(0.30, 0.015, 0.215), 32.0)
	await _kuva("hiiri_paalta", Vector3(0.30, 0.26, 0.23), Vector3(0.30, 0.015, 0.215), 32.0)
	await _kuva("torni", Vector3(-0.26, 0.24, 0.66), Vector3(-0.335, 0.175, 0.13), 38.0)
	await _kuva("asema", Vector3(-0.29, 0.29, 0.38), Vector3(-0.335, 0.222, 0.13), 34.0)
	await _kuva("levyke", Vector3(-0.38, 0.22, 0.42), Vector3(-0.40, 0.0, 0.29), 32.0)
	await _kuva("ruutu", Vector3(0.0, 0.30, 0.56), Vector3(0, 0.232, 0.10), 32.0)
	r.ilmoitus = {"otsikko": "Kirjoitin", "rivit": ["Asemassa A: ei ole levykettä.", "Aseta levyke asemaan."], "napit": ["Yritä uudelleen", "Peruuta"]}
	r.kohde = false
	await _kuva("ruutu_ilmoitus", Vector3(0.0, 0.30, 0.56), Vector3(0, 0.232, 0.10), 32.0)
	r.tila = "bios"
	r.tila_t = 5.2
	await _kuva("ruutu_bios", Vector3(0.0, 0.30, 0.56), Vector3(0, 0.232, 0.10), 32.0)
	r.tila = "lataus"
	r.tila_t = 1.5
	await _kuva("ruutu_lataus", Vector3(0.0, 0.30, 0.56), Vector3(0, 0.232, 0.10), 32.0)
	r.teksti = "Santtu"
	r.dos_auki()
	r.dos_rivi = "dir"
	r.dos_enter()
	await _kuva("ruutu_dos", Vector3(0.0, 0.30, 0.56), Vector3(0, 0.232, 0.10), 32.0)


# --- Peli ----------------------------------------------------------------------------------------------------------------------

var g: Node3D
var ajo: RefCounted
var pahin := {}  # vaihe + ote -> [virhe (mm), rajattuja niveliä, hetki]
var lapi := {}  # vaihe + käsi -> [syvyys (m), missä]
var kasi_kasi := {}


func _peli() -> void:
	g = Peli.new()
	g.osat = kone
	g.eino = kir.oppilaat[0]
	g.einon_kone = kir.koneet[1]
	g.isanta = {"nimi": "Raija", "solmu": kir.raija}
	g.drunk = float(_arg("--humala", "0"))
	for h: Node3D in kir.oppilaat:
		g.huutelijat.append({"nimi": str(h.get_meta("nimi", "Kurssilainen")), "paikka": h.global_position + Vector3(0, 1.2, 0), "mista": ""})
	kir.walker.visible = false
	juuri.add_child(g)
	ajo = Ajo.new(g)
	ajo.napit = _arg("--napit", "0") == "1"


func _vaiheet() -> void:
	_peli()
	var ap := _arg("--arkki", "").split_floats(",")
	if ap.size() == 4:
		g.arkki = Array(ap)
	var alkuun := Time.get_ticks_msec()
	ajo.kuva = func(n: String) -> void:
		if _arg("--kuvat", "1") == "1":
			await _snap(n)
	ajo.ruutu = _mittaa
	await ajo.pelaa(_arg("--huono", "0") == "1")
	for v: String in ajo.viat:
		_ok(false, v)
	_ok(ajo.loppu, "peli loppui")
	print("KG tulos ok=%s score=%.2f %s, seinäaika %.1f s" % [g.ok, g.score, g.tulos(), (Time.get_ticks_msec() - alkuun) / 1000.0])
	_ok(g.ok, "todistus tuli")
	for k: String in pahin:
		print("KG käsi %-22s virhe %5.1f mm, rajattuja %d (%s)" % [k, pahin[k][0], pahin[k][1], pahin[k][2]])
		if not "pois" in k:  # poissa oleva käsi on kameran vieressä, ei kuvassa
			_ok(float(pahin[k][0]) < 12.0, "käsi yltää: " + k)
	for k: String in lapi:
		print("KG läpi %-22s %5.1f mm %s" % [k, lapi[k][0] * 1000.0, lapi[k][1]])
	for k: String in kasi_kasi:
		print("KG kädet ristissä %s %.1f mm" % [k, kasi_kasi[k] * 1000.0])


## Kohteiden pinnat laatikoina pelin kehyksessä (keskipiste, koko): pöytä, näytön kuori ja jalka, torni, näppäimistö ilman hattuja.
func _laatikot() -> Array:
	var t := M.TORNI + Vector3(0, M.TORNI_K.y * 0.5, 0)
	return [["pöytä", Vector3(0, -0.05, 0.05), Vector3(1.5, 0.1, 0.8)], ["torni", t, M.TORNI_K], ["näyttö", Vector3(0, 0.235, -0.05), Vector3(0.34, 0.30, 0.33)],
		["näppäimistö", M.NAPPIS + Vector3(0, 0.010, 0), Vector3(0.44, 0.020, 0.16)], ["reuna", Vector3(0, -0.025, 0.45), Vector3(1.5, 0.05, 0.01)]]


var _mitta_i := 0


func _mittaa() -> void:
	_mitta_i += 1
	if g._omat == null or g._done:
		return
	for lr: String in ["_l", "_r"]:
		if not g._omat._tyokalut.has(lr):
			continue
		var l: Dictionary = g._liuku[lr]
		var t: Array = g._omat._tyokalut[lr]
		var k := "%s %s%s" % [g._vaihe, l.avain, lr]
		var v: float = g._omat.virhe(lr, t) * 1000.0
		var n: int = g._omat.hahmo.nivel_korjaukset
		if not pahin.has(k):
			pahin[k] = [0.0, 0, ""]
		if v > pahin[k][0] and l.t > 0.12:
			pahin[k][0] = v
			pahin[k][2] = "t %.2f, vaihe %.2f" % [l.t, g._vt]
		pahin[k][1] = maxi(pahin[k][1], n)
	if _mitta_i % 12 != 0:
		return
	var h: Node3D = g._omat.hahmo
	for lr: String in ["_l", "_r"]:
		if not g._omat._tyokalut.has(lr):
			continue
		var l: Dictionary = g._liuku[lr]
		var k := "%s %s%s" % [g._vaihe, l.avain, lr]
		for osa: Array in [["käsi", Mitat._luut(lr)], ["varsi", ["lowerarm" + lr, "upperarm" + lr]]]:
			for p: Vector3 in Pose.limb_points(h, g, osa[1]):
				for q: Array in _laatikot():
					if q[0] == "näppäimistö" and g._vaihe == "kirjoitus":
						continue
					var d := (p - (q[1] as Vector3)).abs() - (q[2] as Vector3) * 0.5
					var s := -maxf(d.x, maxf(d.y, d.z))
					if s > 0.0015 and s > float(lapi.get(k + " " + osa[0], [0.0])[0]):
						lapi[k + " " + osa[0]] = [s, "%s, kohta %s, t %.2f" % [q[0], p.snapped(Vector3.ONE * 0.001), l.t]]
	if g._vaihe == "kirjoitus" and g._vt > 0.5:
		for lr: String in ["_l", "_r"]:
			var luut := Mitat._luut(lr) + ["lowerarm" + lr]
			luut.erase("index_03" + lr)
			var s := _syvyys(luut, true)
			var k := "näppäimet " + lr
			if s[0] > 0.0015 and s[0] > float(lapi.get(k, [0.0])[0]):
				lapi[k] = [s[0], "%s, näppäin %d, t %.2f" % [s[1], g._kirj[lr].nro, g._kirj[lr].t]]
	if g._omat._tyokalut.size() == 2:
		var r := Mitat.lapi(h, g)
		if r > 0.002:
			kasi_kasi[g._vaihe] = maxf(kasi_kasi.get(g._vaihe, 0.0), r)


# --- Otteiden haku -----------------------------------------------------------------------------------------------------------------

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


func _asennot(malli: String, lr: String) -> Array:
	var l := []
	if malli == "levy":
		g._t = 0.0
		for r: float in [2.45, 1.85, 1.25, 0.6, 0.0]:
			g._rulla = r
			l.append(["asema", g._levy_edessa() * Peli.LEVY_OTE])
		l.append(["asema", g._levy_edessa(0.115) * Peli.LEVY_OTE])
	else:
		g._rajaus = "todistus"
		g._vt = 2.0
		l.append(["todistus", g.paperiote(lr)])
	return l


## Käden pisteiden osuus, joka peittää kohteen ruudulla (0..1), ja syvyys laatikoiden sisällä (m).
func _haitta(lr: String, malli: String, tf: Transform3D) -> Array:
	var alue := PackedVector2Array()
	var kohta: Transform3D = tf * (Peli.LEVY_OTE.affine_inverse() if malli == "levy" else Transform3D())
	var kulmat := [Vector3(-0.045, 0.003, -0.047), Vector3(0.045, 0.003, -0.047), Vector3(0.045, 0.003, 0.012), Vector3(-0.045, 0.003, 0.012)] if malli == "levy" else [Vector3(0, 0.26, -0.17), Vector3(0, 0.26, 0.17), Vector3(0, 0.02, 0.17), Vector3(0, 0.02, -0.17)]
	for k: Vector3 in kulmat:
		alue.append(g._cam.unproject_position(g.to_global(kohta * k)))
	var ruudut := {}
	var syva := 0.0
	var r := Rect2(alue[0], Vector2.ZERO)
	for p in alue:
		r = r.expand(p)
	for p: Vector3 in Pose.limb_points(g._omat.hahmo, g, Mitat._luut(lr) + ["lowerarm" + lr, "upperarm" + lr]):
		var q: Vector2 = g._cam.unproject_position(g.to_global(p))
		if Geometry2D.is_point_in_polygon(q, alue):
			ruudut[Vector2i(((q - r.position) / r.size * 8.0).floor())] = true
		for b: Array in _laatikot():
			var d := (p - (b[1] as Vector3)).abs() - (b[2] as Vector3) * 0.5
			syva = maxf(syva, -maxf(d.x, maxf(d.y, d.z)))
	return [ruudut.size() / 64.0, syva]


func _hae() -> void:
	_peli()
	await _frames(5)
	g.set_process(false)
	var h: Node3D = g._omat.hahmo
	for nimi: String in _arg("--ote", "levy_l,paperi_o_r,paperi_v_l").split(","):
		var lr := nimi.right(2)
		var malli := nimi.left(-2)
		var asennot := _asennot(malli, lr)
		var l := []
		for kall: float in [0.0, 0.6, 1.2]:
			for kaanto in 2:
				var pohja: Dictionary = g.tee_ote(malli, 0.0, kaanto, kall, Vector3.ZERO, lr)
				for i in 24:
					var o := pohja.duplicate()
					o.kasi = Transform3D(Basis(Vector3.RIGHT, i * TAU / 24.0), Vector3.ZERO) * (pohja.kasi as Transform3D)
					for ky: Vector3 in [Vector3(0.6, -0.8, 0.2), Vector3(1, 0.1, 0.1), Vector3(0.9, -0.4, 0.2), Vector3(0.3, -1, 0.1), Vector3(0.6, -0.3, 0.8)]:
						o.kyynar = ky
						var virhe := 0.0
						for a: Array in asennot:
							_asetu(a[0])
							g._omat.paivita(g.kumarrus, {lr: [o, a[1]]})
							h.refresh_pose()
							virhe = maxf(virhe, _virhe(lr, o, a[1]))
							if virhe > 1.5:
								break
						if virhe < 1.5:
							l.append([virhe, kall, kaanto, i, ky, o.duplicate()])
		l.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
		print("KG ote %s: %d kelvollista" % [nimi, l.size()])
		if l.is_empty():
			continue
		var hyvat := []
		l = l.filter(func(q: Array) -> bool: return q[0] < maxf(0.15, float(l[0][0]) + 0.08))
		for j in range(0, l.size(), maxi(1, l.size() / 120)):
			var q: Array = l[j]
			var m := [0.0, 0.0]
			for a: Array in asennot:
				_asetu(a[0])
				g.super_kamera()
				g._omat.paivita(g.kumarrus, {lr: [q[5], a[1]]})
				h.refresh_pose()
				var p := _haitta(lr, malli, a[1])
				m = [maxf(m[0], p[0]), maxf(m[1], p[1])]
			hyvat.append([q[0] * 2.0 + m[0] + m[1] * 40.0, q[0], m[0], m[1] * 1000.0] + q.slice(1))
		hyvat.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
		for q: Array in hyvat.slice(0, 6):
			print("KG   virhe %.2f peitto %.2f läpi %.1f mm kallistus %.1f kääntö %d kierto %d kyynär %s" % q.slice(1, 8))
		for j in asennot.size():
			_asetu(asennot[j][0])
			g._omat.paivita(g.kumarrus, {lr: [hyvat[0][8], asennot[j][1]]})
			g.super_kamera()
			if malli == "levy":
				(kone.levyke as Node3D).transform = (asennot[j][1] as Transform3D) * Peli.LEVY_OTE.affine_inverse()
			await _snap("hae_%s_%d" % [nimi, j])


## Pisteen syvyys hiiren (|x| < leveys, y < selkä) tai pöydän sisällä ja korkeus pinnasta; p hiiren kehyksessä.
func _hiireen(p: Vector3) -> float:
	var u := absf(p.z) / (M.HIIRI.z * 0.5)
	if u >= 1.0:
		return p.y + 0.0040
	var lev := M.HIIRI.x * 0.5 * (1.0 - 0.10 * u * u) * sqrt(maxf(0.0, 1.0 - pow(u, 9.0)))
	var k := absf(p.x) / maxf(lev, 0.0001)
	if k >= 1.0:
		return p.y + 0.0040 if p.y > 0.03 or k > 1.3 else minf(p.y + 0.0040, absf(p.x) - lev)
	var sel := 0.0035 + (M.hiiren_selka(p.z) - 0.0035) * pow(sqrt(maxf(0.0, 1.0 - pow(k, 2.0 / 0.42))), 0.42)
	return maxf(p.y - sel, absf(p.x) - lev)


## Hiirikäden hinta: läpimeno, etu- ja keskisormen pää napeilla, kämmen selällä, muut sormet ja peukalo kyljillä tai matolla.
func _hiirihinta(tulosta := false) -> float:
	var o: Dictionary = g._tee_hiiriote()
	var hn: Node3D = kone.hiiri
	var h: Node3D = g._omat.hahmo
	g._omat.paivita(g.kumarrus, {"_r": [o, hn.transform]})
	h.refresh_pose()
	var hinta: float = _virhe("_r", o, hn.transform) * 3.0
	var rivi := "virhe %.3f" % _virhe("_r", o, hn.transform)
	var raot := {}
	var kanta := INF  # kämmenen kannan korkeus matosta
	for osa: Array in [["index", ["index_03_r"]], ["middle", ["middle_03_r"]], ["ring", ["ring_03_r"]], ["pinky", ["pinky_03_r"]], ["peukalo", ["thumb_03_r"]],
			["tyvet", ["index_01_r", "index_02_r", "middle_01_r", "middle_02_r", "ring_01_r", "ring_02_r", "pinky_01_r", "pinky_02_r", "thumb_01_r", "thumb_02_r"]], ["kammen", ["hand_r"]]]:
		var pienin := INF
		var paikka := Vector3.ZERO
		var karki := Vector3(0, 0, INF)
		for p: Vector3 in Pose.limb_points(h, hn, osa[1]):
			var d := _hiireen(p)
			if d < pienin:
				pienin = d
				paikka = p
			if p.z < karki.z:
				karki = p
			if osa[0] == "kammen" and p.z > 0.062:
				kanta = minf(kanta, p.y + 0.0040)
		raot[osa[0]] = pienin
		hinta += maxf(0.0, -pienin) * 400.0
		if osa[0] in ["index", "middle", "ring", "pinky", "peukalo"]:
			hinta += maxf(0.0, pienin - 0.0006) * 120.0
		elif osa[0] == "kammen":
			hinta += maxf(0.0, pienin - 0.002) * 40.0
		if osa[0] in ["index", "middle"]:  # sormenpää napin etuosassa, ei keulan yli
			hinta += absf(karki.z + 0.042) * 60.0
		if osa[0] == "index":
			hinta += absf(paikka.x + 0.013) * 60.0
		if osa[0] == "middle":
			hinta += absf(paikka.x - 0.011) * 60.0
		rivi += "  %s %.1f mm %s" % [osa[0], pienin * 1000.0, paikka.snapped(Vector3.ONE * 0.001)]
	hinta += maxf(0.0, kanta - 0.010) * 50.0
	if tulosta:
		print("KG hiiri hinta %.2f kämmenen kanta %.1f mm %s" % [hinta, kanta * 1000.0, rivi])
	return hinta


func _hae_hiiri() -> void:
	_peli()
	await _frames(5)
	g.set_process(false)
	g._vaihe = "tyo"
	g._rajaus = "ruutu"
	_asetu("ruutu")
	g.super_kamera()
	var alut := [{"paikka": Vector3(0.010, 0.045, 0.105), "nokka": 0.28, "kierto": 0.0, "kallistus": 0.0, "index": [0.45, 0.30, 0.12], "middle": [0.45, 0.34, 0.14], "ring": [0.6, 0.45, 0.2], "pinky": [0.7, 0.4, 0.2], "peukalo": 0.35, "kyynar": Vector3(0.6, -0.8, 0.2)},
		{"paikka": Vector3(0.012, 0.050, 0.115), "nokka": 0.15, "kierto": 0.1, "kallistus": 0.0, "index": [0.30, 0.42, 0.15], "middle": [0.30, 0.55, 0.2], "ring": [0.5, 0.6, 0.25], "pinky": [0.6, 0.5, 0.2], "peukalo": 0.5, "kyynar": Vector3(0.9, -0.4, 0.2)}]
	g.hiiriote = (alut[int(_arg("--alku", "0"))] as Dictionary).duplicate(true)
	var q: Dictionary = g.hiiriote
	# [avain, indeksi tai akseli, askel, alaraja, yläraja]
	var ps := [["paikka", 0, 0.006, -0.03, 0.04], ["paikka", 1, 0.006, 0.02, 0.08], ["paikka", 2, 0.010, 0.05, 0.13], ["nokka", -1, 0.08, -0.7, 0.4], ["kierto", -1, 0.08, -0.4, 0.5], ["kallistus", -1, 0.08, -0.35, 0.35],
		["peukalo", -1, 0.12, 0.0, 1.0]]
	for so: String in ["index", "middle", "ring", "pinky"]:
		ps.append([so, 0, 0.12, -0.25, 0.9])
		ps.append([so, 1, 0.12, 0.08, 1.1])
		ps.append([so, 2, 0.08, 0.05, 0.6])
	var paras := _hiirihinta(true)
	for kierros in 7:
		var ennen := paras
		for p: Array in ps:
			for s: float in [1.0, -1.0]:
				for toisto in 4:
					var vanha: Variant = (q[p[0]] as Array).duplicate() if q[p[0]] is Array else q[p[0]]
					var askel: float = float(p[2]) * s * pow(0.62, kierros)
					if p[1] == -1:
						q[p[0]] = clampf(float(q[p[0]]) + askel, p[3], p[4])
					else:
						var v: Variant = q[p[0]]
						v[p[1]] = clampf(float(v[p[1]]) + askel, p[3], p[4])
						q[p[0]] = v
					var c := _hiirihinta()
					if c < paras - 0.0005:
						paras = c
					else:
						q[p[0]] = vanha
						break
		if ennen - paras < 0.002 and kierros > 3:
			break
	_hiirihinta(true)
	print("KG hiiriote ", q)
	g._otteet.clear()
	var hn: Node3D = kone.hiiri
	g._omat.paivita(g.kumarrus, {"_r": [g._tee_hiiriote(), hn.transform]})
	await _frames(2)
	g.super_kamera()
	await _snap("hiirikasi_peli")
	var e := hn.position
	for k: Array in [["paalta", Vector3(0.0, 0.30, 0.03)], ["vasen", Vector3(-0.24, 0.07, 0.02)], ["edesta", Vector3(-0.03, 0.09, -0.26)], ["oikea", Vector3(0.24, 0.08, 0.02)]]:
		await _kuva("hiirikasi_" + k[0], e + k[1], e + Vector3(0, 0.025, 0.02), 34.0)


## Osoittava sormi: lasku, kääntö, kierre, kyynärpää ja hartiat niin, ettei käsivarsi mene pöytään, torniin tai näppäimiin.
func _hae_sormi() -> void:
	_peli()
	await _frames(5)
	g.set_process(false)
	var h: Node3D = g._omat.hahmo
	for laji: String in _arg("--ote", "virta,tyonto,kirj_l,kirj_r").split(","):
		var lr := "_r" if laji.ends_with("_r") else "_l"
		var kulma := "nappis" if laji.begins_with("kirj") else ("virta" if laji == "virta" else "asema")
		var pisteet := []
		var normaali := Vector3.BACK
		if laji == "virta":
			var p: Vector3 = M.TORNI + M.VIRTA + Vector3(0, 0.002, 0.0080)
			pisteet = [p, p + Vector3(0, 0, 0.045)]
		elif laji == "tyonto":
			var p: Vector3 = g._raolla() + Vector3(0, 0, 0.004)
			pisteet = [p, p + Vector3(0, 0, 0.024), p + Vector3(0, 0, 0.06)]
		else:
			normaali = Vector3.UP
			for n: String in (["Q", "Z", "T", "B", "2"] if lr == "_l" else ["U", "N", "Å", " ", "BACK"]):
				pisteet.append(M.nappaimen_paikka(M.nappaimen_nro(n)) - Vector3(0, 0.002, 0))
		var luut := Mitat._luut(lr) + ["lowerarm" + lr, "upperarm" + lr]
		luut.erase("index_03" + lr)
		if not laji.begins_with("kirj"):
			luut.erase("index_02" + lr)
		var pe := 1.0 if lr == "_r" else -1.0
		var l := []
		var kadet := []
		if laji.begins_with("kirj"):
			for ky: Vector3 in [Vector3(0.6, -0.8, 0.2), Vector3(0.9, -0.4, 0.2)]:
				for etu: Array in [[0.30, 0.32, 0.12], [0.45, 0.55, 0.25]]:
					for muut: Dictionary in [Peli.LOYSA, Peli.NYRKKI, Peli.SUORAT]:
						kadet.append([ky, etu, muut])
		else:
			for ky: Vector3 in [Vector3(0.6, -0.8, 0.2), Vector3(1, 0.1, 0.1), Vector3(0.9, -0.4, 0.2), Vector3(1.0, 0.5, 0.2)]:
				kadet.append([ky, [0.30, 0.32, 0.12], Peli.LOYSA])
		for si: Vector3 in ([g.SIIRTO[kulma]] if laji.begins_with("kirj") else [Vector3(0, 0.12, 0.10), Vector3(0, 0.20, 0.10), Vector3(0.06, 0.20, 0.10), Vector3(-0.08, 0.16, 0.10)]):
			for kt: Array in kadet:
				var ky: Vector3 = kt[0]
				var etu: Array = kt[1]
				var muut: Dictionary = kt[2]
				g.OTTEET.kirjoitus[2] = etu
				g.OTTEET.kirjoitus[3] = muut
				var o: Dictionary = g.tee_ote("kirjoitus", NAN, -1, NAN, ky, lr)
				for lasku: float in ([0.8, 1.0, 1.15, 1.3] if laji.begins_with("kirj") else [0.2, 0.4, 0.6, 0.8, 1.0, 1.2]):
					for kaanto: float in ([0.0, 0.2, 0.4, 0.6] if laji.begins_with("kirj") else [-0.5, -0.25, 0.0, 0.25, 0.5]):
						for kierre: float in ([-0.2, 0.0, 0.2, 0.4] if laji.begins_with("kirj") else [-0.5, -0.25, 0.0, 0.25, 0.5]):
							_asetu(kulma)
							g._omat.siirto = si
							var virhe := 0.0
							for p: Vector3 in pisteet:
								var tf: Transform3D = g.sormi_tf(p, lasku, kaanto * pe, kierre * pe, 0.0, normaali)
								g._omat.paivita(g.kumarrus, {lr: [o, tf]})
								h.refresh_pose()
								virhe = maxf(virhe, _virhe(lr, o, tf))
								if virhe > 0.5:
									break
							if virhe < 0.5:
								l.append([virhe, lasku, kaanto, kierre, ky, si, o, "%s %s" % [etu, muut.middle]])
		l.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
		print("KG sormi %s: %d kelvollista" % [laji, l.size()])
		if l.is_empty():
			continue
		l = l.filter(func(q: Array) -> bool: return q[0] < maxf(0.12, float(l[0][0]) + 0.05))
		var hyvat := []
		for j in range(0, l.size(), maxi(1, l.size() / 160)):
			var q: Array = l[j]
			_asetu(kulma)
			g._omat.siirto = q[5]
			var syva := 0.0
			var mista := ""
			for p: Vector3 in pisteet:
				var tf: Transform3D = g.sormi_tf(p, q[1], float(q[2]) * pe, float(q[3]) * pe, 0.0, normaali)
				g._omat.paivita(g.kumarrus, {lr: [q[6], tf]})
				h.refresh_pose()
				var s := _syvyys(luut, laji.begins_with("kirj"))
				if s[0] > syva:
					syva = s[0]
					mista = s[1]
			hyvat.append([float(q[0]) + syva * 60.0, q[0], syva * 1000.0, mista] + q.slice(1))
		hyvat.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
		for q: Array in hyvat.slice(0, 5):
			print("KG   virhe %.2f läpi %.1f mm (%s) lasku %.2f kääntö %.2f kierre %.2f kyynär %s siirto %s" % q.slice(1, 9), " ", q[10])
		var q: Array = hyvat[0]
		g._omat.siirto = q[8]
		g._omat.paivita(g.kumarrus, {lr: [q[9], g.sormi_tf(pisteet[0], q[4], float(q[5]) * pe, float(q[6]) * pe, 0.0, normaali)]})
		g.super_kamera()
		await _snap("sormi_" + laji)


## Syvin läpimeno [m, mihin]: laatikot tai näppäinten pinta (nappaimet).
func _syvyys(luut: Array, nappaimet := false) -> Array:
	var paras := [0.0, ""]
	var inv := M.nappis_tf().affine_inverse()
	for p: Vector3 in Pose.limb_points(g._omat.hahmo, g, luut):
		for b: Array in _laatikot():
			if nappaimet and b[0] == "näppäimistö":
				continue
			var d := (p - (b[1] as Vector3)).abs() - (b[2] as Vector3) * 0.5
			var s := -maxf(d.x, maxf(d.y, d.z))
			if s > paras[0]:
				paras = [s, b[0]]
		if nappaimet:
			var q := inv * p
			if absf(q.x) < 0.215 and absf(q.z) < 0.066 and q.y > -0.03 and M.HATTU - 0.0006 - q.y > paras[0]:
				paras = [M.HATTU - 0.0006 - q.y, "näppäimet"]
	return paras


func _einon_kuvat() -> void:
	_peli()
	g.gag_kallistus = float(_arg("--kallistus", str(g.gag_kallistus)))
	g._uusi("kaynnistys")
	M.virta(kone, true)
	g._r.virta()
	for t: float in [0.6, 1.5, 2.2]:
		await ajo.kunnes(func() -> bool: return g._gag_t > t)
		await _snap("eino_%d" % int(t * 10.0))
	var e: Vector3 = juuri.to_local(kir.oppilaat[0].to_global(kir.oppilaat[0].bone_position("hand_r")))
	g.set_process(false)
	await _kuva("eino_lahi", e + Vector3(0.45, 0.12, 0.10), e, 34.0)
	await _kuva("eino_lahi2", e + Vector3(-0.35, 0.10, 0.25), e, 40.0)


## Todistuksen lähtöasento sylin puolella: kummankin käden suurin poikkeama noston aikana, ja näkyykö arkki alussa kuvassa.
func _hae_syli() -> void:
	_peli()
	await _frames(5)
	g.set_process(false)
	g._rajaus = "todistus"
	var l := []
	for y: float in [-0.34, -0.30, -0.26, -0.22, -0.18]:
		for z: float in [-0.10, -0.16, -0.22, -0.28]:
			for k: float in [-1.2, -0.9, -0.6, -0.3]:
				g.syliote = [Vector3(0.04, y, z), k]
				var pahin_v := 0.0
				var syva := 0.0
				for t: float in [0.4, 0.55, 0.7, 0.8, 0.9, 1.0, 1.2, 1.7]:
					g._vt = t
					_asetu("todistus")
					var v := {"_r": [g._ote("paperi_o", "_r"), g.paperiote("_r")], "_l": [g._ote("paperi_v", "_l"), g.paperiote("_l")]}
					g._omat.paivita(g.kumarrus, v)
					g._omat.hahmo.refresh_pose()
					for lr: String in v:
						pahin_v = maxf(pahin_v, _virhe(lr, v[lr][0], v[lr][1]))
						syva = maxf(syva, _syvyys(Mitat._luut(lr) + ["lowerarm" + lr], false)[0])
					for c: Vector3 in [Vector3(-0.105, -0.148, 0), Vector3(0.105, -0.148, 0)]:
						var q: Vector3 = g._paperi_tf() * c
						if q.z < 0.455:
							syva = maxf(syva, -q.y)
				g._vt = 0.4
				g.super_kamera()
				var tf: Transform3D = g._paperi_tf()
				var ylin := INF
				for c: Vector3 in [Vector3(-0.105, 0.148, 0), Vector3(0.105, 0.148, 0), Vector3(-0.105, -0.148, 0), Vector3(0.105, -0.148, 0)]:
					if not g._cam.is_position_behind(g.to_global(tf * c)):
						ylin = minf(ylin, g._cam.unproject_position(g.to_global(tf * c)).y)
				l.append([pahin_v + syva * 40.0 + maxf(0.0, 700.0 - ylin) * 0.004, pahin_v, syva * 1000.0, ylin, g.syliote])
	l.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	for q: Array in l.slice(0, 8):
		print("KG syli hinta %.2f virhe %.2f läpi %.0f mm ylin %.0f px %s" % q)
