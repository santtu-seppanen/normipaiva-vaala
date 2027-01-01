extends RefCounted
## Puolijoukkueteltan sisus (kipina_game.gd): kangas, salot, ovi, maapohja, havut, narut, varusteet ja kaminan kuori. Pelkkä lavastus:
## hahmot, pelin vakiot, valot, liekit ja kaminan liikkuvien osien ohjaus ovat pelin koodissa.
## Kentän teltta ulkoa on samasta kankaasta (ulkoa).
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
const Mokkikoti := preload("res://scripts/mokkikoti.gd")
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
const VARI := Color(0.355, 0.45, 0.30)  # haalistunut oliivi; lyhdyn lämmin valo vetää sävyn takaisin kentän teltan harmaanvihreään
const TUMMA := Color(0.225, 0.29, 0.18)  # uusi, haalistumaton kangas: ovi, vahvikkeet, reput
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
	_maa(t, nukkujat)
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


## Sama teltta ulkoa kentällä (retki_varuskunta.gd _build_teltta): seinät ja katto samasta kankaasta, umpinainen ovi, vahvikkeet,
## huipun suojus, hormi, harusnarut kiristimineen ja vaarnat. piippu = hormin paikka (x, z), maa(x, z) = maan korkeus teltan kehyksessä.
static func ulkoa(t: Node3D, piippu: Vector2, maa: Callable) -> void:
	var sisus := Vector3(0, 0.9, 0)
	var maahan := func(p: Vector3, v: float) -> Vector3:  # helma seuraa maata
		return p + Vector3(0, (minf(maa.call(p.x, p.z), 0.05) - 0.03) * (1.0 - v), 0)
	var l := Liina.new()
	for i in N:
		var sivu: int = i
		l.ruudukko(30, 6, func(a: float, b: float) -> Vector3: return maahan.call(seina_piste(sivu, a, b), b),
			func(a: float, b: float, _p: Vector3) -> Array:
				return [Vector2(a * LEV + sivu * 2.3, SEINA * b), minf(minf(a, absf(a - 1.0 / 3.0)), minf(absf(a - 2.0 / 3.0), 1.0 - a)) * LEV,
					Color(clampf(0.66 + 0.4 * _laskos(sivu, a * LEV) * pow(1.0 - b, 0.5), 0, 1), 0.0, 0.8 * (1.0 - smoothstep(0.0, 0.3, SEINA * b)), 0.3 + 0.08 * (sivu % 4))], sisus)
		l.ruudukko(14, 12, func(a: float, b: float) -> Vector3: return katto_piste(sivu, a, b * 0.985),
			func(a: float, b: float, p: Vector3) -> Array:
				var lev := LEV * (1.0 - b * 0.985)
				return [Vector2((a - 0.5) * lev + sivu * 2.3, SEINA + 0.001 + LAPE * b), minf(minf(a, absf(a - 0.5)), 1.0 - a) * lev,
					Color(clampf(0.95 - 0.3 * sin(PI * fposmod(a * 2.0, 1.0)), 0, 1), 0.45 * (1.0 - smoothstep(0.1, 0.5, Vector2(p.x, p.z).distance_to(piippu))), 0.0, 0.35 + 0.08 * (sivu % 3))], sisus)
	var ulko := Color(0.485, 0.515, 0.395)
	var mi := l.solmu(t, "Telttakangas", kangas(ulko, SEINA, 0.05))
	# Varjon heittää kutistettu kopio 8 cm kankaan sisäpuolella: yksinkertainen kangas varjosti muuten itseään (kuvio viistossa auringossa).
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var varjo := MeshInstance3D.new()
	varjo.name = "Telttavarjo"
	varjo.mesh = mi.mesh
	varjo.scale = Vector3(0.965, 0.965, 0.965)
	varjo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
	varjo.set_meta("pehmea", true)
	t.add_child(varjo)
	# Vahvikkeet: vaalea paneeli hormin lappeessa, tummempi paikka läpiviennissä ja kulmissa.
	var takana := 4  # sivu -Z
	var vaalea := Liina.new()
	vaalea.ruudukko(12, 12, func(a: float, b: float) -> Vector3: return katto_piste(takana, lerpf(0.03, 0.97, a), lerpf(0.5, 0.955, b)) + Vector3(0, 0.008, 0),
		func(a: float, b: float, _p: Vector3) -> Array:
			var lev := LEV * (1.0 - lerpf(0.5, 0.955, b))
			return [Vector2((a - 0.5) * lev, 0.455 * LAPE * b), minf(minf(a, 1.0 - a) * lev, minf(b, 1.0 - b) * 0.455 * LAPE), Color(0.95, 0.1 + 0.4 * b * b, 0.0, 0.7)], sisus)
	var tumma := Liina.new()
	_kattopaikka(tumma, piippu + Vector2(0.0, -0.03), Vector2(0.34, 0.32), 0.06, -0.016, 0.5, 0.3)
	for i in N:
		for puoli in 2:
			var sivu: int = (i + N - 1) % N if puoli == 0 else i
			var u_f := func(a: float, k: float) -> float: return (1.0 - 0.115 * a * k) if puoli == 0 else (0.115 * a * k)
			tumma.ruudukko(5, 5, func(a: float, b: float) -> Vector3:
				var p := seina_piste(sivu, u_f.call(a, 1.0 - 0.75 * b), 1.0 - 0.2 * b)
				return p + Vector3(p.x, 0, p.z).normalized() * 0.006,
				func(a: float, b: float, _p: Vector3) -> Array: return [Vector2(a * 0.2, b * 0.2) + Vector2(i, puoli), minf((1.0 - a), 1.0 - b) * 0.2, Color(0.8, 0.0, 0.1, 0.3)], sisus)
			tumma.ruudukko(5, 5, func(a: float, b: float) -> Vector3: return katto_piste(sivu, u_f.call(a, 1.0 - 0.75 * b), 0.09 * b) + Vector3(0, 0.007, 0),
				func(a: float, b: float, _p: Vector3) -> Array: return [Vector2(a * 0.2, b * 0.25) + Vector2(i, puoli + 3), minf((1.0 - a), 1.0 - b) * 0.2, Color(0.8, 0.0, 0.05, 0.3)], sisus)
	# Ovi (sivu 0, +Z): kaksi päällekkäistä lievettä laskoksineen ja niiden yläpuolella katolle taittuva läppä.
	var ovi := Liina.new()
	for s: float in [-1.0, 1.0]:
		var puoli: float = s
		var laskos := func(a: float) -> float: return 0.6 * sin(a * 21.0 + puoli * 1.3 + 0.9 * sin(a * 9.0)) + 0.4 * sin(a * 47.0 + puoli)
		ovi.ruudukko(36, 8, func(a: float, b: float) -> Vector3:
			var xx := puoli * lerpf(OVI + 0.03, -0.10, a)
			var p := seina_piste(0, 0.5 + xx / LEV, b)
			p.z += 0.02 + (0.016 if puoli > 0.0 else 0.0) * smoothstep(0.4, 0.9, a) + (0.03 + 0.024 * (laskos.call(a) as float)) * pow(1.0 - b, 0.6) * smoothstep(0.0, 0.12, a)
			return maahan.call(p, b) + Vector3(0, 0.02 * (1.0 - b), 0),
			func(a: float, b: float, _p: Vector3) -> Array: return [Vector2(a * 0.66 + puoli * 3.0, SEINA * b), minf(a, 1.0 - a) * 0.66 - 0.012,
				Color(clampf(0.6 + 0.4 * (laskos.call(a) as float), 0, 1), 0.0, 0.8 * (1.0 - smoothstep(0.0, 0.3, SEINA * b)), 0.35 + 0.2 * puoli)], sisus)
	ovi.ruudukko(14, 8, func(a: float, b: float) -> Vector3:
		var u := 0.5 + (a - 0.5) * 2.0 * (OVI + 0.05) / LEV
		if b < 0.25:  # reuna roikkuu räystään yli
			var p := seina_piste(0, u, 1.0 - 0.16 * (1.0 - b * 4.0))
			return p + Vector3(0, 0, 0.045 + 0.012 * sin(a * 23.0))
		var t2 := (b - 0.25) / 0.75 * 0.17
		return katto_piste(0, 0.5 + (u - 0.5) / (1.0 - t2), t2) + Vector3(0, 0.012, 0.045 * (1.0 - (b - 0.25) / 0.75)),
		func(a: float, b: float, _p: Vector3) -> Array: return [Vector2(a * 1.2, b * 0.7), minf(minf(a, 1.0 - a) * 1.2, minf(b, 1.0 - b) * 0.7), Color(0.85, 0.0, 0.0, 0.6)], sisus)
	for o: Array in [[vaalea, "Piippupaneeli", Color(0.6, 0.63, 0.53)], [tumma, "Paikat", ulko.darkened(0.3)], [ovi, "Ovikangas", ulko.darkened(0.12)]]:
		((o[0] as Liina).solmu(t, o[1], kangas(o[2])) as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var m := Muoto.new()
	var nauha := _aine(HIHNA)
	for k in 4:  # sulkunauhat liepeiden reunassa
		var c := Vector3(-0.09, 0.2 + k * 0.21, APO + 0.13 - 0.018 * k)
		for s: float in [-1.0, 1.0]:
			m.putki([c, c + Vector3(s * 0.045, 0.016, 0.004), c + Vector3(s * 0.05, -0.012, 0.002), c], 0.004, nauha, 5, 3)
			m.putki([c, c + Vector3(s * 0.02, -0.04, 0.004), c + Vector3(s * 0.03, -0.09, 0.0)], 0.004, nauha, 5, 3)
	# Huipun suojus ja keskisalon pää.
	m.sorvi(Vector3(0, H, 0), Vector3.UP, [Vector2(0.27, -0.205), Vector2(0.272, -0.185), Vector2(0.1, -0.05), Vector2(0.055, 0.0), Vector2(0.03, 0.012), Vector2(0.0, 0.014)], Varusteet.nahka(Color(0.2, 0.15, 0.09)), 24)
	var puu := _aine(SALKO, 0.7)
	m.tanko(Vector3(0, H, 0), Vector3(0, H + 0.09, 0), 0.026, puu, 0.022, 14)
	# Hormi: teräsrengas lappeella, limitetyt putkenpätkät, mutkaton pystyputki ja kipinähattu jaloillaan.
	var y0 := katto_y(piippu.x, piippu.y)
	var kohta := Vector3(piippu.x, y0 + 0.02, piippu.y)
	var nrm := (Vector3(piippu.x, 0, piippu.y).normalized() * (H - SEINA) + Vector3(0, APO, 0)).normalized()
	var musta := K.rosteri(Color(0.12, 0.11, 0.105))
	m.sorvi(kohta, nrm, [Vector2(0.066, -0.01), Vector2(0.066, 0.014), Vector2(0.074, 0.018), Vector2(0.112, 0.014), Vector2(0.116, 0.0), Vector2(0.112, -0.01)], K.rosteri(Color(0.46, 0.46, 0.45)), 32)
	var ylin := H + 0.72
	m.tanko(Vector3(piippu.x, y0 - 0.1, piippu.y), Vector3(piippu.x, ylin, piippu.y), 0.057, musta, -1.0, 24)
	for y: float in [y0 + 0.42, y0 + 0.86]:
		m.sorvi(Vector3(piippu.x, y, piippu.y), Vector3.UP, [Vector2(0.057, -0.05), Vector2(0.0615, -0.048), Vector2(0.0615, 0.0), Vector2(0.065, 0.004), Vector2(0.0615, 0.01), Vector2(0.057, 0.012)], musta, 24)
	for k in 3:
		var a := TAU * k / 3.0
		var d := Vector3(sin(a), 0, cos(a)) * 0.056
		m.tanko(Vector3(piippu.x, ylin - 0.02, piippu.y) + d, Vector3(piippu.x, ylin + 0.09, piippu.y) + d, 0.004, musta, -1.0, 6)
	m.sorvi(Vector3(piippu.x, ylin + 0.075, piippu.y), Vector3.UP, [Vector2(0.115, 0.0), Vector2(0.12, 0.004), Vector2(0.02, 0.07), Vector2(0.0, 0.075)], musta, 24)
	# Harusnarut: seinäsalon nokasta kiristimen kautta vinoon lyötyyn vaarnaan.
	var naru := _aine(NARU, 0.8)
	for i in N:
		var d := kulma(i)
		var nokka := d * R + Vector3(0, SEINA, 0)
		m.tanko(nokka + Vector3(0, -0.02, 0), nokka + Vector3(0, 0.055, 0), 0.011, puu, 0.008, 10)
		var vp := d * (R + 1.4)
		vp.y = maa.call(vp.x, vp.z)
		var ylh := vp + d * 0.05 + Vector3(0, 0.13, 0)
		m.tanko(vp - d * 0.06 + Vector3(0, -0.2, 0), ylh, 0.014, puu, 0.02, 10)
		var kiinni := vp + d * 0.03 + Vector3(0, 0.085, 0)
		var alku := nokka + Vector3(0, 0.02, 0)
		var kiri := alku.lerp(kiinni, 0.72) - Vector3(0, 0.012, 0)
		var sivu2 := d.cross(Vector3.UP) * 0.012
		m.putki([alku, alku.lerp(kiinni, 0.4) - Vector3(0, 0.016, 0), kiri], 0.0045, naru, 6, 4)
		for s: float in [-1.0, 1.0]:
			m.putki([kiri + sivu2 * s * 0.6, kiri.lerp(kiinni, 0.5) + sivu2 * s, kiinni + sivu2 * s * 1.5], 0.0045, naru, 6, 3)
		m.tanko(kiri - d.cross(Vector3.UP) * 0.035, kiri + d.cross(Vector3.UP) * 0.035, 0.009, puu, -1.0, 8)
	m.solmu(t, "Teltan varusteet")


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

static func _maa(t: Node3D, nukkujat: Array) -> void:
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
		var painuma := 0.0  # makuupaikan kohdalla maa on tallautunut tasaiseksi epätasaisuuden pohjaan: nukkujan selkä ja alusta mahtuvat päälle
		for deg: float in nukkujat:
			var d := Vector2(sin(deg_to_rad(deg)), cos(deg_to_rad(deg)))
			painuma = maxf(painuma, (1.0 - smoothstep(0.44, 0.62, absf(Vector2(x, z).dot(Vector2(d.y, -d.x))))) * smoothstep(0.35, 0.5, Vector2(x, z).dot(d)))
		return Vector3(x, lerpf(-0.007 - 0.004 * sin(x * 5.1 + 1.0) * cos(z * 4.3) - 0.003 * sin(x * 13.0 + z * 9.0), -0.0142, painuma), z)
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
	# Räystäsnaruun ripustetut: jalkarättejä, sukkia ja rukkaset seinäsalkojen välissä, nukkujien pääpuolella.
	for q: Array in [[2, 0.60, "sukka", Color(0.42, 0.41, 0.38)], [2, 0.69, "sukka", Color(0.40, 0.40, 0.37)], [3, 0.24, "jalkarätti", Color(0.68, 0.65, 0.55)], [3, 0.72, "kinnas", Color(0.29, 0.31, 0.22)],
			[3, 0.81, "kinnas", Color(0.30, 0.32, 0.23)], [4, 0.27, "sukka", Color(0.27, 0.30, 0.22)], [4, 0.35, "sukka", Color(0.27, 0.30, 0.22)], [4, 0.76, "jalkarätti", Color(0.70, 0.67, 0.58)],
			[5, 0.30, "jalkarätti", Color(0.64, 0.62, 0.53)], [5, 0.74, "sukka", Color(0.44, 0.42, 0.38)], [6, 0.32, "kinnas", Color(0.33, 0.32, 0.25)], [6, 0.42, "sukka", Color(0.40, 0.40, 0.37)]]:
		var a := kulma(q[0]) * (R * 0.955)
		var b := kulma(q[0] + 1) * (R * 0.955)
		var f: float = q[1]
		var suunta := (b - a).normalized()
		var p := a.lerp(b, f) + Vector3(0, SEINA - 0.082 - 0.035 * sin(PI * f), 0)
		m.tf = Transform3D(Basis(suunta, Vector3.UP, suunta.cross(Vector3.UP)), p)
		match q[2]:
			"sukka":
				_sukka(m, _aine(q[3]))
			"kinnas":
				_kinnas(m, _aine(q[3]))
			_:
				_ratti(m, _aine(q[3]), 0.22, 0.27)
		for px: float in ([-0.03, 0.03] if q[2] != "jalkarätti" else [-0.09, 0.09]):
			m.tanko(Vector3(px, 0.022, 0), Vector3(px, -0.035, 0), 0.0055, poika, 0.007, 6)
		m.tf = Transform3D.IDENTITY
	m.solmu(t, "Kuivausnarut").set_meta("pehmea", true)


## Villasukka varresta riippumassa: litteä putki, kantapää ja terä, +X = kärjen suunta.
static func _sukka(m: Muoto, mat: Material) -> void:
	var r := []
	for q: Array in [[0.0, 0.004, 0.046, 0.013, 0.0], [0.0, -0.03, 0.046, 0.015, 0.0], [0.0, -0.08, 0.043, 0.0145, 0.0], [0.0, -0.13, 0.041, 0.014, 0.0], [0.001, -0.175, 0.0405, 0.015, 0.06], [0.0025, -0.205, 0.042, 0.0165, 0.18], [0.006, -0.228, 0.0445, 0.018, 0.36],
			[0.012, -0.246, 0.046, 0.0185, 0.58], [0.021, -0.260, 0.0455, 0.0185, 0.80], [0.034, -0.271, 0.0435, 0.018, 0.98], [0.052, -0.280, 0.0405, 0.017, 1.10], [0.080, -0.291, 0.0375, 0.016, 1.16], [0.112, -0.304, 0.036, 0.0155, 1.18],
			[0.138, -0.315, 0.033, 0.0145, 1.19], [0.156, -0.322, 0.026, 0.012, 1.20], [0.167, -0.327, 0.013, 0.007, 1.20]]:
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
			var h := lerpf(-kork * (0.985 + 0.015 * sin(k * 0.9)), 0.004, f)
			var aalto := 0.008 * sin(x * 40.0 + f * 1.3) * (1.0 - f)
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

## Makuupussi, alusta ja tyyny nukkujan solmuun (+Z = pää, hgt = hahmon pituus). Pussi on löysä kuori vartalon ympärillä. Sen yläpinta on
## sovitettu paistetusta verkosta mitattuun muotoon (viisi nukkujaa, pituus skaalattu 1,76 m:iin): Pose.selalleen, jalat suorina ja kädet
## vartalon vieressä. Rako vartaloon on kaikkialla vähintään 6 mm. Jos asento muuttuu, taulukot mitataan uudelleen (Pose.limb_points).
## Hahmo on pussin sisällä tarkoituksella, joten pussi, huppu ja tyyny ovat pehmeitä läpimenotarkistuksessa.
const PUSSI := [  # yläpinnan korkeus: rivi = z 0,1 m:n välein jaloista, sarake = x -0,4 .. 0,4 m
	[0.26, 0.29, 0.33, 0.37, 0.37, 0.33, 0.31, 0.28, 0.25], [0.25, 0.28, 0.33, 0.37, 0.37, 0.34, 0.37, 0.36, 0.31], [0.25, 0.28, 0.32, 0.36, 0.36, 0.33, 0.37, 0.36, 0.31],
	[0.24, 0.26, 0.30, 0.31, 0.30, 0.28, 0.28, 0.26, 0.23], [0.25, 0.27, 0.31, 0.31, 0.30, 0.28, 0.26, 0.23, 0.21], [0.26, 0.29, 0.34, 0.34, 0.32, 0.30, 0.29, 0.25, 0.22],
	[0.28, 0.31, 0.35, 0.35, 0.35, 0.31, 0.30, 0.27, 0.24], [0.30, 0.33, 0.36, 0.37, 0.36, 0.33, 0.33, 0.30, 0.27], [0.35, 0.39, 0.41, 0.38, 0.37, 0.36, 0.39, 0.39, 0.34],
	[0.39, 0.45, 0.46, 0.41, 0.39, 0.39, 0.44, 0.44, 0.38], [0.38, 0.44, 0.45, 0.41, 0.40, 0.39, 0.40, 0.41, 0.36], [0.34, 0.37, 0.41, 0.39, 0.39, 0.39, 0.36, 0.33, 0.30],
	[0.31, 0.34, 0.37, 0.37, 0.37, 0.36, 0.33, 0.30, 0.27], [0.29, 0.32, 0.35, 0.36, 0.36, 0.35, 0.33, 0.29, 0.26], [0.29, 0.32, 0.35, 0.36, 0.36, 0.34, 0.33, 0.28, 0.25],
	[0.28, 0.31, 0.35, 0.36, 0.36, 0.34, 0.31, 0.27, 0.25]]
const PUSSI_VAS := [-0.250, -0.250, -0.250, -0.250, -0.250, -0.250, -0.250, -0.265, -0.297, -0.322, -0.323, -0.322, -0.317, -0.306, -0.293, -0.285]
const PUSSI_OIK := [0.262, 0.269, 0.265, 0.250, 0.250, 0.250, 0.250, 0.266, 0.298, 0.326, 0.336, 0.344, 0.347, 0.343, 0.330, 0.321]
const PUSSI_ALKU := -0.10
const PUSSI_LOPPU := 1.44
const TIKKAUS := 0.165  # poikittaisten tikkausten väli


static func _rivi(taulu: Array, z: float) -> float:
	var f := clampf(z / 0.1, 0.0, taulu.size() - 1.001)
	return lerpf(taulu[int(f)], taulu[int(f) + 1], smoothstep(0.0, 1.0, f - int(f)))


## Pussin yläpinta kohdassa (x, z), pituus 1,76 m:n hahmolle.
static func pussi_y(x: float, z: float) -> float:
	var f := clampf(z / 0.1, 0.0, PUSSI.size() - 1.001)
	var g := clampf((x + 0.4) / 0.1, 0.0, 7.999)
	var k := int(f)
	var i := int(g)
	var u := smoothstep(0.0, 1.0, g - i)
	var h := lerpf(lerpf(PUSSI[k][i], PUSSI[k][i + 1], u), lerpf(PUSSI[k + 1][i], PUSSI[k + 1][i + 1], u), smoothstep(0.0, 1.0, f - k))
	var l := _rivi(PUSSI_VAS, z)
	var r := _rivi(PUSSI_OIK, z)
	var t := absf((x - (l + r) / 2.0) / ((r - l) / 2.0))
	var paa := 1.0 - pow(1.0 - clampf((z - PUSSI_ALKU) / 0.16, 0.0, 1.0), 3.0)
	return 0.024 + (h - 0.024) * pow(1.0 - minf(pow(t, 6.0), 1.0), 0.42) * paa


static func makuupaikka(spot: Node3D, hgt: float, siemen: int, vari: Color) -> void:
	# Solumuovialusta: kierretty rullalle, päät hieman koholla.
	var m := Muoto.new()
	var al := []
	for k in 25:
		var z := lerpf(-0.10, hgt + 0.05, k / 24.0)
		var nousu := 0.016 * pow(absf(k / 12.0 - 1.0), 8.0)
		al.append(Muoto.soikio(Vector3(0, 0.013 + nousu, z), Vector3(0.275, 0, 0), Vector3(0, 0.0075, 0), 20, 8.0))
	m.loft(al, _aine(Color(0.20, 0.23, 0.17) if siemen % 2 == 0 else Color(0.17, 0.19, 0.21), 0.8))
	m.solmu(spot, "Alusta")
	var suhde := hgt / 1.76
	var l := Liina.new()
	const YLA := 0.68  # osuus kierroksesta, joka on yläpintaa
	var pisteet := func(a: float, b: float) -> Vector3:
		var z := lerpf(PUSSI_ALKU, PUSSI_LOPPU, b)
		var vas := _rivi(PUSSI_VAS, z)
		var oik := _rivi(PUSSI_OIK, z)
		var kupu := pow(absf(sin(PI * (z + 0.05) / TIKKAUS)), 0.55)
		if a <= YLA:
			var t := -cos(PI * a / YLA)  # tiheästi reunoilla, joissa pinta kääntyy alas
			var x := lerpf(vas, oik, 0.5 + 0.5 * t)
			var y := pussi_y(x, z)
			var ryppy := 0.5 + 0.28 * sin(x * 31.0 + z * 9.0 + siemen) + 0.22 * sin(x * 17.0 - z * 37.0 + siemen * 2.0)
			var irti := 0.016 * kupu + 0.011 * ryppy  # vain ulospäin: vartalo on heti pinnan alla
			return Vector3(x + t * absf(t) * irti, y + irti * (1.0 - 0.6 * pow(absf(t), 4.0)), z * suhde + 0.006 * sin(x * 13.0 + siemen))
		var xb := lerpf(oik, vas, (a - YLA) / (1.0 - YLA))
		return Vector3(xb, lerpf(0.022, 0.005, smoothstep(0.26, 0.30, absf(xb))), z * suhde)
	l.ruudukko(56, 84, pisteet, func(a: float, b: float, p: Vector3) -> Array:
		var z := lerpf(PUSSI_ALKU, PUSSI_LOPPU, b)
		var f := fposmod(z + 0.05, TIKKAUS)
		return [Vector2(z, a * 1.7), minf(f, TIKKAUS - f), Color(0.30 + 0.70 * pow(sin(PI * f / TIKKAUS), 0.5), 0.0, 0.25 * (1.0 - smoothstep(0.03, 0.09, p.y)), 0.3 + 0.1 * (siemen % 4))], Vector3(0, 50, 0.7))
	_kaanna_ulos(l, func(q: Vector3) -> Vector3: return Vector3(-0.05, 0.14, clampf(q.z, 0.08, 1.35)))
	l.solmu(spot, "Makuupussi", kangas(vari))
	# Suuaukon vuori: vaaleampi reunus rinnan ja hartioiden yllä, vetoketju kyljessä.
	var v := Muoto.new()
	var suu := []
	for k in 27:
		var q: Vector3 = pisteet.call(YLA * k / 26.0, 1.0)
		suu.append(q + Vector3(0, -0.004, -0.002))
	v.putki(suu, func(f: float) -> float: return 0.010 + 0.008 * sin(PI * f), _aine(Color(0.44, 0.36, 0.24)), 10, 1)
	var ket := []
	for k in 40:
		ket.append((pisteet.call(YLA * 0.13, lerpf(0.30, 0.995, k / 39.0)) as Vector3) + Vector3(-0.003, 0.002, 0))
	v.putki(ket, 0.0042, K.rosteri(Color(0.36, 0.33, 0.24)), 6, 1)
	v.solmu(spot, "PussinSuu").set_meta("pehmea", true)
	# Huppu: pään ympärille avattu kuppi, jonka reuna on rypyssä. Pää (keskikohta x 0,03) nojaa tyynyyn eli käärittyyn puseroon.
	var h := Liina.new()
	var kesk := Vector3(0.025, 0, hgt - 0.17)
	h.ruudukko(44, 10, func(a: float, b: float) -> Vector3:
		var fii := lerpf(-2.35, 2.35, a)
		var r := lerpf(0.35, 1.0, sin(b * PI / 2.0))
		var ryp := 0.009 * sin(a * 58.0 + siemen) * b
		return kesk + Vector3(sin(fii) * (0.215 + ryp) * r, 0.026 + (0.135 - 0.05 * smoothstep(0.7, 1.0, absf(a * 2.0 - 1.0))) * pow(b, 2.2) + 0.010 * sin(a * 37.0 + siemen) * b, cos(fii) * (0.175 + ryp * 0.5) * r),
		func(a: float, b: float, _p: Vector3) -> Array: return [Vector2(b * 0.2, a * 0.9), (1.0 - b) * 0.2 + 0.004, Color(0.6 + 0.4 * sin(a * 58.0 + siemen), 0.0, 0.0, 0.5)], kesk + Vector3(0, 0.5, 0))
	h.solmu(spot, "Huppu", kangas(vari.lightened(0.05)))
	var ty := Muoto.new()
	var tk := []
	for k in 11:
		var x := lerpf(-0.155, 0.185, k / 10.0)
		var pal := 0.82 + 0.18 * sin(PI * k / 10.0)
		var q := Muoto.soikio(Vector3(x, 0.066, hgt - 0.150), Vector3(0, 0, 0.100 * pal), Vector3(0, 0.040 * pal, 0), 20, 2.3)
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


# --- Kamina ---------------------------------------------------------------------------------------------------------

static var _kuviot := {}


## Kaminan pinnat: ruostelaikut omana kerroksenaan, karkaistun pellin kohina ja hehkun jakauma (hiilloksen korkeudella kirkkain).
## Väri ja hehkun voimakkuus ovat pelin ohjauksessa (albedo_color, emission_energy_multiplier), nämä vain kertovat ne kuviolla.
static func _kuvio(nimi: String) -> Texture2D:
	if _kuviot.has(nimi):
		return _kuviot[nimi]
	var k := FastNoiseLite.new()
	k.seed = 7
	k.fractal_octaves = 4
	var im: Image
	match nimi:
		"pelti":  # 0,62..1: noki ja kuumuuden läikät
			k.frequency = 0.012
			im = k.get_seamless_image(256, 256)
			im.adjust_bcs(1.35, 0.55, 1.0)
		"ruoste_peite":  # 1 = ruostetta
			k.seed = 21
			k.frequency = 0.014
			im = k.get_seamless_image(256, 256)
			im.adjust_bcs(0.82, 2.6, 1.0)
		"ruoste":  # tumma ja ruskea: punertuva kylki on pelissä varoitus liian kuumasta kaminasta, ruoste ei saa näyttää siltä
			im = Image.create(64, 64, false, Image.FORMAT_RGB8)
			k.frequency = 0.05
			for y in 64:
				for x in 64:
					im.set_pixel(x, y, Color(0.125, 0.082, 0.062).lerp(Color(0.205, 0.128, 0.088), 0.5 + 0.9 * k.get_noise_2d(x * 1.0, y * 1.0)))
		"kohouma":
			k.seed = 5
			k.frequency = 0.05
			im = k.get_seamless_image(256, 256)
			im.bump_map_to_normal_map(2.2)
		"hehku", "hehku_piippu":  # v = korkeus: runko 0,18..0,80 m, piippu kannesta ylös
			im = Image.create(64, 64, false, Image.FORMAT_RGB8)
			k.frequency = 0.045
			for y in 64:
				var v := (y + 0.5) / 64.0
				var e := smoothstep(0.02, 0.25, v) * (1.0 - 0.75 * smoothstep(0.45, 0.95, v)) if nimi == "hehku" else pow(1.0 - v, 3.0)
				for x in 64:
					# Kohina kiertyy saumatta: näyte ympyrältä.
					var a := TAU * x / 64.0
					var n := 0.72 + 0.55 * k.get_noise_3d(cos(a) * 20.0, sin(a) * 20.0, y * 1.0)
					var g := clampf(e * n * 1.35, 0.0, 1.0)
					im.set_pixel(x, y, Color(g, g, g))
	im.generate_mipmaps(nimi == "kohouma")
	_kuviot[nimi] = ImageTexture.create_from_image(im)
	return _kuviot[nimi]


static func kaminapinta(m: StandardMaterial3D, piippu := false) -> void:
	m.albedo_texture = _kuvio("pelti")
	m.normal_enabled = true
	m.normal_texture = _kuvio("kohouma")
	m.normal_scale = 0.35
	m.emission_operator = BaseMaterial3D.EMISSION_OP_MULTIPLY
	m.emission_texture = _kuvio("hehku_piippu" if piippu else "hehku")
	m.detail_enabled = true
	m.detail_blend_mode = BaseMaterial3D.BLEND_MODE_MIX
	m.detail_mask = _kuvio("ruoste_peite")
	m.detail_albedo = _kuvio("ruoste")


## Pyörähdyskappale UV:llä (u = kierros, v = v0..v1 korkeuden mukaan) ja tangenteilla; profiili = [Vector2(säde, y)], jyrkkä taite terävänä.
static func _vaippa(profiili: Array, seg: int, v0: float, v1: float, mat: Material) -> MeshInstance3D:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var ymin: float = (profiili[0] as Vector2).y
	var ymax: float = ymin
	for p: Vector2 in profiili:
		ymin = minf(ymin, p.y)
		ymax = maxf(ymax, p.y)
	var norm := []  # janan normaali (säde, y) ulospäin, kun profiili kulkee alhaalta ylös
	for i in profiili.size() - 1:
		var d: Vector2 = profiili[i + 1] - profiili[i]
		norm.append(Vector2(d.y, -d.x).normalized())
	for i in profiili.size() - 1:
		var n: Vector2 = norm[i]
		var n0: Vector2 = (n + (norm[i - 1] as Vector2)).normalized() if i > 0 and n.dot(norm[i - 1]) > 0.6 else n
		var n1: Vector2 = (n + (norm[i + 1] as Vector2)).normalized() if i < norm.size() - 1 and n.dot(norm[i + 1]) > 0.6 else n
		for k in seg:
			var nurkat := [[k, 0], [k, 1], [k + 1, 1], [k, 0], [k + 1, 1], [k + 1, 0]]
			for q: Array in nurkat:
				var a := TAU * float(q[0]) / seg
				var p: Vector2 = profiili[i + int(q[1])]
				var nn := n1 if q[1] == 1 else n0
				st.set_normal(Vector3(sin(a) * nn.x, nn.y, cos(a) * nn.x))
				st.set_uv(Vector2(float(q[0]) / seg, lerpf(v0, v1, (p.y - ymin) / maxf(ymax - ymin, 0.0001)) + (0.25 - p.x) * 0.6 * absf(n.y)))
				st.add_vertex(Vector3(sin(a) * p.x, p.y, cos(a) * p.x))
	st.index()
	st.generate_tangents()
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = mat
	return mi


## Kaminan kuori (origo lattialla, +Z ovelle): vanteilla jäykistetty lieriö, kansi, taivutetut jalat maarenkaineen, kantokahvat ja hormin
## kaulus. r = rungon säde, y0..y1 = runko, hormi z:ssa -0,1. runko_m = pelin ohjaama hehkuva aine.
static func kamina(p: Node3D, r: float, y0: float, y1: float, luukku: Vector3, luukku_r: float, runko_m: Material) -> void:
	var prof := [Vector2(0.0, y0 + 0.012), Vector2(r * 0.72, y0), Vector2(r * 0.93, y0 + 0.006), Vector2(r, y0 + 0.032), Vector2(r, y0 + 0.052)]
	var vanne := func(y: float, k: float) -> void:  # pyöreä jäykistevanne
		for j in 7:
			var a := PI * j / 6.0
			prof.append(Vector2(r + k * sin(a), y - 0.011 * cos(a)))
	vanne.call(y0 + 0.066, 0.006)
	prof.append(Vector2(r, y0 + 0.27))
	vanne.call(y0 + 0.285, 0.005)
	prof.append(Vector2(r, y0 + 0.45))
	vanne.call(y0 + 0.465, 0.005)
	prof.append(Vector2(r, y1 - 0.035))
	vanne.call(y1 - 0.022, 0.007)
	prof.append(Vector2(r + 0.001, y1 - 0.004))
	p.add_child(_vaippa(prof, 48, 0.0, 1.0, runko_m))
	# Kansi: reunastaan käännetty ja hieman kupera.
	var kansi := _vaippa([Vector2(r + 0.002, y1 - 0.008), Vector2(r + 0.009, y1 - 0.006), Vector2(r + 0.010, y1 + 0.004), Vector2(r + 0.004, y1 + 0.009), Vector2(r * 0.8, y1 + 0.0105), Vector2(r * 0.4, y1 + 0.0115), Vector2(0.0, y1 + 0.012)], 48, 0.80, 0.95, runko_m)
	p.add_child(kansi)
	# Kaulus hormille laippoineen (z -0,1).
	var kaulus := _vaippa([Vector2(0.088, y1 + 0.008), Vector2(0.088, y1 + 0.016), Vector2(0.070, y1 + 0.018), Vector2(0.066, y1 + 0.026), Vector2(0.065, y1 + 0.066), Vector2(0.069, y1 + 0.070), Vector2(0.069, y1 + 0.078), Vector2(0.058, y1 + 0.080)], 32, 0.30, 0.55, runko_m)
	kaulus.position.z = -0.1
	p.add_child(kaulus)
	var m := Muoto.new()
	var rauta := K.rosteri(Color(0.15, 0.14, 0.13))
	var kulunut := K.rosteri(Color(0.34, 0.33, 0.31))
	# Jalat: kolme taivutettua terästankoa maarenkaaseen, poikkituki puolivälissä.
	m.putki(_keha(0.245, 0.012, 32), 0.008, rauta, 8, 1, true)
	m.putki(_keha(r * 0.86, y0 - 0.004, 32), 0.007, rauta, 8, 1, true)
	for k in 3:
		var a := TAU * k / 3.0 + 0.4
		var d := Vector3(sin(a), 0, cos(a))
		m.putki([d * (r + 0.006) + Vector3(0, y0 + 0.10, 0), d * (r + 0.010) + Vector3(0, y0 + 0.03, 0), d * (r + 0.020) + Vector3(0, y0 * 0.55, 0), d * 0.243 + Vector3(0, 0.026, 0), d * 0.262 + Vector3(0, 0.010, 0)], 0.0085, rauta, 10, 4)
		m.tanko(d * (r + 0.001) + Vector3(0, y0 + 0.088, 0), d * (r + 0.016) + Vector3(0, y0 + 0.088, 0), 0.012, rauta, 0.010, 6)
		m.tanko(d * (r + 0.001) + Vector3(0, y0 + 0.045, 0), d * (r + 0.016) + Vector3(0, y0 + 0.045, 0), 0.012, rauta, 0.010, 6)
	# Kantokahvat kyljissä: korvakkeet niitein ja alas taittuva lenkki.
	for sx: float in [-1.0, 1.0]:
		var y := y1 - 0.115
		for sz: float in [-1.0, 1.0]:
			var o := Vector3(sx * r * 0.955, y, sz * 0.062)
			m.tanko(o, o + Vector3(sx * 0.022, 0, 0), 0.014, rauta, 0.012, 12)
			m.tanko(o + Vector3(sx * 0.020, 0, 0), o + Vector3(sx * 0.026, 0, 0), 0.006, kulunut, 0.004, 8)
		m.putki([Vector3(sx * (r + 0.004), y, -0.072), Vector3(sx * (r + 0.020), y - 0.004, -0.078), Vector3(sx * (r + 0.042), y - 0.024, -0.060), Vector3(sx * (r + 0.046), y - 0.030, 0.0),
			Vector3(sx * (r + 0.042), y - 0.024, 0.060), Vector3(sx * (r + 0.020), y - 0.004, 0.078), Vector3(sx * (r + 0.004), y, 0.072)], 0.0062, kulunut, 8, 4)
	# Luukun kaulus kannessa ja saranakorvakkeet sen takana.
	m.sorvi(luukku + Vector3(0, y1 + 0.008, 0), Vector3.UP, [Vector2(luukku_r + 0.013, 0.0), Vector2(luukku_r + 0.010, 0.0065), Vector2(luukku_r + 0.002, 0.0072), Vector2(luukku_r, 0.002)], rauta, 40)
	for sx: float in [-0.026, 0.026]:
		m.tanko(luukku + Vector3(sx - 0.006, y1 + 0.019, -luukku_r - 0.003), luukku + Vector3(sx + 0.006, y1 + 0.019, -luukku_r - 0.003), 0.0085, kulunut, -1.0, 12)
	m.tanko(luukku + Vector3(-0.040, y1 + 0.019, -luukku_r - 0.003), luukku + Vector3(0.040, y1 + 0.019, -luukku_r - 0.003), 0.004, rauta, -1.0, 8)
	# Kannen kiristysruuvit reunalla ja hormin laipan ruuvit.
	for k in 6:
		var a := TAU * k / 6.0 + 0.5
		m.tanko(Vector3(sin(a) * (r - 0.014), y1 + 0.009, cos(a) * (r - 0.014)), Vector3(sin(a) * (r - 0.014), y1 + 0.0155, cos(a) * (r - 0.014)), 0.0065, kulunut, 0.0055, 6)
	for k in 4:
		var a := TAU * k / 4.0 + 0.78
		m.tanko(Vector3(sin(a) * 0.079, y1 + 0.015, -0.1 + cos(a) * 0.079), Vector3(sin(a) * 0.079, y1 + 0.022, -0.1 + cos(a) * 0.079), 0.005, kulunut, 0.004, 6)
	# Kiinnityslanka salkoon.
	m.putki([Vector3(0.03, y1 - 0.035, -r - 0.004), Vector3(0.05, y1 - 0.03, -0.335), Vector3(0.0, y1 - 0.02, -0.412), Vector3(-0.05, y1 - 0.03, -0.335), Vector3(-0.03, y1 - 0.035, -r - 0.004)], 0.0022, kulunut, 6, 5)
	m.solmu(p, "KaminanRaudat")


static func _keha(r: float, y: float, n: int) -> Array:
	var out := []
	for k in n:
		var a := TAU * k / n
		out.append(Vector3(sin(a) * r, y, cos(a) * r))
	return out


## Hormi kannesta (y0) katon yli: viisi sisäkkäin työnnettyä putkea, joiden suu on kartiona ja sauma pystyssä.
static func hormi(p: Node3D, y0: float, y1: float, mat: Material) -> void:
	var prof := [Vector2(0.056, y0)]
	var osa := 0.47
	var y := y0 + 0.40
	while y < y1 - 0.1:
		prof.append_array([Vector2(0.056, y - 0.045), Vector2(0.0535, y - 0.03), Vector2(0.0535, y - 0.006), Vector2(0.0605, y - 0.006), Vector2(0.0625, y), Vector2(0.0605, y + 0.006), Vector2(0.0585, y + 0.035), Vector2(0.0565, y + 0.05)])
		y += osa
	prof.append(Vector2(0.056, y1))
	var mi := _vaippa(prof, 28, 0.0, 1.0, mat)
	mi.position.z = -0.1
	p.add_child(mi)


## Syöttöluukun kansi saranasolmuun (origo saranassa, kansi +Z:aan): prässätty levy reunoineen ja jousikahva.
static func luukun_kansi(p: Node3D, r: float) -> void:
	var m := Muoto.new()
	var levy := K.rosteri(Color(0.17, 0.14, 0.12))
	var kulunut := K.rosteri(Color(0.36, 0.35, 0.33))
	var o := Vector3(0, 0, r)
	m.sorvi(o, Vector3.UP, [Vector2(0.0, 0.001), Vector2(r + 0.006, 0.001), Vector2(r + 0.012, 0.004), Vector2(r + 0.012, 0.010), Vector2(r + 0.006, 0.0135), Vector2(r * 0.78, 0.0135), Vector2(r * 0.72, 0.0095), Vector2(r * 0.30, 0.0095),
		Vector2(r * 0.22, 0.0125), Vector2(0.0, 0.0130)], levy, 40)
	for sx: float in [-0.026, 0.026]:
		m.levy(Muoto.pyorista([Vector2(-0.004, 0.0), Vector2(0.030, 0.012), Vector2(0.030, 0.0165), Vector2(-0.004, 0.0085)], 0.002, 2), 0.007, 0.001, levy, sx)
	# Kahva: taivutettu tanko ja lämpöä eristävä kierrejousi otteessa.
	m.putki([o + Vector3(-0.036, 0.010, 0.020), o + Vector3(-0.036, 0.034, 0.020), o + Vector3(-0.026, 0.044, 0.020), o + Vector3(0.026, 0.044, 0.020), o + Vector3(0.036, 0.034, 0.020), o + Vector3(0.036, 0.010, 0.020)], 0.0042, kulunut, 8, 4)
	m.jousi(o + Vector3(-0.026, 0.044, 0.020), o + Vector3(0.026, 0.044, 0.020), 0.0075, 0.0016, 11.0, kulunut)
	m.solmu(p, "Luukunkansi")


## Vetoventtiilin kiertyvä kiekko (origo keskellä, +Z ulos): neljä aukkoa (raot ovat pelin hehkuvat osat), sormiura ja siipimutteri.
static func venttiili(p: Node3D) -> void:
	var m := Muoto.new()
	var levy := K.rosteri(Color(0.20, 0.17, 0.15))
	var kulunut := K.rosteri(Color(0.40, 0.39, 0.37))
	m.sorvi(Vector3(0, 0, -0.004), Vector3.BACK, [Vector2(0.0, 0.0), Vector2(0.055, 0.0), Vector2(0.057, 0.002), Vector2(0.057, 0.007), Vector2(0.054, 0.0095), Vector2(0.050, 0.0070), Vector2(0.0, 0.0070)], levy, 40)
	m.sorvi(Vector3(0, 0, 0.002), Vector3.BACK, [Vector2(0.015, 0.0), Vector2(0.015, 0.004), Vector2(0.010, 0.006), Vector2(0.010, 0.022), Vector2(0.008, 0.026), Vector2(0.0, 0.027)], kulunut, 20)
	# Siipimutteri kertoo asennon: siipi vaakaan nollakulmassa.
	for s: float in [-1.0, 1.0]:
		m.loft([Muoto.soikio(Vector3(s * 0.007, 0, 0.022), Vector3(0, 0.0055, 0), Vector3(0, 0, 0.007), 12), Muoto.soikio(Vector3(s * 0.018, 0, 0.026), Vector3(0, 0.0045, 0), Vector3(0, 0, 0.0085), 12),
			Muoto.soikio(Vector3(s * 0.028, 0, 0.029), Vector3(0, 0.0035, 0), Vector3(0, 0, 0.0075), 12), Muoto.soikio(Vector3(s * 0.032, 0, 0.030), Vector3(0, 0.0015, 0), Vector3(0, 0, 0.003), 12)], kulunut)
	m.solmu(p, "Venttiilikiekko")


## Hiilloksen kuvio: vaaleat hehkuvat hiilet tummin raoin (kerrotaan pelin ohjaamalla värillä).
static func hiillos() -> Texture2D:
	if not _kuviot.has("hiillos"):
		var k := FastNoiseLite.new()
		k.noise_type = FastNoiseLite.TYPE_CELLULAR
		k.frequency = 0.07
		k.cellular_return_type = FastNoiseLite.RETURN_DISTANCE2_SUB
		var im := k.get_image(128, 128)
		im.adjust_bcs(1.1, 1.5, 1.0)
		im.generate_mipmaps()
		_kuviot["hiillos"] = ImageTexture.create_from_image(im)
	return _kuviot["hiillos"]


## Sytyke luukulla: rypistetty sanomalehti, näkkileivän palat ja tuohikäppyrä yhtenä kappaleena (peli kutistaa sitä palaessa).
static func sytyke(p: Node3D) -> void:
	var m := Muoto.new()
	var paperi := _aine(Color(0.78, 0.76, 0.70), 0.55)
	var r := []
	for k in 9:
		var f := k / 8.0
		var q := Muoto.soikio(Vector3(-0.045 + 0.075 * f, 0.016, 0.012), Vector3(0, 0, 0.028) * sin(PI * clampf(f, 0.06, 0.94)), Vector3(0, 0.020, 0) * sin(PI * clampf(f, 0.06, 0.94)), 14)
		for i in q.size():
			q[i] += Vector3(0.003 * sin(i * 2.3 + k), 0.004 * sin(i * 3.1 + k * 2.0), 0.004 * cos(i * 2.7 + k * 1.4)) * sin(PI * clampf(f, 0.06, 0.94)) * (0.3 if k == 0 or k == 8 else 1.0)
		r.append(q)
	m.loft(r, paperi, true, 20.0)
	for q: Array in [[Vector3(0.022, 0.010, -0.018), 0.3, 0.12], [Vector3(-0.015, 0.012, -0.030), -0.5, -0.18], [Vector3(0.036, 0.013, 0.022), 1.2, 0.2]]:
		m.tf = Transform3D(Basis(Vector3.UP, q[1]) * Basis(Vector3.BACK, q[2]), q[0])
		m.loft([Muoto.soikio(Vector3(-0.026, 0, 0), Vector3(0, 0, 0.019), Vector3(0, 0.0042, 0), 14, 5.0), Muoto.soikio(Vector3(0.022, 0, 0.004), Vector3(0, 0, 0.016), Vector3(0, 0.0042, 0), 14, 5.0)], _aine(Color(0.66, 0.46, 0.25), 0.6), true, 30.0)
	m.tf = Transform3D.IDENTITY
	m.solmu(p, "Sytyke")


# --- Polttopuut ja ammuslaatikko ------------------------------------------------------------------------------------

## Halko puulajin aineella: ympyrän sektori (0 = kokonainen, muuten asteina) akseli Y:llä keskellä origoa, kuori kaarella.
static func halko(r: float, l: float, sektori: float, siemen: int) -> ArrayMesh:
	var rng := RandomNumberGenerator.new()
	rng.seed = siemen * 97 + 5
	var kehys := []
	for y: float in [-l / 2.0, -l / 2.0 + 0.004, l / 2.0 - 0.004, l / 2.0]:
		var q := PackedVector3Array()
		var rr := r * (0.985 if absf(y) > l / 2.0 - 0.002 else 1.0)
		if sektori <= 0.0:
			for k in 20:
				var a := TAU * k / 20.0
				q.append(Vector3(cos(a) * rr, y, sin(a) * rr))
		else:
			var n := maxi(6, int(sektori / 14.0))
			for k in n + 1:
				var a := deg_to_rad(lerpf(-sektori / 2.0, sektori / 2.0, float(k) / n))
				q.append(Vector3(cos(a) * rr, y, sin(a) * rr))
			if sektori < 170.0:
				q.append(Vector3(0.004, y, 0.0))
		kehys.append(q)
	var m := Muoto.new()
	m.loft(kehys, null, true, 25.0)
	return m.verkko()


## Halkopino solmuun p (halot X:n suunnassa): neljä, kolme ja kaksi halkoa kerroksittain kuten ennenkin, pyöreitä, puolikkaita ja neljänneksiä.
static func halkopino(p: Node3D) -> void:
	var r := 0.065
	var rivit := [4, 3, 2]
	for riv in rivit.size():
		for i in rivit[riv]:
			var s: int = i + riv * 4
			var koivu: bool = (i + riv) % 3 != 1
			var z: float = -0.255 + 0.17 * i - 0.085 * (int(rivit[riv]) - 3)
			var tyyppi: int = (i * 2 + riv) % 3  # 0 kokonainen, 1 puolikkaat vastakkain, 2 neljännes ja puolikas
			var y := 0.066 + riv * 0.122
			var osat := [[0.0, 0.0]]
			if tyyppi == 1:
				osat = [[176.0, 90.0 + 14.0 * i], [176.0, 270.0 + 14.0 * i]]
			elif tyyppi == 2:
				osat = [[176.0, 262.0], [86.0, 35.0], [86.0, 125.0]]
			var hajo := 0.02 * sin(s * 2.7)
			for k in osat.size():
				var o: Array = osat[k]
				var kul := deg_to_rad(o[1])
				var mi := MeshInstance3D.new()
				mi.mesh = halko(r, 0.45 - 0.012 * k, o[0], s * 5 + k)
				mi.material_override = Puupinta.koivu(r, s * 3 + k) if koivu else Puupinta.manty(r, s * 3 + k)
				# Halon oma Y pinon X:ään; sektorin suunta kierretään akselin ympäri.
				var kanta := Basis(Vector3(0, 0, 1), Vector3(1, 0, 0), Vector3(0, 1, 0)) * Basis(Vector3.UP, -kul)
				var rako := Vector3(0, sin(kul), cos(kul)) * (0.0035 if osat.size() > 1 else 0.0)
				mi.transform = Transform3D(Basis(Vector3.UP, 0.05 * sin(s * 1.9)) * kanta, Vector3(hajo + 0.012 * k, y, z) + rako)
				p.add_child(mi)
	# Pilkkeet: ohuita halkaistuja säleitä pinon vieressä.
	var m := Muoto.new()
	for i in 9:
		var z := 0.385 + 0.034 * i + 0.006 * sin(i * 3.0)
		var w := 0.013 + 0.004 * sin(i * 2.3)
		var kork := 0.011 + 0.003 * cos(i * 1.7)
		var kie := 0.10 * sin(i * 4.1)
		var y := kork + (0.022 if i % 4 == 3 else 0.0)
		var ren := []
		for x: float in [-0.135, 0.12]:
			var c := Vector3(x + 0.01 * sin(i * 5.0), y, z + kie * x)
			ren.append(PackedVector3Array([c + Vector3(0, -kork, -w), c + Vector3(0, -kork * 0.8, w), c + Vector3(0, kork, w * 0.7), c + Vector3(0, kork * 0.7, -w * 0.6)]))
		m.tf = Transform3D.IDENTITY
		m.loft(ren, Varusteet.visa(true), true, 10.0)
	m.solmu(p, "Pilkkeet")


## Hiilikoukku: taottu tanko, jonka päässä on silmukka ja kärjessä sivulle taivutettu koukku. Ote origossa, kärki +Y (l).
static func hiilikoukku(p: Node3D, r: float, l: float) -> void:
	var m := Muoto.new()
	var rauta := K.rosteri(Color(0.16, 0.15, 0.14))
	m.tanko(Vector3(0, -0.075, 0), Vector3(0, l - 0.02, 0), r, rauta, r, 12)
	var silmukka := []
	for k in 13:
		var a := PI / 2.0 + TAU * k / 12.0 * 0.94
		silmukka.append(Vector3(cos(a) * 0.019, -0.075 - 0.019 + sin(a) * 0.019, 0))
	m.putki(silmukka, r * 0.8, rauta, 8, 2)
	m.putki([Vector3(0, l - 0.022, 0), Vector3(0, l - 0.004, 0), Vector3(0.006, l + 0.006, 0), Vector3(0.018, l + 0.005, 0), Vector3(0.024, l - 0.006, 0)], r * 0.8, rauta, 8, 4)
	m.solmu(p, "Hiilikoukku")


## Tikkurasia sormien välissä: pituus Y:llä (56 mm), leveys Z:lla poispäin kädestä, raapaisupinnat kapeilla kyljillä, tarra päällä.
static func tikkurasia(p: Node3D) -> void:
	var e := S.Era.new()
	e.laatikko(Vector3(0.0165, 0.056, 0.038), Vector3(0, 0, 0.012), Color(0.72, 0.13, 0.10))
	e.laatikko(Vector3(0.0135, 0.0572, 0.0345), Vector3(0, 0, 0.012), Color(0.82, 0.74, 0.58))
	for sx: float in [-1.0, 1.0]:
		e.laatikko(Vector3(0.0006, 0.042, 0.028), Vector3(sx * 0.0085, 0, 0.012), Color(0.95, 0.88, 0.62))
		e.laatikko(Vector3(0.0004, 0.010, 0.018), Vector3(sx * 0.0089, 0.006, 0.012), Color(0.72, 0.13, 0.10))
	for sz: float in [-1.0, 1.0]:
		e.laatikko(Vector3(0.0105, 0.054, 0.0008), Vector3(0, 0, 0.012 + sz * 0.0192), Color(0.20, 0.11, 0.09))
	e.valmis(p, "Tikkurasia")


## Tulitikku: tikun akseli Y, ote origossa ja raapaisupää -Y (ote). Palauttaa liekin solmun päästä.
static func tulitikku(p: Node3D, r: float, l: float, ote: float) -> Node3D:
	var e := S.Era.new()
	e.laatikko(Vector3(r * 1.7, l, r * 1.7), Vector3(0, l / 2.0 - ote, 0), Color(0.88, 0.76, 0.54))
	e.pallo(r * 1.55, Vector3(0, -ote, 0), Color(0.45, 0.10, 0.08))
	e.pallo(r * 1.4, Vector3(0, r * 1.1 - ote, 0), Color(0.45, 0.10, 0.08))
	e.valmis(p, "Tulitikku")
	var f := liekki(p, 3.0)
	f.position = Vector3(0, -ote, 0)
	return f


## Liekki: pisaran muotoinen kuori ja vaaleampi sydän, huojuu varjostimessa (sama kuin mökin takassa). Tyvi origossa, korkeus noin
## 0,3 m: pienennä solmun skaalalla, jolloin myös huojunta pienenee.
static func liekki(p: Node3D, vaihe: float, r := 0.055, h := 0.30) -> Node3D:
	var n := Node3D.new()
	p.add_child(n)
	for sisa in 2:
		var k := h * (1.0 if sisa == 0 else 0.58)
		var rr := r * (1.0 if sisa == 0 else 0.55)
		var m := Muoto.new()
		var mat := Mokkikoti._liekkimat(k, vaihe + sisa * 0.6, Color(1.0, 0.68, 0.2) if sisa == 0 else Color(1.0, 0.95, 0.68), Color(0.92, 0.26, 0.05) if sisa == 0 else Color(1.0, 0.72, 0.22))
		m.sorvi(Vector3.ZERO, Vector3.UP, [Vector2(0, 0), Vector2(rr * 0.7, k * 0.03), Vector2(rr, k * 0.16), Vector2(rr * 0.82, k * 0.36), Vector2(rr * 0.5, k * 0.6), Vector2(rr * 0.2, k * 0.84), Vector2(0, k)], mat, 12, 80.0)
		var mi := m.solmu(n, "Liekki")
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.position.z = sisa * r * 0.55  # sydän kameraa kohti (ovi +Z)
	return n


## Kipinävahdin istuin: sahattu kuusipölkky, origo kannen keskellä. Kylki ei ole täysin pyöreä, ja kannessa näkyvät vuosirenkaat.
static func istuinpolkky(p: Node3D, r: float, h: float) -> void:
	var m := Muoto.new()
	var rengas := func(y: float, k: float) -> PackedVector3Array:
		var q := PackedVector3Array()
		for i in 28:
			var a := TAU * i / 28.0
			var rr := r * k * (1.0 + 0.02 * sin(a * 3.0 + 0.7) + 0.012 * sin(a * 7.0))
			q.append(Vector3(cos(a) * rr, y, sin(a) * rr))
		return q
	m.loft([rengas.call(-h - 0.01, 1.06), rengas.call(-h * 0.6, 1.0), rengas.call(-0.014, 0.99), rengas.call(-0.004, 0.975), rengas.call(-0.001, 0.95)], Puupinta.manty(r, 21), false, 60.0)
	m.kansi(rengas.call(-0.001, 0.95), Vector3.UP, _aine(Color(0.70, 0.56, 0.37), 0.35))
	m.solmu(p, "Istuinpolkky")
	var e := S.Era.new()
	for i in 6:
		var rr := r * (0.14 + 0.14 * i)
		for k in 24:
			var a := TAU * k / 24.0
			e.laatikko(Vector3(rr * 0.268, 0.0008, 0.0016), Vector3(cos(a) * rr, -0.0006, sin(a) * rr), Color(0.50, 0.36, 0.21), Vector3(0, -rad_to_deg(a) + 90.0, 0))
	for i in 4:  # kuivumishalkeamat
		var a := i * 1.7 + 0.4
		e.laatikko(Vector3(r * 0.55, 0.0012, 0.0024), Vector3(cos(a) * r * 0.55, -0.0004, sin(a) * r * 0.55), Color(0.20, 0.14, 0.09), Vector3(0, -rad_to_deg(a), 0))
	e.valmis(p, "Polkyn renkaat")


## Vahdin puulaatikko pölkyn vieressä: karkea lautalaatikko, jossa halot ja pilkkeet ovat pystyssä (yläpää 0,45 m), jotta istuja saa
## ne käteensä. Origo lattialla keskellä.
const PUULAATIKKO_K := 0.27
static func puulaatikko(p: Node3D) -> void:
	var lauta := Color(0.50, 0.40, 0.28)
	for k in 3:
		for sz: float in [-1.0, 1.0]:
			S.puu(p, Vector3(0.36, 0.084, 0.016), Vector3(0, 0.048 + k * 0.089, sz * 0.132), lauta.darkened(0.07 * ((k + int(sz) + 1) % 3)), Vector3(0, 0, 0.6 * sin(k * 3.0 + sz)), 0.9)
		for sx: float in [-1.0, 1.0]:
			S.puu(p, Vector3(0.016, 0.084, 0.248), Vector3(sx * 0.171, 0.048 + k * 0.089, 0), lauta.darkened(0.06 * ((k + 1) % 2)), Vector3.ZERO, 0.9)
	S.puu(p, Vector3(0.34, 0.012, 0.25), Vector3(0, 0.010, 0), lauta.darkened(0.3))
	for i in 5:
		var mi := MeshInstance3D.new()
		var r := 0.041 + 0.003 * sin(i * 2.0)
		mi.mesh = halko(r, 0.40, [0.0, 176.0, 0.0, 176.0, 0.0][i], 60 + i)
		mi.material_override = Puupinta.koivu(r, 60 + i) if i % 3 != 1 else Puupinta.manty(r, 60 + i)
		mi.transform = Transform3D(Basis.from_euler(Vector3(0.05 * sin(i * 2.1), i * 1.3, 0.05 * cos(i * 1.7))), Vector3([-0.11, -0.02, 0.02, -0.10, 0.11][i], 0.218 + 0.006 * sin(i * 4.0), [-0.06, -0.075, 0.03, 0.055, -0.055][i]))
		p.add_child(mi)
	var m := Muoto.new()
	for i in 7:
		var x := 0.075 + 0.026 * (i % 3)
		var z := 0.028 + 0.028 * floorf(i / 3.0)
		var w := 0.010 + 0.002 * sin(i * 2.3)
		var ren := []
		for y: float in [0.018, 0.40 + 0.02 * sin(i * 2.9)]:
			var c := Vector3(x + 0.03 * sin(i * 1.9) * (y - 0.2), y, z + 0.03 * cos(i * 2.7) * (y - 0.2))
			ren.append(PackedVector3Array([c + Vector3(-w, 0, -w), c + Vector3(w, 0, -w * 0.8), c + Vector3(w * 0.7, 0, w), c + Vector3(-w * 0.6, 0, w * 0.7)]))
		m.loft(ren, Varusteet.visa(true), true, 10.0)
	m.solmu(p, "Laatikon pilkkeet")


## Ammuslaatikko (0,70 x 0,34 x 0,40 m, origo pohjassa): maalattuja lautoja, metallikulmat, salvat ja köysikahvat. Kannella näkkileipää,
## kenkälankki, tulitikut, sanomalehti ja kynttilänpätkä samoilla paikoilla kuin ennen.
static func ammuslaatikko(p: Node3D) -> void:
	var vih := Color(0.30, 0.34, 0.21)
	var rauta := K.rosteri(Color(0.20, 0.20, 0.18))
	var m := Muoto.new()
	for sz: float in [-1.0, 1.0]:  # pitkät sivut: kolme lautaa
		for k in 3:
			S.puu(p, Vector3(0.70, 0.099, 0.018), Vector3(0, 0.055 + k * 0.1015, sz * 0.191), vih.darkened(0.04 * ((k + int(sz)) % 3)), Vector3.ZERO, 0.8)
		for sx: float in [-0.27, 0.27]:  # pystylistat
			S.puu(p, Vector3(0.055, 0.30, 0.016), Vector3(sx, 0.158, sz * 0.207), vih.darkened(0.10), Vector3.ZERO, 0.8)
	for sx: float in [-1.0, 1.0]:
		for k in 3:
			S.puu(p, Vector3(0.018, 0.099, 0.364), Vector3(sx * 0.341, 0.055 + k * 0.1015, 0), vih.darkened(0.05 * (k % 2)), Vector3.ZERO, 0.8)
		S.puu(p, Vector3(0.020, 0.040, 0.30), Vector3(sx * 0.360, 0.235, 0), vih.darkened(0.12), Vector3.ZERO, 0.8)
		m.putki([Vector3(sx * 0.368, 0.235, -0.10), Vector3(sx * 0.392, 0.215, -0.095), Vector3(sx * 0.398, 0.165, -0.04), Vector3(sx * 0.398, 0.160, 0.04), Vector3(sx * 0.392, 0.215, 0.095), Vector3(sx * 0.368, 0.235, 0.10)], 0.009, _aine(NARU.darkened(0.2)), 8, 5)
	S.puu(p, Vector3(0.66, 0.012, 0.36), Vector3(0, 0.012, 0), vih.darkened(0.3))
	for k in 3:  # kansi: kolme lautaa ja reunalista, yläpinta 0,350
		S.puu(p, Vector3(0.72, 0.020, 0.138), Vector3(0, 0.340, (k - 1) * 0.1405), vih.lightened(0.05).darkened(0.05 * (k % 2)), Vector3.ZERO, 0.85)
	S.puu(p, Vector3(0.72, 0.016, 0.010), Vector3(0, 0.322, 0.213), vih.darkened(0.08))
	for sx: float in [-1.0, 1.0]:  # kulmaraudat ja salvat
		for sz: float in [-1.0, 1.0]:
			S.laatikko(p, Vector3(0.045, 0.036, 0.003), Vector3(sx * 0.328, 0.030, sz * 0.2015), rauta)
			S.laatikko(p, Vector3(0.003, 0.036, 0.045), Vector3(sx * 0.3515, 0.030, sz * 0.178), rauta)
		S.laatikko(p, Vector3(0.030, 0.070, 0.004), Vector3(sx * 0.17, 0.300, 0.2175), rauta)
		m.putki([Vector3(sx * 0.17 - 0.016, 0.312, 0.221), Vector3(sx * 0.17 - 0.016, 0.262, 0.226), Vector3(sx * 0.17 + 0.016, 0.262, 0.226), Vector3(sx * 0.17 + 0.016, 0.312, 0.221)], 0.0028, rauta, 6, 1)
	# Keltainen tunnusraita kuten ennen, maalattuna etulautaan.
	S.laatikko(p, Vector3(0.20, 0.040, 0.002), Vector3(0, 0.158, 0.2005), K.pahvi(Color(0.80, 0.70, 0.20)))
	var top := 0.350
	# Näkkileipää: aukaistu paperikääre, josta työntyy viisi leipää.
	var kaare := _aine(Color(0.80, 0.63, 0.34), 0.8)
	m.tf = Transform3D(Basis(Vector3.UP, 0.12), Vector3(-0.22, top, -0.02))
	m.loft([Muoto.soikio(Vector3(-0.105, 0.036, 0), Vector3(0, 0, 0.070), Vector3(0, 0.0355, 0), 28, 9.0), Muoto.soikio(Vector3(0.045, 0.036, 0), Vector3(0, 0, 0.070), Vector3(0, 0.0355, 0), 28, 9.0),
		Muoto.soikio(Vector3(0.066, 0.036, 0), Vector3(0, 0, 0.074), Vector3(0, 0.038, 0), 28, 7.0)], kaare, true, 60.0)
	m.loft([Muoto.soikio(Vector3(-0.075, 0.0365, 0), Vector3(0, 0, 0.0706), Vector3(0, 0.0361, 0), 28, 9.0), Muoto.soikio(Vector3(0.018, 0.0365, 0), Vector3(0, 0, 0.0706), Vector3(0, 0.0361, 0), 28, 9.0)], _aine(Color(0.62, 0.16, 0.12), 0.8), false, 60.0)
	for k in 5:
		var c := Color(0.66, 0.47, 0.27).darkened(0.05 * (k % 2))
		m.loft([Muoto.soikio(Vector3(0.04, 0.008 + k * 0.0135, 0), Vector3(0, 0, 0.064), Vector3(0, 0.0052, 0), 20, 6.0), Muoto.soikio(Vector3(0.112 + 0.006 * sin(k * 2.0), 0.008 + k * 0.0135, 0), Vector3(0, 0, 0.063), Vector3(0, 0.0052, 0), 20, 6.0)], _aine(c, 0.6), true, 40.0)
	m.tf = Transform3D.IDENTITY
	# Kenkälankki: litteä peltirasia, kansi keltarenkain.
	m.sorvi(Vector3(0, top, 0), Vector3.UP, [Vector2(0.0, 0.0), Vector2(0.048, 0.0), Vector2(0.050, 0.003), Vector2(0.050, 0.018), Vector2(0.0485, 0.019)], K.rosteri(Color(0.13, 0.13, 0.13)), 32)
	m.sorvi(Vector3(0, top, 0), Vector3.UP, [Vector2(0.0485, 0.0185), Vector2(0.052, 0.019), Vector2(0.052, 0.033), Vector2(0.049, 0.036), Vector2(0.040, 0.0365)], K.rosteri(Color(0.75, 0.60, 0.14)), 32)
	m.sorvi(Vector3(0, top, 0), Vector3.UP, [Vector2(0.040, 0.0365), Vector2(0.038, 0.0350), Vector2(0.0, 0.0355)], K.rosteri(Color(0.10, 0.10, 0.10)), 32)
	m.loft([Muoto.soikio(Vector3(0.052, top + 0.018, 0.0), Vector3(0, 0.005, 0), Vector3(0, 0, 0.003), 8), Muoto.soikio(Vector3(0.064, top + 0.018, 0.0), Vector3(0, 0.008, 0), Vector3(0, 0, 0.002), 8)], rauta)
	# Tulitikkurasia raollaan, tikkuja vieressä.
	var e := S.Era.new()
	e.laatikko(Vector3(0.056, 0.017, 0.038), Vector3(0.20, top + 0.0085, 0.08), Color(0.72, 0.13, 0.10), Vector3(0, 14, 0))
	e.laatikko(Vector3(0.052, 0.013, 0.034), Vector3(0.2135, top + 0.0085, 0.0767), Color(0.82, 0.74, 0.58), Vector3(0, 14, 0))
	e.laatikko(Vector3(0.036, 0.0006, 0.022), Vector3(0.199, top + 0.0174, 0.0803), Color(0.95, 0.88, 0.62), Vector3(0, 14, 0))
	e.laatikko(Vector3(0.054, 0.010, 0.0006), Vector3(0.2047, top + 0.0085, 0.0992), Color(0.20, 0.11, 0.09), Vector3(0, 14, 0))
	for k in 5:
		var a := 20.0 + 37.0 * k
		var c := Vector3(0.265 + 0.012 * sin(k * 2.0), top + 0.0012 + 0.0012 * (k % 2), 0.085 + 0.014 * cos(k * 3.0))
		e.laatikko(Vector3(0.042, 0.0021, 0.0021), c, Color(0.86, 0.74, 0.52), Vector3(0, a, 0))
		e.pallo(0.0018, c + Vector3(cos(deg_to_rad(a)), 0, -sin(deg_to_rad(a))) * 0.021, Color(0.45, 0.10, 0.08))
	# Sanomalehti taitettuna: palstat ja kuva painettuina viivoina, reuna revitty sytykkeeksi.
	var k0 := Basis(Vector3.UP, deg_to_rad(20.0))
	var o := Vector3(0.14, top, -0.1)
	for k in 5:
		e.b.add(B.boxm(Vector3(0.222 - 0.002 * k, 0.0022, 0.158 + 0.0012 * k)), Transform3D(k0 * Basis(Vector3.UP, 0.012 * sin(k * 2.0)), o + Vector3(0, 0.0012 + 0.0023 * k, 0)), Color(0.80, 0.79, 0.74).darkened(0.05 * (k % 2)))
	var y := o.y + 0.0118
	e.b.add(B.boxm(Vector3(0.18, 0.0004, 0.016)), Transform3D(k0, Vector3(o.x, y, o.z) + k0 * Vector3(0, 0, -0.060)), Color(0.16, 0.16, 0.17))
	e.b.add(B.boxm(Vector3(0.088, 0.0004, 0.055)), Transform3D(k0, Vector3(o.x, y, o.z) + k0 * Vector3(-0.048, 0, -0.018)), Color(0.42, 0.42, 0.42))
	for k in 9:
		for pal in 2:
			if pal == 0 and k < 5:
				continue
			e.b.add(B.boxm(Vector3(0.086 - 0.018 * float((k * 7) % 3) * 0.5, 0.0004, 0.0032)), Transform3D(k0, Vector3(o.x, y, o.z) + k0 * Vector3(-0.048 + 0.098 * pal, 0, -0.040 + 0.0125 * k)), Color(0.34, 0.34, 0.35))
	e.valmis(p, "Pikkutavarat")
	# Kynttilänpätkä omassa steariinissaan.
	m.sorvi(Vector3(0.28, top, -0.05), Vector3.UP, [Vector2(0.0, 0.0), Vector2(0.032, 0.0), Vector2(0.029, 0.004), Vector2(0.018, 0.007), Vector2(0.0155, 0.014), Vector2(0.0150, 0.060), Vector2(0.0135, 0.066), Vector2(0.006, 0.062), Vector2(0.0, 0.062)], _aine(Color(0.92, 0.90, 0.80), 0.92), 20)
	m.tanko(Vector3(0.28, top + 0.061, -0.05), Vector3(0.281, top + 0.072, -0.05), 0.0011, _aine(Color(0.06, 0.05, 0.05)), -1.0, 5)
	m.solmu(p, "Laatikon tavarat")
