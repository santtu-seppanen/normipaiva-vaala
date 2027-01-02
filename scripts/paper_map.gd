extends Control
## Paperikarttanäkymä (M): kellertävä paperi taitoksineen, maastokartan värit ja merkit,
## paikannimet, tienimet, kompassiruusu, mittakaava ja selite. Peli on pysäytettynä kun kartta on auki.
## Kaikki kartat zoomataan ja siirretään samalla tavalla: rulla zoomaa hiiren kohtaan, kello/toiminto (Q/E) tai
## kahden sormen nipistys zoomaa, W/A/S/D tai vetäminen siirtää, hyppy (välilyönti) keskittää pelaajaan, M tai Esc
## sulkee. Klikkaus asettaa kompassin kohteen (tarttuu lähimpään merkkiin), klikkaus kohteen päälle tai
## oikea nappi poistaa sen.
## Mökillä ja Vaalan mopomatkalla kartta on yksi iso Neittävä–Vaala-kartta mopomatkan kehyksessä (vaala.gd:
## origo mökin osoitepisteessä, x itään, z etelään): mökin piha, tie Vaalaan ja Vaalan keskusta kohteineen.


const LavanTalo := preload("res://scripts/oulujarven_lava.gd")
const Mokki := preload("res://scripts/mokki.gd")
const TavoitePaikka := preload("res://scripts/tavoite_paikka.gd")
const Kolmio := preload("res://scripts/kolmiomittaus.gd")
const RetkiVK := preload("res://scripts/retki_varuskunta.gd")

const MAP_W := 600.0
const INK := Color(0.22, 0.16, 0.1)
const PAPER := Color(0.93, 0.88, 0.74)
const VAALA_MAASTO := "res://assets/vaala/neittava/maasto.bin"
const VAALA_TIE := "res://assets/vaala/neittava/tie.json"
const Raitti := preload("res://scripts/vaala_raitti.gd")  # Gasthaus matkustajakodin siivessä (Raitti.gasthaus_xz)
const Paperitehdas := preload("res://scripts/rikos/paperitehdas.gd")  # portin paikka karttamerkille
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
## Oma kohde (alkuperäisen Normipäivän tapaan): klikkaus kartalla asettaa kompassin kohteen, oikea painike tai klikkaus
## kohteen päälle poistaa sen, ja perillä (compass.gd ARRIVE) se poistuu itsestään. Kohde kuuluu kartalle, jolta se
## asetettiin (target_map: neittava, vaala, kajaani tai varuskunta), ja poistuu, kun pelaaja siirtyy toisen kartan
## alueelle (_map_now). target on kartan kehyksessä; target_world() muuntaa maailmaan kompassia varten.
var has_target := false
var target := Vector2.ZERO
var target_map := ""

## Ohjattu kohde (matkaoppaan taksilinkki, main.gd show_retki_on_map): fn(kartta) -> piste kartan kehyksessä tai null. Kohde
## vaihtuu pelaajan kartan mukana (Neittävällä raja, Vaalassa tolppa), kunnes ollaan perillä kartalla _ohjaus_loppu.
## Pelaajan oma klikkaus tai poisto kartalla peruu ohjauksen.
var _ohjaus := Callable()
var _ohjaus_loppu := ""
var _ohjaus_kartta := ""  # kartta, jolle ohjattu kohde on jo asetettu

const SNAP_PX := 14.0
var _vaala := false  # true ensimmäisestä avauksesta lähtien: kaikki kartat piirretään _vaala_load-koodilla (ei kyläkarttaa)
var _vd := {}  # tie.json
## Kaksi karttaa: paperikartta piirtää pelaajan kartan (mopo_trip.world: "neittava" tai "vaala"), ladattu alue.
var _v_alue := "-"
var _vtex: ImageTexture  # tarkan maaston maankäyttökoodit (R8), piirretään vaala_kartta.gdshaderilla (_vland)
var _vland: Control  # maanpeite kartan alla (show_behind_parent), oma materiaali
var _vgrid := {}  # maastoruudukon nx, nz, x0, z0, cell
var _vcodes := PackedByteArray()
var _vtree_pts := PackedVector2Array()  # puumerkit metsään
var _vaala_rect := Rect2()  # Neittävä–Vaala-kartan alue (kahden kartan rajaus, _vaala_load)
var _vgrid_rect := Rect2()  # maastoruudukon koko alue (maanpeitteen tekstuuri piirretään tähän)
const VROAD_HALF := 4.0  # Vaalan asfalttitien puolileveys (vaala.gd ROAD_HALF)
const VROAD_STREET_HALF := 2.75  # kapea asfalttikatu (vaala.gd STREET_HALF)
const VROAD_GRAVEL_HALF := 2.6
const VROAD_OUT := Color(0.45, 0.25, 0.1)
const VROAD_FILL := Color(0.98, 0.86, 0.4)
## Näkymä (kaikki kartat): _vrect = kartan alue kartan kehyksessä (_frame_id: Vaalan kehys tai Kajaanin kartta), _vcenter
## keskipiste samassa kehyksessä, _vzoom pikseliä metrille.
var _vrect := Rect2()
var _vbld_pts := PackedVector2Array()  # rakennusten kolmiot (kehyksen x/z), yksi piirtokutsu
var _vbld_idx := PackedInt32Array()
var _vbld_cols := PackedColorArray()
var _vpois: Array = []  # [nimi, paikka, laji, aina näkyvä]
var _vzoom := 0.3
const ZOOM_OPEN := 0.6  # kyläkartta avattaessa (px/m), pelaaja keskellä
const ZOOM_OPEN_OSM := 0.42  # Kajaanin ja varuskunnan kartta avattaessa, pelaaja keskellä
var _vwater_names: Array = []  # [nimi, paikka] (Kajaani ja varuskunta; Vaalan järvet _draw_vaala_map)
var _vlabel_order: Array = []  # [pituus m, sivutie] pisin ensin (_draw_road_names)
## Rakennukset, jotka piirretään julkisina (tummanpunainen) myös ilman nimeä.
const PUBLIC_TYPES := ["church", "train_station", "civic", "school", "library", "hotel", "retail", "commercial", "public",
	"bus_station", "fire_station", "hospital", "ruins", "military", "sports_hall", "townhall", "mansion"]
const FOOT_HW := ["footway", "cycleway", "path", "pedestrian", "track", "steps", "bridleway"]
const MAIN_HW := ["motorway", "trunk", "trunk_link", "primary", "primary_link", "secondary", "secondary_link", "tertiary", "tertiary_link"]
## Kajaanin maankäyttökoodit (kajaani.py CODES: metsä, nurmi, piha, kiveys, vesi, rata, sora) Vaalan kartan koodeiksi.
const KAJ_CODES := [0, 8, 4, 4, 3, 7, 9]
## Kajaanin OSM-rakennusten nimistä vain 90-luvulla samannimiset (nykyliikkeet eivät kuulu peliin, kajaani.py).
const KAJ_NAMES := ["kirkko", "Raatihuone", "linna", "kirjasto", "Kainuun Museo", "voimalaitos", "paloasema", "virastotalo",
	"Kajaanihalli", "kartano", "Kansanpirtti", "Musiikkiopisto", "Lussitupa", "Renforssin talo", "Koskikara", "seurakun",
	"Oikeus- ja poliisitalo", "Kaukametsän", "Linja-autoasema", "rautatieasema", "Taidemuseo"]
const PRIKAATI_GATE := Vector2(-1116.0, 2002.0)  # Hoikankankaan pääportti Kajaanin kehyksessä (retki_varuskunta.gd)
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
		# Kaikki kartat samalla piirtokoodilla (_vaala_load: Neittävä, Vaala, Kajaani tai varuskunta pelaajan paikan mukaan).
		_vaala_load()
		_vrect = _vaala_rect
		_vfit()
		if _osm_area():
			_vzoom = ZOOM_OPEN_OSM
			_center_on_me()
			_rajaa_paikkoihin()
		Sfx.play("paperi_taitto", -6.0)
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


## Kajaanin ja varuskunnan kartta avattaessa: pelaaja ja aina nimellä näkyvät paikat (baarit, linna, tarinan kohteet) samaan
## kuvaan (V-624). Kaukana olevat jäävät pois, jos kuva menisi pienemmäksi kuin ZOOM_VAHIN.
const ZOOM_VAHIN := 0.22


func _rajaa_paikkoihin() -> void:
	var me := _vaala_me()
	if me.is_empty():
		return
	var r := Rect2(me[0], Vector2.ZERO)
	var paikat: Array = (_tarina_merkit() + _vpois).filter(func(q: Array) -> bool: return q[3])
	paikat.sort_custom(func(a: Array, b: Array) -> bool: return (a[1] as Vector2).distance_to(me[0]) < (b[1] as Vector2).distance_to(me[0]))
	var tila := _view.size - Vector2(230, 70)  # nimille tilaa reunoilla
	for q: Array in paikat:
		var uusi := r.expand(q[1])
		if minf(tila.x / maxf(uusi.size.x, 1.0), tila.y / maxf(uusi.size.y, 1.0)) < ZOOM_VAHIN:
			continue
		r = uusi
	var fit := minf(_view.size.x / _vrect.size.x, _view.size.y / _vrect.size.y)
	_vzoom = clampf(minf(tila.x / maxf(r.size.x, 1.0), tila.y / maxf(r.size.y, 1.0)), maxf(fit, ZOOM_VAHIN), 0.9)
	_vcenter = _clamped(r.get_center() + Vector2(60.0 / _vzoom, 0.0))


## Näkymä pelaajan kohdalle (pelaajan paikka kartan kehyksessä, _vaala_me).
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


func _kohtaus() -> bool:
	return game != null and game.get("cutscene") != null and game.cutscene.busy


func _process(delta: float) -> void:
	if has_target and _map_now() not in ["", target_map]:
		_kohde_pois()  # kartalta poistuttiin
	_ohjaa_kartalla()
	if visible and _vaala and _vland != null:
		_vland.queue_redraw()  # maanpeite samassa ruudussa kuin muu kartta (ei yhden ruudun viivettä)
	if Input.is_action_just_pressed("map") or (visible and Input.is_action_just_pressed("pause")):
		if visible or not (get_tree().paused or CamCtl.typing or _kohtaus()):  # ei repun, valikon, kirjoitustehtävän tai välianimaation päälle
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
					if _drag_on and _dragged < DRAG_CLICK:
						_click(local)  # napautus: kompassin kohde
					_drag_on = false
			MOUSE_BUTTON_RIGHT:
				if event.pressed:
					clear_target()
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
	_ohjaus = Callable()
	_kohde_pois()


func _kohde_pois() -> void:
	has_target = false
	if _view != null:
		_view.queue_redraw()


## Kohde ohjelmasta (_ohjaus): asetetaan heti, jos pelaaja on kartalla, muuten kun hän tulee sellaiselle.
func ohjaa(fn: Callable, loppu: String) -> void:
	clear_target()
	_ohjaus = fn
	_ohjaus_loppu = loppu
	_ohjaus_kartta = ""
	_ohjaa_kartalla()


func _ohjaa_kartalla() -> void:
	var nyt := _map_now() if _ohjaus.is_valid() else ""
	if nyt == "" or nyt == _ohjaus_kartta:
		return
	_ohjaus_kartta = ""
	var p: Variant = _ohjaus.call(nyt)
	if p == null:
		return  # ei kohdetta tällä kartalla (tai Vaala rakentuu vielä): yritetään uudestaan
	_ohjaus_kartta = nyt
	target = p
	target_map = nyt
	has_target = true
	if _view != null:
		_view.queue_redraw()


## Kompassi (compass.gd ARRIVE): kohteen luona. Ohjaus jatkuu, jos tämä oli vasta välikohde (raja Neittävällä).
func perilla() -> void:
	if target_map == _ohjaus_loppu:
		_ohjaus = Callable()
	_kohde_pois()


## Kartan kehys, jossa pelaaja nyt on: Kajaanin kartat (kaupunki, varuskunta) tai Vaalan kehys (mökki, Neittävä, Vaala).
func _frame_id() -> String:
	if city != null or _varuskunta() != null:
		return "kajaani"
	return "vaala" if mopo_trip != null or mokki != null else ""


## Kartta, jonka alueella pelaaja on (sama valinta kuin _vaala_load), tai "" kun sitä ei voi sanoa: sisätiloissa,
## välianimaatioissa ja minipeleissä kohde säilyy. Muu retki kuin varuskunta on oma alueensa ilman karttaa.
func _map_now() -> String:
	match game.get("state") if game != null else "":
		"ulkona":
			return mopo_trip.alue if mopo_trip != null else ""
		"in_kajaani":
			return "kajaani"
		"in_retki":
			return "varuskunta" if _varuskunta() != null else "retki"
	return ""


## Kartan kehyksen piste maailmaan (x/z), samat kehykset kuin _vaala_me. null, jos kehystä ei ole nyt pelissä.
func _frame_to_world(p: Vector2) -> Variant:
	var at: Vector3
	if city != null:
		at = city.to_global(Vector3(p.x, 0.0, p.y))
	elif _varuskunta() != null:
		var c := p - RetkiVK.CENTER
		at = _varuskunta().to_global(Vector3(c.x, 0.0, c.y))
	elif mopo_trip != null and (_vaala_trip() or mopo_trip.vaala_valmis()):
		at = mopo_trip.vaala.to_global(Vector3(p.x, 0.0, p.y))
	elif mokki != null:
		# Mökillä ennen kuin Vaala on rakennettu: Mokki.to_map2 käänteisenä mökin omaan kehykseen.
		var b := deg_to_rad(Mokki.YARD_ROT_DEG)
		var l := (p - Mokki.YARD_C).rotated(-b)
		at = mokki.to_global(Vector3(l.x, 0.0, l.y))
	else:
		return null
	return Vector2(at.x, at.z)


## Kompassille: oma kohde maailman x/z:na tai null (ei kohdetta tai kohde on toisella kartalla).
func target_world() -> Variant:
	if not has_target or ("kajaani" if target_map in ["kajaani", "varuskunta"] else "vaala") != _frame_id():
		return null
	return _frame_to_world(target)


## Kompassille: pelaaja maailman x/z:na kartan "olet tässä" -kohdasta (Kajaanissa ja varuskunnassa niiden kävelijä,
## Vaalan matkalla jalan kävelijä tai mopo) tai null.
func me_world() -> Variant:
	var me := _vaala_me()
	return null if me.is_empty() else _frame_to_world(me[0])


## Klikkaus kartalla: kohde klikattuun kohtaan tai lähimpään merkkiin (alle SNAP_PX); klikkaus kohteen päälle poistaa.
func _click(local: Vector2) -> void:
	if not Rect2(Vector2.ZERO, _view.size).has_point(local):
		return
	if _frame_id() == "":
		return
	if has_target and target_map == _v_alue and _vpx(target).distance_to(local) < SNAP_PX:
		clear_target()
		Sfx.play("paperi", -12.0)
		return
	var best := (local - _view.size / 2.0) / _vzoom + _vcenter
	var bd := SNAP_PX
	for poi in _vpois:
		var d := _vpx(poi[1]).distance_to(local)
		if d < bd:
			bd = d
			best = poi[1]
	_ohjaus = Callable()
	target = best
	target_map = _v_alue
	has_target = true
	Sfx.play("paperi", -10.0)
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
	var head: Array = {"neittava": ["NEITTÄVÄ", "Mökki Paapeli (Kaisuantie 62), Salmiset ja Neittäväntie · OpenStreetMap, MML"],
		"vaala": ["VAALA", "Vaalan keskusta, lava ja Vuolijoentie · OpenStreetMap, MML"],
		"kajaani": ["KAJAANI", "Keskusta 1990-luvulla: asema, tori, Kauppakatu ja linnan rauniot · OpenStreetMap, MML"],
		"varuskunta": ["HOIKANKANGAS", "Kainuun prikaatin varuskunta 1990-luvulla: portti, kasarmit ja Prikaatinkenttä · OpenStreetMap, MML"]}.get(_v_alue,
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
	var end_y := _legend_vaala(side + Vector2(10, 228))
	# Ohjeet heti selitteen alle (ei päällekkäin), näppäimet asetuksista.
	var k := func(a: String) -> String: return Settings.action_key(a)
	var help := ["Rulla / %s %s: zoomaa · %s%s%s%s / vedä: siirrä" % [k.call("bell"), k.call("interact"), k.call("forward"),
		k.call("left"), k.call("back"), k.call("right")],
		"%s: keskitä itseesi · %s sulje" % [k.call("jump"), k.call("map")],
		"Klikkaa: oma kohde · oikea: poista"]
	if Syote.ohjain:
		var n := func(rooli: String) -> String: return Syote.roolin_nimi(rooli)
		help = ["%s %s: zoomaa · vasen tatti: siirrä" % [n.call("isku"), n.call("tarkenna")], "%s: keskitä itseesi · %s sulje" % [n.call("hyppy"), n.call("takaisin")],
			"Oikea tatti: osoita", "%s: oma kohde · %s: poista" % [n.call("paa"), n.call("toinen")]]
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


## Selitteen kohteet kartoittain (merkit _poi_icon_on); viivat ja alueet ovat kaikilla kartoilla samat (LEGEND_LINES).
const LEGEND_POIS := {
	"neittava": [["home", "Mökki Paapeli"], ["beach", "Salmisen uimaranta"], ["statue", "Ranta-Rosvo"], ["laavu", "Keskimmäisen laavu"],
		["barrel", "Tynnyrisauna"], ["dock", "Laituri ja soutuvene"], ["farm", "Kaisuan tila"], ["link", "Toinen kartta (mopolla)"]],
	"vaala": [["siitari", "Hotelli-Ravintola Siitari"], ["shop", "K-Market Tervaportti"], ["zabuki", "Zabuki (olut, burgerit)"],
		["gasthaus", "Gasthaus (yö 10 mk)"], ["apteekki", "Apteekki"], ["atm", "Pankkiautomaatti"], ["lava", "Oulujärven lava"],
		["church", "Kirkko"], ["station", "Rautatieasema"], ["harbor", "Vaalan satama (muskelivene)"], ["link", "Toinen kartta (mopolla)"]],
	"kajaani": [["station", "Rautatieasema"], ["bus", "Linja-autoasema"], ["church", "Kirkko"], ["townhall", "Raatihuone"],
		["castle", "Linnan rauniot"], ["bar", "Baari (Taneli, Kympin p.)"], ["club", "Yökerho (Domino, Marilyn, TT)"], ["tehdas", "Paperitehdas"], ["taxi", "Taksi Hoikankankaalle"], ["named", "Muistomerkki, julkinen talo"],
		["link", "Kainuun prikaati (suunta)"]],
	"varuskunta": [["gate", "Portti ja vartiosto"], ["taxi", "Taksi Kajaaniin"], ["cafe", "Sotilaskoti"], ["food", "Hoikanhovi (ruokala)"],
		["range", "Ampumarata"], ["drill", "Sulkeiskenttä"], ["named", "Kasarmi, halli"], ["link", "Kajaanin keskusta (suunta)"]],
}
const LEGEND_LINES := [["road", "Päätie"], ["street", "Katu"], ["gravel", "Soratie"], ["rail", "Rautatie"], ["foot", "Polku"],
	["fence", "Aita"], ["forest", "Metsä"], ["park", "Puisto, nurmi"], ["field", "Pelto"], ["bog", "Suo"], ["water", "Vesi"],
	["pitch", "Kenttä"], ["building", "Rakennus"], ["public", "Julkinen talo"]]


func _legend_vaala(p: Vector2) -> float:
	var font := ThemeDB.fallback_font
	draw_string(font, p, "SELITE", HORIZONTAL_ALIGNMENT_LEFT, -1, 16, INK)
	var pois: Array = []
	if _v_alue == "":
		pois = (LEGEND_POIS.neittava as Array).slice(0, 6) + (LEGEND_POIS.vaala as Array).slice(0, 10)  # ei toista karttaa
	else:
		pois = LEGEND_POIS.get(_v_alue, LEGEND_POIS.vaala)
	var items: Array = pois + [["tavoite", "Tavoite"], ["you", "Olet tässä"]] + LEGEND_LINES
	# Kohteet allekkain, viivat ja alueet kahteen palstaan.
	var first_area := pois.size() + 2
	var last_y := p.y
	for i in items.size():
		var row := i if i < first_area else first_area + (i - first_area) / 2
		var col := 0.0 if i < first_area else 120.0 * ((i - first_area) % 2)
		var y := p.y + 17 + row * 14.0 + (6.0 if i >= first_area else 0.0)
		last_y = maxf(last_y, y)
		var sym := Vector2(p.x + 14 + col, y)
		match items[i][0]:
			"road":
				draw_line(sym - Vector2(12, 0), sym + Vector2(12, 0), VROAD_OUT, 6.0)
				draw_line(sym - Vector2(12, 0), sym + Vector2(12, 0), VROAD_FILL, 3.0)
			"street":
				draw_line(sym - Vector2(12, 0), sym + Vector2(12, 0), VROAD_OUT, 4.4)
				draw_line(sym - Vector2(12, 0), sym + Vector2(12, 0), Color(0.98, 0.9, 0.62), 2.2)
			"gravel":
				draw_line(sym - Vector2(12, 0), sym + Vector2(12, 0), INK.lightened(0.15), 2.0)
			"foot":
				draw_dashed_line(sym - Vector2(12, 0), sym + Vector2(12, 0), INK, 1.5, 5.0)
			"fence":
				draw_line(sym - Vector2(12, 0), sym + Vector2(12, 0), Color(0.35, 0.3, 0.26, 0.85), 1.2)
			"forest":
				draw_rect(Rect2(sym - Vector2(12, 6), Vector2(24, 12)), Color(0.66, 0.76, 0.52))
				draw_circle(sym, 2.0, Color(0.3, 0.45, 0.25))
			"park":
				draw_rect(Rect2(sym - Vector2(12, 6), Vector2(24, 12)), Color(0.8, 0.87, 0.63))
			"pitch":
				draw_rect(Rect2(sym - Vector2(12, 6), Vector2(24, 12)), Color(0.88, 0.8, 0.62))
				draw_rect(Rect2(sym - Vector2(12, 6), Vector2(24, 12)), Color(0.7, 0.55, 0.25), false, 1.0)
			"rail":
				_rail_on(self, PackedVector2Array([sym - Vector2(12, 0), sym + Vector2(12, 0)]), 3.0)
			"field":
				draw_rect(Rect2(sym - Vector2(12, 6), Vector2(24, 12)), Color(0.93, 0.82, 0.5))
				draw_rect(Rect2(sym - Vector2(12, 6), Vector2(24, 12)), Color(0.7, 0.55, 0.25), false, 1.0)
			"bog":
				draw_rect(Rect2(sym - Vector2(12, 6), Vector2(24, 12)), Color(0.78, 0.84, 0.82))
				draw_line(sym - Vector2(8, 0), sym + Vector2(8, 0), Color(0.3, 0.5, 0.7), 1.0)
			"water":
				draw_rect(Rect2(sym - Vector2(12, 6), Vector2(24, 12)), Color(0.55, 0.72, 0.86))
				draw_rect(Rect2(sym - Vector2(12, 6), Vector2(24, 12)), Color(0.2, 0.4, 0.65), false, 1.0)
			"building":
				draw_rect(Rect2(sym - Vector2(6, 5), Vector2(12, 10)), INK)
			"public":
				draw_rect(Rect2(sym - Vector2(6, 5), Vector2(12, 10)), Color(0.55, 0.22, 0.16))
			"named":
				draw_circle(sym, 2.5, Color(0.55, 0.22, 0.16))
			"link":
				var col_l := Color(0.6, 0.08, 0.05)
				draw_line(sym - Vector2(10, 0), sym + Vector2(4, 0), col_l, 3.0)
				draw_colored_polygon(PackedVector2Array([sym + Vector2(12, 0), sym + Vector2(3, -6), sym + Vector2(3, 6)]), col_l)
			"tavoite":
				_tavoite_icon_on(self, sym, 0.55)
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
	var vk := _varuskunta()
	if vk != null and vk.walker != null:
		# Varuskunnan paikallinen kehys = Kajaanin kehys - CENTER (retki_varuskunta.gd kp).
		var wp: Vector3 = vk.to_local(vk.walker.global_position)
		var wf: Vector3 = vk.global_transform.basis.inverse() * (-vk.walker.global_transform.basis.z)
		return [Vector2(wp.x, wp.z) + RetkiVK.CENTER, atan2(wf.z, wf.x) + PI / 2.0]
	if _vaala_trip():
		# Jalan (mopo parkissa) merkki on kävelijän paikalla: kolmiomittauksen ympyrät mitataan kävelijästä (main.gd _kolmio_me).
		var m: Node3D = mopo_trip.on_foot if is_instance_valid(mopo_trip.on_foot) else mopo_trip.mopo
		var lp: Vector3 = mopo_trip.vaala.to_local(m.global_position)
		var f: Vector3 = mopo_trip.vaala.global_transform.basis.inverse() * (-m.global_transform.basis.z)
		return [Vector2(lp.x, lp.z), atan2(f.z, f.x) + PI / 2.0]
	if mopo_trip != null and mopo_trip.vaala_valmis() and player != null:
		# Mökillä jalan: sama maailma, paikka suoraan Vaalan kehyksessä.
		var lp: Vector3 = mopo_trip.vaala.to_local(player.global_position)
		var f: Vector3 = mopo_trip.vaala.global_transform.basis.inverse() * (-player.global_transform.basis.z)
		return [Vector2(lp.x, lp.z), atan2(f.z, f.x) + PI / 2.0]
	if mokki != null and player != null:
		# Mökillä ennen kuin Vaala on rakennettu: mökin kehys Vaalan kehykseen (Mokki.to_map2).
		var lp: Vector3 = mokki.to_local(player.global_position)
		var f: Vector3 = mokki.global_transform.basis.inverse() * (-player.global_transform.basis.z)
		var fm := Vector2(f.x, f.z).rotated(deg_to_rad(Mokki.YARD_ROT_DEG))
		return [Mokki.to_map2(Vector2(lp.x, lp.z)), atan2(fm.y, fm.x) + PI / 2.0]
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
	var vk := _varuskunta()
	var alue: String = "kajaani" if city != null else ("varuskunta" if vk != null else (mopo_trip.alue if mopo_trip != null else ""))
	if _vtex != null and alue == _v_alue:
		return
	_v_alue = alue
	_vtree_pts = PackedVector2Array()
	_vbld_pts = PackedVector2Array()
	_vbld_idx = PackedInt32Array()
	_vbld_cols = PackedColorArray()
	_vpois = []
	_vwater_names = []
	if _osm_area():
		_load_osm(vk)
	else:
		_load_nv()
	_vgrid_rect = Rect2(float(_vgrid.x0) - float(_vgrid.cell) / 2.0, float(_vgrid.z0) - float(_vgrid.cell) / 2.0,
		int(_vgrid.nx) * float(_vgrid.cell), int(_vgrid.nz) * float(_vgrid.cell))
	var nx: int = _vgrid.nx
	var nz: int = _vgrid.nz
	var x0: float = _vgrid.x0
	var z0: float = _vgrid.z0
	var cell: float = _vgrid.cell
	var codes := _vcodes
	# Koodit kuten vaala.gd: metsä, pelto, suo, vesi, piha, piennar, tie, rata (+ puisto ja kenttä Kajaanissa ja varuskunnassa).
	# Väri ja reunaviivat piirretään shaderilla (shaders/vaala_kartta.gdshader) Vaalan kartan tyyliin; tekstuurina ovat vain koodit.
	_vtex = ImageTexture.create_from_image(Image.create_from_data(nx, nz, false, Image.FORMAT_R8, codes))
	var mat := ShaderMaterial.new()
	mat.shader = load("res://shaders/vaala_kartta.gdshader")
	mat.set_shader_parameter("grid_size", Vector2(nx, nz))
	_vland.material = mat
	_vland.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	# Puumerkit metsiin: harva satunnaisesti hajotettu ruudukko (n. 36 m), vain metsäruuduille.
	var rng := RandomNumberGenerator.new()
	rng.seed = 4711
	var st := maxi(1, int(roundf(36.0 / cell)))
	for j in range(0, nz, st):
		for i in range(0, nx, st):
			var p := Vector2(x0 + (i + rng.randf() * st) * cell, z0 + (j + rng.randf() * st) * cell)
			var ci := clampi(int(roundf((p.x - x0) / cell)), 0, nx - 1)
			var cj := clampi(int(roundf((p.y - z0) / cell)), 0, nz - 1)
			if codes[cj * nx + ci] == 0 and rng.randf() < 0.7 and (_osm_area() or Mokki.zone_sd(p) > 0.0):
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
		var col := INK  # tavalliset talot mustina kuten selitteessä (_legend_vaala)
		if bd.name != "" or bd.type in PUBLIC_TYPES:
			col = Color(0.55, 0.22, 0.16)
		var base := _vbld_pts.size()
		_vbld_pts.append_array(pts)
		for t in tris:
			_vbld_idx.append(base + t)
		for k in pts.size():
			_vbld_cols.append(col)
	# Tienimet: pisin pätkä ensin, jotta saman nimen toistot karsiutuvat lyhyistä (_draw_road_names).
	_vlabel_order = []
	for r in _vd.side_roads:
		if r.name == "" or r.pts.size() < 2 or r.name == "Vaalan tori":
			continue
		var len := 0.0
		for q in r.pts.size() - 1:
			len += Vector2(r.pts[q][0], r.pts[q][1]).distance_to(Vector2(r.pts[q + 1][0], r.pts[q + 1][1]))
		if len >= 45.0:
			_vlabel_order.append([len, r])  # lyhyen tien nimi valuisi viereisten teiden päälle (Veturitallintie)
	_vlabel_order.sort_custom(func(a: Array, b: Array) -> bool: return a[0] > b[0])
	if _osm_area():
		_osm_pois(vk)
	else:
		_nv_pois()


## Hoikankankaan varuskunta (retki_varuskunta.gd), kun pelaaja on siellä, muuten null.
func _varuskunta() -> Node3D:
	if city != null or game == null or game.get("_retki_id") != "varuskunta" or game.get("state") != "in_retki":
		return null
	var r = game.get("retki_int")
	return r if r is Node3D and is_instance_valid(r) and r.get("data") is Dictionary else null


## Kajaanin tai varuskunnan kartta (OSM-aineisto Kajaanin kehyksessä), ei Neittävä–Vaala-maailma.
func _osm_area() -> bool:
	return _v_alue in ["kajaani", "varuskunta"]


## Neittävän kartta (tai yhteinen Neittävä–Vaala-kartta ilman mopomatkaa): mökin kerrokset ja järviseutu.
func _nv_neittava() -> bool:
	return _v_alue in ["", "neittava"]


## Vaalan keskustan kartta (tai yhteinen kartta).
func _nv_vaala() -> bool:
	return _v_alue in ["", "vaala"]


## Kajaani (kajaani.gd: kartta.json ja maasto.bin) ja Hoikankankaan varuskunta (varuskunta.json) Vaalan kartan rakenteeseen
## (_vd: side_roads, buildings, parkings, squares, fences), jotta kaikki kartat piirtyvät samalla koodilla. Tienleveys OSM:stä
## ("w"), pääkadut asfalttina, muut kadut kapeina katuina ja kevyt liikenne katkoviivoina; maanpeite koodeiksi
## (vaala_kartta.gdshader: 0 metsä, 3 vesi, 4 piha, 7 rata, 8 puisto, 9 kenttä).
func _load_osm(vk: Node3D) -> void:
	var src: Dictionary = city.data if city != null else vk.data
	_vd = {"road": [], "signs": [], "bridges": [], "branches": [], "side_roads": [], "buildings": [], "parkings": [],
		"squares": [], "fences": []}
	for r in src.roads:
		var hw: String = r.type
		var e := {"kind": "road", "hw": hw, "name": r.name, "surface": "asphalt", "pts": r.pts, "w": float(r.get("w", 6.0))}
		if not hw in FOOT_HW and not hw in MAIN_HW:
			e.street = 1
		_vd.side_roads.append(e)
	for r in src.get("rails", []):
		# Ratapihan sivuraiteet (service) ohuina: Kajaanin asemalla raiteita on rinnakkain 5 m välein.
		_vd.side_roads.append({"kind": "rail", "hw": "", "name": "", "surface": "", "pts": r.pts, "thin": r.get("service", "") != ""})
	var names: Dictionary = RetkiVK.NAMES if vk != null else {}
	for b in src.buildings:
		if b.type == "roof":
			continue  # katokset (laituri, huoltoasema) eivät ole rakennuksia kartalla
		var nm: String = b.name
		if names.has(int(b.id)):
			nm = (names[int(b.id)] as String).capitalize()  # varuskunnan 90-luvun kyltit (KASARMI 1)
		elif city != null and not KAJ_NAMES.any(func(k: String) -> bool: return nm.contains(k)):
			nm = ""
		_vd.buildings.append({"id": b.id, "type": b.type, "kind": b.type, "name": nm, "pts": b.pts})
	for pk in src.get("parkings", []):
		_vd.parkings.append(pk.pts)
	for sq in src.get("squares", []):
		_vd.squares.append({"name": sq.name, "pts": sq.pts})
	_vd.platforms = []
	for pl in src.get("platforms", []):
		if pl.closed == 1:
			_vd.squares.append({"name": "", "pts": pl.pts})
		else:
			_vd.platforms.append(pl.pts)  # laituri viivana (4 m)
	for f in src.get("barriers", src.get("fences", [])):
		_vd.fences.append(f.pts)
	for ar in src.get("areas", []):
		if ar.kind == "parking":
			_vd.parkings.append(ar.pts)
		elif ar.kind == "square":
			_vd.squares.append({"name": ar.name, "pts": ar.pts})
	# Maanpeite: Kajaani kajaani.gd:n ruudukosta (4 m), varuskunta OSM-alueista 4 m ruuduiksi kuten retki_varuskunta.gd
	# _classify (pohja kangasta = metsää).
	var codes := PackedByteArray()
	if city != null:
		var cr: Rect2 = city.grid_rect()
		_vaala_rect = cr
		_vgrid = {"nx": city._nx, "nz": city._nz, "x0": city._x0, "z0": city._z0, "cell": city._cell}
		codes = (city._codes as PackedByteArray).duplicate()
		for i in codes.size():
			codes[i] = KAJ_CODES[mini(codes[i], KAJ_CODES.size() - 1)]
	else:
		var rr: Array = src.rect
		_vaala_rect = Rect2(rr[0], rr[1], float(rr[2]) - float(rr[0]), float(rr[3]) - float(rr[1]))
		var cell := 4.0
		var nx := int(_vaala_rect.size.x / cell) + 1
		var nz := int(_vaala_rect.size.y / cell) + 1
		_vgrid = {"nx": nx, "nz": nz, "x0": _vaala_rect.position.x, "z0": _vaala_rect.position.y, "cell": cell}
		codes.resize(nx * nz)
		codes.fill(0)
		var code := {"grass": 8, "parking": 4, "square": 4, "pitch": 9, "water": 3}
		for kind: String in ["grass", "parking", "square", "pitch", "water"]:
			for ar in src.areas:
				if ar.kind != kind:
					continue
				var poly := PackedVector2Array()
				for q in ar.pts:
					poly.append(Vector2(q[0], q[1]))
				var lo := Vector2(INF, INF)
				var hi := -lo
				for q in poly:
					lo = lo.min(q)
					hi = hi.max(q)
				for j in range(maxi(0, floori((lo.y - _vaala_rect.position.y) / cell)), mini(nz, ceili((hi.y - _vaala_rect.position.y) / cell) + 1)):
					for i in range(maxi(0, floori((lo.x - _vaala_rect.position.x) / cell)), mini(nx, ceili((hi.x - _vaala_rect.position.x) / cell) + 1)):
						if Geometry2D.is_point_in_polygon(_vaala_rect.position + Vector2(i, j) * cell, poly):
							codes[j * nx + i] = code[kind]
				if kind == "water" and ar.name != "":
					# Nimi järven kartalle osuvan osan keskelle (Valkeajärvi jatkuu kartan reunan yli).
					var c := Vector2.ZERO
					var n := 0
					for j in nz:
						for i in nx:
							if codes[j * nx + i] == 3:
								c += _vaala_rect.position + Vector2(i, j) * cell
								n += 1
					if n > 0:
						_vwater_names.append([ar.name, c / n])
	_vcodes = codes


## Kajaanin ja varuskunnan kohteet: pelin paikat (spots) merkkeinä ja nimettyinä, nimetyt rakennukset ja muistomerkit pieninä
## niminä zoomatessa, kenttien ja vesien nimet.
func _osm_pois(vk: Node3D) -> void:
	for bd in _vd.buildings:
		if bd.name == "" or bd.name in ["Kajaanin rautatieasema", "Kajaanin kirkko", "Raatihuone", "Kajaanin linna", "Sotilaskoti",
				"Varuskuntaravintola Hoikanhovi"] or bd.name.begins_with("Pääportti"):
			continue  # nämä ovat merkkeinä (spots)
		var cen := Vector2.ZERO
		for q in bd.pts:
			cen += Vector2(q[0], q[1])
		_vpois.append([bd.name, cen / float(bd.pts.size()), "bus" if bd.type == "bus_station" else "named", bd.type == "bus_station"])
	if city != null:
		for bd in _vd.buildings:
			if bd.type == "train_station":
				var sc := Vector2.ZERO
				for q in bd.pts:
					sc += Vector2(q[0], q[1])
				_vpois.append(["Rautatieasema", sc / float(bd.pts.size()), "station", true])
		for sp: Array in [["kirkko", "Kajaanin kirkko", "church"], ["raatihuone", "Raatihuone", "townhall"],
				["linna", "Linnan rauniot", "castle"], ["taneli", "Pitkä Taneli", "bar"], ["domino", "Domino", "club"],
				["marilyn", "Marilyn", "club"], ["titty_twister", "Titty Twister", "club"], ["kympin_paikka", "Kympin paikka", "bar"], ["prikaati", "Taksi Hoikankankaalle", "taxi"]]:
			if city.spots.has(sp[0]):
				var q: Vector3 = city.spots[sp[0]][0]
				_vpois.append([sp[1], Vector2(q.x, q.z), sp[2], true])
		for p in city.data.get("pois", []):
			if p.kind in ["memorial", "monument", "museum", "theatre", "artwork", "attraction"] and not p.name.is_valid_int():
				_vpois.append([p.name, Vector2(p.p[0], p.p[1]), "named", false])
		# Kajaaninjoki: leveimmän joen kohta linnan lähellä (linna on joen saaressa).
		if city.spots.has("linna"):
			var lq: Vector3 = city.spots.linna[0]
			var best := Vector2.INF
			var best_n := -1
			var g := _vgrid
			for j in range(1, int(g.nz) - 1):
				for i in range(1, int(g.nx) - 1):
					var p := Vector2(float(g.x0) + i * float(g.cell), float(g.z0) + j * float(g.cell))
					var dl := p.distance_to(Vector2(lq.x, lq.z))
					if _vcodes[j * int(g.nx) + i] != 3 or dl > 450.0 or dl < 170.0:  # ei linnan nimen päälle
						continue
					var n := 0
					for dj in range(-4, 5):
						for di in range(-4, 5):
							var jj := clampi(j + dj, 0, int(g.nz) - 1)
							var ii := clampi(i + di, 0, int(g.nx) - 1)
							n += 1 if _vcodes[jj * int(g.nx) + ii] == 3 else 0
					if n > best_n or (n == best_n and p.distance_to(Vector2(lq.x, lq.z)) < best.distance_to(Vector2(lq.x, lq.z))):
						best_n = n
						best = p
			if best != Vector2.INF:
				_vwater_names.append(["Kajaaninjoki", best])
		return
	var cen := RetkiVK.CENTER
	for sp: Array in [["sotilaskoti", "Sotilaskoti", "cafe"], ["hoikanhovi", "Hoikanhovi", "food"], ["ammunta", "Ampumarata", "range"], ["sulkeiset", "Sulkeiset", "drill"],
			["bussi", "Taksi Kajaaniin", "taxi"]]:
		if vk.spots.has(sp[0]):
			var q: Vector3 = vk.spots[sp[0]][0]
			_vpois.append([sp[1], Vector2(q.x, q.z) + cen, sp[2], true])
	_vpois.append(["Pääportti", RetkiVK.GATE, "gate", true])
	for gt in vk.data.get("gates", []):
		if gt.name == "Takaportti":
			_vpois.append(["Takaportti", Vector2(gt.p[0], gt.p[1]), "gate", false])
	for ar in vk.data.areas:
		if ar.name != "" and ar.kind in ["pitch", "square"]:
			var c := Vector2.ZERO
			for q in ar.pts:
				c += Vector2(q[0], q[1])
			_vpois.append([ar.name.replace("Hoikankankaan ", "").capitalize() if ar.kind == "pitch" else ar.name, c / float(ar.pts.size()),
				"label", false])


## Neittävä–Vaala: tie.json (mopomatkan oma, jos se on jo ladattu) ja maankäyttö maasto.bin:stä tai ajonaikaisesta ruudukosta.
func _load_nv() -> void:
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
		codes = vl.kartan_koodit()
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
	# Kaksi karttaa: kartta rajataan rajan kohdalta (Neittävä päättyy rajaan B, Vaala alkaa paluuviivalta), toisen kartan
	# alue jää paperiksi (_mask_outside).
	if mopo_trip != null and _v_alue == "neittava":
		# Itäreuna itäkäytävän päästä (Keskimmäisen laavu on rajan B itäpuolella).
		_vaala_rect = _vaala_rect.intersection(Rect2(_vaala_rect.position, Vector2(mopo_trip.neittava.RAJA_B_KAYTAVA.x + 250.0 - _vaala_rect.position.x, _vaala_rect.size.y)))
	elif mopo_trip != null and _v_alue == "vaala" and not mopo_trip._vaala.yksi:  # data-lippu, ei käynnistä rakennusta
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


## Neittävä–Vaala: datasta rakennetut talot ja kohteet.
func _nv_pois() -> void:
	# Neittävän talot mökin OSM-aineistosta (assets/mokki/kartta.json, sama kuin 3D-Neittävä): Vaalan tie.json:sta ne on karsittu
	# oikean Neittävän alueelta (vaala.gd _drop_vaala_things_in_real_area).
	if _nv_neittava():
		for bd in Mokki.map_data().buildings:
			var pts := PackedVector2Array()
			for q: Vector2 in bd.poly:
				pts.append(Mokki.to_map2(q))
			if pts.size() > 3 and pts[0].distance_to(pts[pts.size() - 1]) < 0.01:
				pts.remove_at(pts.size() - 1)
			if pts.size() < 3 or not _vaala_rect.has_point(pts[0]):
				continue
			var tris := Geometry2D.triangulate_polygon(pts)
			if tris.is_empty():
				continue
			var base := _vbld_pts.size()
			_vbld_pts.append_array(pts)
			for t in tris:
				_vbld_idx.append(base + t)
			for k in pts.size():
				_vbld_cols.append(INK)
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
		_vbld_rect(kc + kf * (float(kk.len) / 2.0 + 2.0), kf, 5.6, 5.2, kcol)  # torni julkisivupäässä (vaala_talot.gd)
	if _vd.has("lava"):
		var base := _vbld_pts.size()
		var lp: PackedVector2Array = LavanTalo.pohja(_vd.lava)
		_vbld_pts.append_array(lp)
		for k in Geometry2D.triangulate_polygon(lp):
			_vbld_idx.append(base + k)
		for k in lp.size():
			_vbld_cols.append(Color(0.44, 0.48, 0.52))
	# Kohteet: [nimi, paikka, laji, aina nimellä].
	_vpois = []
	if _v_alue != "vaala":
		_vpois.append(["Mökki Paapeli", Mokki.to_map2(Mokki.COTTAGE_LOCAL), "home", true])
		_vpois.append(["Kaisuan tila", _kaisua_paikka(), "farm", true])
	if _v_alue != "neittava":
		_vpois.append(["Siitari", Vector2(_vd.siitari[0], _vd.siitari[1]), "siitari", true])
	if _vd.has("lava"):
		_vpois.append(["Oulujärven lava", Vector2(_vd.lava.x, _vd.lava.z), "lava", true])
	if _vd.has("satama"):
		_vpois.append(["Satama", Vector2(_vd.satama.x, _vd.satama.z), "harbor", true])
	for bd in _vd.buildings:
		var nm: String = bd.name
		if nm == "" and bd.type != "train_station":
			continue
		var cen := Vector2.ZERO
		for q in bd.pts:
			cen += Vector2(q[0], q[1])
		cen /= float(bd.pts.size())
		if nm.contains("K-Market"):
			_vpois.append(["K-Market Tervaportti", cen, "shop", true])
		elif bd.type == "train_station":
			_vpois.append([nm if nm != "" else "Rautatieasema", cen, "station", false])
		elif bd.type == "church" or nm.ends_with("kirkko"):
			_vpois.append([nm, cen, "church", nm.ends_with("kirkko")])
		else:
			_vpois.append([nm, cen, "named", false])
	_vpois.append(["Gasthaus", Raitti.gasthaus_xz(), "gasthaus", false])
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
	for pl in _vd.get("platforms", []):
		var lp := PackedVector2Array()
		for q in pl:
			lp.append(_vpx(Vector2(q[0], q[1])))
		v.draw_polyline(lp, Color(0.72, 0.7, 0.66), maxf(2.0, 4.0 * _vzoom))
	var plazas: Array = _vd.get("squares", []).duplicate()
	for r in _vd.side_roads:
		if r.name == "Vaalan tori":
			plazas.append(r)
	for r in plazas:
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
	var thin_rails: Array = []
	var foot: Array = []
	for r in _vd.side_roads:
		var pts := PackedVector2Array()
		for q in r.pts:
			pts.append(_vpx(Vector2(q[0], q[1])))
		if r.kind == "rail" and r.get("thin", false):
			thin_rails.append(pts)
		elif r.kind == "rail":
			rails.append(pts)
		elif r.hw in FOOT_HW:
			if r.name != "Vaalan tori":
				foot.append(pts)
		elif r.get("street", 0) == 1:
			items.append([pts, float(r.w) / 2.0 if r.has("w") else VROAD_STREET_HALF, 1, false])  # Kajaani: OSM-leveys
		elif r.hw in ["secondary", "tertiary", "residential"] or r.surface in ["asphalt", "paved"]:
			items.append([pts, float(r.w) / 2.0 if r.has("w") else VROAD_HALF, 0, false])
		else:
			items.append([pts, VROAD_GRAVEL_HALF, 2, false])
	for br in _vd.branches:
		var bpts := PackedVector2Array()
		for q in br.pts:
			bpts.append(_vpx(Vector2(q[0], q[2])))
		items.append([bpts, VROAD_HALF if br.gravel != 1 else VROAD_GRAVEL_HALF, 0 if br.gravel != 1 else 2, false])
	# Mökin kävelyalueen asfaltti (Neittäväntie Kaisuantien päässä): Vaalan tieverkossa sitä ei ole.
	for mr in (Mokki.map_data().roads if _nv_neittava() else []):
		if mr.type in ["tertiary", "secondary"]:
			for run in _mokki_runs(mr.pts):
				items.append([run, 3.2, 0, false])
	# Järviseudun tiet (vaala.gd _plan_north): Nuojuankoskentie, Keskimmäisentie ja Salmisentie eivät ole datassa.
	if mopo_trip != null and _v_alue == "neittava":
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
	for pts in thin_rails:
		v.draw_polyline(pts, INK.lightened(0.1), clampf(1.2 * z, 1.0, 2.5))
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
	if mopo_trip != null and mopo_trip.vaala_valmis() and mopo_trip.vaala.door_pos("zabuki") != Vector3.ZERO:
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


## Vaalan maanpeite (kartan alla): ruutukoodit shaderilla (vaala_kartta.gdshader) maastokartan väreihin ja reunaviivoihin.
func _draw_vaala_land() -> void:
	if _vtex == null or not _vaala or _vland.material == null:
		return
	(_vland.material as ShaderMaterial).set_shader_parameter("px_per_cell", float(_vgrid.cell) * _vzoom)
	_vland.draw_texture_rect(_vtex, Rect2(_vpx(_vgrid_rect.position), _vgrid_rect.size * _vzoom), false)


func _draw_vaala_map() -> void:
	var v := _view
	var font := ThemeDB.fallback_font
	v.draw_rect(Rect2(Vector2.ZERO, v.size), Color(0.95, 0.92, 0.82, 0.55))  # paperin sävy maanpeitteen (_vland) päälle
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
	if _nv_neittava():
		_draw_mokki_overlay(v)

	# Tiet ruskealla reunuksella ja keltaisella täytöllä, leveys metreinä (_draw_vaala_roads).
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
	_draw_road_names(v)
	_draw_fences(v)

	if _v_alue != "":
		_mask_outside(v)  # toisen kartan alue paperiksi (nimet ja merkit saavat jatkua reunan yli)
	# Nimien tila varataan tärkeysjärjestyksessä (V-624): oma paikka, suuntamerkit, kaikki merkit, kylän ja vesien nimet ja
	# lopuksi kohteiden nimet, jotka etsivät merkin ympäriltä vapaan paikan (_nimi).
	_nimet.clear()
	_merkit.clear()
	var me := _vaala_me()
	if not me.is_empty():
		var mp := _vpx(me[0]).clamp(Vector2(YOU_R, YOU_R), v.size - Vector2(YOU_R, YOU_R))
		_nimet.append(Rect2(mp - Vector2(YOU_R, YOU_R), Vector2(YOU_R, YOU_R) * 2.0))
	if _osm_area():
		_draw_link(v)
	else:
		_draw_raja(v, font)
	if _nv_neittava():
		_draw_terva(v)
	var order: Array = _tarina_merkit() + _vpois.filter(func(q: Array) -> bool: return not q[2] in ["named", "label", "bar", "club"]) + \
		_vpois.filter(func(q: Array) -> bool: return q[2] in ["bar", "club"]) + \
		_vpois.filter(func(q: Array) -> bool: return q[2] in ["named", "label"])
	var kohdat := {}  # indeksi -> merkin paikka
	for i in order.size():
		var kind: String = order[i][2]
		var p := _vpx(order[i][1])
		if kind in ["named", "label"] or (kind == "home" and _vzoom >= 1.2) or not Rect2(Vector2(-60, -20), v.size + Vector2(120, 40)).has_point(p):
			continue  # (mökin pihan omat merkit näkyvät lähempää)
		kohdat[i] = _merkki(v, p, kind)
	var sites := _mokki_sites(v) if _nv_neittava() else []
	# Paikannimet.
	if _nv_vaala():
		_place(v, "VAALA", _vpx(Vector2(float(_vd.siitari[0]) + 150.0, float(_vd.siitari[1]) - 260.0)), 26)
	if _nv_neittava():
		_place(v, "NEITTÄVÄ", _vpx(Vector2(-120.0, 120.0)), 20)
	for wn in _vwater_names:
		_place(v, wn[0], _vpx(wn[1]), 15, Color(0.15, 0.3, 0.55))
	# Järvet: Oulujärvi luoteessa ja kaakossa, Neittävän järviseutu (vaala_bake.py NORTH_LAKES).
	for lk in ([["Oulujärvi", Vector2(1380.0, 260.0)], ["Likanen", Vector2(80.0, 300.0)]] if not _osm_area() else []):
		if _v_alue == "" or _vrect.has_point(lk[1]):
			_place(v, lk[0], _vpx(lk[1]), 15, Color(0.15, 0.3, 0.55))
	if _vzoom >= 0.45:
		for nl in _vd.get("north_lakes", []):
			_place(v, nl.name, _vpx(Vector2(nl.c[0], nl.c[1])), 12, Color(0.15, 0.3, 0.55))
	for sg in _vd.signs:
		if sg.kind == "river":
			var q: Array = road[sg.i]
			_place(v, "Oulujoki", _vpx(Vector2(q[0] - 140.0, q[2] + 40.0)), 15, Color(0.15, 0.3, 0.55))

	# Kohteiden nimet: tärkeät aina, muut zoomatessa ja vain, jos nimelle on tilaa.
	for i in order.size():
		var poi: Array = order[i]
		var kind: String = poi[2]
		if kind == "named" or kind == "label":
			var p := _vpx(poi[1])
			if _vzoom < (0.9 if kind == "named" else 0.7) or not Rect2(Vector2(-60, -20), v.size + Vector2(120, 40)).has_point(p):
				continue
			var tw := font.get_string_size(poi[0], HORIZONTAL_ALIGNMENT_LEFT, -1, 11).x
			var at := p + ((Vector2(-6 - tw, 4) if p.x + 6 + tw > v.size.x - 4 else Vector2(6, 4)) if kind == "named" else Vector2(10, 14))
			var box := Rect2(at - Vector2(0, 10), Vector2(tw, 13))
			if _paallekkain(box) > 0.0:
				continue
			_nimet.append(box)
			if kind == "named":
				v.draw_circle(p, 2.5, Color(0.55, 0.22, 0.16))
			v.draw_string(font, at, poi[0], HORIZONTAL_ALIGNMENT_LEFT, -1, 11, INK.lightened(0.1))
		elif kohdat.has(i) and (poi[3] or _vzoom >= 0.9):
			var col := Color(0.7, 0.3, 0.0) if kind == "shop" else (Color(0.6, 0.08, 0.05) if kind in ["siitari", "lava", "home", "zabuki", "gasthaus",
				"bar", "club", "taxi", "range", "drill", "cafe", "food", "kamppa", "tehdas"] else INK)
			_nimi(v, kohdat[i], poi[0], 13, col, not kind in ["bar", "club"])  # vierekkäiset baarit: nimi kun mahtuu
	for st: Array in sites:
		_nimi(v, st[1], st[0], 12, Color(0.12, 0.25, 0.5))
	if not _osm_area() and mopo_trip != null and mopo_trip.world.atm_pos != Vector3.ZERO:
		var ap: Vector3 = mopo_trip.world.atm_pos
		_poi_icon_on(v, _vpx(Vector2(ap.x, ap.z)) + Vector2(0, 14), "atm")

	if game != null and not _osm_area():
		for m in game.cache_markers():
			if m[0] == "vaala" and _v_alue != "neittava":
				_cache_icon_on(v, _vpx(m[1]))
		_kolmio_rings_on(v, game.kolmio_rings("vaala"), _vpx)
	# Mopo: mökin pihassa tai Vaalassa parkissa; pelaaja.
	if not _osm_area() and mokki != null and not _vaala_trip() and mokki.mopo_parked != null and mokki.mopo_parked.visible:
		var lp: Vector3 = mokki.to_local(mokki.mopo_parked.global_position)
		_mopo_icon_on(v, _pxl(Vector2(lp.x, lp.z)))
	if game != null:
		for p: Vector2 in TavoitePaikka.hae(game, game._tav_vaihe, _v_alue):  # tarinan tavoite (sama "!" kompassissa ja tutkassa)
			_tavoite_icon_on(v, _vpx(p))
	if has_target and target_map == _v_alue:
		_target_icon_on(v, _vpx(target))
	if not me.is_empty():
		_you_icon_on(v, _vpx(me[0]), me[1])


## Kartan raja (kaksi karttaa): Neittävän kartassa rajan B kohdalla "Vaalaan", Vaalan kartassa paluuviivalla
## "Neittävälle". Mopolla rajan yli mennään välianimaation kautta toiselle kartalle (mopo_trip.gd raja).
func _rajan_vieressa(p: Vector2) -> bool:
	return mopo_trip != null and _v_alue in ["neittava", "vaala"] and p.distance_to(_vpx(mopo_trip.raja_point())) < 130.0


## Kaisuan päärakennus kartan kehyksessä.
static func _kaisua_paikka() -> Vector2:
	for b: Dictionary in Mokki.map_data().buildings:
		if str(b.id) == Mokki.KAISUA_HOUSE:
			var c := Vector2.ZERO
			for q: Vector2 in b.poly:
				c += q
			return Mokki.to_map2(c / b.poly.size())
	return Mokki.to_map2(Vector2(-213.0, 121.0))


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
	var at := p + (Vector2(-tw - 8, -12) if p.x + 12 + tw > v.size.x - 4 else Vector2(8, -12))
	_outlined(v, at, text, 13, col)
	_nimet.append(_nimen_ala(at, tw, 13))
	_nimet.append(Rect2(p - Vector2(12, 12), Vector2(24, 24)))


## Sivuteiden ja katujen nimet tien suuntaisesti, pisin pätkä ensin (_vlabel_order). Sama nimi toistuu vasta 320 px:n päässä
## (Kajaanin kadut ovat OSM:ssä monena pätkänä). Pääteiden ja -katujen nimet jo kaukaa (0,4 px/m), muut zoomatessa (0,9).
func _draw_road_names(v: Control) -> void:
	var done := {}  # nimi -> [pikselipaikat]
	var inside := Rect2(Vector2(20, 12), v.size - Vector2(40, 24))
	for e in _vlabel_order:
		var r: Dictionary = e[1]
		var main: bool = r.hw in MAIN_HW or r.name in ["Pahalahdentie", "Satamantie", "Sahanrannantie"]
		if _vzoom < (0.4 if main else 0.9):
			continue
		var k: int = r.pts.size() / 2
		var a := _vpx(Vector2(r.pts[k - 1][0], r.pts[k - 1][1]))
		var b := _vpx(Vector2(r.pts[k][0], r.pts[k][1]))
		var mid := (a + b) / 2.0
		if not inside.has_point(mid):
			continue
		if float(e[0]) * _vzoom < r.name.length() * 6.0:
			continue  # nimi ei mahdu pätkälle tällä zoomilla
		var seen: Array = done.get(r.name, [])
		if seen.any(func(q: Vector2) -> bool: return q.distance_to(mid) < 320.0):
			continue
		seen.append(mid)
		done[r.name] = seen
		_road_label(v, a, b, r.name, Color(0.35, 0.18, 0.08), 12 if main else 11, -6.0)


## Aidat ohuena viivana (varuskunnan aita, Kajaanin aidat ja muurit) zoomatessa.
func _draw_fences(v: Control) -> void:
	if _vzoom < 0.45:
		return
	for f in _vd.get("fences", []):
		var fp := PackedVector2Array()
		for q in f:
			fp.append(_vpx(Vector2(q[0], q[1])))
		if fp.size() >= 2:
			v.draw_polyline(fp, Color(0.35, 0.3, 0.26, 0.85), 1.2)


## Toisen kartan suunta kartan reunalla (Kajaanissa Hoikankankaan varuskunta, varuskunnassa Kajaanin keskusta): nuoli
## näkyvän kartan reunalla kohteen suuntaan, nimi ja linnuntie-etäisyys reunan kohdalta. Kohde on kartan ulkopuolella
## (varuskunta 1,3 km Kajaanin ruudukon eteläreunasta), joten merkki on aina reunalla; taksi vie sinne asemalta.
func _draw_link(v: Control) -> void:
	var target := PRIKAATI_GATE if _v_alue == "kajaani" else Vector2.ZERO  # Kajaanin kehyksen origo = rautatieasema
	var text := "Kainuun prikaati (Hoikankangas)" if _v_alue == "kajaani" else "Kajaanin keskusta"
	var vis := Rect2(_vpx(_vrect.position), _vrect.size * _vzoom).intersection(Rect2(Vector2.ZERO, v.size)).grow(-30.0)
	if vis.size.x <= 10.0 or vis.size.y <= 10.0:
		return
	var c := vis.get_center()
	var d := _vpx(target) - c
	if d.length() < 1.0:
		return
	var dir := d.normalized()
	var t := INF
	for ax in 2:
		if absf(d[ax]) > 0.001:
			var edge: float = vis.end[ax] if d[ax] > 0.0 else vis.position[ax]
			t = minf(t, (edge - c[ax]) / d[ax])
	if t >= 1.0:
		return  # kohde näkyy (ei tapahdu: kohde on kartan ulkopuolella)
	var p := c + d * t
	var world_p := (p - v.size / 2.0) / _vzoom + _vcenter
	var km := String.num(world_p.distance_to(target) / 1000.0, 1).replace(".", ",")
	var col := Color(0.6, 0.08, 0.05)
	var side := dir.orthogonal()
	v.draw_line(p - dir * 16.0, p + dir * 6.0, col, 3.0)
	v.draw_colored_polygon(PackedVector2Array([p + dir * 18.0, p + dir * 4.0 + side * 8.0, p + dir * 4.0 - side * 8.0]), col)
	var font := ThemeDB.fallback_font
	var lines := [text, "%s km · taksilla asemalta" % km if _v_alue == "kajaani" else "%s km · taksilla portilta" % km]
	var tw := 0.0
	for ln: String in lines:
		tw = maxf(tw, font.get_string_size(ln, HORIZONTAL_ALIGNMENT_LEFT, -1, 13).x)
	var at := p - dir * 30.0 - Vector2(tw / 2.0, 0.0)
	at.x = clampf(at.x, 4.0, v.size.x - tw - 4.0)
	at.y = clampf(at.y + (-14.0 if dir.y > 0.0 else 8.0), 16.0, v.size.y - 22.0)
	_outlined(v, at, lines[0], 13, col)
	_outlined(v, at + Vector2(0, 15), lines[1], 12, col)
	_nimet.append(_nimen_ala(at, tw, 13).merge(_nimen_ala(at + Vector2(0, 15), tw, 12)))
	_nimet.append(Rect2(p - Vector2(14, 14), Vector2(28, 28)))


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
	# Piha lähempää: mökki, savusauna, palju, kesäkeittiö, tikkataulu, laituri, Santtu ja riistapolku.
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
	var dart_p: Vector2 = at.call(Mokki.DART_TREE)
	v.draw_circle(dart_p, 4.0, Color(0.16, 0.28, 0.14))
	v.draw_circle(dart_p, 1.6, Color(0.85, 0.15, 0.1))
	var dock_a := _pxl(Vector2(Mokki.DOCK_LOCAL.x, Mokki.DOCK_LOCAL.z - 12.0))
	var dock_b: Vector2 = at.call(Mokki.DOCK_LOCAL)
	v.draw_line(dock_a, dock_b, Color(0.5, 0.38, 0.24), 4.0)
	v.draw_circle(at.call(Mokki.SANTTU_LOCAL), 3.5, Color(0.75, 0.55, 0.12))
	var hunt_p: Vector2 = at.call(Mokki.HUNT_LOCAL)
	v.draw_circle(hunt_p, 4.5, Color(0.3, 0.24, 0.15))
	# Santun kertomat marja- ja sienipaikat ja itse löydetyt hillasuot.
	if game != null:
		for f in game._kartan_marjat():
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
		v.draw_string(font, hunt_p + Vector2(8, 4), "Riistapolku", HORIZONTAL_ALIGNMENT_LEFT, -1, 11, INK)


## Santun merkkaama tervahauta: punakynän rasti ja ympyrä käsin vedettynä. Näkyy myös koko Neittävän kartalla (V-624).
func _draw_terva(v: Control) -> void:
	if game == null or not game.terva_merkitty:
		return
	var tp := _pxl(Vector2(Mokki.TERVA_LOCAL.x, Mokki.TERVA_LOCAL.z))
	if not Rect2(Vector2(-20, -20), v.size + Vector2(40, 40)).has_point(tp):
		return
	var pen := Color(0.75, 0.1, 0.06)
	v.draw_line(tp + Vector2(-5, -5.5), tp + Vector2(5.5, 5), pen, 2.2, true)
	v.draw_line(tp + Vector2(5, -5), tp + Vector2(-5.5, 5.5), pen, 2.2, true)
	var rengas := PackedVector2Array()
	for k in 25:
		var a := -0.6 + k * (TAU + 0.5) / 24.0
		rengas.append(tp + Vector2(cos(a) * 11.5, sin(a) * 9.5) * (1.0 + 0.012 * k))
	v.draw_polyline(rengas, pen, 1.8, true)
	_merkit.append(Rect2(tp - Vector2(11, 10), Vector2(22, 20)))
	_nimet.append(_merkit[-1])
	_nimi(v, tp, "Tervahauta", 12, pen)


## Järviseudun kohteet (vaala.gd _build_north, Vaalan kehys) aina näkyviin: Salmisen uimaranta, Ranta-Rosvo, Keskimmäisen
## laavu, tynnyrisauna ja laituri soutuveneineen. Kaukaa laavu ja sauna yhtenä merkkinä. Piirtää merkit ja palauttaa
## [nimi, merkin paikka] nimiä varten.
func _mokki_sites(v: Control) -> Array:
	var out: Array = []
	if mopo_trip == null or not mopo_trip.neittava.built:
		return out
	var vl: Node3D = mopo_trip.neittava
	var apart := _vzoom >= 0.8
	var sites := [["Salmisen uimaranta", vl.beach_pos, "beach"], ["Ranta-Rosvo", vl.rosvo_pos, "statue"],
		["Keskimmäisen laavu" if apart else "Laavu ja tynnyrisauna", vl.laavu_fire, "laavu"]]
	if apart:
		sites.append(["Tynnyrisauna", vl.barrel_door, "barrel"])
		var dk: Array = vl.north_dock_local()
		var dp: Vector3 = vl.north_frame * (dk[0] as Vector3)
		sites.append(["Laituri ja soutuvene", dp, "dock"])
	for st in sites:
		var p3: Vector3 = st[1]
		if p3 == Vector3.ZERO:
			continue
		var sp := _vpx(Vector2(p3.x, p3.z))
		if not Rect2(Vector2(-60, -20), v.size + Vector2(120, 40)).has_point(sp):
			continue
		out.append([st[0], _merkki(v, sp, st[2])])
	return out


## Teksti tien suuntaisesti (luettavaan suuntaan), keskellä pisteiden a ja b välissä, siirrettynä sivulle.
func _road_label(v: CanvasItem, a: Vector2, b: Vector2, text: String, col: Color, fs: int, side: float) -> void:
	if _rajan_vieressa((a + b) / 2.0):
		return  # "Vaalaan (mopolla)" -merkin kohdalla: nimi näkyy tien muilla pätkillä
	var font := ThemeDB.fallback_font
	var ang := (b - a).angle()
	if ang > PI / 2.0 or ang < -PI / 2.0:
		ang += PI
	var tw := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	v.draw_set_transform((a + b) / 2.0 + Vector2(0, side).rotated(ang), ang)
	v.draw_string_outline(font, Vector2(-tw / 2.0, 0), text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, 3, Color(PAPER, 0.8))
	v.draw_string(font, Vector2(-tw / 2.0, 0), text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, col)
	v.draw_set_transform(Vector2.ZERO)


# --- Merkkien ja nimien väistö (V-624) ---

var _nimet: Array[Rect2] = []  # tällä piirrolla varatut alueet: merkit, nimet ja oma paikka (näkymän pikselit)
var _merkit: Array[Rect2] = []  # näistä pelkät merkit
## Siirrot, joita kylän ja veden nimelle kokeillaan, kun oma paikka on varattu.
const NIMEN_SIIRROT := [Vector2.ZERO, Vector2(0, 18), Vector2(0, -18), Vector2(0, 34), Vector2(0, -34), Vector2(40, 0), Vector2(-40, 0),
	Vector2(40, 24), Vector2(-40, 24), Vector2(40, -24), Vector2(-40, -24), Vector2(0, 52), Vector2(0, -52), Vector2(80, 0), Vector2(-80, 0),
	Vector2(-80, 30), Vector2(80, 30)]


func _nimen_ala(at: Vector2, tw: float, fs: int) -> Rect2:
	return Rect2(at - Vector2(0, fs * 0.85), Vector2(tw, fs * 1.1))


## Varattujen alueiden päälle menevä ala (px²).
func _paallekkain(r: Rect2) -> float:
	var ala := 0.0
	for t in _nimet:
		ala += r.intersection(t).get_area()
	return ala


## Nimen paikan hinta: päällekkäisyys, näkymän yli leikkautuva osa ja kartan reunaviivan yli menevä osa.
func _nimen_hinta(r: Rect2, v: Control) -> float:
	var h := _paallekkain(r) * 10.0
	h += (r.get_area() - r.intersection(Rect2(Vector2.ZERO, v.size).grow(-3.0)).get_area()) * 20.0
	if _v_alue != "":
		h += r.get_area() - r.intersection(Rect2(_vpx(_vrect.position), _vrect.size * _vzoom)).get_area()
	return h


## Kohteen merkki. Jos toinen merkki on jo samassa kohdassa (Kajaanin keskusta kaukaa), merkki siirtyy viereen ja ohut
## viiva osoittaa oikean paikan. Palauttaa merkin paikan.
func _merkki(v: Control, p: Vector2, kind: String) -> Vector2:
	var koko := Vector2(18, 17)
	var at := p
	var vapaa := func(q: Vector2) -> bool: return not _merkit.any(func(t: Rect2) -> bool: return t.intersects(Rect2(q - koko / 2.0, koko)))
	if not vapaa.call(at):
		var loytyi := false
		for sade: float in [12.0, 18.0, 24.0, 32.0]:
			for k in 12:
				var q := p + Vector2(sade, 0).rotated(k * TAU / 12.0)
				if not loytyi and vapaa.call(q):
					at = q
					loytyi = true
	if at.distance_to(p) > 1.0:
		v.draw_line(p, at, Color(INK, 0.7), 1.0, true)
		v.draw_circle(p, 1.8, INK)
	_poi_icon_on(v, at, kind)
	_merkit.append(Rect2(at - koko / 2.0, koko))
	_nimet.append(_merkit[-1])
	return at


## Kohteen nimi merkin viereen: oikealle, vasemmalle, ylä- tai alapuolelle sinne, missä se ei mene muiden nimien, merkkien
## tai kartan reunan yli. pakko = false: nimi jää pois, jos vapaata paikkaa ei ole.
func _nimi(v: Control, p: Vector2, text: String, fs: int, col: Color, pakko := true) -> void:
	var tw := ThemeDB.fallback_font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	var paras := Vector2.ZERO
	var hinta := INF
	var k := 0
	for d: Vector2 in [Vector2(12, 5), Vector2(-12 - tw, 5), Vector2(12, 18), Vector2(12, -9), Vector2(-12 - tw, 18), Vector2(-12 - tw, -9),
			Vector2(-tw / 2.0, -13), Vector2(-tw / 2.0, 22), Vector2(12, 31), Vector2(12, -22), Vector2(-12 - tw, 31), Vector2(-12 - tw, -22),
			Vector2(-tw / 2.0, -27), Vector2(-tw / 2.0, 36)]:
		var h := _nimen_hinta(_nimen_ala(p + d, tw, fs), v) + k * 4.0
		k += 1
		if h < hinta:
			hinta = h
			paras = p + d
	var ala := _nimen_ala(paras, tw, fs)
	if not pakko and _paallekkain(ala) > 0.0:
		return
	_nimet.append(ala)
	_outlined(v, paras, text, fs, col)


## Kylän tai veden nimi keskitettynä pisteeseen p, tarvittaessa hieman sivummalle merkkien alta.
func _place(v: Control, text: String, p: Vector2, fs: int, col := INK) -> void:
	var tw := ThemeDB.fallback_font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	if not Rect2(Vector2(-tw, -40), v.size + Vector2(2.0 * tw, 80)).has_point(p):
		return
	var paras := p - Vector2(tw / 2.0, 0)
	var hinta := INF
	for d: Vector2 in NIMEN_SIIRROT:
		var at := p - Vector2(tw / 2.0, 0) + d
		var h := _paallekkain(_nimen_ala(at, tw, fs)) * 10.0 + d.length() * 4.0
		if h < hinta:
			hinta = h
			paras = at
	_nimet.append(_nimen_ala(paras, tw, fs))
	_outlined(v, paras, text, fs, col)


func _outlined(v: CanvasItem, p: Vector2, text: String, fs: int, col: Color) -> void:
	var font := ThemeDB.fallback_font
	v.draw_string_outline(font, p, text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, 4, Color(PAPER, 0.85))
	v.draw_string(font, p, text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, col)


## Tarinan paikat Kajaanin kartalle: paperitehtaan portti (luku 7) ja oma kämppä, kun asunto on löytynyt (luku 8,
## rikos/muutto_kajaani.gd). Haetaan joka piirrolla, koska _vpois lasketaan vain kerran karttaa kohti.
func _tarina_merkit() -> Array:
	if city == null:
		return []
	var o: Array = [["Paperitehdas", Paperitehdas.portti_xz(), "tehdas", true]]
	if city.spots.has("muutto_ovi"):
		var q: Vector3 = city.spots["muutto_ovi"][0]
		o.push_front(["Oma kämppä", Vector2(q.x, q.z), "kamppa", true])
	return o


## Neittävä–Vaala-kartan kohteiden merkit.
func _poi_icon_on(ci: CanvasItem, p: Vector2, kind: String) -> void:
	var font := ThemeDB.fallback_font
	match kind:
		"home", "kamppa":
			_house_icon_on(ci, p, Color(0.8, 0.15, 0.1))
		"farm":
			_house_icon_on(ci, p, Color(0.85, 0.62, 0.15))
		"tehdas":
			# Paperitehdas: sahalaitakatto ja piippu savuineen.
			ci.draw_colored_polygon(PackedVector2Array([p + Vector2(-9, 7), p + Vector2(-9, -2), p + Vector2(-4, -6), p + Vector2(-4, -2),
				p + Vector2(1, -6), p + Vector2(1, -2), p + Vector2(9, -2), p + Vector2(9, 7)]), Color(0.42, 0.24, 0.18))
			ci.draw_line(p + Vector2(6, -2), p + Vector2(6, -10), Color(0.42, 0.24, 0.18), 2.5)
			ci.draw_circle(p + Vector2(9, -11), 2.0, INK.lightened(0.45))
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
			ci.draw_string(font, p + Vector2(-font.get_string_size("mk", HORIZONTAL_ALIGNMENT_LEFT, -1, 9).x / 2.0, 3.5), "mk", HORIZONTAL_ALIGNMENT_LEFT, -1, 9, Color.WHITE)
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
		"bus":
			# Linja-auto sivulta: sininen kori, ikkunat ja renkaat.
			ci.draw_rect(Rect2(p + Vector2(-9, -6), Vector2(18, 10)), Color(0.15, 0.3, 0.6))
			for x in [-7.0, -2.0, 3.0]:
				ci.draw_rect(Rect2(p + Vector2(x, -4), Vector2(4, 4)), Color(0.85, 0.92, 0.98))
			for x in [-5.0, 5.0]:
				ci.draw_circle(p + Vector2(x, 5), 2.2, INK)
		"townhall":
			# Raatihuone: pylväikkö päätykolmion alla.
			ci.draw_colored_polygon(PackedVector2Array([p + Vector2(-9, -3), p + Vector2(0, -9), p + Vector2(9, -3)]), INK)
			for x in [-7.0, -2.5, 2.0, 6.5]:
				ci.draw_rect(Rect2(p + Vector2(x - 0.5, -2), Vector2(2, 7)), INK)
			ci.draw_rect(Rect2(p + Vector2(-9, 5), Vector2(18, 2)), INK)
		"castle":
			# Rauniolinna: muuri ja kaksi hammastettua tornia.
			var stone := Color(0.42, 0.38, 0.34)
			ci.draw_rect(Rect2(p + Vector2(-9, -2), Vector2(18, 9)), stone)
			for x in [-9.0, 4.0]:
				ci.draw_rect(Rect2(p + Vector2(x, -8), Vector2(5, 6)), stone)
				ci.draw_rect(Rect2(p + Vector2(x + 1.5, -10), Vector2(2, 2)), stone)
			ci.draw_rect(Rect2(p + Vector2(-2, 2), Vector2(4, 5)), PAPER)
		"bar":
			# Viinilasi tummanpunaisella pohjalla (Pitkä Taneli, Kympin paikka).
			ci.draw_circle(p, 8.0, Color(0.55, 0.05, 0.06))
			ci.draw_colored_polygon(PackedVector2Array([p + Vector2(-4, -5), p + Vector2(4, -5), p + Vector2(0, 0)]), Color(1.0, 0.92, 0.6))
			ci.draw_line(p + Vector2(0, 0), p + Vector2(0, 4), Color(1.0, 0.92, 0.6), 1.5)
			ci.draw_line(p + Vector2(-3, 4), p + Vector2(3, 4), Color(1.0, 0.92, 0.6), 1.5)
		"club":
			# Peilipallo tummalla pohjalla: ripustus, ruudut ja kiilto (yökerhot).
			ci.draw_circle(p, 9.0, Color(0.2, 0.08, 0.32))
			ci.draw_line(p + Vector2(0, -9), p + Vector2(0, -5), Color(0.9, 0.9, 0.95), 1.5)
			ci.draw_circle(p + Vector2(0, 1), 5.5, Color(0.8, 0.84, 0.92))
			for k in [-2.0, 1.0, 4.0]:
				ci.draw_line(p + Vector2(-5, k), p + Vector2(5, k), Color(0.35, 0.3, 0.5), 1.0)
			for k in [-2.5, 0.0, 2.5]:
				ci.draw_line(p + Vector2(k, -4), p + Vector2(k, 6), Color(0.35, 0.3, 0.5), 1.0)
			ci.draw_circle(p + Vector2(-2, -1), 1.5, Color.WHITE)
		"taxi":
			# Taksikyltti: keltainen laatta, musta reunus ja TAKSI.
			ci.draw_rect(Rect2(p - Vector2(10, 7), Vector2(20, 14)), Color(1.0, 0.82, 0.1))
			ci.draw_rect(Rect2(p - Vector2(10, 7), Vector2(20, 14)), INK, false, 1.0)
			ci.draw_string(font, p + Vector2(-5, 5), "T", HORIZONTAL_ALIGNMENT_LEFT, -1, 13, INK)
		"gate":
			# Portti: kaksi pylvästä ja puna-valkoinen puomi.
			ci.draw_rect(Rect2(p + Vector2(-9, -6), Vector2(3, 12)), INK)
			ci.draw_rect(Rect2(p + Vector2(6, -6), Vector2(3, 12)), INK)
			for k in 3:
				ci.draw_rect(Rect2(p + Vector2(-6 + k * 4, -2), Vector2(4, 3)), Color(0.85, 0.1, 0.1) if k % 2 == 0 else Color.WHITE)
		"cafe":
			# Kahvikuppi ja höyry (Sotilaskoti: munkkikahvit).
			ci.draw_rect(Rect2(p + Vector2(-6, -2), Vector2(10, 8)), Color(0.97, 0.95, 0.9))
			ci.draw_rect(Rect2(p + Vector2(-6, -2), Vector2(10, 8)), INK, false, 1.0)
			ci.draw_arc(p + Vector2(5, 2), 2.5, -PI / 2, PI / 2, 8, INK, 1.5)
			ci.draw_line(p + Vector2(-8, 7), p + Vector2(7, 7), INK, 1.5)
			for x in [-3.0, 1.0]:
				ci.draw_line(p + Vector2(x, -4), p + Vector2(x + 1, -8), Color(0.5, 0.45, 0.4), 1.0)
		"food":
			# Haarukka ja veitsi lautasen vieressä (ruokala).
			ci.draw_circle(p, 6.0, Color(0.97, 0.95, 0.9))
			ci.draw_arc(p, 6.0, 0, TAU, 16, INK, 1.0)
			ci.draw_line(p + Vector2(-9, -6), p + Vector2(-9, 7), INK, 1.5)
			ci.draw_line(p + Vector2(9, -6), p + Vector2(9, 7), INK, 1.5)
			ci.draw_line(p + Vector2(-10.5, -6), p + Vector2(-10.5, -2), INK, 1.0)
			ci.draw_line(p + Vector2(-7.5, -6), p + Vector2(-7.5, -2), INK, 1.0)
		"range":
			# Ampumarata: rengastaulu (musta keskiö, valkoiset renkaat).
			ci.draw_circle(p, 8.0, Color(0.97, 0.96, 0.92))
			ci.draw_arc(p, 8.0, 0, TAU, 20, INK, 1.0)
			ci.draw_arc(p, 5.5, 0, TAU, 18, INK, 1.0)
			ci.draw_circle(p, 3.2, INK)
		"drill":
			# Sulkeiset: kolme pientä hahmoa rivissä.
			var olive := Color(0.3, 0.36, 0.2)
			for x in [-6.0, 0.0, 6.0]:
				ci.draw_circle(p + Vector2(x, -5), 2.0, olive)
				ci.draw_line(p + Vector2(x, -3), p + Vector2(x, 6), olive, 2.5)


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


func _tavoite_icon_on(ci: CanvasItem, p: Vector2, k := 1.0) -> void:
	ci.draw_circle(p, 13.0 * k, INK)
	ci.draw_circle(p, 11.5 * k, Color.WHITE)
	ci.draw_circle(p, 10.0 * k, Color(1.0, 0.55, 0.12))
	ci.draw_rect(Rect2(p + Vector2(-1.5, -6.5) * k, Vector2(3.0, 8.0) * k), Color.BLACK)
	ci.draw_rect(Rect2(p + Vector2(-1.5, 3.5) * k, Vector2(3.0, 3.0) * k), Color.BLACK)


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
## to_view: kartan koordinaatit (Vaalan kehys) näkymän pikseleiksi.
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

## Juopon kertoma rahakätkö: käsin piirretty rasti ympyrässä ja mk.
func _cache_icon_on(ci: CanvasItem, p: Vector2) -> void:
	var col := Color(0.75, 0.5, 0.0)
	ci.draw_arc(p, 10.0, 0, TAU, 20, col, 2.0)
	ci.draw_line(p - Vector2(5, 5), p + Vector2(5, 5), Color(0.6, 0.1, 0.05), 2.2)
	ci.draw_line(p + Vector2(-5, 5), p + Vector2(5, -5), Color(0.6, 0.1, 0.05), 2.2)
	_outlined(ci, p + Vector2(13, 5), "Kätkö 100 mk", 13, col)

