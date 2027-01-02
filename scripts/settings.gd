extends Node
## Asetukset, autoload "Settings": tallentuu user://settings.cfg. Yleiset asetukset (ikkuna, v-sync,
## äänet, renderöintiskaala) otetaan käyttöön täällä; pelikohtaiset (laatu, FOV) signaalilla.

signal changed

const PATH := "user://settings.cfg"
const QUALITY := ["Erittäin matala", "Matala", "Keski", "Korkea"]
## Näkyvyysetäisyys (m): kameran kaukoraja ja usva. Lyhyt etäisyys karsii kaukaisen maiseman piirtämisen kokonaan
## (maasto, talot, puut), mikä keventää eniten heikoilla näytönohjaimilla; usva peittää rajan.
const VIEW_NAMES := ["Lyhyt (200 m)", "Keski (350 m)", "Pitkä (550 m)", "Täysi (900 m)"]
const VIEW_DIST := [200.0, 350.0, 550.0, 900.0]
## Grafiikkamoottori valitaan ennen kuin skriptit ajetaan, joten se tallennetaan user://override.cfg:hen
## (project.godot: application/config/project_settings_override) ja vaihtuu uudelleenkäynnistyksessä.
const OVERRIDE := "user://override.cfg"
const RENDERERS := ["Paras (Forward+)", "Yhteensopiva (OpenGL)"]
const RENDER_METHODS := ["forward_plus", "gl_compatibility"]
## Vaihdettavat näppäimet: [toiminnot, nimi, oletusnäppäimet (enintään 2)]. Hyppy ja jarru ovat samassa näppäimessä
## (jalan hyppy, pyörällä jarru). Yksi näppäin voi olla vain yhdessä kohdassa: uusi sijoitus poistaa vanhan.
## Kolmas paikka on hiiren nappi (MOUSE_BASE + nappi): suositellut oletukset vasen = toiminto, oikea = hyppy/jarru,
## rullan painallus = pyörä, sivunapit = kartta ja reppu. Hiiren napit toimivat vain, kun hiiri on lukittu peliin
## eikä minipeli käytä hiirtä (_input), jotta valikoiden ja minipelien klikkaukset eivät laukaise toimintoja.
const MOUSE_BASE := 1 << 30
const SLOTS := 3
const KEY_ROWS := [
	[["forward"], "Eteen", [KEY_W, KEY_UP, 0]],
	[["back"], "Taakse", [KEY_S, KEY_DOWN, 0]],
	[["left"], "Vasemmalle", [KEY_A, KEY_LEFT, 0]],
	[["right"], "Oikealle", [KEY_D, KEY_RIGHT, 0]],
	[["sprint"], "Juoksu / spurtti", [KEY_SHIFT, 0, 0]],
	[["hop"], "Hyppy (jalan)", [KEY_SPACE, 0, 0]],
	[["jump", "brake"], "Jarru, minipelien lisätoiminto", [KEY_SPACE, 0, MOUSE_BASE + MOUSE_BUTTON_RIGHT]],
	[["interact"], "Toiminto", [KEY_E, 0, MOUSE_BASE + MOUSE_BUTTON_LEFT]],
	[["mount"], "Kyytiin / pois, minipelin lopetus", [KEY_F, 0, MOUSE_BASE + MOUSE_BUTTON_MIDDLE]],
	[["eat"], "Syö", [KEY_T, 0, 0]],
	[["bell"], "Soittokello / kello", [KEY_Q, 0, 0]],
	[["map"], "Kartta", [KEY_M, 0, MOUSE_BASE + MOUSE_BUTTON_XBUTTON1]],
	[["wheel"], "Valintapyörä (napautus: reppu)", [KEY_TAB, 0, 0]],
	[["inventory"], "Reppu (vihkon reppusivu)", [KEY_I, 0, MOUSE_BASE + MOUSE_BUTTON_XBUTTON2]],
	[["journal"], "Päiväkirja (vihkon tarinasivu)", [KEY_O, 0, 0]],
	[["advice"], "Vinkki: mitä seuraavaksi", [KEY_R, 0, 0]],
	[["guide"], "Matkaopas", [KEY_B, 0, 0]],
	[["camera"], "Kamera (FPS / 3. persoona)", [KEY_V, 0, 0]],
	[["look_behind"], "Katso taakse (pidä pohjassa)", [KEY_C, 0, 0]],
	[["steer_hold"], "Hiiriohjaus ajossa (pidä pohjassa)", [KEY_X, 0, 0]],
	[["headphones"], "Walkman: soita / seis", [KEY_H, 0, 0]],
	[["next_song"], "Walkman: seuraava kasetti", [KEY_N, 0, 0]],
	[["phone"], "Puhelin: soita / tauko", [KEY_P, 0, 0]],
	[["phone_volume"], "Puhelin: voimakkuus", [KEY_U, 0, 0]],
	[["punch"], "Tappelu: lyönti", [KEY_J, 0, 0]],
	[["kick"], "Tappelu: potku", [KEY_K, 0, 0]],
	[["special"], "Tappelu: erikoisisku", [KEY_L, 0, 0]],
	[["time_fast"], "Kello: kiihdytys päälle / pois", [KEY_G, 0, 0]],
	[["drone_down"], "RC-helikopteri: alas", [KEY_C, KEY_CTRL, 0]],
	[["drone_home"], "RC-helikopteri: Santtu lentää kotiin", [KEY_H, 0, 0]],
	[["drone_photo"], "RC-helikopteri: kuva", [KEY_P, KEY_ENTER, 0]],
	[["scroll_up"], "Rulla ylös: lisää, suurenna", [KEY_X, 0, 0]],
	[["scroll_down"], "Rulla alas: vähennä, pienennä", [KEY_Z, 0, 0]],
	[["num1"], "Vihkon sivu 1, hedelmäpelin lukko 1", [KEY_1, 0, 0]],
	[["num2"], "Vihkon sivu 2, hedelmäpelin lukko 2", [KEY_2, 0, 0]],
	[["num3"], "Vihkon sivu 3, hedelmäpelin lukko 3", [KEY_3, 0, 0]],
	[["num4"], "Vihkon sivu 4", [KEY_4, 0, 0]],
	[["num5"], "Vihkon sivu 5", [KEY_5, 0, 0]],
	[["num6"], "Vihkon sivu 6", [KEY_6, 0, 0]],
	[["num7"], "Vihkon sivu 7", [KEY_7, 0, 0]],
	[["pause"], "Tauko, ikkunan sulkeminen", [KEY_ESCAPE, 0, 0]],
]
## Rivit, joilla saa olla sama näppäin, koska niitä ei käytetä samaan aikaan (kävely ja ajo, kävely ja RC-helikopteri, ajo ja rulla).
const SAMA_SALLITTU := [["hop", "jump"], ["headphones", "drone_home"], ["phone", "drone_photo"], ["look_behind", "drone_down"],
	["steer_hold", "scroll_up"], ["steer_hold", "scroll_down"]]
const MOUSE_NAMES := {MOUSE_BUTTON_LEFT: "Hiiri vasen", MOUSE_BUTTON_RIGHT: "Hiiri oikea", MOUSE_BUTTON_MIDDLE: "Rullan painallus",
	MOUSE_BUTTON_WHEEL_UP: "Rulla ylös", MOUSE_BUTTON_WHEEL_DOWN: "Rulla alas", MOUSE_BUTTON_XBUTTON1: "Hiiri sivu 1",
	MOUSE_BUTTON_XBUTTON2: "Hiiri sivu 2"}
## Ohjeteksteissä oletuskirjain hakasulkeissa ([E]) vaihtuu käyttäjän valitsemaan näppäimeen.
const HINT_KEYS := {"E": "interact", "F": "mount", "T": "eat", "Q": "bell", "M": "map", "I": "inventory", "O": "journal", "B": "guide", "V": "camera", "R": "advice",
	"J": "punch", "H": "headphones", "N": "next_song", "P": "phone", "U": "phone_volume"}
const KEY_NAMES := {KEY_SPACE: "Välilyönti", KEY_UP: "Nuoli ylös", KEY_DOWN: "Nuoli alas", KEY_LEFT: "Nuoli vas.",
	KEY_RIGHT: "Nuoli oik.", KEY_SHIFT: "Shift", KEY_CTRL: "Ctrl", KEY_ALT: "Alt", KEY_TAB: "Tab", KEY_ENTER: "Enter",
	KEY_BACKSPACE: "Askelpalautin", KEY_CAPSLOCK: "Caps Lock", KEY_ESCAPE: "Esc"}

var values := {
	"fullscreen": false,
	"vsync": true,
	"quality": 3,  # 0 erittäin matala (ei auringon varjoja), 1 matala, 2 keski, 3 korkea
	"render_scale": 1.0,
	"view_distance": 3,  # VIEW_NAMES-indeksi
	"fov": 70.0,
	"show_fps": false,
	"show_guides": false,  # leijuvat paikkojen ja hahmojen nimet (B.guide)
	"vol_master": 0.9,
	"vol_sfx": 0.9,
	"vol_ambience": 0.8,
	"vol_music": 0.8,
	# Liikkuminen ja hiiri (cam_ctl.gd), valinnat kuten GTA V:ssä ja Red Dead Redemption 2:ssa:
	"mouse_sens": 1.0,  # kolmas persoona
	"mouse_sens_fps": 1.0,  # FPS-näkymä ja minipelien tähtäys
	"invert_y": false,
	"mouse_look": true,
	"walk_mode": 0,  # KAVELY: 0 kameran suuntaan, 1 hahmon suuntaan (A/D kääntää), 2 hiiri kääntää hahmoa
	"run_toggle": false,  # juoksu: näppäin pohjassa tai yhdellä painalluksella päälle ja pois
	"auto_recenter_walk": true,
	"mouse_drive": false,  # hiiri ajossa: false = kiertää kameraa, true = ohjaa ajoneuvoa
	"auto_recenter": true,  # kamera palaa taakse ajossa
	"opittu": {},  # toiminto -> käyttökerrat (enintään OSAA_KERTAA): näppäinrivi neuvoo vain uudet (main.gd _help_text)
	"pause_focus": true,  # peli tauolle, kun ikkuna vaihtuu (syote.gd)
	"pad": {},  # peliohjaimen roolit: rooli -> nappi, vain oletuksesta poikkeavat (syote.gd ROOLIT)
	"pad_sens": 1.0,
	"mouse_steer_indoor": false,  # sisätiloissa hiiri kääntää hahmoa (muuten W/A/S/D ruudun suuntiin, kursori vapaana)
	# Päivitystarkistus (paivitys.gd, #527):
	"update_asked": false,  # lupa kysytty päävalikossa (kerran)
	"update_auto": false,
	"update_channel": 0,  # paivitys.gd KANAVAT: 0 Stable, 1 Latest
	"update_last": 0.0,  # edellinen haku (Unix-aika)
	"update_skip": 0,  # ohitettu versio (sen aika)
	"update_found": {},  # kesken pelin löytynyt versio odottaa päävalikkoa
	"keys": {},  # vaihdetut näppäimet: KEY_ROWS-rivin ensimmäinen toiminto -> [näppäin1, näppäin2, hiiri] (0 = ei mitään)
}
const KAVELY := ["Kameran suuntaan", "Hahmon suuntaan (A/D kääntää)", "Hiiri kääntää hahmoa"]
const JUOKSU := ["Näppäin pohjassa", "Yksi painallus"]
const HIIRI_AJOSSA := ["Kiertää kameraa", "Ohjaa ajoneuvoa"]
var _hint_re := RegEx.create_from_string(r"\[(Shift\+)?([A-Z])\]")
## Tosi, jos tämä käynnistys tallensi yhteensopivan grafiikan pysyväksi (Windowsin varakäynnistin).
var renderer_auto_saved := false
var _nappiversio := 0  # kasvaa, kun näppäimiä vaihdetaan (nappien_tila)
var latauksen_laatu := -1  # selain: varjot ja tehosteet valitaan tämän mukaan (main.gd _selaimen_laatu), muualla -1


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for bus in ["SFX", "Ambience", "Music", "Palaute"]:  # Palaute = audio.gd palaute(), voimakkuus kuten SFX
		if AudioServer.get_bus_index(bus) < 0:
			AudioServer.add_bus()
			var i := AudioServer.bus_count - 1
			AudioServer.set_bus_name(i, bus)
			AudioServer.set_bus_send(i, "Master")
			if bus == "Music":
				AudioServer.add_bus_effect(i, _vaisto())
	var cfg := ConfigFile.new()
	if cfg.load(PATH) != OK and (OS.has_feature("web") or renderer_current() == 1):
		# Ensimmäinen käynnistys selaimessa tai yhteensopivuusmoottorilla (vanhat koneet): kevyet oletukset, jotka
		# pelaaja voi nostaa asetuksista. Selain ajaa pelin yhdellä säikeellä ja WebGL:llä.
		values.quality = 1
		values.view_distance = 1
		values.render_scale = 0.8
	elif cfg.get_sections().size() > 0:
		for k in values:
			values[k] = cfg.get_value("settings", k, values[k])
		# Vanha kolmiportainen laatu (0 matala – 2 korkea): siirretään asteikolle, jonka alussa on erittäin matala.
		if cfg.has_section_key("settings", "quality") and not cfg.has_section_key("settings", "quality_levels"):
			values.quality = mini(values.quality + 1, QUALITY.size() - 1)
		_siirra_liikkuminen(cfg)
	# Windowsin varakäynnistin (Normipaiva (yhteensopiva).bat) käynnistää OpenGL:llä: muistetaan valinta,
	# jotta jatkossa myös pelkkä Normipaiva.exe toimii koneilla, joilla Vulkan kaatuu.
	if OS.get_name() == "Windows" and renderer_current() == 1 and renderer_saved() != 1:
		set_renderer(1)
		renderer_auto_saved = true
	_siirra_tab()
	_siirra_uudet()
	_siirra_lisarivit()
	apply()
	apply_keys()


## Musiikki väistyy palauteäänen (jinglen) ajaksi (voitto n. 7 dB, onnistuminen 5, virhe 3): molemmat ovat
## sävelmiä, eri tempossa. Mitattu; Godotin kompressorin vaimennus on noin kaksi kertaa suhdeluvun mukainen.
func _vaisto() -> AudioEffectCompressor:
	var c := AudioEffectCompressor.new()
	c.sidechain = "Palaute"
	c.threshold = -24.0
	c.ratio = 1.5
	c.attack_us = 2000.0
	c.release_ms = 700.0
	return c


## Käytössä oleva grafiikkamoottori (RENDERERS-indeksi).
func renderer_current() -> int:
	return 1 if RenderingServer.get_current_rendering_method() == "gl_compatibility" else 0


## Seuraavalla käynnistyksellä käytettävä grafiikkamoottori.
func renderer_saved() -> int:
	var cfg := ConfigFile.new()
	if cfg.load(OVERRIDE) != OK:
		return 0
	return maxi(0, RENDER_METHODS.find(cfg.get_value("rendering", "renderer/rendering_method", "forward_plus")))


func set_renderer(i: int) -> void:
	var cfg := ConfigFile.new()
	cfg.load(OVERRIDE)
	cfg.set_value("rendering", "renderer/rendering_method", RENDER_METHODS[i])
	cfg.save(OVERRIDE)


func get_v(key: String) -> Variant:
	return values[key]


func set_v(key: String, v: Variant) -> void:
	values[key] = v
	apply()
	save()


## Näppäimen käyttö kirjataan kolme kertaa; sen jälkeen pelaaja osaa sen, eikä sitä enää neuvota ruudulla.
const OSAA_KERTAA := 3


func opi(toiminto: String) -> void:
	var n: int = values.opittu.get(toiminto, 0)
	if n < OSAA_KERTAA:
		values.opittu[toiminto] = n + 1
		save()


func osaa(toiminto: String) -> bool:
	return int(values.opittu.get(toiminto, 0)) >= OSAA_KERTAA


func save() -> void:
	var cfg := ConfigFile.new()
	for k in values:
		cfg.set_value("settings", k, values[k])
	cfg.set_value("settings", "quality_levels", QUALITY.size())
	cfg.save(PATH)


## Ennen valintapyörää vaihdetut näppäimet: Tab oli repun toinen näppäin, ja se siirtyy pyörälle (napautus avaa repun kuten
## ennenkin). Jos pelaaja on antanut Tabin muulle toiminnolle, se jää sille ja pyörä on ilman näppäintä, kunnes sille valitaan.
func _siirra_tab() -> void:
	var k: Dictionary = values.keys
	if k.is_empty() or k.has("wheel"):
		return
	var vapaa := true
	for t: String in k:
		var rivi: Array = (k[t] as Array).duplicate()
		for i in rivi.size():
			if int(rivi[i]) == KEY_TAB:
				if t == "inventory":
					rivi[i] = 0
				else:
					vapaa = false
		k[t] = rivi
	k["wheel"] = [KEY_TAB if vapaa else 0, 0, 0]


## Ennen kävelytapoja (1/2027) tallennetut asetukset: "hiiri ohjaa kulkusuuntaa" jää päälle sekä kävelyyn että ajoon, ja uudet
## säätimet alkavat vanhojen arvoista.
func _siirra_liikkuminen(cfg: ConfigFile) -> void:
	if cfg.has_section_key("settings", "walk_mode"):
		return
	if cfg.get_value("settings", "mouse_steer", false):
		values.walk_mode = 2
		values.mouse_drive = true
	values.mouse_sens_fps = values.mouse_sens
	values.auto_recenter_walk = values.auto_recenter


## Ennen hypyn omaa riviä, taakse katsomista ja hiiriajoa vaihdetut näppäimet: hyppy jää sille näppäimelle, joka sillä oli
## (oikea nappi oli vain oletus, joten se jää jarrulle), ja uusi rivi jää tyhjäksi, jos pelaaja käyttää sen näppäintä muuhun.
func _siirra_uudet() -> void:
	var k: Dictionary = values.keys
	if k.is_empty() or k.has("hop"):
		return
	var h: Array = (k.get("jump", [KEY_SPACE, 0, 0]) as Array).duplicate()
	if h.size() > 2 and int(h[2]) == MOUSE_BASE + MOUSE_BUTTON_RIGHT:
		h[2] = 0
	k["hop"] = h
	for uusi: Array in [["look_behind", KEY_C], ["steer_hold", KEY_X]]:
		var vapaa := true
		for t: String in k:
			if not _sama_sallittu(t, uusi[0]) and (k[t] as Array).any(func(x: Variant) -> bool: return int(x) == int(uusi[1])):
				vapaa = false
		k[uusi[0]] = [uusi[1] if vapaa else 0, 0, 0]


## Rivit, jotka tulivat ohjauksen viimeistelyssä (rulla, numerot, tauko): vanhassa tallennuksessa niitä ei ole. Oletusnäppäin tulee
## vain, jos pelaaja ei käytä sitä muuhun; pelaajan valintoihin ei kosketa (V-1003). Tauolla on aina jokin näppäin (apply_keys).
func _siirra_lisarivit() -> void:
	var k: Dictionary = values.keys
	if k.is_empty():
		return
	for r in KEY_ROWS.size():
		var t: String = KEY_ROWS[r][0][0]
		if k.has(t) or not t in ["scroll_up", "scroll_down", "num1", "num2", "num3", "num4", "num5", "num6", "num7", "pause"]:
			continue
		var oletus: int = KEY_ROWS[r][2][0]
		var vapaa := true
		for toinen: String in k:
			if not _sama_sallittu(t, toinen) and (k[toinen] as Array).any(func(x: Variant) -> bool: return int(x) == oletus):
				vapaa = false
		k[t] = [oletus if vapaa else 0, 0, 0]


static func _sama_sallittu(a: String, b: String) -> bool:
	return SAMA_SALLITTU.any(func(p: Array) -> bool: return a in p and b in p)


## KEY_ROWS-rivin näppäimet [1, 2, 3] (fyysiset näppäinkoodit tai MOUSE_BASE + hiiren nappi, 0 = tyhjä). Vanhoissa
## tallennuksissa on kaksi paikkaa: kolmas (hiiri) tulee oletuksista.
func keys_of(row: int) -> Array:
	var d: Array = KEY_ROWS[row][2]
	var k: Array = (values.keys as Dictionary).get(KEY_ROWS[row][0][0], d)
	var out := []
	for i in SLOTS:
		out.append(int(k[i]) if k.size() > i else int(d[i]))
	return out


## Asettaa rivin paikkaan (0/1) näppäimen. Sama näppäin poistetaan muualta; palauttaa sen rivin nimen, jolta
## näppäin otettiin pois ("" jos ei miltään).
func bind_key(row: int, slot: int, code: int) -> String:
	var table := []
	for r in KEY_ROWS.size():
		table.append(keys_of(r))
	var moved := ""
	if code != 0:
		for r in table.size():
			for s in SLOTS:
				if table[r][s] == code and not (r == row and s == slot) \
						and not _sama_sallittu(KEY_ROWS[r][0][0], KEY_ROWS[row][0][0]):
					table[r][s] = 0
					if r != row:
						moved = KEY_ROWS[r][1]
	table[row][slot] = code
	var d := {}
	for r in table.size():
		d[KEY_ROWS[r][0][0]] = table[r]
	values.keys = d
	apply_keys()
	save()
	return moved


func reset_keys() -> void:
	values.keys = {}
	apply_keys()
	save()


## Luo toiminnot ja asettaa niille valitut näppäimet.
func apply_keys() -> void:
	_nappiversio += 1
	for r in KEY_ROWS.size():
		var ks := keys_of(r)
		for a in KEY_ROWS[r][0]:
			if not InputMap.has_action(a):
				InputMap.add_action(a)
			InputMap.action_erase_events(a)
			for k in ks:
				if k != 0 and k < MOUSE_BASE:  # hiiren napit: _input
					var ev := InputEventKey.new()
					ev.physical_keycode = k
					ev.device = -1  # myös peliohjaimen tekemät painallukset (syote.gd)
					InputMap.action_add_event(a, ev)
	if InputMap.action_get_events("pause").is_empty() and keys_of(rivi("pause")).all(func(k: int) -> bool: return k == 0):
		var esc := InputEventKey.new()  # taukoon ja asetuksiin on aina päästävä, vaikka rivi tyhjennettäisiin
		esc.physical_keycode = KEY_ESCAPE
		esc.device = -1
		InputMap.action_add_event("pause", esc)


## Toiminnon rivi KEY_ROWS:ssa (-1 = ei ole).
func rivi(action: String) -> int:
	for r in KEY_ROWS.size():
		if action in KEY_ROWS[r][0]:
			return r
	return -1


## Hiiren nappi, joka on toiminnolla asetuksissa (interact = vasen, jump = oikea). Minipeli, joka lukee klikkaukset itse, kysyy
## sen täältä, joten vaihdettu nappi toimii siinäkin (V-1003). Tyhjä paikka: oletusnappi, koska peli tarvitsee jonkin.
func hiiren(action: String) -> MouseButton:
	var r := rivi(action)
	for k: int in keys_of(r):
		if k >= MOUSE_BASE and k < MOUSE_BASE + MOUSE_BUTTON_WHEEL_UP:
			return (k - MOUSE_BASE) as MouseButton
	for k: int in keys_of(r):
		if k >= MOUSE_BASE + MOUSE_BUTTON_XBUTTON1:
			return (k - MOUSE_BASE) as MouseButton
	return ((int(KEY_ROWS[r][2][2]) - MOUSE_BASE) if int(KEY_ROWS[r][2][2]) > 0 else MOUSE_BUTTON_LEFT) as MouseButton


## Painettiinko toiminnon hiiren nappia tässä tapahtumassa (minipeli, joka lukee klikkaukset itse)?
func klikkaus(ev: InputEvent, action := "interact") -> bool:
	return ev is InputEventMouseButton and ev.pressed and ev.button_index == hiiren(action)


## Onko toiminnon hiiren nappi pohjassa?
func hiiri_alhaalla(action := "interact") -> bool:
	return Input.is_mouse_button_pressed(hiiren(action))


## Ohjeen "Hiiri vasen" ja "Hiiri oikea" asetuksissa valituiksi napeiksi; muut (rulla, liike) ennallaan.
func hiiren_ohje(nimi: String) -> String:
	return hiiren_nimi("interact") if nimi == "Hiiri vasen" else hiiren_nimi("jump") if nimi == "Hiiri oikea" else nimi


## Hiiren napin nimi ohjeriville (oma_hiiri): "Hiiri vasen".
func hiiren_nimi(action := "interact") -> String:
	return MOUSE_NAMES.get(hiiren(action), "Hiiri vasen")


func key_name(code: int) -> String:
	if code == 0:
		return "—"
	if code >= MOUSE_BASE:
		return MOUSE_NAMES.get(code - MOUSE_BASE, "Hiiri %d" % (code - MOUSE_BASE))
	if KEY_NAMES.has(code):
		return KEY_NAMES[code]
	if DisplayServer.get_name() in ["headless", "web"]:  # ei tukea: kutsu antaisi virheen joka ruudulla (selaimen konsoliin)
		return OS.get_keycode_string(code)
	return OS.get_keycode_string(DisplayServer.keyboard_get_keycode_from_physical(code))


## Hiiren napit toimintoihin, kun hiiri on lukittu peliin eikä minipeli tai valikko käytä hiirtä. Sisätiloissa ilman
## hiiriohjausta kursori on vapaana: silloin napit toimivat, kun kursori ei ole käyttöliittymän päällä. Rulla antaa
## vain painalluksen, joten se vapautetaan seuraavalla ruudulla.
func _input(event: InputEvent) -> void:
	if not (event is InputEventMouseButton) or not hiiri_nyt():
		return
	var code: int = MOUSE_BASE + event.button_index
	var wheel: bool = event.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN, MOUSE_BUTTON_WHEEL_LEFT,
		MOUSE_BUTTON_WHEEL_RIGHT]
	for r in KEY_ROWS.size():
		if not code in keys_of(r):
			continue
		for a in KEY_ROWS[r][0]:
			if event.pressed:
				Input.action_press(a)
				if wheel:
					get_tree().process_frame.connect(Input.action_release.bind(a), CONNECT_ONE_SHOT)
			elif not wheel:
				Input.action_release(a)


## Muuttuuko hiiren napin painallus juuri nyt toiminnoksi? Ohjerivi kysyy saman tilasta: CamCtl.napit_pelissa.
func hiiri_nyt() -> bool:
	if get_tree().paused or CamCtl.need_mouse or CamCtl.free_mouse:
		return false
	return Input.mouse_mode == Input.MOUSE_MODE_CAPTURED \
		or (CamCtl.indoors and not Touch.active and get_viewport().gui_get_hovered_control() == null)


## Ohjeiden näppäinhattu (hint_bar.gd) toiminnolle asetusten mukaan, esim. "[E]". Hiiren napin, joka tekee saman,
## lisää hint_bar.gd (hiiri_napille). extra = toinen nappi, jonka minipeli tai ikkuna lukee itse: hiiri tulee ensin,
## cap("interact", "Hiiri vasen") = "[Hiiri vasen / E]", ja muu viimeiseksi, cap("guide", "Esc") = "[B / Esc]".
func cap(action: String, extra := "") -> String:
	if extra.begins_with("Hiiri"):
		return "[%s / %s]" % [hiiren_ohje(extra), action_key(action)]
	return "[%s]" % (action_key(action) + (" / " + extra if extra != "" else ""))


## Hiiren vasen tai oikea nappi, joka tekee juuri nyt saman kuin näppäin nimi ("E" -> "Hiiri vasen"). "" = ei kumpikaan.
## Muita hiiren nappeja (rulla, sivunapit) ei nosteta ohjeeseen: niissä näppäin on helpompi.
## oma = peli lukee hiiren napit itse: {toiminto: "Hiiri vasen"} (hint_bar.gd oma_hiiri), {} = klikkaus tekee muuta.
func hiiri_napille(nimi: String, oma: Variant = null) -> String:
	if oma is Dictionary:
		for a: String in oma:
			if action_key(a) == nimi:
				return hiiren_ohje(oma[a])
		return ""
	if not CamCtl.napit_pelissa():
		return ""
	for r in KEY_ROWS.size():
		var ks := keys_of(r)
		for nappi: int in [MOUSE_BUTTON_LEFT, MOUSE_BUTTON_RIGHT]:
			if MOUSE_BASE + nappi in ks and ks.any(func(k: int) -> bool: return k != 0 and k < MOUSE_BASE and key_name(k) == nimi):
				return MOUSE_NAMES[nappi]
	return ""


## Muuttuu, kun näppäimiä vaihdetaan tai hiiren napit alkavat tai lakkaavat toimimasta: ohjeet rakennetaan uudelleen.
func nappien_tila() -> String:
	return "%d %s %s" % [_nappiversio, CamCtl.napit_pelissa(), Syote.merkki + Syote.tila() if Syote.ohjain else ""]


## Toiminnon napit lauseeseen: "hiiren vasen tai E", tai pelkkä "E", kun hiiren nappi ei tee samaa.
func nappi(action: String, oma: Variant = null) -> String:
	if Syote.ohjain:
		return napin_nimi(action)
	var n := action_key(action)
	var h := hiiri_napille(n, oma)
	return n.replace("Hiiri", "hiiren") if h == "" else "%s tai %s" % [h.replace("Hiiri", "hiiren"), n]


## Kahden toiminnon pari samaan hattuun, esim. pair("left", "right") = "[A/D]".
func pair(a: String, b: String) -> String:
	return "[%s/%s]" % [action_key(a), action_key(b)]


## Toiminnon ensimmäisen näppäimen nimi ohjeisiin.
func action_key(action: String) -> String:
	for r in KEY_ROWS.size():
		if action in KEY_ROWS[r][0]:
			var ks := keys_of(r)
			for k in ks:
				if k != 0:
					return key_name(k)
			return "Esc" if action == "pause" else "—"  # tauolla on aina näppäin (apply_keys)
	return "?"


## Toiminnon nappi viesteihin ja minipelin omiin piirroksiin: näppäin tai ohjaimen nappi "(A)" sen mukaan, kumpaa pelaaja käyttää.
## Ohjeriville annetaan action_key tai cap: se vaihtaa kuvat itse, kun ohjain vaihtuu (nappain.gd).
func napin_nimi(action: String) -> String:
	if Syote.ohjain:
		var t := Syote.toiminnon_nappi(action)
		if t.begins_with("(LS") and t.length() == 5:
			return t[3]  # tatin suunta tekstissä pelkkänä nuolena
		if t != "":
			return t
	return action_key(action)


## Sama hakasissa puheeseen ja ruudulle piirrettyyn tekstiin: "[E]" tai ohjaimella "(A)".
func teksti(action: String) -> String:
	return napin_nimi(action) if Syote.ohjain else cap(action)


## Vaihtaa ohjetekstin oletusnäppäimet ([E]) valittuihin.
func key_hint(s: String) -> String:
	if values.keys.is_empty() or not "[" in s:
		return s
	var out := ""
	var at := 0
	for m in _hint_re.search_all(s):
		var letter := m.get_string(2)
		if HINT_KEYS.has(letter):
			out += s.substr(at, m.get_start() - at) + "[" + m.get_string(1) + action_key(HINT_KEYS[letter]) + "]"
			at = m.get_end()
	return out + s.substr(at)


## Laadun q vaihto selaimessa: teksti siitä, mikä muuttuu vasta, kun sivu ladataan uudelleen (tyhjä = ei mikään).
func laatu_huomautus(q: int) -> String:
	var ero := mini(q, 2) - mini(latauksen_laatu, 2)
	if latauksen_laatu < 0 or ero == 0:
		return ""
	return "Kaikki varjot ja tehosteet tulevat mukaan, kun lataat sivun uudelleen." if ero > 0 \
		else "Peli kevenee vielä lisää, kun lataat sivun uudelleen."


## Kameran kaukoraja valitulle näkyvyysetäisyydelle.
func view_far() -> float:
	return VIEW_DIST[clampi(int(values.view_distance), 0, VIEW_DIST.size() - 1)]


func apply() -> void:
	var win := get_window()
	if not Engine.is_editor_hint() and DisplayServer.get_name() != "headless":
		var want := DisplayServer.WINDOW_MODE_FULLSCREEN if values.fullscreen else DisplayServer.WINDOW_MODE_WINDOWED
		if DisplayServer.window_get_mode() != want:
			DisplayServer.window_set_mode(want)
		DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_ENABLED if values.vsync else DisplayServer.VSYNC_DISABLED)
	win.scaling_3d_scale = values.render_scale
	# Pienennetty 3D-resoluutio skaalataan FSR:llä (terävämpi kuin bilineaarinen); yhteensopivuusmoottorissa ei FSR:ää.
	win.scaling_3d_mode = Viewport.SCALING_3D_MODE_FSR if values.render_scale < 0.99 and renderer_current() == 0 \
		else Viewport.SCALING_3D_MODE_BILINEAR
	win.msaa_3d = [Viewport.MSAA_DISABLED, Viewport.MSAA_DISABLED, Viewport.MSAA_2X, Viewport.MSAA_4X][values.quality]
	for b in [["Master", "vol_master"], ["SFX", "vol_sfx"], ["Ambience", "vol_ambience"], ["Music", "vol_music"],
			["Palaute", "vol_sfx"]]:
		var i := AudioServer.get_bus_index(b[0])
		if i >= 0:
			AudioServer.set_bus_volume_db(i, linear_to_db(maxf(values[b[1]], 0.0001)))
			AudioServer.set_bus_mute(i, values[b[1]] <= 0.001)
	changed.emit()
