extends RefCounted
## EU-lomakkeen (scripts/eu_lomake_game.gd) pelaaja testeille: eu_kuvat.gd ja tools/testit/eu_hakemus.gd.
## var a := Ajo.new(g); a.kuva = func(nimi): ...; await a.pelaa([["nurmi", 0.71], ...])

const Paperit := preload("res://scripts/eu_paperit.gd")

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
	viat.append("jäi jumiin: vaihe %s, aika %.1f, solu %s, työ %s" % [g._vaihe, g._vt, g._solu, g._tyo])
	return false


func vaihe(v: String, t := 0.0, raja := 1500) -> bool:
	return await kunnes(func() -> bool: return g._vaihe == v and g._vt >= t, raja)


func kirjoitettu() -> bool:
	return await kunnes(func() -> bool: return not g.kiireinen(), 900)


## Kynä ruutuun hiirellä (px/s).
func vie(s: Vector2i) -> void:
	var c := Paperit.ruutu(s.x, s.y).get_center() + Vector2(8, 12)
	for i in 240:
		var d: Vector2 = c - g._kohta
		if loppu or g._vaihe != "taytto" or d.length() < 5.0:
			break
		g.liike = (d * 9.0).limit_length(4200.0)
		await askel()
	g.liike = Vector2.ZERO


## Rivi numeronäppäimillä: rasti E:llä ja kolme numeroa.
func rivi(i: int, kasvi: String, ha: float, nimi := "") -> void:
	await vie(Vector2i(i, Paperit.KASVIT.find(kasvi)))
	await hetki(6)
	g.press()
	if nimi != "":
		await kunnes(func() -> bool: return not g._tyo.is_empty() and g._tyo.has("m") and g._tyo.m.osuus > 0.6, 60)
		await ota(nimi + "_rasti")
	await kirjoitettu()
	var s := roundi(ha * 100.0)
	for k in 3:
		await hetki(10)
		g.numero([s / 100 % 10, s / 10 % 10, s % 10][k])
		if nimi != "" and k == 1:
			await kunnes(func() -> bool: return not g._tyo.is_empty() and g._tyo.has("m") and g._tyo.m.osuus > 0.6, 60)
			await ota(nimi + "_numero")
		await kirjoitettu()


## Numero vaihtonäppäimellä (Q) ja E:llä.
func numero_q(s: Vector2i, d: int) -> void:
	await vie(s)
	while g._haamu(s) != d:
		g._alt_action()
		await hetki(4)
	g.press()


## Koko peli. tiedot = rivi -> [kasvi, ha]; virheita = kesken jäänyt rivi, kumitus ja lomake kertaalleen takaisin.
func pelaa(tiedot: Array, virheita := true) -> void:
	if not await vaihe("alku", 0.9):
		return
	await hetki(40)
	await ota("alku")
	g.press()
	await vaihe("taytto", 1.0)
	await ota("taytto")
	for i in tiedot.size():
		if virheita and i == 1:
			g._anna()
			await hetki(20)
			await ota("kesken")
		await rivi(i, tiedot[i][0], tiedot[i][1], "r%d" % (i + 1) if i in [0, tiedot.size() - 1] else "")
		await hetki(20)
	await ota("valmis")
	if virheita:
		await vie(Vector2i(0, 5))
		await hetki(10)
		g._alt_action()
		await hetki(25)
		await ota("haamu")
		g.press()
		await kunnes(func() -> bool: return not g._tyo.is_empty() and g._tyo.vaihe == "kumi" and g._tyo.t > 0.35, 120)
		await ota("kumi")
		await kirjoitettu()
		await hetki(30)
		await ota("kumitettu")
		g.aseta(Vector2i(0, 5), roundi(float(tiedot[0][1]) * 10.0 - 0.5) % 10)
		var toinen := "kaura" if tiedot[0][0] != "kaura" else "ohra"
		g.aseta(Vector2i(0, Paperit.KASVIT.find(toinen)), 1)
		await kirjoitettu()
		g.aseta(Vector2i(0, Paperit.KASVIT.find(tiedot[0][0])), 1)
		await kirjoitettu()
		await hetki(20)
	g._anna()
	if not await vaihe("summa", 0.1, 30):
		return
	await kunnes(func() -> bool: return g._vaihe != "summa" or (not g._tyo.is_empty() and g._tyo.has("m") and g._tyo.m.osuus > 0.6), 200)
	await ota("summa")
	await vaihe("anna", 0.40)
	await ota("anna_a")
	await vaihe("anna", 0.75)
	await ota("anna_b")
	for t: Array in [[0.12, "a"], [1.3, "b"], [2.5, "c"], [3.75, "d"], [4.5, "e"]]:
		if not await kunnes(func() -> bool: return g._vaihe != "lukee" and g._vaihe != "anna" or g._vaihe == "lukee" and g._vt >= t[0], 400):
			return
		if g._vaihe == "lukee":
			await ota("lukee_" + t[1])
	if not await vaihe("varmistus", 0.8, 900):
		return
	await ota("varmistus")
	if virheita:
		g.peru()
		await vaihe("palaa", 0.65)
		await ota("palaa")
		await vaihe("taytto", 0.6)
		await ota("palasi")
		g._anna()
		if not await vaihe("varmistus", 0.7, 1200):
			return
	g.press()
	for t: Array in [[0.45, "a"], [1.0, "b"], [2.1, "c"], [3.1, "d"]]:
		await vaihe("kuittaa", t[0])
		await ota("kuittaa_" + t[1])
	for t: Array in [[0.40, "a"], [0.85, "b"], [1.40, "c"]]:
		await vaihe("kuori", t[0])
		await ota("kuori_" + t[1])
	if not await vaihe("loppu", 0.9):
		return
	await ota("loppu")
	g.press()
	await kunnes(func() -> bool: return loppu, 60)
