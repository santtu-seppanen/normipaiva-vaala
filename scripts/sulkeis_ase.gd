extends RefCounted
## Rynnäkkökivääri sulkeisjärjestyksessä: ase olalla, edessä ja selässä, hihna ja aseotteet. Lähde: Sulkeisjärjestysopas
## (Pääesikunta 2015) kohdat 2.1, 2.2 ja 2.5 sekä kuvat 3, 4 ja 9–11. Opas on tekijänoikeuden alainen: tässä on vain sen
## kuvaamat asiat (asennot ja liikkeiden järjestys), ei tekstiä eikä kuvia.
##
## Käyttö (Sulkeis.ota_ase luo ja sovittaa):
##   var sul := Sulkeis.new(ch); sul.asento(true); sul.ota_ase()     # ase olalla
##   sul.ase.eteen()    # ETEEN – VIE (kaksi vaihetta)       sul.ase.eteen(true); sul.ase.jatka()   # VAIHEITTAIN – YKS – KAKS
##   sul.ase.olalle()   # OLALLE – VIE edestä tai selästä    sul.ase.selkaan()                      # SELKÄÄN – VIE
## Sulkeis kutsuu joka ruutu paivita, kasi, sormet ja pitaa: käsi, joka on aseessa tai hihnassa, ei heilu marssissa.
##
## Hahmon avaruus: -Z = etu, +X = oikea. Kiväärin oma avaruus (Sotilas.rk62): -Z = piippu, +Y = tähtäimet, -Y = lipas ja
## kahva, -X = vasen kylki (hihnan kiinnikkeet).
##   olalla:  pystyssä oikean olkapään takana vasen kylki selkää vasten, lipas oikealle (kuva 3); hihna olkapään keskeltä
##            oikeaan nyrkkiin rinnan korkeudelle ja siitä kyljen kautta perään, kyynärpää lippaan edessä.
##   edessa:  pystyssä vartalon keskikohdan edessä vasen kylki vartaloa vasten, lipas vasemmalle, jyvä leuan kärjen tasalla
##            (kuva 9); vasen käsi kädensuojuksella kyynärvarsi vaakasuorassa, oikea käsi perässä laatikon takana.
##   selassa: vinossa selässä piippu oikean olan yli ja perä vasemmalle alas, hihna oikean olan yli rinnan poikki (kuva 4).
## Asennot lasketaan kerran vartalon muotoa kohden paistetusta verkosta (selän, rinnan ja olkapään pinta, leuan kärki);
## ilman näyttöä käytetään luista arvioituja mittoja. Kivääri, hihna ja kädet seuraavat rintakehän luuta (marssi, lepo).
##
## Yksinkertaistukset (docs/avoimet-viat.md): hihna on murtoviiva, jonka pisteet liukuvat asennosta toiseen, joten se voi
## liikkeen aikana hetken kulkea vartalon läpi; selkään ja selästä olalle viennin välivaiheet ovat kuvien 10 ja 11 mukaan
## arvioituja, koska opas kuvaa niistä vain alun, yhden välivaiheen ja lopun.

const Sotilas := preload("res://scripts/sotilas.gd")
const Ote := preload("res://scripts/ote.gd")
const Pose := preload("res://scripts/pose.gd")
const B := preload("res://scripts/build.gd")

const LENKKI_Y := Vector3(-0.026, -0.052, -0.452)  # hihnan ylempi kiinnike: kaasulohkon vasen sivu
const LENKKI_A := Vector3(-0.022, -0.072, 0.272)  # alempi kiinnike: perän vasen sivu
const SUOJUS := Vector3(0.0, -0.064, -0.365)  # vasemman käden paikka kädensuojuksella
const SUOJUS_R := 0.026
const PERA := Vector3(0.0, -0.058, 0.062)  # oikean käden paikka: perän yläputki laatikon takana (kansi peukalonhankaan)
const PERA_R := 0.013
const PERALEVY := Vector3(0.0, -0.08, 0.322)
const JYVA_Z := 0.47  # jyvän etäisyys diopterista piipun suuntaan
const PUOLI := 0.024  # kiväärin puolipaksuus leveimmillään (kädensuojus)
const RAKO := 0.004  # kiväärin ja vaatteen pinnan väli
const KALLISTUS := deg_to_rad(5.0)  # olalla: piippu kallistuu päätä kohti
const SELKA_KULMA := deg_to_rad(32.0)  # selässä: piipun kulma pystystä oikealle
const HIHNA_L := 0.03  # hihnan leveys
const HIHNA_P := 0.0035  # paksuus
const HIHNA_R := 0.011  # nyrkin ote hihnasta: säde
const HIHNA_N := 14  # murtoviivan pisteet
const HIHNA_VARI := Color(0.29, 0.32, 0.21)
const RUNKO := ["pelvis", "spine_01", "spine_02", "spine_03", "neck_01", "clavicle_l", "clavicle_r", "thigh_l", "thigh_r"]
const VAIHE_T := 0.3  # aseotteen yksi vaihe (s)
const VALI_T := 0.16  # yhtenäisessä suorituksessa vaiheiden välissä pysähdytään vain hetkeksi

var tila := "olalla"  # olalla | edessa | selassa (viimeksi saavutettu asento)
var kivaari: Node3D
var loki := false
var ch: Node3D

var _sul: WeakRef
var _valmis := false
var _av := {}  # avainasennot: nimi -> {"ase": Transform3D, "hihna": PackedVector3Array, "_l": käsi, "_r": käsi}
var _otteet := {}  # otteen nimi + lr -> sormien kierrot
var _kaari_ohi := Transform3D()  # olalta eteen: kivääri kiertää oikean kyljen kautta tämän asennon läpi
var _olat := {}  # olkanivelet sovituksessa
var _x0 := Transform3D()  # rintakehän luu sovituksessa (hahmon avaruus)
var _jono: Array = []  # [{"a", "b", "T", "ohi": bool, "tauko": bool, "tila"}]
var _u := 0.0
var _odota := 0.0
var _tauko := false
var _nyt := {}  # tämän ruudun asento: {"ase", "hihna", "_l", "_r"}
var _nyt_avain := ""
var _T := Transform3D()  # rintakehän liike sovituksesta
var _nauha: Array = []
var _lenkit: Array = []

static var _muisti := {}


func _init(sulkeis: RefCounted, alku := "olalla") -> void:
	_sul = weakref(sulkeis)
	ch = sulkeis.ch
	tila = alku
	kivaari = Sotilas.rk62()
	kivaari.name = "SulkeisRK"
	for lp: Vector3 in [LENKKI_Y, LENKKI_A]:  # hihnan kiinnikkeet
		B.mesh(kivaari, B.boxm(Vector3(0.006, 0.012, 0.03)), lp + Vector3(0.004, 0, 0), Sotilas.GUN_METAL)
	ch.add_child(kivaari)
	var mat := B.mat(HIHNA_VARI)
	for i in HIHNA_N - 1:
		var mi := MeshInstance3D.new()
		mi.mesh = B.boxm(Vector3(HIHNA_L, 1.0, HIHNA_P))
		mi.material_override = mat
		mi.name = "Hihna%d" % i
		ch.add_child(mi)
		_nauha.append(mi)


# --- Käskyt -----------------------------------------------------------------------------------------------------------

## ETEEN – VIE (olalta). vaiheittain: pysähtyy vaiheen 1 jälkeen, kunnes jatka() (VAIHEITTAIN ETEEN – YKS – KAKS).
func eteen(vaiheittain := false) -> void:
	if not _valmis or kesken() or tila != "olalla":
		return
	_jono = [{"a": "olalla", "b": "eteen1", "T": VAIHE_T, "ohi": true, "tauko": vaiheittain},
		{"a": "eteen1", "b": "edessa", "T": VAIHE_T, "tila": "edessa"}]
	_aloita()


## OLALLE – VIE: edestä (kaksi vaihetta) tai selästä.
func olalle(vaiheittain := false) -> void:
	if not _valmis or kesken():
		return
	if tila == "edessa":
		_jono = [{"a": "edessa", "b": "eteen1", "T": VAIHE_T, "tauko": vaiheittain},
			{"a": "eteen1", "b": "olalla", "T": VAIHE_T * 1.15, "ohi": true, "tila": "olalla"}]
	elif tila == "selassa":
		_jono = [{"a": "selassa", "b": "sol1", "T": 0.45}, {"a": "sol1", "b": "sol2", "T": 0.6},
			{"a": "sol2", "b": "olalla", "T": 0.55, "tila": "olalla"}]
	else:
		return
	_aloita()


## SELKÄÄN – VIE (olalta).
func selkaan() -> void:
	if not _valmis or kesken() or tila != "olalla":
		return
	_jono = [{"a": "olalla", "b": "selka1", "T": 0.45, "ohi": true}, {"a": "selka1", "b": "selka2", "T": 0.45},
		{"a": "selka2", "b": "selka3", "T": 0.4}, {"a": "selka3", "b": "selka4", "T": 0.45},
		{"a": "selka4", "b": "selassa", "T": 0.35, "tila": "selassa"}]
	_aloita()


## Vaiheittainen suoritus jatkuu (KAKS).
func jatka() -> void:
	_tauko = false


func kesken() -> bool:
	return not _jono.is_empty()


## Liikkuuko ase juuri nyt. Vaiheittaisen suorituksen tauolla (YKS) ei: seuraava komento (KAKS) saa tulla.
func liikkuu() -> bool:
	return not _jono.is_empty() and not _tauko


## Odottaako vaiheittainen suoritus jatkoa.
func tauolla() -> bool:
	return _tauko


## Asento heti ilman liikettä (kohtauksen alku).
func aseta(uusi: String) -> void:
	if not uusi in ["olalla", "edessa", "selassa"]:
		return
	tila = uusi
	_jono = []
	_tauko = false
	if _valmis:
		_nyt = _av[tila]
		_nyt_avain = tila
		_piirra()


## Pitääkö käsi asetta tai hihnaa (ei heilu marssissa).
func pitaa(lr: String) -> bool:
	return _valmis and _nyt.has(lr) and float((_nyt[lr] as Dictionary).w) > 0.5


func vapauta() -> void:
	if is_instance_valid(kivaari):
		kivaari.queue_free()
	for mi: Variant in _nauha:
		if is_instance_valid(mi):
			(mi as Node).queue_free()
	_nauha = []
	_valmis = false


# --- Joka ruutu -------------------------------------------------------------------------------------------------------

func paivita(delta: float) -> void:
	if not _valmis:
		return
	if not _jono.is_empty():
		var j: Dictionary = _jono[0]
		if _odota > 0.0:
			_odota -= delta
		elif not _tauko:
			_u += delta / float(j.T)
		if _u >= 1.0:
			_nyt = _av[String(j.b)]
			_nyt_avain = String(j.b)
			if j.has("tila"):
				tila = String(j.tila)
			_tauko = bool(j.get("tauko", false))
			_jono.pop_front()
			_u = 0.0
			_odota = VALI_T if not _jono.is_empty() and not _tauko else 0.0
			var sul: RefCounted = _sul.get_ref()
			if sul != null and bool(sul.aani):
				Sfx.play("step_hard", -14.0)
		else:
			_nyt = _valissa(_av[String(j.a)], _av[String(j.b)], smoothstep(0.0, 1.0, _u), bool(j.get("ohi", false)))
			_nyt_avain = ""
	_piirra()


func _aloita() -> void:
	_u = 0.0
	_odota = 0.0
	_tauko = false


## Kiväärin ja hihnan paikat tämän ruudun asennosta; rintakehän liike (marssi, lepo) siirtää kaiken mukanaan.
func _piirra() -> void:
	_T = _runko() * _x0.affine_inverse()
	kivaari.transform = _T * (_nyt.ase as Transform3D)
	var pts: PackedVector3Array = _nyt.hihna
	var keski: Vector3 = _T * Vector3(0, float(_olat.y) - 0.25, 0)
	for i in _nauha.size():
		var a: Vector3 = _T * pts[i]
		var b: Vector3 = _T * pts[i + 1]
		var mi: MeshInstance3D = _nauha[i]
		var d := b - a
		var pit := d.length()
		if pit < 0.002:
			mi.visible = false
			continue
		mi.visible = true
		var y := d / pit
		# Hihnan lape vartalon pintaa pitkin: normaali vartalon akselilta ulospäin (olkapään päällä ylöspäin).
		var m := (a + b) * 0.5
		var ulos := Vector3((m.x - keski.x) * 0.45, maxf(0.0, m.y - (float(_olat.y) - 0.03)) * 4.0, m.z - keski.z)
		var z := ulos - y * ulos.dot(y)
		if z.length() < 0.01:
			z = Vector3.FORWARD - y * Vector3.FORWARD.dot(y)
		z = z.normalized()
		mi.transform = Transform3D(Basis(y.cross(z), y * (pit + 0.004), z), m)


## Käden kohde Sulkeis-moduulin käsien päälle: ranne, kyynärpään vihje ja kämmenen asento.
func kasi(lr: String, ranne: Vector3, kyynar: Vector3, kammen: Basis) -> Array:
	if not _valmis or not _nyt.has(lr):
		return [ranne, kyynar, kammen]
	var h: Dictionary = _nyt[lr]
	var w := float(h.w)
	if w <= 0.0:
		return [ranne, kyynar, kammen]
	var xf: Transform3D = _T * (h.xf as Transform3D)
	var ky: Vector3 = _T * (h.kyynar as Vector3)
	if w >= 1.0:
		return [xf.origin, ky, xf.basis]
	var olka: Vector3 = ch.bone_position("upperarm" + lr)
	return [_kaari(olka, ranne, xf.origin, w), kyynar.lerp(ky, w), Basis(kammen.get_rotation_quaternion().slerp(xf.basis.get_rotation_quaternion(), w))]


## Sormien ote: [paino, kierrot].
func sormet(lr: String) -> Array:
	if not _valmis or not _nyt.has(lr):
		return [0.0, {}]
	var h: Dictionary = _nyt[lr]
	var nimi := String(h.get("ote", ""))
	if nimi == "" or not _otteet.has(nimi + lr):
		return [0.0, {}]
	return [float(h.get("ow", h.w)), _otteet[nimi + lr]]


func _runko() -> Transform3D:
	var sk: Skeleton3D = ch.skeleton
	var x: Transform3D = ch.model.transform * sk.transform * sk.get_bone_global_pose(sk.find_bone("spine_03"))
	return Transform3D(x.basis.orthonormalized(), x.origin)


## Piste olkapään ympäri kaarta pitkin (suunta ja etäisyys erikseen): käsi ei kulje suoraan vartalon läpi.
static func _kaari(olka: Vector3, a: Vector3, b: Vector3, e: float) -> Vector3:
	var da := a - olka
	var db := b - olka
	if da.length() < 0.01 or db.length() < 0.01:
		return a.lerp(b, e)
	return olka + da.normalized().slerp(db.normalized(), e) * lerpf(da.length(), db.length(), e)


## Kahden avainasennon väli. ohi: kivääri kiertää oikean kyljen kautta (olalta eteen ja takaisin).
func _valissa(a: Dictionary, b: Dictionary, e: float, ohi: bool) -> Dictionary:
	var xa: Transform3D = a.ase
	var xb: Transform3D = b.ase
	var x: Transform3D
	if ohi:
		var v := _kaari_ohi
		var c := v.origin * 2.0 - (xa.origin + xb.origin) * 0.5
		var p := xa.origin.lerp(c, e).lerp(c.lerp(xb.origin, e), e)
		var q: Quaternion
		if e < 0.5:
			q = xa.basis.get_rotation_quaternion().slerp(v.basis.get_rotation_quaternion(), e * 2.0)
		else:
			q = v.basis.get_rotation_quaternion().slerp(xb.basis.get_rotation_quaternion(), e * 2.0 - 1.0)
		x = Transform3D(Basis(q), p)
	else:
		x = Transform3D(Basis(xa.basis.get_rotation_quaternion().slerp(xb.basis.get_rotation_quaternion(), e)), xa.origin.lerp(xb.origin, e))
	var ha: PackedVector3Array = a.hihna
	var hb: PackedVector3Array = b.hihna
	var h := PackedVector3Array()
	h.resize(HIHNA_N)
	for i in HIHNA_N:
		h[i] = ha[i].lerp(hb[i], e)
	# Hihnan päät pysyvät kiinnikkeissä, vaikka kivääri kiertää kaarta.
	var pa: Vector3 = x * LENKKI_Y - h[0]
	var pb: Vector3 = x * LENKKI_A - h[HIHNA_N - 1]
	for i in HIHNA_N:
		var t := float(i) / float(HIHNA_N - 1)
		h[i] += pa * maxf(0.0, 1.0 - t * 3.0) + pb * maxf(0.0, t * 3.0 - 2.0)
	var out := {"ase": x, "hihna": h}
	for lr: String in ["_l", "_r"]:
		out[lr] = _kasi_valissa(lr, a[lr], b[lr], e)
	return out


func _kasi_valissa(lr: String, ha: Dictionary, hb: Dictionary, e: float) -> Dictionary:
	var wa := float(ha.w)
	var wb := float(hb.w)
	if wa <= 0.0 and wb <= 0.0:
		return {"w": 0.0}
	if wa <= 0.0:
		return {"w": e, "ow": e, "xf": hb.xf, "kyynar": hb.kyynar, "ote": hb.get("ote", "")}
	if wb <= 0.0:
		return {"w": 1.0 - e, "ow": 1.0 - e, "xf": ha.xf, "kyynar": ha.kyynar, "ote": ha.get("ote", "")}
	var xa: Transform3D = ha.xf
	var xb: Transform3D = hb.xf
	var olka: Vector3 = _olat[lr]
	var x := Transform3D(Basis(xa.basis.get_rotation_quaternion().slerp(xb.basis.get_rotation_quaternion(), e)), _kaari(olka, xa.origin, xb.origin, e))
	var oa := String(ha.get("ote", ""))
	var ob := String(hb.get("ote", ""))
	var out := {"w": 1.0, "xf": x, "kyynar": (ha.kyynar as Vector3).lerp(hb.kyynar as Vector3, e), "ote": oa, "ow": 1.0}
	if oa != ob:  # ote vaihtuu: sormet aukeavat välillä
		out.ote = oa if e < 0.5 else ob
		out.ow = absf(e * 2.0 - 1.0)
	return out


# --- Sovitus ----------------------------------------------------------------------------------------------------------

## Mittaa vartalon ja laskee avainasennot. Hahmon on oltava asennossa (Sulkeis.ota_ase huolehtii).
func sovita() -> void:
	var sul: RefCounted = _sul.get_ref()
	if sul == null:
		return
	var avain := String(sul._avain) + "|ase"
	if not _muisti.has(avain):
		var t0 := Time.get_ticks_msec()
		var m := _mittaa(sul)
		var r := _rakenna(m, sul)
		if loki:
			print("SULKEISASE %s sovitus %d ms, mitattu %s: leuka %.3f, nenä z %.3f, olka %s, pää %s, kivääri olalla %s, edessä %s, selässä %s" % [
				ch.name, Time.get_ticks_msec() - t0, str(m.mitattu), float(m.leuka), float(m.nena), str(m.olka_r), str(m.paa),
				str((r.av.olalla.ase as Transform3D).origin), str((r.av.edessa.ase as Transform3D).origin), str((r.av.selassa.ase as Transform3D).origin)])
		if not bool(m.mitattu):  # ilman näyttöä arvioita ei talleteta
			_ota(r)
			return
		_muisti[avain] = r
	_ota(_muisti[avain])


func _ota(r: Dictionary) -> void:
	_av = r.av
	_otteet = r.otteet
	_kaari_ohi = r.ohi
	_olat = r.olat
	_x0 = r.x0
	_valmis = true
	_nyt = _av[tila]
	_nyt_avain = tila
	_piirra()


func _mittaa(sul: RefCounted) -> Dictionary:
	var k: float = sul._k
	var m := {"k": k}
	m.olka_r = ch.bone_position("upperarm_r")
	m.olka_l = ch.bone_position("upperarm_l")
	m.paa = ch.bone_position("Head")
	m.lantio = ch.bone_position("pelvis")
	m.runko = Pose.limb_points(ch, ch, RUNKO, 1, null, null, true)
	var paa_pts := Pose.limb_points(ch, ch, ["Head"], 1)
	m.mitattu = not (m.runko as PackedVector3Array).is_empty()
	var H: Vector3 = m.paa
	# Leuan kärki: kasvojen etuosan alin kohta. Nenän kärki: kasvojen etummaisin kohta.
	m.leuka = _aari(paa_pts, 1, -1.0, Vector3(-0.025 * k, -9, -9), Vector3(0.025 * k, 9, H.z - 0.065 * k), H.y - 0.045 * k)
	m.nena = _aari(paa_pts, 2, -1.0, Vector3(-0.03 * k, H.y - 0.06 * k, -9), Vector3(0.03 * k, H.y + 0.2 * k, 9), H.z - 0.125 * k)
	m.x0 = _runko()
	return m


## Suurin (suunta 1) tai pienin (-1) koordinaatti akselilla ak pisteistä, jotka ovat laatikossa lo..hi (akselia ak ei rajata).
static func _aari(pts: PackedVector3Array, ak: int, suunta: float, lo: Vector3, hi: Vector3, oletus: float) -> float:
	var paras := -INF
	for p in pts:
		var ok := true
		for i in 3:
			if i != ak and (p[i] < lo[i] or p[i] > hi[i]):
				ok = false
				break
		if ok:
			paras = maxf(paras, p[ak] * suunta)
	return paras * suunta if paras > -INF else oletus


## Selän pinnan takimmainen kohta (z) janan a..b lähellä (etäisyys xy-tasossa alle r).
static func _taka_janalla(pts: PackedVector3Array, a: Vector3, b: Vector3, r: float, oletus: float) -> float:
	var paras := -INF
	var ab := Vector2(b.x - a.x, b.y - a.y)
	var l2 := ab.length_squared()
	for p in pts:
		if p.z < 0.0:
			continue
		var ap := Vector2(p.x - a.x, p.y - a.y)
		var t := clampf(ap.dot(ab) / l2, 0.0, 1.0) if l2 > 0.0 else 0.0
		if (ap - ab * t).length() < r:
			paras = maxf(paras, p.z)
	return paras if paras > -INF else oletus


## Kiväärin asento: piippu suuntaan d, oikea kylki mahdollisimman suuntaan ulos, kiväärin piste lp kohdassa p.
static func _ase_suuntaan(d: Vector3, ulos: Vector3, lp: Vector3, p: Vector3) -> Transform3D:
	var z := -d.normalized()
	var x := (ulos - z * ulos.dot(z)).normalized()
	var b := Basis(x, z.cross(x), z)
	return Transform3D(b, p - b * lp)


## Kyynärpään paikka kahden luun ketjussa (olka, ranne, mitat) vihjeen puolella.
static func _kyynarpaa(olka: Vector3, ranne: Vector3, l1: float, l2: float, vihje: Vector3) -> Vector3:
	var d := ranne - olka
	var pit := clampf(d.length(), 0.02, l1 + l2 - 0.001)
	var u := d.normalized()
	var a := (l1 * l1 - l2 * l2 + pit * pit) / (2.0 * pit)
	var h := sqrt(maxf(l1 * l1 - a * a, 0.0))
	var v := vihje - olka
	v -= u * v.dot(u)
	return olka + u * a + (v.normalized() if v.length() > 0.001 else Vector3.DOWN) * h


## Käsi otteessa sylinterin (hihna, kädensuojus, perän putki) pisteessä p akselilla ak. Sormet osoittavat kyynärvarren
## jatkeena akselia vastaan kohtisuoraan (ranne ei taivu sivulle enempää kuin akseli vaatii) ja kämmen suuntaan, joka on
## lähinnä vihjettä sisaan. pole = kyynärpään vihje.
func _kasi_otteessa(lr: String, ote: String, p: Vector3, ak: Vector3, pole: Vector3, sisaan: Vector3, m: Dictionary, sul: RefCounted, otteet: Dictionary,
		sade := HIHNA_R) -> Dictionary:
	var av := ote + lr
	if not otteet.has(av + "|g"):
		var g0: Dictionary = Ote.solve(ch, lr, sade, {"oblique": 0.0})
		otteet[av + "|g"] = g0
		if not g0.is_empty():
			otteet[av] = g0.rots
	var g: Dictionary = otteet[av + "|g"]
	var olka: Vector3 = m["olka" + lr]
	var l1: float = sul._kasi[lr].l1
	var l2: float = sul._kasi[lr].l2
	var ax := ak.normalized()
	var nn := (sisaan - ax * sisaan.dot(ax)).normalized()
	var f := nn.cross(ax)
	if f.dot(p - olka) < 0.0:
		f = -f
	var xf := Transform3D(Pose.palm_basis(ch, lr, f, nn), p - f * 0.08 * float(m.k))
	if not g.is_empty():
		for i in 3:
			xf = Ote.kasi(g, p, ax, nn, f)
			var ky := _kyynarpaa(olka, xf.origin, l1, l2, pole)
			var fa := xf.origin - ky
			var f2 := fa - ax * fa.dot(ax)
			if f2.length() < 0.03:
				break
			f = f2.normalized()
			var n2 := f.cross(ax)
			if n2.dot(nn) < 0.0:
				n2 = -n2
			nn = n2
		xf = Ote.kasi(g, p, ax, nn, f)
	return {"w": 1.0, "xf": xf, "kyynar": pole, "ote": ote if otteet.has(av) else ""}


## Vapaa käsi kohdassa (ei otetta): sormet suuntaan f, kämmen suuntaan n.
func _kasi_vapaa(lr: String, ranne: Vector3, f: Vector3, n: Vector3, pole: Vector3) -> Dictionary:
	return {"w": 1.0, "xf": Transform3D(Pose.palm_basis(ch, lr, f.normalized(), n.normalized()), ranne), "kyynar": pole, "ote": ""}


## Murtoviiva HIHNA_N pisteeksi: pisin väli puolitetaan, kunnes pisteitä on tarpeeksi (kulmat säilyvät).
static func _hihna(pts: Array) -> PackedVector3Array:
	var out: Array = pts.duplicate()
	while out.size() < HIHNA_N:
		var pisin := 0
		var pl := -1.0
		for i in out.size() - 1:
			var l := (out[i] as Vector3).distance_to(out[i + 1])
			if l > pl:
				pl = l
				pisin = i
		out.insert(pisin + 1, ((out[pisin] as Vector3) + (out[pisin + 1] as Vector3)) * 0.5)
	while out.size() > HIHNA_N:
		var lyhin := 1
		var ll := INF
		for i in range(1, out.size() - 1):
			var l := (out[i - 1] as Vector3).distance_to(out[i + 1])
			if l < ll:
				ll = l
				lyhin = i
		out.remove_at(lyhin)
	return PackedVector3Array(out)


func _rakenna(m: Dictionary, sul: RefCounted) -> Dictionary:
	var k: float = m.k
	var P: PackedVector3Array = m.runko
	var oR: Vector3 = m.olka_r
	var oL: Vector3 = m.olka_l
	var H: Vector3 = m.paa
	var lan: Vector3 = m.lantio
	var xc := (oR.x + oL.x) * 0.5
	var zc := lan.z
	var av := {}
	var otteet := {}
	var vapaa := {"w": 0.0}
	var ylos := Vector3.UP
	# Hihnan linja olkapään keskikohdalla ja olkapään profiili siinä: laki, etu- ja takareuna.
	var xs := xc + (oR.x - xc) * 0.72
	var laki := Vector3(xs, oR.y + 0.05 * k, oR.z)
	var ylin := -INF
	for p in P:
		if absf(p.x - xs) < 0.02 * k and p.y > ylin:
			ylin = p.y
			laki = Vector3(xs, p.y, p.z)
	var ol_etu := Vector3(xs, laki.y - 0.04 * k, _aari(P, 2, -1.0, Vector3(xs - 0.02 * k, laki.y - 0.055 * k, -9), Vector3(xs + 0.02 * k, laki.y - 0.025 * k, 9),
		oR.z - 0.075 * k) - 0.005)
	var ol_taka := Vector3(xs, laki.y - 0.04 * k, _aari(P, 2, 1.0, Vector3(xs - 0.02 * k, laki.y - 0.055 * k, -9), Vector3(xs + 0.02 * k, laki.y - 0.025 * k, 9),
		oR.z + 0.085 * k) + 0.005)
	laki.y += 0.005
	var paa_laki := H.y + 0.22 * k

	# --- Olalla (kuva 3) ---
	var kanta0 := Basis(Vector3(0, 0, 1), Vector3(-1, 0, 0), Vector3(0, -1, 0))  # piippu ylös, lipas oikealle, oikea kylki taakse
	var xb := xc + (oR.x - xc) * 0.92  # piipun linja diopterin korkeudella
	var yo := laki.y - 0.02 * k + LENKKI_Y.z  # ylempi kiinnike hieman olkapään lakea alempana
	var taka := _aari(P, 2, 1.0, Vector3(xb - 0.085, yo - 0.34, -9), Vector3(xb + 0.075, oR.y, 9), zc + 0.115 * k)
	var X_o := Transform3D(Basis(Vector3(0, 0, 1), KALLISTUS) * kanta0, Vector3(xb - 0.055, yo, taka + PUOLI + RAKO))
	var hy := oR.y - 0.16 * k  # nyrkki rintataskun korkeudella
	var rinta_z := _aari(P, 2, -1.0, Vector3(xs - 0.04 * k, hy - 0.05 * k, -9), Vector3(xs + 0.04 * k, hy + 0.05 * k, 9), zc - 0.12 * k)
	var Hk := Vector3(xs, hy, rinta_z - 0.05 * k)
	var pole_o := Vector3(oR.x + 0.1 * k, oR.y - 0.27 * k, X_o.origin.z - 0.075)  # kyynärpää takana lippaan edessä
	var hr_o := _kasi_otteessa("_r", "hihna", Hk, ylos, pole_o, Vector3(-1, 0, 0.4), m, sul, otteet)
	var F_o: Vector3 = X_o * LENKKI_Y
	var R_o: Vector3 = X_o * LENKKI_A
	var v1y := lan.y + 0.17 * k
	var v1 := Vector3(_aari(P, 0, 1.0, Vector3(-9, v1y - 0.025, zc - 0.1 * k), Vector3(9, v1y + 0.025, zc - 0.04 * k), xc + 0.15 * k) + 0.007, v1y, zc - 0.07 * k)
	var v2y := lan.y + 0.02 * k
	var v2 := Vector3(_aari(P, 0, 1.0, Vector3(-9, v2y - 0.025, zc - 0.02 * k), Vector3(9, v2y + 0.025, zc + 0.05 * k), xc + 0.17 * k) + 0.007, v2y, zc + 0.02 * k)
	av.olalla = {"ase": X_o, "hihna": _hihna([F_o, ol_taka, laki, ol_etu, Hk + ylos * 0.04, Hk - ylos * 0.045, v1, v2, R_o]), "_r": hr_o, "_l": vapaa}

	# --- Edessä (kuva 9) ---
	var kanta_e := Basis(Vector3(0, 0, -1), Vector3(1, 0, 0), Vector3(0, -1, 0))  # piippu ylös, lipas vasemmalle, oikea kylki eteen
	var ye := float(m.leuka) - JYVA_Z  # jyvä leuan kärjen tasalla
	var etu := _aari(P, 2, -1.0, Vector3(xc - 0.07, ye - 0.34, -9), Vector3(xc + 0.07, oR.y, 9), zc - 0.125 * k)
	var ze := minf(etu - PUOLI - 0.008, float(m.nena) - 0.02)  # hihna mahtuu kiväärin ja vartalon väliin; piippu nenän edessä
	var X_e := Transform3D(kanta_e, Vector3(xc + 0.055, ye, ze))
	var F_e: Vector3 = X_e * LENKKI_Y
	var R_e: Vector3 = X_e * LENKKI_A
	var ps: Vector3 = X_e * SUOJUS
	var hl_e := _kasi_otteessa("_l", "suojus", ps, ylos, Vector3(oL.x - 0.3 * k, ps.y, ze + 0.03), Vector3(0.3, 0, 1), m, sul, otteet, SUOJUS_R)
	var pp: Vector3 = X_e * PERA
	var hr_e := _kasi_otteessa("_r", "pera", pp, ylos, Vector3(oR.x + 0.25 * k, pp.y + 0.12, zc + 0.1), Vector3(-1, 0, 0.3), m, sul, otteet, PERA_R)
	av.edessa = {"ase": X_e, "hihna": _hihna([F_e, R_e]), "_r": hr_e, "_l": hl_e}
	# Vaihe 1: oikea käsi on hihnassa olkapään tasalla, hihnan yläosa vaakasuorassa leuan korkeudella.
	var hx := xc + 0.135 * k
	var r1z := _aari(P, 2, -1.0, Vector3(hx - 0.04, F_e.y - 0.12, -9), Vector3(hx + 0.04, F_e.y + 0.02, 9), zc - 0.09 * k)
	var H1 := Vector3(hx, F_e.y - 0.035, minf(r1z - 0.055 * k, F_e.z - 0.03))
	var hr_1 := _kasi_otteessa("_r", "hihna", H1, ylos, Vector3(oR.x + 0.2 * k, oR.y - 0.26 * k, zc), Vector3(-1, 0, 0.4), m, sul, otteet)
	av.eteen1 = {"ase": X_e, "hihna": _hihna([F_e, H1 + ylos * 0.04, H1 - ylos * 0.045, R_e]), "_r": hr_1, "_l": hl_e}
	var ohi := Transform3D(Basis(Vector3.UP, PI / 2.0) * kanta0, Vector3(oR.x + 0.21 * k, (yo + ye) * 0.5 + 0.03, zc - 0.02))

	# --- Selässä (kuva 4) ---
	var a := SELKA_KULMA
	var kanta_s := Basis(Vector3(0, 0, 1), -a) * kanta0
	var suunta := Vector3(sin(a), cos(a), 0)  # piipun suunta
	var keski_l := Vector3(0, -0.055, -0.19)  # piipun linjan keskikohta
	var keski := Vector3(xc + 0.025 * k, H.y + 0.07 * k - 0.5 * cos(a), 0)  # piipun suu korvan korkeudella
	var lipas := Vector3(cos(a), -sin(a), 0)
	var taka_s := maxf(_taka_janalla(P, keski - suunta * 0.52, keski + suunta * 0.3, 0.06, zc + 0.115 * k),
		_taka_janalla(P, keski + suunta * 0.03 + lipas * 0.045, keski + suunta * 0.03 + lipas * 0.26, 0.04, zc + 0.1 * k))
	var X_s := Transform3D(kanta_s, Vector3(keski.x, keski.y, taka_s + PUOLI + RAKO) - kanta_s * keski_l)
	var F_s: Vector3 = X_s * LENKKI_Y
	var R_s: Vector3 = X_s * LENKKI_A
	var vy := lan.y + 0.05 * k
	var vas := Vector3(_aari(P, 0, -1.0, Vector3(-9, vy - 0.025, zc - 0.03), Vector3(9, vy + 0.025, zc + 0.04), xc - 0.16 * k) - 0.007, vy, zc)
	var rinta: Array = []  # hihna rinnan poikki oikealta olalta vasemmalle kyljelle
	for t: float in [0.3, 0.6, 0.86]:
		var q := ol_etu.lerp(vas, t)
		q.z = _aari(P, 2, -1.0, Vector3(q.x - 0.025, q.y - 0.025, -9), Vector3(q.x + 0.025, q.y + 0.025, 9), zc - 0.11 * k) - 0.006
		rinta.append(q)
	var b1 := vas.lerp(R_s, 0.5)
	b1.z = _aari(P, 2, 1.0, Vector3(b1.x - 0.025, b1.y - 0.025, -9), Vector3(b1.x + 0.025, b1.y + 0.025, 9), zc + 0.1 * k) + 0.006
	var hihna_s: Array = [F_s, ol_taka, laki, ol_etu, rinta[0], rinta[1], rinta[2], vas, b1, R_s]
	av.selassa = {"ase": X_s, "hihna": _hihna(hihna_s), "_r": vapaa, "_l": vapaa}

	# --- Selkään vienti (kuva 10): ase pyöräytetään eteen, nostetaan hihnasta vasemman kautta selkään ---
	var etu_laaja := _aari(P, 2, -1.0, Vector3(xc - 0.22, lan.y - 0.32, -9), Vector3(xc + 0.22, oR.y, 9), zc - 0.13 * k)
	var F1 := Vector3(xc - 0.07 * k, float(m.leuka) - 0.03, etu_laaja - 0.16)
	var X_1 := _ase_suuntaan(Vector3(-0.25, 0.96, -0.1), Vector3.FORWARD, LENKKI_Y, F1)
	var R1p := F1 + Vector3(0.2 * k, 0, 0.01)
	var hl_1 := _kasi_otteessa("_l", "hihna", F1 + Vector3(0.035, 0, 0), Vector3.RIGHT, Vector3(oL.x - 0.12 * k, oL.y - 0.33 * k, zc - 0.05), Vector3(0, 0.5, 1), m, sul, otteet)
	var hr_s1 := _kasi_otteessa("_r", "hihna", R1p, Vector3.RIGHT, Vector3(oR.x + 0.12 * k, oR.y - 0.33 * k, zc - 0.05), Vector3(0, 0.5, 1), m, sul, otteet)
	var R_1: Vector3 = X_1 * LENKKI_A
	av.selka1 = {"ase": X_1, "hihna": _hihna([F1, R1p + Vector3(-0.045, 0, 0), R1p + Vector3(0.045, 0, 0), R1p.lerp(R_1, 0.5) + Vector3(0.03, 0, 0), R_1]),
		"_r": hr_s1, "_l": hl_1}
	# Vasen käsi vie ylemmän kiinnikkeen vasemman olkapään yläpuolelta pään taakse; oikea pitää hihnaa oikean olan edessä.
	var R2p := Vector3(xs, oR.y + 0.02 * k, ol_etu.z - 0.06 * k)
	var hr_2 := _kasi_otteessa("_r", "hihna", R2p, ylos, Vector3(oR.x + 0.16 * k, oR.y - 0.28 * k, zc + 0.02), Vector3(-1, 0, 0.4), m, sul, otteet)
	var F15 := Vector3(oL.x - 0.1 * k, H.y + 0.24 * k, H.z - 0.04 * k)
	var X_15 := _ase_suuntaan(Vector3(0.12, 0.98, -0.12), Vector3(-0.8, 0, -0.6), LENKKI_Y, F15)
	var hl_15 := _kasi_otteessa("_l", "hihna", F15 + Vector3(0.03, 0, 0), Vector3.RIGHT, Vector3(oL.x - 0.3 * k, oL.y + 0.05 * k, zc - 0.1), Vector3(0, 0.3, 1), m, sul, otteet)
	var R_15: Vector3 = X_15 * LENKKI_A
	av.selka2 = {"ase": X_15, "hihna": _hihna([F15, Vector3(xc + 0.05 * k, paa_laki + 0.05, H.z), Vector3(xs, H.y + 0.1 * k, H.z - 0.15 * k),
		R2p + ylos * 0.04, R2p - ylos * 0.045, rinta[1] + Vector3(0, 0, -0.03), Vector3(vas.x - 0.06, vas.y + 0.1, zc - 0.05), R_15]), "_r": hr_2, "_l": hl_15}
	var F2 := Vector3(xc - 0.04 * k, H.y + 0.2 * k, H.z + 0.16 * k)
	var X_2 := _ase_suuntaan(Vector3(0.36, 0.93, 0.0), Vector3(-0.3, 0, 0.95), LENKKI_Y, F2)
	X_2.origin.z = maxf(X_2.origin.z, X_s.origin.z)
	F2 = X_2 * LENKKI_Y
	var hl_2 := _kasi_otteessa("_l", "hihna", F2 + Vector3(-0.03, 0.01, 0), Vector3(1, 0, -0.3), Vector3(oL.x - 0.25 * k, oL.y + 0.25 * k, zc + 0.1), Vector3(0.2, 1, 0.2), m, sul, otteet)
	var R_2: Vector3 = X_2 * LENKKI_A
	av.selka3 = {"ase": X_2, "hihna": _hihna([F2, ol_taka, laki, R2p + ylos * 0.04, R2p - ylos * 0.045, rinta[1] + Vector3(0, 0, -0.02),
		Vector3(vas.x - 0.03, vas.y + 0.08, zc), R_2]), "_r": hr_2, "_l": hl_2}
	# Ase on selässä: oikea käsi oikaisee hihnan viemällä kättä sitä myöten alas, vasen käsi laskee sivukautta.
	var hsuunta := (vas - ol_etu).normalized()
	var c1: Vector3 = (rinta[0] as Vector3) + Vector3(0, 0, -0.045 * k)
	var hr_4 := _kasi_otteessa("_r", "hihna", c1, hsuunta, Vector3(oR.x + 0.2 * k, oR.y - 0.25 * k, zc), Vector3(0.3, 0.3, 1), m, sul, otteet)
	var hl_4 := _kasi_vapaa("_l", Vector3(oL.x - 0.3 * k, oL.y - 0.12 * k, zc + 0.02), Vector3(-1, -0.45, 0), Vector3(0, -1, 0.2), Vector3(oL.x - 0.2 * k, oL.y - 0.3 * k, zc + 0.3))
	av.selka4 = {"ase": X_s, "hihna": _hihna([F_s, ol_taka, laki, ol_etu, c1, rinta[1], rinta[2], vas, b1, R_s]), "_r": hr_4, "_l": hl_4}

	# --- Selästä olalle (kuva 11): oikea käsi hihnaan rinnan korkeudelta, vasen kohottaa perälevystä, oikea pyöräyttää ---
	var a1 := a - deg_to_rad(12.0)
	var kanta_p := Basis(Vector3(0, 0, 1), -a1) * kanta0
	var pera_s: Vector3 = X_s * PERALEVY
	var yletys: float = (float(sul._kasi["_l"].l1) + float(sul._kasi["_l"].l2)) * 0.97
	var pera_1 := Vector3(pera_s.x + 0.05, maxf(pera_s.y + 0.07, oL.y - yletys - 0.03 * k), pera_s.z)
	var X_p1 := Transform3D(kanta_p, pera_1 - kanta_p * PERALEVY)
	var F_p1: Vector3 = X_p1 * LENKKI_Y
	var R_p1: Vector3 = X_p1 * LENKKI_A
	var hl_p1 := _kasi_vapaa("_l", pera_1 + Vector3(-0.055 * k, 0.02, -0.035), Vector3(0.75, -0.5, 0.42), Vector3(0.35, 0.7, -0.6), Vector3(oL.x - 0.25 * k, oL.y - 0.3 * k, zc + 0.35))
	av.sol1 = {"ase": X_p1, "hihna": _hihna([F_p1, ol_taka, laki, ol_etu, c1, rinta[1], rinta[2], vas, b1, R_p1]), "_r": hr_4, "_l": hl_p1}
	# Oikea käsi nostaa hihnan pään yli (kyynärpää ylhäällä), ase kääntyy pystyyn oikean olan taakse; vasen tukee hihnan alaosaa.
	var X_p2 := Transform3D(kanta0, X_o.origin + Vector3(-0.015, 0.09, 0.0))
	var F_p2: Vector3 = X_p2 * LENKKI_Y
	var R_p2: Vector3 = X_p2 * LENKKI_A
	var Rp2 := Vector3(xs - 0.035 * k, paa_laki + 0.07, H.z - 0.02 * k)
	var hr_p2 := _kasi_otteessa("_r", "hihna", Rp2, Vector3(-0.35, -0.1, -0.93), Vector3(oR.x + 0.3 * k, H.y + 0.28 * k, zc + 0.02), Vector3(0, 1, 0), m, sul, otteet)
	var Lp2 := Vector3(vas.x - 0.035, vy + 0.07 * k, zc - 0.09 * k)
	var hl_p2 := _kasi_otteessa("_l", "hihna", Lp2, Vector3(-0.45, -0.6, 0.66), Vector3(oL.x - 0.18 * k, oL.y - 0.3 * k, zc + 0.2), Vector3(1, 0, 0.5), m, sul, otteet)
	var selka_keski := Vector3(xc, vy, _aari(P, 2, 1.0, Vector3(xc - 0.03, vy - 0.03, -9), Vector3(xc + 0.03, vy + 0.03, 9), zc + 0.1 * k) + 0.007)
	av.sol2 = {"ase": X_p2, "hihna": _hihna([F_p2, Rp2 + Vector3(0.02, 0, 0.05), Rp2 + Vector3(-0.02, 0, -0.045), Vector3(xc - 0.07 * k, oR.y, ol_etu.z - 0.07),
		Lp2 + Vector3(0.03, 0.04, -0.03), Lp2 - Vector3(0.03, 0.04, -0.03), vas, selka_keski, R_p2]), "_r": hr_p2, "_l": hl_p2}
	return {"av": av, "otteet": otteet, "ohi": ohi, "olat": {"_r": oR, "_l": oL, "y": oR.y}, "x0": m.x0}
