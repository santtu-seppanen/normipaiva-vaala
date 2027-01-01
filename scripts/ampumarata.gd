## Ampumaradan maalialue ja ampumapaikat, yhteiset ammuntaminipelin lavastukselle (rk_ammunta_game.gd) ja varuskunnan
## radalle KASARMI 1:n takana (retki_varuskunta.gd _build_rata). Maalialue esikuvan mukaan (käyttäjän kuva 2026-12-15:
## suomalainen ampumarata): hiekkainen taustavalli, vaaleat puiset pystytolpat ja vaakapalkit, joissa ratanumerot
## vuorotellen mustalla ja valkoisella pohjalla, valkoiset paperitaulut vaaleissa puukehyksissä metallijalkojen päällä
## (holkit maassa), musta keskiö, renkaat ja vinot tähtäysviivat, ja kalkkiraita taulujen edessä.
## Avaruus: origo = taulurivin keskikohta maan tasolla, +Z = ampujiin päin, +X = oikealle ampujan katsoessa (rata 1 vasemmalla).
## Käyttö: const Ampumarata := preload("res://scripts/ampumarata.gd"); var papers := Ampumarata.maalialue(root).

const B := preload("res://scripts/build.gd")

const RATA_DX := 3.0  # ratojen väli
const RADAT := 8
## Taulu (pelin oma mitoitus esikuvan mukaan): paperi PAPER_W x PAPER_H, rengasväli RING, musta keskiö renkaat 7–10
## (säde BLACK_R), uloin rengas 1 säteellä 10 * RING, keskipiste TAULU_Y maasta.
const PAPER_W := 0.75
const PAPER_H := 0.8
const RING := 0.03
const BLACK_R := 0.12
const TAULU_Y := 1.15
const WOOD := Color(0.86, 0.74, 0.52)
const STEEL := Color(0.62, 0.64, 0.66)
const SAND := Color(0.74, 0.68, 0.56)

static var _taulu_t: ImageTexture


static func rata_x(r: int) -> float:
	return (r - (RADAT + 1) * 0.5) * RATA_DX


## Maalialue origon ympärille: valli taakse (-Z), palkit ja numerot, taulut. ground (valinnainen) = maan korkeus (x, z)
## origon avaruudessa (rinteessä valli ja tolpat seuraavat maata); oletus tasainen. Palauttaa paperit (rata 1..RADAT).
static func maalialue(root: Node3D, ground := Callable()) -> Array:
	var gy := func(x: float, z: float) -> float:
		return ground.call(x, z) if ground.is_valid() else 0.0
	_valli(root, gy)
	var top := 4.6
	var x_lo := rata_x(1) - RATA_DX * 0.5
	var x_hi := rata_x(RADAT) + RATA_DX * 0.5
	for r in RADAT + 1:
		var x := x_lo + r * RATA_DX
		var y0: float = gy.call(x, -1.2)
		B.mesh(root, B.boxm(Vector3(0.09, top + 0.3, 0.09)), Vector3(x, y0 + (top + 0.3) * 0.5, -1.2), WOOD.darkened(0.05))
	var ym: float = gy.call(0.0, -1.2)
	for y in [top - 0.15, top + 0.25]:
		B.mesh(root, B.boxm(Vector3(x_hi - x_lo + 0.2, 0.14, 0.05)), Vector3((x_lo + x_hi) * 0.5, ym + y, -1.12), WOOD)
	for r in range(1, RADAT + 1):
		var black := r % 2 == 0
		var n := B.sign_plate(root, str(r), Color(0.05, 0.05, 0.05) if black else Color(0.97, 0.97, 0.95),
			Color(0.97, 0.97, 0.95) if black else Color(0.05, 0.05, 0.05), 0.9, 150, Color(0.12, 0.12, 0.12), "", {"yksi": true})
		n.position = Vector3(rata_x(r), ym + top + 0.05, -1.06)
	var papers: Array = []
	for r in range(1, RADAT + 1):
		var f := Node3D.new()
		f.position = Vector3(rata_x(r), gy.call(rata_x(r), 0.0), 0)
		root.add_child(f)
		var fw := PAPER_W + 0.1
		var fh := PAPER_H + 0.1
		var cy := TAULU_Y
		for sx in [-1.0, 1.0]:
			B.mesh(f, B.boxm(Vector3(0.05, fh + 0.25, 0.04)), Vector3(sx * fw * 0.5, cy - 0.12, 0), WOOD)
			B.mesh(f, B.boxm(Vector3(0.06, 0.55, 0.06)), Vector3(sx * fw * 0.5, 0.27, 0.0), STEEL)  # metallijalka
			B.mesh(f, B.boxm(Vector3(0.12, 0.06, 0.12)), Vector3(sx * fw * 0.5, 0.03, 0.0), STEEL.darkened(0.3))  # holkki
		for y in [cy - fh * 0.5, cy + fh * 0.5]:
			B.mesh(f, B.boxm(Vector3(fw + 0.05, 0.05, 0.04)), Vector3(0, y, 0), WOOD)
		B.mesh(f, B.boxm(Vector3(fw + 0.05, 0.04, 0.04)), Vector3(0, cy - fh * 0.5 - 0.3, 0), WOOD)  # alapuu jalkojen välissä
		var paper := MeshInstance3D.new()
		var qm := QuadMesh.new()
		qm.size = Vector2(PAPER_W, PAPER_H)
		paper.mesh = qm
		var pm := StandardMaterial3D.new()
		pm.albedo_texture = taulu_tex()
		pm.roughness = 0.9
		paper.material_override = pm
		paper.position = Vector3(0, cy, 0.025)
		f.add_child(paper)
		papers.append(paper)
	# Kalkkiraita taulujen edessä ja hiekkakaista taulujen alla.
	var w := RADAT * RATA_DX + 6.0
	B.mesh(root, B.boxm(Vector3(w, 0.03, 12.0)), Vector3(0, gy.call(0.0, 4.0) + 0.012, 4.0), SAND.lightened(0.05))
	B.mesh(root, B.boxm(Vector3(w, 0.035, 0.7)), Vector3(0, gy.call(0.0, 0.9) + 0.03, 0.9), Color(0.93, 0.93, 0.9))
	return papers


## Taustavalli: hiekkainen penger taulujen takana (esikuvan sora), harja 7,5 m korkeudella, pinnassa vaaleampia läikkiä,
## päädyt viistot.
static func _valli(root: Node3D, gy: Callable) -> void:
	var w := RADAT * RATA_DX + 24.0
	var paa := 11.0  # päädyn luiskan pituus sivulle
	# Poikkileikkaus edestä taakse: etuluiska, laki ja takaluiska; päissä valli madaltuu maahan samassa kaltevuudessa.
	var profiili := PackedVector2Array([Vector2(-2.5, 0.0), Vector2(-4.4, 1.1), Vector2(-6.3, 2.4), Vector2(-8.3, 3.8), Vector2(-10.3, 5.2), Vector2(-12.2, 6.5), Vector2(-13.7, 7.3), Vector2(-15.5, 7.6),
		Vector2(-18.5, 7.6), Vector2(-20.3, 7.2), Vector2(-23.5, 4.9), Vector2(-27.0, 2.2), Vector2(-30.5, 0.0)])
	var kohina := FastNoiseLite.new()
	kohina.seed = 62
	kohina.frequency = 0.16
	kohina.fractal_octaves = 3
	var nx := roundi((w + 2.0 * paa) / 1.4)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in nx + 1:
		var x := -w * 0.5 - paa + (w + 2.0 * paa) * i / nx
		var yli := maxf(absf(x) - w * 0.5, 0.0) / paa  # 0 suoralla osalla, 1 päädyn kärjessä
		var kork := 1.0 - yli * yli * (3.0 - 2.0 * yli)
		for q in profiili:
			var z := lerpf(q.x, -13.0, yli * 0.55)  # pääty kapenee pyöreäksi
			var k := kohina.get_noise_2d(x, z)
			var y := q.y * kork
			st.set_color(_vallin_vari(x, y, q, yli, k, kohina.get_noise_2d(x * 5.0 + 40.0, z * 5.0)))
			st.add_vertex(Vector3(x, y + float(gy.call(x, z)) - 0.3 + k * 0.45 * minf(y, 1.0), z))
	var m := profiili.size()
	for i in nx:
		for j in m - 1:
			var q := i * m + j
			for r: int in [q, q + 1, q + m, q + m, q + 1, q + m + 1]:
				st.add_index(r)
	st.generate_normals()
	var mi := MeshInstance3D.new()
	mi.name = "Taustavalli"
	mi.mesh = st.commit()
	mi.material_override = B.shader_mat("res://shaders/taustavalli.gdshader")
	root.add_child(mi)


## Vallin väri: luotien pöllyttämä paljas hiekka etuluiskan keskellä, varvikkoa ja heinää laella, päissä ja takana.
static func _vallin_vari(x: float, y: float, q: Vector2, yli: float, k: float, hieno: float) -> Color:
	var hiekka := SAND.lerp(Color(0.66, 0.6, 0.48), clampf(0.5 + k * 0.7 + hieno * 0.5, 0.0, 1.0))
	var kasvi := Color(0.4, 0.48, 0.24).lerp(Color(0.58, 0.55, 0.34), clampf(0.5 + hieno * 1.2 + k * 0.4, 0.0, 1.0))
	var peite := smoothstep(5.6, 7.4, y + k * 2.2) if q.x > -14.0 else 1.0
	return hiekka.lerp(kasvi, clampf(maxf(peite, smoothstep(0.05, 0.4, yli + k * 0.25)), 0.0, 1.0))


## Taulun kuva (paperi): musta keskiö (renkaat 7–10, säde BLACK_R), renkaat valkoisella mustina ja mustalla valkoisina, vinot
## tähtäysviivat (esikuvan ristikko) keskiön ulkopuolella.
static func taulu_tex() -> ImageTexture:
	if _taulu_t != null:
		return _taulu_t
	var n := 512
	var img := Image.create(n, int(n * PAPER_H / PAPER_W), false, Image.FORMAT_RGB8)
	var ppm := n / PAPER_W
	var c := Vector2(img.get_width(), img.get_height()) * 0.5
	for y in img.get_height():
		for x in img.get_width():
			var d := Vector2(x, y) - c
			var r := d.length() / ppm
			var col := Color(0.96, 0.96, 0.94)
			if r <= BLACK_R:
				col = Color(0.06, 0.06, 0.06)
			var ring := r / RING
			var edge := absf(ring - roundf(ring)) * RING * ppm
			if edge < 0.9 and roundf(ring) >= 1.0 and roundf(ring) <= 10.0:
				col = Color(0.9, 0.9, 0.88) if r < BLACK_R - 0.002 else Color(0.08, 0.08, 0.08)
			if r > BLACK_R + 0.01 and r < 10.0 * RING:
				var a := absf(absf(d.x) - absf(d.y)) / sqrt(2.0)
				if a < 1.6:
					col = Color(0.12, 0.12, 0.12)
			img.set_pixel(x, y, col)
	_taulu_t = ImageTexture.create_from_image(img)
	return _taulu_t


## Maata seuraava ruudukko: piste(x, t) antaa kärjen, kun x kasvaa oikealle ja t eteenpäin (kolmiot ylöspäin).
static func maaverkko(st: SurfaceTool, piste: Callable, alue: Rect2, ruutu: float) -> void:
	var nx := ceili(alue.size.x / ruutu)
	var nt := ceili(alue.size.y / ruutu)
	for j in nt:
		for i in nx:
			var k: Array[Vector3] = []
			for q: Vector2i in [Vector2i(0, 0), Vector2i(0, 1), Vector2i(1, 1), Vector2i(1, 0)]:
				k.append(piste.call(alue.position.x + alue.size.x * (i + q.x) / nx, alue.position.y + alue.size.y * (j + q.y) / nt))
			for v: Vector3 in [k[0], k[1], k[2], k[0], k[2], k[3]]:
				st.set_normal(Vector3.UP)
				st.add_vertex(v)


## Ampumapaikka (matkan merkki ja hiekka): origo = linjan keskikohta, +Z taakse (ampujien jalat), -Z tauluille. Hiekkakaista,
## ratanumerot valkoisina laattoina ja matkakyltti tolpassa vasemmalla. ground kuten maalialueessa.
static func ampumapaikka(root: Node3D, metrit: int, ground := Callable()) -> void:
	var gy := func(x: float, z: float) -> float:
		return ground.call(x, z) if ground.is_valid() else 0.0
	var w := RADAT * RATA_DX + 6.0
	var nosto := 0.08 if ground.is_valid() else 0.0  # nurmikaistan (retki_varuskunta.gd _build_rata) päällä
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	maaverkko(st, func(x: float, z: float) -> Vector3: return Vector3(x, gy.call(x, -z) + nosto + 0.025, -z), Rect2(-w * 0.5, -4.5, w, 6.0), 1.5)
	var hiekka := MeshInstance3D.new()
	hiekka.mesh = st.commit()
	hiekka.material_override = B.shader_mat("res://shaders/ground.gdshader", {"color_a": SAND.darkened(0.05), "color_b": SAND.lightened(0.04), "scale": 0.35, "fine_scale": 2.6, "bump": 0.12})
	root.add_child(hiekka)
	for r in range(1, RADAT + 1):
		B.mesh(root, B.boxm(Vector3(0.05, 0.02, 2.6)), Vector3(rata_x(r) - RATA_DX * 0.5, gy.call(rata_x(r), 1.0) + nosto + 0.03, 1.0), Color(0.92, 0.92, 0.88))
		# Ampumapaikan numero maassa paikan takana (laatta lappeellaan): ei nouse lähempien ampumapaikkojen tulilinjalle.
		var num := B.sign_plate(root, str(r), Color(0.97, 0.97, 0.95), Color(0.1, 0.1, 0.1), 0.22, 54, Color(0.2, 0.2, 0.2), "", {"yksi": true})
		num.position = Vector3(rata_x(r), gy.call(rata_x(r), 3.4) + nosto + 0.065, 3.4)
		num.rotation = Vector3(-PI / 2.0, PI, 0)
	var px := -w * 0.5 - 0.8
	var post := B.sign_plate(root, "%d m" % metrit, Color(0.96, 0.96, 0.93), Color(0.1, 0.1, 0.1), 0.3, 60, Color(0.2, 0.2, 0.2), "", {"yksi": true})
	post.position = Vector3(px, gy.call(px, -0.6) + 1.0, -0.6)
	B.mesh(root, B.cyl(0.04, 0.04, 1.0, 8), Vector3(px, gy.call(px, -0.6) + 0.6, -0.66), Color(0.45, 0.35, 0.22))
