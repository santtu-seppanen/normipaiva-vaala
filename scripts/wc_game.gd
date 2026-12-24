extends Node3D
## Vessa ja huussi 3D:nä pelimaailmassa: mökin pesuhuoneen pönttö (pontto.gd) ja pihan huussi (huussi.gd). Peli lisätään
## kalusteen lapseksi ja lukee mitat sen metasta "wc", joten sama koodi toimii kummassakin. Pelaaja on oikea 3D-hahmo
## omassa asussaan housut nilkoissa; pelin lopuksi hän on taas pukeissa.
##
## Ykkönen: hahmo seisoo pöntön edessä ja pitää kiinni, suihku lentää heittoliikkeenä. Suunta [A/D] ja kaari [W/S] tai
## hiiri; tähtäys vaeltaa itsestään (humalassa enemmän). Paine hiipuu loppua kohti, joten kaarta pitää nostaa, ja lopussa
## tulee vielä pari tirausta. Ohi menneestä jää lammikko lattialle, reunalle tai penkille. Pöntössä kelluu tumppi, jonka
## saa upotettua.
## Kakkonen: hahmo istuu ja ponnistaa. Pidä [E] pohjassa: paine nousee; päästä irti vihreällä (kolme kertaa). Liian aikaisin
## ei tule mitään, punaiselle asti puskeminen sattuu. Olemus kertoo tilanteen: nojaus, tärinä ja ilme. Sitten paperia:
## [E] vetää arkin rullasta, [välilyönti] repäisee ja pyyhkii. Liian vähän on säästeliäs, liika tukkii pöntön (huussi ei
## tukkeudu). F / Esc lopettaa kesken.

const Looks := preload("res://scripts/looks.gd")
const Pose := preload("res://scripts/pose.gd")
const Seat := preload("res://scripts/seat.gd")
const Ote := preload("res://scripts/ote.gd")
const MG := preload("res://scripts/mg_draw.gd")
const B := preload("res://scripts/build.gd")
const Pontto := preload("res://scripts/pontto.gd")

signal finished(mode: String, result: Dictionary)
signal comment(text: String)
signal huuto(nimi: String, teksti: String)  # lähellä oleva huusi ohjeen (huutelijat)

const PEE_TIME := 7.0
const PUSHES := 3
const GREEN := Vector2(0.42, 0.62)  # ponnistuksen vihreä alue mittarilla
const RED := 0.84  # tästä ylöspäin liian kovaa
const PAPER_OK := Vector2i(3, 7)  # sopiva määrä arkkeja
const PAPER_CLOG := 10  # tästä alkaen pönttö tukkeutuu
const ARKKI := 0.11  # arkin pituus (m)
const V_MAX := 2.3  # suihkun lähtönopeus täydellä paineella (m/s)
const V_MIN := 0.75
const KAARI := Vector2(-1.35, 0.25)  # tähtäyksen kaaren rajat (rad, alas / ylös)
const SIVU := 0.6  # tähtäyksen sivusuunnan raja (rad)
const TUMPPI_AIKA := 0.9  # osumaa tumppiin, ennen kuin se uppoaa (s)
const ALAS := Vector3(0, -0.985, -0.17)  # istuessa penis alas ja hieman taakse kulhon sisään (kalusteen avaruus)
const TAKANA := 0.04  # istutaan näin paljon aukon keskikohdan takana: penis taittuu alas kulhon sisään etureunan taakse
## Huudot: tilanne -> [[puhuja pienellä ("" = kuka tahansa kuulolla oleva), repliikki]]. Ohje kertoo, mitä pelaajan
## kannattaa tehdä; kehu ja moite tulevat siitä, mitä oven läpi kuuluu.
const NOKKA := 64.0  # huutokuplan nokan pituus ruudun reunaan (px)
const HUUDOT := {
	"yk_alku": [["", "Tähtää keskelle, ettei roisku!"], ["", "Veteen, ei reunalle! Kuulen kyllä eron."],
		["santtu", "Jos lattia kastuu, mää tiiän kuka sen teki."]],
	"yk_alku_huussi": [["", "Tähtää reikään, ei renkaalle!"], ["", "Suoraan reikään, se rengas on styroksia!"],
		["santtu", "Jos penkki kastuu, mää tiiän kuka sen teki."]],
	"yk_ohi": [["", "Lattialle lorisee! Korjaa suuntaa!"], ["", "Kuulen kyllä, ettei se pönttöön mee."],
		["", "Ohi meni. Sää luuttuat sen ite."]],
	"yk_ohi_huussi": [["", "Penkille lorisee! Reikään, reikään!"], ["", "Kuuluu, ettei se reikään mee."],
		["", "Ohi meni. Sää pyyhit penkin ite."]],
	"yk_heikko": [["", "Lopussa kaari lyhenee. Nosta kärkeä!"], ["", "Viimeset tipat ei saa mennä kengille!"]],
	"yk_tumppi": [["", "Upposko tumppi? Komia."], ["", "Tumppi upoksiin! Tarkka silmä."]],
	"yk_hyva": [["", "Ei kuulunu lorinaa lattialta. Hyvä."], ["", "Siistiä työtä."]],
	"yk_huono": [["", "Hae rätti. Kuulin kaiken."], ["", "Sen luuttuat ennen ku lähet."]],
	"yk_huono_huussi": [["", "Pyyhi penkki ennen ku lähet. Kuulin kaiken."], ["", "Seuraava istuu siihen. Pyyhi se."]],
	"ka_alku": [["", "Rauhassa. Ponnista tasasesti ja päästä ajoissa."], ["", "Ei väkisin! Päästä irti ku tuntuu hyvältä."],
		["santtu", "Ei oo kiire. Mää ootan."]],
	"ka_liikaa": [["", "Älä punnerra väkisin, pukamat tulee!"], ["", "Ähkinä kuuluu tänne asti. Löysää vähän aiemmin!"]],
	"ka_heikko": [["", "Ei se itestään tuu. Ponnista kunnolla!"], ["", "Liian aikasin päästit. Uuestaan!"]],
	"ka_ok": [["", "Molskahti! Kuulu tänne asti."], ["", "Hyvä, sieltä tuli. Samaan malliin."]],
	"ka_ok_huussi": [["", "Tömähti! Kuulu tänne asti."], ["", "Hyvä, sieltä tuli. Samaan malliin."]],
	"paperi": [["", "Neljä viis arkkia riittää!"], ["", "Paperia ei oo loputtomiin. Säästä!"]],
	"paperi_liikaa": [["", "Rulla pyörii ku ruletti! Riittää jo!"], ["", "Älä tuki pönttöä paperilla!"]],
	"paperi_liikaa_huussi": [["", "Rulla pyörii ku ruletti! Riittää jo!"], ["", "Koko rullako sinne menee?"]],
	"veto": [["", "Muista vetää!"], ["", "Ja kädet pestään!"]],
	"kansi": [["", "Kansi kiinni, ettei kärpäset tuu!"], ["", "Muista kansi! Muuten haisee pihalle asti."]],
	"odotus": [["", "Joko? Täälläki ois hätä."], ["", "Ootko nukahtanu sinne?"], ["", "Lehti pois ja hommiin!"]],
}

const LINES := {
	"pee_start": ["Tähtää nyt kunnolla, siivottiin just.", "Rauhassa vaan, ei oo kiire mihinkään."],
	"pee_miss": ["Ohi meni!", "Hups, lattialle.", "Reunalle tippuu..."],
	"pee_weak": ["Paine hiipuu, nosta kaarta!", "Loppusuora. Kaari ylös!"],
	"pee_tumppi": ["Tumppi upposi! Täysosuma.", "Siinä meni tumppi. Tarkkaa työtä."],
	"poo_start": ["No niin. Rauhassa nyt.", "Puhelin pois, keskity."],
	"poo_push": ["Hyvä, liikettä!", "Nyt tulee.", "Vielä vähän!"],
	"poo_hard": ["AI! Liian kovaa!", "Ei noin kovaa, perkele!"],
	"poo_weak": ["Ei tuu mittään...", "Heikosti meni."],
	"poo_splash": ["Roiskahti!", "Hui, kylmää vettä."],
	"paper": ["Paperia sitten.", "Ja nyt paperia, ei säästellä mutta ei tuhlatakaan."],
	"poo_done": ["Siinä se on. Käsityötä.", "Komea. Vettä perään."],
	"poo_done_hard": ["Kivikovaa tavaraa.", "Tuo teki kipeää. Vettä perään."],
	"poo_done_clog": ["Hetkinen... paperia meni aika lailla."],
	"pee_done": ["Siistiä jälkeä. Vettä perään.", "Kirkas osuma."],
	"pee_done_miss": ["Lattiakin sai osansa.", "No, suurin osa meni pönttöön."],
}

var mode := "ykkonen"  # ykkonen / kakkonen
var drunk := 0.0
var flush := true  # vesivessa; huussissa ei huuhdella eikä tukkeudu (kalusteen meta "huuhtelu" määrää)
var kaluste: Node3D  # pönttö tai huussi (oletus: vanhempi)
var player_look: Dictionary = {}  # oletus: Looks.player()
## Kuulolla olevat ihmiset (sijoittaja antaa, main.gd _wc_huutelijat): huutelevat ohjeita oven tai seinän takaa pelin
## tilanteen mukaan kuten katsojat pihatöissä (kota_minigame.gd _say_kind). Ei sidottu kehenkään: kuka tahansa lähellä oleva.
## [{"nimi": "Santtu", "paikka": maailman piste, josta ääni tulee, "mista": "pihalta"}]; tyhjä = ei ketään, ei huutoja.
var huutelijat: Array = []
var autopilot := false  # testit: peli pelaa itse itsensä
var autopilot_ohi := 0.0  # testit: ykkösen tähtäysvirhe (rad), jolla saadaan lammikot kuvaan
var autopilot_arkit := 5  # testit: montako arkkia botti vetää

var _d: Dictionary
var _o := Vector3.ZERO  # aukon keskikohta lattian tasolla (pelin avaruus = kalusteen avaruus)
var _reuna_y := 0.4  # taso, jonka läpi suihku menee pönttöön (rengas ylhäällä: posliinin reuna)
var _cam: Camera3D
var _prev_cam: Camera3D
var _hud: CanvasLayer
var _hud_c: Control
var _keys: Control
var _fade: ColorRect
var _piv: Node3D
var _ch: Node3D
var _look_base: Dictionary
var _housut: Node3D
var _naytetyt: Array = []  # pelin ajaksi näkyviin otetut solmut (_leikkaa)
var _housut_osat: Array = []  # [vasen kasa, oikea kasa, vyötärölenkki, kalsarit]
var _lenkin_vali := -1.0  # jalkojen väli, jolle vyötärölenkki on rakennettu
var _kalsarien_vali := -1.0  # säärten väli, jolle kalsarit on rakennettu
var _valo: OmniLight3D
var _phase := "alku"
var _t := 0.0  # vaiheen aika
var _done := false
var _ended := false
var _say := ""
var _huuto := ""  # näkyvä huuto (repliikki)
var _huuto_kuka := ""  # "Nimi (mistä)"
var _huuto_r := Rect2()  # kuplan paikka ruudulla (lasketaan vaiheen alussa: _huuto_paikka_ruudulla)
var _huuto_r_vaihe := ""
var _huuto_t := 0.0
var _huuto_ika := 99.0  # aikaa edellisen huudon alusta
var _huuto_kesto := 0.0
var _huuto_paikka := Vector3.ZERO  # maailman piste, josta ääni tulee
var _huuto_viime := ""
var _odotus_t := 9.0  # seuraava kärsimätön huuto istujalle
var _say_t := 0.0
var _piilotetut: Array = []
var _kansi_alku := 0.0
var _nappi_y := 0.0
var _nappi: Node3D
var _rengas_alku := 0.0
# Ykkönen
var _aim := Vector2(0.0, -0.9)  # (sivu, kaari) radiaaneina
var _drift := Vector2.ZERO
var _virta_t := 0.0
var _paine_nyt := 0.0
var _inside := 0.0
var _total := 0.0
var _puddles: Array = []  # [{"p": Vector3, "r": float, "n": MeshInstance3D}]
var _miss_cd := 0.0
var _heikko_sanottu := false
var _suihku: MeshInstance3D
var _suihku_mat: StandardMaterial3D
var _roiske: CPUParticles3D
var _osuma_laji := ""
var _osuma_p := Vector3.ZERO
var _kelta := 0.0
var _tumppi: Node3D
var _tumppi_t := 0.0
var _tumppi_upposi := false
var _stream: AudioStreamPlayer  # solina: korkea vedessä, matala lattialla
var _hiiri := Vector2.ZERO
# Kakkonen
var _paine := 0.0
var _pito := false
var _tauko := 0.0
var _jannitys := 0.0  # olemuksen jännitys 0..1 (seuraa painetta pehmeästi)
var _rentous := 0.0  # onnistumisen jälkeinen huojennus 0..1
var _taakse := 0.0  # kipu: pää ja selkä taakse
var _pushes := 0
var _hard := 0
var _weak := 0
var _sheets := 0
var _veto := 0.0  # arkin vedon animaatio 0..1
var _rulla: Node3D
var _liuska: Node3D
var _mytty: MeshInstance3D
var _kasa: MeshInstance3D
var _hiki: CPUParticles3D
var _istuu := false
var _plop_t := -1.0
var _tuotos: Node3D  # kulhossa kelluvat tuotokset (vesivessa): näkyvät lopun lähikuvassa ennen vetoa
var _tuotos_osat: Array = []  # [{"n": Node3D, "r": float, "a": float}]
var _kohde_loppu := Vector3.ZERO  # lopussa käsi kurottaa tähän: säiliön nappi tai huussin kannen yläreuna
var _kurottaa := false
var _jalka: Dictionary = {}  # seisovan hahmon jalkaterien paikat (_jalat)
var _kasi_kohde := Vector3.ZERO


func _ready() -> void:
	add_to_group("esc_lopettaa")  # Esc lopettaa pelin: taukovalikko ei aukea (menu.gd)
	if kaluste == null:
		kaluste = get_parent() as Node3D
	_d = kaluste.get_meta("wc")
	flush = bool(_d.get("huuhtelu", flush))
	var aukko: Vector3 = _d.aukko
	_o = Vector3(aukko.x, float(_d.lattia), aukko.z)
	_reuna_y = aukko.y
	_prev_cam = get_viewport().get_camera_3d()
	_cam = Camera3D.new()
	_cam.fov = 55.0
	_cam.near = 0.05
	add_child(_cam)
	_cam.current = true
	_leikkaa(true)
	_valo = OmniLight3D.new()  # lämmin täytevalo: pesuhuoneen valo on tasainen ja sinertävä, huussi hämärä
	_valo.position = _o + Vector3(0.7, 1.7, 0.7)
	_valo.omni_range = 3.2
	_valo.light_energy = 0.7 if flush else 0.45
	_valo.light_color = Color(1.0, 0.9, 0.74)
	_valo.shadow_enabled = false
	add_child(_valo)
	var kansi: Node3D = _d.get("kansi")
	if kansi != null:
		_kansi_alku = kansi.rotation_degrees.x
	var rengas: Node3D = _d.get("rengas")
	if rengas != null:
		_rengas_alku = rengas.rotation_degrees.x
	# Lopun kurotuksen kohde: säiliön huuhtelupainike (meta nappi = paikka, solmu "Painike") tai huussin kannen yläreuna.
	if _d.has("nappi"):
		_kohde_loppu = (_d.nappi as Vector3) + Vector3(0, 0.012, 0)
		_nappi = kaluste.find_child("Painike", true, false) as Node3D
		if _nappi != null:
			_nappi_y = _nappi.position.y
	else:
		_kohde_loppu = Vector3(_o.x, float(_d.taka_y) - 0.03, float(_d.taka_z) + 0.02)
	_piv = Node3D.new()
	add_child(_piv)
	_look_base = (player_look if not player_look.is_empty() else Looks.player()).duplicate(true)
	_ch = Looks.make(_piv, _housut_alas(_look_base))
	_build_hud()
	Sfx.play("cloth", -6.0, 1.6)  # vetoketju / housut alas
	if mode == "ykkonen":
		_alusta_ykkonen()
	else:
		_alusta_kakkonen()
	_rajaa(mode == "ykkonen")
	_sano((LINES.pee_start if mode == "ykkonen" else LINES.poo_start).pick_random(), 2.6)


## Asu housut alhaalla: housuverkko pois (paljas alavartalo), vyö ja henkselit eivät jää roikkumaan ilmaan.
func _housut_alas(look: Dictionary) -> Dictionary:
	var l := look.duplicate(true)
	for k in ["belt_y", "belt_col", "suspenders", "strap_col", "tuck", "pants_puff", "coat_hem"]:
		l.erase(k)
	l["mpfb_pants"] = "none"
	if l.get("ski_suit", false):  # yksiosainen haalari: koko puku on nilkoissa ja päällä jää valkoinen aluspaita
		for k in ["ski_suit", "shirt_puff", "shine"]:
			l.erase(k)
		l["shirt"] = Color(0.93, 0.93, 0.9)
		l["mpfb_shirt"] = "short"
	return l


func _housujen_vari() -> Color:
	if _look_base.has("tracksuit") and _look_base.tracksuit is Dictionary and (_look_base.tracksuit as Dictionary).has("b"):
		return _look_base.tracksuit.b
	return _look_base.get("pants", Color(0.2, 0.25, 0.4))


## Piilottaa (tai palauttaa) kameran edessä olevat seinät: huussi on pelin ajan halkileikkaus. Kalusteen meta "nayta":
## solmut, jotka pelin kamera tarvitsee näkyviin (mökin katto ja matalien väliseinien yläosat, jotka sisäkamera piilottaa).
func _leikkaa(on: bool) -> void:
	if not on:
		for n: Node3D in _piilotetut:
			if is_instance_valid(n):
				n.visible = true
		_piilotetut.clear()
		for n: Node3D in _naytetyt:
			if is_instance_valid(n):
				n.visible = false
		_naytetyt.clear()
		return
	for n: Node3D in _d.get("nayta", []):
		if is_instance_valid(n) and not n.visible:
			n.visible = true
			_naytetyt.append(n)
	# Ykkönen: kamera on oikealla sivulla, joten oikea seinä pois. Kakkonen: kamera on edessä oviaukon kohdalla ja katsoo
	# sisään, joten vain etuseinä, ovi ja muu edessä oleva (pesuhuoneen suihkulasi) pois; sivuseinät näkyvät.
	if mode == "kakkonen":
		_piiloon("etu", true)
		var piilo: Array = _d.get("edessa", []).duplicate()
		if _d.has("ovi"):
			piilo.append(_d.ovi)
		for n: Node3D in piilo:
			if n.visible:
				n.visible = false
				_piilotetut.append(n)
	else:
		_piiloon("oikea", false)


## Seinä ja sen nurkat piiloon pelin ajaksi (alku: nurkan nimi alkaa seinän nimellä, esim. etu_oikea; muuten loppuu siihen).
func _piiloon(seina: String, alku: bool) -> void:
	var piilo: Array = []
	var seinat: Dictionary = _d.get("seinat", {})
	if seinat.has(seina):
		piilo.append(seinat[seina])
	var nurkat: Dictionary = _d.get("nurkat", {})
	for nimi: String in nurkat:
		if nimi.begins_with(seina) if alku else nimi.ends_with(seina):
			piilo.append(nurkat[nimi])
	for n: Node3D in piilo:
		if n.visible:
			n.visible = false
			_piilotetut.append(n)


# --- Rajaus -------------------------------------------------------------------------------------------------------------

## Rajaus laskemalla: kokeillaan kameran paikkoja ja valitaan se, jossa kohteet osuvat haluttuihin ruudun kohtiin.
## Seisten (ykkönen ja loppu): kamera pelaajan oikealla sivulla (+X, huoneen puoli) ylhäällä, jotta suihkun kaari näkyy
## sivusta ja kulhon aukkoon näkee sisään; pää ylhäällä, kulho alhaalla. Ruudun oikea = -Z, eli pönttö on hahmon oikealla.
## Istuen (kakkonen): kamera edessä hieman sivussa kasvojen korkeudella (olemus on pelin sisältö): pää ylhäällä,
## jalkaterät ja housut alareunassa ja paperirulla ruudussa. Rajat kalusteen metasta: kamera_taka (seisten pienin z,
## esim. seinä säiliön takana), kamera_x (seisten suurin etäisyys sivulle), kamera_z (istuen suurin z, esim. suihkun
## takaseinä), kamera_istuen_x (istuen sivusiirron väli, oletus 0,3–1,2) ja kamera_fov (kuvakulma, oletus 55).
func _rajaa(seisoo: bool) -> void:
	var size := Vector2(get_viewport().get_visible_rect().size)
	_cam.fov = float(_d.get("kamera_fov", 55.0))  # avoimessa paikassa (huussi) kapeampi kulma kauempaa: seinät pysyvät pystyssä
	var seis := _seisoma()
	var kohteet: Array  # [piste, kohta ruudulla, paino]
	var xr: Vector2
	var yr: Vector2
	var zr: Vector2
	if seisoo:
		kohteet = [[Vector3(_o.x, _reuna_y, _o.z), Vector2(0.57, 0.68), 1.5], [_o + Vector3(0, 1.86, seis), Vector2(0.45, 0.1), 1.0]]
		xr = Vector2(1.0, float(_d.get("kamera_x", 2.4)))
		yr = Vector2(1.2, 2.0)
		zr = Vector2(maxf(float(_d.get("kamera_taka", -0.1)), -0.1), 0.6)
	else:
		var paa := float((_d.aukko as Vector3).y) + 0.96  # istujan päälaki istuimesta
		kohteet = [[Vector3(_o.x, paa, _o.z + 0.02), Vector2(0.5, 0.13), 1.2], [_o + Vector3(0, 0.0, 0.42), Vector2(0.5, 0.93), 1.0]]
		xr = _d.get("kamera_istuen_x", Vector2(0.3, 1.2))  # ahtaassa kopissa (huussi) kamera pysyy oviaukon kohdalla
		yr = Vector2(0.95, 1.45)
		zr = Vector2(1.0, maxf(float(_d.get("kamera_z", 1.0)), 1.0))
	var paperi: Node3D = _d.get("paperi")
	var best := INF
	var eye_b := _o + Vector3(1.6, 1.6, 0.3)
	var look_b := _o + Vector3(0, 0.8, 0.1)
	for xi in 8:
		for yi in 6:
			for zi in 6:
				var eye := _o + Vector3(lerpf(xr.x, xr.y, xi / 7.0), lerpf(yr.x, yr.y, yi / 5.0), lerpf(zr.x, zr.y, zi / 5.0))
				for li in 6:
					for lz in 3:
						var look := _o + Vector3(0, 0.45 + li * 0.13, lz * 0.16)
						_cam.look_at_from_position(to_global(eye), to_global(look))
						var err := 0.0
						for k: Array in kohteet:
							var g := to_global(k[0])
							if _cam.is_position_behind(g):
								err += 100.0
								continue
							var sp := _cam.unproject_position(g) / size
							err += ((sp - (k[1] as Vector2)) * Vector2(1.0, 1.4)).length() * float(k[2])
						if seisoo:  # aukkoon pitää nähdä sisään: kamera selvästi reunan yläpuolella
							err += maxf(0.0, 0.6 - (eye.y - _reuna_y) / maxf(Vector2(eye.x - _o.x, eye.z - _o.z).length(), 0.1)) * 2.0
						elif paperi != null:  # rulla näkyviin (paperivaihe)
							var ps := _cam.unproject_position(paperi.global_position) / size
							if ps.x < 0.06 or ps.x > 0.94 or ps.y < 0.1 or ps.y > 0.9:
								err += 0.5
						if err < best:
							best = err
							eye_b = eye
							look_b = look
	_cam.look_at_from_position(to_global(eye_b), to_global(look_b))


## Lopun lähikuva: kulho keskellä isona (tuotokset näkyvät ennen vetoa), säiliön nappi tai huussin kansi oikealla ylhäällä,
## hahmosta jalat ja kurottava käsi vasemmalla. Kamera pysyy hahmon ulkopuolella (x vähintään 0,75).
func _rajaa_loppu() -> void:
	var size := Vector2(get_viewport().get_visible_rect().size)
	_cam.fov = 44.0
	var kohteet: Array = [[Vector3(_o.x, _reuna_y, _o.z), Vector2(0.45, 0.7), 2.0], [_kohde_loppu, Vector2(0.73, 0.21), 1.0]]
	var z0 := maxf(float(_d.get("kamera_taka", -0.1)), -0.1)
	var best := INF
	var eye_b := _o + Vector3(1.0, 1.5, 0.4)
	var look_b := _o + Vector3(0, 0.5, -0.05)
	for xi in 6:
		for yi in 7:
			for zi in 5:
				var eye := _o + Vector3(0.75 + xi * 0.12, 1.0 + yi * 0.13, lerpf(z0, maxf(z0, 0.7), zi / 4.0))
				for li in 5:
					for lz in 4:
						var look := _o + Vector3(0, 0.3 + li * 0.12, -0.25 + lz * 0.12)
						_cam.look_at_from_position(to_global(eye), to_global(look))
						var err := 0.0
						for k: Array in kohteet:
							var g := to_global(k[0])
							if _cam.is_position_behind(g):
								err += 100.0
								continue
							var sp := _cam.unproject_position(g) / size
							err += ((sp - (k[1] as Vector2)) * Vector2(1.0, 1.4)).length() * float(k[2])
							if k[0] == _kohde_loppu:  # nappi (tai kansi) ja siihen kurottava käsi pysyvät ruudussa
								err += maxf(0.0, 0.16 - sp.y) * 8.0 + maxf(0.0, sp.x - 0.88) * 8.0
						if err < best:
							best = err
							eye_b = eye
							look_b = look
	_cam.look_at_from_position(to_global(eye_b), to_global(look_b))


## Seisojan paikka aukon keskeltä (+Z): varpaat lähellä kulhon etureunaa. Hahmon lantio on Idle-asennossa noin 9 cm
## hahmon origon takana.
func _seisoma() -> float:
	return float(_d.get("etu", 0.16)) + 0.2


## Seisovan hahmon jalat rinnakkain lonkkien alle: pelin Idle on haara-asento (jalkaterät 45 cm erillään, oikea takana), joka
## ei sovi pöntön eteen eikä housut nilkoissa. Paikat lasketaan kerran lonkista (kuten helikopteri_game.gd _drive) ja
## pidetään IK:lla; polvet eteen ja hieman ulos. Hahmon avaruus: eteen -Z, oikea +X.
func _jalat(ch: Node3D) -> void:
	if _jalka.get("ch") != ch:
		var l: Vector3 = ch.bone_position("thigh_l")
		var r: Vector3 = ch.bone_position("thigh_r")
		var y: float = minf(ch.bone_position("foot_l").y, ch.bone_position("foot_r").y)
		var z := (l.z + r.z) / 2.0 + 0.04
		_jalka = {"ch": ch, "_l": Vector3(l.x * 1.2, y, z), "_r": Vector3(r.x * 1.2, y, z)}
	for lr: String in ["_l", "_r"]:
		var t: Vector3 = _jalka[lr]
		ch.set_ik("leg" + lr, "thigh" + lr, "calf" + lr, "foot" + lr, t, t + Vector3(-0.12 if lr == "_l" else 0.12, 0.5, -0.45))


# --- Käyttöliittymä -----------------------------------------------------------------------------------------------------

func _build_hud() -> void:
	_hud = CanvasLayer.new()
	_hud.layer = 6
	add_child(_hud)
	_hud_c = Control.new()
	_hud_c.set_anchors_preset(Control.PRESET_FULL_RECT)
	_hud_c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hud_c.draw.connect(_draw_hud)
	_hud.add_child(_hud_c)
	_keys = preload("res://scripts/hint_bar.gd").new()
	_keys.compact = true
	_keys.centered = true
	_hud.add_child(_keys)
	_fade = ColorRect.new()
	_fade.color = Color(0, 0, 0, 1)
	_fade.set_anchors_preset(Control.PRESET_FULL_RECT)
	_fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hud.add_child(_fade)


func _sano(s: String, t := 2.4) -> void:
	_say = s
	_say_t = t
	comment.emit(s)


## Kuulolla oleva huutaa tilanteeseen sopivan ohjeen (HUUDOT). Ei huutelijoita = ei mitään. Huutojen välissä on tauko
## (edellinen kupla ja 2,5 s), ja vähemmän tärkeät (tod < 1) jäävät joskus sanomatta, jottei huutelu ole jatkuvaa.
## Tärkeä ohje (virheen korjaus) saa katkaista edellisen, kun se on näkynyt 1,6 s. Huussissa ja muualla ilman
## vesihuuhtelua käytetään avainta "<laji>_huussi", jos sellainen on.
func _huuda(laji: String, tod := 1.0, koputus := false, tarkea := false) -> void:
	if huutelijat.is_empty() or randf() > tod or _huuto_ika < (1.6 if tarkea else _huuto_kesto + 2.5):
		return
	if not flush and HUUDOT.has(laji + "_huussi"):
		laji += "_huussi"
	if not HUUDOT.has(laji):
		return
	var kuka: Dictionary = huutelijat.pick_random()
	var nimi := str(kuka.get("nimi", "Joku"))
	var sopivat: Array = (HUUDOT[laji] as Array).filter(func(l: Array) -> bool:
		return (l[0] == "" or l[0] == nimi.to_lower()) and l[1] != _huuto_viime)
	if sopivat.is_empty():
		return
	var rivi: String = (sopivat.pick_random() as Array)[1]
	_huuto_viime = rivi
	var mista := str(kuka.get("mista", ""))
	_huuto = rivi
	_huuto_kuka = "%s%s" % [nimi, " (%s)" % mista if mista != "" else ""]
	_huuto_r_vaihe = ""
	_huuto_t = clampf(1.8 + rivi.length() * 0.05, 2.6, 4.6)
	_huuto_kesto = _huuto_t
	_huuto_ika = 0.0
	_huuto_paikka = kuka.get("paikka", global_position)
	if koputus:
		Sfx.play("koputus", -6.0)
	huuto.emit(nimi, rivi)


## Huuto kuplana, jonka nokka osoittaa äänen suuntaan: puhujan paikka ruudulla tai, kun puhuja on ruudun ulkopuolella
## (oven tai seinän takana, kameran takana), ruudun reuna siihen suuntaan. Kuplan paikka lasketaan (_huuto_kuplan_paikka):
## se ei peitä hahmoa, pönttöä eikä käyttöliittymää. Ylärivillä puhuja pienellä, alla repliikki enintään kolmella rivillä.
const HUUTO_LEVEYS := 300.0
const MITTARI := Rect2(0, 200, 150, 345)  # painemittarin alue oikeassa reunassa (leveys reunasta, y ja korkeus; px, 720p)
func _piirra_huuto(ci: Control, s: Vector2) -> void:
	var f := ThemeDB.fallback_font
	var tw := minf(maxf(f.get_string_size(_huuto, HORIZONTAL_ALIGNMENT_LEFT, -1, 19).x, f.get_string_size(_huuto_kuka, HORIZONTAL_ALIGNMENT_LEFT, -1, 14).x), HUUTO_LEVEYS)
	var th := f.get_multiline_string_size(_huuto, HORIZONTAL_ALIGNMENT_LEFT, tw + 2.0, 19).y
	var koko := Vector2(tw + 36.0, th + 40.0)
	var keski := s / 2.0
	var loc: Vector3 = _cam.global_transform.affine_inverse() * _huuto_paikka  # kameran avaruus: -Z eteen
	var sp: Vector2
	if loc.z < -0.05:
		sp = _cam.unproject_position(_huuto_paikka)
	else:
		var d := Vector2(loc.x, -loc.y)
		sp = keski + (d.normalized() if d.length() > 0.001 else Vector2.RIGHT) * s.length()
	var raja := Rect2(Vector2(14, 70), s - Vector2(28, 140))  # ei tilarivin eikä ohjepalkin päälle
	var karki := sp
	if not raja.has_point(sp):
		var v := sp - keski
		var k := INF
		if absf(v.x) > 0.001:
			k = minf(k, raja.size.x / 2.0 / absf(v.x))
		if absf(v.y) > 0.001:
			k = minf(k, raja.size.y / 2.0 / absf(v.y))
		karki = keski + v * k
	if _phase == "ponnistus" and karki.x > s.x - 150.0 and karki.y > MITTARI.position.y - 10.0:
		karki.y = MITTARI.position.y - 22.0  # ääni oikealta: nokka painemittarin yläpuolelle, ei sen yli
	if _huuto_r_vaihe != _phase or _huuto_r.size != koko:
		_huuto_r_vaihe = _phase
		_huuto_r = _huuto_kuplan_paikka(s, koko, karki)
	var r := _huuto_r
	MG.bubble(ci, r, karki, "", 19)
	ci.draw_string(f, r.position + Vector2(18, 21), _huuto_kuka, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color(0.5, 0.34, 0.16))
	ci.draw_multiline_string(f, r.position + Vector2(18, 26 + f.get_ascent(19)), _huuto, HORIZONTAL_ALIGNMENT_LEFT, tw + 2.0, 19, 3, Color(0.1, 0.08, 0.06))


## Kuplan paikka: ehdokasruudukosta se, joka ei peitä hahmoa, kulhoa, kurotuksen kohdetta eikä mittaria ja on lähinnä
## äänen suuntaa (karki). Nokalle jää vähintään NOKKA pikseliä.
func _huuto_kuplan_paikka(s: Vector2, koko: Vector2, karki: Vector2) -> Rect2:
	var esteet: Array = []
	var laatikko := func(pisteet: Array, vara: float) -> void:
		var r := Rect2()
		var eka := true
		for g: Vector3 in pisteet:
			if _cam.is_position_behind(g):
				continue
			var p := _cam.unproject_position(g)
			r = Rect2(p, Vector2.ZERO) if eka else r.expand(p)
			eka = false
		if not eka:
			esteet.append(r.grow(vara).intersection(Rect2(Vector2.ZERO, s)))
	if _phase != "loppu" and is_instance_valid(_ch):  # loppukuvassa hahmosta näkyvät vain jalat: tärkeää on kulho
		var luut: Array = []
		for b: String in ["Head", "upperarm_l", "upperarm_r", "hand_l", "hand_r", "pelvis", "calf_l", "calf_r", "foot_l", "foot_r"]:
			luut.append(_ch.to_global(_ch.bone_position(b)))
		laatikko.call(luut, 48.0)
	var kulho := Vector3(_o.x, _reuna_y, _o.z)
	var a := float(_d.get("ulko_a", 0.19))
	var bb := float(_d.get("ulko_b", 0.24))
	var jalka := Vector3(_o.x, _o.y, _o.z)  # pöntön jalka lattiaan asti (huussissa penkin etulauta)
	laatikko.call([to_global(kulho + Vector3(a, 0, 0)), to_global(kulho - Vector3(a, 0, 0)), to_global(kulho + Vector3(0, 0, bb)),
		to_global(kulho - Vector3(0, 0, bb)), to_global(jalka + Vector3(a, 0, 0)), to_global(jalka - Vector3(a, 0, 0)),
		to_global(jalka + Vector3(0, 0, bb))], 24.0)
	if _phase == "loppu":
		laatikko.call([to_global(_kohde_loppu)], 70.0)
	if _phase == "ponnistus":
		esteet.append(Rect2(s.x - MITTARI.size.x, MITTARI.position.y, MITTARI.size.x, MITTARI.size.y))  # painemittari
	var paras := Rect2(Vector2(NOKKA, 124.0), koko)
	var paras_v := INF
	var x1 := maxf(NOKKA, s.x - NOKKA - koko.x)
	var y1 := maxf(124.0, s.y - 76.0 - koko.y)
	for xi in 13:
		for yi in 9:
			var r := Rect2(Vector2(lerpf(NOKKA, x1, xi / 12.0), lerpf(124.0, y1, yi / 8.0)), koko)
			var v := (r.get_center() - karki).length()
			for e: Rect2 in esteet:
				var yht := r.intersection(e)
				v += yht.get_area() / 12.0
			if r.grow(NOKKA * 0.6).has_point(karki):  # nokka jäisi tyngäksi
				v += 400.0
			if v < paras_v:
				paras_v = v
				paras = r
	return paras


func _draw_hud() -> void:
	var ci := _hud_c
	var s := ci.size
	var f := ThemeDB.fallback_font
	var vaalea := Color(1, 0.97, 0.9)
	if _phase == "loppu" or _phase == "alku":
		pass
	elif mode == "ykkonen":
		MG.box(ci, Rect2(20, 14, 330, 78 if _puddles.is_empty() else 110), Color(0.08, 0.07, 0.06, 0.8), 8)
		ci.draw_string(f, Vector2(34, 40), "YKKÖNEN", HORIZONTAL_ALIGNMENT_LEFT, 200, 18, vaalea)
		var acc := _inside / _total if _total > 0.2 else 1.0
		ci.draw_string(f, Vector2(140, 40), "%s %d %%" % ["pönttöön" if flush else "reikään", roundi(acc * 100.0)], HORIZONTAL_ALIGNMENT_LEFT, 200, 18,
			Color(0.5, 0.9, 0.5) if acc >= 0.85 else Color(1.0, 0.85, 0.4) if acc >= 0.6 else Color(1.0, 0.5, 0.4))
		# Rakko: tyhjenee pelin edetessä, väri kertoo paineen.
		var r := Rect2(34, 54, 300, 22)
		MG.box(ci, r.grow(3), Color(0.02, 0.02, 0.02, 0.8), 6)
		var jaljella := clampf(1.0 - _virta_t / PEE_TIME, 0.0, 1.0)
		ci.draw_rect(Rect2(r.position, Vector2(r.size.x * jaljella, r.size.y)), Color(0.95, 0.8, 0.2).lerp(Color(0.8, 0.55, 0.2), 1.0 - _paine_nyt))
		ci.draw_string(f, Vector2(r.position.x + 8, r.position.y + 17), "rakko", HORIZONTAL_ALIGNMENT_LEFT, 100, 15, Color(0.15, 0.1, 0.05))
		if _puddles.size() > 0:
			ci.draw_string(f, Vector2(34, 112), "lammikoita %d" % _puddles.size(), HORIZONTAL_ALIGNMENT_LEFT, 200, 18, Color(1.0, 0.75, 0.45))
	elif _phase == "ponnistus":
		MG.box(ci, Rect2(20, 14, 300, 50), Color(0.08, 0.07, 0.06, 0.8), 8)
		ci.draw_string(f, Vector2(34, 46), "KAKKONEN", HORIZONTAL_ALIGNMENT_LEFT, 200, 18, vaalea)
		for i in PUSHES:
			var c := Vector2(170 + i * 42, 39)
			ci.draw_circle(c, 14, Color(0.02, 0.02, 0.02, 0.8))
			ci.draw_circle(c, 11, Color(0.45, 0.85, 0.45) if i < _pushes else Color(0.3, 0.3, 0.3))
		# Painemittari: vihreä alue, punainen yläpää ja valkoinen osoitin.
		var r := Rect2(s.x - 110, s.y * 0.3, 40, 280)
		MG.box(ci, Rect2(r.position.x - 22, r.position.y - 8, r.size.x + 44, r.size.y + 46), Color(0.08, 0.07, 0.06, 0.8), 8)
		ci.draw_rect(r, Color(0.22, 0.22, 0.24))
		ci.draw_rect(Rect2(r.position.x, r.position.y, r.size.x, r.size.y * (1.0 - RED)), Color(0.85, 0.2, 0.15))
		ci.draw_rect(Rect2(r.position.x, r.end.y - r.size.y * GREEN.y, r.size.x, r.size.y * (GREEN.y - GREEN.x)), Color(0.3, 0.8, 0.35))
		ci.draw_rect(Rect2(r.position.x - 6, r.end.y - r.size.y * _paine - 3, r.size.x + 12, 6), Color(1, 1, 1) if _tauko <= 0.0 else Color(0.6, 0.6, 0.6))
		ci.draw_string(f, Vector2(r.position.x - 20, r.end.y + 28), "PAINE", HORIZONTAL_ALIGNMENT_CENTER, 80, 16, vaalea)
	elif _phase == "paperi" or _phase == "pyyhinta":
		MG.box(ci, Rect2(20, 14, 300, 50), Color(0.08, 0.07, 0.06, 0.8), 8)
		ci.draw_string(f, Vector2(34, 46), "PAPERI", HORIZONTAL_ALIGNMENT_LEFT, 200, 18, vaalea)
		ci.draw_string(f, Vector2(130, 46), "arkkeja %d" % _sheets, HORIZONTAL_ALIGNMENT_LEFT, 180, 18,
			Color(1.0, 0.5, 0.4) if _sheets >= PAPER_CLOG and flush else vaalea)
	if _say_t > 0.0:  # kerronta ylärivissä tilalaatikon vieressä: ei peitä päätä eikä pönttöä
		var w := 560.0
		MG.box(ci, Rect2(370, 14, w, 50), Color(0.98, 0.94, 0.82, 0.95), 10, 4, Color(0.35, 0.25, 0.15), 2)
		ci.draw_string(f, Vector2(370, 46), _say, HORIZONTAL_ALIGNMENT_CENTER, w, 20, Color(0.2, 0.14, 0.08))
	if _huuto_t > 0.0:
		_piirra_huuto(ci, s)


func _input(ev: InputEvent) -> void:
	if ev is InputEventMouseMotion:
		_hiiri += (ev as InputEventMouseMotion).relative


# --- Housut nilkoissa ---------------------------------------------------------------------------------------------------

## Housut kintuissa: kummankin nilkan ympärillä lahkeen haitarirypyt (neljä päällekkäistä, hieman vinoa ja eri sävyistä
## poimua), niiden päällä housujen vyötärölenkki molempien nilkkojen ympäri ja kalsarit pingottuneina säärien välissä.
## Verkkareissa lahkeen ulkosyrjän kolme raitaa näkyvät poimuissa. Paikat luetaan jalkaterän ja säären luista joka ruutu
## (_paivita_housut); lenkit rakennetaan jalkojen välin mukaan (_rakenna_lenkki, _rakenna_kalsarit).
## Kaikki osat ovat kangasta (pehmea): saavat painua kenkää ja säärtä vasten.
func _rakenna_housut() -> void:
	_housut = Node3D.new()
	_housut.name = "HousutNilkoissa"
	add_child(_housut)
	_housut_osat.clear()
	_lenkin_vali = -1.0
	var vari := _housujen_vari()
	var kankaat: Array = []
	for k: float in [1.0, 0.86]:
		var km := B.mat(Color(vari.r * k, vari.g * k, vari.b * k))
		km.roughness = 0.92
		kankaat.append(km)
	var raita := B.mat(Color(0.94, 0.94, 0.92))
	raita.roughness = 0.9
	var raidat: bool = _look_base.has("tracksuit")
	# Poimut: [pohja y, korkeus, a (sivulle), b (pitkin jalkaterää), kallistus x ja z (astetta), siirto x ja z]
	var poimut: Array = [
		[0.0, 0.04, 0.104, 0.146, 0.0, 0.0, 0.0, 0.0], [0.03, 0.038, 0.112, 0.138, 5.0, -4.0, 0.006, -0.008],
		[0.058, 0.036, 0.098, 0.128, -6.0, 5.0, -0.007, 0.006], [0.084, 0.034, 0.088, 0.11, 4.0, 6.0, 0.004, 0.004]]
	var paksuus := 1.14 if _look_base.get("ski_suit", false) else 1.0  # toppahaalarin kasa on muhkeampi (yläosa mukana)
	for i in 2:
		var kasa := Node3D.new()
		_housut.add_child(kasa)
		var ulko := -1.0 if i == 0 else 1.0  # lahkeen ulkosyrjä (kasan avaruus: +Z = varpaat, +X = hahmon vasen)
		for j in poimut.size():
			var q: Array = poimut[j]
			var y0: float = q[0]
			var h: float = q[1]
			var a: float = float(q[2]) * paksuus
			var bb: float = float(q[3]) * paksuus
			var m := MeshInstance3D.new()
			m.mesh = Pontto.sorvi([
				[y0, 0.05, 0.064, 0.0], [y0, a * 0.93, bb * 0.93, 0.03], [y0 + h * 0.3, a, bb, 0.03], [y0 + h * 0.72, a, bb, 0.03],
				[y0 + h, a * 0.92, bb * 0.92, 0.03], [y0 + h * 0.9, 0.05, 0.064, 0.0]], 18)
			m.material_override = kankaat[j % 2]
			m.position = Vector3(q[6] * ulko, 0, q[7])
			m.rotation_degrees = Vector3(q[4], 0, q[5] * ulko)
			m.set_meta("pehmea", true)
			kasa.add_child(m)
			if raidat:
				for r in 3:
					var rm := MeshInstance3D.new()
					var bx := BoxMesh.new()
					bx.size = Vector3(0.004, h * 0.62, 0.011)
					rm.mesh = bx
					rm.material_override = raita
					var z := 0.03 + (r - 1) * 0.021 + (0.008 if j % 2 == 1 else -0.006)
					rm.position = Vector3(-ulko * (a * sqrt(maxf(1.0 - pow((z - 0.03) / bb, 2.0), 0.0)) + 0.0005), y0 + h * 0.5, z)
					rm.rotation_degrees = Vector3(0, 0, (10.0 if j % 2 == 1 else -10.0) * ulko)
					rm.set_meta("pehmea", true)
					m.add_child(rm)
		_housut_osat.append(kasa)
	for nimi: String in ["Lenkki", "Kalsarit"]:
		var n := Node3D.new()
		n.name = nimi
		_housut.add_child(n)
		_housut_osat.append(n)
	_kalsarien_vali = -1.0


## Housujen vyötärö jalkojen välin d mukaan (lenkin avaruus: X nilkasta nilkkaan, +Z varpaat): poimujen päällä lepäävä
## lenkki molempien nilkkojen ympäri, kaksi vinoon painunutta kerrosta (kangas ja kuminauhakaulus).
func _rakenna_lenkki(d: float) -> void:
	var lenkki: Node3D = _housut_osat[2]
	for c in lenkki.get_children():
		c.queue_free()
	var vari := _housujen_vari()
	var kangas := B.mat(vari)
	kangas.roughness = 0.92
	var kuminauha := B.mat(Color(vari.r * 0.78, vari.g * 0.78, vari.b * 0.78))
	kuminauha.roughness = 0.95
	var a := d / 2.0 + 0.106
	var b := 0.134
	var osat: Array = [
		[kangas, Vector3(4.0, 0, 3.0), [[0.0, a - 0.05, b - 0.05], [0.0, a, b], [0.012, a + 0.006, b + 0.006], [0.026, a, b], [0.03, a - 0.014, b - 0.014], [0.022, a - 0.05, b - 0.05]]],
		[kuminauha, Vector3(-5.0, 0, -4.0), [[0.02, a - 0.05, b - 0.05], [0.022, a - 0.01, b - 0.01], [0.032, a - 0.006, b - 0.006], [0.044, a - 0.012, b - 0.012], [0.045, a - 0.022, b - 0.022], [0.03, a - 0.05, b - 0.05]]]]
	for o: Array in osat:
		var m := MeshInstance3D.new()
		m.mesh = Pontto.sorvi(o[2], 28)
		m.material_override = o[0]
		m.rotation_degrees = o[1]
		m.set_meta("pehmea", true)
		lenkki.add_child(m)
	_lenkin_vali = d


## Kalsarit pingottuneina säärien välissä (klassinen housut kintuissa -näky): valkoinen kangaslenkki molempien säärien
## ympäri, yläreunassa harmaa kuminauha ja edessä sepaluksen sauma. d = säärten väli lenkin korkeudella.
func _rakenna_kalsarit(d: float) -> void:
	var k: Node3D = _housut_osat[3]
	for c in k.get_children():
		c.queue_free()
	var valko := B.mat(Color(0.93, 0.93, 0.9))
	valko.roughness = 0.95
	var harmaa := B.mat(Color(0.7, 0.71, 0.72))
	harmaa.roughness = 0.9
	var a := d / 2.0 + 0.066
	var b := 0.074
	var kangas := MeshInstance3D.new()
	# Pingottunut kangas kapenee keskeltä: ylä- ja alareuna leveämmät kuin keskikohta.
	kangas.mesh = Pontto.sorvi([[0.0, a - 0.004, b - 0.004], [0.0, a, b], [0.03, a - 0.004, b - 0.01], [0.06, a, b - 0.002], [0.06, a - 0.004, b - 0.006],
		[0.03, a - 0.008, b - 0.014]], 24)
	kangas.material_override = valko
	kangas.set_meta("pehmea", true)
	k.add_child(kangas)
	var nauha := MeshInstance3D.new()
	nauha.mesh = Pontto.sorvi([[0.058, a - 0.005, b - 0.007], [0.058, a + 0.002, b], [0.078, a + 0.002, b + 0.001], [0.078, a - 0.005, b - 0.006]], 24)
	nauha.material_override = harmaa
	nauha.set_meta("pehmea", true)
	k.add_child(nauha)
	var sauma := MeshInstance3D.new()
	var bx := BoxMesh.new()
	bx.size = Vector3(0.004, 0.05, 0.003)
	sauma.mesh = bx
	sauma.material_override = harmaa
	sauma.position = Vector3(0.012, 0.03, b - 0.008)
	sauma.set_meta("pehmea", true)
	k.add_child(sauma)
	_kalsarien_vali = d


func _paivita_housut() -> void:
	if _housut == null or not is_instance_valid(_ch):
		return
	var fwd: Vector3 = (global_transform.basis.inverse() * (_ch.global_transform.basis * Vector3(0, 0, -1)))
	fwd = Vector3(fwd.x, 0, fwd.z).normalized()
	var yaw := atan2(fwd.x, fwd.z)
	var pts: Array = []
	var saaret: Array = []
	for i in 2:
		var lr := "_l" if i == 0 else "_r"
		var p := to_local(_ch.to_global(_ch.bone_position("foot" + lr)))
		var polvi := to_local(_ch.to_global(_ch.bone_position("calf" + lr)))
		var kasa: Node3D = _housut_osat[i]
		kasa.position = Vector3(p.x, _o.y, p.z)
		kasa.rotation.y = yaw
		pts.append(kasa.position)
		saaret.append(polvi.lerp(p, 0.58))
	var lenkki: Node3D = _housut_osat[2]
	var a: Vector3 = pts[0]
	var b: Vector3 = pts[1]
	var d := Vector2(b.x - a.x, b.z - a.z).length()
	if absf(d - _lenkin_vali) > 0.02:
		_rakenna_lenkki(d)
	lenkki.position = (a + b) / 2.0 + fwd * 0.03 + Vector3(0, 0.092, 0)
	lenkki.rotation = Vector3(0, atan2(-(b - a).z, (b - a).x) if d > 0.01 else yaw, 0)
	# Kalsarit säärissä: lenkin keskikohta säärten puolivälissä, akseli säärestä sääreen ja kallistus säärten mukana.
	var kals: Node3D = _housut_osat[3]
	var sa: Vector3 = saaret[0]
	var sb: Vector3 = saaret[1]
	var sd := sa.distance_to(sb)
	if absf(sd - _kalsarien_vali) > 0.02:
		_rakenna_kalsarit(sd)
	var x := (sb - sa).normalized() if sd > 0.01 else Vector3.RIGHT
	var ylos := (((to_local(_ch.to_global(_ch.bone_position("calf_l"))) - a) + (to_local(_ch.to_global(_ch.bone_position("calf_r"))) - b)) / 2.0).normalized()
	var z := x.cross(ylos).normalized()
	if z.dot(fwd) < 0.0:
		z = -z
	kals.transform = Transform3D(Basis(x, z.cross(x).normalized(), z).orthonormalized(), (sa + sb) / 2.0 - z.cross(x).normalized() * 0.035)


# --- Ykkönen ------------------------------------------------------------------------------------------------------------

func _alusta_ykkonen() -> void:
	_piv.position = _o + Vector3(0, 0, _seisoma())
	_ch.play("Idle", 0.0)
	_rakenna_housut()
	var rengas: Node3D = _d.get("rengas")
	if rengas != null:  # herrasmies nostaa renkaankin
		rengas.rotation_degrees.x = -Pontto.KANSI_KULMA
		_reuna_y = float(_d.get("reuna_y", _reuna_y))
	# Suihku: putki lentoradan pisteistä, rakennetaan joka ruutu.
	_suihku = MeshInstance3D.new()
	_suihku_mat = StandardMaterial3D.new()
	_suihku_mat.albedo_color = Color(0.98, 0.86, 0.22, 0.82)
	_suihku_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_suihku_mat.roughness = 0.1
	_suihku_mat.emission_enabled = true
	_suihku_mat.emission = Color(0.5, 0.4, 0.05)
	_suihku_mat.emission_energy_multiplier = 0.35
	_suihku_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	_suihku.material_override = _suihku_mat
	_suihku.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_suihku)
	_roiske = CPUParticles3D.new()
	_roiske.amount = 26
	_roiske.lifetime = 0.34
	_roiske.explosiveness = 0.0
	_roiske.direction = Vector3.UP
	_roiske.spread = 55.0
	_roiske.initial_velocity_min = 0.35
	_roiske.initial_velocity_max = 0.95
	_roiske.gravity = Vector3(0, -6.0, 0)
	var pisara := SphereMesh.new()
	pisara.radius = 0.0045
	pisara.height = 0.009
	pisara.radial_segments = 6
	pisara.rings = 3
	var pm := StandardMaterial3D.new()
	pm.albedo_color = Color(1.0, 0.95, 0.6, 0.9)
	pm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	pm.roughness = 0.15
	pisara.material = pm
	_roiske.mesh = pisara
	_roiske.emitting = false
	add_child(_roiske)
	if flush and _d.get("vesi") != null:  # pöntössä kelluva tumppi
		_tumppi = Node3D.new()
		_tumppi.position = _o + Vector3(0.03, float(_d.vesi_y) - _o.y + 0.004, -0.04)
		_tumppi.rotation.y = 0.7
		add_child(_tumppi)
		for osa: Array in [[0.016, Color(0.82, 0.58, 0.3), -0.007], [0.014, Color(0.93, 0.92, 0.88), 0.008]]:
			var m := MeshInstance3D.new()
			m.mesh = B.cyl(0.0042, 0.0042, osa[0], 8)
			m.material_override = B.mat(osa[1])
			m.rotation_degrees.z = 90.0
			m.position.x = osa[2]
			_tumppi.add_child(m)
	_stream = AudioStreamPlayer.new()
	_stream.bus = "SFX"
	_stream.stream = Sfx.stream("water")
	_stream.volume_db = -60.0
	add_child(_stream)


## Paine pelin edetessä (0..1): alussa täysi, loppua kohti hiipuu ja viimeiset tulevat tirauksina.
func _paine_kohdassa(u: float) -> float:
	if u < 0.04:
		return u / 0.04
	if u < 0.58:
		return 1.0
	if u < 0.86:
		return lerpf(1.0, 0.42, (u - 0.58) / 0.28)
	if u >= 1.0:
		return 0.0
	var k := (u - 0.86) / 0.14
	return 0.5 * maxf(0.0, sin(k * PI * 3.0)) * (1.0 - k * 0.4)


func _suunta() -> Vector3:
	return Vector3(sin(_aim.x) * cos(_aim.y), sin(_aim.y), -cos(_aim.x) * cos(_aim.y)).normalized()


## Suihkun lentorata kärjestä (pelin avaruudessa): pisteet ja osuma {"laji", "p", "pts"}. Lajit: vesi, posliini (kulhon
## sisäpinta), sisus (huussin sanko), reuna (rengas tai posliinin reuna), kansi (pystyssä oleva kansi), penkki, lattia.
func _lentorata(p0: Vector3, v: Vector3) -> Dictionary:
	var pts := PackedVector3Array([p0])
	var a := float(_d.get("sisa_a", _d.a)) if _reuna_y < float((_d.aukko as Vector3).y) - 0.001 else float(_d.a)
	var b := float(_d.get("sisa_b", _d.b)) if _reuna_y < float((_d.aukko as Vector3).y) - 0.001 else float(_d.b)
	var ua := float(_d.ulko_a)
	var ub := float(_d.ulko_b)
	var vesi_y := float(_d.vesi_y)
	var taka_z := float(_d.taka_z) - _o.z
	var penkki: Rect2 = _d.get("penkki", Rect2())
	var penkki_y := float(_d.get("penkki_y", -1.0))
	var sisalla := false
	var prev := p0
	for i in range(1, 110):
		var t := i * 0.012
		var p := p0 + v * t + Vector3(0, -4.9, 0) * t * t
		var q := p - _o
		if sisalla:
			var f := clampf((_reuna_y - p.y) / maxf(_reuna_y - vesi_y, 0.01), 0.0, 1.0)
			var ia := lerpf(a, float(_d.vesi_a), f)
			var ib := lerpf(b, float(_d.vesi_b), f)
			if p.y <= vesi_y:
				pts.append(Vector3(p.x, vesi_y, p.z))
				return {"laji": "vesi" if flush else "sisus", "p": Vector3(p.x, vesi_y, p.z), "pts": pts}
			if pow(q.x / ia, 2.0) + pow(q.z / ib, 2.0) >= 1.0:
				pts.append(p)
				return {"laji": "posliini" if flush else "sisus", "p": p, "pts": pts}
		else:
			if q.z <= taka_z and p.y >= _reuna_y and p.y <= float(_d.taka_y) and absf(q.x) <= float(_d.taka_a):
				pts.append(p)
				return {"laji": "kansi", "p": Vector3(p.x, p.y, _o.z + taka_z), "pts": pts}
			if prev.y >= _reuna_y and p.y < _reuna_y:
				if pow(q.x / a, 2.0) + pow(q.z / b, 2.0) <= 1.0:
					sisalla = true
					pts.append(p)
					prev = p
					continue
				elif pow(q.x / ua, 2.0) + pow(q.z / ub, 2.0) <= 1.0 or (flush and q.z < 0.0 and absf(q.x) <= ua and q.z > taka_z):
					pts.append(p)
					return {"laji": "reuna", "p": Vector3(p.x, _reuna_y, p.z), "pts": pts}
			if penkki_y > 0.0 and penkki.has_point(Vector2(p.x, p.z)) and p.y <= penkki_y:
				pts.append(p)
				# penkin kansi ylhäältä tai etulauta edestä
				var ylta := prev.y >= penkki_y
				return {"laji": "penkki", "p": Vector3(p.x, penkki_y, p.z) if ylta else Vector3(p.x, p.y, penkki.end.y), "pts": pts, "pysty": not ylta}
			if p.y < _reuna_y and pow(q.x / ua, 2.0) + pow(q.z / ub, 2.0) <= 0.7 and flush:
				pts.append(p)  # kulhon ulkokylki: valuu lattialle
				return {"laji": "reuna", "p": p, "pts": pts, "pysty": true}
		if p.y <= _o.y:
			pts.append(Vector3(p.x, _o.y, p.z))
			return {"laji": "lattia", "p": Vector3(p.x, _o.y, p.z), "pts": pts}
		pts.append(p)
		prev = p
	return {"laji": "lattia", "p": Vector3(prev.x, _o.y, prev.z), "pts": pts}


## Suihkun kärki ja tyvi pelin avaruudessa: [kärki, tyvi, säde]. Ennen kuin ketju on simuloitu, arvio lantiosta.
func _karki() -> Array:
	var k: Array = _ch.gen_karki()
	if k.is_empty():
		var pel := to_local(_ch.to_global(_ch.bone_position("pelvis")))
		return [pel + Vector3(0, -0.1, -0.16), pel + Vector3(0, -0.09, -0.08), 0.016]
	var tip := to_local(k[0])
	var chains: Array = _ch.get("_gen_chains")
	var root := to_local((chains[0] as Dictionary).p[0])
	return [tip, root, float(k[2])]


func _ykkonen(delta: float) -> void:
	_keys.set_text("[%s/%s] suunta   [%s/%s] kaari (tai hiiri)   %s lopeta" % [Settings.action_key("left"), Settings.action_key("right"),
		Settings.action_key("forward"), Settings.action_key("back"), Settings.cap("mount")])
	var virtaa := _phase == "virta"
	if virtaa:
		_virta_t += delta
		if _virta_t >= PEE_TIME:
			_vaihe("ravistus")
			virtaa = false
	var u := _virta_t / PEE_TIME
	_paine_nyt = _paine_kohdassa(u) if virtaa else 0.0
	# Ohjaus: näppäimet ja hiiri; tähtäys vaeltaa itsestään, humalassa enemmän.
	var move := Vector2(Input.get_axis("left", "right"), Input.get_axis("back", "forward"))
	if autopilot:
		move = _botti()
	_aim += move * delta * 1.25 + Vector2(_hiiri.x, -_hiiri.y) * 0.0035
	_hiiri = Vector2.ZERO
	if virtaa:
		var voima := 0.28 + drunk * 0.7
		_drift = (_drift + Vector2(randf_range(-1, 1), randf_range(-1, 1)) * delta * 5.0 * voima).limit_length(voima)
		_drift *= pow(0.3, delta)
		_aim += _drift * delta
	_aim.x = clampf(_aim.x, -SIVU, SIVU)
	_aim.y = clampf(_aim.y, KAARI.x, KAARI.y)
	var sway := sin(_t * 1.3) * 0.035 * drunk
	_piv.rotation.z = sway
	# Ote ja suunta: vasen käsi pitää kiinni, oikea lanteella.
	var dir := _suunta()
	_ch.gen_pito = global_transform.basis * dir
	_jalat(_ch)
	_kadet_ykkonen(dir)
	var k := _karki()
	var tip: Vector3 = k[0]
	if not virtaa or _paine_nyt <= 0.02:
		_suihku.mesh = null
		_roiske.emitting = false
		_aani(-60.0, 1.0)
		if _d.get("vesi") != null:
			(_d.vesi as MeshInstance3D).material_override.set_shader_parameter("osuma_voima", 0.0)
		return
	var v := dir * lerpf(V_MIN, V_MAX, _paine_nyt)
	var r := _lentorata(tip, v)
	_osuma_laji = r.laji
	_osuma_p = r.p
	_piirra_suihku(r.pts, float(k[2]))
	_total += delta
	var sisaan: bool = r.laji in ["vesi", "posliini", "sisus"]
	if sisaan:
		_inside += delta
	_roiske.emitting = true
	_roiske.position = r.p + Vector3(0, 0.004, 0)
	_miss_cd = maxf(0.0, _miss_cd - delta)
	var vesi: MeshInstance3D = _d.get("vesi")
	match r.laji:
		"vesi":
			_aani(-7.0, 1.25)
			_kelta = minf(1.0, _kelta + delta / PEE_TIME * 1.25)
			if vesi != null:
				var uv := Vector2(0.5 + (r.p.x - _o.x) / float(_d.vesi_a) * 0.5, 0.5 + (r.p.z - _o.z) / float(_d.vesi_b) * 0.5)
				var m: ShaderMaterial = vesi.material_override
				m.set_shader_parameter("osuma", uv)
				m.set_shader_parameter("osuma_voima", 0.6 + 0.4 * _paine_nyt)
				m.set_shader_parameter("keltaisuus", _kelta)
			_osuma_tumppiin(r.p, delta)
		"posliini":
			_aani(-16.0, 0.95)
			_kelta = minf(1.0, _kelta + delta / PEE_TIME * 1.25)
			if vesi != null:
				(vesi.material_override as ShaderMaterial).set_shader_parameter("osuma_voima", 0.0)
				(vesi.material_override as ShaderMaterial).set_shader_parameter("keltaisuus", _kelta)
		"sisus":
			_aani(-15.0, 0.6)
		_:
			_aani(-9.0, 0.7 if r.laji == "lattia" else 0.85)
			if vesi != null:
				(vesi.material_override as ShaderMaterial).set_shader_parameter("osuma_voima", 0.0)
			_lammikko(r, delta)
			if _miss_cd <= 0.0:
				_miss_cd = 2.2
				_sano(LINES.pee_miss.pick_random(), 1.6)
				_ch.ilmeet.hetki("yllattynyt", 0.7, 0.8)
				_huuda("yk_ohi", 1.0, false, true)
	if u > 0.6 and not _heikko_sanottu:
		_heikko_sanottu = true
		_sano(LINES.pee_weak.pick_random(), 2.0)
		_huuda("yk_heikko", 0.7)


## Testibotti: hakee kaaren, jolla suihku osuu aukon keskelle nykyisellä paineella, ja ohjaa sitä kohti.
func _botti() -> Vector2:
	var k := _karki()
	var nopeus := lerpf(V_MIN, V_MAX, maxf(_paine_nyt, 0.3))
	var paras := _aim.y
	var paras_e := INF
	for i in 40:
		var kaari := lerpf(KAARI.x, KAARI.y, i / 39.0)
		var d := Vector3(0, sin(kaari), -cos(kaari))
		var r := _lentorata(k[0], d * nopeus)
		var e := Vector2(r.p.x - _o.x, r.p.z - _o.z + 0.02).length() + (0.0 if r.laji in ["vesi", "posliini", "sisus"] else 1.0)
		if e < paras_e:
			paras_e = e
			paras = kaari
	var tavoite := Vector2(autopilot_ohi, paras + autopilot_ohi * 0.6)
	return ((tavoite - _aim) * 6.0).limit_length(1.0)


func _kadet_ykkonen(dir: Vector3) -> void:
	var ch := _ch
	var k := _karki()
	var tip := ch.to_local(to_global(k[0]))
	var root := ch.to_local(to_global(k[1]))
	var ax := (tip - root).normalized() if (tip - root).length() > 0.01 else Vector3(0, -0.5, -1).normalized()
	# Vasen käsi (kauempana kamerasta) tarttuu varteen tyven puolelta: kämmen oikealle, sormet alta ympäri, peukalo päällä.
	var p := root.lerp(tip, 0.42)
	Ote.tartu(ch, "_l", maxf(float(k[2]), 0.014) + 0.004, p, ax, Vector3(1, 0.15, 0).normalized(), Vector3(0.15, -0.8, -0.55).normalized(),
		ch.bone_position("pelvis") + Vector3(-0.36, 0.14, 0.1))
	# Oikea käsi lanteella (humalassa nojaa selkä hieman taakse).
	var pel: Vector3 = ch.bone_position("pelvis")
	var hp := pel + Vector3(0.19, 0.1, 0.0)
	ch.set_ik("arm_r", "upperarm_r", "lowerarm_r", "hand_r", hp, hp + Vector3(0.26, 0.18, 0.3))  # kyynärpää sivulle ja taakse
	ch.set_ik_orient("arm_r", _kammen("_r", Vector3(0, -0.5, -1).normalized(), Vector3(-1, 0, 0)), 1.0)
	# Katse alas työhön: pää ja niska eteen.
	ch.set_override("Head", Vector3.RIGHT, -0.42)
	ch.set_override("neck_01", Vector3.RIGHT, -0.2)
	ch.set_override("spine_03", Vector3.RIGHT, -0.08)


func _piirra_suihku(pts: PackedVector3Array, sade: float) -> void:
	if pts.size() < 2:
		_suihku.mesh = null
		return
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := pts.size()
	var sivut := 6
	var katko := _paine_nyt < 0.4  # heikko paine: suihku katkeilee pisaroiksi
	for i in n:
		var d := (pts[mini(i + 1, n - 1)] - pts[maxi(i - 1, 0)]).normalized()
		var u := d.cross(Vector3.RIGHT)
		if u.length() < 0.01:
			u = d.cross(Vector3.UP)
		u = u.normalized()
		var w := d.cross(u).normalized()
		var f := float(i) / float(n - 1)
		var r := lerpf(0.004, 0.007, f) * (0.8 + 0.2 * _paine_nyt)  # hieman oikeaa paksumpi: näkyy pelikameran etäisyydeltä
		r *= 1.0 + 0.25 * sin(f * 40.0 - _t * 30.0)  # virtauksen väre
		if katko and int(f * 14.0 - _t * 9.0) % 2 == 0:
			r *= 0.12
		for s in sivut:
			var a := TAU * s / sivut
			st.set_normal(u * cos(a) + w * sin(a))
			st.add_vertex(pts[i] + (u * cos(a) + w * sin(a)) * r)
	for i in n - 1:
		for s in sivut:
			var a0 := i * sivut + s
			var a1 := i * sivut + (s + 1) % sivut
			st.add_index(a0)
			st.add_index(a1)
			st.add_index(a0 + sivut)
			st.add_index(a1)
			st.add_index(a1 + sivut)
			st.add_index(a0 + sivut)
	_suihku.mesh = st.commit()


## Ohi mennyt: lammikko osumakohtaan. Lähekkäiset osumat kasvattavat samaa lammikkoa.
func _lammikko(r: Dictionary, delta: float) -> void:
	var p: Vector3 = r.p
	if r.laji == "kansi" or r.get("pysty", false):
		# pystypinnasta valuu alas: lammikko kertyy sen juureen
		p = Vector3(p.x, _reuna_y if r.laji == "kansi" else _o.y, p.z + (0.02 if r.laji == "kansi" else 0.03))
	for l: Dictionary in _puddles:
		if (l.p as Vector3).distance_to(p) < maxf(float(l.r) * 0.9, 0.05):
			if float(l.r) >= float(l.raja) and l.has("valuu"):  # penkin reunalle asti kasvanut lammikko valuu lattialle
				_lammikko({"laji": "lattia", "p": l.valuu}, delta)
				return
			l.r = minf(float(l.r) + delta * 0.035, float(l.raja))
			(l.n as MeshInstance3D).scale = Vector3(l.r, 1, float(l.r) * float(l.muoto))
			return
	var m := MeshInstance3D.new()
	m.mesh = Pontto.levy(1.0, 1.0, 18)
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.93, 0.78, 0.2, 0.72)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.roughness = 0.05
	mat.metallic_specular = 0.8
	m.material_override = mat
	m.position = p + Vector3(0, 0.0025 + 0.0003 * _puddles.size(), 0)
	m.rotation.y = randf() * TAU
	var l := {"p": p, "r": 0.022, "n": m, "muoto": randf_range(0.7, 1.0), "raja": 0.13}
	if r.laji == "penkki" and _d.has("penkki"):  # lammikko ei kasva penkin etureunan yli ilmaan
		var etu: float = (_d.penkki as Rect2).end.y
		l.raja = clampf(etu - p.z - 0.004, 0.022, 0.13)
		l.valuu = Vector3(p.x, _o.y, etu + 0.06)
	m.scale = Vector3(l.r, 1, l.r * l.muoto)
	add_child(m)
	_puddles.append(l)


func _osuma_tumppiin(p: Vector3, delta: float) -> void:
	if _tumppi == null or _tumppi_upposi:
		return
	# Tumppi ajelehtii hitaasti; osuma työntää sitä ja kastelee.
	if Vector2(p.x - _tumppi.position.x, p.z - _tumppi.position.z).length() < 0.035:
		_tumppi_t += delta
		_tumppi.rotation.y += delta * 5.0
		_tumppi.position.y = _o.y + float(_d.vesi_y) - _o.y + 0.004 - 0.006 * _tumppi_t / TUMPPI_AIKA
		if _tumppi_t >= TUMPPI_AIKA:
			_tumppi_upposi = true
			_sano(LINES.pee_tumppi.pick_random(), 2.2)
			_huuda("yk_tumppi", 0.7)
			Sfx.palaute("onnistuminen", -8.0)
			_ch.ilmeet.hetki("hymy", 1.6, 0.9)


func _aani(db: float, pitch: float) -> void:
	if _stream == null:
		return
	if db > -50.0 and not _stream.playing:
		_stream.play()
	_stream.volume_db = lerpf(_stream.volume_db, db, 0.2)
	_stream.pitch_scale = lerpf(_stream.pitch_scale, pitch, 0.2)
	if db <= -50.0 and _stream.volume_db < -45.0 and _stream.playing:
		_stream.stop()


# --- Kakkonen -----------------------------------------------------------------------------------------------------------

func _alusta_kakkonen() -> void:
	_ch.play("Sitting_Idle", 0.0)
	_rakenna_housut()
	var istuin: Vector3 = (_d.aukko as Vector3) + Vector3(0, 0, -TAKANA)
	if Seat.of(kaluste).is_empty():
		Seat.spot(kaluste, {"seat": istuin, "front": Vector3(0, 0, 1), "solids": _d.get("solids", []), "ground": float(_d.lattia)})
	# Karkea asento heti (verkkoa ei voi vielä paistaa); tarkka istutus kolmen ruudun päästä (_istuta).
	Pose.seat(_ch, Vector3(0, 0, 1), istuin)
	_ch.gen_pito = global_transform.basis * ALAS
	_ch.gen_aukko = true
	var paperi: Node3D = _d.get("paperi")
	if paperi != null:
		_rulla = paperi.get_node_or_null("Rulla")
		_liuska = paperi.get_node_or_null("Liuska")
	_mytty = MeshInstance3D.new()
	_mytty.mesh = B.sphere(1.0, 8)
	var pm := B.mat(Color(0.97, 0.96, 0.93))
	pm.roughness = 1.0
	_mytty.material_override = pm
	_mytty.visible = false
	add_child(_mytty)
	_kasa = MeshInstance3D.new()  # lattialle valuva paperi, kun arkkeja on yli liuskan mitan
	_kasa.mesh = B.sphere(1.0, 10)
	_kasa.material_override = pm
	_kasa.set_meta("pehmea", true)
	_kasa.visible = false
	add_child(_kasa)
	_hiki = CPUParticles3D.new()  # hikipisarat kovassa ponnistuksessa
	_hiki.amount = 5
	_hiki.lifetime = 0.55
	_hiki.direction = Vector3.UP
	_hiki.spread = 70.0
	_hiki.initial_velocity_min = 0.5
	_hiki.initial_velocity_max = 0.9
	_hiki.gravity = Vector3(0, -3.5, 0)
	var hp := SphereMesh.new()
	hp.radius = 0.007
	hp.height = 0.02
	hp.radial_segments = 6
	hp.rings = 3
	var hm := StandardMaterial3D.new()
	hm.albedo_color = Color(0.75, 0.9, 1.0, 0.85)
	hm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	hm.roughness = 0.1
	hp.material = hm
	_hiki.mesh = hp
	_hiki.emitting = false
	add_child(_hiki)


func _istuta() -> void:
	Pose.sit(_ch, kaluste, Pose.SUORA)
	_istuu = true


## Istunnon venyessä kuulolla oleva koputtaa ja kyselee.
func _karsimaton(delta: float) -> void:
	_odotus_t -= delta
	if _odotus_t <= 0.0:
		_odotus_t = randf_range(11.0, 16.0)
		_huuda("odotus", 1.0, true)


func _ponnistus(delta: float) -> void:
	_keys.set_text("[%s] pidä pohjassa: ponnista, päästä vihreällä   %s lopeta" % [Settings.action_key("interact"), Settings.cap("mount")])
	_tauko = maxf(0.0, _tauko - delta)
	_karsimaton(delta)
	var pohjassa := Input.is_action_pressed("interact") or Input.is_action_pressed("brake")
	if autopilot:
		pohjassa = _tauko <= 0.0 and _paine < (GREEN.x + GREEN.y) / 2.0
	if _tauko > 0.0:
		_paine = maxf(0.0, _paine - delta * 1.6)
		_pito = false
		return
	if pohjassa:
		_pito = true
		# Paine nousee kiihtyen; jokainen onnistuminen nopeuttaa, humala nykii.
		_paine += delta * (0.38 + _paine * 0.5 + _pushes * 0.12) * (1.0 + drunk * sin(_t * 9.0) * 0.5)
		if _paine >= RED:
			_lisaa_tuotos("papanat")
			_hard += 1
			_tauko = 1.5
			_taakse = 1.0
			_pito = false
			Sfx.play("groan", -4.0)
			_sano(LINES.poo_hard.pick_random(), 1.8)
			_huuda("ka_liikaa", 1.0, false, true)
			_ch.ilmeet.hetki("tuska", 1.5, 1.0)
	elif _pito:
		_pito = false
		if _paine >= GREEN.x and _paine <= GREEN.y:
			_pushes += 1
			_tauko = 1.3
			_rentous = 1.0
			_plop_t = 0.28 if flush else 0.5  # huussissa pudotus kestää
			_lisaa_tuotos("pokale")
			Sfx.play("grunt", -6.0, randf_range(0.9, 1.05))
			if randf() < 0.5:
				Sfx.play("fart", -4.0, randf_range(0.9, 1.2))
			_ch.ilmeet.hetki("helpotus", 1.5, 1.0)
			if _pushes >= PUSHES:
				_vaihe("paperi")
				_sano(LINES.paper.pick_random(), 2.4)
				_huuto_ika = 99.0
				_huuda("paperi")
			else:
				_sano(LINES.poo_push.pick_random(), 1.5)
				_huuda("ka_ok", 0.7)
		elif _paine > 0.12:
			if _paine > GREEN.y:  # yli vihreän mutta alle punaisen: tulos jäi kireäksi
				_hard += 1
				_taakse = 0.6
				Sfx.play("groan", -8.0)
				_sano(LINES.poo_hard.pick_random(), 1.6)
				_huuda("ka_liikaa", 0.8, false, true)
				_ch.ilmeet.hetki("tuska", 1.2, 0.8)
			else:
				_weak += 1
				Sfx.play("grunt", -12.0, 1.2)
				_sano(LINES.poo_weak.pick_random(), 1.4)
				_huuda("ka_heikko", 1.0, false, true)
				_ch.ilmeet.hetki("surullinen", 1.2, 0.7)
			_tauko = 1.0
	else:
		_paine = maxf(0.0, _paine - delta * 0.8)


## Tuotos kulhoon (vain vesivessa: huussin kuoppa on pimeä): onnistunut ponnistus = pökäle, liian kova = papanoita,
## pyyhintä = paperimyttyjä. Kelluvat vedessä puoliksi upoksissa; veto pyörittää ne viemäriin (_loppu).
func _lisaa_tuotos(laji: String) -> void:
	if not flush or _d.get("vesi") == null:
		return
	if _tuotos == null:
		_tuotos = Node3D.new()
		_tuotos.name = "Tuotokset"
		_tuotos.position = Vector3(_o.x, float(_d.vesi_y), _o.z)
		add_child(_tuotos)
	var n := Node3D.new()
	var ruskea := B.mat(Color(0.33, 0.2, 0.09).lerp(Color(0.24, 0.14, 0.06), randf()))
	ruskea.roughness = 0.5
	match laji:
		"pokale":  # kaareva makkara: viisi limittäistä palloa, päät kapenevat
			var pituus := randf_range(0.075, 0.1)
			for i in 6:
				var u := i / 5.0 - 0.5
				var m := MeshInstance3D.new()
				m.mesh = B.sphere(0.017 * [0.7, 0.95, 1.0, 1.0, 0.92, 0.65][i], 10)
				m.material_override = ruskea
				m.scale = Vector3(1.25, 1.0, 1.0)
				m.position = Vector3(u * pituus, 0.0, 0.03 * u * u)
				m.rotation.y = -0.6 * u
				n.add_child(m)
		"papanat":
			for i in 4:
				var m := MeshInstance3D.new()
				m.mesh = B.sphere(randf_range(0.008, 0.012), 8)
				m.material_override = ruskea
				m.position = Vector3(randf_range(-0.02, 0.02), -0.002, randf_range(-0.02, 0.02))
				n.add_child(m)
		"paperi":  # märkä paperimytty: litteä, ryppyinen
			var pm := B.mat(Color(0.95, 0.94, 0.9))
			pm.roughness = 0.9
			for i in 3:
				var m := MeshInstance3D.new()
				m.mesh = B.sphere(randf_range(0.016, 0.024), 8)
				m.material_override = pm
				m.scale = Vector3(1.0, 0.4, randf_range(0.7, 1.0))
				m.position = Vector3(randf_range(-0.014, 0.014), 0.003 + i * 0.002, randf_range(-0.014, 0.014))
				m.rotation.y = randf() * TAU
				n.add_child(m)
	var a := randf() * TAU
	var r := sqrt(randf()) * 0.62
	n.set_meta("r", r)
	n.set_meta("a", a)
	n.position = Vector3(cos(a) * r * float(_d.vesi_a), -0.004, sin(a) * r * float(_d.vesi_b))
	n.rotation.y = randf() * TAU
	_tuotos.add_child(n)
	_tuotos_osat.append(n)


func _paperi(delta: float) -> void:
	_keys.set_text("%s vedä arkki   %s repäise ja pyyhi   %s lopeta" % [Settings.cap("interact"), Settings.cap("brake"), Settings.cap("mount")])
	_veto = maxf(0.0, _veto - delta * 4.0)
	_karsimaton(delta)
	var veda := Input.is_action_just_pressed("interact")
	var valmis := Input.is_action_just_pressed("brake")
	if autopilot and _t > 0.5:
		veda = _sheets < autopilot_arkit and _veto <= 0.0
		valmis = _sheets >= autopilot_arkit and _veto <= 0.0
	if veda:
		_sheets += 1
		_veto = 1.0
		Sfx.play("paperi", -8.0, randf_range(1.2, 1.5))
		if _sheets == PAPER_CLOG and flush:
			_ch.ilmeet.hetki("epaluulo", 1.2, 0.8)
		if _sheets == PAPER_OK.y + 1:
			_huuto_ika = 99.0
			_huuda("paperi_liikaa")
	elif valmis and _sheets > 0:
		Sfx.play("cloth", -10.0, 1.8)
		for i in clampi(ceili(_sheets / 2.0), 1, 7):
			_lisaa_tuotos("paperi")
		_vaihe("pyyhinta")


## Olemus istuessa kertoo tilanteen: ponnistaessa selkä painuu eteen, leuka rintaan, hartiat korviin ja koko mies tärisee;
## liian kovaa -> pää ja selkä taakse irvistäen; onnistuminen -> rojahdus taakse silmät kiinni. Paperivaiheessa oikea käsi
## vetää arkin kerrallaan rullasta, pyyhkiessä kallistus sivulle.
func _olemus(delta: float) -> void:
	if not _istuu:
		return
	var ch := _ch
	var tavoite := _paine if _phase == "ponnistus" else 0.0
	_jannitys = lerpf(_jannitys, tavoite, 1.0 - pow(0.001, delta))
	_rentous = maxf(0.0, _rentous - delta / 1.6)
	_taakse = maxf(0.0, _taakse - delta / 1.2)
	ch.gen_pito = global_transform.basis * ALAS
	var j := _jannitys
	var rento := sin(clampf(_rentous, 0.0, 1.0) * PI * 0.5)
	var kipu := sin(clampf(_taakse, 0.0, 1.0) * PI * 0.5)
	var tarina := sin(_t * 46.0) * j * j * 0.03
	var noja := clampf(0.14 + 0.6 * j - 0.26 * rento - 0.34 * kipu, -0.1, 0.7)
	var sivu := 0.0
	if _phase == "pyyhinta":  # kallistus vasemmalle pakaralle, oikea käsi taakse
		sivu = sin(clampf(_t / 1.5, 0.0, 1.0) * PI) * 0.28
		noja = 0.3
	ch.set_override("spine_01", Vector3.RIGHT, -noja * 0.5 + tarina)
	ch.set_override("spine_02", Vector3.RIGHT, -noja * 0.4 - tarina * 0.5)
	ch.set_override("spine_03", Vector3.BACK, sivu)
	ch.set_override("neck_01", Vector3.RIGHT, -0.22 * j + 0.2 * kipu + 0.12 * rento)
	ch.set_override("Head", Vector3.RIGHT, noja * 0.5 - 0.3 * j + 0.42 * kipu + 0.3 * rento + tarina * 1.5)
	ch.set_override("clavicle_l", Vector3.BACK, -0.22 * j)
	ch.set_override("clavicle_r", Vector3.BACK, 0.22 * j)
	if _phase == "ponnistus" and _tauko <= 0.0:
		if j > 0.25:
			ch.ilmeet.aseta("vihainen" if j < RED - 0.12 else "tuska", clampf(j * 1.4, 0.0, 1.0))
		else:
			ch.ilmeet.aseta("neutraali")
	_hiki.emitting = _phase == "ponnistus" and _pito and j > 0.55
	_hiki.position = to_local(ch.to_global(ch.bone_position("Head"))) + Vector3(0, 0.14, 0)
	# Molskahdus hetken päästä onnistumisesta (huussissa tömähdys syvältä).
	if _plop_t > 0.0:
		_plop_t -= delta
		if _plop_t <= 0.0:
			if flush:
				Sfx.play("molskahdus", -14.0, 1.7)
				if randf() < 0.3:
					_sano(LINES.poo_splash.pick_random(), 1.5)
					ch.ilmeet.hetki("yllattynyt", 0.9, 1.0)
			else:
				Sfx.play("molskahdus", -22.0, 0.55)
	if _phase != "paperi" and _phase != "pyyhinta":
		return
	# Paperi: rulla pyörii ja pienenee, liuska pitenee arkin kerrallaan ja käsi vetää sen alas.
	var vedetty := float(_sheets) - _veto
	var pituus := ARKKI * (1.0 + minf(vedetty, 4.6)) if _phase == "paperi" else ARKKI
	if _liuska != null:
		_liuska.scale.y = maxf(pituus, 0.02)
	if _rulla != null:
		_rulla.rotation.x = -vedetty * 1.2
		var rs := clampf(1.0 - _sheets * 0.03, 0.55, 1.0)
		_rulla.scale = Vector3(1, rs, rs)
	if _liuska != null and _phase == "paperi":
		var yla := to_local(_liuska.global_position)
		var ulos := (global_transform.basis.inverse() * (_d.paperi as Node3D).global_transform.basis.z).normalized()  # seinästä huoneeseen
		_kasa.visible = vedetty > 4.6
		if _kasa.visible:
			var ks := minf(0.03 + (vedetty - 4.6) * 0.012, 0.14)
			_kasa.scale = Vector3(ks, ks * 0.45, ks)
			_kasa.position = Vector3(yla.x, _o.y + ks * 0.3, yla.z) + ulos * 0.02
		# Käsi nipistää liuskaa rullan alta ja vetää arkin mitan alas; seuraava veto alkaa taas ylhäältä.
		var kohde := yla + Vector3(0, -0.07 - ARKKI * (1.0 - _veto), 0) + ulos * 0.03
		_kasi_kohde = _kasi_kohde.lerp(kohde, 1.0 - pow(0.00002, delta)) if _kasi_kohde != Vector3.ZERO else kohde
		var kp: Vector3 = ch.to_local(to_global(_kasi_kohde))
		var ul: Vector3 = ch.global_transform.basis.inverse() * (global_transform.basis * ulos)
		ch.set_ik("arm_r", "upperarm_r", "lowerarm_r", "hand_r", kp, kp + ul * 0.25 + Vector3(0, 0.2, 0.25))
		# Kämmen taakse (kyynärvarsi sisäkierrossa, peukalo seinään päin): kämmen seinää vasten vaatisi 180°:n kierron.
		# Asento häivytetään sisään: ensimmäisillä ruuduilla kyynärvarsi on vielä reiden päällä.
		ch.set_ik_orient("arm_r", _kammen("_r", (-ul * 0.5 + Vector3(0, -0.85, 0)).normalized(), (Vector3(0, 0, 1) + ul * 0.25).normalized(), 0.6),
			clampf(_t / 0.35, 0.0, 1.0))
	elif _phase == "pyyhinta":
		_kasa.visible = false
		var pel: Vector3 = ch.bone_position("pelvis")
		var k := sin(clampf(_t / 1.5, 0.0, 1.0) * PI)
		# Hahmon avaruus: +X = oikea, +Z = taakse. Käsi oikean pakaran viereen (ei kannen eikä säiliön sisään).
		var kp := pel + Vector3(0.3, 0.1, -0.05).lerp(Vector3(0.22, -0.1, 0.12), k)
		ch.set_ik("arm_r", "upperarm_r", "lowerarm_r", "hand_r", kp, kp + Vector3(0.3, 0.25, 0.15))
		ch.set_ik_orient("arm_r", _kammen("_r", Vector3(-0.3, -0.9, 0.3).normalized(), Vector3(-1, 0, 0)), 0.6)
		_mytty.visible = true
		var ms := 0.022 + 0.004 * minf(_sheets, 12)
		_mytty.scale = Vector3(ms, ms * 0.8, ms)
		_mytty.position = to_local(ch.to_global(ch.bone_position("hand_r"))) + Vector3(0, -0.05, 0)
		ch.ilmeet.aseta("vihainen", 0.4)


# --- Kulku --------------------------------------------------------------------------------------------------------------

func _vaihe(p: String) -> void:
	_phase = p
	_t = 0.0


func _process(delta: float) -> void:
	if _ended:
		return
	_t += delta
	_say_t = maxf(0.0, _say_t - delta)
	_huuto_t = maxf(0.0, _huuto_t - delta)
	_huuto_ika += delta
	_hud_c.queue_redraw()
	if _phase != "loppu" and (Input.is_action_just_pressed("mount") or Input.is_key_pressed(KEY_ESCAPE)):
		_valmis()
		return
	_paivita_housut()
	match _phase:
		"alku":
			# Ruutu aukeaa mustasta, kun hahmo on paikallaan (istutus vaatii kolme ruutua hahmon luonnista).
			if mode == "kakkonen" and not _istuu and Engine.get_process_frames() >= int(_ch.born_frame) + 4:
				_istuta()
			_fade.color.a = clampf(1.0 - (_t - 0.25) / 0.3, 0.0, 1.0)
			if mode == "ykkonen":
				_ykkonen(delta)
			else:
				_olemus(delta)
			if _t > (1.3 if mode == "ykkonen" else 0.9) and (mode == "ykkonen" or _istuu):
				_fade.color.a = 0.0
				_vaihe("virta" if mode == "ykkonen" else "ponnistus")
				_huuda("yk_alku" if mode == "ykkonen" else "ka_alku")
		"virta", "ravistus":
			_ykkonen(delta)
			if _phase == "ravistus":
				# viimeiset tipat: pari ravistusta
				_aim.y = clampf(_aim.y + sin(_t * 26.0) * delta * 3.5, KAARI.x, KAARI.y)
				if _t > 0.9:
					_done = true
					_lopetus()
		"ponnistus":
			_ponnistus(delta)
			_olemus(delta)
		"paperi":
			_paperi(delta)
			_olemus(delta)
		"pyyhinta":
			_olemus(delta)
			if _t > 1.5:
				_done = true
				_lopetus()
		"loppu":
			_loppu(delta)


## Loppu: ruutu pimenee, hahmo pukeutuu ja kamera siirtyy lähikuvaan kulhosta. Tuotokset näkyvät hetken (keltainen vesi,
## pökäleet, paperi), sitten hahmo kurottaa ja painaa huuhtelunappia (huussissa laskee kannen) ja veto vie ne mennessään.
## Tukos: vesi nousee sameana ja tuotokset jäävät kellumaan.
const NAYTTO := 1.7  # ruudun avautumisesta vetoon (s): tuotosten katseluaika
var _puettu := false
var _vedetty := false


func _lopetus() -> void:
	_vaihe("loppu")
	_keys.set_text("")
	if _stream != null:
		_stream.stop()
	if _suihku != null:
		_suihku.mesh = null
		_roiske.emitting = false


func _loppu(delta: float) -> void:
	if not _puettu:
		_fade.color.a = clampf(_t / 0.3, 0.0, 1.0)
		if _t >= 0.34:
			_puettu = true
			_pue()
		return
	var t := _t - 0.34
	_fade.color.a = clampf(1.0 - (t - 0.15) / 0.3, 0.0, 1.0)
	var veto := NAYTTO if flush else 1.1
	_kurota(smoothstep(veto - 0.5, veto, t) * (1.0 - smoothstep(veto + 0.2, veto + 0.75, t)))
	_jalat(_ch)
	var vesi: MeshInstance3D = _d.get("vesi")
	var tukos := mode == "kakkonen" and flush and _sheets >= PAPER_CLOG
	if t >= veto and not _vedetty:
		_vedetty = true
		if flush:
			Sfx.play("water", -2.0, 0.55, 2.5)  # vesi vedetään
			if tukos:
				Sfx.palaute("virhe", -4.0)
		else:
			Sfx.play("door_close", -6.0, 1.3)  # huussin kansi kiinni
	if not _vedetty:
		return
	var k := clampf((t - veto) / 2.0, 0.0, 1.0)
	if _nappi != null:  # nappi painuu ja palaa
		_nappi.position.y = _nappi_y - 0.004 * sin(clampf((t - veto) / 0.35, 0.0, 1.0) * PI)
	if vesi != null:
		var m: ShaderMaterial = vesi.material_override
		m.set_shader_parameter("pyorre", sin(k * PI) * (0.35 if tukos else 1.0))
		m.set_shader_parameter("keltaisuus", _kelta * (1.0 - k))
		if tukos:  # tukos: vesi nousee sameana reunaa kohti
			m.set_shader_parameter("sameus", k * 0.75)
			vesi.position.y = lerpf(float(_d.vesi_y), float(_d.get("reuna_y", _reuna_y)) - 0.035, k)
			vesi.scale = Vector3.ONE * lerpf(1.0, 1.38, k)
	if _tuotos != null:
		_tuotos.position.y = vesi.position.y if vesi != null else _tuotos.position.y
		for n: Node3D in _tuotos_osat:
			var a := float(n.get_meta("a")) + delta * (1.5 + 10.0 * sin(k * PI)) * (0.3 if tukos else 1.0)
			n.set_meta("a", a)
			var r := float(n.get_meta("r")) * ((1.0 + 0.3 * k) if tukos else pow(1.0 - k, 1.4))
			n.position = Vector3(cos(a) * r * float(_d.vesi_a), -0.004 - (0.0 if tukos else 0.07 * k * k), sin(a) * r * float(_d.vesi_b) - (0.0 if tukos else 0.035 * k))
			n.rotation.y += delta * 5.0 * sin(k * PI)
			n.scale = Vector3.ONE * ((1.0 + 0.25 * k) if tukos else 1.0 - smoothstep(0.55, 0.92, k))
	var kansi: Node3D = _d.get("kansi")
	if kansi != null and not flush:
		kansi.rotation_degrees.x = lerpf(_kansi_alku, 0.0, smoothstep(0.0, 1.0, clampf((t - veto) / 0.45, 0.0, 1.0)))
	if t > veto + (2.4 if flush else 1.1):
		_valmis()


## Kurotus (k 0..1): selkä eteen ja oikea käsi kohteeseen (_kohde_loppu), kämmen alas. Käsi ulottuu sormenpäillä: ranne jää
## käden mitan päähän kohteesta.
func _kurota(k: float) -> void:
	var ch := _ch
	if k <= 0.01:
		if _kurottaa:
			_kurottaa = false
			ch.clear_ik()
			ch.set_override("spine_01", Vector3.RIGHT, 0.0)
			ch.set_override("spine_02", Vector3.RIGHT, 0.0)
		return
	_kurottaa = true
	ch.set_override("spine_01", Vector3.RIGHT, -0.32 * k)
	ch.set_override("spine_02", Vector3.RIGHT, -0.28 * k)
	ch.set_override("Head", Vector3.RIGHT, -0.38 + 0.25 * k)
	var olka: Vector3 = ch.bone_position("upperarm_r")
	var kohde: Vector3 = ch.to_local(to_global(_kohde_loppu))
	var d := kohde - olka
	var paa := olka + d.normalized() * minf(d.length() - 0.13, 0.56)
	var lepo: Vector3 = ch.bone_position("pelvis") + Vector3(0.25, -0.14, -0.06)
	var p := lepo.lerp(paa, k)
	ch.set_ik("arm_r", "upperarm_r", "lowerarm_r", "hand_r", p, p + Vector3(0.35, 0.25, 0.2))  # kyynärpää ulos ja ylös: kämmen kääntyy alas
	ch.set_ik_orient("arm_r", _kammen("_r", Vector3(d.x, 0.0, d.z).normalized(), Vector3.DOWN), 0.6 * k)  # osittain: olkapään kierto ei riitä täyteen


## Kämmenen asento kyynärvarren jatkeena (set_ik_orient): sormet kyynärvarren suuntaan (edellisen ruudun luista) ja siitä
## enintään taitto (rad) kohti toivottua suuntaa, kämmen suuntaan into. Ranne pysyy liikelaajuudessaan ilman nivelrajausta,
## vaikka kyynärpään paikka muuttuu kohteen mukana (docs/nivelet.md).
func _kammen(lr: String, sormet: Vector3, into: Vector3, taitto := 0.4) -> Basis:
	var kv: Vector3 = _ch.bone_position("hand" + lr) - _ch.bone_position("lowerarm" + lr)
	var s := sormet.normalized()
	if kv.length() > 0.05:
		kv = kv.normalized()
		var kulma := kv.angle_to(s)
		if kulma > taitto:
			s = kv.slerp(s, taitto / kulma)
	return Pose.palm_basis(_ch, lr, s, into)


## Siisti ykkönen: ei lammikoita ja vähintään 85 % sisään (kerronta, loppuhuuto ja main.gd:n tulos käyttävät samaa rajaa).
func _siisti() -> bool:
	return _puddles.is_empty() and (_total <= 0.0 or _inside / _total >= 0.85)


## Pukeissa pöntön edessä: uusi hahmo täydessä asussa, housukasa pois ja kamera lähikuvaan.
func _pue() -> void:
	if is_instance_valid(_ch):
		_ch.queue_free()
	if _housut != null:
		_housut.queue_free()
		_housut = null
	if _mytty != null:
		_mytty.visible = false
	if _liuska != null:
		_liuska.scale.y = ARKKI
	if _hiki != null:
		_hiki.emitting = false
	if _kasa != null:
		_kasa.visible = false
	_istuu = false
	_piv.rotation = Vector3.ZERO
	_piv.position = _o + Vector3(0.0, 0, _seisoma())
	_ch = Looks.make(_piv, _look_base)
	_ch.play("Idle", 0.0)
	_ch.set_override("Head", Vector3.RIGHT, -0.38)  # katse kulhoon
	_ch.set_override("neck_01", Vector3.RIGHT, -0.15)
	var rengas: Node3D = _d.get("rengas")
	if rengas != null:
		rengas.rotation_degrees.x = _rengas_alku
	if _done:
		_ch.ilmeet.aseta("helpotus", 0.8)
		if flush:  # tuotokset näkyvät kulhossa hetken ennen vetoa
			var avain := "pee_done" if _siisti() else "pee_done_miss"
			if mode == "kakkonen":
				avain = "poo_done_clog" if _sheets >= PAPER_CLOG else "poo_done_hard" if _hard > 0 else "poo_done"
			_sano((LINES[avain] as Array).pick_random(), 2.2)
		# Kuulolla oleva: ykkösen jälki kuului oven läpi; kakkosen jälkeen muistutus vedosta tai kannesta.
		_huuto_ika = 99.0
		if mode == "ykkonen":
			_huuda("yk_hyva" if _siisti() else "yk_huono", 0.8)
		else:
			_huuda("veto" if flush else "kansi")
	_piiloon("oikea", false)  # lopun lähikuva otetaan oikealta sivulta
	_rajaa_loppu()


## Palauttaa kalusteen ja kameran ja päättää pelin.
func _valmis() -> void:
	if _ended:
		return
	_ended = true
	if _stream != null:
		_stream.stop()
	_leikkaa(false)
	var vesi: MeshInstance3D = _d.get("vesi")
	if vesi != null:
		var m: ShaderMaterial = vesi.material_override
		for u: String in ["osuma_voima", "pyorre", "keltaisuus", "sameus"]:
			m.set_shader_parameter(u, 0.0)
		vesi.position.y = float(_d.vesi_y)
		vesi.scale = Vector3.ONE
	var kansi: Node3D = _d.get("kansi")
	if kansi != null:
		kansi.rotation_degrees.x = _kansi_alku
	var rengas: Node3D = _d.get("rengas")
	if rengas != null:
		rengas.rotation_degrees.x = _rengas_alku
	if _nappi != null:
		_nappi.position.y = _nappi_y
	if _liuska != null:
		_liuska.scale.y = ARKKI
	if _rulla != null:
		_rulla.scale = Vector3.ONE
	if is_instance_valid(_prev_cam):
		_prev_cam.current = true
	var result: Dictionary
	if mode == "ykkonen":
		var acc := _inside / _total if _total > 0.0 else 0.0
		result = {"accuracy": acc, "puddles": _puddles.size(), "done": _done, "tumppi": _tumppi_upposi}
	else:
		result = {"pushes": _pushes, "hard": _hard, "weak": _weak, "sheets": _sheets, "clog": flush and _sheets >= PAPER_CLOG, "done": _done}
	if _done:
		var ohi: bool = (mode == "ykkonen" and result.accuracy < 0.6) or (mode == "kakkonen" and (result.clog or _hard > 0))
		Sfx.palaute("virhe" if ohi else "onnistuminen", -4.0)
	finished.emit(mode, result)
	queue_free()
