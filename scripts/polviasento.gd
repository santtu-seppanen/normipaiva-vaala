extends RefCounted
## Polvistumisanimaation (Fixing_Kneeling) korjaus animaatiokirjastoon: alkuperäisessä polvi, sääri ja takimmaisen jalan kenkä painuvat
## 4–9 cm maan sisään. Lantiota nostetaan niin, että polvi jää maan pinnalle, etummainen jalkaterä pysyy paikallaan (kaksiniveliset
## kulmat lasketaan uudelleen) ja takimmaisen jalan säärtä nostetaan nilkasta. Korjaus tehdään kerran kirjastoa koottaessa
## (character.gd _library), joten se koskee kaikkia hahmoja ja käyttäjiä. Mittaus: tools/testit/polvi_kuvat.gd.

const POLVI_Y := 0.070  # polvinivelen pienin korkeus: housun polvi maan pinnassa
const NILKKA_Y := 0.092  # takimmaisen nilkan pienin korkeus, sama kuin seistessä
const KARKI := 0.08  # kengän kärki päkiän nivelestä jalkaterän suuntaan (m)
const KARKI_Y := 0.016  # kärjen pienin korkeus, sama kuin seistessä
const PAKSUUS := 0.022  # lisä polvillaan: lahje ja kengän pohja ovat luiden alapuolella eri hahmoilla eri verran
const VALI := 1.0 / 30.0


static func korjaa(a: Animation, sk: Skeleton3D) -> void:
	var nimet := ["pelvis", "thigh_l", "calf_l", "foot_l", "thigh_r", "calf_r", "foot_r"]
	var ajat := PackedFloat32Array()
	var t := 0.0
	while t < a.length:
		ajat.append(t)
		t += VALI
	ajat.append(a.length)
	var kierrot := {}  # luu -> [Quaternion]
	for n: String in nimet.slice(1):
		kierrot[n] = []
	var lantio: Array[Vector3] = []
	for aika in ajat:
		var g := {}
		for n: String in nimet + ["ball_r"]:
			g[n] = _maailma(a, sk, sk.find_bone(n), aika)
		var nosto := maxf(0.0, POLVI_Y - g.calf_r.origin.y)
		var ylos := Vector3(0, nosto, 0)
		# Lantio ja takimmainen reisi nousevat sellaisinaan.
		var isa: Transform3D = _maailma(a, sk, sk.get_bone_parent(sk.find_bone("pelvis")), aika)
		var pelvis := Transform3D(g.pelvis.basis, g.pelvis.origin + ylos)
		lantio.append(isa.affine_inverse() * pelvis.origin)
		# Etummainen jalka: nilkka ja jalkaterän asento ennallaan, polvi samassa tasossa kuin ennen.
		var lonkka: Vector3 = g.thigh_l.origin + ylos
		var nilkka: Vector3 = g.foot_l.origin
		var r: float = (g.calf_l.origin - g.thigh_l.origin).length()
		var s: float = (g.foot_l.origin - g.calf_l.origin).length()
		var d := minf((nilkka - lonkka).length(), r + s - 0.0005)
		var suora := (nilkka - lonkka).normalized()
		var sivu: Vector3 = g.calf_l.origin + ylos - lonkka
		sivu = (sivu - suora * sivu.dot(suora)).normalized()
		var x := (r * r - s * s + d * d) / (2.0 * d)
		var polvi := lonkka + suora * x + sivu * sqrt(maxf(r * r - x * x, 0.0))
		var reisi_l := _suuntaa(g.thigh_l.basis, g.calf_l.origin - g.thigh_l.origin, polvi - lonkka)
		var saari_l := _suuntaa(g.calf_l.basis, g.foot_l.origin - g.calf_l.origin, nilkka - polvi)
		kierrot.thigh_l.append(_paikallinen(pelvis.basis, reisi_l))
		kierrot.calf_l.append(_paikallinen(reisi_l, saari_l))
		kierrot.foot_l.append(_paikallinen(saari_l, g.foot_l.basis))
		# Takimmainen jalka: sääri kääntyy polven ympäri, kunnes nilkka ja kengän kärki ovat maan päällä; jalkaterän asento ennallaan.
		var vara := PAKSUUS * smoothstep(0.45, 0.22, g.calf_r.origin.y)
		var lisa := maxf(0.0, vara - nosto + maxf(NILKKA_Y - g.foot_r.origin.y, KARKI_Y - (g.ball_r * Vector3(0, KARKI, 0)).y))
		var saari: Vector3 = g.foot_r.origin - g.calf_r.origin
		var uusi := Vector3(saari.x, 0, saari.z)
		var dy := clampf(saari.y + lisa, -saari.length(), saari.length())
		uusi = uusi.normalized() * sqrt(saari.length_squared() - dy * dy) + Vector3(0, dy, 0)
		var saari_r := _suuntaa(g.calf_r.basis, saari, uusi)
		kierrot.thigh_r.append(_paikallinen(pelvis.basis, g.thigh_r.basis))
		kierrot.calf_r.append(_paikallinen(g.thigh_r.basis, saari_r))
		kierrot.foot_r.append(_paikallinen(saari_r, g.foot_r.basis))
	_kirjoita(a, "pelvis", Animation.TYPE_POSITION_3D, ajat, lantio)
	for n: String in kierrot:
		_kirjoita(a, n, Animation.TYPE_ROTATION_3D, ajat, kierrot[n])


static func _raita(a: Animation, luu: String, tyyppi: Animation.TrackType) -> int:
	for i in a.get_track_count():
		if a.track_get_type(i) == tyyppi and str(a.track_get_path(i)).ends_with(":" + luu):
			return i
	return -1


## Luun muunnos luurangon kehyksessä animaation hetkellä (paikat levosta, kuten _library jättää ne; lantion paikka raidasta).
static func _maailma(a: Animation, sk: Skeleton3D, luu: int, aika: float) -> Transform3D:
	var m := Transform3D.IDENTITY
	while luu >= 0:
		var nimi := sk.get_bone_name(luu)
		var lepo := sk.get_bone_rest(luu)
		var k := _raita(a, nimi, Animation.TYPE_ROTATION_3D)
		var p := _raita(a, nimi, Animation.TYPE_POSITION_3D)
		m = Transform3D(Basis(a.rotation_track_interpolate(k, aika)) if k >= 0 else lepo.basis.orthonormalized(),
			a.position_track_interpolate(p, aika) if p >= 0 else lepo.origin) * m
		luu = sk.get_bone_parent(luu)
	return m


static func _suuntaa(b: Basis, vanha: Vector3, uusi: Vector3) -> Basis:
	return (Basis(Quaternion(vanha.normalized(), uusi.normalized())) * b).orthonormalized()


static func _paikallinen(isa: Basis, b: Basis) -> Quaternion:
	return (isa.inverse() * b).get_rotation_quaternion()


static func _kirjoita(a: Animation, luu: String, tyyppi: Animation.TrackType, ajat: PackedFloat32Array, arvot: Array) -> void:
	var i := _raita(a, luu, tyyppi)
	for k in range(a.track_get_key_count(i) - 1, -1, -1):
		a.track_remove_key(i, k)
	for k in ajat.size():
		if tyyppi == Animation.TYPE_POSITION_3D:
			a.position_track_insert_key(i, ajat[k], arvot[k])
		else:
			a.rotation_track_insert_key(i, ajat[k], arvot[k])
