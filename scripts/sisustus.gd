## Julkisten sisätilojen pinnat, ikkunat, ovet ja kalusteet (docs/sisatilat.md): sama taso kuin kämpissä (kamppa_interior.gd), ja
## samat materiaalit (kalusteet.gd). Staattiset rakentajat palauttavat Node3D:n tai lisäävät osat annettuun solmuun.
## Sopimus kuten kalusteissa: juuri lattian tasolla (y = 0) ja keskellä, paikallinen +Z on etupuoli. Seinäesineiden takapinta on
## z = 0. Aseta paikalleen aseta():lla (etu = huoneeseen päin).
## Paljon pieniä samanlaisia esineitä (lääkepakkaukset, kirjat, lehdet) kootaan yhteen verkkoon Era-luokalla: yksi piirtokutsu.
## Käyttö: const S := preload("res://scripts/sisustus.gd")

const B := preload("res://scripts/build.gd")
const K := preload("res://scripts/kalusteet.gd")
const Muoto := preload("res://scripts/muoto.gd")
const Kyltit := preload("res://scripts/kyltit.gd")

const T := 0.14  # seinän paksuus
const ETU_H := 0.6  # matala etuseinä kameran puolella

static var _pinnat := {}


## Monta pientä osaa yhdeksi verkoksi verteksivärein.
class Era:
	var b := B.Batch.new()

	func laatikko(koko: Vector3, pos: Vector3, c: Color, rot := Vector3.ZERO) -> void:
		b.add(B.boxm(koko), Transform3D(Basis.from_euler(rot * PI / 180.0), pos), c)

	func lierio(yla: float, ala: float, h: float, pos: Vector3, c: Color, rot := Vector3.ZERO, sivut := 10) -> void:
		b.add(B.cyl(yla, ala, h, sivut), Transform3D(Basis.from_euler(rot * PI / 180.0), pos), c)

	func pallo(r: float, pos: Vector3, c: Color, mitat := Vector3.ONE) -> void:
		b.add(B.sphere(r, 8), Transform3D(Basis.from_scale(mitat), pos), c)

	func valmis(p: Node3D, nimi := "Era", mat: Material = null) -> MeshInstance3D:
		if b.is_empty():
			return null
		var mi := MeshInstance3D.new()
		mi.name = nimi
		mi.mesh = b.commit()
		mi.material_override = mat if mat != null else B.vcol_srgb_mat()
		p.add_child(mi)
		return mi


# --- Apurit ---------------------------------------------------------------------------------------------------------

## Solmu paikalleen; paikallinen +Z kääntyy suuntaan etu.
static func aseta(p: Node3D, n: Node3D, pos: Vector3, etu := Vector3(0, 0, 1)) -> Node3D:
	n.position = pos
	n.rotation.y = atan2(etu.x, etu.z)
	p.add_child(n)
	return n


static func osa(p: Node3D, m: Mesh, pos: Vector3, mat: Material, rot := Vector3.ZERO) -> MeshInstance3D:
	return K._osa(p, m, pos, mat, rot)


static func laatikko(p: Node3D, koko: Vector3, pos: Vector3, mat: Material, rot := Vector3.ZERO) -> MeshInstance3D:
	return K._osa(p, B.boxm(koko), pos, mat, rot)


## Puulaatikko: syyt pisimmän sivun suuntaan.
static func puu(p: Node3D, koko: Vector3, pos: Vector3, c: Color, rot := Vector3.ZERO, karheus := 0.5) -> MeshInstance3D:
	var a := 0 if koko.x >= koko.y and koko.x >= koko.z else (1 if koko.y >= koko.z else 2)
	return K._osa(p, B.boxm(koko), pos, K.puu(c, a, karheus), rot)


static func este(p: Node3D, koko: Vector3, pos: Vector3) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.position = pos
	body.add_child(B.box_shape(koko))
	p.add_child(body)
	return body


static func valo(p: Node3D, pos: Vector3, c: Color, energia: float, kantama: float, varjot := false) -> OmniLight3D:
	var l := OmniLight3D.new()
	l.position = pos
	l.light_color = c
	l.light_energy = energia
	l.omni_range = kantama
	l.shadow_enabled = varjot
	p.add_child(l)
	return l


## Pinta huoneen kehyksessä: varjostimen ofs = paikka, joten kuvio jatkuu palasta toiseen.
static func pinta(p: Node3D, koko: Vector3, pos: Vector3, mat: ShaderMaterial) -> MeshInstance3D:
	var m := mat.duplicate() as ShaderMaterial
	m.set_shader_parameter("ofs", pos)
	return laatikko(p, koko, pos, m)


## Pienet osat yhteen: saman materiaalin perusmuodot (emali, kromi, B.mat, hehku) yhdeksi verkoksi, jolloin huone piirtyy murto-osalla
## kutsuista. Kutsutaan rakentamisen lopuksi ennen hahmoja. Ulkopuolelle jäävät puun ja kankaan varjostimet (syyt osan omassa
## kehyksessä), läpinäkyvät, skriptilliset solmut lapsineen sekä meta "liikkuu" -solmut lapsineen. Pehmeät osat (meta "pehmea",
## läpimenotarkistus) yhdistetään omaksi verkokseen, joka säilyttää merkinnän. Palauttaa poistettujen määrän.
static func yhdista(juuri: Node3D) -> int:
	var erat := {}
	_keraa(juuri, Transform3D.IDENTITY, erat)
	var n := 0
	for avain: Array in erat:
		var osat: Array = erat[avain]
		if osat.size() < 2:
			continue
		var b := B.Batch.new()
		for o: Array in osat:
			b.add((o[0] as MeshInstance3D).mesh as PrimitiveMesh, o[1], Color.WHITE)
			(o[0] as MeshInstance3D).get_parent().remove_child(o[0])
			(o[0] as MeshInstance3D).free()
			n += 1
		var mi := MeshInstance3D.new()
		mi.name = "Yhdistetty"
		mi.mesh = b.commit()
		mi.material_override = avain[0]
		mi.cast_shadow = avain[1]
		if typeof(avain[2]) != TYPE_BOOL or avain[2]:
			mi.set_meta("pehmea", avain[2])
		juuri.add_child(mi)
	vain_lahelta(juuri)
	return n


## Huone piirretään vain, kun kamera on alle m metrin päässä: pelin sisätilat ovat 800 m:n ruudukossa (main.gd *_INT_POS), eivätkä ne saa näkyä
## toistensa ikkunoista eivätkä kuormittaa piirtoa. Kutsutaan rakentamisen lopuksi; yhdista tekee tämän itse.
static func vain_lahelta(juuri: Node3D, m := 300.0) -> void:
	for g: GeometryInstance3D in juuri.find_children("*", "GeometryInstance3D", true, false):
		if g.visibility_range_end <= 0.0:
			g.visibility_range_end = m
	for l: Light3D in juuri.find_children("*", "OmniLight3D", true, false) + juuri.find_children("*", "SpotLight3D", true, false):
		if not l.distance_fade_enabled:
			l.distance_fade_enabled = true
			l.distance_fade_begin = m - 60.0
			l.distance_fade_length = 60.0


static func _keraa(s: Node, xf: Transform3D, erat: Dictionary) -> void:
	for c in s.get_children():
		if c.get_script() != null or c.has_meta("liikkuu") or not (c is Node3D) or not (c as Node3D).visible:
			continue
		var t := xf * (c as Node3D).transform
		var mi := c as MeshInstance3D
		var m: StandardMaterial3D = (mi.material_override as StandardMaterial3D) if mi != null else null
		if m != null and mi.mesh is PrimitiveMesh and mi.get_child_count() == 0 and m.transparency == BaseMaterial3D.TRANSPARENCY_DISABLED:
			var avain := [m, mi.cast_shadow, mi.get_meta("pehmea", false)]
			if not erat.has(avain):
				erat[avain] = []
			erat[avain].append([mi, t])
		else:
			_keraa(c, t, erat)


# --- Huoneen kuori --------------------------------------------------------------------------------------------------

## Lattia (yläpinta y = 0) ja sen alla tumma tausta, jota vasten huone näkyy yläkamerasta.
static func lattia(p: Node3D, half: Vector2, mat: ShaderMaterial, tausta := true) -> void:
	pinta(p, Vector3(half.x * 2.0 + 2.0 * T, 0.1, half.y * 2.0 + 2.0 * T), Vector3(0, -0.05, 0), mat)
	if tausta:
		B.mesh(p, B.boxm(Vector3(80, 0.2, 80)), Vector3(0, -0.4, 0), Color(0.03, 0.03, 0.035))


## Seinä huoneen reunalla: a -> b on sisäpinnan viiva (x, z), ja huone on kulkusuunnasta oikealla (sisäpuoli). aukot =
## [[u0, u1, y0, y1], ...] matkana a:sta. Törmäys koko matkalla paitsi lattiasta alkavissa aukoissa. tormays_h: törmäyksen korkeus.
static func seina(p: Node3D, a: Vector2, b: Vector2, h: float, mat: ShaderMaterial, aukot := [], tormays_h := 3.0) -> void:
	var d := (b - a).normalized()
	var ulos := Vector2(d.y, -d.x)  # huoneesta poispäin
	var pit := a.distance_to(b)
	var pala := func(u0: float, u1: float, y0: float, y1: float, este_on: bool) -> void:
		if u1 - u0 < 0.002 or y1 - y0 < 0.002:
			return
		var c := a + d * (u0 + u1) / 2.0 + ulos * T / 2.0
		var koko := Vector3(absf(d.x) * (u1 - u0) + absf(d.y) * T, y1 - y0, absf(d.y) * (u1 - u0) + absf(d.x) * T)
		pinta(p, koko, Vector3(c.x, (y0 + y1) / 2.0, c.y), mat)
		if este_on:
			var eh := maxf(tormays_h, y1) if y0 < 0.01 else y1 - y0
			este(p, Vector3(koko.x, eh, koko.z), Vector3(c.x, y0 + eh / 2.0, c.y))
	var js: Array = aukot.duplicate()
	js.sort_custom(func(m: Array, n: Array) -> bool: return m[0] < n[0])
	# Päät ulottuvat nurkkien yli (seinän paksuus), jotta nurkkaan ei jää rakoa.
	var u := -T
	for w: Array in js:
		pala.call(u, w[0], 0.0, h, true)
		pala.call(w[0], w[1], 0.0, w[2], true)
		pala.call(w[0], w[1], w[3], h, false)
		u = w[1]
	pala.call(u, pit + T, 0.0, h, true)


## Lista seinää pitkin (jalkalista, tuolilista, kattolista) a -> b sisäpinnalla, aukot [[u0, u1], ...] jätetään auki.
static func lista(p: Node3D, a: Vector2, b: Vector2, y: float, korkeus: float, syvyys: float, c: Color, aukot := []) -> void:
	var d := (b - a).normalized()
	var sis := Vector2(-d.y, d.x)
	var u := 0.0
	var js: Array = aukot.duplicate()
	js.sort_custom(func(m: Array, n: Array) -> bool: return m[0] < n[0])
	js.append([a.distance_to(b), 0.0])
	for w: Array in js:
		var l: float = w[0] - u
		if l > 0.01:
			var k := a + d * (u + l / 2.0) + sis * syvyys / 2.0
			puu(p, Vector3(absf(d.x) * l + absf(d.y) * syvyys, korkeus, absf(d.y) * l + absf(d.x) * syvyys), Vector3(k.x, y + korkeus / 2.0, k.y), c)
		u = w[1]


## Katto, joka näkyy vain alhaalta (yksipuolinen): yläkamera katsoo sen läpi, mutta huoneen sisällä käyvä lähikamera ei näe
## taivasta seinien yläpuolella (V-755). keski = katon keskikohta sisäpinnan korkeudella.
static func katto(p: Node3D, half: Vector2, keski: Vector3, c := Color(0.86, 0.84, 0.78)) -> MeshInstance3D:
	var q := QuadMesh.new()
	q.size = half * 2.0
	var mi := MeshInstance3D.new()
	mi.name = "Katto"
	mi.mesh = q
	mi.material_override = B.mat(c)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.rotation_degrees.x = 90.0
	mi.position = keski
	p.add_child(mi)
	return mi


## Suorakaiteen muotoinen huone: lattia, taka- ja sivuseinät, matala etuseinä ja jalkalistat. aukot = {"taka": [...], "vasen": [...],
## "oikea": [...], "etu": [...]}, u mitataan: taka ja etu x:n suuntaan vasemmasta nurkasta, vasen ja oikea takaseinästä (-Z) eteen.
static func huone(p: Node3D, half: Vector2, h: float, lattia_mat: ShaderMaterial, seina_mat: ShaderMaterial, aukot := {},
		lista_c := Color(0.4, 0.27, 0.16), etu_h := ETU_H, lista_h := 0.09) -> void:
	lattia(p, half, lattia_mat)
	var syv := half.y * 2.0
	var lev := half.x * 2.0
	var kaanna := func(l: Array, pit: float) -> Array:  # sama aukko vastakkaiseen kulkusuuntaan
		return l.map(func(w: Array) -> Array: return [pit - w[1], pit - w[0], w[2], w[3]])
	var taka: Array = aukot.get("taka", [])
	var vasen: Array = aukot.get("vasen", [])
	var oikea: Array = aukot.get("oikea", [])
	var etu: Array = aukot.get("etu", []).map(func(w: Array) -> Array: return [w[0], w[1], 0.0, etu_h])
	var vt := Vector2(-half.x, -half.y)
	var ot := Vector2(half.x, -half.y)
	var ve := Vector2(-half.x, half.y)
	var oe := Vector2(half.x, half.y)
	# Kulkusuunta myötäpäivään ylhäältä katsottuna: huone jää oikealle (x oikealle, z alas).
	var sivut := [[vt, ot, h, taka], [ot, oe, h, oikea], [oe, ve, etu_h, kaanna.call(etu, lev)], [ve, vt, h, kaanna.call(vasen, syv)]]
	for s: Array in sivut:
		var au: Array = s[3]
		seina(p, s[0], s[1], s[2], seina_mat, au)
		if lista_h > 0.0:
			lista(p, s[0], s[1], 0.0, lista_h, 0.016, lista_c,
				au.filter(func(w: Array) -> bool: return w[2] < 0.05).map(func(w: Array) -> Array: return [w[0] - 0.07, w[1] + 0.07]))


## Paikka ja suunta seinällä huone():n aukkojen mitoilla: [paikka lattian tasolla, etu huoneeseen]. sivu "taka", "vasen", "oikea", "etu".
static func seinalla(half: Vector2, sivu: String, u: float, y := 0.0) -> Array:
	match sivu:
		"taka":
			return [Vector3(-half.x + u, y, -half.y), Vector3(0, 0, 1)]
		"etu":
			return [Vector3(-half.x + u, y, half.y), Vector3(0, 0, -1)]
		"vasen":
			return [Vector3(-half.x, y, -half.y + u), Vector3(1, 0, 0)]
	return [Vector3(half.x, y, -half.y + u), Vector3(-1, 0, 0)]


# --- Ikkunat ja ovet ------------------------------------------------------------------------------------------------

## Ikkuna aukkoon w x h (juuri aukon keskellä alareunassa seinän sisäpinnalla, +Z huoneeseen): karmi, puitteet nx x ny, lasi,
## ikkunalauta, saranat ja salpa ja lasin takana maisema: taivas, puut ja (o.maisema "katu") talorivi. Palauttaa solmun, jonka
## meta "taivas" = [taivaan materiaali, metsän materiaali] (paivita_taivas).
static func ikkuna(w: float, h: float, nx := 2, ny := 1, c := Color(0.95, 0.94, 0.9), o := {}) -> Node3D:
	var n := Node3D.new()
	n.name = "Ikkuna"
	var m := K.emali(c)
	var k := 0.06
	var zc := -T / 2.0
	laatikko(n, Vector3(w, k, T), Vector3(0, h - k / 2.0, zc), m)
	laatikko(n, Vector3(w, k, T), Vector3(0, k / 2.0, zc), m)
	for sx: float in [-1.0, 1.0]:
		laatikko(n, Vector3(k, h, T), Vector3(sx * (w - k) / 2.0, h / 2.0, zc), m)
		# Vuorilaudat seinän pinnassa
		laatikko(n, Vector3(0.07, h + 0.14, 0.018), Vector3(sx * (w / 2.0 + 0.03), h / 2.0, 0.009), m)
	laatikko(n, Vector3(w + 0.13, 0.07, 0.018), Vector3(0, h + 0.03, 0.009), m)
	for i in range(1, nx):
		laatikko(n, Vector3(0.055, h - 2.0 * k, 0.07), Vector3(-w / 2.0 + w * i / nx, h / 2.0, zc + 0.02), m)
		laatikko(n, Vector3(0.018, 0.1, 0.03), Vector3(-w / 2.0 + w * i / nx, h * 0.45, zc + 0.065), K.kromi())
	for j in range(1, ny):
		laatikko(n, Vector3(w - 2.0 * k, 0.035, 0.05), Vector3(0, h * j / ny, zc + 0.02), m)
	laatikko(n, Vector3(w - 2.0 * k, h - 2.0 * k, 0.006), Vector3(0, h / 2.0, zc), K.lasi(Color(0.78, 0.86, 0.95), o.get("lasi", 0.2)))
	if o.get("lauta", true):
		puu(n, Vector3(w + 0.14, 0.028, 0.2), Vector3(0, -0.014, 0.05), o.get("lauta_c", Color(0.86, 0.83, 0.76)))
	n.set_meta("taivas", _maisema(n, Vector2(w, h)))
	return n


## Lasin takana näkyvä maisema: taivas ja kuusikon latvarivi (alareunan keskipiste p, koko k). maa = pihan osuus korkeudesta (ovet,
## joissa lasi ulottuu alas). Palauttaa materiaalit [taivas, metsä, piha, taempi metsä].
static func _maisema(n: Node3D, k: Vector2, p := Vector3.ZERO, maa := 0.0) -> Array:
	var w := k.x
	var h := k.y
	var taivas := B.unshaded(Color(0.7, 0.81, 0.92))
	var metsa := B.unshaded(Color(0.17, 0.27, 0.18))
	var zt := -T - 0.05
	laatikko(n, Vector3(w + 0.3, h + 0.3, 0.01), p + Vector3(0, h / 2.0, zt), taivas).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var piha := B.unshaded(Color(0.47, 0.47, 0.44))
	if maa > 0.0:
		laatikko(n, Vector3(w + 0.3, h * maa, 0.002), p + Vector3(0, h * maa / 2.0, zt + 0.02), piha).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var e := Era.new()
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(Vector3(w, h, 3))
	var y0 := h * maa
	var hh := minf(h, 1.6)
	var tyvi := 0.2 * hh
	# Taempi metsänreuna haaleampana ja tasaisempana, edessä eri korkuisia kuusia (alaosa leveä, joten latvojen välit jäävät mataliksi).
	var taka := B.unshaded(Color(0.4, 0.5, 0.5))
	var e2 := Era.new()
	var x := -w / 2.0 - 0.1
	while x < w / 2.0 + 0.1:
		var kork := hh * rng.randf_range(0.3, 0.4)
		e2.laatikko(Vector3(0.08, kork, 0.004), Vector3(x, y0 + kork / 2.0, 0), Color.WHITE)
		e2.lierio(0.0, 0.06, 0.09, Vector3(x, y0 + kork + 0.04, 0), Color.WHITE, Vector3.ZERO, 4)
		x += 0.06
	x = -w / 2.0 - 0.1
	while x < w / 2.0 + 0.1:
		var lev := rng.randf_range(0.1, 0.17)
		var kork := hh * rng.randf_range(0.14, 0.36)
		e.laatikko(Vector3(lev * 1.3, tyvi + kork * 0.3 + 0.1, 0.004), Vector3(x, y0 + (tyvi + kork * 0.3 - 0.1) / 2.0, 0), Color.WHITE)
		e.lierio(0.0, lev * 0.8, kork, Vector3(x, y0 + tyvi + kork / 2.0, 0), Color.WHITE, Vector3.ZERO, 4)
		x += lev * 0.62
	for er: Array in [[e2, taka, 0.009], [e, metsa, 0.012]]:
		var puut: MeshInstance3D = er[0].valmis(n, "Metsa", er[1])
		puut.position = p + Vector3(0, 0, zt + er[2])
		puut.scale.z = 0.01
		puut.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return [taivas, metsa, piha, taka]


## Ikkunoiden taivas kellon mukaan (sama auringon korkeus kuin main.gd _sun_elevation). ikkunat = ikkuna():n solmut.
static func paivita_taivas(ikkunat: Array, kello_min: float) -> void:
	var e := 26.0 + 30.0 * cos((kello_min - 13.5 * 60.0) / 1440.0 * TAU)
	var day := clampf(e / 20.0, 0.0, 1.0)
	var low := 1.0 - clampf(absf(e - 4.0) / 14.0, 0.0, 1.0)
	for n: Node3D in ikkunat:
		var pr: Array = n.get_meta("taivas")
		(pr[0] as StandardMaterial3D).albedo_color = Color(0.13, 0.17, 0.32).lerp(Color(0.7, 0.81, 0.92), day).lerp(Color(0.86, 0.55, 0.42), low * 0.4)
		(pr[1] as StandardMaterial3D).albedo_color = Color(0.03, 0.05, 0.05).lerp(Color(0.17, 0.27, 0.18), day)
		(pr[3] as StandardMaterial3D).albedo_color = Color(0.07, 0.1, 0.14).lerp(Color(0.4, 0.5, 0.5), day)
		(pr[2] as StandardMaterial3D).albedo_color = Color(0.06, 0.06, 0.08).lerp(Color(0.47, 0.47, 0.44), day)


## Verhot ikkunan molemmin puolin tankoineen (juuri kuten ikkuna()). Laskokset ovat aaltoileva kangaspinta.
static func verhot(w: float, h: float, mat: Material, helma := 0.12, leveys := 0.3, tanko := Color(0.4, 0.25, 0.12)) -> Node3D:
	var n := Node3D.new()
	n.name = "Verhot"
	for sx: float in [-1.0, 1.0]:
		var mi := MeshInstance3D.new()
		mi.mesh = _laskokset(leveys, h + 0.1 + helma)
		mi.material_override = mat
		mi.position = Vector3(sx * (w / 2.0 + 0.1 - leveys / 2.0 + 0.08), h + 0.1, 0.1)
		n.add_child(mi)
	K.putki(n, Vector3(-w / 2.0 - 0.28, h + 0.12, 0.1), Vector3(w / 2.0 + 0.28, h + 0.12, 0.1), 0.012, K.puu(tanko, 0))
	for sx: float in [-1.0, 1.0]:
		osa(n, B.sphere(0.022, 10), Vector3(sx * (w / 2.0 + 0.29), h + 0.12, 0.1), K.puu(tanko, 0))
		laatikko(n, Vector3(0.02, 0.03, 0.1), Vector3(sx * (w / 2.0 + 0.2), h + 0.12, 0.05), K.puu(tanko, 2))
	return n


## Laskostettu kangas: leveys w, alareuna -h. Molemmat puolet.
static func _laskokset(w: float, h: float) -> ArrayMesh:
	var key := "laskos|%.2f|%.2f" % [w, h]
	if _pinnat.has(key):
		return _pinnat[key]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := maxi(10, int(w / 0.012))
	var kohta := func(i: int, y: float) -> Vector3:
		var u := float(i) / n
		return Vector3((u - 0.5) * w * lerpf(0.94, 1.04, -y / h), y, sin(u * w / 0.075 * TAU) * lerpf(0.016, 0.026, -y / h))
	for i in n:
		for puoli: float in [1.0, -1.0]:
			var a: Vector3 = kohta.call(i, 0.0) + Vector3(0, 0, puoli * 0.0015)
			var b: Vector3 = kohta.call(i + 1, 0.0) + Vector3(0, 0, puoli * 0.0015)
			var c: Vector3 = kohta.call(i + 1, -h) + Vector3(0, 0, puoli * 0.0015)
			var d: Vector3 = kohta.call(i, -h) + Vector3(0, 0, puoli * 0.0015)
			var nr := Vector3(-(b.z - a.z), 0, b.x - a.x).normalized() * puoli
			B._face(st, [a, b, c, d], nr)
	var m := st.commit()
	_pinnat[key] = m
	return m


## Ovi aukkoon w x h (juuri aukon keskellä lattialla seinän sisäpinnalla, +Z huoneeseen). laji: 0 sileä laakaovi, 1 peiliovi (kaksi
## peiliä), 2 lasiovi (ulko-ovi: puitteet, lasi, potkulevy ja vedin), 3 peltiovi. o: "lasi" (ikkuna laakaovessa), "kyltti", "maalattu"
## (false: karmi ja lehti puuta), "puulehti" (puinen lehti maalatuissa karmeissa).
static func ovi(w: float, h: float, laji := 0, c := Color(0.86, 0.83, 0.76), karmi := Color(0.86, 0.83, 0.76), o := {}) -> Node3D:
	var n := Node3D.new()
	n.name = "Ovi"
	var km: Material = K.emali(karmi) if o.get("maalattu", true) else K.puu(karmi, 1)
	for sx: float in [-1.0, 1.0]:
		laatikko(n, Vector3(0.05, h, T + 0.02), Vector3(sx * (w / 2.0 - 0.025), h / 2.0, -T / 2.0), km)
		laatikko(n, Vector3(0.08, h + 0.08, 0.02), Vector3(sx * (w / 2.0 + 0.035), (h + 0.08) / 2.0, 0.01), km)
	laatikko(n, Vector3(w, 0.05, T + 0.02), Vector3(0, h - 0.025, -T / 2.0), km)
	laatikko(n, Vector3(w + 0.15, 0.08, 0.02), Vector3(0, h + 0.04, 0.01), km)
	puu(n, Vector3(w, 0.022, T + 0.02), Vector3(0, 0.011, -T / 2.0), Color(0.42, 0.28, 0.16))
	var lw := w - 0.11
	var lh := h - 0.08
	var z := -0.05
	var lm: Material = K.emali(c) if o.get("maalattu", true) and not o.get("puulehti", false) else K.puu(c, 1)
	if laji == 2:
		for sx: float in [-1.0, 1.0]:
			laatikko(n, Vector3(0.1, lh, 0.045), Vector3(sx * (lw / 2.0 - 0.05), lh / 2.0 + 0.025, z), lm)
		for yy: Array in [[0.12, 0.22], [lh - 0.05, 0.1], [1.0, 0.07]]:
			laatikko(n, Vector3(lw - 0.2, yy[1], 0.045), Vector3(0, yy[0] + 0.025, z), lm)
		laatikko(n, Vector3(lw - 0.2, lh - 0.3, 0.008), Vector3(0, lh / 2.0 + 0.1, z), K.lasi(Color(0.7, 0.8, 0.85), 0.35))
		laatikko(n, Vector3(lw - 0.02, 0.2, 0.004), Vector3(0, 0.13, z + 0.025), K.rosteri())
		n.set_meta("taivas", _maisema(n, Vector2(w, h - 0.2), Vector3(0, 0.2, 0), 0.4))
		K.putkiketju(n, [Vector3(lw / 2.0 - 0.07, 0.9, z + 0.02), Vector3(lw / 2.0 - 0.07, 0.9, z + 0.07), Vector3(lw / 2.0 - 0.07, 1.25, z + 0.07),
			Vector3(lw / 2.0 - 0.07, 1.25, z + 0.02)], 0.011, K.kromi())
	else:
		laatikko(n, Vector3(lw, lh, 0.04), Vector3(0, lh / 2.0 + 0.025, z), lm if laji != 3 else K.emali(c))
		if laji == 1:
			var syv: Material = K.emali(c.darkened(0.13)) if o.get("maalattu", true) else K.puu(c.darkened(0.2), 1)
			for yy: Array in [[0.48, 0.62], [1.38, 0.86]]:
				laatikko(n, Vector3(lw - 0.24, yy[1], 0.006), Vector3(0, yy[0], z + 0.0215), syv)
				laatikko(n, Vector3(lw - 0.31, yy[1] - 0.07, 0.014), Vector3(0, yy[0], z + 0.0245), lm)
		elif laji == 3:
			for yy: float in [lh * 0.3, lh * 0.62]:
				laatikko(n, Vector3(lw - 0.12, 0.02, 0.01), Vector3(0, yy, z + 0.024), K.emali(c.darkened(0.12)))
		if o.get("lasi", false):
			laatikko(n, Vector3(lw - 0.3, 0.62, 0.05), Vector3(0, h * 0.72, z), km)
			laatikko(n, Vector3(lw - 0.38, 0.54, 0.054), Vector3(0, h * 0.72, z), K.lasi(Color(0.78, 0.84, 0.86), 0.92))
		# Painike, kilpi ja avaimenreikä
		laatikko(n, Vector3(0.035, 0.16, 0.006), Vector3(lw / 2.0 - 0.07, 1.02, z + 0.023), K.kromi())
		K.putkiketju(n, [Vector3(lw / 2.0 - 0.07, 1.05, z + 0.02), Vector3(lw / 2.0 - 0.07, 1.05, z + 0.06), Vector3(lw / 2.0 - 0.19, 1.05, z + 0.062)], 0.009, K.kromi())
		laatikko(n, Vector3(0.006, 0.018, 0.002), Vector3(lw / 2.0 - 0.07, 0.975, z + 0.027), B.mat(Color(0.05, 0.05, 0.05)))
	for yy: float in [0.25, h - 0.3]:
		osa(n, B.cyl(0.009, 0.009, 0.1, 8), Vector3(-lw / 2.0 - 0.008, yy, z + 0.022), K.kromi())
	if o.has("kyltti"):
		var ky := B.sign_plate(n, o.kyltti, o.get("kyltti_bg", Color(0.93, 0.93, 0.9)), o.get("kyltti_fg", Color(0.12, 0.12, 0.14)), 0.12, o.get("kyltti_koko", 20),
			Color(0.6, 0.6, 0.58), "virallinen", {"ruuvit": 0.0, "kuluma": 0.15})
		Kyltit.skaalaa(ky, minf(1.0, lw * 0.62 / float(ky.get_meta("width"))))  # ovilehden keskelle, ei karmin yli
		ky.position = Vector3(0, minf(1.62, h - 0.35), z + 0.035)
	return n


## Sälekaihdin ikkunan eteen (juuri yläreunassa, riippuu alas matkan alas): kotelo, säleet, narut ja alalista.
static func salekaihdin(w: float, alas: float, c := Color(0.88, 0.87, 0.82)) -> Node3D:
	var n := Node3D.new()
	n.name = "Kaihdin"
	var e := Era.new()
	e.laatikko(Vector3(w, 0.04, 0.045), Vector3(0, -0.02, 0.035), c)
	var kpl := int((alas - 0.06) / 0.034)
	for i in kpl:
		e.laatikko(Vector3(w - 0.03, 0.002, 0.03), Vector3(0, -0.055 - i * 0.034, 0.035), c.darkened(0.03 * float(i % 2)), Vector3(38, 0, 0))
	var ala := -0.055 - kpl * 0.034
	e.laatikko(Vector3(w - 0.03, 0.016, 0.022), Vector3(0, ala, 0.035), c.darkened(0.08))
	for sx: float in [-0.32, 0.32]:
		e.laatikko(Vector3(0.002, -ala, 0.002), Vector3(sx * w, ala / 2.0, 0.051), c.lightened(0.3))
	e.laatikko(Vector3(0.003, 0.5, 0.003), Vector3(w / 2.0 - 0.06, -0.28, 0.062), c.lightened(0.3))
	e.valmis(n, "Säleet")
	return n


## Matalan etuseinän ulko-oviaukko (kamera katsoo yli): kynnys, pielet, kuramatto ja ULOS-kyltti kallistettuna kameraan.
static func etuovi(w: float, puun_vari := Color(0.42, 0.28, 0.16), teksti := "ULOS") -> Node3D:
	var n := Node3D.new()
	n.name = "Etuovi"
	puu(n, Vector3(w, 0.022, T + 0.04), Vector3(0, 0.011, -T / 2.0), puun_vari)
	for sx: float in [-1.0, 1.0]:
		puu(n, Vector3(0.07, ETU_H + 0.06, T + 0.05), Vector3(sx * (w / 2.0 + 0.035), (ETU_H + 0.06) / 2.0, -T / 2.0), puun_vari)
	aseta(n, kuramatto(Vector2(w * 0.86, 0.62)), Vector3(0, 0, 0.45))
	var ky := B.sign_plate(n, teksti, Color(0.12, 0.36, 0.22), Color(0.96, 0.96, 0.9), 0.2, 40, Color(0.96, 0.96, 0.9), "lihava", {"ruuvit": 0.0, "kuluma": 0.15})
	ky.position = Vector3(0, 0.88, 0.02)
	ky.rotation = Vector3(-0.6, PI, 0)
	return n


## Vihreä poistumiskyltti oven yläpuolelle (seinään): laatikko, jossa valo sisällä.
static func poistumiskyltti(teksti := "ULOS") -> Node3D:
	var n := Node3D.new()
	n.name = "Poistumiskyltti"
	var w := maxf(0.41, ThemeDB.fallback_font.get_string_size(teksti, HORIZONTAL_ALIGNMENT_LEFT, -1, 48).x * 0.0025 + 0.07)  # teksti mahtuu levylle
	laatikko(n, Vector3(w + 0.03, 0.2, 0.07), Vector3(0, 0, 0.035), K.emali(Color(0.92, 0.92, 0.9)))
	laatikko(n, Vector3(w, 0.17, 0.004), Vector3(0, 0, 0.072), K.hehku(Color(0.04, 0.42, 0.2), 0.9))
	var l := B.label(n, teksti, Vector3(0, 0, 0.076), 12, Color(0.96, 1.0, 0.96))
	l.outline_size = 0
	return n


static func kuramatto(koko: Vector2, c := Color(0.17, 0.17, 0.18)) -> Node3D:
	var n := Node3D.new()
	n.name = "Kuramatto"
	laatikko(n, Vector3(koko.x, 0.012, koko.y), Vector3(0, 0.006, 0), B.mat(Color(0.07, 0.07, 0.075)))
	var e := Era.new()
	var k := int(koko.y / 0.035)
	for i in k:
		e.laatikko(Vector3(koko.x - 0.06, 0.006, 0.02), Vector3(0, 0.015, -koko.y / 2.0 + 0.03 + i * (koko.y - 0.06) / maxi(k - 1, 1)), c.lightened(0.04 * float(i % 3)))
	e.valmis(n)
	return n


# --- Kalusteet: yleiset ---------------------------------------------------------------------------------------------

## Teksti pinnassa ilman ääriviivaa (kyltin tai laitteen osa). Koko kuten B.label (0,01 m / px), fontti kyltit.gd:n nimillä.
static func teksti(p: Node3D, t: String, pos: Vector3, koko: int, c: Color, fontti := "virallinen") -> Label3D:
	var l := B.label(p, t, pos, koko, c)
	l.font = Kyltit.fontti(fontti)
	l.outline_size = 0
	l.double_sided = false
	if koko < 40:  # pieni teksti isolla fontilla ja pienellä pikselillä: sama koko, terävä läheltä
		var k := ceilf(40.0 / koko)
		l.font_size = int(koko * k)
		l.pixel_size /= k
	return l


## Teksti korkeintaan leveyteen lev (m): mitta lasketaan tekstin omalla fontilla.
static func sovita(l: Label3D, lev: float) -> void:
	var f: Font = l.font if l.font != null else ThemeDB.fallback_font
	var w := 0.0
	for r: String in l.text.split("\n"):
		w = maxf(w, f.get_string_size(r, HORIZONTAL_ALIGNMENT_LEFT, -1, l.font_size).x * l.pixel_size)
	if w > lev:
		l.pixel_size *= lev / w


## Seinäkello (takapinta z = 0): valkoinen taulu, minuuttijako, numerot ja viisarit. aika = minuutteja keskiyöstä.
static func kello(r := 0.17, aika := 640.0, reuna := Color(0.12, 0.12, 0.13)) -> Node3D:
	var n := Node3D.new()
	n.name = "Kello"
	# Taulu on selvästi rungon edessä: huoneet ovat pelissä n. 20 km:n päässä origosta, jossa sijainti pyöristyy 2 mm:iin ja ohut kerros
	# jäisi rungon taakse (kellotaulu näkyi mustana).
	osa(n, B.cyl(r, r, 0.034, 36), Vector3(0, 0, 0.017), K.emali(reuna), Vector3(90, 0, 0))
	osa(n, B.cyl(r * 0.93, r * 0.93, 0.01, 36), Vector3(0, 0, 0.039), B.mat(Color(0.96, 0.96, 0.93)), Vector3(90, 0, 0))
	var kehys := TorusMesh.new()
	kehys.inner_radius = r * 0.9
	kehys.outer_radius = r
	kehys.rings = 40
	kehys.ring_segments = 10
	osa(n, kehys, Vector3(0, 0, 0.041), K.emali(reuna), Vector3(90, 0, 0))
	var e := Era.new()
	for i in 60:
		var a := i * TAU / 60.0
		var iso := i % 5 == 0
		var pit := r * (0.13 if iso else 0.05)
		e.laatikko(Vector3(r * (0.035 if iso else 0.014), pit, 0.003), Vector3(sin(a), cos(a), 0) * (r * 0.86 - pit / 2.0) + Vector3(0, 0, 0.0465),
			Color(0.08, 0.08, 0.09), Vector3(0, 0, -rad_to_deg(a)))
	e.valmis(n, "Jako")
	for v: Array in [["Tunti", r * 0.5, r * 0.055, 0.052], ["Minuutti", r * 0.78, r * 0.035, 0.056]]:
		var niv := Node3D.new()
		niv.name = v[0]
		niv.set_meta("liikkuu", true)
		n.add_child(niv)
		laatikko(niv, Vector3(v[2], v[1] * 1.15, 0.0015), Vector3(0, v[1] * 0.425, v[3]), B.mat(Color(0.05, 0.05, 0.06)))
	osa(n, B.cyl(r * 0.05, r * 0.05, 0.012, 12), Vector3(0, 0, 0.055), B.mat(Color(0.6, 0.1, 0.08)), Vector3(90, 0, 0))
	aseta_kello(n, aika)
	return n


static func aseta_kello(n: Node3D, aika: float) -> void:
	(n.get_node("Tunti") as Node3D).rotation.z = -fmod(aika / 720.0, 1.0) * TAU
	(n.get_node("Minuutti") as Node3D).rotation.z = -fmod(aika / 60.0, 1.0) * TAU


## Loisteputkivalaisin seinän yläosaan (takapinta z = 0, etu +Z): peltirunko, kaksi putkea ja päätypidikkeet. Meta "putket" =
## hehkuvat osat (välkkyvä valo: piilota ne).
static func loisteputki(pituus := 1.25, c := Color(0.95, 0.98, 1.0)) -> Node3D:
	var n := Node3D.new()
	n.name = "Loisteputki"
	var runko := K.emali(Color(0.92, 0.92, 0.9))
	laatikko(n, Vector3(pituus + 0.06, 0.13, 0.05), Vector3(0, 0, 0.025), runko)
	laatikko(n, Vector3(pituus + 0.04, 0.012, 0.09), Vector3(0, 0.07, 0.05), runko, Vector3(-20, 0, 0))
	var putket: Array[MeshInstance3D] = []
	for sy: float in [-0.035, 0.03]:
		var t := osa(n, B.cyl(0.013, 0.013, pituus - 0.05, 12), Vector3(0, sy, 0.078), K.hehku(c, 1.5), Vector3(0, 0, 90))
		putket.append(t)
		for sx: float in [-1.0, 1.0]:
			laatikko(n, Vector3(0.02, 0.045, 0.05), Vector3(sx * (pituus / 2.0 - 0.015), sy, 0.07), runko)
	for g in n.get_children():
		(g as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.set_meta("putket", putket)
	return n


## Rivi muovituoleja teräspalkilla (odotustila): muotoillut kupit, selkänoja kaareva, jalat ja ruuvit. Istuinkorkeus 0,44.
static func tuolirivi(kpl := 3, c := Color(0.16, 0.42, 0.32), vali := 0.58, tormays := true) -> Node3D:
	var n := Node3D.new()
	n.name = "Tuolirivi"
	var lev := vali * kpl
	var ter := K.emali(Color(0.2, 0.2, 0.22))
	laatikko(n, Vector3(lev - 0.1, 0.05, 0.07), Vector3(0, 0.33, 0.0), ter)
	for sx: float in [-1.0, 1.0]:
		var x := sx * (lev / 2.0 - 0.28)
		laatikko(n, Vector3(0.05, 0.31, 0.05), Vector3(x, 0.165, 0.0), ter)
		laatikko(n, Vector3(0.05, 0.03, 0.5), Vector3(x, 0.015, 0.0), ter)
		for sz: float in [-1.0, 1.0]:
			osa(n, B.cyl(0.022, 0.026, 0.012, 10), Vector3(x, 0.006, sz * 0.23), B.mat(Color(0.08, 0.08, 0.08)))
	var muovi := K.emali(c)
	for i in kpl:
		var mi := osa(n, _tuolikuppi(), Vector3((i - (kpl - 1) / 2.0) * vali, 0.0, 0.0), muovi)
		mi.name = "Kuppi%d" % i
		laatikko(n, Vector3(0.12, 0.06, 0.16), Vector3((i - (kpl - 1) / 2.0) * vali, 0.385, 0.0), ter)
	if tormays:
		este(n, Vector3(lev, 0.8, 0.55), Vector3(0, 0.4, 0))
	return n


## Muotoiltu muovikuppi (istuin ja selkänoja samaa pintaa): pinta kulkee etureunasta istuimen yli selkänojan yläreunaan.
static func _tuolikuppi() -> ArrayMesh:
	if _pinnat.has("kuppi"):
		return _pinnat["kuppi"]
	# Poikkileikkaus sivusta (z, y): etureunan pyöristys, istuimen painauma, selän kaari.
	var prof := PackedVector2Array([Vector2(0.235, 0.40), Vector2(0.23, 0.425), Vector2(0.2, 0.437), Vector2(0.1, 0.43), Vector2(0.0, 0.422), Vector2(-0.1, 0.43),
		Vector2(-0.165, 0.455), Vector2(-0.2, 0.51), Vector2(-0.225, 0.6), Vector2(-0.245, 0.7), Vector2(-0.262, 0.79), Vector2(-0.28, 0.82)])
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var m := 14
	var kohta := func(i: int, j: int) -> Vector3:
		var u := float(j) / m * 2.0 - 1.0
		var t := float(i) / (prof.size() - 1)
		var lev := lerpf(0.235, 0.2, smoothstep(0.5, 1.0, t)) * (1.0 - 0.3 * pow(maxf(t - 0.8, 0.0) / 0.2, 2.0))
		var reuna := pow(absf(u), 4.0)
		var p: Vector2 = prof[i]
		# Reunat kääntyvät ylös istuimessa ja eteen selkänojassa.
		return Vector3(u * lev, p.y + reuna * 0.035 * (1.0 - smoothstep(0.45, 0.62, t)), p.x + reuna * 0.045 * smoothstep(0.5, 0.7, t) * (1.0 - smoothstep(0.78, 1.0, t)))
	var nk := func(i: int, j: int) -> Vector3:
		var a: Vector3 = kohta.call(mini(i + 1, prof.size() - 1), j) - kohta.call(maxi(i - 1, 0), j)
		var b: Vector3 = kohta.call(i, mini(j + 1, m)) - kohta.call(i, maxi(j - 1, 0))
		return b.cross(a).normalized() * -1.0
	for i in prof.size() - 1:
		for j in m:
			for puoli: float in [1.0, -1.0]:
				var kul := [[i, j], [i, j + 1], [i + 1, j + 1], [i + 1, j]]
				var ps: Array = kul.map(func(k: Array) -> Vector3: return kohta.call(k[0], k[1]))
				var ns: Array = kul.map(func(k: Array) -> Vector3:
					var q: Vector3 = nk.call(k[0], k[1])
					return (q if q.y + q.z > 0.0 else -q) * puoli)
				for k in 4:
					ps[k] = ps[k] - ns[k] * (0.0 if puoli > 0.0 else 0.008)
				var kn: Vector3 = (ps[1] - ps[0]).cross(ps[3] - ps[0])
				var jar := [0, 2, 1, 0, 3, 2] if kn.dot(ns[0]) >= 0.0 else [0, 1, 2, 0, 2, 3]
				for k: int in jar:
					st.set_normal(ns[k])
					st.add_vertex(ps[k])
	var am := st.commit()
	_pinnat["kuppi"] = am
	return am


## Odotussalin puupenkki: kaarevat rimat, valurautaiset päädyt ja käsinojat. Istuinkorkeus 0,48, istuin z = -0,2..0,25,
## selkänoja takana. Kaksi vastakkain: aseta selät toisiaan vasten.
static func rimapenkki(lev := 2.6, c := Color(0.55, 0.34, 0.18), jalat := Color(0.13, 0.16, 0.14), kasinoja := true) -> Node3D:
	var n := Node3D.new()
	n.name = "Rimapenkki"
	for i in 6:  # istuinrimat
		var z := 0.235 - i * 0.078
		var y := 0.468 - 0.014 * sin(float(i) / 5.0 * PI) - (0.012 if i == 0 else 0.0)
		puu(n, Vector3(lev, 0.024, 0.066), Vector3(0, y, z), c.lightened(0.03 * float(i % 3)), Vector3(12 if i == 0 else 0, 0, 0), 0.4)
	for i in 5:  # selkärimat, kallistus taakse
		puu(n, Vector3(lev, 0.066, 0.022), Vector3(0, 0.56 + i * 0.082, -0.215 - i * 0.014), c.lightened(0.03 * float((i + 1) % 3)), Vector3(-9.7, 0, 0), 0.4)
	var rauta := K.emali(jalat)
	var kpl := 2 if lev < 1.8 else 3
	for i in kpl:
		var x := -lev / 2.0 + 0.12 + i * (lev - 0.24) / (kpl - 1)
		laatikko(n, Vector3(0.035, 0.03, 0.46), Vector3(x, 0.44, 0.02), rauta)
		laatikko(n, Vector3(0.035, 0.45, 0.04), Vector3(x, 0.22, 0.215), rauta, Vector3(-5, 0, 0))
		laatikko(n, Vector3(0.035, 0.46, 0.04), Vector3(x, 0.22, -0.19), rauta, Vector3(5, 0, 0))
		laatikko(n, Vector3(0.03, 0.46, 0.025), Vector3(x, 0.69, -0.265), rauta, Vector3(-9.7, 0, 0))
		laatikko(n, Vector3(0.05, 0.012, 0.09), Vector3(x, 0.006, 0.24), rauta)
		laatikko(n, Vector3(0.05, 0.012, 0.09), Vector3(x, 0.006, -0.21), rauta)
		if kasinoja and (i == 0 or i == kpl - 1):
			K.putkiketju(n, [Vector3(x, 0.45, 0.21), Vector3(x, 0.66, 0.225), Vector3(x, 0.69, 0.16), Vector3(x, 0.69, -0.24)], 0.014, rauta)
			puu(n, Vector3(0.05, 0.02, 0.36), Vector3(x, 0.71, -0.02), c, Vector3.ZERO, 0.4)
	return n


## Kassakone (etu +Z = myyjän puoli; näyttö asiakkaalle on takana): runko, näppäimet, näytöt, kuittirulla ja laatikko.
static func kassakone(c := Color(0.83, 0.81, 0.75)) -> Node3D:
	var n := Node3D.new()
	n.name = "Kassakone"
	var run := K.emali(c)
	laatikko(n, Vector3(0.42, 0.11, 0.42), Vector3(0, 0.055, 0), K.emali(Color(0.25, 0.25, 0.27)))
	laatikko(n, Vector3(0.38, 0.075, 0.006), Vector3(0, 0.055, 0.212), K.emali(Color(0.32, 0.32, 0.34)))
	osa(n, B.cyl(0.012, 0.012, 0.008, 12), Vector3(0.13, 0.06, 0.218), K.kromi(), Vector3(90, 0, 0))
	laatikko(n, Vector3(0.38, 0.09, 0.34), Vector3(0, 0.155, -0.02), run)
	laatikko(n, Vector3(0.36, 0.015, 0.25), Vector3(0, 0.215, 0.035), run, Vector3(14, 0, 0))
	laatikko(n, Vector3(0.36, 0.11, 0.09), Vector3(0, 0.25, -0.135), run)
	var e := Era.new()
	for i in 9:
		for j in 5:
			var kc := Color(0.93, 0.93, 0.9)
			if i >= 7:
				kc = [Color(0.8, 0.25, 0.2), Color(0.25, 0.5, 0.75), Color(0.9, 0.75, 0.25), Color(0.35, 0.6, 0.35), Color(0.6, 0.6, 0.6)][j]
			elif i >= 4:
				kc = Color(0.62, 0.64, 0.66)
			e.laatikko(Vector3(0.026, 0.01, 0.03), Vector3(-0.15 + i * 0.0355, 0.23 - (j - 2) * 0.0093, 0.035 + (j - 2) * 0.041), kc, Vector3(14, 0, 0))
	e.valmis(n, "Nappaimet")
	laatikko(n, Vector3(0.2, 0.04, 0.004), Vector3(-0.05, 0.265, -0.088), B.mat(Color(0.03, 0.06, 0.05)))
	teksti(n, "18,50", Vector3(-0.03, 0.265, -0.085), 4, Color(0.35, 1.0, 0.6))
	# Asiakkaan näyttö varressa
	osa(n, B.cyl(0.014, 0.014, 0.12, 10), Vector3(0.13, 0.35, -0.14), run)
	laatikko(n, Vector3(0.18, 0.06, 0.04), Vector3(0.09, 0.43, -0.14), run)
	laatikko(n, Vector3(0.16, 0.042, 0.004), Vector3(0.09, 0.43, -0.161), B.mat(Color(0.03, 0.06, 0.05)))
	var nt := teksti(n, "18,50", Vector3(0.09, 0.43, -0.164), 4, Color(0.35, 1.0, 0.6))
	nt.rotation.y = PI
	# Kuitti kaareutuu ylös tulostimesta
	var kui := B.mat(Color(0.96, 0.96, 0.94))
	laatikko(n, Vector3(0.058, 0.05, 0.001), Vector3(-0.12, 0.33, -0.12), kui, Vector3(-12, 0, 0))
	laatikko(n, Vector3(0.058, 0.035, 0.001), Vector3(-0.12, 0.368, -0.135), kui, Vector3(-42, 0, 0))
	return n


## Vuoronumerolaite jalassa: punainen kotelo, liuska ja ohjelaatta. Korkeus n. 1,25 m.
static func vuoronumerolaite(c := Color(0.8, 0.1, 0.09)) -> Node3D:
	var n := Node3D.new()
	n.name = "Vuoronumero"
	osa(n, B.cyl(0.15, 0.17, 0.025, 24), Vector3(0, 0.0125, 0), K.rosteri(Color(0.4, 0.4, 0.42)))
	osa(n, B.cyl(0.02, 0.02, 1.0, 14), Vector3(0, 0.52, 0), K.kromi())
	osa(n, B.cyl(0.11, 0.11, 0.075, 26), Vector3(0, 1.1, 0.0), K.emali(c), Vector3(90, 0, 0))
	laatikko(n, Vector3(0.09, 0.1, 0.06), Vector3(0, 1.0, 0.0), K.emali(c))
	osa(n, B.cyl(0.07, 0.07, 0.004, 24), Vector3(0, 1.1, 0.0385), K.emali(Color(0.95, 0.95, 0.93)), Vector3(90, 0, 0))
	teksti(n, "OTA\nNUMERO", Vector3(0, 1.1, 0.042), 3, Color(0.75, 0.08, 0.08))
	laatikko(n, Vector3(0.032, 0.055, 0.001), Vector3(0, 0.955, 0.034), B.mat(Color(0.97, 0.94, 0.8)), Vector3(-16, 0, 0))
	laatikko(n, Vector3(0.24, 0.15, 0.012), Vector3(0, 1.3, -0.02), K.emali(Color(0.95, 0.95, 0.93)), Vector3(-8, 0, 0))
	var t := teksti(n, "VUORONUMERO", Vector3(0, 1.31, -0.012), 3, Color(0.1, 0.1, 0.12))
	t.rotation.x = deg_to_rad(-8)
	return n


## Punaiset numerot mustalla taululla (seinään): kutsuttu vuoronumero.
static func numerotaulu(numero := "47") -> Node3D:
	var n := Node3D.new()
	n.name = "Numerotaulu"
	laatikko(n, Vector3(0.44, 0.28, 0.07), Vector3(0, 0, 0.035), K.emali(Color(0.16, 0.16, 0.17)))
	laatikko(n, Vector3(0.38, 0.17, 0.003), Vector3(0, -0.025, 0.071), B.mat(Color(0.05, 0.015, 0.015)))
	var l := teksti(n, numero, Vector3(0, -0.025, 0.075), 17, Color(1.0, 0.16, 0.1))
	l.name = "Numero"
	teksti(n, "VUORO", Vector3(0, 0.095, 0.072), 4, Color(0.92, 0.92, 0.9))
	return n


## Roskakori: laji 0 metallinen poljin, 1 seinäkori ritilästä, 2 korkea kansiroskis (asema).
static func roskakori(laji := 0, c := Color(0.75, 0.75, 0.73)) -> Node3D:
	var n := Node3D.new()
	n.name = "Roskakori"
	match laji:
		0:
			osa(n, B.cyl(0.13, 0.12, 0.36, 24), Vector3(0, 0.2, 0), K.rosteri())
			osa(n, B.cyl(0.125, 0.135, 0.02, 24), Vector3(0, 0.012, 0), B.mat(Color(0.08, 0.08, 0.08)))
			var kansi := osa(n, B.sphere(0.132, 20), Vector3(0, 0.38, 0), K.rosteri())
			kansi.scale = Vector3(1, 0.28, 1)
			laatikko(n, Vector3(0.06, 0.012, 0.06), Vector3(0, 0.035, 0.15), B.mat(Color(0.08, 0.08, 0.08)))
		1:
			var e := Era.new()
			for i in 22:
				var a := i * TAU / 22.0
				e.lierio(0.004, 0.004, 0.36, Vector3(cos(a) * 0.14, 0.2, sin(a) * 0.14), Color(0.3, 0.32, 0.31), Vector3.ZERO, 4)
			for y: float in [0.03, 0.14, 0.26, 0.38]:
				for i in 22:
					var a := (i + 0.5) * TAU / 22.0
					e.laatikko(Vector3(0.006, 0.006, 0.042), Vector3(cos(a) * 0.14, y, sin(a) * 0.14), Color(0.3, 0.32, 0.31), Vector3(0, -rad_to_deg(a), 0))
			e.valmis(n)
			osa(n, B.cyl(0.132, 0.12, 0.3, 18), Vector3(0, 0.17, 0), K.lasi(Color(0.92, 0.92, 0.94), 0.55))
		2:
			osa(n, B.cyl(0.2, 0.18, 0.66, 26), Vector3(0, 0.35, 0), K.emali(c))
			osa(n, B.cyl(0.19, 0.2, 0.03, 26), Vector3(0, 0.02, 0), B.mat(Color(0.1, 0.1, 0.1)))
			osa(n, B.cyl(0.17, 0.205, 0.05, 26), Vector3(0, 0.7, 0), K.rosteri())
			osa(n, B.cyl(0.12, 0.12, 0.004, 24), Vector3(0, 0.726, 0), B.mat(Color(0.03, 0.03, 0.03)))
			for y: float in [0.16, 0.52]:
				osa(n, B.cyl(0.198 + (y - 0.35) * 0.03, 0.197 + (y - 0.35) * 0.03, 0.014, 26), Vector3(0, y, 0), K.emali(c.darkened(0.2)))
	return n


## Ilmoitustaulu (takapinta z = 0): korkkipinta, puukehys, nastoin kiinnitettyjä lappuja repäisyliuskoineen.
static func ilmoitustaulu(koko := Vector2(1.1, 0.8), siemen := 1, otsikko := "ILMOITUKSIA") -> Node3D:
	var n := Node3D.new()
	n.name = "Ilmoitustaulu"
	laatikko(n, Vector3(koko.x, koko.y, 0.012), Vector3(0, 0, 0.006), K.kangas(Color(0.72, 0.52, 0.32), 0, Color(0.6, 0.42, 0.24), Color(0.8, 0.62, 0.4), 0.02))
	for sx: float in [-1.0, 1.0]:
		puu(n, Vector3(0.035, koko.y + 0.07, 0.024), Vector3(sx * (koko.x / 2.0 + 0.0175), 0, 0.012), Color(0.45, 0.29, 0.16))
		puu(n, Vector3(koko.x, 0.035, 0.024), Vector3(0, sx * (koko.y / 2.0 + 0.0175), 0.012), Color(0.45, 0.29, 0.16))
	var rng := RandomNumberGenerator.new()
	rng.seed = siemen
	var e := Era.new()
	var varit := [Color(0.97, 0.97, 0.94), Color(0.97, 0.97, 0.94), Color(0.98, 0.93, 0.6), Color(0.75, 0.88, 0.95), Color(0.96, 0.78, 0.8), Color(0.78, 0.92, 0.75)]
	var yla := koko.y / 2.0 - 0.13
	var x := -koko.x / 2.0 + 0.05
	var rivi := 0
	var y := yla
	while true:
		var w := rng.randf_range(0.13, 0.21)
		var h := rng.randf_range(0.17, 0.25)
		if x + w > koko.x / 2.0 - 0.03:
			rivi += 1
			x = -koko.x / 2.0 + 0.05 + rng.randf_range(0.0, 0.05)
			y -= 0.27
			if y - 0.25 < -koko.y / 2.0:
				break
			continue
		var c: Color = varit[rng.randi() % varit.size()]
		var kul := rng.randf_range(-4.0, 4.0)
		var kes := Vector3(x + w / 2.0, y - h / 2.0, 0.0135)
		e.laatikko(Vector3(w, h, 0.001), kes, c, Vector3(0, 0, kul))
		var ots := Color(0.12, 0.12, 0.16) if rng.randf() < 0.6 else Color(0.7, 0.12, 0.1)
		e.laatikko(Vector3(w * 0.7, h * 0.09, 0.001), kes + Vector3(0, h * 0.34, 0.001), ots, Vector3(0, 0, kul))
		var kuva := rng.randf() < 0.35
		if kuva:
			e.laatikko(Vector3(w * 0.72, h * 0.34, 0.001), kes + Vector3(0, h * 0.05, 0.001), Color(0.45, 0.5, 0.5).lerp(Color(0.6, 0.45, 0.3), rng.randf()), Vector3(0, 0, kul))
		for k in (3 if kuva else 6):
			e.laatikko(Vector3(w * rng.randf_range(0.5, 0.8), h * 0.02, 0.001), kes + Vector3(0, h * ((-0.18 if kuva else 0.2) - k * 0.075), 0.001), Color(0.4, 0.4, 0.42), Vector3(0, 0, kul))
		if rng.randf() < 0.3:  # repäistävät puhelinnumeroliuskat
			for k in 6:
				if rng.randf() < 0.75:
					e.laatikko(Vector3(w / 7.0, 0.035, 0.001), kes + Vector3(-w * 0.42 + k * w / 6.0, -h / 2.0 - 0.012, 0.0005), c.darkened(0.05), Vector3(rng.randf_range(-20, 10), 0, kul))
		e.pallo(0.007, kes + Vector3(0, h * 0.45, 0.004), [Color(0.8, 0.1, 0.1), Color(0.1, 0.3, 0.8), Color(0.9, 0.8, 0.1), Color(0.1, 0.6, 0.3)][rng.randi() % 4])
		x += w + rng.randf_range(0.025, 0.06)
	e.valmis(n, "Laput")
	if otsikko != "":
		var t := teksti(n, otsikko, Vector3(0, koko.y / 2.0 - 0.055, 0.018), 6, Color(0.96, 0.96, 0.93))
		sovita(t, koko.x - 0.12)
		var f: Font = t.font if t.font != null else ThemeDB.fallback_font
		var tw := f.get_string_size(otsikko, HORIZONTAL_ALIGNMENT_LEFT, -1, t.font_size).x * t.pixel_size
		laatikko(n, Vector3(maxf(koko.x * 0.62, tw + 0.08), 0.075, 0.006), Vector3(0, koko.y / 2.0 - 0.055, 0.014), B.mat(Color(0.14, 0.24, 0.42)))
	return n


## Esiteteline seinään: pleksilokerot ja kansikuvalliset esitteet.
static func esiteteline(riveja := 3, sarakkeita := 4, siemen := 3) -> Node3D:
	var n := Node3D.new()
	n.name = "Esiteteline"
	var w := sarakkeita * 0.125 + 0.03
	var h := riveja * 0.27
	laatikko(n, Vector3(w, h, 0.012), Vector3(0, 0, 0.006), K.emali(Color(0.88, 0.88, 0.86)))
	var rng := RandomNumberGenerator.new()
	rng.seed = siemen
	var e := Era.new()
	for r in riveja:
		var y := h / 2.0 - 0.27 * (r + 1) + 0.02
		for s in sarakkeita:
			var x := -w / 2.0 + 0.0775 + s * 0.125
			var c := Color.from_hsv(rng.randf(), rng.randf_range(0.35, 0.75), rng.randf_range(0.45, 0.95))
			var kpl := rng.randi_range(2, 6)
			for k in kpl:
				e.laatikko(Vector3(0.1, 0.21, 0.0018), Vector3(x, y + 0.115, 0.022 + k * 0.0028), Color(0.95, 0.95, 0.93), Vector3(-6, 0, 0))
			var z := 0.022 + kpl * 0.0028
			e.laatikko(Vector3(0.1, 0.21, 0.001), Vector3(x, y + 0.115, z), c, Vector3(-6, 0, 0))
			e.laatikko(Vector3(0.082, 0.075, 0.001), Vector3(x, y + 0.12, z + 0.002), c.lightened(0.45), Vector3(-6, 0, 0))
			e.laatikko(Vector3(0.075, 0.017, 0.001), Vector3(x, y + 0.195, z - 0.006), Color.WHITE, Vector3(-6, 0, 0))
		laatikko(n, Vector3(w, 0.1, 0.004), Vector3(0, y + 0.05, 0.05), K.lasi(Color(0.85, 0.92, 0.95), 0.25))
		laatikko(n, Vector3(w, 0.006, 0.045), Vector3(0, y, 0.028), K.lasi(Color(0.85, 0.92, 0.95), 0.4))
	e.valmis(n, "Esitteet")
	return n


## Vaahtosammutin seinäkoukussa (takapinta z = 0, juuri pohjan tasolla) ja punainen kyltti yllä.
static func sammutin() -> Node3D:
	var n := Node3D.new()
	n.name = "Sammutin"
	var pun := K.emali(Color(0.78, 0.07, 0.06))
	osa(n, B.cyl(0.075, 0.075, 0.4, 20), Vector3(0, 0.22, 0.1), pun)
	osa(n, B.sphere(0.075, 18), Vector3(0, 0.42, 0.1), pun).scale = Vector3(1, 0.6, 1)
	osa(n, B.cyl(0.078, 0.078, 0.02, 20), Vector3(0, 0.02, 0.1), B.mat(Color(0.08, 0.08, 0.08)))
	osa(n, B.cyl(0.02, 0.025, 0.05, 12), Vector3(0, 0.485, 0.1), K.kromi())
	laatikko(n, Vector3(0.022, 0.014, 0.12), Vector3(0, 0.52, 0.12), B.mat(Color(0.08, 0.08, 0.08)), Vector3(-12, 0, 0))
	laatikko(n, Vector3(0.02, 0.01, 0.11), Vector3(0, 0.495, 0.125), B.mat(Color(0.08, 0.08, 0.08)))
	K.putkiketju(n, [Vector3(0.02, 0.5, 0.1), Vector3(0.085, 0.48, 0.12), Vector3(0.095, 0.3, 0.13), Vector3(0.09, 0.16, 0.13)], 0.009, B.mat(Color(0.06, 0.06, 0.06)))
	laatikko(n, Vector3(0.09, 0.13, 0.002), Vector3(0, 0.26, 0.176), B.mat(Color(0.95, 0.94, 0.88)))
	laatikko(n, Vector3(0.05, 0.3, 0.03), Vector3(0, 0.3, 0.015), pun)
	laatikko(n, Vector3(0.17, 0.17, 0.006), Vector3(0, 0.82, 0.003), K.emali(Color(0.8, 0.07, 0.06)))
	teksti(n, "PALO-\nSAMMUTIN", Vector3(0, 0.82, 0.008), 3, Color(0.97, 0.97, 0.95))
	return n


## Pistorasia (laji 0) tai valokatkaisija (laji 1) seinään.
static func sahko(laji := 0) -> Node3D:
	var n := Node3D.new()
	n.name = "Sahko"
	var v := K.emali(Color(0.94, 0.93, 0.89))
	laatikko(n, Vector3(0.08, 0.08, 0.012), Vector3(0, 0, 0.006), v)
	if laji == 0:
		osa(n, B.cyl(0.028, 0.028, 0.002, 20), Vector3(0, 0, 0.0125), B.mat(Color(0.75, 0.74, 0.7)), Vector3(90, 0, 0))
		for sx: float in [-0.0095, 0.0095]:
			osa(n, B.cyl(0.003, 0.003, 0.003, 8), Vector3(sx, 0, 0.013), B.mat(Color(0.05, 0.05, 0.05)), Vector3(90, 0, 0))
	else:
		laatikko(n, Vector3(0.05, 0.055, 0.008), Vector3(0, 0, 0.014), v, Vector3(6, 0, 0))
	return n


## Lattiakasvi ruukussa: laji 0 leveälehtinen (peikonlehti tai fiikus), 1 kapealehtinen traakkipuu. h = korkeus.
static func lattiakasvi(laji := 0, h := 1.3, siemen := 1, ruukku := Color(0.9, 0.89, 0.85)) -> Node3D:
	var n := Node3D.new()
	n.name = "Lattiakasvi"
	osa(n, B.cyl(0.17, 0.125, 0.28, 24), Vector3(0, 0.14, 0), K.emali(ruukku))
	osa(n, B.cyl(0.178, 0.178, 0.025, 24), Vector3(0, 0.27, 0), K.emali(ruukku))
	osa(n, B.cyl(0.16, 0.16, 0.01, 20), Vector3(0, 0.265, 0), B.mat(Color(0.16, 0.1, 0.06)))
	osa(n, B.cyl(0.2, 0.19, 0.02, 24), Vector3(0, 0.01, 0), K.emali(ruukku.darkened(0.12)))
	var rng := RandomNumberGenerator.new()
	rng.seed = siemen
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var varret := 3 if laji == 0 else 2
	var ruskea := B.mat(Color(0.36, 0.27, 0.17) if laji == 1 else Color(0.3, 0.42, 0.2))
	for v in varret:
		var a0 := v * TAU / varret + rng.randf()
		var pk := h * (1.0 - 0.22 * v)
		var tyvi := Vector3(cos(a0) * 0.05, 0.27, sin(a0) * 0.05)
		var lat := Vector3(cos(a0) * 0.1, pk, sin(a0) * 0.1)
		K.putki(n, tyvi, lat, 0.013 if laji == 1 else 0.009, ruskea, 7)
		if laji == 1:
			for i in 26:  # latvatupsu: kapeat kaartuvat lehdet
				var a := i * 2.399 + rng.randf() * 0.4
				_lehti(st, lat + Vector3(0, -0.006 * i, 0), a, rng.randf_range(0.28, 0.42), 0.03, lerpf(1.1, -0.1, i / 26.0), 1.5,
					Color(0.2, 0.42, 0.17).lerp(Color(0.36, 0.55, 0.22), rng.randf()))
		else:
			var kpl := 9
			for i in kpl:
				var t := 0.35 + 0.65 * i / (kpl - 1.0)
				var a := i * 2.399 + a0
				var juuri := tyvi.lerp(lat, t)
				_lehti(st, juuri, a, rng.randf_range(0.2, 0.3) * (1.15 - 0.4 * t), rng.randf_range(0.11, 0.16) * (1.1 - 0.3 * t), rng.randf_range(0.35, 0.75), 1.2,
					Color(0.1, 0.32, 0.13).lerp(Color(0.24, 0.48, 0.18), rng.randf()))
	var mi := MeshInstance3D.new()
	mi.name = "Lehdet"
	mi.mesh = st.commit()
	mi.material_override = _lehtimat()
	n.add_child(mi)
	return n


static func _lehtimat() -> StandardMaterial3D:
	if not _pinnat.has("lehti"):
		var m := StandardMaterial3D.new()
		m.vertex_color_use_as_albedo = true
		m.vertex_color_is_srgb = true
		m.roughness = 0.45
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
		_pinnat["lehti"] = m
	return _pinnat["lehti"]


## Yksi lehti: kaartuu juuresta kulmaan nousu ylöspäin ja painuu kärkeä kohti; keskisuoni hieman painuksissa.
static func _lehti(st: SurfaceTool, juuri: Vector3, suunta: float, pit: float, lev: float, nousu: float, kaari: float, c: Color) -> void:
	var d := Vector3(cos(suunta), 0, sin(suunta))
	var s := Vector3(-d.z, 0, d.x)
	var p := juuri
	var kulma := nousu
	var edel: Array = []
	var osia := 7
	for i in osia + 1:
		var t := float(i) / osia
		var w := lev / 2.0 * pow(sin(PI * clampf(t * 0.92 + 0.06, 0.0, 1.0)), 0.75)
		var ylos := Vector3(-d.x * sin(kulma), cos(kulma), -d.z * sin(kulma))
		var rivi := [p + s * w + ylos * w * 0.25, p, p - s * w + ylos * w * 0.25]
		if i > 0:
			for k in 2:
				var q := [edel[k], edel[k + 1], rivi[k + 1], rivi[k]]
				var sav := c.lightened(0.12) if k == 0 else c
				for v: int in [0, 1, 2, 0, 2, 3]:
					st.set_normal(ylos)
					st.set_color(sav.darkened(0.25 * (1.0 - t)))
					st.add_vertex(q[v])
		edel = rivi
		kulma -= kaari / osia
		p += (d * cos(kulma) + Vector3(0, sin(kulma), 0)) * pit / osia


# --- Myymälä --------------------------------------------------------------------------------------------------------

## Pieni myyntipakkaus Eraan: laatikko, värillinen raita ja etiketti (etu +Z). laji 0 lääkelaatikko, 1 purkki, 2 tuubilaatikko, 3 pullo.
static func pakkaus(e: Era, laji: int, pos: Vector3, c: Color, koko := Vector3(0.07, 0.1, 0.04)) -> void:
	var val := Color(0.95, 0.95, 0.93)
	var kes := pos + Vector3(0, koko.y / 2.0, 0)
	var zf := koko.z / 2.0 + 0.0006
	match laji:
		0, 2:
			e.laatikko(koko, kes, val if laji == 0 else c)
			e.laatikko(Vector3(koko.x, koko.y * 0.26, 0.001), kes + Vector3(0, -koko.y * 0.3, zf), c if laji == 0 else val)
			e.laatikko(Vector3(koko.x * 0.7, koko.y * 0.1, 0.001), kes + Vector3(-koko.x * 0.08, koko.y * 0.2, zf), c.darkened(0.35) if laji == 0 else val)
			e.laatikko(Vector3(koko.x * 0.5, koko.y * 0.04, 0.001), kes + Vector3(-koko.x * 0.18, koko.y * 0.06, zf), Color(0.45, 0.45, 0.48) if laji == 0 else val.darkened(0.2))
		1:
			e.lierio(koko.x / 2.0, koko.x / 2.0, koko.y * 0.8, pos + Vector3(0, koko.y * 0.4, 0), val, Vector3.ZERO, 12)
			e.lierio(koko.x / 2.0 + 0.0008, koko.x / 2.0 + 0.0008, koko.y * 0.42, pos + Vector3(0, koko.y * 0.38, 0), c, Vector3.ZERO, 12)
			e.lierio(koko.x * 0.42, koko.x * 0.44, koko.y * 0.2, pos + Vector3(0, koko.y * 0.9, 0), c.darkened(0.3), Vector3.ZERO, 12)
		3:
			e.lierio(koko.x * 0.42, koko.x * 0.46, koko.y * 0.66, pos + Vector3(0, koko.y * 0.33, 0), c, Vector3.ZERO, 12)
			e.lierio(koko.x * 0.17, koko.x * 0.4, koko.y * 0.14, pos + Vector3(0, koko.y * 0.73, 0), c, Vector3.ZERO, 12)
			e.lierio(koko.x * 0.19, koko.x * 0.19, koko.y * 0.18, pos + Vector3(0, koko.y * 0.89, 0), val, Vector3.ZERO, 10)
			e.lierio(koko.x * 0.462, koko.x * 0.462, koko.y * 0.3, pos + Vector3(0, koko.y * 0.34, 0), val, Vector3.ZERO, 12)


## Rivi pakkauksia hyllylle väliltä x0..x1 syvyyksille z: samaa tuotetta vierekkäin muutama, välissä joskus tyhjä paikka.
static func pakkausrivi(e: Era, x0: float, x1: float, y: float, z: float, hmax: float, rng: RandomNumberGenerator, varit: Array, lajit := [0, 0, 1, 2, 3],
		syvia := 2) -> void:
	var x := x0
	while x < x1 - 0.05:
		var laji: int = lajit[rng.randi() % lajit.size()]
		var h := rng.randf_range(0.45, 0.95) * hmax
		var w := rng.randf_range(0.05, 0.115) if laji != 3 else rng.randf_range(0.055, 0.075)
		if laji == 1:
			h = minf(h, w * 1.7)
		var c: Color = varit[rng.randi() % varit.size()]
		for k in rng.randi_range(2, 4):
			if x + w > x1:
				break
			if rng.randf() < 0.93:
				var kpl := syvia if rng.randf() < 0.75 else 1
				for s in kpl:
					var sy := minf(w, 0.055)
					pakkaus(e, laji, Vector3(x + w / 2.0, y, z - s * (sy + 0.006) - rng.randf_range(0.0, 0.006)), c, Vector3(w, h, sy))
			x += w + 0.006
		x += rng.randf_range(0.004, 0.02)


## Avohylly seinää vasten (takapinta z = 0): taustalevy, päädyt, hyllyt, hintalistat ja sokkeli. Palauttaa solmun, meta "tasot" =
## hyllytasojen korkeudet.
static func avohylly(lev: float, h: float, syv: float, tasoja: int, c := Color(0.93, 0.93, 0.9), hintalista := Color(0.2, 0.55, 0.38), puinen := false,
		tormays := true) -> Node3D:
	var n := Node3D.new()
	n.name = "Avohylly"
	var pala := func(koko: Vector3, pos: Vector3) -> void:
		if puinen:
			puu(n, koko, pos, c)
		else:
			laatikko(n, koko, pos, K.emali(c))
	pala.call(Vector3(lev, h, 0.012), Vector3(0, h / 2.0, 0.006))
	for sx: float in [-1.0, 1.0]:
		pala.call(Vector3(0.022, h, syv), Vector3(sx * (lev / 2.0 - 0.011), h / 2.0, syv / 2.0))
	laatikko(n, Vector3(lev - 0.044, 0.08, syv - 0.04), Vector3(0, 0.04, syv / 2.0 - 0.02), K.emali(c.darkened(0.35)))
	pala.call(Vector3(lev, 0.02, syv), Vector3(0, h - 0.01, syv / 2.0))
	var tasot: Array[float] = []
	for i in tasoja:
		var y := 0.09 + i * (h - 0.11) / tasoja
		pala.call(Vector3(lev - 0.044, 0.018, syv - 0.02), Vector3(0, y, syv / 2.0))
		laatikko(n, Vector3(lev - 0.044, 0.03, 0.005), Vector3(0, y, syv - 0.008), K.emali(hintalista))
		tasot.append(y + 0.009)
	var e := Era.new()
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(Vector3(lev, h, tasoja))
	for y in tasot:
		var x := -lev / 2.0 + 0.08
		while x < lev / 2.0 - 0.08:
			e.laatikko(Vector3(0.045, 0.024, 0.001), Vector3(x, y - 0.009, syv - 0.005), Color(0.97, 0.96, 0.9))
			x += rng.randf_range(0.14, 0.26)
	e.valmis(n, "Hintalaput")
	n.set_meta("tasot", tasot)
	if tormays:
		este(n, Vector3(lev, h, syv), Vector3(0, h / 2.0, syv / 2.0))
	return n


## Vetolaatikosto (apteekin lääkelaatikot, kortisto): takapinta z = 0, laatikot nimilappuineen ja vetimineen.
static func laatikosto(lev: float, h: float, syv: float, sarakkeita: int, riveja: int, c := Color(0.9, 0.9, 0.86), puinen := false, tormays := true) -> Node3D:
	var n := Node3D.new()
	n.name = "Laatikosto"
	if puinen:
		puu(n, Vector3(lev, h, syv - 0.02), Vector3(0, h / 2.0, (syv - 0.02) / 2.0), c.darkened(0.15))
	else:
		laatikko(n, Vector3(lev, h, syv - 0.02), Vector3(0, h / 2.0, (syv - 0.02) / 2.0), K.emali(c.darkened(0.12)))
	var e := Era.new()
	var ew := (lev - 0.03) / sarakkeita
	var eh := (h - 0.1) / riveja
	for s in sarakkeita:
		for r in riveja:
			var p := Vector3(-lev / 2.0 + 0.015 + (s + 0.5) * ew, 0.085 + (r + 0.5) * eh, syv - 0.012)
			var sav := c.darkened(0.03 * float((s * 7 + r * 3) % 3))
			e.laatikko(Vector3(ew - 0.008, eh - 0.008, 0.018), p, sav)
			e.laatikko(Vector3(minf(ew * 0.5, 0.09), minf(eh * 0.32, 0.03), 0.002), p + Vector3(0, eh * 0.2, 0.01), Color(0.98, 0.97, 0.9))
			e.laatikko(Vector3(minf(ew * 0.34, 0.06), 0.003, 0.001), p + Vector3(0, eh * 0.2, 0.0115), Color(0.2, 0.2, 0.24))
			e.laatikko(Vector3(minf(ew * 0.42, 0.075), 0.01, 0.018), p + Vector3(0, -eh * 0.14, 0.017), Color(0.55, 0.55, 0.57) if not puinen else Color(0.7, 0.55, 0.28))
	e.valmis(n, "Laatikot")
	if tormays:
		este(n, Vector3(lev, h, syv), Vector3(0, h / 2.0, syv / 2.0))
	return n


## Myyntitiski: etu +Z (asiakas). Peililevyt tai puupaneeli edessä, sokkeli, ulkoneva kansi listoineen. Kannen yläpinta = h.
static func tiski(lev: float, syv: float, h: float, runko := Color(0.93, 0.93, 0.9), kansi := Color(0.2, 0.5, 0.36), laji := 0, tormays := true) -> Node3D:
	var n := Node3D.new()
	n.name = "Tiski"
	var kh := 0.04
	var rm: Material = K.emali(runko) if laji == 0 else K.puu(runko, 1)
	laatikko(n, Vector3(lev, h - kh - 0.1, syv), Vector3(0, 0.1 + (h - kh - 0.1) / 2.0, 0), rm)
	laatikko(n, Vector3(lev - 0.06, 0.1, syv - 0.1), Vector3(0, 0.05, 0), B.mat(Color(0.12, 0.12, 0.13)))
	var kpl := maxi(2, roundi(lev / 0.85))
	for i in kpl:
		var w := lev / kpl
		var x := -lev / 2.0 + (i + 0.5) * w
		if laji == 0:  # kehystetty peili
			laatikko(n, Vector3(w - 0.12, h - 0.38, 0.012), Vector3(x, 0.1 + (h - 0.14) / 2.0, syv / 2.0 + 0.006), K.emali(runko.darkened(0.06)))
			laatikko(n, Vector3(w - 0.17, h - 0.43, 0.012), Vector3(x, 0.1 + (h - 0.14) / 2.0, syv / 2.0 + 0.0095), K.emali(runko.lightened(0.02)))
		else:
			for k in int(w / 0.09):
				puu(n, Vector3(0.08, h - 0.17, 0.014), Vector3(x - w / 2.0 + 0.045 + k * 0.09, 0.1 + (h - 0.14) / 2.0, syv / 2.0 + 0.007), runko.darkened(0.04 * float((k + i) % 3)))
	laatikko(n, Vector3(lev + 0.08, kh, syv + 0.16), Vector3(0, h - kh / 2.0, 0.03), K.emali(kansi) if laji == 0 else K.puu(kansi, 0, 0.3))
	laatikko(n, Vector3(lev + 0.09, 0.012, 0.006), Vector3(0, h - kh / 2.0, 0.03 + syv / 2.0 + 0.082), K.rosteri())
	if tormays:
		este(n, Vector3(lev, h, syv), Vector3(0, h / 2.0, 0))
	return n


# --- Asema ja virasto -----------------------------------------------------------------------------------------------

## Kaakeliuuni nurkkaan tai seinälle: pyöreä pönttöuuni (laji 0) tai kulmikas (1). Kiiltävät kaakelit saumoineen, messinkiluukut.
static func kaakeliuuni(laji := 0, h := 2.8, c := Color(0.78, 0.87, 0.79)) -> Node3D:
	var n := Node3D.new()
	n.name = "Kaakeliuuni"
	var r := 0.46
	var mes := K.rosteri(Color(0.72, 0.55, 0.24))
	var e := Era.new()
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	var kerroksia := int((h - 0.5) / 0.23)
	var kh := (h - 0.5) / kerroksia
	if laji == 0:
		osa(n, B.cyl(r - 0.012, r - 0.012, h - 0.2, 28), Vector3(0, h / 2.0, 0), B.mat(c.darkened(0.45)))
		var kpl := 14
		for k in kerroksia:
			for i in kpl:
				var a := (i + 0.5 * (k % 2)) * TAU / kpl
				e.laatikko(Vector3(0.012, kh - 0.008, r * TAU / kpl - 0.01), Vector3(cos(a) * r, 0.3 + (k + 0.5) * kh, sin(a) * r), c.darkened(rng.randf() * 0.07), Vector3(0, -rad_to_deg(a), 0))
		for y: Array in [[0.14, 0.05, 0.28], [h - 0.12, 0.05, 0.1], [h - 0.03, 0.09, 0.06]]:
			osa(n, B.cyl(r + y[1], r + y[1], y[2], 32), Vector3(0, y[0], 0), K.emali(c.darkened(0.05)))
		osa(n, B.cyl(r + 0.05, r + 0.05, 0.004, 32), Vector3(0, h + 0.002, 0), B.mat(c.darkened(0.35)))  # pölyinen päällinen
	else:
		laatikko(n, Vector3(r * 2.0 - 0.02, h - 0.2, r * 2.0 - 0.02), Vector3(0, h / 2.0, 0), B.mat(c.darkened(0.45)))
		for k in kerroksia:
			for sivu in 4:
				for i in 4:
					var u := (i - 1.5) * r / 2.0
					var b := Basis(Vector3.UP, sivu * PI / 2.0)
					e.laatikko(Vector3(r / 2.0 - 0.008, kh - 0.008, 0.012), b * Vector3(u, 0.3 + (k + 0.5) * kh, r), c.darkened(rng.randf() * 0.07), Vector3(0, sivu * 90.0, 0))
		for y: Array in [[0.14, 0.05, 0.28], [h - 0.12, 0.05, 0.1], [h - 0.03, 0.09, 0.06]]:
			laatikko(n, Vector3((r + y[1]) * 2.0, y[2], (r + y[1]) * 2.0), Vector3(0, y[0], 0), K.emali(c.darkened(0.05)))
	e.valmis(n, "Kaakelit", _kiilto())
	# Luukut edessä (+Z): tulipesän pariluukku, peltien narut ja nuohousluukku.
	var zf := r + 0.012
	laatikko(n, Vector3(0.36, 0.4, 0.03), Vector3(0, 0.72, zf), mes)
	for sx: float in [-1.0, 1.0]:
		laatikko(n, Vector3(0.155, 0.35, 0.014), Vector3(sx * 0.082, 0.72, zf + 0.02), K.rosteri(Color(0.8, 0.63, 0.3)))
		laatikko(n, Vector3(0.11, 0.27, 0.006), Vector3(sx * 0.082, 0.72, zf + 0.028), mes)
		osa(n, B.sphere(0.013, 10), Vector3(sx * 0.02, 0.72, zf + 0.036), K.rosteri(Color(0.85, 0.7, 0.35)))
	laatikko(n, Vector3(0.22, 0.09, 0.02), Vector3(0, 0.42, zf), mes)
	for sx: float in [-1.0, 1.0]:
		osa(n, B.cyl(0.03, 0.03, 0.02, 14), Vector3(sx * 0.09, h - 0.42, zf), mes, Vector3(90, 0, 0))
		K.putki(n, Vector3(sx * 0.09, h - 0.42, zf + 0.012), Vector3(sx * 0.09, h - 0.85, zf + 0.012), 0.003, B.mat(Color(0.85, 0.8, 0.65)), 5)
		osa(n, B.cyl(0.008, 0.014, 0.04, 8), Vector3(sx * 0.09, h - 0.87, zf + 0.012), mes)
	laatikko(n, Vector3(1.05, 0.012, 0.5), Vector3(0, 0.006, r + 0.28), K.rosteri(Color(0.4, 0.4, 0.42)))  # kipinäpelti
	return n


static func _kiilto() -> StandardMaterial3D:
	if not _pinnat.has("kiilto"):
		var m := StandardMaterial3D.new()
		m.vertex_color_use_as_albedo = true
		m.vertex_color_is_srgb = true
		m.roughness = 0.22
		m.clearcoat_enabled = true
		m.clearcoat = 0.6
		_pinnat["kiilto"] = m
	return _pinnat["kiilto"]


## Matkatavaralokerot: numeroidut ovet, lukot ja avaimet. Takapinta z = 0.
static func lokerot(sarakkeita := 4, riveja := 3, c := Color(0.35, 0.47, 0.56), tormays := true) -> Node3D:
	var n := Node3D.new()
	n.name = "Lokerot"
	var w := 0.42 * sarakkeita
	var h := 0.56 * riveja + 0.14
	laatikko(n, Vector3(w, h, 0.5), Vector3(0, h / 2.0, 0.25), K.emali(c.darkened(0.3)))
	var num := 1
	for r in riveja:
		for s in sarakkeita:
			var p := Vector3(-w / 2.0 + 0.21 + s * 0.42, h - 0.04 - (r + 0.5) * 0.56, 0.505)
			laatikko(n, Vector3(0.395, 0.535, 0.016), p, K.emali(c))
			for k in 3:
				laatikko(n, Vector3(0.18, 0.006, 0.003), p + Vector3(0, -0.17 - k * 0.025, 0.009), B.mat(c.darkened(0.6)))
			laatikko(n, Vector3(0.05, 0.1, 0.02), p + Vector3(0.15, 0.0, 0.012), K.rosteri())
			osa(n, B.cyl(0.011, 0.011, 0.008, 10), p + Vector3(0.15, 0.02, 0.025), K.kromi(), Vector3(90, 0, 0))
			if (num * 7) % 5 != 0:  # avain vapaissa lokeroissa
				laatikko(n, Vector3(0.022, 0.034, 0.004), p + Vector3(0.15, -0.005, 0.034), B.mat(Color(0.85, 0.45, 0.1)))
			laatikko(n, Vector3(0.07, 0.05, 0.002), p + Vector3(-0.13, 0.2, 0.009), B.mat(Color(0.95, 0.95, 0.92)))
			teksti(n, str(num), p + Vector3(-0.13, 0.2, 0.011), 4, Color(0.1, 0.1, 0.12))
			num += 1
	if tormays:
		este(n, Vector3(w, h, 0.5), Vector3(0, h / 2.0, 0.25))
	return n


## Kahviautomaatti: valaistu kuvataulu, valintanapit, rahareikä, annostelusyvennys ja muki. Takapinta z = 0, 0,8 x 1,8 x 0,7.
static func kahviautomaatti(tormays := true) -> Node3D:
	var n := Node3D.new()
	n.name = "Kahviautomaatti"
	var run := K.emali(Color(0.42, 0.13, 0.1))
	laatikko(n, Vector3(0.8, 1.74, 0.62), Vector3(0, 0.93, 0.31), run)
	laatikko(n, Vector3(0.76, 0.06, 0.58), Vector3(0, 0.03, 0.31), B.mat(Color(0.06, 0.06, 0.06)))
	laatikko(n, Vector3(0.78, 1.7, 0.03), Vector3(0, 0.93, 0.635), K.emali(Color(0.17, 0.14, 0.13)))
	# Valotaulu: höyryävä kuppi
	laatikko(n, Vector3(0.7, 0.52, 0.02), Vector3(0, 1.48, 0.652), K.hehku(Color(0.9, 0.62, 0.3), 0.5))
	laatikko(n, Vector3(0.7, 0.13, 0.004), Vector3(0, 1.67, 0.664), B.mat(Color(0.35, 0.08, 0.05)))
	teksti(n, "KAHVI · KAAKAO", Vector3(0, 1.67, 0.668), 8, Color(1.0, 0.93, 0.75))
	var kup := osa(n, B.cyl(0.095, 0.065, 0.11, 24), Vector3(-0.08, 1.4, 0.665), B.mat(Color(0.96, 0.95, 0.92)))
	kup.scale.z = 0.12
	osa(n, B.cyl(0.13, 0.12, 0.012, 24), Vector3(-0.08, 1.34, 0.666), B.mat(Color(0.9, 0.88, 0.84))).scale.z = 0.12
	osa(n, B.cyl(0.085, 0.085, 0.01, 24), Vector3(-0.08, 1.455, 0.667), B.mat(Color(0.25, 0.13, 0.06))).scale.z = 0.12
	for i in 3:
		laatikko(n, Vector3(0.012, 0.07, 0.002), Vector3(-0.12 + i * 0.04, 1.52 + 0.012 * (i % 2), 0.665), B.mat(Color(1.0, 0.95, 0.88)), Vector3(0, 0, 14 if i % 2 == 0 else -14))
	teksti(n, "1 mk", Vector3(0.185, 1.42, 0.668), 10, Color(0.35, 0.08, 0.05))
	# Valintanapit
	var e := Era.new()
	for i in 6:
		var y := 1.13 - i * 0.052
		e.laatikko(Vector3(0.2, 0.036, 0.008), Vector3(-0.19, y, 0.655), Color(0.94, 0.92, 0.86))
		e.laatikko(Vector3(0.11, 0.008, 0.001), Vector3(-0.21, y, 0.66), Color(0.25, 0.2, 0.18))
		e.laatikko(Vector3(0.035, 0.026, 0.014), Vector3(-0.05, y, 0.658), Color(0.75, 0.18, 0.12))
	e.valmis(n, "Napit")
	laatikko(n, Vector3(0.17, 0.26, 0.012), Vector3(0.23, 1.0, 0.656), K.rosteri())
	laatikko(n, Vector3(0.006, 0.035, 0.004), Vector3(0.23, 1.07, 0.664), B.mat(Color(0.02, 0.02, 0.02)))
	laatikko(n, Vector3(0.1, 0.03, 0.004), Vector3(0.23, 1.02, 0.664), B.mat(Color(0.03, 0.05, 0.03)))
	teksti(n, "1,00", Vector3(0.23, 1.02, 0.667), 2, Color(0.4, 1.0, 0.4))
	laatikko(n, Vector3(0.08, 0.05, 0.014), Vector3(0.23, 0.92, 0.658), B.mat(Color(0.05, 0.05, 0.05)))
	# Annostelusyvennys mukeineen
	laatikko(n, Vector3(0.24, 0.26, 0.006), Vector3(-0.12, 0.62, 0.652), B.mat(Color(0.02, 0.02, 0.02)))
	for sx: float in [-1.0, 1.0]:
		laatikko(n, Vector3(0.015, 0.29, 0.03), Vector3(-0.12 + sx * 0.128, 0.62, 0.66), K.rosteri())
		laatikko(n, Vector3(0.27, 0.015, 0.03), Vector3(-0.12, 0.62 + sx * 0.138, 0.66), K.rosteri())
	osa(n, B.cyl(0.034, 0.025, 0.08, 16), Vector3(-0.12, 0.54, 0.672), K.pahvi(Color(0.85, 0.72, 0.5)))
	laatikko(n, Vector3(0.7, 0.3, 0.006), Vector3(0, 0.27, 0.652), K.emali(Color(0.24, 0.2, 0.19)))
	if tormays:
		este(n, Vector3(0.8, 1.8, 0.66), Vector3(0, 0.9, 0.33))
	return n


## Kolikkopuhelin seinään (takapinta z = 0, juuri kotelon keskellä): äänieristyskupu, kotelo, näppäimet, luuri johtoineen.
static func kolikkopuhelin(c := Color(0.9, 0.45, 0.08)) -> Node3D:
	var n := Node3D.new()
	n.name = "Kolikkopuhelin"
	var lev := 0.62
	for sx: float in [-1.0, 1.0]:
		laatikko(n, Vector3(0.02, 0.85, 0.42), Vector3(sx * lev / 2.0, 0.1, 0.21), K.emali(c))
	laatikko(n, Vector3(lev + 0.02, 0.02, 0.42), Vector3(0, 0.535, 0.21), K.emali(c))
	laatikko(n, Vector3(lev, 0.12, 0.012), Vector3(0, 0.46, 0.415), K.emali(c.darkened(0.1)))
	teksti(n, "PUHELIN", Vector3(0, 0.46, 0.423), 8, Color.WHITE)
	laatikko(n, Vector3(lev, 0.02, 0.3), Vector3(0, -0.33, 0.15), K.emali(Color(0.3, 0.3, 0.32)))
	var h := K.rosteri(Color(0.55, 0.57, 0.6))
	laatikko(n, Vector3(0.24, 0.42, 0.12), Vector3(0.04, 0.02, 0.06), h)
	var e := Era.new()
	for r in 4:
		for s in 3:
			e.laatikko(Vector3(0.024, 0.02, 0.008), Vector3(0.055 + (s - 1) * 0.034, 0.04 - r * 0.03, 0.123), Color(0.9, 0.9, 0.88))
	e.laatikko(Vector3(0.11, 0.035, 0.003), Vector3(0.055, 0.1, 0.121), Color(0.05, 0.09, 0.06))
	e.laatikko(Vector3(0.005, 0.035, 0.004), Vector3(0.12, 0.18, 0.121), Color(0.03, 0.03, 0.03))
	e.laatikko(Vector3(0.06, 0.05, 0.01), Vector3(0.09, -0.14, 0.121), Color(0.08, 0.08, 0.08))
	e.valmis(n, "Napit")
	# Luuri haarukassa ja panssarijohto
	var mu := K.emali(Color(0.07, 0.07, 0.08))
	laatikko(n, Vector3(0.035, 0.2, 0.03), Vector3(-0.13, 0.06, 0.13), mu)
	for sy: float in [-1.0, 1.0]:
		osa(n, B.cyl(0.028, 0.032, 0.035, 14), Vector3(-0.13, 0.06 + sy * 0.09, 0.11), mu, Vector3(90, 0, 0))
	K.putkiketju(n, [Vector3(-0.13, -0.04, 0.13), Vector3(-0.15, -0.18, 0.14), Vector3(-0.08, -0.26, 0.13), Vector3(0.0, -0.18, 0.08)], 0.006, K.kromi())
	# Puhelinluettelot alahyllyllä
	for i in 2:
		laatikko(n, Vector3(0.21, 0.045, 0.27), Vector3(-0.14 + i * 0.06, -0.297 + i * 0.046, 0.15), B.mat([Color(0.9, 0.75, 0.1), Color(0.2, 0.4, 0.7)][i]), Vector3(0, 4 - 9 * i, 0))
	return n


## Lasillinen pariovi aukkoon w x h (kuten ovi()): kaksi lehteä, alhaalla peilit, ylhäällä ruudut, vetimet ja potkulevyt. Lasin
## takana taivas kuten ikkunassa (meta "taivas").
static func pariovi(w: float, h: float, c := Color(0.5, 0.28, 0.14), karmi := Color(0.94, 0.93, 0.88)) -> Node3D:
	var n := Node3D.new()
	n.name = "Pariovi"
	var km := K.emali(karmi)
	for sx: float in [-1.0, 1.0]:
		laatikko(n, Vector3(0.05, h, T + 0.02), Vector3(sx * (w / 2.0 - 0.025), h / 2.0, -T / 2.0), km)
		laatikko(n, Vector3(0.11, h + 0.11, 0.022), Vector3(sx * (w / 2.0 + 0.05), (h + 0.11) / 2.0, 0.011), km)
	laatikko(n, Vector3(w, 0.05, T + 0.02), Vector3(0, h - 0.025, -T / 2.0), km)
	laatikko(n, Vector3(w + 0.21, 0.11, 0.022), Vector3(0, h + 0.055, 0.011), km)
	laatikko(n, Vector3(w + 0.27, 0.03, 0.05), Vector3(0, h + 0.125, 0.025), km)
	puu(n, Vector3(w, 0.022, T + 0.02), Vector3(0, 0.011, -T / 2.0), Color(0.42, 0.28, 0.16))
	var lw := (w - 0.12) / 2.0
	var lh := h - 0.09
	var z := -0.05
	for sx: float in [-1.0, 1.0]:
		var x := sx * (lw / 2.0 + 0.003)
		for e: float in [-1.0, 1.0]:
			puu(n, Vector3(0.1, lh, 0.045), Vector3(x + e * (lw / 2.0 - 0.05), lh / 2.0 + 0.03, z), c, Vector3.ZERO, 0.35)
		for yy: Array in [[0.13, 0.2], [0.95, 0.13], [lh - 0.03, 0.12]]:
			puu(n, Vector3(lw - 0.2, yy[1], 0.045), Vector3(x, yy[0] + 0.03, z), c, Vector3.ZERO, 0.35)
		puu(n, Vector3(lw - 0.2, 0.68, 0.02), Vector3(x, 0.58, z), c.darkened(0.2), Vector3.ZERO, 0.35)
		puu(n, Vector3(lw - 0.29, 0.56, 0.034), Vector3(x, 0.58, z), c, Vector3.ZERO, 0.35)
		var ya := 1.05
		var yb := lh - 0.06
		for k: float in [1.0, 2.0]:
			puu(n, Vector3(lw - 0.2, 0.028, 0.03), Vector3(x, ya + (yb - ya) * k / 3.0, z), c, Vector3.ZERO, 0.35)
		laatikko(n, Vector3(lw - 0.2, yb - ya, 0.006), Vector3(x, (ya + yb) / 2.0, z), K.lasi(Color(0.78, 0.86, 0.95), 0.2))
		laatikko(n, Vector3(lw - 0.03, 0.16, 0.003), Vector3(x, 0.14, z + 0.024), K.rosteri(Color(0.72, 0.6, 0.35)))
		K.putkiketju(n, [Vector3(sx * 0.065, 0.9, z + 0.02), Vector3(sx * 0.065, 0.9, z + 0.075), Vector3(sx * 0.065, 1.3, z + 0.075), Vector3(sx * 0.065, 1.3, z + 0.02)], 0.012,
			K.rosteri(Color(0.75, 0.62, 0.35)))
	n.set_meta("taivas", _maisema(n, Vector2(w - 0.2, h - 1.1), Vector3(0, 1.0, 0)))
	return n


## Kello pelistä (vanhemman clock_min), ilman sitä keskipäivä.
static func kello_min(huoneen_solmu: Node) -> float:
	var p := huoneen_solmu.get_parent()
	var v: Variant = p.get("clock_min") if p != null else null
	return float(v) if v != null else 720.0


## Rivit ilman kahvin tarjoamista illalla ja yöllä (klo 20–5, V-641).
static func ilman_iltakahvia(rivit: Array, klo_min: float) -> Array:
	if klo_min >= 5.0 * 60.0 and klo_min < 20.0 * 60.0:
		return rivit
	return rivit.filter(func(r: String) -> bool: return not "kahvia" in r.to_lower())


## Muovikassi lattialla: ryppyinen, sankat ylhäällä, sisältö pullistaa kylkiä. koko = leveys, korkeus, syvyys.
static func muovikassi(koko := Vector3(0.34, 0.32, 0.18), c := Color(0.93, 0.93, 0.9), raita := Color(0.85, 0.35, 0.1), siemen := 1) -> Node3D:
	var n := Node3D.new()
	n.name = "Muovikassi"
	var rng := RandomNumberGenerator.new()
	rng.seed = siemen
	var m := Muoto.new()
	var mat := K.emali(c)
	var renkaat: Array = []
	for i in 9:
		var t := i / 8.0
		var lev := koko.x / 2.0 * (1.0 + 0.1 * sin(t * PI) - 0.1 * t)
		var syv := koko.z / 2.0 * (1.0 + 0.35 * sin(minf(t * 1.5, 1.0) * PI) - 0.75 * smoothstep(0.65, 1.0, t))
		var r := Muoto.soikio(Vector3(0, koko.y * t + 0.003, 0), Vector3(lev, 0, 0), Vector3(0, 0, syv), 26, 3.0)
		for k in r.size():
			var ryp := rng.randf_range(-1.0, 1.0) * 0.011 * (0.4 + t)
			r[k] += Vector3(r[k].x, 0, r[k].z).normalized() * ryp + Vector3(0, ryp * 0.6 * t, 0)
		renkaat.append(r)
	m.loft(renkaat, mat, true)
	m.solmu(n, "Pussi")
	laatikko(n, Vector3(koko.x * 0.55, koko.y * 0.3, 0.002), Vector3(0, koko.y * 0.45, koko.z * 0.665), B.mat(raita), Vector3(-6, 0, 0))
	for sz: float in [-1.0, 1.0]:
		K.putkiketju(n, [Vector3(-koko.x * 0.22, koko.y * 0.97, sz * 0.018), Vector3(-koko.x * 0.13, koko.y * 1.22, sz * 0.045), Vector3(koko.x * 0.13, koko.y * 1.24, sz * 0.05),
			Vector3(koko.x * 0.22, koko.y * 0.97, sz * 0.018)], 0.008, mat, 6)
	return n


## Kuvaputkinäyttöpääte ja näppäimistö (etu +Z = käyttäjä): beige kotelo, kaareva kuvapinta, vihreää tekstiä. ruutu = luettava
## näkymä ruudulla; tyhjänä pelkät tekstirivit viivoina.
static func paate(teksti_c := Color(0.35, 1.0, 0.5), ruutu := "") -> Node3D:
	var n := Node3D.new()
	n.name = "Paate"
	var b := K.emali(Color(0.82, 0.79, 0.7))
	osa(n, B.cyl(0.09, 0.11, 0.03, 20), Vector3(0, 0.015, -0.02), b)
	laatikko(n, Vector3(0.36, 0.31, 0.08), Vector3(0, 0.2, 0.08), b)
	laatikko(n, Vector3(0.31, 0.27, 0.12), Vector3(0, 0.2, -0.01), b)
	laatikko(n, Vector3(0.22, 0.2, 0.12), Vector3(0, 0.2, -0.12), b)
	laatikko(n, Vector3(0.29, 0.22, 0.004), Vector3(0, 0.215, 0.121), B.mat(Color(0.1, 0.1, 0.1)))
	laatikko(n, Vector3(0.265, 0.195, 0.005), Vector3(0, 0.215, 0.1225), K.hehku(Color(0.02, 0.07, 0.045), 0.6))
	var e := Era.new()
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	for i in (11 if ruutu == "" else 0):
		var w := rng.randf_range(0.05, 0.22)
		e.laatikko(Vector3(w, 0.005, 0.001), Vector3(-0.118 + w / 2.0, 0.298 - i * 0.0155, 0.126), teksti_c)
	e.valmis(n, "Ruututeksti", K.hehku(teksti_c, 0.7))
	if ruutu != "":
		var l := Label3D.new()
		l.text = ruutu
		l.font_size = 30
		l.pixel_size = 0.00045
		l.modulate = teksti_c
		l.outline_size = 0
		l.double_sided = false
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		l.vertical_alignment = VERTICAL_ALIGNMENT_TOP
		l.font = Kyltit.fontti("naytto")
		l.font_size = 40
		l.position = Vector3(-0.118, 0.3, 0.1265)  # kuvaputken vasempaan reunaan; ennen teksti alkoi keskeltä ja meni ruudun yli
		sovita(l, 0.236)
		n.add_child(l)
	var e2 := Era.new()
	e2.laatikko(Vector3(0.42, 0.018, 0.16), Vector3(0, 0.014, 0.27), Color(0.82, 0.79, 0.7), Vector3(4, 0, 0))
	for r in 5:
		for k in 15:
			e2.laatikko(Vector3(0.021, 0.008, 0.021), Vector3(-0.182 + k * 0.026, 0.027 - (r - 2) * 0.0018, 0.27 + (r - 2) * 0.026), Color(0.93, 0.92, 0.86) if k > 0 and k < 13 else Color(0.6, 0.58, 0.52),
				Vector3(4, 0, 0))
	e2.laatikko(Vector3(0.02, 0.012, 0.004), Vector3(0.14, 0.066, 0.121), Color(0.2, 0.8, 0.3))
	e2.valmis(n, "Nappaimisto")
	return n


## Tietotaulu (juliste kehyksessä tai ilman), takapinta z = 0. kuva: 0 hammas ja harja, 1 sydän, 2 juna, 3 järvimaisema, 4 aurinko ja voide,
## 5 tupakka kielletty, 6 lehmä ja maito, 7 kirja. o: "kehys" väri, "alateksti".
static func tietojuliste(otsikko: String, kuva: int, pohja: Color, vari: Color, koko := Vector2(0.5, 0.7), o := {}) -> Node3D:
	var n := Node3D.new()
	n.name = "Tietojuliste"
	var w := koko.x
	var h := koko.y
	var e := Era.new()
	var z := [0.004]
	var lev := func(k: Vector2, p: Vector2, c: Color, rot := 0.0) -> void:
		z[0] += 0.0004
		e.laatikko(Vector3(k.x * w, k.y * w, 0.0006), Vector3(p.x * w, p.y * w, z[0]), c, Vector3(0, 0, rot))
	var ymp := func(r: float, p: Vector2, c: Color, sy := 1.0) -> void:
		z[0] += 0.0004
		e.b.add(B.cyl(r * w, r * w, 0.0006, 28), Transform3D(Basis.from_scale(Vector3(1, sy, 1)) * Basis(Vector3.RIGHT, PI / 2.0), Vector3(p.x * w, p.y * w, z[0])), c)
	e.laatikko(Vector3(w, h, 0.004), Vector3(0, 0, 0.002), pohja)
	var val := Color(0.97, 0.97, 0.94)
	var tum := Color(0.12, 0.12, 0.15)
	match kuva:
		0:
			ymp.call(0.3, Vector2(0, 0.02), vari)
			ymp.call(0.1, Vector2(-0.08, 0.09), val)
			ymp.call(0.1, Vector2(0.08, 0.09), val)
			lev.call(Vector2(0.3, 0.15), Vector2(0, 0.03), val)
			lev.call(Vector2(0.09, 0.2), Vector2(-0.09, -0.08), val, -6.0)
			lev.call(Vector2(0.09, 0.2), Vector2(0.09, -0.08), val, 6.0)
			lev.call(Vector2(0.62, 0.035), Vector2(0.08, -0.2), Color(0.85, 0.2, 0.2), 24.0)
			for i in 6:
				lev.call(Vector2(0.016, 0.06), Vector2(0.24 + i * 0.024, -0.095 + i * 0.0107), val, 24.0)
		1:
			ymp.call(0.13, Vector2(-0.112, 0.1), vari)
			ymp.call(0.13, Vector2(0.112, 0.1), vari)
			lev.call(Vector2(0.322, 0.322), Vector2(0, 0.0), vari, 45.0)
			for q: Array in [[0.16, -0.26, 0.0], [0.09, -0.15, 62.0], [0.17, -0.09, -66.0], [0.1, 0.0, 60.0], [0.18, 0.13, 0.0]]:
				lev.call(Vector2(q[0], 0.018), Vector2(q[1], 0.02), val, q[2])
		2:
			ymp.call(0.34, Vector2(0, 0.0), vari.lightened(0.25))
			lev.call(Vector2(0.44, 0.4), Vector2(0, 0.0), vari)
			lev.call(Vector2(0.38, 0.13), Vector2(0, 0.1), Color(0.65, 0.8, 0.88))
			lev.call(Vector2(0.02, 0.13), Vector2(0, 0.1), vari)
			lev.call(Vector2(0.44, 0.045), Vector2(0, -0.03), val)
			ymp.call(0.032, Vector2(-0.15, -0.11), Color(1.0, 0.93, 0.6))
			ymp.call(0.032, Vector2(0.15, -0.11), Color(1.0, 0.93, 0.6))
			lev.call(Vector2(0.36, 0.05), Vector2(0, -0.21), tum)
			for i in 5:
				lev.call(Vector2(0.36 + i * 0.11, 0.016), Vector2(0, -0.27 - i * 0.035), Color(0.35, 0.25, 0.18))
		3:
			lev.call(Vector2(0.94, 0.36), Vector2(0, 0.14), Color(0.55, 0.75, 0.9))
			ymp.call(0.07, Vector2(0.22, 0.2), Color(1.0, 0.88, 0.45))
			for i in 13:
				lev.call(Vector2(0.085, 0.085), Vector2(-0.43 + i * 0.0715, -0.03 + 0.02 * float((i * 5) % 3)), Color(0.12, 0.28, 0.17), 45.0)
			lev.call(Vector2(0.94, 0.3), Vector2(0, -0.19), Color(0.25, 0.45, 0.68))
			for i in 5:
				lev.call(Vector2(0.24 - i * 0.035, 0.009), Vector2(0.2, -0.09 - i * 0.045), Color(0.95, 0.88, 0.65))
			lev.call(Vector2(0.26, 0.03), Vector2(-0.2, -0.22), Color(0.4, 0.22, 0.12))
		4:
			ymp.call(0.17, Vector2(-0.1, 0.09), Color(1.0, 0.75, 0.15))
			for i in 12:
				var a := i * TAU / 12.0
				lev.call(Vector2(0.075, 0.018), Vector2(-0.1, 0.09) + Vector2(cos(a), sin(a)) * 0.235, Color(1.0, 0.75, 0.15), rad_to_deg(a))
			lev.call(Vector2(0.15, 0.32), Vector2(0.22, -0.14), vari, -10.0)
			lev.call(Vector2(0.11, 0.05), Vector2(0.255, 0.045), val, -10.0)
			lev.call(Vector2(0.11, 0.1), Vector2(0.22, -0.15), val, -10.0)
		5:
			ymp.call(0.33, Vector2(0, 0), Color(0.8, 0.08, 0.08))
			ymp.call(0.26, Vector2(0, 0), val)
			lev.call(Vector2(0.3, 0.05), Vector2(-0.04, -0.02), tum)
			lev.call(Vector2(0.05, 0.05), Vector2(0.14, -0.02), Color(0.9, 0.45, 0.1))
			lev.call(Vector2(0.52, 0.055), Vector2(0, 0), Color(0.8, 0.08, 0.08), -45.0)
		6:
			lev.call(Vector2(0.94, 0.3), Vector2(0, -0.2), Color(0.4, 0.62, 0.28))
			lev.call(Vector2(0.4, 0.2), Vector2(-0.04, -0.02), val)
			lev.call(Vector2(0.15, 0.13), Vector2(-0.3, 0.06), val)
			for x: float in [-0.2, -0.13, 0.05, 0.12]:
				lev.call(Vector2(0.035, 0.16), Vector2(x, -0.17), val.darkened(0.06))
			ymp.call(0.055, Vector2(-0.08, 0.02), tum)
			ymp.call(0.045, Vector2(0.07, -0.03), tum)
			ymp.call(0.035, Vector2(-0.33, 0.02), Color(0.9, 0.65, 0.6))
			ymp.call(0.08, Vector2(0.33, -0.1), val)
			lev.call(Vector2(0.15, 0.2), Vector2(0.33, -0.2), val)
		7:
			for sx: float in [-1.0, 1.0]:
				lev.call(Vector2(0.32, 0.38), Vector2(sx * 0.165, -0.02), vari, sx * 6.0)
				lev.call(Vector2(0.29, 0.35), Vector2(sx * 0.155, 0.0), val, sx * 6.0)
				for i in 7:
					lev.call(Vector2(0.22, 0.012), Vector2(sx * 0.155, 0.12 - i * 0.04), Color(0.55, 0.55, 0.58), sx * 6.0)
	e.valmis(n, "Kuva")
	var fs := clampi(int(w * 100.0 * 1.5 / maxf(otsikko.length(), 6.0)), 3, 14)
	teksti(n, otsikko, Vector3(0, h * 0.4, z[0] + 0.002), fs, tum if pohja.get_luminance() > 0.5 else val)
	if o.has("alateksti"):
		teksti(n, o.alateksti, Vector3(0, -h * 0.42, z[0] + 0.002), maxi(3, int(fs * 0.6)), tum if pohja.get_luminance() > 0.5 else val)
	if o.has("kehys"):
		for s: float in [-1.0, 1.0]:
			laatikko(n, Vector3(0.022, h + 0.044, 0.018), Vector3(s * (w / 2.0 + 0.011), 0, 0.009), K.emali(o.kehys))
			laatikko(n, Vector3(w, 0.022, 0.018), Vector3(0, s * (h / 2.0 + 0.011), 0.009), K.emali(o.kehys))
	return n


## Aikataulujuliste lasikehyksessä: otsikkopalkki, sarakkeet ja rivit.
static func aikataulu(otsikko := "AIKATAULU", koko := Vector2(0.62, 0.88), vari := Color(0.05, 0.42, 0.26), siemen := 1) -> Node3D:
	var n := Node3D.new()
	n.name = "Aikataulu"
	var w := koko.x
	var h := koko.y
	laatikko(n, Vector3(w + 0.05, h + 0.05, 0.02), Vector3(0, 0, 0.01), K.rosteri())
	var e := Era.new()
	var rng := RandomNumberGenerator.new()
	rng.seed = siemen
	e.laatikko(Vector3(w, h, 0.002), Vector3(0, 0, 0.021), Color(0.97, 0.96, 0.9))
	e.laatikko(Vector3(w, h * 0.12, 0.001), Vector3(0, h * 0.44, 0.0225), vari)
	var riveja := 22
	for r in riveja:
		var y := h * 0.345 - r * h * 0.037
		if r % 2 == 0:
			e.laatikko(Vector3(w * 0.94, h * 0.036, 0.0008), Vector3(0, y, 0.0222), Color(0.9, 0.92, 0.86))
		var p := rng.randf_range(0.14, 0.24) * w
		e.laatikko(Vector3(p, h * 0.012, 0.001), Vector3(-w * 0.45 + p / 2.0, y, 0.0228), Color(0.15, 0.15, 0.18))
		for s in 6:
			if rng.randf() < 0.78:
				e.laatikko(Vector3(w * 0.065, h * 0.012, 0.001), Vector3(-w * 0.12 + s * w * 0.105, y, 0.0228), Color(0.2, 0.2, 0.24) if s != 3 else Color(0.7, 0.12, 0.1))
	for s in 7:
		e.laatikko(Vector3(0.0015, h * 0.83, 0.001), Vector3(-w * 0.172 + s * w * 0.105, -h * 0.06, 0.0228), Color(0.6, 0.62, 0.6))
	e.valmis(n, "Taulukko")
	teksti(n, otsikko, Vector3(0, h * 0.44, 0.0245), clampi(int(w * 130.0 / otsikko.length()), 3, 12), Color.WHITE)
	laatikko(n, Vector3(w, h, 0.002), Vector3(0, 0, 0.028), K.lasi(Color(0.85, 0.92, 0.95), 0.1))
	return n


## Kolikkovaaka (apteekin ja aseman henkilövaaka): jalkalevy kumimatolla, pylväs ja pyöreä asteikkotaulu.
static func henkilovaaka(c := Color(0.9, 0.9, 0.86), tormays := true) -> Node3D:
	var n := Node3D.new()
	n.name = "Henkilovaaka"
	var m := K.emali(c)
	laatikko(n, Vector3(0.4, 0.09, 0.55), Vector3(0, 0.045, 0.06), m)
	laatikko(n, Vector3(0.34, 0.008, 0.36), Vector3(0, 0.094, 0.12), B.mat(Color(0.1, 0.1, 0.1)))
	for i in 8:
		laatikko(n, Vector3(0.32, 0.004, 0.012), Vector3(0, 0.099, -0.03 + i * 0.043), B.mat(Color(0.2, 0.2, 0.2)))
	laatikko(n, Vector3(0.15, 1.2, 0.1), Vector3(0, 0.68, -0.15), m)
	osa(n, B.cyl(0.19, 0.19, 0.11, 32), Vector3(0, 1.38, -0.15), m, Vector3(90, 0, 0))
	osa(n, B.cyl(0.165, 0.165, 0.004, 32), Vector3(0, 1.38, -0.093), B.mat(Color(0.97, 0.97, 0.94)), Vector3(90, 0, 0))
	osa(n, B.cyl(0.195, 0.195, 0.02, 32), Vector3(0, 1.38, -0.1), K.kromi(), Vector3(90, 0, 0)).scale = Vector3(1, 0.4, 1)
	var e := Era.new()
	for i in 41:
		var a := deg_to_rad(-140.0 + i * 7.0)
		var p := 0.022 if i % 5 == 0 else 0.012
		e.laatikko(Vector3(0.003, p, 0.001), Vector3(sin(a) * (0.153 - p / 2.0), 1.38 + cos(a) * (0.153 - p / 2.0), -0.09), Color(0.1, 0.1, 0.12), Vector3(0, 0, -rad_to_deg(a)))
	e.laatikko(Vector3(0.005, 0.13, 0.001), Vector3(-0.045, 1.42, -0.088), Color(0.8, 0.1, 0.08), Vector3(0, 0, 47))
	e.valmis(n, "Asteikko")
	teksti(n, "kg", Vector3(0, 1.32, -0.088), 5, Color(0.1, 0.1, 0.12))
	laatikko(n, Vector3(0.1, 0.14, 0.004), Vector3(0, 1.05, -0.099), K.rosteri())
	laatikko(n, Vector3(0.005, 0.03, 0.002), Vector3(0, 1.08, -0.096), B.mat(Color(0.02, 0.02, 0.02)))
	teksti(n, "1 mk", Vector3(0, 1.03, -0.096), 3, Color(0.1, 0.1, 0.12))
	if tormays:
		este(n, Vector3(0.4, 1.3, 0.5), Vector3(0, 0.65, 0.03))
	return n


## Vanha apteekin tasapainovaaka messingistä (koriste).
static func messinkivaaka() -> Node3D:
	var n := Node3D.new()
	n.name = "Messinkivaaka"
	var mes := K.rosteri(Color(0.85, 0.64, 0.28))
	puu(n, Vector3(0.34, 0.035, 0.15), Vector3(0, 0.0175, 0), Color(0.35, 0.2, 0.1))
	osa(n, B.cyl(0.008, 0.02, 0.26, 14), Vector3(0, 0.165, 0), mes)
	osa(n, B.sphere(0.014, 12), Vector3(0, 0.305, 0), mes)
	laatikko(n, Vector3(0.32, 0.01, 0.008), Vector3(0, 0.28, 0), mes, Vector3(0, 0, 4))
	for sx: float in [-1.0, 1.0]:
		var y := 0.28 + sx * 0.011
		for k in 3:
			var a := k * TAU / 3.0
			K.putki(n, Vector3(sx * 0.155, y, 0), Vector3(sx * 0.155 + cos(a) * 0.045, y - 0.16, sin(a) * 0.045), 0.0015, mes, 4)
		osa(n, B.cyl(0.052, 0.034, 0.014, 20), Vector3(sx * 0.155, y - 0.165, 0), mes)
	return n


## Huhmar ja survin (posliinia).
static func huhmar() -> Node3D:
	var n := Node3D.new()
	n.name = "Huhmar"
	var pos := K.emali(Color(0.95, 0.94, 0.9))
	osa(n, B.cyl(0.04, 0.05, 0.02, 20), Vector3(0, 0.01, 0), pos)
	osa(n, B.cyl(0.075, 0.045, 0.09, 24), Vector3(0, 0.065, 0), pos)
	osa(n, B.cyl(0.066, 0.066, 0.002, 24), Vector3(0, 0.111, 0), B.mat(Color(0.8, 0.79, 0.74)))
	osa(n, B.cyl(0.013, 0.018, 0.15, 12), Vector3(0.03, 0.15, 0), K.puu(Color(0.6, 0.42, 0.25), 1), Vector3(0, 0, -28))
	return n


## Pino lehtiä tai papereita pöydälle.
static func lehtipino(kpl := 5, siemen := 1) -> Node3D:
	var n := Node3D.new()
	n.name = "Lehdet"
	var rng := RandomNumberGenerator.new()
	rng.seed = siemen
	var e := Era.new()
	for i in kpl:
		var c := Color.from_hsv(rng.randf(), rng.randf_range(0.3, 0.7), rng.randf_range(0.5, 0.95))
		var k := rng.randf_range(-22.0, 22.0)
		var p := Vector3(rng.randf_range(-0.03, 0.03), 0.003 + i * 0.005, rng.randf_range(-0.03, 0.03))
		e.laatikko(Vector3(0.21, 0.0045, 0.28), p, Color(0.93, 0.92, 0.88), Vector3(0, k, 0))
		e.laatikko(Vector3(0.21, 0.0006, 0.28), p + Vector3(0, 0.0025, 0), c, Vector3(0, k, 0))
		if i == kpl - 1:
			var b := Basis(Vector3.UP, deg_to_rad(k))
			e.laatikko(Vector3(0.18, 0.0006, 0.05), p + b * Vector3(0, 0.003, -0.105), Color(0.95, 0.94, 0.9), Vector3(0, k, 0))
			e.laatikko(Vector3(0.12, 0.0006, 0.13), p + b * Vector3(0.01, 0.003, 0.02), Color(0.9, 0.7, 0.58), Vector3(0, k, 0))
	e.valmis(n)
	return n


# --- Hotelli, odotustila ja muut pehmeät kalusteet --------------------------------------------------------------------

static var _pehmusteet := {}


## Pehmuste (tyyny, patja, sohvan osa): pyöristetty laatikko keskellä origoa. r = päätyjen pyöristys, kupu = yläpinnan kohouma
## keskellä. Pituus X. Verkko välimuistissa mittojen mukaan.
static func pehmuste(koko: Vector3, r := 0.05, kupu := 0.0) -> Mesh:
	var avain := "%s|%.3f|%.3f" % [koko, r, kupu]
	if not _pehmusteet.has(avain):
		var renkaat: Array = []
		var py := minf(r, koko.y * 0.49)
		var pz := minf(r, koko.z * 0.49)
		var px := minf(r, koko.x * 0.45)
		var lisaa := func(x: float, sis: float) -> void:
			var ylos := koko.y / 2.0 - py * sis + kupu * cos(PI * x / koko.x)
			renkaat.append(Muoto.soikio(Vector3(x, 0, 0), Vector3(0, 0, koko.z / 2.0 - pz * sis), Vector3(0, ylos, 0), 36, 6.0,
				Vector3(0, -(koko.y / 2.0 - py * sis), 0)))
		for k in 5:
			var a := PI / 2.0 * k / 4.0
			lisaa.call(-koko.x / 2.0 + px * (1.0 - cos(a)), 1.0 - sin(a))
		if kupu > 0.0:
			for k in range(1, 6):
				lisaa.call(lerpf(-koko.x / 2.0 + px, koko.x / 2.0 - px, k / 6.0), 0.0)
		for k in 5:
			var a := PI / 2.0 * (4 - k) / 4.0
			lisaa.call(koko.x / 2.0 - px * (1.0 - cos(a)), 1.0 - sin(a))
		var m := Muoto.new()
		m.loft(renkaat, B.mat(Color.WHITE), true, 60.0)
		var v: ArrayMesh = m.verkko()
		v.surface_set_material(0, null)
		_pehmusteet[avain] = v
	return _pehmusteet[avain]


## Lamppu kangasvarjostimella: pöytälamppu (h n. 0,4) tai jalkalamppu (h n. 1,55). r = varjostimen säde, juuri jalustan alla.
static func varjostinlamppu(h := 0.42, r := 0.14, jalka: Material = null, hehkuva := Color(1.0, 0.84, 0.58)) -> Node3D:
	var n := Node3D.new()
	n.name = "Varjostinlamppu"
	var jm: Material = jalka if jalka != null else K.rosteri(Color(0.78, 0.6, 0.28))
	var kh := r * 1.25
	osa(n, B.cyl(r * 0.62, r * 0.7, 0.018, 28), Vector3(0, 0.009, 0), jm)
	if h < 0.8:  # vaasin muotoinen jalka
		osa(n, B.sphere(r * 0.42, 20), Vector3(0, 0.018 + r * 0.4, 0), jm)
		osa(n, B.cyl(r * 0.1, r * 0.2, h - kh - r * 0.6, 16), Vector3(0, r * 0.6 + (h - kh - r * 0.6) / 2.0, 0), jm)
	else:
		osa(n, B.cyl(0.013, 0.013, h - kh, 12), Vector3(0, (h - kh) / 2.0, 0), jm)
		osa(n, B.sphere(0.024, 14), Vector3(0, h - kh - 0.05, 0), jm)
	osa(n, B.cyl(r * 0.68, r, kh, 32), Vector3(0, h - kh / 2.0, 0), K.hehku(hehkuva, 0.75))
	osa(n, B.cyl(r * 0.61, r * 0.61, 0.004, 32), Vector3(0, h + 0.001, 0), K.hehku(Color(1.0, 0.95, 0.82), 1.6))
	for y: float in [h - kh + 0.006, h - 0.006]:
		var rr := lerpf(r, r * 0.68, (y - h + kh) / kh)
		osa(n, B.cyl(rr + 0.002, rr + 0.002, 0.012, 32), Vector3(0, y - (0.0 if y < h - 0.05 else 0.002), 0), K.kangas(hehkuva.darkened(0.35), 5))
	return n


## 90-luvun kuvaputkitelevisio (juuri pohjan keskellä, etu +Z, 0,64 x 0,53 x 0,46): kapeneva takaosa, kupera ruutu, kaiuttimet ja napit.
static func televisio(c := Color(0.11, 0.11, 0.12)) -> Node3D:
	var n := Node3D.new()
	n.name = "Televisio"
	var muovi := StandardMaterial3D.new()
	muovi.albedo_color = c
	muovi.roughness = 0.55
	var m := Muoto.new()
	var renkaat: Array = []
	for q: Array in [[0.0, 0.31, 0.26, 0.27], [-0.1, 0.31, 0.26, 0.27], [-0.13, 0.29, 0.24, 0.27], [-0.28, 0.21, 0.17, 0.25], [-0.36, 0.15, 0.12, 0.23], [-0.44, 0.14, 0.11, 0.22]]:
		renkaat.append(Muoto.soikio(Vector3(0, q[3], q[0]), Vector3(q[1], 0, 0), Vector3(0, q[2], 0), 40, 9.0))
	m.loft(renkaat, muovi, true, 35.0)
	m.solmu(n, "Kuori")
	laatikko(n, Vector3(0.62, 0.075, 0.02), Vector3(0, 0.05, 0.006), muovi)
	laatikko(n, Vector3(0.62, 0.03, 0.02), Vector3(0, 0.515, 0.006), muovi)
	for sx: float in [-1.0, 1.0]:
		laatikko(n, Vector3(0.05, 0.44, 0.02), Vector3(sx * 0.285, 0.3, 0.006), muovi)
	var kuva := osa(n, B.sphere(0.5, 32), Vector3(0, 0.292, 0.0), K.emali(Color(0.07, 0.1, 0.1)))
	kuva.name = "Kuvaruutu"
	kuva.scale = Vector3(0.6, 0.49, 0.045)
	var e := Era.new()
	for i in 14:
		for sx: float in [-1.0, 1.0]:
			e.laatikko(Vector3(0.008, 0.045, 0.002), Vector3(sx * (0.17 + i * 0.009), 0.05, 0.0165), Color(0.03, 0.03, 0.035))
	for i in 5:
		e.laatikko(Vector3(0.018, 0.008, 0.004), Vector3(-0.05 + i * 0.026, 0.04, 0.0175), Color(0.3, 0.3, 0.32))
	e.lierio(0.004, 0.004, 0.004, Vector3(0.1, 0.04, 0.0175), Color(0.95, 0.12, 0.08), Vector3(90, 0, 0))
	e.laatikko(Vector3(0.07, 0.01, 0.001), Vector3(0, 0.07, 0.0168), Color(0.75, 0.76, 0.78))
	e.valmis(n, "Napit")
	return n


## Matkalaukku pystyssä (kahva ylhäällä), juuri lattialla. laji 0 kova muovilaukku uurteineen, 1 nahkalaukku remmeineen.
static func matkalaukku(koko := Vector3(0.62, 0.44, 0.19), c := Color(0.2, 0.24, 0.34), laji := 0, tormays := true) -> Node3D:
	var n := Node3D.new()
	n.name = "Matkalaukku"
	var kuori := StandardMaterial3D.new()
	kuori.albedo_color = c
	kuori.roughness = 0.45 if laji == 0 else 0.6
	var hela: Material = K.kromi() if laji == 0 else K.rosteri(Color(0.78, 0.6, 0.28))
	var kesk := Vector3(0, koko.y / 2.0 + 0.012, 0)
	osa(n, pehmuste(koko, 0.045 if laji == 0 else 0.025), kesk, kuori)
	if laji == 0:
		laatikko(n, Vector3(koko.x + 0.004, koko.y + 0.004, 0.02), kesk, K.rosteri())
		var ura := StandardMaterial3D.new()
		ura.albedo_color = c.lightened(0.07)
		ura.roughness = 0.45
		for i in 5:
			laatikko(n, Vector3(koko.x - 0.12, 0.018, koko.z + 0.008), kesk + Vector3(0, (i - 2) * koko.y * 0.16, 0), ura)
	else:
		var remmi := StandardMaterial3D.new()
		remmi.albedo_color = c.darkened(0.45)
		remmi.roughness = 0.6
		for sx: float in [-1.0, 1.0]:
			laatikko(n, Vector3(0.035, koko.y + 0.012, koko.z + 0.012), kesk + Vector3(sx * koko.x * 0.27, 0, 0), remmi)
			laatikko(n, Vector3(0.05, 0.035, 0.006), kesk + Vector3(sx * koko.x * 0.27, koko.y * 0.28, koko.z / 2.0 + 0.008), hela)
			for sy: float in [-1.0, 1.0]:
				osa(n, pehmuste(Vector3(0.075, 0.075, koko.z + 0.012), 0.02), kesk + Vector3(sx * (koko.x / 2.0 - 0.034), sy * (koko.y / 2.0 - 0.034), 0), remmi)
	for sx: float in [-1.0, 1.0]:
		laatikko(n, Vector3(0.045, 0.012, 0.035), kesk + Vector3(sx * koko.x * 0.3, koko.y / 2.0 + 0.007, 0), hela)
	var y := koko.y + 0.012
	K.putkiketju(n, [Vector3(-0.07, y, 0), Vector3(-0.06, y + 0.035, 0), Vector3(0.06, y + 0.035, 0), Vector3(0.07, y, 0)], 0.011, B.mat(Color(0.08, 0.08, 0.09)))
	for sx: float in [-1.0, 1.0]:
		laatikko(n, Vector3(0.05, 0.014, 0.05), Vector3(sx * koko.x * 0.34, 0.007, 0), B.mat(Color(0.08, 0.08, 0.09)))
	# Osoitelappu kahvassa
	laatikko(n, Vector3(0.045, 0.07, 0.003), Vector3(0.085, y - 0.03, koko.z / 2.0 + 0.012), B.mat(Color(0.93, 0.88, 0.7)), Vector3(0, 0, 9))
	if tormays:
		este(n, koko, kesk)
	return n
