extends RefCounted
## Laavun porukan (Joni ja Esa) tarvikkeet: Sandels-rinkka kylkivarusteineen, Sandels-tölkki, visakuksa, puukko ja tuppi,
## nokipannu, kirves ja eräreppu (docs/porukan-varusteet.md). Kaikki mallit ovat origossa omassa kehyksessään ja verkot
## välimuistissa. Painokuvat: tools/porukka_painatus.py. Rinkan hihnat hahmon päällä: porukan_hihnat.gd.
const B := preload("res://scripts/build.gd")
const Muoto := preload("res://scripts/muoto.gd")
const Lukko := preload("res://scripts/lukko.gd")

const KOKO := Vector3(0.27, 0.41, 0.17)  # Sandels-laatikko: leveys X, korkeus Y, syvyys Z (24 x 0,5 l: 4 x 6 tölkkiä kyljellään)
const KULMA := 0.009  # pystysärmien pyöristys
const TERMOS := Vector3(-0.175, -0.19, -0.03)  # termoksen pohja rinkan kehyksessä
const VERKKO := Vector3(0.184, 0.012, 0.0)  # pallopussin keskiakseli
const HOPEA := Color(0.56, 0.56, 0.55)  # jesari
const PUSERO := Color(0.27, 0.31, 0.21)  # Esan pusero, jonka hiha on rinkan olkahihnassa
const TERAS := Color(0.78, 0.79, 0.81)

static var _v := {}
static var _m := {}


# --- Aineet ---------------------------------------------------------------------------------------------------------

static func _aine(laji: int, vari: Color, vari2: Color, karheus := 0.5, raja := 0.0) -> ShaderMaterial:
	var avain := "%d/%s/%s/%.2f/%.3f" % [laji, vari.to_html(), vari2.to_html(), karheus, raja]
	if not Lukko.on(_m, avain):
		var m := ShaderMaterial.new()
		m.shader = load("res://shaders/porukka_pinta.gdshader")
		m.set_shader_parameter("laji", laji)
		m.set_shader_parameter("vari", vari)
		m.set_shader_parameter("vari2", vari2)
		m.set_shader_parameter("karheus", karheus)
		m.set_shader_parameter("raja", raja)
		Lukko.aseta(_m, avain, m)
	return Lukko.hae(_m, avain)


static func visa(vaalea := false) -> ShaderMaterial:
	return _aine(0, Color(0.70, 0.50, 0.29) if vaalea else Color(0.60, 0.39, 0.21), Color(0.36, 0.19, 0.08), 0.42)


static func nahka(vari := Color(0.33, 0.17, 0.075)) -> ShaderMaterial:
	return _aine(1, vari, Color(vari.r * 0.45, vari.g * 0.42, vari.b * 0.42), 0.48)


## Nauhat ja neuleet (UV metreinä): laji 0 jesari, 1 neule, 2 nailonhihna, 3 pyyhe.
static func nauha_aine(laji: int, vari: Color, raita := Color.BLACK, raidat := Vector4.ZERO, silmukka := 0.0052) -> ShaderMaterial:
	var avain := "n%d/%s/%s/%s/%.4f" % [laji, vari.to_html(), raita.to_html(), raidat, silmukka]
	if not Lukko.on(_m, avain):
		var m := ShaderMaterial.new()
		m.shader = load("res://shaders/porukka_nauha.gdshader")
		m.set_shader_parameter("laji", laji)
		m.set_shader_parameter("vari", vari)
		m.set_shader_parameter("raita", raita)
		m.set_shader_parameter("raidat", raidat)
		m.set_shader_parameter("silmukka", silmukka)
		Lukko.aseta(_m, avain, m)
	return Lukko.hae(_m, avain)


static func kiilto(vari: Color, metalli := 0.9, karheus := 0.28) -> StandardMaterial3D:
	var avain := "k%s/%.2f/%.2f" % [vari.to_html(), metalli, karheus]
	if not Lukko.on(_m, avain):
		var m := StandardMaterial3D.new()
		m.albedo_color = vari
		m.metallic = metalli
		m.roughness = karheus
		Lukko.aseta(_m, avain, m)
	return Lukko.hae(_m, avain)


static func _verkko(nimi: String, tee: Callable) -> ArrayMesh:
	if not Lukko.on(_v, nimi):
		Lukko.aseta(_v, nimi, tee.call())
	return Lukko.hae(_v, nimi)


static func _osa(parent: Node3D, nimi: String, tee: Callable, mat: Material = null, paikka := Vector3.ZERO) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = nimi
	mi.mesh = _verkko(nimi, tee)
	mi.material_override = mat
	mi.position = paikka
	parent.add_child(mi)
	return mi


# --- Pinnat, joilla on UV -------------------------------------------------------------------------------------------

## Ruudukkoja UV-kartalla, pisteväreillä ja tarvittaessa luupainoilla (Muoto-verkoilla ei ole näitä).
class Pinta:
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var uv := PackedVector2Array()
	var c := PackedColorArray()
	var idx := PackedInt32Array()
	var luut := PackedInt32Array()
	var painot := PackedFloat32Array()

	## p[i][j] = paikka ja t[i][j] = UV, rivit i ja sarakkeet j. Ulkopuoli on (sarakesuunta x rivisuunta) puolella, kaanna vaihtaa.
	## o: kaanna, varit (Array riveittäin), saumat [[j1, j2], ...] (sama paikka, eri UV: normaali tasataan), painot (riveittäin).
	func hila(p: Array, t: Array, o := {}) -> void:
		var ni := p.size()
		var nj: int = p[0].size()
		var alku := v.size()
		var merkki := -1.0 if o.get("kaanna", false) else 1.0
		for i in ni:
			var rivi := PackedVector3Array()
			for j in nj:
				var tu: Vector3 = p[i][mini(j + 1, nj - 1)] - p[i][maxi(j - 1, 0)]
				var tv: Vector3 = p[mini(i + 1, ni - 1)][j] - p[maxi(i - 1, 0)][j]
				rivi.append(tu.cross(tv).normalized() * merkki)
			for s: Array in o.get("saumat", []):
				var ka := (rivi[s[0]] + rivi[s[1]]).normalized()
				rivi[s[0]] = ka
				rivi[s[1]] = ka
			for j in nj:
				v.append(p[i][j])
				n.append(rivi[j])
				uv.append(t[i][j])
				c.append(o.varit[i][j] if o.has("varit") else Color.BLACK)
				if o.has("painot"):
					var w: Array = o.painot[i]
					for k in 4:
						luut.append(int(w[k * 2]) if k * 2 < w.size() else 0)
						painot.append(float(w[k * 2 + 1]) if k * 2 < w.size() else 0.0)
		for i in ni - 1:
			for j in nj - 1:
				var a := alku + i * nj + j
				var b := a + 1
				var e := a + nj
				if merkki > 0.0:
					idx.append_array([a, e + 1, b, a, e, e + 1])
				else:
					idx.append_array([a, b, e + 1, a, e + 1, e])

	func verkko(mat: Material = null) -> ArrayMesh:
		var a := []
		a.resize(Mesh.ARRAY_MAX)
		a[Mesh.ARRAY_VERTEX] = v
		a[Mesh.ARRAY_NORMAL] = n
		a[Mesh.ARRAY_TEX_UV] = uv
		a[Mesh.ARRAY_COLOR] = c
		if not luut.is_empty():
			a[Mesh.ARRAY_BONES] = luut
			a[Mesh.ARRAY_WEIGHTS] = painot
		a[Mesh.ARRAY_INDEX] = idx
		var m := ArrayMesh.new()
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
		m.surface_set_material(0, mat)
		return m

	## Pyörähdyspinta Y-akselin ympäri: profiili [Vector2(säde, y), ...], UV metreinä (kehä, pituus). muoto(p, a, i) -> p.
	func sorvi(profiili: Array, seg := 20, muoto := Callable()) -> void:
		var p: Array = []
		var t: Array = []
		var matka := 0.0
		for i in profiili.size():
			var q: Vector2 = profiili[i]
			if i > 0:
				matka += q.distance_to(profiili[i - 1])
			var rp := PackedVector3Array()
			var rt := PackedVector2Array()
			for j in seg + 1:
				var a := TAU * j / seg
				var k := Vector3(sin(a) * q.x, q.y, cos(a) * q.x)
				rp.append(muoto.call(k, a, i) if muoto.is_valid() else k)
				rt.append(Vector2(float(j) / seg * TAU * 0.04, matka))
			p.append(rp)
			t.append(rt)
		hila(p, t, {"saumat": [[0, seg]]})

	## Teippi polkua pitkin: leveys poikittain, päissä repäisty reuna.
	func teippi(p: PackedVector3Array, nor: PackedVector3Array, lev: float, repale := 0.006) -> void:
		var rp: Array = []
		var rt: Array = []
		var matka := 0.013 * v.size()
		for i in p.size():
			var ta := (p[mini(i + 1, p.size() - 1)] - p[maxi(i - 1, 0)]).normalized()
			var si := ta.cross(nor[i]).normalized()
			if i > 0:
				matka += p[i].distance_to(p[i - 1])
			var a := PackedVector3Array()
			var b := PackedVector2Array()
			for j in 9:
				var u := j / 4.0 - 1.0
				var q := p[i] + si * (u * lev * 0.5) + nor[i] * (0.0005 * sin(u * 5.0 + i * 1.7) * sin(i * 0.9 + u))
				if i == 0 or i == p.size() - 1:
					q += ta * repale * sin(j * 2.6 + i * 1.3) * (0.4 + 0.6 * absf(sin(j * 1.7)))
				a.append(q)
				b.append(Vector2(u * lev * 0.5 + 0.03, matka))
			rp.append(a)
			rt.append(b)
		hila(rp, rt)

	## Hihna riveistä [paikka, sivusuunta, normaali, reunojen painuma vasen, oikea]: pyöristetty poikkileikkaus, jonka alapinta on
	## pinnassa. lev ja paks = Callable(0..1) -> m. UV = (poikittain, pitkin) metreinä.
	func hihna(rivit: Array, lev: Callable, paks: Callable, irti := 0.0, painot_ := []) -> void:
		const N := 16
		var rp: Array = []
		var rt: Array = []
		var matka := 0.0
		for i in rivit.size():
			var r: Array = rivit[i]
			if i > 0:
				matka += (r[0] as Vector3).distance_to(rivit[i - 1][0])
			var f := float(i) / (rivit.size() - 1)
			var w: float = (lev.call(f) as float) * 0.5
			var h: float = paks.call(f)
			var a := PackedVector3Array()
			var b := PackedVector2Array()
			for j in N + 1:
				var k := TAU * j / N
				var u := signf(cos(k)) * pow(absf(cos(k)), 0.55)
				var y := 0.5 + 0.5 * signf(sin(k)) * pow(absf(sin(k)), 0.7)
				var pain := (float(r[3]) if u < 0.0 else float(r[4])) * u * u if r.size() > 4 else 0.0
				a.append(r[0] + r[1] * (u * w) + r[2] * (irti + h * y + pain))
				b.append(Vector2(j * (w * 4.0 + h * 2.0) / N, matka))
			rp.append(a)
			rt.append(b)
		var kasi: bool = (rivit[0][1] as Vector3).cross(rivit[0][2]).dot(rivit[1][0] - rivit[0][0]) > 0.0
		var o := {"saumat": [[0, N]], "kaanna": not kasi}
		if not painot_.is_empty():
			o["painot"] = painot_
		hila(rp, rt, o)


# --- Tölkki ---------------------------------------------------------------------------------------------------------

## Sandels-tölkki 0,5 l (origo pohjassa, korkeus 0,157 m, säde 0,033, kuva +Z:aan): painettu vaippa, alumiininen kaula, kansi
## korvineen ja avattu suuaukko. auki = false: täysi, suljettu tölkki.
static func tolkki(auki := true) -> Node3D:
	var n := Node3D.new()
	n.name = "Tolkki"
	if not Lukko.on(_m, "tolkki"):
		var m := StandardMaterial3D.new()
		m.albedo_texture = load("res://assets/porukka/sandels_tolkki.png")
		m.metallic = 0.35
		m.roughness = 0.3
		m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
		Lukko.aseta(_m, "tolkki", m)
	_osa(n, "TolkkiVaippa", _tolkki_vaippa, Lukko.hae(_m, "tolkki"))
	_osa(n, "TolkkiAuki" if auki else "TolkkiKiinni", _tolkki_metalli.bind(auki))
	return n


static func _tolkki_vaippa() -> ArrayMesh:
	var k := Pinta.new()
	var p: Array = []
	var t: Array = []
	for q: Vector2 in [Vector2(0.0290, 0.0062), Vector2(0.0322, 0.0100), Vector2(0.0330, 0.0140), Vector2(0.0330, 0.0700), Vector2(0.0330, 0.1330),
			Vector2(0.0326, 0.1385), Vector2(0.0312, 0.1435), Vector2(0.0290, 0.1480), Vector2(0.0272, 0.1510)]:
		var a := PackedVector3Array()
		var b := PackedVector2Array()
		for j in 33:
			var an := TAU * j / 32.0
			a.append(Vector3(sin(an) * q.x, q.y, cos(an) * q.x))
			b.append(Vector2(0.25 + j / 32.0, 1.0 - (q.y - 0.0062) / 0.1450))
		p.append(a)
		t.append(b)
	k.hila(p, t, {"saumat": [[0, 32]]})
	return k.verkko()


## korkeus: 0,157 (0,5 l) tai 0,1152 (0,33 l, juomat.gd): kaula ja kansi ovat samat, vain runko lyhenee.
static func _tolkki_metalli(auki: bool, korkeus := 0.157) -> ArrayMesh:
	var dy := Vector3(0, korkeus - 0.157, 0)
	var m := Muoto.new()
	var alu := kiilto(Color(0.80, 0.81, 0.83), 0.9, 0.3)
	m.sorvi(Vector3.ZERO, Vector3.UP, [Vector2(0.0, 0.0075), Vector2(0.018, 0.0045), Vector2(0.0235, 0.0), Vector2(0.0262, 0.0), Vector2(0.0291, 0.0063)], alu, 32)
	m.sorvi(dy, Vector3.UP, [Vector2(0.0272, 0.1508), Vector2(0.0283, 0.1528), Vector2(0.0285, 0.1562), Vector2(0.0276, 0.1570), Vector2(0.0267, 0.1560),
		Vector2(0.0257, 0.1518), Vector2(0.0248, 0.1512), Vector2(0.0242, 0.1524), Vector2(0.0215, 0.1522), Vector2(0.0205, 0.1516)], alu, 32)
	# Kannen levy: keskikohta hiuksen verran ylempänä, jotta sorvi tulkitsee pinnan yläpuoleksi (alaspäin viettävä levy kääntyi nurin).
	m.sorvi(dy, Vector3.UP, [Vector2(0.0205, 0.1516), Vector2(0.0, 0.15165)], kiilto(Color(0.52, 0.53, 0.55), 0.85, 0.42), 32)
	var kansi := 0.1516 + dy.y
	var korva := kiilto(Color(0.93, 0.93, 0.94), 0.75, 0.22)
	# Korva: soikea levy, jossa on sormen reikä (tumma), ja niitti.
	for e: Array in [[0.0082, 0.0125, 0.0017, Vector3(0, kansi, -0.0045), korva], [0.0050, 0.0048, 0.00185, Vector3(0, kansi, -0.0100), kiilto(Color(0.22, 0.22, 0.24), 0.6, 0.6)],
			[0.0028, 0.0028, 0.0027, Vector3(0, kansi, 0.0005), korva]]:
		var o: Vector3 = e[3]
		m.loft([Muoto.soikio(o, Vector3(0, 0, e[1]), Vector3(e[0], 0, 0), 20), Muoto.soikio(o + Vector3(0, e[2], 0), Vector3(0, 0, e[1]), Vector3(e[0], 0, 0), 20)], e[4])
	var suu := kiilto(Color(0.03, 0.025, 0.02), 0.0, 0.6) if auki else kiilto(Color(0.70, 0.71, 0.73), 0.9, 0.35)
	m.loft([Muoto.soikio(Vector3(0, kansi, 0.0135), Vector3(0, 0, 0.0072), Vector3(0.0105, 0, 0), 20),
		Muoto.soikio(Vector3(0, kansi + 0.0003, 0.0135), Vector3(0, 0, 0.0070), Vector3(0.0103, 0, 0), 20)], suu)
	return m.verkko()


# --- Kuksa ----------------------------------------------------------------------------------------------------------

## Visakuksa (origo pohjassa, suu 0,0655 m, säde sormien kohdalla 0,036): pyöreä syvä kuppi, veistetty korva (+Z), jossa on kaksi
## sormenreikää, ja nahkalenkki. kahvia = juoma kupissa.
static func kuksa(kahvia := true) -> Node3D:
	var n := Node3D.new()
	n.name = "Kuksa"
	_osa(n, "KuksaPuu", _kuksa_puu)
	if kahvia:
		_osa(n, "KuksaKahvi", func() -> ArrayMesh:
			var m := Muoto.new()
			m.sorvi(Vector3.ZERO, Vector3.UP, [Vector2(0.0322, 0.0525), Vector2(0.0318, 0.0532), Vector2(0.0, 0.0530)], kiilto(Color(0.075, 0.035, 0.015), 0.0, 0.08), 28)
			return m.verkko())
	return n


static func _kuksa_puu() -> ArrayMesh:
	var m := Muoto.new()
	var puu := visa()
	m.sorvi(Vector3.ZERO, Vector3.UP, [Vector2(0.0, 0.0), Vector2(0.017, 0.0), Vector2(0.0235, 0.0022), Vector2(0.0300, 0.0100), Vector2(0.0342, 0.0215), Vector2(0.0362, 0.0350),
		Vector2(0.0372, 0.0480), Vector2(0.0376, 0.0600), Vector2(0.0370, 0.0640), Vector2(0.0356, 0.0655), Vector2(0.0342, 0.0642), Vector2(0.0336, 0.0590),
		Vector2(0.0328, 0.0450), Vector2(0.0300, 0.0250), Vector2(0.0220, 0.0110), Vector2(0.0, 0.0065)], puu, 32, 60.0)
	# Korva: litteä lenkki kupin reunasta taakse ja välipuu, joka jakaa sen kahdeksi sormenreiäksi.
	var rengas: Array = []
	var kaari := [Vector2(0.0125, 0.0332), Vector2(0.0172, 0.0440), Vector2(0.0190, 0.0570), Vector2(0.0165, 0.0700), Vector2(0.0095, 0.0790), Vector2(0.0, 0.0815)]
	var pts: Array = []
	for q: Vector2 in kaari:
		pts.append(Vector3(q.x, _korva_y(q.y), q.y))
	for i in range(kaari.size() - 2, -1, -1):
		pts.append(Vector3(-kaari[i].x, _korva_y(kaari[i].y), kaari[i].y))
	var p := Muoto.kaari(pts, 4)
	for i in p.size():
		var ta := (p[mini(i + 1, p.size() - 1)] - p[maxi(i - 1, 0)]).normalized()
		var si := ta.cross(Vector3.UP).normalized()
		rengas.append(Muoto.soikio(p[i], si * 0.0056, si.cross(ta).normalized() * 0.0044, 14, 2.6))
	m.loft(rengas, puu, true, 60.0)
	m.loft([Muoto.soikio(Vector3(-0.016, _korva_y(0.0545), 0.0545), Vector3(0, 0, 0.0048), Vector3(0, 0.0036, 0), 12, 2.6),
		Muoto.soikio(Vector3(0.0, _korva_y(0.0545) - 0.0004, 0.0545), Vector3(0, 0, 0.0036), Vector3(0, 0.0032, 0), 12, 2.6),
		Muoto.soikio(Vector3(0.016, _korva_y(0.0545), 0.0545), Vector3(0, 0, 0.0048), Vector3(0, 0.0036, 0), 12, 2.6)], puu)
	# Nahkalenkki korvan takareunassa ja luinen helmi.
	var y0 := _korva_y(0.078)
	m.putki([Vector3(0.0045, y0 + 0.005, 0.0775), Vector3(0.005, y0 + 0.001, 0.086), Vector3(0.0040, y0 - 0.020, 0.0885), Vector3(0.0070, y0 - 0.040, 0.0860), Vector3(0.0, y0 - 0.050, 0.0855),
		Vector3(-0.0070, y0 - 0.040, 0.0860), Vector3(-0.0040, y0 - 0.020, 0.0885), Vector3(-0.005, y0 + 0.001, 0.086), Vector3(-0.0045, y0 + 0.005, 0.0775)], 0.0013, nahka(), 6, 4)
	m.sorvi(Vector3(0, y0 - 0.024, 0.0885), Vector3.UP, [Vector2(0.0, 0.0), Vector2(0.0048, 0.001), Vector2(0.0058, 0.005), Vector2(0.0048, 0.009), Vector2(0.0, 0.010)], kiilto(Color(0.86, 0.80, 0.66), 0.0, 0.45), 14)
	return m.verkko()


static func _korva_y(z: float) -> float:
	return 0.0560 + 0.0045 * sin(clampf((z - 0.03) / 0.05, 0.0, 1.0) * PI)


# --- Puukko ---------------------------------------------------------------------------------------------------------

## Puukko pöydällä: origo helassa, terä -Z:aan (hamara +X, terä -X), kahva +Z:aan, paksuus Y. Visakoivua, tuohta ja messinkiä.
static func puukko() -> Node3D:
	var n := Node3D.new()
	n.name = "Puukko"
	_osa(n, "PuukkoMalli", _puukko)
	return n


static func _puukko() -> ArrayMesh:
	var m := Muoto.new()
	_tera(m)
	_kahva(m)
	return m.verkko()


static func _tera(m: Muoto) -> void:
	var teras := kiilto(Color(0.74, 0.76, 0.79), 0.92, 0.24)
	var renkaat: Array = []
	const PIT := 0.096
	for i in 15:
		var f := i / 14.0
		var z := -PIT * f
		var hamara := 0.0092
		# Terän kaari nousee kärjessä hamaraan.
		var tera := lerpf(-0.0118, hamara - 0.0005, pow(maxf(f - 0.60, 0.0) / 0.40, 1.9))
		var viiste := lerpf(hamara, tera, 0.52)
		var t := 0.0019 * (1.0 - 0.75 * smoothstep(0.72, 1.0, f))
		renkaat.append(PackedVector3Array([Vector3(hamara, t * 0.85, z), Vector3(hamara, -t * 0.85, z), Vector3(lerpf(hamara, viiste, 0.35), -t, z), Vector3(viiste, -t * 0.96, z),
			Vector3(tera, -0.0001, z), Vector3(tera, 0.0001, z), Vector3(viiste, t * 0.96, z), Vector3(lerpf(hamara, viiste, 0.35), t, z)]))
	m.loft(renkaat, teras, true, 8.0)


static func _kahva(m: Muoto) -> void:
	var puu := visa(true)
	var messinki := kiilto(Color(0.80, 0.60, 0.26), 0.9, 0.3)
	var tuohi := _aine(4, Color(0.62, 0.45, 0.28), Color(0.36, 0.21, 0.11), 0.7)
	var s := func(z: float, lev: float, paks: float, siirto := 0.0) -> PackedVector3Array:
		return Muoto.soikio(Vector3(siirto, 0, z), Vector3(lev, 0, 0), Vector3(0, paks, 0), 20, 2.3)
	m.loft([s.call(-0.0012, 0.0102, 0.0076), s.call(0.0, 0.0112, 0.0086), s.call(0.0075, 0.0118, 0.0092)], messinki)
	m.loft([s.call(0.0075, 0.0116, 0.0090), s.call(0.0110, 0.0119, 0.0093)], tuohi)
	m.loft([s.call(0.0110, 0.0118, 0.0092), s.call(0.0220, 0.0126, 0.0101), s.call(0.0420, 0.0138, 0.0112), s.call(0.0620, 0.0136, 0.0110), s.call(0.0820, 0.0124, 0.0101),
		s.call(0.0940, 0.0128, 0.0102, -0.0010), s.call(0.1020, 0.0142, 0.0106, -0.0022)], puu)
	m.loft([s.call(0.1020, 0.0140, 0.0104, -0.0022), s.call(0.1050, 0.0146, 0.0107, -0.0026)], tuohi)
	m.loft([s.call(0.1050, 0.0146, 0.0107, -0.0026), s.call(0.1105, 0.0151, 0.0109, -0.0032), s.call(0.1130, 0.0138, 0.0095, -0.0032)], messinki)


## Puukko tupessa vyöllä: origo vyön kohdalla, tuppi roikkuu -Y:hyn, ulkopinta +Z. Ommeltu nahkatuppi, kanto-hihna ja D-lenkki.
static func puukko_tupessa() -> Node3D:
	var n := Node3D.new()
	n.name = "Puukkotuppi"
	_osa(n, "TuppiMalli", func() -> ArrayMesh:
		var m := Muoto.new()
		var na := nahka(Color(0.30, 0.15, 0.065))
		var teras := kiilto(Color(0.72, 0.70, 0.64), 0.85, 0.35)
		# Kahva ylös: kahvan malli käännetään niin, että terä osoittaa alas (-Z -> -Y) ja leveys on X.
		m.tf = Transform3D(Basis(Vector3.RIGHT, Vector3(0, 0, -1), Vector3.UP), Vector3(0, -0.082, 0.004))
		_kahva(m)
		m.tf = Transform3D.IDENTITY
		var s := func(y: float, x: float, lev: float, paks: float) -> PackedVector3Array:
			return Muoto.soikio(Vector3(x, y, 0.004), Vector3(lev, 0, 0), Vector3(0, 0, paks), 20, 2.3)
		m.loft([s.call(-0.030, 0.0, 0.0150, 0.0122), s.call(-0.031, 0.0, 0.0166, 0.0138), s.call(-0.036, 0.0, 0.0166, 0.0138), s.call(-0.038, 0.0, 0.0160, 0.0132), s.call(-0.070, 0.0, 0.0154, 0.0124),
			s.call(-0.084, 0.0, 0.0140, 0.0102), s.call(-0.130, 0.0008, 0.0128, 0.0068), s.call(-0.165, 0.0030, 0.0100, 0.0052), s.call(-0.186, 0.0056, 0.0058, 0.0042)], na)
		m.loft([s.call(-0.172, 0.0038, 0.0092, 0.0056), s.call(-0.186, 0.0056, 0.0064, 0.0048), s.call(-0.192, 0.0062, 0.0036, 0.0032)], teras)  # peltinen kärki
		for k in 26:  # takasauman ompeleet (vaalea pikilanka)
			var y := -0.040 - k * 0.0050
			m.tanko(Vector3(-0.0040 + 0.0014 * sin(k * 0.7), y, 0.0170 - 0.0066 * smoothstep(-0.066, -0.130, y)), Vector3(-0.0010, y - 0.0030, 0.0170 - 0.0066 * smoothstep(-0.066, -0.130, y - 0.003)), 0.0006,
				kiilto(Color(0.72, 0.62, 0.42), 0.0, 0.8), -1.0, 4)
		# Kantohihna: silmukka vyön ympäri, D-lenkki ja hihna tupen suulle.
		m.putki([Vector3(-0.017, -0.036, 0.004), Vector3(-0.0215, -0.030, 0.004), Vector3(-0.0205, -0.022, 0.003), Vector3(0.0, -0.0185, 0.002), Vector3(0.0205, -0.022, 0.003), Vector3(0.0215, -0.030, 0.004), Vector3(0.017, -0.036, 0.004)], 0.0016, teras, 8, 4)
		var levy := func(y0: float, y1: float, z: float, w: float) -> void:
			m.loft([Muoto.soikio(Vector3(0, y0, z), Vector3(w, 0, 0), Vector3(0, 0, 0.0013), 12, 5.0), Muoto.soikio(Vector3(0, y1, z), Vector3(w, 0, 0), Vector3(0, 0, 0.0013), 12, 5.0)], na)
		levy.call(0.026, -0.022, 0.0078, 0.0085)
		levy.call(0.026, -0.022, -0.0010, 0.0085)
		m.loft([Muoto.soikio(Vector3(0, 0.0255, 0.0034), Vector3(0.0085, 0, 0), Vector3(0, 0, 0.0057), 12, 3.0), Muoto.soikio(Vector3(0, 0.0275, 0.0034), Vector3(0.0083, 0, 0), Vector3(0, 0, 0.0050), 12, 3.0)], na)
		m.tanko(Vector3(0, -0.010, 0.0088), Vector3(0, -0.010, 0.0102), 0.0034, teras, 0.0026, 12)  # niitti
		return m.verkko())
	return n


# --- Leirin tavarat -------------------------------------------------------------------------------------------------

## Nokipannu (origo pohjassa, korkeus 0,17 m + sanka): alaosa noen peitossa, nokka +X:ään.
static func pannu() -> Node3D:
	var n := Node3D.new()
	n.name = "Nokipannu"
	_osa(n, "PannuMalli", func() -> ArrayMesh:
		var m := Muoto.new()
		var pelti := _aine(3, Color(0.58, 0.58, 0.57), Color(0.022, 0.020, 0.018), 0.42, 0.085)
		m.sorvi(Vector3.ZERO, Vector3.UP, [Vector2(0.0, 0.002), Vector2(0.070, 0.0), Vector2(0.0765, 0.004), Vector2(0.0770, 0.012), Vector2(0.0700, 0.060), Vector2(0.0590, 0.110), Vector2(0.0530, 0.136),
			Vector2(0.0560, 0.140), Vector2(0.0560, 0.143)], pelti, 32)
		m.sorvi(Vector3.ZERO, Vector3.UP, [Vector2(0.0565, 0.1425), Vector2(0.0540, 0.1480), Vector2(0.0300, 0.1560), Vector2(0.0070, 0.1590), Vector2(0.0055, 0.1640), Vector2(0.0100, 0.1690), Vector2(0.0095, 0.1750), Vector2(0.0, 0.1775)], pelti, 28)
		var nokka: Array = []
		for q: Array in [[Vector3(0.050, 0.092, 0), 0.026, 0.022], [Vector3(0.074, 0.108, 0), 0.018, 0.016], [Vector3(0.093, 0.128, 0), 0.012, 0.011], [Vector3(0.106, 0.143, 0), 0.0095, 0.010]]:
			var ta := Vector3(0.72, 0.69, 0)
			nokka.append(Muoto.soikio(q[0], Vector3(0, 0, q[2]), Vector3(-ta.y, ta.x, 0) * float(q[1]), 16, 2.0))
		m.loft(nokka, pelti)
		var ns := Vector3(0.72, 0.69, 0)
		m.tanko(Vector3(0.106, 0.143, 0), Vector3(0.106, 0.143, 0) + ns * 0.0006, 0.0082, kiilto(Color(0.02, 0.02, 0.02), 0.0, 0.9), -1.0, 16)
		for s: float in [-1.0, 1.0]:
			m.tanko(Vector3(0, 0.121, s * 0.054), Vector3(0, 0.121, s * 0.066), 0.0075, pelti, 0.006, 12)
		var sanka: Array = []
		for k in 13:
			var a := PI * k / 12.0
			sanka.append(Vector3(-0.012 * sin(a), 0.121 + 0.125 * pow(sin(a), 0.8), 0.063 * cos(a)))
		m.putki(sanka, 0.0021, kiilto(Color(0.10, 0.095, 0.09), 0.6, 0.6), 8, 2)
		m.putki(sanka.slice(5, 8), 0.0072, visa(), 12, 4)
		return m.verkko())
	return n


## Kirves (origo varren päässä, varsi +Y:hyn, terä +X:ään): koivuvarsi ja taottu terä, 0,62 m.
static func kirves() -> Node3D:
	var n := Node3D.new()
	n.name = "Kirves"
	_osa(n, "KirvesMalli", func() -> ArrayMesh:
		var m := Muoto.new()
		var varsi: Array = []
		for q: Array in [[0.0, 0.010, 0.0150, 0.0110], [0.008, 0.009, 0.0205, 0.0130], [0.035, 0.004, 0.0190, 0.0120], [0.080, -0.004, 0.0155, 0.0110], [0.200, -0.008, 0.0165, 0.0115], [0.360, 0.002, 0.0175, 0.0118], [0.500, 0.004, 0.0190, 0.0115],
				[0.600, 0.0, 0.0200, 0.0105], [0.624, 0.0, 0.0195, 0.0100]]:
			varsi.append(Muoto.soikio(Vector3(q[1], q[0], 0), Vector3(q[2], 0, 0), Vector3(0, 0, q[3]), 16, 2.3))
		m.loft(varsi, visa(true))
		var teras := _aine(1, Color(0.17, 0.17, 0.175), Color(0.09, 0.075, 0.065), 0.42)
		var lapa := func(m2: Muoto, reuna: bool) -> void:
			var ab := Muoto.pyorista([[Vector2(-0.034, 0.572), 0.006], [Vector2(-0.030, 0.612), 0.006], [Vector2(0.030, 0.612), 0.01], [Vector2(0.105, 0.633), 0.004], [Vector2(0.117, 0.585), 0.03], [Vector2(0.106, 0.530), 0.004], [Vector2(0.040, 0.566), 0.012]], 0.006, 4)
			m2.levy(ab, func(p: Vector2) -> float: return lerpf(0.0165, 0.0010, smoothstep(-0.005, 0.112, p.x)), 0.0008, teras if not reuna else null)
		m.tf = Transform3D(Basis(Vector3(0, 0, 1), Vector3.UP, Vector3(1, 0, 0)), Vector3.ZERO)
		lapa.call(m, false)
		m.tf = Transform3D.IDENTITY
		# Hiottu terän reuna kiiltää.
		var hio := kiilto(Color(0.76, 0.78, 0.80), 0.92, 0.25)
		for s: float in [-1.0, 1.0]:
			var r0 := PackedVector3Array()
			for k in 9:
				var f := k / 8.0
				r0.append(Vector3(0.1065 + 0.0088 * sin(PI * f) + 0.0012 * (1.0 - f), lerpf(0.5325, 0.6305, f), s * 0.0010))
			for k in 8:
				var a := r0[k]
				var b := r0[k + 1]
				var c := Vector3(b.x - 0.013, lerpf(b.y, 0.583, 0.06), s * 0.0030)
				var d := Vector3(a.x - 0.013, lerpf(a.y, 0.583, 0.06), s * 0.0030)
				var o := m._pinta(hio)
				var nn := Vector3(0.12, 0, s).normalized()
				Muoto._kolmio(o, a, b, c, nn, nn, nn)
				Muoto._kolmio(o, a, c, d, nn, nn, nn)
		return m.verkko())
	return n


## Eräreppu (origo pohjassa, etupuoli +Z): kanvaasi, nahkahihnat solkineen, etutasku ja läpän alta pilkottava karttarulla.
static func reppu() -> Node3D:
	var n := Node3D.new()
	n.name = "Erareppu"
	_osa(n, "ReppuMalli", func() -> ArrayMesh:
		var m := Muoto.new()
		var kangas := _aine(2, Color(0.27, 0.28, 0.18), Color(0.16, 0.14, 0.09), 0.95)
		var na := nahka(Color(0.34, 0.18, 0.08))
		var solki := kiilto(Color(0.62, 0.55, 0.36), 0.85, 0.4)
		var s := func(y: float, z: float, lev: float, syv: float, eks := 3.2) -> PackedVector3Array:
			var r := Muoto.soikio(Vector3(0, y, z), Vector3(lev, 0, 0), Vector3(0, 0, syv), 36, eks)
			for i in r.size():  # tavaroiden pullistamat kohdat
				var a := TAU * i / r.size()
				r[i] += Vector3(cos(a), 0, sin(a)) * 0.006 * sin(a * 5.0 + y * 27.0) * smoothstep(0.0, 0.06, y)
			return r
		m.loft([s.call(0.0, 0.0, 0.130, 0.062), s.call(0.012, 0.0, 0.156, 0.084), s.call(0.060, 0.004, 0.172, 0.100), s.call(0.140, 0.006, 0.176, 0.106), s.call(0.230, 0.002, 0.168, 0.098), s.call(0.310, -0.008, 0.150, 0.080),
			s.call(0.350, -0.014, 0.128, 0.062), s.call(0.365, -0.016, 0.110, 0.046)], kangas)
		# Läppä: taittuu yläosan yli eteen.
		var lappa: Array = []
		for q: Array in [[Vector3(0, 0.300, -0.100), 0.120], [Vector3(0, 0.366, -0.080), 0.136], [Vector3(0, 0.392, -0.020), 0.146], [Vector3(0, 0.384, 0.046), 0.150], [Vector3(0, 0.340, 0.093), 0.152], [Vector3(0, 0.275, 0.112), 0.148], [Vector3(0, 0.222, 0.117), 0.138]]:
			lappa.append(q)
		var rl: Array = []
		for i in lappa.size():
			var ta: Vector3 = (lappa[mini(i + 1, lappa.size() - 1)][0] - lappa[maxi(i - 1, 0)][0]).normalized()
			var ylos := ta.cross(Vector3.RIGHT).normalized()
			rl.append(Muoto.soikio(lappa[i][0], Vector3(lappa[i][1], 0, 0), ylos * 0.006, 20, 5.0))
		m.loft(rl, kangas, true, 60.0)
		# Etutasku ja sen läppä.
		m.loft([Muoto.soikio(Vector3(0, 0.040, 0.098), Vector3(0.088, 0, 0), Vector3(0, 0, 0.026), 24, 3.5), Muoto.soikio(Vector3(0, 0.055, 0.106), Vector3(0.098, 0, 0), Vector3(0, 0, 0.034), 24, 3.5),
			Muoto.soikio(Vector3(0, 0.130, 0.106), Vector3(0.096, 0, 0), Vector3(0, 0, 0.032), 24, 3.5), Muoto.soikio(Vector3(0, 0.168, 0.100), Vector3(0.086, 0, 0), Vector3(0, 0, 0.018), 24, 3.5)], kangas)
		m.loft([Muoto.soikio(Vector3(0, 0.180, 0.106), Vector3(0.092, 0, 0), Vector3(0, 0, 0.010), 20, 5.0), Muoto.soikio(Vector3(0, 0.166, 0.126), Vector3(0.098, 0, 0), Vector3(0, 0, 0.012), 20, 5.0),
			Muoto.soikio(Vector3(0, 0.125, 0.142), Vector3(0.092, 0, 0), Vector3(0, 0, 0.004), 20, 5.0)], kangas)
		var hihna := func(pts: Array, lev: float) -> void:
			var p := Muoto.kaari(pts, 4)
			var r: Array = []
			for i in p.size():
				var ta := (p[mini(i + 1, p.size() - 1)] - p[maxi(i - 1, 0)]).normalized()
				r.append(Muoto.soikio(p[i], Vector3(lev * 0.5, 0, 0), ta.cross(Vector3.RIGHT).normalized() * 0.0018, 10, 6.0))
			m.loft(r, na, true, 60.0)
		for x: float in [-0.082, 0.082]:
			hihna.call([Vector3(x, 0.386, -0.030), Vector3(x, 0.391, 0.046), Vector3(x, 0.346, 0.101), Vector3(x, 0.276, 0.120), Vector3(x, 0.196, 0.1245), Vector3(x, 0.150, 0.118)], 0.022)
			for e: Array in [[Vector3(x, 0.214, 0.1275), 0.017, 0.013]]:
				var o: Vector3 = e[0]
				m.putki([o + Vector3(-e[1], -e[2], 0), o + Vector3(-e[1], e[2], 0), o + Vector3(e[1], e[2], 0), o + Vector3(e[1], -e[2], 0)], 0.0018, solki, 6, 1, true)
				m.tanko(o + Vector3(0, 0.012, 0.001), o + Vector3(0, -0.013, 0.003), 0.0012, solki, -1.0, 6)
		hihna.call([Vector3(0, 0.176, 0.128), Vector3(0, 0.140, 0.1425), Vector3(0, 0.098, 0.1415)], 0.018)
		m.putki([Vector3(-0.013, 0.108, 0.1445), Vector3(-0.013, 0.130, 0.1460), Vector3(0.013, 0.130, 0.1460), Vector3(0.013, 0.108, 0.1445)], 0.0016, solki, 6, 1, true)
		m.putki([Vector3(-0.030, 0.366, -0.082), Vector3(-0.026, 0.402, -0.094), Vector3(0.026, 0.402, -0.094), Vector3(0.030, 0.366, -0.082)], 0.0050, na, 8, 5)  # kantolenkki
		m.tanko(Vector3(0.050, 0.374, 0.010), Vector3(0.224, 0.402, 0.004), 0.017, kiilto(Color(0.88, 0.85, 0.74), 0.0, 0.9), -1.0, 18)  # karttarulla läpän alta
		m.tanko(Vector3(0.222, 0.4017, 0.0040), Vector3(0.2246, 0.4021, 0.0040), 0.012, kiilto(Color(0.30, 0.28, 0.22), 0.0, 0.9), -1.0, 16)
		return m.verkko())
	return n


# --- Sandels-rinkka -------------------------------------------------------------------------------------------------

## Pahvilaatikon pinnan siirtymä ulospäin: tölkkien pullistama ja kolhut. f = tahko (0 = +Z, 1 = +X, 2 = -Z selkä, 3 = -X), u 0..1.
static func _siirto(f: int, u: float, y: float) -> float:
	if f == 2:
		return 0.0
	var d := 0.0030 * sin(PI * clampf(u, 0.0, 1.0)) * cos(PI * y / KOKO.y)
	if f == 0:
		d -= 0.0075 * exp(-pow((u - 0.985) / 0.05, 2.0) - pow((y + 0.196) / 0.020, 2.0))  # painunut alakulma
		d -= 0.0032 * exp(-pow((u - 0.13) / 0.07, 2.0) - pow((y - 0.045) / 0.030, 2.0))
	elif f == 1:
		d -= 0.0070 * exp(-pow((u - 0.02) / 0.07, 2.0) - pow((y + 0.196) / 0.020, 2.0))
	return d


## Laatikon kehä ylhäältä katsottuna: [x, z, normaali x, z, tahko, u]. Tahkot vuorotellen, kulma jaetaan kahden tahkon kesken.
static func _keha() -> Array:
	var out: Array = []
	for f in 4:
		var no: Vector2 = [Vector2(0, 1), Vector2(1, 0), Vector2(0, -1), Vector2(-1, 0)][f]
		var di: Vector2 = [Vector2(1, 0), Vector2(0, -1), Vector2(-1, 0), Vector2(0, 1)][f]
		var pit: float = KOKO.x if f % 2 == 0 else KOKO.z
		var syv: float = (KOKO.z if f % 2 == 0 else KOKO.x) * 0.5
		var rivi: Array = []
		for k in 4:
			rivi.append([-pit * 0.5 + KULMA, lerpf(-PI / 4.0, 0.0, k / 3.0)])
		for k in range(1, 9):
			rivi.append([lerpf(-pit * 0.5 + KULMA, pit * 0.5 - KULMA, k / 9.0), 0.0])
		for k in 4:
			rivi.append([pit * 0.5 - KULMA, lerpf(0.0, PI / 4.0, k / 3.0)])
		for r: Array in rivi:
			var n := no * cos(r[1]) + di * sin(r[1])
			var p := di * float(r[0]) + no * (syv - KULMA) + n * KULMA
			out.append([p, n, f, p.dot(di) / pit + 0.5])
	return out


## Laatikon pinnan piste kehän kohdassa k korkeudella y, ulos = etäisyys pahvista.
static func _pahvi(k: Array, y: float, ulos := 0.0) -> Vector3:
	var p: Vector2 = k[0] + k[1] * (_siirto(k[2], k[3], y) + ulos)
	return Vector3(p.x, y, p.y)


static func _laatikko() -> ArrayMesh:
	const ATLAS := Vector2(1536, 1024)
	var k := Pinta.new()
	var keha := _keha()
	var saumat := [[15, 16], [31, 32], [47, 48], [63, 0]]
	var rivi := func(y: float, ulos: float, vari: Callable) -> Array:
		var p := PackedVector3Array()
		var t := PackedVector2Array()
		var c := PackedColorArray()
		for q: Array in keha:
			p.append(_pahvi(q, y, ulos))
			var pit := 648.0 if int(q[2]) % 2 == 0 else 408.0
			t.append(Vector2((0.0 if int(q[2]) % 2 == 0 else 656.0) + clampf(q[3], 0.002, 0.998) * pit, clampf((KOKO.y * 0.5 - y) / KOKO.y, 0.001, 0.999) * 984.0) / ATLAS)
			c.append(vari.call(q, y))
		return [p, t, c]
	var kuluma := func(q: Array, y: float) -> Color:
		var d := minf(q[3], 1.0 - float(q[3])) * (KOKO.x if int(q[2]) % 2 == 0 else KOKO.z)
		return Color(maxf(0.92 * exp(-pow(d / 0.0060, 2.0)), 0.95 * exp(-pow((KOKO.y * 0.5 - absf(y)) / 0.007, 2.0))), 0, 0)
	var sisa := func(_q: Array, _y: float) -> Color: return Color(0, 1, 0)
	var osa := func(ys: Array, vari: Callable, kaanna: bool) -> void:
		var p: Array = []
		var t: Array = []
		var c: Array = []
		for e: Vector2 in ys:
			var r: Array = rivi.call(e.x, e.y, vari)
			p.append(r[0])
			t.append(r[1])
			c.append(r[2])
		k.hila(p, t, {"varit": c, "saumat": saumat, "kaanna": kaanna})
	var ylos: Array = []
	for i in 27:
		var f := i / 26.0
		ylos.append(Vector2(-KOKO.y * 0.5 + KOKO.y * (0.5 - 0.5 * cos(PI * f)) * 0.4 + KOKO.y * f * 0.6, 0.0))
	osa.call(ylos, kuluma, false)
	var y1 := KOKO.y * 0.5
	osa.call([Vector2(y1, 0.0), Vector2(y1 + 0.0006, -0.0014), Vector2(y1, -0.0030), Vector2(0.10, -0.0030), Vector2(0.0, -0.0030)], sisa, false)  # aallon reuna ja sisäseinä
	osa.call([Vector2(0.0, -0.0030), Vector2(0.0, -0.08)], sisa, false)  # pohja pimennossa
	osa.call([Vector2(-y1, -0.06), Vector2(-y1, 0.0)], sisa, false)
	# Avatut läpät: takana ja kyljissä, repäisty reuna. Ulkopinnassa painatus, sisällä paljas pahvi.
	var w := KOKO.x * 0.5 - 0.004
	var z := KOKO.z * 0.5
	for e: Array in [[Vector3(-w, y1, z), Vector3(w, y1, z), Vector3(0, 0.86, 0.51), 0.058, 0.0, 648.0], [Vector3(w + 0.004, y1, z - 0.004), Vector3(w + 0.004, y1, -z + 0.004), Vector3(0.66, 0.75, 0), 0.052, 130.0, 388.0],
			[Vector3(-w - 0.004, y1, -z + 0.004), Vector3(-w - 0.004, y1, z - 0.004), Vector3(-0.50, 0.866, 0), 0.047, 40.0, 388.0]]:
		var pinnat: Array = [[], [], [], []]
		var ulos: Vector3 = ((e[1] - e[0]) as Vector3).cross(e[2]).normalized()
		for i in 7:
			var f := i / 6.0
			var rp := PackedVector3Array()
			var rs := PackedVector3Array()
			var rt := PackedVector2Array()
			for j in 25:
				var u := j / 24.0
				var pit: float = float(e[3]) * (1.0 + 0.16 * sin(u * 9.0 + float(e[3]) * 90.0) + 0.09 * sin(u * 31.0) + 0.05 * sin(u * 71.0 + 1.0))
				var q: Vector3 = (e[0] as Vector3).lerp(e[1], u) + (e[2] as Vector3) * pit * f + ulos * (0.010 * f * f + 0.0022 * sin(u * 11.0 + f * 4.0) * f)
				rp.append(q)
				rs.append(q - ulos * 0.0028)
				rt.append(Vector2(1072.0 + 82.0 + pit * f * 2400.0, float(e[4]) + u * (float(e[5]) - 8.0) + 4.0) / ATLAS)
			pinnat[0].append(rp)
			pinnat[1].append(rs)
			pinnat[2].append(rt)
		var varit: Array = []
		var varit2: Array = []
		for i in 7:
			var a := PackedColorArray()
			var b := PackedColorArray()
			for j in 25:
				a.append(Color(0.75 if i == 0 else (0.95 if i == 6 else (0.7 if j == 0 or j == 24 else 0.0)), 0, 0))
				b.append(Color(0, 1, 0))
			varit.append(a)
			varit2.append(b)
		k.hila(pinnat[0], pinnat[2], {"varit": varit})
		k.hila(pinnat[1], pinnat[2], {"varit": varit2, "kaanna": true})
		k.hila([pinnat[0][6], pinnat[1][6]], [pinnat[2][6], pinnat[2][6]], {"varit": [varit2[0], varit2[0]]})
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/porukka_pahvi.gdshader")
	m.set_shader_parameter("painatus", load("res://assets/porukka/sandels_laatikko.png"))
	return k.verkko(m)


## Tiukka kierros pistejoukon (x, z) ympäri: kupera verho alusta loppuun pisteen kautta. Palauttaa [pisteet, normaalit].
static func _kierros(pisteet: PackedVector2Array, alku: Vector2, loppu: Vector2, kautta: Vector2, y0: float, y1: float, ulos := 0.0014) -> Array:
	var verho := Geometry2D.convex_hull(pisteet)
	var tasa := PackedVector2Array()
	for i in verho.size() - 1:
		var n := maxi(int(verho[i].distance_to(verho[i + 1]) / 0.006), 1)
		for k in n:
			tasa.append(verho[i].lerp(verho[i + 1], float(k) / n))
	var lahin := func(p: Vector2) -> int:
		var paras := 0
		for i in tasa.size():
			if tasa[i].distance_squared_to(p) < tasa[paras].distance_squared_to(p):
				paras = i
		return paras
	var a: int = lahin.call(alku)
	var b: int = lahin.call(loppu)
	var c: int = lahin.call(kautta)
	var n := tasa.size()
	var askel := 1 if posmod(c - a, n) < posmod(b - a, n) else -1
	var maara := posmod((b - a) * askel, n)
	var keski := Vector2.ZERO
	for p in tasa:
		keski += p / n
	var pp := PackedVector3Array()
	var pn := PackedVector3Array()
	for i in maara + 1:
		var p := tasa[posmod(a + i * askel, n)]
		var t := (tasa[posmod(a + (i + 1) * askel, n)] - tasa[posmod(a + (i - 1) * askel, n)]).normalized()
		var no := Vector2(-t.y, t.x)
		if no.dot(p - keski) < 0.0:
			no = -no
		var y := lerpf(y0, y1, float(i) / maara)
		var li := 0.0
		if absf(p.x) < KOKO.x * 0.5 - 0.001 and p.y > KOKO.z * 0.5 - 0.001:
			li = _siirto(0, p.x / KOKO.x + 0.5, y)
		p += no * (ulos + li)
		pp.append(Vector3(p.x, y, p.y))
		pn.append(Vector3(no.x, 0, no.y))
	return [pp, pn]


static func _ympyra(keski: Vector2, r: float) -> PackedVector2Array:
	var out := PackedVector2Array()
	for k in 40:
		out.append(keski + Vector2.from_angle(TAU * k / 40.0) * r)
	return out


static func _jesarit() -> ArrayMesh:
	var k := Pinta.new()
	var keha := _keha()
	# Kaksi kierrosta laatikon ympäri: päät limittäin, nauha hieman vinossa.
	for e: Array in [[0.183, 0.034, 5, 0.0035], [-0.179, 0.038, 40, -0.003]]:
		var p := PackedVector3Array()
		var nor := PackedVector3Array()
		for i in keha.size() + 8:
			var q: Array = keha[(i + int(e[2])) % keha.size()]
			if i > 0 and (_pahvi(q, e[0], 0.0) - p[-1]).length() < 0.002:
				continue
			p.append(_pahvi(q, float(e[0]) + float(e[3]) * sin(i * 0.16), 0.0012 + 0.00035 * i / keha.size() + (0.0008 if i >= keha.size() - 1 else 0.0)))
			nor.append(Vector3(q[1].x, 0, q[1].y))
		k.teippi(p, nor, e[1])
	# Termos kiinni kahdella nauhalla, tölkit yhdellä leveällä.
	var x := -KOKO.x * 0.5
	var pts := _ympyra(Vector2(TERMOS.x, TERMOS.z), 0.0362)
	pts.append_array([Vector2(x, TERMOS.z + 0.052), Vector2(x, TERMOS.z - 0.050), Vector2(x + 0.004, TERMOS.z)])
	for e: Array in [[-0.125, -0.121, 0.036], [0.022, 0.018, 0.034]]:
		var r := _kierros(pts, Vector2(x, TERMOS.z + 0.052), Vector2(x, TERMOS.z - 0.050), Vector2(TERMOS.x - 0.04, TERMOS.z), e[0], e[1], 0.0016)
		k.teippi(r[0], r[1], e[2])
	pts = _ympyra(Vector2(0.1695, -0.0345), 0.0336)
	pts.append_array(_ympyra(Vector2(0.1695, 0.0345), 0.0336))
	pts.append_array([Vector2(0.10, 0.085), Vector2(0.126, 0.085), Vector2(0.135, 0.078), Vector2(0.135, -0.078), Vector2(0.126, -0.085), Vector2(0.09, -0.085)])
	var r := _kierros(pts, Vector2(0.101, 0.085), Vector2(0.091, -0.085), Vector2(0.21, 0.0), -0.118, -0.112, 0.0016)
	k.teippi(r[0], r[1], 0.040)
	# Paikka läpän repeämässä.
	var pp := PackedVector3Array()
	var pn := PackedVector3Array()
	for i in 9:
		pp.append(Vector3(0.050 + i * 0.0085, 0.182 + 0.0020 * i, KOKO.z * 0.5 + 0.0034))
		pn.append(Vector3(0, 0, 1))
	k.teippi(pp, pn, 0.026)
	return k.verkko(nauha_aine(0, HOPEA))


static func _termos() -> ArrayMesh:
	var m := Muoto.new()
	var maali := kiilto(Color(0.40, 0.045, 0.045), 0.25, 0.32)
	var teras := kiilto(TERAS, 0.9, 0.26)
	m.sorvi(Vector3.ZERO, Vector3.UP, [Vector2(0.0, 0.002), Vector2(0.031, 0.0), Vector2(0.0350, 0.002), Vector2(0.0356, 0.014), Vector2(0.0350, 0.0155)], teras, 32)
	m.sorvi(Vector3.ZERO, Vector3.UP, [Vector2(0.0340, 0.0150), Vector2(0.0350, 0.0165), Vector2(0.0350, 0.2050), Vector2(0.0338, 0.2110)], maali, 32)
	for y: float in [0.182, 0.190]:
		m.sorvi(Vector3.ZERO, Vector3.UP, [Vector2(0.0349, y), Vector2(0.0353, y + 0.0004), Vector2(0.0353, y + 0.0032), Vector2(0.0349, y + 0.0036)], kiilto(Color(0.90, 0.86, 0.74), 0.0, 0.4), 32)
	m.sorvi(Vector3.ZERO, Vector3.UP, [Vector2(0.0338, 0.2105), Vector2(0.0300, 0.2190), Vector2(0.0290, 0.2230)], teras, 32)
	# Muki korkkina: kierteen yläpuolella pullistuva reuna ja korva.
	m.sorvi(Vector3.ZERO, Vector3.UP, [Vector2(0.0290, 0.2225), Vector2(0.0322, 0.2240), Vector2(0.0326, 0.2275), Vector2(0.0312, 0.2295), Vector2(0.0302, 0.2700), Vector2(0.0285, 0.2770), Vector2(0.0240, 0.2795),
		Vector2(0.0225, 0.2780), Vector2(0.0, 0.2780)], teras, 32)
	m.putki([Vector3(-0.020, 0.268, 0.022), Vector3(-0.030, 0.267, 0.032), Vector3(-0.034, 0.253, 0.037), Vector3(-0.030, 0.239, 0.032), Vector3(-0.021, 0.237, 0.023)], 0.0028, teras, 8, 4)
	return m.verkko()


## Golfpallot nyörillisessä verkkopussissa: seitsemän palloa, vihreä nailonverkko ja lukkohelmi.
static func _pallopussi() -> Node3D:
	var n := Node3D.new()
	n.name = "Pallopussi"
	n.position = VERKKO
	var pallot := MultiMeshInstance3D.new()
	var malli: MeshInstance3D = load("res://scripts/golf_mallit.gd").pallo()
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = malli.mesh
	mm.instance_count = 7
	for k in 7:
		var a := TAU * (k % 3) / 3.0 + (0.5 if k < 3 else 1.55)
		var p := Vector3(cos(a) * 0.0248, 0.0 if k < 3 else 0.0355, sin(a) * 0.0248) if k < 6 else Vector3(0.002, 0.070, 0.001)
		mm.set_instance_transform(k, Transform3D(Basis.from_euler(Vector3(k * 1.1, k * 2.3, k * 0.7)), p))
	pallot.multimesh = mm
	pallot.material_override = malli.material_override
	malli.free()
	n.add_child(pallot)
	_osa(n, "PalloVerkko", func() -> ArrayMesh:
		var m := Muoto.new()
		var lanka := kiilto(Color(0.05, 0.27, 0.15), 0.0, 0.6)
		var prof := func(f: float) -> Vector2:  # (säde, y)
			var tab := [Vector2(0.004, -0.0245), Vector2(0.030, -0.0215), Vector2(0.0465, -0.004), Vector2(0.0482, 0.016), Vector2(0.0476, 0.040), Vector2(0.0390, 0.066), Vector2(0.0265, 0.086), Vector2(0.0110, 0.100), Vector2(0.0050, 0.108), Vector2(0.0125, 0.121)]
			var g := f * (tab.size() - 1)
			var i := mini(int(g), tab.size() - 2)
			return (tab[i] as Vector2).lerp(tab[i + 1], g - i)
		for k in 15:
			for s: float in [-1.0, 1.0]:
				var pts: Array = []
				for i in 21:
					var q: Vector2 = prof.call(i / 20.0)
					var a := TAU * k / 15.0 + s * i * 0.105
					pts.append(Vector3(cos(a) * q.x, q.y, sin(a) * q.x))
				m.putki(pts, 0.00075, lanka, 3, 1)
		m.sorvi(Vector3(0, 0.1035, 0), Vector3.UP, [Vector2(0.0, 0.0), Vector2(0.0072, 0.001), Vector2(0.0080, 0.006), Vector2(0.0072, 0.011), Vector2(0.0, 0.012)], kiilto(Color(0.10, 0.10, 0.11), 0.0, 0.35), 16)
		m.putki([Vector3(0.0, 0.110, 0.0), Vector3(-0.010, 0.138, 0.002), Vector3(-0.030, 0.160, 0.004), Vector3(-0.0470, 0.170, 0.004)], 0.0014, kiilto(Color(0.90, 0.88, 0.80), 0.0, 0.8), 6, 4)
		m.putki([Vector3(0.002, 0.108, 0.003), Vector3(0.012, 0.124, 0.010), Vector3(0.020, 0.106, 0.016), Vector3(0.018, 0.086, 0.026)], 0.0013, kiilto(Color(0.90, 0.88, 0.80), 0.0, 0.8), 6, 4)
		return m.verkko())
	return n


## Golfpyyhe karabiinihaassa vasemmassa kyljessä: valkoinen frotee vihrein raidoin. Kangas on laskoksilla: ylhäällä syvät
## poimut renkaan ympärillä, alhaalla levenevät aallot, ja helmassa näkyy kankaan paksuus.
static func _pyyhe() -> ArrayMesh:
	var k := Pinta.new()
	const PIT := 0.230
	const N := 44  # pisteitä kankaan leveydellä
	const PAKSUUS := 0.0040
	var p: Array = []
	var t: Array = []
	for i in 31:
		var f := i / 30.0
		var auki := smoothstep(0.0, 0.75, f)
		var w := lerpf(0.0085, 0.040, pow(auki, 0.8)) * (1.0 + 0.05 * sin(f * 7.0))
		var amp := lerpf(0.0060, 0.0072, sin(f * PI)) * lerpf(1.0, 0.72, f)
		var kesk := PackedVector2Array()  # (x ulos, z)
		for j in N + 1:
			var u := 2.0 * j / N - 1.0
			var aalto := sin(u * 6.6 + 0.9 + 0.7 * f) + 0.35 * sin(u * 12.0 + 2.1 + f * 1.8) * auki
			kesk.append(Vector2(amp * aalto + 0.0016 * sin(f * 11.0 + u * 2.0), u * w + 0.0035 * sin(f * 3.6) * f))
		var a := PackedVector3Array()
		var b := PackedVector2Array()
		var helma := func(u: float) -> float: return -PIT * f - (0.010 * absf(u) + 0.0035 * sin(u * 6.6 + 1.6) - 0.004 * u) * f * f
		for puoli: float in [1.0, -1.0]:
			for jj in N + 1:
				var j := jj if puoli > 0.0 else N - jj
				var ta := (kesk[mini(j + 1, N)] - kesk[maxi(j - 1, 0)]).normalized()
				var no := Vector2(-ta.y, ta.x) * -1.0
				var u := 2.0 * j / N - 1.0
				var ohut := sqrt(maxf(1.0 - pow(absf(u), 24.0), 0.12))
				var q := kesk[j] + no * (PAKSUUS * 0.5 * puoli * ohut)
				a.append(Vector3(q.x, helma.call(u), q.y))
				b.append(Vector2(u * 0.075 + 0.1, PIT * f))
		a.append(a[0])
		b.append(b[0])
		p.append(a)
		t.append(b)
	k.hila(p, t, {"saumat": [[0, 2 * N + 2]], "kaanna": true})
	# Helman päärme: etu- ja takakerros yhteen.
	var ala: PackedVector3Array = p[30]
	var h0 := PackedVector3Array()
	var h1 := PackedVector3Array()
	var ht := PackedVector2Array()
	for j in N + 1:
		h0.append(ala[j])
		h1.append(ala[2 * N + 1 - j])
		ht.append(Vector2(j * 0.0034, PIT))
	k.hila([h0, h1], [ht, ht])
	return k.verkko(nauha_aine(3, Color(0.86, 0.85, 0.80), Color(0.06, 0.27, 0.15), Vector4(0.014, 0.0065, 0.150, 0.192)))


static func _pikkuosat() -> ArrayMesh:
	var m := Muoto.new()
	var teras := kiilto(TERAS, 0.92, 0.24)
	var naru := kiilto(Color(0.88, 0.86, 0.78), 0.0, 0.85)
	# Karabiinihaka ja jesarilenkki pyyhkeelle.
	var h := Vector3(-0.1430, 0.137, 0.052)
	m.putki([h + Vector3(0, 0.020, 0.006), h + Vector3(0, 0.024, -0.002), h + Vector3(0, 0.014, -0.008), h + Vector3(0, -0.012, -0.0075), h + Vector3(0, -0.021, -0.001), h + Vector3(0, -0.013, 0.007), h + Vector3(0, 0.006, 0.009)], 0.0019, teras, 8, 4, true)
	m.loft([Muoto.soikio(h + Vector3(0.0045, 0.060, 0.0), Vector3(0, 0, 0.009), Vector3(0.0010, 0, 0), 10, 5.0), Muoto.soikio(h + Vector3(0.0030, 0.030, 0.0), Vector3(0, 0, 0.009), Vector3(0.0010, 0, 0), 10, 5.0),
		Muoto.soikio(h + Vector3(-0.0010, 0.022, 0.0), Vector3(0, 0, 0.0085), Vector3(0.0010, 0, 0), 10, 5.0)], kiilto(HOPEA, 0.3, 0.45))
	# Pullonavaaja narussa: litteä varsi, jossa on reikä, ja korkin mentävä silmä.
	var a := Vector3(-0.108, -0.185, 0.0885)
	m.putki([a, a + Vector3(0.001, -0.016, 0.0035), a + Vector3(0.004, -0.040, 0.0030), a + Vector3(0.004, -0.062, 0.0020)], 0.0014, naru, 6, 4)
	m.putki([a + Vector3(0.004, -0.060, 0.0020), a + Vector3(-0.001, -0.067, 0.0020), a + Vector3(0.004, -0.073, 0.0020), a + Vector3(0.009, -0.067, 0.0020)], 0.0011, naru, 5, 4, true)
	var o := a + Vector3(0.004, -0.070, 0.0020)
	m.tf = Transform3D(Basis(Vector3(0, 0, 1), Vector3.UP, Vector3(-1, 0, 0)), o)
	m.levy(Muoto.pyorista([[Vector2(-0.0062, 0.002), 0.005], [Vector2(0.0062, 0.002), 0.005], [Vector2(0.0075, -0.040), 0.003], [Vector2(-0.0075, -0.040), 0.003]], 0.004), 0.0011, 0.0005, teras)
	m.tf = Transform3D.IDENTITY
	var silma: Array = []
	for k in 14:
		var an := TAU * k / 14.0
		silma.append(o + Vector3(cos(an) * 0.0125, -0.0515 + sin(an) * 0.0145, 0))
	m.putki(silma, 0.0023, teras, 8, 2, true)
	m.tanko(o + Vector3(-0.0055, -0.0415, 0.0008), o + Vector3(0.0055, -0.0415, 0.0008), 0.0017, teras, -1.0, 8)
	# Selkäpehmuste: makuualustan pala, kulmat jesarilla.
	m.loft([Muoto.soikio(Vector3(0, 0.0, -0.0855), Vector3(0.108, 0, 0), Vector3(0, 0.166, 0), 32, 9.0), Muoto.soikio(Vector3(0, 0.0, -0.0935), Vector3(0.108, 0, 0), Vector3(0, 0.166, 0), 32, 9.0),
		Muoto.soikio(Vector3(0, 0.0, -0.0955), Vector3(0.105, 0, 0), Vector3(0, 0.163, 0), 32, 9.0)], kiilto(Color(0.13, 0.22, 0.34), 0.0, 0.95))
	return m.verkko()


## Mailat laatikon tyhjässä tölkinpaikassa: wedge ja ykköspuu, jonka lapaa suojaa Jonin äidin neuloma tupsupipo.
static func _mailat() -> Node3D:
	var n := Node3D.new()
	n.name = "Mailat"
	var wedge: Node3D = load("res://scripts/golf_mallit.gd").maila("wedge")
	n.add_child(wedge)
	wedge.transform = Transform3D(Basis(Vector3.BACK, deg_to_rad(3.5)) * Basis(Vector3.UP, PI * 0.80) * Basis(Vector3.RIGHT, PI), Vector3(-0.102, 0.045, -0.042))
	var puu := Node3D.new()
	puu.name = "Ykkospuu"
	n.add_child(puu)
	puu.transform = Transform3D(Basis(Vector3.BACK, deg_to_rad(-1.0)) * Basis(Vector3.RIGHT, deg_to_rad(4.0)), Vector3(-0.096, 0.0, 0.040))
	_osa(puu, "PuuVarsi", func() -> ArrayMesh:
		var m := Muoto.new()
		m.tanko(Vector3(0, -0.02, 0), Vector3(0, 0.215, 0), 0.0130, kiilto(Color(0.09, 0.09, 0.10), 0.0, 0.95), 0.0108, 16)
		for k in 5:
			m.sorvi(Vector3(0, 0.125 + k * 0.018, 0), Vector3.UP, [Vector2(0.0110, 0.0), Vector2(0.0124, 0.0006), Vector2(0.0124, 0.0020), Vector2(0.0108, 0.0026)], kiilto(Color(0.55, 0.12, 0.10), 0.0, 0.8), 16)
		m.tanko(Vector3(0, 0.215, 0), Vector3(0, 0.62, 0), 0.0064, kiilto(Color(0.10, 0.11, 0.13), 0.5, 0.25), 0.0048, 12)
		return m.verkko())
	_osa(puu, "PuuPipo", func() -> ArrayMesh:
		var k := Pinta.new()
		var prof: Array = [Vector2(0.0175, 0.500), Vector2(0.0190, 0.503), Vector2(0.0185, 0.520), Vector2(0.0175, 0.560), Vector2(0.0180, 0.590), Vector2(0.0230, 0.608), Vector2(0.0370, 0.626), Vector2(0.0480, 0.646), Vector2(0.0500, 0.666),
			Vector2(0.0440, 0.686), Vector2(0.0300, 0.700), Vector2(0.0140, 0.708), Vector2(0.0, 0.710)]
		k.sorvi(prof, 28, func(p: Vector3, _a: float, i: int) -> Vector3:  # lapa kaartuu varresta sivulle
			var f := smoothstep(4.0, 8.0, float(i))
			return Vector3(p.x * lerpf(1.0, 1.12, f) - 0.026 * f, p.y, p.z * lerpf(1.0, 0.90, f)))
		return k.verkko(nauha_aine(1, Color(0.90, 0.88, 0.80), Color(0.06, 0.30, 0.17), Vector4(0.030, 0.0150, 0.105, 0.300), 0.0062)))
	_osa(puu, "PuuTupsu", func() -> ArrayMesh:
		var m := Muoto.new()
		var lanka := kiilto(Color(0.07, 0.33, 0.19), 0.0, 1.0)
		var kes := Vector3(-0.026, 0.724, 0)
		for i in 170:  # tupsun lankoja joka suuntaan (kultainen kierre)
			var y := 1.0 - 2.0 * (i + 0.5) / 170.0
			var a := i * 2.39996
			var d := Vector3(cos(a) * sqrt(1.0 - y * y), y, sin(a) * sqrt(1.0 - y * y))
			var s := d.cross(Vector3.UP if absf(d.y) < 0.9 else Vector3.RIGHT).normalized() * 0.0042
			var kk := kes + d * (0.0195 + 0.0022 * sin(i * 7.1))
			var o := m._pinta(lanka)
			for q: Vector3 in [s, s.rotated(d, PI * 0.5)]:
				Muoto._kolmio(o, kes + d * 0.004 - q * 0.6, kes + d * 0.004 + q * 0.6, kk + q, (d - q.normalized() * 0.4).normalized(), (d + q.normalized() * 0.4).normalized(), d)
				Muoto._kolmio(o, kes + d * 0.004 - q * 0.6, kk + q, kk - q, (d - q.normalized() * 0.4).normalized(), d, d)
		m.sorvi(kes - Vector3(0, 0.0165, 0), Vector3.UP, [Vector2(0.0, 0.0), Vector2(0.0110, 0.004), Vector2(0.0165, 0.0165), Vector2(0.0110, 0.029), Vector2(0.0, 0.033)], lanka, 16)
		return m.verkko())
	return n


## Jonin Sandels-rinkka ilman hihnoja (kehys: X leveys, Y ylös, selkä -Z, painettu etukuva +Z, origo laatikon keskellä). Pahvinen
## 24-pakkaus, jonka läpät on revitty auki, tölkit sisällä, jesarikierrokset, kyljissä termos, pyyhe, pallopussi ja kaksi
## tölkkiä, narussa pullonavaaja ja tyhjässä tölkinpaikassa mailat. loysat = maassa seisovan rinkan löysät hihnat.
static func rinkka(loysat := false) -> Node3D:
	var n := Node3D.new()
	n.name = "Rinkka"
	_osa(n, "RinkkaLaatikko", _laatikko)
	_osa(n, "RinkkaJesarit", _jesarit)
	_osa(n, "RinkkaPikkuosat", _pikkuosat)
	_osa(n, "RinkkaTermos", _termos, null, TERMOS)
	_osa(n, "RinkkaPyyhe", _pyyhe, null, Vector3(-0.1485, 0.121, 0.052))
	n.add_child(_pallopussi())
	n.add_child(_mailat())
	for z: float in [-0.0345, 0.0345]:  # kylkeen teipatut
		var t := tolkki(false)
		n.add_child(t)
		t.position = Vector3(0.1695, -0.197, z)
		t.rotation.y = PI * 0.5 + (0.3 if z > 0.0 else -0.25)
	for q: Vector2 in [Vector2(-0.033, 0.150), Vector2(0.033, 0.150), Vector2(0.099, 0.150), Vector2(-0.033, 0.084)]:  # laatikossa kyljellään
		var t := tolkki(false)
		n.add_child(t)
		t.transform = Transform3D(Basis(Vector3.RIGHT, PI * 0.5) * Basis(Vector3.UP, 2.6 + q.x * 20.0), Vector3(q.x, q.y, -0.0785))
	if loysat:
		_osa(n, "RinkkaLoysat", func() -> ArrayMesh:
			var k := Pinta.new()
			for s: float in [-1.0, 1.0]:
				k.hihna(_rivit(Muoto.kaari([Vector3(s * 0.070, 0.165, -0.0955), Vector3(s * 0.074, 0.150, -0.125), Vector3(s * 0.080, 0.060, -0.160), Vector3(s * 0.086, -0.060, -0.165), Vector3(s * 0.096, -0.150, -0.130), Vector3(s * 0.108, -0.172, -0.0950)], 7)),
					func(_f: float) -> float: return 0.046, func(_f: float) -> float: return 0.0075)
			return k.verkko(nauha_aine(0, HOPEA)))
		_osa(n, "RinkkaLoysaHiha", func() -> ArrayMesh:
			var k := Pinta.new()
			k.hihna(_rivit(Muoto.kaari([Vector3(0.0745, 0.148, -0.130), Vector3(0.079, 0.080, -0.160), Vector3(0.083, 0.000, -0.170), Vector3(0.0865, -0.060, -0.168)], 8)), hiha_lev, hiha_paks, -0.006)
			return k.verkko(nauha_aine(1, PUSERO)))
	return n


## Vapaan hihnan rivit (paikka, sivusuunta, normaali) kaaren mukaan: hihna on X-suunnassa leveä ja kaartuu poispäin selästä.
static func _rivit(p: PackedVector3Array) -> Array:
	var out: Array = []
	for i in p.size():
		var ta := (p[mini(i + 1, p.size() - 1)] - p[maxi(i - 1, 0)]).normalized()
		var si := (Vector3.RIGHT - ta * ta.x).normalized()
		var no := si.cross(ta).normalized()
		out.append([p[i], si, no if no.z < 0.0 or absf(no.z) < 0.2 else -no])
	return out


## Puseron hiha hihnan ympärillä (0 = selän puoli, 1 = rinnan puoli): resori päässä, muualla löysempi ja ryppyinen.
static func hiha_lev(f: float) -> float:
	var resori := smoothstep(0.80, 0.86, f)
	return lerpf(0.066 + 0.003 * sin(f * 34.0), 0.058, resori) * (0.86 if f < 0.01 or f > 0.99 else 1.0)


static func hiha_paks(f: float) -> float:
	var resori := smoothstep(0.80, 0.86, f)
	return lerpf(0.0215 + 0.0022 * sin(f * 41.0 + 1.0), 0.0165, resori) * (0.70 if f < 0.01 or f > 0.99 else 1.0)
