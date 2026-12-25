extends RefCounted
## Paapelin mökin sisätilan osat (mokki_interior.gd): lasiovi, keittiön kehysovet ja syvennetty tiskipöytä, liesikupu, takka tulipesineen,
## kaakeliuuni, vuodesohva, kerrossänky, PA-laitteet ja pienet tavarat. Yhteiset osat tulevat kirjastoista (kalusteet.gd, sisustus.gd,
## ravintola.gd, olohuone.gd); tässä on vain se, mitä niissä ei ole.
## Esikuvat (vain malliksi, kuvia ei ole käytetty pelissä):
## - mökin keittiö: mtvuutiset.fi/artikkeli/mokkikeittion-uusi-ilme/3222694 (valkoiset kehysovet, joissa on pystyuritettu peili, puinen
##   työtaso, kruunulista, tavarat yläkaappien päällä, mukihylly koukkuineen, ruutukappa ikkunassa);
## - tupa: mtvuutiset.fi/artikkeli/mokin-oleskelutilojen-muutos/3224082 (vuodesohvat tyynyineen, räsymatot, halkokori, seinävalaisin);
## - kaakeliuuni: Wikimedia Commons "Tuirantie 1 Stove Oulu 20180626 02.jpg" (luokka Tiled stoves in Finland: valurautainen pariluukku ja
##   sen alla pyöreä ilmaluukku);
## - mikseri: Commons "Dynacord PowerMate 600.jpg" ja "Peavey XR 2012 Powered Console.jpg" (nuppirivit, valkoiset ja punaiset liu'ut,
##   merkintäteippi, graafinen taajuuskorjain oikeassa yläkulmassa). Ei tuotemerkkejä.
## Sopimus kuten kirjastoissa: juuri lattialla tai seinän pinnassa, +Z = etupuoli.

const B := preload("res://scripts/build.gd")
const K := preload("res://scripts/kalusteet.gd")
const S := preload("res://scripts/sisustus.gd")
const Ravintola := preload("res://scripts/ravintola.gd")
const Muoto := preload("res://scripts/muoto.gd")
const Puupinta := preload("res://scripts/puupinta.gd")

const VALKO := Color(0.95, 0.94, 0.9)
const KAAPPI := Color(0.94, 0.93, 0.89)  # kuten mokki_interior.gd KAAPPI
const RUNKO := Color(0.78, 0.77, 0.73)
const VETIN := Color(0.5, 0.33, 0.18)
const MANTY := Color(0.72, 0.52, 0.3)  # kuten mokki_interior.gd PINE
const MESSINKI := Color(0.78, 0.6, 0.28)
const RAUTA := Color(0.1, 0.1, 0.1)

## Liekki: kartion pinta lepattaa sitä enemmän, mitä korkeammalla kohta on (y = 0 tyvessä, h kärjessä). Väri kulkee tyven keltaisesta kärjen
## punaoranssiin. Laskettu väri muunnetaan OUTPUT_IS_SRGB-ehdolla (docs/kehitys.md, "Värit varjostimessa").
const LIEKKI := """
shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;
uniform float h = 0.3;
uniform float vaihe = 0.0;
uniform vec3 tyvi = vec3(1.0, 0.86, 0.42);
uniform vec3 karki = vec3(0.95, 0.3, 0.06);
varying float u;
void vertex() {
	u = clamp(VERTEX.y / h, 0.0, 1.0);
	float t = TIME * 6.0 + vaihe * 2.7;
	VERTEX.x += u * u * 0.05 * (sin(t + u * 5.0) + 0.5 * sin(t * 1.9 + u * 9.0 + vaihe));
	VERTEX.z += u * u * 0.03 * sin(t * 1.3 + u * 6.0 + 1.0);
	VERTEX.y *= 0.92 + 0.12 * sin(t * 0.8 + vaihe * 1.7);
}
void fragment() {
	vec3 c = mix(tyvi, karki, smoothstep(0.15, 0.95, u));
	ALBEDO = OUTPUT_IS_SRGB ? c : pow(c, vec3(2.2));
}
"""

static var _mat := {}


# --- Pinnat ---------------------------------------------------------------------------------------------------------

## Pistevärinen pinta (S.Era) omalla karheudella: maalattu puu 0,5, posliini 0,2, muovi 0,6.
static func pinta(karheus := 0.5) -> StandardMaterial3D:
	var avain := "vari|%.2f" % karheus
	if not _mat.has(avain):
		var m := StandardMaterial3D.new()
		m.vertex_color_use_as_albedo = true
		m.vertex_color_is_srgb = true
		m.roughness = karheus
		_mat[avain] = m
	return _mat[avain]


static func vari(c: Color, karheus := 0.6) -> StandardMaterial3D:
	var avain := "yksi|%s|%.2f" % [c.to_html(), karheus]
	if not _mat.has(avain):
		var m := StandardMaterial3D.new()
		m.albedo_color = c
		m.roughness = karheus
		_mat[avain] = m
	return _mat[avain]


static func _liekkimat(h: float, vaihe: float, tyvi: Color, karki: Color) -> ShaderMaterial:
	if not _mat.has("liekki"):
		var s := Shader.new()
		s.code = LIEKKI
		_mat["liekki"] = s
	var m := ShaderMaterial.new()
	m.shader = _mat["liekki"]
	m.set_shader_parameter("h", h)
	m.set_shader_parameter("vaihe", vaihe)
	m.set_shader_parameter("tyvi", Vector3(tyvi.r, tyvi.g, tyvi.b))
	m.set_shader_parameter("karki", Vector3(karki.r, karki.g, karki.b))
	return m


static func _pehmea(mi: MeshInstance3D) -> MeshInstance3D:
	mi.set_meta("pehmea", true)
	return mi


static func _varjoton(mi: MeshInstance3D) -> MeshInstance3D:
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi


## Huoneen osat lohkoittain (solu metriä) ja materiaaleittain yhteen, muuttujissa olevat solmut (refs) säästäen: emali-, kromi- ja muut
## StandardMaterial3D-perusmuodot sekä akselinsuuntaiset puulaatikot (K.puu), joiden syyt lasketaan huoneen kehyksessä (90 astetta käännetyn
## kalusteen puulle vaihdetaan syiden akseli). Tavalliset B.mat-värit jäävät huoneen omalle yhdistykselle (mokki_interior.gd _yhdista),
## kankaat, seinäpinnat, läpinäkyvät ja pehmeät osat ennalleen.
static func yhdista(juuri: Node3D, refs: Dictionary, solu := 3.0) -> int:
	var erat := {}
	for mi: MeshInstance3D in juuri.find_children("*", "MeshInstance3D", true, false):
		if refs.has(mi) or mi.layers != 1 or not mi.visible or mi.get_child_count() > 0 or not (mi.mesh is PrimitiveMesh) or mi.has_meta("pehmea"):
			continue
		var xf := mi.transform
		var a: Node = mi.get_parent()
		while a != juuri and a is Node3D and a.get_script() == null and (a as Node3D).visible and not refs.has(a):
			xf = (a as Node3D).transform * xf
			a = a.get_parent()
		if a != juuri:
			continue
		var mat: Material = _yhdistettava(mi, xf)
		if mat == null:
			continue
		var avain := [mat, floori(xf.origin.x / solu), floori(xf.origin.z / solu), mi.cast_shadow]
		if not erat.has(avain):
			erat[avain] = []
		(erat[avain] as Array).append([mi, xf])
	var n := 0
	for avain: Array in erat:
		var osat: Array = erat[avain]
		if osat.size() < 2:
			continue
		var b := B.Batch.new()
		for o: Array in osat:
			var mi: MeshInstance3D = o[0]
			b.add(mi.mesh as PrimitiveMesh, o[1], Color.WHITE)
			mi.get_parent().remove_child(mi)
			mi.free()
			n += 1
		var y := MeshInstance3D.new()
		y.name = "Yhdistetty"
		y.mesh = b.commit()
		y.material_override = avain[0]
		y.cast_shadow = avain[3]
		juuri.add_child(y)
	return n


## Materiaali, jolla osa yhdistetään (null = jää omaksi kappaleekseen). xf = osan muunnos huoneen kehykseen.
static func _yhdistettava(mi: MeshInstance3D, xf: Transform3D) -> Material:
	var sm := mi.material_override as StandardMaterial3D
	if sm != null:
		var tavallinen := is_equal_approx(sm.roughness, 0.85) and sm.metallic == 0.0 and not sm.emission_enabled \
				and sm.shading_mode == BaseMaterial3D.SHADING_MODE_PER_PIXEL
		return null if tavallinen or sm.transparency != BaseMaterial3D.TRANSPARENCY_DISABLED else sm
	var m := mi.material_override as ShaderMaterial
	if m == null or m.shader != K._shader("puu") or not (mi.mesh is BoxMesh) or m.get_shader_parameter("tiheys") != null:
		return null
	for v: Vector3 in [xf.basis.x, xf.basis.y, xf.basis.z]:
		if absf(v.length() - 1.0) > 0.001 or absf(v[v.abs().max_axis_index()]) < 0.9999:
			return null  # vino osa (leikkuulauta, tuolin selkänoja)
	var ax := int(m.get_shader_parameter("akseli"))
	var uusi := xf.basis[ax].abs().max_axis_index()
	return m if uusi == ax else K.puu(m.get_shader_parameter("vari"), uusi, float(m.get_shader_parameter("karheus")))


# --- Ovi, ikkunat ja verhot -----------------------------------------------------------------------------------------

## Ikkunoiden taivas kellon mukaan (S.paivita_taivas) ja piha nurmena (kirjaston piha on kaupungin harmaa).
static func paivita_taivas(ikkunat: Array, kello_min: float) -> void:
	S.paivita_taivas(ikkunat, kello_min)
	var e := 26.0 + 30.0 * cos((kello_min - 13.5 * 60.0) / 1440.0 * TAU)
	for n: Node3D in ikkunat:
		((n.get_meta("taivas") as Array)[2] as StandardMaterial3D).albedo_color = Color(0.05, 0.08, 0.06).lerp(Color(0.38, 0.46, 0.27), clampf(e / 20.0, 0.0, 1.0))


## Valkoinen lasiovi seinän aukossa w x h (juuri aukon alareunan keskellä seinän sisäpinnassa): karmi ja vuorilaudat, lehden iso lasi, alla
## umpipeili, pitsikappa lasin yläosassa, painike +X:n puolella, saranat ja kynnys. Meta "taivas" kuten S.ikkuna.
static func lasiovi(w := 1.0, h := 2.1) -> Node3D:
	var n := Node3D.new()
	n.name = "Lasiovi"
	var m := K.emali(VALKO)
	var t := S.T
	for sx: float in [-1.0, 1.0]:
		S.laatikko(n, Vector3(0.05, h, t), Vector3(sx * (w / 2.0 - 0.025), h / 2.0, -t / 2.0), m)
		S.laatikko(n, Vector3(0.08, h + 0.08, 0.02), Vector3(sx * (w / 2.0 + 0.035), (h + 0.08) / 2.0, 0.01), m)
	S.laatikko(n, Vector3(w, 0.05, t), Vector3(0, h - 0.025, -t / 2.0), m)
	S.laatikko(n, Vector3(w + 0.15, 0.08, 0.02), Vector3(0, h + 0.04, 0.01), m)
	S.puu(n, Vector3(w, 0.022, t + 0.01), Vector3(0, 0.011, -t / 2.0), Color(0.45, 0.32, 0.2))
	var lw := w - 0.11
	var lh := h - 0.08
	var z := -0.045
	var y0 := 0.025
	for sx: float in [-1.0, 1.0]:
		S.laatikko(n, Vector3(0.11, lh, 0.045), Vector3(sx * (lw / 2.0 - 0.055), y0 + lh / 2.0, z), m)
	for q: Array in [[0.09, 0.18], [0.56, 0.12], [lh - 0.06, 0.12]]:  # ala-, väli- ja yläpuu [keskikohta, korkeus]
		S.laatikko(n, Vector3(lw - 0.22, q[1], 0.045), Vector3(0, y0 + float(q[0]), z), m)
	S.laatikko(n, Vector3(lw - 0.22, 0.33, 0.02), Vector3(0, y0 + 0.34, z), K.emali(VALKO.darkened(0.08)))
	S.laatikko(n, Vector3(lw - 0.3, 0.25, 0.032), Vector3(0, y0 + 0.34, z), m)
	var lasi_y0 := y0 + 0.62
	var lasi_y1 := y0 + lh - 0.12
	var lc := (lasi_y0 + lasi_y1) / 2.0
	S.laatikko(n, Vector3(lw - 0.22, lasi_y1 - lasi_y0, 0.006), Vector3(0, lc, z), K.lasi(Color(0.78, 0.86, 0.95), 0.2))
	var lista := K.emali(VALKO.darkened(0.1))
	for sx: float in [-1.0, 1.0]:
		S.laatikko(n, Vector3(0.014, lasi_y1 - lasi_y0, 0.012), Vector3(sx * (lw / 2.0 - 0.117), lc, z + 0.012), lista)
		S.laatikko(n, Vector3(lw - 0.22, 0.014, 0.012), Vector3(0, lasi_y1 - 0.007 if sx > 0.0 else lasi_y0 + 0.007, z + 0.012), lista)
	var kappa := S.osa(n, S._laskokset(lw - 0.2, 0.34), Vector3(0, lasi_y1 + 0.01, z + 0.05), K.pitsi(Color(0.97, 0.96, 0.91), 0.04))
	kappa.scale.z = 0.55
	K.putki(n, Vector3(-lw / 2.0 + 0.07, lasi_y1 + 0.01, z + 0.05), Vector3(lw / 2.0 - 0.07, lasi_y1 + 0.01, z + 0.05), 0.005, K.kromi())
	var kx := lw / 2.0 - 0.055
	S.laatikko(n, Vector3(0.036, 0.17, 0.006), Vector3(kx, 1.0, z + 0.025), K.kromi())
	K.putkiketju(n, [Vector3(kx, 1.03, z + 0.025), Vector3(kx, 1.03, z + 0.062), Vector3(kx - 0.12, 1.03, z + 0.064)], 0.009, K.kromi())
	for y: float in [0.25, 1.1, h - 0.3]:
		S.osa(n, B.cyl(0.009, 0.009, 0.1, 8), Vector3(-lw / 2.0 - 0.008, y, z + 0.026), K.kromi())
	n.set_meta("taivas", S._maisema(n, Vector2(w, h - 0.2), Vector3(0, 0.2, 0), 0.4))
	return n


## Ruutukappa tangossa keittiön ikkunan yllä (juuri tangon keskellä seinän pinnassa).
static func kappaverho(w: float, h: float, mat: Material) -> Node3D:
	var n := Node3D.new()
	n.name = "Kappaverho"
	S.osa(n, S._laskokset(w, h), Vector3(0, 0, 0.055), mat)
	K.putki(n, Vector3(-w / 2.0 - 0.01, 0.004, 0.055), Vector3(w / 2.0 + 0.01, 0.004, 0.055), 0.008, K.puu(MANTY, 0))
	return n


## Suljettu verho ikkunaan, jonka takana sisällä onkin kaappien selkä (ks. mokki_interior.gd _build_portal_view): laskostettu kangas ja
## alareunan pitsi. Näkyy vain ulkoa, juuri ikkunan keskellä.
static func suljettu_verho(w: float, h: float) -> Node3D:
	var n := Node3D.new()
	n.name = "SuljettuVerho"
	var kangas := StandardMaterial3D.new()
	kangas.albedo_color = Color(0.9, 0.87, 0.77)
	kangas.roughness = 0.95
	kangas.emission_enabled = true  # huoneen valo kuultaa kankaan läpi
	kangas.emission = Color(0.9, 0.8, 0.6)
	kangas.emission_energy_multiplier = 0.18
	for sx: float in [-1.0, 1.0]:
		_varjoton(S.osa(n, S._laskokset(w / 2.0 + 0.02, h), Vector3(sx * w / 4.0, h / 2.0, 0), kangas))
	return n


## Sisäikkuna tuvan ja makuuhuoneen välissä (juuri keskellä seinän pinnassa): karmi, kaksi ruutua, haat, ikkunalauta ja pitsinen kahviverho.
static func sisaikkuna(w: float, h: float) -> Node3D:
	var n := Node3D.new()
	n.name = "Sisaikkuna"
	var m := K.emali(VALKO)
	S.laatikko(n, Vector3(w - 0.08, h - 0.08, 0.008), Vector3(0, 0, 0.006), vari(Color(0.36, 0.42, 0.45), 0.12))
	for s: float in [-1.0, 1.0]:
		S.laatikko(n, Vector3(w + 0.02, 0.07, 0.04), Vector3(0, s * (h - 0.05) / 2.0, 0.02), m)
		S.laatikko(n, Vector3(0.07, h - 0.09, 0.04), Vector3(s * (w - 0.05) / 2.0, 0, 0.02), m)
		S.laatikko(n, Vector3(0.022, h - 0.12, 0.024), Vector3(s * 0.034, 0, 0.018), m)
		S.laatikko(n, Vector3(0.012, 0.06, 0.02), Vector3(s * 0.034, -h * 0.12, 0.036), K.kromi())
	S.laatikko(n, Vector3(0.05, h - 0.12, 0.016), Vector3(0, 0, 0.012), m)
	S.laatikko(n, Vector3(w + 0.1, 0.022, 0.1), Vector3(0, -h / 2.0 - 0.012, 0.05), m)
	for s: float in [-1.0, 1.0]:
		var v := S.osa(n, S._laskokset(w / 2.0 - 0.06, h * 0.48), Vector3(s * (w / 4.0), 0.02, 0.058), K.pitsi(Color(0.97, 0.96, 0.91), 0.045))
		v.scale.z = 0.5
	K.putki(n, Vector3(-w / 2.0, 0.022, 0.058), Vector3(w / 2.0, 0.022, 0.058), 0.005, K.rosteri(MESSINKI))
	return n


# --- Keittiö --------------------------------------------------------------------------------------------------------

## Kehysovi tai laatikon etulevy (etupinta tasossa c.z, etu +Z). Ovessa kehys ja pystyuritettu peili, laatikossa kapea kehys ja sileä peili.
static func etulevy(e: S.Era, c: Vector3, koko: Vector2) -> void:
	var w := koko.x
	var h := koko.y
	var ovi := h > 0.3
	var f := minf(0.052, w * 0.2) if ovi else 0.026
	e.laatikko(Vector3(w, h, 0.013), c + Vector3(0, 0, -0.0135), KAAPPI.darkened(0.05))
	for s: float in [-1.0, 1.0]:
		e.laatikko(Vector3(f, h, 0.02), c + Vector3(s * (w - f) / 2.0, 0, -0.01), KAAPPI)
		e.laatikko(Vector3(w - 2.0 * f, f, 0.02), c + Vector3(0, s * (h - f) / 2.0, -0.01), KAAPPI)
	if ovi:
		var pw := w - 2.0 * f
		var n := maxi(2, roundi(pw / 0.062))
		for i in range(1, n):
			e.laatikko(Vector3(0.007, h - 2.0 * f, 0.002), c + Vector3(-pw / 2.0 + pw * i / n, 0, -0.0068), KAAPPI.darkened(0.24))
	# Kehyksen varjo peilin ylä- ja sivureunassa
	e.laatikko(Vector3(w - 2.0 * f, 0.005, 0.002), c + Vector3(0, h / 2.0 - f - 0.0025, -0.0066), KAAPPI.darkened(0.36))
	e.laatikko(Vector3(0.004, h - 2.0 * f, 0.002), c + Vector3(-w / 2.0 + f + 0.002, 0, -0.0066), KAAPPI.darkened(0.3))


## Puinen vedin kahdella tapilla (p = kiinnityskohta oven etupinnassa).
static func vedin(e: S.Era, p: Vector3, pit := 0.13, pysty := false) -> void:
	var ak := Vector3(0, 1, 0) if pysty else Vector3(1, 0, 0)
	e.lierio(0.0095, 0.0095, pit, p + Vector3(0, 0, 0.026), VETIN, Vector3.ZERO if pysty else Vector3(0, 0, 90), 10)
	for s: float in [-1.0, 1.0]:
		e.lierio(0.006, 0.0075, 0.024, p + ak * s * (pit / 2.0 - 0.02) + Vector3(0, 0, 0.012), VETIN.darkened(0.15), Vector3(90, 0, 0), 8)


## Alakaappirivin etulevyt: ovet = [[x alku, x loppu, laji: 0 ovi, 1 laatikosto, 2 kapea vetokaappi], ...], zf = etupinta.
static func alakaapit(ovet: Array, zf: float) -> Node3D:
	var n := Node3D.new()
	n.name = "Alakaapit"
	var e := S.Era.new()
	for d: Array in ovet:
		var a: float = d[0] + 0.003
		var b: float = d[1] - 0.003
		var x := (a + b) / 2.0
		if int(d[2]) == 1:
			for k in 4:
				var y0 := 0.12 + k * 0.185
				etulevy(e, Vector3(x, y0 + 0.0895, zf), Vector2(b - a, 0.179))
				vedin(e, Vector3(x, y0 + 0.095, zf - 0.007))
		elif int(d[2]) == 2:
			etulevy(e, Vector3(x, 0.49, zf), Vector2(b - a, 0.74))
			vedin(e, Vector3(x, 0.76, zf - 0.007), 0.13, true)
		else:
			etulevy(e, Vector3(x, 0.49, zf), Vector2(b - a, 0.74))
			vedin(e, Vector3(x, 0.834, zf), minf(0.13, b - a - 0.08))
	e.valmis(n, "Etulevyt", pinta(0.45))
	return n


## Yläkaappien ovet ja kruunulista. kaapit = [[x alku, x loppu, ovia], ...], ryhmat = yhtenäiset rivit [[x0, x1], ...], y0..y1 kaapin
## korkeus, zw seinä, ud syvyys. Päällä pölyinen kansi, jonka päällä säilytetään astioita (kamera katsoo ylhäältä).
static func ylakaapit(kaapit: Array, ryhmat: Array, y0: float, y1: float, zw: float, ud: float) -> Node3D:
	var n := Node3D.new()
	n.name = "Ylakaapit"
	var e := S.Era.new()
	var zf := zw + ud + 0.02
	for u: Array in kaapit:
		var dw: float = (float(u[1]) - float(u[0])) / int(u[2])
		for k in int(u[2]):
			var a: float = float(u[0]) + k * dw + 0.003
			var b := a + dw - 0.006
			etulevy(e, Vector3((a + b) / 2.0, (y0 + y1) / 2.0, zf), Vector2(b - a, y1 - y0 - 0.02))
			vedin(e, Vector3(b - 0.028 if k % 2 == 0 else a + 0.028, y0 + 0.12, zf), 0.11, true)
	for g: Array in ryhmat:
		var gx := (float(g[0]) + float(g[1])) / 2.0
		var gl := float(g[1]) - float(g[0])
		e.laatikko(Vector3(gl, 0.008, ud + 0.02), Vector3(gx, y1 + 0.004, zw + (ud + 0.02) / 2.0), Color(0.74, 0.7, 0.62))
		for q: Array in [[0.012, 0.022, 0.0], [0.03, 0.02, 0.022]]:  # kruunulista kahtena portaana [ulkonema, korkeus, alku]
			var ul: float = q[0]
			var yy: float = y1 + float(q[2]) + float(q[1]) / 2.0
			e.laatikko(Vector3(gl + 2.0 * ul, q[1], 0.03 + ul), Vector3(gx, yy, zf + (ul - 0.03) / 2.0), KAAPPI.lightened(0.02))
			for s: float in [-1.0, 1.0]:
				e.laatikko(Vector3(0.02 + ul, q[1], ud), Vector3(gx + s * (gl / 2.0 + (ul - 0.02) / 2.0), yy, zw + ud / 2.0), KAAPPI)
	e.valmis(n, "Ovet", pinta(0.45))
	return n


## Tavarat yläkaappien päällä (x0..x1 rivin väli, y pinta, z keskilinja): pärekori, emalipata, kakkuvuoka, kahvipannu ja peltipurkit.
static func kaapin_paalliset(p: Node3D, x0: float, x1: float, y: float, z: float, siemen: int) -> void:
	var e := S.Era.new()
	var m := Muoto.new()
	var kori := K.kangas(Color(0.62, 0.46, 0.27), 3, Color(0.52, 0.37, 0.2), Color(0.72, 0.56, 0.35), 0.018)
	var jono := [0, 1, 2, 3, 4] if siemen == 0 else [3, 2, 0]
	for i in jono.size():
		var c := Vector3(lerpf(x0, x1, (i + 0.5) / jono.size()), y, z + (0.02 if i % 2 == 0 else -0.03))
		match int(jono[i]):
			0:  # pärekori sankoineen
				var renkaat := []
				for q: Vector2 in [Vector2(0.86, 0.0), Vector2(0.95, 0.05), Vector2(1.0, 0.11), Vector2(0.93, 0.11), Vector2(0.8, 0.015)]:
					renkaat.append(Muoto.soikio(c + Vector3(0, q.y, 0), Vector3(0.16 * q.x, 0, 0), Vector3(0, 0, 0.105 * q.x), 20, 4.0))
				m.loft(renkaat, kori)
				m.putki([c + Vector3(-0.155, 0.1, 0), c + Vector3(-0.1, 0.165, 0), c + Vector3(0, 0.185, 0), c + Vector3(0.1, 0.165, 0), c + Vector3(0.155, 0.1, 0)], 0.007, kori, 6)
			1:  # sininen emalipata
				e.lierio(0.105, 0.098, 0.11, c + Vector3(0, 0.055, 0), Color(0.2, 0.36, 0.62), Vector3.ZERO, 22)
				e.lierio(0.03, 0.106, 0.02, c + Vector3(0, 0.12, 0), Color(0.24, 0.41, 0.68), Vector3.ZERO, 22)
				e.pallo(0.013, c + Vector3(0, 0.138, 0), Color(0.1, 0.1, 0.1))
				for s: float in [-1.0, 1.0]:
					e.laatikko(Vector3(0.03, 0.012, 0.055), c + Vector3(s * 0.115, 0.085, 0), Color(0.1, 0.1, 0.1))
			2:  # kakkuvuoka: uritettu kartio reikineen
				for k in 12:
					var a := k * TAU / 12.0
					e.lierio(0.024, 0.018, 0.075, c + Vector3(cos(a) * 0.075, 0.0375, sin(a) * 0.075), Color(0.78, 0.5, 0.28).darkened(0.12 * float(k % 2)), Vector3.ZERO, 8)
				e.lierio(0.075, 0.07, 0.07, c + Vector3(0, 0.035, 0), Color(0.62, 0.38, 0.2), Vector3.ZERO, 18)
				e.lierio(0.018, 0.026, 0.09, c + Vector3(0, 0.045, 0), Color(0.72, 0.46, 0.25), Vector3.ZERO, 12)
			3:  # vanha kahvipannu
				m.sorvi(c, Vector3.UP, [Vector2(0, 0), Vector2(0.078, 0), Vector2(0.08, 0.015), Vector2(0.05, 0.115), Vector2(0.052, 0.12), Vector2(0.04, 0.135), Vector2(0, 0.142)],
					K.emali(Color(0.72, 0.16, 0.12)), 20)
				m.putki([c + Vector3(0.062, 0.03, 0), c + Vector3(0.1, 0.07, 0), c + Vector3(0.118, 0.115, 0)], func(t: float) -> float: return lerpf(0.018, 0.008, t), K.emali(Color(0.72, 0.16, 0.12)), 8)
				m.putki([c + Vector3(-0.05, 0.11, 0), c + Vector3(-0.1, 0.105, 0), c + Vector3(-0.105, 0.055, 0), c + Vector3(-0.07, 0.03, 0)], 0.007, vari(Color(0.08, 0.08, 0.08)), 6)
				e.pallo(0.011, c + Vector3(0, 0.15, 0), Color(0.08, 0.08, 0.08))
			_:  # kaksi peltipurkkia
				for s: float in [-1.0, 1.0]:
					var h := 0.15 if s < 0.0 else 0.11
					var c2 := c + Vector3(s * 0.058, 0, s * 0.02)
					var v := Color(0.85, 0.72, 0.32) if s < 0.0 else Color(0.34, 0.5, 0.36)
					e.lierio(0.05, 0.05, h, c2 + Vector3(0, h / 2.0, 0), v, Vector3.ZERO, 18)
					e.lierio(0.0505, 0.0505, h * 0.35, c2 + Vector3(0, h * 0.5, 0), Color(0.93, 0.9, 0.8), Vector3.ZERO, 18)
					e.lierio(0.052, 0.052, 0.016, c2 + Vector3(0, h + 0.006, 0), v.darkened(0.25), Vector3.ZERO, 18)
	e.valmis(p, "Paalliset", pinta(0.3))
	m.solmu(p, "KoritJaPannu")


## Tiskikaapin runko, työtaso ja rosterinen tiskipöytä huoneen mitoissa: allas on oikea syvennys. xa..xb = kaapin väli, sx = altaan
## keskikohta, zw = seinä, zf = kaapin etupinta. Tason pinta 0,92, valutuspöytä altaan oikealla puolella (likaisten astioiden paikka).
static func tiskikaappi(xa: float, xb: float, sx: float, zw: float, zf: float, puu_c: Color) -> Node3D:
	var n := Node3D.new()
	n.name = "Tiskikaappi"
	var laat := func(a: Vector3, b: Vector3, mat: Material) -> void: S.laatikko(n, b - a, (a + b) / 2.0, mat)
	var sz := zw + 0.4
	var ax0 := sx - 0.21
	var ax1 := sx + 0.21
	var az0 := sz - 0.18
	var az1 := sz + 0.18
	var ro := K.rosteri()
	var tumma := K.rosteri(Color(0.52, 0.53, 0.55))
	var runko := B.mat(RUNKO)
	var zr := zf - 0.02
	laat.call(Vector3(xa, 0.1, zw), Vector3(xb, 0.74, zr), runko)
	laat.call(Vector3(xa, 0.74, zw), Vector3(ax0 - 0.01, 0.88, zr), runko)
	laat.call(Vector3(ax1 + 0.01, 0.74, zw), Vector3(xb, 0.88, zr), runko)
	laat.call(Vector3(ax0 - 0.01, 0.74, az1 + 0.01), Vector3(ax1 + 0.01, 0.88, zr), runko)
	laat.call(Vector3(ax0 - 0.01, 0.74, zw), Vector3(ax1 + 0.01, 0.88, az0 - 0.01), runko)
	# Työtaso lankkuina altaan ympärillä: saumat kulkevat tason suuntaan
	var r := 0.01  # aukko on hieman allasta isompi: puu ei saa näkyä altaan seinien läpi
	for q: Array in [[xa, xb, zw, az0 - r], [xa, xb, az1 + r, zf + 0.03], [xa, ax0 - r, az0 - r, az1 + r], [ax1 + r, xb, az0 - r, az1 + r]]:
		S.puu(n, Vector3(float(q[1]) - float(q[0]), 0.04, float(q[3]) - float(q[2])), Vector3((float(q[0]) + float(q[1])) / 2.0, 0.9, (float(q[2]) + float(q[3])) / 2.0), puu_c)
	# Rosterilevy (pinta 0,932), altaan seinät ja pohja
	var rx0 := sx - 0.3
	var rx1 := sx + 0.56
	var y1 := 0.932
	for q: Array in [[rx0, rx1, sz - 0.25, az0], [rx0, rx1, az1, sz + 0.25], [rx0, ax0, az0, az1], [ax1, rx1, az0, az1]]:
		laat.call(Vector3(q[0], 0.921, q[2]), Vector3(q[1], y1, q[3]), ro)
	var pohja := 0.775
	laat.call(Vector3(ax0 - 0.006, pohja - 0.006, az0 - 0.006), Vector3(ax1 + 0.006, pohja, az1 + 0.006), tumma)
	laat.call(Vector3(ax0 - 0.006, pohja, az0 - 0.006), Vector3(ax0, y1, az1 + 0.006), tumma)
	laat.call(Vector3(ax1, pohja, az0 - 0.006), Vector3(ax1 + 0.006, y1, az1 + 0.006), tumma)
	laat.call(Vector3(ax0, pohja, az0 - 0.006), Vector3(ax1, y1, az0), tumma)
	laat.call(Vector3(ax0, pohja, az1), Vector3(ax1, y1, az1 + 0.006), tumma)
	for q: Array in [[rx0, rx1, sz - 0.25, sz - 0.242], [rx0, rx1, sz + 0.242, sz + 0.25], [rx0, rx0 + 0.008, sz - 0.25, sz + 0.25], [rx1 - 0.008, rx1, sz - 0.25, sz + 0.25]]:
		laat.call(Vector3(q[0], y1, q[2]), Vector3(q[1], y1 + 0.005, q[3]), ro)  # korotettu reuna
	S.osa(n, B.cyl(0.03, 0.03, 0.006, 16), Vector3(sx, pohja + 0.003, sz), K.kromi())
	S.osa(n, B.cyl(0.018, 0.018, 0.008, 14), Vector3(sx, pohja + 0.004, sz), vari(Color(0.06, 0.06, 0.06)))
	for i in 6:  # valutusurat
		laat.call(Vector3(sx + 0.265 + i * 0.045, y1, az0 + 0.01), Vector3(sx + 0.275 + i * 0.045, y1 + 0.004, az1 - 0.01), tumma)
	# Hana altaan takana: jalka, pystyputki, kaareva juoksuputki ja vipu
	var hz := zw + 0.16
	var kr := K.kromi()
	S.osa(n, B.cyl(0.021, 0.025, 0.045, 14), Vector3(sx, y1 + 0.022, hz), kr)
	K.putkiketju(n, [Vector3(sx, y1 + 0.04, hz), Vector3(sx, y1 + 0.21, hz), Vector3(sx, y1 + 0.24, hz + 0.04), Vector3(sx, y1 + 0.225, hz + 0.15), Vector3(sx, y1 + 0.18, hz + 0.18)], 0.011, kr, 10)
	K.putki(n, Vector3(sx + 0.02, y1 + 0.045, hz), Vector3(sx + 0.08, y1 + 0.075, hz), 0.007, kr)
	# Tiskiaine, harjakuppi ja sieni altaan vasemmalla puolella
	var e := S.Era.new()
	var tp := Vector3(sx - 0.38, 0.92, zw + 0.17)
	e.lierio(0.024, 0.032, 0.13, tp + Vector3(0, 0.065, 0), Color(0.25, 0.62, 0.3), Vector3.ZERO, 16)
	e.lierio(0.012, 0.024, 0.025, tp + Vector3(0, 0.1425, 0), Color(0.25, 0.62, 0.3), Vector3.ZERO, 16)
	e.lierio(0.009, 0.011, 0.03, tp + Vector3(0, 0.168, 0), Color(0.95, 0.95, 0.93), Vector3.ZERO, 10)
	e.laatikko(Vector3(0.036, 0.05, 0.001), tp + Vector3(0, 0.06, 0.031), Color(0.95, 0.93, 0.6))
	var hp := Vector3(sx - 0.38, 0.92, zw + 0.29)
	e.lierio(0.036, 0.03, 0.08, hp + Vector3(0, 0.04, 0), Color(0.93, 0.92, 0.88), Vector3.ZERO, 16)
	e.lierio(0.007, 0.006, 0.2, hp + Vector3(0.005, 0.15, 0), Color(0.72, 0.56, 0.36), Vector3(0, 0, -7), 8)
	e.lierio(0.03, 0.024, 0.03, hp + Vector3(0.019, 0.26, 0), Color(0.88, 0.84, 0.72), Vector3(0, 0, -7), 14)
	e.laatikko(Vector3(0.085, 0.028, 0.055), Vector3(sx - 0.255, y1 + 0.014, zw + 0.2), Color(0.95, 0.82, 0.3))
	e.laatikko(Vector3(0.086, 0.009, 0.056), Vector3(sx - 0.255, y1 + 0.031, zw + 0.2), Color(0.25, 0.5, 0.3))
	e.valmis(n, "Tiskitarvikkeet", pinta(0.4))
	S.yhdista(n)
	return n


## Lautasen verkko (pyörähdyskappale, akseli Y, säde r): sorviprofiili pohjarenkaineen ja nousevine reunoineen.
static func lautasverkko(r := 0.13) -> ArrayMesh:
	var avain := "lautanen|%.3f" % r
	if not _mat.has(avain):
		var m := Muoto.new()
		m.sorvi(Vector3.ZERO, Vector3.UP, [Vector2(0, 0), Vector2(r * 0.55, 0), Vector2(r * 0.96, r * 0.13), Vector2(r, r * 0.15), Vector2(r * 0.98, r * 0.17), Vector2(r * 0.62, r * 0.06),
			Vector2(r * 0.55, r * 0.045), Vector2(0, r * 0.045)], B.mat(Color.WHITE), 28, 50.0)
		var v := m.verkko()
		v.surface_set_material(0, null)
		_mat[avain] = v
	return _mat[avain]


## Liesikupu yläkaapin alla (juuri takaseinässä alapinnan keskellä): viisto etuosa, ruskea etulista kytkimineen, rasvasuodatin ja lamppu.
static func liesikupu(w := 0.6, h := 0.12) -> Node3D:
	var n := Node3D.new()
	n.name = "Liesikupu"
	var m := Muoto.new()
	var renkaat := []
	for x: float in [-w / 2.0, w / 2.0]:
		renkaat.append(PackedVector3Array([Vector3(x, 0, 0), Vector3(x, 0, 0.47), Vector3(x, 0.045, 0.47), Vector3(x, h, 0.345), Vector3(x, h, 0)]))
	m.loft(renkaat, K.emali(VALKO), true, 20.0)
	m.solmu(n, "Kupu")
	var e := S.Era.new()
	e.laatikko(Vector3(w - 0.01, 0.034, 0.01), Vector3(0, 0.023, 0.474), Color(0.4, 0.26, 0.15))
	for i in 3:
		e.laatikko(Vector3(0.03, 0.018, 0.008), Vector3(w / 2.0 - 0.06 - i * 0.042, 0.023, 0.481), Color(0.93, 0.92, 0.88) if i > 0 else Color(0.85, 0.3, 0.15))
	e.laatikko(Vector3(0.3, 0.005, 0.3), Vector3(-0.1, -0.001, 0.2), Color(0.6, 0.61, 0.62))
	for i in 9:
		e.laatikko(Vector3(0.3, 0.002, 0.006), Vector3(-0.1, -0.004, 0.08 + i * 0.03), Color(0.35, 0.36, 0.37))
	e.valmis(n, "Osat", pinta(0.4))
	S.laatikko(n, Vector3(0.14, 0.006, 0.2), Vector3(0.17, -0.002, 0.22), K.hehku(Color(1.0, 0.92, 0.75), 0.8))
	return n


## Leipälaatikko männystä: päätylevyt, kaareva rimakansi ja nuppi (juuri pohjan keskellä, etu +Z).
static func leipalaatikko(w := 0.42, h := 0.19, d := 0.28, c := Color(0.68, 0.48, 0.28)) -> Node3D:
	var n := Node3D.new()
	n.name = "Leipalaatikko"
	var kaari := []  # sivukuva (z, y): takaa ylös, eteen alas
	for i in 9:
		var a := PI / 2.0 * i / 8.0
		kaari.append(Vector2(-0.02 + sin(a) * (d / 2.0 + 0.02), h * 0.38 + cos(a) * h * 0.62))
	var piiri: Array = [Vector2(-d / 2.0, 0), Vector2(-d / 2.0, h)] + kaari + [Vector2(d / 2.0, 0)]
	var m := Muoto.new()
	for q: Array in [[-w / 2.0, -w / 2.0 + 0.018, 0.006], [w / 2.0 - 0.018, w / 2.0, 0.006], [-w / 2.0 + 0.017, w / 2.0 - 0.017, -0.004]]:
		var renkaat := []
		for x: float in [q[0], q[1]]:
			var r := PackedVector3Array()
			for p: Vector2 in piiri:
				r.append(Vector3(x, maxf(p.y + float(q[2]) * (1.0 if p.y > 0.01 else 0.0), 0.0), p.x + signf(p.x) * float(q[2]) * 0.5))
			renkaat.append(r)
		m.loft(renkaat, K.puu(c if float(q[2]) < 0.0 else c.darkened(0.12), 0 if float(q[2]) < 0.0 else 1), true, 30.0)
	m.solmu(n, "Laatikko")
	var e := S.Era.new()
	for i in range(1, 8):  # rimojen raot
		var p: Vector2 = kaari[i]
		e.laatikko(Vector3(w - 0.036, 0.003, 0.004), Vector3(0, p.y - 0.004, p.x - 0.001), c.darkened(0.5), Vector3(rad_to_deg(PI / 2.0 * i / 8.0), 0, 0))
	e.lierio(0.008, 0.01, 0.02, Vector3(0, h * 0.5, d / 2.0 + 0.004), VETIN.darkened(0.2), Vector3(90, 0, 0), 10)
	e.pallo(0.014, Vector3(0, h * 0.5, d / 2.0 + 0.018), VETIN.darkened(0.2))
	e.valmis(n, "Raot", pinta(0.5))
	return n


## 90-luvun alun mikroaaltouuni: vaalea emalikuori, luukku tummalla verkkolasilla, vedin, vihreä kello, näppäimet ja jalat.
static func mikro(w := 0.5, h := 0.29, d := 0.36) -> Node3D:
	var n := Node3D.new()
	n.name = "Mikro"
	S.laatikko(n, Vector3(w, h - 0.015, d), Vector3(0, 0.015 + (h - 0.015) / 2.0, 0), K.emali(Color(0.88, 0.87, 0.84)))
	var z := d / 2.0
	var e := S.Era.new()
	var lx := -0.065
	var lw := w - 0.15
	e.laatikko(Vector3(lw, h - 0.035, 0.016), Vector3(lx, h / 2.0 + 0.008, z + 0.007), Color(0.93, 0.92, 0.89))
	e.laatikko(Vector3(lw - 0.09, h - 0.11, 0.006), Vector3(lx - 0.012, h / 2.0 + 0.008, z + 0.015), Color(0.06, 0.06, 0.065))
	for i in 9:  # verkkolasin pisterivit
		e.laatikko(Vector3(lw - 0.13, 0.0015, 0.001), Vector3(lx - 0.012, 0.09 + i * 0.016, z + 0.0185), Color(0.2, 0.2, 0.21))
	e.laatikko(Vector3(0.014, h - 0.1, 0.018), Vector3(lx + lw / 2.0 - 0.022, h / 2.0 + 0.008, z + 0.03), Color(0.62, 0.62, 0.6))
	for s: float in [-1.0, 1.0]:
		e.laatikko(Vector3(0.014, 0.014, 0.02), Vector3(lx + lw / 2.0 - 0.022, h / 2.0 + 0.008 + s * (h / 2.0 - 0.06), z + 0.02), Color(0.55, 0.55, 0.53))
	var px := w / 2.0 - 0.055
	e.laatikko(Vector3(0.1, h - 0.035, 0.012), Vector3(px, h / 2.0 + 0.008, z + 0.005), Color(0.78, 0.77, 0.74))
	e.laatikko(Vector3(0.08, 0.036, 0.004), Vector3(px, h - 0.05, z + 0.0125), Color(0.03, 0.04, 0.035))
	for r in 5:
		for c in 3:
			e.laatikko(Vector3(0.02, 0.015, 0.004), Vector3(px - 0.026 + c * 0.026, h - 0.092 - r * 0.022, z + 0.0125), Color(0.93, 0.93, 0.9) if r < 4 else Color(0.35, 0.36, 0.38))
	e.laatikko(Vector3(0.076, 0.026, 0.005), Vector3(px, 0.047, z + 0.0125), Color(0.6, 0.6, 0.58))
	for i in 7:  # tuuletusraot kyljessä ja päällä
		e.laatikko(Vector3(0.002, 0.006, 0.1), Vector3(w / 2.0 + 0.0005, 0.11 + i * 0.014, -0.06), Color(0.2, 0.2, 0.2))
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			e.lierio(0.014, 0.012, 0.016, Vector3(sx * (w / 2.0 - 0.04), 0.008, sz * (z - 0.04)), Color(0.08, 0.08, 0.08), Vector3.ZERO, 10)
	e.valmis(n, "Osat", pinta(0.4))
	var kello := S.Era.new()
	for i in 4:
		kello.laatikko(Vector3(0.009, 0.018, 0.001), Vector3(px - 0.024 + i * 0.014 + (0.006 if i > 1 else 0.0), h - 0.05, z + 0.0152), Color(0.4, 1.0, 0.6))
	kello.valmis(n, "Kello", K.hehku(Color(0.35, 1.0, 0.55), 0.9))
	return n


## Seinähylly mukeineen ja maustepurkkeineen (takapinta z = 0): hylly, reunalista, kannattimet ja koukuissa roikkuvat mukit.
static func mukihylly(w := 0.7) -> Node3D:
	var n := Node3D.new()
	n.name = "Mukihylly"
	var c := Color(0.42, 0.27, 0.15)
	S.puu(n, Vector3(w, 0.02, 0.15), Vector3(0, 0, 0.075), c)
	S.puu(n, Vector3(w, 0.13, 0.016), Vector3(0, -0.075, 0.008), c)
	S.puu(n, Vector3(w, 0.022, 0.01), Vector3(0, 0.02, 0.147), c.lightened(0.05))
	var e := S.Era.new()
	for s: float in [-1.0, 1.0]:
		S.puu(n, Vector3(0.018, 0.11, 0.1), Vector3(s * (w / 2.0 - 0.03), -0.065, 0.06), c.darkened(0.1))
	var varit := [Color(0.8, 0.22, 0.16), Color(0.94, 0.93, 0.88), Color(0.24, 0.42, 0.66), Color(0.9, 0.7, 0.24)]
	for i in 4:
		var x := -w / 2.0 + 0.12 + i * (w - 0.24) / 3.0
		e.lierio(0.003, 0.003, 0.05, Vector3(x, -0.06, 0.04), Color(0.75, 0.6, 0.3), Vector3(90, 0, 0), 6)
		_muki(e, Vector3(x, -0.165, 0.062), varit[i], 0.0)
	var maku := [Color(0.72, 0.2, 0.1), Color(0.35, 0.5, 0.22), Color(0.85, 0.62, 0.15), Color(0.42, 0.26, 0.14), Color(0.88, 0.86, 0.8), Color(0.2, 0.17, 0.15)]
	for i in 6:
		var p := Vector3(-w / 2.0 + 0.07 + i * 0.068, 0.01, 0.07)
		e.lierio(0.024, 0.024, 0.075, p + Vector3(0, 0.0375, 0), maku[i], Vector3.ZERO, 14)
		e.lierio(0.0245, 0.0245, 0.028, p + Vector3(0, 0.036, 0), Color(0.95, 0.94, 0.88), Vector3.ZERO, 14)
		e.lierio(0.025, 0.025, 0.018, p + Vector3(0, 0.083, 0), Color(0.75, 0.13, 0.1), Vector3.ZERO, 14)
	e.lierio(0.055, 0.04, 0.09, Vector3(w / 2.0 - 0.1, 0.055, 0.075), Color(0.55, 0.62, 0.72), Vector3.ZERO, 18)  # keraaminen purnukka
	e.lierio(0.02, 0.056, 0.02, Vector3(w / 2.0 - 0.1, 0.11, 0.075), Color(0.5, 0.57, 0.67), Vector3.ZERO, 18)
	e.valmis(n, "Mukit", pinta(0.25))
	return n


## Kahvimuki: seinämä, suureuna ja korva (Era, juuri pohjan keskellä). kahvi < 0 = tyhjä.
static func _muki(e: S.Era, p: Vector3, c: Color, kulma := 0.0, kahvi := false) -> void:
	e.lierio(0.042, 0.037, 0.09, p + Vector3(0, 0.045, 0), c, Vector3.ZERO, 20)
	var suu := TorusMesh.new()
	suu.inner_radius = 0.0375
	suu.outer_radius = 0.0435
	suu.rings = 20
	suu.ring_segments = 6
	e.b.add(suu, Transform3D(Basis.IDENTITY, p + Vector3(0, 0.0895, 0)), c.lightened(0.08))
	e.lierio(0.038, 0.038, 0.001, p + Vector3(0, 0.0905, 0), Color(0.17, 0.09, 0.05) if kahvi else c.darkened(0.45), Vector3.ZERO, 20)
	var korva := TorusMesh.new()
	korva.inner_radius = 0.017
	korva.outer_radius = 0.026
	korva.rings = 16
	korva.ring_segments = 6
	var a := deg_to_rad(kulma)
	e.b.add(korva, Transform3D(Basis(Vector3.UP, -a) * Basis(Vector3.RIGHT, PI / 2.0), p + Vector3(cos(a) * 0.044, 0.047, sin(a) * 0.044)), c)


static func muki(c: Color, kulma := 0.0) -> Node3D:
	var n := Node3D.new()
	n.name = "Muki"
	var e := S.Era.new()
	_muki(e, Vector3.ZERO, c, kulma)
	e.valmis(n, "Muki", pinta(0.22))
	return n


## Kaksi keittiöpyyhettä koukuissa (takapinta z = 0): puulauta, koukut ja laskoksissa riippuvat pyyhkeet.
static func pyyhkeet() -> Node3D:
	var n := Node3D.new()
	n.name = "Pyyhkeet"
	S.puu(n, Vector3(0.6, 0.07, 0.018), Vector3(0, 0, 0.009), Color(0.72, 0.54, 0.33))
	var kankaat := [K.kangas(Color(0.95, 0.94, 0.9), 2, Color(0.24, 0.4, 0.62), Color.WHITE, 0.035), K.kangas(Color(0.94, 0.91, 0.82), 1, Color(0.94, 0.91, 0.82), Color(0.74, 0.2, 0.16), 0.09)]
	for i in 2:
		var x := -0.15 + i * 0.3
		S.osa(n, B.cyl(0.005, 0.005, 0.05, 8), Vector3(x, 0.005, 0.04), K.kromi(), Vector3(90, 0, 0))
		S.osa(n, B.sphere(0.009, 8), Vector3(x, 0.01, 0.065), K.kromi())
		var pit := 0.52 - i * 0.07
		_pehmea(S.osa(n, S._laskokset(0.2, pit), Vector3(x, 0.0, 0.05), kankaat[i]))
	return n


## Seinäkalenteri (takapinta z = 0): järvimaisema ja kuukauden ruudukko ilman tekstiä.
static func kalenteri() -> Node3D:
	var n := Node3D.new()
	n.name = "Kalenteri"
	var e := S.Era.new()
	e.laatikko(Vector3(0.3, 0.46, 0.006), Vector3(0, 0, 0.004), Color(0.95, 0.94, 0.9))
	e.laatikko(Vector3(0.28, 0.1, 0.002), Vector3(0, 0.165, 0.0075), Color(0.6, 0.76, 0.9))
	e.laatikko(Vector3(0.28, 0.035, 0.002), Vector3(0, 0.1, 0.0076), Color(0.14, 0.28, 0.17))
	e.laatikko(Vector3(0.28, 0.06, 0.002), Vector3(0, 0.055, 0.0077), Color(0.28, 0.45, 0.62))
	for i in 9:
		e.lierio(0.0, 0.016, 0.03 + 0.012 * float(i % 3), Vector3(-0.125 + i * 0.031, 0.125, 0.0077), Color(0.14, 0.28, 0.17), Vector3.ZERO, 4)
	e.laatikko(Vector3(0.28, 0.02, 0.001), Vector3(0, 0.008, 0.0075), Color(0.75, 0.14, 0.12))
	for r in 5:
		for c in 7:
			e.laatikko(Vector3(0.016, 0.014, 0.001), Vector3(-0.12 + c * 0.04, -0.03 - r * 0.036, 0.0075), Color(0.75, 0.14, 0.12) if c == 6 else Color(0.25, 0.25, 0.28))
	e.lierio(0.004, 0.004, 0.012, Vector3(0, 0.222, 0.01), Color(0.7, 0.7, 0.7), Vector3(90, 0, 0), 8)
	e.valmis(n, "Kalenteri")
	return n


# --- Ruokapöydän tavarat --------------------------------------------------------------------------------------------

## Pöydän tavarat huoneen mitoissa: kupit [[paikka, korvan kulma], ...], kynttilänjalka, sokerikko, termos ja pullalautanen (null = ei).
static func kattaus(kupit: Array, jalka: Vector3, sokeri: Vector3, termos: Vector3, pullat: Vector3) -> Node3D:
	var n := Node3D.new()
	n.name = "Kattaus"
	var e := S.Era.new()
	for k: Array in kupit:
		Ravintola.kahvikuppi(e, k[0], k[1])
		e.lierio(0.0385, 0.0375, 0.007, (k[0] as Vector3) + Vector3(0, 0.066, 0), Color(0.15, 0.3, 0.65), Vector3.ZERO, 24)
		e.lierio(0.0735, 0.071, 0.003, (k[0] as Vector3) + Vector3(0, 0.0115, 0), Color(0.15, 0.3, 0.65), Vector3.ZERO, 24)
	# Korvapuustit lautasella
	e.lierio(0.135, 0.085, 0.014, pullat + Vector3(0, 0.007, 0), Color(0.95, 0.94, 0.9), Vector3.ZERO, 28)
	e.lierio(0.128, 0.128, 0.002, pullat + Vector3(0, 0.0135, 0), Color(0.9, 0.89, 0.85), Vector3.ZERO, 28)
	var kerä := TorusMesh.new()
	kerä.inner_radius = 0.008
	kerä.outer_radius = 0.021
	kerä.rings = 14
	kerä.ring_segments = 6
	for i in 6:
		var a := i * TAU / 5.0
		var p := pullat + (Vector3(cos(a) * 0.074, 0.032, sin(a) * 0.074) if i < 5 else Vector3(0.005, 0.066, 0.0))
		var b := Basis(Vector3.UP, a * 1.7)
		e.b.add(B.sphere(0.036, 10), Transform3D(b * Basis.from_scale(Vector3(1.1, 0.55, 0.85)), p), Color(0.76, 0.46, 0.2))
		for s: float in [-1.0, 1.0]:
			e.b.add(kerä, Transform3D(b * Basis(Vector3.RIGHT, s * 0.7) * Basis.from_scale(Vector3(1, 0.8, 1)), p + b * Vector3(0, 0.012, s * 0.016)), Color(0.5, 0.26, 0.1) if s > 0.0 else Color(0.62, 0.34, 0.14))
	e.valmis(n, "Posliini", pinta(0.28))
	var m := Muoto.new()
	var mes := K.rosteri(MESSINKI)
	m.sorvi(jalka, Vector3.UP, [Vector2(0, 0), Vector2(0.055, 0), Vector2(0.058, 0.007), Vector2(0.03, 0.017), Vector2(0.011, 0.035), Vector2(0.013, 0.07), Vector2(0.019, 0.08), Vector2(0.011, 0.092),
		Vector2(0.01, 0.145), Vector2(0.027, 0.162), Vector2(0.028, 0.17), Vector2(0.013, 0.172), Vector2(0, 0.172)], mes, 20)
	_kynttila(m, jalka + Vector3(0, 0.168, 0), 0.19)
	# Sokerikko kansineen ja lusikka
	m.sorvi(sokeri, Vector3.UP, [Vector2(0, 0), Vector2(0.03, 0), Vector2(0.047, 0.018), Vector2(0.05, 0.038), Vector2(0.044, 0.052), Vector2(0, 0.052)], pinta_valko(), 20, 50.0)
	m.sorvi(sokeri, Vector3.UP, [Vector2(0.0445, 0.0505), Vector2(0.047, 0.054), Vector2(0.03, 0.068), Vector2(0.008, 0.073), Vector2(0.011, 0.083), Vector2(0, 0.088)], vari(Color(0.17, 0.32, 0.64), 0.22), 20, 50.0)
	# Termos: punainen runko, valkoinen kuppikansi, korva ja kaatonokka
	var pun := K.emali(Color(0.74, 0.13, 0.1))
	m.sorvi(termos, Vector3.UP, [Vector2(0, 0), Vector2(0.056, 0), Vector2(0.058, 0.012), Vector2(0.058, 0.205), Vector2(0.052, 0.235), Vector2(0.04, 0.25), Vector2(0, 0.25)], pun, 24)
	m.sorvi(termos, Vector3.UP, [Vector2(0.0585, 0.018), Vector2(0.0595, 0.018), Vector2(0.0595, 0.03), Vector2(0.0585, 0.03)], K.kromi(), 24)
	m.sorvi(termos + Vector3(0, 0.249, 0), Vector3.UP, [Vector2(0, 0), Vector2(0.047, 0), Vector2(0.049, 0.008), Vector2(0.042, 0.072), Vector2(0.038, 0.077), Vector2(0, 0.077)], pinta_valko(), 24)
	m.putki([termos + Vector3(0.05, 0.215, 0), termos + Vector3(0.095, 0.2, 0), termos + Vector3(0.1, 0.12, 0), termos + Vector3(0.055, 0.075, 0)], 0.0085, pinta_valko(), 8)
	m.solmu(n, "Astiat")
	S.osa(n, B.cyl(0.004, 0.004, 0.13, 8), sokeri + Vector3(0.095, 0.007, 0.03), K.rosteri(), Vector3(90, 35, 0))
	S.osa(n, B.sphere(0.016, 10), sokeri + Vector3(0.137, 0.007, 0.088), K.rosteri()).scale = Vector3(0.8, 0.35, 1.2)
	return n


static func pinta_valko() -> StandardMaterial3D:
	return vari(Color(0.96, 0.95, 0.92), 0.22)


static func _kynttila(m: Muoto, p: Vector3, h: float) -> void:
	m.sorvi(p, Vector3.UP, [Vector2(0, 0), Vector2(0.011, 0), Vector2(0.0105, h - 0.006), Vector2(0.007, h), Vector2(0.003, h - 0.002), Vector2(0, h - 0.002)], vari(Color(0.96, 0.95, 0.88), 0.5), 12, 50.0)
	m.tanko(p + Vector3(0, h - 0.003, 0), p + Vector3(0.001, h + 0.011, 0), 0.0014, vari(Color(0.08, 0.07, 0.06)), -1.0, 5)


## Messinkinen kynttilänjalka kynttilöineen takan reunukselle.
static func kynttilanjalka(h := 0.16) -> Node3D:
	var n := Node3D.new()
	n.name = "Kynttilanjalka"
	var m := Muoto.new()
	m.sorvi(Vector3.ZERO, Vector3.UP, [Vector2(0, 0), Vector2(0.044, 0), Vector2(0.046, 0.006), Vector2(0.02, 0.015), Vector2(0.009, 0.03), Vector2(0.009, 0.085), Vector2(0.021, 0.1), Vector2(0.022, 0.108),
		Vector2(0.011, 0.11), Vector2(0, 0.11)], K.rosteri(MESSINKI), 18)
	_kynttila(m, Vector3(0, 0.106, 0), h)
	m.solmu(n, "Jalka")
	return n


# --- Tuvan kalusteet ------------------------------------------------------------------------------------------------

## Vuodesohva 2,0 x 0,85 (juuri lattialla istuimen keskellä, etu +Z): mäntyrunko rimapäätyineen, vuodelaatikko vetimineen, kolme patja-
## tyynyä (yläpinta 0,54) ja kolme selkätyynyä. seina = seinän etäisyys keskilinjasta taaksepäin (selkätyynyjen paikka).
static func vuodesohva(kangas: Material, seina: float) -> Node3D:
	var n := Node3D.new()
	n.name = "Vuodesohva"
	S.puu(n, Vector3(1.9, 0.24, 0.8), Vector3(0, 0.23, 0), MANTY.darkened(0.04))
	for s: float in [-1.0, 1.0]:  # vuodelaatikon etulevyt
		S.puu(n, Vector3(0.93, 0.19, 0.016), Vector3(s * 0.472, 0.23, 0.408), MANTY.lightened(0.04))
		S.osa(n, B.cyl(0.011, 0.011, 0.16, 10), Vector3(s * 0.472, 0.25, 0.434), K.puu(VETIN, 0), Vector3(0, 0, 90))
		for t: float in [-1.0, 1.0]:
			S.puu(n, Vector3(0.016, 0.016, 0.022), Vector3(s * 0.472 + t * 0.06, 0.25, 0.424), VETIN)
	for s: float in [-1.0, 1.0]:  # päädyt: tolpat, ylä- ja alapuu ja rimat
		for t: float in [-1.0, 1.0]:
			S.puu(n, Vector3(0.045, 0.56, 0.055), Vector3(s * 0.978, 0.28, t * 0.397), MANTY.darkened(0.08))
		S.puu(n, Vector3(0.055, 0.03, 0.87), Vector3(s * 0.978, 0.572, 0), MANTY.darkened(0.03))
		S.puu(n, Vector3(0.03, 0.09, 0.74), Vector3(s * 0.978, 0.16, 0), MANTY.darkened(0.08))
		for i in 7:
			S.puu(n, Vector3(0.018, 0.36, 0.045), Vector3(s * 0.978, 0.385, -0.3 + i * 0.1), MANTY)
	for i in 3:
		S.osa(n, S.pehmuste(Vector3(0.626, 0.19, 0.8), 0.045), Vector3(-0.63 + i * 0.63, 0.445, 0), kangas).set_meta("pehmea", 0.03)
		_pehmea(S.osa(n, S.pehmuste(Vector3(0.6, 0.42, 0.16), 0.06, 0.012), Vector3(-0.62 + i * 0.62, 0.755, -seina + 0.12), kangas, Vector3(-10, 0, 0)))
	return n


## Viikattu viltti sohvalla: kolme kerrosta ja hapsut (juuri istuimen pinnalla).
static func viltti(mat: Material) -> Node3D:
	var n := Node3D.new()
	n.name = "Viltti"
	for i in 3:
		_pehmea(S.osa(n, S.pehmuste(Vector3(0.5 - i * 0.012, 0.026, 0.38 - i * 0.01), 0.013), Vector3(0.004 * i, 0.013 + i * 0.024, -0.004 * i), mat))
	return n


## Punainen kaakeliuuni 0,6 x 0,6 (juuri lattialla keskellä, luukut +Z): sokkeli, kohokuvioiset kaakelit, välilista ja porrastettu kruunu,
## valurautainen pariluukku, pyöreä messinkinen ilmaluukku, peltien vetimet ja kipinäpelti.
static func kaakeliuuni(h := 2.32) -> Node3D:
	var n := Node3D.new()
	n.name = "Kaakeliuuni"
	var c := Color(0.52, 0.1, 0.085)
	var lista := K.emali(c.darkened(0.22))
	S.laatikko(n, Vector3(0.6, 0.14, 0.6), Vector3(0, 0.07, 0), lista)
	S.laatikko(n, Vector3(0.592, 0.025, 0.592), Vector3(0, 0.152, 0), K.emali(c))
	S.laatikko(n, Vector3(0.56, h - 0.24, 0.56), Vector3(0, 0.14 + (h - 0.24) / 2.0, 0), B.mat(Color(0.2, 0.06, 0.05)))  # saumat
	var e := S.Era.new()
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	var vyo := 1.32  # välilista
	for alue: Array in [[0.166, vyo - 0.03, 5], [vyo + 0.03, h - 0.14, 4]]:
		var kh: float = (float(alue[1]) - float(alue[0])) / int(alue[2])
		for k in int(alue[2]):
			for sivu in 4:
				if sivu == 2:
					continue  # takasivu seinää vasten
				var b := Basis(Vector3.UP, sivu * PI / 2.0)
				var r := Vector3(0, sivu * 90.0, 0)
				for i in 3:
					var p := b * Vector3((i - 1) * 0.19, float(alue[0]) + (k + 0.5) * kh, 0.284)
					var v := c.lightened(rng.randf() * 0.06).darkened(rng.randf() * 0.1)
					e.laatikko(Vector3(0.184, kh - 0.006, 0.014), p, v, r)
					e.laatikko(Vector3(0.144, kh - 0.046, 0.006), p + b * Vector3(0, 0, 0.0095), v.lightened(0.05), r)
					e.laatikko(Vector3(0.118, kh - 0.072, 0.003), p + b * Vector3(0, 0, 0.0128), v.darkened(0.12), r)
					e.b.add(B.sphere(0.03, 10), Transform3D(b * Basis.from_scale(Vector3(1, 1, 0.25)), p + b * Vector3(0, 0, 0.0145)), v.lightened(0.08))
	e.valmis(n, "Kaakelit", S._kiilto())
	for q: Array in [[0.6, 0.06, vyo], [0.612, 0.024, vyo], [0.6, 0.05, h - 0.115], [0.63, 0.035, h - 0.072], [0.66, 0.055, h - 0.0275]]:
		S.laatikko(n, Vector3(q[0], q[1], q[0]), Vector3(0, q[2], 0), lista if float(q[0]) < 0.605 else K.emali(c.darkened(0.08)))
	S.laatikko(n, Vector3(0.6, 0.004, 0.6), Vector3(0, h + 0.002, 0), B.mat(Color(0.4, 0.13, 0.11)))  # pölyinen päällinen
	# Pariluukku: kehys, kaksi lehteä kohokuvioineen, saranat, salpa ja nupit
	var zf := 0.3
	var y := 0.63
	var o := S.Era.new()
	o.laatikko(Vector3(0.38, 0.34, 0.03), Vector3(0, y, zf), Color(0.13, 0.13, 0.13))
	for s: float in [-1.0, 1.0]:
		o.laatikko(Vector3(0.156, 0.28, 0.016), Vector3(s * 0.082, y, zf + 0.02), RAUTA)
		o.laatikko(Vector3(0.116, 0.24, 0.006), Vector3(s * 0.082, y, zf + 0.029), Color(0.17, 0.17, 0.17))
		o.laatikko(Vector3(0.085, 0.2, 0.005), Vector3(s * 0.082, y, zf + 0.033), Color(0.12, 0.12, 0.12))
		for t: float in [-1.0, 1.0]:
			o.lierio(0.009, 0.009, 0.05, Vector3(s * 0.168, y + t * 0.09, zf + 0.026), Color(0.16, 0.16, 0.16), Vector3.ZERO, 8)
			o.lierio(0.03, 0.03, 0.004, Vector3(s * 0.082, y + t * 0.055, zf + 0.036), Color(0.18, 0.18, 0.18), Vector3(90, 0, 0), 8)
	o.valmis(n, "Luukku", pinta(0.55))
	var mes := K.rosteri(MESSINKI)
	for s: float in [-1.0, 1.0]:
		S.osa(n, B.sphere(0.014, 12), Vector3(s * 0.022, y, zf + 0.05), mes)
		S.osa(n, B.cyl(0.006, 0.006, 0.02, 8), Vector3(s * 0.022, y, zf + 0.036), mes, Vector3(90, 0, 0))
	# Ilmaluukku: pyöreä messinkinen säätökiekko
	S.osa(n, B.cyl(0.066, 0.066, 0.014, 26), Vector3(0, 0.33, zf + 0.004), mes, Vector3(90, 0, 0))
	S.osa(n, B.cyl(0.05, 0.05, 0.006, 24), Vector3(0, 0.33, zf + 0.013), K.rosteri(MESSINKI.darkened(0.25)), Vector3(90, 0, 0))
	for i in 6:
		var a := i * TAU / 6.0
		S.laatikko(n, Vector3(0.008, 0.024, 0.003), Vector3(sin(a) * 0.032, 0.33 + cos(a) * 0.032, zf + 0.017), B.mat(Color(0.05, 0.05, 0.05)), Vector3(0, 0, -rad_to_deg(a)))
	S.osa(n, B.sphere(0.012, 10), Vector3(0, 0.33, zf + 0.022), mes)
	# Peltien vetimet: ruusukkeet, narut ja nupit
	for s: float in [-1.0, 1.0]:
		var px := s * 0.1
		S.osa(n, B.cyl(0.024, 0.026, 0.012, 16), Vector3(px, 1.98, zf + 0.004), mes, Vector3(90, 0, 0))
		K.putki(n, Vector3(px, 1.975, zf + 0.014), Vector3(px, 1.8, zf + 0.014), 0.003, B.mat(Color(0.82, 0.76, 0.6)), 6)
		S.osa(n, B.cyl(0.008, 0.015, 0.045, 12), Vector3(px, 1.78, zf + 0.018), mes)
		S.osa(n, B.sphere(0.013, 10), Vector3(px, 1.755, zf + 0.018), mes)
	S.laatikko(n, Vector3(0.6, 0.006, 0.34), Vector3(0, 0.005, 0.475), K.rosteri(Color(0.36, 0.36, 0.37)))  # kipinäpelti
	S.yhdista(n)
	return n


## Kuvaputki-TV:n (S.televisio) ruudun valo kehyksen aukossa: kupera pyöristetty suorakaide lasin edessä. Palauttaa TV-solmun lapsen.
static func tv_ruutu(tv: Node3D) -> MeshInstance3D:
	var m := Muoto.new()
	var renkaat := []
	for q: Vector2 in [Vector2(1.0, 0.01), Vector2(0.985, 0.0145), Vector2(0.9, 0.019), Vector2(0.7, 0.0235), Vector2(0.4, 0.026), Vector2(0.1, 0.0268)]:
		renkaat.append(Muoto.soikio(Vector3(0, 0.294, q.y), Vector3(0.256 * q.x, 0, 0), Vector3(0, 0.202 * q.x, 0), 40, 7.0))
	m.loft(renkaat, B.mat(Color.WHITE), true, 60.0)
	var kuva := _varjoton(m.solmu(tv, "Kuvaruutu"))
	kuva.material_override = B.unshaded(Color(0.3, 0.45, 0.8))
	return kuva


## Luonnonkivi takan pintaan: nelikulmio, jonka nurkat on pyöristetty ja hieman vinossa ja etupinta kupera (c = keskikohta, b = suunta).
static func _kivi(m: Muoto, c: Vector3, koko: Vector2, paksu: float, rng: RandomNumberGenerator, mat: Material, b := Basis.IDENTITY) -> void:
	var piiri := PackedVector2Array()
	var hx := koko.x / 2.0
	var hy := koko.y / 2.0
	for q: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
		var v := minf(hx, hy) * rng.randf_range(0.22, 0.42)
		var k := Vector2(q.x * (hx - rng.randf_range(0.0, 0.012)), q.y * (hy - rng.randf_range(0.0, 0.01)))
		var pysty := Vector2(k.x, k.y - q.y * v)
		var vaaka := Vector2(k.x - q.x * v, k.y)
		var pari := [pysty, k.lerp((pysty + vaaka) / 2.0, 0.45), vaaka]
		if q.x * q.y < 0.0:
			pari.reverse()
		for p: Vector2 in pari:
			piiri.append(p)
	var renkaat := []
	for s: Array in [[0.0, 1.0], [paksu * 0.6, 1.0], [paksu * 0.92, 0.93], [paksu, 0.8]]:
		var r := PackedVector3Array()
		for p in piiri:
			r.append(c + b * Vector3(p.x * float(s[1]), p.y * float(s[1]), s[0]))
		renkaat.append(r)
	m.loft(renkaat, mat, true, 55.0)


## Kiviä riveittäin alueelle x0..x1, y0..y1 (paikallinen taso, b = suunta).
static func _kiviala(m: Muoto, o: Vector3, b: Basis, x0: float, x1: float, y0: float, y1: float, rng: RandomNumberGenerator, varit: Array) -> void:
	var rivit := maxi(1, roundi((y1 - y0) / 0.17))
	var y := y0
	for r in rivit:
		var h := (y1 - y) / (rivit - r) * (rng.randf_range(0.88, 1.12) if r < rivit - 1 else 1.0)
		var x := x0
		while x < x1 - 0.01:
			var w := rng.randf_range(0.17, 0.33)
			if x1 - x - w < 0.13:
				w = x1 - x
			_kivi(m, o + b * Vector3(x + w / 2.0, y + h / 2.0, 0), Vector2(w - 0.014, h - 0.014), rng.randf_range(0.03, 0.045), rng, varit[rng.randi() % varit.size()], b)
			x += w
		y += h


## Luonnonkivitakka 1,2 x 1,3 x 0,5 (juuri lattialla takapinnan keskellä, tulipesä +Z; +X-kylki näkyy tupaan): laasti ja kivet, otsakivi,
## syvennetty tulipesä arinoineen ja halkoineen, valurautakehys ja lasiluukku, kivikansi ja rapattu hormi (wh = seinän korkeus).
static func takka(wh: float) -> Node3D:
	var n := Node3D.new()
	n.name = "Takka"
	var laasti := B.mat(Color(0.4, 0.39, 0.37))
	var laat := func(a: Vector3, b: Vector3, mat: Material) -> void: S.laatikko(n, b - a, (a + b) / 2.0, mat)
	var z := 0.5
	var ox := 0.29  # tulipesän aukko
	var oy0 := 0.27
	var oy1 := 0.8
	laat.call(Vector3(-0.6, 0, 0), Vector3(0.6, oy0, z), laasti)
	laat.call(Vector3(-0.6, oy1, 0), Vector3(0.6, 1.3, z), laasti)
	for s: float in [-1.0, 1.0]:
		laat.call(Vector3(minf(s * ox, s * 0.6), oy0, 0), Vector3(maxf(s * ox, s * 0.6), oy1, z), laasti)
	laat.call(Vector3(-ox, oy0, 0), Vector3(ox, oy1, 0.14), laasti)
	var rng := RandomNumberGenerator.new()
	rng.seed = 77
	var varit := []
	for c: Color in [Color(0.5, 0.49, 0.47), Color(0.42, 0.41, 0.4), Color(0.56, 0.53, 0.49), Color(0.47, 0.44, 0.41), Color(0.52, 0.45, 0.4)]:
		varit.append(vari(c, 0.9))
	var m := Muoto.new()
	var o := Vector3(0, 0, z - 0.006)
	_kiviala(m, o, Basis.IDENTITY, -0.6, 0.6, 0.0, 0.2, rng, varit)
	_kiviala(m, o, Basis.IDENTITY, -0.6, -0.355, 0.2, 0.86, rng, varit)
	_kiviala(m, o, Basis.IDENTITY, 0.355, 0.6, 0.2, 0.86, rng, varit)
	_kivi(m, o + Vector3(0, 0.945, 0), Vector2(0.9, 0.155), 0.055, rng, varit[2])  # otsakivi
	_kiviala(m, o, Basis.IDENTITY, -0.6, -0.455, 0.86, 1.03, rng, varit)
	_kiviala(m, o, Basis.IDENTITY, 0.455, 0.6, 0.86, 1.03, rng, varit)
	_kiviala(m, o, Basis.IDENTITY, -0.6, 0.6, 1.03, 1.3, rng, varit)
	_kiviala(m, Vector3(0.594, 0, z / 2.0), Basis(Vector3.UP, PI / 2.0), -z / 2.0, z / 2.0, 0.0, 1.3, rng, varit)
	m.solmu(n, "Kivet")
	# Tulipesä: nokinen sisus, arina, tuhka ja kolme halkoa
	var noki := vari(Color(0.06, 0.055, 0.05), 1.0)
	laat.call(Vector3(-ox, oy0, 0.14), Vector3(ox, oy0 + 0.01, z), noki)
	laat.call(Vector3(-ox, oy1 - 0.01, 0.14), Vector3(ox, oy1, z), noki)
	laat.call(Vector3(-ox, oy0, 0.14), Vector3(ox, oy1, 0.15), noki)
	for s: float in [-1.0, 1.0]:
		laat.call(Vector3(s * ox - 0.005, oy0, 0.14), Vector3(s * ox + 0.005, oy1, z), noki)
	laat.call(Vector3(-0.2, oy0 + 0.01, 0.2), Vector3(0.2, oy0 + 0.02, 0.42), B.mat(Color(0.42, 0.4, 0.38)))
	for i in 7:
		laat.call(Vector3(-0.21 + i * 0.066, oy0 + 0.03, 0.18), Vector3(-0.19 + i * 0.066, oy0 + 0.045, 0.44), vari(RAUTA, 0.7))
	for q: Array in [[Vector3(-0.17, oy0 + 0.085, 0.26), Vector3(0, 0, -86), 1], [Vector3(-0.15, oy0 + 0.085, 0.36), Vector3(0, 0, -94), 2], [Vector3(-0.13, oy0 + 0.145, 0.31), Vector3(0, 14, -84), 3]]:
		var halko := S.osa(n, halkoverkko(0.05, 0.34), q[0], Puupinta.koivu(0.05, q[2]), q[1])
		halko.name = "Halko"
	# Valurautakehys ja lasiluukku
	var e := S.Era.new()
	for s: float in [-1.0, 1.0]:
		e.laatikko(Vector3(0.07, oy1 - oy0 + 0.13, 0.055), Vector3(s * (ox + 0.032), (oy0 + oy1) / 2.0, z + 0.018), Color(0.1, 0.1, 0.1))
		e.laatikko(Vector3(ox * 2.0, 0.07, 0.055), Vector3(0, (oy0 + oy1) / 2.0 + s * ((oy1 - oy0) / 2.0 + 0.032), z + 0.018), Color(0.1, 0.1, 0.1))
		e.laatikko(Vector3(0.032, oy1 - oy0, 0.02), Vector3(s * (ox - 0.014), (oy0 + oy1) / 2.0, z + 0.034), Color(0.14, 0.14, 0.14))
		e.laatikko(Vector3(ox * 2.0 - 0.03, 0.032, 0.02), Vector3(0, (oy0 + oy1) / 2.0 + s * ((oy1 - oy0) / 2.0 - 0.014), z + 0.034), Color(0.14, 0.14, 0.14))
		e.lierio(0.011, 0.011, 0.06, Vector3(-ox - 0.004, (oy0 + oy1) / 2.0 + s * 0.17, z + 0.05), Color(0.16, 0.16, 0.16), Vector3.ZERO, 10)
	e.laatikko(Vector3(0.016, oy1 - oy0 - 0.04, 0.014), Vector3(0, (oy0 + oy1) / 2.0, z + 0.036), Color(0.14, 0.14, 0.14))
	for i in 5:  # ilmaraot kehyksen alapuussa
		e.laatikko(Vector3(0.05, 0.012, 0.002), Vector3(-0.16 + i * 0.08, oy0 - 0.032, z + 0.0465), Color(0.02, 0.02, 0.02))
	e.valmis(n, "Kehys", pinta(0.6))
	laat.call(Vector3(-ox + 0.03, oy0 + 0.03, z + 0.03), Vector3(ox - 0.03, oy1 - 0.03, z + 0.034), K.lasi(Color(0.2, 0.15, 0.1), 0.28))
	K.putkiketju(n, [Vector3(ox - 0.014, 0.46, z + 0.04), Vector3(ox - 0.014, 0.46, z + 0.08), Vector3(ox - 0.014, 0.62, z + 0.08), Vector3(ox - 0.014, 0.62, z + 0.04)], 0.008, K.rosteri())
	# Kivikansi kahtena levynä ja rapattu hormi listoineen ja nuohousluukkuineen
	laat.call(Vector3(-0.625, 1.3, -0.01), Vector3(0.625, 1.325, z + 0.045), B.mat(Color(0.36, 0.36, 0.35)))
	laat.call(Vector3(-0.64, 1.325, -0.02), Vector3(0.64, 1.36, z + 0.06), vari(Color(0.5, 0.49, 0.47), 0.7))
	var rappaus := B.mat(Color(0.87, 0.86, 0.82))
	laat.call(Vector3(-0.33, 1.36, 0.02), Vector3(0.33, wh, 0.42), rappaus)
	laat.call(Vector3(-0.35, 1.36, 0.01), Vector3(0.35, 1.41, 0.44), rappaus)
	laat.call(Vector3(-0.35, wh - 0.07, 0.01), Vector3(0.35, wh, 0.44), rappaus)
	laat.call(Vector3(-0.07, 1.98, 0.42), Vector3(0.07, 2.16, 0.43), vari(Color(0.72, 0.71, 0.67), 0.4))
	S.osa(n, B.cyl(0.012, 0.012, 0.014, 10), Vector3(0.045, 2.07, 0.435), vari(Color(0.3, 0.3, 0.3)), Vector3(90, 0, 0))
	S.yhdista(n)
	return n


## Halon verkko: neljännespölkky, jonka akseli on Y ja ydin origossa (tuohi.gdshader päättelee kyljen, päädyn ja halkaisupinnan).
static func halkoverkko(r: float, pit: float) -> ArrayMesh:
	var avain := "halko|%.3f|%.2f" % [r, pit]
	if not _mat.has(avain):
		var m := Muoto.new()
		var renkaat := []
		for y: float in [0.0, pit]:
			var q := PackedVector3Array([Vector3(0, y, 0)])
			for i in 9:
				var a := deg_to_rad(-55.0 + 110.0 * i / 8.0)
				q.append(Vector3(cos(a) * r, y, sin(a) * r))
			renkaat.append(q)
		m.loft(renkaat, B.mat(Color.WHITE), true, 25.0)
		var v := m.verkko()
		v.surface_set_material(0, null)
		_mat[avain] = v
	return _mat[avain]


## Tuli takan tulipesään (juuri hiilloksella, leveys X:n suuntaan): liekit, hehkuvat hiilet. Valo tulee kutsujalta.
static func tuli(lev := 0.36, h := 0.34) -> Node3D:
	var n := Node3D.new()
	n.name = "Tuli"
	var e := S.Era.new()
	var rng := RandomNumberGenerator.new()
	rng.seed = 4
	for i in 26:
		e.laatikko(Vector3.ONE * rng.randf_range(0.018, 0.034), Vector3(rng.randf_range(-lev, lev) / 2.0, rng.randf_range(0.0, 0.03), rng.randf_range(-0.07, 0.07)), Color(1, 1, 1),
			Vector3(rng.randf() * 90.0, rng.randf() * 90.0, 0))
	_varjoton(e.valmis(n, "Hiilet", K.hehku(Color(1.0, 0.32, 0.06), 1.4)))
	for i in 5:
		var x := (i - 2) * lev / 5.0
		var kork: float = h * [0.62, 0.86, 1.0, 0.78, 0.55][i]
		var r: float = [0.045, 0.055, 0.062, 0.052, 0.042][i]
		for sisa in 2:
			var k := kork * (1.0 if sisa == 0 else 0.6)
			var rr := r * (1.0 if sisa == 0 else 0.55)
			var m := Muoto.new()
			var mat := _liekkimat(k, i + sisa * 0.6, Color(1.0, 0.68, 0.2) if sisa == 0 else Color(1.0, 0.95, 0.68), Color(0.92, 0.26, 0.05) if sisa == 0 else Color(1.0, 0.72, 0.22))
			m.sorvi(Vector3.ZERO, Vector3.UP, [Vector2(0, 0), Vector2(rr * 0.7, k * 0.03), Vector2(rr, k * 0.16), Vector2(rr * 0.82, k * 0.36), Vector2(rr * 0.5, k * 0.6), Vector2(rr * 0.2, k * 0.84), Vector2(0, k)],
				mat, 12, 80.0)
			var mi := _varjoton(m.solmu(n, "Liekki"))
			mi.position = Vector3(x, 0.005, (0.02 if i % 2 == 0 else -0.03) + sisa * 0.035)
	return n


## Punottu halkokori ja pystyssä olevat koivuhalot (juuri lattialla).
static func halkokori(r := 0.14, h := 0.27) -> Node3D:
	var n := Node3D.new()
	n.name = "Halkokori"
	var m := Muoto.new()
	var paju := K.kangas(Color(0.58, 0.42, 0.24), 3, Color(0.46, 0.32, 0.17), Color(0.67, 0.51, 0.31), 0.014)
	m.sorvi(Vector3.ZERO, Vector3.UP, [Vector2(0, 0), Vector2(r * 0.8, 0), Vector2(r * 0.95, h * 0.5), Vector2(r, h), Vector2(r * 0.9, h), Vector2(r * 0.72, 0.02), Vector2(0, 0.02)], paju, 24)
	for i in 28:  # punottu reuna
		var a := i * TAU / 28.0
		var b := a + TAU / 28.0 * 1.4
		m.tanko(Vector3(cos(a) * r * 0.97, h - 0.012, sin(a) * r * 0.97), Vector3(cos(b) * r * 0.97, h + 0.014, sin(b) * r * 0.97), 0.008, paju, -1.0, 5)
	m.solmu(n, "Kori")
	for i in 6:
		var a := i * TAU / 6.0 + 0.4
		var d := 0.045 if i < 5 else 0.0
		var ulos := Vector3(cos(a), 0, sin(a))
		var mi := S.osa(n, halkoverkko(0.05, 0.36), ulos * d + Vector3(0, 0.022, 0), Puupinta.koivu(0.05, i % 4))
		mi.basis = Basis(ulos.cross(Vector3.UP).normalized(), -0.09) * Basis(Vector3.UP, -a) if i < 5 else Basis(Vector3.UP, 1.1)
	return n


# --- Makuuhuone -----------------------------------------------------------------------------------------------------

## Violetti kerrossänky (paikallinen X = pituus 2,0, Z = syvyys 0,85, etu = +1/-1): tolpat nuppeineen, laidat, päätylaudat, patjat, peitot
## käännetyin lakanoin ja tyynyt; yläpedin turvalaita ja tikkaat etupuolella. peitot = [ala, ylä]. Ei törmäystä.
static func kerrossanky(etu: float, peitot: Array, c := Color(0.72, 0.4, 0.72)) -> Node3D:
	var n := Node3D.new()
	n.name = "Kerrossanky"
	var e := S.Era.new()
	for px: float in [-0.98, 0.98]:
		for pz: float in [-0.4, 0.4]:
			e.laatikko(Vector3(0.07, 1.8, 0.07), Vector3(px, 0.9, pz), c)
			e.laatikko(Vector3(0.078, 0.016, 0.078), Vector3(px, 1.806, pz), c.darkened(0.08))
			e.pallo(0.032, Vector3(px, 1.836, pz), c.lightened(0.06))
			for y: float in [0.4, 1.4]:  # pultinkannat
				e.lierio(0.013, 0.013, 0.006, Vector3(px, y, pz + signf(pz) * 0.037), Color(0.72, 0.72, 0.7), Vector3(90, 0, 0), 10)
	var patja := K.kangas(Color(0.9, 0.88, 0.82), 1, Color(0.78, 0.8, 0.86), Color(0.62, 0.66, 0.76), 0.03)
	var lakana := K.kangas(Color(0.96, 0.96, 0.94), 5)
	for li in 2:
		var y: float = [0.4, 1.4][li]
		for pz: float in [-0.41, 0.41]:
			e.laatikko(Vector3(1.9, 0.14, 0.03), Vector3(0, y, pz), c)
			e.laatikko(Vector3(1.9, 0.012, 0.036), Vector3(0, y + 0.07, pz), c.lightened(0.05))
		for px: float in [-0.98, 0.98]:
			e.laatikko(Vector3(0.035, 0.14, 0.76), Vector3(px, y, 0), c)
			for k in 2:  # päätylaudat, välissä rako
				e.laatikko(Vector3(0.026, 0.115, 0.76), Vector3(px, y + 0.225 + k * 0.145, 0), c.darkened(0.05))
		for i in 7:  # pohjan sälelaudat (alapedin nukkuja näkee yläpedin pohjan)
			e.laatikko(Vector3(0.09, 0.018, 0.78), Vector3(-0.78 + i * 0.26, y + 0.012, 0), Color(0.8, 0.62, 0.4))
		_pehmea(S.osa(n, S.pehmuste(Vector3(1.88, 0.15, 0.78), 0.04), Vector3(0, y + 0.1, 0), patja))
		_pehmea(S.osa(n, S.pehmuste(Vector3(1.36, 0.075, 0.82), 0.036, 0.02), Vector3(0.24, y + 0.2, 0), peitot[li]))
		_pehmea(S.osa(n, S.pehmuste(Vector3(0.18, 0.086, 0.824), 0.04), Vector3(-0.5, y + 0.203, 0), lakana, Vector3(0, 0, -3)))
		_pehmea(S.osa(n, S.pehmuste(Vector3(0.34, 0.12, 0.58), 0.055, 0.025), Vector3(-0.755, y + 0.225, 0), lakana, Vector3(0, 0, 8)))
	var fz := 0.41 * etu
	e.laatikko(Vector3(1.3, 0.06, 0.035), Vector3(-0.33, 1.8, fz), c)
	e.laatikko(Vector3(1.3, 0.05, 0.026), Vector3(-0.33, 1.66, fz), c.darkened(0.04))
	for px: float in [-0.6, -0.15, 0.3]:
		e.laatikko(Vector3(0.04, 0.32, 0.03), Vector3(px, 1.64, fz), c)
	var lz := 0.455 * etu
	for px: float in [0.5, 0.9]:
		e.laatikko(Vector3(0.04, 1.62, 0.04), Vector3(px, 0.81, lz), c)
		e.pallo(0.021, Vector3(px, 1.622, lz), c.lightened(0.06))
	for y: float in [0.25, 0.6, 0.95, 1.3]:
		e.lierio(0.017, 0.017, 0.38, Vector3(0.7, y, lz), Color(0.82, 0.64, 0.42), Vector3(0, 0, 90), 12)
	e.valmis(n, "Runko", pinta(0.42))
	return n


## Kannettava kasettiradio 0,38 x 0,17 x 0,11 (juuri pohjan keskellä, etu +Z): kaiuttimet, kasettiluukku, asteikko, näppäimet ja kahva.
static func kasettiradio() -> Node3D:
	var n := Node3D.new()
	n.name = "Kasettiradio"
	var hop := Color(0.62, 0.63, 0.66)
	S.osa(n, S.pehmuste(Vector3(0.38, 0.165, 0.11), 0.018), Vector3(0, 0.0875, 0), vari(hop, 0.35))
	var e := S.Era.new()
	var z := 0.055
	e.laatikko(Vector3(0.35, 0.034, 0.004), Vector3(0, 0.145, z), Color(0.1, 0.1, 0.11))
	e.laatikko(Vector3(0.2, 0.014, 0.002), Vector3(-0.04, 0.146, z + 0.003), Color(0.93, 0.9, 0.72))
	for i in 12:
		e.laatikko(Vector3(0.0015, 0.006, 0.001), Vector3(-0.13 + i * 0.0165, 0.146, z + 0.0045), Color(0.15, 0.15, 0.15))
	e.laatikko(Vector3(0.002, 0.014, 0.0015), Vector3(-0.012, 0.146, z + 0.005), Color(0.85, 0.12, 0.08))
	for i in 2:
		e.lierio(0.012, 0.012, 0.012, Vector3(0.105 + i * 0.038, 0.146, z + 0.007), Color(0.75, 0.75, 0.77), Vector3(90, 0, 0), 16)
	for s: float in [-1.0, 1.0]:
		var c := Vector3(s * 0.122, 0.07, z)
		e.lierio(0.054, 0.054, 0.006, c, Color(0.3, 0.31, 0.33), Vector3(90, 0, 0), 26)
		e.lierio(0.048, 0.048, 0.007, c, Color(0.07, 0.07, 0.075), Vector3(90, 0, 0), 26)
		for i in 5:  # ritilän renkaat
			e.laatikko(Vector3(0.09 - absf(i - 2) * 0.014, 0.002, 0.001), c + Vector3(0, (i - 2) * 0.016, 0.004), Color(0.4, 0.41, 0.43))
		e.lierio(0.014, 0.014, 0.009, c, Color(0.6, 0.61, 0.63), Vector3(90, 0, 0), 16)
	e.laatikko(Vector3(0.108, 0.07, 0.006), Vector3(0, 0.068, z), Color(0.14, 0.14, 0.15))
	e.laatikko(Vector3(0.09, 0.05, 0.002), Vector3(0, 0.07, z + 0.004), Color(0.05, 0.05, 0.055))
	for s: float in [-1.0, 1.0]:
		e.lierio(0.009, 0.009, 0.002, Vector3(s * 0.02, 0.07, z + 0.006), Color(0.9, 0.9, 0.88), Vector3(90, 0, 0), 12)
	for i in 6:
		e.laatikko(Vector3(0.019, 0.012, 0.022), Vector3(-0.055 + i * 0.022, 0.172, 0.022), Color(0.8, 0.2, 0.15) if i == 0 else Color(0.22, 0.22, 0.24))
	e.valmis(n, "Etulevy", pinta(0.4))
	K.putkiketju(n, [Vector3(-0.17, 0.15, 0), Vector3(-0.165, 0.215, -0.01), Vector3(0.165, 0.215, -0.01), Vector3(0.17, 0.15, 0)], 0.007, vari(Color(0.18, 0.18, 0.2), 0.5))
	K.putki(n, Vector3(0.15, 0.172, -0.035), Vector3(0.27, 0.44, -0.05), 0.0025, K.kromi(), 6)
	return n


## Pöytävalaisin: sininen vaasimainen jalka ja kangasvarjostin (juuri pöydän pinnalla).
static func poytavalaisin(c := Color(0.16, 0.32, 0.56)) -> Node3D:
	var n := Node3D.new()
	n.name = "Poytavalaisin"
	var m := Muoto.new()
	m.sorvi(Vector3.ZERO, Vector3.UP, [Vector2(0, 0), Vector2(0.062, 0), Vector2(0.064, 0.012), Vector2(0.034, 0.026), Vector2(0.05, 0.06), Vector2(0.058, 0.1), Vector2(0.044, 0.15), Vector2(0.018, 0.185),
		Vector2(0.016, 0.2), Vector2(0, 0.2)], vari(c, 0.18), 22, 50.0)
	m.tanko(Vector3(0, 0.198, 0), Vector3(0, 0.27, 0), 0.007, K.rosteri(MESSINKI))
	var kangas := K.kangas(Color(0.95, 0.9, 0.75), 5)
	m.sorvi(Vector3.ZERO, Vector3.UP, [Vector2(0.126, 0.25), Vector2(0.13, 0.25), Vector2(0.082, 0.405), Vector2(0.078, 0.405), Vector2(0.126, 0.25)], kangas, 28)
	m.sorvi(Vector3.ZERO, Vector3.UP, [Vector2(0, 0.33), Vector2(0.02, 0.33), Vector2(0.024, 0.355), Vector2(0, 0.38)], K.hehku(Color(1.0, 0.92, 0.76), 1.0), 12)
	m.solmu(n, "Valaisin")
	return n


## Punainen lippis tasolla (juuri lipan tasossa kuvun keskellä, lippa +Z): kupu saumoineen, nappi ja kaareva lippa.
static func lippis(c := Color(0.62, 0.06, 0.07)) -> Node3D:
	var n := Node3D.new()
	n.name = "Lippis"
	var m := Muoto.new()
	var kangas := vari(c, 0.9)
	var renkaat := []
	for i in 7:
		var a := PI / 2.0 * i / 6.4
		renkaat.append(Muoto.soikio(Vector3(0, 0.004 + sin(a) * 0.105, 0), Vector3(cos(a) * 0.086, 0, 0), Vector3(0, 0, cos(a) * 0.1), 24, 2.2))
	m.loft(renkaat, kangas, true, 60.0)
	var lippa := []
	for i in 7:
		var u := i / 6.0
		var w := 0.082 * sqrt(maxf(1.0 - pow(u, 3.0), 0.02))
		var r := PackedVector3Array()
		for k in 9:
			var v := -1.0 + k * 0.25
			r.append(Vector3(v * w, 0.014 - 0.016 * v * v - 0.004 * u, 0.07 + u * 0.085))
		for k in range(8, -1, -1):
			var v := -1.0 + k * 0.25
			r.append(Vector3(v * w, 0.009 - 0.016 * v * v - 0.004 * u, 0.07 + u * 0.085))
		lippa.append(r)
	m.loft(lippa, vari(c.darkened(0.12), 0.9), true, 60.0)
	m.solmu(n, "Kupu")
	var e := S.Era.new()
	e.pallo(0.009, Vector3(0, 0.112, 0), c.darkened(0.2))
	e.laatikko(Vector3(0.05, 0.034, 0.004), Vector3(0, 0.05, 0.0925), Color(0.95, 0.94, 0.9), Vector3(-24, 0, 0))
	e.valmis(n, "Merkki", pinta(0.8))
	return n


# --- Eteinen --------------------------------------------------------------------------------------------------------

## Kenkäpari (juuri lattialla parin keskellä, kärjet +Z): pohja, päällinen, suuaukko ja nauhat.
static func kengat(c: Color, pohja := Color(0.92, 0.91, 0.87)) -> Node3D:
	var n := Node3D.new()
	n.name = "Kengat"
	var m := Muoto.new()
	var e := S.Era.new()
	for s: float in [-1.0, 1.0]:
		m.tf = Transform3D(Basis(Vector3.UP, s * 0.07), Vector3(s * 0.065, 0, -s * 0.012))
		m.runko([[-0.138, 0.028, 0.0, 0.026], [-0.125, 0.03, 0.0, 0.036], [-0.05, 0.026, 0.0, 0.034], [0.05, 0.024, 0.0, 0.046], [0.11, 0.024, 0.0, 0.038], [0.142, 0.026, 0.004, 0.018]], vari(pohja, 0.7), 16, 4.0)
		m.runko([[-0.132, 0.07, 0.024, 0.024], [-0.115, 0.095, 0.022, 0.034], [-0.05, 0.098, 0.022, 0.035], [0.0, 0.082, 0.022, 0.039], [0.05, 0.06, 0.022, 0.042], [0.1, 0.05, 0.022, 0.036], [0.134, 0.036, 0.022, 0.016]],
			vari(c, 0.75), 18, 2.6)
		var t := m.tf
		e.b.add(B.sphere(0.034, 12), t * Transform3D(Basis.from_scale(Vector3(0.78, 0.2, 1.45)), Vector3(0, 0.096, -0.072)), Color(0.06, 0.06, 0.065))
		for i in 4:
			e.b.add(B.boxm(Vector3(0.036, 0.004, 0.006)), t * Transform3D(Basis(Vector3.RIGHT, 0.4), Vector3(0, 0.092 - i * 0.0085, -0.012 + i * 0.019)), Color(0.93, 0.92, 0.88))
	m.solmu(n, "Kengat")
	e.valmis(n, "Nauhat", pinta(0.8))
	return n


## Olkihattu hattuhyllylle (juuri lierin tasossa).
static func olkihattu() -> Node3D:
	var n := Node3D.new()
	n.name = "Olkihattu"
	var m := Muoto.new()
	var olki := K.kangas(Color(0.86, 0.72, 0.42), 3, Color(0.8, 0.65, 0.36), Color(0.9, 0.78, 0.5), 0.012)
	m.sorvi(Vector3.ZERO, Vector3.UP, [Vector2(0, 0.004), Vector2(0.085, 0.004), Vector2(0.155, 0.0), Vector2(0.157, 0.006), Vector2(0.09, 0.012), Vector2(0.08, 0.075), Vector2(0.06, 0.1), Vector2(0, 0.104)], olki, 28)
	m.sorvi(Vector3.ZERO, Vector3.UP, [Vector2(0.09, 0.014), Vector2(0.0925, 0.014), Vector2(0.0875, 0.042), Vector2(0.0835, 0.042)], vari(Color(0.2, 0.25, 0.42), 0.9), 28)
	m.solmu(n, "Hattu")
	return n


# --- PA-laitteet ----------------------------------------------------------------------------------------------------

## Kaiutinteline (juuri lattialla): kolmijalka tukivarsineen, kiristin, teleskooppiputki ja kaiuttimen istukka korkeudella h.
static func kaiutinteline(h := 1.175) -> Node3D:
	var n := Node3D.new()
	n.name = "Kaiutinteline"
	var musta := Ravintola.musta(0.5)
	S.osa(n, B.cyl(0.024, 0.024, 0.72, 14), Vector3(0, 0.44, 0), musta)
	S.osa(n, B.cyl(0.018, 0.018, h - 0.75, 14), Vector3(0, 0.76 + (h - 0.75) / 2.0, 0), K.rosteri(Color(0.55, 0.56, 0.58)))
	S.osa(n, B.cyl(0.034, 0.034, 0.07, 14), Vector3(0, 0.78, 0), musta)
	S.osa(n, B.cyl(0.01, 0.01, 0.06, 8), Vector3(0.045, 0.78, 0), musta, Vector3(0, 0, 90))
	S.osa(n, B.cyl(0.032, 0.032, 0.05, 14), Vector3(0, 0.47, 0), musta)
	S.osa(n, B.cyl(0.032, 0.032, 0.05, 14), Vector3(0, 0.14, 0), musta)
	S.osa(n, B.cyl(0.05, 0.03, 0.05, 16), Vector3(0, h - 0.025, 0), musta)
	for k in 3:
		var u := Vector3(cos(k * TAU / 3.0), 0, sin(k * TAU / 3.0))
		K.putki(n, Vector3(0, 0.47, 0) + u * 0.03, u * 0.35 + Vector3(0, 0.012, 0), 0.0115, musta)
		K.putki(n, Vector3(0, 0.14, 0) + u * 0.03, u * 0.205 + Vector3(0, 0.215, 0), 0.008, musta)
		S.osa(n, B.sphere(0.017, 10), u * 0.35 + Vector3(0, 0.016, 0), vari(Color(0.03, 0.03, 0.03), 0.9))
	S.yhdista(n)
	return n


## Basson kartio kaiuttimen etupintaan (akseli Y ulospäin, mokki_interior.gd sykkii sitä x:n ja z:n suunnassa): kumireuna, kartio ja pölykupu.
static func kartio(r := 0.155) -> MeshInstance3D:
	var m := Muoto.new()
	m.sorvi(Vector3.ZERO, Vector3.UP, [Vector2(0, 0), Vector2(r, 0), Vector2(r, 0.004), Vector2(r * 0.95, 0.012), Vector2(r * 0.88, 0.012), Vector2(r * 0.84, 0.005)], vari(Color(0.05, 0.05, 0.055), 0.35), 32, 50.0)
	m.sorvi(Vector3.ZERO, Vector3.UP, [Vector2(r * 0.84, 0.005), Vector2(r * 0.36, 0.002)], vari(Color(0.16, 0.155, 0.15), 0.8), 32, 50.0)
	m.sorvi(Vector3.ZERO, Vector3.UP, [Vector2(r * 0.37, 0.002), Vector2(r * 0.32, 0.012), Vector2(r * 0.2, 0.02), Vector2(0, 0.024)], vari(Color(0.24, 0.24, 0.25), 0.3), 24, 60.0)
	var mi := MeshInstance3D.new()
	mi.name = "Kartio"
	mi.mesh = m.verkko()
	return mi


## Kuuden kanavan vahvistinmikseri 0,55 x 0,42 (juuri pöydän pinnalla, etu +Z): kiilarunko, viisto paneeli nuppiriveineen, liu'ut,
## merkintäteippi, graafinen taajuuskorjain, tasomittarit ja takareunan liittimet johtoineen.
static func mikseri() -> Node3D:
	var n := Node3D.new()
	n.name = "Mikseri"
	var h0 := 0.04  # etureunan korkeus
	var h1 := 0.105  # takaosan korkeus
	var zt := -0.165  # viiston paneelin takareuna, siitä taakse vaakasuora liitinpaneeli
	var m := Muoto.new()
	for q: Array in [[-0.262, 0.262, 0.0, Color(0.23, 0.25, 0.29)], [-0.276, -0.26, 0.007, Color(0.07, 0.07, 0.08)], [0.26, 0.276, 0.007, Color(0.07, 0.07, 0.08)]]:
		var k: float = q[2]
		var renkaat := []
		for x: float in [q[0], q[1]]:
			renkaat.append(PackedVector3Array([Vector3(x, 0, -0.205 - k), Vector3(x, 0, 0.205 + k), Vector3(x, h0 + k, 0.205 + k), Vector3(x, h1 + k, zt), Vector3(x, h1 + k, -0.205 - k)]))
		m.loft(renkaat, vari(q[3], 0.5), true, 15.0)
	m.solmu(n, "Runko")
	var a := atan2(h1 - h0, 0.205 - zt)
	var pn := Node3D.new()
	pn.name = "Paneeli"
	pn.position = Vector3(0, (h0 + h1) / 2.0, (0.205 + zt) / 2.0)
	pn.rotation.x = a
	n.add_child(pn)
	var e := S.Era.new()
	var mu := Color(0.06, 0.06, 0.065)
	var va := Color(0.9, 0.9, 0.88)
	for ch in 6:
		var x := -0.232 + ch * 0.05
		e.laatikko(Vector3(0.0015, 0.0015, 0.35), Vector3(x + 0.025, 0.0006, 0), Color(0.62, 0.64, 0.68))
		for r in 6:
			var z := -0.163 + r * 0.03
			e.lierio(0.0085, 0.0095, 0.013, Vector3(x, 0.0065, z), [Color(0.75, 0.14, 0.12), va, va, va, Color(0.2, 0.42, 0.72), Color(0.24, 0.55, 0.36)][r], Vector3.ZERO, 12)
			e.laatikko(Vector3(0.0018, 0.002, 0.008), Vector3(x, 0.0135, z - 0.003), mu, Vector3(0, (ch * 47 + r * 31) % 90 - 45.0, 0))
		e.laatikko(Vector3(0.005, 0.002, 0.125), Vector3(x, 0.0012, 0.085), mu)
		for t in 6:
			e.laatikko(Vector3(0.012, 0.0012, 0.0015), Vector3(x + 0.012, 0.0008, 0.03 + t * 0.022), Color(0.75, 0.76, 0.78))
		_liuku(e, Vector3(x, 0.0, [0.055, 0.07, 0.04, 0.105, 0.125, 0.09][ch]), va)
	# Merkintäteippi etureunassa ja tussin jäljet
	e.laatikko(Vector3(0.3, 0.0015, 0.02), Vector3(-0.107, 0.001, 0.168), Color(0.94, 0.92, 0.82))
	for ch in 6:
		for k in 2:
			e.laatikko(Vector3(0.012 + 0.006 * float((ch + k) % 2), 0.001, 0.0022), Vector3(-0.238 + ch * 0.05 + k * 0.009, 0.0022, 0.165 + k * 0.006), Color(0.1, 0.12, 0.4), Vector3(0, (ch % 3 - 1) * 9.0, 0))
	# Graafinen taajuuskorjain, mittarit, efektinuppi ja päälliu'ut
	e.laatikko(Vector3(0.165, 0.0015, 0.085), Vector3(0.166, 0.001, -0.135), Color(0.12, 0.13, 0.15))
	for i in 9:
		var x := 0.098 + i * 0.017
		e.laatikko(Vector3(0.003, 0.002, 0.066), Vector3(x, 0.0015, -0.135), mu)
		e.laatikko(Vector3(0.009, 0.01, 0.007), Vector3(x, 0.006, -0.135 + 0.016 * sin(i * 1.1)), va)
	for s in 2:
		for i in 8:
			e.laatikko(Vector3(0.007, 0.003, 0.0075), Vector3(0.226 + s * 0.012, 0.0015, 0.01 + i * 0.012), Color(0.55, 0.12, 0.1) if i < 2 else (Color(0.6, 0.5, 0.12) if i < 4 else Color(0.14, 0.42, 0.18)))
	for i in 3:
		e.lierio(0.012, 0.0135, 0.015, Vector3(0.1 + i * 0.038, 0.0075, -0.055), [Color(0.24, 0.55, 0.36), Color(0.2, 0.42, 0.72), va][i], Vector3.ZERO, 14)
		e.laatikko(Vector3(0.002, 0.002, 0.012), Vector3(0.1 + i * 0.038, 0.0155, -0.059), mu, Vector3(0, 25.0 - i * 30.0, 0))
	for i in 2:
		var x := 0.115 + i * 0.05
		e.laatikko(Vector3(0.006, 0.002, 0.125), Vector3(x, 0.0012, 0.085), mu)
		for t in 6:
			e.laatikko(Vector3(0.014, 0.0012, 0.0015), Vector3(x + 0.014, 0.0008, 0.03 + t * 0.022), Color(0.75, 0.76, 0.78))
		_liuku(e, Vector3(x, 0.0, 0.065), Color(0.8, 0.14, 0.12))
	e.valmis(pn, "Nupit", pinta(0.45))
	# Liittimet takareunassa ja kaksi kiinni jätettyä plugia johtoineen
	var l := S.Era.new()
	for i in 6:
		l.lierio(0.012, 0.012, 0.004, Vector3(-0.232 + i * 0.05, h1 + 0.002, -0.187), Color(0.68, 0.69, 0.71), Vector3.ZERO, 16)
		l.lierio(0.009, 0.009, 0.005, Vector3(-0.232 + i * 0.05, h1 + 0.002, -0.187), mu, Vector3.ZERO, 16)
	for i in 4:
		l.lierio(0.007, 0.007, 0.005, Vector3(0.1 + i * 0.036, h1 + 0.002, -0.187), Color(0.75, 0.6, 0.3), Vector3.ZERO, 12)
	for i: int in [0, 2]:
		l.lierio(0.0085, 0.01, 0.05, Vector3(-0.232 + i * 0.05, h1 + 0.028, -0.187), Color(0.5, 0.51, 0.53), Vector3.ZERO, 12)
	l.valmis(n, "Liittimet", pinta(0.4))
	for i: int in [0, 2]:
		var p := Vector3(-0.232 + i * 0.05, h1 + 0.052, -0.187)
		var j := Muoto.new()
		var v := i * 0.02  # pöydän reunan yli lattialle ja pöydän alta pääteräkkiin
		j.putki([p, p + Vector3(0.0, 0.03, -0.01), p + Vector3(0.01, 0.0, -0.06), Vector3(p.x + 0.04, 0.006, -0.3), Vector3(0.16 + v, 0.006, -0.4), Vector3(0.21 + v, 0.004, -0.455),
			Vector3(0.23 + v, -0.06, -0.468), Vector3(0.24 + v, -0.4, -0.47), Vector3(0.25 + v, -0.72, -0.46), Vector3(0.3 + v, -0.735, -0.38), Vector3(0.46 + v, -0.735, 0.1),
			Vector3(0.5 + v, -0.735, 0.45), Vector3(0.55 + v, -0.68, 0.63), Vector3(0.55 + v, -0.63, 0.66)], 0.0045, vari(Color(0.05, 0.05, 0.05), 0.6), 6)
		j.solmu(n, "Johto")
	return n


static func _liuku(e: S.Era, p: Vector3, c: Color) -> void:
	e.laatikko(Vector3(0.016, 0.012, 0.024), p + Vector3(0, 0.008, 0), c)
	e.laatikko(Vector3(0.0165, 0.0015, 0.003), p + Vector3(0, 0.0145, 0), Color(0.08, 0.08, 0.08))


## Pääteräkki 0,5 x 0,45 x 0,45 (juuri lattialla, etu +Z): kuljetuslaatikko alumiinilistoin ja kulmapaloin, päätevahvistin, taajuuskorjain
## ja tuuletuslevy, kannella kaapelikerä. Ei törmäystä.
static func paaterakki() -> Node3D:
	var n := Node3D.new()
	n.name = "Paaterakki"
	var w := 0.5
	var h := 0.45
	var d := 0.44
	var laatikko := Ravintola.musta(0.7)
	S.laatikko(n, Vector3(w - 0.01, h - 0.03, d - 0.04), Vector3(0, h / 2.0 + 0.005, -0.02), laatikko)
	for s: float in [-1.0, 1.0]:
		S.laatikko(n, Vector3(0.02, h - 0.03, d - 0.01), Vector3(s * (w / 2.0 - 0.01), h / 2.0 + 0.005, 0), laatikko)
	S.laatikko(n, Vector3(w, 0.02, d - 0.01), Vector3(0, h - 0.01, 0), laatikko)
	S.laatikko(n, Vector3(w, 0.02, d - 0.01), Vector3(0, 0.03, 0), laatikko)
	var e := S.Era.new()
	var alu := Color(0.66, 0.67, 0.69)
	for sx: float in [-1.0, 1.0]:
		for y: float in [0.03, h - 0.008]:
			e.laatikko(Vector3(0.022, 0.022, d), Vector3(sx * (w / 2.0 - 0.009), y, 0), alu)
			for sz: float in [-1.0, 1.0]:
				e.laatikko(Vector3(0.05, 0.05, 0.05), Vector3(sx * (w / 2.0 - 0.022), y + (0.012 if y < 0.1 else -0.012), sz * (d / 2.0 - 0.022)), alu.darkened(0.18))
		for sz: float in [-1.0, 1.0]:
			e.laatikko(Vector3(0.02, h - 0.04, 0.02), Vector3(sx * (w / 2.0 - 0.009), h / 2.0, sz * (d / 2.0 - 0.009)), alu)
			e.lierio(0.02, 0.016, 0.02, Vector3(sx * 0.19, 0.01, sz * 0.16), Color(0.05, 0.05, 0.05), Vector3.ZERO, 12)
		e.laatikko(Vector3(0.006, 0.05, 0.13), Vector3(sx * (w / 2.0 + 0.003), 0.29, 0), Color(0.35, 0.36, 0.38))  # kantokahvat
		e.laatikko(Vector3(0.014, 0.018, 0.11), Vector3(sx * (w / 2.0 + 0.01), 0.285, 0), Color(0.08, 0.08, 0.08))
	for sz: float in [-1.0, 1.0]:
		for y: float in [0.03, h - 0.008]:
			e.laatikko(Vector3(w, 0.02, 0.02), Vector3(0, y, sz * (d / 2.0 - 0.009)), alu)
	# Laitteet etuaukossa
	var z := d / 2.0 - 0.035
	for q: Array in [[0.33, 0.13, Color(0.2, 0.21, 0.23)], [0.23, 0.05, Color(0.13, 0.13, 0.15)], [0.125, 0.13, Color(0.09, 0.09, 0.1)]]:
		e.laatikko(Vector3(0.45, float(q[1]) - 0.006, 0.012), Vector3(0, q[0], z), q[2])
		for sx: float in [-1.0, 1.0]:
			for t: float in [-1.0, 1.0]:
				e.lierio(0.005, 0.005, 0.004, Vector3(sx * 0.214, float(q[0]) + t * (float(q[1]) / 2.0 - 0.014), z + 0.008), Color(0.75, 0.75, 0.75), Vector3(90, 0, 0), 8)
	var f := z + 0.006
	for s: float in [-1.0, 1.0]:  # pääte: tasonsäädöt, kahvat ja tuuletusraot
		e.lierio(0.021, 0.023, 0.018, Vector3(s * 0.05, 0.345, f + 0.009), Color(0.82, 0.82, 0.8), Vector3(90, 0, 0), 20)
		e.laatikko(Vector3(0.003, 0.016, 0.003), Vector3(s * 0.05, 0.352, f + 0.019), Color(0.1, 0.1, 0.1))
		for i in 9:
			e.laatikko(Vector3(0.05, 0.0035, 0.002), Vector3(s * 0.05, 0.312 - i * 0.0045, f + 0.0012) if i < 5 else Vector3(s * 0.155, 0.30 + (i - 5) * 0.007, f + 0.0012), Color(0.03, 0.03, 0.03))
		e.laatikko(Vector3(0.014, 0.1, 0.012), Vector3(s * 0.193, 0.33, f + 0.03), Color(0.6, 0.61, 0.63))
		for t: float in [-1.0, 1.0]:
			e.laatikko(Vector3(0.014, 0.012, 0.03), Vector3(s * 0.193, 0.33 + t * 0.044, f + 0.015), Color(0.6, 0.61, 0.63))
	for i in 14:  # taajuuskorjaimen liu'ut
		e.laatikko(Vector3(0.002, 0.032, 0.001), Vector3(-0.13 + i * 0.02, 0.23, f + 0.001), Color(0.02, 0.02, 0.02))
		e.laatikko(Vector3(0.011, 0.005, 0.007), Vector3(-0.13 + i * 0.02, 0.23 + 0.009 * sin(i * 0.8), f + 0.004), Color(0.85, 0.85, 0.83))
	for r in 7:
		e.laatikko(Vector3(0.36, 0.006, 0.002), Vector3(0, 0.08 + r * 0.015, f + 0.001), Color(0.02, 0.02, 0.02))
	# Kaapelikerä kannella
	for i in 4:
		var t := TorusMesh.new()
		t.inner_radius = 0.075 + 0.006 * (i % 2)
		t.outer_radius = t.inner_radius + 0.014
		t.rings = 28
		t.ring_segments = 6
		e.b.add(t, Transform3D(Basis(Vector3.RIGHT, 0.05 * (i - 1.5)), Vector3(-0.08 + 0.006 * (i % 3), h + 0.013 + i * 0.009, -0.05)), Color(0.07, 0.07, 0.08) if i % 2 == 0 else Color(0.85, 0.45, 0.1))
	e.valmis(n, "Laitteet", pinta(0.45))
	S.yhdista(n)
	return n
