extends Node3D
## Golflyönnin avainasentojen sovitus nivelrajoihin: hakee golf_lyonti.gd:n taulukoihin ranteiden, kyynärpäiden ja lavan kulmat,
## joilla molemmat kädet pysyvät mailassa eikä nivelet.gd rajaa asentoa. Tulostaa rivit (SOVITUS), jotka kopioidaan
## taulukkoon. Ajo: tools/testit/aja.sh tscn tools/testit/golf_sovitus.tscn [--putti]

const Looks := preload("res://scripts/looks.gd")
const Lyonti := preload("res://scripts/golf_lyonti.gd")

const SARAKKEET := {2: 5.0, 3: 10.0, 4: 14.0, 5: 0.03, 8: 45.0, 9: 45.0, 10: 25.0}  # sarake: alkuaskel
var ly: RefCounted


func _ready() -> void:
	var ch := Looks.make(self, Looks.JONI)
	for k in 4:
		await get_tree().process_frame
	var putti := OS.get_cmdline_user_args().has("--putti")
	ly = Lyonti.new(ch, "putti" if putti else "rauta")
	ly.aseta(Vector3.ZERO, Vector3(-1, 0, 0))
	var alku: Array = ly.rivit.duplicate(true)
	var paras := INF
	var paras_r: Array = []
	var paras_o: Array = []
	var t0 := Time.get_ticks_msec()
	var kokeet := []  # [vasen, oikea, vinous, kallistus]
	for kv: float in ([0.0, 15.0] if not putti else [-60.0, -30.0, 0.0]):
		for ko: float in ([-20.0, 0.0] if not putti else [-80.0, -40.0, 0.0]):
			for vi: float in [0.4, 0.6]:
				for ka: float in ([0.52, 0.6] if not putti else [0.72, 0.86]):
					kokeet.append([kv, ko, vi, ka])
	for ki: Array in kokeet:
		_aseta(alku, ki)
		var e := _hae(alku, 2)
		print("OTE %s: virhe %.3f (%d ms)" % [ki, e, Time.get_ticks_msec() - t0])
		if e < paras:
			paras = e
			paras_r = ly.rivit.duplicate(true)
			paras_o = ki
		await get_tree().process_frame
	_aseta(paras_r, paras_o)
	var loppu := _hae(alku, 7)
	print("SOVITUS ote %s, virhe %.3f" % [paras_o, loppu])
	for i in ly.rivit.size():
		var r: Array = ly.rivit[i]
		ly.asento(r[0])
		print("SOVITUS %s | vasen %.3f m %.0f°, oikea %.3f m %.0f°, lapa %s" % [str(r.map(func(v: float) -> float: return snappedf(v, 0.001))),
			ly.virhe._l[0], rad_to_deg(ly.virhe._l[1]), ly.virhe._r[0], rad_to_deg(ly.virhe._r[1]),
			(ly.maila.get_node("Lapa") as Node3D).global_position.snapped(Vector3.ONE * 0.001)])
	print("TESTI valmis")
	get_tree().quit()


func _aseta(rivit: Array, ki: Array) -> void:
	ly.rivit = rivit.duplicate(true)
	ly.ote_kierto = [ki[0], ki[1]]
	ly.vinous = ki[2]
	ly.kallistus = ki[3]
	ly._c0 = Vector3.ZERO
	ly.sovita_ote()
	ly.aseta(Vector3.ZERO, Vector3(-1, 0, 0))


func _hae(alku: Array, kierroksia: int) -> float:
	var summa := 0.0
	for i in ly.rivit.size():
		var askel := 1.0
		var e := _virhe(i, alku)
		for k in kierroksia:
			for s: int in SARAKKEET:
				for v: float in ([-1.0, 1.0] if s < 8 or k > 0 else [-3.0, -2.0, -1.0, 1.0, 2.0, 3.0, 4.0]):
					var vanha: float = ly.rivit[i][s]
					ly.rivit[i][s] = vanha + v * askel * float(SARAKKEET[s])
					var u := _virhe(i, alku)
					if u < e:
						e = u
					else:
						ly.rivit[i][s] = vanha
			for v: float in [-1.0, 1.0, 2.0, -2.0]:  # käsivarret ja ranteet vastakkain: lapa pysyy paikallaan
				var va: float = ly.rivit[i][3]
				var vw: float = ly.rivit[i][4]
				ly.rivit[i][3] = va + v * askel * 8.0
				ly.rivit[i][4] = vw - v * askel * 8.0
				var u := _virhe(i, alku)
				if u < e:
					e = u
				else:
					ly.rivit[i][3] = va
					ly.rivit[i][4] = vw
			askel *= 0.7
		summa += e
	return summa


## Virhe: käsi irti otteesta ja väännetty ranne; pieni hinta, kun ollaan kaukana halutusta heilautuksesta.
func _virhe(i: int, alku: Array) -> float:
	var r: Array = ly.rivit[i]
	ly.asento(r[0])
	var e := 0.0
	for lr: String in ly.virhe:
		e += float(ly.virhe[lr][0]) * 12.0 + float(ly.virhe[lr][1]) * 0.8
	# Lapa pallon kohdalla tähtäyksessä ja osumassa, muualla mailan suunta alkuperäisen lähellä.
	var ero := absf(float(r[3]) + float(r[4]) - float(alku[i][3]) - float(alku[i][4]))
	e += ero * (0.05 if r[0] in [0.0, 2.0] or ly.putti() else 0.006)
	e += absf(float(r[4]) - float(alku[i][4])) * 0.002 + absf(float(r[5]) - float(alku[i][5])) * 1.5 + absf(float(r[2]) - float(alku[i][2])) * 0.01 + absf(float(r[10])) * (0.05 if r[0] in [0.0, 2.0] or ly.putti() else 0.004)
	if r[0] in [0.0, 2.0]:  # lapa maahan pallon taakse
		var la: Vector3 = (ly.maila.get_node("Lapa") as Node3D).global_position
		e += absf(la.y - 0.004) * 12.0 + Vector2(la.x, la.z).length() * 8.0
	if i > 0:
		e += (absf(float(r[8]) - float(ly.rivit[i - 1][8])) + absf(float(r[9]) - float(ly.rivit[i - 1][9]))) * 0.002
	return e
