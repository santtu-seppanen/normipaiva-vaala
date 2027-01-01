extends "res://scripts/kivikasi.gd"
## Kiuaskivien keruu rannan kivikasalta (Santun homma saunakorjaus, vaihe kivet), FPS-minipeli kyykyssä kasan edessä.
## Tähtää hiekalla olevaan kiveen ja nosta se käteen: kädessä kiven näkee läheltä. Pyöreä ja tumma kelpaa sankoon; kerroksinen
## liuske ja haljennut kivi halkeavat kiukaassa ja lentävät järveen. Sankoon tarvitaan kolme isoa (kiukaan alarivi) ja kolme pientä.
## Kelvoton kivi sangossa: Santtu huomauttaa, ja kivi kaivetaan pois. Näkyvä käsi on pelaajan oma (oma_kadet.gd), ja kivi on
## kädessä sylinteriotteessa: kiven pisin akseli kämmenen poikki, sormet leveyden ympäri.
## mokki.gd:n lapsi: origo = kyykkypaikka maassa (Mokki.KIVI_PELI_LOCAL), +Z kasaan ja järvelle päin, -X = pelaajan oikea.

const Mokki := preload("res://scripts/mokki.gd")

signal valmis

const TARVE := 3  # isoja ja pieniä
const KASA := Mokki.KIVI_LOCAL - Mokki.KIVI_PELI_LOCAL
const SANKO := Mokki.KIVISANKO_LOCAL - Mokki.KIVI_PELI_LOCAL
const SILMA := Vector3(0.0, 0.85, -0.05)  # polvillaan kantapäiden päällä
const KAARI := 1.2  # kivet pelaajan edessä tämän kaaren sisällä (rad)
const SADE_LAHI := 0.42
const SADE_KAUKANA := 0.84  # kauemmas ei polvillaan yletä kaatumatta
const PIENI_SADE := 0.68  # pieni kivi enintään näin kauas: kauempana se jää ruudulla alle 40 px (testi: "pienin kivi ruudulla")
const KESTOT := {"kurotus": 0.36, "tartu": 0.14, "nosto": 0.55, "sankoon": 0.5, "pudotus": 0.3, "ulos_alas": 0.3, "ulos_tartu": 0.12,
	"ulos_nosto": 0.45, "heitto": 0.36, "paluu": 0.3}
const PAIKKOJA := 10
const KIVIA := 8  # hiekalla kerrallaan: väljästi, jotta käsi mahtuu kivien väliin ja jokainen kivi erottuu

const RIVIT := {
	"start": [["santtu", "Pyöreitä ja tummia. Liuskekivi halkeaa kiukaassa."], ["santtu", "Kolme isoa ja kolme pientä. Isot tulee kiukaassa alle."],
		["santtu", "Kato kivi kädessä joka puolelta, ennen ku laitat sankoon."]],
	"hyva": [["santtu", "Tuo kelpaa."], ["santtu", "Hyvä kivi, painava."], ["santtu", "Tumma ja tiivis. Tuo kestää."]],
	"liuske": [["santtu", "Liuskekivi! Se halkeaa kuumassa. Pois."], ["santtu", "Ei tuollaista, kato kerroksia."]],
	"haljennut": [["santtu", "Siinä on halkeama. Paukahtaa kiukaassa. Pois."], ["santtu", "Halki. Ei kelpaa."]],
	"isoja": [["santtu", "Isoja on jo kolme. Pieniä vielä."]],
	"pienia": [["santtu", "Pieniä on tarpeeksi. Isoja alle."]],
	"hukka": [["santtu", "Tuo ois kelvannu!"], ["santtu", "Hyvä kivi meni järveen."]],
	"pois": [["santtu", "Oikein, järveen vaan."], ["santtu", "Sinne meni. Hyvä."]],
	"done": [["santtu", "Riittää! Kanna ne saunalle."]],
	"idle": [["santtu", "Ei ne kivet itestään sankoon hyppää."], ["santtu", "Oliviinidiabaasia ois paras, mutta rantakivikin käy."]],
}
## Sama asia kerrontana, kun Santtu ei ole kuulolla.
const KERRONTA := {"liuske": "Liuskekivi: kerrokset halkeavat kiukaan kuumuudessa.", "haljennut": "Kivessä on halkeama: se paukahtaa kiukaassa.",
	"isoja": "Isoja on jo kolme. Pieniä vielä.", "pienia": "Pieniä on tarpeeksi. Isoja vielä.", "done": "Sanko on täynnä. Kivet saunalle."}

var alku := Vector2i.ZERO  # sangossa jo (isot, pienet): kesken jäänyt keruu
var isot := 0
var pienet := 0
var virheet := 0  # kelvottomia kiviä käynyt sangossa
var hukatut := 0  # hyviä kiviä heitetty pois

var _paikat: Array[Vector3] = []
var _varattu: Array = []
var _sanko: Node3D
var _sangossa: Node3D
var _kohde := -1  # tähtäimen alla
var _lento: Array = []  # {n, p0, p1, t, kesto, vesi, i}
var _idle := 0.0
var _vesi := Vector3.INF
var _loppu := -1.0
var _putoava: Dictionary = {}
var _rng := RandomNumberGenerator.new()


func _init() -> void:
	silma = SILMA
	eye = SILMA
	kestot = KESTOT
	avaimet["sanko"] = [Vector3.ZERO, 0.0, 0.0, 0.0, B_ALAS, Vector3(0.6, -0.8, 0.2)]
	avaimet["taakse"] = [Vector3(0.36, -0.52, 0.04), 0.3, -1.0, 0.0, B_PYSTY, Vector3(0.6, -0.3, 0.8)]
	avaimet["irti"] = [Vector3(0.28, -0.24, -0.54), 0.0, 0.25, -0.25, B_PYSTY, Vector3(0.6, -0.8, 0.2)]
	lines = RIVIT
	watcher_spots = {"santtu": Vector3(1.95, 0, 1.25)}  # kasan vieressä pelaajan vasemmalla edessä
	watch_at = Vector3(0, 0.1, 0.7)
	help_text = _ohje(false)


## Maa on rannan hiekkalaikun pinta (mokki.gd kivimaa), kun isännällä on se; muuten isännän h (testihuone).
func ground_y(p: Vector2) -> float:
	if kota == null or not kota.has_method("kivimaa"):
		return super.ground_y(p)
	var w := transform * Vector3(p.x, 0.0, p.y)
	return float(kota.kivimaa(w.x, w.z)) - position.y


func _ohje(kadessa: bool) -> String:
	if kadessa:
		return "%s sankoon   %s heitä pois   %s lopeta" % [Settings.cap("interact", "Hiiri vasen"), Settings.cap("bell", "Hiiri oikea"), Lopetus.cap()]
	return "%s nosta kivi käteen   %s lopeta" % [Settings.cap("interact", "Hiiri vasen"), Lopetus.cap()]


func _peli_kesken() -> bool:
	return _loppu < 0.0


func _start() -> void:
	_rng.randomize()
	yaw_center = 0.0
	yaw_limit = 1.25
	pitch_max = 0.2
	_yaw = 0.0
	_pitch = -0.74
	huojunta = 0.6
	tuuli = false  # puuskat eivät vaikuta poimintaan: ei tuulen ilmoituksia ruudulle
	_kadet_alku(1.4)  # polvillaan kurottaessa selkä menee lähes vaakaan (kallistus 1,2 painaa lantion maahan)
	for who: String in watcher_spots:  # katsoja maan pinnalle (peli on kyykkypaikan tasossa)
		var c: Node3D = _watcher(who)
		var l: Vector3 = watcher_spots[who]
		c.position.y += ground_y(Vector2(l.x, l.z))
	if kota != null and kota.has_method("kivisanko_piiloon"):
		kota.kivisanko_piiloon(true)  # pihan sanko on pelin ajan pelin oma
	_sanko = Kivi.sanko(false)
	_sanko.position = SANKO + Vector3(0, ground_y(Vector2(SANKO.x, SANKO.z)), 0)
	_sanko.rotation.y = PI  # sanka lepää reunalla pelaajasta poispäin oikealla
	add_child(_sanko)
	_sangossa = Node3D.new()
	_sanko.add_child(_sangossa)
	isot = clampi(alku.x, 0, TARVE)
	pienet = clampi(alku.y, 0, TARVE)
	for k in isot + pienet:
		var iso := k < isot
		_lisaa_kivi("hyva", iso, 500 + k, "sangossa")
	_asettele_sanko(false)
	_arvo_paikat()
	# Hiekalla aluksi 5 hyvää (3 isoa, 2 pientä), 2 liusketta ja haljennut sekaisin; lisää vierii kasasta sitä mukaa kuin tilaa tulee (_tayta).
	var lajit := [["hyva", true], ["hyva", true], ["hyva", true], ["hyva", false], ["hyva", false],
		["liuske", true], ["liuske", false], ["haljennut", _rng.randf() < 0.5]]
	for i in range(lajit.size() - 1, 0, -1):
		var j := _rng.randi_range(0, i)
		var t: Array = lajit[i]
		lajit[i] = lajit[j]
		lajit[j] = t
	lajit.sort_custom(func(a: Array, b: Array) -> bool: return not a[1] and b[1])  # pienet ensin: ne saavat lähipaikat
	for k in mini(KIVIA, _paikat.size()):
		var paikka := _vapaa_paikka(lajit[k][1], false)
		if paikka < 0:
			break
		var i := _lisaa_kivi(lajit[k][0], lajit[k][1], _rng.randi_range(1, 400), "maassa")
		_maahan(i, paikka)
	_vesi = _etsi_vesi()
	pitch_min = -1.1
	_paivita_teksti()
	_say_kind("start")


func _cleanup() -> void:
	if kota != null and kota.has_method("kivisanko_piiloon"):
		kota.kivisanko_piiloon(false)


# --- Kivet ------------------------------------------------------------------------------

func _lisaa_kivi(laji: String, iso: bool, siemen: int, tila: String) -> int:
	var n := Kivi.tee(laji, iso, siemen)
	(_sangossa if tila == "sangossa" else self).add_child(n)
	return _kirjaa_kivi(n, tila)


## Kivien paikat hiekalla kaarena pelaajan edessä käden ulottuvilla: ei sangon eikä kasan alle eikä toistensa viereen.
func _arvo_paikat() -> void:
	_paikat.clear()
	# Tiukin sääntö ensin (väljä väli, eikä kiveä toisen kiven edessä käsivarren tiellä); jos paikkoja jää puuttumaan, löysemmin.
	for saanto: Array in [[0.21, 0.13], [0.19, 0.1], [0.18, 0.0]]:
		for yritys in 900:
			if _paikat.size() >= PAIKKOJA:
				break
			var a := _rng.randf_range(-KAARI, KAARI)
			var r := sqrt(_rng.randf_range(SADE_LAHI * SADE_LAHI, SADE_KAUKANA * SADE_KAUKANA))
			var p := Vector3(sin(a) * r, 0, cos(a) * r)
			if not paikka_kelpaa(p):
				continue
			if _paikat.any(func(q: Vector3) -> bool: return q.distance_to(p) < float(saanto[0]) or _tiella(p, q, saanto[1]) or _tiella(q, p, saanto[1])):
				continue
			_paikat.append(p)
	_varattu.resize(_paikat.size())
	_varattu.fill(-1)


## Vapaa paikka uudelle kivelle (-1 = ei ole). Pieni kivi tulee enintään PIENI_SADE päähän (lähin vapaa, jos lähipaikat ovat
## täynnä); iso menee kauemmas, kun kauempana on tilaa ja suosi_kaukaa on päällä (lähipaikat jäävät pienille).
func _vapaa_paikka(iso: bool, suosi_kaukaa: bool) -> int:
	var vapaat: Array = range(_paikat.size()).filter(func(k: int) -> bool: return _varattu[k] < 0)
	if vapaat.is_empty():
		return -1
	var sade := func(k: int) -> float: return Vector2(_paikat[k].x, _paikat[k].z).length()
	var lahella: Array = vapaat.filter(func(k: int) -> bool: return sade.call(k) <= PIENI_SADE)
	var kaukana: Array = vapaat.filter(func(k: int) -> bool: return sade.call(k) > PIENI_SADE)
	if not iso:
		if lahella.is_empty():
			vapaat.sort_custom(func(a: int, b: int) -> bool: return sade.call(a) < sade.call(b))
			return vapaat[0]
		return lahella[_rng.randi() % lahella.size()]
	var joukko: Array = kaukana if suosi_kaukaa and not kaukana.is_empty() else vapaat
	return joukko[_rng.randi() % joukko.size()]


## Kelpaako piste kiven paikaksi sangon puolesta: ei sangon vieressä eikä takana (käsivarsi hartiasta kiveen ei saa kulkea sangon yli).
func paikka_kelpaa(p: Vector3) -> bool:
	return Vector2(p.x - SANKO.x, p.z - SANKO.z).length() >= 0.3 and not _tiella(p, SANKO, Kivi.SANKO_R + 0.13)


## Onko este e (vaakatasossa) lähempänä kuin vara käsivarren reittiä hartiasta kohteeseen p?
func _tiella(p: Vector3, e: Vector3, vara: float) -> bool:
	var h := _hartia_kohti(p)
	var e2 := Vector2(e.x, e.z)
	return Geometry2D.get_closest_point_to_segment(e2, Vector2(h.x, h.z), Vector2(p.x, p.z)).distance_to(e2) < vara


## Kivi hiekalle paikkaan k: pisin akseli poikittain oikeasta hartiasta katsoen (käsi tulee kiven päälle sormet poispäin), hieman
## käännettynä (KIVEN_KIERTO: haettu testillä, ranne ja kyynärpää rajoissa), pohja hieman hiekassa.
func _maahan(i: int, k: int) -> void:
	var kv: Dictionary = _kivet[i]
	var n: Node3D = kv.n
	var puoli: Vector3 = n.get_meta("puoli")
	var p: Vector3 = _paikat[k]
	var suunta := kiven_suunta(p)
	n.transform = Transform3D(Basis(Vector3.UP, suunta + _rng.randf_range(-KIERTO_VARA, KIERTO_VARA) + (PI if _rng.randf() < 0.5 else 0.0))
		* Basis(Vector3.RIGHT, _rng.randf_range(-0.1, 0.1)) * Basis(Vector3.BACK, _rng.randf_range(-0.1, 0.1)),
		Vector3(p.x, ground_y(Vector2(p.x, p.z)) + puoli.y * UPOTUS, p.z))
	kv.tila = "maassa"
	kv.paikka = k
	_varattu[k] = i


func _maassa() -> Array:
	return range(_kivet.size()).filter(func(i: int) -> bool: return _kivet[i].tila == "maassa")


## Testille ja automaattipelaajalle: maassa olevien kivien numerot, lajit ja paikat.
func kivet_maassa() -> Array:
	return _maassa().map(func(i: int) -> Dictionary: return {"i": i, "laji": _kivet[i].laji, "iso": _kivet[i].iso, "p": (_kivet[i].n as Node3D).position})


## Sangon kivet paikoilleen (kiuaskivi.gd SANGON_ISOT ja SANGON_PIENET): isot alimmaisina. liuku = pienet asettuvat uudelleen.
func _asettele_sanko(liuku: bool) -> void:
	var bi := 0
	var pi := 0
	for kv: Dictionary in _kivet:
		if kv.tila != "sangossa" or kv == _putoava:
			continue
		var n: Node3D = kv.n
		var t := Kivi.sangon_paikka(kv.iso, bi if kv.iso else pi, isot)
		if kv.iso:
			bi += 1
		else:
			pi += 1
		if liuku and not n.transform.is_equal_approx(t):
			create_tween().tween_property(n, "transform", t, 0.16).set_trans(Tween.TRANS_QUAD)
		else:
			n.transform = t


## Sangon sisällön laki sangon kehyksessä (kelvoton kivi käy sen päällä).
func _sangon_laki() -> float:
	var y := 0.006
	for c in _sangossa.get_children():
		var puoli: Vector3 = c.get_meta("puoli")
		y = maxf(y, (c as Node3D).position.y + maxf(puoli.x, maxf(puoli.y, puoli.z)))
	return y


## Lähin järven kohta edessä: sinne lentävät hylätyt kivet. INF = ei vettä lähellä (heitto kasan taakse hiekalle).
## Vain mökin pihassa (isännällä on kartan maasto, ground_h); testihuone asettaa _vesi itse.
func _etsi_vesi() -> Vector3:
	if kota == null or not kota.has_method("ground_h"):
		return Vector3.INF
	for d: float in [3.0, 4.0, 5.0, 6.0, 7.5, 9.0, 11.0]:
		for a: float in [0.0, 0.25, -0.25, 0.5, -0.5, 0.8, -0.8]:
			var p := Vector3(sin(a) * d, 0, cos(a) * d)
			var w := transform * p
			var q := transform * (p + Vector3(sin(a), 0, cos(a)) * 0.8)  # 0,8 m rannasta: ei rantaviivaan
			var wi := Mokki.water_at(q.x, q.z)
			if Mokki.in_water(w.x, w.z) and wi >= 0:
				var l := transform.affine_inverse() * q
				return Vector3(l.x, Mokki.water_level(wi) - position.y, l.z)
	return Vector3.INF


# --- Asennot ------------------------------------------------------------------------------

## Sangon suun yllä käsi on kiinni maailmassa, sormet hartiasta poispäin; muut avainasennot ovat katseen kehyksessä (kivikasi.gd).
func _avain(nimi: String) -> Transform3D:
	if nimi == "sanko":
		var sp := _sanko.position + Vector3(0, Kivi.SANKO_H + 0.2, 0)
		return Transform3D(_kohti(sp) * _kulmat_b(avaimet[nimi]), sp)
	return super._avain(nimi)


## Kyynärpään suunta vaiheen mukaan (avainasentojen viimeinen alkio).
func _ky_avain() -> String:
	match _vaihe:
		"nosto", "ulos_nosto":
			return "tutki" if _puolivali() else "keski"
		"kadessa":
			return "tutki"
		"sankoon":
			return "sanko" if _puolivali() else "keski"
		"pudotus":
			return "sanko"
		"heitto":
			return "irti" if _puolivali() else "taakse"
	return super._ky_avain()


func _vaihe_vaihtui() -> void:
	set_help(_ohje(_vaihe == "kadessa"))


## Katse seuraa kättä sangolle ja hylättyä kiveä sen lentäessä (kivikasi.gd _seuraa_katseella): muuten pudotus sankoon ja
## molskahdus jäisivät ruudun ulkopuolelle.
func _katseen_kohde() -> Vector3:
	for l: Dictionary in _lento:
		_katse_p = l.p1
		_katse_pito = 0.45
		return (l.n as Node3D).position
	match _vaihe:
		"sankoon", "pudotus", "ulos_alas", "ulos_tartu":
			return _sanko.position + Vector3(0, Kivi.SANKO_H, 0)
		"heitto":
			return _heiton_kohde()
	return Vector3.INF

# --- Toiminnot ----------------------------------------------------------------------------

func _action() -> void:
	if _done or _loppu >= 0.0:
		return
	_idle = 0.0
	match _vaihe:
		"vapaa":
			if _kohde >= 0:
				_kasi = _kohde
				_valitse_kaanto(_kasi)
				Kivi.korosta(_kivet[_kasi].n, 0.0)
				_kohde = -1
				_siirry("kurotus")
		"kadessa":
			var kv: Dictionary = _kivet[_kasi]
			if kv.laji == "hyva" and (isot if kv.iso else pienet) >= TARVE:
				_sano("isoja" if kv.iso else "pienia")
				return
			_siirry("sankoon")


func _alt_action() -> void:
	if _done or _loppu >= 0.0:
		return
	_idle = 0.0
	if _vaihe == "kadessa":
		_siirry("heitto")


## Santtu sanoo, jos on kuulolla; muuten sama kerrontana.
func _sano(laji: String) -> void:
	if not watcher_spots.is_empty():
		_say_kind(laji)
	elif KERRONTA.has(laji):
		_sub.text = KERRONTA[laji]
		_sub_t = 3.2


func _paivita_teksti() -> void:
	_task.text = "Kiuaskivet sankoon     isot %d / %d     pienet %d / %d" % [isot, TARVE, pienet, TARVE]


## Tähtäimen alla oleva kivi maassa: lähin, jonka keskipisteen ohi tähtäimen säde kulkee kiven mitan päästä.
func _paivita_kohde() -> void:
	var uusi := -1
	if _vaihe == "vapaa" and _loppu < 0.0:
		var o := _cam.transform.origin
		var d := -_cam.transform.basis.z
		var paras := INF
		for i: int in _maassa():
			var n: Node3D = _kivet[i].n
			var puoli: Vector3 = n.get_meta("puoli")
			var v := n.position - o
			var matka := v.dot(d)
			if matka < 0.1:
				continue
			var ohi := (v - d * matka).length()
			if ohi < puoli.x + 0.035 and ohi < paras:
				paras = ohi
				uusi = i
	if uusi != _kohde:
		if _kohde >= 0 and _kivet[_kohde].tila == "maassa":
			Kivi.korosta(_kivet[_kohde].n, 0.0)
		_kohde = uusi
		if _kohde >= 0:
			Kivi.korosta(_kivet[_kohde].n, 1.0)


## Hitaalla koneella (alle 20 ruutua/s) peli hidastuu: muuten tartunta (0,14 s) menisi ruutujen välissä ohi ja käsi jäisi kivestä.
func _process(delta: float) -> void:
	super(minf(delta, 0.05))


func _tick(delta: float) -> void:
	_vt += delta
	_paivita_kohde()
	var kurotus := Vector3.INF  # kohta, johon käden pitää yltää
	var u := _osuus()
	var e := smoothstep(0.0, 1.0, u)
	match _vaihe:
		"kurotus":
			var kohde := _kiven_ote(_kasi)
			_v = _sekoita(_avain("lepo"), kohde, e)
			_v.origin.y += 0.1 * (1.0 - smoothstep(0.55, 1.0, u)) * smoothstep(0.0, 0.3, u)
			_sormet = 0.35
			kurotus = kohde.origin
			if u >= 1.0:
				_siirry("tartu")
		"tartu":
			_v = _kiven_ote(_kasi)
			_sormet = lerpf(0.35, 1.0, e)
			kurotus = _v.origin
			if u >= 1.0:
				var kv: Dictionary = _kivet[_kasi]
				_varattu[kv.paikka] = -1
				kv.paikka = -1
				kv.tila = "kadessa"
				Sfx.play("kivi", -12.0, 1.1 if not kv.iso else 0.9)
				Roiskeet.polly3d(self, _v.origin - Vector3(0, 0.03, 0), Color(0.78, 0.7, 0.5, 0.7), 8, 0.7, 0.03, false, -3.0, 0.5)
				_siirry("nosto")
		"nosto", "ulos_nosto":
			var keski := _avain("keski")
			var tutki := _avain("tutki")
			_v = _sekoita(_v0, keski, e * 2.0) if e < 0.5 else _sekoita(keski, tutki, e * 2.0 - 1.0)
			_sormet = lerpf(1.0, AUKI, smoothstep(0.55, 1.0, u))
			if u >= 1.0:
				_siirry("heitto" if _vaihe == "ulos_nosto" else "kadessa")
		"kadessa":
			_v = _sekoita(_v, _avain("tutki"), 1.0 - exp(-delta * 14.0))
			_sormet = AUKI
		"sankoon":
			var keski := _avain("keski")
			var sanko := _avain("sanko")
			_v = _sekoita(_avain("tutki"), keski, e * 2.0) if e < 0.5 else _sekoita(keski, sanko, e * 2.0 - 1.0)  # vartalo kääntyy sangolle
			_sormet = lerpf(AUKI, 1.0, smoothstep(0.0, 0.3, u))
			kurotus = sanko.origin
			if u >= 1.0:
				_pudota()
				_siirry("pudotus")
		"pudotus":
			_v = _avain("sanko")
			_sormet = lerpf(1.0, 0.25, smoothstep(0.0, 0.3, u))
			kurotus = _v.origin
			if u >= 1.0:
				if _putoava.is_empty():
					_siirry("paluu")
				else:
					_siirry("ulos_alas")
		"ulos_alas":  # kelvoton kivi kaivetaan sangosta: käsi takaisin kiven päälle
			var kohde := _kiven_ote(_kasi)
			_v = _sekoita(_v0, kohde, e)
			_sormet = 0.35
			kurotus = kohde.origin
			if u >= 1.0:
				_siirry("ulos_tartu")
		"ulos_tartu":
			_sormet = lerpf(0.35, 1.0, e)
			kurotus = _v.origin
			if u >= 1.0:
				var n: Node3D = _putoava.n
				var t := _sanko.transform * n.transform
				_sangossa.remove_child(n)
				add_child(n)
				n.transform = t
				_putoava.tila = "kadessa"
				_putoava = {}
				Sfx.play("kivi", -10.0)
				_siirry("ulos_nosto")
		"heitto":
			var taakse := _avain("taakse")
			var irti := _avain("irti")
			var raja := 0.56
			if u < raja:
				_v = _sekoita(_avain("tutki"), taakse, smoothstep(0.0, 1.0, u / raja))
				_sormet = lerpf(_sormet, 1.0, 1.0 - exp(-delta * 20.0))
			else:
				var w := (u - raja) / (1.0 - raja)
				_v = _sekoita(taakse, irti, w * w)
			if u >= 1.0:
				_heita()
				_siirry("paluu")
		"paluu":
			_v = _sekoita(_v0, _avain("lepo"), e)
			_sormet = lerpf(_sormet, 0.35, 1.0 - exp(-delta * 12.0))
			if u >= 1.0:
				_kasi = -1 if _kasi >= 0 and _kivet[_kasi].tila != "kadessa" else _kasi
				_siirry("vapaa")
	# Kivi kädessä seuraa otekehystä.
	if _kasi >= 0 and _kivet[_kasi].tila == "kadessa":
		(_kivet[_kasi].n as Node3D).transform = _v * _kivi_otteessa(_kasi)
	_nojaa(kurotus, delta)
	_kadet(false, delta)
	_lennata(delta)
	_seuraa_katseella(delta)
	if _loppu >= 0.0:
		_loppu -= delta
		if _loppu < 0.0:
			valmis.emit()
			_quit()
		return
	_idle += delta
	if _idle > 16.0 and _vaihe == "vapaa":
		_idle = 0.0
		_say_kind("idle")


## Mihin hylätty kivi lentää: järveen, jos vettä on edessä, muuten kasan taakse hiekalle.
func _heiton_kohde() -> Vector3:
	if _vesi != Vector3.INF:
		return _vesi
	var p := KASA + Vector3(0, 0, 1.6)
	return Vector3(p.x, ground_y(Vector2(p.x, p.z)) + 0.04, p.z)


## Kivi irtoaa kädestä sangon yllä ja putoaa sankoon: hyvä paikalleen ladontaan, kelvoton sisällön päälle (kaivetaan pois).
func _pudota() -> void:
	var kv: Dictionary = _kivet[_kasi]
	var n: Node3D = kv.n
	var t := _sanko.transform.affine_inverse() * n.transform
	var laki := _sangon_laki()
	remove_child(n)
	_sangossa.add_child(n)
	n.transform = t
	kv.tila = "sangossa"
	var hyva: bool = kv.laji == "hyva"
	var kohde: Transform3D
	if hyva:
		if kv.iso:
			isot += 1
		else:
			pienet += 1
		var monesko := 0
		for o: Dictionary in _kivet:
			if o.tila == "sangossa" and o.iso == kv.iso and o != kv and o != _putoava:
				monesko += 1
		kohde = Kivi.sangon_paikka(kv.iso, monesko, isot)
		_putoava = {}
	else:
		_putoava = kv
		var puoli: Vector3 = n.get_meta("puoli")
		kohde = Transform3D(t.basis, Vector3(0, laki + puoli.y, 0))
	var tyhja := _sangossa.get_child_count() <= 1
	var tw := create_tween()
	tw.tween_property(n, "transform", kohde, 0.2).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_callback(func() -> void:
		_shake = maxf(_shake, 0.1)
		if tyhja:
			Sfx.play("vasara_metalli", -12.0, 0.75 if kv.iso else 1.0)
		else:
			Sfx.play("kivi", -6.0, 0.9 if kv.iso else 1.1)
		if hyva:
			_asettele_sanko(true)
			_paivita_teksti()
			if isot >= TARVE and pienet >= TARVE:
				_sano("done")
				_loppu = 2.0
			else:
				_say_kind("hyva")
		else:
			virheet += 1
			_sano(kv.laji))
	if hyva:
		_tayta()


## Kivi lentää kädestä: järveen, jos vettä on edessä, muuten kasan taakse hiekalle.
func _heita() -> void:
	var kv: Dictionary = _kivet[_kasi]
	var n: Node3D = kv.n
	kv.tila = "pois"
	var veteen := _vesi != Vector3.INF
	var kohde := _heiton_kohde()
	if not veteen:
		kohde.x += _rng.randf_range(-0.8, 0.8)
		kohde.y = ground_y(Vector2(kohde.x, kohde.z)) + 0.04
	else:
		kohde += Vector3(_rng.randf_range(-0.7, 0.7), 0, _rng.randf_range(0.0, 1.0))
	_lento.append({"n": n, "p0": n.position, "p1": kohde, "t": 0.0, "kesto": 0.55 + 0.07 * n.position.distance_to(kohde), "vesi": veteen,
		"akseli": Vector3(_rng.randf_range(-1, 1), _rng.randf_range(-0.3, 0.3), _rng.randf_range(-1, 1)).normalized()})
	Sfx.play("whoosh", -16.0, 1.2)
	if kv.laji == "hyva":
		hukatut += 1
		_sano("hukka")
	elif _rng.randf() < 0.6:
		_say_kind("pois")
	_tayta()


func _lennata(delta: float) -> void:
	for k in range(_lento.size() - 1, -1, -1):
		var l: Dictionary = _lento[k]
		l.t += delta
		var n: Node3D = l.n
		var u := clampf(l.t / l.kesto, 0.0, 1.0)
		var p0: Vector3 = l.p0
		var p1: Vector3 = l.p1
		n.position = p0.lerp(p1, u) + Vector3(0, 4.0 * (0.5 + 0.11 * p0.distance_to(p1)) * u * (1.0 - u), 0)
		n.rotate(l.akseli, delta * 9.0)
		if u >= 1.0:
			_lento.remove_at(k)
			if l.vesi:
				Sfx.play("molskahdus", -14.0, 1.25)
				Roiskeet.polly3d(self, p1 + Vector3(0, 0.05, 0), Color(0.86, 0.93, 1.0, 0.85), 20, 2.4, 0.06, false, -7.0, 0.7)
				_rengas(p1)
				n.queue_free()
			else:
				Sfx.play("step_grass", -8.0, 0.8)
				Roiskeet.polly3d(self, p1, Color(0.78, 0.7, 0.5, 0.7), 8, 0.8, 0.03, false, -3.0, 0.5)
				_add_debris(n, -1.0)


## Laajeneva rengas veden pinnalla.
func _rengas(p: Vector3) -> void:
	var m := MeshInstance3D.new()
	var t := TorusMesh.new()
	t.inner_radius = 0.9
	t.outer_radius = 1.0
	t.rings = 24
	t.ring_segments = 4
	m.mesh = t
	var aine := B.unshaded(Color(0.9, 0.96, 1.0, 0.55))
	aine.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.material_override = aine
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	m.position = p + Vector3(0, 0.02, 0)
	m.scale = Vector3(0.12, 0.01, 0.12)
	add_child(m)
	_add_debris(m, 1.0)
	var tw := create_tween()
	tw.tween_property(m, "scale", Vector3(0.9, 0.01, 0.9), 0.9).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(aine, "albedo_color:a", 0.0, 0.9)


## Hiekalle vierähtää kasasta uusi kivi, kun kivet vähenevät: tarvittavia hyviä on aina jäljellä.
func _tayta() -> void:
	if not _varattu.has(-1):
		return
	var maassa := _maassa()
	var hyvia_isoja := maassa.filter(func(i: int) -> bool: return _kivet[i].laji == "hyva" and _kivet[i].iso).size()
	var hyvia_pienia := maassa.filter(func(i: int) -> bool: return _kivet[i].laji == "hyva" and not _kivet[i].iso).size()
	var laji := ""
	var iso := true
	if hyvia_isoja < TARVE - isot:
		laji = "hyva"
	elif hyvia_pienia < TARVE - pienet:
		laji = "hyva"
		iso = false
	elif maassa.size() < KIVIA - 1:
		laji = "hyva" if _rng.randf() < 0.6 else ("liuske" if _rng.randf() < 0.5 else "haljennut")
		iso = _rng.randf() < 0.5
	if laji == "":
		return
	var k := _vapaa_paikka(iso, true)
	var i := _lisaa_kivi(laji, iso, _rng.randi_range(1, 400), "maassa")
	_maahan(i, k)
	var n: Node3D = _kivet[i].n
	var loppu := n.transform
	var lahto := KASA + (loppu.origin - KASA).normalized() * 0.55
	lahto.y = loppu.origin.y + 0.22
	n.transform = Transform3D(loppu.basis * Basis(Vector3.RIGHT, 5.0), lahto)
	_kivet[i].tila = "vierii"
	var tw := create_tween()
	tw.tween_interval(0.35)
	tw.tween_property(n, "transform", loppu, 0.55).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_callback(func() -> void:
		_kivet[i].tila = "maassa"
		Sfx.play("kivi", -14.0, 0.9))
