extends CanvasLayer
## Kirjastoauton hyllypeli (#111 idea 4): Vaalan kirjastoauto mökin pihatien päässä (kirjastoauto.gd, main.gd
## _start_kirjastoauto). Oma 3D-lavastus SubViewportissa: auton sisätila pelaajan silmin käytävältä hyllyseinään päin.
## Vasemmalla lainaustiski ja kirjastonhoitaja Maire, edessä neljän rivin hylly (ROWS x COLS selkää, hyllyopasteet
## rivien reunassa), ja käytävällä toinen asiakas, Hilja, joka selaa hyllyä ja peittää osan siitä (ahdas auto).
## Kulku: (1) Santun lainat tiskille, (2) etsi Santun varaus Mairen vihjeillä (hylly, selän väri, tekijä tai nimi;
## väärä kirja vie WRONG_COST s ja tuo seuraavan vihjeen), (3) ehdi lainata itsellesi kirja ennen kuin auto lähtee
## (TIME s). Valittu kirja vedetään hyllystä ulos ja sen tiedot näkyvät lapussa. Hiljan takana olevaa kirjaa ei saa:
## odota tai pyydä väistämään. Kirjat ovat oikeita 90-luvun kirjastokirjoja (tekijä ja nimi); tietokirjojen ja
## eräkirjojen nimet ovat yleisnimiä. Keksittyä: auton sisustus, Maire, Hilja ja Santun varaukset.

signal finished(r: Dictionary)

const B := preload("res://scripts/build.gd")
const Kyltit := preload("res://scripts/kyltit.gd")
const Looks := preload("res://scripts/looks.gd")
const Kirjastoauto := preload("res://scripts/kirjastoauto.gd")
const Ilmeet := preload("res://scripts/ilmeet.gd")

const TIME := 70.0
const COLS := 16
const ROWS := 4
const BOOK_W := 0.085
const X0 := -0.2  # ensimmäisen kirjan vasen reuna
const ROW_Y: Array[float] = [1.58, 1.27, 0.96, 0.65]  # hyllylevyn yläpinta (kirjan alareuna) riveittäin ylhäältä
const CAM_POS := Vector3(0.25, 1.205, 1.6)
const CAM_FOV := 50.0
const DESK_AT := Vector3(-0.8, 0.8, 0.22)
const MAIRE_AT := Vector3(-0.8, 0.0, -0.22)
const HILJA_Z := 0.34
const HILJA_SLOTS: Array[float] = [-0.02, 0.28, 0.58, 0.88, 1.22]  # viimeisessä hän on hyllyn päässä eikä peitä mitään
const WRONG_COST := 3.0
const HINT_AT: Array[float] = [14.0, 28.0]  # s varausvaiheen alusta: toinen ja kolmas vihje viimeistään
const VARIT := [[Color(0.62, 0.14, 0.12), "punainen"], [Color(0.14, 0.28, 0.55), "sininen"], [Color(0.18, 0.4, 0.22), "vihreä"],
	[Color(0.36, 0.22, 0.12), "ruskea"], [Color(0.12, 0.12, 0.14), "musta"], [Color(0.82, 0.66, 0.2), "keltainen"],
	[Color(0.55, 0.56, 0.58), "harmaa"], [Color(0.86, 0.84, 0.76), "vaalea"]]
const HYLLYT := ["KAUNO A–K", "KAUNO L–Ö", "TIETOKIRJAT", "ERÄ JA KALASTUS", "JÄNNITYS"]
const HYLLY_VIHJE := ["ylimmällä hyllyllä, kaunokirjallisuus A–K", "toisella hyllyllä, kaunokirjallisuus L–Ö",
	"kolmannella hyllyllä tietokirjoissa", "alahyllyllä vasemmalla, erä ja kalastus", "alahyllyllä oikealla jännityksessä"]
## Rivit ylhäältä: [selän teksti, tekijä, nimi]. Kaunokirjallisuus tekijän mukaan aakkosissa.
const KIRJAT := [
	[["AHO", "Juhani Aho", "Rautatie"], ["CANTH", "Minna Canth", "Työmiehen vaimo"], ["HAANPÄÄ", "Pentti Haanpää", "Yhdeksän miehen saappaat"],
		["HUOVINEN", "Veikko Huovinen", "Havukka-ahon ajattelija"], ["HUOVINEN", "Veikko Huovinen", "Lampaansyöjät"],
		["HUOVINEN", "Veikko Huovinen", "Koirankynnen leikkaaja"], ["HYRY", "Antti Hyry", "Kotona"],
		["JANSSON", "Tove Jansson", "Muumipappa ja meri"], ["JOENPELTO", "Eeva Joenpelto", "Vetää kaikista ovista"],
		["KALLAS", "Aino Kallas", "Sudenmorsian"], ["KIANTO", "Ilmari Kianto", "Punainen viiva"],
		["KIANTO", "Ilmari Kianto", "Ryysyrannan Jooseppi"], ["KILPI", "Volter Kilpi", "Alastalon salissa"],
		["KIVI", "Aleksis Kivi", "Seitsemän veljestä"], ["KOKKO", "Yrjö Kokko", "Pessi ja Illusia"], ["KROHN", "Leena Krohn", "Tainaron"]],
	[["LEHTONEN", "Joel Lehtonen", "Putkinotko"], ["LEINO", "Eino Leino", "Helkavirsiä"], ["LINNA", "Väinö Linna", "Tuntematon sotilas"],
		["LINNA", "Väinö Linna", "Täällä Pohjantähden alla"], ["LÖNNROT", "Elias Lönnrot", "Kalevala"], ["MERI", "Veijo Meri", "Manillaköysi"],
		["PAASILINNA", "Arto Paasilinna", "Jäniksen vuosi"], ["PAASILINNA", "Arto Paasilinna", "Ulvova mylläri"],
		["PÄÄTALO", "Kalle Päätalo", "Koillismaa"], ["PÄÄTALO", "Kalle Päätalo", "Huonemiehen poika"],
		["PÄÄTALO", "Kalle Päätalo", "Tammettu virta"], ["RINTALA", "Paavo Rintala", "Pojat"],
		["SILLANPÄÄ", "F. E. Sillanpää", "Nuorena nukkunut"], ["TUURI", "Antti Tuuri", "Pohjanmaa"], ["UTRIO", "Kaari Utrio", "Vaskilintu"],
		["WALTARI", "Mika Waltari", "Sinuhe egyptiläinen"]],
	[["LINNUT", "", "Suomen linnut"], ["SIENET", "", "Sienikirja"], ["MARJAT", "", "Marjat ja yrtit"], ["KOTIVIINI", "", "Kotiviinin tekijän käsikirja"],
		["LEIVONTA", "", "Leivonta"], ["SÄILÖNTÄ", "", "Säilöntä"], ["MOPEDI", "", "Mopedin korjausopas"], ["TRAKTORI", "", "Traktorin huolto"],
		["SAHA", "", "Moottorisahan käyttö"], ["PUUTYÖT", "", "Puutyöt"], ["KAINUU", "", "Kainuun historia"],
		["OULUJOKI", "", "Oulujoki ja tervansoutajat"], ["TALVISOTA", "", "Talvisota"], ["VAALA", "", "Vaalan kirja"],
		["MIKRO", "", "Mikrotietokoneen alkeet"], ["VEROT", "", "Maatilan verotus"]],
	[["VERKOT", "", "Verkkokalastus"], ["PERHOT", "", "Perhonsidonta"], ["PILKKI", "", "Hauen pilkintä"], ["HIRVI", "", "Hirvenmetsästys"],
		["ERÄRUOKA", "", "Eräkeittiö"], ["KALAT", "", "Oulujärven kalat"], ["UISTELU", "", "Uistelu"], ["RAVUT", "", "Ravustus"],
		["CHRISTIE", "Agatha Christie", "Idän pikajunan arvoitus"], ["DOYLE", "Arthur Conan Doyle", "Baskervillen koira"],
		["FLEMING", "Ian Fleming", "Kultasormi"], ["HIGGINS", "Jack Higgins", "Kotka on laskeutunut"],
		["JOENSUU", "Matti Yrjänä Joensuu", "Harjunpää ja poliisin poika"], ["LE CARRÉ", "John le Carré", "Mies kylmästä"],
		["MACLEAN", "Alistair MacLean", "Navaronen tykit"], ["SIMENON", "Georges Simenon", "Maigret asettaa ansan"]],
]
## Santun varaukset (nimi): yksi arvotaan.
const VARAUKSET := ["Havukka-ahon ajattelija", "Kotiviinin tekijän käsikirja", "Mopedin korjausopas", "Verkkokalastus", "Koillismaa",
	"Oulujoki ja tervansoutajat", "Navaronen tykit"]
const HILJA_LOOK := {"model": "female", "shirt": Color(0.5, 0.56, 0.42), "pants": Color(0.3, 0.3, 0.34), "shoes": Color(0.2, 0.15, 0.12),
	"shoe": "kavelykenka", "hair": "Hair_Buns", "old": true, "hair_color": Color(0.78, 0.78, 0.76), "height": 1.54, "belly": 0.35}
const HILJA_LINES := ["Missähän ne Päätalot on...", "Tämän minä olen jo lukenut.", "Onkohan tässä isoa tekstiä?", "Jaa-a."]

var bot := false  # testi: pelaa itse
var seed_value := 0
var varaus_nimi := ""  # testi voi pakottaa varauksen

var _vp: SubViewport
var _stage: Node3D
var _cam: Camera3D
var _hud_c: Control
var _keys: Control
var _rng := RandomNumberGenerator.new()
var _books: Array = []  # [rivi][sarake] -> {node, h, col, selka, tekija, nimi, taken}
var _pull: Array = []  # [rivi][sarake] -> 0..1, vedetty ulos
var _cur := Vector2i(7, 1)  # (sarake, rivi)
var _target := Vector2i(0, 0)  # (sarake, rivi)
var _phase := "palautus"  # palautus | varaus | oma | loppu
var _done := false
var _t_left := TIME
var _phase_t := 0.0
var _hints := 0
var _busy := 0.0  # animaation aikana ei oteta kirjaa
var _maire: Node3D
var _hilja: Node3D
var _hilja_x := 0.88
var _hilja_to := 0.88
var _hilja_t := 5.0
var _hilja_anim := "Idle"
var _anteeksi_t := 0.0
var _returns: Array[Node3D] = []
var _stack_n := 0
var _stamp: Node3D
var _bubble := ""
var _bubble_t := 0.0
var _bubble_node: Node3D
var _bubble_h := 1.75
var _rep_t := 0.0
var _rep_dir := Vector2i.ZERO
var _bot_t := 0.6
var _r := {"quit": false, "varaus": false, "varaus_nimi": "", "vaarat": 0, "oma": "", "oma_tekija": "", "oma_hylly": -1, "aikaa": 0.0}


func _ready() -> void:
	add_to_group("esc_lopettaa")
	layer = 7
	if seed_value != 0:
		_rng.seed = seed_value
	else:
		_rng.randomize()
	var svc := SubViewportContainer.new()
	svc.set_anchors_preset(Control.PRESET_FULL_RECT)
	svc.stretch = true
	svc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(svc)
	_vp = SubViewport.new()
	_vp.own_world_3d = true  # oma maailma: mökin aurinko ja maasto eivät näy auton sisällä
	_vp.msaa_3d = Viewport.MSAA_2X
	_vp.size = Vector2i(get_viewport().get_visible_rect().size)
	svc.add_child(_vp)
	_stage = Node3D.new()
	_vp.add_child(_stage)
	_build_stage()
	var hud := CanvasLayer.new()
	hud.layer = 8
	add_child(hud)
	_hud_c = Control.new()
	_hud_c.set_anchors_preset(Control.PRESET_FULL_RECT)
	_hud_c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hud_c.draw.connect(_draw_hud)
	hud.add_child(_hud_c)
	_keys = preload("res://scripts/hint_bar.gd").new()
	_keys.compact = true
	_keys.centered = true
	hud.add_child(_keys)
	# Varaus: arvottu (tai testin pakottama) nimi hyllystä.
	if varaus_nimi == "":
		varaus_nimi = VARAUKSET[_rng.randi_range(0, VARAUKSET.size() - 1)]
	for r in ROWS:
		for c in COLS:
			if String(_books[r][c].nimi) == varaus_nimi:
				_target = Vector2i(c, r)
	_r.varaus_nimi = varaus_nimi
	_say(_maire, "Päivää! Santun lainat? Laske ne vaan tähän tiskille.", 6.0)
	Sfx.play("door", -8.0)


# --- Lavastus -----------------------------------------------------------------------------------------------------

func _mat(c: Color, rough := 0.85, metal := 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = rough
	m.metallic = metal
	return m


func _box(parent: Node3D, size: Vector3, pos: Vector3, m: Material, rot := Vector3.ZERO) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	mi.mesh = bm
	mi.material_override = m
	mi.position = pos
	mi.rotation = rot
	parent.add_child(mi)
	return mi


func _cyl(parent: Node3D, r: float, h: float, pos: Vector3, m: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = r
	cm.bottom_radius = r
	cm.height = h
	cm.radial_segments = 16
	mi.mesh = cm
	mi.material_override = m
	mi.position = pos
	parent.add_child(mi)
	return mi


## Kyltti (B.sign_plate) skaalattuna haluttuun korkeuteen: levyn koko tulee fontista (1 px = 5 mm), joten pieni
## sisäkyltti tehdään isona ja pienennetään. Meta "leveys" = lopullinen leveys (m).
func _kyltti(text: String, bg: Color, fg: Color, korkeus: float, reuna: Color, fontti := "virallinen", opts := {}) -> Node3D:
	var pl := B.sign_plate(_stage, text, bg, fg, 0.3, 44, reuna, fontti, opts)
	var k: float = korkeus / float(pl.get_meta("height"))
	Kyltit.skaalaa(pl, k)
	pl.set_meta("leveys", float(pl.get_meta("width")) * k)
	return pl


func _build_stage() -> void:
	var we := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.08, 0.08, 0.09)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(1.0, 0.95, 0.86)
	env.ambient_light_energy = 0.62
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	we.environment = env
	_stage.add_child(we)
	for p: Vector3 in [Vector3(0.5, 1.98, 0.75), Vector3(-0.8, 1.98, 0.6)]:  # kattovalot käytävän yllä
		var l := OmniLight3D.new()
		l.position = p
		l.light_color = Color(1.0, 0.94, 0.82)
		l.light_energy = 1.0
		l.omni_range = 3.2
		l.shadow_enabled = p.x > 0.0
		_stage.add_child(l)
	_cam = Camera3D.new()
	_cam.fov = CAM_FOV
	_stage.add_child(_cam)
	_cam.look_at_from_position(CAM_POS, Vector3(CAM_POS.x, CAM_POS.y, 0.0))
	_cam.current = true
	var wall := _mat(Color(0.86, 0.85, 0.8))
	var wood := _mat(Color(0.62, 0.47, 0.3), 0.7)
	var wood_d := _mat(Color(0.5, 0.37, 0.23), 0.7)
	# Lattia (kulunut harmaa muovimatto), hyllyn takainen kylki, katon reuna ja kapeat yläikkunat hyllyn yllä.
	_box(_stage, Vector3(4.6, 0.04, 2.9), Vector3(0.2, -0.02, 0.75), _mat(Color(0.42, 0.42, 0.4), 0.6))
	# Hyllyn takaseinä; tiskin kohdalla (x alle -0,33) syvennys väliseinään (z -0,64), jossa Maire seisoo.
	_box(_stage, Vector3(2.83, 2.3, 0.05), Vector3(1.085, 1.1, -0.26), wall)
	_box(_stage, Vector3(0.05, 2.3, 0.4), Vector3(-0.305, 1.1, -0.46), wall)
	_box(_stage, Vector3(4.6, 0.06, 2.9), Vector3(0.2, 2.12, 0.75), _mat(Color(0.9, 0.89, 0.85)))
	for w: Vector2 in [Vector2(-1.0, -0.62), Vector2(0.48, -0.22), Vector2(1.7, -0.22)]:  # x ja seinän pinta
		var win := _box(_stage, Vector3(1.1, 0.13, 0.02), Vector3(w.x, 2.0, w.y), B.unshaded(Color(0.8, 0.9, 1.0)))
		win.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_box(_stage, Vector3(1.16, 0.19, 0.015), Vector3(w.x, 2.0, w.y - 0.008), _mat(Color(0.25, 0.25, 0.27)))
	# Hyllyn runko: päädyt, takalevy, sokkeli ja rivien levyt.
	var sx0 := X0 - 0.03
	var sx1 := X0 + COLS * BOOK_W + 0.03
	var smid := (sx0 + sx1) / 2.0
	var sw := sx1 - sx0
	for sx: float in [sx0, sx1]:
		_box(_stage, Vector3(0.03, 1.42, 0.25), Vector3(sx, 1.19, -0.085), wood_d)
	_box(_stage, Vector3(sw, 1.42, 0.02), Vector3(smid, 1.19, -0.2), wood_d)
	_box(_stage, Vector3(sw + 0.03, 0.48, 0.24), Vector3(smid, 0.24, -0.09), _mat(Color(0.35, 0.34, 0.33)))
	_box(_stage, Vector3(sw + 0.03, 0.04, 0.25), Vector3(smid, 1.9, -0.085), wood)
	for r in ROWS:
		_box(_stage, Vector3(sw, 0.05, 0.25), Vector3(smid, ROW_Y[r] - 0.025, -0.085), wood)
	# Hyllyopasteet levyn etureunassa: rivin alku, alahyllyllä kaksi osastoa.
	var opaste := [[0, 0, HYLLYT[0]], [1, 0, HYLLYT[1]], [2, 0, HYLLYT[2]], [3, 0, HYLLYT[3]], [3, 8, HYLLYT[4]]]
	for o: Array in opaste:
		var pl := _kyltti(String(o[2]), Color(0.96, 0.95, 0.88), Color(0.12, 0.2, 0.4), 0.044, Color(0.3, 0.3, 0.32), "virallinen", {"ruuvit": 0.0})
		var pw: float = pl.get_meta("leveys")
		pl.position = Vector3(X0 + int(o[1]) * BOOK_W + pw / 2.0 + 0.01, ROW_Y[int(o[0])] - 0.025, 0.045)
	# Kirjat.
	for r in ROWS:
		var row: Array = []
		var pulls: Array = []
		var prev := -1
		for c in COLS:
			var e: Array = KIRJAT[r][c]
			var ci := _rng.randi_range(0, VARIT.size() - 1)
			if ci == prev:
				ci = (ci + 1 + _rng.randi_range(0, VARIT.size() - 3)) % VARIT.size()
			prev = ci
			var h := _rng.randf_range(0.195, 0.262)
			row.append(_make_book(r, c, String(e[0]), String(e[1]), String(e[2]), ci, h))
			pulls.append(0.0)
		_books.append(row)
		_pull.append(pulls)
	# Hyllyn oikea pää: auton takaseinä ja julistetaulu.
	_box(_stage, Vector3(0.05, 2.3, 2.6), Vector3(2.2, 1.1, 0.9), wall)
	var jul := _kyltti("SATUTUNTI\nNeittävän koululla\nti klo 10", Color(0.97, 0.93, 0.6), Color(0.2, 0.2, 0.25), 0.16, Color(0.2, 0.2, 0.25), "cooper",
		{"laji": 6, "ruuvit": 0.0, "otsikko": true})
	# Hyllyn pääty (etureuna z 0,04) peittää seinää kameran suunnasta: vasen reuna 2 cm näkölinjan oikealle puolelle.
	var nakyy := CAM_POS.x + (sx1 + 0.03 - CAM_POS.x) * (CAM_POS.z + 0.22) / (CAM_POS.z - 0.04)
	jul.position = Vector3(nakyy + 0.02 + float(jul.get_meta("leveys")) / 2.0, 1.45, -0.22)
	# Lainaustiski vasemmalla: runko, kansi, etulevyn kyltti, korttilaatikko, leimasintyyny ja eräpäiväleimasin.
	# Virkailijan puolella jalkatila (runko z 0,1:stä eteen): kannen alla mahtuvat Mairen jalkaterät.
	_box(_stage, Vector3(0.9, 0.76, 0.33), Vector3(-0.8, 0.38, 0.265), wood_d)
	_box(_stage, Vector3(0.96, 0.04, 0.56), Vector3(-0.8, 0.78, 0.18), wood)
	var tk := _kyltti("LAINAUS · PALAUTUS", Color(0.12, 0.33, 0.62), Color(0.97, 0.97, 0.95), 0.09, Color(0.97, 0.97, 0.95))
	tk.position = Vector3(-0.8, 0.6, 0.435)
	_box(_stage, Vector3(0.24, 0.1, 0.14), Vector3(-1.08, 0.85, 0.05), wood)  # korttilaatikko
	for k in 7:
		_box(_stage, Vector3(0.2, 0.07, 0.004), Vector3(-1.08, 0.9, 0.0 + k * 0.016), _mat(Color(0.95, 0.94, 0.88)))
	_box(_stage, Vector3(0.12, 0.02, 0.08), Vector3(-0.52, 0.81, 0.02), _mat(Color(0.2, 0.2, 0.5), 0.4, 0.5))  # leimasintyyny
	_box(_stage, Vector3(0.1, 0.006, 0.06), Vector3(-0.52, 0.822, 0.02), _mat(Color(0.25, 0.12, 0.4)))
	_stamp = Node3D.new()
	_stamp.position = Vector3(-0.66, 0.8, 0.02)
	_stage.add_child(_stamp)
	_cyl(_stamp, 0.022, 0.05, Vector3(0, 0.025, 0), _mat(Color(0.2, 0.2, 0.22), 0.4, 0.6))
	_cyl(_stamp, 0.012, 0.05, Vector3(0, 0.075, 0), wood_d)
	var knob := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = 0.02
	sm.height = 0.04
	knob.mesh = sm
	knob.material_override = wood_d
	knob.position = Vector3(0, 0.11, 0)
	_stamp.add_child(knob)
	# Tiskin takana väliseinä ohjaamoon: ilmoitustaulu ja laina-aikakyltti.
	_box(_stage, Vector3(1.6, 2.3, 0.05), Vector3(-1.1, 1.1, -0.66), wall)
	_box(_stage, Vector3(0.05, 2.3, 2.9), Vector3(-1.75, 1.1, 0.75), wall)
	var la := _kyltti("LAINA-AIKA 4 VIIKKOA", Color(0.97, 0.97, 0.95), Color(0.12, 0.33, 0.62), 0.075, Color(0.12, 0.33, 0.62))
	la.position = Vector3(-1.22, 1.78, -0.63)
	# Hahmot: Maire tiskin takana (kasvot käytävälle, +Z) ja Hilja hyllyn edessä (kasvot hyllyyn, -Z).
	_maire = Looks.make(_stage, Kirjastoauto.MAIRE)
	_maire.name = "Maire_tiski"  # nimet NIVELRAJA-riveihin (V-286)
	_maire.position = MAIRE_AT
	_maire.rotation.y = PI
	_maire.play.call_deferred("Idle", 0.0)
	_hilja = Looks.make(_stage, HILJA_LOOK)
	_hilja.name = "Hilja"
	_hilja_x = HILJA_SLOTS[_rng.randi_range(1, 3)]
	_hilja_to = _hilja_x
	_hilja.position = Vector3(_hilja_x, 0.0, HILJA_Z)
	_hilja.play.call_deferred("Idle", 0.0)
	# Santun kolme lainaa pelaajan käsissä ruudun alareunassa.
	for k in 3:
		var n := Node3D.new()
		# Ruudun alareunassa vihjerivin vasemmalla puolella: 0,65 m kamerasta 0,15 m leveä kirja on n. 180 px, ja pinon
		# yläosa (y 0,93–1,03) osuu ruudun alimpaan viidennekseen (kameran alaraja tällä etäisyydellä y 0,90).
		n.position = Vector3(0.02 + (k - 1) * 0.012, 0.93 + k * 0.034, 0.95)
		n.rotation = Vector3(0.25, 0.12 * (k - 1), 0)
		_stage.add_child(n)
		var c: Color = VARIT[[1, 3, 0][k]][0]
		_box(n, Vector3(0.15, 0.03, 0.22), Vector3.ZERO, _mat(c, 0.6))
		_box(n, Vector3(0.142, 0.024, 0.224), Vector3(0.006, 0, 0), _mat(Color(0.93, 0.91, 0.84)))  # sivut
		_returns.append(n)


func _make_book(r: int, c: int, selka: String, tekija: String, nimi: String, ci: int, h: float) -> Dictionary:
	var n := Node3D.new()
	n.position = Vector3(X0 + (c + 0.5) * BOOK_W, ROW_Y[r], -0.075)
	_stage.add_child(n)
	var col: Color = VARIT[ci][0]
	var w := BOOK_W - 0.008
	_box(n, Vector3(w, h, 0.15), Vector3(0, h / 2.0, 0), _mat(col, 0.55))
	_box(n, Vector3(w - 0.012, 0.004, 0.14), Vector3(0, h - 0.001, 0.0), _mat(Color(0.93, 0.91, 0.84)))  # sivujen yläreuna
	var vaalea := col.get_luminance() > 0.45
	var koriste := _mat(Color(0.2, 0.18, 0.15) if vaalea else Color(0.85, 0.72, 0.35), 0.4, 0.0 if vaalea else 0.6)
	if (r * 5 + c * 3) % 3 != 0:  # kultaraidat osassa selistä
		_box(n, Vector3(w, 0.006, 0.002), Vector3(0, h - 0.022, 0.0755), koriste)
		_box(n, Vector3(w, 0.006, 0.002), Vector3(0, 0.062, 0.0755), koriste)
	_box(n, Vector3(w - 0.02, 0.03, 0.002), Vector3(0, 0.03, 0.0757), _mat(Color(0.97, 0.97, 0.94)))  # kirjaston selkätarra
	var l := Label3D.new()
	l.text = selka
	l.font_size = 32
	l.outline_size = 0
	l.shaded = false
	l.modulate = Color(0.12, 0.1, 0.08) if vaalea else Color(0.96, 0.92, 0.8)
	var fw := ThemeDB.fallback_font.get_string_size(selka, HORIZONTAL_ALIGNMENT_LEFT, -1, 32).x
	l.pixel_size = minf(0.0014, (h - 0.105) / maxf(fw, 1.0))
	l.rotation.z = -PI / 2.0
	l.position = Vector3(0, 0.062 + (h - 0.084) / 2.0, 0.0762)
	n.add_child(l)
	return {"node": n, "h": h, "ci": ci, "selka": selka, "tekija": tekija, "nimi": nimi, "taken": false}


# --- Apu ----------------------------------------------------------------------------------------------------------

func _say(who: Node3D, text: String, secs := 4.0) -> void:
	_bubble_node = who
	_bubble = text
	_bubble_t = secs
	_bubble_h = 1.72 if who == _maire else 1.6
	Ilmeet.repliikki(who, text)  # Mairen suu liikkuu omasta kuplasta (kupla piirretään ruudulle, ei Sfx.speak)


func _hylly(col: int, row: int) -> int:
	return row if row < 3 else (3 if col < 8 else 4)


func _book(v: Vector2i) -> Dictionary:
	return _books[v.y][v.x]


## Hiljan peittämä kohta hyllyn tasossa kamerasta katsottuna (x).
func _hilja_shadow_x() -> float:
	return CAM_POS.x + (_hilja_x - CAM_POS.x) * CAM_POS.z / (CAM_POS.z - HILJA_Z)


## Onko kirja Hiljan takana: hän peittää kolme alinta riviä noin 0,5 m leveydeltä (ylin rivi näkyy pään yli).
func blocked(col: int, row: int) -> bool:
	if row == 0:
		return false
	var bx := X0 + (col + 0.5) * BOOK_W
	return absf(bx - _hilja_shadow_x()) < 0.26


func _hint_text(i: int) -> String:
	var b := _book(_target)
	match i:
		0:
			return "Santun varaus on %s. Se on %s." % [varaus_nimi, HYLLY_VIHJE[_hylly(_target.x, _target.y)]]
		1:
			return "Sillä on %s selkä." % String(VARIT[int(b.ci)][1])
		_:
			if String(b.tekija) != "":
				return "Tekijä on %s, selässä lukee %s." % [String(b.tekija), String(b.selka)]
			return "Selässä lukee %s." % String(b.selka)


func _give_hint(prefix := "") -> void:
	if _hints >= 3:
		_say(_maire, prefix + _hint_text(2), 5.0)
		return
	_say(_maire, prefix + _hint_text(_hints), 6.0)
	_hints += 1


# --- Pelilogiikka -----------------------------------------------------------------------------------------------

func _process(delta: float) -> void:
	_bubble_t -= delta
	if _done:
		return
	if not bot and (Input.is_action_just_pressed("mount") or Input.is_key_pressed(KEY_ESCAPE)):
		quit()
		return
	if bot:
		delta = 1.0 / 60.0
		_tick_bot(delta)
	else:
		_tick_input(delta)
	_busy = maxf(0.0, _busy - delta)
	_anteeksi_t = maxf(0.0, _anteeksi_t - delta)
	_phase_t += delta
	if _phase in ["varaus", "oma"]:
		_t_left -= delta
		Sfx.aika(_t_left)
		if _phase == "varaus" and _hints >= 1 and _hints <= 2 and _phase_t > HINT_AT[_hints - 1] and _bubble_t < 1.0:
			_give_hint()
		if _t_left <= 0.0:
			_t_left = 0.0
			_timeout()
	_tick_hilja(delta)
	_animate(delta)
	_update_keys()
	_hud_c.queue_redraw()


func _tick_input(delta: float) -> void:
	var dir := Vector2i.ZERO
	for a: Array in [["left", Vector2i(-1, 0)], ["right", Vector2i(1, 0)], ["forward", Vector2i(0, -1)], ["back", Vector2i(0, 1)]]:
		if Input.is_action_just_pressed(a[0]):
			_move(a[1])
			_rep_dir = a[1]
			_rep_t = 0.32
		elif Input.is_action_pressed(a[0]) and _rep_dir == a[1]:
			dir = a[1]
	if dir != Vector2i.ZERO:
		_rep_t -= delta
		if _rep_t <= 0.0:
			_rep_t = 0.09
			_move(dir)
	if Input.is_action_just_pressed("interact"):
		press("interact")
	if Input.is_action_just_pressed("bell"):
		press("bell")
	if Input.is_action_just_pressed("jump"):
		press("jump")


func _move(d: Vector2i) -> void:
	if _phase != "varaus" and _phase != "oma":
		return
	_cur = Vector2i(posmod(_cur.x + d.x, COLS), clampi(_cur.y + d.y, 0, ROWS - 1))
	Sfx.nappi("liike")
	Sfx.play("step_wood", -22.0, 1.5)


## Näppäin (pelaaja, botti ja testi): left, right, forward, back, interact, bell, jump.
func press(action: String) -> void:
	if _done:
		return
	match action:
		"left":
			_move(Vector2i(-1, 0))
		"right":
			_move(Vector2i(1, 0))
		"forward":
			_move(Vector2i(0, -1))
		"back":
			_move(Vector2i(0, 1))
		"interact":
			_interact()
		"bell":
			_anteeksi()
		"jump":
			if _phase == "oma" and _busy <= 0.0:
				_say(_maire, "Selvä. Ensi viikolla sitten uudet.", 3.0)
				_finish()


func _interact() -> void:
	if _busy > 0.0:
		return
	match _phase:
		"palautus":
			_return_books()
		"varaus", "oma":
			_take()
		"loppu":
			_end(false)


func _return_books() -> void:
	_busy = 1.6
	for k in _returns.size():
		var n := _returns[k]
		var tw := create_tween()
		tw.tween_interval(0.12 * k)
		tw.tween_property(n, "position", DESK_AT + Vector3(0.2, 0.035 + k * 0.032, -0.14), 0.45).set_trans(Tween.TRANS_SINE)
		tw.parallel().tween_property(n, "rotation", Vector3(0, 0.1 * (k - 1), 0), 0.45)
	Sfx.play("paperi", -5.0)
	_maire.play("Interact", 0.15)
	var tw2 := create_tween()
	tw2.tween_interval(0.75)
	tw2.tween_callback(_stamp_anim)
	tw2.tween_interval(0.8)
	tw2.tween_callback(func() -> void:
		if _done:
			return
		_maire.play("Idle", 0.25)
		_phase = "varaus"
		_phase_t = 0.0
		_give_hint("Kiitos. "))


func _stamp_anim() -> void:
	var y0 := 0.8
	var tw := create_tween()
	tw.tween_property(_stamp, "position:y", y0 + 0.1, 0.12)
	tw.tween_property(_stamp, "position:y", y0, 0.08)
	tw.tween_callback(func() -> void: Sfx.play("step_wood", -6.0, 0.7))
	tw.tween_property(_stamp, "position:y", y0 + 0.06, 0.1)
	tw.tween_property(_stamp, "position:y", y0, 0.08)
	tw.tween_callback(func() -> void: Sfx.play("step_wood", -6.0, 0.75))


func _take() -> void:
	var b := _book(_cur)
	if bool(b.taken):
		return
	if blocked(_cur.x, _cur.y):
		_say(_hilja, "Hetki vaan, minä katson tästä vielä.", 2.5)
		Sfx.palaute("virhe", -8.0)
		return
	if _phase == "varaus":
		if _cur != _target:
			_r.vaarat = int(_r.vaarat) + 1
			_t_left = maxf(0.0, _t_left - WRONG_COST)
			Sfx.palaute("virhe", -6.0)
			_busy = 0.4
			_give_hint("Ei se ole %s. " % String(b.nimi))
			return
		_r.varaus = true
		_fly_to_desk(b)
		Sfx.palaute("onnistuminen")
		_busy = 1.5
		_maire.play("Interact", 0.15)
		var tw := create_tween()
		tw.tween_interval(0.55)
		tw.tween_callback(_stamp_anim)
		tw.tween_interval(0.7)
		tw.tween_callback(func() -> void:
			if _done or _phase != "varaus":
				return
			_maire.play("Idle", 0.25)
			_phase = "oma"
			_phase_t = 0.0
			_say(_maire, "Se on se. Otatko itsellesi jotain? Hetki on vielä aikaa.", 5.0))
		return
	# Oma laina.
	_r.oma = String(b.nimi)
	_r.oma_tekija = String(b.tekija)
	_r.oma_hylly = _hylly(_cur.x, _cur.y)
	_fly_to_desk(b)
	Sfx.nappi("poiminta")
	_busy = 1.4
	_maire.play("Interact", 0.15)
	var tw3 := create_tween()
	tw3.tween_interval(0.55)
	tw3.tween_callback(_stamp_anim)
	tw3.tween_interval(0.6)
	tw3.tween_callback(func() -> void:
		if _done or _phase != "oma":
			return
		_maire.play("Idle", 0.25)
		_say(_maire, "%s. Eräpäivä on neljän viikon päästä." % String(_r.oma), 4.0)
		_finish())


func _fly_to_desk(b: Dictionary) -> void:
	b.taken = true
	var n: Node3D = b.node
	# Tiskin etureunalle kyljelleen selkä käytävälle päin (selän teksti vaakaan): kirjan korkeusakseli kääntyy -X:ään,
	# joten paikka on kirjan alapään kohta ja paksuuden puolikas tiskin pinnan yläpuolella.
	var to := DESK_AT + Vector3(0.42, 0.02 + (BOOK_W - 0.008) / 2.0 + _stack_n * (BOOK_W - 0.006), 0.16)
	_stack_n += 1
	var tw := create_tween()
	tw.tween_property(n, "position", n.position + Vector3(0, 0.03, 0.3), 0.16)
	tw.tween_property(n, "position", to, 0.42).set_trans(Tween.TRANS_SINE)
	tw.parallel().tween_property(n, "rotation", Vector3(0, 0, PI / 2.0), 0.42)


## "Anteeksi": Hilja siirtyy pois valitun kirjan edestä (ei heti uudestaan).
func _anteeksi() -> void:
	if _phase != "varaus" and _phase != "oma":
		return
	if _anteeksi_t > 0.0:
		return
	_anteeksi_t = 3.0
	if not blocked(_cur.x, _cur.y):
		_say(_hilja, "Niin?", 1.5)
		return
	var bx := X0 + (_cur.x + 0.5) * BOOK_W
	var best := _hilja_x
	var bd := 0.0
	for s in HILJA_SLOTS:
		var px := CAM_POS.x + (s - CAM_POS.x) * CAM_POS.z / (CAM_POS.z - HILJA_Z)
		var d := absf(px - bx)
		if d > 0.3 and (bd == 0.0 or absf(s - _hilja_x) < bd):
			bd = absf(s - _hilja_x)
			best = s
	_hilja_to = best
	_hilja_t = 7.0
	_say(_hilja, "Ai anteeksi, olenko minä tiellä.", 2.5)


func _tick_hilja(delta: float) -> void:
	if _phase == "loppu":
		return
	var d := _hilja_to - _hilja_x
	if absf(d) > 0.01:
		_hilja_x += signf(d) * minf(absf(d), 0.55 * delta)
		_hilja.position.x = _hilja_x
		_hilja.rotation.y = lerp_angle(_hilja.rotation.y, -PI / 2.0 if d > 0.0 else PI / 2.0, minf(1.0, delta * 9.0))
		if _hilja_anim != "Walk":
			_hilja_anim = "Walk"
			_hilja.play("Walk", 0.2)
		return
	_hilja.rotation.y = lerp_angle(_hilja.rotation.y, 0.0, minf(1.0, delta * 8.0))
	if _hilja_anim != "Idle":
		_hilja_anim = "Idle"
		_hilja.play("Idle", 0.25)
	if _phase == "palautus":
		return
	_hilja_t -= delta
	if _hilja_t <= 0.0:
		_hilja_t = _rng.randf_range(5.0, 8.5)
		var opts: Array[float] = []
		for s in HILJA_SLOTS:
			if absf(s - _hilja_x) > 0.05:
				opts.append(s)
		_hilja_to = opts[_rng.randi_range(0, opts.size() - 1)]
		if _bubble_t <= 0.0 and _rng.randf() < 0.6:
			_say(_hilja, HILJA_LINES[_rng.randi_range(0, HILJA_LINES.size() - 1)], 2.5)


func _timeout() -> void:
	if _phase == "varaus":
		_say(_maire, "Nyt on lähdettävä, Nuojualla odotetaan. Etsin Santun varauksen ensi viikoksi.", 5.0)
		Sfx.palaute("havio", -4.0)
	else:
		_say(_maire, "Aikataulu kutsuu. Ensi viikolla ehdit valita rauhassa.", 4.0)
	Sfx.play("horn", -10.0, 0.7)
	_finish()


func _finish() -> void:
	if _phase == "loppu":
		return
	_phase = "loppu"
	_r.aikaa = _t_left
	_busy = 0.8


func _end(q: bool) -> void:
	if _done:
		return
	_done = true
	_r.quit = q
	finished.emit(_r.duplicate())
	queue_free()


func quit() -> void:
	_end(true)


func _tick_bot(delta: float) -> void:
	_bot_t -= delta
	if _bot_t > 0.0 or _busy > 0.0:
		return
	_bot_t = 0.16
	match _phase:
		"palautus", "loppu":
			_bot_t = 0.8
			press("interact")
		"varaus":
			_bot_go(_target)
		"oma":
			_bot_go(Vector2i(13, 0))  # Seitsemän veljestä ylähyllyltä (ylin rivi ei jää Hiljan taakse)


func _bot_go(to: Vector2i) -> void:
	if _cur.y != to.y:
		press("back" if to.y > _cur.y else "forward")
	elif _cur.x != to.x:
		press("right" if to.x > _cur.x else "left")
	elif blocked(_cur.x, _cur.y):
		press("bell")
		_bot_t = 0.5
	else:
		press("interact")


func _animate(delta: float) -> void:
	var active := _phase == "varaus" or _phase == "oma"
	for r in ROWS:
		for c in COLS:
			var b: Dictionary = _books[r][c]
			if bool(b.taken):
				continue
			var want := 1.0 if active and _cur == Vector2i(c, r) else 0.0
			var p: float = move_toward(float(_pull[r][c]), want, delta * 7.0)
			_pull[r][c] = p
			var n: Node3D = b.node
			n.position.z = -0.075 + 0.075 * p
			n.position.y = ROW_Y[r] + 0.012 * p
			n.rotation.x = 0.1 * p


func _update_keys() -> void:
	match _phase:
		"palautus":
			_keys.set_text("%s laske lainat tiskille   %s poistu" % [Settings.cap("interact"), Settings.cap("mount")])
		"varaus":
			_keys.set_text("%s %s kirja   %s ota hyllystä   %s \"anteeksi\"   %s poistu" % [Settings.pair("left", "right"),
				Settings.pair("forward", "back"), Settings.cap("interact"), Settings.cap("bell"), Settings.cap("mount")])
		"oma":
			_keys.set_text("%s %s kirja   %s lainaa tämä   %s \"anteeksi\"   %s en lainaa mitään" % [Settings.pair("left", "right"),
				Settings.pair("forward", "back"), Settings.cap("interact"), Settings.cap("bell"), Settings.cap("jump")])
		_:
			_keys.set_text("%s nouse autosta" % Settings.cap("interact"))


# --- Käyttöliittymä ---------------------------------------------------------------------------------------------

func _font() -> Font:
	return ThemeDB.fallback_font


func _text(s: String, pos: Vector2, size: int, col: Color, w := -1.0, align := HORIZONTAL_ALIGNMENT_LEFT) -> void:
	_hud_c.draw_string(_font(), pos + Vector2(1, 1), s, align, w, size, Color(0, 0, 0, 0.7))
	_hud_c.draw_string(_font(), pos, s, align, w, size, col)


func _panel(r: Rect2, col := Color(0.06, 0.07, 0.09, 0.82), radius := 10) -> void:
	var sb := StyleBoxFlat.new()
	sb.bg_color = col
	sb.set_corner_radius_all(radius)
	sb.border_color = Color(1, 1, 1, 0.16)
	sb.set_border_width_all(1)
	sb.shadow_color = Color(0, 0, 0, 0.35)
	sb.shadow_size = 5
	_hud_c.draw_style_box(sb, r)


func _wrap(s: String, size: int, width: float) -> Array[String]:
	var out: Array[String] = []
	var cur := ""
	for word in s.split(" "):
		var t := (cur + " " + word).strip_edges()
		if _font().get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x > width and cur != "":
			out.append(cur)
			cur = word
		else:
			cur = t
	if cur != "":
		out.append(cur)
	return out


func _tehtava() -> String:
	match _phase:
		"palautus":
			return "Palauta Santun lainat"
		"varaus":
			return "Etsi Santun varaus: %s" % varaus_nimi
		"oma":
			return "Lainaa itsellesi kirja ennen lähtöä"
	return ""


func _draw_hud() -> void:
	var sz := _hud_c.size
	# Yläpalkki hyllyn yläpuolella (katon reunan kohdalla): aika, tehtävä ja vihjeiden määrä.
	_panel(Rect2(12, 6, sz.x - 24, 38), Color(0.06, 0.07, 0.09, 0.86), 8)
	_text("KIRJASTOAUTO", Vector2(26, 32), 18, Color(1, 0.9, 0.6))
	var bx := 176.0
	var frac := clampf(_t_left / TIME, 0.0, 1.0)
	_hud_c.draw_rect(Rect2(bx, 18, 150, 12), Color(1, 1, 1, 0.14))
	_hud_c.draw_rect(Rect2(bx, 18, 150 * frac, 12), Color(0.4, 0.75, 0.4).lerp(Color(0.9, 0.3, 0.25), 1.0 - frac))
	_text("lähtöön %d s" % ceili(_t_left), Vector2(bx + 160, 32), 16, Color(0.92, 0.92, 0.92))
	_text(_tehtava(), Vector2(bx + 280, 32), 18, Color(1, 1, 1))
	if _phase == "varaus" or int(_r.vaarat) > 0:
		_text("vääriä %d" % int(_r.vaarat), Vector2(sz.x - 130, 32), 16, Color(0.92, 0.92, 0.92))
	# Valitun kirjan lappu kirjan yllä.
	if _phase == "varaus" or _phase == "oma":
		var b := _book(_cur)
		if not bool(b.taken):
			var top := _cam.unproject_position(Vector3(X0 + (_cur.x + 0.5) * BOOK_W, ROW_Y[_cur.y] + float(b.h) + 0.03, 0.08))
			var label := String(b.nimi) if String(b.tekija) == "" else "%s: %s" % [String(b.tekija), String(b.nimi)]
			var peitossa := blocked(_cur.x, _cur.y)
			if peitossa:
				label = "Hilja on edessä"
			var tw := _font().get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, 17).x + 22.0
			var rr := Rect2(clampf(top.x - tw / 2.0, 8.0, sz.x - tw - 8.0), maxf(top.y - 34.0, 48.0), tw, 28.0)
			_panel(rr, Color(0.5, 0.2, 0.15, 0.95) if peitossa else Color(0.98, 0.96, 0.86, 0.97), 6)
			_hud_c.draw_string(_font(), rr.position + Vector2(11, 20), label, HORIZONTAL_ALIGNMENT_LEFT, -1, 17,
				Color(1, 1, 1) if peitossa else Color(0.12, 0.1, 0.08))
	# Puhekupla puhujan pään yllä.
	if _bubble_t > 0.0 and _bubble != "" and is_instance_valid(_bubble_node) and _phase != "loppu":
		var hp: Vector3 = _bubble_node.global_position + Vector3(0, _bubble_h, 0)
		var sp := _cam.unproject_position(hp)
		var lines := _wrap(_bubble, 18, 300.0)
		var bw := 324.0
		var bh := 14.0 + lines.size() * 22.0
		var brc := Rect2(clampf(sp.x - bw / 2.0, 10.0, sz.x - bw - 10.0), clampf(sp.y - bh - 18.0, 50.0, sz.y - 200.0), bw, bh)
		if brc.end.y > sp.y - 6.0:  # ei mahdu pään ylle: kupla pään viereen oikealle
			brc.position = Vector2(clampf(sp.x + 70.0, 10.0, sz.x - bw - 10.0), 52.0)
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color(0.96, 0.96, 0.92)
		sb.set_corner_radius_all(14)
		sb.border_color = Color(0.1, 0.1, 0.12)
		sb.set_border_width_all(2)
		_hud_c.draw_style_box(sb, brc)
		var tip := Vector2(clampf(sp.x, brc.position.x + 20.0, brc.end.x - 20.0), brc.end.y)
		if brc.position.x > sp.x:
			tip = Vector2(brc.position.x, clampf(sp.y, brc.position.y + 14.0, brc.end.y - 14.0))
			_hud_c.draw_colored_polygon(PackedVector2Array([tip + Vector2(1, -8), tip + Vector2(1, 8), sp + Vector2(34, 0)]), Color(0.96, 0.96, 0.92))
		else:
			_hud_c.draw_colored_polygon(PackedVector2Array([tip + Vector2(-9, -1), tip + Vector2(9, -1), Vector2(sp.x, maxf(sp.y - 4.0, tip.y + 6.0))]),
				Color(0.96, 0.96, 0.92))
		for i in lines.size():
			_hud_c.draw_string(_font(), Vector2(brc.position.x + 12, brc.position.y + 22 + i * 22.0), lines[i], HORIZONTAL_ALIGNMENT_LEFT, -1, 18,
				Color(0.1, 0.1, 0.12))
	if _phase == "loppu":
		var cw := 520.0
		var cr := Rect2((sz.x - cw) / 2.0, sz.y * 0.24, cw, 214.0)
		_panel(cr, Color(0.05, 0.06, 0.08, 0.93))
		_text("KIRJASTOAUTO LÄHTEE", Vector2(cr.position.x, cr.position.y + 40), 26, Color(1, 0.9, 0.6), cw, HORIZONTAL_ALIGNMENT_CENTER)
		var rows: Array[String] = ["Santun lainat palautettu"]
		rows.append("Santun varaus mukana: %s" % varaus_nimi if bool(_r.varaus) else "Santun varaus jäi löytymättä (%s)" % varaus_nimi)
		rows.append("Oma laina: %s" % String(_r.oma) if String(_r.oma) != "" else "Et lainannut itsellesi mitään")
		rows.append("Vääriä kirjoja %d" % int(_r.vaarat))
		for i in rows.size():
			_text(rows[i], Vector2(cr.position.x, cr.position.y + 84 + i * 28.0), 18,
				Color(0.5, 1, 0.55) if i == 1 and bool(_r.varaus) else (Color(1, 0.5, 0.45) if i == 1 else Color(0.9, 0.9, 0.9)), cw,
				HORIZONTAL_ALIGNMENT_CENTER)


# --- Testi ------------------------------------------------------------------------------------------------------

func phase() -> String:
	return _phase


func target() -> Vector2i:
	return _target


func cursor() -> Vector2i:
	return _cur


func set_cursor(col: int, row: int) -> void:
	_cur = Vector2i(clampi(col, 0, COLS - 1), clampi(row, 0, ROWS - 1))


func hints() -> int:
	return _hints


func time_left() -> float:
	return _t_left


func set_time(t: float) -> void:
	_t_left = t


func bubble() -> String:
	return _bubble if _bubble_t > 0.0 else ""


func hilja_to(slot: int) -> void:
	_hilja_to = HILJA_SLOTS[slot]
	_hilja_t = 30.0


func cam() -> Camera3D:
	return _cam


## Kirjan selän leveys ruudulla (px).
func book_px() -> float:
	var a := _cam.unproject_position(Vector3(X0, ROW_Y[1] + 0.1, 0.0))
	var b := _cam.unproject_position(Vector3(X0 + BOOK_W, ROW_Y[1] + 0.1, 0.0))
	return a.distance_to(b)


func hilja_still() -> bool:
	return absf(_hilja_to - _hilja_x) <= 0.01


func busy() -> bool:
	return _busy > 0.0


func wrongs() -> int:
	return int(_r.vaarat)
