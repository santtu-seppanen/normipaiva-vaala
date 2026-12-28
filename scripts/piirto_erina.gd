extends RefCounted
## Kuva piirretään erissä: kappaleet tulevat näkyviin muutama uusi varjostin kerrallaan. Selain kääntää varjostimet
## pääsäikeessä, ja kerralla piirretty piha pysäytti sivun puoleksi minuutiksi (Windows, Direct3D). Chrome näyttää
## "Sivu ei vastaa", kun sivu ei ole vastannut noin 15 sekuntiin. Mittaus: tools/testit/selain_mittaus.py.

const NOPEA_MS := 1200  # nopean ruudun jälkeen erä kasvaa, hitaan jälkeen pienenee
const HIDAS_MS := 2500
const ALKU := 4

var suurin := 6  # uusia versioita erässä: ensimmäisellä kerralla versiosta tulee 2–5 ohjelmaa (väri, varjo, lisävalo)
var edistyi := Callable()  # kutsutaan ennen joka erää: montako versiota on sen jälkeen piirretty
var _puu: SceneTree
var _era := ALKU  # uusia versioita ruudussa; säilyy kuvasta toiseen
var _avaimet := {}  # materiaalin id -> varjostimen avain
var _kappaleet := {}  # kappaleen id -> sen materiaalien avaimet
var _piirretyt := {}  # versiot, jotka ovat jo olleet kuvassa
var _valot: Array[Node]


func _init(puu: SceneTree) -> void:
	_puu = puu
	_valot = puu.root.find_children("*", "Light3D", true, false)


func versioita() -> int:
	return _piirretyt.size()


## Ruutu ilman 3D:tä: maailma ehtii päivittyä kameran ympärille (metsän lohkot). Kutsu kuva() heti perään.
func tyhja() -> void:
	var ruudut := _ruudut().filter(func(vp: Viewport) -> bool: return not vp.disable_3d)
	for vp: Viewport in ruudut:
		vp.disable_3d = true
	await _puu.process_frame
	for vp: Variant in ruudut:
		if is_instance_valid(vp):
			vp.disable_3d = false


## Kuva kamerasta cam. Palaa, kun kaikki näkyvä on piirretty kerran.
func kuva(cam: Camera3D) -> void:
	var valot := _pistevalot()
	var tehty := _piirretyt.size()  # ennen tätä kuvaa
	var jono := []  # [kappale, uusia versioita]: nämä piiloon, muut piirtyvät heti
	for n in _kuvassa(cam):
		var uusia := 0
		for a: String in _versiot(n, valot):
			if not _piirretyt.has(a):
				_piirretyt[a] = true
				uusia += 1
		if uusia > 0:
			jono.append([n, uusia])
			RenderingServer.instance_set_layer_mask(n.get_instance(), 0)  # solmun oma layers ei muutu
	var i := 0
	while true:
		var tila := _era
		while i < jono.size() and tila > 0:
			_esiin(jono[i][0])
			tila -= jono[i][1]
			tehty += jono[i][1]
			i += 1
		if edistyi.is_valid():
			edistyi.call(tehty)
		var t := Time.get_ticks_msec()
		await _puu.process_frame
		t = Time.get_ticks_msec() - t
		if t < NOPEA_MS:
			_era = mini(_era * 2, suurin)
		elif t > HIDAS_MS:
			_era = maxi(1, _era / 2)
		if i >= jono.size():
			return


static func _esiin(n: Variant) -> void:
	if is_instance_valid(n):
		RenderingServer.instance_set_layer_mask(n.get_instance(), n.layers)


## Ruudut, joissa piirretään 3D:tä: pääikkuna ja esim. sisätila ikkunoissa.
func _ruudut() -> Array:
	return [_puu.root] + _puu.root.find_children("*", "SubViewport", true, false).filter(func(vp: SubViewport) -> bool:
		return vp.render_target_update_mode != SubViewport.UPDATE_DISABLED and vp.get_camera_3d() != null)


## Kappaleet, jotka ovat jonkin ruudun kuvassa.
func _kuvassa(cam: Camera3D) -> Array[GeometryInstance3D]:
	var ulos: Array[GeometryInstance3D] = []
	var idt := {}
	for vp: Viewport in _ruudut():
		var k := cam if vp == cam.get_viewport() else vp.get_camera_3d()
		for id in RenderingServer.instances_cull_convex(k.get_frustum(), k.get_world_3d().scenario):
			if idt.has(id):
				continue
			idt[id] = true
			var n := instance_from_id(id) as GeometryInstance3D
			if n != null and n.is_visible_in_tree():
				ulos.append(n)
	return ulos


## Palavat piste- ja kohdevalot: [alue, versio].
func _pistevalot() -> Array:
	var ulos := []
	for v: Variant in _valot:
		if is_instance_valid(v) and v.is_visible_in_tree() and v is not DirectionalLight3D:
			ulos.append([v.global_transform * v.get_aabb(), "%s%s" % [v.get_class(), v.shadow_enabled]])
	return ulos


## Kappaleen varjostimien versiot: pinta tarvitsee oman version jokaiselle valotyypille, joka siihen osuu, ja jokaisessa
## 3D-maailmassa (repun hahmokuvassa ei ole usvaa eikä varjoja).
func _versiot(n: GeometryInstance3D, valot: Array) -> Array:
	var laatikko := n.global_transform * n.get_aabb()
	var valossa := {}
	for v: Array in valot:
		if laatikko.intersects(v[0]):
			valossa[v[1]] = true
	var tyypit := valossa.keys()
	tyypit.sort()
	var perus := "%s %s %d" % [n.get_class(), tyypit, n.get_world_3d().get_instance_id()]
	return _kappaleen_avaimet(n).map(func(a: String) -> String: return perus + a)


func _kappaleen_avaimet(n: GeometryInstance3D) -> Array:
	var id := n.get_instance_id()
	if not _kappaleet.has(id):
		var ulos := []
		for m in _materiaalit(n):
			var mid: int = 0 if m == null else m.get_instance_id()
			if not _avaimet.has(mid):
				_avaimet[mid] = _avain(m)
			if not _avaimet[mid] in ulos:
				ulos.append(_avaimet[mid])
		_kappaleet[id] = ulos
	return _kappaleet[id]


## Sama avain = sama varjostin. Vakiomateriaalin varjostimen määräävät sen valinnat (kytkimet ja tilat) ja se, mitkä
## tekstuurit ovat käytössä; värit ja luvut ovat vain arvoja.
static func _avain(m: Variant) -> String:
	if m is ShaderMaterial:
		return "" if m.shader == null else str(m.shader.get_instance_id())
	if m is not BaseMaterial3D:
		return "" if m == null else m.get_class()
	var osat := PackedStringArray()
	for p: Dictionary in m.get_property_list():
		if p.usage & PROPERTY_USAGE_STORAGE == 0 or String(p.name).begins_with("resource_"):
			continue
		if p.type in [TYPE_BOOL, TYPE_INT] and p.name != "render_priority":
			osat.append(str(m.get(p.name)))
		elif p.type == TYPE_OBJECT:
			osat.append("t" if m.get(p.name) != null else "-")
	return "".join(osat)


static func _materiaalit(n: GeometryInstance3D) -> Array:
	if n.material_override != null:
		return [n.material_override]
	var verkko: Mesh = null
	if n is MeshInstance3D or n is CPUParticles3D:
		verkko = n.mesh
	elif n is MultiMeshInstance3D and n.multimesh != null:
		verkko = n.multimesh.mesh
	if verkko == null:
		return [null]
	var ulos := []
	for s in verkko.get_surface_count():
		var m: Material = n.get_surface_override_material(s) if n is MeshInstance3D else null
		ulos.append(m if m != null else verkko.surface_get_material(s))
	return ulos
