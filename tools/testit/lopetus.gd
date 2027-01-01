extends Node
## Minipelien yhteinen lopetus (scripts/lopetus.gd, hint_bar.gd, menu.gd, V-1002) oikeilla näppäintapahtumilla.
## aja.sh [--headless] scene mokkilopetus [--osa=saannot|pelit]: säännöt tyhjällä pelillä, koodin läpikäynti ja mökin pelit
## (halonhakkuu, pihapingis, tikka, huussi). Ilman --headless myös kuvat ohjerivistä, mittarista ja tauosta (lisää --nopea: 3D vain kuvissa).
## --osa=mokki|kajaani|varuskunta|vaala: lähes kaikki minipelit siinä paikassa: lyhyt F ei lopeta, pito (ennen alkua painallus) lopettaa
## (--peli=terva,kivet = vain nämä).
## aja.sh [--headless] scene lopetus_vaala: lavatanssit ja uintikilpailu. Rivit LOPETUS.

const Mokki := preload("res://scripts/mokki.gd")
const Ruutu := preload("res://tools/testit/ruutu.gd")
const HintBar := preload("res://scripts/hint_bar.gd")
const Ohjerivi := preload("res://tools/testit/ohjerivi.gd")

## Tiedostot, joissa Esc tai lopetusnäppäin luetaan suoraan: valikot, listat ja kulkupelit, ei minipelien lopetus.
const SAA_LUKEA := ["menu.gd", "dialogue_box.gd", "valintapyora.gd", "paper_map.gd", "matkaopas.gd", "journal.gd", "touch_controls.gd",
	"settings.gd", "lopetus.gd", "cutscene.gd", "main.gd", "kajaani.gd", "kaisua.gd", "inventory.gd", "phone.gd", "alkuvideo.gd",
	"karaoke_game.gd",  # kappalelista: Esc sulkee
	"ralli_game.gd",  # auton valinta: Esc peruu
	"sytkari.gd", "kolmio_kohtaus.gd",  # kuva tai tarinakohtaus, jonka Esc ohittaa
	"drone_game.gd",  # F laskeutuu
	"shore_fish_game.gd",  # F nostaa vavan; kalastuksen lopettaa pito
	"atk_game.gd",  # Esc ei kirjoita merkkiä
	"matkakohtaus.gd",  # välikohtauksen ohitus
	"kabinetti_show.gd", "open_sauna.gd", "lotto_kuponki.gd"]

var main
var shot_dir := ""
var vikoja := 0
var ikkuna := DisplayServer.get_name() != "headless"


## Tyhjä minipeli sääntöjen testiin.
class Tyhja extends Node:
	var kesken := true
	var loppui := 0
	var aika := 0.0
	func _process(delta: float) -> void:
		aika += delta
		if Lopetus.pyydetty(kesken):
			loppui += 1


func _ok(cond: bool, t: String) -> void:
	if cond:
		print("LOPETUS OK " + t)
	else:
		vikoja += 1
		print("TESTI VIKA " + t)


func _ruudut(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _s(s: float) -> void:
	var t := 0.0
	while t < s:
		await get_tree().process_frame
		t += get_process_delta_time()


func _nappain(koodi: int, alas: bool) -> void:
	var k := InputEventKey.new()
	k.physical_keycode = koodi as Key
	k.keycode = koodi as Key
	k.pressed = alas
	Input.parse_input_event(k)
	Input.flush_buffered_events()


func _napauta(koodi: int) -> void:
	await get_tree().process_frame
	_nappain(koodi, true)
	await _ruudut(2)
	_nappain(koodi, false)
	await _ruudut(2)


## Näppäin pohjaan, kunnes mittari on vähintään osuus (1.0 = koko pito).
func _pida(koodi: int, osuus: float) -> void:
	await get_tree().process_frame
	_nappain(koodi, true)
	var n := 0
	while Lopetus.osuus() < osuus and n < 600:
		await get_tree().process_frame
		n += 1


func _kuva(nimi: String) -> void:
	if ikkuna and shot_dir != "":
		await Ruutu.kuva(self, shot_dir.path_join("lopetus_%s.png" % nimi))


func _napit() -> Array:
	return main.menu._box.get_children().filter(func(c: Node) -> bool: return c is Button).map(func(b: Node) -> String: return (b as Button).text)


func _paina_nappia(teksti: String) -> bool:
	for c in main.menu._box.get_children():
		if c is Button and (c as Button).text == teksti:
			(c as Button).pressed.emit()
			return true
	return false


# --- Säännöt --------------------------------------------------------------------------------------------------------

func _saannot() -> void:
	var g := Tyhja.new()
	# Näppäin jo pohjassa pelin alkaessa (F nousi kyytiin): ei lopeta.
	_nappain(KEY_F, true)
	await _ruudut(2)
	add_child(g)
	await _s(0.8)
	_ok(g.loppui == 0, "ennen peliä painettu F ei lopeta")
	_nappain(KEY_F, false)
	await _ruudut(2)
	await _napauta(KEY_F)
	_ok(g.loppui == 0, "lyhyt painallus kesken pelin ei lopeta")
	await _pida(KEY_F, 0.5)
	_nappain(KEY_F, false)
	await _s(0.3)
	_ok(g.loppui == 0 and Lopetus.osuus() == 0.0, "kesken päästetty pito ei lopeta, ja mittari tyhjenee")
	_nappain(KEY_F, true)
	var t0 := g.aika
	while g.loppui == 0 and g.aika < t0 + 3.0:
		await get_tree().process_frame
	_ok(g.loppui == 1 and g.aika - t0 > 0.45 and (g.aika - t0 < 0.65 or ikkuna), "pito lopettaa %.2f sekunnissa" % (g.aika - t0))
	await _s(1.0)
	_ok(g.loppui == 1, "sama pito lopettaa vain kerran")
	_nappain(KEY_F, false)
	# Tulosruutu: painallus riittää, ja pidossa tullut tulosruutu ei sulkeudu samasta pidosta.
	g.loppui = 0
	await _pida(KEY_F, 0.4)
	g.kesken = false
	await _s(0.8)
	_ok(g.loppui == 0, "pelin päättyessä pohjassa ollut F ei sulje tulosta")
	_nappain(KEY_F, false)
	await _ruudut(2)
	await _napauta(KEY_F)
	_ok(g.loppui == 1, "tulosruudussa painallus riittää")
	# Ohjerivi: pidä ja mittari vain kesken pelin.
	var k := HintBar.new()
	k.compact = true
	k.centered = true
	add_child(k)
	k.set_text("%s ammu   %s lopeta" % [Settings.cap("interact"), Lopetus.cap()])
	await _ruudut(3)
	_ok(k._pidot.is_empty() and _tekstit(k) == ["<Hiiri vasen>", "/", "E", "ammu", "F", "lopeta"], "tulosruudun ohjerivi %s" % [_tekstit(k)])
	g.kesken = true
	await _ruudut(3)
	_ok(k._pidot.size() == 1 and _tekstit(k) == ["<Hiiri vasen>", "/", "E", "ammu", "F", "pidä:", "lopeta"], "kesken pelin ohjerivi %s" % [_tekstit(k)])
	# Oma näppäin: lopetus siirtyy sen mukana.
	var rivi := -1
	for i in Settings.KEY_ROWS.size():
		if "mount" in Settings.KEY_ROWS[i][0]:
			rivi = i
	var vanhat: Dictionary = Settings.values.keys.duplicate(true)
	Settings.bind_key(rivi, 0, KEY_BACKSPACE)
	k.set_text("%s ammu   %s lopeta" % [Settings.cap("interact"), Lopetus.cap()])
	await _ruudut(3)
	g.loppui = 0
	_nappain(KEY_F, true)
	await _s(0.8)
	_nappain(KEY_F, false)
	_ok(g.loppui == 0 and Settings.action_key("mount") in _tekstit(k), "oma lopetusnäppäin ohjerivillä, vanha ei lopeta (%s)" % [_tekstit(k)])
	_nappain(KEY_BACKSPACE, true)
	await _s(0.8)
	_nappain(KEY_BACKSPACE, false)
	_ok(g.loppui == 1, "oma näppäin lopettaa")
	Settings.values.keys = vanhat
	Settings.apply()
	k.queue_free()
	# Kirjoittaessa näppäin ei lopeta, tauko lopettaa.
	g.set_process(false)
	g.loppui = 0
	_nappain(KEY_F, true)
	for i in 60:
		Lopetus.pyydetty(true, false)
		await get_tree().process_frame
	_ok(Lopetus.osuus() == 0.0, "kirjoittaessa F ei täytä mittaria")
	_nappain(KEY_F, false)
	g.queue_free()
	await _s(0.4)
	_ok(not Lopetus.kaynnissa(), "pelin jälkeen lopetus ei ole käynnissä")
	await _napauta(KEY_ESCAPE)
	_ok(main.menu.visible and not "Lopeta minipeli" in _napit(), "ulkona tauolla ei ole minipelin lopetusta %s" % [_napit()])
	await _napauta(KEY_ESCAPE)


func _tekstit(k: Control) -> Array:
	return Ohjerivi.osat(k._rows)


## Koodi: yksikään peli ei lue Esciä tai lopetusnäppäintä itse.
func _koodi() -> void:
	var omia := []
	for f in DirAccess.get_files_at("res://scripts"):
		if not f.ends_with(".gd") or f in SAA_LUKEA:
			continue
		var s := FileAccess.get_file_as_string("res://scripts/" + f)
		for rivi in s.split("\n"):
			if rivi.strip_edges().begins_with("#"):
				continue
			if "KEY_ESCAPE" in rivi or 'just_pressed("mount")' in rivi or '"ui_cancel"' in rivi or "[esc] lopeta" in rivi.to_lower():
				omia.append("%s: %s" % [f, rivi.strip_edges().left(90)])
	_ok(omia.is_empty(), "minipelit kysyvät lopetuksen Lopetus-autoloadilta %s" % [omia])


# --- Pelit -----------------------------------------------------------------------------------------------------------

## Ajetaanko tämä peli (--peli=)?
static func _mukana(nimi: String) -> bool:
	return _arvo("--peli=") == "" or nimi in _arvo("--peli=").split(",")


## Peli alkaa, lyhyt F ja Esc eivät lopeta, ja lopuksi lopetus pidolla tai tauolta. hae = pelin solmu (null, kun ohi).
func _peli(nimi: String, aloita: Callable, hae: Callable, tauolta: bool, tila: String, kuvat := false) -> void:
	if not _mukana(nimi):
		return
	aloita.call()
	await _s(1.0)
	var g: Variant = hae.call()
	if not is_instance_valid(g):
		_ok(false, "%s: peli ei alkanut ('%s')" % [nimi, main._msg.text])
		return
	var n := 0
	while not Lopetus.kaynnissa() and n < 600:  # musta alku
		await get_tree().process_frame
		n += 1
	_ok(Lopetus.kaynnissa(), "%s: peli kysyy lopetusta" % nimi)
	await _kuva(nimi + "_1")
	await _napauta(KEY_F)
	await _s(0.3)
	_ok(is_instance_valid(hae.call()), "%s: lyhyt F ei lopeta" % nimi)
	if kuvat:
		await _pida(KEY_F, 0.6)
		Lopetus.set_process(false)  # mittari seisoo kuvan ajan
		await _kuva(nimi + "_2_pito")
		Lopetus.set_process(true)
		_nappain(KEY_F, false)
		await _s(0.3)
	await _napauta(KEY_ESCAPE)
	_ok(is_instance_valid(hae.call()) and main.menu.visible and get_tree().paused and "Lopeta minipeli" in _napit(),
		"%s: Esc avaa tauon eikä lopeta %s" % [nimi, _napit() if main.menu.visible else []])
	if not main.menu.visible:
		return
	await _kuva(nimi + "_3_tauko")
	await _napauta(KEY_ESCAPE)
	await _s(0.3)
	_ok(is_instance_valid(hae.call()) and not main.menu.visible and not get_tree().paused, "%s: Esc jatkaa peliä" % nimi)
	if tauolta:
		await _napauta(KEY_ESCAPE)
		_ok(_paina_nappia("Lopeta minipeli"), "%s: tauolla Lopeta minipeli" % nimi)
	else:
		await load("res://tools/testit/pida.gd").f(get_tree())
	n = 0
	while (is_instance_valid(hae.call()) or main.state != tila) and n < 1500:
		await get_tree().process_frame
		n += 1
	_ok(not is_instance_valid(hae.call()) and main.state == tila and not get_tree().paused,
		"%s: loppui %s (%d ruutua, tila %s)" % [nimi, "tauolta" if tauolta else "pidolla", n, main.state])
	await _s(0.5)


func _valmistele() -> void:
	if ikkuna:
		Settings.values.quality = 0
		Settings.values.view_distance = 0
		Settings.apply()
	main._testi_hud = true
	main._hud.visible = true
	for i in 600:
		if main.state == "ulkona" and not main.cutscene.busy:
			break
		await get_tree().process_frame


static func _arvo(alku: String) -> String:
	for a in OS.get_cmdline_user_args():
		if a.begins_with(alku):
			return a.trim_prefix(alku)
	return ""


static func _osa() -> String:
	return _arvo("--osa=")


func run() -> void:
	if _osa() in KAIKKI:
		await _kaikki(_osa())
		return
	await _valmistele()
	main.mokki.ensure_built()
	if _osa() in ["", "saannot"]:
		_koodi()
		await _saannot()
	if _osa() in ["", "pelit"]:
		main._mokki_polkyt = 6
		await _peli("halot", main._start_mokki_chop, func() -> Variant: return _ryhmasta(), false, "ulkona", true)
		await _peli("halot2", main._start_mokki_chop, func() -> Variant: return _ryhmasta(), true, "ulkona")
		await _peli("pingis", main._start_pingis, func() -> Variant: return _ryhmasta(), false, "ulkona", true)
		await _peli("tikka", func() -> void: main._start_darts("mokki"), func() -> Variant: return _skriptilla("darts_game.gd"), true, "ulkona", true)
		await _peli("huussi", func() -> void: main._start_wc("kakkonen"), func() -> Variant: return main._wc_game, false, "ulkona")
	print("TESTI %s lopetus: vikoja %d" % ["OK" if vikoja == 0 else "VIKA", vikoja])


## Mopolla Vaalaan ja jalan lavan pihalle.
func _vaalaan() -> void:
	main._start_mopo()
	await _ruudut(30)
	for car in main.mopo_trip._cars:
		car.process_mode = Node.PROCESS_MODE_DISABLED
	main.mopo_trip.set_world("vaala")
	var vl: Node3D = main.mopo_trip.vaala
	main._mopo_dismount()
	var yd: Dictionary = vl.doors.filter(func(d: Dictionary) -> bool: return d.id == "pihanuoret")[0]
	main.walker_out.global_position = main.mopo_trip.to_global(yd.pos + yd.out * 2.0 + Vector3(0, 0.5, 0))
	await _s(0.6)


func vaala() -> void:
	await _valmistele()
	main.day = 3
	main.clock_min = 14 * 60.0
	await _vaalaan()
	await _peli("uinti", main._start_uinti, func() -> Variant: return main._uinti_game, false, "ulkona", true)
	main.clock_min = 21 * 60.0
	# Lava: Q vie diskopuolelle, F pohjassa ulos.
	main._enter_lava(true)
	await _s(0.5)
	var g: Node3D = main._lava_game
	_ok(g != null and g._phase == "intro", "lava: sisällä (%s)" % g._keys._text)
	await _kuva("lava_1")
	await _napauta(KEY_Q)
	_ok(is_instance_valid(main._lava_game) and g._phase == "dance" and g._mode == "disco", "lava: Q vie diskopuolelle (%s, %s)" % [g._phase, g._mode])
	await _s(0.5)
	await _kuva("lava_2_disko")
	await _napauta(KEY_F)
	_ok(is_instance_valid(main._lava_game) and g._phase == "dance", "lava: lyhyt F ei keskeytä tanssia")
	await _napauta(KEY_ESCAPE)
	_ok(main.menu.visible and "Lopeta minipeli" in _napit(), "lava: Esc avaa tauon")
	await _napauta(KEY_ESCAPE)
	await load("res://tools/testit/pida.gd").f(get_tree())
	await _s(1.0)
	_ok(main._lava_game == null and main.state != "lava", "lava: F pohjassa vie ulos (tila %s)" % main.state)
	print("TESTI %s lopetus_vaala: vikoja %d" % ["OK" if vikoja == 0 else "VIKA", vikoja])


## Pelit paikan mukaan (main.gd:n _start_-funktio, true = force-parametri). Osissa, jotta ajo pysyy lyhyenä.
const KAIKKI := {
	"mokki": [["suihku"], ["vaalihuone", true], ["sotku", true], ["kipina"], ["terva"], ["lauteet"], ["laituri"], ["ronttonen"], ["pa"], ["keisarin_kyyti", true],
		["kirjastoauto", true], ["kivet"], ["kiuas"], ["ovi"], ["rappana"], ["mokki_saw"], ["tervahauta"], ["ranni"], ["ampiaiset"], ["tiskit"], ["salibandy", true],
		["helikopteri"], ["suvivirsi", true], ["klaffipoyta"], ["rasvanappi"]],
	"kajaani": [["keitto", true], ["karolineburg", true], ["soittokunta", true], ["penkkarit", true], ["lehdenjako", true], ["sulku", true], ["torimyynti", true], ["bingo", true],
		["megamanta"], ["jaahalli"], ["kajaus"], ["teatteri"], ["perho"]],
	"varuskunta": [["ammunta", true], ["sulkeiset", true], ["cooper", true], ["vala", true]],
	"vaala": [["muikku", true], ["lintu", true], ["rakaleima"]],
}


## Peli: [teko, mitta, näppäin tai hiiren nappi (rulla), Shift mukana]. Pelin muuttujan pitää muuttua (V-1006, V-1008): pelit, joita
## pelisyote.tscn ei voi avata ilman paikkaansa. Muut: pelisyote.gd.
const TEOT := {
	"terva": [["W tähtää", "_pitch", KEY_W, false], ["Shift + D tähtää", "_yaw", KEY_D, true]],
	"lauteet": [["D tähtää", "_yaw", KEY_D, false], ["W tähtää", "_pitch", KEY_W, false]],
	"laituri": [["D tähtää", "_yaw", KEY_D, false]], "kivet": [["D tähtää", "_yaw", KEY_D, false]], "kiuas": [["D tähtää", "_yaw", KEY_D, false]],
	"ovi": [["D tähtää", "_yaw", KEY_D, false]], "rappana": [["D tähtää", "_yaw", KEY_D, false]], "ampiaiset": [["D tähtää", "_yaw", KEY_D, false]],
	"pa": [["W tähtää", "_pitch", KEY_W, false]], "tervahauta": [["Shift + D tähtää", "_yaw", KEY_D, true]], "ranni": [["W tähtää", "_pitch", KEY_W, false]],
	"keitto": [["rulla säätää liekkiä", "_flame", MOUSE_BUTTON_WHEEL_UP, false], ["hiiren oikea perkaa", "_gut_step", MOUSE_BUTTON_RIGHT, false]],
	"cooper": [["rulla säätää vauhtia", "_pace", MOUSE_BUTTON_WHEEL_UP, false]],
}


func _teot(nimi: String) -> void:
	for t: Array in TEOT.get(nimi, []):
		var g: Variant = main._cooper_game if nimi == "cooper" else _ryhmasta()
		if g == null:
			_ok(false, "%s: %s: peliä ei löydy" % [nimi, t[0]])
			return
		var n := 0
		if nimi == "cooper":
			while g._phase != "juoksu" and n < 1200:  # lähtökäskyt ensin
				await get_tree().process_frame
				n += 1
		var ennen: Variant = g.get(t[1])
		if t[3]:
			_nappain(KEY_SHIFT, true)
		if t[2] < 10:
			for alas: bool in [true, false]:
				var ev := InputEventMouseButton.new()
				ev.button_index = t[2] as MouseButton
				ev.pressed = alas
				Input.parse_input_event(ev)
				await _ruudut(1)
			await _s(0.2)
		else:
			_nappain(t[2], true)
			await _s(0.25)
			_nappain(t[2], false)
		if t[3]:
			_nappain(KEY_SHIFT, false)
		await _ruudut(2)
		_ok(g.get(t[1]) != ennen, "%s: %s (%s -> %s)" % [nimi, t[0], ennen, g.get(t[1])])


## Kuva pelkästä käyttöliittymästä valinnalla --rivikuvat (--nopea pitää 3D:n pois). Ensimmäinen piirto vie ohjelmallisella piirrolla minuutteja ja
## gigatavuja, koska koko maailma viedään silloin näytönohjaimelle (varuskunta yli 7 Gt).
func _rivikuva(nimi: String) -> void:
	if shot_dir == "" or not "--rivikuvat" in OS.get_cmdline_user_args():
		return
	var piirto := RenderingServer.render_loop_enabled
	RenderingServer.render_loop_enabled = true
	await _ruudut(2)
	await Ruutu.piirra(self)
	get_viewport().get_texture().get_image().save_png(shot_dir.path_join("lopetus_rivi_%s.png" % nimi))
	RenderingServer.render_loop_enabled = piirto


## Pelin ohjerivi: näkyvät osat, ja asetusten mukaan lisätty hiiri vain, jos klikkaus on juuri nyt toiminto (ikkunassa).
func _ohjerivi(nimi: String) -> void:
	for k in get_tree().root.find_children("*", "Control", true, false):
		if k.get_script() != HintBar or not (k as Control).is_visible_in_tree() or k._text == "":
			continue
		var o := _tekstit(k)
		print("OHJERIVI %s: %s%s" % [nimi, " ".join(o), "   (oma %s)" % [k.oma_hiiri] if k.oma_hiiri != null else ""])
		if not ikkuna or k.oma_hiiri != null:
			continue
		var oma: bool = "Hiiri vasen" in k._text or "Hiiri oikea" in k._text
		if "<Hiiri vasen>" in o or "<Hiiri oikea>" in o:
			_ok(oma or Settings.hiiri_nyt(), "%s: ohjeen hiiren nappi toimii (lukko %d, sisällä %s, alla %s)" % [nimi, Input.mouse_mode, CamCtl.indoors,
				get_viewport().gui_get_hovered_control()])
		elif Settings.cap("interact") in k._text or Settings.cap("jump") in k._text:
			_ok(not Settings.hiiri_nyt(), "%s: ohjeessa pelkkä näppäin, eikä hiiren nappi toimi" % nimi)
	await _ohjaimen_rivi(nimi)
	if ikkuna:
		if nimi == "lintu":
			_ok(await Ohjerivi.oikea_nostaa(self, _skriptilla("lintu_game.gd")), "lintu: hiiren oikea nostaa kiikarin")
		await _rivikuva(nimi)


## Sama rivi peliohjaimella: jokaisella ohjeen teolla on ohjaimen nappi, eikä riville jää näppäimistön tai hiiren nimiä.
func _ohjaimen_rivi(nimi: String) -> void:
	Syote.ohjain = true
	await _ruudut(4)
	var nappaimet := ["A/D", "W/S", "WASD", "Välilyönti", "Hiiri", "Rulla"]
	for r in Settings.KEY_ROWS:
		nappaimet.append(Settings.action_key(r[0][0]))
	for k in get_tree().root.find_children("*", "Control", true, false):
		if k.get_script() != HintBar or not (k as Control).is_visible_in_tree() or k._text == "":
			continue
		var o := _tekstit(k)
		var huonot := o.filter(func(t: String) -> bool: return t in nappaimet or t.begins_with("<") and not t.begins_with("<("))
		print("OHJAINRIVI %s (%s): %s" % [nimi, Syote.tila(), " ".join(o)])
		_ok(huonot.is_empty(), "%s: ohjaimen ohjeissa vain ohjaimen nappeja %s" % [nimi, huonot])
	if "--ohjainkuvat" in OS.get_cmdline_user_args():
		await _rivikuva(nimi + "_ohjain")
	Syote.ohjain = false
	await _ruudut(3)


func _kaikki(paikka: String) -> void:
	await _valmistele()
	main.money = 300.0
	main.clock_min = 12.0 * 60.0
	var tila := "ulkona"
	match paikka:
		"kajaani":
			main.bucket["puolukka"] = 5  # torille myytävää
			main._ensure_kajaani()
			main.kajaani.ensure_built()
			main._enter_kajaani()
		"varuskunta":
			main._ensure_kajaani()
			main._open_varuskunta()
		"vaala":
			await _vaalaan()
		"mokki":
			main.mokki.ensure_built()
			main.klaffipoyta = true
	await _s(1.0)
	tila = main.state
	var eivat := []
	for r: Array in KAIKKI[paikka]:
		var nimi: String = r[0]
		if not _mukana(nimi):
			continue
		main.state = tila
		main.callv("_start_" + nimi, r.slice(1))
		var t := 0.0
		while t < 6.0 and not (Lopetus.kaynnissa() and t > 1.2):
			await get_tree().process_frame
			t += get_process_delta_time()
		if not Lopetus.kaynnissa():
			eivat.append("%s (tila %s, '%s')" % [nimi, main.state, main._msg.text.left(60)])
			continue
		await _ohjerivi(nimi)
		await _teot(nimi)
		var kesken: bool = Lopetus.kesken()
		await _napauta(KEY_F)
		await _s(0.4)
		if kesken:
			_ok(Lopetus.kaynnissa(), "%s: lyhyt F ei lopeta" % nimi)
			_nappain(KEY_F, true)
			t = 0.0
			while t < 2.0 and Lopetus.kaynnissa():  # ensimmäisen pidon jälkeen, tai pöydän taitto ensin (klaffipöytä)
				await get_tree().process_frame
				t += get_process_delta_time()
			_nappain(KEY_F, false)
			await _ruudut(2)
			if Lopetus.kaynnissa():
				await _napauta(KEY_F)  # tulosruutu: painallus
		t = 0.0
		while t < 12.0 and (Lopetus.kaynnissa() or main.state in ["cutscene", "minigame"]):
			await get_tree().process_frame
			t += get_process_delta_time()
		_ok(not Lopetus.kaynnissa() and not main.state in ["cutscene", "minigame"] and not get_tree().paused,
			"%s: loppui %s (%.1f s, tila %s)" % [nimi, "pidolla" if kesken else "painalluksella", t, main.state])
		if Lopetus.kaynnissa():
			break  # seuraava peli alkaisi tämän päälle
	_ok(eivat.is_empty(), "kaikki pelit alkoivat %s" % [eivat])
	print("TESTI %s lopetus_%s: vikoja %d" % ["OK" if vikoja == 0 else "VIKA", paikka, vikoja])


func _ryhmasta() -> Variant:
	var l := get_tree().get_nodes_in_group("minipeli").filter(func(n: Node) -> bool: return not n.is_queued_for_deletion())
	return l[0] if not l.is_empty() else null


func _skriptilla(nimi: String) -> Variant:
	for n in main.find_children("*", "Node3D", true, false):
		var sc: Script = n.get_script()
		if sc != null and sc.resource_path.ends_with(nimi) and not n.is_queued_for_deletion():
			return n
	return null
