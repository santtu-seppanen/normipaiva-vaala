extends RefCounted
## ATK-alkeiden (scripts/atk_game.gd) pelaaja testeille: atk_kuvat.gd ja main.gd --scene=atk.
## var a := Ajo.new(g); a.kuva = func(nimi): ...; await a.pelaa(false)

const Ruutu := preload("res://scripts/atk_ruutu.gd")

var g: Node3D
var kuva := Callable()  # func(nimi: String): ottaa kuvan
var ruutu := Callable()  # joka ruutu (mittaus)
var nimi := "Santtu"
var napit := false  # osoitin liikenäppäimillä, ei hiirellä
var kirjoittaessa := Callable()  # kutsutaan (await) nimen kirjoituksen alussa
var viat: Array = []
var loppu := false


func _init(peli: Node3D) -> void:
	g = peli
	g.bot = true
	g.testi_alas = 0
	g.finished.connect(func() -> void: loppu = true)


func ota(n: String) -> void:
	if kuva.is_valid() and not loppu:
		await kuva.call(n)


func askel() -> void:
	await Engine.get_main_loop().process_frame
	if ruutu.is_valid() and not loppu:
		ruutu.call()


func kunnes(ehto: Callable, raja := 900) -> bool:
	for i in raja:
		if loppu or ehto.call():
			return true
		await askel()
	viat.append("vaihe %s/%s jäi jumiin (tehtävä %d, aika %.1f)" % [g._vaihe, g._lv, g._tehtava, g._vt])
	return false


func hetki(n: int) -> void:
	for i in n:
		await askel()


func vaihe(v: String, t := 0.0, raja := 900) -> void:
	await kunnes(func() -> bool: return g._vaihe == v and g._vt >= t, raja)


## Osoitin ruudun pisteeseen p käden vauhdilla.
func osoita(p: Vector2, tarkkuus := 1.5) -> void:
	for i in 600:
		var d: Vector2 = p - g._r.osoitin
		if loppu or d.length() < tarkkuus:
			break
		if napit:
			g.liike = d.normalized() if d.length() > 20.0 or i % 3 == 0 else Vector2.ZERO
			tarkkuus = maxf(tarkkuus, 5.0)
		else:
			g._mouse_moved((d * 0.16).limit_length(11.0) * g.SENS / 1.05)
		await askel()
	g.liike = Vector2.ZERO


func klik(ruutuja := 4) -> void:
	g.testi_alas = 1
	g.press()
	await hetki(ruutuja)
	g.testi_alas = 0
	await hetki(3)


func tuplaklik(p: Vector2) -> void:
	await osoita(p)
	await klik()
	await hetki(4)
	await klik()


func kirjoita(t: String, vali := 9) -> void:
	for c in t:
		g.kirjain(c)
		await hetki(vali)


func odota_ruutu() -> void:
	await kunnes(func() -> bool: return g._r.kiire <= 0.0 and g._seuraava_t < 0.0)


## Koko peli (loppuun = false: jää todistukseen). virheita = mukana hidas kaksoisnapsautus, ohi raahaus, lyhyt nimi, Lopeta, väärin päin työnnetty levyke ja väärä komento.
func pelaa(virheita := false, loppuun := true) -> void:
	var r: Control = g._r
	await hetki(50)
	await ota("alku")
	await vaihe("virta", 0.75)
	await ota("virta")
	g.press()
	await kunnes(func() -> bool: return g._painettu_virta >= g.KYTKIN_T[1] + 0.05)
	await ota("virta_painettu")
	await vaihe("kaynnistys", 1.4)
	await ota("bios")
	await kunnes(func() -> bool: return g._gag_t > 1.7 or g._vaihe == "tyo")
	await ota("eino")
	await kunnes(func() -> bool: return r.tila == "lataus" and r.tila_t > 1.2 or g._vaihe == "tyo")
	await ota("lataus")
	await vaihe("tyo", 0.9)
	await ota("hiiri")
	var k: Vector2 = r.kuvake_nimi("kirjoitin").get_center() - Vector2(0, 26)
	if virheita:
		await osoita(k)
		await klik()
		await hetki(42)
		await klik()
		await hetki(20)
		await ota("hidas")
		await hetki(40)
	await tuplaklik(k)
	await ota("tiimalasi")
	await kunnes(func() -> bool: return r.auki)
	await hetki(8)
	await ota("kirjoitin")
	if virheita:
		await _raahaa(Ruutu.KOHDE.position + Vector2(-60, -50))
		await ota("ohi")
		await hetki(60)
	await _raahaa(Ruutu.KOHDE.position + Vector2(4, -3), "raahaus")
	await vaihe("kirjoitus", 0.8)
	await ota("nappis")
	if kirjoittaessa.is_valid():
		await kirjoittaessa.call()
	if virheita:
		await kirjoita("ab")
		g.enter()
		await hetki(40)
		g.pyyhi()
		await hetki(9)
		g.pyyhi()
		await hetki(20)
	await kirjoita(nimi.left(3))
	g.kirjain(nimi[3])
	await hetki(7)
	await ota("kirjain")
	await kirjoita(nimi.substr(4))
	await hetki(12)
	g.enter()
	await hetki(8)
	await ota("enter")
	await vaihe("tyo", 0.8)
	if virheita:
		await osoita(r.valikon_nimi().get_center())
		await klik()
		await osoita(r.kohta(4).get_center())
		await klik()
		await hetki(30)
		await ota("lopeta")
		await hetki(50)
	await osoita(r.valikon_nimi().get_center())
	await klik()
	await osoita(r.kohta(2).get_center())
	await ota("valikko")
	await klik()
	await hetki(20)
	await ota("ei_levyketta")
	await kunnes(func() -> bool: return g._lv == "ota" and g._lt > 0.70)
	await ota("levy_ota")
	await kunnes(func() -> bool: return g._lv == "kaanna" and g._lt > 0.4)
	await ota("levy_edessa")
	if virheita:
		g.press()
		await hetki(9)
		await ota("levy_vaarin")
		await hetki(60)
	for i in 400:
		if absf(g._rulla) < 0.03 or loppu:
			break
		g.liike = Vector2(signf(g._rulla) * (1.0 if absf(g._rulla) > 0.2 else 0.4), 0)
		await askel()
		if i == 34:
			await ota("levy_kaantyy")
	g.liike = Vector2.ZERO
	await hetki(20)
	await ota("levy_oikein")
	g.press()
	await kunnes(func() -> bool: return g._lt > g.SISAAN_T[0] - 0.02)
	await ota("levy_puolessa")
	await kunnes(func() -> bool: return g._lt > g.SISAAN_T[2] - 0.03)
	await ota("levy_tyonto")
	await vaihe("tyo", 0.8)
	await osoita(r.ilmoituksen_nappi(0).get_center())
	await ota("uudelleen")
	await klik()
	await hetki(60)
	await ota("tallentaa")
	await kunnes(func() -> bool: return r.tallessa)
	await odota_ruutu()
	await tuplaklik(r.kuvake_nimi("dos").get_center() - Vector2(0, 26))
	await vaihe("kirjoitus", 0.7)
	await ota("dos")
	if virheita:
		await kirjoita("help")
		g.enter()
		await hetki(60)
		await ota("vaara_komento")
	await kirjoita("dir")
	g.enter()
	await hetki(40)
	await ota("dir")
	await vaihe("todistus", 1.4)
	await ota("todistus")
	if not loppuun:
		return
	await hetki(20)
	g.press()
	await kunnes(func() -> bool: return loppu, 60)


func _raahaa(p: Vector2, n := "") -> void:
	var r: Control = g._r
	var ote: Vector2 = r.otsikko().get_center()
	await osoita(ote)
	g.testi_alas = 1
	g.press()
	await hetki(4)
	var kohde: Vector2 = p + ote - (r.ikkuna as Rect2).position
	if n != "":
		await osoita(ote.lerp(kohde, 0.55))
		await ota(n)
	await osoita(kohde)
	g.testi_alas = 0
	await hetki(4)
