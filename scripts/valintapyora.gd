extends CanvasLayer
## Valintapyörä (esikuvina GTA V ja Red Dead Redemption 2): kun näppäintä "wheel" (Tab) pitää pohjassa, puukiekko aukeaa ja
## peli hidastuu. Hiiren liike osoittaa kohdan (muikku kääntyy sitä kohti), ja näppäimen päästäminen tai vasen nappi valitsee
## sen; takaisin keskelle tai Esc peruu. Rulla vaihtaa Walkmanin kasetin ja säätää puhelimen voimakkuutta pyörää sulkematta (GTA VI).
## Lyhyt napautus avaa ja sulkee repun. Valinta painaa kohdan omaa toimintoa (KOHDAT) yhden ruudun ajan, joten ehdot, viestit ja
## äänet ovat samat kuin suorassa näppäimessä, ja suorat näppäimet toimivat edelleen. Missä pyörän saa auki: main.gd pyora_ok().

const B := preload("res://scripts/build.gd")
const Tyyli := preload("res://scripts/valinta_tyyli.gd")
const Piirto := preload("res://scripts/valinta_piirto.gd")
const Phone := preload("res://scripts/phone.gd")

## [toiminto, nimi, kuvake (inventory.gd _paint)], myötäpäivään ylhäältä.
const KOHDAT := [["map", "Kartta", "kartta"], ["inventory", "Reppu", "reppu"], ["journal", "Päiväkirja", "paivakirja"],
	["advice", "Vinkki", "vinkki"], ["guide", "Matkaopas", "matkaopas"], ["phone", "Puhelin", "puhelin"],
	["headphones", "Walkman", "walkman"], ["eat", "Syö", "pulla"]]
const PITO_MS := 180  # tätä lyhyempi painallus on napautus (reppu)
const HIDASTUS := 0.15  # pelin nopeus pyörän ollessa auki
const KYNNYS := 45.0  # hiiren liike keskeltä (näytön px), josta alkaen kohta on valittu
const RULLA_MS := 220  # kasetti vaihtuu, kun rulla on ollut näin kauan paikallaan
const LIIKE_MAX := 120.0  # pidempi liike ei kerry: suunnan vaihto ja paluu keskelle ovat aina lyhyt liike
const LIIKAVARA := 0.07  # rad: valinta ei väpätä kahden kohdan rajalla
const R_ULKO := 238.0
const R_SISA := 106.0
const R_PAPERI := 97.0
const KAARNA := Color(0.24, 0.16, 0.1)
const PUU := Color(0.8, 0.62, 0.41)
const MAALI := Color(0.96, 0.76, 0.2)  # valittu, sama kuin päävalikon lankku (valinta_tyyli.gd Lankku)

var game: Node
var auki := false
var valittu := -1  # KOHDAT-indeksi, -1 = ei mitään (keskellä)
var _alku := -1  # painalluksen alku (ms), -1 = ei seurata
var _liike := Vector2.ZERO
var _saadetty := ""  # rullalla säädetty toiminto: päästäminen ei enää sammuta samaa laitetta
var _askeleet := 0  # rullatut kasetit, joita ei ole vielä vaihdettu
var _rulla_ms := 0
var _nopeus_ennen := 1.0
var _kursori := Vector2(-1, -1)  # vapaan kursorin paikka ennen avausta (sisätilat)
var _koko := 0.0  # avautumisen animaatio 0–1
var _nosto: Array[float] = [0, 0, 0, 0, 0, 0, 0, 0]  # valittu lohko työntyy ulos
var _taulu: Control
var _keys: Control


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS  # napautus sulkee repun myös tauolla
	layer = 9  # HUDin ja puhelimen päällä, kartan ja vihkon alla
	visible = false
	_taulu = Control.new()
	_taulu.set_anchors_preset(Control.PRESET_FULL_RECT)
	_taulu.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_taulu.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST  # pikselikuvakkeet teräviksi
	_taulu.draw.connect(_piirra)
	add_child(_taulu)
	_keys = preload("res://scripts/hint_bar.gd").new()
	_keys.compact = true
	_keys.centered = true
	add_child(_keys)


## Ikkuna menetti fokuksen (Alt+Tab): Godot vapauttaa näppäimet, mutta se ei ole valinta.
func _notification(what: int) -> void:
	if what in [NOTIFICATION_APPLICATION_FOCUS_OUT, NOTIFICATION_WM_WINDOW_FOCUS_OUT]:
		_alku = -1
		sulje()


func _exit_tree() -> void:
	sulje()  # nopeus ja hiiri eivät jää päälle, kun peli ladataan uudelleen


func _process(delta: float) -> void:
	if auki:
		if not game.pyora_ok():
			sulje()  # keskustelu, välikuva tai valikko alkoi
		elif not Input.is_action_pressed("wheel"):
			_valitse()
		else:
			if Time.get_ticks_msec() - _rulla_ms >= RULLA_MS:
				_vaihda_kasetti()
			_animoi(delta / maxf(Engine.time_scale, 0.001))
		return
	if Input.is_action_just_pressed("wheel"):
		if Input.is_key_pressed(KEY_ALT) or Input.is_key_pressed(KEY_META):
			return  # ikkunan vaihto
		if game.pyora_ok():
			_alku = Time.get_ticks_msec()
		else:
			_laukaise("inventory")  # vihko auki tai pyörä ei käytössä: heti kuten repun oma näppäin
	elif _alku >= 0:
		if not game.pyora_ok():
			_alku = -1
		elif not Input.is_action_pressed("wheel"):
			_alku = -1
			_laukaise("inventory")
		elif Time.get_ticks_msec() - _alku >= PITO_MS:
			_alku = -1
			avaa()


func avaa() -> void:
	auki = true
	visible = true
	valittu = -1
	_liike = Vector2.ZERO
	_saadetty = ""
	_askeleet = 0
	_koko = 0.0
	_nosto.fill(0.0)
	_nopeus_ennen = Engine.time_scale
	Engine.time_scale = _nopeus_ennen * HIDASTUS
	_kursori = get_viewport().get_mouse_position() if Input.mouse_mode == Input.MOUSE_MODE_VISIBLE else Vector2(-1, -1)
	CamCtl.pyora = true  # hiiri lukitaan myös sisätiloissa, jotta liike ei lopu ruudun reunaan
	Sfx.nappi("liike", -4.0)
	_ohje()
	_taulu.queue_redraw()


func sulje() -> void:
	if not auki:
		return
	_vaihda_kasetti()
	auki = false
	visible = false
	_keys.set_text("")
	if is_equal_approx(Engine.time_scale, _nopeus_ennen * HIDASTUS):  # välikuva on voinut jo asettaa oman nopeutensa
		Engine.time_scale = _nopeus_ennen
	CamCtl.pyora = false
	if _kursori.x >= 0.0 and not CamCtl.need_mouse and is_inside_tree():
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		Input.warp_mouse(_kursori)


func _valitse() -> void:
	var i := valittu
	var saadetty := _saadetty
	sulje()
	if i < 0 or not saatavilla(i):
		return
	var t: String = KOHDAT[i][0]
	if saadetty == t and _laite(t).on:
		return  # kasetti tai voimakkuus vaihdettiin rullalla: jätetään soimaan
	Sfx.nappi("valinta", -4.0)
	_laukaise(t)


## Painaa toimintoa yhden ruudun ajan. Painallus vasta seuraavan ruudun alussa: main.gd on jo käsitellyt tämän ruudun.
func _laukaise(toiminto: String) -> void:
	await get_tree().process_frame
	Input.action_press(toiminto)
	await get_tree().process_frame
	Input.action_release(toiminto)


func _laite(toiminto: String) -> Node:
	return game.phone if toiminto == "phone" else (game.headphones if toiminto == "headphones" else null)


## Puuttuva tavara näkyy himmeänä eikä sitä voi valita. Syöminen ilman evästä antaa vihjeen, mistä ruokaa saa (main.gd).
func saatavilla(i: int) -> bool:
	match KOHDAT[i][0]:
		"guide":
			return game._matkaopas.owned()
		"phone", "headphones":
			return _laite(KOHDAT[i][0]).found
	return true


## main.gd käsittelee syötteen ensin (_input kulkee puun lopusta alkuun), joten hiiri ei käännä kameraa (cam_ctl.gd) eivätkä
## hiiren napit laukaise toimintoja (settings.gd). Vapautukset päästetään läpi: ennen avausta painettu nappi ei jää pohjaan.
func _input(event: InputEvent) -> void:
	if not auki:
		return
	if event is InputEventMouseMotion:
		_osoita(event.screen_relative)
	elif event is InputEventMouseButton and event.pressed:
		match event.button_index:
			MOUSE_BUTTON_LEFT:
				if valittu >= 0 and saatavilla(valittu):
					_valitse()  # myös klikkaus valitsee, näppäintä päästämättä (GTA VI)
			MOUSE_BUTTON_WHEEL_UP:
				_rulla(1)
			MOUSE_BUTTON_WHEEL_DOWN:
				_rulla(-1)
	elif event.is_action_pressed("pause"):
		sulje()
	else:
		return
	get_viewport().set_input_as_handled()


## Ohjaimen tatti (syote.gd): suunta suoraan tatin asennosta. Kun tatin päästää, valinta jää.
func osoita_suoraan(v: Vector2) -> void:
	if auki:
		_liike = Vector2.ZERO
		_osoita(v.normalized() * LIIKE_MAX)


func _osoita(d: Vector2) -> void:
	_liike = (_liike + d).limit_length(LIIKE_MAX)
	var uusi := -1
	if _liike.length() >= KYNNYS:
		var lohko := TAU / KOHDAT.size()
		var a := _liike.angle() + PI / 2.0  # 0 = ylös
		if valittu >= 0 and absf(angle_difference(valittu * lohko, a)) < lohko / 2.0 + LIIKAVARA:
			uusi = valittu
		else:
			uusi = posmod(roundi(a / lohko), KOHDAT.size())
	if uusi == valittu:
		return
	valittu = uusi
	if valittu >= 0:
		Sfx.nappi("liike", -8.0)
	_ohje()
	_taulu.queue_redraw()


func _rulla(suunta: int) -> void:
	if valittu < 0 or not saatavilla(valittu):
		return
	match KOHDAT[valittu][0]:
		"headphones":
			_askeleet -= suunta  # alas = seuraava, kuten listoissa
			_rulla_ms = Time.get_ticks_msec()
		"phone":
			game.phone.saada(suunta)  # ylös = kovemmalle
		_:
			return
	_saadetty = KOHDAT[valittu][0]
	_ohje()
	_taulu.queue_redraw()


func _vaihda_kasetti() -> void:
	if _askeleet == 0:
		return
	game.headphones.askel(_askeleet)
	_askeleet = 0
	_ohje()
	_taulu.queue_redraw()


func _animoi(d: float) -> void:
	_koko = move_toward(_koko, 1.0, d * 9.0)
	for i in _nosto.size():
		_nosto[i] = move_toward(_nosto[i], 1.0 if i == valittu else 0.0, d * 10.0)
	_taulu.queue_redraw()


## Näppäinohje alareunassa: mitä päästäminen tekee ja mitä rulla säätää.
func _ohje() -> void:
	var peru := "   [%s] peru" % Settings.action_key("pause")
	if valittu < 0 or not saatavilla(valittu):
		_keys.set_text("[Hiiri] osoita" + peru)
		return
	var t: String = KOHDAT[valittu][0]
	var laite := _laite(t)
	var teko: String = {"advice": "näytä vinkki", "eat": "valitse eväs"}.get(t, "avaa")
	if laite != null:
		teko = ("jätä soimaan" if _saadetty == t else "sammuta") if laite.on or _askeleet != 0 else "soita"
	_keys.set_text("%s päästä: %s%s%s" % [Settings.cap("wheel"), teko,
		{"headphones": "   [Rulla] vaihda kasetti", "phone": "   [Rulla] voimakkuus"}.get(t, ""), peru])


## Paperin teksti valitusta kohdasta.
func _tieto(i: int) -> String:
	if not saatavilla(i):
		return "Ei ole vielä"
	match KOHDAT[i][0]:
		"map":
			return "Missä olet ja minne mennä"
		"inventory":
			return "Tavarat ja eväät"
		"journal":
			return "Tarina, tehtävät ja korkit"
		"advice":
			return "Mitä tehdä seuraavaksi"
		"guide":
			return "Retkikohteet ja hinnat"
		"phone":
			return "Ääni: %s\n%s" % [Phone.VOL_NAMES[game.phone.volume], "♫ " + game.phone.title if game.phone.on else "Taskussa"]
		"headphones":
			if _askeleet != 0:
				return "♫ " + game.headphones.askel_nimi(_askeleet)
			return "♫ " + game.headphones.title if game.headphones.on else "Seis"
		"eat":
			var n: int = game._eat_items().size()
			return "Ei evästä mukana" if n == 0 else ("Yhtä lajia mukana" if n == 1 else "%d lajia mukana" % n)
	return ""


# --- Piirto -------------------------------------------------------------------

func _piirra() -> void:
	var ci := _taulu.get_canvas_item()
	var s := _taulu.size
	_taulu.draw_rect(Rect2(Vector2.ZERO, s), Color(0.03, 0.03, 0.05, 0.42 * _koko))
	var e := 1.0 - pow(1.0 - _koko, 3.0)
	var c := s / 2.0 - Vector2(0, 6)
	var k := Transform2D(0.0, Vector2.ONE * lerpf(0.86, 1.0, e), 0.0, c)
	_taulu.draw_set_transform_matrix(k)
	for i in 5:
		_taulu.draw_circle(Vector2(5, 8), R_ULKO + 20.0 - i * 3.0, Color(0, 0, 0, 0.09), true, -1.0, true)
	_rengas(R_ULKO + 10.0, KAARNA, 3.0, 21)  # kaarna
	_rengas(R_ULKO + 2.0, PUU.darkened(0.35), 1.2, 8)
	var lohko := TAU / KOHDAT.size()
	for i in KOHDAT.size():
		_lohko(i, lohko)
	_taulu.draw_circle(Vector2(1, 2), R_PAPERI + 3.0, Color(0, 0, 0, 0.35), true, -1.0, true)
	_paperi(ci)
	if valittu >= 0:
		_taulu.draw_set_transform_matrix(k * Transform2D(valittu * lohko - PI / 2.0, Vector2.ZERO))
		Piirto.muikku(ci, Vector2(R_PAPERI + 15.0, 0), 42.0)
		_taulu.draw_set_transform_matrix(k)
	_teksti()
	_taulu.draw_set_transform_matrix(Transform2D.IDENTITY)


## Täysi ympyrä, jonka reuna elää hieman.
func _rengas(r: float, vari: Color, heitto: float, siemen: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = siemen
	var p := PackedVector2Array()
	for i in 72:
		p.append(Vector2.from_angle(TAU * i / 72.0) * (r + rng.randf_range(-heitto, heitto)))
	_taulu.draw_colored_polygon(p, vari)
	p.append(p[0])
	_taulu.draw_polyline(p, vari.darkened(0.3), 1.5, true)


static func _kaari(a0: float, a1: float, r: float, n := 14) -> PackedVector2Array:
	var p := PackedVector2Array()
	for i in n + 1:
		p.append(Vector2.from_angle(lerpf(a0, a1, float(i) / n)) * r)
	return p


## Yksi lohko: puu vuosirenkaineen, valittuna keltaiseksi maalattu ja hieman ulompana, puuttuva tavara himmeänä.
func _lohko(i: int, lohko: float) -> void:
	var on := saatavilla(i)
	var nosto: float = _nosto[i] * (9.0 if on else 3.0)
	var keski := i * lohko - PI / 2.0
	var suunta := Vector2.from_angle(keski)
	var a0 := keski - lohko / 2.0 + 0.012
	var a1 := keski + lohko / 2.0 - 0.012
	var puu := PUU.darkened(0.05 * (i % 3))
	var vari := puu.lerp(MAALI, _nosto[i]) if on else Color(0.5, 0.43, 0.35).lightened(0.08 * _nosto[i])
	var p := _kaari(a0, a1, R_ULKO + nosto)
	var sisa := _kaari(a0, a1, R_SISA)
	sisa.reverse()
	p.append_array(sisa)
	_taulu.draw_colored_polygon(p, vari)
	var rng := RandomNumberGenerator.new()
	rng.seed = 40  # samat vuosirenkaat joka lohkossa: kiekko on yhtä puuta
	var r := R_SISA + 8.0
	while r < R_ULKO + nosto - 4.0:
		_taulu.draw_polyline(_kaari(a0, a1, r), Color(vari.darkened(0.3), 0.34), rng.randf_range(0.8, 2.0), true)
		r += rng.randf_range(7.0, 16.0)
	p.append(p[0])
	_taulu.draw_polyline(p, Color(Tyyli.POLTETTU, 0.9), 2.0, true)  # polttamalla vedetty raja
	var kohta := suunta * ((R_ULKO + R_SISA) / 2.0 + 3.0 + nosto)
	var koko := 56.0 + 8.0 * _nosto[i]
	var kuva: Texture2D = game._inventory._icon(KOHDAT[i][2], Color.WHITE)
	_taulu.draw_texture_rect(kuva, Rect2(kohta - Vector2(koko / 2.0, koko / 2.0 + 11.0), Vector2(koko, koko)), false,
		Color.WHITE if on else Color(0.55, 0.52, 0.5, 0.55))
	var f := Tyyli.kasiala()
	var fk := 18
	var w := f.get_string_size(KOHDAT[i][1], HORIZONTAL_ALIGNMENT_LEFT, -1, fk).x
	_taulu.draw_string(f, kohta + Vector2(-w / 2.0, 38.0), KOHDAT[i][1], HORIZONTAL_ALIGNMENT_LEFT, -1, fk,
		Tyyli.POLTETTU if on else Color(Tyyli.POLTETTU, 0.55))


func _paperi(ci: RID) -> void:
	_taulu.draw_circle(Vector2.ZERO, R_PAPERI, Tyyli.PAPERI, true, -1.0, true)
	var v := -R_PAPERI + 7.0
	while v < R_PAPERI:
		var h := sqrt(R_PAPERI * R_PAPERI - v * v) - 2.0
		RenderingServer.canvas_item_add_rect(ci, Rect2(v, -h, 1, h * 2.0), Tyyli.RUUTU)
		RenderingServer.canvas_item_add_rect(ci, Rect2(-h, v, h * 2.0, 1), Tyyli.RUUTU)
		v += 18.0
	_taulu.draw_arc(Vector2.ZERO, R_PAPERI, 0.0, TAU, 72, Color(0.55, 0.45, 0.33), 1.5, true)


func _teksti() -> void:
	var f := Tyyli.kasiala()
	if valittu < 0:
		_keskita(f, "Valitse\nhiirellä", -42.0, 22, Tyyli.HIMMEA, 100.0)
		return
	var y := _keskita(f, KOHDAT[valittu][1], -60.0, 25, Tyyli.MUSTE, 48.0)
	_keskita(f, _tieto(valittu), y, 16, Tyyli.TEKSTI if saatavilla(valittu) else Tyyli.PUNAKYNA, 58.0 - y)
	var nappi := Settings.action_key(KOHDAT[valittu][0])
	if nappi != "—" and not Syote.ohjain:  # ohjaimella useimmilla kohdilla ei ole omaa nappia
		var w := maxf(f.get_string_size(nappi, HORIZONTAL_ALIGNMENT_LEFT, -1, 15).x + 14.0, 24.0)
		var r := Rect2(-w / 2.0, 62.0, w, 22.0)
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color(0.99, 0.98, 0.94)
		sb.set_corner_radius_all(5)
		sb.border_color = Color(0.62, 0.6, 0.55)
		sb.set_border_width_all(1)
		sb.border_width_bottom = 3
		_taulu.draw_style_box(sb, r)
		_taulu.draw_string(f, Vector2(-w / 2.0, 77.0), nappi, HORIZONTAL_ALIGNMENT_CENTER, w, 15, Color(0.12, 0.12, 0.14))


## Rivittää tekstin paperin leveyteen ja piirtää sen y:stä alaspäin; palauttaa tekstin alareunan. Käsialafontti vaihtuu
## koneen mukaan (Windowsin Segoe Print on leveä ja korkea), joten rivimäärä lasketaan: yli menevä loppu on kolme pistettä.
func _keskita(f: Font, t: String, y: float, koko: int, vari: Color, tila: float) -> float:
	var p := TextParagraph.new()
	p.width = (R_PAPERI - 13.0) * 2.0
	p.alignment = HORIZONTAL_ALIGNMENT_CENTER
	p.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	p.max_lines_visible = maxi(1, int(tila / f.get_height(koko)))
	p.add_string(t, f, koko)
	p.draw(_taulu.get_canvas_item(), Vector2(-p.width / 2.0, y), vari)
	return y + p.get_size().y
