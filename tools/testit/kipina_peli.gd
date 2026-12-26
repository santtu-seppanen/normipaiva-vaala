extends Node3D
## Kipinävuoron kädet (scripts/kipina_vahti.gd) ilman muuta maailmaa: joka työstä kuvat vaiheittain ja mittaukset joka ruudussa.
## Ajo: tools/testit/aja.sh [--kiintea] tscn tools/testit/kipina_peli.tscn [--osa=tyot|lapi|loppu] [--kuvat=0] [--sivu=1]
##   tyot  raapaisu, pilke, kannen sulkeminen, halko, venttiili: käsi pysyy pyydetyssä paikassa eikä mene kamiinan sisään
##   lapi  läpimenotarkistus (Asento.solids) vahdille ja nukkujille lepoasennossa
##   haku  otteiden suunnat: mistä asennoista käsi yltää kohteeseen ilman nivelrajausta (kipina_vahti.gd:n suuntien valintaan)
##   reitti halon asento luukulla niin, että myös nosto laatikolta luukulle on sileä (ASENNOT.luukku)
##   polvi koukkukäden välipiste vasemman polven yli venttiilille (POLVEN_YLI): ei reiteen eikä nivelrajoihin
##   vuoro koko vuoro alusta loppuun oikeilla näppäimillä, --tapa=huolellinen|torkku|hosuja (aja --kiintea)
##   ruudut varoitus ja nukkujan puhekupla eri ruutukooilla (V-854)
##   loppu Esc kesken (quit) ja palanut teltta (burned)
## --sivu=1 kuvaa myös sivulta ja vastapuolelta. Löydös = rivi TESTI VIKA.

const Peli := preload("res://scripts/kipina_game.gd")
const Asento := preload("res://tools/testit/asento.gd")
const Pose := preload("res://scripts/pose.gd")
const Ruutu := preload("res://tools/testit/ruutu.gd")

var out := "user://kipina_peli"
var _g: Variant
var _nro := 0
var _huonoin := {}


func _arg(nimi: String, oletus: String) -> String:
	for a in OS.get_cmdline_user_args():
		if a.begins_with(nimi + "="):
			return a.substr(nimi.length() + 1)
	return oletus


func _ok(cond: bool, t: String) -> void:
	print(("KG OK " if cond else "TESTI VIKA ") + t)


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _uusi(siemen := 7) -> void:
	_g = Peli.new()
	_g.seed_value = siemen
	_g.auto_rumors = false
	add_child(_g)
	await _frames(30)


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0 and not args[0].begins_with("--"):
		out = args[0]
	DirAccess.make_dir_recursive_absolute(out)
	await get_tree().process_frame
	match _arg("--osa", "tyot"):
		"tyot":
			await _tyot()
		"lapi":
			await _lapi()
		"loppu":
			await _loppu()
		"haku":
			await _haku()
		"reitti":
			await _reitti()
		"polvi":
			await _polvi()
		"vuoro":
			await _vuoro(_arg("--tapa", "huolellinen"))
		"ruudut":
			await _ruudut()
	print("KG valmis")
	get_tree().quit()


func _kuva(nimi: String) -> void:
	if _arg("--kuvat", "1") == "0":
		return
	_nro += 1
	await Ruutu.kuva(self, "%s/kv_%02d_%s.png" % [out, _nro, nimi])
	if _arg("--sivu", "0") == "1":
		var vanha: Transform3D = _g._cam.transform
		_g._hud.visible = false
		for k: Array in [["s", Vector3(0.75, 1.25, 1.35), Vector3(-0.2, 0.75, 0.55)], ["v", Vector3(-0.75, 1.45, -0.1), Vector3(-0.15, 0.75, 0.7)]]:
			_g._cam.look_at_from_position(k[1], k[2])
			await Ruutu.kuva(self, "%s/kv_%02d_%s_%s.png" % [out, _nro, nimi, k[0]])
		_g._hud.visible = true
		_g._cam.transform = vanha


## Käden pisteiden syvyys kamiinan rungon sisällä (m): runko on lieriö, kannen aukko sallitaan vain esineelle, ei kädelle.
func _kamiinassa(lr: String) -> float:
	var syvin := 0.0
	var luut := ["hand" + lr, "lowerarm" + lr]
	for f: String in ["thumb", "index", "middle", "ring", "pinky"]:
		for k: String in ["01", "02", "03"]:
			luut.append("%s_%s%s" % [f, k, lr])
	for q: Vector3 in Pose.limb_points(_g._vahti.hahmo, _g._stage, luut):
		var d := Vector2(q.x - Peli.STOVE_AT.x, q.z - Peli.STOVE_AT.z).length()
		if d < Peli.STOVE_R and q.y < Peli.STOVE_Y0 + Peli.STOVE_H and q.y > Peli.STOVE_Y0:
			syvin = maxf(syvin, minf(Peli.STOVE_R - d, Peli.STOVE_Y0 + Peli.STOVE_H - q.y))
	return syvin


## Käden ja kyynärvarren pienin rako reisiin ja sääriin (m): alle nollan = sisällä. Reisi likimain lieriönä luun ympärillä.
func _reisi(lr: String) -> float:
	var h: Variant = _g._vahti.hahmo
	var rako := 1.0
	var luut := ["hand" + lr, "lowerarm" + lr, "middle_02" + lr, "index_02" + lr]
	for q: Vector3 in Pose.limb_points(h, h, luut):
		for j: String in ["_l", "_r"]:
			for r: Array in [["thigh", "calf", 0.078, 0.060], ["calf", "foot", 0.058, 0.042]]:
				var a: Vector3 = h.bone_position(r[0] + j)
				var b: Vector3 = h.bone_position(r[1] + j)
				var t := clampf((q - a).dot(b - a) / (b - a).length_squared(), 0.0, 1.0)
				rako = minf(rako, q.distance_to(a.lerp(b, t)) - lerpf(r[2], r[3], t))
	return rako


## Askeltaa pelin tasavälein (tulos ei riipu koneen nopeudesta), mittaa joka ruudun ja kuvaa pyydetyillä hetkillä.
func _aja(nimi: String, kesto: float, kuvat: Array, joka_ruutu := Callable()) -> void:
	const ASKEL := 1.0 / 60.0
	_g.set_process(false)
	var t := 0.0
	var i := 0
	var virhe := {"_l": [0.0, 0.0], "_r": [0.0, 0.0]}
	var syvin := {"_l": [0.0, 0.0], "_r": [0.0, 0.0]}
	var matka := {"_l": [0.0, 0.0], "_r": [0.0, 0.0]}
	var hyppy := {"_l": [0.0, 0.0], "_r": [0.0, 0.0]}
	var edell := {}
	var nopein := {"_l": 0.0, "_r": 0.0}
	var rajattu := 0
	while t < kesto:
		if joka_ruutu.is_valid():
			joka_ruutu.call(t)
		_g._process(ASKEL)
		t += ASKEL
		_g._vahti.hahmo.refresh_pose()
		rajattu = maxi(rajattu, _g._vahti.hahmo.nivel_korjaukset)
		for lr: String in ["_l", "_r"]:
			var e: float = _g._vahti.virhe(lr)
			var paikka: Vector3 = _g._vahti.hahmo.bone_position("hand" + lr)
			if edell.has(lr):  # hyppy = käden nopeuden muutos kahden ruudun välillä
				var askel: Vector3 = paikka - edell[lr][0]
				var muutos := askel.distance_to(edell[lr][1])
				if muutos > hyppy[lr][0]:
					hyppy[lr] = [muutos, t]
				nopein[lr] = maxf(nopein[lr], askel.length() / ASKEL)
				edell[lr] = [paikka, askel]
			else:
				edell[lr] = [paikka, Vector3.ZERO]
			if _arg("--jalki", "") == nimi + lr:  # yhden käden kulku ruutu ruudulta
				print("KG JÄLKI %.3f paikka %s kohde %s paino %.2f askel %.0f mm rajattu %d" % [t, (_g._vahti.hahmo.transform * paikka).snapped(Vector3.ONE * 0.001), (_g._vahti.hahmo.transform * (_g._vahti._k[lr] as Transform3D).origin).snapped(Vector3.ONE * 0.001), _g._vahti._rata_nyt[lr][2], (edell[lr][1] as Vector3).length() * 1000.0, _g._vahti.hahmo.nivel_korjaukset])
			if e > matka[lr][0]:
				matka[lr] = [e, t]
			if _g._vahti.kosketus(lr) and e > virhe[lr][0]:
				virhe[lr] = [e, t]
			if int(t * 60.0) % 2 == 0:
				var s := _kamiinassa(lr)
				if s > syvin[lr][0]:
					syvin[lr] = [s, t]
		if i < kuvat.size() and t >= float(kuvat[i]):
			await _kuva("%s_%03d" % [nimi, roundi(t * 100.0)])
			i += 1
		else:
			await get_tree().process_frame
	_g.set_process(true)
	for lr: String in ["_l", "_r"]:
		_ok(virhe[lr][0] < 0.012, "%s: käsi%s on kosketuksissa paikallaan (virhe %.0f mm hetkellä %.2f s; matkalla enintään %.0f mm hetkellä %.2f s, rajattuja luita %d)" % [nimi, lr, virhe[lr][0] * 1000.0, virhe[lr][1], matka[lr][0] * 1000.0, matka[lr][1], rajattu])
		_ok(hyppy[lr][0] < 0.030 and nopein[lr] < 6.0, "%s: käsi%s ei hyppää (askel muuttuu enintään %.0f mm ruudussa hetkellä %.2f s, nopein %.1f m/s)" % [nimi, lr, hyppy[lr][0] * 1000.0, hyppy[lr][1], nopein[lr]])
		_ok(syvin[lr][0] < 0.004, "%s: käsi%s ei mene kamiinaan (syvin %.1f mm hetkellä %.2f s)" % [nimi, lr, syvin[lr][0] * 1000.0, syvin[lr][1]])


func _tyot() -> void:
	await _uusi()
	await _aja("lepo", 0.3, [0.2])
	_g._sel = [0, 1] as Array[int]
	_g._strike()
	await _aja("tikku", 1.7, [0.28, 0.42, 0.72, 0.92, 1.3])
	_ok(_g._phase == "burn", "näkkileipä ja kenkälankki syttyvät (vaihe %s)" % _g._phase)
	Input.action_press("interact")
	await _aja("pilke", 1.6, [0.3, 0.6, 0.84, 1.0], func(t: float) -> void:
		if t > 0.02:
			Input.action_release("interact"))
	_ok(_g._kindle == 1, "yksi pilke pesässä (%d)" % _g._kindle)
	_g._kindle = 3
	await _aja("kiinni", 1.6, [0.15, 0.5, 0.75, 1.5])
	_ok(_g._phase == "tend" and _g._vahti.kansi == 0.0, "kansi kiinni vuoron alkaessa (vaihe %s, kansi %.2f)" % [_g._phase, _g._vahti.kansi])
	_g._temp = 52.0
	_g._add_log(true)
	await _aja("halko", 2.4, [0.3, 0.45, 0.62, 0.75, 0.88, 1.1, 1.4])
	_ok(_g._vahti.kansi == 0.0 and not _g._vahti.toimessa(), "kansi suljettu halon jälkeen (kansi %.2f)" % _g._vahti.kansi)
	var ilma: float = _g._air
	Input.action_press("forward")
	await _aja("venttiili", 1.2, [0.3, 0.6, 1.1], func(t: float) -> void:
		if t > 0.7:
			Input.action_release("forward"))
	_ok(_g._air > ilma + 0.2 and absf(_g._vahti.kiekko - _g._air) < 0.05, "kiekko kääntyi koukulla (ilma %.2f, kiekko %.2f)" % [_g._air, _g._vahti.kiekko])
	# Nopeat painallukset: kaikki puut päätyvät pesään peräkkäin.
	for i in 3:
		_g._add_log(i == 1)
	await _aja("jono", 5.0, [1.0, 2.0])
	_ok(not _g._vahti.toimessa() and _g._vahti.kansi == 0.0, "kolme puuta peräkkäin ja kansi kiinni (kansi %.2f)" % _g._vahti.kansi)


func _lapi() -> void:
	await _uusi()
	_g._hud.visible = false
	await _frames(10)
	var n: int = Asento.solids(_g._vahti.hahmo, _g._stage)
	_ok(n == 0, "vahti ei mene kappaleiden läpi (%d)" % n)
	for i in _g._people.size():
		n = Asento.solids(_g._people[i], _g._stage)
		_ok(n == 0, "nukkuja %d ei mene kappaleiden läpi (%d)" % [i, n])


func _loppu() -> void:
	var tulos := []
	await _uusi()
	_g.finished.connect(func(r: Dictionary) -> void: tulos.append(r))
	Input.action_press("mount")
	await _frames(3)
	Input.action_release("mount")
	_ok(tulos.size() == 1 and tulos[0].quit, "lopetus kesken: quit (%s)" % str(tulos))
	tulos.clear()
	await _uusi()
	_g.finished.connect(func(r: Dictionary) -> void: tulos.append(r))
	_g._phase = "tend"
	_g._lit = true
	_g._fuel = 1.3
	_g._air = 1.0
	_g._temp = 101.0
	for i in 400:
		_g._fuel = 1.3
		_g._tick_tend(0.02)
		if _g._phase == "end":
			break
	await _frames(10)
	await _kuva("palanut")
	Input.action_press("interact")
	await _frames(3)
	Input.action_release("interact")
	_ok(tulos.size() == 1 and tulos[0].burned and not tulos[0].quit and not tulos[0].pass, "teltta paloi: burned (%s)" % str(tulos))


## Suunnat pallolta (Fibonacci), vain y >= alin.
func _suunnat(n: int, alin: float) -> Array[Vector3]:
	var out2: Array[Vector3] = []
	for i in n:
		var y := 1.0 - 2.0 * (i + 0.5) / n
		if y < alin:
			continue
		var a := i * PI * (3.0 - sqrt(5.0))
		out2.append(Vector3(cos(a) * sqrt(1.0 - y * y), y, sin(a) * sqrt(1.0 - y * y)))
	return out2


## Etsii otteelle asennon, joka kelpaa koko liikkeelle. Kohde: [nimi, puoli, ote, [[kohta, etäisyys siitä otteeseen esineen akselia
## pitkin], …], nojaus, haluttu akselin suunta (kohdasta otteeseen), pienin pistetulo siihen, kierto]. Virhe = huonoin kohta.
func _haku() -> void:
	await _uusi()
	var v: Variant = _g._vahti
	_g.set_process(false)
	var h: Variant = v.hahmo
	var kohteet := []
	var kansi := []
	for k: float in [0.0, 0.5, 1.0]:
		_g._hatch.rotation.x = -deg_to_rad(105.0) * k
		kansi.append([v.kahva.call(), v.KOUKKU_L])
	kohteet.append(["kansi", "_l", "koukku", kansi, 0.35, Vector3(-0.92, 0.32, 0.24), 0.82, 0.0])
	kansi.append(kansi[2] + [0.8, 1.0])  # auki, kun oikea käsi vie puuta luukkuun
	var siipi := []
	for k: float in [0.0, 0.5, 1.0]:
		_g._valve.rotation.z = lerpf(0.0, PI / 2.0, k)
		siipi.append([v.siipi.call(), v.KOUKKU_L])
	kohteet.append(["venttiili", "_l", "koukku", siipi, 0.55, Vector3(-0.15, 0.95, 0.2), 0.80, 0.0])
	var ras := Vector3(-0.28, 0.95, 0.76)
	kohteet.append(["rasia", "_l", "rasia", [[ras, 0.0]], 0.2, Vector3(0.1, 0.1, 1.0), 0.7, 0.0])
	kohteet.append(["raapaisu", "_r", "tikku", [[ras + Vector3(-0.010, 0.030, -0.022), 0.045], [ras + Vector3(0.012, 0.032, 0.014), 0.045]], 0.2, Vector3(0.6, 0.6, 0.3), 0.5, 0.0])
	kohteet.append(["halko matkalla", "_r", "halko", [[Vector3(-0.17, 0.78, 0.98), 0.0, 0.0, 0.0], [Vector3(-0.17, 0.78, 0.98), 0.0, 0.7, 0.8]], 0.0, Vector3(0.25, 0.95, 0.2), 0.75, 0.0])
	kohteet.append(["lepo", "_l", "koukku", [[v.KOUKKU_LEPO, 0.0]], 0.0, Vector3(-0.30, 0.40, 0.85), 0.6, 0.0])
	for n: float in [0.4, 0.8, 1.2]:
		kohteet.append(["tikku %.1f" % n, "_r", "tikku", [[v.luukku + Vector3(0.0, 0.09, 0.03), v.TIKKU_OTE], [v.luukku + Vector3(0.0, 0.018, 0.03), v.TIKKU_OTE]], n, Vector3(-0.8, 0.5, -0.1), 0.2, 1.0])
	kohteet.append(["halko luukulla", "_r", "halko", [[v.luukku, 0.315], [v.luukku, 0.115]], 1.0, Vector3(-0.3, 0.85, 0.4), 0.88, 1.0])
	kohteet.append(["halko laatikosta", "_r", "halko", [[v.PUULAATIKKO + Vector3(0, 0.46, 0), 0.0]], 0.0, Vector3(0.45, 0.85, 0.1), 0.75, 0.0])
	for q: Vector3 in [ras, v.luukku, v.siipi.call(), v.PUULAATIKKO + Vector3(0, 0.4, 0)]:
		print("KG RUUTU %s -> %s" % [q.snapped(Vector3.ONE * 0.01), (_g._cam.unproject_position(_g._stage.global_transform * q) / Vector2(get_viewport().get_visible_rect().size)).snapped(Vector2.ONE * 0.01)])
	var vain := _arg("--kohde", "")
	for k: Array in kohteet:
		if vain != "" and not str(k[0]).begins_with(vain):
			continue
		var tulos := []
		for y: Vector3 in _suunnat(int(_arg("--suuntia", "260")), -1.0):
			if y.dot((k[5] as Vector3).normalized()) < float(k[6]):
				continue
			var apu := y.cross(Vector3.RIGHT if absf(y.x) < 0.8 else Vector3.BACK).normalized()
			for a in 12:
				var f: Vector3 = apu.rotated(y, a * TAU / 12.0)
				for etu: float in ([1.0, -1.0] if _arg("--peukalo", "") == "" else [float(_arg("--peukalo", ""))]):  # peukalo akselin ylä- tai alapäähän päin
					var e := 0.0
					var r := 0.0
					var paikat := []
					for c: Array in k[3]:
						for m in 2:  # nojaus ja olkapää asettuvat ennen mittausta
							v.asetu(c[2] if c.size() > 2 else k[4], c[3] if c.size() > 2 else k[7])
							var kt: Transform3D = v._kasi(k[1], k[2], (c[0] as Vector3) + y * float(c[1]), y * etu, f)
							h.set_ik("arm" + k[1], "upperarm" + k[1], "lowerarm" + k[1], "hand" + k[1], kt.origin, v._kyynar(k[1]))
							h.set_ik_orient("arm" + k[1], kt.basis, 1.0)
							v._k[k[1]] = kt
							h.refresh_pose()
						e = maxf(e, v.virhe(k[1]))
						if e > 0.08:
							break
						var i: int = h.skeleton.find_bone("hand" + k[1])
						var q: Quaternion = (h.global_basis.inverse() * h.skeleton.global_basis * h.skeleton.get_bone_global_pose(i).basis).orthonormalized().get_rotation_quaternion()
						r = maxf(r, rad_to_deg(q.angle_to((v._k[k[1]] as Transform3D).basis.get_rotation_quaternion())))
						paikat.append("%s/%s" % [(h.transform * h.bone_position("hand" + k[1])).snapped(Vector3.ONE * 0.01), (h.transform * h.bone_position("lowerarm" + k[1])).snapped(Vector3.ONE * 0.01)])
					if e <= 0.012 and (_kamiinassa(k[1]) > 0.0 or _reisi(k[1]) < 0.0):
						continue
					if e <= 0.08:
						var ra: Vector3 = h.bone_position("hand" + k[1])
						var taive := rad_to_deg((ra - (h.bone_position("lowerarm" + k[1]) as Vector3)).angle_to((h.bone_position("middle_01" + k[1]) as Vector3) - ra))
						var peitto := 99.0  # tikun pään etäisyys lähimpään sen edessä olevaan käden pisteeseen ruudulla (px)
						if k[2] == "tikku":
							var paa: Vector3 = _g._stage.global_transform * ((k[3][-1][0] as Vector3) + Vector3(0, 0.025, 0))
							var pr: Vector2 = _g._cam.unproject_position(paa)
							for q2: Vector3 in Pose.limb_points(h, _g._stage, ["hand_r", "index_01_r", "index_02_r", "index_03_r", "thumb_01_r", "thumb_02_r", "thumb_03_r", "middle_01_r", "middle_02_r"]):
								peitto = minf(peitto, _g._cam.unproject_position(_g._stage.global_transform * q2).distance_to(pr))
						paikat.append("taive %.0f peitto %.0f" % [taive, peitto])
						tulos.append([e * 1000.0 + r + taive * 0.2 - minf(peitto, 40.0), e * 1000.0, r, y, f, etu, paikat])
		tulos.sort_custom(func(x: Array, z: Array) -> bool: return x[0] < z[0])
		print("KG HAKU %s: %d asentoa" % [k[0], tulos.size()])
		for i in mini(tulos.size(), int(_arg("--rivit", "12"))):
			var x: Array = tulos[i]
			print("KG   %s %02d: virhe %.0f mm, kierto %.0f, ylos %s, eteen %s, peukalo %+d, käsi/kyynär %s" % [k[0], i, x[1], x[2], (x[3] as Vector3).snapped(Vector3.ONE * 0.01), (x[4] as Vector3).snapped(Vector3.ONE * 0.01), int(x[5]), " ".join(x[6])])
		await get_tree().process_frame


## Luukkuasennot, joihin halko nousee "matkalla"-asennosta ilman, että nivelrajat heittävät kättä sivuun.
func _reitti() -> void:
	await _uusi()
	var v: Variant = _g._vahti
	_g.set_process(false)
	var h: Variant = v.hahmo
	var matka: Transform3D = v._asento("_r", "halko", "matkalla", Vector3(-0.17, 0.78, 0.98), 0.0)
	var tulos := []
	for y: Vector3 in _suunnat(int(_arg("--suuntia", "260")), 0.5):
		if y.dot(Vector3(-0.1, 0.9, 0.35).normalized()) < 0.80:
			continue
		var apu := y.cross(Vector3.RIGHT if absf(y.x) < 0.8 else Vector3.BACK).normalized()
		for a in 16:
			var f: Vector3 = apu.rotated(y, a * TAU / 16.0)
			var yla: Transform3D = v._kasi("_r", "halko", v.luukku + y * 0.315, y, f)
			var ala: Transform3D = v._kasi("_r", "halko", v.luukku + y * 0.115, y, f)
			var e := 0.0
			var hyppy := 0.0
			var ed := Vector3.ZERO
			for i in 17:
				var u := i / 12.0
				var k: Transform3D = v._vali(matka, yla, u) if i <= 12 else v._vali(yla, ala, (i - 12) / 4.0)
				for m in 2 if i > 0 else 4:
					v.asetu(clampf(0.3 + u, 0.0, 1.0), clampf(0.3 + u, 0.0, 1.0))
					h.set_ik("arm_r", "upperarm_r", "lowerarm_r", "hand_r", k.origin, v._kyynar("_r"))
					h.set_ik_orient("arm_r", k.basis, 1.0)
					h.refresh_pose()
				var p: Vector3 = h.bone_position("hand_r")
				e = maxf(e, p.distance_to(k.origin))
				if i > 0:
					hyppy = maxf(hyppy, p.distance_to(ed))
				ed = p
				if e > 0.06:
					break
			if e <= 0.06:
				var ra: Vector3 = h.bone_position("hand_r")
				var taive := rad_to_deg((ra - (h.bone_position("lowerarm_r") as Vector3)).angle_to((h.bone_position("middle_01_r") as Vector3) - ra))
				tulos.append([e * 1000.0 + hyppy * 200.0 + taive * 0.3, e * 1000.0, hyppy * 1000.0, taive, y, f, _kamiinassa("_r") * 1000.0])
	tulos.sort_custom(func(x: Array, z: Array) -> bool: return x[0] < z[0])
	print("KG HAKU reitti: %d asentoa" % tulos.size())
	for i in mini(tulos.size(), 16):
		var x: Array = tulos[i]
		print("KG   reitti %02d: virhe %.0f mm, askel %.0f mm, taive %.0f, ylos %s, eteen %s, kamiinassa %.0f" % [i, x[1], x[2], x[3], (x[4] as Vector3).snapped(Vector3.ONE * 0.01), (x[5] as Vector3).snapped(Vector3.ONE * 0.01), x[6]])


## Koukkukäden reitti levosta venttiilille: välipisteen paikka, ranteen kulma ja kyynärpäiden korkeus.
func _polvi() -> void:
	await _uusi()
	var v: Variant = _g._vahti
	_g.set_process(false)
	var h: Variant = v.hahmo
	var lepaa: Transform3D = v._asento("_l", "koukku", "koukku lepää", v.KOUKKU_LEPO, 0.0)
	var alku := [lepaa, v._ratkaise("_l", lepaa, 0.0, 0.0), false]
	var perilla: Transform3D = v._asento("_l", "koukku", "venttiili", v.siipi.call(), v.KOUKKU_L)
	var inv: Transform3D = h.transform.affine_inverse()
	var a0: Vector3 = h.transform * (alku[0] as Transform3D).origin
	var b0: Vector3 = h.transform * perilla.origin
	var tulos := []
	for up: float in [0.0, 0.5, 1.0]:
		var loppu := [perilla, v._ratkaise("_l", perilla, 0.55, 0.0, up), true]
		for m: float in [0.35, 0.5, 0.65]:
			for y: float in [0.70, 0.76, 0.82, 0.88]:
				for sl: float in [0.2, 0.5, 0.8]:
					for uv: float in [0.0, 0.5, 1.0]:
						var k: Transform3D = v._vali(alku[0], perilla, sl)
						var p := a0.lerp(b0, m)
						k.origin = inv * Vector3(p.x, y, p.z)
						var via := [k, v._ratkaise("_l", k, 0.3, 0.0, uv), false]
						var rata := [[0.0, alku, ""], [0.5, via, "kautta"], [1.0, loppu, ""]]
						var lapi := 0
						var askel := 0.0
						var e := 0.0
						var ed := Vector3.ZERO
						h.set_meta("lapimeno_muisti", {})
						for i in 15:
							var u := i / 14.0
							v.asetu(0.55 * smoothstep(0.0, 0.7, u), 0.0)
							h.refresh_pose()
							v._vie("_l", v._rata(rata, u))
							h.refresh_pose()
							var q: Vector3 = h.bone_position("hand_l")
							lapi += h.lapimeno_korjaukset
							e = maxf(e, v.virhe("_l"))
							if i > 0:
								askel = maxf(askel, q.distance_to(ed))
							ed = q
						tulos.append([lapi * 0.05 + e + askel, lapi, e * 1000.0, askel * 1000.0, up, m, y, sl, uv, h.transform * k.origin])
	tulos.sort_custom(func(x: Array, z: Array) -> bool: return x[0] < z[0])
	print("KG HAKU polvi: %d reittiä" % tulos.size())
	for i in 12:
		var x: Array = tulos[i]
		print("KG   polvi %02d: läpimenoja %d, virhe %.0f mm, askel %.0f mm, perillä ulos %.1f, matka %.2f, y %.2f, kulma %.1f, ulos %.1f, paikka %s" % [i, x[1], x[2], x[3], x[4], x[5], x[6], x[7], x[8], (x[9] as Vector3).snapped(Vector3.ONE * 0.01)])


var _painettu := {}  # toiminto -> hetki, jolloin se vapautetaan
var _aika := 0.0


func _paina(toiminto: String, kesto := 0.09) -> void:
	if not _painettu.has(toiminto):
		Input.action_press(toiminto)
	_painettu[toiminto] = _aika + kesto


## Koko vuoro näppäimillä ihmisen viiveillä: katsoo mittaria välein ja painaa sen mukaan. Kertoo tuloksen joka tavalla.
func _vuoro(tapa: String) -> void:
	await _uusi()
	_g.auto_rumors = true
	var tulos := {}
	_g.finished.connect(func(r: Dictionary) -> void: tulos["r"] = r)
	var vali: float = {"huolellinen": 0.6, "torkku": 14.0, "hosuja": 0.35}[tapa]
	var seuraava := 1.0
	var puita := 0
	var vaiheet := {}
	var huippu := 0.0
	var ruutuja := 0
	while not tulos.has("r") and ruutuja < 20000:
		await get_tree().process_frame
		ruutuja += 1
		_aika += get_process_delta_time()
		for t: String in _painettu.keys():
			if _aika >= float(_painettu[t]):
				Input.action_release(t)
				_painettu.erase(t)
		if tulos.has("r") or not is_instance_valid(_g):
			break
		huippu = maxf(huippu, _g._temp)
		vaiheet[_g._phase] = true
		if _aika < seuraava:
			continue
		seuraava = _aika + (vali if _g._phase == "tend" else 0.6)
		match String(_g._phase):
			"pick":  # näkkileipä ja kenkälankki, sitten tikku
				var tarvitaan := 0 if not (0 in _g._sel) else (1 if not (1 in _g._sel) else -1)
				if tarvitaan < 0 or int(_g._stock[tarvitaan]) == 0:
					_paina("jump")
				elif _g._cursor != tarvitaan:
					_paina("right" if _g._cursor < tarvitaan else "left")
				else:
					_paina("interact")
			"burn":
				_paina("interact")
			"tend":
				var puuta: float = _g._fuel
				var lampo: float = _g._temp
				if tapa == "hosuja":
					_paina("interact")
					_paina("forward", 0.3)
				elif lampo < 48.0 and puuta < 0.55 or puuta < 0.25:
					_paina("interact" if lampo < 60.0 else "jump")
					puita += 1
				elif lampo > 70.0:
					_paina("back", 0.4)
				elif lampo < 45.0 and _g._air < 0.6:
					_paina("forward", 0.4)
			"end":
				await _kuva("vuoro_" + tapa)
				_paina("interact")
	for t: String in _painettu:
		Input.action_release(t)
	var r: Dictionary = tulos.get("r", {})
	print("KG VUORO %s: %s, pisteet %.0f, hyvässä lämmössä %.0f %%, sammui %d, huippu %.0f°, puita %d, kesto %.0f s" % [tapa, r.get("grade", "ei loppunut"), float(r.get("score", 0.0)),
		float(r.get("good", 0.0)) * 100.0, int(r.get("outs", 0)), huippu, puita, _aika])
	_ok(vaiheet.has("burn") and vaiheet.has("tend"), "%s: sytytys onnistui näppäimillä" % tapa)
	if tapa == "huolellinen":
		_ok(r.get("pass", false), "huolellinen läpäisee vuoron")
	elif tapa == "hosuja":
		_ok(not r.get("pass", false), "hosuja ei läpäise vuoroa")


## Punainen varoitus ja nukkujan kupla yhtä aikaa eri ruutukooilla.
func _ruudut() -> void:
	for koko: Vector2i in [Vector2i(1280, 720), Vector2i(1024, 768), Vector2i(1560, 720), Vector2i(1920, 1080)]:
		get_window().size = koko
		await _uusi()
		_g._phase = "tend"
		_g._lit = true
		for i in _g._heads.size():
			_g._fuel = 1.1
			_g._temp = 101.0
			_g._burn_t = 1.2
			_g._say("Kamina syttyi! Nyt pidetään kipinää: halko [E], pilke [Välilyönti], venttiili [W]/[S]." if i != 3 else "", 9.0)
			_g._bubble_say(i, "Täällä on kuuma kuin saunassa!", 30.0)
			if i in [0, 1, 2, 3]:
				await _kuva("ruutu_%dx%d_%d" % [koko.x, koko.y, i])
		_g.queue_free()
