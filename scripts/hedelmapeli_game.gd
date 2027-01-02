extends "res://scripts/baarikone_game.gd"
## Hedelmäpeli Siitarin Potti-automaatissa (potti_kone.gd). Peli on koneen lapsi, joten paikka, valo ja väki tulevat baarista.
## Raha (markka kämmeneltä tai vitonen taskusta) työnnetään rakoon ja muuttuu pelimarkoiksi. Panos 1–5 pelimarkkaa avaa yhtä monta
## voittolinjaa: keski, ylä, ala ja viistot. Oikea etusormi painaa koneen omia nappeja: PELAA, LUKITUS 1–3, PIENI, SUURI (ilman voittoa
## panos − ja +) ja VOITONMAKSU. Tappion jälkeen rullia voi lukita, ei kahta kertaa peräkkäin. Voiton voi tuplata: kone arpoo luvun
## 1–13, PIENI on 1–6, SUURI 8–13 ja seiska häviää aina. Voitto siirtyy pelimarkoiksi seuraavassa pelissä, ja voitonmaksu pudottaa
## kaikki markkoina kouruun, josta käsi kahmaisee ne. Säännöt ja nauhat: hedelma_voitot.gd. F pohjassa lopettaa (kone maksaa ensin).
## Tulos kentässä money.

const Kone := preload("res://scripts/potti_kone.gd")
const M := preload("res://scripts/potti_mitat.gd")
const Voitot := preload("res://scripts/hedelma_voitot.gd")

const VAUHTI := 21.0  # rullan nopeus, symbolia/s
const SEIS := [0.95, 1.45, 1.95]  # rullien pysähdykset (s)
const JANNITYS := 0.9  # kolmannen rullan lisäaika, kun kaksi samaa on linjalla
const JARRU := 3.2  # symbolia, jotka rulla liukuu pysähtyessään
const JARRU_T := 2.0 * JARRU / VAUHTI
const KIIHDYTYS := 0.16
const OSUU := 0.15  # sormi napissa (s), kun se odottaa jo saman napin päällä; kauempana olevaan nappiin menee enintään OSUU_KAUAS
const OSUU_KAUAS := 0.28
const OSUU_MAKSU := 0.42  # voitonmaksun nappi on ylhäällä: pelaaja kumartuu lähemmäs
const NOSTO := 0.15  # painalluksen jälkeen sormi irti
const RAHA_T := [0.38, 0.66, 0.8]  # raha: kämmeneltä tai taskusta, raolle, raosta sisään (s)
const ARPA_T := 1.5
const KAHMI := [0.5, 0.95]  # käsi kouruun, kolikot kourassa (s)
const KOURU_ENINT := 80
const ISO := 40  # tästä alkaen voitto on iso (mk)

## Kameran rajaukset koneen kehyksessä: silmä ja katseen kohde. Rullakuvassa symboli on n. 60 px.
const RAJAUS := {
	"kone": [Vector3(0.0, 1.62, 1.3), Vector3(0.0, 1.385, 0.38)],
	"raha": [Vector3(0.08, 1.52, 0.98), Vector3(0.07, 1.3, 0.4)],
	"maksu": [Vector3(0.09, 1.5, 0.89), Vector3(0.08, 1.35, 0.4)],
	"rullat": [Vector3(0.0, 1.5, 0.93), Vector3(0.0, 1.255, 0.42)],
	"jannitys": [Vector3(0.03, 1.46, 0.83), Vector3(0.02, 1.26, 0.41)],
	"tuplaus": [Vector3(0.08, 1.57, 1.1), Vector3(0.08, 1.37, 0.38)],
	"kouru": [Vector3(0.1, 0.87, 0.86), Vector3(0.115, 0.572, 0.43)],
}

## Hartioiden siirto silmästä kuvakulmittain: kourulla taaempana (kyynärvarsi mahtuu rinnan editse), tuplauksessa edempänä (käsi yltää).
const HARTIAT := {"kouru": Vector3(0, 0, -0.04), "tuplaus": Vector3(0, 0, -0.23), "kone": Vector3(0, 0, -0.2)}
const HARTIAT_MUUT := Vector3(0, 0, -0.13)

const HUUDOT := {
	"alku": [["", "Kato, uusi yrittäjä! Lämmitä kone ensin markalla."], ["", "Se on tänään ollu nuuka."], ["elsa", "Mää jätin sinne hyvät lämmöt!"], ["isäntä", "Potti maksaa, kun on maksaakseen."], ["sinikka", "Älä pane sinne koko tiliä, kuule."]],
	"lukitse": [["", "Lukitse ne kaks samaa!"], ["", "Lukot päälle ja uudestaan!"], ["elsa", "Lukitse, lukitse! Mää aina lukitsen."], ["elsan mies", "Kaks kelloa ei jätetä heitteille."]],
	"jannitys": [["", "Nyt! Nyt! Nyt!"], ["", "Älkää hengittäkö..."], ["elsa", "Voi että, mää en voi katsoa!"]],
	"lahella": [["", "Yhen pykälän ohi! Aina yhen pykälän ohi."], ["", "Tuo oli jo melkein kahvinkeitin."], ["elsan mies", "Se tekee tuota tahallaan."]],
	"voitto": [["", "No niin, sehän antaa!"], ["", "Tarjoatko kierroksen?"], ["elsa", "Tuplaa! Tuplaa!"], ["isäntä", "Muista tiski, kun kouru täyttyy."]],
	"iso": [["", "Hyvänen aika, nyt se aukes!"], ["", "Soittakaa Kalevaan!"], ["elsa", "Se oli MINUN voitto! Mää sen lämmitin!"], ["isäntä", "Nyt ei kaikkea oteta markkoina, eihän?"], ["sinikka", "Kiitos riitti kerralla! Lopeta nyt."]],
	"tuplaa": [["", "Pieni! Ota pieni!"], ["", "Suuri, suuri, aina suuri!"], ["elsan mies", "Kerran vielä. Seiska on jo käyny."]],
	"tuplameni": [["", "Ahneella on se paskanen loppu."], ["", "Seiskan kirous!"], ["sinikka", "Olisit ottanu rahat."], ["isäntä", "Talo kiittää."]],
	"tappio": [["", "Semmosta se on."], ["", "Kerää se. Kerää ja sylkee."], ["elsan mies", "Pannaan vielä yks markka, sano vaimokin."]],
	"maksu": [["", "Kuuntele tuota ääntä!"], ["", "Kahmalolla vaan, kahmalolla."], ["isäntä", "Vaihdan ne kyllä seteliksi, jos painaa taskua."]],
	"rahaton": [["", "Tyhjä tasku on kevyt kantaa."], ["isäntä", "Velaksi se ei pelaa. Enkä minä."]],
}

var pelit := 0  # pelimarkat koneessa
var voitto := 0  # voitto, jota ei ole vielä otettu tai tuplattu
var panos := 1
var pelatut := 0  # kierroksia

var _vaihe := "valmis"  # valmis, raha, pyorii, voitto, arpoo, maksaa
var _painaa := {}  # {"nappi", "t", "teko": Callable, "tehty"}
var _sormi_nappi := "pelaa"  # nappi, jonka päällä sormi odottaa
var _raha := 0  # rakoon menevä raha (1 tai 5)
var _raha_t := 0.0
var _pelaa_perassa := false
var _pos := [7.0, 11.0, 4.0]  # rullien asento: nauhan kohta keskirivillä
var _kohde := [7, 11, 4]
var _rulla_t := [9.0, 9.0, 9.0]  # aika pysähtymisen alusta; < 0 = pyörii vielä
var _seis_t := [0.0, 0.0, 0.0]
var _py_t := 0.0
var _lukot := [false, false, false]
var _lukko_ok := false
var _osumat: Array = []  # {"linja", "mk", "rivi"}
var _osuma_t := 0.0
var _naytto_v := 0.0  # voittonäyttö juoksee ylös
var _naytto_p := 0.0
var _arpa := -1
var _arpa_t := 0.0
var _arvaus := ""
var _nro := -1
var _nro_t := 0.0
var _kouru: Kasa
var _kourussa := 0  # kouruun maksetut, vielä kahmaisematta
var _maksu_t := 0.0
var _kahmi_t := -1.0
var _lopetus := false
var _nappivalo := {}

var _savelet: Array = []  # [aika, ääni, voimakkuus, korkeus]
var _tikki := 0.0
var _kouruvalo: OmniLight3D


func _start() -> void:
	super()
	kursori(true)  # koneen nappeja painetaan hiirellä
	_kouru = _uusi_kasa(Kone.KOURU, Kone.KOURU_Y, KOURU_ENINT)
	_lisavalo(Vector3(-0.1, 1.95, 1.25), 0.35)
	_kouruvalo = OmniLight3D.new()
	_kouruvalo.position = Vector3(0.05, 0.84, 0.8)  # kourun ulkopuolella: aukon sisällä valo polttaisi teräksen puhki
	_kouruvalo.omni_range = 0.75
	_kouruvalo.light_specular = 0.25
	_kouruvalo.light_color = Color(1.0, 0.93, 0.8)
	_kouruvalo.light_energy = 0.0
	add_child(_kouruvalo)
	Kone.lepo(kone, false)
	if kone.has("asennot"):
		_pos = (kone.asennot as Array).duplicate()
		_kohde = _pos.map(func(p: float) -> int: return int(p))
	for k: String in M.NAPIT:
		_nappivalo[k] = 0.0
	_nayta(0.0)
	_huuda("alku", 0.8)


func _cleanup() -> void:
	kone["asennot"] = _kohde.map(func(p: int) -> float: return float(p))
	Kone.luku(kone, "pelit", 0)
	Kone.luku(kone, "voitto", 0)
	for i in 3:
		Kone.rulla(kone, i, _kohde[i], 0.0)
		Kone.rivit(kone, i, Vector3.ONE)
	Kone.lepo(kone, true)


# --- Syöte ------------------------------------------------------------------------------------------------------------

func _action() -> void:
	if _end_t >= 0.0 or _done:
		return
	match _vaihe:
		"valmis", "voitto":
			_pelaa()
		"pyorii":
			_pikapysaytys()


## Koneen nappi kursorin kohdalla.
func _klikkaa(p: Vector2) -> bool:
	if _end_t >= 0.0 or _done:
		return true
	var napit := ["pelaa", "pieni", "suuri", "maksu", "l1", "l2", "l3"]
	var i := Syote.osoitettu(_cam, napit.map(func(n: String) -> Vector3: return to_global(Kone.napin_tf(n).origin)), 46.0)
	match "" if i < 0 else String(napit[i]):
		"pieni", "suuri":
			_sivu(napit[i] == "suuri")
		"maksu":
			_voitonmaksu()
		"l1", "l2", "l3":
			_lukitse(i - 4)
		_:
			return false  # PELAA tai koneen vierestä: sama kuin E
	return true


## Vasen ja oikea: voitolla tuplaus, muuten panos.
func _sivu(oikea: bool) -> void:
	if _vaihe == "voitto":
		_tuplaa("suuri" if oikea else "pieni")
	elif _vaihe == "valmis":
		_paina("suuri" if oikea else "pieni", func() -> void:
			panos = clampi(panos + (1 if oikea else -1), 1, 5)
			_soi("piip", -14.0, 0.8 + panos * 0.1))


func _nappaimet() -> void:
	if Input.is_action_just_pressed("left"):
		_sivu(false)
	if Input.is_action_just_pressed("right"):
		_sivu(true)
	if Input.is_action_just_pressed("forward"):
		_voitonmaksu()
	for i in 3:
		if Input.is_action_just_pressed("num%d" % (i + 1)):
			_lukitse(i)


func _peli_kesken() -> bool:
	return not _lopetus


func _can_quit() -> bool:
	if _end_t >= 0.0:
		return false
	if _vaihe == "maksaa":
		if _lopetus:
			_kaikki_talteen()
			return true
		_lopetus = true
		return false
	if _vaihe in ["pyorii", "arpoo", "raha"]:
		return false
	if pelit + voitto > 0:
		_lopetus = true
		_voitonmaksu()
		return false
	return true


## Sormi nappiin: teko tapahtuu, kun sormi osuu. Kesken jäänyt painallus tehdään heti, joten nopea näppäily ei katoa.
func _paina(nappi: String, teko: Callable) -> void:
	if not _painaa.is_empty() and not _painaa.tehty:
		_painaa.tehty = true
		(_painaa.teko as Callable).call()
	var matka := Kone.napin_tf(nappi).origin.distance_to(Kone.napin_tf(_sormi_nappi).origin)
	_painaa = {"nappi": nappi, "t": OSUU * 0.45 if nappi == _sormi_nappi else 0.0, "teko": teko, "tehty": false, "osuu": clampf(OSUU + matka * 0.4, OSUU, OSUU_KAUAS) if nappi != "maksu" else OSUU_MAKSU}
	_sormi_nappi = nappi


func _painallus_askel(delta: float) -> void:
	if _painaa.is_empty():
		return
	_painaa.t += delta
	if not _painaa.tehty and _painaa.t >= _painaa.osuu:
		_painaa.tehty = true
		_soi("nappi", -8.0, randf_range(0.95, 1.05))
		(_painaa.teko as Callable).call()
	if not _painaa.is_empty() and _painaa.t >= _painaa.osuu + NOSTO:
		_painaa = {}


## Napin painuma 0..1 (sormi seuraa samaa).
func _painuma() -> float:
	if _painaa.is_empty():
		return 0.0
	return smoothstep(_painaa.osuu - 0.022, _painaa.osuu + 0.02, _painaa.t) * (1.0 - smoothstep(_painaa.osuu + 0.06, _painaa.osuu + NOSTO, _painaa.t))


# --- Raha -------------------------------------------------------------------------------------------------------------

func _vitosia() -> bool:
	return money - coins >= VITONEN


func _pelaa() -> void:
	if pelit + voitto >= panos:
		_paina("pelaa", _kaynnista)
		return
	var puuttuu := panos - pelit - voitto
	if (puuttuu > 1 or coins < 1) and _vitosia():
		_syota(5)
	elif coins >= 1:
		_syota(1)
	elif pelit + voitto > 0:
		panos = pelit + voitto
		_sano("Raha loppui kesken: panos laski %d markkaan." % panos)
		_paina("pelaa", _kaynnista)
	else:
		_sano("Rahat loppu. Kone vilkuttaa valojaan, mutta velaksi se ei pelaa.")
		_huuda("rahaton", 1.0, true)


func _syota(mk: int) -> void:
	_ota_voitto()
	_vaihe = "raha"
	_raha = mk
	_raha_t = 0.0
	_painaa = {}


func _raha_askel(delta: float) -> void:
	var ennen := _raha_t
	_raha_t += delta
	if ennen < RAHA_T[2] and _raha_t >= RAHA_T[2]:
		_soi("rako", -4.0, 0.9 if _raha == 5 else 1.05)
	if _raha_t >= RAHA_T[2] + 0.12:
		money -= _raha
		if _raha == 1:
			coins -= 1
		pelit += _raha
		_vaihe = "valmis"
		for i in _raha:
			_savelet.append([i * 0.07, "piip", -13.0, 1.0 + i * 0.12])
		_tech("panos", "Panos 1–5 avaa yhtä monta voittolinjaa: %s ja %s." % [_nappi("left"), _nappi("right")])
		_pelaa()


## Voitto siirtyy pelimarkoiksi.
func _ota_voitto() -> void:
	pelit += voitto
	voitto = 0
	_osumat.clear()
	_nro = -1


# --- Rullat -----------------------------------------------------------------------------------------------------------

func _kaynnista() -> void:
	_ota_voitto()
	if pelit < panos or not _vaihe in ["valmis", "voitto"]:
		return
	pelit -= panos
	pelatut += 1
	_vaihe = "pyorii"
	_py_t = 0.0
	_viesti_t = minf(_viesti_t, 0.4)
	for i in 3:
		if _lukot[i]:
			_rulla_t[i] = 9.0
			continue
		_kohde[i] = _arvo_kohta()
		_rulla_t[i] = -1.0
		_seis_t[i] = SEIS[i]
	_soi("lahto", -7.0)
	var kaksi := _kaksi_samaa()
	if kaksi and not _lukot[2]:
		_seis_t[2] += JANNITYS


func _arvo_kohta() -> int:
	return randi() % Voitot.PITUUS


func _symboli(rulla: int, rivi: int) -> int:
	return Voitot.NAUHAT[rulla][posmod(_kohde[rulla] + rivi, Voitot.PITUUS)]


## Onko pelattavalla linjalla kaksi ensimmäistä samaa (muu kuin kirsikka)?
func _kaksi_samaa() -> bool:
	for i in panos:
		var r: Array = M.LINJAT[i].rivit
		if _symboli(0, r[0]) == _symboli(1, r[1]) and _symboli(0, r[0]) != 0:
			return true
	return false


func _pikapysaytys() -> void:
	if _py_t < 0.35 or _painuma() > 0.0:
		return
	_paina("pelaa", func() -> void:
		for i in 3:
			if _rulla_t[i] < 0.0:
				_seis_t[i] = minf(_seis_t[i], _py_t + 0.02 + i * 0.12))


func _pyorii(delta: float) -> void:
	_py_t += delta
	var v := VAUHTI * smoothstep(0.0, KIIHDYTYS, _py_t)
	var liikkeella := 0
	for i in 3:
		if _rulla_t[i] < 0.0:
			_pos[i] = fposmod(_pos[i] - v * delta, float(Voitot.PITUUS))
			liikkeella += 1
			if _py_t >= _seis_t[i]:
				_rulla_t[i] = 0.0
				if i == 1 and _rulla_t[2] < 0.0 and _kaksi_samaa():
					_huuda("jannitys", 0.6)
		elif _rulla_t[i] < JARRU_T + 0.3:
			var ennen: float = _rulla_t[i]
			_rulla_t[i] += delta
			if ennen < JARRU_T and _rulla_t[i] >= JARRU_T:
				_soi("pysays", -3.0, 0.94 + i * 0.07)
				_shake = 0.12
	if liikkeella > 0:
		_tikki -= delta * v
		if _tikki <= 0.0:
			_tikki = 2.0
			_soi("rulla", -21.0, randf_range(0.9, 1.1))
	if liikkeella == 0 and _rulla_t.all(func(t: float) -> bool: return t >= JARRU_T + 0.12):
		_tulos()


## Rullan asento nyt: pyöriessä _pos, pysähtyessä jarrutus kohteeseen, pieni ylitys ja nytkähdys takaisin.
func _asento(i: int) -> float:
	var t: float = _rulla_t[i]
	if t < 0.0:
		return _pos[i]
	if t < JARRU_T:
		return _kohde[i] + JARRU * pow(1.0 - t / JARRU_T, 2.0)
	var u := t - JARRU_T
	return _kohde[i] - 0.13 * sin(u * 34.0) * exp(-u * 16.0)


func _tulos() -> void:
	var lukittu := _lukot.has(true)
	_osumat.clear()
	_osuma_t = 0.0
	voitto = 0
	for i in panos:
		var r: Array = M.LINJAT[i].rivit
		var v := Voitot.linja(_symboli(0, r[0]), _symboli(1, r[1]), _symboli(2, r[2]))
		if v[0] > 0:
			_osumat.append({"linja": i, "mk": v[0], "rivi": v[1]})
			voitto += v[0]
	var kaksi := _kaksi_samaa()
	_lukot = [false, false, false]
	_lukko_ok = not lukittu and voitto < panos  # myös panosta pienempi voitto on tappio
	if voitto == 0:
		_vaihe = "valmis"
		if kaksi and _lukko_ok:
			_tech("lukitus", "Kaksi samaa! Lukitse ne: 1, 2 ja 3 pitävät rullan paikallaan seuraavan pelin.")
			_huuda("lukitse", 0.8)
		elif kaksi:
			_huuda("lahella", 0.7)
		else:
			_huuda("tappio", 0.16)
		return
	_vaihe = "voitto"
	var iso := voitto >= ISO
	_pop("+%d mk" % voitto, _nauhalla(), Color(1.0, 0.82, 0.2), 58 if iso else 40)
	for i in mini(3 + voitto / 4, 14):
		_savelet.append([i * 0.085, "kello", -9.0, [1.0, 1.26, 1.5, 2.0][i % 4] * (1.0 if i < 8 else 1.12)])
	if iso:
		for i in 3:
			_kipinoi(Kone.symbolin_paikka(i, M.LINJAT[_osumat[0].linja].rivit[i]), 14)
		_shake = 0.4
	_huuda("iso" if iso else "voitto", 1.0 if iso else 0.35, iso)
	_tech("tuplaus", "Voiton voi tuplata: PIENI %s on 1–6, SUURI %s on 8–13. Seiska vie aina." % [_nappi("left"), _nappi("right")])


## Tulokset näkyvät punaisella nauhalla rullien ja näyttöjen välissä, eivät symbolien tai numeroiden päällä.
func _nauhalla() -> Vector3:
	return Kone.napin_tf("maksu").origin + Vector3(-0.2, 0.0, 0.02)


func _lukitse(i: int) -> void:
	if not _vaihe in ["valmis", "voitto"]:
		return
	if not _lukko_ok:
		if pelatut > 0:
			_sano("Lukitus ei käy kahta kertaa peräkkäin eikä voiton jälkeen.")
		return
	_paina("l%d" % (i + 1), func() -> void:
		_lukot[i] = not _lukot[i]
		if not _lukot.has(false):
			_lukot[i] = false
			_sano("Kaikkia kolmea ei voi lukita.")
		_soi("piip", -13.0, 1.5 if _lukot[i] else 0.9))


# --- Tuplaus ----------------------------------------------------------------------------------------------------------

func _tuplaa(arvaus: String) -> void:
	if voitto > Voitot.TUPLA_MAX:
		_sano("Yli %d markan voittoa ei voi tuplata. Ota rahat." % Voitot.TUPLA_MAX)
		return
	_paina(arvaus, func() -> void:
		if _vaihe != "voitto":
			return
		_vaihe = "arpoo"
		_lukko_ok = false
		_lukot = [false, false, false]
		_arvaus = arvaus
		_arpa = _arvo_luku()
		_arpa_t = 0.0
		_nro_t = 0.0
		_osumat.clear()
		_viesti_t = 0.0
		_huuda("tuplaa", 0.5))


func _arvo_luku() -> int:
	return randi_range(1, 13)


func _arpoo(delta: float) -> void:
	_arpa_t += delta
	_nro_t -= delta
	if _arpa_t < ARPA_T:
		if _nro_t <= 0.0:  # numerot vilisevät ja hidastuvat
			_nro_t = 0.045 + 0.2 * pow(_arpa_t / ARPA_T, 3.0)
			var u := _nro
			while u == _nro:
				u = randi_range(1, 13)
			_nro = u
			_soi("piip", -17.0, 0.7 + u * 0.06)
		return
	if _nro != _arpa or _arvaus != "":
		_nro = _arpa
		var oikein := (_arvaus == "pieni" and _arpa <= 6) or (_arvaus == "suuri" and _arpa >= 8)
		_arvaus = ""
		var p := _nauhalla()
		if oikein:
			voitto *= 2
			_pop("%d mk" % voitto, p, Color(1.0, 0.82, 0.2), 50)
			for i in 6:
				_savelet.append([i * 0.07, "kello", -9.0, 1.0 + i * 0.2])
			_huuda("voitto", 0.4)
		else:
			voitto = 0
			_pop("SEISKA VIE!" if _arpa == 7 else "%d · OHI" % _arpa, p, Color(1.0, 0.4, 0.3), 44)
			_savelet.append_array([[0.0, "kello", -9.0, 0.75], [0.16, "kello", -9.0, 0.63], [0.34, "kello", -9.0, 0.5]])
			_huuda("tuplameni", 0.8, true)
	if _arpa_t > ARPA_T + 0.7:
		_vaihe = "voitto" if voitto > 0 else "valmis"


# --- Voitonmaksu ------------------------------------------------------------------------------------------------------

func _voitonmaksu() -> void:
	if not _vaihe in ["valmis", "voitto"]:
		return
	if pelit + voitto == 0:
		_sano("Koneessa ei ole pelimarkkoja.")
		return
	_paina("maksu", func() -> void:
		if not _vaihe in ["valmis", "voitto"]:
			return
		_ota_voitto()
		_lukot = [false, false, false]
		_vaihe = "maksaa"
		_maksu_t = 0.0
		_kahmi_t = -1.0
		_kourussa = pelit
		var n := mini(pelit, KOURU_ENINT)
		var vali := minf(0.085, 3.6 / n)
		for i in n:
			_kouru.pudota(Vector3(Kone.KOURU.get_center().x + randf_range(-0.04, 0.04), 0.596, 0.385), 0.35 + i * vali)
		_maksu_t = 0.35 + n * vali
		_huuda("maksu", 0.5))


func _maksaa(delta: float) -> void:
	_maksu_t -= delta
	# Pelimarkat juoksevat nollaan samaan tahtiin kuin kolikot putoavat.
	var n := mini(_kourussa, KOURU_ENINT)
	var osuus := float(_kouru.lepo() + mini(_kouru.matkalla(), 1)) / maxf(n, 1.0)
	if _kahmi_t < 0.0:
		pelit = ceili(_kourussa * (1.0 - clampf(osuus, 0.0, 1.0)))
		if _maksu_t <= 0.0 and _kouru.matkalla() == 0:
			_kahmi_t = 0.0
			pelit = 0
		return
	var ennen := _kahmi_t
	_kahmi_t += delta
	if ennen < KAHMI[1] and _kahmi_t >= KAHMI[1]:
		_soi("kouru", -5.0, 0.8)
		Sfx.play("coin", -8.0, 0.8)
		_pop("%d mk" % _kourussa, Vector3(0.12, 0.62, Kone.ZF), Color(1.0, 0.82, 0.2), 48)
		_kaikki_talteen()
	if _kahmi_t >= KAHMI[1] + 0.45:
		_vaihe = "valmis"
		_sormi_nappi = "pelaa"
		if _lopetus:
			_quit()


func _kaikki_talteen() -> void:
	money += _kourussa  # ei ansio: uhkapeli (pelin oma kassa)
	coins += _kourussa
	_kourussa = 0
	pelit = 0
	_kouru.tayta(0)


# --- Ruudun askel -----------------------------------------------------------------------------------------------------

func _peli(delta: float) -> void:
	if testi_alas < 0 and _end_t < 0.0:
		_nappaimet()
	_painallus_askel(delta)
	match _vaihe:
		"raha":
			_raha_askel(delta)
		"pyorii":
			_pyorii(delta)
		"arpoo":
			_arpoo(delta)
		"maksaa":
			_maksaa(delta)
	if _vaihe != "pyorii":
		for i in 3:
			_rulla_t[i] += delta
	_osuma_t += delta
	for i in range(_savelet.size() - 1, -1, -1):
		var s: Array = _savelet[i]
		s[0] -= delta
		if s[0] <= 0.0:
			_soi(s[1], s[2], s[3])
			_savelet.remove_at(i)


func _nayta(delta: float) -> void:
	var osui := _kouru.askel(delta)
	if osui > 0:
		_soi("kouru", -9.0, randf_range(0.92, 1.12))
	# Rullat ja rivien valot.
	var nyt: Dictionary = _osumat[int(_osuma_t / 0.9) % _osumat.size()] if not _osumat.is_empty() else {}
	var syke := 0.5 + 0.5 * sin(_osuma_t * 14.0)
	for i in 3:
		var liikkuu: bool = _vaihe == "pyorii" and _rulla_t[i] < JARRU_T
		var nopeus: float = VAUHTI * (smoothstep(0.0, KIIHDYTYS, _py_t) if _rulla_t[i] < 0.0 else 1.0 - _rulla_t[i] / JARRU_T) if liikkuu else 0.0
		Kone.rulla(kone, i, _asento(i), nopeus / 45.0)
		var rv := Vector3.ONE
		if not nyt.is_empty():
			rv = Vector3.ONE * 0.45
			rv[int(M.LINJAT[nyt.linja].rivit[i]) + 1] = 1.0 + 0.35 * syke
		Kone.rivit(kone, i, rv)
	for i in 5:
		(kone.linjat[i] as Node3D).visible = not nyt.is_empty() and nyt.linja == i
	# Paneelin valot: panoksen linjat, voittava rivi ja tuplauksen lamput.
	var v := {"otsikko": 0.4}
	for i in panos:
		var x := 0.75 if nyt.is_empty() or nyt.linja != i else 0.6 + 0.9 * syke
		v["linja%d" % i] = x
		v["ruutu%d" % i] = x
	if not nyt.is_empty():
		v[nyt.rivi] = 0.35 + 0.6 * syke
	var vilkku := fmod(_t, 0.7) < 0.35
	if _vaihe == "voitto" and voitto <= Voitot.TUPLA_MAX and voitto > 0:
		v["pieni"] = 1.0 if vilkku else 0.1
		v["suuri"] = 0.1 if vilkku else 1.0
	elif _vaihe == "arpoo":
		v["pieni"] = 1.1 if _nro >= 1 and _nro <= 6 else 0.05
		v["suuri"] = 1.1 if _nro >= 8 else 0.05
	Kone.valot(kone, v)
	# Näytöt juoksevat kohti lukuaan.
	_naytto_v = voitto if voitto < _naytto_v else move_toward(_naytto_v, voitto, delta * maxf(14.0, voitto * 1.1))
	_naytto_p = pelit if _vaihe == "maksaa" else move_toward(_naytto_p, pelit, delta * maxf(16.0, absf(pelit - _naytto_p) * 3.0))
	Kone.luku(kone, "voitto", roundi(_naytto_v))
	Kone.luku(kone, "pelit", roundi(_naytto_p))
	Kone.luku(kone, "nro", _nro if _arpa_t < ARPA_T or _vaihe != "arpoo" or fmod(_arpa_t, 0.24) < 0.16 else -1)
	# Napit: valo kertoo, mitä voi painaa.
	var voi := _vaihe in ["valmis", "voitto"]
	var valot := {"pelaa": 0.95 if voi and vilkku else (0.6 if voi else 0.12), "maksu": 0.8 if voi and pelit + voitto > 0 else 0.1,
		"pieni": 0.12, "suuri": 0.12, "l1": 0.1, "l2": 0.1, "l3": 0.1}
	if _vaihe == "voitto" and voitto <= Voitot.TUPLA_MAX:
		valot["pieni"] = 1.0 if vilkku else 0.25
		valot["suuri"] = 0.25 if vilkku else 1.0
	elif _vaihe == "valmis":
		valot["pieni"] = 0.4 if panos > 1 else 0.12
		valot["suuri"] = 0.4 if panos < 5 else 0.12
	for i in 3:
		if _lukot[i]:
			valot["l%d" % (i + 1)] = 1.15
		elif _lukko_ok and voi and _lukot.count(true) < 2:
			valot["l%d" % (i + 1)] = 0.55 if vilkku else 0.15
	for k: String in M.NAPIT:
		_nappivalo[k] = lerpf(_nappivalo[k], valot[k], 1.0 - exp(-22.0 * delta)) if delta > 0.0 else valot[k]
		Kone.nappi(kone, k, _painuma() if k == _sormi_nappi else 0.0, _nappivalo[k])
	_omat.siirto = _omat.siirto.move_toward(HARTIAT.get(_rajaus, HARTIAT_MUUT), delta * 0.45)
	_kouruvalo.light_energy = move_toward(_kouruvalo.light_energy, 0.45 if _vaihe == "maksaa" else 0.0, delta * 2.0)


# --- Kamera -----------------------------------------------------------------------------------------------------------

func _rajaukset() -> Dictionary:
	return RAJAUS


func _kuvakulma() -> Array:
	if _painaa.get("nappi", "") == "maksu":
		return RAJAUS.maksu
	match _vaihe:
		"raha":
			_rajaus = "kone" if _raha_t < RAHA_T[0] * 0.5 and _raha == 1 else "raha"
		"pyorii":
			_rajaus = "jannitys" if _seis_t[2] > SEIS[2] and _rulla_t[1] >= 0.0 else "rullat"
		"voitto":
			_rajaus = "rullat" if _osuma_t < 1.6 and not _osumat.is_empty() else "tuplaus"
		"arpoo":
			_rajaus = "tuplaus"
		"maksaa":
			_rajaus = "kouru"
		_:
			_rajaus = "rullat" if _lukko_ok else "kone"
	return RAJAUS[_rajaus]


# --- Kädet (ks. baarikone_game.gd) ------------------------------------------------------------------------------------

## malli: [säde, kohta esineessä, etusormen koukistus, muut sormet, kierto (1/24 kierrosta), kääntö X:n suunnassa, kallistus, kyynärpää]
## osoitus ja koura: kehyksen −Z on etusormen suunta, +Y kynnen puoli ja origo sormenpään keskellä.
const AVOIN := {"middle": [0.34, 0.32, 0.15], "ring": [0.36, 0.34, 0.15], "pinky": [0.4, 0.36, 0.15]}
const OTTEET := {
	"raha": [0.0011, Vector3(0, 0, 0.0095), [0.75, 0.5, 0.15], LOYSA, 12, true, 0.0, Vector3(0.6, -0.8, 0.2)],
	"osoitus": [0.012, Vector3.ZERO, [0.24, 0.2, 0.08], NYRKKI, 0, false, 0.0, Vector3(0.9, -0.4, 0.2)],
	"koura": [0.012, Vector3.ZERO, [0.3, 0.32, 0.15], AVOIN, 0, false, 0.0, Vector3(0.6, -0.8, 0.2)],
}
const SORMENPAA := 0.0095
const KOSKETUS := 0.0147  # kehyksen origo napin pinnasta, kun iho koskettaa (hedelma_kuvat --osa=hae)
var sormi_lasku := 0.55  # sormen suunta alaspäin (rad) konsolin napeille
var sormi_kierre := 0.3  # ranteen kierto sormen ympäri (rad)
var maksu_asento := [0.3, 0.25, 0.3]  # voitonmaksun nappi ylhäällä: lasku, sivu ja kierre


func _otetaulu() -> Dictionary:
	return OTTEET


func _lepo_ote() -> String:
	return "osoitus"


func tee_ote(malli: String, kierto := NAN, kaanto := -1, kallistus := NAN, kyynar := Vector3.ZERO, lr := "_r") -> Dictionary:
	if not malli in ["osoitus", "koura"]:
		return super(malli, kierto, kaanto, kallistus, kyynar, lr)
	var o: Array = OTTEET[malli]
	var g := Ote.pinch(_omat.hahmo, "_r", o[0], {"etu": o[2], "muut": o[3]})
	var s: float = g.scale
	var z := -(g.suunta as Vector3)
	var y := -(g.pehmea as Vector3)
	var kanta := Basis(y.cross(z).normalized() / s, y / s, z / s)
	var paa: Vector3 = (g.karki as Vector3) - (g.suunta as Vector3) * SORMENPAA / s
	# Peukalo lepää nyrkin sivulla, ei etusormea vasten.
	return {"rots": Ote.osittain(_omat.hahmo, g.rots, 1.0, 0.55 if malli == "osoitus" else 0.3), "kyynar": o[7] if kyynar == Vector3.ZERO else kyynar, "pinsetti": g.rots,
		"kasi": Transform3D(kanta, paa).affine_inverse()}


## Sormen kehys napilla: ulos = matka kannen pinnasta (m). Sormi tulee pelaajan suunnasta, ja vasemmalla olevaan nappiin viistommin.
func _sormi_tf(nappi: String, ulos: float) -> Transform3D:
	var n := Kone.napin_tf(nappi)
	var lasku := sormi_lasku
	var sivu := lerpf(0.12, 0.5, clampf((0.2 - n.origin.x) / 0.4, 0.0, 1.0))
	var kierre := sormi_kierre
	if nappi == "maksu":
		lasku = maksu_asento[0]
		sivu = maksu_asento[1]
		kierre = maksu_asento[2]
	var d := Vector3(-sin(sivu) * cos(lasku), -sin(lasku), -cos(sivu) * cos(lasku))
	var z := -d
	var y := (Vector3.UP - z * Vector3.UP.dot(z)).normalized()
	return Transform3D(Basis(y.cross(z), y, z) * Basis(Vector3.BACK, kierre), n.origin + n.basis.z * (KOSKETUS + ulos))


var koura_asento := [0.5, 0.35, -0.25]  # lasku, sivu ja kierre (hedelma_kuvat --osa=koura)


## Koura kourun suulla (u = 0), kolikoiden päällä (1) ja vetämässä niitä ulos (2).
func koura_tf(u: float) -> Transform3D:
	var p := Vector3(0.09, 0.604, Kone.ZF + 0.045).lerp(Vector3(0.09, Kone.KOURU_Y + 0.046, 0.408), minf(u, 1.0))
	p = p.lerp(Vector3(0.09, Kone.KOURU_Y + 0.056, Kone.ZF + 0.012), maxf(u - 1.0, 0.0))
	return koura_kehys(p, koura_asento[0], koura_asento[1], koura_asento[2])


static func koura_kehys(p: Vector3, lasku: float, sivu: float, kierre: float) -> Transform3D:
	var z := Vector3(sin(sivu) * cos(lasku), sin(lasku), cos(sivu) * cos(lasku))
	var y := (Vector3.UP - z * Vector3.UP.dot(z)).normalized()
	return Transform3D(Basis(y.cross(z), y, z) * Basis(Vector3.BACK, kierre), p)


## Koura sulkeutuu kolikoiden ympärille.
func _sormet(malli: String, o: Dictionary) -> Dictionary:
	if malli != "koura" or _kahmi_t < KAHMI[0]:
		return o.rots
	if not o.has("kiinni"):
		o.kiinni = Ote.osittain(_omat.hahmo, Ote.pinch(_omat.hahmo, "_r", 0.02, {"etu": [0.8, 0.7, 0.35], "muut": LOYSA}).rots, 1.0, 0.7)
	var u := smoothstep(KAHMI[0], KAHMI[1], _kahmi_t)
	var out := {}
	for i: int in o.rots:
		out[i] = (o.rots[i] as Quaternion).slerp(o.kiinni[i], u)
	return out


func _kaden_kohde() -> Array:
	match _vaihe:
		"raha":
			var rk := Kone.PB
			if _raha_t < RAHA_T[0]:
				if _raha == 1:
					var ota := Transform3D(Basis(Vector3.UP, PI / 3.0) * Basis(Vector3.RIGHT, -0.4), _kammen_tf().origin + Vector3(0, 0.022, 0))
					if _raha_t < RAHA_T[0] * 0.55:  # ensin kämmenen yläpuolelle: suora reitti kulkisi vasemman käden sormien läpi
						return ["ylle", "raha", ota.translated(Vector3(0.07, 0.09, 0.05)), RAHA_T[0] * 0.5]
					return ["ota", "raha", ota, RAHA_T[0] * 0.3]
				return []
			var k := Kone.rako() + rk.z * (0.03 - 0.024 * _tyonto())
			return ["raolle", "raha", Transform3D(rk, k), RAHA_T[1] - RAHA_T[0] - 0.05]
		"maksaa" when _painaa.is_empty():
			if _kahmi_t < 0.0:
				return [] if _maksu_t > 0.3 else ["odota", "koura", koura_tf(0.0).translated(Vector3(0.03, 0.02, 0.07)), 0.5]
			if _kahmi_t < KAHMI[0] * 0.5:
				return ["suulle", "koura", koura_tf(0.0), KAHMI[0] * 0.5]
			if _kahmi_t < KAHMI[1] + 0.1:
				return ["kahmi", "koura", koura_tf(smoothstep(KAHMI[0] * 0.5, KAHMI[0], _kahmi_t) + smoothstep(KAHMI[0], KAHMI[1] + 0.1, _kahmi_t)), 0.01]
			return []
	var ulos := 0.016
	var kesto := OSUU
	if not _painaa.is_empty():
		kesto = _painaa.osuu * 0.9
		ulos = lerpf(0.016, 0.0, smoothstep(0.02, kesto, _painaa.t)) + 0.016 * smoothstep(_painaa.osuu + 0.06, _painaa.osuu + NOSTO, _painaa.t) - 0.0045 * _painuma()
	return ["n_" + _sormi_nappi, "osoitus", _sormi_tf(_sormi_nappi, ulos), kesto]


## Kolikon työntö rakoon 0..1. Sormet pysähtyvät paneelin eteen, ja kolikko luistaa niiden välistä loppumatkan.
func _tyonto() -> float:
	return smoothstep(RAHA_T[1] - 0.04, RAHA_T[2], _raha_t) if _vaihe == "raha" else 0.0


func _kolikon_luisto() -> Vector3:
	return Kone.PB.z * -0.018 * smoothstep(0.45, 1.0, _tyonto())


func _sormissa(avain: String) -> String:
	if _vaihe == "raha" and (avain == "raolle" and _raha_t < RAHA_T[2] or avain == "ota" and _raha_t > RAHA_T[0] * 0.8):
		return "raha"
	return ""


func _kolikon_koko() -> float:
	return 1.13 if _raha == 5 else 1.0


var noukinta := [Vector3(0.2, -0.05, 0.04), -0.7]  # kämmenen siirto ja kierto noukkimisen ajaksi (hedelma_kuvat --osa=poiminta)


func _kammen_siirto() -> Array:
	if _vaihe != "raha" or _raha != 1:
		return [Vector3.ZERO, 0.0]
	var u := smoothstep(0.0, RAHA_T[0] * 0.8, _raha_t) * (1.0 - smoothstep(RAHA_T[0], RAHA_T[1], _raha_t))
	return [(noukinta[0] as Vector3) * u, float(noukinta[1]) * u]


func _kammen_esilla() -> bool:
	return _end_t < 0.0 and (_rajaus == "kone" or (_vaihe == "raha" and _raha == 1 and _raha_t < RAHA_T[0] + 0.1))


func _kourassa() -> int:
	return coins


# --- Käyttöliittymä ---------------------------------------------------------------------------------------------------

func _huudot() -> Dictionary:
	return HUUDOT


func _tilanne() -> String:
	return "Rahaa %s mk   ·   pelimarkkoja %d   ·   panos %d mk" % [_eur(money), pelit + voitto, panos]


func _ohjeteksti() -> String:
	var e := Settings.cap("interact")
	var pois := "   %s lopeta" % Lopetus.cap()
	match _vaihe:
		"valmis":
			var puuttuu := panos > pelit
			var t := "%s %s   %s%s panos" % [e, "raha rakoon ja pelaa" if puuttuu else "pelaa", Settings.cap("left"), Settings.cap("right")]
			if _lukko_ok:
				t += "   [1][2][3] lukitse rulla"
			return t + ("   %s voitonmaksu" % Settings.cap("forward") if pelit > 0 else "") + pois
		"voitto":
			var t := "%s pelaa voitolla" % e
			if voitto <= Voitot.TUPLA_MAX:
				t += "   %s tuplaa PIENI 1–6   %s tuplaa SUURI 8–13" % [Settings.cap("left"), Settings.cap("right")]
			if _lukko_ok:
				t += "   [1][2][3] lukitse"
			return t + "   %s voitonmaksu" % Settings.cap("forward") + pois
		"pyorii":
			return "%s pysäytä rullat" % e
		"maksaa":
			return "%s ohita" % Lopetus.cap() if _lopetus else ""
	return ""


## Rullat, näytöt ja napit jäävät näkyviin; kupla menee paneelin sivuille.
func _hud_esteet(s: Vector2) -> Array:
	var pisteet := [Kone.paneeli(-0.27, 0.0), Kone.paneeli(0.27, 0.0), Kone.paneeli(-0.27, M.V_NAUHA), Kone.paneeli(0.27, M.V_NAUHA), Kone.konsoli(-0.27, 0.07), Kone.konsoli(0.27, 0.1)]
	if _rajaus == "kouru":
		pisteet = [Vector3(-0.26, 0.48, Kone.ZF), Vector3(0.26, 0.66, Kone.ZF)]
	elif _rajaus == "tuplaus":
		pisteet.append_array([Kone.paneeli(0.09, 0.46), Kone.paneeli(0.26, 0.46)])
	return [Huutelu.este(_cam, pisteet.map(func(p: Vector3) -> Vector3: return to_global(p)), 6.0, s)]


# --- Äänet ------------------------------------------------------------------------------------------------------------

const AANET := {  # [[taajuus, voimakkuus, vaimeneminen /s], ...], kohinaisku, sen vaimeneminen, pituus (s)
	"nappi": [[[420.0, 0.4, 95.0], [1650.0, 0.35, 120.0], [3300.0, 0.15, 160.0]], 0.5, 420.0, 0.07],  # mikrokytkin
	"rako": [[[980.0, 0.4, 32.0], [2240.0, 0.4, 30.0], [4480.0, 0.25, 40.0]], 0.45, 200.0, 0.24],
	"kouru": [[[1870.0, 0.3, 20.0], [3390.0, 0.35, 17.0], [5260.0, 0.3, 22.0], [610.0, 0.3, 28.0]], 0.4, 260.0, 0.32],
	"lahto": [[[92.0, 0.6, 14.0], [184.0, 0.4, 18.0], [410.0, 0.25, 30.0]], 0.7, 38.0, 0.3],  # rullamoottorit lähtevät
	"rulla": [[[260.0, 0.4, 90.0], [720.0, 0.3, 110.0]], 0.5, 260.0, 0.05],
	"pysays": [[[118.0, 0.8, 38.0], [236.0, 0.5, 44.0], [690.0, 0.3, 60.0], [1900.0, 0.15, 90.0]], 0.6, 150.0, 0.16],  # rullan pysäytin
	"piip": [[[988.0, 0.45, 26.0], [1976.0, 0.18, 30.0], [2964.0, 0.09, 40.0]], 0.0, 100.0, 0.14],
	"kello": [[[784.0, 0.5, 9.0], [1568.0, 0.3, 11.0], [2352.0, 0.12, 16.0], [3920.0, 0.06, 26.0]], 0.05, 500.0, 0.5],
}


func _aanitaulu() -> Dictionary:
	return AANET


## Peliohjaimen poikkeukset (syote.gd): X, Y ja LB lukitsevat rullat 1–3.
func ohjaimen_asettelu() -> Dictionary:
	return {"toinen": "num1", "kyyti": "num2", "pyora": "num3"}
