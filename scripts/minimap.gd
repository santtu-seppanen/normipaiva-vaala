extends Control
## GTA-tyylinen tutka: pelaaja keskellä, pohjoinen ylös, näyttää ympäristön RANGE metrin säteellä.
## Tiet, metsät, pellot, vesistöt, tavoite ja laavu. Kaukana olevat merkit näytetään reunalla.

const Mokki := preload("res://scripts/mokki.gd")

const SIZE_PX := 210.0
const RANGE := 320.0  # metriä keskeltä reunaan
const FAR_RANGE := 450.0  # vireys-tilan palkinto (main.gd _stat_effects): tutka näkee kauemmas

var player: Node3D
var nimismies: Node3D  # jalan jahtaava nimismies (Vaala, mökki): sama pylpyrä
var mokki: Node3D
var game: Node  # main.gd: cache_markers()
## Vaalan mopomatka (main.gd asettaa): vaala.gd, mopo ja onko pelaaja Vaalan maailmassa.
var vaala: Node3D
var vaala_mopo: Node3D
var vaala_on := false
const VAALA_RANGE := 220.0
const VAALA_TEX_SCALE := 0.5
## Kaksi karttaa (Neittävä ja Vaala, vaala.gd alue): kummallekin oma tekstuuri, [tekstuuri, origo] alueen mukaan.
var _vaala_texs := {}
## Kajaanin kartta (main.gd, tila in_kajaani): kajaani.gd, jonka leivottu kuva (1 px = 1 m) piirretään tutkaan.
var city: Node3D
const CITY_RANGE := 220.0
var _vaala_building := {}

## Staattinen kartta (pellot, metsät, vedet, tiet, rakennukset) piirretään kerran tekstuuriksi (SubViewport) ja
## joka ruudulla näytetään vain pelaajan ympärille leikattu pala. Ennen kartta piirrettiin kokonaan uudelleen joka
## ruudulla (satoja monikulmioita ja polyviivoja, pisteet muunnettuna GDScriptillä), mikä vei heikolla koneella
## yli puolet ruudun ajasta. TEX_SCALE = tekstuuripikseliä metriä kohti.
const TEX_SCALE := 0.5

class _Painter extends Control:
	var fn: Callable

	func _draw() -> void:
		fn.call(self)


var mokki_forage: Array = []  # Santun kertomat marja- ja sienipaikat (main.gd), tyhjä = ei näytetä
## Tutkan säde (RANGE tai FAR_RANGE).
var range_m := RANGE:
	set(v):
		range_m = v
		_k = (SIZE_PX / 2.0) / v
var _k := (SIZE_PX / 2.0) / RANGE
var _center := Vector2.ONE * SIZE_PX / 2.0
var _origin := Vector2.ZERO  # pelaajan paikka metreinä


func _ready() -> void:
	custom_minimum_size = Vector2.ONE * SIZE_PX
	size = custom_minimum_size
	clip_contents = true
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _process(_delta: float) -> void:
	queue_redraw()


func _w(v: Vector3) -> Vector2:
	return (Vector2(v.x, v.z) - _origin) * _k + _center


## Piirtää paint-kutsun SubViewportissa kerran ja palauttaa valmiin tekstuurin.
func _render(tex_size: Vector2i, paint: Callable) -> Texture2D:
	var vp := SubViewport.new()
	vp.size = tex_size
	vp.transparent_bg = false
	vp.disable_3d = true
	vp.render_target_update_mode = SubViewport.UPDATE_ONCE
	var painter := _Painter.new()
	painter.fn = paint
	painter.size = Vector2(tex_size)
	vp.add_child(painter)
	add_child(vp)
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	return vp.get_texture()


## Tekstuurin alue ruudulle. Kartan reunalla lähdealue ylittää tekstuurin: vain tekstuurin sisälle jäävä osa piirretään
## samassa mittakaavassa ja loppu täytetään taustavärillä (muuten reunapikselit venyisivät raidoiksi ja kartta liukuisi
## pelaajan merkin alta).
func _draw_tex_region(tex: Texture2D, src: Rect2, bg: Color) -> void:
	var full := Rect2(Vector2.ZERO, size)
	var clipped := src.intersection(Rect2(Vector2.ZERO, tex.get_size()))
	if clipped.size.x <= 0.0 or clipped.size.y <= 0.0:
		draw_rect(full, bg)
		return
	if clipped.size.is_equal_approx(src.size):
		draw_texture_rect_region(tex, full, src)
		return
	draw_rect(full, bg)
	var k := size / src.size
	draw_texture_rect_region(tex, Rect2((clipped.position - src.position) * k, clipped.size * k), clipped)


func _draw() -> void:
	if player != null:
		_origin = Vector2(player.global_position.x, player.global_position.z)
	if city != null and player != null:
		_draw_city()
		return
	if vaala_on and vaala != null and player != null:
		_draw_vaala()
		return
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.35, 0.45, 0.28, 0.9))
	if _nimismies_ok():
		_police_icon(_clamp_edge(_w(nimismies.global_position)))
	if player != null:
		var fwd3 := -player.global_transform.basis.z
		var f := Vector2(fwd3.x, fwd3.z).normalized()
		var r := f.orthogonal()
		var p := _center
		draw_colored_polygon(PackedVector2Array([p + f * 8.0, p - f * 5.0 + r * 5.0, p - f * 5.0 - r * 5.0]), Color.WHITE)
	draw_rect(Rect2(Vector2.ZERO, size), Color(0, 0, 0, 0.85), false, 3.0)
	draw_string(ThemeDB.fallback_font, Vector2(size.x / 2.0 - 4, 14), "N", HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color.WHITE)


## Kajaanin tutka: leivottu kartta pelaajan ympäriltä, pohjoinen ylös; asema (J) ja Pitkä Taneli (T) merkkeinä.
func _draw_city() -> void:
	var tex: Texture2D = city.map_texture()
	var gr: Rect2 = city.grid_rect()
	var lp: Vector3 = city.to_local(player.global_position)
	var src := Rect2(Vector2(lp.x, lp.z) - gr.position - Vector2.ONE * CITY_RANGE, Vector2.ONE * CITY_RANGE * 2.0)
	_draw_tex_region(tex, src, Color(0.55, 0.68, 0.45))
	var k := (SIZE_PX / 2.0) / CITY_RANGE
	var to_px := func(q: Vector3) -> Vector2: return (Vector2(q.x, q.z) - Vector2(lp.x, lp.z)) * k + _center
	if city.platform_board != Vector3.ZERO:
		_marker(to_px.call(city.platform_board), Color(0.3, 0.6, 1.0), "J")
	if city.spots.has("taneli"):
		_marker(to_px.call(city.spots.taneli[0]), Color(1.0, 0.8, 0.2), "T")
	var fwd3 := -player.global_transform.basis.z
	var f := Vector2(fwd3.x, fwd3.z).normalized()
	var r := f.orthogonal()
	var p := _center
	draw_colored_polygon(PackedVector2Array([p + f * 8.0, p - f * 5.0 + r * 5.0, p - f * 5.0 - r * 5.0]), Color(0.9, 0.1, 0.1))
	draw_rect(Rect2(Vector2.ZERO, size), Color(0, 0, 0, 0.85), false, 3.0)
	draw_string(ThemeDB.fallback_font, Vector2(size.x / 2.0 - 4, 14), "N", HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color.BLACK)
	draw_string(ThemeDB.fallback_font, Vector2(8, size.y - 8), "KAJAANI", HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color.BLACK)


## Vaalan matkan tutka (mopolla tai jalan): Vaalan maailman kartta pelaajan ympäriltä, pohjoinen ylös.
func _draw_vaala() -> void:
	var k := (SIZE_PX / 2.0) / VAALA_RANGE
	var lp: Vector3 = vaala.to_local(player.global_position)
	var o := Vector2(lp.x, lp.z)
	var vl := func(p: Vector2) -> Vector2: return (p - o) * k + _center
	var alue: String = vaala.alue
	if not _vaala_texs.has(alue):
		if not _vaala_building.get(alue, false):
			_vaala_building[alue] = true
			_bake_vaala()
		draw_rect(Rect2(Vector2.ZERO, size), Color(0.2, 0.3, 0.16, 0.95))
	else:
		var tx: Array = _vaala_texs[alue]
		var src := Rect2((o - (tx[1] as Vector2)) * VAALA_TEX_SCALE - Vector2.ONE * VAALA_RANGE * VAALA_TEX_SCALE,
			Vector2.ONE * 2.0 * VAALA_RANGE * VAALA_TEX_SCALE)
		_draw_tex_region(tx[0], src, Color(0.2, 0.3, 0.16, 0.95))
	var marks := [] if alue == "neittava" else [[vaala.siitari, Color(0.7, 0.1, 0.08), "S"]]
	var tavoitteet := []  # arki.gd merkit: piirretään muiden päälle valkoisella reunalla
	# Rajan merkki: Neittävän kartassa itään Vaalaan (B), Vaalan kartassa paluuviiva Neittävälle.
	if alue == "neittava":
		marks.append([vaala.RAJA_B, Color(0.95, 0.85, 0.2), "V"])
	elif alue == "vaala" and game != null and game.mopo_trip != null:
		marks.append([game.mopo_trip.raja_point(), Color(0.95, 0.85, 0.2), "N"])
	if vaala.kmarket_door != Vector3.ZERO:
		marks.append([Vector2(vaala.kmarket_door.x, vaala.kmarket_door.z), Color(1.0, 0.5, 0.0), "K"])
	if vaala.station_door != Vector3.ZERO:
		marks.append([Vector2(vaala.station_door.x, vaala.station_door.z), Color(0.2, 0.4, 0.8), "J"])
	if vaala.lava_door != Vector3.ZERO:
		marks.append([Vector2(vaala.lava_door.x, vaala.lava_door.z), Color(0.6, 0.15, 0.1), "L"])
	if vaala.satama_door != Vector3.ZERO:
		marks.append([Vector2(vaala.satama_door.x, vaala.satama_door.z), Color(0.15, 0.35, 0.7), "V"])
	if vaala._zabuki != Vector3.INF:
		marks.append([Vector2(vaala._zabuki.x, vaala._zabuki.z), Color(0.95, 0.7, 0.15), "Z"])
	if vaala.door_pos("apteekki") != Vector3.ZERO:
		var ad: Vector3 = vaala.door_pos("apteekki")
		marks.append([Vector2(ad.x, ad.z), Color(0.1, 0.55, 0.25), "A"])
	if alue != "vaala":
		marks.append([Vector2(vaala.mokki_mopo.x, vaala.mokki_mopo.z), Color(0.8, 0.15, 0.1), "P"])
	# Mökin pihan kohteet (mokki.gd, paikallinen kehys; Mokki.to_map2 = Vaalan kehys), kun mökki on rakennettu.
	if mokki != null and mokki.built and alue != "vaala":
		for m in [[Mokki.SAUNA_LOCAL, Color(0.55, 0.3, 0.16), "S"], [Mokki.TUB_LOCAL, Color(0.2, 0.5, 0.55), "A"],
				[Mokki.KITCHEN_LOCAL, Color(0.6, 0.72, 0.82), "K"], [Mokki.DART_LOCAL, Color(0.85, 0.15, 0.1), "Ti"],
				[Mokki.DOCK_LOCAL, Color(0.5, 0.38, 0.24), "L"],
				[Mokki.HUNT_LOCAL, Color(0.3, 0.24, 0.15), "R"]]:
			var l3: Vector3 = m[0]
			marks.append([Mokki.to_map2(Vector2(l3.x, l3.z)), m[1], m[2]])
		if game != null and game.terva_merkitty:  # Santun merkkaama tervahauta metsässä
			marks.append([Mokki.to_map2(Vector2(Mokki.TERVA_LOCAL.x, Mokki.TERVA_LOCAL.z)), Color(0.2, 0.15, 0.1), "Te"])
		if game != null and game.kalle_keikka != null:  # Kallen kantokeikka: tavarat (Ta) tai pannu (Pa), #162
			for km in game.kalle_keikka.merkit():
				marks.append([Mokki.to_map2(km[0]), km[1], km[2]])
		if game != null and game.has_method("rikos_osa"):  # Neittävä Golf: Joni (G), kadonneet pallot ja klubitalo
			for gm: Array in game.rikos_osa("porukka_golf").merkit():
				marks.append([Mokki.to_map2(Vector2(gm[0].x, gm[0].z)), gm[1], gm[2]])
		if game != null and game.get("_beast") != null and is_instance_valid(game._beast) and game.quests.tarina.lippu("yovahti_tehty"):
			var bl: Vector3 = game.mokki.to_local(game._beast.global_position)  # Esan petokartta: karhu (Ka) tai susi (Su)
			marks.append([Mokki.to_map2(Vector2(bl.x, bl.z)), Color(0.75, 0.2, 0.12), "Ka" if game._beast.kind == "karhu" else "Su"])
		if game != null and game.arki != null:  # ensimmäisen illan tavoite (!) ja hommapäivän hommat (H), arki.gd merkit
			for am in game.arki.merkit():
				var a3: Vector3 = am[0]
				tavoitteet.append([Mokki.to_map2(Vector2(a3.x, a3.z)), am[1], am[2]])
		for f in mokki_forage:
			if not f.taken:
				var fp: Vector2 = vl.call(Mokki.to_map2(f.local))
				if Rect2(Vector2.ZERO, size).has_point(fp):
					draw_circle(fp, 3.0, Mokki.FORAGE_COLORS[f.kind])
	for m in marks:
		_marker(_clamp_edge(vl.call(m[0])), m[1], m[2])
	# Tavoitteet (ensimmäisen illan "!" ja hommien H) erottuvat mökin pihan tiheistä merkeistä: muiden päällä ja reunalla.
	for m in tavoitteet:
		var tp: Vector2 = _clamp_edge(vl.call(m[0]))
		draw_circle(tp, 9.0, Color.WHITE)
		_marker(tp, m[1], m[2])
	if game != null:
		for m in game.cache_markers():
			if m[0] == "vaala" and alue != "neittava":
				_cache_icon(_clamp_edge(vl.call(m[1])))
	if vaala_mopo != null and vaala_mopo != player:
		var mp: Vector3 = vaala.to_local(vaala_mopo.global_position)
		_mopo_icon(_clamp_edge(vl.call(Vector2(mp.x, mp.z))))
	if _nimismies_ok():
		var np: Vector3 = vaala.to_local(nimismies.global_position)
		_police_icon(_clamp_edge(vl.call(Vector2(np.x, np.z))))
	var fwd3 := vaala.global_transform.basis.inverse() * (-player.global_transform.basis.z)
	var f := Vector2(fwd3.x, fwd3.z).normalized()
	var r := f.orthogonal()
	var p := _center
	draw_colored_polygon(PackedVector2Array([p + f * 8.0, p - f * 5.0 + r * 5.0, p - f * 5.0 - r * 5.0]), Color.WHITE)
	draw_rect(Rect2(Vector2.ZERO, size), Color(0, 0, 0, 0.85), false, 3.0)
	draw_string(ThemeDB.fallback_font, Vector2(size.x / 2.0 - 4, 14), "N", HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color.WHITE)


## Vaalan maailman staattinen tutkakartta tekstuuriksi (kerran): maankäyttö vaala.gd:n ruudukosta, mopotie, sivutiet,
## rata ja rakennukset.
func _bake_vaala() -> void:
	var alue: String = vaala.alue
	var nx: int = vaala._nx
	var nz: int = vaala._nz
	var cell: float = vaala._cell
	var lo := Vector2(vaala._x0, vaala._z0) - Vector2.ONE * cell / 2.0
	var tex_size := Vector2i((Vector2(nx, nz) * cell * VAALA_TEX_SCALE).ceil())
	var pal := [Color(0.2, 0.32, 0.16), Color(0.62, 0.6, 0.38), Color(0.45, 0.43, 0.3), Color(0.3, 0.5, 0.75),
		Color(0.4, 0.48, 0.32), Color(0.5, 0.5, 0.42), Color(0.5, 0.5, 0.42), Color(0.45, 0.42, 0.38)]
	var px := PackedByteArray()
	px.resize(nx * nz * 3)
	var codes: PackedByteArray = vaala._codes
	for q in nx * nz:
		var col: Color = pal[mini(codes[q], 7)]
		px[q * 3] = int(col.r * 255.0)
		px[q * 3 + 1] = int(col.g * 255.0)
		px[q * 3 + 2] = int(col.b * 255.0)
	var land := ImageTexture.create_from_image(Image.create_from_data(nx, nz, false, Image.FORMAT_RGB8, px))
	var kk := (SIZE_PX / 2.0) / VAALA_RANGE
	var wscale := VAALA_TEX_SCALE / kk
	var tp := func(p: Vector2) -> Vector2: return (p - lo) * VAALA_TEX_SCALE
	var data: Dictionary = vaala.data
	var paint := func(c: Control) -> void:
		c.draw_texture_rect(land, Rect2(Vector2.ZERO, Vector2(tex_size)), false)
		for bd in data.buildings:
			var bp := PackedVector2Array()
			for q in bd.pts:
				bp.append(tp.call(Vector2(q[0], q[1])))
			if bp.size() >= 3 and not Geometry2D.triangulate_polygon(bp).is_empty():
				c.draw_colored_polygon(bp, Color(0.62, 0.6, 0.56))
		for r in data.side_roads:
			var rp := PackedVector2Array()
			for q in r.pts:
				rp.append(tp.call(Vector2(q[0], q[1])))
			if rp.size() < 2:
				continue
			if r.kind == "rail":
				c.draw_polyline(rp, Color(0.25, 0.22, 0.2), 2.0 * wscale)
			elif r.hw in ["footway", "cycleway", "path", "pedestrian", "track"]:
				c.draw_polyline(rp, Color(0.8, 0.7, 0.55), 1.2 * wscale)
			else:
				# Suorat tiet kohteisiin: reunus ja täyttö (asfaltti vaalea, sora ruskea).
				var wd := 3.2 if r.hw == "secondary" else 2.6
				var gravel: bool = r.surface in ["unpaved", "dirt", "compacted"]
				c.draw_polyline(rp, Color(0.3, 0.26, 0.22), (wd + 1.4) * wscale)
				c.draw_polyline(rp, Color(0.78, 0.64, 0.42) if gravel else Color(0.95, 0.94, 0.88), wd * wscale)
		for br in data.branches:
			var bp := PackedVector2Array()
			for q in br.pts:
				bp.append(tp.call(Vector2(q[0], q[2])))
			c.draw_polyline(bp, Color(0.3, 0.26, 0.22), 4.4 * wscale)
			c.draw_polyline(bp, Color(0.78, 0.64, 0.42) if br.gravel else Color(0.95, 0.94, 0.88), 3.0 * wscale)
		# Järviseudun tiet (Nuojuankoskentie, Keskimmäisentie, Salmisentie: vaala.gd _plan_north) eivät ole tie.json:ssa.
		for nr in vaala.north_roads:
			var np := PackedVector2Array()
			for q: Vector2 in nr.pts:
				np.append(tp.call(q))
			c.draw_polyline(np, Color(0.3, 0.26, 0.22), 4.4 * wscale)
			c.draw_polyline(np, Color(0.95, 0.94, 0.88) if nr.asphalt else Color(0.78, 0.64, 0.42), 3.0 * wscale)
		# Mökin OSM-tiet kävelyalueella (Kaisuantie, Mökkiperäntie, kylän tiet ja asfaltoitu Neittäväntie): Vaalan
		# tieverkossa ei ole niitä. Tyyli kuten muilla teillä (asfaltti vaalea, sora ruskea), polut ohuita.
		for mr in (Mokki.map_data().roads if alue != "vaala" else []):
			var asph: bool = mr.type in ["tertiary", "secondary"]
			var fill_w := 3.0 if asph else (1.2 if mr.type in ["path", "footway"] else 2.2)
			for run: PackedVector2Array in Mokki.zone_runs(mr.pts):
				var rp := PackedVector2Array()
				for q in run:
					rp.append(tp.call(Mokki.to_map2(q)))
				c.draw_polyline(rp, Color(0.3, 0.26, 0.22), (fill_w + 1.4) * wscale)
				c.draw_polyline(rp, Color(0.95, 0.94, 0.88) if asph else Color(0.78, 0.64, 0.42), fill_w * wscale)
		# Pääreitti piirretään kuten muutkin tiet (asfaltti vaalea, sora ruskea), ei keltaisena ohjeena Siitariin.
		var line := PackedVector2Array()
		for q in data.road:
			line.append(tp.call(Vector2(q[0], q[2])))
		c.draw_polyline(line, Color(0.3, 0.26, 0.22), 4.4 * wscale)
		c.draw_polyline(line, Color(0.95, 0.94, 0.88), 3.0 * wscale)
	_vaala_texs[alue] = [await _render(tex_size, paint), lo]


## Tutkan ulkopuolella oleva merkki pysyy reunalla oikeassa suunnassa.
func _clamp_edge(p: Vector2) -> Vector2:
	var m := 9.0
	return Vector2(clampf(p.x, m, size.x - m), clampf(p.y, m, size.y - m))


func _nimismies_ok() -> bool:
	return nimismies != null and is_instance_valid(nimismies) and nimismies.is_inside_tree()


## Jahtaava poliisi: sininen vilkkuva pylpyrä valkoisella reunalla.
func _police_icon(p: Vector2) -> void:
	var flash := int(Time.get_ticks_msec() / 250) % 2 == 0
	var rad := 6.5 if flash else 5.0
	draw_circle(p, rad, Color(0.15, 0.35, 1.0))
	draw_arc(p, rad, 0, TAU, 16, Color.WHITE, 1.5)


## Rahakätkö: kultainen mk-merkki.
func _cache_icon(p: Vector2) -> void:
	draw_circle(p, 7.5, Color(0.1, 0.1, 0.1))
	draw_circle(p, 6.0, Color(1.0, 0.82, 0.15))
	draw_string(ThemeDB.fallback_font, p + Vector2(-ThemeDB.fallback_font.get_string_size("mk", HORIZONTAL_ALIGNMENT_LEFT, -1, 9).x / 2.0, 3.5), "mk", HORIZONTAL_ALIGNMENT_LEFT, -1, 9, Color.BLACK)


func _marker(p: Vector2, col: Color, txt: String) -> void:
	p = _clamp_edge(p)
	draw_circle(p, 7.0, col)
	draw_string(ThemeDB.fallback_font, p + Vector2(-4, 5), txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color.BLACK)


func _mopo_icon(p: Vector2) -> void:
	draw_circle(p, 8.0, Color(0.1, 0.55, 0.9))
	for o in [-3.5, 3.5]:
		draw_arc(p + Vector2(o, 1.5), 2.6, 0, TAU, 10, Color.WHITE, 1.3)
	draw_line(p + Vector2(-3.5, 1.5), p + Vector2(0, -2.5), Color.WHITE, 1.3)
	draw_line(p + Vector2(0, -2.5), p + Vector2(3.5, 1.5), Color.WHITE, 1.3)
