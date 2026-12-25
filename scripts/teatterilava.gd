## Kaupunginteatterin näyttämö, lavasteet ja sivunäyttämöt (teatteri_game.gd): näyttämön lattia ja kuori, näyttämöaukko, esirippu,
## tupa- ja metsälavaste, kuu, köysirivi, inspisientin pöytä, rekvisiittapöytä, ukkospelti ja katsomo. Mitat, köysien ja asemien
## paikat sekä kankaiden liike ovat pelissä (teatteri_game.gd); tämä tiedosto tekee vain ulkonäön.
## Esikuvat: R. Ollikainen, Suomalainen ideaalimaisema näyttämön tyyppikulisseissa (Aalto 2014): seuranäyttämöiden vakiokulissit eli
## maalattu hirsitupa, järvimaisema ja leikatut koivu- ja mäntykulissit, joiden reuna on vedetty tummalla, uuni irtolavasteena ja
## vaalea näyttämöaukko punaisin kapoin; Wikimedia Commons: Kovový plát.jpg (ukkospelti), Mantegno in legno.JPG ja Fly gallery pin
## rail.jpg (naulapalkki, köysitapit ja vyyhdit), Fly Tower Battens.JPG (putkitangot vaijereissa); theatrecrafts.com ja Wikipedia
## (Prompt corner, Cue light, Flat): inspisientin pöydän valomerkit ja kulissilohkon puukehikko.
## Akselit kuten pelissä: lattia y = 0, origo näyttämöaukon keskellä etureunassa, +Z katsomo.
## Hahmoja lähellä olevat ohuet osat (köydet, tapit, pöydän reunat) ovat perusmuotoja solmussa l, jota ei yhdistetä: läpimenotarkistus
## (tools/testit/asento.gd) mittaa ne tarkasti. Muu menee solmuun p, jonka peli yhdistää (S.yhdista).

const B := preload("res://scripts/build.gd")
const K := preload("res://scripts/kalusteet.gd")
const S := preload("res://scripts/sisustus.gd")
const Muoto := preload("res://scripts/muoto.gd")
const Elokuvasali := preload("res://scripts/elokuvasali.gd")
const Kartanosali := preload("res://scripts/kartanosali.gd")
const Ravintola := preload("res://scripts/ravintola.gd")

const DROP_Z := -4.7
const PUNA := Color(0.46, 0.07, 0.075)  # esiripun sametti
const KULTA := Color(0.76, 0.58, 0.25)
const NORSU := Color(0.8, 0.75, 0.63)  # näyttämöaukon öljymaali
const SEINA := Color(0.25, 0.19, 0.155)  # tummaksi petsattu ponttilauta
const MANTY := Color(0.74, 0.58, 0.38)  # kulissien kehikot
const RAUTA := Color(0.13, 0.13, 0.14)
const KOYSI := Color(0.74, 0.63, 0.43)
# Sateenvarjo pöydällä vinottain (kulma asteina ja siirto): kärki ei osu lyhtyyn eikä koukku kulissista ohi juoksevan käteen.
const VARJO_KULMA := 36.0
const VARJO_SIIRTO := Vector3(-0.08, 0, 0)


static func _varj(nimi: String, o := {}) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/%s.gdshader" % nimi)
	for k: String in o:
		m.set_shader_parameter(k, o[k])
	return m


## Tasokuvio (xy, metreinä) levyksi z0..z1. Kelpaa myös kovera muoto (holvikaari).
static func _kilpi(m: Muoto, pts: Array, z0: float, z1: float, mat: Material) -> void:
	var renkaat := []
	for z: float in [z0, z1]:
		var r := PackedVector3Array()
		for q: Vector2 in pts:
			r.append(Vector3(q.x, q.y, z))
		renkaat.append(r)
	m.loft(renkaat, mat, true, 20.0)


## Kaaren pisteet asteina (0 = +x, 90 = +y).
static func _kaari(kesk: Vector2, r: float, a0: float, a1: float, n := 12) -> Array:
	var out := []
	for k in n + 1:
		var a := deg_to_rad(lerpf(a0, a1, float(k) / n))
		out.append(kesk + Vector2(cos(a), sin(a)) * r)
	return out


## Sauva pisteestä a pisteeseen b (poikkileikkaus lev x t) erään, mihin suuntaan tahansa.
static func _sauva(e: S.Era, a: Vector3, b: Vector3, lev: float, t: float, c: Color) -> void:
	var y := (b - a).normalized()
	var x := y.cross(Vector3(0, 0, 1) if absf(y.z) < 0.9 else Vector3(1, 0, 0)).normalized()
	e.b.add(B.boxm(Vector3(lev, a.distance_to(b), t)), Transform3D(Basis(x, y, x.cross(y)), (a + b) / 2.0), c)


# --- Verhot ---------------------------------------------------------------------------------------------------------

## Poimutettu näyttämöverho: juuri alareunan keskellä, leveys x, poimujen syvyys ±syv. Poimut ovat eri levyisiä, yläreunassa
## rypytettyinä matalampia. Verteksivärin r = laskoksen syvyys varjostimelle (shaders/nayttamo_verho.gdshader).
static func verho(w: float, h: float, poimuja: int, syv: float, mat: Material, siemen := 1) -> MeshInstance3D:
	var rng := RandomNumberGenerator.new()
	rng.seed = siemen
	var rajat: Array[float] = [0.0]
	var korko: Array[float] = []
	for i in poimuja:
		rajat.append(rajat[-1] + rng.randf_range(0.72, 1.28))
		korko.append(rng.randf_range(0.72, 1.0))
	var k := w / rajat[-1]
	const N := 8
	var rivit := [0.0, 0.06, 0.3, 0.62, 0.9, 1.0]  # osuus korkeudesta alhaalta
	var sar := poimuja * N + 1
	var v := PackedVector3Array()
	var nr := PackedVector3Array()
	var uv := PackedVector2Array()
	var c := PackedColorArray()
	var idx := PackedInt32Array()
	for ri in rivit.size():
		var f: float = rivit[ri]
		var amp := syv * (1.0 - 0.45 * f)
		for i in sar:
			var p := mini(i / N, poimuja - 1)
			var t := float(i - p * N) / N
			var lev := (rajat[p + 1] - rajat[p]) * k
			var d := (0.5 - 0.5 * cos(t * TAU)) * korko[p]
			var x := -w / 2.0 + rajat[p] * k + t * lev + 0.012 * (1.0 - f) * sin(p * 2.3 + t * TAU)
			v.append(Vector3(x, h * f, (d - 0.5) * 2.0 * amp))
			var dz := sin(t * TAU) * PI * korko[p] * 2.0 * amp
			nr.append(Vector3(-dz, 0, lev).normalized())
			uv.append(Vector2((rajat[p] + t * (rajat[p + 1] - rajat[p])) * k * 1.6, h * (1.0 - f)))
			c.append(Color(d, 0, 0))
	for ri in rivit.size() - 1:
		for i in sar - 1:
			var a := ri * sar + i
			var y := a + sar
			idx.append_array([y, y + 1, a + 1, y, a + 1, a])
	var ar := []
	ar.resize(Mesh.ARRAY_MAX)
	ar[Mesh.ARRAY_VERTEX] = v
	ar[Mesh.ARRAY_NORMAL] = nr
	ar[Mesh.ARRAY_TEX_UV] = uv
	ar[Mesh.ARRAY_COLOR] = c
	ar[Mesh.ARRAY_INDEX] = idx
	var am := ArrayMesh.new()
	am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, ar)
	var mi := MeshInstance3D.new()
	mi.name = "Verho"
	mi.mesh = am
	mi.material_override = mat
	return mi


## Esirippu köydessä: punainen sametti, kultahapsut ja putkitanko vaijereissa. z = esiripun paikka.
static func esirippu(n: Node3D, z: float) -> void:
	var ve := verho(10.8, 5.17, 42, 0.085, _varj("nayttamo_verho", {"vari": PUNA, "hapsu": 0.12, "korkeus": 5.17}), 7)
	ve.position = Vector3(0, 0.02, z)
	n.add_child(ve)
	_tanko(n, 5.24, z, 5.6)


## Ripustustanko: teräsputki, vaijerit ylös ja kiristimet.
static func _tanko(n: Node3D, y: float, z: float, puoli: float) -> void:
	var m := K.emali(Color(0.16, 0.16, 0.17))
	K.putki(n, Vector3(-puoli, y, z), Vector3(puoli, y, z), 0.024, m, 10)
	for i in 5:
		var x := lerpf(-puoli + 0.35, puoli - 0.35, i / 4.0)
		K.putki(n, Vector3(x, y, z), Vector3(x, y + 7.0, z), 0.0045, m, 5)
		S.osa(n, B.cyl(0.034, 0.034, 0.035, 10), Vector3(x, y, z), m, Vector3(0, 0, 90))
		S.osa(n, B.cyl(0.011, 0.011, 0.1, 8), Vector3(x, y + 0.12, z), m)


# --- Näyttämön kuori ------------------------------------------------------------------------------------------------

static func seinamat(c := SEINA, lauta := 0.14) -> ShaderMaterial:
	return _varj("sali_seina", {"paneeli": c, "paneeli_y": 100.0, "lauta": lauta, "leikkaus": Color(0.09, 0.07, 0.06)})


static func nayttamo(p: Node3D) -> void:
	_lattia(p)
	_seinat(p)
	_aukko(p)
	_ramppi(p)
	var musta := _varj("nayttamo_verho", {"vari": Color(0.15, 0.15, 0.17), "samett": 0.4, "korkeus": 5.6, "poly": 0.5, "pohja": 0.4})
	for sx: float in [-1.0, 1.0]:
		# Etummainen on 0,2 m odottavan näyttelijän takana, takimmainen on kapeampi, jotta juoksevan lavamiehen kädet (x 5,75) mahtuvat ohi.
		for q: Array in [[5.6, -1.64, 0.9], [5.42, -3.6, 0.6]]:
			var v := verho(q[2], 5.58, roundi(q[2] / 0.15), 0.06, musta, int(q[1] * 10.0 + sx) + 50)
			v.position = Vector3(sx * q[0], 0.02, q[1])
			p.add_child(v)
			K.putki(p, Vector3(sx * (q[0] - q[2] * 0.55), 5.63, q[1]), Vector3(sx * (q[0] + q[2] * 0.55), 5.63, q[1]), 0.02, B.mat(RAUTA))
	# Kulissien työvalot: siniseksi lakattu lamppu peltivarjostimessa siellä, missä pelin siniset valot ovat.
	var pelti := K.emali(Color(0.1, 0.16, 0.14))
	for sx: float in [-1.0, 1.0]:
		for z: float in [-1.8, -5.5]:
			var a := Vector3(sx * 7.6, 3.2, z)
			K.putki(p, a + Vector3(0, 0.1, 0), a + Vector3(0, 5.6, 0), 0.006, B.mat(Color(0.05, 0.05, 0.05)), 5)
			S.osa(p, B.cyl(0.035, 0.17, 0.12, 20), a + Vector3(0, 0.09, 0), pelti).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			S.osa(p, B.sphere(0.045, 12), a, K.hehku(Color(0.45, 0.6, 1.0), 2.4)).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


static func _lattia(p: Node3D) -> void:
	var lat := _varj("nayttamo_lattia")
	S.pinta(p, Vector3(20.0, 0.1, 8.4), Vector3(0, -0.05, -3.2), lat)
	S.pinta(p, Vector3(11.0, 0.1, 1.4), Vector3(0, -0.05, 1.7), _varj("nayttamo_lattia", {"akseli": 1, "leveys": 0.117, "maali": Color(0.2, 0.15, 0.12),
		"alue": Vector2(4.6, 1.3), "alue_kesk": Vector2(0, 1.2)}))
	for sx: float in [-1.0, 1.0]:
		S.pinta(p, Vector3(4.5, 1.2, 1.6), Vector3(sx * 7.75, -0.6, 1.8), lat)
	# Esinäyttämön pyöristetty reunalista ja peilipaneelinen etuseinä (näkyy katsomoon).
	S.osa(p, B.cyl(0.035, 0.035, 11.0, 14), Vector3(0, -0.035, 2.42), K.puu(Color(0.36, 0.22, 0.13), 1, 0.4), Vector3(0, 0, 90))
	S.laatikko(p, Vector3(11.0, 1.1, 0.1), Vector3(0, -0.6, 2.4), B.mat(Color(0.27, 0.1, 0.08)))
	var e := S.Era.new()
	for i in 10:
		var x := -4.95 + i * 1.1
		e.laatikko(Vector3(0.94, 0.78, 0.012), Vector3(x, -0.6, 2.456), KULTA.darkened(0.25))
		e.laatikko(Vector3(0.9, 0.74, 0.02), Vector3(x, -0.6, 2.457), Color(0.33, 0.13, 0.1))
		e.laatikko(Vector3(0.72, 0.56, 0.02), Vector3(x, -0.6, 2.463), Color(0.29, 0.11, 0.085))
	e.laatikko(Vector3(11.02, 0.12, 0.03), Vector3(0, -1.09, 2.46), Color(0.14, 0.08, 0.06))
	# Näyttämömiehen teippimerkit lattiassa: keskiviiva ja kalusteiden kulmat.
	for q: Array in [[Vector3(0, 0, 0.1), Color(0.9, 0.9, 0.86)], [Vector3(-0.95, 0, -2.5), Color(0.9, 0.78, 0.2)], [Vector3(0.95, 0, -2.5), Color(0.9, 0.78, 0.2)],
			[Vector3(-2.55, 0, -3.3), Color(0.9, 0.78, 0.2)], [Vector3(-0.7, 0, -2.3), Color(0.35, 0.75, 0.45)], [Vector3(0.3, 0, -2.3), Color(0.35, 0.75, 0.45)]]:
		var o: Vector3 = q[0]
		e.laatikko(Vector3(0.13, 0.004, 0.025), o + Vector3(0, 0.002, 0), q[1])
		e.laatikko(Vector3(0.025, 0.004, 0.13), o + Vector3(0, 0.0025, 0), q[1])
	# Luukku näyttämön alle: kehys, saranat ja upotettu rengas.
	var lu := Vector3(3.1, 0, -1.2)
	for sx: float in [-1.0, 1.0]:
		e.laatikko(Vector3(0.02, 0.004, 0.84), lu + Vector3(sx * 0.42, 0.001, 0), Color(0.05, 0.04, 0.035))
		e.laatikko(Vector3(0.84, 0.004, 0.02), lu + Vector3(0, 0.001, sx * 0.42), Color(0.05, 0.04, 0.035))
		e.laatikko(Vector3(0.16, 0.005, 0.05), lu + Vector3(sx * 0.22, 0.0015, -0.4), Color(0.3, 0.29, 0.28))
	e.lierio(0.045, 0.045, 0.004, lu + Vector3(0, 0.001, 0.3), Color(0.32, 0.31, 0.3), Vector3.ZERO, 16)
	e.lierio(0.03, 0.03, 0.006, lu + Vector3(0, 0.001, 0.3), Color(0.06, 0.05, 0.05), Vector3.ZERO, 16)
	e.valmis(p, "Lattian merkit").cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


static func _seinat(p: Node3D) -> void:
	var lauta := seinamat()
	S.pinta(p, Vector3(20.0, 9.0, 0.3), Vector3(0, 4.5, -7.5), lauta)
	for sx: float in [-1.0, 1.0]:
		S.pinta(p, Vector3(0.3, 9.0, 8.4), Vector3(sx * 10.0, 4.5, -3.2), lauta)
	# Runkotolpat ja vaakapuut (puutalon seinä sisäpuolelta), jalkalista, lavastevarasto-ovi.
	var e := S.Era.new()
	var c := SEINA.darkened(0.25)
	for i in 8:
		e.laatikko(Vector3(0.14, 9.0, 0.08), Vector3(-9.1 + i * 2.6, 4.5, -7.31), c)
	for y: float in [2.95, 5.6]:
		e.laatikko(Vector3(19.7, 0.16, 0.06), Vector3(0, y, -7.32), c)
	e.laatikko(Vector3(19.7, 0.16, 0.04), Vector3(0, 0.08, -7.33), c)
	for sx: float in [-1.0, 1.0]:
		for z: float in [-6.2, -3.6, 0.7]:
			e.laatikko(Vector3(0.08, 9.0, 0.14), Vector3(sx * 9.81, 4.5, z), c)
		for y: float in [2.95, 5.6]:
			e.laatikko(Vector3(0.06, 0.16, 8.2), Vector3(sx * 9.82, y, -3.2), c)
		e.laatikko(Vector3(0.04, 0.16, 8.3), Vector3(sx * 9.83, 0.08, -3.2), c)
	var o := Vector3(1.9, 0, -7.3)  # iso lavasteovi: lautaovi, vinotuet, saranat ja salpa
	for sx: float in [-1.0, 1.0]:
		for i in 7:
			e.laatikko(Vector3(0.165, 2.66, 0.04), o + Vector3(sx * (0.09 + i * 0.172), 1.35, 0.0), Color(0.36, 0.25, 0.17).darkened(0.08 * (i % 3)))
		for y: float in [0.35, 2.35]:
			e.laatikko(Vector3(1.18, 0.13, 0.03), o + Vector3(sx * 0.61, y, 0.035), Color(0.31, 0.21, 0.14))
			e.laatikko(Vector3(0.6, 0.045, 0.012), o + Vector3(sx * 0.9, y, 0.056), RAUTA)
		e.laatikko(Vector3(0.13, 2.2, 0.026), o + Vector3(sx * 0.61, 1.35, 0.034), Color(0.31, 0.21, 0.14), Vector3(0, 0, sx * -27.0))
		e.laatikko(Vector3(0.12, 2.85, 0.1), o + Vector3(sx * 1.32, 1.42, 0.0), c)
	e.laatikko(Vector3(2.76, 0.14, 0.1), o + Vector3(0, 2.77, 0.0), c)
	e.laatikko(Vector3(0.7, 0.06, 0.05), o + Vector3(0, 1.2, 0.06), RAUTA)
	e.valmis(p, "Seinien runko")
	for x: float in [-2.0, 5.2]:
		S.aseta(p, K.seinalamppu(2), Vector3(x, 2.35, -7.34))


## Näyttämöaukko: profiloitu palkki, kappa ja kultaiset naamiot. Sivuseinät on leikattu matalaksi tyngäksi, jotta kulissit näkyvät
## parvelle (peli on leikkauskuva).
static func _aukko(p: Node3D) -> void:
	S.pinta(p, Vector3(20.0, 6.0, 0.3), Vector3(0, 8.0, 1.0), seinamat(Color(0.115, 0.08, 0.075), 0.16))
	S.laatikko(p, Vector3(11.4, 0.18, 0.6), Vector3(0, 5.05, 1.0), K.emali(NORSU))
	var e := S.Era.new()
	for q: Array in [[4.975, 0.03, 0.02], [5.115, 0.036, 0.034], [5.15, 0.024, 0.05]]:
		e.laatikko(Vector3(11.44, q[1], 0.6 + q[2]), Vector3(0, q[0], 1.0), KULTA)
	for i in 76:
		e.laatikko(Vector3(0.075, 0.055, 0.022), Vector3(-5.62 + i * 0.15, 5.045, 1.308), NORSU.lightened(0.15))
	for sx: float in [-1.0, 1.0]:
		# Leikattu seinän tynkä ja pilasterin jalusta.
		e.laatikko(Vector3(4.05, 0.17, 0.28), Vector3(sx * 7.82, 0.085, 1.0), Color(0.33, 0.24, 0.2))
		e.laatikko(Vector3(4.05, 0.02, 0.28), Vector3(sx * 7.82, 0.18, 1.0), Color(0.2, 0.15, 0.12))
		e.laatikko(Vector3(0.38, 0.12, 0.5), Vector3(sx * 5.72, 0.06, 1.0), NORSU.darkened(0.55))
		e.laatikko(Vector3(0.32, 0.12, 0.42), Vector3(sx * 5.72, 0.17, 1.0), NORSU.darkened(0.48))
		e.laatikko(Vector3(0.34, 0.02, 0.44), Vector3(sx * 5.72, 0.125, 1.0), KULTA.darkened(0.35))
		e.laatikko(Vector3(0.32, 0.012, 0.42), Vector3(sx * 5.72, 0.235, 1.0), Color(0.2, 0.15, 0.12))
	e.valmis(p, "Aukon listat")
	var ka := Elokuvasali.kappa(11.1, 0.18, 9, PUNA.lightened(0.05), KULTA)
	ka.position = Vector3(0, 4.965, 1.12)
	for m: GeometryInstance3D in ka.find_children("*", "GeometryInstance3D", true, false):
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF  # ohut kangas: keskispotin valo näyttämölle ei muutu
	p.add_child(ka)
	# Naamiot: komedia ja tragedia.
	var kul := Kartanosali.kulta()
	var tumma := B.mat(Color(0.16, 0.09, 0.04))
	for s: float in [-1.0, 1.0]:
		var n := Node3D.new()
		n.position = Vector3(s * 0.15, 5.05, 1.33)
		n.rotation_degrees = Vector3(0, 0, s * -9.0)
		p.add_child(n)
		S.osa(n, B.sphere(0.13, 20), Vector3.ZERO, kul).scale = Vector3(0.86, 1.05, 0.34)
		for sx: float in [-1.0, 1.0]:
			S.osa(n, B.sphere(0.024, 10), Vector3(sx * 0.042, 0.03, 0.038), tumma).scale = Vector3(1.0, 0.6, 0.4)
		var su := Muoto.new()
		su.putki([Vector3(-0.055, -0.045, 0.036), Vector3(-0.03, -0.045 - s * 0.022, 0.041), Vector3(0.03, -0.045 - s * 0.022, 0.041), Vector3(0.055, -0.045, 0.036)], 0.009, tumma, 6, 4)
		su.solmu(n, "Suu")


## Ramppivalot (peltikouru ja lamput näyttämölle päin) ja kuiskaajan koppi niiden välissä.
static func _ramppi(p: Node3D) -> void:
	var e := S.Era.new()
	var pelti := Color(0.12, 0.13, 0.13)
	var valko := K.hehku(Color(1.0, 0.85, 0.6), 1.7)
	var kulta := K.hehku(Color(1.0, 0.62, 0.25), 1.4)
	for x: float in [-3.75, -1.25, 1.25, 3.75]:
		e.laatikko(Vector3(1.6, 0.014, 0.18), Vector3(x, 0.007, 2.2), pelti)
		e.laatikko(Vector3(1.6, 0.1, 0.01), Vector3(x, 0.055, 2.285), pelti)
		e.laatikko(Vector3(1.6, 0.075, 0.01), Vector3(x, 0.128, 2.262), pelti.lightened(0.05), Vector3(-38, 0, 0))
		e.laatikko(Vector3(1.6, 0.012, 0.016), Vector3(x, 0.158, 2.239), KULTA.darkened(0.2))
		e.laatikko(Vector3(1.56, 0.09, 0.006), Vector3(x, 0.055, 2.277), Color(0.72, 0.7, 0.62))  # valkaistu heijastin
		for sx: float in [-1.0, 1.0]:
			e.laatikko(Vector3(0.012, 0.13, 0.16), Vector3(x + sx * 0.794, 0.065, 2.21), pelti)
		for i in 8:
			var a := Vector3(x - 0.7 + i * 0.2, 0.06, 2.215)
			e.lierio(0.016, 0.018, 0.035, a + Vector3(0, -0.03, 0), Color(0.5, 0.4, 0.2), Vector3.ZERO, 8)
			S.osa(p, B.sphere(0.027, 10), a + Vector3(0, 0.008, 0), kulta if i % 3 == 1 else valko).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	e.valmis(p, "Ramppi")
	var m := Muoto.new()
	var vih := K.emali(Color(0.13, 0.2, 0.17))
	_kilpi(m, _kaari(Vector2(0, 0.02), 0.37, 0, 180, 18) + _kaari(Vector2(0, 0.02), 0.34, 180, 0, 18), 1.98, 2.3, vih)
	_kilpi(m, _kaari(Vector2(0, 0.0), 0.37, 0, 180, 18), 2.3, 2.33, vih)
	_kilpi(m, _kaari(Vector2(0, 0.02), 0.385, 0, 180, 18) + _kaari(Vector2(0, 0.02), 0.36, 180, 0, 18), 1.965, 1.99, Kartanosali.kulta())
	m.solmu(p, "Kuiskaajan koppi")
	S.laatikko(p, Vector3(0.66, 0.006, 0.3), Vector3(0, 0.004, 2.14), B.mat(Color(0.01, 0.01, 0.01)))
	S.laatikko(p, Vector3(0.24, 0.012, 0.17), Vector3(0, 0.03, 2.1), B.mat(Color(0.92, 0.9, 0.82)), Vector3(24, 0, 0))  # kuiskaajan vihko


# --- Tupalavaste ----------------------------------------------------------------------------------------------------

## Köysi 1: maalattu hirsiseinä viidestä kangaslohkosta, kehikot takana, ikkuna, ovi, ryijy ja taulu. Etuosat enintään 0,26 m seinästä
## (kuu laskeutuu 0,35 m sen eteen).
static func tupa(n: Node3D) -> void:
	S.pinta(n, Vector3(11.2, 5.0, 0.05), Vector3(0, 2.5, DROP_Z), _varj("tupakulissi", {"aihe": 0}))
	_tanko(n, 5.07, DROP_Z, 5.7)
	# Kehikko takana: pystypuut, välipuut, vinotuet ja vanerikulmat joka lohkossa; lohkot sidottu nyörillä toisiinsa.
	var e := S.Era.new()
	var vaneri := Color(0.79, 0.65, 0.45)
	var zk := DROP_Z - 0.048
	for k in 5:
		var x0 := -5.6 + k * 2.24
		var sa := MANTY.darkened(0.06 * ((k * 3) % 4))
		for x: float in [x0 + 0.028, x0 + 2.212]:
			e.laatikko(Vector3(0.05, 4.98, 0.045), Vector3(x, 2.5, zk), sa)
		for y: float in [0.03, 1.27, 2.5, 3.74, 4.97]:
			e.laatikko(Vector3(2.13, 0.05, 0.043), Vector3(x0 + 1.12, y, zk), sa.lightened(0.05))
		for s: float in [-1.0, 1.0]:
			for yy: float in [0.03, 4.97]:
				var ys := 1.0 if yy < 1.0 else -1.0
				e.laatikko(Vector3(0.24, 0.24, 0.007), Vector3(x0 + 1.12 + s * 0.97, yy + ys * 0.095, zk - 0.027), vaneri)
			e.laatikko(Vector3(0.05, 1.05, 0.04), Vector3(x0 + 1.12 + s * 0.72, 4.56, zk), sa, Vector3(0, 0, s * 45.0))
		for y: float in [1.27, 2.5, 3.74]:
			for s: float in [-1.0, 1.0]:
				e.laatikko(Vector3(0.2, 0.13, 0.007), Vector3(x0 + 1.12 + s * 1.0, y, zk - 0.027), vaneri)
	e.valmis(n, "Kehikko")
	var ny := Muoto.new()
	var koysi := _varj("koysi", {"tapa": 1, "nousu": 0.05, "vari": KOYSI.lightened(0.1)})
	for k in 4:
		var pts := []
		for i in 10:
			pts.append(Vector3(-3.36 + k * 2.24 + (0.05 if i % 2 == 0 else -0.05), 0.55 + i * 0.44, zk - 0.03))
		ny.putki(pts, 0.006, koysi, 5, 1)
	ny.solmu(n, "Sidenyörit")
	_tupa_ikkuna(n, Vector3(2.4, 2.4, DROP_Z + 0.025))
	_tupa_ovi(n, Vector3(4.55, 0, DROP_Z + 0.025))
	# Ryijy puisesta tangosta, hapsut alla.
	var r := Vector3(-1.4, 2.6, DROP_Z + 0.045)
	S.laatikko(n, Vector3(1.3, 1.7, 0.022), r, _varj("tupakulissi", {"aihe": 2, "koko": Vector2(1.3, 1.7)}))
	S.osa(n, B.cyl(0.02, 0.02, 1.46, 10), r + Vector3(0, 0.87, 0.012), K.puu(Color(0.34, 0.2, 0.11), 1), Vector3(0, 0, 90))
	var h := S.Era.new()
	for i in 27:
		h.laatikko(Vector3(0.022, 0.1 + 0.02 * (i % 3), 0.01), r + Vector3(-0.625 + i * 0.048, -0.9, 0), Color(0.78, 0.68, 0.48).darkened(0.1 * (i % 2)))
	for sx: float in [-1.0, 1.0]:
		h.pallo(0.034, r + Vector3(sx * 0.74, 0.87, 0.012), Color(0.34, 0.2, 0.11))
	# Järvimaisema kullatuissa kehyksissä (maalattu suoraan levylle kuten muukin).
	var t := Vector3(3.68, 2.62, DROP_Z + 0.03)
	var kuva := _varj("metsafondi", {"kerros": 2, "ofs": Vector3(0.1, 0.05, 0)})
	var q := QuadMesh.new()
	q.size = Vector2(0.44, 0.34)
	S.osa(n, q, t + Vector3(0, 0, 0.016), kuva)
	for sx: float in [-1.0, 1.0]:
		h.laatikko(Vector3(0.05, 0.44, 0.035), t + Vector3(sx * 0.24, 0, 0.012), KULTA.darkened(0.1))
		h.laatikko(Vector3(0.53, 0.05, 0.035), t + Vector3(0, sx * 0.19, 0.012), KULTA)
	h.valmis(n, "Ryijyn hapsut ja kehys")


static func _tupa_ikkuna(n: Node3D, o: Vector3) -> void:
	var valko := Color(0.9, 0.88, 0.8)
	var q := QuadMesh.new()
	q.size = Vector2(1.44, 1.24)
	S.osa(n, q, o + Vector3(0, 0, 0.012), _varj("metsafondi", {"kerros": 2}))
	var e := S.Era.new()
	for sx: float in [-1.0, 1.0]:
		e.laatikko(Vector3(0.13, 1.5, 0.05), o + Vector3(sx * 0.775, 0, 0.03), valko)
		e.laatikko(Vector3(0.05, 1.24, 0.035), o + Vector3(sx * 0.7, 0, 0.028), valko.darkened(0.1))
		e.laatikko(Vector3(0.032, 1.24, 0.03), o + Vector3(sx * 0.235, 0, 0.026), valko)
	e.laatikko(Vector3(1.72, 0.14, 0.06), o + Vector3(0, 0.69, 0.034), valko)
	e.laatikko(Vector3(1.82, 0.05, 0.085), o + Vector3(0, 0.785, 0.044), valko.darkened(0.06))
	e.laatikko(Vector3(1.8, 0.05, 0.19), o + Vector3(0, -0.69, 0.095), valko.darkened(0.03))  # ikkunalauta
	e.laatikko(Vector3(1.68, 0.12, 0.04), o + Vector3(0, -0.78, 0.024), valko.darkened(0.08))
	for y: float in [-0.6, 0.0, 0.6]:
		e.laatikko(Vector3(1.4, 0.034, 0.03), o + Vector3(0, y, 0.026), valko)
	# Pelargoniruukku ja kahvipannu ikkunalaudalla.
	for x: float in [-0.42, 0.36]:
		var a := o + Vector3(x, -0.665, 0.12)
		e.lierio(0.055, 0.04, 0.09, a + Vector3(0, 0.045, 0), Color(0.68, 0.34, 0.2), Vector3.ZERO, 14)
		e.lierio(0.06, 0.06, 0.02, a + Vector3(0, 0.09, 0), Color(0.72, 0.38, 0.23), Vector3.ZERO, 14)
		for i in 9:
			var an := i * 2.4 + x
			var kor := 0.13 + 0.017 * i
			e.pallo(0.036, a + Vector3(cos(an) * 0.055, kor, sin(an) * 0.03), Color(0.2, 0.4, 0.16).lightened(0.05 * (i % 3)), Vector3(1.0, 0.45, 0.9))
		for i in 4:
			e.pallo(0.024, a + Vector3(-0.045 + i * 0.03, 0.27 + 0.02 * (i % 2), 0.01), Color(0.82, 0.16, 0.16), Vector3(1, 0.85, 1))
	e.valmis(n, "Ikkuna")
	var kangas := _varj("nayttamo_verho", {"vari": Color(0.86, 0.83, 0.74), "samett": 0.05, "korkeus": 1.5, "poly": 0.0, "pohja": 0.78})
	for sx: float in [-1.0, 1.0]:
		var v := verho(0.34, 1.36, 5, 0.016, kangas, 21 + int(sx))
		v.position = o + Vector3(sx * 0.66, -0.64, 0.085)
		n.add_child(v)
	var y := verho(1.62, 0.26, 17, 0.016, _varj("nayttamo_verho", {"vari": Color(0.62, 0.13, 0.11), "samett": 0.05, "korkeus": 0.26, "poly": 0.0, "pohja": 0.62}), 5)
	y.position = o + Vector3(0, 0.49, 0.115)
	n.add_child(y)
	S.osa(n, B.cyl(0.012, 0.012, 1.78, 8), o + Vector3(0, 0.75, 0.115), K.puu(Color(0.34, 0.2, 0.11), 1), Vector3(0, 0, 90))


static func _tupa_ovi(n: Node3D, o: Vector3) -> void:
	var c := Color(0.36, 0.42, 0.38)
	var e := S.Era.new()
	for i in 5:
		e.laatikko(Vector3(0.174, 1.94, 0.03), o + Vector3(-0.352 + i * 0.176, 0.99, 0.02), c.darkened(0.05 * (i * 2 % 3)))
	for y: float in [0.4, 1.6]:
		e.laatikko(Vector3(0.84, 0.13, 0.026), o + Vector3(0, y, 0.045), c.lightened(0.06))
		e.laatikko(Vector3(0.52, 0.04, 0.012), o + Vector3(-0.16, y, 0.064), RAUTA)  # sarana
		e.lierio(0.022, 0.022, 0.1, o + Vector3(-0.43, y, 0.064), RAUTA)
	e.laatikko(Vector3(0.12, 1.33, 0.022), o + Vector3(0, 1.0, 0.043), c.lightened(0.03), Vector3(0, 0, -30))
	for sx: float in [-1.0, 1.0]:
		e.laatikko(Vector3(0.13, 2.1, 0.06), o + Vector3(sx * 0.505, 1.05, 0.03), Color(0.42, 0.27, 0.16))
	e.laatikko(Vector3(1.26, 0.15, 0.07), o + Vector3(0, 2.08, 0.035), Color(0.44, 0.29, 0.17))
	e.laatikko(Vector3(1.0, 0.05, 0.12), o + Vector3(0, 0.025, 0.06), Color(0.4, 0.26, 0.15))  # kynnys
	e.laatikko(Vector3(0.03, 0.2, 0.012), o + Vector3(0.36, 1.05, 0.045), RAUTA)
	e.lierio(0.01, 0.01, 0.13, o + Vector3(0.36, 1.05, 0.085), RAUTA)
	e.laatikko(Vector3(0.22, 0.03, 0.02), o + Vector3(0.36, 1.18, 0.055), RAUTA, Vector3(0, 0, 6))
	e.valmis(n, "Ovi")


## Tuvan irtokalusteet (lavamiehet kantavat ne pois vaihdossa): uuni vanerista ja kankaasta, pirtinpöytä, tuolit, penkki, keinutuoli,
## rukki, kaappikello, halkokori ja räsymatto.
static func tupakalusteet(n: Node3D) -> void:
	S.aseta(n, _uuni(), Vector3(-3.5, 0, -3.95))
	_pirtinpoyta(n, Vector3(0, 0, -3.0))
	for sx: float in [-1.0, 1.0]:
		S.aseta(n, K.tuoli(Color(0.5, 0.32, 0.18), false), Vector3(sx * 1.2, 0, -3.1), Vector3(sx * -0.4, 0, 1.0))
	var pc := Color(0.52, 0.35, 0.21)
	var pe := Vector3(2.4, 0, -4.24)
	S.puu(n, Vector3(1.44, 0.045, 0.32), pe + Vector3(0, 0.4475, 0), pc)
	for sx: float in [-1.0, 1.0]:
		S.puu(n, Vector3(0.045, 0.425, 0.28), pe + Vector3(sx * 0.58, 0.2125, 0), pc.darkened(0.15))
	S.puu(n, Vector3(1.14, 0.07, 0.03), pe + Vector3(0, 0.3, 0), pc.darkened(0.15))
	S.aseta(n, _keinutuoli(), Vector3(-1.78, 0, -4.0), Vector3(0.35, 0, 1.0))
	S.aseta(n, _rukki(), Vector3(3.58, 0, -3.98), Vector3(-0.15, 0, 1.0))
	S.aseta(n, Kartanosali.kaappikello(8.0 * 60.0 + 20.0), Vector3(0.45, 0, -4.42))
	S.aseta(n, K.rasymatto(Vector2(3.4, 0.72)), Vector3(-0.2, 0, -2.05))
	# Halkokori uunin vieressä
	var e := S.Era.new()
	var ko := Vector3(-2.37, 0, -3.72)
	for i in 6:
		for s: float in [-1.0, 1.0]:
			e.laatikko(Vector3(0.36, 0.028, 0.012), ko + Vector3(0, 0.03 + i * 0.036, s * 0.14), Color(0.6, 0.44, 0.26).darkened(0.12 * (i % 2)))
			e.laatikko(Vector3(0.012, 0.028, 0.28), ko + Vector3(s * 0.18, 0.03 + i * 0.036, 0), Color(0.6, 0.44, 0.26).darkened(0.12 * ((i + 1) % 2)))
	e.laatikko(Vector3(0.34, 0.012, 0.27), ko + Vector3(0, 0.02, 0), Color(0.4, 0.28, 0.17))
	for i in 7:
		var a := ko + Vector3(-0.11 + (i % 4) * 0.073 + (0.036 if i > 3 else 0.0), 0.2 + (0.07 if i > 3 else 0.0), 0)
		e.lierio(0.038, 0.038, 0.27, a, Color(0.86, 0.83, 0.76) if i % 2 == 0 else Color(0.42, 0.3, 0.2), Vector3(90, 0, i * 7.0), 7)
		e.lierio(0.031, 0.031, 0.276, a, Color(0.8, 0.62, 0.4), Vector3(90, 0, i * 7.0), 7)
	e.valmis(n, "Halkokori")


## Tuvan uuni lavasteena: kalkituksi maalatut levyt puukehikossa, takaa auki, pyörät alla. Etu +Z, 1,7 × 0,95 m.
static func _uuni() -> Node3D:
	var n := Node3D.new()
	n.name = "Uuni"
	var ka := _varj("tupakulissi", {"aihe": 1})
	S.pinta(n, Vector3(1.7, 0.78, 0.03), Vector3(0, 0.46, 0.46), ka)
	for sx: float in [-1.0, 1.0]:
		S.pinta(n, Vector3(0.43, 1.08, 0.03), Vector3(sx * 0.635, 1.39, 0.46), ka)
		S.pinta(n, Vector3(0.03, 1.86, 0.9), Vector3(sx * 0.835, 1.0, 0.0), ka)
	S.pinta(n, Vector3(1.7, 0.03, 0.92), Vector3(0, 1.945, 0.0), ka)
	var m := Muoto.new()
	_kilpi(m, [Vector2(-0.42, 1.93)] + _kaari(Vector2(0, 1.2), 0.42, 180, 0, 16) + [Vector2(0.42, 1.93)], 0.445, 0.475, ka)
	var tiili := B.mat(Color(0.5, 0.28, 0.2))
	for i in 13:  # maalatut holvikivet
		var a0 := 180.0 - i * 180.0 / 13.0 - 1.2
		var a1 := 180.0 - (i + 1) * 180.0 / 13.0 + 1.2
		_kilpi(m, _kaari(Vector2(0, 1.2), 0.54, a0, a1, 2) + _kaari(Vector2(0, 1.2), 0.42, a1, a0, 2), 0.47, 0.484, tiili)
	# Kupu ja savupiippu
	var renkaat := []
	for q: Array in [[1.96, 0.75, 0.44], [2.1, 0.75, 0.44], [2.95, 0.43, 0.27], [4.95, 0.4, 0.25]]:
		var zc := -0.43 + float(q[2])
		renkaat.append(PackedVector3Array([Vector3(-q[1], q[0], zc - q[2]), Vector3(q[1], q[0], zc - q[2]), Vector3(q[1], q[0], zc + q[2]), Vector3(-q[1], q[0], zc + q[2])]))
	m.loft(renkaat, ka, true, 5.0)
	m.solmu(n, "Kupu")
	S.puu(n, Vector3(1.84, 0.055, 0.24), Vector3(0, 1.99, 0.4), Color(0.4, 0.26, 0.15))
	S.pinta(n, Vector3(1.02, 0.06, 0.34), Vector3(0, 0.865, 0.36), ka)  # arinan reuna
	var e := S.Era.new()
	e.laatikko(Vector3(0.94, 0.86, 0.02), Vector3(0, 1.25, 0.02), Color(0.045, 0.035, 0.03))
	for sx: float in [-1.0, 1.0]:
		e.laatikko(Vector3(0.02, 0.86, 0.44), Vector3(sx * 0.46, 1.25, 0.23), Color(0.07, 0.05, 0.045))
		for z: float in [-0.43, 0.41]:  # kehikko ja pyörät
			e.laatikko(Vector3(0.045, 1.86, 0.045), Vector3(sx * 0.795, 1.0, z), MANTY)
			e.lierio(0.04, 0.04, 0.03, Vector3(sx * 0.7, 0.04, z), RAUTA, Vector3(0, 0, 90))
	e.laatikko(Vector3(0.92, 0.02, 0.44), Vector3(0, 0.88, 0.22), Color(0.1, 0.08, 0.07))
	for y: float in [0.1, 1.0, 1.9]:
		e.laatikko(Vector3(1.54, 0.045, 0.04), Vector3(0, y, -0.43), MANTY.darkened(0.08))
	e.laatikko(Vector3(0.045, 1.75, 0.03), Vector3(0, 0.55, -0.42), MANTY.darkened(0.1), Vector3(0, 0, 58))
	# Tulisija: halot, pata kolmijalalla ja hiilihanko.
	for i in 4:
		e.lierio(0.032, 0.034, 0.42, Vector3(-0.03 + i * 0.02, 0.92 + (0.045 if i % 2 == 1 else 0.0), 0.2 + i * 0.045), Color(0.2, 0.13, 0.09), Vector3(90, 62 + i * 21, 0), 8)
	e.lierio(0.014, 0.014, 1.15, Vector3(0.71, 0.6, 0.52), RAUTA, Vector3(6, 0, 4), 6)
	e.laatikko(Vector3(0.12, 0.09, 0.012), Vector3(0.75, 0.06, 0.58), RAUTA)
	# Hyllyllä kahvimylly, mukeja ja puulautanen.
	e.laatikko(Vector3(0.14, 0.13, 0.13), Vector3(-0.62, 2.085, 0.4), Color(0.42, 0.24, 0.13))
	e.lierio(0.05, 0.06, 0.05, Vector3(-0.62, 2.17, 0.4), Color(0.72, 0.55, 0.28))
	e.lierio(0.006, 0.006, 0.14, Vector3(-0.57, 2.21, 0.4), RAUTA, Vector3(0, 0, 80))
	for i in 3:
		e.lierio(0.042, 0.036, 0.08, Vector3(0.36 + i * 0.13, 2.06, 0.42), [Color(0.24, 0.4, 0.62), Color(0.86, 0.83, 0.74), Color(0.7, 0.16, 0.13)][i], Vector3.ZERO, 14)
	e.lierio(0.13, 0.13, 0.02, Vector3(-0.1, 2.14, 0.36), Color(0.62, 0.43, 0.25), Vector3(74, 0, 0), 20)
	e.valmis(n, "Uunin osat")
	var hehku := K.hehku(Color(1.0, 0.42, 0.1), 1.6)
	var liekki := K.hehku(Color(1.0, 0.68, 0.2), 1.8)
	for i in 5:
		S.osa(n, B.sphere(0.05, 8), Vector3(-0.15 + i * 0.075, 0.91, 0.25 + 0.03 * (i % 2)), hehku).scale = Vector3(1.0, 0.45, 0.8)
	for i in 5:  # silkkiliekit
		S.osa(n, B.cyl(0.0, 0.034, 0.17 + 0.05 * ((i * 2) % 3), 5), Vector3(-0.13 + i * 0.062, 1.02, 0.24), liekki, Vector3(0, i * 30, -9 + i * 5)).scale = Vector3(1, 1, 0.35)
	return n


static func _pirtinpoyta(n: Node3D, o: Vector3) -> void:
	var c := Color(0.52, 0.34, 0.19)
	for i in 3:
		S.puu(n, Vector3(1.68, 0.045, 0.255), o + Vector3(0, 0.7775, -0.26 + i * 0.26), c.darkened(0.05 * (i % 2)))
	for sx: float in [-1.0, 1.0]:
		S.puu(n, Vector3(0.05, 0.03, 0.76), o + Vector3(sx * 0.72, 0.742, 0), c.darkened(0.2))
		S.puu(n, Vector3(0.09, 0.07, 0.68), o + Vector3(sx * 0.6, 0.035, 0), c.darkened(0.15))
		S.puu(n, Vector3(0.075, 0.07, 0.58), o + Vector3(sx * 0.6, 0.692, 0), c.darkened(0.15))
		for sz: float in [-1.0, 1.0]:
			S.puu(n, Vector3(0.05, 0.63, 0.06), o + Vector3(sx * 0.6, 0.363, sz * 0.13), c.darkened(0.1), Vector3(sz * 8.0, 0, 0))
	S.puu(n, Vector3(1.32, 0.09, 0.035), o + Vector3(0, 0.3, 0), c.darkened(0.12))
	# Pellavaliina punaisin raidoin, leipä, kupit, sokerikko ja kynttilä.
	S.laatikko(n, Vector3(1.02, 0.006, 0.44), o + Vector3(0, 0.803, 0), K.kangas(Color(0.9, 0.87, 0.78), 5))
	var e := S.Era.new()
	for sx: float in [-1.0, 1.0]:
		for i in 3:
			e.laatikko(Vector3(0.018, 0.006, 0.44), o + Vector3(sx * (0.4 + i * 0.035), 0.805, 0), Color(0.68, 0.14, 0.12))
		for i in 12:
			e.laatikko(Vector3(0.05, 0.004, 0.012), o + Vector3(sx * 0.53, 0.803, -0.2 + i * 0.036), Color(0.9, 0.87, 0.78))
	Ravintola.kahvikuppi(e, o + Vector3(-0.3, 0.807, 0.13), 20.0, Color(0.9, 0.9, 0.88))
	Ravintola.kahvikuppi(e, o + Vector3(0.36, 0.807, 0.1), 160.0, Color(0.9, 0.9, 0.88))
	e.valmis(n, "Liinan raidat")
	var m := Muoto.new()
	var puu := B.mat(Color(0.58, 0.39, 0.22))
	m.sorvi(o + Vector3(0.0, 0.807, -0.05), Vector3.UP, [Vector2(0, 0), Vector2(0.08, 0), Vector2(0.15, 0.055), Vector2(0.142, 0.06), Vector2(0.075, 0.015), Vector2(0, 0.012)], puu, 24)
	var leipa := B.mat(Color(0.34, 0.19, 0.1))
	for q: Vector3 in [Vector3(-0.03, 0.838, -0.06), Vector3(0.045, 0.862, -0.035)]:
		m.sorvi(o + q, Vector3(0.12, 1, 0.1), [Vector2(0, -0.012), Vector2(0.075, -0.012), Vector2(0.084, 0.006), Vector2(0.07, 0.024), Vector2(0, 0.032)], leipa, 20)
	m.solmu(n, "Leipävati")
	var kj := Kartanosali.kynttilanjalka()
	S.aseta(n, kj, o + Vector3(-0.62, 0.8, -0.12))
	S.osa(kj, B.cyl(0.011, 0.011, 0.15, 12), Vector3(0, 0.135, 0), B.mat(Color(0.92, 0.9, 0.8)))
	S.osa(kj, B.sphere(0.008, 8), Vector3(0, 0.224, 0), K.hehku(Color(1.0, 0.75, 0.35), 2.0)).scale = Vector3(1, 2.0, 1)


static func _keinutuoli() -> Node3D:
	var n := Node3D.new()
	n.name = "Keinutuoli"
	var c := Color(0.2, 0.12, 0.08)
	var m := Muoto.new()
	var mat := K.emali(c)
	for sx: float in [-1.0, 1.0]:
		var pts := []
		for i in 7:
			var z := -0.46 + i * 0.145
			pts.append(Vector3(sx * 0.24, 1.018 - sqrt(1.0 - z * z), z))
		m.putki(pts, 0.018, mat, 8, 3)
		m.tanko(Vector3(sx * 0.24, 0.045, 0.21), Vector3(sx * 0.22, 0.4, 0.17), 0.018, mat)
		m.tanko(Vector3(sx * 0.24, 0.04, -0.2), Vector3(sx * 0.2, 0.4, -0.16), 0.018, mat)
		m.tanko(Vector3(sx * 0.21, 0.42, -0.19), Vector3(sx * 0.23, 1.14, -0.36), 0.018, mat, 0.014)
		m.tanko(Vector3(sx * 0.225, 0.42, 0.17), Vector3(sx * 0.25, 0.64, 0.16), 0.014, mat)
		m.putki([Vector3(sx * 0.225, 0.66, -0.235), Vector3(sx * 0.255, 0.665, 0.0), Vector3(sx * 0.255, 0.655, 0.2)], 0.02, mat, 8, 4)
	for i in 6:
		var x := -0.14 + i * 0.056
		m.tanko(Vector3(x, 0.42, -0.19), Vector3(x * 1.12, 1.1, -0.35), 0.009, mat, -1.0, 6)
	m.solmu(n, "Runko")
	S.osa(n, S.pehmuste(Vector3(0.5, 0.04, 0.44), 0.018), Vector3(0, 0.415, -0.01), mat)
	S.laatikko(n, Vector3(0.52, 0.12, 0.024), Vector3(0, 1.13, -0.358), mat, Vector3(-13, 0, 0))
	S.laatikko(n, Vector3(0.34, 0.05, 0.005), Vector3(0, 1.133, -0.343), B.mat(KULTA.darkened(0.15)), Vector3(-13, 0, 0))  # maalattu koriste
	S.osa(n, S.pehmuste(Vector3(0.42, 0.035, 0.38), 0.015), Vector3(0, 0.452, 0.0), K.kangas(Color(0.55, 0.15, 0.13), 3, Color(0.2, 0.32, 0.45), Color(0.82, 0.76, 0.6), 0.05))
	return n


static func _rukki() -> Node3D:
	var n := Node3D.new()
	n.name = "Rukki"
	var c := Color(0.46, 0.28, 0.15)
	var mat := B.mat(c)
	var ke := TorusMesh.new()
	ke.inner_radius = 0.235
	ke.outer_radius = 0.275
	ke.rings = 36
	ke.ring_segments = 8
	S.osa(n, ke, Vector3(0.1, 0.62, 0), mat, Vector3(90, 0, 0))
	var m := Muoto.new()
	for i in 9:
		var a := i * TAU / 9.0
		m.tanko(Vector3(0.1, 0.62, 0), Vector3(0.1 + cos(a) * 0.245, 0.62 + sin(a) * 0.245, 0), 0.009, mat, 0.012, 6)
	m.tanko(Vector3(0.1, 0.62, -0.05), Vector3(0.1, 0.62, 0.05), 0.026, mat, -1.0, 12)
	for sz: float in [-1.0, 1.0]:
		m.tanko(Vector3(0.12, 0.3, sz * 0.055), Vector3(0.1, 0.65, sz * 0.045), 0.014, mat)
	for q: Array in [[Vector3(-0.24, 0.42, 0), Vector3(-0.34, 0.0, 0.0)], [Vector3(0.24, 0.31, 0.04), Vector3(0.32, 0.0, 0.17)], [Vector3(0.24, 0.31, -0.04), Vector3(0.32, 0.0, -0.17)]]:
		m.tanko(q[0], q[1], 0.017, mat, 0.013)
	# Rukinlapa ja pellavakuontalo, värttinä ja lanka pyörälle.
	m.tanko(Vector3(-0.27, 0.42, -0.05), Vector3(-0.3, 1.12, -0.06), 0.011, mat)
	m.tanko(Vector3(-0.2, 0.42, 0.0), Vector3(-0.2, 0.6, 0.0), 0.014, mat)
	m.tanko(Vector3(-0.27, 0.6, 0.0), Vector3(-0.1, 0.6, 0.0), 0.022, B.mat(Color(0.8, 0.74, 0.58)), 0.016)
	var lanka := B.mat(Color(0.86, 0.82, 0.7))
	m.tanko(Vector3(-0.17, 0.622, 0), Vector3(0.1, 0.885, 0), 0.003, lanka, -1.0, 4)
	m.tanko(Vector3(-0.17, 0.585, 0), Vector3(0.0, 0.375, 0), 0.003, lanka, -1.0, 4)
	m.solmu(n, "Runko")
	S.puu(n, Vector3(0.62, 0.045, 0.15), Vector3(0, 0.36, 0), c, Vector3(0, 0, -12))
	S.puu(n, Vector3(0.34, 0.018, 0.13), Vector3(0.06, 0.09, 0.02), c.darkened(0.1), Vector3(0, 0, 7))
	S.osa(n, B.sphere(0.085, 14), Vector3(-0.295, 0.97, -0.058), B.mat(Color(0.82, 0.76, 0.58))).scale = Vector3(0.9, 1.7, 0.9)
	return n


# --- Metsälavaste ja kuu --------------------------------------------------------------------------------------------

## Köysi 2: järvimaisema kankaalle maalattuna ja 28 cm sen edessä leikattu kulissi, jossa rungot, lehvistökaari ja varvikko.
static func metsa(n: Node3D) -> void:
	var takana := QuadMesh.new()
	takana.size = Vector2(11.2, 5.0)
	S.osa(n, takana, Vector3(0, 2.5, -5.2), _varj("metsafondi", {"kerros": 0, "ofs": Vector3(0, 2.5, 0)}))
	var edessa := S.osa(n, takana, Vector3(0, 2.5, -4.92), _varj("metsafondi", {"kerros": 1, "ofs": Vector3(0, 2.5, 0)}))
	edessa.name = "Leikattu kulissi"
	_tanko(n, 5.05, -5.2, 5.7)
	var e := S.Era.new()
	for x: float in [-5.25, -4.45, 4.6, 5.3]:  # leikatun kulissin tukipuut runkojen takana
		e.laatikko(Vector3(0.045, 4.9, 0.04), Vector3(x + 0.0, 2.47, -4.945), MANTY)
	e.laatikko(Vector3(11.1, 0.05, 0.04), Vector3(0, 4.96, -4.945), MANTY)
	e.laatikko(Vector3(11.0, 0.06, 0.05), Vector3(0, 0.03, -5.2), MANTY.darkened(0.2))  # alarima pingottaa kankaan
	e.valmis(n, "Tukipuut")


## Metsän irtokappaleet näyttämöllä: kanto, kaksi kuusta ja pensaat leikatusta vanerista. Näkyvissä vain, kun metsä on alhaalla.
static func kanto() -> Node3D:
	var n := Node3D.new()
	n.name = "Kanto"
	var o := Vector3(-0.2, 0, -2.6)
	var m := Muoto.new()
	var kuori := K.puu(Color(0.3, 0.22, 0.15), 1, 0.95)
	var renkaat := []
	for q: Array in [[0.0, 0.47], [0.05, 0.42], [0.16, 0.365], [0.3, 0.35], [0.425, 0.345]]:
		var r := PackedVector3Array()
		for k in 28:
			var a := k * TAU / 28.0
			var s: float = q[1] * (1.0 + 0.05 * sin(a * 5.0 + 0.6) + 0.03 * sin(a * 11.0 + q[0] * 9.0) + 0.1 * (1.0 - minf(q[0] / 0.16, 1.0)) * sin(a * 4.0))
			r.append(o + Vector3(cos(a) * s, q[0], sin(a) * s))
		renkaat.append(r)
	m.loft(renkaat, kuori, true, 50.0)
	for k in 5:
		var a := k * TAU / 5.0 + 0.4
		var d := Vector3(cos(a), 0, sin(a))
		m.putki([o + d * 0.3 + Vector3(0, 0.12, 0), o + d * 0.46 + Vector3(0, 0.055, 0), o + d * 0.6 + Vector3(0, 0.012, 0)], func(t: float) -> float: return lerpf(0.07, 0.022, t), kuori, 8, 3)
	m.solmu(n, "Tyvi")
	var e := S.Era.new()
	for i in 6:  # vuosirenkaat maalattuina
		e.lierio(0.325 - i * 0.05, 0.325 - i * 0.05, 0.01, o + Vector3(0.004 * i, 0.428 + i * 0.004, 0), Color(0.8, 0.64, 0.42) if i % 2 == 0 else Color(0.6, 0.42, 0.25), Vector3.ZERO, 26)
	for i in 14:
		var a := i * 2.4
		e.pallo(0.07, o + Vector3(cos(a) * (0.4 + 0.05 * (i % 3)), 0.03 + 0.025 * (i % 4), sin(a) * (0.4 + 0.05 * (i % 3))), Color(0.2, 0.32, 0.13).lightened(0.06 * (i % 3)), Vector3(1.2, 0.5, 1.2))
	for q: Array in [[Vector3(0.52, 0, 0.18), 1.0], [Vector3(0.62, 0, 0.06), 0.7], [Vector3(-0.5, 0, 0.3), 0.85]]:  # kärpässieniä
		var a := o + (q[0] as Vector3)
		var k: float = q[1]
		e.lierio(0.014 * k, 0.02 * k, 0.11 * k, a + Vector3(0, 0.055 * k, 0), Color(0.92, 0.9, 0.82), Vector3.ZERO, 8)
		e.pallo(0.055 * k, a + Vector3(0, 0.11 * k, 0), Color(0.78, 0.1, 0.07), Vector3(1, 0.6, 1))
		for i in 5:
			var an := i * 1.35
			e.pallo(0.009 * k, a + Vector3(cos(an) * 0.032 * k, 0.137 * k, sin(an) * 0.032 * k), Color(0.95, 0.94, 0.9))
	for sx: float in [-1.0, 1.0]:  # vanerikuusten ja pensaiden jalat
		e.laatikko(Vector3(0.05, 0.9, 0.03), Vector3(sx * 3.95, 0.45, -3.572), MANTY)
		e.laatikko(Vector3(0.6, 0.03, 0.05), Vector3(sx * 3.95, 0.015, -3.575), MANTY)
		e.laatikko(Vector3(0.03, 0.75, 0.04), Vector3(sx * 3.95, 0.33, -3.76), MANTY, Vector3(32, 0, 0))
		e.laatikko(Vector3(0.05, 0.03, 0.42), Vector3(sx * 3.95, 0.015, -3.77), MANTY)
		e.laatikko(Vector3(0.22, 0.09, 0.14), Vector3(sx * 3.95, 0.075, -3.88), RAUTA)  # paino
		e.laatikko(Vector3(0.7, 0.04, 0.05), Vector3(sx * 2.5, 0.02, -3.43), MANTY)
	e.valmis(n, "Sammal ja sienet")
	for sx: float in [-1.0, 1.0]:
		var q := QuadMesh.new()
		q.size = Vector2(1.4, 2.0)
		S.osa(n, q, Vector3(sx * 3.95, 1.0, -3.55), _varj("metsafondi", {"kerros": 3, "ofs": Vector3(0, 1.0, 0)}))
		var pe := QuadMesh.new()
		pe.size = Vector2(1.4, 1.0)
		S.osa(n, pe, Vector3(sx * 2.5, 0.5, -3.4), _varj("metsafondi", {"kerros": 4, "ofs": Vector3(0, 0.5, 0)}))
	return n


## Köysi 3: kuu on valolaatikko, jonka etulevyyn on maalattu kuun meret. o = kiekon keskikohta solmussa.
static func kuu(n: Node3D, o: Vector3) -> void:
	var d := S.osa(n, B.cyl(0.55, 0.55, 0.03, 40), o + Vector3(0, 0, 0.012), _varj("kuukulissi"), Vector3(90, 0, 0))
	d.name = "Kuu"
	d.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var musta := B.mat(Color(0.09, 0.09, 0.1))
	S.osa(n, B.cyl(0.572, 0.572, 0.07, 40), o + Vector3(0, 0, -0.04), musta, Vector3(90, 0, 0))
	for sx: float in [-1.0, 1.0]:
		K.putki(n, o + Vector3(sx * 0.3, 0.48, -0.04), o + Vector3(sx * 0.3, 6.0, -0.04), 0.005, B.mat(Color(0.3, 0.3, 0.32)), 5)
	K.putkiketju(n, [o + Vector3(0.0, 0.55, -0.05), o + Vector3(0.06, 1.2, -0.05), o + Vector3(0.0, 6.0, -0.05)], 0.004, musta, 5)  # lampun johto


# --- Köysirivi ------------------------------------------------------------------------------------------------------

## Köysirivi: naulapalkki kannakkeineen, köysitapit, joihin köydet on kahdeksikolla kiinnitetty, köysiparit ylös, vyyhdit seinän
## tapeissa, hiekkasäkit ja vastapainot. Palauttaa köysien värimerkit (solmut), joita peli liikuttaa vedossa.
static func koysirivi(p: Node3D, l: Node3D, xs: Array, rz: float, varit: Array) -> Array:
	var c := Color(0.45, 0.3, 0.18)
	S.pinta(p, Vector3(2.4, 7.0, 0.1), Vector3(8.06, 3.5, rz - 0.3), seinamat(Color(0.19, 0.145, 0.12), 0.12))
	var e := S.Era.new()
	for x: float in [6.89, 9.23]:  # reuna x 6,86: kulissin ohi juoksevan kädet ulottuvat 6,8:aan
		e.laatikko(Vector3(0.07, 7.0, 0.13), Vector3(x, 3.5, rz - 0.3), Color(0.24, 0.17, 0.12))
	e.laatikko(Vector3(2.26, 0.09, 0.05), Vector3(8.06, 2.02, rz - 0.225), c.darkened(0.25))  # vyyhtien tappilauta
	S.osa(l, B.boxm(Vector3(2.36, 0.14, 0.18)), Vector3(8.04, 1.0, rz), K.puu(c, 0, 0.55))
	for x: float in [6.94, 9.12]:  # palkin tolpat ja raudat
		S.osa(l, B.boxm(Vector3(0.1, 0.93, 0.1)), Vector3(x, 0.465, rz), K.puu(c.darkened(0.2), 1))
		e.laatikko(Vector3(0.05, 0.17, 0.2), Vector3(x, 1.0, rz), RAUTA)
		e.laatikko(Vector3(0.12, 0.012, 0.16), Vector3(x, 0.006, rz), RAUTA)
	var suora := _varj("koysi", {"vari": KOYSI})
	var vyyhti := _varj("koysi", {"vari": KOYSI.darkened(0.06), "tapa": 1, "nousu": 0.06})
	var m := Muoto.new()
	var merkit := []
	var rng := RandomNumberGenerator.new()
	rng.seed = 12
	for i in xs.size():
		var x: float = xs[i]
		for dx: float in [0.0, 0.12]:
			S.osa(l, B.cyl(0.018, 0.018, 7.4, 8), Vector3(x + dx, 4.7, rz - 0.1), suora)
		S.osa(l, B.cyl(0.021, 0.018, 0.35, 10), Vector3(x, 1.05, rz + 0.05), K.puu(Color(0.62, 0.45, 0.28), 1, 0.4))  # köysitappi
		S.osa(l, B.sphere(0.027, 10), Vector3(x, 1.225, rz + 0.05), B.mat(Color(0.6, 0.43, 0.27))).scale = Vector3(1, 0.7, 1)
		# Kahdeksikko tapissa: kierroksia palkin ylä- ja alapuolella.
		for k in 3:
			var y := 1.09 + k * 0.026
			var r := PackedVector3Array()
			for s in 12:
				var a := s * TAU / 12.0
				r.append(Vector3(x + cos(a) * 0.036, y + 0.008 * sin(a), rz + 0.05 + sin(a) * 0.036))
			m.putki(r, 0.013, vyyhti, 6, 1, true)
			var r2 := PackedVector3Array()
			for s in 12:
				var a := s * TAU / 12.0
				r2.append(Vector3(x + cos(a) * 0.034, 0.915 - k * 0.022 + 0.008 * sin(a), rz + 0.05 + sin(a) * 0.034))
			m.putki(r2, 0.012, vyyhti, 6, 1, true)
		# Vyyhti: löysä köysi lenkkeinä köysiparien välissä seinän tapissa.
		var v := Vector3(x + 0.36, 1.98, rz - 0.16)
		if x + 0.36 < 9.1:
			m.tanko(v + Vector3(0, 0.0, -0.05), v + Vector3(0, 0.03, 0.05), 0.014, K.puu(Color(0.62, 0.45, 0.28), 2, 0.4))
			for k in 5:
				var lev := 0.07 + rng.randf_range(-0.012, 0.018)
				var pit := 0.58 + rng.randf_range(-0.07, 0.09)
				var zz := -0.028 + k * 0.014
				var r3 := []
				for s in 14:
					var a := s * TAU / 14.0
					r3.append(v + Vector3(sin(a) * lev * (0.55 + 0.45 * absf(cos(a / 2.0 + PI / 2.0))), 0.03 - pit * (0.5 - 0.5 * cos(a)), zz + 0.006 * sin(a * 2.0)))
				m.putki(r3, 0.0125, vyyhti, 6, 2, true)
			for k in 3:  # vyyhdin sidos
				var r4 := PackedVector3Array()
				for s in 10:
					var a := s * TAU / 10.0
					r4.append(v + Vector3(cos(a) * 0.052, -0.17 - k * 0.024, sin(a) * 0.05))
				m.putki(r4, 0.0125, vyyhti, 6, 1, true)
		# Vedettävän köyden värimerkki: teippikäärö ja nauhan pää.
		var g := Node3D.new()
		g.name = "Merkki%d" % (i + 1)
		g.position = Vector3(x, 1.6, rz - 0.1)
		l.add_child(g)
		S.osa(g, B.cyl(0.027, 0.027, 0.15, 14), Vector3.ZERO, K.emali(varit[i]))
		for sy: float in [-1.0, 1.0]:
			S.osa(g, B.cyl(0.0285, 0.0285, 0.012, 14), Vector3(0, sy * 0.05, 0), K.emali((varit[i] as Color).darkened(0.35)))
		merkit.append(g)
	m.solmu(p, "Vyyhdit ja kahdeksikot")
	# Hiekkasäkit tasapainona köysissä ja rautapainot lattialla palkin päässä.
	var sk := Muoto.new()
	var kangas := B.mat(Color(0.46, 0.42, 0.33))
	for q: Array in [[7.12, 3.5], [8.32, 3.9], [8.92, 3.35]]:
		var a := Vector3(q[0], q[1], rz - 0.1)
		sk.sorvi(a, Vector3.UP, [Vector2(0, 0), Vector2(0.075, 0.008), Vector2(0.105, 0.07), Vector2(0.1, 0.2), Vector2(0.06, 0.3), Vector2(0.024, 0.33), Vector2(0.04, 0.38), Vector2(0, 0.375)], kangas, 16, 60.0)
		sk.sorvi(a + Vector3(0, 0.32, 0), Vector3.UP, [Vector2(0, 0), Vector2(0.032, 0), Vector2(0.032, 0.022), Vector2(0, 0.022)], vyyhti, 10)
	sk.solmu(p, "Hiekkasäkit")
	for i in 6:
		e.laatikko(Vector3(0.3, 0.055, 0.13), Vector3(9.52 + 0.01 * (i % 2), 0.029 + i * 0.057, rz + 0.1), RAUTA.lightened(0.04 * (i % 2)), Vector3(0, 90 + 4 * (i % 3), 0))
	e.valmis(p, "Köysirivin raudat")
	return merkit


# --- Inspisientin pöytä ---------------------------------------------------------------------------------------------

## Inspisientin pöytä (keskipiste dp, inspisientti -X-puolella): kalteva kansi, pääkirja, sininen lamppu, valomerkkitaulu punaisin ja
## vihrein lampuin, kuvaruutu ja kutsumikrofoni. Palauttaa seinäkellon, jonka peli pitää ajassa.
static func inspisientti(p: Node3D, l: Node3D, dp: Vector3) -> Node3D:
	var c := Color(0.24, 0.17, 0.12)
	for sz: float in [-1.0, 1.0]:
		S.osa(l, B.boxm(Vector3(0.48, 1.06, 0.026)), dp + Vector3(0.07, 0.53, sz * 0.245), K.puu(c, 1))  # jalkatila: inspisientin kantapäät ovat x 8,0:ssa
	S.puu(p, Vector3(0.022, 1.06, 0.47), dp + Vector3(0.29, 0.53, 0), c.darkened(0.1))
	for y: float in [0.1, 0.62]:
		S.puu(p, Vector3(0.44, 0.022, 0.464), dp + Vector3(0.08, y, 0), c.lightened(0.06))
	S.osa(l, B.boxm(Vector3(0.65, 0.04, 0.55)), dp + Vector3(0, 1.14, 0), K.puu(Color(0.33, 0.23, 0.15), 2, 0.4), Vector3(0, 0, 15))
	var e := S.Era.new()
	for i in 7:  # mapit alahyllyllä, laatikko ja termospullo ylemmällä
		e.laatikko(Vector3(0.26, 0.31 - 0.015 * (i % 3), 0.045), dp + Vector3(0.1, 0.27, -0.19 + i * 0.05), [Color(0.16, 0.2, 0.3), Color(0.5, 0.12, 0.1), Color(0.14, 0.14, 0.15), Color(0.25, 0.36, 0.28)][i % 4])
		e.laatikko(Vector3(0.004, 0.09, 0.03), dp + Vector3(-0.031, 0.31, -0.19 + i * 0.05), Color(0.9, 0.88, 0.8))
	e.laatikko(Vector3(0.26, 0.13, 0.2), dp + Vector3(0.12, 0.698, -0.1), Color(0.5, 0.4, 0.28))
	e.lierio(0.04, 0.045, 0.22, dp + Vector3(0.05, 0.743, 0.12), Color(0.52, 0.13, 0.1), Vector3.ZERO, 14)
	e.lierio(0.03, 0.034, 0.05, dp + Vector3(0.05, 0.876, 0.12), Color(0.85, 0.84, 0.8), Vector3.ZERO, 14)
	# Taso kannen yläreunan takana ja valomerkkitaulu.
	var t := dp + Vector3(0.36, 0, 0)
	e.laatikko(Vector3(0.12, 1.2, 0.46), t + Vector3(0, 0.6, 0), c.darkened(0.15))
	e.laatikko(Vector3(0.1, 0.29, 0.5), t + Vector3(0, 1.345, 0), Color(0.2, 0.21, 0.21))
	e.laatikko(Vector3(0.006, 0.26, 0.47), t + Vector3(-0.051, 1.345, 0), Color(0.29, 0.3, 0.29))
	for i in 6:
		var z := -0.19 + i * 0.076
		e.laatikko(Vector3(0.004, 0.022, 0.056), t + Vector3(-0.056, 1.462, z), Color(0.92, 0.9, 0.82))  # nimilappu
		for y: float in [1.42, 1.372]:
			e.lierio(0.0165, 0.0165, 0.008, t + Vector3(-0.056, y, z), Color(0.62, 0.62, 0.6), Vector3(0, 0, 90), 12)
		e.lierio(0.009, 0.009, 0.01, t + Vector3(-0.057, 1.31, z), Color(0.6, 0.6, 0.58), Vector3(0, 0, 90), 8)
		e.lierio(0.004, 0.0055, 0.032, t + Vector3(-0.072, 1.31 + (0.006 if i % 2 == 0 else -0.006), z), Color(0.8, 0.8, 0.78), Vector3(0, 0, 90 + (18 if i % 2 == 0 else -18)), 8)
	e.laatikko(Vector3(0.004, 0.045, 0.3), t + Vector3(-0.056, 1.25, -0.05), Color(0.12, 0.12, 0.13))
	for i in 5:
		e.laatikko(Vector3(0.012, 0.03, 0.03), t + Vector3(-0.06, 1.25, -0.16 + i * 0.055), [Color(0.85, 0.83, 0.75), Color(0.2, 0.2, 0.2)][i % 2])
	for i in 6:
		var z := -0.19 + i * 0.076
		S.osa(p, B.sphere(0.0125, 10), t + Vector3(-0.061, 1.42, z), K.hehku(Color(1.0, 0.12, 0.08), 2.2) if i in [0, 3] else B.mat(Color(0.36, 0.05, 0.05)))
		S.osa(p, B.sphere(0.0125, 10), t + Vector3(-0.061, 1.372, z), K.hehku(Color(0.2, 1.0, 0.35), 1.8) if i == 1 else B.mat(Color(0.05, 0.25, 0.09)))
	# Mustavalkoinen kuvaruutu: näyttämö katsomosta.
	var r := t + Vector3(0.02, 1.6, 0.1)
	e.laatikko(Vector3(0.2, 0.2, 0.25), r, Color(0.13, 0.13, 0.14))
	e.laatikko(Vector3(0.012, 0.18, 0.232), r + Vector3(-0.101, 0, 0), Color(0.2, 0.2, 0.21))
	for i in 3:
		e.lierio(0.008, 0.008, 0.012, r + Vector3(-0.108, 0.05 - i * 0.045, 0.098), Color(0.6, 0.6, 0.6), Vector3(0, 0, 90), 8)
	e.valmis(p, "Inspisientin pöytä")
	S.laatikko(p, Vector3(0.006, 0.135, 0.17), r + Vector3(-0.108, 0.005, -0.016), K.hehku(Color(0.34, 0.4, 0.44), 0.7))
	var lava := S.Era.new()
	lava.laatikko(Vector3(0.004, 0.03, 0.17), r + Vector3(-0.112, -0.047, -0.016), Color(0.16, 0.18, 0.2))
	lava.laatikko(Vector3(0.004, 0.105, 0.012), r + Vector3(-0.112, 0.018, -0.094), Color(0.07, 0.08, 0.09))
	lava.laatikko(Vector3(0.004, 0.105, 0.012), r + Vector3(-0.112, 0.018, 0.062), Color(0.07, 0.08, 0.09))
	for z: float in [-0.05, 0.015]:
		lava.laatikko(Vector3(0.004, 0.04, 0.012), r + Vector3(-0.113, -0.016, z), Color(0.86, 0.9, 0.92))
	lava.valmis(p, "Kuvaruudun kuva")
	# Sininen lukulamppu joustovarressa kannen päällä.
	var va := B.mat(Color(0.1, 0.1, 0.11))
	var la := dp + Vector3(0.1, 1.46, -0.2)
	K.putkiketju(p, [t + Vector3(-0.03, 1.48, -0.2), t + Vector3(-0.05, 1.62, -0.2), t + Vector3(-0.13, 1.66, -0.2), la + Vector3(0.04, 0.12, 0), la + Vector3(0, 0.05, 0)], 0.007, va, 8)
	S.osa(p, B.cyl(0.024, 0.062, 0.075, 18), la + Vector3(0, 0.03, 0), va)
	S.osa(p, B.sphere(0.03, 12), la, K.hehku(Color(0.5, 0.62, 1.0), 2.6))
	# Kutsumikrofoni
	K.putkiketju(p, [t + Vector3(-0.03, 1.48, 0.21), t + Vector3(-0.09, 1.56, 0.21), t + Vector3(-0.19, 1.54, 0.19)], 0.005, K.kromi(), 6)
	S.osa(p, B.cyl(0.013, 0.01, 0.06, 12), t + Vector3(-0.21, 1.533, 0.187), va, Vector3(0, 0, 70))
	# Pääkirja (inspisientti lukee +X-suuntaan, oikea = +Z): rengaskansio auki, rivit ja värilliset vihjemerkit marginaalissa.
	var k := Node3D.new()
	k.name = "Paakirja"
	k.position = dp + Vector3(0, 1.14, 0)
	k.rotation_degrees = Vector3(0, 0, 15)
	p.add_child(k)
	var kr := S.Era.new()
	kr.laatikko(Vector3(0.018, 0.028, 0.5), Vector3(-0.3, 0.028, 0), c.lightened(0.1))  # reunalista
	kr.laatikko(Vector3(0.33, 0.008, 0.45), Vector3(-0.09, 0.026, 0), Color(0.14, 0.16, 0.24))
	for sz: float in [-1.0, 1.0]:
		kr.laatikko(Vector3(0.3, 0.016, 0.205), Vector3(-0.09, 0.034, sz * 0.108), Color(0.93, 0.91, 0.83), Vector3(sz * -2.0, 0, 0))
		for i in 13:
			var pit := 0.13 - 0.03 * ((i * 5 + int(sz)) % 4)
			kr.laatikko(Vector3(0.006, 0.004, pit), Vector3(0.035 - i * 0.02, 0.0435, sz * 0.108 - 0.065 + pit / 2.0), Color(0.36, 0.35, 0.36))
		for i in 3:
			kr.laatikko(Vector3(0.014, 0.005, 0.02), Vector3(0.02 - i * 0.075, 0.044, sz * 0.108 + 0.082), [Color(0.85, 0.15, 0.1), Color(0.15, 0.6, 0.25), Color(0.2, 0.35, 0.8)][i])
	for i in 4:
		kr.lierio(0.014, 0.014, 0.005, Vector3(0.03 - i * 0.075, 0.046, 0), Color(0.75, 0.75, 0.74), Vector3(90, 0, 0), 12)
	kr.lierio(0.0045, 0.0045, 0.16, Vector3(0.115, 0.027, 0.06), Color(0.9, 0.7, 0.15), Vector3(90, 12, 0), 6)
	kr.lierio(0.03, 0.03, 0.014, Vector3(0.18, 0.03, 0.18), Color(0.72, 0.72, 0.7), Vector3.ZERO, 18)  # sekuntikello
	kr.lierio(0.024, 0.024, 0.004, Vector3(0.18, 0.039, 0.18), Color(0.95, 0.95, 0.92), Vector3.ZERO, 18)
	kr.valmis(k, "Kansio")
	S.aseta(p, K.jakkara(Color(0.4, 0.27, 0.16), false), Vector3(8.75, 0, 0.35))
	var ke := S.kello(0.17, 19.0 * 60.0)
	S.aseta(p, ke, Vector3(9.84, 2.25, -0.65), Vector3(-1, 0, 0))
	return ke


# --- Rekvisiittapöytä -----------------------------------------------------------------------------------------------

## Rekvisiittapöytä o:n kohdalla (kannen pinta h): valkoinen paperi, jokaisen esineen ääriviivat ja nimiteippi, alahyllyllä muuta
## tarpeistoa. paikat = esineiden kohdat pöydällä pelin järjestyksessä: pannu, kirje, lyhty, sateenvarjo.
static func rekvisiittapoyta(p: Node3D, l: Node3D, o: Vector3, h: float, paikat: Array) -> void:
	var c := Color(0.42, 0.29, 0.18)
	S.osa(l, B.boxm(Vector3(1.9, 0.05, 0.8)), o + Vector3(0, h - 0.025, 0), K.puu(c, 0))
	S.osa(l, B.boxm(Vector3(1.85, 0.01, 0.75)), o + Vector3(0, h + 0.005, 0), B.mat(Color(0.86, 0.85, 0.8)))
	for sx: float in [-1.0, 1.0]:  # pukit
		S.puu(p, Vector3(0.07, 0.07, 0.74), o + Vector3(sx * 0.72, h - 0.085, 0), c.darkened(0.15))
		for sz: float in [-1.0, 1.0]:
			S.puu(p, Vector3(0.045, h - 0.1, 0.045), o + Vector3(sx * 0.72, (h - 0.1) / 2.0, sz * 0.29), c.darkened(0.1), Vector3(sz * -5.0, 0, 0))
		S.puu(p, Vector3(0.03, 0.05, 0.56), o + Vector3(sx * 0.72, 0.2, 0), c.darkened(0.1))
	S.puu(p, Vector3(1.6, 0.022, 0.5), o + Vector3(0, 0.236, 0), c.lightened(0.05))
	var e := S.Era.new()
	var tussi := Color(0.1, 0.1, 0.12)
	var y := h + 0.0105
	var kaari := func(q: Vector3, r: float, a0: float, a1: float, n: int) -> void:
		for i in n:
			var a := deg_to_rad(lerpf(a0, a1, (i + 0.5) / n))
			e.laatikko(Vector3(0.007, 0.005, r * deg_to_rad(absf(a1 - a0)) / n + 0.004), Vector3(q.x + cos(a) * r, y, q.z + sin(a) * r), tussi, Vector3(0, -rad_to_deg(a), 0))
	var viiva := func(a: Vector2, b: Vector2) -> void:
		var d := b - a
		e.laatikko(Vector3(d.length() + 0.005, 0.005, 0.007), Vector3((a.x + b.x) / 2.0, y, (a.y + b.y) / 2.0), tussi, Vector3(0, -rad_to_deg(d.angle()), 0))
	var ruutu := func(q: Vector3, w: float, s: float) -> void:
		var x := q.x
		var z := q.z
		for v: Array in [[-1, -1, 1, -1], [1, -1, 1, 1], [1, 1, -1, 1], [-1, 1, -1, -1]]:
			viiva.call(Vector2(x + v[0] * w, z + v[1] * s), Vector2(x + v[2] * w, z + v[3] * s))
	var a0: Vector3 = paikat[0]
	kaari.call(a0, 0.148, 24, 336, 22)
	viiva.call(Vector2(a0.x + 0.135, a0.z + 0.06), Vector2(a0.x + 0.215, a0.z + 0.02))
	viiva.call(Vector2(a0.x + 0.135, a0.z - 0.06), Vector2(a0.x + 0.215, a0.z - 0.02))
	viiva.call(Vector2(a0.x + 0.215, a0.z + 0.02), Vector2(a0.x + 0.215, a0.z - 0.02))
	ruutu.call(paikat[1], 0.17, 0.095)
	ruutu.call(paikat[2], 0.095, 0.095)
	var a3: Vector3 = paikat[3]  # varjo: kärki, kupu ja koukku
	var varjo := [Vector2(-0.34, 0), Vector2(-0.23, -0.03), Vector2(0.18, -0.066), Vector2(0.2, -0.022), Vector2(0.36, -0.1), Vector2(0.36, 0.03), Vector2(0.2, 0.022), Vector2(0.18, 0.066), Vector2(-0.23, 0.03)]
	var kierto := func(q: Vector2) -> Vector2:
		var u := a3 + VARJO_SIIRTO + Vector3(q.x, 0, q.y).rotated(Vector3.UP, deg_to_rad(VARJO_KULMA))
		return Vector2(u.x, u.z)
	for i in varjo.size():
		viiva.call(kierto.call(varjo[i]), kierto.call(varjo[(i + 1) % varjo.size()]))
	for i in 4:  # nimiteipit pöydän etureunassa
		var q: Vector3 = paikat[i]
		var te := Vector3(q.x, y + 0.001, o.z + 0.31)
		e.laatikko(Vector3(0.25, 0.005, 0.062), te, Color(0.9, 0.83, 0.62) if i % 2 == 0 else Color(0.93, 0.87, 0.68), Vector3(0, [2.0, -1.5, 1.0, -2.5][i], 0))
		var t := S.teksti(p, ["PANNU", "KIRJE", "LYHTY", "VARJO"][i], te + Vector3(0, 0.0055, 0), 40, tussi)
		t.pixel_size = 0.0011
		t.rotation_degrees = Vector3(-90, [2.0, -1.5, 1.0, -2.5][i], 0)
	# Alahylly: hattulaatikko, puukori lankoineen, saappaat ja maitotonkka.
	var a := o + Vector3(0, 0.247, 0)
	e.lierio(0.15, 0.15, 0.16, a + Vector3(-0.5, 0.08, 0), Color(0.46, 0.2, 0.22), Vector3.ZERO, 24)
	e.lierio(0.156, 0.156, 0.045, a + Vector3(-0.5, 0.165, 0), Color(0.86, 0.8, 0.66), Vector3.ZERO, 24)
	e.laatikko(Vector3(0.34, 0.17, 0.26), a + Vector3(-0.12, 0.085, 0.02), Color(0.56, 0.42, 0.26))
	for i in 5:
		e.pallo(0.055, a + Vector3(-0.22 + i * 0.05, 0.18, -0.03 + 0.09 * (i % 2)), [Color(0.7, 0.2, 0.18), Color(0.85, 0.78, 0.6), Color(0.25, 0.35, 0.5), Color(0.75, 0.6, 0.25), Color(0.3, 0.42, 0.28)][i])
	for sx: float in [0.0, 1.0]:
		e.lierio(0.05, 0.045, 0.24, a + Vector3(0.24 + sx * 0.12, 0.13, -0.04), Color(0.11, 0.09, 0.08), Vector3.ZERO, 12)
		e.laatikko(Vector3(0.085, 0.06, 0.2), a + Vector3(0.24 + sx * 0.12, 0.031, 0.03), Color(0.11, 0.09, 0.08))
	e.lierio(0.085, 0.085, 0.22, a + Vector3(0.6, 0.11, 0), Color(0.66, 0.67, 0.67), Vector3.ZERO, 18)
	e.lierio(0.055, 0.085, 0.06, a + Vector3(0.6, 0.25, 0), Color(0.62, 0.63, 0.63), Vector3.ZERO, 18)
	e.lierio(0.065, 0.065, 0.05, a + Vector3(0.6, 0.3, 0), Color(0.68, 0.69, 0.69), Vector3.ZERO, 18)
	e.valmis(p, "Rekvisiittapöydän merkit")


# --- Ukkospelti -----------------------------------------------------------------------------------------------------

## Heiluva osa: ohut sinkkilevy kuhmuineen (solmun origo on ripustuspiste 3,0 m:ssä), puurimat ylä- ja alareunassa ja kahva.
static func ukkospelti(n: Node3D) -> void:
	const NY := 22
	const NZ := 12
	var v := PackedVector3Array()
	var nr := PackedVector3Array()
	var idx := PackedInt32Array()
	var kuhmu := func(y: float, z: float) -> float:
		return 0.006 * sin(z * 6.1 + y * 1.3) + 0.0045 * sin(y * 5.3 + 1.0 - z * 2.2) + 0.003 * sin(z * 13.0 + y * 7.0)
	for i in NY + 1:
		for k in NZ + 1:
			var y := -0.1 - 2.2 * i / NY
			var z := -0.55 + 1.1 * k / NZ
			v.append(Vector3(kuhmu.call(y, z), y, z))
			var dy: float = (kuhmu.call(y + 0.01, z) - kuhmu.call(y - 0.01, z)) / 0.02
			var dz: float = (kuhmu.call(y, z + 0.01) - kuhmu.call(y, z - 0.01)) / 0.02
			nr.append(Vector3(1.0, -dy, -dz).normalized())
	for i in NY:
		for k in NZ:
			var a := i * (NZ + 1) + k
			var b := a + NZ + 1
			idx.append_array([a, b, a + 1, a + 1, b, b + 1])
	var ar := []
	ar.resize(Mesh.ARRAY_MAX)
	ar[Mesh.ARRAY_VERTEX] = v
	ar[Mesh.ARRAY_NORMAL] = nr
	ar[Mesh.ARRAY_INDEX] = idx
	var am := ArrayMesh.new()
	am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, ar)
	var mi := S.osa(n, am, Vector3.ZERO, _varj("ukkospelti"))
	mi.name = "Pelti"
	for y: float in [-0.13, -2.29]:
		for sx: float in [-1.0, 1.0]:
			S.puu(n, Vector3(0.016, 0.06, 1.14), Vector3(sx * 0.02, y, 0), Color(0.46, 0.32, 0.2))
	S.osa(n, B.cyl(0.025, 0.025, 0.4, 12), Vector3(0.05, -2.25, 0), K.puu(Color(0.3, 0.19, 0.11), 1, 0.4), Vector3(90, 0, 0))
	var e := S.Era.new()
	for sz: float in [-1.0, 1.0]:
		e.laatikko(Vector3(0.05, 0.03, 0.02), Vector3(0.03, -2.26, sz * 0.15), RAUTA)
		e.laatikko(Vector3(0.05, 0.07, 0.03), Vector3(0, -0.07, sz * 0.45), RAUTA)  # sakkeli
		for y: float in [-0.13, -2.29]:
			for z: float in [0.12, 0.33, 0.52]:
				e.lierio(0.008, 0.008, 0.062, Vector3(0, y, sz * z), Color(0.6, 0.6, 0.58), Vector3(0, 0, 90), 8)
	e.valmis(n, "Raudat")


## Ukkospellin kannatin seinästä (o = pellin paikka lattialla): konsoli, ketjut 3,0 m:iin ja kyltin tanko.
static func ukkosteline(p: Node3D, o: Vector3) -> void:
	var e := S.Era.new()
	for sz: float in [-1.0, 1.0]:
		var z := o.z + sz * 0.45
		e.laatikko(Vector3(0.95, 0.06, 0.06), Vector3(-9.42, 4.55, z), RAUTA)
		e.laatikko(Vector3(0.05, 0.62, 0.05), Vector3(-9.6, 4.28, z), RAUTA, Vector3(0, 0, -48))
		e.laatikko(Vector3(0.02, 0.7, 0.12), Vector3(-9.84, 4.35, z), RAUTA)
		for i in 44:  # ketju: joka toinen lenkki poikittain
			var l := Vector3(0.022, 0.046, 0.006) if i % 2 == 0 else Vector3(0.006, 0.046, 0.022)
			e.laatikko(l, Vector3(o.x, 4.5 - i * 0.0345, z), Color(0.42, 0.42, 0.43))
	e.laatikko(Vector3(0.06, 0.06, 1.2), Vector3(o.x, 4.55, o.z), RAUTA)
	e.laatikko(Vector3(0.82, 0.035, 0.035), Vector3(-9.45, 3.1, -2.95), RAUTA)  # kyltin tanko ja vaijerit
	e.laatikko(Vector3(0.035, 0.035, 0.76), Vector3(-9.05, 3.1, -2.95), RAUTA)
	for sz: float in [-1.0, 1.0]:
		e.lierio(0.004, 0.004, 0.52, Vector3(-9.05, 2.86, -2.95 + sz * 0.34), Color(0.4, 0.4, 0.41), Vector3.ZERO, 6)
	e.valmis(p, "Ukkospellin kannatin")


# --- Sivunäyttämöt --------------------------------------------------------------------------------------------------

## Vasen: pukurekki, nojaavat kulissit, matka-arkku, peili ja palosangot. Pelaajan reitti (x -6,3 ja z -2,2) ja Matin odotuspaikka jäävät vapaiksi.
static func vasen_sivu(p: Node3D) -> void:
	_pukurekki(p, Vector3(-8.45, 0, -5.35))
	_nojaavat_kulissit(p, Vector3(-8.35, 0, -7.05))
	var e := S.Era.new()
	# Matka-arkku rautavantein
	var a := Vector3(-9.38, 0, 0.12)
	S.puu(p, Vector3(0.56, 0.4, 0.95), a + Vector3(0, 0.22, 0), Color(0.27, 0.33, 0.3))
	var m := Muoto.new()
	var kansi := []
	for z: float in [-0.475, 0.475]:
		var r := PackedVector3Array()
		for q: Vector2 in _kaari(Vector2(0, 0), 1.0, 0, 180, 12):
			r.append(a + Vector3(q.x * 0.28, 0.42 + q.y * 0.15, z))
		kansi.append(r)
	m.loft(kansi, B.mat(Color(0.24, 0.3, 0.27)), true, 30.0)
	m.solmu(p, "Arkun kansi")
	for z: float in [-0.36, 0.0, 0.36]:
		for i in 10:
			var an0 := PI * i / 10.0
			var an1 := PI * (i + 1) / 10.0
			var q0 := Vector3(cos(an0) * 0.285, 0.42 + sin(an0) * 0.155, z)
			var q1 := Vector3(cos(an1) * 0.285, 0.42 + sin(an1) * 0.155, z)
			_sauva(e, a + q0, a + q1, 0.008, 0.045, RAUTA)
		for sx: float in [-1.0, 1.0]:
			e.laatikko(Vector3(0.012, 0.4, 0.045), a + Vector3(sx * 0.283, 0.22, z), RAUTA)
	e.laatikko(Vector3(0.02, 0.09, 0.1), a + Vector3(0.29, 0.4, 0), KULTA.darkened(0.2))
	# Pukupeili lamppuineen seinällä
	var pe := Vector3(-9.82, 1.35, -0.95)
	S.laatikko(p, Vector3(0.012, 1.34, 0.5), pe + Vector3(0.024, 0, 0), K.peili())
	for sz: float in [-1.0, 1.0]:
		e.laatikko(Vector3(0.05, 1.5, 0.08), pe + Vector3(0.02, 0, sz * 0.29), Color(0.32, 0.2, 0.12))
		e.laatikko(Vector3(0.05, 0.08, 0.66), pe + Vector3(0.02, sz * 0.71, 0), Color(0.32, 0.2, 0.12))
		for i in 5:
			S.osa(p, B.sphere(0.026, 10), pe + Vector3(0.062, -0.5 + i * 0.25, sz * 0.29), K.hehku(Color(1.0, 0.82, 0.55), 1.3)).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# Palosangot hyllyllä: hiekka ja vesi.
	for i in 3:
		var s := Vector3(-9.68, 1.62, -4.35 - i * 0.32)
		e.lierio(0.13, 0.095, 0.24, s, Color(0.72, 0.1, 0.08), Vector3.ZERO, 18)
		e.lierio(0.12, 0.12, 0.012, s + Vector3(0, 0.118, 0), Color(0.72, 0.62, 0.42) if i < 2 else Color(0.2, 0.26, 0.3), Vector3.ZERO, 18)
	e.laatikko(Vector3(0.3, 0.03, 1.05), Vector3(-9.69, 1.485, -4.67), Color(0.32, 0.22, 0.15))
	for z: float in [-4.25, -5.1]:
		e.laatikko(Vector3(0.03, 0.26, 0.03), Vector3(-9.72, 1.36, z), Color(0.32, 0.22, 0.15), Vector3(0, 0, 42))
	e.valmis(p, "Vasemman sivun tavarat")


static func _pukurekki(p: Node3D, o: Vector3) -> void:
	var kr := K.kromi()
	for sx: float in [-1.0, 1.0]:
		K.putki(p, o + Vector3(sx * 0.82, 0.08, 0), o + Vector3(sx * 0.82, 1.72, 0), 0.014, kr)
		K.putki(p, o + Vector3(sx * 0.82, 0.08, -0.25), o + Vector3(sx * 0.82, 0.08, 0.25), 0.014, kr)
		for sz: float in [-1.0, 1.0]:
			S.osa(p, B.cyl(0.035, 0.035, 0.022, 12), o + Vector3(sx * 0.82, 0.035, sz * 0.24), B.mat(Color(0.06, 0.06, 0.06)), Vector3(0, 0, 90))
	K.putki(p, o + Vector3(-0.82, 1.72, 0), o + Vector3(0.82, 1.72, 0), 0.014, kr)
	K.putki(p, o + Vector3(-0.82, 0.08, 0), o + Vector3(0.82, 0.08, 0), 0.012, kr)
	# Puvut ripustimilla: takki tai hame, leveys z-suunnassa. [väri, pituus, helman leveys, lisäväri]
	var m := Muoto.new()
	var rng := RandomNumberGenerator.new()
	rng.seed = 4
	var puvut := [[Color(0.5, 0.12, 0.13), 1.15, 0.3, Color(0.85, 0.75, 0.5)], [Color(0.2, 0.26, 0.4), 0.78, 0.2, Color(0.8, 0.8, 0.78)], [Color(0.3, 0.38, 0.28), 1.1, 0.27, Color(0.9, 0.87, 0.78)],
		[Color(0.13, 0.12, 0.13), 0.95, 0.21, Color(0.6, 0.6, 0.58)], [Color(0.78, 0.7, 0.52), 1.2, 0.31, Color(0.6, 0.2, 0.18)], [Color(0.4, 0.28, 0.18), 0.82, 0.21, Color(0.75, 0.6, 0.3)],
		[Color(0.86, 0.84, 0.78), 0.72, 0.2, Color(0.7, 0.16, 0.14)], [Color(0.42, 0.2, 0.36), 1.18, 0.3, Color(0.85, 0.8, 0.7)], [Color(0.24, 0.24, 0.27), 1.0, 0.22, Color(0.5, 0.5, 0.52)]]
	for i in puvut.size():
		var q: Array = puvut[i]
		var x := -0.68 + i * 0.168 + rng.randf_range(-0.015, 0.015)
		var a := o + Vector3(x, 1.64, 0)
		var pit: float = q[1]
		var hel: float = q[2]
		var ren := []
		for s: Array in [[0.0, 0.03, 0.02], [-0.03, 0.1, 0.03], [-0.085, 0.2, 0.045], [-0.3, 0.19, 0.055], [-0.5, 0.15, 0.05], [-0.5 - (pit - 0.5) * 0.5, lerpf(0.16, hel, 0.55), 0.058], [-pit, hel, 0.066]]:
			ren.append(Muoto.soikio(a + Vector3(rng.randf_range(-0.006, 0.006), s[0], 0), Vector3(s[2], 0, 0), Vector3(0, 0, s[1]), 18, 2.6))
		m.loft(ren, B.mat(q[0]), true, 60.0)
		m.putki([a + Vector3(0, -0.02, 0), a + Vector3(0, 0.055, 0.0), a + Vector3(0, 0.105, 0.02), a + Vector3(0, 0.1, -0.018)], 0.004, B.mat(Color(0.6, 0.6, 0.6)), 5, 3)
		for s: float in [-1.0, 1.0]:  # hihat
			m.putki([a + Vector3(0, -0.075, s * 0.185), a + Vector3(0.012, -0.28, s * 0.225), a + Vector3(0.006, -0.56, s * 0.215)], func(t: float) -> float: return lerpf(0.05, 0.036, t), B.mat((q[0] as Color).darkened(0.08)), 8, 3)
			m.tanko(a + Vector3(0.006, -0.55, s * 0.215), a + Vector3(0.005, -0.575, s * 0.214), 0.038, B.mat(q[3]), -1.0, 10)
	m.solmu(p, "Puvut")
	# Hatut rekin päällä
	var h := Muoto.new()
	for q: Array in [[-0.5, Color(0.12, 0.11, 0.12), 0.16], [0.15, Color(0.52, 0.38, 0.22), 0.11], [0.55, Color(0.34, 0.14, 0.14), 0.1]]:
		var a := o + Vector3(q[0], 1.735, 0)
		var hk: float = q[2]
		h.sorvi(a, Vector3.UP, [Vector2(0, 0), Vector2(0.16, 0.006), Vector2(0.165, 0.014), Vector2(0.095, 0.014), Vector2(0.088, hk), Vector2(0.07, hk + 0.012), Vector2(0, hk + 0.006)], B.mat(q[1]), 20)
	h.solmu(p, "Hatut")


static func _nojaavat_kulissit(p: Node3D, o: Vector3) -> void:
	# Kolme lohkoa takaseinää vasten: kaksi nurja puoli näkyvissä, kolmannessa sininen kamarin seinä paneeleineen.
	for q: Array in [[-0.78, 0.0, 1.15, 3.1, true], [0.42, 0.05, 1.05, 2.75, false], [1.0, 0.17, 0.95, 2.4, true]]:
		var n := Node3D.new()
		n.position = o + Vector3(q[0], 0.01, q[1])
		n.rotation_degrees = Vector3(-4.5, 0, 0)
		p.add_child(n)
		var w: float = q[2]
		var h: float = q[3]
		var e := S.Era.new()
		if q[4]:
			S.pinta(n, Vector3(w, h, 0.008), Vector3(0, h / 2.0, 0), _varj("tupakulissi", {"aihe": 3}))
			var c := MANTY.darkened(0.08)
			for sx: float in [-1.0, 1.0]:
				e.laatikko(Vector3(0.055, h, 0.03), Vector3(sx * (w / 2.0 - 0.028), h / 2.0, 0.019), c)
				for y: float in [0.12, h - 0.12]:
					e.laatikko(Vector3(0.2, 0.2, 0.006), Vector3(sx * (w / 2.0 - 0.1), y, 0.037), Color(0.79, 0.65, 0.45))
			for y: float in [0.03, h * 0.5, h - 0.03]:
				e.laatikko(Vector3(w - 0.11, 0.055, 0.03), Vector3(0, y, 0.019), c.lightened(0.04))
			e.laatikko(Vector3(0.05, 1.0, 0.028), Vector3(0.12, h * 0.75, 0.019), c, Vector3(0, 0, 48))
		else:
			var s := Color(0.42, 0.55, 0.6)
			e.laatikko(Vector3(w, h, 0.03), Vector3(0, h / 2.0, 0), s)
			for i in 7:
				e.laatikko(Vector3(0.012, h - 0.95, 0.006), Vector3(-w / 2.0 + 0.09 + i * 0.145, h / 2.0 + 0.45, 0.018), s.lightened(0.25))
			e.laatikko(Vector3(w, 0.05, 0.03), Vector3(0, 0.92, 0.025), Color(0.85, 0.82, 0.73))
			e.laatikko(Vector3(w, 0.88, 0.01), Vector3(0, 0.45, 0.018), Color(0.8, 0.77, 0.68))
			for sx: float in [-1.0, 1.0]:
				e.laatikko(Vector3(w * 0.4, 0.62, 0.012), Vector3(sx * w * 0.235, 0.47, 0.022), Color(0.7, 0.67, 0.58))
				e.laatikko(Vector3(w * 0.4 - 0.05, 0.57, 0.012), Vector3(sx * w * 0.235, 0.47, 0.026), Color(0.83, 0.8, 0.71))
		e.valmis(n, "Lohko")


## Oikea: himmenninkaappi, sammutin, tikkaat ja valonheittimet köysirivin takana.
static func oikea_sivu(p: Node3D) -> void:
	var e := S.Era.new()
	# Himmenninkaappi: vivut kiskoissa, sulakkeet ja mittarit.
	var a := Vector3(9.84, 0, -1.72)
	e.laatikko(Vector3(0.16, 1.15, 0.9), a + Vector3(-0.08, 1.35, 0), Color(0.36, 0.4, 0.4))
	e.laatikko(Vector3(0.012, 1.07, 0.82), a + Vector3(-0.163, 1.35, 0), Color(0.27, 0.3, 0.3))
	for r in 2:
		for i in 7:
			var z := -0.33 + i * 0.11
			var y0 := 1.63 - r * 0.42
			e.laatikko(Vector3(0.006, 0.27, 0.014), a + Vector3(-0.171, y0, z), Color(0.05, 0.05, 0.05))
			var vy := y0 - 0.1 + 0.2 * fmod(i * 0.37 + r * 0.21, 1.0)
			e.laatikko(Vector3(0.05, 0.014, 0.014), a + Vector3(-0.193, vy, z), Color(0.6, 0.6, 0.6))
			e.pallo(0.019, a + Vector3(-0.222, vy, z), [Color(0.75, 0.12, 0.1), Color(0.85, 0.7, 0.2), Color(0.2, 0.3, 0.7)][i % 3])
	for i in 5:
		e.lierio(0.024, 0.024, 0.03, a + Vector3(-0.18, 0.92, -0.28 + i * 0.1), Color(0.9, 0.89, 0.85), Vector3(0, 0, 90), 14)
	for z: float in [-0.2, 0.15]:
		e.lierio(0.055, 0.055, 0.02, a + Vector3(-0.175, 1.84, z), Color(0.1, 0.1, 0.1), Vector3(0, 0, 90), 20)
		e.lierio(0.046, 0.046, 0.006, a + Vector3(-0.187, 1.84, z), Color(0.93, 0.92, 0.86), Vector3(0, 0, 90), 20)
		e.laatikko(Vector3(0.004, 0.036, 0.004), a + Vector3(-0.192, 1.85, z), Color(0.7, 0.1, 0.1), Vector3(30, 0, 0))
	for i in 4:
		e.lierio(0.014, 0.014, 5.0, a + Vector3(-0.04, 4.4, -0.24 + i * 0.05), Color(0.2, 0.21, 0.21), Vector3.ZERO, 8)
	S.aseta(p, S.sammutin(), Vector3(9.84, 0, 0.35), Vector3(-1, 0, 0))
	# A-tikkaat ja valonheittimet köysiseinän takana
	var t := Vector3(8.2, 0, -5.9)
	var al := Color(0.7, 0.71, 0.72)
	for sz: float in [-1.0, 1.0]:
		for sx: float in [-1.0, 1.0]:
			_sauva(e, t + Vector3(sx * 0.27, 0.0, sz * 0.5), t + Vector3(sx * 0.19, 2.3, sz * 0.04), 0.03, 0.06, al)
		for i in 7:
			var f := (i + 1) / 8.0
			e.laatikko(Vector3(0.5 - 0.14 * f, 0.025, 0.05 if sz > 0.0 else 0.025), t + Vector3(0, 2.3 * f, sz * lerpf(0.5, 0.04, f)), al.darkened(0.08))
	e.laatikko(Vector3(0.44, 0.03, 0.16), t + Vector3(0, 2.32, 0), Color(0.75, 0.2, 0.12))
	e.valmis(p, "Oikean sivun tavarat")
	for q: Array in [[Vector3(9.3, 0, -4.4), 200.0], [Vector3(9.25, 0, -5.4), 250.0]]:
		_valonheitin(p, q[0], q[1])


static func _valonheitin(p: Node3D, o: Vector3, kulma: float) -> void:
	var n := Node3D.new()
	n.position = o
	n.rotation_degrees = Vector3(0, kulma, 0)
	p.add_child(n)
	var mu := K.emali(Color(0.09, 0.09, 0.1))
	for i in 3:
		var a := i * TAU / 3.0
		K.putki(n, Vector3(cos(a) * 0.32, 0.012, sin(a) * 0.32), Vector3(0, 0.5, 0), 0.011, mu, 6)
	K.putki(n, Vector3(0, 0.3, 0), Vector3(0, 1.5, 0), 0.016, mu)
	for sx: float in [-1.0, 1.0]:
		S.laatikko(n, Vector3(0.012, 0.26, 0.03), Vector3(sx * 0.15, 1.64, 0), mu)
	S.laatikko(n, Vector3(0.31, 0.012, 0.03), Vector3(0, 1.515, 0), mu)
	var m := Muoto.new()
	m.sorvi(Vector3(0, 1.7, -0.2), Vector3(0, -0.12, 1), [Vector2(0, 0), Vector2(0.09, 0.0), Vector2(0.13, 0.05), Vector2(0.13, 0.26), Vector2(0.142, 0.27), Vector2(0.142, 0.34), Vector2(0.12, 0.34), Vector2(0.118, 0.29), Vector2(0, 0.29)], mu, 24)
	m.sorvi(Vector3(0, 1.665, 0.09), Vector3(0, -0.12, 1), [Vector2(0.117, 0), Vector2(0.08, 0.018), Vector2(0, 0.028)], K.emali(Color(0.62, 0.68, 0.7)), 24)
	m.solmu(n, "Heitin")
	for sx: float in [-1.0, 1.0]:  # sulkuläpät
		S.laatikko(n, Vector3(0.006, 0.2, 0.16), Vector3(sx * 0.17, 1.65, 0.21), mu, Vector3(6, sx * 25, 0))


# --- Rekvisiitta ----------------------------------------------------------------------------------------------------

## Näytelmän tarve-esineet samoin ulkomitoin kuin pelissä ennen (hieman oikeaa isompia, jotta ne näkyvät pöydällä).
static func esine(n: Node3D, p: String) -> void:
	var m := Muoto.new()
	match p:
		"pannu":
			var ku := StandardMaterial3D.new()
			ku.albedo_color = Color(0.74, 0.41, 0.24)
			ku.metallic = 0.35
			ku.roughness = 0.32
			var tina := K.emali(Color(0.68, 0.62, 0.54))
			var musta := K.emali(Color(0.1, 0.08, 0.07))
			m.sorvi(Vector3.ZERO, Vector3.UP, [Vector2(0, 0), Vector2(0.126, 0), Vector2(0.132, 0.008), Vector2(0.13, 0.03), Vector2(0.121, 0.075), Vector2(0.104, 0.135), Vector2(0.09, 0.18), Vector2(0.088, 0.19), Vector2(0.092, 0.196),
				Vector2(0.092, 0.203), Vector2(0.084, 0.207), Vector2(0, 0.207)], ku, 28, 32.0)
			m.sorvi(Vector3(0, 0.205, 0), Vector3.UP, [Vector2(0, 0), Vector2(0.087, 0), Vector2(0.084, 0.012), Vector2(0.05, 0.034), Vector2(0.018, 0.041), Vector2(0, 0.042)], ku, 24, 50.0)
			m.sorvi(Vector3(0, 0.245, 0), Vector3.UP, [Vector2(0, 0), Vector2(0.01, 0), Vector2(0.012, 0.01), Vector2(0.024, 0.02), Vector2(0.024, 0.03), Vector2(0.012, 0.039), Vector2(0, 0.04)], musta, 16, 60.0)
			m.putki([Vector3(0.095, 0.06, 0), Vector3(0.145, 0.095, 0), Vector3(0.165, 0.155, 0), Vector3(0.203, 0.205, 0)], func(t: float) -> float: return lerpf(0.028, 0.013, t), ku, 12, 5)
			m.tanko(Vector3(0.199, 0.2, 0), Vector3(0.206, 0.209, 0), 0.015, tina, 0.0155, 12)
			m.putki([Vector3(-0.086, 0.185, 0), Vector3(-0.14, 0.195, 0), Vector3(-0.158, 0.14, 0), Vector3(-0.138, 0.08, 0), Vector3(-0.112, 0.062, 0)], func(t: float) -> float: return 0.0085 + 0.0045 * sin(t * PI), musta, 10, 5)
			m.solmu(n, "Pannu")
		"kirje":
			# Kuori nojaa rautalankatelineeseen, jotta se näkyy edestä: takapuoli läppineen ja sinetti eteenpäin.
			var k := Node3D.new()
			k.position = Vector3(0, 0.11, 0)
			k.rotation_degrees = Vector3(-20, 0, 0)
			n.add_child(k)
			S.laatikko(k, Vector3(0.3, 0.19, 0.01), Vector3.ZERO, B.mat(Color(0.93, 0.89, 0.77)))
			var lappa := Muoto.new()
			_kilpi(lappa, [Vector2(-0.148, 0.094), Vector2(0.148, 0.094), Vector2(0.02, -0.014), Vector2(0.0, -0.022), Vector2(-0.02, -0.014)], 0.004, 0.0085, B.mat(Color(0.97, 0.94, 0.84)))
			var viiva := B.mat(Color(0.74, 0.69, 0.55))
			for sx: float in [-1.0, 1.0]:
				lappa.tanko(Vector3(sx * 0.147, 0.093, 0.0078), Vector3(sx * 0.018, -0.016, 0.0078), 0.0022, viiva, -1.0, 5)
				lappa.tanko(Vector3(sx * 0.147, -0.092, 0.005), Vector3(sx * 0.04, -0.005, 0.005), 0.0018, viiva, -1.0, 5)
			lappa.sorvi(Vector3(0, -0.006, 0.007), Vector3(0, 0, 1), [Vector2(0.03, 0), Vector2(0.028, 0.006), Vector2(0.02, 0.0075), Vector2(0.018, 0.0045), Vector2(0, 0.0045)], K.emali(Color(0.62, 0.07, 0.07)), 18)
			lappa.solmu(k, "Läppä")
			var rl := B.mat(Color(0.5, 0.42, 0.2))
			for sx: float in [-1.0, 1.0]:
				m.putki([Vector3(sx * 0.08, 0.006, 0.075), Vector3(sx * 0.08, 0.006, -0.08), Vector3(sx * 0.08, 0.13, -0.02)], 0.004, rl, 6, 1)
				m.tanko(Vector3(sx * 0.08, 0.006, 0.075), Vector3(sx * 0.08, 0.03, 0.078), 0.004, rl, -1.0, 6)
			m.tanko(Vector3(-0.08, 0.006, -0.08), Vector3(0.08, 0.006, -0.08), 0.004, rl, -1.0, 6)
			m.solmu(n, "Teline")
		"lyhty":
			var blk := K.emali(Color(0.1, 0.1, 0.11))
			S.laatikko(n, Vector3(0.15, 0.022, 0.15), Vector3(0, 0.011, 0), blk)
			S.laatikko(n, Vector3(0.136, 0.014, 0.136), Vector3(0, 0.027, 0), blk)
			var lasi := MeshInstance3D.new()
			lasi.mesh = B.boxm(Vector3(0.114, 0.16, 0.114))
			lasi.position = Vector3(0, 0.113, 0)
			lasi.material_override = B.unshaded(Color(0.98, 0.74, 0.36))
			n.add_child(lasi)
			for q: Array in [[0.05, 0.075, Color(1.0, 0.93, 0.66)], [0.026, 0.05, Color(1.0, 1.0, 0.9)]]:  # liekki kuultaa lasin läpi: vaaleampi kohta joka sivulla
				for r in 2:
					var li := S.osa(n, B.sphere(0.5, 14), Vector3(0, 0.1, 0), B.unshaded(q[2]))
					var d := 0.1155 + (0.002 if q[0] < 0.03 else 0.0)
					li.scale = Vector3(q[0], q[1], d) if r == 0 else Vector3(d, q[1], q[0])
			for dx: float in [-0.063, 0.063]:
				for dz: float in [-0.063, 0.063]:
					S.laatikko(n, Vector3(0.014, 0.17, 0.014), Vector3(dx, 0.113, dz), blk)
			for s: float in [-1.0, 1.0]:  # ristikko lasin edessä
				S.laatikko(n, Vector3(0.12, 0.006, 0.006), Vector3(0, 0.15, s * 0.0605), blk)
				S.laatikko(n, Vector3(0.006, 0.006, 0.12), Vector3(s * 0.0605, 0.15, 0), blk)
			S.laatikko(n, Vector3(0.15, 0.012, 0.15), Vector3(0, 0.202, 0), blk)
			m.sorvi(Vector3(0, 0.207, 0), Vector3.UP, [Vector2(0, 0), Vector2(0.098, 0), Vector2(0.032, 0.045), Vector2(0.026, 0.047), Vector2(0.026, 0.062), Vector2(0.036, 0.064), Vector2(0.012, 0.076), Vector2(0, 0.077)], blk, 4, 10.0)
			m.solmu(n, "Hattu").rotation.y = PI / 4.0
			var re := TorusMesh.new()
			re.inner_radius = 0.03
			re.outer_radius = 0.038
			re.rings = 20
			re.ring_segments = 8
			S.osa(n, re, Vector3(0, 0.3, 0), blk, Vector3(90, 0, 0))
		"sateenvarjo":
			# Kääritty varjo pöydällä: poimut kiertyvät varren ympäri, nauha, metallikärki ja koukkukahva.
			var kangas := B.mat(Color(0.09, 0.17, 0.4))
			var vaalea := B.mat(Color(0.16, 0.27, 0.54))
			var ren := []
			for i in 13:
				var t := i / 12.0
				var x := lerpf(-0.25, 0.17, t)
				var r := lerpf(0.012, 0.043, pow(t, 0.8)) * (1.0 - 0.2 * smoothstep(0.92, 1.0, t))
				var q := PackedVector3Array()
				for k in 24:
					var a := k * TAU / 24.0
					var s := r * (0.86 + 0.15 * absf(sin(a * 4.0 + t * 2.4)))
					q.append(Vector3(x, 0.047 + sin(a) * s, cos(a) * s))
				ren.append(q)
			m.loft(ren, kangas, true, 28.0)
			m.sorvi(Vector3(0.045, 0.047, 0), Vector3(1, 0, 0), [Vector2(0.036, 0), Vector2(0.0395, 0.002), Vector2(0.041, 0.022), Vector2(0.038, 0.024)], vaalea, 24)
			m.tanko(Vector3(-0.32, 0.045, 0), Vector3(-0.24, 0.047, 0), 0.004, K.kromi(), 0.009, 10)
			m.tanko(Vector3(0.16, 0.047, 0), Vector3(0.235, 0.05, 0), 0.0075, K.kromi(), -1.0, 10)
			m.putki([Vector3(0.2, 0.049, 0), Vector3(0.27, 0.052, 0.0), Vector3(0.325, 0.05, -0.012), Vector3(0.338, 0.046, -0.05), Vector3(0.3, 0.043, -0.078), Vector3(0.262, 0.042, -0.07)], 0.0145, K.emali(Color(0.42, 0.24, 0.12)), 12, 6)
			m.tanko(Vector3(0.222, 0.05, 0), Vector3(0.232, 0.0505, 0), 0.0165, K.rosteri(Color(0.8, 0.64, 0.3)), -1.0, 14)
			var v := m.solmu(n, "Sateenvarjo")
			v.position = VARJO_SIIRTO
			v.rotation_degrees.y = VARJO_KULMA


# --- Katsomo --------------------------------------------------------------------------------------------------------

## Katsomo näyttämöltä nähtynä: nousevat rivit puuistuimin, keskikäytävä mattoineen, seinät lampetteineen ja takaovet. Pelin kamera
## on parvella tämän yläpuolella eikä näe istuimia; ne näkyvät vain, jos näyttämöltä katsotaan saliin.
static func katsomo(p: Node3D) -> void:
	var lat := _varj("nayttamo_lattia", {"akseli": 1, "maali": Color(0.13, 0.09, 0.075), "kulu": 0.4})
	S.pinta(p, Vector3(16.0, 0.1, 10.6), Vector3(0, -1.2, 7.75), lat)
	var paikat := []
	var rivit := []
	var e := S.Era.new()
	for r in 9:
		var z := 4.5 + r * 0.92
		var y := -1.15 + r * 0.11
		if r > 0:
			S.pinta(p, Vector3(15.6, 0.11, 13.05 - z + 0.45), Vector3(0, y - 0.055, (13.05 + z - 0.45) / 2.0), lat)
		for s: float in [-1.0, 1.0]:
			var a := Vector3(s * 0.95, y + 0.44, z)
			var n := 10
			for i in n:
				paikat.append(a + Vector3(s * i * 0.56, 0, 0))
			rivit.append([a, a + Vector3(s * (n - 1) * 0.56, 0, 0)])
		e.laatikko(Vector3(1.0, 0.012, 0.92), Vector3(0, y + 0.006, z), Color(0.36, 0.06, 0.07))  # käytävämatto
	Elokuvasali.puuistuimet(p, paikat, Vector3(0, 0, -1), {}, rivit, 0.56, 0.44, Color(0.4, 0.23, 0.12))
	var sm := seinamat(Color(0.42, 0.33, 0.22), 0.12)
	S.pinta(p, Vector3(16.0, 9.2, 0.2), Vector3(0, 3.4, 13.1), sm)
	for s: float in [-1.0, 1.0]:
		S.pinta(p, Vector3(0.2, 9.2, 10.6), Vector3(s * 7.9, 3.4, 7.8), sm)
		e.laatikko(Vector3(0.06, 0.12, 10.4), Vector3(s * 7.78, 1.05, 7.8), NORSU.darkened(0.15))
		for i in 3:
			S.aseta(p, K.seinalamppu(1), Vector3(s * 7.8, 1.6, 4.4 + i * 3.2), Vector3(-s, 0, 0))
	S.aseta(p, S.pariovi(1.7, 2.1, Color(0.42, 0.2, 0.12)), Vector3(0, -0.27, 13.0), Vector3(0, 0, -1))
	# Paneelikatto palkkeineen valonheittimien (y 7,5) yläpuolella
	S.laatikko(p, Vector3(16.0, 0.12, 12.0), Vector3(0, 8.06, 7.1), B.mat(Color(0.36, 0.28, 0.2)))
	for i in 5:
		e.laatikko(Vector3(15.6, 0.26, 0.2), Vector3(0, 7.88, 2.2 + i * 2.5), Color(0.27, 0.2, 0.14))
	e.valmis(p, "Katsomon matto")
