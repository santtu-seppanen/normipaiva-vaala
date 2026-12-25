extends RefCounted
## Karolineburgin kartanon sali 1830-luvulta (karolineburg_game.gd): kuori (lankkulattia, liimamaalatut seinät boordeineen, peilipaneeli,
## listat, kuusiruutuiset ikkunat syvissä smyygeissä, musliiniverhot, empireovet, pyöreä kaakeliuuni) ja kalusteet (pöydät liinoineen,
## empiretuolit, senkki, kaappikello, muotokuvat, lampetit, kynttelikkö, kattaus, matto, pikkutavarat).
## Esikuvat: Anjalan kartanon keltainen salonki ja biedermeiersali (Museovirasto 1969, Wikimedia Commons, HK7338-3 ja HK7338-7):
## vaaleankeltainen liimamaalattu seinä, matala harmaa rintapaneeli listoineen, valkoinen kattolista, valkoinen kaakeliuuni
## messinkiluukuin nurkassa, pilasterein ja hammaslistalla kehystetty ovi, leveä lankkulattia, kullatut taulunkehykset, mahonkiset
## biedermeiertuolit ja valkoiset musliiniverhot. Karolineburgin (Kajaani, valmistui 1836) omasta salista ei ole kuvaa, joten sali on
## arvio aikakauden suomalaisesta empirekartanosta.
## Sopimus kuten kirjastoissa: juuri lattialla, +Z = etupuoli, seinäesineen takapinta z = 0. Tuolin etupuoli on -Z (kuten istujalla).

const B := preload("res://scripts/build.gd")
const K := preload("res://scripts/kalusteet.gd")
const S := preload("res://scripts/sisustus.gd")
const Muoto := preload("res://scripts/muoto.gd")
const MUOTOKUVA := preload("res://shaders/muotokuva.gdshader")
const MATTO := preload("res://shaders/matto.gdshader")
const SEINA := preload("res://shaders/empireseina.gdshader")
const KAAKELI := preload("res://shaders/pyorokaakeli.gdshader")
const MAISEMA := preload("res://shaders/kartanomaisema.gdshader")

const SEINA_T := 0.3  # hirsiseinä vuorauksineen: ikkunat jäävät syviin smyygeihin
const MAHONKI := Color(0.3, 0.13, 0.07)
const VALKO := Color(0.88, 0.88, 0.83)  # listojen, ovien ja ikkunoiden öljymaali
const LIINA := Color(0.93, 0.91, 0.86)
const MUSLIINI := Color(0.94, 0.93, 0.89)

static var _mat := {}


## Messinki: kiiltävä, vain hieman metallinen (kynttilänvalossa täysi metalli jäisi mustaksi, kun ympäristö on pimeä).
static func messinki() -> StandardMaterial3D:
	if not _mat.has("messinki"):
		var m := StandardMaterial3D.new()
		m.albedo_color = Color(0.8, 0.61, 0.27)
		m.metallic = 0.35
		m.roughness = 0.3
		_mat["messinki"] = m
	return _mat["messinki"]


static func hopea() -> StandardMaterial3D:
	if not _mat.has("hopea"):
		var m := StandardMaterial3D.new()
		m.albedo_color = Color(0.84, 0.84, 0.86)
		m.metallic = 0.4
		m.roughness = 0.25
		_mat["hopea"] = m
	return _mat["hopea"]


static func kulta() -> StandardMaterial3D:
	return K.emali(Color(0.72, 0.52, 0.2))


# --- Kuori ----------------------------------------------------------------------------------------------------------

## Seinäpinnan materiaali (uusi joka kutsulla: S.pinta asettaa jokaiselle palalle oman ofs:n).
static func seinamat(h: float, paneeli_y := 0.9) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = SEINA
	m.set_shader_parameter("korkeus", h)
	m.set_shader_parameter("paneeli_y", paneeli_y)
	return m


## Seinä sisäpinnan viivalla a -> b (huone kulkusuunnasta oikealla), paksuus SEINA_T ulospäin. aukot = [[u0, u1, y0, y1], ...] matkana
## a:sta. nurkat: päät ulottuvat nurkkien yli (takaseinä), jotta nurkkaan ei jää rakoa. Ei törmäystä: pelillä on omat rajansa.
static func seina(p: Node3D, a: Vector2, b: Vector2, h: float, mat: ShaderMaterial, aukot := [], nurkat := false) -> void:
	var d := (b - a).normalized()
	var ulos := Vector2(d.y, -d.x)
	var pit := a.distance_to(b)
	var js: Array = aukot.duplicate()
	js.sort_custom(func(m: Array, n: Array) -> bool: return m[0] < n[0])
	var palat: Array = []
	var u := -SEINA_T if nurkat else 0.0
	for w: Array in js:
		palat.append([u, w[0], 0.0, h])
		palat.append([w[0], w[1], 0.0, w[2]])
		palat.append([w[0], w[1], w[3], h])
		u = w[1]
	palat.append([u, pit + (SEINA_T if nurkat else 0.0), 0.0, h])
	for q: Array in palat:
		var lev: float = q[1] - q[0]
		var kork: float = q[3] - q[2]
		if lev < 0.002 or kork < 0.002:
			continue
		var c := a + d * (float(q[0]) + float(q[1])) / 2.0 + ulos * SEINA_T / 2.0
		S.pinta(p, Vector3(absf(d.x) * lev + absf(d.y) * SEINA_T, kork, absf(d.y) * lev + absf(d.x) * SEINA_T), Vector3(c.x, (float(q[2]) + float(q[3])) / 2.0, c.y), mat)


## Maalattu lista seinää pitkin a -> b sisäpinnalla, aukot [[u0, u1], ...] jätetään auki.
static func lista(p: Node3D, a: Vector2, b: Vector2, y: float, korkeus: float, syvyys: float, mat: Material, aukot := []) -> void:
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
			S.laatikko(p, Vector3(absf(d.x) * l + absf(d.y) * syvyys, korkeus, absf(d.y) * l + absf(d.x) * syvyys), Vector3(k.x, y + korkeus / 2.0, k.y), mat)
		u = w[1]


## Salin kuori: leveä lankkulattia, taka- ja sivuseinät aukkoineen, jalkalista, rintalista ja porrastettu kattolista hammastuksineen.
## aukot kuten S.huone: {"taka": [[u0, u1, y0, y1]], "vasen": [...], "oikea": [...]}, u takaseinällä vasemmasta nurkasta, sivuseinillä
## takaseinästä (-Z) eteen. Etuseinä ja katto jäävät pelille (kamera katsoo niiden läpi).
static func kuori(p: Node3D, half: Vector2, h: float, aukot := {}) -> void:
	var lattia := K.lattia(6, Color(0.5, 0.35, 0.2), Color(0.37, 0.24, 0.13), 0.26)
	S.pinta(p, Vector3(half.x * 2.0 + 2.0 * SEINA_T, 0.1, half.y * 2.0 + 2.0 * SEINA_T), Vector3(0, -0.05, 0), lattia).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var mat := seinamat(h)
	var syv := half.y * 2.0
	var vt := Vector2(-half.x, -half.y)
	var ot := Vector2(half.x, -half.y)
	var ve := Vector2(-half.x, half.y)
	var oe := Vector2(half.x, half.y)
	var vasen: Array = (aukot.get("vasen", []) as Array).map(func(w: Array) -> Array: return [syv - float(w[1]), syv - float(w[0]), w[2], w[3]])
	var valko := K.emali(VALKO)
	var harmaa := K.emali(Color(0.74, 0.74, 0.7))
	var e := S.Era.new()
	for s: Array in [[vt, ot, aukot.get("taka", []), true], [ot, oe, aukot.get("oikea", []), false], [ve, vt, vasen, false]]:
		var a: Vector2 = s[0]
		var b: Vector2 = s[1]
		var au: Array = s[2]
		seina(p, a, b, h, mat, au, s[3])
		var ovet: Array = au.filter(func(w: Array) -> bool: return float(w[2]) < 0.05).map(func(w: Array) -> Array: return [float(w[0]) - 0.14, float(w[1]) + 0.14])
		lista(p, a, b, 0.0, 0.15, 0.024, harmaa, ovet)
		lista(p, a, b, 0.15, 0.022, 0.014, valko, ovet)
		lista(p, a, b, 0.9, 0.045, 0.036, valko, ovet)
		lista(p, a, b, 0.878, 0.022, 0.02, harmaa, ovet)
		for q: Array in [[0.05, 0.13], [0.1, 0.09], [0.16, 0.05]]:
			lista(p, a, b, h - float(q[0]), 0.06 if q[0] > 0.12 else 0.05, q[1], valko)
		# Hammaslista kattolistan alla
		var d := (b - a).normalized()
		var sis := Vector2(-d.y, d.x)
		var kpl := int(a.distance_to(b) / 0.09)
		for i in kpl:
			var k := a + d * (i + 0.5) * a.distance_to(b) / kpl + sis * 0.02
			e.laatikko(Vector3(absf(d.x) * 0.045 + absf(d.y) * 0.04, 0.045, absf(d.y) * 0.045 + absf(d.x) * 0.04), Vector3(k.x, h - 0.1825, k.y), VALKO)
	e.valmis(p, "Hammaslista", valko)


## Korkea kuusiruutuinen ikkuna syvässä smyygissä (juuri aukon alareunan keskellä seinän sisäpinnalla, +Z huoneeseen; aukko w x h):
## smyygilaudat, ikkunalauta, vuorilaudat ja otsalista, karmi seinän ulkopinnassa, kaksi puitetta (kolme ruutua päällekkäin), lasi,
## messinkihaat ja lasin takana maisema. Meta "maisema" = maiseman materiaali (paivita_taivas). sivu = ikkunan paikka seinällä
## (maisema jatkuu ikkunasta toiseen), horisontti = horisontin korkeus juuresta.
static func ikkuna(w: float, h: float, sivu := 0.0, horisontti := 0.45) -> Node3D:
	var n := Node3D.new()
	n.name = "Ikkuna"
	var m := K.emali(VALKO)
	var zt := -SEINA_T
	for sx: float in [-1.0, 1.0]:
		S.laatikko(n, Vector3(0.02, h, SEINA_T), Vector3(sx * (w / 2.0 - 0.01), h / 2.0, zt / 2.0), m)
		S.laatikko(n, Vector3(0.1, h + 0.03, 0.022), Vector3(sx * (w / 2.0 + 0.05), h / 2.0 + 0.015, 0.011), m)  # vuorilauta
		S.laatikko(n, Vector3(0.03, h, 0.03), Vector3(sx * (w / 2.0 + 0.085), h / 2.0, 0.015), m)  # vuorilaudan ulkoreunan helmi
	S.laatikko(n, Vector3(w, 0.02, SEINA_T), Vector3(0, h - 0.01, zt / 2.0), m)
	S.laatikko(n, Vector3(w, 0.03, SEINA_T), Vector3(0, 0.015, zt / 2.0), m)  # ikkunalauta smyygissä
	S.laatikko(n, Vector3(w + 0.24, 0.035, 0.06), Vector3(0, 0.0175, 0.03), m)  # ikkunalaudan nokka
	S.laatikko(n, Vector3(w + 0.16, 0.07, 0.016), Vector3(0, -0.035, 0.008), m)
	S.laatikko(n, Vector3(w + 0.2, 0.15, 0.022), Vector3(0, h + 0.075, 0.011), m)  # otsalauta
	S.laatikko(n, Vector3(w + 0.3, 0.03, 0.06), Vector3(0, h + 0.165, 0.03), m)  # otsalista
	S.laatikko(n, Vector3(w + 0.24, 0.02, 0.04), Vector3(0, h + 0.14, 0.02), m)
	# Karmi ulkopinnassa ja kaksi puitetta
	var kz := zt + 0.045
	var sw := w / 2.0 - 0.07  # puitteen leveys
	var y0 := 0.08
	var y1 := h - 0.07
	for sx: float in [-1.0, 1.0]:
		S.laatikko(n, Vector3(0.05, h - 0.05, 0.09), Vector3(sx * (w / 2.0 - 0.045), h / 2.0 + 0.005, kz), m)
		S.laatikko(n, Vector3(0.04, y1 - y0, 0.036), Vector3(sx * (sw - 0.02), (y0 + y1) / 2.0, kz), m)
		S.laatikko(n, Vector3(0.04, y1 - y0, 0.036), Vector3(sx * 0.02, (y0 + y1) / 2.0, kz), m)
		for yy: float in [y0 + 0.02, y1 - 0.02]:
			S.laatikko(n, Vector3(sw - 0.08, 0.04, 0.036), Vector3(sx * sw / 2.0, yy, kz), m)
		for k in [1, 2]:
			S.laatikko(n, Vector3(sw - 0.08, 0.022, 0.03), Vector3(sx * sw / 2.0, lerpf(y0, y1, k / 3.0), kz), m)
	S.laatikko(n, Vector3(w - 0.04, 0.05, 0.09), Vector3(0, h - 0.045, kz), m)
	S.laatikko(n, Vector3(w - 0.04, 0.05, 0.09), Vector3(0, 0.055, kz), m)
	S.laatikko(n, Vector3(0.026, y1 - y0, 0.014), Vector3(0, (y0 + y1) / 2.0, kz + 0.024), m)  # huullos puitteiden välissä
	for yy: float in [lerpf(y0, y1, 0.22), lerpf(y0, y1, 0.78)]:  # haat
		S.laatikko(n, Vector3(0.05, 0.012, 0.006), Vector3(0, yy, kz + 0.034), messinki())
		S.osa(n, B.sphere(0.009, 8), Vector3(0.02, yy, kz + 0.04), messinki())
	var lasi := S.laatikko(n, Vector3(w - 0.14, y1 - y0, 0.004), Vector3(0, (y0 + y1) / 2.0, kz), K.lasi(Color(0.74, 0.83, 0.9), 0.16))
	lasi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# Aurinko ei paista ikkunasta saliin: varjostava levy ulkopinnassa (sali on kynttilöiden ja pelin oman valon varassa).
	S.laatikko(n, Vector3(w + 0.1, h + 0.1, 0.01), Vector3(0, h / 2.0, zt - 0.02), B.mat(Color.BLACK)).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
	var q := QuadMesh.new()
	q.size = Vector2(w + 2.8, h + 1.92)  # alareuna 1,5 m aukon alapuolella (yläkamera näkee alas), yläreuna seinän harjan alla
	var mm := ShaderMaterial.new()
	mm.shader = MAISEMA
	var keski := (h - 1.08) / 2.0
	mm.set_shader_parameter("sivu", sivu)
	mm.set_shader_parameter("horisontti", horisontti - keski)
	var mi := S.osa(n, q, Vector3(0, keski, zt - 0.5), mm)
	mi.name = "Maisema"
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# Räystäs maiseman yllä: ylhäältä katsottuna maisemataso jää sen alle, ja ikkunasta jyrkästi ylös katsova näkee räystään alapinnan.
	S.laatikko(n, Vector3(w + 3.0, 0.03, 0.64), Vector3(0, h + 0.435, zt - 0.33), B.mat(Color(0.16, 0.13, 0.11))).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.set_meta("maisema", mm)
	return n


## Ikkunoiden maisema kellon mukaan (sama auringon korkeus kuin S.paivita_taivas ja main.gd _sun_elevation).
static func paivita_taivas(ikkunat: Array, kello_min: float) -> void:
	var e := 26.0 + 30.0 * cos((kello_min - 13.5 * 60.0) / 1440.0 * TAU)
	for n: Node3D in ikkunat:
		var m: ShaderMaterial = n.get_meta("maisema")
		m.set_shader_parameter("paiva", clampf(e / 20.0, 0.0, 1.0))
		m.set_shader_parameter("rusko", 1.0 - clampf(absf(e - 4.0) / 14.0, 0.0, 1.0))


## Kangaspinta parametrifunktiosta kohta(u, v) -> Vector3 (u, v = 0..1): molemmat puolet ja pehmeät normaalit, etupuoli +Z:n puolella.
static func _kangasverkko(nu: int, nv: int, kohta: Callable) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var p: Array[Vector3] = []
	var nr: Array[Vector3] = []
	for i in nu + 1:
		for j in nv + 1:
			var u := float(i) / nu
			var v := float(j) / nv
			var du: Vector3 = (kohta.call(minf(u + 0.01, 1.0), v) as Vector3) - (kohta.call(maxf(u - 0.01, 0.0), v) as Vector3)
			var dv: Vector3 = (kohta.call(u, minf(v + 0.01, 1.0)) as Vector3) - (kohta.call(u, maxf(v - 0.01, 0.0)) as Vector3)
			var n := du.cross(dv).normalized()
			p.append(kohta.call(u, v))
			nr.append(-n if n.z < 0.0 else n)
	for i in nu:
		for j in nv:
			var ix: Array[int] = [i * (nv + 1) + j, (i + 1) * (nv + 1) + j, (i + 1) * (nv + 1) + j + 1, i * (nv + 1) + j + 1]
			for puoli: float in [1.0, -1.0]:
				for t: Array in [[0, 1, 2], [0, 2, 3]]:
					var fn := (p[ix[t[1]]] - p[ix[t[0]]]).cross(p[ix[t[2]]] - p[ix[t[0]]])
					var jarj: Array = [t[0], t[2], t[1]] if fn.dot(nr[ix[t[0]]] * puoli) > 0.0 else t
					for k: int in jarj:
						st.set_normal(nr[ix[k]] * puoli)
						st.add_vertex(p[ix[k]] - nr[ix[k]] * (0.0 if puoli > 0.0 else 0.002))
	return st.commit()


## Sivuun sidottu verho: kangas riippuu tangosta (juuri yläreunan keskellä), kapenee sidontakohtaan ja levenee helmaan. puoli = -1
## vasen verho (sidottu vasemmalle), +1 oikea.
static func _sivuverho(lev: float, pit: float, sidonta: float, puoli: float) -> ArrayMesh:
	var avain := "verho|%.2f|%.2f|%.2f|%.0f" % [lev, pit, sidonta, puoli]
	if not _mat.has(avain):
		var kohta := func(u: float, v: float) -> Vector3:
			var ts := v * pit / sidonta  # 1 sidontakohdassa
			var kapea := 0.42 + 0.58 * clampf(absf(ts - 1.0) * (1.4 if ts < 1.0 else 0.9), 0.0, 1.0)
			var siirto := puoli * lev * 0.3 * (1.0 - kapea) / 0.58
			var aalto := sin(u * 5.5 * TAU) * lerpf(0.02, 0.034, 1.0 - kapea)
			return Vector3((u - 0.5) * lev * kapea + siirto, -v * pit, aalto + 0.02 * (1.0 - kapea))
		_mat[avain] = _kangasverkko(44, 22, kohta)
	return _mat[avain]


## Musliiniverhot empiren tapaan (juuri kuten ikkuna()): kullattu tanko käpynuppeineen, kaarina riippuva kappa ja sivuverhot, jotka on
## sidottu nyörillä sivuun. alas = verhon helma ikkunan alareunan alapuolella. Kangas on pehmeää (meta "pehmea").
static func verhot(w: float, h: float, alas := 0.72) -> Node3D:
	var n := Node3D.new()
	n.name = "Verhot"
	var kangas := K.kangas(MUSLIINI, 5)
	var ty := h + 0.27
	var pit := ty + alas
	for sx: float in [-1.0, 1.0]:
		var mi := MeshInstance3D.new()
		mi.mesh = _sivuverho(0.52, pit, ty - 0.5, sx)
		mi.material_override = kangas
		mi.position = Vector3(sx * (w / 2.0 + 0.1), ty, 0.1)
		mi.set_meta("pehmea", true)
		n.add_child(mi)
		# Sidontanyöri ja tupsu seinän koukusta
		var kx := sx * (w / 2.0 + 0.36)
		K.putkiketju(n, [Vector3(kx, 0.53, 0.01), Vector3(kx - sx * 0.01, 0.5, 0.15), Vector3(kx - sx * 0.2, 0.47, 0.155), Vector3(kx - sx * 0.23, 0.5, 0.04)], 0.007, kulta(), 6)
		S.osa(n, B.cyl(0.012, 0.022, 0.07, 8), Vector3(kx - sx * 0.01, 0.44, 0.15), kulta())
		S.osa(n, B.sphere(0.016, 8), Vector3(kx, 0.53, 0.012), messinki())
	var mu := Muoto.new()
	mu.tanko(Vector3(-w / 2.0 - 0.36, ty, 0.11), Vector3(w / 2.0 + 0.36, ty, 0.11), 0.014, kulta(), -1.0, 10)
	for sx: float in [-1.0, 1.0]:
		mu.sorvi(Vector3(sx * (w / 2.0 + 0.36), ty, 0.11), Vector3(sx, 0, 0), [Vector2(0.0, 0.0), Vector2(0.02, 0.0), Vector2(0.022, 0.012), Vector2(0.012, 0.02), Vector2(0.026, 0.04),
			Vector2(0.03, 0.06), Vector2(0.018, 0.09), Vector2(0.0, 0.1)], kulta(), 12)
		mu.tanko(Vector3(sx * (w / 2.0 + 0.22), ty, 0.0), Vector3(sx * (w / 2.0 + 0.22), ty, 0.11), 0.008, messinki(), -1.0, 8)
	mu.solmu(n, "Tanko")
	var k := kappa(w + 0.5, 0.44, kangas, 2)
	k.position = Vector3(0, ty, 0.1)
	n.add_child(k)
	return n


## Verhokappa: kangas riippuu tangosta kaarina (leveys w, syvyys syv). Juuri tangon keskellä.
static func kappa(w: float, syv: float, mat: Material, kaaria := 2) -> Node3D:
	var n := Node3D.new()
	n.name = "Kappa"
	var kw := w / kaaria
	var avain := "kappa|%.2f|%.2f" % [kw, syv]
	if not _mat.has(avain):
		var kohta := func(u: float, v: float) -> Vector3:
			var kaari := sin(PI * u)
			return Vector3((u - 0.5) * kw * 1.03, 0.015 - v * (0.07 + (syv - 0.07) * kaari), 0.02 + (0.05 * sin(PI * v) + 0.016 * sin(v * 26.0)) * (0.35 + 0.65 * kaari))
		_mat[avain] = _kangasverkko(18, 14, kohta)
	for k in kaaria:
		var mi := MeshInstance3D.new()
		mi.mesh = _mat[avain]
		mi.material_override = mat
		mi.position.x = (k - (kaaria - 1) * 0.5) * kw
		mi.set_meta("pehmea", true)
		n.add_child(mi)
	for k in kaaria + 1:  # tupsut kaarien välissä
		var x := (k - kaaria * 0.5) * kw
		K.putki(n, Vector3(x, 0.0, 0.06), Vector3(x, -0.12, 0.06), 0.005, kulta(), 6)
		S.osa(n, B.cyl(0.012, 0.024, 0.07, 10), Vector3(x, -0.15, 0.06), kulta())
	return n


# --- Ovet ja uuni ---------------------------------------------------------------------------------------------------

## Empireoven kehys (juuri aukon keskellä lattialla seinän sisäpinnalla, +Z huoneeseen): uritetut pilasterit jalustoineen ja
## kapiteeleineen, otsalauta ja hammaslistainen päätylista (Anjalan kartanon ovien mukaan).
static func ovikehys(w: float, h: float) -> Node3D:
	var n := Node3D.new()
	n.name = "Ovikehys"
	var m := K.emali(VALKO)
	var ura := K.emali(VALKO.darkened(0.2))
	for sx: float in [-1.0, 1.0]:
		var x := sx * (w / 2.0 + 0.065)
		S.laatikko(n, Vector3(0.13, h + 0.02, 0.035), Vector3(x, (h + 0.02) / 2.0, 0.0175), m)
		S.laatikko(n, Vector3(0.15, 0.18, 0.046), Vector3(x, 0.09, 0.023), m)
		S.laatikko(n, Vector3(0.16, 0.045, 0.05), Vector3(x, h + 0.0425, 0.025), m)
		S.laatikko(n, Vector3(0.14, 0.02, 0.042), Vector3(x, h - 0.03, 0.021), m)
		for k in 3:
			S.laatikko(n, Vector3(0.012, h - 0.32, 0.002), Vector3(x + (k - 1) * 0.034, 0.2 + (h - 0.32) / 2.0, 0.036), ura)
	S.laatikko(n, Vector3(w + 0.3, 0.17, 0.03), Vector3(0, h + 0.15, 0.015), m)
	S.laatikko(n, Vector3(w + 0.38, 0.035, 0.07), Vector3(0, h + 0.2975, 0.035), m)
	S.laatikko(n, Vector3(w + 0.44, 0.028, 0.095), Vector3(0, h + 0.329, 0.0475), m)
	var e := S.Era.new()
	var kpl := int((w + 0.3) / 0.075)
	for i in kpl:
		e.laatikko(Vector3(0.04, 0.04, 0.03), Vector3((i - (kpl - 1) * 0.5) * (w + 0.3) / kpl, h + 0.258, 0.045), VALKO)
	e.valmis(n, "Hammaslista", m)
	return n


## Peiliovilehti (juuri lehden alareunan keskellä, peilit +Z-puolella): kolme koholla olevaa peiliä kehyksissään.
static func _ovilehti(lw: float, lh: float) -> Node3D:
	var n := Node3D.new()
	n.name = "Ovilehti"
	var m := K.emali(VALKO)
	var syv := K.emali(VALKO.darkened(0.16))
	S.laatikko(n, Vector3(lw, lh, 0.04), Vector3(0, lh / 2.0, 0), m)
	for yy: Array in [[0.14, 0.52], [0.66, lh * 0.66], [lh * 0.66 + 0.14, lh - 0.14]]:
		var ph: float = yy[1] - yy[0]
		var py: float = (float(yy[0]) + float(yy[1])) / 2.0
		S.laatikko(n, Vector3(lw - 0.2, ph, 0.004), Vector3(0, py, 0.021), syv)
		S.laatikko(n, Vector3(lw - 0.28, ph - 0.08, 0.012), Vector3(0, py, 0.026), m)
	return n


## Messinkinen ovenkahva kilpineen ja avaimenreikineen (juuri kilven keskellä lehden pinnassa, kahva osoittaa suuntaan sx).
static func _kahva(n: Node3D, pos: Vector3, sx: float) -> void:
	var m := messinki()
	S.laatikko(n, Vector3(0.04, 0.2, 0.006), pos + Vector3(0, -0.03, 0.003), m)
	K.putkiketju(n, [pos + Vector3(0, 0.03, 0.004), pos + Vector3(0, 0.03, 0.03), pos + Vector3(sx * 0.11, 0.03, 0.032)], 0.008, m)
	S.osa(n, B.sphere(0.01, 8), pos + Vector3(sx * 0.11, 0.03, 0.032), m)
	S.laatikko(n, Vector3(0.007, 0.02, 0.002), pos + Vector3(0, -0.08, 0.007), B.mat(Color(0.05, 0.05, 0.05)))


## Suljettu pariovi seinän pinnassa (juuri oven keskellä lattialla seinän sisäpinnalla): kehys, kaksi peililehteä, kahvat ja saranat.
static func pariovi(w: float, h: float) -> Node3D:
	var n := ovikehys(w, h)
	n.name = "Pariovi"
	for sx: float in [-1.0, 1.0]:
		var l := _ovilehti(w / 2.0 - 0.004, h - 0.012)
		l.position = Vector3(sx * w / 4.0, 0.012, 0.02)
		n.add_child(l)
		_kahva(n, Vector3(sx * 0.09, 1.02, 0.04), sx)
		for yy: float in [0.28, h * 0.5, h - 0.3]:
			S.osa(n, B.cyl(0.01, 0.01, 0.1, 8), Vector3(sx * (w / 2.0 - 0.004), yy, 0.042), messinki())
	S.laatikko(n, Vector3(0.03, h - 0.02, 0.01), Vector3(0, h / 2.0 + 0.006, 0.045), K.emali(VALKO))  # huullos lehtien välissä
	S.puu(n, Vector3(w, 0.012, 0.05), Vector3(0, 0.006, 0.025), Color(0.42, 0.28, 0.16))  # kynnys
	return n


## Keittiön ovi aukkoon w x h (juuri kuten ovikehys()): kehys, karmit ja kynnys aukossa, lehti avattuna käytävään päin ja aukon
## takana keittiön käytävä: lautaseinät, lankkulattia ja perällä hyllyn kuparikattilat lieden kajossa. Käytävän katto ja seinät
## varjostavat, joten aurinko ei paista aukosta saliin.
static func keittionovi(w: float, h: float) -> Node3D:
	var n := ovikehys(w, h)
	n.name = "Keittionovi"
	var m := K.emali(VALKO)
	var zt := -SEINA_T
	for sx: float in [-1.0, 1.0]:
		S.laatikko(n, Vector3(0.03, h, SEINA_T + 0.01), Vector3(sx * (w / 2.0 - 0.015), h / 2.0, zt / 2.0), m)
	S.laatikko(n, Vector3(w, 0.03, SEINA_T + 0.01), Vector3(0, h - 0.015, zt / 2.0), m)
	S.puu(n, Vector3(w, 0.024, SEINA_T + 0.02), Vector3(0, 0.012, zt / 2.0), Color(0.42, 0.28, 0.16))
	# Käytävä: lattia, kolme seinää ja katto
	var kl := w + 0.5
	var kp := 1.7
	var kh := h + 0.3
	var kz := zt - kp / 2.0
	S.laatikko(n, Vector3(kl, 0.1, kp), Vector3(0, -0.05, kz), K.lattia(3, Color(0.4, 0.28, 0.17), Color(0.4, 0.28, 0.17), 0.2))
	var lauta := K.tapetti(Color(0.5, 0.42, 0.3), Color.BLACK, Color.BLACK, 2, 0.17, 0.3)
	for sx: float in [-1.0, 1.0]:
		S.pinta(n, Vector3(0.1, kh, kp), Vector3(sx * (kl / 2.0 + 0.05), kh / 2.0, kz), lauta)
	S.pinta(n, Vector3(kl + 0.2, kh, 0.1), Vector3(0, kh / 2.0, zt - kp - 0.05), lauta)
	S.laatikko(n, Vector3(kl + 0.2, 0.1, kp + 0.1), Vector3(0, kh + 0.05, kz - 0.05), B.mat(Color(0.1, 0.08, 0.06)))
	# Perällä hylly ja kuparikattilat, alla lieden kajo
	var pz := zt - kp + 0.02
	S.laatikko(n, Vector3(kl * 0.7, 1.1, 0.01), Vector3(0.1, 0.6, pz), K.hehku(Color(0.95, 0.5, 0.2), 0.9)).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	S.puu(n, Vector3(kl - 0.1, 0.03, 0.22), Vector3(0, 1.35, pz + 0.11), Color(0.36, 0.24, 0.14))
	var kupari := K.emali(Color(0.66, 0.34, 0.16))
	var mu := Muoto.new()
	for k in 3:
		var kx := (k - 1) * 0.36
		var kr := 0.11 - k * 0.015
		mu.sorvi(Vector3(kx, 1.365, pz + 0.12), Vector3.UP, [Vector2(0.0, 0.0), Vector2(kr * 0.85, 0.0), Vector2(kr, 0.02), Vector2(kr, 0.13), Vector2(kr * 1.06, 0.14), Vector2(0.0, 0.14)], kupari, 14)
	mu.solmu(n, "Kattilat")
	S.laatikko(n, Vector3(0.5, 0.05, 0.3), Vector3(-0.25, 0.75, pz + 0.17), B.mat(Color(0.2, 0.14, 0.09)))  # pöydän kulma kajoa vasten
	S.laatikko(n, Vector3(0.05, 0.75, 0.05), Vector3(-0.03, 0.375, pz + 0.29), B.mat(Color(0.2, 0.14, 0.09)))
	# Lehti avattuna käytävän seinää vasten (saranat -X-reunassa)
	var l := _ovilehti(w - 0.07, h - 0.05)
	l.position = Vector3(-w / 2.0 - 0.03, 0.02, zt - (w - 0.07) / 2.0 - 0.03)
	l.rotation.y = PI / 2.0
	n.add_child(l)
	for yy: float in [0.3, h - 0.35]:
		S.osa(n, B.cyl(0.011, 0.011, 0.1, 8), Vector3(-w / 2.0 + 0.012, yy, zt - 0.015), messinki())
	return n


## Pyöreä empiren pylväsuuni nurkkaan (juuri lattialla keskellä, luukut +Z): profiloitu jalusta, alarumpu (säde r) messinkisine
## pariluukkuineen ja tuhkaluukkuineen, kaulalista, kapeampi ylärumpu peltinuppeineen, kruunulista ja uurna. Kaakelit varjostimella
## (pyorokaakeli.gdshader), listat sorvattuja. Korkeus uurnan kärkeen n. 3,45 m, jalustan säde r + 0,09.
static func kaakeliuuni(r := 0.56) -> Node3D:
	var n := Node3D.new()
	n.name = "Kaakeliuuni"
	var lasite := K.emali(Color(0.92, 0.92, 0.88))
	var r2 := r - 0.06
	var rummut := []
	for q: Array in [[0.26, 1.86, r, 6], [1.95, 2.83, r2, 4]]:
		var km := ShaderMaterial.new()
		km.shader = KAAKELI
		km.set_shader_parameter("y0", q[0])
		km.set_shader_parameter("rivi", (float(q[1]) - float(q[0])) / float(q[3]))
		km.set_shader_parameter("sarakkeita", 16.0)
		rummut.append(km)
	var mu := Muoto.new()
	mu.sorvi(Vector3.ZERO, Vector3.UP, [Vector2(0.0, 0.0), Vector2(r + 0.09, 0.0), Vector2(r + 0.09, 0.14), Vector2(r + 0.07, 0.17), Vector2(r + 0.075, 0.2), Vector2(r + 0.03, 0.24),
		Vector2(r, 0.26)], K.emali(Color(0.8, 0.8, 0.76)), 40)
	mu.sorvi(Vector3.ZERO, Vector3.UP, [Vector2(r, 0.26), Vector2(r, 1.86)], rummut[0], 40)
	mu.sorvi(Vector3.ZERO, Vector3.UP, [Vector2(r, 1.86), Vector2(r + 0.03, 1.87), Vector2(r + 0.05, 1.9), Vector2(r + 0.05, 1.92), Vector2(r + 0.01, 1.94), Vector2(r2, 1.95)], lasite, 40)
	mu.sorvi(Vector3.ZERO, Vector3.UP, [Vector2(r2, 1.95), Vector2(r2, 2.83)], rummut[1], 40)
	mu.sorvi(Vector3.ZERO, Vector3.UP, [Vector2(r2, 2.83), Vector2(r2 + 0.02, 2.84), Vector2(r2 + 0.03, 2.88), Vector2(r2 + 0.08, 2.95), Vector2(r2 + 0.13, 2.99), Vector2(r2 + 0.13, 3.03),
		Vector2(r2 + 0.1, 3.05), Vector2(r2 - 0.05, 3.08), Vector2(0.12, 3.14), Vector2(0.07, 3.16), Vector2(0.05, 3.2), Vector2(0.11, 3.27), Vector2(0.13, 3.33), Vector2(0.1, 3.38),
		Vector2(0.04, 3.4), Vector2(0.05, 3.43), Vector2(0.0, 3.46)], lasite, 40)
	mu.solmu(n, "Runko")
	# Luukut: messinkinen kehys ja pariluukku kohopeileineen, alla tuhkaluukku. Kehys ulottuu kaarevan pinnan sisään.
	var mes := messinki()
	var tumma := K.emali(Color(0.62, 0.45, 0.18))
	var z1 := sqrt(r * r - 0.21 * 0.21)
	S.laatikko(n, Vector3(0.42, 0.46, r + 0.03 - z1 + 0.02), Vector3(0, 0.8, (r + 0.03 + z1 - 0.02) / 2.0), tumma)
	for sx: float in [-1.0, 1.0]:
		S.laatikko(n, Vector3(0.175, 0.38, 0.012), Vector3(sx * 0.091, 0.8, r + 0.036), mes)
		S.laatikko(n, Vector3(0.115, 0.3, 0.004), Vector3(sx * 0.095, 0.8, r + 0.044), tumma)  # kohopeili: tumma ura ja kiillotettu keskus
		S.laatikko(n, Vector3(0.09, 0.275, 0.005), Vector3(sx * 0.095, 0.8, r + 0.047), mes)
		S.osa(n, B.sphere(0.013, 10), Vector3(sx * 0.02, 0.8, r + 0.05), mes)  # nupit sauman vieressä
		for yy: float in [0.67, 0.93]:
			S.osa(n, B.cyl(0.009, 0.009, 0.06, 8), Vector3(sx * 0.186, yy, r + 0.036), mes)
	var z2 := sqrt(r * r - 0.14 * 0.14)
	S.laatikko(n, Vector3(0.28, 0.14, r + 0.025 - z2 + 0.02), Vector3(0, 0.44, (r + 0.025 + z2 - 0.02) / 2.0), tumma)
	S.laatikko(n, Vector3(0.22, 0.09, 0.01), Vector3(0, 0.44, r + 0.03), mes)
	S.osa(n, B.sphere(0.012, 8), Vector3(0, 0.44, r + 0.042), mes)
	for yy: float in [2.2, 2.44]:  # peltien nupit ylärummussa päällekkäin
		K.putki(n, Vector3(0, yy, r2 - 0.01), Vector3(0, yy, r2 + 0.06), 0.006, mes, 6)
		S.osa(n, B.sphere(0.018, 10), Vector3(0, yy, r2 + 0.07), mes)
	S.laatikko(n, Vector3(0.9, 0.004, 0.42), Vector3(0, 0.002, r + 0.27), K.emali(Color(0.5, 0.39, 0.2)))  # kipinäpelti
	return n


# --- Valot ja seinäesineet ------------------------------------------------------------------------------------------

static func _liekkimat() -> StandardMaterial3D:
	if not _mat.has("liekki"):
		var m := StandardMaterial3D.new()
		m.albedo_color = Color(1.0, 0.8, 0.36)
		m.emission_enabled = true
		m.emission = Color(1.0, 0.72, 0.28)
		m.emission_energy_multiplier = 3.0
		_mat["liekki"] = m
	return _mat["liekki"]


## Steariinikynttilä (juuri alapäässä): varsi, valunut reuna, sydän ja liekki. Meta "liekki" = liekin MeshInstance3D (juuri sydämen
## päässä, joten se venyy ylöspäin; peli lepattaa sitä skaalalla (0,8; 1,7; 0,8), jolla liekin muoto on oikea). Erillistä valokehää
## (säteittäinen lisäävä billboard) ei ole: testiympäristön GL-piirrossa se näkyi osasta kulmista tasaisena neliönä.
static func kynttila(h: float, r := 0.011) -> Node3D:
	var n := Node3D.new()
	n.name = "Kynttila"
	var vaha := K.emali(Color(0.95, 0.92, 0.82))
	S.osa(n, B.cyl(r * 0.92, r, h, 10), Vector3(0, h / 2.0, 0), vaha)
	S.osa(n, B.cyl(r * 1.12, r * 0.95, 0.008, 10), Vector3(0, h - 0.006, 0), vaha)
	S.osa(n, B.cyl(0.0015, 0.0015, 0.012, 4), Vector3(0, h + 0.006, 0), B.mat(Color(0.08, 0.07, 0.06)))
	var mu := Muoto.new()
	mu.sorvi(Vector3.ZERO, Vector3.UP, [Vector2(0.0, 0.0), Vector2(0.008, 0.002), Vector2(0.015, 0.008), Vector2(0.017, 0.014), Vector2(0.013, 0.022), Vector2(0.006, 0.031),
		Vector2(0.0, 0.038)], _liekkimat(), 10)
	var liekki := mu.solmu(n, "Liekki")
	liekki.position = Vector3(0, h + 0.008, 0)
	liekki.scale = Vector3(0.8, 1.7, 0.8)
	liekki.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	liekki.set_meta("liikkuu", true)
	n.set_meta("liekki", liekki)
	return n


## Muotokuva tai maisemamaalaus kullatuissa kehyksissä (takapinta z = 0, juuri kuvan keskellä). aihe 0: muotokuva (siemen > 5: rouva,
## muuten herra), 1: maisema. Ripustusnyörit kattolistan alta.
static func muotokuva(koko: Vector2, siemen: float, aihe := 0) -> Node3D:
	var n := Node3D.new()
	n.name = "Muotokuva"
	var k := kulta()
	var kv := K.emali(Color(0.86, 0.68, 0.32))
	for a: Array in [[0.0, 0.11, 0.04, k], [0.012, 0.05, 0.062, kv], [0.085, 0.03, 0.07, kv]]:  # ulkoneva kehys kolmena listana sisältä ulos
		var u: float = a[0]
		var lev: float = a[1]
		for s: float in [-1.0, 1.0]:
			S.laatikko(n, Vector3(koko.x + 2.0 * (u + lev), lev, a[2]), Vector3(0, s * (koko.y / 2.0 + u + lev / 2.0), float(a[2]) / 2.0), a[3])
			S.laatikko(n, Vector3(lev, koko.y + 2.0 * u, a[2]), Vector3(s * (koko.x / 2.0 + u + lev / 2.0), 0, float(a[2]) / 2.0), a[3])
	for sx: float in [-1.0, 1.0]:
		for sy: float in [-1.0, 1.0]:  # kulmaruusukkeet
			var c := Vector3(sx * (koko.x / 2.0 + 0.055), sy * (koko.y / 2.0 + 0.055), 0.06)
			S.osa(n, B.sphere(0.045, 12), c, kv).scale = Vector3(1, 1, 0.5)
			for i in 6:
				S.osa(n, B.sphere(0.02, 8), c + Vector3(cos(i * PI / 3.0), sin(i * PI / 3.0), 0) * 0.045, k).scale = Vector3(1, 1, 0.6)
	var q := QuadMesh.new()
	q.size = koko
	var sm := ShaderMaterial.new()
	sm.shader = MUOTOKUVA
	sm.set_shader_parameter("seed", siemen)
	sm.set_shader_parameter("aihe", aihe)
	S.osa(n, q, Vector3(0, 0, 0.03), sm)
	for s: float in [-1.0, 1.0]:
		K.putki(n, Vector3(s * koko.x * 0.3, koko.y / 2.0 + 0.11, 0.02), Vector3(0, koko.y / 2.0 + 0.42, 0.02), 0.004, B.mat(Color(0.35, 0.08, 0.08)), 5)
	S.osa(n, B.sphere(0.018, 8), Vector3(0, koko.y / 2.0 + 0.42, 0.02), kv)
	return n


## Varjokuva (siluetti) soikeassa kehyksessä (takapinta z = 0, juuri kuvan keskellä): musta sivukuva kellertävällä paperilla.
## puoli = katseen suunta (-1 vasemmalle, +1 oikealle).
static func siluetti(puoli := 1.0, nainen := false) -> Node3D:
	var n := Node3D.new()
	n.name = "Siluetti"
	var musta := B.mat(Color(0.04, 0.04, 0.045))
	S.osa(n, B.cyl(0.1, 0.1, 0.014, 28), Vector3(0, 0, 0.007), K.emali(Color(0.1, 0.08, 0.07)), Vector3(90, 0, 0)).scale = Vector3(1, 1, 1.28)
	S.osa(n, B.cyl(0.088, 0.088, 0.004, 28), Vector3(0, 0, 0.015), kulta(), Vector3(90, 0, 0)).scale = Vector3(1, 1, 1.3)
	S.osa(n, B.cyl(0.078, 0.078, 0.004, 28), Vector3(0, 0, 0.0165), B.mat(Color(0.86, 0.8, 0.64)), Vector3(90, 0, 0)).scale = Vector3(1, 1, 1.32)
	# Sivukuva litteistä osista: pää, nenä, leuka, kaula, rinta ja tukka tai nuttura.
	var z := 0.0195
	S.osa(n, B.sphere(0.03, 14), Vector3(0, 0.022, z), musta).scale = Vector3(0.95, 1.12, 0.03)
	S.osa(n, B.sphere(0.01, 8), Vector3(puoli * 0.029, 0.014, z), musta).scale = Vector3(1.0, 0.9, 0.08)
	S.osa(n, B.sphere(0.011, 8), Vector3(puoli * 0.02, -0.008, z), musta).scale = Vector3(1.0, 0.8, 0.08)
	S.laatikko(n, Vector3(0.022, 0.035, 0.001), Vector3(-puoli * 0.004, -0.026, z), musta, Vector3(0, 0, puoli * 8.0))
	S.osa(n, B.sphere(0.045, 14), Vector3(-puoli * 0.006, -0.075, z), musta).scale = Vector3(1.15, 0.75, 0.02)
	if nainen:
		S.osa(n, B.sphere(0.016, 10), Vector3(-puoli * 0.024, 0.05, z), musta).scale = Vector3(1.0, 1.0, 0.05)
	else:
		S.osa(n, B.sphere(0.012, 8), Vector3(-puoli * 0.03, 0.0, z), musta).scale = Vector3(0.8, 1.6, 0.06)
	S.osa(n, B.cyl(0.006, 0.006, 0.004, 8), Vector3(0, 0.135, 0.004), messinki(), Vector3(90, 0, 0))
	return n


## Empirepeili seinälle (takapinta z = 0, juuri peilin keskellä): kullattu kehys, pylväät sivuilla, palmettikoristeinen otsalauta ja
## hopeoitu lasi, joka heijastaa himmeästi.
static func peili(koko := Vector2(0.7, 1.2)) -> Node3D:
	var n := Node3D.new()
	n.name = "Peili"
	var k := kulta()
	var kv := K.emali(Color(0.86, 0.68, 0.32))
	S.laatikko(n, Vector3(koko.x + 0.16, koko.y + 0.3, 0.02), Vector3(0, 0.07, 0.01), K.puu(MAHONKI, 1, 0.35))
	if not _mat.has("peililasi"):
		var pm := StandardMaterial3D.new()
		pm.albedo_color = Color(0.5, 0.55, 0.56)
		pm.metallic = 0.6
		pm.roughness = 0.08
		pm.emission_enabled = true
		pm.emission = Color(0.42, 0.36, 0.26)  # kynttilöiden kajo lasissa, kun ympäristö on pimeä
		pm.emission_energy_multiplier = 0.35
		_mat["peililasi"] = pm
	S.laatikko(n, Vector3(koko.x, koko.y, 0.006), Vector3(0, 0, 0.023), _mat["peililasi"])
	var mu := Muoto.new()
	for sx: float in [-1.0, 1.0]:
		mu.sorvi(Vector3(sx * (koko.x / 2.0 + 0.04), -koko.y / 2.0 - 0.02, 0.035), Vector3.UP, [Vector2(0.0, 0.0), Vector2(0.03, 0.0), Vector2(0.03, 0.03), Vector2(0.02, 0.04),
			Vector2(0.018, koko.y - 0.02), Vector2(0.028, koko.y), Vector2(0.03, koko.y + 0.035), Vector2(0.0, koko.y + 0.04)], k, 12)
	mu.solmu(n, "Pylvaat")
	S.laatikko(n, Vector3(koko.x + 0.2, 0.035, 0.05), Vector3(0, -koko.y / 2.0 - 0.0375, 0.025), kv)
	S.laatikko(n, Vector3(koko.x + 0.2, 0.03, 0.05), Vector3(0, koko.y / 2.0 + 0.035, 0.025), kv)
	S.laatikko(n, Vector3(koko.x + 0.26, 0.03, 0.065), Vector3(0, koko.y / 2.0 + 0.215, 0.0325), kv)
	for i in 7:  # palmetti otsalaudassa: lehdet viuhkana
		var a := (i - 3) * 0.36
		var lehti := S.osa(n, B.sphere(0.03, 8), Vector3(sin(a) * 0.07, koko.y / 2.0 + 0.085 + cos(a) * 0.055, 0.026), k)
		lehti.scale = Vector3(0.38, 1.6, 0.25)
		lehti.rotation.z = -a
	S.osa(n, B.sphere(0.022, 10), Vector3(0, koko.y / 2.0 + 0.075, 0.03), kv).scale = Vector3(1, 1, 0.5)
	return n


## Lampetti: soikea messinkikilpi, jonka keskellä kiillotettu heijastin, kaartuva varsi ja tippakuppi. Kynttilän paikka: get_meta("kynttila").
static func lampetti() -> Node3D:
	var n := Node3D.new()
	n.name = "Lampetti"
	var m := messinki()
	S.osa(n, B.sphere(0.075, 18), Vector3(0, 0.02, 0.008), m).scale = Vector3(0.8, 1.7, 0.16)
	S.osa(n, B.sphere(0.05, 16), Vector3(0, 0.03, 0.016), hopea()).scale = Vector3(0.75, 1.6, 0.14)
	S.osa(n, B.sphere(0.016, 10), Vector3(0, 0.165, 0.01), m)
	K.putkiketju(n, [Vector3(0, -0.05, 0.015), Vector3(0, -0.09, 0.05), Vector3(0, -0.09, 0.09), Vector3(0, -0.055, 0.12)], 0.007, m, 8)
	var mu := Muoto.new()
	mu.sorvi(Vector3(0, -0.06, 0.12), Vector3.UP, [Vector2(0.0, 0.0), Vector2(0.01, 0.002), Vector2(0.034, 0.008), Vector2(0.036, 0.012), Vector2(0.014, 0.012),
		Vector2(0.013, 0.035), Vector2(0.018, 0.04), Vector2(0.0, 0.04)], m, 16)
	mu.solmu(n, "Tippakuppi")
	n.set_meta("kynttila", Vector3(0, -0.022, 0.12))
	return n


## Kolmihaarainen kynttelikkö (juuri pöydän pinnassa). get_meta("kynttilat") = kynttilöiden alapäät.
static func kynttelikko() -> Node3D:
	var n := Node3D.new()
	n.name = "Kynttelikko"
	var m := messinki()
	var mu := Muoto.new()
	mu.sorvi(Vector3.ZERO, Vector3.UP, [Vector2(0.0, 0.0), Vector2(0.075, 0.0), Vector2(0.077, 0.008), Vector2(0.06, 0.016), Vector2(0.05, 0.028), Vector2(0.022, 0.04),
		Vector2(0.012, 0.06), Vector2(0.02, 0.075), Vector2(0.012, 0.09), Vector2(0.01, 0.15), Vector2(0.014, 0.2), Vector2(0.024, 0.215), Vector2(0.014, 0.23), Vector2(0.012, 0.25),
		Vector2(0.0, 0.25)], m, 20)
	var kohdat := []
	for k in 3:
		var ox := (k - 1) * 0.12
		var ala := Vector3(ox, 0.255 + (0.03 if k == 1 else 0.0), 0)
		if k != 1:
			mu.putki([Vector3(0, 0.215, 0), Vector3(ox * 0.45, 0.195, 0), Vector3(ox * 0.85, 0.205, 0), Vector3(ox, 0.24, 0)], 0.006, m, 8, 4)
		mu.sorvi(ala - Vector3(0, 0.02, 0), Vector3.UP, [Vector2(0.0, 0.0), Vector2(0.008, 0.002), Vector2(0.03, 0.01), Vector2(0.032, 0.014), Vector2(0.013, 0.014), Vector2(0.012, 0.032),
			Vector2(0.017, 0.037), Vector2(0.0, 0.037)], m, 16)
		kohdat.append(ala + Vector3(0, 0.016, 0))
	mu.solmu(n, "Jalka")
	n.set_meta("kynttilat", kohdat)
	return n


# --- Kalusteet ------------------------------------------------------------------------------------------------------

## Sorvattu pöydän- tai tuolinjalka: lattiasta korkeuteen h, paksuus r.
static func _jalka(mu: Muoto, at: Vector3, h: float, r: float, mat: Material) -> void:
	mu.sorvi(at, Vector3.UP, [Vector2(0.0, 0.0), Vector2(r * 0.55, 0.0), Vector2(r * 0.7, h * 0.03), Vector2(r * 0.5, h * 0.07), Vector2(r * 0.62, h * 0.3), Vector2(r * 0.85, h * 0.62),
		Vector2(r * 0.95, h * 0.68), Vector2(r * 0.6, h * 0.7), Vector2(r * 1.05, h * 0.74), Vector2(r * 0.7, h * 0.78), Vector2(r, h * 0.8), Vector2(r, h), Vector2(0.0, h)], mat, 18)


## Ruokapöytä valkoisella damastiliinalla: sorvatut mahonkijalat, kansi ja liina, jonka reuna laskeutuu laskoksina. Liinan pinta 0,773.
## Sarjaa ei ole: se jäisi liinan taakse, ja istujien polvet ovat sen kohdalla.
static func poyta(koko: Vector2) -> Node3D:
	var n := Node3D.new()
	n.name = "Ruokapoyta"
	var pm := K.puu(MAHONKI, 1, 0.35)
	var mu := Muoto.new()
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			_jalka(mu, Vector3(sx * (koko.x / 2.0 - 0.1), 0, sz * (koko.y / 2.0 - 0.1)), 0.71, 0.045, pm)
	mu.solmu(n, "Jalat")
	S.puu(n, Vector3(koko.x, 0.05, koko.y), Vector3(0, 0.735, 0), MAHONKI, Vector3.ZERO, 0.35)
	var damasti := K.kangas(LIINA, 4, LIINA.lightened(0.3), LIINA.darkened(0.04), 0.16)
	S.laatikko(n, Vector3(koko.x + 0.06, 0.012, koko.y + 0.06), Vector3(0, 0.767, 0), damasti)
	n.add_child(_helma(Vector2(koko.x + 0.06, koko.y + 0.06), 0.77, 0.23, damasti))
	return n


## Liinan roikkuva reuna pöydän ympäri: laskokset syvenevät alaspäin, ja kulmissa kangas roikkuu alempana. Pehmeää kangasta: istujan
## polvet saavat painua sen alle ja läpi (meta "pehmea").
static func _helma(koko: Vector2, y: float, pudotus: float, mat: Material) -> MeshInstance3D:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var piiri := 2.0 * (koko.x + koko.y)
	var kpl := int(piiri / 0.022)
	var rivit := 5
	for i in kpl + 1:
		var u := piiri * i / kpl
		var p := Vector2.ZERO
		var ulos := Vector2.ZERO
		var kulma := 0.0  # etäisyys lähimpään kulmaan
		if u < koko.x:
			p = Vector2(-koko.x / 2.0 + u, koko.y / 2.0)
			ulos = Vector2(0, 1)
			kulma = minf(u, koko.x - u)
		elif u < koko.x + koko.y:
			var v := u - koko.x
			p = Vector2(koko.x / 2.0, koko.y / 2.0 - v)
			ulos = Vector2(1, 0)
			kulma = minf(v, koko.y - v)
		elif u < 2.0 * koko.x + koko.y:
			var v := u - koko.x - koko.y
			p = Vector2(koko.x / 2.0 - v, -koko.y / 2.0)
			ulos = Vector2(0, -1)
			kulma = minf(v, koko.x - v)
		else:
			var v := u - 2.0 * koko.x - koko.y
			p = Vector2(-koko.x / 2.0, -koko.y / 2.0 + v)
			ulos = Vector2(-1, 0)
			kulma = minf(v, koko.y - v)
		var kf := 1.0 - smoothstep(0.0, 0.16, kulma)
		if kf > 0.0:  # kulmassa kangas kääntyy pyöreänä kartiona
			ulos = (ulos + p.sign() * kf * 0.7).normalized()
		for r in rivit + 1:
			var t := float(r) / rivit
			var aalto := (sin(u * 21.0) * 0.6 + sin(u * 33.0 + 1.3) * 0.4) * 0.011 * t
			var q := p + ulos * (aalto + 0.006 * t + kf * 0.035 * t)
			st.set_smooth_group(0)
			st.add_vertex(Vector3(q.x, y - t * (pudotus + kf * 0.07), q.y))
	for i in kpl:
		for r in rivit:
			var a := i * (rivit + 1) + r
			for x: int in [a, a + rivit + 1, a + 1, a + 1, a + rivit + 1, a + rivit + 2]:
				st.add_index(x)
	st.generate_normals()
	var mi := MeshInstance3D.new()
	mi.name = "Helma"
	mi.mesh = st.commit()
	mi.material_override = mat
	mi.set_meta("pehmea", true)
	return mi


## Empiretuoli: sorvatut etujalat, taipuvat takajalat, jotka jatkuvat selkäpuiksi, leveä ylälauta ja poikkipuu, pehmustettu istuin
## (pinta 0,48). Etupuoli -Z kuten istujalla, selkänoja +Z. Tuolin keskikohta EI ole istujan juuri: istuma-animaatiossa (Sitting_Idle,
## Sitting_Talking) lantio on juuren takana, joten tuoli asetetaan ISTUJA_Z juuren taakse (karolineburg_game.gd _chair).
## Mitattu 2026-12-25 yhdeksän vieraan paistetuista pinnoista juuren suhteen (z + = taakse, y lattiasta): pohkeiden takapinta
## z <= 0,034, reiden ja pakaran alapinta y 0,456…0,476 kun z 0,05…0,50, pakaran takapinta z 0,49 (y 0,45…0,65, keskellä) ja
## 0,456 selkäpuiden kohdalla (|x| 0,12…0,2), yläselkä 0,456 → 0,415 (y 0,7 → 1,0). Näistä: istuinlevyn etureuna 0,07, etujalat
## 0,105, selkäpuiden etupinta 0,471 istuimen tasolla, poikkipuun 0,486 ja ylälaudan 0,49. Pehmuste antaa periksi (meta "pehmea").
const ISTUJA_Z := 0.29


## Empiretuoli (juuri lattialla tuolin keskellä, etupuoli -Z). Istujan juuri on ISTUJA_Z tuolin keskikohdan edessä.
static func tuoli() -> Node3D:
	var n := Node3D.new()
	n.name = "Empiretuoli"
	var pm := K.puu(MAHONKI, 1, 0.35)
	S.puu(n, Vector3(0.46, 0.055, 0.44), Vector3(0, 0.425, 0), MAHONKI, Vector3.ZERO, 0.35)
	var pehmuste := S.pehmuste(Vector3(0.41, 0.035, 0.4), 0.015, 0.0)
	# Pehmuste painuu istujan alla: reiden alapinta on 0,4–2,4 cm pinnan alla (pehmeä pinta, sallittu painuma 3 cm).
	S.osa(n, pehmuste, Vector3(0, 0.4625, 0), K.kangas(Color(0.42, 0.08, 0.1), 1, Color(0.5, 0.12, 0.12), Color(0.62, 0.46, 0.2), 0.05)).set_meta("pehmea", 0.03)
	var mu := Muoto.new()
	for sx: float in [-0.195, 0.195]:
		_jalka(mu, Vector3(sx, 0, -0.185), 0.4, 0.028, pm)
		mu.putki([Vector3(sx, 0.0, 0.25), Vector3(sx, 0.2, 0.21), Vector3(sx, 0.42, 0.2), Vector3(sx, 0.7, 0.205), Vector3(sx, 0.98, 0.225)], 0.019, pm, 8, 4)
	mu.solmu(n, "Rungon puut")
	for a: Array in [[0.93, 0.12, 0.218, 4.0], [0.7, 0.05, 0.207, 1.5]]:  # leveä ylälauta ja poikkipuu selkäpuiden kaarella
		S.puu(n, Vector3(0.43, a[1], 0.022), Vector3(0, a[0], a[2]), MAHONKI, Vector3(a[3], 0, 0), 0.35)
	S.laatikko(n, Vector3(0.16, 0.012, 0.004), Vector3(0, 0.93, 0.2055), messinki(), Vector3(4, 0, 0))  # ylälaudan messinkiupotus istujan puolella
	return n


## Seinänvieruspenkki (pituus Z, istuinlauta lev x 0,06 korkeudella h): lauta, päätylaudat kaarileikkauksin ja sidepuu.
static func penkki(pit := 1.5, lev := 0.42, h := 0.43) -> Node3D:
	var n := Node3D.new()
	n.name = "Penkki"
	var c := Color(0.42, 0.28, 0.15)
	S.puu(n, Vector3(lev, 0.06, pit), Vector3(0, h, 0), c)
	for sz: float in [-1.0, 1.0]:
		S.puu(n, Vector3(lev - 0.06, 0.1, 0.06), Vector3(0, h - 0.08, sz * (pit / 2.0 - 0.15)), c.darkened(0.12))
		for sx: float in [-1.0, 1.0]:
			S.puu(n, Vector3(0.1, h - 0.13, 0.06), Vector3(sx * (lev / 2.0 - 0.08), (h - 0.13) / 2.0, sz * (pit / 2.0 - 0.15)), c.darkened(0.12))
	S.puu(n, Vector3(0.05, 0.07, pit - 0.36), Vector3(0, h - 0.2, 0), c.darkened(0.2))
	return n


## Kaappikello (juuri lattialla seinää vasten): maalattu kaappi, lasiluukku, kullatut listat, taulu ja heiluri. Syvyys 0,3.
static func kaappikello(aika := 19.5 * 60.0) -> Node3D:
	var n := Node3D.new()
	n.name = "Kaappikello"
	var c := Color(0.17, 0.25, 0.23)
	var k := K.emali(c)
	var kv := kulta()
	S.laatikko(n, Vector3(0.52, 0.4, 0.27), Vector3(0, 0.2, 0.14), k)
	S.laatikko(n, Vector3(0.56, 0.05, 0.3), Vector3(0, 0.025, 0.15), k)
	S.laatikko(n, Vector3(0.36, 1.1, 0.22), Vector3(0, 0.95, 0.12), k)
	S.laatikko(n, Vector3(0.5, 0.5, 0.27), Vector3(0, 1.75, 0.14), k)
	for y: float in [0.41, 1.5, 2.0]:
		S.laatikko(n, Vector3(0.56, 0.035, 0.3), Vector3(0, y, 0.15), kv)
	S.osa(n, B.cyl(0.25, 0.25, 0.27, 28), Vector3(0, 2.0, 0.14), k, Vector3(90, 0, 0)).scale = Vector3(1, 1, 0.55)
	S.osa(n, B.sphere(0.035, 12), Vector3(0, 2.17, 0.16), kv)
	S.laatikko(n, Vector3(0.36, 0.3, 0.004), Vector3(0, 0.2, 0.277), K.emali(c.lightened(0.08)))  # jalustan peili
	S.aseta(n, S.kello(0.17, aika, Color(0.72, 0.54, 0.24)), Vector3(0, 1.75, 0.275))
	# Heiluri lasin takana
	S.laatikko(n, Vector3(0.2, 0.75, 0.006), Vector3(0, 0.98, 0.232), B.mat(Color(0.03, 0.03, 0.03)))
	for s: float in [-1.0, 1.0]:
		S.laatikko(n, Vector3(0.02, 0.79, 0.014), Vector3(s * 0.11, 0.98, 0.236), kv)
		S.laatikko(n, Vector3(0.24, 0.02, 0.014), Vector3(0, 0.98 + s * 0.385, 0.236), kv)
	K.putki(n, Vector3(0, 1.34, 0.24), Vector3(0.02, 0.78, 0.24), 0.004, messinki(), 6)
	S.osa(n, B.cyl(0.055, 0.055, 0.008, 22), Vector3(0.022, 0.74, 0.242), messinki(), Vector3(90, 0, 0))
	return n


## Tarjoilusenkki (pituus X, etupuoli +Z, liinan pinta 0,89): mahonkirunko, vetolaatikkorivi, peiliovet, pilarit ja pitsireunainen liina.
static func senkki(lev: float, syv := 0.7) -> Node3D:
	var n := Node3D.new()
	n.name = "Senkki"
	var c := MAHONKI
	var z := syv / 2.0
	S.puu(n, Vector3(lev, 0.72, syv), Vector3(0, 0.46, 0), c, Vector3.ZERO, 0.35)
	S.puu(n, Vector3(lev + 0.06, 0.06, syv + 0.04), Vector3(0, 0.07, 0), c.darkened(0.25))
	S.puu(n, Vector3(lev + 0.1, 0.04, syv + 0.06), Vector3(0, 0.86, 0), c.lightened(0.06), Vector3.ZERO, 0.3)
	var mu := Muoto.new()
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			mu.sorvi(Vector3(sx * (lev / 2.0 - 0.06), 0, sz * (z - 0.06)), Vector3.UP, [Vector2(0, 0), Vector2(0.035, 0), Vector2(0.05, 0.02), Vector2(0.03, 0.045), Vector2(0, 0.05)], K.puu(c, 1))
	mu.solmu(n, "Jalat")
	var kpl := roundi(lev / 1.2)
	var w := lev / kpl
	var mes := messinki()
	var vaalea := K.puu(c.lightened(0.1), 0, 0.3)
	var tumma := K.puu(c.darkened(0.3), 0, 0.4)
	var pysty := K.puu(c, 1, 0.35)
	var mp := Muoto.new()  # peiliovien ja laatikoiden puuosat yhteen verkkoon
	for i in kpl + 1:  # pilasterit messinkikannoin
		var x := clampf(-lev / 2.0 + i * w, -lev / 2.0 + 0.035, lev / 2.0 - 0.035)
		_laatikko(mp, Vector3(0.06, 0.7, 0.03), Vector3(x, 0.46, z + 0.012), pysty)
		for y: float in [0.125, 0.79]:
			S.laatikko(n, Vector3(0.068, 0.03, 0.04), Vector3(x, y, z + 0.014), mes)
	for i in kpl:
		var x := -lev / 2.0 + (i + 0.5) * w
		_laatikko(mp, Vector3(w - 0.12, 0.13, 0.02), Vector3(x, 0.745, z + 0.008), vaalea)
		for s: float in [-1.0, 1.0]:  # laatikon renkaat
			S.osa(n, B.cyl(0.018, 0.018, 0.008, 14), Vector3(x + s * w * 0.24, 0.755, z + 0.02), mes, Vector3(90, 0, 0))
			K.putkiketju(n, [Vector3(x + s * w * 0.24 - 0.02, 0.752, z + 0.026), Vector3(x + s * w * 0.24 - 0.014, 0.73, z + 0.03), Vector3(x + s * w * 0.24 + 0.014, 0.73, z + 0.03),
				Vector3(x + s * w * 0.24 + 0.02, 0.752, z + 0.026)], 0.003, mes, 6)
			# Peiliovi: kehys ja koholla oleva keskipeili
			var ox := x + s * (w - 0.12) * 0.25
			var ow := (w - 0.14) * 0.5
			_laatikko(mp, Vector3(ow, 0.52, 0.016), Vector3(ox, 0.395, z + 0.006), pysty)
			_laatikko(mp, Vector3(ow - 0.13, 0.38, 0.012), Vector3(ox, 0.395, z + 0.018), vaalea)
			for t: float in [-1.0, 1.0]:
				_laatikko(mp, Vector3(0.014, 0.41, 0.012), Vector3(ox + t * (ow - 0.115) / 2.0, 0.395, z + 0.02), tumma)
				_laatikko(mp, Vector3(ow - 0.1, 0.014, 0.012), Vector3(ox, 0.395 + t * 0.198, z + 0.02), tumma)
			S.osa(n, B.sphere(0.013, 10), Vector3(x + s * 0.045, 0.42, z + 0.026), mes)
		S.laatikko(n, Vector3(0.014, 0.034, 0.006), Vector3(x + 0.045, 0.36, z + 0.018), mes)  # avainkilpi
	mp.solmu(n, "Peilit")
	# Liina ja sen pitsireuna etureunan yli
	S.laatikko(n, Vector3(lev, 0.01, syv + 0.05), Vector3(0, 0.885, 0), K.kangas(LIINA, 4, LIINA.lightened(0.3), LIINA.darkened(0.04), 0.16))
	S.laatikko(n, Vector3(lev, 0.1, 0.004), Vector3(0, 0.836, z + 0.034), K.pitsi(LIINA, 0.035))
	return n


## Laatikko Muotoon (yksi verkko monesta puuosasta): koko ja keskipiste.
static func _laatikko(mu: Muoto, koko: Vector3, pos: Vector3, mat: Material) -> void:
	var h := koko / 2.0
	var renkaat := []
	for y: float in [-h.y, h.y]:
		renkaat.append(PackedVector3Array([pos + Vector3(-h.x, y, -h.z), pos + Vector3(h.x, y, -h.z), pos + Vector3(h.x, y, h.z), pos + Vector3(-h.x, y, h.z)]))
	mu.loft(renkaat, mat)


# --- Pöytien tavarat ------------------------------------------------------------------------------------------------

## Kattaus istujan eteen (juuri liinan pinnassa, istuja suunnassa +Z ja katsoo -Z:aan, joten hänen oikea kätensä on +X): sinireunainen
## lautanen, sillä taiteltu lautasliina, haarukka vasemmalla, veitsi oikealla ja viinilasi veitsen yläpuolella.
## lasi = lasin paikka (x, z) tai Vector2.INF, jos lasia ei ole.
static func kattaus(lasi := Vector2(0.15, -0.17)) -> Node3D:
	var n := Node3D.new()
	n.name = "Kattaus"
	var pos := K.emali(Color(0.94, 0.94, 0.95))
	var sini := K.emali(Color(0.13, 0.22, 0.5))
	var hop := hopea()
	var mu := Muoto.new()
	mu.sorvi(Vector3.ZERO, Vector3.UP, [Vector2(0, 0), Vector2(0.065, 0), Vector2(0.075, 0.006), Vector2(0.118, 0.016), Vector2(0.121, 0.018)], pos, 28)
	# Leveä sininen reunaraita: kapea viiva hukkui pelin kamerassa valkoiseen liinaan.
	mu.sorvi(Vector3.ZERO, Vector3.UP, [Vector2(0.121, 0.018), Vector2(0.1165, 0.0195), Vector2(0.109, 0.0175), Vector2(0.097, 0.0152)], sini, 28)
	mu.sorvi(Vector3.ZERO, Vector3.UP, [Vector2(0.097, 0.0152), Vector2(0.088, 0.0135)], pos, 28)
	mu.sorvi(Vector3.ZERO, Vector3.UP, [Vector2(0.088, 0.0135), Vector2(0.083, 0.0125)], sini, 28)
	mu.sorvi(Vector3.ZERO, Vector3.UP, [Vector2(0.083, 0.0125), Vector2(0.074, 0.008), Vector2(0.0, 0.007)], pos, 28)
	mu.solmu(n, "Lautanen")
	# Haarukka: varsi, kaula ja kolme piikkiä. Veitsi: luupäinen kahva ja terä.
	var h := Vector3(-0.16, 0.003, 0.0)
	S.laatikko(n, Vector3(0.012, 0.003, 0.1), h + Vector3(0, 0, 0.045), hop)
	S.laatikko(n, Vector3(0.026, 0.003, 0.02), h + Vector3(0, 0, -0.012), hop)
	for k in 3:
		S.laatikko(n, Vector3(0.004, 0.003, 0.055), h + Vector3((k - 1) * 0.0105, 0, -0.045), hop)
	S.laatikko(n, Vector3(0.016, 0.009, 0.085), Vector3(0.16, 0.005, 0.055), K.emali(Color(0.86, 0.82, 0.7)))
	S.laatikko(n, Vector3(0.018, 0.002, 0.115), Vector3(0.16, 0.003, -0.045), hop)
	var liina := lautasliina()
	liina.position = Vector3(0, 0.0075, 0)
	n.add_child(liina)
	if lasi != Vector2.INF:
		var g := Muoto.new()
		var lp := Vector3(lasi.x, 0, lasi.y)
		g.sorvi(lp, Vector3.UP, [Vector2(0, 0), Vector2(0.03, 0.001), Vector2(0.028, 0.004), Vector2(0.006, 0.009), Vector2(0.0045, 0.05), Vector2(0.007, 0.056),
			Vector2(0.022, 0.066), Vector2(0.032, 0.085), Vector2(0.034, 0.11), Vector2(0.031, 0.125)], K.lasi(Color(0.86, 0.92, 0.95), 0.4), 18)
		g.sorvi(lp, Vector3.UP, [Vector2(0, 0.064), Vector2(0.02, 0.068), Vector2(0.0295, 0.086), Vector2(0.03, 0.095), Vector2(0, 0.095)], K.emali(Color(0.3, 0.02, 0.05)), 16)
		g.solmu(n, "Viinilasi").cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return n


## Hiottu lasikarahvi tulppineen (juuri pohjassa), sisällä punaviiniä.
static func karahvi() -> Node3D:
	var n := Node3D.new()
	n.name = "Karahvi"
	var g := Muoto.new()
	g.sorvi(Vector3.ZERO, Vector3.UP, [Vector2(0, 0.004), Vector2(0.05, 0.004), Vector2(0.058, 0.03), Vector2(0.06, 0.09), Vector2(0.045, 0.125), Vector2(0.018, 0.15), Vector2(0.017, 0.17),
		Vector2(0.0, 0.17)], K.emali(Color(0.2, 0.01, 0.03)), 18)
	g.sorvi(Vector3.ZERO, Vector3.UP, [Vector2(0, 0), Vector2(0.055, 0), Vector2(0.064, 0.03), Vector2(0.066, 0.09), Vector2(0.05, 0.13), Vector2(0.022, 0.155), Vector2(0.021, 0.215),
		Vector2(0.03, 0.225), Vector2(0.03, 0.23), Vector2(0.012, 0.232), Vector2(0.012, 0.25), Vector2(0.026, 0.268), Vector2(0.022, 0.29), Vector2(0.0, 0.296)],
		K.lasi(Color(0.88, 0.93, 0.95), 0.22), 18)
	g.solmu(n, "Lasi").cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return n


## Leipäkori: punottu pajukori (kuvio raitakankaalla), liina ja viipaloitu ruislimppu.
static func leipakori() -> Node3D:
	var n := Node3D.new()
	n.name = "Leipakori"
	var mu := Muoto.new()
	var paju := K.kangas(Color(0.62, 0.45, 0.24), 1, Color(0.5, 0.34, 0.17), Color(0.4, 0.26, 0.12), 0.012)
	mu.sorvi(Vector3.ZERO, Vector3.UP, [Vector2(0, 0), Vector2(0.1, 0), Vector2(0.125, 0.03), Vector2(0.14, 0.065), Vector2(0.146, 0.07), Vector2(0.14, 0.075), Vector2(0.128, 0.06),
		Vector2(0.11, 0.03), Vector2(0.0, 0.02)], paju, 20)
	mu.solmu(n, "Kori").scale = Vector3(1.35, 1.0, 1.0)
	S.laatikko(n, Vector3(0.3, 0.004, 0.2), Vector3(0, 0.04, 0), K.kangas(LIINA, 5), Vector3(0, 12, 0))
	var kuori := K.emali(Color(0.3, 0.17, 0.08))
	var sisus := B.mat(Color(0.5, 0.34, 0.2))
	for k in 5:  # viipaleet limittäin: jokaisella oma leikkauspinta
		var x := -0.09 + k * 0.042
		S.osa(n, B.cyl(0.05, 0.05, 0.02, 14), Vector3(x, 0.075, 0.0), kuori, Vector3(0, 0, 62)).scale = Vector3(1.0, 1.0, 1.25)
		S.osa(n, B.cyl(0.044, 0.044, 0.021, 14), Vector3(x, 0.075, 0.0), sisus, Vector3(0, 0, 62)).scale = Vector3(1.0, 1.0, 1.25)
	return n


## Jalallinen hedelmämalja: posliinimalja ja omenia.
static func hedelmamalja() -> Node3D:
	var n := Node3D.new()
	n.name = "Hedelmamalja"
	var mu := Muoto.new()
	mu.sorvi(Vector3.ZERO, Vector3.UP, [Vector2(0, 0), Vector2(0.06, 0), Vector2(0.062, 0.006), Vector2(0.02, 0.02), Vector2(0.015, 0.06), Vector2(0.03, 0.075), Vector2(0.1, 0.1), Vector2(0.135, 0.135),
		Vector2(0.138, 0.14), Vector2(0.13, 0.138), Vector2(0.095, 0.108), Vector2(0.0, 0.095)], K.emali(Color(0.94, 0.94, 0.95)), 24)
	mu.sorvi(Vector3.ZERO, Vector3.UP, [Vector2(0.138, 0.14), Vector2(0.134, 0.1425), Vector2(0.126, 0.137)], K.emali(Color(0.13, 0.22, 0.5)), 24)
	mu.solmu(n, "Malja")
	var varit := [Color(0.7, 0.12, 0.1), Color(0.75, 0.6, 0.15), Color(0.55, 0.62, 0.2), Color(0.72, 0.2, 0.12), Color(0.8, 0.5, 0.15)]
	for k in 6:
		var a := k * TAU / 5.0
		var at := Vector3(cos(a) * 0.072, 0.135, sin(a) * 0.072) if k < 5 else Vector3(0, 0.175, 0)
		S.osa(n, B.sphere(0.04, 12), at, K.emali(varit[k % 5])).scale = Vector3(1.0, 0.9, 1.0)
		S.osa(n, B.cyl(0.002, 0.002, 0.016, 4), at + Vector3(0, 0.038, 0), B.mat(Color(0.25, 0.16, 0.08)))
	return n


## Suola-astia: pieni jalallinen lasiastia ja luulusikka.
static func suola_astia() -> Node3D:
	var n := Node3D.new()
	n.name = "Suola"
	var mu := Muoto.new()
	mu.sorvi(Vector3.ZERO, Vector3.UP, [Vector2(0, 0), Vector2(0.022, 0), Vector2(0.008, 0.008), Vector2(0.008, 0.016), Vector2(0.028, 0.03), Vector2(0.03, 0.04), Vector2(0.026, 0.04),
		Vector2(0.0, 0.03)], hopea(), 14)
	mu.sorvi(Vector3.ZERO, Vector3.UP, [Vector2(0.0, 0.03), Vector2(0.025, 0.038), Vector2(0.0, 0.041)], B.mat(Color(0.96, 0.96, 0.95)), 12)
	mu.solmu(n, "Astia")
	return n


## Pino lautasia (senkille): kpl sinireunaista lautasta päällekkäin.
static func lautaspino(kpl := 6) -> Node3D:
	var n := Node3D.new()
	n.name = "Lautaspino"
	var pos := K.emali(Color(0.94, 0.94, 0.95))
	var sini := K.emali(Color(0.13, 0.22, 0.5))
	var mu := Muoto.new()
	for k in kpl:
		var o := Vector3(0, k * 0.011, 0)
		mu.sorvi(o, Vector3.UP, [Vector2(0, 0), Vector2(0.065, 0), Vector2(0.075, 0.006), Vector2(0.118, 0.016), Vector2(0.121, 0.018)], pos, 24)
		mu.sorvi(o, Vector3.UP, [Vector2(0.121, 0.018), Vector2(0.1165, 0.0195), Vector2(0.109, 0.0175)], sini, 24)
		if k == kpl - 1:
			mu.sorvi(o, Vector3.UP, [Vector2(0.109, 0.0175), Vector2(0.074, 0.008), Vector2(0.0, 0.007)], pos, 24)
	mu.solmu(n, "Lautaset")
	return n


## Tumma viinipullo (käsin puhallettu, olkapäät pyöreät) ja lakattu korkki.
static func pullo() -> Node3D:
	var n := Node3D.new()
	n.name = "Pullo"
	var mu := Muoto.new()
	mu.sorvi(Vector3.ZERO, Vector3.UP, [Vector2(0, 0.006), Vector2(0.03, 0.0), Vector2(0.04, 0.004), Vector2(0.042, 0.02), Vector2(0.042, 0.15), Vector2(0.034, 0.185),
		Vector2(0.016, 0.215), Vector2(0.014, 0.275),
		Vector2(0.018, 0.28), Vector2(0.018, 0.29), Vector2(0.0, 0.29)], K.emali(Color(0.06, 0.1, 0.05)), 16)
	mu.sorvi(Vector3(0, 0.29, 0), Vector3.UP, [Vector2(0.0, 0.0), Vector2(0.015, 0.0), Vector2(0.015, 0.012), Vector2(0.0, 0.014)], K.emali(Color(0.5, 0.08, 0.06)), 10)
	mu.solmu(n, "Pullo")
	return n


## Puinen haarikka (kimpiastia): laudat, vannepajut ja korva.
static func haarikka() -> Node3D:
	var n := Node3D.new()
	n.name = "Haarikka"
	var mu := Muoto.new()
	var puu := K.puu(Color(0.55, 0.4, 0.22), 1, 0.7)
	mu.sorvi(Vector3.ZERO, Vector3.UP, [Vector2(0, 0), Vector2(0.055, 0), Vector2(0.048, 0.13), Vector2(0.042, 0.13), Vector2(0.046, 0.02), Vector2(0.0, 0.02)], puu, 14)
	for y: float in [0.025, 0.1]:
		mu.sorvi(Vector3(0, y, 0), Vector3.UP, [Vector2(0.056 - y * 0.055, 0.0), Vector2(0.058 - y * 0.055, 0.004), Vector2(0.056 - y * 0.055, 0.012)], K.puu(Color(0.3, 0.2, 0.1), 0, 0.7), 14)
	mu.putki([Vector3(0.05, 0.11, 0), Vector3(0.085, 0.1, 0), Vector3(0.09, 0.06, 0), Vector3(0.052, 0.035, 0)], 0.008, puu, 6, 3)
	mu.sorvi(Vector3.ZERO, Vector3.UP, [Vector2(0.0, 0.118), Vector2(0.043, 0.118)], B.mat(Color(0.32, 0.18, 0.06)), 14)
	mu.solmu(n, "Haarikka")
	return n


## Solmittu matto lattialle (puolikas m). Nukka on pehmeää (meta "pehmea": kengän pohja painuu siihen).
static func matto(puoli: Vector2) -> Node3D:
	var n := Node3D.new()
	n.name = "Matto"
	var m := ShaderMaterial.new()
	m.shader = MATTO
	m.set_shader_parameter("puoli", puoli)
	var mi := S.laatikko(n, Vector3(puoli.x * 2.0, 0.008, puoli.y * 2.0), Vector3(0, 0.004, 0), m)
	mi.set_meta("pehmea", true)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for s: float in [-1.0, 1.0]:
		var hapsu := S.laatikko(n, Vector3(0.06, 0.003, puoli.y * 1.98), Vector3(s * (puoli.x + 0.03), 0.002, 0), K.pitsi(Color(0.75, 0.68, 0.52), 0.014))
		hapsu.set_meta("pehmea", true)
		hapsu.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return n


## Matala messinkinen kynttilänjalka (juuri pohjassa). Kynttilän paikka: get_meta("kynttila").
static func kynttilanjalka() -> Node3D:
	var n := Node3D.new()
	n.name = "Kynttilanjalka"
	var mu := Muoto.new()
	mu.sorvi(Vector3.ZERO, Vector3.UP, [Vector2(0.0, 0.0), Vector2(0.05, 0.0), Vector2(0.052, 0.006), Vector2(0.03, 0.012), Vector2(0.012, 0.02), Vector2(0.01, 0.05), Vector2(0.022, 0.058),
		Vector2(0.022, 0.066), Vector2(0.0, 0.066)], messinki(), 16)
	mu.solmu(n, "Jalka")
	n.set_meta("kynttila", Vector3(0, 0.066, 0))
	return n


## Taiteltu lautasliina telttana lautaselle (juuri lautasen pohjalla, harja X-suuntaan). Umpinainen kolmiosärmiö.
static func lautasliina() -> Node3D:
	var n := Node3D.new()
	n.name = "Lautasliina"
	var mu := Muoto.new()
	var renkaat := []
	for x: float in [-0.05, 0.05]:
		renkaat.append(PackedVector3Array([Vector3(x, 0.0, -0.036), Vector3(x, 0.0, 0.036), Vector3(x, 0.058, 0.0)]))
	mu.loft(renkaat, K.kangas(LIINA.lightened(0.15), 5))
	mu.solmu(n, "Liina").set_meta("pehmea", true)
	return n


## Muistivihko, mustepullo ja sulkakynä (juuri pöydän pinnassa vihkon keskellä): avoin vihko, jonka sivuilla on käsialaa viivoina.
static func muistivihko() -> Node3D:
	var n := Node3D.new()
	n.name = "Muistivihko"
	S.laatikko(n, Vector3(0.17, 0.008, 0.225), Vector3(0, 0.004, 0), K.emali(Color(0.25, 0.14, 0.08)))
	var paperi := B.mat(Color(0.93, 0.9, 0.8))
	S.laatikko(n, Vector3(0.156, 0.006, 0.21), Vector3(0, 0.011, 0), paperi)
	var e := S.Era.new()
	for r in 9:  # käsialarivit: eripituisia viivoja
		e.laatikko(Vector3(0.1 + 0.03 * sin(r * 2.3), 0.0006, 0.004), Vector3(-0.012 + 0.012 * sin(r * 2.3), 0.0143, -0.085 + r * 0.018), Color(0.16, 0.14, 0.2))
	e.valmis(n, "Teksti")
	var mu := Muoto.new()
	mu.sorvi(Vector3(0.15, 0, -0.03), Vector3.UP, [Vector2(0.0, 0.0), Vector2(0.026, 0.0), Vector2(0.028, 0.03), Vector2(0.012, 0.038), Vector2(0.012, 0.046), Vector2(0.0, 0.044)],
		K.emali(Color(0.07, 0.07, 0.1)), 12)
	# Sulka mustepullossa: ruoto ja litteä höyty
	mu.tanko(Vector3(0.15, 0.03, -0.03), Vector3(0.21, 0.2, -0.12), 0.003, B.mat(Color(0.92, 0.9, 0.84)), 0.0015, 6)
	mu.solmu(n, "Mustepullo")
	var hoyty := S.osa(n, B.sphere(0.05, 10), Vector3(0.192, 0.143, -0.093), B.mat(Color(0.95, 0.94, 0.9)))
	hoyty.scale = Vector3(0.05, 1.25, 0.32)
	hoyty.rotation = Vector3(-0.44, 0.0, -0.31)
	return n
