extends Node3D
## EU-lomakkeen peli (scripts/eu_lomake_game.gd) Kaisuan pirtissä (scripts/pirtti.gd) ilman koko maailmaa.
## aja.sh tscn tools/testit/eu_kuvat.tscn -- --osa=malli
##   malli: pirtti joka suunnasta, hella, pöydän esineet, lomake ja vihko lähikuvina.
##   vaiheet: koko lomake täytettynä (eu_ajo.gd), kuva joka vaiheesta ja käsien mittaus. --humala, --kuvat=0, --huono=0, --lohkoja=4.

const Pirtti := preload("res://scripts/pirtti.gd")
const Paperit := preload("res://scripts/eu_paperit.gd")
const Poyta := preload("res://scripts/eu_poyta.gd")
const Vaki := preload("res://scripts/eu_vaki.gd")
const Maatila := preload("res://scripts/maatila_paikka.gd")
const Peli := preload("res://scripts/eu_lomake_game.gd")
const Ajo := preload("res://tools/testit/eu_ajo.gd")
const Asento := preload("res://tools/testit/asento.gd")
const Mitat := preload("res://tools/testit/kasi_mitat.gd")
const Pose := preload("res://scripts/pose.gd")
const Ote := preload("res://scripts/ote.gd")

const PAIKKA := Vector3(2000, 0, 3600)
const ORIGO := Vector3(0, 0, 0.23)  # pelin origo pöydän pinnassa pirtin kehyksessä
const VIHKO := Vector3(-0.2235, 0, 0.0)
const LOMAKE := Vector3(0.075, 0.0012, 0.0)

var out := "user://eu"
var vikoja := 0
var cam: Camera3D
var pirtti: Dictionary
var g: Node3D


func _ok(cond: bool, t: String) -> void:
	print(("KG OK " if cond else "TESTI VIKA ") + t)
	if not cond:
		vikoja += 1


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _snap(nimi: String) -> void:
	await load("res://tools/testit/ruutu.gd").kuva(self, out.path_join("eu_%s.png" % nimi))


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
		"vaiheet":
			await _vaiheet()
		"haeote":
			await _hae_ote()
		"otekuva":
			await _otekuva()
		"haekyna":
			await _hae_kyna()
		"haehartiat":
			await _hae_hartiat()
		"reuna":
			await _reuna()
		"kiinteat":
			await _kiinteat()
		"haereuna":
			await _hae_reuna()
		"haekammen":
			await _hae_kammen()
		"haetyonto":
			await _hae_tyonto()
		"haelepo":
			await _hae_lepo()
		"haeisanta":
			await _hae_isanta()
	print("KG valmis, vikoja %d, kuvat %s" % [vikoja, out])
	get_tree().quit()


## Valo kuten pelissä päivällä: taivaan hajavalo ja aurinko (main.gd _env).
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
	pirtti = Pirtti.rakenna(self, PAIKKA, float(_arg("--kello", "13.4")) * 60.0, true)
	print("KG pirtti rakennettu %.0f ms, pöydän pinta %.4f" % [(Time.get_ticks_usec() - t0) / 1000.0, pirtti.pinta_y])
	cam = Camera3D.new()
	cam.near = 0.01
	add_child(cam)
	cam.current = true


## Kuva pirtin kehyksessä.
func _kuva(nimi: String, silma: Vector3, kohde: Vector3, fov: float) -> void:
	var r: Node3D = pirtti.root
	cam.fov = fov
	cam.current = true
	cam.look_at_from_position(r.to_global(silma), r.to_global(kohde))
	await _frames(3)
	await _snap(nimi)


## Mitatut lohkot kuten eu_mittaus.gd measured().
static func rivit() -> Array:
	return [
		{"fi": 0, "nimi": "Kotipelto", "m2": 7100.0, "piiri": 361.0, "pts": [Vector2(0, 0), Vector2(95, 8), Vector2(104, 70), Vector2(52, 88), Vector2(4, 72)]},
		{"fi": 1, "nimi": "Tienvarsipelto", "m2": 12840.0, "piiri": 482.0, "pts": [Vector2(0, 0), Vector2(150, 0), Vector2(162, 78), Vector2(10, 90)]},
		{"fi": 2, "nimi": "Isopelto", "m2": 23150.0, "piiri": 644.0, "pts": [Vector2(0, 10), Vector2(120, 0), Vector2(190, 40), Vector2(182, 130), Vector2(60, 146), Vector2(6, 90)]},
		{"fi": 3, "nimi": "Ojanvarsi", "m2": 4620.0, "piiri": 300.0, "pts": [Vector2(0, 0), Vector2(120, 14), Vector2(116, 52), Vector2(3, 38)]},
	]


func _paperi(nimi: String, r: Array) -> Control:
	return Paperit.luo(self, nimi, r)


func _mallit() -> void:
	var y: float = pirtti.pinta_y
	var p := Node3D.new()
	(pirtti.root as Node3D).add_child(p)
	p.position = ORIGO + Vector3(0, y, 0)
	var r := rivit()
	var lomake := _paperi("lomake", r)
	var vihko := _paperi("vihko", r)
	var mi := MeshInstance3D.new()
	mi.mesh = Poyta.arkki(Paperit.MITAT)
	mi.material_override = Poyta.paperiaine(lomake.vp.get_texture(), Paperit.MITAT)
	mi.position = LOMAKE
	p.add_child(mi)
	var v := Poyta.vihko(p, vihko.vp.get_texture())
	v.position = VIHKO
	v.rotation.y = 0.05
	# Täytetty osa: rastit, luvut, kumitus ja allekirjoitus
	var s := 1
	for q: Array in [[0, 0, "x"], [0, 4, 0], [0, 5, 7], [0, 6, 1], [1, 1, "x"], [1, 4, 1], [1, 5, 2], [1, 6, 8], [2, 2, "x"], [2, 4, 2], [2, 5, 3], [2, 6, 2], [3, 3, "x"], [3, 4, 9], [3, 5, 4], [3, 6, 6]]:
		var m: Dictionary = Paperit.merkki(q[2], Paperit.ruutu(q[0], q[1]), s)
		m.osuus = 1.0
		s += 1
		lomake.lisaa(m)
		if s % 4 == 1:
			var pi: Dictionary = Paperit.merkki(",", Paperit.ruutu(q[0], 4), s)
			pi.osuus = 1.0
	for i in 4:
		var m: Dictionary = Paperit.merkki([5, 8, 4, 0][i], Paperit.ruutu(4, 3 + i if i > 0 else 4), 40 + i)
		m.osuus = 1.0
	var vaara: Dictionary = Paperit.merkki(8, Paperit.ruutu(4, 5), 77)
	lomake.kumita_loppuun([vaara], Paperit.ruutu(4, 5), 5)
	var nimi: Dictionary = Paperit.merkki("nimi", Paperit.NIMI, 3)
	nimi.osuus = 1.0
	nimi.muste = true
	nimi.vari = Paperit.SININEN
	nimi.lev = 4.0
	lomake.lisaa(nimi)
	lomake.korosta(Paperit.ruutu(4, 0))
	var k := Poyta.lyijykyna(p)
	k.transform = Transform3D(Basis(Vector3(0.4, 0, -1).normalized(), PI / 2.0), Vector3(0.10, 0.0052, 0.085))
	var pk := Poyta.kuulakyna(p)
	pk.transform = Transform3D(Basis(Vector3.BACK, 1.45), Vector3(0.29, 0.008, -0.13))
	var kk := Poyta.kuori(p)
	kk.position = Vector3(0.52, 0.0, -0.18)
	kk.rotation.y = -0.25
	Poyta.opas(p, Vector3(-0.56, 0.0, -0.20), 0.18)
	Poyta.kahvit(p, [[Vector3(0.40, 0, 0.06), 30.0], [Vector3(0.02, 0, -0.36), 200.0]], Vector3(0.20, 0, -0.36), Vector3(-0.28, 0, -0.38))
	await _frames(4)
	await _kuva("1huone", Vector3(-2.6, 1.7, 3.6), Vector3(0.6, 0.9, -1.4), 62.0)
	await _kuva("2hella", Vector3(1.2, 1.5, 0.6), Vector3(2.6, 1.05, -2.2), 50.0)
	await _kuva("3takaseina", Vector3(-0.2, 1.45, 1.2), Vector3(-0.4, 1.15, -2.2), 58.0)
	await _kuva("4takaa", Vector3(0.1, 1.9, -2.0), Vector3(0.0, 0.8, 1.5), 66.0)
	await _kuva("5poyta", Vector3(0.0, 1.55, 1.05), Vector3(0.0, y, -0.02), 48.0)
	await _kuva("6lomake", ORIGO + LOMAKE + Vector3(0, y + 0.42, 0.10), ORIGO + LOMAKE + Vector3(0, y, 0), 34.0)
	await _kuva("7vihko", ORIGO + VIHKO + Vector3(0, y + 0.40, 0.12), ORIGO + VIHKO + Vector3(0, y, 0), 34.0)
	await _kuva("8kyna", ORIGO + Vector3(0.10, y + 0.12, 0.22), ORIGO + Vector3(0.05, y, 0.075), 40.0)
	await _kuva("9kattaus", ORIGO + Vector3(0.02, y + 0.35, 0.10), ORIGO + Vector3(0.02, y, -0.34), 55.0)
	await _kuva("10opas", ORIGO + Vector3(-0.50, y + 0.38, 0.06), ORIGO + Vector3(-0.56, y, -0.20), 45.0)
	await _kuva("11kuori", ORIGO + Vector3(0.50, y + 0.38, 0.10), ORIGO + Vector3(0.50, y, -0.17), 45.0)
	await _kuva("12isanta", ORIGO + Vector3(0.0, y + 0.50, 0.38), ORIGO + Vector3(0.12, y + 0.20, -0.9), 50.0)


# --- Peli -------------------------------------------------------------------------------------------------------------------------------

func _peli() -> void:
	g = Peli.new()
	g.rivit = rivit().slice(0, int(_arg("--lohkoja", "4")))
	g.puuttuu = ["Takapelto"] if _arg("--puuttuu", "0") == "1" else []
	g.pirtti = pirtti
	var m := Maatila.kaisua()
	g.isannan_look = m.isanta_look
	g.emannan_look = m.emanta_look
	g.drunk = float(_arg("--humala", "0"))
	g.bot = true
	g.position = ORIGO + Vector3(0, pirtti.pinta_y, 0)
	(pirtti.root as Node3D).add_child(g)


var pahin := {}  # "vaihe avain_käsi" -> [virhe mm, rajattuja, selite]
var lapi := {}
var _mitta_i := 0
var _edellinen := {}
var _kamera := Transform3D()


func _vaiheet() -> void:
	_peli()
	var ajo: RefCounted = Ajo.new(g)
	var alkuun := Time.get_ticks_msec()
	if _arg("--kuvat", "1") == "1":
		ajo.kuva = _snap
	ajo.ruutu = _mittaa
	await _frames(30)
	var tiedot := [["nurmi", 0.71], ["ohra", 1.28], ["ohra", 2.32], ["nurmi", 0.46]].slice(0, g.rivit.size())
	if _arg("--epaily", "0") == "1":
		tiedot[1][1] = 9.28
	await ajo.pelaa(tiedot, _arg("--huono", "1") == "1")
	for v: String in ajo.viat:
		_ok(false, v)
	_ok(ajo.loppu, "peli loppui")
	print("KG tulos %s, seinäaika %.1f s" % [g.tulos(), (Time.get_ticks_msec() - alkuun) / 1000.0])
	for i in tiedot.size():
		var q: Dictionary = g.tulos().ilmoitus.get(i, {})
		_ok(q.get("kasvi", "") == tiedot[i][0] and is_equal_approx(q.get("ha", 0.0), tiedot[i][1]), "rivi %d: %s" % [i + 1, q])
	for k: String in pahin:
		print("KG käsi %-24s virhe %5.1f mm, rajattuja %d (%s)" % [k, pahin[k][0], pahin[k][1], pahin[k][2]])
		if not "pois" in k:
			_ok(float(pahin[k][0]) < 12.0, "käsi yltää: " + k)
	for k: String in lapi:
		print("KG läpi %-24s %5.1f mm %s" % [k, lapi[k][0] * 1000.0, lapi[k][1]])
		_ok(float(lapi[k][0]) < (0.015 if k.ends_with("siirtymä") else 0.004), "ei läpimenoa: " + k)


## Pinnat laatikoina pelin kehyksessä (keskipiste, koko).
const LAATIKOT := [["pöytä", Vector3(0, -0.02, -0.23), Vector3(2.1, 0.04, 0.90)], ["kuppi", Vector3(0.415, 0.035, -0.135), Vector3(0.07, 0.07, 0.07)],
	["asetti", Vector3(0.415, 0.008, -0.135), Vector3(0.11, 0.014, 0.11)], ["vihko", Vector3(-0.2235, 0.0015, 0.0), Vector3(0.29, 0.003, 0.20)],
	["isännän kuppi", Vector3(0.52, 0.035, -0.50), Vector3(0.07, 0.07, 0.07)], ["isännän asetti", Vector3(0.52, 0.008, -0.50), Vector3(0.11, 0.014, 0.11)],
	["sokerikko", Vector3(0.415, 0.03, -0.32), Vector3(0.075, 0.06, 0.075)], ["pulla", Vector3(-0.29, 0.03, -0.262), Vector3(0.10, 0.06, 0.08)]]
var _i_edellinen := {}


## Isännän kädet: yltääkö käsi kohteeseensa ja meneekö se pöydän tai astioiden läpi.
func _mittaa_isanta() -> void:
	var v: Node3D = g._vaki
	if v.isanta == null or v._asetettu < 4:
		return
	var sk: Skeleton3D = v.isanta.skeleton
	var x: Transform3D = v.isanta.transform * v.isanta.model.transform * sk.transform
	for lr: String in ["_l", "_r"]:
		var l: Dictionary = v._liuku[lr]
		if (l.nyt as Dictionary).is_empty():
			continue
		var kohde: Vector3 = (l.nyt.h as Transform3D).origin
		var liikkuu: bool = kohde.distance_to(_i_edellinen.get(lr, Vector3.INF)) > 0.003
		_i_edellinen[lr] = kohde
		var k := "isäntä %s %s%s" % [g._vaihe, l.avain, lr]
		if not liikkuu:
			var e := (x * sk.get_bone_global_pose(sk.find_bone("hand" + lr))).origin.distance_to(kohde) * 1000.0
			if e > float(pahin.get(k, [0.0])[0]):
				pahin[k] = [e, int(v.isanta.nivel_korjaukset), "t %.2f, vaihe %.2f" % [l.t, g._vt]]
		if _mitta_i % 6 != 0:
			continue
		if float(l.t) < 0.4:
			k += " siirtymä"  # kiertää pöydän reunan: muutaman ruudun hipaisu sallitaan (V-878)
		for p: Vector3 in Pose.limb_points(v.isanta, g, Mitat._luut(lr) + ["lowerarm" + lr]):
			for q: Array in LAATIKOT:
				var d := (p - (q[1] as Vector3)).abs() - (q[2] as Vector3) * 0.5
				var s := -maxf(d.x, maxf(d.y, d.z))
				if s > 0.0015 and s > float(lapi.get(k, [0.0])[0]):
					lapi[k] = [s, "%s, kohta %s, t %.2f, vaihe %.2f" % [q[0], p.snapped(Vector3.ONE * 0.001), l.t, g._vt]]


func _mittaa() -> void:
	_mitta_i += 1
	if g._omat == null or g._done:
		return
	var h: Node3D = g._omat.hahmo
	_mittaa_isanta()
	# Vartalo seuraa kameraa: mitataan vain, kun kamera on paikallaan
	var kamera: Transform3D = g._cam.global_transform
	var kam_liike := kamera.origin.distance_to(_kamera.origin) + kamera.basis.get_rotation_quaternion().angle_to(_kamera.basis.get_rotation_quaternion()) * 0.4
	_kamera = kamera
	for lr: String in ["_l", "_r"]:
		if not g._omat._tyokalut.has(lr) or kam_liike > 0.0012:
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
		if v > pahin[k][0] and l.t > 0.12 and not liikkuu:
			pahin[k][0] = v
			pahin[k][2] = "t %.2f, vaihe %.2f, solu %s" % [l.t, g._vt, g._solu]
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
	if _mitta_i % 12 == 0 and kam_liike < 0.0012 and g._omat._tyokalut.size() == 2:
		var r := Mitat.lapi(h, g)
		if r > 0.002 and r > float(lapi.get("kädet " + g._vaihe, [0.0])[0]):
			lapi["kädet " + g._vaihe] = [r, "ristissä, vaihe %.2f" % g._vt]


# --- Otteiden haku ------------------------------------------------------------------------------------------------------------------------

const AKSELIT := [Vector3(0.65, 1.0, 0.2), Vector3(0.5, 1.0, 0.25), Vector3(0.8, 1.0, 0.2), Vector3(0.6, 1.0, 0.45), Vector3(0.8, 0.9, 0.5), Vector3(0.6, 0.8, 0.7), Vector3(1.0, 0.8, 0.4), Vector3(0.5, 1.0, 0.7)]
const OTEKIERROT := [2.0, 2.25, 2.5]  # 1/24 kierrosta: runko lepää etusormen tyven vieressä eikä lävistä kättä (--osa=haeote)
const PAIKAT := [[0, 0], [0, 6], [3, 1], [3, 5], [6, 6]]


func _pysayta() -> void:
	_peli()
	await _frames(8)
	g.set_process(false)
	var si := _arg("--hartiat", "").split_floats(",")
	if si.size() == 3:
		hartiat = Vector3(si[0], si[1], si[2])
	else:
		hartiat = g.HARTIAT
	_asetu("lomake")
	g.super_kamera()


var hartiat := Vector3.ZERO


func _asetu(kulma: String) -> void:
	var r: Array = g._rajaukset()[kulma]
	g._silma = r[0]
	g._katsekohde = r[1]
	g._fov = r[2]
	g.eye = r[0]
	g._omat.siirto = g._omat.katse().inverse() * (g.SILMA + hartiat - g.eye)
	var k: Vector2 = g._aim_to(r[1])
	g._yaw = PI + wrapf(k.x - PI, -PI, PI)
	g._pitch = k.y


func _virhe(lr: String, o: Dictionary, tf: Transform3D) -> float:
	var h: Node3D = g._omat.hahmo
	var x: Transform3D = h.transform.affine_inverse() * tf * (o.kasi as Transform3D)
	var sk: Skeleton3D = h.skeleton
	var nyt: Basis = (h.model.transform * sk.transform * sk.get_bone_global_pose(sk.find_bone("hand" + lr))).basis.orthonormalized()
	return g._omat.virhe(lr, [o, tf]) * 25.0 + nyt.get_rotation_quaternion().angle_to(x.basis.orthonormalized().get_rotation_quaternion()) + 0.01 * float(h.nivel_korjaukset)


func _piste(q: Array, ylos := 0.0) -> Vector3:
	return g.LOMAKE + Paperit.metreina(Paperit.ruutu(q[0], q[1]).get_center()) + Vector3(0, ylos, 0)


## Käden ja kyynärvarren syvyys pöydän sisällä (m) ja peitto: osuus ruudun ympäristöstä (3 x 3), jonka käsi peittää.
func _haitta(lr: String, q: Array) -> Array:
	var r := Paperit.ruutu(q[0], q[1]).grow(50.0)
	var b := Rect2(g._cam.unproject_position(g.to_global(g.LOMAKE + Paperit.metreina(r.position))), Vector2.ZERO).expand(g._cam.unproject_position(g.to_global(g.LOMAKE + Paperit.metreina(r.end))))
	var ruudut := {}
	var syva := 0.0
	for p: Vector3 in Pose.limb_points(g._omat.hahmo, g, Mitat._luut(lr) + ["lowerarm" + lr]):
		syva = maxf(syva, -p.y if p.z < 0.22 else 0.0)
		var c: Vector2 = g._cam.unproject_position(g.to_global(p))
		if b.has_point(c):
			ruudut[Vector2i(((c - b.position) / b.size * 6.0).floor())] = true
	return [syva, ruudut.size() / 36.0]


## Ote kierrettynä otekohdan ympäri rungon X-akselilla (kierto i/24).
func _kierra(kasi: Transform3D, at: Vector3, i: int) -> Transform3D:
	return Transform3D(Basis(), at) * Transform3D(Basis(Vector3.RIGHT, i * TAU / 24.0), Vector3.ZERO) * Transform3D(Basis(), -at) * kasi


## Käden pinnan kolmiot käden luun kehyksessä (luun omissa yksiköissä kuten pinch: esineen muunnos sisältää mittakaavan).
func _kasipinta(h: Node3D, lr: String) -> Array:
	var tris := []
	var p := Pose.limb_points(h, h, Mitat._luut(lr), 1, null, tris)
	var sk: Skeleton3D = h.skeleton
	var inv: Transform3D = (h.model.transform * sk.transform * sk.get_bone_global_pose(sk.find_bone("hand" + lr))).affine_inverse()
	var q := PackedVector3Array()
	for v in p:
		q.append(inv * v * SUUR)
	return [q, PackedInt32Array(tris)]


const SUUR := 1000.0  # segment_intersects_triangle hylkää millimetrin kolmiot nollana, joten lasketaan suurennettuna


## Kuinka monta mm rungon pätkästä (y0..y1 esineen akselilla) on käden pinnan sisällä. Säteen r verran sivussa olevat rinnakkaisviivat mukana.
func _lavistys(pinta: Array, tf: Transform3D, r: float, y0: float, y1: float) -> float:
	var p: PackedVector3Array = pinta[0]
	var tr: PackedInt32Array = pinta[1]
	var pahin := 0.0
	for s: Vector2 in [Vector2.ZERO, Vector2(1, 0), Vector2(-1, 0), Vector2(0, 1), Vector2(0, -1)]:
		var a := tf * Vector3(s.x * r, y0, s.y * r) * SUUR
		var b := tf * Vector3(s.x * r, y1, s.y * r) * SUUR
		var osumat := []
		for i in range(0, tr.size(), 3):
			var o: Variant = Geometry3D.segment_intersects_triangle(a, b, p[tr[i]], p[tr[i + 1]], p[tr[i + 2]])
			if o != null:
				osumat.append((o as Vector3).distance_to(a) / a.distance_to(b) * (y1 - y0))
		osumat.sort()
		if osumat.size() == 1:
			pahin = maxf(pahin, minf(osumat[0], y1 - y0 - osumat[0]) + 0.002)
		for i in range(0, osumat.size() - 1, 2):
			pahin = maxf(pahin, float(osumat[i + 1]) - float(osumat[i]))
	return pahin * 1000.0


## Kynäote käden kehyksessä: etusormen kylki (sivu), koukistus ja kierto niin, ettei runko lävistä kättä ja se lepää etusormen tyven vieressä.
func _hae_ote() -> void:
	await _pysayta()
	var ch: Node3D = g._omat.hahmo if _arg("--kuka", "oma") == "oma" else g._vaki.isanta
	var lr := _arg("--kasi", "_r")
	var malli := _arg("--malli", "kyna")
	var l := []
	var o: Array = g.OTTEET[malli]
	var r := 0.0035 if malli == "kyna" else 0.005
	var paa := 0.150 if malli == "kyna" else 0.042
	for etu: Array in [[0.7, 0.75, 0.25], [0.55, 0.95, 0.35], [0.45, 0.70, 0.30], [0.85, 0.55, 0.15], [0.9, 0.9, 0.3], [0.6, 0.4, 0.1]]:
		for sivu: float in [0.0, 0.3, 0.6, 0.9, 1.2, 1.5]:
			var opts := {"etu": etu, "muut": g.LOYSA, "kallistus": 0.0, "sivu": sivu}
			var m := Ote.pinch_fit(ch, lr, o[0], opts)
			ch.set_grip(lr, Ote.osittain(ch, m.rots, 1.0, 0.85))
			ch.refresh_pose()
			var pinta := _kasipinta(ch, lr)
			var pohja := Transform3D(m.obj_basis, m.center) * Transform3D(Basis(), Vector3.ZERO)
			for i in 48:
				var tf := pohja * Transform3D(Basis(Vector3.RIGHT, -i * TAU / 48.0), Vector3.ZERO) * Transform3D(Basis(), -(o[1] as Vector3))
				var la := _lavistys(pinta, tf, r * 0.8, (o[1] as Vector3).y + 0.018 if malli == "kyna" else 0.040, paa)
				if la > 1.0:
					continue
				# Etäisyys etusormen tyveen
				var sk: Skeleton3D = ch.skeleton
				var tyvi: Vector3 = (sk.get_bone_global_pose(sk.find_bone("hand" + lr)).affine_inverse() * sk.get_bone_global_pose(sk.find_bone("index_01" + lr))).origin
				var a: Vector3 = tf * Vector3(0, 0.05, 0)
				var b: Vector3 = tf * Vector3(0, paa, 0)
				var d := Geometry3D.get_closest_point_to_segment(tyvi, a, b).distance_to(tyvi) * float(m.scale)
				l.append([d, sivu, etu, i, m.vajaa, la])
	ch.clear_grip(lr)
	l.sort_custom(func(x: Array, y: Array) -> bool: return x[0] < y[0])
	print("KG ote %s%s: %d ehjää, kolmioita %d" % [malli, lr, l.size(), _kasipinta(ch, lr)[1].size() / 3])
	for q: Array in l.slice(0, 24):
		print("KG   tyvestä %.1f mm sivu %.1f etu %s kierto %d/48 vajaa %.1f mm lävistys %.1f mm" % [q[0] * 1000.0, q[1], q[2], q[3], q[4] * 1000.0, q[5]])


## Kynäote läheltä neljästä suunnasta ja rungon lävistys käden pinnasta eri kierroilla.
func _otekuva() -> void:
	await _pysayta()
	var h: Node3D = g._omat.hahmo
	for k: float in OTEKIERROT:
		var o: Dictionary = g.tee_ote("kyna", k)
		var tf: Transform3D = g.kynakehys(_piste([1, 1]))
		g._kyna.transform = tf
		g._omat.paivita(g.kumarrus, {"_r": [o, tf]})
		h.refresh_pose()
		var pinta := _kasipinta(h, "_r")
		var la := []
		for y: float in [0.04, 0.05, 0.06, 0.07, 0.08, 0.09, 0.10, 0.11, 0.12, 0.13]:
			la.append(snappedf(_lavistys(pinta, (o.kasi as Transform3D).affine_inverse(), 0.0035, y, y + 0.010), 0.1))
		print("KG otekuva kierto %.1f lävistys 10 mm pätkittäin %s" % [k, la])
		await _frames(2)
		var c: Vector3 = ORIGO + Vector3(0, pirtti.pinta_y, 0) + tf * Vector3(0, 0.055, 0)
		for i in 4:
			var s: Vector3 = [Vector3(0.02, 0.16, 0.02), Vector3(-0.15, 0.06, 0.03), Vector3(-0.08, 0.10, 0.12), Vector3(0.02, 0.10, -0.14)][i]
			await _kuva("ote_%d_%d" % [roundi(k * 10), i], c + s, c, 42.0)


## Kyynärvarren suunta kädestä pöydän tasossa (1 = suoraan pelaajaan päin) ja käden alin piste (m).
func _luonne(lr: String) -> Array:
	var h: Node3D = g._omat.hahmo
	var sk: Skeleton3D = h.skeleton
	var x: Transform3D = h.transform * h.model.transform * sk.transform
	var d: Vector3 = (x * sk.get_bone_global_pose(sk.find_bone("lowerarm" + lr))).origin - (x * sk.get_bone_global_pose(sk.find_bone("hand" + lr))).origin
	d.y = 0
	var lo := INF
	for p: Vector3 in Pose.limb_points(h, g, Mitat._luut(lr)):
		lo = minf(lo, p.y)
	return [d.normalized().z, lo]


## Kynäote: rungon kierto otteessa, kallistus, otteen kohta rungon ympäri ja kyynärpää nivelrajoissa.
func _hae_kyna() -> void:
	await _pysayta()
	var h: Node3D = g._omat.hahmo
	var l := []
	for k: float in OTEKIERROT:
		var pohja: Dictionary = g.tee_ote("kyna", k, 0, 0.0)
		for ai in AKSELIT.size():
			g.kyna_akseli = AKSELIT[ai]
			for yi in 24:
				g.kyna_kierto = yi * TAU / 24.0
				for ky: Vector3 in [Vector3(1, 0.1, 0.1), Vector3(0.9, 0.5, 0.1), Vector3(0.9, -0.4, 0.2)]:
					var o := pohja.duplicate()
					o.kyynar = ky
					var virhe := 0.0
					for q: Array in PAIKAT:
						var tf: Transform3D = g.kynakehys(_piste(q))
						g._omat.paivita(g.kumarrus, {"_r": [o, tf]})
						h.refresh_pose()
						virhe = maxf(virhe, _virhe("_r", o, tf))
						if virhe > 1.0:
							break
					if virhe < 1.0:
						l.append([virhe, k, ai, yi, ky, o])
	l.sort_custom(func(x: Array, y: Array) -> bool: return x[0] < y[0])
	print("KG kynä: %d kelvollista, hartiat %s" % [l.size(), hartiat])
	if l.is_empty():
		return
	var hyvat := []
	for j in range(0, l.size(), maxi(1, l.size() / 300)):
		var q: Array = l[j]
		g.kyna_akseli = AKSELIT[q[2]]
		g.kyna_kierto = q[3] * TAU / 24.0
		var syva := 0.0
		var peitto := 0.0
		var suunta := 1.0
		var ilma := 0.0
		for p: Array in PAIKAT:
			g._omat.paivita(g.kumarrus, {"_r": [q[5], g.kynakehys(_piste(p))]})
			h.refresh_pose()
			var m := _haitta("_r", p)
			var lu := _luonne("_r")
			syva = maxf(syva, m[0])
			peitto = maxf(peitto, m[1])
			suunta = minf(suunta, lu[0])
			ilma = maxf(ilma, lu[1])
		hyvat.append([q[0] * 2.0 + peitto * 2.0 + maxf(0.0, syva - 0.001) * 120.0 + maxf(0.0, 0.55 - suunta) * 3.0 + maxf(0.0, ilma - 0.006) * 25.0, q[0], peitto, syva * 1000.0, suunta, ilma * 1000.0] + q.slice(1))
	hyvat.sort_custom(func(x: Array, y: Array) -> bool: return x[0] < y[0])
	for q: Array in hyvat.slice(0, 10):
		print("KG   virhe %.2f peitto %.2f läpi %.1f mm varsi %.2f ilmaa %.1f mm kierto %.1f/24 akseli %d rungon ympäri %d/24 kyynär %s" % q.slice(1, 10))
	for j in mini(3, hyvat.size()):
		var q: Array = hyvat[j]
		g.kyna_akseli = AKSELIT[q[7]]
		g.kyna_kierto = q[8] * TAU / 24.0
		for p: Array in [PAIKAT[0], PAIKAT[3]]:
			var tf: Transform3D = g.kynakehys(_piste(p))
			g._kyna.transform = tf
			g._omat.paivita(g.kumarrus, {"_r": [q[10], tf]})
			await _snap("kyna_%d_%d%d" % [j, p[0], p[1]])


## Vartalon paikka valitulle kynäotteelle.
func _hae_hartiat() -> void:
	await _pysayta()
	var h: Node3D = g._omat.hahmo
	var l := []
	for ky: Vector3 in [Vector3(0.9, -0.4, 0.2), Vector3(1.0, 0.0, 0.1), Vector3(0.9, 0.5, 0.1)]:
		var o: Dictionary = g.tee_ote("kyna", NAN, -1, NAN, ky)
		for yi: float in [16.0, 16.5, 17.0, 18.0]:
			g.kyna_kierto = yi * TAU / 24.0
			for seuraa: float in [0.8, 1.6, 2.4]:
				g.kyna_seuraa = seuraa
				for x: float in [-0.03, 0.01, 0.05]:
					for y: float in [0.06, 0.10, 0.14]:
						for z: float in [0.04, 0.09, 0.14]:
							hartiat = Vector3(x, y, z)
							g._omat.siirto = g._omat.katse().inverse() * (g.SILMA + hartiat - g.eye)
							var virhe := 0.0
							var syva := 0.0
							var suunta := 1.0
							var ilma := 0.0
							for q: Array in PAIKAT + [[-1, 0]]:
								var tf: Transform3D = g.kynakehys(_piste(q) if q[0] >= 0 else Vector3(0.272, 0.012, 0.085))
								g._omat.paivita(g.kumarrus, {"_r": [o, tf]})
								h.refresh_pose()
								virhe = maxf(virhe, _virhe("_r", o, tf))
								if virhe > 0.5:
									break
								syva = maxf(syva, _haitta("_r", PAIKAT[0])[0])
								var lu := _luonne("_r")
								suunta = minf(suunta, lu[0])
								if q[0] >= 0:
									ilma = maxf(ilma, lu[1])
							if virhe <= 0.5:
								l.append([virhe * 2.0 + maxf(0.0, syva - 0.001) * 120.0 + maxf(0.0, 0.55 - suunta) * 3.0 + maxf(0.0, ilma - 0.004) * 40.0, virhe, syva * 1000.0, suunta, ilma * 1000.0, ky, yi, seuraa, hartiat])
	l.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	print("KG hartiat: %d kelvollista" % l.size())
	for q: Array in l.slice(0, 14):
		print("KG   virhe %.2f läpi %.1f mm varsi %.2f ilmaa %.1f mm kyynär %s kierto %.0f seuraa %.1f hartiat %s" % q.slice(1))


var _kyynar := Vector3(0.9, 0.1, 0.2)


## Lepäävän vasemman käden sovitus pöytään (kuten bingo_kuvat.gd): kämmenen kannan ja sormenpäiden etäisyys pinnasta.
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
			if p.z < 0.22:
				lo = minf(lo, p.y)
		if lo == INF:
			continue
		rivi += "  %s %.1f" % [osa[0], lo * 1000.0]
		var tavoite := 0.0022 if osa[0] in ["etu", "keski", "nimetön", "pikku"] else 0.0010
		hinta += maxf(0.0, tavoite - lo) * 500.0
		if not osa[0] in ["muut", "varsi", "kämmen"]:
			hinta += maxf(0.0, lo - tavoite - 0.001) * (120.0 if osa[0] != "peukalo" else 40.0)
	if tulosta:
		print("KG lepo hinta %.2f %s kyynär %s: %s" % [hinta, g.lepokasi, _kyynar, rivi])
	return hinta


## Läpimenot (Asento.solids): isäntä ja emäntä pelin eri vaiheissa. Paperi, kynä ja kuori ovat kädessä: ne mitataan
## erikseen (vaiheet, reuna), joten ne ovat piilossa tarkistuksen ajan.
func _kiinteat() -> void:
	_peli()
	var ajo: RefCounted = Ajo.new(g)
	await _frames(30)
	var v: Node3D = g._vaki
	v.isanta.name = "Isäntä"
	v.emanta.name = "Emäntä"
	var tarkista := func(n: String) -> void:
		var piiloon: Array = [g._arkki, g._kuori, v.kyna, g._kyna, g._omat.hahmo].filter(func(o: Variant) -> bool: return o != null and (o as Node3D).visible)
		for o: Node3D in piiloon:
			o.visible = false
		for h: Node3D in [v.isanta, v.emanta]:
			_ok(load("res://tools/testit/asento.gd").solids(h, pirtti.root, 1.6) == 0, "%s: %s ei mene kappaleiden läpi" % [n, h.name])
		for o: Node3D in piiloon:
			o.visible = true
	await ajo.vaihe("alku", 0.9)
	tarkista.call("alku")
	g.press()
	await ajo.vaihe("taytto", 0.3)
	for k in g.rivit.size():
		g.set_row(k, "ohra", 1.28)
	await ajo.kirjoitettu()
	g._anna()
	for q: Array in [["lukee", 1.4], ["varmistus", 0.7]]:
		await ajo.vaihe(q[0], q[1])
		tarkista.call(q[0])
	g.press()
	for q: Array in [["kuittaa", 2.0], ["kuori", 0.5], ["kuori", 1.3], ["loppu", 0.9]]:
		await ajo.vaihe(q[0], q[1])
		tarkista.call(q[0])


## Isännän käden ja kyynärvarren syvyys pöytälevyssä (m): levy 5 cm, reuna -0.45 pirtin kehyksessä.
func _i_syva(lr: String) -> float:
	var s := 0.0
	for p: Vector3 in Pose.limb_points(g._vaki.isanta, pirtti.root, Mitat._luut(lr) + ["lowerarm" + lr]):
		var y: float = pirtti.pinta_y - p.y
		if y > 0.0 and y < 0.08:
			s = maxf(s, minf(y, p.z + 0.45))
	return s


## Isännän kämmen pöydällä pelin kohdissa: käden kääntö ja kyynärpään suunta, joilla varsi kulkee pöydän reunan yli
## kaikilla nojauksilla. Rivi = kääntö, sarake = kyynärpää, arvo = suurin syvyys pöydässä (mm), V = ei yllä.
func _hae_kammen() -> void:
	await _pysayta()
	var v: Node3D = g._vaki
	v.set_process(false)
	var y := Vector3(0, pirtti.pinta_y, 0)
	var kyynarat := [Vector3(0.26, 0.05, 0.13), Vector3(0.40, 0.14, 0.0), Vector3(0.38, 0.23, 0.02), Vector3(0.30, 0.30, 0.05), Vector3(0.20, 0.40, 0.05)]
	print("KG kyynärpäät ", kyynarat)
	for q: Array in [["lepo_l", "_l", Vector3(0.345, 0, -0.330), [0.10, 0.20, 0.30]], ["pitaa_l", "_l", Vector3(0.265, 0.0014, -0.30), [0.20, 0.30]], ["kuori_l", "_l", Vector3(0.262, 0.0014, -0.312), [0.10, 0.26]],
			["poyta_r", "_r", Vector3(-0.115, 0, -0.340), [0.10, 0.26]], ["kuori_r", "_r", Vector3(0.0, 0.0045, -0.30), [0.26]]]:
		for ki in range(-1, 6):
			var rivi := ""
			for ky: Vector3 in kyynarat:
				var o: Dictionary = v.tee_ote("kammen", q[1])
				o.kyynar = ky
				var s := 0.0
				var e := 0.0
				for no: float in q[3]:
					v.isanta.set_override("spine_01", Vector3.RIGHT, -no * 0.55)
					v.isanta.set_override("spine_02", Vector3.RIGHT, -no * 0.45)
					e = maxf(e, _i_virhe(q[1], o, v.kammenkehys((q[2] as Vector3) + y, ki * 0.1 * (1.0 if q[1] == "_l" else -1.0))))
					s = maxf(s, _i_syva(q[1]))
				rivi += " %6.1f%s" % [s * 1000.0, "V" if e > 0.6 else " "]
			print("KG   %s kääntö %.1f:%s" % [q[0], ki * 0.1, rivi])


## Käden pisteet paperin tasoon nähden: [väärällä puolella (m), peukalon puoli]. Peukalo on eri puolella kuin muut sormet ja kämmen.
func _puolet(a: Transform3D) -> Array:
	var v: Node3D = g._vaki
	var inv := (g.transform * a).affine_inverse()
	var sk: Skeleton3D = v.isanta.skeleton
	var karki: Vector3 = inv * (v.isanta.transform * v.isanta.model.transform * sk.transform * sk.get_bone_global_pose(sk.find_bone("thumb_03_l"))).origin
	var puoli := signf(karki.y)
	var vaarin := 0.0
	for osa: Array in [[["thumb_02_l", "thumb_03_l"], puoli], [Mitat._luut("_l").filter(func(n: String) -> bool: return not n.begins_with("thumb")), -puoli]]:
		for p: Vector3 in Pose.limb_points(v.isanta, pirtti.root, osa[0]):
			var q := inv * p
			if absf(q.x) < 0.1485 and absf(q.z) < 0.105:
				vaarin = maxf(vaarin, -q.y * float(osa[1]))
	return [vaarin, puoli]


## Isännän ote lomakkeen reunasta: sormet paperin suuntaan (kulma), sormenpäiden normaali = paperin normaali.
func _hae_reuna() -> void:
	await _pysayta()
	var v: Node3D = g._vaki
	v.set_process(false)
	g._vaihe = "lukee"
	g._palautettu = true
	g._vt = 2.0
	v.isanta.set_override("spine_01", Vector3.RIGHT, -0.10 * 0.55)
	v.isanta.set_override("spine_02", Vector3.RIGHT, -0.10 * 0.45)
	var luku: Transform3D = g._lukuasento()
	var hanella := Transform3D(g.TAKAPERIN, g.KATTEELLA)
	var l := []
	for k: float in [-1.0, 0.0, 1.0]:
		var pohja: Dictionary = v.tee_ote("reuna", "_l", k, 0)
		for puoli: float in [1.0, -1.0]:
			for fi in 24:
				var y := Vector3(cos(fi * TAU / 24.0), 0, sin(fi * TAU / 24.0))  # sormista poispäin
				var z := Vector3(0, puoli, 0)
				for c: Vector2 in [Vector2(-0.134, -0.02), Vector2(-0.134, 0.03), Vector2(-0.134, 0.07), Vector2(-0.12, 0.09), Vector2(-0.09, 0.091), Vector2(-0.05, 0.091)]:
					var r := Transform3D(Basis(y.cross(z), y, z), Vector3(c.x, 0, c.y))
					for ky: Vector3 in [Vector3(0.26, -0.10, 0.13), Vector3(0.30, 0.15, 0.10), Vector3(0.30, 0.30, 0.05), Vector3(0.40, 0.10, 0.0)]:
						var o := pohja.duplicate()
						o.kyynar = ky
						var v1 := _i_virhe("_l", o, g.transform * luku * r)
						if v1 > 0.6:
							continue
						var pu := _puolet(luku)
						if pu[0] > 0.02:
							continue
						var v2 := _i_virhe("_l", o, g.transform * hanella * r)
						var sy := _i_syva("_l")
						l.append([v1 * 2.0 + v2 * 0.7 + float(pu[0]) * 200.0 + sy * 80.0, v1, v2, float(pu[0]) * 1000.0, k, puoli, fi, c, ky, o, r, sy])
	l.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	print("KG reuna: %d kelvollista" % l.size())
	for q: Array in l.slice(0, 10):
		print("KG   lukiessa %.2f pöydällä %.2f väärin %.1f mm kierto %.0f puoli %.0f suunta %d/24 kohta %s kyynär %s" % q.slice(1, 9), " pöydässä %.1f mm" % (float(q[11]) * 1000.0))
	for j in mini(3, l.size()):
		var q: Array = l[j * 3]
		g._arkki.transform = luku
		_i_virhe("_l", q[9], g.transform * luku * (q[10] as Transform3D))
		var c: Vector3 = g.transform * luku * (q[10] as Transform3D).origin
		await _kuva("reuna_%d_a" % j, c + Vector3(0.05, 0.10, 0.45), c, 40.0)
		await _kuva("reuna_%d_b" % j, c + Vector3(0.16, 0.34, -0.10), c, 40.0)
		g._arkki.transform = hanella
		_i_virhe("_l", q[9], g.transform * hanella * (q[10] as Transform3D))
		await _kuva("reuna_%d_c" % j, Vector3(0.10, 1.30, 0.20), Vector3(0.18, 0.76, -0.45), 34.0)


## Isännän vasen käsi lomakkeen reunassa lukiessa: joka sormen paikka paperin tasoon nähden (mm; peukalo eri puolella kuin muut).
func _reuna() -> void:
	await _pysayta()
	var v: Node3D = g._vaki
	v.set_process(false)
	g._vaihe = "lukee"
	g._palautettu = true
	g._vt = 2.0
	v.isanta.set_override("spine_01", Vector3.RIGHT, -0.10 * 0.55)
	v.isanta.set_override("spine_02", Vector3.RIGHT, -0.10 * 0.45)
	var a: Transform3D = g._lukuasento()
	g._arkki.transform = a
	(g._arkki.material_override as ShaderMaterial).set_shader_parameter("notko", 0.012)
	var o: Dictionary = v.ote("reuna", "_l")
	var virhe := _i_virhe("_l", o, g.transform * a * v.REUNA)
	print("KG reuna virhe %.2f" % virhe)
	var inv: Transform3D = (g.transform * a).affine_inverse()
	for s: String in ["thumb", "index", "middle", "ring", "pinky", "hand"]:
		var luut := ["hand_l"] if s == "hand" else ["%s_01_l" % s, "%s_02_l" % s, "%s_03_l" % s]
		var lo := INF
		var hi := -INF
		var syvin := 0.0
		for p: Vector3 in Pose.limb_points(v.isanta, pirtti.root, luut):
			var q := inv * p
			if absf(q.x) < 0.1485 and absf(q.z) < 0.105:
				lo = minf(lo, q.y)
				hi = maxf(hi, q.y)
				syvin = maxf(syvin, 0.105 - q.z)
		print("KG   %-7s y %.1f … %.1f mm, reunasta %.1f mm" % [s, lo * 1000.0, hi * 1000.0, syvin * 1000.0])
	await _frames(2)
	var c: Vector3 = g.transform * a * v.REUNA.origin
	await _kuva("reuna_0", c + Vector3(0.05, 0.10, 0.40), c, 40.0)
	await _kuva("reuna_1", c + Vector3(0.32, 0.12, -0.02), c, 40.0)
	await _kuva("reuna_2", c + Vector3(0.10, 0.36, -0.14), c, 40.0)


## Lomakkeen työntö levosta loppuun: paljonko hiha peittää kuvasta (ruutuja 32 x 18:sta), hyppääkö kyynärpää
## (nivelrajakorjaus valitsee toisen ratkaisun) ja meneekö varsi pöytään.
func _hae_tyonto() -> void:
	await _pysayta()
	var h: Node3D = g._omat.hahmo
	var kam := get_viewport().get_camera_3d()
	var lepo: Dictionary = g.tee_ote("lepo", NAN, -1, NAN, Vector3.ZERO, "_l")
	var lepo_h: Transform3D = g.lepokehys(Vector3(g.lepokasi.x, 0.0, g.lepokasi.z), g.lepokasi.kaanto) * (lepo.kasi as Transform3D)
	var l := []
	for ky: Vector3 in [Vector3(0.9, 0.5, 0.1), Vector3(0.9, 0.2, 0.15), Vector3(0.9, 0.0, 0.2), Vector3(0.9, -0.3, 0.2), Vector3(0.9, -0.7, 0.2)]:
		var o: Dictionary = g.tee_ote("tyonto", NAN, -1, NAN, ky, "_l")
		for a: Vector2 in [Vector2(0.15, 0.055), Vector2(0.30, 0.036)]:
			for kaanto: float in [-0.6, -0.45, -0.3, -0.15, 0.0]:
				for x: float in [-0.03, 0.03]:
					g.tyonto = {"nokka": a.x, "korkeus": a.y, "kaanto": kaanto, "x": x}
					var q := {"virhe": 0.0, "syva": 0.0, "hyppy": 0.0, "peitto": 0}
					var ed := Vector3.INF
					for i in 15:
						var u := smoothstep(0.0, 1.0, i / 8.0)
						var kohde: Transform3D = g.tyontokehys(clampf((i - 8) / 6.0, 0.0, 1.0)) * (o.kasi as Transform3D)
						var tila := {"rots": o.rots, "kasi": Transform3D(), "kyynar": (lepo.kyynar as Vector3).lerp(ky, u)}
						var tf: Transform3D = g._vali(lepo_h, kohde, u)
						g._omat.paivita(g.kumarrus, {"_l": [tila, tf]})
						h.refresh_pose()
						q.virhe = maxf(q.virhe, _virhe("_l", tila, tf))
						var kp: Vector3 = (h.transform * h.model.transform * h.skeleton.transform * h.skeleton.get_bone_global_pose(h.skeleton.find_bone("lowerarm_l"))).origin
						if ed != Vector3.INF:
							q.hyppy = maxf(q.hyppy, kp.distance_to(ed))
						ed = kp
						var ruudut := {}
						for p: Vector3 in Pose.limb_points(h, g, ["lowerarm_l", "upperarm_l", "hand_l"]):
							if p.z < 0.22:
								q.syva = maxf(q.syva, -p.y)
							var w := g.to_global(p)
							if not kam.is_position_behind(w):
								var s := kam.unproject_position(w) / get_viewport().get_visible_rect().size * Vector2(32, 18)
								if s.x >= 0.0 and s.y >= 0.0 and s.x < 32.0 and s.y < 18.0:
									ruudut[Vector2i(s)] = true
						q.peitto = maxi(q.peitto, ruudut.size())
					l.append([q.virhe * 60.0 + q.syva * 2500.0 + maxf(0.0, q.hyppy - 0.05) * 400.0 + q.peitto * 0.5, q, ky, g.tyonto.duplicate(), o])
	l.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	for q: Array in l.slice(0, 12) + l.slice(-2):
		print("KG   %.1f virhe %.2f läpi %.1f mm hyppy %.0f mm peitto %d kyynär %s %s" % [q[0], q[1].virhe, q[1].syva * 1000.0, q[1].hyppy * 1000.0, q[1].peitto, q[2], q[3]])
	for j in 2:
		g.tyonto = l[j][3]
		for u: float in [0.0, 1.0]:
			g._omat.paivita(g.kumarrus, {"_l": [l[j][4], g.tyontokehys(u)]})
			await _snap("tyonto_%d_%d" % [j, roundi(u)])


func _hae_lepo() -> void:
	await _pysayta()
	var alku: Dictionary = g.lepokasi.duplicate()
	var kaikki := []
	for ky: Vector3 in [Vector3(0.9, 0.1, 0.2), Vector3(0.9, -0.4, 0.2)]:
		for a: Array in [[0.0125, 0.30, 0.97, -0.25], [0.0, 0.45, 0.9, -0.5], [-0.12, 0.2, 0.7, -0.1], [0.0, 0.1, 0.4, -0.35]]:
			_kyynar = ky
			g.lepokasi = alku.duplicate()
			g.lepokasi.kallistus = a[0]
			g.lepokasi.nokka = a[1]
			g.lepokasi.sormet = a[2]
			g.lepokasi.kaanto = a[3]
			kaikki.append([_sovita_lepo(), ky, g.lepokasi.duplicate()])
	kaikki.sort_custom(func(x: Array, y: Array) -> bool: return x[0] < y[0])
	for i in 2:
		_kyynar = kaikki[i][1]
		g.lepokasi = kaikki[i][2]
		_lepohinta(true)
		await _snap("lepo_%d" % i)


func _sovita_lepo() -> float:
	var askel := {"korkeus": 0.006, "nokka": 0.12, "kallistus": 0.10, "sormet": 0.15, "peukalo": 0.25, "kaanto": 0.15}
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
	return paras


## Isännän otteet: kynä allekirjoituksessa ja levossa, lomakkeen reuna pöydällä ja lukiessa. Virhe = käden luun ero kohteesta.
func _i_virhe(lr: String, o: Dictionary, tf: Transform3D) -> float:
	var v: Node3D = g._vaki
	var n := {"h": tf * (o.kasi as Transform3D), "rots": o.rots, "kyynar": o.kyynar}
	v.vie(lr, n)
	v.isanta.refresh_pose()
	var sk: Skeleton3D = v.isanta.skeleton
	var x: Transform3D = v.isanta.transform * v.isanta.model.transform * sk.transform * sk.get_bone_global_pose(sk.find_bone("hand" + lr))
	return x.origin.distance_to(n.h.origin) * 25.0 + x.basis.orthonormalized().get_rotation_quaternion().angle_to((n.h as Transform3D).basis.orthonormalized().get_rotation_quaternion())


func _hae_isanta() -> void:
	await _pysayta()
	var v: Node3D = g._vaki
	v.set_process(false)
	var root: Node3D = pirtti.root
	for no: float in [0.10, 0.20, 0.30]:
		v.isanta.set_override("spine_01", Vector3.RIGHT, -no * 0.55)
		v.isanta.set_override("spine_02", Vector3.RIGHT, -no * 0.45)
		v.isanta.refresh_pose()
		var etu := -INF
		for p: Vector3 in Pose.limb_points(v.isanta, root, ["pelvis", "spine_01", "spine_02", "spine_03"]):
			if p.y > 0.66 and p.y < 0.80:
				etu = maxf(etu, p.z)
		print("KG isännän vatsa nojaus %.2f: z %.3f (pöydän reuna -0.450)" % [no, etu])
	var py: float = pirtti.pinta_y
	var gt := func(q: Transform3D) -> Transform3D: return g.transform * q
	var allek: Transform3D = gt.call(Transform3D(g.TAKAPERIN * Basis(Vector3.UP, 0.10), g.POYDALLA))
	var kohdat := []
	for x: float in [20.0, 280.0, 540.0]:
		kohdat.append(allek * (Paperit.metreina(Paperit.NIMI.position + Vector2(x, 60)) + Vector3(0, 0.0006, 0)))
	v.isanta.set_override("spine_01", Vector3.RIGHT, -0.30 * 0.55)
	v.isanta.set_override("spine_02", Vector3.RIGHT, -0.30 * 0.45)
	var l := []
	var ky0: Vector3 = v.KYNALEPO + Vector3(0, py + 0.012, 0)
	for k: float in OTEKIERROT:
		var pohja: Dictionary = v.tee_ote("kyna", "_r", k, 0)
		for ai in AKSELIT.size():
			v.kyna_akseli = AKSELIT[ai]
			for yi in 24:
				v.kyna_kierto = yi * TAU / 24.0
				if true:
					var o := pohja.duplicate()
					for ky: Vector3 in [Vector3(0.24, -0.06, 0.22), Vector3(0.30, 0.10, 0.10), Vector3(0.20, -0.20, 0.10)]:
						o.kyynar = ky
						var virhe := 0.0
						for p: Vector3 in [ky0] + kohdat:
							virhe = maxf(virhe, _i_virhe("_r", o, v.kynan_kehys(p)))
							if virhe > 0.8:
								break
						if virhe < 0.8:
							var syva := 0.0
							var ilma := 1.0
							for p: Vector3 in Pose.limb_points(v.isanta, root, Mitat._luut("_r") + ["lowerarm_r"]):
								if p.z > -0.45:
									syva = maxf(syva, py - p.y)
									ilma = minf(ilma, p.y - py)
							var sk: Skeleton3D = v.isanta.skeleton
							var x: Transform3D = v.isanta.transform * v.isanta.model.transform * sk.transform
							var d: Vector3 = v.ISTUJA.inverse() * ((x * sk.get_bone_global_pose(sk.find_bone("lowerarm_r"))).origin - (x * sk.get_bone_global_pose(sk.find_bone("hand_r"))).origin)
							var kyynar_y: float = (x * sk.get_bone_global_pose(sk.find_bone("lowerarm_r"))).origin.y
							d.y = 0
							d = d.normalized()
							l.append([virhe * 2.0 + maxf(0.0, 0.25 - d.z) * 3.0 + maxf(0.0, 0.1 - d.x) * 3.0 + maxf(0.0, kyynar_y - py - 0.10) * 8.0 + 0.02 * float(v.isanta.nivel_korjaukset) + maxf(0.0, syva - 0.001) * 100.0 + maxf(0.0, ilma - 0.004) * 40.0, virhe, syva * 1000.0, ilma * 1000.0, k, ai, yi, ky, o.duplicate()])
	l.sort_custom(func(x: Array, y: Array) -> bool: return x[0] < y[0])
	print("KG isännän kynä: %d kelvollista" % l.size())
	for q: Array in l.slice(0, 8):
		print("KG   virhe %.2f läpi %.1f mm ilmaa %.1f mm kierto %.1f/24 akseli %d rungon ympäri %d/24 kyynär %s" % q.slice(1, 8))
	if not l.is_empty():
		g._arkki.transform = g.transform.affine_inverse() * allek
		var nahty := {}
		for q: Array in l:
			var j := nahty.size()
			if j >= 6 or nahty.has([q[4], q[5], q[6]]):
				continue
			nahty[[q[4], q[5], q[6]]] = true
			v.kyna_akseli = AKSELIT[q[5]]
			v.kyna_kierto = q[6] * TAU / 24.0
			var tf: Transform3D = v.kynan_kehys(kohdat[1])
			_i_virhe("_r", q[8], tf)
			v.kyna.transform = tf
			await _kuva("isannan_kyna_%d" % j, Vector3(-0.10, 1.25, 0.20), Vector3(0.06, 0.78, -0.42), 30.0)
	if _arg("--vain", "") == "kyna":
		return
	# Vasen käsi lomakkeen reunassa: pöydän reunan yli tuleva, luettava ja alas laskettu
	v.isanta.set_override("spine_01", Vector3.RIGHT, -0.10 * 0.55)
	v.isanta.set_override("spine_02", Vector3.RIGHT, -0.10 * 0.45)
	var r := []
	var pohjat := [v.tee_ote("reuna", "_l", 0.0, 0), v.tee_ote("reuna", "_l", 0.0, 1)]
	var hanella := Transform3D(g.TAKAPERIN, g.KATTEELLA)
	for x: float in [-0.125, -0.095, -0.06]:
		for lx: float in [0.08, 0.14, 0.20]:
			for ly: float in [0.22, 0.28, 0.34]:
				for lz: float in [-0.66, -0.58, -0.50]:
					for kall: float in [0.75, 1.0]:
						var luku := Transform3D(g.TAKAPERIN * Basis(Vector3.RIGHT, kall), Vector3(lx, ly, lz))
						for kaanto in 2:
							for i in range(0, 24, 2):
								var o: Dictionary = pohjat[kaanto].duplicate()
								o.kasi = _kierra(o.kasi, Vector3.ZERO, i)
								var ote := Transform3D(v.REUNA.basis, Vector3(x, 0, 0.092))
								for ky: Vector3 in [Vector3(0.22, -0.20, 0.16), Vector3(0.30, 0.0, 0.10)]:
									o.kyynar = ky
									var virhe := _i_virhe("_l", o, gt.call(luku) * ote)
									if virhe > 0.7:
										continue
									var v2 := _i_virhe("_l", o, gt.call(hanella) * ote)
									r.append([maxf(virhe, v2 * 0.7), virhe, v2, x, Vector3(lx, ly, lz), kall, kaanto, i, ky, o.duplicate(), ote])
	r.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	print("KG isännän reuna: %d kelvollista" % r.size())
	for q: Array in r.slice(0, 10):
		print("KG   lukiessa %.2f pöydällä %.2f x %.3f paikka %s kallistus %.2f kääntö %d kierto %d/24 kyynär %s" % q.slice(1, 9))
	if not r.is_empty():
		var q: Array = r[0]
		for k in 2:
			var a := Transform3D(g.TAKAPERIN * Basis(Vector3.RIGHT, q[5]), q[4]) if k == 0 else hanella
			g._arkki.transform = a
			_i_virhe("_l", q[9], gt.call(a) * (q[10] as Transform3D))
			await _kuva("isannan_reuna_%d" % k, Vector3(0.75, 1.35, 0.10), Vector3(0.12, 0.92, -0.42), 40.0)
			await _kuva("isannan_reuna_%d_edesta" % k, Vector3(0.05, 1.25, 0.45), Vector3(0.12, 0.98, -0.50), 40.0)
