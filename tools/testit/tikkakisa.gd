extends Node3D
## Tikkakisan tasapaino (scripts/darts_game.gd): sadat kisat ilman piirtoa ihmisen kaltaisella heittäjällä. Heittäjä näkee
## tähtäimen viiveellä, korjaa sitä hiirellä rajallisella nopeudella ja heittää, kun tähtäin näyttää olevan kohdalla tai kun hän
## kyllästyy odottamaan; huolellinen ja mestari käyttävät keskittymistä. Tulostaa voitto-osuudet ja pisteiden keskiarvot
## taitotason ja alkuhumalan mukaan.
## Vika (TESTI VIKA): huolellinen ei voita 35-65 % selvänä aloitetuista kisoista, mestari ei voita useammin kuin aloittelija,
## tai kisassa ei juoda kuutta kaljaa.
## Ajo: tools/testit/aja.sh --headless tscn tools/testit/tikkakisa.tscn --peli=darts|mokki [--n=60]

const DartsGame := preload("res://scripts/darts_game.gd")
const Kippis := preload("res://scripts/kippis.gd")
const DT := 1.0 / 30.0
## viive (s), korjausnopeus (1/s), hyväksytty heitto (m, mökkitikassa x 2), odotus enintään (s), keskittyy
const TAIDOT := {"aloittelija": [0.38, 1.6, 0.05, 2.5, false], "huolellinen": [0.25, 3.0, 0.022, 4.5, true], "mestari": [0.17, 5.0, 0.013, 6.0, true]}


func _ready() -> void:
	var peli := "darts"
	var n := 60
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--peli="):
			peli = a.trim_prefix("--peli=")
		elif a.begins_with("--n="):
			n = a.trim_prefix("--n=").to_int()
	seed(1996)
	if "--hajonnat" in OS.get_cmdline_user_args():
		_hajonnat(peli)
	var vikoja := 0
	var voitot := {}
	for humala: float in [0.0, 0.5]:
		for taito: String in TAIDOT:
			var v := 0
			var omat := 0.0
			var santun := 0.0
			var kesto := 0.0
			for i in n:
				var r := _kisa(peli, TAIDOT[taito], humala)
				v += int(r[0] > r[1])
				omat += r[0]
				santun += r[1]
				kesto += r[3]
				if r[2] != DartsGame.BEERS:
					print("TESTI VIKA kisassa juotiin %d kaljaa" % r[2])
					vikoja += 1
			voitot["%s%.1f" % [taito, humala]] = float(v) / n
			print("TIKKA %s alkuhumala %.1f %-12s voittaa %3.0f %%, oma %5.1f, Santtu %5.1f, kesto %3.0f s" % [peli, humala, taito, 100.0 * v / n, omat / n, santun / n, kesto / n])
			await get_tree().process_frame
	if voitot["huolellinen0.0"] < 0.35 or voitot["huolellinen0.0"] > 0.65:
		print("TESTI VIKA huolellinen heittäjä voittaa %.0f %%, pitäisi olla noin puolet" % (voitot["huolellinen0.0"] * 100.0))
		vikoja += 1
	if voitot["mestari0.0"] <= voitot["aloittelija0.0"]:
		print("TESTI VIKA taito ei vaikuta")
		vikoja += 1
	print("TESTI valmis, vikoja %d" % vikoja)
	get_tree().quit()


## Santun keskiarvo hajonnan mukaan (viritykseen): --hajonnat.
func _hajonnat(peli: String) -> void:
	for s: float in [0.012, 0.016, 0.02, 0.025, 0.03, 0.035, 0.04, 0.05, 0.06]:
		var summa := 0.0
		for i in 6000:
			var p := (Vector2(0, 0.103) if peli == "darts" else Vector2.ZERO) + Vector2(randfn(0.0, s), randfn(0.0, s))
			summa += float((DartsGame.score(p) if peli == "darts" else DartsGame.score_mokki(p))[0])
		print("TIKKA %s hajonta %.3f: %.2f pistettä heitolta, kisassa %.0f" % [peli, s, summa / 6000.0, summa / 6000.0 * (9 if peli == "darts" else 15)])


## Yksi kisa: [omat pisteet, Santun pisteet, kaljat, kesto s ilman juontia].
func _kisa(peli: String, taito: Array, humala: float) -> Array:
	var g: Node3D = DartsGame.new()
	g.mode = peli
	g.drunk = humala
	g.ilman_hahmoja = true
	g.board_center = Vector3(0, 1.5, 0)
	add_child(g)
	g.set_process(false)
	var kohde := Vector2(0, 0.103) if peli == "darts" else Vector2.ZERO
	var raja: float = float(taito[2]) * (2.0 if peli == "mokki" else 1.0)
	var naky: Array = []  # tähtäimen virheet viiveellä
	var viive := int(float(taito[0]) / DT)
	var odotus := 0.0
	var t := 0.0
	while g._phase != "end" and t < 600.0:
		if g._phase == "drink":
			g._drink_t = Kippis.KESTO
			g.drunk = minf(g._drunk_target, g.drunk + DartsGame.ABSORB * Kippis.KESTO)  # kippiksen aikana imeytyvä humala
		elif g._phase == "aim":
			odotus += DT
			var virhe: Vector2 = g._aim + g._sway() - kohde
			naky.append(virhe)
			if naky.size() > viive:
				var nahty: Vector2 = naky.pop_front()
				g._aim -= (nahty * float(taito[1]) * DT).limit_length(0.5 * DT)
				Touch.aim = bool(taito[4]) and odotus > 0.6
				if odotus > 0.8 and (nahty.length() < raja or odotus > float(taito[3])):
					g._throw()
					odotus = 0.0
					naky.clear()
		else:
			Touch.aim = false
		g._process(DT)
		t += DT
	Touch.aim = false
	var omat := 0
	for r: int in g._rounds:
		omat += r
	var tulos := [omat, g._santtu, g.beers, t]
	g.queue_free()
	return tulos
