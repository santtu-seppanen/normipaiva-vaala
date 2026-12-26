extends Node
## Karttojen paikat (docs/kehitys.md "Karttojen paikat"): ovatko huoneet ja lavasteet vähintään VALI metrin päässä kartoista ja kartat
## toisistaan. Kartan aurinko ja kamera eivät välitä korkeuserosta (huoneet ovat 120 m karttojen alla), joten liian lähellä kartta varjostaa
## lavasteen tai näkyy huoneen ikkunasta. Laajuudet mitataan rakennetun pelin verkoista ja törmäyskappaleista, paikat luetaan skriptien
## vakioista: uusi *_POS tulee mukaan itsestään. Horisontin taso ja kaukana näkyvä tehdas (horisontti.gd) eivät ole mukana.
## Ajo: tools/testit/aja.sh --headless tscn tools/testit/karttojen_paikat.tscn [--osat: mitkä osat ovat laajuuden reunoilla]

const VALI := 895.0  # kameran kaukoraja 900 m (settings.gd VIEW_DIST), usva peittää kaiken 700 m:stä
const SKRIPTIT := ["main", "cutscene", "matkakohtaus", "alkukohtaus", "loppukuvat"]
const KARTAT := ["KAJAANI_POS", "VAALA_POS", "VAALA_POS_VANHA", "MOKKI_POS"]
const MUUT := {"kasarmi (retki_varuskunta.gd)": Vector3(4000, 0, 0), "salibandy (URHEILUTALO_INT_POS + 400)": Vector3(-2000, 0, 4000),
	"Karolineburg (URHEILUTALO_INT_POS + 800)": Vector3(-2000, 0, 4400)}


var _nimet: PackedStringArray = []


func _ready() -> void:
	_aja.call_deferred()


func _aja() -> void:
	var main_gd: GDScript = load("res://scripts/main.gd")
	main_gd.skip_menu = true
	var m: Node3D = load("res://main.tscn").instantiate()
	add_child(m)
	while m.get("mokki") == null:
		await get_tree().process_frame
	for i in 30:
		await get_tree().process_frame
	m._start_mopo(false)
	await m.mopo_trip.vaala_rakenna(func(_t: String, _o: float) -> void: pass)
	if m.kajaani == null:
		m._ensure_kajaani()
	m.kajaani.ensure_built()
	for i in 10:
		await get_tree().process_frame
	var kartat := {"Neittävä": _laajuus(m.mopo_trip.neittava, null).merge(_laajuus(m.mokki, m.mokki)), "Vaala": _laajuus(m.mopo_trip.vaala, null),
		"Kajaani": _laajuus(m.kajaani, m.kajaani)}
	for k: String in kartat:
		print("PAIKAT %s: %s" % [k, _teksti(kartat[k])])
	var paikat := _paikat()
	var vikoja := 0
	var rivit := []
	for n: String in paikat:
		for k: String in kartat:
			rivit.append([_vali(AABB(paikat[n], Vector3.ZERO), kartat[k]), n, k])
	var nimet := kartat.keys()
	for i in nimet.size():
		for j in range(i + 1, nimet.size()):
			rivit.append([_vali(kartat[nimet[i]], kartat[nimet[j]]), nimet[i], nimet[j]])
	rivit.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	for r: Array in rivit:
		if r[0] < VALI:
			vikoja += 1
			print("TESTI VIKA %s on %.0f m:n päässä kartasta %s (vähintään %.0f m)" % [r[1], r[0], r[2], VALI])
	print("PAIKAT %d paikkaa, lähin %s – %s %.0f m, vikoja %d" % [paikat.size(), rivit[0][1], rivit[0][2], rivit[0][0], vikoja])
	get_tree().quit()


func _teksti(b: AABB) -> String:
	return "x %.0f…%.0f  y %.0f…%.0f  z %.0f…%.0f" % [b.position.x, b.end.x, b.position.y, b.end.y, b.position.z, b.end.z]


## Vaakasuora väli (m), 0 = päällekkäin.
func _vali(a: AABB, b: AABB) -> float:
	var dx := maxf(maxf(a.position.x - b.end.x, b.position.x - a.end.x), 0.0)
	var dz := maxf(maxf(a.position.z - b.end.z, b.position.z - a.end.z), 0.0)
	return Vector2(dx, dz).length()


## Skriptien vakiot, jotka ovat näyttämöjen paikkoja: *_POS, *STAGE*, *ROAD ja PAIKKA, yli 500 m origosta.
func _paikat() -> Dictionary:
	var ulos := MUUT.duplicate()
	for s: String in SKRIPTIT:
		var vakiot: Dictionary = (load("res://scripts/%s.gd" % s) as GDScript).get_script_constant_map()
		for n: String in vakiot:
			if n in KARTAT or not (n.ends_with("_POS") or n.contains("STAGE") or n.ends_with("ROAD") or n == "PAIKKA"):
				continue
			var arvot: Dictionary = vakiot[n] if vakiot[n] is Dictionary else {"": vakiot[n]}
			for a: Variant in arvot:
				if arvot[a] is Vector3 and Vector2(arvot[a].x, arvot[a].z).length() > 500.0:
					ulos["%s.gd %s %s" % [s, n, a]] = arvot[a]
	return ulos


## Solmun verkkojen ja törmäyskappaleiden laajuus. juuri: kartta, jonka yli 8 km leveät tasot (horisontti) jätetään pois.
func _laajuus(n: Node, juuri: Node3D) -> AABB:
	var osat: Array[AABB] = []
	_nimet.clear()
	_osat(n, osat, juuri)
	var b := osat[0]
	for q in osat:
		b = b.merge(q)
	if "--osat" in OS.get_cmdline_user_args():  # laajuuden reunoilla olevat osat
		for i in osat.size():
			for r: float in [osat[i].position.x - b.position.x, b.end.x - osat[i].end.x, osat[i].position.z - b.position.z, b.end.z - osat[i].end.z]:
				if r < 1.0:
					print("PAIKAT reunalla %s: %s" % [_nimet[i], _teksti(osat[i])])
					break
	return b


func _osat(n: Node, ulos: Array[AABB], juuri: Node3D) -> void:
	if n.name == &"Paperitehdas_horisontissa":
		return
	var a := AABB()
	if n is GeometryInstance3D and not n is GPUParticles3D:
		a = (n as GeometryInstance3D).get_aabb()
	elif n is CollisionShape3D and (n as CollisionShape3D).shape != null and not (n as CollisionShape3D).shape is WorldBoundaryShape3D:
		a = (n as CollisionShape3D).shape.get_debug_mesh().get_aabb()
	if a.size != Vector3.ZERO and n is Node3D:
		var g := (n as Node3D).global_transform * a
		# Ei huoneiden korkeudella olevia (vielä sijoittamattomat hahmot), horisontin tasoa eikä kartan rajan 400 m korkeita näkymättömiä seiniä.
		if g.end.y > 60.0 and (juuri == null or g.size.x < 8000.0) and not (n is CollisionShape3D and g.size.y > 350.0):
			ulos.append(g)
			_nimet.append(str(n.get_path()).right(90))
	for c in n.get_children():
		_osat(c, ulos, juuri)
