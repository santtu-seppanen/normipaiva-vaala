extends "res://scripts/darts_game.gd"
## Tikan treeni mökin pihalla (#528): sama taulu, heittoviiva ja käsi kuin kisassa (darts_game.gd), mutta yksin: ei Santun
## vuoroja, kaljoja, voittoa eikä häviötä. Humala, jonka pelaaja tuo mukanaan, huojuttaa kättä kuten kisassa.
## tehtava: "vapaa" (heittoja rajatta), tikassa "numerot" (1–20 järjestyksessä, mitä vähemmän tikkoja, sitä parempi) ja
## "tuplat" (TUPLA_TIKAT tikkaa, montako tuplaa osuu), mökkitikassa "kympit" (pisin putki kymppejä).
## Osumasta näkyvät pisteet, etäisyys tähtäimestä heittohetkellä (rengas ja viiva taulussa) ja sarjan keskiarvo.
## Kuulolla olevat huutelevat neuvoja (huutelu.gd). F lopettaa milloin vain; finished(-1, 0) kuten kesken jätetystä kisasta.
## ennatys(tehtava, arvo): uusi oma ennätys heti, kun se syntyy; main.gd tallentaa. paras = ennätys pelin alussa (0 = ei ole).

signal ennatys(tehtava: String, arvo: int)

const Huutelu := preload("res://scripts/huutelu.gd")

const TUPLA_TIKAT := 30
const NIMET := {"vapaa": "Vapaa heitto", "numerot": "Numerot 1–20 järjestyksessä", "tuplat": "Tuplat, 30 tikkaa",
	"kympit": "Kymppejä peräkkäin"}
const OHJEET := {
	"vapaa": "Treeni: heitä niin kauan kuin huvittaa.",
	"numerot": "Osu numeroihin 1–20 järjestyksessä. Tupla ja tripla kelpaavat.",
	"tuplat": "Kolmekymmentä tikkaa. Osu keltaiseen tuplaan, niin saat uuden.",
	"kympit": "Montako kymppiä saat peräkkäin? Huti aloittaa putken alusta.",
}
const KESKITY_NEUVO := 5  # näin monta heittoa ilman keskittymistä: neuvo siitä
const ODOTUS := 14.0  # näin pitkä tähtäys (s): kuulolla oleva hoputtaa
const KOHDE_Z := -0.0125  # korostus taulun numeroiden edessä (LABEL_Z), tikkojen takana
const KELTA := Color(1.0, 0.9, 0.15)
const MERKKI := Color(0.45, 0.92, 1.0)  # osuman etäisyysviiva: eri väri kuin valkoinen tähtäin ja keltainen kohde

const HUUDOT := {
	"alku": [["", "Treenaa rauhassa, ei täällä kukaan laske."], ["santtu", "Treenaa vaan. Mää en juo enkä heitä, mää katon."]],
	"keskity": [["", "Pidä hetki paikallas ennen ku heität, nii käsi rauhottuu."], ["santtu", "Keskity ensin, heitä sitte. Se on koko temppu."]],
	"pitkaan": [["", "Älä pitele liian kauan, käsi alakaa täristä."], ["santtu", "Nyt se jo tärisee. Laske käsi ja alota alusta."]],
	"ohi": [["", "Se meni mettään."], ["", "Ohi. Oota, että tähtäin käy kohalla."], ["santtu", "Käpyjäkö sää siellä pudottelet?"]],
	"hyva": [["", "No niin, siinähän se!"], ["", "Samalla lailla uuestaan."], ["santtu", "Kattos perkele. Tuo ois kelevannu kisassaki."]],
	"putki": [["", "Älä nyt ala miettiä, heitä vaan!"], ["santtu", "Elä hättäile, putki on päällä!"]],
	"humala": [["", "Selevin päin tuo ois heleppoa."], ["santtu", "Se on taulu, joka seisoo. Sää heilut."]],
	"odotus": [["", "Joko heität vai mietitkö vielä?"], ["santtu", "Ei se tikka itestään lähe."]],
	"ennatys": [["", "Uus ennätys! Kirjota ylös!"], ["santtu", "Ennätys! Mää en oo nähäny mittään."]],
}

var tehtava := "vapaa"
var paras := 0
var huutelijat: Array = []  # main.gd _huutelijat
var heittoja := 0
var summa := 0
var sarja: Array = []  # menossa olevan sarjan pisteet
var edellinen: Array = []  # edellinen täysi sarja
var kohteet: Array = []  # jäljellä olevat numerot tai tuplat, ensimmäinen on vuorossa
var osumia := 0  # osutut numerot tai tuplat
var putki := 0  # kymppejä peräkkäin juuri nyt
var pisin := 0  # pisin putki tällä kertaa

var _huutelu := Huutelu.new()
var _pinta: Control
var _merkki: Array = []  # [tähtäin, osuma, ikä]: viimeisin heitto taulussa
var _kohde: MeshInstance3D  # vuorossa olevan kohteen korostus
var _kohde_mat: StandardMaterial3D
var _ilman_keskitysta := 0
var _keskittyi := false
var _tahtaysaika := 0.0
var _hoputettu := false
var _tarina := false
var _valmis_t := 0.0


func _init() -> void:
	ilman_hahmoja = true  # Santtu ei juo eikä heitä: hän jää pihalle omalle paikalleen


## Taulun tehtävät valikon järjestyksessä.
static func tehtavat(peli: String) -> Array:
	return ["vapaa", "kympit"] if peli == "mokki" else ["vapaa", "numerot", "tuplat"]


## Onko tulos parempi kuin ennätys (0 = ei ennätystä)? Numeroissa pienempi tikkamäärä voittaa.
static func parempi(teht: String, arvo: int, ennen: int) -> bool:
	if arvo <= 0:
		return false
	return ennen <= 0 or arvo < ennen if teht == "numerot" else arvo > ennen


static func tulos_teksti(teht: String, arvo: int) -> String:
	match teht:
		"numerot":
			return "%d tikkaa" % arvo
		"tuplat":
			return "%d %s" % [arvo, "tupla" if arvo == 1 else "tuplaa"]
		"kympit":
			return "%d %s" % [arvo, "kymppi" if arvo == 1 else "kymppiä"]
	return str(arvo)


static func desim(x: float) -> String:
	return ("%.1f" % x).replace(".", ",")


func keskiarvo() -> float:
	return float(summa) / heittoja if heittoja > 0 else 0.0


func _aloitus() -> void:
	_huutelu.rivit = HUUDOT
	_huutelu.huutelijat = huutelijat
	_huutelu.yla_raja = 92.0
	_pinta = Control.new()
	_pinta.set_anchors_preset(Control.PRESET_FULL_RECT)
	_pinta.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_pinta.draw.connect(_piirra)
	_layer.add_child(_pinta)
	_kohde = MeshInstance3D.new()
	_kohde.position = board_center
	_kohde.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_kohde_mat = StandardMaterial3D.new()
	_kohde_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_kohde_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_kohde_mat.vertex_color_use_as_albedo = true
	_kohde_mat.vertex_color_is_srgb = true
	_kohde_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	_kohde.material_override = _kohde_mat
	add_child(_kohde)
	_alusta()
	_huutelu.huuda("alku", 0.7)


## Tehtävä alusta (myös uudestaan valmistumisen jälkeen).
func _alusta() -> void:
	_tikat_pois()
	heittoja = 0
	summa = 0
	osumia = 0
	putki = 0
	pisin = 0
	sarja.clear()
	edellinen.clear()
	_merkki.clear()
	_dart = 0
	kohteet = range(1, 21) if tehtava in ["numerot", "tuplat"] else []
	if tehtava == "tuplat":
		kohteet.shuffle()
	_korosta()
	_say(OHJEET[tehtava], 3.5)
	_phase = "pause"
	_pause_t = 0.9
	_nappaimet()


func _tauko_ohi() -> void:
	if _dart > 0:
		_tikat_pois()
		_merkki.clear()
		edellinen = sarja.duplicate()
		sarja.clear()
		_dart = 0
	_to_aim()


func _to_aim() -> void:
	_phase = "aim"
	_keskittyi = false
	_tahtaysaika = 0.0
	_hoputettu = false
	_tarina = false
	_nappaimet()


func _nappaimet() -> void:
	if _phase == "valmis":
		_keys.set_text("%s uudestaan   %s lopeta" % [Settings.cap("interact", "Hiiri vasen"), Lopetus.cap()])
	else:
		super()


func _unhandled_input(event: InputEvent) -> void:
	if _phase == "valmis":
		if not get_tree().paused and not Touch.active and _valmis_t > 0.6 and event is InputEventMouseButton and event.pressed \
				and event.button_index == Settings.hiiren("interact"):
			_alusta()
		return
	super(event)


func _process(delta: float) -> void:
	var ennen := _phase
	super(delta)
	if _phase == "end":
		return
	_huutelu.askel(delta)
	_valmis_t += delta
	if ennen == "valmis" and _valmis_t > 0.6 and Input.is_action_just_pressed("interact"):
		_alusta()
	if _phase == "aim":
		_neuvo(delta)
	if not _merkki.is_empty():
		_merkki[2] += delta
	_kohde_mat.albedo_color.a = 0.75 + 0.25 * sin(_t * 5.0)
	_pinta.queue_redraw()


## Neuvot tähdätessä: liian pitkä keskittyminen alkaa täristä, ja pitkää odotusta hoputetaan (kerran heittoa kohti).
func _neuvo(delta: float) -> void:
	_tahtaysaika += delta
	_keskittyi = _keskittyi or _focus > 0.5
	if _keskittyi and _focus_left <= 0.0 and not _tarina:
		_tarina = true
		_huutelu.huuda("pitkaan", 0.8, true)
	if _tahtaysaika > ODOTUS and not _hoputettu:
		_hoputettu = true
		_huutelu.huuda("odotus", 0.7)


func _osuman_jalkeen(res: Array) -> void:
	var p: Vector2 = _flying.hit
	var tahtain: Vector2 = _flying.tahtain
	_merkki = [tahtain, p, 0.0]
	heittoja += 1
	summa += res[0]
	sarja.append(res[0])
	_dart += 1
	var teksti := str(res[1]).trim_suffix(".")
	var hyva: bool = res[0] >= (10 if mode == "mokki" else 40)
	var uusi := false
	match tehtava:
		"numerot", "tuplat":
			hyva = sektori(p) == kohteet[0] and (tehtava == "numerot" or p.length() > R_DOUBLE[0])
			if hyva:
				osumia += 1
				kohteet.pop_front()
				if tehtava == "tuplat" and kohteet.is_empty():
					kohteet = range(1, 21)
					kohteet.shuffle()
				Sfx.palaute("onnistuminen", -8.0)
				_korosta()
		"kympit":
			if hyva:
				putki += 1
				pisin = maxi(pisin, putki)
				uusi = _ennatykseksi(pisin)
				teksti = "KYMPPI!" if putki == 1 else "%d kymppiä peräkkäin!" % putki
			elif putki > 1:
				teksti += "   ·   putki katkesi, %d kymppiä" % putki
			putki = putki if hyva else 0
	_say("%s   ·   %s cm tähtäimestä" % [teksti, desim(p.distance_to(tahtain) * 100.0)], 2.2)
	_ilman_keskitysta = 0 if _keskittyi else _ilman_keskitysta + 1
	if (tehtava == "numerot" and kohteet.is_empty()) or (tehtava == "tuplat" and heittoja >= TUPLA_TIKAT):
		_valmistui()
		return
	if uusi and putki > 1:
		_huutelu.huuda("ennatys", 0.8)
	elif res[0] == 0:
		_huutelu.huuda("ohi", 0.6)
	elif putki >= 3:
		_huutelu.huuda("putki", 0.6)
	elif _ilman_keskitysta >= KESKITY_NEUVO:
		if _huutelu.huuda("keskity"):
			_ilman_keskitysta = -KESKITY_NEUVO
	elif drunk > LURCH_FROM and not hyva:
		_huutelu.huuda("humala", 0.25)
	elif hyva:
		_huutelu.huuda("hyva", 0.35)
	if _dart >= _darts():
		_phase = "pause"
		_pause_t = 1.5
	else:
		_to_aim()


## Tulos ennätykseksi, jos se on parempi kuin vanha.
func _ennatykseksi(arvo: int) -> bool:
	if not parempi(tehtava, arvo, paras):
		return false
	paras = arvo
	ennatys.emit(tehtava, arvo)
	return true


## Numerot läpi tai tuplien tikat heitetty: tulos ruudulle, ja E aloittaa saman tehtävän alusta.
func _valmistui() -> void:
	var arvo := heittoja if tehtava == "numerot" else osumia
	var vanha := paras
	var uusi := _ennatykseksi(arvo)
	_phase = "valmis"
	_valmis_t = 0.0
	_korosta()
	_nappaimet()
	_say(("Kaikki numerot, %s." if tehtava == "numerot" else "Tikat loppuivat: %s.") % tulos_teksti(tehtava, arvo)
		+ (" Uusi ennätys!" if uusi else (" Ennätys on %s." % tulos_teksti(tehtava, vanha) if vanha > 0 else "")), 3600.0)
	Sfx.palaute("voitto" if uusi else "onnistuminen")
	if uusi:
		_huutelu.huuda("ennatys", 1.0, true)


func _end(_quit: bool) -> void:
	_phase = "end"
	_kohde.visible = false
	_merkki.clear()
	_pinta.queue_redraw()
	_say("Treenit loppui.", 1.5)
	get_tree().create_timer(0.5).timeout.connect(func() -> void:
		CamCtl.yaw = _saved_cam[0]
		CamCtl.pitch = _saved_cam[1]
		finished.emit(-1, 0)
		queue_free())


## Vuorossa oleva kohde keltaisella: numerossa koko sektori, tuplassa sen rengas ja kymppitreenissä keskusta.
func _korosta() -> void:
	_kohde.mesh = null
	if tehtava == "vapaa" or _phase == "valmis" or (kohteet.is_empty() and tehtava != "kympit"):
		return
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	if tehtava == "kympit":
		_kaari(st, M_RING - 0.0015, M_RING + 0.0015, 0.0, 360.0, KELTA)
	else:
		var keski := 90.0 - 18.0 * ORDER.find(kohteet[0])
		var r0: float = R_OUTER_BULL if tehtava == "numerot" else R_DOUBLE[0]
		var r1: float = R_DOUBLE[1]
		var v := 0.0028  # reunaviivan leveys (m)
		var vino := rad_to_deg(v / r1)
		if tehtava == "tuplat":  # rengas on ruudulla vain muutaman pikselin: himmeä sektori ohjaa silmän siihen
			_kaari(st, R_OUTER_BULL, r0 - v, keski - 9.0, keski + 9.0, Color(KELTA, 0.22))
		_kaari(st, r0, r1, keski - 9.0, keski + 9.0, Color(KELTA, 0.4 if tehtava == "numerot" else 0.9))
		_kaari(st, r1, r1 + v, keski - 9.0 - vino, keski + 9.0 + vino, KELTA)
		_kaari(st, r0 - v, r0, keski - 9.0 - vino, keski + 9.0 + vino, KELTA)
		for s: float in [-1.0, 1.0]:
			_viiva(st, r0 - v, r1 + v, keski + 9.0 * s, v, KELTA)
	_kohde.mesh = st.commit()


## Rengaskaaren pala taulun tasossa (asteet vastapäivään oikealta, x oikealle kuten _board_point).
func _kaari(st: SurfaceTool, r0: float, r1: float, a0: float, a1: float, vari: Color) -> void:
	st.set_color(vari)
	var n := maxi(3, ceili((a1 - a0) / 5.0))
	for k in n:
		var t0 := deg_to_rad(lerpf(a0, a1, float(k) / n))
		var t1 := deg_to_rad(lerpf(a0, a1, float(k + 1) / n))
		var q := [Vector2.from_angle(t0) * r0, Vector2.from_angle(t0) * r1, Vector2.from_angle(t1) * r1, Vector2.from_angle(t1) * r0]
		for i in [0, 1, 2, 0, 2, 3]:
			st.add_vertex(Vector3(-q[i].x, q[i].y, KOHDE_Z))


## Säteen suuntainen reunaviiva, leveys lev.
func _viiva(st: SurfaceTool, r0: float, r1: float, aste: float, lev: float, vari: Color) -> void:
	st.set_color(vari)
	var u := Vector2.from_angle(deg_to_rad(aste))
	var n := u.orthogonal() * lev / 2.0
	var q := [u * r0 - n, u * r1 - n, u * r1 + n, u * r0 + n]
	for i in [0, 1, 2, 0, 2, 3]:
		st.add_vertex(Vector3(-q[i].x, q[i].y, KOHDE_Z))


func _tekstit() -> void:
	var left := "➶ ".repeat(_darts() - _dart) if _phase == "aim" else ""
	_title.text = "TREENI · %s   %s" % [str(NIMET[tehtava]).to_upper(), left]
	var l := PackedStringArray()
	var ennatys_rivi := "Ennätys: %s" % (tulos_teksti(tehtava, paras) if paras > 0 else "ei vielä")
	match tehtava:
		"numerot":
			l.append("Seuraava: %s" % (str(kohteet[0]) if not kohteet.is_empty() else "valmis"))
			l.append("Numeroita: %d / 20" % osumia)
			l.append("Tikkoja: %d" % heittoja)
			l.append(ennatys_rivi)
		"tuplat":
			l.append("Seuraava: %s" % ("tupla %d" % kohteet[0] if _phase != "valmis" else "valmis"))
			l.append("Tuplia: %d" % osumia)
			l.append("Tikkoja: %d / %d" % [heittoja, TUPLA_TIKAT])
			l.append(ennatys_rivi)
		"kympit":
			l.append("Putki: %d" % putki)
			l.append("Pisin nyt: %d" % pisin)
			l.append("Tikkoja: %d" % heittoja)
			l.append(ennatys_rivi)
		_:
			l.append("Tikkoja: %d" % heittoja)
			l.append("Keskiarvo: %s" % (desim(keskiarvo()) if heittoja > 0 else "–"))
	var s: Array = sarja if not sarja.is_empty() else edellinen
	if not s.is_empty():
		var yht := 0
		for x: int in s:
			yht += x
		l.append("%s: %s = %d" % ["Sarja" if not sarja.is_empty() else "Edellinen", " + ".join(PackedStringArray(s.map(func(x: int) -> String: return str(x)))), yht])
		l.append("Sarjan keskiarvo: %s" % desim(float(yht) / s.size()))
	_score_l.text = "\n".join(l)


## Ruudun päälle: tähtäimen paikka heittohetkellä (rengas), viiva osumaan ja huutelijan kupla.
func _piirra() -> void:
	if not _merkki.is_empty():
		var a := _cam.unproject_position(to_global(_board_point(_merkki[0])))
		var b := _cam.unproject_position(to_global(_board_point(_merkki[1])))
		var v := clampf(3.0 - float(_merkki[2]), 0.0, 1.0)
		for k: Array in [[5.0, Color(0, 0, 0, 0.7 * v)], [2.0, Color(MERKKI, v)]]:
			_pinta.draw_arc(a, 8.0, 0.0, TAU, 24, k[1], k[0], true)
			if a.distance_to(b) > 9.0:
				_pinta.draw_line(a + (b - a).normalized() * 8.0, b, k[1], k[0], true)
	if _huutelu.nakyy():
		var r := R_BOARD + 0.02
		var s := _pinta.size
		var esteet: Array = [Rect2(20, 8, 340, 190), Rect2(s.x / 2.0 - 340.0, s.y - 178.0, 680.0, 64.0),
			Huutelu.este(_cam, [to_global(_board_point(Vector2(-r, -r))), to_global(_board_point(Vector2(r, r)))], 14.0, s)]
		_huutelu.piirra(_pinta, _cam, esteet, tehtava)
