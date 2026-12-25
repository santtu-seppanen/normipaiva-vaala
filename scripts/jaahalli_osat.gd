## Jäähallin (jaahalli_game.gd) kuori, katto, laidat ja jään pinta: vain grafiikkaa, pelin mitat annetaan parametreina. Katsomo, aitiot
## ja muu kalustus ovat tiedostossa jaahalli_katsomo.gd, jäänhoitokone tiedostossa jaahalli_kone.gd.
## Esikuvat ovat Kajaanin jäähallin sisäkuvia (Yle, luettelo tiedostossa docs/sisatilat.md): valkoiset teräsristikot ja poimulevykatto,
## pitkä pyöreä ilmanvaihtoputki, vaakauritetut valkoiset peltielementit betonipilarein, valkoiset laidat keltaisin potkulistoin ja
## sinisin kaitein, sinivalkoiset harkkoseinät ja tummanpunaiset putkikaiteet.
## Halli on 92 m pitkä: isot pinnat saavat suodatetun varjostimen (jaahalli_pinta.gdshader), ja sadat pienet osat kootaan
## sisustus.gd:n Era:lla muutamaksi verkoksi. Kaikki koordinaatit ovat hallin kehyksessä (kentän keskipiste origossa, jää y = 0).

const B := preload("res://scripts/build.gd")
const S := preload("res://scripts/sisustus.gd")
const K := preload("res://scripts/kalusteet.gd")
const PINTA := preload("res://shaders/jaahalli_pinta.gdshader")
const JAA := preload("res://shaders/jaahalli_jaa.gdshader")
const VERKKO := preload("res://shaders/sali_verkko.gdshader")

const TOP := 12.0  # katon alapinta
const X0 := -38.0  # seinien keskilinjat (0,3 m paksut)
const X1 := 54.0
const Z0 := -35.0
const Z1 := 29.0
const RISTIKKO_X := -36.0  # ensimmäinen kattoristikko, jako RISTIKKO_V, RISTIKOITA kappaletta; pilarit samoilla kohdilla
const RISTIKKO_V := 6.5
const RISTIKOITA := 14
const ALAPAARRE := 10.4  # ristikon alapaarteen keskilinja (alapinta 10,3): pelin kamera käy korkeimmillaan 10 m:ssä
const KATTO_KERROS := 2  # katto on omassa näkyvyyskerroksessaan: kentän valot olisivat siinä kuumia läikkiä (katto()-valo valaisee sen)
const TALLI_Z := 3.5  # tallin nosto-oven puolileveys ja korkeus
const TALLI_H := 4.6

const VALKO := Color(0.93, 0.93, 0.9)
const TERAS := Color(0.86, 0.86, 0.82)  # maalattu kattoteräs
const HARMAA := Color(0.6, 0.62, 0.64)
const PUNA := Color(0.46, 0.09, 0.1)  # putkikaiteet
const SINI := Color(0.13, 0.28, 0.6)
const KELTA := Color(0.95, 0.78, 0.15)
const TUMMA := Color(0.13, 0.13, 0.15)


# --- Apurit ---------------------------------------------------------------------------------------------------------

static func pinta(laji: int, v1: Color, v2 := Color(0.6, 0.6, 0.58), karheus := 0.8) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = PINTA
	m.set_shader_parameter("laji", laji)
	m.set_shader_parameter("v1", v1)
	m.set_shader_parameter("v2", v2)
	m.set_shader_parameter("karheus", karheus)
	return m


## Suorakulmainen kappale rajoista: x = (x0, x1), y ja z samoin.
static func pala(e: S.Era, x: Vector2, y: Vector2, z: Vector2, c := Color.WHITE) -> void:
	e.laatikko(Vector3(x.y - x.x, y.y - y.x, z.y - z.x), Vector3(x.x + x.y, y.x + y.y, z.x + z.y) / 2.0, c)


static func _suunta(a: Vector3, b: Vector3) -> Basis:
	var y := (b - a).normalized()
	var x := y.cross(Vector3.UP if absf(y.y) < 0.9 else Vector3.RIGHT).normalized()
	return Basis(x, y, x.cross(y))


## Suorakaiteen muotoinen sauva pisteiden välille.
static func sauva(e: S.Era, a: Vector3, b: Vector3, lev: float, syv: float, c: Color) -> void:
	e.b.add(B.boxm(Vector3(lev, a.distance_to(b), syv)), Transform3D(_suunta(a, b), (a + b) / 2.0), c)


static func putki(e: S.Era, a: Vector3, b: Vector3, r: float, c: Color, sivut := 6) -> void:
	e.b.add(B.cyl(r, r, a.distance_to(b), sivut), Transform3D(_suunta(a, b), (a + b) / 2.0), c)


static func kerros(mi: MeshInstance3D) -> MeshInstance3D:
	mi.layers = KATTO_KERROS
	return mi


## Uusi kyltti seinään tai laitaan: teksti vain etupuolella (paikallinen +Z), rot = kierto pystyakselin ympäri.
static func kyltti(p: Node3D, t: String, pos: Vector3, rot: float, bg: Color, fg: Color, rivi: float, font: int, reuna := Color(0.97, 0.97, 0.95),
		fontti := "virallinen") -> Node3D:
	var k := B.sign_plate(p, t, bg, fg, rivi, font, reuna, fontti, {"yksi": true, "ruuvit": 0.0, "kuluma": 0.25})
	k.position = pos
	k.rotation.y = rot
	k.set_meta("liikkuu", true)
	return k


## Hallin ilma pelin kameralle: maailman ympäristö (sävykartta, SSAO ja muut asetukset), mutta taivaan sijasta tasainen kylmän hallin
## hajavalo. Halli on umpinainen, joten vuorokaudenaika ja sää eivät näy siinä.
static func ilma(maailma: Environment) -> Environment:
	var e: Environment = maailma.duplicate() if maailma != null else Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0.5, 0.52, 0.54)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.94, 0.97, 1.0)
	e.ambient_light_energy = 0.5
	e.reflected_light_source = Environment.REFLECTION_SOURCE_BG
	e.fog_enabled = false
	e.volumetric_fog_enabled = false
	e.tonemap_exposure = 1.05
	return e


# --- Jää ------------------------------------------------------------------------------------------------------------

## Jään materiaali: merkinnät ja naarmut varjostimessa, peite = hoidetut ruudut (R8, 1/255 = hoidettu).
static func jaa(peite: Texture2D, puoli: Vector2, sade: float, lamppu_y: float) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = JAA
	m.set_shader_parameter("peite", peite)
	m.set_shader_parameter("puoli", puoli)
	m.set_shader_parameter("sade", sade)
	m.set_shader_parameter("lamppu_y", lamppu_y)
	return m


# --- Kuori ----------------------------------------------------------------------------------------------------------

## Lattia, seinät pilareineen, yläikkunat, tallin aukko ja konetalli. hx, hz = kentän puolikkaat.
static func kuori(p: Node3D, hx: float, hz: float) -> void:
	# Betonilattia paloina: kentän alla 3 cm alempana, koneen kaistalla oma kumimatto samassa tasossa (Kauko seisoo sen vieressä).
	var e := S.Era.new()
	var ala := -0.2
	pala(e, Vector2(X0, -hx), Vector2(ala, 0), Vector2(Z0, Z1))
	pala(e, Vector2(-hx, hx), Vector2(ala, 0), Vector2(Z0, -hz))
	pala(e, Vector2(-hx, hx), Vector2(ala, 0), Vector2(hz, Z1))
	pala(e, Vector2(-hx, hx), Vector2(ala, -0.03), Vector2(-hz, hz))
	pala(e, Vector2(hx, 52), Vector2(ala, 0), Vector2(Z0, -3.3))
	pala(e, Vector2(hx, 52), Vector2(ala, 0), Vector2(3.3, Z1))
	pala(e, Vector2(52, 63), Vector2(ala, 0), Vector2(Z0, Z1))
	e.valmis(p, "Lattia", pinta(2, Color(0.5, 0.51, 0.52), Color(0.42, 0.43, 0.45), 0.6))
	e = S.Era.new()
	pala(e, Vector2(hx, 52), Vector2(ala, 0), Vector2(-3.3, 3.3))
	e.valmis(p, "Kumimatto", pinta(5, Color(0.25, 0.26, 0.28), Color(0.4, 0.42, 0.45), 0.85))
	# Seinät: etelä ja pohjoinen, länsi ja itä (jossa tallin aukko).
	var pelti := pinta(0, Color(0.84, 0.85, 0.84), Color(0.6, 0.62, 0.64), 0.55)
	for z: float in [Z0, Z1]:
		e = S.Era.new()
		pala(e, Vector2(X0, X1), Vector2(0, TOP), Vector2(z - 0.15, z + 0.15))
		e.valmis(p, "Seina", pelti)
	e = S.Era.new()
	pala(e, Vector2(X0 - 0.15, X0 + 0.15), Vector2(0, TOP), Vector2(Z0, Z1))
	e.valmis(p, "Seina", pelti)
	e = S.Era.new()
	pala(e, Vector2(X1 - 0.15, X1 + 0.15), Vector2(0, TOP), Vector2(Z0, -TALLI_Z))
	pala(e, Vector2(X1 - 0.15, X1 + 0.15), Vector2(0, TOP), Vector2(TALLI_Z, Z1))
	pala(e, Vector2(X1 - 0.15, X1 + 0.15), Vector2(TALLI_H, TOP), Vector2(-TALLI_Z, TALLI_Z))
	e.valmis(p, "Seina", pelti)
	# Betonisokkeli ja pilarit ristikoiden kohdalla, peltilista katon rajassa, kaapelihylly pitkin eteläseinää.
	e = S.Era.new()
	var bet := Color(0.62, 0.62, 0.6)
	var zs := Z1 - 0.15
	var zn := Z0 + 0.15
	for s: Array in [[zs - 0.06, zs], [zn, zn + 0.06]]:
		pala(e, Vector2(X0 + 0.15, X1 - 0.15), Vector2(0, 0.5), Vector2(s[0], s[1]), bet)
	for k in RISTIKOITA:
		var x := RISTIKKO_X + k * RISTIKKO_V
		for z: float in [zs - 0.22, zn + 0.22]:
			pala(e, Vector2(x - 0.22, x + 0.22), Vector2(0, ALAPAARRE - 0.12), Vector2(z - 0.22, z + 0.22), bet)
			pala(e, Vector2(x - 0.3, x + 0.3), Vector2(ALAPAARRE - 0.3, ALAPAARRE - 0.1), Vector2(z - 0.3, z + 0.3), bet.darkened(0.12))
	for z: float in [-28.0, -21.5, -15.0, -8.5, 8.5, 15.0, 21.5]:
		pala(e, Vector2(X0 + 0.15, X0 + 0.5), Vector2(0, TOP), Vector2(z - 0.2, z + 0.2), bet)
		pala(e, Vector2(X1 - 0.5, X1 - 0.15), Vector2(0, TOP), Vector2(z - 0.2, z + 0.2), bet)
	for s: Array in [[X0 + 0.15, X0 + 0.21], [X1 - 0.21, X1 - 0.15]]:
		pala(e, Vector2(s[0], s[1]), Vector2(0, 0.5), Vector2(Z0, -TALLI_Z - 0.4), bet)
		pala(e, Vector2(s[0], s[1]), Vector2(0, 0.5), Vector2(TALLI_Z + 0.4, Z1), bet)
	pala(e, Vector2(X0 + 0.15, X0 + 0.21), Vector2(0, 0.5), Vector2(-TALLI_Z - 0.4, TALLI_Z + 0.4), bet)
	e.valmis(p, "Pilarit")
	_ylaikkunat(p, zs)
	_talli(p)


## Ikkunanauha eteläseinän yläosassa: tumma talvi-ilta lasin takana, alumiinipuitteet joka metrillä.
static func _ylaikkunat(p: Node3D, z: float) -> void:
	var lasi := StandardMaterial3D.new()
	lasi.albedo_color = Color(0.07, 0.1, 0.17)
	lasi.roughness = 0.08
	lasi.metallic_specular = 0.7
	var e := S.Era.new()
	var a := S.Era.new()
	for k in RISTIKOITA - 1:
		var x0 := RISTIKKO_X + k * RISTIKKO_V + 0.34
		var x1 := x0 + RISTIKKO_V - 0.68
		pala(e, Vector2(x0, x1), Vector2(8.3, 9.5), Vector2(z - 0.03, z))
		for y: float in [8.3, 9.5]:
			pala(a, Vector2(x0, x1), Vector2(y - 0.05, y + 0.05), Vector2(z - 0.07, z), HARMAA.lightened(0.2))
		for i in 7:
			var x := lerpf(x0, x1, i / 6.0)
			pala(a, Vector2(x - 0.03, x + 0.03), Vector2(8.3, 9.5), Vector2(z - 0.065, z), HARMAA.lightened(0.2))
	e.valmis(p, "Ylaikkunat", lasi)
	a.valmis(p, "Ylapuitteet")


## Konetalli itäseinän takana: nosto-ovi ylhäällä, varoitusraidat pielissä, harkkoseinät, loisteputket, työpöytä, vesiletku, lumikasa.
static func _talli(p: Node3D) -> void:
	var a := X1 + 0.15
	var b := X1 + 7.5
	var e := S.Era.new()
	for s: float in [-1.0, 1.0]:
		var z := s * 5.0
		pala(e, Vector2(a, b), Vector2(0, 5.4), Vector2(z - 0.1, z + 0.1))
	pala(e, Vector2(b, b + 0.2), Vector2(0, 5.4), Vector2(-5.1, 5.1))
	e.valmis(p, "Talliseinat", pinta(6, Color(0.87, 0.88, 0.86), Color(0.3, 0.43, 0.62), 0.75))
	e = S.Era.new()
	pala(e, Vector2(a, b), Vector2(5.3, 5.4), Vector2(-5.1, 5.1), Color(0.66, 0.67, 0.67))
	# Nosto-oven karmit raitoineen, johdekiskot ja ylös vedetyt lamellit.
	var x := X1 - 0.15
	for s: float in [-1.0, 1.0]:
		for k in 12:
			var y0 := k * TALLI_H / 12.0
			pala(e, Vector2(x - 0.05, a + 0.02), Vector2(y0, y0 + TALLI_H / 12.0), Vector2(s * TALLI_Z - 0.09, s * TALLI_Z + 0.09), KELTA if k % 2 == 0 else TUMMA)
		pala(e, Vector2(a, a + 0.08), Vector2(0, 4.7), Vector2(s * (TALLI_Z + 0.16) - 0.04, s * (TALLI_Z + 0.16) + 0.04), HARMAA)
		pala(e, Vector2(a, a + 3.4), Vector2(4.92, 5.0), Vector2(s * (TALLI_Z + 0.16) - 0.04, s * (TALLI_Z + 0.16) + 0.04), HARMAA)
	pala(e, Vector2(x - 0.05, a + 0.02), Vector2(TALLI_H, TALLI_H + 0.2), Vector2(-TALLI_Z - 0.09, TALLI_Z + 0.09), HARMAA)
	for k in 5:
		pala(e, Vector2(a + 0.35 + k * 0.6, a + 0.92 + k * 0.6), Vector2(4.93, 4.98), Vector2(-TALLI_Z, TALLI_Z), Color(0.75, 0.77, 0.78))
	pala(e, Vector2(a + 0.02, a + 0.07), Vector2(TALLI_H - 0.25, TALLI_H + 0.2), Vector2(-TALLI_Z, TALLI_Z), Color(0.75, 0.77, 0.78))
	# Työpöytä, hylly purkkeineen, terätelineet ja renkaat takaseinällä.
	var tp := Color(0.5, 0.36, 0.22)
	pala(e, Vector2(b - 0.75, b - 0.02), Vector2(0.86, 0.92), Vector2(-4.6, -1.6), tp)
	for z: float in [-4.5, -3.1, -1.7]:
		pala(e, Vector2(b - 0.7, b - 0.64), Vector2(0, 0.86), Vector2(z - 0.04, z + 0.04), HARMAA.darkened(0.3))
	for y: float in [1.55, 2.0]:
		pala(e, Vector2(b - 0.3, b - 0.02), Vector2(y, y + 0.03), Vector2(-4.6, -1.6), HARMAA)
		for k in 11:
			var c := [Color(0.75, 0.15, 0.1), SINI, KELTA, Color(0.2, 0.45, 0.25), VALKO][(k + int(y * 10.0)) % 5] as Color
			e.lierio(0.07, 0.07, 0.2 + 0.03 * (k % 3), Vector3(b - 0.16, y + 0.13 + 0.015 * (k % 3), -4.4 + k * 0.26), c, Vector3.ZERO, 12)
	for k in 3:
		e.lierio(0.33, 0.33, 0.22, Vector3(b - 0.6, 0.11 + k * 0.23, 3.9), Color(0.09, 0.09, 0.1), Vector3.ZERO, 18)
		e.lierio(0.16, 0.16, 0.225, Vector3(b - 0.6, 0.11 + k * 0.23, 3.9), Color(0.7, 0.71, 0.73), Vector3.ZERO, 14)
	# Letkukela, letkun lenkit ja koneen jäljiltä sulava lumikasa.
	e.lierio(0.3, 0.3, 0.16, Vector3(b - 0.12, 1.5, 0.6), Color(0.75, 0.12, 0.1), Vector3(0, 0, 90), 20)
	for k in 5:
		e.lierio(0.24 - k * 0.012, 0.24 - k * 0.012, 0.024, Vector3(b - 0.22 - k * 0.012, 1.5, 0.6), Color(0.12, 0.3, 0.2), Vector3(0, 0, 90), 18)
	for q: Array in [[1.0, 0.9, 0.55], [0.7, 1.7, 0.4], [0.6, 0.3, 0.35], [0.5, 2.3, 0.25]]:
		e.pallo(q[0], Vector3(b - 1.6 + q[1] * 0.3, 0.0, 1.6 + q[1]), Color(0.9, 0.93, 0.96), Vector3(1.0, q[2], 0.9))
	e.valmis(p, "Talli")
	for z: float in [-2.2, 2.2]:
		var lp := S.loisteputki(1.5)
		lp.rotation = Vector3(PI / 2.0, 0, 0)
		lp.position = Vector3(X1 + 4.0, 5.29, z)
		p.add_child(lp)
	S.valo(p, Vector3(X1 + 4.0, 4.4, 0), Color(0.95, 0.98, 1.0), 1.1, 11.0)


# --- Katto ----------------------------------------------------------------------------------------------------------

## Poimulevykatto, W-ristikot, orret, ilmanvaihtoputket, valaisinkiskot ja kentän valaisimet (alapinta lamppu_y). Tulostaulun yllä
## (origossa) ei ole valaisinta. Katto valaistaan omalla valolla alhaalta kuin jään heijastuksena.
static func katto(p: Node3D, lamppu_y: float) -> void:
	var e := S.Era.new()
	pala(e, Vector2(X0, X1), Vector2(TOP, TOP + 0.3), Vector2(Z0, Z1))
	kerros(e.valmis(p, "Katto", pinta(1, Color(0.8, 0.81, 0.8), Color(0.6, 0.6, 0.6), 0.6)))
	e = S.Era.new()
	var za := Z0 + 1.0
	for k in RISTIKOITA:
		var x := RISTIKKO_X + k * RISTIKKO_V
		var yy := TOP - 0.14
		for y: float in [ALAPAARRE, yy]:
			pala(e, Vector2(x - 0.03, x + 0.03), Vector2(y - 0.1, y + 0.1), Vector2(Z0 + 0.2, Z1 - 0.2), TERAS)
			for s: float in [-0.095, 0.095]:
				pala(e, Vector2(x - 0.1, x + 0.1), Vector2(y + s - 0.008, y + s + 0.008), Vector2(Z0 + 0.2, Z1 - 0.2), TERAS)
		for s in 21:
			var z := za + s * 3.0
			sauva(e, Vector3(x, ALAPAARRE + 0.08, z), Vector3(x, yy - 0.08, z + 1.5), 0.08, 0.06, TERAS)
			sauva(e, Vector3(x, yy - 0.08, z + 1.5), Vector3(x, ALAPAARRE + 0.08, z + 3.0), 0.08, 0.06, TERAS)
			pala(e, Vector2(x - 0.02, x + 0.02), Vector2(yy - 0.3, yy), Vector2(z + 1.3, z + 1.7), TERAS.darkened(0.06))  # liitoslevy
	for s in 22:
		var z := za + s * 3.0
		pala(e, Vector2(X0 + 0.15, X1 - 0.15), Vector2(TOP - 0.05, TOP), Vector2(z - 0.05, z + 0.05), TERAS.darkened(0.08))
	# Ilmanvaihtoputket W-ristikon kolmioissa (kärki ylhäällä kohdassa za + 1,5 + 3n), saumarenkaat ja suuttimet alas.
	var pelti := Color(0.72, 0.74, 0.75)
	for z: float in [za + 1.5 + 6 * 3.0, za + 1.5 + 15 * 3.0]:
		var y := ALAPAARRE + 0.58
		putki(e, Vector3(-37.2, y, z), Vector3(53.2, y, z), 0.42, pelti, 20)
		for k in 30:
			putki(e, Vector3(-35.0 + k * 3.0, y, z), Vector3(-34.94 + k * 3.0, y, z), 0.445, pelti.lightened(0.12), 20)
		for k in RISTIKOITA - 1:
			var x := RISTIKKO_X + (k + 0.5) * RISTIKKO_V
			e.lierio(0.13, 0.2, 0.4, Vector3(x, y - 0.55, z), pelti.darkened(0.12), Vector3.ZERO, 12)
	# Valaisinkiskot ja valaisimet: liitäntärasia, kupu, varsi ja johto.
	for gz in 3:
		var z := -9.0 + gz * 9.0
		pala(e, Vector2(-30, 30), Vector2(ALAPAARRE + 0.12, ALAPAARRE + 0.18), Vector2(z - 0.035, z + 0.035), Color(0.9, 0.9, 0.88))
		for gx in 7:
			if gx == 3 and gz == 1:
				continue
			var q := Vector3(-24.0 + gx * 8.0, lamppu_y, z)
			e.lierio(0.2, 0.47, 0.34, q + Vector3(0, 0.2, 0), Color(0.62, 0.64, 0.66), Vector3.ZERO, 18)
			e.lierio(0.475, 0.475, 0.025, q + Vector3(0, 0.03, 0), Color(0.8, 0.81, 0.82), Vector3.ZERO, 18)
			e.lierio(0.13, 0.13, 0.2, q + Vector3(0, 0.46, 0), Color(0.35, 0.37, 0.4), Vector3.ZERO, 12)
			pala(e, Vector2(q.x - 0.02, q.x + 0.02), Vector2(q.y + 0.5, ALAPAARRE + 0.13), Vector2(z - 0.02, z + 0.02), Color(0.35, 0.37, 0.4))
	kerros(e.valmis(p, "Katto_teras"))
	e = S.Era.new()
	for gz in 3:
		for gx in 7:
			if gx != 3 or gz != 1:
				e.lierio(0.42, 0.42, 0.04, Vector3(-24.0 + gx * 8.0, lamppu_y + 0.02, -9.0 + gz * 9.0), Color.WHITE, Vector3.ZERO, 18)
	var hehku := B.unshaded(Color(1.0, 0.97, 0.88))
	e.valmis(p, "Lamput", hehku)
	var v := S.valo(p, Vector3(8, -45, -3), Color(0.93, 0.97, 1.0), 0.75, 150.0)
	v.omni_attenuation = 0.0
	v.light_cull_mask = KATTO_KERROS


# --- Laidat ---------------------------------------------------------------------------------------------------------

## Profiili (x = ulospäin kentältä, y = korkeus) vedettynä polkua pitkin umpinaiseksi verkoksi. ulos = normaali polun joka pisteessä.
## UV = matka polkua pitkin ja korkeus metreinä (jaahalli_pinta.gdshader laji 4).
static func nauha(p: Node3D, polku: PackedVector2Array, ulos: PackedVector2Array, profiili: PackedVector2Array, mat: Material, nimi := "Nauha") -> MeshInstance3D:
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var uv := PackedVector2Array()
	var np := profiili.size()
	var ala := 0.0
	for i in np:
		ala += profiili[i].cross(profiili[(i + 1) % np])
	var merkki := 1.0 if ala > 0.0 else -1.0
	var piste := func(k: int, q: Vector2) -> Vector3:
		return Vector3(polku[k].x + ulos[k].x * q.x, q.y, polku[k].y + ulos[k].y * q.x)
	var kolmio := func(a: Array, b: Array, c: Array) -> void:
		var nr: Vector3 = a[1] + b[1] + c[1]
		var jarj := [a, c, b] if ((b[0] - a[0]) as Vector3).cross(c[0] - a[0]).dot(nr) > 0.0 else [a, b, c]
		for t: Array in jarj:
			v.append(t[0])
			n.append(t[1])
			uv.append(t[2])
	for i in np:
		var a := profiili[i]
		var b := profiili[(i + 1) % np]
		var d := (b - a).normalized()
		var nr := Vector2(d.y, -d.x) * merkki
		var s := 0.0
		for k in polku.size() - 1:
			var s1 := s + polku[k].distance_to(polku[k + 1])
			var n0 := Vector3(ulos[k].x * nr.x, nr.y, ulos[k].y * nr.x)
			var n1 := Vector3(ulos[k + 1].x * nr.x, nr.y, ulos[k + 1].y * nr.x)
			var q0 := [piste.call(k, a), n0, Vector2(s, a.y)]
			var q1 := [piste.call(k, b), n0, Vector2(s, b.y)]
			var q2 := [piste.call(k + 1, b), n1, Vector2(s1, b.y)]
			var q3 := [piste.call(k + 1, a), n1, Vector2(s1, a.y)]
			kolmio.call(q0, q1, q2)
			kolmio.call(q0, q2, q3)
			s = s1
	var idx := Geometry2D.triangulate_polygon(profiili)
	for paa: Array in [[0, 1], [polku.size() - 1, polku.size() - 2]]:
		var t := (polku[paa[0]] - polku[paa[1]]).normalized()
		var nr := Vector3(t.x, 0, t.y)
		for k in range(0, idx.size(), 3):
			var q := []
			for i in 3:
				var pr := profiili[idx[k + i]]
				q.append([piste.call(paa[0], pr), nr, Vector2(pr.x, pr.y)])
			kolmio.call(q[0], q[1], q[2])
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = v
	arr[Mesh.ARRAY_NORMAL] = n
	arr[Mesh.ARRAY_TEX_UV] = uv
	var am := ArrayMesh.new()
	am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	var mi := MeshInstance3D.new()
	mi.name = nimi
	mi.mesh = am
	mi.material_override = mat
	p.add_child(mi)
	return mi


## Yksi pätkä laitaa: keltainen potkulista, valkoinen levy, pyöristetty sininen kaide sekä ulkopuolen putkirunko. h = laidan korkeus.
static func laita(p: Node3D, polku: PackedVector2Array, ulos: PackedVector2Array, h: float) -> void:
	nauha(p, polku, ulos, PackedVector2Array([Vector2(0.004, 0.2), Vector2(0.03, 0.2), Vector2(0.03, h), Vector2(0.004, h)]),
		pinta(4, Color(0.95, 0.955, 0.95), Color.WHITE, 0.35), "Laitalevy")
	nauha(p, polku, ulos, PackedVector2Array([Vector2(-0.008, 0.004), Vector2(0.04, 0.004), Vector2(0.04, 0.205), Vector2(0.002, 0.205), Vector2(-0.008, 0.19)]),
		K.emali(KELTA), "Potkulista")
	nauha(p, polku, ulos, PackedVector2Array([Vector2(-0.045, h + 0.005), Vector2(0.2, h + 0.005), Vector2(0.21, h + 0.02), Vector2(0.205, h + 0.05), Vector2(0.18, h + 0.06),
		Vector2(-0.025, h + 0.06), Vector2(-0.05, h + 0.045), Vector2(-0.055, h + 0.02)]), K.emali(SINI), "Kaide")
	var e := S.Era.new()
	var runko := Color(0.55, 0.57, 0.6)
	for k in polku.size():
		var q := polku[k]
		var u := ulos[k]
		_tolppa(e, q, u, h, runko)
		if k + 1 < polku.size() and q.distance_to(polku[k + 1]) > 1.5:
			_tolppa(e, (q + polku[k + 1]) / 2.0, u, h, runko)
		if k + 1 < polku.size():
			for y: float in [0.09, 0.55, h - 0.05]:
				var a := q + u * 0.13
				var b := polku[k + 1] + ulos[k + 1] * 0.13
				sauva(e, Vector3(a.x, y, a.y), Vector3(b.x, y, b.y), 0.05, 0.05, runko)
	e.valmis(p, "Laitarunko")


static func _tolppa(e: S.Era, q: Vector2, u: Vector2, h: float, c: Color) -> void:
	var kierto := rad_to_deg(atan2(u.x, u.y))
	var m := q + u * 0.065
	e.laatikko(Vector3(0.05, h, 0.06), Vector3(m.x, h / 2.0, m.y), c, Vector3(0, kierto, 0))
	m = q + u * 0.2
	e.laatikko(Vector3(0.12, 0.02, 0.16), Vector3(m.x, 0.012, m.y), c.darkened(0.2), Vector3(0, kierto, 0))


## Pleksit laidan päälle: läpikuultava nauha, kirkkaampi yläreuna ja alumiinitolpat. palat = [[pisteen indeksi, ...] peräkkäin].
static func pleksit(p: Node3D, polku: PackedVector2Array, ulos: PackedVector2Array, h: float) -> void:
	for osa: Array in [[h + 0.06, h + 1.835, 0.11], [h + 1.835, h + 1.85, 0.5]]:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for k in polku.size() - 1:
			var a := polku[k] + ulos[k] * 0.08
			var b := polku[k + 1] + ulos[k + 1] * 0.08
			var nr := Vector3(-ulos[k].x - ulos[k + 1].x, 0, -ulos[k].y - ulos[k + 1].y).normalized()
			var q := [Vector3(a.x, osa[0], a.y), Vector3(b.x, osa[0], b.y), Vector3(b.x, osa[1], b.y), Vector3(a.x, osa[1], a.y)]
			for i: int in [0, 1, 2, 0, 2, 3]:
				st.set_normal(nr)
				st.add_vertex(q[i])
		var m := StandardMaterial3D.new()
		m.albedo_color = Color(0.85, 0.92, 0.98, osa[2])
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
		m.roughness = 0.2
		m.metallic_specular = 0.3
		var mi := MeshInstance3D.new()
		mi.name = "Pleksi"
		mi.mesh = st.commit()
		mi.material_override = m
		mi.set_meta("draped", true)  # avoin nauha: läpimenotarkistus vaatii umpinaisen kappaleen
		p.add_child(mi)
	var e := S.Era.new()
	for k in polku.size():
		# Kaarteessa (1,1 m:n välit) tolppa joka toisessa pisteessä, suoralla joka pisteessä; päissä aina.
		var tihea := k > 0 and k + 1 < polku.size() and polku[k].distance_to(polku[k + 1]) < 1.5 and polku[k].distance_to(polku[k - 1]) < 1.5
		if tihea and k % 2 == 1:
			continue
		var c := polku[k] + ulos[k] * 0.08
		e.laatikko(Vector3(0.03, 1.8, 0.045), Vector3(c.x, h + 0.06 + 0.9, c.y), Color(0.74, 0.76, 0.78), Vector3(0, rad_to_deg(atan2(ulos[k].x, ulos[k].y)), 0))
	e.valmis(p, "Pleksitolpat")


## Aitioiden ovet laidassa (+Z-sivu): saumat, saranat ja salpa. xs = ovien keskikohdat, lev = leveys.
static func laitaovet(p: Node3D, xs: Array, hz: float, h: float, lev := 0.8) -> void:
	var e := S.Era.new()
	for x: float in xs:
		for s: float in [-1.0, 1.0]:
			var sx := x + s * lev / 2.0
			pala(e, Vector2(sx - 0.007, sx + 0.007), Vector2(0.21, h), Vector2(hz - 0.003, hz + 0.034), TUMMA)
			pala(e, Vector2(sx - 0.008, sx + 0.008), Vector2(h + 0.002, h + 0.063), Vector2(hz - 0.058, hz + 0.213), TUMMA)
		for y: float in [0.3, 0.85]:
			pala(e, Vector2(x - lev / 2.0 - 0.12, x - lev / 2.0 + 0.12), Vector2(y - 0.03, y + 0.03), Vector2(hz + 0.16, hz + 0.18), Color(0.75, 0.76, 0.78))
		pala(e, Vector2(x + lev / 2.0 - 0.16, x + lev / 2.0 + 0.1), Vector2(0.92, 0.97), Vector2(hz + 0.16, hz + 0.19), Color(0.75, 0.76, 0.78))
		putki(e, Vector3(x + lev / 2.0 - 0.1, 0.945, hz + 0.19), Vector3(x + lev / 2.0 - 0.1, 0.945, hz + 0.27), 0.012, TUMMA)
	e.valmis(p, "Laitaovet")


const MAINOKSET := [["RENGAS-RULLA", Color(0.93, 0.93, 0.9), Color(0.75, 0.1, 0.08)], ["LVI-LORINA", Color(0.08, 0.35, 0.55), Color(0.97, 0.97, 0.95)],
	["PAKARI PULLAVA", Color(0.95, 0.72, 0.3), Color(0.35, 0.15, 0.06)], ["SÄHKÖ-SULAKE", Color(0.95, 0.85, 0.15), Color(0.1, 0.1, 0.12)],
	["KAHVILA KUPPINEN", Color(0.32, 0.18, 0.1), Color(0.97, 0.92, 0.8)], ["AUTOKOULU KYTKIN", Color(0.93, 0.93, 0.9), Color(0.1, 0.25, 0.6)],
	["KUKKA-ORVOKKI", Color(0.42, 0.2, 0.5), Color(0.98, 0.96, 0.98)], ["KONE-KOLINA", Color(0.9, 0.42, 0.08), Color(0.98, 0.98, 0.96)],
	["PARTURI PYSTYTUKKA", Color(0.75, 0.1, 0.12), Color(0.98, 0.98, 0.96)], ["MATTOPESU TAHRATON", Color(0.1, 0.42, 0.3), Color(0.97, 0.97, 0.94)],
	["RAUTAKAUPPA NAULA", Color(0.12, 0.13, 0.16), Color(0.95, 0.75, 0.15)], ["SUKSIHUOLTO LUISTO", Color(0.93, 0.93, 0.9), Color(0.08, 0.4, 0.28)]]


## Keksittyjen yritysten mainokset vapaisiin väleihin. alku = pisteen ja suunnan funktio(x) -> Transform3D, valit = [[x0, x1], ...],
## monesko = ensimmäisen mainoksen järjestysnumero. Levyt jaetaan välille leveyksiensä mukaan. Palauttaa seuraavan numeron.
static func mainosrivi(p: Node3D, valit: Array, paikka: Callable, monesko := 0, rivi := 0.5, font := 64, rako := 0.45) -> int:
	for vali: Array in valit:
		var levyt: Array[Node3D] = []
		var summa := 0.0
		while true:
			var m: Array = MAINOKSET[monesko % MAINOKSET.size()]
			var k := kyltti(p, m[0], Vector3.ZERO, 0.0, m[1], m[2], rivi, font, m[2])
			var w: float = k.get_meta("width")
			if summa + w + rako * (levyt.size() + 2) > vali[1] - vali[0]:
				p.remove_child(k)
				k.free()
				break
			summa += w
			levyt.append(k)
			monesko += 1
		var tyhja: float = (vali[1] - vali[0] - summa) / (levyt.size() + 1)
		var x: float = vali[0] + tyhja
		for k in levyt:
			var w: float = k.get_meta("width")
			k.transform = paikka.call(x + w / 2.0)
			x += w + tyhja
	return monesko


# --- Portti ja maalit -----------------------------------------------------------------------------------------------

## Koneen kaista: auki käännetyt laitaportit, kaiteet ja teräsportaali (pylväät x, palkki y 3,5). z-raja = pelin portin puoliaukko.
static func portti(p: Node3D, hx: float, h: float) -> void:
	for s: float in [-1.0, 1.0]:
		var u := PackedVector2Array([Vector2(0, s), Vector2(0, s)])
		laita(p, PackedVector2Array([Vector2(hx + 0.3, s * 2.32), Vector2(hx + 2.3, s * 2.32)]), u, h)
		laita(p, PackedVector2Array([Vector2(hx + 3.1, s * 3.4), Vector2(hx + 5.8, s * 3.4), Vector2(hx + 8.5, s * 3.4)]), PackedVector2Array([u[0], u[0], u[0]]), h)
	var e := S.Era.new()
	var x := hx + 0.9
	for s: float in [-1.0, 1.0]:
		var z := s * 2.9
		for d: float in [-0.11, 0.11]:  # H-profiili: laipat ja uuma
			pala(e, Vector2(x + d - 0.012, x + d + 0.012), Vector2(0, 3.62), Vector2(z - 0.11, z + 0.11), SINI)
		pala(e, Vector2(x - 0.1, x + 0.1), Vector2(0, 3.62), Vector2(z - 0.012, z + 0.012), SINI.darkened(0.08))
		pala(e, Vector2(x - 0.2, x + 0.2), Vector2(0, 0.02), Vector2(z - 0.2, z + 0.2), HARMAA)
		for bx: float in [-0.15, 0.15]:
			for bz: float in [-0.15, 0.15]:
				e.lierio(0.018, 0.018, 0.02, Vector3(x + bx, 0.03, z + bz), HARMAA.lightened(0.3), Vector3.ZERO, 6)
		for k in 6:  # varoitusraidat pylvään alaosassa
			pala(e, Vector2(x - 0.127, x + 0.127), Vector2(0.3 + k * 0.14, 0.44 + k * 0.14), Vector2(z - 0.115, z + 0.115), KELTA if k % 2 == 0 else TUMMA)
		sauva(e, Vector3(x, 2.9, z), Vector3(x, 3.4, z - s * 0.5), 0.05, 0.05, SINI)
	for d: float in [-0.14, 0.14]:
		pala(e, Vector2(x - 0.12, x + 0.12), Vector2(3.5 + d - 0.012, 3.5 + d + 0.012), Vector2(-3.05, 3.05), SINI)
	pala(e, Vector2(x - 0.012, x + 0.012), Vector2(3.37, 3.63), Vector2(-3.05, 3.05), SINI.darkened(0.08))
	# Opastinvalo ja kello portaalissa kentän puolella.
	pala(e, Vector2(x - 0.16, x - 0.1), Vector2(3.28, 3.72), Vector2(1.55, 1.73), TUMMA)
	e.lierio(0.055, 0.055, 0.01, Vector3(x - 0.165, 3.6, 1.64), Color(0.35, 0.08, 0.07), Vector3(0, 0, 90), 14)
	e.valmis(p, "Portaali")
	var vihrea := S.Era.new()
	vihrea.lierio(0.055, 0.055, 0.01, Vector3(x - 0.165, 3.4, 1.64), Color.WHITE, Vector3(0, 0, 90), 14)
	vihrea.valmis(p, "Opastin", K.hehku(Color(0.2, 0.95, 0.4), 1.6))


## Jääkiekkomaali: punaiset putket, valkoinen kaareva takakehikko ja verkko (sali_verkko.gdshader). Aukko paikallisesti -Z:aan.
static func maali(p: Node3D, at: Vector3, kierto: float) -> Node3D:
	var g := Node3D.new()
	g.name = "Maali"
	g.position = at
	g.rotation.y = kierto
	p.add_child(g)
	var e := S.Era.new()
	var pun := Color(0.82, 0.1, 0.1)
	var val := Color(0.93, 0.93, 0.91)
	for x: float in [-0.915, 0.915]:
		putki(e, Vector3(x, 0.0, 0), Vector3(x, 1.25, 0), 0.03, pun, 12)
		e.pallo(0.031, Vector3(x, 1.25, 0), pun)
		putki(e, Vector3(x, 1.22, 0), Vector3(x * 0.98, 1.22, 0.5), 0.022, val, 8)
	putki(e, Vector3(-0.915, 1.25, 0), Vector3(0.915, 1.25, 0), 0.03, pun, 12)
	# Takakehikko: puoliympyrän kaari lattiassa ja ylhäällä.
	var alhaalla: Array[Vector3] = []
	var ylhaalla: Array[Vector3] = []
	for k in 13:
		var a := PI * k / 12.0
		alhaalla.append(Vector3(0.915 * cos(a), 0.025, 0.12 + 0.98 * pow(sin(a), 0.6)))
		ylhaalla.append(Vector3(0.9 * cos(a), 1.22, 0.5 + 0.08 * sin(a)))
	for k in 12:
		putki(e, alhaalla[k], alhaalla[k + 1], 0.022, val, 8)
		putki(e, ylhaalla[k], ylhaalla[k + 1], 0.02, val, 8)
	putki(e, Vector3(-0.915, 0.025, 0), alhaalla[12], 0.022, val, 8)
	putki(e, Vector3(0.915, 0.025, 0), alhaalla[0], 0.022, val, 8)
	putki(e, Vector3(0, 0.03, 0.62), alhaalla[6], 0.02, val, 8)
	putki(e, Vector3(0, 0.03, 0.62), Vector3(0, 1.2, 0.58), 0.02, val, 8)
	# Alakehikon valkoinen suojaverhoilu.
	for k in 12:
		var a := alhaalla[k]
		var b := alhaalla[k + 1]
		sauva(e, Vector3(a.x, 0.1, a.z), Vector3(b.x, 0.1, b.z), 0.16, 0.012, val)
	e.valmis(g, "Kehikko")
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var lisaa := func(q: Array, t: Array) -> void:
		for i: int in [0, 1, 2, 0, 2, 3]:
			st.set_uv(t[i])
			st.set_normal(Vector3.UP)
			st.add_vertex(q[i])
	var s := 0.0
	for k in 12:
		var l := alhaalla[k].distance_to(alhaalla[k + 1])
		lisaa.call([alhaalla[k], alhaalla[k + 1], ylhaalla[k + 1], ylhaalla[k]], [Vector2(s, 0), Vector2(s + l, 0), Vector2(s + l, 1.25), Vector2(s, 1.25)])
		lisaa.call([Vector3(ylhaalla[k].x, 1.23, 0.02), Vector3(ylhaalla[k + 1].x, 1.23, 0.02), ylhaalla[k + 1], ylhaalla[k]],
			[Vector2(ylhaalla[k].x, 0), Vector2(ylhaalla[k + 1].x, 0), Vector2(ylhaalla[k + 1].x, 0.5), Vector2(ylhaalla[k].x, 0.5)])
		s += l
	for sx: float in [-1.0, 1.0]:
		var i := 0 if sx > 0.0 else 12
		lisaa.call([Vector3(sx * 0.915, 0.03, 0.02), alhaalla[i], ylhaalla[i], Vector3(sx * 0.915, 1.23, 0.02)], [Vector2(0, 0), Vector2(0.12, 0), Vector2(0.5, 1.2), Vector2(0, 1.2)])
	var mi := MeshInstance3D.new()
	mi.name = "Verkko"
	mi.mesh = st.commit()
	var vm := ShaderMaterial.new()
	vm.shader = VERKKO
	mi.material_override = vm
	mi.set_meta("draped", true)
	g.add_child(mi)
	return g


# --- Tulostaulu -----------------------------------------------------------------------------------------------------

## Tulostaulun kehys (kuutio 3,6 x 2,2 x 3,6): alumiiniprofiilit särmissä, pohjan ritilä, nosto-orsi ja vaijerit kattoon, nimikyltin
## alapuolelle jäähyvalot. Numerokyltit tekee peli.
static func taulun_kehys(p: Node3D) -> void:
	var e := S.Era.new()
	var alu := Color(0.5, 0.52, 0.55)
	pala(e, Vector2(-1.8, 1.8), Vector2(-1.1, 1.1), Vector2(-1.8, 1.8), Color(0.09, 0.09, 0.11))
	for a: float in [-1.8, 1.8]:
		for b: float in [-1.8, 1.8]:
			pala(e, Vector2(a - 0.035, a + 0.035), Vector2(-1.135, 1.135), Vector2(b - 0.035, b + 0.035), alu)
		for y: float in [-1.1, 1.1]:
			pala(e, Vector2(-1.8, 1.8), Vector2(y - 0.035, y + 0.035), Vector2(a - 0.035, a + 0.035), alu)
			pala(e, Vector2(a - 0.035, a + 0.035), Vector2(y - 0.035, y + 0.035), Vector2(-1.8, 1.8), alu)
		pala(e, Vector2(-1.78, 1.78), Vector2(0.01, 0.04), Vector2(a - 0.012, a + 0.012), alu.darkened(0.3))
		pala(e, Vector2(a - 0.012, a + 0.012), Vector2(0.01, 0.04), Vector2(-1.78, 1.78), alu.darkened(0.3))
	for k in 11:
		pala(e, Vector2(-1.75, 1.75), Vector2(-1.125, -1.1), Vector2(-1.5 + k * 0.3 - 0.02, -1.5 + k * 0.3 + 0.02), alu.darkened(0.45))
	# Nostokehys ja vaijerit ristikon alapaarteelle (taulun keskipiste on 8,6 m:ssä, alapaarre 10,4 m:ssä).
	pala(e, Vector2(-1.2, 1.2), Vector2(1.14, 1.2), Vector2(-0.05, 0.05), alu)
	pala(e, Vector2(-0.05, 0.05), Vector2(1.14, 1.2), Vector2(-1.2, 1.2), alu)
	for q: Vector2 in [Vector2(-1.2, 0), Vector2(1.2, 0), Vector2(0, -1.2), Vector2(0, 1.2)]:
		putki(e, Vector3(q.x, 1.17, q.y), Vector3(q.x * 0.35, 3.3, q.y * 0.35), 0.014, alu.darkened(0.2))
	putki(e, Vector3(0, 1.17, 0), Vector3(0, 3.35, 0), 0.03, TUMMA)
	e.valmis(p, "Taulu")
	var h := S.Era.new()
	for k in 4:
		var kb := Basis(Vector3.UP, k * PI / 2.0)
		for i in 6:
			h.b.add(B.cyl(0.05, 0.05, 0.012, 14), Transform3D(kb * Basis(Vector3.RIGHT, PI / 2.0), kb * Vector3(-0.75 + i * 0.3, -0.9, 1.808)), Color.WHITE)
	h.valmis(p, "Jaahyvalot", K.hehku(Color(0.95, 0.22, 0.12), 0.8))
