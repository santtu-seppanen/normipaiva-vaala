extends RefCounted
## VHS-C-videokamera (90-luvun alun käsikamera): pyöreäkulmainen musta runko, objektiivi rungon oikeassa etureunassa, päällä
## etsinputki kumisuppiloineen, vasemmalla kyljellä säätölevy ja valintakiekko, oikealla käsihihna, takana akku. Esikuva: Victor
## GR-AX155 (Commonsin kuva, vain muodon malliksi; pelissä ei ole merkkiä). Origo rungon keskellä, objektiivi -Z, +X = kuvaajan oikea.
## Käyttäjät: temppujen kuvaajat (rikos/temput.gd) ja mopon tankokamera (mopo.gd).

const B := preload("res://scripts/build.gd")
const Muoto := preload("res://scripts/muoto.gd")
const Lukko := preload("res://scripts/lukko.gd")
const Ote := preload("res://scripts/ote.gd")
const Pose := preload("res://scripts/pose.gd")

const PITUUS := 0.19
const LEV := 0.047  # rungon puolileveys
const KORK := 0.052  # rungon puolikorkeus
const LINSSI := Vector3(0.012, 0.012, -0.135)  # objektiivin etulasi
const ETSIN := Vector3(-0.012, 0.074, 0.122)  # etsimen kumisuppilon pää (kuvaajan silmä)
const OTE_R := 0.0495  # oteympyrä rungon poikkileikkauksen ympäri: kämmen kyljellä, sormet yli päällisen

const HIHNA_Y := -0.012  # käsihihnan korkeus rungon kyljellä
const HIHNA_KATO := 0.0135  # hihnan puolileveys
const HIHNA_Z := Vector2(-0.072, 0.08)  # hihnan lenkit edessä ja takana
const PAINUMA := 0.006  # m, kuinka syvälle käsi saa painua runkoon (testit)
const LOYSA := 0.0053  # m, tätä syvemmälle painunut sormi avataan (_loysaa)
const PEUKALO_SYVYYS := 0.002  # m, kuinka paljon peukalo saa painua runkoon

static var _malli := {}


## Kamera solmuna. Punainen merkkivalo on lapsi "Rec" (rec()).
static func tee(isa: Node3D, hihna := true) -> Node3D:
	var n := Node3D.new()
	n.name = "Videokamera"
	isa.add_child(n)
	if not Lukko.on(_malli, "runko"):
		Lukko.aseta(_malli, "runko", _verkko())
	var mi := MeshInstance3D.new()
	mi.mesh = Lukko.hae(_malli, "runko")
	n.add_child(mi)
	if hihna:
		var hi := MeshInstance3D.new()
		hi.name = "Hihna"
		var ulos := _verho([Vector3(0.078, 0, -0.03), Vector3(0.085, 0, 0.0), Vector3(0.08, 0, 0.035)])
		hi.mesh = _hihna(ulos, ulos)
		n.add_child(hi)
	var valo := B.mesh(n, B.sphere(0.0035, 8), Vector3(-0.026, 0.028, -0.0965), Color(0.3, 0.05, 0.05))
	valo.name = "Rec"
	return n


## Merkkivalo päälle tai pois.
static func rec(kamera: Node3D, on: bool) -> void:
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(1, 0.1, 0.1) if on else Color(0.3, 0.05, 0.05)
	if on:
		m.emission_enabled = true
		m.emission = Color(1, 0.1, 0.1)
		m.emission_energy_multiplier = 3.0
	(kamera.get_node("Rec") as MeshInstance3D).material_override = m


static func _mat(c: Color, karheus: float, metalli := 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = karheus
	m.metallic = metalli
	return m


static func _verkko() -> ArrayMesh:
	var musta := _mat(Color(0.035, 0.035, 0.04), 0.42)
	var matta := _mat(Color(0.05, 0.05, 0.055), 0.8)
	var harmaa := _mat(Color(0.13, 0.13, 0.14), 0.55)
	var kumi := _mat(Color(0.025, 0.025, 0.027), 0.95)
	var kulta := _mat(Color(0.62, 0.55, 0.36), 0.45, 0.3)
	var vaalea := _mat(Color(0.55, 0.56, 0.55), 0.6)
	var lasi := _mat(Color(0.05, 0.07, 0.14), 0.05, 0.5)
	var puna := _mat(Color(0.6, 0.05, 0.04), 0.5)
	var m := Muoto.new()
	# Runko: poikkileikkaus lähes pyöreä oikealta (käsi), kulmat pyöristyvät molemmissa päissä.
	var osat := []
	for q: Array in [[0.095, 0.80], [0.0935, 0.88], [0.089, 0.945], [0.08, 0.985], [0.06, 1.0], [0.0, 1.0], [-0.05, 0.99], [-0.072, 0.965], [-0.086, 0.92], [-0.093, 0.86], [-0.095, 0.79]]:
		var k: float = q[1]
		osat.append(Muoto.soikio(Vector3(0, -0.004 * (1.0 - k) * 10.0, q[0]), Vector3(LEV * k, 0, 0), Vector3(0, KORK * k, 0), 36, 2.9))
	m.loft(osat, musta)
	# Sauma rungon ympäri (kasettiluukun raja) ja akku takana.
	m.loft([Muoto.soikio(Vector3(0, 0, 0.0305), Vector3(LEV + 0.0003, 0, 0), Vector3(0, KORK + 0.0003, 0), 36, 2.9), Muoto.soikio(Vector3(0, 0, 0.0295), Vector3(LEV + 0.0003, 0, 0), Vector3(0, KORK + 0.0003, 0), 36, 2.9)], kumi, false)
	m.loft([Muoto.soikio(Vector3(0, -0.008, 0.092), Vector3(0.031, 0, 0), Vector3(0, 0.029, 0), 24, 5.0), Muoto.soikio(Vector3(0, -0.008, 0.112), Vector3(0.031, 0, 0), Vector3(0, 0.029, 0), 24, 5.0),
		Muoto.soikio(Vector3(0, -0.008, 0.115), Vector3(0.028, 0, 0), Vector3(0, 0.026, 0), 24, 5.0)], harmaa)
	# Objektiivi: kaulus, uritettu tarkennusrengas, valkoinen tekstirengas ja syvällä oleva lasi.
	var lx := LINSSI.x
	var ly := LINSSI.y
	var eteen := Vector3(0, 0, -1)
	m.sorvi(Vector3(lx, ly, -0.07), eteen, [Vector2(0.036, 0.0), Vector2(0.036, 0.03), Vector2(0.0335, 0.035), Vector2(0.0315, 0.036)], musta, 32)
	for i in 5:
		m.sorvi(Vector3(lx, ly, -0.106 - i * 0.004), eteen, [Vector2(0.0305, 0.0), Vector2(0.0318, 0.0008), Vector2(0.0318, 0.0032), Vector2(0.0305, 0.004)], kumi, 32)
	m.sorvi(Vector3(lx, ly, -0.126), eteen, [Vector2(0.0305, 0.0), Vector2(0.0325, 0.001), Vector2(0.0325, 0.0085), Vector2(0.031, 0.01), Vector2(0.0285, 0.01), Vector2(0.0275, 0.008), Vector2(0.0255, 0.002)], musta, 32)
	m.sorvi(Vector3(lx, ly, -0.1295), eteen, [Vector2(0.0256, 0.0), Vector2(0.0246, 0.0004)], vaalea, 32)
	m.sorvi(Vector3(lx, ly, -0.1295), eteen, [Vector2(0.0246, 0.0004), Vector2(0.018, -0.004), Vector2(0.0175, -0.004)], matta, 32)
	m.sorvi(Vector3(lx, ly, -0.1255), eteen, [Vector2(0.0176, -0.001), Vector2(0.015, 0.0012), Vector2(0.01, 0.0026), Vector2(0.005, 0.0033), Vector2(0.0, 0.0035)], lasi, 28)
	# Mikrofoni objektiivin alla vasemmalla: rei'itetty ritilä.
	for i in 4:
		m.loft([Muoto.soikio(Vector3(-0.024, -0.021 - i * 0.0045, -0.0935), Vector3(0.012, 0, 0), Vector3(0, 0.0012, 0), 10, 4.0), Muoto.soikio(Vector3(-0.024, -0.021 - i * 0.0045, -0.0962), Vector3(0.012, 0, 0), Vector3(0, 0.0012, 0), 10, 4.0)], harmaa)
	# Etsin: jalusta päällä, putki taakse ja levenevä kumisuppilo.
	var ey := ETSIN.y
	m.loft([Muoto.soikio(Vector3(ETSIN.x, KORK - 0.006, 0.0), Vector3(0.017, 0, 0), Vector3(0, 0, 0.05), 24, 4.0), Muoto.soikio(Vector3(ETSIN.x, KORK + 0.006, 0.0), Vector3(0.0155, 0, 0), Vector3(0, 0, 0.047), 24, 4.0),
		Muoto.soikio(Vector3(ETSIN.x, ey - 0.006, 0.0), Vector3(0.012, 0, 0), Vector3(0, 0, 0.043), 24, 4.0)], musta)
	m.sorvi(Vector3(ETSIN.x, ey, -0.052), Vector3(0, 0, 1), [Vector2(0.0, 0.0), Vector2(0.0105, 0.0005), Vector2(0.0135, 0.004), Vector2(0.0145, 0.012), Vector2(0.0145, 0.095), Vector2(0.0135, 0.097)], musta, 24)
	for i in 3:
		m.sorvi(Vector3(ETSIN.x, ey, 0.045 + i * 0.006), Vector3(0, 0, 1), [Vector2(0.0135, 0.0), Vector2(0.0155, 0.0008), Vector2(0.0155, 0.0045), Vector2(0.0135, 0.006)], kumi, 24)
	m.sorvi(Vector3(ETSIN.x, ey, 0.063), Vector3(0, 0, 1), [Vector2(0.0135, 0.0), Vector2(0.0145, 0.01), Vector2(0.0165, 0.032), Vector2(0.021, 0.052), Vector2(0.0232, 0.058), Vector2(0.0222, 0.059), Vector2(0.0195, 0.052), Vector2(0.012, 0.03)], kumi, 24)
	m.sorvi(Vector3(ETSIN.x, ey, 0.094), Vector3(0, 0, 1), [Vector2(0.013, 0.0), Vector2(0.0, 0.002)], lasi, 20)
	# Vasen kylki: säätölevy kahdella näppäimellä ja vaalealla tekstikentällä, valintakiekko, kultainen merkki.
	var kylki := func(z: float, y: float, lz: float, ly2: float, irti: float, mat: Material, eks := 4.0) -> void:
		var x := -LEV * pow(maxf(1.0 - pow(absf(y) / KORK, 2.9), 0.0), 1.0 / 2.9)
		m.loft([Muoto.soikio(Vector3(x + 0.004, y, z), Vector3(0, 0, lz), Vector3(0, ly2, 0), 20, eks), Muoto.soikio(Vector3(x - irti, y, z), Vector3(0, 0, lz), Vector3(0, ly2, 0), 20, eks),
			Muoto.soikio(Vector3(x - irti - 0.0006, y, z), Vector3(0, 0, lz - 0.001), Vector3(0, ly2 - 0.001, 0), 20, eks)], mat)
	kylki.call(-0.01, 0.0, 0.042, 0.021, 0.0009, matta)
	kylki.call(-0.036, 0.008, 0.007, 0.0065, 0.003, harmaa)
	kylki.call(-0.036, -0.0085, 0.007, 0.0065, 0.003, harmaa)
	kylki.call(-0.012, 0.0, 0.0125, 0.0145, 0.0018, vaalea, 5.0)
	for i in 4:
		kylki.call(-0.012, 0.0095 - i * 0.0062, 0.0105, 0.0006, 0.0024, matta, 8.0)
	kylki.call(0.0185, 0.0, 0.0125, 0.0125, 0.006, matta, 2.0)
	kylki.call(0.0185, 0.0, 0.008, 0.008, 0.0068, harmaa, 2.0)
	kylki.call(0.058, 0.03, 0.02, 0.0026, 0.0005, kulta, 6.0)
	kylki.call(-0.058, -0.034, 0.014, 0.0022, 0.0005, kulta, 6.0)
	# Tallennusnappi takana peukalon kohdalla ja zoomin keinu päällä etusormelle.
	m.sorvi(Vector3(0.03, 0.022, 0.088), Vector3(0, 0, 1), [Vector2(0.0075, 0.0), Vector2(0.0075, 0.0065), Vector2(0.006, 0.0078), Vector2(0.0, 0.008)], puna, 18)
	m.loft([Muoto.soikio(Vector3(0.024, KORK - 0.012, -0.05), Vector3(0.007, 0, 0), Vector3(0, 0, 0.014), 16, 3.0), Muoto.soikio(Vector3(0.024, KORK - 0.001, -0.05), Vector3(0.006, 0, 0), Vector3(0, 0, 0.013), 16, 3.0)], harmaa)
	return m.verkko()


## Käsihihna oikealla: kudottu nauha edestä taakse kämmenselän yli, päät metallilenkeissä. ulos = nauhan etäisyys rungon
## keskeltä (m) tasavälein lenkkien välissä.
static func _hihna(ala: Array, yla: Array) -> ArrayMesh:
	var m := Muoto.new()
	# Renkaat tasavälein ja molempien reunojen kulmissa: harvempi jako oikaisisi kulman käden läpi.
	var zt := []
	for i in 25:
		zt.append(lerpf(HIHNA_Z.x, HIHNA_Z.y, i / 24.0))
	for p: Vector2 in ala + yla:
		zt.append(p.x)
	zt.sort()
	var reitti := []
	for z: float in zt:
		if reitti.is_empty() or z - reitti[-1].z > 0.0002:
			reitti.append(Vector3((_reunalla(ala, z) + _reunalla(yla, z)) / 2.0, HIHNA_Y, z))
	var renkaat := []
	for i in reitti.size():
		var c: Vector3 = reitti[i]
		var tan: Vector3 = (reitti[mini(i + 1, reitti.size() - 1)] - reitti[maxi(i - 1, 0)]).normalized()
		renkaat.append(Muoto.soikio(c, tan.cross(Vector3.UP).normalized() * 0.0013,
			Vector3((_reunalla(yla, c.z) - _reunalla(ala, c.z)) / 2.0, HIHNA_KATO, 0), 14, 6.0))
	m.loft(renkaat, _mat(Color(0.045, 0.045, 0.05), 0.9))
	for z: float in [HIHNA_Z.x, HIHNA_Z.y]:
		m.putki([Vector3(0.043, -0.027, z), Vector3(0.049, -0.027, z), Vector3(0.049, 0.003, z), Vector3(0.043, 0.003, z)], 0.0016, _mat(Color(0.55, 0.56, 0.55), 0.6), 6, 1)
	return m.verkko()


# --- Kädessä ---------------------------------------------------------------------------------------------------------

## Kamera kuvaajan silmille molemmin käsin: oikea kämmen rungon kyljellä hihnan alla ja sormet yli päällisen, peukalo takana
## tallennusnapilla; vasen kannattaa runkoa alhaalta. Kutsutaan joka ruutu (asento), koska kuvaaja kääntyy ja hengittää.
static func anna(ch: Node3D) -> Node3D:
	if ch.has_meta("videokamera"):
		return ch.get_meta("videokamera")
	var cam := tee(ch)
	rec(cam, true)
	ch.set_meta("videokamera", cam)
	asento(ch)
	return cam


static func asento(ch: Node3D) -> void:
	var cam: Node3D = ch.get_meta("videokamera", null)
	if cam == null or ch.get("skeleton") == null:
		return
	cam.position = silma(ch) + Vector3(0, 0, -0.012) - ETSIN
	cam.rotation = Vector3.ZERO
	var c: Vector3 = cam.position
	for lr: String in ["_r", "_l"]:
		var g := kohta(ch, lr)
		var olka: Vector3 = ch.bone_position("upperarm" + lr)
		var sd := 1.0 if lr == "_r" else -1.0
		Ote.tartu(ch, lr, OTE_R, c + g.p, Vector3(0, 0, 1), g.sisaan, g.sormet, olka + Vector3(sd * 0.22, -0.5, -0.05), g.opts)
	if not ch.has_meta("kamerakasi"):
		_sovita_oikea(ch, cam)
		var v: Dictionary = ch.get_meta("tanko_ote_l_%d" % roundi(OTE_R * 10000.0), {})
		if not v.is_empty() and DisplayServer.get_name() != "headless":
			_loysaa(ch, cam, "_l", v)


## Oikean käden viimeistely kerran hahmoa kohden: peukalo ei kierrä runkoa vaan lepää takana kyljellä nappia kohti, ja hihna
## menee mitatun kämmenselän yli.
static func _sovita_oikea(ch: Node3D, cam: Node3D) -> void:
	ch.set_meta("kamerakasi", true)
	var g: Dictionary = ch.get_meta("tanko_ote_r_%d" % roundi(OTE_R * 10000.0), {})
	if g.is_empty() or DisplayServer.get_name() == "headless":
		return
	var sk: Skeleton3D = ch.skeleton
	var b1 := sk.find_bone("thumb_01_r")
	var peukalo := ["thumb_01_r", "thumb_02_r", "thumb_03_r"]
	var inv := cam.transform.affine_inverse()
	if b1 >= 0:
		# Lepoasennosta (suora peukalo) poispäin kämmenen puolelta, kunnes iho ei ole rungon sisällä.
		var fr: Dictionary = Ote.hand_frame(sk, "_r")
		var suunta: Vector3 = (sk.get_bone_rest(b1).basis * (sk.get_bone_rest(sk.find_bone("thumb_02_r")).origin)).normalized()
		var akseli := suunta.cross(-(fr.n as Vector3)).normalized()
		for k in 10:
			var rots: Dictionary = Ote.osittain(ch, g.rots, 1.0, 0.0)
			rots[b1] = Quaternion(akseli, deg_to_rad(-16.0 + 6.0 * k)) * (rots[b1] as Quaternion)
			ch.set_grip("_r", rots)
			ch.refresh_pose()
			var syvin := 0.0
			for p in Pose.limb_points(ch, ch, peukalo):
				syvin = maxf(syvin, syvyys(inv * p))
			if syvin <= PEUKALO_SYVYYS or k == 9:
				g.rots = rots  # tartu asettaa saman, jos ote on välillä irti
				break
	_loysaa(ch, cam, "_r", g)
	var hi := cam.get_node_or_null("Hihna") as MeshInstance3D
	if hi == null:
		return
	var iho := []
	for q in Pose.limb_points(ch, ch, _kaden_osat(sk)):
		var p := inv * q
		if absf(p.y - HIHNA_Y) < HIHNA_KATO + 0.007:
			iho.append(p)
	# Kireä hihna kulkee käden kuperaa ulkoreunaa pitkin lenkistä lenkkiin; ala- ja yläreuna erikseen, koska rystysten puoli
	# on ulompana kuin ranteen puoli.
	var ala := _verho(iho.filter(func(p: Vector3) -> bool: return p.y < HIHNA_Y + 0.004))
	var yla := _verho(iho.filter(func(p: Vector3) -> bool: return p.y > HIHNA_Y - 0.004))
	cam.set_meta("hihna", [ala, yla])
	hi.mesh = _hihna(ala, yla)


## Otteen sovitus (Ote.fit) voi loppua kesken heilahduksen, jolloin yksi sormi jää 7 mm rungon sisään: sormi kerrallaan
## lepoasentoa kohti (auki), kunnes iho painuu enintään LOYSA. Käsi "_l" samalla tavalla.
static func _loysaa(ch: Node3D, cam: Node3D, lr: String, g: Dictionary) -> void:
	var sk: Skeleton3D = ch.skeleton
	var inv := cam.transform.affine_inverse()
	var rots: Dictionary = (g.rots as Dictionary).duplicate()
	for sormi: String in ["index", "middle", "ring", "pinky"]:
		var luut := []
		for k in ["01", "02", "03"]:
			luut.append("%s_%s%s" % [sormi, k, lr])
		for k in 8:
			var syvin := 0.0
			for q in Pose.limb_points(ch, ch, luut):
				syvin = maxf(syvin, syvyys(inv * q))
			if syvin <= LOYSA:
				break
			for nimi: String in luut:
				var b := sk.find_bone(nimi)
				if rots.has(b):
					rots[b] = (rots[b] as Quaternion).slerp(sk.get_bone_rest(b).basis.get_rotation_quaternion(), 0.04)
			ch.set_grip(lr, rots)
			ch.refresh_pose()
	g.rots = rots


static func _reunalla(ketju: Array, z: float) -> float:
	for i in range(1, ketju.size()):
		if z <= ketju[i].x or i == ketju.size() - 1:
			return remap(z, ketju[i - 1].x, ketju[i].x, ketju[i - 1].y, ketju[i].y)
	return 0.0


## Hihnan reuna lenkistä lenkkiin (z, etäisyys x): pisteiden kupera verho lenkkien kautta, 3 mm ihon päällä.
static func _verho(iho: Array) -> Array:
	var pts: Array = [Vector2(HIHNA_Z.x, 0.0445), Vector2(HIHNA_Z.y, 0.0445)]
	for p: Vector3 in iho:
		if p.z > HIHNA_Z.x + 0.002 and p.z < HIHNA_Z.y - 0.002:
			pts.append(Vector2(p.z, p.x + 0.003))
	pts.sort()
	var ketju: Array = []
	for p: Vector2 in pts:
		while ketju.size() > 1 and (ketju[-1] - ketju[-2]).cross(p - ketju[-2]) >= 0.0:
			ketju.pop_back()
		ketju.append(p)
	return ketju


## Paljonko käden iho tulee hihnan ulkopinnasta läpi (m, <= 0 = ei läpi) nykyisessä asennossa (testit).
static func hihnan_lapi(ch: Node3D) -> float:
	var cam: Node3D = ch.get_meta("videokamera", null)
	if cam == null or not cam.has_meta("hihna"):
		return INF
	var r: Array = cam.get_meta("hihna")
	var inv := cam.transform.affine_inverse()
	var pahin := -INF
	for q in Pose.limb_points(ch, ch, _kaden_osat(ch.skeleton)):
		var p := inv * q
		if absf(p.y - HIHNA_Y) < HIHNA_KATO and p.z > HIHNA_Z.x + 0.002 and p.z < HIHNA_Z.y - 0.002:
			var x := lerpf(_reunalla(r[0], p.z), _reunalla(r[1], p.z), (p.y - HIHNA_Y) / (2.0 * HIHNA_KATO) + 0.5)
			pahin = maxf(pahin, p.x - x - 0.0013)
	return pahin


static func _kaden_osat(sk: Skeleton3D) -> Array:
	var osat := ["hand_r"]
	for i in sk.get_bone_count():
		var nimi := sk.get_bone_name(i)
		for s: String in ["thumb", "index", "middle", "ring", "pinky"]:
			if nimi.begins_with(s) and nimi.ends_with("_r"):
				osat.append(nimi)
	return osat


## Otteen kohta kameran avaruudessa: piste akselilla, kämmenen painosuunta ja sormien suunta.
static func kohta(_ch: Node3D, lr: String) -> Dictionary:
	if lr == "_r":
		# Kämmen vinossa toisin päin kuin tangossa (oblique < 0, sormet yläviistoon eteen): vinoudella 0,12 ranne taipui 13° yli
		# rajansa sivulle, ja käsi kiertyi kameraa vasten hengityksen tahdissa.
		return {"p": Vector3(0.0, 0.0, 0.012), "sisaan": Vector3(-1.0, 0.12, 0.0), "sormet": Vector3(0.0, 1.0, -0.3), "opts": {"oblique": -0.2, "sivuava": true}}
	return {"p": Vector3(0.0, 0.0, -0.03), "sisaan": Vector3(0.45, 1.0, 0.0), "sormet": Vector3(0.8, 0.0, -0.8), "opts": {"oblique": 0.6, "sivuava": true}}


## Ranteen etäisyys otteen tavoitteesta (m): yltääkö käsi kameraan (testit).
static func ranteen_ero(ch: Node3D, lr: String) -> float:
	var g: Dictionary = ch.get_meta("tanko_ote%s_%d" % [lr, roundi(OTE_R * 10000.0)], {})
	var cam: Node3D = ch.get_meta("videokamera", null)
	if g.is_empty() or cam == null:
		return INF
	var k := kohta(ch, lr)
	return Ote.kasi(g, cam.position + k.p, Vector3(0, 0, 1), k.sisaan, k.sormet).origin.distance_to(ch.bone_position("hand" + lr))


## Kuinka syvällä rungon sisällä kameran avaruuden piste on (m), 0 = ulkona.
static func syvyys(p: Vector3) -> float:
	if absf(p.z) > PITUUS * 0.5:
		return 0.0
	var s := pow(pow(absf(p.x) / LEV, 2.9) + pow(absf(p.y) / KORK, 2.9), 1.0 / 2.9)
	return minf(maxf(1.0 - s, 0.0) * LEV, PITUUS * 0.5 - absf(p.z))


static func irrota(ch: Node3D) -> void:
	var cam: Variant = ch.get_meta("videokamera", null)
	if cam != null and is_instance_valid(cam):
		(cam as Node).queue_free()
	ch.remove_meta("videokamera")
	ch.remove_meta("kamerakasi")
	ch.clear_ik()
	for lr: String in ["_r", "_l"]:
		ch.clear_grip(lr)


## Oikean silmän paikka hahmon avaruudessa: silmäverkon oikean puolen etupinta lepoasennossa pääluun mukana; ilman silmäverkkoa arvio pääluusta.
static func silma(ch: Node3D) -> Vector3:
	var sk: Skeleton3D = ch.skeleton
	var h := sk.find_bone("Head")
	if h < 0:
		h = sk.find_bone("head")
	if not ch.has_meta("silman_paikka"):
		var paras := Vector3.INF
		var mb: Transform3D = ch.model.transform * sk.transform
		var lepo := mb * sk.get_bone_global_rest(h)
		for n in sk.get_children():
			if n is MeshInstance3D and String(n.name).trim_prefix("Human_") == "low-poly":  # silmämunat (character.gd)
				var bb := AABB()
				var eka := true
				var mesh: Mesh = n.mesh
				for si in mesh.get_surface_count():
					for v: Vector3 in mesh.surface_get_arrays(si)[Mesh.ARRAY_VERTEX]:
						var p := mb * v
						if p.x < 0.0:
							continue
						if eka:
							bb = AABB(p, Vector3.ZERO)
							eka = false
						else:
							bb = bb.expand(p)
				if not eka:
					paras = Vector3(bb.get_center().x, bb.get_center().y, bb.position.z)
		if paras == Vector3.INF:
			paras = lepo.origin + Vector3(0.032, 0.075, -0.1)
		ch.set_meta("silman_paikka", lepo.affine_inverse() * paras)
	return (ch.model.transform * sk.transform * sk.get_bone_global_pose(h)) * (ch.get_meta("silman_paikka") as Vector3)
