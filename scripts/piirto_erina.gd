extends RefCounted
## Kuva piirretään erissä: ruudussa on vain muutama kappale, joiden varjostimia ei ole vielä käännetty, ja muut ovat piilossa.
## Selain kääntää varjostimet pääsäikeessä, ja kerralla piirretty piha pysäytti sivun puoleksi minuutiksi (Windows,
## Direct3D). Chrome näyttää "Sivu ei vastaa", kun sivu ei ole vastannut noin 15 sekuntiin. Valmiiksi piirretty menee takaisin
## piiloon: koko pihan piirto joka erässä vei ohjelmistopiirrolla 3–4 s ruudulta. Mittaus: tools/testit/selain_mittaus.py.

const NOPEA_MS := 1200  # nopean ruudun jälkeen erä kasvaa, hitaan jälkeen pienenee
const HIDAS_MS := 2500
const ALKU := 4

const SUURIN := 6  # erän koko versioina: ensimmäisellä kerralla versiosta tulee 2–5 ohjelmaa (väri, varjo, lisävalo)
const YMPARISTO := 500.0  # m: kameran ympäriltä piiloon myös kuvan ulkopuoliset, jotka heittäisivät varjon kuvaan
const PAINO := 4000  # pitkä varjostin vie erästä yhden lisää näin montaa merkkiä kohti (vaatteet 2–5 s, muut yleensä alle 0,3 s)
var edistyi := Callable()  # kutsutaan ennen joka erää: montako versiota on sen jälkeen piirretty
var _puu: SceneTree
var _era := ALKU  # uusia versioita ruudussa; säilyy kuvasta toiseen
var _avaimet := {}  # materiaalin id -> varjostimen avain
var _painot := {}  # avain -> montako versiota erästä se vie
var _kappaleet := {}  # kappaleen id -> sen materiaalien avaimet
var _piirretyt := {}  # versiot, jotka ovat jo olleet kuvassa
var _piilossa := {}  # kappaleen id -> kappale, kunnes valmis()
var _valot := []  # kuvassa palavat piste- ja kohdevalot: [alue, versio, maailma]


func _init(puu: SceneTree) -> void:
	_puu = puu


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


## Kuva kamerasta cam. Palaa, kun kaikki näkyvä on piirretty kerran; kappaleet jäävät piiloon, kunnes kutsutaan valmis().
## Kappaleet katsotaan joka ruudussa juuri ennen piirtoa, koska peli luo ja vaihtaa niitä ruudun aikana (metsän lohkot,
## lähi- ja kaukomallit).
func kuva(cam: Camera3D) -> void:
	var katsottu := {}  # tästä kuvasta jo piirretyt
	var ruudussa: Array[GeometryInstance3D] = []
	while true:
		await RenderingServer.frame_pre_draw
		for n: Variant in ruudussa:
			if is_instance_valid(n):
				_piiloon(n)
		ruudussa.clear()
		var tila := _era
		var odottaa := false
		var kuvassa := _kuvassa(cam)
		for id: int in kuvassa:
			if katsottu.has(id):
				continue
			var n: GeometryInstance3D = kuvassa[id]
			var paino := 0
			var uudet := []
			var versiot := _versiot(n)
			for a: String in versiot:
				if not _piirretyt.has(a):
					uudet.append(a)
					paino += versiot[a]
			if not ruudussa.is_empty() and paino > maxi(tila, 0):  # ensimmäinen uusi mahtuu aina, myös erää painavampi
				odottaa = true
				_piiloon(n)
				continue
			katsottu[id] = true
			if uudet.is_empty():
				_piiloon(n)
				continue
			for a: String in uudet:
				_piirretyt[a] = true
			tila -= paino
			ruudussa.append(n)
			_piilossa.erase(id)
			_esiin(n)
		_ymparisto_piiloon(cam, kuvassa)
		if edistyi.is_valid():
			edistyi.call(_piirretyt.size())
		var t := Time.get_ticks_msec()
		await RenderingServer.frame_post_draw
		t = Time.get_ticks_msec() - t
		if t < NOPEA_MS:
			_era = mini(_era * 2, SUURIN)
		elif t > HIDAS_MS:
			_era = maxi(1, _era / 2)
		if not odottaa:
			for n: Variant in ruudussa:
				if is_instance_valid(n):
					_piiloon(n)
			return


## Kaikki esiin ja yksi kokonainen kuva pelin kamerasta.
func valmis() -> void:
	await RenderingServer.frame_pre_draw
	for n: Variant in _piilossa.values():
		_esiin(n)
	_piilossa.clear()
	await RenderingServer.frame_post_draw


func _piiloon(n: GeometryInstance3D) -> void:
	if not _piilossa.has(n.get_instance_id()):
		_piilossa[n.get_instance_id()] = n
		RenderingServer.instance_set_layer_mask(n.get_instance(), 0)  # solmun oma layers ei muutu


func _ymparisto_piiloon(cam: Camera3D, kuvassa: Dictionary) -> void:
	var alue := AABB(cam.global_position, Vector3.ZERO).grow(YMPARISTO)
	for id in RenderingServer.instances_cull_aabb(alue, cam.get_world_3d().scenario):
		if _piilossa.has(id) or kuvassa.has(id):
			continue
		var n := instance_from_id(id) as GeometryInstance3D
		if n != null and n.is_visible_in_tree():
			_piiloon(n)


static func _esiin(n: Variant) -> void:
	if is_instance_valid(n):
		RenderingServer.instance_set_layer_mask(n.get_instance(), n.layers)


## Ruudut, joissa piirretään 3D:tä: pääikkuna ja esim. sisätila ikkunoissa.
func _ruudut() -> Array:
	return [_puu.root] + _puu.root.find_children("*", "SubViewport", true, false).filter(func(vp: SubViewport) -> bool:
		return vp.render_target_update_mode != SubViewport.UPDATE_DISABLED and vp.get_camera_3d() != null)


## Kappaleet, jotka ovat jonkin ruudun kuvassa: id -> kappale. Samalla valot (_valot): moottori laskee kappaleen valoiksi vain ne,
## joiden alue on kuvassa.
func _kuvassa(cam: Camera3D) -> Dictionary:
	var ulos := {}
	_valot.clear()
	for vp: Viewport in _ruudut():
		var k := cam if vp == cam.get_viewport() else vp.get_camera_3d()
		for id in RenderingServer.instances_cull_convex(k.get_frustum(), k.get_world_3d().scenario):
			if ulos.has(id):
				continue
			var o := instance_from_id(id) as VisualInstance3D
			if o == null or not o.is_visible_in_tree():
				continue
			if o is GeometryInstance3D:
				if _etaisyydella(o, k.global_position):
					ulos[id] = o
			elif o is Light3D and o is not DirectionalLight3D:
				_valot.append([o.global_transform * o.get_aabb(), "%s%s" % [o.get_class(), o.shadow_enabled], o.get_world_3d()])
	return ulos


## Onko katsoja kappaleen näkyvyysetäisyydellä? Muuten kappaletta ei piirretä, eivätkä sen varjostimet käänny vielä.
static func _etaisyydella(n: GeometryInstance3D, katsoja: Vector3) -> bool:
	var e := katsoja.distance_to(_laatikko(n).get_center())
	return e >= n.visibility_range_begin and (n.visibility_range_end <= 0.0 or e <= n.visibility_range_end)


## Kappaleen rajauslaatikko maailmassa. Metsän lohkoilla on oma (custom_aabb), koska varjostin siirtää puut paikoilleen.
static func _laatikko(n: GeometryInstance3D) -> AABB:
	return n.global_transform * (n.custom_aabb if n.custom_aabb.has_volume() else n.get_aabb())


## Kappaleen varjostimien versiot: pinta tarvitsee oman version jokaiselle valotyypille, joka siihen osuu, ja jokaisessa
## 3D-maailmassa (repun hahmokuvassa ei ole usvaa eikä varjoja). Versio -> paino.
func _versiot(n: GeometryInstance3D) -> Dictionary:
	var laatikko := _laatikko(n)
	var valossa := {}
	for v: Array in _valot:
		if v[2] == n.get_world_3d() and laatikko.intersects(v[0]):
			valossa[v[1]] = true
	var tyypit := valossa.keys()
	tyypit.sort()
	var perus := "%s %s %d" % [n.get_class(), tyypit, n.get_world_3d().get_instance_id()]
	var ulos := {}
	for a: String in _kappaleen_avaimet(n):
		ulos[perus + a] = _painot[a]
	return ulos


func _kappaleen_avaimet(n: GeometryInstance3D) -> Array:
	var id := n.get_instance_id()
	if not _kappaleet.has(id):
		var ulos := []
		if n is Label3D or n is SpriteBase3D:  # materiaali on moottorin sisäinen: varjostimen määräävät solmun valinnat
			var a := str([n.shaded, n.double_sided, n.no_depth_test, n.fixed_size, n.billboard, n.alpha_cut, n.texture_filter])
			_painot[a] = 1
			_kappaleet[id] = [a]
			return _kappaleet[id]
		for m in _materiaalit(n):
			var mid: int = 0 if m == null else m.get_instance_id()
			if not _avaimet.has(mid):
				_avaimet[mid] = _avain(m)
				_painot[_avaimet[mid]] = 1 + (m.shader.code.length() / PAINO if m is ShaderMaterial and m.shader != null else 0)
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
