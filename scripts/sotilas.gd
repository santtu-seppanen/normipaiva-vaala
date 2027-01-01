## Varusmiehen ja reserviläisen varusteet, yhteiset kertausharjoituksen minipeleille (rk_ammunta_game.gd, sulkeiset_game.gd)
## ja kasarmin tuvalle (kasarmi_interior.gd): M91-maastopuku (kuvio varjostimella), kypärä, kuulosuojaimet, rynnäkkökivääri
## RK 62 ja makuuasento ampumapaikalla.
## Käyttö: const Sotilas := preload("res://scripts/sotilas.gd"); Sotilas.dress(ch).

const B := preload("res://scripts/build.gd")
const Looks := preload("res://scripts/looks.gd")
const Lakit := preload("res://scripts/lakit.gd")
const Ote := preload("res://scripts/ote.gd")
const Vehicles := preload("res://scripts/vehicles.gd")
const Muoto := preload("res://scripts/muoto.gd")
const Mpfb := preload("res://scripts/mpfb_rig.gd")

## M91-kuvion värit: vaalea- ja tummanvihreä, tumma, ruskea ja musta täplä.
const M91 := [Color(0.5, 0.55, 0.34), Color(0.33, 0.41, 0.22), Color(0.17, 0.24, 0.13), Color(0.33, 0.25, 0.15), Color(0.07, 0.08, 0.06)]
const OLIVE := Color(0.27, 0.3, 0.19)
const GUN_METAL := Color(0.13, 0.13, 0.14)

static var _camo: Shader


## Hahmon ulkonäkö M91-puvussa: base = kasvot, hiukset, pituus ja vartalo (Looks.make), päälle puku ja maihinnousukengät.
static func look(base: Dictionary) -> Dictionary:
	var out := base.duplicate()
	out.merge({"model": "male", "shirt": M91[1], "pants": M91[1], "shoes": Color(0.06, 0.05, 0.05), "shoe": "saapas",
		"mpfb_shirt": "long", "mpfb_pants": "long",
		"paita": "maasto", "housut": "", "varsi": "maihari"}, true)  # perusvaate.gd: kauluksellinen takki, lahkeet maihareiden varressa
	return out


## Maastopuku M91-kuvioon (paita ja housut omalla varjostimella). helmet: kypärä; muffs: kuulosuojaimet (palautetaan,
## jotta minipeli voi näyttää ja piilottaa ne). Ilman kypärää pää jää paljaaksi (tupa, sulkeiset hatulla erikseen).
static func dress(ch: Node3D, helmet := true, muffs := false) -> Node3D:
	var m := ShaderMaterial.new()
	m.shader = camo_shader()
	for nm: String in ["Shirt_long", "Pants_long"]:
		var sk: Skeleton3D = ch.skeleton
		for mi in sk.get_children():
			if mi is MeshInstance3D and String(mi.name).trim_prefix("Human_") == nm:
				(mi as MeshInstance3D).material_override = m
			elif mi is MeshInstance3D and String(mi.name) in ["Kaulus", "Kaarroke"]:  # kaulus samaa kangasta (mpfb_kaulus.gd)
				var sm := (mi as MeshInstance3D).material_override as ShaderMaterial
				sm.set_shader_parameter("maasto", 1.0)
				sm.set_shader_parameter("maastovarit", PackedColorArray(M91))
	if helmet:
		ch.set_meta("kypara", Lakit.kypara(ch, OLIVE))
	if not muffs:
		return null
	var fit := Looks.skull_fit(ch)
	var mf := kuulosuojaimet((fit.r as Vector3).x)
	Looks.attach_head(ch, mf, Vector3(0, 0.075, 0.01))
	return mf


## Kuulosuojaimet kypärän alla: soikeat pyöreäreunaiset kupit, tummat pehmustetyynyt ja teräslankainen niskasanka, jonka haarukat
## pitävät kuppeja keskeltä. hw = pään puolileveys korvien kohdalla. Akselit: X sivulle, +Z taaksepäin (niska).
static func kuulosuojaimet(hw: float) -> Node3D:
	var n := Node3D.new()
	var kuppi := Vehicles._mat("kuulosuojain_kuppi", Color(0.84, 0.70, 0.10), 0.0, 0.45)
	var tyyny := Vehicles._mat("kuulosuojain_tyyny", Color(0.05, 0.05, 0.055), 0.0, 0.8)
	var teras := Vehicles._mat("kuulosuojain_teras", Color(0.62, 0.63, 0.65), 0.8, 0.35)
	var u := Muoto.new()
	for sx: float in [-1.0, 1.0]:
		var ren := func(x: float, k: float) -> PackedVector3Array:
			return Muoto.soikio(Vector3(sx * (hw + x), 0, 0), Vector3(0, 0, 0.034 * k * sx), Vector3(0, 0.044 * k, 0), 28, 2.4)
		u.loft([ren.call(-0.006, 0.86), ren.call(-0.004, 0.96), ren.call(0.003, 1.0), ren.call(0.009, 0.96), ren.call(0.011, 0.90)], tyyny)
		u.loft([ren.call(0.010, 1.0), ren.call(0.011, 1.04), ren.call(0.015, 1.04), ren.call(0.017, 1.0), ren.call(0.028, 0.96), ren.call(0.037, 0.86),
			ren.call(0.042, 0.70), ren.call(0.044, 0.45), ren.call(0.0445, 0.1)], kuppi, true, 50.0)
		var ulko := sx * (hw + 0.0455)
		u.tanko(Vector3(sx * (hw + 0.042), 0, 0), Vector3(ulko + sx * 0.002, 0, 0), 0.006, tyyny)
		# Haarukka kupin keskeltä taakse ja niskan ympäri toiselle puolelle (kaksi rinnakkaista lankaa).
		for dy: float in [-0.007, 0.007]:
			u.putki([Vector3(ulko, dy * 0.4, 0), Vector3(ulko, dy, 0.030), Vector3(sx * (hw + 0.026), dy - 0.014, 0.066), Vector3(sx * hw * 0.74, dy - 0.032, 0.100),
				Vector3(0, dy - 0.040, 0.114)], 0.0014, teras, 6, 5)
	u.solmu(n, "Kuulosuojaimet")
	return n


## Varusmiehen sotilaslakki (M/62 -tyylinen suippolakki): kupu ja lippa oliivinvihreänä.
static func cap(ch: Node3D) -> Node3D:
	return Lakit.kenttalakki(ch, M91[1].darkened(0.15))


## M91-tyylinen maastokuvio (kurkkusalaatti): vaalea- ja tummanvihreät ja ruskeat läiskät ja pienet mustat täplät,
## arvokohinasta UV-koordinaateissa (kuvio pysyy kankaassa, kun hahmo liikkuu).
static func camo_shader() -> Shader:
	if _camo != null:
		return _camo
	_camo = Shader.new()
	_camo.code = """
shader_type spatial;
uniform vec3 c0 : source_color = vec3(%s);
uniform vec3 c1 : source_color = vec3(%s);
uniform vec3 c2 : source_color = vec3(%s);
uniform vec3 c3 : source_color = vec3(%s);
uniform vec3 c4 : source_color = vec3(%s);
float h(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float vn(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h(i), h(i + vec2(1, 0)), f.x), mix(h(i + vec2(0, 1)), h(i + vec2(1, 1)), f.x), f.y);
}
float fbm(vec2 p) { return vn(p) * 0.6 + vn(p * 2.3 + 7.1) * 0.3 + vn(p * 5.1 + 3.3) * 0.1; }
void fragment() {
	vec2 p = UV * vec2(26.0, 26.0);
	vec3 c = c0;
	if (fbm(p + 11.0) > 0.52) { c = c1; }
	if (fbm(p * 1.3 + 41.0) > 0.6) { c = c2; }
	if (fbm(p * 1.1 + 77.0) > 0.64) { c = c3; }
	if (vn(p * 4.0 + 5.0) > 0.86) { c = c4; }
	ALBEDO = c * (0.94 + 0.06 * vn(UV * 600.0));
	ROUGHNESS = 0.9;
	SPECULAR = 0.25;
}
""" % [_v3(M91[0]), _v3(M91[1]), _v3(M91[2]), _v3(M91[3]), _v3(M91[4])]
	return _camo


static func _v3(c: Color) -> String:
	return "%.3f, %.3f, %.3f" % [c.r, c.g, c.b]


# --- RK 62 ------------------------------------------------------------------------------------------------------

## Rynnäkkökivääri RK 62 (Valmet, 7,62 × 39) Commonsin sivukuvien mukaan (RK62.jpg, Rk62_disassembled.jpg; docs/tekijanoikeudet.md):
## yksi paksu perän putki ja kolmiomainen teräslenkki olkaa vasten, viistopäinen kansi, jonka takapäässä diopteri korvakkeineen,
## iso vaihtimen vipu ja latauskahva oikealla kyljellä, ruudutettu muovinen pistoolikahva ja kaksiosainen kädensuojus, vahvasti
## kaareva ruudukkopintainen 30 patruunan lipas, kaasuputki piipun päällä, jyvä suojarenkaineen ja kolmipiikkinen liekinsammutin.
## Avaruus: origo = diopterin reiän keskipiste (tähtäyslinja), -Z = piipun suunta, +Y ylös. Tähtäyslinja kulkee y = 0:ssa
## diopterista jyvän kärkeen (JYVA). Kahvat ja perä metatietoina (Vector3, tässä avaruudessa): "kahva" (pistoolikahvan keskellä,
## oikean käden ote), "tukki" (kädensuojuksen keskellä, vasen käsi), "pera" (perälenkin keskellä, olkaa vasten).
const JYVA := Vector3(0, 0, -0.47)
const BORE_Y := -0.055  # piipun akseli tähtäyslinjan alapuolella
const MUZZLE := Vector3(0, BORE_Y, -0.66)


static var _rk_mesh: ArrayMesh


static func rk62() -> Node3D:
	var g := Node3D.new()
	g.name = "RK62"
	if _rk_mesh == null:
		_rk_mesh = _rk_verkko()
	var mi := MeshInstance3D.new()
	mi.name = "Runko"
	mi.mesh = _rk_mesh
	g.add_child(mi)
	g.set_meta("kahva", Vector3(0, -0.160, -0.016))
	g.set_meta("tukki", Vector3(0, -0.064, -0.31))
	g.set_meta("pera", Vector3(0, -0.07, 0.31))
	return g


static func _rk_aine(c: Color, metalli: float, karheus: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.metallic = metalli
	m.roughness = karheus
	return m


## Ruudutettu pinta: pieniä nyppylöitä nelikulmiossa a (kulma), u ja v (sivut), n = ulos; nu × nv ruutua.
static func _rk_ruudutus(m: Muoto, piste: Callable, nu: int, nv: int, h: float, n: Vector3, mat: Material) -> void:
	var g := []
	for iv in nv * 2 + 1:
		var rivi := PackedVector3Array()
		for iu in nu * 2 + 1:
			var ylos := iu % 2 == 1 and iv % 2 == 1
			rivi.append((piste.call(iu / (nu * 2.0), iv / (nv * 2.0)) as Vector3) + n * (h if ylos else 0.0))
		g.append(rivi)
	m.avoin(g, mat, n, 15.0)


static func _rk_verkko() -> ArrayMesh:
	var m := Muoto.new()
	var met := _rk_aine(Color(0.205, 0.215, 0.205), 0.45, 0.44)
	var kul := _rk_aine(Color(0.36, 0.36, 0.345), 0.6, 0.38)  # kuluneet kohdat: vipu, lenkki, sammutin
	var mu := _rk_aine(Color(0.1, 0.106, 0.102), 0.0, 0.5)
	var k := func(z: float, y: float, a: float, b: float, eks := 4.0, n := 20) -> PackedVector3Array: return Muoto.soikio(Vector3(0, y, z), Vector3(a, 0, 0), Vector3(0, b, 0), n, eks)
	# Laatikko: jyrsitty kylki, etupää kapenee ylöspäin. Etu kierretty (z, y).
	m.levy(Muoto.pyorista([Vector2(0.046, -0.044), Vector2(0.046, -0.0885), Vector2(-0.135, -0.0905), Vector2(-0.25, -0.078), Vector2(-0.25, -0.044)], 0.003, 2), 0.0185, 0.0018, met, 0.0, 2)
	# Kansi: puolipyöreä päältä, takaosa viistona alas laatikon perään.
	var kansi := []
	for o: Vector2 in [Vector2(-0.249, -0.0185), Vector2(-0.06, -0.0185), Vector2(0.012, -0.0185), Vector2(0.024, -0.025), Vector2(0.04, -0.0375), Vector2(0.046, -0.044)]:
		var y0 := -0.047
		var h := maxf(o.y - y0, 0.001)
		var r := PackedVector3Array()
		for q: Vector2 in [Vector2(-0.0178, 0.0), Vector2(-0.0178, 0.5), Vector2(-0.0155, 0.78), Vector2(-0.0095, 0.95), Vector2(0, 1.0), Vector2(0.0095, 0.95), Vector2(0.0155, 0.78), Vector2(0.0178, 0.5), Vector2(0.0178, 0.0)]:
			r.append(Vector3(q.x, y0 + h * q.y, o.x))
		kansi.append(r)
	m.loft(kansi, met, true, 28.0)
	# Hylsyaukon suojakoroke ja latauskahvan ura oikealla.
	m.levy(Muoto.pyorista([Vector2(-0.13, -0.05), Vector2(-0.247, -0.05), Vector2(-0.247, -0.028), Vector2(-0.142, -0.028), Vector2(-0.134, -0.036)], 0.002, 2), 0.0012, 0.0006, met, 0.0186, 1)
	m.levy(Muoto.pyorista([Vector2(-0.14, -0.0405), Vector2(-0.243, -0.0405), Vector2(-0.243, -0.0365), Vector2(-0.14, -0.0365)], 0.001, 1), 0.0004, 0.0002, mu, 0.0199, 1)
	# Laatikon painanteet lippaan yläpuolella ja niitit.
	for sx: float in [-1.0, 1.0]:
		m.levy(Muoto.pyorista([Vector2(-0.145, -0.0725), Vector2(-0.232, -0.0675), Vector2(-0.232, -0.058), Vector2(-0.145, -0.0625)], 0.004, 3), 0.0006, 0.0003, mu, sx * 0.0184, 1)
		for q: Vector2 in [Vector2(0.036, -0.066), Vector2(-0.058, -0.0785), Vector2(-0.096, -0.0745), Vector2(-0.112, -0.0735), Vector2(-0.24, -0.0525)]:
			m.sorvi(Vector3(sx * 0.0182, q.y, q.x), Vector3(sx, 0, 0), [Vector2(0.0026, 0.0), Vector2(0.0024, 0.0008), Vector2(0.0, 0.0012)], kul, 10)
	# Vaihtimen vipu ja sen akseli.
	m.levy(Muoto.pyorista([Vector2(-0.026, -0.069), Vector2(-0.022, -0.059), Vector2(-0.052, -0.0505), Vector2(-0.072, -0.0425), Vector2(-0.131, -0.0425), Vector2(-0.131, -0.0505), Vector2(-0.09, -0.053), Vector2(-0.044, -0.067)], 0.002, 2), 0.0011, 0.0005, met, 0.0196, 1)
	m.sorvi(Vector3(0.0195, -0.0625, -0.032), Vector3.RIGHT, [Vector2(0.0068, 0.0), Vector2(0.0066, 0.002), Vector2(0.004, 0.0024), Vector2(0.0036, 0.0034), Vector2(0.0, 0.0036)], kul, 16)
	# Latauskahva: ulos ja ylös kaartuva koukku.
	m.putki([Vector3(0.017, -0.0385, -0.212), Vector3(0.026, -0.0385, -0.213), Vector3(0.032, -0.036, -0.215), Vector3(0.0345, -0.029, -0.217), Vector3(0.034, -0.022, -0.218)], func(t: float) -> float: return lerpf(0.0048, 0.0036, t), kul, 10, 3)
	# Diopteri: jalusta kannen takapäässä, korvakkeet, säätöruuvit ja levy, jonka läpi reikä kulkee.
	m.levy(Muoto.pyorista([Vector2(0.012, -0.019), Vector2(-0.082, -0.019), Vector2(-0.082, -0.0165), Vector2(-0.066, -0.0135), Vector2(-0.056, -0.007), Vector2(-0.044, -0.0065), Vector2(-0.018, -0.0085), Vector2(0.012, -0.0085)], 0.0012, 1), 0.0095, 0.001, met, 0.0, 1)
	for sx: float in [-1.0, 1.0]:
		m.levy(Muoto.pyorista([Vector2(0.011, -0.012), Vector2(-0.015, -0.012), Vector2(-0.012, -0.003), Vector2(0.001, 0.0095), Vector2(0.0095, 0.0095)], 0.0015, 2), 0.0013, 0.0005, met, sx * 0.0098, 1)
	m.sorvi(Vector3(0, 0, 0.0022), Vector3(0, 0, -1), [Vector2(0.0019, 0.0), Vector2(0.0074, 0.0), Vector2(0.0078, 0.0006), Vector2(0.0078, 0.004), Vector2(0.0072, 0.0046), Vector2(0.0019, 0.0046), Vector2(0.0019, 0.0)], met, 20, 30.0)
	m.levy(Muoto.pyorista([Vector2(0.002, -0.011), Vector2(-0.0022, -0.011), Vector2(-0.0022, -0.006), Vector2(0.002, -0.006)], 0.0005, 1), 0.0055, 0.0004, met, 0.0, 1)
	m.sorvi(Vector3(0.0085, -0.004, -0.024), Vector3.RIGHT, [Vector2(0.004, 0.0), Vector2(0.004, 0.0045), Vector2(0.0034, 0.0052), Vector2(0.0, 0.0052)], kul, 12)
	m.sorvi(Vector3(0.0085, -0.013, -0.073), Vector3.RIGHT, [Vector2(0.0032, 0.0), Vector2(0.0032, 0.0035), Vector2(0.0, 0.004)], kul, 10)
	# Pistoolikahva: taakse kallistettu, alapää levenee eteen, ruudutetut kyljet.
	var kahva := []
	for o: Array in [[-0.087, -0.026, 0.0135, 0.0245], [-0.1, -0.0245, 0.0138, 0.0225], [-0.118, -0.0225, 0.0142, 0.0215], [-0.15, -0.0165, 0.0146, 0.0222], [-0.182, -0.0095, 0.015, 0.0232], [-0.194, -0.0085, 0.0154, 0.026], [-0.199, -0.008, 0.0145, 0.025]]:
		kahva.append(Muoto.soikio(Vector3(0, o[0], o[1]), Vector3(o[2], 0, 0), Vector3(0, 0.12 * float(o[3]), float(o[3])), 24, 3.4))
	m.loft(kahva, mu, true, 45.0)
	for sx: float in [-1.0, 1.0]:
		_rk_ruudutus(m, func(u: float, v: float) -> Vector3:
			var y := lerpf(-0.186, -0.112, v)
			return Vector3(sx * lerpf(0.01515, 0.0143, v), y, lerpf(-0.0095, -0.0235, clampf((y + 0.186) / 0.074, 0.0, 1.0)) + (u - 0.5) * 0.027), 7, 18, 0.0005, Vector3(sx, 0, 0), mu)
	# Liipaisinkaari, liipaisin ja lippaan salpa.
	m.putki([Vector3(0, -0.089, -0.05), Vector3(0, -0.1, -0.052), Vector3(0, -0.113, -0.064), Vector3(0, -0.1185, -0.084), Vector3(0, -0.1185, -0.104), Vector3(0, -0.112, -0.111), Vector3(0, -0.089, -0.114)], 0.0024, met, 8, 3)
	m.levy(Muoto.pyorista([Vector2(-0.066, -0.088), Vector2(-0.06, -0.098), Vector2(-0.066, -0.1125), Vector2(-0.071, -0.1145), Vector2(-0.0685, -0.1055), Vector2(-0.0685, -0.098), Vector2(-0.077, -0.088)], 0.001, 2), 0.0026, 0.0008, kul, 0.0, 2)
	m.levy(Muoto.pyorista([Vector2(-0.106, -0.089), Vector2(-0.1045, -0.114), Vector2(-0.1, -0.133), Vector2(-0.1055, -0.134), Vector2(-0.112, -0.1185), Vector2(-0.1195, -0.129), Vector2(-0.1225, -0.128), Vector2(-0.12, -0.112), Vector2(-0.128, -0.089)], 0.0012, 1), 0.0045, 0.0008, met, 0.0, 1)
	_rk_lipas(m, mu, met)
	# Perä: muovipäällysteinen putki, kaulus ja kolmiomainen teräslenkki.
	var pa := Vector3(0, -0.0722, 0.044)
	var pb := Vector3(0, -0.0835, 0.3)
	m.tanko(pa, pa.lerp(pb, 0.74), 0.0148, mu, -1.0, 20)
	m.tanko(pa.lerp(pb, 0.7), pb, 0.0128, met, -1.0, 18)
	m.sorvi(pa.lerp(pb, 0.725), pb - pa, [Vector2(0.0128, 0.0), Vector2(0.0168, 0.0), Vector2(0.0172, 0.001), Vector2(0.0172, 0.006), Vector2(0.0166, 0.007), Vector2(0.0128, 0.007)], kul, 20, 30.0)
	m.sorvi(pa - Vector3(0, 0, 0.001), pb - pa, [Vector2(0.0, 0.0), Vector2(0.0172, 0.0), Vector2(0.0172, 0.004), Vector2(0.0148, 0.005)], met, 20, 30.0)
	var lev := 0.0125  # lenkki on taivutettua lattaterästä: paksuus 3 mm, leveys 25 mm
	var ku := Muoto.kaari([Vector3(0, -0.072, 0.232), Vector3(0, -0.056, 0.258), Vector3(0, -0.037, 0.29), Vector3(0, -0.0285, 0.302), Vector3(0, -0.03, 0.3105), Vector3(0, -0.04, 0.3145), Vector3(0, -0.085, 0.3185), Vector3(0, -0.13, 0.3145),
		Vector3(0, -0.14, 0.3095), Vector3(0, -0.14, 0.3005), Vector3(0, -0.13, 0.289), Vector3(0, -0.11, 0.257), Vector3(0, -0.095, 0.232)], 3)
	var ulko := []
	for i in ku.size():
		var t := (ku[mini(i + 1, ku.size() - 1)] - ku[maxi(i - 1, 0)]).normalized()
		var nn := Vector3(0, t.z, -t.y) * 0.0016
		ulko.append(PackedVector3Array([ku[i] + nn + Vector3(-lev, 0, 0), ku[i] + nn + Vector3(lev, 0, 0), ku[i] - nn + Vector3(lev, 0, 0), ku[i] - nn + Vector3(-lev, 0, 0)]))
	m.loft(ulko, kul, true, 40.0)
	m.tanko(Vector3(-0.0145, -0.083, 0.292), Vector3(0.0145, -0.083, 0.292), 0.004, kul, -1.0, 12)
	# Kädensuojus: alaosa pullistuu etupäässä, yläosa kaasuputken päällä; ruudutus kyljissä, etu- ja takapanta.
	var ala := []
	for o: Array in [[-0.252, -0.0625, 0.0205, 0.0235], [-0.27, -0.063, 0.0222, 0.0228], [-0.31, -0.0628, 0.0226, 0.0222], [-0.36, -0.063, 0.0228, 0.0225], [-0.39, -0.0635, 0.0232, 0.0245], [-0.412, -0.063, 0.0226, 0.0238], [-0.421, -0.061, 0.0195, 0.0195]]:
		ala.append(k.call(o[0], o[1], o[2], o[3], 2.9, 28))
	m.loft(ala, mu, true, 45.0)
	var yla := []
	for o: Array in [[-0.253, 0.0148], [-0.258, 0.0162], [-0.41, 0.0162], [-0.415, 0.0148]]:
		yla.append(k.call(o[0], -0.0335, o[1], o[1] * 1.03, 2.6, 24))
	m.loft(yla, mu, true, 45.0)
	for sx: float in [-1.0, 1.0]:
		_rk_ruudutus(m, func(u: float, v: float) -> Vector3:
			return Vector3(sx * (0.0229 - 0.0008 * pow(absf(v - 0.5) * 2.0, 2.0)), lerpf(-0.0745, -0.0535, v), lerpf(-0.272, -0.398, u)), 26, 5, 0.0006, Vector3(sx, 0, 0), mu)
	m.loft([k.call(-0.246, -0.062, 0.0222, 0.0262, 3.2, 28), k.call(-0.2535, -0.062, 0.0222, 0.0262, 3.2, 28)], met, true, 30.0)
	m.loft([k.call(-0.4205, -0.0605, 0.0205, 0.021, 3.0, 28), k.call(-0.427, -0.0605, 0.0205, 0.021, 3.0, 28)], met, true, 30.0)
	# Piippu, kaasuputki reikineen ja kaasulohko, jossa jyvän jalka.
	m.tanko(Vector3(0, BORE_Y, -0.42), Vector3(0, BORE_Y, -0.5), 0.0088, met, -1.0, 18)
	m.tanko(Vector3(0, BORE_Y, -0.5), Vector3(0, BORE_Y, -0.6), 0.0076, met, -1.0, 18)
	m.tanko(Vector3(0, -0.033, -0.41), Vector3(0, -0.033, -0.478), 0.0092, met, -1.0, 18)
	for sx: float in [-1.0, 1.0]:
		for i in 4:
			m.sorvi(Vector3(sx * 0.0088, -0.032, -0.4285 - i * 0.0065), Vector3(sx, 0, 0), [Vector2(0.0018, 0.0), Vector2(0.0, 0.0006)], mu, 8)
	m.levy(Muoto.pyorista([Vector2(-0.452, -0.069), Vector2(-0.452, -0.045), Vector2(-0.46, -0.0425), Vector2(-0.46, -0.018), Vector2(-0.482, -0.018), Vector2(-0.482, -0.04), Vector2(-0.494, -0.049), Vector2(-0.494, -0.0665)], 0.002, 2), 0.0112, 0.0016, met, 0.0, 2)
	for z: float in [-0.458, -0.488]:
		m.sorvi(Vector3(-0.0118, -0.0665, z), Vector3.RIGHT, [Vector2(0.0, -0.001), Vector2(0.0028, 0.0), Vector2(0.0028, 0.0236), Vector2(0.0, 0.0246)], kul, 10)
	m.levy(Muoto.pyorista([Vector2(-0.4585, -0.02), Vector2(-0.463, -0.0095), Vector2(-0.477, -0.0095), Vector2(-0.4825, -0.02)], 0.0012, 2), 0.0062, 0.001, met, 0.0, 1)
	m.sorvi(Vector3(0.0108, -0.0275, -0.474), Vector3.RIGHT, [Vector2(0.0058, 0.0), Vector2(0.0056, 0.002), Vector2(0.0, 0.0024)], kul, 14)
	# Jyvän suojarengas (päältä auki) ja jyvä, jonka kärki on tähtäyslinjalla.
	var suoja := []
	for z: float in [-0.4635, -0.4765]:
		var u := PackedVector3Array()
		var si := PackedVector3Array()
		for i in 17:
			var a := lerpf(-PI * 0.36, PI * 1.36, i / 16.0) + PI
			u.append(Vector3(sin(a + PI / 2.0) * -0.0086, cos(a + PI / 2.0) * 0.0086 - 0.0012, z))
			si.append(Vector3(sin(a + PI / 2.0) * -0.0068, cos(a + PI / 2.0) * 0.0068 - 0.0012, z))
		si.reverse()
		u.append_array(si)
		suoja.append(u)
	m.loft(suoja, kul, true, 30.0)
	m.tanko(Vector3(0, -0.012, JYVA.z), Vector3(0, -0.004, JYVA.z), 0.0016, met, 0.0012, 8)
	m.tanko(Vector3(0, -0.004, JYVA.z), JYVA, 0.0011, met, 0.0009, 8)
	# Pistimen kiinnike ja kolmipiikkinen liekinsammutin.
	m.levy(Muoto.pyorista([Vector2(-0.571, -0.0725), Vector2(-0.571, -0.047), Vector2(-0.592, -0.047), Vector2(-0.592, -0.0705), Vector2(-0.583, -0.0745)], 0.0015, 2), 0.0092, 0.0012, met, 0.0, 1)
	m.sorvi(Vector3(0, BORE_Y, -0.59), Vector3(0, 0, -1), [Vector2(0.0076, 0.0), Vector2(0.0112, 0.0), Vector2(0.0116, 0.0012), Vector2(0.0116, 0.02), Vector2(0.0105, 0.0225), Vector2(0.0078, 0.0225), Vector2(0.0072, 0.02), Vector2(0.0, 0.019)], met, 20, 30.0)
	for i in 3:
		var a := TAU * i / 3.0 + PI / 2.0
		var r1 := []
		for o: Vector2 in [Vector2(-0.608, 1.0), Vector2(-0.652, 1.0), Vector2(-0.6575, 0.92), Vector2(MUZZLE.z, 0.8)]:
			var p := PackedVector3Array()
			for q in 5:
				var b := a + (q - 2) / 2.0 * 0.62
				p.append(Vector3(cos(b), sin(b), 0) * 0.0114 * o.y + Vector3(0, BORE_Y, o.x))
			for q in 5:
				var b := a - (q - 2) / 2.0 * 0.62
				p.append(Vector3(cos(b), sin(b), 0) * 0.0078 + Vector3(0, BORE_Y, o.x))
			r1.append(p)
		m.loft(r1, kul, true, 35.0)
	m.levy(Muoto.pyorista([Vector2(-0.6, -0.0735), Vector2(-0.6, -0.068), Vector2(-0.655, -0.068), Vector2(-0.655, -0.0735)], 0.001, 1), 0.0045, 0.0008, met, 0.0, 1)  # pistimen kisko
	return m.verkko()


## Kaareva lipas: poikki- ja pitkittäisurat ruudukkona, pohjalevy ja etureunan lenkki.
static func _rk_lipas(m: Muoto, mu: Material, met: Material) -> void:
	var rata := Muoto.kaari([Vector3(0, -0.076, -0.158), Vector3(0, -0.105, -0.1645), Vector3(0, -0.1395, -0.177), Vector3(0, -0.176, -0.199), Vector3(0, -0.207, -0.2265), Vector3(0, -0.234, -0.26)], 13)
	var g := []
	var n := rata.size()
	for i in n:
		var t := (rata[mini(i + 1, n - 1)] - rata[maxi(i - 1, 0)]).normalized()
		var etu := Vector3(0, -t.z, t.y)  # piipun puolelle
		if etu.z > 0.0:
			etu = -etu
		var s := float(i) / (n - 1)
		var kentta := i > 10 and i < n - 3
		var ripa := not kentta or i % 5 == 0  # poikkirivat koholla, ruudut niiden välissä syvemmällä
		var w := 0.0128
		var d := lerpf(0.0305, 0.033, s)
		var r := PackedVector3Array()
		var puoli: Array[Vector2] = [Vector2(-1.0, 0.8), Vector2(-0.93, 1.0)]
		puoli.append(Vector2(-0.89, 1.0 if ripa else 0.9))
		for u: float in [-0.5, -0.04, 0.42]:
			for q: Vector2 in [Vector2(-0.035, 0.9), Vector2(-0.018, 1.0), Vector2(0.018, 1.0), Vector2(0.035, 0.9)]:
				puoli.append(Vector2(u + q.x, 1.0 if ripa else q.y))
		puoli.append(Vector2(0.89, 1.0 if ripa else 0.9))
		puoli.append_array([Vector2(0.93, 1.0), Vector2(1.0, 0.8)])
		for q in puoli:
			r.append(rata[i] + etu * q.x * d + Vector3(w * q.y, 0, 0))
		for k in range(puoli.size() - 1, -1, -1):
			r.append(rata[i] + etu * puoli[k].x * d - Vector3(w * puoli[k].y, 0, 0))
		g.append(r)
	m.loft(g, mu, true, 25.0)
	# Pohjalevy.
	var a := rata[n - 2]
	var t := (rata[n - 1] - rata[n - 3]).normalized()
	var etu := Vector3(0, t.z, -t.y)
	var pohja := []
	for o: Vector2 in [Vector2(-0.005, 1.0), Vector2(0.006, 1.0), Vector2(0.008, 0.94)]:
		var c := a + t * o.x
		pohja.append(Muoto.soikio(c, Vector3(0.0142 * o.y, 0, 0), etu * 0.036 * o.y, 24, 6.0))
	m.loft(pohja, mu, true, 35.0)
	var e := etu if etu.z < 0.0 else -etu
	var l := rata[n - 8]
	m.putki([l + e * 0.031, l + e * 0.0385 + t * 0.002, l + e * 0.0395 + t * 0.012, l + e * 0.0375 + t * 0.021, l + e * 0.031 + t * 0.023], 0.0021, met, 8, 3)


# --- Makuuasento ---------------------------------------------------------------------------------------------------

## Makuuasento ampumapaikalla: hahmo käännetään vatsalleen (paikallinen etu -Z alas, pää ampumasuuntaan), Idle pysäytetään
## alkuunsa ja päälle käännetään niska ja pää ylös (katse eteen), rinta nousee kyynärpäiden varaan ja nilkat ojentuvat
## (varpaat taakse, ei maahan). Kädet asetetaan erikseen (aim_hands) kiväärin mukaan joka ruutu.
## ch = Looks-hahmo (vanhempi Node3D, maa y = ground_y), at = pään suunta ja paikka: hahmon jalkojen origo ja yaw (ampumasuunta
## -Z yaw:lla). Palauttaa silmän paikan vanhemman avaruudessa (kiväärin diopteri sijoitetaan sen eteen).
const PRONE_LIFT := 0.14  # vartalon etupinnan etäisyys luista: lantio ja rinta maan pinnalle
const PRONE_NECK := 34.0  # niskan ojennus (astetta, kaksi niveltä): katse eteen
const PRONE_CHEST := 11.0  # rintarangan ojennus (kyynärpäiden varassa)
const PRONE_ANKLE_H := 0.095  # nilkan korkeus maasta (jalkaterä nauhapuoli maata vasten)


static func prone(ch: Node3D, feet: Vector3, yaw: float) -> void:
	ch.play("Idle", 0.0, 0.0)
	ch.anim.seek(0.0, true)
	ch.rotation = Vector3(-PI / 2.0, yaw, 0.0)
	ch.position = feet + Vector3(0, PRONE_LIFT, 0)
	# Taivutukset hahmon omassa avaruudessa: X-akselin ympäri (eteen/taakse). Ojennus = takakenoon.
	for b in ["spine_02", "spine_03"]:
		ch.set_override(b, Vector3.RIGHT, deg_to_rad(PRONE_CHEST))
	for b in ["neck_01", "Head"]:
		ch.set_override(b, Vector3.RIGHT, deg_to_rad(PRONE_NECK))
	# Jalat suoriksi maata pitkin haralleen (IK hahmon avaruudessa: hahmon -Y = taakse jalkoihin, -Z = alas maahan) ja
	# jalkaterät nauhapuoli maata vasten (kierto X:n ympäri: varpaat hahmon -Z:sta -Y:hyn eli taakse).
	for lr in ["_l", "_r"]:
		var sd := -1.0 if lr == "_l" else 1.0
		var hip: Vector3 = ch.bone_position("thigh" + lr)
		var knee: Vector3 = ch.bone_position("calf" + lr)
		var ank: Vector3 = ch.bone_position("foot" + lr)
		var leg := hip.distance_to(knee) + knee.distance_to(ank)
		var spread := 0.2 + (0.05 if lr == "_l" else 0.0)
		var down := sqrt(maxf(0.01, pow(leg * 0.97, 2.0) - spread * spread))
		var tgt := Vector3(hip.x + sd * spread, hip.y - down, -PRONE_LIFT + PRONE_ANKLE_H)
		ch.set_ik("leg" + lr, "thigh" + lr, "calf" + lr, "foot" + lr, tgt, Vector3(hip.x + sd * spread * 0.5, hip.y - leg * 0.5, -0.6),
			Basis(Vector3.RIGHT, -PI / 2.0))
	ch.set_meta("makuu", true)


## Oikean silmän keskipiste päänivelestä lepoasennossa (hahmon avaruus) silmäverkosta mitattuna.
static func silma_lepo(ch: Node3D) -> Vector3:
	if ch.has_meta("silma_lepo"):
		return ch.get_meta("silma_lepo")
	var mm: Transform3D = ch.model.transform * ch.skeleton.transform
	var out := Vector3(0.032, 0.075, -0.085)
	var mi: MeshInstance3D = Mpfb.meshes(ch.skeleton).get("low-poly")
	if mi != null:
		var sum := Vector3.ZERO
		var n := 0
		for s in mi.mesh.get_surface_count():
			for v: Vector3 in mi.mesh.surface_get_arrays(s)[Mesh.ARRAY_VERTEX]:
				var p := mm * v
				if p.x > 0.0:  # hahmo katsoo -Z:aan: oikea on +X
					sum += p
					n += 1
		if n > 0:
			out = sum / n - mm * (ch.skeleton as Skeleton3D).get_bone_global_rest(ch.skeleton.find_bone("Head")).origin
	ch.set_meta("silma_lepo", out)
	return out


## Oikean silmän paikka nykyisessä asennossa (maailman avaruus).
static func silma(ch: Node3D) -> Vector3:
	return ch.to_global(ch.bone_position("Head") + ch.bone_delta("Head").orthonormalized() * silma_lepo(ch))


## Poskituki: kaula ja pää käännetään niin, että oikea silmä on tähtäyslinjalla (kohde, maailman avaruus) ja katse piipun
## suuntaan; pää kallistuu perälle KALLISTUS radiaania. Kaksi niveltä (kaula, pää) sovitetaan pienimmällä neliösummalla
## suoralla kinematiikalla; nivelrajat (nivelet.gd) rajaavat tuloksen asennon päivityksessä. Palauttaa jäännösvirheen (m).
const KALLISTUS := 0.3


static func poskituki(ch: Node3D, kohde: Vector3, suunta: Vector3) -> float:
	for b in ["neck_01", "Head"]:
		ch.set_override(b, Vector3.RIGHT, 0.0)
	ch.refresh_pose()
	var n0: Vector3 = ch.bone_position("neck_01")
	var h0: Vector3 = ch.bone_position("Head") - n0
	var d0: Basis = ch.bone_delta("Head").orthonormalized()
	var e0 := d0 * silma_lepo(ch)
	var t := ch.to_local(kohde) - n0
	var inv := ch.global_basis.orthonormalized().inverse()
	var f := (inv * suunta).normalized()
	var ylos := inv * Vector3.UP
	var oikea := f.cross(ylos).normalized()
	ylos = oikea.cross(f)
	ylos = ylos * cos(KALLISTUS) + oikea * sin(KALLISTUS)  # päälaki kallistuu oikealle, poski perälle
	var laske := func(x: PackedFloat64Array) -> PackedFloat64Array:
		var qn := _kierto(x, 0)
		var qh := _kierto(x, 3) * qn
		var e := qn * h0 + qh * e0 - t
		var kf := qh * d0 * Vector3.FORWARD - f
		var ky := qh * d0 * Vector3.UP - ylos
		var out := PackedFloat64Array()
		for v: Vector3 in [e * 10.0, kf * 0.6, ky * 0.25, Vector3(x[0], x[1], x[2]) * 0.05, Vector3(x[3], x[4], x[5]) * 0.05]:
			out.append_array([v.x, v.y, v.z])
		return out
	var x := PackedFloat64Array([0, 0, 0, 0, 0, 0])
	for kierros in 25:
		var r0: PackedFloat64Array = laske.call(x)
		var jac := []
		for i in 6:
			var x2 := x.duplicate()
			x2[i] += 0.001
			var r1: PackedFloat64Array = laske.call(x2)
			for k in r1.size():
				r1[k] = (r1[k] - r0[k]) / 0.001
			jac.append(r1)
		var dx := _ratkaise(jac, r0, 0.01)
		var iso := 0.0
		for i in 6:
			x[i] += clampf(dx[i], -0.4, 0.4)
			iso = maxf(iso, absf(dx[i]))
		if iso < 0.0005:
			break
	for k in 2:
		var v := Vector3(x[k * 3], x[k * 3 + 1], x[k * 3 + 2])
		if v.length() > 0.0001:
			ch.set_override(["neck_01", "Head"][k], v.normalized(), v.length())
	ch.refresh_pose()
	return silma(ch).distance_to(kohde)


static func _kierto(x: PackedFloat64Array, i: int) -> Basis:
	var v := Vector3(x[i], x[i + 1], x[i + 2])
	return Basis(v.normalized(), v.length()) if v.length() > 1e-6 else Basis()


## Pienimmän neliösumman askel (JᵀJ + λI) dx = -Jᵀr Gaussin eliminoinnilla.
static func _ratkaise(jac: Array, r: PackedFloat64Array, vaimennus: float) -> PackedFloat64Array:
	var n := jac.size()
	var a := []
	for i in n:
		var rivi := PackedFloat64Array()
		for j in n:
			var s := vaimennus if i == j else 0.0
			for k in r.size():
				s += jac[i][k] * jac[j][k]
			rivi.append(s)
		var b := 0.0
		for k in r.size():
			b -= jac[i][k] * r[k]
		rivi.append(b)
		a.append(rivi)
	for i in n:
		for j in range(i + 1, n):
			var c: float = a[j][i] / a[i][i]
			for k in range(i, n + 1):
				a[j][k] -= c * a[i][k]
	var out := PackedFloat64Array()
	out.resize(n)
	for i in range(n - 1, -1, -1):
		var s: float = a[i][n]
		for j in range(i + 1, n):
			s -= a[i][j] * out[j]
		out[i] = s / a[i][i]
	return out


## Kädet kivääriin (Ote.tartu, sormet sovitetaan pintaan): oikea kiertää pistoolikahvan peukalo ylhäällä, vasen kantaa etutukkia
## alhaalta kämmen ylöspäin, sormet oikealle kyljelle ja peukalo piipun suuntaan. Kyynärpäät alas ja sivulle. Vapautus: laske_kivaari.
const KAHVA_R := 0.019
const TUKKI_R := 0.026
const TUKKI_TAKA := -0.235  # takimmainen ote tukissa ennen lipasta (z)
const KAHVA_OTE := {"oblique": 0.18}
const TUKKI_OTE := {"oblique": 0.70}  # tukki vinossa kämmenellä: ranne taipuu vähemmän


static func aim_hands(ch: Node3D, gun: Node3D) -> void:
	var tf := ch.global_transform.affine_inverse() * gun.global_transform
	var b := tf.basis.orthonormalized()
	# Oikea: sormet kyynärvarren jatkeena kahvan ympäri.
	var p: Vector3 = tf * (gun.get_meta("kahva") as Vector3)
	var th := b * Vector3(0, 1, 0).rotated(Vector3.RIGHT, deg_to_rad(-18.0))
	var olka: Vector3 = ch.bone_position("upperarm_r")
	var napa := olka + b * Vector3(0.25, -0.4, 0.05)
	var f := p - (olka + b * Vector3(0.10, -0.25, -0.02))
	f = (f - th * f.dot(th)).normalized()
	Ote.tartu(ch, "_r", KAHVA_R, p, th, th.cross(f), f, napa, KAHVA_OTE)
	# Vasen: kämmen tukin alla niin edessä kuin käsivarsi yltää (makuulla ote on lähempänä lipasta).
	olka = ch.bone_position("upperarm_l")
	var kyyn: Vector3 = ch.bone_position("lowerarm_l")
	var yltaa: float = (olka.distance_to(kyyn) + kyyn.distance_to(ch.bone_position("hand_l"))) * 0.985
	var into := b * Vector3(0.30, 0.95, 0)
	var napa_l := olka + b * Vector3(-0.25, -0.4, 0.05)
	var ote: Vector3 = gun.get_meta("tukki")
	for i in 6:
		p = tf * ote
		Ote.tartu(ch, "_l", TUKKI_R, p, b * Vector3.FORWARD, into, b * Vector3.RIGHT, napa_l, TUKKI_OTE)
		var g := Ote.tartuttu(ch, "_l", TUKKI_R)
		if g.is_empty():
			break
		var yli := Ote.kasi(g, p, b * Vector3.FORWARD, into, b * Vector3.RIGHT).origin.distance_to(olka) - yltaa
		if yli <= 0.0:
			break
		if ote.z >= TUKKI_TAKA:
			if yli > 0.045:
				# Käsi jää selvästi vajaaksi: kämmen vasemmalta alhaalta, jolloin sen tyvi jää lippaan viereen eikä sen sisään.
				into = b * Vector3(0.52, 0.85, 0)
				Ote.tartu(ch, "_l", TUKKI_R, p, b * Vector3.FORWARD, into, b * Vector3.RIGHT, napa_l, TUKKI_OTE)
			break
		ote.z = minf(ote.z + maxf(yli * 1.1, 0.004), TUKKI_TAKA)


## Kädet irti kivääristä: IK ja sormet vapaiksi.
static func laske_kivaari(ch: Node3D) -> void:
	ch.clear_ik()
	for lr: String in ["_l", "_r"]:
		ch.clear_grip(lr)
		ch.set_open_hand(lr, 0.0)
