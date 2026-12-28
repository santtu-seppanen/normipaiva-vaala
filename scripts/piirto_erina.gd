extends RefCounted
## Kuva piirretään erissä: kappaleet tulevat näkyviin muutama uusi materiaali kerrallaan. Selaimessa jokainen uusi materiaali
## kääntää varjostimensa pääsäikeessä, ja kerralla piirretty piha pysäytti sivun puoleksi minuutiksi (Windows, Direct3D).
## Chrome näyttää "Sivu ei vastaa", kun sivu ei ole vastannut noin 15 sekuntiin. Erä kasvaa, kun ruutu on nopea.

const NOPEA_MS := 1200
const HIDAS_MS := 2500
const ALKU := 8

var _puu: SceneTree
var _era := ALKU  # uusia materiaaleja ruudussa; säilyy kuvasta toiseen


func _init(puu: SceneTree) -> void:
	_puu = puu


## Ruutu ilman kappaleita: maailma ehtii päivittyä kameran ympärille (metsän lohkot). Kutsu kuva() heti perään.
func tyhja() -> void:
	for n in _nakyvat():
		RenderingServer.instance_set_layer_mask(n.get_instance(), 0)  # solmun oma layers ei muutu, ja kuva() palauttaa sen
	await _puu.process_frame


func _nakyvat() -> Array:
	return _puu.root.find_children("*", "GeometryInstance3D", true, false).filter(
		func(n: GeometryInstance3D) -> bool: return n.is_visible_in_tree())


## Kuva nykyisestä kamerasta. Palaa, kun kaikki näkyvä on piirretty kerran.
func kuva() -> void:
	var nahty := {}
	var jono := []  # [kappale, uusia materiaaleja]
	for n: GeometryInstance3D in _nakyvat():
		var uusia := 0
		for m in _materiaalit(n):
			if not nahty.has(m):
				nahty[m] = true
				uusia += 1
		jono.append([n, uusia])
		RenderingServer.instance_set_layer_mask(n.get_instance(), 0)
	var i := 0
	while i < jono.size():
		var tila := _era
		while i < jono.size() and (tila > 0 or jono[i][1] == 0):
			var n: Variant = jono[i][0]
			if is_instance_valid(n):
				RenderingServer.instance_set_layer_mask(n.get_instance(), n.layers)
			tila -= jono[i][1]
			i += 1
		var t := Time.get_ticks_msec()
		await _puu.process_frame
		t = Time.get_ticks_msec() - t
		if t < NOPEA_MS:
			_era *= 2
		elif t > HIDAS_MS:
			_era = maxi(1, _era / 2)


static func _materiaalit(n: GeometryInstance3D) -> Array:
	if n.material_override != null:
		return [n.material_override]
	var verkko: Mesh = null
	if n is MeshInstance3D:
		verkko = n.mesh
	elif n is MultiMeshInstance3D and n.multimesh != null:
		verkko = n.multimesh.mesh
	elif n is CPUParticles3D:
		verkko = n.mesh
	if verkko == null:
		return [n]
	var ulos := []
	for s in verkko.get_surface_count():
		var m: Material = n.get_surface_override_material(s) if n is MeshInstance3D else null
		ulos.append(m if m != null else verkko.surface_get_material(s))
	return ulos
