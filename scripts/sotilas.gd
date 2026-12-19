## Varusmiehen ja reserviläisen varusteet, yhteiset kertausharjoituksen minipeleille (rk_ammunta_game.gd, sulkeiset_game.gd)
## ja kasarmin tuvalle (kasarmi_interior.gd): M91-maastopuku (kuvio varjostimella), kypärä, kuulosuojaimet, rynnäkkökivääri
## RK 62 ja makuuasento ampumapaikalla.
## Käyttö: const Sotilas := preload("res://scripts/sotilas.gd"); Sotilas.dress(ch).

const B := preload("res://scripts/build.gd")
const Looks := preload("res://scripts/looks.gd")
const Pose := preload("res://scripts/pose.gd")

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
		"mpfb_shirt": "long", "mpfb_pants": "long"}, true)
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
	if helmet:
		var hm := Node3D.new()
		var shell := B.mesh(hm, B.sphere(0.135, 18), Vector3.ZERO, OLIVE)
		shell.scale = Vector3(1.0, 0.78, 1.1)
		var rim := B.mesh(hm, B.cyl(0.152, 0.152, 0.012, 22), Vector3(0, -0.035, 0.004), OLIVE.darkened(0.2))
		rim.scale = Vector3(1.0, 1.0, 1.1)
		Looks.tuck_hair_if_hair(ch)  # pitkä tukka kypärän alle (V-132 b)
		Looks.attach_head(ch, hm, Vector3(0, 0.155, 0.0))
		ch.set_meta("kypara", hm)
	if not muffs:
		return null
	var mf := Node3D.new()
	for sx in [-1.0, 1.0]:
		var cup := B.mesh(mf, B.cyl(0.045, 0.045, 0.04, 14), Vector3(sx * 0.093, 0, 0), Color(0.86, 0.78, 0.12))
		cup.rotation.z = PI / 2.0
		var pad := B.mesh(mf, B.cyl(0.04, 0.04, 0.012, 14), Vector3(sx * 0.071, 0, 0), Color(0.06, 0.06, 0.06))
		pad.rotation.z = PI / 2.0
	Looks.attach_head(ch, mf, Vector3(0, 0.075, 0.01))
	return mf


## Varusmiehen sotilaslakki (M/62 -tyylinen suippolakki): kupu ja lippa oliivinvihreänä.
static func cap(ch: Node3D) -> Node3D:
	var hat := Node3D.new()
	var crown := B.mesh(hat, B.sphere(0.115, 16), Vector3(0, 0.0, 0.0), M91[1].darkened(0.15))
	crown.scale = Vector3(1.0, 0.55, 1.12)
	B.mesh(hat, B.cyl(0.118, 0.12, 0.05, 18), Vector3(0, -0.02, 0.0), M91[1].darkened(0.2)).scale = Vector3(1.0, 1.0, 1.1)
	B.mesh(hat, B.boxm(Vector3(0.15, 0.008, 0.06)), Vector3(0, -0.04, -0.13), M91[1].darkened(0.3), Vector3(-12, 0, 0))
	Looks.tuck_hair_if_hair(ch)  # V-132 b
	Looks.attach_head(ch, hat, Vector3(0, 0.13, 0.0))
	return hat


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
	g.set_meta("kahva", Vector3(0, -0.15, -0.02))
	g.set_meta("tukki", Vector3(0, -0.09, -0.33))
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


## Silmän paikka (hahmon vanhemman avaruudessa) makuuasennossa: pääluun edessä hieman alempana.
static func eye_pos(ch: Node3D, parent: Node3D) -> Vector3:
	var head := ch.to_global(ch.bone_position("Head"))
	var fwd := -ch.global_basis.y.normalized()  # pää osoittaa hahmon +Y:hen; ampumasuunta = hahmon ylös
	fwd = ch.global_basis.y.normalized()
	var up := ch.global_basis.z.normalized()  # selkä ylöspäin (hahmon +Z = taakse = maailmassa ylös)
	return parent.to_local(head + fwd * 0.09 + up * 0.035)


## Kädet kivääriin: oikea pistoolikahvaan, vasen etutukin alle; kyynärpäät maahan (pole alas ja sivulle). Kämmen kahvaa
## vasten (Pose.palm_on), sormet kyynärvarren jatkeena.
static func aim_hands(ch: Node3D, gun: Node3D) -> void:
	var inv := ch.global_basis.inverse()
	var fwd := -gun.global_basis.z.normalized()
	var down := -gun.global_basis.y.normalized()
	var side := gun.global_basis.x.normalized()
	for lr in ["_r", "_l"]:
		var key := "kahva" if lr == "_r" else "tukki"
		var p := gun.to_global(gun.get_meta(key))
		var sd := 1.0 if lr == "_r" else -1.0
		var wrist: Vector3
		var fingers: Vector3
		var into: Vector3
		if lr == "_r":
			wrist = p + side * 0.045 + down * 0.01 - fwd * 0.02
			fingers = (-side * 0.6 + fwd * 0.4 + down * 0.3).normalized()
			into = -side
		else:
			wrist = p + down * 0.05 + side * -0.02 - fwd * 0.05
			fingers = (fwd * 0.7 + side * 0.5).normalized()
			into = -down
		var elbow_hint := ch.to_global(ch.bone_position("upperarm" + lr)) + side * sd * 0.25 + down * 0.4 - fwd * 0.05
		ch.set_ik("arm" + lr, "upperarm" + lr, "lowerarm" + lr, "hand" + lr, ch.to_local(wrist), ch.to_local(elbow_hint))
		ch.set_ik_orient("arm" + lr, Pose.palm_on(inv * fingers, inv * into, lr == "_l"), 0.8)
