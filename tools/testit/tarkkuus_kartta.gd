extends Node
## Kartta samoista kulmista eri etäisyyksillä origosta: katoaako tai välkkyykö ohuita kerroksia, kun sijainti pyöristyy.
## Paikat: "peli" (KAJAANI_POS tai VAALA_POS), "uusi" (ehdotus, alle 5 km origosta) ja "origo" (vertailukohta). Sama ajo siirtää kartan
## paikasta toiseen, joten sisältö on kaikissa sama. Jokaisesta näkymästä KUVIA kuvaa, kun kamera siirtyy 1 mm kerrallaan: silmä ei näe
## eroa, joten muuttuva pikseli = välke. Ennen kuvia odotetaan, että piirto asettuu (kaksi samaa kuvaa peräkkäin), aika on pysäytetty,
## paikkojen järjestys kiertää näkymittäin ja viimeinen kuva (_v) on samasta kohdasta kuin ensimmäinen (kontrolli: kohina ilman liikettä).
## Ilman näitä ensimmäisenä kuvattu paikka näytti aina välkkyvän eniten. Kuvat <kansio>/<paikka>/, vertailu tools/testit/tarkkuus_vertaa.py <kansio>.
## Näkymät: Kajaanissa toimintopisteet ja paikat, autot ja hahmot lähikuvina; Vaalassa ovet ja kyltit (doors).
## Ajo: tools/testit/aja.sh tscn tools/testit/tarkkuus_kartta.tscn [--kartta=kajaani|vaala] [--vain=<nimen osa>[,...]] [--kaanna]

const UUSI := {"kajaani": Vector3(3900, 0, 2300), "vaala": Vector3(-4000, 0, 3300)}  # ehdotus (docs/kehitys.md "Karttojen paikat")
const ORIGO := {"kajaani": Vector3.ZERO, "vaala": Vector3(-7850, 0, 5600)}  # Vaalan keskusta on kartan pisteessä (7850, -5600)
const KUVIA := 3
const ASETU := 12  # enintään näin monta odotuskuvaa
const Ruutu := preload("res://tools/testit/ruutu.gd")

var _out := "user://tarkkuus"
var _kartta := "kajaani"
var _vain := PackedStringArray()
var _kaanna := false  # paikat käänteisessä järjestyksessä: paljastaa, johtuuko ero kuvausjärjestyksestä
var _k: Node3D  # kartta
var _juuri: Node3D  # siirrettävä solmu
var _seuraa: Array = []  # [solmu, paikka kartassa]: autot ja hahmot ovat maailman koordinaateissa, joten ne siirretään itse


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--kartta="):
			_kartta = a.trim_prefix("--kartta=")
		elif a.begins_with("--vain="):
			_vain = a.trim_prefix("--vain=").split(",", false)
		elif a == "--kaanna":
			_kaanna = true
		elif not a.begins_with("--"):
			_out = a
	_aja.call_deferred()


func _aja() -> void:
	seed(1)
	var main_gd: GDScript = load("res://scripts/main.gd")
	var paikat := {"peli": main_gd.KAJAANI_POS if _kartta == "kajaani" else main_gd.VAALA_POS, "uusi": UUSI[_kartta], "origo": ORIGO[_kartta]}
	var jono: Array = paikat.keys()
	if _kaanna:
		jono.reverse()
	if _kartta == "kajaani":
		_valo()
		_k = load("res://scripts/kajaani.gd").new()
		add_child(_k)
		_k.ensure_built()
		_juuri = _k
	else:
		main_gd.skip_menu = true
		var m: Node3D = load("res://main.tscn").instantiate()
		add_child(m)
		while m.get("mokki") == null:
			await get_tree().process_frame
		for i in 30:
			await get_tree().process_frame
		m.clock_min = 12 * 60
		m._start_mopo(false)
		await m.mopo_trip.vaala_rakenna(func(_t: String, _o: float) -> void: pass)
		m.mopo_trip.set_world("vaala")
		_k = m.mopo_trip.vaala
		_juuri = m.mopo_trip
		for i in 5:
			await get_tree().process_frame
		m._env.fog_enabled = false
		for n in m.find_children("*", "DirectionalLight3D", true, false):
			(n as DirectionalLight3D).shadow_enabled = false  # varjokartan oma kohina sotkisi vertailun
		for n in m.find_children("*", "CanvasLayer", true, false):
			(n as CanvasLayer).visible = false
		m.process_mode = Node.PROCESS_MODE_DISABLED
	_k.process_mode = Node.PROCESS_MODE_DISABLED
	Engine.time_scale = 0.0  # vesi ja tuuli paikoilleen
	print("TARKKUUS %s, piirto %s" % [_kartta, RenderingServer.get_current_rendering_method()])
	var cam := Camera3D.new()
	cam.fov = 50.0
	cam.far = 400.0
	_k.add_child(cam)
	cam.current = true
	var n := 0
	for nk: Array in _nakymat():
		var nimi := "%02d_%s" % [n, str(nk[0]).to_lower().replace(" ", "_").validate_filename().left(28)]
		n += 1
		if _vain.size() > 0 and not Array(_vain).any(func(v: String) -> bool: return nimi.contains(v)):
			continue
		var ulos := Vector3(nk[2].x, 0, nk[2].z).normalized()
		var sivu := ulos.cross(Vector3.UP)
		var kierto := jono.slice(n % jono.size()) + jono.slice(0, n % jono.size())
		var odotus := []
		for paikka: String in kierto:
			DirAccess.make_dir_recursive_absolute("%s/%s" % [_out, paikka])
			_juuri.position = paikat[paikka]
			for q: Array in _seuraa:
				(q[0] as Node3D).global_transform = _k.global_transform * (q[1] as Transform3D)
			_kamera(cam, nk, ulos, sivu, 0)
			odotus.append("%s %d" % [paikka, await _asetu()])
			for f in KUVIA:
				_kamera(cam, nk, ulos, sivu, f)
				await Ruutu.kuva(self, "%s/%s/%s_%d.png" % [_out, paikka, nimi, f])
			_kamera(cam, nk, ulos, sivu, 0)
			await Ruutu.kuva(self, "%s/%s/%s_v.png" % [_out, paikka, nimi])
		print("TARKKUUS näkymä %s, asettui kuvassa: %s" % [nimi, ", ".join(odotus)])
	get_tree().quit()


func _kamera(cam: Camera3D, nk: Array, ulos: Vector3, sivu: Vector3, f: int) -> void:
	cam.current = true  # pelin oma kamera voi ottaa ruudun kesken ajon
	var kp: Vector3 = nk[1] + ulos * float(nk[3]) + sivu * (0.28 * float(nk[3]) + 0.001 * f)
	kp.y = maxf(_k.h(kp.x, kp.z) + (1.7 if nk[3] > 2.0 else 1.55), nk[1].y - 1.5)
	cam.look_at_from_position(_k.to_global(kp), _k.to_global(nk[1] + sivu * 0.001 * f), Vector3.UP)


## Odottaa, kunnes kaksi peräkkäistä kuvaa on samat. Palauttaa kuvien määrän (ASETU = ei asettunut).
func _asetu() -> int:
	var ed := PackedByteArray()
	for i in ASETU:
		var nyt: PackedByteArray = (await Ruutu.otos(self)).get_data()
		if nyt == ed:
			return i
		ed = nyt
	return ASETU


## [nimi, kohde (kartan paikallinen), kameran suunta kohteesta, etäisyys].
func _nakymat() -> Array:
	var out: Array = []
	if _kartta == "vaala":
		for d: Dictionary in _k.doors:
			var o: Vector3 = d.get("out", Vector3.FORWARD)
			if o != Vector3.ZERO and not str(d.id).begins_with("kolmio"):  # sisätilat pois
				out.append(["ovi_" + str(d.id), (d.pos as Vector3) + Vector3(0, 1.4, 0), o, 3.0])
		return out
	for lp: Array in _k.legend_places:
		var p: Vector3 = lp[1]
		out.append(["paikka_" + str(lp[0]).split(":")[0].split("(")[0].strip_edges(), Vector3(p.x, _k.h(p.x, p.z) + 2.6, p.z), lp[2], 7.0])
	for id: String in _k.spots:
		out.append(["kohde_" + id, (_k.spots[id][0] as Vector3) + Vector3(0, 1.1, 0), Vector3(0.8, 0, 0.6), 3.0])
	for q: Array in [["auto", _k.cars, 0.7, 3.0], ["hahmo", _k._crowd, 1.6, 1.1]]:
		var i := 0
		for c: Variant in q[1]:
			if c is Node3D and (c as Node3D).is_inside_tree():
				_seuraa.append([c, _k.global_transform.affine_inverse() * (c as Node3D).global_transform])
		for c: Variant in q[1]:
			if i < 8 and c is Node3D and (c as Node3D).is_inside_tree():
				var t: Transform3D = _k.global_transform.affine_inverse() * (c as Node3D).global_transform
				out.append(["%s_%d" % [q[0], i], t.origin + Vector3(0, q[2], 0), -t.basis.z + t.basis.x * 0.35, q[3]])
				(c as Node3D).visible = true
				i += 1
	return out


func _valo() -> void:
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color(0.6, 0.7, 0.82)
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color(0.75, 0.77, 0.8)
	add_child(env)
	var sun := DirectionalLight3D.new()  # ei varjoja: varjokartan oma kohina sotkisi vertailun
	sun.rotation_degrees = Vector3(-42, 130, 0)
	add_child(sun)
