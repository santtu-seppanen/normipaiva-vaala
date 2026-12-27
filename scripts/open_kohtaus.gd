extends "res://scripts/golf_kohtaus.gd"
## Neittävän Openin välikohtaukset klubitalon edessä (rikos/porukka_open.gd): avajaiset (banderolli, pokaali kannolla, Joni puhuu
## Sandels-salkuista ladotulta korokkeelta ja ryhmät jaetaan) ja palkintojenjako voittajan mukaan. Testikohdat: "open_avaus", "open_pokaali",
## "open_ryhma", "open_palkinto", "open_nosto".

const Salkku := preload("res://scripts/sandels_salkku.gd")
const KANTO := Vector3(-0.55, 0, -2.35)  # pokaalin kanto
const KOROKE := Vector3(-1.45, 0, -2.0)
const KOROKE_H := Salkku.KOROKE_H
const PUOLET := Vector2(-1.0, -0.1)

const AVAUS := [
	["joni", "Hyvät kilpailijat! Tervetuloa Neittävän Openiin!"],
	["kalle", "Saako tuosta purkista juoda?"],
	["joni", "Se on pokaali!"],
	["santtu", "Siinä oli mun kahvit."],
	["esa", "Kolme väylää. Kaikki lyönnit lasketaan. Kaikki."],
	["isanta", "Lypsylle viideks."],
	["joni", "Eka ryhmä: Esa, Kalle ja Santtu. Vika ryhmä: isäntä, mää ja Sinä. Vika ryhmä on aina se jännin."],
]
const UUSI_AVAUS := [["joni", "Neittävän Open! Pokaali on pesty ja nimet on kaiverrettu!"], ["esa", "Kolme väylää. Samat lyönnit. Lasketaan."]]
## Palkintojenjaon repliikit voittajan mukaan: Jonin julistus on ensin kaikissa.
const PALKINTO := {
	"pelaaja": [["joni", "Ja voittaja on… en mää. Se oot sää!"], ["esa", "Laskin kahesti. Pitää paikkansa."], ["kalle", "Perkele, poika! Nosta se purkki!"]],
	"joni": [["joni", "Ja voittaja on… hetkinen. Se oon MÄÄ!"], ["esa", "Laskin kolmesti. Pitää paikkansa."], ["joni", "Tasotus 26! Ei ennää! Kirjota Esa, kirjota!"]],
	"esa": [["joni", "Ja voittaja on… Esa. Esa! Sää et ees pidä golfista!"], ["esa", "En."], ["kalle", "Siinä mies, joka ei turhia huitonu."]],
	"kalle": [["joni", "Ja voittaja on… Korpi-Kalle?"], ["kalle", "Halkoja hakatessa oppii. Onko tässä vettä vai kahvia?"], ["esa", "Pokaali on tyhjä."]],
	"isanta": [["joni", "Ja voittaja on… Kaisuan isäntä!"], ["isanta", "No niin. Nyt mää meen lypsylle."], ["joni", "Ota pokaali! Isäntä! Ota ees pokaali!"]],
	"santtu": [["joni", "Ja voittaja on… Santtu!"], ["santtu", "Mun purkki, mun pokaali. Näin sen pitiki mennä."], ["esa", "Niin piti."]],
}

var pokaali: Node3D


func _maa_asetus() -> void:
	_nosto = 0.0
	_ground = func(p: Vector3) -> Vector3:
		var l: Vector3 = mokki.to_local(p)
		return mokki.to_global(Vector3(l.x, rata.maa(l.x, l.z), l.z))


## Kentän reuna juhlakunnossa: klubitalo on paikallaan (golf_paikat.gd), kohtaus tuo kannon, korokkeen ja banderollin.
func _juhla(pokaali_kannolla: bool) -> Dictionary:
	_maa_asetus()
	var p := Paikat.new()
	p.maa = Mokki.mesh_h
	rata.add_child(p)
	p.klubi(KLUBI, PUOLET)
	_poista_lopuksi = p
	var st := _lava(KLUBI, PUOLET)
	juhlapaikka(st.g, st.on_ground)
	pokaali = Mallit.pokaali()
	if pokaali_kannolla:
		st.g.add_child(pokaali)
		pokaali.position = st.on_ground.call(KANTO) + Vector3(0, 0.62, 0)
		pokaali.rotation.y = PI + 0.25
	return st


## Banderolli, kanto ja Sandels-salkuista ladottu koroke klubitalon kehykseen (myös kisapäivänä paikalla, golf_paikat.gd).
static func juhlapaikka(g: Node3D, on_ground: Callable) -> void:
	var ba := Mallit.banderolli("NEITTÄVÄN OPEN", 3.6, 4.25)  # katon yläpuolelle, ettei klubitalon kyltti peitä tekstiä
	g.add_child(ba)
	ba.position = on_ground.call(Vector3(0, 0, 1.25))
	var k: Vector3 = on_ground.call(KANTO)
	B.mesh(g, B.cyl(0.17, 0.2, 0.86, 20), k + Vector3(0, 0.19, 0), Color(0.88, 0.87, 0.82))  # koivupölkky, juuri maassa
	for i in 6:
		B.mesh(g, B.boxm(Vector3(0.09, 0.02, 0.02)), k + Vector3(sin(i * 1.9) * 0.182, 0.12 + i * 0.075, -absf(cos(i * 1.9)) * 0.182), Color(0.12, 0.11, 0.1), Vector3(0, rad_to_deg(-atan2(sin(i * 1.9), absf(cos(i * 1.9)))), 0))
	B.mesh(g, B.cyl(0.165, 0.165, 0.006, 20), k + Vector3(0, 0.617, 0), Color(0.80, 0.66, 0.46))
	var koroke := Salkku.koroke()
	g.add_child(koroke)
	koroke.position = on_ground.call(KOROKE)


## Osallistujat kaaressa: Joni korokkeella ruudun vasemmassa laidassa, muut oikealla, kasvot Joniin päin ja osin kameraan.
func _vaki(st: Dictionary, korokkeella: String) -> void:
	var paikat := {"esa": Vector3(-2.55, 0, -1.75), "isanta": Vector3(0.45, 0, -1.75), "santtu": Vector3(1.2, 0, -2.05), "kalle": Vector3(2.0, 0, -1.8),
		"pelaaja": Vector3(2.75, 0, -2.35), "joni": Vector3(0.45, 0, -1.75)}
	for id: String in ["joni", "esa", "isanta", "santtu", "kalle", "pelaaja"]:
		var at: Vector3 = paikat[id]
		if id == korokkeella:
			at = KOROKE
		elif id == "joni" and korokkeella != "joni":
			at = paikat.get(korokkeella)  # voittajan paikalle
		var katse := Vector3(-0.8, 0, -5.4) if id == korokkeella or id == "esa" else Vector3(-1.6, 0, -4.6)
		var c := _hahmo(st, id, at, katse)
		if id == korokkeella:
			c.position.y += KOROKE_H
	Ote.hold(hahmot.santtu, "_r", preload("res://scripts/laavu_porukka.gd").sandels(), 0.033, Vector3(0, 0.06, 0), {"pysty": 1.0})
	Ote.hold(hahmot.kalle, "_l", preload("res://scripts/laavu_porukka.gd").kuksa(), 0.036, Vector3(0, 0.035, 0), {"pysty": 1.0})


func avaus(uusinta: bool, done: Callable) -> void:
	cs._begin()
	await cs._fade_to(1.0, 0.5)
	for n in cs.hide_nodes:
		if is_instance_valid(n):
			n.visible = false
	var st := _juhla(true)
	_vaki(st, "joni")
	cs._cam.fov = 46.0
	cs._cam.current = true
	cs._fade_to(0.0, 0.5)
	Sfx.play_at(st.tg.call(Vector3(0, 1, -2)), "aplodit", -10.0)
	var alku := Vector3(1.9, 1.7, -7.6)
	var laaja := Vector3(0.7, 1.75, -8.6)
	var katse := Vector3(0.2, 1.55, -1.4)
	await cs._farm_move(st, alku, laaja, katse, katse, 2.2)
	await cs._testikohta("open_avaus")
	var rep: Array = UUSI_AVAUS if uusinta else AVAUS
	for i in rep.size():
		var id: String = rep[i][0]
		if not uusinta and i == 1:  # pokaali lähikuvaan: Kallen ja Jonin väliin
			var pk: Vector3 = st.on_ground.call(KANTO) + Vector3(0, 0.75, 0)
			await cs._farm_move(st, pk + Vector3(0.35, 0.28, -1.25), pk + Vector3(0.18, 0.22, -1.05), pk + Vector3(0.0, 0.05, 0), pk + Vector3(0, 0.03, 0), 1.6)
			await cs._testikohta("open_pokaali")
			var kb: Vector3 = Vector3(1.0, 1.65, -5.6)
			await cs._farm_move(st, kb, kb, Vector3(0.4, 1.4, -1.9), Vector3(0.4, 1.4, -1.9), 0.05)
		if not uusinta and i >= 4:  # Esa ja isäntä lähikuvassa, ryhmäjako taas laajassa
			if i < 6:
				await _lahikuva(st, id)
			else:
				var ylos := katse + Vector3(0, 0.6, 0)  # hahmot alemmas: nelirivinen kupla ei peitä puhujan kasvoja
				await cs._farm_move(st, laaja, laaja, ylos, ylos, 0.05)
		await _puhu(st, id, rep[i][1])
		if not uusinta and i == 5:
			await cs._testikohta("open_ryhma")
	await cs._fade_to(1.0, 0.4)
	st.bubble.queue_free()
	await cs._end(done)
	siivoa()
	_pura()


## Voittaja korokkeella pokaali kädessä; pelaaja seisoo muiden joukossa, jos ei voittanut.
func palkinto(voittaja: String, done: Callable) -> void:
	cs._begin()
	await cs._fade_to(1.0, 0.5)
	for n in cs.hide_nodes:
		if is_instance_valid(n):
			n.visible = false
	var st := _juhla(true)
	_vaki(st, voittaja)
	cs._cam.fov = 46.0
	cs._cam.current = true
	var laaja := Vector3(0.7, 1.75, -8.4)
	var katse := Vector3(0.2, 1.55, -1.4)
	await cs._farm_move(st, laaja, laaja, katse, katse, 0.05)
	cs._fade_to(0.0, 0.5)
	var rep: Array = PALKINTO[voittaja]
	await _puhu(st, rep[0][0], rep[0][1])
	await cs._testikohta("open_palkinto")
	# Pokaali voittajalle: sama asento, kuva lähemmäs ja kohti korokkeen hahmoa.
	var v: Node3D = hahmot[voittaja]
	pokaali.get_parent().remove_child(pokaali)
	pokaali.rotation = Vector3.ZERO
	Ote.hold(v, "_r", pokaali, 0.0525, Vector3(0, 0.155, 0), {"pysty": 1.0})
	_nosta(v)
	Sfx.palaute("voitto")
	Sfx.play_at(v.global_position + Vector3(0, 1, 0), "aplodit", -6.0)
	var paa: Vector3 = v.position + Vector3(0, 1.6, 0)
	await cs._farm_move(st, Vector3(-0.4, 1.8, -5.4), Vector3(-0.7, 1.85, -4.7), paa + Vector3(0.45, -0.1, 0), paa + Vector3(0.35, 0.0, 0), 2.4)
	await cs._testikohta("open_nosto")
	for i in range(1, rep.size()):
		if i == 1 and rep[i][0] != voittaja:  # kommentti puhujasta, viimeinen repliikki koko porukasta
			await _lahikuva(st, rep[i][0])
		else:
			await cs._farm_move(st, Vector3(0.6, 1.7, -7.2), Vector3(0.6, 1.7, -7.2), Vector3(0.1, 1.5, -1.6), Vector3(0.1, 1.5, -1.6), 0.05)
		await _puhu(st, rep[i][0], rep[i][1])
	await cs._fade_to(1.0, 0.5)
	st.bubble.queue_free()
	await cs._end(done)
	siivoa()
	_pura()


## Puolikuva puhujasta: kamera hänen edessään hieman sivussa, kupla mahtuu pään ylle.
func _lahikuva(st: Dictionary, id: String) -> void:
	var c: Node3D = hahmot[id]
	var eteen: Vector3 = c.basis * Vector3(0, 0, -1)
	var k: Vector3 = c.position + eteen * 2.5 + c.basis * Vector3(0.35, 0, 0) + Vector3(0, 1.62, 0)
	await cs._farm_move(st, k, k, c.position + Vector3(0, 1.68, 0), c.position + Vector3(0, 1.68, 0), 0.05)


## Oikea käsi pokaaleineen pään viereen koholle: olkanivelestä eteen, ylös ja ulos, kyynärpää alas ja ulos.
func _nosta(v: Node3D) -> void:
	var olka: Vector3 = v.bone_position("upperarm_r")
	var s := signf(olka.x)
	v.set_ik("arm_r", "upperarm_r", "lowerarm_r", "hand_r", olka + Vector3(s * 0.16, 0.30, -0.30), olka + Vector3(s * 0.45, -0.25, -0.10))
