extends RefCounted
## Elokuvasalien osat (kino_sisu_interior.gd, kino_kalevala_interior.gd): puiset riviistuimet ja pinottavat putkituolit
## (MultiMesh: sali täynnä tuoleja piirtyy muutamalla kutsulla), samettiverhot ja kappa, elokuvajulisteet, filmikelat ja
## purkit sekä 35 mm ja 16 mm projektorin osat. Juuri kuten sisustus.gd:ssä: kaluste lattialla +Z eteenpäin, seinäesine z = 0.

const B := preload("res://scripts/build.gd")
const K := preload("res://scripts/kalusteet.gd")
const S := preload("res://scripts/sisustus.gd")
const Ravintola := preload("res://scripts/ravintola.gd")

static var _verkot := {}
static var _julisteet := {}


## Sama verkko monessa paikassa yhdellä piirtokutsulla.
static func monta(p: Node3D, mesh: Mesh, mat: Material, paikat: Array, nimi := "Monta") -> MultiMeshInstance3D:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = mesh
	mm.instance_count = paikat.size()
	for i in paikat.size():
		mm.set_instance_transform(i, paikat[i])
	var mi := MultiMeshInstance3D.new()
	mi.name = nimi
	mi.multimesh = mm
	mi.material_override = mat
	p.add_child(mi)
	return mi


static func _nelio(st: SurfaceTool, v: Array, n: Array) -> void:
	var a: Vector3 = v[0]
	var ulos: Vector3 = (n[0] as Vector3) + (n[1] as Vector3) + (n[2] as Vector3) + (n[3] as Vector3)
	var k := ((v[1] as Vector3) - a).cross((v[3] as Vector3) - a)
	for i: int in ([0, 2, 1, 0, 3, 2] if k.dot(ulos) >= 0.0 else [0, 1, 2, 0, 2, 3]):
		st.set_normal(n[i])
		st.add_vertex(v[i])


## Taivutettu levy (vaneri, pehmuste): leveys w, polku = keskiviiva sivulta [(z, y), ...], kaari = reunojen siirtymä leveyden yli
## (pullistus), t = paksuus, suippo = yläreunan pyöristys (osuus leveydestä).
static func levy(w: float, polku: Array, kaari: Vector3, t: float, suippo := 0.0) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var c := Curve3D.new()
	for i in polku.size():
		var e: Vector2 = polku[maxi(i - 1, 0)]
		var j: Vector2 = polku[mini(i + 1, polku.size() - 1)]
		var d := (j - e) / 6.0
		var q: Vector2 = polku[i]
		c.add_point(Vector3(0, q.y, q.x), Vector3(0, -d.y, -d.x), Vector3(0, d.y, d.x))
	var l := c.get_baked_length()
	var nv := 10
	var nu := 8
	var kohta := func(iu: int, iv: int) -> Vector3:
		var u := float(iu) / nu * 2.0 - 1.0
		var v := float(iv) / nv
		var q := c.sample_baked(l * v, true)
		var lev := w / 2.0 * (1.0 - suippo * pow(maxf(v - 0.72, 0.0) / 0.28, 2.6))
		return q + Vector3(u * lev, 0, 0) + kaari * u * u
	var normaali := func(iu: int, iv: int) -> Vector3:
		var du: Vector3 = kohta.call(mini(iu + 1, nu), iv) - kohta.call(maxi(iu - 1, 0), iv)
		var dv: Vector3 = kohta.call(iu, mini(iv + 1, nv)) - kohta.call(iu, maxi(iv - 1, 0))
		return du.cross(dv).normalized()
	for iv in nv:
		for iu in nu:
			var p := []
			var n := []
			for q: Array in [[iu, iv], [iu + 1, iv], [iu + 1, iv + 1], [iu, iv + 1]]:
				p.append(kohta.call(q[0], q[1]))
				n.append(normaali.call(q[0], q[1]))
			for s: float in [1.0, -1.0]:
				_nelio(st, range(4).map(func(k: int) -> Vector3: return p[k] + n[k] * s * t / 2.0), n.map(func(x: Vector3) -> Vector3: return x * s))
	var reuna := func(a: Array, b: Array, ulos: Vector3) -> void:
		var pa: Vector3 = kohta.call(a[0], a[1])
		var pb: Vector3 = kohta.call(b[0], b[1])
		var na: Vector3 = normaali.call(a[0], a[1]) * t / 2.0
		var nb: Vector3 = normaali.call(b[0], b[1]) * t / 2.0
		_nelio(st, [pa - na, pb - nb, pb + nb, pa + na], [ulos, ulos, ulos, ulos])
	for iv in nv:
		reuna.call([0, iv], [0, iv + 1], Vector3(-1, 0, 0))
		reuna.call([nu, iv], [nu, iv + 1], Vector3(1, 0, 0))
	for iu in nu:
		var alas: Vector3 = (kohta.call(iu, 0) - kohta.call(iu, 1)).normalized()
		var ylos: Vector3 = (kohta.call(iu, nv) - kohta.call(iu, nv - 1)).normalized()
		reuna.call([iu, 0], [iu + 1, 0], alas)
		reuna.call([iu, nv], [iu + 1, nv], ylos)
	return st.commit()


## Sauva kahden pisteen välille (poikkileikkaus lev x t, lev X-suunnassa) tai pyöreä putki erään.
static func sauva(e: S.Era, a: Vector3, b: Vector3, lev: float, t: float, c: Color) -> void:
	var d := b - a
	e.laatikko(Vector3(lev, d.length(), t), (a + b) / 2.0, c, Vector3(rad_to_deg(atan2(d.z, d.y)), 0, 0))


## Kuten sauva, mutta mihin suuntaan tahansa (sauva kääntyy vain YZ-tasossa): lev vaakasuunnassa, t pystysuunnassa.
static func rima(e: S.Era, a: Vector3, b: Vector3, lev: float, t: float, c: Color) -> void:
	var y := (b - a).normalized()
	var x := y.cross(Vector3.UP if absf(y.y) < 0.95 else Vector3.FORWARD).normalized()
	e.b.add(B.boxm(Vector3(lev, a.distance_to(b), t)), Transform3D(Basis(x, y, x.cross(y)), (a + b) / 2.0), c)


static func putki(e: S.Era, a: Vector3, b: Vector3, r: float, c: Color, sivut := 8) -> void:
	var y := (b - a).normalized()
	var x := y.cross(Vector3(0, 0, 1) if absf(y.z) < 0.9 else Vector3(1, 0, 0)).normalized()
	e.b.add(B.cyl(r, r, a.distance_to(b), sivut), Transform3D(Basis(x, y, x.cross(y)), (a + b) / 2.0), c)


# --- Istuimet -------------------------------------------------------------------------------------------------------

## Vanhan salin puiset riviistuimet. paikat = istuimen yläpinnan keskipisteitä, etu = katsojan suunta, ylhaalla = paikat, joiden
## istuin on noussut selkänojaa vasten. Rivin sivukappaleet (valurautaa) tulevat istuinten väliin ja päihin: rivit = [[alku, loppu], ...]
## istuinpaikkoina, vali = istuinväli.
static func puuistuimet(p: Node3D, paikat: Array, etu: Vector3, ylhaalla: Dictionary, rivit: Array, vali: float, sy: float, c := Color(0.5, 0.31, 0.16)) -> void:
	var z := etu.normalized()
	var x := Vector3.UP.cross(z).normalized()
	var bas := Basis(x, Vector3.UP, z)
	var w := vali - 0.075
	if not _verkot.has("selka"):
		_verkot["selka"] = levy(w, [Vector2(-0.186, 0.13), Vector2(-0.2, 0.22), Vector2(-0.206, 0.33), Vector2(-0.236, 0.47)], Vector3(0, 0, 0.028), 0.013, 0.09)
		_verkot["istuin"] = levy(w, [Vector2(-0.185, -0.004), Vector2(-0.06, -0.018), Vector2(0.1, -0.012), Vector2(0.19, -0.014), Vector2(0.215, -0.034)], Vector3(0, 0.006, 0), 0.016)
		var e := S.Era.new()
		var r := Color(0.13, 0.145, 0.14)
		# Valurautainen sivukappale: jalat, istuinkisko, selkäpylväs ja kaaret; juuri istuimen yläpinnassa keskellä.
		sauva(e, Vector3(0, -sy, 0.15), Vector3(0, -0.04, 0.09), 0.026, 0.034, r)
		sauva(e, Vector3(0, -sy, -0.2), Vector3(0, -0.04, -0.17), 0.026, 0.034, r)
		sauva(e, Vector3(0, -0.06, -0.19), Vector3(0, 0.2, -0.212), 0.026, 0.032, r)
		sauva(e, Vector3(0, 0.18, -0.214), Vector3(0, 0.44, -0.248), 0.024, 0.026, r)
		sauva(e, Vector3(0, -0.055, -0.19), Vector3(0, -0.055, 0.14), 0.026, 0.028, r)
		sauva(e, Vector3(0, -sy * 0.55, -0.185), Vector3(0, -sy * 0.55, 0.12), 0.02, 0.02, r)
		sauva(e, Vector3(0, -0.06, -0.12), Vector3(0, -sy * 0.55, 0.05), 0.014, 0.014, r)
		sauva(e, Vector3(0, -0.06, 0.05), Vector3(0, -sy * 0.55, -0.12), 0.014, 0.014, r)
		for fz: float in [0.15, -0.2]:
			e.laatikko(Vector3(0.05, 0.014, 0.075), Vector3(0, -sy + 0.007, fz), r)
			e.lierio(0.008, 0.008, 0.006, Vector3(0.014, -sy + 0.016, fz + 0.022), Color(0.5, 0.5, 0.48), Vector3.ZERO, 6)
		e.pallo(0.017, Vector3(0, 0.45, -0.25), r)
		e.lierio(0.016, 0.016, 0.05, Vector3(0, -0.03, -0.165), Color(0.35, 0.34, 0.3), Vector3(0, 0, 90), 8)  # istuimen sarana
		_verkot["sivu"] = e.b.commit()
	var selat := []
	var istuimet := []
	for i in paikat.size():
		var t := Transform3D(bas, paikat[i])
		selat.append(t)
		if ylhaalla.has(i):  # istuin pystyssä: kierto saranan ympäri
			var s := Vector3(0, -0.03, -0.165)
			istuimet.append(t * Transform3D(Basis.IDENTITY, s) * Transform3D(Basis(Vector3.RIGHT, deg_to_rad(-76.0)), Vector3.ZERO) * Transform3D(Basis.IDENTITY, -s))
		else:
			istuimet.append(t)
	monta(p, _verkot.selka, K.puu(c, 0, 0.42), selat, "Selkänojat")
	monta(p, _verkot.istuin, K.puu(c.lightened(0.06), 0, 0.38), istuimet, "Istuimet")
	var sivut := []
	for q: Array in rivit:
		var a: Vector3 = q[0]
		var b: Vector3 = q[1]
		var d := (b - a).normalized() * vali
		var n := roundi(a.distance_to(b) / vali) + 1
		for k in n + 1:
			sivut.append(Transform3D(bas, a + d * (k - 0.5)))
	monta(p, _verkot.sivu, B.vcol_srgb_mat(), sivut, "Sivukappaleet")


## Pinottavat putkituolit kangaspehmustein (koulun juhlasali): paikat istuimen yläpinnassa, etu = katsojan suunta.
static func putkituolit(p: Node3D, paikat: Array, etu: Vector3, sy: float, c := Color(0.52, 0.1, 0.11)) -> void:
	var z := etu.normalized()
	var x := Vector3.UP.cross(z).normalized()
	var bas := Basis(x, Vector3.UP, z)
	if not _verkot.has("putkituoli"):
		var e := S.Era.new()
		var r := Color(0.13, 0.13, 0.14)
		for sx: float in [-1.0, 1.0]:
			putki(e, Vector3(sx * 0.215, -sy + 0.012, 0.2), Vector3(sx * 0.2, -0.055, 0.175), 0.0115, r)
			putki(e, Vector3(sx * 0.2, -0.055, 0.175), Vector3(sx * 0.2, -0.055, -0.18), 0.0115, r)
			putki(e, Vector3(sx * 0.215, -sy + 0.012, -0.225), Vector3(sx * 0.2, -0.04, -0.19), 0.0115, r)
			putki(e, Vector3(sx * 0.2, -0.04, -0.19), Vector3(sx * 0.195, 0.44, -0.245), 0.0115, r)
			for fz: float in [0.2, -0.225]:
				e.lierio(0.017, 0.019, 0.024, Vector3(sx * 0.215, -sy + 0.012, fz), Color(0.05, 0.05, 0.05), Vector3.ZERO, 8)
			e.pallo(0.013, Vector3(sx * 0.195, 0.442, -0.245), Color(0.05, 0.05, 0.05))
		for fz: float in [0.15, -0.16]:
			putki(e, Vector3(-0.2, -0.055, fz), Vector3(0.2, -0.055, fz), 0.0095, r)
		_verkot["putkituoli"] = e.b.commit()
		var st := SurfaceTool.new()
		st.append_from(S.pehmuste(Vector3(0.43, 0.05, 0.42), 0.022, 0.006), 0, Transform3D(Basis.IDENTITY, Vector3(0, -0.031, 0.0)))
		st.append_from(levy(0.43, [Vector2(-0.212, 0.17), Vector2(-0.222, 0.29), Vector2(-0.238, 0.42)], Vector3(0, 0, 0.022), 0.034, 0.07), 0, Transform3D.IDENTITY)
		_verkot["pehmusteet"] = st.commit()
	var xf := paikat.map(func(q: Vector3) -> Transform3D: return Transform3D(bas, q))
	monta(p, _verkot.putkituoli, B.vcol_srgb_mat(), xf, "Tuolien putket")
	monta(p, _verkot.pehmusteet, K.kangas(c, 5), xf, "Tuolien pehmusteet")


# --- Verhot ---------------------------------------------------------------------------------------------------------

## Raskas samettiverho: juuri yläreunan keskellä, laskokset isoja. Kangas riippuu alas matkan h.
static func verho(w: float, h: float, c: Color, skaala := 2.6) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = "Verho"
	mi.mesh = S._laskokset(w / skaala, h)
	mi.scale = Vector3(skaala, 1.0, skaala)
	mi.material_override = K.kangas(c, 5)
	return mi


## Kappa: yläreunasta riippuva kaareva poimutettu kangas ja kultahapsut. Juuri yläreunan keskellä, +Z saliin.
static func kappa(w: float, h: float, kaaria: int, c: Color, kulta := Color(0.78, 0.6, 0.24)) -> Node3D:
	var n := Node3D.new()
	n.name = "Kappa"
	var kangas_st := SurfaceTool.new()
	kangas_st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var hapsu_st := SurfaceTool.new()
	hapsu_st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var kpl := int(w / 0.03)
	var ala := func(x: float) -> float: return -h * (0.62 + 0.38 * absf(sin(x / w * kaaria * PI)))
	var pinta := func(x: float) -> float: return 0.035 * sin(x * TAU / 0.17)
	for i in kpl:
		var x0 := w * i / kpl
		var x1 := w * (i + 1) / kpl
		var z0: float = pinta.call(x0)
		var z1: float = pinta.call(x1)
		var y0: float = ala.call(x0)
		var y1: float = ala.call(x1)
		var nr := func(x: float) -> Vector3: return Vector3(-0.035 * TAU / 0.17 * cos(x * TAU / 0.17), 0, 1).normalized()
		var n0: Vector3 = nr.call(x0)
		var n1: Vector3 = nr.call(x1)
		var o := Vector3(-w / 2.0, 0, 0)
		for s: float in [1.0, -1.0]:
			var a := Vector3(0, 0, s * 0.003)
			_nelio(kangas_st, [o + a + Vector3(x0, 0, z0 * 0.5), o + a + Vector3(x1, 0, z1 * 0.5), o + a + Vector3(x1, y1, z1), o + a + Vector3(x0, y0, z0)], [n0 * s, n1 * s, n1 * s, n0 * s])
			if i % 3 != 2:
				_nelio(hapsu_st, [o + a + Vector3(x0, y0 + 0.02, z0 + 0.006), o + a + Vector3(x1, y1 + 0.02, z1 + 0.006), o + a + Vector3(x1, y1 - 0.07, z1 + 0.006),
					o + a + Vector3(x0, y0 - 0.07, z0 + 0.006)], [n0 * s, n1 * s, n1 * s, n0 * s])
	var k := MeshInstance3D.new()
	k.mesh = kangas_st.commit()
	k.material_override = K.kangas(c, 5)
	n.add_child(k)
	var hm := MeshInstance3D.new()
	hm.mesh = hapsu_st.commit()
	hm.material_override = B.mat(kulta)
	n.add_child(hm)
	return n


# --- Julisteet ------------------------------------------------------------------------------------------------------

## Keksittyjen elokuvien julistekuvat varjostimena. AIHE vaihtuu käännöksessä, jotta varjostin pysyy pienenä:
## 0 purjevene, 1 kirje ja meri, 2 talo illalla, 3 kaupunki ja räjähdys, 4 nyrkki, 5 kuorma-auto aavikolla, 6 majakka, 7 jäätie yöllä, 8 porot.
const JULISTE_SHADER := """
shader_type spatial;
#define AIHE 0
float h21(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float vn(vec2 p) { vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h21(i), h21(i + vec2(1.0, 0.0)), f.x), mix(h21(i + vec2(0.0, 1.0)), h21(i + vec2(1.0, 1.0)), f.x), f.y); }
float laat(vec2 p, vec2 b) { vec2 d = abs(p) - b; return max(d.x, d.y); }
void t(inout vec3 c, float d, vec3 v) { c = mix(c, v, 1.0 - smoothstep(-0.002, 0.002, d)); }
void fragment() {
	vec2 u = vec2(UV.x - 0.5, (0.5 - UV.y) * 1.45);  // x -0.5..0.5, y -0.725..0.725 ylös
	vec3 c;
#if AIHE == 0
	c = mix(vec3(0.97, 0.9, 0.74), vec3(0.42, 0.68, 0.8), smoothstep(-0.2, 0.7, u.y));
	t(c, length(u - vec2(0.17, 0.28)) - 0.11, vec3(1.0, 0.97, 0.85));
	if (u.y < -0.16) c = mix(vec3(0.16, 0.42, 0.55), vec3(0.75, 0.85, 0.82), 0.5 * smoothstep(0.62, 0.8, vn(u * vec2(14.0, 70.0))));
	t(c, max(max(-u.x - 0.02, u.y - 0.36 + (u.x + 0.02) * 1.9), -0.08 - u.y), vec3(0.98, 0.97, 0.93));
	t(c, max(max(u.x + 0.045, u.y - 0.26 - (u.x + 0.045) * 2.2), -0.06 - u.y), vec3(0.9, 0.88, 0.82));
	t(c, laat(u - vec2(-0.032, 0.12), vec2(0.007, 0.28)), vec3(0.3, 0.2, 0.12));
	t(c, max(max(u.y + 0.09, -u.y - 0.17), abs(u.x) - 0.24 - (u.y + 0.13) * 0.7), vec3(0.5, 0.18, 0.12));
#elif AIHE == 1
	c = mix(vec3(0.32, 0.08, 0.08), vec3(0.75, 0.3, 0.16), smoothstep(-0.7, 0.6, u.y));
	if (u.y < -0.1) c = mix(vec3(0.1, 0.12, 0.2), vec3(0.6, 0.3, 0.2), 0.5 * smoothstep(0.6, 0.8, vn(u * vec2(10.0, 60.0))));
	{ vec2 k = mat2(vec2(0.96, 0.26), vec2(-0.26, 0.96)) * (u - vec2(0.0, 0.05));
	t(c, laat(k - vec2(0.012, -0.014), vec2(0.3, 0.2)), vec3(0.08, 0.05, 0.07));
	t(c, laat(k, vec2(0.3, 0.2)), vec3(0.93, 0.89, 0.78) * (0.95 + 0.08 * vn(k * 30.0)));
	t(c, laat(k - vec2(0.21, 0.11), vec2(0.055, 0.065)), vec3(0.75, 0.16, 0.12));
	t(c, abs(length(k - vec2(0.14, 0.1)) - 0.06) - 0.004, vec3(0.2, 0.2, 0.3));
	for (int i = 0; i < 3; i++) t(c, laat(k - vec2(-0.06, 0.0 - float(i) * 0.055), vec2(0.16 - float(i) * 0.03, 0.004)), vec3(0.15, 0.2, 0.45)); }
#elif AIHE == 2
	c = mix(vec3(0.16, 0.2, 0.36), vec3(0.62, 0.5, 0.5), smoothstep(0.7, -0.2, u.y));
	t(c, u.y + 0.18 + 0.02 * vn(u * 6.0), vec3(0.09, 0.12, 0.14));
	t(c, laat(u - vec2(-0.02, 0.0), vec2(0.22, 0.2)), vec3(0.42, 0.14, 0.12) * (0.9 + 0.15 * step(0.12, fract(u.x * 26.0))));
	t(c, max(max(abs(u.x + 0.02) * 0.75 + u.y - 0.4, 0.2 - u.y), abs(u.x + 0.02) - 0.27), vec3(0.12, 0.11, 0.13));
	t(c, laat(u - vec2(0.13, 0.33), vec2(0.03, 0.09)), vec3(0.3, 0.16, 0.14));
	t(c, laat(u - vec2(-0.12, 0.05), vec2(0.045, 0.06)), vec3(0.1, 0.1, 0.13));
	t(c, laat(u - vec2(0.08, 0.05), vec2(0.045, 0.06)), vec3(1.0, 0.82, 0.42));
	t(c, laat(u - vec2(0.08, 0.05), vec2(0.004, 0.06)), vec3(0.3, 0.16, 0.14));
	c += vec3(0.5, 0.35, 0.12) * 0.4 * smoothstep(0.3, 0.0, length(u - vec2(0.08, 0.05)));
#elif AIHE == 3
	c = mix(vec3(0.95, 0.42, 0.08), vec3(0.25, 0.05, 0.12), smoothstep(-0.3, 0.6, u.y));
	{ float r = length(u - vec2(0.12, 0.05)); float s = 0.24 + 0.09 * vn(vec2(atan(u.y - 0.05, u.x - 0.12) * 5.0, 1.0));
	c = mix(c, vec3(1.0, 0.72, 0.15), smoothstep(s, s * 0.6, r)); c = mix(c, vec3(1.0, 0.97, 0.75), smoothstep(s * 0.65, s * 0.25, r)); }
	{ float bx = floor(u.x * 9.0); float h = -0.18 + 0.32 * h21(vec2(bx, 4.0));
	if (u.y < h) { c = vec3(0.07, 0.05, 0.1); vec2 w = fract(u * vec2(45.0, 32.0));
	if (w.x > 0.35 && w.y > 0.4 && h21(floor(u * vec2(45.0, 32.0))) > 0.62) c = vec3(1.0, 0.8, 0.35); } }
	{ vec2 k = u - vec2(-0.2, 0.42); t(c, length(k * vec2(1.0, 1.6)) - 0.075, vec3(0.05)); t(c, laat(k - vec2(0.13, 0.015), vec2(0.09, 0.011)), vec3(0.05));
	t(c, laat(k - vec2(0.0, 0.065), vec2(0.2, 0.005)), vec3(0.05)); t(c, laat(k - vec2(0.0, -0.075), vec2(0.07, 0.005)), vec3(0.05)); t(c, laat(k - vec2(0.21, 0.03), vec2(0.008, 0.04)), vec3(0.05)); }
#elif AIHE == 4
	{ float a = atan(u.y - 0.05, u.x); c = mix(vec3(0.72, 0.08, 0.07), vec3(0.95, 0.75, 0.15), step(0.5, fract(a / 6.2832 * 14.0))); }
	{ vec2 k = u - vec2(0.0, 0.08); vec3 m = mix(vec3(0.32, 0.36, 0.42), vec3(0.86, 0.9, 0.94), smoothstep(-0.2, 0.2, k.y + 0.3 * k.x));
	t(c, laat(k - vec2(0.0, -0.36), vec2(0.13, 0.22)) - 0.01, vec3(0.05)); t(c, laat(k - vec2(0.0, -0.36), vec2(0.12, 0.22)), m * 0.75);
	t(c, laat(k, vec2(0.2, 0.16)) - 0.035, vec3(0.05)); t(c, laat(k, vec2(0.19, 0.15)) - 0.03, m);
	for (int i = 0; i < 4; i++) { vec2 q = k - vec2(-0.165 + float(i) * 0.11, 0.13); t(c, laat(q, vec2(0.032, 0.06)) - 0.022, vec3(0.05)); t(c, laat(q, vec2(0.028, 0.056)) - 0.018, m * 1.05); }
	t(c, laat(k - vec2(0.05, -0.05), vec2(0.15, 0.03)) - 0.02, vec3(0.05)); t(c, laat(k - vec2(0.05, -0.05), vec2(0.145, 0.026)) - 0.017, m * 0.95); }
#elif AIHE == 5
	c = mix(vec3(0.99, 0.72, 0.3), vec3(0.8, 0.25, 0.15), smoothstep(-0.05, 0.7, u.y));
	t(c, length(u - vec2(0.0, 0.12)) - 0.2, vec3(1.0, 0.9, 0.55));
	if (u.y < -0.02) c = vec3(0.72, 0.42, 0.2) * (0.9 + 0.2 * vn(u * vec2(8.0, 40.0)));
	t(c, max(u.y + 0.02, abs(u.x) - 0.02 - (-0.02 - u.y) * 0.75), vec3(0.2, 0.18, 0.2));
	if (u.y < -0.02 && abs(u.x) < 0.008 + (-0.02 - u.y) * 0.02 && fract(1.0 / (0.05 - u.y) * 1.3) > 0.5) c = vec3(0.95, 0.9, 0.7);
	{ vec2 k = u - vec2(0.0, -0.14); t(c, laat(k - vec2(0.0, 0.03), vec2(0.15, 0.17)), vec3(0.09, 0.09, 0.11)); t(c, laat(k - vec2(0.0, 0.1), vec2(0.125, 0.07)), vec3(0.55, 0.62, 0.68));
	t(c, laat(k - vec2(0.0, -0.06), vec2(0.09, 0.06)), vec3(0.6, 0.6, 0.62) * (0.6 + 0.6 * step(0.5, fract(k.x * 40.0)))); t(c, laat(k - vec2(0.0, -0.15), vec2(0.17, 0.018)), vec3(0.75, 0.75, 0.78));
	for (int i = 0; i < 2; i++) { t(c, length(k - vec2(-0.125 + 0.25 * float(i), -0.09)) - 0.024, vec3(1.0, 0.97, 0.75)); t(c, laat(k - vec2(-0.165 + 0.33 * float(i), 0.2), vec2(0.011, 0.13)), vec3(0.7, 0.7, 0.72)); } }
#elif AIHE == 6
	c = mix(vec3(0.9, 0.72, 0.6), vec3(0.3, 0.42, 0.6), smoothstep(-0.2, 0.6, u.y));
	if (abs(u.y - 0.29 - (u.x + 0.12) * 0.12) < 0.012 + max(u.x + 0.12, 0.0) * 0.12 && u.x > -0.12) c += vec3(0.4, 0.35, 0.15);
	if (u.y < -0.16) c = mix(vec3(0.14, 0.26, 0.38), vec3(0.8, 0.7, 0.62), 0.45 * smoothstep(0.62, 0.8, vn(u * vec2(12.0, 70.0))));
	t(c, u.y + 0.1 + 0.9 * (u.x + 0.12) * (u.x + 0.12) * 4.0 - 0.02 * vn(u * 30.0), vec3(0.2, 0.18, 0.18));
	t(c, max(abs(u.x + 0.12) - 0.05 + (u.y - 0.1) * 0.05, abs(u.y - 0.08) - 0.18), mix(vec3(0.93, 0.92, 0.88), vec3(0.72, 0.16, 0.12), step(0.5, fract(u.y * 6.0))));
	t(c, laat(u - vec2(-0.12, 0.29), vec2(0.035, 0.03)), vec3(1.0, 0.9, 0.5)); t(c, max(abs(u.x + 0.12) - 0.05 + (u.y - 0.32) * 0.9, abs(u.y - 0.345) - 0.025), vec3(0.15, 0.1, 0.1));
#elif AIHE == 7
	c = mix(vec3(0.2, 0.28, 0.42), vec3(0.03, 0.05, 0.12), smoothstep(-0.1, 0.6, u.y));
	if (h21(floor(u * 90.0)) > 0.985 && u.y > 0.05) c = vec3(0.9);
	t(c, u.y - 0.02 - 0.05 * vn(vec2(u.x * 26.0, 1.0)) - 0.02, vec3(0.03, 0.05, 0.07));
	if (u.y < 0.0) c = mix(vec3(0.55, 0.65, 0.78), vec3(0.8, 0.86, 0.93), vn(u * vec2(5.0, 30.0)));
	for (int i = 0; i < 2; i++) { float s = -1.0 + 2.0 * float(i); if (u.y < 0.0) t(c, abs(u.x - s * (0.015 - u.y * 0.35)) - 0.004 + u.y * 0.02, vec3(0.3, 0.38, 0.5)); }
	{ vec2 k = u - vec2(0.0, -0.05); t(c, laat(k, vec2(0.075, 0.045)) - 0.012, vec3(0.45, 0.1, 0.08)); t(c, laat(k - vec2(0.0, 0.07), vec2(0.055, 0.025)) - 0.01, vec3(0.05, 0.06, 0.08));
	for (int i = 0; i < 2; i++) { vec2 q = k - vec2(-0.055 + 0.11 * float(i), -0.005); t(c, length(q) - 0.016, vec3(1.0, 0.95, 0.7)); c += vec3(0.55, 0.5, 0.3) * smoothstep(0.16, 0.0, length(q)); } }
#else
	c = mix(vec3(0.95, 0.8, 0.62), vec3(0.45, 0.62, 0.72), smoothstep(-0.1, 0.6, u.y));
	t(c, u.y - 0.12 - 0.16 * sin(u.x * 4.0 + 0.6), vec3(0.5, 0.5, 0.62)); t(c, u.y - 0.0 - 0.07 * sin(u.x * 6.0 + 2.0), vec3(0.62, 0.36, 0.2)); t(c, u.y + 0.16 - 0.03 * sin(u.x * 11.0), vec3(0.42, 0.18, 0.12));
	for (int i = 0; i < 3; i++) { vec2 k = (u - vec2(-0.24 + 0.23 * float(i), -0.02 - 0.06 * float(i % 2))) / (1.0 + 0.3 * float(i % 2)); vec3 r = vec3(0.14, 0.1, 0.09);
	t(c, length(k * vec2(1.0, 1.8)) - 0.075, r); t(c, laat(k - vec2(0.075, 0.05), vec2(0.018, 0.045)), r); t(c, length((k - vec2(0.1, 0.09)) * vec2(1.0, 1.7)) - 0.032, r);
	for (int j = 0; j < 4; j++) t(c, laat(k - vec2(-0.055 + float(j) * 0.035, -0.09), vec2(0.005, 0.06)), r);
	t(c, abs(length(k - vec2(0.045, 0.17)) - 0.06) - 0.005 + step(k.y, 0.12) * 0.1 * step(k.x, 0.05), r); t(c, abs(length(k - vec2(0.13, 0.165)) - 0.045) - 0.004 + step(0.13, k.x) * 0.1 * step(k.y, 0.15), r); }
#endif
	// Tekstipalkki alhaalla (nimi tulee Label3D:nä) ja pienet tekijärivit, painojälki ja taitteet.
	if (u.y < -0.42) { c = mix(c, vec3(0.05, 0.05, 0.07), 0.86); float r = floor((u.y + 0.725) * 42.0);
		if (r > 0.0 && r < 5.0 && fract((u.y + 0.725) * 42.0) < 0.55 && abs(u.x) < 0.4 - 0.05 * h21(vec2(r, 3.0)) && h21(vec2(floor(u.x * 90.0), r)) > 0.28) c = vec3(0.72, 0.7, 0.64); }
	c *= 0.96 + 0.07 * h21(floor(UV * vec2(420.0, 600.0)));
	c = mix(c, vec3(0.94, 0.92, 0.86), step(0.485, abs(u.x)) + step(0.708, abs(u.y)));
	ALBEDO = pow(clamp(c, 0.0, 1.0), vec3(OUTPUT_IS_SRGB ? 1.0 : 2.2));  // OpenGL (selain) ottaa värin sRGB:nä
	ROUGHNESS = 0.35;
}
"""


## Elokuvajuliste kehyksessä (takapinta z = 0): kuva-aihe, nimi ja halutessa otsikkokilpi (ESITYKSESSÄ, TULOSSA).
static func juliste(nimi: String, aihe: int, koko := Vector2(0.64, 0.93), otsikko := "", kehys: Material = null) -> Node3D:
	var n := Node3D.new()
	n.name = "Elokuvajuliste"
	var km: Material = kehys if kehys != null else K.puu(Color(0.24, 0.13, 0.07), 1)
	var w := koko.x
	var h := koko.y
	S.laatikko(n, Vector3(w + 0.03, h + 0.03, 0.012), Vector3(0, 0, 0.006), B.mat(Color(0.1, 0.09, 0.09)))
	for s: float in [-1.0, 1.0]:
		S.laatikko(n, Vector3(0.035, h + 0.07, 0.03), Vector3(s * (w / 2.0 + 0.0175), 0, 0.015), km)
		S.laatikko(n, Vector3(w, 0.035, 0.03), Vector3(0, s * (h / 2.0 + 0.0175), 0.015), km)
	if not _julisteet.has(aihe):
		var sh := Shader.new()
		sh.code = JULISTE_SHADER.replace("#define AIHE 0", "#define AIHE %d" % aihe)
		var m := ShaderMaterial.new()
		m.shader = sh
		_julisteet[aihe] = m
	var q := QuadMesh.new()
	q.size = koko
	S.osa(n, q, Vector3(0, 0, 0.0135), _julisteet[aihe])
	var rivit := nimi.split("\n")
	var l := S.teksti(n, nimi, Vector3.ZERO, 64, Color(0.97, 0.86, 0.45), "cooper")
	l.line_spacing = -14.0
	# Nimi mahtuu tumman palkin yläreunan (-0.289 h) ja tekijärivien (-0.417 h) väliin: korkeus lasketaan kirjaimista.
	var f: Font = l.font
	var kirjain := 64.0 * 0.72
	var korkeus := kirjain + (rivit.size() - 1) * (f.get_height(64) + l.line_spacing)
	l.pixel_size = h * (0.104 if rivit.size() > 1 else 0.07) / korkeus
	S.sovita(l, w * 0.88)
	l.position = Vector3(0, -h * 0.354 + l.pixel_size * ((f.get_ascent(64) - f.get_descent(64)) / 2.0 - kirjain / 2.0), 0.0155)
	if otsikko != "":
		S.laatikko(n, Vector3(w + 0.07, 0.11, 0.02), Vector3(0, h / 2.0 + 0.1, 0.01), Ravintola.messinki())
		S.laatikko(n, Vector3(w + 0.05, 0.09, 0.006), Vector3(0, h / 2.0 + 0.1, 0.021), K.emali(Color(0.42, 0.06, 0.08)))
		var o := S.teksti(n, otsikko, Vector3(0, h / 2.0 + 0.1, 0.0255), 48, Color(0.98, 0.9, 0.66))
		o.pixel_size = 0.0011
	return n


# --- Filmi ja projektorit --------------------------------------------------------------------------------------------

## Rengaslevy (akseli Y): sisäsäde r0, ulkosäde r1, paksuus t.
static func rengas(r0: float, r1: float, t: float, sivut := 32) -> ArrayMesh:
	var avain := "rengas|%.3f|%.3f|%.3f" % [r0, r1, t]
	if _verkot.has(avain):
		return _verkot[avain]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in sivut:
		var a := Vector3(cos(TAU * i / sivut), 0, sin(TAU * i / sivut))
		var b := Vector3(cos(TAU * (i + 1) / sivut), 0, sin(TAU * (i + 1) / sivut))
		for s: float in [1.0, -1.0]:
			var y := Vector3(0, s * t / 2.0, 0)
			var nn := Vector3(0, s, 0)
			_nelio(st, [a * r0 + y, a * r1 + y, b * r1 + y, b * r0 + y], [nn, nn, nn, nn])
		var u := Vector3(0, t / 2.0, 0)
		_nelio(st, [a * r1 - u, b * r1 - u, b * r1 + u, a * r1 + u], [a, b, b, a])
		if r0 > 0.0:
			_nelio(st, [a * r0 - u, b * r0 - u, b * r0 + u, a * r0 + u], [-a, -b, -b, -a])
	_verkot[avain] = st.commit()
	return _verkot[avain]


## Filmikela (akseli Y, keskipiste origossa): kaksi puolaista laippaa ja filmipakka (taynna 0..1).
static func kela(r: float, taynna := 0.8, lev := 0.026, metalli := Color(0.66, 0.67, 0.69)) -> Node3D:
	var n := Node3D.new()
	n.name = "Kela"
	var m := K.rosteri(metalli)
	for s: float in [-1.0, 1.0]:
		var y := s * lev / 2.0
		S.osa(n, rengas(r * 0.88, r, 0.003), Vector3(0, y, 0), m)
		S.osa(n, rengas(0.008, r * 0.34, 0.003), Vector3(0, y, 0), m)
		for k in 5:
			var a := TAU * k / 5.0
			S.laatikko(n, Vector3(r * 0.62, 0.003, r * 0.17), Vector3(cos(a) * r * 0.6, y, -sin(a) * r * 0.6), m, Vector3(0, rad_to_deg(a), 0))
	S.osa(n, B.cyl(r * 0.3, r * 0.3, lev, 20), Vector3.ZERO, B.mat(Color(0.16, 0.16, 0.17)))
	if taynna > 0.0:
		S.osa(n, rengas(r * 0.3, lerpf(r * 0.34, r * 0.93, taynna), lev * 0.8), Vector3.ZERO, K.emali(Color(0.13, 0.085, 0.06)))
	S.osa(n, B.cyl(0.012, 0.012, lev + 0.03, 10), Vector3.ZERO, K.kromi())
	return n


## Filmipurkkien pino (pohja y = 0): kpl purkkia, r säde, nimilaput.
static func filmipurkit(kpl: int, r := 0.19, siemen := 1) -> Node3D:
	var n := Node3D.new()
	n.name = "Filmipurkit"
	var rng := RandomNumberGenerator.new()
	rng.seed = siemen
	var e := S.Era.new()
	for i in kpl:
		var c := Color(0.55, 0.56, 0.57).lerp(Color(0.42, 0.44, 0.4), rng.randf())
		var p := Vector3(rng.randf_range(-0.012, 0.012), 0.022 + i * 0.045, rng.randf_range(-0.012, 0.012))
		e.lierio(r, r, 0.042, p, c, Vector3.ZERO, 28)
		e.lierio(r + 0.004, r + 0.004, 0.016, p + Vector3(0, 0.012, 0), c.lightened(0.1), Vector3.ZERO, 28)
		var a := rng.randf_range(-20.0, 20.0)
		e.laatikko(Vector3(0.09, 0.022, 0.003), p + Vector3(sin(deg_to_rad(a)) * (r + 0.004), -0.008, cos(deg_to_rad(a)) * (r + 0.004)), Color(0.94, 0.91, 0.8), Vector3(0, a, 0))
	e.laatikko(Vector3(0.12, 0.002, 0.07), Vector3(0.02, kpl * 0.045 + 0.001, 0.03), Color(0.94, 0.91, 0.8), Vector3(0, 14, 0))
	e.valmis(n)
	return n


## Filminauha pisteestä toiseen (X-suunnassa leveä ohut nauha) erään.
static func nauha(e: S.Era, pts: Array, lev := 0.018, c := Color(0.14, 0.09, 0.06)) -> void:
	for i in pts.size() - 1:
		sauva(e, pts[i], pts[i + 1], lev, 0.0015, c)


## Valokeila linssistä kankaalle: läpikuultava lisäävä kartio, aluksi piilossa.
static func keila(p: Node3D, linssi: Vector3, kohde: Vector3, r: float, alpha: float) -> MeshInstance3D:
	var cm := CylinderMesh.new()
	cm.top_radius = 0.04
	cm.bottom_radius = r
	cm.height = linssi.distance_to(kohde)
	cm.cap_top = false
	cm.cap_bottom = false
	var bm := StandardMaterial3D.new()
	bm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	bm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	bm.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	bm.cull_mode = BaseMaterial3D.CULL_DISABLED
	bm.albedo_color = Color(1.0, 0.95, 0.8, alpha)
	var mi := MeshInstance3D.new()
	mi.mesh = cm
	mi.material_override = bm
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	p.add_child(mi)
	var y := (linssi - kohde).normalized()  # kartion kapea pää (+Y) linssiin
	var x := y.cross(Vector3.UP).normalized()
	mi.transform = Transform3D(Basis(x, y, x.cross(y)), (linssi + kohde) / 2.0)
	mi.visible = false
	return mi


## Katto, joka näkyy vain alhaalta (kävelykamera katsoo sen läpi): y-tasossa oleva pinta normaali alas.
static func alakatto(p: Node3D, koko: Vector2, pos: Vector3, mat: Material) -> MeshInstance3D:
	var pm := PlaneMesh.new()
	pm.size = koko
	pm.flip_faces = true
	var mi := MeshInstance3D.new()
	mi.mesh = pm
	mi.position = pos
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	p.add_child(mi)
	return mi
