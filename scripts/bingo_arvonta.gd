extends RefCounted
## Bingoillan säännöt ilman kuvaa (bingo_game.gd): kortit, arvonta, salin muiden pelaajien kortit ja huudot. 75 numeroa, sarakkeet B 1–15,
## I 16–30, N 31–45, G 46–60, O 61–75. Kierros 1: yksi rivi (vaaka, pysty tai lävistäjä), kierros 2: kaksi riviä samalla kortilla.
## Salin pelaajat (RIVALS) pelaavat oikeilla korteilla samoista numeroista: kun jonkun kuvio täyttyy, hän huutaa pienen viiveen päästä.
## Täydellinen pelaaja voittaa noin joka kolmannen kierroksen (simulate_round, tools/testit/bingo.gd).

const LETTERS := ["B", "I", "N", "G", "O"]
const CARDS := 3
const RIVALS := [["Eila", 2], ["Raili", 1], ["Martta", 1], ["Veikko", 1], ["Aune", 1]]
const ROUNDS := [
	{"nimi": "Yksi rivi", "rivit": 1, "vali": 2.8, "palkinto": "kahvipaketti ja lenkkimakkara"},
	{"nimi": "Kaksi riviä", "rivit": 2, "vali": 2.5, "palkinto": "K-kaupan ostokortti"},
]
const SHOUT_DELAY := Vector2(1.2, 2.6)  # salin pelaajan huuto kuvion täyttymisestä (s)

var rng := RandomNumberGenerator.new()
var kierros := 0
var kortit: Array = []  # [kortti][r * 5 + c] = numero
var leimat: Array = []  # [kortti][r * 5 + c] = leimattu
var salin: Array = []  # {"nimi", "kortit": [[25]]}
var jarjestys: Array = []
var n := 0  # huudettuja
var huudetut := {}  # numero -> monesko
var huuto := {}  # salin huuto tulossa: {"nimi", "viive"}


func _init(siemen := -1) -> void:
	if siemen >= 0:
		rng.seed = siemen
	else:
		rng.randomize()


static func rivijoukot() -> Array:
	var out: Array = []
	for r in 5:
		out.append([r * 5, r * 5 + 1, r * 5 + 2, r * 5 + 3, r * 5 + 4])
	for c in 5:
		out.append([c, 5 + c, 10 + c, 15 + c, 20 + c])
	out.append([0, 6, 12, 18, 24])
	out.append([4, 8, 12, 16, 20])
	return out


static func nimi(num: int) -> String:
	return "%s %d" % [LETTERS[(num - 1) / 15], num]


## Bingokortti: joka sarakkeessa viisi eri numeroa sarakkeen viidentoista joukosta, nousevassa järjestyksessä.
func _kortti() -> Array:
	var card: Array = []
	card.resize(25)
	for c in 5:
		var pool: Array = range(c * 15 + 1, c * 15 + 16)
		_sekoita(pool)
		var pick: Array = pool.slice(0, 5)
		pick.sort()
		for r in 5:
			card[r * 5 + c] = pick[r]
	return card


func _sekoita(l: Array) -> void:
	for i in range(l.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var tmp: Variant = l[i]
		l[i] = l[j]
		l[j] = tmp


func uusi_kierros(i: int) -> void:
	kierros = i
	kortit.clear()
	leimat.clear()
	salin.clear()
	for k in CARDS:
		kortit.append(_kortti())
		var tyhjat: Array = []
		tyhjat.resize(25)
		tyhjat.fill(false)
		leimat.append(tyhjat)
	for rv: Array in RIVALS:
		var cs: Array = []
		for k in int(rv[1]):
			cs.append(_kortti())
		salin.append({"nimi": rv[0], "kortit": cs})
	jarjestys = range(1, 76)
	_sekoita(jarjestys)
	n = 0
	huudetut.clear()
	huuto = {}


func tarvitaan() -> int:
	return int(ROUNDS[kierros].rivit)


## Kortin valmiit rivit: kaikki numerot huudettu ja, jos leimat annetaan, leimattu.
func rivit(kortti: Array, merkit: Variant = null) -> Array:
	return rivijoukot().filter(func(s: Array) -> bool:
		return s.all(func(i: int) -> bool: return huudetut.has(kortti[i]) and (merkit == null or merkit[i])))


## Pelaajan kortti, jolla kierroksen kuvio on leimattu (-1 = ei ole).
func bingo_card() -> int:
	for k in CARDS:
		if rivit(kortit[k], leimat[k]).size() >= tarvitaan():
			return k
	return -1


## Kortti, jolla kuvio on huudettu mutta ei leimattu (-1 = ei ole).
func leimaamaton() -> int:
	for k in CARDS:
		if rivit(kortit[k]).size() >= tarvitaan():
			return k
	return -1


## Seuraava numero (0 = pallot loppu). Täyttyvä salin kuvio laittaa huudon tulolle.
func kutsu() -> int:
	if n >= jarjestys.size():
		return 0
	var num: int = jarjestys[n]
	n += 1
	huudetut[num] = n
	if huuto.is_empty():
		for rv: Dictionary in salin:
			for k: Array in rv.kortit:
				if rivit(k).size() >= tarvitaan():
					var v := rng.randf_range(SHOUT_DELAY.x, SHOUT_DELAY.y)
					if huuto.is_empty() or v < float(huuto.viive):
						huuto = {"nimi": rv.nimi, "viive": v}
	return num


func salin_kortti(nimi_: String) -> Array:
	for rv: Dictionary in salin:
		if rv.nimi == nimi_:
			return rv.kortit
	return []


## Montako numeroa parhaasta kortista puuttuu kierroksen kuvioon.
func puuttuu(omat: Array) -> int:
	var paras := 99
	for k: Array in omat:
		var m: Array = rivijoukot().map(func(s: Array) -> int:
			return s.filter(func(i: int) -> bool: return not huudetut.has(k[i])).size())
		m.sort()
		var yht := 0
		for j in tarvitaan():
			yht += int(m[j])
		paras = mini(paras, yht)
	return paras


## Häviön kerronta: paljonko pelaajalta jäi.
func puuttui_teksti() -> String:
	var p := puuttuu(kortit)
	if p <= 0:
		return "huuto väliin, vaikka kuvio oli jo huudettu"
	return "yksi numero vaille" if p == 1 else "%d numeroa vaille" % p


## Vanhin huudettu numero, joka on pelaajan kortilla leimaamatta: [kortti, ruutu, numero, montako numeroa sitten] tai tyhjä.
func unohtunut() -> Array:
	var out: Array = []
	for k in CARDS:
		for i in 25:
			var num: int = kortit[k][i]
			if huudetut.has(num) and not leimat[k][i]:
				var ika: int = n - int(huudetut[num])
				if out.is_empty() or ika > int(out[3]):
					out = [k, i, num, ika]
	return out


## Testi: arvonta alkaa näillä numeroilla (loput entisessä järjestyksessä).
func rig(alku: Array) -> void:
	jarjestys = alku.duplicate() + jarjestys.filter(func(x: int) -> bool: return not x in alku)


func leimaa_huudetut() -> void:
	for k in CARDS:
		for i in 25:
			if huudetut.has(kortit[k][i]):
				leimat[k][i] = true


## Testin simulaatio: täydellinen pelaaja (leimaa kaiken, huutaa heti) voittaa, jos hänen kuvionsa täyttyy samalla tai aiemmalla
## numerolla kuin salin muiden. Palauttaa [voittiko pelaaja, huudettuja numeroita].
func simulate_round(i: int) -> Array:
	uusi_kierros(i)
	while n < 75:
		kutsu()
		leimaa_huudetut()
		if bingo_card() >= 0:
			return [true, n]
		if not huuto.is_empty():
			return [false, n]
	return [false, n]
