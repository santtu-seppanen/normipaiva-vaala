extends Node3D
## Lottokupongin peli (scripts/lotto_kuponki.gd) Vaalan K-Marketin kuponkipisteellä (scripts/shop_interior.gd) ilman koko maailmaa.
## aja.sh tscn tools/testit/lotto_kuvat.tscn -- --osa=malli
##   malli: piste, lokerot, taso, ketjukynä ja kuponki lähikuvina.
##   vaiheet: rivi täytettynä, uusi kuponki virheestä, arvonta ja vienti; kuva joka vaiheesta ja käsien mittaus. --humala, --kuvat=0.
##   haelaita, haepallo: otteiden haku (kupongin laita, paperipallo).
##   vakaa --malli=kyna|laita|pallo|pidike|odotus: kyynärpään suunnat ja kierrot, joita nivelraja ei käännä, vaikka olkapää heiluu 2 cm.
##   --sarja=_r tulostaa käden asennon joka ruudussa.

const Shop := preload("res://scripts/shop_interior.gd")
const Paperi := preload("res://scripts/lotto_paperi.gd")
const Esineet := preload("res://scripts/lotto_esineet.gd")
const Peli := preload("res://scripts/lotto_kuponki.gd")
const Mitat := preload("res://tools/testit/kasi_mitat.gd")
const Pose := preload("res://scripts/pose.gd")
const Ote := preload("res://scripts/ote.gd")

var out := "user://lotto"
var vikoja := 0
var cam: Camera3D
var shop: Node3D
var piste: Node3D
var g: Node3D


func _ok(cond: bool, t: String) -> void:
	print(("KG OK " if cond else "TESTI VIKA ") + t)
	if not cond:
		vikoja += 1


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _snap(nimi: String) -> void:
	if _arg("--kuvat", "1") == "1":
		await load("res://tools/testit/ruutu.gd").kuva(self, out.path_join("lotto_%s.png" % nimi))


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
	_kauppa()
	await _frames(10)
	match _arg("--osa", "malli"):
		"malli":
			await _mallit()
		"vaiheet":
			await _vaiheet()
		"haelaita":
			await _hae_laita()
		"haepallo":
			await _hae_pallo()
		"vakaa":
			await _hae_vakaa()
	print("KG valmis, vikoja %d, kuvat %s" % [vikoja, out])
	get_tree().quit()


## Valo kuten kaupassa pelissä: hajavalo ja kattovalaisimet (shop_interior.gd).
func _kauppa() -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.10, 0.10, 0.11)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.80, 0.84, 0.92)
	env.ambient_light_energy = 0.5
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	var l := DirectionalLight3D.new()
	l.rotation_degrees = Vector3(-52, 35, 0)
	l.light_energy = 0.8
	l.shadow_enabled = true
	l.directional_shadow_max_distance = 25.0
	add_child(l)
	shop = Shop.new()
	shop.vaala = true
	add_child(shop)
	shop.enter()
	shop.walker.visible = false
	shop.walker.controls_enabled = false
	piste = shop._veikkaus.get_node("Kuponkipiste")
	cam = Camera3D.new()
	cam.near = 0.01
	add_child(cam)
	cam.current = true


## Kuva pisteen kehyksessä.
func _kuva(nimi: String, silma: Vector3, kohde: Vector3, fov: float) -> void:
	cam.fov = fov
	cam.current = true
	cam.look_at_from_position(piste.to_global(silma), piste.to_global(kohde))
	await _frames(3)
	await _snap(nimi)


func _mallit() -> void:
	await _kuva("piste", Vector3(0.5, 1.75, 2.3), Vector3(0, 1.25, 0), 50.0)
	await _kuva("taso", Vector3(0.05, 1.55, 0.85), Vector3(0.05, 1.02, 0.18), 48.0)
	_peli()
	await _frames(6)
	g.set_process(false)
	g._vaihe = "taytto"
	for n in [3, 7, 12, 19, 25, 31]:
		var m: Dictionary = Paperi.viiva(n, n)
		m.osuus = 1.0
		g._paperi.merkit[n] = m
	g._paperi.valittu = 38
	g._paperi.paivita()
	g._asettele(0.0)
	g._omat.hahmo.visible = false
	var o: Vector3 = Peli.TASOLLA
	await _kuva("lokerot", o + Vector3(0.0, 0.40, 0.75), o + Vector3(0, 0.24, -0.15), 52.0)
	await _kuva("lokero_lahi", o + Vector3(0.0, 0.36, 0.22), o + Vector3(0.0, 0.32, -0.17), 50.0)
	await _kuva("kuponki", o + Vector3(0.078, 0.40, 0.115), o + Vector3(0.078, 0, 0.004), 24.0)
	await _kuva("ruudukko", o + Vector3(0.0, 0.40, 0.115), o + Peli.TASO * Vector3(-0.001, 0, -0.019), 11.0)
	await _kuva("kyna", o + Vector3(0.20, 0.16, 0.16), o + Peli.TASO * (Esineet.PIDIKE + Vector3(0.0, 0.05, 0.02)), 40.0)
	for i in 3:
		var a := Esineet.arkki(g.get_node("Taso"), g._tyhja.vp.get_texture())
		var m := a.material_override as ShaderMaterial
		m.set_shader_parameter("ryppy", [0.35, 0.7, 1.0][i])
		m.set_shader_parameter("pallo", Vector3(0, 0.0195, 0))
		m.set_shader_parameter("siemen", float(i))
		a.position = Vector3(-0.36 + i * 0.10, 0.001, 0.06)
	await _kuva("rypyt", o + Vector3(-0.28, 0.24, 0.30), o + Vector3(-0.27, 0.01, 0.05), 40.0)


func _peli() -> void:
	g = Peli.new()
	g.bot = true
	g.drunk = float(_arg("--humala", "0"))
	g.position = Peli.TASOLLA
	g.isanta = {"nimi": "Myyjä", "solmu": shop._cashier}
	for h: Node3D in shop._queue:
		g.huutelijat.append({"nimi": "Harmaapää", "paikka": h.global_position + Vector3(0, 1.5, 0), "mista": ""})
	piste.add_child(g)


var pahin := {}
var lapi := {}
var vaantynyt := {}  # vaihe ja ote -> ruudut, joissa käsi ei ole pyydetyssä asennossa
var _mitta_i := 0
var _edellinen := {}
var _kamera := Transform3D()


## Odottaa ruutuja mitaten; kuva pyydetyissä vaiheen kohdissa (s).
func _aja(ehto: Callable, raja: float, kuvat := {}) -> bool:
	var n := 0
	var otetut := {}
	while not ehto.call():
		await get_tree().process_frame
		if not is_instance_valid(g) or g._done:
			return ehto.call()
		_mittaa()
		for t: float in kuvat:
			if not otetut.has(t) and g._vt >= t:
				otetut[t] = true
				await _snap(kuvat[t])
		n += 1
		if n > raja * 60.0:
			return false
	return true


func _vaiheet() -> void:
	_peli()
	var loppu := [false]
	g.finished.connect(func() -> void:
		loppu[0] = true
		print("KG tulos %s" % [g.tulos()]))
	_ok(await _aja(func() -> bool: return g._vaihe == "taytto", 6.0, {0.10: "01_alku", 0.56: "02_lokero", 0.90: "03_kaari", 1.25: "04_lasku", 1.50: "05_tasolla", 1.95: "06_kyna"}), "kuponki tasolle")
	await _aja(func() -> bool: return g._vt > 1.2, 3.0, {0.25: "07_kynan_vienti", 1.0: "08_valmiina"})
	for n: int in [3, 7, 13]:
		while g._nro != n:
			var d := Vector2i(signi((n - 1) % 6 - (g._nro - 1) % 6), 0)
			if d.x == 0:
				d.y = signi((n - 1) / 6 - (g._nro - 1) / 6)
			g.askella(d)
			await _aja(func() -> bool: return false, 0.10)
		g._action()
		await _aja(func() -> bool: return not g._tyo.is_empty() and float(g._tyo.m.osuus) > 0.4, 1.0)
		await _snap("10_viiva_%d" % n)
		await _aja(func() -> bool: return not g.kiireinen(), 2.0)
	for n: int in [22, 28, 36, 39]:
		g.toggle(n)
	_ok(await _aja(func() -> bool: return not g.kiireinen(), 5.0), "seitsemän viivaa")
	await _aja(func() -> bool: return false, 0.6)
	_ok(g._antaa and g.selected() == [3, 7, 13, 22, 28, 36, 39], "rivi valmis %s" % [g.selected()])
	await _snap("11_rivi")
	var vali: float = g._ruudulla(g.tasolla(g.KUPONKI + Paperi.metreina(Paperi.ruutu(1).get_center()))).distance_to(g._ruudulla(g.tasolla(g.KUPONKI + Paperi.metreina(Paperi.ruutu(2).get_center()))))
	var ala: float = g._ruudulla(g.tasolla(g.KUPONKI + Paperi.metreina(Paperi.ruutu(39).get_center()))).y
	_ok(vali >= 40.0, "numeroiden väli ruudulla %.0f px, alin rivi y %.0f" % [vali, ala])
	g.toggle(5)
	_ok(g.selected().size() == 7, "kahdeksas ei mene")
	await _aja(func() -> bool: return false, 0.4)
	await _snap("12_kahdeksas")
	g._valitse(13)
	await _aja(func() -> bool: return false, 0.4)
	await _snap("13_merkityn_paalla")
	g._action()
	_ok(g._vaihe == "ryppy" and g.selected().size() == 6, "virheestä uusi kuponki")
	await _aja(func() -> bool: return g._vaihe == "taytto", 4.0, {0.30: "20_kasi", 0.55: "21_ryppy", 0.80: "22_pallo", 1.05: "23_vienti", 1.35: "24_pudotus"})
	_ok(await _aja(func() -> bool: return not g.kiireinen(), 5.0), "muut numerot uuteen kuponkiin")
	_ok(g._paperi.merkit.size() == 6 and not g._paperi.merkit.has(13), "uudessa kupongissa kuusi viivaa %s" % [g._paperi.merkit.keys()])
	await _snap("25_uusi")
	var kr: float = (g._arkki.material_override as ShaderMaterial).get_shader_parameter("ryppy")
	_ok(kr == 0.0, "uusi kuponki on sileä (%.2f)" % kr)
	await _aja(func() -> bool: return false, 1.9)
	await _snap("25b_miettii")
	_ok(_peitossa("_r") <= 1, "mietintätauolla käsi ei peitä numeroita (%d)" % _peitossa("_r"))
	g.quick_pick()
	_ok(g.selected().size() == 7, "arvottu loput %s" % [g.selected()])
	await _aja(func() -> bool: return not g.kiireinen(), 3.0)
	await _aja(func() -> bool: return false, 0.5)
	await _snap("26_arvottu")
	var rivi: Array = g.selected()
	g.confirm()
	_ok(g._vaihe == "vie", "kuponki käteen")
	await _aja(func() -> bool: return loppu[0], 4.0, {0.25: "30_kynä_pois".replace("ä", "a"), 0.70: "31_kasi", 0.90: "32_ote", 1.20: "33_nosto", 1.90: "34_kadessa"})
	await _frames(3)
	_ok(loppu[0] and (g.tulos() if is_instance_valid(g) else rivi) == rivi, "peli loppui")
	for k: String in pahin:
		print("KG käsi %-24s virhe %5.1f mm, rajattuja %d (%s)" % [k, pahin[k][0], pahin[k][1], pahin[k][2]])
		if not "pois" in k:
			_ok(float(pahin[k][0]) < 12.0, "käsi yltää: " + k)
	for k: String in vaantynyt:
		if int(vaantynyt[k]) > 0:
			print("KG käsi vääntyy %s: %d ruutua" % [k, vaantynyt[k]])
		_ok(int(vaantynyt[k]) < 12, "käsi pysyy asennossa: " + k)
	for k: String in lapi:
		print("KG läpi %-24s %5.1f mm %s" % [k, lapi[k][0] * 1000.0, lapi[k][1]])
		_ok(float(lapi[k][0]) < 0.004, "ei läpimenoa: " + k)


## Pinnat laatikoina pisteen kehyksessä (keskipiste, koko); taso tason kehyksessä.
const LAATIKOT := [["kaappi", Vector3(0, 0.48, 0.22), Vector3(1.14, 0.8, 0.4)], ["taustalevy", Vector3(0, 1.05, 0.0125), Vector3(1.2, 2.02, 0.025)],
	["lasi", Vector3(0, 1.255, 0.113), Vector3(0.29, 0.1, 0.004)], ["lokeron pohja", Vector3(0, 1.2, 0.07), Vector3(0.3, 0.015, 0.09)]]
const TASOLAATIKOT := [["taso", Vector3(0, -0.015, 0), Vector3(1.24, 0.03, 0.5)], ["reuna", Vector3(0, -0.0105, 0.2525), Vector3(1.24, 0.030, 0.015)]]


static func _syvyys(p: Vector3, k: Vector3, koko: Vector3) -> float:
	var d := (p - k).abs() - koko * 0.5
	return -maxf(d.x, maxf(d.y, d.z))


## Käden pisteiden suurin syvyys pisteen osissa: [m, osa, kohta].
func _lapimeno(lr: String, luut: Array) -> Array:
	var pahin_nyt := [0.0, "", Vector3.ZERO]
	var inv := Transform3D(Peli.TASO, Vector3.ZERO).affine_inverse()
	for p: Vector3 in Pose.limb_points(g._omat.hahmo, g, luut):
		for q: Array in LAATIKOT:
			var s := _syvyys(p + Peli.TASOLLA, q[1], q[2])
			if s > pahin_nyt[0]:
				pahin_nyt = [s, q[0], p]
		for q: Array in TASOLAATIKOT:
			var s := _syvyys(inv * p, q[1], q[2])
			if s > pahin_nyt[0]:
				pahin_nyt = [s, q[0], inv * p]
	return pahin_nyt


func _mittaa() -> void:
	_mitta_i += 1
	if g._omat == null or g._done:
		return
	var h: Node3D = g._omat.hahmo
	var kamera: Transform3D = g._cam.global_transform
	var kam_liike := kamera.origin.distance_to(_kamera.origin) + kamera.basis.get_rotation_quaternion().angle_to(_kamera.basis.get_rotation_quaternion()) * 0.4
	_kamera = kamera
	for lr: String in ["_l", "_r"]:
		if not g._omat._tyokalut.has(lr):
			continue
		var l: Dictionary = g._liuku[lr]
		var k := "%s %s%s" % [g._vaihe, l.avain, lr]
		if not pahin.has(k):
			pahin[k] = [0.0, 0, ""]
		var kohde: Vector3 = (g._omat._tyokalut[lr][1] as Transform3D).origin
		var liikkuu: bool = kohde.distance_to(_edellinen.get(lr, Vector3.INF)) > 0.002
		_edellinen[lr] = kohde
		var v: float = g._omat.virhe(lr, g._omat._tyokalut[lr]) * 1000.0
		if kam_liike < 0.0012 and v > pahin[k][0] and l.t > 0.12 and not liikkuu:
			pahin[k][0] = v
			pahin[k][2] = "t %.2f, vaihe %.2f, numero %d" % [l.t, g._vt, g._nro]
		pahin[k][1] = maxi(pahin[k][1], int(h.nivel_korjaukset))
		vaantynyt[k] = int(vaantynyt.get(k, 0)) + _huono(lr, false)
		if _arg("--sarja", "") == lr:
			var o: Array = g._omat._tyokalut[lr]
			var x: Basis = (h.transform.affine_inverse() * (o[1] as Transform3D) * (o[0].kasi as Transform3D)).basis.orthonormalized()
			var sk: Skeleton3D = h.skeleton
			var m: Transform3D = h.model.transform * sk.transform
			var nyt: Basis = (m * sk.get_bone_global_pose(sk.find_bone("hand" + lr))).basis.orthonormalized()
			var kp: Vector3 = h.transform * (m * sk.get_bone_global_pose(sk.find_bone("lowerarm" + lr)).origin)
			var olka: Vector3 = h.transform * (m * sk.get_bone_global_pose(sk.find_bone("upperarm" + lr)).origin)
			print("ASENTO %s %.2f kk %.1f olka %s katse %s hahmo %s kasi %s" % [g._vaihe, g._vt, _korjauskierto(lr, o[0].kyynar), olka.snapped(Vector3.ONE * 0.001),
				g._omat.katse().get_euler().snapped(Vector3.ONE * 0.01), h.position.snapped(Vector3.ONE * 0.001), (o[1] as Transform3D).origin.snapped(Vector3.ONE * 0.001)])
			print("SARJA %s %.2f %s n%d virhe %.1f kulma %.0f rajat %d kyynär %s läpi %.1f" % [g._vaihe, g._vt, l.avain, g._nro, v,
				rad_to_deg(nyt.get_rotation_quaternion().angle_to(x.get_rotation_quaternion())), int(h.nivel_korjaukset), kp.snapped(Vector3.ONE * 0.01), _lapimeno(lr, Mitat._luut(lr))[0] * 1000.0])
		if _mitta_i % 6 != 0:
			continue
		for osa: Array in [["käsi", Mitat._luut(lr)], ["varsi", ["lowerarm" + lr, "upperarm" + lr]]]:
			var s := _lapimeno(lr, osa[1])
			if s[0] > 0.0015 and s[0] > float(lapi.get(k + " " + osa[0], [0.0])[0]):
				lapi[k + " " + osa[0]] = [s[0], "%s, kohta %s, t %.2f, vaihe %.2f" % [s[1], (s[2] as Vector3).snapped(Vector3.ONE * 0.001), l.t, g._vt]]
	if _mitta_i % 6 == 0 and g._omat._tyokalut.size() == 2:
		var r := Mitat.lapi(h, g)
		if r > 0.002 and r > float(lapi.get("kädet " + g._vaihe, [0.0])[0]):
			lapi["kädet " + g._vaihe] = [r, "ristissä, vaihe %.2f" % g._vt]


## 1, jos käsi ei ole tässä ruudussa pyydetyssä asennossa (nivelraja kääntää kyynärpäätä tai rannetta).
func _huono(lr: String, lapi_mukaan: bool) -> int:
	if not g._omat._tyokalut.has(lr):
		return 0
	var o: Array = g._omat._tyokalut[lr]
	var h: Node3D = g._omat.hahmo
	var sk: Skeleton3D = h.skeleton
	var x: Basis = (h.transform.affine_inverse() * (o[1] as Transform3D) * (o[0].kasi as Transform3D)).basis.orthonormalized()
	var nyt: Basis = (h.model.transform * sk.transform * sk.get_bone_global_pose(sk.find_bone("hand" + lr))).basis.orthonormalized()
	if g._omat.virhe(lr, o) > 0.002 or nyt.get_rotation_quaternion().angle_to(x.get_rotation_quaternion()) > 0.17:
		return 1
	return 1 if lapi_mukaan and _lapimeno(lr, Mitat._luut(lr) + ["lowerarm" + lr])[0] > 0.002 else 0


## Kyynärpään vihje, jota nivelkorjaus ei joudu kiertämään (kierto = 0 kaikissa asennoissa): silloin kyynärpää ei hypi. Hinta =
## korjauksen kierto asteina asentojen yli, myös lähivihjeillä (hengitys ja huojunta siirtävät olkapäätä).
func _korjauskierto(lr: String, ky: Vector3) -> float:
	var h: Node3D = g._omat.hahmo
	var sk: Skeleton3D = h.skeleton
	var m: Transform3D = h.transform * h.model.transform * sk.transform
	var olka: Vector3 = m * sk.get_bone_global_pose(sk.find_bone("upperarm" + lr)).origin
	var kp: Vector3 = m * sk.get_bone_global_pose(sk.find_bone("lowerarm" + lr)).origin
	var kasi: Vector3 = m * sk.get_bone_global_pose(sk.find_bone("hand" + lr)).origin
	var ak := (kasi - olka).normalized()
	var a := (kp - olka).slide(ak)
	var b: Vector3 = (g._omat._kyynarpaa(lr, kasi, ky) - olka).slide(ak)
	return rad_to_deg(a.angle_to(b))


func _hae_vakaa() -> void:
	await _pysayta()
	var malli := _arg("--malli", "kyna")
	var lr := "_l" if malli in ["pallo", "lepo"] else "_r"
	var suunnat: Array[Vector3] = []
	for i in range(-4, 5):
		for j in 9:
			var v := Vector3(cos(i * PI / 9.0) * cos((j - 3) * PI / 9.0), sin(i * PI / 9.0), cos(i * PI / 9.0) * sin((j - 3) * PI / 9.0))
			suunnat.append(v)
	var tulos := []
	if malli == "pidike":  # kynä pidikkeessä: pyöräytys, jolla kirjoitusote käy siihen vakaasti
		for i in 24:
			g.pidike_kierto = i * TAU / 24.0
			var o: Dictionary = g.tee_ote("kyna")
			var summa := 0.0
			var l := 0.0
			for nojaus: float in [0.0, 0.5, 1.0]:
				for ylos: float in [0.0, 0.035]:
					_hairio = HAIRIOT[int(nojaus * 2.0) + (1 if ylos > 0.0 else 0)]
					g._vaihe = "taytto"
					g._nojaus = nojaus
					_asetu("piste")
					var t: Transform3D = g._tasolla_tf(Transform3D(Basis(), Esineet.PIDIKE) * g.pidikkeessa())
					t.origin += t.basis.y * ylos
					summa += _virhe("_r", o, t) * 20.0 + _korjauskierto("_r", o.kyynar)
					l = maxf(l, _lapimeno("_r", Mitat._luut("_r") + ["lowerarm_r"])[0])
			tulos.append([summa / 6.0 + l * 2000.0, i, l])
		tulos.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
		for q: Array in tulos.slice(0, 8):
			print("KG pidike vakaa hinta %.1f kierto %d läpi %.1f mm" % [q[0], q[1], q[2] * 1000.0])
		return
	if malli == "odotus":  # kynäkäden paikka, kun vasen käsi rypistää
		var ote: Dictionary = g.tee_ote("kyna")
		for x: float in [0.11, 0.13, 0.15, 0.17, 0.19, 0.21]:
			for z: float in [-0.04, -0.01, 0.02, 0.05, 0.08]:
				for y: float in [0.020, 0.035, 0.050]:
					var summa := 0.0
					var l := 0.0
					for nojaus: float in [0.0, 0.5, 1.0]:
						for ha: Vector3 in HAIRIOT:
							g._vaihe = "ryppy"
							g._nojaus = nojaus
							_hairio = ha
							_asetu("kaikki")
							summa += _virhe("_r", ote, g._tasolla_tf(g.kynakehys(Vector3(x, y, z)))) * 20.0 + _korjauskierto("_r", ote.kyynar)
						l = maxf(l, _lapimeno("_r", Mitat._luut("_r") + ["lowerarm_r"])[0])
					tulos.append([summa / 12.0 + l * 2000.0, Vector3(x, y, z), l])
		tulos.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
		for q: Array in tulos.slice(0, 14):
			print("KG pidike odotus hinta %.1f paikka %s läpi %.1f mm" % [q[0], q[1], q[2] * 1000.0])
		return
	var kierrot := Array(_arg("--kierrot", "15,16").split(",")).map(func(x: String) -> float: return float(x))
	var kierteet := Array(_arg("--kierteet", "0").split(",")).map(func(x: String) -> float: return float(x))
	var akselit := [Vector3(0.5, 1.0, 0.25), Vector3(0.35, 1.0, 0.25), Vector3(0.5, 1.0, 0.4), Vector3(0.35, 1.0, 0.4), Vector3(0.65, 1.0, 0.35)]
	for ki: float in kierrot:
		for kr: float in kierteet:
			var asennot := []
			if malli == "kyna":
				g.kyna_akseli = akselit[int(kr)]
			if malli == "kyna":
				g._nojaus = 1.0
				g._vaihe = "taytto"
				g.kyna_kierto = ki * TAU / 24.0
				for n: int in [1, 6, 20, 37, 39]:
					asennot.append(["ruudukko", g._tasolla_tf(g.kynakehys(g.KUPONKI + Paperi.metreina(Paperi.ruutu(n).get_center())))])
				asennot.append(["ruudukko", g._tasolla_tf(g.kynakehys(g.SYRJA + Vector3(0, 0.026, 0)))])
				asennot.append(["ruudukko", g._tasolla_tf(g.kynakehys(g.KUPONKI + Vector3(0, 0.012, 0) + Paperi.metreina(Paperi.ruutu(39).get_center() + Vector2(300, 60))))])
				asennot.append(["kaikki", g._tasolla_tf(g.kynakehys(Vector3(0.150, 0.0314, 0.060)))])
			elif malli == "laita":
				for u: float in [0.0, 0.15, 0.3, 0.45, 0.6, 0.8, 1.0]:
					asennot.append(["piste", Peli.laitakehys(g._oton_tf(smoothstep(0.0, 1.0, u)), 0.015 * smoothstep(0.7, 1.0, u), deg_to_rad(kr) * (1.0 - smoothstep(0.3, 0.94, u))),
						"ota", lerpf(Peli.OTTO[0], Peli.OTTO[1], u)])
				for u: float in [0.4, 1.0]:
					asennot.append(["nayta", Peli.laitakehys(g._vali(g._oton_tf(1.0), g._nayton_tf(), u), 0.0), "vie", 1.0])
			elif malli == "pallo":
				g._vaihe = "ryppy"
				for t: float in [0.34, 0.8, 0.95, 1.10, 1.22]:
					g._vt = t
					asennot.append(["kaikki", g._tasolla_tf(Transform3D(Basis(), g._pallon_paikka()))])
			var arvot := []
			for v: Vector3 in suunnat:
				var o: Dictionary = g.tee_ote(malli, NAN if malli == "kyna" else ki, -1, NAN, v, lr)
				var summa := 0.0
				var kerrat := 0
				for a: Array in asennot:
					if a.size() > 2:
						g._vaihe = a[2]
						g._vt = a[3]
					if a.size() > 4:
						g._nojaus = a[4]
					for ha: Vector3 in HAIRIOT:
						_hairio = ha
						_asetu(a[0])
						summa += _virhe(lr, o, a[1]) * 20.0 + _korjauskierto(lr, v)
						kerrat += 1
					if summa / kerrat > 25.0:
						break
				arvot.append(summa / kerrat)
			for i in suunnat.size():
				var pahin_l := 0.0
				var l := 0
				for j in suunnat.size():
					if suunnat[i].angle_to(suunnat[j]) < 0.40:
						pahin_l += arvot[j]
						l += 1
				tulos.append([arvot[i] + pahin_l / l, arvot[i], ki, kr, suunnat[i]])
	tulos.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	if malli == "kyna":  # läpimenot ja peittäminen vain vakaille
		tulos = tulos.slice(0, 24)
		for q: Array in tulos:
			g.kyna_akseli = akselit[int(q[3])]
			g.kyna_kierto = q[2] * TAU / 24.0
			var o: Dictionary = g.tee_ote(malli, NAN, -1, NAN, q[4], lr)
			var l := 0.0
			var pe := 0
			for n: int in [1, 3, 6, 20, 37, 39, 0]:
				_asetu("ruudukko")
				var p: Vector3 = g.KUPONKI + Paperi.metreina(Paperi.ruutu(n).get_center()) if n > 0 else g.SYRJA + Vector3(0, 0.026, 0)
				for ha: Vector3 in HAIRIOT:
					_hairio = ha
					_asetu("ruudukko")
					_virhe(lr, o, g._tasolla_tf(g.kynakehys(p)))
					l = maxf(l, _lapimeno(lr, Mitat._luut(lr) + ["lowerarm" + lr])[0])
				if n in [3, 20]:
					pe += _peitossa(lr)
			q[0] += l * 2000.0 + pe * 0.1
			q.append(l * 1000.0)
			q.append(pe)
		tulos.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
		for q: Array in tulos.slice(0, 10):
			print("KG kynä läpi %.1f mm peitossa %d hinta %.1f kierto %d akseli %s suunta %s" % [q[5], q[6], q[0], q[2], akselit[int(q[3])], (q[4] as Vector3).snapped(Vector3.ONE * 0.01)])
		return
	for q: Array in tulos.slice(0, 8):
		print("KG kynä vakaa %s lähistöineen %.1f oma %.1f kierto %d kierre %.0f suunta %s" % [malli, q[0], q[1], q[2], q[3], (q[4] as Vector3).snapped(Vector3.ONE * 0.01)])


# --- Otteiden haku ----------------------------------------------------------------------------------------------------------

func _pysayta() -> void:
	_peli()
	await _frames(4)
	g.set_process(false)


var _hairio := Vector3.ZERO  # hengitys ja huojunta siirtävät olkapäätä 1-2 cm: haku kokeilee ääripäät
const HAIRIOT := [Vector3(0, 0.02, 0.02), Vector3(0.01, -0.02, 0.02), Vector3(0, 0.02, -0.02), Vector3(-0.01, -0.02, -0.02)]


## Kamera ja vartalo rajaukseen kulma.
func _asetu(kulma: String) -> void:
	var r: Array = g._rajaukset()[kulma]
	g._silma = r[0]
	g._katsekohde = r[1]
	g._fov = r[2]
	g.eye = r[0]
	g._omat.siirto = g._omat.katse().inverse() * (g.SILMA + g.HARTIAT + g._kurotus() + _hairio - g.eye)
	var k: Vector2 = g._aim_to(r[1])
	g._yaw = PI + wrapf(k.x - PI, -PI, PI)
	g._pitch = k.y


## Käden virhe asennossa: paikka, kiertymä ja nivelkorjaukset yhtenä lukuna.
func _virhe(lr: String, o: Dictionary, tf: Transform3D) -> float:
	var h: Node3D = g._omat.hahmo
	g._omat.paivita(g.kumarrus, {lr: [o, tf]})
	h.refresh_pose()
	var x: Transform3D = h.transform.affine_inverse() * tf * (o.kasi as Transform3D)
	var sk: Skeleton3D = h.skeleton
	var nyt: Basis = (h.model.transform * sk.transform * sk.get_bone_global_pose(sk.find_bone("hand" + lr))).basis.orthonormalized()
	return g._omat.virhe(lr, [o, tf]) * 25.0 + nyt.get_rotation_quaternion().angle_to(x.basis.orthonormalized().get_rotation_quaternion()) + 0.01 * float(h.nivel_korjaukset)


const KYYNARIT := [Vector3(0.9, 0.2, 0.2), Vector3(0.9, -0.3, 0.2), Vector3(0.6, -0.8, 0.2), Vector3(0.4, -0.9, 0.5), Vector3(0.9, -0.1, 0.6)]


## Paras kierto, kääntö ja kyynärpää otteelle asennoissa asennot [[rajaus, Transform3D]]; hinta = virheet + läpimenot + kyynärpään hyppy.
func _hae(malli: String, lr: String, asennot: Array, kallistukset := [0.0]) -> Array:
	var l := []
	var luut: Array = Mitat._luut(lr) + ["lowerarm" + lr]
	for ka: float in kallistukset:
		for kaanto: int in ([0, 1] if _arg("--kaanto", "") == "" else [int(_arg("--kaanto", "1"))]):
			for i in 24:
				for ky: Vector3 in KYYNARIT:
					var o: Dictionary = g.tee_ote(malli, float(i), kaanto, ka, ky, lr)
					var hinta := 0.0
					var pahin_v := 0.0
					for a: Array in asennot:
						_asetu(a[0])
						var v := _virhe(lr, o, a[1])
						pahin_v = maxf(pahin_v, v)
						hinta += v
						if hinta > 3.0:
							break
					if hinta < 3.0:
						l.append([hinta, pahin_v, i, kaanto, ka, ky, 0.0])
	l.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	l = l.slice(0, 40)
	for q: Array in l:
		var o: Dictionary = g.tee_ote(malli, float(q[2]), q[3], q[4], q[5], lr)
		var edellinen := Vector3.INF
		for a: Array in asennot:
			_asetu(a[0])
			_virhe(lr, o, a[1])
			q[6] = maxf(q[6], _lapimeno(lr, luut)[0])
			var kp: Vector3 = g._omat.hahmo.transform * g._omat.hahmo.bone_position("lowerarm" + lr)
			if edellinen != Vector3.INF:
				q[0] += maxf(0.0, kp.distance_to(edellinen) - 0.20) * 4.0
			edellinen = kp
		q[0] += float(q[6]) * 60.0
	l.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	for q: Array in l.slice(0, 8):
		print("KG %s%s hinta %.2f pahin %.2f kierto %d kääntö %d kallistus %.2f kyynär %s läpi %.1f mm" % [malli, lr, q[0], q[1], q[2], q[3], q[4], q[5], float(q[6]) * 1000.0])
	return l


func _hae_laita() -> void:
	await _pysayta()
	var asennot := []
	for u: float in [0.0, 0.2, 0.4, 0.6, 0.8, 1.0]:
		asennot.append(["piste", Peli.laitakehys(g._oton_tf(u), 0.012 * smoothstep(0.7, 1.0, u))])
	asennot.append(["nayta", Peli.laitakehys(g._nayton_tf(), 0.0)])
	var l := _hae("laita", "_r", asennot, [float(_arg("--kallistus", "0.5"))])
	for j in mini(2, l.size()):
		var q: Array = l[j]
		var o: Dictionary = g.tee_ote("laita", float(q[2]), q[3], q[4], q[5], "_r")
		for i in asennot.size():
			if i in [0, 3, 5, 6]:
				_asetu(asennot[i][0])
				g._arkki.visible = true
				g._arkki.transform = g._oton_tf([0.0, 0.2, 0.4, 0.6, 0.8, 1.0][i]) if i < 6 else g._nayton_tf()
				_virhe("_r", o, asennot[i][1])
				g._cam.current = true
				g.super_kamera()
				await _frames(2)
				await _snap("laita_%d_%d" % [j, i])


func _hae_pallo() -> void:
	await _pysayta()
	var asennot := []
	g._vaihe = "ryppy"
	for t: float in [0.34, 0.8, 0.95, 1.10, 1.22]:
		g._vt = t
		asennot.append(["kaikki", g._tasolla_tf(Transform3D(Basis(), g._pallon_paikka()))])
	var l := _hae("pallo", "_l", asennot, [float(_arg("--kallistus", "0.0"))])
	for j in mini(3, l.size()):
		var q: Array = l[j]
		var o: Dictionary = g.tee_ote("pallo", float(q[2]), q[3], q[4], q[5], "_l")
		for i in [0, 2, 4]:
			_asetu("kaikki")
			g._vt = [0.34, 0.8, 0.95, 1.10, 1.22][i]
			g._asettele(0.0)
			(g._arkki.material_override as ShaderMaterial).set_shader_parameter("ryppy", 0.0 if i == 0 else 1.0)
			_virhe("_l", o, asennot[i][1])
			g._cam.current = true
			g.super_kamera()
			await _frames(2)
			await _snap("pallo_%d_%d" % [j, i])


## Montako ruudukon A numeroa käsi peittää pelaajan silmästä katsoen.
func _peitossa(lr: String) -> int:
	var inv := Transform3D(Peli.TASO, Vector3.ZERO).affine_inverse()
	var silma: Vector3 = inv * Peli.SILMA
	var osumat := {}
	for p: Vector3 in Pose.limb_points(g._omat.hahmo, g, Mitat._luut(lr)):
		var q: Vector3 = inv * p
		if q.y > silma.y - 0.02:
			continue
		var r := silma.lerp(q, (silma.y - Peli.KUPONKI.y) / (silma.y - q.y)) - Peli.KUPONKI
		for n in range(1, 40):
			if not osumat.has(n) and (Paperi.metreina(Paperi.ruutu(n).get_center()) - r).length() < 0.0032:
				osumat[n] = true
	return osumat.size()
