extends "res://scripts/kota_minigame.gd"
## Kivi pelaajan omassa kädessä (oma_kadet.gd): yhteinen pohja peleille, joissa kiviä poimitaan, katsotaan kädessä ja lasketaan
## paikalleen (kivet_game.gd rannalla, kiuas_game.gd savusaunassa). Kivi on kädessä sylinteriotteessa: kiven pisin akseli kämmenen
## poikki, sormet leveyden ympäri. Ote sovitetaan jokaisen kiven verkkoon, vartalo nojaa niin, että käsi yltää, kyynärpään suunta
## tulee avainasennoista ja katse voi seurata kättä. Arvot on haettu testillä (tools/testit/kivet_peli.tscn --osa=kadet --haku,
## --osa=kattavuus ja --osa=kalibrointi) niin, että nivelet pysyvät rajoissa (docs/nivelet.md).
## Pelin kehys: origo = pelaajan paikka maassa tai lattialla, +Z eteen, -X = pelaajan oikea.

const Kivi := preload("res://scripts/kiuaskivi.gd")
const Ote := preload("res://scripts/ote.gd")

const HARTIA := Vector3(0.17, -0.21, 0.07)  # oikea hartia silmästä katseen kehyksessä (-Z eteen, +X oikealle)
const LEPO_VASEN := 0.44  # vapaa käsi roikkuu näin kaukana vasemman hartian alla (m)
const TUKI_SADE := 0.3  # vapaa käsi enintään näin kaukana pelaajan paikasta vaakatasossa (kivet ja kalusteet ovat kauempana)
const NOJA_YLI := 0.25  # nojaus tähtää näin paljon kohteen yläpuolelle: silmä ei painu kohteeseen asti
const NOJA_MAX := 0.75  # nojauksen pisin matka (m)
## Käden asennot: otteen kehys (ote.gd: +Y peukalon puoli, +Z kämmenestä poispäin, -X sormien suunta) katseen kehyksessä.
## Sormet eteen = X taakse; perusasennot ovat kiertoja sormien akselin ympäri.
const B_ALAS := Basis(Vector3(0, 0, 1), Vector3(-1, 0, 0), Vector3(0, -1, 0))  # kämmen alas
const B_PYSTY := Basis(Vector3(0, 0, 1), Vector3(0, 1, 0), Vector3(-1, 0, 0))  # peukalo ylös, kämmen vasemmalle
const B_YLOS := Basis(Vector3(0, 0, 1), Vector3(1, 0, 0), Vector3(0, 1, 0))  # kämmen ylös, kivi kämmenellä
const B_ROIKKUU := Basis(Vector3(0, 1, 0), Vector3(0, 0, -1), Vector3(-1, 0, 0))  # sormet alas, peukalo eteen, kämmen reittä kohti
const UPOTUS := 0.86  # kiven keskipiste hiekalla: puolikorkeus * tämä (kivi on hieman hiekan sisässä)
const AKSELI_MIN := 0.027  # liuskeen otteen akseli vähintään näin korkealla alustasta (m)
const LIUSKE_KULMA := 0.003  # liuskeen kulmat saavat jäädä näin paljon otteen sylinterin ulkopuolelle (m)
const KAMMEN_VARA := 0.004  # pyöreä kivi näin paljon sylinterin akselia lähempänä kämmentä (m)
const KALLISTUS := 0.2  # käsi kiertyy näin paljon kiven pitkän akselin ympäri ranteen puolelle: sormenpäät ja kämmenen tyvi jäävät
# yhtä korkealle eivätkä painu alustaan (kivet_peli --osa=kalibrointi)
const KIVEN_KIERTO := 0.3  # kiven pitkä akseli alustalla: kohtisuoraan hartian säteeseen + tämä (rad) ± KIERTO_VARA
const KIERTO_VARA := 0.45  # tartunta on nivelrajoissa kierroilla -0,3..+0,9 (kivet_peli --osa=kattavuus --haku)
const ULOTTUMA := 0.88  # osuus käsivarren mitasta, jonka päähän vartalo nojaa (käsi ei ojennu suoraksi)
const AUKI := 0.78  # sormien koukistus, kun kivi lepää kämmenellä (1 = puristus)
const KATSE_IKKUNA := Vector2(0.2, 0.12)  # katse kääntyy seuratessa vain niin paljon, että kohde on näin lähellä ruudun keskustaa (rad)

var silma := Vector3(0.0, 0.85, -0.05)  # silmä pystyasennossa ennen nojausta
var kestot := {}  # vaiheiden kestot (s): vaihe -> kesto
var _kivet: Array = []  # {n, laji, iso, tila, paikka, f (otteen kääntö), kal (otteen kallistus), r ja yc (otteen sylinteri)}
var _kasi := -1  # kädessä tai käden kohteena
var _vaihe := "vapaa"
var _vt := 0.0
var _v := Transform3D()  # kiven asento otteen kehyksessä (käsi seuraa tätä)
var _v0 := Transform3D()
var _otteet := {}  # säde (mm) -> oma_kadet.gd ote
## Avainasennot: [paikka silmästä katseen kehyksessä, kierto (UP), nyökkäys (RIGHT), kallistus (BACK), perusasento, kyynärpään
## suunta]. Kulmat ja kyynärpäät on haettu testillä (kivet_peli.tscn --osa=kadet --haku --paikat) niin, että nivelet pysyvät
## rajoissa eikä käsivarsi paina vartaloon. Aliluokka lisää omansa.
var avaimet := {
	"lepo": [Vector3(0.27, -0.6, -0.1), 0.0, 0.9, 0.0, B_ROIKKUU, Vector3(0.2, -0.5, 1.0)],  # käsi roikkuu lantion vieressä (--osa=lepo)
	"tartu": [Vector3.ZERO, 0.0, 0.0, 0.0, B_ALAS, Vector3(1.0, 0.6, 0.1)],
	"keski": [Vector3(0.11, -0.4, -0.34), 0.0, -0.2, 0.25, B_PYSTY, Vector3(0.6, -0.8, 0.2)],
	"tutki": [Vector3(0.17, -0.3, -0.3), 0.35, 0.5, 0.25, B_YLOS, Vector3(0.0, -1.0, 0.3)],
}
var ky_testi := Vector3.ZERO  # testi: kyynärpään suunta ohi vaiheen oman
var kallistus_testi := -1.0  # testin haku: pakotettu otteen kallistus
var kumarrus_alku := 0.15  # vartalon kumarrus pystyasennossa
var kumarrus_kerroin := 2.6  # kumarruksen lisäys silmän laskiessa metrin
var _sormet := 0.35
var _ky := Vector3(0.6, -0.8, 0.2)  # kyynärpään suunta nyt (liukuu asennon mukaan)
var _nojaus := Vector3.ZERO
var _seurattu := Vector2.ZERO  # katseen automaattinen osa (yaw, pitch): puretaan, kun seurattava loppuu
var _katse_p := Vector3.INF  # viimeksi seurattu kohta
var _katse_pito := 0.0  # katse viipyy siinä näin kauan (s)


## Pelaajan omat kädet (kutsu _start:ssa). kallistus = selän suurin kallistus eteen (rad).
func _kadet_alku(kallistus: float) -> void:
	_omat = OmaKadet.new(self)
	# Olkavarsi kiertyy akselinsa ympäri kyynärpään saranan mukaan (character.gd ik_sarana): ilman tätä olkavarren kierto tulee
	# Idle-asennosta lyhintä kaarta pitkin ja on eteen kurottaessa n. 90° eli nivelrajalla, kyynärpään suunnasta riippumatta.
	_omat.hahmo.ik_sarana = {"kasi_r": 1.0, "kasi_l": 1.0}
	_omat.kallistus_max = kallistus
	_omat.kaanto = 1.0  # koko vartalo kääntyy sinne, minne katsotaan ja kurotetaan
	_v = _avain("lepo")


## Kivi pelin kirjanpitoon: ote sovitetaan kiven verkkoon. Palauttaa kiven numeron.
func _kirjaa_kivi(n: Node3D, tila: String) -> int:
	var sovitus := _sovita_ote(n)
	_kivet.append({"n": n, "laji": n.get_meta("laji"), "iso": n.get_meta("iso"), "tila": tila, "paikka": -1, "f": false, "kal": 0.0, "r": sovitus.x,
		"yc": sovitus.y})
	if tila != "sangossa" and _omat != null:
		_ote(_kivet.size() - 1)  # ote lasketaan valmiiksi, ettei peli nytkähdä ensimmäisellä tartunnalla
	return _kivet.size() - 1


func kadessa() -> Dictionary:
	return {} if _kasi < 0 else {"i": _kasi, "laji": _kivet[_kasi].laji, "iso": _kivet[_kasi].iso}


func vaihe() -> String:
	return _vaihe


## Oikean hartian paikka, kun pelaaja katsoo kohti pistettä p (vartalo kääntyy katseen mukana).
func _hartia_kohti(p: Vector3) -> Vector3:
	return silma + Basis(Vector3.UP, PI + atan2(p.x, p.z)) * HARTIA


## Kiven pitkän akselin suunta (kierto Y:n ympäri) paikassa p niin, että käsi tulee kiven päälle sormet hartiasta poispäin ja
## ranne ja kyynärpää pysyvät rajoissa: poikittain oikeasta hartiasta katsoen + KIVEN_KIERTO. Vaihteluksi enintään ± KIERTO_VARA.
func kiven_suunta(p: Vector3) -> float:
	var sade := p - _hartia_kohti(p)
	return atan2(sade.x, sade.z) + KIVEN_KIERTO


# --- Ote ja asennot -----------------------------------------------------------------------

## Otteen sylinteri kivelle: Vector2(säde, akselin korkeus kiven keskipisteestä). Sylinteri on kiven pitkän akselin suuntainen ja
## sovitetaan kiven verkon pisteisiin käden kohdalta (±4 cm), joten sormet eivät mene kiven sisään.
## - Pyöreä kivi: kiven yläpinta lähellä sylinterin yläreunaa (kämmen kiveä vasten); sylinterin ja kiven korkeuden erotuksesta
##   neljännes jää kämmenen alle, loput kiven alle, etteivät sormenpäät jää kiven alapuolelle irti.
## - Litteä laatta (liuske): sormet ja peukalo pitävät sitä reunoista ja kämmen jää kaarelle sen päälle. Akseli on laatan keskellä
##   tai vähintään AKSELI_MIN alustan pinnasta, kun laatta on hiekalla: muuten sormenpäät ja peukalo kiertyisivät ohuen laatan alle
##   hiekan sisään. Laatan terävät kulmat saavat jäädä LIUSKE_KULMA verran sylinterin ulkopuolelle (sormen pehmeä osa joustaa).
## Säde 2 mm välein: sama ote usealle kivelle.
static func _sovita_ote(n: Node3D) -> Vector2:
	var puoli: Vector3 = n.get_meta("puoli")
	var liuske: bool = n.get_meta("laji") == "liuske"
	var viipale: Array[Vector2] = []
	var ylin := -INF
	var alin := INF
	for p: Vector3 in Kivi.pisteet(n):
		if absf(p.x) > 0.04:
			continue
		viipale.append(Vector2(p.z, p.y))
		alin = minf(alin, p.y)
		if liuske or absf(p.z) < 0.025:
			ylin = maxf(ylin, p.y)
	var r := maxf(puoli.y, puoli.z)
	if viipale.is_empty():
		return Vector2(ceili(r * 500.0) * 0.002, 0.0)
	var yc := 0.0
	for kierros in 5:
		if liuske:
			yc = maxf((ylin + alin) * 0.5, AKSELI_MIN - puoli.y * UPOTUS)
		else:
			yc = ylin - r + maxf(2.0 * r - (ylin - alin), 0.0) * 0.25
		r = 0.0
		for q: Vector2 in viipale:
			r = maxf(r, q.distance_to(Vector2(0, yc)))
	if liuske:
		r -= LIUSKE_KULMA
	return Vector2(roundi((r + 0.0005) * 500.0) * 0.002, yc)


## Kiven ote (ote.gd, sylinteri kämmenen poikki).
func _ote(i: int) -> Dictionary:
	var mm := roundi(float(_kivet[i].r) * 1000.0)
	if not _otteet.has(mm):
		_otteet[mm] = _omat.ote("_r", mm / 1000.0, Vector3.ZERO, 0.0, OmaKadet.KYYNAR, 0.2)
	return _otteet[mm]


## Kiven asento otteen kehyksessä (ote.gd solve: +Y peukalon puoli, +Z kämmenestä poispäin, -X sormien suunta). Kiven pisin akseli
## on kämmenen poikki sylinterin akselin suuntaan, ja akseli on kivessä korkeudella yc (_sovita_ote). Kivi voi olla käännetty puoli
## kierrosta (f), ja käsi on kiertynyt kiven pitkän akselin ympäri (kal).
func _kivi_otteessa(i: int) -> Transform3D:
	# Kämmenen iho jää sylinteriotteessa vajaan sentin sylinterin pinnasta: pyöreä kivi tuodaan KAMMEN_VARA lähemmäs kämmentä.
	var vara := 0.0 if _kivet[i].laji == "liuske" else KAMMEN_VARA
	var kivi := Transform3D(Basis(Vector3(0, 1, 0), Vector3(0, 0, -1), Vector3(-1, 0, 0)), Vector3(0, 0, float(_kivet[i].yc) - vara))
	var kaanto := Transform3D(Basis(Vector3.UP, PI), Vector3.ZERO) if _kivet[i].f else Transform3D()
	return Transform3D(Basis(Vector3.UP, -(kallistus_testi if kallistus_testi >= 0.0 else float(_kivet[i].kal))), Vector3.ZERO) * kivi * kaanto


func _katse() -> Basis:
	return _omat.katse()


static func _kulmat_b(a: Array) -> Basis:
	return Basis(Vector3.UP, a[1]) * Basis(Vector3.RIGHT, a[2]) * Basis(Vector3.BACK, a[3]) * (a[4] as Basis)


## Avainasento otteen kehykselle pelin kehyksessä. Aliluokka lisää asennot, jotka ovat kiinni maailmassa (sanko, kiuas).
func _avain(nimi: String) -> Transform3D:
	var k := _katse()
	var a: Array = avaimet[nimi]
	var p: Vector3 = a[0]
	if nimi == "tutki":
		p += Vector3(0, 0.004 * sin(_t * 1.7), 0)
	return Transform3D(k * _kulmat_b(a), eye + k * p)


## Vaakakehys, jonka -Z osoittaa oikeasta hartiasta kohti pistettä p: käden luonteva suunta, kun kurotetaan sivulle.
func _kohti(p: Vector3) -> Basis:
	var d := p - (eye + _katse() * HARTIA)
	return Basis(Vector3.UP, atan2(-d.x, -d.z))


static func _sekoita(a: Transform3D, b: Transform3D, e: float) -> Transform3D:
	var qa := a.basis.orthonormalized().get_rotation_quaternion()
	var qb := b.basis.orthonormalized().get_rotation_quaternion()
	return Transform3D(Basis(qa.slerp(qb, e)), a.origin.lerp(b.origin, e))


## Otteen kehys, kun käsi on paikallaan olevan kiven päällä.
func _kiven_ote(i: int) -> Transform3D:
	return global_transform.affine_inverse() * (_kivet[i].n as Node3D).global_transform * _kivi_otteessa(i).affine_inverse()


## Otteen kehys, kun kädessä oleva kivi i on asennossa x (pelin kehys): kivi lasketaan paikalleen.
func _ote_kivelle(i: int, x: Transform3D) -> Transform3D:
	return x * _kivi_otteessa(i).affine_inverse()


## Kivi käännetään otteeseen niin, että sormet (kiven otekehyksen +Z) osoittavat hartiasta poispäin. x = kiven asento pelin
## kehyksessä (oletus: kiven nykyinen).
func _valitse_kaanto(i: int, x := Transform3D.IDENTITY) -> void:
	if x == Transform3D.IDENTITY:
		x = global_transform.affine_inverse() * (_kivet[i].n as Node3D).global_transform
	var d := x.origin - (silma + _katse() * HARTIA)
	d.y = 0.0
	_kivet[i].f = x.basis.z.dot(d) < 0.0
	_kivet[i].kal = KALLISTUS


func _siirry(vaihe: String) -> void:
	_vaihe = vaihe
	_vt = 0.0
	_v0 = _v
	_vaihe_vaihtui()


## Koukku: vaihe vaihtui (näppäinohje).
func _vaihe_vaihtui() -> void:
	pass


## Vaiheen eteneminen 0..1 (1, jos vaiheella ei ole kestoa).
func _osuus() -> float:
	return clampf(_vt / float(kestot[_vaihe]), 0.0, 1.0) if kestot.has(_vaihe) else 1.0


## Vartalo kurkottaa: silmä liikkuu pystyasennosta kohti pistettä kohteen yläpuolella (kohde pysyy ruudulla lähes paikallaan ja
## kasvaa), kunnes ranne yltää hartiasta ULOTTUMAn päähän. Matka haetaan puolittamalla, koska hartian paikka riippuu kumarruksesta.
## kohde = otteen kehyksen paikka, johon käden pitää päästä (INF = ei kurotusta).
func _nojaa(kohde: Vector3, delta: float) -> void:
	var tavoite := Vector3.ZERO
	var o := _ote(_kasi) if _kasi >= 0 else {}
	if kohde != Vector3.INF and not o.is_empty():
		var ranne := (Transform3D(_v.basis, kohde) * (o.kasi as Transform3D)).origin
		var ulottuma: float = _omat._kasivarsi * ULOTTUMA
		var u := (kohde + Vector3(0, NOJA_YLI, 0) - silma).normalized()
		if ranne.distance_to(_omat.olka("_r", silma, kumarrus_y(0.0))) > ulottuma:
			var a := 0.0
			var b := NOJA_MAX
			for kierros in 12:
				var s := (a + b) * 0.5
				if ranne.distance_to(_omat.olka("_r", silma + u * s, kumarrus_y(u.y * s))) > ulottuma:
					a = s
				else:
					b = s
			tavoite = u * b
	_nojaus = _nojaus.lerp(tavoite, 1.0 - exp(-delta * 8.0))
	eye = silma + _nojaus


## Koukku: avainasento, jonka kyynärpään suuntaa vaihe käyttää. Kurotus lähtee levosta ja paluu päättyy siihen.
func _ky_avain() -> String:
	if (_vaihe == "kurotus" and not _puolivali()) or (_vaihe == "paluu" and _puolivali()):
		return "lepo"
	return "tartu"


func _ky_tavoite() -> Vector3:
	if ky_testi != Vector3.ZERO:
		return ky_testi
	return avaimet[_ky_avain()][5]


## Onko vaihe yli puolivälin? (Kyynärpään suunta vaihtuu kahden avainasennon välillä.)
func _puolivali() -> bool:
	return kestot.has(_vaihe) and _vt > float(kestot[_vaihe]) * 0.5


## Vartalon kumarrus (0..1): kun silmä laskee, selkä kallistuu eteen eikä lantio painu maahan.
func kumarrus() -> float:
	return kumarrus_y(_nojaus.y)


func kumarrus_y(y: float) -> float:
	return clampf(kumarrus_alku - y * kumarrus_kerroin, 0.0, 1.0)


## Kädet joka ruutu. heti = kyynärpää suoraan vaiheen suuntaan (testi: pysäytetty asento).
## delta = pelin askel (s): kyynärpään suunta liukuu samasta ajasta kuin käden tavoite ja nojaus, ei ruudun ajasta, jolloin
## käsi, kyynärpää ja vartalo pysyvät yhdessä myös, kun askel ei ole ruudun mittainen (testin aikahyppy, nykäisy).
func _kadet(heti := false, delta := -1.0) -> void:
	# Vapaa käsi roikkuu vasemman hartian alla: pystyssä reiden vieressä, kumarassa alustaa vasten tukena (ei alustan sisään eikä
	# kivien päälle: kivet ja kalusteet ovat kauempana kuin TUKI_SADE).
	var vasen: Vector3 = _omat.olka("_l", eye, kumarrus()) + Vector3(0, -LEPO_VASEN, 0)
	var vaaka := Vector2(vasen.x, vasen.z).limit_length(TUKI_SADE)
	vasen = Vector3(vaaka.x, maxf(vasen.y, ground_y(vaaka) + 0.07), vaaka.y)
	var lepo := _katse().inverse() * (vasen - eye)
	_omat.lepo = Vector3(-lepo.x, lepo.y, lepo.z)
	if _vaihe == "vapaa" or _kasi < 0:
		if _vaihe == "vapaa":
			_v = _avain("lepo")  # seuraava kurotus alkaa levosta nykyisessä katseen suunnassa (katse on voinut kääntyä työn jälkeen)
		_omat.paivita(0.15, {})
		return
	var o := _ote(_kasi)
	if o.is_empty():
		return
	_ky = _ky_tavoite() if heti else _ky.lerp(_ky_tavoite(), 1.0 - exp(-(delta if delta >= 0.0 else get_process_delta_time()) * 10.0))
	# Peukalo on kiven pinnalla aina, kun kivi on kädessä (puoliksi koukussa se sojottaisi kiven läpi); kurottaessa hieman auki.
	var peukalo := clampf(remap(_sormet, 0.35, AUKI, 0.8, 1.0), 0.8, 1.0)
	var ote := {"rots": Ote.osittain(_omat.hahmo, o.rots, _sormet, peukalo), "kasi": o.kasi, "kyynar": _ky}
	_omat.paivita(kumarrus(), {"_r": [ote, _v]})


## Koukku: kohta, jota katse seuraa juuri nyt (INF = ei mitään). Kun kohde on liikkuva kappale, aseta _katse_p ja _katse_pito:
## katse viipyy viimeisessä kohdassa hetken kappaleen pysähdyttyä.
func _katseen_kohde() -> Vector3:
	return Vector3.INF


## Katse seuraa kättä ja kiveä (esim. sankoon laskiessa vilkaistaan sangon suulle): ilman tätä toiminta tapahtuisi ruudun
## ulkopuolella, kun katse on jäänyt kiviin. Katse kääntyy vain sen verran, että kohde tulee ruudun keskiosaan (KATSE_IKKUNA), ja
## automaattinen osa puretaan lopuksi: katse palaa sinne, minne pelaaja sen jätti. Hiiren liike säilyy koko ajan.
func _seuraa_katseella(delta: float) -> void:
	var kohde := _katseen_kohde()
	if kohde == Vector3.INF and _katse_pito > 0.0:
		_katse_pito -= delta
		kohde = _katse_p
	var askel := -_seurattu * (1.0 - exp(-delta * 6.0))
	if kohde != Vector3.INF:
		var a := _aim_to(kohde)
		var ero := Vector2(wrapf(a.x - _yaw, -PI, PI), a.y - _pitch)
		askel = (ero - ero.clamp(-KATSE_IKKUNA, KATSE_IKKUNA)) * (1.0 - exp(-delta * 7.0))
	var y := clampf(_yaw + askel.x, yaw_center - yaw_limit, yaw_center + yaw_limit)
	var p := clampf(_pitch + askel.y, pitch_min, pitch_max)
	_seurattu += Vector2(y - _yaw, p - _pitch)
	_yaw = y
	_pitch = p


## Onko katse pelaajan omassa hallinnassa (ei seuraa mitään eikä ole palaamassa)? Automaattipelaajalle.
func katse_vapaa() -> bool:
	return _katseen_kohde() == Vector3.INF and _katse_pito <= 0.0 and _seurattu.length() < 0.02
