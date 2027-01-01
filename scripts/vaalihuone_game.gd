extends CanvasLayer
## Vaalihuoneen vahtimestari (#111 idea 5, main.gd _start_vaalihuone): EU-kansanäänestys 16.10.1994 Vaalan kunnantalolla.
## Oma 3D-lavastus SubViewportissa (CLAUDE.md malli 2): kunnantalon sali vaalihuoneena. Sisäkuvaa ei ole, joten sali on
## keksitty: vaalilautakunnan pöytä, vaaliluettelo, leimasin, kaksi verhollista äänestyskoppia takaseinällä, sinetöity
## vaaliuurna, Suomen lippu ja VAALIHUONE-kyltit. Kamera on lautakunnan takana: pelaajan selkä, äänestäjän kasvot, jono
## vasemmalla ja kopit takana. Salin kuori ja kalusteet rakennetaan vaalisali.gd:n osista (esikuvat ja lähteet siellä).
## Kulku: äänestäjä tulee pöydän eteen ja näyttää henkilötodistuksen (kortti oikealla alhaalla); vasemmalla alhaalla on
## vaaliluettelon aukeama. Toiminto = anna äänestyslippu, taakse = käännytä. Lipun saa, jos (1) nimi on Vaalan
## äänestysalueen luettelossa (alle 18-vuotiaat ja toisen äänestysalueen asukkaat eivät ole), (2) ei merkintää
## ennakkoäänestyksestä ja (3) henkilöllisyys selviää: todistuksessa on sama nimi (ei puolison passia) tai lautakunta
## tuntee äänestäjän (Reiska, Helvi-mummo). Hyväksytty menee
## vapaaseen koppiin, palaa leimalle (hyppy = leimaa, kun leimasin on lipun kohdalla) ja pudottaa lipun uurnaan.
## Vaalisalaisuus: peli ei näytä, miten kukaan äänestää.
## Kehys: pöytä x-suunnassa z = 0:ssa, lautakunta +Z-puolella kasvot -Z:aan, äänestäjät -Z-puolella, ovi vasemmalla (-X).
## Esikuva: kansanäänestys 16.10.1994, koko maa kyllä 56,9 %, Kainuun läänissä ei 64,45 %
## (en.wikipedia 1994 Finnish European Union membership referendum). Keksittyä: äänestyspaikka (kunnantalo on arvaus),
## sali, henkilöt ja nimet, säännöt yksinkertaistettuina, leimausmekaniikka, palkkio ja se, että ohikulkija pääsee
## vahtimestariksi.
## finished(r): {quit, oikein, vaalivirheet, valitukset, menetetyt, siistit, sutut, pisteet, arvosana, palkka}.

signal finished(r: Dictionary)

const Kyltit := preload("res://scripts/kyltit.gd")
const OHJAIN := {"kyyti": "back"}  # peliohjain: X leimaa ja Y käännyttää
const B := preload("res://scripts/build.gd")
const K := preload("res://scripts/kalusteet.gd")
const S := preload("res://scripts/sisustus.gd")
const Ravintola := preload("res://scripts/ravintola.gd")
const Sali := preload("res://scripts/vaalisali.gd")
const Looks := preload("res://scripts/looks.gd")

const DESK := Vector3(0.55, 0, -1.05)
const STAMP := Vector3(1.75, 0, -1.05)
const URN_SPOT := Vector3(3.45, 0, -1.95)
const URN := Vector3(3.45, 0, -0.95)
const DOOR := Vector3(-6.0, 0, -2.7)
const BOOTHS: Array[Vector3] = [Vector3(1.9, 0, -4.95), Vector3(3.5, 0, -4.95)]  # kopin suuaukon keskikohta
const BOOTH_IN := Vector3(0, 0, -0.3)  # seisomapaikka kopissa: vartalo verhon (z +0,25) ja hyllyn (etureuna z -0,49) välissä
const ME_POS := Vector3(-0.25, 0, 0.8)
const PJ_POS := Vector3(-1.1, 0, 0.8)
const WALK := 1.55
const PATIENCE := 18.0     # pöydän edessä odottavan kärsivällisyys (s)
const STAMP_HZ := 0.9      # leimasimen heilunta (jaksoa/s)
const STAMP_ZONE := 0.38   # osuma-alue (|x| < tämä, asteikko -1..1)
const MAX_QUEUE := 5
const PALKKA := {"Kiitettävä": 35, "Hyvä": 28, "Välttävä": 20}
const REISKA := {"kuka": "reiska", "shirt": Color(0.2, 0.3, 0.5), "pants": Color(0.2, 0.3, 0.5), "shoes": Color(0.2, 0.15, 0.1), "shoe": "saapas",
	"hair": "Hair_Buzzed", "hair_color": Color(0.5, 0.35, 0.2), "beard": true, "height": 1.78, "belly": 0.5}  # rikos/getaway.gd REISKA_LOOK
const GREY := Color(0.76, 0.76, 0.74)
## Äänestäjät: nimi, syntymävuosi, kotikunnan äänestysalue, todistus ("" = ei ole), tuttu lautakunnalle, luettelossa,
## äänestänyt ennakkoon, repliikki, ulkoasu. "kortti" = todistus on toisen henkilön (kortissa näkyvä etunimi ja vuosi).
const VAKI: Array[Dictionary] = [
	{"suku": "Korhonen", "etu": "Aune", "synt": 1928, "alue": "Vaala", "tod": "passi", "tuttu": false, "luet": true, "enn": false,
		"sano": "Päivää. Ensimmäisen kerran äänestetään tämmöisestä asiasta.", "look": {"model": "female", "shirt": Color(0.5, 0.3, 0.45), "pants": Color(0.25, 0.25, 0.3),
		"hair": "Hair_Buns", "old": true, "hair_color": GREY, "height": 1.6, "belly": 0.5}},
	{"suku": "Huotari", "etu": "Pentti", "synt": 1935, "alue": "Vaala", "tod": "ajokortti", "tuttu": false, "luet": true, "enn": false,
		"sano": "Tässä kortti. Jono oli pitempi kuin lihatiskillä.", "look": {"shirt": Color(0.4, 0.42, 0.36), "pants": Color(0.22, 0.2, 0.18),
		"hair": "Hair_SimpleParted", "iakas": true, "hair_color": GREY, "height": 1.74, "belly": 0.6}},
	{"suku": "Moilanen", "etu": "Jari", "synt": 1977, "alue": "Vaala", "tod": "ajokortti", "tuttu": false, "luet": false, "enn": false,
		"sano": "Mä täytän kaheksantoista ihan kohta. Eikö se riitä?", "look": {"shirt": Color(0.1, 0.1, 0.12), "pants": Color(0.4, 0.5, 0.7),
		"hair": "Hair_Long", "hair_color": Color(0.25, 0.18, 0.1), "height": 1.76, "belly": 0.0}},
	{"suku": "Heikkinen", "etu": "Reijo", "synt": 1951, "alue": "Vaala", "tod": "", "tuttu": true, "luet": true, "enn": false,
		"sano": "Reiska tässä. Lompakko jäi mopon tankolaukkuun, mutta kyllähän te minut tunnette.", "look": REISKA},
	{"suku": "Kemppainen", "etu": "Sirkka", "synt": 1940, "alue": "Vaala", "tod": "passi", "tuttu": false, "luet": true, "enn": true,
		"sano": "Kävin jo postissa ennakkoon, mutta tulin varmuuden vuoksi uudestaan.", "look": {"model": "female", "shirt": Color(0.75, 0.6, 0.3),
		"pants": Color(0.3, 0.25, 0.2), "hair": "Hair_SimpleParted", "hair_color": Color(0.6, 0.45, 0.3), "height": 1.63, "belly": 0.4}},
	{"suku": "Leinonen", "etu": "Anna-Liisa", "synt": 1949, "alue": "Vaala", "tod": "ajokortti", "tuttu": false, "luet": true, "enn": false,
		"sano": "Hyvää päivää. Onko kopissa kynä?", "look": {"model": "female", "shirt": Color(0.28, 0.5, 0.55), "pants": Color(0.2, 0.2, 0.25),
		"hair": "Hair_Buns", "hair_color": Color(0.5, 0.25, 0.14), "height": 1.66, "belly": 0.3}},
	{"suku": "Karjalainen", "etu": "Tuula", "synt": 1958, "alue": "Säräisniemi", "tod": "ajokortti", "tuttu": false, "luet": false, "enn": false,
		"sano": "Olin kaupalla, niin ajattelin äänestää tässä samalla reissulla.", "look": {"model": "female", "shirt": Color(0.85, 0.35, 0.35),
		"pants": Color(0.2, 0.25, 0.45), "hair": "Hair_Long", "hair_color": Color(0.8, 0.68, 0.4), "height": 1.68, "belly": 0.2}},
	{"suku": "Väisänen", "etu": "Marko", "synt": 1975, "alue": "Vaala", "tod": "ajokortti", "tuttu": false, "luet": true, "enn": false,
		"sano": "Eka kerta. Mihin tää lappu sitten laitetaan?", "look": {"shirt": Color(0.2, 0.45, 0.3), "pants": Color(0.35, 0.4, 0.55),
		"hair": "Hair_Buzzed", "hair_color": Color(0.35, 0.25, 0.15), "height": 1.82, "belly": 0.05}},
	{"suku": "Tolonen", "etu": "Veikko", "synt": 1962, "alue": "Vaala", "tod": "", "tuttu": false, "luet": true, "enn": false,
		"sano": "Papereita ei nyt ole mukana. Muutin tänne vasta kesällä.", "look": {"shirt": Color(0.55, 0.5, 0.4), "pants": Color(0.2, 0.2, 0.22),
		"hair": "Hair_SimpleParted", "hair_color": Color(0.2, 0.15, 0.1), "height": 1.8, "belly": 0.35}},
	{"suku": "Kinnunen", "etu": "Helvi", "synt": 1931, "alue": "Vaala", "tod": "", "tuttu": true, "luet": true, "enn": false,
		"sano": "Voi voi, käsilaukku jäi eteisen pöydälle. Minä olen se Helvi kirkkokuorosta.", "look": {"model": "female", "shirt": Color(0.6, 0.62, 0.75),
		"pants": Color(0.3, 0.3, 0.34), "hair": "Hair_Buns", "old": true, "hair_color": GREY, "height": 1.56, "belly": 0.55}},
	{"suku": "Juntunen", "etu": "Seppo", "synt": 1955, "alue": "Vaala", "tod": "passi", "tuttu": false, "luet": true, "enn": false,
		"kortti": {"etu": "Maire", "synt": 1957}, "sano": "Seppo Juntunen. Passi käy? Hyvä, navetalle pitää ehtiä.", "look": {"shirt": Color(0.6, 0.25, 0.2), "pants": Color(0.25, 0.3, 0.25),
		"hair": "Hair_Buzzed", "hair_color": Color(0.45, 0.35, 0.25), "height": 1.77, "belly": 0.5}},
	{"suku": "Mustonen", "etu": "Niina", "synt": 1978, "alue": "Vaala", "tod": "passi", "tuttu": false, "luet": false, "enn": false,
		"sano": "Äiti sanoi, että kaikkien pitää äänestää. Mulla on passi.", "look": {"model": "female", "shirt": Color(0.9, 0.5, 0.75),
		"pants": Color(0.12, 0.12, 0.14), "hair": "Hair_Long", "hair_color": Color(0.15, 0.1, 0.08), "height": 1.62, "belly": 0.0}},
	{"suku": "Härkönen", "etu": "Olavi", "synt": 1944, "alue": "Vaala", "tod": "ajokortti", "tuttu": false, "luet": true, "enn": true,
		"sano": "Äänestin jo ennakkoon, mutta tulin mieleen toiset ajatukset. Saisiko uuden lipun?", "look": {"shirt": Color(0.3, 0.32, 0.4),
		"pants": Color(0.18, 0.18, 0.2), "hair": "Hair_SimpleParted", "hair_color": Color(0.55, 0.55, 0.52), "height": 1.72, "belly": 0.7}},
	{"suku": "Karppinen", "etu": "Raili", "synt": 1952, "alue": "Vaala", "tod": "ajokortti", "tuttu": false, "luet": true, "enn": false,
		"sano": "Päivää. Tämä on sitten historiallinen päivä, sanoi radio.", "look": {"model": "female", "shirt": Color(0.4, 0.55, 0.35),
		"pants": Color(0.3, 0.25, 0.22), "hair": "Hair_SimpleParted", "hair_color": Color(0.4, 0.28, 0.18), "height": 1.65, "belly": 0.35}},
]
## Luettelon muut nimet (täytettä aukeamalle): [suku, etu, synt, ennakkoon].
const MUUT: Array = [["Heikkinen", "Aino", 1926, true], ["Huovinen", "Kalevi", 1938, false], ["Kemppainen", "Arvo", 1936, false], ["Kinnunen", "Tauno", 1929, true],
	["Korhonen", "Erkki", 1947, false], ["Leinonen", "Pertti", 1946, true], ["Moilanen", "Ritva", 1953, false], ["Mustonen", "Hannu", 1950, false],
	["Juntunen", "Maire", 1957, false], ["Karppinen", "Timo", 1949, true], ["Tolonen", "Liisa", 1960, false], ["Väisänen", "Eila", 1951, false],
	["Härkönen", "Kaarina", 1945, false], ["Karjalainen", "Matti", 1933, false], ["Huotari", "Elma", 1937, true], ["Pikkarainen", "Urho", 1922, false]]

var bot := false
var auto := false  # testi: ei näppäimistöä eikä bottia, syöte press():llä
var rng := RandomNumberGenerator.new()

var _vp: SubViewport
var _stage: Node3D
var _cam: Camera3D
var _cam_fix: Array[Vector3] = []
var _hud_c: Control
var _keys: Control
var _me: Node3D
var _pj: Node3D
var _curtain: Array[Node3D] = []
var _stamp_prop: Node3D
var _luettelo: Array = []      # [suku, etu, synt, enn] aakkosjärjestyksessä
var _order: Array[int] = []    # äänestäjien tulojärjestys (indeksit VAKI:in)
var _next := 0
var _spawn_t := 1.5
var _voters: Array = []        # {i, d, node, tila, path, yaw, t, booth, lippu}
var _booth_free: Array[bool] = [true, true]
var _t := 0.0
var _oikein := 0
var _vaalivirheet := 0
var _valitukset := 0
var _menetetyt := 0
var _siistit := 0
var _sutut := 0
var _busy := 0.0
var _done := false
var _lopussa := false
var _loppu_t := 0.0
var _bubble := ""
var _bubble_t := 0.0
var _bubble_who: Node3D
var _line := ""                # pöydän edessä olevan repliikki
var _line_t := 0.0
var _note := ""
var _note_t := 0.0
var _note_col := Color(1, 0.95, 0.8)
var _shake := 0.0
var _stamp_x := 0.0
var _stamp_anim := 0.0
var _me_x := ME_POS.x


func _ready() -> void:
	add_to_group("minipeli")
	Syote.hiiri_peliin(self)
	layer = 7
	if rng.seed == 0:
		rng.randomize()
	var svc := SubViewportContainer.new()
	svc.set_anchors_preset(Control.PRESET_FULL_RECT)
	svc.stretch = true
	svc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(svc)
	_vp = SubViewport.new()
	_vp.own_world_3d = true
	_vp.msaa_3d = Viewport.MSAA_2X
	_vp.size = Vector2i(get_viewport().get_visible_rect().size)
	svc.add_child(_vp)
	_stage = Node3D.new()
	_vp.add_child(_stage)
	_build_room()
	_build_props()
	_build_staff()
	_build_lists()
	_cam = Camera3D.new()
	_cam.fov = 55.0
	_stage.add_child(_cam)
	_cam.current = true
	_place_cam()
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
	_say(_pj, "Vaalihuone on auki. Katso todistus ja luettelo: lippu vain sille, jolla on äänioikeus täällä.", 7.0)


# --- Lavastus -------------------------------------------------------------------------------------------------------

func _plate(text: String, pos: Vector3, yaw: float, hgt: float, bg: Color, fg: Color) -> void:
	var p := B.sign_plate(_stage, text, bg, fg, 0.3, 44, fg, "virallinen", {"ruuvit": 0.0})
	Kyltit.skaalaa(p, hgt / float(p.get_meta("height")))
	p.position = pos
	p.rotation.y = yaw
	p.set_meta("liikkuu", true)  # kyltti jää omaksi solmukseen, kun lavastus yhdistetään (S.yhdista)


## Sali: kuori ja kalusteiden rakentajat ovat vaalisali.gd:ssä (esikuvat ja lähteet siellä), paikat tässä. Mitat ennallaan: takaseinä
## z = -5,9, vasen x = -6,6, oikea x = 6,0, etuseinä z = 2,8, katto 3,2.
func _build_room() -> void:
	var we := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.7, 0.78, 0.85)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.95, 0.92, 0.86)
	env.ambient_light_energy = 0.55
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	we.environment = env
	_stage.add_child(we)
	# Kattovalo: loisteputkivalaisimien yhteisvalo suoraan alas (auringon tilalla, joka olisi piirtänyt ikkunoista kirkkaat läikät
	# parkettiin). Siitä tulevat varjot pöydän, tuolien ja hahmojen alle. Suoraan alas osoittava valo ei osu seiniin, joten listat,
	# kyltit ja verhotanko eivät piirrä seiniin viiruja. Katto ja valaisimet eivät heitä varjoa (Sali.kuori).
	var kattovalo := DirectionalLight3D.new()
	kattovalo.rotation_degrees = Vector3(-90, 0, 0)
	# OpenGL-piirto lisää varjostavan valon omalla kierroksellaan sRGB-arvoina, joten sama voimakkuus näkyy siinä paljon kirkkaampana
	# (0,35 poltti parketin keltaiseksi): pienempi arvo antaa suunnilleen saman varjon kuin Vulkan.
	kattovalo.light_energy = 0.1 if RenderingServer.get_current_rendering_method() == "gl_compatibility" else 0.35
	kattovalo.light_color = Color(1.0, 0.97, 0.9)
	kattovalo.shadow_enabled = true
	kattovalo.shadow_blur = 2.0
	kattovalo.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	kattovalo.directional_shadow_max_distance = 18.0
	_stage.add_child(kattovalo)
	# Yleisvalo: kaksi näkymätöntä valoa kuten ennen; näkyvät valaisimet ovat alakaton loisteputkivalaisimet (Sali.kuori).
	for lp: Vector3 in [Vector3(-3.0, 3.0, -2.5), Vector3(2.5, 3.0, -2.5)]:
		var ol := OmniLight3D.new()
		ol.position = lp
		ol.omni_range = 9.0
		ol.light_energy = 0.8
		ol.light_color = Color(1.0, 0.95, 0.85)
		_stage.add_child(ol)
	Sali.kuori(_stage)
	Sali.maisema(_stage)
	var taka := Vector3(0, 0, 1)
	var vasen := Vector3(1, 0, 0)
	var oikea := Vector3(-1, 0, 0)
	var etu := Vector3(0, 0, -1)
	# Takaseinä: kello ja äänestysohje ikkunoiden ja koppien välissä, kunnan vaakuna (keksitty) koppien ja lipun välissä.
	S.aseta(_stage, S.kello(0.16, 14.0 * 60.0 + 20.0), Vector3(1.0, 2.5, Sali.ZT), taka)
	S.aseta(_stage, S.aikataulu("ÄÄNESTYSOHJE", Vector2(0.4, 0.58), Color(0.12, 0.2, 0.4), 3), Vector3(0.99, 1.72, Sali.ZT), taka)
	S.aseta(_stage, Sali.vaakuna(0.46), Vector3(5.12, 2.55, Sali.ZT), taka)
	# Vasen seinä: sammutin, katkaisija ja kuulutus oven etupuolella, viherkasvi takanurkassa.
	S.aseta(_stage, S.sammutin(), Vector3(Sali.XV, 1.02, -1.45), vasen)
	S.aseta(_stage, S.sahko(1), Vector3(Sali.XV, 1.14, -1.86), vasen)
	S.aseta(_stage, S.aikataulu("KUULUTUS", Vector2(0.45, 0.62), Color(0.15, 0.15, 0.18), 5), Vector3(Sali.XV, 1.62, -0.55), vasen)
	S.aseta(_stage, S.lattiakasvi(0, 1.5, 3), Vector3(-6.08, 0, -5.36))
	# Oikea seinä: odotustuolit, ilmoitustaulu ja kieltotaulu; uurnalta ovelle kuljetaan z -1,9…-3,0 ja x alle 3,9, joten tuolit
	# (x yli 5,2) eivät ole reitillä.
	for i in 4:
		S.aseta(_stage, Ravintola.tuoli(1, Sali.PUU, Color(0.2, 0.36, 0.3)), Vector3(5.62, 0, -4.1 + i * 0.55), oikea)
	S.aseta(_stage, S.ilmoitustaulu(Vector2(1.3, 0.8), 7, "KUULUTUKSET"), Vector3(Sali.XO, 1.75, -3.28), oikea)
	S.aseta(_stage, S.tietojuliste("TUPAKOINTI KIELLETTY", 5, Color(0.97, 0.97, 0.94), Color(0.8, 0.1, 0.1), Vector2(0.3, 0.4), {"kehys": Color(0.85, 0.85, 0.83)}),
		Vector3(Sali.XO, 1.75, -1.9), oikea)
	S.aseta(_stage, Ravintola.taulu(2, Vector2(0.9, 0.6)), Vector3(Sali.XO, 1.85, 0.3), oikea)
	S.aseta(_stage, S.sahko(0), Vector3(Sali.XO - Sali.PANEELI_T, 0.35, -1.2), oikea)
	# Etuseinän laidat (keskiosa on pelin kameran edessä: siinä saa olla vain yksipuolisia pintoja, ks. Sali.kuori).
	S.aseta(_stage, Ravintola.taulu(3, Vector2(0.8, 0.55)), Vector3(-4.9, 1.85, Sali.ZE), etu)
	S.aseta(_stage, Ravintola.taulu(0, Vector2(0.8, 0.55)), Vector3(4.6, 1.85, Sali.ZE), etu)
	_plate("ULOS", Vector3(-6.58, 2.48, -2.7), PI / 2.0, 0.16, Color(0.15, 0.45, 0.2), Color(0.97, 0.97, 0.95))
	_plate("VAALIHUONE  ·  VAALAN ÄÄNESTYSALUE", Vector3(-1.0, 2.98, -5.88), 0.0, 0.34, Color(0.12, 0.2, 0.4), Color(0.97, 0.97, 0.95))
	_plate("KANSANÄÄNESTYS 16.10.1994", Vector3(-3.5, 0.62, -5.84), 0.0, 0.26, Color(0.97, 0.97, 0.95), Color(0.1, 0.12, 0.2))


## Kalusteet samoissa kohdissa ja samoissa ulkomitoissa kuin ennen (pöytä, uurna, kopit, lippu, jonotolpat): pelin pysähdyspaikat ja
## kyltit nojaavat niihin. Lopuksi lavastus yhdistetään (S.yhdista); liikkuvat osat (leimasin, verhot) ja kyltit jäävät omiksi solmuikseen.
func _build_props() -> void:
	# Vaalilautakunnan pöytä: puinen kokouspöytä etulevyineen ja vihreä verka; verkan yläpinta 0,787.
	S.aseta(_stage, Sali.lautakunnan_poyta(), Vector3(0.3, 0, 0))
	var py := 0.787
	_plate("VAALILAUTAKUNTA", Vector3(0.3, 0.46, -0.42), PI, 0.13, Color(0.97, 0.97, 0.95), Color(0.1, 0.12, 0.2))
	# Vaaliluettelo avoimena pelaajan edessä, äänestysliput pinossa ja leimasin tyynyineen pöydän oikeassa päässä.
	S.aseta(_stage, Sali.luettelo(), Vector3(ME_POS.x, py, 0.05))
	var e := S.Era.new()
	e.laatikko(Vector3(0.16, 0.05, 0.22), Vector3(0.75, py + 0.025, 0.0), Color(0.93, 0.93, 0.9))
	for i in 3:  # päällimmäiset liput hieman vinossa
		e.laatikko(Vector3(0.16, 0.0015, 0.22), Vector3(0.75 + 0.004 * i, py + 0.0515 + 0.002 * i, 0.003 * i), Color(0.98, 0.98, 0.96), Vector3(0, -3.0 + 4.0 * i, 0))
	e.laatikko(Vector3(0.2, 0.02, 0.13), Vector3(1.45, py + 0.01, 0.12), Color(0.2, 0.22, 0.25))      # leimasintyynyn peltirasia
	e.laatikko(Vector3(0.17, 0.006, 0.1), Vector3(1.45, py + 0.021, 0.12), Color(0.2, 0.1, 0.42))     # tyyny
	e.laatikko(Vector3(0.2, 0.008, 0.13), Vector3(1.45, py + 0.004, -0.04), Color(0.26, 0.28, 0.31), Vector3(0, 6, 0))  # kansi vieressä
	e.laatikko(Vector3(0.14, 0.001, 0.07), Vector3(1.45, py + 0.0085, -0.04), Color(0.9, 0.88, 0.8), Vector3(0, 6, 0))
	# Kynät, puheenjohtajan paperit ja mappi, kahvit sekä sinetöintitarvikkeet. Pöydän kansi on x -2,0…2,6 ja z -0,425…0,425: termos
	# (säde 0,076, kahva z +0,093, nokka z -0,125) ja lautaset (säde 0,072) kokonaan sen päällä ja irti mapista (x -1,72…-1,38).
	for k: Array in [[Vector3(0.22, 0, 0.2), 70.0, Color(0.1, 0.2, 0.55)], [Vector3(-0.72, 0, 0.14), 110.0, Color(0.7, 0.1, 0.1)], [Vector3(1.12, 0, 0.22), 95.0, Color(0.1, 0.1, 0.12)]]:
		e.lierio(0.004, 0.004, 0.14, Vector3(k[0].x, py + 0.004, k[0].z), k[2], Vector3(90, k[1], 0), 6)
	e.laatikko(Vector3(0.3, 0.055, 0.27), Vector3(-1.55, py + 0.0275, -0.14), Color(0.12, 0.12, 0.14), Vector3(0, 8, 0))        # mappi
	e.laatikko(Vector3(0.3, 0.05, 0.004), Vector3(-1.55 + 0.019, py + 0.0275, -0.14 + 0.136), Color(0.9, 0.89, 0.84), Vector3(0, 8, 0))
	e.laatikko(Vector3(0.21, 0.004, 0.297), Vector3(-1.08, py + 0.002, 0.08), Color(0.97, 0.97, 0.94), Vector3(0, -5, 0))      # pöytäkirjalomake
	for i in 9:
		e.laatikko(Vector3(0.16, 0.001, 0.006), Vector3(-1.08 + 0.0022 * (i - 4), py + 0.0045, -0.03 + i * 0.026), Color(0.3, 0.3, 0.36), Vector3(0, -5, 0))
	Sali.termos(e, Vector3(-1.86, py, 0.2))
	Ravintola.kahvikuppi(e, Vector3(-1.45, py, 0.22), 200.0)
	Ravintola.kahvikuppi(e, Vector3(-1.86, py, -0.12), 130.0, Color(0.96, 0.95, 0.92), false)
	e.lierio(0.03, 0.03, 0.045, Vector3(2.1, py + 0.0225, -0.12), Color(0.9, 0.88, 0.8), Vector3.ZERO, 12)       # sinettinarun rulla
	e.lierio(0.036, 0.036, 0.004, Vector3(2.1, py + 0.002, -0.12), Color(0.55, 0.4, 0.25), Vector3.ZERO, 12)
	e.lierio(0.036, 0.036, 0.004, Vector3(2.1, py + 0.047, -0.12), Color(0.55, 0.4, 0.25), Vector3.ZERO, 12)
	e.laatikko(Vector3(0.1, 0.014, 0.016), Vector3(2.22, py + 0.007, 0.02), Color(0.68, 0.08, 0.08), Vector3(0, 25, 0))  # sinettilakka
	e.valmis(_stage, "PoydanTavarat")
	S.aseta(_stage, S.lehtipino(4, 5), Vector3(-0.78, py, -0.2))  # luettelon vasen reuna on x -0,57
	S.aseta(_stage, Sali.poytalippu(), Vector3(2.4, py, 0.12))
	_stamp_prop = Node3D.new()
	_stamp_prop.position = Vector3(1.75, 0.79, 0.05)
	_stamp_prop.set_meta("liikkuu", true)
	_stage.add_child(_stamp_prop)
	S.osa(_stamp_prop, B.cyl(0.036, 0.04, 0.012, 16), Vector3(0, 0.0065, 0), B.mat(Color(0.12, 0.1, 0.1)))  # kumilaatta
	S.osa(_stamp_prop, B.cyl(0.03, 0.036, 0.022, 16), Vector3(0, 0.0235, 0), K.rosteri())                    # hela
	S.osa(_stamp_prop, B.cyl(0.011, 0.02, 0.055, 12), Vector3(0, 0.062, 0), K.puu(Color(0.5, 0.3, 0.15), 1, 0.4))
	S.osa(_stamp_prop, B.sphere(0.028, 12), Vector3(0, 0.105, 0), K.puu(Color(0.5, 0.3, 0.15), 1, 0.4)).scale = Vector3(1.0, 0.85, 1.0)
	# Lautakunnan varatuolit pöydän päissä (lautakunta seisoo; tuolit ovat x -1,8 ja 2,25, puheenjohtajan ja pelaajan jalkojen
	# x -1,37…1,57 ulkopuolella) ja paperikori.
	for tx: float in [-1.8, 2.25]:
		S.aseta(_stage, Ravintola.tuoli(1, Sali.PUU, Color(0.2, 0.36, 0.3)), Vector3(tx, 0, 0.66), Vector3(0, 0, -1))
	S.aseta(_stage, S.roskakori(1), Vector3(-2.42, 0, 0.72))
	# Vaaliuurna: sinkitty peltilaatikko pikkupöydällä, kannessa rako, edessä salpa, riippulukko ja sinetti.
	S.aseta(_stage, Sali.uurna(), URN)
	_plate("VAALIUURNA", URN + Vector3(-0.05, 0.9, -0.216), PI, 0.11, Color(0.97, 0.97, 0.95), Color(0.1, 0.12, 0.2))
	# Äänestyskopit takaseinällä: mäntyrunko, levyseinät, kirjoitushylly kynineen ja verho tangossa.
	for k in BOOTHS.size():
		var bp: Vector3 = BOOTHS[k]
		S.aseta(_stage, Sali.koppi(), bp)
		var cur := Node3D.new()
		cur.position = bp + Vector3(-0.62, 0, 0.25)
		cur.set_meta("liikkuu", true)
		_stage.add_child(cur)
		Sali.koppiverho(cur)
		cur.scale.x = 0.3
		_curtain.append(cur)
		_plate("%d" % (k + 1), bp + Vector3(0, 2.2, 0.25), PI, 0.24, Color(0.97, 0.97, 0.95), Color(0.1, 0.12, 0.2))
	# Suomen lippu salossa takanurkassa ja jononauha tolppineen.
	S.aseta(_stage, Sali.lippu(), Vector3(5.4, 0, -5.3))
	for k in 4:
		var px := -1.3 - k * 1.5
		S.aseta(_stage, Sali.jonotolppa(), Vector3(px, 0, -0.75))
		if k < 3:
			Sali.jonokoysi(_stage, Vector3(px - 0.03, 0.9, -0.75), Vector3(px - 1.47, 0.9, -0.75))
	S.yhdista(_stage)


func _build_staff() -> void:
	_me = Looks.make(_stage, Looks.player())
	_me.position = ME_POS
	_me.play("Idle", 0.0)
	# Vaalilautakunnan puheenjohtaja (keksitty): jakkupuku ja silmälasit jäävät mallin varaan, harmaa nuttura.
	_pj = Looks.make(_stage, {"model": "female", "shirt": Color(0.3, 0.2, 0.35), "pants": Color(0.2, 0.18, 0.22), "hair": "Hair_Buns", "hair_color": GREY,
		"height": 1.64, "belly": 0.4})
	_pj.position = PJ_POS
	_pj.play("Idle", 0.0)


func _build_lists() -> void:
	for v: Dictionary in VAKI:
		if v.luet:
			_luettelo.append([v.suku, v.etu, v.synt, v.enn])
	for m: Array in MUUT:
		_luettelo.append(m)
	_luettelo.sort_custom(func(a: Array, b: Array) -> bool: return ("%s %s" % [a[0], a[1]]).naturalnocasecmp_to("%s %s" % [b[0], b[1]]) < 0)
	# Tulojärjestys: ensimmäinen on tavallinen, loput sekoitettu.
	var rest: Array[int] = []
	for i in range(1, VAKI.size()):
		rest.append(i)
	for i in range(rest.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var tmp := rest[i]
		rest[i] = rest[j]
		rest[j] = tmp
	_order = [0]
	_order.append_array(rest)


## Onko äänestäjällä oikeus äänestää täällä (pelin säännöt).
static func oikeus(v: Dictionary) -> bool:
	return bool(v.luet) and not bool(v.enn) and not v.has("kortti") and (String(v.tod) != "" or bool(v.tuttu))


static func syy(v: Dictionary) -> String:
	if not bool(v.luet):
		if int(v.synt) > 1976:
			return "Syntynyt %d: alle kahdeksantoistavuotias ei ole vaaliluettelossa." % int(v.synt)
		return "Nimeä ei ole Vaalan luettelossa: hän äänestää %s äänestysalueella." % ("Säräisniemen" if String(v.alue) == "Säräisniemi" else "oman kuntansa")
	if bool(v.enn):
		return "Luettelossa on merkintä: äänestänyt ennakkoon."
	if v.has("kortti"):
		return "Todistuksessa lukee %s %s: se ei ole hänen." % [v.kortti.etu, v.suku]
	if String(v.tod) == "" and not bool(v.tuttu):
		return "Ei todistusta, eikä lautakunta tunne häntä."
	return "Äänioikeus on kunnossa" + (": lautakunta tuntee hänet." if String(v.tod) == "" else ".")


# --- Kulku ----------------------------------------------------------------------------------------------------------

func _say(who: Node3D, t: String, secs := 4.0) -> void:
	_bubble = t
	_bubble_t = secs
	_bubble_who = who
	if who == _pj:
		_pj.play("Idle_Talking", 0.2)


func _notef(t: String, good: bool) -> void:
	_note = t
	_note_t = 2.2
	_note_col = Color(0.45, 1.0, 0.55) if good else Color(1.0, 0.45, 0.4)
	if not good:
		_shake = 0.3
		Sfx.palaute("virhe")


func _queue_pos(i: int) -> Vector3:
	return DESK if i == 0 else Vector3(-0.55 - 0.8 * i, 0, -1.4)


func _queue() -> Array:
	return _voters.filter(func(c: Dictionary) -> bool: return c.tila in ["jono", "tiski"])


## Pöydän edessä päätöstä odottava äänestäjä (tai tyhjä).
func current() -> Dictionary:
	for c: Dictionary in _voters:
		if c.tila == "tiski":
			return c
	return {}


func _at_stamp() -> Dictionary:
	for c: Dictionary in _voters:
		if c.tila == "leima":
			return c
	return {}


func _spawn() -> void:
	var d: Dictionary = VAKI[_order[_next]]
	_next += 1
	var n := Looks.make(_stage, d.look)
	n.position = DOOR + Vector3(-1.4, 0, 0)
	var c := {"d": d, "node": n, "tila": "jono", "path": [DOOR], "yaw": PI / 2.0, "t": 0.0, "booth": -1, "anim": ""}
	_voters.append(c)
	Sfx.play("door", -14.0, 1.1)


func _process(delta: float) -> void:
	_bubble_t -= delta
	_line_t -= delta
	_note_t -= delta
	_shake = maxf(0.0, _shake - delta)
	_busy = maxf(0.0, _busy - delta)
	if _bubble_t <= 0.0 and _pj.current() == "Idle_Talking":
		_pj.play("Idle", 0.3)
	if _done:
		return
	if not bot and not auto and Lopetus.pyydetty(not _lopussa):
		_end(not _lopussa)
		return
	if _lopussa:
		_loppu_t += delta
		if (bot and _loppu_t > 0.8) or (not bot and not auto and (Input.is_action_just_pressed("interact") or Syote.klikattu()) and _loppu_t > 1.0):
			_end(false)
			return
	else:
		_t += delta
		if bot:
			_tick_bot()
		elif not auto:
			for a in ["interact", "back", "jump"]:
				if Input.is_action_just_pressed(a):
					press(a)
			if Syote.klikattu():
				press("interact")
			elif Syote.klikattu("jump"):
				press("back")
		_tick_spawn(delta)
		_tick_voters(delta)
		_stamp_x = sin(_t * TAU * STAMP_HZ)
		if _next >= _order.size() and _voters.is_empty():
			_finish_day()
	_stamp_anim = maxf(0.0, _stamp_anim - delta * 3.0)
	if _busy <= 0.0 and _at_stamp().is_empty() and not _lopussa:
		_me_x = ME_POS.x  # leimauksen jälkeen takaisin luettelon ääreen
	_me.position.x = move_toward(_me.position.x, _me_x, delta * 3.5)
	_stamp_prop.position.y = 0.79 + 0.12 * sin(clampf(_stamp_anim, 0.0, 1.0) * PI) if _stamp_anim > 0.0 else 0.79
	_place_cam()
	_update_keys()
	_hud_c.queue_redraw()


func _tick_spawn(delta: float) -> void:
	if _next >= _order.size():
		return
	_spawn_t -= delta
	if _spawn_t <= 0.0 and _queue().size() < MAX_QUEUE:
		_spawn()
		var ruuhka := _next >= 5 and _next <= 10
		_spawn_t = rng.randf_range(3.0, 4.5) if ruuhka else rng.randf_range(6.5, 9.0)


func _go(c: Dictionary, pts: Array, yaw: float) -> void:
	c.path = pts
	c.yaw = yaw


func _anim(c: Dictionary, a: String) -> void:
	if c.anim != a:
		c.anim = a
		(c.node as Node3D).play(a, 0.2)


func _tick_voters(delta: float) -> void:
	# Jonon paikat: etummainen pöydän eteen, muut nauhan viereen.
	var q := _queue()
	for i in q.size():
		var c: Dictionary = q[i]
		var want := _queue_pos(i)
		if (c.path as Array).is_empty() and (c.node as Node3D).position.distance_to(want) > 0.05:
			_go(c, [want], PI if i == 0 else -PI / 2.0)
		elif not (c.path as Array).is_empty() and c.path[-1] != want and c.path[-1] != DOOR:
			c.path[-1] = want
			c.yaw = PI if i == 0 else -PI / 2.0
		if i == 0 and c.tila == "jono" and (c.path as Array).is_empty() and (c.node as Node3D).position.distance_to(DESK) < 0.06:
			c.tila = "tiski"
			c.t = 0.0
			_line = String(c.d.sano)
			_line_t = 6.0
	var k := 0
	while k < _voters.size():
		var c: Dictionary = _voters[k]
		var n: Node3D = c.node
		c.t = float(c.t) + delta
		var path: Array = c.path
		if not path.is_empty():
			var to: Vector3 = path[0]
			var dv := to - n.position
			var step := WALK * delta
			if dv.length() <= step:
				n.position = to
				path.remove_at(0)
				if path.is_empty():
					n.rotation.y = float(c.yaw)
			else:
				n.position += dv.normalized() * step
				n.rotation.y = lerp_angle(n.rotation.y, atan2(-dv.x, -dv.z), 0.25)
			_anim(c, "Walk")
		else:
			_anim(c, "Idle")
			match String(c.tila):
				"tiski":
					if float(c.t) > PATIENCE:
						_menetetyt += 1
						_notef("%s kyllästyi odottamaan ja lähti." % c.d.etu, false)
						_leave(c, [Vector3(DESK.x, 0, -2.7)])
				"koppiin":
					c.tila = "kopissa"
					c.t = 0.0
					c.dur = rng.randf_range(3.5, 5.5)
				"kopissa":
					if float(c.t) > float(c.dur) and _at_stamp().is_empty() and _voters.filter(func(o: Dictionary) -> bool: return o.tila == "leimalle").is_empty():
						c.tila = "leimalle"
						_booth_free[int(c.booth)] = true
						var bp: Vector3 = BOOTHS[int(c.booth)]
						_go(c, [bp + Vector3(0, 0, 1.2), Vector3(STAMP.x, 0, -2.4), STAMP], PI)
				"leimalle":
					c.tila = "leima"
					c.t = 0.0
				"uurnalle":
					c.tila = "ulos"
					Sfx.play("paperi", -8.0)
					_leave(c, [Vector3(3.45, 0, -3.0)])
				"ulos":
					n.queue_free()
					_voters.remove_at(k)
					continue
		k += 1
	for b in BOOTHS.size():
		var inside := _voters.any(func(o: Dictionary) -> bool: return o.tila == "kopissa" and int(o.booth) == b)
		_curtain[b].scale.x = move_toward(_curtain[b].scale.x, 1.0 if inside else 0.3, delta * 2.0)


func _leave(c: Dictionary, via: Array) -> void:
	if int(c.booth) >= 0 and c.tila in ["koppiin", "kopissa"]:
		_booth_free[int(c.booth)] = true
	c.tila = "ulos"
	var pts: Array = via.duplicate()
	pts.append(Vector3(-5.0, 0, -3.0))
	pts.append(DOOR)
	pts.append(DOOR + Vector3(-1.4, 0, 0))
	_go(c, pts, PI / 2.0)


## Näppäin (pelaaja, botti ja testi): interact = anna lippu, back = käännytä, jump = leimaa.
func press(action: String) -> void:
	if _done or _lopussa or _busy > 0.0:
		return
	if action == "jump":
		_do_stamp()
		return
	var c := current()
	if c.is_empty():
		return
	var d: Dictionary = c.d
	var ok := oikeus(d)
	_line_t = 0.0
	if action == "interact":
		if ok:
			var b := _booth_free.find(true)
			if b < 0:
				_note = "Molemmat kopit ovat varattuja: odota hetki."
				_note_t = 1.6
				_note_col = Color(1, 0.95, 0.8)
				return
			_oikein += 1
			_booth_free[b] = false
			c.booth = b
			c.tila = "koppiin"
			_me.restart("Interact", 0.1)
			_me_x = ME_POS.x
			Sfx.play("cloth", -10.0, 1.3)
			_notef("Lippu annettu: %s koppiin %d." % [d.etu, b + 1], true)
			var bp: Vector3 = BOOTHS[b]
			_go(c, [Vector3(DESK.x, 0, -2.4), bp + Vector3(0, 0, 1.2), bp + BOOTH_IN], 0.0)
		else:
			_vaalivirheet += 1
			_notef("Vaalivirhe!", false)
			_say(_pj, "Seis! %s" % syy(d), 5.0)
			_leave(c, [Vector3(DESK.x, 0, -2.7)])
		_busy = 0.5
	elif action == "back":
		if ok:
			_valitukset += 1
			_notef("Käännytit äänioikeutetun!", false)
			_say(_pj, "Voi ei. %s Tästä tulee valitus." % syy(d), 5.0)
		else:
			_oikein += 1
			_notef("Oikein käännytetty.", true)
			_say(_pj, syy(d), 4.0)
		_leave(c, [Vector3(DESK.x, 0, -2.7)])
		_busy = 0.5


func _do_stamp() -> void:
	var c := _at_stamp()
	if c.is_empty():
		return
	_me_x = 1.2
	_me.restart("Interact", 0.1)
	_stamp_anim = 1.0
	_busy = 0.4
	if absf(_stamp_x) < STAMP_ZONE:
		_siistit += 1
		_notef("Siisti leima.", true)
		Sfx.play("register", -10.0, 1.4)
	else:
		_sutut += 1
		_notef("Suttuinen leima: menköön.", false)
	c.tila = "uurnalle"
	_go(c, [Vector3(2.6, 0, -1.9), URN_SPOT], PI)


func _finish_day() -> void:
	_lopussa = true
	_loppu_t = 0.0
	_me_x = ME_POS.x
	Sfx.palaute("voitto" if grade() == "Kiitettävä" else "onnistuminen")
	_pj.play("Idle_Talking", 0.2)


func pisteet() -> int:
	return _oikein * 10 + _siistit * 3 - _vaalivirheet * 8 - _valitukset * 5 - _menetetyt * 5 - _sutut


static func max_pisteet() -> int:
	var hyv := 0
	for v: Dictionary in VAKI:
		if oikeus(v):
			hyv += 1
	return VAKI.size() * 10 + hyv * 3


func grade() -> String:
	var o := float(pisteet()) / float(max_pisteet())
	return "Kiitettävä" if o >= 0.88 and _vaalivirheet == 0 else "Hyvä" if o >= 0.6 else "Välttävä"


func result() -> Dictionary:
	var g := grade()
	return {"quit": false, "oikein": _oikein, "vaalivirheet": _vaalivirheet, "valitukset": _valitukset, "menetetyt": _menetetyt, "siistit": _siistit, "sutut": _sutut,
		"pisteet": pisteet(), "arvosana": g, "palkka": int(PALKKA[g])}


func _end(q: bool) -> void:
	if _done:
		return
	_done = true
	var r := result()
	r.quit = q
	if q:
		r.palkka = 0
	finished.emit(r)
	queue_free()


func quit() -> void:
	_end(true)


func _tick_bot() -> void:
	if _busy > 0.0:
		return
	if not _at_stamp().is_empty() and absf(_stamp_x) < STAMP_ZONE * 0.6:
		press("jump")
		return
	var c := current()
	if not c.is_empty() and float(c.t) > 1.2:
		if oikeus(c.d):
			if _booth_free.has(true):
				press("interact")
		else:
			press("back")


func _update_keys() -> void:
	if not _hud_c.visible:
		_keys.set_text("")
		return
	if _lopussa:
		_keys.set_text("%s jatka" % Settings.cap("interact", "Hiiri vasen"))
		return
	var osat: Array[String] = ["%s anna lippu" % Settings.cap("interact", "Hiiri vasen"), "%s käännytä" % Settings.cap("back", "Hiiri oikea")]
	if not _at_stamp().is_empty():
		osat.append("%s leimaa" % Settings.cap("jump"))
	osat.append("%s poistu" % Lopetus.cap())
	_keys.set_text("   ".join(osat))


# --- Näkymä -------------------------------------------------------------------------------------------------------

func _place_cam() -> void:
	if _cam_fix.size() == 2:
		_cam.look_at_from_position(_cam_fix[0], _cam_fix[1])
		return
	var sh := Vector3(randf_range(-1, 1), randf_range(-1, 1), 0) * _shake * 0.12
	_cam.look_at_from_position(Vector3(0.1, 3.05, 4.3) + sh, Vector3(0.2, 0.95, -2.2))


func _font() -> Font:
	return ThemeDB.fallback_font


func _text(s: String, pos: Vector2, size: int, col: Color, w := -1.0, align := HORIZONTAL_ALIGNMENT_LEFT) -> void:
	_hud_c.draw_string(_font(), pos, s, align, w, size, col)


func _panel(r: Rect2, col := Color(0.06, 0.07, 0.09, 0.86), radius := 10, border := Color(1, 1, 1, 0.16)) -> void:
	var sb := StyleBoxFlat.new()
	sb.bg_color = col
	sb.set_corner_radius_all(radius)
	sb.border_color = border
	sb.set_border_width_all(2)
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


var _kuplat: Array[Rect2] = []  # tällä ruudulla jo piirretyt puhekuplat


func _bubble_at(who: Node3D, text: String, fill: Color, min_y: float) -> void:
	var sz := _hud_c.size
	var head := who.global_position + Vector3(0, 1.95, 0)
	if _cam.is_position_behind(head):
		return
	var tip := _cam.unproject_position(head)
	var lines := _wrap(text, 18, 330.0)
	var w := 0.0
	for ln in lines:
		w = maxf(w, _font().get_string_size(ln, HORIZONTAL_ALIGNMENT_LEFT, -1, 18).x)
	w += 28.0
	var hgt := 14.0 + lines.size() * 23.0
	var br := Rect2(clampf(tip.x - w * 0.5, 10.0, sz.x - w - 10.0), maxf(min_y, tip.y - hgt - 26.0), w, hgt)
	for o: Rect2 in _kuplat:  # kaksi puhujaa yhtä aikaa: toinen kupla edellisen yläpuolelle tai viereen (V-751)
		if not br.grow(6.0).intersects(o):
			continue
		if o.position.y - hgt - 10.0 >= min_y:
			br.position.y = o.position.y - hgt - 10.0
		elif o.position.x - w - 10.0 >= 10.0 and tip.x < o.get_center().x:
			br.position.x = o.position.x - w - 10.0
		else:
			br.position.x = minf(o.end.x + 10.0, sz.x - w - 10.0)
	_kuplat.append(br)
	var base := Vector2(clampf(tip.x, br.position.x + 16.0, br.end.x - 16.0), br.end.y)
	_hud_c.draw_colored_polygon(PackedVector2Array([base + Vector2(-9, -1), base + Vector2(9, -1), Vector2(tip.x, maxf(tip.y, base.y + 6.0))]), fill)
	_panel(br, fill, 12, Color(0.1, 0.1, 0.12))
	for i in lines.size():
		_text(lines[i], br.position + Vector2(14, 24 + i * 23.0), 18, Color(0.1, 0.1, 0.12))


## Luettelon aukeama: seitsemän riviä sen kohdan ympäriltä, johon etsittävä sukunimi aakkosissa osuu.
func _luettelo_rows(d: Dictionary) -> Array:
	var key := "%s %s" % [d.suku, d.etu]
	var at := 0
	while at < _luettelo.size() and ("%s %s" % [_luettelo[at][0], _luettelo[at][1]]).naturalnocasecmp_to(key) < 0:
		at += 1
	var a := clampi(at - 3, 0, maxi(0, _luettelo.size() - 7))
	return _luettelo.slice(a, a + 7)


func _draw_hud() -> void:
	_kuplat.clear()
	var sz := _hud_c.size
	var cream := Color(0.95, 0.94, 0.88)
	_panel(Rect2(12, 6, sz.x - 24, 38), Color(0.06, 0.07, 0.09, 0.88), 8)
	_text("VAALIHUONE · KANSANÄÄNESTYS 16.10.1994", Vector2(26, 32), 18, Color(1, 0.9, 0.6))
	var kasitelty := _oikein + _vaalivirheet + _valitukset + _menetetyt
	_text("Äänestäjät %d/%d" % [kasitelty, VAKI.size()], Vector2(sz.x - 520, 32), 17, cream)
	_text("Jono %d" % maxi(0, _queue().size() - 1), Vector2(sz.x - 340, 32), 17, cream)
	var virheet := _vaalivirheet + _valitukset + _menetetyt
	_text("Virheet %d" % virheet, Vector2(sz.x - 240, 32), 17, Color(1, 0.6, 0.5) if virheet > 0 else cream)
	_text("Pisteet %d" % pisteet(), Vector2(sz.x - 130, 32), 17, cream)
	var c := current()
	# Säännöt pienenä muistilappuna ylhäällä vasemmalla.
	var rr := Rect2(14, 52, 318, 96)
	_panel(rr, Color(0.96, 0.92, 0.78, 0.95), 6, Color(0.4, 0.3, 0.15))
	_text("LIPPU ANNETAAN, KUN", rr.position + Vector2(12, 21), 13, Color(0.35, 0.2, 0.1))
	var saannot := ["nimi on luettelossa, ei ennakkomerkintää", "todistuksessa on sama nimi", "ilman todistusta vain lautakunnan tuttu"]
	for i in saannot.size():
		_text("%d. %s" % [i + 1, saannot[i]], rr.position + Vector2(12, 42 + i * 19.0), 14, Color(0.15, 0.1, 0.05))
	if not c.is_empty():
		var d: Dictionary = c.d
		# Vaaliluettelo vasemmalla alhaalla.
		var lr := Rect2(14, sz.y - 326, 372, 262)
		_panel(lr, Color(0.96, 0.94, 0.86, 0.97), 6, Color(0.3, 0.12, 0.1))
		_text("VAALILUETTELO · Vaalan äänestysalue", lr.position + Vector2(12, 24), 15, Color(0.3, 0.12, 0.1))
		_hud_c.draw_line(lr.position + Vector2(10, 32), lr.position + Vector2(lr.size.x - 10, 32), Color(0.3, 0.12, 0.1), 1.5)
		_text("Ilmoittaa nimekseen: %s %s" % [d.etu, d.suku], Vector2(lr.position.x + 12, lr.end.y - 12), 15, Color(0.3, 0.12, 0.1))
		var rows := _luettelo_rows(d)
		for i in rows.size():
			var row: Array = rows[i]
			var y := lr.position.y + 56 + i * 26.0
			_text("%s, %s" % [row[0], row[1]], Vector2(lr.position.x + 12, y), 16, Color(0.1, 0.1, 0.14))
			_text(str(row[2]), Vector2(lr.position.x + 212, y), 16, Color(0.1, 0.1, 0.14))
			if bool(row[3]):
				_text("ENNAKKOON", Vector2(lr.position.x + 262, y), 14, Color(0.7, 0.1, 0.1))
			else:
				_hud_c.draw_rect(Rect2(lr.position.x + 264, y - 13, 14, 14), Color(0.1, 0.1, 0.14), false, 1.5)
			_hud_c.draw_line(Vector2(lr.position.x + 10, y + 7), Vector2(lr.end.x - 10, y + 7), Color(0.6, 0.58, 0.5), 1.0)
		# Henkilötodistus oikealla alhaalla.
		var cr := Rect2(sz.x - 356, sz.y - 262, 342, 198)
		var tod := String(d.tod)
		if tod == "":
			_panel(cr, Color(0.25, 0.2, 0.2, 0.95), 10, Color(0.8, 0.4, 0.35))
			_text("EI HENKILÖTODISTUSTA", cr.position + Vector2(0, 46), 20, Color(1.0, 0.75, 0.7), cr.size.x, HORIZONTAL_ALIGNMENT_CENTER)
			_text("Sanoo olevansa:", cr.position + Vector2(18, 86), 15, Color(0.85, 0.8, 0.78))
			_text("%s %s" % [d.etu, d.suku], cr.position + Vector2(18, 112), 20, Color(1, 1, 1))
			_text("Lautakunta tuntee hänet." if bool(d.tuttu) else "Kukaan lautakunnasta ei tunne häntä.", cr.position + Vector2(18, 150), 16,
				Color(0.6, 1.0, 0.65) if bool(d.tuttu) else Color(1.0, 0.7, 0.6))
		else:
			var pohja := Color(0.93, 0.8, 0.82) if tod == "ajokortti" else Color(0.3, 0.14, 0.18)
			var muste := Color(0.15, 0.1, 0.12) if tod == "ajokortti" else Color(0.96, 0.9, 0.7)
			_panel(cr, pohja, 12, muste)
			_text("AJOKORTTI · SUOMI FINLAND" if tod == "ajokortti" else "PASSI · SUOMI FINLAND", cr.position + Vector2(16, 28), 15, muste)
			# Kuvan paikalla siluetti (pää ja hartiat).
			var pr := Rect2(cr.position + Vector2(16, 44), Vector2(92, 118))
			_hud_c.draw_rect(pr, Color(0.8, 0.82, 0.86))
			_hud_c.draw_circle(pr.position + Vector2(46, 44), 24.0, Color(0.45, 0.47, 0.52))
			_hud_c.draw_colored_polygon(PackedVector2Array([pr.position + Vector2(8, 118), pr.position + Vector2(20, 80), pr.position + Vector2(72, 80),
				pr.position + Vector2(84, 118)]), Color(0.45, 0.47, 0.52))
			_hud_c.draw_rect(pr, muste, false, 1.5)
			_text("Sukunimi", cr.position + Vector2(124, 60), 12, muste.lerp(pohja, 0.35))
			_text(String(d.suku), cr.position + Vector2(124, 80), 19, muste)
			_text("Etunimi", cr.position + Vector2(124, 100), 12, muste.lerp(pohja, 0.35))
			_text(String(d.kortti.etu) if d.has("kortti") else String(d.etu), cr.position + Vector2(124, 120), 19, muste)
			_text("Syntymävuosi", cr.position + Vector2(124, 140), 12, muste.lerp(pohja, 0.35))
			_text(str(d.kortti.synt) if d.has("kortti") else str(d.synt), cr.position + Vector2(124, 160), 19, muste)
			_text("Kotipaikka: %s" % ("Vaala" if String(d.alue) != "Säräisniemi" else "Vaala, Säräisniemi"), cr.position + Vector2(16, 186), 14, muste)
		# Kärsivällisyys pöydän edessä.
		var pt := clampf(1.0 - float(c.t) / PATIENCE, 0.0, 1.0)
		_hud_c.draw_rect(Rect2(cr.position.x, cr.position.y - 14, cr.size.x * pt, 8), Color(0.4, 0.85, 0.45).lerp(Color(0.95, 0.35, 0.3), 1.0 - pt))
		if _line_t > 0.0 and _line != "":
			_bubble_at(c.node, _line, Color(1.0, 0.98, 0.9), 156.0)
	# Leimaus: lippu ja heiluva leimasin, kun äänestäjä odottaa leimaa.
	var sc := _at_stamp()
	if not sc.is_empty() and not _lopussa:
		var wr := Rect2(sz.x * 0.5 - 170, sz.y - 168, 340, 92)
		_panel(wr, Color(0.06, 0.07, 0.09, 0.9), 10, Color(1.0, 0.85, 0.3))
		_text("LEIMAA LIPPU: %s" % Settings.cap("jump"), wr.position + Vector2(0, 22), 15, Color(1.0, 0.88, 0.5), wr.size.x, HORIZONTAL_ALIGNMENT_CENTER)
		var tr := Rect2(wr.position.x + 24, wr.position.y + 36, wr.size.x - 48, 40)
		_hud_c.draw_rect(tr, Color(0.3, 0.3, 0.33))
		var zw := tr.size.x * STAMP_ZONE
		var paper := Rect2(tr.position.x + tr.size.x * 0.5 - zw * 0.5, tr.position.y + 3, zw, tr.size.y - 6)
		_hud_c.draw_rect(paper, Color(0.97, 0.97, 0.94))
		_hud_c.draw_arc(paper.position + paper.size * 0.5, 11.0, 0.0, TAU, 20, Color(0.5, 0.5, 0.6), 1.5)
		var mx := tr.position.x + tr.size.x * (0.5 + _stamp_x * 0.5)
		_hud_c.draw_rect(Rect2(mx - 9, tr.position.y - 6, 18, 14), Color(0.5, 0.3, 0.15))
		_hud_c.draw_rect(Rect2(mx - 13, tr.position.y + 8, 26, 10), Color(0.2, 0.1, 0.4))
		_hud_c.draw_line(Vector2(mx, tr.position.y + 18), Vector2(mx, tr.end.y), Color(0.2, 0.1, 0.4, 0.6), 2.0)
	if _bubble_t > 0.0 and is_instance_valid(_bubble_who) and not _lopussa:
		_bubble_at(_bubble_who, "Puheenjohtaja: " + _bubble if _bubble_who == _pj else _bubble, Color(0.96, 0.96, 0.92), 156.0)
	if _note_t > 0.0 and _note != "" and not _lopussa:
		var nw := minf(sz.x - 40.0, _font().get_string_size(_note, HORIZONTAL_ALIGNMENT_LEFT, -1, 19).x + 44.0)
		var nr := Rect2((sz.x - nw) * 0.5, 54, nw, 40)
		_panel(nr, Color(0.06, 0.07, 0.09, 0.9), 8, _note_col)
		_text(_note, nr.position + Vector2(0, 27), 19, _note_col, nw, HORIZONTAL_ALIGNMENT_CENTER)
	if _lopussa:
		var cw := 660.0
		var er := Rect2((sz.x - cw) * 0.5, sz.y * 0.26, cw, 290.0)
		_panel(er, Color(0.05, 0.06, 0.08, 0.94))
		var res := result()
		_text("VAALIPÄIVÄ: %s" % String(res.arvosana).to_upper(), er.position + Vector2(0, 42), 24, Color(1, 0.9, 0.6), cw, HORIZONTAL_ALIGNMENT_CENTER)
		var rows2: Array[String] = ["Oikeat päätökset %d/%d, vaalivirheitä %d, valituksia %d, lähti jonosta %d" % [_oikein, VAKI.size(), _vaalivirheet, _valitukset,
			_menetetyt], "Leimat: siistejä %d, suttuisia %d" % [_siistit, _sutut], "Pisteet %d / %d · vahtimestarin päiväpalkkio %d mk" % [pisteet(), max_pisteet(),
			int(res.palkka)], "", "Puheenjohtaja: Kiitos avusta, sun vuoro on tehty. Ovet on auki kahdeksaan.",
			"Illalla radiossa: koko maassa kyllä 56,9 %, Kainuun läänissä ei 64,45 %."]
		for i in rows2.size():
			_text(rows2[i], er.position + Vector2(0, 84 + i * 30.0), 17, Color(0.9, 0.9, 0.9) if i < 3 else Color(0.75, 0.85, 1.0), cw, HORIZONTAL_ALIGNMENT_CENTER)


# --- Testi ----------------------------------------------------------------------------------------------------------

func state() -> Dictionary:
	var c := current()
	return {"t": _t, "next": _next, "voters": _voters.size(), "jono": _queue().size(), "tiski": "" if c.is_empty() else String(c.d.suku),
		"oikeus": false if c.is_empty() else oikeus(c.d), "leima": not _at_stamp().is_empty(), "stamp_x": _stamp_x, "oikein": _oikein, "vaalivirheet": _vaalivirheet,
		"valitukset": _valitukset, "menetetyt": _menetetyt, "siistit": _siistit, "sutut": _sutut, "lopussa": _lopussa, "kopit": _booth_free.duplicate(),
		"tilat": _voters.map(func(o: Dictionary) -> String: return String(o.tila)), "busy": _busy > 0.0}


## Testi: lopputaulun kuittaus.
func press_end() -> void:
	if _lopussa:
		_end(false)


func voters() -> Array:
	return _voters


func me() -> Node3D:
	return _me


func cam() -> Camera3D:
	return _cam


func set_hud(v: bool) -> void:
	_hud_c.visible = v


func set_cam(pos := Vector3.ZERO, target := Vector3.ZERO) -> void:
	_cam_fix.clear()
	if pos != target:
		_cam_fix.append(pos)
		_cam_fix.append(target)


func skip_wait(t: float) -> void:
	var c := current()
	if not c.is_empty():
		c.t = t


func px(n: Node3D) -> float:
	return _cam.unproject_position(n.global_position).distance_to(_cam.unproject_position(n.global_position + Vector3(0, 1.7, 0)))


func screen_points() -> Dictionary:
	return {"tiski": _cam.unproject_position(DESK + Vector3(0, 1.4, 0)), "leima": _cam.unproject_position(STAMP + Vector3(0, 1.4, 0)),
		"uurna": _cam.unproject_position(URN + Vector3(0, 1.0, 0)), "koppi1": _cam.unproject_position(BOOTHS[0] + Vector3(0, 1.2, 0)),
		"koppi2": _cam.unproject_position(BOOTHS[1] + Vector3(0, 1.2, 0)), "ovi": _cam.unproject_position(DOOR + Vector3(0, 1.2, 0)),
		"jono4": _cam.unproject_position(_queue_pos(4) + Vector3(0, 1.2, 0)), "pj": _cam.unproject_position(PJ_POS + Vector3(0, 1.5, 0))}
