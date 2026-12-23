extends RefCounted
## Pelin juomapullot ja -tölkit (docs/juomat.md): oikeat mitat ja muodot, pelin omat merkit (korkit.gd) etiketteinä ja vaippoina,
## juoman pinta, joka pysyy vaakasuorassa, sekä avattu, kaatunut ja rutattu tila. Painokuvat: tools/juomat_painatus.py.
## Origo pohjan keskellä, +Y ylös, etiketti +Z. Laji = "muoto:merkki", esim. "tolkki:kontio", "pullo:koffi", "viina:kossu".
##   Juomat.tee("pullo:koffi", {"auki": true, "taso": 0.6})
##   Ote.hold(ch, "_r", Juomat.tee("tolkki:kontio"), Juomat.sade(laji), Juomat.ote(laji), {"pysty": 1.0})
##   Juomat.rivi(hylly, "viina:kossu", [Transform3D(...), ...])   # MultiMesh: hyllyt ja kylmäkaapit
const Lukko := preload("res://scripts/lukko.gd")
const Build := preload("res://scripts/build.gd")
const Muoto := preload("res://scripts/muoto.gd")
const Varusteet := preload("res://scripts/porukan_varusteet.gd")

const OLUET := ["kontio", "lapin_kuuma", "koffi", "erikoinen", "olvo", "karjula", "uljas", "sinertava"]
const LIMUT := ["jaffis", "kolaa", "pantteri"]
## Baarin takahyllyn valikoima.
const BAARI := ["viina:kossu", "viina:jallu", "viski:viski", "viina:minttu", "viina:rommi", "viini:viini", "kuohu:skumppa", "viina:kossu", "viina:jallu"]

## Ruskea ja kirkas 0,33 l vakiopullo (Väinö Paasonen 1953; Karhulan lasitehdas 1968, Kymenlaakson museo KarhE1304:1: 66 x 191 mm).
const P_VAKIO := [Vector2(0.0, 0.0045), Vector2(0.022, 0.002), Vector2(0.0285, 0.0), Vector2(0.0315, 0.002), Vector2(0.033, 0.0065), Vector2(0.033, 0.055),
	Vector2(0.033, 0.106), Vector2(0.0325, 0.1135), Vector2(0.0305, 0.1205), Vector2(0.0270, 0.1270), Vector2(0.0233, 0.1330), Vector2(0.0197, 0.1410),
	Vector2(0.0170, 0.1500), Vector2(0.0150, 0.1600), Vector2(0.0137, 0.1690), Vector2(0.0145, 0.1702), Vector2(0.0149, 0.1735), Vector2(0.0145, 0.1767),
	Vector2(0.0134, 0.1780), Vector2(0.0133, 0.1800), Vector2(0.0139, 0.1825), Vector2(0.0140, 0.1860), Vector2(0.0135, 0.1895), Vector2(0.0122, 0.1910),
	Vector2(0.0106, 0.1905), Vector2(0.0100, 0.1880), Vector2(0.0098, 0.1700)]
## 0,5 l viinapullo (Riihimäen Lasi, Keski-Suomen museo: 65 x 225 mm korkin kanssa).
const P_VIINA := [Vector2(0.0, 0.005), Vector2(0.020, 0.003), Vector2(0.0275, 0.0), Vector2(0.0310, 0.0025), Vector2(0.0325, 0.0075), Vector2(0.0325, 0.06),
	Vector2(0.0325, 0.122), Vector2(0.0320, 0.130), Vector2(0.0308, 0.139), Vector2(0.0290, 0.1485), Vector2(0.0262, 0.158), Vector2(0.0232, 0.1665),
	Vector2(0.0202, 0.1745), Vector2(0.0176, 0.1825), Vector2(0.0156, 0.191), Vector2(0.0140, 0.199), Vector2(0.0131, 0.206), Vector2(0.0138, 0.2075),
	Vector2(0.0138, 0.2095), Vector2(0.0126, 0.211), Vector2(0.0126, 0.222), Vector2(0.0112, 0.2235), Vector2(0.0094, 0.222), Vector2(0.0090, 0.205)]
## 0,7 l viskipullo: pyöreät hartiat ja suora kaula.
const P_VISKI := [Vector2(0.0, 0.006), Vector2(0.024, 0.003), Vector2(0.0325, 0.0), Vector2(0.036, 0.003), Vector2(0.0375, 0.008), Vector2(0.0375, 0.09),
	Vector2(0.0375, 0.165), Vector2(0.0368, 0.175), Vector2(0.0345, 0.184), Vector2(0.0295, 0.193), Vector2(0.0225, 0.201), Vector2(0.0175, 0.210),
	Vector2(0.0155, 0.222), Vector2(0.0148, 0.245), Vector2(0.0146, 0.260), Vector2(0.0162, 0.262), Vector2(0.0162, 0.266), Vector2(0.0136, 0.268),
	Vector2(0.0134, 0.284), Vector2(0.0120, 0.2855), Vector2(0.0098, 0.284), Vector2(0.0094, 0.262)]
## 0,75 l viinipullo (bordeaux): kuoppapohja ja suora runko.
const P_VIINI := [Vector2(0.0, 0.024), Vector2(0.015, 0.018), Vector2(0.027, 0.004), Vector2(0.032, 0.0), Vector2(0.0358, 0.0025), Vector2(0.0375, 0.008),
	Vector2(0.0375, 0.10), Vector2(0.0375, 0.190), Vector2(0.0366, 0.200), Vector2(0.034, 0.209), Vector2(0.029, 0.2175), Vector2(0.0225, 0.2255),
	Vector2(0.0178, 0.234), Vector2(0.0155, 0.243), Vector2(0.0146, 0.255), Vector2(0.0142, 0.275), Vector2(0.0142, 0.288), Vector2(0.0152, 0.289),
	Vector2(0.0152, 0.296), Vector2(0.0142, 0.298), Vector2(0.0115, 0.2985), Vector2(0.0095, 0.297), Vector2(0.0093, 0.27)]
## Kuohuviini: loivat hartiat, paksu lasi.
const P_KUOHU := [Vector2(0.0, 0.034), Vector2(0.018, 0.026), Vector2(0.034, 0.004), Vector2(0.039, 0.0), Vector2(0.043, 0.003), Vector2(0.0445, 0.010),
	Vector2(0.0445, 0.070), Vector2(0.0445, 0.125), Vector2(0.0437, 0.140), Vector2(0.0415, 0.156), Vector2(0.0378, 0.172), Vector2(0.0332, 0.187),
	Vector2(0.0285, 0.201), Vector2(0.0240, 0.215), Vector2(0.0202, 0.229), Vector2(0.0175, 0.243), Vector2(0.0160, 0.257), Vector2(0.0152, 0.268),
	Vector2(0.0168, 0.270), Vector2(0.0168, 0.277), Vector2(0.0150, 0.2795), Vector2(0.0110, 0.2795), Vector2(0.0095, 0.277), Vector2(0.0093, 0.255)]
## 1,5 l muovipullo: viisijalkainen pohja, etiketin syvennys ja kapeneva yläosa.
const P_MUOVI := [Vector2(0.0, 0.012), Vector2(0.018, 0.008), Vector2(0.032, 0.0), Vector2(0.041, 0.007), Vector2(0.0455, 0.024), Vector2(0.0455, 0.085),
	Vector2(0.0438, 0.089), Vector2(0.0438, 0.178), Vector2(0.0455, 0.182), Vector2(0.0455, 0.205), Vector2(0.0440, 0.222), Vector2(0.0395, 0.240),
	Vector2(0.0325, 0.256), Vector2(0.0245, 0.270), Vector2(0.0180, 0.282), Vector2(0.0145, 0.290), Vector2(0.0145, 0.294), Vector2(0.0168, 0.2945),
	Vector2(0.0168, 0.2965), Vector2(0.0130, 0.298), Vector2(0.0130, 0.313), Vector2(0.0110, 0.314), Vector2(0.0106, 0.29)]

## Muodon tiedot: profiili, juoman pinta täytenä, etiketin korkeudet ja puolikulma (rad), otteen säde ja korkeus, kokonaiskorkeus.
const MUODOT := {
	"tolkki": {"r": 0.033, "ote": 0.046, "h": 0.1152},  # ote alle puolivälin: etusormi jää kannen reunan alle
	"pullo": {"p": P_VAKIO, "taysi": 0.150, "etiketti": [0.028, 0.090, 1.364], "r": 0.033, "ote": 0.062, "h": 0.1937},
	"limu": {"p": P_VAKIO, "taysi": 0.150, "etiketti": [0.028, 0.090, 1.364], "r": 0.033, "ote": 0.062, "h": 0.1937},
	"viina": {"p": P_VIINA, "taysi": 0.176, "etiketti": [0.024, 0.104, 1.308], "r": 0.0325, "ote": 0.075, "h": 0.2255},
	"viski": {"p": P_VISKI, "taysi": 0.214, "etiketti": [0.040, 0.132, 1.30], "r": 0.0375, "ote": 0.090, "h": 0.2905},
	"viini": {"p": P_VIINI, "taysi": 0.236, "etiketti": [0.058, 0.150, 1.30], "r": 0.0375, "ote": 0.095, "h": 0.2995},
	"kuohu": {"p": P_KUOHU, "taysi": 0.222, "etiketti": [0.034, 0.112, 0.94], "r": 0.0445, "ote": 0.085, "h": 0.312},
	"muovi": {"p": P_MUOVI, "taysi": 0.262, "r": 0.0455, "ote": 0.130, "h": 0.3165},
}
## Merkin lasi, juoma ja korkki. lasi: ruskea, vihrea, kirkas; juoma: läpi kulkevan valon väri (a = sameus).
const MERKIT := {
	"jaffis": {"lasi": "kirkas", "juoma": Color(1.0, 0.45, 0.04, 0.86), "korkki": Color(0.93, 0.50, 0.08)},
	"kolaa": {"lasi": "kirkas", "juoma": Color(0.10, 0.03, 0.012, 0.90), "korkki": Color(0.78, 0.08, 0.09)},
	"keltainen": {"lasi": "kirkas", "juoma": Color(0.95, 0.86, 0.22, 0.45), "korkki": Color(0.15, 0.5, 0.25)},
	"kossu": {"lasi": "kirkas", "juoma": Color(0.97, 0.99, 1.0, 0.0), "korkki": Color(0.72, 0.73, 0.75), "metalli": true},
	"jallu": {"lasi": "kirkas", "juoma": Color(0.88, 0.56, 0.16, 0.22), "korkki": Color(0.62, 0.10, 0.08), "metalli": true},
	"minttu": {"lasi": "kirkas", "juoma": Color(0.86, 0.99, 0.92, 0.03), "korkki": Color(0.10, 0.42, 0.25), "metalli": true},
	"viski": {"lasi": "kirkas", "juoma": Color(0.84, 0.48, 0.11, 0.25), "korkki": Color(0.05, 0.05, 0.05)},
	"rommi": {"lasi": "ruskea", "korkki": Color(0.80, 0.62, 0.22), "metalli": true},
	"viini": {"lasi": "vihrea", "korkki": Color(0.42, 0.05, 0.09)},
	"kotiviini": {"lasi": "vihrea", "korkki": Color(0.62, 0.45, 0.28)},
	"skumppa": {"lasi": "vihrea", "korkki": Color(0.86, 0.68, 0.28)},
	"pontikka": {"lasi": "kirkas", "juoma": Color(0.97, 0.98, 0.94, 0.05), "korkki": Color(0.66, 0.48, 0.30)},
}

static var _v := {}
static var _m := {}


# --- Julkiset -------------------------------------------------------------------------------------------------------

## Yksi juoma solmuna. o: auki (korkki pois, tölkin suu auki), taso (0..1 juomaa; oletus täysi, auki 0,6), tila (tölkki: 0 pystyssä,
## 1 kyljellään, 2 rutattu, 3 litistetty), seg (kehän tarkkuus, oletus 28), etaisyys (m, jonka päässä piiloon; 0 = ei koskaan).
static func tee(laji: String, o := {}) -> Node3D:
	var n := Node3D.new()
	n.name = "Juoma"
	n.set_meta("juoma", laji)
	var runko := n
	if int(o.get("tila", 0)) == 1:
		runko = Node3D.new()
		runko.rotation = Vector3(0, 0, PI / 2.0)
		runko.position = Vector3(korkeus(laji) / 2.0, sade(laji), 0)
		n.add_child(runko)
	for q: Array in osat(laji, o):
		var mi := MeshInstance3D.new()
		mi.name = q[0]
		mi.mesh = q[1]
		mi.material_override = q[2]
		mi.visibility_range_end = o.get("etaisyys", 0.0)
		runko.add_child(mi)
	return n


## Juoman määrä 0..1 valmiiseen pulloon (juominen kuvassa): oma kopio lasin materiaalista.
static func aseta_taso(n: Node3D, taso: float) -> void:
	var tie: Dictionary = MUODOT[muoto(n.get_meta("juoma"))]
	var mi := n.get_node_or_null("Lasi") as MeshInstance3D
	if mi == null:
		return
	if not n.has_meta("oma_lasi"):
		mi.material_override = mi.material_override.duplicate()
		n.set_meta("oma_lasi", true)
	(mi.material_override as ShaderMaterial).set_shader_parameter("pinta", -1.0 if taso <= 0.0 else lerpf(0.004, float(tie.taysi), taso))


## Kuten aseta_taso, kun pullo kallistuu (kulma rad, 0 = pystyssä): vaakatason yli kallistettuna juoma valuu kaulaan, ja sama
## määrä lasketaan suusta päin.
static func aseta_kallistettu(n: Node3D, taso: float, kulma: float) -> void:
	aseta_taso(n, lerpf(taso, 1.0 - taso, smoothstep(1.2, 1.9, kulma)))


## Kyljellään alustalla (tyhjät lattialla, maassa): p = alustan piste pullon keskikohdan alla, yaw = kaulan suunta (rad) ja
## vieritys = kierto oman akselin ympäri (PI/2 = etiketti ylöspäin).
static func maassa(laji: String, p: Vector3, yaw: float, vieritys := 1.2) -> Transform3D:
	var b := Basis(Vector3.UP, yaw) * Basis(Vector3.BACK, PI / 2.0) * Basis(Vector3.UP, vieritys)
	return Transform3D(b, p + Vector3(0, sade(laji), 0) - b.y * korkeus(laji) * 0.5)


## Pystyssä alustalla: p = pohjan paikka, yaw = etiketin suunta (0 = +Z).
static func pysty(p: Vector3, yaw := 0.0) -> Transform3D:
	return Transform3D(Basis(Vector3.UP, yaw), p)


## Baarin pullohylly: pulloja vieri vieressä hyllyn pinnalla pisteestä a pisteeseen b, etiketit suuntaan yaw. Samaa merkkiä
## on 1-3 peräkkäin (o.sama = [vähintään, enintään]); siemen määrää järjestyksen ja pienen huolimattomuuden suunnissa.
static func baaririvi(parent: Node3D, a: Vector3, b: Vector3, yaw: float, siemen: int, lajit := BAARI, vali := 0.105, o := {}) -> Node3D:
	var rng := RandomNumberGenerator.new()
	rng.seed = siemen
	var l := []
	var t := []
	var n := int(a.distance_to(b) / vali) + 1
	var samoja: Array = o.get("sama", [1, 3])
	var laji := ""
	var sama := 0
	for i in n:
		if sama <= 0:
			var uusi: String = lajit[rng.randi() % lajit.size()]
			while uusi == laji and lajit.size() > 1:
				uusi = lajit[rng.randi() % lajit.size()]
			laji = uusi
			sama = rng.randi_range(samoja[0], samoja[1])
		sama -= 1
		l.append(laji)
		t.append(pysty(a.lerp(b, float(i) / maxf(n - 1, 1)), yaw + rng.randf_range(-0.22, 0.22)))
	return hylly(parent, l, t, o)


## Monta samanlaista (hylly, kylmäkaappi): yksi MultiMesh osaa kohti. paikat = Transform3D-taulukko (origo pohjassa).
static func rivi(parent: Node3D, laji: String, paikat: Array, o := {}) -> Node3D:
	var n := Node3D.new()
	n.name = "Juomarivi"
	n.set_meta("juoma", laji)
	parent.add_child(n)
	var oo := {"seg": 14}
	oo.merge(o, true)
	for q: Array in osat(laji, oo):
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = q[1]
		mm.instance_count = paikat.size()
		for i in paikat.size():
			mm.set_instance_transform(i, paikat[i])
		var mi := MultiMeshInstance3D.new()
		mi.name = q[0]
		mi.multimesh = mm
		mi.material_override = q[2]
		mi.visibility_range_end = o.get("etaisyys", 0.0)
		n.add_child(mi)
	return n


## Sekalainen hylly: lajit[i] paikkaan paikat[i]; kootaan lajeittain riveiksi.
static func hylly(parent: Node3D, lajit: Array, paikat: Array, o := {}) -> Node3D:
	var n := Node3D.new()
	n.name = "Juomahylly"
	parent.add_child(n)
	var ryhmat := {}
	for i in lajit.size():
		if not ryhmat.has(lajit[i]):
			ryhmat[lajit[i]] = []
		(ryhmat[lajit[i]] as Array).append(paikat[i])
	for l: String in ryhmat:
		rivi(n, l, ryhmat[l], o)
	return n


## Olut 0,5 l tuopissa (origo pohjassa, korkeus 0,166 m): lasi, olut (solmu "Olut") ja vaahto ("Vaahto").
static func tuoppi() -> Node3D:
	var n := Node3D.new()
	n.name = "Tuoppi"
	var lasi := StandardMaterial3D.new()
	lasi.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	lasi.albedo_color = Color(0.86, 0.92, 0.95, 0.13)
	lasi.roughness = 0.05
	lasi.metallic_specular = 0.9
	var k := Build.mesh(n, Build.cyl(0.037, 0.031, 0.165, 24), Vector3(0, 0.0835, 0), Color.WHITE)
	k.material_override = lasi
	var pohja := Build.mesh(n, Build.cyl(0.0305, 0.0305, 0.012, 24), Vector3(0, 0.007, 0), Color.WHITE)
	pohja.material_override = lasi
	var olut := StandardMaterial3D.new()
	olut.albedo_color = Color(0.86, 0.55, 0.05)
	olut.roughness = 0.2
	olut.emission_enabled = true
	olut.emission = Color(0.9, 0.55, 0.02)
	olut.emission_energy_multiplier = 0.35
	var o := Build.mesh(n, Build.cyl(0.0335, 0.0288, 0.118, 24), Vector3(0, 0.072, 0), Color.WHITE)
	o.material_override = olut
	o.name = "Olut"
	var v := Build.mesh(n, Build.cyl(0.0348, 0.0335, 0.018, 24), Vector3(0, 0.14, 0), Color(0.98, 0.96, 0.9))
	v.name = "Vaahto"
	return n


static func muoto(laji: String) -> String:
	return laji.get_slice(":", 0)


static func merkki(laji: String) -> String:
	return laji.get_slice(":", 1)


static func sade(laji: String) -> float:
	return MUODOT[muoto(laji)].r


static func korkeus(laji: String) -> float:
	return MUODOT[muoto(laji)].h


## Kohta akselilla, joka tulee kämmenen keskelle (Ote.hold at).
static func ote(laji: String) -> Vector3:
	return Vector3(0, MUODOT[muoto(laji)].ote, 0)


## Osat: [[nimi, verkko, materiaali], ...]. Käytetään myös koottaessa omiin verkkoihin.
static func osat(laji: String, o := {}) -> Array:
	var mu := muoto(laji)
	var me := merkki(laji)
	var auki: bool = o.get("auki", false)
	var seg := int(o.get("seg", 28))
	if mu == "tolkki":
		return _tolkin_osat(me, auki, int(o.get("tila", 0)), seg)
	var tie: Dictionary = MUODOT[mu]
	var mt: Dictionary = MERKIT.get(me, {"lasi": "ruskea"})
	var taso: float = o.get("taso", 0.6 if auki else 1.0)
	var pinta: float = -1.0 if taso <= 0.0 else snappedf(lerpf(0.004, tie.taysi, taso), 0.002)
	var r: Array = [["Lasi", _verkko("lasi/%s/%d" % [mu, seg], _lasi_verkko.bind(tie.p, seg, mu == "muovi")), _lasi_aine(mt, pinta, mu == "muovi", tie.r)]]
	if tie.has("etiketti") and me != "pontikka":
		var e: Array = tie.etiketti
		var kuva := ("pullo_" if mu in ["pullo", "limu"] else "viina_") + me
		var h0 := 352.0 / 480.0 if mu in ["pullo", "limu"] else 1.0
		if me == "kotiviini":
			e = [0.075, 0.150, 1.10]
		r.append(["Etiketti", _verkko("et/%s/%s/%d" % [mu, me if me == "kotiviini" else "", seg], _paperi.bind(tie.p, e[0], e[1], e[2], Rect2(0, 0, 1, h0), seg)), etiketti_aine(kuva)])
		if mu in ["pullo", "limu"]:
			r.append(["Kaula", _verkko("ka/%s/%d" % [mu, seg], _paperi.bind(tie.p, 0.1365, 0.1580, 1.64, Rect2(0, 0.75, 344.0 / 512.0, 112.0 / 480.0), seg)), etiketti_aine(kuva)])
	if mu == "muovi":
		r.append(["Etiketti", _verkko("et/muovi/%d" % seg, _paperi.bind(tie.p, 0.0895, 0.1775, PI, Rect2(0.5, 0.08, 1.5, 0.84), 40 if seg >= 20 else 20)), _tolkki_aine(me)])
	r.append_array(_korkit(mu, me, mt, auki, seg))
	return r


# --- Tölkki -------------------------------------------------------------------------------------------------------------

static func _tolkin_osat(me: String, auki: bool, tila: int, seg: int) -> Array:
	if me == "sandeli" or me == "":
		me = "kontio"
	var s := maxi(seg, 14)
	var kunto := tila if tila >= 2 else 0
	auki = auki or tila > 0
	return [["Vaippa", _verkko("tv/%d/%d" % [s, kunto], _vaippa.bind(s, kunto)), _tolkki_aine(me)],
		["Metalli", _verkko("tm/%s/%d/%d" % [auki, 0 if seg >= 20 else 1, kunto], _metalli.bind(auki, seg >= 20, kunto)), null]]


## Vaippa: UV kiertää niin, että kuvan kohta x = 0,25 on +Z:ssa.
static func _vaippa(seg: int, kunto: int) -> ArrayMesh:
	var k := Varusteet.Pinta.new()
	var p: Array = []
	var t: Array = []
	var rivit: Array = [Vector2(0.0290, 0.0062), Vector2(0.0322, 0.0100), Vector2(0.0330, 0.0140), Vector2(0.0330, 0.0912), Vector2(0.0326, 0.0967),
		Vector2(0.0312, 0.1017), Vector2(0.0290, 0.1062), Vector2(0.0272, 0.1092)]
	if kunto > 0:
		rivit = rivit.slice(0, 3)
		for i in 23:
			rivit.append(Vector2(0.0330, 0.0140 + 0.0772 * (i + 1) / 23.0))
		rivit.append_array([Vector2(0.0326, 0.0967), Vector2(0.0312, 0.1017), Vector2(0.0290, 0.1062), Vector2(0.0272, 0.1092)])
	for q: Vector2 in rivit:
		var a := PackedVector3Array()
		var b := PackedVector2Array()
		for j in seg + 1:
			var an := TAU * j / seg
			a.append(_kolhi(Vector3(sin(an) * q.x, q.y, cos(an) * q.x), kunto))
			b.append(Vector2(0.25 + float(j) / seg, 1.0 - (q.y - 0.0062) / 0.1030))
		p.append(a)
		t.append(b)
	k.hila(p, t, {"saumat": [[0, seg]]})
	return k.verkko()


## Rutatun (2: keskeltä puristettu ja taipunut) ja litistetyn (3: päältä tallottu) tölkin muoto.
static func _kolhi(q: Vector3, kunto: int) -> Vector3:
	if kunto == 0:
		return q
	var an := atan2(q.x, q.z)
	if kunto == 2:
		var s := (q.y - 0.054) / 0.026
		var w := exp(-s * s)
		var f := 1.0 + 0.10 * w * sin(an * 5.0 + q.y * 190.0)
		q = Vector3(q.x * f * (1.0 + 0.16 * w), q.y, q.z * f * (1.0 - 0.66 * w))
		# Yläosa kallistuu puristuskohdan yli ja painuu alemmas.
		var u := smoothstep(0.036, 0.074, q.y)
		var kaanto := Basis(Vector3(1, 0, 0.25).normalized(), 0.42 * u)
		var kanta := Vector3(0, 0.054, 0)
		return kaanto * (q - kanta) + kanta - Vector3(0, 0.012 * u, 0)
	# Litistetty: runko haitarina kahteen laskokseen.
	var y := clampf((q.y - 0.012) / 0.082, 0.0, 1.0)
	var laskos := sin(y * TAU * 2.0)
	var v := Vector2(q.x, q.z) * (1.0 + 0.20 * absf(laskos) * (0.7 + 0.3 * sin(an * 3.0 + 1.0)))
	return Vector3(v.x + 0.006 * y, q.y - 0.080 * y + 0.0025 * sin(an * 2.0 + y * 5.0), v.y)


static func _metalli(auki: bool, tarkka: bool, kunto: int) -> ArrayMesh:
	var m: ArrayMesh
	if tarkka:
		m = Varusteet._tolkki_metalli(auki, 0.1152)
	else:
		var y := 0.1152
		var k := Muoto.new()
		var alu := Varusteet.kiilto(Color(0.80, 0.81, 0.83), 0.9, 0.3)
		k.sorvi(Vector3.ZERO, Vector3.UP, [Vector2(0.0, 0.0075), Vector2(0.0235, 0.0), Vector2(0.0262, 0.0), Vector2(0.0291, 0.0063)], alu, 14)
		k.sorvi(Vector3.ZERO, Vector3.UP, [Vector2(0.0272, y - 0.0062), Vector2(0.0285, y - 0.0008), Vector2(0.0267, y - 0.001), Vector2(0.0250, y - 0.0052), Vector2(0.0, y - 0.0052)], alu, 14)
		k.sorvi(Vector3(0, 0, -0.0035), Vector3.UP, [Vector2(0.0092, y - 0.0050), Vector2(0.0092, y - 0.0034), Vector2(0.0, y - 0.0034)], Varusteet.kiilto(Color(0.93, 0.93, 0.94), 0.75, 0.22), 10)
		m = k.verkko()
	return m if kunto == 0 else _muotoile(m, _kolhi.bind(kunto))


## Verkko kärkipisteet siirrettyinä; normaalit lasketaan uudelleen.
static func _muotoile(m: ArrayMesh, siirto: Callable) -> ArrayMesh:
	var ulos := ArrayMesh.new()
	for s in m.get_surface_count():
		var a := m.surface_get_arrays(s)
		var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
		var n: PackedVector3Array = a[Mesh.ARRAY_NORMAL]
		for i in v.size():
			var q := v[i]
			var no := n[i].normalized()
			var t1 := no.cross(Vector3.UP if absf(no.y) < 0.9 else Vector3.RIGHT).normalized() * 0.0004
			var t2 := no.cross(t1).normalized() * 0.0004
			var c: Vector3 = siirto.call(q)
			n[i] = ((siirto.call(q + t1) as Vector3) - c).cross((siirto.call(q + t2) as Vector3) - c).normalized()
			if n[i].dot(no) < 0.0 and absf(no.y) > 0.9:
				n[i] = -n[i]
			v[i] = c
		a[Mesh.ARRAY_VERTEX] = v
		a[Mesh.ARRAY_NORMAL] = n
		ulos.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
		ulos.surface_set_material(s, m.surface_get_material(s))
	return ulos


static func _tolkki_aine(me: String) -> StandardMaterial3D:
	var avain := "tolkki/" + me
	if not Lukko.on(_m, avain):
		var m := StandardMaterial3D.new()
		m.albedo_texture = load("res://assets/juomat/tolkki_%s.png" % me)
		m.metallic = 0.4
		m.roughness = 0.3
		m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
		Lukko.aseta(_m, avain, m)
	return Lukko.hae(_m, avain)


# --- Pullo --------------------------------------------------------------------------------------------------------------

static func _lasi_verkko(profiili: Array, seg: int, jalat: bool) -> ArrayMesh:
	var k := Varusteet.Pinta.new()
	var s := seg if not jalat else (40 if seg >= 20 else 20)
	k.sorvi(profiili, s, func(q: Vector3, a: float, i: int) -> Vector3:
		if not jalat or i > 4 or i == 0:
			return q
		# Muovipullon viisi jalkaa: pohja kohoaa jalkojen väleissä.
		var vali := pow(0.5 - 0.5 * cos(a * 5.0), 1.5)
		return Vector3(q.x, q.y + 0.016 * vali * [0.0, 0.6, 1.0, 0.8, 0.0][i], q.z))
	return k.verkko()


## Paperi pullon pinnalla: y0..y1, puolikulma, kuvan alue uv (0..1). Sarakkeet lasin särmien kohdilla ja säde lasin monikulmion
## mukaan, joten lasi ei pistä paperin läpi harvallakaan verkolla.
static func _paperi(profiili: Array, y0: float, y1: float, puoli: float, uv: Rect2, seg: int) -> ArrayMesh:
	var k := Varusteet.Pinta.new()
	var ys: Array = [y0]
	for q: Vector2 in profiili:
		if q.y > y0 + 0.001 and q.y < y1 - 0.001 and (ys.back() as float) < q.y - 0.0005:
			ys.append(q.y)
	ys.append(y1)
	var kulmat: Array = [-puoli]
	for j in range(-seg, seg + 1):
		var an := TAU * j / seg
		if an > -puoli + 0.01 and an < puoli - 0.01:
			kulmat.append(an)
	kulmat.append(puoli)
	var p: Array = []
	var t: Array = []
	var matka := 0.0
	var pit: Array = []
	for i in ys.size():
		if i > 0:
			matka += Vector2(_sade_y(profiili, ys[i]), ys[i]).distance_to(Vector2(_sade_y(profiili, ys[i - 1]), ys[i - 1]))
		pit.append(matka)
	for i in ys.size():
		var r := _sade_y(profiili, ys[i])
		var a := PackedVector3Array()
		var b := PackedVector2Array()
		for an: float in kulmat:
			var rr := r * cos(PI / seg) / cos(fposmod(an, TAU / seg) - PI / seg) + 0.0003
			a.append(Vector3(sin(an) * rr, ys[i], cos(an) * rr))
			b.append(uv.position + Vector2((an + puoli) / (2.0 * puoli), 1.0 - pit[i] / matka) * uv.size)
		p.append(a)
		t.append(b)
	k.hila(p, t, {"saumat": [[0, kulmat.size() - 1]]} if puoli > 3.1 else {})
	return k.verkko()


## Pullon säde korkeudella y (ulkopinta: profiilin ensimmäinen nouseva väli).
static func _sade_y(profiili: Array, y: float) -> float:
	for i in range(3, profiili.size() - 1):
		var a: Vector2 = profiili[i]
		var b: Vector2 = profiili[i + 1]
		if y >= a.y and y <= b.y and b.y > a.y:
			return lerpf(a.x, b.x, (y - a.y) / (b.y - a.y))
	return (profiili[4] as Vector2).x


static func etiketti_aine(kuva: String) -> ShaderMaterial:
	var avain := "etiketti/" + kuva
	if not Lukko.on(_m, avain):
		var m := ShaderMaterial.new()
		m.shader = load("res://shaders/juoma_etiketti.gdshader")
		m.set_shader_parameter("kuva", load("res://assets/juomat/%s.png" % kuva))
		Lukko.aseta(_m, avain, m)
	return Lukko.hae(_m, avain)


static func _lasi_aine(mt: Dictionary, pinta: float, muovi: bool, r: float) -> ShaderMaterial:
	var lasi: String = mt.lasi
	var juoma: Color = mt.get("juoma", Color(1, 1, 1, 0.1))
	var avain := "lasi/%s/%s/%.3f/%s/%.4f" % [lasi, juoma.to_html(), pinta, muovi, r]
	if not Lukko.on(_m, avain):
		var m := ShaderMaterial.new()
		if lasi == "kirkas":
			m.shader = load("res://shaders/juoma_lasi_kirkas.gdshader")
			m.set_shader_parameter("juoma", juoma)
			m.set_shader_parameter("sade", r)
			m.set_shader_parameter("muovi", 1.0 if muovi else 0.0)
		else:
			m.shader = load("res://shaders/juoma_lasi_tumma.gdshader")
			if lasi == "vihrea":
				m.set_shader_parameter("ohut", Color(0.13, 0.26, 0.09))
				m.set_shader_parameter("paksu", Color(0.012, 0.046, 0.016))
		m.set_shader_parameter("pinta", pinta)
		Lukko.aseta(_m, avain, m)
	return Lukko.hae(_m, avain)


# --- Korkit -------------------------------------------------------------------------------------------------------------

static func _korkit(mu: String, me: String, mt: Dictionary, auki: bool, seg: int) -> Array:
	var tumma := _aukko_aine()
	var suu := {"pullo": [0.0101, 0.1850], "limu": [0.0101, 0.1850], "viina": [0.0094, 0.2195], "viski": [0.0098, 0.281], "viini": [0.0095, 0.294], "kuohu": [0.0095, 0.274], "muovi": [0.0107, 0.310]}
	var r: Array = []
	if auki:
		var q: Array = suu[mu]
		if mu != "muovi" and (mt.lasi as String) != "kirkas":
			r.append(["Suu", _verkko("suu/" + mu, _levy.bind(q[0], q[1])), tumma])
		if mu == "viini":
			if me != "kotiviini":
				r.append(["Kapseli", _verkko("kapseli/auki/%d" % seg, _kapseli.bind(seg, 0.286)), Varusteet.kiilto(mt.korkki, 0.55, 0.42)])
		elif mu == "kuohu":
			r.append(["Kapseli", _verkko("folio/auki/%d" % seg, _folio.bind(seg, false)), Varusteet.kiilto(mt.korkki, 0.85, 0.36)])
		return r
	match mu:
		"pullo", "limu":
			r.append(["Korkki", _verkko("kruunu/%d" % (1 if seg >= 20 else 0), _kruunu.bind(seg >= 20)), Varusteet.kiilto(preload("res://scripts/korkki_kuva.gd").skirt_color(me), 0.85, 0.34)])
			r.append(["Kansi", _verkko("kansi", _kansi), etiketti_aine("pullo_" + me)])
		"viini":
			if me == "kotiviini":
				r.append(["Korkki", _verkko("tulppa/viini", _tulppa.bind(0.0092, 0.0102, 0.292, 0.311)), Varusteet.kiilto(mt.korkki, 0.0, 0.9)])
			else:
				r.append(["Kapseli", _verkko("kapseli/%d" % seg, _kapseli.bind(seg, 0.300)), Varusteet.kiilto(mt.korkki, 0.55, 0.42)])
		"kuohu":
			r.append(["Kapseli", _verkko("folio/%d" % seg, _folio.bind(seg, true)), Varusteet.kiilto(mt.korkki, 0.85, 0.36)])
		"viina" when me == "pontikka":
			r.append(["Korkki", _verkko("tulppa/viina", _tulppa.bind(0.0090, 0.0108, 0.214, 0.238)), Varusteet.kiilto(mt.korkki, 0.0, 0.9)])
		_:
			var k: Array = {"viina": [0.0150, 0.2085, 0.2255], "viski": [0.0164, 0.2665, 0.2905], "muovi": [0.0150, 0.2975, 0.3165]}[mu]
			var metalli: bool = mt.get("metalli", false)
			r.append(["Korkki", _verkko("kierre/%s/%d" % [mu, 1 if seg >= 20 else 0], _kierre.bind(k[0], k[1], k[2], seg >= 20)), Varusteet.kiilto(mt.korkki, 0.85 if metalli else 0.0, 0.32 if metalli else 0.45)])
	return r


## Avatun pullon suu: varjostamaton tumma aukko (kiiltävä levy näkyisi kaulassa harmaana kantena).
static func _aukko_aine() -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = Color(0.030, 0.014, 0.006)
	return m


static func _levy(r: float, y: float) -> ArrayMesh:
	var k := Varusteet.Pinta.new()
	k.sorvi([Vector2(r, y), Vector2(0.0, y)], 14)
	return k.verkko()


## Kruunukorkki: 21 rihlaa, helma levenee alas. Kannessa merkin kuva (_kansi).
static func _kruunu(tarkka: bool) -> ArrayMesh:
	var k := Varusteet.Pinta.new()
	k.sorvi([Vector2(0.0156, 0.1862), Vector2(0.0158, 0.1868), Vector2(0.0151, 0.1890), Vector2(0.0143, 0.1914), Vector2(0.0130, 0.1932), Vector2(0.0108, 0.1938), Vector2(0.0, 0.1938)],
		84 if tarkka else 14, func(q: Vector3, a: float, i: int) -> Vector3:
			var w: float = [1.0, 1.0, 0.75, 0.35, 0.0, 0.0, 0.0][i]
			var f := 1.0 + 0.062 * w * (pow(0.5 + 0.5 * cos(a * 21.0), 0.6) - 0.5) if tarkka else 1.0
			return Vector3(q.x * f, q.y, q.z * f))
	return k.verkko()


static func _kansi() -> ArrayMesh:
	var k := Varusteet.Pinta.new()
	var p: Array = []
	var t: Array = []
	for r: float in [0.0126, 0.0]:
		var a := PackedVector3Array()
		var b := PackedVector2Array()
		for j in 25:
			var an := TAU * j / 24.0
			a.append(Vector3(sin(an) * r, 0.19395 if r > 0.0 else 0.1940, cos(an) * r))
			b.append(Vector2((416.0 + sin(an) * r / 0.0126 * 55.0) / 512.0, (416.0 + cos(an) * r / 0.0126 * 55.0) / 480.0))
		p.append(a)
		t.append(b)
	k.hila(p, t, {"saumat": [[0, 24]]})
	return k.verkko()


## Kierrekorkki: pystyrihlat ylhäällä, repeämärengas alhaalla.
static func _kierre(r: float, y0: float, y1: float, tarkka: bool) -> ArrayMesh:
	var k := Varusteet.Pinta.new()
	var h := y1 - y0
	k.sorvi([Vector2(r * 0.90, y0), Vector2(r, y0 + 0.0006), Vector2(r, y0 + h * 0.20), Vector2(r * 0.955, y0 + h * 0.23), Vector2(r * 0.955, y0 + h * 0.28), Vector2(r, y0 + h * 0.31),
		Vector2(r, y0 + h * 0.90), Vector2(r * 0.93, y1), Vector2(r * 0.80, y1), Vector2(0.0, y1 - 0.0003)], 72 if tarkka else 14, func(q: Vector3, a: float, i: int) -> Vector3:
			var f := 1.0 + (0.028 * signf(cos(a * 36.0)) if tarkka and i in [5, 6] else 0.0)
			return Vector3(q.x * f, q.y, q.z * f))
	return k.verkko()


static func _tulppa(r0: float, r1: float, y0: float, y1: float) -> ArrayMesh:
	var k := Varusteet.Pinta.new()
	k.sorvi([Vector2(r0, y0), Vector2(r1, y1 - 0.0008), Vector2(r1 * 0.92, y1), Vector2(0.0, y1)], 16)
	return k.verkko()


## Viinipullon kapseli kaulan päällä; ylä = kansi (0,300) tai leikattu reuna (0,286).
static func _kapseli(seg: int, yla: float) -> ArrayMesh:
	var k := Varusteet.Pinta.new()
	var p: Array = [Vector2(0.0166, 0.2385), Vector2(0.0161, 0.2430), Vector2(0.0151, 0.2550), Vector2(0.0147, 0.2750)]
	if yla > 0.29:
		p.append_array([Vector2(0.0147, 0.2872), Vector2(0.0157, 0.2885), Vector2(0.0157, 0.2965), Vector2(0.0147, 0.2995), Vector2(0.0110, 0.3001), Vector2(0.0, 0.2999)])
	else:
		p.append_array([Vector2(0.0147, yla), Vector2(0.0142, yla)])
	k.sorvi(p, maxi(seg, 14))
	return k.verkko()


## Kuohuviinin kultafolio: rypyt, ja kiinni ollessa korkin nuppi folion alla.
static func _folio(seg: int, korkki: bool) -> ArrayMesh:
	var k := Varusteet.Pinta.new()
	var p: Array = [Vector2(0.0296, 0.1990), Vector2(0.0291, 0.2005), Vector2(0.0246, 0.2150), Vector2(0.0208, 0.2290), Vector2(0.0181, 0.2430), Vector2(0.0166, 0.2570)]
	if korkki:
		p.append_array([Vector2(0.0162, 0.2670), Vector2(0.0176, 0.2700), Vector2(0.0176, 0.2770), Vector2(0.0140, 0.2815), Vector2(0.0150, 0.2870), Vector2(0.0168, 0.2950),
			Vector2(0.0160, 0.3035), Vector2(0.0115, 0.3095), Vector2(0.0, 0.3120)])
	var s := maxi(seg, 14) * (2 if seg >= 20 else 1)
	k.sorvi(p, s, func(q: Vector3, a: float, i: int) -> Vector3:
		var f := 1.0 + 0.012 * sin(a * 9.0 + i * 1.7) + 0.009 * sin(a * 17.0 - i * 2.3)
		return Vector3(q.x * f, q.y + (0.0016 * sin(a * 7.0) if i < 1 else 0.0), q.z * f))
	return k.verkko()


static func _verkko(nimi: String, tee_: Callable) -> ArrayMesh:
	if not Lukko.on(_v, nimi):
		Lukko.aseta(_v, nimi, tee_.call())
	return Lukko.hae(_v, nimi)
