extends CanvasLayer
## ATK-alkeet Kajaanin pääkirjastossa (#50): laite lähikuvassa (pelkkä 2D-piirto, ei hahmoja): luokan pöydällä
## beige PC-näyttö, näppäimistö ja hiiri matolla. Kouluttaja Raijan ohje laatikossa vasemmalla ylhäällä.
## Viisi tehtävää kuin kurssipäivässä: (1) kaksoisklikkaa Kirjoitin, (2) raahaa ikkuna katkoviivan kohdalle,
## (3) kirjoita nimesi ja Enter, (4) Tiedosto -> Tallenna, (5) kaksoisklikkaa DOS-kehote ja kirjoita DIR.
## Osoitin liikkuu hiirellä tai liikenäppäimillä, napsautus hiiren vasemmalla tai toimintonäppäimellä. Näytön
## sisältö piirretään 640 x 480 -virtuaaliruutuun (VGA), joka skaalataan näytön lasin kokoiseksi.
## Humalassa (drunk) osoitin heiluu. Esc / F lopettaa. finished(score 0..1, {"mistakes", "time", "quit"}).

signal finished(score: float, result: Dictionary)

const MG := preload("res://scripts/mg_draw.gd")
const VW := 640.0
const VH := 480.0
const DESK := Color(0.0, 0.5, 0.5)  # työpöydän sinivihreä
const TITLE := Color(0.0, 0.0, 0.55)
const GREY := Color(0.76, 0.76, 0.76)
const BEIGE := Color(0.87, 0.84, 0.75)
const PM := Rect2(24, 24, 440, 150)  # ohjelmanhallinta
const TARGET := Rect2(316, 236, 300, 210)  # raahauksen kohde
const ICONS := [["Kirjoitin", "kirjoitin"], ["Laskin", "laskin"], ["Kello", "kello"], ["Pasianssi", "pasianssi"],
	["DOS-kehote", "dos"]]
const MENU := ["Uusi", "Avaa...", "Tallenna", "Tulosta", "Lopeta"]
const OHJE := [
	"Kaksoisklikkaa Kirjoitin-kuvaketta: kaksi napsautusta nopeasti peräkkäin, hiiri paikallaan.",
	"Tartu ikkunan sinisestä otsikkopalkista, pidä nappi pohjassa ja raahaa ikkuna katkoviivan kohdalle.",
	"Kirjoita nimesi Kirjoittimeen näppäimistöllä ja paina Enter.",
	"Tallennetaan: napsauta ylhäältä valikkoa Tiedosto ja sieltä Tallenna.",
	"Viimeinen: kaksoisklikkaa DOS-kehote. Kirjoita DIR ja paina Enter.",
]
const DOS_DIR := [" Asema C nimiö KURSSI", " Hakemisto C:\\KURSSI", "", ".            <DIR>", "..           <DIR>",
	"KIRJOITA EXE     12 288", "NIMI     TXT         %d", "PASIANSS EXE     45 056", "OHJEET   TXT      1 024",
	"        4 tiedostoa", ""]

var drunk := 0.0
var score := 0.0

var _task := 0
var _cursor := Vector2(330, 330)
var _hud: Control
var _keys: Control
var _say := ""
var _note := ""
var _note_t := 0.0
var _sel := -1
var _last_click_t := -10.0
var _last_click_i := -1
var _t := 0.0
var _mistakes := 0
var _writer := Rect2(40, 196, 300, 210)
var _writer_open := false
var _busy_t := 0.0  # tiimalasi ennen ikkunan aukeamista
var _drag := false
var _drag_off := Vector2.ZERO
var _text := ""
var _menu_open := false
var _saved := false
var _dos := false
var _dos_input := ""
var _dos_lines: Array = []
var _phase := "intro"
var _intro_t := 3.0
var _end_t := 0.0
var _done := false
var _btn := false
var _gag := false
var _esc_up := false  # Esc nostettu pelin alettua (pohjassa oleva Esc ei lopeta heti)
var _prev_mouse := Input.MOUSE_MODE_VISIBLE
var _sparks: Array = []
var _shake := 0.0
var _scr := Rect2()
var _click: AudioStreamPlayer
var _clack: AudioStreamPlayer
var _mono: SystemFont


func _ready() -> void:
	add_to_group("esc_lopettaa")
	layer = 6
	_prev_mouse = Input.mouse_mode
	CamCtl.own_cursor = true  # muuten kameraohjain näyttää tai lukitsee hiiren eikä piirretty osoitin seuraa sitä
	Input.mouse_mode = Input.MOUSE_MODE_HIDDEN
	_hud = Control.new()
	_hud.anchor_right = 1.0
	_hud.anchor_bottom = 1.0
	_hud.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hud.draw.connect(_draw_hud)
	add_child(_hud)
	_keys = preload("res://scripts/hint_bar.gd").new()
	_keys.compact = true
	_keys.centered = true
	add_child(_keys)
	_mono = SystemFont.new()
	_mono.font_names = PackedStringArray(["Courier New", "Menlo", "DejaVu Sans Mono", "monospace"])
	_click = AudioStreamPlayer.new()
	_click.stream = _synth_click(0.012, 2600.0)
	_click.volume_db = -8.0
	add_child(_click)
	_clack = AudioStreamPlayer.new()
	_clack.stream = _synth_click(0.03, 900.0)
	_clack.volume_db = -10.0
	add_child(_clack)
	_say = "Tämä on hiiri. Se ei pure. Kämmen päälle ja liu'uta pöytää pitkin, niin nuoli liikkuu ruudulla."
	_update_keys()


func _update_keys() -> void:
	if _phase == "loppu":
		_keys.set_text("%s jatka" % Settings.cap("mount", "Esc"))
		return
	var typing := _typing()
	if typing:
		_keys.set_text("Näppäimistö kirjoittaa   Enter valmis   [Esc] lopeta")
	else:
		_keys.set_text("Hiiri tai %s liikuta   Hiiren nappi tai %s napsauta   %s lopeta" % [Settings.pair("left", "right"),
			Settings.cap("interact"), Settings.cap("mount")])


## Ruudun piste -> virtuaaliruutu (640 x 480).
func _to_v(p: Vector2) -> Vector2:
	if _scr.size.x <= 0.0:
		return _cursor
	return (p - _scr.position) / _scr.size * Vector2(VW, VH)


func _to_s(v: Vector2) -> Vector2:
	return _scr.position + v / Vector2(VW, VH) * _scr.size


## Kirjoitustehtävä käynnissä: kirjaimet ovat tekstiä, eivät pelin pikanäppäimiä (CamCtl.typing).
func _typing() -> bool:
	return _phase == "peli" and (_task == 2 or (_task == 4 and _dos))


func _exit_tree() -> void:
	CamCtl.typing = false
	CamCtl.own_cursor = false


func _input(event: InputEvent) -> void:
	if _done or _phase == "loppu":
		return
	if event is InputEventMouseMotion:
		_cursor = _to_v((event as InputEventMouseMotion).position).clamp(Vector2.ZERO, Vector2(VW - 1, VH - 1))
	elif event is InputEventMouseButton and (event as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			press()
		else:
			release()
	elif event is InputEventKey and event.pressed and not event.echo:
		var ke := event as InputEventKey
		if not _typing():
			return
		if ke.keycode == KEY_ENTER or ke.keycode == KEY_KP_ENTER:
			enter()
		elif ke.keycode == KEY_BACKSPACE:
			if _dos:
				_dos_input = _dos_input.left(-1)
			else:
				_text = _text.left(-1)
			_clack.play()
		elif ke.unicode >= 32:
			type_text(char(ke.unicode))
		get_viewport().set_input_as_handled()


func _process(delta: float) -> void:
	_hud.queue_redraw()
	MG.sparks_step(_sparks, delta)
	_shake = maxf(0.0, _shake - delta * 3.0)
	_note_t -= delta
	if _done:
		return
	var typing := _typing()
	CamCtl.typing = typing
	# Kirjoittaessa F on kirjain: vain Esc lopettaa. Tulosruudussa lopetus ohittaa odotuksen, ei hylkää suoritusta.
	var esc := Input.is_key_pressed(KEY_ESCAPE)
	if not esc:
		_esc_up = true
	if (Input.is_action_just_pressed("mount") and not typing) or (esc and _esc_up):
		_finish(_phase != "loppu")
		return
	if _phase == "intro":
		_intro_t -= delta
		if _intro_t <= 0.0:
			_phase = "peli"
			_say = OHJE[0]
		return
	if _phase == "loppu":
		_end_t -= delta
		if _end_t <= 0.0:
			_finish(false)
		return
	_t += delta
	var mv := Input.get_vector("left", "right", "forward", "back")
	if not typing:
		_cursor += mv * 300.0 * delta
		if Input.is_action_just_pressed("interact"):
			press()
		elif Input.is_action_just_released("interact"):
			release()
	if drunk > 0.0:
		_cursor += Vector2(sin(_t * 2.3) + randf_range(-0.6, 0.6), cos(_t * 1.7) + randf_range(-0.6, 0.6)) * drunk * 90.0 * delta
	_cursor = _cursor.clamp(Vector2.ZERO, Vector2(VW - 1, VH - 1))
	if _drag:
		_writer.position = (_cursor - _drag_off).clamp(Vector2(0, 0), Vector2(VW - _writer.size.x, VH - _writer.size.y))
	if _busy_t > 0.0:
		_busy_t -= delta
		if _busy_t <= 0.0:
			_writer_open = true
			_next()
	if not _gag and _t > 9.0:
		_gag = true
		_comment("Eino viereisellä koneella nostaa hiiren ilmaan ja osoittaa sillä näyttöä kuin kaukosäätimellä. " +
			"Raija laskee sen hellästi takaisin matolle.", 5.0)


func _comment(t: String, dur := 3.2) -> void:
	_note = t
	_note_t = dur


func _miss(t: String) -> void:
	_mistakes += 1
	_shake = 0.6
	_comment(t)


func _next() -> void:
	_task += 1
	Sfx.palaute("onnistuminen", -7.0)
	MG.sparks_burst(_sparks, _to_s(_cursor), Color(0.95, 0.85, 0.3), 16)
	if _task >= OHJE.size():
		_phase = "loppu"
		_end_t = 4.0
		score = clampf(1.0 - _mistakes * 0.06 - maxf(0.0, _t - 120.0) / 300.0, 0.2, 1.0)
		_say = "Hienoa! Te olette nyt atk-ihminen. Todistus tulee postissa... ei kun tässä, minä kirjoitin sen jo valmiiksi."
		Sfx.palaute("voitto", -4.0)
	else:
		_say = OHJE[_task]
	_update_keys()


func _icon_rect(i: int) -> Rect2:
	return Rect2(PM.position + Vector2(18 + i * 84, 44), Vector2(72, 78))


func _title_rect() -> Rect2:
	return Rect2(_writer.position, Vector2(_writer.size.x, 18))


func _menu_rect() -> Rect2:
	return Rect2(_writer.position + Vector2(4, 20), Vector2(62, 16))


func _item_rect(i: int) -> Rect2:
	return Rect2(_writer.position + Vector2(4, 37 + i * 18), Vector2(110, 18))


## Napsautus (hiiri tai toimintonäppäin) osoittimen kohdalle.
func press() -> void:
	if _phase != "peli" or _dos:
		return
	_btn = true
	_click.play()
	if _busy_t > 0.0:
		return
	if _writer_open:
		if _menu_open:
			for i in MENU.size():
				if _item_rect(i).has_point(_cursor):
					_menu_pick(i)
					return
			_menu_open = false
		if _menu_rect().has_point(_cursor):
			if _task == 3:
				_menu_open = true
			else:
				_comment("Raija: \"Valikot ovat vasta myöhemmin. Mennään järjestyksessä.\"")
			return
		if _title_rect().has_point(_cursor):
			_drag = true
			_drag_off = _cursor - _writer.position
			return
		if _writer.has_point(_cursor):
			return
	for i in ICONS.size():
		if not _icon_rect(i).has_point(_cursor):
			continue
		if _last_click_i == i and _t - _last_click_t < 0.5:
			_last_click_i = -1
			_open(i)
		else:
			if _last_click_i == i and _task == 0 and ICONS[i][1] == "kirjoitin":
				_miss("Raija: \"Kaksi kertaa, nopeasti. Kuin koputtaisit naapurin oveen.\"")
			_sel = i
			_last_click_i = i
			_last_click_t = _t
		return
	_sel = -1


func release() -> void:
	_btn = false
	if not _drag:
		return
	_drag = false
	if _task == 1:
		if _writer.position.distance_to(TARGET.position) < 22.0:
			_writer.position = TARGET.position
			_comment("Raija: \"Ikkuna tuli perässä kuin koira. Hyvä!\"")
			_next()
		else:
			_comment("Raija: \"Melkein. Katkoviivan kohdalle, niin että kulmat osuvat.\"", 2.4)


func _open(i: int) -> void:
	match ICONS[i][1]:
		"kirjoitin":
			if _task == 0:
				_busy_t = 0.9  # tiimalasi: kone miettii
				_comment("Tiimalasi. Kone miettii. Raija: \"Odotetaan, se on vasta 386.\"", 2.0)
			else:
				_comment("Kirjoitin on jo auki.", 1.6)
		"pasianssi":
			_comment("Raija: \"Pasianssi on vasta ensi viikolla, edistyneille.\" Joku takarivissä huokaa.")
		"laskin":
			_comment("Raija: \"Laskin on hyvä kaveri, mutta nyt Kirjoitin.\"")
		"kello":
			_comment("Kello näyttää, että kahvitaukoon on vielä tovi.")
		"dos":
			if _task == 4:
				_dos = true
				_dos_lines = ["", "C:\\KURSSI>"]
				_comment("Raija: \"C-kehote odottaa. Se ei sano mitään, jos te ette sano ensin.\"")
				_update_keys()
			else:
				_comment("Raija: \"DOS on vasta lopuksi. Mennään järjestyksessä.\"")


func _menu_pick(i: int) -> void:
	_menu_open = false
	match MENU[i]:
		"Tallenna":
			_saved = true
			_comment("NIMI.TXT tallennettu. Raija: \"Nyt se on tallessa, vaikka sähköt menisi.\"")
			_next()
		"Lopeta":
			_miss("Ei vielä lopeta! Raija nappaa hiiren ja sulkee valikon. \"Tallenna, ei Lopeta.\"")
		"Tulosta":
			_comment("Kirjoitin luokan nurkassa rouskuttaa hetken ja sylkee tyhjän paperin. Raija: \"Se on vähän oikukas.\"")
		_:
			_comment("Raija: \"Tallenna, kolmas kohta.\"", 2.0)


func type_text(s: String) -> void:
	if _phase != "peli":
		return
	_clack.pitch_scale = randf_range(0.9, 1.15)
	_clack.play()
	if _dos:
		if _dos_input.length() < 30:
			_dos_input += s.to_upper()
	elif _task == 2 and _text.length() < 24:
		_text += s


func enter() -> void:
	if _phase != "peli":
		return
	_clack.play()
	if _task == 2 and not _dos:
		if _text.strip_edges().length() < 3:
			_comment("Raija: \"Ainakin etunimi. Kirjain kerrallaan, ei tarvitse painaa kovaa.\"", 2.6)
			return
		_comment("Raija: \"Kaunis nimi. Ja ilman kirjoituskonetta!\"")
		_next()
		return
	if _dos:
		var cmd := _dos_input.strip_edges()
		_dos_lines[_dos_lines.size() - 1] = "C:\\KURSSI>" + _dos_input
		_dos_input = ""
		if cmd == "DIR":
			for l: String in DOS_DIR:
				_dos_lines.append(l % _text.length() if l.contains("%d") else l)
			_dos_lines.append("C:\\KURSSI>")
			_comment("Raija: \"Siinä on teidän koneen koko sisältö. Ja se teidän nimi on nyt tiedosto.\"")
			_next()
		elif cmd == "":
			_dos_lines.append("C:\\KURSSI>")
		else:
			_dos_lines.append("Virheellinen komento tai tiedostonimi")
			_dos_lines.append("C:\\KURSSI>")
			_miss("Raija: \"D, I, R. Kone on tarkka kuin verottaja.\"")
		while _dos_lines.size() > 22:
			_dos_lines.pop_front()


func _finish(quit: bool) -> void:
	if _done:
		return
	_done = true
	CamCtl.typing = false
	CamCtl.own_cursor = false
	Input.mouse_mode = _prev_mouse
	finished.emit(0.0 if quit else score, {"mistakes": _mistakes, "time": _t, "quit": quit})
	queue_free()


# --- Ääni ----------------------------------------------------------------------------------------------------------

func _synth_click(dur: float, freq: float) -> AudioStreamWAV:
	var rate := 22050
	var n := int(dur * rate)
	var data := PackedByteArray()
	data.resize(n * 2)
	for i in n:
		var t := float(i) / rate
		var env := exp(-t / dur * 5.0)
		var v := (sin(TAU * freq * t) * 0.5 + randf_range(-0.5, 0.5)) * env * 0.7
		data.encode_s16(i * 2, int(clampf(v, -1.0, 1.0) * 32000.0))
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = rate
	w.data = data
	return w


# --- Piirto --------------------------------------------------------------------------------------------------------

func _draw_hud() -> void:
	var c := _hud
	var vp := c.size
	var f := ThemeDB.fallback_font
	var sh := Vector2(randf_range(-1, 1), randf_range(-1, 1)) * _shake * 6.0
	# Luokan seinä (vaalea maali, ikkunan valo vasemmalta) ja koivupöytä.
	MG.grad_rect(c, Rect2(0, 0, vp.x, vp.y * 0.74), Color(0.9, 0.88, 0.8), Color(0.74, 0.71, 0.62))
	c.draw_rect(Rect2(0, 0, vp.x * 0.12, vp.y * 0.74), Color(1.0, 0.98, 0.9, 0.18))
	MG.wood(c, Rect2(0, vp.y * 0.74, vp.x, vp.y * 0.26), Color(0.8, 0.66, 0.46), 90.0, 7, true)
	c.draw_rect(Rect2(0, vp.y * 0.74, vp.x, 6), Color(0.55, 0.42, 0.28))
	# Näyttö: beige kuori, tumma lasi, jalka ja merkkivalo.
	var sh_h := vp.y * 0.62
	var sw := sh_h * 4.0 / 3.0
	_scr = Rect2(Vector2(vp.x * 0.555 - sw / 2.0, vp.y * 0.07) + sh, Vector2(sw, sh_h))
	var shell := Rect2(_scr.position - Vector2(38, 32), _scr.size + Vector2(76, 96))
	var stand := PackedVector2Array([Vector2(shell.get_center().x - 90, shell.end.y), Vector2(shell.get_center().x + 90, shell.end.y),
		Vector2(shell.get_center().x + 140, vp.y * 0.79), Vector2(shell.get_center().x - 140, vp.y * 0.79)])
	c.draw_colored_polygon(stand, BEIGE.darkened(0.12))
	MG.box(c, shell, BEIGE, 22, 14, BEIGE.darkened(0.25), 2)
	c.draw_rect(Rect2(shell.position + Vector2(6, 4), Vector2(shell.size.x - 12, 8)), BEIGE.lightened(0.25))
	MG.box(c, _scr.grow(10), Color(0.2, 0.2, 0.2), 16)
	c.draw_string(f, Vector2(shell.position.x + 40, shell.end.y - 22), "PC-386  VGA", HORIZONTAL_ALIGNMENT_LEFT, -1, 16,
		BEIGE.darkened(0.45))
	for k in 3:
		c.draw_rect(Rect2(shell.end.x - 150 + k * 30, shell.end.y - 30, 20, 10), BEIGE.darkened(0.2))
	MG.glow(c, Vector2(shell.end.x - 40, shell.end.y - 25), 7.0, Color(0.3, 1.0, 0.3))
	# Ruudun sisältö virtuaalikoordinaateissa.
	var sc := _scr.size / Vector2(VW, VH)
	c.draw_set_transform(_scr.position, 0.0, sc)
	_draw_screen(c, f)
	c.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	# Kuvaputken juovat ja kaarevan lasin varjo reunoilla.
	var y := 0.0
	while y < _scr.size.y:
		c.draw_line(Vector2(_scr.position.x, _scr.position.y + y), Vector2(_scr.end.x, _scr.position.y + y), Color(0, 0, 0, 0.07), 1.0)
		y += 3.0
	var gloss := StyleBoxFlat.new()
	gloss.bg_color = Color(0, 0, 0, 0)
	gloss.set_corner_radius_all(18)
	gloss.border_color = Color(0, 0, 0, 0.35)
	gloss.set_border_width_all(10)
	c.draw_style_box(gloss, _scr.grow(2))
	c.draw_colored_polygon(PackedVector2Array([_scr.position + Vector2(20, 14), _scr.position + Vector2(_scr.size.x * 0.4, 14),
		_scr.position + Vector2(_scr.size.x * 0.28, _scr.size.y * 0.22), _scr.position + Vector2(14, _scr.size.y * 0.3)]), Color(1, 1, 1, 0.05))
	# Näppäimistö edessä (alareuna rajautuu) ja hiiri matolla oikealla.
	var kb := Rect2(vp.x * 0.5 - 330, vp.y * 0.84, 560, 160)
	MG.box(c, kb, BEIGE, 10, 8, BEIGE.darkened(0.3), 2)
	for row in 4:
		for k in 15:
			var kr := Rect2(kb.position + Vector2(16 + k * 35 + row * 8, 14 + row * 34), Vector2(30, 28))
			if kr.end.x > kb.end.x - 12:
				continue
			MG.box(c, kr, BEIGE.lightened(0.1), 4, 0, BEIGE.darkened(0.3), 1)
	var pad := Rect2(vp.x * 0.5 + 270, vp.y * 0.8, 230, 170)
	MG.box(c, pad, Color(0.15, 0.2, 0.42), 12, 6)
	var mp := pad.get_center() + (_cursor - Vector2(VW, VH) / 2.0) * Vector2(0.12, 0.1)
	c.draw_polyline(PackedVector2Array([mp + Vector2(0, -44), mp + Vector2(10, -90), pad.position + Vector2(20, -40)]),
		Color(0.55, 0.53, 0.48), 4.0)
	var mouse := Rect2(mp - Vector2(30, 44), Vector2(60, 92))
	MG.box(c, mouse, BEIGE, 26, 6, BEIGE.darkened(0.35), 2)
	MG.box(c, Rect2(mouse.position + Vector2(5, 5), Vector2(24, 34)), BEIGE.darkened(0.18) if _btn else BEIGE.lightened(0.12), 12)
	MG.box(c, Rect2(mouse.position + Vector2(31, 5), Vector2(24, 34)), BEIGE.lightened(0.12), 12)
	# Kouluttajan ohje ja kerronta.
	var box := Rect2(16, 16, minf(380.0, vp.x * 0.27), 0)
	var lines := _wrap(f, _say, box.size.x - 28, 17)
	box.size.y = 46 + lines.size() * 22
	MG.box(c, box, Color(0.98, 0.96, 0.88, 0.96), 10, 8, Color(0.35, 0.3, 0.22), 2)
	c.draw_string(f, box.position + Vector2(14, 28), "Kouluttaja Raija", HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color(0.55, 0.12, 0.1))
	for i in lines.size():
		c.draw_string(f, box.position + Vector2(14, 54 + i * 22), lines[i], HORIZONTAL_ALIGNMENT_LEFT, -1, 17, Color(0.15, 0.12, 0.1))
	if _note_t > 0.0 and _note != "":
		var nl := _wrap(f, _note, box.size.x - 28, 16)
		var nb := Rect2(16, box.end.y + 12, box.size.x, 20 + nl.size() * 21)
		MG.box(c, nb, Color(0.1, 0.1, 0.12, 0.85), 10, 6)
		for i in nl.size():
			c.draw_string(f, nb.position + Vector2(14, 26 + i * 21), nl[i], HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color(0.98, 0.94, 0.82))
	var st := Rect2(vp.x - 212, 16, 200, 96)
	MG.box(c, st, Color(0.1, 0.1, 0.12, 0.85), 10, 6)
	c.draw_string(f, st.position + Vector2(16, 30), "ATK-alkeet  %d / %d" % [mini(_task + 1, OHJE.size()), OHJE.size()],
		HORIZONTAL_ALIGNMENT_LEFT, -1, 19, Color(0.98, 0.94, 0.82))
	c.draw_string(f, st.position + Vector2(16, 58), "Virheet  %d" % _mistakes, HORIZONTAL_ALIGNMENT_LEFT, -1, 17, Color(0.9, 0.7, 0.6))
	c.draw_string(f, st.position + Vector2(16, 82), "Aika  %d:%02d" % [int(_t) / 60, int(_t) % 60], HORIZONTAL_ALIGNMENT_LEFT, -1, 17,
		Color(0.8, 0.85, 0.9))
	for k in OHJE.size():
		var dot := st.position + Vector2(124 + k * 14, 54)
		c.draw_circle(dot, 5.0, Color(0.95, 0.8, 0.3) if k < _task else Color(0.4, 0.4, 0.42))
	MG.sparks_draw(c, _sparks)
	if _phase == "loppu":
		_draw_todistus(c, f, vp)


func _wrap(f: Font, t: String, w: float, size: int) -> Array:
	var out: Array = []
	var line := ""
	for word in t.split(" "):
		var tryl := word if line == "" else line + " " + word
		if f.get_string_size(tryl, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x > w and line != "":
			out.append(line)
			line = word
		else:
			line = tryl
	if line != "":
		out.append(line)
	return out


func _win_frame(c: CanvasItem, f: Font, r: Rect2, title: String, active: bool) -> void:
	c.draw_rect(r.grow(2), Color(0.1, 0.1, 0.1))
	c.draw_rect(r, GREY)
	c.draw_rect(Rect2(r.position + Vector2(2, 2), Vector2(r.size.x - 4, 18)), TITLE if active else Color(0.5, 0.5, 0.5))
	c.draw_string(f, r.position + Vector2(r.size.x / 2.0 - f.get_string_size(title, HORIZONTAL_ALIGNMENT_LEFT, -1, 14).x / 2.0, 15), title,
		HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color.WHITE)
	c.draw_rect(Rect2(r.position + Vector2(3, 3), Vector2(14, 14)), GREY)  # ohjausvalikko
	c.draw_rect(Rect2(r.position + Vector2(6, 9), Vector2(8, 2)), Color(0.1, 0.1, 0.1))
	for k in 2:
		var b := Rect2(r.end - Vector2(18 + k * 16, r.size.y - 3), Vector2(14, 14))
		c.draw_rect(b, GREY)
		var tri := PackedVector2Array([b.get_center() + Vector2(-4, 2 if k == 1 else -2), b.get_center() + Vector2(4, 2 if k == 1 else -2),
			b.get_center() + Vector2(0, -3 if k == 1 else 3)])
		c.draw_colored_polygon(tri, Color(0.1, 0.1, 0.1))


func _draw_screen(c: CanvasItem, f: Font) -> void:
	if _dos:
		c.draw_rect(Rect2(0, 0, VW, VH), Color(0, 0, 0))
		for i in _dos_lines.size():
			var l: String = _dos_lines[i]
			if i == _dos_lines.size() - 1:
				l += _dos_input + ("_" if int(_t * 2.5) % 2 == 0 else " ")
			c.draw_string(_mono, Vector2(10, 22 + i * 20), l, HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color(0.78, 0.78, 0.78))
		return
	c.draw_rect(Rect2(0, 0, VW, VH), DESK)
	# Ohjelmanhallinta ja kuvakkeet.
	_win_frame(c, f, PM, "Ohjelmanhallinta", not _writer_open)
	c.draw_rect(Rect2(PM.position + Vector2(3, 20), Vector2(PM.size.x - 6, 14)), GREY)
	c.draw_string(f, PM.position + Vector2(8, 32), "Tiedosto  Asetukset  Ikkuna  Ohje", HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color(0.1, 0.1, 0.1))
	c.draw_rect(Rect2(PM.position + Vector2(3, 36), PM.size - Vector2(6, 39)), Color.WHITE)
	for i in ICONS.size():
		var r := _icon_rect(i)
		var ic := r.position + Vector2(r.size.x / 2.0, 22)
		_icon(c, ICONS[i][1], ic)
		var lbl: String = ICONS[i][0]
		var lw := f.get_string_size(lbl, HORIZONTAL_ALIGNMENT_LEFT, -1, 13).x
		var lr := Rect2(ic + Vector2(-lw / 2.0 - 2, 22), Vector2(lw + 4, 17))
		if i == _sel:
			c.draw_rect(lr, TITLE)
		c.draw_string(f, lr.position + Vector2(2, 14), lbl, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color.WHITE if i == _sel else Color(0.05, 0.05, 0.05))
	# Raahauksen kohde katkoviivana.
	if _task == 1:
		var pts := [TARGET.position, Vector2(TARGET.end.x, TARGET.position.y), TARGET.end, Vector2(TARGET.position.x, TARGET.end.y)]
		for k in 4:
			c.draw_dashed_line(pts[k], pts[(k + 1) % 4], Color(1, 1, 0.6), 2.0, 8.0)
		c.draw_string(f, TARGET.position + Vector2(8, -6), "Tähän", HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color(1, 1, 0.6))
	# Kirjoitin.
	if _writer_open:
		_win_frame(c, f, _writer, "Kirjoitin - " + ("NIMI.TXT" if _saved else "(Nimetön)"), true)
		c.draw_rect(Rect2(_writer.position + Vector2(3, 20), Vector2(_writer.size.x - 6, 16)), GREY)
		if _menu_open:
			c.draw_rect(_menu_rect(), TITLE)
		c.draw_string(f, _writer.position + Vector2(8, 33), "Tiedosto", HORIZONTAL_ALIGNMENT_LEFT, -1, 13,
			Color.WHITE if _menu_open else Color(0.1, 0.1, 0.1))
		c.draw_string(f, _writer.position + Vector2(72, 33), "Muokkaa  Ohje", HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color(0.1, 0.1, 0.1))
		var cl := Rect2(_writer.position + Vector2(3, 37), _writer.size - Vector2(6, 40))
		c.draw_rect(cl, Color.WHITE)
		var caret := "|" if _task == 2 and int(_t * 2.5) % 2 == 0 else ""
		c.draw_string(f, cl.position + Vector2(6, 18), _text + caret, HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color(0.05, 0.05, 0.05))
		if _menu_open:
			var mr := Rect2(_item_rect(0).position - Vector2(1, 1), Vector2(112, MENU.size() * 18 + 2))
			c.draw_rect(mr.grow(1), Color(0.1, 0.1, 0.1))
			c.draw_rect(mr, Color.WHITE)
			for i in MENU.size():
				var ir := _item_rect(i)
				var hot := ir.has_point(_cursor)
				if hot:
					c.draw_rect(ir, TITLE)
				c.draw_string(f, ir.position + Vector2(8, 13), MENU[i], HORIZONTAL_ALIGNMENT_LEFT, -1, 13,
					Color.WHITE if hot else Color(0.05, 0.05, 0.05))
	# Osoitin: nuoli tai tiimalasi.
	var p := _cursor
	if _busy_t > 0.0:
		var hg := PackedVector2Array([p + Vector2(-7, -10), p + Vector2(7, -10), p + Vector2(0, 0), p + Vector2(7, 10), p + Vector2(-7, 10), p])
		c.draw_colored_polygon(PackedVector2Array([p + Vector2(-7, -10), p + Vector2(7, -10), p]), Color.WHITE)
		c.draw_colored_polygon(PackedVector2Array([p, p + Vector2(7, 10), p + Vector2(-7, 10)]), Color.WHITE)
		c.draw_polyline(hg + PackedVector2Array([p + Vector2(-7, -10)]), Color.BLACK, 1.5)
		return
	var arrow := PackedVector2Array([p, p + Vector2(0, 17), p + Vector2(4, 13), p + Vector2(7, 20), p + Vector2(10, 19),
		p + Vector2(7, 12), p + Vector2(12, 12)])
	c.draw_colored_polygon(arrow, Color.WHITE)
	arrow.append(p)
	c.draw_polyline(arrow, Color.BLACK, 1.2)


func _icon(c: CanvasItem, kind: String, ic: Vector2) -> void:
	var ink := Color(0.05, 0.05, 0.05)
	match kind:
		"kirjoitin":
			c.draw_rect(Rect2(ic + Vector2(-12, -16), Vector2(24, 30)), Color.WHITE)
			c.draw_rect(Rect2(ic + Vector2(-12, -16), Vector2(24, 30)), ink, false, 1.0)
			for k in 4:
				c.draw_line(ic + Vector2(-8, -10 + k * 6), ic + Vector2(8 - (k % 2) * 4, -10 + k * 6), Color(0.3, 0.3, 0.6), 1.0)
			c.draw_line(ic + Vector2(6, 12), ic + Vector2(16, -8), Color(0.8, 0.6, 0.1), 3.0)
			c.draw_line(ic + Vector2(6, 12), ic + Vector2(16, -8), ink, 0.8)
		"laskin":
			c.draw_rect(Rect2(ic + Vector2(-12, -16), Vector2(24, 32)), Color(0.6, 0.6, 0.62))
			c.draw_rect(Rect2(ic + Vector2(-9, -13), Vector2(18, 7)), Color(0.75, 0.85, 0.7))
			for r in 3:
				for k in 3:
					c.draw_rect(Rect2(ic + Vector2(-9 + k * 6.5, -3 + r * 6), Vector2(5, 4)), ink)
		"kello":
			c.draw_circle(ic, 15.0, Color.WHITE)
			c.draw_arc(ic, 15.0, 0.0, TAU, 24, ink, 1.5)
			c.draw_line(ic, ic + Vector2(0, -11), ink, 1.5)
			c.draw_line(ic, ic + Vector2(7, 3), ink, 2.0)
		"pasianssi":
			for k in 2:
				var cr := Rect2(ic + Vector2(-14 + k * 9, -15 + k * 4), Vector2(18, 25))
				c.draw_rect(cr, Color.WHITE)
				c.draw_rect(cr, ink, false, 1.0)
			c.draw_circle(ic + Vector2(4, 2), 4.0, Color(0.8, 0.1, 0.1))
		"dos":
			c.draw_rect(Rect2(ic + Vector2(-16, -14), Vector2(32, 26)), ink)
			c.draw_rect(Rect2(ic + Vector2(-16, -14), Vector2(32, 26)), GREY, false, 1.0)
			c.draw_string(_mono, ic + Vector2(-13, 3), "C:\\>", HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color(0.8, 0.8, 0.8))


func _draw_todistus(c: CanvasItem, f: Font, vp: Vector2) -> void:
	c.draw_rect(Rect2(Vector2.ZERO, vp), Color(0, 0, 0, 0.45))
	var r := Rect2(vp.x / 2.0 - 280, vp.y / 2.0 - 220, 560, 440)
	MG.box(c, r, Color(0.98, 0.97, 0.92), 6, 16, Color(0.6, 0.5, 0.3), 3)
	c.draw_rect(r.grow(-12), Color(0.6, 0.5, 0.3), false, 1.5)
	var nimi := _text.strip_edges() if _text.strip_edges() != "" else "Kurssilainen"
	var lines := ["TODISTUS", nimi, "on osallistunut kurssille", "ATK-ALKEET", "hiiren käyttö · ikkunat · tekstinkäsittely · DOS", "",
		"Kajaanin pääkirjasto, kurssiluokka", "Virheitä %d · aika %d:%02d" % [_mistakes, int(_t) / 60, int(_t) % 60]]
	var sizes := [34, 26, 18, 28, 15, 6, 15, 15]
	var y := r.position.y + 62
	for i in lines.size():
		var w := f.get_string_size(lines[i], HORIZONTAL_ALIGNMENT_LEFT, -1, sizes[i]).x
		c.draw_string(f, Vector2(r.get_center().x - w / 2.0, y), lines[i], HORIZONTAL_ALIGNMENT_LEFT, -1, sizes[i],
			Color(0.45, 0.1, 0.08) if i in [0, 3] else Color(0.1, 0.15, 0.5) if i == 1 else Color(0.2, 0.17, 0.12))
		if i == 1:  # nimi viivan päällä kuten täytetyssä lomakkeessa
			c.draw_line(Vector2(r.get_center().x - 170, y + 7), Vector2(r.get_center().x + 170, y + 7), Color(0.6, 0.5, 0.3), 1.0)
		y += sizes[i] + 16
	c.draw_line(Vector2(r.end.x - 200, r.end.y - 50), Vector2(r.end.x - 40, r.end.y - 50), Color(0.2, 0.17, 0.12), 1.0)
	c.draw_string(f, Vector2(r.end.x - 196, r.end.y - 56), "Raija K.", HORIZONTAL_ALIGNMENT_LEFT, -1, 22, Color(0.1, 0.15, 0.5))
	c.draw_string(f, Vector2(r.end.x - 170, r.end.y - 30), "kouluttaja", HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color(0.35, 0.3, 0.22))
	MG.glow(c, Vector2(r.position.x + 80, r.end.y - 70), 30.0, Color(0.8, 0.15, 0.1, 0.6))
	c.draw_circle(Vector2(r.position.x + 80, r.end.y - 70), 26.0, Color(0.75, 0.12, 0.1))
	c.draw_string(f, Vector2(r.position.x + 62, r.end.y - 64), "ATK", HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color(1, 0.9, 0.85))


# --- Testi ---------------------------------------------------------------------------------------------------------

func click_at(v: Vector2) -> void:
	_cursor = v
	press()
	release()


func double_at(v: Vector2) -> void:
	_cursor = v
	press()
	release()
	_t += 0.1
	press()
	release()


func drag(from: Vector2, to: Vector2) -> void:
	_cursor = from
	press()
	_cursor = to
	_writer.position = (_cursor - _drag_off)
	release()


func skip_intro() -> void:
	_intro_t = 0.0
	_phase = "peli"
	_say = OHJE[0]


func icon_center(kind: String) -> Vector2:
	for i in ICONS.size():
		if ICONS[i][1] == kind:
			return _icon_rect(i).get_center()
	return Vector2.ZERO


func writer_title() -> Vector2:
	return _title_rect().get_center()


func task() -> int:
	return _task


func finish_busy() -> void:
	if _busy_t > 0.0:
		_busy_t = 0.0
		_writer_open = true
		_next()


func menu_pos() -> Vector2:
	return _menu_rect().get_center()


func item_pos(i: int) -> Vector2:
	return _item_rect(i).get_center()


func target_pos() -> Vector2:
	return TARGET.position
