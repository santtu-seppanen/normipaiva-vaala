extends RefCounted
## Pelin avoimet juomalasit (docs/juomat.md): oikeat mitat ja seinämät, umpilasinen pohja, juoma vaakasuorana pysyvällä pinnalla,
## vaahto, kuplat ja painatus. Varjostimet: juomalasi.gdshader (lasi ja juoma kyljestä) ja juomalasi_pinta.gdshader (pinta ylhäältä).
## Origo pohjan keskellä, +Y ylös, painatus +Z, tuopin kahva -Z.
##   Lasit.tee("tuoppi", {"juoma": "olut"})
##   Lasit.aseta_taso(lasi, 0.4)                                     # juotu; oluesta jää vaahdon jäljet
##   Ote.hold(ch, "_r", lasi, Lasit.sade("olutlasi"), Lasit.ote("olutlasi"), {"pysty": 1.0})
const Lukko := preload("res://scripts/lukko.gd")
const Varusteet := preload("res://scripts/porukan_varusteet.gd")

## Panimon kahvallinen 0,5 l tuoppi (Karhu, Sinebrychoffin Porin panimo 1990-1993, Satakunnan museo: korkeus 19 cm, ympärys 26 cm):
## 12 särmää, painatuksen kohdalla sileä syvennetty ikkuna.
const U_TUOPPI := [Vector2(0.0, 0.0040), Vector2(0.0300, 0.0030), Vector2(0.0372, 0.0), Vector2(0.0400, 0.0014), Vector2(0.0414, 0.0060), Vector2(0.0414, 0.0200),
	Vector2(0.0414, 0.0390), Vector2(0.0414, 0.0430), Vector2(0.0414, 0.0470), Vector2(0.0414, 0.0510), Vector2(0.0414, 0.0700), Vector2(0.0414, 0.0920), Vector2(0.0414, 0.1140), Vector2(0.0414, 0.1310),
	Vector2(0.0414, 0.1350), Vector2(0.0414, 0.1390), Vector2(0.0414, 0.1430), Vector2(0.0414, 0.1600), Vector2(0.0414, 0.1830), Vector2(0.0409, 0.1880), Vector2(0.0396, 0.1900)]
const S_TUOPPI := [Vector2(0.0396, 0.1900), Vector2(0.0385, 0.1885), Vector2(0.0380, 0.1830), Vector2(0.0378, 0.1500), Vector2(0.0376, 0.1100), Vector2(0.0373, 0.0600),
	Vector2(0.0364, 0.0340), Vector2(0.0330, 0.0262), Vector2(0.0200, 0.0238), Vector2(0.0, 0.0232)]
## Olutlasi 0,5 l (Lapin Kulta, Turun kaupunginmuseo: korkeus 18,4 cm, halkaisija 6-7,4 cm): kiertyvä uurre ja paksu pohja.
const U_OLUTLASI := [Vector2(0.0, 0.0040), Vector2(0.0220, 0.0030), Vector2(0.0275, 0.0), Vector2(0.0294, 0.0014), Vector2(0.0301, 0.0060), Vector2(0.0301, 0.0155),
	Vector2(0.0295, 0.0205), Vector2(0.0303, 0.0280), Vector2(0.0310, 0.0380), Vector2(0.0318, 0.0500), Vector2(0.0325, 0.0620), Vector2(0.0331, 0.0740),
	Vector2(0.0337, 0.0860), Vector2(0.0342, 0.0980), Vector2(0.0347, 0.1100), Vector2(0.0351, 0.1220), Vector2(0.0355, 0.1340), Vector2(0.0359, 0.1460),
	Vector2(0.0364, 0.1600), Vector2(0.0369, 0.1770), Vector2(0.0368, 0.1826), Vector2(0.0359, 0.1840)]
const S_OLUTLASI := [Vector2(0.0359, 0.1840), Vector2(0.0350, 0.1826), Vector2(0.0348, 0.1770), Vector2(0.0343, 0.1600), Vector2(0.0337, 0.1400), Vector2(0.0328, 0.1150),
	Vector2(0.0317, 0.0900), Vector2(0.0305, 0.0650), Vector2(0.0291, 0.0420), Vector2(0.0276, 0.0290), Vector2(0.0240, 0.0232), Vector2(0.0120, 0.0216), Vector2(0.0, 0.0212)]
## Ravintolan punaviinilasi (Turun kaupunginmuseo: korkeus 19 cm, suu 6,7 cm, malja 7,6 cm).
const U_VIINI := [Vector2(0.0, 0.0030), Vector2(0.0270, 0.0006), Vector2(0.0322, 0.0), Vector2(0.0330, 0.0011), Vector2(0.0324, 0.0024), Vector2(0.0200, 0.0046),
	Vector2(0.0110, 0.0076), Vector2(0.0074, 0.0110), Vector2(0.0062, 0.0135), Vector2(0.0066, 0.0170), Vector2(0.0056, 0.0230), Vector2(0.0045, 0.0350), Vector2(0.0041, 0.0480),
	Vector2(0.0045, 0.0600), Vector2(0.0058, 0.0670), Vector2(0.0085, 0.0702), Vector2(0.0160, 0.0742), Vector2(0.0262, 0.0815), Vector2(0.0336, 0.0920), Vector2(0.0370, 0.1030),
	Vector2(0.0380, 0.1140), Vector2(0.0373, 0.1280), Vector2(0.0354, 0.1480), Vector2(0.0340, 0.1680), Vector2(0.0336, 0.1860), Vector2(0.0336, 0.1892), Vector2(0.0330, 0.1900)]
const S_VIINI := [Vector2(0.0330, 0.1900), Vector2(0.0324, 0.1890), Vector2(0.0325, 0.1680), Vector2(0.0340, 0.1480), Vector2(0.0359, 0.1280), Vector2(0.0366, 0.1140), Vector2(0.0356, 0.1035),
	Vector2(0.0322, 0.0934), Vector2(0.0248, 0.0835), Vector2(0.0150, 0.0768), Vector2(0.0070, 0.0745), Vector2(0.0, 0.0740)]
## Ravintolan kuohuviinilasi (Turun kaupunginmuseo: korkeus 14,6 cm, suu 5,7 cm): kartiomainen malja lyhyellä jalalla.
const U_KUOHU := [Vector2(0.0, 0.0025), Vector2(0.0240, 0.0006), Vector2(0.0280, 0.0), Vector2(0.0287, 0.0012), Vector2(0.0280, 0.0028), Vector2(0.0190, 0.0060), Vector2(0.0150, 0.0100),
	Vector2(0.0125, 0.0155), Vector2(0.0080, 0.0195), Vector2(0.0058, 0.0235), Vector2(0.0054, 0.0275), Vector2(0.0064, 0.0318), Vector2(0.0105, 0.0350), Vector2(0.0152, 0.0378),
	Vector2(0.0166, 0.0420), Vector2(0.0174, 0.0490), Vector2(0.0190, 0.0610), Vector2(0.0213, 0.0800), Vector2(0.0237, 0.1000), Vector2(0.0260, 0.1200), Vector2(0.0279, 0.1370),
	Vector2(0.0287, 0.1435), Vector2(0.0286, 0.1454), Vector2(0.0280, 0.1460)]
const S_KUOHU := [Vector2(0.0280, 0.1460), Vector2(0.0273, 0.1452), Vector2(0.0268, 0.1370), Vector2(0.0249, 0.1200), Vector2(0.0226, 0.1000), Vector2(0.0202, 0.0800), Vector2(0.0179, 0.0610),
	Vector2(0.0160, 0.0505), Vector2(0.0120, 0.0468), Vector2(0.0, 0.0458)]
## Kellomainen limulasi 0,3 l: kapea vyötärö, kohouma suun alla ja ulospäin kaartuva huuli.
const U_KOLA := [Vector2(0.0, 0.0040), Vector2(0.0200, 0.0030), Vector2(0.0262, 0.0), Vector2(0.0284, 0.0014), Vector2(0.0291, 0.0060), Vector2(0.0284, 0.0135), Vector2(0.0273, 0.0220),
	Vector2(0.0276, 0.0330), Vector2(0.0289, 0.0470), Vector2(0.0307, 0.0620), Vector2(0.0330, 0.0780), Vector2(0.0355, 0.0930), Vector2(0.0378, 0.1060), Vector2(0.0391, 0.1165),
	Vector2(0.0388, 0.1240), Vector2(0.0379, 0.1310), Vector2(0.0380, 0.1380), Vector2(0.0390, 0.1450), Vector2(0.0397, 0.1485), Vector2(0.0390, 0.1500)]
const S_KOLA := [Vector2(0.0390, 0.1500), Vector2(0.0381, 0.1488), Vector2(0.0373, 0.1450), Vector2(0.0364, 0.1380), Vector2(0.0364, 0.1300), Vector2(0.0373, 0.1230), Vector2(0.0375, 0.1160),
	Vector2(0.0361, 0.1060), Vector2(0.0338, 0.0930), Vector2(0.0312, 0.0780), Vector2(0.0288, 0.0620), Vector2(0.0269, 0.0470), Vector2(0.0255, 0.0330), Vector2(0.0240, 0.0230),
	Vector2(0.0190, 0.0186), Vector2(0.0, 0.0175)]
## Kotien ja kesämökkien puristelasi (Bölgeblick, Aino Aalto 1932, Espoon kaupunginmuseo: korkeus 9,2 cm, suu 7,6 cm, pohja 5,3 cm): renkaat.
const U_RENGAS := [Vector2(0.0, 0.0035), Vector2(0.0190, 0.0026), Vector2(0.0236, 0.0), Vector2(0.0256, 0.0012), Vector2(0.0269, 0.0040), Vector2(0.0272, 0.0085), Vector2(0.0264, 0.0120),
	Vector2(0.0279, 0.0145), Vector2(0.0287, 0.0190), Vector2(0.0287, 0.0230), Vector2(0.0278, 0.0258), Vector2(0.0293, 0.0282), Vector2(0.0301, 0.0325), Vector2(0.0301, 0.0365), Vector2(0.0292, 0.0393),
	Vector2(0.0307, 0.0417), Vector2(0.0315, 0.0460), Vector2(0.0315, 0.0500), Vector2(0.0306, 0.0528), Vector2(0.0321, 0.0552), Vector2(0.0329, 0.0595), Vector2(0.0329, 0.0635), Vector2(0.0324, 0.0665),
	Vector2(0.0340, 0.0690), Vector2(0.0355, 0.0760), Vector2(0.0372, 0.0860), Vector2(0.0379, 0.0908), Vector2(0.0373, 0.0920)]
const S_RENGAS := [Vector2(0.0373, 0.0920), Vector2(0.0364, 0.0908), Vector2(0.0345, 0.0830), Vector2(0.0318, 0.0700), Vector2(0.0295, 0.0560), Vector2(0.0272, 0.0395), Vector2(0.0252, 0.0260),
	Vector2(0.0236, 0.0140), Vector2(0.0205, 0.0098), Vector2(0.0140, 0.0080), Vector2(0.0, 0.0075)]

## u, s: ulko- ja sisäpinta. pohja = sisäpohja, taysi = juoman pinta täytenä, r ja ote = otteen säde ja korkeus, h = korkeus,
## seg = kehän tarkkuus, paino = painatuksen keskikorkeus, leveys ja korkeus (m), merkki = oletuspainatus.
const LASIT := {
	"tuoppi": {"u": U_TUOPPI, "s": S_TUOPPI, "pohja": 0.0232, "taysi": 0.1390, "r": 0.0414, "ote": 0.090, "h": 0.190, "seg": 96, "paino": [0.0915, 0.064], "merkki": "kontio"},
	"olutlasi": {"u": U_OLUTLASI, "s": S_OLUTLASI, "pohja": 0.0212, "taysi": 0.1480, "r": 0.0335, "ote": 0.082, "h": 0.184, "seg": 84, "paino": [0.1230, 0.054], "merkki": "lapin_kuuma"},
	"viinilasi": {"u": U_VIINI, "s": S_VIINI, "pohja": 0.0740, "taysi": 0.1120, "r": 0.0045, "ote": 0.045, "h": 0.190, "seg": 40},
	"kuohulasi": {"u": U_KUOHU, "s": S_KUOHU, "pohja": 0.0458, "taysi": 0.1210, "r": 0.0200, "ote": 0.066, "h": 0.146, "seg": 36},
	"kolalasi": {"u": U_KOLA, "s": S_KOLA, "pohja": 0.0175, "taysi": 0.1240, "r": 0.0300, "ote": 0.060, "h": 0.150, "seg": 40, "paino": [0.0830, 0.062], "merkki": "kolaa"},
	"juomalasi": {"u": U_RENGAS, "s": S_RENGAS, "pohja": 0.0075, "taysi": 0.0700, "r": 0.0315, "ote": 0.046, "h": 0.092, "seg": 40},
}
## vari = läpi kulkeva valo (a = sameus), pinta = väri ylhäältä, vaahto (m), kuplat 0..1.
const JUOMAT := {
	"olut": {"vari": Color(0.98, 0.66, 0.10, 0.42), "pinta": Color(0.86, 0.55, 0.10), "vaahto": 0.024, "kuplat": 1.0},
	"punaviini": {"vari": Color(0.42, 0.02, 0.05, 0.62), "pinta": Color(0.30, 0.015, 0.04)},
	"valkoviini": {"vari": Color(0.98, 0.90, 0.60, 0.12), "pinta": Color(0.86, 0.75, 0.46)},
	"kuohuviini": {"vari": Color(0.98, 0.82, 0.40, 0.16), "pinta": Color(0.88, 0.70, 0.36), "kuplat": 1.6},
	"viski": {"vari": Color(0.88, 0.44, 0.08, 0.30), "pinta": Color(0.60, 0.29, 0.06)},
	"kola": {"vari": Color(0.16, 0.05, 0.02, 0.86), "pinta": Color(0.12, 0.04, 0.018), "kuplat": 0.5},
	"vesi": {"vari": Color(0.96, 0.99, 1.0, 0.0), "kirkas": true},
}
const SARMAT := 12

static var _v := {}
static var _m := {}


# --- Julkiset -------------------------------------------------------------------------------------------------------

## Yksi lasi solmuna. o: juoma (JUOMAT, "" = tyhjä), taso (0..1, oletus 1), merkki (painatus, "" = ei), jaita (määrä), pilli (bool).
static func tee(laji: String, o := {}) -> Node3D:
	var tie: Dictionary = LASIT[laji]
	var juoma: String = o.get("juoma", "")
	var n := Node3D.new()
	n.name = laji.capitalize()
	n.set_meta("lasi", laji)
	n.set_meta("sisalto", juoma)
	n.set_meta("merkki", o.get("merkki", tie.get("merkki", "")) if tie.has("paino") else "")
	var lasi := _osa(n, "Lasi", _verkko("lasi/" + laji, _runko.bind(laji)))
	var merkki: String = n.get_meta("merkki")
	if merkki != "":
		var pa := _osa(n, "Painatus", _verkko("paino/" + laji, _painatus.bind(laji)))
		pa.material_override = _paino_aine(merkki)
		pa.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_osa(n, "Varjo", null).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
	if juoma != "" and not JUOMAT[juoma].get("kirkas", false):
		_osa(n, "Pinta", _verkko("pinta/" + laji, _pinta.bind(laji))).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for i in int(o.get("jaita", 0)):
		var j := _osa(n, "Jaa%d" % i, _verkko("jaa/%d" % (i % 3), _jaapala.bind(i % 3)))
		j.material_override = _jaa_aine()
		j.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if o.get("pilli", false):
		var p := _osa(n, "Pilli", _verkko("pilli/" + laji, _pilli.bind(laji)))
		p.material_override = _pilli_aine()
	_aineet(n, lasi, float(o.get("taso", 1.0)), {})
	return n


## Juoman määrä 0..1 valmiiseen lasiin: omat materiaalit, vaahto ohenee juodessa ja siitä jää jäljet lasiin.
static func aseta_taso(n: Node3D, taso: float) -> void:
	_aineet(n, n.get_node("Lasi"), taso, n.get_meta("omat", {}))


## Baarin pöydän i lasi: tuoppeja ja olutlaseja eri tasoilla ja suunnissa; drinkki = joka toinen on jäinen kolajuoma pillillä.
static func poytaan(i: int, drinkki := false) -> Node3D:
	var v: Array = [["tuoppi", 1.0], ["olutlasi", 0.55], ["tuoppi", 0.3], ["olutlasi", 1.0], ["tuoppi", 0.7]][posmod(i, 5)]
	var n := tee("kolalasi", {"juoma": "kola", "taso": [0.9, 0.5][posmod(i, 4) / 2], "merkki": "", "jaita": 3, "pilli": true}) if drinkki and posmod(i, 2) == 1 else tee(v[0], {"juoma": "olut", "taso": v[1]})
	n.rotation.y = 0.5 + i * 2.4
	return n


## Viininjäähdytin (origo pohjassa, korkeus 0,15 m): kiillotettu ämpäri, rullattu reuna, rengaskahvat ja jääpaloja pullon ympärillä.
static func jaahdytin(parent: Node3D, p: Vector3) -> Node3D:
	var n := Node3D.new()
	n.name = "Jaahdytin"
	n.position = p
	parent.add_child(n)
	_osa(n, "Ampari", _verkko("ampari", _ampari)).material_override = Varusteet.kiilto(Color(0.80, 0.81, 0.83), 0.9, 0.22)
	for i in 16:
		var j := _osa(n, "Jaa%d" % i, _verkko("jaa/%d" % (i % 3), _jaapala.bind(i % 3)))
		j.material_override = _jaa_aine()
		var an := i * 2.4
		var r := 0.062 if i < 11 else 0.050
		j.position = Vector3(sin(an) * r, 0.118 + 0.006 * (i % 3) + (0.010 if i >= 11 else 0.0), cos(an) * r)
		j.rotation = Vector3(i * 0.7, an, i * 0.4)
		j.scale = Vector3.ONE * 1.15
	return n


static func sade(laji: String) -> float:
	return LASIT[laji].r


static func korkeus(laji: String) -> float:
	return LASIT[laji].h


## Kohta akselilla, joka tulee kämmenen keskelle (Ote.hold at).
static func ote(laji: String) -> Vector3:
	return Vector3(0, LASIT[laji].ote, 0)


## Juoman pinnan korkeus lasissa (m), kun taso on 0..1.
static func pinta(laji: String, taso: float) -> float:
	return lerpf(float(LASIT[laji].pohja) + 0.0012, LASIT[laji].taysi, clampf(taso, 0.0, 1.0))


## Vaahdon paksuus (m): täydessä paksu, puolillaan ohut ja pohjalla rengas.
static func vaahto(juoma: String, taso: float) -> float:
	var v: float = JUOMAT[juoma].get("vaahto", 0.0) if juoma != "" else 0.0
	return v * lerpf(0.13, 1.0, pow(clampf(taso, 0.0, 1.0), 1.6))


# --- Materiaalit ----------------------------------------------------------------------------------------------------

## Asettaa lasin ja pinnan materiaalit tasolle. omat tyhjä = jaetut välimuistista (sama taso ja juoma), muuten solmun omat.
static func _aineet(n: Node3D, lasi: MeshInstance3D, taso: float, omat: Dictionary) -> void:
	var laji: String = n.get_meta("lasi")
	var juoma: String = n.get_meta("sisalto")
	var tie: Dictionary = LASIT[laji]
	var eka := lasi.material_override == null
	if not eka and omat.is_empty():
		omat = {"lasi": lasi.material_override.duplicate()}
		if n.has_node("Pinta"):
			omat.pinta = (n.get_node("Pinta") as MeshInstance3D).material_override.duplicate()
		n.set_meta("omat", omat)
	var merkki: String = n.get_meta("merkki")
	var avain := "%s/%s/%s/%.3f" % [laji, juoma, merkki, taso]
	var a: ShaderMaterial = omat.get("lasi", null)
	var p: ShaderMaterial = omat.get("pinta", null)
	var valmis := eka and Lukko.on(_m, "a/" + avain)
	if eka:
		a = Lukko.hae(_m, "a/" + avain) if valmis else ShaderMaterial.new()
		p = (Lukko.hae(_m, "p/" + avain) if valmis else ShaderMaterial.new()) if n.has_node("Pinta") else null
	lasi.material_override = a
	if p != null:
		(n.get_node("Pinta") as MeshInstance3D).material_override = p
	var y := pinta(laji, taso) if juoma != "" else -1.0
	if not valmis:
		var jt: Dictionary = JUOMAT.get(juoma, {})
		var vh := vaahto(juoma, taso)
		var huuli: Vector2 = tie.s[0]
		var yhteiset := {"pinta": y, "vaahto": vh, "pohja": tie.pohja, "huuli_y": huuli.y, "huuli_r": (tie.s[2] as Vector2).x}
		if eka:
			a.shader = load("res://shaders/juomalasi.gdshader")
			if merkki != "":
				var koko: float = tie.paino[1]
				a.set_shader_parameter("paino", load("res://assets/juomat/lasi_%s.png" % merkki))
				a.set_shader_parameter("paino_ala", Vector3(tie.paino[0] + koko / 2.0, koko, koko / 2.0 / _ulko_r(tie.u, tie.paino[0])))
			if juoma != "":
				a.set_shader_parameter("juoma", jt.vari)
				a.set_shader_parameter("kuplat", jt.get("kuplat", 0.0))
			if p != null:
				p.shader = load("res://shaders/juomalasi_pinta.gdshader")
				p.set_shader_parameter("vari", jt.pinta)
				p.set_shader_parameter("kuplat", jt.get("kuplat", 0.0))
				var prof := PackedVector2Array(tie.s)
				p.set_shader_parameter("pisteita", prof.size())
				prof.resize(16)
				p.set_shader_parameter("profiili", prof)
		for k: String in yhteiset:
			a.set_shader_parameter(k, yhteiset[k])
			if p != null:
				p.set_shader_parameter(k, yhteiset[k])
		a.set_shader_parameter("jalki", float(tie.taysi) + 0.010 if juoma == "olut" and taso < 0.97 else 0.0)
		if eka:
			Lukko.aseta(_m, "a/" + avain, a)
			if p != null:
				Lukko.aseta(_m, "p/" + avain, p)
	_kelluta(n, laji, y)
	# Lasi lukee ruudun kuvaa, joten se ei itse heitä varjoa: oma varjoverkko juoman ja vaahdon yläpintaan asti.
	var yla := snappedf(y + vaahto(juoma, taso), 0.004) if y > 0.0 else float(tie.pohja)
	(n.get_node("Varjo") as MeshInstance3D).mesh = _verkko("varjo/%s/%.3f" % [laji, yla], _varjo.bind(laji, yla))


## Jääpalat kelluvat pinnassa ja painuvat pohjaa kohti, kun juoma vähenee.
static func _kelluta(n: Node3D, laji: String, y: float) -> void:
	var r := _sisa_r(LASIT[laji].s, y)
	var i := 0
	while n.has_node("Jaa%d" % i):
		var j: Node3D = n.get_node("Jaa%d" % i)
		var an := 0.6 + i * TAU / 3.0
		var syva := 0.0045 - 0.010 * (i / 3)
		j.position = Vector3(sin(an), 0, cos(an)) * maxf(r - 0.0195, 0.0) + Vector3(0, maxf(y + syva - 0.0035 * (i % 3), float(LASIT[laji].pohja) + 0.011 + 0.006 * (i % 3)), 0)
		j.rotation = Vector3(0.25 + 0.4 * i, an + 0.5 * i, 0.2 - 0.3 * i)
		i += 1


static func _paino_aine(merkki: String) -> ShaderMaterial:
	var avain := "paino/" + merkki
	if not Lukko.on(_m, avain):
		var m := ShaderMaterial.new()
		m.shader = load("res://shaders/juomalasi_paino.gdshader")
		m.set_shader_parameter("kuva", load("res://assets/juomat/lasi_%s.png" % merkki))
		Lukko.aseta(_m, avain, m)
	return Lukko.hae(_m, avain)


## Jää on peittävä: läpinäkyvä jäisi lasin taitosta pois. Harmaanvalkoinen, kiiltävä, reunat valkoiset.
static func _jaa_aine() -> StandardMaterial3D:
	if not Lukko.on(_m, "jaa"):
		var m := StandardMaterial3D.new()
		m.albedo_color = Color(0.86, 0.86, 0.84)
		m.roughness = 0.08
		m.metallic_specular = 0.8
		m.rim_enabled = true
		m.rim = 0.8
		m.rim_tint = 0.1
		m.vertex_color_use_as_albedo = true
		m.vertex_color_is_srgb = true
		Lukko.aseta(_m, "jaa", m)
	return Lukko.hae(_m, "jaa")


static func _pilli_aine() -> StandardMaterial3D:
	if not Lukko.on(_m, "pilli"):
		var m := StandardMaterial3D.new()
		m.vertex_color_use_as_albedo = true
		m.vertex_color_is_srgb = true
		m.roughness = 0.35
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
		Lukko.aseta(_m, "pilli", m)
	return Lukko.hae(_m, "pilli")


# --- Verkot ---------------------------------------------------------------------------------------------------------

static func _osa(n: Node3D, nimi: String, m: Mesh) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = nimi
	mi.mesh = m
	n.add_child(mi)
	return mi


static func _verkko(nimi: String, tee_: Callable) -> ArrayMesh:
	if not Lukko.on(_v, nimi):
		Lukko.aseta(_v, nimi, tee_.call())
	return Lukko.hae(_v, nimi)


## Ulkopinnan säteen kerroin: tuopin särmät ja sileä ikkuna painatuksen kohdalla, olutlasin kiertyvä uurre.
static func _muoto(laji: String, a: float, y: float) -> float:
	match laji:
		"tuoppi":
			if y < 0.004 or y > 0.187:
				return 0.985
			var u := fposmod(a, TAU / SARMAT) - PI / SARMAT
			var sarma := cos(PI / SARMAT) / cos(u)
			var kulma := absf(wrapf(a, -PI, PI))
			var silea := (1.0 - smoothstep(0.80, 1.0, kulma)) * smoothstep(0.039, 0.051, y) * (1.0 - smoothstep(0.131, 0.143, y))
			return lerpf(sarma * 1.008, 0.976, silea)
		"olutlasi":
			var w := smoothstep(0.024, 0.045, y) * (1.0 - smoothstep(0.160, 0.180, y))
			return 1.0 + w * 0.026 * (absf(cos(7.0 * (a - y * 9.0))) - 0.6)
	return 1.0


static func _runko(laji: String) -> ArrayMesh:
	var tie: Dictionary = LASIT[laji]
	var k := Varusteet.Pinta.new()
	k.sorvi(tie.u, tie.seg, func(q: Vector3, a: float, _i: int) -> Vector3:
		var f := _muoto(laji, a, q.y)
		return Vector3(q.x * f, q.y, q.z * f))
	k.sorvi(tie.s, 28)
	if laji == "tuoppi":
		var alku := k.v.size()
		_kahva(k)
		for i in range(alku, k.v.size()):
			k.c[i] = Color(1.0, 0.16, 0.0)
	return k.verkko()


## Varjon muoto: ulkopinta pohjasta korkeudelle yla, tyhjässä lasissa vain umpilasi (seinämä päästää valon läpi).
static func _varjo(laji: String, yla: float) -> ArrayMesh:
	var k := Varusteet.Pinta.new()
	var p: Array = []
	for q: Vector2 in LASIT[laji].u:
		if q.y < yla or p.size() < 4:
			p.append(q)
	p.append(Vector2((p.back() as Vector2).x, yla))
	p.append(Vector2(0.0, yla + 0.0004))
	k.sorvi(p, 16)
	if laji == "tuoppi":
		_kahva(k)
	return k.verkko()


## Tuopin kahva -Z:lla: D-kaari, jonka sisään mahtuvat sormet; päät levenevät lasin kylkeen.
static func _kahva(k: Object) -> void:
	var polku := _kaari([Vector3(0, 0.1500, -0.0385), Vector3(0, 0.1545, -0.0520), Vector3(0, 0.1510, -0.0680), Vector3(0, 0.1370, -0.0775), Vector3(0, 0.1120, -0.0805), Vector3(0, 0.0860, -0.0790),
		Vector3(0, 0.0650, -0.0730), Vector3(0, 0.0520, -0.0600), Vector3(0, 0.0480, -0.0385)], 4)
	_putki(k, polku, func(u: float) -> Vector2:
		var paa := 1.0 + 0.55 * pow(absf(u * 2.0 - 1.0), 8.0)
		return Vector2(0.0082, 0.0052) * paa, 14)


## Catmull-Rom-käyrä pisteiden läpi, n väliä pistettä kohti.
static func _kaari(p: Array, n: int) -> PackedVector3Array:
	var o := PackedVector3Array()
	for i in p.size() - 1:
		for j in n:
			o.append((p[i] as Vector3).cubic_interpolate(p[i + 1], p[maxi(i - 1, 0)], p[mini(i + 2, p.size() - 1)], float(j) / n))
	o.append(p.back())
	return o


## Soikea putki polkua pitkin yz-tasossa: koko.call(0..1) = puoliakselit (x-suunta, tason suunta). varit: Callable(j) -> Color.
static func _putki(k: Object, polku: PackedVector3Array, koko: Callable, seg: int, vari := Callable()) -> void:
	var p: Array = []
	var t: Array = []
	var c: Array = []
	for i in polku.size():
		var ta := (polku[mini(i + 1, polku.size() - 1)] - polku[maxi(i - 1, 0)]).normalized()
		var si := Vector3.RIGHT
		var no := si.cross(ta).normalized()
		var s: Vector2 = koko.call(float(i) / (polku.size() - 1))
		var a := PackedVector3Array()
		var b := PackedVector2Array()
		var d := PackedColorArray()
		for j in seg + 1:
			var an := TAU * j / seg
			a.append(polku[i] + si * (cos(an) * s.x) + no * (sin(an) * s.y))
			b.append(Vector2(float(j) / seg, i))
			d.append(vari.call(j) if vari.is_valid() else Color.BLACK)
		p.append(a)
		t.append(b)
		c.append(d)
	k.hila(p, t, {"saumat": [[0, seg]], "varit": c, "kaanna": true})


## Painatuksen kääntöpuoli: sarakkeet lasin särmien kohdilla ja säde lasin muodon mukaan (0,3 mm ulkopinnan sisällä). Etupuoli on
## lasin varjostimessa, jossa reuna pehmenee.
static func _painatus(laji: String) -> ArrayMesh:
	var tie: Dictionary = LASIT[laji]
	var k := Varusteet.Pinta.new()
	var keski: float = tie.paino[0]
	var koko: float = tie.paino[1]
	var y0 := keski - koko / 2.0
	var y1 := keski + koko / 2.0
	var ys: Array = [y0]
	for q: Vector2 in (tie.u as Array).slice(4):
		if q.y > y0 + 0.0015 and q.y < y1 - 0.0015:
			ys.append(q.y)
	ys.append(y1)
	var r0 := _ulko_r(tie.u, keski)
	var puoli := koko / 2.0 / r0
	var kulmat: Array = [-puoli]
	for j in range(-int(tie.seg), int(tie.seg) + 1):
		var an: float = TAU * j / float(tie.seg)
		if an > -puoli + 0.01 and an < puoli - 0.01:
			kulmat.append(an)
	kulmat.append(puoli)
	var p: Array = []
	var t: Array = []
	for y: float in ys:
		var a := PackedVector3Array()
		var b := PackedVector2Array()
		for an: float in kulmat:
			var rr := _ulko_r(tie.u, y) * _muoto(laji, an, y) - 0.0003
			a.append(Vector3(sin(an) * rr, y, cos(an) * rr))
			b.append(Vector2((an + puoli) / (2.0 * puoli), (y1 - y) / (y1 - y0)))
		p.append(a)
		t.append(b)
	k.hila(p, t, {"kaanna": true})  # sisäänpäin: kääntöpuoli
	return k.verkko()


## Juoman pinta: levy täyden lasin kohdalla; varjostin siirtää sen tason ja kallistuksen mukaan. UV = (säde 0..1, kulma 0..1).
static func _pinta(laji: String) -> ArrayMesh:
	var tie: Dictionary = LASIT[laji]
	var k := Varusteet.Pinta.new()
	var y: float = tie.taysi
	var r := _sisa_r(tie.s, y)
	var p: Array = []
	var t: Array = []
	for u: float in [1.0, 0.93, 0.75, 0.45, 0.0]:
		var a := PackedVector3Array()
		var b := PackedVector2Array()
		for j in 37:
			var an := TAU * j / 36.0
			a.append(Vector3(sin(an) * u * r, y + 0.0004 * (1.0 - u), cos(an) * u * r))
			b.append(Vector2(u, j / 36.0))
		p.append(a)
		t.append(b)
	k.hila(p, t, {"saumat": [[0, 36]]})
	return k.verkko()


## Sisäpinnan säde korkeudella y (profiili ylhäältä alas).
static func _sisa_r(s: Array, y: float) -> float:
	for i in range(1, s.size() - 1):
		var a: Vector2 = s[i]
		var b: Vector2 = s[i + 1]
		if y <= a.y and y >= b.y and a.y > b.y:
			return lerpf(b.x, a.x, (y - b.y) / (a.y - b.y))
	return (s[1] as Vector2).x if y > (s[1] as Vector2).y else 0.0


static func _ulko_r(u: Array, y: float) -> float:
	for i in range(3, u.size() - 1):
		var a: Vector2 = u[i]
		var b: Vector2 = u[i + 1]
		if y >= a.y and y <= b.y and b.y > a.y:
			return lerpf(a.x, b.x, (y - a.y) / (b.y - a.y))
	return (u[4] as Vector2).x


static func _ampari() -> ArrayMesh:
	var k := Varusteet.Pinta.new()
	k.sorvi([Vector2(0.0, 0.004), Vector2(0.052, 0.003), Vector2(0.060, 0.0), Vector2(0.0635, 0.003), Vector2(0.0660, 0.014), Vector2(0.0665, 0.018), Vector2(0.0668, 0.024), Vector2(0.0755, 0.080),
		Vector2(0.0840, 0.138), Vector2(0.0868, 0.1405), Vector2(0.0885, 0.1450), Vector2(0.0868, 0.1492), Vector2(0.0838, 0.1498), Vector2(0.0818, 0.1470), Vector2(0.0815, 0.138),
		Vector2(0.0730, 0.080), Vector2(0.0640, 0.022), Vector2(0.0560, 0.016), Vector2(0.0, 0.015)], 40)
	for s: float in [-1.0, 1.0]:  # rengaskahvat
		var p: Array = []
		var t: Array = []
		for i in 17:
			var a := TAU * i / 16.0
			var keski := Vector3(sin(a) * 0.017, 0.106 + cos(a) * 0.017, s * (0.0835 + (cos(a) + 1.0) * 0.0008))
			var ulos := Vector3(sin(a), cos(a), 0)
			var rp := PackedVector3Array()
			var rt := PackedVector2Array()
			for j in 9:
				var b := TAU * j / 8.0
				rp.append(keski + ulos * (cos(b) * 0.0026) + Vector3(0, 0, 1) * (sin(b) * 0.0026))
				rt.append(Vector2(j / 8.0, i / 16.0))
			p.append(rp)
			t.append(rt)
		k.hila(p, t, {"saumat": [[0, 8]]})
	return k.verkko()


## Jääpala 24 mm: sulaneet pyöreät särmät (superellipsoidi) ja himmeä ydin väreinä.
static func _jaapala(i: int) -> ArrayMesh:
	var k := Varusteet.Pinta.new()
	var p: Array = []
	var t: Array = []
	var c: Array = []
	var puoli: Vector3 = [Vector3(0.0118, 0.0105, 0.0120), Vector3(0.0110, 0.0118, 0.0112), Vector3(0.0122, 0.0100, 0.0108)][i]
	for r in 11:
		var th := -PI / 2.0 + PI * r / 10.0
		var a := PackedVector3Array()
		var b := PackedVector2Array()
		var d := PackedColorArray()
		for j in 21:
			var an := TAU * j / 20.0
			var u := Vector3(cos(th) * sin(an), sin(th), cos(th) * cos(an))
			var q := Vector3(signf(u.x) * pow(absf(u.x), 0.42), signf(u.y) * pow(absf(u.y), 0.42), signf(u.z) * pow(absf(u.z), 0.42)) * puoli
			a.append(q)
			b.append(Vector2(j / 20.0, r / 10.0))
			var ydin := clampf((q / puoli).length() - 1.0, 0.0, 0.7)
			d.append(Color(0.74, 0.78, 0.79).lerp(Color(1, 1, 1), ydin))
		p.append(a)
		t.append(b)
		c.append(d)
	k.hila(p, t, {"saumat": [[0, 20]], "varit": c})
	return k.verkko()


## Taitepilli pohjasta huulen yli: punaiset pitkittäisraidat ja haitari taitteessa.
static func _pilli(laji: String) -> ArrayMesh:
	var tie: Dictionary = LASIT[laji]
	var k := Varusteet.Pinta.new()
	var h: float = tie.h
	var r := (tie.s[2] as Vector2).x
	var y0: float = float(tie.pohja) + 0.004
	var ala := Vector3(0, y0, 0.012)
	var yla := Vector3(0, h + 0.022, -r + 0.0005)
	var polku := PackedVector3Array()
	for i in 9:
		polku.append(ala.lerp(yla, i / 8.0))
	var suunta := (yla - ala).normalized()
	var loppu := Vector3(0, 0.42, -0.91).normalized()
	var c := yla
	for i in 12:
		c += suunta.slerp(loppu, i / 11.0) * 0.0019
		polku.append(c)
	for i in 4:
		c += loppu * 0.011
		polku.append(c)
	var n := polku.size()
	_putki(k, polku, func(u: float) -> Vector2:
		var i := roundi(u * (n - 1))
		var f := 1.0 + (0.13 if i % 2 == 0 else -0.10) * float(i > 8 and i < 21)
		return Vector2(0.0027, 0.0027) * f, 16, func(j: int) -> Color: return Color(0.86, 0.10, 0.12) if j % 4 < 2 else Color(0.97, 0.97, 0.95))
	return k.verkko()
