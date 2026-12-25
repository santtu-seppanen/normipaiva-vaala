extends RefCounted
## Puolijoukkueteltan sisus (kipina_game.gd): kangas, salot, ovi, maapohja, havut, narut, varusteet ja kaminan kuori. Pelkkä lavastus:
## hahmot, pelin vakiot, valot, liekit ja kaminan liikkuvien osien ohjaus ovat pelin koodissa.
## Koordinaatit kuten pelissä: keskisalko origossa, oviseinä (sivu 0) +Z:ssa, kulmat säteellä R. Sama muoto ja väri kuin kentän teltassa
## ulkoa (retki_varuskunta.gd _build_teltta).
##
## Esikuvat (haettu 2026-12-25; teltan sisäkuvaa ei löytynyt, sisus on päätelty ulkokuvista ja teksteistä):
## - Commons "Puolijoukkueteltta.JPG": haalistunut harmaanvihreä kangas, katon säteittäiset saumat, huipun suojus, piipun ympärillä
##   vaaleampi vahvikepaneeli ja maastokuvioinen paikka teräsrenkaineen, kipinöiden polttamat pienet paikat, tummat kulmavahvikkeet,
##   pystysaumat ja laskokset seinissä, maahan kääntyvä helma, narulla ylös sidottu ovikangas ja musta moniosainen piippu.
## - Varuste.net "Savotta FDF 20 (SA-20)": kahdeksan seinäsalkoa ja keskisalko, sivun keskellä kattosauma, sivuille vedetyt oviliepeet.
## - Commons "PJ-telttoja.jpg" ja Yle 3-9544095 (kipinävahti, Kainuun prikaati): teltta metsäpohjalla, kaminaa hoitaa aina yksi.
## - Takala 2014 (Theseus): halkaisija 5,0 m, korkeus 2,85 m, sylinterinmuotoinen pystykamiina, luukku päällä ja kierrettävä venttiili.

const B := preload("res://scripts/build.gd")
const K := preload("res://scripts/kalusteet.gd")
const S := preload("res://scripts/sisustus.gd")
const Muoto := preload("res://scripts/muoto.gd")
const Puupinta := preload("res://scripts/puupinta.gd")
const Varusteet := preload("res://scripts/porukan_varusteet.gd")
const Sotilas := preload("res://scripts/sotilas.gd")
const KANGAS := preload("res://shaders/telttakangas.gdshader")
const MAA := preload("res://shaders/telttamaa.gdshader")

const N := 8  # sivuja
const R := 2.5  # kulmien säde
const SEINA := 1.05  # räystään korkeus
const H := 2.85  # huipun korkeus
const HELMA := 0.08  # seinä levenee maata kohti tämän verran (sama kuin kentän teltassa)
const LEV := 1.9134  # sivun pituus, 2 R sin(180° / N)
const APO := 2.3097  # sivun etäisyys keskeltä, R cos(180° / N)
const LAPE := 2.93  # katon lape räystäästä huippuun
const OVI := 0.56  # oven puolileveys (sama kuin kentän teltassa)
const VARI := Color(0.42, 0.46, 0.33)  # haalistunut oliivi
const TUMMA := Color(0.27, 0.3, 0.2)  # uusi, haalistumaton kangas: ovi, vahvikkeet, reput
const HIHNA := Color(0.13, 0.14, 0.09)  # hihnat ja nauhat
const NARU := Color(0.74, 0.7, 0.58)
const SALKO := Color(0.52, 0.39, 0.25)


# --- Kankaan muoto --------------------------------------------------------------------------------------------------

## Kulman i suunta (sivu i on kulmien i ja i + 1 välissä, sivun keskikulma TAU i / N +Z:sta).
static func kulma(i: int) -> Vector3:
	var a := TAU * (i - 0.5) / N
	return Vector3(sin(a), 0, cos(a))


## Laskoksen syvyys -1..1 kohdassa s (m sivua pitkin).
static func _laskos(i: int, s: float) -> float:
	return 0.62 * sin(s * 19.0 + i * 2.1 + 1.1 * sin(s * 5.3 + i * 1.7)) + 0.38 * sin(s * 43.0 + i * 4.3 + 0.8 * sin(s * 11.0))


## Seinäkankaan piste: u 0..1 kulmasta kulmaan, v 0..1 maasta räystääseen. Laskokset pullistuvat vain ulospäin, jotta nukkujien päät
## (säde 2,3 m) eivät osu kankaaseen; kulmissa ja räystäällä kangas on kireällä.
static func seina_piste(i: int, u: float, v: float) -> Vector3:
	var a := kulma(i)
	var b := kulma(i + 1)
	var p := a.lerp(b, u) * (R + HELMA * (1.0 - v))
	var vapaa := smoothstep(0.0, 0.10, minf(u, 1.0 - u)) * pow(1.0 - v, 0.8)
	var vino := 0.35 * sin((v * 0.9 + minf(u, 1.0 - u) * 1.6) * 17.0 + i)  # kulmasta lähtevät vetoryppyt
	p += (a + b).normalized() * ((0.03 + 0.024 * _laskos(i, u * LEV) + 0.006 * vino) * vapaa)
	p.y = SEINA * v - 0.018 * sin(PI * u) * v
	return p


## Katon painuma suorasta lappeesta: kangas roikkuu saumojen välissä ja lape on lievästi kovera.
static func _painuma(i: int, u: float, t: float) -> float:
	var s := sin(PI * clampf(u, 0.0, 1.0))
	var ylos := sin(PI * pow(clampf(t, 0.0, 1.0), 0.9))
	return (0.035 + 0.04 * s) * ylos + 0.018 * s * pow(1.0 - clampf(t, 0.0, 1.0), 3.0) + 0.006 * s * sin(t * 13.0 + i * 1.7) * ylos \
		+ 0.0045 * sin(u * 31.0 + i * 2.0) * ylos


## Katon piste: u kulmasta kulmaan, t 0 räystäällä .. 1 huipussa.
static func katto_piste(i: int, u: float, t: float) -> Vector3:
	var p := kulma(i).lerp(kulma(i + 1), u) * (R * (1.0 - t))
	p.y = lerpf(SEINA, H, t) - _painuma(i, u, t)
	return p


## Katon korkeus lattian pisteen (x, z) yllä.
static func katto_y(x: float, z: float) -> float:
	var i := int(fposmod(atan2(x, z) + PI / N, TAU) / (TAU / N)) % N
	var m := TAU * i / N
	var k := (x * sin(m) + z * cos(m)) / APO
	var u := 0.5 + (x * cos(m) - z * sin(m)) / LEV / maxf(k, 0.0001)
	return lerpf(SEINA, H, 1.0 - k) - _painuma(i, u, 1.0 - k)


## Kangasverkko: ruudukkoja laskentafunktiosta, kärjissä UV, UV2 ja pistevärit varjostimen telttakangas.gdshader tiedoiksi.
class Liina:
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var uv := PackedVector2Array()
	var uv2 := PackedVector2Array()
	var c := PackedColorArray()
	var idx := PackedInt32Array()

	## piste(a, b) -> Vector3 ja tieto(a, b, p) -> [UV, saumaetäisyys, Color], a ja b 0..1. Etupuoli on pisteen sisus puolella.
	func ruudukko(na: int, nb: int, piste: Callable, tieto: Callable, sisus: Vector3) -> void:
		var pohja := v.size()
		var p := PackedVector3Array()
		for j in nb + 1:
			for i in na + 1:
				p.append(piste.call(float(i) / na, float(j) / nb))
		for j in nb + 1:
			for i in na + 1:
				var q := p[j * (na + 1) + i]
				var da := p[j * (na + 1) + mini(i + 1, na)] - p[j * (na + 1) + maxi(i - 1, 0)]
				var db := p[mini(j + 1, nb) * (na + 1) + i] - p[maxi(j - 1, 0) * (na + 1) + i]
				var nn := da.cross(db).normalized()
				n.append(nn if nn.dot(sisus - q) >= 0.0 else -nn)
				var t: Array = tieto.call(float(i) / na, float(j) / nb, q)
				uv.append(t[0])
				uv2.append(Vector2(t[1], 0))
				c.append(t[2])
		v.append_array(p)
		for j in nb:
			for i in na:
				var a := pohja + j * (na + 1) + i
				for k: Array in [[a, a + 1, a + na + 2], [a, a + na + 2, a + na + 1]]:
					if (v[k[1]] - v[k[0]]).cross(v[k[2]] - v[k[0]]).dot(n[k[0]] + n[k[1]] + n[k[2]]) > 0.0:
						idx.append_array([k[0], k[2], k[1]])
					else:
						idx.append_array([k[0], k[1], k[2]])

	## Kangas on pehmeä ja yksinkertainen: läpimenotarkistuksen pystysäde pitäisi katon alla olevaa hahmoa sen sisällä olevana.
	func solmu(p: Node3D, nimi: String, mat: Material) -> MeshInstance3D:
		var a := []
		a.resize(Mesh.ARRAY_MAX)
		a[Mesh.ARRAY_VERTEX] = v
		a[Mesh.ARRAY_NORMAL] = n
		a[Mesh.ARRAY_TEX_UV] = uv
		a[Mesh.ARRAY_TEX_UV2] = uv2
		a[Mesh.ARRAY_COLOR] = c
		a[Mesh.ARRAY_INDEX] = idx
		var am := ArrayMesh.new()
		am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
		var mi := MeshInstance3D.new()
		mi.name = nimi
		mi.mesh = am
		mi.material_override = mat
		mi.set_meta("pehmea", true)
		p.add_child(mi)
		return mi


static func kangas(vari: Color, raystas := 0.0, helma := 0.0) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = KANGAS
	m.set_shader_parameter("vari", vari)
	m.set_shader_parameter("raystas", raystas)
	m.set_shader_parameter("helma", helma)
	return m


static func _aine(c: Color, tahra := 0.5) -> ShaderMaterial:
	return Varusteet._aine(2, c, Color(c.r * tahra, c.g * tahra, c.b * tahra), 0.95)


# --- Teltta ---------------------------------------------------------------------------------------------------------

## Koko teltta solmuun t (yhdistetään S.yhdista:lla kutsujassa). piippu = piipun keskikohta lattiatasossa (x, z).
static func rakenna(t: Node3D, piippu: Vector2, nukkujat: Array) -> void:
	_kankaat(t, piippu)
	_ovi(t)
	_salot(t)
	_maa(t)
	_havut(t, nukkujat)
	_narut(t)
	_varusteet(t)
	_etupuoli(t)


static func _kankaat(t: Node3D, piippu: Vector2) -> void:
	var sisus := Vector3(0, 0.9, 0)
	var l := Liina.new()
	for i in N:
		var sivu: int = i
		var savy := func(u: float, k: int) -> float: return fposmod(sin(float(sivu * 7 + int(u * k) * 3 + k)) * 43.7, 1.0)
		var seina_tieto := func(a: float, b: float, u: float) -> Array:
			var d := minf(minf(u, absf(u - 1.0 / 3.0)), minf(absf(u - 2.0 / 3.0), 1.0 - u)) * LEV
			var valo := 0.5 - 0.5 * _laskos(sivu, u * LEV) * pow(1.0 - b, 0.5)
			return [Vector2(u * LEV + sivu * 2.3, SEINA * b), d, Color(clampf(valo + 0.12, 0, 1), 0.0, 1.0 - smoothstep(0.0, 0.34, SEINA * b), savy.call(u, 3))]
		# Seinät; ovisivulla (0) vain kapeat kaistat oven molemmin puolin.
		var valit := [[0.0, 1.0, 48]] if i != 0 else [[0.0, 0.5 - OVI / LEV, 10], [0.5 + OVI / LEV, 1.0, 10]]
		for w: Array in valit:
			var u0: float = w[0]
			var u1: float = w[1]
			l.ruudukko(w[2], 9, func(a: float, b: float) -> Vector3: return seina_piste(sivu, lerpf(u0, u1, a), b),
				func(a: float, b: float, _p: Vector3) -> Array: return seina_tieto.call(a, b, lerpf(u0, u1, a)), sisus)
		# Katto: saumat kulmissa ja sivun keskellä, noki huippua kohti.
		l.ruudukko(20, 16, func(a: float, b: float) -> Vector3: return katto_piste(sivu, a, b * 0.985),
			func(a: float, b: float, p: Vector3) -> Array:
				var lev := LEV * (1.0 - b * 0.985)
				var d := minf(minf(a, absf(a - 0.5)), 1.0 - a) * lev
				var noki := pow(smoothstep(0.45, 1.0, b), 1.6) * 0.75 + 0.5 * (1.0 - smoothstep(0.1, 0.5, Vector2(p.x, p.z).distance_to(piippu)))
				return [Vector2((a - 0.5) * lev + sivu * 2.3, SEINA + 0.001 + LAPE * b), d,
					Color(clampf(0.92 - 0.3 * sin(PI * fposmod(a * 2.0, 1.0)), 0, 1), clampf(noki, 0, 1), 0.10 * (1.0 - smoothstep(0.0, 0.12, b)), savy.call(a, 2))],
			sisus)
	l.solmu(t, "Telttakangas", kangas(VARI, SEINA, 0.05))
	_paikat(t, piippu, sisus)
	# Maalieve: helman jatke kääntyy sisään maata vasten (oven kohdalla ei ole).
	var m := Liina.new()
	for i in range(1, N):
		var sivu: int = i
		m.ruudukko(40, 4, func(a: float, b: float) -> Vector3:
			var p := seina_piste(sivu, a, 0.0)
			var sis := -Vector3(p.x, 0, p.z).normalized()
			var lev := 0.17 + 0.035 * sin(a * 23.0 + sivu * 2.0) + 0.02 * sin(a * 61.0)
			p += sis * lev * b
			p.y = 0.004 + 0.012 * sin(PI * b) * (0.6 + 0.4 * sin(a * 47.0 + sivu)) + 0.004 * sin(a * 90.0 + b * 5.0)
			return p,
			func(a: float, b: float, _p: Vector3) -> Array: return [Vector2(a * LEV + sivu * 2.3, 0.9 + 0.2 * b), 0.2,
				Color(0.45 + 0.3 * sin(a * 47.0 + sivu), 0.0, 0.75, 0.4)], Vector3(0, 3, 0))
	m.solmu(t, "Maalieve", kangas(VARI))


## Paikka katossa (c = keskikohta (x, z), koko, kierto): kangas seuraa katon pintaa irti-etäisyydellä sisäpuolella.
static func _kattopaikka(l: Liina, c: Vector2, koko: Vector2, kierto: float, irti: float, savy: float, noki := 0.0) -> void:
	l.ruudukko(8, 8, func(a: float, b: float) -> Vector3:
		var q := c + (Vector2(a - 0.5, b - 0.5) * koko).rotated(kierto)
		return Vector3(q.x, katto_y(q.x, q.y) - irti, q.y),
		func(a: float, b: float, _p: Vector3) -> Array: return [Vector2(a * koko.x, b * koko.y) + c * 3.0,
			minf(minf(a, 1.0 - a) * koko.x, minf(b, 1.0 - b) * koko.y), Color(0.85, noki, 0.0, savy)], Vector3(0, 0.9, 0))


## Vahvikkeet ja paikat: piipun vaalea paneeli ja maastokankainen paikka läpiviennissä, kulmavahvikkeet ja kipinöiden polttamat paikat.
static func _paikat(t: Node3D, piippu: Vector2, sisus: Vector3) -> void:
	var vaalea := Liina.new()
	vaalea.ruudukko(12, 14, func(a: float, b: float) -> Vector3: return katto_piste(0, lerpf(0.02, 0.98, a), lerpf(0.46, 0.965, b)) - Vector3(0, 0.004, 0),
		func(a: float, b: float, _p: Vector3) -> Array:
			var lev := LEV * (1.0 - lerpf(0.46, 0.965, b))
			return [Vector2((a - 0.5) * lev, 0.505 * LAPE * b), minf(minf(a, 1.0 - a) * lev, minf(b, 1.0 - b) * 0.505 * LAPE), Color(0.9, 0.12 + 0.5 * b * b, 0.0, 0.7)], sisus)
	vaalea.solmu(t, "Piippupaneeli", kangas(Color(0.55, 0.57, 0.49)))
	var tumma := Liina.new()
	_kattopaikka(tumma, piippu + Vector2(0.0, 0.03), Vector2(0.36, 0.34), 0.1, 0.008, 0.5, 0.35)
	for q: Array in [[Vector2(0.72, 0.88), 0.11, 0.4], [Vector2(-0.95, 0.42), 0.09, 1.1], [Vector2(-0.4, -0.98), 0.13, 0.2], [Vector2(0.88, -0.62), 0.08, 0.9],
			[Vector2(1.25, 0.1), 0.1, 0.0], [Vector2(-1.3, -0.75), 0.12, 0.6], [Vector2(0.2, -1.55), 0.07, 0.3], [Vector2(-0.55, 1.2), 0.08, 1.3]]:
		_kattopaikka(tumma, q[0], Vector2(q[1], float(q[1]) * 0.85), q[2], 0.004, 0.2 + 0.09 * float(q[1]) * 10.0)
	# Kulmavahvikkeet räystäällä: kolmio seinässä ja katossa sauman molemmin puolin.
	for i in N:
		for puoli in 2:
			var sivu: int = (i + N - 1) % N if puoli == 0 else i
			var u_f := func(a: float, k: float) -> float: return (1.0 - 0.115 * a * k) if puoli == 0 else (0.115 * a * k)
			if sivu != 0 or i > 1 or true:
				tumma.ruudukko(6, 6, func(a: float, b: float) -> Vector3:
					var p := seina_piste(sivu, u_f.call(a, 1.0 - 0.75 * b), 1.0 - 0.2 * b)
					return p - Vector3(p.x, 0, p.z).normalized() * 0.004,
					func(a: float, b: float, _p: Vector3) -> Array: return [Vector2(a * 0.2, b * 0.2) + Vector2(i, puoli), minf((1.0 - a), 1.0 - b) * 0.2, Color(0.8, 0.0, 0.1, 0.3)], sisus)
				tumma.ruudukko(6, 6, func(a: float, b: float) -> Vector3: return katto_piste(sivu, u_f.call(a, 1.0 - 0.75 * b), 0.09 * b) - Vector3(0, 0.004, 0),
					func(a: float, b: float, _p: Vector3) -> Array: return [Vector2(a * 0.2, b * 0.25) + Vector2(i, puoli + 3), minf((1.0 - a), 1.0 - b) * 0.2, Color(0.8, 0.0, 0.05, 0.3)], sisus)
	tumma.solmu(t, "Paikat", kangas(TUMMA))
	# Läpiviennin teräsrengas ruuveineen ja huipun nahkavahvike.
	var m := Muoto.new()
	var kohta := Vector3(piippu.x, katto_y(piippu.x, piippu.y) - 0.012, piippu.y)
	var nrm := Vector3(piippu.x, 0, piippu.y).normalized() * (H - SEINA) + Vector3(0, APO, 0)
	nrm = nrm.normalized()
	var teras := K.rosteri(Color(0.46, 0.46, 0.45))
	m.sorvi(kohta, nrm, [Vector2(0.066, 0.014), Vector2(0.066, -0.006), Vector2(0.074, -0.010), Vector2(0.112, -0.008), Vector2(0.116, 0.0), Vector2(0.112, 0.008), Vector2(0.066, 0.014)], teras, 32)
	var x := nrm.cross(Vector3.FORWARD).normalized()
	var y := nrm.cross(x)
	for k in 8:
		var a := TAU * k / 8.0
		var q := kohta + (x * cos(a) + y * sin(a)) * 0.094 - nrm * 0.008
		m.tanko(q, q - nrm * 0.005, 0.006, K.rosteri(Color(0.3, 0.3, 0.3)), 0.005, 6)
	var na := Varusteet.nahka(Color(0.2, 0.12, 0.07))
	m.sorvi(Vector3(0, H - 0.23, 0), Vector3.UP, [Vector2(0.20, 0.0), Vector2(0.075, 0.115), Vector2(0.05, 0.16), Vector2(0.046, 0.12), Vector2(0.07, 0.10), Vector2(0.196, -0.006), Vector2(0.20, 0.0)], na, 24)
	m.solmu(t, "Lapivienti")


## Ovi sivulla 0: kaksi päällekkäistä lievettä syvin laskoksin, räystään alle rullattu ovipeite siteineen ja sulkunauhat.
static func _ovi(t: Node3D) -> void:
	var sisus := Vector3(0, 0.9, 0)
	var l := Liina.new()
	for s: float in [-1.0, 1.0]:
		var puoli: float = s
		var laskos := func(a: float) -> float: return sin(a * 33.0 + puoli * 1.3 + 0.9 * sin(a * 9.0)) * 0.6 + sin(a * 71.0 + puoli) * 0.3
		l.ruudukko(40, 10, func(a: float, b: float) -> Vector3:
			# a 0 = ulkoreuna kiinni seinässä, 1 = vapaa reuna 10 cm oven keskiviivan yli.
			var xx := puoli * lerpf(OVI + 0.03, -0.10, a)
			var p := seina_piste(0, 0.5 + xx / LEV, b)
			var alas := pow(1.0 - b, 0.55)
			p.z -= 0.022 + (0.016 if puoli > 0.0 else 0.0) * smoothstep(0.4, 0.9, a) + (0.030 + 0.030 * (laskos.call(a) as float)) * alas * smoothstep(0.0, 0.12, a)
			p.y = maxf(p.y, 0.012 + 0.012 * absf(laskos.call(a)))
			return p,
			func(a: float, b: float, _p: Vector3) -> Array: return [Vector2(a * 0.66 + puoli * 3.0, SEINA * b), minf(a, 1.0 - a) * 0.66 - 0.012,
				Color(clampf(0.55 + 0.5 * (laskos.call(a) as float), 0, 1), 0.0, 1.0 - smoothstep(0.0, 0.4, SEINA * b), 0.35 + 0.2 * puoli)], sisus)
	l.solmu(t, "Ovikangas", kangas(Color(0.36, 0.39, 0.27), 0.0, 0.05))
	# Rullattu ovipeite räystään alla: epätasainen rulla ja kolme sidenauhaa.
	var m := Muoto.new()
	var renkaat := []
	for k in 25:
		var a := k / 24.0
		var xx := lerpf(-OVI - 0.06, OVI + 0.06, a)
		var side := 1.0
		for sk: float in [-0.42, 0.0, 0.42]:
			side = minf(side, 0.72 + 0.28 * smoothstep(0.0, 0.07, absf(xx - sk)))
		var rr := (0.046 + 0.006 * sin(a * 29.0) + 0.004 * sin(a * 53.0)) * side * (0.75 + 0.25 * sin(PI * clampf(a * 1.02, 0, 1)))
		var q := Muoto.soikio(Vector3(xx, SEINA - 0.045 - 0.012 * sin(PI * a), APO - 0.055), Vector3(0, 0, rr * 0.85), Vector3(0, rr * 1.15, 0), 18, 2.2)
		for w in q.size():
			q[w] += Vector3(0, 0.004, 0.004) * sin(w * 2.1 + a * 17.0)
		renkaat.append(q)
	m.loft(renkaat, _aine(Color(0.33, 0.36, 0.25)), true, 60.0)
	var nauha := _aine(HIHNA)
	for sk: float in [-0.42, 0.0, 0.42]:
		var c := Vector3(sk, SEINA - 0.052, APO - 0.055)
		var lenkki := []
		for k in 12:
			var a := TAU * k / 12.0
			lenkki.append(c + Vector3(0.004 * sin(a * 2.0), cos(a) * 0.043, sin(a) * 0.036))
		m.putki(lenkki, 0.005, nauha, 6, 2, true)
		for s: float in [-1.0, 1.0]:  # solmun päät roikkuvat
			m.putki([c + Vector3(0, -0.03, -0.034), c + Vector3(s * 0.02, -0.07, -0.045), c + Vector3(s * 0.028, -0.15 - 0.03 * s, -0.04)], 0.0035, nauha, 5, 3)
	# Sulkunauhat liepeiden reunassa: neljä paria rusettisolmulla.
	for k in 4:
		var c := Vector3(0.03, 0.18 + k * 0.21, APO - 0.115 + 0.01 * k)
		m.tanko(c + Vector3(-0.012, 0, 0.004), c + Vector3(0.012, 0, 0.004), 0.007, nauha, -1.0, 8)
		for s: float in [-1.0, 1.0]:
			m.putki([c, c + Vector3(s * 0.045, 0.016, -0.004), c + Vector3(s * 0.05, -0.012, -0.002), c], 0.0032, nauha, 5, 3)
			m.putki([c, c + Vector3(s * 0.02, -0.04, -0.004), c + Vector3(s * 0.03, -0.09, 0.0)], 0.0032, nauha, 5, 3)
	m.solmu(t, "Ovirulla")


## Salot: kahdeksan seinäsalkoa kulmissa ja kaksiosainen keskisalko (teräsholkki, naulat, huippulevy).
static func _salot(t: Node3D) -> void:
	var puu := K.puu(SALKO, 1, 0.75)
	var m := Muoto.new()
	var rauta := K.rosteri(Color(0.28, 0.27, 0.26))
	for i in N:
		var d := kulma(i) * (R * 0.978)
		m.sorvi(Vector3(d.x, 0.0, d.z), Vector3.UP, [Vector2(0.0, 0.0), Vector2(0.024, 0.0), Vector2(0.027, 0.02), Vector2(0.026, SEINA - 0.06), Vector2(0.021, SEINA - 0.035), Vector2(0.0, SEINA - 0.035)], puu, 14)
		m.tanko(Vector3(d.x, SEINA - 0.10, d.z), Vector3(d.x, SEINA - 0.04, d.z), 0.028, rauta, 0.027, 14)
		m.tanko(Vector3(d.x, SEINA - 0.05, d.z), Vector3(d.x, SEINA + 0.01, d.z), 0.005, rauta, -1.0, 6)
	# Keskisalko: pelin mitta (säde 0,045–0,05) ennallaan, jatkosholkki silmien korkeuden alapuolella.
	m.sorvi(Vector3.ZERO, Vector3.UP, [Vector2(0.0, 0.0), Vector2(0.049, 0.0), Vector2(0.050, 0.03), Vector2(0.0475, 1.30), Vector2(0.0475, 1.31)], puu, 20)
	m.sorvi(Vector3.ZERO, Vector3.UP, [Vector2(0.0465, 1.52), Vector2(0.0455, 2.60), Vector2(0.044, H - 0.05), Vector2(0.0, H - 0.05)], puu, 20)
	m.sorvi(Vector3(0, 1.30, 0), Vector3.UP, [Vector2(0.047, 0.0), Vector2(0.0515, 0.0), Vector2(0.0525, 0.008), Vector2(0.0515, 0.016), Vector2(0.0515, 0.206), Vector2(0.0525, 0.214), Vector2(0.0515, 0.222), Vector2(0.046, 0.222)], rauta, 24)
	for k in 4:
		var a := 0.4 + k * PI / 2.0
		var d := Vector3(sin(a), 0, cos(a))
		for yy: float in [1.35, 1.475]:
			m.tanko(d * 0.050 + Vector3(0, yy, 0), d * 0.056 + Vector3(0, yy, 0), 0.006, rauta, 0.004, 8)
	m.tanko(Vector3(0, H - 0.055, 0), Vector3(0, H - 0.04, 0), 0.075, rauta, -1.0, 20)
	# Naulat ja koukut varusteille.
	for q: Array in [[0.3, 1.86], [2.0, 1.90], [3.4, 1.84], [4.6, 1.92], [5.3, 1.2]]:
		var d := Vector3(sin(q[0]), 0, cos(q[0]))
		m.putki([d * 0.042 + Vector3(0, q[1], 0), d * 0.075 + Vector3(0, q[1], 0), d * 0.088 + Vector3(0, float(q[1]) + 0.012, 0)], 0.0028, rauta, 6, 2)
	# Räystään sisäpuolinen naru lenkkeineen: sitoo seinäsalkojen päät.
	var naru := _aine(NARU)
	for i in N:
		var a := kulma(i) * (R * 0.965)
		var b := kulma(i + 1) * (R * 0.965)
		var pts := []
		for k in 7:
			var f := k / 6.0
			pts.append(a.lerp(b, f) + Vector3(0, SEINA - 0.075 - 0.035 * sin(PI * f), 0))
		m.putki(pts, 0.0035, naru, 5, 1)
		m.sorvi(Vector3(a.x, SEINA - 0.085, a.z) * Vector3(1.013, 1, 1.013), Vector3.UP, [Vector2(0.026, 0.0), Vector2(0.032, 0.002), Vector2(0.032, 0.018), Vector2(0.026, 0.02)], naru, 12)
	m.solmu(t, "Salot")


# --- Maapohja -------------------------------------------------------------------------------------------------------

static func _maa(t: Node3D) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var renkaita := 26
	var sek := 56
	var piste := func(k: int, i: int) -> Vector3:
		var r := 2.72 * pow(float(k) / renkaita, 0.85)
		var a := TAU * i / sek
		var x := sin(a) * r
		var z := cos(a) * r
		# Kaikki epätasaisuus nollan alapuolella: kalusteiden ja hahmojen taso y = 0 pysyy.
		return Vector3(x, -0.007 - 0.004 * sin(x * 5.1 + 1.0) * cos(z * 4.3) - 0.003 * sin(x * 13.0 + z * 9.0), z)
	for k in renkaita:
		for i in sek:
			for q: Array in [[k, i], [k + 1, i + 1], [k + 1, i], [k, i], [k, i + 1], [k + 1, i + 1]]:
				st.set_smooth_group(0)
				st.add_vertex(piste.call(q[0], q[1] % sek))
	st.index()
	st.generate_normals()
	var mi := MeshInstance3D.new()
	mi.name = "Maapohja"
	mi.mesh = st.commit()
	var m := ShaderMaterial.new()
	m.shader = MAA
	mi.material_override = m
	t.add_child(mi)


## Kuusenhavu (tyvi origossa, kärki +Z, pituus l): ranka, sivuoksat ja neulaskampa, enintään 2 cm korkea.
static func havu(l: float, siemen: int) -> ArrayMesh:
	var rng := RandomNumberGenerator.new()
	rng.seed = siemen * 131 + 7
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var oksa := func(a: Vector3, b: Vector3, paks: float, neula: float) -> void:
		var d := (b - a).normalized()
		var s := Vector3(d.z, 0, -d.x)
		var ruskea := Color(0.30, 0.20, 0.12)
		for sx: float in [-1.0, 1.0]:  # ranka: kaksi viistoa kaistaletta
			st.set_normal(Vector3(s.x * sx * 0.5, 0.86, s.z * sx * 0.5))
			st.set_color(ruskea)
			for v: Vector3 in ([a + s * sx * paks, a + Vector3(0, paks, 0), b + Vector3(0, paks * 0.4, 0)] if sx > 0.0 else [a + Vector3(0, paks, 0), a + s * sx * paks, b + Vector3(0, paks * 0.4, 0)]):
				st.add_vertex(v)
		var n := int(a.distance_to(b) / 0.0075)
		for k in n:
			for sx: float in [-1.0, 1.0]:
				var f := (k + 0.5 * rng.randf()) / n
				var p := a.lerp(b, f) + Vector3(0, paks * 0.5, 0)
				var suunta := (s * sx + d * rng.randf_range(0.5, 0.95) + Vector3(0, rng.randf_range(-0.12, 0.3), 0)).normalized()
				var c := Color(0.13, 0.24, 0.10).lerp(Color(0.26, 0.38, 0.15), rng.randf()) if rng.randf() > 0.08 else Color(0.42, 0.30, 0.15)
				var kk := p + suunta * neula * rng.randf_range(0.75, 1.1) * (1.0 - 0.35 * f)
				var w := d * 0.0014
				st.set_normal((Vector3.UP + suunta * 0.4).normalized())
				st.set_color(c.darkened(0.25))
				st.add_vertex(p - w)
				st.set_color(c.darkened(0.25))
				st.add_vertex(p + w)
				st.set_color(c.lightened(0.05))
				st.add_vertex(kk)
	var ka := func(f: float) -> Vector3: return Vector3(0.02 * sin(f * 3.0 + siemen), 0.004 + 0.006 * sin(PI * f), l * f)
	for k in 5:
		oksa.call(ka.call(k / 5.0), ka.call((k + 1) / 5.0), 0.0035 * (1.0 - 0.15 * k), 0.016)
	for k in 9:
		var f := 0.10 + 0.085 * k
		var pit := l * lerpf(0.40, 0.12, f) * rng.randf_range(0.85, 1.15)
		var s := -1.0 if k % 2 == 0 else 1.0
		var a: Vector3 = ka.call(f)
		oksa.call(a, a + Vector3(s * pit * 0.78, rng.randf_range(-0.003, 0.004), pit * 0.62), 0.0022, 0.013)
	return st.commit()


static func _havut(t: Node3D, nukkujat: Array) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 314
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.vertex_color_is_srgb = true
	mat.roughness = 0.9
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	var paikat: Array = [[], [], []]
	for k in 520:
		var a := deg_to_rad(rng.randf_range(72.0, 298.0))
		var r := sqrt(rng.randf_range(0.75, 5.1))
		var p := Vector2(sin(a), cos(a)) * r
		# Makuualustojen keskikohdat jäävät tyhjiksi: siellä havua ei näkyisi.
		var peitossa := false
		for deg: float in nukkujat:
			var d := Vector2(sin(deg_to_rad(deg)), cos(deg_to_rad(deg)))
			if absf(p.dot(Vector2(d.y, -d.x))) < 0.17 and p.dot(d) > 0.75:
				peitossa = true
		if peitossa:
			continue
		# Tyvet kohti seinää, latvat keskelle limittäin, kuten havualusta ladotaan.
		var kierto := atan2(-p.x, -p.y) + rng.randf_range(-0.8, 0.8)
		var kork := 0.0 + 0.007 * rng.randf()
		(paikat[k % 3] as Array).append(Transform3D(Basis(Vector3.UP, kierto) * Basis.from_scale(Vector3.ONE * rng.randf_range(0.8, 1.15)), Vector3(p.x, kork, p.y)))
	for k in 3:
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = havu(0.42 + 0.05 * k, k + 1)
		mm.instance_count = (paikat[k] as Array).size()
		for i in mm.instance_count:
			mm.set_instance_transform(i, paikat[k][i])
		var mi := MultiMeshInstance3D.new()
		mi.name = "Havut%d" % k
		mi.multimesh = mm
		mi.material_override = mat
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		t.add_child(mi)


# --- Kuivumassa olevat varusteet ------------------------------------------------------------------------------------

## Kuivausnarut keskisalon naulasta lappeen saumoihin; hormi (z 0,26) jää narujen eteen vapaaksi.
static func _narut(t: Node3D) -> void:
	var m := Muoto.new()
	var naru := _aine(NARU)
	var poika := K.puu(Color(0.72, 0.58, 0.38), 1, 0.8)
	for s: float in [-1.0, 1.0]:
		var a := Vector3(s * 0.06, 1.93, -0.03)
		var b := Vector3(s * 1.42, 0.0, -0.40)
		b.y = katto_y(b.x, b.z) - 0.02
		var kohta := func(f: float) -> Vector3: return a.lerp(b, f) - Vector3(0, 0.055 * sin(PI * f), 0)
		var pts := []
		for k in 13:
			pts.append(kohta.call(k / 12.0))
		m.putki(pts, 0.003, naru, 6, 1)
		m.sorvi(a, b - a, [Vector2(0.0, -0.004), Vector2(0.008, 0.0), Vector2(0.008, 0.012), Vector2(0.0, 0.016)], naru, 8)
		var suunta := Vector3(b.x - a.x, 0, b.z - a.z).normalized()
		var tavarat := [[0.30, "sukka", Color(0.40, 0.40, 0.37)], [0.42, "sukka", Color(0.42, 0.41, 0.38)], [0.66, "jalkarätti", Color(0.70, 0.67, 0.57)]] if s < 0.0 \
			else [[0.28, "jalkarätti", Color(0.66, 0.64, 0.55)], [0.56, "sukka", Color(0.27, 0.30, 0.22)], [0.67, "sukka", Color(0.28, 0.31, 0.22)], [0.85, "kinnas", Color(0.30, 0.31, 0.23)]]
		for q: Array in tavarat:
			var p: Vector3 = kohta.call(q[0])
			var ka := Transform3D(Basis(suunta, Vector3.UP, suunta.cross(Vector3.UP)), p)
			m.tf = ka
			match q[1]:
				"sukka":
					_sukka(m, _aine(q[2]))
				"kinnas":
					_kinnas(m, _aine(q[2]))
				_:
					_ratti(m, _aine(q[2]), 0.23, 0.30 + 0.03 * s)
			for px: float in ([-0.03, 0.03] if q[1] != "jalkarätti" else [-0.09, 0.09]):  # pyykkipojat
				m.tanko(Vector3(px, 0.022, 0), Vector3(px, -0.035, 0), 0.0055, poika, 0.007, 6)
			m.tf = Transform3D.IDENTITY
	m.solmu(t, "Kuivausnarut").set_meta("pehmea", true)


## Villasukka varresta riippumassa: litteä putki, kantapää ja terä, +X = kärjen suunta.
static func _sukka(m: Muoto, mat: Material) -> void:
	var r := []
	for q: Array in [[0.0, 0.004, 0.046, 0.013, 0.0], [0.0, -0.03, 0.046, 0.015, 0.0], [0.0, -0.12, 0.042, 0.014, 0.0], [0.002, -0.20, 0.041, 0.016, 0.1], [0.010, -0.245, 0.046, 0.018, 0.6], [0.045, -0.275, 0.044, 0.018, 1.1],
			[0.095, -0.300, 0.038, 0.016, 1.15], [0.145, -0.322, 0.032, 0.013, 1.15], [0.168, -0.332, 0.015, 0.008, 1.15]]:
		var a: float = q[4]
		r.append(Muoto.soikio(Vector3(q[0], q[1], 0), Vector3(cos(a), sin(a), 0) * float(q[2]), Vector3(0, 0, q[3]), 16, 2.4))
	m.loft(r, mat, true, 60.0)
	var suu := []
	for y: float in [0.006, -0.022]:
		suu.append(Muoto.soikio(Vector3(0, y, 0), Vector3(0.049, 0, 0), Vector3(0, 0, 0.0155), 16, 2.4))
	m.loft(suu, _aine(Color(0.78, 0.75, 0.66)), true, 60.0)


## Rukkanen peukaloineen, varresta riippumassa.
static func _kinnas(m: Muoto, mat: Material) -> void:
	var r := []
	for q: Array in [[0.0, 0.050, 0.016], [-0.06, 0.048, 0.017], [-0.10, 0.044, 0.018], [-0.15, 0.053, 0.021], [-0.21, 0.052, 0.020], [-0.25, 0.042, 0.016], [-0.268, 0.020, 0.008]]:
		r.append(Muoto.soikio(Vector3(0, q[0], 0), Vector3(q[1], 0, 0), Vector3(0, 0, q[2]), 16, 2.5))
	m.loft(r, mat, true, 60.0)
	m.loft([Muoto.soikio(Vector3(0.035, -0.125, 0), Vector3(0.012, -0.020, 0), Vector3(0, 0, 0.015), 12), Muoto.soikio(Vector3(0.066, -0.150, 0), Vector3(0.012, -0.018, 0), Vector3(0, 0, 0.015), 12),
		Muoto.soikio(Vector3(0.084, -0.180, 0), Vector3(0.014, -0.008, 0), Vector3(0, 0, 0.012), 12), Muoto.soikio(Vector3(0.088, -0.198, 0), Vector3(0.006, -0.002, 0), Vector3(0, 0, 0.005), 12)], mat, true, 60.0)


## Jalkarätti taitettuna narun yli: aaltoileva kaksinkertainen kangas.
static func _ratti(m: Muoto, mat: Material, lev: float, kork: float) -> void:
	var r := []
	for k in 15:
		var x := lerpf(-lev / 2.0, lev / 2.0, k / 14.0)
		var ulko := PackedVector3Array()
		var sisa := PackedVector3Array()
		for j in 9:
			var f := j / 8.0
			var h := lerpf(-kork * (0.92 + 0.08 * sin(k * 0.9)), 0.004, f)
			var aalto := 0.012 * sin(x * 52.0 + f * 1.3) * (1.0 - f)
			ulko.append(Vector3(x * (1.0 - 0.06 * (1.0 - f)), h, aalto + 0.006 + 0.004 * (1.0 - f)))
			sisa.append(Vector3(x * (1.0 - 0.06 * (1.0 - f)), h * 0.86 if j < 8 else h, aalto - 0.004 - 0.006 * (1.0 - f)))
		sisa.reverse()
		ulko.append_array(sisa)
		r.append(ulko)
	m.loft(r, mat, false, 60.0)


## Lyhty keskisalon koukussa (origo lyhdyn keskellä): taitettava kynttilälyhty, lasien sisällä palava kynttilä. Valo on pelin koodissa.
static func lyhty(p: Node3D) -> void:
	var m := Muoto.new()
	var pelti := K.rosteri(Color(0.24, 0.25, 0.20))
	var messinki := K.rosteri(Color(0.55, 0.45, 0.22))
	var w := 0.047
	for y: Array in [[-0.088, -0.070], [0.066, 0.076]]:
		var r := []
		for q: Array in [[y[0], 0.0], [y[0], w + 0.006], [y[1], w + 0.006], [y[1], w - 0.008]]:
			r.append(Muoto.soikio(Vector3(0, q[0], 0), Vector3(maxf(q[1], 0.001), 0, 0), Vector3(0, 0, maxf(q[1], 0.001)), 24, 9.0))
		m.loft(r, pelti)
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			m.tanko(Vector3(sx * w, -0.075, sz * w), Vector3(sx * w, 0.070, sz * w), 0.0035, pelti, -1.0, 8)
	# Lakki: tuuletusraollinen kartio ja sanka koukkuun.
	m.sorvi(Vector3(0, 0.076, 0), Vector3.UP, [Vector2(0.044, 0.0), Vector2(0.024, 0.022), Vector2(0.022, 0.036), Vector2(0.034, 0.038), Vector2(0.030, 0.046), Vector2(0.0, 0.052)], pelti, 24)
	var sanka := []
	for k in 11:
		var a := PI * k / 10.0
		sanka.append(Vector3(0.045 * cos(a), 0.085 + 0.085 * sin(a), 0))
	m.putki(sanka, 0.0018, messinki, 6, 2)
	m.tanko(Vector3(0, -0.070, 0), Vector3(0, -0.015, 0), 0.0115, _aine(Color(0.93, 0.90, 0.78), 0.9), 0.0105, 14)
	m.tanko(Vector3(0, -0.070, 0), Vector3(0, -0.062, 0), 0.020, messinki, 0.018, 16)
	m.tanko(Vector3(0, -0.015, 0), Vector3(0, -0.006, 0), 0.001, _aine(Color(0.05, 0.05, 0.05)), -1.0, 5)
	m.solmu(p, "Lyhty")
	var liekki := Muoto.new()
	liekki.sorvi(Vector3(0, -0.010, 0), Vector3.UP, [Vector2(0.0, 0.0), Vector2(0.0052, 0.007), Vector2(0.0048, 0.014), Vector2(0.0022, 0.026), Vector2(0.0, 0.034)], K.hehku(Color(1.0, 0.86, 0.5), 3.0), 12)
	liekki.solmu(p, "Liekki")
	var lasi := StandardMaterial3D.new()  # lämpimänä hohtava, hieman nokinen lasi
	lasi.albedo_color = Color(1.0, 0.72, 0.36, 0.30)
	lasi.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	lasi.emission_enabled = true
	lasi.emission = Color(1.0, 0.62, 0.24)
	lasi.emission_energy_multiplier = 0.55
	lasi.roughness = 0.15
	lasi.cull_mode = BaseMaterial3D.CULL_DISABLED
	for k in 4:
		var mi := S.osa(p, B.boxm(Vector3(0.086, 0.134, 0.0015)), Vector3(sin(k * PI / 2.0), 0, cos(k * PI / 2.0)) * w, lasi, Vector3(0, 90.0 * k, 0))
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


# --- Varusteet seinustalla ------------------------------------------------------------------------------------------

## Nauha (hihna) pisteiden kautta: lev = leveys x:n suunnassa, paksuus 4 mm.
static func _hihna(m: Muoto, pts: Array, lev: float, mat: Material) -> void:
	var p := Muoto.kaari(pts, 4)
	var r := []
	for i in p.size():
		var ta := (p[mini(i + 1, p.size() - 1)] - p[maxi(i - 1, 0)]).normalized()
		r.append(Muoto.soikio(p[i], Vector3(lev * 0.5, 0, 0), ta.cross(Vector3.RIGHT).normalized() * 0.002, 10, 6.0))
	m.loft(r, mat, true, 60.0)


## Kenttäreppu (origo pohjassa, etupuoli +Z, 0,38 x 0,46 x 0,26 m): vihreä kangas, läppä, kolme taskua, nauhahihnat solkineen ja
## läpän alle kiristetty sadeviittarulla.
static func kenttareppu() -> ArrayMesh:
	var m := Muoto.new()
	var c := Color(0.27, 0.31, 0.20)
	var ka := _aine(c)
	var la := _aine(c.darkened(0.12))
	var hi := _aine(HIHNA)
	var so := K.rosteri(Color(0.36, 0.37, 0.33))
	var s := func(y: float, z: float, lev: float, syv: float) -> PackedVector3Array:
		var r := Muoto.soikio(Vector3(0, y, z), Vector3(lev, 0, 0), Vector3(0, 0, syv), 36, 3.4)
		for i in r.size():
			var a := TAU * i / r.size()
			r[i] += Vector3(cos(a), 0, sin(a)) * 0.007 * sin(a * 4.0 + y * 23.0) * smoothstep(0.0, 0.06, y)
		return r
	m.loft([s.call(0.0, 0.0, 0.140, 0.080), s.call(0.012, 0.0, 0.168, 0.100), s.call(0.07, 0.004, 0.184, 0.116), s.call(0.18, 0.006, 0.188, 0.122), s.call(0.29, 0.002, 0.180, 0.114),
		s.call(0.37, -0.008, 0.160, 0.092), s.call(0.41, -0.012, 0.130, 0.066)], ka)
	var rl := []
	var lappa := [[Vector3(0, 0.33, -0.118), 0.130], [Vector3(0, 0.41, -0.096), 0.150], [Vector3(0, 0.444, -0.022), 0.162], [Vector3(0, 0.434, 0.056), 0.166], [Vector3(0, 0.38, 0.113), 0.166], [Vector3(0, 0.30, 0.131), 0.160], [Vector3(0, 0.255, 0.135), 0.150]]
	for i in lappa.size():
		var ta: Vector3 = (lappa[mini(i + 1, lappa.size() - 1)][0] - lappa[maxi(i - 1, 0)][0]).normalized()
		rl.append(Muoto.soikio(lappa[i][0], Vector3(lappa[i][1], 0, 0), ta.cross(Vector3.RIGHT).normalized() * 0.006, 20, 5.0))
	m.loft(rl, la, true, 60.0)
	# Taskut: edessä yksi leveä, kyljissä kaksi pystyä läppineen.
	var tasku := func(o: Vector3, ex: Vector3, ez: Vector3, w: float, h: float) -> void:
		var r := []
		for q: Array in [[0.0, 0.86, 0.6], [0.014, 1.0, 0.95], [h * 0.6, 1.0, 1.05], [h, 0.92, 0.6]]:
			r.append(Muoto.soikio(o + Vector3(0, q[0], 0), ex * w * float(q[1]), ez * 0.036 * float(q[2]), 20, 3.4))
		m.loft(r, ka)
		m.loft([Muoto.soikio(o + Vector3(0, h + 0.008, 0), ex * w * 0.98, ez * 0.016, 16, 4.0), Muoto.soikio(o + Vector3(0, h - 0.006, 0) + ez * 0.028, ex * w * 1.03, ez * 0.012, 16, 4.0),
			Muoto.soikio(o + Vector3(0, h * 0.62, 0) + ez * 0.040, ex * w * 0.98, ez * 0.004, 16, 4.0)], la, true, 60.0)
	tasku.call(Vector3(0, 0.035, 0.122), Vector3.RIGHT, Vector3.BACK, 0.115, 0.15)
	for sx: float in [-1.0, 1.0]:
		tasku.call(Vector3(sx * 0.186, 0.035, 0.0), Vector3(0, 0, -sx), Vector3(sx, 0, 0), 0.072, 0.21)
	for x: float in [-0.095, 0.095]:
		_hihna(m, [Vector3(x, 0.438, -0.03), Vector3(x, 0.446, 0.054), Vector3(x, 0.388, 0.121), Vector3(x, 0.30, 0.139), Vector3(x, 0.225, 0.140), Vector3(x, 0.165, 0.128)], 0.026, hi)
		m.putki([Vector3(x - 0.019, 0.232, 0.145), Vector3(x - 0.019, 0.262, 0.146), Vector3(x + 0.019, 0.262, 0.146), Vector3(x + 0.019, 0.232, 0.145)], 0.0022, so, 6, 1, true)
	# Rullattu sadeviitta läpän päällä ja sen kiristysnauhat.
	var ru := []
	for k in 9:
		var x := lerpf(-0.2, 0.2, k / 8.0)
		ru.append(Muoto.soikio(Vector3(x, 0.493 - 0.008 * absf(x) * 5.0, -0.02), Vector3(0, 0, 0.056 - 0.008 * float(k % 2)), Vector3(0, 0.052 - 0.006 * float(k % 2), 0), 18, 2.1))
	m.loft(ru, _aine(Color(0.22, 0.25, 0.17)), true, 60.0)
	for x: float in [-0.095, 0.095]:
		var l := []
		for k in 10:
			var a := TAU * k / 10.0
			l.append(Vector3(x, 0.49 + 0.057 * cos(a), -0.02 + 0.060 * sin(a)))
		m.putki(l, 0.0045, hi, 6, 2, true)
	return m.verkko()


## Maihari (origo pohjassa jalkaterän keskellä, kärki +Z, 0,30 m): musta nahka, uritettu pohja, nauhat ja tumma suu. sx = puoli.
static func maihari(sx: float) -> ArrayMesh:
	var m := Muoto.new()
	var na := Varusteet.nahka(Color(0.075, 0.066, 0.060))
	var pohja := _aine(Color(0.045, 0.045, 0.045))
	var jalka := func(z: float) -> float: return 0.034 + 0.015 * smoothstep(-0.03, 0.06, z) - 0.022 * smoothstep(0.10, 0.155, z)
	m.levy(Muoto.pyorista([Vector2(-0.142, 0.0), Vector2(-0.060, 0.0), Vector2(-0.056, 0.007), Vector2(-0.028, 0.007), Vector2(-0.022, 0.0), Vector2(0.130, 0.0), Vector2(0.152, 0.012), Vector2(0.152, 0.026), Vector2(-0.142, 0.026)], 0.003, 2),
		func(p: Vector2) -> float: return (jalka.call(p.x) as float) + 0.004, 0.003, pohja)
	var osat := []
	# Renkaat varresta kärkeen: [z, y, säde z-y-tasossa ylös/alas, puolileveys, kallistus]; varsi pystyssä, terä vaakaan.
	for q: Array in [[Vector3(0, 0.236, -0.064), 0.0, 0.055, 0.046], [Vector3(0, 0.200, -0.066), 0.0, 0.055, 0.045], [Vector3(0, 0.150, -0.068), 0.04, 0.055, 0.041], [Vector3(0, 0.110, -0.062), 0.25, 0.062, 0.039],
			[Vector3(0, 0.082, -0.040), 0.75, 0.072, 0.037], [Vector3(0, 0.066, 0.0), 1.25, 0.050, 0.041], [Vector3(0, 0.056, 0.045), 1.45, 0.034, 0.045], [Vector3(0, 0.051, 0.090), 1.5, 0.028, 0.046],
			[Vector3(0, 0.049, 0.122), 1.55, 0.025, 0.038], [Vector3(0, 0.046, 0.146), 1.57, 0.018, 0.022]]:
		var a: float = q[1]
		var eteen := Vector3(0, sin(a), cos(a))  # varressa eteen, terässä ylös
		osat.append(Muoto.soikio(q[0], Vector3(q[3], 0, 0), eteen * float(q[2]), 24, 2.4, -eteen * float(q[2]) * (1.0 if a < 0.5 else 0.72)))
	m.loft(osat, na, true, 60.0)
	# Kantapään alaosa pohjaan asti ja kärkikupin sauma.
	m.loft([Muoto.soikio(Vector3(0, 0.024, -0.088), Vector3(0.036, 0, 0), Vector3(0, 0, 0.052), 20, 2.3), Muoto.soikio(Vector3(0, 0.070, -0.090), Vector3(0.037, 0, 0), Vector3(0, 0, 0.049), 20, 2.3), Muoto.soikio(Vector3(0, 0.115, -0.084), Vector3(0.036, 0, 0), Vector3(0, 0, 0.044), 20, 2.3)], na)
	m.tanko(Vector3(0, 0.2355, -0.064), Vector3(0, 0.2375, -0.064), 0.040, pohja, -1.0, 20)
	m.sorvi(Vector3(0, 0.228, -0.064), Vector3.UP, [Vector2(0.046, 0.0), Vector2(0.051, 0.003), Vector2(0.051, 0.012), Vector2(0.046, 0.014), Vector2(0.040, 0.010)], na, 20)
	var nau := _aine(Color(0.10, 0.095, 0.085))
	for k in 7:
		var f := k / 6.0
		var c := Vector3(0, lerpf(0.098, 0.215, f), lerpf(0.026, -0.008, pow(f, 0.6)))
		m.putki([c + Vector3(-0.022, 0, -0.008), c + Vector3(0, 0.003, 0.002), c + Vector3(0.022, 0.004, -0.008)], 0.0022, nau, 5, 2)
	m.putki([Vector3(0.004, 0.218, -0.004), Vector3(sx * 0.030, 0.196, 0.004), Vector3(sx * 0.046, 0.150, -0.012), Vector3(sx * 0.050, 0.100, -0.010)], 0.002, nau, 5, 4)
	return m.verkko()


## Teräskypärä (origo alareunan keskellä, etu +Z): kupu, kääntyvä reuna, niskan laskeuma ja leukahihna.
static func kypara() -> ArrayMesh:
	var m := Muoto.new()
	var c := Sotilas.OLIVE
	var ma := _aine(c, 0.7)
	var r := []
	for q: Array in [[0.150, 0.004], [0.147, 0.0], [0.138, 0.012], [0.133, 0.040], [0.126, 0.080], [0.108, 0.120], [0.076, 0.148], [0.036, 0.161], [0.001, 0.163]]:
		var kehys := Muoto.soikio(Vector3(0, q[1], 0), Vector3(float(q[0]) * 0.90, 0, 0), Vector3(0, 0, float(q[0]) * 1.06), 36, 2.1)
		for i in kehys.size():  # reuna laskeutuu niskaan ja korville
			kehys[i].y += (0.018 * smoothstep(-0.05, 0.14, kehys[i].z)) * (1.0 - smoothstep(0.0, 0.09, float(q[1])))
		r.append(kehys)
	m.loft(r, ma, false, 60.0)
	var hi := _aine(Color(0.20, 0.17, 0.11))
	m.putki([Vector3(-0.118, 0.02, 0.02), Vector3(-0.10, 0.004, 0.10), Vector3(0.0, 0.010, 0.168), Vector3(0.10, 0.004, 0.10), Vector3(0.118, 0.02, 0.02)], 0.004, hi, 6, 5)
	return m.verkko()


## Kenttäkeittoastia ("pakki"): munuaisen muotoinen alumiiniastia, kansi ja sanka, origo pohjassa.
static func pakki() -> ArrayMesh:
	var m := Muoto.new()
	var al := K.rosteri(Color(0.42, 0.45, 0.36))
	var rengas := func(y: float, k: float) -> PackedVector3Array:
		var q := Muoto.soikio(Vector3(0, y, 0), Vector3(0.082 * k, 0, 0), Vector3(0, 0, 0.052 * k), 32, 2.7)
		for i in q.size():  # munuainen: selkäpuoli painuu sisään
			q[i].z += 0.024 * (1.0 - pow(q[i].x / 0.085, 2.0)) - 0.012
		return q
	m.loft([rengas.call(0.0, 0.92), rengas.call(0.006, 0.99), rengas.call(0.11, 1.0), rengas.call(0.112, 1.03), rengas.call(0.150, 1.03), rengas.call(0.157, 0.96)], al, true, 50.0)
	var sanka := []
	for k in 11:
		var a := PI * k / 10.0
		sanka.append(Vector3(0.088 * cos(a), 0.10 + 0.105 * sin(a), 0.012))
	m.putki(sanka, 0.0024, K.rosteri(Color(0.4, 0.4, 0.4)), 6, 2)
	return m.verkko()


## Kenttäpullo kangaspussissa, musta korkki ja lyhyt olkahihna.
static func kenttapullo() -> ArrayMesh:
	var m := Muoto.new()
	var ka := _aine(Color(0.25, 0.29, 0.18))
	var r := []
	for q: Array in [[0.0, 0.85], [0.008, 1.0], [0.10, 1.02], [0.145, 0.95], [0.165, 0.60]]:
		r.append(Muoto.soikio(Vector3(0, q[0], 0), Vector3(0.062 * float(q[1]), 0, 0), Vector3(0, 0, 0.038 * float(q[1])), 24, 2.4))
	m.loft(r, ka, true, 60.0)
	m.tanko(Vector3(0, 0.16, 0), Vector3(0, 0.178, 0), 0.020, _aine(Color(0.2, 0.22, 0.16)), 0.018, 16)
	m.tanko(Vector3(0, 0.176, 0), Vector3(0, 0.200, 0), 0.019, _aine(Color(0.05, 0.05, 0.05)), -1.0, 16)
	m.putki([Vector3(-0.062, 0.12, 0), Vector3(-0.09, 0.06, 0.03), Vector3(-0.10, 0.008, 0.07), Vector3(-0.02, 0.006, 0.10), Vector3(0.07, 0.007, 0.08), Vector3(0.095, 0.04, 0.04), Vector3(0.062, 0.12, 0)], 0.0045, _aine(HIHNA), 6, 5)
	return m.verkko()


static func _tavara(p: Node3D, verkko: Mesh, paikka: Vector3, kierto := 0.0, kallistus := Vector2.ZERO) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = verkko
	mi.transform = Transform3D(Basis(Vector3.UP, kierto) * Basis.from_euler(Vector3(kallistus.x, 0, kallistus.y)), paikka)
	p.add_child(mi)
	return mi


## Nukkujien varusteet seinäsalkojen juuressa pääpuolella: rynnäkkökivääri salkoa vasten, reppu, kypärä, maiharit ja pakki. Paikat ovat
## salon omassa kehyksessä (+Z teltan keskelle, +X seinää pitkin), nukkujien välissä: vapaata on 0,45 m salon kummallakin puolella.
static func _varusteet(t: Node3D) -> void:
	var reppu := kenttareppu()
	var oikea := maihari(1.0)
	var vasen := maihari(-1.0)
	var kyp := kypara()
	var pak := pakki()
	var pul := kenttapullo()
	for i: int in [2, 3, 4, 5, 6, 7]:
		var d := kulma(i)
		var n := Node3D.new()
		n.name = "Varusteet%d" % i
		n.position = d * (R * 0.978)
		n.rotation.y = atan2(-d.x, -d.z)
		t.add_child(n)
		var s := -1.0 if i % 2 == 0 else 1.0
		if i == 7:  # kipinävuorolaisen paikka laatikon takana: vain kivääri ja reppu
			s = 1.0
		# Kivääri: perä maassa, piippu salkoa vasten.
		var rk := Sotilas.rk62()
		var kallis := 0.115
		rk.basis = Basis(Vector3.FORWARD, -s * 0.05) * Basis(Vector3.RIGHT, -kallis) * Basis(Vector3.UP, PI) * Basis(Vector3.RIGHT, PI / 2.0)
		rk.position = Vector3(-s * 0.02, 0.326, 0.115)
		n.add_child(rk)
		_tavara(n, reppu, Vector3(s * 0.26, 0.004, 0.20), s * 0.12, Vector2(-0.10, 0.0))
		if i == 7:
			continue
		if i % 3 != 1:
			_tavara(n, kyp, Vector3(s * 0.25, 0.535, 0.185), s * 0.5 + 0.3 * i, Vector2(-0.06, 0.05 * s))
		else:
			_tavara(n, kyp, Vector3(s * 0.20, 0.006, 0.60), 0.4 * i)
		# Maiharit siististi vierekkäin, sukat suussa.
		var kk := Vector3(-s * 0.22, 0.004, 0.30)
		var kier := -s * 0.15
		var b := Basis(Vector3.UP, kier)
		_tavara(n, oikea, kk + b * Vector3(0.055, 0, 0), kier + 0.05)
		_tavara(n, vasen, kk + b * Vector3(-0.055, 0, 0.012), kier - 0.06)
		_tavara(n, pak, Vector3(s * 0.07, 0.004, 0.48), 0.7 * i)
		if i % 2 == 0:
			_tavara(n, pul, Vector3(-s * 0.05, 0.006, 0.34), 1.1 * i)


## Oven puoli oikealla: kirves pölkyssä, pokasaha, vesikanisteri ja lastuja. Paikat halkopinon ja seinän välissä.
static func _etupuoli(t: Node3D) -> void:
	var m := Muoto.new()
	var poy := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 0.135
	cm.bottom_radius = 0.14
	cm.height = 0.27
	cm.radial_segments = 28
	poy.mesh = cm
	poy.material_override = Puupinta.koivu(0.135, 41)
	poy.position = Vector3(1.62, 0.135, 1.02)
	t.add_child(poy)
	var ki := Varusteet.kirves()
	# Terä pölkyssä 2 cm, varsi viistosti ylös: kirveen oma +X (terä) alaspäin.
	ki.basis = Basis(Vector3.UP, 0.7) * Basis(Vector3.BACK, -PI / 2.0 + 0.30)
	var tera := ki.basis * Vector3(0.112, 0.582, 0)
	ki.position = Vector3(1.60, 0.255, 1.03) - tera
	t.add_child(ki)
	# Pokasaha seinäsalkoa vasten: teräsputkikaari ja terä.
	var sininen := K.rosteri(Color(0.62, 0.30, 0.08))
	m.tf = Transform3D(Basis(Vector3.UP, 0.55) * Basis(Vector3.RIGHT, -0.16), Vector3(1.98, 0.012, 0.42))
	m.putki([Vector3(-0.30, 0.0, 0), Vector3(-0.315, 0.07, 0), Vector3(-0.26, 0.19, 0), Vector3(-0.05, 0.225, 0), Vector3(0.20, 0.20, 0), Vector3(0.30, 0.10, 0), Vector3(0.305, 0.0, 0)], 0.0105, sininen, 10, 6)
	var tr := K.rosteri(Color(0.62, 0.62, 0.62))
	var hampaat := PackedVector3Array()
	for k in 61:
		hampaat.append(Vector3(-0.30 + 0.01 * k, -0.008 if k % 2 == 0 else -0.001, 0.0006))
	for x: float in [0.305, -0.30]:
		hampaat.append(Vector3(x, 0.014, 0.0006))
	m.kansi(hampaat, Vector3.BACK, tr)
	var taka := PackedVector3Array()
	for q in hampaat:
		taka.append(q - Vector3(0, 0, 0.0012))
	m.kansi(taka, Vector3.FORWARD, tr)
	m.tf = Transform3D.IDENTITY
	# Vesikanisteri: 20 l, painettu X-kuvio kyljessä, kolme kahvaa ja korkki.
	var ve := _aine(Color(0.23, 0.27, 0.17), 0.7)
	m.tf = Transform3D(Basis(Vector3.UP, -0.9), Vector3(1.28, 0.002, 1.62))
	var kan := []
	for q: Array in [[0.0, 0.94, 0.92], [0.012, 1.0, 1.0], [0.385, 1.0, 1.0], [0.415, 0.94, 0.90], [0.425, 0.80, 0.70]]:
		kan.append(Muoto.soikio(Vector3(0, q[0], 0), Vector3(0.172 * float(q[1]), 0, 0), Vector3(0, 0, 0.083 * float(q[2])), 32, 7.0))
	m.loft(kan, ve)
	for sz: float in [-1.0, 1.0]:
		for q: Array in [[-0.12, 0.07, 0.12, 0.33], [0.12, 0.07, -0.12, 0.33]]:
			m.tanko(Vector3(q[0], q[1], sz * 0.080), Vector3(q[2], q[3], sz * 0.080), 0.0075, ve, -1.0, 8)
		m.putki([Vector3(-0.115, 0.415, sz * 0.045), Vector3(-0.105, 0.462, sz * 0.045), Vector3(0.055, 0.462, sz * 0.045), Vector3(0.065, 0.418, sz * 0.045)], 0.008, ve, 8, 3)
	m.putki([Vector3(-0.115, 0.415, 0), Vector3(-0.105, 0.466, 0), Vector3(0.055, 0.466, 0), Vector3(0.065, 0.418, 0)], 0.008, ve, 8, 3)
	m.sorvi(Vector3(0.125, 0.40, 0), Vector3(0.35, 1, 0), [Vector2(0.026, 0.0), Vector2(0.026, 0.030), Vector2(0.034, 0.031), Vector2(0.034, 0.052), Vector2(0.0, 0.054)], ve, 20)
	m.tf = Transform3D.IDENTITY
	m.solmu(t, "Etupuoli")
	# Lastut ja tuohenkappaleet pölkyn ja halkopinon ympärillä.
	var rng := RandomNumberGenerator.new()
	rng.seed = 88
	var e := S.Era.new()
	for k in 90:
		var a := rng.randf() * TAU
		var kesk := Vector2(1.5, 1.02) if k % 3 > 0 else Vector2(0.80, 0.66)
		var r := rng.randf_range(0.1, 0.52)
		var p := kesk + Vector2(cos(a), sin(a)) * r
		if p.length() > 2.1:
			continue
		var c := Color(0.80, 0.66, 0.44).lerp(Color(0.62, 0.46, 0.28), rng.randf()) if k % 7 > 0 else Color(0.86, 0.84, 0.78)
		e.laatikko(Vector3(rng.randf_range(0.014, 0.05), 0.0025, rng.randf_range(0.006, 0.018)), Vector3(p.x, rng.randf_range(-0.004, 0.004), p.y), c, Vector3(rng.randf_range(-16, 16), rng.randf() * 360.0, rng.randf_range(-12, 12)))
	e.valmis(t, "Lastut")


# --- Makuupaikka ----------------------------------------------------------------------------------------------------

## Makuupussi, alusta ja tyyny nukkujan solmuun (+Z = pää, hgt = hahmon pituus). Pussi on löysä kuori vartalon ympärillä: leveys ja
## korkeus on sovitettu paistetusta verkosta mitattuun profiiliin (Idle-asento selällään, kädet vartalon vieressä, varpaat ylöspäin).
## Hahmo on pussin sisällä tarkoituksella, joten pussi, huppu ja tyyny ovat pehmeitä läpimenotarkistuksessa.
const PUSSI_LEV := [[-0.10, 0.10], [-0.06, 0.17], [0.05, 0.215], [0.35, 0.225], [0.75, 0.275], [1.05, 0.30], [1.30, 0.30], [1.50, 0.265], [1.56, 0.20]]
const PUSSI_YLA := [[-0.10, 0.16], [-0.05, 0.30], [0.06, 0.345], [0.16, 0.30], [0.35, 0.262], [0.75, 0.275], [1.05, 0.305], [1.30, 0.315], [1.50, 0.29], [1.56, 0.255]]


static func _arvo(taulu: Array, z: float) -> float:
	for i in range(1, taulu.size()):
		if z <= float(taulu[i][0]):
			return lerpf(taulu[i - 1][1], taulu[i][1], smoothstep(0.0, 1.0, inverse_lerp(taulu[i - 1][0], taulu[i][0], z)))
	return taulu[-1][1]


static func makuupaikka(spot: Node3D, hgt: float, siemen: int, vari: Color) -> void:
	# Solumuovialusta: kierretty rullalle, päät hieman koholla.
	var m := Muoto.new()
	var al := []
	for k in 25:
		var z := lerpf(-0.12, hgt + 0.06, k / 24.0)
		var nousu := 0.020 * pow(absf(k / 12.0 - 1.0), 8.0)
		al.append(Muoto.soikio(Vector3(0, 0.013 + nousu, z), Vector3(0.275, 0, 0), Vector3(0, 0.0075, 0), 20, 8.0))
	m.loft(al, _aine(Color(0.20, 0.23, 0.17) if siemen % 2 == 0 else Color(0.17, 0.19, 0.21), 0.8))
	m.solmu(spot, "Alusta")
	var venytys := (hgt - 1.76) * 0.85
	var tiheys := 0.165  # tikkausten väli
	var l := Liina.new()
	var pisteet := func(a: float, b: float) -> Vector3:
		var z := lerpf(-0.10, 1.56, b)
		var w := _arvo(PUSSI_LEV, z)
		var yla := _arvo(PUSSI_YLA, z)
		var f := fposmod(z + 0.05, tiheys) / tiheys
		var kupu := pow(sin(PI * f), 0.55)
		var an := TAU * a - PI / 2.0
		var c := cos(an)
		var s := sin(an)
		var y0 := 0.024
		var kork := (yla - y0)
		# Alapuoli litteä alustaa vasten, yläpuoli kaareva; kupu vain sivuilla ja päällä.
		var p := Vector3(signf(c) * pow(absf(c), 0.8) * w, y0 + kork * (0.42 + (0.58 * pow(maxf(s, 0.0), 0.9) if s >= 0.0 else -0.42 * pow(-s, 0.45))), z)
		var ryppy := 0.006 * sin(a * 47.0 + z * 9.0 + siemen) + 0.005 * sin(a * 23.0 - z * 31.0 + siemen * 2.0)
		var ulos := Vector3(c, maxf(s, 0.0), 0)
		p += ulos * ((kupu - 1.0) * 0.016 + ryppy * smoothstep(-0.5, 0.1, s))
		p.z += venytys * smoothstep(0.2, 1.3, z) + 0.008 * sin(an * 3.0 + siemen)
		return p
	l.ruudukko(44, 70, pisteet, func(a: float, b: float, p: Vector3) -> Array:
		var z := lerpf(-0.10, 1.56, b)
		var f := fposmod(z + 0.05, tiheys)
		return [Vector2(z * 1.0, a * 1.5), minf(f, tiheys - f), Color(0.35 + 0.65 * pow(sin(PI * f / tiheys), 0.5), 0.0, 0.25 * (1.0 - smoothstep(0.03, 0.09, p.y)), 0.3 + 0.1 * (siemen % 4))], Vector3(0, 50, 0.7))
	_kaanna_ulos(l, func(q: Vector3) -> Vector3: return Vector3(0, 0.15, clampf(q.z, 0.05, 1.45)))
	l.solmu(spot, "Makuupussi", kangas(vari))
	# Suuaukon vuori: vaaleampi reunus kaulan ympärillä, vetoketju kyljessä.
	var v := Muoto.new()
	var suu := []
	for k in 28:
		var an := TAU * k / 28.0
		var q: Vector3 = pisteet.call(fposmod(an / TAU + 0.25, 1.0), 0.985)
		suu.append(q + Vector3(0, 0.004, 0.0))
	v.putki(suu, 0.016, _aine(Color(0.44, 0.36, 0.24)), 8, 1, true)
	var ket := []
	for k in 30:
		ket.append((pisteet.call(0.545, lerpf(0.42, 0.985, k / 29.0)) as Vector3) + Vector3(-0.001, 0.004, 0))
	v.putki(ket, 0.0045, K.rosteri(Color(0.36, 0.33, 0.24)), 6, 1)
	v.solmu(spot, "PussinSuu").set_meta("pehmea", true)
	# Huppu: pään ympärille avattu kuppi, jonka reuna on rypyssä. Pää nojaa tyynyyn eli kokoon käärittyyn puseroon.
	var h := Liina.new()
	var kesk := Vector3(0, 0, hgt - 0.13)
	h.ruudukko(36, 10, func(a: float, b: float) -> Vector3:
		var fii := lerpf(-2.25, 2.25, a)
		var r := lerpf(0.35, 1.0, sin(b * PI / 2.0))
		var ryp := 0.010 * sin(a * 58.0 + siemen) * b
		return kesk + Vector3(sin(fii) * (0.205 + ryp) * r, 0.026 + 0.125 * pow(b, 2.2) + 0.010 * sin(a * 37.0 + siemen) * b, cos(fii) * (0.160 + ryp * 0.5) * r),
		func(a: float, b: float, _p: Vector3) -> Array: return [Vector2(b * 0.2, a * 0.9), (1.0 - b) * 0.2 + 0.004, Color(0.6 + 0.4 * sin(a * 58.0 + siemen), 0.0, 0.0, 0.5)], kesk + Vector3(0, 0.5, 0))
	h.solmu(spot, "Huppu", kangas(vari.lightened(0.05)))
	var ty := Muoto.new()
	var tk := []
	for k in 11:
		var x := lerpf(-0.165, 0.165, k / 10.0)
		var pal := 0.82 + 0.18 * sin(PI * k / 10.0)
		var q := Muoto.soikio(Vector3(x, 0.064, hgt - 0.115), Vector3(0, 0, 0.098 * pal), Vector3(0, 0.040 * pal, 0), 20, 2.3)
		for i in q.size():
			q[i] += Vector3(0, 0.004, 0.003) * sin(i * 1.9 + k * 1.3 + siemen)
		tk.append(q)
	ty.loft(tk, _aine([Color(0.33, 0.36, 0.25), Color(0.62, 0.58, 0.46), Color(0.30, 0.33, 0.23)][siemen % 3]), true, 60.0)
	ty.solmu(spot, "Tyyny").set_meta("pehmea", true)


## Liinan normaalit ja kiertosuunnat ulospäin annetusta keskiakselista (umpinainen putki, jonka sisus ei ole yhdessä pisteessä).
static func _kaanna_ulos(l: Liina, akseli: Callable) -> void:
	for i in l.v.size():
		if l.n[i].dot(l.v[i] - (akseli.call(l.v[i]) as Vector3)) < 0.0:
			l.n[i] = -l.n[i]
	for k in range(0, l.idx.size(), 3):
		var a := l.v[l.idx[k]]
		var nn := l.n[l.idx[k]] + l.n[l.idx[k + 1]] + l.n[l.idx[k + 2]]
		if (l.v[l.idx[k + 1]] - a).cross(l.v[l.idx[k + 2]] - a).dot(nn) > 0.0:
			var t := l.idx[k + 1]
			l.idx[k + 1] = l.idx[k + 2]
			l.idx[k + 2] = t
