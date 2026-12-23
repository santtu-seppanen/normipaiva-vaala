extends RefCounted
## Osasto sulkeisjärjestyksessä: muodot (rivi, paririvi, jono, parijono), ojennus ja ojentautuminen, muodonmuutokset
## paikalla ja liikkeessä, kaarto, puolin askelin, tahtijuoksu, poistuminen ja järjestyminen. Lähde: Sulkeisjärjestysopas
## (Pääesikunta 2015) kohdat 2.4, 2.10–2.12 ja 2.14–2.17 (kuvat 7, 8, 23, 26 ja 34); tässä on vain oppaan kuvaamat asiat, ei
## tekstiä eikä kuvia. Yksittäisen sotilaan asennot ja askeleet: sulkeis.gd.
##
## Käyttö: var os := Osasto.new(sulkeiset); os.aseta("rivi", paikka, yaw); joka ruutu os.paivita(delta) (päivittää myös
## sotilaat). Sotilas 0 on suuntamies: rivin oikea sivusta, jonon kärki. Ensimmäinen puoliryhmä on indeksit 0..n/2-1.
##
## Paikat (muodon avaruus: -Z = rintamasuunta, +X = oikea, suuntamies origossa, väli V):
##   rivi (-iV, 0)   paririvi: toinen puoliryhmä ensimmäisen takana   jono (0, iV)   parijono: toinen puoliryhmä oikealla
## Rivimuoto on jonomuoto, kun käännytään oikeaan (ja päinvastoin vasempaan).
##
## Marssissa koko osasto kulkee yhtä rataa (suoria ja kaaria): rivin i paikka on kärjen paikka i väliä aiemmin, joten välit
## ja etäisyydet säilyvät, eikä kenenkään askel luista (sulkeis.gd lukitsee tukijalan maahan). Kaarrossa sisempi jono ottaa
## lyhyempiä askelia niin, että ulompi marssii täysin askelin, ja sisemmän jonon etäisyydet supistuvat (2.11).

const VALI := 0.88  # väli ja etäisyys (m): nyrkki yltää suoralla kädellä naapurin olkapäälle kauluksen viereen
## Suuntamiehen kaartoympyrän säde (m). Opas: "noin puoli metriä", ja suuntamies marssii puolin ja ulkomies täysin askelin.
## Näillä väleillä (VALI) puoli askelta ja täysi askel sopivat yhteen 0,88 m:n säteellä, ja puolen metrin säteellä sisäjonon
## etäisyys supistuisi 0,31 m:iin (miehet sisäkkäin). 0,8 m: suuntamiehen askel 0,48-kertainen, etäisyys 0,42 m.
const KAARTO_R := 0.8
const JUOKSU_ASKEL := 1.0
const NAUHA_T := 0.13  # ojentautumisen päättyminen etenee sotilaasta seuraavaan (s)
const OJ_T := 1.0  # ojentautumisessa kädet ovat ylhäällä vähintään näin kauan (s)
const OJ_KATSE := deg_to_rad(72.0)
const KATSE_KAARTO := deg_to_rad(55.0)
const SIVUUN_M := 0.9  # sivusiirtymä muodonmuutoksessa tehdään tällä matkalla (m)
const SIVUUN_VINO := 0.67  # rivin tai jonon jatkeeksi: viisto osuus alkaa vasta edellisen sotilaan ohitettua (väli > 0,4 m)
const SUORAAN_M := 0.35  # ja loppu kuljetaan suoraan (m)
const SIVUUN_LIIKE := 1.25  # liikkeessä tehtävä sivusiirtymä: osastoon verrattuna näin pitkällä matkalla (m)
const SIVUUN_KULMA := deg_to_rad(24.0)  # ja vartalo kääntyy enintään näin paljon menosuuntaan

signal valmis  # paikalla tehty muodonmuutos, poistuminen tai järjestyminen valmistui

var sul: Array = []
var n := 0
var puoli := 0
var muoto := "rivi"
var nurin := false  # täyskäännöksen jälkeen: suuntamies on muodon takana (jono) tai vasemmalla (rivi)
var kehys := Transform3D()  # suuntamiehen paikka ja rintamasuunta (sotilaiden vanhemman avaruus)
var vali := VALI
var askel := 0.0  # marssin askel (m), kaikilla sama

var _tyot: Array = []  # per sotilas: [[nimi, arg...], ...]
var _kesken: Array = []  # per sotilas: käynnissä oleva työ tai []
var _tyossa := false
var _t := 0.0
var _oj := {}  # ojentautuminen: {"t", "vaihe", "ylos": [bool]}
# Ohjattu marssi
var _ohjattu := false
var _rata: Array = []  # [{"u0", "pit", "p", "yaw", "kaarre" (0 suora, +1 vasempaan, -1 oikeaan), "xp", "r"}]
var _u := 0.0  # kärjen matka radalla
var _g := 1.0  # yhteinen askelkerroin (0,5 = puolin askelin)
var _g_kohde := 1.0
var _g_iskulla := -1.0  # asetetaan seuraavalla vasemman jalan askeleella
var _vasen_ed := 0
var _x: Array = []  # sotilaan sivupaikka ja etäisyys kärjestä radalla
var _z: Array = []
var _mukana: Array = []
var _vaihto := {}  # muodonmuutos liikkeessä
var _kaarto := {}  # käynnissä oleva kaarto: {"suunta", "loppu": u}
var _kaarto_tulossa := {}


func _init(sulkeiset: Array, opts := {}) -> void:
	sul = sulkeiset
	n = sul.size()
	puoli = (n + 1) / 2
	vali = float(opts.get("vali", VALI))
	askel = float(opts.get("askel", 0.0))
	for i in n:
		_tyot.append([])
		_kesken.append([])
		_x.append(0.0)
		_z.append(0.0)
		_mukana.append(false)
		var s: RefCounted = sul[i]
		if askel > 0.0:
			s.askel = askel
		s.juoksuaskel = JUOKSU_ASKEL
		s.ohjaus = _ohjaa.bind(i)


# --- Muodot -----------------------------------------------------------------------------------------------------------

## Sotilaan i paikka muodossa (muodon avaruus).
func paikka(i: int, m := "") -> Vector3:
	var p := _paikka(i, m if m != "" else muoto)
	return -p if nurin else p


func _paikka(i: int, mu: String) -> Vector3:
	match mu:
		"rivi":
			return Vector3(-i * vali, 0, 0)
		"paririvi":
			return Vector3(-(i % puoli) * vali, 0, (i / puoli) * vali)
		"jono":
			return Vector3(0, 0, i * vali)
		"parijono":
			return Vector3((i / puoli) * vali, 0, (i % puoli) * vali)
	return Vector3.ZERO


## Osasto heti muotoon: suuntamies paikassa p, rintamasuunta yaw.
func aseta(m: String, p: Vector3, yaw: float) -> void:
	muoto = m
	nurin = false
	kehys = Transform3D(Basis(Vector3.UP, yaw), p)
	for i in n:
		sul[i].ch.position = kehys * paikka(i)
		sul[i].ch.rotation.y = yaw


func rivimuoto() -> bool:
	return muoto in ["rivi", "paririvi"]


## Onko koko osasto paikallaan ja työt tehty.
func levossa() -> bool:
	if _tyossa or not _oj.is_empty():
		return false
	for s: RefCounted in sul:
		if not s.tila in ["asento", "lepo"] or s.liikkeessa():
			return false
	return true


## Marssiiko tai juokseeko osasto yhdessä. Muodon vaihto, poistuminen ja järjestyminen eivät ole tätä: niissä jokainen kävelee
## omaa polkuaan, ja osasto on valmis vasta, kun levossa().
func liikkeella() -> bool:
	return not _tyossa and sul[0].tila in ["mars", "juoksu"]


## Lukee kehyksen suuntamiehen nykyisestä paikasta. Kutsu, kun osasto on pysähtynyt tai kääntynyt itse (sotilaiden omat
## käännökset): m = uusi muoto.
func paivita_kehys(m := "") -> void:
	if m != "":
		muoto = m
	var c: Node3D = sul[0].ch
	kehys = Transform3D(Basis(Vector3.UP, c.rotation.y), c.position)


## Koko osaston käännös paikalla (sotilaat kääntyvät itse): "oik", "vas" tai "taakse". Rivi on oikeaan käännyttäessä jono ja
## vasempaan käännyttäessä jono nurin päin (suuntamies viimeisenä); jonosta päinvastoin.
func kaannetty(mv: String) -> void:
	if mv == "taakse":
		nurin = not nurin
		return
	if rivimuoto() != (mv == "oik"):
		nurin = not nurin
	muoto = {"rivi": "jono", "paririvi": "parijono", "jono": "rivi", "parijono": "paririvi"}[muoto]


## Kärjen (etummaisen rivin) etäisyys suuntamiehestä radalla: 0, kun suuntamies on kärjessä.
func _karki() -> float:
	var zmin := 0.0
	for i in n:
		if _mukana[i]:
			zmin = minf(zmin, float(_z[i]))
	return -zmin


## Etummaisen sotilaan paikka (vanhemman avaruus).
func karjen_paikka() -> Vector3:
	var paras: Vector3 = sul[0].ch.position
	var y: float = sul[0].ch.rotation.y
	var eteen := Vector3(-sin(y), 0, -cos(y))
	for s: RefCounted in sul:
		if (s.ch.position as Vector3).dot(eteen) > paras.dot(eteen):
			paras = s.ch.position
	return paras


func keskipaikka() -> Vector3:
	var c := Vector3.ZERO
	for s: RefCounted in sul:
		c += s.ch.position
	return c / float(maxi(n, 1))


# --- Ojennus (2.4) ------------------------------------------------------------------------------------------------------

## Sotilaan i osuus ojennuksesta: [tapa, katseen suunta (+1 vasen, -1 oikea, 0 eteen), naapuri, jota mitataan].
func osuus(i: int) -> Array:
	var r := i % puoli if muoto in ["paririvi", "parijono"] else i
	var toinen := i >= puoli and muoto in ["paririvi", "parijono"]
	match muoto:
		"rivi", "paririvi":
			var viimeinen := (puoli if muoto == "paririvi" else n) - 1
			if not toinen:
				var katse := 0.0 if r == 0 else -1.0
				return ["paa", katse, -1] if r >= viimeinen or i + 1 >= n else ["nyrkki", katse, i + 1]
			return ["kammen", 0.0, i - puoli] if r == 0 else ["paa", -1.0, -1]
		"jono", "parijono":
			if not toinen:
				return ["paa", 0.0, -1] if r == 0 else ["kammen", 0.0, i - 1]
			return ["nyrkki", 1.0, i - puoli] if r == 0 else ["paa", 1.0, -1]
	return ["paa", 0.0, -1]


## OJENNUS sotilaalle i.
func ojennus_yksi(i: int) -> void:
	var o := osuus(i)
	var s: RefCounted = sul[i]
	var kohde: Variant = null
	if int(o[2]) >= 0:
		kohde = _olka_kohde(i, int(o[2])) if String(o[0]) == "nyrkki" else _lapa_kohde(i, int(o[2]))
	s.ojennus(String(o[0]), float(o[1]), kohde)
	_paikalleen(i)


func ojennus() -> void:
	for i in n:
		ojennus_yksi(i)


func katse_eteen() -> void:
	for s: RefCounted in sul:
		s.katse_eteen()


## Jalkoja siirretään lyhyin liikkein omalle paikalle muodossa.
func _paikalleen(i: int) -> void:
	if i == 0:
		return
	var s: RefCounted = sul[i]
	if s.tila != "asento" or s.liikkeessa():
		return
	var v: Vector3 = s.ch.transform.affine_inverse() * (kehys * paikka(i))
	v.y = 0.0
	if v.length() > 0.012 and v.length() < 0.4:
		s.siirry(v)


## Nyrkin kohde: naapurin olkapään päällä kauluksen vieressä (hahmon i avaruus).
func _olka_kohde(i: int, j: int) -> Vector3:
	var c: Node3D = sul[i].ch
	var nb: Node3D = sul[j].ch
	var o: Vector3 = nb.bone_position("upperarm_r" if (c.transform.affine_inverse() * nb.position).x < 0.0 else "upperarm_l")
	return (kehys * Transform3D(Basis(), paikka(i))).affine_inverse() * (kehys * (paikka(j) + o + Vector3(0, 0.085, 0)))


## Kämmenen kohde: edessä seisovan vasen lapa.
func _lapa_kohde(i: int, j: int) -> Vector3:
	var o: Vector3 = sul[j].ch.bone_position("upperarm_l")
	return (kehys * Transform3D(Basis(), paikka(i))).affine_inverse() * (kehys * (paikka(j) + Vector3(o.x * 0.55, o.y - 0.05, o.z + 0.105)))


## Ojentautuminen ilman käskyä (2.4.3): paikoillaan olevat aloittavat heti, muut paikalle päästyään; suuntamies päättää sen ja
## kädet laskevat nauhamaisesti. Suuntamies katsoo muotoon päin.
func ojentaudu() -> void:
	_oj = {"t": 0.0, "vaihe": 0, "ylos": [], "kaikki": -1.0}
	for i in n:
		(_oj.ylos as Array).append(false)


func _ojentautuminen(delta: float) -> void:
	_oj.t = float(_oj.t) + delta
	if int(_oj.vaihe) == 0:
		var kaikki := true
		for i in n:
			if _oj.ylos[i]:
				continue
			var s: RefCounted = sul[i]
			if (_tyot[i] as Array).is_empty() and (_kesken[i] as Array).is_empty() and s.tila == "asento" and not s.liikkeessa():
				_oj.ylos[i] = true
				ojennus_yksi(i)
				if i == 0:
					s.katse(OJ_KATSE if rivimuoto() else -OJ_KATSE * 1.2)  # riviin vasempaan, jonoon taakse oikealle
			else:
				kaikki = false
		if kaikki:
			if float(_oj.kaikki) < 0.0:
				_oj.kaikki = _oj.t
			elif float(_oj.t) - float(_oj.kaikki) >= OJ_T:
				_oj.vaihe = 1
				_oj.t = 0.0
		return
	# Kädet alas ja päät eteen suuntamiehestä alkaen sivulle ja taakse.
	var jaljella := false
	for i in n:
		var p := paikka(i)
		var jarj := roundi((absf(p.x) + absf(p.z)) / vali)
		if _oj.ylos[i]:
			if float(_oj.t) >= jarj * NAUHA_T:
				_oj.ylos[i] = false
				sul[i].katse_eteen()
			else:
				jaljella = true
	if not jaljella and not _ele_kesken():
		_oj = {}



func _ele_kesken() -> bool:
	for s: RefCounted in sul:
		if s.ele_kesken():
			return true
	return false


# --- Paikalla: muodonmuutokset, siirtyminen, poistuminen, järjestyminen ----------------------------------------------------

## Muodonmuutos paikalla (2.16): RIVIIN / PARIRIVIIN / JONOON / PARIJONOON – MARS. Ensimmäinen puoliryhmä pysyy paikallaan ja
## ojentautuu, toinen siirtyy tahtimarssia; lopuksi ojentaudutaan.
func muutos(uusi: String) -> void:
	if uusi == muoto or nurin or not levossa():
		return
	paivita_kehys()
	var vanha := muoto
	var a := {}
	for i in range(puoli, n):
		a[i] = paikka(i, vanha)
	muoto = uusi
	for i in range(puoli, n):
		var p0: Vector3 = a[i]
		var p1 := paikka(i)
		var tyo: Array = []
		match [vanha, uusi]:
			["rivi", "paririvi"]:  # käännös oikealle taakse (suoraan oikealla on edellinen sotilas), ensimmäisen puoliryhmän taakse
				tyo = [["kaannos", -PI * 0.5 - atan2(vali, SIVUUN_M)], ["polku", [p0 + Vector3(SIVUUN_M, 0, vali), p1]], ["suuntaan"]]
			["paririvi", "rivi"]:
				tyo = [["kaannos", PI * 0.5], ["polku", [Vector3(p1.x + SUORAAN_M + SIVUUN_VINO, 0, p0.z), Vector3(p1.x + SUORAAN_M, 0, p1.z), p1]], ["suuntaan"]]
			["jono", "parijono"]:  # etuoikeaan ensimmäisen puoliryhmän rinnalle
				tyo = [["kaannos", -atan2(vali, SIVUUN_M)], ["polku", [p0 + Vector3(vali, 0, -SIVUUN_M), p1]], ["suuntaan"]]
			["parijono", "jono"]:  # täyskäännös, marssi ensimmäisen puoliryhmän jatkeeksi, täyskäännös
				tyo = [["kaannos", PI], ["polku", [Vector3(p0.x, 0, p1.z - SUORAAN_M - SIVUUN_VINO), Vector3(p1.x, 0, p1.z - SUORAAN_M), p1]], ["suuntaan"]]
			_:
				tyo = []
		_tyot[i] = tyo
	_tyossa = true
	ojentaudu()


## Siirtyminen eteen (2.12): N ASKELTA – MARS.
func siirry_askelia(maara: int) -> void:
	for s: RefCounted in sul:
		s.askelia(maara)


## TAAKSE – POISTU (2.15): käännös vasemman kautta, juosten kymmenen askeleen päähän, käännös komentajaan päin, asennon kautta
## lepoon. hajonta: osa jää askeleen lähemmäs, jotta osasto ei ole poistuttuaan muodossa.
func poistu(askelia := 10) -> void:
	if not levossa():
		return
	for i in n:
		_tyot[i] = [["odota", 0.03 * float((i * 5) % 7)], ["kaannos", PI], ["juoksu", askelia - (i * 3) % 4], ["kaannos", PI], ["lepo"]]
	_tyossa = true


## (RIVIIN / PARIRIVIIN / JONOON / PARIJONOON) – JÄRJESTY: kaikki tahtimarssia paikoilleen, suuntamies kohtaan p rintamasuunta
## yaw, muut ojentautuvat hänestä.
func jarjesty(m: String, p: Vector3, yaw: float) -> void:
	muoto = m
	nurin = false
	kehys = Transform3D(Basis(Vector3.UP, yaw), p)
	for i in n:
		var kohde := kehys * paikka(i)
		var suora := kehys * (paikka(i) + Vector3(0, 0, 1.6))
		# Rivimuotoon tullaan takaa rintamasuuntaan: viimeiset puolitoista metriä suoraan omalle paikalle.
		_tyot[i] = [["odota", 0.04 * float((i * 3) % 5)], ["asento"], ["polku_v", [suora, kohde]]]
	_tyossa = true
	ojentaudu()


func _tyo_aloita(i: int, t: Array) -> void:
	var s: RefCounted = sul[i]
	match String(t[0]):
		"kaannos":
			s.kaannos(float(t[1]))
		"suuntaan":
			# Rintamasuuntaan sieltä, mihin polun loppu jäi; lähes täysi käännös aina vasemman kautta (2.3).
			var a := wrapf(kehys.basis.get_euler().y - s.ch.rotation.y, -PI, PI)
			if a < -PI * 0.75:
				a += TAU
			if absf(a) > 0.01:
				s.kaannos(a)
		"polku", "polku_v":
			var pts := PackedVector3Array()
			for q: Vector3 in t[1]:
				var w: Vector3 = kehys * q if String(t[0]) == "polku" else q
				w.y = s.ch.position.y
				pts.append(w)
			s.mars_polku(pts, true)
		"juoksu":
			s.juoksuun()
		"lepo":
			s.lepo()
		"asento":
			s.asento()
		"odota":
			t[1] = float(t[1]) + _t


func _tyo_valmis(i: int, t: Array) -> bool:
	var s: RefCounted = sul[i]
	match String(t[0]):
		"odota":
			return _t >= float(t[1])
		"juoksu":
			# Neljä viimeistä askelta ovat hidastus ja oikean jalan tuonti viereen (sulkeis.gd seis).
			if s.tila == "juoksu" and String(s._jx.tavoite) == "juoksu" and int(s.vasen_n) + int(s.oikea_n) >= int(t[1]) - 5:
				s.seis()
			return s.tila == "asento" and not s.liikkeessa()
		"lepo":
			return s.tila == "lepo" and not s.liikkeessa()
	return s.tila == "asento" and not s.liikkeessa()


func _tyot_paivita() -> void:
	var jaljella := false
	for i in n:
		var k: Array = _kesken[i]
		if not k.is_empty():
			if not _tyo_valmis(i, k):
				jaljella = true
				continue
			_kesken[i] = []
		if not (_tyot[i] as Array).is_empty():
			var t: Array = (_tyot[i] as Array).pop_front()
			_kesken[i] = t
			_tyo_aloita(i, t)
			jaljella = true
	if not jaljella:
		_tyossa = false
		valmis.emit()


# --- Marssi -------------------------------------------------------------------------------------------------------------

## TAHDISSA – MARS: kaikki yhtä aikaa.
func mars() -> void:
	_ohjattu = false
	for i in n:
		_mukana[i] = false
		sul[i].askelkerroin = 1.0
		sul[i].mars()


## OSASTO – SEIS (marssista tai juoksusta).
func seis() -> void:
	for s: RefCounted in sul:
		s.seis()


func juoksuun() -> void:
	if not liikkeella():
		_ohjattu = false
		for i in n:
			_mukana[i] = false
	for s: RefCounted in sul:
		s.juoksuun()


func kayntiin() -> void:
	for s: RefCounted in sul:
		s.kayntiin()


## KAARTO VASEMPAAN / OIKEAAN – MARS (suunta +1 / -1): alkaa eturivin seuraavasta vasemman jalan askeleesta. Kaarto päättyy
## ilman käskyä kulman täytyttyä, minkä jälkeen marssitaan puolin askelin, kunnes eteenpain().
func kaarto(suunta: float, kulma := PI * 0.5) -> void:
	_kaarto_tulossa = {"suunta": signf(suunta), "kulma": kulma}


## ETEEN – PÄIN: täysin askelin seuraavasta vasemman jalan askeleesta, katse eteen.
func eteenpain() -> void:
	_g_iskulla = 1.0
	_kaarto = {}
	for s: RefCounted in sul:
		s.katse(0.0)


## Onko kaarto käynnissä (eturivi kaarteessa) tai marssitaanko puolin askelin sen jälkeen.
func kaartamassa() -> bool:
	return not _kaarto_tulossa.is_empty() or not _kaarto.is_empty()


func puolin_askelin() -> bool:
	return _g_kohde < 0.99


## Onko muodonmuutos liikkeessä kesken.
func vaihtuu() -> bool:
	return not _vaihto.is_empty()


func ase_kesken() -> bool:
	for s: RefCounted in sul:
		if s.ase != null and s.ase.liikkuu():
			return true
	return false


## Ovatko kaikki rivit radan viimeisellä suoralla, siis kaikki kaarteensa kaartaneet (SEIS ja käännökset vasta sitten).
func suorassa() -> bool:
	if not _ohjattu:
		return true
	var u0: float = _rata[_rata.size() - 1].u0
	for i in n:
		if _rata.size() > 1 and _u - float(_z[i]) < u0:
			return false
	return _kaarto_tulossa.is_empty()


## Muodonmuutos liikkeessä (2.17): PARIJONOON – MARS (ensimmäinen puoliryhmä puolin askelin, toinen marssii sen oikealle
## puolelle) tai JONOON – MARS (oikeanpuoleinen jono puolin askelin, kunnes vasen on ohittanut sen).
func muutos_liikkeessa(uusi: String) -> void:
	if not _ohjattu or uusi == muoto or not uusi in ["jono", "parijono"] or not _vaihto.is_empty():
		return
	_vaihto = {"uusi": uusi, "alkoi": false}


func _ohjaa(_s: RefCounted, perus: float, i: int) -> bool:
	if _tyossa:
		return false
	if not _ohjattu:
		_aloita_ohjaus()
	if not _mukana[i]:
		# Sotilaan paikka radalla otetaan siitä, missä hän on lähtöaskeleen jälkeen; ihannepaikkaan siirrytään vähitellen.
		var c0: Node3D = sul[i].ch
		var q: Vector3 = Transform3D(Basis(Vector3.UP, float(_rata[0].yaw)), _rata[0].p as Vector3).affine_inverse() * c0.position
		_x[i] = q.x
		_z[i] = _u + q.z
		_mukana[i] = true
	if i == 0:
		_u += perus * _g
	var r := _radalla(_u - float(_z[i]))
	var osa: Dictionary = r[0]
	var s: float = r[1]
	var x: float = _x[i]
	var c: Node3D = sul[i].ch
	var yaw: float = osa.yaw
	var p: Vector3
	var oma := 1.0
	if float(osa.kaarre) == 0.0:
		p = (osa.p as Vector3) + Basis(Vector3.UP, yaw) * Vector3(x, 0, -s)
	else:
		var kulma := s / float(osa.r) * float(osa.kaarre)
		var napa: Vector3 = (osa.p as Vector3) + Basis(Vector3.UP, yaw) * Vector3(float(osa.xp), 0, 0)
		yaw += kulma
		p = napa + Basis(Vector3.UP, yaw) * Vector3(x - float(osa.xp), 0, 0)
		oma = absf(x - float(osa.xp)) / float(osa.r)
	if not _vaihto.is_empty() and _vaihto.has("kulma" + str(i)):
		yaw += float(_vaihto["kulma" + str(i)])
		oma += float(_vaihto.get("nopeus" + str(i), 0.0)) / maxf(_g, 0.1)
	c.position = Vector3(p.x, c.position.y, p.z)
	c.rotation.y = yaw
	sul[i].askelkerroin = clampf(_g * oma, 0.2, 1.15)
	return true


func _aloita_ohjaus() -> void:
	_ohjattu = true
	var c: Node3D = sul[0].ch
	_rata = [{"u0": 0.0, "pit": INF, "p": Vector3(c.position.x, 0, c.position.z), "yaw": c.rotation.y, "kaarre": 0.0}]
	_u = 0.0
	_g = 1.0
	_g_kohde = 1.0
	_g_iskulla = -1.0
	_vasen_ed = int(sul[0].vasen_n)
	_kaarto = {}
	_kaarto_tulossa = {}
	_vaihto = {}


## Radan osa ja matka sen alusta kohdassa u (ennen alkua: ensimmäinen suora jatkuu taaksepäin).
func _radalla(u: float) -> Array:
	for k in range(_rata.size() - 1, -1, -1):
		if u >= float(_rata[k].u0) or k == 0:
			return [_rata[k], u - float(_rata[k].u0)]
	return [_rata[0], u]


func _kaarto_alkaa() -> void:
	var su: float = _kaarto_tulossa.suunta
	var kulma: float = _kaarto_tulossa.kulma
	_kaarto_tulossa = {}
	var xmin := INF
	var xmax := -INF
	for i in n:
		xmin = minf(xmin, float(_x[i]))
		xmax = maxf(xmax, float(_x[i]))
	var viim: Dictionary = _rata[_rata.size() - 1]
	var uk := _u + _karki()  # kaarto alkaa etummaisen rivin kohdalta
	var s := uk - float(viim.u0)
	var p: Vector3 = (viim.p as Vector3) + Basis(Vector3.UP, float(viim.yaw)) * Vector3(0, 0, -s)
	# Säde, jolla marssitaan täysin askelin: uloin jono. Yhdessä jonossa kaikki kaartavat puolin askelin kuten suuntamies.
	var r := maxf(KAARTO_R + xmax - xmin, KAARTO_R * 2.0)
	var xp := xmin - KAARTO_R if su > 0.0 else xmax + KAARTO_R
	viim.pit = s
	var yaw: float = viim.yaw
	var kaari := {"u0": uk, "pit": r * kulma, "p": p, "yaw": yaw, "kaarre": su, "xp": xp, "r": r}
	_rata.append(kaari)
	var napa := p + Basis(Vector3.UP, yaw) * Vector3(xp, 0, 0)
	var yaw2 := yaw + su * kulma
	_rata.append({"u0": uk + r * kulma, "pit": INF, "p": napa + Basis(Vector3.UP, yaw2) * Vector3(-xp, 0, 0), "yaw": yaw2, "kaarre": 0.0})
	_kaarto = {"suunta": su, "loppu": uk + r * kulma}
	# Suuntamies on kaarron puoleinen: hän katsoo eturivin suuntaan ja muut eturivissä häneen.
	for i in n:
		if float(_z[i]) + _karki() < vali * 0.5:
			var sisin := absf(float(_x[i]) - xp) < KAARTO_R + vali * 0.5
			if muoto != "jono":
				sul[i].katse((-su if sisin else su) * KATSE_KAARTO)


## Sama askel kaikille: vaiheet eroavat lähdön ja juoksun jälkeen alle ruudun verran, mutta jos isku osuu eri ruuduille,
## pysähdys jää eri kohtaan (hitaalla koneella yli 10 cm). Tahdistus keskellä askelta, ettei yksikään isku jää väliin tai toistu.
func _tahdista() -> void:
	if OS.get_environment("SULKEIS_EI_TAHTIA") != "":
		return
	var c0: Node3D = sul[0].ch
	if sul[0].tila != "mars" or not (sul[0]._lahto as Dictionary).is_empty() or c0.current() != sul[0].MARSSI:
		return
	var pit: float = c0.anim_length(sul[0].MARSSI)
	var t0: float = c0.anim.current_animation_position
	var v := fposmod(t0 / pit, 0.5)
	if v < 0.12 or v > 0.38:
		return
	for i in range(1, n):
		var c: Node3D = sul[i].ch
		if sul[i].tila == "mars" and (sul[i]._lahto as Dictionary).is_empty() and c.current() == sul[i].MARSSI:
			var ero := absf(float(c.anim.current_animation_position) - t0)
			if ero > 0.001 and ero < pit * 0.1:
				c.anim.seek(t0, true)


func _marssi_paivita(delta: float) -> void:
	_tahdista()
	var s0: RefCounted = sul[0]
	var isku: bool = int(s0.vasen_n) != _vasen_ed
	_vasen_ed = int(s0.vasen_n)
	if isku:
		if _g_iskulla > 0.0:
			_g_kohde = _g_iskulla
			_g_iskulla = -1.0
		if not _kaarto_tulossa.is_empty():
			_kaarto_alkaa()
		if not _vaihto.is_empty() and not bool(_vaihto.alkoi):
			_vaihto.alkoi = true
			if _vaihto.uusi == "parijono":
				_g_kohde = 0.5
	if not _kaarto.is_empty() and _u + _karki() >= float(_kaarto.loppu) and _g_iskulla < 0.0 and _g_kohde > 0.9:
		_g_kohde = 0.5  # kaarron jälkeen puolin askelin, kunnes ETEEN – PÄIN
	_g = move_toward(_g, _g_kohde, delta * 1.6)
	# Ihannepaikkaan (väli ja etäisyys) vähitellen.
	if _vaihto.is_empty():
		for i in n:
			if _mukana[i] and i > 0:
				var p := paikka(i)
				_x[i] = move_toward(float(_x[i]), p.x + float(_x[0]), delta * 0.05)
				_z[i] = move_toward(float(_z[i]), p.z + float(_z[0]), delta * 0.05)
	elif bool(_vaihto.alkoi):
		_vaihto_paivita(delta)


func _vaihto_paivita(delta: float) -> void:
	var uusi := String(_vaihto.uusi)
	var v: float = (askel if askel > 0.0 else float(sul[0]._askel())) * float(sul[0].TAHTI) * 0.5  # suhteellinen nopeus: puolikas askel
	var kesken := false
	for i in range(puoli, n):
		var pk := paikka(i, uusi) + Vector3(float(_x[0]), 0, float(_z[0]))
		var z: float = _z[i]
		var x: float = _x[i]
		var alku := "x" + str(i)
		if not _vaihto.has(alku):
			_vaihto[alku] = x
			_vaihto["z" + str(i)] = z
		var su := signf(pk.z - z)
		var uz := move_toward(z, pk.z, v * delta)
		var ed_x := x
		if uusi == "parijono":  # ensin sivulle, sitten kärjen rinnalle
			x = lerpf(float(_vaihto[alku]), pk.x, smoothstep(0.0, 1.0, absf(uz - float(_vaihto["z" + str(i)])) / SIVUUN_LIIKE))
		else:  # ensin taakse, viimeisellä metrillä jonon jatkeeksi
			x = lerpf(pk.x, float(_vaihto[alku]), smoothstep(0.0, 1.0, absf(pk.z - uz) / SIVUUN_LIIKE))
		_z[i] = uz
		_x[i] = x
		var oma := maxf(_g * v * 2.0 - su * v, 0.1)  # sotilaan oma vauhti radan suuntaan
		var k_kohde := clampf(-atan2((x - ed_x) / maxf(delta, 0.0001), oma), -SIVUUN_KULMA, SIVUUN_KULMA) if uz != pk.z else 0.0
		_vaihto["kulma" + str(i)] = move_toward(float(_vaihto.get("kulma" + str(i), 0.0)), k_kohde, delta * 1.5)
		sul[i]._pros_pakko = 0.3  # tukijalka lukittuna maahan, vaikka askel olisi täysi: liike ei ole vartalon suuntainen
		_vaihto["nopeus" + str(i)] = -su * 0.5 if uz != pk.z else 0.0
		if uz != pk.z:
			kesken = true
	if not kesken:
		muoto = uusi
		_vaihto = {}
		_g_iskulla = 1.0


# --- Joka ruutu ---------------------------------------------------------------------------------------------------------

func paivita(delta: float) -> void:
	_t += delta
	if _ohjattu and not _tyossa:
		if liikkeella():
			_marssi_paivita(delta)
		elif sul[0].tila == "asento":
			_ohjattu = false
			_kaarto = {}
			_kaarto_tulossa = {}
			_vaihto = {}
			paivita_kehys()
	if _tyossa:
		_tyot_paivita()
	if not _oj.is_empty():
		_ojentautuminen(delta)
	for s: RefCounted in sul:
		s.paivita(delta)
