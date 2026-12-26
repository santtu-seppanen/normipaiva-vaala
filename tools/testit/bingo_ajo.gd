extends RefCounted
## Bingoillan (scripts/bingo_game.gd) pelaaja testeille: bingo_kuvat.gd ja tools/testit/bingo.gd.
## var a := Ajo.new(g); a.kuva = func(nimi): ...; await a.pelaa()

const Lippu := preload("res://scripts/bingo_lippu.gd")

var g: Node3D
var kuva := Callable()  # func(nimi: String): ottaa kuvan
var ruutu := Callable()  # joka ruutu (mittaus)
var askelia := 1  # > 1: monta pelin askelta (1/60 s) yhdessä ruudussa
var viat: Array = []
var loppu := false


func _init(peli: Node3D) -> void:
	g = peli
	g.bot = true
	g.finished.connect(func() -> void: loppu = true)


func ota(n: String) -> void:
	if kuva.is_valid() and not loppu:
		await kuva.call(n)


func askel() -> void:
	for i in askelia - 1:
		if not loppu:
			g._process(1.0 / 60.0)
	await Engine.get_main_loop().process_frame
	if ruutu.is_valid() and not loppu:
		ruutu.call()


func hetki(n: int) -> void:
	for i in n:
		await askel()


## Odottaa ehtoa; raja pelin askelina (1/60 s).
func kunnes(ehto: Callable, raja := 1500) -> bool:
	for i in ceili(raja / float(askelia)):
		if loppu or ehto.call():
			return not loppu
		await askel()
	viat.append("jäi jumiin: vaihe %s, aika %.1f, kierros %d, numeroita %d" % [g._vaihe, g._vt, g.a.kierros, g.a.n])
	return false


func vaihe(v: String, t := 0.0, raja := 1500) -> bool:
	return await kunnes(func() -> bool: return g._vaihe == v and g._vt >= t, raja)


func numeroita(n: int) -> bool:
	return await kunnes(func() -> bool: return g.a.n >= n or g._vaihe != "peli", 4000)


## Tussi pisteeseen p käden vauhdilla.
func vie(p: Vector3) -> void:
	for i in 240:
		var karki: Vector3 = g._karki()  # humalassa kärki heiluu kohteen ympärillä: ohjataan kärkeä kuten pelaaja
		var d := Vector2(p.x - karki.x, p.z - karki.z)
		if loppu or g._vaihe != "peli" or d.length() < (0.0012 if g.drunk <= 0.0 else 0.004):
			break
		g.liike = (d * 9.0).limit_length(0.75)
		await askel()
	g.liike = Vector2.ZERO


## Leima ruutuun (kortti, indeksi).
func leimaa(k: int, i: int, nimi := "") -> void:
	await vie(Lippu.piste(k, i / 5, i % 5))
	g.press()
	await hetki(6)
	if nimi != "":
		await ota(nimi)
	await kunnes(func() -> bool: return g._leimaus < 0.0, 60)


## Leimaa kaikki huudetut, leimaamattomat numerot (vain kortilta k, jos k >= 0).
func leimaa_huudetut(vain := -1) -> void:
	for k in 3:
		if vain >= 0 and k != vain:
			continue
		for i in 25:
			if g._vaihe == "peli" and g.a.huudetut.has(g.a.kortit[k][i]) and not g.a.leimat[k][i]:
				await leimaa(k, i)


## Koko ilta. voitot = [kierros 1, kierros 2]: true = pelaajan rivi tulee ensin, false = Eilan. virheita = väärä leima, väärä huuto ja unohdettu numero.
func pelaa(voitot := [true, false], virheita := true) -> void:
	for kierros in 2:
		if not await vaihe("alku", 0.9):
			return
		await ota("%d_alku" % (kierros + 1))
		var oma: bool = voitot[kierros]
		var rivi: Array = (g.a.kortit[kierros] as Array).slice(5, 10 if kierros == 0 else 15) if oma else (g.a.salin_kortti("Eila")[0] as Array).slice(0, 5 if kierros == 0 else 10)
		g.a.rig(rivi)
		g.press()
		await numeroita(1)
		await hetki(20)
		await ota("%d_numero" % (kierros + 1))
		g.katso = true
		await hetki(45)
		await ota("%d_taulu" % (kierros + 1))
		g.katso = false
		await hetki(25)
		if oma:
			await leimaa(kierros, g.a.kortit[kierros].find(rivi[0]), "%d_leima" % (kierros + 1))
			await hetki(12)
			await ota("%d_leimattu" % (kierros + 1))
		if virheita and kierros == 0:
			await leimaa(2, 24)
			await hetki(20)
			await ota("vaara_leima")
			g.huuda_bingo()
			await hetki(50)
			await ota("vaara_huuto")
			await kunnes(func() -> bool: return g._vaara_t <= 0.0, 300)
		for n in range(2, rivi.size() + 1):
			if not await numeroita(n) or g._vaihe != "peli":
				break
			if virheita and kierros == 0 and n < rivi.size():
				continue  # numerot jäävät leimaamatta: naapuri vihjaa
			if n == rivi.size() and virheita and kierros == 0:
				await hetki(30)
				await ota("vihje")
			if oma:
				await leimaa_huudetut()
		if oma:
			await ota("%d_rivi" % (kierros + 1))
			g.huuda_bingo()
		if not await vaihe("tarkistus", 0.5, 2500):
			return
		await ota("%d_huuto" % (kierros + 1))
		if oma:
			await kunnes(func() -> bool: return g._luettu >= 3)
			await ota("%d_luku" % (kierros + 1))
			await kunnes(func() -> bool: return g._tuotu)
			await hetki(100)
			await ota("%d_emanta" % (kierros + 1))
		else:
			await hetki(100)
			await ota("%d_muu" % (kierros + 1))
		await kunnes(func() -> bool: return g.halli._ojennus > 0.70 or g._vaihe == "tulos")
		await ota("%d_ojennus" % (kierros + 1))
		if not await vaihe("tulos", 0.7):
			return
		await ota("%d_tulos" % (kierros + 1))
		await hetki(150)
		await ota("%d_tulos2" % (kierros + 1))
		g.press()
		if kierros == 0:
			await vaihe("vaihto", 0.55)
			await ota("vaihto_a")
			await kunnes(func() -> bool: return g._vt > 0.95 or g._vaihe != "vaihto")
			await ota("vaihto_b")
	if not await vaihe("loppu", 0.8):
		return
	await ota("loppu")
	g.press()
	await kunnes(func() -> bool: return loppu, 60)
