extends Node3D
## Vaala–Jaalanka-ralli: kaksintaistelu Timon ja Teron Civiciä vastaan (ralli_vastus.gd) amis-viritetyllä autolla, ohjaamosta ajettuna oikeaa tietä Vaalan torilta valtatielle 22 ja Ravintola Ihmeen pihaan
## (14 km, ralli_maailma.gd). Esikuva: DiRT Rally 2.0:n suomalaiset erikoiskokeet (ohjaamonäkymä, nuottimerkit, sekuntikello).
## Valtatie on lähes suora, joten järjestäjä on rakentanut sille heinäpaalihidasteita kuten nopeilla asfalttipätkillä on tapana.
## Kartanlukijana Santtu: nuotit lasketaan reitin kaarevuudesta ja hidasteista (_nuotita) ja luetaan ajoissa ääneen.
##
## Ajo: pyöräpohjainen malli (_aja): etu- ja taka-akselin sortokulmat, kitkaympyrä, painonsiirto kaasussa ja jarrussa, pito
## pinnan mukaan (ralli_maailma.gd pinta), hypyt harjoilla. Autot (AUTOT): Lada (takaveto, kevyt), Volvo (takaveto, turbo, raskas) ja
## Saab (etuveto, vakaa). Kaasu ja jarru eteen/taakse, ohjaus sivuille, käsijarru välilyönti, V vaihtaa kameran, E palauttaa tielle.
## Solmu on Vaalan maailman (vaala.gd) kehyksessä: main.gd asettaa saman muunnoksen. finished({aika, sija, ...}) maalin jälkeen,
## tyhjä sanakirja = keskeytys.

signal finished(tulos: Dictionary)

const B := preload("res://scripts/build.gd")
const Looks := preload("res://scripts/looks.gd")
const Vehicles := preload("res://scripts/vehicles.gd")
const Moottori := preload("res://scripts/moottori.gd")
const Maailma := preload("res://scripts/ralli_maailma.gd")
const Riista := preload("res://scripts/riista.gd")
const Vastus := preload("res://scripts/ralli_vastus.gd")
const Biisit := preload("res://scripts/oulujarvibiisit.gd")

const G := 9.81
const W := 1280.0
const H := 720.0
const DT := 1.0 / 120.0
## Autot: nimi, malli, väri, teho (W), massa, vetotapa (etuakselin osuus), huippu m/s, akselit a ja b (m), pidon kerroin, kuvaus.
const AUTOT := [
	{"nimi": "Lada 1600", "malli": "lada", "vari": Color(0.86, 0.6, 0.06), "teho": 104000.0, "m": 1010.0, "etu": 0.0, "max": 49.0, "a": 1.2, "b": 1.22, "pito": 1.0,
		"teksti": "Takaveto, spoileri itse tehty. Kevyt ja herkkä perästä."},
	{"nimi": "Volvo 240 Turbo", "malli": "volvo", "vari": Color(0.12, 0.2, 0.42), "teho": 140000.0, "m": 1290.0, "etu": 0.0, "max": 55.0, "a": 1.3, "b": 1.35, "pito": 0.97,
		"teksti": "Takaveto, turbo ja subbarit. Suoralla nopein, hidasteissa raskas."},
	{"nimi": "Saab 900", "malli": "saab", "vari": Color(0.85, 0.84, 0.8), "teho": 122000.0, "m": 1160.0, "etu": 1.0, "max": 52.0, "a": 1.12, "b": 1.4, "pito": 1.03,
		"teksti": "Etuveto ja pehmonopat. Pysyy tiellä, hyvä ensimmäiseksi autoksi."},
]
const PIDOT := [1.02, 0.66, 0.48, 0.42, 0.25]  # pinnan lajin mukaan (ralli_maailma.gd pinta)
const VASTUS := [0.012, 0.03, 0.11, 0.2, 0.7]
const VAIHTEET := [12.0, 20.0, 29.0, 39.0, 60.0]  # vaihteiden huippunopeudet m/s
const MAALI_JALKEEN := 2.4
const PALAUTUS := 3.0  # s: auto seisoo, kun se nostetaan takaisin tielle (kaksintaistelussa ei aikasakkoja)
const PAALI_R := 0.75
const SANTTU_ALKU := ["Vyö kiinni. Mää luen, sää ajat.", "Nuotit on kirjoitettu Siitarissa. Luota niihin silti."]
const SANTTU_OSUMA := ["Se oli heinäpaali!", "Elä niitä paaleja kerää!", "Varo vähän!"]
const SANTTU_ULOS := ["Tie on tuolla!", "Me ollaan metässä!"]

var vaala: Node3D
var drunk := 0.0
var paras := 0.0  # aiempi oma ennätys (s) tai 0
var autopilotti := false  # testi ja tavoiteaika: botti ajaa
var botti_taso := 1.0
var auto_i := 0
var maailma: Node3D
var hidasteet: Array = []  # [{i, laji, paalit: [solmuindeksit]}]
var nuotit: Array = []  # [{i, laji, luku, teksti, puhe}]
var kerros: Array[Callable] = []  # latausvaiheet

# Auton tila (kehys = maailma): paikka, suunta, nopeus auton kehyksessä (u eteen, w oikealle), kulmanopeus.
var pos := Vector3.ZERO
var yaw := 0.0
var u := 0.0
var w := 0.0
var kn := 0.0
var vy := 0.0
var ilmassa := false
var ohjaus := 0.0
var rk := [0.0, 0.0]  # reitin kohta ja sivuero
var laji := 0
var vauriot := 0.0
var aika := 0.0
var sakko := 0.0  # ei käytössä kaksintaistelussa: ensimmäisenä maalissa voittaa
var vastus: Node3D  # Timon ja Teron Civic
var _seiso := 0.0  # s: palautuksen odotus
var _johto := 0  # -1 Civic edellä, 1 pelaaja
var osumat := 0
var palautuksia := 0
var huippu := 0.0
var hyppy := 0.0

var _vaihe := "lataus"  # lataus, valinta, lahto, ajo, maali, valmis
var _t := 0.0
var _acc := 0.0
var _auto: Dictionary
var _malli: Node3D
var _korin: Node3D  # jousitettu osa (kallistus)
var _pyorat: Array = []
var _kuski: Node3D
var _santtu: Node3D
var _hytti: Node3D
var _naytto: Label3D
var _ratti: Node3D
var _hytti_ratti: Node3D
var _kadet: Array = []  # [käsi, kyynärvarsi, puoli]
var _cam: Camera3D
var _kam := 0  # 0 ohjaamo, 1 konepelti, 2 takaa
var _cam_p := Vector3.ZERO
var _kallistus := Vector2.ZERO
var _tarina := Vector3.ZERO
var _moottori: AudioStreamPlayer
var _renkaat: AudioStreamPlayer
var _sora: AudioStreamPlayer
var _poly: GPUParticles3D
var _paalit: Array = []  # {p, r, solmu, v, irti}
var _elaimet: Array = []  # {i, solmu, t, sg, tila}
var _ui_l: CanvasLayer
var _ui: Control
var _keys: Control
var _nuotti_i := 0
var _viesti := ""
var _viesti_t := 0.0
var _ulkona_t := 0.0
var _seis_t := 0.0
var _valiajat: Array = []  # [indeksi, oma aika, tavoite]
var _tavoite := PackedFloat32Array()  # tavoiteaika reitin näytteille
var _lataus := "Rakennetaan erikoiskoetta..."
var _valo := 0
var _tulos := {}
var _odottaa := false
var _vanha_mode := 0
var _maali_kuva := 0.0
var _liput: Array = []


func _ready() -> void:
	add_to_group("esc_lopettaa")
	_ui_l = CanvasLayer.new()
	_ui_l.layer = 15
	add_child(_ui_l)
	_ui = Control.new()
	_ui.set_anchors_preset(Control.PRESET_FULL_RECT)
	_ui.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ui.draw.connect(_piirra)
	_ui_l.add_child(_ui)
	_keys = preload("res://scripts/hint_bar.gd").new()
	_keys.compact = true
	_keys.centered = true
	_ui_l.add_child(_keys)
	_rakenna()


## Maailma vaiheittain latausruudun takana.
func _rakenna() -> void:
	await get_tree().process_frame
	maailma = Maailma.new()
	maailma.vaala = vaala
	add_child(maailma)
	await _piirto()
	if not maailma.lataa():
		finished.emit({})
		return
	for v: Array in maailma.vaiheet():
		_lataus = "Erikoiskoe 1: %s..." % v[0]
		await _piirto()
		(v[1] as Callable).call()
	_lataus = "Paalit ja nuotit..."
	await _piirto()
	_tee_hidasteet()
	_nuotita()
	_laske_tavoite()
	_tee_portit()
	_tee_yleiso()
	_tee_elaimet()
	vastus = Vastus.new()
	vastus.peli = self
	add_child(vastus)
	_cam = Camera3D.new()
	_cam.near = 0.06
	_cam.far = 2600.0
	add_child(_cam)
	_cam.current = true
	_moottori = Moottori.soitin(self, "auto", -7.0)
	_renkaat = _silmukka(_kohina(0.55, 1900.0), -60.0)
	_sora = _silmukka(_kohina(1.0, 600.0), -60.0)
	_tee_poly()
	_vaihda_auto(0)
	_musiikki_alkuun()
	_vaihe = "valinta"
	_t = 0.0


func _piirto() -> void:
	_ui.queue_redraw()
	for i in 2:
		await get_tree().process_frame


# --- Rata: hidasteet, nuotit, portit ---------------------------------------------------------------------------------

## Portin sivusiirtymä 5 m vaatii noin 1,9 s, kun sivukiihtyvyys on 7 m/s²: nopean 44 m välin voi ajaa 80 km/h ja hitaan 28 m
## välin 50 km/h. Paalihidasteet valtatien suorille n. 750 m välein: kolme porttia vuoropuolin (nopea tai hidas väli) tai kapeikko.
func _tee_hidasteet() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 1996
	var mesh := _paali_mesh()
	var i: int = maailma.oma_alku + 150
	var n := 0
	while i < maailma.r.size() - 190:
		var kaarre := false
		for k in range(i - 12, i + 40, 4):
			kaarre = kaarre or absf(maailma.kaarevuus(k)) > 1.0 / 500.0
		if kaarre:
			i += 20
			continue
		var laji_h: String = ["nopea", "hidas", "kapeikko", "nopea"][n % 4]
		var puoli := 1.0 if rng.randf() < 0.5 else -1.0
		var hd := {"i": i, "laji": laji_h, "puoli": puoli, "portit": []}
		var vali: int = {"nopea": 11, "hidas": 7, "kapeikko": 0}[laji_h]
		var maara := 1 if laji_h == "kapeikko" else 3
		for k in maara:
			var j := i + k * vali
			var hw: float = maailma.r[j][3]
			if laji_h == "kapeikko":
				for sg: float in [-1.0, 1.0]:
					var x := 1.95
					while x < hw + 1.6:
						_lisaa_paali(mesh, j, sg * x, rng)
						x += 1.5
				hd.portit.append([j, 0.0])
			else:
				var sg := puoli * (1.0 if k % 2 == 0 else -1.0)  # paalit tällä puolella, aukko toisella
				var x := 0.1  # paalit yltävät juuri keskiviivan yli
				while x < hw + 1.8:
					_lisaa_paali(mesh, j, sg * x, rng)
					x += 1.5
				hd.portit.append([j, -sg * (hw - 2.1)])
		hidasteet.append(hd)
		# Varoituskyltti 60 m ennen.
		var k2 := i - 38
		if k2 > maailma.oma_alku:
			maailma.kyltti(k2, 1.0, "HIDASTE" if laji_h != "kapeikko" else "KAPEIKKO", Color(1.0, 0.8, 0.05), Color(0.05, 0.05, 0.05), 0.5, 1.6)
		n += 1
		i += rng.randi_range(165, 215)


var _paali_mat: ShaderMaterial = B.shader_mat("res://shaders/olkipaali.gdshader")


## Pyöröpaali pystyssä: olki kiertyy kylkeä pitkin ja päässä kierteenä (olkipaali.gdshader), paalinarut painuvat olkeen ja
## punavalkoinen nauha kiertää yläosaa. Pistevärin alfa 1 = olkea, 0 = narua tai nauhaa.
func _paali_mesh() -> ArrayMesh:
	var n := 40
	var kohina := FastNoiseLite.new()
	kohina.seed = 96
	kohina.frequency = 1.6
	var narut := [0.2, 0.43, 0.66, 0.89, 1.12]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	# Rengas renkaalta alhaalta ylös ja päädyn yli keskelle: [säde, korkeus].
	var prof: Array[Vector2] = [Vector2(PAALI_R - 0.05, 0.0), Vector2(PAALI_R - 0.012, 0.045)]
	for y: float in narut:
		prof.append_array([Vector2(PAALI_R, y - 0.075), Vector2(PAALI_R - 0.022, y), Vector2(PAALI_R, y + 0.075)])
	prof.append_array([Vector2(PAALI_R - 0.012, 1.255), Vector2(PAALI_R - 0.055, 1.3), Vector2(PAALI_R * 0.72, 1.318), Vector2(PAALI_R * 0.42, 1.302), Vector2(PAALI_R * 0.16, 1.312), Vector2(0.0, 1.3)])
	for q in prof:
		for i in n + 1:
			var a := TAU * (i % n) / n
			var k := kohina.get_noise_3d(cos(a), q.y * 1.4, sin(a)) * 0.045 + kohina.get_noise_3d(cos(a) * 4.0, q.y * 6.0, sin(a) * 4.0) * 0.02
			var r := maxf(q.x + k * minf(q.x / PAALI_R, 1.0), 0.0)
			st.set_color(Color(0.86, 0.78, 0.55).lerp(Color(0.72, 0.63, 0.41), clampf(0.4 + k * 9.0, 0.0, 1.0)))
			st.add_vertex(Vector3(sin(a) * r, maxf(q.y + (k * 0.5 if q.y > 1.2 else 0.0), 0.0), cos(a) * r))
	for j in prof.size() - 1:
		for i in n:
			var q := j * (n + 1) + i
			for r: int in [q, q + n + 1, q + 1, q + 1, q + n + 1, q + n + 2]:
				st.add_index(r)
	var alku := [prof.size() * (n + 1)]  # taulukossa: laskuri muuttuu lambdan sisällä
	# Narut: litteä nelikulmainen poikkileikkaus uran pohjalla. Nauha: 12 väriruutua hieman aaltoillen.
	var vyo := func(y0: Callable, puoli: float, sade: float, paksu: float, vari: Callable, osia: int) -> void:
		for i in osia:
			var kv: Array[Vector3] = []
			for e: int in [i, i + 1]:
				var a := TAU * e / osia
				var s := Vector3(sin(a), 0, cos(a))
				var y: float = y0.call(a)
				for o: Vector2 in [Vector2(sade, -puoli), Vector2(sade + paksu, -puoli * 0.8), Vector2(sade + paksu, puoli * 0.8), Vector2(sade, puoli)]:
					kv.append(s * o.x + Vector3(0, y + o.y, 0))
			var c: Color = vari.call(i)
			c.a = 0.0
			for t in 3:
				st.set_color(c)
				for r: int in [t, t + 1, t + 4, t + 4, t + 1, t + 5]:
					st.add_vertex(kv[r])
					st.add_index(alku[0])
					alku[0] += 1
	for y: float in narut:
		vyo.call(func(a: float) -> float: return y + 0.006 * sin(a * 2.0 + y * 9.0), 0.007, PAALI_R - 0.03, 0.032, func(_i: int) -> Color: return Color(0.2, 0.42, 0.6), 24)
	vyo.call(func(a: float) -> float: return 0.775 + 0.02 * sin(a * 3.0) + 0.012 * sin(a * 7.0), 0.055, PAALI_R - 0.01, 0.045, func(i: int) -> Color: return Color(0.82, 0.08, 0.08) if (i / 3) % 2 == 0 else Color(0.95, 0.95, 0.94), 36)
	st.generate_normals()
	return st.commit()


func _lisaa_paali(mesh: ArrayMesh, i: int, sivu: float, rng: RandomNumberGenerator) -> void:
	var p: Vector3 = maailma.kohta(i) + maailma.sivu(i) * sivu + maailma.suunta(i) * rng.randf_range(-0.12, 0.12)
	p.y = maailma.pinta(p, [float(i), sivu])[0]
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = _paali_mat
	mi.position = p
	mi.rotation.y = rng.randf() * TAU
	mi.visibility_range_end = 700.0
	add_child(mi)
	_paalit.append({"p": p, "i": i, "solmu": mi, "v": Vector3.ZERO, "irti": false})


## Nuotit reitistä: mutkat (luku 1 jyrkin … 6 loivin säteestä), hidasteet, harjat ja maali.
func _nuotita() -> void:
	var r: Array = maailma.r
	var i := 6
	while i < r.size() - 8:
		var c: float = maailma.kaarevuus(i)
		if absf(c) > 1.0 / 900.0:
			var j := i
			var s := signf(c)
			var kulma := 0.0
			var kmax := 0.0
			while j < r.size() - 8 and maailma.kaarevuus(j) * s > 1.0 / 1300.0:
				var cc := absf(maailma.kaarevuus(j))
				kulma += cc * maailma.step
				kmax = maxf(kmax, cc)
				j += 1
			if kulma > deg_to_rad(6.0):
				var sade := 1.0 / kmax
				var luku := 6
				for k: Array in [[34.0, 1], [55.0, 2], [90.0, 3], [160.0, 4], [330.0, 5]]:
					if sade < k[0]:
						luku = k[1]
						break
				var pitka: bool = (j - i) * maailma.step > 130.0
				var nimi := "Oikea" if s > 0.0 else "Vasen"
				nuotit.append({"i": i, "laji": "oikea" if s > 0.0 else "vasen", "luku": luku, "teksti": "%s %d%s" % [nimi, luku, " pitkä" if pitka else ""]})
			i = maxi(j, i + 1)
		else:
			i += 1
	for hd: Dictionary in hidasteet:
		if hd.laji == "kapeikko":
			nuotit.append({"i": hd.i, "laji": "kapeikko", "luku": 0, "teksti": "Kapeikko, keskeltä"})
		else:
			var ens := "oikealta" if hd.portit[0][1] > 0.0 else "vasemmalta"
			nuotit.append({"i": hd.i, "laji": "hidaste_" + ("o" if hd.portit[0][1] > 0.0 else "v"), "luku": 3 if hd.laji == "hidas" else 5,
				"teksti": "%s, %s" % ["Tiukka hidaste" if hd.laji == "hidas" else "Hidaste", ens]})
	nuotit.append({"i": r.size() - 26, "laji": "maali", "luku": 0, "teksti": "Maaliin! Ihme näkyy!"})
	nuotit.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.i < b.i)


## Tavoiteaika näytteittäin: nopeusraja kaarteista ja hidasteista, kiihdytys ja jarrutus (keskitason kuski Ladalla).
func _laske_tavoite() -> void:
	var n: int = maailma.r.size()
	var v := PackedFloat32Array()
	v.resize(n)
	for i in n:
		v[i] = minf(46.0, sqrt(7.6 / maxf(absf(maailma.kaarevuus(i)), 0.0001)))
	for hd: Dictionary in hidasteet:
		var raja: float = {"nopea": 21.5, "hidas": 14.0, "kapeikko": 38.0}[hd.laji]
		for k in range(hd.i - 1, hd.portit[-1][0] + 2):
			v[k] = minf(v[k], raja)
	v[0] = 0.0
	for i in range(1, n):
		var a := minf(5.2, 82000.0 / 1050.0 / maxf(v[i - 1], 5.0)) - 0.00042 * v[i - 1] * v[i - 1]
		v[i] = minf(v[i], sqrt(v[i - 1] * v[i - 1] + 2.0 * maxf(a, 0.05) * maailma.step))
	for i in range(n - 2, -1, -1):
		v[i] = minf(v[i], sqrt(v[i + 1] * v[i + 1] + 2.0 * 7.2 * maailma.step))
	_tavoite.resize(n)
	var t := 0.0
	for i in n:
		_tavoite[i] = t
		t += maailma.step / maxf(v[i], 3.0)


func _portti(i: int, teksti: String, col: Color) -> void:
	var n := Node3D.new()
	add_child(n)
	n.position = maailma.kohta(i)
	n.position.y = maailma.pinta(n.position, [float(i), 0.0])[0]
	var d: Vector3 = maailma.suunta(i)
	n.rotation.y = atan2(-d.x, -d.z)
	var hw: float = maailma.r[i][3] + 1.5
	for sg: float in [-1.0, 1.0]:
		B.mesh(n, B.cyl(0.12, 0.16, 5.4, 10), Vector3(sg * hw, 2.6, 0), Color(0.75, 0.76, 0.78))
		B.mesh(n, B.boxm(Vector3(0.9, 0.9, 0.9)), Vector3(sg * hw, 0.3, 0), Color(0.85, 0.72, 0.4))
	# Banderolli kankaana: levy ja teksti.
	B.mesh(n, B.boxm(Vector3(hw * 2.0, 1.15, 0.06)), Vector3(0, 4.75, 0), col)
	for z: float in [0.045, -0.045]:
		var l := B.label(n, teksti, Vector3(0, 4.75, z), 100, Color.WHITE)
		l.pixel_size = 0.0068
		var lev := ThemeDB.fallback_font.get_string_size(teksti, HORIZONTAL_ALIGNMENT_LEFT, -1, 100).x * 0.0068
		l.pixel_size *= minf(1.0, (hw * 2.0 - 0.5) / lev)
		l.outline_size = 0
		if z < 0.0:
			l.rotation.y = PI
	_liput.append(n)


func _tee_portit() -> void:
	_portti(7, "VAALA–JAALANKA-RALLI · LÄHTÖ", Color(0.75, 0.08, 0.1))
	_portti(maailma.r.size() - 26, "MAALI · JAALANGAN IHME", Color(0.08, 0.28, 0.62))
	for k in 2:
		var i: int = [1240, 2380][k]
		_valiajat.append([i, 0.0])
		_portti(i, "VÄLIAIKA %d · SIITARI · ZABUKI" % (k + 1), Color(0.95, 0.75, 0.08).darkened(0.25))


func _tee_yleiso() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	var kohdat := [[9, 1.0, 5], [12, -1.0, 4]]
	for k in hidasteet.size():
		if k % 3 == 0:
			kohdat.append([int(hidasteet[k].i) + 6, 1.0 if k % 2 == 0 else -1.0, 3])
	kohdat.append([maailma.r.size() - 28, -1.0, 4])
	for q: Array in kohdat:
		for n in int(q[2]):
			var i: int = q[0] + n / 2
			var sivu: float = float(q[1]) * (float(maailma.r[i][3]) + 5.2 + rng.randf_range(0.0, 1.8))
			var p: Vector3 = maailma.kohta(i) + maailma.sivu(i) * sivu + maailma.suunta(i) * (n * 1.1 + rng.randf_range(-0.3, 0.3))
			p.y = maailma.pinta(p, [float(i), sivu])[0]
			var nainen := rng.randf() < 0.4
			var c := Looks.make(self, {"model": "female" if nainen else "male", "shirt": Color.from_hsv(rng.randf(), 0.6, 0.7), "pants": Color(0.2, 0.24, 0.38),
				"shoes": Color(0.12, 0.1, 0.1), "shoe": "lenkkari", "hair": "Hair_Long" if nainen else "Hair_SimpleParted",
				"hair_color": Color(rng.randf_range(0.2, 0.7), rng.randf_range(0.15, 0.5), 0.15), "height": rng.randf_range(1.62, 1.85), "belly": rng.randf_range(0.0, 0.6)})
			c.position = p
			var kohti: Vector3 = maailma.kohta(i - 8) - p
			c.rotation.y = B.yaw_to(Vector3(kohti.x, 0, kohti.z).normalized())
			c.play(["Idle", "Idle_Talking", "Dance"][rng.randi() % 3], 0.0)
			for mi in c.find_children("*", "GeometryInstance3D", true, false):
				(mi as GeometryInstance3D).visibility_range_end = 260.0


## Hirvi tielle kerran tai kahdesti: seisoo pientareella ja lähtee yli, kun auto lähestyy.
func _tee_elaimet() -> void:
	var rng := RandomNumberGenerator.new()
	rng.randomize()
	for k in 2:
		if hidasteet.size() < 8:
			return
		var hd: Dictionary = hidasteet[rng.randi_range(2, 6) + k * 6 if hidasteet.size() > 13 else 2 + k * 3]
		var i: int = hd.i + 95
		if i > maailma.r.size() - 200:
			continue
		var sg := 1.0 if rng.randf() < 0.5 else -1.0
		var n: Node3D = Riista.luo("hirvi")
		add_child(n)
		_elaimet.append({"i": i, "solmu": n, "sg": sg, "x": sg * 13.0, "tila": "odottaa"})
		_elain_paikka(_elaimet[-1])
		maailma.kyltti(i - 60, 1.0, "HIRVIÄ", Color(1.0, 0.8, 0.05), Color(0.05, 0.05, 0.05), 0.5, 1.9)


func _elain_paikka(e: Dictionary) -> void:
	var p: Vector3 = maailma.kohta(e.i) + maailma.sivu(e.i) * float(e.x)
	p.y = maailma.pinta(p, [float(e.i), e.x])[0]
	e.solmu.position = p
	var d: Vector3 = maailma.sivu(e.i) * -float(e.sg)
	e.solmu.rotation.y = atan2(-d.x, -d.z)


# --- Auto ------------------------------------------------------------------------------------------------------------

func _vaihda_auto(k: int) -> void:
	auto_i = posmod(k, AUTOT.size())
	_auto = AUTOT[auto_i]
	if _malli != null:
		_malli.queue_free()
	_malli = Node3D.new()
	add_child(_malli)
	_korin = Node3D.new()
	_malli.add_child(_korin)
	_pyorat = []
	Vehicles.ilman_rattia = true
	for p: Node3D in Vehicles.henkiloauto(_korin, _auto.malli, _auto.vari, ["LAA-160", "TUR-240", "SAA-900"][auto_i]):
		_pyorat.append({"solmu": p, "etu": p.position.z < 0.0, "y": p.position.y, "kulma": 0.0, "kanta": p.basis})
	Vehicles.ilman_rattia = false
	var tu: Dictionary = Vehicles.tuunaa(_korin, _auto.malli, [1, 3, 4][auto_i])
	_kaiuttimet = tu.kaiuttimet
	_nauha = tu.nauha
	var pel := Looks.player().duplicate()
	_kuski = Vehicles.kuski(_korin, _auto.malli, pel)
	_santtu = Looks.make(_korin, load("res://scripts/mokki.gd").SANTTU_LOOK)
	_santtu.play("Sitting_Idle", 0.0)
	Vehicles.istuta(_santtu, _auto.malli, "etu")
	_tee_hytti()
	_paikoilleen(4, 1.7)
	_kamera(0.0, true)


## Ohjaamon lisäosat: jälkiasennettu autostereo rullaavalla näytöllä kojelaudan päällä.
func _tee_hytti() -> void:
	_hytti = Node3D.new()
	_korin.add_child(_hytti)
	var m: Dictionary = Vehicles.TUUNAUS_MITAT[_auto.malli]
	var ist: Dictionary = Vehicles.ISTUIMET[_auto.malli]
	var rat: Vector3 = ist.ratti
	rat.y = maxf(rat.y, float(m.belt) + 0.065)  # Volvon vyölinja on korkealla: ratti kojelaudan yläpuolelle
	# Autostereo: soivan biisin nimi kojelaudan päällä kuljettajan ja kartanlukijan välissä.
	var koje := Node3D.new()
	_hytti.add_child(koje)
	koje.position = Vector3(0.0, rat.y + 0.12, rat.z - 0.2)
	koje.rotation = Vector3(deg_to_rad(-14.0), deg_to_rad(-16.0), 0)
	B.mesh(koje, B.boxm(Vector3(0.27, 0.115, 0.05)), Vector3.ZERO, Color(0.09, 0.09, 0.1))
	B.mesh(koje, B.boxm(Vector3(0.05, 0.12, 0.04)), Vector3(0, -0.1, -0.02), Color(0.09, 0.09, 0.1))
	B.mesh(koje, B.boxm(Vector3(0.24, 0.085, 0.006)), Vector3(0, 0, 0.026), Color.BLACK).material_override = B.unshaded(Color(0.13, 0.03, 0.02))
	_naytto = B.label(koje, "0:00,0", Vector3(0, 0, 0.032), 48, Color(1.0, 0.42, 0.22))
	_naytto.pixel_size = 0.00092
	_naytto.outline_size = 0
	_naytto.shaded = false
	_tee_ratti(rat)


## Kääntyvä ralliratti ja kuljettajan hanskat ja hihat: ohjaamokuvassa koko hahmo on piilossa (pää, parta), kädet ovat ratin mukana.
func _tee_ratti(rat: Vector3) -> void:
	_ratti = Node3D.new()
	_hytti_ratti = Node3D.new()
	_korin.add_child(_hytti_ratti)
	_hytti_ratti.position = rat + Vector3(0, 0.03, 0.01)
	_hytti_ratti.rotation.x = deg_to_rad(-26.0)  # kehän taso kuljettajaa kohti (+Z)
	_hytti_ratti.add_child(_ratti)
	var musta := Color(0.06, 0.06, 0.065)
	var ring := TorusMesh.new()
	ring.inner_radius = 0.162
	ring.outer_radius = 0.196
	ring.rings = 40
	ring.ring_segments = 12
	B.mesh(_ratti, ring, Vector3.ZERO, musta, Vector3(90, 0, 0))
	B.mesh(_ratti, B.boxm(Vector3(0.026, 0.037, 0.037)), Vector3(0, 0.179, 0), Color(0.95, 0.75, 0.1))  # keltainen keskimerkki
	for a: float in [0.0, 180.0, 270.0]:
		var d := Vector3(cos(deg_to_rad(a)), sin(deg_to_rad(a)), 0)
		B.mesh(_ratti, B.boxm(Vector3(0.15, 0.03, 0.008)), d * 0.095, Color(0.35, 0.35, 0.37), Vector3(0, 0, a))
	B.mesh(_ratti, B.cyl(0.045, 0.05, 0.04, 20), Vector3(0, 0, 0.008), Color(0.12, 0.12, 0.13), Vector3(90, 0, 0))
	_kadet = []
	var hiha: Color = Looks.player().get("shirt", Color(0.1, 0.25, 0.65))
	for sg: float in [-1.0, 1.0]:
		var k := Node3D.new()
		_ratti.add_child(k)
		k.position = Vector3(sg * 0.176, 0.045, 0)
		var hanska := Color(0.13, 0.13, 0.15)
		B.mesh(k, B.capsule(0.03, 0.105), Vector3(sg * 0.012, 0, 0.012), hanska, Vector3(0, 0, -sg * 14))  # kämmen kehän päällä
		for f in 4:
			B.mesh(k, B.capsule(0.0105, 0.055), Vector3(-sg * 0.012, 0.036 - f * 0.022, 0.026), hanska.lightened(0.05), Vector3(0, 0, 90))
		B.mesh(k, B.capsule(0.0125, 0.062), Vector3(-sg * 0.004, 0.05, 0.03), hanska.lightened(0.05), Vector3(0, 0, sg * 38))
		var kv := Node3D.new()  # kyynärvarsi: _sovita_kadet kääntää sen kyynärpäätä kohti
		_hytti_ratti.add_child(kv)
		B.mesh(kv, B.cyl(0.034, 0.05, 0.27, 14), Vector3(0, 0, 0.17), hiha, Vector3(-90, 0, 0))
		B.mesh(kv, B.cyl(0.037, 0.037, 0.035, 14), Vector3(0, 0, 0.045), Color(0.93, 0.93, 0.93), Vector3(-90, 0, 0))
		B.mesh(kv, B.boxm(Vector3(0.012, 0.004, 0.24)), Vector3(sg * 0.01, 0.044, 0.18), Color(0.93, 0.93, 0.93), Vector3(-3, 0, 0))
		_kadet.append([k, kv, sg])


## Ratti ohjauksen mukaan (enintään 100°) ja kyynärvarret kädestä kiinteää kyynärpäätä kohti.
func _sovita_kadet() -> void:
	if _ratti == null:
		return
	_ratti.rotation.z = clampf(-ohjaus * 3.4, -1.75, 1.75)
	for q: Array in _kadet:
		var p: Vector3 = _ratti.transform * ((q[0] as Node3D).position + Vector3(float(q[2]) * 0.02, -0.01, 0.02))
		var kyy := Vector3(float(q[2]) * 0.27, -0.24, 0.3)
		(q[1] as Node3D).transform = Transform3D(Basis.looking_at(p - kyy, Vector3.UP), p)


func _paikoilleen(i: int, siv := 0.0) -> void:
	pos = maailma.kohta(i) + maailma.sivu(i) * siv
	rk = [float(i), siv]
	pos.y = maailma.pinta(pos, rk)[0]
	var d: Vector3 = maailma.suunta(i)
	yaw = atan2(-d.x, -d.z)
	u = 0.0
	w = 0.0
	kn = 0.0
	vy = 0.0
	ilmassa = false
	ohjaus = 0.0
	_sovita(0.0)


func _eteen() -> Vector3:
	return Vector3(-sin(yaw), 0, -cos(yaw))


func _oikealle() -> Vector3:
	return Vector3(cos(yaw), 0, -sin(yaw))


## Yksi fysiikka-askel. k = kaasu 0..1, j = jarru 0..1, o = ohjaus -1..1 (+ oikealle), kj = käsijarru.
func _aja(dt: float, k: float, j: float, o: float, kj: bool) -> void:
	var a: float = _auto.a
	var b: float = _auto.b
	var l := a + b
	var m: float = _auto.m
	rk = maailma.reitilla(pos, int(rk[0]), 12)
	var pt: Array = maailma.pinta(pos, rk)
	laji = pt[1]
	var v := sqrt(u * u + w * w)
	# Ohjauskulma pienenee vauhdissa; vastaohjaus auttaa liu'ussa.
	var kmax := deg_to_rad(lerpf(33.0, 4.6, clampf(v / 44.0, 0.0, 1.0) ** 0.62))
	var tav := clampf(o, -1.0, 1.0) * kmax
	if v > 6.0 and u > 0.0:
		tav += clampf(atan2(w, maxf(u, 1.0)) * 0.55, -0.35, 0.35)
	ohjaus = move_toward(ohjaus, tav, dt * lerpf(3.4, 1.5, clampf(v / 40.0, 0.0, 1.0)))
	if not ilmassa:
		var mu: float = PIDOT[laji] * float(_auto.pito) * (1.0 - 0.12 * vauriot)
		var teho: float = float(_auto.teho) * (1.0 - 0.3 * vauriot)
		# Painonsiirto edellisen kiihtyvyyden mukaan (arvio kaasusta ja jarrusta).
		var siirto := clampf(k * 0.07 - j * 0.16, -0.16, 0.07)
		var nf := m * G * (b / l - siirto)
		var nr := m * G * (a / l + siirto)
		var fx := 0.0
		if k > 0.0:
			fx = k * minf(teho / maxf(absf(u), 5.0), m * 6.6) * (1.0 if u < float(_auto.max) else 0.0)
		var taakse := j > 0.0 and u < 0.6 and k <= 0.0
		var ff: float = fx * float(_auto.etu)
		var fr: float = fx * (1.0 - float(_auto.etu))
		# Veto jättää sivupidolle varaa (kaasujalka tuntee luiston): näppäinkaasu on aina pohjassa, eikä perä saa karata siitä heti.
		var vara := 0.8 - clampf(absf(atan2(w - b * kn, maxf(absf(u), 3.0))) * 2.4 + absf(ohjaus) * 0.45, 0.0, 0.55)
		ff = minf(ff, mu * nf * vara)
		fr = minf(fr, mu * nr * vara)
		if taakse:
			ff = -j * m * 2.6 * (1.0 if u > -8.0 else 0.0)
		elif j > 0.0:
			ff -= signf(u) * j * mu * nf * 0.98
			fr -= signf(u) * j * mu * nr * 0.72
		if kj:
			fr = -signf(u) * mu * nr * 0.75 if absf(u) > 0.5 else 0.0
		ff = clampf(ff, -mu * nf, mu * nf)
		fr = clampf(fr, -mu * nr, mu * nr)
		var vast := signf(u) * minf(absf(u) * 3.0, 1.0) * m * G * float(VASTUS[laji]) + 0.42 * u * absf(u)
		if v > 2.5:
			var af := atan2(w + a * kn, absf(u)) - ohjaus * signf(u)
			var ar := atan2(w - b * kn, absf(u))
			var yf := -mu * nf * sin(1.35 * atan(9.5 * af)) * sqrt(maxf(1.0 - (ff / (mu * nf + 1.0)) ** 2, 0.08))
			var yr := -mu * nr * sin(1.35 * atan(11.5 * ar)) * sqrt(maxf(1.0 - (fr / (mu * nr + 1.0)) ** 2, 0.08)) * (0.42 if kj else 1.0)
			var ax := (ff * cos(ohjaus) - yf * sin(ohjaus) + fr - vast) / m + w * kn * -1.0 * -1.0
			var ay := (yf * cos(ohjaus) + ff * sin(ohjaus) + yr) / m - u * kn
			kn += (a * (yf * cos(ohjaus) + ff * sin(ohjaus)) - b * yr) / (m * 1.75) * dt
			u += ax * dt
			w += ay * dt
			kn *= 1.0 - 1.3 * dt
		else:
			u += (ff + fr - vast) / m * dt
			if absf(u) < 0.12 and k <= 0.0 and not taakse:
				u = 0.0
			w = move_toward(w, 0.0, 12.0 * dt)
			kn = u * tan(ohjaus) / l
	yaw -= kn * dt
	var nop := _eteen() * u + _oikealle() * w
	var ennen: float = pt[0]
	pos += nop * dt
	# Pystysuunta: pinnan mukana tai ilmassa, kun pinta karkaa alta.
	rk = maailma.reitilla(pos, int(rk[0]), 12)
	var maa: float = maailma.pinta(pos, rk)[0]
	if ilmassa:
		vy -= G * dt
		pos.y += vy * dt
		hyppy += dt
		if pos.y <= maa:
			var isku := maxf(-vy - 1.0, 0.0)
			pos.y = maa
			ilmassa = false
			vy = 0.0
			if hyppy > 0.12:
				Sfx.play("bike_fall", clampf(-22.0 + isku * 4.0, -22.0, -4.0), 0.55)
				_tarina.y = -minf(isku * 0.05, 0.2)
			hyppy = 0.0
	else:
		var nousu := (maa - ennen) / dt
		if vy - G * dt > nousu + 0.7 and pos.y > maa + 0.0 and v > 12.0:
			ilmassa = true
			vy -= G * dt
			pos.y += vy * dt
		else:
			vy = lerpf(vy, nousu, minf(dt * 14.0, 1.0))
			pos.y = maa
	_tormaykset(dt)
	huippu = maxf(huippu, v)


func _tormaykset(dt: float) -> void:
	var ete := _eteen()
	# Paalit: kevyitä mutta hidastavat; irronnut paali lentää.
	for q: Dictionary in _paalit:
		if absi(int(q.i) - int(rk[0])) > 6:
			continue
		if q.irti:
			continue
		var d: Vector3 = q.p - pos
		var pit := clampf(d.dot(ete), -1.75, 1.75)
		var lah := pos + ete * pit
		var e := Vector2(q.p.x - lah.x, q.p.z - lah.z)
		if e.length() < PAALI_R + 0.8:
			var v := sqrt(u * u + w * w)
			q.irti = true
			q.v = ete * u * 0.75 + Vector3(e.x, 0, e.y).normalized() * (2.0 + v * 0.15) + Vector3(0, 1.0 + v * 0.1, 0)
			u *= 0.84
			w += _oikealle().dot(Vector3(e.x, 0, e.y).normalized()) * -1.2
			kn += (1.0 if pit > 0.0 else -1.0) * _oikealle().dot(Vector3(e.x, 0, e.y).normalized()) * -0.12
			osumat += 1
			if _vaihe == "ajo":
				if osumat % 3 == 1:
					_puhu(SANTTU_OSUMA.pick_random())
			vauriot = minf(vauriot + v * 0.0012, 1.0)
			Sfx.play("bike_fall", -8.0, 0.6)
			_tarina += Vector3(0, 0.03, 0.05)
	# Timon ja Teron Civic: kyljet kolisevat ja autot työntyvät erilleen.
	if vastus != null and _vaihe in ["ajo", "maali"]:
		var os: Array = vastus.osuma(pos, ete, _oikealle(), u)
		if not os.is_empty():
			pos += _oikealle() * float(os[0])
			u = os[1]
			if _t > _kolina_t:
				_kolina_t = _t + 0.7
				Sfx.play("bike_fall", -7.0, 0.55)
				vauriot = minf(vauriot + 0.01 + float(os[2]) * 0.002, 1.0)
				_tarina += Vector3(0.03 * signf(float(os[0])), 0.02, 0)
				_sano(["Timo: \"Varo maalia!\"", "Tero: \"Valtio maksaa!\"", "Timo: \"Se oli ovi!\""].pick_random(), 1.6)
	# Hirvet.
	for e: Dictionary in _elaimet:
		if e.tila != "poissa" and Vector2(e.solmu.position.x - pos.x, e.solmu.position.z - pos.z).length() < 1.9:
			e.tila = "poissa"
			_kolari(0.55, "Hirvi säikähti ja sinä myös!")
	if laji == 0 and absf(rk[1]) < float(maailma.r[int(rk[0])][3]) - 1.0:
		return
	# Puut ja talot oman kartan puolella; Vaalassa törmäyskappaleet säteillä.
	if maailma.vaalassa(pos.x, pos.z, 0.0):
		_vaala_tormays(dt)
		return
	for q: Array in maailma.puut(pos, 4.0):
		var d := Vector3(q[0] - pos.x, 0, q[1] - pos.z)
		var pit := clampf(d.dot(ete), -1.8, 1.8)
		var e := d - ete * pit
		var sade := 0.8 + clampf(float(q[2]) * 0.011, 0.05, 0.22)
		if e.length() < sade:
			_osuma(-e.normalized() if e.length() > 0.01 else -ete * signf(pit), sade - e.length(), pit)
			return
	for o: Array in maailma.talot:
		var c: Vector2 = o[0]
		if absf(c.x - pos.x) > 40.0 or absf(c.y - pos.z) > 40.0:
			continue
		var q := Vector2(pos.x, pos.z) - c
		var lu: Vector2 = o[1]
		var x := q.dot(lu)
		var y := q.dot(lu.orthogonal())
		var dx: float = float(o[2]) + 1.0 - absf(x)
		var dy: float = float(o[3]) + 1.0 - absf(y)
		if dx > 0.0 and dy > 0.0:
			var nn := lu * signf(x) if dx < dy else lu.orthogonal() * signf(y)
			_osuma(Vector3(nn.x, 0, nn.y), minf(dx, dy), 1.0)
			return


## Kiinteä este: työntö ulos, kimmoke normaalia vastaan ja vauriot.
func _osuma(n: Vector3, syvyys: float, pit: float) -> void:
	pos += n * syvyys
	var v := _eteen() * u + _oikealle() * w
	var vn := v.dot(n)
	if vn >= 0.0:
		return
	v -= n * vn * 1.25
	u = v.dot(_eteen()) * 0.94
	w = v.dot(_oikealle()) * 0.94
	kn += _oikealle().dot(n) * signf(pit) * minf(-vn, 12.0) * 0.09
	if -vn > 15.0:
		_kolari(minf(-vn / 40.0, 0.7), "Kolari! Talkooväki työntää auton tielle.")
	elif -vn > 2.0:
		vauriot = minf(vauriot - vn * 0.008, 1.0)
		Sfx.play("bike_fall", clampf(-20.0 - vn, -20.0, -3.0), 0.5)
		_tarina += Vector3(0, 0.04, 0.08)


func _vaala_tormays(_dt: float) -> void:
	var ss := get_world_3d().direct_space_state
	var v := _eteen() * u + _oikealle() * w
	if v.length() < 0.5:
		return
	for sivu: float in [-0.75, 0.0, 0.75]:
		var a := pos + _oikealle() * sivu + Vector3(0, 0.75, 0)
		var suunta := _eteen() * signf(u if absf(u) > 0.2 else 1.0)
		var q := PhysicsRayQueryParameters3D.create(to_global(a), to_global(a + suunta * 2.3))
		var osu := ss.intersect_ray(q)
		if not osu.is_empty() and absf((osu.normal as Vector3).y) < 0.5:
			var n := (global_transform.basis.inverse() * (osu.normal as Vector3))
			n.y = 0.0
			_osuma(n.normalized(), 0.05, 1.0)
			return


func _kolari(vahinko: float, teksti: String) -> void:
	vauriot = minf(vauriot + vahinko * 0.6, 1.0)
	Sfx.play("bike_fall", -2.0, 0.4)
	_palauta(teksti, 4.5)


## Tielle takaisin: auto seisoo hetken keskelle tietä muutama metri eteenpäin, ei paalien päälle.
func _palauta(teksti: String, s: float) -> void:
	palautuksia += 1
	_seiso = s
	var i := clampi(int(rk[0]) + 1, 1, maailma.r.size() - 30)
	for hd: Dictionary in hidasteet:
		if i > int(hd.i) - 6 and i < int(hd.portit[-1][0]) + 3:
			i = int(hd.portit[-1][0]) + 4
	_paikoilleen(i)
	_ulkona_t = 0.0
	_seis_t = 0.0
	_sano(teksti, 2.6)


# --- Kulku -----------------------------------------------------------------------------------------------------------

func _process(delta: float) -> void:
	_t += delta
	_viesti_t = maxf(_viesti_t - delta, 0.0)
	_ui.queue_redraw()
	if not _vaihe in ["lataus", "valmis"]:
		_jumputa(delta)
	match _vaihe:
		"lataus", "valmis":
			return
		"valinta":
			_valinta(delta)
		"lahto":
			_lahto(delta)
		"ajo", "maali":
			_ajo(delta)
	_liikuta_paalit(delta)
	if _vaihe != "valmis":
		_kamera(delta)
		_aanet(delta)


func _valinta(_delta: float) -> void:
	_keys.set_text("%s vaihda auto · %s lähtöön · %s peru" % [Settings.pair("left", "right"), Settings.cap("interact"), Settings.cap("mount", "Esc")])
	if Input.is_action_just_pressed("left"):
		_vaihda_auto(auto_i - 1)
	elif Input.is_action_just_pressed("right"):
		_vaihda_auto(auto_i + 1)
	elif _t > 0.4 and (Input.is_action_just_pressed("interact") or autopilotti):
		_vaihe = "lahto"
		_t = 0.0
		_kam = 0
		_moottori.play()
		_puhu(SANTTU_ALKU.pick_random())
	elif Input.is_action_just_pressed("mount") or Input.is_key_pressed(KEY_ESCAPE):
		_vaihe = "valmis"
		finished.emit({})


func _lahto(_delta: float) -> void:
	_keys.set_text("%s kaasu ja jarru · %s ohjaus · %s käsijarru · %s kamera" % [Settings.pair("forward", "back"), Settings.pair("left", "right"), Settings.cap("jump"), Settings.cap("camera")])
	var s := int(_t / 0.9)
	if s != _valo and s <= 4:
		_valo = s
		if s in [1, 2, 3]:
			Sfx.play("bell", -14.0, 1.6)
		elif s == 4:
			Sfx.play("whoosh", -8.0, 1.2)
			_vaihe = "ajo"
			_t = 0.0
			_sano("NYT!", 1.0)


func _syote() -> Array:
	if autopilotti:
		return _botti()
	var o := Input.get_axis("left", "right")
	if drunk > 0.1:
		o = clampf(o + sin(_t * 1.7) * drunk * 0.35 + sin(_t * 0.6) * drunk * 0.25, -1.0, 1.0)
	return [Input.get_action_strength("forward"), Input.get_action_strength("back"), o, Input.is_action_pressed("jump")]


## Botti: kohti pistettä edessä (hidasteissa portin aukkoon), nopeus tavoiteajan nopeusprofiilista.
func _botti() -> Array:
	var i := int(rk[0])
	var n: int = maailma.r.size()
	var ete := 2 + int(u * 0.42 / maailma.step)
	var kohde_i := mini(i + ete, n - 1)
	var siv := 0.0
	for hd: Dictionary in hidasteet:
		if hd.i - 22 > i or int(hd.portit[-1][0]) + 6 < i:
			continue
		for g in hd.portit.size():
			var gp: Array = hd.portit[g]
			if gp[0] >= i:
				var ed: float = hd.portit[g - 1][1] if g > 0 else 0.0
				var lahto: int = hd.portit[g - 1][0] if g > 0 else int(gp[0]) - 18
				siv = lerpf(ed, gp[1], smoothstep(0.1, 0.85, float(kohde_i - lahto) / maxf(gp[0] - lahto, 1.0)))
				break
	var p: Vector3 = maailma.kohta(kohde_i) + maailma.sivu(kohde_i) * siv
	var d := p - pos
	var kulma := atan2(d.dot(_oikealle()), maxf(d.dot(_eteen()), 0.5))
	var a := mini(i + 1, n - 2)
	var tv: float = maailma.step / maxf(_tavoite[a + 1] - _tavoite[a], 0.01) * botti_taso
	var v := sqrt(u * u + w * w)
	return [1.0 if v < tv else 0.0, clampf((v - tv - 0.8) * 0.4, 0.0, 1.0), clampf(kulma * 6.5 * (1.0 + v * 0.03), -1.0, 1.0), false]


func _ajo(delta: float) -> void:
	if _maali_kuva > 0.0:  # auto on jo parkissa Ihmeen pihassa
		_maali_kulku(delta)
		return
	var s := _syote()
	if _seiso > 0.0:
		_seiso -= delta
		s = [0.0, 1.0, 0.0, false]
		u = 0.0
	if _vaihe == "maali":
		s = [0.0, 1.0 if u > 0.6 else 0.0, clampf(-rk[1] * 0.2, -0.3, 0.3), false]
	_acc = minf(_acc + delta, 0.25)
	while _acc >= DT:
		_acc -= DT
		_aja(DT, s[0], s[1], s[2], s[3])
		if _vaihe == "valmis":
			return
	_sovita(delta)
	_elaimet_kulku(delta)
	vastus.aja(delta)
	if _vaihe == "maali":
		_maali_kulku(delta)
		return
	aika += delta
	if Input.is_action_just_pressed("camera"):
		_kam = (_kam + 1) % 3
	if Input.is_key_pressed(KEY_ESCAPE) or (Input.is_action_just_pressed("mount") and not autopilotti):
		_vaihe = "valmis"
		finished.emit({"keskeytti": true})
		return
	var i := int(rk[0])
	# Ulkona tai jumissa.
	var hw: float = maailma.r[i][3]
	_ulkona_t = _ulkona_t + delta if absf(rk[1]) > hw + 9.0 else 0.0
	_seis_t = _seis_t + delta if absf(u) < 1.0 and (s[0] > 0.0 or s[1] > 0.0) else 0.0
	_keys.set_text("%s takaisin tielle" % Settings.cap("interact") if _ulkona_t > 0.8 or _seis_t > 1.2 else "")
	if (_ulkona_t > 0.8 or _seis_t > 1.2) and Input.is_action_just_pressed("interact") or _ulkona_t > 7.0 or _seis_t > 5.0 or laji == 4:
		_puhu(SANTTU_ULOS.pick_random())
		_palauta("Takaisin tielle", PALAUTUS)
	_lue_nuotit()
	_johdon_vaihto()
	for q: Array in _valiajat:
		if q[1] == 0.0 and i >= int(q[0]):
			q[1] = aika + sakko
			_sano("VÄLIAIKA %s (%s)" % [_aika(q[1]), _ero_teksti()], 3.0)
			Sfx.play("bell", -10.0, 1.2)
	if i >= maailma.r.size() - 26:
		_maaliin()


## Nuotti luetaan ääneen vauhdin mukaan noin neljä sekuntia ennen kohtaa.
func _lue_nuotit() -> void:
	while _nuotti_i < nuotit.size():
		var n: Dictionary = nuotit[_nuotti_i]
		var m: float = (n.i - rk[0]) * maailma.step
		if m < -10.0:
			_nuotti_i += 1
			continue
		if m < 45.0 + absf(u) * 3.6 and not n.get("luettu", false):
			n.luettu = true
			_puhu(_luvut(n.teksti))
		if m < 0.0:
			_nuotti_i += 1
			continue
		return


## Nuotin luku sanana: puheäänitteet on tehty sanoista (assets/aanet/santtu).
static func _luvut(t: String) -> String:
	for k in 6:
		t = t.replace(str(k + 1), ["yksi", "kaksi", "kolme", "neljä", "viisi", "kuusi"][k])
	return t


func _puhu(t: String) -> void:
	Sfx.speak("santtu", t, _santtu)


func _sano(t: String, s: float) -> void:
	_viesti = t
	_viesti_t = s


func _elaimet_kulku(delta: float) -> void:
	for e: Dictionary in _elaimet:
		var m: float = (e.i - rk[0]) * maailma.step
		if e.tila == "odottaa" and m < 60.0 + u * 2.4 and m > 0.0:
			e.tila = "yli"
		if e.tila == "yli":
			e.x = float(e.x) - float(e.sg) * 5.2 * delta
			_elain_paikka(e)
			Riista.liiku(e.solmu, "hirvi", "flee", _t, false)
			if absf(e.x) > 26.0 and signf(e.x) != signf(e.sg):
				e.tila = "poissa"
				e.solmu.visible = false


func _maaliin() -> void:
	_vaihe = "maali"
	_t = 0.0
	var oma := aika + sakko
	var lista := []
	# Civicin aika: jo maalissa, tai jäljellä oleva matka sen omalla vauhdilla.
	var tav: float = _tavoite[maailma.r.size() - 26]
	var hanen: float = vastus.maalissa if vastus.maalissa > 0.0 else aika + maxf((tav - _tavoite[int(vastus.s)]) / Vastus.PERUS, 0.1)
	lista.append(["Timo ja Tero", "Honda Civic", hanen, false])
	lista.append(["Sinä ja Santtu", _auto.nimi, oma, true])
	lista.sort_custom(func(a: Array, b: Array) -> bool: return a[2] < b[2])
	var sija := 1
	for k in lista.size():
		if lista[k][3]:
			sija = k + 1
	_tulos = {"aika": oma, "ajo": aika, "sakko": sakko, "sija": sija, "lista": lista, "auto": _auto.nimi, "huippu": huippu * 3.6, "paalit": osumat,
		"ennatys": paras <= 0.0 or oma < paras, "palautuksia": palautuksia}
	Sfx.play("aplodit", -4.0)
	_puhu("Maalissa! Muikkuja ja perunamuusia!" if sija == 1 else "Maalissa. Auto on ainakin melkein ehjä.")


## Maalin jälkeen auto rullaa, sitten kuva Ihmeen pihasta: auto parkissa ravintolan edessä ja tulokset.
func _maali_kulku(delta: float) -> void:
	_keys.set_text("" if _t < 3.0 else "%s jatka" % Settings.cap("interact"))
	if _t > MAALI_JALKEEN and _maali_kuva == 0.0:
		_maali_kuva = 0.001
		u = 0.0
		w = 0.0
		kn = 0.0
		var ih: Node3D = maailma.ihme_solmu
		var p: Vector3 = ih.position + ih.basis * Vector3(1.0, 0, 32.0)
		p.y = maailma._oma_h(p.x, p.z) + 0.1
		_malli.position = p
		_malli.rotation = Vector3(0, ih.rotation.y + deg_to_rad(62.0), 0)
		_korin.rotation = Vector3.ZERO
		_nayta_hytti(false)
	if _maali_kuva > 0.0:
		_maali_kuva += delta
	if (_t > 3.4 and Input.is_action_just_pressed("interact")) or (autopilotti and _t > 6.0) or _t > 40.0:
		_vaihe = "valmis"
		finished.emit(_tulos)


func _liikuta_paalit(delta: float) -> void:
	for q: Dictionary in _paalit:
		if not q.irti or q.v == Vector3.ZERO:
			continue
		q.v.y -= G * delta
		q.p += q.v * delta
		var y: float = maailma.pinta(q.p, maailma.reitilla(q.p, q.i, 16))[0] + PAALI_R * 0.9
		if q.p.y < y:
			q.p.y = y
			q.v.y = absf(q.v.y) * 0.3 if absf(q.v.y) > 1.5 else 0.0
			q.v.x *= 1.0 - 1.6 * delta
			q.v.z *= 1.0 - 1.6 * delta
			if Vector2(q.v.x, q.v.z).length() < 0.4:
				q.v = Vector3.ZERO
		var s: Node3D = q.solmu
		s.position = q.p - s.basis.y * 0.65
		var ax := Vector3(q.v.z, 0, -q.v.x)
		if ax.length() > 0.2:
			s.rotate(ax.normalized(), ax.length() / PAALI_R * delta * 0.7)


# --- Automankka ------------------------------------------------------------------------------------------------------

## Timon biisit (oulujarvibiisit.gd) stereoista: basso korostettuna ja puristettuna omalla väylällä. Ulkokameroilla ääni kuuluu
## korin läpi. Civicin kaiuttimista kuuluu ulos lähinnä jumputus. Kartiot pumppaavat ja kuva tärähtää basson tahtiin.
const VAYLA := "Automankka"
const VAYLA_C := "Automankka Civic"
var _soitin: AudioStreamPlayer
var _biisi := 1
var _soi_t := 0.0
var _soi_nimi_t := 0.0
var _kaiuttimet: Array = []
var _nauha: Node3D  # tuulilasin tekstinauha: ohjaamosta katsottuna piilossa, ettei se peitä tietä
var _basso := 0.0
var _kolina_t := 0.0


static func _vayla(nimi: String, basso_db: float, katto_hz: float) -> int:
	var i := AudioServer.get_bus_index(nimi)
	if i >= 0:
		return i
	AudioServer.add_bus()
	i = AudioServer.bus_count - 1
	AudioServer.set_bus_name(i, nimi)
	AudioServer.set_bus_send(i, "Music" if AudioServer.get_bus_index("Music") >= 0 else "Master")
	var ls := AudioEffectLowShelfFilter.new()
	ls.cutoff_hz = 120.0
	ls.gain = db_to_linear(basso_db)
	var lp := AudioEffectLowPassFilter.new()
	lp.cutoff_hz = katto_hz
	var lim := AudioEffectHardLimiter.new()
	lim.pre_gain_db = 4.0
	lim.ceiling_db = -1.0
	for e: AudioEffect in [ls, lp, lim, AudioEffectSpectrumAnalyzer.new()]:
		AudioServer.add_bus_effect(i, e)
	return i


func _musiikki_alkuun() -> void:
	_vayla(VAYLA, 9.0, 18000.0)
	_vayla(VAYLA_C, 14.0, 260.0)
	_soitin = AudioStreamPlayer.new()
	_soitin.bus = VAYLA
	_soitin.volume_db = -9.0
	_soitin.finished.connect(func() -> void: _soita(_biisi + 1))
	add_child(_soitin)
	vastus.musiikki.bus = VAYLA_C
	vastus.musiikki.finished.connect(func() -> void: vastus.musiikki.play())
	_soita(1)


func _soita(k: int) -> void:
	_biisi = posmod(k, Biisit.SONGS.size())
	_soi_nimi_t = 4.0
	_soi_t = 0.0
	if ResourceLoader.exists(Biisit.SONGS[_biisi].file):
		_soitin.stream = load(Biisit.SONGS[_biisi].file)
		_soitin.play()
	var toinen: String = Biisit.SONGS[posmod(_biisi + 1, Biisit.SONGS.size())].file  # Civicissä soi toinen
	if ResourceLoader.exists(toinen):
		vastus.musiikki.stream = load(toinen)
		vastus.musiikki.play()


func _biisi_nimi() -> String:
	return Biisit.SONGS[_biisi].title


func _jumputa(delta: float) -> void:
	_soi_t += delta
	_soi_nimi_t = maxf(_soi_nimi_t - delta, 0.0)
	if _soitin == null:
		return
	if Input.is_action_just_pressed("bell") and not autopilotti:
		_soita(_biisi + 1)
		Sfx.nappi("valinta")
	var bi := AudioServer.get_bus_index(VAYLA)
	(AudioServer.get_bus_effect(bi, 1) as AudioEffectLowPassFilter).cutoff_hz = 18000.0 if _kam == 0 or _vaihe == "valinta" else 2400.0
	var an := AudioServer.get_bus_effect_instance(bi, 3) as AudioEffectSpectrumAnalyzerInstance
	var voima := an.get_magnitude_for_frequency_range(35.0, 130.0).length() if an != null else 0.0
	var isku := clampf(inverse_lerp(-34.0, -8.0, linear_to_db(maxf(voima, 0.00001))), 0.0, 1.0)
	_basso = maxf(isku, _basso - 6.0 * delta)
	for c in _kaiuttimet + vastus.kaiuttimet:
		if is_instance_valid(c):
			(c as Node3D).scale = Vector3(1.0, 1.0 + 0.7 * _basso, 1.0)
	if _vaihe == "ajo" and _kam == 0:
		_tarina.y += 0.004 * _basso * _basso * delta * 60.0 * 0.2


## Ero Civiciin sekunteina hitaamman vauhdilla.
func _ero_teksti() -> String:
	var m: float = (rk[0] - vastus.s) * maailma.step
	var sek := absf(m) / maxf(minf(absf(u), vastus.v) if minf(absf(u), vastus.v) > 8.0 else 12.0, 8.0)
	return "%s %s s %s" % ["Civic", ("%.1f" % sek).replace(".", ","), "perässä" if m >= 0.0 else "edellä"]


## Ohitukset: kun johto vaihtuu selvästi, jompikumpi auto huutaa.
func _johdon_vaihto() -> void:
	var m: float = (rk[0] - vastus.s) * maailma.step
	var nyt := 1 if m > 5.0 else (-1 if m < -5.0 else _johto)
	if nyt != _johto and _johto != 0:
		if nyt < 0:
			_sano(["Timo: \"VTEC!\"", "Timo: \"Ohitus oikealta!\"", "Tero: \"Moro moro, valtion orjat!\""].pick_random(), 2.2)
		else:
			_sano(["Santtu: \"Nyt mentiin ohi!\"", "Tero: \"Timo hei, ne meni ohi!\"", "Timo: \"Mulla on kakkonen päällä!\""].pick_random(), 2.2)
	_johto = nyt


# --- Kuva ja ääni ----------------------------------------------------------------------------------------------------

## Malli tilan mukaan: kallistukset maastosta ja kiihtyvyyksistä, pyörät.
func _sovita(delta: float) -> void:
	if _malli == null:
		return
	_malli.position = pos
	var ete := _eteen()
	var oik := _oikealle()
	var kor := func(d: Vector3) -> float:
		var p := pos + d
		return maailma.pinta(p, maailma.reitilla(p, int(rk[0]), 6))[0]
	var pit := 0.0
	var rol := 0.0
	if not ilmassa:
		pit = atan2(kor.call(ete * 1.3) - kor.call(-ete * 1.3), 2.6)
		rol = atan2(kor.call(oik * 0.72) - kor.call(-oik * 0.72), 1.44)
	else:
		pit = _kallistus.x - 0.1 * delta
		rol = _kallistus.y
	_kallistus = _kallistus.lerp(Vector2(pit, rol), 1.0 - exp(-12.0 * delta) if delta > 0.0 else 1.0)
	_malli.basis = Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT, _kallistus.x) * Basis(Vector3.BACK, _kallistus.y)
	var sy := _syote() if _vaihe == "ajo" else [0.0, 0.0, 0.0, false]
	var sivuk := clampf(kn * u / 9.81, -1.1, 1.1)
	_korin.rotation = _korin.rotation.lerp(Vector3(0.018 * sy[0] - 0.034 * sy[1] * signf(u), 0, sivuk * 0.045), 1.0 - exp(-7.0 * delta))
	_tarina = _tarina.lerp(Vector3.ZERO, 1.0 - exp(-8.0 * delta))
	for q: Dictionary in _pyorat:
		q.kulma = fmod(float(q.kulma) - u * delta / 0.31, TAU)
		q.solmu.basis = Basis(Vector3.UP, -ohjaus if q.etu else 0.0) * Basis(Vector3.RIGHT, q.kulma) * (q.kanta as Basis)
	_sovita_kadet()
	if _naytto != null:
		var nauha := "    ♪ " + _biisi_nimi().to_upper()  # stereon rullaava näyttö
		var nk := int(_soi_t * 4.0) % nauha.length()
		_naytto.text = (nauha.substr(nk) + nauha).left(8)
	if _poly != null:
		_poly.emitting = _vaihe == "ajo" and not ilmassa and ((laji > 0 and absf(u) > 5.0) or absf(w) > 4.5)
		_poly.position = pos - ete * 1.6 + Vector3(0, 0.25, 0)


func _vaihde() -> int:
	if u < -0.5:
		return 0
	for k in VAIHTEET.size():
		if u < float(VAIHTEET[k]):
			return k + 1
	return VAIHTEET.size()


func _nayta_hytti(sisalla: bool) -> void:
	if is_instance_valid(_nauha):
		_nauha.visible = not sisalla
	_hytti.visible = sisalla
	if _kuski != null:
		_kuski.visible = not sisalla


func _kamera(delta: float, heti := false) -> void:
	if _cam == null or _malli == null:
		return
	if _maali_kuva > 0.0:
		var ih: Node3D = maailma.ihme_solmu
		var a := lerpf(-0.42, 0.3, smoothstep(0.0, 14.0, _maali_kuva))
		var kes := ih.position + ih.basis * Vector3(-7.0, 2.6, 21.0)
		var p := kes + ih.basis * Vector3(sin(a) * 27.0, 1.6, cos(a) * 27.0)
		p.y = maxf(p.y, maailma._oma_h(p.x, p.z) + 1.6)
		_cam.fov = 52.0
		_cam.transform = Transform3D(Basis.looking_at(kes - p, Vector3.UP), p)
		return
	if _vaihe == "valinta":
		var a := yaw + 2.5 + _t * 0.25
		var p := pos + Vector3(sin(a) * 5.4, 1.7, cos(a) * 5.4)
		_cam.fov = 50.0
		_cam.transform = Transform3D(Basis.looking_at(pos + Vector3(0, 0.7, 0) - p, Vector3.UP), p)
		_nayta_hytti(false)
		return
	_nayta_hytti(_kam == 0)
	var v := absf(u)
	var tar: Vector3 = Vector3(randf_range(-1, 1), randf_range(-1, 1), 0) * (0.0006 * v * [0.35, 1.2, 1.6, 1.8, 1.0][laji] if not ilmassa else 0.0) + _tarina
	match _kam:
		0:
			var ist: Vector3 = Vehicles.ISTUIMET[_auto.malli].kuski.p
			var silma := Vector3(ist.x, minf(maxf(ist.y + 0.79, float(Vehicles.TUUNAUS_MITAT[_auto.malli].belt) + 0.27), float(Vehicles.TUUNAUS_MITAT[_auto.malli].roof) - 0.18), ist.z - 0.02)
			var kb := _korin.global_transform if false else _malli.transform * _korin.transform
			_cam.fov = 66.0 + v * 0.12
			var katse := clampf(-ohjaus * 0.35 + atan2(w, maxf(v, 4.0)) * -0.35, -0.35, 0.35)
			_cam.transform = kb * Transform3D(Basis(Vector3.UP, katse) * Basis(Vector3.RIGHT, -0.035), silma + tar * 0.5)
		1:
			_cam.fov = 70.0 + v * 0.14
			_cam.transform = _malli.transform * Transform3D(Basis(Vector3.RIGHT, -0.03), Vector3(0, 1.32, -0.55) + tar)
		2:
			var takana := pos - _eteen() * 6.0 + Vector3(0, 2.15, 0)
			var nop := _eteen() * u + _oikealle() * w
			if v > 6.0:
				takana = pos - (nop.normalized() * 0.6 + _eteen() * 0.4).normalized() * (5.7 + v * 0.02) + Vector3(0, 2.1, 0)
			_cam_p = takana if heti or _cam_p.distance_to(takana) > 12.0 else _cam_p.lerp(takana, 1.0 - exp(-14.0 * delta))
			_cam_p.y = maxf(_cam_p.y, maailma.h(_cam_p.x, _cam_p.z) + 0.8)
			_cam.fov = 64.0 + v * 0.18
			_cam.transform = Transform3D(Basis.looking_at(pos + Vector3(0, 1.0, 0) + _eteen() * 3.0 - _cam_p, Vector3.UP), _cam_p + tar)


## Kohinasilmukka renkaille ja soralle: suodatettu valkoinen kohina.
static func _kohina(kork: float, hz: float) -> AudioStreamWAV:
	var n := 22050
	var b := PackedByteArray()
	b.resize(n * 2)
	var y := 0.0
	var k := 1.0 - exp(-TAU * hz / 22050.0)
	var rng := RandomNumberGenerator.new()
	rng.seed = int(hz)
	var alku := PackedFloat32Array()
	for i in n + 800:
		y += k * (rng.randf_range(-1.0, 1.0) - y)
		alku.append(y)
	for i in n:
		var s := alku[i + 800]
		if i > n - 800:
			s = lerpf(s, alku[i - n + 800], float(i - n + 800) / 800.0)
		b.encode_s16(i * 2, int(clampf(s * kork * 2.2, -1.0, 1.0) * 30000.0))
	var st := AudioStreamWAV.new()
	st.format = AudioStreamWAV.FORMAT_16_BITS
	st.mix_rate = 22050
	st.loop_mode = AudioStreamWAV.LOOP_FORWARD
	st.loop_end = n
	st.data = b
	return st


func _silmukka(st: AudioStream, db: float) -> AudioStreamPlayer:
	var p := AudioStreamPlayer.new()
	p.stream = st
	p.volume_db = db
	p.bus = "SFX"
	add_child(p)
	return p


func _aanet(delta: float) -> void:
	if _vaihe == "valinta":
		return
	if not _renkaat.playing:
		_renkaat.play()
		_sora.play()
	var s := _syote() if _vaihe == "ajo" else [0.0, 0.0, 0.0, false]
	if _vaihe == "lahto":
		s[0] = 0.6 + 0.4 * sin(_t * 5.0)
	var g := _vaihde()
	var ala: float = VAIHTEET[g - 2] * 0.55 if g > 1 else 0.0
	var kier := clampf((absf(u) - ala) / maxf(float(VAIHTEET[maxi(g - 1, 0)]) - ala, 1.0), 0.0, 1.0)
	var r: float = 1.0 + s[0] * 0.5 + kier * 1.7
	if _vaihe == "lahto":
		r = 1.4 + s[0]
	_moottori.set_meta("r", lerpf(float(_moottori.get_meta("r", 1.0)), r, 1.0 - exp(-10.0 * delta)))
	Moottori.kierrokset(_moottori, _moottori.get_meta("r"))
	var luisu := clampf((absf(w) - 1.6) / 5.0, 0.0, 1.0) + (0.6 if s[3] and absf(u) > 5.0 else 0.0) + (0.35 if s[1] > 0.8 and u > 12.0 else 0.0)
	_renkaat.volume_db = lerpf(_renkaat.volume_db, linear_to_db(clampf(luisu, 0.0, 1.0) * 0.4 + 0.0005) if laji == 0 and not ilmassa else -60.0, 1.0 - exp(-12.0 * delta))
	_renkaat.pitch_scale = 1.0 + absf(u) * 0.012
	var kohu := clampf(absf(u) / 45.0, 0.0, 1.0) * (0.12 if laji == 0 else 0.5)
	_sora.volume_db = lerpf(_sora.volume_db, linear_to_db(kohu + 0.0005) if not ilmassa else -45.0, 1.0 - exp(-10.0 * delta))
	_sora.pitch_scale = 0.8 + absf(u) * 0.016


func _tee_poly() -> void:
	_poly = GPUParticles3D.new()
	_poly.amount = 70
	_poly.lifetime = 1.3
	_poly.local_coords = false
	_poly.visibility_aabb = AABB(Vector3(-60, -10, -60), Vector3(120, 40, 120))
	var m := ParticleProcessMaterial.new()
	m.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	m.emission_box_extents = Vector3(0.8, 0.1, 0.3)
	m.direction = Vector3(0, 1, 0)
	m.spread = 50.0
	m.initial_velocity_min = 0.6
	m.initial_velocity_max = 2.4
	m.gravity = Vector3(0, -0.5, 0)
	m.scale_min = 0.7
	m.scale_max = 2.4
	m.color = Color(0.66, 0.6, 0.48, 0.35)
	var g := Gradient.new()
	g.set_color(0, Color(1, 1, 1, 0.8))
	g.set_color(1, Color(1, 1, 1, 0.0))
	var gt := GradientTexture1D.new()
	gt.gradient = g
	m.color_ramp = gt
	_poly.process_material = m
	var q := QuadMesh.new()
	q.size = Vector2(1.2, 1.2)
	var sm := StandardMaterial3D.new()
	sm.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	sm.billboard_keep_scale = true
	sm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	sm.vertex_color_use_as_albedo = true
	sm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var gr := GradientTexture2D.new()
	gr.fill = GradientTexture2D.FILL_RADIAL
	gr.fill_from = Vector2(0.5, 0.5)
	gr.fill_to = Vector2(0.5, 0.0)
	var g2 := Gradient.new()
	g2.set_color(0, Color(1, 1, 1, 0.7))
	g2.set_color(1, Color(1, 1, 1, 0.0))
	gr.gradient = g2
	sm.albedo_texture = gr
	q.material = sm
	_poly.draw_pass_1 = q
	_poly.emitting = false
	add_child(_poly)


# --- Näyttö ----------------------------------------------------------------------------------------------------------

static func _aika(t: float) -> String:
	return "%d:%02d,%d" % [int(t) / 60, int(t) % 60, int(t * 10.0) % 10]


func _teksti(p: Vector2, t: String, koko: int, col: Color, keski := false) -> void:
	var f := ThemeDB.fallback_font
	var x := p.x - f.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, koko).x / 2.0 if keski else p.x
	_ui.draw_string_outline(f, Vector2(x, p.y), t, HORIZONTAL_ALIGNMENT_LEFT, -1, koko, 7, Color(0, 0, 0, 0.75 * col.a))
	_ui.draw_string(f, Vector2(x, p.y), t, HORIZONTAL_ALIGNMENT_LEFT, -1, koko, col)


func _laatta(r: Rect2, bg: Color, reuna := Color(1, 1, 1, 0.2)) -> void:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.set_corner_radius_all(10)
	s.set_border_width_all(2)
	s.border_color = reuna
	_ui.draw_style_box(s, r)


func _piirra() -> void:
	var sk := _ui.size / Vector2(W, H)
	_ui.draw_set_transform(Vector2.ZERO, 0.0, sk)
	match _vaihe:
		"lataus":
			_ui.draw_rect(Rect2(0, 0, W, H), Color(0.06, 0.07, 0.09))
			_teksti(Vector2(W / 2, 320), "VAALA–JAALANKA-RALLI", 52, Color(1.0, 0.82, 0.25), true)
			_teksti(Vector2(W / 2, 380), _lataus, 24, Color(0.85, 0.88, 0.95), true)
		"valinta":
			_laatta(Rect2(210, 24, 860, 150), Color(0.05, 0.05, 0.08, 0.8))
			_teksti(Vector2(W / 2, 62), "TIMON JA TERON CIVICIÄ VASTAAN · VAALAN TORI – JAALANGAN IHME · 14 KM", 21, Color(1.0, 0.85, 0.35), true)
			_teksti(Vector2(W / 2, 108), "‹  %s  ›" % _auto.nimi, 38, Color.WHITE, true)
			_teksti(Vector2(W / 2, 146), _auto.teksti, 19, Color(0.85, 0.88, 0.95), true)
			var x := 400.0
			for q: Array in [["Teho", _auto.teho / 140000.0], ["Keveys", 1010.0 / _auto.m], ["Pito", (_auto.pito - 0.8) / 0.25]]:
				_teksti(Vector2(x, 640), q[0], 18, Color.WHITE)
				_ui.draw_rect(Rect2(x + 68, 627, 92, 13), Color(0, 0, 0, 0.6))
				_ui.draw_rect(Rect2(x + 68, 627, 92 * clampf(q[1], 0.0, 1.0), 13), Color(1.0, 0.75, 0.2))
				x += 180.0
			if paras > 0.0:
				_teksti(Vector2(W / 2, 606), "Oma ennätys %s" % _aika(paras), 20, Color(0.7, 1.0, 0.7), true)
		"lahto":
			_laatta(Rect2(W / 2 - 120, 60, 240, 76), Color(0.04, 0.04, 0.05, 0.85))
			for k in 3:
				_ui.draw_circle(Vector2(W / 2 - 70 + k * 70, 98), 25.0, Color(1.0, 0.15, 0.1) if _valo > k else Color(0.22, 0.08, 0.08))
			_hud()
		"ajo":
			_hud()
		"maali":
			if _maali_kuva > 0.6:
				_tulostaulu()
			else:
				_hud()
	if _viesti_t > 0.0 and _vaihe in ["ajo", "lahto", "maali"] and _maali_kuva == 0.0:
		_teksti(Vector2(W / 2, 236), _viesti, 34, Color(1.0, 0.92, 0.5, clampf(_viesti_t / 0.4, 0.0, 1.0)), true)
	_ui.draw_set_transform(Vector2.ZERO)


func _hud() -> void:
	# Aika ja eteneminen.
	_laatta(Rect2(20, 18, 214, 84), Color(0.04, 0.04, 0.06, 0.7))
	_teksti(Vector2(34, 58), _aika(aika + sakko), 38, Color.WHITE)
	var i := int(rk[0])
	_teksti(Vector2(34, 90), _ero_teksti(), 17, Color(1.0, 0.55, 0.45) if vastus.s > rk[0] else Color(0.5, 1.0, 0.55))
	var n: int = maailma.r.size() - 26
	_ui.draw_rect(Rect2(20, 116, 12, 360), Color(0, 0, 0, 0.55))
	for hd: Dictionary in hidasteet:
		_ui.draw_rect(Rect2(20, 474 - 356.0 * float(hd.i) / n, 12, 2), Color(1.0, 0.8, 0.1))
	_ui.draw_circle(Vector2(26, 476 - 360.0 * clampf(vastus.s / n, 0.0, 1.0)), 6.0, Color(0.85, 0.08, 0.1))
	_ui.draw_circle(Vector2(26, 476 - 360.0 * clampf(rk[0] / n, 0.0, 1.0)), 7.0, Color(0.35, 0.75, 1.0))
	if _soi_nimi_t > 0.0:
		_teksti(Vector2(W / 2, H - 44), "♪ %s   (%s vaihtaa biisin)" % [_biisi_nimi(), Settings.action_key("bell")], 20, Color(0.7, 0.95, 1.0, clampf(_soi_nimi_t, 0.0, 1.0)), true)
	_teksti(Vector2(38, 128), "Ihme %.1f km" % maxf((n - rk[0]) * maailma.step / 1000.0, 0.0), 16, Color(0.9, 0.95, 1.0))
	# Nopeus ja vaihde.
	_laatta(Rect2(W - 214, H - 122, 190, 98), Color(0.04, 0.04, 0.06, 0.7))
	_teksti(Vector2(W - 198, H - 58), "%d" % roundi(absf(u) * 3.6), 54, Color.WHITE)
	_teksti(Vector2(W - 92, H - 60), "km/h", 17, Color(0.8, 0.82, 0.9))
	_teksti(Vector2(W - 60, H - 84), "R" if _vaihde() == 0 else str(_vaihde()), 30, Color(1.0, 0.75, 0.25))
	_ui.draw_rect(Rect2(W - 200, H - 44, 162, 8), Color(0.2, 0.2, 0.22))
	_ui.draw_rect(Rect2(W - 200, H - 44, 162 * (1.0 - vauriot), 8), Color(0.4, 0.9, 0.45).lerp(Color(1.0, 0.25, 0.2), vauriot))
	# Nuotit: seuraavat kolme.
	var y := 18.0
	var x := W / 2 - 150.0
	for k in range(_nuotti_i, mini(_nuotti_i + 3, nuotit.size())):
		var q: Dictionary = nuotit[k]
		var m := maxf((q.i - rk[0]) * maailma.step, 0.0)
		var iso := k == _nuotti_i
		var kk := 1.0 if iso else 0.68
		_nuottimerkki(Rect2(x, y + (0.0 if iso else 26.0), 92 * kk, 92 * kk), q)
		_teksti(Vector2(x + 46 * kk, y + (114 if iso else 110)), "%d m" % (roundi(m / 10.0) * 10), 18 if iso else 14, Color.WHITE, true)
		x += 92 * kk + 22
	if _nuotti_i < nuotit.size() and nuotit[_nuotti_i].get("luettu", false):
		_teksti(Vector2(W / 2, 168), nuotit[_nuotti_i].teksti, 27, Color(1.0, 0.95, 0.8), true)


## Nuottimerkki kuten rallipeleissä: nuoli taipuu mutkan jyrkkyyden mukaan, väri vihreästä punaiseen.
func _nuottimerkki(r: Rect2, q: Dictionary) -> void:
	var luku: int = q.luku
	var col: Color = [Color(0.95, 0.8, 0.15), Color(0.9, 0.12, 0.1), Color(0.95, 0.3, 0.1), Color(0.98, 0.55, 0.1), Color(0.95, 0.8, 0.15), Color(0.6, 0.85, 0.25), Color(0.25, 0.8, 0.35)][luku]
	_laatta(r, Color(0.05, 0.06, 0.07, 0.85), col)
	var c := r.get_center()
	var s := r.size.x / 92.0
	var w1 := 9.0 * s
	var pts := PackedVector2Array()
	match q.laji:
		"vasen", "oikea":
			var sg := 1.0 if q.laji == "oikea" else -1.0
			var kul := deg_to_rad([0.0, 150.0, 115.0, 85.0, 62.0, 42.0, 24.0][luku])
			var p := c + Vector2(-sg * 10.0 * s, 32.0 * s)
			pts.append(p)
			var a := 0.0
			for k in 12:
				if k > 3:
					a += kul / 8.0
				p += Vector2(sin(a) * sg, -cos(a)) * 5.0 * s
				pts.append(p)
			var d := Vector2(sin(a) * sg, -cos(a))
			_ui.draw_polyline(pts, col, w1, true)
			_ui.draw_colored_polygon(PackedVector2Array([p + d * 15.0 * s, p + d.orthogonal() * 12.0 * s, p - d.orthogonal() * 12.0 * s]), col)
			_teksti(r.position + Vector2(8 * s if sg > 0.0 else r.size.x - 22 * s, 26 * s), str(luku), int(24 * s), Color.WHITE)
		"hidaste_v", "hidaste_o":
			var sg := 1.0 if q.laji == "hidaste_o" else -1.0
			pts = PackedVector2Array([c + Vector2(0, 34) * s, c + Vector2(sg * 18, 14) * s, c + Vector2(-sg * 18, -8) * s, c + Vector2(sg * 8, -26) * s])
			_ui.draw_polyline(pts, col, w1, true)
			for b: Vector2 in [Vector2(-sg * 20, 16), Vector2(sg * 20, -8)]:
				_ui.draw_circle(c + b * s, 9.0 * s, Color(0.86, 0.74, 0.42))
				_ui.draw_arc(c + b * s, 5.0 * s, 0, TAU, 12, Color(0.6, 0.46, 0.22), 2.0 * s)
		"kapeikko":
			_ui.draw_line(c + Vector2(0, 32) * s, c + Vector2(0, -22) * s, col, w1, true)
			_ui.draw_colored_polygon(PackedVector2Array([c + Vector2(0, -36) * s, c + Vector2(12, -18) * s, c + Vector2(-12, -18) * s]), col)
			for sg: float in [-1.0, 1.0]:
				_ui.draw_circle(c + Vector2(sg * 25, 2) * s, 10.0 * s, Color(0.86, 0.74, 0.42))
				_ui.draw_arc(c + Vector2(sg * 25, 2) * s, 5.0 * s, 0, TAU, 12, Color(0.6, 0.46, 0.22), 2.0 * s)
		"maali":
			for a in 6:
				for b in 5:
					if (a + b) % 2 == 0:
						_ui.draw_rect(Rect2(c + Vector2(-30 + a * 10, -25 + b * 10) * s, Vector2(10, 10) * s), Color.WHITE)


func _tulostaulu() -> void:
	var r := Rect2(28, 70, 500, 238)
	_laatta(r, Color(0.05, 0.06, 0.09, 0.86), Color(1.0, 0.8, 0.3, 0.8))
	_teksti(Vector2(50, 112), "MAALI · JAALANGAN IHME", 28, Color(1.0, 0.85, 0.35))
	var y := 156.0
	for k in _tulos.lista.size():
		var q: Array = _tulos.lista[k]
		var col := Color(0.55, 1.0, 0.6) if q[3] else Color(0.92, 0.94, 1.0)
		_teksti(Vector2(50, y), "%d." % (k + 1), 21, col)
		_teksti(Vector2(86, y), q[0], 21, col)
		_teksti(Vector2(292, y), q[1], 18, Color(col, 0.75))
		_teksti(Vector2(428, y), _aika(q[2]), 21, col)
		y += 34.0
	y += 14.0
	_teksti(Vector2(50, y), "%s · paaleja %d · palautuksia %d" % ["VOITIT TIMON JA TERON!" if _tulos.sija == 1 else "Civic oli nopeampi.", _tulos.paalit, _tulos.palautuksia], 18, Color(0.85, 0.88, 0.95))
	_teksti(Vector2(50, y + 28), "Huippunopeus %d km/h%s" % [roundi(_tulos.huippu), " · UUSI ENNÄTYS" if _tulos.ennatys else ""], 18, Color(1.0, 0.85, 0.4))
