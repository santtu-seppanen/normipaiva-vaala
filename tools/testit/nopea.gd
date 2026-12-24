extends Node
## Nopea testiajo (--nopea, main.gd): minipelien omien 3D-näkymien (SubViewport) piirto pois, kun ruudun piirto on pois
## (RenderingServer.render_loop_enabled), ja takaisin päälle kuvan ajaksi (testin _snap tai ruutu.gd kytkee piirron).
## Moottori piirtää ruudun --nopea-ajossakin aina, kun resursseja syntyy tai muuttuu, ja päänäkymän 3D on silloin pois,
## mutta alaruudut piirtyivät: penkkareissa 820 ms ruutua kohden, ilman niitä 19 ms (2026-12-23).
## Kerran piirrettävät näkymät (UPDATE_ONCE: etiketit, kartta) saavat piirtyä tavalliseen tapaan.

var _nakymat: Array[SubViewport] = []
var _paalla := false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	process_priority = -1000  # ennen pelin solmuja: kuvan ruudulla näkymät ovat jo päällä
	get_tree().node_added.connect(_uusi)


func _uusi(n: Node) -> void:
	if n is SubViewport and not (n as SubViewport).disable_3d:
		_rekisteroi.call_deferred(n)  # pitäjä asettaa päivitystavan vielä samassa ruudussa


func _rekisteroi(n: Variant) -> void:
	if not is_instance_valid(n):
		return
	var vp := n as SubViewport
	if vp.render_target_update_mode == SubViewport.UPDATE_ONCE:
		return
	_nakymat.append(vp)
	vp.disable_3d = not RenderingServer.render_loop_enabled


func _process(_delta: float) -> void:
	var paalle := RenderingServer.render_loop_enabled
	if paalle == _paalla:
		return
	_paalla = paalle
	_nakymat = _nakymat.filter(func(v: Variant) -> bool: return is_instance_valid(v))
	for vp in _nakymat:
		vp.disable_3d = not paalle
