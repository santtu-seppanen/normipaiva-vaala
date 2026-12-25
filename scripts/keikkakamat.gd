extends RefCounted
## Santun vanhat keikkakamat mökin tuvassa: mikseri, päätevahvistin räkkilaatikossa, kaiuttimet jalustoilla, laulumikki, Walkman,
## jatkojohto sekä johtojen liittimet. Käyttäjät: mokki_interior.gd (tuvan kalusteet) ja pa_game.gd (kytkentäpeli).
## Esikuvat (docs/minipelien-grafiikka.md): 90-luvun alun pieni mikseri, jossa liittimet ovat paneelin yläreunan korokkeella, liu'ut
## 60 mm ja tasomittari kahtena 12 ledin pylväänä; 2U:n pääte, jonka takana on XLR-tulot, Speakon-lähdöt ja verkkokytkin; huopapintainen
## kaksitiekaiutin peltikulmin. Mitat ovat noin 1,15-kertaiset, jotta liittimet erottuvat.
##
## Portti = liitin laitteessa: meta "portit" = {nimi: Transform3D laitteen kehyksessä}, +Z ulos liittimestä, origo liittimen pinnassa.
## Pistokkeen (pistoke()) origo on samassa pinnassa ja johto lähtee +Z:aan, joten kytketyn pistokkeen paikka = portin paikka.

const B := preload("res://scripts/build.gd")
const K := preload("res://scripts/kalusteet.gd")
const S := preload("res://scripts/sisustus.gd")
const Kivi := preload("res://scripts/kiuaskivi.gd")
const Soittimet := preload("res://scripts/soittimet.gd")
const Kyltit := preload("res://scripts/kyltit.gd")
const Lukko := preload("res://scripts/lukko.gd")

const MUSTA := Color(0.055, 0.055, 0.06)
const TERAS := Color(0.62, 0.64, 0.67)
const VALKO := Color(0.92, 0.92, 0.88)

# Mikseri: +Z = soittajan puoli, origo pohjan keskellä.
const MIX_LEV := 0.52
const MIX_SYV := 0.43
const KANAVIA := 6
const KAISTA := 0.052  # kanavan leveys
const KANAVA_X0 := -0.222
const MASTER_X := 0.118
const MITTARI_X := 0.186
const LIUKU := Vector2(0.142, 0.052)  # nupin z paneelissa: ala (0) ja ylä (1)
# Räkkilaatikko: +Z = takapaneeli (liittimet), origo pohjan keskellä.
const RAKKI := Vector3(0.56, 0.42, 0.46)
const PAATE_Y := 0.315  # päätteen keskikorkeus laatikossa
# Kaiutin jalustalla: +Z = elementit, origo lattiassa.
const KAIUTIN := Vector3(0.48, 0.72, 0.4)
const KAIUTIN_Y := 1.16  # kotelon pohja
const BASSO_Y := 0.27
# Pistokkeen rungon säde ja kohta (z), josta käsi pitää.
const OTE_R := {"xlr": 0.0115, "xlr_n": 0.0115, "jakki": 0.0085, "mini": 0.0065, "speakon": 0.015, "virta": 0.0165, "schuko": 0.018}
const JOHTO_R := {"xlr": 0.0036, "jakki": 0.003, "speakon": 0.0046, "virta": 0.0042}
const JOHTO_VARI := {"xlr": Color(0.1, 0.17, 0.36), "jakki": Color(0.55, 0.07, 0.06), "speakon": Color(0.85, 0.36, 0.05), "virta": Color(0.03, 0.03, 0.035)}

const LEDI_SHADER := """
shader_type spatial;
render_mode unshaded;
uniform float taso = 0.0;
uniform float virta = 0.0;
void fragment() {
	float n = 12.0;
	float k = floor((1.0 - UV.y) * n);
	vec2 s = vec2(UV.x, fract((1.0 - UV.y) * n));
	float reuna = step(0.12, s.x) * step(s.x, 0.88) * step(0.2, s.y) * step(s.y, 0.85);
	float v = (k + 0.5) / n;
	vec3 c = v > 0.84 ? vec3(1.0, 0.1, 0.05) : (v > 0.5 ? vec3(0.15, 1.0, 0.25) : vec3(1.0, 0.72, 0.1));
	float paalla = step(v, taso) * virta;
	ALBEDO = mix(vec3(0.012), c * mix(0.09, 1.9, paalla), reuna);
}
"""

static var _aineet := {}


static func aine(c: Color, karheus := 0.5, metalli := 0.0) -> StandardMaterial3D:
	var k := "%s|%.2f|%.2f" % [c.to_html(), karheus, metalli]
	var m: StandardMaterial3D = Lukko.hae(_aineet, k)
	if m == null:
		m = StandardMaterial3D.new()
		m.albedo_color = c
		m.roughness = karheus
		m.metallic = metalli
		Lukko.aseta(_aineet, k, m)
	return m


## Painettu teksti laitteen pinnassa: kork = kirjainten korkeus (m), pinta +Z.
static func merkinta(p: Node3D, t: String, pos: Vector3, kork: float, c := VALKO, rot := Vector3.ZERO, fontti := "virallinen") -> Label3D:
	var l := Label3D.new()
	l.text = t
	l.font = Kyltit.fontti(fontti)
	l.visibility_range_end = 3.2  # painatus näkyy vain läheltä: ei piirtokutsuja yläkamerasta
	l.font_size = 48
	l.outline_size = 0
	l.pixel_size = kork / 35.0
	l.modulate = c
	l.shaded = true
	l.position = pos
	l.rotation_degrees = rot
	l.double_sided = false
	l.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	p.add_child(l)
	return l


## Laitteen liikkumattomat osat yhdeksi verkoksi (yksi pinta ainetta kohden): vähemmän piirtokutsuja. Metan "liikkuu" solmut (liu'ut,
## kytkimen keinu, kartio, tuuletin, kelat) tiivistetään omiksi verkoikseen, tekstit jäävät ennalleen.
static func tiivista(n: Node3D) -> Node3D:
	var pinnat := {}  # aine -> [pisteet, normaalit, uv, värit, indeksit]
	var pois: Array[Node] = []
	_keraa(n, Transform3D.IDENTITY, pinnat, pois)
	if pinnat.is_empty():
		return n
	var am := ArrayMesh.new()
	for a: Material in pinnat:
		var o: Array = pinnat[a]
		var ar := []
		ar.resize(Mesh.ARRAY_MAX)
		ar[Mesh.ARRAY_VERTEX] = o[0]
		ar[Mesh.ARRAY_NORMAL] = o[1]
		ar[Mesh.ARRAY_TEX_UV] = o[2]
		ar[Mesh.ARRAY_COLOR] = o[3]
		ar[Mesh.ARRAY_INDEX] = o[4]
		am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, ar)
		am.surface_set_material(am.get_surface_count() - 1, a)
	for m in pois:
		m.get_parent().remove_child(m)
		m.free()
	var uusi := MeshInstance3D.new()
	uusi.name = "Verkko"
	uusi.mesh = am
	n.add_child(uusi)
	return n


static func _keraa(s: Node, xf: Transform3D, pinnat: Dictionary, pois: Array[Node]) -> void:
	for c in s.get_children():
		if not (c is Node3D) or c is Label3D:
			continue
		if c.has_meta("liikkuu"):
			tiivista(c)
			continue
		var t: Transform3D = xf * (c as Node3D).transform
		var mi := c as MeshInstance3D
		if mi != null and mi.mesh != null:
			var a: Material = mi.material_override
			if not pinnat.has(a):
				pinnat[a] = [PackedVector3Array(), PackedVector3Array(), PackedVector2Array(), PackedColorArray(), PackedInt32Array()]
			var o: Array = pinnat[a]
			var nt := Transform3D(t.basis.inverse().transposed(), Vector3.ZERO)
			for i in mi.mesh.get_surface_count():
				var ar := mi.mesh.surface_get_arrays(i)
				var v: PackedVector3Array = ar[Mesh.ARRAY_VERTEX]
				var alku: int = (o[0] as PackedVector3Array).size()
				o[0] += t * v
				o[1] += nt * (ar[Mesh.ARRAY_NORMAL] as PackedVector3Array)
				var uv := PackedVector2Array()
				if ar[Mesh.ARRAY_TEX_UV] != null:
					uv = ar[Mesh.ARRAY_TEX_UV]
				uv.resize(v.size())
				o[2] += uv
				var vari := PackedColorArray()
				if ar[Mesh.ARRAY_COLOR] != null:
					vari = ar[Mesh.ARRAY_COLOR]
				if vari.size() != v.size():
					vari.resize(v.size())
					vari.fill(Color.WHITE)
				o[3] += vari
				var ix := PackedInt32Array()
				if ar[Mesh.ARRAY_INDEX] != null:
					ix = ar[Mesh.ARRAY_INDEX]
				if ix.is_empty():
					ix = PackedInt32Array(range(v.size()))
				for k in ix.size():
					ix[k] += alku
				o[4] += ix
			pois.append(mi)
		_keraa(c, t, pinnat, pois)


# --- Liittimet laitteissa ---------------------------------------------------------------------------------------------

## Liitin paikkaan tf (+Z ulos). laji: xlr, xlr_u (nastat), jakki, mini, speakon, iec, schuko.
static func liitin(p: Node3D, laji: String, tf: Transform3D) -> Node3D:
	var n := Node3D.new()
	n.name = "Liitin"
	n.transform = tf
	p.add_child(n)
	var e := S.Era.new()
	var kr := aine(TERAS, 0.32, 0.8)
	var alas := Vector3(90, 0, 0)  # lieriön akseli z-suuntaan
	match laji:
		"xlr", "xlr_u", "speakon":
			var iso := 0.0135 if laji != "speakon" else 0.0155
			S.osa(n, S.pehmuste(Vector3(0.031, 0.037, 0.003), 0.0012), Vector3(0, 0, 0.0008), kr if laji != "speakon" else aine(Color(0.09, 0.1, 0.13), 0.45))
			for s: float in [-1.0, 1.0]:  # kiinnitysruuvit
				S.osa(n, B.cyl(0.0022, 0.0022, 0.0014, 12), Vector3(s * 0.0115, s * 0.0145, 0.003), aine(Color(0.2, 0.2, 0.21), 0.4, 0.6), alas)
			S.osa(n, Kivi.sorvi([Vector2(iso - 0.0012, 0.0), Vector2(iso + 0.0008, 0.0), Vector2(iso + 0.0008, 0.0024), Vector2(iso - 0.0012, 0.0024), Vector2(iso - 0.0012, 0.0)], 28),
				Vector3(0, 0, 0.0014), kr if laji != "speakon" else aine(Color(0.16, 0.2, 0.32), 0.4), alas)
			e.lierio(iso - 0.0011, iso - 0.0011, 0.0006, Vector3(0, 0, 0.0025), Color(0.012, 0.012, 0.014), alas, 24)
			if laji == "speakon":
				e.lierio(0.0062, 0.0062, 0.0016, Vector3(0, 0, 0.0032), Color(0.13, 0.14, 0.17), alas, 18)
				for k in 4:
					var a := k * PI / 2.0 + 0.5
					e.laatikko(Vector3(0.0035, 0.0016, 0.0009), Vector3(cos(a) * 0.0098, sin(a) * 0.0098, 0.0031), Color(0.62, 0.6, 0.5), Vector3(0, 0, rad_to_deg(a) + 90.0))
			else:
				for k in 3:
					var a := -PI / 2.0 + (k - 1) * 1.9
					var c := Color(0.86, 0.68, 0.28) if laji == "xlr_u" else Color(0.3, 0.27, 0.2)
					e.lierio(0.0016, 0.0016, 0.0012 if laji == "xlr" else 0.0022, Vector3(cos(a) * 0.0068, sin(a) * 0.0068, 0.0032), c, alas, 10)
				if laji == "xlr":  # vapautuskieleke
					S.laatikko(n, Vector3(0.0075, 0.006, 0.0022), Vector3(0, 0.0158, 0.0032), aine(Color(0.78, 0.79, 0.8), 0.3, 0.7))
		"jakki", "mini":
			var r := 0.0088 if laji == "jakki" else 0.005
			S.osa(n, B.cyl(r, r, 0.0034, 6), Vector3(0, 0, 0.0017), kr, alas)
			S.osa(n, B.cyl(r * 0.72, r * 0.72, 0.0022, 18), Vector3(0, 0, 0.0042), aine(Color(0.78, 0.79, 0.8), 0.25, 0.8), alas)
			e.lierio(r * 0.46, r * 0.46, 0.0006, Vector3(0, 0, 0.0054), Color(0.01, 0.01, 0.012), alas, 16)
		"iec":
			S.osa(n, S.pehmuste(Vector3(0.04, 0.032, 0.005), 0.002), Vector3(0, 0, 0.0015), aine(MUSTA, 0.4))
			e.laatikko(Vector3(0.028, 0.02, 0.0006), Vector3(0, 0, 0.0042), Color(0.008, 0.008, 0.01))
			for x: float in [-0.0075, 0.0, 0.0075]:
				e.laatikko(Vector3(0.0018, 0.005, 0.0016), Vector3(x, 0.002 if x == 0.0 else -0.002, 0.0048), Color(0.72, 0.7, 0.62))
		"schuko":
			# Kuoppa on laitteessa (jatkojohto), tässä pohjan reiät ja maadoitusliuskat.
			for s: float in [-1.0, 1.0]:
				e.lierio(0.0029, 0.0029, 0.0006, Vector3(s * 0.0095, 0, -0.0104), Color(0.02, 0.02, 0.02), alas, 14)
				S.laatikko(n, Vector3(0.005, 0.0022, 0.012), Vector3(0, s * 0.0196, -0.0045), kr)
	e.valmis(n, "Osat")
	return n


# --- Pistokkeet --------------------------------------------------------------------------------------------------------

## Pistoke: laji xlr (uros: nastat, menee tuloon), xlr_n (naaras: menee lähtöön tai mikkiin), jakki, mini, speakon, virta (kojepää), schuko.
static func pistoke(laji: String) -> Node3D:
	var n := Node3D.new()
	n.name = "Pistoke_" + laji
	var alas := Vector3(90, 0, 0)
	var musta := aine(MUSTA, 0.5)
	var osa := func(prof: Array, mat: Material, seg := 24) -> void:  # profiili: (säde, z)
		S.osa(n, Kivi.sorvi(prof, seg), Vector3.ZERO, mat, alas)
	match laji:
		"xlr", "xlr_n":
			var kuori := aine(Color(0.66, 0.67, 0.69), 0.3, 0.85)
			osa.call([Vector2(0.0, 0.0), Vector2(0.0118, 0.0), Vector2(0.0122, 0.003), Vector2(0.0122, 0.024), Vector2(0.0112, 0.027), Vector2(0.0112, 0.05), Vector2(0.0098, 0.056), Vector2(0.0, 0.056)], kuori)
			osa.call([Vector2(0.0, 0.055), Vector2(0.0086, 0.055), Vector2(0.0078, 0.064), Vector2(0.0056, 0.08), Vector2(0.0, 0.08)], aine(JOHTO_VARI.xlr, 0.6), 18)
			for k in 3:
				osa.call([Vector2(0.0109, 0.03 + k * 0.005), Vector2(0.0117, 0.0305 + k * 0.005), Vector2(0.0117, 0.0325 + k * 0.005), Vector2(0.0109, 0.033 + k * 0.005)], aine(Color(0.45, 0.46, 0.48), 0.4, 0.8))
			if laji == "xlr_n":
				S.laatikko(n, Vector3(0.006, 0.0022, 0.012), Vector3(0, 0.0125, 0.012), aine(Color(0.8, 0.81, 0.82), 0.3, 0.8))
		"jakki", "mini":
			var m := 1.0 if laji == "jakki" else 0.72
			osa.call([Vector2(0.0, 0.0), Vector2(0.0078 * m, 0.0), Vector2(0.0084 * m, 0.003), Vector2(0.0084 * m, 0.036 * m), Vector2(0.0068 * m, 0.041 * m), Vector2(0.0, 0.041 * m)], aine(Color(0.72, 0.08, 0.06), 0.4))
			osa.call([Vector2(0.0, -0.028 * m), Vector2(0.0018 * m, -0.028 * m), Vector2(0.0032 * m, -0.024 * m), Vector2(0.0024 * m, -0.021 * m), Vector2(0.0032 * m, -0.018 * m), Vector2(0.0032 * m, 0.0)], aine(TERAS, 0.2, 0.95), 14)
			osa.call([Vector2(0.0, 0.04 * m), Vector2(0.005 * m, 0.04 * m), Vector2(0.0038 * m, 0.058 * m), Vector2(0.0, 0.058 * m)], musta, 14)
		"speakon":
			osa.call([Vector2(0.0, -0.012), Vector2(0.0118, -0.012), Vector2(0.0118, 0.0)], aine(Color(0.11, 0.13, 0.2), 0.45))
			osa.call([Vector2(0.0, 0.0), Vector2(0.0162, 0.0), Vector2(0.0166, 0.003), Vector2(0.0166, 0.022), Vector2(0.015, 0.025), Vector2(0.0145, 0.052), Vector2(0.0118, 0.06), Vector2(0.0, 0.06)], aine(Color(0.07, 0.09, 0.15), 0.42))
			for k in 10:  # lukitusrenkaan uritus
				var a := k * TAU / 10.0
				S.laatikko(n, Vector3(0.0026, 0.0024, 0.017), Vector3(cos(a) * 0.0166, sin(a) * 0.0166, 0.0125), aine(Color(0.12, 0.15, 0.24), 0.45), Vector3(0, 0, rad_to_deg(a) + 90.0))
			osa.call([Vector2(0.0, 0.059), Vector2(0.0085, 0.059), Vector2(0.0062, 0.076), Vector2(0.0, 0.076)], aine(JOHTO_VARI.speakon, 0.6), 18)
		"virta":
			S.osa(n, S.pehmuste(Vector3(0.027, 0.019, 0.034), 0.004), Vector3(0, 0, 0.017), musta)
			osa.call([Vector2(0.0, 0.033), Vector2(0.0078, 0.033), Vector2(0.0052, 0.058), Vector2(0.0, 0.058)], musta, 16)
		"schuko":
			osa.call([Vector2(0.0, -0.0105), Vector2(0.0188, -0.0105), Vector2(0.0188, 0.004), Vector2(0.0172, 0.02), Vector2(0.0125, 0.036), Vector2(0.0072, 0.04), Vector2(0.0052, 0.058), Vector2(0.0, 0.058)], musta)
			for s: float in [-1.0, 1.0]:
				S.osa(n, B.cyl(0.0023, 0.0023, 0.018, 10), Vector3(s * 0.0095, 0, -0.019), aine(TERAS, 0.25, 0.9), alas)
	return n


## Pistokkeen pään etäisyys, josta johto lähtee (z), lajeittain.
static func pistokkeen_pituus(laji: String) -> float:
	return {"xlr": 0.078, "xlr_n": 0.078, "jakki": 0.056, "mini": 0.04, "speakon": 0.074, "virta": 0.056, "schuko": 0.056}[laji]


# --- Johto -------------------------------------------------------------------------------------------------------------

## Johdon verkko pisteiden läpi (pisteet jo sileällä käyrällä). Kehys kulkee käyrän mukana, ettei putki kierry.
static func johtoverkko(am: ArrayMesh, pts: PackedVector3Array, r: float, sivut := 7) -> void:
	am.clear_surfaces()
	var n := pts.size()
	if n < 2:
		return
	var v := PackedVector3Array()
	var no := PackedVector3Array()
	var ix := PackedInt32Array()
	v.resize(n * sivut)
	no.resize(n * sivut)
	var sivu := Vector3.ZERO
	for i in n:
		var t := (pts[mini(i + 1, n - 1)] - pts[maxi(i - 1, 0)]).normalized()
		if sivu == Vector3.ZERO:
			sivu = t.cross(Vector3.UP if absf(t.y) < 0.9 else Vector3.RIGHT).normalized()
		sivu = (sivu - t * sivu.dot(t)).normalized()
		var yla := sivu.cross(t)
		for k in sivut:
			var a := TAU * k / sivut
			var d := sivu * cos(a) + yla * sin(a)
			v[i * sivut + k] = pts[i] + d * r
			no[i * sivut + k] = d
	for i in n - 1:
		for k in sivut:
			var a := i * sivut + k
			var b := i * sivut + (k + 1) % sivut
			ix.append_array([a, b, a + sivut, b, b + sivut, a + sivut])
	var ar := []
	ar.resize(Mesh.ARRAY_MAX)
	ar[Mesh.ARRAY_VERTEX] = v
	ar[Mesh.ARRAY_NORMAL] = no
	ar[Mesh.ARRAY_INDEX] = ix
	am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, ar)


# --- Mikseri -----------------------------------------------------------------------------------------------------------

## Mikserin kaltevan paneelin kehys (origo keskellä, +Y ulos pinnasta) ja liitinkorokkeen kehys.
const MIX_PINTA := Transform3D(Basis(Vector3(1, 0, 0), Vector3(0, 0.99211, 0.12533), Vector3(0, -0.12533, 0.99211)), Vector3(0, 0.072, 0.052))
const MIX_KOROKE := Transform3D(Basis(Vector3(1, 0, 0), Vector3(0, 0.95106, 0.30902), Vector3(0, -0.30902, 0.95106)), Vector3(0, 0.117, -0.157))


## Pinnan (y ylös) päällä oleva portti: +Z ulos pinnasta, +Y poispäin soittajasta.
static func _pintaportti(kehys: Transform3D, x: float, z: float) -> Transform3D:
	return kehys * Transform3D(Basis(Vector3(1, 0, 0), -PI / 2.0), Vector3(x, 0.0, z))


static func kanava_x(k: int) -> float:
	return KANAVA_X0 + k * KAISTA


## Mikseri. Metat: portit (ch1..ch6 = XLR, li1..li6 = linjajakki, main_l, main_r, mon, virta), liu'ut = [kanavat..., master] (solmut
## paneelin kehyksessä, aseta_liuku), kytkin = keinun solmu, mittarit = [ShaderMaterial, ShaderMaterial], paneeli.
static func mikseri() -> Node3D:
	var n := Node3D.new()
	n.name = "Mikseri"
	var kuori := aine(Color(0.17, 0.19, 0.23), 0.42, 0.35)
	# Kyljen muoto (z, y): kiila, jonka takana on koroke. Levy pursotetaan leveyssuuntaan.
	var piiri := func(k: float) -> PackedVector2Array:
		return PackedVector2Array([Vector2(-MIX_SYV / 2.0 - k, 0.0), Vector2(MIX_SYV / 2.0 + k, 0.0), Vector2(MIX_SYV / 2.0 + k, 0.048 + k), Vector2(-0.1, 0.0915 + k),
			Vector2(-0.103, 0.1 + k), Vector2(-0.211 - k, 0.135 + k), Vector2(-MIX_SYV / 2.0 - k, 0.128 + k)])
	var sivuttain := Vector3(0, -90, 0)  # levyn +X -> +Z, paksuus x-suuntaan
	S.osa(n, Soittimet.levy(piiri.call(0.0), MIX_LEV - 0.03, 0.001), Vector3.ZERO, kuori, sivuttain)
	for s: float in [-1.0, 1.0]:  # muoviset päätykappaleet
		S.osa(n, Soittimet.levy(piiri.call(0.007), 0.018, 0.004), Vector3(s * (MIX_LEV / 2.0 - 0.009), 0, 0), aine(Color(0.07, 0.07, 0.08), 0.6), sivuttain)
	var pinta := Node3D.new()
	pinta.name = "Paneeli"
	pinta.transform = MIX_PINTA
	n.add_child(pinta)
	var e := S.Era.new()
	var makaa := Vector3(-90, 0, 0)
	var nupit := [VALKO, Color(0.2, 0.42, 0.78), Color(0.2, 0.42, 0.78), Color(0.2, 0.42, 0.78), Color(0.9, 0.72, 0.15), Color(0.78, 0.13, 0.1)]
	var nuppi := func(x: float, z: float, c: Color, kulma: float, r := 0.0078) -> void:
		e.lierio(r * 0.86, r, 0.011, Vector3(x, 0.0062, z), Color(0.075, 0.075, 0.085), Vector3.ZERO, 16)
		e.lierio(r * 0.66, r * 0.7, 0.003, Vector3(x, 0.0125, z), c, Vector3.ZERO, 16)
		e.laatikko(Vector3(0.0014, 0.0014, r * 0.8), Vector3(x + sin(kulma) * r * 0.5, 0.0142, z - cos(kulma) * r * 0.5), Color(0.97, 0.97, 0.95) if c != VALKO else Color(0.1, 0.1, 0.12),
			Vector3(0, -rad_to_deg(kulma), 0))
	var liuut: Array[Node3D] = []
	var rng := RandomNumberGenerator.new()
	rng.seed = 8
	for k in KANAVIA + 1:
		var x := kanava_x(k) if k < KANAVIA else MASTER_X
		if k < KANAVIA:
			for q in 6:
				nuppi.call(x, -0.133 + q * 0.0245, nupit[q], rng.randf_range(-0.6, 0.6))
			e.laatikko(Vector3(0.0009, 0.0008, 0.312), Vector3(x + KAISTA / 2.0, 0.0006, 0.0), Color(0.5, 0.52, 0.56))
			e.laatikko(Vector3(0.0095, 0.005, 0.0065), Vector3(x, 0.0028, 0.018), Color(0.75, 0.75, 0.72))  # kuuntelunappi
		# Liukurako, asteikko ja nuppi.
		e.laatikko(Vector3(0.0038, 0.0009, LIUKU.x - LIUKU.y + 0.02), Vector3(x, 0.0006, (LIUKU.x + LIUKU.y) / 2.0), Color(0.005, 0.005, 0.006))
		for q in 7:
			var z := lerpf(LIUKU.x, LIUKU.y, q / 6.0)
			for s: float in [-1.0, 1.0]:
				e.laatikko(Vector3(0.006 if q == 5 else 0.0038, 0.0006, 0.0009), Vector3(x + s * 0.0125, 0.0005, z), Color(0.8, 0.8, 0.78))
		var c := Color(0.75, 0.1, 0.08) if k == KANAVIA else (Color(0.86, 0.86, 0.83))
		var nup := Node3D.new()
		nup.name = "Liuku%d" % k
		pinta.add_child(nup)
		S.osa(nup, S.pehmuste(Vector3(0.0175, 0.012, 0.024), 0.0035, -0.0015), Vector3(0, 0.0085, 0), aine(c, 0.45))
		S.laatikko(nup, Vector3(0.0178, 0.0016, 0.0016), Vector3(0, 0.0138, 0), aine(Color(0.05, 0.05, 0.06) if k < KANAVIA else VALKO, 0.5))
		S.laatikko(nup, Vector3(0.002, 0.008, 0.004), Vector3(0, 0.0015, 0), aine(TERAS, 0.4, 0.7))
		nup.set_meta("liikkuu", true)
		nup.position.x = x
		liuut.append(nup)
		aseta_liuku(nup, 0.0)
		merkinta(pinta, str(k + 1) if k < KANAVIA else "MASTER", Vector3(x, 0.0012, 0.0385) if k == KANAVIA else Vector3(x - 0.017, 0.0012, 0.032), 0.0052, VALKO, makaa)
	# Merkkausteippi liukujen alla ja siinä Santun tussimerkinnät.
	S.laatikko(pinta, Vector3(KANAVIA * KAISTA, 0.0006, 0.0125), Vector3(kanava_x(0) + 2.5 * KAISTA, 0.0009, 0.1575), aine(Color(0.93, 0.89, 0.74), 0.8))
	for t: Array in [[0, "MIKKI"], [1, "NAUHA"], [2, "BASSO"], [3, "KITARA"]]:
		merkinta(pinta, t[1], Vector3(kanava_x(t[0]), 0.0016, 0.1575), 0.0066, Color(0.08, 0.1, 0.35), makaa + Vector3(0, 0, 0))
	# Master: nupit, tasomittari ja teksti.
	for q in 3:
		nuppi.call(MASTER_X - 0.012, -0.12 + q * 0.03, [Color(0.9, 0.72, 0.15), VALKO, VALKO][q], [-0.5, 0.2, 0.7][q], 0.0092)
	var mitat: Array[ShaderMaterial] = []
	var sh := Shader.new()
	sh.code = LEDI_SHADER
	S.osa(pinta, S.pehmuste(Vector3(0.042, 0.004, 0.138), 0.0015), Vector3(MITTARI_X, 0.001, -0.066), aine(Color(0.02, 0.02, 0.025), 0.3))
	for s in 2:
		var m := ShaderMaterial.new()
		m.shader = sh
		var q := QuadMesh.new()
		q.size = Vector2(0.0125, 0.128)
		var mi := S.osa(pinta, q, Vector3(MITTARI_X + (s - 0.5) * 0.018, 0.0034, -0.066), m, makaa)
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mitat.append(m)
		merkinta(pinta, "LR"[s], Vector3(MITTARI_X + (s - 0.5) * 0.018, 0.0012, 0.0095), 0.0058, VALKO, makaa)
	merkinta(pinta, "SEKOITIN 6·2", Vector3(MITTARI_X - 0.036, 0.0012, 0.155), 0.0062, Color(0.75, 0.78, 0.85), makaa)
	e.valmis(pinta, "Nupit")
	# Koroke: XLR- ja jakkirivi, MAIN L/R, MONITOR, verkkoliitin ja kytkin.
	var portit := {}
	var kor := Node3D.new()
	kor.name = "Koroke"
	kor.transform = MIX_KOROKE
	n.add_child(kor)
	for k in KANAVIA:
		portit["ch%d" % (k + 1)] = _pintaportti(MIX_KOROKE, kanava_x(k), -0.022)
		portit["li%d" % (k + 1)] = _pintaportti(MIX_KOROKE, kanava_x(k), 0.025)
		liitin(n, "xlr", portit["ch%d" % (k + 1)])
		liitin(n, "jakki", portit["li%d" % (k + 1)])
		merkinta(kor, "%d" % (k + 1), Vector3(kanava_x(k) + 0.0205, 0.0012, 0.0), 0.0068, VALKO, makaa)
	portit["main_l"] = _pintaportti(MIX_KOROKE, 0.1, -0.022)
	portit["main_r"] = _pintaportti(MIX_KOROKE, 0.152, -0.022)
	portit["mon"] = _pintaportti(MIX_KOROKE, 0.1, 0.025)
	portit["virta"] = _pintaportti(MIX_KOROKE, 0.21, -0.022)
	liitin(n, "xlr_u", portit.main_l)
	liitin(n, "xlr_u", portit.main_r)
	liitin(n, "jakki", portit.mon)
	liitin(n, "iec", portit.virta)
	S.laatikko(kor, Vector3(0.0012, 0.0008, 0.1), Vector3(0.0665, 0.0006, 0.0), aine(VALKO, 0.6))
	for t: Array in [["MIC", -0.2485, -0.022], ["LINE", -0.2485, 0.025]]:
		merkinta(kor, t[0], Vector3(t[1] + 0.003, 0.0012, t[2]), 0.0048, VALKO, makaa + Vector3(0, 90, 0))
	for t: Array in [["MAIN L", 0.1, 0.003], ["MAIN R", 0.152, 0.003], ["MONITOR", 0.1, 0.0435], ["AC 230 V", 0.21, 0.001]]:
		merkinta(kor, t[0], Vector3(t[1], 0.0012, t[2]), 0.0052, VALKO, makaa)
	var k1 := keinukytkin(kor, _pintaportti(Transform3D.IDENTITY, 0.21, 0.0255))
	merkinta(kor, "POWER", Vector3(0.177, 0.0012, 0.0265), 0.0052, VALKO, makaa)
	n.set_meta("portit", portit)
	n.set_meta("liuut", liuut)
	n.set_meta("kytkin", k1)
	n.set_meta("mittarit", mitat)
	n.set_meta("paneeli", pinta)
	return n


static func aseta_liuku(nup: Node3D, v: float) -> void:
	nup.position.z = lerpf(LIUKU.x, LIUKU.y, clampf(v, 0.0, 1.0))


## Punainen keinukytkin (merkkivalo sisällä). Metat valo = materiaali, paikka = portti laitteen kehyksessä. aseta_kytkin kääntää.
static func keinukytkin(p: Node3D, tf: Transform3D) -> Node3D:
	var n := Node3D.new()
	n.name = "Kytkin"
	n.transform = tf
	p.add_child(n)
	S.osa(n, S.pehmuste(Vector3(0.026, 0.034, 0.005), 0.0018), Vector3(0, 0, 0.0012), aine(Color(0.03, 0.03, 0.035), 0.45))
	var keinu := Node3D.new()
	keinu.name = "Keinu"
	keinu.set_meta("liikkuu", true)
	keinu.position.z = 0.0035
	n.add_child(keinu)
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.5, 0.03, 0.02)
	m.roughness = 0.35
	m.emission_enabled = true
	m.emission = Color(1.0, 0.12, 0.05)
	m.emission_energy_multiplier = 0.0
	S.osa(keinu, S.pehmuste(Vector3(0.0185, 0.0265, 0.0065), 0.0022, 0.0), Vector3.ZERO, m)
	S.laatikko(keinu, Vector3(0.0012, 0.0055, 0.0005), Vector3(0, 0.0072, 0.0034), aine(VALKO, 0.5))
	var ren := TorusMesh.new()
	ren.inner_radius = 0.0021
	ren.outer_radius = 0.0031
	ren.rings = 14
	ren.ring_segments = 6
	S.osa(keinu, ren, Vector3(0, -0.0075, 0.0033), aine(VALKO, 0.5), Vector3(90, 0, 0)).scale = Vector3(1, 0.25, 1)
	n.set_meta("keinu", keinu)
	n.set_meta("valo", m)
	aseta_kytkin(n, 0.0, false)
	return n


## asento 0 = pois, 1 = päällä (välit animaatiolle); palaa = merkkivalo.
static func aseta_kytkin(k: Node3D, asento: float, palaa: bool) -> void:
	(k.get_meta("keinu") as Node3D).rotation.x = lerpf(0.17, -0.17, asento)
	(k.get_meta("valo") as StandardMaterial3D).emission_energy_multiplier = 1.6 if palaa else 0.0


# --- Pääte räkkilaatikossa ---------------------------------------------------------------------------------------------

## Räkkilaatikko, jossa 2U:n pääte ylhäällä ja laatikosto alla. +Z = takapuoli liittimineen, -Z = etupaneeli (vaimentimet ja ledit).
## Metat: portit (in_a, in_b, out_a, out_b, virta), kytkin, tuuletin (Node3D, rotation.z), ledit = {"virta", "sig", "clip"} materiaalit.
static func paate() -> Node3D:
	var n := Node3D.new()
	n.name = "Paate"
	var vaneri := aine(Color(0.045, 0.045, 0.05), 0.7)
	var alu := aine(Color(0.66, 0.67, 0.69), 0.38, 0.75)
	var t := 0.012
	var k := RAKKI
	for s: float in [-1.0, 1.0]:
		S.laatikko(n, Vector3(t, k.y, k.z), Vector3(s * (k.x - t) / 2.0, k.y / 2.0, 0), vaneri)
		S.laatikko(n, Vector3(k.x - 2.0 * t, t, k.z), Vector3(0, k.y / 2.0 + s * (k.y - t) / 2.0, 0), vaneri)
		for z: float in [-1.0, 1.0]:  # alumiinilistat pääty- ja pitkittäissärmissä
			S.laatikko(n, Vector3(0.022, k.y - 0.03, 0.022), Vector3(s * (k.x / 2.0 - 0.009), k.y / 2.0, z * (k.z / 2.0 - 0.009)), alu)
			S.laatikko(n, Vector3(k.x - 0.03, 0.022, 0.022), Vector3(0, k.y / 2.0 + s * (k.y / 2.0 - 0.009), z * (k.z / 2.0 - 0.009)), alu)
			for y: float in [0.0, 1.0]:  # pallokulmat
				S.osa(n, B.sphere(0.021, 14), Vector3(s * (k.x / 2.0 - 0.014), 0.014 + y * (k.y - 0.028), z * (k.z / 2.0 - 0.014)), aine(Color(0.74, 0.75, 0.77), 0.28, 0.85))
		# Kantokahva syvennyksessä.
		S.laatikko(n, Vector3(0.004, 0.1, 0.17), Vector3(s * (k.x / 2.0 + 0.001), k.y * 0.56, 0), alu)
		S.laatikko(n, Vector3(0.003, 0.08, 0.15), Vector3(s * (k.x / 2.0 + 0.0025), k.y * 0.56, 0), aine(Color(0.02, 0.02, 0.022), 0.8))
		K.putki(n, Vector3(s * (k.x / 2.0 + 0.012), k.y * 0.56 + 0.02, -0.055), Vector3(s * (k.x / 2.0 + 0.012), k.y * 0.56 + 0.02, 0.055), 0.007, aine(MUSTA, 0.6), 12)
		for z: float in [-1.0, 1.0]:
			K.putki(n, Vector3(s * (k.x / 2.0 - 0.002), k.y * 0.56 + 0.02, z * 0.055), Vector3(s * (k.x / 2.0 + 0.012), k.y * 0.56 + 0.02, z * 0.055), 0.004, alu, 8)
	var sis := k.x - 2.0 * t
	# Laatikosto (alaosa): umpilevy takana, vetolaatikko edessä.
	S.laatikko(n, Vector3(sis - 0.012, 0.2, 0.38), Vector3(0, 0.122, 0), aine(Color(0.1, 0.1, 0.11), 0.6))
	for z: float in [-1.0, 1.0]:
		S.laatikko(n, Vector3(sis, 0.196, 0.004), Vector3(0, 0.122, z * 0.193), aine(Color(0.13, 0.135, 0.15), 0.5, 0.3))
		for sx: float in [-1.0, 1.0]:
			for y: float in [0.05, 0.12, 0.195]:
				S.osa(n, B.cyl(0.0045, 0.0045, 0.003, 12), Vector3(sx * (sis / 2.0 - 0.014), y, z * 0.196), alu, Vector3(90, 0, 0))
	merkinta(n, "SANTUN ÄÄNI JA VALO", Vector3(0, 0.135, 0.1955), 0.017, Color(0.9, 0.88, 0.8))
	merkinta(n, "Vaala · p. 90-luvulta", Vector3(0, 0.103, 0.1955), 0.01, Color(0.75, 0.73, 0.66))
	K.putki(n, Vector3(-0.05, 0.12, -0.21), Vector3(0.05, 0.12, -0.21), 0.006, alu, 10)
	for s: float in [-1.0, 1.0]:
		K.putki(n, Vector3(s * 0.05, 0.12, -0.193), Vector3(s * 0.05, 0.12, -0.21), 0.006, alu, 10)
	# Pääte: runko, takapaneeli liittimineen ja etupaneeli.
	var ph := 0.1
	S.laatikko(n, Vector3(sis - 0.03, ph, 0.34), Vector3(0, PAATE_Y, 0.0), aine(Color(0.2, 0.2, 0.215), 0.5, 0.4))
	var tz := 0.172
	var tak := Node3D.new()
	tak.name = "Takapaneeli"
	tak.position = Vector3(0, PAATE_Y, tz)
	n.add_child(tak)
	S.laatikko(tak, Vector3(sis - 0.02, ph + 0.008, 0.004), Vector3(0, 0, -0.002), aine(Color(0.24, 0.245, 0.26), 0.45, 0.45))
	for sx: float in [-1.0, 1.0]:
		for sy: float in [-1.0, 1.0]:
			S.osa(tak, B.cyl(0.0035, 0.0035, 0.002, 12), Vector3(sx * (sis / 2.0 - 0.02), sy * 0.044, 0.001), alu, Vector3(90, 0, 0))
	var tuul := Node3D.new()  # tuuletin ritilän takana
	tuul.name = "Tuuletin"
	tuul.set_meta("liikkuu", true)
	tuul.position = Vector3(-0.07, 0.0, 0.0012)
	tak.add_child(tuul)
	S.osa(tak, B.cyl(0.041, 0.041, 0.001, 32), Vector3(-0.07, 0, 0.0004), aine(Color(0.01, 0.01, 0.012), 0.9), Vector3(90, 0, 0))
	for q in 7:
		var a := q * TAU / 7.0
		S.laatikko(tuul, Vector3(0.0235, 0.012, 0.0006), Vector3(cos(a) * 0.0225, sin(a) * 0.0225, 0.0006), aine(Color(0.085, 0.085, 0.095), 0.5), Vector3(28, 0, rad_to_deg(a)))
	S.osa(tuul, B.cyl(0.0125, 0.0125, 0.003, 20), Vector3(0, 0, 0.001), aine(Color(0.13, 0.13, 0.145), 0.5), Vector3(90, 0, 0))
	for r: float in [0.012, 0.0215, 0.031, 0.0405]:  # sormisuoja
		var tor := TorusMesh.new()
		tor.inner_radius = r - 0.0008
		tor.outer_radius = r + 0.0008
		tor.rings = 36
		tor.ring_segments = 6
		S.osa(tak, tor, Vector3(-0.07, 0, 0.0052), alu, Vector3(90, 0, 0))
	for q in 2:
		S.laatikko(tak, Vector3(0.083, 0.0016, 0.0016), Vector3(-0.07, 0, 0.0052), alu, Vector3(0, 0, 45 + q * 90))
	var portit := {}
	for t2: Array in [["in_a", "xlr", -0.2, "IN A"], ["in_b", "xlr", -0.145, "IN B"], ["out_a", "speakon", 0.015, "OUT A"], ["out_b", "speakon", 0.075, "OUT B"], ["virta", "iec", 0.205, "AC 230 V"]]:
		var tf := Transform3D(Basis.IDENTITY, Vector3(t2[2], PAATE_Y + 0.004, tz))
		portit[t2[0]] = tf
		liitin(n, t2[1], tf)
		merkinta(tak, t2[3], Vector3(t2[2], -0.0265, 0.0006), 0.0072)
	var kyt := keinukytkin(tak, Transform3D(Basis.IDENTITY, Vector3(0.143, 0.004, 0)))
	merkinta(tak, "POWER", Vector3(0.143, -0.0265, 0.0006), 0.0072)
	merkinta(tak, "PÄÄTE 2 × 600 W", Vector3(0.045, 0.0415, 0.0006), 0.0078, Color(0.8, 0.82, 0.86))
	merkinta(tak, "INPUT", Vector3(-0.1725, 0.0415, 0.0006), 0.0066, Color(0.8, 0.82, 0.86))
	# Etupaneeli: räkkikorvat, kaksi vaimenninta, ledit ja ritilä.
	var etu := Node3D.new()
	etu.name = "Etupaneeli"
	etu.transform = Transform3D(Basis(Vector3.UP, PI), Vector3(0, PAATE_Y, -0.176))
	n.add_child(etu)
	S.laatikko(etu, Vector3(sis - 0.004, ph + 0.006, 0.006), Vector3(0, 0, 0), aine(Color(0.12, 0.125, 0.14), 0.4, 0.4))
	for q in 16:
		S.laatikko(etu, Vector3(0.005, 0.05, 0.001), Vector3(-0.19 + q * 0.0095, 0.005, 0.0032), aine(Color(0.008, 0.008, 0.01), 0.9))
	for s: float in [-1.0, 1.0]:
		S.osa(etu, B.cyl(0.017, 0.019, 0.018, 28), Vector3(0.075 + s * 0.035, -0.006, 0.012), aine(MUSTA, 0.45), Vector3(90, 0, 0))
		S.laatikko(etu, Vector3(0.0022, 0.013, 0.001), Vector3(0.075 + s * 0.035 + 0.004, 0.001, 0.0212), aine(VALKO, 0.5), Vector3(0, 0, -28))
		merkinta(etu, "A" if s < 0.0 else "B", Vector3(0.075 + s * 0.035, 0.026, 0.0034), 0.009)
		K.putki(etu, Vector3(s * 0.232, -0.036, 0.024), Vector3(s * 0.232, 0.036, 0.024), 0.005, alu, 10)
		for q: float in [-0.036, 0.036]:
			K.putki(etu, Vector3(s * 0.232, q, 0.002), Vector3(s * 0.232, q, 0.024), 0.005, alu, 10)
	merkinta(etu, "PÄÄTE 2 × 600 W", Vector3(-0.118, -0.036, 0.0034), 0.0095)
	var ledit := {}
	for t3: Array in [["virta", 0.163, 0.022, Color(1.0, 0.2, 0.08)], ["sig", 0.163, 0.0, Color(0.15, 1.0, 0.25)], ["clip", 0.163, -0.022, Color(1.0, 0.1, 0.05)]]:
		var m := StandardMaterial3D.new()
		m.albedo_color = (t3[3] as Color).darkened(0.75)
		m.emission_enabled = true
		m.emission = t3[3]
		m.emission_energy_multiplier = 0.0
		S.osa(etu, B.sphere(0.0042, 12), Vector3(t3[1], t3[2], 0.0034), m)
		merkinta(etu, {"virta": "ON", "sig": "SIG", "clip": "CLIP"}[t3[0]], Vector3(t3[1] + 0.022, t3[2], 0.0034), 0.0068)
		ledit[t3[0]] = m
	n.set_meta("portit", portit)
	n.set_meta("kytkin", kyt)
	n.set_meta("tuuletin", tuul)
	n.set_meta("ledit", ledit)
	return n


# --- Kaiutin -----------------------------------------------------------------------------------------------------------

## Kaksitiekaiutin kolmijalalla. Metat: portit (in, thru; kotelon kehyksessä), kartio (Node3D, scale ja position.z elävät musiikin tahdissa), kotelo (Node3D,
## rotation.y kääntää kaiuttimen jalustalla).
static func kaiutin() -> Node3D:
	var n := Node3D.new()
	n.name = "Kaiutin"
	var musta := aine(MUSTA, 0.55, 0.2)
	var kr := K.kromi()
	# Kolmijalka: putket, kaulus, jalat ja tukivarret.
	S.osa(n, B.cyl(0.019, 0.019, 0.72, 16), Vector3(0, 0.5, 0), musta)
	S.osa(n, B.cyl(0.0165, 0.0165, 0.42, 16), Vector3(0, 1.0, 0), kr)
	S.osa(n, B.cyl(0.027, 0.027, 0.06, 18), Vector3(0, 0.84, 0), musta)
	S.osa(n, B.cyl(0.026, 0.026, 0.05, 18), Vector3(0, 0.62, 0), musta)
	S.osa(n, B.cyl(0.024, 0.024, 0.045, 18), Vector3(0, 0.2, 0), musta)
	K.putki(n, Vector3(0.02, 0.84, 0), Vector3(0.055, 0.84, 0), 0.0045, kr, 8)
	S.osa(n, B.sphere(0.012, 10), Vector3(0.06, 0.84, 0), musta)
	for q in 3:
		var a := PI / 6.0 + q * TAU / 3.0
		var d := Vector3(cos(a), 0, sin(a))
		K.putki(n, d * 0.022 + Vector3(0, 0.62, 0), d * 0.4 + Vector3(0, 0.02, 0), 0.0115, musta, 12)
		K.putki(n, d * 0.02 + Vector3(0, 0.2, 0), d * 0.235 + Vector3(0, 0.275, 0), 0.0075, musta, 10)
		S.osa(n, B.cyl(0.017, 0.02, 0.026, 14), d * 0.405 + Vector3(0, 0.013, 0), aine(Color(0.02, 0.02, 0.02), 0.9))
	# Kotelo: puolisuunnikas ylhäältä katsoen, musta huopa ja peltikulmat.
	var ko := Node3D.new()
	ko.name = "Kotelo"
	ko.set_meta("liikkuu", true)  # kääntyy jalustan tolpan ympäri (takaseinän liitin esiin)
	ko.position.y = KAIUTIN_Y
	n.add_child(ko)
	var k := KAIUTIN
	var tl := k.x * 0.34  # takaseinän puolileveys
	var piiri := PackedVector2Array([Vector2(-k.x / 2.0, -k.z / 2.0), Vector2(k.x / 2.0, -k.z / 2.0), Vector2(tl, k.z / 2.0), Vector2(-tl, k.z / 2.0)])
	S.osa(ko, Soittimet.levy(piiri, k.y, 0.006), Vector3(0, k.y / 2.0, 0), K.kangas(Color(0.05, 0.05, 0.055), 0, Color(0.075, 0.075, 0.08), Color(0.03, 0.03, 0.032), 0.02), Vector3(-90, 0, 0))
	S.osa(ko, B.cyl(0.026, 0.026, 0.02, 18), Vector3(0, -0.004, 0), musta)
	var kulma := aine(Color(0.52, 0.53, 0.55), 0.35, 0.8)
	for sy: float in [0.0, 1.0]:
		for sx: float in [-1.0, 1.0]:
			S.osa(ko, S.pehmuste(Vector3(0.05, 0.05, 0.05), 0.012), Vector3(sx * (k.x / 2.0 - 0.021), 0.021 + sy * (k.y - 0.042), k.z / 2.0 - 0.021), kulma)
			S.osa(ko, S.pehmuste(Vector3(0.045, 0.05, 0.045), 0.012), Vector3(sx * (tl - 0.016), 0.021 + sy * (k.y - 0.042), -k.z / 2.0 + 0.019), kulma)
	var z := k.z / 2.0
	# Etulevy: basso, torvi ja refleksiaukot.
	S.osa(ko, S.pehmuste(Vector3(k.x - 0.07, k.y - 0.07, 0.012), 0.004), Vector3(0, k.y / 2.0, z + 0.003), aine(Color(0.085, 0.085, 0.09), 0.7))
	var r := 0.158
	S.osa(ko, Kivi.sorvi([Vector2(r - 0.018, 0.0), Vector2(r + 0.012, 0.0), Vector2(r + 0.01, 0.007), Vector2(r - 0.012, 0.01), Vector2(r - 0.018, 0.006), Vector2(r - 0.018, 0.0)], 48), Vector3(0, BASSO_Y, z + 0.008), aine(Color(0.2, 0.2, 0.21), 0.4, 0.5), Vector3(90, 0, 0))
	for q in 8:
		var a := q * TAU / 8.0 + 0.2
		S.osa(ko, B.cyl(0.0052, 0.0052, 0.004, 12), Vector3(cos(a) * r, BASSO_Y + sin(a) * r, z + 0.0185), kulma, Vector3(90, 0, 0))
	var kartio := Node3D.new()
	kartio.name = "Kartio"
	kartio.set_meta("liikkuu", true)
	kartio.position = Vector3(0, BASSO_Y, z + 0.0105)
	ko.add_child(kartio)
	# Kartio on matala kuppi etulevyn päällä: reuna (kumiripustus) koholla, keskellä pölykupu.
	S.osa(kartio, Kivi.sorvi([Vector2(0.0, 0.0), Vector2(r - 0.014, 0.0), Vector2(r - 0.017, 0.0045), Vector2(r - 0.026, 0.0065), Vector2(r - 0.034, 0.004), Vector2(r * 0.42, 0.0008), Vector2(0.0, 0.0008)], 48), Vector3.ZERO, aine(Color(0.045, 0.045, 0.05), 0.8), Vector3(90, 0, 0))
	for q: float in [0.62, 0.52]:  # kartion renkaat
		S.osa(kartio, Kivi.sorvi([Vector2(r * q, 0.0015), Vector2(r * q + 0.0022, 0.0028), Vector2(r * q + 0.0044, 0.0015)], 48), Vector3.ZERO, aine(Color(0.075, 0.075, 0.08), 0.7), Vector3(90, 0, 0))
	var kupu := S.osa(kartio, B.sphere(r * 0.3, 24), Vector3(0, 0, 0.0005), aine(Color(0.11, 0.11, 0.12), 0.35))
	kupu.scale.z = 0.3
	var ty := k.y - 0.135
	S.osa(ko, S.pehmuste(Vector3(0.3, 0.17, 0.014), 0.005), Vector3(0, ty, z + 0.009), aine(Color(0.2, 0.2, 0.215), 0.4))
	for q in 6:  # torven suppenevat portaat (syvyys tummenee kohti kurkkua)
		var f := q / 5.0
		S.laatikko(ko, Vector3(lerpf(0.27, 0.05, f), lerpf(0.14, 0.035, f), 0.001), Vector3(0, ty, z + 0.0165 + q * 0.0004), aine(Color(0.1, 0.1, 0.108).lerp(Color(0.004, 0.004, 0.005), f), 0.6))
	for sx: float in [-1.0, 1.0]:
		S.osa(ko, B.cyl(0.03, 0.03, 0.002, 24), Vector3(sx * 0.17, k.y - 0.27, z + 0.0095), aine(Color(0.004, 0.004, 0.005), 0.9), Vector3(90, 0, 0))
	S.osa(ko, S.pehmuste(Vector3(0.09, 0.024, 0.004), 0.0012), Vector3(0.13, 0.062, z + 0.0105), kulma)
	merkinta(ko, "KEIKKA 300", Vector3(0.13, 0.062, z + 0.0129), 0.0115, Color(0.08, 0.08, 0.1))
	# Takaseinä: upotettu liitinlevy.
	var tak := Transform3D(Basis(Vector3.UP, PI), Vector3(0, 0.24, -k.z / 2.0))
	var tn := Node3D.new()
	tn.name = "Takalevy"
	tn.transform = tak
	ko.add_child(tn)
	S.osa(tn, S.pehmuste(Vector3(0.2, 0.125, 0.006), 0.002), Vector3(0, 0, 0.001), aine(Color(0.13, 0.135, 0.15), 0.42, 0.4))
	for sx: float in [-1.0, 1.0]:
		for sy: float in [-1.0, 1.0]:
			S.osa(tn, B.cyl(0.004, 0.004, 0.002, 12), Vector3(sx * 0.09, sy * 0.052, 0.0045), kulma, Vector3(90, 0, 0))
	# Portit ovat kotelon kehyksessä (kotelo kääntyy).
	var portit := {"in": Transform3D(Basis(Vector3.UP, PI), Vector3(0.042, 0.248, -k.z / 2.0 - 0.004)),
		"thru": Transform3D(Basis(Vector3.UP, PI), Vector3(-0.042, 0.248, -k.z / 2.0 - 0.004))}
	liitin(ko, "speakon", portit["in"])
	liitin(ko, "speakon", portit["thru"])
	merkinta(tn, "IN", Vector3(-0.042, -0.0235, 0.0046), 0.0095)
	merkinta(tn, "THRU", Vector3(0.042, -0.0235, 0.0046), 0.0095)
	merkinta(tn, "300 W · 8 Ω", Vector3(0, -0.046, 0.0046), 0.0075, Color(0.75, 0.77, 0.8))
	# Kantokahva takana ylhäällä.
	S.laatikko(ko, Vector3(0.17, 0.075, 0.003), Vector3(0, 0.52, -k.z / 2.0 - 0.001), aine(Color(0.02, 0.02, 0.022), 0.8))
	K.putki(ko, Vector3(-0.065, 0.53, -k.z / 2.0 - 0.018), Vector3(0.065, 0.53, -k.z / 2.0 - 0.018), 0.009, musta, 12)
	for sx: float in [-1.0, 1.0]:
		K.putki(ko, Vector3(sx * 0.065, 0.53, -k.z / 2.0), Vector3(sx * 0.065, 0.53, -k.z / 2.0 - 0.018), 0.007, musta, 10)
	n.set_meta("portit", portit)
	n.set_meta("kartio", kartio)
	n.set_meta("kotelo", ko)
	return n


# --- Pienet: mikki, Walkman, jatkojohto --------------------------------------------------------------------------------

## Laulumikki jalustalla; mikki osoittaa +Z:aan ja hieman ylös. Portti "xlr" mikin hännässä. h = mikin korkeus.
static func mikki(h := 1.36) -> Node3D:
	var n := Node3D.new()
	n.name = "Mikki"
	var musta := aine(MUSTA, 0.5)
	S.osa(n, Kivi.sorvi([Vector2(0, 0), Vector2(0.135, 0), Vector2(0.138, 0.008), Vector2(0.125, 0.018), Vector2(0.03, 0.026), Vector2(0.02, 0.04), Vector2(0, 0.04)], 40), Vector3.ZERO, musta)
	S.osa(n, B.cyl(0.0115, 0.0115, h * 0.58, 14), Vector3(0, h * 0.29 + 0.03, 0), musta)
	S.osa(n, B.cyl(0.0078, 0.0078, h * 0.42, 14), Vector3(0, h * 0.77, 0), K.kromi())
	S.osa(n, B.cyl(0.0165, 0.0165, 0.05, 16), Vector3(0, h * 0.58 + 0.03, 0), musta)
	var mi := Node3D.new()  # mikin kehys: +Z = pää, origo rungon keskellä
	mi.name = "Mikrofoni"
	mi.transform = Transform3D(Basis(Vector3.RIGHT, deg_to_rad(-24.0)), Vector3(0, h + 0.012, 0.01))
	n.add_child(mi)
	var ak := Vector3(90, 0, 0)
	S.osa(mi, Kivi.sorvi([Vector2(0, -0.085), Vector2(0.0118, -0.085), Vector2(0.0125, -0.08), Vector2(0.0185, 0.045), Vector2(0.0215, 0.056), Vector2(0, 0.056)], 28), Vector3.ZERO, aine(Color(0.1, 0.105, 0.115), 0.5, 0.3), ak)
	S.osa(mi, B.cyl(0.0268, 0.0268, 0.0075, 28), Vector3(0, 0, 0.078), aine(Color(0.6, 0.61, 0.63), 0.3, 0.85), ak)
	var pallo := S.osa(mi, B.sphere(0.0262, 24), Vector3(0, 0, 0.081), ritila())
	pallo.scale = Vector3(1, 1, 1.05)
	S.osa(mi, Kivi.sorvi([Vector2(0.0205, 0.054), Vector2(0.0235, 0.066), Vector2(0.0262, 0.076)], 28), Vector3.ZERO, ritila(), ak)
	S.osa(mi, S.pehmuste(Vector3(0.034, 0.03, 0.038), 0.008), Vector3(0, -0.008, 0.0), aine(Color(0.03, 0.03, 0.033), 0.75))  # pidike
	S.osa(n, B.sphere(0.0125, 12), Vector3(0, h - 0.012, 0.005), musta)
	var tf := mi.transform * Transform3D(Basis(Vector3.UP, PI), Vector3(0, 0, -0.0855))
	liitin(n, "xlr_u", tf).scale = Vector3.ONE * 0.62
	n.set_meta("portit", {"xlr": tf})
	n.set_meta("paa", mi.transform * Vector3(0, 0, 0.085))
	return n


static func ritila() -> StandardMaterial3D:
	if not _aineet.has("ritila"):
		var kuva := Image.create(16, 16, false, Image.FORMAT_RGB8)
		kuva.fill(Color(0.02, 0.02, 0.022))
		for i in 16:
			for j in 3:
				kuva.set_pixel(i, j, Color(0.72, 0.73, 0.75))
				kuva.set_pixel(j, i, Color(0.62, 0.63, 0.65))
		kuva.generate_mipmaps()
		var m := StandardMaterial3D.new()
		m.albedo_texture = ImageTexture.create_from_image(kuva)
		m.uv1_scale = Vector3(52, 26, 1)
		m.metallic = 0.5
		m.roughness = 0.4
		m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
		_aineet["ritila"] = m
	return _aineet["ritila"]


## Santun Walkman selällään: sinihopeinen kuori, ikkunassa tunnarikasetti, jonka kelat pyörivät. Pituus x-suunnassa, kuulokelähtö +Z-kyljessä.
## Metat: portit (ulos), kelat = [Node3D, Node3D] (rotation.y).
static func walkman() -> Node3D:
	var n := Node3D.new()
	n.name = "Walkman"
	var k := Vector3(0.15, 0.034, 0.098)
	var sini := aine(Color(0.09, 0.17, 0.4), 0.35, 0.4)
	var hopea := aine(Color(0.7, 0.71, 0.74), 0.32, 0.6)
	S.osa(n, S.pehmuste(k, 0.006), Vector3(0, k.y / 2.0, 0), sini)
	var y := k.y
	S.osa(n, S.pehmuste(Vector3(0.144, 0.003, 0.02), 0.0012), Vector3(0, y + 0.0002, 0.036), hopea)
	merkinta(n, "WALKMAN", Vector3(-0.036, y + 0.0021, 0.036), 0.0082, Color(0.08, 0.12, 0.3), Vector3(-90, 0, 0))
	merkinta(n, "STEREO", Vector3(0.022, y + 0.0021, 0.036), 0.0045, Color(0.2, 0.22, 0.3), Vector3(-90, 0, 0))
	# Kasetin ikkuna: tumma syvennys, kasetti etiketteineen ja kelat, päällä kirkas muovi.
	S.osa(n, S.pehmuste(Vector3(0.118, 0.003, 0.062), 0.001), Vector3(-0.008, y - 0.0004, -0.011), aine(Color(0.02, 0.02, 0.03), 0.4))
	S.laatikko(n, Vector3(0.104, 0.001, 0.052), Vector3(-0.008, y + 0.0012, -0.011), aine(Color(0.08, 0.08, 0.09), 0.5))
	S.laatikko(n, Vector3(0.094, 0.0008, 0.034), Vector3(-0.008, y + 0.0018, -0.0145), aine(Color(0.93, 0.72, 0.16), 0.7))
	S.laatikko(n, Vector3(0.088, 0.0006, 0.0095), Vector3(-0.008, y + 0.0023, -0.0255), aine(Color(0.95, 0.94, 0.88), 0.8))
	merkinta(n, "Normipäivä", Vector3(-0.008, y + 0.0029, -0.0255), 0.0066, Color(0.1, 0.12, 0.5), Vector3(-90, 0, 0))
	S.laatikko(n, Vector3(0.05, 0.0006, 0.0125), Vector3(-0.008, y + 0.0023, -0.0085), aine(Color(0.05, 0.045, 0.045), 0.3))
	var kelat: Array[Node3D] = []
	for s: float in [-1.0, 1.0]:
		var ke := Node3D.new()
		ke.set_meta("liikkuu", true)
		ke.position = Vector3(-0.008 + s * 0.0215, y + 0.003, -0.0085)
		n.add_child(ke)
		S.osa(ke, B.cyl(0.0055, 0.0055, 0.0008, 18), Vector3.ZERO, aine(Color(0.9, 0.9, 0.88), 0.5))
		for q in 6:
			var a := q * TAU / 6.0
			S.laatikko(ke, Vector3(0.0022, 0.001, 0.0011), Vector3(cos(a) * 0.0036, 0.0003, sin(a) * 0.0036), aine(Color(0.1, 0.1, 0.12), 0.6), Vector3(0, -rad_to_deg(a), 0))
		kelat.append(ke)
	# Näppäimet kyljessä, paristovalo ja voimakkuuspyörä.
	for q in 4:
		var alhaalla := q == 0  # toisto pohjassa
		S.osa(n, S.pehmuste(Vector3(0.018, 0.009, 0.006), 0.0015), Vector3(-0.058 + q * 0.0205, y - 0.008, -k.z / 2.0 - (0.0008 if alhaalla else 0.003)), hopea if q != 3 else aine(Color(0.75, 0.1, 0.07), 0.4))
	var led := StandardMaterial3D.new()
	led.albedo_color = Color(0.5, 0.03, 0.02)
	led.emission_enabled = true
	led.emission = Color(1.0, 0.12, 0.05)
	led.emission_energy_multiplier = 1.5
	S.osa(n, B.sphere(0.002, 10), Vector3(0.062, y + 0.0018, 0.036), led)
	S.osa(n, B.cyl(0.0105, 0.0105, 0.004, 28), Vector3(0.0695, y - 0.013, -0.012), hopea)
	var tf := Transform3D(Basis.IDENTITY, Vector3(0.045, y * 0.72, k.z / 2.0 - 0.0002))
	liitin(n, "mini", tf)
	merkinta(n, "PHONES", Vector3(0.02, y * 0.72, k.z / 2.0 + 0.0005), 0.0042)
	n.set_meta("portit", {"ulos": tf})
	n.set_meta("kelat", kelat)
	return n


## Walkmanin kuulokkeet pöydällä: teräspanta ja oranssit vaahtomuovit.
static func kuulokkeet() -> Node3D:
	var n := Node3D.new()
	n.name = "Kuulokkeet"
	var pts := []
	for i in 17:
		var a := PI * i / 16.0
		pts.append(Vector3(cos(a) * 0.07, 0.017 - 0.0135 * sin(a), 0.004 - sin(a) * 0.09))
	K.putkiketju(n, pts, 0.0022, K.kromi(), 8)
	for s: float in [-1.0, 1.0]:
		# Vaahtomuovityyny makaa pöydällä lappeellaan, kuori päällä.
		S.osa(n, Kivi.sorvi([Vector2(0.0, 0.0), Vector2(0.019, 0.0), Vector2(0.0235, 0.004), Vector2(0.0235, 0.009), Vector2(0.019, 0.0135), Vector2(0.0, 0.0135)], 28),
			Vector3(s * 0.07, 0.0, 0.008), aine(Color(0.93, 0.4, 0.08), 0.95))
		S.osa(n, Kivi.sorvi([Vector2(0.0, 0.0), Vector2(0.0155, 0.0), Vector2(0.0145, 0.0045), Vector2(0.0, 0.0055)], 24), Vector3(s * 0.07, 0.0133, 0.008), aine(Color(0.1, 0.1, 0.11), 0.45))
	return n


## Kolmen pistorasian jatkojohto lattialla, pituus x-suunnassa. Portit a, b ja c ylöspäin; johto = piste, josta seinäjohto lähtee.
static func jatkojohto() -> Node3D:
	var n := Node3D.new()
	n.name = "Jatkojohto"
	var valk := aine(Color(0.9, 0.89, 0.85), 0.42)
	S.osa(n, S.pehmuste(Vector3(0.27, 0.024, 0.056), 0.006), Vector3(0, 0.0125, 0), valk)
	var portit := {}
	for q in 3:
		# Rasian kaulus koholla rungosta, pohja 11 mm reunaa alempana.
		var tf := Transform3D(Basis(Vector3.UP, PI / 4.0) * Basis(Vector3(1, 0, 0), -PI / 2.0), Vector3(-0.09 + q * 0.064, 0.0375, 0))
		portit["abc"[q]] = tf
		S.osa(n, Kivi.sorvi([Vector2(0.0275, 0.018), Vector2(0.0265, 0.036), Vector2(0.0255, 0.0385), Vector2(0.0222, 0.0385), Vector2(0.0208, 0.0268), Vector2(0.0, 0.0268)], 36), tf.origin * Vector3(1, 0, 1), valk)
		liitin(n, "schuko", tf)
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.6, 0.05, 0.03)
	m.emission_enabled = true
	m.emission = Color(1.0, 0.15, 0.05)
	m.emission_energy_multiplier = 1.2
	S.osa(n, S.pehmuste(Vector3(0.018, 0.008, 0.026), 0.002), Vector3(0.104, 0.027, 0), m)
	S.osa(n, B.cyl(0.0052, 0.0085, 0.03, 14), Vector3(0.148, 0.0125, 0), valk, Vector3(0, 0, -90))
	n.set_meta("portit", portit)
	n.set_meta("johto", Vector3(0.162, 0.0125, 0))
	return n


## Rullalle kieritty johto (vara päätteen kannella): viisi kierrosta ja pistokkeet päällä. Makaa tasolla y = 0.
static func kieppi(laji: String, siemen := 1) -> Node3D:
	var n := Node3D.new()
	n.name = "Kieppi_" + laji
	n.set_meta("laji", laji)
	var rng := RandomNumberGenerator.new()
	rng.seed = siemen
	var r: float = JOHTO_R[laji]
	var ph := rng.randf() * TAU
	var pts := PackedVector3Array()
	for i in 5 * 26 + 8:
		var a := TAU * i / 26.0 + ph
		var kierros := i / 26.0
		var sade := 0.083 + 0.007 * sin(kierros * 2.6 + ph) + 0.005 * sin(a * 2.0 + kierros * 0.9)
		pts.append(Vector3(cos(a) * sade, r + kierros * r * 1.05 + 0.0015 * sin(a * 3.0 + kierros), sin(a) * sade * 0.94))
	var am := ArrayMesh.new()
	johtoverkko(am, pts, r, 7)
	var mi := MeshInstance3D.new()
	mi.mesh = am
	mi.material_override = aine(JOHTO_VARI[laji], 0.55)
	n.add_child(mi)
	var mallit: Array = {"xlr": ["xlr_n", "xlr"], "jakki": ["mini", "jakki"], "speakon": ["speakon", "speakon"], "virta": ["schuko", "virta"]}[laji]
	for q in 2:
		var p := pts[0] if q == 0 else pts[pts.size() - 1]
		var t := (pts[0] - pts[1]).normalized() if q == 0 else (pts[pts.size() - 1] - pts[pts.size() - 2]).normalized()
		t = (t * Vector3(1, 0, 1)).normalized()
		var pi := pistoke(mallit[q])
		var bz := -t
		pi.transform = Transform3D(Basis(Vector3.UP.cross(bz), Vector3.UP, bz), Vector3(p.x, maxf(p.y, OTE_R[mallit[q]] + 0.001), p.z) + t * pistokkeen_pituus(mallit[q]))
		n.add_child(pi)
	S.osa(n, B.boxm(Vector3(0.03, 0.03, 0.016)), Vector3(cos(ph + 2.0) * 0.083, 0.0125, sin(ph + 2.0) * 0.079), aine(Color(0.02, 0.02, 0.022), 0.9), Vector3(0, -rad_to_deg(ph + 2.0), 0))  # tarranauha
	return n


## Suojamaadoitettu pistorasia seinällä (+Z ulos seinästä, origo seinän pinnassa). Meta "portit" = {"a"}.
static func seinarasia() -> Node3D:
	var n := Node3D.new()
	n.name = "Seinarasia"
	var valk := aine(Color(0.93, 0.92, 0.88), 0.4)
	S.osa(n, S.pehmuste(Vector3(0.082, 0.082, 0.011), 0.004), Vector3(0, 0, 0.005), valk)
	S.osa(n, Kivi.sorvi([Vector2(0.0275, 0.0), Vector2(0.0265, 0.018), Vector2(0.0255, 0.0205), Vector2(0.0222, 0.0205), Vector2(0.0208, 0.0088), Vector2(0.0, 0.0088)], 36), Vector3.ZERO, valk, Vector3(90, 0, 0))
	var tf := Transform3D(Basis.IDENTITY, Vector3(0, 0, 0.0195))
	liitin(n, "schuko", tf)
	n.set_meta("portit", {"a": tf})
	return n


## Santun kytkentälappu ruutupaperilla (A4 vaakaan, pinta +Y, yläreuna -Z): tussilla piirretty kaavio.
static func lappu() -> Node3D:
	var n := Node3D.new()
	n.name = "Lappu"
	var lev := 0.297
	var syv := 0.21
	var kuva := Image.create(149, 105, false, Image.FORMAT_RGB8)
	kuva.fill(Color(0.95, 0.94, 0.88))
	for x in 149:
		for y in 105:
			if x % 5 == 2 or y % 5 == 2:
				kuva.set_pixel(x, y, Color(0.78, 0.84, 0.9))
	kuva.generate_mipmaps()
	var pap := StandardMaterial3D.new()
	pap.albedo_texture = ImageTexture.create_from_image(kuva)
	pap.roughness = 0.95
	pap.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	var q := PlaneMesh.new()
	q.size = Vector2(lev, syv)
	S.osa(n, q, Vector3(0, 0.0012, 0), pap)
	for k: Array in [[-0.14, -0.098, 32.0], [0.14, -0.098, -32.0]]:  # teipinpalat
		S.osa(n, B.boxm(Vector3(0.04, 0.0004, 0.014)), Vector3(k[0], 0.0016, k[1]), aine(Color(0.88, 0.82, 0.62), 0.6), Vector3(0, k[2], 0))
	var sini := Color(0.08, 0.12, 0.42)
	var puna := Color(0.72, 0.08, 0.06)
	var makaa := Vector3(-90, 0, 0)
	var y := 0.0022
	var t := func(teksti: String, x: float, z: float, kork: float, c := Color(0.08, 0.12, 0.42)) -> void:
		merkinta(n, teksti, Vector3(x, y, z), kork, c, makaa, "tussi")
	var viiva := func(a: Vector2, b: Vector2, c: Color) -> void:
		var d := b - a
		S.osa(n, B.boxm(Vector3(d.length(), 0.0003, 0.0012)), Vector3((a.x + b.x) / 2.0, 0.0017, (a.y + b.y) / 2.0), aine(c, 0.8), Vector3(0, -rad_to_deg(d.angle()), 0))
	var nuoli := func(a: Vector2, b: Vector2, c: Color) -> void:
		viiva.call(a, b, c)
		var d := (b - a).normalized()
		for s: float in [-0.5, 0.5]:
			viiva.call(b, b - d.rotated(s) * 0.007, c)
	var laatikko := func(x: float, z: float, l: float, k: float) -> void:
		var nurkat := [Vector2(x - l, z - k), Vector2(x + l, z - k), Vector2(x + l, z + k), Vector2(x - l, z + k)]
		for i in 4:
			viiva.call(nurkat[i], nurkat[(i + 1) % 4], sini)
	t.call("PA-KYTKENTÄ", -0.062, -0.086, 0.0125)
	for l: Array in [["WALKMAN", -0.112, -0.045, 0.03], ["MIKSERI", -0.02, -0.045, 0.03], ["PÄÄTE", 0.066, -0.045, 0.024]]:
		laatikko.call(l[1], l[2], l[3], 0.012)
		t.call(l[0], l[1], l[2], 0.0074)
	for z: float in [-0.066, -0.024]:
		laatikko.call(0.124, z, 0.0195, 0.0105)
		t.call("KAIUTIN", 0.124, z, 0.0052)
	nuoli.call(Vector2(-0.08, -0.045), Vector2(-0.053, -0.045), puna)
	t.call("NAUHA 2", -0.066, -0.0605, 0.0058, puna)
	nuoli.call(Vector2(0.012, -0.05), Vector2(0.04, -0.05), sini)
	nuoli.call(Vector2(0.012, -0.04), Vector2(0.04, -0.04), sini)
	t.call("L -> A", 0.026, -0.0575, 0.0062)
	t.call("R -> B", 0.026, -0.0315, 0.0062)
	nuoli.call(Vector2(0.091, -0.05), Vector2(0.105, -0.062), Color(0.85, 0.36, 0.05))
	nuoli.call(Vector2(0.091, -0.04), Vector2(0.105, -0.028), Color(0.85, 0.36, 0.05))
	t.call("Mikki 1:een, liuku ALAS! (kiertää)", -0.028, 0.002, 0.0078)
	t.call("Virrat jatkojohosta.", -0.0725, 0.02, 0.0078)
	t.call("1. MIKSERI päälle   2. PÄÄTE päälle", -0.02, 0.042, 0.0092, puna)
	viiva.call(Vector2(-0.132, 0.0505), Vector2(0.092, 0.0495), puna)
	t.call("Sitten liuku 2 ja MASTER, vihreelle.", -0.022, 0.064, 0.0078)
	t.call("EI PUNASELLE!  t. Santtu", 0.03, 0.084, 0.0088)
	return n
