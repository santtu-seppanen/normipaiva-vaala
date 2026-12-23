extends RefCounted
## Pitkän tukan, poninhännän ja letin heilunta MPFB-hahmoilla (docs/heilunta.md). Hiusmallin pituudet on sidottu selkärankaan,
## joten ilman tätä tukka seuraa selkää kuin liimattuna.
##
## Tukka on kaksiosainen heiluri: solmu tukan puolivälissä ja toinen latvassa. Kumpaakin ajaa sen oman paikan kiihtyvyys
## (luut painoineen verkosta), painovoima selän kallistuessa ja ilmanvastus; latva seuraa puoliväliä viiveellä, joten liike
## kulkee tukkaa pitkin alas. Siirtymät viedään varjostimeen (mpfb_hair.gdshader heilu_*), joka taivuttaa tukan niiden
## kautta (siirto) ja nostaa latvaa sen verran, ettei tukka veny. Tukka ei paina selän läpi: solmut pysähtyvät selkään, ja
## varjostin poistaa siirrosta sen osan, joka osoittaa vartaloon päin.
##
## Lasketaan vain lähellä kameraa (LOD-väli 1), kuten hyllyntä. Suunnat: hahmon lepoasento, kasvot +Z, ylös +Y.

const TYVI := 0.12  # m päälaesta: tästä alaspäin irtotukka heiluu (korvien taso)
const STEP := 1.0 / 240.0
const G := 9.81
const VASTUS := 0.7  # 1/s ilmanvastus: hölkässä tukka jää taakse
const VAUHTI_MAX := 6.0  # m/s: vastus ei kasva tästä (auton kyydissä olevan tukka ei lennä)
const VAIMENNUS := 1.8  # s/m: ilma vaimentaa nopeaa heilahdusta (vaimennus x (1 + VAIMENNUS x nopeus))
const HYPPY := 0.18  # hiuksen suuntaan solmu ei liiku (hius ei veny eikä painu kasaan): pudotessa löystyvä tukka irtoaa selästä
const ETUUN := 0.004  # m: näin paljon tukka painuu selkää vasten
const KIERTO_HZ := 1.5
const KIERTO_OSUUS := 0.6
const KIERTO_MAX := 0.5  # rad
const LEVITYS_MAX := 0.04  # m: pyörähdyksessä tukka leviää
const LYHYT := 0.42  # m: tätä lyhyempi irtotukka heiluu pituuteensa nähden vähemmän (polkka on lähes jäykkä)
# Irtotukka ja häntä (poninhäntä, letti): taajuus puolivälissä ja latvassa 40 cm:n pituudella, vaimennussuhde.
# raja = suurin siirto puolivälissä ja latvassa osuutena pituudesta (pehmeä raja).
const IRTO := {"hz1": 2.1, "hz2": 1.45, "zeta": 0.2, "raja": [0.13, 0.27]}
const HANTA := {"hz1": 1.9, "hz2": 1.35, "zeta": 0.13, "raja": [0.115, 0.22]}

var voima := 1.0  # 0 = ei heilu (pyyttoni kaulalla painaa tukkaa)
var solmut := []  # [puoliväli, latva]: {luut: [[luu, paino, piste luun avaruudessa]], x, v, p, pv, k, c, max}
var tiedot := {}  # Kampaus: {alku (y), pituus (m), akseli (z), hanta (bool), jaykkyys}
var _mi: MeshInstance3D
var _lyhyt := 1.0
var _selka := -1
var _selka_lepo := Basis()
var _valmis := false
var _nolla := true
var _kanta := Basis()  # selän kierto lepoasennosta maailman suunnissa (edellinen ruutu)
var _kulma := Vector2.ZERO  # tukan jälkeenjäänti kierrossa (rad) ja sen nopeus
var _kulmanopeus := 0.0
var u := {"keski": Vector3.ZERO, "latva": Vector3.ZERO, "kierto": Vector2.ZERO, "kanta": Basis()}  # viimeksi asetetut uniformit


## Hahmon heiluva tukka tai null (lyhyt tukka, nuttura, permanentti). Kutsutaan Kampaus.pue:n jälkeen, ennen hattuja.
static func liita(c: Node3D) -> RefCounted:
	if c.skeleton == null:
		return null
	for n in c.skeleton.get_children():
		if n is MeshInstance3D and n.visible and n.has_meta("kampaus_alku") and (n as MeshInstance3D).mesh.has_meta("heilu"):
			var h: RefCounted = load("res://scripts/heilunta.gd").new()
			return h if h._alusta(c, n) else null
	return null


func _alusta(c: Node3D, mi: MeshInstance3D) -> bool:
	_mi = mi
	tiedot = mi.mesh.get_meta("heilu")
	var sk: Skeleton3D = c.skeleton
	_selka = sk.find_bone("spine_03")
	if _selka < 0:
		return false
	_selka_lepo = sk.get_bone_global_rest(_selka).basis.orthonormalized().inverse()
	var arvot: Dictionary = HANTA if tiedot.hanta else IRTO
	var pituus: float = tiedot.pituus
	# Pitkä heiluri on hidas (neliöjuuri pituudesta); jäykkä tukka (lakka, kiharat) nopeampi.
	var hz := clampf(sqrt(0.4 / pituus), 0.8, 1.6) * float(tiedot.jaykkyys)
	_lyhyt = 1.0 if tiedot.hanta else minf(pituus / LYHYT, 1.0)
	for i in 2:
		var luut := []
		for l: Array in tiedot.solmut[i]:
			var b := sk.find_bone(l[0])
			if b >= 0:
				luut.append([b, l[1], sk.get_bone_global_rest(b).affine_inverse() * (l[2] as Vector3)])
		if luut.is_empty():
			return false
		var w := TAU * float(arvot["hz%d" % (i + 1)]) * hz
		solmut.append({"luut": luut, "x": Vector3.ZERO, "v": Vector3.ZERO, "p": Vector3.ZERO, "pv": Vector3.ZERO, "k": w * w,
			"c": 2.0 * float(arvot.zeta) * w, "max": pituus * float(arvot.raja[i]) * _lyhyt})
	var hm := mi.material_override as ShaderMaterial
	if hm == null:
		return false
	hm.set_shader_parameter("heilu", Vector4(tiedot.alku, pituus, tiedot.akseli, 1.0 if tiedot.hanta else 0.0))
	return true


## Lepoon (LOD, teleportti, piilossa): jouset alkavat alusta.
func nollaa() -> void:
	_valmis = false
	if _nolla:
		return
	for s: Dictionary in solmut:
		s.x = Vector3.ZERO
		s.v = Vector3.ZERO
	_kulma = Vector2.ZERO
	_aseta(Vector3.ZERO, Vector3.ZERO, Vector2.ZERO, Basis())
	_nolla = true


func paivita(c: Node3D, delta: float) -> void:
	if delta <= 0.0 or not is_instance_valid(_mi):
		return
	var sk: Skeleton3D = c.skeleton
	# Paikat vanhemman avaruudessa kuten hyllynnässä (Character._update_jiggle): kaukana origosta float32 pyöristää.
	var puussa: Transform3D = c.transform * c.model.transform * sk.transform
	var par := c.get_parent() as Node3D
	var pb := par.global_basis.orthonormalized() if par != null else Basis()
	var maailmaan := pb * puussa.basis.orthonormalized()
	var kanta := maailmaan * (sk.get_bone_global_pose(_selka).basis.orthonormalized() * _selka_lepo)
	var ylos := kanta.y
	var eteen := kanta.z
	var hyppy := not _valmis
	var paikat := []
	for s: Dictionary in solmut:
		var p := Vector3.ZERO
		for l: Array in s.luut:
			p += (sk.get_bone_global_pose(l[0]) * (l[2] as Vector3)) * float(l[1])
		p = puussa * p
		paikat.append(p)
		hyppy = hyppy or p.distance_to(s.p) > 1.0
	if hyppy:
		for i in 2:
			solmut[i].p = paikat[i]
			solmut[i].pv = Vector3.ZERO
			solmut[i].x = Vector3.ZERO
			solmut[i].v = Vector3.ZERO
		_kulma = Vector2.ZERO
		_kulmanopeus = 0.0
		_kanta = kanta
		_valmis = true
		return
	# Makuulla ja pää alaspäin tukka on alustaa vasten: ei heilu. Istuessa (kontaktilaatikot) ei selkänojan sisään.
	var osuus := smoothstep(0.35, 0.75, ylos.y) * voima
	var taakse := 0.01 if not c.press_boxes.is_empty() else INF
	var ajo := []
	for i in 2:
		var s: Dictionary = solmut[i]
		var vel: Vector3 = (paikat[i] - (s.p as Vector3)) / delta
		var acc: Vector3 = ((vel - (s.pv as Vector3)) / delta).limit_length(60.0)
		s.p = paikat[i]
		s.pv = vel
		# Näennäisvoimat selän kehyksessä: hitaus, painovoiman ero lepoasennosta ja ilmanvastus.
		var a := -(pb * acc) + (Vector3.DOWN + ylos) * G - (pb * vel).limit_length(VAUHTI_MAX) * VASTUS
		ajo.append(a - ylos * a.dot(ylos) - eteen * (HYPPY * clampf(a.dot(ylos), 0.0, 30.0)))
	# Kierto pystyakselin ympäri: tukka jää jälkeen ja leviää pyörähdyksessä.
	var dq := (kanta * _kanta.inverse()).get_rotation_quaternion()
	_kanta = kanta
	var om := dq.get_axis().dot(ylos) * wrapf(dq.get_angle(), -PI, PI) / delta if dq.get_angle() > 1e-5 else 0.0
	om = clampf(om, -12.0, 12.0)
	var om_acc := clampf((om - _kulmanopeus) / delta, -150.0, 150.0)
	_kulmanopeus = om
	var kk := pow(TAU * KIERTO_HZ, 2.0)
	var kc := 2.0 * 0.25 * TAU * KIERTO_HZ
	var n := clampi(ceili(delta / STEP), 1, 32)
	var h := delta / n
	for j in n:
		var edellinen := Vector3.ZERO
		for i in 2:
			var s: Dictionary = solmut[i]
			var x: Vector3 = s.x
			var v: Vector3 = s.v
			v += ((ajo[i] as Vector3) - (x - edellinen) * float(s.k) - v * (float(s.c) * (1.0 + VAIMENNUS * v.length()))) * h
			x += v * h
			x -= ylos * x.dot(ylos)  # hius ei veny: varjostin nostaa latvaa sivusiirron verran
			v -= ylos * v.dot(ylos)
			x = _raja(x, eteen, ETUUN)
			v = _raja_v(x, v, eteen, ETUUN)
			x = _raja(x, -eteen, taakse)
			v = _raja_v(x, v, -eteen, taakse)
			if x.length() > 1.5 * float(s.max):
				x = x.limit_length(1.5 * float(s.max))
				v *= 0.5
			s.x = x
			s.v = v
			edellinen = x * 1.5  # suora jatko puolivälistä latvaan olisi 2x: latva jää hieman jälkeen
		_kulma.y += (-kk * _kulma.x - kc * _kulma.y - om_acc) * h
		_kulma.x = clampf(_kulma.x + _kulma.y * h, -2.0 * KIERTO_MAX, 2.0 * KIERTO_MAX)
	var ulos := []
	var liike := false
	var takaisin := maailmaan.inverse()
	for s: Dictionary in solmut:
		var x: Vector3 = s.x
		var l := x.length()
		if l < 1e-4 and (s.v as Vector3).length() < 1e-3:
			ulos.append(Vector3.ZERO)
			continue
		liike = true
		ulos.append(takaisin * (x * (float(s.max) * tanh(l / float(s.max)) / maxf(l, 1e-6)) * osuus))  # pehmeä raja
	var ki := Vector2.ZERO
	if not tiedot.hanta:
		ki = Vector2(KIERTO_MAX * tanh(_kulma.x * KIERTO_OSUUS / KIERTO_MAX), LEVITYS_MAX * tanh(om * om * 0.1 / kk / LEVITYS_MAX)) * (osuus * _lyhyt * _lyhyt)
		liike = liike or absf(_kulma.x) > 1e-3 or absf(om) > 0.05
	if liike or not _nolla:
		_aseta(ulos[0], ulos[1], ki if liike else Vector2.ZERO, takaisin * kanta)
	_nolla = not liike


## Tukka ei mene suuntaan s matkaa m pidemmälle (selkä, selkänoja).
static func _raja(x: Vector3, s: Vector3, m: float) -> Vector3:
	return x - s * maxf(x.dot(s) - m, 0.0)


static func _raja_v(x: Vector3, v: Vector3, s: Vector3, m: float) -> Vector3:
	return v - s * maxf(v.dot(s), 0.0) if x.dot(s) >= m - 1e-6 else v


func _aseta(keski: Vector3, latva: Vector3, kierto: Vector2, kanta: Basis) -> void:
	u = {"keski": keski, "latva": latva, "kierto": kierto, "kanta": kanta}
	if not is_instance_valid(_mi):
		return
	var hm := _mi.material_override as ShaderMaterial
	if hm != null:
		for k: String in u:
			hm.set_shader_parameter("heilu_" + k, u[k])


## Pisteen siirto, sama kaava kuin varjostimessa (mpfb_hair.gdshader heilahdus): lepo = lepopaikka (CUSTOM0.xyz), irti =
## heiluva osa (CUSTOM1.r: poninhännässä vain häntä). Testeille (tools/testit/tukan_heilunta.gd).
func siirto(lepo: Vector3, irti: float) -> Vector3:
	var t := clampf((float(tiedot.alku) - lepo.y) / float(tiedot.pituus), 0.0, 1.0)
	if irti <= 0.0 or t <= 0.0:
		return Vector3.ZERO
	var kanta: Basis = u.kanta
	var s: Vector3 = (u.keski as Vector3) * (8.0 * t * t * (1.0 - t)) + (u.latva as Vector3) * (t * t * (2.0 * t - 1.0))
	if not tiedot.hanta:
		var o := Vector3(lepo.x, 0.0, lepo.z - float(tiedot.akseli) - 0.06 * t)
		var r := o.length()
		o = kanta * (o / maxf(r, 0.001))
		s *= 1.0 + 0.22 * t * sin(lepo.x * 43.0 + lepo.z * 29.0)
		s += (kanta.y.cross(o) * ((u.kierto as Vector2).x * r) + o * (u.kierto as Vector2).y) * (t * t)
		s += o * (0.24 * s.length() - minf(s.dot(o), 0.0))
	var sivu := s - kanta.y * s.dot(kanta.y)
	var l := t * float(tiedot.pituus) + 0.001
	return (s + kanta.y * minf(sivu.length_squared() * 0.6 / l, 0.5 * sivu.length())) * irti
