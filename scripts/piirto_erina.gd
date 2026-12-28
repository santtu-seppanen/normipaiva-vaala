extends RefCounted
## Kuva piirretään erissä: kappaleet tulevat näkyviin muutama uusi varjostin kerrallaan. Selain kääntää varjostimet
## pääsäikeessä, ja kerralla piirretty piha pysäytti sivun puoleksi minuutiksi (Windows, Direct3D). Chrome näyttää
## "Sivu ei vastaa", kun sivu ei ole vastannut noin 15 sekuntiin. Mittaus: tools/testit/selain_mittaus.py.

const NOPEA_MS := 1200  # nopean ruudun jälkeen erä kasvaa, hitaan jälkeen pienenee
const HIDAS_MS := 2500
const ALKU := 4
const SUURIN := 6  # yhdestä varjostimesta tulee 2–5 ohjelmaa (väri, varjo, lisävalo), hitaimmillaan 0,5 s ohjelma

var _puu: SceneTree
var _era := ALKU  # uusia varjostimia ruudussa; säilyy kuvasta toiseen
var _avaimet := {}  # materiaali -> varjostimen avain
var _piirretyt := {}  # versiot, jotka ovat jo olleet kuvassa
var edistyi := Callable()  # kutsutaan ennen joka erää: montako versiota on sen jälkeen piirretty


func _init(puu: SceneTree) -> void:
	_puu = puu


func versioita() -> int:
	return _piirretyt.size()


## Ruutu ilman kappaleita: maailma ehtii päivittyä kameran ympärille (metsän lohkot). Kutsu kuva() heti perään.
func tyhja() -> void:
	var piilossa := _nakyvat()
	for n: GeometryInstance3D in piilossa:
		RenderingServer.instance_set_layer_mask(n.get_instance(), 0)  # solmun oma layers ei muutu
	await _puu.process_frame
	for n: Variant in piilossa:  # kaikki takaisin: osa on voinut kadota näkyvistä, eikä kuva() silloin koske niihin
		_esiin(n)


## Kuva kamerasta cam. Palaa, kun kaikki näkyvä on piirretty kerran.
func kuva(cam: Camera3D) -> void:
	var rajat := [cam.get_frustum()]
	for vp: SubViewport in _puu.root.find_children("*", "SubViewport", true, false):  # esim. sisätila ikkunoissa
		if vp.render_target_update_mode != SubViewport.UPDATE_DISABLED and vp.get_camera_3d() != null:
			rajat.append(vp.get_camera_3d().get_frustum())
	var valot := _pistevalot()
	var jono := []  # [kappale, uusia varjostimia]
	var tehty := _piirretyt.size()  # ennen tätä kuvaa
	for n: GeometryInstance3D in _nakyvat():
		var uusia := 0
		if rajat.any(_kuvassa.bind(n)):
			for a in _varjostimet(n, valot):
				if not _piirretyt.has(a):
					_piirretyt[a] = true
					uusia += 1
		jono.append([n, uusia])
		RenderingServer.instance_set_layer_mask(n.get_instance(), 0)
	var i := 0
	while i < jono.size():
		var tila := _era
		while i < jono.size() and (tila > 0 or jono[i][1] == 0):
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
			_era = mini(_era * 2, SUURIN)
		elif t > HIDAS_MS:
			_era = maxi(1, _era / 2)


static func _esiin(n: Variant) -> void:
	if is_instance_valid(n):
		RenderingServer.instance_set_layer_mask(n.get_instance(), n.layers)


func _nakyvat() -> Array:
	return _puu.root.find_children("*", "GeometryInstance3D", true, false).filter(
		func(n: GeometryInstance3D) -> bool: return n.is_visible_in_tree())


static func _kuvassa(rajat: Array[Plane], n: GeometryInstance3D) -> bool:
	var laatikko := n.global_transform * n.get_aabb()
	for r in rajat:  # normaalit ulospäin
		if r.is_point_over(laatikko.get_support(-r.normal)):
			return false
	return true


## Palavat piste- ja kohdevalot: [alue, versio].
func _pistevalot() -> Array:
	var ulos := []
	for v: Light3D in _puu.root.find_children("*", "Light3D", true, false):
		if v.is_visible_in_tree() and v is not DirectionalLight3D:
			ulos.append([v.global_transform * v.get_aabb(), "%s%s" % [v.get_class(), v.shadow_enabled]])
	return ulos


## Kappaleen varjostimien versiot: pinta tarvitsee oman version jokaiselle valotyypille, joka siihen osuu, ja jokaisessa
## 3D-maailmassa (repun hahmokuvassa ei ole usvaa eikä varjoja).
func _varjostimet(n: GeometryInstance3D, valot: Array) -> Array:
	var laatikko := n.global_transform * n.get_aabb()
	var valossa := {}
	for v: Array in valot:
		if laatikko.intersects(v[0]):
			valossa[v[1]] = true
	var tyypit := valossa.keys()
	tyypit.sort()
	tyypit.append(n.get_world_3d().get_instance_id())
	var ulos := []
	for m in _materiaalit(n):
		if not _avaimet.has(m):
			_avaimet[m] = _avain(m)
		ulos.append("%s %s %s" % [n.get_class(), _avaimet[m], tyypit])
	return ulos


## Sama avain = sama varjostin. Vakiomateriaalin varjostimen määräävät sen valinnat (kytkimet ja tilat) ja se, mitkä
## tekstuurit ovat käytössä; värit ja luvut ovat vain arvoja.
static func _avain(m: Variant) -> Variant:
	if m is ShaderMaterial:
		return m.shader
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
