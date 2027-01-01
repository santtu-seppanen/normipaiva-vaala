extends CanvasLayer
## Alkuvalikko, taukovalikko (Esc) ja asetukset: grafiikka, ääni, ohjaus. Tekijät.
## Peli on pysäytetty valikon ollessa auki; alkuvalikon taustalla kamera kiertää Järvikujaa.

const SAVE_PATH := "user://normipaiva.cfg"  # automaattitallennus (Jatka peliä)
const SLOTS_N := 5  # omat tallennuspaikat automaattitallennuksen lisäksi: user://tallennus_<n>.cfg
const YELLOW := Color(1.0, 0.8, 0.1)
const Tyyli := preload("res://scripts/valinta_tyyli.gd")
const Looks := preload("res://scripts/looks.gd")
const Saappaat := preload("res://scripts/kumisaappaat.gd")
const Kokeilu := preload("res://scripts/kokeilu.gd")
const Alkuvideo := preload("res://scripts/alkuvideo.gd")
const Paivitys := preload("res://scripts/paivitys.gd")

var game: Node3D
var _root: Control
var _panel: PanelContainer
var _box: VBoxContainer
var _mode := ""  # main | pause
var _sivu_ms := 0  # milloin näkyvä sivu aukesi
const KAKSOISKLIKKAUS_MS := 450
var _menu_cam: Camera3D
var _cam_t := 0.0
var _capture := {}  # näppäinasetus odottaa painallusta: {row, slot}
var _key_buttons := []  # [row, slot, Button]
var _key_note: Label
var _pad_buttons := []  # [rooli, Button]
var _pad_note: Label
var _tabs: TabContainer
## Ennakkovalikko (main.gd _ready): valikko on auki, mutta maailma rakentuu vielä sen takana. Tausta on peittävä,
## peliä ei pysäytetä (lataus jatkuu), ja latausta vaativat valinnat odottavat (kun_valmis).
var lataa := false
var _odottava := Callable()  # valinta, joka toteutetaan, kun maailma on valmis
## Selain (ei säikeitä): maailma rakennetaan vasta valinnan jälkeen latausruudussa, koska rakennus valikon takana
## jumittaisi valikon. Samoin työpöydällä ilman tallennusta, koska silloin kaikki valinnat lataavat kentän uudelleen
## (V-229). main.gd odottaa signaalia valittu. Kentän uudelleen lataavat valinnat toteutuvat heti.
var odottaa_valintaa := false
signal valittu
var _paivitys: Paivitys
var _uusi_taulu: PanelContainer  # päävalikon ilmoitus uudesta versiosta


func _ready() -> void:
	layer = 40
	process_mode = Node.PROCESS_MODE_ALWAYS
	_root = Control.new()
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_root)
	_paivitys = Paivitys.new()
	add_child(_paivitys)
	if Paivitys.kaytossa():
		print("VERSIO " + Paivitys.nimi(Paivitys.oma))  # lokiin vikailmoitusta varten; myös pakettien kokeilu lukee tämän
	visible = false


## Näppäimen vaihto: seuraava painallus asetetaan (Esc peruu), eikä se päädy valikolle.
func _input(event: InputEvent) -> void:
	if Syote.odottaa.is_valid() and event is InputEventKey and event.pressed and event.device != Syote.LAITE:
		Syote.odottaa = Callable()  # ohjaimen napin odotus: mikä tahansa näppäin peruu
		_pad_note.text = "Peruttu."
		_refresh_pad()
		get_viewport().set_input_as_handled()
		return
	if _capture.is_empty() or not (event is InputEventKey or event is InputEventMouseButton) or not event.pressed:
		return
	if event is InputEventKey and event.echo:
		return
	get_viewport().set_input_as_handled()
	var code: int
	if event is InputEventMouseButton:
		code = Settings.MOUSE_BASE + event.button_index
	else:
		code = event.physical_keycode if event.physical_keycode != KEY_NONE else event.keycode
	var row: int = _capture.row
	var slot: int = _capture.slot
	_capture = {}
	if code == KEY_ESCAPE and Settings.KEY_ROWS[row][0][0] != "pause":  # tauon omalle riville Esc käy näppäimeksi
		_key_note.text = "Peruttu."
	else:
		var moved: String = Settings.bind_key(row, slot, code)
		_key_note.text = "%s: %s" % [Settings.KEY_ROWS[row][1], Settings.key_name(code)] + 			("  (poistettu kohdasta %s)" % moved if moved != "" else "")
	_refresh_keys()


func _unhandled_input(event: InputEvent) -> void:
	# Nuolet ja Enter liikuttavat kohdistusta itsestään (Godotin ui_up, ui_down, ui_accept); asetusten näppäimet (W/S, E) samoin.
	if visible and _capture.is_empty() and event is InputEventKey and event.pressed:
		var nyt := get_viewport().gui_get_focus_owner()
		if Tyyli.suunta(event) != 0:
			get_viewport().set_input_as_handled()
			if nyt == null:
				_eka_nappi()
			else:
				var uusi := nyt.find_prev_valid_focus() if Tyyli.suunta(event) < 0 else nyt.find_next_valid_focus()
				if uusi != null:
					uusi.grab_focus()
			return
		if Tyyli.hyvaksy(event) and not event.is_action("ui_accept") and nyt is BaseButton:  # Enterin hoitaa nappi itse
			get_viewport().set_input_as_handled()
			if (nyt as BaseButton).toggle_mode:
				(nyt as BaseButton).button_pressed = not (nyt as BaseButton).button_pressed
			(nyt as BaseButton).pressed.emit()
			return
	if _tauko(event):
		if visible:
			if _mode in ["pause", "lahto"]:
				close()
			elif _mode == "sub_main":
				open_main()
			elif _mode == "sub_pause":
				open_pause()
			elif _mode == "lupa":
				_paivitys_lupa(false)
			get_viewport().set_input_as_handled()
		elif tauko_ok():
			open_pause()
			get_viewport().set_input_as_handled()


## Saako taukovalikon nyt auki (Esc, ohjaimen Menu ja ikkunan vaihto, syote.gd)?
func tauko_ok() -> bool:
	return not visible and game != null and game.esc_valikko_ok() and not game._paper.visible \
		and not game._inventory.visible and not game._journal.visible and not game._matkaopas.visible \
		and get_tree().get_nodes_in_group("esc_oma").is_empty()  # valintalista tai kuva ruudulla sulkeutuu itse Escillä


## Taukonäppäin (asetuksissa, oletuksena Esc). Esc käy aina myös kirjoittaessa: silloin vaihdettu näppäin voi olla kirjain.
func _tauko(event: InputEvent) -> bool:
	if not event is InputEventKey or not event.pressed or event.echo:
		return false
	return event.is_action("pause") and not (CamCtl.typing and event.unicode >= 32) \
		or (CamCtl.typing or visible) and event.physical_keycode == KEY_ESCAPE


func _process(delta: float) -> void:
	if _menu_cam != null and _menu_cam.current and game.mokki != null:
		_cam_t += delta
		# Mökin yllä, tai jatkettaessa muualta (Vaala, Kajaani) pelaajan yllä (main.gd valikon_kierto).
		var k: Array = game.valikon_kierto()
		if k.is_empty():
			return
		var c: Vector3 = k[0]
		var a := _cam_t * 0.08
		_menu_cam.global_position = c + Vector3(cos(a) * float(k[1]), float(k[2]), sin(a) * float(k[1]))
		_menu_cam.look_at(c + Vector3(0, 2.0, 0), Vector3.UP)


# --- Näkymät -------------------------------------------------------------------

func open_main() -> void:
	_mode = "main"
	Sfx.valikkobiisi(1.0)  # tunnari soi päävalikossa: biisi ensin, valikko heti perään
	_show()
	if not lataa:
		_tausta()
	if Paivitys.kaytossa() and not Settings.get_v("update_asked"):
		_kysy_paivitykset()
		return
	var has_save := FileAccess.file_exists(SAVE_PATH)
	var kokeilu := Kokeilu.paalla()
	_title("NORMIPÄIVÄ", "Kokeiluversio: Paapeli" if kokeilu else "V A A L A S S A")
	# Ilman tallennusta "Aloita peli" kuten "Uusi peli": alkuvideo latauksen aikana (video vain pelin aloituksesta).
	if kokeilu and Kokeilu.tiedosto_ulkona(SAVE_PATH):
		_button("Jatka peliä", func() -> void: _vanha_tallennus(SAVE_PATH))  # Vaalaa ja Kajaania ei ole selaimessa (#526)
	else:
		_button("Jatka peliä" if has_save else "Aloita peli", func() -> void:
			if not has_save and game.esirakennus:
				_aloita_rakennettu()
			else:
				kun_valmis(close if has_save else _aloita_alusta, not has_save))
	if has_save:
		_button("Uusi peli", _confirm_new)
	if _any_slot():
		_button("Lataa peli", func() -> void: _slots("load", "sub_main"))
	if kokeilu:
		_button("Asenna koko peli", func() -> void:
			_mode = "sub_main"
			_lataussivu("KOKO PELI", "Vaala, Kajaani, retket ja koko tarina omalle koneelle.", SAVE_PATH, "Takaisin", open_main))
	else:
		_button("Tuo tallennus", _tuo_tallennus)
	_button("Asetukset", func() -> void: _settings("sub_main"))
	_button("Tekijät", func() -> void: _credits("sub_main"))
	# Selaimessa peliä ei voi sulkea: "Lopeta" pysäytti moottorin, ja sivulle jäi valikon kuva, joka ei vastaa mihinkään.
	if not OS.has_feature("web"):
		_button("Lopeta", _lopeta)
	if lataa and not odottaa_valintaa and not game.esirakennus:
		_box.add_child(_label("Maailma latautuu taustalla…", 16, Color(0.75, 0.75, 0.75)))
	_paivitykset_valikkoon()


## Kiertävä kamera mökin yllä, HUD piiloon ja peli tauolle (maailma on olemassa).
func _tausta() -> void:
	if _menu_cam == null:
		_menu_cam = Camera3D.new()
		_menu_cam.fov = 55.0
		_menu_cam.far = 1500.0
		game.add_child(_menu_cam)
	if game.mokki != null and game.valikon_kierto().is_empty():
		game.aktivoi_kamera()  # sisätilassa (jatko tallennuksesta) sisätilan oma kamera: kiertävä menisi seinien läpi
	else:
		_menu_cam.current = true
	game._hud.visible = false
	get_tree().paused = true


## Toteuttaa valinnan heti tai, jos maailma vielä latautuu, kun se on valmis (ruudulla "Ladataan…").
## uudelleen = valinta lataa kentän uudelleen: ilman tallennusta (odottaa_valintaa) heti, koska mitään ei ole vielä
## rakennettu, ja selaimessa (main.gd esirakennus) rakennuksen seuraavassa välissä.
func kun_valmis(cb: Callable, uudelleen := false) -> void:
	if not lataa or (odottaa_valintaa and uudelleen):
		cb.call()
		return
	_mode = "sub_main"
	_clear()
	_title("NORMIPÄIVÄ", "Ladataan…")
	if uudelleen and game.esirakennus:
		game.keskeyta_rakennus(cb)
		return
	_odottava = cb
	game.esirakennus_latausruutuun()
	if odottaa_valintaa:
		odottaa_valintaa = false
		valittu.emit()  # main.gd aloittaa rakennuksen latausruudussa


## Onko pelaaja jo valinnut ja odottaa latausta ("Ladataan…")?
func odottaa_maailmaa() -> bool:
	return _odottava.is_valid()


## Ennakkovalikko: maailma on rakennettu. Kamera kiertämään ja peli tauolle; valikko pysyy peittävänä loppuun asti.
func maailma_tausta() -> void:
	if visible:
		_tausta()


## Ennakkovalikko: lataus on kokonaan valmis. Odottanut valinta toteutuu; muuten päävalikon tausta vaihtuu maisemaan.
func maailma_valmis() -> void:
	lataa = false
	layer = 40
	if _odottava.is_valid():
		var cb := _odottava
		_odottava = Callable()
		cb.call_deferred()  # vasta main.gd _ready:n jälkeen: valinta voi ladata kohtauksen uudelleen
	elif _mode == "main":
		open_main()
	else:
		(_root.get_child(0) as ColorRect).color.a = 0.35  # alavalikko (asetukset, tekijät) jää auki, tausta näkyviin


func open_pause(saved := false) -> void:
	_mode = "pause"
	_show()
	_title("TAUKO", "Peli tallennettu · päivä %d" % game.day if saved
		else "Päivä %d · rahaa %s mk" % [game.day, game._eur(game.money)])  # kotijemmat jäivät poistettuun kylään
	_button("Jatka", close)
	if Lopetus.kaynnissa():  # minipeli kesken: sama kuin lopetusnäppäimen pito (lopetus.gd)
		Sfx.music_tauko(true)
		_button("Lopeta minipeli", func() -> void:
			close()
			Lopetus.lopeta())
	# Tallennus omaan paikkaan (1–5) tai automaattitallennukseen. Paikka ja tilanne tallentuvat (main.gd _jatko_tallenna):
	# jatko on kuin tauolta, kesken oleva toiminta alkaa alusta.
	_button("Tallenna peli", func() -> void: _slots("save", "sub_pause"))
	if _any_slot():
		_button("Lataa peli", func() -> void: _slots("load", "sub_pause"))
	_button("Asetukset", func() -> void: _settings("sub_pause"))
	# Päivän aamun tallennuksesta (main.gd aloita_paiva_alusta): kello, paikka ja tilanne kuten aamulla.
	_button("Aloita päivä alusta", game.aloita_paiva_alusta)
	_button("Päävalikkoon", func() -> void:
		get_tree().paused = false
		if game.ladattu:
			game._save_game()  # päävalikon "Jatka peliä" jatkaa tästä
		get_tree().reload_current_scene())
	if not OS.has_feature("web"):
		_button("Lopeta peli", _lopeta)


## "Lopeta" on samassa kohdassa kuin alavalikon "Takaisin", joten sen kaksoisklikkaus sulki pelin: vasta auennut sivu ei lopeta.
func _lopeta() -> void:
	if Time.get_ticks_msec() - _sivu_ms >= KAKSOISKLIKKAUS_MS:
		game.lopeta_peli()


func close() -> void:
	visible = false
	Syote.odottaa = Callable()
	get_tree().paused = false
	Sfx.music_tauko(false)
	if _mode == "main" or _mode == "sub_main":
		Sfx.music_stop()
		game._hud.visible = true
		game.aktivoi_kamera()  # Kajaanissa ja sisätiloissa niiden oma kävelijä (jatko tallennuksesta)
	_mode = ""


func _back(from: String) -> void:
	if from == "sub_main":
		open_main()
	else:
		open_pause()


func _confirm_new() -> void:
	_mode = "sub_main"
	_clear()
	_title("UUSI PELI?", "Jemma, rahat, päivät ja laavun valtaus nollataan.")
	if Kokeilu.paalla() and Kokeilu.tiedosto_ulkona(SAVE_PATH):
		_button("Lataa vanha tallennus ensin", func() -> void: Kokeilu.lataa_tallennus(FileAccess.get_file_as_bytes(SAVE_PATH)))
	_button("Kyllä, aloita alusta", func() -> void:
		Sfx.music_stop(0.3)  # heti: selaimessa uusi alku voi odottaa, että rakennus ehtii keskeytyä
		kun_valmis(_aloita_alusta, true))
	_button("Takaisin", open_main)


## Uusi peli: tallennus pois ja kenttä uudelleen alkuvideon kanssa (main.gd new_game_intro).
func _aloita_alusta() -> void:
	DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE_PATH))
	get_tree().paused = false
	game.get_script().skip_menu = true
	game.get_script().new_game_intro = true  # alkuvideo latauksen aikana
	# Asu, hattu ja saappaat ovat staattisia (säilyvät uudelleenlatauksen yli), eikä uusi peli lue tallennusta.
	Looks.outfit = "tuulipuku"
	Looks.hat = ""
	Looks.boots = ""
	Saappaat.bag = ""
	Sfx.music_stop(0.3)  # valikon tunnari ei jää soimaan videon päälle
	get_tree().reload_current_scene()


## Uusi peli selaimessa ilman tallennusta: maailma rakentuu (tai on jo rakentunut) valikon takana uuden pelin alkuna
## (main.gd esirakennus), joten kenttää ei ladata uudelleen. Sivun oma video alkaa heti ja peittää loput rakennuksesta.
## Ilman sivun videota main.gd näyttää pelin oman videon, kun maailma on valmis.
func _aloita_rakennettu() -> void:
	Sfx.music_stop(0.1)  # tunnari ei jää soimaan videon päälle
	if Alkuvideo.sivulla():
		game.aloita_alkuvideo()
	kun_valmis(close)


# --- Tallennuspaikat ------------------------------------------------------------

static func slot_path(i: int) -> String:
	return "user://tallennus_%d.cfg" % i


func _any_slot() -> bool:
	for i in range(1, SLOTS_N + 1):
		if FileAccess.file_exists(slot_path(i)):
			return true
	return false


## Paikan kuvaus: pelipäivä, kellonaika pelissä ja tallennushetki (tyhjä = "tyhjä").
func _slot_info(i: int) -> String:
	var cfg := ConfigFile.new()
	if not FileAccess.file_exists(slot_path(i)) or cfg.load(slot_path(i)) != OK:
		return "Paikka %d: tyhjä" % i
	var mins := int(cfg.get_value("peli", "kello", 0.0))
	return "Paikka %d: Päivä %d, klo %02d:%02d  (%s)" % [i, int(cfg.get_value("peli", "paiva", 1)), mins / 60 % 24, mins % 60,
		String(cfg.get_value("tallennuspaikka", "aika", ""))]


## Tallennus- tai latausvalikko: viisi omaa paikkaa (tallennuksessa myös automaattitallennus).
func _slots(kind: String, from: String) -> void:
	_mode = from
	_clear()
	if kind == "save":
		_title("TALLENNA", "Valitse paikka. Automaattitallennus jatkuu omana paikkanaan.")
		_button("Automaattitallennus (Jatka peliä)", func() -> void:
			game._save_game()
			open_pause(true))
	else:
		_title("LATAA", "Ladattu peli jatkuu automaattitallennuksena.")
	for i in range(1, SLOTS_N + 1):
		var used := FileAccess.file_exists(slot_path(i))
		if kind == "save":
			_button(_slot_info(i), func() -> void:
				if used:
					_confirm_overwrite(i)
				else:
					_save_slot(i))
		elif used:
			_button(_slot_info(i), func() -> void: _load_slot(i))
	_button("Takaisin", func() -> void: _back(from))


func _confirm_overwrite(i: int) -> void:
	_clear()
	_title("KORVATAANKO?", _slot_info(i))
	_button("Kyllä, tallenna päälle", func() -> void: _save_slot(i))
	_button("Takaisin", func() -> void: _slots("save", "sub_pause"))


## Tallennus paikkaan: ensin automaattitallennus (sama sisältö kuin aina), sitten kopio paikkaan ja tallennushetki.
func _save_slot(i: int) -> void:
	game._save_game()
	var cfg := ConfigFile.new()
	cfg.load(SAVE_PATH)
	var t := Time.get_datetime_dict_from_system()
	cfg.set_value("tallennuspaikka", "aika", "%d.%d. klo %02d:%02d" % [t.day, t.month, t.hour, t.minute])
	cfg.save(slot_path(i))
	open_pause(true)


## Lataus: paikan tiedosto automaattitallennukseksi ja peli uudelleen siitä (kuten Jatka peliä).
func _load_slot(i: int) -> void:
	if Kokeilu.paalla() and Kokeilu.tiedosto_ulkona(slot_path(i)):
		_vanha_tallennus(slot_path(i))
		return
	_lataa_tavut(FileAccess.get_file_as_bytes(slot_path(i)))


func _lataa_tavut(bytes: PackedByteArray) -> void:
	if bytes.is_empty():
		return
	var f := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	f.store_buffer(bytes)
	f.close()
	kun_valmis(func() -> void:
		get_tree().paused = false
		game.get_script().skip_menu = true
		get_tree().reload_current_scene(), true)


# --- Kokeiluversio ja tallennuksen siirto (#526, kokeilu.gd) ------------------------------------------------------

## Selaimen kokeiluversio: pelaaja on lähdössä Paapelista. Peli on tauolla, ja "Jää Paapeliin" jatkaa siitä.
func open_lahto() -> void:
	_mode = "lahto"
	_show()
	_lataussivu("MATKA JATKUU", "Vaala, Kajaani ja retket ovat ladattavassa versiossa. Ota tallennus mukaan, niin jatkat tästä.",
		SAVE_PATH, "Jää Paapeliin", close)


## Tallennus, joka jatkuu Paapelin ulkopuolelta: selaimessa sitä ei voi jatkaa, mutta sen saa ladattuun peliin.
func _vanha_tallennus(polku: String) -> void:
	var from := "sub_pause" if _mode in ["pause", "sub_pause"] else "sub_main"
	_mode = from
	_lataussivu("PELI JATKUU MUUALLA", "Tallennuksesi on jo Paapelia pidemmällä, ja selaimessa on enää Paapeli.\nTallennus on tallessa: vie se ladattavaan versioon.",
		polku, "Takaisin", func() -> void: _back(from))


## Asennuspaketit (oma käyttöjärjestelmä ensin), tallennus tiedostona ja paluu.
func _lataussivu(otsikko: String, teksti: String, tallennus: String, paluu: String, cb: Callable) -> void:
	_clear()
	_title(otsikko, teksti)
	for p: Array in Kokeilu.paketit():
		_button("Lataa: %s" % p[1], Kokeilu.avaa_lataus.bind(p))
	if FileAccess.file_exists(tallennus):
		_button("Lataa tallennus", func() -> void: Kokeilu.lataa_tallennus(FileAccess.get_file_as_bytes(tallennus)))
		_box.add_child(_label("Ladatussa pelissä: päävalikko ja Tuo tallennus.", 16, Color(0.8, 0.8, 0.8)))
	_button(paluu, cb)


func _tuo_tallennus() -> void:
	var d := FileDialog.new()
	d.file_mode = FileDialog.FILE_MODE_OPEN_FILE
	d.access = FileDialog.ACCESS_FILESYSTEM
	d.use_native_dialog = true
	d.title = "Tuo tallennus"
	d.current_dir = OS.get_system_dir(OS.SYSTEM_DIR_DOWNLOADS)
	d.filters = PackedStringArray(["*.cfg ; Normipäivän tallennus"])
	d.file_selected.connect(func(polku: String) -> void:
		d.queue_free()
		tuo_tiedosto(polku))
	d.canceled.connect(d.queue_free)
	add_child(d)
	d.popup_centered(Vector2i(900, 560))


## Viallinen tai väärä tiedosto hylätään ennen kuin nykyiseen tallennukseen kosketaan.
func tuo_tiedosto(polku: String) -> void:
	_mode = "sub_main"
	var f := FileAccess.open(polku, FileAccess.READ)
	var tavut := f.get_buffer(mini(f.get_length(), Kokeilu.TUONTI_MAX + 1)) if f != null else PackedByteArray()
	var vika: String = Kokeilu.tuonti_vika(tavut)
	if vika == "" and not FileAccess.file_exists(SAVE_PATH):
		_lataa_tavut(tavut)
		return
	_clear()
	if vika != "":
		_title("EI ONNISTUNUT", vika + (" Nykyinen tallennus on ennallaan." if FileAccess.file_exists(SAVE_PATH) else ""))
	else:
		_title("KORVATAANKO?", "Tuotu tallennus korvaa nykyisen pelin (Jatka peliä). Omat tallennuspaikat säilyvät.")
		_button("Kyllä, jatka tuodusta tallennuksesta", func() -> void: _lataa_tavut(tavut))
	_button("Takaisin", open_main)


# --- Päivitystarkistus (#527, paivitys.gd) ------------------------------------------------------------------------

## Kerran, ennen ensimmäistä päävalikkoa (myös vanha pelaaja päivityksen jälkeen). Ennen vastausta ei oteta yhteyttä. Esc = Ei.
func _kysy_paivitykset() -> void:
	_mode = "lupa"
	_clear()
	_title("PÄIVITYKSET", "Tarkistetaanko päivitykset automaattisesti?")
	_box.add_child(_label("Peli hakee GitHubista enintään kerran vuorokaudessa tiedon uusimmasta versiosta.\n"
		+ "Se ei lähetä tietoja sinusta tai koneestasi. Valinnan voi vaihtaa asetuksista.", 16, Color(0.85, 0.85, 0.85)))
	_button("Kyllä", _paivitys_lupa.bind(true)).grab_focus.call_deferred()
	_button("Ei", _paivitys_lupa.bind(false))


func _paivitys_lupa(on: bool) -> void:
	Paivitys.muista({"update_asked": true, "update_auto": on})
	open_main()


## Päävalikko: oma versio kulmaan, uuden version ilmoitus sivuun ja automaattinen haku taustalle, jos sen aika on.
func _paivitykset_valikkoon() -> void:
	if not Paivitys.kaytossa():
		return
	var l := _label("Versio " + Paivitys.nimi(Paivitys.oma), 14, Color(0.85, 0.85, 0.85))
	l.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT, Control.PRESET_MODE_MINSIZE, 12)
	_root.add_child(l)
	var odottanut: Dictionary = Paivitys.kelpaa(Settings.get_v("update_found"))
	if not odottanut.is_empty():
		Paivitys.muista({"update_found": {}})  # näytetään kerran: seuraava ilmoitus tulee vasta seuraavasta hausta
		if odottanut.kanava == Paivitys.kanava() and odottanut.aika != int(Settings.get_v("update_skip")):
			Paivitys.ilmoitus = odottanut
	_uusi_versio_taulu()
	# Haku etenee ruutu kerrallaan, joten maailman rakentuessa valikon takana se odottaa (maailma_valmis avaa valikon uudelleen).
	if Paivitys.aika_tarkistaa() and (not lataa or odottaa_valintaa):
		_paivitys.tarkista(func(tila: String, v: Dictionary) -> void:
			if tila != "uusi" or v.aika == int(Settings.get_v("update_skip")):
				return
			if visible and _mode == "main":
				Paivitys.ilmoitus = v
				_uusi_versio_taulu()
			else:
				Paivitys.muista({"update_found": v}))  # ei koskaan kesken pelin: odottaa päävalikkoa


## Ilmoitus päävalikon vieressä: ei siirrä valikon nappeja hiiren alta eikä vie kohdistusta.
func _uusi_versio_taulu() -> void:
	if is_instance_valid(_uusi_taulu):
		_uusi_taulu.queue_free()
	var v: Dictionary = Paivitys.ilmoitus
	if not Paivitys.uudempi(v):  # myös päivitetty peli: vanha ilmoitus katoaa
		return
	_uusi_taulu = PanelContainer.new()
	_uusi_taulu.add_theme_stylebox_override("panel", _lankku(20.0))
	var b := VBoxContainer.new()
	b.add_theme_constant_override("separation", 8)
	_uusi_taulu.add_child(b)
	_root.add_child(_uusi_taulu)
	b.add_child(_label("Uusi versio saatavilla", 24, YELLOW))
	_versiotiedot(b, v, 300.0)
	_button("Lataa", Paivitys.avaa_lataus.bind(v), b)
	_button("Myöhemmin", _ilmoitus_pois, b)
	_button("Ohita tämä versio", func() -> void:
		Paivitys.muista({"update_skip": v.aika})
		_ilmoitus_pois(), b)
	_uusi_taulu.set_anchors_and_offsets_preset(Control.PRESET_CENTER_RIGHT, Control.PRESET_MODE_MINSIZE, 24)
	_uusi_taulu.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_uusi_taulu.grow_vertical = Control.GROW_DIRECTION_BOTH


func _ilmoitus_pois() -> void:
	Paivitys.ilmoitus = {}
	_uusi_versio_taulu()
	_eka_nappi()


func _versiotiedot(b: VBoxContainer, v: Dictionary, leveys: float) -> void:
	for t: String in ["Sinulla on: " + Paivitys.nimi(Paivitys.oma), "Uusi: " + Paivitys.nimi(v), v.muutokset]:
		if t != "":
			var l := _label(t, 16, Color.WHITE)
			l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			l.custom_minimum_size = Vector2(leveys, 0)
			b.add_child(l)


func _paivitys_valilehti(tabs: TabContainer, from: String) -> void:
	var p := _tab(tabs, "Päivitykset")
	_check(p, "Tarkista automaattisesti", "update_auto")
	_option(p, "Kanava", Paivitys.KANAVA_NIMET, Settings.get_v("update_channel"), func(i: int) -> void:
		# Uuden kanavan versio haetaan heti seuraavassa päävalikossa, eikä vanhan kanavan ilmoitus jää näkyviin.
		Paivitys.muista({"update_channel": i, "update_last": 0.0, "update_found": {}})
		Paivitys.ilmoitus = {})
	var nyt := Button.new()
	nyt.text = "Tarkista päivitykset nyt"
	nyt.custom_minimum_size = Vector2(0, 40)
	Tyyli.nappi(nyt, false, 12.0)
	_napin_aanet(nyt)
	nyt.pressed.connect(_tarkista_nyt.bind(from))
	p.add_child(nyt)
	var l := _label("Oma versio: %s\nStable on numeroitu versio, Latest jokainen muutos heti (voi olla rikki)." % Paivitys.nimi(Paivitys.oma),
		15, Color(0.8, 0.8, 0.8))
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	p.add_child(l)


## Käsin tehty tarkistus kertoo aina tuloksen, myös ohitetusta versiosta.
func _tarkista_nyt(from: String) -> void:
	_mode = from
	_clear()
	_title("PÄIVITYKSET", "Tarkistetaan…")
	_button("Takaisin", _settings.bind(from))
	var sivu := _box.get_instance_id()
	_paivitys.tarkista(func(tila: String, v: Dictionary) -> void:
		if visible and _box.get_instance_id() == sivu:  # muuten pelaaja on jo lähtenyt sivulta
			_paivitys_tulos(tila, v, from))


func _paivitys_tulos(tila: String, v: Dictionary, from: String) -> void:
	_clear()
	_title("PÄIVITYKSET", {"uusi": "Uusi versio saatavilla", "sama": "Sinulla on uusin versio",
		"tyhja": "Kanavalla ei ole vielä julkaistua versiota", "virhe": "Tarkistus ei onnistunut"}[tila])
	if tila == "uusi":
		_versiotiedot(_box, v, 480.0)
		_button("Lataa", Paivitys.avaa_lataus.bind(v))
	elif tila == "virhe":
		_box.add_child(_label("Tarkista verkkoyhteys ja yritä myöhemmin uudelleen.", 16, Color.WHITE))
	else:
		_box.add_child(_label(Paivitys.nimi(Paivitys.oma), 16, Color.WHITE))
	_button("Takaisin", _settings.bind(from))
	_eka_nappi()


func _credits(from: String) -> void:
	_mode = from
	_clear()
	_title("TEKIJÄT", "")
	for t in ["Normipäivä Vaalassa – tehty Godot 4 -pelimoottorilla", "Kartta: Neittävä, Vaala ja Kajaani",
			"© OpenStreetMap-tekijät (ODbL), Maanmittauslaitos (CC BY 4.0)",
			"Hahmot ja animaatiot: Quaternius (CC0)", "Äänet: OpenGameArt ja Kenney (CC0)",
			"Kiitos Santulle, Pirjolle ja Pekalle"]:
		_box.add_child(_label(t, 18, Color.WHITE))
	_button("Takaisin", func() -> void: _back(from))


func _settings(from: String) -> void:
	_mode = from
	_clear()
	Syote.odottaa = Callable()
	_title("ASETUKSET", "")
	var tabs := TabContainer.new()
	_tabs = tabs
	tabs.custom_minimum_size = Vector2(560, 380)
	_box.add_child(tabs)
	var g := _tab(tabs, "Grafiikka")
	var weak := Button.new()
	weak.text = "Heikko kone: valitse kevyimmät asetukset"
	weak.tooltip_text = "Erittäin matala laatu, renderöintiskaala 70 % ja lyhyt näkyvyysetäisyys."
	weak.custom_minimum_size = Vector2(0, 40)
	Tyyli.nappi(weak, false, 12.0)
	_napin_aanet(weak)
	weak.pressed.connect(func() -> void:
		Settings.set_v("quality", 0)
		Settings.set_v("render_scale", 0.7)
		Settings.set_v("view_distance", 0)
		_settings(from))
	g.add_child(weak)
	var laatu_note := _label("", 14, Color(0.8, 0.8, 0.8))
	var laatu_vaihtui := func(i: int) -> void:
		laatu_note.text = Settings.laatu_huomautus(i)
		laatu_note.visible = laatu_note.text != ""
	_option(g, "Laatu", Settings.QUALITY, Settings.get_v("quality"), func(i: int) -> void:
		Settings.set_v("quality", i)
		laatu_vaihtui.call(i))
	laatu_vaihtui.call(Settings.get_v("quality"))
	laatu_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	g.add_child(laatu_note)
	_check(g, "Koko näyttö", "fullscreen")
	_check(g, "Pystytahdistus (V-Sync)", "vsync")
	_slider(g, "Renderöintiskaala", "render_scale", 0.5, 1.0, 0.05, "%d %%", 100.0)
	_option(g, "Näkyvyysetäisyys (lyhyt keventää)", Settings.VIEW_NAMES, Settings.get_v("view_distance"),
		func(i: int) -> void: Settings.set_v("view_distance", i))
	_slider(g, "Näkökenttä (FOV)", "fov", 55.0, 95.0, 1.0, "%d°", 1.0)
	_check(g, "Näytä FPS", "show_fps")
	_check(g, "Näytä opasteet (paikkojen ja hahmojen nimet)", "show_guides")
	var note := _label("", 14, Color(0.8, 0.8, 0.8))
	var note_text := func() -> String:
		return "Käytössä nyt: %s. Vaihtuu, kun peli käynnistetään uudelleen." % Settings.RENDERERS[Settings.renderer_current()]
	_option(g, "Grafiikkamoottori", Settings.RENDERERS, Settings.renderer_saved(), func(i: int) -> void:
		Settings.set_renderer(i)
		note.text = note_text.call() if i != Settings.renderer_current() else "")
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	g.add_child(note)
	var a := _tab(tabs, "Ääni")
	_slider(a, "Kokonaisvoimakkuus", "vol_master", 0.0, 1.0, 0.05, "%d %%", 100.0)
	_slider(a, "Tehosteet", "vol_sfx", 0.0, 1.0, 0.05, "%d %%", 100.0)
	_slider(a, "Ympäristö", "vol_ambience", 0.0, 1.0, 0.05, "%d %%", 100.0)
	_slider(a, "Musiikki", "vol_music", 0.0, 1.0, 0.05, "%d %%", 100.0)
	var c := _vieriva(_tab(tabs, "Ohjaus"))
	_otsikko(c, "Hiiri")
	_slider(c, "Herkkyys: 3. persoona", "mouse_sens", 0.3, 3.0, 0.1, "%.1f", 1.0)
	_slider(c, "Herkkyys: 1. persoona ja tähtäys", "mouse_sens_fps", 0.3, 3.0, 0.1, "%.1f", 1.0)
	_check(c, "Käänteinen pystyakseli", "invert_y")
	_check(c, "Hiiri kääntää kameraa", "mouse_look")
	_otsikko(c, "Jalan")
	_option(c, "Kävely", Settings.KAVELY, Settings.get_v("walk_mode"), func(i: int) -> void: Settings.set_v("walk_mode", i))
	_option(c, "Juoksu", Settings.JUOKSU, int(Settings.get_v("run_toggle")), func(i: int) -> void: Settings.set_v("run_toggle", i == 1))
	_check(c, "Kamera palaa taakse kävellessä", "auto_recenter_walk")
	_check(c, "Sisätiloissa hiiri kääntää hahmoa", "mouse_steer_indoor")
	_otsikko(c, "Ajoneuvot")
	_option(c, "Hiiri ajossa", Settings.HIIRI_AJOSSA, int(Settings.get_v("mouse_drive")), func(i: int) -> void: Settings.set_v("mouse_drive", i == 1))
	_check(c, "Kamera palaa taakse ajossa", "auto_recenter")
	_otsikko(c, "Peli")
	_check(c, "Tauko, kun ikkuna vaihtuu", "pause_focus")
	for h in c.get_children():  # säätimet samaan sarakkeeseen pisimmän nimen mukaan
		if h is HBoxContainer:
			(h.get_child(0) as Label).custom_minimum_size.x = 290.0
	_keys_tab(tabs)
	_pad_tab(tabs)
	if Paivitys.kaytossa():
		_paivitys_valilehti(tabs, from)
	_button("Takaisin", func() -> void: _back(from))


## Näppäimet-välilehti: jokaisella toiminnolla kaksi paikkaa; napsautus odottaa uutta näppäintä.
func _keys_tab(tabs: TabContainer) -> void:
	var k := _tab(tabs, "Näppäimet")
	_capture = {}
	_key_buttons.clear()
	_key_note = _label("Napsauta paikkaa ja paina uutta näppäintä tai hiiren nappia. Esc peruu, oikea klikkaus tyhjentää. "
		+ "Sama näppäin voi olla vain yhdessä kohdassa (paitsi kävelyssä ja ajossa tai kopterissa). Hiiren napit toimivat, kun hiiri on lukittu peliin.", 15,
		Color(0.85, 0.85, 0.85))
	_key_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_key_note.custom_minimum_size = Vector2(520, 0)
	k.add_child(_key_note)
	var sc := ScrollContainer.new()
	sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sc.follow_focus = true  # nuolilla selattu näppäin vierii näkyviin
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	k.add_child(sc)
	var list := VBoxContainer.new()
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sc.add_child(list)
	for r in Settings.KEY_ROWS.size():
		var h := _row(list, Settings.KEY_ROWS[r][1])
		(h.get_child(0) as Label).custom_minimum_size = Vector2(210, 0)
		for slot in Settings.SLOTS:
			var b := Button.new()
			b.custom_minimum_size = Vector2(120, 30)
			b.clip_text = true
			_key_style(b)
			_napin_aanet(b)
			b.pressed.connect(func() -> void:
				_capture = {"row": r, "slot": slot}
				_key_note.text = "Paina uutta näppäintä tai hiiren nappia kohtaan %s… (Esc peruu)" % Settings.KEY_ROWS[r][1]
				_refresh_keys())
			b.gui_input.connect(func(ev: InputEvent) -> void:
				if _capture.is_empty() and ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_RIGHT:
					Settings.bind_key(r, slot, 0)
					_key_note.text = "%s: paikka tyhjennetty." % Settings.KEY_ROWS[r][1]
					_refresh_keys())
			h.add_child(b)
			_key_buttons.append([r, slot, b])
	var reset := Button.new()
	reset.text = "Palauta oletusnäppäimet"
	reset.custom_minimum_size = Vector2(0, 34)
	_key_style(reset)
	_napin_aanet(reset)
	reset.pressed.connect(func() -> void:
		Settings.reset_keys()
		_capture = {}
		_key_note.text = "Oletusnäppäimet palautettu."
		_refresh_keys())
	k.add_child(reset)
	_refresh_keys()


## Asetusten edellinen (-1) tai seuraava (1) välilehti: ohjaimen olkanapit (syote.gd).
func valilehti(d: int) -> void:
	if is_instance_valid(_tabs) and _tabs.is_inside_tree():
		_tabs.current_tab = posmod(_tabs.current_tab + d, _tabs.get_tab_count())
		_tabs.get_tab_bar().grab_focus()
		Sfx.nappi("liike")


## Peliohjain-välilehti: jokaisella roolilla on yksi nappi (syote.gd ROOLIT). Napsautus odottaa ohjaimen nappia, ja vaihto vaihtaa kaksi
## nappia keskenään, joten mikään toiminto ei jää ilman nappia.
func _pad_tab(tabs: TabContainer) -> void:
	var k := _tab(tabs, "Peliohjain")
	_pad_buttons.clear()
	_pad_note = _label("", 15, Color(0.85, 0.85, 0.85))
	_pad_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_pad_note.custom_minimum_size = Vector2(520, 0)
	k.add_child(_pad_note)
	_slider(k, "Oikean tatin herkkyys", "pad_sens", 0.3, 3.0, 0.1, "%.1f", 1.0)
	var list := _vieriva(k)
	for r: Array in Syote.ROOLIT:
		var h := _row(list, r[1])
		(h.get_child(0) as Label).custom_minimum_size = Vector2(350, 0)
		var b := Button.new()
		b.custom_minimum_size = Vector2(130, 30)
		_key_style(b)
		_napin_aanet(b)
		b.pressed.connect(func() -> void:
			_pad_note.text = "Paina ohjaimen nappia kohtaan %s… (jokin näppäin peruu)" % r[1]
			b.text = "…"
			Syote.odottaa = func(koodi: int) -> void:
				var vaihtui: String = Syote.aseta(r[0], koodi)
				_pad_note.text = "%s: %s%s" % [r[1], Syote.napin_tunnus(koodi), "  (vaihtui kohdan %s kanssa)" % vaihtui if vaihtui != "" else ""]
				_refresh_pad())
		h.add_child(b)
		_pad_buttons.append([r[0], b])
	var reset := Button.new()
	reset.text = "Palauta ohjaimen oletusnapit"
	reset.custom_minimum_size = Vector2(0, 34)
	_key_style(reset)
	_napin_aanet(reset)
	reset.pressed.connect(func() -> void:
		Settings.set_v("pad", {})
		_pad_note.text = "Oletusnapit palautettu."
		_refresh_pad())
	k.add_child(reset)
	_pad_note.text = "Vasen tatti liikuttaa ja oikea kääntää kameraa tai tähtää. Napsauta nappia ja paina uutta nappia ohjaimesta." \
		+ ("" if not Input.get_connected_joypads().is_empty() else " Ohjainta ei ole kytketty.")
	_refresh_pad()


func _refresh_pad() -> void:
	for p: Array in _pad_buttons:
		if is_instance_valid(p[1]):
			(p[1] as Button).text = Syote.napin_tunnus(Syote.nappi(p[0])).replace("+", "Risti ")


## Näppäinnappi näyttää näppäimeltä: tumma laatikko reunuksella, hover oranssi.
func _key_style(b: Button) -> void:
	for st in ["normal", "hover", "pressed", "focus"]:
		var sb := StyleBoxFlat.new()
		sb.bg_color = {"normal": Color(0.16, 0.15, 0.18), "hover": Color(0.85, 0.35, 0.05), "pressed": Color(1.0, 0.45, 0.1), "focus": Color(1, 1, 1, 0.0)}[st]
		sb.border_color = YELLOW if st == "focus" else Color(0.5, 0.45, 0.4)
		sb.set_border_width_all(2)
		sb.border_width_bottom = 4
		sb.set_corner_radius_all(5)
		sb.content_margin_left = 10
		sb.content_margin_right = 10
		b.add_theme_stylebox_override(st, sb)


func _refresh_keys() -> void:
	for kb in _key_buttons:
		var b: Button = kb[2]
		var waiting: bool = not _capture.is_empty() and _capture.row == kb[0] and _capture.slot == kb[1]
		b.text = "…" if waiting else Settings.key_name(Settings.keys_of(kb[0])[kb[1]])
		b.modulate = YELLOW if waiting else Color.WHITE


# --- Rakennuspalikat ------------------------------------------------------------

func _show() -> void:
	visible = true
	layer = 99 if lataa else 40  # ennakkovalikko peittää myös rakentuvan HUDin
	get_tree().paused = not lataa  # ennakkovalikon takana lataus jatkuu
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_clear()


func _clear() -> void:
	_capture = {}
	_sivu_ms = Time.get_ticks_msec()
	for ch in _root.get_children():
		ch.queue_free()
	var dim := ColorRect.new()
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0, 0, 0, 0.35 if _mode in ["main", "sub_main", "lupa"] else 0.55)
	if lataa:
		dim.color = Color(0.05, 0.06, 0.08)  # maailma rakentuu takana: peittävä tausta kuten latausruudussa
	_root.add_child(dim)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.add_child(center)
	_panel = PanelContainer.new()
	_panel.add_theme_stylebox_override("panel", _lankku(40.0))
	center.add_child(_panel)
	_box = VBoxContainer.new()
	_box.add_theme_constant_override("separation", 12)
	_box.alignment = BoxContainer.ALIGNMENT_CENTER
	_panel.add_child(_box)


func _lankku(sivu: float) -> StyleBox:
	var sb := Tyyli.Taulu.new(false)
	sb.vari = Color(0.24, 0.15, 0.09)  # tervattu lankku
	sb.content_margin_left = sivu
	sb.content_margin_right = sivu
	sb.content_margin_top = sivu * 0.65
	sb.content_margin_bottom = sivu * 0.65
	return sb


func _title(text: String, sub: String) -> void:
	var t := _label(text, 64, YELLOW)
	var f := SystemFont.new()
	f.font_names = PackedStringArray(["Impact", "Arial Black", "Helvetica Neue"])
	f.font_weight = 900
	t.add_theme_font_override("font", f)
	t.add_theme_constant_override("outline_size", 12)
	_box.add_child(t)
	if sub != "":
		_box.add_child(_label(sub, 20, Color.WHITE))


func _label(text: String, size: int, col: Color) -> Label:
	var l := Label.new()
	l.text = text
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", col)
	l.add_theme_color_override("font_outline_color", Color.BLACK)
	l.add_theme_constant_override("outline_size", 6)
	return l


## Nappi valikon laatikkoon tai sivutauluun (pienempi, ei vie kohdistusta).
func _button(text: String, cb: Callable, taulu: VBoxContainer = null) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(360, 46) if taulu == null else Vector2(300, 38)
	b.add_theme_font_size_override("font_size", 24 if taulu == null else 19)
	Tyyli.nappi(b, true, 60.0 if taulu == null else 44.0)
	_napin_aanet(b)
	b.pressed.connect(cb)
	(_box if taulu == null else taulu).add_child(b)
	b.mouse_entered.connect(b.grab_focus)  # yksi valinta kerrallaan: hiiri siirtää saman korostuksen
	if taulu == null and _box.get_child_count() <= 3:
		b.call_deferred("grab_focus")
	return b


func _eka_nappi() -> void:
	for c in _box.find_children("*", "Button", true, false):
		if (c as Button).is_visible_in_tree() and (c as Button).focus_mode == Control.FOCUS_ALL:
			(c as Button).grab_focus()
			return


## Kohdistimen ja valinnan ääni. Ennen painikkeen omaa toimintoa: toiminto voi vaihtaa koko valikon.
func _napin_aanet(b: BaseButton) -> void:
	b.mouse_entered.connect(Sfx.nappi.bind("liike"))
	b.focus_entered.connect(Sfx.nappi.bind("liike"))
	b.pressed.connect(Sfx.nappi.bind("valinta"))


func _tab(tabs: TabContainer, name: String) -> VBoxContainer:
	var m := MarginContainer.new()
	m.name = name
	for side in ["left", "right", "top", "bottom"]:
		m.add_theme_constant_override("margin_" + side, 16)
	tabs.add_child(m)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	m.add_child(v)
	return v


## Vierivä lista välilehdelle, jossa on paljon rivejä.
func _vieriva(valilehti: VBoxContainer) -> VBoxContainer:
	var sc := ScrollContainer.new()
	sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sc.follow_focus = true
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	valilehti.add_child(sc)
	var v := VBoxContainer.new()
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.add_theme_constant_override("separation", 10)
	sc.add_child(v)
	return v


func _row(parent: Control, text: String) -> HBoxContainer:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 14)
	var l := _label(text, 18, Color.WHITE)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	l.custom_minimum_size = Vector2(250, 0)
	h.add_child(l)
	parent.add_child(h)
	return h


func _otsikko(parent: Control, text: String) -> void:
	parent.add_child(_label(text, 16, YELLOW))


func _check(parent: Control, text: String, key: String) -> void:
	var h := _row(parent, text)
	var c := CheckButton.new()
	c.button_pressed = Settings.get_v(key)
	_napin_aanet(c)
	c.toggled.connect(func(on: bool) -> void: Settings.set_v(key, on))
	h.add_child(c)


func _option(parent: Control, text: String, items: Array, sel: int, cb: Callable) -> void:
	var h := _row(parent, text)
	var o := OptionButton.new()
	for it in items:
		o.add_item(it)
	o.selected = sel
	_napin_aanet(o)
	o.item_selected.connect(cb)
	o.item_selected.connect(func(_i: int) -> void: Sfx.nappi("valinta"))
	o.custom_minimum_size = Vector2(200, 0)
	h.add_child(o)


func _slider(parent: Control, text: String, key: String, lo: float, hi: float, step: float, fmt: String, mul: float) -> void:
	var h := _row(parent, text)
	var s := HSlider.new()
	s.min_value = lo
	s.max_value = hi
	s.step = step
	s.value = Settings.get_v(key)
	s.custom_minimum_size = Vector2(200, 24)
	h.add_child(s)
	var v := _label(fmt % (s.value * mul), 18, YELLOW)
	v.custom_minimum_size = Vector2(70, 0)
	h.add_child(v)
	s.value_changed.connect(func(x: float) -> void:
		Sfx.nappi("liike")
		v.text = fmt % (x * mul)
		Settings.set_v(key, x))
