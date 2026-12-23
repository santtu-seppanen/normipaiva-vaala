extends Node
## Kameran nykimisvahti: laskee joka ruudulla jokaisen käytössä olevan kameran liikkeen ja etsii nykäykset (yksittäinen
## ruutu, jonka siirtymä tai kääntymä on paljon naapuriruutuja suurempi). Pelin oma tarkoituksellinen leikkaus (yli LEIKKAUS
## tai harvinainen yksittäinen hyppy) lasketaan erikseen. Päälle ympäristömuuttujalla missä tahansa testissä:
##   NYKIMISVAHTI=1 tools/testit/aja.sh --kiintea scene <nimi>
## Rivit: NYKIMINEN <peli>: nykäyksiä n (enintään mm / astetta), sarjassa n, leikkauksia n, ruutuja n. Sarja = kaksi nykäystä alle
## sekunnin välein: portaittain hakeva tai edestakaisin hyppivä kamera. Kiinteä ruutuaika (--kiintea) tekee luvuista toistettavat.

const MIN_M := 0.03  # siirtymän poikkeama naapuriruuduista (m)
const MIN_ASTE := 0.6  # kääntymän poikkeama (astetta)
const LEIKKAUS_M := 1.5
const LEIKKAUS_ASTE := 20.0
const KERROIN := 3.0

var _kamerat := {}  # instance id -> tila
var _tulos := {}  # nimi -> luvut
var _ruutu := 0


func _ready() -> void:
	process_priority = 100000  # kaikkien pelien jälkeen
	process_mode = Node.PROCESS_MODE_ALWAYS
	get_tree().node_added.connect(_lisatty)
	for c in get_tree().root.find_children("*", "Camera3D", true, false):
		_lisatty(c)


func _lisatty(n: Node) -> void:
	if n is Camera3D:
		_kamerat[n.get_instance_id()] = {"xf": [], "nimi": ""}


func _process(_delta: float) -> void:
	_ruutu += 1
	if _ruutu % 3600 == 0:  # välitulos: aikarajaan päättyvästä ajosta jää viimeinen lokiin
		print("NYKIMINEN välitulos, ruutu %d" % _ruutu)
		_tulosta()
	for id: int in _kamerat.keys():
		var c := instance_from_id(id) as Camera3D
		if c == null:
			_kamerat.erase(id)
			continue
		var t: Dictionary = _kamerat[id]
		if not c.is_inside_tree() or not c.current:
			t.xf.clear()
			continue
		if t.nimi == "":
			t.nimi = _nimi(c)
		var x: Array = t.xf
		x.append([c.global_position, c.global_basis.orthonormalized().get_rotation_quaternion(), c.fov])
		if x.size() > 4:
			x.pop_front()
		if x.size() == 4:
			_tarkista(t.nimi, x)


## Kameran omistaja: lähin skriptillinen solmu.
func _nimi(c: Node) -> String:
	var n := c
	while n != null:
		var s: Script = n.get_script()
		if s != null:
			return s.resource_path.get_file().get_basename()
		n = n.get_parent()
	return String(c.name)


## Keskimmäinen siirtymä (ruutujen 1 ja 2 väli) verrattuna molempiin naapureihin.
func _tarkista(nimi: String, x: Array) -> void:
	if not _tulos.has(nimi):
		_tulos[nimi] = {"n": 0, "m": 0.0, "a": 0.0, "sarja": 0, "leik": 0, "ed": -1000, "ruutuja": 0, "esim": []}
	var r: Dictionary = _tulos[nimi]
	r.ruutuja += 1
	var d: Array = []
	var a: Array = []
	for i in 3:
		d.append((x[i + 1][0] as Vector3) - (x[i][0] as Vector3))
		a.append(rad_to_deg((x[i][1] as Quaternion).angle_to(x[i + 1][1])) + absf(float(x[i + 1][2]) - float(x[i][2])))
	var ero: float = minf((d[1] - d[0]).length(), (d[1] - d[2]).length())
	var naap: float = maxf(d[0].length(), d[2].length())
	var ero_a: float = minf(a[1] - a[0], a[1] - a[2])
	var naap_a: float = maxf(a[0], a[2])
	var siirto: bool = ero > MIN_M and d[1].length() > KERROIN * naap
	var kaanto: bool = ero_a > MIN_ASTE and a[1] > KERROIN * naap_a
	if not siirto and not kaanto:
		return
	if d[1].length() > LEIKKAUS_M or a[1] > LEIKKAUS_ASTE:
		r.leik += 1
		return
	r.n += 1
	r.m = maxf(r.m, d[1].length() if siirto else 0.0)
	r.a = maxf(r.a, a[1] if kaanto else 0.0)
	if _ruutu - int(r.ed) < 60:
		r.sarja += 1
	r.ed = _ruutu
	if (r.esim as Array).size() < 6:
		r.esim.append("ruutu %d: %.0f mm (naapurit %.0f), %.1f° (naapurit %.1f)" % [_ruutu - 1, d[1].length() * 1000.0, naap * 1000.0, a[1], naap_a])


func _exit_tree() -> void:
	_tulosta()


func _tulosta() -> void:
	for nimi: String in _tulos:
		var r: Dictionary = _tulos[nimi]
		print("NYKIMINEN %s: nykäyksiä %d (enintään %.0f mm, %.1f°), sarjassa %d, leikkauksia %d, ruutuja %d" % [nimi, r.n, r.m * 1000.0, r.a, r.sarja, r.leik, r.ruutuja])
		for e: String in r.esim:
			print("  NYKIMINEN %s %s" % [nimi, e])
