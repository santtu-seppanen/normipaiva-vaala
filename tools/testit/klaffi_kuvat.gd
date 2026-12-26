extends Node3D
## Klaffipöytä (klaffipoyta.gd) ilman koko maailmaa: retkipöytä (retkipoyta.gd), tavarat ja askartelupeli.
## aja.sh tscn tools/testit/klaffi_kuvat.tscn -- --osa=poyta
##   poyta: retkipöytä salkusta auki vaihe vaiheelta ja lähikuvat.
##   tavarat: pakkaukset, vihko, ruudukko ja huivi lähikuvina, mitat koko():n mukaan.
##   hae: otteiden haku nivelrajoissa (--ote=esine|liina|reuna|osoitus|lepo).
##   vaiheet: peli alusta loppuun ohjelman pelaamana, kuva joka vaiheesta ja tarkistukset.
##   kiinteat: koko peli, käsien läpimenot joka ruudussa (pöytä, pinot, ruudukon tavarat, huivi, vihko) ja rintakehä kuvassa.
##   reunat: käsien ero levyjen reunoista avauksen ja taiton joka ruudussa.
##   ulottuvuus, vartalo, hieno: hartioiden paikat ja tavaraotteen hienosäätö (otteita muutettaessa).

const Poyta := preload("res://scripts/retkipoyta.gd")
const Tavarat := preload("res://scripts/klaffi_tavarat.gd")
const Esineet := preload("res://scripts/klaffi_esineet.gd")
const Peli := preload("res://scripts/klaffipoyta.gd")
const Reseptit := preload("res://scripts/reseptit.gd")
const Pose := preload("res://scripts/pose.gd")
const Ote := preload("res://scripts/ote.gd")
const B := preload("res://scripts/build.gd")
const S := preload("res://scripts/sisustus.gd")
const K := preload("res://scripts/kalusteet.gd")

var out := "user://klaffi"
var vikoja := 0
var cam: Camera3D
var g: Peli
var varasto: Varasto


## main.gd:n varasto pienoiskoossa: samat säännöt kuin _jatka_laake().
class Varasto extends Node:
	const LAAKE_JATKO_MAX := 4
	var craft_known := {}
	var laake := {"burana": 2, "panadol": 3, "panacod": 1, "tramal": 1, "opiaatti": 2, "perv": 2, "sokeri": 1, "turbohiiva": 1}

	func _craft_stock(k: String) -> int:
		return laake.get(k, 0)

	func _craft_items() -> Array:
		return laake.keys().filter(func(k: String) -> bool: return laake[k] > 0)

	func _craft_learn() -> void:
		for id: String in Reseptit.IDS:
			var rc: Dictionary = Reseptit.RECIPES[id]
			if _craft_stock(rc.agent) > 0 and laake.keys().any(func(k: String) -> bool: return Reseptit.base(k) == rc.drug and laake[k] > 0):
				craft_known[id] = true

	func _craft_do(id: String, avain: String) -> String:
		var rc: Dictionary = Reseptit.RECIPES[id]
		laake[avain] -= 1
		laake[rc.agent] -= 1
		var t: int = Reseptit.tier(avain) + int(rc.cuts)
		var ulos := "%s~%d" % [rc.drug, t]
		laake[ulos] = laake.get(ulos, 0) + int(rc.yield)
		return "%s → %d annosta, teho %d %%." % [rc.name, int(rc.yield), roundi(100.0 * pow(0.5, t))]


func _ok(cond: bool, t: String) -> void:
	print(("KG OK " if cond else "TESTI VIKA ") + t)
	if not cond:
		vikoja += 1


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame
		if mittaus:
			_mittaa()


func _snap(nimi: String) -> void:
	await load("res://tools/testit/ruutu.gd").kuva(self, out.path_join("kl_%s.png" % nimi))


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
	cam = Camera3D.new()
	cam.near = 0.01
	add_child(cam)
	cam.current = true
	match _arg("--osa", "poyta"):
		"poyta":
			await _poyta()
		"tavarat":
			await _tavarat()
		"vaiheet":
			await _vaiheet()
		"hae":
			await _hae()
		"vartalo":
			await _vartalo()
		"hieno":
			await _hieno()
		"kiinteat":
			await _kiinteat()
		"reunat":
			await _reunat()
		"ulottuvuus":
			await _ulottuvuus()
	print("KG valmis, vikoja %d, kuvat %s" % [vikoja, out])
	get_tree().quit()


func _ymparisto(taso: float) -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.45, 0.45, 0.47)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.85, 0.87, 0.92)
	env.ambient_light_energy = taso
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	var sky := Sky.new()
	sky.sky_material = ProceduralSkyMaterial.new()
	env.sky = sky
	env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)


func _kuva(nimi: String, silma: Vector3, kohde: Vector3, fov: float) -> void:
	cam.fov = fov
	cam.look_at_from_position(silma, kohde)
	await _frames(3)
	await _snap(nimi)


func _maa() -> void:
	_ymparisto(0.45)
	var l := DirectionalLight3D.new()
	l.light_energy = 1.5
	l.light_color = Color(1.0, 0.95, 0.86)
	l.shadow_enabled = true
	l.rotation_degrees = Vector3(-48, -35, 0)
	add_child(l)
	S.laatikko(self, Vector3(8, 0.04, 8), Vector3(0, -Poyta.KORKEUS - 0.02, 0), B.mat(Color(0.30, 0.34, 0.20)))


func _poyta() -> void:
	_maa()
	var t0 := Time.get_ticks_usec()
	var p := Poyta.rakenna(self)
	print("KG pöytä %.1f ms" % ((Time.get_ticks_usec() - t0) / 1000.0))
	# Jalat maassa ja mikään osa ei mene maan alle missään avautumisen vaiheessa
	for i in 41:
		Poyta.avaa(p, i / 40.0)
		var alin := INF
		for mi: MeshInstance3D in (p.juuri as Node3D).find_children("*", "MeshInstance3D", true, false):
			var bb := mi.global_transform * mi.mesh.get_aabb()
			alin = minf(alin, bb.position.y)
		if i in [0, 10, 20, 30, 40] or alin < -Poyta.KORKEUS - 0.003:
			print("KG   auki %.2f: alin %.1f mm maasta" % [i / 40.0, (alin + Poyta.KORKEUS) * 1000.0])
		if i == 40:
			_ok(absf(alin + Poyta.KORKEUS) < 0.004, "jalat maassa (%.1f mm)" % ((alin + Poyta.KORKEUS) * 1000.0))
	for u: float in [0.0, 0.3, 0.55, 0.75, 1.0]:
		Poyta.avaa(p, u)
		await _kuva("p_auki_%03d" % int(u * 100), Vector3(0.95, 0.55, 1.35), Vector3(0, -0.30, 0), 42.0)
	await _kuva("p_alta", Vector3(0.75, -0.52, 0.75), Vector3(0, -0.10, 0), 50.0)
	await _kuva("p_kulma", Vector3(0.62, 0.22, 0.52), Vector3(0.36, -0.03, 0.22), 30.0)
	await _kuva("p_taitto", Vector3(0.10, 0.28, 0.52), Vector3(0.0, 0.0, 0.20), 34.0)
	Poyta.avaa(p, 0.0)
	await _kuva("p_salkku", Vector3(0.75, -0.75, 0.55), Vector3(0, -0.28, 0), 34.0)


func _tavarat() -> void:
	_maa()
	var p := Poyta.rakenna(self)
	Esineet.ruudukko(p)
	var v := Esineet.vihko(self)
	v.sivu.opitut = {"oksi_burana": true, "perv_panadol": true, "perv_sokeri": true}
	var h := Esineet.huivi(self)
	Esineet.aseta(h, Esineet.LEPO_TAKA, Esineet.LEPO_ETU, [])
	var avaimet := ["burana", "panadol", "panacod", "tramal", "opiaatti", "perv", "opiaatti~1", "perv~2", "sokeri", "turbohiiva"]
	for i in avaimet.size():
		var t0 := Time.get_ticks_usec()
		var t := Tavarat.tavara(avaimet[i])
		t.position = Vector3(0.145 + (i % 4) * 0.078, 0.0004, -0.11 + (i / 4) * 0.09)
		add_child(t)
		var k: Vector3 = Tavarat.koko(avaimet[i])
		var bb := AABB()
		for mi: MeshInstance3D in t.find_children("*", "MeshInstance3D", true, false):
			var b := t.global_transform.affine_inverse() * mi.global_transform * mi.mesh.get_aabb()
			bb = b if bb.size == Vector3.ZERO else bb.merge(b)
		print("KG   %s: %.1f ms, koko %s, todellinen %s" % [avaimet[i], (Time.get_ticks_usec() - t0) / 1000.0, k, bb])
		_ok(bb.size.x < k.x + 0.003 and bb.size.z < k.z + 0.003 and bb.end.y < k.y + 0.002, "%s mitoissaan" % avaimet[i])
		var l := Esineet.lappu(self, t.position + Vector3(0, 0, 0.034), i)
		l.teksti.text = "×%d" % (1 + i % 3)
	for q: Array in [[1, "opiaatti"], [4, "burana"]]:
		var t := Tavarat.tavara(q[1])
		t.position = Esineet.ruutu(q[0]) + Vector3(0, 0.0008, 0)
		add_child(t)
	await _kuva("t_poyta", Vector3(0.0, 0.53, 0.42), Vector3(0, 0, -0.01), 50.0)
	await _kuva("t_oikea", Vector3(0.26, 0.24, 0.26), Vector3(0.26, 0, -0.02), 48.0)
	await _kuva("t_vihko", Vector3(-0.24, 0.36, 0.10), Vector3(-0.305, 0, -0.15), 42.0)
	await _kuva("t_huivi", Vector3(0.02, 0.26, 0.16), Vector3(-0.055, 0, -0.14), 45.0)
	var peitto := [[Vector2(-0.055, -0.031), Vector2(0.035, 0.024), 0.007], [Vector2(-0.055, 0.055), Vector2(0.037, 0.024), 0.020]]
	var t1 := Time.get_ticks_usec()
	Esineet.aseta(h, -0.112, 0.06, peitto, Vector3(-0.03, 0.055, 0.06))
	print("KG huivi %.1f ms" % ((Time.get_ticks_usec() - t1) / 1000.0))
	await _kuva("t_huivi_veto", Vector3(-0.02, 0.42, 0.36), Vector3(-0.055, 0.02, 0.04), 44.0)
	Esineet.aseta(h, -0.112, 0.203, peitto)
	await _kuva("t_huivi_paalla", Vector3(-0.02, 0.42, 0.36), Vector3(-0.055, 0.02, 0.04), 44.0)


# --- Peli -----------------------------------------------------------------------------------------------------------------------

func _peli(botti := true) -> void:
	_maa()
	varasto = Varasto.new()
	add_child(varasto)
	g = Peli.new()
	g.game = varasto
	g.bot = botti
	g.huutelijat = [{"nimi": "Esa", "paikka": Vector3(-1.6, 0.9, -2.2), "mista": ""}]
	add_child(g)


func _odota(raja := 12.0) -> void:
	for i in int(raja * 60.0):
		await get_tree().process_frame
		if mittaus:
			_mittaa()
		if not is_instance_valid(g) or not g.kiireinen():
			return
	_ok(false, "käsi jäi työhön (%s %s)" % [g._teko, g._vaihe])


func _hetkeen(ehto: Callable, raja := 8.0) -> void:
	for i in int(raja * 60.0):
		if ehto.call():
			return
		await get_tree().process_frame
		if mittaus:
			_mittaa()
	_ok(false, "hetkeä ei tullut")


func _tee(laji: String, i: Variant = 0) -> void:
	_ok(g.valitse(laji, i), "kohde %s %s" % [laji, i])
	await _frames(8)
	g._action()


func _vaiheet() -> void:
	_peli()
	seed(5)
	for q: Array in [["1_salkku", 0.20], ["2_avaus", 0.80], ["3_jalat", 1.45], ["4_jako", 2.30]]:
		await _hetkeen(func() -> bool: return g._vt >= q[1])
		await _snap(q[0])
	await _odota()
	await _frames(30)
	await _snap("5_alku")
	await _tee("pino", "opiaatti")
	await _hetkeen(func() -> bool: return g._teko.get("laji", "") == "ota" and g._teko.t > 0.17)
	await _snap("6_ote")
	await _odota()
	_ok(g._held == "opiaatti" and g._avail("opiaatti") == 1, "oksikodoni kädessä, pinossa %d" % g._avail("opiaatti"))
	g.valitse("ruutu", 1)
	await _frames(25)
	await _snap("7_kadessa")
	g._action()
	await _hetkeen(func() -> bool: return g._teko.get("laji", "") == "laita" and g._teko.t > 0.22)
	await _snap("8_lasku")
	await _odota()
	await _tee("pino", "panadol")
	await _odota()
	await _tee("ruutu", 1)
	await _odota()
	_ok(g._held == "panadol", "varattuun ruutuun ei saa laskea")
	await _tee("ruutu", 4)
	await _odota()
	_ok(g._match().is_empty(), "väärä jatke ei täsmää")
	await _tee("huivi")
	await _frames(20)
	await _snap("9_ei_tasmaa")
	_ok(varasto.laake.panadol == 3, "väärä muoto ei kuluta")
	g._alt_action()
	await _frames(5)
	await _odota()
	_ok(g._cells.count("") == 9 and g._held == "", "Q tyhjentää ruudukon")
	for q: Array in [["opiaatti", 1], ["burana", 4]]:
		await _tee("pino", q[0])
		await _odota()
		await _tee("ruutu", q[1])
		await _odota()
	_ok(g._match().get("id", "") == "oksi_burana", "muoto täsmää: %s" % g._match())
	g.valitse("vihko")
	await _frames(70)
	await _snap("10_vihko")
	g.valitse("huivi")
	await _frames(50)
	await _snap("11_tasmaa")
	g._action()
	for q: Array in [["12_huiviin", 0.32], ["13_veto", 0.62], ["14_paalla", 0.98], ["15_naps", 1.31], ["16_naps2", 1.52], ["17_pois", 2.02], ["18_nippu", 2.36], ["19_vienti", 2.74]]:
		await _hetkeen(func() -> bool: return g._teko.get("laji", "") == "taika" and g._teko.t >= q[1])
		await _snap(q[0])
	await _odota()
	await _frames(30)
	await _snap("20_valmis")
	_ok(varasto.laake.get("opiaatti~1", 0) == 2 and varasto.laake.burana == 1 and varasto.laake.opiaatti == 1, "varasto %s" % varasto.laake)
	_ok(g._cells.count("") == 9 and int(g._pinot["opiaatti~1"].n) == 2, "nippu pinossa")
	# Näppäinpolku: jokaiseen kohteeseen pääsee nuolilla
	var nahty := {}
	g.valitse("ruutu", 4)
	var jono := [[g._kohde.laji, g._kohde.i]]
	while not jono.is_empty():
		var n: Array = jono.pop_back()
		if nahty.has(str(n)):
			continue
		nahty[str(n)] = true
		for d: Vector2 in [Vector2(1, 0), Vector2(-1, 0), Vector2(0, 1), Vector2(0, -1)]:
			g.valitse(n[0], n[1])
			g.askella(d)
			jono.append([g._kohde.laji, g._kohde.i])
	_ok(nahty.size() == g.kohteet().size(), "nuolilla pääsee %d / %d kohteeseen" % [nahty.size(), g.kohteet().size()])
	var loppui := [false]
	g.finished.connect(func() -> void: loppui[0] = true)
	g._quit()
	await _hetkeen(func() -> bool: return g._vt >= 0.62)
	await _snap("21_kasaan")
	await _hetkeen(func() -> bool: return loppui[0])
	_ok(loppui[0], "peli loppui taittoon")


# --- Otteiden haku --------------------------------------------------------------------------------------------------------------

func _virhe(lr: String, o: Dictionary, tf: Transform3D) -> float:
	var h: Node3D = g._omat.hahmo
	var x: Transform3D = h.transform.affine_inverse() * tf * (o.kasi as Transform3D)
	var sk: Skeleton3D = h.skeleton
	var nyt: Basis = (h.model.transform * sk.transform * sk.get_bone_global_pose(sk.find_bone("hand" + lr))).basis.orthonormalized()
	return g._omat.virhe(lr, [o, tf]) * 25.0 + nyt.get_rotation_quaternion().angle_to(x.basis.orthonormalized().get_rotation_quaternion()) + 0.01 * float(h.nivel_korjaukset)


func _nojaus(lr: String) -> float:
	var h: Node3D = g._omat.hahmo
	return (h.transform * (g._omat._olat[lr] as Vector3)).distance_to(g._omat.olka(lr, g.eye, g.kumarrus))


func _asetu(r: Array) -> void:
	g._silma = r[0]
	g._katsekohde = r[1]
	g._fov = r[2]
	g.eye = r[0]
	var a: Vector2 = g._aim_to(r[1])
	g._yaw = PI + wrapf(a.x - PI, -PI, PI)
	g._pitch = a.y


const KASI := ["hand", "index_01", "index_02", "index_03", "middle_01", "middle_02", "middle_03", "ring_01", "ring_02", "ring_03", "pinky_01", "pinky_02", "pinky_03", "thumb_01", "thumb_02", "thumb_03", "lowerarm"]


## Käden syvin kohta pöytälevyn sisällä (m).
func _sisalla(lr: String) -> float:
	var syva := 0.0
	for p: Vector3 in Pose.limb_points(g._omat.hahmo, g, KASI.map(func(l: String) -> String: return l + lr)):
		if absf(p.x) < 0.425 and absf(p.z) < 0.30:
			syva = maxf(syva, minf(minf(-p.y, 0.425 - absf(p.x)), 0.30 - absf(p.z)))
	return syva


func _kohteet(ote: String) -> Array:  # [[rajaus, käsi, asento], ...]
	var poyta: Array = g._rajaukset().poyta
	var taika: Array = g._rajaukset().taika
	match ote:
		"liina":
			var l := []
			for q: Array in [[0.0, 0.012], [0.35, 0.064], [0.7, 0.059], [1.0, 0.012]]:
				l.append([taika, "_r", g.liinakehys(Vector3(Esineet.RUUDUKKO.x + 0.045, q[1], lerpf(Esineet.LEPO_ETU, Peli.PEITOSSA, q[0])))])
			return l
		"reuna":
			var l := []
			for q: Array in AVAUKSET:
				Poyta.avaa(g._p, q[0])
				var r := []
				for i in 3:
					r.append(lerp(g._rajaukset().kyykky[i], poyta[i], q[1]))
				l.append([r, _arg("--kasi", "_r"), g.reunakehys(1 if _arg("--kasi", "_r") == "_r" else 0)])
			return l
	var l := []
	for p: Vector3 in [Vector3(0.145, 0, -0.022), Vector3(0.38, 0, -0.114), Vector3(0.302, 0, 0.070), Esineet.ruutu(0), Esineet.ruutu(8), Esineet.ruutu(4)]:
		l.append([g.poyta_rajaus(p), "_r", g.otekehys(p, 0.012)])
	l.append([g.poyta_rajaus(Esineet.ruutu(1)), "_r", g.otekehys(Esineet.ruutu(1) + g.leiju, 0.02)])
	return l


func _valmiiksi(avaus := 1.0) -> void:
	_peli(false)
	await _frames(4)
	g.set_process(false)
	g._vaihe = "peli"
	g._huutelu.aika = 0.0
	g._vihko.solmu.visible = true
	g._huivi.visible = true
	Poyta.avaa(g._p, avaus)


## Rintakehän ylin kohta kuvan alareunasta (px).
func _rinta(luut := ["spine_01", "spine_02", "spine_03", "clavicle_l", "clavicle_r", "neck_01"]) -> float:
	var ylin := 0.0
	for p: Vector3 in Pose.limb_points(g._omat.hahmo, g, luut):
		var w: Vector3 = g.to_global(p)
		if not g._cam.is_position_behind(w):
			var r: Vector2 = g._cam.unproject_position(w)
			if r.x > 0.0 and r.x < 1280.0 and r.y > 0.0:
				ylin = maxf(ylin, 720.0 - r.y)
	return ylin


## Hartioiden asento, jossa rintakehä ei näy: kallistus ja siirto.
func _vartalo() -> void:
	await _valmiiksi()
	var o: Dictionary = g.tee_ote("liina", 10, 1, 0.4, Vector3(1, 0.1, 0.1), "_r")
	g.kumarrus = 1.0
	for kall: float in [0.4, 0.6, 0.8, 1.0, 1.2]:
		for y: float in [-0.04, 0.0, 0.05]:
			for z: float in [-0.12, -0.08, -0.04, 0.0]:
				g._omat.kallistus_max = kall
				g._omat.siirto = Vector3(0, y, z)
				_asetu(g._rajaukset().poyta)
				g._cam.current = true
				g.super_kamera()
				g._omat.paivita(1.0, {"_r": [o, g.liinakehys(Vector3(0.10, 0.03, 0.12))]})
				g._omat.hahmo.refresh_pose()
				var olka: Vector3 = g._omat.olka("_r", g.eye, 1.0) - g.eye
				print("KG kallistus %.1f siirto %.2f %.2f: rinta %3.0f px, olka silmästä %s" % [kall, y, z, _rinta(), olka])


func _hae() -> void:
	await _valmiiksi()
	var h: Node3D = g._omat.hahmo
	var ote := _arg("--ote", "esine")
	var kyyn := [Vector3(0.6, -0.8, 0.2), Vector3(1, 0.1, 0.1), Vector3(0.9, -0.4, 0.2), Vector3(0.3, -1, 0.1), Vector3(0.7, 0.6, 0.3), Vector3(0.9, 0.0, 0.6)]
	if ote == "reuna":
		kyyn = [Vector3(0.6, -0.8, 0.2), Vector3(0.3, -1, 0.1), Vector3(0.9, -0.2, 0.2), Vector3(-0.3, -1, 0.1), Vector3(-0.6, -0.8, 0.2)]
	var l := []
	var alin := 0.004 if ote != "reuna" else -9.0
	for muut: Dictionary in ([g.LOYSA, g.NYRKKI] if ote == "esine" else [g.OTTEET[ote][3]]):
		g.OTTEET[ote][3] = muut
		for yaw: float in ([-0.2, 0.2, 0.6, 1.0] if ote == "esine" else [0.0]):
			g.ote_yaw = yaw
			var kohteet := _kohteet(ote)
			for kall: float in [0.0, 0.5, 1.0, 1.57]:
				for kaanto in 2:
					var pohja: Dictionary = g.tee_ote(ote, 0.0, kaanto, kall, kyyn[0], _arg("--kasi", "_r"))
					for i in 24:
						var o := pohja.duplicate()
						var at: Vector3 = g.OTTEET[ote][1]
						o.kasi = Transform3D(Basis(), at) * Transform3D(Basis(Vector3.RIGHT, i * TAU / 24.0), Vector3.ZERO) * Transform3D(Basis(), -at) * (pohja.kasi as Transform3D)
						for ky: Vector3 in kyyn:
							o.kyynar = ky
							var pahin := 0.0
							var summa := 0.0
							for q: Array in kohteet:
								_asetu(q[0])
								if ote == "liina":
									g._omat.siirto = g.hartiat((q[2] as Transform3D).origin)
								g._omat.paivita(g.kumarrus, {q[1]: [o, q[2]]})
								h.refresh_pose()
								var v := _virhe(q[1], o, q[2]) + _nojaus(q[1]) * 3.0
								for s: String in ["index", "middle", "ring", "pinky", "thumb"]:  # sormenpää levyn yllä
									var b: Vector3 = h.transform * h.bone_position(s + "_03" + str(q[1]))
									var a: Vector3 = h.transform * h.bone_position(s + "_02" + str(q[1]))
									v += maxf(0.0, alin - (b + (b - a).normalized() * 0.022).y) * 40.0
								summa += v
								pahin = maxf(pahin, v)
								if pahin > 1.8:
									break
							if pahin <= 1.8:
								l.append([pahin + summa / kohteet.size(), yaw, kall, kaanto, i, ky, o.duplicate(), "nyrkki" if muut == g.NYRKKI else "löysä"])
	l.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	print("KG ote %s: %d kelvollista" % [ote, l.size()])
	var hyvat := []
	for q: Array in l.slice(0, 90):
		g.ote_yaw = q[1]
		var sis := 0.0
		for k: Array in _kohteet(ote):
			_asetu(k[0])
			g._omat.paivita(g.kumarrus, {k[1]: [q[6], k[2]]})
			h.refresh_pose()
			if ote != "reuna":
				sis = maxf(sis, _sisalla(k[1]))
		hyvat.append([q[0] + sis * 40.0, sis * 1000.0] + q)
		if ote == "reuna" and hyvat.size() == 1:
			for k: Array in _kohteet(ote):
				_asetu(k[0])
				g._omat.paivita(g.kumarrus, {k[1]: [q[6], k[2]]})
				h.refresh_pose()
				print("KG   osa %s: virhe %.2f matka %.0f mm nojaus %.0f mm" % [(k[2] as Transform3D).origin, _virhe(k[1], q[6], k[2]), g._omat.virhe(k[1], [q[6], k[2]]) * 1000.0, _nojaus(k[1]) * 1000.0])
	hyvat.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	for q: Array in hyvat.slice(0, 14):
		print("KG   hinta %.2f läpi %.1f mm virhe %.2f yaw %.1f kallistus %.2f kääntö %d kierto %d kyynär %s %s" % [q[0], q[1], q[2], q[3], q[4], q[5], q[6], q[7], q[9]])
	for j in mini(3, hyvat.size()):
		var q: Array = hyvat[j * (1 if hyvat.size() < 20 else 5)]
		g.ote_yaw = q[3]
		var n := 0
		for k: Array in _kohteet(ote):
			_asetu(k[0])
			if ote == "reuna":
				Poyta.avaa(g._p, AVAUKSET[n][0])
			g._omat.paivita(g.kumarrus, {k[1]: [q[8], k[2]]})
			g._cam.current = true
			g.super_kamera()
			if n % 2 == 0:
				await _frames(2)
				await _snap("hae_%s_%d_%d" % [ote, j, n])
			n += 1


const AVAUKSET := [[0.02, 0.0], [0.2, 0.0], [0.32, 0.1], [0.45, 0.3], [0.58, 0.5]]


## Etäisyys laatikon pintaan (m), negatiivinen sisällä.
func _laatikosta(p: Vector3, puoli: Vector3) -> float:
	var d := p.abs() - puoli
	return Vector3(maxf(d.x, 0.0), maxf(d.y, 0.0), maxf(d.z, 0.0)).length() + minf(maxf(d.x, maxf(d.y, d.z)), 0.0)


## Lähin kohta luiden pinnasta laatikkoon ja pöytään: [laatikko, pöytä].
func _pinnasta(luut: Array, tav: Transform3D, k: Vector3) -> Array:
	var d := INF
	var y := INF
	var inv := tav.affine_inverse()
	for p: Vector3 in Pose.limb_points(g._omat.hahmo, g, luut):
		d = minf(d, _laatikosta(inv * p - Vector3(0, k.y / 2.0, 0), k / 2.0))
		y = minf(y, p.y)
	return [d, y]


func _asetelma(p: Vector3, x: float, yaw: float, o: Dictionary, k: Vector3) -> Transform3D:
	g.ote_yaw = yaw
	g._omat.siirto = Peli.HARTIAT + Vector3(p.x - x, 0, 0)
	_asetu(g.poyta_rajaus(p))
	var tf: Transform3D = g.otekehys(p, k.y)
	g._omat.paivita(g.kumarrus, {"_r": [o, tf]})
	g._omat.hahmo.refresh_pose()
	return tf


const LUUT := ["hand", "index_01", "index_02", "index_03", "middle_01", "middle_02", "middle_03", "ring_01", "ring_02", "ring_03", "pinky_01", "pinky_02", "pinky_03", "thumb_01", "thumb_02", "thumb_03", "lowerarm"]


## Sormen rako pakkauksen etu- (suunta 1) tai takapintaan (-1), negatiivinen sisällä; ja kosketuskohdan x.
func _reunasta(luut: Array, p: Vector3, k: Vector3, suunta: float) -> Array:
	var d := INF
	var x := 0.0
	for q: Vector3 in Pose.limb_points(g._omat.hahmo, g, luut):
		var e := q - p
		if absf(e.x) < k.x / 2.0 and e.y > 0.0 and e.y < k.y:
			var r := e.z * suunta - k.z / 2.0
			if r < d:
				d = r
				x = e.x
	return [d if d < INF else 0.05, x]


func _otteeksi(v: Array) -> void:
	g.ote_yaw = v[3]
	g.OTTEET.esine = [v[0], Vector3(v[10], v[11], v[12]), [v[4], v[5], v[6]], {"middle": [v[7], v[13], v[13] * 0.6], "ring": [v[8], v[14], v[14] * 0.6], "pinky": [v[9], v[15], v[15] * 0.6]}, v[1], true, v[2], Vector3(0.8, 0.35, 0.25)]


## Otteen hienosäätö: satunnaiset askeleet, hinta verkosta (mm). Peukalo etureunassa, etusormi takareunassa, muut irti ja pöydän yllä.
func _hieno() -> void:
	await _valmiiksi()
	var avain := _arg("--tavara", "burana")
	var k := Tavarat.koko(avain)
	var p := Esineet.ruutu(4)
	var kosketus := float(_arg("--kosketus", "-0.012"))
	var rng := RandomNumberGenerator.new()
	rng.seed = int(_arg("--siemen", "1"))
	# 0 r, 1 kierto (24-osaa), 2 kall, 3 yaw, 4-6 etu, 7-9 tyvinivelet, 10-12 siirto, 13-15 keskinivelet
	var v := [0.022, 12.4, 0.15, -0.2, 0.65, 0.21, 0.18, 0.33, 0.35, 0.35, 0.0045 + 0.012, 0.0, 0.0, 0.5, 0.5, 0.5]
	if rng.seed % 2 == 0:
		v = [0.022, 12.4, -0.4, 0.18, 0.2, 0.2, 0.34, 0.35, 0.35, 0.35, 0.0032 + 0.012, 0.0, 0.0, 0.5, 0.5, 0.5]
	var askel := [0.0015, 0.5, 0.12, 0.10, 0.12, 0.12, 0.10, 0.10, 0.10, 0.10, 0.003, 0.0015, 0.003, 0.10, 0.10, 0.10]
	var ala := [0.018, 8.0, -0.8, -1.2, 0.1, 0.1, 0.05, -0.1, -0.1, -0.1, -0.03, -0.004, -0.03, 0.15, 0.15, 0.15]
	var yla := [0.031, 16.0, 0.9, 1.2, 1.2, 1.2, 0.6, 0.9, 0.9, 0.9, 0.04, 0.010, 0.03, 1.0, 1.0, 1.0]
	var paras := INF
	var par_t := ""
	var t0 := Time.get_ticks_msec()
	var n := 0
	var koko_askel := 1.5
	while Time.get_ticks_msec() - t0 < int(_arg("--aika", "60")) * 1000:
		var u := v.duplicate()
		if n > 0:
			for i in u.size():
				if rng.randf() < 0.3:
					u[i] = clampf(u[i] + rng.randfn() * askel[i] * koko_askel, ala[i], yla[i])
		n += 1
		_otteeksi(u)
		var o: Dictionary = g.tee_ote("esine")
		var tf := _asetelma(p, 0.12, u[3], o, k)
		var tav := Transform3D(Basis(), p)
		var etu := _reunasta(["index_03_r"], p, k, -1.0)
		var peu := _reunasta(["thumb_03_r"], p, k, 1.0)
		var d := {}
		var alin := INF
		for l: String in LUUT:
			var x := _pinnasta([l + "_r"], tav, k)
			d[l] = x[0] * 1000.0
			alin = minf(alin, x[1] * 1000.0)
		var muut := INF
		for l: String in LUUT:
			if not l in ["index_03", "thumb_03"]:
				muut = minf(muut, d[l])
		var c: float = absf(etu[0] * 1000.0 + 0.5) * 1.5 + absf(peu[0] * 1000.0 + 0.5) * 1.5 + maxf(0.0, 0.8 - muut) * 1.5 + maxf(0.0, 0.8 - alin) * 1.5 + _virhe("_r", o, tf) * 8.0
		c += maxf(0.0, absf(etu[1] - peu[1]) * 1000.0 - 12.0) * 0.3 + maxf(0.0, absf((etu[1] + peu[1]) / 2.0 - kosketus) * 1000.0 - 5.0) * 0.3
		var naapuri := INF  # viereiset ruudut (korkein tavara) ja pinot (kaksi pakkausta)
		for q: Vector3 in Pose.limb_points(g._omat.hahmo, g, LUUT.map(func(l: String) -> String: return l + "_r")):
			var e := q - p
			for w: Array in [[0.086, 0.0, 0.0275], [0.0, 0.086, 0.0275], [0.086, 0.086, 0.0275], [0.0, -0.086, 0.0275], [0.105, 0.0, 0.0404], [0.0, 0.092, 0.0404], [0.105, 0.092, 0.0404], [0.0, -0.092, 0.0404]]:
				var dd := (e - Vector3(w[0], float(w[2]) / 2.0, w[1])).abs() - Vector3(0.036, float(w[2]) / 2.0, 0.022)
				naapuri = minf(naapuri, maxf(dd.x, maxf(dd.y, dd.z)))
		c += maxf(0.0, 1.5 - naapuri * 1000.0) * 1.5
		c += maxf(0.0, -float(d.index_03) - 1.5) + maxf(0.0, -float(d.thumb_03) - 1.5)
		for i in 3:
			c += absf(u[7 + i] - (0.40 + 0.06 * i)) * 1.5 + absf(u[13 + i] - 0.5) * 1.0
		if c < paras:
			paras = c
			v = u
			par_t = "naapuri %.1f " % (naapuri * 1000.0) + "etu %.1f (x %.0f) peukalo %.1f (x %.0f) muut %.1f pöytä %.1f virhe %.2f" % [etu[0] * 1000.0, etu[1] * 1000.0, peu[0] * 1000.0, peu[1] * 1000.0, muut, alin, _virhe("_r", o, tf)]
			koko_askel = minf(koko_askel * 1.3, 1.6)
		else:
			koko_askel = maxf(koko_askel * 0.985, 0.2)
	print("KG hieno %d arviota, hinta %.2f: %s" % [n, paras, par_t])
	print("KG arvot %s" % [v.map(func(a: float) -> float: return snappedf(a, 0.0001))])
	_otteeksi(v)
	var o: Dictionary = g.tee_ote("esine")
	var tavara := Tavarat.tavara(avain)
	g.add_child(tavara)
	tavara.position = p
	_asetelma(p, 0.12, v[3], o, k)
	g._cam.current = true
	g.super_kamera()
	await _frames(2)
	await _snap("hieno_3")
	var kam := Camera3D.new()
	add_child(kam)
	kam.fov = 26.0
	kam.near = 0.01
	var kohta := 0
	for d: Vector3 in [Vector3(0, 0.42, 0.16), Vector3(-0.38, 0.12, 0.10), Vector3(0.05, 0.10, -0.42)]:
		kam.look_at_from_position(g.to_global(p + d), g.to_global(p + Vector3(0.02, 0.02, 0.02)), Vector3.UP)
		kam.current = true
		await _frames(2)
		await _snap("hieno_%d" % kohta)
		kohta += 1


## Tavaran ote kaikissa kohteissa (ruudut ja pinot) ja kaikilla tavaroilla: virhe, nivelkorjaukset, kosketus ja pöytä.
func _ulottuvuus() -> void:
	await _valmiiksi()
	var h: Node3D = g._omat.hahmo
	var o: Dictionary = g.tee_ote("esine")
	var paikat := {}
	for i in 9:
		paikat["ruutu %d" % i] = Esineet.ruutu(i)
	for i in 20:
		paikat["pino %d" % i] = Peli.pinon_paikka(i)
	if _arg("--siirrot", "") != "":  # mikä vartalon sivusiirto käy mihinkin kohteeseen
		for n: String in paikat:
			var p: Vector3 = paikat[n]
			var t := ""
			for x: float in [0.08, 0.12, 0.16, 0.20, 0.24, 0.28]:
				g._omat.siirto = Peli.HARTIAT + Vector3(p.x - x, 0, 0)
				_asetu(g.poyta_rajaus(p))
				var tf: Transform3D = g.otekehys(p, 0.02)
				g._omat.paivita(g.kumarrus, {"_r": [o, tf]})
				h.refresh_pose()
				t += "  %.2f: %.2f/%.0f" % [x, _virhe("_r", o, tf), _nojaus("_r") * 1000.0]
			print("KG %s %s%s" % [n, p, t])
		return
	for n: String in paikat:
		var p: Vector3 = paikat[n]
		g._omat.siirto = g.hartiat(p)
		_asetu(g.poyta_rajaus(p))
		var tf: Transform3D = g.otekehys(p, 0.02)
		g._omat.paivita(g.kumarrus, {"_r": [o, tf], "_l": [g._ote("lepo", "_l"), g.lepokehys(Vector3(g.lepokasi.x, 0.0, g.lepokasi.z), g.lepokasi.kaanto)]})
		h.refresh_pose()
		g._cam.current = true
		g.super_kamera()
		var v := _virhe("_r", o, tf)
		var x := _pinnasta(LUUT.map(func(l: String) -> String: return l + "_r"), Transform3D(Basis(), p), Vector3(0.072, 0.02, 0.044))
		print("KG %s %s: virhe %.2f nojaus %.0f mm korjauksia %d, pöytä %.1f mm, rinta %.0f px" % ["huono" if v > 0.1 or x[1] < -0.001 else "ok", n, v, _nojaus("_r") * 1000.0, h.nivel_korjaukset, x[1] * 1000.0, _rinta()])
	var p := Esineet.ruutu(4)
	g._omat.siirto = g.hartiat(p)
	_asetu(g.poyta_rajaus(p))
	for avain: String in ["burana", "opiaatti", "perv", "sokeri", "turbohiiva"]:
		var k := Tavarat.koko(avain)
		g._omat.paivita(g.kumarrus, {"_r": [o, g.otekehys(p, k.y)]})
		h.refresh_pose()
		var etu := _reunasta(["index_03_r"], p, k, -1.0)
		var peu := _reunasta(["thumb_03_r"], p, k, 1.0)
		var x := _pinnasta(LUUT.filter(func(l: String) -> bool: return not l in ["index_03", "thumb_03"]).map(func(l: String) -> String: return l + "_r"), Transform3D(Basis(), p), k)
		print("KG tavara %s: etu %.1f peukalo %.1f muut %.1f pöytä %.1f" % [avain, etu[0] * 1000.0, peu[0] * 1000.0, x[0] * 1000.0, x[1] * 1000.0])


# --- Läpimenot koko pelin ajalta ----------------------------------------------------------------------------------------------------

var mittaus := false
var _syvin := {}  # este -> [syvyys (m), missä]


## Käsien syvin kohta pöydässä, pinoissa, ruudukon tavaroissa ja vihkossa sekä rintakehän näkyminen, joka ruutu.
func _mittaa() -> void:
	if not is_instance_valid(g) or not g.is_inside_tree() or not g._omat.hahmo.visible:
		return
	var vaihe := "%s %.2f, %s %.2f, kohde %s %s, liuku %s->%s %.2f" % [g.phase(), g._vt, g._teko.get("laji", "-"), g._teko.get("t", 0.0), g._kohde.get("laji", "-"), g._kohde.get("i", ""), g._liuku["_r"].get("mista", ""), g._liuku["_r"].get("avain", ""), g._liuku["_r"].get("t", 0.0)]
	var lisaa := func(nimi: String, d: float, lisa: String) -> void:
		if d > float(_syvin.get(nimi, [0.0])[0]):
			_syvin[nimi] = [d, vaihe + lisa]
	var laatikot := []  # [nimi, keskikohta, puolikas]
	if g.phase() == "peli":
		for a: String in g._pinot:
			if int(g._pinot[a].n) > 0:
				var k := Tavarat.koko(a)
				var y: float = g._pinon_korkeus(a)
				laatikot.append(["pino", (g._pinot[a].paikka as Vector3) + Vector3(0, y / 2.0, 0), Vector3(k.x, y, k.z) / 2.0])
		for i in 9:
			if g._cells[i] != "" and str(g._teko.get("laji", "")) != "taika":
				var k := Tavarat.koko(g._cells[i])
				laatikot.append(["ruutu", Esineet.ruutu(i) + Vector3(0, k.y / 2.0, 0), k / 2.0])
		if str(g._teko.get("laji", "")) == "taika" and g._teko.t < Peli.TAIKA[4]:
			for e: Array in g._teko.ennen:
				laatikot.append(["huivin alla", Vector3(e[0].x, e[2] / 2.0, e[0].y), Vector3(e[1].x, e[2] / 2.0, e[1].y)])
		laatikot.append(["vihko", Esineet.VIHKO + Vector3(0, 0.003, 0), Vector3(Esineet.VIHKO_K.x / 2.0, 0.003, Esineet.VIHKO_K.y / 2.0)])
	if _arg("--jalki", "") != "" and g.phase() == "peli" and absf(g._vt - float(_arg("--jalki", "0"))) < 0.35:
		var kk: Array = g._kaden_kohde()
		print("KG jälki %.2f %s kohde %s nyt %s käsi %s siirto %s silmä %s virhe %.3f" % [g._vt, vaihe, (kk[2] as Transform3D).origin, (g._kn.h as Transform3D).origin, (g._omat.kadessa("_r") as Transform3D).origin, g._omat.siirto, g.eye, _nojaus("_r")])
	var auki: bool = g.phase() == "peli" or (g.phase() == "auki" and g._aste() > 0.62)
	for lr: String in ["_l", "_r"]:
		if not g._omat._tyokalut.has(lr):
			continue
		lisaa.call("kurotus", _nojaus(lr), " " + lr)
		for luu: String in LUUT:
			for p: Vector3 in Pose.limb_points(g._omat.hahmo, g, [luu + lr]):
				if auki and absf(p.x) < 0.425 and absf(p.z) < 0.30 and p.y > -0.2:
					# Levy on ontto kehys ja ote kiertyy reunalistan taakse: irrotuksen ensimmäiset ruudut ovat vielä otetta.
					if not (str(g._liuku[lr].get("mista", "")) == "reuna" and float(g._liuku[lr].t) < 0.05):
						lisaa.call("pöytä", minf(minf(-p.y, 0.425 - absf(p.x)), 0.30 - absf(p.z)), ", %s%s %s" % [luu, lr, p])
				for e: Array in laatikot:
					var d := (p - (e[1] as Vector3)).abs() - (e[2] as Vector3)
					lisaa.call(e[0], -maxf(d.x, maxf(d.y, d.z)), ", %s%s %s" % [luu, lr, p])
	lisaa.call("rinta px", _rinta(), ", siirto %s, nojaus %.0f / %.0f mm, silmä %s" % [g._omat.siirto, _nojaus("_l") * 1000.0 if g._omat._tyokalut.has("_l") else 0.0, _nojaus("_r") * 1000.0 if g._omat._tyokalut.has("_r") else 0.0, g.eye])


func _kiinteat() -> void:
	_peli()
	mittaus = true
	seed(5)
	await _odota()
	var pinot: Array = g._pinot.keys()
	for i in 9:  # jokainen ruutu ja jokainen pino kertaalleen
		var a: String = pinot[i % pinot.size()]
		if g._avail(a) <= 0:
			continue
		await _tee("pino", a)
		await _odota()
		g.valitse("ruutu", i)
		await _frames(22)
		g._action()
		await _odota()
	g._alt_action()
	await _odota(30.0)
	for q: Array in [["opiaatti", 1], ["burana", 4]]:
		await _tee("pino", q[0])
		await _odota()
		await _tee("ruutu", q[1])
		await _odota()
	await _tee("huivi")
	await _odota()
	await _frames(40)
	g._quit()
	await _hetkeen(func() -> bool: return not is_instance_valid(g) or g.is_queued_for_deletion(), 4.0)
	for n: String in _syvin:
		var d: float = _syvin[n][0]
		var raja: float = {"kurotus": 0.05, "rinta px": 1.0, "pöytä": 0.010}.get(n, 0.006)  # hiha on pehmeä: pöydässä sama raja kuin asento.gd SOLID_DEPTH
		print("KG %s %s %.1f: %s" % ["OK" if d <= raja else "SYVÄ", n, d if n == "rinta px" else d * 1000.0, _syvin[n][1]])
		if d > raja and n != "kurotus":
			print("TESTI VIKA %s %.1f" % [n, d if n == "rinta px" else d * 1000.0])
			vikoja += 1


## Käsien ero levyjen reunoista avauksen ja taiton joka ruudussa (mm): ennen ja jälkeen asennon uudelleenlaskun.
func _reunat() -> void:
	_peli()
	var rivi := func() -> void:
		var t := "KG reuna %s %.2f aste %.2f" % [g.phase(), g._vt, g._aste()]
		for lr: String in ["_l", "_r"]:
			if g._omat._tyokalut.has(lr) and str(g._liuku[lr].avain) == "reuna":
				var i := 0 if lr == "_l" else 1
				var o: Dictionary = g._omat._tyokalut[lr][0]
				var maali: Transform3D = (g._omat._tyokalut[lr][1] as Transform3D) * (o.kasi as Transform3D)
				var reuna: Vector3 = (g.reunakehys(i) * (g._ote("reuna_vasen" if i == 0 else "reuna", lr).kasi as Transform3D)).origin
				t += "  %s ohjaus->reuna %.0f  luu->ohjaus %.0f" % [lr, maali.origin.distance_to(reuna) * 1000.0, _luu(lr).distance_to(maali.origin) * 1000.0]
				var ero := _luu(lr).distance_to(reuna) * 1000.0
				if float(g._liuku[lr].t) > (Peli.TARTTUU if g.phase() == "auki" else Peli.TAITTO) and ero > 15.0:
					_ok(false, "%s irti levyn reunasta %.0f mm: %s %.2f" % [lr, ero, g.phase(), g._vt])
		print(t)
	for i in 130:
		await get_tree().process_frame
		rivi.call()
		if i == 60 or i == 45 or i == 52:
			await _snap("reuna_%d" % i)
	await _odota()
	g._quit()
	while is_instance_valid(g) and not g.is_queued_for_deletion():
		await get_tree().process_frame
		if is_instance_valid(g):
			rivi.call()


func _luu(lr: String) -> Vector3:
	return (g._omat.kadessa(lr) as Transform3D).origin
