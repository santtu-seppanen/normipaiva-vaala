extends RefCounted
## Uintikilpailun säännöt ja liike ilman hahmoja (uinti_game.gd piirtää, tools/testit/uinti_tasapaino.gd simuloi).
## Matka on oikeita metrejä: 50 m myötävirtaan. x = vartalon keskikohta lähtöreunasta, käsi ulottuu KASI verran edelle.
##
## Lähtö: jalat jännitetään ponkkarille ennen huutoa (lataus) ja irrotetaan, kun lähettäjä huutaa HEP. Liian pitkään jännitetty
## jalka alkaa täristä, ja ennen huutoa irronnut on varaslähtö. Liuku: pinnan alla mennään kovempaa kuin uiden, joten
## ensimmäinen veto otetaan vasta, kun vauhti on hiipunut. Uinti: vasen ja oikea vuorotellen tasaisessa tahdissa; liian
## tiheä veto räpiköi. Veto vie happea, hengitys hidastaa hetkeksi, ja ilman happea vettä menee väärään kurkkuun.
## Kilpailijat uivat samoilla säännöillä omalla tahdillaan.

const MATKA := 50.0
const KASI := 1.0  # vartalon keskeltä sormenpäihin
const LAHTO_X := -0.2
const ILMASSA := 0.8  # lento laudalta veteen (s)
const LATAUS_S := 0.7  # täysi jännitys
const TARINA_S := 2.1  # näin pitkään jalka jaksaa täydessä jännityksessä
const TAHTI := Vector2(0.5, 0.72)  # hyvän vedon väli (s)
const TIHEA := 0.28  # tätä tiheämpi on pelkkää räpiköintiä
const VETO := 0.66  # vedon antama vauhti (m/s)
const VASTUS := 0.33  # hidastuvuus = vastus * v^2
const VASTUS_LIUKU := 0.155
const LIUKU_V := Vector2(1.75, 2.35)  # liu'usta vetoon: hyvä vauhti
const LIUKU_MAX := 2.8
const HAPPI_VETO := 0.05
const HAPPI_HENKI := 0.44
const HENKI_S := 0.55  # pää kyljellä
const KAKO_S := 2.0

var u: Array[Dictionary] = []  # uimarit, 0 = pelaaja
var vaihe := "valmis"  # valmis (lähettäjä huutaa), kisa, loppu
var t := 0.0  # aika vaiheen alusta
var hep := 3.6  # huudon hetki
var varas := 0  # pelaajan varaslähdöt
var tapahtumat: Array = []  # [nimi, uimari, arvo]: peli tyhjentää joka ruutu
var jarjestys: Array[int] = []
var humala := 0.0
var _rng := RandomNumberGenerator.new()


func _init(siemen := -1) -> void:
	if siemen >= 0:
		_rng.seed = siemen
	else:
		_rng.randomize()
	for i in 3:
		u.append({"x": LAHTO_X, "v": 0.0, "vaihe": "lauta", "t": 0.0, "happi": 1.0, "puoli": "", "vali": 9.0, "laatu": 1.0, "lataus": 0.0, "pito": -1.0,
			"hyppy": 0.0, "henki": 0.0, "pyynto": false, "kako": 0.0, "aika": 0.0, "voima": 1.0, "vedot": 0, "hyvat": 0, "seuraava": 0.0, "reaktio": 0.0})
	# Jere lähtee lujaa ja hyytyy, Mikko ui tasaisesti ja kirii lopussa.
	u[1].voima = _rng.randf_range(0.9, 1.04)
	u[2].voima = _rng.randf_range(0.88, 1.0)
	_uusi_lahto()


func _uusi_lahto() -> void:
	vaihe = "valmis"
	t = 0.0
	hep = _rng.randf_range(3.3, 4.4)
	for i in 3:
		u[i].vaihe = "lauta"
		u[i].x = LAHTO_X
		u[i].v = 0.0
		u[i].t = 0.0
		u[i].pito = -1.0
		u[i].lataus = 0.0
	for i in [1, 2]:
		u[i].reaktio = _rng.randf_range(0.16, 0.42)
		u[i].hyppy = _rng.randf_range(0.5, 0.85)


## Matka seinään (sormenpäät), 0..50.
func matka(i: int) -> float:
	return clampf(u[i].x + KASI, 0.0, MATKA) if u[i].vaihe != "lauta" else 0.0


# --- Pelaaja ---------------------------------------------------------------------------------------------------------

## Jalat jännittyvät ponkkarille, kun näppäin on pohjassa.
func jannita(paalla: bool) -> void:
	var p := u[0]
	if p.vaihe != "lauta":
		return
	if paalla and p.pito < 0.0:
		p.pito = 0.0
	elif not paalla and p.pito >= 0.0:
		_irti(0)


func _irti(i: int) -> void:
	var p := u[i]
	if i == 0:
		if vaihe == "valmis" and t < hep:
			if p.pito < 0.12:  # pelkkä näpäytys ennen huutoa ei vielä heilauta ketään veteen
				p.pito = -1.0
				p.lataus = 0.0
				return
			varas += 1
			tapahtumat.append(["varas", 0, varas])
			_uusi_lahto()
			if varas >= 2:  # toisesta varaslähdöstä muut saavat etumatkaa
				for k in [1, 2]:
					u[k].reaktio = 0.05
			return
		var r := t - hep if vaihe == "valmis" else t
		p.reaktio = r
		p.hyppy = clampf(p.lataus * (0.72 + 0.28 * clampf(1.0 - (r - 0.15) / 0.55, 0.0, 1.0)) * (1.0 - 0.25 * humala), 0.0, 1.0)
	p.vaihe = "ilma"
	p.t = 0.0
	p.v = (veteen_x(p.hyppy) - LAHTO_X) / ILMASSA
	tapahtumat.append(["hyppy", i, p.hyppy])


## Kohta, jossa vartalon keskikohta painuu veteen.
static func veteen_x(laatu: float) -> float:
	return lerpf(1.7, 3.3, clampf(laatu, 0.0, 1.0))


static func mahalasku(laatu: float) -> bool:
	return laatu < 0.38


## Vetotahdin hyvyys 0..1 ajasta edelliseen vetoon.
static func tahdin_laatu(vali: float) -> float:
	if vali < TAHTI.x:
		return lerpf(0.12, 1.0, clampf((vali - TIHEA) / (TAHTI.x - TIHEA), 0.0, 1.0))
	return lerpf(1.0, 0.8, clampf((vali - TAHTI.y) / 0.5, 0.0, 1.0))


## Veto kädellä puoli ("_l" / "_r"). Palauttaa, lähtikö veto.
func veda(i: int, puoli: String) -> bool:
	var p := u[i]
	if p.kako > 0.0 or not p.vaihe in ["liuku", "uinti"]:
		return false
	if p.vaihe == "liuku":
		if p.t < 0.3:
			return false
		var hyva: bool = p.v <= LIUKU_V.y and p.v >= LIUKU_V.x - 0.15
		if p.v > LIUKU_V.y:
			p.v *= 0.8  # vauhti katkeaa, kun kädet levitetään kesken liu'un
		tapahtumat.append(["pintaan", i, 1.0 if hyva else 0.0])
		p.vaihe = "uinti"
		p.t = 0.0
		p.vali = TAHTI.x + 0.1
	elif puoli == p.puoli:
		p.v *= 0.9  # sama käsi kahdesti: vartalo kiertyy ja kämmen läpsähtää
		p.happi -= 0.02
		tapahtumat.append(["lapsi", i, 0.0])
		return false
	var q := tahdin_laatu(p.vali)
	var teho: float = q * p.voima
	if p.happi < 0.25:
		teho *= 0.82
	var henki: bool = p.pyynto
	if henki:
		p.pyynto = false
		p.henki = HENKI_S
		p.happi = minf(1.0, p.happi + HAPPI_HENKI)
		teho *= 0.62
		tapahtumat.append(["henki", i, p.happi])
	p.v += VETO * teho
	p.happi -= HAPPI_VETO * (1.0 + 0.5 * (1.0 - q)) * (1.0 + 0.35 * (humala if i == 0 else 0.0))
	p.puoli = puoli
	p.laatu = q
	p.vali = 0.0
	p.vedot += 1
	p.hyvat += 1 if q > 0.85 else 0
	tapahtumat.append(["veto", i, q])
	if p.happi <= 0.0:
		p.happi = 0.3
		p.v *= 0.6
		p.kako = KAKO_S * (1.0 + 0.3 * (humala if i == 0 else 0.0))
		p.puoli = ""
		tapahtumat.append(["kako", i, 0.0])
	return true


## Pyydä hengitystä: pää kääntyy seuraavan vedon mukana.
func hengita(i: int) -> void:
	if u[i].vaihe == "uinti" and u[i].kako <= 0.0:
		u[i].pyynto = true


# --- Kello -----------------------------------------------------------------------------------------------------------

func askel(dt: float) -> void:
	var ennen := t
	t += dt
	var p := u[0]
	if p.vaihe == "lauta" and p.pito >= 0.0:
		p.pito += dt
		p.lataus = clampf(p.pito / LATAUS_S, 0.0, 1.0)
		if p.pito > TARINA_S:
			p.lataus = maxf(0.5, 1.0 - (p.pito - TARINA_S) * 0.4)
	if vaihe == "valmis" and ennen < hep and t >= hep:
		tapahtumat.append(["hep", -1, 0.0])
	var hepista := t - hep if vaihe == "valmis" else t
	if vaihe == "valmis" and hepista >= 0.0 and u.any(func(q: Dictionary) -> bool: return q.vaihe != "lauta"):
		vaihe = "kisa"
		t = hepista
	for i in 3:
		_uimari(i, dt, hepista)
	if vaihe == "kisa" and jarjestys.size() >= 2 and not jarjestys.has(0) and u[0].x > MATKA - 12.0 and t > 70.0:
		_maaliin(0)  # kukaan ei jää jokeen ikuisesti
	if vaihe == "kisa" and jarjestys.has(0):
		vaihe = "loppu"
		t = 0.0


func _uimari(i: int, dt: float, hepista: float) -> void:
	var p := u[i]
	p.t += dt
	p.vali += dt
	p.henki = maxf(0.0, p.henki - dt)
	if vaihe != "valmis" and p.vaihe != "maali":
		p.aika = hepista if vaihe == "kisa" else p.aika + dt
	match p.vaihe:
		"lauta":
			if i > 0 and hepista >= p.reaktio:
				_irti(i)
		"ilma":
			p.x += p.v * dt
			if p.t >= ILMASSA:
				p.vaihe = "liuku"
				p.t = 0.0
				if mahalasku(p.hyppy):
					p.v = 1.35
					p.happi -= 0.2
					tapahtumat.append(["maha", i, p.hyppy])
				else:
					p.v = lerpf(2.5, 4.0, (p.hyppy - 0.38) / 0.62)
					tapahtumat.append(["veteen", i, p.hyppy])
		"liuku":
			p.v -= VASTUS_LIUKU * p.v * p.v * dt * (2.0 if mahalasku(p.hyppy) else 1.0)
			p.x += p.v * dt
			if p.t > LIUKU_MAX:
				p.vaihe = "uinti"
				p.t = 0.0
				p.vali = TAHTI.y
				tapahtumat.append(["pintaan", i, 0.0])
			elif i > 0 and p.v < 1.75 + p.laatu * 0.25:
				veda(i, "_r")
				p.seuraava = _tahti(i)
		"uinti":
			p.v -= VASTUS * p.v * p.v * dt * (1.7 if p.kako > 0.0 else 1.0)
			p.v = maxf(p.v, 0.15)  # virta vie vähän
			p.x += p.v * dt
			if p.kako > 0.0:
				p.kako -= dt
				if p.kako <= 0.0:
					p.vali = TAHTI.x
			elif i > 0 and p.vali >= p.seuraava:
				if p.happi < 0.32:
					p.pyynto = true
				veda(i, "_l" if p.puoli == "_r" else "_r")
				p.seuraava = _tahti(i)
	if p.vaihe in ["liuku", "uinti"] and p.x + KASI >= MATKA:
		_maaliin(i)


func _maaliin(i: int) -> void:
	var p := u[i]
	p.vaihe = "maali"
	p.t = 0.0
	p.x = MATKA - KASI
	p.v = 0.0
	jarjestys.append(i)
	tapahtumat.append(["maali", i, jarjestys.size()])


## Kilpailijan seuraavan vedon väli.
func _tahti(i: int) -> float:
	var osa: float = u[i].x / MATKA
	var a: float = lerpf(0.53, 0.74, osa) if i == 1 else (0.66 if osa < 0.72 else 0.52)
	return a * _rng.randf_range(0.93, 1.09)


# --- Simulointi ------------------------------------------------------------------------------------------------------

## Pelaajan paikalla botti: hajonta = vetovälin satunnaisuus (s), hosu = välin siirtymä (negatiivinen = kiire),
## hengittaa = huomaako hengittää ajoissa. Palauttaa pelaajan sijat ja ajat.
static func simuloi(n: int, siemen: int, hajonta: float, hosu: float, hengittaa: float, juopunut := 0.0) -> Dictionary:
	var tulos := {"sijat": [0, 0, 0], "aika": 0.0, "paras": 99.0, "kako": 0, "varas": 0, "muut": 0.0, "maha": 0, "huonoin": 0.0}
	for k in n:
		var m: RefCounted = (load("res://scripts/uinti_malli.gd") as GDScript).new(siemen + k)
		m.humala = juopunut
		var r := RandomNumberGenerator.new()
		r.seed = siemen * 31 + k
		var veto := 0.6
		var pito := r.randf_range(0.4, 1.1)
		var reak := 0.2 + absf(r.randfn(0.0, 0.05 + hajonta))
		var irti := false
		var kello := 0.0
		while m.vaihe != "loppu" and kello < 120.0:
			var dt := 1.0 / 60.0
			kello += dt
			var p: Dictionary = m.u[0]
			if p.vaihe == "lauta":
				if m.vaihe == "valmis" and m.t > m.hep - pito and p.pito < 0.0:
					m.jannita(true)
				if (m.t - m.hep if m.vaihe == "valmis" else m.t) >= reak and not irti and p.pito >= 0.0 and m.t > 0.0:
					m.jannita(false)
					irti = true
			elif p.vaihe == "liuku" and p.v < 2.05 + r.randfn(0.0, hajonta * 2.0):
				m.veda(0, "_l")
			elif p.vaihe == "uinti" and p.vali >= veto and p.kako <= 0.0:
				if p.happi < 0.3 and r.randf() < hengittaa:
					m.hengita(0)
				m.veda(0, "_l" if p.puoli == "_r" else "_r")
				veto = maxf(0.12, 0.6 + hosu + r.randfn(0.0, hajonta))
			m.askel(dt)
			for e: Array in m.tapahtumat:
				if e[1] == 0 and e[0] in ["kako", "maha", "varas"]:
					tulos[e[0]] += 1
			m.tapahtumat.clear()
		var sija: int = m.jarjestys.find(0)
		tulos.sijat[clampi(sija, 0, 2)] += 1
		tulos.aika += m.u[0].aika / n
		tulos.paras = minf(tulos.paras, m.u[0].aika)
		tulos.huonoin = maxf(tulos.huonoin, m.u[0].aika)
	return tulos
