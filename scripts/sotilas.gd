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
const GUN_PLASTIC := Color(0.09, 0.09, 0.08)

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

## Rynnäkkökivääri RK 62 (Valmet, 7,62 × 39): putkiperä, musta muovinen pistoolikahva ja etutukki, käyrä 30 patruunan
## lipas, kaasuputki piipun päällä, jyvä suojarenkaineen piipun päässä, kolmipiikkinen liekinsammutin ja diopteri
## (takatähtäin) kannen takapäässä. Kokonaispituus n. 0,91 m, tähtäinväli n. 0,47 m.
## Avaruus: origo = diopterin reiän keskipiste (tähtäyslinja), -Z = piipun suunta, +Y ylös. Tähtäyslinja kulkee y = 0:ssa
## diopterista jyvän kärkeen (JYVA). Kahvat ja perä metatietoina (Vector3, tässä avaruudessa): "kahva" (pistoolikahvan keskellä,
## oikean käden ote), "tukki" (etutukin alapinta, vasen käsi), "pera" (perälevyn keskellä, olkaa vasten).
const JYVA := Vector3(0, 0, -0.47)
const BORE_Y := -0.055  # piipun akseli tähtäyslinjan alapuolella
const MUZZLE := Vector3(0, BORE_Y, -0.66)


static func rk62() -> Node3D:
	var g := Node3D.new()
	g.name = "RK62"
	var metal := GUN_METAL
	var plast := GUN_PLASTIC
	# Laatikko (kehys) ja kansi: kannen takapää diopterin alla.
	B.mesh(g, B.boxm(Vector3(0.042, 0.052, 0.27)), Vector3(0, -0.075, -0.115), metal)
	B.mesh(g, B.boxm(Vector3(0.038, 0.018, 0.25)), Vector3(0, -0.041, -0.12), metal.lightened(0.06))
	B.mesh(g, B.boxm(Vector3(0.006, 0.014, 0.06)), Vector3(0.024, -0.06, -0.15), metal.darkened(0.3))  # latausvipu
	B.mesh(g, B.boxm(Vector3(0.012, 0.012, 0.02)), Vector3(0.03, -0.058, -0.17), metal)
	# Diopteri: jalka ja pyöreä levy, reikä tähtäyslinjalla.
	B.mesh(g, B.boxm(Vector3(0.02, 0.04, 0.012)), Vector3(0, -0.022, 0.0), metal)
	var dio := B.mesh(g, B.cyl(0.011, 0.011, 0.006, 16), Vector3.ZERO, metal)
	dio.rotation.x = PI / 2.0
	for sx in [-1.0, 1.0]:  # suojakorvat
		B.mesh(g, B.boxm(Vector3(0.004, 0.03, 0.02)), Vector3(sx * 0.014, -0.006, 0.0), metal)
	# Pistoolikahva (taakse kallistettu), liipaisinkaari ja liipaisin.
	var grip := B.mesh(g, B.boxm(Vector3(0.03, 0.11, 0.04)), Vector3(0, -0.15, -0.02), plast, Vector3(-18, 0, 0))
	grip.set_meta("osa", "kahva")
	B.tube(g, Vector3(0, -0.1, -0.06), Vector3(0, -0.125, -0.07), 0.004, metal)
	B.tube(g, Vector3(0, -0.125, -0.07), Vector3(0, -0.125, -0.115), 0.004, metal)
	B.tube(g, Vector3(0, -0.125, -0.115), Vector3(0, -0.1, -0.12), 0.004, metal)
	B.mesh(g, B.boxm(Vector3(0.006, 0.022, 0.006)), Vector3(0, -0.108, -0.085), metal, Vector3(15, 0, 0))
	# Käyrä lipas: lohkot kaartuvat eteen.
	var at := Vector3(0, -0.1, -0.165)
	var ang := 0.0
	for i in 7:
		var seg := B.mesh(g, B.boxm(Vector3(0.026, 0.03, 0.06)), at, metal.darkened(0.15))
		seg.rotation.x = ang
		at += Vector3(0, -cos(ang), -sin(ang)) * 0.029
		ang += 0.06
	# Putkiperä: ylä- ja alaputki perälevyyn, välissä tukiputki; perälevy kumia.
	var bt := Vector3(0, -0.07, 0.31)
	B.tube(g, Vector3(0, -0.06, 0.02), bt + Vector3(0, 0.03, 0), 0.009, metal)
	B.tube(g, Vector3(0, -0.12, 0.01), bt + Vector3(0, -0.05, 0), 0.009, metal)
	B.tube(g, Vector3(0, -0.065, 0.17), Vector3(0, -0.105, 0.17), 0.007, metal)
	B.mesh(g, B.boxm(Vector3(0.036, 0.12, 0.022)), bt + Vector3(0, -0.01, 0.0), plast)
	# Etutukki (rihlattu muovi) piipun ympärillä, kaasuputki päällä.
	B.mesh(g, B.boxm(Vector3(0.046, 0.044, 0.19)), Vector3(0, -0.064, -0.34), plast)
	for i in 6:
		B.mesh(g, B.boxm(Vector3(0.048, 0.004, 0.012)), Vector3(0, -0.087, -0.27 - i * 0.028), plast.lightened(0.08))
	var gas := B.mesh(g, B.cyl(0.009, 0.009, 0.23, 10), Vector3(0, -0.033, -0.36), metal)
	gas.rotation.x = PI / 2.0
	var barrel := B.mesh(g, B.cyl(0.0085, 0.0085, 0.23, 10), Vector3(0, BORE_Y, -0.545), metal)
	barrel.rotation.x = PI / 2.0
	# Jyvän jalka (kaasulohko) ja suojarengas, jyvä tähtäyslinjalle.
	B.mesh(g, B.boxm(Vector3(0.024, 0.04, 0.03)), Vector3(0, -0.04, -0.47), metal)
	for i in 10:
		var a := PI * i / 9.0
		B.mesh(g, B.boxm(Vector3(0.0035, 0.004, 0.012)), JYVA + Vector3(cos(a) * 0.0095, sin(a) * 0.0095 - 0.003, 0), metal)
	B.mesh(g, B.boxm(Vector3(0.0022, 0.024, 0.0022)), JYVA + Vector3(0, -0.012, 0), metal.darkened(0.2))
	# Liekinsammutin: kolme piikkiä.
	for i in 3:
		var a := TAU * i / 3.0 + PI / 2.0
		var off := Vector3(cos(a) * 0.009, sin(a) * 0.009, 0)
		B.mesh(g, B.boxm(Vector3(0.004, 0.004, 0.06)), MUZZLE + off + Vector3(0, 0, 0.03), metal)
	g.set_meta("kahva", Vector3(0, -0.160, -0.016))
	g.set_meta("tukki", Vector3(0, -0.064, -0.31))
	g.set_meta("pera", bt)
	return g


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
		if g.is_empty() or ote.z >= TUKKI_TAKA:
			break
		var yli := Ote.kasi(g, p, b * Vector3.FORWARD, into, b * Vector3.RIGHT).origin.distance_to(olka) - yltaa
		if yli <= 0.0:
			break
		ote.z = minf(ote.z + maxf(yli * 1.1, 0.004), TUKKI_TAKA)


## Kädet irti kivääristä: IK ja sormet vapaiksi.
static func laske_kivaari(ch: Node3D) -> void:
	ch.clear_ik()
	for lr: String in ["_l", "_r"]:
		ch.clear_grip(lr)
		ch.set_open_hand(lr, 0.0)
