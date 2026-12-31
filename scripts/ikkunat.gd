extends RefCounted
## Talojen ikkunat yhtenä verkkona (shaders/talo.gdshader): vuorilaudat, puite, välipuut, vesipelti ja syvennetty lasi, jonka takana on
## verhot. Verkossa on 38-60 kolmiota (ennen karmi-, lasi- ja puitelaatikot yhteensä 60 ja kolme piirtokutsua). Sama verkko käy
## MultiMeshiin (Vaala, Kajaani, varuskunta: yksikköikkuna 1,1 x 1,3 m) ja yhdistettyihin taloihin (B.Batch.add_verkko).
## Kehys: Z ulos seinästä, x oikealle ulkoa katsottuna, origo ikkunan keskellä. Seinän pinta on tasossa z = seina (MultiMeshissä -0,04).

const B := preload("res://scripts/build.gd")
const PELTI := Color(0.56, 0.57, 0.59)

static var _verkot := {}


## Ikkuna, jonka ulkomitat vuorilautoineen ovat lev x kork. cols x rows ruutua; ylaruutu > 0 = vaakapuu tällä korkeudella keskeltä (m)
## tasajaon sijaan. arpa: verhojen vaihtelu, kun ikkunaa ei piirretä MultiMeshillä. kaukana = vain karmi ja lasi (10 kolmiota).
static func verkko(lev: float, kork: float, puite: Color, cols := 2, rows := 1, ylaruutu := 0.0, seina := -0.04, arpa := 0.0, kaukana := false, lista := 0.085, julkinen := false) -> ArrayMesh:
	var avain := "%.2f %.2f %s %d %d %.2f %.3f %.2f %s %.3f %s" % [lev, kork, puite.to_html(), cols, rows, ylaruutu, seina, arpa, kaukana, lista, julkinen]
	if B.Lukko.on(_verkot, avain):
		return B.Lukko.hae(_verkot, avain)
	var t := Taulu.new()
	piirra(t, lev, kork, puite, cols, rows, ylaruutu, seina, arpa, kaukana, lista, julkinen)
	var m := t.valmis()
	m.set_meta("ikkuna", true)  # B.merge_static yhdistää erillisen ikkunan samaan erään muiden osien kanssa
	B.Lukko.aseta(_verkot, avain, m)
	return m


## Ikkunan nelikulmiot tauluun (varuskunta lisää samaan verkkoon omat välipuunsa). Lasin taso on seina + 0,03.
static func piirra(t: Taulu, lev: float, kork: float, puite: Color, cols: int, rows: int, ylaruutu: float, seina: float, arpa: float, kaukana: bool,
		lista: float, julkinen: bool) -> void:
	var x := lev / 2.0
	var y := kork / 2.0
	var xi := x - lista
	var yi := y - lista
	var etu := seina + 0.085  # vuorilaudan etupinta
	var lasi := seina + 0.03
	var puu := Color(puite, 1.0)
	if kaukana:
		etu = lasi + 0.01
	# Vuorilaudat: etupinta ja sisäreuna, johon syvennys jättää varjon.
	for s: float in [-1.0, 1.0]:
		t.nelio(Vector3(s * (x + xi) / 2.0, 0, etu), Vector3((x - xi) / 2.0, 0, 0), Vector3(0, y, 0), puu)
		t.nelio(Vector3(0, s * (y + yi) / 2.0, etu), Vector3(xi, 0, 0), Vector3(0, (y - yi) / 2.0, 0), puu)
		if not kaukana:
			var z := (etu + lasi) / 2.0
			var dz := (etu - lasi) / 2.0
			t.nelio(Vector3(s * xi, 0, z), Vector3(0, 0, s * dz), Vector3(0, yi, 0), puu.darkened(0.06))
			t.nelio(Vector3(0, s * yi, z), Vector3(xi, 0, 0), Vector3(0, 0, s * dz), puu.darkened(0.06))
			t.nelio(Vector3(s * x, 0, (etu + seina) / 2.0), Vector3(0, 0, -s * (etu - seina) / 2.0), Vector3(0, y, 0), puu)
			# Puitteen reuna lasin ympärillä.
			t.nelio(Vector3(s * (xi - 0.022), 0, lasi + 0.012), Vector3(0.022, 0, 0), Vector3(0, yi, 0), puu)
			t.nelio(Vector3(0, s * (yi - 0.022), lasi + 0.012), Vector3(xi - 0.044, 0, 0), Vector3(0, 0.022, 0), puu)
	if not kaukana:
		t.nelio(Vector3(0, y, (etu + seina) / 2.0), Vector3(x, 0, 0), Vector3(0, 0, -(etu - seina) / 2.0), puu)
		for i in range(1, cols):
			t.nelio(Vector3(-xi + 2.0 * xi * i / cols, 0, lasi + 0.014), Vector3(0.028, 0, 0), Vector3(0, yi - 0.044, 0), puu)
		for j in range(1, rows) if ylaruutu == 0.0 else [0]:
			t.nelio(Vector3(0, ylaruutu if ylaruutu > 0.0 else -yi + 2.0 * yi * j / rows, lasi + 0.016), Vector3(xi - 0.044, 0, 0), Vector3(0, 0.024, 0), puu)
		# Vesipelti: kalteva pinta ja taitettu etureuna.
		var ulos := etu + 0.045
		t.nelio(Vector3(0, -y + 0.004, (ulos + etu - 0.02) / 2.0), Vector3(x + 0.03, 0, 0), Vector3(0, 0.012, -(ulos - etu + 0.02) / 2.0), PELTI)
		t.nelio(Vector3(0, -y - 0.02, ulos), Vector3(x + 0.03, 0, 0), Vector3(0, 0.013, 0), PELTI.darkened(0.12))
	t.nelio(Vector3(0, 0, lasi), Vector3(xi, 0, 0), Vector3(0, yi, 0), B.verteksivari(julkilasi(lev, arpa) if julkinen else Color(arpa, 0.0, 0.0, B.PINTA_LASI)))

## Perusikkuna MultiMeshiin (1,1 x 1,3 m, vaakapuu yläosassa): Vaalan ja Kajaanin talot.
static func perus(puite: Color, kaukana := false) -> ArrayMesh:
	return verkko(1.1, 1.3, puite, 2, 1, 0.22, -0.04, 0.0, kaukana)


## Ikkuna seinään omana solmunaan: kohta = lasin keskikohta seinän pinnassa, ulos = seinän normaali, lev x kork = lasin koko.
## Verhot arvotaan paikan mukaan; julkinen = verhoton valaistu tila (kunnantalo, koulu, liike).
static func laita(isa: Node3D, kohta: Vector3, ulos: Vector3, lev: float, kork: float, puite: Color, cols := 2, rows := 1, ylaruutu := 0.0,
		julkinen := false) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var arpa := snappedf(fposmod(kohta.dot(Vector3(0.317, 0.713, 0.229)), 1.0), 0.125)
	mi.mesh = verkko(lev + 0.17, kork + 0.17, puite, cols, rows, ylaruutu, 0.0, arpa, false, 0.085, julkinen)
	mi.material_override = B.talo_mat()
	mi.transform = Transform3D(Basis(Vector3.UP, atan2(ulos.x, ulos.z)), kohta)
	isa.add_child(mi)
	return mi


## Verhoton lasi (väri B.mesh-laatikolle): lasiseinät, ovien lasit ja kirkon ikkunat. Alle 1,5 m:n lasissa ei näy kattovaloja.
static func julkilasi(leveys: float, arpa := 0.3) -> Color:
	return Color(arpa, clampf(leveys / 20.0, 0.02, 1.0), 0.0, B.PINTA_LASI)


## Nelikulmiot valmiiksi taulukoiksi: keskikohta, puolikas oikealle, puolikas ylös; normaali on oikea x ylös.
class Taulu:
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var c := PackedColorArray()
	var uv := PackedVector2Array()
	var ix := PackedInt32Array()

	func nelio(k: Vector3, o: Vector3, y: Vector3, vari: Color) -> void:
		var b := v.size()
		v.append_array(PackedVector3Array([k - o + y, k + o + y, k + o - y, k - o - y]))
		var nn := o.cross(y).normalized()
		for i in 4:
			n.append(nn)
			c.append(vari)
		# Lasin kuvio luetaan laatikon etutahkon kolmanneksesta (BoxMesh): sama varjostin käy laatikoille ja tälle.
		uv.append_array(PackedVector2Array([Vector2(0.001, 0.001), Vector2(0.332, 0.001), Vector2(0.332, 0.499), Vector2(0.001, 0.499)]))
		ix.append_array(PackedInt32Array([b, b + 1, b + 2, b, b + 2, b + 3]))

	func valmis() -> ArrayMesh:
		var a := []
		a.resize(Mesh.ARRAY_MAX)
		a[Mesh.ARRAY_VERTEX] = v
		a[Mesh.ARRAY_NORMAL] = n
		a[Mesh.ARRAY_COLOR] = c
		a[Mesh.ARRAY_TEX_UV] = uv
		a[Mesh.ARRAY_INDEX] = ix
		return B.Verkot.verkko(a)  # taulukot jäävät talteen: B.Batch ei lue verkkoa takaisin näytönohjaimelta
