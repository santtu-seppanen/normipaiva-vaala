extends RefCounted
## Pelaajan hupipäähineet (Looks.hat, ostetaan Kajaanin torin kirppispöydästä Aililta, vaihdetaan vaatekaapilla):
## kaljakypärä (kaksi tölkkiä ja letkut), kalahattu (ahven lippiksen läpi), foliohattu, Rambo-peruukki ja punainen
## otsanauha, sankkokypärät (keltainen ja punainen ämpäri silmäraolla), 12-päkin ritarikypärä ja Pappa-Tunturin sarvet
## (mopon ohjaustanko lippiksen päällä). Mitat lippiksen avaruudessa (Looks.CAP_OFFSET pääluun lepopaikasta, -Z eteen,
## kallon keskipiste Looks.CAP_C); kallon säteet mitataan hahmon omasta päästä (Looks._skull_grid).
## Esikuvat: käyttäjän kuvat (kaljakypärä Oktoberfest-ruuduilla, kalalippis) ja kuvaukset.

const B := preload("res://scripts/build.gd")
const Juomat := preload("res://scripts/juomat.gd")
const Kampaus := preload("res://scripts/kampaus.gd")
const Heilunta := preload("res://scripts/heilunta.gd")

## id -> nimi, hinta (mk), viesti päähän pantaessa, Ailin repliikki.
const LISTA := {
	"kaljakypara": {"nimi": "Kaljakypärä", "hinta": 25.0, "viesti": "Kaljakypärä päähän. Kädet vapaana, letku suussa.",
		"aili": "Poika toi sen Saksasta. Tölkit kuuluu kauppaan, mutta ne on lämpimiä."},
	"kala": {"nimi": "Kalahattu", "hinta": 15.0, "viesti": "Kalahattu päähän. Ahven meni lippiksestä läpi.",
		"aili": "Ukko osti sen kalamessuilta. Minä en sitä eteiseen enää huoli."},
	"folio": {"nimi": "Foliohattu", "hinta": 2.0, "viesti": "Foliohattu päähän. Nyt ei Radiolinja kuuntele.",
		"aili": "Siinä on kolme kerrosta. Naapurin Erkki teki, se ei luota mastoihin."},
	"rambo": {"nimi": "Rambo-peruukki", "hinta": 12.0, "viesti": "Rambo-peruukki ja punainen otsanauha. Yhden miehen armeija.",
		"aili": "Teatterin kassista sekin. Nauha kuuluu kauppaan."},
	"sankko_puuilo": {"nimi": "Puuilon sankkokypärä", "hinta": 5.0, "viesti": "Puuilon sankko päähän. Sankkopääritari on valmis.",
		"aili": "Silmäraon sahasi lapsenlapsi. Ei siihen enää vettä voi laittaa."},
	"sankko_tokmanni": {"nimi": "Tokmannin sankkokypärä", "hinta": 5.0, "viesti": "Tokmannin sankko päähän. Punainen ritari.",
		"aili": "Sama juttu, eri kauppa. Ne tappeli näillä pihalla."},
	"ritari12": {"nimi": "12-päkin ritarikypärä", "hinta": 8.0, "viesti": "12-päkin ritarikypärä päähän. Karhun ritarikunta.",
		"aili": "Tyhjä se on. Visiiri on leikattu mattoveitsellä."},
	"sarvet": {"nimi": "Pappa-Tunturin sarvet", "hinta": 20.0, "viesti": "Pappa-Tunturin sarvet päähän. Kahvat ja peili mukana.",
		"aili": "Hirvensarvia ei ollu, mutta mopon sarvet löyty. Peilistä näkee taakse."},
}
## Päähineet, joiden pohjana on tavallinen lippis (Looks.add_cap tekee lippiksen, lisa() koristeen).
const LIPPIS := {"kala": Color(0.07, 0.26, 0.14), "sarvet": Color(0.62, 0.07, 0.05)}

const KARHU_RED := Color(0.72, 0.06, 0.05)
const KARHU_GOLD := Color(0.86, 0.66, 0.2)
const CHROME := Color(0.86, 0.87, 0.9)


static func _L() -> GDScript:
	return load("res://scripts/looks.gd")


## Kallon ruudukko (Looks._skull_grid) ja mitat lippiksen avaruudessa. tuck = tukka painetaan päähineen alle.
static func _ctx(c: Node3D, tuck: bool) -> Dictionary:
	var L := _L()
	var sk: Skeleton3D = c.skeleton
	var rest: Transform3D = L._head_rest(c)
	var mb: Basis = (c.model.transform * sk.transform).basis
	var body: MeshInstance3D = L.vartalo(c)
	var key := "hatut/" + str(body.mesh.get_rid())
	if not L.Lukko.on(L._cap_cache, key):
		L.Lukko.aseta_verkolle(L._cap_cache, L._cap_omistajat, key, L._skull_grid(body.mesh, rest.origin, mb), [body.mesh])
	var g: Array = L.Lukko.hae(L._cap_cache, key)
	if tuck:
		L._tuck_hair(sk, body, g, rest.origin, mb)
	var cc: Vector3 = L.CAP_C
	var d := {"L": L, "g": g, "c": cc}
	d["rs"] = maxf(L._skull_r(g, PI * 0.5, 0.0), L._skull_r(g, -PI * 0.5, 0.0))  # sivulle
	d["rf"] = L._skull_r(g, 0.0, 0.0)  # eteen (otsa)
	d["rb"] = L._skull_r(g, PI, 0.0)  # taakse
	d["rt"] = L._skull_r(g, 0.0, PI * 0.5)  # ylös
	d["top"] = cc.y + float(d.rt)
	d["eye"] = cc.y - 0.035  # silmien korkeus (kallon keskipisteestä alas)
	d["mouth"] = Vector3(0.0, cc.y - 0.064, cc.z - float(d.rf) - 0.014)
	return d


## Kallon pinnan piste + väli m.
static func _sp(x: Dictionary, th: float, ps: float, m: float) -> Vector3:
	return (x.c as Vector3) + x.L._dir(th, ps) * (x.L._skull_r(x.g, th, ps) + m)


static func _attach(c: Node3D, n: Node3D) -> void:
	var L := _L()
	c.attach("Head", n, L.CAP_OFFSET + L.cap_delta(c))


static func _hash(a: float, b: float) -> float:
	return fposmod(sin(a * 12.9898 + b * 78.233) * 43758.5453, 1.0)


static func _mat(rough := 0.8, metal := 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.vertex_color_is_srgb = true
	m.roughness = rough
	m.metallic = metal
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	return m


static func _mi(parent: Node3D, mesh: Mesh, mat: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	parent.add_child(mi)
	return mi


## Nelikulmio a-b-c-d väreineen; kiertosuunta valitaan niin, että normaali osoittaa vihjeen puolelle.
static func _quad(st: SurfaceTool, a: Vector3, b: Vector3, cc: Vector3, d: Vector3, col: Color, hint: Vector3) -> void:
	var n := (b - a).cross(d - a)
	if n.length_squared() < 1e-14:
		n = (cc - b).cross(a - b)
	var order := [a, cc, b, a, d, cc]
	if n.dot(hint) < 0.0:
		order = [a, b, cc, a, cc, d]
	for v: Vector3 in order:
		st.set_color(col)
		st.add_vertex(v)


## Pinta ruudukkona: pos(u, v) (0..1), col(u, v) ruudun keskeltä, hint(p) ulkosuunta, skip(u, v) jättää ruudun pois.
static func _surf(st: SurfaceTool, nu: int, nv: int, pos: Callable, col: Callable, hint: Callable, skip := Callable()) -> void:
	for i in nu:
		for j in nv:
			var u0 := float(i) / nu
			var u1 := float(i + 1) / nu
			var v0 := float(j) / nv
			var v1 := float(j + 1) / nv
			var um := (u0 + u1) * 0.5
			var vm := (v0 + v1) * 0.5
			if skip.is_valid() and skip.call(um, vm):
				continue
			var a: Vector3 = pos.call(u0, v0)
			var b: Vector3 = pos.call(u1, v0)
			var cc: Vector3 = pos.call(u1, v1)
			var d: Vector3 = pos.call(u0, v1)
			_quad(st, a, b, cc, d, col.call(um, vm), hint.call((a + cc) * 0.5))


static func _commit(st: SurfaceTool, flat := false) -> ArrayMesh:
	if flat:
		st.set_smooth_group(-1)
	st.generate_normals()
	return st.commit()


static func _st(flat := false) -> SurfaceTool:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	if flat:
		st.set_smooth_group(-1)
	return st


## Putki pisteiden kautta (Catmull-Rom-pehmennys), umpipäät. Letkut, ohjaustanko, sangat.
static func putki(pts: Array, r: float, col: Color, seg := 8, sub := 6) -> ArrayMesh:
	var path: Array = []
	for i in pts.size() - 1:
		var p0: Vector3 = pts[maxi(i - 1, 0)]
		var p1: Vector3 = pts[i]
		var p2: Vector3 = pts[i + 1]
		var p3: Vector3 = pts[mini(i + 2, pts.size() - 1)]
		for k in sub:
			var t := float(k) / sub
			path.append(0.5 * ((2.0 * p1) + (-p0 + p2) * t + (2.0 * p0 - 5.0 * p1 + 4.0 * p2 - p3) * t * t + (-p0 + 3.0 * p1 - 3.0 * p2 + p3) * t * t * t))
	path.append(pts[pts.size() - 1])
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var nrm := Vector3.UP
	var rings: Array = []
	for i in path.size():
		var a: Vector3 = path[maxi(i - 1, 0)]
		var b: Vector3 = path[mini(i + 1, path.size() - 1)]
		var tan := (b - a).normalized()
		if absf(tan.dot(nrm)) > 0.95:
			nrm = Vector3.RIGHT if absf(tan.x) < 0.9 else Vector3.FORWARD
		nrm = (nrm - tan * nrm.dot(tan)).normalized()
		var bin := tan.cross(nrm)
		var ring: Array = []
		for k in seg:
			var an := TAU * k / seg
			ring.append((path[i] as Vector3) + (nrm * cos(an) + bin * sin(an)) * r)
		rings.append(ring)
	for i in rings.size() - 1:
		for k in seg:
			var k1 := (k + 1) % seg
			var a: Vector3 = rings[i][k]
			_quad(st, a, rings[i][k1], rings[i + 1][k1], rings[i + 1][k], col, a - (path[i] as Vector3))
	for e in [0, rings.size() - 1]:  # päädyt
		var cen: Vector3 = path[e]
		var out: Vector3 = (cen - (path[1 if e == 0 else path.size() - 2] as Vector3))
		for k in seg:
			_quad(st, cen, rings[e][k], rings[e][(k + 1) % seg], cen, col, out)
	st.generate_normals()
	return st.commit()


## Kirjaimet kaarelle tai suoralle: jokainen kirjain oma TextMesh (painettu teksti kaarevassa pinnassa).
## at(t) -> [paikka, ulkonormaali], t = 0..1 tekstin alusta loppuun.
static func teksti(parent: Node3D, txt: String, at: Callable, korkeus: float, col: Color) -> void:
	var font := B.sys_font(PackedStringArray(["Arial Black", "Impact", "Arial"]), 800)
	var mat := StandardMaterial3D.new()
	mat.albedo_color = col
	mat.roughness = 0.7
	for i in txt.length():
		var tm := TextMesh.new()
		tm.text = txt[i]
		tm.font = font
		tm.font_size = 64
		tm.pixel_size = korkeus / 64.0
		tm.depth = 0.0012
		var mi := MeshInstance3D.new()
		mi.mesh = tm
		mi.material_override = mat
		parent.add_child(mi)
		var r: Array = at.call((i + 0.5) / txt.length())
		var n: Vector3 = (r[1] as Vector3).normalized()
		var right := Vector3.UP.cross(n).normalized()
		mi.transform = Transform3D(Basis(right, n.cross(right), n), (r[0] as Vector3) + n * 0.0008)


## Looks.add_cap kutsuu: koko päähine (ei lippispohjaa).
static func add(c: Node3D, id: String) -> void:
	match id:
		"kaljakypara":
			_kaljakypara(c)
		"folio":
			_folio(c)
		"rambo":
			_rambo(c)
		"sankko_puuilo":
			_sankko(c, Color(0.96, 0.78, 0.06), Color(0.8, 0.08, 0.06), "PUUILO")
		"sankko_tokmanni":
			_sankko(c, Color(0.8, 0.08, 0.07), Color(0.96, 0.96, 0.94), "TOKMANNI")
		"ritari12":
			_ritari12(c)


## Lippiksen päälle tuleva koriste (kala, sarvet).
static func lisa(c: Node3D, id: String) -> void:
	match id:
		"kala":
			_kala(c)
		"sarvet":
			_sarvet(c)


# --- Kaljakypärä -----------------------------------------------------------------------------------------------------

## Kova muovikypärä sinivalkoisilla vinoruuduilla (esikuvan Oktoberfest-kuosi, ei vaakunaa), lyhyt lippa, sivuilla
## mustat tölkkitelineet ja niissä Karhu-tölkit, päältä kulkee musta kiinnitysvanne. Tölkeistä kirkkaat letkut ylös
## T-liittimeen laelle ja siitä yksi letku kasvojen edestä suuhun.
static func _kaljakypara(c: Node3D) -> void:
	var x := _ctx(c, true)
	var cc: Vector3 = x.c
	var a: float = x.rs + 0.02
	var b: float = x.rt + 0.022
	var cz: float = (x.rf + x.rb) * 0.5 + 0.02
	var ce := cc + Vector3(0, 0, (x.rb - x.rf) * 0.5)
	var rim_y := func(th: float) -> float: return lerpf(0.004, -0.04, (1.0 - cos(th)) * 0.5)
	var dome := func(th: float, ps: float) -> Vector3:
		return ce + Vector3(a * sin(th) * cos(ps), b * sin(ps), -cz * cos(th) * cos(ps))
	var rim_ps := func(th: float) -> float: return asin(clampf((float(rim_y.call(th)) - ce.y) / b, -0.9, 0.9))
	var n := Node3D.new()
	var st := _st()
	var white := Color.WHITE
	_surf(st, 48, 14, func(u: float, v: float) -> Vector3:
		var th := TAU * u
		return dome.call(th, lerpf(rim_ps.call(th), PI * 0.5, v)),
		func(_u: float, _v: float) -> Color: return white, func(p: Vector3) -> Vector3: return p - ce)
	# Lippa: kova, lyhyt, hieman alaspäin.
	var span := deg_to_rad(62.0)
	_surf(st, 20, 4, func(u: float, v: float) -> Vector3:
		var th := lerpf(-span, span, u)
		var p0: Vector3 = dome.call(th, rim_ps.call(th))
		var w := cos((u - 0.5) * PI)
		var out := Vector3(sin(th), 0, -cos(th))
		return p0 + (Vector3(0, 0, -1) * 0.062 * w + out * 0.012) * v + Vector3(0, -0.02 * v * v * w - 0.003 * v, 0),
		func(_u: float, _v: float) -> Color: return white, func(_p: Vector3) -> Vector3: return Vector3.UP)
	var kuosi := B.shader_mat("res://shaders/kaljakypara.gdshader", {"keski": ce})
	_mi(n, _commit(st), kuosi)
	# Musta vanne laen yli telineestä telineeseen ja reunanauha.
	var musta := Color(0.04, 0.04, 0.045)
	var sb := _st()
	_surf(sb, 3, 24, func(u: float, v: float) -> Vector3:
		var ps := lerpf(float(rim_ps.call(PI * 0.5)) - 0.1, PI - float(rim_ps.call(PI * 0.5)) + 0.1, v)
		var p := ce + Vector3((a + 0.003) * cos(ps), (b + 0.003) * sin(ps), 0)
		return p + Vector3(0, 0, lerpf(-0.016, 0.016, u)),
		func(_u: float, _v: float) -> Color: return musta, func(p: Vector3) -> Vector3: return p - ce)
	_mi(n, _commit(sb), _mat(0.5))
	var can_y: float = ce.y - 0.012
	var tm := StandardMaterial3D.new()
	tm.albedo_color = Color(0.9, 0.95, 1.0, 0.42)
	tm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	tm.roughness = 0.08
	tm.cull_mode = BaseMaterial3D.CULL_DISABLED
	var top := Vector3(0, ce.y + b + 0.012, ce.z - 0.02)  # T-liitin laella
	for s: float in [-1.0, 1.0]:
		var hx: float = s * (a + 0.043)
		# Teline: pystylevy kypärän kyljessä, rengas ja pohjalippa.
		B.mesh(n, B.boxm(Vector3(0.006, 0.075, 0.04)), Vector3(s * (a + 0.004), can_y - 0.01, ce.z), musta)
		B.mesh(n, B.cyl(0.039, 0.039, 0.026, 20), Vector3(hx, can_y, ce.z), musta)
		B.mesh(n, B.boxm(Vector3(0.05, 0.005, 0.04)), Vector3(s * (a + 0.028), can_y - 0.05, ce.z), musta)
		# Avattu Kontio-tölkki, etiketti eteenpäin.
		var cy := can_y + 0.012
		var can := Juomat.tee("tolkki:kontio", {"auki": true, "seg": 40})
		can.transform = Juomat.pysty(Vector3(hx, cy - Juomat.korkeus("tolkki") * 0.5, ce.z), PI)  # etiketti eteen (-Z)
		n.add_child(can)
		# Letku tölkin päältä kaarena ylös T-liittimeen.
		var ctop := Vector3(hx, cy + 0.052, ce.z)
		_mi(n, putki([ctop, ctop + Vector3(s * 0.012, 0.05, -0.005), Vector3(s * (a + 0.02), top.y + 0.03, ce.z - 0.012),
			Vector3(s * a * 0.55, top.y + 0.028, top.z), top + Vector3(s * 0.016, 0, 0)], 0.0048, Color.WHITE), tm)
	var t_liitin := B.mesh(n, B.cyl(0.0065, 0.0065, 0.04, 10), top, musta)
	t_liitin.rotation.z = PI * 0.5
	B.mesh(n, B.cyl(0.0065, 0.0065, 0.016, 10), top + Vector3(0, 0, -0.008), musta).rotation.x = PI * 0.5
	# Juomaletku: T-liittimestä eteen lipan yli, kaarena kasvojen sivusta suuhun.
	var m: Vector3 = x.mouth
	_mi(n, putki([top + Vector3(0, 0, -0.014), Vector3(0.012, top.y - 0.012, ce.z - cz * 0.75), Vector3(0.045, ce.y + 0.03, ce.z - cz - 0.085),
		Vector3(0.058, m.y + 0.06, m.z - 0.05), Vector3(0.03, m.y + 0.006, m.z - 0.03), m + Vector3(0.002, 0, 0.004)], 0.0048, Color.WHITE), tm)
	_attach(c, n)


# --- Foliohattu ------------------------------------------------------------------------------------------------------

## Rypistetty alumiinifolio: kallonmyötäinen kupu, joka nousee laella kierteiseksi huipuksi; reuna on repaleinen.
## Tasavarjostus (jokainen kolmio oma tahkonsa) tekee rypyt.
static func _folio(c: Node3D) -> void:
	var x := _ctx(c, true)
	var cc: Vector3 = x.c
	var nt := 30
	var np := 11
	var pt := func(i: int, j: int) -> Vector3:
		i = i % nt
		var th := TAU * i / nt
		var rim := deg_to_rad(-6.0 - 16.0 * (1.0 - cos(th)) * 0.5 + (_hash(i, 3.0) - 0.5) * 14.0)
		var v := float(j) / np
		var ps := lerpf(rim, PI * 0.5, v)
		var p := _sp(x, th, ps, 0.012 + (0.0 if j == np else (_hash(i, j) - 0.3) * 0.014))
		var pk := smoothstep(0.55, 1.0, v)
		p.y += 0.085 * pk * pk
		var tw := pk * 1.6
		var q := Vector2(p.x - cc.x, p.z - cc.z).rotated(tw) * lerpf(1.0, 0.55, pk)
		return Vector3(cc.x + q.x + 0.018 * pk, p.y, cc.z + q.y + 0.01 * pk)
	var st := _st(true)
	for i in nt:
		for j in np:
			var a: Vector3 = pt.call(i, j)
			var sh := 0.78 + 0.22 * _hash(i * 1.7, j * 2.3)
			_quad(st, a, pt.call(i + 1, j), pt.call(i + 1, j + 1), pt.call(i, j + 1), Color(sh, sh, sh * 1.02), a - cc)
	var n := Node3D.new()
	var m := _mat(0.24, 1.0)
	_mi(n, _commit(st, true), m)
	_attach(c, n)


# --- Rambo-peruukki --------------------------------------------------------------------------------------------------

## Musta, pitkä ja pörröinen peruukki (kampaus.gd tyyli "rambo" hahmon omasta pitkän tukan mallista) ja punainen
## otsanauha, joka kiristää tukan päätä vasten. Nauhan solmun päät roikkuvat takana oikealla.
const NAUHA_H := 0.034  # nauhan korkeus
const NAUHA_ETU := 0.012  # nauhan keskikorkeus otsalla (lippiksen avaruus)
const NAUHA_TAKA := -0.022


static func _rambo(c: Node3D) -> void:
	var L := _L()
	var sk: Skeleton3D = c.skeleton
	var peruukki: MeshInstance3D = null
	for n in sk.get_children():  # oma tukka jää peruukin alle piiloon
		if n is MeshInstance3D:
			var nm := String(n.name).trim_prefix("Human_")
			if nm == "long01":
				peruukki = n
			elif nm.begins_with("short") or nm.begins_with("bob") or nm.begins_with("ponytail") or nm.begins_with("braid") or nm.begins_with("afro"):
				n.visible = false
	if peruukki != null:
		peruukki.visible = true
		c._mpfb_hair(peruukki, Color(0.07, 0.055, 0.05))
		Kampaus.pue(c, "rambo")
		c.heilunta = Heilunta.liita(c)
	var rest: Transform3D = L._head_rest(c)
	var mb: Basis = (c.model.transform * sk.transform).basis
	var cc: Vector3 = L.CAP_C
	var ny := func(th: float) -> float: return lerpf(NAUHA_ETU, NAUHA_TAKA, (1.0 - cos(th)) * 0.5)
	var verkot: Array = [(L.vartalo(c) as MeshInstance3D).mesh]
	if peruukki != null:
		verkot.append(peruukki.mesh)
	# Säde mitataan tukan ja otsan pinnasta viidellä korkeudella: tukka levenee alaspäin ja on kuhmuinen, joten suora rengas
	# joko jäisi yläreunastaan irti tai painuisi tukan sisään.
	var tasot: Array = []
	for k in 5:
		tasot.append((k / 4.0 - 0.5) * NAUHA_H)
	var kehat := _kehat(verkot, func(p: Vector3) -> Vector3: return mb * (p - rest.origin) - L.CAP_OFFSET - cc, func(th: float) -> float: return float(ny.call(th)) - cc.y, tasot)
	var red := Color(0.72, 0.035, 0.04)
	# Kangas: kiristetty nauha, jossa poimut kulkevat vinosti; reunat painuvat tukkaan.
	var pinta := func(u: float, v: float) -> Vector3:
		var th := TAU * u
		var a := fposmod(u, 1.0) * KEHA_N
		var h := clampf(v, 0.0, 1.0) * 4.0
		var i := int(a) % KEHA_N
		var j := mini(int(h), 3)
		var ala := lerpf(kehat[j][i], kehat[j][(i + 1) % KEHA_N], a - floorf(a))
		var yla := lerpf(kehat[j + 1][i], kehat[j + 1][(i + 1) % KEHA_N], a - floorf(a))
		var reuna := 1.0 - pow(absf(v * 2.0 - 1.0), 4.0)
		var r := lerpf(ala, yla, h - j) + 0.0012 + 0.0026 * reuna + 0.0007 * sin(v * 14.0 + th * 5.0) * reuna
		return Vector3(cc.x + sin(th) * r, float(ny.call(th)) + (v - 0.5) * NAUHA_H, cc.z - cos(th) * r)
	var n := Node3D.new()
	var sb := _st()
	_surf(sb, 96, 10, pinta, func(_u: float, v: float) -> Color: return red.darkened(0.1 * absf(v * 2.0 - 1.0)),
		func(p: Vector3) -> Vector3: return Vector3(p.x - cc.x, 0, p.z - cc.z))
	# Solmu ja kaksi roikkuvaa päätä: kapeat solmusta, levenevät, latva vinoon leikattu.
	var kth := deg_to_rad(158.0)
	var k0: Vector3 = pinta.call(kth / TAU, 0.5)
	var out := Vector3(sin(kth), 0, -cos(kth))
	var side := Vector3.UP.cross(out)
	for s: float in [-1.0, 1.0]:
		var pit := 0.2 if s < 0.0 else 0.165
		_surf(sb, 4, 14, func(u: float, v: float) -> Vector3:
			var w := lerpf(0.006, 0.016, smoothstep(0.0, 0.35, v))
			var x := (u - 0.5) * 2.0
			var p := k0 + out * (0.008 + 0.018 * sin(minf(v * 5.0, PI * 0.5)) + 0.004 * sin(v * 7.0 + s) + 0.022 * v * v) + side * (s * (0.006 + 0.03 * v) + x * w)
			p += out * 0.0035 * cos(x * 2.4 + v * 3.0)  # kangas kaartuu ja aaltoilee
			return p + Vector3(0, -pit * v * (1.0 + 0.08 * x * s) - 0.004, 0),
			func(_u: float, v: float) -> Color: return red.darkened(0.12 * v), func(_p: Vector3) -> Vector3: return out)
	_mi(n, _commit(sb), _mat(0.9))
	var solmu := B.mesh(n, B.sphere(0.011, 12), k0 + out * 0.007, red.darkened(0.08))
	solmu.scale = Vector3(1.25, 1.1, 0.8)
	_attach(c, n)


const KEHA_N := 96

## Verkkojen suurin säde pystyakselin ympäri annetuilla tasoilla: [taso][kulma] (m). Kolmiot leikataan tason kanssa, joten myös
## harvan tukkaverkon kuhmut pisteiden välissä tulevat mukaan. siirto vie verkon pisteen pään keskikohdan suhteen, y0(kulma) on
## nauhan keskikorkeus siinä avaruudessa ja tasot sen eroja.
static func _kehat(verkot: Array, siirto: Callable, y0: Callable, tasot: Array) -> Array:
	var out: Array = []
	for t in tasot:
		var rivi := PackedFloat32Array()
		rivi.resize(KEHA_N)
		out.append(rivi)
	var yla: float = tasot.max() + 0.001
	var ala: float = tasot.min() - 0.001
	for m: Mesh in verkot:
		for si in m.get_surface_count():
			var arr := m.surface_get_arrays(si)
			var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
			var idx: PackedInt32Array = arr[Mesh.ARRAY_INDEX] if arr[Mesh.ARRAY_INDEX] != null else PackedInt32Array(range(v.size()))
			var q := PackedVector3Array()
			var f := PackedFloat32Array()
			q.resize(v.size())
			f.resize(v.size())
			for i in v.size():
				q[i] = siirto.call(v[i])
				f[i] = q[i].y - float(y0.call(atan2(q[i].x, -q[i].z)))
			for t in range(0, idx.size(), 3):
				var kolmio := [idx[t], idx[t + 1], idx[t + 2]]
				var f0 := f[kolmio[0]]
				var f1 := f[kolmio[1]]
				var f2 := f[kolmio[2]]
				if maxf(f0, maxf(f1, f2)) < ala or minf(f0, minf(f1, f2)) > yla:
					continue
				for k in tasot.size():
					var paat: Array[Vector3] = []
					for e in 3:
						var i0: int = kolmio[e]
						var i1: int = kolmio[(e + 1) % 3]
						var d0 := f[i0] - float(tasot[k])
						var d1 := f[i1] - float(tasot[k])
						if (d0 < 0.0) != (d1 < 0.0):
							paat.append(q[i0].lerp(q[i1], d0 / (d0 - d1)))
					if paat.size() < 2:
						continue
					for n in 5:
						var p := paat[0].lerp(paat[1], n / 4.0)
						var r := Vector2(p.x, p.z).length()
						if r > 0.03 and r < 0.16:
							var i := int(fposmod(atan2(p.x, -p.z), TAU) / TAU * KEHA_N) % KEHA_N
							out[k][i] = maxf(out[k][i], r)
	for k in out.size():
		var rivi: PackedFloat32Array = out[k]
		for kierros in 6:  # aukot naapureista
			for i in KEHA_N:
				if rivi[i] == 0.0:
					rivi[i] = maxf(rivi[(i + 1) % KEHA_N], rivi[(i + KEHA_N - 1) % KEHA_N])
		var iso := PackedFloat32Array()
		for i in KEHA_N:
			iso.append(maxf(rivi[i], maxf(rivi[(i + 1) % KEHA_N], rivi[(i + KEHA_N - 1) % KEHA_N])))
		for i in KEHA_N:
			rivi[i] = (iso[i] * 2.0 + iso[(i + 1) % KEHA_N] + iso[(i + KEHA_N - 1) % KEHA_N]) / 4.0
		out[k] = rivi
	return out


## Koko pään peittävä hattu: pitkä tukka ei mahdu sisään vaan tulisi seinien läpi, joten se jää piiloon.
static func _pitka_piiloon(c: Node3D) -> void:
	for n in (c.skeleton as Skeleton3D).get_children():
		if n is MeshInstance3D:
			var nm := String(n.name).trim_prefix("Human_")
			if nm.begins_with("long") or nm.begins_with("ponytail") or nm.begins_with("braid") or nm.begins_with("bob") or nm.begins_with("afro"):
				n.visible = false


# --- Sankkokypärä ----------------------------------------------------------------------------------------------------

## Muoviämpäri ylösalaisin päässä: pohja ylhäällä, suuaukko kaulan korkeudella, edessä sahattu silmärako ja sen alla
## hengitysreiät. Sisäpinta on tummempi oma kuorensa. Kyljessä kaupan nimi painokirjaimin, sangan korvakkeet sivuilla
## (sanka on irrotettu: se osuisi rintaan).
static func _sankko(c: Node3D, col: Color, txt_col: Color, txt: String) -> void:
	_pitka_piiloon(c)
	var x := _ctx(c, false)
	var cc: Vector3 = x.c
	var ax := Vector3(cc.x, 0, cc.z - 0.014)  # ämpärin akseli hieman edessä (nenä mahtuu)
	var y1: float = x.top + 0.012  # pohja (ylhäällä)
	var h := 0.265
	var y0 := y1 - h
	var r1 := 0.106
	var r0 := 0.142
	var eye: float = x.eye
	# Paksu tukka on pohjan kohdalta sankoa leveämpi: sankoa siirretään taakse (enintään 8 mm, nenä mahtuu) ja levennetään loppu.
	var L := _L()
	var kallo: Transform3D = L._head_rest(c)
	var mb: Basis = (c.model.transform * (c.skeleton as Skeleton3D).transform).basis
	var paa: Array = [(L.vartalo(c) as MeshInstance3D).mesh]  # kasvot mukana: nenä ei tule etuseinän läpi
	for lapsi in (c.skeleton as Skeleton3D).get_children():
		if lapsi is MeshInstance3D and lapsi.visible and String(lapsi.name).trim_prefix("Human_").begins_with("short"):
			paa.append((lapsi as MeshInstance3D).mesh)
	var tasot: Array = []
	for k in 9:
		tasot.append(lerpf(eye - 0.05, y1 - 0.006, k / 8.0))
	for kierros in 2:
		var kehat := _kehat(paa, func(p: Vector3) -> Vector3: return mb * (p - kallo.origin) - L.CAP_OFFSET - ax, func(_th: float) -> float: return 0.0, tasot)
		var taka := 0.0
		var muu := 0.0
		for k in tasot.size():
			for i in KEHA_N:
				var yli: float = kehat[k][i] + 0.007 - lerpf(r0, r1, (float(tasot[k]) - y0) / h)
				if absf(angle_difference(TAU * i / KEHA_N, PI)) < 1.0:
					taka = maxf(taka, yli)
				muu = maxf(muu, yli)
		if kierros == 0:
			ax.z += clampf(taka, 0.0, 0.008)
		else:
			r1 += clampf(muu, 0.0, 0.03)
			r0 += clampf(muu, 0.0, 0.03)
	var rad := func(y: float) -> float: return lerpf(r0, r1, (y - y0) / h)
	var wall := func(th: float, y: float, m: float) -> Vector3:
		var r: float = float(rad.call(y)) + m
		return Vector3(ax.x + sin(th) * r, y, ax.z - cos(th) * r)
	var nt := 48
	var ys := [y0, y0 + 0.012, eye - 0.07, eye - 0.016, eye + 0.017, y1 - 0.05, y1 - 0.012, y1]
	var slit := deg_to_rad(40.0)
	var n := Node3D.new()
	for kuori in 2:
		var m := 0.0 if kuori == 0 else -0.0035
		var kc := col if kuori == 0 else col.darkened(0.45)
		var st := _st()
		for i in nt:
			var t0 := TAU * i / nt - PI
			var t1 := TAU * (i + 1) / nt - PI
			var tm := (t0 + t1) * 0.5
			for j in ys.size() - 1:
				if j == 3 and absf(tm) < slit:
					continue  # silmärako
				var a: Vector3 = wall.call(t0, ys[j], m)
				var k := kc.lightened(0.06) if (kuori == 0 and (j == 0 or j == 6)) else kc  # reunan ja pohjan vahvikerenkaat
				_quad(st, a, wall.call(t1, ys[j], m), wall.call(t1, ys[j + 1], m), wall.call(t0, ys[j + 1], m), k,
					Vector3(sin(tm), 0, -cos(tm)) * (1.0 if kuori == 0 else -1.0))
			# pohja (kansi ylhäällä)
			var o := Vector3(ax.x, y1 + m, ax.z)
			var p0: Vector3 = wall.call(t0, y1, m)
			var p1: Vector3 = wall.call(t1, y1, m)
			p0.y = y1 + m
			p1.y = y1 + m
			_quad(st, o, p0, p1, o, kc.lightened(0.04) if kuori == 0 else kc, Vector3.UP if kuori == 0 else Vector3.DOWN)
		if kuori == 0:
			# Raon ja suuaukon reunat: seinämän paksuus näkyviin.
			for e: Array in [[eye - 0.016, Vector3.UP], [eye + 0.017, Vector3.DOWN]]:
				for i in 16:
					var t0 := lerpf(-slit, slit, i / 16.0)
					var t1 := lerpf(-slit, slit, (i + 1) / 16.0)
					_quad(st, wall.call(t0, e[0], 0.0), wall.call(t1, e[0], 0.0), wall.call(t1, e[0], -0.0035), wall.call(t0, e[0], -0.0035),
						col.darkened(0.25), e[1])
			for s: float in [-1.0, 1.0]:
				var ts: float = s * slit
				_quad(st, wall.call(ts, eye - 0.016, 0.0), wall.call(ts, eye + 0.017, 0.0), wall.call(ts, eye + 0.017, -0.0035),
					wall.call(ts, eye - 0.016, -0.0035), col.darkened(0.25), Vector3(-s, 0, 0))
		var mm := _mat(0.42)
		_mi(n, _commit(st), mm)
	# Suuaukon paksunnettu reuna ja pohjan kanta.
	var ring: Array = []
	var ring2: Array = []
	for i in 25:
		var th := TAU * i / 24.0
		ring.append(wall.call(th, y0, 0.002))
		ring2.append(wall.call(th, y1 - 0.004, 0.001))
	_mi(n, putki(ring, 0.0045, col.lightened(0.05), 6, 1), _mat(0.42))
	_mi(n, putki(ring2, 0.003, col.lightened(0.05), 6, 1), _mat(0.42))
	# Hengitysreiät: tummat nastat kolmessa rivissä raon alla.
	for row in 3:
		for k in 5 - row % 2:
			var th := deg_to_rad((k - (4 - row % 2) * 0.5) * 9.0)
			var y := eye - 0.04 - row * 0.014
			var d := B.mesh(n, B.cyl(0.0032, 0.0032, 0.002, 8), wall.call(th, y, 0.0003), Color(0.03, 0.03, 0.03))
			d.rotation = Vector3(PI * 0.5, -th, 0)
	# Sangan korvakkeet.
	for s: float in [-1.0, 1.0]:
		var lp: Vector3 = wall.call(s * PI * 0.5, y0 + 0.03, 0.004)
		B.mesh(n, B.boxm(Vector3(0.008, 0.022, 0.02)), lp, col.darkened(0.1))
		B.mesh(n, B.cyl(0.004, 0.004, 0.012, 8), lp + Vector3(s * 0.004, 0, 0), Color(0.75, 0.76, 0.78)).rotation.z = PI * 0.5
	# Kaupan nimi kyljessä raon yläpuolella.
	var ty: float = (eye + 0.017 + y1 - 0.05) * 0.5 + 0.004
	var kaari := deg_to_rad(8.5 * txt.length())
	teksti(n, txt, func(t: float) -> Array:
		var th := lerpf(kaari, -kaari, t)  # edestä katsottuna vasemmalta oikealle = +X:stä -X:ään
		var out := Vector3(sin(th), 0.13, -cos(th)).normalized()
		return [wall.call(th, ty, 0.0), out], 0.03, txt_col)
	_attach(c, n)


# --- 12-päkin ritarikypärä -------------------------------------------------------------------------------------------

## Karhun 12 pullon pahvilaatikko pään yli: musta kartonki kultaisilla ja punaisilla raidoilla, edessä mattoveitsellä
## leikattu T-visiiri (silmärako ja nenärako), sisäpinta ruskeaa pahvia. Laella punainen pahvinen harja edestä taakse.
static func _ritari12(c: Node3D) -> void:
	_pitka_piiloon(c)
	var x := _ctx(c, false)
	var cc: Vector3 = x.c
	var hw := 0.102
	var zf: float = cc.z - 0.014 - 0.132  # etuseinä
	var zb: float = cc.z - 0.014 + 0.132
	var y1: float = x.top + 0.032  # tukka mahtuu kannen alle
	var y0 := y1 - 0.252
	var eye: float = x.eye
	var musta := Color(0.055, 0.055, 0.06)
	var pahvi := Color(0.6, 0.45, 0.28)
	var vari := func(y: float) -> Color:
		var t := (y - y0) / (y1 - y0)
		if t > 0.86 or t < 0.1:
			return KARHU_GOLD
		if t > 0.8 or t < 0.15:
			return KARHU_RED
		return musta
	var n := Node3D.new()
	for kuori in 2:
		var m := 0.0 if kuori == 0 else 0.005
		var sg := 1.0 if kuori == 0 else -1.0
		var st := _st(true)
		var ys := [y0, y0 + 0.024, y0 + 0.036, y0 + 0.05, eye - 0.014, eye + 0.016, y0 + 0.189, y0 + 0.203, y1]
		var xs := [-hw, -0.074, -0.013, 0.013, 0.074, hw]
		for j in ys.size() - 1:
			var ym: float = (ys[j] + ys[j + 1]) * 0.5
			var k: Color = vari.call(ym) if kuori == 0 else pahvi
			# Etuseinä: ruudut, joista visiirin aukot jäävät pois.
			for i in xs.size() - 1:
				var silma: bool = j == 4 and i >= 1 and i <= 3
				var nena: bool = i == 2 and j >= 3 and j <= 3
				if silma or nena:
					continue
				_quad(st, Vector3(xs[i], ys[j], zf + m), Vector3(xs[i + 1], ys[j], zf + m), Vector3(xs[i + 1], ys[j + 1], zf + m),
					Vector3(xs[i], ys[j + 1], zf + m), k, Vector3(0, 0, -sg))
			_quad(st, Vector3(-hw, ys[j], zb - m), Vector3(hw, ys[j], zb - m), Vector3(hw, ys[j + 1], zb - m), Vector3(-hw, ys[j + 1], zb - m),
				k, Vector3(0, 0, sg))
			for s: float in [-1.0, 1.0]:
				var sx: float = s * (hw - m)
				_quad(st, Vector3(sx, ys[j], zf), Vector3(sx, ys[j], zb), Vector3(sx, ys[j + 1], zb), Vector3(sx, ys[j + 1], zf), k, Vector3(s * sg, 0, 0))
		_quad(st, Vector3(-hw, y1 - m * 2.0, zf), Vector3(hw, y1 - m * 2.0, zf), Vector3(hw, y1 - m * 2.0, zb), Vector3(-hw, y1 - m * 2.0, zb),
			musta if kuori == 0 else pahvi, Vector3(0, sg, 0))
		_mi(n, _commit(st, true), _mat(0.88))
	# Leikkausreunat: ruskea pahvin paksuus aukkojen ympärillä.
	var kehys := func(xa: float, xb: float, ya: float, yb: float) -> void:
		var t := 0.004
		for e: Array in [[Vector3(xa, ya, 0), Vector3(xb, ya, 0)], [Vector3(xa, yb, 0), Vector3(xb, yb, 0)],
				[Vector3(xa, ya, 0), Vector3(xa, yb, 0)], [Vector3(xb, ya, 0), Vector3(xb, yb, 0)]]:
			var a: Vector3 = e[0]
			var b: Vector3 = e[1]
			var mid := (a + b) * 0.5
			var size := Vector3(absf(b.x - a.x) + 0.002, absf(b.y - a.y) + 0.002, t)
			size.x = maxf(size.x, 0.002)
			size.y = maxf(size.y, 0.002)
			B.mesh(n, B.boxm(size), Vector3(mid.x, mid.y, zf + t * 0.5), pahvi.lightened(0.1))
	kehys.call(-0.074, 0.074, eye - 0.014, eye + 0.016)
	kehys.call(-0.013, 0.013, y0 + 0.05, eye - 0.014)
	# Painatus: KARHU kyljissä ja otsalla, 12 takana.
	teksti(n, "KARHU", func(t: float) -> Array: return [Vector3(lerpf(0.072, -0.072, t), eye + 0.045, zf), Vector3(0, 0, -1)], 0.036, KARHU_GOLD)
	for s: float in [-1.0, 1.0]:
		teksti(n, "KARHU", func(t: float) -> Array:
			return [Vector3(s * hw, (y0 + y1) * 0.5, lerpf(zf + 0.03, zb - 0.03, t if s < 0 else 1.0 - t)), Vector3(s, 0, 0)], 0.055, KARHU_GOLD)
	teksti(n, "12", func(t: float) -> Array: return [Vector3(lerpf(-0.04, 0.04, t), (y0 + y1) * 0.5, zb), Vector3(0, 0, 1)], 0.09, KARHU_GOLD)
	# Harja: punainen pahviliuska laella, kaari edestä taakse, hampaat yläreunassa.
	var sh := _st(true)
	var nk := 12
	for i in nk:
		var u0 := float(i) / nk
		var u1 := float(i + 1) / nk
		var z0 := lerpf(zf + 0.02, zb - 0.02, u0)
		var z1 := lerpf(zf + 0.02, zb - 0.02, u1)
		var h0 := 0.03 + 0.045 * sin(u0 * PI) + (0.012 if i % 2 == 0 else 0.0)
		var h1 := 0.03 + 0.045 * sin(u1 * PI) + (0.012 if i % 2 == 0 else 0.0)
		for s: float in [-1.0, 1.0]:
			_quad(sh, Vector3(s * 0.003, y1, z0), Vector3(s * 0.003, y1, z1), Vector3(s * 0.003, y1 + h1, z1), Vector3(s * 0.003, y1 + h0, z0),
				KARHU_RED, Vector3(s, 0, 0))
		_quad(sh, Vector3(-0.003, y1 + h0, z0), Vector3(0.003, y1 + h0, z0), Vector3(0.003, y1 + h1, z1), Vector3(-0.003, y1 + h1, z1),
			KARHU_RED.lightened(0.1), Vector3.UP)
	_mi(n, _commit(sh, true), _mat(0.85))
	_attach(c, n)


# --- Kalahattu -------------------------------------------------------------------------------------------------------

## Ahven vihreän lippiksen läpi: pää ja etuevät tulevat ulos edestä vasemmalta, pyrstö takaa oikealta. Kaksi umpinaista
## kappaletta (pääpuoli ja pyrstöpuoli), joilla kummallakin oma päätypinta lippiksen sisällä. Oliivinvihreä selkä,
## tummat poikkiraidat, vaalea vatsa, punaoranssit evät, keltainen silmä.
static func _kala(c: Node3D) -> void:
	var x := _ctx(c, false)
	var cc: Vector3 = x.c
	var mid := cc + Vector3(0, x.rt * 0.5, 0.0)
	var yaw := deg_to_rad(-38.0)
	var d := Vector3(sin(yaw), -0.1, -cos(yaw)).normalized()  # pyrstöstä päähän
	var w := d.cross(Vector3.UP).normalized()  # kalan kylki
	var up := w.cross(d).normalized()
	var pit := 0.46  # kuonosta pyrstön tyveen
	var ry := func(t: float) -> float: return 0.006 + 0.043 * pow(sin(PI * pow(clampf(t, 0.0, 1.0), 0.62)), 0.85)
	var ax := func(t: float) -> Vector3: return mid + d * (0.5 - t) * pit
	var selka := Color(0.27, 0.34, 0.13)
	var vatsa := Color(0.9, 0.88, 0.66)
	var eva := Color(0.92, 0.33, 0.08)
	var n := Node3D.new()
	var st := _st()
	var body := func(t: float, an: float) -> Vector3:
		var r: float = ry.call(t)
		return (ax.call(t) as Vector3) + up * (cos(an) * r) + w * (sin(an) * r * 0.5)
	var vari := func(t: float, an: float) -> Color:
		var k := (cos(an) + 1.0) * 0.5  # 1 selkä, 0 vatsa
		var col := vatsa.lerp(selka, smoothstep(0.25, 0.6, k))
		if k > 0.38 and t > 0.2 and sin(t * 48.0) > 0.35:
			col = col.darkened(0.55)
		return col
	for osa: Array in [[0.03, 0.34], [0.66, 1.0]]:
		var t0: float = osa[0]
		var t1: float = osa[1]
		_surf(st, 14, 20, func(u: float, v: float) -> Vector3: return body.call(lerpf(t0, t1, u), TAU * v),
			func(u: float, v: float) -> Color: return vari.call(lerpf(t0, t1, u), TAU * (v + 0.0)),
			func(p: Vector3) -> Vector3:
				var s := (p - mid).dot(d)
				return p - (mid + d * s))
		for e: Array in [[t0, d], [t1, -d]]:  # päätypinnat
			var ce: Vector3 = ax.call(e[0])
			for k in 20:
				_quad(st, ce, body.call(e[0], TAU * k / 20.0), body.call(e[0], TAU * (k + 1) / 20.0), ce,
					Color(0.5, 0.12, 0.1) if e[0] < 0.1 else selka.darkened(0.3), e[1])
	_mi(n, _commit(st), _mat(0.45))
	# Evät: ohuet kaksipuoliset levyt.
	var sf := _st(true)
	var fin := func(pts: Array, col: Color) -> void:
		for i in range(1, pts.size() - 1):
			for s in 2:
				sf.set_color(col.darkened(0.12 * (i % 2)))
				sf.add_vertex(pts[0])
				sf.set_color(col)
				sf.add_vertex(pts[i + 1] if s == 0 else pts[i])
				sf.set_color(col)
				sf.add_vertex(pts[i] if s == 0 else pts[i + 1])
	# Pyrstö: lovettu viuhka.
	var tr: Vector3 = ax.call(1.0)
	fin.call([tr + d * 0.012, tr - d * 0.075 + up * 0.06, tr - d * 0.05 + up * 0.02, tr - d * 0.04, tr - d * 0.05 - up * 0.02, tr - d * 0.075 - up * 0.06], eva)
	# Selkäevä pyrstöpuolella (piikit) ja peräevä.
	var s0: Vector3 = body.call(0.68, 0.0)
	var s1: Vector3 = body.call(0.86, 0.0)
	fin.call([s0 - up * 0.004, s0 + up * 0.04 - d * 0.01, s0.lerp(s1, 0.33) + up * 0.022, s0.lerp(s1, 0.4) + up * 0.04, s0.lerp(s1, 0.66) + up * 0.02,
		s0.lerp(s1, 0.72) + up * 0.032, s1 - up * 0.004], selka.darkened(0.2))
	var a0: Vector3 = body.call(0.74, PI)
	fin.call([a0 + up * 0.004, a0 - up * 0.035 - d * 0.03, a0 - d * 0.045 + up * 0.004], eva)
	# Rintaevät pään takana molemmin puolin ja vatsaevä.
	for s: float in [-1.0, 1.0]:
		var p0: Vector3 = body.call(0.27, s * 1.9)
		fin.call([p0, p0 - d * 0.03 + w * s * 0.035 - up * 0.02, p0 - d * 0.045 + w * s * 0.02 + up * 0.012], eva)
		# Silmä: keltainen, musta pupilli.
		var ep: Vector3 = body.call(0.1, s * 0.95)
		B.mesh(n, B.sphere(0.0085, 10), ep - w * s * 0.002, Color(0.95, 0.8, 0.2))
		B.mesh(n, B.sphere(0.0045, 8), ep + w * s * 0.0045, Color(0.02, 0.02, 0.02))
	var em := _mat(0.5)
	_mi(n, sf.commit(), em).mesh = _fin_normals(sf)
	_attach(c, n)


static func _fin_normals(st: SurfaceTool) -> ArrayMesh:
	st.generate_normals()
	return st.commit()


# --- Pappa-Tunturin sarvet -------------------------------------------------------------------------------------------

## Punaisen lippiksen laella mopon ohjaustanko ("sarvet"): kromiputki nousee keskikiinnikkeestä sivuille ja ylös,
## päissä mustat kumikahvat ja jarrukahvat, vasemmalla pyöreä peili varressaan.
static func _sarvet(c: Node3D) -> void:
	var x := _ctx(c, false)
	var cc: Vector3 = x.c
	var top := Vector3(cc.x, x.top + 0.012, cc.z + 0.005)
	var n := Node3D.new()
	var kromi := _mat(0.18, 1.0)
	var musta := Color(0.035, 0.035, 0.04)
	# Kiinnike: musta pukki ja kaksi pulttia.
	B.mesh(n, B.boxm(Vector3(0.06, 0.016, 0.034)), top + Vector3(0, 0.0, 0), musta)
	for s: float in [-1.0, 1.0]:
		B.mesh(n, B.cyl(0.004, 0.004, 0.006, 8), top + Vector3(s * 0.02, 0.011, 0.0), CHROME)
	var pts: Array = []
	var half := [Vector3(0.0, 0.012, 0.0), Vector3(0.04, 0.014, 0.0), Vector3(0.075, 0.05, 0.004), Vector3(0.105, 0.105, 0.012),
		Vector3(0.14, 0.125, 0.03), Vector3(0.2, 0.123, 0.055)]
	for i in range(half.size() - 1, 0, -1):
		pts.append(top + Vector3(-half[i].x, half[i].y, half[i].z))
	for p: Vector3 in half:
		pts.append(top + p)
	_mi(n, putki(pts, 0.0085, CHROME, 10, 6), kromi)
	for s: float in [-1.0, 1.0]:
		var a := top + Vector3(s * 0.2, 0.123, 0.055)
		var dir := (Vector3(s * 0.2, 0.123, 0.055) - Vector3(s * 0.14, 0.125, 0.03)).normalized()
		# Kumikahva: paksumpi, uritettu, päässä laippa.
		_mi(n, putki([a - dir * 0.012, a + dir * 0.075], 0.0125, musta, 10, 1), _mat(0.9))
		for k in 5:
			_mi(n, putki([a + dir * (0.0 + k * 0.014), a + dir * (0.004 + k * 0.014)], 0.0142, musta.lightened(0.05), 10, 1), _mat(0.9))
		# Jarrukahva: kiinnike ja vipu kahvan etupuolella.
		var kp := a - dir * 0.02
		B.mesh(n, B.boxm(Vector3(0.016, 0.014, 0.02)), kp + Vector3(0, 0, -0.008), musta)
		_mi(n, putki([kp + Vector3(0, 0, -0.016), kp + dir * 0.03 + Vector3(0, -0.002, -0.034), a + dir * 0.07 + Vector3(0, -0.004, -0.03)], 0.0035, CHROME, 6, 4), kromi)
	# Peili vasemmalla: varsi ja pyöreä peili.
	var pk := top + Vector3(0.125, 0.118, 0.022)
	var pp := pk + Vector3(0.03, 0.1, -0.012)
	_mi(n, putki([pk, pk + Vector3(0.004, 0.05, -0.004), pp], 0.003, CHROME, 6, 4), kromi)
	var kuori := B.mesh(n, B.cyl(0.034, 0.03, 0.012, 20), pp + Vector3(0, 0, -0.004), musta)
	kuori.rotation.x = PI * 0.5
	var lasi := _mi(n, B.cyl(0.03, 0.03, 0.002, 20), _mat(0.03, 1.0))
	lasi.position = pp + Vector3(0, 0, 0.003)
	lasi.rotation.x = PI * 0.5
	(lasi.material_override as StandardMaterial3D).vertex_color_use_as_albedo = false
	(lasi.material_override as StandardMaterial3D).albedo_color = Color(0.9, 0.93, 0.97)
	_attach(c, n)
