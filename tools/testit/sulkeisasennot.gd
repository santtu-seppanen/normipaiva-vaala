extends Node3D
## Sulkeisjärjestyksen asennot ja liikkeet (scripts/sulkeis.gd) Sulkeisjärjestysoppaan 2016 luvun 2 mukaan, numeroina ja
## kuvina kolmella vartalolla (hoikka alokas, pelaajan vatsakas hahmo ja portin vartiomiehen oletusvartalo). Ajo:
##   AJO_KANSIO=<kansio> NIVEL_LOKI=1 tools/testit/aja.sh tscn tools/testit/sulkeisasennot.tscn
## Tarkistaa (TESTI VIKA -rivit): A asento (kantojen väli, jalkaterien kulma 60°, polvet ja käsivarret suorina, nyrkki reiden
## sivussa rystyset sivulle, pää pystyssä, pohjat maassa, ei läpimenoja), L lepo (vasen jalka jalkaterän mitan sivulle, paino
## keskellä, kädet sivuilla), K käännökset (kantapää pysyy paikallaan, loppusuunta, vaiheen 1 jalka suorana päkiällä),
## M tahtimarssi (lähtö vasemmalla, tahti 114–120, tukijalka ei luista, kädet ääriasennoissa, pysähdys asentoon).
## Kuvat edestä, sivulta, takaa ja ylhäältä sekä jalat ja käsi läheltä: <vartalo>_<asento>_<kulma>.png.

const Looks := preload("res://scripts/looks.gd")
const Sotilas := preload("res://scripts/sotilas.gd")
const Pose := preload("res://scripts/pose.gd")
const Sulkeis := preload("res://scripts/sulkeis.gd")
const Lapimenot := preload("res://scripts/lapimenot.gd")

const SORMET := ["thumb", "index", "middle", "ring", "pinky"]

var out := "user://sulkeisasennot"
var cam: Camera3D
var s: RefCounted
var aika := 1.0
var kello := 0.0  # testin oma kello (s): kulkee pelin ajassa, joten luvut eivät riipu koneen nopeudesta (--kiintea)
var _pysayta := Callable()  # ehto, jonka täyttyessä liike pysäytetään samalla ruudulla (mittaus osumaruudulta)
var vikoja := 0
var nimi := ""


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		out = args[0]
	DirAccess.make_dir_recursive_absolute(out)
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color(0.82, 0.84, 0.86)
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color(0.9, 0.9, 0.92)
	env.environment.ambient_light_energy = 0.8
	add_child(env)
	for rot in [Vector3(-35, 160, 0), Vector3(-25, -30, 0)]:
		var sun := DirectionalLight3D.new()
		sun.rotation_degrees = rot
		sun.light_energy = 0.9
		add_child(sun)
	var maa := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(40, 40)
	maa.mesh = pm
	var mm := StandardMaterial3D.new()
	mm.albedo_color = Color(0.62, 0.6, 0.56)
	maa.material_override = mm
	add_child(maa)
	cam = Camera3D.new()
	cam.near = 0.02
	add_child(cam)
	cam.current = true
	_run.call_deferred()


func _process(delta: float) -> void:
	if s != null and aika > 0.0:
		kello += delta * aika
		s.paivita(delta * aika)
		if _pysayta.is_valid() and _pysayta.call():
			_pysayta = Callable()
			_nopeus = s.ch.anim.speed_scale
			s.ch.anim.speed_scale = 0.0
			aika = 0.0


func _vika(t: String) -> void:
	vikoja += 1
	print("TESTI VIKA %s %s" % [nimi, t])


func _ok(cond: bool, t: String) -> void:
	if cond:
		print("OK %s %s" % [nimi, t])
	else:
		_vika(t)


func _odota(sek: float) -> void:
	await get_tree().create_timer(sek).timeout


## Pysäyttää (tai jatkaa) moduulin ja animaation kuvien ajaksi.
var _nopeus := 1.0
func _tauko(c: Node3D, on: bool) -> void:
	if on:
		if aika > 0.0:  # ei jo pysäytetty (_pysayta)
			_nopeus = c.anim.speed_scale
		c.anim.speed_scale = 0.0
		aika = 0.0
	else:
		c.anim.speed_scale = _nopeus
		aika = 1.0
	await get_tree().process_frame


func _shot(tiedosto: String, kohde: Vector3, suunta: Vector3, matka: float, fov: float) -> void:
	cam.fov = fov
	cam.look_at_from_position(kohde + suunta.normalized() * matka, kohde, Vector3.UP if absf(suunta.normalized().y) < 0.95 else Vector3(0, 0, -1))
	await get_tree().process_frame
	await load("res://tools/testit/ruutu.gd").piirra(self)
	get_viewport().get_texture().get_image().save_png(out.path_join(tiedosto + ".png"))


## Kuvat hahmon omassa suunnassa (etu = hahmon edestä), jotta käännösten ja marssin kuvat ovat vertailukelpoisia.
func _kuvat(c: Node3D, tunnus: String, lahi := true) -> void:
	var b := c.global_basis.orthonormalized()
	var p := c.global_position
	var keski := p + Vector3(0, 0.93, 0)
	await _shot(tunnus + "_etu", keski, b * Vector3(0, 0.05, -1), 3.3, 36.0)
	await _shot(tunnus + "_sivu", keski, b * Vector3(-1, 0.05, 0), 3.3, 36.0)
	await _shot(tunnus + "_taka", keski, b * Vector3(0, 0.05, 1), 3.3, 36.0)
	await _shot(tunnus + "_yla", p + Vector3(0, 0.9, 0), Vector3(0, 1, 0), 3.4, 30.0)
	if lahi:
		await _shot(tunnus + "_jalat", p + Vector3(0, 0.08, 0), b * Vector3(0, 1, -0.55), 1.25, 30.0)
		await _shot(tunnus + "_kasi", p + b * Vector3(0.22, 0.86, 0), b * Vector3(1, 0.1, -0.5), 0.75, 30.0)
		await _shot(tunnus + "_kasi_vasen", p + b * Vector3(-0.22, 0.86, 0), b * Vector3(-1, 0.1, -0.5), 0.75, 30.0)
		var nyrkki: Vector3 = c.global_transform * (c.bone_position("hand_r") as Vector3) + Vector3(0, -0.05, 0)
		await _shot(tunnus + "_nyrkki_sivu", nyrkki, b * Vector3(1, 0, 0), 0.4, 30.0)
		await _shot(tunnus + "_nyrkki_etu", nyrkki, b * Vector3(0.3, 0, -1), 0.4, 30.0)
		await _shot(tunnus + "_nyrkki_taka", nyrkki, b * Vector3(0.3, 0, 1), 0.4, 30.0)
		await _shot(tunnus + "_nyrkki_ala", nyrkki, b * Vector3(0.5, -1, -0.3), 0.4, 30.0)


## Peukalon kärjen etäisyys etusormen tyviluun akselista (m): peukalo on etusormen kylkeä vasten, kun väli on sormien
## paksuuksien luokkaa.
func _peukalo(c: Node3D, lr: String) -> float:
	var sk: Skeleton3D = c.skeleton
	var s: float = (c.model.transform * sk.transform).basis.get_scale().x
	var t3 := sk.get_bone_global_pose(sk.find_bone("thumb_03" + lr))
	var leaf := sk.find_bone("thumb_04_leaf" + lr)
	var karki: Vector3 = t3 * (sk.get_bone_rest(leaf).origin if leaf >= 0 else Vector3(0, 0.025, 0))
	var a := sk.get_bone_global_pose(sk.find_bone("index_01" + lr)).origin
	var b := sk.get_bone_global_pose(sk.find_bone("index_02" + lr)).origin
	var t := clampf((karki - a).dot(b - a) / (b - a).length_squared(), 0.0, 1.0)
	return karki.distance_to(a.lerp(b, t)) * s


func _pisteet(c: Node3D, luut: Array) -> PackedVector3Array:
	return Pose.limb_points(c, c, luut, 1, null, null, true)


## Jalat: jalkaterän suunta ulospäin (°), kannan sisäreuna keskilinjasta (m, oma puoli +), pohjan alin kohta, polven kulma,
## saappaan pituus. Kaikki hahmon avaruudessa.
func _jalat(c: Node3D) -> Dictionary:
	var d := {}
	for lr: String in ["_l", "_r"]:
		var sd := 1.0 if lr == "_r" else -1.0
		var a: Vector3 = c.bone_position("foot" + lr)
		var b: Vector3 = c.bone_position("ball" + lr)
		var k: Vector3 = c.bone_position("calf" + lr)
		var t: Vector3 = c.bone_position("thigh" + lr)
		var suunta := Vector3(b.x - a.x, 0, b.z - a.z).normalized()
		var sis := INF
		var alin := INF
		var t0 := INF
		var t1 := -INF
		# Saapas: kärki on painotettu päkiän luuhun ja kanta sääreen (nilkan alapuoliset säären pisteet).
		var pts := _pisteet(c, ["foot" + lr, "ball" + lr])
		for p in _pisteet(c, ["calf" + lr]):
			if p.y < a.y:
				pts.append(p)
		for p in pts:
			alin = minf(alin, p.y)
			var u := (p - a).dot(suunta)
			t0 = minf(t0, u)
			t1 = maxf(t1, u)
			if u < 0.0:
				sis = minf(sis, sd * p.x)
		# Kannan pohjan keskikohta (takimmaiset 6 cm, alimmat 2 cm) ja päkiän kohta pohjassa.
		var kanta_y := INF
		var karki_y := INF
		for p in pts:
			var u := (p - a).dot(suunta)
			if u < t0 + 0.06:
				kanta_y = minf(kanta_y, p.y)
			elif u > t1 - 0.1:
				karki_y = minf(karki_y, p.y)
		var kanta := Vector3.ZERO
		var kn := 0
		for p in pts:
			if (p - a).dot(suunta) < t0 + 0.06 and p.y < kanta_y + 0.02:
				kanta += p
				kn += 1
		kanta = kanta / maxi(kn, 1)
		d[lr] = {"yaw": rad_to_deg(atan2(sd * suunta.x, -suunta.z)), "sis": sis, "alin": alin, "polvi": rad_to_deg((k - t).angle_to(a - k)),
			"pituus": t1 - t0, "nilkka": a, "kanta": Vector3(kanta.x, 0, kanta.z), "paikia": Vector3(b.x, 0, b.z), "kanta_y": kanta_y, "karki_y": karki_y}
	return d


## Käsi: kyynärpään kulma, nyrkin ja vartalon (reidet, lantio, selkäranka) pintojen pienin väli, rystysten suunta
## (kämmenselkä) ja sormien suunta hahmon avaruudessa, keskisormi reiden sivun keskikohdasta (z, m).
func _kasi(c: Node3D, lr: String) -> Dictionary:
	var sd := 1.0 if lr == "_r" else -1.0
	var u: Vector3 = c.bone_position("upperarm" + lr)
	var e: Vector3 = c.bone_position("lowerarm" + lr)
	var h: Vector3 = c.bone_position("hand" + lr)
	var luut: Array = ["hand" + lr]
	for f: String in SORMET:
		for n: String in ["01", "02", "03"]:
			luut.append("%s_%s%s" % [f, n, lr])
	var kasi := _pisteet(c, luut)
	var keho := _pisteet(c, ["thigh_l", "thigh_r", "pelvis", "spine_01", "spine_02", "spine_03"])
	var lo := Vector3.ONE * INF
	var hi := -Vector3.ONE * INF
	for p in kasi:
		lo = lo.min(p)
		hi = hi.max(p)
	var laatikko := AABB(lo, hi - lo).grow(0.06)
	var rako := INF
	var m: Vector3 = c.bone_position("middle_02" + lr)
	var z0 := INF
	var z1 := -INF
	for q in keho:
		if sd * q.x > 0.02 and absf(q.y - m.y) < 0.03:
			z0 = minf(z0, q.z)
			z1 = maxf(z1, q.z)
		if not laatikko.has_point(q):
			continue
		for p in kasi:
			rako = minf(rako, p.distance_squared_to(q))
	var ax := Pose.hand_axes(c, lr)
	var gb: Basis = (c.model.transform * c.skeleton.transform).basis.orthonormalized() * c.skeleton.get_bone_global_pose(c.skeleton.find_bone("hand" + lr)).basis.orthonormalized()
	return {"kyynar": rad_to_deg((e - u).angle_to(h - e)), "rako": sqrt(rako) if rako < INF else INF, "rystyset": -(gb * (ax[1] as Vector3)),
		"sormet": gb * (ax[0] as Vector3), "ranne": h, "keski_z": m.z - (z0 + z1) * 0.5, "olka": u, "kyynarpaa": e, "nyrkki": m}


func _paa(c: Node3D) -> Vector2:
	var ylos: Vector3 = c.bone_delta("Head") * Vector3.UP
	var eteen: Vector3 = c.bone_delta("Head") * Vector3(0, 0, -1)
	return Vector2(rad_to_deg(atan2(-ylos.z, ylos.y)), rad_to_deg(atan2(-eteen.x, -eteen.z)))


func _lapimenot(c: Node3D, kohta: String) -> void:
	var muut: Array = []
	var karkea: Array = []
	for rivi: String in Lapimenot.mittaa(c):
		var osat := rivi.split(" ")
		var kasi := false
		var runko := false
		for o: String in [osat[0], osat[1]]:
			kasi = kasi or o.begins_with("hand") or o.begins_with("lowerarm")
			runko = runko or o.begins_with("spine") or o.begins_with("pelvis") or o.begins_with("thigh")
		if kasi and runko:
			karkea.append(rivi)
		else:
			muut.append(rivi)
	_ok(muut.is_empty(), "%s: kehon omia läpimenoja %s" % [kohta, muut])
	# Käsi ja kyynärvarsi vartaloa vasten mitataan pinnasta: karkea kapselimalli ei tunne nyrkkiä eikä vaatteiden pintaa.
	for lr: String in ["_l", "_r"]:
		var d := _kasi_vartalossa(c, lr)
		_ok(d < 0.012, "%s: käsi %s ei vartalon sisällä (pinnan sisällä %.1f mm%s)" % [kohta, lr, d * 1000.0,
			"" if karkea.is_empty() else ", karkea malli: %s" % [karkea]])


## Kyynärvarren ja käden pinnan syvyys vartalon (lantio, selkä, reidet; paidan ja housujen pinta) sisällä, m (0 = ei sisällä).
## Vartalon pinta 2 cm ruutuina: (y, x) -> etu- ja takapinnan z, (y, z) -> sivujen x. Piste on sisällä, jos se on molempien välissä.
func _kasi_vartalossa(c: Node3D, lr: String) -> float:
	var luut: Array = ["lowerarm" + lr, "hand" + lr]
	for f: String in ["thumb", "index", "middle", "ring", "pinky"]:
		for n: String in ["01", "02", "03"]:
			luut.append("%s_%s%s" % [f, n, lr])
	var zx := {}
	var xz := {}
	for p in _pisteet(c, ["pelvis", "spine_01", "spine_02", "spine_03", "thigh_l", "thigh_r"]):
		var a := Vector2i(roundi(p.y / 0.02), roundi(p.x / 0.02))
		var b := Vector2i(roundi(p.y / 0.02), roundi(p.z / 0.02))
		var e: Vector2 = zx.get(a, Vector2(INF, -INF))
		zx[a] = Vector2(minf(e.x, p.z), maxf(e.y, p.z))
		var g: Vector2 = xz.get(b, Vector2(INF, -INF))
		xz[b] = Vector2(minf(g.x, p.x), maxf(g.y, p.x))
	var syvin := 0.0
	for p in _pisteet(c, luut):
		var a: Vector2 = zx.get(Vector2i(roundi(p.y / 0.02), roundi(p.x / 0.02)), Vector2(INF, -INF))
		var b: Vector2 = xz.get(Vector2i(roundi(p.y / 0.02), roundi(p.z / 0.02)), Vector2(INF, -INF))
		if p.z > a.x and p.z < a.y and p.x > b.x and p.x < b.y:
			syvin = maxf(syvin, minf(minf(p.z - a.x, a.y - p.z), minf(p.x - b.x, b.y - p.x)))
	return syvin


## Asennon mitat ja tarkistukset (myös käännöksen ja pysähdyksen jälkeen).
func _tarkista_asento(c: Node3D, kohta: String) -> Dictionary:
	var j := _jalat(c)
	var l: Dictionary = j["_l"]
	var r: Dictionary = j["_r"]
	var vali: float = float(l.sis) + float(r.sis)
	var kulma: float = float(l.yaw) + float(r.yaw)
	print("MITAT %s %s: kantojen väli %.1f mm, jalkaterät %.1f° + %.1f° = %.1f°, polvet %.1f°/%.1f°, pohjat y %.1f/%.1f mm, saapas %.0f mm" % [
		nimi, kohta, vali * 1000.0, l.yaw, r.yaw, kulma, l.polvi, r.polvi, float(l.alin) * 1000.0, float(r.alin) * 1000.0, float(l.pituus) * 1000.0])
	_ok(vali >= -0.001 and vali < 0.015, "%s: kantapäät yhdessä (väli %.1f mm, raja 0–15)" % [kohta, vali * 1000.0])
	_ok(absf(kulma - 60.0) < 5.0 and absf(float(l.yaw) - float(r.yaw)) < 4.0, "%s: jalkaterät 60° toisistaan (%.1f°, ero %.1f°)" % [kohta, kulma, absf(float(l.yaw) - float(r.yaw))])
	_ok(float(l.polvi) < 10.0 and float(r.polvi) < 10.0, "%s: polvet suorina (%.1f°/%.1f°)" % [kohta, l.polvi, r.polvi])
	_ok(absf(float(l.alin)) < 0.006 and absf(float(r.alin)) < 0.006, "%s: pohjat maassa (%.1f/%.1f mm)" % [kohta, float(l.alin) * 1000.0, float(r.alin) * 1000.0])
	_ok(maxf(absf(float(l.kanta_y)), absf(float(r.kanta_y))) < 0.006 and maxf(absf(float(l.karki_y)), absf(float(r.karki_y))) < 0.006,
		"%s: koko pohja maassa (kanta %.1f/%.1f mm, kärki %.1f/%.1f mm)" % [kohta, float(l.kanta_y) * 1000.0, float(r.kanta_y) * 1000.0, float(l.karki_y) * 1000.0, float(r.karki_y) * 1000.0])
	var rivit: Array = []
	for lr: String in ["_l", "_r"]:
		var sd := 1.0 if lr == "_r" else -1.0
		var k := _kasi(c, lr)
		rivit.append("%s kyynärpää %.1f°, rako %.1f mm, rystyset %s, sormet %s, keskisormi reiden keskeltä %.0f mm" % [lr, k.kyynar, float(k.rako) * 1000.0,
			(k.rystyset as Vector3).snapped(Vector3.ONE * 0.01), (k.sormet as Vector3).snapped(Vector3.ONE * 0.01), float(k.keski_z) * 1000.0])
		_ok(float(k.kyynar) < 12.0, "%s: käsivarsi %s suorana (%.1f°)" % [kohta, lr, k.kyynar])
		_ok(float(k.rako) < 0.012, "%s: nyrkki %s reiden sivussa (rako %.1f mm, raja 12)" % [kohta, lr, float(k.rako) * 1000.0])
		_ok((k.rystyset as Vector3).x * sd > 0.85, "%s: rystyset %s sivulle (%.2f)" % [kohta, lr, (k.rystyset as Vector3).x * sd])
		_ok(absf(float(k.keski_z)) < 0.04, "%s: keskisormi %s reiden keskikohdalla (%.0f mm)" % [kohta, lr, float(k.keski_z) * 1000.0])
		var pe := _peukalo(c, lr)
		_ok(pe > 0.006 and pe < 0.032, "%s: peukalo %s etusormen kylkeä vasten (kärki etusormen tyviluun akselista %.1f mm)" % [kohta, lr, pe * 1000.0])
		j["k" + lr] = k
	print("MITAT %s %s kädet: %s | %s" % [nimi, kohta, rivit[0], rivit[1]])
	var kl: Vector3 = j["k_l"].ranne
	var kr: Vector3 = j["k_r"].ranne
	var keski: float = (c.bone_position("pelvis") as Vector3).x
	_ok(absf((kl.x - keski) + (kr.x - keski)) < 0.015 and absf(kl.y - kr.y) < 0.015 and absf(kl.z - kr.z) < 0.02, "%s: kädet peilikuvat (vasen %s, oikea %s)" % [
		kohta, kl.snapped(Vector3.ONE * 0.001), kr.snapped(Vector3.ONE * 0.001)])
	var pa := _paa(c)
	print("MITAT %s %s pää: kallistus eteen %.1f°, kääntö %.1f°" % [nimi, kohta, pa.x, pa.y])
	_ok(absf(pa.x) < 3.0 and absf(pa.y) < 3.0, "%s: pää pystyssä ja katse eteen (%.1f°, %.1f°)" % [kohta, pa.x, pa.y])
	_lapimenot(c, kohta)
	return j


func _run() -> void:
	var vartalot := {
		"hoikka": {"skin": Color(1.0, 0.86, 0.76), "hair": "Hair_Buzzed", "hair_color": Color(0.45, 0.35, 0.22), "height": 1.76, "belly": 0.2},
		"pelaaja": {"skin": Color(1.0, 0.92, 0.84), "hair": "Hair_Buzzed", "hair_color": Looks.PLAYER_HAIR, "height": 1.8, "belly": 0.75, "sag": 1.0,
			"beard": true},
		# Varuskunnan portin vartiomies (retki_varuskunta.gd): oletusvartalo ilman vatsaa.
		"vartija": {"skin": Color(0.93, 0.78, 0.68), "hair": "Hair_Buzzed", "hair_color": Color(0.45, 0.35, 0.22), "height": 1.8},
	}
	var vain := ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--vain="):
			vain = a.substr(7)
	for avain: String in vartalot:
		if vain != "" and avain != vain:
			continue
		nimi = avain
		var c: Node3D = Looks.make(self, Sotilas.look(vartalot[avain]))
		Sotilas.dress(c, false, false)
		Sotilas.cap(c)
		c.name = "Sotilas_" + avain
		await get_tree().process_frame
		s = Sulkeis.new(c)
		# --- A: asento -----------------------------------------------------------------------------------------------
		s.asento(true)
		await _odota(0.6)
		var a := _tarkista_asento(c, "asento")
		var paikka0: Vector3 = c.position
		await _kuvat(c, avain + "_asento")
		# Liikkumatta: nilkat ja ranteet eivät liiku sekunnin aikana.
		var n0: Vector3 = c.bone_position("hand_r")
		var p0: Vector3 = c.bone_position("Head")
		await _odota(1.0)
		_ok((c.bone_position("hand_r") as Vector3).distance_to(n0) < 0.002 and (c.bone_position("Head") as Vector3).distance_to(p0) < 0.003,
			"asento: seistään liikkumatta (käsi %.1f mm, pää %.1f mm sekunnissa)" % [(c.bone_position("hand_r") as Vector3).distance_to(n0) * 1000.0,
			(c.bone_position("Head") as Vector3).distance_to(p0) * 1000.0])
		# --- L: lepo ---------------------------------------------------------------------------------------------------
		var t0 := kello
		s.lepo()
		while s.liikkeessa():
			await get_tree().process_frame
		var kesto := kello - t0
		await _odota(0.4)
		var j := _jalat(c)
		var siirto: float = (a["_l"].nilkka as Vector3).x - (j["_l"].nilkka as Vector3).x
		var pituus: float = j["_l"].pituus
		var lantio: Vector3 = c.bone_position("pelvis")
		var keski: float = ((j["_l"].nilkka as Vector3).x + (j["_r"].nilkka as Vector3).x) * 0.5
		print("MITAT %s lepo: vasen jalka sivulle %.0f mm (saapas %.0f mm), siirtymä %.2f s, lantio jalkojen keskeltä %.0f mm, oikea jalka liikkui %.1f mm, polvet %.1f°/%.1f°, pohjat %.1f/%.1f mm, jalkaterät %.1f°/%.1f°" % [
			nimi, siirto * 1000.0, pituus * 1000.0, kesto, (lantio.x - keski) * 1000.0, (j["_r"].nilkka as Vector3).distance_to(a["_r"].nilkka) * 1000.0,
			j["_l"].polvi, j["_r"].polvi, float(j["_l"].alin) * 1000.0, float(j["_r"].alin) * 1000.0, j["_l"].yaw, j["_r"].yaw])
		_ok(absf(siirto - pituus) < 0.03, "lepo: vasen jalka jalkaterän verran sivulle (%.0f mm, saapas %.0f mm)" % [siirto * 1000.0, pituus * 1000.0])
		_ok(kesto < 0.3, "lepo: jalka viedään terävästi (%.2f s)" % kesto)
		_ok((j["_r"].nilkka as Vector3).distance_to(a["_r"].nilkka) < 0.004, "lepo: oikea jalka pysyy paikallaan")
		_ok(absf(lantio.x - keski) < 0.02, "lepo: paino tasan molemmilla jaloilla (lantio %.0f mm jalkojen keskeltä)" % ((lantio.x - keski) * 1000.0))
		_ok(float(j["_l"].polvi) < 10.0 and float(j["_r"].polvi) < 10.0, "lepo: polvet suorina (%.1f°/%.1f°)" % [j["_l"].polvi, j["_r"].polvi])
		_ok(absf(float(j["_l"].alin)) < 0.006 and absf(float(j["_r"].alin)) < 0.006, "lepo: pohjat maassa (%.1f/%.1f mm)" % [float(j["_l"].alin) * 1000.0, float(j["_r"].alin) * 1000.0])
		for lr: String in ["_l", "_r"]:
			var sd := 1.0 if lr == "_r" else -1.0
			var k := _kasi(c, lr)
			var lonkka: Vector3 = c.bone_position("thigh" + lr)
			print("MITAT %s lepo käsi %s: kyynärpää %.1f°, rako %.1f mm, ranne lonkasta %s" % [nimi, lr, k.kyynar, float(k.rako) * 1000.0,
				((k.ranne as Vector3) - lonkka).snapped(Vector3.ONE * 0.001)])
			_ok(sd * ((k.ranne as Vector3).x - lonkka.x) > 0.06 and absf((k.ranne as Vector3).z - lonkka.z) < 0.1,
				"lepo: käsi %s vapaasti sivulla, ei selän takana (ranne lonkasta %s)" % [lr, ((k.ranne as Vector3) - lonkka).snapped(Vector3.ONE * 0.001)])
			_ok(float(k.rako) < 0.05 and float(k.rako) > 0.004, "lepo: käsi %s irti reidestä mutta lähellä (rako %.1f mm)" % [lr, float(k.rako) * 1000.0])
		_lapimenot(c, "lepo")
		await _kuvat(c, avain + "_lepo")
		# --- K: käännökset -----------------------------------------------------------------------------------------
		s.asento()
		await _odota(0.5)
		for kn: Array in [["oikeaan", -PI / 2.0, "_r", "_l"], ["vasempaan", PI / 2.0, "_l", "_r"], ["tays", PI, "_l", "_r"]]:
			var kohta: String = "käännös " + String(kn[0])
			var ennen := _jalat(c)
			var napa0: Vector3 = c.transform * (ennen[kn[2]].kanta as Vector3)
			var pk0: Vector3 = c.transform * (ennen[kn[3]].paikia as Vector3)
			var yaw0: float = c.rotation.y
			s.kaannos(float(kn[1]))
			while s.kaannos_u < 0.97 and s.tila == "kaannos":
				await get_tree().process_frame
			await _tauko(c, true)
			var v1 := _jalat(c)
			var napa1: Vector3 = c.transform * (v1[kn[2]].kanta as Vector3)
			var pk1: Vector3 = c.transform * (v1[kn[3]].paikia as Vector3)
			print("MITAT %s %s vaihe 1: kiertynyt %.1f°, kantapää liikkui %.1f mm, päkiä liikkui %.1f mm, vapaan jalan polvi %.1f°, tukijalan polvi %.1f°, vapaan jalan kanta ylhäällä %.0f mm" % [
				nimi, kohta, rad_to_deg(wrapf(c.rotation.y - yaw0, -PI, PI + 0.01)), napa1.distance_to(napa0) * 1000.0, pk1.distance_to(pk0) * 1000.0,
				v1[kn[3]].polvi, v1[kn[2]].polvi, ((v1[kn[3]].nilkka as Vector3).y - (ennen[kn[3]].nilkka as Vector3).y) * 1000.0])
			_ok(napa1.distance_to(napa0) < 0.015, "%s: kantapää pysyy paikallaan (%.1f mm)" % [kohta, napa1.distance_to(napa0) * 1000.0])
			if String(kn[0]) != "tays":
				_ok(pk1.distance_to(pk0) < 0.03, "%s: toisen jalan päkiä pysyy paikallaan (%.1f mm)" % [kohta, pk1.distance_to(pk0) * 1000.0])
			_ok(float(v1[kn[3]].polvi) < 14.0, "%s: vapaa jalka suorana (polvi %.1f°)" % [kohta, v1[kn[3]].polvi])
			_lapimenot(c, kohta + " vaihe 1")
			await _kuvat(c, "%s_kaannos_%s_v1" % [avain, kn[0]], false)
			await _shot("%s_kaannos_%s_v1_jalat" % [avain, kn[0]], c.global_position + Vector3(0, 0.08, 0), c.global_basis.orthonormalized() * Vector3(0.5, 0.8, -0.6), 1.5, 30.0)
			await _tauko(c, false)
			while s.liikkeessa():
				await get_tree().process_frame
			await _odota(0.3)
			var kulma := rad_to_deg(wrapf(c.rotation.y - yaw0, -PI + 0.01, PI + 0.01))
			_ok(absf(kulma - rad_to_deg(float(kn[1]))) < 0.5, "%s: loppusuunta %.1f° (tavoite %.0f°)" % [kohta, kulma, rad_to_deg(float(kn[1]))])
			var jalk := _tarkista_asento(c, kohta + " loppu")
			var napa2: Vector3 = c.transform * (jalk[kn[2]].kanta as Vector3)
			_ok(napa2.distance_to(napa0) < 0.015, "%s: kantapää lopussa samassa paikassa (%.1f mm)" % [kohta, napa2.distance_to(napa0) * 1000.0])
			await _kuvat(c, "%s_kaannos_%s_loppu" % [avain, kn[0]], false)
		# Takaisin alkusuuntaan (oikeaan + vasempaan + täys = 180°): täyskäännös.
		s.kaannos(PI)
		while s.liikkeessa():
			await get_tree().process_frame
		print("MITAT %s käännösten jälkeen: paikka siirtynyt %.0f mm, suunta %.1f°" % [nimi, c.position.distance_to(paikka0) * 1000.0, rad_to_deg(wrapf(c.rotation.y, -PI, PI))])
		# --- M: tahtimarssi ------------------------------------------------------------------------------------------
		await _odota(0.3)
		var alku := _jalat(c)
		var oikea0: Vector3 = c.transform * (alku["_r"].nilkka as Vector3)
		var lahto: Vector3 = c.position
		s.mars()
		# Lähtöaskel: mittaus ja kuva sillä ruudulla, jolla vasen jalka osuu maahan (oikea käsi edessä, vasen takana).
		var oikea_liike := 0.0
		_pysayta = func() -> bool: return s.vasen_n >= 1
		while s.vasen_n < 1:
			oikea_liike = maxf(oikea_liike, (c.transform * (c.bone_position("foot_r") as Vector3)).distance_to(oikea0))
			await get_tree().process_frame
		await _tauko(c, true)
		var la := _jalat(c)
		var askel0: float = -((la["_l"].nilkka as Vector3).z - (la["_r"].nilkka as Vector3).z)
		print("MITAT %s lähtöaskel: vasen jalka oikean edessä %.0f mm (saapas %.0f mm), oikea jalka liikkui sitä ennen %.0f mm, kuljettu %.0f mm" % [nimi, askel0 * 1000.0,
			float(la["_l"].pituus) * 1000.0, oikea_liike * 1000.0, s.matka * 1000.0])
		_ok(oikea_liike < 0.03, "marssi: lähtö vasemmalla jalalla (oikea tukijalka liikkui %.0f mm)" % (oikea_liike * 1000.0))
		_ok(askel0 > 0.7 * float(la["_l"].pituus) and askel0 < 1.4 * float(la["_l"].pituus), "marssi: lähtöaskel noin jalkaterän mittainen (%.0f mm, saapas %.0f mm)" % [
			askel0 * 1000.0, float(la["_l"].pituus) * 1000.0])
		_ok(float(la["_l"].polvi) < 12.0 and float(la["_r"].polvi) < 12.0, "marssi: lähtöaskeleessa polvet suorina (%.1f°/%.1f°)" % [la["_l"].polvi, la["_r"].polvi])
		_ok(absf(float(la["_l"].alin)) < 0.008 and absf(float(la["_r"].alin)) < 0.008, "marssi: lähtöaskeleessa pohjat maassa (%.1f/%.1f mm)" % [
			float(la["_l"].alin) * 1000.0, float(la["_r"].alin) * 1000.0])
		_lapimenot(c, "lähtöaskel")
		await _marssikadet(c, "lähtöaskel", "_r")
		await _kuvat(c, avain + "_mars_lahto", false)
		await _tauko(c, false)
		# Tahti ja tukijalan luisto: kolme kierrosta.
		var askel_t: Array = []
		var luisto := 0.0
		var tuki0 := Vector3.ZERO
		var ed: int = s.vasen_n
		var kuvattu := false
		var puolivali := false
		var neljannes := false
		var pohja := Vector2(INF, -INF)  # saappaiden alimman kohdan vaihtelu yhden kierroksen aikana
		while s.vasen_n < 11:
			if s.vasen_n == 10:
				var alin := INF
				for p in _pisteet(c, ["foot_l", "ball_l", "calf_l", "foot_r", "ball_r", "calf_r"]):
					alin = minf(alin, p.y)
				pohja = Vector2(minf(pohja.x, alin), maxf(pohja.y, alin))
			if s.vasen_n != ed:
				ed = s.vasen_n
				askel_t.append(kello)
			if s.vaihe > 0.06 and s.vaihe < 0.4:
				var tuki: Vector3 = c.transform * (c.bone_position("foot_l") as Vector3)
				if tuki0 == Vector3.ZERO:
					tuki0 = tuki
				luisto = maxf(luisto, Vector2(tuki.x - tuki0.x, tuki.z - tuki0.z).length())
			else:
				tuki0 = Vector3.ZERO
			if not kuvattu and s.vasen_n == 3 and s.vaihe > 0.49 and s.vaihe < 0.56:
				kuvattu = true
				await _tauko(c, true)
				await _marssikadet(c, "oikea askel", "_l")
				_lapimenot(c, "marssi, oikea askel")
				await _kuvat(c, avain + "_mars_oikea", false)
				await _tauko(c, false)
				askel_t.clear()
			if kuvattu and s.vasen_n == 4 and s.vaihe > 0.24 and s.vaihe < 0.3 and not puolivali:
				puolivali = true
				await _tauko(c, true)
				_lapimenot(c, "marssi, kädet ohittamassa")
				await _shot(avain + "_mars_ohitus_etu", c.global_position + Vector3(0, 0.95, 0), c.global_basis.orthonormalized() * Vector3(0, 0.05, -1), 3.3, 36.0)
				await _shot(avain + "_mars_ohitus_sivu", c.global_position + Vector3(0, 0.95, 0), c.global_basis.orthonormalized() * Vector3(-1, 0.05, 0), 3.3, 36.0)
				await _tauko(c, false)
				askel_t.clear()
			if kuvattu and s.vasen_n == 5 and s.vaihe > 0.1 and s.vaihe < 0.16 and not neljannes:
				neljannes = true
				await _tauko(c, true)
				_lapimenot(c, "marssi, käsi nousemassa eteen")
				await _shot(avain + "_mars_nousu_etu", c.global_position + Vector3(0, 0.95, 0), c.global_basis.orthonormalized() * Vector3(0, 0.05, -1), 3.3, 36.0)
				await _shot(avain + "_mars_nousu_viisto", c.global_position + Vector3(0, 0.95, 0), c.global_basis.orthonormalized() * Vector3(0.7, 0.15, -0.8), 3.3, 36.0)
				await _tauko(c, false)
				askel_t.clear()
			await get_tree().process_frame
		await _tauko(c, true)
		await _marssikadet(c, "vasen askel", "_r")
		_lapimenot(c, "marssi")
		var pm := _paa(c)
		_ok(absf(pm.x) < 4.0, "marssi: pää pystyssä (%.1f°)" % pm.x)
		await _kuvat(c, avain + "_mars_vasen", false)
		await _shot(avain + "_mars_vasen_viisto", c.global_position + Vector3(0, 0.95, 0), c.global_basis.orthonormalized() * Vector3(-0.7, 0.15, -0.8), 3.3, 36.0)
		await _tauko(c, false)
		if askel_t.size() >= 2:
			var tahti: float = 120.0 * (askel_t.size() - 1) / (float(askel_t[-1]) - float(askel_t[0]))
			print("MITAT %s marssi: tahti %.0f askelta/min, tukijalan luisto enintään %.0f mm, askel %.0f mm" % [nimi, tahti, luisto * 1000.0, Sulkeis.MARS_ASKEL * 1000.0])
			_ok(tahti > 112.0 and tahti < 122.0, "marssi: tahti 114–120 askelta minuutissa (%.0f)" % tahti)
		_ok(luisto < 0.05, "marssi: tukijalka ei luista (%.0f mm)" % (luisto * 1000.0))
		print("MITAT %s marssi: saappaiden alin kohta kierroksen aikana %.1f … %.1f mm maasta" % [nimi, pohja.x * 1000.0, pohja.y * 1000.0])
		_ok(pohja.x > -0.008 and pohja.y < 0.008, "marssi: tukijalan pohja maassa (alin kohta %.1f … %.1f mm)" % [pohja.x * 1000.0, pohja.y * 1000.0])
		# Pysäytys: suoritusosa oikean jalan osuessa maahan, vasemmalla vielä askel ja oikea viereen.
		while not (s.vaihe > 0.5 and s.vaihe < 0.56):
			await get_tree().process_frame
		var seis_n: int = s.vasen_n
		s.seis()
		while s.tila == "mars":
			await get_tree().process_frame
		_ok(s.vasen_n == seis_n + 1, "seis: vasemmalla jalalla vielä yksi askel (%d)" % (s.vasen_n - seis_n))
		var vasen0: Vector3 = c.transform * (c.bone_position("foot_l") as Vector3)
		var t1 := kello
		var puoli := false
		while s.tila == "seis":
			if not puoli and kello - t1 > 0.25:
				puoli = true
				await _tauko(c, true)
				await _kuvat(c, avain + "_seis_kesken", false)
				await _tauko(c, false)
			await get_tree().process_frame
		await _odota(0.3)
		var vasen1: Vector3 = c.transform * (c.bone_position("foot_l") as Vector3)
		print("MITAT %s seis: vasen jalka liikkui pysähdyksessä %.0f mm (vaaka), matka yhteensä %.2f m, paikka %.2f m lähdöstä" % [nimi,
			Vector2(vasen1.x - vasen0.x, vasen1.z - vasen0.z).length() * 1000.0, s.matka, c.position.distance_to(lahto)])
		_ok(Vector2(vasen1.x - vasen0.x, vasen1.z - vasen0.z).length() < 0.05, "seis: vasen jalka jää paikalleen ja oikea tuodaan viereen (%.0f mm)" % (
			Vector2(vasen1.x - vasen0.x, vasen1.z - vasen0.z).length() * 1000.0))
		_ok(absf(s.matka - c.position.distance_to(lahto)) < 0.01, "seis: kuljettu matka täsmää (%.2f / %.2f m)" % [s.matka, c.position.distance_to(lahto)])
		_tarkista_asento(c, "seis loppu")
		await _kuvat(c, avain + "_seis_loppu", false)
		# Katse oikeaan (ojennus, ohimarssi).
		s.katse(deg_to_rad(-50.0))
		await _odota(0.4)
		var pk := _paa(c)
		_ok(absf(pk.y + 50.0) < 6.0, "katse oikeaan: pää kääntyy (%.1f°)" % pk.y)
		await _shot(avain + "_katse_oikeaan", c.global_position + Vector3(0, 1.3, 0), c.global_basis.orthonormalized() * Vector3(0, 0.05, -1), 1.6, 36.0)
		s.katse(0.0)
		s = null
		c.queue_free()
		await get_tree().process_frame
	print("SULKEISASENNOT valmis, vikoja %d, kuvat %s" % [vikoja, out])
	get_tree().quit()


## Marssin kädet ääriasennossa: edessä käyvän käden (edessa) kyynärvarsi vaakasuorassa ja nyrkki navan kohdalla vartalon
## edessä; takana käyvä käsi suorana sivulla takaviistossa, nyrkki vyötärön korkeudella, rystyset yläviistoon ulos.
func _marssikadet(c: Node3D, kohta: String, edessa: String) -> void:
	var takana := "_l" if edessa == "_r" else "_r"
	var e := _kasi(c, edessa)
	var t := _kasi(c, takana)
	var sd := 1.0 if takana == "_r" else -1.0
	var lantio: Vector3 = c.bone_position("pelvis")
	var vyotaro: float = lerpf(lantio.y, (c.bone_position("spine_02") as Vector3).y, 0.5)
	var kv: Vector3 = (e.ranne as Vector3) - (e.kyynarpaa as Vector3)
	var kalt := rad_to_deg(asin(kv.normalized().y))
	var tk: Vector3 = ((t.ranne as Vector3) - (t.olka as Vector3)).normalized()
	print("MITAT %s marssin kädet %s: edessä %s kyynärvarsi %.1f° vaakatasosta, nyrkki keskilinjasta %.0f mm ja lantion luusta eteen %.0f mm, korkeus %.0f mm (napa n. %.0f), rako vartaloon %.1f mm | takana %s kyynärpää %.1f°, kulma pystystä %.0f°, takaviistoon %.0f°, nyrkki y %.0f mm (vyötärö %.0f), rystyset %s" % [
		nimi, kohta, edessa, kalt, ((e.nyrkki as Vector3).x - lantio.x) * 1000.0, -((e.nyrkki as Vector3).z - lantio.z) * 1000.0, (e.nyrkki as Vector3).y * 1000.0,
		vyotaro * 1000.0, float(e.rako) * 1000.0, takana, t.kyynar, rad_to_deg(acos(clampf(-tk.y, -1.0, 1.0))), rad_to_deg(atan2(tk.z, sd * tk.x)),
		(t.nyrkki as Vector3).y * 1000.0, vyotaro * 1000.0, (t.rystyset as Vector3).snapped(Vector3.ONE * 0.01)])
	_ok(absf(kalt) < 8.0, "marssi %s: edessä käyvän käden kyynärvarsi vaakasuorassa (%.1f°)" % [kohta, kalt])
	_ok(absf((e.nyrkki as Vector3).x - lantio.x) < 0.09 and (e.nyrkki as Vector3).z < lantio.z - 0.08, "marssi %s: nyrkki vartalon edessä navan kohdalla (keskilinjasta %.0f mm)" % [
		kohta, ((e.nyrkki as Vector3).x - lantio.x) * 1000.0])
	# Vaakasuoran kyynärvarren nyrkki on kyynärpään korkeudella: niin alhaalla kuin olkavarsi sallii (olkavarsi lähes pystyssä).
	var ov := rad_to_deg(((e.kyynarpaa as Vector3) - (e.olka as Vector3)).angle_to(Vector3.DOWN))
	_ok((e.nyrkki as Vector3).y > vyotaro - 0.03 and (e.nyrkki as Vector3).y < vyotaro + 0.2 and ov < 35.0,
		"marssi %s: etunyrkki vatsan korkeudella (%.0f mm, vyötärö %.0f) ja olkavarsi lähes pystyssä (%.0f°)" % [kohta, (e.nyrkki as Vector3).y * 1000.0, vyotaro * 1000.0, ov])
	_ok(float(e.rako) > 0.003, "marssi %s: etunyrkki ei mene vartalon sisään (rako %.1f mm)" % [kohta, float(e.rako) * 1000.0])
	_ok(float(t.kyynar) < 12.0, "marssi %s: takana käyvä käsi suorana (%.1f°)" % [kohta, t.kyynar])
	_ok(sd * tk.x > 0.3 and tk.z > 0.05, "marssi %s: takakäsi sivulle hieman takaviistoon (%s)" % [kohta, tk.snapped(Vector3.ONE * 0.01)])
	_ok(absf((t.nyrkki as Vector3).y - vyotaro) < 0.1, "marssi %s: takanyrkki vyötärön korkeudella (%.0f mm, vyötärö %.0f)" % [kohta, (t.nyrkki as Vector3).y * 1000.0, vyotaro * 1000.0])
	_ok((t.rystyset as Vector3).y > 0.3 and sd * (t.rystyset as Vector3).x > 0.2, "marssi %s: takakäden rystyset yläviistoon ulos (%s)" % [kohta, (t.rystyset as Vector3).snapped(Vector3.ONE * 0.01)])
