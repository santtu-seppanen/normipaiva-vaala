extends Node3D
## Yksi johto Santun PA-laitteissa (pa_game.gd, mokki_interior.gd): kaksi pistoketta ja johto niiden välissä. Johto kulkee tuvan pintoja
## pitkin (pöytä, pöydän reuna, lattia) reittiverkon solmujen kautta eikä kalusteiden läpi, ja se asettuu paikalleen jousella: kun toinen
## pää siirtyy, johto liukuu perässä. Paikallaan oleva johto nukkuu (ei laskentaa).
## Koordinaatit ovat tuvan (mokki_interior.gd) kehyksessä. Laitteet: kamat = {"mix", "amp", "jj", "mic", "puh", "spk_l", "spk_r"} (Node3D).

const Kamat := preload("res://scripts/keikkakamat.gd")

## Liittimet: id -> [laite, portti mallissa, tyyppi, "out"/"in", nimi, pistokkeen malli].
const PORTS := {
	"puh_out": ["puh", "ulos", "jakki", "out", "Walkmanin kuulokelähtö", "mini"],
	"mic_out": ["mic", "xlr", "xlr", "out", "Mikki", "xlr_n"],
	"mix_mic1": ["mix", "ch1", "xlr", "in", "Kanava 1 · MIC", "xlr"],
	"mix_mic2": ["mix", "ch2", "xlr", "in", "Kanava 2 · MIC", "xlr"],
	"mix_mic3": ["mix", "ch3", "xlr", "in", "Kanava 3 · MIC", "xlr"],
	"mix_mic4": ["mix", "ch4", "xlr", "in", "Kanava 4 · MIC", "xlr"],
	"mix_mic5": ["mix", "ch5", "xlr", "in", "Kanava 5 · MIC", "xlr"],
	"mix_mic6": ["mix", "ch6", "xlr", "in", "Kanava 6 · MIC", "xlr"],
	"mix_li1": ["mix", "li1", "jakki", "in", "Kanava 1 · LINE", "jakki"],
	"mix_li2": ["mix", "li2", "jakki", "in", "Kanava 2 · LINE", "jakki"],
	"mix_li3": ["mix", "li3", "jakki", "in", "Kanava 3 · LINE", "jakki"],
	"mix_li4": ["mix", "li4", "jakki", "in", "Kanava 4 · LINE", "jakki"],
	"mix_li5": ["mix", "li5", "jakki", "in", "Kanava 5 · LINE", "jakki"],
	"mix_li6": ["mix", "li6", "jakki", "in", "Kanava 6 · LINE", "jakki"],
	"mix_mon": ["mix", "mon", "jakki", "out", "MONITOR-lähtö", "jakki"],
	"mix_main_l": ["mix", "main_l", "xlr", "out", "MAIN L -lähtö", "xlr_n"],
	"mix_main_r": ["mix", "main_r", "xlr", "out", "MAIN R -lähtö", "xlr_n"],
	"mix_pow": ["mix", "virta", "virta", "in", "Mikserin virta", "virta"],
	"amp_in_a": ["amp", "in_a", "xlr", "in", "Päätteen tulo A", "xlr"],
	"amp_in_b": ["amp", "in_b", "xlr", "in", "Päätteen tulo B", "xlr"],
	"amp_out_a": ["amp", "out_a", "speakon", "out", "Päätteen lähtö A", "speakon"],
	"amp_out_b": ["amp", "out_b", "speakon", "out", "Päätteen lähtö B", "speakon"],
	"amp_pow": ["amp", "virta", "virta", "in", "Päätteen virta", "virta"],
	"spk_l_in": ["spk_l", "in", "speakon", "in", "Vasen kaiutin · IN", "speakon"],
	"spk_r_in": ["spk_r", "in", "speakon", "in", "Oikea kaiutin · IN", "speakon"],
	"jj_1": ["jj", "a", "virta", "out", "Jatkojohto", "schuko"],
	"jj_2": ["jj", "b", "virta", "out", "Jatkojohto", "schuko"],
	"jj_3": ["jj", "c", "virta", "out", "Jatkojohto", "schuko"],
}
## Vanhat nimet (testit ja tallennukset): mikki kanavaan 1, nauha kanavaan 2.
const ALIAS := {"mix_ch1": "mix_mic1", "mix_ch2": "mix_li2"}
## Valmis kytkentä: tulo -> lähtö.
const VALMIS := {"mix_li2": "puh_out", "mix_mic1": "mic_out", "amp_in_a": "mix_main_l", "amp_in_b": "mix_main_r", "spk_l_in": "amp_out_a",
	"spk_r_in": "amp_out_b", "mix_pow": "jj_1", "amp_pow": "jj_2"}

## Reittiverkko: solmu -> [paikka, rinnakkaisten johtojen väli]. Lattia y 0,006, pöydän pinta 0,757 (pöydän kansi z 1,1..2,0, x -4,6..-1,4).
const SOLMUT := {
	"taka": [Vector3(-1.66, 0.757, 1.94), Vector3(-0.016, 0, -0.012)],  # pöydällä mikserin takana
	"taka_o": [Vector3(-2.12, 0.757, 1.93), Vector3(0, 0, -0.012)],
	"puh_sivu": [Vector3(-2.36, 0.757, 1.62), Vector3(-0.012, 0, 0)],
	"puh": [Vector3(-2.32, 0.757, 1.405), Vector3.ZERO],
	# Pöydän takareunan yli jalan ja penkin väliin: päätteen edessä kurottava käsivarsi ei osu riippuviin johtoihin.
	"reuna": [Vector3(-1.61, 0.763, 1.968), Vector3(-0.022, 0, 0)],
	"reuna0": [Vector3(-1.608, 0.776, 2.021), Vector3(-0.022, 0, 0)],
	"reuna1": [Vector3(-1.606, 0.728, 2.038), Vector3(-0.022, 0, 0)],
	"reuna2": [Vector3(-1.6, 0.38, 2.041), Vector3(-0.02, 0, 0)],
	"reuna3": [Vector3(-1.575, 0.07, 2.048), Vector3(-0.016, 0, 0)],
	"lattia": [Vector3(-1.4, 0.006, 2.03), Vector3(0, 0, -0.016)],
	"pääte": [Vector3(-1.1, 0.006, 1.985), Vector3(0, 0, -0.018)],
	"välissä": [Vector3(-0.98, 0.006, 1.84), Vector3(0, 0, -0.02)],
	"jj": [Vector3(-0.7, 0.006, 1.855), Vector3(0, 0, -0.02)],
	"kulma_v": [Vector3(-0.76, 0.006, 2.1), Vector3(0, 0, -0.014)],
	"mikin_ohi": [Vector3(-0.34, 0.006, 2.12), Vector3(0, 0, 0.014)],
	"mikki": [Vector3(-0.21, 0.006, 2.25), Vector3.ZERO],
	"mikki_v": [Vector3(0.05, 0.006, 2.27), Vector3(0.014, 0, 0)],
	"ovi": [Vector3(0.33, 0.006, 2.62), Vector3(0.014, 0, 0)],
	"vasen1": [Vector3(0.37, 0.006, 2.95), Vector3.ZERO],
	"vasen2": [Vector3(0.35, 0.006, 3.3), Vector3.ZERO],
	"vasen3": [Vector3(0.29, 0.006, 3.5), Vector3.ZERO],
	"kulma_o": [Vector3(-1.49, 0.006, 2.08), Vector3(0.016, 0, 0)],
	"penkki": [Vector3(-1.5, 0.006, 2.55), Vector3(0.016, 0, 0)],  # räkin ja penkin päädyn välistä
	"sohva1": [Vector3(-1.85, 0.006, 2.665), Vector3(0, 0, 0.014)],  # penkin ja sohvien välissä
	"sohva2": [Vector3(-4.3, 0.006, 2.665), Vector3(0, 0, 0.014)],
	"oikea0": [Vector3(-4.62, 0.006, 2.74), Vector3.ZERO],
	"oikea1": [Vector3(-4.78, 0.006, 2.95), Vector3.ZERO],  # kaiuttimen jalan putken ali
	"oikea2": [Vector3(-4.8, 0.006, 3.3), Vector3.ZERO],
	"oikea3": [Vector3(-4.86, 0.006, 3.5), Vector3.ZERO],
	# Pelaajan käteen päättyvä johto: missä se nousee lattialta tai pöydältä.
	"k_mix0": [Vector3(-1.33, 0.006, 1.35), Vector3.ZERO],
	"k_mix": [Vector3(-1.36, 0.3, 1.16), Vector3.ZERO],
	"k_kaiv": [Vector3(0.3, 0.006, 2.6), Vector3.ZERO],
	"k_kaio": [Vector3(-4.72, 0.006, 2.62), Vector3.ZERO],
}
const VALIT := [["puh", "puh_sivu"], ["puh_sivu", "taka_o"], ["taka_o", "taka"], ["taka", "reuna"], ["reuna", "reuna0"], ["reuna0", "reuna1"], ["reuna1", "reuna2"], ["reuna2", "reuna3"],
	["reuna3", "lattia"], ["lattia", "pääte"], ["lattia", "välissä"], ["pääte", "jj"], ["välissä", "jj"], ["pääte", "kulma_v"], ["jj", "kulma_v"], ["kulma_v", "mikin_ohi"],
	["mikin_ohi", "mikki"], ["mikin_ohi", "mikki_v"], ["mikki", "mikki_v"], ["mikki_v", "ovi"], ["ovi", "vasen1"], ["vasen1", "vasen2"], ["vasen2", "vasen3"], ["lattia", "kulma_o"],
	["pääte", "kulma_o"], ["kulma_o", "penkki"], ["penkki", "sohva1"], ["sohva1", "sohva2"], ["sohva2", "oikea0"], ["oikea0", "oikea1"], ["oikea1", "oikea2"], ["oikea2", "oikea3"],
	["lattia", "k_mix0"], ["k_mix0", "k_mix"], ["ovi", "k_kaiv"], ["mikki_v", "k_kaiv"], ["oikea0", "k_kaio"], ["sohva2", "k_kaio"]]
## Rinnakkaisten johtojen järjestys samalla reitillä (lähdön mukaan).
const KAISTA := {"mic_out": 0, "puh_out": 1, "mix_main_l": 2, "mix_main_r": 3, "amp_out_a": 2, "amp_out_b": 3, "jj_1": 4, "jj_2": 5, "jj_3": 5}
const MATTO := Vector4(-3.0, 1.4, 2.16, 1.4)  # maton keskikohta (x, z) ja puolikkaat hapsuineen; pinta 0,01
const POYTA := Rect2(-4.6, 1.1, 3.2, 0.9)  # x, z

const N := 96  # johdon pisteet
const JAYKKYYS := 85.0
const VAIMENNUS := 12.0

static var _verkko: AStar3D
static var _nimet: PackedStringArray

var laji := "xlr"  # xlr, jakki, speakon, virta
var paat: Array[String] = ["", ""]  # portti, johon pää on kytketty ("" = kädessä tai vapaana)
var pistokkeet: Array[Node3D] = []
var nukkuu := false
var ohjaus := PackedVector3Array()  # reitin ohjauspisteet (testi)
var _p := PackedVector3Array()
var _v := PackedVector3Array()
var _kohde := PackedVector3Array()
var _vaisto := []
var _naytto := PackedVector3Array()  # piirrettävä käyrä: kohde + viive, joka kasvaa pistokkeista poispäin
var _am := ArrayMesh.new()
var _r := 0.004


static func portti_id(id: String) -> String:
	return ALIAS.get(id, id)


## Portin paikka tuvan kehyksessä (+Z ulos liittimestä).
static func portti(kamat: Dictionary, id: String) -> Transform3D:
	var p: Array = PORTS[id]
	var n: Node3D = kamat[p[0]]
	var tf: Transform3D = (n.get_meta("portit") as Dictionary)[p[1]]
	if n.has_meta("kotelo"):
		tf = (n.get_meta("kotelo") as Node3D).transform * tf
	return n.transform * tf


## Kaikki johdot valmiiksi kytkettyinä (tallennuksen jatko). Palauttaa {tulo: johto}.
static func valmiit(isa: Node3D, kamat: Dictionary) -> Dictionary:
	var out := {}
	for tulo: String in VALMIS:
		var j: Node3D = (load("res://scripts/pa_johto.gd") as GDScript).new()
		isa.add_child(j)
		j.alusta(VALMIS[tulo], tulo)
		j.kytke(kamat, 0, VALMIS[tulo])
		j.kytke(kamat, 1, tulo)
		j.reitita(kamat)
		j.heti()
		out[tulo] = j
	return out


func _init() -> void:
	set_meta("liikkuu", true)


## Johto lajin mukaan: pistokkeet valitaan lähdön ja tulon liittimistä (a = lähtö, b = tulo; "" = saman lajin vastapää).
func alusta(a: String, b: String) -> void:
	laji = PORTS[a if a != "" else b][2]
	_r = Kamat.JOHTO_R[laji]
	var mallit := [PORTS[a][5] if a != "" else _vastapaa(b), PORTS[b][5] if b != "" else _vastapaa(a)]
	for m: String in mallit:
		var n := Kamat.tiivista(Kamat.pistoke(m))
		n.set_meta("malli", m)
		add_child(n)
		pistokkeet.append(n)
	var mi := MeshInstance3D.new()
	mi.name = "Johto"
	mi.mesh = _am
	mi.material_override = Kamat.aine(Kamat.JOHTO_VARI[laji], 0.55)
	add_child(mi)


## Johdon toisen pään pistoke, kun ensimmäinen pää on portissa id.
static func _vastapaa(id: String) -> String:
	var p: Array = PORTS[id]
	match p[2]:
		"xlr":
			return "xlr" if p[3] == "out" else "xlr_n"
		"virta":
			return "virta" if p[0] == "jj" else "schuko"
		"jakki":
			return "jakki" if p[5] == "mini" else "mini"
	return p[5]


func kytke(kamat: Dictionary, paa: int, id: String) -> void:
	paat[paa] = id
	pistokkeet[paa].transform = portti(kamat, id)


## Pistokkeen pää, josta johto lähtee, ja suunta.
func hanta(paa: int) -> Array:
	var n := pistokkeet[paa]
	return [n.transform * Vector3(0, 0, Kamat.pistokkeen_pituus(n.get_meta("malli"))), n.transform.basis.z.normalized()]


# --- Reitti ------------------------------------------------------------------------------------------------------------

static func _polku(a: String, b: String) -> PackedStringArray:
	if _verkko == null:
		var v := AStar3D.new()
		var nimet := PackedStringArray(SOLMUT.keys())
		for i in nimet.size():
			v.add_point(i, SOLMUT[nimet[i]][0])
		for w: Array in VALIT:
			v.connect_points(nimet.find(w[0]), nimet.find(w[1]))
		_nimet = nimet
		_verkko = v
	var out := PackedStringArray()
	for i in _verkko.get_id_path(_nimet.find(a), _nimet.find(b)):
		out.append(_nimet[i])
	return out


## Solmu, johon laitteen johto laskeutuu, ja välipisteet pistokkeen hännästä sinne.
func _lasku(paa: int) -> Array:
	var h := hanta(paa)
	var p: Vector3 = h[0]
	var d: Vector3 = h[1]
	match PORTS[paat[paa]][0]:
		"mix":
			return ["taka", [p + d * 0.035 + Vector3(0, 0, 0.012), Vector3(p.x + 0.004, 0.935, 1.81), Vector3(lerpf(p.x, -1.62, 0.12), 0.8, 1.9)]]
		"puh":
			return ["puh", [p + d * 0.022]]
		"mic":
			return ["mikki", [p + d * 0.05, p + Vector3(-0.012, -0.22, -0.045), Vector3(p.x - 0.03, 0.5, p.z + 0.02), Vector3(p.x - 0.045, 0.08, p.z - 0.05)]]
		"amp":
			return ["pääte", [p + d * 0.03 + Vector3(0, -0.012, 0), Vector3(p.x, 0.1, p.z - 0.045), Vector3(p.x, 0.016, p.z - 0.075)]]
		"jj":
			return ["jj", [p + d * 0.022, Vector3(p.x, 0.085, p.z - 0.045), Vector3(p.x, 0.014, p.z - 0.075)]]
		_:
			var o := "vasen" if PORTS[paat[paa]][0] == "spk_l" else "oikea"
			var solmu := o + ("3" if d.z > 0.0 else "1")
			var s: Vector3 = SOLMUT[solmu][0]
			return [solmu, [p + d * 0.05 + Vector3(0, -0.015, 0), p + d * 0.075 + Vector3(0, -0.16, 0), Vector3(lerpf(p.x, s.x, 0.4), 0.55, p.z + d.z * 0.07), Vector3(lerpf(p.x, s.x, 0.85), 0.09, lerpf(p.z, s.z, 0.6))]]


## Reitti kytkettyjen päiden välille, tai kytketystä päästä käteen: kasi = {"solmu": mistä johto nousee, "pisteet": [nipun alaosa, ...]} ja
## vapaan pään pistoke on jo paikallaan (pistokkeet[..].transform).
func reitita(_kamat: Dictionary, kasi := {}) -> void:
	var k: float = KAISTA.get(paat[0], KAISTA.get(VALMIS.get(paat[1], ""), 0))
	var pts := PackedVector3Array()
	var kiinni := 0 if paat[0] != "" else 1
	var alku := hanta(kiinni)
	var la := _lasku(kiinni)
	pts.append((alku[0] as Vector3) - (alku[1] as Vector3) * 0.012)
	pts.append(alku[0])
	pts.append_array(PackedVector3Array(la[1]))
	if paat[1 - kiinni] != "":
		var lb := _lasku(1 - kiinni)
		for s in _polku(la[0], lb[0]):
			pts.append((SOLMUT[s][0] as Vector3) + (SOLMUT[s][1] as Vector3) * k)
		var lop: Array = (lb[1] as Array).duplicate()
		lop.reverse()
		pts.append_array(PackedVector3Array(lop))
	elif kasi.has("solmu"):
		for s in _polku(la[0], kasi.solmu):
			pts.append((SOLMUT[s][0] as Vector3) + (SOLMUT[s][1] as Vector3) * k)
		pts.append_array(PackedVector3Array(kasi.pisteet))
	var loppu := hanta(1 - kiinni)
	pts.append(loppu[0])
	pts.append((loppu[0] as Vector3) - (loppu[1] as Vector3) * 0.012)
	if kiinni == 1:
		pts.reverse()
	ohjaus = pts
	_kohde = _nayte(pts, k)
	nukkuu = false
	if _p.is_empty():
		heti()


## Pistokkeen hännästä p suuntaan d lähtevä johto taipuu loivassa kaaressa pistettä kohti (paksu johto ei taitu mutkalle).
static func kaari(p: Vector3, d: Vector3, kohti: Vector3) -> Array:
	var p1 := p + d * 0.13
	var p2 := p + d * 0.09 + (kohti - p).normalized() * 0.24
	var out := []
	for t: float in [0.18, 0.38, 0.6, 0.82]:
		out.append(p.lerp(p1, t).lerp(p1.lerp(p2, t), t))
	return out


## Kumpikaan pää ei ole kiinni: johto roikkuu pistokkeista pisteen ala kautta.
func irti(ala: Vector3) -> void:
	var a := hanta(0)
	var b := hanta(1)
	var pts := PackedVector3Array([(a[0] as Vector3) - (a[1] as Vector3) * 0.012, a[0]])
	pts.append_array(PackedVector3Array(kaari(a[0], a[1], ala)))
	pts.append_array(PackedVector3Array([ala, (b[0] as Vector3) + (b[1] as Vector3) * 0.05, b[0], (b[0] as Vector3) - (b[1] as Vector3) * 0.012]))
	_kohde = _nayte(pts, 0.0)
	nukkuu = false
	if _p.is_empty():
		heti()
		nukkuu = false


static func _pinta(x: float, y: float, z: float) -> float:
	if y > 0.6 and POYTA.has_point(Vector2(x, z)):
		return 0.757
	var ulos := Vector2(maxf(absf(x - MATTO.x) - MATTO.z, 0.0), maxf(absf(z - MATTO.y) - MATTO.w, 0.0)).length()
	return lerpf(0.0155, 0.006, clampf((ulos - 0.02) / 0.08, 0.0, 1.0))


## Ohjauspisteiden läpi kulkeva käyrä N pisteenä: päissä tiheämmin, lattialla pientä mutkaa.
static func _nayte(pts: PackedVector3Array, k: float) -> PackedVector3Array:
	var tih := PackedVector3Array()
	var n := pts.size()
	for i in n - 1:
		var p1 := pts[i]
		var p2 := pts[i + 1]
		var p0 := pts[i - 1] if i > 0 else p1 - (p2 - p1)
		var p3 := pts[i + 2] if i + 2 < n else p2 + (p2 - p1)
		var l := p1.distance_to(p2)
		if l < 0.0005:
			continue
		# Sentripetaalinen Catmull-Rom Bézier-muodossa: ei silmukoita, vaikka välit ovat eripituisia.
		var d1 := sqrt(maxf(p0.distance_to(p1), 0.0001))
		var d2 := sqrt(l)
		var d3 := sqrt(maxf(p2.distance_to(p3), 0.0001))
		var b1 := (d1 * d1 * p2 - d2 * d2 * p0 + (2.0 * d1 * d1 + 3.0 * d1 * d2 + d2 * d2) * p1) / (3.0 * d1 * (d1 + d2))
		var b2 := (d3 * d3 * p1 - d2 * d2 * p3 + (2.0 * d3 * d3 + 3.0 * d3 * d2 + d2 * d2) * p2) / (3.0 * d3 * (d3 + d2))
		var kpl := clampi(ceili(l / 0.03), 3, 26)
		for q in kpl:
			tih.append(p1.bezier_interpolate(b1, b2, p2, float(q) / kpl))
	tih.append(pts[n - 1])
	var s := PackedFloat32Array([0.0])
	for i in range(1, tih.size()):
		s.append(s[i - 1] + tih[i].distance_to(tih[i - 1]))
	var pit: float = s[s.size() - 1]
	var out := PackedVector3Array()
	var j := 0
	for i in N:
		var u := float(i) / (N - 1)
		var kohta := pit * (u - 0.62 * sin(TAU * u) / TAU)
		while j < s.size() - 2 and s[j + 1] < kohta:
			j += 1
		var p := tih[j].lerp(tih[j + 1], clampf((kohta - s[j]) / maxf(s[j + 1] - s[j], 0.00001), 0.0, 1.0))
		var y := _pinta(p.x, p.y, p.z)
		if p.y < y + 0.004 and i > 6 and i < N - 7:  # makaa pinnalla: loivaa mutkaa sivulle
			var sivu := (tih[mini(j + 1, tih.size() - 1)] - tih[j]).cross(Vector3.UP).normalized()
			var reuna := minf(1.0, minf(kohta, pit - kohta) / 0.5) * (1.0 if y < 0.1 else 0.35)
			p += sivu * reuna * (0.014 * sin(kohta * 5.0 + k * 2.1) + 0.007 * sin(kohta * 13.0 + k))
		p.y = maxf(p.y, y)
		out.append(p)
	# Paksu johto ei taitu terävästi: kulmat pyöristyvät, päät pysyvät pistokkeiden suunnassa.
	for kierros in 3:
		var ed := out.duplicate()
		for i in range(4, N - 4):
			out[i] = ed[i].lerp((ed[i - 1] + ed[i + 1]) / 2.0, 0.5)
			out[i].y = maxf(out[i].y, _pinta(out[i].x, out[i].y, out[i].z))
	return out


# --- Liike -------------------------------------------------------------------------------------------------------------

## Suoraan paikalleen ilman liikettä.
func heti() -> void:
	_p = _kohde.duplicate()
	_naytto = _p
	_v = PackedVector3Array()
	_v.resize(N)
	_piirra()
	nukkuu = true


func pituus() -> float:
	var l := 0.0
	for i in N - 1:
		l += _p[i].distance_to(_p[i + 1])
	return l


func pisteet() -> PackedVector3Array:
	return _naytto


## vaisto: [alku, loppu, säde] = käsi, jonka tieltä johto taipuu.
func askel(delta: float, vaisto := []) -> void:
	var oli := not _vaisto.is_empty()
	_vaisto = vaisto if not vaisto.is_empty() and not _p.is_empty() and _lahella(vaisto) else []
	if _p.is_empty() or (nukkuu and _vaisto.is_empty() and not oli):
		return
	if nukkuu:
		_viive()
		_piirra()
		return
	var dt := minf(delta, 1.0 / 20.0) / 2.0
	var liike := 0.0
	for kierros in 2:
		for i in N:
			var ero := _kohde[i] - _p[i]
			_v[i] += (ero * JAYKKYYS - _v[i] * VAIMENNUS) * dt
			_p[i] += _v[i] * dt
			var y := _pinta(_p[i].x, _p[i].y, _p[i].z)
			if _p[i].y < y:
				_p[i].y = y
				_v[i].y = maxf(_v[i].y, 0.0)
			liike = maxf(liike, maxf(ero.length() * 6.0, _v[i].length()))
	if liike < 0.004:
		_p = _kohde.duplicate()
		nukkuu = true
	_viive()
	_piirra()


func _lahella(v: Array) -> bool:
	for i in range(0, N, 2):
		if Geometry3D.get_closest_point_to_segment(_kohde[i], v[0], v[1]).distance_to(_kohde[i]) < float(v[2]) + 0.03:
			return true
	return false


## Pistokkeen kohdalla johto on aina kiinni kohteessaan, ja viive kasvaa vasta matkan mukana (puoli metriä): pään ja keskiosan väliin
## ei synny kulmaa.
func _viive() -> void:
	var s := PackedFloat32Array([0.0])
	for i in range(1, N):
		s.append(s[i - 1] + _kohde[i].distance_to(_kohde[i - 1]))
	var pit: float = s[N - 1]
	var ulos := minf(0.5, pit * 0.45)
	var ero := PackedVector3Array()
	for i in N:
		ero.append((_p[i] - _kohde[i]) * smoothstep(0.0, ulos, minf(s[i], pit - s[i])))
	for kierros in 4:
		var ed := ero.duplicate()
		for i in range(1, N - 1):
			ero[i] = ed[i] * 0.5 + (ed[i - 1] + ed[i + 1]) * 0.25
	_naytto = PackedVector3Array()
	for i in N:
		var p := _kohde[i] + ero[i]
		if not _vaisto.is_empty():  # johto taipuu käden pinnan yli, ei sen läpi
			var c := Geometry3D.get_closest_point_to_segment(p, _vaisto[0], _vaisto[1])
			var d := p - c
			var yli: float = float(_vaisto[2]) - d.length()
			if yli > 0.0:
				p += (d + Vector3(0, 0.015, 0)).normalized() * yli * smoothstep(0.0, 0.07, minf(s[i], pit - s[i]))
		p.y = maxf(p.y, minf(_pinta(p.x, p.y, p.z), _kohde[i].y))
		_naytto.append(p)


## Jyrkässä mutkassa väliin lisätään pisteitä käyrälle, ettei putki näytä kulmikkaalta.
func _piirra() -> void:
	var q := PackedVector3Array()
	for i in N - 1:
		var a := _naytto[maxi(i - 1, 0)]
		var b := _naytto[i]
		var c := _naytto[i + 1]
		var d := _naytto[mini(i + 2, N - 1)]
		q.append(b)
		var t1 := (c - a).normalized()
		var t2 := (d - b).normalized()
		if t1.dot(t2) < 0.985:
			var l := b.distance_to(c) / 3.0
			for u: float in ([0.25, 0.5, 0.75] if t1.dot(t2) < 0.9 else [0.5]):
				q.append(b.bezier_interpolate(b + t1 * l, c - t2 * l, c, u))
	q.append(_naytto[N - 1])
	Kamat.johtoverkko(_am, q, _r, 10)
