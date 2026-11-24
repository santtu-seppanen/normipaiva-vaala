extends "res://scripts/rikos/osa.gd"
## S2 Yliannos (Vaala): pelaajan oma olo. Vakava asia eikä vitsi.
## Jokainen lääkkeen otto (tapahtuma "otto") lisää pelin "kuormaa" lääkkeen mukaan (KUORMA, kerrottuna jatkamisen
## teholla), muu humala kertoo sen kaksinkertaiseksi ja kuorma laskee ajan myötä. VAROITUS-rajalla tulee varoitus,
## RAJA-rajalla pelaaja lyyhistyy: game._rikos_loppu("yliannos") (ELVYTETTY, "HUUMEET ON VAARALLISIA. OIKEASTI.").
## Luvut ovat pelin yksiköitä, eivät annoksia.

# Oma olo (pelin kuorma 0–RAJA).
const KUORMA := {"opiaatti": 45.0, "tramal": 15.0, "panacod": 6.0, "perv": 25.0}  # per otto, × teho (jatkettu = puolet)
const HUMALA_KERROIN := 2.0  # muu humala (yli HUMALA_RAJA) kertoo kuorman: alkoholi ja lääkkeet yhdessä
const HUMALA_RAJA := 0.3
const LASKU := 0.25  # kuormaa pois per peliminuutti (15 tunnissa)
const VAROITUS := 60.0
const RAJA := 100.0

var kuorma := 0.0
var _kuorma_t := -1.0  # kuorman aikaleima: day * 1440 + clock_min
var varoitettu := false


func _nyt() -> float:
	return game.day * 1440.0 + game.clock_min


## Kuorma nyt (laskettu ajasta, ei muuta tilaa).
func kuorma_nyt() -> float:
	if _kuorma_t < 0.0:
		return kuorma
	return maxf(0.0, kuorma - LASKU * maxf(0.0, _nyt() - _kuorma_t))


func on_event(ev: String, data: Dictionary) -> void:
	if ev == "otto":
		_otto(String(data.get("key", "")), float(data.get("pot", 1.0)))


func _otto(key: String, pot: float) -> void:
	var base: String = game._laake_base(key)
	var lisa: float = KUORMA.get(base, 0.0) * pot
	if lisa <= 0.0:
		return
	# Lääkkeen oma humala on jo lisätty (_take_laake): muu humala = arvo − lääkkeen osuus.
	var oma: float = float(game.APTEEKKI_MENU[base][4]) * pot
	var muu: float = game.tilat.value("humala") - oma
	var tupla := muu >= HUMALA_RAJA
	if tupla:
		lisa *= HUMALA_KERROIN
	kuorma = kuorma_nyt() + lisa
	_kuorma_t = _nyt()
	print("YLIANNOS otto %s teho %.2f: +%.0f%s -> kuorma %.0f" % [key, pot, lisa, " (humala ×2)" if tupla else "", kuorma])
	if kuorma >= RAJA:
		game.get_tree().create_timer(3.2).timeout.connect(_lyyhistyy.bind(tupla))
	elif kuorma >= VAROITUS and not varoitettu:
		varoitettu = true
		game.get_tree().create_timer(3.2).timeout.connect(_varoita.bind(tupla))


func _varoita(tupla: bool) -> void:
	if game.state == "cutscene":
		return
	game._show_message("Olo on outo: hengitys hidastuu ja silmät painaa. Nyt ei enää yhtään mitään.%s" %
		(" Viina ja lääkkeet yhdessä on huono yhdistelmä." if tupla else ""), 4.5)
	Sfx.play("glass", -12.0, 0.6)


func _lyyhistyy(tupla: bool) -> void:
	if game.state == "cutscene" or kuorma_nyt() < RAJA:
		return
	game._show_message("Maailma pimenee...", 2.0)
	game.get_tree().create_timer(1.8).timeout.connect(func() -> void:
		kuorma = 0.0
		varoitettu = false
		game._rikos_loppu("yliannos", "Otit liikaa%s. Hengitys katkesi." % (", ja vielä viinan päälle" if tupla else "")))


func aamu(_at_m: bool) -> String:
	kuorma = 0.0
	_kuorma_t = -1.0
	varoitettu = false
	return ""


func riskit() -> Dictionary:
	var k := kuorma_nyt()
	if k <= 0.0:
		return {}
	var rivit := ["Olo: kuorma %d/%d%s. Laskee ajan myötä." % [roundi(k), roundi(RAJA),
		" (VAROITUS: ei enää mitään)" if k >= VAROITUS else ""],
		"Viina ja lääkkeet yhdessä: kuorma kaksinkertainen."]
	return {"otsikko": "Olo", "mittari": clampf(k / RAJA, 0.0, 1.0), "rivit": rivit}


func save_to(cfg: ConfigFile) -> void:
	cfg.set_value("rikos_yliannos", "tila", {"kuorma": roundi(kuorma_nyt())})


func load_from(cfg: ConfigFile) -> void:
	var d := _ints(cfg.get_value("rikos_yliannos", "tila", {}))
	kuorma = float(d.get("kuorma", 0))
	_kuorma_t = _nyt() if kuorma > 0.0 else -1.0
	varoitettu = kuorma >= VAROITUS
