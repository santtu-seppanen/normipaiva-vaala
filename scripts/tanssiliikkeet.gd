extends RefCounted
## Tanssiliikkeet tanssikehoon (tanssikeho.gd, docs/tanssi.md). Liike on funktio (keho, b, args) -> asento, jossa b on
## iskuja liikkeen alusta (musiikin tahti, hidas tanssi noin 70–80 iskua/min). Vartalon liike ja kädet ovat erikseen,
## ja ohjelma yhdistää ne: [vartalo, iskut, kädet, args]. Liikkeet aksentoituvat iskuille (painonsiirto tapahtuu iskun
## alussa ja asettuu, ei tasaista siniaaltoa), ja kädet ja pää tulevat vartalon perässä (jouset tanssikehossa).
##
## Referenssit: striptease- ja käärmetanssin perusliikkeet (lantion keinunta ja kahdeksikko, kehoaalto rinnasta
## lantioon, lasku kyykkyyn ja nousu pakarat edellä selkä viimeisenä, hiusheitto, kääntö selin ja katse olan yli,
## käärmeen esittely yleisölle). Käärmeen kanssa liikkeet ovat hitaita ja pehmeitä (python ei pidä nopeista
## kierroksista), ylävartalo rauhallinen ja lantio tanssii.

const Keho := preload("res://scripts/tanssikeho.gd")

## Kanavien lepoarvot sekoitusta varten (liike, jolla kanavaa ei ole, sekoitetaan tätä kohti).
const LEPO := {"lantio": Vector3.ZERO, "lantio_k": Vector3.ZERO, "ylakeho": Vector3.ZERO, "s1": Vector3.ZERO,
	"s2": Vector3.ZERO, "s3": Vector3.ZERO, "paa": Vector3.ZERO, "olka_l": Vector2.ZERO, "olka_r": Vector2.ZERO,
	"kaanto": 0.0, "jl": Vector3.ZERO, "jr": Vector3.ZERO, "jl_kanta": 0.0, "jr_kanta": 0.0, "jl_kierto": 0.12,
	"jr_kierto": 0.12, "pl": Vector3(-0.18, 0.0, 1.0), "pr": Vector3(0.18, 0.0, 1.0), "kl_abs": 0.0, "kr_abs": 0.0,
	"kl_ow": 0.0, "kr_ow": 0.0, "kl_auki": 0.6, "kr_auki": 0.6, "_kaarme_b": 0.0, "kl_pois": 0.0, "kr_pois": 0.0,
	"jalat_pois": 0.0,
	# Käsien kohteet ja kyynärpäät kuten tanssikeho.gd _kasi oletuksina (kädet riippuvat): liike ilman käsiä (null)
	# sekoittuu käsiliikkeeseen kaarena olkapään ympäri, eikä kohde hyppää ja jousi vedä sitä olkapään vierestä.
	"kl": Vector3(-0.12, -0.5, 0.08), "kr": Vector3(0.12, -0.5, 0.08), "kl_kyyn": Vector3(-0.6, -0.3, -0.5),
	"kr_kyyn": Vector3(0.6, -0.3, -0.5)}


# --- Apufunktiot ---------------------------------------------------------------------------------

static func _e(x: float) -> float:
	return smoothstep(0.0, 1.0, clampf(x, 0.0, 1.0))


## Painonsiirto -1..1 (oikealle +): siirtyy jakson alussa (60 % jaksosta) ja pysyy, sitten takaisin.
static func _vuoro(b: float, jakso: float) -> float:
	var n := floori(b / jakso)
	var u := (b - n * jakso) / jakso
	var suunta := 1.0 if posmod(n, 2) == 0 else -1.0
	return lerpf(-suunta, suunta, _e(u / 0.6))


## Siirtymän notkahdus 0..1 painonsiirron keskellä (polvet joustavat).
static func _notko(b: float, jakso: float) -> float:
	var u := fposmod(b, jakso) / jakso
	return sin(clampf(u / 0.6, 0.0, 1.0) * PI)


## Askel: jalka nousee (kaari) ja siirtyy kohtaan siirto iskuvälillä [b0, b0 + kesto]; palauttaa [siirto, nosto].
static func _askel(b: float, b0: float, kesto: float, alku: Vector3, loppu: Vector3, korkeus := 0.06) -> Array:
	var u := clampf((b - b0) / kesto, 0.0, 1.0)
	return [alku.lerp(loppu, _e(u)), sin(u * PI) * korkeus]


## Kaksi asentoa sekoitettuna: w = 0 -> a, 1 -> b. Puuttuva kanava sekoitetaan lepoarvoa kohti.
static func sekoita(a: Dictionary, b: Dictionary, w: float) -> Dictionary:
	if w <= 0.0:
		return a
	if w >= 1.0:
		return b
	var out := {}
	for k: String in a:
		var va: Variant = a[k]
		var vb: Variant = b.get(k, LEPO.get(k, va))
		out[k] = kaari(va, vb, w) if KAARI.has(k) else _lerp(va, vb, w)
	for k: String in b:
		if not out.has(k):  # kanava vain uudessa: lepoarvosta, käden kohteet kaarena (ei olkapään vierestä)
			var lv: Variant = LEPO.get(k, b[k])
			out[k] = kaari(lv, b[k], w) if KAARI.has(k) else _lerp(lv, b[k], w)
	# Kämmenen asento löystyy siirtymän keskellä: käsi seuraa kyynärvartta, eikä ranne väänny kahden asennon välissä.
	for k: String in ["kl_ow", "kr_ow"]:
		if out.has(k):
			out[k] = float(out[k]) * (1.0 - 0.9 * sqrt(sin(PI * w)))
	return out


## Olkapäästä mitatut käden kohteet ja suunnat (kyynärpää, sormet, kämmen) sekoitetaan kaarena (suunta pallon pintaa
## pitkin, pituus lineaarisesti): käsi ei oikaise olkapään läheltä, eikä suunta käy nollassa (sormet alas -> ylös).
const KAARI := {"kl": true, "kr": true, "kl_kyyn": true, "kr_kyyn": true, "kl_sormet": true, "kr_sormet": true,
	"kl_kammen": true, "kr_kammen": true}


static func kaari(a: Variant, b: Variant, w: float) -> Variant:
	if typeof(a) != TYPE_VECTOR3 or typeof(b) != TYPE_VECTOR3:
		return _lerp(a, b, w)
	var va: Vector3 = a
	var vb: Vector3 = b
	if va.length() < 0.01 or vb.length() < 0.01:
		return va.lerp(vb, w)
	return va.normalized().slerp(vb.normalized(), w) * lerpf(va.length(), vb.length(), w)


static func _lerp(a: Variant, b: Variant, w: float) -> Variant:
	if typeof(a) != typeof(b):
		return b if w >= 0.5 else a
	match typeof(a):
		TYPE_FLOAT, TYPE_VECTOR2, TYPE_VECTOR3:
			return a + (b - a) * w
		TYPE_BOOL, TYPE_INT, TYPE_STRING:
			return b if w >= 0.5 else a
	return b if w >= 0.5 else a


## Yhdistää asennot: myöhempi korvaa saman kanavan.
static func yhdista(osat: Array) -> Dictionary:
	var out := {}
	for o: Dictionary in osat:
		out.merge(o, true)
	return out


## Ohjelma: [[vartalo: Callable, iskut: float, kädet: Callable, args: Dictionary], ...] silmukkana. Palauttaa asennon
## iskulla b; jakson alussa edellinen liike jatkuu ja sekoittuu uuteen siirto-iskun aikana.
static func soita(k: Keho, ohjelma: Array, b: float, siirto := 1.0) -> Dictionary:
	var kesto := 0.0
	for o: Array in ohjelma:
		kesto += float(o[1])
	var t := fposmod(b, kesto)
	var alku := 0.0
	var i := 0
	while i < ohjelma.size() - 1 and t >= alku + float(ohjelma[i][1]):
		alku += float(ohjelma[i][1])
		i += 1
	var lb := t - alku
	var nyt := _arvioi(k, ohjelma[i], lb)
	if lb < siirto:
		var j := posmod(i - 1, ohjelma.size())
		var ed := _arvioi(k, ohjelma[j], float(ohjelma[j][1]) + lb)
		return sekoita(ed, nyt, _e(lb / siirto))
	return nyt


## Liikkeen nimi ja paikka ohjelmassa (testit ja kuvat): [indeksi, iskut liikkeen alusta].
static func kohta(ohjelma: Array, b: float) -> Array:
	var kesto := 0.0
	for o: Array in ohjelma:
		kesto += float(o[1])
	var t := fposmod(b, kesto)
	var alku := 0.0
	var i := 0
	while i < ohjelma.size() - 1 and t >= alku + float(ohjelma[i][1]):
		alku += float(ohjelma[i][1])
		i += 1
	return [i, t - alku]


static func pituus(ohjelma: Array) -> float:
	var kesto := 0.0
	for o: Array in ohjelma:
		kesto += float(o[1])
	return kesto


static func _arvioi(k: Keho, o: Array, b: float) -> Dictionary:
	var args: Dictionary = o[3] if o.size() > 3 else {}
	var a: Dictionary = (o[0] as Callable).call(k, b, args)
	if o.size() > 2 and o[2] != null:
		a.merge((o[2] as Callable).call(k, b, args), true)
	if args.get("selin", false):
		_selin(a, args)
	return a


## Selin yleisöön: koko vartalo puoli kierrosta ja katse olan yli yleisöön (rinta ja pää kiertyvät).
static func _selin(a: Dictionary, args: Dictionary) -> void:
	var puoli: float = args.get("olka", 1.0)  # +1 oikean olan yli, -1 vasemman
	a["kaanto"] = float(a.get("kaanto", 0.0)) + PI
	var yk: Vector3 = a.get("ylakeho", Vector3.ZERO)
	a["ylakeho"] = yk + Vector3(0.0, 0.0, 0.28 * puoli)
	var p: Vector3 = a.get("paa", Vector3.ZERO)
	a["paa"] = p + Vector3(-0.05, 0.06 * puoli, 1.15 * puoli)


# --- Vartalon liikkeet -----------------------------------------------------------------------------

## Perusasento: paino tasan, polvet pehmeät, pieni hengitys ja lantion keinahdus (siirtymiin ja odotukseen).
static func seisonta(_k: Keho, b: float, args: Dictionary) -> Dictionary:
	var v: float = args.get("voima", 0.5)
	var h := sin(TAU * b / 4.0)
	return {"lantio": Vector3(0.02 * h * v, -0.015, 0.0), "lantio_k": Vector3(0.04, -0.04 * h * v, 0.03 * h * v),
		"ylakeho": Vector3(0.0, -0.015 * h * v, 0.0), "paa": Vector3(0.0, 0.03 * h * v, 0.0),
		"jl_kanta": 0.15 * maxf(0.0, h) * v, "jr_kanta": 0.15 * maxf(0.0, -h) * v}


## Lantion keinunta: paino siirtyy kahden iskun välein jalalta toiselle iskun alussa. Painottomalla puolella kantapää
## nousee ja polvi taipuu eteen ja sisään, lantio kallistuu (painoton lonkka alas) ja kiertyy, rinta vastaan, pää
## kallistuu painon puolelle.
static func keinunta(_k: Keho, b: float, args: Dictionary) -> Dictionary:
	var jakso: float = args.get("jakso", 2.0)
	var v: float = args.get("voima", 1.0)
	var s := _vuoro(b, jakso)
	var dip := _notko(b, jakso)
	var a := {
		"lantio": Vector3(0.1 * s * v, -0.03 - 0.025 * dip, 0.012),
		"lantio_k": Vector3(0.07, -0.16 * s * v, 0.09 * s * v),
		"ylakeho": Vector3(0.015, -0.06 * s * v, -0.06 * s * v),
		"paa": Vector3(0.02 * dip, 0.06 * s * v, 0.02 * s),
		"jl_kanta": 0.42 * maxf(0.0, s) * v, "jr_kanta": 0.42 * maxf(0.0, -s) * v,
		"pl": Vector3(-0.18 + 0.2 * maxf(0.0, s), 0.0, 1.0), "pr": Vector3(0.18 - 0.2 * maxf(0.0, -s), 0.0, 1.0),
	}
	return a


## Tankokävely (kaarmetanssi.gd kiertää juuren tangon ympäri ja laskee askeleet; oikea käsi tangossa): lantio siirtyy
## tukijalan päälle ja kallistuu (vapaan jalan lonkka alas), kiertyy askeleen mukana ja rinta vastaan; yläkroppa nojaa
## hieman tangosta poispäin ja pää yleisöön. Askel joka iskulla: oikea parillisilla, vasen parittomilla.
static func tankokavely(_k: Keho, b: float, args: Dictionary) -> Dictionary:
	var v: float = args.get("voima", 1.0)
	var sw := -sin(PI * b)  # + = paino oikealla
	var dip := 0.5 - 0.5 * cos(TAU * b)
	return {
		# Lantio ylhäällä ja eteen (suorat jalat kuin korkokengillä), rinta ylös ja hartiat taakse.
		"lantio": Vector3(0.035 * sw * v, 0.012 - 0.012 * dip, 0.025),
		"lantio_k": Vector3(-0.02, -0.1 * sw * v, 0.08 * sw * v),
		"ylakeho": Vector3(-0.05, -0.05, -0.05 * sw * v),  # y < 0: nojaa vasemmalle, tangosta poispäin
		"paa": Vector3(-0.03, 0.04, -0.35),  # leuka ylhäällä, katse vasemman olan yli yleisöön
		"olka_l": Vector2(0.0, -0.03), "olka_r": Vector2(0.03, 0.06),
	}


## Tupsuttelu: tupsujen pyöritys (args.tupsut 1 = propellit, 2 = samaan suuntaan; kaarmetanssi.gd pyörittää tupsuja ja
## lisää rinnan 3 Hz:n shimmyn jousien ohi). Vartalo esittelee rintaa: nojaa hieman eteen yleisöön, hartiat taakse, polvet
## joustavat iskuittain. Samaan suuntaan lantio kiertää ympyrää (2 iskua), propelleissa se heiluu sivulta sivulle.
## args.eteen 0..1: syvempi nojaus (rinta lähemmäs yleisöä).
static func tupsuttelu(_k: Keho, b: float, args: Dictionary) -> Dictionary:
	var tila: int = args.get("tupsut", 1)
	var eteen: float = args.get("eteen", 0.0)
	var dip := 0.5 - 0.5 * cos(TAU * b)
	var w := TAU * b / 2.0
	var a := {
		"lantio": Vector3(0.0, -0.035 - 0.018 * dip, -0.015 - 0.02 * eteen),
		"lantio_k": Vector3(0.06, 0.0, 0.0),
		"ylakeho": Vector3(0.1 + 0.12 * eteen, 0.0, 0.0),
		"paa": Vector3(-0.06 - 0.08 * eteen, 0.0, 0.0),
		"olka_l": Vector2(0.02, -0.05), "olka_r": Vector2(0.02, -0.05),
		"jl_kanta": 0.12 * dip, "jr_kanta": 0.12 * dip,
		"pl": Vector3(-0.3, 0.0, 1.0), "pr": Vector3(0.3, 0.0, 1.0),
	}
	if tila == 2:
		a["lantio"] += Vector3(0.045 * sin(w), 0.0, 0.03 * cos(w))
		a["lantio_k"] += Vector3(0.05 * cos(w), 0.07 * sin(w), 0.0)
		a["ylakeho"] += Vector3(0.0, -0.03 * sin(w), 0.0)
	else:
		a["lantio"] += Vector3(0.05 * sin(w), 0.0, 0.0)
		a["lantio_k"] += Vector3(0.0, -0.09 * sin(w), 0.04 * sin(w))
		a["ylakeho"] += Vector3(0.0, 0.03 * sin(w), -0.03 * sin(w))
		a["jl_kanta"] = float(a["jl_kanta"]) + 0.2 * maxf(0.0, sin(w))
		a["jr_kanta"] = float(a["jr_kanta"]) + 0.2 * maxf(0.0, -sin(w))
	return a


## Lantion vaakasuora kahdeksikko (4 iskua): lantio piirtää makaavan kahdeksikon, kiertyy liikkeen johtamana, ja rinta
## pysyy rauhallisena (eristys). Polvet joustavat vuorotellen.
static func kahdeksikko(_k: Keho, b: float, args: Dictionary) -> Dictionary:
	var jakso: float = args.get("jakso", 4.0)
	var v: float = args.get("voima", 1.0)
	var w := TAU * b / jakso
	var hx := sin(w)
	var hz := sin(2.0 * w)
	return {
		"lantio": Vector3(0.07 * hx * v, -0.035 - 0.012 * (1.0 - cos(2.0 * w)), 0.04 * hz * v),
		"lantio_k": Vector3(0.07 + 0.06 * hz * v, -0.1 * hx * v, 0.22 * cos(w) * v),
		"ylakeho": Vector3(0.02, -0.035 * hx * v, -0.09 * cos(w) * v),
		"paa": Vector3(0.0, 0.05 * hx * v, 0.03 * cos(w)),
		"jl_kanta": 0.35 * maxf(0.0, hx) * v, "jr_kanta": 0.35 * maxf(0.0, -hx) * v,
		"pl": Vector3(-0.1, 0.0, 1.0), "pr": Vector3(0.1, 0.0, 1.0),
	}


## Lantion ympyrä (2–4 iskua kierros): lantio kiertää ympyrää ja kallistuu kulkusuuntaan, rinta pysyy.
static func ympyra(_k: Keho, b: float, args: Dictionary) -> Dictionary:
	var jakso: float = args.get("jakso", 4.0)
	var v: float = args.get("voima", 1.0)
	var suunta: float = args.get("suunta", 1.0)
	var w := TAU * b / jakso * suunta
	return {
		"lantio": Vector3(0.06 * sin(w) * v, -0.04, 0.05 * cos(w) * v),
		"lantio_k": Vector3(0.06 - 0.12 * cos(w) * v, -0.1 * sin(w) * v, 0.05 * sin(w)),
		"ylakeho": Vector3(0.03 + 0.03 * cos(w), -0.03 * sin(w) * v, 0.0),
		"paa": Vector3(0.0, 0.04 * sin(w), 0.0),
		"jl_kanta": 0.25 * maxf(0.0, sin(w)) * v, "jr_kanta": 0.25 * maxf(0.0, -sin(w)) * v,
	}


## Kehoaalto eteen (4 iskua): aalto kulkee rinnasta vatsaan ja lantioon. Rinta työntyy eteen (leuka nousee), sitten
## vatsa, sitten lantio eteen polvet koukussa, ja lantio palaa taakse pakarat ulos. Pää tulee rinnan perässä.
static func aalto(_k: Keho, b: float, args: Dictionary) -> Dictionary:
	var jakso: float = args.get("jakso", 4.0)
	var v: float = args.get("voima", 1.0)
	var ph := TAU * b / jakso
	var phi := 0.85
	var d0 := 0.065 * sin(ph - 3.0 * phi) * v  # lantio
	var d1 := 0.045 * sin(ph - 2.0 * phi) * v  # vyötärö
	var d2 := 0.045 * sin(ph - phi) * v  # alarinta
	var d3 := 0.05 * sin(ph) * v  # rinta
	var lantio_kallistus := (d1 - d0) / 0.13 * 0.9
	var rinta := (d3 - d2) / 0.16 + (d2 - d1) / 0.15 * 0.5
	var alhaalla := 0.5 + 0.5 * sin(ph - 3.0 * phi)  # lantio edessä: polvet koukussa
	return {
		"lantio": Vector3(0.0, -0.035 - 0.05 * alhaalla * v, d0),
		"lantio_k": Vector3(0.05 + lantio_kallistus, 0.0, 0.0),
		"ylakeho": Vector3(rinta, 0.0, 0.0),
		"s2": Vector3((d2 - d1) / 0.15 * 0.4, 0.0, 0.0),
		"paa": Vector3(-0.2 * sin(ph + 0.35) * v, 0.0, 0.0),
		"jl_kanta": 0.18 * alhaalla * v, "jr_kanta": 0.18 * alhaalla * v,
		"pl": Vector3(-0.3, 0.0, 1.0), "pr": Vector3(0.3, 0.0, 1.0),
	}


## Lasku ja nousu (8 iskua): askel leveään haaraan, lasku syvään kyykkyyn päkiöille polvet ulos lantion keinuessa,
## alhaalla rintaaalto ja katse ylös, nousu pakarat edellä (lantio ylös ja taakse, rinta alas) ja selän rullaus ylös
## pää viimeisenä. Lopuksi jalat takaisin.
static func lasku(_k: Keho, b: float, args: Dictionary) -> Dictionary:
	var syva: float = args.get("syvyys", 0.27)
	var haara: float = args.get("haara", 0.07)
	# Askeleet: paino vasemmalle ja oikea ulos, sitten paino oikealle ja vasen ulos; lopussa takaisin.
	var paino := 0.0
	var jr := Vector3.ZERO
	var jl := Vector3.ZERO
	var nr := 0.0
	var nl := 0.0
	if b < 1.0:
		paino = -sin(clampf(b / 0.5, 0.0, 1.0) * PI * 0.5) if b < 0.5 else lerpf(-1.0, 1.0, _e((b - 0.5) / 0.4))
		var ar := _askel(b, 0.15, 0.35, Vector3.ZERO, Vector3(haara, 0, 0))
		var al := _askel(b, 0.6, 0.35, Vector3.ZERO, Vector3(-haara, 0, 0))
		jr = ar[0]
		nr = ar[1]
		jl = al[0]
		nl = al[1]
		paino *= 0.6
	elif b > 7.0:
		var u := b - 7.0
		paino = lerpf(0.0, -1.0, _e(u / 0.15)) if u < 0.5 else lerpf(-1.0, 0.0, _e((u - 0.5) / 0.5))
		paino = paino if u < 0.45 else lerpf(-1.0, 1.0, _e((u - 0.45) / 0.15)) * (1.0 - _e((u - 0.75) / 0.25))
		var ar := _askel(b, 7.1, 0.35, Vector3(haara, 0, 0), Vector3.ZERO)
		var al := _askel(b, 7.55, 0.35, Vector3(-haara, 0, 0), Vector3.ZERO)
		jr = ar[0]
		nr = ar[1]
		jl = al[0]
		nl = al[1]
		paino *= 0.6
	else:
		jr = Vector3(haara, 0, 0)
		jl = Vector3(-haara, 0, 0)
	var alas := _e((b - 1.0) / 3.0) * (1.0 - _e((b - 4.2) / 1.8))  # 1..4 alas, 4,2..6 nousu
	var takaa := _e((b - 4.0) / 1.2) * (1.0 - _e((b - 6.0) / 1.3))  # pakarat edellä: lantio taakse ja ylös
	var rulla := _e((b - 6.0) / 1.4)  # selkä rullaa ylös
	var keinu := sin(TAU * (b - 1.0) / 2.0) * 0.045 * alas * (1.0 - takaa)
	var y := -syva * alas - 0.12 * takaa * (1.0 - rulla)
	var etu := 0.1 * alas * (1.0 - takaa) + 0.55 * takaa * (1.0 - rulla)
	# Pää: alhaalla katse ylös yleisöön, nousussa alas, rullauksen lopussa heitto taakse ja takaisin.
	var paa_x := -0.12 * alas * (1.0 - takaa) + 0.25 * takaa * (1.0 - rulla)
	var heitto := _e((b - 7.0) / 0.35) * (1.0 - _e((b - 7.4) / 0.5))
	paa_x += 0.35 * _e((b - 6.0) / 0.6) * (1.0 - _e((b - 6.9) / 0.25)) - 0.3 * heitto
	return {
		"lantio": Vector3(keinu + 0.05 * paino, y, 0.07 * takaa * (1.0 - rulla)),
		"lantio_k": Vector3(0.05 + 0.45 * takaa * (1.0 - rulla * 0.8), -0.08 * keinu / 0.045, 0.06 * keinu / 0.045),
		"ylakeho": Vector3(etu - 0.12 * heitto, -0.03 * keinu / 0.045, 0.0),
		"paa": Vector3(paa_x, 0.0, 0.0),
		"jl": jl + Vector3(0, nl, 0), "jr": jr + Vector3(0, nr, 0),
		"jl_kanta": 0.55 * alas + 0.2 * takaa, "jr_kanta": 0.55 * alas + 0.2 * takaa,
		"jl_kierto": 0.12 + 0.35 * alas, "jr_kierto": 0.12 + 0.35 * alas,
		"pl": Vector3(-0.18 - 0.6 * alas, 0.0, 1.0), "pr": Vector3(0.18 + 0.6 * alas, 0.0, 1.0),
	}


## Kääntö päkiöillä (iskut 0..2): koko vartalo kiertyy args.mista -> args.mihin (rad), kantapäät nousevat ja lantio
## keinahtaa. Muut iskut: seisonta loppuasennossa.
static func kaanto(_k: Keho, b: float, args: Dictionary) -> Dictionary:
	var mista: float = args.get("mista", 0.0)
	var mihin: float = args.get("mihin", PI)
	var kesto: float = args.get("kesto", 2.0)
	var u := _e(b / kesto)
	var kesken := sin(clampf(b / kesto, 0.0, 1.0) * PI)
	var a := seisonta(_k, b, {"voima": 0.4})
	a["kaanto"] = lerpf(mista, mihin, u)
	a["jl_kanta"] = 0.35 * kesken
	a["jr_kanta"] = 0.35 * kesken
	a["lantio"] = Vector3(0.03 * sin(PI * b / kesto * 2.0), -0.015 + 0.035 * kesken, 0.0)
	a["lantio_k"] = Vector3(0.05, 0.0, -0.12 * kesken * signf(mihin - mista))  # lantio johtaa kääntöä
	a["paa"] = Vector3(0.0, 0.0, 0.25 * kesken * signf(mihin - mista))  # pää kääntyy ensin (spottaus)
	return a


## Hiusheitto (2 iskua): eteentaivutus leuka rintaan, sitten nopea nousu ja kaari taakse, pää heittää hiukset.
static func hiusheitto(_k: Keho, b: float, args: Dictionary) -> Dictionary:
	var v: float = args.get("voima", 1.0)
	var alas := _e(b / 0.55) * (1.0 - _e((b - 0.55) / 0.3))
	var kaari := _e((b - 0.6) / 0.3) * (1.0 - _e((b - 1.0) / 0.9))
	return {
		"lantio": Vector3(0.0, -0.06 * alas - 0.02 * kaari, 0.05 * alas - 0.02 * kaari),
		"lantio_k": Vector3(0.25 * alas - 0.08 * kaari, 0.0, 0.0),
		"ylakeho": Vector3((0.6 * alas - 0.22 * kaari) * v, 0.0, 0.0),
		"paa": Vector3((0.95 * alas - 0.4 * kaari) * v, 0.0, 0.0),
		"jl_kanta": 0.15 * kaari, "jr_kanta": 0.15 * kaari,
	}


## Esittely (4 iskua): askel oikealla eteen yleisöä kohti, paino eteen ja vartalo nojaa, kaksi keinahdusta, askel takaisin.
static func esittely(_k: Keho, b: float, args: Dictionary) -> Dictionary:
	var pit: float = args.get("askel", 0.2)
	var pohja := Vector3(0.03, 0, pit)
	var ar := _askel(b, 0.25, 0.5, Vector3.ZERO, pohja) if b < 2.0 else _askel(b, 3.2, 0.5, pohja, Vector3.ZERO)
	var eteen := _e((b - 0.3) / 0.7) * (1.0 - _e((b - 3.0) / 0.5))
	var ennen := (1.0 - _e(b / 0.25)) * 0.0 + _e(b / 0.25) * (1.0 - _e((b - 0.75) / 0.2))
	var paluu := _e((b - 3.0) / 0.2) * (1.0 - _e((b - 3.7) / 0.3))
	var keinu := sin(TAU * (b - 1.0) / 2.0) * eteen
	return {
		"lantio": Vector3(-0.05 * (ennen + paluu) + 0.04 * eteen + 0.03 * keinu, -0.03 - 0.03 * eteen, 0.11 * eteen),
		"lantio_k": Vector3(0.08 * eteen, -0.06 * keinu, -0.1 * eteen),
		"ylakeho": Vector3(0.22 * eteen, 0.02 * keinu, 0.12 * eteen),
		"paa": Vector3(-0.08 * eteen, -0.05 * keinu, 0.0),
		"jr": (ar[0] as Vector3) + Vector3(0, ar[1], 0), "jl_kanta": 0.35 * eteen, "jr_kanta": 0.05,
		"pl": Vector3(-0.1, 0.0, 1.0), "pr": Vector3(0.1, 0.0, 1.0),
	}


# --- Kädet -----------------------------------------------------------------------------------------

## Kämmen lanteella (suoliluun harjan kohdalla, läpimenomallin pinnalla): [ranteen kohde, sormien suunta kanavaan,
## kämmenen suunta kanavaan]. Sormet kyynärvarren jatkeena (ranne suorana), pehmeästi kohti annettua suuntaa (R, U, F
## rintakehän kehyksessä). Kämmenen suunta on pinnan normaali käännettynä, sama jolla paikka haettiin: kämmen lepää
## pinnan tasossa. (Käsin kirjoitettu suunta kanavan kehyksessä, F = eteen = -Z, oli väärin päin, ja sormenpäät
## painuivat reiteen 6 cm, 2026-12-24.)
static func _lanteella(k: Keho, lr: String, sormet: Vector3) -> Array:
	var sx := -1.0 if lr == "_l" else 1.0
	var n := Vector3(sx, 0.0, -0.25).normalized()
	var f := (k.rinta() * Keho._rfu(sormet)).normalized().lerp(k.kyynarvarsi(lr), 0.6).normalized()
	return [k.kammen_pinnalle(lr, k.luu("thigh" + lr) + Vector3(0, 0.07, 0), n, f), k.kanavaan(f), k.kanavaan(-n)]


## Kämmen reiden etupinnalla kohdassa u (0 lonkka, 1 polvi); ulos 0..1 kääntää kämmentä reiden ulkosivulle.
## [ranteen kohde, sormien suunta kanavaan, kämmenen suunta kanavaan] kuten _lanteella.
static func _reidella(k: Keho, lr: String, u: float, ulos: float, sormet: Vector3) -> Array:
	var sx := -1.0 if lr == "_l" else 1.0
	var a := k.luu("thigh" + lr)
	var b := k.luu("calf" + lr)
	var akseli := (b - a).normalized()
	var etu := (Keho.F - akseli * Keho.F.dot(akseli)).normalized()
	var n := (etu + Keho.R * sx * ulos).normalized()
	var f := (k.rinta() * Keho._rfu(sormet)).normalized().lerp(k.kyynarvarsi(lr), 0.6).normalized()
	return [k.kammen_pinnalle(lr, a.lerp(b, u), n, f), k.kanavaan(f), k.kanavaan(-n)]


## Käärme harteilla, asento A: kyynärpäät koukussa alhaalla, kyynärvarret eteen ja ulos, kämmenet ylös (käärmeen päät
## lepäävät kyynärvarsilla kuin stoola), oikea käsi korkeammalla: käärmeen pää nousee sen yltä yleisöön. Hidas aalto:
## kyynärpää johtaa, ranne seuraa (käärmekädet). args.peili: oikea käsi vasemman peilikuvana (tupsuliike).
static func kaarme_a(_k: Keho, b: float, args: Dictionary) -> Dictionary:
	var av: float = args.get("aalto", 1.0)
	var a := sin(TAU * b / 8.0) * av
	var lead := sin(TAU * b / 8.0 + 0.9) * av
	var kl := Vector3(-0.3 - 0.02 * a, -0.27 + 0.05 * a, 0.3)
	var kr := Vector3(0.27 + 0.02 * a, -0.17 - 0.05 * a, 0.36)
	if args.get("peili", false):
		kr = Vector3(-kl.x, kl.y, kl.z)
	return {
		"kl": kl, "kr": kr,
		"kl_kyyn": Vector3(-0.55, -0.8 + 0.25 * lead, -0.35), "kr_kyyn": Vector3(0.55, -0.8 - 0.25 * lead, -0.3),
		"kl_ow": 0.9, "kr_ow": 0.9, "kl_sormet": Vector3(-0.45, 0.1 - 0.2 * lead, 1.0),
		"kr_sormet": Vector3(0.35, 0.25 + 0.2 * lead, 1.0), "kl_kammen": Vector3(0.25, 1.0, 0.0), "kr_kammen": Vector3(-0.25, 1.0, 0.0),
		"kl_auki": 0.7, "kr_auki": 0.7, "olka_l": Vector2(0.03 * a, 0.03), "olka_r": Vector2(-0.03 * a, 0.03), "_kaarme_b": 0.0,
	}


## Käärme harteilla, asento B: vasen käsi pään yllä, oikea leuan alla sivussa, käärmeen pää katsoo tanssijaa kasvoista.
static func kaarme_b(k: Keho, b: float, args: Dictionary) -> Dictionary:
	var a := sin(TAU * b / 8.0) * float(args.get("aalto", 1.0))
	var pl := k.paasta("_l")
	var pr := k.paasta("_r")
	return {
		"kl": pl + Vector3(-0.1 - 0.02 * a, 0.3 + 0.02 * a, 0.06), "kr": pr + Vector3(0.16, -0.22, 0.34),
		"kl_kyyn": Vector3(-1.0, 0.15, 0.25), "kr_kyyn": Vector3(0.8, -0.55, -0.1),
		"kl_ow": 0.85, "kr_ow": 0.85, "kl_sormet": Vector3(0.4, 0.8, 0.2), "kr_sormet": Vector3(-0.2, 0.6, 0.6),
		"kl_kammen": Vector3(0.2, -0.6, 0.6), "kr_kammen": Vector3(-0.6, 0.0, -0.6),
		"kl_auki": 0.7, "kr_auki": 0.6, "olka_l": Vector2(0.08, 0.0), "olka_r": Vector2(0.0, 0.05), "_kaarme_b": 1.0,
	}


## Käärme ylhäällä: molemmat kädet pään yllä V:nä (käärme kyynärvarsilla pään yllä), kyynärpäät ulos.
static func kaarme_ylos(k: Keho, b: float, args: Dictionary) -> Dictionary:
	var a := sin(TAU * b / 4.0) * float(args.get("aalto", 1.0))
	var pl := k.paasta("_l")
	var pr := k.paasta("_r")
	return {
		"kl": pl + Vector3(-0.2 + 0.03 * a, 0.36 + 0.03 * a, 0.1), "kr": pr + Vector3(0.2 + 0.03 * a, 0.36 - 0.03 * a, 0.1),
		"kl_kyyn": Vector3(-1.0, 0.2, 0.3), "kr_kyyn": Vector3(1.0, 0.2, 0.3),
		"kl_ow": 0.85, "kr_ow": 0.85, "kl_sormet": Vector3(0.3, 0.9, 0.2), "kr_sormet": Vector3(-0.3, 0.9, 0.2),
		"kl_kammen": Vector3(0.6, 0.0, 0.5), "kr_kammen": Vector3(-0.6, 0.0, 0.5),
		"kl_auki": 0.75, "kr_auki": 0.75, "olka_l": Vector2(0.12, 0.0), "olka_r": Vector2(0.12, 0.0), "_kaarme_b": 0.35,
	}


## Käärmeen esittely: oikea käsi ojentuu yleisöön (käärmeen pää kämmenellä), vasen lanteella.
static func kaarme_esittely(k: Keho, _b: float, _args: Dictionary) -> Dictionary:
	var lantio_l := _lanteella(k, "_l", Vector3(0.3, -0.6, 0.6))
	return {
		"kr": Vector3(0.22, 0.02, 0.48), "kr_kyyn": Vector3(0.7, -0.7, 0.0), "kr_ow": 0.9,
		"kr_sormet": Vector3(0.2, 0.1, 1.0), "kr_kammen": Vector3(0.0, 1.0, 0.0), "kr_auki": 0.7,
		"kl": Vector3(-0.3, -0.42, 0.05), "kl_abs": 1.0, "kl_p": lantio_l[0], "kl_kyyn": Vector3(-1.0, 0.0, -0.4),
		"kl_ow": 1.0, "kl_sormet": lantio_l[1], "kl_kammen": lantio_l[2], "kl_auki": 0.85,
		"_kaarme_b": 0.0,
	}


## Kädet hiuksissa: ranteet pään sivuilla ohimoiden yläpuolella, kämmenet päätä kohti ja sormet ylös hiuksiin,
## kyynärpäät ulkona ja ylhäällä (ilman käärmettä). Kädet liukuvat vuorotellen hiuksia pitkin ylös ja alas (4 iskua).
## Kumpikin ranne omalla puolellaan pään keskeltä (KASI_PAASTA sivulle): kohde pään keskellä veisi kädet päähän ja
## toisiinsa (läpimenokorjaus heitteli niitä, 2026-12-24).
const KASI_PAASTA := Vector3(0.15, 0.09, -0.01)  # ranne pään luusta (sivulle, ylös, eteen) m


static func hiuksissa(k: Keho, b: float, _args: Dictionary) -> Dictionary:
	var a := sin(TAU * b / 4.0)
	var out := {}
	for lr: String in ["_l", "_r"]:
		var sx := -1.0 if lr == "_l" else 1.0
		var kk := "kl" if lr == "_l" else "kr"
		out[kk] = k.paasta(lr) + Vector3(KASI_PAASTA.x * sx, KASI_PAASTA.y + 0.03 * a * sx, KASI_PAASTA.z)
		out[kk + "_kyyn"] = Vector3(sx, 0.35, 0.35)
		out[kk + "_ow"] = 0.6
		out[kk + "_sormet"] = Vector3(-0.35 * sx, 1.0, -0.25)
		out[kk + "_kammen"] = Vector3(-sx, 0.0, 0.0)
		out[kk + "_auki"] = 0.8
		out["olka" + lr] = Vector2(0.12, 0.0)
	return out


## Kädet liukuvat vartaloa pitkin: args.mista..args.mihin (0 = pään sivu kuten hiuksissa, 1 = rintakehän etusivu,
## 2 = vyötärö, 3 = lantio, 4 = reiden puoliväli) iskuilla 0..args.kesto. Kämmenet vartaloa vasten.
static func vartalolla(k: Keho, b: float, args: Dictionary) -> Dictionary:
	var u: float = lerpf(float(args.get("mista", 0.0)), float(args.get("mihin", 3.0)), _e(b / float(args.get("kesto", 4.0))))
	var out := {}
	for lr: String in ["_l", "_r"]:
		var sx := -1.0 if lr == "_l" else 1.0
		var S := Vector3(sx, 0, 0)
		# Sormet ylös pään ja rinnan sivulla, alas vyötäröltä alkaen (pehmeästi).
		var alas := _e((u - 0.6) / 0.8)
		# Sormet kyynärvarren jatkeena (60 %, kuten _reidella): rinnalta vyötärölle kyynärvarsi nousee kyynärpäästä, ja
		# alas osoittavat sormet taivuttivat rannetta yli rajan (kiertokulma vaihtoi merkkiä joka ruutu, 2026-12-24).
		var sc := (k.rinta() * Keho._rfu(Vector3(-0.2 * sx, lerpf(0.4, -1.0, alas), 0.3))).normalized().lerp(k.kyynarvarsi(lr), 0.6).normalized()
		var sormet := k.kanavaan(sc)
		var n_sivu := (S + Vector3(0, 0, -0.35)).normalized()
		# Rintakehän etusivu: haku rintakehän keskeltä (spine_03 on rintakehän takaosassa, ja sieltä haettu piste jäi
		# olkapään taakse kainaloon) eteen ja ulos, kehyksenä rintakehä.
		var n_etu := k.rinta() * Keho._rfu(Vector3(0.55 * sx, 0.0, 0.83).normalized())
		var rinta_keski := k.luu("spine_03") + k.rinta() * Keho._rfu(Vector3(0.0, 0.0, 0.08))
		var hk := KASI_PAASTA * Vector3(sx, 1, 1)
		var re := _reidella(k, lr, 0.5, 0.5, sormet)
		var pts: Array = [
			# Pään sivu kuten hiuksissa (sama ranteen kohde: liike jatkuu siitä ilman hyppyä).
			k.luu("upperarm" + lr) + k.rinta() * Keho._rfu(k.paasta(lr) + hk),
			# Rintakehän etusivu: kämmen kulkee rinnan vierestä eikä kainalosta (ranne kainalon takana kääntäisi
			# kyynärpään ja käsi hyppäisi, 2026-12-24).
			k.kammen_pinnalle(lr, rinta_keski, n_etu, sc),
			k.kammen_pinnalle(lr, k.luu("spine_01"), n_sivu, sc),
			k.kammen_pinnalle(lr, k.luu("thigh" + lr) + Vector3(0, 0.06, 0), n_sivu, sc),
			re[0]]
		# Kämmen kohti kunkin pisteen pintaa: sama normaali, jolla paikka haettiin (kuten _lanteella), pään sivulla
		# kuten hiuksissa.
		var kammenet: Array = [Vector3(-sx, 0, 0), k.kanavaan(-n_etu), k.kanavaan(-n_sivu), k.kanavaan(-n_sivu), re[2]]
		var i := clampi(floori(u), 0, pts.size() - 2)
		var p: Vector3 = (pts[i] as Vector3).lerp(pts[i + 1], _e(u - i))
		var kammen: Vector3 = (kammenet[i] as Vector3).lerp(kammenet[i + 1], _e(u - i))
		var kk := "kl" if lr == "_l" else "kr"
		# Suhteellinen kohde samaan paikkaan kuin kiintopiste: hiuksista tullessa (kiintopisteen paino nousee) käsi ei
		# kaarra sivulle suhteellisen kohteen mukana (2026-12-24: kädet lähtivät hiuksista ulos).
		out[kk] = k.kanavaan(p - k.luu("upperarm" + lr))
		out[kk + "_abs"] = 1.0
		out[kk + "_p"] = p
		# Kyynärpäät laskeutuvat käsien mukana: hiuksista lähtiessä ylhäällä ja edessä kuten hiuksissa, kasvojen ja
		# kaulan kohdalla edessä ja alhaalla (kyynärvarret pystyssä), rinnalla ulkona ja alhaalla. Ulos osoittava
		# kyynärpää kaulan kohdalla antoi vaakasuorat olka- ja kyynärvarret, jäykän T-asennon (2026-12-24).
		var ka := _e(u * 1.6)
		var keski := sin(PI * clampf(u, 0.0, 1.0))
		out[kk + "_kyyn"] = Vector3(sx * (1.0 - 0.6 * keski), lerpf(0.35, -0.8, ka), lerpf(0.35, -0.3, _e(u)) + 0.6 * keski)
		out[kk + "_ow"] = 0.9 - 0.45 * keski  # kasvojen ja kaulan kohdalla käsi seuraa kyynärvartta (ranne ei väänny)
		out[kk + "_sormet"] = sormet
		out[kk + "_kammen"] = kammen
		out[kk + "_auki"] = 0.85
	return out


## Kädet reisillä: kämmenet reisien etupinnalla kohdassa args.u (0 lonkka, 1 polvi), sormet alas ja sisään.
static func reisilla(k: Keho, b: float, args: Dictionary) -> Dictionary:
	var u0: float = args.get("u", 0.55)
	var u1: float = args.get("u2", u0)
	var u: float = lerpf(u0, u1, _e(b / float(args.get("kesto", 2.0))))
	var out := {}
	for lr: String in ["_l", "_r"]:
		var sx := -1.0 if lr == "_l" else 1.0
		var kk := "kl" if lr == "_l" else "kr"
		out[kk] = Vector3(0.15 * sx, -0.45, 0.2)
		out[kk + "_abs"] = 1.0
		# Kämmen reiden etu- ja ulkosivun välissä (ulos 0,5): käsivarsi riippuu vartalon ulkopuolella, eikä eteen
		# nojaava rintakehä osu kyynärvarteen kehoaallossa (0,3:lla oikea kyynärvarsi 14 mm rintakehässä, 2026-12-24).
		var re := _reidella(k, lr, u, 0.5, Vector3(-0.35 * sx, -1.0, 0.2))
		out[kk + "_p"] = re[0]
		# Kyynärpäät ulos (ei taakse): kehoaallossa rintakehä painuu eteen kyynärvarren päälle (2026-12-24: oikea
		# kyynärvarsi 13 mm rintakehässä, läpimenokorjaus nykäisi kättä).
		out[kk + "_kyyn"] = Vector3(sx, 0.05, -0.15)
		out[kk + "_ow"] = 1.0
		out[kk + "_sormet"] = re[1]
		out[kk + "_kammen"] = re[2]
		out[kk + "_auki"] = 0.85
	return out


## Kädet lanteilla: kämmenet lonkkien päällä, sormet eteen ja alas, kyynärpäät sivuilla.
static func lanteilla(k: Keho, _b: float, _args: Dictionary) -> Dictionary:
	var out := {}
	for lr: String in ["_l", "_r"]:
		var sx := -1.0 if lr == "_l" else 1.0
		var kk := "kl" if lr == "_l" else "kr"
		out[kk] = Vector3(0.2 * sx, -0.42, 0.05)
		out[kk + "_abs"] = 1.0
		var la := _lanteella(k, lr, Vector3(-0.3 * sx, -0.6, 0.6))
		out[kk + "_p"] = la[0]
		out[kk + "_kyyn"] = Vector3(sx, 0.0, -0.4)
		out[kk + "_ow"] = 1.0
		out[kk + "_sormet"] = la[1]
		out[kk + "_kammen"] = la[2]
		out[kk + "_auki"] = 0.85
	return out
