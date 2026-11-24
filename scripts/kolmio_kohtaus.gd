extends CanvasLayer
## Kolmiomittauksen (#255) kohtaukset 3D:nä (kolmiomittaus.gd): oma pieni lavastus omassa 3D-maailmassaan
## (SubViewport, own_world_3d, kuten minipelien lavat), hahmot Looks.make-hahmoja, repliikit tekstilaatikossa.
## E jatkaa, Esc ohittaa loppuun. finished(r) kertoo tuloksen main.gd:lle.
##   "ovi"    naisen ovi illalla: nainen ovella, kolmiomittaajat portaiden juurella lahjat molemmissa käsissä rinnan
##            edessä. Lahjat ojennetaan vuorotellen kuin itämaan tietäjät ja ne päätyvät kuistin pöydälle; jos pelaajan
##            lahja puuttuu, ovi paukahtaa kiinni (r.ok = false).
##   "vaara"  väärä ovi: joku muu avaa (mummo kepin kanssa, Pannu-Sulo kanisterin kanssa, ...) ja pelaaja perääntyy.
##   "aamu"   onnellinen loppu: aamukahvit naisen keittiössä, nainen kaataa kahvia, kaveri paistaa lettuja, mansikat,
##            kermavaahto ja ruusut maljakossa pöydällä.
## Luvun 6 kohde "koti" (#326, Kesäheila -96): ovi on pelaajan oma tiilitalo, ja ovella seisoo Santtu kerma- ja
## mansikkalaatikko käsissään (_box: mansikkarasia, kermavaahtopurkki pystyssä marjojen päällä). Sinikka nauraa
## eteisessä Santun takana, Joni ja Esa portaiden juurella. Ei lahjojen ojentamista; valinta tulee main.gd:ltä
## kohtauksen jälkeen. Aamu on Santun keittiössä (kerma ja mansikat syödään).
## Lavastuksen koordinaatit: talon julkisivu z = 0 (+Z ulos pihalle), kynnys y = 0,5; keittiössä pöytä z = 0,75 ja
## hahmot sen takana kasvot +Z:aan (kamera edessä). Hahmo katsoo oletuksena -Z:aan, joten rotation.y = PI = kasvot ulos.

signal finished(r: Dictionary)

const MG := preload("res://scripts/mg_draw.gd")
const B := preload("res://scripts/build.gd")
const Pose := preload("res://scripts/pose.gd")
const Looks := preload("res://scripts/looks.gd")
const Gifts := preload("res://scripts/kolmio_lahjat_mallit.gd")

var mode := "ovi"
var site := "vaala"
var woman := "Minttu"
var friends: Array = ["Joni", "Esa"]
var gifts: Array = []  # [[antaja, lahja], ...]
var missing := ""  # pelaajan puuttuva lahja ("" = kaikki mukana)
var resident := {}  # väärä ovi: kolmiomittaus.gd WRONG_DOORS
var stats := ""  # aamun tilastorivi
var kiva := "rasvanappi"  # illan iltakiva (aamun repliikit): rasvanappi, tuppi, lettu, loyly, disko, karaoke
var lines: Array = []  # [puhuja, teksti]; rakennetaan _ready:ssä
var auto := true  # rivit etenevät itsestään 6,5 s välein (testi pysäyttää)

var _view: Control
var _vp: SubViewport
var _stage: Node3D
var _cam: Camera3D
var _cam_base: Transform3D
var _t := 0.0
var _line := 0
var _line_t := 0.0
var _given := 0  # ojennettuja lahjoja
var _door := 1.0  # oven aukeama (0 kiinni, 1 auki)
var _door_to := 1.0
var _shake := 0.0
var _sparks: Array = []
var _done := false
var _ok := true
var _leaf: Node3D  # ovilehti saranasta (x = -0,5)
var _people := {}  # nimi -> hahmo
var _holding := {}  # nimi -> lahjan kappale (pidellään rinnan edessä)
var _props := {}  # nimi -> lahjan kappale
var _table_top := Vector3.ZERO  # kuistin pöytä, jolle ojennetut lahjat lasketaan
var _cane: Node3D
const PALM := 0.071  # rannekeskeltä nyrkin sormien pintaan (Idle-käsi on nyrkissä) + 3 mm rako, kun käsi on lahjan kyljellä (kolmio_kuvat _rako)
const PALM_FWD := 0.07  # kämmenen keskikohta ranteen edessä
const GIFT_FIST := 0.07  # nyrkin yläreuna otteen (ranteen) yläpuolella (mitattu): kaltevan lahjan levein kohta nyrkin kohdalla
var _pancake: Node3D
## 3D-hahmojen ulkonäöt (looks.gd). Väärien ovien asukkaat tässä.
const RESIDENTS := {
	"Mummo kepin kanssa": {"model": "female", "shirt": Color(0.56, 0.36, 0.55), "pants": Color(0.32, 0.24, 0.2),
		"shoes": Color(0.22, 0.14, 0.1), "shoe": "kavelykenka", "hair": "", "perm_col": Color(0.93, 0.92, 0.9), "round_glasses": true,
		"hair_color": Color(0.85, 0.85, 0.83), "height": 1.56,
		"skin": Color(1.0, 0.9, 0.86), "bulk": 0.35, "belly": 0.3, "shoulders": -0.4, "muscle": -1.0},
	"Pieni poika": {"shirt": Color(0.15, 0.35, 0.85), "pants": Color(0.2, 0.2, 0.25), "shoes": Color(0.2, 0.2, 0.2), "shoe": "lenkkari",
		"hair": "Hair_SimpleParted", "hair_color": Color(0.85, 0.72, 0.42), "height": 1.3, "bulk": -0.85, "shoulders": -0.8},
	"Verotoimiston Raimo": {"shirt": Color(0.85, 0.86, 0.9), "pants": Color(0.25, 0.27, 0.32), "shoes": Color(0.08, 0.08, 0.08), "shoe": "nauhakenka",
		"hair": "Hair_SimpleParted", "hair_color": Color(0.6, 0.58, 0.55), "height": 1.74, "belly": 0.55},
	"Unenpöpperöinen yövuorolainen": {"shirt": Color(0.6, 0.62, 0.66), "pants": Color(0.35, 0.36, 0.5),
		"shoes": Color(0.9, 0.9, 0.9), "shoe": "lenkkari", "hair": "Hair_Buzzed", "hair_color": Color(0.3, 0.22, 0.15), "height": 1.8, "belly": 0.4},
}


func _look(nimi: String) -> Dictionary:
	match nimi:
		"Sinä":
			return Looks.player()
		"Minttu":
			return Looks.MINTTU
		"Katja":
			return Looks.KATJA
		"Joni":
			return Looks.JONI
		"Esa":
			return Looks.ESA
		"Hevari-Tero":
			return Looks.HEVARI_TERO
		"Sivikki-Timo":
			return Looks.SIVIKKI_TIMO
		"Pannu-Sulo":
			return Looks.SULO
		"Sinikka":
			return Looks.sinikka_seura()  # sisällä eteisessä ilman olkihattua
	return RESIDENTS.get(nimi, Looks.SULO)


func _ready() -> void:
	add_to_group("esc_lopettaa")
	layer = 7
	var svc := SubViewportContainer.new()
	svc.set_anchors_preset(Control.PRESET_FULL_RECT)
	svc.stretch = true
	svc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(svc)
	_vp = SubViewport.new()
	_vp.own_world_3d = true  # oma maailma: pelin aurinko, sumu ja maasto eivät näy lavastuksessa
	_vp.msaa_3d = Viewport.MSAA_2X
	svc.add_child(_vp)
	_stage = Node3D.new()
	_vp.add_child(_stage)
	_view = Control.new()
	_view.set_anchors_preset(Control.PRESET_FULL_RECT)
	_view.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_view.draw.connect(_draw_all)
	add_child(_view)
	_line_t = 0.0
	_apply(0.0)


## Aamun kaverirepliikit iltakivan mukaan (Rasvanapin rivit ovat _morning_lines-perusrivit): [kohde][kiva] = kaksi riviä.
const KIVA_AAMU := {
	"vaala": {
		"tuppi": [["Hevari-Tero", "Valtio ei saa tietää, kuka meni tuppeen. Kalsarit on yksityisasia."],
			["Sivikki-Timo", "Mun kalsarit on vieläki Katjan sohvalla. Sivikissä on lämmitys, ei haittaa."]],
		"lettu": [["Hevari-Tero", "Kilpaa syödyt letut on verottomia. Se lukee laissa, jos lukee tarpeeks tarkkaan."],
			["Sivikki-Timo", "Mää yrjösin vaan kerran, ja se oli Sivikin ulkopuolella. Ammattilainen."]],
		"loyly": [["Hevari-Tero", "Saunassa kaikki on samanarvoisia. Paitsi Timo, sillä oli sukat jalassa."],
			["Sivikki-Timo", "VTEC kesti sata kakskymmentä astetta. Mun munat ei."]],
		"disko": [["Hevari-Tero", "Pihadisko ilman lupaa. Valtio kuuli bassot Muhokselle asti."],
			["Sivikki-Timo", "Akku loppu kolmelta, mutta pyllistys jatku aamuun. Katja sano, että mää liikun ku hirvi."]],
		"karaoke": [["Hevari-Tero", "Mun laulun sanoissa oli viesti verottajalle. Se meni perille."],
			["Sivikki-Timo", "Katja lauloi mun kanssa duetton. Mää luulen, että se rakastaa mua."]]}}


func _morning_lines() -> Array:
	var base := _morning_base()
	var extra: Array = KIVA_AAMU.get(site, {}).get(kiva, [])
	if extra.size() == 2 and base.size() >= 3:
		base[1] = extra[0]
		base[2] = extra[1]
	return base


func _morning_base() -> Array:
	return [["", "Aamulla Katja keittää kahvit. Ruusut on maitopurkissa, koska maljakkoa ei löytynyt."],
		["Hevari-Tero", "Valtio ei saa näistä letuista senttiäkään. Ei senttiäkään."],
		["Sivikki-Timo", "Sivikki lämpiää pihassa. Kuka tarvii kyydin? VTEC on jo hereillä."],
		["Katja", "Tulkaa uudestaan. Mutta ens kerralla Timo parkkeeraa kauemmas."],]


func _process(delta: float) -> void:
	_t += delta
	_line_t += delta
	_shake = maxf(0.0, _shake - delta * 2.5)
	_door = move_toward(_door, _door_to, delta * (5.0 if _door_to == 0.0 else 1.8))
	MG.sparks_step(_sparks, delta)
	_apply(delta)
	_view.queue_redraw()
	if _done:
		return
	if Input.is_key_pressed(KEY_ESCAPE):
		_finish()
		return
	var adv := Input.is_action_just_pressed("interact") or Input.is_action_just_pressed("jump")
	if (adv and _line_t > 0.4) or (auto and _line_t > 6.5):
		_next()


func _next() -> void:
	_line += 1
	_line_t = 0.0
	if _line >= lines.size():
		_finish()
		return
	var l: Array = lines[_line]
	if mode in ["ovi", "vaara"] and _line == 1:
		_door_to = 1.0
		Sfx.play("door", -4.0, 1.0)
	if l[0] == "lahja":
		_given += 1
		var giver: String = gifts[_given - 1][0]
		var ch: Node3D = _people.get(_full(giver))
		if ch != null:
			ch.play("Interact", 0.2)
		Sfx.play("pickup", -4.0, 1.0 + _given * 0.15)
		MG.sparks_burst(_sparks, _cam.unproject_position(_table_top) if _cam != null else Vector2(640, 360), Color(1.0, 0.85, 0.4), 14)
	if mode == "ovi" and not _ok and _line == lines.size() - 1:
		_door_to = 0.0
		_shake = 0.8
		Sfx.play("punch_heavy", -4.0, 0.8)
	if mode == "vaara" and _line == lines.size() - 1:
		_door_to = 0.0
		_shake = 0.6
		Sfx.play("door_close", -2.0, 1.1)


func _finish() -> void:
	if _done:
		return
	_done = true
	finished.emit({"ok": _ok, "mode": mode})
	queue_free()


func _size() -> Vector2:
	return _view.size if _view.size.x > 10.0 else Vector2(1280, 720)


func _draw_all() -> void:
	var s := _size()
	var k := s.y / 720.0
	MG.sparks_draw(_view, _sparks)
	_draw_text(s, k)


## Lahjan antajan koko nimi hahmolistassa ("Tero" -> "Hevari-Tero").
func _full(short: String) -> String:
	if short == "Sinä":
		return short
	for f: String in friends:
		if f == short or f.get_slice("-", 1) == short:
			return f
	return short


# --- Tila joka ruutu -------------------------------------------------------------------------------------------

## Lavastus nykyisen rivin mukaan (testi voi asettaa _line, _given ja _door suoraan): ovilehti, puhujan animaatio,
## lahjat käsissä tai kuistin pöydällä, mummon keppi ja kameran tärähdys.
func _apply(delta: float) -> void:
	if _cam == null:
		return
	var o := _door * _door * (3.0 - 2.0 * _door)
	if _leaf != null:
		_leaf.rotation.y = o * 1.55
	var speaker: String = lines[_line][0] if _line < lines.size() else ""
	for nimi: String in _people:
		var ch: Node3D = _people[nimi]
		var talking := nimi == speaker
		if ch.get_meta("busy_until", 0.0) > _t:
			continue
		ch.play("Idle_Talking" if talking else "Idle", 0.3)
	# Lahjat: annetut pöydälle riviin, antamattomat antajan käsiin.
	for i in gifts.size():
		var g: Array = gifts[i]
		var nimi := _full(g[0])
		if not _props.has(nimi):
			continue
		var prop: Node3D = _props[nimi]
		var ch: Node3D = _people.get(nimi)
		if i < _given:
			var want: Vector3 = _table_top + Vector3(-0.22 + i * 0.22, 0, 0) + prop.get_meta("table_at", Vector3.ZERO)
			if prop.has_meta("table_rot"):
				prop.global_rotation = prop.get_meta("table_rot")
			prop.global_position = prop.global_position.lerp(want, 1.0 - exp(-8.0 * delta)) if delta > 0.0 else want
			if _holding.has(nimi):
				_holding.erase(nimi)
				ch.clear_ik()
				ch.set_meta("busy_until", _t + 1.2)
		elif ch != null:
			_hold(ch, prop)
			_holding[nimi] = prop
	if _cane != null:
		var mummo: Node3D = _people.get("Mummo kepin kanssa")
		var up := _line >= 2
		var pel: Vector3 = mummo.get_meta("pelvis")
		var tgt := pel + (Vector3(0.18, 0.75, -0.25) if up else Vector3(0.24, -0.02, -0.22))
		mummo.set_ik("arm_r", "upperarm_r", "lowerarm_r", "hand_r", tgt, pel + Vector3(0.5, 0.2, 0.1))
		var hand: Vector3 = mummo.to_global(tgt)
		# Varsi nyrkin kämmenpuolelle ja kahva sen alle, ei sormien läpi (Asento.solids; mummon +X = ulospäin).
		_cane.global_position = hand + (mummo.global_basis * Vector3(0.035, -0.035, 0) if up else Vector3(0, -0.02, 0))
		_cane.rotation = Vector3(0, 0, 0.35) if up else Vector3.ZERO  # ylhäällä keppi heiluu uhkaavasti
	if _pancake != null:
		_pancake.position.y = 0.04 + absf(sin(_t * 3.0)) * 0.35
		_pancake.rotation.x = fmod(_t * 3.0, PI) * 2.0
	var jolt := Vector3(randf_range(-1, 1), randf_range(-1, 1), 0) * _shake * 0.03
	_cam.transform = _cam_base.translated_local(jolt)


## Lahja molemmissa käsissä rinnan alla vatsan edessä: kämmenet lahjan kyljillä (Pose.palm_on, sormet eteen -Z),
## ranteet lahjan puolileveyden (meta "half") ja kämmenen paksuuden päähän keskeltä, ote lahjan korkeudella "grip".
## Lahjan keskikohta on kämmenen keskellä, PALM_FWD ranteen edessä.
func _hold(ch: Node3D, prop: Node3D) -> void:
	var pel: Vector3 = ch.get_meta("pelvis")
	var mid := pel + Vector3(0, 0.3, -0.34)
	var half: float = prop.get_meta("half", 0.06) + PALM
	for sd in [1.0, -1.0]:
		var sfx := "_r" if sd > 0.0 else "_l"
		ch.set_ik("arm" + sfx, "upperarm" + sfx, "lowerarm" + sfx, "hand" + sfx, mid + Vector3(sd * half, 0, 0),
			pel + Vector3(sd * 0.5, 0.15, 0.05))
		# Kämmen lahjan kylkeä vasten; kaltevassa kyljessä (meta "slope" = dx/dy) kämmen kallistuu kyljen suuntaiseksi.
		var face := Vector3(-sd, prop.get_meta("slope", 0.0), 0).normalized()
		ch.set_ik_orient("arm" + sfx, Pose.palm_on(Vector3(0, 0, -1), face, sd < 0.0), 1.0)
	prop.global_position = ch.to_global(mid + Vector3(0, -prop.get_meta("grip", 0.04), -PALM_FWD))
	prop.global_rotation = Vector3(0, ch.global_rotation.y, 0)


func _person(nimi: String, at: Vector3, yaw: float) -> Node3D:
	var ch: Node3D = Looks.make(_stage, _look(nimi))
	ch.position = at
	ch.rotation.y = yaw
	ch.set_meta("pelvis", ch.bone_position("pelvis"))
	ch.play("Idle", 0.0)
	_people[nimi] = ch
	return ch


func _env(bg: Color, ambient: Color, energy: float) -> Environment:
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = bg
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = ambient
	env.ambient_light_energy = energy
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.glow_enabled = true
	env.glow_intensity = 0.3
	return env


## Lahjat 3D:nä (kolmio_lahjat_mallit.gd): litran mansikkarasia (kaltevat pahviseinät, umpinaiset marjat kekona),
## kermavaahtospray (valkoinen purkki, sininen etiketti, kaareva suutin) ja ruusukimppu voimapaperikääreessä.
func _gift_prop(what: String) -> Node3D:
	var n: Node3D
	# half = lahjan puolileveys otteen kohdalla, grip = otteen korkeus mallin origosta (_hold). Nyrkki ulottuu noin
	# GIFT_FIST otteen yläpuolelle, joten kaltevassa rasiassa ja kääreessä puolileveys luetaan sieltä (nyrkki ei uppoa).
	if what.begins_with("mansik"):
		n = Gifts.mansikat()
		n.set_meta("grip", 0.035)
		# Rasian leveällä kyljellä nyrkin koukistuneet sormet ulottuvat 1,2 cm syvemmälle kuin purkin ja kääreen kyljellä
		# (kolmio_kuvat _rako).
		n.set_meta("slope", (Gifts.RASIA_YLA.x - Gifts.RASIA_ALA.x) / Gifts.RASIA_H)
		n.set_meta("half", Gifts.rasia_half(0.035 + GIFT_FIST / 2.0) + 0.012)
	elif what.begins_with("kerma"):
		n = Gifts.kermavaahto()
		n.set_meta("grip", Gifts.PURKKI_H / 2.0)
		n.set_meta("half", Gifts.PURKKI_R)
	else:
		n = Gifts.ruusut()  # origo kääreen kapeimmassa kohdassa
		n.set_meta("grip", 0.1)
		n.set_meta("slope", (Gifts.KAARE_R1 - Gifts.KAARE_R0) / (Gifts.KAARE_Y1 - Gifts.KAARE_Y0))  # nyrkki kääreen kyljen suuntaan
		n.set_meta("half", Gifts.kaare_r(0.1 + GIFT_FIST / 2.0))  # kallistetun nyrkin keskikohta on ranteen yläpuolella
		# Pöydällä kimppu lepää kyljellään kukat kohti pihaa (+Z) ja rusetti ylös (mallin -Z). Kartion alin sivuviiva on
		# vaakasuorassa, kun akseli nousee kukkia kohti kartion kyljen kulman (atan(slope) = 0,28 rad): kääre koskee pöytään
		# koko matkalta. Varsien päät ovat alin kohta (0,048 origon alla), joten origo 0,05 pöydän yläpuolelle ja
		# taaksepäin, jotta kukat jäävät pöydän päälle.
		n.set_meta("table_rot", Vector3(PI / 2.0 - atan(n.get_meta("slope")), 0, 0))
		n.set_meta("table_at", Vector3(0, 0.05, -0.1))
	_stage.add_child(n)
	return n


func _draw_text(s: Vector2, k: float) -> void:
	if _line >= lines.size():
		return
	var l: Array = lines[_line]
	var who: String = l[0]
	var text: String = l[1]
	var font := ThemeDB.fallback_font
	var r := Rect2(s.x * 0.1, s.y * 0.04, s.x * 0.8, 96 * k)
	if mode != "aamu":
		r.position.y = s.y * 0.04
	MG.box(_view, r, Color(0.06, 0.05, 0.05, 0.86), int(14 * k), int(6 * k), Color(0.95, 0.8, 0.35), 2)
	var shown := text.substr(0, int(_line_t * 60.0))
	var label := "" if who in ["", "lahja"] else who + ":"
	if label != "":
		_view.draw_string(font, r.position + Vector2(18, 30) * k, label, HORIZONTAL_ALIGNMENT_LEFT, -1, int(20 * k), Color(1.0, 0.75, 0.45))
	_wrap(r.position + Vector2(18, 58 if label != "" else 40) * k, shown, r.size.x - 36 * k, int(20 * k) if who != "" else int(24 * k),
		Color(0.98, 0.95, 0.88))
	if mode == "aamu" and stats != "":
		var sr := Rect2(s.x * 0.1, s.y - 64 * k, s.x * 0.8, 44 * k)
		MG.box(_view, sr, Color(0.06, 0.05, 0.05, 0.8), int(10 * k), 0)
		_view.draw_string(font, sr.position + Vector2(0, 29 * k), stats, HORIZONTAL_ALIGNMENT_CENTER, sr.size.x, int(16 * k),
			Color(1.0, 0.9, 0.55))
	var hint := "[%s] jatka   [Esc] ohita" % Settings.action_key("interact")
	var hy := s.y - (76.0 if mode == "aamu" and stats != "" else 14.0) * k  # ruudun alalaitaan, ei oven tai hahmojen päälle
	_view.draw_string_outline(font, Vector2(0, hy), hint, HORIZONTAL_ALIGNMENT_CENTER, s.x, int(16 * k), 5, Color.BLACK)
	_view.draw_string(font, Vector2(0, hy), hint, HORIZONTAL_ALIGNMENT_CENTER, s.x, int(16 * k), Color(0.95, 0.9, 0.8))


func _wrap(at: Vector2, text: String, w: float, size: int, col: Color) -> void:
	var font := ThemeDB.fallback_font
	var line := ""
	var y := 0.0
	for word in text.split(" "):
		var t := word if line == "" else line + " " + word
		if font.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x > w and line != "":
			_view.draw_string(font, at + Vector2(0, y), line, HORIZONTAL_ALIGNMENT_LEFT, -1, size, col)
			y += size * 1.3
			line = word
		else:
			line = t
	_view.draw_string(font, at + Vector2(0, y), line, HORIZONTAL_ALIGNMENT_LEFT, -1, size, col)
