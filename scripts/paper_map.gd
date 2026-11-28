extends Control
## Paperikarttanäkymä (M): kellertävä paperi taitoksineen, maastokartan värit ja merkit,
## paikannimet, tienimet, kompassiruusu, mittakaava ja selite. Peli on pysäytettynä kun kartta on auki.
## Molemmat kartat zoomataan ja siirretään samalla tavalla: rulla zoomaa hiiren kohtaan, kello/toiminto (Q/E) tai
## kahden sormen nipistys zoomaa, W/A/S/D tai vetäminen siirtää, hyppy (välilyönti) keskittää pelaajaan, M tai Esc
## sulkee. Kyläkartalla klikkaus asettaa kompassin kohteen (tarttuu lähimpään merkkiin), klikkaus kohteen päälle tai
## oikea nappi poistaa sen.
## Mökillä ja Vaalan mopomatkalla kartta on yksi iso Neittävä–Vaala-kartta mopomatkan kehyksessä (vaala.gd:
## origo mökin osoitepisteessä, x itään, z etelään): mökin piha, tie Vaalaan ja Vaalan keskusta kohteineen.


const Mokki := preload("res://scripts/mokki.gd")
const Kolmio := preload("res://scripts/kolmiomittaus.gd")

const MAP_W := 600.0
const INK := Color(0.22, 0.16, 0.1)
const PAPER := Color(0.93, 0.88, 0.74)
const VAALA_MAASTO := "res://assets/vaala/neittava/maasto.bin"
const VAALA_TIE := "res://assets/vaala/neittava/tie.json"
const GASTHAUS_ID := 534430535  # vaala.gd
const VZOOM_MAX := 4.0  # px/m (Neittävä–Vaala)
const VZOOM_MAX_KYLA := 2.0  # kyläkartan talot ovat merkkejä, ei pohjia: tätä lähemmäs ei kannata
## Mopomatkan tilat (main.gd state), joissa näytetään Neittävä–Vaala-kartta.

var world: Node3D
var player: Node3D
var game: Node  # main.gd: stash_markers()
var mokki: Node3D
var mopo_trip: Node3D  # main.gd asettaa ensimmäisellä mopomatkalla
var city: Node3D  # Kajaani (main.gd, tila in_kajaani): leivottu kartta (kajaani.gd map_texture) kävelijän ympäriltä

var _view: Control
var _paper_tex: ImageTexture
var _tree_pts: PackedVector2Array = []
## Kompassin kohde maailman x/z-koordinaatteina.
var has_target := false
var target := Vector2.ZERO

const SNAP_PX := 14.0
var _vaala := false  # avattaessa: mökki tai Vaalan matka -> Neittävä–Vaala-kartta kyläkartan sijaan
var _vd := {}  # tie.json
## Kaksi karttaa: paperikartta piirtää pelaajan kartan (mopo_trip.world: "neittava" tai "vaala"), ladattu alue.
var _v_alue := "-"
var _vtex: ImageTexture  # tarkan maaston maankäyttökoodit (R8), piirretään vaala_kartta.gdshaderilla (_vland)
var _vland: Control  # maanpeite kartan alla (show_behind_parent), oma materiaali
var _vgrid := {}  # maastoruudukon nx, nz, x0, z0, cell
var _vcodes := PackedByteArray()
var _vtree_pts := PackedVector2Array()  # puumerkit metsään (Vaalan tapaan)
var _vaala_rect := Rect2()  # Neittävä–Vaala-kartan alue (kahden kartan rajaus, _vaala_load)
var _vgrid_rect := Rect2()  # maastoruudukon koko alue (maanpeitteen tekstuuri piirretään tähän)
const VROAD_HALF := 4.0  # Vaalan asfalttitien puolileveys (vaala.gd ROAD_HALF)
const VROAD_STREET_HALF := 2.75  # kapea asfalttikatu (vaala.gd STREET_HALF)
const VROAD_GRAVEL_HALF := 2.6
const VROAD_OUT := Color(0.45, 0.25, 0.1)
const VROAD_FILL := Color(0.98, 0.86, 0.4)
## Näkymä (molemmat kartat): _vrect = kartan alue (kyläkartalla maailman x/z, Vaalassa kehyksen x/z), _vcenter
## keskipiste samassa kehyksessä, _vzoom pikseliä metrille.
var _vrect := Rect2()
var _vbld_pts := PackedVector2Array()  # rakennusten kolmiot (kehyksen x/z), yksi piirtokutsu
var _vbld_idx := PackedInt32Array()
var _vbld_cols := PackedColorArray()
var _vpois: Array = []  # [nimi, paikka, laji, aina näkyvä]
var _vzoom := 0.3
const ZOOM_OPEN := 0.6  # kyläkartta avattaessa (px/m), pelaaja keskellä
var _vcenter := Vector2.ZERO


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false
	_paper_tex = _make_paper()
	_view = Control.new()
	_view.clip_contents = true
	_view.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_view)
	_view.draw.connect(_draw_vaala_map)
	_vland = Control.new()
	_vland.show_behind_parent = true
	_vland.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_vland.set_anchors_preset(Control.PRESET_FULL_RECT)
	_view.add_child(_vland)
	_vland.draw.connect(_draw_vaala_land)
	resized.connect(_layout)
	_layout.call_deferred()


func _layout() -> void:
	var paper := _paper_rect()
	_view.position = Vector2(paper.position.x + 40, paper.position.y + 80)
	_view.size = Vector2(MAP_W, paper.size.y - 130)
	queue_redraw()
	_view.queue_redraw()


func _paper_rect() -> Rect2:
	# Oma koko voi olla vielä 0 tai vanhentunut (piilossa ollessa), joten käytetään viewportin kokoa.
	var s := get_viewport_rect().size
	if s.x <= 0:
		s = size if size.x > 0 else Vector2(1280, 720)
	var w := MAP_W + 80 + 260
	return Rect2(Vector2((s.x - w) / 2.0, 14), Vector2(w, s.y - 28))


func toggle() -> void:
	visible = not visible
	get_tree().paused = visible
	if visible:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		# Koko lasketaan aina avattaessa: resized-signaali ei välttämättä tullut oikeaan aikaan.
		size = get_viewport_rect().size
		_layout()
		_vaala = true
		if city != null:
			_vrect = city.grid_rect()
			_vfit()
			_vzoom = 0.7
			_center_on_me()
		else:
			_vaala_load()
			_vrect = _vaala_rect
			_vfit()
		Sfx.play("whoosh", -8.0, 1.6)
	queue_redraw()
	_view.queue_redraw()


## Keskipiste niin, ettei kartan reuna siirry näkymän sisään: kun kartta on näkymää kapeampi (zoom kaukana),
## se on keskellä.
func _clamped(c: Vector2) -> Vector2:
	var half := _view.size / 2.0 / _vzoom
	var out := c
	for ax in 2:
		if _vrect.size[ax] <= half[ax] * 2.0:
			out[ax] = _vrect.get_center()[ax]
		else:
			out[ax] = clampf(c[ax], _vrect.position[ax] + half[ax], _vrect.end[ax] - half[ax])
	return out


## Näkymä pelaajan kohdalle (kyläkartalla maailman x/z, Vaalassa mökin tai mopon paikka kehyksessä).
func _center_on_me() -> void:
	if _vaala:
		var me := _vaala_me()
		if not me.is_empty():
			_vcenter = me[0]
	elif player != null:
		_vcenter = Vector2(player.global_position.x, player.global_position.z)
	_vcenter = _clamped(_vcenter)
	_view.queue_redraw()
	queue_redraw()


func _process(delta: float) -> void:
	if visible and _vaala and _vland != null:
		_vland.queue_redraw()  # maanpeite samassa ruudussa kuin muu kartta (ei yhden ruudun viivettä)
	if Input.is_action_just_pressed("map") or (visible and Input.is_key_pressed(KEY_ESCAPE)):
		if visible or not get_tree().paused:  # ei repun tai valikon päälle
			toggle()
	if not visible:
		return
	var pan := Vector2(Input.get_axis("left", "right"), Input.get_axis("forward", "back"))
	var z := Input.get_action_strength("interact") - Input.get_action_strength("bell")  # E lähemmäs, Q kauemmas
	if pan != Vector2.ZERO or z != 0.0:
		_vcenter = _clamped(_vcenter + pan * 420.0 * delta / _vzoom)
		_vzoom_by(exp(z * 1.6 * delta), _view.size / 2.0)
	if Input.is_action_just_pressed("jump"):
		_center_on_me()


## Hiiren alla olevan nimetyn tien nimi (karttanäkymän koordinaateissa piirretään hiiren viereen).
var _hover_px := Vector2(-1000, -1000)
var _hover_name := ""
## Vetäminen (hiiri tai kosketuksen hiiriemulointi): lyhyt napautus on klikkaus, pidempi veto vierittää.
const DRAG_CLICK := 10.0
var _drag_on := false
var _dragged := 0.0
## Kahden sormen nipistys (Vaalan kartta): sormien paikat indeksin mukaan.
var _touches := {}
var _pinch_d := 0.0


func _input(event: InputEvent) -> void:
	if not visible:
		return
	if event is InputEventScreenTouch:
		if event.pressed:
			_touches[event.index] = event.position
		else:
			_touches.erase(event.index)
		_pinch_d = _pinch_dist()
	elif event is InputEventScreenDrag and _touches.has(event.index):
		_touches[event.index] = event.position
		if _touches.size() >= 2:
			_drag_on = false  # kaksi sormea: zoomaus, ei siirtoa
			var d := _pinch_dist()
			if _pinch_d > 1.0 and d > 1.0:
				var ps: Array = _touches.values()
				var mid: Vector2 = (ps[0] + ps[1]) / 2.0 - _view.global_position
				_vzoom_by(d / _pinch_d, mid)
			_pinch_d = d
			get_viewport().set_input_as_handled()


func _pinch_dist() -> float:
	if _touches.size() < 2:
		return 0.0
	var ps: Array = _touches.values()
	return (ps[0] as Vector2).distance_to(ps[1])


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		if _drag_on and event.button_mask & MOUSE_BUTTON_MASK_LEFT:
			_dragged += event.relative.length()
			if _dragged >= DRAG_CLICK:
				_vcenter = _clamped(_vcenter - event.relative / _vzoom)
				_view.queue_redraw()
	elif event is InputEventMouseButton:
		var local: Vector2 = event.position - _view.position
		match event.button_index:
			MOUSE_BUTTON_LEFT:
				if event.pressed:
					_drag_on = true
					_dragged = 0.0
				else:
					_drag_on = false
			MOUSE_BUTTON_RIGHT:
				if event.pressed:
					pass
			MOUSE_BUTTON_WHEEL_UP:
				if event.pressed:
					_vzoom_by(1.2, local)
			MOUSE_BUTTON_WHEEL_DOWN:
				if event.pressed:
					_vzoom_by(1.0 / 1.2, local)
		_view.queue_redraw()
	elif event is InputEventMagnifyGesture:
		_vzoom_by(event.factor, event.position - _view.position)
	elif event is InputEventPanGesture:
		_vcenter = _clamped(_vcenter + event.delta * 8.0 / _vzoom)
		_view.queue_redraw()


func clear_target() -> void:
	has_target = false
	_view.queue_redraw()


## Mökin paikallinen koordinaatti (metrit mökin origosta) Neittävä–Vaala-kartan pikseleiksi (pohjoinen ylös). Mökki on
## Vaalan kehyksessä (Mokki.to_map2 = Vaalan x/z), joten ei kuvausta.
func _pxl(local: Vector2) -> Vector2:
	return _vpx(Mokki.to_map2(local))


## Mopomatkan kehyksen (x itään, z etelään, origo mökin osoitepisteessä) piste näkymän pikseleiksi.
func _vpx(p: Vector2) -> Vector2:
	return (p - _vcenter) * _vzoom + _view.size / 2.0


func _ellipse_on(ci: CanvasItem, local_center: Vector2, rx: float, rz: float, col: Color) -> void:
	var pts := PackedVector2Array()
	for i in 32:
		var a := TAU * i / 32
		pts.append(_pxl(local_center + Vector2(cos(a) * rx, sin(a) * rz)))
	ci.draw_colored_polygon(pts, col)


# --- Paperi ja kehys ---------------------------------------------------------

func _make_paper() -> ImageTexture:
	var n := FastNoiseLite.new()
	n.frequency = 0.012
	n.fractal_octaves = 5
	var fine := FastNoiseLite.new()
	fine.frequency = 0.25
	var img := Image.create(512, 512, false, Image.FORMAT_RGB8)
	for y in 512:
		for x in 512:
			var v := n.get_noise_2d(x, y) * 0.5 + 0.5
			var f := fine.get_noise_2d(x, y) * 0.5 + 0.5
			var c := PAPER.darkened(0.18 * (1.0 - v) + 0.05 * f)
			img.set_pixel(x, y, c)
	return ImageTexture.create_from_image(img)


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(0, 0, 0, 0.55))
	var r := _paper_rect()
	draw_rect(Rect2(r.position + Vector2(8, 10), r.size), Color(0, 0, 0, 0.35))
	draw_texture_rect(_paper_tex, r, false)
	# Taitokset: vaaleat ja tummat viivat ristiin.
	for i in range(1, 3):
		var x := r.position.x + r.size.x * i / 3.0
		draw_line(Vector2(x, r.position.y), Vector2(x, r.end.y), Color(1, 1, 1, 0.25), 3.0)
		draw_line(Vector2(x + 2, r.position.y), Vector2(x + 2, r.end.y), Color(0, 0, 0, 0.08), 2.0)
	var y := r.position.y + r.size.y / 2.0
	draw_line(Vector2(r.position.x, y), Vector2(r.end.x, y), Color(1, 1, 1, 0.25), 3.0)
	draw_line(Vector2(r.position.x, y + 2), Vector2(r.end.x, y + 2), Color(0, 0, 0, 0.08), 2.0)
	# Kahvitahra.
	draw_arc(r.position + Vector2(r.size.x - 90, r.size.y - 150), 34.0, 0.3, TAU - 0.4, 40, Color(0.45, 0.28, 0.1, 0.18), 5.0)
	# Karttakehys.
	var mv := Rect2(_view.position - Vector2(4, 4), _view.size + Vector2(8, 8))
	draw_rect(mv, INK, false, 2.0)
	draw_rect(mv.grow(5), INK, false, 1.0)

	var font := ThemeDB.fallback_font
	var head: Array = ["KAJAANI", "Keskusta 1990-luvulla: asema, tori, Kauppakatu ja linnan rauniot · OpenStreetMap, MML"] if city != null else {"neittava": ["NEITTÄVÄ", "Mökki Paapeli (Kaisuantie 62), Salmiset ja Neittäväntie · OpenStreetMap, MML"],
		"vaala": ["VAALA", "Vaalan keskusta, lava ja Vuolijoentie · OpenStreetMap, MML"]}.get(_v_alue,
		["NEITTÄVÄ – VAALA", "Mökki Paapeli (Kaisuantie 62) ja mopotie Vaalan keskustaan · OpenStreetMap, MML"]) as Array
	draw_string(font, r.position + Vector2(40, 46), head[0], HORIZONTAL_ALIGNMENT_LEFT, -1, 30, INK)
	draw_string(font, r.position + Vector2(40, 68), head[1], HORIZONTAL_ALIGNMENT_LEFT, -1, 15, INK.lightened(0.2))

	var side := Vector2(_view.position.x + MAP_W + 30, _view.position.y)
	_compass(side + Vector2(100, 70))
	var m := 50.0
	for cand in [10.0, 25.0, 50.0, 100.0, 200.0, 250.0, 500.0, 1000.0]:
		if cand * _vzoom <= 100.0:
			m = cand
	_scale_bar(side + Vector2(10, 180), m, _vzoom)
	var end_y := _legend_vaala(side + Vector2(10, 228)) if city == null else side.y + 228.0  # Vaalan selite ei koske Kajaania
	# Ohjeet heti selitteen alle (ei päällekkäin), näppäimet asetuksista.
	var k := func(a: String) -> String: return Settings.action_key(a)
	var help := ["Rulla / %s %s: zoomaa · %s%s%s%s / vedä: siirrä" % [k.call("bell"), k.call("interact"), k.call("forward"),
		k.call("left"), k.call("back"), k.call("right")],
		"%s: keskitä itseesi · %s sulje" % [k.call("jump"), k.call("map")]]
	var hy := maxf(end_y + 24.0, r.end.y - 12.0 - help.size() * 16.0)
	for line in help:
		draw_string(font, Vector2(side.x + 10, hy), line, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, INK.lightened(0.3))
		hy += 16.0


func _compass(c: Vector2) -> void:
	var col := INK
	for k in 8:
		var a := TAU * k / 8.0 - PI / 2.0
		var len := 52.0 if k % 2 == 0 else 30.0
		var tip := c + Vector2(cos(a), sin(a)) * len
		var l := c + Vector2(cos(a - 0.35), sin(a - 0.35)) * 10.0
		var rr := c + Vector2(cos(a + 0.35), sin(a + 0.35)) * 10.0
		draw_colored_polygon(PackedVector2Array([c, l, tip]), col if k % 2 == 0 else col.lightened(0.4))
		draw_colored_polygon(PackedVector2Array([c, tip, rr]), Color(0.75, 0.15, 0.1) if k == 0 else col.lightened(0.55))
	draw_arc(c, 36.0, 0, TAU, 40, col, 1.5)
	draw_string(ThemeDB.fallback_font, c + Vector2(-7, -58), "N", HORIZONTAL_ALIGNMENT_LEFT, -1, 22, Color(0.75, 0.15, 0.1))


func _scale_bar(p: Vector2, meters: float, k: float) -> void:
	var font := ThemeDB.fallback_font
	var seg := meters * k
	for i in 2:
		draw_rect(Rect2(p + Vector2(i * seg, 0), Vector2(seg, 8)), INK if i == 0 else PAPER.darkened(0.05))
	draw_rect(Rect2(p, Vector2(seg * 2, 8)), INK, false, 1.0)
	draw_string(font, p + Vector2(-2, 26), "0", HORIZONTAL_ALIGNMENT_LEFT, -1, 13, INK)
	draw_string(font, p + Vector2(seg - 14, 26), "%d" % int(meters), HORIZONTAL_ALIGNMENT_LEFT, -1, 13, INK)
	draw_string(font, p + Vector2(seg * 2 - 20, 26), "%d m" % int(meters * 2.0), HORIZONTAL_ALIGNMENT_LEFT, -1, 13, INK)


func _legend_vaala(p: Vector2) -> float:
	var font := ThemeDB.fallback_font
	draw_string(font, p, "SELITE", HORIZONTAL_ALIGNMENT_LEFT, -1, 16, INK)
	var items := [
		["home", "Mökki Paapeli"], ["siitari", "Hotelli-Ravintola Siitari"], ["shop", "K-Market Tervaportti"],
		["zabuki", "Zabuki (olut, burgerit)"], ["gasthaus", "Gasthaus (yö 10 €)"], ["apteekki", "Apteekki"],
		["atm", "Pankkiautomaatti"], ["lava", "Oulujärven lava"], ["church", "Kirkko"], ["station", "Rautatieasema"],
		["beach", "Salmisen uimaranta"], ["statue", "Ranta-Rosvo"], ["laavu", "Keskimmäisen laavu"],
		["barrel", "Tynnyrisauna"], ["dock", "Laituri ja soutuvene"], ["harbor", "Vaalan satama (muskelivene)"],
		["you", "Olet tässä"],
		["road", "Maantie"], ["gravel", "Soratie"], ["rail", "Rautatie"], ["forest", "Metsä"], ["field", "Pelto"], ["bog", "Suo"],
		["water", "Vesi"], ["building", "Rakennus"],
	]
	# Kohteet allekkain, viivat ja alueet kahteen palstaan.
	var first_area := 17
	var last_y := p.y
	for i in items.size():
		var row := i if i < first_area else first_area + (i - first_area) / 2
		var col := 0.0 if i < first_area else 120.0 * ((i - first_area) % 2)
		var y := p.y + 17 + row * 14.0
		last_y = maxf(last_y, y)
		var sym := Vector2(p.x + 14 + col, y)
		match items[i][0]:
			"road":
				draw_line(sym - Vector2(12, 0), sym + Vector2(12, 0), Color(0.45, 0.25, 0.1), 6.0)
				draw_line(sym - Vector2(12, 0), sym + Vector2(12, 0), Color(0.98, 0.86, 0.4), 3.0)
			"gravel":
				draw_line(sym - Vector2(12, 0), sym + Vector2(12, 0), INK.lightened(0.15), 2.0)
			"forest":
				draw_rect(Rect2(sym - Vector2(12, 6), Vector2(24, 12)), Color(0.66, 0.76, 0.52))
				draw_circle(sym, 2.0, Color(0.3, 0.45, 0.25))
			"rail":
				_rail_on(self, PackedVector2Array([sym - Vector2(12, 0), sym + Vector2(12, 0)]), 3.0)
			"field":
				draw_rect(Rect2(sym - Vector2(12, 6), Vector2(24, 12)), Color(0.93, 0.82, 0.5))
			"bog":
				draw_rect(Rect2(sym - Vector2(12, 6), Vector2(24, 12)), Color(0.78, 0.84, 0.82))
				draw_line(sym - Vector2(8, 0), sym + Vector2(8, 0), Color(0.3, 0.5, 0.7), 1.0)
			"water":
				draw_rect(Rect2(sym - Vector2(12, 6), Vector2(24, 12)), Color(0.55, 0.72, 0.86))
			"building":
				draw_rect(Rect2(sym - Vector2(6, 5), Vector2(12, 10)), INK)
			"you":
				_you_icon(sym, 0.0)
			_:
				_poi_icon_on(self, sym, items[i][0])
		draw_string(font, Vector2(sym.x + 22, y + 5), items[i][1], HORIZONTAL_ALIGNMENT_LEFT, -1, 13, INK)
	return last_y


# --- Karttasisältö -----------------------------------------------------------

## Kartta-alueen ulkopuoli paperiksi (OSM-aineisto jatkuu pelialueen yli) ja alueen reunaviiva, kun kartta on
## kokonaan näkyvissä tai sen reuna näkyy.
func _mask_outside(v: Control) -> void:
	var a := _vpx(_vrect.position)
	var b := _vpx(_vrect.end)
	var full := Rect2(Vector2.ZERO, v.size)
	var r := _paper_rect()
	var tex_k := Vector2(_paper_tex.get_width(), _paper_tex.get_height()) / r.size
	for out in [Rect2(0, 0, v.size.x, a.y), Rect2(0, b.y, v.size.x, v.size.y - b.y), Rect2(0, a.y, a.x, b.y - a.y),
			Rect2(b.x, a.y, v.size.x - b.x, b.y - a.y)]:
		if out.size.x <= 0.5 or out.size.y <= 0.5:
			continue  # reuna näkymän ulkopuolella
		var o: Rect2 = out.intersection(full)
		if o.size.x <= 0.5 or o.size.y <= 0.5:
			continue
		var src := Rect2((o.position + _view.position - r.position) * tex_k, o.size * tex_k)
		v.draw_texture_rect_region(_paper_tex, o, src)
	var inner := Rect2(a, b - a).intersection(full.grow(2.0))
	if inner.size.x < v.size.x - 1.0 or inner.size.y < v.size.y - 1.0:
		v.draw_rect(Rect2(a, b - a), INK, false, 1.5)


# --- Neittävä–Vaala-kartta --------------------------------------------------------------------------------------

## Mökillä tai Vaalan mopomatkalla (myös Siitarissa, Tervaportissa ja lavalla).
func _vaala_mode() -> bool:
	if game == null:
		return false
	if game._in_vaala:
		return true
	return game._at_mokki()


func _vaala_trip() -> bool:
	return mopo_trip != null and mopo_trip.mopo != null and \
		(game._in_vaala)


## Pelaajan paikka ja suunta kartan kehyksessä: mopolla (tai sen luona sisällä) mopon paikka, mökillä mökin
## paikallisesta kehyksestä osoitepisteen kehykseen.
func _vaala_me() -> Array:
	if city != null and player != null:
		var cp: Vector3 = city.to_local(player.global_position)
		var cf: Vector3 = -player.global_transform.basis.z
		return [Vector2(cp.x, cp.z), atan2(cf.z, cf.x) + PI / 2.0]
	if _vaala_trip():
		# Jalan (mopo parkissa) merkki on kävelijän paikalla: kolmiomittauksen ympyrät mitataan kävelijästä (main.gd _kolmio_me).
		var m: Node3D = mopo_trip.on_foot if is_instance_valid(mopo_trip.on_foot) else mopo_trip.mopo
		var lp: Vector3 = mopo_trip.vaala.to_local(m.global_position)
		var f: Vector3 = mopo_trip.vaala.global_transform.basis.inverse() * (-m.global_transform.basis.z)
		return [Vector2(lp.x, lp.z), atan2(f.z, f.x) + PI / 2.0]
	if mopo_trip != null and mopo_trip.vaala.built and player != null:
		# Mökillä jalan: sama maailma, paikka suoraan Vaalan kehyksessä.
		var lp: Vector3 = mopo_trip.vaala.to_local(player.global_position)
		var f: Vector3 = mopo_trip.vaala.global_transform.basis.inverse() * (-player.global_transform.basis.z)
		return [Vector2(lp.x, lp.z), atan2(f.z, f.x) + PI / 2.0]
	return []


## Koko alue näkyviin (mökki, tie ja Vaalan keskusta).
func _vfit() -> void:
	_vzoom = minf(_view.size.x / _vrect.size.x, _view.size.y / _vrect.size.y)
	_vcenter = _vrect.get_center()


func _vzoom_by(f: float, at: Vector2) -> void:
	var fit := minf(_view.size.x / _vrect.size.x, _view.size.y / _vrect.size.y)
	var before := (at - _view.size / 2.0) / _vzoom + _vcenter
	_vzoom = clampf(_vzoom * f, fit, VZOOM_MAX if _vaala else VZOOM_MAX_KYLA)
	_vcenter = before - (at - _view.size / 2.0) / _vzoom
	_vcenter = _clamped(_vcenter)
	_view.queue_redraw()
	queue_redraw()  # mittakaava


## Kerran: tie.json (mopomatkan oma, jos se on jo ladattu), maankäyttö ja rinnevarjostus maasto.bin:stä
## kuvaksi, rakennukset kolmioiksi ja kohteet.
func _vaala_load() -> void:
	var alue: String = mopo_trip.alue if mopo_trip != null else ""
	if _vtex != null and alue == _v_alue:
		return
	_v_alue = alue
	_vtree_pts = PackedVector2Array()
	_vbld_pts = PackedVector2Array()
	_vbld_idx = PackedInt32Array()
	_vbld_cols = PackedColorArray()
	_vpois = []
	if mopo_trip != null:
		_vd = mopo_trip.world.data
	else:
		_vd = JSON.parse_string(FileAccess.get_file_as_string(VAALA_TIE))
	var maasto_path: String = mopo_trip.world.maasto_path if mopo_trip != null else VAALA_MAASTO
	var nx := 0
	var nz := 0
	var x0 := 0.0
	var z0 := 0.0
	var cell := 0.0
	var codes := PackedByteArray()
	if mopo_trip != null and mopo_trip.world.built:
		# Ajonaikainen ruudukko: laajennettu länteen (Neittävän kylän tiet) ja leivottu mökin maastoksi (vaala.gd _patch_mokki_ground).
		var vl: Node3D = mopo_trip.world
		nx = vl._nx
		nz = vl._nz
		x0 = vl._x0
		z0 = vl._z0
		cell = vl._cell
		codes = vl._codes
	else:
		var f := FileAccess.open(maasto_path, FileAccess.READ)
		nx = f.get_32()
		nz = f.get_32()
		x0 = f.get_float()
		z0 = f.get_float()
		cell = f.get_float()
		f.get_buffer(nx * nz * 4)  # korkeudet (kartta on litteä, ei rinnevarjostusta)
		codes = f.get_buffer(nx * nz)
	_vaala_rect = Rect2(x0 - cell / 2.0, z0 - cell / 2.0, nx * cell, nz * cell)
	_vgrid_rect = _vaala_rect
	# Kaksi karttaa: kartta rajataan rajan kohdalta (Neittävä päättyy rajaan B, Vaala alkaa paluuviivalta), toisen kartan
	# alue jää paperiksi (_mask_outside).
	if mopo_trip != null and _v_alue == "neittava":
		_vaala_rect = _vaala_rect.intersection(Rect2(_vaala_rect.position, Vector2(mopo_trip.raja_point().x + 250.0 - _vaala_rect.position.x, _vaala_rect.size.y)))
	elif mopo_trip != null and _v_alue == "vaala" and not mopo_trip.vaala.yksi:
		# Paluuviivan takainen tiivistetty tie (Neittävän suunta) ei kuulu Vaalan karttaan: rajaus 60 m viivan taakse sen
		# suunnassa. 1:1-datassa kartta on oikea alue kokonaan (lava ja satama ovat paluuviivan eteläpuolella).
		var rp: Vector2 = mopo_trip.raja_point()
		var rd: Vector2 = mopo_trip.raja_dir()
		var r0 := _vaala_rect.position
		var r1 := _vaala_rect.end
		if absf(rd.x) >= absf(rd.y):
			if rd.x < 0.0:
				r0.x = maxf(r0.x, rp.x - 60.0)
			else:
				r1.x = minf(r1.x, rp.x + 60.0)
		elif rd.y > 0.0:
			r1.y = minf(r1.y, rp.y + 60.0)
		else:
			r0.y = maxf(r0.y, rp.y - 60.0)
		_vaala_rect = Rect2(r0, r1 - r0)
	_vgrid = {"nx": nx, "nz": nz, "x0": x0, "z0": z0, "cell": cell}
	_vcodes = codes
	# Koodit kuten vaala.gd: metsä, pelto, suo, vesi, piha, piennar, tie, rata. Väri ja reunaviivat piirretään shaderilla
	# (shaders/vaala_kartta.gdshader) Vaalan kartan tyyliin; tekstuurina ovat vain koodit.
	_vtex = ImageTexture.create_from_image(Image.create_from_data(nx, nz, false, Image.FORMAT_R8, codes))
	var mat := ShaderMaterial.new()
	mat.shader = load("res://shaders/vaala_kartta.gdshader")
	mat.set_shader_parameter("grid_size", Vector2(nx, nz))
	_vland.material = mat
	_vland.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	# Puumerkit metsiin: harva satunnaisesti hajotettu ruudukko (36 m), vain metsäruuduille.
	var rng := RandomNumberGenerator.new()
	rng.seed = 4711
	for j in range(0, nz, 9):
		for i in range(0, nx, 9):
			var p := Vector2(x0 + (i + rng.randf() * 9.0) * cell, z0 + (j + rng.randf() * 9.0) * cell)
			var ci := clampi(int(roundf((p.x - x0) / cell)), 0, nx - 1)
			var cj := clampi(int(roundf((p.y - z0) / cell)), 0, nz - 1)
			if codes[cj * nx + ci] == 0 and rng.randf() < 0.7 and Mokki.zone_sd(p) > 0.0:
				_vtree_pts.append(p)  # kävelyalueella (Paapeli, Kaisua) ei puumerkkejä: tiet ja pellot kertovat riittävästi
	# Rakennukset: kolmiot kerralla, nimetyt julkiset ja kaupat tummemman punaisina.
	for bd in _vd.buildings:
		var pts := PackedVector2Array()
		for q in bd.pts:
			pts.append(Vector2(q[0], q[1]))
		if pts.size() > 3 and pts[0].distance_to(pts[pts.size() - 1]) < 0.01:
			pts.remove_at(pts.size() - 1)
		var tris := Geometry2D.triangulate_polygon(pts)
		if tris.is_empty():
			continue
		var col := INK  # tavalliset talot mustina kuten Vaalan kartalla
		if bd.name != "" or bd.type in ["church", "train_station", "civic", "school", "library", "hotel", "retail", "commercial"]:
			col = Color(0.55, 0.22, 0.16)
		var base := _vbld_pts.size()
		_vbld_pts.append_array(pts)
		for t in tris:
			_vbld_idx.append(base + t)
		for k in pts.size():
			_vbld_cols.append(col)
	# Datasta rakennetut talot (ei OSM-rakennuksia): matkakeskus, Zabuki, kunnantalo, apteekki ja kirkko (laiva ja torni).
	var kes: Dictionary = _vd.get("keskusta", {})
	var kcol := Color(0.55, 0.22, 0.16)
	for key in ["matkakeskus", "kunnantalo", "apteekki"]:
		if kes.has(key):
			_vbld_rect(Vector2(kes[key].c[0], kes[key].c[1]), Vector2(kes[key].face[0], kes[key].face[1]), float(kes[key].len), float(kes[key].depth), kcol)
	if kes.has("zabuki"):
		_vbld_rect(Vector2(kes.zabuki.c[0], kes.zabuki.c[1]), Vector2(kes.zabuki.face[0], kes.zabuki.face[1]), 9.0, 5.0, kcol)
	if kes.has("kirkko"):
		var kk: Dictionary = kes.kirkko
		var kf := Vector2(kk.face[0], kk.face[1])
		var kc := Vector2(kk.c[0], kk.c[1])
		_vbld_rect(kc, kf, float(kk.depth), float(kk.len), kcol)  # laiva: pitkä sivu julkisivun suuntaan
		_vbld_rect(kc + kf * (float(kk.len) / 2.0 + 2.0), kf, 5.6, 5.2, kcol)  # torni julkisivupäässä (vaala_kirkko.gd)
	if _vd.has("lava"):
		var lc := Vector2(_vd.lava.x, _vd.lava.z)
		var lh := Vector2(_vd.lava.w, _vd.lava.l) / 2.0
		var base := _vbld_pts.size()
		_vbld_pts.append_array(PackedVector2Array([lc - lh, lc + Vector2(lh.x, -lh.y), lc + lh, lc + Vector2(-lh.x, lh.y)]))
		_vbld_idx.append_array(PackedInt32Array([base, base + 1, base + 2, base, base + 2, base + 3]))
		for k in 4:
			_vbld_cols.append(Color(0.55, 0.16, 0.11))
	# Kohteet: [nimi, paikka, laji, aina nimellä].
	_vpois = []
	if _v_alue != "vaala":
		_vpois.append(["Mökki Paapeli", Mokki.to_map2(Mokki.COTTAGE_LOCAL), "home", true])
	if _v_alue != "neittava":
		_vpois.append(["Siitari", Vector2(_vd.siitari[0], _vd.siitari[1]), "siitari", true])
	if _vd.has("lava"):
		_vpois.append(["Oulujärven lava", Vector2(_vd.lava.x, _vd.lava.z), "lava", true])
	if _vd.has("satama"):
		_vpois.append(["Satama", Vector2(_vd.satama.x, _vd.satama.z), "harbor", true])
	for bd in _vd.buildings:
		var nm: String = bd.name
		if nm == "" and bd.type != "train_station" and int(bd.id) != GASTHAUS_ID:
			continue
		var cen := Vector2.ZERO
		for q in bd.pts:
			cen += Vector2(q[0], q[1])
		cen /= float(bd.pts.size())
		if nm.contains("K-Market"):
			_vpois.append(["K-Market Tervaportti", cen, "shop", true])
		elif int(bd.id) == GASTHAUS_ID:
			_vpois.append(["Gasthaus", cen, "gasthaus", false])
		elif bd.type == "train_station":
			_vpois.append([nm if nm != "" else "Rautatieasema", cen, "station", false])
		elif bd.type == "church" or nm.ends_with("kirkko"):
			_vpois.append([nm, cen, "church", nm.ends_with("kirkko")])
		else:
			_vpois.append([nm, cen, "named", false])
	if kes.has("kirkko"):
		_vpois.append(["Vaalan kirkko", Vector2(kes.kirkko.c[0], kes.kirkko.c[1]), "church", true])
	var tori := _vaala_tori()
	if tori[0] != Vector2.INF:
		_vpois.append(["Tori", tori[0], "label", false])
		_vpois.append(["Zabuki", tori[1], "zabuki", false])
	var apt = _vd.get("keskusta", {}).get("apteekki")
	if apt != null:
		_vpois.append(["Apteekki", Vector2(apt.c[0], apt.c[1]), "apteekki", true])
	if _vd.get("underpass") != null:
		var u: Dictionary = _vd.underpass
		_vpois.append(["Radan alikulku", Vector2(u.at[0], u.at[1]), "label", false])
	if _vd.bridges.size() > 1:
		var br: Array = _vd.bridges[_vd.bridges.size() - 1]
		var a: Array = _vd.road[br[0]]
		var b: Array = _vd.road[br[1]]
		_vpois.append(["Oulujoen silta", Vector2((a[0] + b[0]) / 2.0, (a[2] + b[2]) / 2.0), "label", false])


## Pysäköintialueet ja tori (kivetty kenttä) tasaisina alueina; tiet piirretään niiden päälle.
func _draw_vaala_ground(v: Control) -> void:
	for pk in _vd.parkings:
		var pp := PackedVector2Array()
		for q in pk:
			var pq := _vpx(Vector2(q[0], q[1]))
			if not pq.is_finite():
				pp.clear()  # ääretön piste (vaala.gd _road_link ei löytänyt tietä): ei ääretöntä monikulmiota piirtoon
				break
			if pp.is_empty() or pq.distance_to(pp[pp.size() - 1]) > 0.5:
				pp.append(pq)  # OSM:n parkeissa toistuvia pisteitä: draw_polyline ei osaa nollapituista janaa
		if pp.size() > 3 and pp[0].distance_to(pp[pp.size() - 1]) <= 0.5:
			pp.remove_at(pp.size() - 1)
		if pp.size() >= 3 and not Geometry2D.triangulate_polygon(pp).is_empty():
			v.draw_colored_polygon(pp, Color(0.9, 0.88, 0.74))
			v.draw_polyline(pp + PackedVector2Array([pp[0]]), INK.lightened(0.15), 1.0)
	for r in _vd.side_roads:
		if r.name != "Vaalan tori":
			continue
		var tp := PackedVector2Array()
		for q in r.pts:
			tp.append(_vpx(Vector2(q[0], q[1])))
		if tp.size() > 3 and tp[0].distance_to(tp[tp.size() - 1]) < 0.01:
			tp.remove_at(tp.size() - 1)
		if tp.size() >= 3 and not Geometry2D.triangulate_polygon(tp).is_empty():
			v.draw_colored_polygon(tp, Color(0.88, 0.82, 0.7))
			v.draw_polyline(tp + PackedVector2Array([tp[0]]), INK.lightened(0.15), 1.0)


## Tiet mittatarkkoina: asfaltti 8 m, kapea katu 5,5 m, päätie 7,2 m (vaala.gd ROAD_HALF, STREET_HALF) zoomin mukaan; pienin
## leveys pikseleinä pitää tiet luettavina koko kartalla. Sorat ovat ohuita mustia viivoja. Ensin kaikkien tien ääriviivat ja sitten
## täytöt, jotta risteykset ovat yhtenäisiä; keskellä liikenneympyrä (ajorengas, reunakivi ja keskisaareke), ja kaksikaistaisten
## teiden keskelle tulee katkoviiva.
func _draw_vaala_roads(v: Control) -> void:
	var z := _vzoom
	var items: Array = []  # [pikselipisteet, puolileveys m, laji (0 asfaltti, 1 katu, 2 sora), silta]
	var rails: Array = []
	var foot: Array = []
	for r in _vd.side_roads:
		var pts := PackedVector2Array()
		for q in r.pts:
			pts.append(_vpx(Vector2(q[0], q[1])))
		if r.kind == "rail":
			rails.append(pts)
		elif r.hw in ["footway", "cycleway", "path", "pedestrian", "track"]:
			if r.name != "Vaalan tori":
				foot.append(pts)
		elif r.get("street", 0) == 1:
			items.append([pts, VROAD_STREET_HALF, 1, false])
		elif r.hw in ["secondary", "tertiary", "residential"] or r.surface in ["asphalt", "paved"]:
			items.append([pts, VROAD_HALF, 0, false])
		else:
			items.append([pts, VROAD_GRAVEL_HALF, 2, false])
	for br in _vd.branches:
		var bpts := PackedVector2Array()
		for q in br.pts:
			bpts.append(_vpx(Vector2(q[0], q[2])))
		items.append([bpts, VROAD_HALF if br.gravel != 1 else VROAD_GRAVEL_HALF, 0 if br.gravel != 1 else 2, false])
	# Mökin kävelyalueen asfaltti (Neittäväntie Kaisuantien päässä): Vaalan tieverkossa sitä ei ole.
	for mr in (Mokki.map_data().roads if _v_alue != "vaala" else []):
		if mr.type in ["tertiary", "secondary"]:
			for run in _mokki_runs(mr.pts):
				items.append([run, 3.2, 0, false])
	# Järviseudun tiet (vaala.gd _plan_north): Nuojuankoskentie, Keskimmäisentie ja Salmisentie eivät ole datassa.
	if mopo_trip != null and _v_alue != "vaala":
		for r in mopo_trip.neittava.north_roads:
			var npts := PackedVector2Array()
			for q: Vector2 in r.pts:
				npts.append(_vpx(q))
			items.append([npts, VROAD_HALF if r.asphalt else VROAD_GRAVEL_HALF, 0 if r.asphalt else 2, false])
	var road: Array = _vd.road
	var line := PackedVector2Array()
	for q in road:
		line.append(_vpx(Vector2(q[0], q[2])))
	var run_start := 0
	for i in range(1, road.size() + 1):
		if i == road.size() or road[i][5] != road[run_start][5]:
			var asph: bool = road[run_start][5] != 1
			items.append([line.slice(run_start, mini(i + 1, road.size())), float(road[run_start][4]) if asph else VROAD_GRAVEL_HALF, 0 if asph else 2, false])
			run_start = i
	for br in _vd.bridges:
		items.append([line.slice(br[0], br[1] + 1), float(road[br[0]][4]), 0, true])
	var view_r := Rect2(Vector2(-40, -40), v.size + Vector2(80, 80))
	var rb = _vd.get("keskusta", {}).get("asema", {}).get("roundabout")
	# 1. Ääriviivat.
	for it in items:
		var kind: int = it[2]
		if kind == 2:
			continue
		var fill := _vroad_fill_px(it)
		var out_w := fill + maxf(2.4 if kind == 0 else 1.8, 1.2 * z) + (3.0 if it[3] else 0.0)
		var col := INK if it[3] else VROAD_OUT
		v.draw_polyline(it[0], col, out_w)
		_vroad_joints(v, it[0], out_w, col, view_r)
	if rb != null and float(rb.r) > 0.0:
		var cp := _vpx(Vector2(rb.c[0], rb.c[1]))
		v.draw_circle(cp, float(rb.r) * z + maxf(1.2, 0.6 * z), VROAD_OUT)
	# 2. Täytöt ja keskiviivat.
	for it in items:
		var kind: int = it[2]
		var pts: PackedVector2Array = it[0]
		if kind == 2:
			v.draw_polyline(pts, INK.lightened(0.15), clampf(2.0 * z / 0.4, 2.0, 5.0))
			continue
		var fill := _vroad_fill_px(it)
		var fcol := VROAD_FILL if kind == 0 else Color(0.98, 0.9, 0.62)
		v.draw_polyline(pts, fcol, fill)
		_vroad_joints(v, pts, fill, fcol, view_r)
		if kind == 0 and fill >= 9.0:
			for i in pts.size() - 1:
				v.draw_dashed_line(pts[i], pts[i + 1], Color(0.7, 0.5, 0.2), 1.0, 7.0)
	for pts in foot:
		if z > 0.6:
			for i in pts.size() - 1:
				v.draw_dashed_line(pts[i], pts[i + 1], INK, 1.5, 5.0)
	for pts in rails:
		_rail_on(v, pts, clampf(3.0 * clampf(z / 0.4, 1.0, 3.0), 2.5, 6.0))
	if rb != null and float(rb.r) > 0.0:
		var cp := _vpx(Vector2(rb.c[0], rb.c[1]))
		var rr := float(rb.r) * z
		var ir := (float(rb.r) - 6.5) * z
		v.draw_circle(cp, rr, VROAD_FILL)
		v.draw_circle(cp, ir + maxf(1.0, 0.4 * z), VROAD_OUT)
		v.draw_circle(cp, ir, Color(0.72, 0.82, 0.52))
		if ir > 14.0:
			v.draw_arc(cp, (rr + ir) / 2.0, 0.0, TAU, 48, Color(0.7, 0.5, 0.2, 0.7), 1.0)


## Tien täyttöleveys pikseleinä: metrit zoomilla, vähintään luettava leveys (asfaltti 3,5 px, katu 2,2 px).
func _vroad_fill_px(it: Array) -> float:
	var kind: int = it[2]
	return maxf(3.5 if kind == 0 else 2.2, float(it[1]) * 2.0 * _vzoom)


## Pyöristetyt liitokset ja päät leveille viivoille, jotta mutkat ja tien päät eivät jää kulmikkaiksi.
func _vroad_joints(v: Control, pts: PackedVector2Array, w: float, col: Color, view_r: Rect2) -> void:
	if w < 5.0:
		return
	for p in pts:
		if view_r.has_point(p):
			v.draw_circle(p, w / 2.0, col)


## Suorakulmio rakennuslistaan: keskipiste, julkisivun suunta (face), pituus julkisivun suuntaisesti (len) ja syvyys.
func _vbld_rect(c: Vector2, face: Vector2, len: float, depth: float, col: Color) -> void:
	var f := face.normalized()
	var ax := Vector2(-f.y, f.x)
	var base := _vbld_pts.size()
	_vbld_pts.append_array(PackedVector2Array([c - ax * len / 2.0 - f * depth / 2.0, c + ax * len / 2.0 - f * depth / 2.0,
		c + ax * len / 2.0 + f * depth / 2.0, c - ax * len / 2.0 + f * depth / 2.0]))
	_vbld_idx.append_array(PackedInt32Array([base, base + 1, base + 2, base, base + 2, base + 3]))
	for k in 4:
		_vbld_cols.append(col)


## Vaalan tori ja Zabuki kuten vaala.gd _tori_prep: [torin keskipiste, Zabukin paikka] (INF, jos toria ei ole).
func _vaala_tori() -> Array:
	var pts := PackedVector2Array()
	for r in _vd.side_roads:
		if r.name == "Vaalan tori":
			for q in r.pts:
				pts.append(Vector2(q[0], q[1]))
	if pts.size() < 3:
		return [Vector2.INF, Vector2.INF]
	if pts[0].distance_to(pts[pts.size() - 1]) < 0.01:
		pts.remove_at(pts.size() - 1)
	var c := Vector2.ZERO
	for q in pts:
		c += q
	c /= pts.size()
	var kz = _vd.get("keskusta", {}).get("zabuki")
	if kz != null:
		return [c, Vector2(kz.c[0], kz.c[1])]
	if mopo_trip != null and mopo_trip.vaala.door_pos("zabuki") != Vector3.ZERO:
		var zp: Vector3 = mopo_trip.vaala.door_pos("zabuki")
		return [c, Vector2(zp.x, zp.z)]
	var at := Vector2.INF
	for bd in _vd.buildings:
		if bd.kind != "shed":
			continue
		var b := Vector2.ZERO
		for q in bd.pts:
			b += Vector2(q[0], q[1])
		b /= bd.pts.size()
		if b.distance_to(c) < 30.0 and b.distance_to(c) < at.distance_to(c):
			at = b
	return [c, at if at != Vector2.INF else c + Vector2(0, -12.0)]


## Vaalan maanpeite (kartan alla): ruutukoodit shaderilla Vaalan kartan väreihin ja reunaviivoihin.
func _draw_vaala_land() -> void:
	if city != null:
		return
	if _vtex == null or not _vaala or _vland.material == null:
		return
	(_vland.material as ShaderMaterial).set_shader_parameter("px_per_cell", float(_vgrid.cell) * _vzoom)
	_vland.draw_texture_rect(_vtex, Rect2(_vpx(_vgrid_rect.position), _vgrid_rect.size * _vzoom), false)


func _draw_vaala_map() -> void:
	var v := _view
	var font := ThemeDB.fallback_font
	v.draw_rect(Rect2(Vector2.ZERO, v.size), Color(0.95, 0.92, 0.82, 0.55))  # paperi, kuten Vaalan kartalla
	if city != null:
		var gr: Rect2 = city.grid_rect()
		v.draw_texture_rect(city.map_texture(), Rect2(_vpx(gr.position), gr.size * _vzoom), false, Color(1, 1, 1, 0.92))
		if city.platform_board != Vector3.ZERO:
			_place(v, "Rautatieasema", _vpx(Vector2(city.platform_board.x, city.platform_board.z)) + Vector2(8, -10), 14)
		for sp: Array in [["kapteeni", "Kapteenin Kulma"], ["linna", "Linnan rauniot"], ["kirkko", "Kirkko"], ["raatihuone", "Raatihuone"]]:
			if city.spots.has(sp[0]):
				var q: Vector3 = city.spots[sp[0]][0]
				v.draw_circle(_vpx(Vector2(q.x, q.z)), 4.0, INK)
				_place(v, sp[1], _vpx(Vector2(q.x, q.z)) + Vector2(7, 4), 14)
		var me0 := _vaala_me()
		if not me0.is_empty():
			_you_icon_on(v, _vpx(me0[0]), me0[1])
		return
	if _vtex == null:
		return
	# Maanpeite piirretään _vland-lapsella (show_behind_parent, shaders/vaala_kartta.gdshader) tämän alle.
	var view_r := Rect2(Vector2(-5, -5), v.size + Vector2(10, 10))
	if _vzoom >= 0.25:
		var rad := clampf(1.3 * _vzoom / 0.4, 1.3, 2.6)
		for t in _vtree_pts:
			var tp := _vpx(t)
			if view_r.has_point(tp):
				v.draw_circle(tp, rad, Color(0.35, 0.5, 0.28, 0.7))
	if _v_alue != "vaala":
		_draw_mokki_overlay(v)

	# Tiet kuten Vaalan kartalla (ruskea reunus, keltainen täyttö), mutta leveys metreinä (_draw_vaala_roads).
	var rw := clampf(_vzoom / 0.4, 1.0, 3.0)
	_draw_vaala_ground(v)
	if _vd.has("satama"):
		# Sataman laiturit viivoina: pääsilta ja T-pää.
		var sdr := Vector2(_vd.satama.dir[0], _vd.satama.dir[1])
		var s0 := Vector2(_vd.satama.x, _vd.satama.z)
		var s1 := s0 + sdr * float(_vd.satama.dock_len)
		v.draw_line(_vpx(s0), _vpx(s1), Color(0.5, 0.38, 0.24), clampf(4.4 * _vzoom, 1.6, 6.0))
		var sside := Vector2(sdr.y, -sdr.x) * 3.5
		v.draw_line(_vpx(s1 - sside), _vpx(s1 + sside), Color(0.5, 0.38, 0.24), clampf(4.4 * _vzoom, 1.6, 6.0))
	if _vd.has("lava"):
		# Lavan parkki ja aita joelta Pahalahteen (portti tiellä).
		if _vd.lava.has("lot"):
			var lt: Dictionary = _vd.lava.lot
			var lc := Vector2(lt.c[0], lt.c[1])
			var lax := Vector2(lt.ax[0], lt.ax[1])
			var lfr := Vector2(lt.front[0], lt.front[1])
			var u0: float = lt.ua
			var u1: float = u0 + float(lt.nb) * 2.6
			var v1: float = float(lt.v0) + 5.0 + float(lt.aisle)
			var lp4 := PackedVector2Array([_vpx(lc + lax * u0 + lfr * float(lt.v0)), _vpx(lc + lax * u1 + lfr * float(lt.v0)),
				_vpx(lc + lax * u1 + lfr * v1), _vpx(lc + lax * u0 + lfr * v1)])
			v.draw_colored_polygon(lp4, Color(0.9, 0.88, 0.74))
			v.draw_polyline(lp4 + PackedVector2Array([lp4[0]]), INK.lightened(0.15), 1.0)
		if _vd.lava.has("fence") and _vzoom > 0.6:
			var fp := PackedVector2Array()
			for q in _vd.lava.fence:
				fp.append(_vpx(Vector2(q[0], q[1])))
			v.draw_polyline(fp, Color(0.6, 0.08, 0.05), 1.5)

	_draw_vaala_roads(v)
	var road: Array = _vd.road
	var line := PackedVector2Array()
	for q in road:
		line.append(_vpx(Vector2(q[0], q[2])))
	var w: float = 6.0 * rw

	# Rakennukset kerralla.
	if not _vbld_idx.is_empty():
		var bp := PackedVector2Array()
		bp.resize(_vbld_pts.size())
		for i in _vbld_pts.size():
			bp[i] = _vpx(_vbld_pts[i])
		RenderingServer.canvas_item_add_triangle_array(v.get_canvas_item(), _vbld_idx, bp, _vbld_cols)

	# Tienimet kylteistä (tien suuntaisesti).
	for sg in _vd.signs:
		if sg.kind != "street":
			continue
		var i: int = clampi(sg.i + 8, 1, road.size() - 2)
		_road_label(v, line[i - 1], line[i + 1], sg.text, Color(0.35, 0.18, 0.08), 12, -8.0 - w / 2.0)
	for r in _vd.side_roads:
		if r.name == "" or r.pts.size() < 2 or (_vzoom < 0.9 and not r.name in ["Pahalahdentie", "Satamantie", "Sahanrannantie"]):
			continue
		var len := 0.0
		for q in r.pts.size() - 1:
			len += Vector2(r.pts[q][0], r.pts[q][1]).distance_to(Vector2(r.pts[q + 1][0], r.pts[q + 1][1]))
		if len < 45.0:
			continue  # lyhyen tien nimi valuisi viereisten teiden päälle (Veturitallintie)
		var k: int = r.pts.size() / 2
		_road_label(v, _vpx(Vector2(r.pts[k - 1][0], r.pts[k - 1][1])), _vpx(Vector2(r.pts[k][0], r.pts[k][1])), r.name,
			Color(0.35, 0.18, 0.08), 11, -6.0)

	if _v_alue in ["neittava", "vaala"]:
		_mask_outside(v)  # toisen kartan alue paperiksi (nimet ja merkit saavat jatkua reunan yli)
	# Paikannimet.
	var sx: float = _vd.siitari[0]
	var sz: float = _vd.siitari[1]
	if _v_alue != "neittava":
		_place(v, "VAALA", _vpx(Vector2(sx + 150.0, sz - 260.0)), 26)
	if _v_alue != "vaala":
		_place(v, "NEITTÄVÄ", _vpx(Vector2(-120.0, 120.0)), 20)
	# Järvet: Oulujärvi luoteessa ja kaakossa, Neittävän järviseutu (vaala_bake.py NORTH_LAKES).
	for lk in [["Oulujärvi", Vector2(1380.0, 260.0)], ["Likanen", Vector2(80.0, 300.0)]]:
		if _v_alue == "" or _vrect.has_point(lk[1]):
			_place(v, lk[0], _vpx(lk[1]), 15, Color(0.15, 0.3, 0.55))
	if _vzoom >= 0.45:
		for nl in _vd.get("north_lakes", []):
			_place(v, nl.name, _vpx(Vector2(nl.c[0], nl.c[1])), 12, Color(0.15, 0.3, 0.55))
	for sg in _vd.signs:
		if sg.kind == "river":
			var q: Array = road[sg.i]
			_place(v, "Oulujoki", _vpx(Vector2(q[0] - 140.0, q[2] + 40.0)), 15, Color(0.15, 0.3, 0.55))

	# Kohteet: tärkeät aina nimellä, muut zoomatessa.
	for poi in _vpois:
		var p := _vpx(poi[1])
		if not Rect2(Vector2(-60, -20), v.size + Vector2(120, 40)).has_point(p):
			continue
		var kind: String = poi[2]
		if kind == "home" and _vzoom >= 1.2:
			continue  # mökin pihan omat merkit näkyvät
		if kind == "named":
			if _vzoom < 0.9:
				continue
			v.draw_circle(p, 2.5, Color(0.55, 0.22, 0.16))
			var tw := font.get_string_size(poi[0], HORIZONTAL_ALIGNMENT_LEFT, -1, 11).x
			v.draw_string(font, p + (Vector2(-6 - tw, 4) if p.x + 6 + tw > v.size.x - 4 else Vector2(6, 4)), poi[0],
				HORIZONTAL_ALIGNMENT_LEFT, -1, 11, INK.lightened(0.1))
			continue
		if kind == "label":
			if _vzoom >= 0.7:
				v.draw_string(font, p + Vector2(10, 14), poi[0], HORIZONTAL_ALIGNMENT_LEFT, -1, 11, INK.lightened(0.1))
			continue
		_poi_icon_on(v, p, kind)
		if poi[3] or _vzoom >= 0.9:
			var col := Color(0.7, 0.3, 0.0) if kind == "shop" else (Color(0.6, 0.08, 0.05) if kind in ["siitari", "lava", "home", "zabuki", "gasthaus"]
				else INK)
			var tw := font.get_string_size(poi[0], HORIZONTAL_ALIGNMENT_LEFT, -1, 13).x
			_outlined(v, p + (Vector2(-12 - tw, 5) if p.x + 12 + tw > v.size.x - 4 else Vector2(12, 5)), poi[0], 13, col)
	if mopo_trip != null and mopo_trip.world.atm_pos != Vector3.ZERO:
		var ap: Vector3 = mopo_trip.world.atm_pos
		_poi_icon_on(v, _vpx(Vector2(ap.x, ap.z)) + Vector2(0, 14), "atm")

	if game != null:
		for m in game.cache_markers():
			if m[0] == "vaala" and _v_alue != "neittava":
				_cache_icon_on(v, _vpx(m[1]))
		_kolmio_rings_on(v, game.kolmio_rings("vaala"), _vpx)
	if _v_alue != "vaala":
		_draw_mokki_sites(v)
	_draw_raja(v, font)
	# Mopo: mökin pihassa tai Vaalassa parkissa; pelaaja.
	var me := _vaala_me()
	if mokki != null and not _vaala_trip() and mokki.mopo_parked != null and mokki.mopo_parked.visible:
		var lp: Vector3 = mokki.to_local(mokki.mopo_parked.global_position)
		_mopo_icon_on(v, _pxl(Vector2(lp.x, lp.z)))
	if not me.is_empty():
		_you_icon_on(v, _vpx(me[0]), me[1])


## Kartan raja (kaksi karttaa): Neittävän kartassa rajan B kohdalla "Vaalaan", Vaalan kartassa paluuviivalla
## "Neittävälle". Mopolla rajan yli mennään välianimaation kautta toiselle kartalle (mopo_trip.gd raja).
func _draw_raja(v: Control, font: Font) -> void:
	if mopo_trip == null or _v_alue == "":
		return
	var p := _vpx(mopo_trip.raja_point())
	if not Rect2(Vector2(-60, -20), v.size + Vector2(120, 40)).has_point(p):
		return
	var to_vaala := _v_alue == "neittava"
	var dir: Vector2 = mopo_trip.raja_dir()
	var col := Color(0.6, 0.08, 0.05)
	v.draw_line(p - dir * 10.0, p + dir * 14.0, col, 3.0)
	v.draw_colored_polygon(PackedVector2Array([p + dir * 22.0, p + dir * 12.0 + dir.orthogonal() * 6.0,
		p + dir * 12.0 - dir.orthogonal() * 6.0]), col)
	var text := "Vaalaan (mopolla)" if to_vaala else "Neittävälle (mopolla)"
	var tw := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 13).x
	_outlined(v, p + (Vector2(-tw - 8, -12) if p.x + 12 + tw > v.size.x - 4 else Vector2(8, -12)), text, 13, col)


## Paapelin ja Kaisuan sora- ja metsätiet, polut ja purot mökin kartta-aineistosta (OSM) kävelyalueella: Vaalan siistitty
## tieverkko ei sisällä niitä (Kaisuantie, kauppa-auton reitti, pihatiet). Tyyli kuten Vaalan soratiet ja polut.
func _draw_mokki_tracks(v: Control) -> void:
	var data: Dictionary = Mokki.map_data()
	var z := _vzoom
	for st in data.streams:
		for pts in _mokki_runs(st):
			v.draw_polyline(pts, Color(0.2, 0.4, 0.65, 0.8), 1.0)
	for r in data.roads:
		_mokki_road_name(v, r)
		if r.type in ["tertiary", "secondary"]:
			continue  # asfaltti piirtyy Vaalan teiden mukana (_draw_vaala_roads)
		for pts in _mokki_runs(r.pts):
			if r.type in ["path", "footway"]:
				if z > 0.6:
					for i in pts.size() - 1:
						v.draw_dashed_line(pts[i], pts[i + 1], INK, 1.5, 5.0)
			else:
				v.draw_polyline(pts, INK.lightened(0.15), clampf(2.0 * z / 0.4, 2.0, 5.0))


## Mökin OSM-tien nimi tien suuntaisesti (kävelyalueen pisin pätkä): Neittäväntie ja Mökkiperäntie jo kaukaa, muut zoomatessa.
func _mokki_road_name(v: Control, r: Dictionary) -> void:
	if r.name == "" or _vzoom < (0.4 if r.name in ["Neittäväntie", "Mökkiperäntie"] else 0.9):
		return
	var best := PackedVector2Array()
	for run in _mokki_runs(r.pts):
		if run.size() > best.size():
			best = run
	if best.size() < 3:
		return
	var k := best.size() / 2
	if best[k - 1].distance_to(best[k + 1]) < 8.0 or best[0].distance_to(best[best.size() - 1]) < r.name.length() * 5.5:
		return  # pätkä liian lyhyt nimelle
	_road_label(v, best[k - 1], best[k + 1], r.name, Color(0.35, 0.18, 0.08), 11, -7.0)


## Mökin paikallisen tien pätkät kartan pikseleinä vain kävelyalueen sisältä (ulkopuolella Vaalan oma aineisto).
func _mokki_runs(pts: PackedVector2Array) -> Array:
	var runs: Array = []
	for run: PackedVector2Array in Mokki.zone_runs(pts):
		var px := PackedVector2Array()
		for q in run:
			px.append(_pxl(q))
		runs.append(px)
	return runs


## Mökin piha merkkeineen Vaalan kartan päällä (zoomatessa). Maasto, vedet, tiet ja talot tulevat Vaalan aineistosta:
## mökki on samassa maailmassa, eikä sillä ole omaa karttakerrosta.
func _draw_mokki_overlay(v: Control) -> void:
	var font := ThemeDB.fallback_font
	_draw_mokki_tracks(v)
	if _vzoom < 1.2:
		return
	# Piha lähempää: mökki, savusauna, palju, kesäkeittiö, tikkataulu, laituri, Pekan auto, Santtu ja riistapolku.
	var labels := _vzoom >= 2.0
	_ellipse_on(v, Mokki.YARD_CENTER, Mokki.YARD_R.x, Mokki.YARD_R.y, Color(0.9, 0.88, 0.74, 0.9))
	var half := Mokki.COTTAGE_SIZE / 2.0
	var c := Mokki.COTTAGE_LOCAL
	var cottage := PackedVector2Array([
		_pxl(c + Vector2(-half.x, -half.y)), _pxl(c + Vector2(half.x, -half.y)),
		_pxl(c + Vector2(half.x, half.y)), _pxl(c + Vector2(-half.x, half.y)),
	])
	v.draw_colored_polygon(cottage, Color(0.24, 0.15, 0.09))
	v.draw_polyline(cottage + PackedVector2Array([cottage[0]]), INK, 1.5)
	_outlined(v, _pxl(c) + Vector2(-24, -18), "Mökki Paapeli", 13, Color(0.6, 0.08, 0.05))
	var at := func(p3: Vector3) -> Vector2: return _pxl(Vector2(p3.x, p3.z))
	_house_icon_on(v, at.call(Mokki.SAUNA_LOCAL), Color(0.4, 0.22, 0.12))
	v.draw_circle(at.call(Mokki.TUB_LOCAL), 5.0, Color(0.2, 0.5, 0.55))
	_house_icon_on(v, at.call(Mokki.KITCHEN_LOCAL), Color(0.45, 0.6, 0.75))
	var dart_p: Vector2 = at.call(Mokki.DART_LOCAL)
	v.draw_circle(dart_p, 4.0, Color(0.16, 0.28, 0.14))
	v.draw_circle(dart_p, 1.6, Color(0.85, 0.15, 0.1))
	var dock_a := _pxl(Vector2(Mokki.DOCK_LOCAL.x, Mokki.DOCK_LOCAL.z - 12.0))
	var dock_b: Vector2 = at.call(Mokki.DOCK_LOCAL)
	v.draw_line(dock_a, dock_b, Color(0.5, 0.38, 0.24), 4.0)
	var ride_p: Vector2 = at.call(Mokki.RIDE_LOCAL)
	v.draw_circle(ride_p, 6.0, Color(0.3, 0.42, 0.24))
	v.draw_string(font, ride_p + Vector2(-4, 5), "P", HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color(0.95, 0.95, 0.9))
	v.draw_circle(at.call(Mokki.SANTTU_LOCAL), 3.5, Color(0.75, 0.55, 0.12))
	var hunt_p: Vector2 = at.call(Mokki.HUNT_LOCAL)
	v.draw_circle(hunt_p, 4.5, Color(0.3, 0.24, 0.15))
	# Santun kertomat marja- ja sienipaikat.
	if game != null and game.mokki_forage_revealed:
		for f in game.mokki_forage:
			var fp := _pxl(f.local)
			var col: Color = Mokki.FORAGE_COLORS[f.kind]
			if f.taken:
				v.draw_line(fp - Vector2(3, 3), fp + Vector2(3, 3), INK.lightened(0.4), 1.2)
				v.draw_line(fp + Vector2(-3, 3), fp + Vector2(3, -3), INK.lightened(0.4), 1.2)
			else:
				v.draw_circle(fp, 3.2, col)
				v.draw_arc(fp, 6.0, 0, TAU, 14, Color(0.6, 0.1, 0.05, 0.7), 1.0)
	if labels:
		v.draw_string(font, at.call(Mokki.SAUNA_LOCAL) + Vector2(10, 4), "Savusauna", HORIZONTAL_ALIGNMENT_LEFT, -1, 11, INK)
		v.draw_string(font, dock_b + Vector2(8, 4), "Laituri", HORIZONTAL_ALIGNMENT_LEFT, -1, 11, INK)
		v.draw_string(font, ride_p + Vector2(10, 4), "Pekan auto", HORIZONTAL_ALIGNMENT_LEFT, -1, 11, INK)
		v.draw_string(font, hunt_p + Vector2(8, 4), "Riistapolku", HORIZONTAL_ALIGNMENT_LEFT, -1, 11, INK)


## Järviseudun kohteet (vaala.gd _build_north, Vaalan kehys) aina näkyviin: Salmisen uimaranta, Ranta-Rosvo, Keskimmäisen
## laavu, tynnyrisauna ja laituri soutuveneineen. Kaukaa laavu ja sauna yhtenä merkkinä.
func _draw_mokki_sites(v: Control) -> void:
	if mopo_trip == null or not mopo_trip.neittava.built:
		return
	var vl: Node3D = mopo_trip.neittava
	var apart := _vzoom >= 0.8
	var sites := [["Salmisen uimaranta", vl.beach_pos, "beach", Vector2(10, 5)], ["Ranta-Rosvo", vl.rosvo_pos, "statue", Vector2(10, 5)],
		["Keskimmäisen laavu" if apart else "Laavu ja tynnyrisauna", vl.laavu_fire, "laavu", Vector2(10, 5)]]
	if apart:
		sites.append(["Tynnyrisauna", vl.barrel_door, "barrel", Vector2(10, 16)])
		var dk: Array = vl.north_dock_local()
		var dp: Vector3 = vl.north_frame * (dk[0] as Vector3)
		sites.append(["Laituri ja soutuvene", dp, "dock", Vector2(10, -6)])
	for st in sites:
		var p3: Vector3 = st[1]
		if p3 == Vector3.ZERO:
			continue
		var sp := _vpx(Vector2(p3.x, p3.z))
		if not Rect2(Vector2(-60, -20), v.size + Vector2(120, 40)).has_point(sp):
			continue
		_poi_icon_on(v, sp, st[2])
		_outlined(v, sp + st[3], st[0], 12, Color(0.12, 0.25, 0.5))


## Teksti tien suuntaisesti (luettavaan suuntaan), keskellä pisteiden a ja b välissä, siirrettynä sivulle.
func _road_label(v: CanvasItem, a: Vector2, b: Vector2, text: String, col: Color, fs: int, side: float) -> void:
	var font := ThemeDB.fallback_font
	var ang := (b - a).angle()
	if ang > PI / 2.0 or ang < -PI / 2.0:
		ang += PI
	var tw := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	v.draw_set_transform((a + b) / 2.0 + Vector2(0, side).rotated(ang), ang)
	v.draw_string_outline(font, Vector2(-tw / 2.0, 0), text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, 3, Color(PAPER, 0.8))
	v.draw_string(font, Vector2(-tw / 2.0, 0), text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, col)
	v.draw_set_transform(Vector2.ZERO)


func _place(v: CanvasItem, text: String, p: Vector2, fs: int, col := INK) -> void:
	var tw := ThemeDB.fallback_font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	_outlined(v, p - Vector2(tw / 2.0, 0), text, fs, col)


func _outlined(v: CanvasItem, p: Vector2, text: String, fs: int, col: Color) -> void:
	var font := ThemeDB.fallback_font
	v.draw_string_outline(font, p, text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, 4, Color(PAPER, 0.85))
	v.draw_string(font, p, text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, col)


## Neittävä–Vaala-kartan kohteiden merkit.
func _poi_icon_on(ci: CanvasItem, p: Vector2, kind: String) -> void:
	var font := ThemeDB.fallback_font
	match kind:
		"home":
			_house_icon_on(ci, p, Color(0.8, 0.15, 0.1))
		"siitari":
			ci.draw_rect(Rect2(p - Vector2(8, 7), Vector2(16, 14)), Color(0.55, 0.05, 0.06))
			ci.draw_string(font, p + Vector2(-4, 5), "S", HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color(1.0, 0.92, 0.6))
		"shop":
			ci.draw_circle(p, 8.0, Color(1.0, 0.45, 0.0))
			ci.draw_string(font, p + Vector2(-4, 5), "K", HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color.WHITE)
		"beach":
			# Aurinkovarjo hiekalla.
			ci.draw_rect(Rect2(p + Vector2(-8, 3), Vector2(16, 4)), Color(0.9, 0.8, 0.5))
			ci.draw_colored_polygon(PackedVector2Array([p + Vector2(-8, -3), p + Vector2(0, -9), p + Vector2(8, -3)]), Color(0.9, 0.2, 0.2))
			ci.draw_line(p + Vector2(0, -3), p + Vector2(0, 4), INK, 1.5)
		"statue":
			ci.draw_rect(Rect2(p + Vector2(-5, 2), Vector2(10, 5)), Color(0.45, 0.43, 0.42))
			ci.draw_circle(p + Vector2(0, -7), 2.5, Color(0.42, 0.3, 0.16))
			ci.draw_line(p + Vector2(0, -5), p + Vector2(0, 2), Color(0.42, 0.3, 0.16), 3.0)
		"laavu":
			ci.draw_colored_polygon(PackedVector2Array([p + Vector2(-8, 6), p + Vector2(-2, -7), p + Vector2(8, 6)]), Color(0.45, 0.33, 0.2))
			ci.draw_circle(p + Vector2(5, 8), 2.5, Color(0.95, 0.5, 0.1))
		"dock":
			ci.draw_line(p + Vector2(-8, -2), p + Vector2(4, -2), Color(0.5, 0.38, 0.24), 4.0)
			# Soutuvene laiturin kyljessä.
			ci.draw_colored_polygon(PackedVector2Array([p + Vector2(-6, 3), p + Vector2(6, 3), p + Vector2(4, 7), p + Vector2(-4, 7)]), Color(0.75, 0.2, 0.12))
		"harbor":
			# Ankkuri: varsi, poikkipuu, renkaat ja kaareva pohja.
			ci.draw_line(p + Vector2(0, -7), p + Vector2(0, 6), INK, 2.0)
			ci.draw_line(p + Vector2(-4, -3), p + Vector2(4, -3), INK, 2.0)
			ci.draw_arc(p + Vector2(0, 0), 7.0, deg_to_rad(20), deg_to_rad(160), 12, INK, 2.0)
			ci.draw_arc(p + Vector2(0, -8), 2.0, 0.0, TAU, 10, INK, 1.5)
		"barrel":
			# Tynnyrisauna kyljellään vaunun päällä, piippu.
			ci.draw_rect(Rect2(p + Vector2(-9, -5), Vector2(18, 10)), Color(0.55, 0.36, 0.2))
			for x in [-4.0, 4.0]:
				ci.draw_line(p + Vector2(x, -5), p + Vector2(x, 5), Color(0.3, 0.2, 0.12), 1.5)
			ci.draw_line(p + Vector2(5, -5), p + Vector2(5, -10), INK, 2.0)
			ci.draw_circle(p + Vector2(-5, 7), 2.0, INK)
			ci.draw_circle(p + Vector2(5, 7), 2.0, INK)
		"sauna":
			_house_icon_on(ci, p, Color(0.4, 0.22, 0.12))
		"zabuki":
			# Oluttuoppi: keltainen lasi, vaahto ja kahva.
			ci.draw_rect(Rect2(p + Vector2(-5, -6), Vector2(9, 13)), Color(0.95, 0.7, 0.15))
			ci.draw_rect(Rect2(p + Vector2(-5, -8), Vector2(9, 3)), Color(1.0, 0.98, 0.9))
			ci.draw_arc(p + Vector2(5, 0), 3.5, -PI / 2, PI / 2, 8, INK, 2.0)
			ci.draw_rect(Rect2(p + Vector2(-5, -8), Vector2(9, 15)), INK, false, 1.0)
		"gasthaus":
			# Sänky: runko, tyyny ja peitto.
			ci.draw_rect(Rect2(p + Vector2(-9, -6), Vector2(18, 12)), Color(0.2, 0.25, 0.45))
			ci.draw_rect(Rect2(p + Vector2(-7, -1), Vector2(14, 5)), Color(0.95, 0.93, 0.85))
			ci.draw_rect(Rect2(p + Vector2(-7, -4), Vector2(5, 3)), Color(1, 1, 1))
		"apteekki":
			# Vihreä risti valkoisella pohjalla.
			ci.draw_rect(Rect2(p - Vector2(8, 8), Vector2(16, 16)), Color(0.97, 0.97, 0.94))
			ci.draw_rect(Rect2(p - Vector2(8, 8), Vector2(16, 16)), INK, false, 1.0)
			ci.draw_rect(Rect2(p - Vector2(2, 6), Vector2(4, 12)), Color(0.1, 0.55, 0.25))
			ci.draw_rect(Rect2(p - Vector2(6, 2), Vector2(12, 4)), Color(0.1, 0.55, 0.25))
		"atm":
			ci.draw_rect(Rect2(p - Vector2(6, 5), Vector2(12, 10)), Color(0.1, 0.45, 0.25))
			ci.draw_string(font, p + Vector2(-4, 4), "€", HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color.WHITE)
		"lava":
			# Punamullattu tanssilava: pitkä runko ja matala harjakatto.
			ci.draw_rect(Rect2(p + Vector2(-9, -3), Vector2(18, 9)), Color(0.55, 0.16, 0.11))
			ci.draw_colored_polygon(PackedVector2Array([p + Vector2(-11, -3), p + Vector2(0, -9), p + Vector2(11, -3)]), Color(0.36, 0.12, 0.1))
			for x in [-5.0, 0.0, 5.0]:
				ci.draw_rect(Rect2(p + Vector2(x - 1.5, -1), Vector2(3, 3)), Color(0.98, 0.85, 0.5))
		"church":
			ci.draw_line(p + Vector2(0, -9), p + Vector2(0, 7), INK, 2.5)
			ci.draw_line(p + Vector2(-5, -4), p + Vector2(5, -4), INK, 2.5)
		"station":
			ci.draw_rect(Rect2(p - Vector2(9, 4), Vector2(18, 8)), INK)
			for x in [-6.0, 0.0]:
				ci.draw_rect(Rect2(p + Vector2(x, -2), Vector2(4, 4)), PAPER)


## Rautatie: musta viiva valkoisin välein.
func _rail_on(ci: CanvasItem, pts: PackedVector2Array, w: float) -> void:
	ci.draw_polyline(pts, INK, w)
	for i in pts.size() - 1:
		ci.draw_dashed_line(pts[i], pts[i + 1], Color(0.95, 0.93, 0.85), w - 1.5, 6.0)


## Mopo sivulta: kaksi rengasta ja runko.
func _mopo_icon_on(ci: CanvasItem, p: Vector2) -> void:
	var col := Color(0.15, 0.3, 0.6)
	for o in [-5.0, 5.0]:
		ci.draw_circle(p + Vector2(o, 2), 3.2, col)
	ci.draw_rect(Rect2(p + Vector2(-5, -4), Vector2(10, 4)), col)


func _house_icon(p: Vector2, col: Color) -> void:
	_house_icon_on(self, p, col)


func _house_icon_on(ci: CanvasItem, p: Vector2, col: Color) -> void:
	ci.draw_rect(Rect2(p + Vector2(-6, -2), Vector2(12, 9)), col)
	ci.draw_colored_polygon(PackedVector2Array([p + Vector2(-8, -2), p + Vector2(0, -10), p + Vector2(8, -2)]), col.darkened(0.2))


func _laavu_icon(p: Vector2) -> void:
	_laavu_icon_on(self, p)


func _laavu_icon_on(ci: CanvasItem, p: Vector2) -> void:
	ci.draw_colored_polygon(PackedVector2Array([p + Vector2(-9, 6), p + Vector2(3, -8), p + Vector2(9, 6)]), Color(0.45, 0.28, 0.12))
	ci.draw_line(p + Vector2(-9, 6), p + Vector2(9, 6), INK, 2.0)
	ci.draw_circle(p + Vector2(-2, 3), 2.5, Color(0.95, 0.45, 0.1))


## Kylän julkiset paikat, joissa on jotain tekemistä: [nimi, paikka, käyty]. Kartalla vain yhteinen pieni kynäympyrä
## (ei kerrota, mitä paikassa on), nimi hiiren alla (_place_at). Käyty = paikan ensikäynti (tilat.first) kirjattu.
## Paikat, jotka kuka tahansa vaalalainen tietää; Sepon varasto ja rossirata vasta kun niistä kuulee (main.gd
## HEARD_PLACES). Salaiset ja syrjäiset löytyvät kuulemalla tehtävinä (lyijykynämerkinnät, _pencil_ring_on).
## Naapurit kartalla: [paikka (karttapikseli), nimi, tapaamisen merkintä (main.gd _talk_open)].


func _target_icon_on(ci: CanvasItem, p: Vector2) -> void:
	var col := Color(0.85, 0.1, 0.1)
	ci.draw_arc(p, 9.0, 0, TAU, 24, col, 2.5)
	ci.draw_line(p - Vector2(5, 5), p + Vector2(5, 5), col, 2.0)
	ci.draw_line(p + Vector2(-5, 5), p + Vector2(5, -5), col, 2.0)


func _you_icon(p: Vector2, ang: float) -> void:
	_you_icon_on(self, p, ang)


const YOU_R := 12.0  # oman merkin säde (kehä 11 px)


func _you_icon_on(ci: CanvasItem, p: Vector2, ang: float) -> void:
	# Kartan reunalla merkki pidetään kokonaan näkyvissä (muuten kehys leikkaa nuolen ja kehän).
	if ci is Control:
		var s: Vector2 = (ci as Control).size
		if s.x > 40.0 and s.y > 40.0:
			p = p.clamp(Vector2(YOU_R, YOU_R), s - Vector2(YOU_R, YOU_R))
	var f := Vector2(0, -1).rotated(ang)
	var r := f.orthogonal()
	ci.draw_circle(p, 11.0, Color(0.85, 0.1, 0.1, 0.25))
	ci.draw_colored_polygon(PackedVector2Array([p + f * 10.0, p - f * 6.0 + r * 6.0, p - f * 2.0, p - f * 6.0 - r * 6.0]), Color(0.85, 0.1, 0.1))


## Kolmiomittauksen (#255) harppiympyrät: pyöristyksen vyöhyke haaleana punakynävarjostuksena (päällekkäin tummuu,
## joten leikkausalue erottuu), harpin viiva näytetyllä etäisyydellä, harpin kärjen jälki ja mittaajan nimi.
## to_view: kartan koordinaatit (kylässä maailman x/z, Vaalassa kehys) näkymän pikseleiksi.
func _kolmio_rings_on(ci: CanvasItem, rings: Array, to_view: Callable) -> void:
	var col := Color(0.6, 0.1, 0.12)
	for r: Dictionary in rings:
		var c: Vector2 = to_view.call(r.c)
		var lo: float = float(r.lo) * _vzoom
		var hi: float = float(r.hi) * _vzoom
		ci.draw_arc(c, (lo + hi) / 2.0, 0, TAU, 96, Color(col.r, col.g, col.b, 0.14), maxf(1.0, hi - lo))
		ci.draw_arc(c, float(r.m) * _vzoom, 0, TAU, 96, Color(col.r, col.g, col.b, 0.8), 1.4, true)
		ci.draw_circle(c, 2.2, col)
		ci.draw_arc(c, 5.0, 0, TAU, 12, col, 1.2, true)
		_outlined(ci, c + Vector2(7, -6), "%s %s" % [r.who, Kolmio.dist_text(r.m)], 12, col)

## Juopon kertoma rahakätkö: käsin piirretty rasti ympyrässä ja €.
func _cache_icon_on(ci: CanvasItem, p: Vector2) -> void:
	var col := Color(0.75, 0.5, 0.0)
	ci.draw_arc(p, 10.0, 0, TAU, 20, col, 2.0)
	ci.draw_line(p - Vector2(5, 5), p + Vector2(5, 5), Color(0.6, 0.1, 0.05), 2.2)
	ci.draw_line(p + Vector2(-5, 5), p + Vector2(5, -5), Color(0.6, 0.1, 0.05), 2.2)
	_outlined(ci, p + Vector2(13, 5), "Kätkö 100 €", 13, col)

