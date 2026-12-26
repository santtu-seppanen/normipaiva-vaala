extends RefCounted
## RAY:n markan pajatso (scripts/pajatso_game.gd ja kaikki baarit): palisanterilaminaattikaappi mustalla rautajalustalla, lasin
## takana punakeltamusta lauta. Esikuvat: Satakunnan Museon pajatso vuodelta 1982 (kaappi, jalusta, kilpi, kouru ja kolikkopylväät,
## mitat 75,5 x 34 x 169 cm) ja Helsingin kaupunginmuseon markan pajatso (laudan värit, raot ja luvut), ks. docs/tekijanoikeudet.md.
## Vaihtokoneen levy oikeassa kehyksessä on Lappeenrannan museoiden koneesta (75,1 x 95,7 x 18,3 cm).
## Laudan mitat ovat pikseleinä (BW x BH) ja sama taulukko ohjaa kolikon rataa ja piirtoa: PX = metriä pikselillä.
## Origo on lattiassa seinän vieressä: selkä z = 0, etupuoli +Z, +X on pelaajan oikea.
## Käyttö: var k := Kone.rakenna(parent); k.solmu, liikkuvat osat k.iskuri, k.vipu, k.nuppi, k.jouset, k.pylvaat (Kone.pylvaat()).

const B := preload("res://scripts/build.gd")
const S := preload("res://scripts/sisustus.gd")
const K := preload("res://scripts/kalusteet.gd")
const Kamat := preload("res://scripts/keikkakamat.gd")
const Kivi := preload("res://scripts/kiuaskivi.gd")
const Kyltit := preload("res://scripts/kyltit.gd")
const Lukko := preload("res://scripts/lukko.gd")
const Moottori := preload("res://scripts/horizon_moottori.gd")
const Muoto := preload("res://scripts/muoto.gd")

const PX := 0.00096
const BW := 600.0  # lasin takainen lauta (px)
const BH := 730.0

# --- Lauta (px) -------------------------------------------------------------------------------------------------------
const BAND_Y := 145.0  # rakojen yläreuna
const RAKO_ALA := 196.0  # raon pohja (numeron alareuna)
const RAKO_LEV := 15.5  # raon puolileveys seinän keskelle
const SLOTS := [40.0, 105.0, 170.0, 235.0, 300.0, 365.0, 430.0, 495.0, 560.0]
const PRIZES := [0, 2, 3, 3, 12, 3, 3, 2, 0]  # voitto markkoina: 0 = R (panos takaisin)
const PIN_DX := 14.0  # jousitappiparin puoliväli
const PIN_Y := 12.0  # tapit raon yläpuolella
const PIN_R := 3.0
const GUIDES := [Vector2(202, 91), Vector2(398, 91), Vector2(137, 109), Vector2(463, 109)]  # kiinteät ohjaustapit
const LAUNCH := Vector2(589, 119)  # lyöntipaikka oikeassa reunassa
const KANAVA := [Vector2(548, 0), Vector2(548, 45), Vector2(600, 84)]  # syöttökanavan musta seinämä
const LAPPA := Vector2(572, 63)  # läpän sarana: siitä KANAVAn päähän
const OHJAIMET := [[Vector2(0, 262), Vector2(75, 273)], [Vector2(98, 213), Vector2(215, 246)]]  # vasemmat, oikeat peilataan
const KEPPI := [Vector2(300, 250), Vector2(300, 318)]  # keskikeppi
const SARAKKEITA := 18  # kolikkopylväitä: kaksi porttia kohden
const SARAKE0 := 83.25  # ensimmäisen pylvään keskikohta
const SARAKE_DX := 25.5
const SARAKE_MAX := 11  # kolikoita pylväässä
const POHJA_Y := 690.0  # pylväiden pohja
const PINO := 23.0  # kolikon korkeus pylväässä
const PYLVAS_Y := 430.0  # tästä alas kolikko kulkee pylväässä

# --- Kaappi (m) -------------------------------------------------------------------------------------------------------
const LEV := 0.735
const ALA := 0.70
const YLA := 1.69
const ZT := 0.03
const ZE := 0.21
const IKK := 0.288  # ikkunan puolileveys
const IY0 := 0.845
const IY1 := 1.546
const ZL := 0.174  # laudan pinta
const ZK := 0.1825  # kolikon keskitaso
const ZG := 0.203  # lasi
const KOLIKKO_R := 0.011  # 1 mk (24 mm), hieman pienempi, jotta mahtuu 25 mm:n pylvääseen
const KOLIKKO_T := 0.0019

const RAKO_YLA := Vector3(0.2775, YLA + 0.026, ZK)  # kolikkoaukko kaapin päällä
const ISKURI := Vector3(LEV / 2.0, IY1 - 119.0 * PX, 0.13)  # laukaisimen kanta kyljessä
const RENGAS := 0.027  # renkaan keskipiste kyljestä ulos
const RENGAS_R := 0.0115
const VIPU := Vector3(LEV / 2.0, 0.905, 0.13)
const VIPU_PIT := 0.075
const VAIHTO := Vector3(0.3285, 1.12, ZE)  # vaihtokoneen levyn keskikohta
const NUPPI := Vector3(0.3285, 1.108, ZE + 0.012)
const VAIHTORAKO := Vector3(0.3285, 1.161, ZE + 0.006)
const KUPPI := Vector3(0.3285, 1.035, ZE + 0.02)
const KOURU := Rect2(-0.164, 0.142, 0.328, 0.056)  # voittokourun pohja (x, z)
const KOURU_Y := 0.738

const PUNA := Color(0.72, 0.075, 0.05)
const RUSKEA := Color(0.52, 0.3, 0.13)  # vuoden 1982 koneen lauta
const KELTA := Color(0.93, 0.6, 0.07)

const PALISANTERI := """
shader_type spatial;
render_mode diffuse_burley;
uniform int akseli = 1;
varying vec3 lp;
#NOISE
void vertex() { lp = VERTEX; }
void fragment() {
	float a = akseli == 1 ? lp.y : lp.x;
	float d = akseli == 1 ? lp.x + lp.z * 0.9 : lp.y + lp.z * 0.9;
	float m = d * 26.0 + 0.9 * vn(vec2(a * 2.6, d * 9.0)) + 0.25 * vn(vec2(a * 9.0, d * 30.0));
	float leve = vn(vec2(m * 1.1, a * 0.7));
	float juova = smoothstep(0.38, 0.8, vn(vec2(m * 5.5 + 3.0, a * 1.3)));
	float hieno = vn(vec2(d * 900.0, a * 18.0));
	float huokonen = smoothstep(0.72, 0.95, vn(vec2(d * 620.0, a * 45.0)));
	vec3 c = mix(vec3(0.082, 0.021, 0.009), vec3(0.205, 0.062, 0.026), leve);
	c = mix(c, vec3(0.014, 0.005, 0.003), juova * 0.85);
	c *= 0.86 + 0.24 * hieno;
	c *= 1.0 - 0.35 * huokonen;
	ALBEDO = c;
	ROUGHNESS = 0.34 + 0.1 * hieno;
	SPECULAR = 0.45;
}
"""

const LAUTA := """
shader_type spatial;
render_mode diffuse_burley;
uniform vec4 yla : source_color;
uniform vec4 kelta : source_color;
varying vec3 lp;
#NOISE
void vertex() { lp = VERTEX; }
void fragment() {
	vec2 q = vec2(lp.x / #PX + 300.0, (#IY1 - lp.y) / #PX);
	float e = abs(q.x - 300.0) / 300.0;
	float r1 = mix(267.0, 208.0, e);
	float r2 = mix(318.0, 380.0, e);
	float w = max(fwidth(q.y), 0.6);
	float kulu = vn(q * 0.045) * 0.6 + vn(q * 0.16 + 4.0) * 0.4;
	vec3 c = yla.rgb * (0.9 + 0.16 * kulu);
	c *= 1.0 - 0.14 * smoothstep(80.0, 135.0, q.y) * smoothstep(0.45, 0.8, vn(q * vec2(0.09, 0.05) + 9.0));
	c = mix(c, kelta.rgb * (0.9 + 0.14 * kulu), smoothstep(r1 - w, r1 + w, q.y));
	float viiru = vn(vec2(q.x * 0.55, 3.0)) * 0.55 + vn(vec2(q.x * 1.9, 8.0)) * 0.45;
	vec3 musta = mix(vec3(0.012, 0.014, 0.018), vec3(0.11, 0.12, 0.14), pow(viiru, 2.6));
	float alalevy = smoothstep(610.0, 612.0, q.y + 38.0 * abs(sin(e * 3.14159)));
	musta = mix(musta, vec3(0.055, 0.06, 0.068) * (0.85 + 0.3 * viiru), alalevy);
	c = mix(c, musta, smoothstep(r2 - w, r2 + w, q.y));
	ALBEDO = c;
	ROUGHNESS = mix(0.5, 0.36, step(r2, q.y));
	SPECULAR = 0.35;
}
"""

const SUOMEKSI := "Alle 15-vuotias saa käyttää raha-automaattia vain samaan\nperheeseen kuuluvan täysi-ikäisen läsnä ollessa. Tuotto käytetään\nkansanterveyden, lastensuojelun, vanhusten, invalidien ja\nnuorisokasvatustyön hyväksi."
const RUOTSIKSI := "Person under 15 år får använda penningautomat endast i\nsällskap med myndig person ur samma familj. Avkastningen\nanvänds till förmån för folkhälsan, barnskyddet, åldringar,\ninvalider och ungdomsarbetet."

static var _jako := {}


## Laudan piste (px) metreiksi koneen kehyksessä.
static func p(q: Vector2, z := ZK) -> Vector3:
	return Vector3((q.x - BW / 2.0) * PX, IY1 - q.y * PX, z)


## Pylvään c kolikon k (alin = 0) keskikohta pikseleinä.
static func pinossa(c: int, k: float) -> Vector2:
	return Vector2(SARAKE0 + SARAKE_DX * c, POHJA_Y - PINO * (k + 0.5))


## Varanto v kolikkoa pylväisiin epätasaisesti kuten pelatussa koneessa.
static func jaa(v: int) -> Array:
	v = clampi(v, 0, SARAKKEITA * SARAKE_MAX)
	var ero := [1, -1, 2, 0, -2, 1, 0, 2, -1, -2, 1, 0, -1, 2, -2, 1, -1, 0]
	var pohja := v / SARAKKEITA
	var out := []
	for i in SARAKKEITA:
		out.append(pohja + (1 if i * 7 % SARAKKEITA < v % SARAKKEITA else 0) + (ero[i] if pohja >= 2 and pohja <= SARAKE_MAX - 3 else 0))
	return out


## Kolikon törmäysjanat pikseleinä: [a, b, säde, kimmo, liuku]. Sama lista piirretään (ohjaimet, väliseinät) ja lasketaan.
static func janat() -> Array:
	if Lukko.on(_jako, "janat"):
		return Lukko.hae(_jako, "janat")
	var out := []
	for i in SLOTS.size():
		var g := 1.2 if PRIZES[i] >= 12 else 3.0  # keskiraon suu on ahtaampi
		for s: float in [-1.0, 1.0]:
			var x: float = SLOTS[i]
			out.append([Vector2(x + s * (11.5 + g), BAND_Y + 4.0), Vector2(x + s * RAKO_LEV, BAND_Y + 6.5), 1.5, 0.3, 0.98])
			out.append([Vector2(x + s * RAKO_LEV, BAND_Y + 6.5), Vector2(x + s * RAKO_LEV, RAKO_ALA), 1.5, 0.3, 0.98])
			out.append([Vector2(x, RAKO_ALA), Vector2(x + s * RAKO_LEV, RAKO_ALA), 1.5, 0.3, 0.98])
	for o: Array in OHJAIMET:
		out.append([o[0], o[1], 3.0, 0.25, 0.995])
		out.append([_peili(o[0]), _peili(o[1]), 3.0, 0.25, 0.995])
	for s in 2:  # laitojen mustien levyjen vino yläreuna
		out.append([Vector2(BW * s, 355), Vector2(absf(BW * s - 70.0), 385), 3.0, 0.2, 0.99])
	out.append([KANAVA[0], KANAVA[1], 3.0, 0.3, 0.98])
	out.append([KANAVA[1], KANAVA[2], 3.0, 0.3, 0.98])
	out.append([KEPPI[0], KEPPI[1], 2.0, 0.4, 0.98])
	for i in range(1, SARAKKEITA):
		var x := SARAKE0 + SARAKE_DX * (i - 0.5)
		out.append([Vector2(x, _raja(x) - 28.0), Vector2(x, _raja(x) + 60.0), 1.3, 0.35, 0.98])
	Lukko.aseta(_jako, "janat", out)
	return out


static func _peili(q: Vector2) -> Vector2:
	return Vector2(BW - q.x, q.y)


## Keltaisen ja mustan raja (px) kohdassa x.
static func _raja(x: float) -> float:
	return lerpf(318.0, 380.0, absf(x - 300.0) / 300.0)


# --- Aineet -----------------------------------------------------------------------------------------------------------

static func _aine(k: String, tee: Callable) -> Material:
	if not Lukko.on(_jako, k):
		Lukko.aseta(_jako, k, tee.call())
	return Lukko.hae(_jako, k)


static func palisanteri(akseli := 1) -> Material:
	return _aine("pal%d" % akseli, func() -> Material:
		var m := ShaderMaterial.new()
		m.shader = Shader.new()
		m.shader.code = PALISANTERI.replace("#NOISE", K.NOISE)
		m.set_shader_parameter("akseli", akseli)
		return m)


static func _lauta(yla: Color) -> Material:
	return _aine("lauta" + yla.to_html(), func() -> Material:
		var m := ShaderMaterial.new()
		m.shader = Shader.new()
		m.shader.code = LAUTA.replace("#NOISE", K.NOISE).replace("#PX", "%.6f" % PX).replace("#IY1", "%.4f" % IY1)
		m.set_shader_parameter("yla", yla)
		m.set_shader_parameter("kelta", KELTA)
		return m)


static func _tavallinen(k: String, c: Color, karheus: float, metalli := 0.0) -> Material:
	return _aine(k, func() -> Material:
		var m := StandardMaterial3D.new()
		m.albedo_color = c
		m.roughness = karheus
		m.metallic = metalli
		return m)


static func musta() -> Material:
	return _tavallinen("musta", Color(0.022, 0.022, 0.025), 0.38)


static func _lasi() -> Material:
	return _aine("lasi", func() -> Material:
		var m := StandardMaterial3D.new()
		m.albedo_color = Color(0.7, 0.8, 0.82, 0.025)
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.roughness = 0.06
		return m)


static func rauta() -> Material:
	return _tavallinen("rauta", Color(0.035, 0.036, 0.04), 0.55, 0.3)


static func teras() -> Material:
	return _tavallinen("teras", Color(0.66, 0.67, 0.68), 0.32, 0.6)


static func messinki() -> Material:
	return _tavallinen("messinki", Color(0.76, 0.6, 0.29), 0.32, 0.6)


static func hopea() -> Material:
	return _tavallinen("hopea", Color(0.74, 0.735, 0.71), 0.34, 0.45)


# --- Kolikko ----------------------------------------------------------------------------------------------------------

## Markan kolikko, akseli +Y: reuna koholla ja ykkönen molemmin puolin (tarkka: myös MARKKA).
static func kolikko(tarkka := false) -> Mesh:
	var k := "kolikko%s" % tarkka
	if Lukko.on(_jako, k):
		return Lukko.hae(_jako, k)
	var o := Node3D.new()
	var r := KOLIKKO_R
	var h := KOLIKKO_T / 2.0
	var u := h * 0.72
	S.osa(o, Kivi.sorvi([Vector2(0.0, -u), Vector2(r * 0.86, -u), Vector2(r * 0.89, -h), Vector2(r * 0.985, -h), Vector2(r, -h * 0.8),
		Vector2(r, h * 0.8), Vector2(r * 0.985, h), Vector2(r * 0.89, h), Vector2(r * 0.86, u), Vector2(0.0, u)], 32 if tarkka else 20), Vector3.ZERO, hopea())
	for s: float in [1.0, -1.0]:
		var kanta := Basis(Vector3.RIGHT, -PI / 2.0 * s)
		for t: Array in ([["1", 0.0105, 0.0016], ["MARKKA", 0.0021, -0.0054]] if tarkka else [["1", 0.0115, 0.0]]):
			var tm := TextMesh.new()
			tm.text = t[0]
			tm.font = Kyltit.fontti("lihava")
			tm.font_size = 32
			tm.pixel_size = t[1] / 32.0 * 1.35
			tm.depth = h * 0.5
			tm.curve_step = 6.0
			var osa := S.osa(o, tm, Vector3(0, s * u, 0) + kanta * Vector3(0, t[2], 0), _tavallinen("kohokuva", Color(0.4, 0.395, 0.38), 0.4, 0.4))
			osa.basis = kanta
	Kamat.tiivista(o)
	var m: Mesh = (o.get_node("Verkko") as MeshInstance3D).mesh
	o.free()
	Lukko.aseta(_jako, k, m)
	return m


## Kolikon kanta laudalla: pinta lasia kohti, kierto a (rad) akselinsa ympäri.
static func pystyssa(a := 0.0) -> Basis:
	return Basis(Vector3.BACK, a) * Basis(Vector3.RIGHT, PI / 2.0)


## Kolikot pylväisiin: maarat = 18 lukua, nosto = pylvään kolikoiden siirtymä ylös (px; maksussa pino valuu alas).
static func pylvaat(mm: MultiMeshInstance3D, maarat: Array, nosto := []) -> void:
	var n := 0
	for c in SARAKKEITA:
		for k: int in maarat[c]:
			var q := pinossa(c, k)
			if not nosto.is_empty():
				q.y -= nosto[c]
			mm.multimesh.set_instance_transform(n, Transform3D(pystyssa(0.5 * sin(c * 7.3 + k * 4.1)), p(q, ZK + 0.0008 * sin(c * 3.1 + k * 9.7))))
			n += 1
	mm.multimesh.visible_instance_count = n


# --- Kokoaminen -------------------------------------------------------------------------------------------------------

## Kone solmuun. opts: lauta (Color, yläosan väri), kolikot (18 lukua). Palauttaa solmun ja liikkuvat osat.
static func rakenna(parent: Node3D, opts := {}) -> Dictionary:
	var yla: Color = opts.get("lauta", PUNA)
	var n := Node3D.new()
	n.name = "Pajatso"
	parent.add_child(n)
	var avain := "runko" + yla.to_html()
	if not Lukko.on(_jako, avain):
		var r := Node3D.new()
		_runko(r)
		_jalusta(r)
		_kentta(r, yla)
		_kouru(r)
		_vaihtokone(r)
		_kylki(r)
		Kamat.tiivista(r)
		Lukko.aseta(_jako, avain, (r.get_node("Verkko") as MeshInstance3D).mesh)
		r.free()
	var runko := MeshInstance3D.new()
	runko.name = "Runko"
	runko.mesh = Lukko.hae(_jako, avain)
	n.add_child(runko)
	_tekstit(n)
	var lasi := S.laatikko(n, Vector3(IKK * 2.0, IY1 - IY0, 0.003), Vector3(0, (IY0 + IY1) / 2.0, ZG), _lasi())
	lasi.name = "Lasi"
	lasi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var d := {"solmu": n, "runko": runko, "lasi": lasi}
	d["iskuri"] = _iskuri(n)
	d["vipu"] = _vipu(n)
	d["lappa"] = _lappa(n)
	d["kieleke"] = _kieleke(n)
	d["nuppi"] = _nuppi(n)
	d["jouset"] = _jouset(n)
	var mm := MultiMeshInstance3D.new()
	mm.name = "Kolikot"
	mm.multimesh = MultiMesh.new()
	mm.multimesh.transform_format = MultiMesh.TRANSFORM_3D
	mm.multimesh.mesh = kolikko()
	mm.multimesh.instance_count = SARAKKEITA * SARAKE_MAX
	mm.visibility_range_end = 12.0
	mm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.add_child(mm)
	d["pylvaat"] = mm
	pylvaat(mm, opts.get("kolikot", jaa(80)))
	n.set_meta("kone", d)
	return d


static func _pyorea(w: float, h: float, r: float, t: float) -> ArrayMesh:
	return Moottori.levy(Muoto.pyorista([Vector2(-w / 2.0, -h / 2.0), Vector2(w / 2.0, -h / 2.0), Vector2(w / 2.0, h / 2.0), Vector2(-w / 2.0, h / 2.0)], r, 5),
		0.0, t, minf(t * 0.35, 0.0015))


## Sorvattu osa: profiili (säde, korkeus) huipulta kantaan, akseli suuntaan d.
static func _sorvaa(n: Node3D, prof: Array, pos: Vector3, d: Vector3, mat: Material, seg := 24) -> MeshInstance3D:
	var q := prof.duplicate()
	q.reverse()
	return Moottori.sorvi(n, q, pos, d, mat, seg)


## Pyöristetty levy pystyyn: etupinta +Z, takapinta pisteessä pos.
static func _levy(n: Node3D, w: float, h: float, r: float, t: float, pos: Vector3, mat: Material) -> MeshInstance3D:
	return S.osa(n, _pyorea(w, h, r, t), pos, mat, Vector3(90, 0, 0))


static func _ruuvi(n: Node3D, pos: Vector3, r := 0.0032, d := Vector3.BACK, mat: Material = null) -> void:
	var a := mat if mat != null else teras()
	_sorvaa(n, [Vector2(0, r * 0.42), Vector2(r * 0.55, r * 0.38), Vector2(r, r * 0.12), Vector2(r, 0.0)], pos, d, a, 14)
	var ura := S.laatikko(n, Vector3(r * 1.5, r * 0.12, r * 0.3), pos + d.normalized() * r * 0.4, musta())
	ura.basis = Moottori._akselille(d) * Basis(Vector3.UP, pos.x * 37.0 + pos.y * 91.0)


static func _runko(n: Node3D) -> void:
	# Kylkipuut koko korkeudella, etukulmat pyöristetty.
	var r := 0.02
	for s: float in [-1.0, 1.0]:
		var pts := PackedVector2Array([Vector2(s * IKK, ZT), Vector2(s * LEV / 2.0, ZT), Vector2(s * LEV / 2.0, ZE - r)])
		for i in range(1, 7):
			var a := PI / 2.0 * i / 6.0
			pts.append(Vector2(s * (LEV / 2.0 - r + r * cos(a)), ZE - r + r * sin(a)))
		pts.append(Vector2(s * IKK, ZE))
		S.osa(n, Moottori.levy(pts, ALA, YLA, 0.0012), Vector3.ZERO, palisanteri(1))
		S.laatikko(n, Vector3(0.0012, YLA - ALA - 0.004, 0.0022), Vector3(s * (LEV / 2.0 + 0.0002), (ALA + YLA) / 2.0, 0.152), musta())  # oven sauma
	var v := palisanteri(0)
	S.laatikko(n, Vector3(IKK * 2.0, YLA - IY1, ZE - ZT - 0.0025), Vector3(0, (YLA + IY1) / 2.0, (ZT + ZE - 0.0025) / 2.0), v)
	# Alakehys kourun aukon ympärillä.
	var ax := 0.176
	for s: float in [-1.0, 1.0]:
		S.laatikko(n, Vector3(IKK - ax, IY0 - ALA, ZE - ZT - 0.0025), Vector3(s * (IKK + ax) / 2.0, (IY0 + ALA) / 2.0, (ZT + ZE - 0.0025) / 2.0), v)
	S.laatikko(n, Vector3(ax * 2.0, IY0 - 0.796, ZE - ZT - 0.0025), Vector3(0, (IY0 + 0.796) / 2.0, (ZT + ZE - 0.0025) / 2.0), v)
	S.laatikko(n, Vector3(ax * 2.0, 0.725 - ALA, ZE - ZT - 0.0025), Vector3(0, (0.725 + ALA) / 2.0, (ZT + ZE - 0.0025) / 2.0), v)
	S.laatikko(n, Vector3(IKK * 2.0, YLA - ALA, 0.02), Vector3(0, (ALA + YLA) / 2.0, ZT + 0.01), musta())
	# Lasin tiiviste: ohut musta lista ikkunan reunassa ja pyöristetyt kulmat.
	var m := musta()
	for s: float in [-1.0, 1.0]:
		S.laatikko(n, Vector3(0.004, IY1 - IY0, 0.008), Vector3(s * (IKK - 0.002), (IY0 + IY1) / 2.0, ZG + 0.0045), m)
		S.laatikko(n, Vector3(IKK * 2.0, 0.004, 0.008), Vector3(0, (IY0 + 0.002) if s < 0.0 else (IY1 - 0.002), ZG + 0.0045), m)
		for t: float in [-1.0, 1.0]:
			var kulma := Vector2(s * (IKK - 0.004), (IY1 - 0.004) if t > 0.0 else (IY0 + 0.004))
			var pts := PackedVector2Array([kulma])
			for i in 7:
				var a := PI / 2.0 * i / 6.0
				pts.append(kulma + Vector2(-s * 0.012 * (1.0 - sin(a)), -t * 0.012 * (1.0 - cos(a))))
			S.osa(n, _pystylevy(pts, 0.0065), Vector3(0, 0, ZG + 0.002), m)
	# RAY:n kilpi.
	_levy(n, 0.575, 0.072, 0.013, 0.0025, Vector3(0, 1.621, ZE - 0.0025), m)
	var valko := _tavallinen("valko", Color(0.9, 0.9, 0.88), 0.5)
	_apila(n, Vector3(-0.257, 1.621, ZE), 0.017, valko)
	_sorvaa(n, [Vector2(0, 0.0004), Vector2(0.0205, 0.0004), Vector2(0.0205, 0.0014), Vector2(0.0225, 0.0014), Vector2(0.0228, 0.0)], Vector3(0.252, 1.621, ZE), Vector3.BACK, hopea(), 36)
	# Kolikkoaukko kaapin päällä: musta kotelo, punainen palautusnappi ja kolikon levyinen rako.
	var o := RAKO_YLA
	S.laatikko(n, Vector3(0.074, 0.006, 0.062), Vector3(o.x - 0.008, YLA + 0.003, 0.165), m)
	for z: float in [ZK - 0.0145, ZK + 0.0145]:
		S.laatikko(n, Vector3(0.04, 0.022, 0.0255), Vector3(o.x, YLA + 0.015, z), m)
	for s: float in [-1.0, 1.0]:
		S.laatikko(n, Vector3(0.0065, 0.022, 0.0035), Vector3(o.x + s * 0.0168, YLA + 0.015, ZK), m)
	S.osa(n, S.pehmuste(Vector3(0.024, 0.02, 0.046), 0.004), Vector3(o.x - 0.0335, YLA + 0.015, 0.166), _tavallinen("nappi", Color(0.78, 0.05, 0.035), 0.3))
	for s: float in [-1.0, 1.0]:  # kiinnitysraudat seinään
		S.laatikko(n, Vector3(0.05, 0.09, 0.03), Vector3(s * 0.25, 1.52, 0.015), rauta())
		S.laatikko(n, Vector3(0.05, 0.09, 0.03), Vector3(s * 0.25, 0.8, 0.015), rauta())


## Litteä kuvio xy-tasossa: ääriviiva (m), paksuus t etupuolelle (+Z).
static func _pystylevy(pts: PackedVector2Array, t: float) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	if Geometry2D.is_polygon_clockwise(pts):
		pts.reverse()
	var tri := Geometry2D.triangulate_polygon(pts)
	for i in range(0, tri.size(), 3):
		var a := pts[tri[i]]
		var b := pts[tri[i + 1]]
		var c := pts[tri[i + 2]]
		if (b - a).cross(c - a) > 0.0:
			var x := b
			b = c
			c = x
		for q: Vector2 in [a, b, c]:
			st.set_normal(Vector3.BACK)
			st.add_vertex(Vector3(q.x, q.y, t))
	for i in pts.size():
		var a := pts[i]
		var b := pts[(i + 1) % pts.size()]
		var u := (b - a).normalized()
		st.set_normal(Vector3(u.y, -u.x, 0))
		for q: Vector3 in [Vector3(a.x, a.y, t), Vector3(b.x, b.y, t), Vector3(a.x, a.y, 0), Vector3(b.x, b.y, t), Vector3(b.x, b.y, 0), Vector3(a.x, a.y, 0)]:
			st.add_vertex(q)
	return st.commit()


## Neliapila: neljä pyöreää lehteä, reikä keskellä ja kaareva varsi.
static func _apila(n: Node3D, pos: Vector3, h: float, mat: Material) -> void:
	var r := h * 0.44
	for q: Vector2 in [Vector2(0, 1), Vector2(0, -1), Vector2(1, 0), Vector2(-1, 0)]:
		S.osa(n, B.cyl(r, r, 0.0004, 24), pos + Vector3(q.x * h * 0.6, q.y * h * 0.6 + h * 0.15, 0.0002), mat, Vector3(90, 0, 0))
	var v := PackedVector2Array([Vector2(-0.25, -0.35), Vector2(-0.62, -0.8), Vector2(-0.8, -1.25), Vector2(-0.6, -1.3), Vector2(-0.42, -0.9), Vector2(-0.12, -0.55)])
	for i in v.size():
		v[i] *= h
	S.osa(n, _pystylevy(v, 0.0004), pos, mat)


static func _jalusta(n: Node3D) -> void:
	var m := rauta()
	S.laatikko(n, Vector3(LEV, 0.026, 0.165), Vector3(0, ALA - 0.013, 0.12), m)
	S.laatikko(n, Vector3(0.63, 0.11, 0.006), Vector3(0, 0.51, 0.148), m)
	S.laatikko(n, Vector3(0.63, 0.114, 0.006), Vector3(0, 0.218, 0.148), m)
	for s: float in [-1.0, 1.0]:
		var x := s * 0.325
		S.laatikko(n, Vector3(0.044, 0.645, 0.034), Vector3(x, 0.3525, 0.13), m)
		for y: float in [0.485, 0.535, 0.19, 0.246]:
			_ruuvi(n, Vector3(s * 0.298, y, 0.151), 0.0045)
		_ruuvi(n, Vector3(x, 0.655, 0.147), 0.006, Vector3.BACK, rauta())
		# Jalka: U-rauta seinästä eteen, vino tuki tolpan juureen ja pultit lattiaan.
		S.laatikko(n, Vector3(0.05, 0.004, 0.34), Vector3(x, 0.002, 0.17), m)
		for t: float in [-1.0, 1.0]:
			S.laatikko(n, Vector3(0.004, 0.03, 0.34), Vector3(x + t * 0.023, 0.017, 0.17), m)
			var w := S.laatikko(n, Vector3(0.004, 0.036, 0.15), Vector3(x + t * 0.023, 0.062, 0.202), m)
			w.rotation.x = deg_to_rad(38)
		for z: float in [0.045, 0.305]:
			_ruuvi(n, Vector3(x, 0.004, z), 0.009, Vector3.UP)


static func _kentta(n: Node3D, yla: Color) -> void:
	var m := musta()
	S.laatikko(n, Vector3(IKK * 2.0, IY1 - IY0, 0.004), Vector3(0, (IY0 + IY1) / 2.0, ZL - 0.002), _lauta(yla))
	S.laatikko(n, Vector3(IKK * 2.0, IY1 - IY0, 0.1), Vector3(0, (IY0 + IY1) / 2.0, ZL - 0.056), m)
	# Raot: pimeä aukko, seinämät, vino läppä ja numerolevy etureunassa.
	for i in SLOTS.size():
		var x: float = SLOTS[i]
		var c := p(Vector2(x, (BAND_Y + RAKO_ALA) / 2.0), ZL)
		var kork := (RAKO_ALA - BAND_Y) * PX
		S.laatikko(n, Vector3(RAKO_LEV * 2.0 * PX, kork, 0.0006), c + Vector3(0, 0, 0.0003), m)
		for s: float in [-1.0, 1.0]:
			S.laatikko(n, Vector3(3.0 * PX, kork - 0.0045, 0.0165), p(Vector2(x + s * RAKO_LEV, (BAND_Y + 5.0 + RAKO_ALA) / 2.0), ZL + 0.00825), m)
			var g := 11.5 + (1.2 if PRIZES[i] >= 12 else 3.0)
			var huuli := S.laatikko(n, Vector3((RAKO_LEV + 1.5 - g) * PX + 0.001, 2.6 * PX, 0.0165), p(Vector2(x + s * (RAKO_LEV + 1.5 + g) / 2.0, BAND_Y + 5.4), ZL + 0.00825), m)
			huuli.rotation.z = -s * 0.55 if PRIZES[i] < 12 else -s * 0.5
			S.laatikko(n, Vector3(0.0028, 0.0125, 0.0012), p(Vector2(x + s * 15.0, 108), ZL + 0.0008), messinki(), Vector3(0, 0, s * 9.0))  # tunnistimen lehtijousi
			S.laatikko(n, Vector3(0.0028, 0.007, 0.0012), p(Vector2(x + s * 11.5, 121), ZL + 0.0008), teras(), Vector3(0, 0, -s * 24.0))
		S.laatikko(n, Vector3(34.0 * PX, 25.0 * PX, 0.002), p(Vector2(x, 183.5), ZL + 0.0156), m)
		S.laatikko(n, Vector3(34.0 * PX, 3.0 * PX, 0.0165), p(Vector2(x, RAKO_ALA), ZL + 0.00825), m)
		S.laatikko(n, Vector3(0.022, 0.017, 0.0006), p(Vector2(x, 163), ZL + 0.0022), K.kromi(), Vector3(-12, 0, 0))
		_ruuvi(n, p(Vector2(x, 100), ZL), 0.0034)
	for g: Vector2 in GUIDES:
		_tappi(n, p(g, ZL), messinki())
	# Ohjaimet, keskikeppi, syöttökanavan seinämä ja laitojen levyt.
	for j: Array in janat().slice(SLOTS.size() * 6):
		_lista(n, j[0], LAPPA if j[1] == KANAVA[2] else j[1], j[2], m)  # kanavan viimeinen pätkä on läppä (_lappa)
	S.osa(n, B.cyl(0.0028, 0.0028, 0.013, 12), p(KEPPI[0], ZL + 0.0065), m, Vector3(90, 0, 0))
	for s: float in [-1.0, 1.0]:
		_lista(n, Vector2(300 + s * 249, 277), Vector2(300 + s * 249, 372), 2.4, m)
		S.laatikko(n, Vector3(68.0 * PX, 310.0 * PX, 0.006), p(Vector2(300 + s * 266, 535), ZL + 0.003), m)
		for q: Vector2 in [Vector2(281, 402), Vector2(247, 402), Vector2(281, 660), Vector2(247, 660)]:
			_ruuvi(n, p(Vector2(300 + s * q.x, q.y), ZL + 0.006), 0.0036)
		for y: float in [470.0, 560.0]:
			S.laatikko(n, Vector3(0.03, 0.026, 0.004), p(Vector2(300 + s * 262, y), ZL + 0.0075), K.emali(Color(0.03, 0.032, 0.036)))
			S.laatikko(n, Vector3(0.026, 0.004, 0.002), p(Vector2(300 + s * 262, y - 9.0), ZL + 0.0098), teras())
	# Kolikkopylväiden väliseinät (kiiltävä profiili), pohjalista ja maksuluistin tapit.
	var profiili := _tavallinen("profiili", Color(0.13, 0.14, 0.155), 0.3, 0.5)
	for i in SARAKKEITA + 1:
		var x := SARAKE0 + SARAKE_DX * (i - 0.5)
		var y0 := _raja(x) + 4.0
		S.laatikko(n, Vector3(2.3 * PX, (POHJA_Y - y0) * PX, 0.014), p(Vector2(x, (y0 + POHJA_Y) / 2.0), ZL + 0.007), profiili)
		if i < SARAKKEITA:
			for y: float in [632.0, 655.0]:
				S.osa(n, B.sphere(0.0016, 8), p(Vector2(x + SARAKE_DX / 2.0 + (4.0 if i % 2 else -4.0), y), ZL + 0.0006), teras())
	S.laatikko(n, Vector3(IKK * 2.0, 0.005, 0.024), p(Vector2(300, POHJA_Y + 2.6), ZL + 0.012), m)
	S.laatikko(n, Vector3(IKK * 2.0, 0.034, 0.01), p(Vector2(300, POHJA_Y + 22.0), ZL + 0.005), rauta())
	for i in 7:
		_ruuvi(n, p(Vector2(60 + i * 80, POHJA_Y + 22.0), ZL + 0.01), 0.0032)
	# RAY:n keltainen tarra vasemmassa yläkulmassa.
	var tarra := p(Vector2(62, 36), ZL)
	S.laatikko(n, Vector3(0.096, 0.054, 0.0006), tarra + Vector3(0, 0, 0.0003), _tavallinen("tarra", Color(0.92, 0.82, 0.12), 0.5))
	_apila(n, tarra + Vector3(0, 0, 0.0006), 0.0105, m)


static func _tappi(n: Node3D, pos: Vector3, mat: Material) -> void:
	var r := PIN_R * PX
	_sorvaa(n, [Vector2(0, 0.014), Vector2(r * 0.7, 0.0136), Vector2(r, 0.0125), Vector2(r, 0.0015), Vector2(r * 1.7, 0.001), Vector2(r * 1.7, 0.0)], pos, Vector3.BACK, mat, 14)


## Lista laudan pintaan a:sta b:hen (px), puolipaksuus r (px).
static func _lista(n: Node3D, a: Vector2, b: Vector2, r: float, mat: Material) -> void:
	var o := S.laatikko(n, Vector3(a.distance_to(b) * PX, r * 2.0 * PX, 0.014), p((a + b) / 2.0, ZL + 0.007), mat)
	o.rotation.z = -(b - a).angle()
	for q: Vector2 in [a, b]:
		S.osa(n, B.cyl(r * PX, r * PX, 0.014, 12), p(q, ZL + 0.007), mat, Vector3(90, 0, 0))


## Voittokouru: rosterikehys, vino pohja, kaksi lokeroa ja huuli, josta kolikot kahmaistaan.
static func _kouru(n: Node3D) -> void:
	var t := teras()
	var w := 0.193
	for s: float in [-1.0, 1.0]:
		S.laatikko(n, Vector3(0.026, 0.087, 0.004), Vector3(s * (w - 0.013), 0.7605, ZE + 0.0005), t)
		S.laatikko(n, Vector3(0.003, 0.062, 0.075), Vector3(s * 0.1655, 0.766, 0.171), t)
	S.laatikko(n, Vector3(w * 2.0, 0.017, 0.004), Vector3(0, 0.7955, ZE + 0.0005), t)
	S.laatikko(n, Vector3(w * 2.0, 0.026, 0.004), Vector3(0, 0.7302, ZE + 0.0005), t)
	S.osa(n, B.cyl(0.003, 0.003, 0.332, 12), Vector3(0, 0.7445, ZE - 0.0005), t, Vector3(0, 0, 90))  # pyöreä huuli
	S.laatikko(n, Vector3(0.33, 0.003, 0.074), Vector3(0, KOURU_Y - 0.0015, 0.171), t)
	S.laatikko(n, Vector3(0.33, 0.035, 0.003), Vector3(0, 0.756, 0.1355), _tavallinen("kourun_seina", Color(0.2, 0.2, 0.205), 0.4, 0.5))
	S.laatikko(n, Vector3(0.33, 0.026, 0.003), Vector3(0, 0.7855, 0.1385), musta())
	S.laatikko(n, Vector3(0.003, 0.022, 0.058), Vector3(0, 0.749, 0.17), t)


## Vaihtokone oikeassa kehyksessä: 5 mk rakoon ja nupista väännetään, viisi markkaa kuppiin.
static func _vaihtokone(n: Node3D) -> void:
	var c := VAIHTO
	_levy(n, 0.058, 0.212, 0.007, 0.004, Vector3(c.x, c.y, ZE), musta())
	for q: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(-1, 1), Vector2(1, 1)]:
		_ruuvi(n, Vector3(c.x + q.x * 0.0225, c.y + q.y * 0.099, ZE + 0.004), 0.0028)
	_levy(n, 0.017, 0.04, 0.004, 0.0035, Vector3(VAIHTORAKO.x, VAIHTORAKO.y, ZE + 0.0035), teras())
	S.laatikko(n, Vector3(0.0034, 0.0285, 0.0006), Vector3(VAIHTORAKO.x, VAIHTORAKO.y, ZE + 0.0071), musta())
	_sorvaa(n, [Vector2(0, 0.004), Vector2(0.0175, 0.004), Vector2(0.0195, 0.002), Vector2(0.0195, 0.0)], Vector3(NUPPI.x, NUPPI.y, ZE + 0.004), Vector3.BACK, teras(), 28)
	# Kuppi: puolipyöreä teräskaukalo.
	var pts := PackedVector2Array()
	for i in 13:
		var a := PI * i / 12.0
		pts.append(Vector2(cos(a) * 0.0235, sin(a) * 0.034))
	for i in 12:
		var a := pts[i]
		var b := pts[i + 1]
		var o := S.laatikko(n, Vector3(a.distance_to(b) + 0.0006, 0.026, 0.0016), Vector3(KUPPI.x + (a.x + b.x) / 2.0, KUPPI.y + 0.005, ZE + 0.003 + (a.y + b.y) / 2.0), teras())
		o.rotation.y = -(b - a).angle()
	S.osa(n, Moottori.levy(pts, 0.0, 0.0018, 0.0004), Vector3(KUPPI.x, KUPPI.y - 0.008, ZE + 0.003), teras())


## Oikea kylki: laukaisimen levy, maksuvivun levy ja kaksi Abloy-lukkoa; vasen kylki: saranat.
static func _kylki(n: Node3D) -> void:
	var x := LEV / 2.0
	var t := teras()
	S.osa(n, _pyorea(0.046, 0.1, 0.006, 0.0025), Vector3(x, ISKURI.y, ISKURI.z), t, Vector3(0, 0, -90)).basis = Basis(Vector3(0, 0, 1), Vector3(1, 0, 0), Vector3(0, 1, 0))
	S.laatikko(n, Vector3(0.0006, 0.03, 0.009), Vector3(x + 0.0026, ISKURI.y, ISKURI.z), musta())
	S.osa(n, _pyorea(0.04, 0.086, 0.006, 0.0025), Vector3(x, VIPU.y, VIPU.z), t).basis = Basis(Vector3(0, 0, 1), Vector3(1, 0, 0), Vector3(0, 1, 0))
	S.laatikko(n, Vector3(0.0006, 0.05, 0.011), Vector3(x + 0.0026, VIPU.y - 0.008, VIPU.z), musta())
	for y: float in [ISKURI.y - 0.041, ISKURI.y + 0.041, VIPU.y - 0.036, VIPU.y + 0.036]:
		_ruuvi(n, Vector3(x + 0.0025, y, ISKURI.z), 0.0032, Vector3.RIGHT)
	for y: float in [1.585, 0.785]:
		_sorvaa(n, [Vector2(0, 0.007), Vector2(0.0095, 0.007), Vector2(0.0125, 0.0055), Vector2(0.0135, 0.0)], Vector3(x, y, 0.135), Vector3.RIGHT, messinki(), 24)
		S.laatikko(n, Vector3(0.0008, 0.0085, 0.0022), Vector3(x + 0.0071, y, 0.135), musta())
		S.osa(n, B.cyl(0.0055, 0.0055, 0.066, 12), Vector3(-x - 0.004, y, 0.153), t)
		S.laatikko(n, Vector3(0.0018, 0.06, 0.05), Vector3(-x - 0.0006, y, 0.153), t)


# --- Liikkuvat osat ---------------------------------------------------------------------------------------------------

## Laukaisin: varsi kyljestä ja rengas, jota sormi näppäyttää (-X). Origo kyljen pinnassa.
static func _iskuri(n: Node3D) -> Node3D:
	var o := Node3D.new()
	o.name = "Iskuri"
	o.position = ISKURI
	var t := teras()
	S.laatikko(o, Vector3(0.096, 0.006, 0.0045), Vector3(-0.032, 0, 0), t)
	S.laatikko(o, Vector3(0.006, 0.006, 0.056), Vector3(-0.077, 0, 0.026), t)  # varsi kehyksen sisällä laudan tasolle
	S.osa(o, B.cyl(0.0045, 0.0045, 0.011, 14), Vector3(-0.0735, 0, ZK - ISKURI.z), t, Vector3(0, 0, 90))  # vasara
	var r := TorusMesh.new()
	r.inner_radius = RENGAS_R - 0.0022
	r.outer_radius = RENGAS_R + 0.0022
	r.rings = 28
	r.ring_segments = 10
	S.osa(o, r, Vector3(RENGAS, 0, 0), t, Vector3(90, 0, 0))
	Kamat.tiivista(o)
	n.add_child(o)
	return o


## Syöttökanavan läppä: aukeaa alas, kun syötetty kolikko putoaa läpi (rotation.z), ja pitää lentävän kolikon poissa kanavasta.
static func _lappa(n: Node3D) -> Node3D:
	var o := Node3D.new()
	o.name = "Lappa"
	o.position = p(LAPPA, ZL)
	var d: Vector2 = KANAVA[2] - LAPPA
	var l := S.laatikko(o, Vector3(d.length() * PX, 5.0 * PX, 0.014), Vector3(d.x, -d.y, 0) * PX * 0.5 + Vector3(0, 0, 0.007), musta())
	l.rotation.z = -d.angle()
	S.osa(o, B.cyl(3.4 * PX, 3.4 * PX, 0.016, 14), Vector3(0, 0, 0.008), teras(), Vector3(90, 0, 0))
	Kamat.tiivista(o)
	n.add_child(o)
	return o


## Teräskieleke lyöntipaikan alla: kannattaa kolikkoa ja painuu lautaan, kun laukaisin lyö (position.z).
static func _kieleke(n: Node3D) -> Node3D:
	var o := Node3D.new()
	o.name = "Kieleke"
	o.position = p(LAUNCH + Vector2(0, 12.6), ZL)
	S.laatikko(o, Vector3(0.018, 0.0022, 0.014), Vector3(0.001, 0, 0.007), teras(), Vector3(0, 0, -4))
	Kamat.tiivista(o)
	n.add_child(o)
	return o


## Maksuvipu: varsi ja musta pallo; vedettäessä kiertyy alas (rotation.z).
static func _vipu(n: Node3D) -> Node3D:
	var o := Node3D.new()
	o.name = "Vipu"
	o.position = VIPU
	S.osa(o, B.cyl(0.0045, 0.0045, VIPU_PIT, 12), Vector3(VIPU_PIT / 2.0, 0, 0), teras(), Vector3(0, 0, 90))
	S.osa(o, B.sphere(0.0145, 20), Vector3(VIPU_PIT + 0.006, 0, 0), _tavallinen("pallo", Color(0.02, 0.02, 0.022), 0.18))
	S.osa(o, B.cyl(0.0065, 0.0065, 0.008, 14), Vector3(VIPU_PIT - 0.008, 0, 0), teras(), Vector3(0, 0, 90))
	Kamat.tiivista(o)
	n.add_child(o)
	return o


## Vaihtokoneen nuppi: kiekko ja siipi, kiertyy (rotation.z).
static func _nuppi(n: Node3D) -> Node3D:
	var o := Node3D.new()
	o.name = "Nuppi"
	o.position = NUPPI
	_sorvaa(o, [Vector2(0, 0.006), Vector2(0.013, 0.006), Vector2(0.0145, 0.004), Vector2(0.0145, -0.004)], Vector3.ZERO, Vector3.BACK, K.kromi(), 28)
	S.osa(o, S.pehmuste(Vector3(0.0075, 0.031, 0.017), 0.003), Vector3(0, 0, 0.0125), K.kromi())
	Kamat.tiivista(o)
	n.add_child(o)
	return o


## Rakojen jousitapit yhtenä monistusverkkona: 2 rakoa kohden (vasen, oikea).
static func _jouset(n: Node3D) -> MultiMeshInstance3D:
	if not Lukko.on(_jako, "jousi"):
		var o := Node3D.new()
		_tappi(o, Vector3.ZERO, teras())
		Kamat.tiivista(o)
		Lukko.aseta(_jako, "jousi", (o.get_node("Verkko") as MeshInstance3D).mesh)
		o.free()
	var mm := MultiMeshInstance3D.new()
	mm.name = "Jouset"
	mm.multimesh = MultiMesh.new()
	mm.multimesh.transform_format = MultiMesh.TRANSFORM_3D
	mm.multimesh.mesh = Lukko.hae(_jako, "jousi")
	mm.multimesh.instance_count = SLOTS.size() * 2
	mm.visibility_range_end = 12.0
	n.add_child(mm)
	for i in SLOTS.size() * 2:
		jousi(mm, i, Vector2.ZERO)
	return mm


## Tapin i siirtymä levosta (px).
static func jousi(mm: MultiMeshInstance3D, i: int, d: Vector2) -> void:
	var q := tappi(i) + d
	mm.multimesh.set_instance_transform(i, Transform3D(Basis(), p(q, ZL)))


static func tappi(i: int) -> Vector2:
	return Vector2(float(SLOTS[i / 2]) + PIN_DX * (1.0 if i % 2 else -1.0), BAND_Y - PIN_Y)


# --- Tekstit ----------------------------------------------------------------------------------------------------------

static func _txt(n: Node3D, t: String, pos: Vector3, em: float, c: Color, fontti := "virallinen", vasen := false) -> Label3D:
	var l := Label3D.new()
	l.text = t
	l.font = Kyltit.fontti(fontti)
	l.font_size = 48
	l.pixel_size = em / 48.0
	l.modulate = c
	l.outline_size = 0
	l.double_sided = false
	l.shaded = true
	l.line_spacing = -4.0
	l.position = pos
	l.visibility_range_end = 7.0
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT if vasen else HORIZONTAL_ALIGNMENT_CENTER
	n.add_child(l)
	return l


static func _tekstit(n: Node3D) -> void:
	var valko := Color(0.93, 0.93, 0.9)
	var z := ZE + 0.0006
	_txt(n, "RAHA-AUTOMAATTIYHDISTYS", Vector3(-0.23, 1.643, z), 0.0085, valko, "lihava", true)
	_txt(n, SUOMEKSI, Vector3(-0.23, 1.615, z), 0.0062, valko, "virallinen", true)
	_txt(n, "PENNINGAUTOMATFÖRENINGEN", Vector3(0.008, 1.643, z), 0.0085, valko, "lihava", true)
	_txt(n, RUOTSIKSI, Vector3(0.008, 1.615, z), 0.0062, valko, "virallinen", true)
	_txt(n, "1", Vector3(0.252, 1.625, z + 0.0006), 0.027, Color(0.05, 0.05, 0.06), "lihava")
	_txt(n, "MARKKA", Vector3(0.252, 1.608, z + 0.0006), 0.006, Color(0.05, 0.05, 0.06), "lihava")
	for i in SLOTS.size():
		_txt(n, "R" if PRIZES[i] == 0 else "%d:00" % PRIZES[i], p(Vector2(SLOTS[i], 184), ZL + 0.0171), 0.0125 if PRIZES[i] < 12 else 0.0118, valko, "naytto")
	var tarra := p(Vector2(62, 36), ZL + 0.0009)
	_txt(n, "RAHA-AUTOMAATTIYHDISTYS", tarra + Vector3(0, 0.0208, 0), 0.0052, Color(0.05, 0.05, 0.05), "lihava")
	_txt(n, "PENNINGAUTOMATFÖRENINGEN", tarra + Vector3(0, -0.0212, 0), 0.0049, Color(0.05, 0.05, 0.05), "lihava")
	var v := VAIHTO
	_txt(n, "VAIHTO", Vector3(v.x, v.y + 0.0885, ZE + 0.0044), 0.0115, Color(0.98, 0.85, 0.25), "lihava")
	_txt(n, "5 mk", Vector3(v.x, v.y + 0.0705, ZE + 0.0044), 0.0095, valko, "lihava")
	_txt(n, "5 x 1 mk", Vector3(v.x, v.y - 0.046, ZE + 0.0044), 0.0088, valko, "lihava")
