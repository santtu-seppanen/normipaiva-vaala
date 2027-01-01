extends Node3D
## Oikea metsä laserkeilauksesta (MML 2011) ja VMI:stä (Luke 2023): mökin ja Vaalan mopomatkan puut
## (tools/kartta/tarkka.py -> assets/*/puut.bin, muoto ONP3). Puut ovat solmun paikallisessa kehyksessä.
##
## Piirto kuten Oulujärven norpissa: MultiMeshien instanssit ovat identiteettejä ja varjostin lukee puun paikan,
## pituuden, latvuksen ja lajin datatekstuurista (forest_tree.gdshaderinc), joten GDScript ei käy puita läpi.
## Tarkkuustaso valitaan puukohtaisesti etäisyydestä katsojaan (globaali lod_eye): lähellä korttilatvukset
## (foliage.gd), keskellä ja kaukana lähipuusta otettu kuva kortilla (forest_kortti.gdshader, tools/kaukopuut.gd). Lähi- ja keskitason lohkot (64 m) tehdään kameran
## ympärille sitä mukaa kuin se liikkuu, kaukotaso (256 m) kerralla. Rungot törmäävät kameran lähilohkoissa.
## Suorituskyky: jokaisen lohkon kaikki puut kulkevat varjostimen läpi (väärän tason puut litistetään), joten
## tasojen lohkot karsitaan näkyvyysetäisyydellä, kaukotaso loppuu usvan taakse (näkyvyysasetus) ja keskitaso
## heittää varjon vain auringon varjoetäisyyden sisällä (SHADOW_END).

const Foliage := preload("res://scripts/foliage.gd")
const B := preload("res://scripts/build.gd")
const MeshBundle := preload("res://scripts/mesh_bundle.gd")

enum { PINE, SPRUCE, BIRCH, ASPEN, BUSH }
const SPECIES := 5
const NEAR_END := 66.0  # kortti on kuva samasta puusta, joten vaihto ei erotu; lyhyempi matka maksaa lähipuiden oksat
const MID_END := 260.0
const MID_RADIUS := 320.0
const BUSH_END := 140.0  # pensaat (alle 3 m) eivät erotu kauempaa: ei keski- eikä kaukotasoa
const SHADOW_END := 45.0  # keskitason (yli NEAR_END) puiden varjot vain lähimmistä lohkoista: kauempana ne eivät erotu, ja ne maksoivat mökillä 2,5 M kolmiota
const COLLIDE_RADIUS := 1
const MIN_COLLIDE_H := 2.5
## Kaukopuiden kuvat: lajin viitepuun pituus ja latvuksen säde (m), kuvan korkeus pituuteen nähden, kuvia (laji x 2 muunnelmaa).
const MITAT := [Vector2(10.5, 2.0), Vector2(8.6, 2.2), Vector2(8.2, 1.9), Vector2(8.2, 1.9), Vector2(8.2, 1.9)]
const KORTTI_K := 1.06
const KORTTI_SUHDE := 0.75  # leveys / korkeus
const KORTTEJA := 10
const KORTIT := "res://assets/puut/kaukopuut.png"
## Kortin lehtien sävytys lajeittain: lähipuu varjostaa itseään, kortti ei (tools/testit/puut_kuvat.gd VARI-rivien suhde).
const SAVYTYS := [Vector3(0.59, 0.69, 0.52), Vector3(0.79, 0.79, 0.82), Vector3(0.63, 0.64, 0.70), Vector3(0.68, 0.68, 0.74), Vector3(0.70, 0.69, 0.72)]
## Sama yläviistosta (35 astetta ja yli): RC-helikopteri, harju, torni.
const SAVYTYS_YLA := [Vector3(0.60, 0.70, 0.53), Vector3(0.75, 0.76, 0.78), Vector3(0.64, 0.64, 0.69), Vector3(0.68, 0.67, 0.72), Vector3(0.71, 0.70, 0.73)]
## Kuinka paljon kortin kirkkaus riippuu auringon suunnasta (0 = ei lainkaan). Mitattu lähipuista: puut_kuvat.gd --osa=suunta.
const SUUNTA := [0.2, 0.35, 0.35, 0.35, 0.4]
## Samat OpenGL-piirrolle (selainversio): lähipuun läpikuultavat lehdet valaistuvat siellä kirkkaammiksi (puut_kuvat.gd OpenGL:llä).
const SAVYTYS_GL := [Vector3(0.48, 0.56, 0.45), Vector3(0.77, 0.72, 0.74), Vector3(0.57, 0.56, 0.59), Vector3(0.59, 0.56, 0.63), Vector3(0.56, 0.54, 0.59)]
const SAVYTYS_YLA_GL := [Vector3(0.49, 0.57, 0.45), Vector3(0.77, 0.73, 0.75), Vector3(0.58, 0.56, 0.59), Vector3(0.58, 0.55, 0.61), Vector3(0.59, 0.57, 0.61)]
const SUUNTA_GL := [0.25, 0.45, 0.45, 0.45, 0.5]
## Männyn rungon sävy (muilla 1): RUNKO-rivit (puut_kuvat.gd --osa=vari). Lähipuun kaarna heijastaa taivasta, joten kortti jäi oranssimmaksi.
const RUNKO := Vector3(1.0, 1.0, 1.0)
const RUNKO_GL := Vector3(1.0, 1.0, 1.0)
const LATVUS := [0.84, 0.35, 0.62, 0.62, 0.62]  # vaakakortin korkeus lajeittain (osuus pituudesta)
## Tyvien sovitus maastoon (V-247, load_data clear.maa): yli TYVI_SIIRTO m:n ero siirretään pintaan, yli TYVI_RAIVAUS m:n
## ero on rakennettu kohta (penger, pato, tieleikkaus), josta puu raivataan.
const TYVI_SIIRTO := 0.3
const TYVI_RAIVAUS := 2.5
const VALMIS_VERSIO := 1  # tallenna_valmis: muodon muutos vaihtaa avaimen

var count := 0
var far_chunk := 256.0
var near_chunk := 64.0
var origin := Vector2.ZERO
var nfx := 0
var nfz := 0
var nnx := 0
var nnz := 0
var far_tab := PackedInt32Array()
var near_tab := PackedInt32Array()
var data_a := PackedFloat32Array()
var tyvi_siirretty := 0  # load_data clear.maa: maaston pintaan siirretyt puut
var tyvi_raivattu := 0  # ja raivatut (testi, diag)

var _tex_a: ImageTexture
var _tex_b: ImageTexture
var _raw_b := PackedByteArray()  # latvus, laji ja sävy tallenna_valmis-kutsua varten
var _meshes := {}
var _built := {}
var _bodies := {}
var _queue: Array[Vector2i] = []
var _last := Vector2i(-99999, -99999)
var _far_end := 1000.0  # kaukotason loppu: usva peittää puut näkyvyysetäisyyden takana
## Lähi- ja keskitason rajat laatutason mukaan (_setup): matalalla raskaat korttilatvukset vain lähimmille puille.
## Asetuksen muutos tulee voimaan, kun metsä rakennetaan seuraavan kerran.
var near_end := NEAR_END
var lahi_kerroin := 1.0  # tarkkojen puiden matkan kerroin (matkamaisema.gd: välianimaatiossa tarkat puut kauemmas)
var mid_end := MID_END


## Valmiit puut levyvälimuistista (mesh_bundle.gd): raivaus ja tyvien sovitus veivät GDScriptillä mökin ja Neittävän
## metsissä yhteensä 2,6 s (selaimessa 4 s) joka käynnistyksellä. avain = kaikki, mistä tulos riippuu (valmis_avain ja
## kutsujan omat). lisa: kutsujan samassa laskettu tieto (esim. raivausruudukko) valmiit_lisaan. Palauttaa false, jos ei täsmää.
## Vain selainta varten (MeshBundle.selaimelle): selainpaketissa on nämä eikä puut.bin-tiedostoja (export_presets.cfg).
var valmis_lisa := {}


func lataa_valmis(nimi: String, avain: String) -> bool:
	var c := MeshBundle.load_dict("puut_" + nimi, avain)
	if c.is_empty():
		return false
	set_meta("ground", true)
	count = c.count
	far_chunk = c.far_chunk
	near_chunk = c.near_chunk
	origin = c.origin
	nfx = c.nf.x
	nfz = c.nf.y
	nnx = c.nn.x
	nnz = c.nn.y
	far_tab = c.far_tab
	near_tab = c.near_tab
	tyvi_siirretty = c.tyvet.x
	tyvi_raivattu = c.tyvet.y
	valmis_lisa = c.lisa
	_setup(c.a, c.b, c.koko.x, c.koko.y)
	return true


## load_data:n tulos välimuistiin. Paikat ja pituudet pyöristetään 3 cm:iin: tiedosto pakkautuu puoleen. maa (sama kuin
## load_data:n clear.maa): leikkauksen reunalla seisova puu jää pyöristämättä, jos pyöristys veisi sen reunan yli.
func tallenna_valmis(nimi: String, avain: String, lisa := {}, maa := Callable()) -> void:
	if _tex_b == null:
		return
	var a := data_a.duplicate()
	for i in a.size():  # tyven korkeus (y) ylöspäin: jyrkässä rinteessä tyvi ei saa painua maan alle
		a[i] = (ceilf(a[i] * 32.0) if i % 4 == 1 else roundf(a[i] * 32.0)) / 32.0
	if maa.is_valid():
		for i in range(0, a.size(), 4):
			if a[i + 3] > 0.0 and absf(a[i + 1] - float(maa.call(a[i], a[i + 2]))) > TYVI_SIIRTO + 0.1:
				for k in 4:
					a[i + k] = data_a[i + k]
	MeshBundle.save_dict("puut_" + nimi, avain, {"count": count, "far_chunk": far_chunk, "near_chunk": near_chunk, "origin": origin,
		"nf": Vector2i(nfx, nfz), "nn": Vector2i(nnx, nnz), "far_tab": far_tab, "near_tab": near_tab,
		"tyvet": Vector2i(tyvi_siirretty, tyvi_raivattu), "lisa": lisa, "a": a.to_byte_array(), "b": _raw_b,
		"koko": Vector2i(_tex_a.get_width(), _tex_a.get_height())})


## Avaimen yhteinen osa: puutiedosto ja lataukseen vaikuttavat skriptit.
static func valmis_avain(polku: String, skriptit: Array) -> String:
	var osat: Array = [VALMIS_VERSIO, MeshBundle.lahde_md5(polku), MeshBundle.lahde_md5("res://scripts/forest.gd")]
	for s: String in skriptit:
		osat.append(MeshBundle.lahde_md5(s))
	return "/".join(osat.map(func(o) -> String: return str(o)))


## Lataa puut tiedostosta ja rakentaa kaukotason. Palauttaa false, jos dataa ei ole.
## clear (valinnainen): raivausruudukko {mask: PackedByteArray, x0, z0, cell, nx, nz}, jonka 1-ruuduista puut
## jätetään pois (esim. käsin lisätyt tiet), ja maa: Callable(x, z) -> maan korkeus solmun kehyksessä, jonka mukaan
## tyvet sovitetaan (_ground_trees). maa kutsutaan myös taustasäikeestä (mökin metsä): vain luku karttadatasta.
func load_data(path: String, clear := {}) -> bool:
	set_meta("ground", true)
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null or f.get_buffer(4).get_string_from_ascii() != "ONP3":
		push_warning("Puudataa ei löydy (%s): aja tools/kartta/mokki_puut.py tai vaala_bake.py." % path)
		return false
	count = f.get_32()
	var w := f.get_32()
	var h := f.get_32()
	far_chunk = f.get_float()
	near_chunk = f.get_float()
	origin = Vector2(f.get_float(), f.get_float())
	nfx = f.get_32()
	nfz = f.get_32()
	nnx = f.get_32()
	nnz = f.get_32()
	far_tab = f.get_buffer(nfx * nfz * SPECIES * 8).to_int32_array()
	near_tab = f.get_buffer(nnx * nnz * SPECIES * 8).to_int32_array()
	var raw_a := f.get_buffer(w * h * 16)
	var raw_b := f.get_buffer(w * h * 4)
	if clear.has("mask") or clear.has("thin") or clear.has("aukiot"):
		raw_a = _clear_trees(raw_a, clear)
	if clear.has("maa"):
		raw_a = _ground_trees(raw_a, clear.maa)
	_setup(raw_a, raw_b, w, h)
	return true


## Raivausruudukon kohdalla puut piiloon: pituus nollaan ja maan alle (lohkojen indeksit säilyvät). Valinnainen
## harvennus thin = {c: Vector2, r: float, keep: float}: ympyrän keskellä puista jää osuus keep, ja osuus kasvaa
## reunaa kohti täyteen metsään (puun paikasta laskettu tiiviste: sama puu jää joka kerta). aukiot = [[keskipiste, säde]]:
## tarkat pyöreät aukiot (raivausruudukko on liian karkea pienelle aukiolle).
static func _clear_trees(raw_a: PackedByteArray, clear: Dictionary) -> PackedByteArray:
	var a := raw_a.to_float32_array()
	var mask: PackedByteArray = clear.get("mask", PackedByteArray())
	var x0: float = clear.get("x0", 0.0)
	var z0: float = clear.get("z0", 0.0)
	var cell: float = clear.get("cell", 1.0)
	var nx: int = clear.get("nx", 0)
	var nz: int = clear.get("nz", 0)
	var thin: Dictionary = clear.get("thin", {})
	var aukiot := {}  # 8 m:n ruutu -> siihen osuvat aukiot (yksi haku puuta kohden, vaikka aukioita olisi kymmeniä)
	for au: Array in clear.get("aukiot", []):
		for gx in range(floori((au[0].x - au[1]) / 8.0), floori((au[0].x + au[1]) / 8.0) + 1):
			for gz in range(floori((au[0].y - au[1]) / 8.0), floori((au[0].y + au[1]) / 8.0) + 1):
				aukiot.get_or_add(Vector2i(gx, gz), []).append(au)
	for i in a.size() / 4:
		var x := a[i * 4]
		var z := a[i * 4 + 2]
		var gone := false
		if not mask.is_empty():
			var ii := int((x - x0) / cell)
			var jj := int((z - z0) / cell)
			if ii >= 0 and jj >= 0 and ii < nx and jj < nz:
				gone = mask[jj * nx + ii] != 0
			else:
				gone = clear.get("outside_gone", false)  # raivausruudukon ulkopuoli (yhteisessä maailmassa Vaalan oma metsä)
		if not gone and not thin.is_empty():
			var d: float = Vector2(x, z).distance_to(thin.c) / float(thin.r)
			if d < 1.0:
				var keep: float = lerpf(float(thin.keep), 1.0, d * d)
				gone = float(absi(hash(Vector2i(roundi(x * 10.0), roundi(z * 10.0)))) % 1000) / 1000.0 >= keep
		for au: Array in aukiot.get(Vector2i(floori(x / 8.0), floori(z / 8.0)), []):
			if Vector2(x, z).distance_squared_to(au[0]) < float(au[1]) * float(au[1]):
				gone = true
		if gone:
			a[i * 4 + 1] = -1000.0
			a[i * 4 + 3] = 0.0
	return a.to_byte_array()


## Tyvet maaston pintaan (V-247): puut on leivottu laserkeilauksen maanpinnasta ennen pelin maastomuokkauksia
## (tieleikkaukset, penkereet, padot, mökin maaston liukuma, tarkan ja kaukomaaston saumat), joten muokatussa kohdassa
## tyvi oli maan alla tai ilmassa. Pieni ero siirretään, iso raivataan (TYVI_RAIVAUS). n. 0,1 s / 200 000 puuta.
func _ground_trees(raw_a: PackedByteArray, maa: Callable) -> PackedByteArray:
	var a := raw_a.to_float32_array()
	tyvi_siirretty = 0
	tyvi_raivattu = 0
	for i in a.size() / 4:
		if a[i * 4 + 3] <= 0.0:
			continue
		var g: float = maa.call(a[i * 4], a[i * 4 + 2])
		var d := absf(a[i * 4 + 1] - g)
		if d > TYVI_RAIVAUS:
			a[i * 4 + 1] = -1000.0
			a[i * 4 + 3] = 0.0
			tyvi_raivattu += 1
		elif d > TYVI_SIIRTO:
			a[i * 4 + 1] = g
			tyvi_siirretty += 1
	if B.diag():
		print("METSÄ tyvet maastoon: siirretty %d, raivattu %d / %d" % [tyvi_siirretty, tyvi_raivattu, a.size() / 4])
	return a.to_byte_array()


## Testi: puut, joiden tyvi on yli raja m maan alla (x) tai ilmassa (y) maa(x, z):n mukaan (raivatut ohitetaan).
func tyvet_irti(maa: Callable, raja := 0.5) -> Vector2i:
	var n := Vector2i.ZERO
	for i in data_a.size() / 4:
		if data_a[i * 4 + 3] <= 0.0:
			continue
		var d: float = data_a[i * 4 + 1] - float(maa.call(data_a[i * 4], data_a[i * 4 + 2]))
		if d < -raja:
			n.x += 1
		elif d > raja:
			n.y += 1
	return n


## Käsin sijoitetut puut (esim. mökin pihan männyt) samoilla malleilla kuin laserkeilattu metsä:
## trees = [{pos: Vector3 (y = maanpinta solmun kehyksessä), h: pituus m, sp: laji (PINE...)}]. lohko = lohkon sivu (m)
## laajalle metsälle, jossa tarkat puut kannattaa piirtää vain kameran läheltä; 0 = yksi lohko kattaa kaikki puut.
func load_list(trees: Array, seed := 1, lohko := 0.0) -> void:
	set_meta("ground", true)
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	var list := trees.duplicate()
	count = list.size()
	var lo := Vector2(INF, INF)
	var hi := -lo
	for t in list:
		lo = lo.min(Vector2(t.pos.x, t.pos.z))
		hi = hi.max(Vector2(t.pos.x, t.pos.z))
	origin = lo - Vector2.ONE
	far_chunk = lohko if lohko > 0.0 else maxf(hi.x - lo.x, hi.y - lo.y) + 2.0
	near_chunk = far_chunk
	nnx = ceili((hi.x - lo.x + 2.0) / far_chunk) if lohko > 0.0 else 1
	nnz = ceili((hi.y - lo.y + 2.0) / far_chunk) if lohko > 0.0 else 1
	nfx = nnx
	nfz = nnz
	# Taulukon paikka: lohko ja sen sisällä laji (_range).
	var avain := func(t: Dictionary) -> int:
		return (floori((t.pos.z - origin.y) / far_chunk) * nnx + floori((t.pos.x - origin.x) / far_chunk)) * SPECIES + int(t.sp)
	list.sort_custom(func(a, b) -> bool: return avain.call(a) < avain.call(b))
	var tab := PackedInt32Array()
	tab.resize(nnx * nnz * SPECIES * 2)
	for i in count:
		var k: int = avain.call(list[i]) * 2
		if tab[k + 1] == 0:
			tab[k] = i
		tab[k + 1] += 1
	far_tab = tab
	near_tab = tab
	var a := PackedFloat32Array()
	var b := PackedByteArray()
	for t in list:
		var hh: float = t.h
		a.append_array([t.pos.x, t.pos.y, t.pos.z, hh])
		var r: float = clampf((0.35 + 0.085 * hh) if t.sp == SPRUCE else ((0.5 + 0.1 * hh) if t.sp == PINE else 0.6 + 0.12 * hh), 0.4, 5.0)
		b.append_array([clampi(roundi(r * 40.0), 1, 255), t.sp, rng.randi_range(0, 255), rng.randi_range(0, 255)])
	# Tekstuuri enintään 2048 leveä (WebGL:n varma koko): yli 2048 puun lista (varuskunta) usealle riville, loppu täytettä.
	var lev := mini(count, 2048)
	var riveja := ceili(float(count) / maxi(lev, 1))
	a.resize(lev * riveja * 4)
	b.resize(lev * riveja * 4)
	_setup(a.to_byte_array(), b, lev, riveja)


func _setup(raw_a: PackedByteArray, raw_b: PackedByteArray, w: int, h: int) -> void:
	_far_end = Settings.view_far() + 100.0
	var q: int = Settings.get_v("quality")
	near_end = float([38.0, 46.0, 58.0, NEAR_END][q]) * lahi_kerroin
	mid_end = [200.0, 220.0, 240.0, MID_END][q]
	data_a = raw_a.to_float32_array()
	if MeshBundle.selaimelle():
		_raw_b = raw_b
	_tex_a = ImageTexture.create_from_image(Image.create_from_data(w, h, false, Image.FORMAT_RGBAF, raw_a))
	_tex_b = ImageTexture.create_from_image(Image.create_from_data(w, h, false, Image.FORMAT_RGBA8, raw_b))
	_make_meshes()
	_build_far()


## Puut pois ruudukon mask (1 = puu pois) kohdalta latauksen jälkeen (vaala.gd _raivaa_ajoalue): sama piilotus kuin
## _clear_trees, ja puudatan tekstuuri päivitetään. Kutsutaan ennen kuin lähilohkot on rakennettu.
func raivaa(mask: PackedByteArray, x0: float, z0: float, cell: float, nx: int, nz: int) -> void:
	var n := 0
	for i in data_a.size() / 4:
		if data_a[i * 4 + 3] <= 0.0:
			continue
		var ii := int((data_a[i * 4] - x0) / cell)
		var jj := int((data_a[i * 4 + 2] - z0) / cell)
		if ii >= 0 and jj >= 0 and ii < nx and jj < nz and mask[jj * nx + ii] != 0:
			data_a[i * 4 + 1] = -1000.0
			data_a[i * 4 + 3] = 0.0
			n += 1
	if n > 0 and _tex_a != null:
		_tex_a.update(Image.create_from_data(_tex_a.get_width(), _tex_a.get_height(), false, Image.FORMAT_RGBAF, data_a.to_byte_array()))
	if B.diag():
		print("METSÄ jälkiraivaus: %d puuta pois" % n)


## Puut kameran ympärille myös tauolla: päävalikko pysäyttää pelin heti latauksen jälkeen, ja sen takana kiertävä kamera näki
## muuten pelkän maaston ilman yhtään puuta. Näkymätön metsä ei tee mitään (alla).
func _init() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS


func _process(_delta: float) -> void:
	if count == 0 or not is_visible_in_tree():
		return
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return
	RenderingServer.global_shader_parameter_set("lod_eye", cam.global_position)
	var p := to_local(cam.global_position)
	var c := Vector2i(floori((p.x - origin.x) / near_chunk), floori((p.z - origin.y) / near_chunk))
	if c != _last:
		_last = c
		var r := int(ceil(MID_RADIUS / near_chunk))
		var want := {}
		for j in range(c.y - r, c.y + r + 1):
			for i in range(c.x - r, c.x + r + 1):
				if i < 0 or j < 0 or i >= nnx or j >= nnz:
					continue
				var mid := origin + Vector2(i + 0.5, j + 0.5) * near_chunk
				if mid.distance_to(Vector2(p.x, p.z)) > MID_RADIUS + near_chunk:
					continue
				var k := Vector2i(i, j)
				want[k] = true
				if not _built.has(k) and not _queue.has(k):
					_queue.append(k)
		for k in _built.keys():
			if not want.has(k):
				for n in _built[k]:
					n.queue_free()
				_built.erase(k)
			else:
				_chunk_shadow(k, _built[k], c)
		_queue = _queue.filter(func(k: Vector2i) -> bool: return want.has(k))
		_queue.sort_custom(func(a: Vector2i, b: Vector2i) -> bool: return (a - c).length_squared() < (b - c).length_squared())
		_update_bodies(c)
	for _i in 8:
		if _queue.is_empty():
			break
		var k: Vector2i = _queue.pop_front()
		_built[k] = _build_near_chunk(k)


func _range(tab: PackedInt32Array, chunk: int, sp: int) -> Vector2i:
	var k := (chunk * SPECIES + sp) * 2
	return Vector2i(tab[k], tab[k + 1])


func _aabb(i: int, j: int, size: float) -> AABB:
	return AABB(Vector3(origin.x + i * size, -60.0, origin.y + j * size), Vector3(size, 200.0, size))


## Lohkon rajauslaatikko puiden todellisesta korkeudesta (maa ja latva). visibility_range mitataan kamerasta AABB:n
## keskipisteeseen: kiinteä -60...140 m (keskipiste 40 m) oli Kajaanissa (maa 125-175 m, N2000) yli 100 m puiden alla,
## jolloin lähitason lohko piiloutui jo n. 85 m:n vaakaetäisyydellä ja sen alle 80 m:n puut eivät piirtyneet millään
## tasolla (puu katosi ja ilmestyi uudelleen; --scene=kajaani_getaway --ga=lod laskee aukon).
func _aabb_r(i: int, j: int, size: float, r: Vector2i) -> AABB:
	var lo := INF
	var hi := -INF
	for t in range(r.x, r.x + r.y):
		var y := data_a[t * 4 + 1]
		if y < -500.0:
			continue  # raivattu puu
		lo = minf(lo, y)
		hi = maxf(hi, y + data_a[t * 4 + 3])
	if lo == INF:
		return _aabb(i, j, size)
	return AABB(Vector3(origin.x + i * size, lo - 2.0, origin.y + j * size), Vector3(size, hi - lo + 4.0, size))


func _build_far() -> void:
	for j in nfz:
		for i in nfx:
			for sp in SPECIES:
				var r := _range(far_tab, j * nfx + i, sp)
				if r.y == 0 or sp == BUSH:
					continue
				var mmi := _mmi(_meshes.far[sp], r, _aabb_r(i, j, far_chunk, r))
				mmi.visibility_range_begin = maxf(0.0, mid_end - far_chunk * 0.71 - 20.0)
				mmi.visibility_range_end = _far_end + far_chunk * 0.71
				mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				add_child(mmi)


func _build_near_chunk(k: Vector2i) -> Array:
	var out := []
	for sp in SPECIES:
		var r := _range(near_tab, k.y * nnx + k.x, sp)
		if r.y == 0:
			continue
		var box := _aabb_r(k.x, k.y, near_chunk, r)
		var near := _mmi(_meshes.near[sp], r, box)
		near.visibility_range_end = near_end + near_chunk * 0.71 + 10.0
		add_child(near)
		var mid := _mmi(_meshes.mid[sp], r, box)
		mid.visibility_range_begin = maxf(0.0, near_end - near_chunk * 0.71 - 10.0)
		mid.visibility_range_end = (BUSH_END if sp == BUSH else mid_end) + near_chunk * 0.71 + 10.0
		add_child(mid)
		out.append_array([near, mid])
	_chunk_shadow(k, out, _last)
	return out


## Keskitason varjot vain lohkoille, joiden lähin kohta on auringon varjoetäisyyden sisällä kamerasta (lohkossa c):
## kauempana ne piirtyisivät turhaan neljään varjokaskadiin.
func _chunk_shadow(k: Vector2i, nodes: Array, c: Vector2i) -> void:
	var gap := maxf((Vector2(k - c).length() - 1.5) * near_chunk, 0.0)
	var mode := GeometryInstance3D.SHADOW_CASTING_SETTING_ON if gap < SHADOW_END else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for i in range(1, nodes.size(), 2):
		(nodes[i] as GeometryInstance3D).cast_shadow = mode


## Identiteetti-instanssit; lohkon alku custom datassa kahtena alle 2048 lukuna (yhteensopivuustilassa custom
## data on puolitarkkuutta, eikä instance uniformeja saa olla kuin 4096).
func _mmi(mesh: Mesh, r: Vector2i, aabb: AABB) -> MultiMeshInstance3D:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.mesh = mesh
	mm.instance_count = r.y
	var b := PackedFloat32Array([1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1, 0, r.x % 2048, r.x / 2048, 0, 0])
	while b.size() < r.y * 16:
		b.append_array(b)
	mm.buffer = b.slice(0, r.y * 16)
	var mmi := MultiMeshInstance3D.new()
	mmi.multimesh = mm
	mmi.custom_aabb = aabb
	return mmi


func _update_bodies(c: Vector2i) -> void:
	var want := {}
	for j in range(c.y - COLLIDE_RADIUS, c.y + COLLIDE_RADIUS + 1):
		for i in range(c.x - COLLIDE_RADIUS, c.x + COLLIDE_RADIUS + 1):
			if i >= 0 and j >= 0 and i < nnx and j < nnz:
				want[Vector2i(i, j)] = true
	for k in _bodies.keys():
		if not want.has(k):
			_bodies[k].queue_free()
			_bodies.erase(k)
	var shape := CapsuleShape3D.new()  # sylinteriä kevyempi törmäystesteissä
	shape.radius = 0.22
	shape.height = 4.0
	for k in want:
		if _bodies.has(k):
			continue
		var body := StaticBody3D.new()
		for sp in SPECIES:
			if sp == BUSH:
				continue
			var r := _range(near_tab, k.y * nnx + k.x, sp)
			for i in range(r.x, r.x + r.y):
				if data_a[i * 4 + 3] < MIN_COLLIDE_H:
					continue
				var cs := CollisionShape3D.new()
				cs.shape = shape
				cs.position = Vector3(data_a[i * 4], data_a[i * 4 + 1] + 2.0, data_a[i * 4 + 2])
				body.add_child(cs)
		add_child(body)
		_bodies[k] = body


## Runkojen tyvet (globaali xyz, w = pituus) säteellä r pisteestä gp: puut ja pensaat, jotka ovat vähintään min_h.
## Kameran rajaus laskee näistä, osuuko puu kuvaan (cutscene.gd _laavu_kamera, V-236); data ei riipu kameran lähilohkoista.
func trunks_near(gp: Vector3, r: float, min_h := MIN_COLLIDE_H) -> PackedVector4Array:
	var out := trunks_local(to_local(gp), r, min_h)
	for i in out.size():
		var g := to_global(Vector3(out[i].x, out[i].y, out[i].z))
		out[i] = Vector4(g.x, g.y, g.z, out[i].w)
	return out


## Sama metsän omassa kehyksessä (p ja tulos): toimii myös taustarakennuksessa, kun kartta ei ole vielä puussa.
func trunks_local(p: Vector3, r: float, min_h := MIN_COLLIDE_H) -> PackedVector4Array:
	var out := PackedVector4Array()
	if count == 0 or near_tab.is_empty() or data_a.is_empty():
		return out
	var i0 := floori((p.x - r - origin.x) / near_chunk)
	var i1 := floori((p.x + r - origin.x) / near_chunk)
	var j0 := floori((p.z - r - origin.y) / near_chunk)
	var j1 := floori((p.z + r - origin.y) / near_chunk)
	for j in range(maxi(j0, 0), mini(j1, nnz - 1) + 1):
		for i in range(maxi(i0, 0), mini(i1, nnx - 1) + 1):
			for sp in SPECIES:
				var rr := _range(near_tab, j * nnx + i, sp)
				for t in range(rr.x, rr.x + rr.y):
					if data_a[t * 4 + 3] < min_h:
						continue
					var q := Vector3(data_a[t * 4], data_a[t * 4 + 1], data_a[t * 4 + 2])
					if Vector2(q.x - p.x, q.z - p.z).length() <= r:
						out.append(Vector4(q.x, q.y, q.z, data_a[t * 4 + 3]))
	return out


# --- Puiden mallit --------------------------------------------------------------------------------------------

func _mat(shader: String, params: Dictionary, ref_h: float, ref_r: float) -> ShaderMaterial:
	var p := params.duplicate()
	p.merge({"tree_a": _tex_a, "tree_b": _tex_b, "ref_h": ref_h, "ref_r": ref_r})
	return B.shader_mat(shader, p)


static func _lod(am: ArrayMesh, lo: float, hi: float) -> ArrayMesh:
	for i in am.get_surface_count():
		var m: ShaderMaterial = am.surface_get_material(i).duplicate()
		m.set_shader_parameter("lod_min", lo)
		m.set_shader_parameter("lod_max", hi)
		am.surface_set_material(i, m)
	return am


## Osat yhdeksi meshiksi: samaa materiaalia käyttävät osat samaan pintaan (yksi piirtokutsu materiaalia kohden;
## keskitason kolme latvuspalloa olivat kolme piirtoa jokaisessa lohkossa ja varjokaskadissa).
static func _combine(parts: Array) -> ArrayMesh:
	var am := ArrayMesh.new()
	var by_mat := {}
	var order: Array = []
	for part in parts:
		if not by_mat.has(part[2]):
			var st := SurfaceTool.new()
			by_mat[part[2]] = st
			order.append(part[2])
		(by_mat[part[2]] as SurfaceTool).append_from(B.Verkot.kuori(part[0]), 0, Transform3D(Basis(), part[1]))
	for m in order:
		(by_mat[m] as SurfaceTool).commit(am)
		am.surface_set_material(am.get_surface_count() - 1, m)
	return am


## Kaukopuun kortit (forest_kortti.gdshader sijoittaa ne): pystykortti ja ylhäältä näkyvä vaakakortti (VERTEX.z = 1).
static func _kortti() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for z in 2:
		for q: Vector2 in [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 0), Vector2(1, 1), Vector2(0, 1)]:
			st.set_normal(Vector3.UP)
			st.set_uv(Vector2(q.x, 1.0 - q.y))
			st.add_vertex(Vector3(q.x - 0.5, q.y, z))
	return st.commit()


## Yksi lähipuu viitemitoissaan origossa kaukopuiden kuvausta varten (tools/kaukopuut.gd).
func lahipuu(sp: int, muunnelma: int) -> void:
	set_process(false)
	count = 1
	near_end = 100000.0
	var m: Vector2 = MITAT[sp]
	data_a = PackedFloat32Array([0, 0, 0, m.x])
	_tex_a = ImageTexture.create_from_image(Image.create_from_data(1, 1, false, Image.FORMAT_RGBAF, data_a.to_byte_array()))
	_tex_b = ImageTexture.create_from_image(Image.create_from_data(1, 1, false, Image.FORMAT_RGBA8,
		PackedByteArray([roundi(m.y * 40.0), sp, 0, 128])))
	_make_meshes(muunnelma)
	add_child(_mmi(_meshes.near[sp], Vector2i(0, 1), AABB(Vector3(-10, -2, -10), Vector3(20, 20, 20))))


func _make_meshes(muunnelma := 0) -> void:
	var solid := "res://shaders/forest_solid.gdshader"
	var card := "res://shaders/forest_card.gdshader"
	# Latvuksen sävy kertoo oksakuvan omaa väriä (assets/puut/oksat.png). Rungon sävyt: ala- ja yläosa, raja = siirtymän
	# korkeus (osuus pituudesta), tyvi = tumman tyven korkeus (m viitepuussa) ja sen kirkkaus.
	var spec := {
		PINE: {"crown": Vector3(0.60, 0.64, 0.53), "lapi": 0.45, "sway": 0.05, "k": 0.22, "kaarna": "manty", "ala": Vector3(0.80, 0.78, 0.76), "yla": Vector3(1.75, 1.12, 0.72),
			"raja": Vector2(0.28, 0.52), "tyvi": Vector2(0.5, 0.62)},
		SPRUCE: {"crown": Vector3(0.34, 0.36, 1.14), "lapi": 0.35, "sway": 0.03, "k": 0.0, "kaarna": "kuusi", "ala": Vector3(0.72, 0.66, 0.62), "yla": Vector3(0.24, 0.20, 0.18),
			"raja": Vector2(0.12, 0.3), "tyvi": Vector2(0.4, 0.6)},
		BIRCH: {"crown": Vector3(0.82, 0.88, 1.34), "lapi": 0.95, "sway": 0.09, "k": 0.2, "kaarna": "koivu", "ala": Vector3(0.92, 0.92, 0.92), "yla": Vector3(0.86, 0.82, 0.78),
			"raja": Vector2(0.45, 0.9), "tyvi": Vector2(0.75, 0.16)},
		ASPEN: {"crown": Vector3(0.72, 0.70, 1.09), "lapi": 0.90, "sway": 0.08, "k": 0.2, "kaarna": "koivu", "ala": Vector3(0.52, 0.53, 0.46), "yla": Vector3(0.60, 0.63, 0.52),
			"raja": Vector2(0.3, 0.6), "tyvi": Vector2(1.1, 0.4)},
		BUSH: {"crown": Vector3(0.60, 0.58, 0.83), "lapi": 0.80, "sway": 0.05, "k": 0.0},
	}
	_meshes = {"near": [], "mid": [], "far": []}
	for sp in SPECIES:
		var s: Dictionary = spec[sp]
		var H: float = MITAT[sp].x
		var R: float = MITAT[sp].y
		var siemen := muunnelma * 20
		var latva: ArrayMesh
		var renkaat: Array[Vector2] = []  # rungon korkeus ja säde
		match sp:
			PINE:
				latva = Foliage.pine_crown(3 + siemen)
				renkaat = [Vector2(-0.35, 0.34), Vector2(0.0, 0.31), Vector2(0.28, 0.245), Vector2(0.8, 0.212), Vector2(5.0, 0.143), Vector2(10.2, 0.03)]
			SPRUCE:
				latva = Foliage.spruce_crown(5 + siemen)
				renkaat = [Vector2(-0.35, 0.36), Vector2(0.0, 0.33), Vector2(0.28, 0.262), Vector2(0.8, 0.228), Vector2(8.3, 0.02)]
			BUSH:
				latva = Foliage.bush(9 + siemen)
			_:
				latva = Foliage.birch_crown(1 + sp + siemen, 1.0 if sp == BIRCH else 0.0)
				renkaat = [Vector2(-0.3, 0.29), Vector2(0.0, 0.265), Vector2(0.25, 0.215), Vector2(0.75, 0.183), Vector2(3.6, 0.12), Vector2(8.0, 0.018)]
		var near := [[latva, Vector3.ZERO, _mat(card, {"leaf_tex": load(Foliage.OKSAT), "color": s.crown, "sway": s.sway, "latvus_k": s.k, "lapi": s.lapi}, H, R)]]
		if not renkaat.is_empty():
			near.append([Foliage.runko(renkaat, 8 if sp != SPRUCE else 6, 4 if sp != SPRUCE else 3, 1.5, 40 + sp + siemen), Vector3.ZERO,
				_mat(solid, {"kaarna": load("res://assets/puut/kaarna_%s.jpg" % s.kaarna), "ala": s.ala, "yla": s.yla, "raja": s.raja, "tyvi": s.tyvi, "trunk": true}, H, R)])
		_meshes.near.append(_lod(_combine(near), 0.0, near_end))
		if not ResourceLoader.exists(KORTIT):  # kuvia vasta tehdään (tools/kaukopuut.gd)
			continue
		var kortti := _kortti()
		var gl := RenderingServer.get_current_rendering_method() == "gl_compatibility"
		kortti.surface_set_material(0, _mat("res://shaders/forest_kortti.gdshader", {"kuva": load(KORTIT), "laji": float(sp), "latvus": LATVUS[sp], "savytys": SAVYTYS_GL[sp] if gl else SAVYTYS[sp],
			"savytys_yla": SAVYTYS_YLA_GL[sp] if gl else SAVYTYS_YLA[sp], "suunta": SUUNTA_GL[sp] if gl else SUUNTA[sp], "runko": Vector3.ONE if sp > 0 else RUNKO_GL if gl else RUNKO,
			"koko": Vector2(H * KORTTI_K * KORTTI_SUHDE, H * KORTTI_K)}, H, R))
		_meshes.mid.append(_lod(kortti, near_end, BUSH_END if sp == BUSH else mid_end))
		_meshes.far.append(_lod(kortti.duplicate(), mid_end, _far_end))
