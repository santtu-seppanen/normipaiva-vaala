extends Control
## EU-tukihakemuksen paperit (eu_lomake_game.gd): "lomake" (A4 vaakana) ja "vihko" (A5-ruutuvihko auki, 7 x 7 mm). Piirretään
## SubViewportiin, jonka kuva on paperin pinnassa (bingopinta.gdshader). Painatus on omalla tasollaan, lyijykynän jälki (lyijykyna.gdshader)
## ja isännän kuulakärkikynä sen päällä. Käsiala on viivoja, joita kynän kärki seuraa: merkki() antaa ne kuvapisteinä.
## Paperin kehys: origo keskellä, +X oikealle, +Z lukijaan; mitat metreinä (PXM px/m).

const Kyltit := preload("res://scripts/kyltit.gd")
const GRAFIITTI := preload("res://shaders/lyijykyna.gdshader")

const PXM := 5657.0
const KOKO := Vector2(1680, 1188)
const MITAT := Vector2(1680.0 / 5657.0, 1188.0 / 5657.0)
const KASVIT := ["nurmi", "ohra", "kaura", "kesanto"]
const RIVEJA := 6
const RIVI_Y := 404.0
const RIVI_H := 80.0
const X := [60.0, 112.0, 500.0, 660.0, 820.0, 980.0, 1140.0, 1620.0]  # taulukon pystyviivat: nro, lohko, neljä kasvia, ala
const ALA_X := [1186.0, 1346.0, 1470.0]  # numeroruutujen vasemmat reunat: ykköset, kymmenykset, sadasosat
const ALA_W := 116.0
const RASTI := 56.0
const SUMMA_X := [1070.0, 1186.0, 1346.0, 1470.0]
const NIMI := Rect2(1010, 1010, 560, 96)  # allekirjoituksen paikka

const PAINO := Color(0.13, 0.15, 0.20)
const SININEN := Color(0.10, 0.20, 0.55)
const LYIJY := Color(0.20, 0.20, 0.23)
const RUUTU := Color(0.55, 0.70, 0.88)

## Käsialan numerot viivoina ruudussa 0..1 (y alas); pisteiden välit pyöristetään (kaari).
const NUMEROT := {
	0: [[Vector2(0.62, 0.05), Vector2(0.30, 0.14), Vector2(0.17, 0.48), Vector2(0.28, 0.88), Vector2(0.55, 0.96), Vector2(0.80, 0.74), Vector2(0.84, 0.36), Vector2(0.68, 0.08), Vector2(0.52, 0.06)]],
	1: [[Vector2(0.26, 0.34), Vector2(0.44, 0.20), Vector2(0.60, 0.04)], [Vector2(0.60, 0.04), Vector2(0.57, 0.50), Vector2(0.54, 0.97)]],
	2: [[Vector2(0.20, 0.27), Vector2(0.34, 0.08), Vector2(0.60, 0.05), Vector2(0.76, 0.24), Vector2(0.62, 0.54), Vector2(0.36, 0.78), Vector2(0.18, 0.95)], [Vector2(0.18, 0.95), Vector2(0.50, 0.92), Vector2(0.86, 0.94)]],
	3: [[Vector2(0.22, 0.14), Vector2(0.48, 0.04), Vector2(0.72, 0.18), Vector2(0.62, 0.38), Vector2(0.42, 0.46)], [Vector2(0.42, 0.46), Vector2(0.70, 0.52), Vector2(0.80, 0.74), Vector2(0.56, 0.95), Vector2(0.18, 0.86)]],
	4: [[Vector2(0.56, 0.04), Vector2(0.36, 0.34), Vector2(0.14, 0.64)], [Vector2(0.14, 0.64), Vector2(0.50, 0.62), Vector2(0.90, 0.62)], [Vector2(0.68, 0.36), Vector2(0.66, 0.68), Vector2(0.62, 0.98)]],
	5: [[Vector2(0.80, 0.06), Vector2(0.55, 0.06), Vector2(0.32, 0.07)], [Vector2(0.32, 0.07), Vector2(0.28, 0.26), Vector2(0.24, 0.45)], [Vector2(0.24, 0.45), Vector2(0.54, 0.38), Vector2(0.80, 0.58), Vector2(0.70, 0.86), Vector2(0.42, 0.96), Vector2(0.16, 0.88)]],
	6: [[Vector2(0.70, 0.04), Vector2(0.40, 0.24), Vector2(0.21, 0.60), Vector2(0.32, 0.92), Vector2(0.62, 0.94), Vector2(0.78, 0.72), Vector2(0.62, 0.52), Vector2(0.36, 0.58), Vector2(0.24, 0.76)]],
	7: [[Vector2(0.16, 0.10), Vector2(0.50, 0.08), Vector2(0.84, 0.07)], [Vector2(0.84, 0.07), Vector2(0.60, 0.46), Vector2(0.42, 0.97)], [Vector2(0.32, 0.52), Vector2(0.54, 0.50), Vector2(0.78, 0.49)]],
	8: [[Vector2(0.74, 0.18), Vector2(0.50, 0.04), Vector2(0.27, 0.20), Vector2(0.42, 0.44), Vector2(0.70, 0.62), Vector2(0.72, 0.86), Vector2(0.46, 0.97), Vector2(0.22, 0.82), Vector2(0.34, 0.58), Vector2(0.62, 0.40), Vector2(0.75, 0.18)]],
	9: [[Vector2(0.76, 0.26), Vector2(0.58, 0.06), Vector2(0.30, 0.14), Vector2(0.24, 0.38), Vector2(0.46, 0.52), Vector2(0.72, 0.38), Vector2(0.77, 0.22), Vector2(0.74, 0.60), Vector2(0.60, 0.97)]],
	"x": [[Vector2(0.10, 0.08), Vector2(0.50, 0.46), Vector2(0.92, 0.94)], [Vector2(0.90, 0.04), Vector2(0.52, 0.50), Vector2(0.06, 0.96)]],
	",": [[Vector2(0.55, 0.05), Vector2(0.52, 0.40), Vector2(0.30, 0.95)]],
	# Isännän nimi: iso alkukirjain ja epäselvä loppu
	"nimi": [[Vector2(0.050, 0.10), Vector2(0.045, 0.45), Vector2(0.035, 0.86)], [Vector2(0.150, 0.08), Vector2(0.090, 0.40), Vector2(0.050, 0.52), Vector2(0.105, 0.66), Vector2(0.170, 0.88), Vector2(0.205, 0.78), Vector2(0.235, 0.56),
		Vector2(0.215, 0.74), Vector2(0.245, 0.84), Vector2(0.285, 0.58), Vector2(0.290, 0.82), Vector2(0.330, 0.58), Vector2(0.335, 0.84), Vector2(0.385, 0.52), Vector2(0.370, 0.86), Vector2(0.430, 0.60), Vector2(0.420, 0.84),
		Vector2(0.480, 0.24), Vector2(0.465, 0.12), Vector2(0.445, 0.50), Vector2(0.470, 0.86), Vector2(0.530, 0.62), Vector2(0.535, 0.82), Vector2(0.590, 0.60), Vector2(0.600, 0.82), Vector2(0.680, 0.66), Vector2(0.780, 0.76), Vector2(0.960, 0.60)],
		[Vector2(0.300, 1.02), Vector2(0.580, 0.97), Vector2(0.900, 1.00)]],
}

var laji := "lomake"
var rivit: Array = []  # [{"nimi", "m2", "piiri", "pts"}]
var merkit: Array = []  # merkki(): {"viivat": [PackedVector2Array px], "pituus", "osuus" 0..1, "haive" 1..0, "vari", "lev", "siemen"}
var valittu := Rect2()  # korostettu ruutu
var haamu := -1  # ruutuun ehdolla oleva numero (haalea)
var vp: SubViewport
var _tahrat: Array = []  # kumitusjäljet: [Rect2, siemen]
var _purut: Array = []  # kumin purut: [Vector2, kulma, pituus]
var _valo: Control
var _lyijy: Control
var _muste: Control
var _f: Font
var _b: Font
var _k: Font


func _init() -> void:
	size = KOKO
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_f = Kyltit.fontti()
	_b = Kyltit.fontti("lihava")
	_k = Kyltit.fontti("kasin")
	var m := ShaderMaterial.new()
	m.shader = GRAFIITTI
	for n: String in ["_valo", "_lyijy", "_muste"]:
		var c := Control.new()
		c.name = n
		c.size = KOKO
		c.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(c)
		set(n, c)
	_lyijy.material = m
	_valo.draw.connect(_piirra_valo)
	_lyijy.draw.connect(_piirra_lyijy)
	_muste.draw.connect(func() -> void: _piirra_merkit(_muste, true))


## Uusi paperi omaan näkymäänsä p:n lapseksi.
static func luo(p: Node, mika: String, r: Array) -> Control:
	var v := SubViewport.new()
	v.name = mika.capitalize()
	v.size = Vector2i(KOKO)
	v.disable_3d = true
	v.msaa_2d = Viewport.MSAA_4X
	v.render_target_update_mode = SubViewport.UPDATE_ONCE
	var c: Control = load("res://scripts/eu_paperit.gd").new()
	c.laji = mika
	c.rivit = r
	c.vp = v
	v.add_child(c)
	p.add_child(v)
	return c


static func metreina(px: Vector2) -> Vector3:
	return Vector3((px.x - KOKO.x / 2.0) / PXM, 0.0, (px.y - KOKO.y / 2.0) / PXM)


static func pikseleina(p: Vector3) -> Vector2:
	return Vector2(p.x * PXM + KOKO.x / 2.0, p.z * PXM + KOKO.y / 2.0)


## Lomakkeen ruutu: c 0..3 = kasvin rasti, 4..6 = alan numerot; rivi RIVEJA = summa (c 3..6).
static func ruutu(r: int, c: int) -> Rect2:
	var y := RIVI_Y + r * RIVI_H
	if r >= RIVEJA:
		return Rect2(SUMMA_X[c - 3], y + 8, ALA_W, RIVI_H - 14)
	if c < 4:
		var k := Vector2((X[2 + c] + X[3 + c]) / 2.0, y + RIVI_H / 2.0)
		return Rect2(k - Vector2(RASTI, RASTI) / 2.0, Vector2(RASTI, RASTI))
	return Rect2(ALA_X[c - 4], y + 7, ALA_W, RIVI_H - 14)


## Lähin täytettävä ruutu lomakkeen kohdasta q (px).
static func lahin(q: Vector2, riveja: int) -> Vector2i:
	var r := clampi(int((q.y - RIVI_Y) / RIVI_H), 0, riveja - 1)
	var paras := Vector2i(r, 0)
	var d := INF
	for c in 7:
		var x := absf(ruutu(r, c).get_center().x - q.x)
		if x < d:
			d = x
			paras.y = c
	return paras


## Pehmeä käyrä pisteiden kautta (Catmull–Rom).
static func kaari(p: Array, sub := 7) -> PackedVector2Array:
	var out := PackedVector2Array()
	for i in p.size() - 1:
		var a: Vector2 = p[maxi(i - 1, 0)]
		var b: Vector2 = p[i]
		var c: Vector2 = p[i + 1]
		var d: Vector2 = p[mini(i + 2, p.size() - 1)]
		for k in sub:
			out.append(b.cubic_interpolate(c, a, d, float(k) / sub))
	out.append(p[-1])
	return out


## Käsin kirjoitettu merkki ruutuun r: numero, "x" (rasti), "," tai "nimi". vapina = humalaisen käden heilunta (px).
static func merkki(mika: Variant, r: Rect2, siemen: int, vapina := 0.0) -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.seed = siemen
	var h := r.size.y * (0.84 if mika is int else 0.92)
	var w := h * (0.66 if mika is int else 1.0)
	if mika is String and mika == "nimi":
		w = r.size.x
		h = r.size.y
	elif mika is String and mika == ",":
		w = 16.0
		h = 28.0
	var c := r.get_center() + Vector2(rng.randf_range(-3.0, 3.0), rng.randf_range(-2.0, 2.0))
	if mika is String and mika == ",":
		c.y = r.end.y - 8.0
	var vino := rng.randf_range(0.02, 0.10)
	var viivat: Array = []
	var pituus := 0.0
	var aalto := Vector2(rng.randf() * TAU, rng.randf() * TAU)
	for v: Array in NUMEROT[mika]:
		var pts: Array = v.map(func(p: Vector2) -> Vector2:
			var q := p + Vector2(rng.randf_range(-0.022, 0.022), rng.randf_range(-0.018, 0.018)) * (1.0 if not (mika is String and mika == "nimi") else 0.1)
			return c + Vector2((q.x - 0.5) * w - (q.y - 0.5) * h * vino, (q.y - 0.5) * h))
		var k := kaari(pts)
		for i in k.size():
			var s := i * 0.55
			k[i] += Vector2(sin(s * 1.7 + aalto.x), sin(s * 2.1 + aalto.y)) * (0.35 + vapina)
		for i in k.size() - 1:
			pituus += k[i].distance_to(k[i + 1])
		viivat.append(k)
	return {"viivat": viivat, "pituus": pituus, "osuus": 0.0, "haive": 1.0, "vari": LYIJY, "lev": 5.2, "siemen": siemen, "muste": false}


## Käsialaa on kirjoitettu: osuus 0..1 merkin pituudesta. Palauttaa kynän kohdan (px).
static func kohta(m: Dictionary, osuus: float) -> Vector2:
	var jaljella: float = float(m.pituus) * osuus
	for v: PackedVector2Array in m.viivat:
		for i in v.size() - 1:
			var d := v[i].distance_to(v[i + 1])
			if jaljella <= d:
				return v[i].lerp(v[i + 1], jaljella / maxf(d, 0.001))
			jaljella -= d
	return (m.viivat[-1] as PackedVector2Array)[-1]


func lisaa(m: Dictionary) -> void:
	merkit.append(m)
	paivita()


## Merkit pois kumilla: jäljelle jää haalea tahra ja purua.
func kumita_loppuun(pois: Array, r: Rect2, siemen: int) -> void:
	for m: Dictionary in pois:
		merkit.erase(m)
	_tahrat.append([r, siemen])
	var rng := RandomNumberGenerator.new()
	rng.seed = siemen
	for i in 7:
		_purut.append([r.get_center() + Vector2(rng.randf_range(-0.7, 0.8) * r.size.x, rng.randf_range(0.1, 0.8) * r.size.y), rng.randf() * TAU, rng.randf_range(5.0, 13.0)])
	if _purut.size() > 90:
		_purut = _purut.slice(-90)
	queue_redraw()
	paivita()


func korosta(r: Rect2, numero := -1) -> void:
	if r != valittu or numero != haamu:
		valittu = r
		haamu = numero
		paivita()


func paivita() -> void:
	for c: Control in [_valo, _lyijy, _muste]:
		c.queue_redraw()
	vp.render_target_update_mode = SubViewport.UPDATE_ONCE


# --- Piirto ---------------------------------------------------------------------------------------------------------------

func _teksti(p: Vector2, t: String, f: Font, koko: int, c: Color, lev := -1.0, tasaus := HORIZONTAL_ALIGNMENT_LEFT) -> void:
	draw_string(f, p, t, tasaus, lev, koko, c)


func _draw() -> void:
	if laji == "vihko":
		_piirra_vihko()
	else:
		_piirra_lomake()


func _piirra_valo() -> void:
	if valittu.size == Vector2.ZERO:
		return
	_valo.draw_rect(valittu.grow(5.0), Color(1.0, 0.86, 0.22, 0.34))
	_valo.draw_rect(valittu.grow(5.0), Color(0.90, 0.62, 0.08, 0.85), false, 3.0)
	if haamu >= 0:
		for v: PackedVector2Array in merkki(haamu, valittu, 5).viivat:
			_valo.draw_polyline(v, Color(0.35, 0.33, 0.30, 0.30), 4.0, true)


func _piirra_lyijy() -> void:
	if laji == "vihko":
		_vihkon_kasiala()
		return
	for t: Array in _tahrat:
		var r: Rect2 = t[0]
		var rng := RandomNumberGenerator.new()
		rng.seed = t[1]
		for i in 5:
			var y := lerpf(r.position.y + 6, r.end.y - 6, (i + 0.5) / 5.0)
			_lyijy.draw_line(Vector2(r.position.x - 4 + rng.randf() * 10, y + 5), Vector2(r.end.x + 6 - rng.randf() * 12, y - 6), Color(LYIJY, 0.10), 13.0)
	_piirra_merkit(_lyijy, false)


## Viivat kirjoitettuun kohtaan asti; paino vaihtelee viivan matkalla.
func _piirra_merkit(ci: Control, muste: bool) -> void:
	for m: Dictionary in merkit:
		if bool(m.muste) != muste:
			continue
		var jaljella: float = float(m.pituus) * float(m.osuus)
		for v: PackedVector2Array in m.viivat:
			var osa := PackedVector2Array([v[0]])
			for i in v.size() - 1:
				var d := v[i].distance_to(v[i + 1])
				if jaljella <= 0.0:
					break
				osa.append(v[i].lerp(v[i + 1], minf(1.0, jaljella / maxf(d, 0.001))))
				jaljella -= d
			if osa.size() < 2:
				break
			var varit := PackedColorArray()
			for i in osa.size():
				varit.append(Color(m.vari, float(m.haive) * (0.78 + 0.18 * sin(i * 0.31 + float(m.siemen))) if not muste else 0.92))
			ci.draw_polyline_colors(osa, varit, m.lev, muste)


func _piirra_lomake() -> void:
	draw_rect(Rect2(Vector2.ZERO, KOKO), Color(0.972, 0.968, 0.945))
	# Otsikko: EU-lippu, nimi ja viranomaisen osa
	draw_rect(Rect2(60, 56, 126, 84), Color(0.05, 0.20, 0.58))
	for i in 12:
		var a := TAU * i / 12.0
		_tahti(Vector2(123, 98) + Vector2(cos(a), sin(a)) * 28.0, 6.2)
	_teksti(Vector2(212, 96), "MAATALOUDEN TUKIHAKEMUS 1995", _b, 46, PAINO)
	_teksti(Vector2(212, 136), "Peltolohkot ja niiden käyttö", _f, 31, PAINO)
	_teksti(Vector2(1180, 80), "Lomake 101 B", _b, 28, PAINO, 440, HORIZONTAL_ALIGNMENT_RIGHT)
	_teksti(Vector2(1180, 108), "Viranomaisen merkinnät", _f, 20, PAINO)
	for q: Array in [[1180, 200, "Saapunut, pvm."], [1380, 240, "Vastaanottaja"]]:
		draw_rect(Rect2(q[0], 118, q[1], 74), Color(0.86, 0.87, 0.87))
		draw_rect(Rect2(q[0], 118, q[1], 74), PAINO, false, 2.0)
		_teksti(Vector2(q[0] + 8, 138), q[2], _f, 17, PAINO)
	# Tilan tiedot isännän kuulakärkikynällä
	for q: Array in [[60, 480, "Tilan nimi", "Kaisua"], [540, 640, "Osoite", "Kaisuantie 38, 91700 Vaala"], [1180, 440, "Tilatunnus", "785 014 382"]]:
		draw_rect(Rect2(q[0], 210, q[1], 82), PAINO, false, 2.0)
		_teksti(Vector2(q[0] + 8, 231), q[2], _f, 18, PAINO)
		_teksti(Vector2(q[0] + 18, 279), q[3], _k, 42, SININEN)
	# Taulukko
	var y1 := RIVI_Y + RIVEJA * RIVI_H
	draw_rect(Rect2(X[0], 306, X[7] - X[0], RIVI_Y - 306), Color(0.83, 0.88, 0.93))
	_teksti(Vector2(X[1] + 12, 382), "Lohkon nimi", _b, 28, PAINO)
	_teksti(Vector2(X[2], 338), "Kasvi (rasti yhteen ruutuun)", _f, 23, PAINO, X[6] - X[2], HORIZONTAL_ALIGNMENT_CENTER)
	for i in 4:
		_teksti(Vector2(X[2 + i], 386), (KASVIT[i] as String).to_upper(), _b, 27, PAINO, X[3 + i] - X[2 + i], HORIZONTAL_ALIGNMENT_CENTER)
	_teksti(Vector2(X[6], 338), "Pinta-ala hehtaareina", _f, 23, PAINO, X[7] - X[6], HORIZONTAL_ALIGNMENT_CENTER)
	_teksti(Vector2(ALA_X[0], 386), "ha", _b, 27, PAINO, ALA_W, HORIZONTAL_ALIGNMENT_CENTER)
	_teksti(Vector2(ALA_X[1], 386), "sadasosat", _f, 24, PAINO, ALA_X[2] + ALA_W - ALA_X[1], HORIZONTAL_ALIGNMENT_CENTER)
	draw_line(Vector2(X[2], 350), Vector2(X[6], 350), PAINO, 2.0)
	for r in RIVEJA:
		var y := RIVI_Y + r * RIVI_H
		if r % 2 == 1:
			draw_rect(Rect2(X[0], y, X[7] - X[0], RIVI_H), Color(0.92, 0.94, 0.95))
		_teksti(Vector2(X[0], y + 52), "%d" % (r + 1), _f, 28, PAINO, X[1] - X[0], HORIZONTAL_ALIGNMENT_CENTER)
		for c in 7:
			var q := ruutu(r, c)
			draw_rect(q, Color(1, 1, 0.995))
			draw_rect(q, Color(PAINO, 0.85), false, 2.5)
		draw_circle(Vector2(ALA_X[0] + ALA_W + 22, y + RIVI_H - 20), 5.0, PAINO)
		draw_line(Vector2(ALA_X[0] + ALA_W + 23, y + RIVI_H - 18), Vector2(ALA_X[0] + ALA_W + 16, y + RIVI_H - 6), PAINO, 4.0)
		if r < rivit.size():
			_teksti(Vector2(X[1] + 14, y + 56), str(rivit[r].nimi), _k, 46, SININEN)
	for r in RIVEJA + 1:
		draw_line(Vector2(X[0], RIVI_Y + r * RIVI_H), Vector2(X[7], RIVI_Y + r * RIVI_H), PAINO, 3.0 if r % RIVEJA == 0 else 1.6)
	for i in X.size():
		draw_line(Vector2(X[i], 306), Vector2(X[i], y1), PAINO, 3.0 if i in [0, 7] else 1.8)
	draw_line(Vector2(X[0], 306), Vector2(X[7], 306), PAINO, 3.0)
	_teksti(Vector2(700, y1 + 52), "Yhteensä, ha", _b, 30, PAINO, 340, HORIZONTAL_ALIGNMENT_RIGHT)
	draw_rect(Rect2(1062, y1 + 2, X[7] - 1062, RIVI_H - 2), Color(1, 1, 0.995))
	draw_rect(Rect2(1062, y1 + 2, X[7] - 1062, RIVI_H - 2), PAINO, false, 3.0)
	draw_circle(Vector2(SUMMA_X[1] + ALA_W + 22, y1 + RIVI_H - 20), 5.0, PAINO)
	draw_line(Vector2(SUMMA_X[1] + ALA_W + 23, y1 + RIVI_H - 18), Vector2(SUMMA_X[1] + ALA_W + 16, y1 + RIVI_H - 6), PAINO, 4.0)
	_teksti(Vector2(60, y1 + 34), "Ala ilmoitetaan kahdella desimaalilla.", _f, 22, PAINO)
	_teksti(Vector2(60, y1 + 62), "1 hehtaari = 10 000 neliömetriä.", _f, 22, PAINO)
	# Allekirjoitus
	draw_rect(Rect2(60, 984, 1560, 144), PAINO, false, 2.5)
	draw_line(Vector2(560, 984), Vector2(560, 1128), PAINO, 2.0)
	draw_line(Vector2(960, 984), Vector2(960, 1128), PAINO, 2.0)
	_teksti(Vector2(72, 1016), "Vakuutan tiedot oikeiksi.", _b, 25, PAINO)
	_teksti(Vector2(72, 1052), "Väärin ilmoitettu lohko voi viedä tuen.", _f, 22, PAINO)
	_teksti(Vector2(72, 1082), "Liitteet: peruslohkokartta", _f, 22, PAINO)
	_teksti(Vector2(572, 1008), "Paikka ja aika", _f, 19, PAINO)
	_teksti(Vector2(586, 1086), "Vaalassa 1995", _k, 44, SININEN)
	_teksti(Vector2(972, 1008), "Viljelijän allekirjoitus", _f, 19, PAINO)
	draw_line(Vector2(990, 1112), Vector2(1600, 1112), Color(PAINO, 0.6), 1.5)
	_teksti(Vector2(60, 1160), "Jätetään kunnan maaseutuelinkeinoviranomaiselle.", _f, 20, PAINO)
	_teksti(Vector2(1180, 1160), "Sivu 1 (4)", _f, 20, PAINO, 440, HORIZONTAL_ALIGNMENT_RIGHT)
	for p: Array in _purut:
		var d := Vector2.from_angle(p[1]) * float(p[2]) / 2.0
		draw_line((p[0] as Vector2) - d + Vector2(1.5, 2.5), (p[0] as Vector2) + d + Vector2(1.5, 2.5), Color(0, 0, 0, 0.14), 4.5)
		draw_line((p[0] as Vector2) - d, (p[0] as Vector2) + d, Color(0.42, 0.30, 0.31), 4.0)


func _tahti(c: Vector2, r: float) -> void:
	var p := PackedVector2Array()
	for i in 10:
		p.append(c + Vector2.from_angle(-PI / 2.0 + i * PI / 5.0) * (r if i % 2 == 0 else r * 0.42))
	draw_colored_polygon(p, Color(1.0, 0.84, 0.10))


static func neliot(m2: float) -> String:
	var n := roundi(m2)
	return "%d %03d m²" % [n / 1000, n % 1000] if n >= 1000 else "%d m²" % n


# --- Ruutuvihko: vasen aukeama arjen muistiinpanoja, oikea mittaukset -----------------------------------------------------------

func _piirra_vihko() -> void:
	draw_rect(Rect2(Vector2.ZERO, KOKO), Color(0.985, 0.98, 0.955))
	var a := 0.007 * PXM
	for s in 2:
		var x0 := s * KOKO.x / 2.0
		for i in range(1, 22):
			draw_line(Vector2(x0 + i * a, 0), Vector2(x0 + i * a, KOKO.y), Color(RUUTU, 0.55), 1.8)
	for i in range(1, 31):
		draw_line(Vector2(0, i * a), Vector2(KOKO.x, i * a), Color(RUUTU, 0.55), 1.8)
	# Taitteen varjo ja kahvikupin rengas
	for i in 26:
		var u := i / 26.0
		for s: float in [-1.0, 1.0]:
			draw_line(Vector2(KOKO.x / 2.0 + s * i * 2.2, 0), Vector2(KOKO.x / 2.0 + s * i * 2.2, KOKO.y), Color(0.30, 0.26, 0.20, 0.20 * (1.0 - u) * (1.0 - u)), 2.4)
	draw_arc(Vector2(230, 900), 150.0, 0.4, 5.6, 60, Color(0.50, 0.33, 0.16, 0.16), 9.0, true)
	draw_arc(Vector2(230, 900), 143.0, 1.2, 4.4, 60, Color(0.50, 0.33, 0.16, 0.13), 5.0, true)


func _vihkon_kasiala() -> void:
	var ci := _lyijy
	var c := Color(LYIJY, 0.95)
	var haalea := Color(LYIJY, 0.72)
	# Vasen sivu: kauppalista ja piirros
	var y := 96.0
	for t: String in ["maito 2 l", "ruisleipä", "lenkkimakkara", "kahvi", "hyttysmyrkky!"]:
		ci.draw_string(_k, Vector2(96, y), t, HORIZONTAL_ALIGNMENT_LEFT, -1, 54, haalea)
		y += 79.2
	for i in 3:
		var yy := 80.0 + i * 79.2
		ci.draw_polyline(kaari([Vector2(84, yy + 4), Vector2(210, yy - 5), Vector2(400, yy + 6)]), haalea, 5.0)
	ci.draw_string(_k, Vector2(96, 610), "1 paalu = 1 kulma", HORIZONTAL_ALIGNMENT_LEFT, -1, 46, haalea)
	ci.draw_string(_k, Vector2(96, 690), "kierrä koko pelto!", HORIZONTAL_ALIGNMENT_LEFT, -1, 46, haalea)
	# Oikea sivu: mittaukset
	var x0 := KOKO.x / 2.0 + 62.0
	ci.draw_string(_k, Vector2(x0, 78), "Mittaukset", HORIZONTAL_ALIGNMENT_LEFT, -1, 60, c)
	ci.draw_polyline(kaari([Vector2(x0 - 6, 98), Vector2(x0 + 150, 92), Vector2(x0 + 300, 100)]), c, 5.0)
	var rh := minf(238.0, (KOKO.y - 150.0) / maxf(1.0, rivit.size()))
	for i in rivit.size():
		var r: Dictionary = rivit[i]
		var o := Vector2(x0, 118.0 + i * rh)
		ci.draw_string(_k, o + Vector2(0, 0.26 * rh), str(r.nimi), HORIZONTAL_ALIGNMENT_LEFT, -1, int(minf(52.0, 0.27 * rh)), c)
		ci.draw_string(_k, o + Vector2(0, 0.62 * rh), neliot(r.m2), HORIZONTAL_ALIGNMENT_LEFT, -1, int(minf(74.0, 0.40 * rh)), c)
		ci.draw_string(_k, o + Vector2(0, 0.85 * rh), "piiri %d m, %d paalua" % [roundi(r.piiri), (r.pts as Array).size()], HORIZONTAL_ALIGNMENT_LEFT, -1, int(minf(36.0, 0.20 * rh)), haalea)
		_piirros(Rect2(o + Vector2(440, 0.10 * rh), Vector2(270, 0.74 * rh)), r.pts)


## Paalujen piirros: monikulmio ruutuun sovitettuna, pohjoinen ylös, paalut pisteinä.
func _piirros(r: Rect2, pts: Array) -> void:
	if pts.size() < 3:
		return
	var bb := Rect2(pts[0], Vector2.ZERO)
	for p: Vector2 in pts:
		bb = bb.expand(p)
	var s := minf(r.size.x / maxf(1.0, bb.size.x), r.size.y / maxf(1.0, bb.size.y))
	var off := r.position + (r.size - bb.size * s) * 0.5
	var rng := RandomNumberGenerator.new()
	rng.seed = pts.size()
	var ulos: Array = []
	for p: Vector2 in pts:
		ulos.append(off + (p - bb.position) * s)
	for i in ulos.size():
		var a: Vector2 = ulos[i]
		var b: Vector2 = ulos[(i + 1) % ulos.size()]
		var k := a.lerp(b, 0.5) + Vector2(rng.randf_range(-2.5, 2.5), rng.randf_range(-2.5, 2.5))
		_lyijy.draw_polyline(kaari([a, k, b]), Color(LYIJY, 0.85), 4.0)
		_lyijy.draw_circle(a, 7.0, Color(LYIJY, 0.95))
