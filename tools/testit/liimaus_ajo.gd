extends RefCounted
## Filmin liimauspelin (scripts/kino_liimaus_game.gd) pelaaja testeille: liimaus_kuvat.gd ja main.gd --scene=kino.
## var a := Ajo.new(g); a.kuva = func(nimi): ...; await a.pelaa(false)

const F := preload("res://scripts/filmipuristin.gd")

var g: Node3D
var kuva := Callable()  # func(nimi: String): ottaa kuvan
var ruutu := Callable()  # joka ruutu (mittaus)
var viat: Array = []
var loppu := false


func _init(peli: Node3D) -> void:
	g = peli
	g.bot = true
	g.testi_alas = 0
	g.finished.connect(func() -> void: loppu = true)


func _ota(nimi: String) -> void:
	if kuva.is_valid() and not loppu:
		await kuva.call(nimi)


func _askel() -> void:
	await Engine.get_main_loop().process_frame
	if ruutu.is_valid() and not loppu:
		ruutu.call()


func kunnes(ehto: Callable, raja := 900) -> bool:
	for i in raja:
		if loppu or ehto.call():
			return true
		await _askel()
	viat.append("vaihe %s jäi jumiin (aika %.1f)" % [g._vaihe, g._vt])
	return false


func hetki(vaihe: String, t: float, nimi := "") -> void:
	await kunnes(func() -> bool: return g._vaihe == vaihe and g._vt >= t)
	if nimi != "":
		await _ota(nimi)


## Filmi A/D:llä paikkaan x (m).
func liu(x: float) -> void:
	for i in 1200:
		var i_ := 0 if g._vaihe == "vasen" else 1
		var d: float = x - float(g._s[i_]) - g._vapina
		if loppu or absf(d) < 0.00012:
			break
		g.liike = 0.0 if absf(d) < 0.004 and g._liike_v > 0.25 else signf(d)
		await _askel()
	g.liike = 0.0


func _paina_ja_odota() -> void:
	g.press()
	await _askel()
	await kunnes(func() -> bool: return (g._isku as Dictionary).is_empty())


## Vedä teippiä matkan yli (m huulelta liitoksen taakse); suorassa = korjataan sivuheitto.
func teippi(yli: float, suorassa := true, nimi := "") -> void:
	await kunnes(func() -> bool: return g._vaihe == "teippi" and g._vt > 0.75 and g._repi_t < 0.0)
	if not suorassa:
		g._tv = 0.006
	g.testi_alas = 1
	var kuvattu := false
	for i in 900:
		g.liike = -signf(g._tx) if suorassa and absf(g._tx) > 0.0004 else 0.0
		if loppu or -g._teipin_z() >= yli or g._repi_t >= 0.0:
			break
		if not kuvattu and nimi != "" and g._te > 0.018:
			kuvattu = true
			await _ota(nimi)
		await _askel()
	g.liike = 0.0
	if nimi != "":
		await _ota(nimi + "_vihrea")
	g.testi_alas = 0
	await _askel()


func purista(nimi := "") -> void:
	await hetki("puristus", 0.62, nimi + "_ylhaalla" if nimi != "" else "")
	g.testi_alas = 1
	if nimi != "":
		await kunnes(func() -> bool: return g._kahva > 0.5)
		await _ota(nimi + "_puolessa")
	await kunnes(func() -> bool: return g._naks)
	await _ota(nimi + "_pohjassa") if nimi != "" else null
	g.testi_alas = 0
	await kunnes(func() -> bool: return g._vaihe != "puristus")


## Koko peli. huono: ohilyönti, palanutta jää, liikaa leikattu, lyhyt teippi ja vino teippi.
func pelaa(huono := false) -> void:
	await hetki("alku", 0.8, "01_alku")
	await hetki("vasen", 0.7, "02_vasen")
	var tarvis := [int(ceil(g._palo[0])), int(ceil(g._palo[1]))]
	if huono:
		await liu(2.4 * F.JAKO)
		g.press()
		await kunnes(func() -> bool: return g._isku.is_empty() or g._isku.t > 0.2)
		await _ota("03_ohi")
		await kunnes(func() -> bool: return (g._isku as Dictionary).is_empty())
		await liu((tarvis[0] - 1) * F.JAKO)
		await _paina_ja_odota()
		await _ota("04_jai")
	await liu(tarvis[0] * F.JAKO)
	await _ota("05_vasen_kohdalla")
	g.press()
	await kunnes(func() -> bool: return g._isku.is_empty() or g._isku.t > 0.60)
	await _ota("06_terä".replace("ä", "a"))
	await kunnes(func() -> bool: return g._isku.is_empty() or g._isku.t > 0.92)
	await _ota("07_leikattu")
	await hetki("oikea", 0.6, "08_oikea")
	var o: int = tarvis[1] + (3 if huono else 0)
	await liu(-o * F.JAKO)
	await _ota("09_oikea_kohdalla")
	g.press()
	await kunnes(func() -> bool: return g._isku.is_empty() or g._isku.t > 0.60)
	await _ota("10_terao")
	await hetki("teippi", 0.6, "11_teippi")
	if huono:
		await teippi(0.007)
		await kunnes(func() -> bool: return g._repi_t > 0.25 or g._repi_t < 0.0)
		await _ota("12_lyhyt")
	await teippi(0.0125, not huono, "13_veto")
	await kunnes(func() -> bool: return g._teippi_t > 0.6 or g._vaihe != "teippi")
	await _ota("14_hieronta")
	await purista("15_kahva")
	await hetki("kaanto", 0.62, "16_nosto")
	await hetki("kaanto", 1.1, "17_kierto")
	await hetki("kaanto", 1.65, "18_nurin")
	await teippi(0.0125, true, "19_toinen")
	await purista()
	await hetki("tarkistus", 0.55, "20_ylos")
	await kunnes(func() -> bool: return g._vt > 2.6)
	await _ota("21_tarkistus")


## Yli MAX_MISSES ohilyöntiä.
func pilaa() -> void:
	await hetki("vasen", 0.5)
	await liu(2.45 * F.JAKO)
	for i in 8:
		if loppu or g._vaihe == "pieleen":
			break
		await _paina_ja_odota()
	await hetki("pieleen", 1.6, "30_pieleen")
